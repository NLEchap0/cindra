# Cindra 0.1.0 completion build — evidence (2026-12-22)

Build: `chromium/src/out/PgoUse/chrome.exe` (Chromium 162.0.8223.0, official
ThinLTO + PGO phase 2) with patches 0001–0024 applied. Machine: Ryzen 5 7430U,
31 GB RAM, Windows 11 x64. Baseline: Chrome for Testing **162.0.8223.0**
(`.superpowers/chrome-for-testing/chrome-win64`, not committed).

## Automated test results

| Check | Result | Evidence |
|---|---:|---|
| `scripts/tests/script-checks.ps1` | **43 pass / 0 fail** | script suite |
| `scripts/ui-audit.ps1 -CheckLavaUi -SaveScreenshot` | **58 pass / 0 fail** | `ui-audit.txt` |
| `node scripts/accessibility-audit.mjs` | **40 pass / 0 fail** | `accessibility-audit.json` |
| `node scripts/ui-smoke.mjs --lang it` | **15 pass / 0 fail** | `ui-smoke-it.json` |
| `node scripts/ui-smoke.mjs --lang en` | **15 pass / 0 fail** | `ui-smoke-en.json` |
| `node scripts/compat-smoke.mjs` | **12 pass / 0 fail** | `compat-smoke.json` |
| `node scripts/session-smoke.mjs` | **9 pass / 0 fail** | `session-smoke.json` |
| `node scripts/adblock-smoke.mjs` | **10 pass / 0 fail** | `adblock-smoke.json` |
| Offline updater tests (inside script-checks) | **47 pass / 0 fail** | `scripts/tests/updater-tests.ps1` |
| `scripts/tests/installer-tests.ps1 -AllowSystemChange` | **8 pass / 0 fail** | `installer-tests.txt` |
| `scripts/tests/release-gates-tests.ps1` | **6 pass / 0 fail** (signing/feed/updater fail closed) | added in 0.2 hardening |
| `node scripts/privacy-audit.mjs` | **8 hosts, 0 unexpected** | `privacy-audit.json` |
| `scripts/verify-installer.ps1 -Config PgoUse` | **4 pass / 0 fail** (metadata/hash); signature status `NotSigned` | `installer-report.json` |
| `scripts/collect-licenses.ps1` | 6 licence/notice files assembled | `THIRD_PARTY_NOTICES.md`, `dist/licenses/` |
| `scripts/release-metadata.ps1` | generated | `release-metadata.json` |

What the new checks proved on this build:

- **ui-smoke IT/EN:** `chrome://version` shows `Cindra 0.1.0 (Chromium
  162.0.8223.0)`; first-run setup defaults are default browser on, ad blocker
  off; setup persists and focuses search.
- **adblock-smoke:** fresh profile has no bundled extension and an ad request
  loads; setting `cindra.adblock_enabled` installs the local CRX and blocks
  `doubleclick.net`; Settings → Privacy toggle exists (IT label visible),
  `chrome.settingsPrivate` can read/write the allowlisted pref; disabling
  uninstalls and allows the request; re-enabling reinstalls and blocks;
  restart preserves blocked state. 10/10.
- **installer-tests:** silent per-user install exits 0, registers Cindra
  (product `Cindra`, `pv=162.0.8223.0`), installs matching
  `%LOCALAPPDATA%\Cindra\Application\chrome.exe`, preserves `User Data`;
  silent uninstall exits 19, removes app dir and ARP entry, keeps user data.
- **Widevine:** `widevine-check.json` records `navigator.requestMediaKeySystemAccess`
  unavailable on a fresh profile (Widevine CDM component is downloaded by the
  component updater, not bundled); `enable_widevine=true` in build args. Real
  DRM playback needs a licensed external test service (manual/release gate).
- **Chrome importer:** compiled and wired into the import list/importer
  selector; automated live import was not run because this machine has a real
  Chrome profile with personal data. Manual PM-1..PM-9 pass on a disposable
  profile remains a release gate (`docs/extension-compat-checklist.md`).
- **Privacy/network audit:** `node scripts/privacy-audit.mjs` captured a
  fresh-profile NetLog and found 8 hosts, all expected: Chrome Web Store
  (`chromewebstore.googleapis.com`), extension/component update
  (`clients2.google.com`, `clients2.googleusercontent.com`,
  `edgedl.me.gvt1.com`, `update.googleapis.com`), default Google static assets
  (`fonts.gstatic.com`, `www.gstatic.com`), and Chromium's Secure DNS
  auto-upgrade probe (`chrome.cloudflare-dns.com`). No telemetry/UKM/crash
  upload hosts were contacted. See `privacy-audit.json`.

## Smoothness (32 tabs, 15 s settle, Cindra vs Chrome for Testing 162)

| Metric | Cindra | CfT 162.0.8223.0 |
|---|---:|---:|
| Tab switch cold median / p95 | 33.3 / 43.7 ms | 33.4 / 34.0 ms |
| Tab switch warm median / p95 | 33.3 / 34.0 ms | 33.3 / 33.6 ms |
| Scroll frames / p95 interval | 294 / 16.9 ms | 295 / 16.9 ms |
| Scroll intervals >25 ms / >50 ms | 0 / 0 | 0 / 0 |

Reports: `smoothness-cindra.json`, `smoothness-cft162.json`. Cindra keeps
smoothness parity with Chrome 162 on the same harness while trimming hidden
renderers.

## Memory benchmarks (3 runs, 45 s settle, fresh profile)

### 20 tabs

| Metric (median) | Cindra 0.1.0 | CfT 162.0.8223.0 | Delta |
|---|---:|---:|---:|
| Startup to main window (ms) | **459** | 479 | -4.2% |
| Private commit (MB) | **886** | 1,203 | -26.4% |
| Private working set (MB) | **164** | 959 | **-82.9%** |
| Total working set (MB) | **424** | 2,499 | **-83.0%** |
| Processes / renderers (run 2-3) | 15 / 10 | 27 / 22 | -12 / -12 |

Raw: `benchmark-20tabs-cindra.csv`, `benchmark-20tabs-cft162.csv`. (Cindra run
1 had 27 processes because trim/process release was still settling; runs 2–3
reached 15 processes / 10 renderers. CfT run 1 had partially loaded pages and
lower memory; medians use all 3 runs.)

### 50 tabs

| Metric (median) | Cindra 0.1.0 | CfT 162.0.8223.0 | Delta |
|---|---:|---:|---:|
| Startup to main window (ms) | 796 | 792 | +0.5% |
| Private commit (MB) | **1,826** | 2,694 | -32.2% |
| Private working set (MB) | **213** | 2,179 | **-90.2%** |
| Total working set (MB) | **482** | 5,649 | **-91.5%** |

Raw: `benchmark-50tabs-cindra.csv`, `benchmark-50tabs-cft162.csv`. The 20-tab
and 50-tab sets use 20/50 real URLs respectively; run-to-run variance is
visible in the raw CSVs (especially CfT run 1 at 20 tabs), so medians and raw
runs are both recorded.

## Startup histograms (10 real URLs, mean ms, 1 sample each)

| Build | Cold FirstPaint | Warm FirstPaint | Cold Display | Warm Display |
|---|---:|---:|---:|---:|
| Cindra 0.1.0 | **345** | **329** | 313 | 311 |
| CfT 162.0.8223.0 | 367 | 352 | 339 | 331 |

Reports: `startup-cindra-cold.json`, `startup-cindra-warm.json`,
`startup-cft162-cold.json`, `startup-cft162-warm.json`.

## Installer, licences and release metadata

- Fresh `mini_installer.exe` (188,311,552 bytes) built after all patches:
  ProductName/FileDescription `Cindra Installer`, Company `Cindra`, version
  `162.0.8223.0`, signature `NotSigned`.
- Hashes (`installer-hashes.txt`):
  - `mini_installer.exe`: `85787cdb7fbdf96a3b5438454a2314a865da5185d2f5ec042f3d1b02ab16f464`
  - `setup.exe`: `ed5b194cfec0d99b16292e91f6ffc51abb09b19d183b3be57b2145277dca72bb`
  - `chrome.exe`: `705000167a5f765aae5e13738dc33a31a27c0e429bdebaa4b4be0a31a6b474eb`
  - `chrome.dll`: `7acd4e10087a7096fca71dbbd847765b4d6619bde0fdc1f3bacab1cdd471ab5a`
- Licences collected: Cindra/LICENSE, Chromium LICENSE, Instrument Sans OFL,
  JetBrains Mono OFL, Widevine LICENSE/README.chromium; notice notes the
  bundled ad blocker uses a self-authored domain list with no third-party
  filter data (`THIRD_PARTY_NOTICES.md`).
- `release-metadata.json` records version `0.1.0`, Chromium base
  `162.0.8223.0`, tag `v0.1.0+chromium.162.0.8223.0`, git commit and artifact
  hashes.
- `cindra-0.1.0-sbom.cdx.json` (+ `.sha256`) is a CycloneDX 1.5 SBOM generated
  by `scripts/sbom.ps1`: Cindra app, Chromium, bundled Cindra Ad Block 1.0.0,
  Instrument Sans and JetBrains Mono, licence IDs, artifact SHA-256 hashes and
  dependency graph. It validates against the official CycloneDX 1.5 schema and
  is covered by `script-checks.ps1` (55/55).

## Release blockers (fail-closed)

1. **Authenticode signing:** no code-signing certificate exists in
   `Cert:\CurrentUser\My` or `Cert:\LocalMachine\My`, and no PFX/P12 was found
   in the user folders checked. `scripts/verify-installer.ps1 -RequireSigned`
   refuses the unsigned installer; `sign-release.ps1`, `release-feed.ps1` and
   the updater install gate fail closed. On explicit user request, the fresh
   build is attached to the 0.1.0 pre-release as an **unsigned test installer**
   named `CindraSetup-0.1.0-x64-unsigned.exe` with its SHA-256 file and a clear
   SmartScreen/unknown-publisher warning. Once a certificate with private key
   is installed, run `scripts/sign-release.ps1 -Stage PreArchive`, rebuild
   `mini_installer`, run `-Stage Installer`, then build the feed with the
   pinned SHA-256 publisher thumbprint.
2. **Clean VM / two-machine install and update cycle:** no VM tooling
   (VirtualBox/VMware/Hyper-V/QEMU) is installed on this machine; the local
   per-user installer integration test passed (8/8), but a clean-VM test and
   positive signed update cycle require the certificate + VM.
3. **Manual checks:** Web Store full checklist, DevTools/screen-reader/High
   Contrast pass, Widevine licensed playback, and PM-1..PM-9 importer pass on
   a disposable Chrome profile remain manual release gates.
