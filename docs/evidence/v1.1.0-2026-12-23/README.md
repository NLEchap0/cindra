# Cindra 1.1.0 evidence (2026-12-23)

**Version:** Cindra 1.1.0 · **Base:** Chromium 162.0.8223.0 · **Tag:** `v1.1.0+chromium.162.0.8223.0`
**Platforms:** Windows 10/11 x64 (unsigned + self-signed test installer) and Linux x64 (`.deb` + portable `.tar.gz`).
**Branch:** `main` (merged from `develop` for the 1.1.0 release).

> **Signing exception:** no publicly trusted Authenticode certificate was
> available; per maintainer decision the release was cut without waiting for
> it. Windows installers are unsigned or signed with the local self-signed test
> certificate. SmartScreen shows "Unknown publisher" on machines that do not
> trust that certificate. Linux packages are checksummed, not GPG-signed.

## Artifacts and hashes

| Artifact | Size (bytes) | SHA-256 |
|---|---:|---|
| `CindraSetup-1.1.0-x64-unsigned.exe` | 183,706,624 | `dc6980f3c0e54748e64f0627cc5bff622025ad39a3c527dcc7d9d8a77dfb8406` |
| `CindraSetup-1.1.0-x64-selfsigned.exe` | 183,784,504 | `22019301c9ab6e87da36b108563c0a48e0fdb27dbbfa1b3ce226e0dc66cc05d2` |
| `cindra_1.1.0+chromium.162.0.8223.0_amd64.deb` | 157,236,670 | `3523c5eefe782aa8b45f9fb1085d16d30d807fa39d08f879e7e0e88521b88a09` |
| `cindra-1.1.0-linux-x64.tar.gz` | 213,410,637 | `609c8da33c01971606502aedd7e7fce448e149835b5526b4f471ff190ecce5f1` |
| `cindra-1.1.0-linux-x64.sha256` | 207 | checksums for both Linux packages |
| `cindra-1.1.0-sbom.cdx.json` (+ `.sha256`) | 18,050 | `9b1eb039f19b20a50273f6ebea685ecd0dfb61aca30e9815ecaa45900da9114c` |
| `cindra-1.1.0-licenses.zip` | 7,956 | `47c539435036ba249d2c731a75e71738d23d56780ca9924e061b8353d358adc5` |
| `release-metadata.json` | 2,909 | `981931df104674a44a825d275c062bbc7ba28ce71afee9629311f70bb51b47cb` |

Self-signed test certificate (same cert as 0.1.0/1.0.0 test flow):
`CN=Cindra Self-Signed Test Root` (SHA-256 `C1035187BD69AFAF00638416C49FAC25E4D9EB3E387D9426F7F3555FF6230388`),
leaf `CN=Cindra Self-Signed Test` (SHA-1 `2D03B330C772C6326CBDED8F99E6BCFDB3FFD295`,
SHA-256 `A24CE86DFEDABB60F3AE68484C3638896B00C31329A84C597D4AFDB43B408E9B`),
valid until 2027-12-22. On this machine the signature status is `UnknownError`
until the public root is imported into CurrentUser\Root.

## Automated verification

| Check | Result | Evidence |
|---|---|---|
| `script-checks.ps1` (syntax, patch verify, metadata, SBOM, release gates) | **56 / 56** | console |
| `updater-tests.ps1` (offline feed/signature/rollback/continuity guard) | **52 / 52** | console |
| `verify-installer.ps1 -Config PgoUse` | **4 / 4**, signature `NotSigned` | `installer-report.json` / `.txt` |
| Windows UI smoke IT | **17 / 17** | `ui-smoke-it.json` |
| Windows UI smoke EN | **17 / 17** | `ui-smoke-en.json` |
| Windows accessibility audit IT | **43 / 43** | `accessibility-audit.json` |
| Windows ad-block smoke | **10 / 10** | `adblock-smoke.json` |
| Windows session preservation smoke | **9 / 9** | `session-smoke.json` |
| Windows compatibility smoke (MV3/DNR/SW/storage/DevTools) | **12 / 12** | `compat-smoke.json` |
| Windows privacy audit (NetLog) | 6 expected hosts, **0 unexpected** | `privacy-audit.json` |
| Windows smoothness smoke (32 tabs) | cold median 49.0 ms, warm 50.0 ms, scroll p95 16.8 ms, 0 frames >25 ms | `smoothness.json` |
| Linux package structure/checksums/launchers | **40 / 40** | `linux/linux-package-checks.txt` |
| Linux UI smoke IT / EN | **17 / 17** each | `linux/ui-smoke-it.json`, `linux/ui-smoke-en.json` |
| Linux accessibility / ad-block / session / compatibility | **43 / 43**, **10 / 10**, **9 / 9**, **12 / 12** | `linux/*.json` |
| Linux privacy audit | 5 expected hosts, **0 unexpected** (13 URLs) | `linux/privacy-audit.json` |
| Linux `dpkg -i` 1.0.0 → 1.1.0 upgrade | exit 0, config sentinel preserved, sandbox `4755 root:root` | `environment.txt` |
| Native Windows backup save/open file picker | handler reached; picker could not be driven through CDP headless automation | manual QA item |

Windows reports are in this directory; Linux reports and package checks are in
`linux/`. Both sets were generated on 2026-12-23 after the 1.1.0 version bump,
with `chrome://version` reporting `Cindra 1.1.0 (Chromium 162.0.8223.0)`.

## What changed since 1.0.0

- **Guided Cindra onboarding wizard** replaces Chromium's sign-in FRE: welcome,
  default browser, import (browser or Cindra backup), optional ad blocker,
  search engine and quick links, in IT/EN, accessible (single h1, AX names,
  focus order/rings, 320 px reflow, 200% text, reduced motion/high contrast).
- **Default browser** checkbox applies through the Windows flow immediately
  (`DefaultBrowserWorker::StartSetAsDefault`); if already default, the wizard
  says so. `chrome://intro` redirects to the Cindra new tab page instead of
  Chromium's sign-in page; default-browser page uses the Cindra logo/copy.
- **Cindra backups** `.cindra.json` version 1 export/import in Nuova scheda and
  Settings → Profile and backup: bookmarks, history, search engines and curated
  preferences (ad blocker, quick links, homepage, startup pages, bookmark bar).
  Passwords, cookies and site data are excluded. Import merges into the profile.
- **Quick links**: default **WebDev Innovations** (`https://www.webdevinnovations.ch/`)
  and **Cindra** (`https://cindra.webdevinnovations.ch/`); add, edit, reorder,
  remove, validation and local persistence; included in backups.
- **Branding and Italian UI**: translation IDs re-keyed for 527 Cindra-changed
  messages across 81 `.xtb` locales, Italian translations applied; Cindra SVG
  product logos; “Riquadri di Cindra”, “Cindra ti avvisa…”, “Logo di Cindra”;
  Settings → Profile and backup; AI/sync/Google rows and the AI Settings entry
  removed/hidden; Google Help links on Search, Performance, About and Privacy
  replaced with `https://cindra.webdevinnovations.ch/`; Settings help link label
  corrected to Cindra.
- **Privacy defaults**: address-bar search suggestions off, Google alternate
  error pages off and password-leak detection off by default; no accounts, sync,
  telemetry, AI, Translate/Compose, prewarming or background mode.
- **Release engineering**: `version.json`/`version_ui.h`/About page at 1.1.0;
  patch `0025-cindra-ux-wizard-backup` added (25 patches, 216 file diffs);
  Linux backup filename guard compiles on POSIX; updated smoke/accessibility
  audits and Linux package checks 40/40; Linux `.deb` upgrade 1.0.0 → 1.1.0.

## Known limitations accepted for this release

- No publicly trusted Authenticode certificate; unsigned and self-signed test
  installers only. SmartScreen and trusted update feed activation are postponed
  until SignPath Foundation review/onboarding completes.
- Manual gates not fully executed: Web Store representative extensions, manual
  DevTools inspection, NVDA/Narrator/Orca, High Contrast/200% manual pass,
  Widevine licensed playback, full PM-1..PM-9 importer pass on a disposable
  Chrome profile, clean-VM signed two-version update cycle, and a manual
  click-through of the native Windows save/open picker for Cindra backup.
- PGO profile not refreshed after the final patch set; Linux preview uses no
  PGO/ThinLTO.
- Chromium base remains 162.0.8223.0 (no upstream rebase completed yet).
- Linux preview: Chrome importer and working-set trim are Windows-only;
  updates manual/package-manager; desktop VM/Wayland/GPU/Widevine checks pending.
- In-browser "Check for updates" UI is not wired yet; the PowerShell updater
  (`cindra-updater.ps1 -Check/-Install` + scheduled task via
  `install-updater.ps1`) implements automatic/manual checks and requires a
  trusted signed feed to activate.
