# Installs (or removes) the per-user Cindra updater and its scheduled task.
# Never stores secrets; the publisher thumbprint is the SHA-256 Authenticode
# certificate thumbprint of the release signing certificate.
param(
    [string]$FeedUrl = 'https://github.com/NLEchap0/cindra/releases/latest/download/update.json',
    [string[]]$AllowedFeedHosts = @('github.com', 'objects.githubusercontent.com', 'release-assets.githubusercontent.com'),
    [string[]]$AllowedDownloadHosts = @('github.com', 'objects.githubusercontent.com', 'release-assets.githubusercontent.com'),
    [string]$PublisherThumbprint,
    [string]$UpdaterRoot = (Join-Path $env:LOCALAPPDATA 'Cindra\Updater'),
    [string]$TaskName = 'Cindra Update',
    [switch]$Uninstall,
    [switch]$NoScheduledTask
)
$ErrorActionPreference = 'Stop'

if ($Uninstall) {
    try { Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction Stop } catch { }
    try { Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'CindraUpdater' -ErrorAction SilentlyContinue } catch { }
    "Cindra updater task removed (files/logs kept in $UpdaterRoot)."
    exit 0
}

if (-not $PublisherThumbprint -or ($PublisherThumbprint -notmatch '^[0-9a-fA-F]{64}$')) {
    throw 'PublisherThumbprint must be the 64-hex SHA-256 Authenticode thumbprint of the Cindra signing certificate.'
}
foreach ($u in @($FeedUrl) + $AllowedFeedHosts + $AllowedDownloadHosts) {
    if ($u -match '://' -and $u -notmatch '^https://') { throw "Only HTTPS URLs/hosts are allowed: $u" }
}
if (-not (Test-Path -LiteralPath $UpdaterRoot)) { New-Item -ItemType Directory -Force -Path $UpdaterRoot | Out-Null }
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'CindraUpdater.ps1') -Destination (Join-Path $UpdaterRoot 'CindraUpdater.ps1') -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'cindra-updater.ps1') -Destination (Join-Path $UpdaterRoot 'cindra-updater.ps1') -Force

$config = [ordered]@{
    schemaVersion = 1
    feedUrl = $FeedUrl
    allowedFeedHosts = @($AllowedFeedHosts)
    allowedDownloadHosts = @($AllowedDownloadHosts)
    allowedPublisherThumbprints = @($PublisherThumbprint.ToUpperInvariant())
    updaterRoot = $UpdaterRoot
}
$configPath = Join-Path $UpdaterRoot 'updater-config.json'
[IO.File]::WriteAllText($configPath, ($config | ConvertTo-Json -Depth 4), (New-Object Text.UTF8Encoding($false)))
"Cindra updater installed in $UpdaterRoot"

if (-not $NoScheduledTask) {
    $entry = Join-Path $UpdaterRoot 'cindra-updater.ps1'
    $arguments = '-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $entry + '" -Install'
    $registered = $false
    try {
        $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $arguments
        $triggers = @(
            (New-ScheduledTaskTrigger -AtLogOn),
            (New-ScheduledTaskTrigger -Daily -At '12:00')
        )
        $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -RunOnlyIfNetworkAvailable -MultipleInstances IgnoreNew
        Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $triggers -Settings $settings -Force -ErrorAction Stop | Out-Null
        $registered = $true
    } catch {
        Write-Warning ('Scheduled task registration failed; falling back to HKCU Run: ' + $_.Exception.Message)
    }
    if (-not $registered) {
        $cmd = 'powershell.exe ' + $arguments
        Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'CindraUpdater' -Value $cmd
        "Registered updater in HKCU Run as fallback."
    } else {
        "Registered scheduled task '$TaskName' (logon + daily)."
    }
}
