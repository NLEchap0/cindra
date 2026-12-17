param([string]$Config = 'Dev')
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root 'chromium\src'
$argsFile = Join-Path $root ("src\args\" + $Config.ToLower() + ".gn")
if (-not (Test-Path $argsFile)) { throw "Missing args file: $argsFile" }
$gargs = (Get-Content $argsFile | Where-Object { $_ -match '\S' -and $_ -notmatch '^\s*#' }) -join ' '
Push-Location $src
try {
  gn gen ("out\" + $Config) --args="$gargs"
  if ($LASTEXITCODE -ne 0) { throw "gn gen failed ($LASTEXITCODE)" }
  ninja -C ("out\" + $Config) chrome
  if ($LASTEXITCODE -ne 0) { throw "ninja failed ($LASTEXITCODE)" }
} finally { Pop-Location }
