# Replaces the Windows Chromium branding icons in the checkout with Lava assets
# from branding/. Idempotent: rerunning produces the same files.
# Usage: powershell -File scripts/apply-branding-icons.ps1 [-SrcRoot <checkout>]
param([string]$SrcRoot)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $SrcRoot) { $SrcRoot = Join-Path $root 'chromium\src' }
if (-not (Test-Path -LiteralPath $SrcRoot)) { throw "Chromium checkout not found at $SrcRoot" }
$branding = Join-Path $root 'branding'
Add-Type -AssemblyName System.Drawing

function Resize-Png([string]$source, [string]$target, [int]$size) {
  $image = [System.Drawing.Image]::FromFile($source)
  try {
    $bitmap = [System.Drawing.Bitmap]::new($size, $size)
    try {
      $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
      try {
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $graphics.DrawImage($image, 0, 0, $size, $size)
      } finally { $graphics.Dispose() }
      $bitmap.Save($target, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally { $bitmap.Dispose() }
  } finally { $image.Dispose() }
}

$jobs = @(
  @{ Source = 'png\cindra-256.png'; Target = 'chrome\app\theme\chromium\win\tiles\Logo.png'; Size = 600 },
  @{ Source = 'png\cindra-256.png'; Target = 'chrome\app\theme\chromium\win\tiles\SmallLogo.png'; Size = 176 }
)
foreach ($job in $jobs) {
  $target = Join-Path $SrcRoot $job.Target
  if (-not (Test-Path -LiteralPath (Split-Path -Parent $target))) { throw "Target folder missing: $target" }
  Resize-Png (Join-Path $branding $job.Source) $target $job.Size
  Write-Host "icon  $($job.Target) ($($job.Size)x$($job.Size))"
}

$copies = @(
  @{ Source = 'png\cindra-48.png'; Target = 'chrome\app\theme\chromium\product_logo_48.png' },
  @{ Source = 'png\cindra-16.png'; Target = 'chrome\app\theme\default_100_percent\chromium\product_logo_16.png' },
  @{ Source = 'png\cindra-32.png'; Target = 'chrome\app\theme\default_100_percent\chromium\product_logo_32.png' },
  @{ Source = 'cindra.ico'; Target = 'chrome\installer\mini_installer\mini_installer.ico' }
)
foreach ($copy in $copies) {
  $target = Join-Path $SrcRoot $copy.Target
  if (-not (Test-Path -LiteralPath (Split-Path -Parent $target))) { throw "Target folder missing: $target" }
  Copy-Item -LiteralPath (Join-Path $branding $copy.Source) -Destination $target -Force
  Write-Host "icon  $($copy.Target)"
}
