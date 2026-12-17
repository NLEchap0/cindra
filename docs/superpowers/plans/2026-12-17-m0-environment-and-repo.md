# Cindra M0 - Repo, Conventions and Chromium Build Environment - Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Initialize the Cindra repository with its structure and conventions, and get a vanilla Chromium checkout that builds `chrome.exe` on this Windows machine.

**Architecture:** One repository at `E:\Repositories\cindra` holds all downstream work (patches, overrides, GN args, scripts, branding, docs) while the Chromium checkout lives untracked in `chromium/`. depot_tools/gclient manage upstream source; our files are versioned with Gitflow branching and Conventional Commits.

**Tech Stack:** Chromium (stable, GN + Ninja), depot_tools, PowerShell, Git, Visual Studio 18, Python 3.11 (system) with depot_tools' bundled vpython for gclient.

**Spec:** `docs/superpowers/specs/2026-12-16-cindra-design.md`

## Global Constraints

- Windows x64 only.
- Repo root: `E:\Repositories\cindra`; build and checkout live on `E:` (~727 GB free). `C:` and `D:` are not build locations.
- Never commit: `chromium/`, `out/`, `.superpowers/`, credentials or certificates, session exports, `node_modules/`.
- Conventional Commits in English; one atomic commit per logical change.
- Gitflow: `main`, `develop`, `feature/*`, `release/*`, `hotfix/*`.
- README, docs and code comments in English.
- Machine: AMD Ryzen 5 7430U (6C/12T), 31 GB RAM, Windows 11, VS 18, Git, Rust available.
- Build target is `//chrome` (not `content_shell`): extensions and DevTools are mandatory.

## Review Focus

- **Long Windows paths** during checkout/build: a reasonable person expects a 300-char path under `chromium/src` to just work; without long-path support it fails with "The filename or extension is too long". Task 3 pins it.
- **Disk exhaustion** during `gclient sync`: a reasonable person expects the sync to finish on a machine with 727 GB free; run it while something else writes to `E:` and it will not. Task 3 monitors free space.
- **Missing VS components / Windows SDK**: a reasonable person expects `gn gen` to explain what is missing instead of a cryptic linker error; Task 3 reads `gclient runhooks`' requirements check.
- **Multi-hour builds on laptop CPU**: a reasonable person expects the build to survive being backgrounded and to be resumable; Task 5 logs everything and never kills ninja.
- **Antivirus interference**: a reasonable person expects Defender not to quarantine ninja outputs mid-build; Task 3 adds exclusions.

## File Structure

- `.gitignore` - keeps `chromium/`, `out/`, agent scratch and secrets out of git.
- `README.md` - project identity, status, build instructions, architecture note, Chromium credits.
- `src/args/dev.gn` - GN args for the M0 development build; shared by all builds in M0-M3.
- `src/patches/` - versioned Chromium patches (empty in M0).
- `src/overrides/` - our replacement files for Lava UI and branding (empty in M0).
- `scripts/sync.ps1`, `scripts/build.ps1` - thin wrappers around gclient/ninja.
- `branding/` - icons and logos (empty in M0).
- `docs/superpowers/specs/` - design document; `docs/superpowers/plans/` - this plan; `docs/superpowers/notes/` - build baselines.

Later plans (not this one): M1 branding/UI shell, M2 Google-services strip and tuning, M3 benchmarks, M4 LTO/PGO, M5 installer/updater.

---

### Task 1: Repository skeleton and conventions

**Files:**
- Create: `.gitignore`
- Create: `README.md`
- Create: `src/patches/.gitkeep`, `src/overrides/.gitkeep`, `src/args/.gitkeep`, `scripts/.gitkeep`, `branding/.gitkeep`
- Keep: `docs/superpowers/specs/2026-12-16-cindra-design.md` (untracked today)

**Interfaces:**
- Produces: the repository layout every later task builds on; a `.gitignore` that keeps `chromium/` and `out/` out of git.

- [ ] **Step 1: Write `.gitignore`**

```gitignore
# Chromium checkout (managed by depot_tools/gclient)
/chromium/

# Build output
/out/

# Agent scratch and session material
/.superpowers/
/sessions/

# Credentials and certificates
*.pfx
*.p12
*.pem
secrets.*

# Dependencies and caches
node_modules/
__pycache__/
*.pyc

# OS noise
Thumbs.db
desktop.ini
```

- [ ] **Step 2: Create the directory skeleton**

Run (PowerShell, from `E:\Repositories\cindra`):

```powershell
'src\patches','src\overrides','src\args','scripts','branding' | ForEach-Object {
  New-Item -ItemType Directory -Force $_ | Out-Null
  New-Item -ItemType File -Force (Join-Path $_ '.gitkeep') | Out-Null
}
```

Expected: five directories each containing `.gitkeep`.

- [ ] **Step 3: Write `README.md`**

```markdown
# Cindra

A high-performance Windows browser built as a downstream of Chromium.

Cindra keeps full Chrome compatibility (Web Store extensions, DevTools,
inspect) while targeting lower memory use, faster startup and smoother
scrolling.

**Status:** M0 - repository and build environment.

## Build

Prerequisites: Windows x64, Visual Studio 18 with the C++ workload,
Python 3.11, Git, depot_tools on `PATH`.

    # once
    fetch chromium        # untracked checkout in chromium/
    gclient sync -D
    gclient runhooks

    # every build
    scripts/build.ps1

Output: `chromium/src/out/Dev/chrome.exe`.

## Architecture in brief

Cindra is a downstream of Chromium: a small, versioned patch set plus
GN args and overrides on top of an unmodified upstream checkout. The
checkout is never committed; only our work is.

## Credits and license

Cindra is based on the Chromium open-source project - Copyright The
Chromium Authors, licensed under the BSD 3-Clause License. See
`LICENSE` (added with the first release) for the full text.

## Docs

- Design: `docs/superpowers/specs/`
- Plans: `docs/superpowers/plans/`
```

- [ ] **Step 4: Verify the ignore rules**

Run: `git status --short`

Expected: only `.gitignore`, `README.md`, `docs/`, and the `.gitkeep` files appear as untracked. `.superpowers/` does not appear (ignored).

- [ ] **Step 5: Commit the skeleton on `main`**

```powershell
git add .gitignore README.md src scripts branding
git commit -m "chore(repo): initialize Cindra project structure"
git add docs
git commit -m "docs: add Cindra design document"
```

- [ ] **Step 6: Create `develop` (Gitflow)**

Run: `git switch -c develop`

- [ ] **Step 7: Verify branching**

Run: `git branch -vv`

Expected: `main` and `develop`, both pointing at the same commit (`docs: add Cindra design document`), `develop` checked out.

---

### Task 2: depot_tools

**Files:**
- None in the repo (installed to `E:\Tools\depot_tools`).

**Interfaces:**
- Produces: `gclient`, `gn`, `autoninja`, `fetch` on `PATH` for Tasks 3-5.

- [ ] **Step 1: Clone depot_tools**

```powershell
New-Item -ItemType Directory -Force 'E:\Tools' | Out-Null
git clone https://chromium.googlesource.com/chromium/tools/depot_tools.git 'E:\Tools\depot_tools'
```

- [ ] **Step 2: Add it to the user `PATH` (without duplicates)**

```powershell
$p = [Environment]::GetEnvironmentVariable('Path', 'User')
if ($p -notlike '*depot_tools*') {
  [Environment]::SetEnvironmentVariable('Path', $p.TrimEnd(';') + ';E:\Tools\depot_tools', 'User')
}
$env:Path += ';E:\Tools\depot_tools'
```

- [ ] **Step 3: Verify depot_tools bootstraps**

Run: `gclient --version`

Expected: a version string. The first run downloads depot_tools' bundled Python (can take a minute); any "installation of depot_tools" progress text is normal.

---

### Task 3: Chromium checkout

**Files:**
- Creates (untracked): `chromium/.gclient`, `chromium/src/`

**Interfaces:**
- Produces: a synced upstream checkout at `chromium/src` with a working GN/Ninja toolchain.

- [ ] **Step 1: Enable long paths**

Run in an **elevated** shell:

```powershell
reg add "HKLM\SYSTEM\CurrentControlSet\Control\FileSystem" /v LongPathsEnabled /t REG_DWORD /d 1 /f
git config --global core.longpaths true
```

Expected: "The operation completed successfully."

- [ ] **Step 2: Fetch Chromium from the repo root**

Run from `E:\Repositories\cindra`:

```powershell
fetch chromium
```

Expected: creates `chromium/.gclient` and `chromium/src`; ends after gclient hooks. This downloads tens of GB and runs for a long time - do not interrupt it.

- [ ] **Step 3: Sync dependencies**

Run from `E:\Repositories\cindra\chromium`:

```powershell
gclient sync -D
```

Expected: exit code 0 and no "No space left on device". While it runs, `Get-PSDrive E` shows shrinking free space; the checkout needs on the order of 100 GB.

- [ ] **Step 4: Run hooks and read the requirements check**

Run from `E:\Repositories\cindra\chromium\src`:

```powershell
gclient runhooks
```

Expected: hooks run; if Visual Studio components or the Windows SDK are missing, the script names them explicitly ("Windows SDK not found", "Visual Studio component X is missing", ...).

- [ ] **Step 5: Install whatever Step 4 names**

Use the Visual Studio Installer ("Desktop development with C++", ATL/MFC and the Windows 11 SDK) and re-run `gclient runhooks` until the requirements check is silent. Expected: no missing-requirements output.

- [ ] **Step 6: Verify the toolchain inside the checkout**

Run from `chromium\src`: `gn --version`

Expected: a GN version string.

- [ ] **Step 7: Verify git ignores the checkout**

Run from `E:\Repositories\cindra`: `git status --short`

Expected: no `chromium/` entries.

- [ ] **Step 8: Add Defender exclusions (recommended, elevated shell)**

```powershell
Add-MpPreference -ExclusionPath 'E:\Repositories\cindra\chromium', 'E:\Repositories\cindra\out'
```

Expected: no error (may require admin rights; skip if policy-managed).

---

### Task 4: Build arguments

**Files:**
- Create: `src/args/dev.gn`

**Interfaces:**
- Produces: `src/args/dev.gn`, consumed by `scripts/build.ps1` and every build in M0-M3. M4 adds the official/LTO/PGO profile.

- [ ] **Step 1: Write `src/args/dev.gn`**

```gn
# Cindra dev build - Windows x64, no LTO/PGO yet (added in M4)
is_debug = false
is_component_build = false
symbol_level = 1
blink_symbol_level = 0
target_cpu = "x64"
target_os = "win"
proprietary_codecs = true
ffmpeg_branding = "Chrome"
enable_widevine = true
dcheck_always_on = false
```

- [ ] **Step 2: Generate the build directory**

Run from `E:\Repositories\cindra\chromium\src`:

```powershell
$gargs = (Get-Content 'E:\Repositories\cindra\src\args\dev.gn' |
  Where-Object { $_ -match '\S' -and $_ -notmatch '^\s*#' }) -join ' '
gn gen out/Dev --args="$gargs"
```

Expected: `Done. Made N targets from M files in ...`.

- [ ] **Step 3: Verify the args were applied**

Run: `Get-Content out/Dev/args.gn`

Expected: the same key/values as `dev.gn` (GN normalizes them).

- [ ] **Step 4: Commit**

```powershell
git add src/args/dev.gn
git commit -m "build: add dev GN args for Windows x64"
```

---

### Task 5: First build and launch

**Files:**
- Create: `docs/superpowers/notes/2026-12-17-m0-baseline.md`

**Interfaces:**
- Consumes: `out/Dev` from Task 4.
- Produces: `chromium/src/out/Dev/chrome.exe` - the binary every later milestone starts from.

- [ ] **Step 1: Smoke-build a small target**

Run from `chromium\src`:

```powershell
autoninja -C out/Dev base
```

Expected: ninja output ending without `FAILED`; takes minutes to about an hour.

- [ ] **Step 2: Full `chrome` build, logged**

```powershell
autoninja -C out/Dev chrome 2>&1 | Tee-Object -FilePath 'out\Dev\build-m0.log'
```

Expected: ends without `FAILED`; produces `out/Dev/chrome.exe`. On this laptop it takes many hours - run it in the background and let it finish; never kill ninja mid-build (resume with the same command, ninja is incremental).

- [ ] **Step 3: Launch the build once**

```powershell
Start-Process '.\out\Dev\chrome.exe'
```

Expected: stock Chromium opens (default UI - Lava arrives in M1). Close it afterwards.

- [ ] **Step 4: Record the baseline and commit**

Write `docs/superpowers/notes/2026-12-17-m0-baseline.md` with: build duration, `out/Dev` size on disk, `chrome.exe` version, and any warnings worth remembering. Then:

```powershell
New-Item -ItemType Directory -Force 'E:\Repositories\cindra\docs\superpowers\notes' | Out-Null
git add docs/superpowers/notes
git commit -m "docs: record M0 build baseline"
```

---

### Task 6: Sync and build wrappers

**Files:**
- Create: `scripts/sync.ps1`
- Create: `scripts/build.ps1`

**Interfaces:**
- Produces:
  - `scripts/sync.ps1` - no params; runs `gclient sync -D` + `gclient runhooks` in `chromium`.
  - `scripts/build.ps1 [-Config Dev]` - regenerates `out/<Config>` from `src/args/<config>.gn` (lowercase file name) and builds `chrome`.

- [ ] **Step 1: Write `scripts/sync.ps1`**

```powershell
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Push-Location (Join-Path $root 'chromium')
try {
  gclient sync -D
  if ($LASTEXITCODE -ne 0) { throw "gclient sync failed ($LASTEXITCODE)" }
  Push-Location 'src'
  try { gclient runhooks } finally { Pop-Location }
} finally { Pop-Location }
```

- [ ] **Step 2: Write `scripts/build.ps1`**

```powershell
param([string]$Config = 'Dev')
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root 'chromium\src'
$argsFile = Join-Path $root ("src\args\" + $Config.ToLower() + ".gn")
if (-not (Test-Path $argsFile)) { throw "Missing args file: $argsFile" }
$gargs = (Get-Content $argsFile | Where-Object { $_ -match '\S' -and $_ -notmatch '^\s*#' }) -join ' '
Push-Location $src
try {
  gn gen ("out\" + $Config) --args="$gargs"
  if ($LASTEXITCODE -ne 0) { throw "gn gen failed ($LASTEXITCODE)" }
  autoninja -C ("out\" + $Config) chrome
  if ($LASTEXITCODE -ne 0) { throw "ninja failed ($LASTEXITCODE)" }
} finally { Pop-Location }
```

- [ ] **Step 3: Verify `sync.ps1` (incremental)**

Run: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/sync.ps1`

Expected: gclient reports an up-to-date checkout and exits 0 quickly.

- [ ] **Step 4: Verify `build.ps1` (incremental)**

Run: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build.ps1 -Config Dev`

Expected: `gn gen` prints "Done", ninja reports `no work to do` (or finishes a tiny relink), exit 0.

- [ ] **Step 5: Commit**

```powershell
git add scripts/sync.ps1 scripts/build.ps1
git commit -m "build: add sync and build wrappers"
```
