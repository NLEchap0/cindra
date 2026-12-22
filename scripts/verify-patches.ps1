<#
.SYNOPSIS
Validates the Cindra patch series without modifying tracked files.

.DESCRIPTION
Checks every patch in src/patches/ for:
- valid NNNN-kebab-case.patch names and unique sequence numbers;
- UTF-8 without BOM, LF-only line endings, no NUL bytes, non-empty diffs;
- safe repository-relative paths (no absolute paths, "..", .git/ or out/);
- no obvious private-key material;
- clean cumulative application from HEAD using a temporary Git index
  (the Chromium working tree and real index are never touched);
- whether the current working tree already has the series applied
  (reverse check, informational).

Usage:
  powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify-patches.ps1
  powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify-patches.ps1 -SkipCheckout
#>
param(
  [string]$PatchDir,
  [string]$Checkout,
  [switch]$SkipCheckout
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $PatchDir) { $PatchDir = Join-Path (Join-Path $root 'src') 'patches' }
if (-not $Checkout) { $Checkout = Join-Path (Join-Path $root 'chromium') 'src' }

function Invoke-Git {
  param([string[]]$Arguments)
  $eap = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  try {
    $output = & git @Arguments 2>&1 | Out-String
    $code = $LASTEXITCODE
  } finally {
    $ErrorActionPreference = $eap
  }
  return [pscustomobject]@{ Exit = $code; Output = $output.Trim() }
}

function Test-SafeRepoPath {
  param([string]$Path)
  if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
  if ($Path.StartsWith('/') -or $Path.StartsWith('\')) { return $false }
  if ($Path -match '(^|/)\.\.(/|$)') { return $false }
  if ($Path -match '^\.git(/|$)') { return $false }
  if ($Path -match '^out(/|$)') { return $false }
  if ($Path -match '\\') { return $false }
  return $true
}

if (-not (Test-Path -LiteralPath $PatchDir -PathType Container)) {
  throw "Patch directory not found: $PatchDir"
}

$patches = @(Get-ChildItem -LiteralPath $PatchDir -Filter '*.patch' -File | Sort-Object Name)
if ($patches.Count -eq 0) {
  throw "No .patch files found in $PatchDir"
}

$seenNumbers = @{}
$totalFiles = 0
foreach ($patch in $patches) {
  if ($patch.Name -notmatch '^(\d{4})-([a-z0-9]+(?:-[a-z0-9]+)*)\.patch$') {
    throw "Invalid patch filename: $($patch.Name) (expected NNNN-kebab-case.patch)"
  }
  $number = [int]$Matches[1]
  if ($number -lt 1) { throw "Patch $($patch.Name): number must be >= 0001" }
  if ($seenNumbers.ContainsKey($number)) {
    throw "Duplicate patch number $('{0:D4}' -f $number): $($seenNumbers[$number]) and $($patch.Name)"
  }
  $seenNumbers[$number] = $patch.Name

  $bytes = [IO.File]::ReadAllBytes($patch.FullName)
  if ($bytes.Length -eq 0) { throw "Patch $($patch.Name) is empty" }
  if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
    throw "Patch $($patch.Name) has a UTF-8 BOM (export with scripts/export-patch.ps1)"
  }
  $text = [Text.Encoding]::UTF8.GetString($bytes)
  if ($text.IndexOf([char]0) -ge 0) { throw "Patch $($patch.Name) contains NUL bytes" }
  if ($text.Contains("`r`n")) { throw "Patch $($patch.Name) contains CRLF line endings (expected LF only)" }
  if ($text -match '(?im)^-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----') {
    throw "Patch $($patch.Name) appears to contain private key material"
  }

  $diffMatches = [regex]::Matches($text, '(?m)^diff --git a/(.+) b/(.+)$')
  if ($diffMatches.Count -eq 0) { throw "Patch $($patch.Name) has no 'diff --git' headers" }
  foreach ($m in $diffMatches) {
    $left = $m.Groups[1].Value.Trim()
    $right = $m.Groups[2].Value.Trim()
    if (-not (Test-SafeRepoPath $left) -or -not (Test-SafeRepoPath $right)) {
      throw "Patch $($patch.Name) contains an unsafe path: '$left' -> '$right'"
    }
    if ($left -ne $right) {
      throw "Patch $($patch.Name) renames '$left' to '$right' (split renames or update verify-patches.ps1 deliberately)"
    }
  }
  foreach ($m in [regex]::Matches($text, '(?m)^(?:rename from|rename to|copy from|copy to) (.+)$')) {
    if (-not (Test-SafeRepoPath $m.Groups[1].Value.Trim())) {
      throw "Patch $($patch.Name) contains an unsafe path operation: '$($m.Groups[1].Value.Trim())'"
    }
  }
  $totalFiles += $diffMatches.Count
}

$numbers = @($seenNumbers.Keys | Sort-Object)
$minNumber = $numbers[0]
$maxNumber = $numbers[-1]
$gapCount = ($maxNumber - $minNumber + 1) - $numbers.Count
Write-Host ("verify-patches: {0} patches ({1:D4}..{2:D4}), {3} file diffs{4}" -f `
  $patches.Count, $minNumber, $maxNumber, $totalFiles, $(if ($gapCount -gt 0) { ", $gapCount numbering gap(s) allowed" } else { '' }))
Write-Host 'hygiene: OK (names, numbers, UTF-8/LF, paths, no private keys)'

if ($SkipCheckout) {
  Write-Host 'clean apply from HEAD: SKIP (-SkipCheckout)'
  Write-Host '== verify-patches: PASS =='
  exit 0
}

if (-not (Test-Path -LiteralPath (Join-Path $Checkout '.git'))) {
  throw "Chromium checkout not found at $Checkout (use -SkipCheckout for hygiene-only checks)"
}

$base = Invoke-Git @('-C', $Checkout, 'rev-parse', '--short', 'HEAD')
if ($base.Exit -ne 0) { throw "Cannot resolve HEAD in $Checkout (git exit $($base.Exit))" }

# Validate clean cumulative application against HEAD in an isolated index.
# The real checkout index and working tree remain untouched.
$tempIndex = Join-Path ([IO.Path]::GetTempPath()) ('cindra-patch-index-' + [guid]::NewGuid().ToString('N'))
$previousIndex = [Environment]::GetEnvironmentVariable('GIT_INDEX_FILE', 'Process')
$appliedCount = 0
$treeHash = ''
try {
  [Environment]::SetEnvironmentVariable('GIT_INDEX_FILE', $tempIndex, 'Process')
  $r = Invoke-Git @('-C', $Checkout, 'read-tree', 'HEAD')
  if ($r.Exit -ne 0) { throw "git read-tree HEAD failed: $($r.Output)" }

  foreach ($patch in $patches) {
    $check = Invoke-Git @('-C', $Checkout, 'apply', '--cached', '--check', '--whitespace=nowarn', $patch.FullName)
    if ($check.Exit -ne 0) {
      throw "Patch $($patch.Name) does not apply cleanly on HEAD $($base.Output): $($check.Output)"
    }
    $apply = Invoke-Git @('-C', $Checkout, 'apply', '--cached', '--whitespace=nowarn', $patch.FullName)
    if ($apply.Exit -ne 0) {
      throw "Patch $($patch.Name) failed to apply to the temporary index: $($apply.Output)"
    }
    $appliedCount++
  }
  $tree = Invoke-Git @('-C', $Checkout, 'write-tree')
  if ($tree.Exit -eq 0) { $treeHash = ($tree.Output -split "`n" | Select-Object -First 1).Trim() }
} finally {
  [Environment]::SetEnvironmentVariable('GIT_INDEX_FILE', $previousIndex, 'Process')
  foreach ($artifact in @($tempIndex, ($tempIndex + '.lock'))) {
    if ($artifact -and (Test-Path -LiteralPath $artifact)) {
      Remove-Item -LiteralPath $artifact -Force -ErrorAction SilentlyContinue
    }
  }
}

Write-Host ("clean apply from HEAD: OK ({0}/{1} patches, base {2}{3})" -f `
  $appliedCount, $patches.Count, $base.Output, $(if ($treeHash) { ", tree $treeHash" } else { '' }))

# Informational: does the working tree currently have each patch applied?
$reverseCount = 0
foreach ($patch in $patches) {
  $rev = Invoke-Git @('-C', $Checkout, 'apply', '--check', '--reverse', '--whitespace=nowarn', $patch.FullName)
  if ($rev.Exit -eq 0) { $reverseCount++ }
}
$worktreeState = if ($reverseCount -eq $patches.Count) { 'applied' } elseif ($reverseCount -eq 0) { 'not applied / clean trial tree' } else { "partially applied ($reverseCount/$($patches.Count))" }
Write-Host ("working tree: {0}" -f $worktreeState)

Write-Host '== verify-patches: PASS =='
exit 0
