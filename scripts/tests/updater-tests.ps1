# Offline tests for the Cindra updater library (no network, no registry writes,
# no installer execution). Windows PowerShell 5.1 compatible.
$ErrorActionPreference = 'Stop'
. (Join-Path (Split-Path -Parent $PSScriptRoot) 'updater\CindraUpdater.ps1')

$script:pass = 0
$script:fail = 0
function Check {
    param([string]$Name, [bool]$Ok, [string]$Detail = '')
    if ($Ok) { $script:pass++ } else { $script:fail++ }
    Write-Output ("{0}  {1}{2}" -f $(if ($Ok) { 'PASS' } else { 'FAIL' }), $Name, $(if ($Detail) { ' - ' + $Detail } else { '' }))
}
function Test-Throws {
    param([string]$Name, [scriptblock]$Script, [string]$Contains = '')
    try {
        $null = & $Script
        Check $Name $false 'expected exception'
    } catch {
        $msg = [string]$_.Exception.Message
        Check $Name ($Contains -eq '' -or $msg -like "*$Contains*") $msg
    }
}
function Get-BytesHash {
    param([byte[]]$Bytes)
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return (($sha.ComputeHash($Bytes) | ForEach-Object { $_.ToString('X2') }) -join '') }
    finally { $sha.Dispose() }
}
function New-TestFeed {
    param(
        [string]$Version = '0.2.0',
        [byte[]]$Bytes,
        [string]$ChromiumVersion = '162.0.8223.0',
        [string]$Url = 'https://github.com/NLEchap0/cindra/releases/download/v0.2.0/mini_installer.exe'
    )
    $hash = Get-BytesHash $Bytes
    return [pscustomobject]@{
        schemaVersion = 1
        channel = 'stable'
        version = $Version
        chromiumVersion = $ChromiumVersion
        url = $Url
        sha256 = $hash
        size = [long]$Bytes.Length
        publishedAt = '2026-12-21T00:00:00Z'
    }
}

$allowedHosts = @('github.com', 'objects.githubusercontent.com')
$allowedThumb = ('A' * 64)
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) ('cindra-updater-tests-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tempRoot | Out-Null

try {
    # --- URL policy ---
    Check 'allowlisted HTTPS URL accepted' (Test-CindraHttpsUrl -Url 'https://github.com/NLEchap0/cindra/releases/download/v0.2.0/update.json' -AllowedHosts $allowedHosts)
    Check 'HTTP URL rejected' (-not (Test-CindraHttpsUrl -Url 'http://github.com/a' -AllowedHosts $allowedHosts))
    Check 'file URL rejected' (-not (Test-CindraHttpsUrl -Url 'file:///C:/temp/a.exe' -AllowedHosts $allowedHosts))
    Check 'UNC path rejected' (-not (Test-CindraHttpsUrl -Url '\\server\share\a.exe' -AllowedHosts $allowedHosts))
    Check 'non-allowlisted host rejected' (-not (Test-CindraHttpsUrl -Url 'https://evil.example/a.exe' -AllowedHosts $allowedHosts))
    Check 'URL with credentials rejected' (-not (Test-CindraHttpsUrl -Url 'https://user:pass@github.com/a' -AllowedHosts $allowedHosts))

    # --- SHA-256 ---
    $bytes1 = [Text.Encoding]::UTF8.GetBytes('cindra-payload-one')
    $file1 = Join-Path $tempRoot 'payload1.bin'
    [IO.File]::WriteAllBytes($file1, $bytes1)
    $hash1 = Get-BytesHash $bytes1
    Check 'SHA-256 format validation' ((Test-CindraSha256Format $hash1) -and -not (Test-CindraSha256Format 'xyz') -and -not (Test-CindraSha256Format ('a' * 63)))
    Check 'SHA-256 matching file passes' (Test-CindraSha256 -Path $file1 -ExpectedHash $hash1)
    Check 'SHA-256 mismatch fails' (-not (Test-CindraSha256 -Path $file1 -ExpectedHash ('0' * 64)))

    # --- Feed schema and JSON ---
    $feed1 = New-TestFeed -Bytes $bytes1
    Check 'valid feed object passes validation' (Test-CindraFeedObject $feed1)
    $bad = $feed1.PSObject.Copy(); $bad.schemaVersion = 2
    Check 'bad feed schema rejected' (-not (Test-CindraFeedObject $bad))
    $bad = $feed1.PSObject.Copy(); $bad.version = '1.0'
    Check 'bad feed semantic version rejected' (-not (Test-CindraFeedObject $bad))
    $bad = $feed1.PSObject.Copy(); $bad.sha256 = 'abc'
    Check 'bad feed hash rejected' (-not (Test-CindraFeedObject $bad))
    $bad = $feed1.PSObject.Copy(); $bad.size = 0
    Check 'zero feed size rejected' (-not (Test-CindraFeedObject $bad))
    $bad = $feed1.PSObject.Copy()
    $bad | Add-Member -NotePropertyName releaseNotesUrl -NotePropertyValue 'http://example.test/notes'
    Check 'non-HTTPS release notes URL rejected' (-not (Test-CindraFeedObject $bad))
    $feedJson = $feed1 | ConvertTo-Json -Depth 4
    $parsed = ConvertFrom-CindraFeedJson -Json $feedJson
    Check 'feed JSON round-trip' ($parsed.version -eq '0.2.0' -and $parsed.size -eq [long]$bytes1.Length)
    Test-Throws 'oversized feed JSON rejected' { ConvertFrom-CindraFeedJson -Json (' ' * 70000) } 'larger than 64 KB'
    Test-Throws 'invalid feed JSON rejected' { ConvertFrom-CindraFeedJson -Json 'not-json' } 'not valid JSON'
    Test-Throws 'release feed builder rejects invalid feed' { New-CindraReleaseFeedObject -Version '1.0' -ChromiumVersion '162.0.8223.0' -Url 'https://github.com/a' -Sha256 $hash1 -Size 10 -PublishedAt '2026-12-21T00:00:00Z' } 'Invalid release feed'

    # --- Versions and eligibility ---
    Check 'semantic version comparison' ((Compare-CindraVersion -Candidate '0.2.0' -Reference '0.1.0') -eq 1 -and (Compare-CindraVersion -Candidate '0.1.0' -Reference '0.1.0') -eq 0 -and (Compare-CindraVersion -Candidate '0.1.0' -Reference '0.2.0') -eq -1)
    Check 'four-part Chromium comparison' ((Compare-CindraVersion -Candidate '162.0.8223.1' -Reference '162.0.8223.0' -FourPart) -eq 1 -and (Compare-CindraVersion -Candidate '162.0.8222.9' -Reference '162.0.8223.0' -FourPart) -eq -1)
    $stateEmpty = New-CindraUpdaterState
    Check 'empty state accepts newer feed with installed Chromium' ((Get-CindraUpdateEligibility -Feed $feed1 -State $stateEmpty -InstalledChromiumVersion '162.0.8223.0').Eligible)
    Check 'no installed Cindra refuses update' (-not (Get-CindraUpdateEligibility -Feed $feed1 -State $stateEmpty -InstalledChromiumVersion '').Eligible)
    $stateNewer = New-CindraUpdaterState; $stateNewer.CurrentVersion = '0.2.0'
    Check 'equal Cindra version refused' (-not (Get-CindraUpdateEligibility -Feed $feed1 -State $stateNewer -InstalledChromiumVersion '').Eligible)
    Check 'older Chromium version refused' (-not (Get-CindraUpdateEligibility -Feed $feed1 -State $stateEmpty -InstalledChromiumVersion '163.0.0.0').Eligible)

    # --- Signature policy (pure logic) ---
    Check 'valid pinned signature accepted' (Test-CindraSignatureInfo -Status 'Valid' -Thumbprint ('a' * 64) -AllowedPublisherThumbprints @($allowedThumb))
    Check 'wrong signer thumbprint rejected' (-not (Test-CindraSignatureInfo -Status 'Valid' -Thumbprint ('B' * 64) -AllowedPublisherThumbprints @($allowedThumb)))
    Check 'unsigned status rejected' (-not (Test-CindraSignatureInfo -Status 'NotSigned' -Thumbprint '' -AllowedPublisherThumbprints @($allowedThumb)))
    Check 'empty pin list rejected' (-not (Test-CindraSignatureInfo -Status 'Valid' -Thumbprint $allowedThumb -AllowedPublisherThumbprints @()))

    # --- State persistence ---
    $statePath = Join-Path $tempRoot 'state-test.json'
    $state = New-CindraUpdaterState
    $state.CurrentVersion = '0.2.0'; $state.CurrentChromiumVersion = '162.0.8223.0'; $state.LastResult = 'updated'
    Write-CindraUpdaterState -StatePath $statePath -State $state
    $loaded = Read-CindraUpdaterState -StatePath $statePath
    Check 'state round-trip' ($loaded.CurrentVersion -eq '0.2.0' -and $loaded.CurrentChromiumVersion -eq '162.0.8223.0' -and $loaded.LastResult -eq 'updated')
    [IO.File]::WriteAllText($statePath, '{broken json')
    $recovered = Read-CindraUpdaterState -StatePath $statePath
    Check 'corrupt state recovers to defaults' ($recovered.CurrentVersion -eq '' -and $recovered.LastResult -eq '')

    # --- Mocked update flows ---
    $script:testFeed = $feed1
    $script:testFeedJson = ($feed1 | ConvertTo-Json -Depth 4)
    $script:testBytes = $bytes1
    $script:verifyOk = $true
    $script:healthy = '162.0.8223.0'
    $script:runs = New-Object Collections.ArrayList
    $script:downloads = New-Object Collections.ArrayList
    $script:runnerHook = $null

    # Synthetic profile files for the data-continuity guard.
    $profileDir = Join-Path $tempRoot 'profile'
    New-Item -ItemType Directory -Force -Path (Join-Path $profileDir 'Default\Network') | Out-Null
    [IO.File]::WriteAllText((Join-Path $profileDir 'Local State'), '{"profile":{"last_used":"Default"}}')
    [IO.File]::WriteAllText((Join-Path $profileDir 'Default\Bookmarks'), '{"roots":{"bookmark_bar":{"children":[]}}}')
    [IO.File]::WriteAllText((Join-Path $profileDir 'Default\History'), 'history-fixture')
    [IO.File]::WriteAllText((Join-Path $profileDir 'Default\Login Data'), 'logins-fixture')
    [IO.File]::WriteAllText((Join-Path $profileDir 'Default\Preferences'), '{"homepage":"https://example.org"}')
    [IO.File]::WriteAllText((Join-Path $profileDir 'Default\Network\Cookies'), 'cookies-fixture')

    $baseParams = @{
        FeedUrl = 'https://github.com/NLEchap0/cindra/releases/download/v0.2.0/update.json'
        AllowedFeedHosts = @('github.com')
        AllowedDownloadHosts = @('github.com')
        AllowedPublisherThumbprints = @($allowedThumb)
        InstalledChromiumVersion = '162.0.8223.0'
        ProfileDir = $profileDir
        FetchFeed = { param($u) $script:testFeedJson }
        DownloadInstaller = { param($u, $p) $script:downloads.Add($u) | Out-Null; [IO.File]::WriteAllBytes($p, $script:testBytes) }
        VerifyInstaller = { param($p, $f) [bool]$script:verifyOk }
        RunInstaller = {
            param($installer, $payload, $allowDowngrade)
            $script:runs.Add([pscustomobject]@{ installer = $installer; payload = $payload; allowDowngrade = $allowDowngrade }) | Out-Null
            if ($script:runnerHook) { return [int](& $script:runnerHook $installer $payload $allowDowngrade) }
            return 0
        }
        GetHealthyChromiumVersion = { param($f) [string]$script:healthy }
    }

    $root1 = Join-Path $tempRoot 'root1'
    $p = $baseParams.Clone(); $p.UpdaterRoot = $root1
    $result = Invoke-CindraUpdate @p
    $st = Read-CindraUpdaterState -StatePath (Join-Path $root1 'state.json')
    Check 'happy path updates state' ($result.Status -eq 'updated' -and $st.CurrentVersion -eq '0.2.0' -and $st.CurrentChromiumVersion -eq '162.0.8223.0' -and $st.LastResult -eq 'updated')
    Check 'happy path caches verified installer' ((Test-Path -LiteralPath (Join-Path $root1 'cache\0.2.0\mini_installer.exe')) -and (Test-CindraSha256 -Path (Join-Path $root1 'cache\0.2.0\mini_installer.exe') -ExpectedHash $hash1))
    Check 'happy path ran installer once' ($script:runs.Count -eq 1 -and $script:downloads.Count -eq 1)
    Check 'happy path preserves profile data' ((Test-Path -LiteralPath (Join-Path $profileDir 'Default\Bookmarks')) -and (Test-Path -LiteralPath (Join-Path $profileDir 'Default\Login Data')) -and (Test-Path -LiteralPath (Join-Path $profileDir 'Default\Network\Cookies')) -and (Get-Content -LiteralPath (Join-Path $profileDir 'Default\Preferences') -Raw) -like '*example.org*')

    # Snapshot helpers: unchanged snapshot passes; modified/deleted files are reported.
    $snapA = Get-CindraProfileContinuitySnapshot -ProfileRoot $profileDir
    $snapB = Get-CindraProfileContinuitySnapshot -ProfileRoot $profileDir
    Check 'profile snapshot is stable when unchanged' (@(Compare-CindraProfileContinuity -Before $snapA -After $snapB).Count -eq 0)
    $unitProfile = Join-Path $tempRoot 'profileUnit'
    New-Item -ItemType Directory -Force -Path (Join-Path $unitProfile 'Default') | Out-Null
    [IO.File]::WriteAllText((Join-Path $unitProfile 'Default\Bookmarks'), 'one')
    [IO.File]::WriteAllText((Join-Path $unitProfile 'Default\History'), 'two')
    $snapUnit = Get-CindraProfileContinuitySnapshot -ProfileRoot $unitProfile
    [IO.File]::WriteAllText((Join-Path $unitProfile 'Default\Bookmarks'), 'changed')
    Remove-Item -LiteralPath (Join-Path $unitProfile 'Default\History') -Force
    $issuesUnit = @(Compare-CindraProfileContinuity -Before $snapUnit -After (Get-CindraProfileContinuitySnapshot -ProfileRoot $unitProfile))
    Check 'profile snapshot detects changed and missing files' ($issuesUnit.Count -eq 2 -and ($issuesUnit -join ' ') -like '*changed*' -and ($issuesUnit -join ' ') -like '*missing*')

    $result2 = Invoke-CindraUpdate @p
    Check 'second run is up-to-date without download/install' ($result2.Status -eq 'up-to-date' -and $script:runs.Count -eq 1 -and $script:downloads.Count -eq 1)

    $rootCheck = Join-Path $tempRoot 'rootCheck'
    $script:runs.Clear(); $script:downloads.Clear()
    $p = $baseParams.Clone(); $p.UpdaterRoot = $rootCheck; $p.CheckOnly = $true
    $resultCheck = Invoke-CindraUpdate @p
    $stateCheck = Read-CindraUpdaterState -StatePath (Join-Path $rootCheck 'state.json')
    Check 'check-only reports availability without install' ($resultCheck.Status -eq 'available' -and $script:runs.Count -eq 0 -and $stateCheck.CurrentVersion -eq '')

    $rootBadHash = Join-Path $tempRoot 'rootBadHash'
    $script:runs.Clear(); $script:downloads.Clear(); $script:verifyOk = $true
    $savedBytes = $script:testBytes
    $tampered = [byte[]]$bytes1.Clone()
    $tampered[0] = [byte](($tampered[0] + 1) % 256)
    $script:testBytes = $tampered
    $p = $baseParams.Clone(); $p.UpdaterRoot = $rootBadHash
    $resultBad = Invoke-CindraUpdate @p
    $stateBad = Read-CindraUpdaterState -StatePath (Join-Path $rootBadHash 'state.json')
    Check 'hash mismatch refused before installer' ($resultBad.Status -eq 'failed' -and $resultBad.Message -like '*SHA-256*' -and $script:runs.Count -eq 0 -and $stateBad.LastResult -eq 'failed')
    Check 'hash mismatch leaves no final installer' (-not (Test-Path -LiteralPath (Join-Path $rootBadHash 'cache\0.2.0\mini_installer.exe')))
    $script:testBytes = $savedBytes

    $rootSize = Join-Path $tempRoot 'rootSize'
    $script:runs.Clear(); $script:downloads.Clear()
    $script:testBytes = [Text.Encoding]::UTF8.GetBytes('short')
    $p = $baseParams.Clone(); $p.UpdaterRoot = $rootSize
    $resultSize = Invoke-CindraUpdate @p
    Check 'size mismatch refused before installer' ($resultSize.Status -eq 'failed' -and $resultSize.Message -like '*size mismatch*' -and $script:runs.Count -eq 0)
    $script:testBytes = $savedBytes

    $rootSig = Join-Path $tempRoot 'rootSig'
    $script:runs.Clear(); $script:downloads.Clear(); $script:verifyOk = $false
    $p = $baseParams.Clone(); $p.UpdaterRoot = $rootSig
    $resultSig = Invoke-CindraUpdate @p
    Check 'invalid signature refused before installer' ($resultSig.Status -eq 'failed' -and $resultSig.Message -like '*signature*' -and $script:runs.Count -eq 0)
    $script:verifyOk = $true

    $rootChromiumDowngrade = Join-Path $tempRoot 'rootChromiumDowngrade'
    $script:runs.Clear(); $script:downloads.Clear()
    $p = $baseParams.Clone(); $p.UpdaterRoot = $rootChromiumDowngrade; $p.InstalledChromiumVersion = '163.0.0.0'
    $resultCr = Invoke-CindraUpdate @p
    Check 'Chromium downgrade skipped' ($resultCr.Status -eq 'up-to-date' -and $script:runs.Count -eq 0 -and $script:downloads.Count -eq 0)

    $rootCindraDowngrade = Join-Path $tempRoot 'rootCindraDowngrade'
    Write-CindraUpdaterState -StatePath (Join-Path $rootCindraDowngrade 'state.json') -State $stateNewer
    $script:runs.Clear(); $script:downloads.Clear()
    $p = $baseParams.Clone(); $p.UpdaterRoot = $rootCindraDowngrade
    $resultCd = Invoke-CindraUpdate @p
    Check 'Cindra downgrade/equal version skipped' ($resultCd.Status -eq 'up-to-date' -and $script:runs.Count -eq 0 -and $script:downloads.Count -eq 0)

    Test-Throws 'missing publisher pin fails closed' {
        $q = $baseParams.Clone(); $q.UpdaterRoot = (Join-Path $tempRoot 'rootNoPin'); $q.AllowedPublisherThumbprints = @()
        Invoke-CindraUpdate @q
    } 'publisher signing thumbprint'
    Test-Throws 'HTTP feed URL refused' {
        $q = $baseParams.Clone(); $q.UpdaterRoot = (Join-Path $tempRoot 'rootHttp'); $q.FeedUrl = 'http://github.com/update.json'
        Invoke-CindraUpdate @q
    } 'HTTPS'

    # Rollback path: previous v0.2.0 cached, v0.3.0 install fails, previous re-run with downgrade.
    $rootRollback = Join-Path $tempRoot 'rootRollback'
    $prevBytes = [Text.Encoding]::UTF8.GetBytes('previous-installer-v0.2.0')
    $prevDir = Join-Path $rootRollback 'cache\0.2.0'
    New-Item -ItemType Directory -Force -Path $prevDir | Out-Null
    $prevPath = Join-Path $prevDir 'mini_installer.exe'
    [IO.File]::WriteAllBytes($prevPath, $prevBytes)
    $prevState = New-CindraUpdaterState
    $prevState.CurrentVersion = '0.2.0'; $prevState.CurrentChromiumVersion = '162.0.8223.0'; $prevState.InstallerPath = $prevPath; $prevState.LastResult = 'updated'
    Write-CindraUpdaterState -StatePath (Join-Path $rootRollback 'state.json') -State $prevState
    $bytes3 = [Text.Encoding]::UTF8.GetBytes('new-installer-v0.3.0')
    $feed3 = New-TestFeed -Version '0.3.0' -Bytes $bytes3 -ChromiumVersion '162.0.8223.0' -Url 'https://github.com/NLEchap0/cindra/releases/download/v0.3.0/mini_installer.exe'
    $script:testFeedJson = ($feed3 | ConvertTo-Json -Depth 4)
    $script:testBytes = $bytes3
    $script:runs.Clear(); $script:downloads.Clear()
    $script:runnerHook = {
        param($installer, $payload, $allowDowngrade)
        if ($allowDowngrade) { return 0 }
        return 7
    }
    $p = $baseParams.Clone(); $p.UpdaterRoot = $rootRollback
    $resultRb = Invoke-CindraUpdate @p
    $stateRb = Read-CindraUpdaterState -StatePath (Join-Path $rootRollback 'state.json')
    Check 'failed install triggers rollback with previous installer' ($resultRb.Status -eq 'rolled-back' -and $resultRb.RolledBack -and $script:runs.Count -eq 2 -and $script:runs[1].allowDowngrade -eq $true -and $script:runs[1].installer -eq $prevPath)
    Check 'rollback keeps previous current version' ($stateRb.CurrentVersion -eq '0.2.0' -and $stateRb.LastResult -eq 'rolled-back')
    $script:runnerHook = $null

    # Health check mismatch fails update.
    $rootHealth = Join-Path $tempRoot 'rootHealth'
    $script:testFeedJson = ($feed1 | ConvertTo-Json -Depth 4)
    $script:testBytes = $bytes1
    $script:healthy = '999.0.0.0'
    $script:runs.Clear(); $script:downloads.Clear()
    $p = $baseParams.Clone(); $p.UpdaterRoot = $rootHealth
    $resultHealth = Invoke-CindraUpdate @p
    Check 'post-install health mismatch reported failed' ($resultHealth.Status -eq 'failed' -and $resultHealth.Message -like '*failed with code*')
    $script:healthy = '162.0.8223.0'

    # Profile continuity guard: an installer that deletes/changes profile data
    # must not be accepted as a successful update.
    $rootContinuity = Join-Path $tempRoot 'rootContinuity'
    $badProfile = Join-Path $tempRoot 'profileBad'
    New-Item -ItemType Directory -Force -Path (Join-Path $badProfile 'Default') | Out-Null
    [IO.File]::WriteAllText((Join-Path $badProfile 'Default\Bookmarks'), 'keep-me')
    [IO.File]::WriteAllText((Join-Path $badProfile 'Default\History'), 'history-before-update')
    $script:testFeedJson = ($feed1 | ConvertTo-Json -Depth 4)
    $script:testBytes = $bytes1
    $script:healthy = '162.0.8223.0'
    $script:runnerHook = {
        param($installer, $payload, $allowDowngrade)
        if ($allowDowngrade) { return 0 }
        Remove-Item -LiteralPath (Join-Path $badProfile 'Default\History') -Force
        return 0
    }
    $script:runs.Clear(); $script:downloads.Clear()
    $p = $baseParams.Clone(); $p.UpdaterRoot = $rootContinuity; $p.ProfileDir = $badProfile
    $resultCont = Invoke-CindraUpdate @p
    $stateCont = Read-CindraUpdaterState -StatePath (Join-Path $rootContinuity 'state.json')
    Check 'profile continuity violation blocks update' ($resultCont.Status -eq 'failed' -and $resultCont.Message -like '*continuity*' -and $stateCont.CurrentVersion -eq '' -and $stateCont.LastResult -eq 'failed' -and $script:runs.Count -eq 1)

    # Same violation with a previous cached installer triggers rollback and
    # keeps the previous version recorded.
    $rootContRb = Join-Path $tempRoot 'rootContinuityRollback'
    $prevPath2 = Join-Path $rootContRb 'cache\0.2.0\mini_installer.exe'
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $prevPath2) | Out-Null
    [IO.File]::WriteAllBytes($prevPath2, $prevBytes)
    $prevState2 = New-CindraUpdaterState
    $prevState2.CurrentVersion = '0.2.0'; $prevState2.CurrentChromiumVersion = '162.0.8223.0'; $prevState2.InstallerPath = $prevPath2; $prevState2.LastResult = 'updated'
    Write-CindraUpdaterState -StatePath (Join-Path $rootContRb 'state.json') -State $prevState2
    $script:testFeedJson = ($feed3 | ConvertTo-Json -Depth 4)
    $script:testBytes = $bytes3
    $badProfile2 = Join-Path $tempRoot 'profileBad2'
    New-Item -ItemType Directory -Force -Path (Join-Path $badProfile2 'Default') | Out-Null
    [IO.File]::WriteAllText((Join-Path $badProfile2 'Default\Bookmarks'), 'keep-me-2')
    $script:runnerHook = {
        param($installer, $payload, $allowDowngrade)
        if ($allowDowngrade) { return 0 }
        [IO.File]::WriteAllText((Join-Path $badProfile2 'Default\Bookmarks'), 'corrupted')
        return 0
    }
    $script:runs.Clear()
    $p = $baseParams.Clone(); $p.UpdaterRoot = $rootContRb; $p.ProfileDir = $badProfile2
    $resultContRb = Invoke-CindraUpdate @p
    $stateContRb = Read-CindraUpdaterState -StatePath (Join-Path $rootContRb 'state.json')
    Check 'profile continuity violation rolls back and keeps previous version' ($resultContRb.Status -eq 'rolled-back' -and $resultContRb.RolledBack -and $stateContRb.CurrentVersion -eq '0.2.0' -and $stateContRb.LastError -like '*continuity*' -and $script:runs.Count -eq 2 -and $script:runs[1].allowDowngrade -eq $true)
    $script:runnerHook = $null
} finally {
    if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue }
}

Write-Output ("== summary: {0} pass, {1} fail ==" -f $script:pass, $script:fail)
if ($script:fail -gt 0) { exit 1 }
exit 0
