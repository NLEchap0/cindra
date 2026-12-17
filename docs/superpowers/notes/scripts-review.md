# Review: scripts/ and branding/ PowerShell scripts

Scope: `scripts/sync.ps1`, `scripts/build.ps1`, `scripts/export-patch.ps1`,
`scripts/apply-patches.ps1`, `branding/make-icon.ps1`, `branding/export-assets.ps1`.
Read-only review; no script was modified.

Verification legend:
- **Verified**: reproduced on this machine (Windows PowerShell 5.1, the
  `powershell` binary). PowerShell 7 is not installed here (`pwsh` not found),
  so PS 7 behavior is stated as unverified where it matters.
- **Code-level**: follows from reading the code, not run.

---

## Ranked findings

### 1. [High, Verified] `scripts/apply-patches.ps1:28`: `2>$null` does not suppress stderr under `$ErrorActionPreference = 'Stop'` on PS 5.1

`git apply --check --reverse` on a patch that is *not* applied writes
`error: ...` to stderr. On PS 5.1 that stderr line is turned into a
`NativeCommandError` and, with `Stop`, it terminates the script before line 29
reads `$LASTEXITCODE`. So the idempotency check (the "already applied" path,
and the "not applied yet, go apply it" path) is broken: the first unapplied
patch aborts the run with a PowerShell error instead of being applied.

Reproduction (run with `powershell -File`):

```powershell
$ErrorActionPreference = 'Stop'
python -c "import sys; sys.stderr.write('boom\n'); sys.exit(1)" 2>$null
"after: exit=$LASTEXITCODE"
```

Output: `python : boom ... NativeCommandError` and the line `after:` never prints.

Fix (scope the preference change to the native call):

```powershell
$eap = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
& git -C $src apply --check --reverse $patch.FullName 2>$null
$reversed = $LASTEXITCODE
$ErrorActionPreference = $eap
if ($reversed -eq 0) { ... }
```

Or use `cmd /c` so PowerShell never sees the stderr:
`cmd /c "git -C ""$src"" apply --check --reverse ""$($patch.FullName)"" 2>nul"`.

PS 7 note (unverified here): PS 7.x does not turn redirected native stderr into a
terminating error in the same way, so the bug is most likely PS 5.1-only. The
fix above is harmless on both.

---

### 2. [High, Verified] `scripts/build.ps1:7` and `:10`: gn args with quoted string values are mangled by native argument passing

`src/args/dev.gn` contains quoted values (`target_cpu = "x64"`,
`target_os = "win"`, `ffmpeg_branding = "Chrome"`). Line 7 joins the file into one
string with spaces and line 10 passes it as `--args="$gargs"`. PowerShell 5.1 does
not escape the embedded `"`, so the C runtime strips them.

Reproduction with the exact pattern (`$gargs = 'is_debug = false target_cpu = "x64" target_os = "win"'`,
then `python -c "import sys; print(sys.argv[1:])" --args="$gargs"`):

```
['--args=is_debug = false target_cpu = x64 target_os = win']
```

gn then receives `target_cpu = x64`, an undeclared identifier. The build fails
at `gn gen` (not silently), but it fails on every run with a confusing error.
The `-match '\S' -and -notmatch '^\s*#'` filter (line 7) also has a latent bug:
it only removes full-line comments. Any future inline comment such as
`symbol_level = 1  # note` would, after the join, comment out every argument
that follows it, because gn sees a single line.

Fix: do not pass args on the command line. Copy the file into the output
directory and let gn read it:

```powershell
$outDir = "out\" + $Config
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
Copy-Item -LiteralPath $argsFile -Destination (Join-Path $outDir 'args.gn') -Force
gn gen $outDir
if ($LASTEXITCODE -ne 0) { throw "gn gen failed ($LASTEXITCODE)" }
```

This removes the quoting problem and the inline-comment problem, and keeps the
file as the single source of truth.

---

### 3. [Medium, Code-level] `scripts/apply-patches.ps1:36` and `docs/patches.md` (lines 63-65): `--3way` does not leave the checkout unchanged on conflict

The script's header (lines 6-8), its error text (line 38) and `docs/patches.md`
say the checkout "is left as it is" when a patch fails. That is true for a plain
`git apply`, which is atomic. With `--3way`, git performs a three-way merge and,
when hunks conflict, it writes conflict markers into the working tree and marks
the index entries as unmerged, then exits non-zero. The script then throws, and
the checkout is in a conflicted state. Consequences:

- The next run of `apply-patches.ps1` fails at line 28 (reverse check on a
  conflicted file) and gives no hint about the real cause.
- `export-patch.ps1` on that file would diff conflict markers into a patch.

Fix (option A, matches the documented contract): drop `--3way`. The apply is then
atomic and the doc is accurate. Conflicts are handled by hand as documented.

```powershell
& git -C $src apply $patch.FullName
```

Option B (keep `--3way`): correct the docs and the message to say the conflicted
files are left with markers and unmerged index entries, and add a check in the
catch path, for example `git -C $src diff --name-only --diff-filter=U`, to list
them in the error.

---

### 4. [Medium, Code-level] `scripts/export-patch.ps1:80-82`: `-Number` deletes the existing patch before the new one is written

```powershell
Get-ChildItem -Path $patchDir -Filter "$prefix-*.patch" -File | Remove-Item   # line 80
Move-Item -LiteralPath $tmp -Destination $target -Force                        # line 82
```

If `Move-Item` fails (file locked by an editor or antivirus, cross-drive copy
failure: `$tmp` is in the user temp dir, which may be on another volume than
`E:\`), the old `NNNN-*.patch` is already gone and the new content is not
written. Data loss on a failing regeneration.

Fix: write first, then remove only the other files with that prefix:

```powershell
Move-Item -LiteralPath $tmp -Destination $target -Force
Get-ChildItem -Path $patchDir -Filter "$prefix-*.patch" -File |
  Where-Object { $_.FullName -ne $target } | Remove-Item
```

`Move-Item -Force` already overwrites a same-named target.

---

### 5. [Medium, Code-level] `scripts/sync.ps1:17`: `gclient sync -D` runs on a possibly dirty checkout with no guard

`-D` (`--delete_unversioned_trees`) deletes untracked files and directories in
the checkout. `docs/patches.md` (lines 74-75) says the checkout must be clean
first, but nothing checks it. Work in progress (an unexported new file in
`chromium/src`, which is untracked) can be deleted silently, and a dirty tree
also makes gclient's update fail mid-way.

Fix: refuse to run when the tree is not clean, before calling gclient:

```powershell
$dirty = git -C (Join-Path $root 'chromium') status --porcelain
if ($dirty) { throw "chromium checkout has local changes; export or stash them first:`n$dirty" }
```

Adjust the path to `chromium\src` if the untracked files are in `src`
(the checkout root `chromium/` is the gclient root; `src` is the git repo
export-patch uses). Add `--porcelain` only if you want a non-zero exit on
failure; the snippet is enough for a guard.

---

### 6. [Medium, Code-level, security] `scripts/sync.ps1:6`: TLS verification disabled for the whole gclient run

`$env:GIT_SSL_NO_VERIFY = '1'` turns off certificate checks for every git
operation that gclient performs, including fetches of third-party deps and hooks.
The comment explains the intercepted-TLS reason for this machine, so this may be
intentional. It should not be the default for any other machine or CI. Suggest
gating it on an explicit switch:

```powershell
param([switch]$InsecureTls)
if ($InsecureTls) { $env:GIT_SSL_NO_VERIFY = '1' }
```

Also reset it in the `finally` if you keep it, so the variable does not leak
into the calling shell session.

---

### 7. [Low, Code-level] `scripts/build.ps1:12-13`: no check that `gn` / `ninja` exist

If `gn` or `ninja` is not on PATH, PowerShell throws `CommandNotFoundException`
after `Push-Location`, which the `finally` cleans up, so this is not a silent
failure. A clearer early check helps on new machines:

```powershell
foreach ($tool in 'gn', 'ninja') {
  if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) { throw "$tool not found on PATH" }
}
```

---

### 8. [Low, Code-level] `scripts/build.ps1:4-5`: `-Config` is not validated

`-Config` is used both as a directory name and to build an args path. A value
like `..\x` resolves outside `src\args`. Use:

```powershell
param([ValidateSet('Dev')][string]$Config = 'Dev')
```

Extend the set when new configs (for example `Release`) get args files.

---

### 9. [Low, Code-level] `branding/export-assets.ps1:40-41`: no bounds check on the ICO directory entries

`New-Object byte[] $size` and `[Array]::Copy` use offsets and sizes from the
file header without checking them against `$bytes.Length`. A truncated or corrupt
`cindra.ico` produces a generic .NET `ArgumentException` instead of a clear
message. Add:

```powershell
if ([long]$offset + [long]$size -gt $bytes.Length) {
    throw "Entry $i points past the end of $icoPath."
}
```

---

### 10. [Low, Code-level] `branding/make-icon.ps1`: GDI+ objects are not disposed

`SolidBrush`, `Pen`, `PathGradientBrush`, `LinearGradientBrush` and the
`GraphicsPath` objects are created per size and never disposed (lines 29, 32,
40, 47, 57). Harmless for a one-shot script with seven sizes. Only worth
fixing if the script is ever run in a loop.

---

## Checked and found no breaking issues

- `scripts/sync.ps1`: depot_tools lookup, `$LASTEXITCODE` check and `Pop-Location`
  in `finally` are correct. Only items 5 and 6 above apply.
- `scripts/export-patch.ps1`: intent-to-add cleanup in `finally` (line 85-87),
  temp file cleanup, numbering, and the `-Number` range are correct. Only item 4
  applies. `git -C $src` with relative pathspecs is correct.
- `branding/make-icon.ps1`: ICO directory entry layout (16 bytes, width/height 0
  for 256, offsets) matches the spec. No breaking bugs found.
- `branding/export-assets.ps1`: StrictMode usage, PNG signature check, favicon
  header layout and the double `Dispose` (harmless) are correct. Only item 9.

## Notes on test artifacts

While checking items 1 and 2, two throwaway test scripts were written to
`C:\Users\phone\AppData\Local\Temp\opencode\` (`argtest.ps1`, `errtest.ps1`).
They are outside the repo and can be deleted.
