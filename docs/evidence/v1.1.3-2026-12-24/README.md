# Cindra 1.1.3 evidence (2026-12-24)

**Version:** Cindra 1.1.3 — **Base:** Chromium 162.0.8223.0 — **Tag:** `v1.1.3+chromium.162.0.8223.0`
**Platforms:** Windows 10/11 x64 (unsigned + self-signed test installer) and Linux x64 (`.deb` + portable `.tar.gz`).
**Branch:** `main`.

> **Signing exception:** no publicly trusted Authenticode certificate was
> available; per the 1.1.0 maintainer decision the release was cut without
> waiting for it. Windows installers are unsigned or signed with the local
> self-signed test certificate. SmartScreen shows "Unknown publisher" on
> machines that do not trust that certificate. Linux packages are checksummed,
> not GPG-signed.

## Artifacts and hashes

| Artifact | Size (bytes) | SHA-256 |
|---|---:|---|
| `CindraSetup-1.1.3-x64-unsigned.exe` | 183,736,832 | `a940d5199ecb660d89b73b9908f30841ca9f72f0e0dd63e7c2f7b906740aa1c4` |
| `CindraSetup-1.1.3-x64-selfsigned.exe` | 183,779,896 | `984e8d487fdf20dc5c413bedd6f224d8c15ff6443f879cd665f8f4538f9fcfc7` |
| `cindra_1.1.3+chromium.162.0.8223.0_amd64.deb` | 157,380,428 | `7d6bbc12572736353480ae17e5a7dc27f584b4a12b59cd9e8df51fc5511859ce` |
| `cindra-1.1.3-linux-x64.tar.gz` | 213,433,950 | `77409e2f7575939e0ecb063ecdf39fbd7f12f36a2d28b6c94318f44c961a14ad` |
| `cindra-1.1.3-linux-x64.sha256` | 207 | `388a354a5c5671f0c636547cca10dbf60fe759b4ee67af0ba084759d644ad476` |
| `cindra-1.1.3-sbom.cdx.json` (+ `.sha256`) | 18,050 | `b4a1083acb7cdf77df2c8cea9fe471b2bb33024daabc65c95e49f2f064fa5140` |
| `cindra-1.1.3-licenses.zip` | 7,956 | `0e085b03a8c5be3694e5f196f662c75730ce488d62d562622fa19c3efb219fa1` |
| `release-metadata.json` | 2,909 | `2d779f3408a64d9669b38000a1da9db9c447f9f805a102eb3675262b9669bdc4` |

Self-signed test certificate (same cert as 0.1.0/1.0.0/1.1.0/1.1.1/1.1.2 test flow):
`CN=Cindra Self-Signed Test Root` (SHA-256 `C1035187BD69AFAF00638416C49FAC25E4D9EB3E387D9426F7F3555FF6230388`),
leaf `CN=Cindra Self-Signed Test` (SHA-1 `2D03B330C772C6326CBDED8F99E6BCFDB3FFD295`,
SHA-256 `A24CE86DFEDABB60F3AE68484C3638896B00C31329A84C597D4AFDB43B408E9B`),
valid until 2027-12-22. On this machine the signature status is `UnknownError`
until the public root is imported into CurrentUser\Root.

## Automated verification

| Check | Result | Evidence |
|---|---:|---|
| `script-checks.ps1` (syntax, patch verify, metadata, SBOM, release gates) | **56 / 56** | console |
| `updater-tests.ps1` (offline feed/signature/rollback/continuity guard) | **52 / 52** | console |
| `release-gates-tests.ps1` | **6 / 6** | console |
| `verify-installer.ps1 -Config PgoUse` (unsigned) | **4 / 4**, signature `NotSigned` | `installer-report.json` / `.txt` |
| `verify-installer.ps1` (self-signed test) | **4 / 4**, signature `UnknownError` | `dist/selfsigned/1.1.3/installer-report-selfsigned.json` |
| Windows UI smoke IT | **17 / 17** | `ui-smoke-it.json` |
| Windows UI smoke EN | **17 / 17** | `ui-smoke-en.json` |
| Windows accessibility audit IT | **43 / 43** | `accessibility-audit.json` |
| Windows ad-block / session / compatibility smoke | **10 / 10**, **9 / 9**, **12 / 12** | `adblock-smoke.json`, `session-smoke.json`, `compat-smoke.json` |
| Windows privacy audit (NetLog) | 7 expected hosts, **0 unexpected** (25 URLs) | `privacy-audit.json` |
| Windows smoothness smoke (32 tabs) | cold median 49.8 ms, warm 50.0 ms, scroll p95 16.8 ms, 0 frames >25 ms | `smoothness.json` |
| Windows `ui-audit.ps1 -CheckLavaUi` | **58 / 58** | console |
| Windows Chrome cookie import with Chrome running (IT + EN) | locked-file warning shown, dialog stays open, **0** history entries imported, no UAC/importer work | `chrome-locked-cookies-it.txt`, `chrome-locked-cookies-en.txt` |
| Windows Chrome cookie import unlocked synthetic profile (IT) | 3 cookies imported (plain persistent + `v10` persistent + session); 1 invalid cookie skipped with warning | `chrome-unlocked-cookies-it.txt` |
| Windows Chrome cookie import all-skipped warning (EN) | no cookies imported; warning shown; profile remains open | `chrome-unlocked-cookies-en.txt` |
| Linux package structure/checksums/launchers | **40 / 40** | `linux/linux-package-checks.txt` |
| Linux UI smoke IT / EN | **17 / 17** each | `linux/ui-smoke-it.json`, `linux/ui-smoke-en.json` |
| Linux accessibility / ad-block / session / compatibility | **43 / 43**, **10 / 10**, **9 / 9**, **12 / 12** | `linux/*.json` |
| Linux privacy audit | 5 expected hosts, **0 unexpected** (11 URLs) | `linux/privacy-audit.json` |
| Linux Chrome import smoke | synthetic Chrome profile: plaintext + `v10` cookies imported | `linux/chrome-import-smoke.txt` |
| Linux `dpkg -i` upgrade 1.1.2 → 1.1.3 | exit 0, config sentinel preserved, sandbox `4755 root:root` | `linux/environment.txt` |
| Patch series | 25 patches, 220 file diffs, clean cumulative apply from upstream `03d90ed006` | `verify-patches.ps1` |

Windows reports are in this directory; Linux reports and package checks are in
`linux/`. Both sets were generated on 2026-12-24 after the 1.1.3 version bump,
with `chrome://version` reporting `Cindra 1.1.3 (Chromium 162.0.8223.0)`.

## What changed since 1.1.2

- **Root cause fixed:** on Windows Chrome opens `Network/Cookies` with an
  exclusive lock while running. 1.1.2's temp copy failed, was treated as "zero
  cookies", and the import reported success without transferring any session.
  1.1.3 preflights the cookie database before UAC/importer work, aborts without
  importing data, and shows a clear IT/EN locked-file message asking to close
  Chrome completely and retry. Non-cookie items remain importable while Chrome
  is running.
- **Visible cookie warnings:** read failures and skipped cookies (invalid/undecryptable,
  canceled Windows UAC for `v20`, Linux `v11` desktop-keyring entries) are now
  reported in the import dialog, including partial-import counts, instead of
  only being logged. The bilingual Chrome import note now tells Windows users
  to close Chrome before importing cookies and sign-in sessions.
- **Retained from 1.1.2:** Chrome cookie/session import (plain/v10/v20,
  `CookieManager`, persistent + session cookies, attributes, partitions),
  password-encrypted `.cindra.json` v2 backups including cookies (AES-256-GCM +
  scrypt, legacy v1 import), Linux Chrome importer and Lava UI/onboarding
  features. Backup export/import code was unchanged in this release; its
  round-trip evidence is in `docs/evidence/v1.1.2-2026-12-24/`.

## Known limitations accepted for this release

- No publicly trusted Authenticode certificate; unsigned and self-signed test
  installers only. SmartScreen and trusted update feed activation are postponed
  until SignPath Foundation review/onboarding completes.
- **Windows Chrome cookies require Chrome to be fully closed** because Chrome
  holds an exclusive lock on its cookie database. With Chrome running and
  cookies selected, the import stops before UAC/importer work and shows the
  locked-file message; close Chrome (including background/tray processes) and
  retry. Chrome's cookie data cannot be read safely while it is running.
- Interactive Windows UAC consent for the elevated `v20` helper could not be
  auto-approved in this automation session; live approval remains a manual
  desktop item. Denying UAC leaves encrypted entries in Chrome and reports a
  skipped-cookie warning.
- Linux Chrome keyring (`v11`) passwords/cookies are skipped with a warning;
  Snap/Flatpak Chrome profile paths are not scanned yet.
- Backup password loss is unrecoverable; browser passwords, tabs and
  localStorage/IndexedDB/sessionStorage are not included in backups.
- Manual gates not fully executed: full PM-1..PM-9 on disposable profiles,
  manual click-through of native Windows save/open picker, Web Store
  representative extensions, manual DevTools inspection, NVDA/Narrator/Orca,
  High Contrast/200% manual pass, Widevine licensed playback, clean-VM signed
  two-version update cycle.
- PGO profile not refreshed after the final patch set; Linux preview uses no
  PGO/ThinLTO; Chromium base remains 162.0.8223.0.
- Linux preview: working-set trim is Windows-only; updates
  manual/package-manager; desktop VM/Wayland/GPU/Widevine checks pending;
  in-browser "Check for updates" UI is not wired yet.
