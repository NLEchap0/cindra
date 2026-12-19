<#
.SYNOPSIS
Applies the patch series in src/patches/ to the Chromium checkout, in order.

.DESCRIPTION
Patches already applied (reverse check succeeds) are skipped. Patches are
applied with `git apply --3way`. A patch that does not apply stops the series:
because --3way performs a merge, a conflicting patch leaves conflict markers
and unmerged index entries in chromium/src, which must be resolved by hand
before regenerating the patch with scripts/export-patch.ps1 -Number.
#>
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root 'chromium\src'
$patchDir = Join-Path $root 'src\patches'

if (-not (Test-Path -LiteralPath (Join-Path $src '.git'))) {
  throw "Chromium checkout not found at $src"
}

# A previous failed --3way merge leaves unmerged entries; applying more
# patches on top of them would only produce confusing failures.
$unmerged = @()
$eap = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
$unmerged = @(& git -C $src diff --name-only --diff-filter=U 2>$null)
$ErrorActionPreference = $eap
if ($unmerged.Count -gt 0) {
  throw "Unresolved merge conflicts in chromium/src ($($unmerged -join ', ')). Resolve them first, then re-run."
}

$patches = @(Get-ChildItem -Path $patchDir -Filter '*.patch' -File | Sort-Object Name)
if ($patches.Count -eq 0) {
  Write-Host "No patches in $patchDir"
  return
}

$applied = 0
$skipped = 0
foreach ($patch in $patches) {
  $ErrorActionPreference = 'Continue'
  & git -C $src apply --check --reverse $patch.FullName 2>$null
  $reversed = $LASTEXITCODE
  $ErrorActionPreference = 'Stop'
  if ($reversed -eq 0) {
    Write-Host "[skip]  $($patch.Name) (already applied)"
    $skipped++
    continue
  }

  Write-Host "[apply] $($patch.Name)"
  & git -C $src apply --3way $patch.FullName
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to apply $($patch.Name) (git exit $LASTEXITCODE). Conflicts may be left in $src; resolve them, then regenerate the patch with scripts/export-patch.ps1 -Number. Series stopped here."
  }
  $applied++
}

Write-Host "Done: $applied applied, $skipped already applied."
