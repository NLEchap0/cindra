# M2 baseline (before stripping and tuning)

Measured on the M1 build (`chrome.exe` 162.0.8223.0, Cindra branding), 2026-12-19.

Command:

    powershell -File scripts/measure-baseline.ps1 -Runs 3 -Tabs 10

| Run | Startup (ms) | Idle RAM, 10 tabs (MB) | Processes |
|-----|--------------|------------------------|-----------|
| 1   | 543          | 1105                   | 22        |
| 2   | 474          | 1101                   | 20        |
| 3   | 467          | 1085                   | 19        |
| **avg** | **495**  | **1097**               | -         |

Notes:
- Tabs are `about:blank`: this measures browser + per-tab overhead without
  network or page content. A real page set arrives with the M3 harness.
- Idle RAM sums each process's working set, so shared pages are counted more
  than once. Use it for relative comparisons only (same method before/after).
- Startup is time from process launch to the main window handle.

## First M2 changes applied after this baseline

- `chrome/browser/background/extensions/background_mode_manager.cc`: the
  background-mode pref default is now `false` (was `true`).
- `chrome/browser/preloading/preloading_features.cc`: `kPrewarm` is now
  `FEATURE_DISABLED_BY_DEFAULT` (was enabled).

Re-measure with the same command after the build.

## After the first tuning batch (0006, 0007)

| Run | Startup (ms) | Idle RAM, 10 tabs (MB) | Processes |
|-----|--------------|------------------------|-----------|
| 1   | 921          | 1103                   | 21        |
| 2   | 511          | 1091                   | 20        |
| 3   | 726          | 1125                   | 21        |
| **avg** | **719**  | **1106**               | -         |

Honest reading: no measurable improvement; startup variance (467-921 ms across
runs) dominates the signal. The two changes are kept for their intent
(background mode off, no prewarm) and are exported as patches 0006 and 0007.
A meaningful M2/M3 comparison needs more runs and real pages, not about:blank.


## M2 exit measurement (after 0006-0009)

| Run | Startup (ms) | Idle RAM (MB) | Processes |
|-----|--------------|---------------|-----------|
| 1 | 473 | 1083 | 19 |
| 2 | 440 | 1154 | 23 |
| avg | 456 | 1118 | - |

UI audit at exit: 23/23 pass. Startup improved slightly (495 -> 456 ms avg, within noise); RAM unchanged within noise. Extension/DevTools checklist sections requiring manual Web Store interaction are left for a human run.
