# M4 results - ThinLTO build

Measured 2026-12-19 on this laptop. 10 real tabs, 45 s settle, 3 runs,
`scripts/measure-baseline.ps1`.

| Build | Startup avg (ms) | Idle RAM avg (MB) | Processes |
|-------|------------------|-------------------|-----------|
| Cindra Dev (no LTO) | 489 | 1934 | 19 |
| **Cindra Release (official + ThinLTO)** | 600 | **1206** | 17-18 |
| Chrome stable | 391 | 1801 | 19 |

Reading:
- ThinLTO/official cuts RAM by ~37% versus our dev build and lands ~33%
  below Chrome - the -30% RAM target is met in this test.
- Startup got noisier (468-782 ms across runs) and is slower than Chrome.
  That is what PGO is for; Chrome ships with PGO, we do not yet.

Artifacts: `out/Release` - chrome.dll 353.7 MB, chrome_renderer.dll 250.3 MB,
chrome.exe 3.6 MB, launched and verified ("Nuova scheda - Cindra").

Next: PGO phase 1 (instrumented) and phase 2 (profile-use) per the M4 plan.

## PGO phase 1 and phase 2 (2026-12-20)

- `out/PgoGen` (official, ThinLTO, `chrome_pgo_phase = 1`, args in
  `src/args/pgogen.gn`) built successfully: 59890/59890, `chrome.exe` +
  `chrome_renderer.dll` + `chrome.dll` (748 MB instrumented).
- Workload collected with `scripts/collect-pgo.ps1` from `out/PgoGen/chrome.exe`
  on the 10-URL set for 180 s, clean shutdown: 11 `.profraw` files (1051.8 MB:
  browser template + `child_pool-0..3` from the sandboxed children).
- Merged with LLVM 24 `llvm-profdata` (fetched with
  `python tools/clang/scripts/update.py --package=coverage_tools`) to
  `out/pgo/profile.profdata` (485,434 KB).
- Phase 2 (`src/args/pgouse.gn`) adds `chrome_pgo_phase = 2` and
  `pgo_data_path = "//out/pgo/profile.profdata"`. Verified in the generated
  ninja file: `-fprofile-use=...profile.profdata`, ext-TSP block placement,
  call-graph profile sort enabled.
- First `out/PgoUse` attempt failed on the missing V8 builtins profile
  (`v8/tools/builtins-pgo/profiles/x64-rl.profile`): phase 2 automatically
  turns on `v8_enable_builtins_optimization`. Downloaded the version-matched
  V8 profiles with
  `python v8/tools/builtins-pgo/download_profiles.py download --depot-tools E:\Tools\depot_tools`
  instead of disabling the optimisation; the build was restarted and is in
  progress (log `chromium/build-m4-pgouse.log`).
- Benchmark caveat carried from M3: Chrome stable on this machine is
  159.0.8154.112, Cindra is Chromium 162; use Chrome for Testing 162 for the
  fair comparison and `scripts/startup-metrics.mjs` (Startup.* histograms)
  plus the updated private-memory harness.

## Phase 2 result (2026-12-20) - supersedes the 1206 MB figure above

`out/PgoUse` finished (59885/59885). Artifacts: `chrome.dll` 288.8 MB,
`chrome_renderer.dll` 205.9 MB (both ~18% smaller than Release LTO).
Compat smoke 12/12 on this build (evidence `docs/evidence/m4-pgo/`).

Re-measured with the corrected harness (10 real URLs, 45 s settle, 3 runs,
fresh profile per series; `docs/evidence/m4-pgo/README.md`):

| Build | Startup median (ms) | Private RAM median (MB) | Working set median (MB) |
|---|---|---|---|
| Cindra Release LTO (phase 0) | 405 | 1010 | 1828 |
| Cindra PgoUse (phase 2) | 404 | 991 | 1782 |
| Chrome stable 159 | 409 | 990 | 1795 |

Warm `Startup.BrowserWindow.FirstPaint`: Release 296 ms, PgoUse 278 ms
(single samples, `startup-histograms-*.json`).

Correction: the earlier 10 real-tab Release figure of 1206 MB (-37% vs dev,
-33% vs Chrome) did not reproduce on the real-URL workload - the old run
appears to have captured a lighter page state. With the same real pages,
Cindra PgoUse is equal to Chrome stable on RAM (within 1%) and startup, and
the -30% RAM target is NOT met at 10 tabs with the current default set. The
next tuning batch (Memory Saver aggressiveness, background tab loading,
BFCache caps, process-per-site reuse, Memory Coordinator) and 20/50-tab tests
are what must move that number; smoothness is still unmeasured.

Update (batch 2, later on 2026-12-20): after tuning defaults and making the
default Aggressive Memory Saver discard inactive tabs after 5 minutes (plus
releasing empty/DSE renderers), the 20-tab test after 7 minutes idle measured
1125 MB private RAM / 2306 MB working set vs Chrome stable 2129 / 3660 MB
(-47% / -37%); at 45 s settle both are equal. Details and raw runs in
`docs/evidence/batch2/`.
