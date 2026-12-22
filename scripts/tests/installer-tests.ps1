# Opt-in installer integration test (Windows PowerShell 5.1).
# Without -AllowSystemChange it only runs read-only metadata checks and skips
# the machine-changing install/uninstall test.
# With -AllowSystemChange it backs up HKCU\Software\Cindra, performs a per-user
# silent install (no shortcuts/no launch), verifies registration/profile survival,
# silently uninstalls (Chromium setup returns 19 on success) and restores state.
param(
    [string]$InstallerPath,
    [string]$Config = 'PgoUse',
    [switch]$AllowSystemChange,
    [switch]$KeepBackup
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $InstallerPath) { $InstallerPath = Join-Path $root "chromium\src\out\$Config\mini_installer.exe" }
$script:pass = 0; $script:fail = 0
function Check([string]$Name, [bool]$Ok, [string]$Detail = '') {
    if ($Ok) { $script:pass++ } else { $script:fail++ }
    Write-Output ("{0}  {1}{2}" -f $(if ($Ok) { 'PASS' } else { 'FAIL' }), $Name, $(if ($Detail) { ' - ' + $Detail } else { '' }))
}
if (-not (Test-Path -LiteralPath $InstallerPath -PathType Leaf)) { throw "Missing installer: $InstallerPath" }
$vi = (Get-Item -LiteralPath $InstallerPath).VersionInfo
Check 'installer exists and metadata is Cindra' ($vi.ProductName -like 'Cindra*' -and $vi.CompanyName -eq 'Cindra') "product=$($vi.ProductName) company=$($vi.CompanyName) version=$($vi.ProductVersion)"
$sig = Get-AuthenticodeSignature -LiteralPath $InstallerPath
Write-Output "INFO  signature status=$($sig.Status)"
if (-not $AllowSystemChange) {
    Write-Output 'SKIP  install/uninstall integration (pass -AllowSystemChange to run it; back up HKCU\Software\Cindra first)'
} else {
    $existingInstall = Join-Path $env:LOCALAPPDATA 'Cindra\Application'
    $runningInstalled = @(Get-Process -Name chrome, setup -ErrorAction SilentlyContinue | Where-Object {
        $_.Path -and $_.Path.StartsWith((Join-Path $env:LOCALAPPDATA 'Cindra'), [StringComparison]::OrdinalIgnoreCase)
    })
    if ((Test-Path -LiteralPath $existingInstall) -or $runningInstalled.Count -gt 0) {
        throw "Refusing system-change test: an installed Cindra at $existingInstall is present or running. Uninstall it first."
    }
    $stamp = [guid]::NewGuid().ToString('N')
    $backupDir = Join-Path ([IO.Path]::GetTempPath()) ("cindra-installer-test-$stamp")
    New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
    $backupReg = Join-Path $backupDir 'software-cindra.reg'
    $hadKey = Test-Path 'HKCU:\Software\Cindra'
    if ($hadKey) {
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        try { & reg.exe export 'HKCU\Software\Cindra' $backupReg /y *> $null } finally { $ErrorActionPreference = $prevEap }
    }
    $profileDir = Join-Path $env:LOCALAPPDATA 'Cindra\User Data'
    $profileExisted = Test-Path -LiteralPath $profileDir
    $profileTime = if ($profileExisted) { (Get-Item -LiteralPath $profileDir).LastWriteTimeUtc } else { $null }
    try {
        $prefs = Join-Path $backupDir 'installerdata.json'
        $log = Join-Path $backupDir 'install.log'
        $payload = @{
            distribution = @{
                do_not_create_any_shortcuts = $true
                do_not_launch_chrome = $true
                do_not_register_for_update_launch = $true
                verbose_logging = $true
                log_file = $log
            }
        } | ConvertTo-Json -Depth 4
        [IO.File]::WriteAllText($prefs, $payload, (New-Object Text.UTF8Encoding($false)))
        $proc = Start-Process -FilePath $InstallerPath -ArgumentList ('--installerdata="' + $prefs + '"') -Wait -PassThru
        Check 'silent per-user install exits 0' ($proc.ExitCode -eq 0) "exit=$($proc.ExitCode)"
        $arp = $null; $state = $null
        try { $arp = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Cindra' -ErrorAction Stop } catch { }
        try { $state = Get-ItemProperty 'HKCU:\Software\Cindra' -ErrorAction Stop } catch { }
        $installedExe = Join-Path $env:LOCALAPPDATA 'Cindra\Application\chrome.exe'
        Check 'installer registers Cindra product' ($null -ne $arp -and $arp.DisplayName -like 'Cindra*' -and $state -and $state.pv) "display=$($arp.DisplayName) pv=$($state.pv)"
        Check 'installed chrome.exe exists with matching version' ((Test-Path -LiteralPath $installedExe) -and ((Get-Item -LiteralPath $installedExe).VersionInfo.ProductVersion -eq $state.pv)) $installedExe
        if ($profileExisted) { Check 'existing user data profile remains present' (Test-Path -LiteralPath $profileDir) $profileDir }
        if ($state -and $state.UninstallString -and (Test-Path -LiteralPath $state.UninstallString)) {
            $uargs = "$($state.UninstallArguments) --force-uninstall --verbose-logging"
            $un = Start-Process -FilePath $state.UninstallString -ArgumentList $uargs -Wait -PassThru
            Check 'silent uninstall exits 19 or 29' ($un.ExitCode -eq 19 -or $un.ExitCode -eq 29) "exit=$($un.ExitCode)"
            Check 'uninstall removes app dir and ARP entry' (-not (Test-Path -LiteralPath (Join-Path $env:LOCALAPPDATA 'Cindra\Application')) -and -not (Test-Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Cindra'))
            if ($profileExisted) { Check 'uninstall keeps user data profile' (Test-Path -LiteralPath $profileDir) $profileDir }
        } else {
            Check 'installed setup.exe is present for silent uninstall' $false 'missing UninstallString/setup.exe'
        }
    } finally {
        if ($hadKey -and (Test-Path -LiteralPath $backupReg)) {
            $prevEap = $ErrorActionPreference
            $ErrorActionPreference = 'Continue'
            try { & reg.exe import $backupReg *> $null } finally { $ErrorActionPreference = $prevEap }
        }
        if (-not $KeepBackup) { Remove-Item -LiteralPath $backupDir -Recurse -Force -ErrorAction SilentlyContinue }
    }
}
Write-Output ("== summary: {0} pass, {1} fail ==" -f $script:pass, $script:fail)
if ($script:fail -gt 0) { exit 1 }
exit 0
