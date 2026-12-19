# Collects a PGO workload with the instrumented build (out/PgoGen) and merges
# the raw profiles into out/pgo/profile.profdata for the phase-2 build.
#
# How it works on Windows (verified in Chromium 162): the browser process writes
# the LLVM_PROFILE_FILE template; sandboxed children write child_pool-0..3
# .profraw files in the same directory and flush them on clean shutdown.
# Never merge the build-tool default_*.profraw files that live in out/PgoGen;
# this script always starts from a fresh raw directory.
#
# Usage:
#   powershell -File scripts/collect-pgo.ps1 [-Exe <path>] [-RunSeconds 180]
#       [-Urls url1,url2] [-RawDir <path>] [-ProfileDir <path>] [-ProfileOut <path>]
param(
  [string]$Exe,
  [int]$RunSeconds = 180,
  [string[]]$Urls,
  [string]$RawDir,
  [string]$ProfileDir,
  [string]$ProfileOut,
  [string]$LlvmProfdata
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root 'chromium\src'
if (-not $Exe) { $Exe = Join-Path $src 'out\PgoGen\chrome.exe' }
if (-not (Test-Path -LiteralPath $Exe)) { throw "Instrumented chrome.exe not found at $Exe" }
$exeDir = Split-Path -Parent $Exe
$workBase = Join-Path $root 'chromium\pgo-work'
if (-not $RawDir) { $RawDir = Join-Path $workBase 'raw' }
if (-not $ProfileDir) { $ProfileDir = Join-Path $workBase 'userdata' }
if (-not $ProfileOut) { $ProfileOut = Join-Path $src 'out\pgo\profile.profdata' }
if (-not $LlvmProfdata) { $LlvmProfdata = Join-Path $src 'third_party\llvm-build\Release+Asserts\bin\llvm-profdata.exe' }
if (-not (Test-Path -LiteralPath $LlvmProfdata)) {
  throw "llvm-profdata.exe not found at $LlvmProfdata. Run: python tools/clang/scripts/update.py --package=coverage_tools"
}
if (-not $Urls -or $Urls.Count -eq 0) {
  $Urls = @(
    'https://it.wikipedia.org/wiki/Windows_11',
    'https://github.com',
    'https://www.rsi.ch',
    'https://developer.mozilla.org',
    'https://www.google.com',
    'https://www.youtube.com',
    'https://stackoverflow.com',
    'https://www.netflix.com',
    'https://mail.google.com',
    'https://www.webdevinnovations.ch'
  )
}

function Get-InstrumentedProcesses {
  Get-CimInstance Win32_Process -Filter "Name='chrome.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.ExecutablePath -and $_.ExecutablePath.StartsWith($exeDir, [StringComparison]::OrdinalIgnoreCase) }
}

$running = @(Get-InstrumentedProcesses)
if ($running.Count -gt 0) { throw "An out/PgoGen instance is already running. Close it first." }

foreach ($dir in @($RawDir, $ProfileDir)) {
  if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
  New-Item -ItemType Directory -Force -Path $dir | Out-Null
}
$profileParent = Split-Path -Parent $ProfileOut
if (-not (Test-Path -LiteralPath $profileParent)) { New-Item -ItemType Directory -Force -Path $profileParent | Out-Null }
if (Test-Path -LiteralPath $ProfileOut) { Remove-Item -LiteralPath $ProfileOut -Force }

$savedEnv = $env:LLVM_PROFILE_FILE
$env:LLVM_PROFILE_FILE = Join-Path $RawDir 'browser-%m-%p.profraw'
$main = $null
$cleanExit = $false
try {
  $args = @("--user-data-dir=`"$ProfileDir`"", '--no-first-run', '--no-default-browser-check') + $Urls
  $main = Start-Process -FilePath $Exe -ArgumentList $args -PassThru
  "workload running for $RunSeconds s (pid $($main.Id))..."
  # Wait for the window and let the pages load and paint.
  Start-Sleep -Seconds $RunSeconds

  # Graceful shutdown: CloseMainWindow sends WM_CLOSE; the profiling build
  # waits for children to flush their child_pool-*.profraw before exiting.
  $closed = $false
  try { $p = Get-Process -Id $main.Id -ErrorAction SilentlyContinue; if ($p) { $closed = $p.CloseMainWindow() } } catch { }
  if ($closed) {
    $deadline = (Get-Date).AddSeconds(120)
    while ((Get-Date) -lt $deadline) {
      if (@(Get-InstrumentedProcesses).Count -eq 0) { $cleanExit = $true; break }
      Start-Sleep -Milliseconds 500
    }
  }
  if (-not $cleanExit) {
    "warning: clean shutdown not confirmed; forcing exit (profiles may be incomplete)"
    foreach ($proc in @(Get-InstrumentedProcesses)) { Stop-Process -Id $proc.ProcessId -Force -ErrorAction SilentlyContinue }
    Start-Sleep -Seconds 3
  }
} finally {
  if ($null -eq $savedEnv) { Remove-Item -Path Env:LLVM_PROFILE_FILE -ErrorAction SilentlyContinue }
  else { $env:LLVM_PROFILE_FILE = $savedEnv }
}

$raw = @(Get-ChildItem -LiteralPath $RawDir -Filter '*.profraw' -File | Sort-Object Name)
if ($raw.Count -eq 0) { throw "No .profraw files collected in $RawDir" }
$rawMB = [math]::Round((($raw | Measure-Object Length -Sum).Sum) / 1MB, 1)
"collected $($raw.Count) raw profile(s), $rawMB MB (clean exit: $cleanExit)"
$raw | ForEach-Object { "  $($_.Name) ($([math]::Round($_.Length / 1MB, 1)) MB)" }

$files = @($raw | ForEach-Object FullName)
& $LlvmProfdata merge -o $ProfileOut @files
if ($LASTEXITCODE -ne 0) { throw "llvm-profdata merge failed ($LASTEXITCODE)" }
if (-not (Test-Path -LiteralPath $ProfileOut)) { throw "Profile not written: $ProfileOut" }
$sizeKB = [math]::Round((Get-Item -LiteralPath $ProfileOut).Length / 1KB)
"merged profile: $ProfileOut ($sizeKB KB)"
if (-not $cleanExit) { exit 2 }
