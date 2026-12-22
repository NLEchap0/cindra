# Signs Cindra release binaries with Authenticode (SHA-256 + timestamp).
# BLOCKED until the user provides a code-signing certificate in the Windows
# certificate store. This script fails closed; it never reads passwords from
# arguments or commits certificates.
# Signing order matters: use -Stage PreArchive (binaries + setup.exe) BEFORE
# running create_installer_archive.py/mini_installer; then -Stage Installer to
# sign mini_installer.exe after it is packed from the signed binaries.
param(
    [ValidateSet('PreArchive', 'Installer')][string]$Stage = 'PreArchive',
    [string]$CertificateThumbprint,
    [string]$TimestampUrl = 'http://timestamp.digicert.com',
    [string]$Config = 'PgoUse',
    [string]$OutDir
)
$ErrorActionPreference = 'Stop'
if (-not $CertificateThumbprint -or ($CertificateThumbprint -notmatch '^[0-9a-fA-F]{40}$|^[0-9a-fA-F]{64}$')) {
    throw 'CertificateThumbprint is required (40-hex SHA-1 thumbprint or 64-hex SHA-256 certificate hash; certificate must be in the user or machine certificate store).'
}
$requestedHash = ($CertificateThumbprint -replace '\s', '').ToUpperInvariant()
$cert = @(Get-ChildItem -Path 'Cert:\CurrentUser\My', 'Cert:\LocalMachine\My' -CodeSigningCert -ErrorAction SilentlyContinue |
    Where-Object {
        (($_.Thumbprint -replace '\s', '').ToUpperInvariant() -eq $requestedHash) -or
        ($_.GetCertHashString('SHA256').ToUpperInvariant() -eq $requestedHash)
    })
if ($cert.Count -eq 0) {
    throw 'Signing certificate not found in Cert:\CurrentUser\My or Cert:\LocalMachine\My. Install the Authenticode code-signing certificate first.'
}
$root = Split-Path -Parent $PSScriptRoot
if (-not $OutDir) { $OutDir = Join-Path $root ("chromium\src\out\$Config") }
$signtool = $null
foreach ($candidate in @(
    'C:\Program Files (x86)\Windows Kits\10\bin\10.0.28000.0\x64\signtool.exe',
    'C:\Program Files (x86)\Windows Kits\10\bin\10.0.26100.0\x64\signtool.exe'
)) { if (Test-Path -LiteralPath $candidate) { $signtool = $candidate; break } }
if (-not $signtool) { $found = Get-ChildItem 'C:\Program Files (x86)\Windows Kits\10\bin' -Recurse -Filter signtool.exe -ErrorAction SilentlyContinue | Select-Object -First 1; if ($found) { $signtool = $found.FullName } }
if (-not $signtool) { throw 'signtool.exe not found under Windows Kits.' }

$preArchive = @('chrome.exe', 'chrome.dll', 'chrome_elf.dll', 'chrome_renderer.dll', 'chrome_proxy.exe', 'chrome_pwa_launcher.exe', 'notification_helper.exe', 'chrome_wer.dll', 'elevation_service.exe', 'setup.exe')
$installer = @('mini_installer.exe')
$list = if ($Stage -eq 'PreArchive') { $preArchive } else { $installer }
$targets = @()
foreach ($name in $list) {
    $p = Join-Path $OutDir $name
    if (Test-Path -LiteralPath $p -PathType Leaf) { $targets += $p }
    elseif ($name -in @('chrome.exe', 'chrome.dll', 'mini_installer.exe')) { throw "Missing required signing target: $p" }
}
if ($targets.Count -eq 0) { throw "No signing targets found in $OutDir for stage $Stage." }
$thumb = ($cert[0].Thumbprint -replace '\s', '')
foreach ($target in $targets) {
    & $signtool sign /sha1 $thumb /fd SHA256 /tr $TimestampUrl /td SHA256 $target
    if ($LASTEXITCODE -ne 0) { throw "signtool sign failed for $target ($LASTEXITCODE)" }
}
foreach ($target in $targets) {
    $verify = Get-AuthenticodeSignature -LiteralPath $target
    if ($verify.Status -ne 'Valid') { throw "Signature verification failed for ${target}: $($verify.Status)" }
    "signed: $target"
}
