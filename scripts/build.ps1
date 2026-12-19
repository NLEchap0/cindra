param([ValidateSet('Dev', 'Release', 'PgoGen', 'PgoUse')][string]$Config = 'Dev')
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root 'chromium\src'
$argsFile = Join-Path $root ("src\args\" + $Config.ToLower() + ".gn")
if (-not (Test-Path $argsFile)) { throw "Missing args file: $argsFile" }
# Use the real executables, not depot_tools wrappers (gn.bat/ninja.bat need the CIPD bootstrap).
$gn = (Get-Command gn.exe -ErrorAction SilentlyContinue).Source
$ninja = (Get-Command ninja.exe -ErrorAction SilentlyContinue).Source
if (-not $gn) { throw 'gn.exe not found on PATH' }
if (-not $ninja) { throw 'ninja.exe not found on PATH' }
Push-Location $src
try {
  # Let gn read args.gn: passing quoted values through --args gets mangled on Windows PowerShell.
  $outDir = "out\$Config"
  New-Item -ItemType Directory -Force $outDir | Out-Null
  Copy-Item -LiteralPath $argsFile -Destination (Join-Path $outDir 'args.gn') -Force
  & $gn gen $outDir
  if ($LASTEXITCODE -ne 0) { throw "gn gen failed ($LASTEXITCODE)" }
  & $ninja -C $outDir chrome
  if ($LASTEXITCODE -ne 0) { throw "ninja failed ($LASTEXITCODE)" }
} finally { Pop-Location }
