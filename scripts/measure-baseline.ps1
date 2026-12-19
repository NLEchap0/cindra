# Measures startup and idle RAM for Cindra (default) or any Chromium-based browser.
# Usage:
#   powershell -File scripts/measure-baseline.ps1 [-Runs 3] [-Tabs 10] [-Exe <path>] [-Label name]
param(
  [int]$Runs = 3,
  [int]$Tabs = 10,
  [string]$Exe,
  [string]$Label,
  [string[]]$Urls,
  [int]$SettleSeconds = 6
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $Exe) { $Exe = Join-Path $root 'chromium\src\out\Dev\chrome.exe' }
if (-not $Label) { $Label = if ($Exe -like "*$root*") { 'cindra' } else { 'chrome' } }
$profile = Join-Path 'E:\Tools' "measure-profile-$Label"
if (-not (Test-Path $Exe)) { throw "Missing $Exe - build first." }
$exeDir = Split-Path -Parent $Exe

$pages = @()
for ($i = 0; $i -lt $Tabs; $i++) {
  if ($Urls -and $Urls.Count -gt 0) { $pages += $Urls[$i % $Urls.Count] } else { $pages += 'about:blank' }
}

$urls = $pages
$results = @()
for ($i = 0; $i -lt $Runs; $i++) {
  $procs = Get-CimInstance Win32_Process -Filter "Name='chrome.exe'" | Where-Object { $_.ExecutablePath -like "$exeDir*" }
  if ($procs) { throw "Close the running $Label instance first (or its processes)." }
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $p = Start-Process $Exe -ArgumentList (@("--user-data-dir=$profile", '--no-first-run', '--no-default-browser-check') + $urls) -PassThru
  $handle = [IntPtr]::Zero
  while ($sw.Elapsed.TotalSeconds -lt 90) {
    $proc = Get-Process -Id $p.Id -ErrorAction SilentlyContinue
    if ($proc) { $proc.Refresh(); if ($proc.MainWindowHandle -ne [IntPtr]::Zero) { $handle = $proc.MainWindowHandle; break } }
    Start-Sleep -Milliseconds 50
  }
  $sw.Stop()
  Start-Sleep -Seconds $SettleSeconds
  $list = Get-CimInstance Win32_Process -Filter "Name='chrome.exe'" | Where-Object { $_.ExecutablePath -like "$exeDir*" }
  $ram = 0
  foreach ($c in $list) { $gp = Get-Process -Id $c.ProcessId -ErrorAction SilentlyContinue; if ($gp) { $ram += $gp.WorkingSet64 } }
  $results += [pscustomobject]@{
    Browser = $Label
    Run = $i + 1
    StartupMs = [math]::Round($sw.Elapsed.TotalMilliseconds)
    IdleRamMB = [math]::Round($ram / 1MB)
    Processes = ($list | Measure-Object).Count
  }
  Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
  Start-Sleep -Seconds 3
}
$results | Format-Table -AutoSize
"AVG $Label startup $([math]::Round(($results | Measure-Object StartupMs -Average).Average)) ms, $([math]::Round(($results | Measure-Object IdleRamMB -Average).Average)) MB with $Tabs tabs"
