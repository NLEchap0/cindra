# Builds an update.json feed from a built, signed Cindra mini_installer.exe.
# Refuses unsigned installers: Cindra never publishes unsigned binaries.
param(
    [Parameter(Mandatory = $true)][string]$Version,
    [Parameter(Mandatory = $true)][string]$InstallerPath,
    [Parameter(Mandatory = $true)][string]$Url,
    [Parameter(Mandatory = $true)][string]$PublisherThumbprint,
    [string]$ChromiumVersion,
    [string]$Channel = 'stable',
    [string]$ReleaseNotesUrl = '',
    [string]$OutputPath,
    [string]$PublishedAt
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'updater\CindraUpdater.ps1')
if (-not (Test-Path -LiteralPath $InstallerPath -PathType Leaf)) { throw "Missing installer: $InstallerPath" }
if ($PublisherThumbprint -notmatch '^[0-9a-fA-F]{64}$') {
    throw 'PublisherThumbprint must be the 64-hex SHA-256 Authenticode thumbprint of the Cindra signing certificate.'
}
$sig = Test-CindraInstallerSignature -Path $InstallerPath -AllowedPublisherThumbprints @($PublisherThumbprint)
if (-not $sig.Valid) {
    throw "Refusing to create a release feed from an unsigned, invalid or wrong-publisher installer (status=$($sig.Status))."
}
$versionFileJson = Join-Path $PSScriptRoot '..\version.json'
if (Test-Path -LiteralPath $versionFileJson) {
    $meta = Get-Content -LiteralPath $versionFileJson -Raw | ConvertFrom-Json
    if ([string]$meta.version -ne $Version) {
        throw "Feed version $Version does not match version.json ($($meta.version)). Bump version.json first."
    }
}
if (-not $ChromiumVersion) {
    $versionFile = Join-Path $PSScriptRoot '..\chromium\src\chrome\VERSION'
    $v = @{}
    foreach ($line in Get-Content -LiteralPath $versionFile) {
        if ($line -match '^([A-Z]+)=(\d+)$') { $v[$Matches[1]] = $Matches[2] }
    }
    $ChromiumVersion = "$($v['MAJOR']).$($v['MINOR']).$($v['BUILD']).$($v['PATCH'])"
}
if (-not $PublishedAt) { $PublishedAt = (Get-Date).ToUniversalTime().ToString('o') }
if ($Url -notmatch '^https://') { throw 'Update feed URL must be HTTPS.' }
$info = Get-Item -LiteralPath $InstallerPath
$hash = (Get-FileHash -LiteralPath $InstallerPath -Algorithm SHA256).Hash
$feed = New-CindraReleaseFeedObject -Version $Version -ChromiumVersion $ChromiumVersion -Url $Url -Sha256 $hash -Size $info.Length -PublishedAt $PublishedAt -Channel $Channel -ReleaseNotesUrl $ReleaseNotesUrl
if (-not $OutputPath) { $OutputPath = Join-Path $PSScriptRoot '..\dist\update.json' }
$dir = Split-Path -Parent $OutputPath
if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
[IO.File]::WriteAllText($OutputPath, ($feed | ConvertTo-Json -Depth 4), (New-Object Text.UTF8Encoding($false)))
"feed written: $OutputPath (version $Version, chromium $ChromiumVersion)"
