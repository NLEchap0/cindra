# Verification suite for repo scripts (quality standard: every script has a
# verification command). Safe to run at any time: it never builds and never
# modifies tracked files.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File scripts/tests/script-checks.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$pass = 0
$fail = 0
function Check([string]$name, [bool]$ok, [string]$detail = '') {
  if ($ok) { $script:pass++; "PASS  $name $detail" }
  else { $script:fail++; "FAIL  $name $detail" }
}
function Invoke-PsFile([string]$file, [string[]]$arguments = @()) {
  # PS 5.1 turns redirected native stderr into a terminating error under Stop;
  # scope the preference to the call so failing scripts are test results.
  $eap = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $file @arguments 2>&1 | Out-String
  $code = $LASTEXITCODE
  $ErrorActionPreference = $eap
  return [pscustomobject]@{ Exit = $code; Output = $out }
}

"== 1. PowerShell syntax =="
foreach ($file in Get-ChildItem (Join-Path $root 'scripts'), (Join-Path $root 'branding') -Recurse -Filter '*.ps1' -File) {
  if ($file.FullName -like '*\scripts\tests\*') { continue }
  $tokens = $null
  $errors = $null
  [void][System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$tokens, [ref]$errors)
  Check "syntax $($file.Name)" ($errors.Count -eq 0) $(if ($errors.Count -gt 0) { $errors[0].Message } else { '' })
}

"== 2. patch series verification =="
$patchDir = Join-Path $root 'src\patches'
$patches = @(Get-ChildItem $patchDir -Filter '*.patch' -File | Sort-Object Name)
$src = Join-Path $root 'chromium\src'
$verifyPatches = Join-Path $root 'scripts\verify-patches.ps1'
if (Test-Path -LiteralPath (Join-Path $src '.git')) {
  $r = Invoke-PsFile $verifyPatches
  Check 'verify-patches: hygiene + clean apply from HEAD' ($r.Exit -eq 0 -and $r.Output -match 'hygiene: OK' -and $r.Output -match 'clean apply from HEAD: OK' -and $r.Output -match '== verify-patches: PASS ==') (($r.Output -split "`n" | Where-Object { $_ -match 'FAIL|clean apply' } | Select-Object -First 1).Trim())
  $allReverse = $true
  foreach ($p in $patches) {
    & git -C $src apply --check --reverse $p.FullName 2>$null
    if ($LASTEXITCODE -ne 0) { $allReverse = $false; "  reverse check failed: $($p.Name)" }
  }
  Check "all $($patches.Count) patches reverse-apply" $allReverse
  if ($allReverse) {
    $r = Invoke-PsFile (Join-Path $root 'scripts\apply-patches.ps1')
    Check 'apply-patches.ps1 idempotent skip' ($r.Exit -eq 0 -and $r.Output -match "0 applied, $($patches.Count) already applied")
  }
} else {
  'SKIP  chromium checkout not present (verify-patches -SkipCheckout still covered below)'
}

# verify-patches.ps1 positive/negative cases in a throw-away git repo.
$tmpPatches = Join-Path $env:TEMP ("cindra-patches-test-" + [guid]::NewGuid().ToString('N'))
try {
  $repo = Join-Path $tmpPatches 'repo'
  $goodDir = Join-Path $tmpPatches 'good'
  $badDir = Join-Path $tmpPatches 'bad'
  $evilDir = Join-Path $tmpPatches 'evil'
  New-Item -ItemType Directory -Force $repo, $goodDir, $badDir, $evilDir | Out-Null
  & git -C $repo init -q 2>$null
  & git -C $repo config core.autocrlf false
  & git -C $repo config user.email 'test@cindra.local'
  & git -C $repo config user.name 'Cindra Test'
  [IO.File]::WriteAllText((Join-Path $repo 'a.txt'), "one`n")
  & git -C $repo add -- a.txt 2>$null
  & git -C $repo commit -q -m 'base' 2>$null
  [IO.File]::WriteAllText((Join-Path $repo 'a.txt'), "one`ntwo`n")
  $goodPatchPath = Join-Path $goodDir '0001-append-two.patch'
  & git -C $repo diff "--output=$goodPatchPath" -- a.txt 2>$null
  & git -C $repo checkout -q -- a.txt 2>$null
  $r = Invoke-PsFile $verifyPatches @('-PatchDir', $goodDir, '-Checkout', $repo)
  Check 'verify-patches temp repo clean apply PASS' ($r.Exit -eq 0 -and $r.Output -match 'clean apply from HEAD: OK \(1/1 patches' -and $r.Output -match 'working tree: not applied') (($r.Output -split "`n" | Select-Object -Last 3) -join ' | ')

  $goodPatch = Get-Content -LiteralPath $goodPatchPath -Raw
  $badPatch = $goodPatch -replace '(?m)^ one$', ' nope'
  [IO.File]::WriteAllText((Join-Path $badDir '0001-append-two.patch'), $badPatch, (New-Object Text.UTF8Encoding($false)))
  $r = Invoke-PsFile $verifyPatches @('-PatchDir', $badDir, '-Checkout', $repo)
  Check 'verify-patches rejects stale context' ($r.Exit -ne 0 -and $r.Output -match 'does not apply cleanly')

  [IO.File]::WriteAllText((Join-Path $evilDir '0001-evil.patch'), "diff --git a/../evil b/../evil`n--- a/../evil`n+++ b/../evil`n@@ -1 +1 @@`n-a`n+b`n", (New-Object Text.UTF8Encoding($false)))
  $r = Invoke-PsFile $verifyPatches @('-PatchDir', $evilDir, '-Checkout', $repo)
  Check 'verify-patches rejects path traversal' ($r.Exit -ne 0 -and $r.Output -match 'unsafe path')

  [IO.File]::WriteAllText((Join-Path $evilDir '0001-evil.patch'), $goodPatch.Replace("`n", "`r`n"), (New-Object Text.UTF8Encoding($false)))
  $r = Invoke-PsFile $verifyPatches @('-PatchDir', $evilDir, '-Checkout', $repo)
  Check 'verify-patches rejects CRLF patches' ($r.Exit -ne 0 -and $r.Output -match 'CRLF')
} finally {
  Remove-Item -LiteralPath $tmpPatches -Recurse -Force -ErrorAction SilentlyContinue
}

"== 3. build.ps1 rejects invalid -Config =="
$r = Invoke-PsFile (Join-Path $root 'scripts\build.ps1') @('-Config', 'Bogus')
Check 'build.ps1 ValidateSet' ($r.Exit -ne 0 -and $r.Output -match "Config")

"== 4. ui-audit.ps1 offline checks =="
$r = Invoke-PsFile (Join-Path $root 'scripts\ui-audit.ps1') @('-SkipBrowser')
Check 'ui-audit assets + contrast' ($r.Exit -eq 0 -and $r.Output -match 'summary: \d+ pass, 0 fail')

"== 5. progress-dashboard.py snapshot =="
$dashboard = Join-Path $root 'scripts\progress-dashboard.py'
$json = & python $dashboard --once 2>&1 | Out-String
try {
  $snap = $json | ConvertFrom-Json
  Check 'dashboard json parses' ($null -ne $snap.ok) "ok=$($snap.ok)"
} catch {
  Check 'dashboard json parses' $false $_.Exception.Message
}

"== 6. branding/export-assets.ps1 deterministic =="
$beforeFiles = @((Join-Path $root 'branding\favicon.ico')) + @(Get-ChildItem (Join-Path $root 'branding\png') -Filter '*.png' | ForEach-Object FullName)
$hashBefore = @($beforeFiles | ForEach-Object { (Get-FileHash $_ -Algorithm SHA256).Hash })
$r = Invoke-PsFile (Join-Path $root 'branding\export-assets.ps1')
$hashAfter = @($beforeFiles | ForEach-Object { (Get-FileHash $_ -Algorithm SHA256).Hash })
$same = ($hashBefore -join ',') -eq ($hashAfter -join ',')
Check 'export-assets runs and output unchanged' ($r.Exit -eq 0 -and $same)

"== 7. branding-strings.py on fixtures =="
$tmp = Join-Path $env:TEMP ("cindra-brand-test-" + [guid]::NewGuid().ToString('N'))
try {
  New-Item -ItemType Directory -Force (Join-Path $tmp 'chrome\app\resources') | Out-Null
  [IO.File]::WriteAllText((Join-Path $tmp 'chrome\app\chromium_strings.grd'),
    '<grit><message name="X" desc="Chromium description">Welcome to Chromium</message><message name="Y">The Chromium Authors</message></grit>')
  [IO.File]::WriteAllText((Join-Path $tmp 'chrome\app\settings_chromium_strings.grdp'),
    '<grit><message name="Z" desc="Chromium">About Chromium</message></grit>')
  [IO.File]::WriteAllText((Join-Path $tmp 'chrome\app\resources\chromium_strings_it.xtb'),
    '<translationbundle><translation id="X">Benvenuto in Chromium</translation></translationbundle>')
  $script = Join-Path $root 'scripts\branding-strings.py'
  $dry = & python $script --root $tmp 2>&1 | Out-String
  $apply = & python $script --root $tmp --apply 2>&1 | Out-String
  $again = & python $script --root $tmp 2>&1 | Out-String
  $grd = Get-Content (Join-Path $tmp 'chrome\app\chromium_strings.grd') -Raw
  $xtb = Get-Content (Join-Path $tmp 'chrome\app\resources\chromium_strings_it.xtb') -Raw
  $ok = ($dry -match 'would change') -and ($apply -match 'write') -and
        ($again -match 'total: 0 occurrence') -and ($grd -match 'Welcome to Cindra') -and
        ($grd -match 'The Chromium Authors') -and ($grd -match 'desc="Chromium description"') -and
        ($xtb -match 'Benvenuto in Cindra')
  Check 'branding-strings dry/apply/idempotent' $ok
} finally {
  Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

"== 8. apply-branding-icons.ps1 in a temp checkout =="
$tmp = Join-Path $env:TEMP ("cindra-icons-test-" + [guid]::NewGuid().ToString('N'))
try {
  foreach ($d in 'chrome\app\theme\chromium\win\tiles', 'chrome\app\theme\chromium',
                 'chrome\app\theme\default_100_percent\chromium', 'chrome\installer\mini_installer') {
    New-Item -ItemType Directory -Force (Join-Path $tmp $d) | Out-Null
  }
  $r = Invoke-PsFile (Join-Path $root 'scripts\apply-branding-icons.ps1') @('-SrcRoot', $tmp)
  $expected = @(
    'chrome\app\theme\chromium\win\tiles\Logo.png',
    'chrome\app\theme\chromium\win\tiles\SmallLogo.png',
    'chrome\app\theme\chromium\product_logo_48.png',
    'chrome\app\theme\default_100_percent\chromium\product_logo_16.png',
    'chrome\app\theme\default_100_percent\chromium\product_logo_32.png',
    'chrome\installer\mini_installer\mini_installer.ico'
  )
  $all = @($expected | Where-Object { (Test-Path (Join-Path $tmp $_)) -and (Get-Item (Join-Path $tmp $_)).Length -gt 0 })
  Check 'apply-branding-icons writes all icons' ($r.Exit -eq 0 -and $all.Count -eq $expected.Count) "$($all.Count)/$($expected.Count)"
} finally {
  Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

"== 9. build-ntp-override.py =="
$out = Join-Path $env:TEMP ("cindra-ntp-" + [guid]::NewGuid().ToString('N') + '.html')
try {
  $r = & python (Join-Path $root 'scripts\build-ntp-override.py') --out $out 2>&1 | Out-String
  $html = Get-Content -LiteralPath $out -Raw -ErrorAction SilentlyContinue
  $hashMatch = [regex]::Match($r, "csp-hash: (sha256-[A-Za-z0-9+/=]+)")
  $hash = if ($hashMatch.Success) { $hashMatch.Groups[1].Value } else { '' }
  Check 'NTP html has inlined fonts and JS' ($LASTEXITCODE -eq 0 -and $html -match 'data:font/woff2;base64' -and $html -match 'cindraCompleteSetup' -and $html -match '--c-ground')
  $uiFile = Join-Path $root 'chromium\src\chrome\browser\ui\webui\new_tab_page\new_tab_page_ui.cc'
  if ((Test-Path $uiFile) -and $hash) {
    $ui = Get-Content $uiFile -Raw
    Check 'script hash matches new_tab_page_ui.cc CSP' ($ui.Contains($hash)) $hash
  } else {
    'SKIP  checkout CSP hash comparison'
  }
} finally {
  Remove-Item -LiteralPath $out -Force -ErrorAction SilentlyContinue
}

"== 10. Lava NTP TypeScript type-check =="
$nodeExe = Join-Path $root 'chromium\src\third_party\node\win\node.exe'
$tscJs = Join-Path $root 'chromium\src\third_party\node\node_modules\typescript\lib\tsc.js'
if ((Test-Path $nodeExe) -and (Test-Path $tscJs)) {
  $tsFile = Join-Path $root 'src\overrides\new_tab_page\cindra_ntp.ts'
  $out = & $nodeExe $tscJs --strict --noEmit --target ES2022 --lib ESNext,DOM,DOM.Iterable --module ESNext --skipLibCheck $tsFile 2>&1 | Out-String
  Check 'cindra_ntp.ts strict type-check' ($LASTEXITCODE -eq 0) $out.Trim()
} else {
  'SKIP  TypeScript compiler not present in checkout'
}

"== 11. updater library offline tests =="
$r = Invoke-PsFile (Join-Path $root 'scripts\tests\updater-tests.ps1')
Check 'updater-tests pass' ($r.Exit -eq 0 -and $r.Output -match '== summary: \d+ pass, 0 fail ==') ($r.Output -split "`n" | Select-Object -Last 1).Trim()
$r = Invoke-PsFile (Join-Path $root 'scripts\tests\release-gates-tests.ps1')
Check 'release-gates-tests pass' ($r.Exit -eq 0 -and $r.Output -match '== summary: \d+ pass, 0 fail ==') ($r.Output -split "`n" | Select-Object -Last 1).Trim()
$nodeCheck = & node --check (Join-Path $root 'scripts\privacy-audit.mjs') 2>&1
Check 'privacy-audit.mjs syntax' ($LASTEXITCODE -eq 0)

"== 12. installer metadata (read-only) =="
$installer = Join-Path $root 'chromium\src\out\PgoUse\mini_installer.exe'
if (Test-Path -LiteralPath $installer) {
  $r = Invoke-PsFile (Join-Path $root 'scripts\verify-installer.ps1') @('-Config', 'PgoUse')
  Check 'installer metadata is Cindra' ($r.Exit -eq 0 -and $r.Output -match 'summary: \d+ pass, 0 fail') ($r.Output -split "`n" | Select-Object -Last 1).Trim()
} else {
  'SKIP  mini_installer.exe not built'
}

"== 13. version and bundled ad-block metadata =="
$version = Get-Content -LiteralPath (Join-Path $root 'version.json') -Raw | ConvertFrom-Json
Check 'version.json schema' ($version.name -eq 'Cindra' -and $version.version -match '^\d+\.\d+\.\d+$' -and $version.chromiumVersion -match '^\d+\.\d+\.\d+\.\d+$') "v$($version.version)+chromium.$($version.chromiumVersion)"
$vuiPath = Join-Path $root 'chromium\src\chrome\browser\ui\webui\version\version_ui.h'
$vui = if (Test-Path -LiteralPath $vuiPath) { Get-Content -LiteralPath $vuiPath -Raw } else { '' }
Check 'version_ui.h Cindra version matches version.json' ($vui -match [regex]::Escape("kCindraVersion[] = `"$($version.version)`""))
$vfile = Join-Path $root 'chromium\src\chrome\VERSION'
if (Test-Path -LiteralPath $vfile) {
  $vv = @{}
  foreach ($line in Get-Content -LiteralPath $vfile) { if ($line -match '^([A-Z]+)=(\d+)$') { $vv[$Matches[1]] = $Matches[2] } }
  $actualChromium = "$($vv['MAJOR']).$($vv['MINOR']).$($vv['BUILD']).$($vv['PATCH'])"
  Check 'version.json Chromium version matches chrome/VERSION' ($version.chromiumVersion -eq $actualChromium) "$($version.chromiumVersion) vs $actualChromium"
}
$metaFile = Join-Path $env:TEMP ("cindra-release-meta-$([guid]::NewGuid().ToString('N')).json")
try {
  $r = Invoke-PsFile (Join-Path $root 'scripts\release-metadata.ps1') @('-OutFile', $metaFile)
  $metaOk = $false
  if ($r.Exit -eq 0 -and (Test-Path -LiteralPath $metaFile)) {
    $rm = Get-Content -LiteralPath $metaFile -Raw | ConvertFrom-Json
    $metaOk = ($rm.name -eq 'Cindra' -and $rm.version -eq $version.version -and $rm.chromiumVersion -eq $version.chromiumVersion -and $rm.tag -eq "v$($version.version)+chromium.$($version.chromiumVersion)")
  }
  Check 'release-metadata.ps1 outputs expected metadata' $metaOk
} finally { Remove-Item -LiteralPath $metaFile -Force -ErrorAction SilentlyContinue }
$aboutPath = Join-Path $root 'chromium\src\chrome\browser\resources\settings\about_page\about_page.html.ts'
$aboutHtml = if (Test-Path -LiteralPath $aboutPath) { Get-Content -LiteralPath $aboutPath -Raw } else { '' }
Check 'About page shows Cindra release version' ($aboutHtml -match [regex]::Escape("Cindra $($version.version) ·"))
$adblockScript = Join-Path $root 'scripts\build-adblock-override.py'
$r = & python $adblockScript --check 2>&1 | Out-String
Check 'adblock CRX, rules and C++ constants are in sync' ($LASTEXITCODE -eq 0) ($r.Trim() -split "`n" | Select-Object -Last 1)
$manifest = Get-Content -LiteralPath (Join-Path $root 'src\overrides\adblock\manifest.json') -Raw | ConvertFrom-Json
$extConstPath = Join-Path $root 'chromium\src\chrome\common\extensions\extension_constants.h'
$extConst = if (Test-Path -LiteralPath $extConstPath) { Get-Content -LiteralPath $extConstPath -Raw } else { '' }
Check 'bundled adblock version matches manifest' ($manifest.version -eq '1.0.0' -and $extConst -match 'kCindraAdblockVersion\[\]\s*=\s*"1\.0\.0"')
$privacyHtml = Get-Content -LiteralPath (Join-Path $root 'chromium\src\chrome\browser\resources\settings\privacy_page\privacy_page.html.ts') -Raw
$privacyTs = Get-Content -LiteralPath (Join-Path $root 'chromium\src\chrome\browser\resources\settings\privacy_page\privacy_page.ts') -Raw
$prefsUtil = Get-Content -LiteralPath (Join-Path $root 'chromium\src\chrome\browser\extensions\api\settings_private\prefs_util.cc') -Raw
$privacyStrings = Get-Content -LiteralPath (Join-Path $root 'chromium\src\chrome\browser\ui\webui\settings\settings_localized_strings_provider.cc') -Raw
$browserPrefs = Get-Content -LiteralPath (Join-Path $root 'chromium\src\chrome\browser\prefs\browser_prefs.cc') -Raw
$itXtb = Get-Content -LiteralPath (Join-Path $root 'chromium\src\chrome\app\resources\generated_resources_it.xtb') -Raw -Encoding UTF8
Check 'adblock Settings toggle and strings wired' (
  $privacyHtml -match 'pref-key="cindra\.adblock_enabled"' -and
  $privacyTs -match "settings_toggle_button\.js" -and
  $prefsUtil -match 'kCindraAdblockEnabled' -and
  $privacyStrings -match 'cindraAdblockTitle' -and
  $privacyStrings -match 'cindraAdblockDescription' -and
  $itXtb -match 'Blocca annunci e tracker')
Check 'adblock pref is registered and off by default' ($browserPrefs -match 'RegisterBooleanPref\(prefs::kCindraAdblockEnabled, false\)')
Check 'bundled CRX is packaged in default_extensions' ((Get-Content -LiteralPath (Join-Path $root 'chromium\src\chrome\browser\extensions\default_extensions\BUILD.gn') -Raw) -match 'cindra_adblock\.crx')

"== 14. release SBOM =="
$sbomA = Join-Path $env:TEMP ("cindra-sbom-a-" + [guid]::NewGuid().ToString('N') + '.json')
$sbomB = Join-Path $env:TEMP ("cindra-sbom-b-" + [guid]::NewGuid().ToString('N') + '.json')
try {
  $rA = Invoke-PsFile (Join-Path $root 'scripts\sbom.ps1') @('-OutFile', $sbomA)
  $rB = Invoke-PsFile (Join-Path $root 'scripts\sbom.ps1') @('-OutFile', $sbomB)
  if ($rA.Exit -eq 0 -and $rB.Exit -eq 0 -and (Test-Path -LiteralPath $sbomA) -and (Test-Path -LiteralPath $sbomB)) {
    $sbom = Get-Content -LiteralPath $sbomA -Raw | ConvertFrom-Json
    $sbom2 = Get-Content -LiteralPath $sbomB -Raw | ConvertFrom-Json
    $comp = @($sbom.components)
    $chromComp = @($comp | Where-Object { $_.name -eq 'Chromium' })[0]
    $adComp = @($comp | Where-Object { $_.name -eq 'Cindra Ad Block' })[0]
    $app = $sbom.metadata.component
    $lic = @($app.licenses)[0].license.id
    $formatOk = ($sbom.bomFormat -eq 'CycloneDX' -and $sbom.specVersion -eq '1.5' -and $sbom.serialNumber -match '^urn:uuid:[0-9a-f-]{36}$' -and $app.name -eq 'Cindra' -and $app.version -eq $version.version -and $lic -eq 'BSD-3-Clause')
    $compOk = ($chromComp -and $chromComp.version -eq $version.chromiumVersion -and $adComp -and $adComp.version -eq $manifest.version -and $comp.Count -ge 4)
    Check 'SBOM CycloneDX 1.5 structure and components' ($formatOk -and $compOk)
    $allRefs = @($app.'bom-ref') + @($comp | ForEach-Object { $_.'bom-ref' })
    $depsOk = $true
    foreach ($dep in @($sbom.dependencies)) {
      if ($allRefs -notcontains $dep.ref) { $depsOk = $false }
      foreach ($target in @($dep.dependsOn)) { if ($allRefs -notcontains $target) { $depsOk = $false } }
    }
    $serialOk = ($sbom.serialNumber -eq $sbom2.serialNumber)
    Check 'SBOM dependency refs resolve and serial is deterministic' ($depsOk -and $serialOk)
    $hashProps = @{}
    foreach ($p in @($app.properties)) { $hashProps[$p.name] = $p.value }
    $artifactsOk = $true
    foreach ($pair in @(@('chrome.exe', 'cindra:artifact:chrome.exe:sha256'), @('chrome.dll', 'cindra:artifact:chrome.dll:sha256'), @('mini_installer.exe', 'cindra:artifact:mini_installer.exe:sha256'))) {
      $artifactPath = Join-Path $root ("chromium\src\out\PgoUse\$($pair[0])")
      if ((Test-Path -LiteralPath $artifactPath -PathType Leaf) -and $hashProps.ContainsKey($pair[1])) {
        if ($hashProps[$pair[1]] -ne (Get-FileHash -LiteralPath $artifactPath -Algorithm SHA256).Hash) { $artifactsOk = $false }
      }
    }
    if (-not $hashProps.ContainsKey('cindra:chromiumVersion') -or $hashProps['cindra:chromiumVersion'] -ne $version.chromiumVersion) { $artifactsOk = $false }
    Check 'SBOM artifact hashes and Chromium version match build' $artifactsOk
  } else {
    Check 'SBOM CycloneDX 1.5 structure and components' $false (($rA.Output -split "`n" | Select-Object -Last 1).Trim())
  }
} finally {
  Remove-Item -LiteralPath $sbomA, $sbomB -Force -ErrorAction SilentlyContinue
}

"== summary: $pass pass, $fail fail =="
if ($fail -gt 0) { exit 1 }
