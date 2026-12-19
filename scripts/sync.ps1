# Syncs the Chromium checkout (gclient sync -D) after checking the tree is safe
# to update. Run with -InsecureTls only on networks that intercept TLS (e.g.
# Swisscom SecurePOP) and accept unverified downloads for the duration of the
# sync. Use -AllowDirty when the Cindra patch series is deliberately applied:
# -D deletes untracked trees, so untracked files still block the sync unless
# the caller explicitly accepts that with -Force.
param(
  [switch]$InsecureTls,
  [switch]$AllowDirty,
  [switch]$Force
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$checkout = Join-Path $root 'chromium'
$src = Join-Path $checkout 'src'
if (-not (Test-Path -LiteralPath (Join-Path $src '.git'))) {
  throw "Chromium checkout not found at $src"
}
if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
  throw 'python not found on PATH'
}

# Refuse to run gclient sync -D on a dirty tree: it deletes untracked files and
# directories, and a half-updated tree is much harder to recover. -AllowDirty
# covers the normal state where src/patches are applied (tracked files changed).
if (-not $AllowDirty -or -not $Force) {
  $dirty = @()
  $ErrorActionPreference = 'Continue'
  $dirty = @(& git -C $src status --porcelain 2>$null)
  $ErrorActionPreference = 'Stop'
  if ($dirty.Count -gt 0) {
    $untracked = @($dirty | Where-Object { $_ -match '^\?\?' })
    $modified = @($dirty | Where-Object { $_ -notmatch '^\?\?' })
    if ($modified.Count -gt 0 -and -not $AllowDirty) {
      throw "chromium/src has local modifications. Re-run with -AllowDirty only if they are the Cindra patch series; untracked files are still refused without -Force."
    }
    if ($untracked.Count -gt 0 -and -not $Force) {
      throw "chromium/src has untracked files that gclient sync -D would delete (first: $($untracked[0])). Move or delete them, or pass -Force."
    }
  }
}

$depotTools = ($env:Path -split ';' |
  Where-Object { $_ -and (Test-Path (Join-Path $_ 'gclient.py')) } |
  Select-Object -First 1)
if (-not $depotTools) { throw 'depot_tools not found on PATH (gclient.py)' }

# This machine: depot_tools' CIPD bootstrap is unavailable, so run gclient
# with the system Python and keep depot_tools from self-updating.
$saved = @{
  GIT_SSL_NO_VERIFY = $env:GIT_SSL_NO_VERIFY
  DEPOT_TOOLS_UPDATE = $env:DEPOT_TOOLS_UPDATE
  DEPOT_TOOLS_BOOTSTRAP_PYTHON3 = $env:DEPOT_TOOLS_BOOTSTRAP_PYTHON3
}
if ($InsecureTls) { $env:GIT_SSL_NO_VERIFY = '1' }
$env:DEPOT_TOOLS_UPDATE = '0'
$env:DEPOT_TOOLS_BOOTSTRAP_PYTHON3 = '0'

Push-Location $checkout
try {
  & python (Join-Path $depotTools 'gclient.py') sync -D
  if ($LASTEXITCODE -ne 0) { throw "gclient sync failed ($LASTEXITCODE)" }
} finally {
  Pop-Location
  foreach ($name in $saved.Keys) {
    if ($null -eq $saved[$name]) {
      Remove-Item -Path "Env:$name" -ErrorAction SilentlyContinue
    } else {
      Set-Item -Path "Env:$name" -Value $saved[$name]
    }
  }
}
