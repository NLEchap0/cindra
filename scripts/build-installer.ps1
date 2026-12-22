# Builds Cindra's mini_installer from an existing GN output directory.
# It does not run gn gen (so build files stay consistent with the existing
# output dir); it only invokes ninja on the mini_installer target.
param(
    [ValidateSet('Dev', 'Release', 'PgoGen', 'PgoUse')][string]$Config = 'PgoUse'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root 'chromium\src'
$outDir = Join-Path $src ("out\$Config")
if (-not (Test-Path -LiteralPath $outDir)) { throw "Missing build directory: $outDir" }
$ninja = (Get-Command ninja.exe -ErrorAction SilentlyContinue).Source
if (-not $ninja) {
    foreach ($candidate in @('C:\tools\ninja\ninja.exe', 'C:\tools\ninja.exe')) {
        if (Test-Path -LiteralPath $candidate) { $ninja = $candidate; break }
    }
}
if (-not $ninja) { throw 'ninja.exe not found on PATH or C:\tools\ninja.' }
$env:DEPOT_TOOLS_WIN_TOOLCHAIN = '0'
Push-Location $src
try {
    & $ninja -C $outDir mini_installer
    if ($LASTEXITCODE -ne 0) { throw "mini_installer build failed ($LASTEXITCODE)" }
} finally {
    Pop-Location
}
$installer = Join-Path $outDir 'mini_installer.exe'
if (-not (Test-Path -LiteralPath $installer)) { throw "Installer was not produced: $installer" }
$info = Get-Item -LiteralPath $installer
"installer: $installer ($($info.Length) bytes)"
