# M0 build environment - reproduction notes

> **Relocation (2026-12-21):** the workflow was moved off the external `E:` SSD
> to `C:\Repositories\cindra` and the toolchain to `C:\tools` (the user `PATH`
> was updated accordingly). The `E:\...` paths below are the original M0
> layout and are kept for historical reproduction; substitute the `C:\` paths
> on the current machine.

Practical notes for reproducing the Cindra M0 Chromium build environment on this
machine (Windows 11 x64, Ryzen 5 7430U, 31 GB RAM, Visual Studio 18, `C:` SSD).

Source of truth: the SDD ledger
`.superpowers/sdd/2026-12-17-m0-environment-and-repo/progress.md`, the plan
`docs/superpowers/plans/2026-12-17-m0-environment-and-repo.md`, the script review
`docs/superpowers/notes/scripts-review.md`, and the files listed in section 4.
Items marked **UNVERIFIED** could not be confirmed from the repository or the logs
and must be checked before relying on them.

## 1. What is installed where

| Component | Location | Notes |
|---|---|---|
| depot_tools | `E:\Tools\depot_tools` | Cloned from `https://chromium.googlesource.com/chromium/tools/depot_tools.git`. Added to the user `PATH`. |
| ninja 1.13.2 | `E:\Tools\ninja` | Downloaded from GitHub. |
| gn | `E:\Tools\gn.exe` | Built from the standalone gn repository (MSVC + ninja). |
| Rust toolchain | `chromium\src\third_party\rust-toolchain` | Downloaded from GCS and extracted with `tar` (see section 3). |
| Visual Studio | VS 18 Community | C++ toolset, ATL, Windows SDK 10.0.26100 verified. |
| Chromium checkout | `E:\Repositories\cindra\chromium\` (untracked, git-ignored) | Shallow (`--no-history`). Config in `chromium\.gclient`. |
| Build output | `E:\Repositories\cindra\chromium\src\out\Dev` | `args.gn` copied from `src\args\dev.gn` by `scripts\build.ps1`. |
| Python | system Python 3.11 | Used to run `gclient.py` directly (not vpython3). |

Required long-path setup (plan Task 3, elevated shell):

    reg add "HKLM\SYSTEM\CurrentControlSet\Control\FileSystem" /v LongPathsEnabled /t REG_DWORD /d 1 /f
    git config --global core.longpaths true

Defender exclusions (optional, elevated, skip if policy-managed):

    Add-MpPreference -ExclusionPath 'E:\Repositories\cindra\chromium', 'E:\Repositories\cindra\out'

`DEPOT_TOOLS_WIN_TOOLCHAIN=0` is set by the ledger for the checkout build. It is
**not** present in the user environment on this machine; set it in the shell or
rely on the build configuration that reads it (**UNVERIFIED** how it is set).

## 2. Network constraint: TLS interception

The network uses a TLS-intercepting firewall (Swisscom SecurePOP). It breaks
certificate validation for the googlesource hosts and for CIPD. Consequences:

- **`GIT_SSL_NO_VERIFY=1` is set** for git and gclient. This was an explicit user
  decision: unverified downloads are accepted. Cost: tampering with depot_tools or
  the checkout would go undetected.
- **CIPD is unavailable.** The depot_tools CIPD bootstrap fails, so `autoninja`
  and `gn` from depot_tools cannot run. The wrappers call `ninja` directly and
  use the standalone `gn` from `PATH`.
- Because CIPD and GCS-type dependencies cannot be fetched normally, gclient is
  run with `--ignore-dep-type=gcs` and `--ignore-dep-type=cipd`, and the missing
  pieces are provided manually (section 3).
- Clang downloads from `commondatastorage.googleapis.com` are **not** intercepted,
  so `tools/clang/scripts/update.py` works on this network.
- Network changed mid-session (`192.168.1.x` to `172.16.109.x`). Re-test before
  assuming a sync failure is a code problem.

## 3. Assembled-checkout recipe

Run from `E:\Repositories\cindra`. The checkout is shallow because a full-history
clone ran at about 6.7 MB/s; history can be restored later with
`git fetch --unshallow` inside `chromium\src`.

1. Clone depot_tools to `E:\Tools\depot_tools` and add it to `PATH`.
2. Long-path setup (section 1).
3. Environment for gclient (this is what `scripts\sync.ps1` sets):

       $env:GIT_SSL_NO_VERIFY = '1'
       $env:DEPOT_TOOLS_UPDATE = '0'
       $env:DEPOT_TOOLS_BOOTSTRAP_PYTHON3 = '0'

4. Sync with system Python, shallow, ignoring GCS and CIPD dependency types:

       cd E:\Repositories\cindra\chromium
       python E:\Tools\depot_tools\gclient.py sync -D --no-history --ignore-dep-type=gcs --ignore-dep-type=cipd

   The sync that succeeded was a no-op with no output and exit 0, which is why no
   `sync-m0-shallow-5.log` exists. The checkout state was confirmed afterwards by
   `gn gen` and by the builds. The exact flag spelling comes from the ledger
   (see section 6).

5. Rust toolchain: the GCS dependency was ignored, so it was fetched by hand:

       https://storage.googleapis.com/chromium-browser-clang/Win/rust-toolchain-b8794ab3b96cbe1cd0698ecec35b7ffcedc9e995-1-llvmorg-24-init-22876-g87a9299d.tar.xz

   Downloaded with 8 parallel HTTP range requests (curl), SHA-256
   `864041dcd85670f93b3a74246bc262981e16520e73d43b907afdaed212026238`, extracted
   with `tar`, and copied to `chromium\src\third_party\rust-toolchain`.

6. Clang: run from `chromium\src`:

       python tools/clang/scripts/update.py

   It downloads from `commondatastorage.googleapis.com`, which is not intercepted.

7. clang-format: downloaded from
   `https://storage.googleapis.com/chromium-clang-format/fb0bcaf406ad6f0bd6b4a6347d2abe78a94fb13e`
   into `chromium\src\buildtools\win-format\clang-format.exe`
   (SHA-256 `ee7a1f89733de23daf8ee035f8aebafa52410c9f4dd1f05ee12a95ce517a0953`).

8. Python shim: `chromium\src\third_party\cpython3\host\bin\python3.exe` is a copy
   of the system Python 3.11, used in place of the CIPD-provided interpreter.
   The `script_executable` is pointed at this shim (ledger Task 4).

9. LASTCHANGE: run from `chromium\src`:

       python build\util\lastchange.py -o build\util\LASTCHANGE

10. SDK version: in `chromium\src\build\toolchain\win\setup_toolchain.py`
    (line 24) the SDK version was changed from `'10.0.28000.0'` to
    `'10.0.26100.0'` to match the installed SDK.

11. NTDDI: in `chromium\src\build\config\win\BUILD.gn`, `NTDDI_VERSION` was changed
    from `NTDDI_WIN11_BR` to `NTDDI_WIN11_GE`. `NTDDI_WIN11_BR` (SDK 28000) is
    undefined in SDK 26100 and silently disables header sections. To keep the gate
    `#if !defined(NTDDI_WIN11_BR)` in `base/win/windows_version.cc` working,
    `NTDDI_WIN11_BR=0x0A000011` is also defined.

12. Generate the build directory and build. `scripts\build.ps1` copies
    `src\args\dev.gn` to `out\<Config>\args.gn` and runs `gn gen` without `--args`
    (passing the flattened args on the command line stripped the quotes). The ledger
    records `gn gen` OK with 38315 targets in 84 s.

## 4. Local deviations from upstream (in the checkout)

The checkout is untracked, so these are not visible in git. Each one is local
and must be carried as a patch in M2 (ledger Task 4).

| File | Deviation | Status |
|---|---|---|
| `chromium\.gclient` | `custom_deps` sets `"src/base/tracing/test/data": None`. | Present. The ledger says `custom_deps` cannot disable GCS deps, so this entry does not do what it suggests. Left in place; treat as a no-op until removed. |
| `chromium\src\DEPS` | Ledger Task 3 first disabled `src/base/tracing/test/data` with `'condition': 'False'`, then **reverted** it. The DEPS entry for that path is present in the file. | Reverted per ledger. Confirm with a diff against upstream before relying on it. |
| `chromium\src\build\config\win\BUILD.gn` | `NTDDI_VERSION=NTDDI_WIN11_GE` (was `NTDDI_WIN11_BR`), plus `NTDDI_WIN11_BR=0x0A000011` defined for the gate in `base/win/windows_version.cc`. | Confirmed. |
| `chromium\src\build\toolchain\win\setup_toolchain.py` (line 24) | SDK version `'10.0.28000.0'` changed to `'10.0.26100.0'`. | Confirmed. |
| `chromium\src\third_party\cpython3\host\bin\python3.exe` | Copy of system Python 3.11, replaces the CIPD interpreter. | Confirmed present. |
| `chromium\src\build\util\LASTCHANGE*`, `lastchange.gni` | Generated locally by `build\util\lastchange.py`, not from upstream sync. | Confirmed present. |
| `chromium\src\third_party\rust-toolchain` | Extracted by hand from the GCS tarball (section 3, step 5). | Confirmed directory present. |
| `chromium\src\components\variations\test_data\cipd\BUILD.gn` | Replaced by a stub: an empty `group` target, in place of the CIPD-backed BUILD.gn. | Confirmed. |
| `chromium\src\buildtools\win-format\clang-format.exe` | Downloaded from GCS (section 3, step 7). | Not a source deviation; a manual download. |

Repository-side files (not in the checkout):

- `E:\Repositories\cindra\src\args\dev.gn` - GN args for the M0 dev build.
- `E:\Repositories\cindra\scripts\sync.ps1` - sets the env vars above and runs
  `python <depot_tools>\gclient.py sync -D` in `chromium`. It does **not** run
  `gclient runhooks` and does not pass the `--no-history` or `--ignore-dep-type`
  flags. Use the commands in section 5 for those.
- `E:\Repositories\cindra\scripts\build.ps1` - copies `src\args\dev.gn` to
  `out\<Config>\args.gn`, runs `gn gen` (without `--args`), then
  `ninja -C out\<Config> chrome` from `chromium\src`. It calls `ninja`, not
  `autoninja`, because CIPD is unavailable. The plan text says `autoninja`; the repo
  file is the one that matters.
- `E:\Repositories\cindra\scripts\apply-patches.ps1` and `export-patch.ps1` are
  not in the plan. The script review (`docs\superpowers\notes\scripts-review.md`)
  found bugs in `build.ps1`, `apply-patches.ps1` and `export-patch.ps1`; these have
  been fixed.

Status of verification: the ledger deferred `scripts\sync.ps1` and
`scripts\build.ps1` until the checkout and gn existed. The fixed `build.ps1` is
exercised by the builds recorded in the ledger; rerun it once to confirm the
current version.

## Update 2026-12-20

- Windows SDK 10.0.28000.0 is installed on the build machine; the local
  deviations in `build/config/win/BUILD.gn` (NTDDI) and
  `build/toolchain/win/setup_toolchain.py` (SDK version) have been reverted to
  upstream values. The checkout now differs from upstream only by the applied
  patch series.
- `scripts/sync.ps1` now refuses dirty trees (with `-AllowDirty`/`-Force`
  overrides), keeps TLS verification on unless `-InsecureTls` is passed, and
  restores environment variables afterwards. It still does not run
  `gclient runhooks` (hooks need CIPD, unavailable here).
- `scripts/build.ps1 -Config` accepts `Dev`, `Release`, `PgoGen`, `PgoUse`.
- `scripts/tests/script-checks.ps1` is the verification command for the repo
  scripts (syntax, patch reverse-apply, idempotent apply-patches, ui-audit
  offline, dashboard snapshot, branding scripts, NTP build/type-check).
- Patch 0001/0002 were regenerated as LF so the series reverse-applies cleanly.

## 5. Commands

Sync (incremental, after the initial shallow sync):

    cd E:\Repositories\cindra
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts\sync.ps1

    # equivalent manual form, with the same env vars set
    $env:GIT_SSL_NO_VERIFY = '1'; $env:DEPOT_TOOLS_UPDATE = '0'; $env:DEPOT_TOOLS_BOOTSTRAP_PYTHON3 = '0'
    cd E:\Repositories\cindra\chromium
    python E:\Tools\depot_tools\gclient.py sync -D --no-history --ignore-dep-type=gcs --ignore-dep-type=cipd

Build (incremental, safe to resume; never kill ninja mid-build):

    cd E:\Repositories\cindra
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build.ps1 -Config Dev

    # equivalent manual form
    cd E:\Repositories\cindra\chromium\src
    Copy-Item ..\..\src\args\dev.gn out\Dev\args.gn
    gn gen out\Dev
    ninja -C out\Dev chrome

Smoke build and launch (from the plan):

    autoninja -C out/Dev base      # plan form; prefer ninja on this machine
    Start-Process '.\out\Dev\chrome.exe'

Full build log (plan form):

    autoninja -C out/Dev chrome 2>&1 | Tee-Object -FilePath 'out\Dev\build-m0.log'

## 6. Known gaps and caveats

- The sync that succeeded was a no-op with exit 0 and no output, so no
  `sync-m0-shallow-5.log` exists. Earlier logs `chromium\sync-m0-shallow-4.log`,
  `sync-m0.log`, `sync-m0-shallow.log`, `sync-m0-shallow-2.log` and
  `sync-m0-shallow-3.log` cover failed runs: `luci-auth` not found, GCS test-data
  paths under `src/base/tracing/test/data` failing, and conflicting directories
  moved to `chromium\_bad_scm\...` (`openh264rs`, `openh264`, `openscreen`).
- `chromium\_bad_scm` holds directories moved aside during failed syncs. Do not
  delete it until the sync is confirmed clean; it is part of the failed attempts.
- The `--ignore-dep-type` spelling is taken from the ledger; the exact flags of
  the successful run were not logged in the repository (**UNVERIFIED**).
- Local deviations (section 4) must become versioned patches in M2. Until then a
  fresh checkout will not build without repeating every step in section 3.
