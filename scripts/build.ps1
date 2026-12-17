param([string]$Config = 'Dev')
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root 'chromium\src'
$argsFile = Join-Path $root ("src\args\" + $Config.ToLower() + ".gn")
if (-not (Test-Path $argsFile)) { throw "Missing args file: $argsFile" }
foreach ($tool in 'gn', 'ninja') {
  if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) { throw "$tool not found on PATH" }
}
Push-Location $src
try {
  # Let gn read args.gn: passing quoted values through --args gets mangled on Windows PowerShell.
  $outDir = "out\$Config"
  New-Item -ItemType Directory -Force $outDir | Out-Null
  Copy-Item -LiteralPath $argsFile -Destination (Join-Path $outDir 'args.gn') -Force
  gn gen $outDir
  if ($LASTEXITCODE -ne 0) { throw "gn gen failed ($LASTEXITCODE)" }
  ninja -C $outDir chrome
  if ($LASTEXITCODE -ne 0) { throw "ninja failed ($LASTEXITCODE)" }
} finally { Pop-Location }
