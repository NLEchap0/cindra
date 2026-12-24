# Cindra 1.1.2 evidence (2026-12-24)

**Version:** Cindra 1.1.2 · **Base:** Chromium 162.0.8223.0 · **Tag:** `v1.1.2+chromium.162.0.8223.0`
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
| `CindraSetup-1.1.2-x64-unsigned.exe` | 183,778,304 | `33ab3218ef0c607d3ec21f50ba4ba4104ecf2754009116e2881622a38826e966` |
| `CindraSetup-1.1.2-x64-selfsigned.exe` | 183,779,896 | `6c526c9c0fea7d843daf1d7db53cf227759e1f2688f482063cecf1e0cb6e16cb` |
| `cindra_1.1.2+chromium.162.0.8223.0_amd64.deb` | 157,393,440 | `5a4aab86146c024048f136ff4a31780ae4a5b96e2f76e984a5aad7cc49b47a2b` |
| `cindra-1.1.2-linux-x64.tar.gz` | 213,433,183 | `f33044e48c1c75fb58e1a256b6d04f900d3439e72fe010d4f358b694b939aac1` |
| `cindra-1.1.2-linux-x64.sha256` | 207 | `d263e21731da0706365da72f9f5b659fb4e8fe1d3d5257c476cb31c3837bb65c` |
| `cindra-1.1.2-sbom.cdx.json` (+ `.sha256`) | 18,050 | `874983ea09956ba27f93dbf6b566b7085fac65b2c8de7105ac0086d575eff8b6` |
| `cindra-1.1.2-licenses.zip` | 7,956 | `3043865f5099be63ea91375e87223bdb56340a9dac6eba90c19d5b82b9566f86` |
| `release-metadata.json` | 2,909 | `94c5b932af04b938705bdab66644d744ac411671ed92521303bad6fc51114247` |

Self-signed test certificate (same cert as 0.1.0/1.0.0/1.1.0/1.1.1 test flow):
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
| `release-gates-tests.ps1` | **6 / 6** | console |
| `verify-installer.ps1 -Config PgoUse` (unsigned) | **4 / 4**, signature `NotSigned` | `installer-report.json` / `.txt` |
| `verify-installer.ps1` (self-signed test) | **4 / 4**, signature `UnknownError` | `dist/selfsigned/1.1.2/installer-report-selfsigned.json` |
| Windows UI smoke IT | **17 / 17** | `ui-smoke-it.json` |
| Windows UI smoke EN | **17 / 17** | `ui-smoke-en.json` |
| Windows accessibility audit IT | **43 / 43** | `accessibility-audit.json` |
| Windows ad-block / session / compatibility smoke | **10 / 10**, **9 / 9**, **12 / 12** | `adblock-smoke.json`, `session-smoke.json`, `compat-smoke.json` |
| Windows privacy audit (NetLog) | 7 expected hosts, **0 unexpected** (25 URLs) | `privacy-audit.json` |
| Windows smoothness smoke (32 tabs) | cold median 33.3 ms, warm 33.3 ms, scroll p95 16.8 ms, 0 frames >25 ms | `smoothness.json` |
| Windows `ui-audit.ps1 -CheckLavaUi` | **58 / 58** | console |
| Windows encrypted backup + cookies round trip | format v2 AES-256-GCM/scrypt, no plaintext secret, wrong password refused, 2 cookies restored (persistent + session) | `backup-crypto-cookies-roundtrip.txt` |
| Linux package structure/checksums/launchers | **40 / 40** | `linux/linux-package-checks.txt` |
| Linux UI smoke IT / EN | **17 / 17** each | `linux/ui-smoke-it.json`, `linux/ui-smoke-en.json` |
| Linux accessibility / ad-block / session / compatibility | **43 / 43**, **10 / 10**, **9 / 9**, **12 / 12** | `linux/*.json` |
| Linux privacy audit | 5 expected hosts, **0 unexpected** (13 URLs) | `linux/privacy-audit.json` |
| Linux Chrome import smoke | synthetic Chrome profile: plaintext + v10 cookies imported; checkbox visible/checked | `linux/chrome-import-smoke.txt` |
| Linux `dpkg -i` 1.1.1 → 1.1.2 upgrade | exit 0, config sentinel preserved, sandbox `4755 root:root` | `linux/environment.txt` |
| Patch series | 25 patches, 220 file diffs, clean cumulative apply from upstream `03d90ed006` | `verify-patches.ps1` |

Windows reports are in this directory; Linux reports and package checks are in
`linux/`. Both sets were generated on 2026-12-24 after the 1.1.2 version bump,
with `chrome://version` reporting `Cindra 1.1.2 (Chromium 162.0.8223.0)`.

## What changed since 1.1.1

- **Chrome cookies import:** copies `Network/Cookies` (+ sidecars) to a temp
  directory, decrypts `v10` (DPAPI on Windows, AES-128-CBC basic store on Linux)
  and `v20` (Windows app-bound helper) values, verifies SHA-256 host binding,
  and inserts cookies (including session cookies and attributes) through
  `CookieManager`. New default-on import checkbox and updated IT/EN note.
- **Linux Chrome importer:** Linux profile detection, `TYPE_CHROME` on Linux,
  cross-platform ChromeImporter for bookmarks/history/passwords/search
  engines/homepage; v10 passwords/cookies supported; v11 keyring entries
  skipped with a warning.
- **Encrypted backup v2:** whole backup encrypted with password using
  AES-256-GCM + scrypt, random salt/nonce, authenticated header; cookies
  included; password dialogs in Settings and onboarding wizard; legacy v1
  backups still accepted; wrong password/tamper rejected.
- **Version/UI:** Cindra 1.1.2 in `chrome://version`, Settings About and
  package metadata; NTP inline script CSP hash updated.

## Known limitations accepted for this release

- No publicly trusted Authenticode certificate; unsigned and self-signed test
  installers only. SmartScreen and trusted update feed activation are postponed
  until SignPath Foundation review/onboarding completes.
- Interactive Windows UAC consent for the elevated `v20` helper could not be
  auto-approved in this automation session; live approval remains a manual
  desktop item. Denying UAC leaves encrypted entries in Chrome and the import
  continues.
- Linux Chrome keyring (`v11`) passwords/cookies are skipped; Snap/Flatpak
  Chrome profile paths are not scanned yet.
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
