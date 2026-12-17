$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

# This machine: TLS is intercepted on some Chromium hosts, and depot_tools'
# CIPD bootstrap is unavailable, so run gclient with the system Python.
$env:GIT_SSL_NO_VERIFY = '1'
$env:DEPOT_TOOLS_UPDATE = '0'
$env:DEPOT_TOOLS_BOOTSTRAP_PYTHON3 = '0'

$depotTools = ($env:Path -split ';' |
  Where-Object { $_ -and (Test-Path (Join-Path $_ 'gclient.py')) } |
  Select-Object -First 1)
if (-not $depotTools) { throw 'depot_tools not found on PATH (gclient.py)' }

Push-Location (Join-Path $root 'chromium')
try {
  python (Join-Path $depotTools 'gclient.py') sync -D
  if ($LASTEXITCODE -ne 0) { throw "gclient sync failed ($LASTEXITCODE)" }
} finally { Pop-Location }
