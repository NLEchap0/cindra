# M4 Release build evidence

- Build: `chromium/src/out/Release/chrome.exe` (official, ThinLTO,
  `chrome_pgo_phase = 0`), Chromium 162.0.8223.0, Cindra patch series
  0001-0010.
- Repo commit at capture: `c67532d` (compat) and `48a4537` (startup
  histograms).
- Machine: Windows 11 x64, Ryzen 5 7430U, 31 GB RAM; Chrome stable on the
  machine is 159.0.8154.112 (version skew noted in the M3/M4 notes).

## Automated compatibility smoke (scripts/compat-smoke.mjs)

Command:

    node scripts/compat-smoke.mjs --exe chromium/src/out/Release/chrome.exe \
      --report docs/evidence/m4-release/compat-smoke.json

Result: 12 pass, 0 fail (raw report: `compat-smoke.json`).

| Checklist ID | Item | Result |
|---|---|---|
| EXT-8 | Load unpacked extension (MV3 service worker starts) | PASS |
| MV3-1 | Minimal MV3 extension runs | PASS |
| MV3-2 | Static declarativeNetRequest ruleset enabled | PASS |
| ALM | `chrome.alarms` registered in service worker | PASS |
| CS | Content script injects on matching page | PASS |
| MSG | Content script <-> service worker message round-trip | PASS |
| DNR-1 | Static DNR block rule blocks the request | PASS |
| DNR-2 | Dynamic DNR redirect rule works | PASS |
| POP | Extension popup renders and talks to SW/storage | PASS |
| STO | `chrome.storage.local` persists across full restart | PASS |
| DT-12 | Remote debugging JSON endpoint served | PASS |
| DT-13 | Target list includes page and extension worker | PASS |

Not covered by this smoke: Web Store install/update, representative
third-party extensions, `chrome.identity`, `chrome.storage.sync`, native
messaging, DevTools UI interactions, profile migration. Those remain open in
the milestone checklist and require the manual / Web Store pass.

## Startup histograms (scripts/startup-metrics.mjs)

Fresh profile, `https://example.com`, 5 s settle:
`startup-histograms-release.json` (browser Chrome/162.0.8223.0):

- Startup.BrowserWindowDisplay: 710 ms
- Startup.BrowserWindow.FirstPaint: 879 ms
- Startup.LoadTime.ApplicationStartToChromeMain: 131 ms
- Startup.GPU.LoadTime.ApplicationStartToGpuInitialized: 252 ms
- Startup.BrowserMessageLoopFirstIdle: 747 ms

These were captured while `out/PgoUse` was compiling, so they are indicative
only; re-measure on an idle machine for comparisons.
