# Bootstraps a pinned Chromium checkout for GitHub-hosted Windows builds.
# Requires depot_tools on PATH (the workflow installs it) and enough disk space
# (use a GitHub-hosted larger runner; standard windows-2025 cannot fit a
# Chromium checkout + build). Not used by the local release process.
param(
    [string]$ChromiumCommit = '03d90ed0065ca07e358baf35a4e0afba0a6b02e9'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$chromiumRoot = Join-Path $root 'chromium'
$src = Join-Path $chromiumRoot 'src'

if (-not (Get-Command gclient -ErrorAction SilentlyContinue)) {
    throw 'gclient not found on PATH. Install depot_tools first (workflow step).'
}
if (-not (Test-Path -LiteralPath (Join-Path $src '.git'))) {
    New-Item -ItemType Directory -Force -Path $chromiumRoot | Out-Null
    & git clone --filter=blob:none --no-checkout https://chromium.googlesource.com/chromium/src.git $src
    if ($LASTEXITCODE -ne 0) { throw 'git clone chromium failed' }
}
& git -C $src fetch --depth 1 origin $ChromiumCommit
if ($LASTEXITCODE -ne 0) { throw "git fetch $ChromiumCommit failed" }
& git -C $src checkout --detach FETCH_HEAD
if ($LASTEXITCODE -ne 0) { throw 'git checkout failed' }

$gclient = @"
solutions = [
  {
    "name": "src",
    "url": "https://chromium.googlesource.com/chromium/src.git",
    "deps_file": "DEPS",
    "managed": False,
    "custom_vars": {},
  },
]
"@
[IO.File]::WriteAllText((Join-Path $chromiumRoot '.gclient'), $gclient, (New-Object Text.UTF8Encoding($false)))

$env:DEPOT_TOOLS_WIN_TOOLCHAIN = '0'
Push-Location $chromiumRoot
try {
    & gclient sync -D --force --no-history --shallow
    if ($LASTEXITCODE -ne 0) { throw 'gclient sync failed' }
} finally {
    Pop-Location
}
"Chromium $ChromiumCommit ready at $src"
