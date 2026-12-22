# Collects the licence/notice files that must accompany a Cindra release.
# Never publishes unsigned binaries; this only assembles local dist files.
param(
    [string]$OutputDir,
    [switch]$Clean
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $OutputDir) { $OutputDir = Join-Path $root 'dist\licenses' }
if ($Clean -and (Test-Path -LiteralPath $OutputDir)) { Remove-Item -LiteralPath $OutputDir -Recurse -Force }
if (-not (Test-Path -LiteralPath $OutputDir)) { New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null }
$items = @()
function Copy-Notice([string]$Source, [string]$Name) {
    if (Test-Path -LiteralPath $Source -PathType Leaf) {
        Copy-Item -LiteralPath $Source -Destination (Join-Path $OutputDir $Name) -Force
        $script:items += [pscustomobject]@{ file = $Name; source = $Source; size = (Get-Item -LiteralPath $Source).Length }
        return $true
    }
    return $false
}
Copy-Notice (Join-Path $root 'LICENSE') 'Cindra-LICENSE.txt' | Out-Null
Copy-Notice (Join-Path $root 'chromium\src\LICENSE') 'Chromium-LICENSE.txt' | Out-Null
Copy-Notice (Join-Path $root 'branding\fonts\OFL-InstrumentSans.txt') 'OFL-InstrumentSans.txt' | Out-Null
Copy-Notice (Join-Path $root 'branding\fonts\OFL-JetBrainsMono.txt') 'OFL-JetBrainsMono.txt' | Out-Null
Copy-Notice (Join-Path $root 'chromium\src\third_party\widevine\LICENSE') 'Widevine-LICENSE.txt' | Out-Null
Copy-Notice (Join-Path $root 'chromium\src\third_party\widevine\README.chromium') 'Widevine-README.chromium.txt' | Out-Null

$notes = @(
    '# Cindra third-party notices',
    '',
    'Cindra is based on The Chromium Projects (BSD 3-Clause). Bundled fonts are',
    'Instrument Sans and JetBrains Mono under the SIL Open Font License 1.1.',
    'Widevine CDM is a proprietary component downloaded separately and governed by',
    'its own licence; see Widevine-LICENSE.txt/README.chromium.txt when present.',
    'The optional bundled ad blocker ships a self-authored domain list; no',
    'third-party filter-list data is included.',
    '',
    'Chromium component notices: open `chrome://credits` in the Cindra build and',
    'save/print the page as HTML/PDF for release packages.',
    '',
    'Bundled files:'
)
foreach ($i in $items) { $notes += ('- {0} ({1})' -f $i.file, $i.source) }
[IO.File]::WriteAllText((Join-Path $OutputDir 'THIRD_PARTY_NOTICES.md'), (($notes -join "`n") + "`n"), (New-Object Text.UTF8Encoding($false)))
$items | Format-Table -AutoSize
"licence bundle: $OutputDir ($($items.Count) files)"
