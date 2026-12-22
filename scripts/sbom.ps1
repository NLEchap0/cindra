# Generates a CycloneDX 1.5 SBOM for the Cindra desktop release.
# The SBOM lists the top-level deliverable components (Cindra, Chromium,
# bundled ad blocker, bundled fonts), their licences, artifact hashes and the
# dependency graph. Chromium's full third-party licence text is shipped in the
# release licence bundle and enumerated by chrome://credits.
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File scripts/sbom.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File scripts/sbom.ps1 -OutFile dist\sbom.cdx.json -Config PgoUse
param(
    [string]$OutFile,
    [string]$Config = 'PgoUse',
    [string]$GeneratedAt
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}

function New-DeterministicUuid([string]$Seed) {
    $sha = [Security.Cryptography.SHA1]::Create()
    try {
        $bytes = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Seed))
    } finally {
        $sha.Dispose()
    }
    $bytes[6] = [byte](($bytes[6] -band 0x0F) -bor 0x50)
    $bytes[8] = [byte](($bytes[8] -band 0x3F) -bor 0x80)
    $hex = -join ($bytes[0..15] | ForEach-Object { $_.ToString('x2') })
    return ('{0}-{1}-{2}-{3}-{4}' -f $hex.Substring(0, 8), $hex.Substring(8, 4), $hex.Substring(12, 4), $hex.Substring(16, 4), $hex.Substring(20, 12))
}

function New-Prop([string]$Name, [string]$Value) {
    return [ordered]@{ name = $Name; value = $Value }
}

$bsdLicense = @([ordered]@{ license = [ordered]@{ id = 'BSD-3-Clause' } })
$oflLicense = @([ordered]@{ license = [ordered]@{ id = 'OFL-1.1' } })

function New-ExternalRef([string]$Type, [string]$Url) {
    return [ordered]@{ type = $Type; url = $Url }
}

$versionPath = Join-Path $root 'version.json'
if (-not (Test-Path -LiteralPath $versionPath -PathType Leaf)) { throw "Missing version.json: $versionPath" }
$meta = Get-Content -LiteralPath $versionPath -Raw | ConvertFrom-Json
if ($meta.name -ne 'Cindra') { throw 'version.json name must be Cindra.' }
if ([string]$meta.version -notmatch '^\d+\.\d+\.\d+$') { throw "Invalid Cindra version: $($meta.version)" }
$chromiumVersion = [string]$meta.chromiumVersion
$versionFile = Join-Path $root 'chromium\src\chrome\VERSION'
if (Test-Path -LiteralPath $versionFile -PathType Leaf) {
    $v = @{}
    foreach ($line in Get-Content -LiteralPath $versionFile) {
        if ($line -match '^([A-Z]+)=(\d+)$') { $v[$Matches[1]] = $Matches[2] }
    }
    $actual = "$($v['MAJOR']).$($v['MINOR']).$($v['BUILD']).$($v['PATCH'])"
    if ($chromiumVersion -and $chromiumVersion -ne $actual) {
        throw "version.json chromiumVersion ($chromiumVersion) does not match chrome/VERSION ($actual)."
    }
    $chromiumVersion = $actual
}
if ($chromiumVersion -notmatch '^\d+\.\d+\.\d+\.\d+$') { throw 'Missing Chromium version for SBOM.' }

$version = [string]$meta.version
$tag = "v$version+chromium.$chromiumVersion"
$repoUrl = 'https://github.com/NLEchap0/cindra'
$releaseUrl = "$repoUrl/releases/tag/$([Uri]::EscapeDataString($tag))"
if (-not $GeneratedAt) { $GeneratedAt = (Get-Date).ToUniversalTime().ToString('o') }
else {
    $parsed = [DateTimeOffset]::MinValue
    if (-not [DateTimeOffset]::TryParse($GeneratedAt, [ref]$parsed)) { throw 'GeneratedAt must be an ISO timestamp.' }
    $GeneratedAt = $parsed.ToUniversalTime().ToString('o')
}

$gitHead = ''
$gitCommit = ''
$gitBranch = ''
$gitDirty = $null
$tagCommit = ''
try {
    $gitHead = (& git -C $root rev-parse HEAD 2>$null | Out-String).Trim()
    $gitBranch = (& git -C $root rev-parse --abbrev-ref HEAD 2>$null | Out-String).Trim()
    $gitDirty = [bool]((& git -C $root status --porcelain 2>$null | Out-String).Trim())
    $candidate = (& git -C $root rev-list -n 1 "refs/tags/$tag" 2>$null | Out-String).Trim()
    if ($LASTEXITCODE -eq 0 -and $candidate) { $tagCommit = $candidate }
} catch { }
# Prefer the release tag commit for provenance when the tag exists; otherwise
# use the current HEAD.
$gitCommit = if ($tagCommit) { $tagCommit } else { $gitHead }

# Built artifacts: SHA-256 + size as SBOM properties, and hashes for the
# primary installer when present. Optional Linux packages are listed too.
$buildDir = Join-Path (Join-Path (Join-Path $root 'chromium') 'src') (Join-Path 'out' $Config)
$artifactProps = New-Object System.Collections.Generic.List[object]
$primaryInstaller = Join-Path $buildDir 'mini_installer.exe'
$artifactFiles = @()
foreach ($name in @('chrome.exe', 'chrome.dll', 'setup.exe', 'mini_installer.exe')) {
    $path = Join-Path $buildDir $name
    if (Test-Path -LiteralPath $path -PathType Leaf) { $artifactFiles += [pscustomobject]@{ Name = $name; Path = $path } }
}
$linuxDir = Join-Path (Join-Path $root 'dist') 'linux'
if (Test-Path -LiteralPath $linuxDir -PathType Container) {
    foreach ($f in @(Get-ChildItem -LiteralPath $linuxDir -File | Where-Object { $_.Extension -in @('.deb', '.gz') })) {
        $artifactFiles += [pscustomobject]@{ Name = $f.Name; Path = $f.FullName }
    }
}
foreach ($artifact in $artifactFiles) {
    $info = Get-Item -LiteralPath $artifact.Path
    $artifactProps.Add((New-Prop "cindra:artifact:$($artifact.Name):sha256" (Get-Sha256 $artifact.Path)))
    $artifactProps.Add((New-Prop "cindra:artifact:$($artifact.Name):size" ([string]$info.Length)))
}

$adblockManifestPath = Join-Path (Join-Path (Join-Path $root 'src') 'overrides') 'adblock\manifest.json'
$adblockVersion = ''
if (Test-Path -LiteralPath $adblockManifestPath -PathType Leaf) {
    $adblockVersion = [string](Get-Content -LiteralPath $adblockManifestPath -Raw | ConvertFrom-Json).version
}
if (-not $adblockVersion) { throw "Missing bundled ad-block manifest: $adblockManifestPath" }
$adblockCrx = Join-Path (Join-Path (Join-Path $root 'src') 'overrides') 'adblock\cindra_adblock.crx'

$appProps = New-Object System.Collections.Generic.List[object]
$appProps.Add((New-Prop 'cindra:chromiumVersion' $chromiumVersion))
$appProps.Add((New-Prop 'cindra:tag' $tag))
if ($gitCommit) { $appProps.Add((New-Prop 'cindra:gitCommit' $gitCommit)) }
if ($tagCommit -and $gitHead -and $gitHead -ne $tagCommit) { $appProps.Add((New-Prop 'cindra:gitHead' $gitHead)) }
if ($gitBranch) { $appProps.Add((New-Prop 'cindra:gitBranch' $gitBranch)) }
if ($null -ne $gitDirty) { $appProps.Add((New-Prop 'cindra:gitDirty' ([string]$gitDirty).ToLowerInvariant())) }
$appProps.Add((New-Prop 'cindra:buildConfig' $Config))
$appProps.Add((New-Prop 'cindra:licenseBundle' "cindra-$version-licenses.zip"))
$appProps.Add((New-Prop 'cindra:widevine' 'Downloaded separately by Chromium component updates; governed by its own licence.'))
foreach ($p in $artifactProps) { $appProps.Add($p) }

$appComponent = [ordered]@{
    type = 'application'
    'bom-ref' = 'cindra-app'
    name = 'Cindra'
    version = $version
    description = 'Calm, private, accessible Chromium downstream for Windows and Linux.'
    licenses = $bsdLicense
    externalReferences = @(
        (New-ExternalRef 'vcs' "$repoUrl.git"),
        (New-ExternalRef 'distribution' $releaseUrl),
        (New-ExternalRef 'license' "$repoUrl/blob/develop/LICENSE")
    )
    properties = $appProps.ToArray()
}
if (Test-Path -LiteralPath $primaryInstaller -PathType Leaf) {
    $appComponent.Add('hashes', @([ordered]@{ alg = 'SHA-256'; content = (Get-Sha256 $primaryInstaller) }))
}

$adblockComponent = [ordered]@{
    type = 'library'
    'bom-ref' = 'cindra-adblock'
    name = 'Cindra Ad Block'
    version = $adblockVersion
    description = 'Opt-in MV3 blocker bundled with Cindra; self-authored local ruleset, no host permissions.'
    licenses = $bsdLicense
    properties = @(
        (New-Prop 'cindra:component' 'Bundled browser extension (CRX)'),
        (New-Prop 'cindra:defaultState' 'disabled')
    )
}
if (Test-Path -LiteralPath $adblockCrx -PathType Leaf) {
    $adblockComponent.Add('hashes', @([ordered]@{ alg = 'SHA-256'; content = (Get-Sha256 $adblockCrx) }))
}

$components = @(
    [ordered]@{
        type = 'framework'
        'bom-ref' = 'chromium'
        name = 'Chromium'
        version = $chromiumVersion
        description = 'Open-source browser engine and platform on which Cindra is based.'
        licenses = $bsdLicense
        externalReferences = @(
            (New-ExternalRef 'vcs' 'https://chromium.googlesource.com/chromium/src.git'),
            (New-ExternalRef 'website' 'https://www.chromium.org/')
        )
        properties = @(
            (New-Prop 'cindra:thirdPartyNotices' "cindra-$version-licenses.zip (Chromium licence and chrome://credits notices)")
        )
    },
    $adblockComponent,
    [ordered]@{
        type = 'file'
        'bom-ref' = 'font-instrument-sans'
        name = 'Instrument Sans'
        description = 'Variable sans-serif typeface bundled with the Lava new tab page.'
        licenses = $oflLicense
        properties = @(
            (New-Prop 'cindra:fontFile' 'branding/fonts/InstrumentSans-var.woff2'),
            (New-Prop 'cindra:noticeFile' 'OFL-InstrumentSans.txt')
        )
    },
    [ordered]@{
        type = 'file'
        'bom-ref' = 'font-jetbrains-mono'
        name = 'JetBrains Mono'
        description = 'Variable monospace typeface bundled with the Lava new tab page.'
        licenses = $oflLicense
        properties = @(
            (New-Prop 'cindra:fontFile' 'branding/fonts/JetBrainsMono-var.woff2'),
            (New-Prop 'cindra:noticeFile' 'OFL-JetBrainsMono.txt')
        )
    }
)

$seed = "cindra-sbom|$version|$chromiumVersion|$adblockVersion"
if (Test-Path -LiteralPath $primaryInstaller -PathType Leaf) { $seed += '|' + (Get-Sha256 $primaryInstaller) }
$serial = 'urn:uuid:' + (New-DeterministicUuid $seed)

$sbom = [ordered]@{
    bomFormat = 'CycloneDX'
    specVersion = '1.5'
    serialNumber = $serial
    version = 1
    metadata = [ordered]@{
        timestamp = $GeneratedAt
        tools = [ordered]@{
            components = @(
                [ordered]@{
                    type = 'application'
                    name = 'cindra-sbom.ps1'
                    version = '1'
                }
            )
        }
        component = $appComponent
    }
    components = $components
    dependencies = @(
        [ordered]@{ ref = 'cindra-app'; dependsOn = @('chromium', 'cindra-adblock', 'font-instrument-sans', 'font-jetbrains-mono') },
        [ordered]@{ ref = 'chromium'; dependsOn = @() },
        [ordered]@{ ref = 'cindra-adblock'; dependsOn = @() },
        [ordered]@{ ref = 'font-instrument-sans'; dependsOn = @() },
        [ordered]@{ ref = 'font-jetbrains-mono'; dependsOn = @() }
    )
}

if (-not $OutFile) { $OutFile = Join-Path (Join-Path $root 'dist') "cindra-$version-sbom.cdx.json" }
$dir = Split-Path -Parent $OutFile
if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
[IO.File]::WriteAllText($OutFile, (($sbom | ConvertTo-Json -Depth 12) + "`n"), (New-Object Text.UTF8Encoding($false)))
"SBOM written: $OutFile (CycloneDX 1.5, $($components.Count) components, serial $serial)"
