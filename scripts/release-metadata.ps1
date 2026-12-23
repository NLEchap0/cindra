# Generates machine-readable Cindra release metadata from version.json, the
# Chromium VERSION file, git state and optional built artifacts. Read-only
# apart from the output JSON file (default dist/release-metadata.json).
param(
    [string]$OutFile,
    [string]$Config = 'PgoUse'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $OutFile) { $OutFile = Join-Path $root 'dist\release-metadata.json' }
$versionPath = Join-Path $root 'version.json'
if (-not (Test-Path -LiteralPath $versionPath -PathType Leaf)) { throw "Missing version.json: $versionPath" }
$meta = Get-Content -LiteralPath $versionPath -Raw | ConvertFrom-Json
if (-not $meta.name -or $meta.name -ne 'Cindra') { throw 'version.json name must be Cindra.' }
if ($meta.version -notmatch '^\d+\.\d+\.\d+$') { throw "Invalid Cindra version: $($meta.version)" }
$versionFile = Join-Path $root 'chromium\src\chrome\VERSION'
$chromiumVersion = [string]$meta.chromiumVersion
if (Test-Path -LiteralPath $versionFile -PathType Leaf) {
    $v = @{}
    foreach ($line in Get-Content -LiteralPath $versionFile) {
        if ($line -match '^([A-Z]+)=(\d+)$') { $v[$Matches[1]] = $Matches[2] }
    }
    $actual = "$($v['MAJOR']).$($v['MINOR']).$($v['BUILD']).$($v['PATCH'])"
    if ($chromiumVersion -and $chromiumVersion -ne $actual) {
        throw "version.json chromiumVersion ($chromiumVersion) does not match chrome/VERSION ($actual)."
    }
    $chromiumVersion = $actual
}
$gitCommit = ''
$gitBranch = ''
$gitDirty = $null
try {
    $gitCommit = (& git -C $root rev-parse HEAD 2>$null | Out-String).Trim()
    $gitBranch = (& git -C $root rev-parse --abbrev-ref HEAD 2>$null | Out-String).Trim()
    $gitDirty = [bool]((& git -C $root status --porcelain 2>$null | Out-String).Trim())
} catch { }
$buildDir = Join-Path $root ("chromium\src\out\$Config")
$artifacts = [ordered]@{}
foreach ($name in @('chrome.exe', 'chrome.dll', 'setup.exe', 'mini_installer.exe')) {
    $path = Join-Path $buildDir $name
    if (Test-Path -LiteralPath $path -PathType Leaf) {
        $info = Get-Item -LiteralPath $path
        $artifacts[$name] = [pscustomobject]@{
            sha256 = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
            size = $info.Length
            lastWriteUtc = $info.LastWriteTimeUtc.ToString('o')
        }
    }
}
# Optional Linux preview packages produced by scripts/package-linux-installer.sh.
$linuxDir = Join-Path (Join-Path $root 'dist') 'linux'
if (Test-Path -LiteralPath $linuxDir -PathType Container) {
    foreach ($f in @(Get-ChildItem -LiteralPath $linuxDir -File | Where-Object { $_.Extension -in @('.deb', '.gz') } | Sort-Object Name)) {
        $artifacts[$f.Name] = [pscustomobject]@{
            sha256 = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
            size = $f.Length
            lastWriteUtc = $f.LastWriteTimeUtc.ToString('o')
        }
    }
}
$result = [pscustomobject]@{
    schemaVersion = 1
    name = [string]$meta.name
    version = [string]$meta.version
    chromiumVersion = $chromiumVersion
    tag = "v$($meta.version)+chromium.$chromiumVersion"
    gitCommit = $gitCommit
    gitBranch = $gitBranch
    gitDirty = $gitDirty
    generatedAtUtc = (Get-Date).ToUniversalTime().ToString('o')
    buildConfig = $Config
    buildDirectory = $buildDir
    artifacts = $artifacts
}
$dir = Split-Path -Parent $OutFile
if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
[IO.File]::WriteAllText($OutFile, ($result | ConvertTo-Json -Depth 6), (New-Object Text.UTF8Encoding($false)))
"release metadata written: $OutFile (v$($meta.version)+chromium.$chromiumVersion)"
