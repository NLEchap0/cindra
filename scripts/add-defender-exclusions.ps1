# Adds Windows Defender exclusions for the Chromium checkout and build output.
# Run elevated. Verifies the paths exist before adding them and exits non-zero
# on failure so a caller can tell the exclusions were not applied.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$paths = @(
  (Join-Path $root 'chromium'),
  (Join-Path $root 'chromium\src\out')
)
$missing = @($paths | Where-Object { -not (Test-Path -LiteralPath $_) })
if ($missing.Count -gt 0) {
  Write-Error "Build paths not found: $($missing -join ', ')."
  exit 1
}
try {
  Add-MpPreference -ExclusionPath $paths
  Write-Host "OK $(Get-Date -Format s): Defender exclusions added for $($paths -join ', ')"
} catch {
  Write-Error "Failed to add Defender exclusions: $($_.Exception.Message)"
  exit 1
}
