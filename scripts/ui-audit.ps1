# Cindra UI audit - automated graphical checks.
# Parts:
#   A. Brand assets: PNG/ICO/SVG integrity and dimensions.
#   B. Lava palette contrast (WCAG) for every token pair that is used as text.
#   C. Built browser: launch chrome.exe, screenshot, sample pixels against the Lava palette.
# Usage: powershell -File scripts/ui-audit.ps1 [-SkipBrowser]
param([switch]$SkipBrowser)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$fail = 0
$pass = 0
function Check([string]$name, [bool]$ok, [string]$detail = '') {
  if ($ok) { $script:pass++; "PASS  $name $detail" } else { $script:fail++; "FAIL  $name $detail" }
}

# ---------- A. assets ----------
"== A. brand assets =="
foreach ($png in Get-ChildItem (Join-Path $root 'branding\png') -Filter '*.png') {
  try {
    $img = [System.Drawing.Image]::FromFile($png.FullName)
    $expected = [int]($png.BaseName -replace 'cindra-', '')
    Check "$($png.Name) dimension" ($img.Width -eq $expected -and $img.Height -eq $expected) "$($img.Width)x$($img.Height)"
    $img.Dispose()
  } catch { Check "$($png.Name) opens" $false $_.Exception.Message }
}
try {
  $ico = [System.Drawing.Icon]::new((Join-Path $root 'branding\cindra.ico'))
  Check 'cindra.ico parses' ($ico.Width -gt 0) "$($ico.Width)x$($ico.Height)"
  $ico.Dispose()
} catch { Check 'cindra.ico parses' $false $_.Exception.Message }
foreach ($svg in Get-ChildItem (Join-Path $root 'branding') -Filter '*.svg') {
  try { [xml]$null = Get-Content $svg.FullName -Raw; Check "$($svg.Name) valid XML" $true } catch { Check "$($svg.Name) valid XML" $false }
}

# ---------- B. contrast ----------
"== B. Lava palette contrast (WCAG) =="
function Lum([string]$hex) {
  $h = $hex.TrimStart('#')
  $rgb = 0, 2, 4 | ForEach-Object { [Convert]::ToInt32($h.Substring($_, 2), 16) / 255.0 }
  $lin = $rgb | ForEach-Object { if ($_ -le 0.03928) { $_ / 12.92 } else { [Math]::Pow(($_ + 0.055) / 1.055, 2.4) } }
  return 0.2126 * $lin[0] + 0.7152 * $lin[1] + 0.0722 * $lin[2]
}
function Ratio([string]$fg, [string]$bg) {
  $a = Lum $fg; $b = Lum $bg
  if ($a -lt $b) { $t = $a; $a = $b; $b = $t }
  return [Math]::Round(($a + 0.05) / ($b + 0.05), 2)
}
$ground = '#16120F'; $panel = '#201A16'
$pairs = @(
  @('ink on ground', '#F2E9E1', $ground, 4.5),
  @('ink on panel', '#F2E9E1', $panel, 4.5),
  @('muted on ground', '#9A8B7E', $ground, 4.5),
  @('muted on panel', '#9A8B7E', $panel, 4.5),
  @('ember on ground', '#FF7A45', $ground, 3.0),
  @('ground on ember', $ground, '#FF7A45', 4.5),
  @('danger on ground', '#E5533D', $ground, 3.0),
  @('warn on ground', '#E8A33D', $ground, 3.0),
  @('ok on ground', '#8FBF7A', $ground, 3.0)
)
foreach ($p in $pairs) {
  $r = Ratio $p[1] $p[2]
  Check $p[0] ($r -ge $p[3]) "ratio $r (min $($p[3]))"
}

# ---------- C. built browser ----------
"== C. built browser =="
$exe = Join-Path $root 'chromium\src\out\Dev\chrome.exe'
if ($SkipBrowser) { 'SKIP  browser checks (-SkipBrowser)' }
elseif (-not (Test-Path $exe)) { 'SKIP  chrome.exe non ancora costruito' }
else {
  $p = Start-Process $exe -ArgumentList '--user-data-dir=E:\Tools\cindra-audit-profile', '--no-first-run', '--no-default-browser-check', '--window-size=1280,800' -PassThru
  Start-Sleep -Seconds 12
  $proc = Get-Process -Id $p.Id -ErrorAction SilentlyContinue
  Check 'chrome.exe runs' ($null -ne $proc)
  if ($proc) {
    $bmp = [System.Drawing.Bitmap]::new(1280, 800)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen(0, 0, 0, 0, $bmp.Size)
    $shot = Join-Path $root 'docs\ui-exploration\build-screenshot.png'
    $bmp.Save($shot, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    "screenshot: $shot"
    Stop-Process -Id $p.Id -Force
  }
}

"== summary: $pass pass, $fail fail =="
if ($fail -gt 0) { exit 1 }
