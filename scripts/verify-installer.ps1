# Verifies Cindra installer metadata, hashes and signature status.
# Read-only; exits non-zero when required metadata/hash checks fail.
param(
    [string]$Exe,
    [string]$InstallerPath,
    [string]$Config = 'PgoUse',
    [string]$ExpectedVersion,
    [string]$PublisherThumbprint,
    [string]$OutFile,
    [switch]$RequireSigned
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $Exe) {
    $Exe = Join-Path $root 'chromium\src\out\PgoUse\chrome.exe'
    if ($Config) { $Exe = Join-Path $root ("chromium\src\out\$Config\chrome.exe") }
}
$buildDir = Split-Path -Parent $Exe
if (-not $InstallerPath) { $InstallerPath = Join-Path $buildDir 'mini_installer.exe' }
if (-not (Test-Path -LiteralPath $InstallerPath -PathType Leaf)) { throw "Missing installer: $InstallerPath" }
if (-not $ExpectedVersion) {
    $versionFile = Join-Path $root 'chromium\src\chrome\VERSION'
    if (Test-Path -LiteralPath $versionFile) {
        $v = @{}
        foreach ($line in Get-Content -LiteralPath $versionFile) {
            if ($line -match '^([A-Z]+)=(\d+)$') { $v[$Matches[1]] = $Matches[2] }
        }
        $ExpectedVersion = "$($v['MAJOR']).$($v['MINOR']).$($v['BUILD']).$($v['PATCH'])"
    }
}
$checks = @()
function Check([string]$Name, [bool]$Ok, [string]$Detail = '') {
    $script:checks += [pscustomobject]@{ name = $Name; ok = $Ok; detail = $Detail }
    Write-Output ("{0}  {1} {2}" -f $(if ($Ok) { 'PASS' } else { 'FAIL' }), $Name, $Detail)
}
$vi = (Get-Item -LiteralPath $InstallerPath).VersionInfo
Check 'installer product name is Cindra' ($vi.ProductName -eq 'Cindra Installer' -or $vi.ProductName -like 'Cindra*') $vi.ProductName
Check 'installer file description is Cindra' ($vi.FileDescription -like '*Cindra*') $vi.FileDescription
Check 'installer company is Cindra' ($vi.CompanyName -eq 'Cindra') $vi.CompanyName
if ($ExpectedVersion) {
    Check 'installer version matches Chromium VERSION' ($vi.ProductVersion -eq $ExpectedVersion -or $vi.FileVersion -eq $ExpectedVersion) "product=$($vi.ProductVersion) file=$($vi.FileVersion) expected=$ExpectedVersion"
}
$sig = Get-AuthenticodeSignature -LiteralPath $InstallerPath
$isSigned = ($sig.Status -eq 'Valid')
$signerSha256 = ''
if ($sig.SignerCertificate) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $signerSha256 = (($sha.ComputeHash($sig.SignerCertificate.RawData) | ForEach-Object { $_.ToString('X2') }) -join '')
    } finally { $sha.Dispose() }
}
if ($RequireSigned -or $PublisherThumbprint) {
    Check 'installer Authenticode signature' $isSigned ("status=$($sig.Status)")
    if (-not $isSigned) { Check 'release signing requirement' $false 'unsigned installer refused for release' }
    if ($PublisherThumbprint) {
        if ($PublisherThumbprint -notmatch '^[0-9a-fA-F]{64}$') { throw 'PublisherThumbprint must be a 64-hex SHA-256 certificate hash.' }
        $expectedThumb = $PublisherThumbprint.ToUpperInvariant()
        Check 'installer publisher thumbprint matches pin' ($isSigned -and $signerSha256 -eq $expectedThumb) ("signer=$signerSha256 expected=$expectedThumb")
    }
} elseif ($isSigned) {
    Check 'installer Authenticode signature' $true ("status=$($sig.Status)")
} else {
    Write-Output "INFO  installer Authenticode signature status=$($sig.Status) (pass -RequireSigned for the release gate)"
}
$hashes = [ordered]@{}
foreach ($name in @('mini_installer.exe', 'setup.exe', 'chrome.exe', 'chrome.dll')) {
    $p = Join-Path $buildDir $name
    if (Test-Path -LiteralPath $p -PathType Leaf) {
        $info = Get-Item -LiteralPath $p
        $hashes[$name] = [pscustomobject]@{
            sha256 = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
            size = $info.Length
            lastWriteUtc = $info.LastWriteTimeUtc.ToString('o')
        }
    }
}
$report = [pscustomobject]@{
    timestampUtc = (Get-Date).ToUniversalTime().ToString('o')
    installerPath = $InstallerPath
    expectedVersion = $ExpectedVersion
    versionInfo = [pscustomobject]@{
        productName = $vi.ProductName
        fileDescription = $vi.FileDescription
        companyName = $vi.CompanyName
        productVersion = $vi.ProductVersion
        fileVersion = $vi.FileVersion
        legalCopyright = $vi.LegalCopyright
    }
    signature = [pscustomobject]@{
        status = [string]$sig.Status
        signerSubject = if ($sig.SignerCertificate) { $sig.SignerCertificate.Subject } else { '' }
        signerSha256 = $signerSha256
        expectedPublisherThumbprint = if ($PublisherThumbprint) { $PublisherThumbprint.ToUpperInvariant() } else { '' }
    }
    hashes = $hashes
    checks = $checks
}
if ($OutFile) {
    $dir = Split-Path -Parent $OutFile
    if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    [IO.File]::WriteAllText($OutFile, ($report | ConvertTo-Json -Depth 6), (New-Object Text.UTF8Encoding($false)))
    "evidence saved: $OutFile"
}
$failed = @($checks | Where-Object { -not $_.ok }).Count
"== summary: $(@($checks).Count - $failed) pass, $failed fail =="
if ($failed -gt 0) { exit 1 }
exit 0
