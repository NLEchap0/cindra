# Cindra

A high-performance Windows browser built as a downstream of Chromium.

Cindra keeps full Chrome compatibility (Web Store extensions, DevTools,
inspect) while targeting lower memory use, faster startup and smoother
scrolling. The visual identity is **Lava**: warm dark ground, ember accent,
premium and calm.

**Status (2026-12-20):**
- M0 environment and repository: done.
- M1 branding: Cindra name, window title, Lava icons, ProgIDs and
  `%LOCALAPPDATA%\Cindra` user data directory verified; product strings and
  all 81 translations rebranded to Cindra.
- M2 strip and tune: done for defaults - background mode/prewarm/AI Mode/Lens
  off, sync/sign-in/GCM disabled, metrics/UKM/crash upload and Translate/
  Compose/Optimization Guide off, Memory Saver automatic tab discarding off by
  default, periodic working-set trim of hidden renderers (sessions stay
  alive), plus startup/memory tuning defaults (patches 0006-0011, 0017).
- M3 benchmark harness: `scripts/measure-baseline.ps1` (private commit,
  private working set and total working set, medians),
  `scripts/startup-metrics.mjs` (Startup.* histograms), `scripts/session-smoke.mjs`
  (live-session preservation) and evidence in `docs/evidence/`.
- M4 official ThinLTO + PGO phase 2 build: built and measured
  (`out/PgoUse`, 288.8 MB chrome.dll).
- Lava UI: Lava new tab page with bundled fonts and semantic/accessible
  first-run setup card (default browser, ad blocker toggle off by default,
  privacy note, import bookmarks link); Lava colour mixer covering native
  Views surfaces plus Material 3 system roles so Settings/WebUI share the warm
  dark theme; visible omnibox outline and ember focus rings. Deep analysis,
  WCAG 2.2 AA checks and evidence:
  `docs/superpowers/notes/2026-12-21-ui-ux-deep-analysis.md`,
  `docs/evidence/ui-ux/`. Full custom frame/tab-strip geometry remains open
  (see `docs/ui-exploration/` and the design system).
- Ad blocker extension, Chrome profile import, M5 installer/signing/updater:
  in progress or pending (signing needs a certificate); `mini_installer` is
  being built. Gap analysis: `docs/superpowers/notes/2026-12-20-deep-analysis.md`.

Lava screenshot: `docs/ui-exploration/build-window.png`.

Measured results (see `docs/evidence/`): 10 tabs / 45 s settle: private RAM
992 MB vs Chrome stable 990 MB, startup median 394 ms vs 409 ms. 20 tabs /
45 s settle, 3 runs, **session-preserving** (no tab is discarded or reloaded):
Cindra 2316 MB private commit vs Chrome stable 2430 MB (-4.7%), **private
working set 525 vs 1951 MB (-73.1%)**, total working set 1081 vs 4105 MB
(-73.7%), 36 vs 40 processes; paired startup median 944 vs 984 ms (elevated
by system load during both runs). Hidden tabs stay alive - DOM, input and JS
state are preserved and pages fault back in when the tab is shown again
(`scripts/session-smoke.mjs` 9/9). An earlier immediate freeze/discard mode
reached -62% private commit but reloaded background tabs and was rejected.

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
    node scripts/accessibility-audit.mjs               # WCAG/AX/focus/reflow audit
    node scripts/session-smoke.mjs                     # page sessions survive background trim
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
