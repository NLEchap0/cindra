# Cindra UI audit - automated checks that need no human eye.
# Parts:
#   A. Brand assets: PNG/ICO/SVG integrity and dimensions.
#   B. Lava palette contrast (WCAG) for every text/indicator pair in the tokens.
#   C. Built browser smoke check: launch the browser, verify the window paints
#      non-trivial content, optionally capture the window to the exploration
#      screenshot (only with -SaveScreenshot; never overwrites tracked files by
#      default). The default executable is out/Release/chrome.exe when present,
#      otherwise out/Dev/chrome.exe; pass -Exe to choose another build.
# With -CheckLavaUi it also verifies the built window uses the warm dark Lava
# surface (toolbar area) and the ground tone in the content area.
# Usage: powershell -File scripts/ui-audit.ps1 [-SkipBrowser] [-Exe <path>] [-SaveScreenshot] [-CheckLavaUi]
param(
  [switch]$SkipBrowser,
  [string]$Exe,
  [switch]$SaveScreenshot,
  [switch]$CheckLavaUi
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class Win32 {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hWnd, IntPtr hdc, uint flags);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int cmd);
  public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
}
"@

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
function Blend([string]$fg, [double]$alpha, [string]$bg) {
  $fh = $fg.TrimStart('#'); $bh = $bg.TrimStart('#')
  $parts = 0, 2, 4 | ForEach-Object {
    $f = [Convert]::ToInt32($fh.Substring($_, 2), 16)
    $b = [Convert]::ToInt32($bh.Substring($_, 2), 16)
    '{0:X2}' -f [int][Math]::Round($alpha * $f + (1 - $alpha) * $b)
  }
  return '#' + ($parts -join '')
}
$ground = '#16120F'; $panel = '#201A16'; $panel2 = '#1A1512'; $ember = '#FF7A45'
$pairs = @(
  @('ink on ground', '#F2E9E1', $ground, 4.5),
  @('ink on panel', '#F2E9E1', $panel, 4.5),
  @('ink on panel-2', '#F2E9E1', $panel2, 4.5),
  @('muted on ground', '#9A8B7E', $ground, 4.5),
  @('muted on panel', '#9A8B7E', $panel, 4.5),
  @('muted on panel-2', '#9A8B7E', $panel2, 4.5),
  @('ember on ground', $ember, $ground, 3.0),
  @('ember on panel', $ember, $panel, 3.0),
  @('ground on ember', $ground, $ember, 4.5),
  @('danger on ground', '#E5533D', $ground, 3.0),
  @('warn on ground', '#E8A33D', $ground, 3.0),
  @('ok on ground', '#8FBF7A', $ground, 3.0),
  @('focus ring on ground', (Blend $ember 0.85 $ground), $ground, 3.0)
)
foreach ($p in $pairs) {
  $r = Ratio $p[1] $p[2]
  Check $p[0] ($r -ge $p[3]) "ratio $r (min $($p[3]))"
}

# ---------- C. built browser ----------
"== C. built browser =="
if (-not $Exe) {
  $release = Join-Path $root 'chromium\src\out\Release\chrome.exe'
  $dev = Join-Path $root 'chromium\src\out\Dev\chrome.exe'
  $Exe = if (Test-Path -LiteralPath $release) { $release } else { $dev }
}
if ($SkipBrowser) {
  'SKIP  browser checks (-SkipBrowser)'
} else {
  Check 'built chrome.exe exists' (Test-Path -LiteralPath $Exe) $Exe
}
if (-not $SkipBrowser -and (Test-Path -LiteralPath $Exe)) {
  $exeDir = Split-Path -Parent $Exe
  $profile = Join-Path $env:TEMP 'cindra-audit-profile'
  $p = $null
  try {
    $p = Start-Process $Exe -ArgumentList @("--user-data-dir=`"$profile`"", '--no-first-run', '--no-default-browser-check', '--window-size=1280,800') -PassThru
    Start-Sleep -Seconds 12
    $proc = Get-Process -Id $p.Id -ErrorAction SilentlyContinue
    Check 'chrome.exe runs' ($null -ne $proc)
    if ($proc) {
      $h = [IntPtr]::Zero
      for ($i = 0; $i -lt 20 -and $h -eq [IntPtr]::Zero; $i++) {
        $proc.Refresh()
        $h = $proc.MainWindowHandle
        if ($h -eq [IntPtr]::Zero) { Start-Sleep -Seconds 1 }
      }
      Check 'chrome window handle' ($h -ne [IntPtr]::Zero)
      if ($h -ne [IntPtr]::Zero) {
        [Win32]::ShowWindow($h, 6) | Out-Null   # SW_MINIMIZE
        Start-Sleep -Milliseconds 400
        [Win32]::ShowWindow($h, 9) | Out-Null   # SW_RESTORE
        [Win32]::SetForegroundWindow($h) | Out-Null
        Start-Sleep -Milliseconds 900
        $rect = New-Object 'Win32+RECT'
        [Win32]::GetWindowRect($h, [ref]$rect) | Out-Null
        $w = $rect.Right - $rect.Left
        $ht = $rect.Bottom - $rect.Top
        Check 'window rect sane' ($w -gt 200 -and $ht -gt 200) "${w}x${ht}"

        # PrintWindow renders the window itself, independent of focus/z-order.
        $bmp = [System.Drawing.Bitmap]::new($w, $ht)
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $hdc = $g.GetHdc()
        $printed = [Win32]::PrintWindow($h, $hdc, 2)   # PW_RENDERFULLCONTENT
        $g.ReleaseHdc($hdc)
        $g.Dispose()
        $colors = @{}
        for ($x = 10; $x -lt $w - 10; $x += 97) {
          for ($y = 10; $y -lt $ht - 10; $y += 61) {
            $colors[$bmp.GetPixel($x, $y).ToArgb()] = $true
          }
        }
        $distinct = $colors.Count
        Check 'PrintWindow rendered content' ($printed -and $distinct -gt 3) "distinct colours=$distinct"
        if (-not ($printed -and $distinct -gt 3)) {
          # Fallback: plain screen capture of the rect.
          $g = [System.Drawing.Graphics]::FromImage($bmp)
          $g.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size)
          $g.Dispose()
        }
        if ($CheckLavaUi) {
          # Average the toolbar strip (top 12-46 px, inset horizontally) and the
          # lower content area; Lava is warm dark (ground 22,18,15 / panel 32,26,22).
          function RegionAverage($bitmap, [int]$x0, [int]$y0, [int]$x1, [int]$y1) {
            $sr = 0; $sg = 0; $sb = 0; $n = 0
            $stepX = [Math]::Max(1, [int](($x1 - $x0) / 40))
            $stepY = [Math]::Max(1, [int](($y1 - $y0) / 8))
            for ($x = $x0; $x -lt $x1; $x += $stepX) {
              for ($y = $y0; $y -lt $y1; $y += $stepY) {
                $c = $bitmap.GetPixel($x, $y)
                $sr += $c.R; $sg += $c.G; $sb += $c.B; $n++
              }
            }
            if ($n -eq 0) { return @(0, 0, 0) }
            return @([Math]::Round($sr / $n), [Math]::Round($sg / $n), [Math]::Round($sb / $n))
          }
          $barY0 = [Math]::Min(12, [int]($ht * 0.05))
          $barY1 = [Math]::Min(46, [int]($ht * 0.15))
          $bar = RegionAverage $bmp ([int]($w * 0.1)) $barY0 ([int]($w * 0.9)) $barY1
          $barWarmDark = ($bar[0] -lt 70 -and $bar[1] -lt 64 -and $bar[2] -lt 58 -and $bar[0] -ge $bar[1] -and $bar[1] -ge $bar[2])
          Check 'Lava toolbar surface is warm dark' $barWarmDark "avg rgb=$($bar[0]),$($bar[1]),$($bar[2])"
          $content = RegionAverage $bmp ([int]($w * 0.05)) ([int]($ht * 0.65)) ([int]($w * 0.95)) ([int]($ht * 0.95))
          $contentDark = ($content[0] -lt 60 -and $content[1] -lt 56 -and $content[2] -lt 52)
          Check 'Lava content surface is dark' $contentDark "avg rgb=$($content[0]),$($content[1]),$($content[2])"
        }
        if ($SaveScreenshot) {
          $shot = Join-Path $root 'docs\ui-exploration\build-window.png'
          $bmp.Save($shot, [System.Drawing.Imaging.ImageFormat]::Png)
          "screenshot saved: $shot"
        }
        $bmp.Dispose()
      }
    }
  } finally {
    if ($p) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
    # Stop any child processes started from this build directory so a failed
    # check never leaves a browser running.
    $children = Get-CimInstance Win32_Process -Filter "Name='chrome.exe'" -ErrorAction SilentlyContinue |
      Where-Object { $_.ExecutablePath -like "$exeDir*" }
    foreach ($c in $children) { Stop-Process -Id $c.ProcessId -Force -ErrorAction SilentlyContinue }
  }
}

"== summary: $pass pass, $fail fail =="
if ($fail -gt 0) { exit 1 }
