# M4 PGO (phase 2) build evidence - 2026-12-20

Build: `chromium/src/out/PgoUse/chrome.exe` (official, ThinLTO,
`chrome_pgo_phase = 2`, profile `out/pgo/profile.profdata` merged from an
instrumented `out/PgoGen` workload). Chromium 162.0.8223.0, Cindra patches
0001-0010. Machine: Ryzen 5 7430U, 31 GB RAM, Windows 11; warm system, no
compiler running during the final captures.

Artifacts:
- `chrome.dll` 288.8 MB (Release LTO: 353.7 MB; -18%)
- `chrome_renderer.dll` 205.9 MB (Release LTO: 250.3 MB; -18%)
- `chrome.exe` 3.8 MB

Automated checks:
- `scripts/compat-smoke.mjs`: **12 pass / 0 fail** (`compat-smoke.json`).
- `scripts/tests/script-checks.ps1`: 21 pass / 0 fail (repo suite).

## Benchmark v2 (10 real URLs, 45 s settle, 3 runs, fresh profile per series)

Command:
`scripts/measure-baseline.ps1 -Runs 3 -Tabs 10 -SettleSeconds 45 -FreshProfile`
with the ten URLs used in the M3/M4 work (Wikipedia, GitHub, RSI, MDN,
Google, YouTube, Stack Overflow, Netflix, Gmail, WebDevInnovations).
PrivateMB = sum of PROCESS_MEMORY_COUNTERS_EX.PrivateUsage (no shared-page
double count); WorkingSetMB = working-set sum for continuity with older notes.

| Build | Startup median (ms) | Startup avg (ms) | Private RAM median (MB) | Working set median (MB) |
|---|---|---|---|---|
| Cindra Release LTO (phase 0) | 405 | 424 | 1010 | 1828 |
| **Cindra PgoUse (phase 2)** | **404** | **393** | **991** | **1782** |
| Chrome stable 159.0.8154.112 | 409 | 490 | 990 | 1795 |

Raw: `benchmark-release-10tabs.csv`, `benchmark-pgouse-10tabs.csv`,
`benchmark-chrome-10tabs.csv`.

Reading:
- PGO vs Release LTO: DLLs are 18% smaller; private RAM -2%, working set
  -2.5%; startup medians equal within noise, average 393 vs 424 ms. The warm
  `Startup.BrowserWindow.FirstPaint` histogram improved from 296 ms (Release)
  to 278 ms (PgoUse) and Display from 267 to 249 ms (single samples; see
  `startup-histograms-*.json`).
- Against Chrome stable (three versions older than our Chromium 162 base),
  RAM is equal (~991 vs 990 MB private; 1782 vs 1795 MB working set) and
  startup is comparable (median 404 vs 409 ms; average lower due to Chrome's
  cold first run). No -30% RAM win is present with 10 tabs and 45 s settle.
- The earlier M4 note's 1206 MB Release figure did not reproduce with the
  real-URL workload (it is superseded by the numbers above). 20/50-tab tests,
  longer settle for Memory Saver and smoothness (frame drops) are still open;
  that is where the tuning batch has to prove itself.
