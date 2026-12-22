# Offline release-gate tests: signing/feed/updater scripts must fail closed
# without a certificate. Does not modify the registry or system state.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$script:pass = 0
$script:fail = 0
function Check([string]$Name, [bool]$Ok, [string]$Detail = '') {
    if ($Ok) { $script:pass++ } else { $script:fail++ }
    Write-Output ("{0}  {1}{2}" -f $(if ($Ok) { 'PASS' } else { 'FAIL' }), $Name, $(if ($Detail) { ' - ' + $Detail } else { '' }))
}
function Run-Ps([string]$File, [string[]]$Arguments) {
    $eap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $File @Arguments 2>&1 | Out-String
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $eap
    }
    return [pscustomobject]@{ Exit = $code; Output = $out }
}

$installer = Join-Path $root 'chromium\src\out\PgoUse\mini_installer.exe'
if (-not (Test-Path -LiteralPath $installer -PathType Leaf)) {
    Write-Output 'SKIP  mini_installer.exe not built'
    Write-Output '== summary: 0 pass, 0 fail =='
    exit 0
}
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) ('cindra-gates-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tempRoot | Out-Null
try {
    $r = Run-Ps (Join-Path $root 'scripts\sign-release.ps1') @('-Stage', 'PreArchive', '-OutDir', $tempRoot)
    Check 'sign-release refuses missing certificate thumbprint' ($r.Exit -ne 0) (($r.Output -split "`n" | Select-Object -First 1).Trim())
    $r = Run-Ps (Join-Path $root 'scripts\sign-release.ps1') @('-Stage', 'PreArchive', '-OutDir', $tempRoot, '-CertificateThumbprint', ('0' * 40))
    Check 'sign-release refuses unknown certificate' ($r.Exit -ne 0 -and $r.Output -match 'not found') (($r.Output -split "`n" | Select-Object -First 1).Trim())

    $r = Run-Ps (Join-Path $root 'scripts\release-feed.ps1') @('-Version', '0.1.0', '-InstallerPath', $installer, '-Url', 'https://github.com/NLEchap0/cindra/releases/download/v0.1.0/mini_installer.exe', '-PublisherThumbprint', ('A' * 64), '-OutputPath', (Join-Path $tempRoot 'update.json'))
    Check 'release-feed refuses unsigned installer' ($r.Exit -ne 0 -and $r.Output -match 'Refusing') (($r.Output -split "`n" | Select-Object -First 1).Trim())
    Check 'release-feed did not write a feed' (-not (Test-Path -LiteralPath (Join-Path $tempRoot 'update.json')))

    $r = Run-Ps (Join-Path $root 'scripts\verify-installer.ps1') @('-Config', 'PgoUse', '-RequireSigned')
    if ((Get-AuthenticodeSignature -LiteralPath $installer).Status -eq 'Valid') {
        Check 'verify-installer release gate accepts signed installer' ($r.Exit -eq 0) "exit=$($r.Exit)"
    } else {
        Check 'verify-installer -RequireSigned refuses unsigned installer' ($r.Exit -ne 0 -and $r.Output -match 'FAIL') "exit=$($r.Exit)"
    }

    $updaterRoot = Join-Path $tempRoot 'updater-root'
    $r = Run-Ps (Join-Path $root 'scripts\updater\install-updater.ps1') @('-PublisherThumbprint', 'not-a-thumbprint', '-UpdaterRoot', $updaterRoot)
    Check 'install-updater rejects invalid publisher thumbprint' ($r.Exit -ne 0 -and -not (Test-Path -LiteralPath $updaterRoot)) (($r.Output -split "`n" | Select-Object -First 1).Trim())
} finally {
    Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Output ("== summary: {0} pass, {1} fail ==" -f $script:pass, $script:fail)
if ($script:fail -gt 0) { exit 1 }
exit 0
