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
