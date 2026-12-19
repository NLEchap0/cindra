# Generates branding/cindra.ico (multi-size) from the Lava mark, using GDI+.
# Usage: powershell -File branding/make-icon.ps1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$sizes = @(16, 24, 32, 48, 64, 128, 256)
$ground = [System.Drawing.ColorTranslator]::FromHtml('#16120F')
$line = [System.Drawing.ColorTranslator]::FromHtml('#33291F')
$ring = [System.Drawing.ColorTranslator]::FromHtml('#F2E9E1')
$emberA = [System.Drawing.ColorTranslator]::FromHtml('#FFB27A')
$emberB = [System.Drawing.ColorTranslator]::FromHtml('#FF7A45')

$pngs = @()
foreach ($s in $sizes) {
  $bmp = [System.Drawing.Bitmap]::new($s, $s)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

  # rounded ground
  $rad = [Math]::Max(2, $s * 15 / 64)
  $d = 2 * $rad
  $path = [System.Drawing.Drawing2D.GraphicsPath]::new()
  $path.AddArc(0, 0, $d, $d, 180, 90)
  $path.AddArc($s - $d, 0, $d, $d, 270, 90)
  $path.AddArc($s - $d, $s - $d, $d, $d, 0, 90)
  $path.AddArc(0, $s - $d, $d, $d, 90, 90)
  $path.CloseFigure()
  $groundBrush = [System.Drawing.SolidBrush]::new($ground)
  $g.FillPath($groundBrush, $path)
  $groundBrush.Dispose()

  if ($s -ge 32) {
    $linePen = [System.Drawing.Pen]::new($line, [Math]::Max(1, $s / 64))
    $g.DrawPath($linePen, $path)
    $linePen.Dispose()
  }
  $path.Dispose()

  # warm halo
  $halo = $s * 24 / 64
  $haloRect = [System.Drawing.RectangleF]::new(($s - $halo) / 2, ($s - $halo) / 2, $halo, $halo)
  $haloPath = [System.Drawing.Drawing2D.GraphicsPath]::new()
  $haloPath.AddEllipse($haloRect)
  $pgb = [System.Drawing.Drawing2D.PathGradientBrush]::new($haloPath)
  $pgb.CenterColor = [System.Drawing.Color]::FromArgb(70, $emberB)
  $pgb.SurroundColors = [System.Drawing.Color[]]@([System.Drawing.Color]::Transparent)
  $g.FillPath($pgb, $haloPath)
  $pgb.Dispose()
  $haloPath.Dispose()

  # open C ring
  $penW = [Math]::Max(1, $s * 5 / 64)
  $pen = [System.Drawing.Pen]::new($ring, $penW)
  $pen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
  $pen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
  $rr = $s * 13 / 64
  $ringRect = [System.Drawing.RectangleF]::new(($s / 2) - $rr, ($s / 2) - $rr, 2 * $rr, 2 * $rr)
  $g.DrawArc($pen, $ringRect, 46.5, 264.3)
  $pen.Dispose()

  # ember core
  $dot = [Math]::Max(1.5, $s * 8 / 64)
  $dotRect = [System.Drawing.RectangleF]::new(($s - $dot) / 2, ($s - $dot) / 2, $dot, $dot)
  $lgb = [System.Drawing.Drawing2D.LinearGradientBrush]::new($dotRect, $emberA, $emberB, 45)
  $g.FillEllipse($lgb, $dotRect)
  $lgb.Dispose()

  $g.Dispose()
  $ms = [System.IO.MemoryStream]::new()
  $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
  $pngs += , $ms.ToArray()
  $ms.Dispose()
  $bmp.Dispose()
}

$out = Join-Path $PSScriptRoot 'cindra.ico'
$fs = [System.IO.File]::Create($out)
$bw = [System.IO.BinaryWriter]::new($fs)
$bw.Write([UInt16]0); $bw.Write([UInt16]1); $bw.Write([UInt16]$sizes.Count)
$offset = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
  $s = $sizes[$i]
  $bw.Write([Byte]$(if ($s -ge 256) { 0 } else { $s }))
  $bw.Write([Byte]$(if ($s -ge 256) { 0 } else { $s }))
  $bw.Write([Byte]0); $bw.Write([Byte]0)
  $bw.Write([UInt16]1); $bw.Write([UInt16]32)
  $bw.Write([UInt32]$pngs[$i].Length)
  $bw.Write([UInt32]$offset)
  $offset += $pngs[$i].Length
}
foreach ($png in $pngs) { $bw.Write($png) }
$bw.Dispose(); $fs.Dispose()
Write-Host "Wrote $out ($((Get-Item $out).Length) bytes, $($sizes -join '/') px)"
