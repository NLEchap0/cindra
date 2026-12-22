# Cindra minimal updater entry point.
# Modes: -Check (report availability), -Install (default, download+verify+install),
#        -Status (print persisted updater state).
# Config: updater-config.json next to this script (installed by install-updater.ps1).
param(
    [switch]$Check,
    [switch]$Install,
    [switch]$Status,
    [string]$ConfigPath
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'CindraUpdater.ps1')

function Fail-Config([string]$Message) {
    Write-Error $Message
    exit 2
}

if (-not $ConfigPath) { $ConfigPath = Join-Path $PSScriptRoot 'updater-config.json' }
if (-not (Test-Path -LiteralPath $ConfigPath -PathType Leaf)) {
    Fail-Config "Missing updater config: $ConfigPath (run install-updater.ps1 first)."
}
try {
    $config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json -ErrorAction Stop
} catch {
    Fail-Config "Invalid updater config JSON: $ConfigPath"
}
if (-not $config.FeedUrl -or -not $config.AllowedFeedHosts -or -not $config.AllowedDownloadHosts -or -not $config.AllowedPublisherThumbprints) {
    Fail-Config 'Updater config must define FeedUrl, AllowedFeedHosts, AllowedDownloadHosts and AllowedPublisherThumbprints.'
}
$updaterRoot = if ($config.UpdaterRoot) { [string]$config.UpdaterRoot } else { Join-Path $env:LOCALAPPDATA 'Cindra\Updater' }

if ($Status) {
    $state = Read-CindraUpdaterState -StatePath (Join-Path $updaterRoot 'state.json')
    $state | ConvertTo-Json -Depth 4
    exit 0
}

$mutex = New-Object Threading.Mutex($false, 'Local\CindraUpdater')
$acquired = $false
try {
    try { $acquired = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $acquired = $true }
    if (-not $acquired) {
        Write-CindraUpdaterLog -UpdaterRoot $updaterRoot -Message 'another updater instance is running; skipping'
        exit 0
    }
    $installedChromium = Get-CindraInstalledChromiumVersion
    $allowHostsFeed = @($config.AllowedFeedHosts | ForEach-Object { [string]$_ })
    $allowHostsDownload = @($config.AllowedDownloadHosts | ForEach-Object { [string]$_ })
    $allowThumbs = @($config.AllowedPublisherThumbprints | ForEach-Object { [string]$_ })
    $result = Invoke-CindraUpdate -FeedUrl ([string]$config.FeedUrl) `
        -AllowedFeedHosts $allowHostsFeed `
        -AllowedDownloadHosts $allowHostsDownload `
        -AllowedPublisherThumbprints $allowThumbs `
        -UpdaterRoot $updaterRoot `
        -InstalledChromiumVersion $installedChromium `
        -CheckOnly:($Check -and -not $Install)
    $result | Select-Object Status, Message, Version, ChromiumVersion, RolledBack | ConvertTo-Json -Compress
    if ($result.Status -eq 'failed' -or $result.Status -eq 'rolled-back') { exit 1 }
    exit 0
} catch {
    Write-CindraUpdaterLog -UpdaterRoot $updaterRoot -Message ('fatal: ' + $_.Exception.Message)
    Write-Error $_.Exception.Message
    exit 1
} finally {
    if ($acquired) { try { $mutex.ReleaseMutex() } catch { } }
    try { $mutex.Dispose() } catch { }
}
