# Measures startup and idle memory for Cindra or any Chromium-based browser.
#
# StartupMs is launch-to-main-window time (the main-window handle appears
# before first paint; use chrome://histograms/Startup for paint metrics).
# PrivateMB sums each process's private commit (PROCESS_MEMORY_COUNTERS_EX.
# PrivateUsage), the memory reserved by the process including pages that may be
# paged out. PrivateWSMB sums the private working set (resident physical memory
# attributable to each process, matching Task Manager's "Memory (private
# working set)"); trimming a renderer's working set lowers PrivateWSMB while
# PrivateMB stays unchanged. WorkingSetMB is kept as a secondary total,
# comparable with older M3/M4 numbers.
#
# Usage:
#   powershell -File scripts/measure-baseline.ps1 [-Runs 3] [-Tabs 10] [-Exe <path>]
#       [-Label name] [-Urls url1,url2] [-SettleSeconds 6] [-ProfileDir <path>]
#       [-FreshProfile] [-OutFile <csv>]
param(
  [int]$Runs = 3,
  [int]$Tabs = 10,
  [string]$Exe,
  [string]$Label,
  [string[]]$Urls,
  [int]$SettleSeconds = 6,
  [string]$ProfileDir,
  [switch]$FreshProfile,
  [string]$OutFile
)
$ErrorActionPreference = 'Stop'
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class CindraMem {
  [StructLayout(LayoutKind.Sequential)]
  private struct PROCESS_MEMORY_COUNTERS_EX {
    public uint cb;
    public uint PageFaultCount;
    public UIntPtr PeakWorkingSetSize;
    public UIntPtr WorkingSetSize;
    public UIntPtr QuotaPeakPagedPoolUsage;
    public UIntPtr QuotaPagedPoolUsage;
    public UIntPtr QuotaPeakNonPagedPoolUsage;
    public UIntPtr QuotaNonPagedPoolUsage;
    public UIntPtr PagefileUsage;
    public UIntPtr PeakPagefileUsage;
    public UIntPtr PrivateUsage;
  }
  [DllImport("psapi.dll", SetLastError = true)]
  private static extern bool GetProcessMemoryInfo(IntPtr hProcess, out PROCESS_MEMORY_COUNTERS_EX counters, uint cb);
  public static long PrivateBytes(IntPtr handle) {
    PROCESS_MEMORY_COUNTERS_EX counters;
    uint size = (uint)Marshal.SizeOf(typeof(PROCESS_MEMORY_COUNTERS_EX));
    if (!GetProcessMemoryInfo(handle, out counters, size)) return -1;
    return (long)counters.PrivateUsage.ToUInt64();
  }
}
"@

$root = Split-Path -Parent $PSScriptRoot
if (-not $Exe) {
  $release = Join-Path $root 'chromium\src\out\Release\chrome.exe'
  $Exe = if (Test-Path -LiteralPath $release) { $release } else { Join-Path $root 'chromium\src\out\Dev\chrome.exe' }
}
if (-not $Label) { $Label = if ($Exe -like "*$root*") { 'cindra' } else { 'chrome' } }
if (-not $ProfileDir) { $ProfileDir = Join-Path $env:TEMP "cindra-measure\profile-$Label" }
if (-not (Test-Path -LiteralPath $Exe)) { throw "Missing $Exe - build first." }
$exeDir = Split-Path -Parent $Exe
if ($FreshProfile -and (Test-Path -LiteralPath $ProfileDir)) {
  Remove-Item -LiteralPath $ProfileDir -Recurse -Force
}
if (-not (Test-Path -LiteralPath $ProfileDir)) { New-Item -ItemType Directory -Force -Path $ProfileDir | Out-Null }

$pages = @()
for ($i = 0; $i -lt $Tabs; $i++) {
  if ($Urls -and $Urls.Count -gt 0) { $pages += $Urls[$i % $Urls.Count] } else { $pages += 'about:blank' }
}

# Collects only the descendants of the browser process launched by this
# script, so other instances (e.g. the user's own Chrome window) never affect
# the numbers and are never stopped.
function Get-ProcessTree([int]$RootPid) {
  $all = @(Get-CimInstance Win32_Process -Filter "Name='chrome.exe'" -ErrorAction SilentlyContinue)
  $byParent = @{}
  foreach ($proc in $all) {
    $ppid = [int]$proc.ParentProcessId
    if (-not $byParent.ContainsKey($ppid)) { $byParent[$ppid] = @() }
    $byParent[$ppid] += $proc
  }
  $result = @()
  # Include the launched browser process itself (it has no --type switch), not
  # only its children, so browser-process memory is part of the sum.
  $root = $all | Where-Object { [int]$_.ProcessId -eq $RootPid } | Select-Object -First 1
  if ($root) { $result += $root }
  $queue = [System.Collections.Generic.Queue[int]]::new()
  $queue.Enqueue($RootPid)
  $seen = @{}
  while ($queue.Count -gt 0) {
    $id = $queue.Dequeue()
    if ($seen.ContainsKey($id)) { continue }
    $seen[$id] = $true
    if ($byParent.ContainsKey($id)) {
      foreach ($child in $byParent[$id]) {
        $result += $child
        $queue.Enqueue([int]$child.ProcessId)
      }
    }
  }
  return $result
}

function Stop-Browser {
  param($MainProcess, [int]$RootPid)
  $tree = @(Get-ProcessTree $RootPid)
  $pids = @($RootPid) + @($tree | ForEach-Object { [int]$_.ProcessId })
  foreach ($id in $pids) { Stop-Process -Id $id -Force -ErrorAction SilentlyContinue }
  $deadline = (Get-Date).AddSeconds(15)
  while ((Get-Date) -lt $deadline) {
    $alive = @($pids | Where-Object { Get-Process -Id $_ -ErrorAction SilentlyContinue })
    if ($alive.Count -eq 0) { return }
    Start-Sleep -Milliseconds 250
  }
  foreach ($id in $pids) { Stop-Process -Id $id -Force -ErrorAction SilentlyContinue }
}

function Get-Median([double[]]$Values) {
  $sorted = @($Values | Sort-Object)
  if ($sorted.Count -eq 0) { return 0 }
  $mid = [int][Math]::Floor($sorted.Count / 2)
  if ($sorted.Count % 2 -eq 1) { return $sorted[$mid] }
  return ($sorted[$mid - 1] + $sorted[$mid]) / 2
}

$results = @()
for ($i = 0; $i -lt $Runs; $i++) {
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $p = Start-Process $Exe -ArgumentList (@("--user-data-dir=`"$ProfileDir`"", '--no-first-run', '--no-default-browser-check') + $pages) -PassThru
  $rootPid = $p.Id
  $handle = [IntPtr]::Zero
  while ($sw.Elapsed.TotalSeconds -lt 90) {
    $proc = Get-Process -Id $p.Id -ErrorAction SilentlyContinue
    if ($proc) { $proc.Refresh(); if ($proc.MainWindowHandle -ne [IntPtr]::Zero) { $handle = $proc.MainWindowHandle; break } }
    Start-Sleep -Milliseconds 50
  }
  $sw.Stop()
  Start-Sleep -Seconds $SettleSeconds
  $list = @(Get-ProcessTree $rootPid)
  # Win32_PerfFormattedData_PerfProc_Process exposes WorkingSetPrivate per PID
  # (the same counter as Task Manager's private working set). Names are unique
  # per process (chrome, chrome#1, ...), so map by PID.
  $procName = [System.IO.Path]::GetFileNameWithoutExtension($Exe)
  $privateWsByPid = @{}
  $perfRows = Get-CimInstance Win32_PerfFormattedData_PerfProc_Process -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -eq $procName -or $_.Name -like "$procName#*" }
  foreach ($row in $perfRows) { $privateWsByPid[[int]$row.IDProcess] = [long]$row.WorkingSetPrivate }
  $private = 0L
  $working = 0L
  $privateWs = 0L
  $byType = @{}
  foreach ($c in $list) {
    $gp = Get-Process -Id $c.ProcessId -ErrorAction SilentlyContinue
    if (-not $gp) { continue }
    $working += $gp.WorkingSet64
    $priv = -1L
    try { $priv = [CindraMem]::PrivateBytes($gp.Handle) } catch { $priv = -1L }
    if ($priv -lt 0) { $priv = $gp.PrivateMemorySize64 }
    $private += $priv
    if ($privateWsByPid.ContainsKey([int]$c.ProcessId)) {
      $privateWs += [long]$privateWsByPid[[int]$c.ProcessId]
    }
    $type = 'browser'
    if ($c.CommandLine -match '--type=([a-z0-9-]+)') { $type = $Matches[1] }
    if (-not $byType.ContainsKey($type)) { $byType[$type] = @{ Private = 0L; Count = 0 } }
    $byType[$type].Private += $priv
    $byType[$type].Count++
  }
  $breakdown = ($byType.Keys | Sort-Object | ForEach-Object { "$_=$([math]::Round($byType[$_].Private / 1MB))MBx$($byType[$_].Count)" }) -join '; '
  $results += [pscustomobject]@{
    Browser = $Label
    Run = $i + 1
    StartupMs = [math]::Round($sw.Elapsed.TotalMilliseconds)
    PrivateMB = [math]::Round($private / 1MB)
    PrivateWSMB = [math]::Round($privateWs / 1MB)
    WorkingSetMB = [math]::Round($working / 1MB)
    Processes = $list.Count
    Renderers = if ($byType.ContainsKey('renderer')) { $byType['renderer'].Count } else { 0 }
    Breakdown = $breakdown
  }
  Stop-Browser -MainProcess $p -RootPid $rootPid
  Start-Sleep -Seconds 2
}

$display = $results | Select-Object Browser, Run, StartupMs, PrivateMB, PrivateWSMB, WorkingSetMB, Processes, Renderers
$display | Format-Table -AutoSize
if ($OutFile) {
  $results | Export-Csv -LiteralPath $OutFile -NoTypeInformation -Encoding UTF8
  "raw runs saved: $OutFile"
}
$startup = @($results | ForEach-Object { [double]$_.StartupMs })
$privateVals = @($results | ForEach-Object { [double]$_.PrivateMB })
$privateWsVals = @($results | ForEach-Object { [double]$_.PrivateWSMB })
$wsVals = @($results | ForEach-Object { [double]$_.WorkingSetMB })
$med = { param($v) [math]::Round((Get-Median $v)) }
"MEDIAN $Label startup $(& $med $startup) ms (min $(($startup | Measure-Object -Minimum).Minimum), max $(($startup | Measure-Object -Maximum).Maximum)), private commit $(& $med $privateVals) MB, private working set $(& $med $privateWsVals) MB, working set $(& $med $wsVals) MB with $Tabs tabs"
"AVG    $Label startup $([math]::Round(($startup | Measure-Object -Average).Average)) ms, private commit $([math]::Round(($privateVals | Measure-Object -Average).Average)) MB, private working set $([math]::Round(($privateWsVals | Measure-Object -Average).Average)) MB, working set $([math]::Round(($wsVals | Measure-Object -Average).Average)) MB with $Tabs tabs"
