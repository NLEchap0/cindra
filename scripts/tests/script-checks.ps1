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

"== 2. patch series reverse-applies cleanly =="
$patchDir = Join-Path $root 'src\patches'
$patches = @(Get-ChildItem $patchDir -Filter '*.patch' -File | Sort-Object Name)
$src = Join-Path $root 'chromium\src'
if (Test-Path -LiteralPath (Join-Path $src '.git')) {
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
  'SKIP  chromium checkout not present'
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

"== summary: $pass pass, $fail fail =="
if ($fail -gt 0) { exit 1 }
