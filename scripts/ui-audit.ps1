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
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hWnd, IntPtr hdc, uint flags);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int cmd);
  public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
}
"@
# Become DPI-aware before starting the browser and measuring window bounds so
# PrintWindow captures the full physical window on scaled Windows displays
# (for example 125% scaling). Without this, GetWindowRect/PrintWindow are
# virtualised and crop the right/bottom part of the screenshot.
try { [Win32]::SetProcessDPIAware() | Out-Null } catch { }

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
  return ($a + 0.05) / ($b + 0.05)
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
$ground = '#16120F'; $panel2 = '#1A1512'; $panel = '#201A16'
$panel3 = '#271F1A'; $panel4 = '#2E241E'
$ink = '#F2E9E1'; $muted = '#A99B8D'; $ember = '#FF7A45'
$emberHover = '#FF9165'; $emberPressed = '#F06532'; $emberDeep = '#A8431F'
$control = '#85705C'; $lineHover = '#B39C88'
$danger = '#FF7468'; $warn = '#F2B85A'; $ok = '#A3D28D'
$pairs = @(
  @('ink on ground', $ink, $ground, 4.5),
  @('ink on panel-2', $ink, $panel2, 4.5),
  @('ink on panel', $ink, $panel, 4.5),
  @('ink on panel-3', $ink, $panel3, 4.5),
  @('ink on panel-4', $ink, $panel4, 4.5),
  @('muted on ground', $muted, $ground, 4.5),
  @('muted on panel-2', $muted, $panel2, 4.5),
  @('muted on panel', $muted, $panel, 4.5),
  @('muted on panel-3', $muted, $panel3, 4.5),
  @('muted on panel-4', $muted, $panel4, 4.5),
  @('ember on ground', $ember, $ground, 4.5),
  @('ember on panel-2', $ember, $panel2, 4.5),
  @('ember on panel', $ember, $panel, 4.5),
  @('ember on panel-3', $ember, $panel3, 4.5),
  @('ground on ember', $ground, $ember, 4.5),
  @('ground on ember hover', $ground, $emberHover, 4.5),
  @('ground on ember pressed', $ground, $emberPressed, 4.5),
  @('ember deep on ink', $emberDeep, $ink, 4.5),
  @('danger on ground', $danger, $ground, 4.5),
  @('danger on panel', $danger, $panel, 4.5),
  @('danger on panel-3', $danger, $panel3, 4.5),
  @('warn on ground', $warn, $ground, 4.5),
  @('warn on panel', $warn, $panel, 4.5),
  @('ok on ground', $ok, $ground, 4.5),
  @('ok on panel', $ok, $panel, 4.5),
  @('control border on ground', $control, $ground, 3.0),
  @('control border on panel-2', $control, $panel2, 3.0),
  @('control border on panel', $control, $panel, 3.0),
  @('control border on panel-3', $control, $panel3, 3.0),
  @('control border on panel-4', $control, $panel4, 3.0),
  @('control hover border on panel', $lineHover, $panel, 3.0),
  @('focus ring on ground', $ember, $ground, 3.0),
  @('focus ring on panel-2', $ember, $panel2, 3.0),
  @('focus ring on panel', $ember, $panel, 3.0),
  @('focus ring on panel-3', $ember, $panel3, 3.0)
)
foreach ($p in $pairs) {
  $r = Ratio $p[1] $p[2]
  Check $p[0] ($r -ge $p[3]) "ratio $([Math]::Round($r, 2)) (min $($p[3]))"
}

"== B2. NTP accessibility contract =="
$cssPath = Join-Path $root 'src\overrides\new_tab_page\cindra_ntp.css'
$tplPath = Join-Path $root 'src\overrides\new_tab_page\new_tab_page.template.html'
$ntpCss = Get-Content -LiteralPath $cssPath -Raw
$ntpTpl = Get-Content -LiteralPath $tplPath -Raw
Check 'NTP declares dark scheme and forced-colors support' `
  ($ntpCss -match 'color-scheme:\s*dark' -and $ntpCss -match '@media\s*\(forced-colors:\s*active\)')
Check 'NTP supports prefers-contrast and reduced-motion' `
  ($ntpCss -match '@media\s*\(prefers-contrast:\s*more\)' -and $ntpCss -match '@media\s*\(prefers-reduced-motion:\s*reduce\)')
Check 'NTP controls meet 44px targets and 24px checkbox' `
  ($ntpCss -match 'min-height:\s*2\.75rem' -and $ntpCss -match 'min-height:\s*3\.5rem' -and $ntpCss -match 'width:\s*1\.5rem' -and $ntpCss -match 'height:\s*1\.5rem')
Check 'NTP template is semantic and labelled' `
  ($ntpTpl -match '<main\b' -and $ntpTpl -match 'role="search"' -and $ntpTpl -match '<nav\b' -and $ntpTpl -match 'aria-labelledby="wizard-title"' -and $ntpTpl -match 'aria-describedby="wizard-lead"')
Check 'NTP does not steal initial focus' ($ntpTpl -notmatch '\bautofocus\b')
Check 'NTP selection uses a shape as well as colour' `
  ($ntpCss -match '\.setup-check::before' -and $ntpCss -match '\.setup-check:checked')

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
