# Exports the embedded PNG frames of cindra.ico and builds favicon.ico.
# Parses the ICONDIR / ICONDIRENTRY structure directly so every frame keeps its native size.
# Run from any directory: powershell -ExecutionPolicy Bypass -File branding\export-assets.ps1

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Drawing

$brandingDir = $PSScriptRoot
$icoPath     = Join-Path $brandingDir 'cindra.ico'
$pngDir      = Join-Path $brandingDir 'png'
$faviconPath = Join-Path $brandingDir 'favicon.ico'
$faviconSizes = @(16, 24, 32, 48)
$pngSignature = [byte[]](0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A)

if (-not (Test-Path $pngDir)) {
    New-Item -ItemType Directory -Path $pngDir | Out-Null
}

$bytes = [System.IO.File]::ReadAllBytes($icoPath)
if ($bytes.Length -lt 6) {
    throw "Truncated .ico file: $icoPath"
}

# ICONDIR: reserved (2), type (2, 1 = icon), count (2)
$reserved = [BitConverter]::ToUInt16($bytes, 0)
$type     = [BitConverter]::ToUInt16($bytes, 2)
$count    = [BitConverter]::ToUInt16($bytes, 4)
if ($reserved -ne 0 -or $type -ne 1) {
    throw "Not a valid .ico file: $icoPath"
}
if ($bytes.Length -lt (6 + 16 * $count)) {
    throw "Truncated .ico directory: $icoPath"
}

# ICONDIRENTRY is 16 bytes each, starting at offset 6
$entries = @()
for ($i = 0; $i -lt $count; $i++) {
    $o = 6 + 16 * $i
    $w = [int]$bytes[$o];     if ($w -eq 0) { $w = 256 }
    $h = [int]$bytes[$o + 1]; if ($h -eq 0) { $h = 256 }
    $size   = [BitConverter]::ToUInt32($bytes, $o + 8)
    $offset = [BitConverter]::ToUInt32($bytes, $o + 12)

    if ($size -lt $pngSignature.Length -or ([long]$offset + [long]$size) -gt $bytes.Length) {
        throw "Entry $i ($w x $h) points past the end of $icoPath."
    }
    $data = New-Object byte[] $size
    [Array]::Copy($bytes, [int]$offset, $data, 0, [int]$size)

    for ($k = 0; $k -lt $pngSignature.Length; $k++) {
        if ($data[$k] -ne $pngSignature[$k]) {
            throw "Entry $i ($w x $h) is not an embedded PNG; refusing to export it."
        }
    }

    $entries += [pscustomobject]@{ Width = $w; Height = $h; Data = $data }
}

$written = @()

foreach ($e in $entries) {
    $out = Join-Path $pngDir ("cindra-{0}.png" -f $e.Width)
    [System.IO.File]::WriteAllBytes($out, $e.Data)
    $written += $out
}

# Build favicon.ico from the 16/24/32/48 entries, PNG-compressed.
$selected = @($entries | Where-Object { $faviconSizes -contains $_.Width } | Sort-Object Width)
if ($selected.Count -ne $faviconSizes.Count) {
    throw "Expected sizes $($faviconSizes -join ', ') in cindra.ico, found $($selected.Width -join ', ')."
}

$ms = New-Object System.IO.MemoryStream
$bw = New-Object System.IO.BinaryWriter($ms)
$bw.Write([uint16]0)                  # reserved
$bw.Write([uint16]1)                  # type = icon
$bw.Write([uint16]$selected.Count)    # count

$dataOffset = 6 + 16 * $selected.Count
foreach ($e in $selected) {
    $bw.Write([byte]($e.Width -band 0xFF))   # 0 encodes 256 (not used here)
    $bw.Write([byte]($e.Height -band 0xFF))
    $bw.Write([byte]0)                       # color count (0 for >= 8 bpp)
    $bw.Write([byte]0)                       # reserved
    $bw.Write([uint16]1)                     # color planes
    $bw.Write([uint16]32)                    # bits per pixel
    $bw.Write([uint32]$e.Data.Length)        # image size
    $bw.Write([uint32]$dataOffset)           # image offset
    $dataOffset += $e.Data.Length
}
foreach ($e in $selected) {
    $bw.Write($e.Data)
}
$bw.Flush()
[System.IO.File]::WriteAllBytes($faviconPath, $ms.ToArray())
$bw.Dispose()
$ms.Dispose()
$written += $faviconPath

Write-Host "Files written:"
foreach ($f in $written) {
    $info = Get-Item $f
    Write-Host ("  {0} ({1} bytes)" -f $info.FullName, $info.Length)
}
