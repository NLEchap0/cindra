# Cindra 1.0.0 evidence (2026-12-23)

**Version:** Cindra 1.0.0 Ã‚Â· **Base:** Chromium 162.0.8223.0 Ã‚Â· **Tag:** `v1.0.0+chromium.162.0.8223.0`
**Platforms:** Windows 10/11 x64 (unsigned + self-signed test installer) and Linux x64 (`.deb` + portable `.tar.gz`).
**Branch:** `main` (merged from `develop` for the 1.0.0 release).

> **Signing exception:** no publicly trusted Authenticode certificate was
> available; per maintainer decision the release was cut without waiting for
> it. Windows installers are unsigned or signed with the local self-signed test
> certificate. SmartScreen shows "Unknown publisher" on machines that do not
> trust that certificate. Linux packages are checksummed, not GPG-signed.

## Artifacts and hashes

| Artifact | Size (bytes) | SHA-256 |
|---|---:|---|
| `CindraSetup-1.0.0-x64-unsigned.exe` | 188,339,200 | `166d1d5f09dfdd9062b285ef4985b11ad4b761fcc69eb504a7d337e2995d6686` |
| `CindraSetup-1.0.0-x64-selfsigned.exe` | 188,350,520 | 9619cf018c833d9a619f8015f6f0cd20f147a404fcd7ac15e8a7e6359ba1f415 |
| `cindra_1.0.0+chromium.162.0.8223.0_amd64.deb` | 156,895,568 | `3eee7f8f40394d7224a23c7c4337362c643f4059c2ecd8dd26b0e63e3dcde460` |
| `cindra-1.0.0-linux-x64.tar.gz` | 213,280,046 | `ace6d914f2b8f0b5d881c0d9cfcab5c0d4070971590f77448a38fe263d37bbce` |
| `cindra-1.0.0-linux-x64.sha256` | 207 | checksums for both Linux packages |
| `cindra-1.0.0-sbom.cdx.json` (+ `.sha256`) | 18,050 | `50685e8bec6366c707195cb452ec89c49e4070547f5e308e63c5671bc6774448` |
| `cindra-1.0.0-licenses.zip` | 7,935 | 64738820e2dcdbf547630d250261a6b6fd52ccb42d37d9a8c0c13ec0b7695cce |
| `release-metadata.json` | 2,909 | `579843c298efe7acba991957b96103e1ba74d8a961864eb0d046963c54809a9c` |

Self-signed test certificate (same cert as 0.1.0 test flow):
`CN=Cindra Self-Signed Test Root` (SHA-256 `C1035187BD69AFAF00638416C49FAC25E4D9EB3E387D9426F7F3555FF6230388`),
leaf `CN=Cindra Self-Signed Test` (SHA-1 `2D03B330C772C6326CBDED8F99E6BCFDB3FFD295`,
SHA-256 `A24CE86DFEDABB60F3AE68484C3638896B00C31329A84C597D4AFDB43B408E9B`),
valid until 2027-12-22. On this machine the signature status is `UnknownError`
until the public root is imported into CurrentUser\Root.

## Automated verification

| Check | Result | Evidence |
|---|---|---|
| `script-checks.ps1` (syntax, patch verify, metadata, SBOM, release gates) | **55 / 55** | console |
| `updater-tests.ps1` (offline feed/signature/rollback/continuity guard) | **52 / 52** | console |
| `verify-installer.ps1 -Config PgoUse` | **4 / 4**, signature `NotSigned` | console |
| Windows UI smoke IT | **15 / 15** | `ui-smoke-it.json` |
| Windows UI smoke EN | **15 / 15** | `ui-smoke-en.json` |
| Windows accessibility audit IT | **40 / 40** | `accessibility-audit.json` |
| Windows ad-block smoke | **10 / 10** | `adblock-smoke.json` |
| Windows session preservation smoke | **9 / 9** | `session-smoke.json` |
| Windows compatibility smoke (MV3/DNR/SW/storage/DevTools) | **12 / 12** | `compat-smoke.json` |
| Windows privacy audit (NetLog) | 7 expected hosts, **0 unexpected** | `privacy-audit.json` |
| Chrome importer dialog UI check | dialog opens, 3 profiles (1 Chrome), note visible, 0 exceptions | `importer-dialog-ui-check.txt` |
| Linux package structure/checksums/launchers | **40 / 40** | `linux-package-checks.txt` |
| Linux UI smoke IT / EN | **15 / 15** each | `linux/ui-smoke-it.json`, `linux/ui-smoke-en.json` |
| Linux accessibility / ad-block / session / compatibility | **40 / 40**, **10 / 10**, **9 / 9**, **12 / 12** | `linux/*.json` |
| Linux privacy audit | 5 expected hosts, **0 unexpected** | `linux/privacy-audit.json` |
| Linux `dpkg -i` 0.1.0 Ã¢â€ â€™ 1.0.0 upgrade | exit 0, config sentinel preserved, sandbox `4755 root:root` | `environment.txt`, `linux-package-checks.txt` |

Windows reports are in this directory; Linux reports are in `linux/`. Both sets
were generated on 2026-12-23 after the 1.0.0 version bump, with `chrome://version`
reporting `Cindra 1.0.0 (Chromium 162.0.8223.0)`.

## What changed since 0.1.0

- Version 1.0.0 in `version.json`, `version_ui.h`, About page, installer/package filenames and metadata.
- Chrome importer: homepage import from Settings is now actually requested (`HOME_PAGE`
  auto-included); dialog receives `isChrome`; bilingual IT/EN note explains
  temporary copy and v20 app-bound password limitation; Lit/ESLint and C++
  builds pass on Windows and Linux; dialog UI check passes.
- Updater: profile data-continuity snapshot/compare guard before install; if
  any key profile file is missing or changed after install, the update is
  rejected and existing rollback path runs (offline tests 52/52).
- Linux: rebuilt 1.0.0 packages, setuid sandbox fix in postinst, verified
  `dpkg -i` upgrade over 0.1.0 keeps `/root/.config/cindra`, package checks
  40/40, smoke suites green.
- Release tooling: SBOM and release metadata include Linux artifacts; `verify-patches.ps1` (192 file diffs) clean apply; CI checks version 1.0.0.

## Known limitations accepted for this release

- No publicly trusted Authenticode certificate; unsigned and self-signed test
  installers only. SmartScreen/SmartScreen reputation and trusted update feed
  activation are postponed.
- Manual gates not fully executed: Web Store representative extensions,
  manual DevTools inspection, NVDA/Narrator/Orca, High Contrast/200% manual
  pass, Widevine licensed playback, full PM-1..PM-9 importer pass on a
  disposable Chrome profile, clean-VM signed two-version update cycle.
- PGO profile not refreshed after the final patch set; Linux preview uses no
  PGO/ThinLTO.
- Chromium base remains 162.0.8223.0 (no upstream rebase completed yet).
- Linux preview: Chrome importer and working-set trim are Windows-only;
  updates manual/package-manager; desktop VM/Wayland/GPU/Widevine checks pending.
- In-browser "Check for updates" UI is not wired yet; the PowerShell updater
  (`cindra-updater.ps1 -Check/-Install` + scheduled task via
  `install-updater.ps1`) implements automatic/manual checks and requires a
  trusted signed feed to activate.
