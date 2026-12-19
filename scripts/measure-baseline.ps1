# Measures Cindra startup and idle RAM for the M2 baseline.
# Usage: powershell -File scripts/measure-baseline.ps1 [-Runs 3] [-Tabs 10]
param([int]$Runs = 3, [int]$Tabs = 10)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $root 'chromium\src\out\Dev\chrome.exe'
$profile = 'E:\Tools\cindra-baseline-profile'
if (-not (Test-Path $exe)) { throw "Missing $exe - build first." }

$urls = @('about:blank') * $Tabs
$results = @()
for ($i = 0; $i -lt $Runs; $i++) {
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $p = Start-Process $exe -ArgumentList (@("--user-data-dir=$profile", '--no-first-run', '--no-default-browser-check') + $urls) -PassThru
  $handle = [IntPtr]::Zero
  while ($sw.Elapsed.TotalSeconds -lt 90) {
    $proc = Get-Process -Id $p.Id -ErrorAction SilentlyContinue
    if ($proc) { $proc.Refresh(); if ($proc.MainWindowHandle -ne [IntPtr]::Zero) { $handle = $proc.MainWindowHandle; break } }
    Start-Sleep -Milliseconds 50
  }
  $sw.Stop()
  Start-Sleep -Seconds 6
  $procs = Get-CimInstance Win32_Process -Filter "Name='chrome.exe'" | Where-Object { $_.ExecutablePath -like "$root*" }
  $ram = 0
  foreach ($c in $procs) { $gp = Get-Process -Id $c.ProcessId -ErrorAction SilentlyContinue; if ($gp) { $ram += $gp.WorkingSet64 } }
  $results += [pscustomobject]@{
    Run = $i + 1
    StartupMs = [math]::Round($sw.Elapsed.TotalMilliseconds)
    IdleRamMB = [math]::Round($ram / 1MB)
    Processes = ($procs | Measure-Object).Count
  }
  Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
  Start-Sleep -Seconds 3
}
$results | Format-Table -AutoSize
$avgStart = [math]::Round(($results | Measure-Object StartupMs -Average).Average)
$avgRam = [math]::Round(($results | Measure-Object IdleRamMB -Average).Average)
"AVG startup ${avgStart} ms, ${avgRam} MB with $Tabs tabs"
