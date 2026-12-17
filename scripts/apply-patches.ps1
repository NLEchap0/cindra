<#
.SYNOPSIS
Applies the patch series in src/patches/ to the Chromium checkout, in order.

.DESCRIPTION
Patches already applied (reverse check succeeds) are skipped. The script stops
at the first patch that does not apply and leaves the checkout as it is, so the
conflict can be resolved by hand and the patch regenerated.
#>
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root 'chromium\src'
$patchDir = Join-Path $root 'src\patches'

if (-not (Test-Path -LiteralPath (Join-Path $src '.git'))) {
  throw "Chromium checkout not found at $src"
}

$patches = @(Get-ChildItem -Path $patchDir -Filter '*.patch' -File | Sort-Object Name)
if ($patches.Count -eq 0) {
  Write-Host "No patches in $patchDir"
  return
}

$applied = 0
$skipped = 0
foreach ($patch in $patches) {
  $eap = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  & git -C $src apply --check --reverse $patch.FullName 2>$null
  $reversed = $LASTEXITCODE
  $ErrorActionPreference = $eap
  if ($reversed -eq 0) {
    Write-Host "[skip]  $($patch.Name) (already applied)"
    $skipped++
    continue
  }

  Write-Host "[apply] $($patch.Name)"
  & git -C $src apply --3way $patch.FullName
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to apply $($patch.Name) (git exit $LASTEXITCODE). Resolve the conflicts in $src, then regenerate the patch with scripts/export-patch.ps1 -Number. Series stopped here."
  }
  $applied++
}

Write-Host "Done: $applied applied, $skipped already applied."
