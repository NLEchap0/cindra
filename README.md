# Cindra

A high-performance Windows browser built as a downstream of Chromium.

Cindra keeps full Chrome compatibility (Web Store extensions, DevTools,
inspect) while targeting lower memory use, faster startup and smoother
scrolling. The visual identity is **Lava**: warm dark ground, ember accent,
premium and calm.

**Status (2026-12-20):**
- M0 environment and repository: done.
- M1 branding: Cindra name, window title, Lava icon and `%LOCALAPPDATA%\Cindra`
  user data directory verified; full string/translation and icon coverage is
  still in progress.
- M2 strip and tune: background mode off, prewarm off, sync and GCM disabled,
  Memory Saver enabled by default; the remaining strip/tuning items are being
  implemented.
- M3 benchmark harness: `scripts/measure-baseline.ps1` (startup, private and
  working-set memory, medians) and notes in `docs/superpowers/notes/`.
- M4 official ThinLTO build: built and verified (`out/Release`); PGO phase 1
  collected, phase 2 (`out/PgoUse`) building.
- Lava UI, first-run setup, ad blocker and Chrome profile import: not
  implemented yet; see the gap analysis in
  `docs/superpowers/notes/2026-12-20-deep-analysis.md`.
- M5 installer, signing and updater: planned, not started (signing needs a
  certificate).

## UI

The Lava design system is in
`docs/superpowers/specs/2026-12-17-lava-ui-design-system.md`. Mockups and the
component sheet live in `docs/ui-exploration/` (`lava-components.html`,
`options/18-lava.html`). The native Views theming and the Lava new tab page
are the next UI milestone; the built browser still uses Chromium's stock
surface with Cindra branding.

## Build

Prerequisites: Windows x64, Visual Studio 18 with the C++ workload and ATL,
Windows SDK 10.0.28000.0, Python 3.11, Git, and standalone `gn.exe` and
`ninja.exe` on `PATH` (the depot_tools wrappers need CIPD, which is unavailable
on the reference machine).

    # once (see docs/superpowers/notes/m0-build-environment.md for the
    # toolchain assembly and network workarounds)
    fetch chromium        # untracked checkout in chromium/
    gclient sync -D
    gclient runhooks

    # every build
    scripts/apply-patches.ps1
    scripts/build.ps1 -Config Dev        # or Release, PgoGen, PgoUse
    # equivalent manual form from chromium/src:
    #   Copy-Item ..\..\src\args\<config>.gn out\<Config>\args.gn
    #   gn gen out\<Config> ; ninja -C out\<Config> chrome

Output: `chromium/src/out/<Config>/chrome.exe` (the executable name is kept as
`chrome.exe` for compatibility).

PGO (M4): `scripts/collect-pgo.ps1` runs the instrumented `out/PgoGen` build,
merges raw profiles into `out/pgo/profile.profdata`; `src/args/pgouse.gn`
consumes it. `llvm-profdata.exe` is fetched with
`python tools/clang/scripts/update.py --package=coverage_tools`; V8 builtins
profiles with `python v8/tools/builtins-pgo/download_profiles.py download`.

Checks:

    powershell -File scripts/tests/script-checks.ps1   # script and patch suite
    powershell -File scripts/ui-audit.ps1              # assets, contrast, launch
    powershell -File scripts/measure-baseline.ps1 -Urls ... -Runs 3
    node scripts/compat-smoke.mjs                      # extensions/DNR/SW/storage smoke
    node scripts/ui-smoke.mjs                          # Lava NTP + first-run card checks
    node scripts/startup-metrics.mjs --urls ...        # Startup.* histograms

## Architecture in brief

Cindra is a downstream of Chromium: a small, versioned patch set plus GN args
on top of an unmodified upstream checkout. The checkout is never committed;
only our work is.

- `src/patches/` - numbered patch series applied to `chromium/src`
  (see `docs/patches.md`).
- `src/args/` - GN args per build profile (`dev.gn`, `release.gn`,
  `pgogen.gn`, `pgouse.gn`).
- `src/overrides/` - Cindra-owned UI and resource sources.
- `scripts/` - sync, patch apply/export, build, PGO, benchmark, UI audit,
  dashboard and the script check suite.
- `branding/` - Lava icons, wordmarks, PNG exports and bundled OFL fonts.
- `docs/` - specs, plans, notes, evidence and UI exploration. Start with
  `docs/superpowers/notes/2026-12-20-deep-analysis.md`.

## Credits and license

Cindra is based on the Chromium open-source project - Copyright The Chromium
Authors, licensed under the BSD 3-Clause License. See `LICENSE` for the full
text and third-party notices. Release builds must also ship Chromium's
`LICENSE`, `about:credits` and the Widevine component licence.

## Docs

- Design: `docs/superpowers/specs/`
- Plans: `docs/superpowers/plans/`
- Notes and analysis: `docs/superpowers/notes/`
- Patch series: `docs/patches.md`
- Quality and accessibility standards: `docs/quality-standards.md`
- Compatibility checklist: `docs/extension-compat-checklist.md`
- Release checklist (M5): `docs/release-checklist.md`
