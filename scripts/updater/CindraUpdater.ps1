# Cindra minimal updater library.
# Dot-source this file from the production entrypoint or from the offline tests.
# Security model: HTTPS-only allowlisted hosts, pinned publisher SHA-256
# Authenticode thumbprint, SHA-256 payload hash, monotonic versions, fail closed.
# Windows PowerShell 5.1 compatible.

$script:CindraUpdaterSchemaVersion = 1
$script:CindraMaxFeedBytes = 65536
$script:CindraMaxInstallerBytes = 2147483647

function Test-CindraHttpsUrl {
    param(
        [Parameter(Mandatory = $true)][string]$Url,
        [Parameter(Mandatory = $true)][string[]]$AllowedHosts
    )
    $uri = $null
    if (-not [Uri]::TryCreate($Url, [UriKind]::Absolute, [ref]$uri)) { return $false }
    if ($uri.Scheme -ne 'https') { return $false }
    if (-not [string]::IsNullOrEmpty($uri.UserInfo)) { return $false }
    if (-not $uri.IsDefaultPort -and $uri.Port -ne 443) { return $false }
    foreach ($hostName in $AllowedHosts) {
        if ($hostName -and $uri.Host -ieq $hostName.Trim()) { return $true }
    }
    return $false
}

function Assert-CindraHttpsUrl {
    param(
        [Parameter(Mandatory = $true)][string]$Url,
        [Parameter(Mandatory = $true)][string[]]$AllowedHosts,
        [Parameter(Mandatory = $true)][string]$Label
    )
    if (-not (Test-CindraHttpsUrl -Url $Url -AllowedHosts $AllowedHosts)) {
        throw "$Label is not an allowlisted HTTPS URL."
    }
}

function Test-CindraSha256Format {
    param([string]$Hash)
    if ([string]::IsNullOrWhiteSpace($Hash)) { return $false }
    return ($Hash.Trim() -match '^[0-9a-fA-F]{64}$')
}

function Test-CindraSha256 {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$ExpectedHash
    )
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $false }
    if (-not (Test-CindraSha256Format $ExpectedHash)) { return $false }
    $actual = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
    return ($actual -ieq $ExpectedHash.Trim())
}

function Get-CindraFeedValidationError {
    param($Feed)
    if ($null -eq $Feed) { return 'feed is empty' }
    $prop = {
        param($name)
        if ($null -eq $Feed) { return $null }
        $p = $Feed.PSObject.Properties[$name]
        if ($null -eq $p) { return $null }
        return $p.Value
    }
    $schema = & $prop 'schemaVersion'
    if ($null -eq $schema -or ([int]$schema -ne 1)) { return 'schemaVersion must be 1' }
    $channel = & $prop 'channel'
    if ($channel -isnot [string] -or [string]::IsNullOrWhiteSpace($channel)) { return 'channel is missing' }
    $version = & $prop 'version'
    if ($version -isnot [string] -or $version -notmatch '^\d+\.\d+\.\d+$') { return 'version must be MAJOR.MINOR.PATCH' }
    $chromiumVersion = & $prop 'chromiumVersion'
    if ($chromiumVersion -isnot [string] -or $chromiumVersion -notmatch '^\d+\.\d+\.\d+\.\d+$') { return 'chromiumVersion must be four numeric parts' }
    $url = & $prop 'url'
    if ($url -isnot [string] -or [string]::IsNullOrWhiteSpace($url)) { return 'url is missing' }
    $sha = & $prop 'sha256'
    if ($sha -isnot [string] -or -not (Test-CindraSha256Format $sha)) { return 'sha256 must be 64 hex characters' }
    $size = & $prop 'size'
    if ($null -eq $size) { return 'size is missing' }
    $sizeValue = 0L
    if (-not [long]::TryParse([string]$size, [ref]$sizeValue)) { return 'size must be an integer' }
    if ($sizeValue -le 0 -or $sizeValue -gt $script:CindraMaxInstallerBytes) { return 'size is out of range' }
    $publishedAt = & $prop 'publishedAt'
    if ($publishedAt -isnot [string] -or [string]::IsNullOrWhiteSpace($publishedAt)) { return 'publishedAt is missing' }
    $parsed = [DateTimeOffset]::MinValue
    if (-not [DateTimeOffset]::TryParse($publishedAt, [ref]$parsed)) { return 'publishedAt is not an ISO timestamp' }
    $notes = & $prop 'releaseNotesUrl'
    if ($null -ne $notes -and -not [string]::IsNullOrWhiteSpace([string]$notes)) {
        $notesUri = $null
        if ($notes -isnot [string] -or -not [Uri]::TryCreate([string]$notes, [UriKind]::Absolute, [ref]$notesUri)) {
            return 'releaseNotesUrl is invalid'
        }
        if ($notesUri.Scheme -ne 'https') { return 'releaseNotesUrl must be HTTPS' }
    }
    return $null
}

function Test-CindraFeedObject {
    param($Feed)
    return ($null -eq (Get-CindraFeedValidationError -Feed $Feed))
}

function ConvertFrom-CindraFeedJson {
    param([Parameter(Mandatory = $true)][string]$Json)
    if ([Text.Encoding]::UTF8.GetByteCount($Json) -gt $script:CindraMaxFeedBytes) {
        throw 'Update feed is larger than 64 KB.'
    }
    try { $feed = $Json | ConvertFrom-Json -ErrorAction Stop } catch { throw 'Update feed is not valid JSON.' }
    $error = Get-CindraFeedValidationError -Feed $feed
    if ($error) { throw "Invalid update feed: $error" }
    return $feed
}

function Assert-CindraFeedUrl {
    param(
        $Feed,
        [string[]]$AllowedDownloadHosts
    )
    Assert-CindraHttpsUrl -Url ([string]$Feed.url) -AllowedHosts $AllowedDownloadHosts -Label 'Installer URL'
}

function Get-CindraVersionParts {
    param([string]$Version, [switch]$FourPart)
    $pattern = if ($FourPart) { '^(\d+)\.(\d+)\.(\d+)\.(\d+)$' } else { '^(\d+)\.(\d+)\.(\d+)$' }
    if ($Version -notmatch $pattern) { throw "Invalid version: $Version" }
    $values = @()
    for ($i = 1; $i -lt $Matches.Count; $i++) { $values += [int]$Matches[$i] }
    return $values
}

function Compare-CindraVersion {
    param(
        [Parameter(Mandatory = $true)][string]$Candidate,
        [Parameter(Mandatory = $true)][string]$Reference,
        [switch]$FourPart
    )
    $left = Get-CindraVersionParts -Version $Candidate -FourPart:$FourPart
    $right = Get-CindraVersionParts -Version $Reference -FourPart:$FourPart
    for ($i = 0; $i -lt [Math]::Max($left.Count, $right.Count); $i++) {
        $a = if ($i -lt $left.Count) { $left[$i] } else { 0 }
        $b = if ($i -lt $right.Count) { $right[$i] } else { 0 }
        if ($a -gt $b) { return 1 }
        if ($a -lt $b) { return -1 }
    }
    return 0
}

function Test-CindraSignatureInfo {
    param(
        [string]$Status,
        [string]$Thumbprint,
        [string[]]$AllowedPublisherThumbprints
    )
    if ($Status -ne 'Valid') { return $false }
    if ([string]::IsNullOrWhiteSpace($Thumbprint)) { return $false }
    if (-not $AllowedPublisherThumbprints -or $AllowedPublisherThumbprints.Count -eq 0) { return $false }
    $normalized = ($Thumbprint -replace '\s', '').ToUpperInvariant()
    foreach ($allowed in $AllowedPublisherThumbprints) {
        $expected = ($allowed -replace '\s', '').ToUpperInvariant()
        if ($expected -and ($normalized -ceq $expected)) { return $true }
    }
    return $false
}

function Get-CindraCertificateSha256 {
    param($Certificate)
    if ($null -eq $Certificate) { return '' }
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $hash = $sha.ComputeHash($Certificate.RawData)
        return (($hash | ForEach-Object { $_.ToString('X2') }) -join '')
    } finally {
        $sha.Dispose()
    }
}

function Test-CindraInstallerSignature {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [string[]]$AllowedPublisherThumbprints
    )
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return [pscustomobject]@{ Valid = $false; Status = 'Missing'; Thumbprint = '' }
    }
    $sig = Get-AuthenticodeSignature -LiteralPath $Path
    $thumb = ''
    if ($sig.SignerCertificate) { $thumb = Get-CindraCertificateSha256 -Certificate $sig.SignerCertificate }
    $valid = Test-CindraSignatureInfo -Status ([string]$sig.Status) -Thumbprint $thumb -AllowedPublisherThumbprints $AllowedPublisherThumbprints
    return [pscustomobject]@{ Valid = $valid; Status = [string]$sig.Status; Thumbprint = $thumb }
}

function New-CindraUpdaterState {
    return [pscustomobject]@{
        SchemaVersion = 1
        CurrentVersion = ''
        CurrentChromiumVersion = ''
        InstallerPath = ''
        PreviousVersion = ''
        PreviousChromiumVersion = ''
        PreviousInstallerPath = ''
        LastCheckUtc = ''
        LastResult = ''
        LastError = ''
        InstalledAtUtc = ''
    }
}

function Read-CindraUpdaterState {
    param([Parameter(Mandatory = $true)][string]$StatePath)
    $state = New-CindraUpdaterState
    if (-not (Test-Path -LiteralPath $StatePath -PathType Leaf)) { return $state }
    try {
        $raw = Get-Content -LiteralPath $StatePath -Raw -ErrorAction Stop
        $loaded = $raw | ConvertFrom-Json -ErrorAction Stop
        if ($null -eq $loaded -or $loaded -isnot [pscustomobject]) { return $state }
        foreach ($name in @('CurrentVersion', 'CurrentChromiumVersion', 'InstallerPath', 'PreviousVersion', 'PreviousChromiumVersion', 'PreviousInstallerPath', 'LastCheckUtc', 'LastResult', 'LastError', 'InstalledAtUtc')) {
            $p = $loaded.PSObject.Properties[$name]
            if ($null -ne $p -and $null -ne $p.Value) { $state.$name = [string]$p.Value }
        }
        return $state
    } catch {
        # Corrupt state is treated like a fresh installation; never crash or
        # trust partially written values.
        return New-CindraUpdaterState
    }
}

function Write-CindraUpdaterState {
    param(
        [Parameter(Mandatory = $true)][string]$StatePath,
        [Parameter(Mandatory = $true)]$State
    )
    $dir = Split-Path -Parent $StatePath
    if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    $json = $State | ConvertTo-Json -Depth 4
    $tmp = $StatePath + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
    [IO.File]::WriteAllText($tmp, $json, (New-Object Text.UTF8Encoding($false)))
    if (Test-Path -LiteralPath $StatePath) {
        # Atomic same-volume replace; no window where state.json is missing.
        [IO.File]::Replace($tmp, $StatePath, [System.Management.Automation.Language.NullString]::Value)
    } else {
        Move-Item -LiteralPath $tmp -Destination $StatePath -Force
    }
}

function Get-CindraUpdateEligibility {
    param(
        [Parameter(Mandatory = $true)]$Feed,
        [Parameter(Mandatory = $true)]$State,
        [string]$InstalledChromiumVersion = ''
    )
    if (-not $State.CurrentVersion -and -not $InstalledChromiumVersion) {
        return [pscustomobject]@{ Eligible = $false; Reason = 'no installed Cindra detected' }
    }
    if ($State.CurrentVersion -and (Compare-CindraVersion -Candidate ([string]$Feed.version) -Reference ([string]$State.CurrentVersion)) -le 0) {
        return [pscustomobject]@{ Eligible = $false; Reason = 'feed version is not newer than installed Cindra version' }
    }
    if ($InstalledChromiumVersion -and (Compare-CindraVersion -Candidate ([string]$Feed.chromiumVersion) -Reference $InstalledChromiumVersion -FourPart) -lt 0) {
        return [pscustomobject]@{ Eligible = $false; Reason = 'feed Chromium version is older than installed Chromium version' }
    }
    return [pscustomobject]@{ Eligible = $true; Reason = '' }
}

function Write-CindraUpdaterLog {
    param(
        [string]$UpdaterRoot,
        [string]$Message
    )
    try {
        $logDir = Join-Path $UpdaterRoot 'logs'
        if (-not (Test-Path -LiteralPath $logDir)) { New-Item -ItemType Directory -Force -Path $logDir | Out-Null }
        $line = ('{0} {1}' -f (Get-Date).ToUniversalTime().ToString('o'), $Message)
        Add-Content -LiteralPath (Join-Path $logDir 'updater.log') -Value $line -Encoding UTF8
    } catch { }
}

function Get-CindraHttpsText {
    param(
        [Parameter(Mandatory = $true)][string]$Url,
        [Parameter(Mandatory = $true)][string[]]$AllowedHosts,
        [int]$MaxBytes = 65536
    )
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $current = $Url
    for ($redirect = 0; $redirect -le 5; $redirect++) {
        Assert-CindraHttpsUrl -Url $current -AllowedHosts $AllowedHosts -Label 'Feed URL'
        $request = [Net.HttpWebRequest]::Create($current)
        $request.Method = 'GET'
        $request.AllowAutoRedirect = $false
        $request.Timeout = 30000
        $request.ReadWriteTimeout = 30000
        $request.UserAgent = 'CindraUpdater/0.1'
        $response = $request.GetResponse()
        try {
            $code = [int]$response.StatusCode
            if ($code -eq 301 -or $code -eq 302 -or $code -eq 303 -or $code -eq 307 -or $code -eq 308) {
                $location = $response.Headers['Location']
                if (-not $location) { throw 'Redirect without Location header.' }
                $current = ([Uri]::new([Uri]$current, $location)).AbsoluteUri
                continue
            }
            if ($code -ne 200) { throw "Update feed request failed with HTTP $code." }
            $stream = $response.GetResponseStream()
            $memory = New-Object IO.MemoryStream
            try {
                $buffer = New-Object byte[] 8192
                while ($true) {
                    $read = $stream.Read($buffer, 0, $buffer.Length)
                    if ($read -le 0) { break }
                    if ($memory.Length + $read -gt $MaxBytes) { throw 'Update feed exceeds size limit.' }
                    $memory.Write($buffer, 0, $read)
                }
                return [Text.Encoding]::UTF8.GetString($memory.ToArray())
            } finally {
                $memory.Dispose()
                $stream.Dispose()
            }
        } finally {
            $response.Close()
        }
    }
    throw 'Too many redirects fetching update feed.'
}

function Save-CindraHttpsFile {
    param(
        [Parameter(Mandatory = $true)][string]$Url,
        [Parameter(Mandatory = $true)][string]$OutFile,
        [Parameter(Mandatory = $true)][string[]]$AllowedHosts,
        [long]$MaxBytes = 2147483647
    )
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $current = $Url
    for ($redirect = 0; $redirect -le 5; $redirect++) {
        Assert-CindraHttpsUrl -Url $current -AllowedHosts $AllowedHosts -Label 'Installer URL'
        $request = [Net.HttpWebRequest]::Create($current)
        $request.Method = 'GET'
        $request.AllowAutoRedirect = $false
        $request.Timeout = 30000
        $request.ReadWriteTimeout = 30000
        $request.UserAgent = 'CindraUpdater/0.1'
        $response = $request.GetResponse()
        try {
            $code = [int]$response.StatusCode
            if ($code -eq 301 -or $code -eq 302 -or $code -eq 303 -or $code -eq 307 -or $code -eq 308) {
                $location = $response.Headers['Location']
                if (-not $location) { throw 'Redirect without Location header.' }
                $current = ([Uri]::new([Uri]$current, $location)).AbsoluteUri
                continue
            }
            if ($code -ne 200) { throw "Installer download failed with HTTP $code." }
            if ($response.ContentLength -gt $MaxBytes) { throw 'Installer exceeds size limit.' }
            $stream = $response.GetResponseStream()
            $file = [IO.File]::Create($OutFile)
            try {
                $buffer = New-Object byte[] 65536
                [long]$total = 0
                while ($true) {
                    $read = $stream.Read($buffer, 0, $buffer.Length)
                    if ($read -le 0) { break }
                    $total += $read
                    if ($total -gt $MaxBytes) { throw 'Installer exceeds size limit.' }
                    $file.Write($buffer, 0, $read)
                }
            } finally {
                $file.Dispose()
                $stream.Dispose()
            }
            return
        } finally {
            $response.Close()
        }
    }
    throw 'Too many redirects downloading installer.'
}

function Invoke-CindraInstaller {
    param(
        [Parameter(Mandatory = $true)][string]$InstallerPath,
        [Parameter(Mandatory = $true)][string]$LogFile,
        [switch]$AllowDowngrade,
        [scriptblock]$Runner = $null
    )
    $prefsPath = Join-Path ([IO.Path]::GetTempPath()) ('cindra-install-prefs-' + [guid]::NewGuid().ToString('N') + '.json')
    $distribution = @{
        do_not_launch_chrome = $true
        do_not_register_for_update_launch = $true
        verbose_logging = $true
        log_file = $LogFile
    }
    if ($AllowDowngrade) { $distribution['allow_downgrade'] = $true }
    $prefs = @{ distribution = $distribution } | ConvertTo-Json -Depth 4
    [IO.File]::WriteAllText($prefsPath, $prefs, (New-Object Text.UTF8Encoding($false)))
    try {
        if ($Runner) {
            $code = [int](& $Runner $InstallerPath $prefsPath $AllowDowngrade)
            return $code
        }
        $arg = '--installerdata="' + $prefsPath + '"'
        $proc = Start-Process -FilePath $InstallerPath -ArgumentList $arg -Wait -PassThru
        return [int]$proc.ExitCode
    } finally {
        if (Test-Path -LiteralPath $prefsPath) { Remove-Item -LiteralPath $prefsPath -Force -ErrorAction SilentlyContinue }
    }
}

function Get-CindraProfileContinuitySnapshot {
    param([string]$ProfileRoot)
    $snapshot = [pscustomobject]@{}
    if ([string]::IsNullOrWhiteSpace($ProfileRoot) -or
        -not (Test-Path -LiteralPath $ProfileRoot -PathType Container)) {
        return $snapshot
    }
    # Key profile files that an update must never remove, reset or rewrite.
    # Additional files created by the new version are allowed.
    $candidates = @(
        'Local State',
        'Default\Bookmarks',
        'Default\History',
        'Default\Login Data',
        'Default\Preferences',
        'Default\Secure Preferences',
        'Default\Web Data',
        'Default\Network\Cookies'
    )
    foreach ($relative in $candidates) {
        $file = Join-Path $ProfileRoot $relative
        if (Test-Path -LiteralPath $file -PathType Leaf) {
            $info = Get-Item -LiteralPath $file
            $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
            $snapshot | Add-Member -NotePropertyName $relative -NotePropertyValue ("{0}:{1}" -f $hash, $info.Length)
        }
    }
    return $snapshot
}

function Compare-CindraProfileContinuity {
    param($Before, $After)
    $issues = @()
    if ($null -eq $Before -or $null -eq $After) { return $issues }
    foreach ($property in $Before.PSObject.Properties) {
        $afterProperty = $After.PSObject.Properties[$property.Name]
        if ($null -eq $afterProperty) {
            $issues += "profile file missing after update: $($property.Name)"
        } elseif ([string]$afterProperty.Value -ne [string]$property.Value) {
            $issues += "profile file changed during update: $($property.Name)"
        }
    }
    return $issues
}

function Invoke-CindraUpdate {
    param(
        [Parameter(Mandatory = $true)][string]$FeedUrl,
        [Parameter(Mandatory = $true)][string[]]$AllowedFeedHosts,
        [Parameter(Mandatory = $true)][string[]]$AllowedDownloadHosts,
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][string[]]$AllowedPublisherThumbprints,
        [string]$UpdaterRoot = (Join-Path $env:LOCALAPPDATA 'Cindra\Updater'),
        [string]$InstalledChromiumVersion = '',
        [string]$ProfileDir = '',
        [switch]$CheckOnly,
        [scriptblock]$FetchFeed = $null,
        [scriptblock]$DownloadInstaller = $null,
        [scriptblock]$VerifyInstaller = $null,
        [scriptblock]$RunInstaller = $null,
        [scriptblock]$GetHealthyChromiumVersion = $null
    )
    Assert-CindraHttpsUrl -Url $FeedUrl -AllowedHosts $AllowedFeedHosts -Label 'Feed URL'
    if (-not $AllowedPublisherThumbprints -or $AllowedPublisherThumbprints.Count -eq 0) {
        throw 'No publisher signing thumbprint is pinned; refusing updater start.'
    }
    foreach ($thumb in $AllowedPublisherThumbprints) {
        if (-not (Test-CindraSha256Format $thumb)) { throw 'Invalid pinned publisher thumbprint.' }
    }

    $statePath = Join-Path $UpdaterRoot 'state.json'
    $cacheRoot = Join-Path $UpdaterRoot 'cache'
    $logDir = Join-Path $UpdaterRoot 'logs'
    $installLog = Join-Path $logDir 'installer.log'
    if (-not (Test-Path -LiteralPath $cacheRoot)) { New-Item -ItemType Directory -Force -Path $cacheRoot | Out-Null }
    if (-not (Test-Path -LiteralPath $logDir)) { New-Item -ItemType Directory -Force -Path $logDir | Out-Null }
    $state = Read-CindraUpdaterState -StatePath $statePath
    $state.LastCheckUtc = (Get-Date).ToUniversalTime().ToString('o')

    $fail = {
        param([string]$Message, [string]$Result = 'failed')
        $state.LastResult = $Result
        $state.LastError = $Message
        Write-CindraUpdaterState -StatePath $statePath -State $state
        Write-CindraUpdaterLog -UpdaterRoot $UpdaterRoot -Message ($Result + ': ' + $Message)
        return [pscustomobject]@{ Status = $Result; Message = $Message; Version = ''; ChromiumVersion = ''; State = $state }
    }

    try {
        if ($FetchFeed) {
            $raw = [string](& $FetchFeed $FeedUrl)
        } else {
            $raw = Get-CindraHttpsText -Url $FeedUrl -AllowedHosts $AllowedFeedHosts -MaxBytes $script:CindraMaxFeedBytes
        }
        $feed = ConvertFrom-CindraFeedJson -Json $raw
        Assert-CindraFeedUrl -Feed $feed -AllowedDownloadHosts $AllowedDownloadHosts
    } catch {
        return (& $fail ([string]$_.Exception.Message))
    }

    $eligibility = Get-CindraUpdateEligibility -Feed $feed -State $state -InstalledChromiumVersion $InstalledChromiumVersion
    if (-not $eligibility.Eligible) {
        $state.LastResult = 'up-to-date'
        $state.LastError = $eligibility.Reason
        Write-CindraUpdaterState -StatePath $statePath -State $state
        Write-CindraUpdaterLog -UpdaterRoot $UpdaterRoot -Message ('up-to-date: ' + $eligibility.Reason)
        return [pscustomobject]@{ Status = 'up-to-date'; Message = $eligibility.Reason; Version = [string]$feed.version; ChromiumVersion = [string]$feed.chromiumVersion; State = $state }
    }

    $versionDir = Join-Path $cacheRoot ([string]$feed.version)
    $installerPath = Join-Path $versionDir 'mini_installer.exe'
    $partPath = $installerPath + '.part'
    if (-not (Test-Path -LiteralPath $versionDir)) { New-Item -ItemType Directory -Force -Path $versionDir | Out-Null }

    $cacheOk = $false
    if (Test-Path -LiteralPath $installerPath -PathType Leaf) {
        $sizeOk = ((Get-Item -LiteralPath $installerPath).Length -eq [long]$feed.size)
        $hashOk = Test-CindraSha256 -Path $installerPath -ExpectedHash ([string]$feed.sha256)
        $sigCheck = if ($VerifyInstaller) { [bool](& $VerifyInstaller $installerPath $feed) } else { (Test-CindraInstallerSignature -Path $installerPath -AllowedPublisherThumbprints $AllowedPublisherThumbprints).Valid }
        $cacheOk = ($sizeOk -and $hashOk -and $sigCheck)
        if (-not $cacheOk) { Remove-Item -LiteralPath $installerPath -Force -ErrorAction SilentlyContinue }
    }

    if (-not $cacheOk) {
        try {
            if (Test-Path -LiteralPath $partPath) { Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue }
            if ($DownloadInstaller) {
                & $DownloadInstaller ([string]$feed.url) $partPath
            } else {
                Save-CindraHttpsFile -Url ([string]$feed.url) -OutFile $partPath -AllowedHosts $AllowedDownloadHosts -MaxBytes ([long]$feed.size)
            }
            if (-not (Test-Path -LiteralPath $partPath -PathType Leaf)) { throw 'Installer download produced no file.' }
            $actualSize = (Get-Item -LiteralPath $partPath).Length
            if ($actualSize -ne [long]$feed.size) { throw ("Installer size mismatch: got $actualSize, expected $($feed.size).") }
            if (-not (Test-CindraSha256 -Path $partPath -ExpectedHash ([string]$feed.sha256))) { throw 'Installer SHA-256 mismatch.' }
            $sigOk = if ($VerifyInstaller) { [bool](& $VerifyInstaller $partPath $feed) } else { (Test-CindraInstallerSignature -Path $partPath -AllowedPublisherThumbprints $AllowedPublisherThumbprints).Valid }
            if (-not $sigOk) { throw 'Installer Authenticode signature is missing, invalid, or not from the pinned publisher.' }
            Move-Item -LiteralPath $partPath -Destination $installerPath -Force
        } catch {
            if (Test-Path -LiteralPath $partPath) { Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue }
            return (& $fail ([string]$_.Exception.Message))
        }
    }

    if ($CheckOnly) {
        $state.LastResult = 'available'
        $state.LastError = ''
        Write-CindraUpdaterState -StatePath $statePath -State $state
        Write-CindraUpdaterLog -UpdaterRoot $UpdaterRoot -Message ('update available: ' + $feed.version)
        return [pscustomobject]@{ Status = 'available'; Message = 'Update available'; Version = [string]$feed.version; ChromiumVersion = [string]$feed.chromiumVersion; State = $state }
    }

    $oldState = [pscustomobject]@{
        CurrentVersion = $state.CurrentVersion
        CurrentChromiumVersion = $state.CurrentChromiumVersion
        InstallerPath = $state.InstallerPath
        PreviousVersion = $state.PreviousVersion
        PreviousChromiumVersion = $state.PreviousChromiumVersion
        PreviousInstallerPath = $state.PreviousInstallerPath
    }
    # Data continuity: snapshot key profile files before the installer runs.
    # An update must never delete, reset or rewrite the user's profile data.
    $profileRoot = if ($ProfileDir) { $ProfileDir } else { Join-Path $env:LOCALAPPDATA 'Cindra\User Data' }
    $profileBefore = Get-CindraProfileContinuitySnapshot -ProfileRoot $profileRoot
    $continuityIssues = @()
    $exitCode = 0
    try {
        if ($RunInstaller) {
            $exitCode = [int](& $RunInstaller $installerPath $feed $false)
        } else {
            $exitCode = Invoke-CindraInstaller -InstallerPath $installerPath -LogFile $installLog
        }
    } catch {
        $exitCode = -1
        Write-CindraUpdaterLog -UpdaterRoot $UpdaterRoot -Message ('installer exception: ' + $_.Exception.Message)
    }

    $healthy = $false
    if ($exitCode -eq 0) {
        try {
            $installedChromium = if ($GetHealthyChromiumVersion) {
                [string](& $GetHealthyChromiumVersion $feed)
            } else {
                Get-CindraInstalledChromiumVersion
            }
            $healthy = ($installedChromium -and ($installedChromium -eq [string]$feed.chromiumVersion))
            if (-not $healthy) { $exitCode = -2 }
        } catch {
            $exitCode = -2
        }
    }
    if ($exitCode -eq 0) {
        $profileAfter = Get-CindraProfileContinuitySnapshot -ProfileRoot $profileRoot
        $continuityIssues = @(Compare-CindraProfileContinuity -Before $profileBefore -After $profileAfter)
        if ($continuityIssues.Count -gt 0) {
            Write-CindraUpdaterLog -UpdaterRoot $UpdaterRoot -Message ('profile continuity check failed: ' + ($continuityIssues -join '; '))
            $exitCode = -3
        }
    }

    if ($exitCode -ne 0) {
        $err = if ($exitCode -eq -3 -and $continuityIssues.Count -gt 0) {
            'Profile data continuity check failed: ' + ($continuityIssues -join '; ')
        } else {
            "Installer failed with code $exitCode."
        }
        $rolledBack = $false
        $previousInstaller = [string]$oldState.InstallerPath
        if ($previousInstaller -and (Test-Path -LiteralPath $previousInstaller -PathType Leaf) -and ($previousInstaller -ne $installerPath)) {
            try {
                $rbCode = if ($RunInstaller) {
                    [int](& $RunInstaller $previousInstaller $oldState $true)
                } else {
                    Invoke-CindraInstaller -InstallerPath $previousInstaller -LogFile $installLog -AllowDowngrade
                }
                $rolledBack = ($rbCode -eq 0)
                Write-CindraUpdaterLog -UpdaterRoot $UpdaterRoot -Message ("rollback exit code: $rbCode")
            } catch {
                Write-CindraUpdaterLog -UpdaterRoot $UpdaterRoot -Message ('rollback failed: ' + $_.Exception.Message)
            }
        }
        $state.LastResult = if ($rolledBack) { 'rolled-back' } else { 'failed' }
        $state.LastError = $err
        Write-CindraUpdaterState -StatePath $statePath -State $state
        Write-CindraUpdaterLog -UpdaterRoot $UpdaterRoot -Message ($state.LastResult + ': ' + $err)
        return [pscustomobject]@{ Status = $state.LastResult; Message = $err; Version = [string]$feed.version; ChromiumVersion = [string]$feed.chromiumVersion; State = $state; RolledBack = $rolledBack }
    }

    $state.PreviousVersion = $oldState.CurrentVersion
    $state.PreviousChromiumVersion = $oldState.CurrentChromiumVersion
    $state.PreviousInstallerPath = $oldState.InstallerPath
    $state.CurrentVersion = [string]$feed.version
    $state.CurrentChromiumVersion = [string]$feed.chromiumVersion
    $state.InstallerPath = $installerPath
    $state.InstalledAtUtc = (Get-Date).ToUniversalTime().ToString('o')
    $state.LastResult = 'updated'
    $state.LastError = ''
    Write-CindraUpdaterState -StatePath $statePath -State $state
    Write-CindraUpdaterLog -UpdaterRoot $UpdaterRoot -Message ('updated to ' + $feed.version + ' (chromium ' + $feed.chromiumVersion + ')')
    return [pscustomobject]@{ Status = 'updated'; Message = 'Update installed'; Version = [string]$feed.version; ChromiumVersion = [string]$feed.chromiumVersion; State = $state; RolledBack = $false }
}

function Get-CindraInstalledChromiumVersion {
    try {
        $state = Get-ItemProperty -Path 'HKCU:\Software\Cindra' -ErrorAction Stop
        if ($state.pv) { return [string]$state.pv }
    } catch { }
    try {
        $arp = Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Cindra' -ErrorAction Stop
        if ($arp.DisplayVersion) { return [string]$arp.DisplayVersion }
    } catch { }
    return ''
}

function New-CindraReleaseFeedObject {
    param(
        [Parameter(Mandatory = $true)][string]$Version,
        [Parameter(Mandatory = $true)][string]$ChromiumVersion,
        [Parameter(Mandatory = $true)][string]$Url,
        [Parameter(Mandatory = $true)][string]$Sha256,
        [Parameter(Mandatory = $true)][long]$Size,
        [Parameter(Mandatory = $true)][string]$PublishedAt,
        [string]$Channel = 'stable',
        [string]$ReleaseNotesUrl = ''
    )
    $feed = [ordered]@{
        schemaVersion = 1
        channel = $Channel
        version = $Version
        chromiumVersion = $ChromiumVersion
        url = $Url
        sha256 = $Sha256
        size = $Size
        publishedAt = $PublishedAt
    }
    if ($ReleaseNotesUrl) { $feed['releaseNotesUrl'] = $ReleaseNotesUrl }
    $obj = [pscustomobject]$feed
    $error = Get-CindraFeedValidationError -Feed $obj
    if ($error) { throw "Invalid release feed: $error" }
    return $obj
}
