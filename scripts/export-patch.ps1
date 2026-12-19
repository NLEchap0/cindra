<#
.SYNOPSIS
Exports local changes in the Chromium checkout as a numbered patch in src/patches/.

.DESCRIPTION
Diffs the given files in chromium/src against HEAD (so staged changes from
apply-patches.ps1 are included) and writes NNNN-<Name>.patch. Untracked files
are included via intent-to-add, and the index is restored afterwards.

.PARAMETER Files
Paths relative to the Chromium repository root (chromium/src).

.PARAMETER Name
Short kebab-case description, e.g. "disable-sync-service".

.PARAMETER Number
Optional. Overwrites the existing patch with this number instead of appending
a new one. Use it to regenerate a patch after editing the checkout.
#>
param(
  [Parameter(Mandatory = $true)]
  [string[]]$Files,

  [Parameter(Mandatory = $true)]
  [ValidatePattern('^[a-z0-9]+(-[a-z0-9]+)*$')]
  [string]$Name,

  [ValidateRange(1, 9999)]
  [int]$Number
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root 'chromium\src'
$patchDir = Join-Path $root 'src\patches'

if (-not (Test-Path -LiteralPath (Join-Path $src '.git'))) {
  throw "Chromium checkout not found at $src"
}
New-Item -ItemType Directory -Force -Path $patchDir | Out-Null

if ($PSBoundParameters.ContainsKey('Number')) {
  $num = $Number
} else {
  $max = 0
  foreach ($p in Get-ChildItem -Path $patchDir -Filter '*.patch' -File) {
    if ($p.Name -match '^(\d{4})-') { $max = [Math]::Max($max, [int]$Matches[1]) }
  }
  $num = $max + 1
  if ($num -gt 9999) { throw 'Patch numbering exhausted (9999).' }
}

# Fixed-width prefix keeps lexical and numeric order identical.
$prefix = '{0:D4}' -f $num
$target = Join-Path $patchDir "$prefix-$Name.patch"
$tmp = [IO.Path]::GetTempFileName()
$intentAdded = @()

try {
  foreach ($f in $Files) {
    $known = @(& git -C $src ls-files -- $f)
    if ($known.Count -eq 0) {
      if (-not (Test-Path -LiteralPath (Join-Path $src $f) -PathType Leaf)) {
        throw "File not found in checkout: $f"
      }
      & git -C $src add -N -- $f
      if ($LASTEXITCODE -ne 0) { throw "git add -N failed for $f" }
      $intentAdded += $f
    }
  }

  # git writes the bytes itself, so the patch is plain UTF-8 without a BOM.
  & git -C $src diff --binary --output=$tmp HEAD -- @Files
  if ($LASTEXITCODE -ne 0) { throw "git diff failed ($LASTEXITCODE)" }
  if ((Get-Item -LiteralPath $tmp).Length -eq 0) {
    throw "No changes found in: $($Files -join ', ')"
  }

  # Write the new patch before removing older files with the same number so a
  # failed move never loses the existing patch.
  Move-Item -LiteralPath $tmp -Destination $target -Force
  if ($PSBoundParameters.ContainsKey('Number')) {
    Get-ChildItem -Path $patchDir -Filter "$prefix-*.patch" -File |
      Where-Object { $_.FullName -ne $target } | Remove-Item
  }
  Write-Host "Wrote $target"
} finally {
  if ($intentAdded.Count -gt 0) {
    & git -C $src reset -q -- @intentAdded
  }
  if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
}
