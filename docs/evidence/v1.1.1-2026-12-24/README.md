# Cindra 1.1.1 evidence (2026-12-24)

**Version:** Cindra 1.1.1 · **Base:** Chromium 162.0.8223.0 · **Tag:** `v1.1.1+chromium.162.0.8223.0`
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
| `CindraSetup-1.1.1-x64-unsigned.exe` | 183,712,256 | `2a8c146a6094e3769b0620315755bbd87cd6b6c17d7ebb02e8a4b3e57747cdc7` |
| `CindraSetup-1.1.1-x64-selfsigned.exe` | 183,775,288 | `286937110ebce7ea93cd4670f0f56f61ba0c11256cfe67e30289330a9c39df4f` |
| `cindra_1.1.1+chromium.162.0.8223.0_amd64.deb` | 157,319,776 | `1ed0b2758dac5a73ac0703f7dead5ad388501ef79edce3451dafc33c60486006` |
| `cindra-1.1.1-linux-x64.tar.gz` | 213,400,763 | `cb0beaf812fe300a25cd7a5511baae97e08d7ce47bb7c60627888c9a266a760a` |
| `cindra-1.1.1-linux-x64.sha256` | 207 | `2848ded88a872141596a4cf6f22a1ae0ced6166cf3ea06b3789f1fe6024e53a8` |
| `cindra-1.1.1-sbom.cdx.json` (+ `.sha256`) | 18,050 | `f4df9f82ba81518a0ae76066ec4e50278e0c5ca66896d1b0df1ef236f4018370` |
| `cindra-1.1.1-licenses.zip` | 7,956 | `0b0141b8d4b661c2d3ad641e8d6eb7411661981c2e4c78cb9056a951939098b6` |
| `release-metadata.json` | 2,909 | `5f4d233d2b32c2cfbf431b8b5591cfffe05a972cf9ce02de45569b6acb677e38` |

Self-signed test certificate (same cert as 0.1.0/1.0.0/1.1.0 test flow):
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
| `verify-installer.ps1` (self-signed test) | **4 / 4**, signature `UnknownError` | `dist/selfsigned/1.1.1/installer-report-selfsigned.json` |
| Windows UI smoke IT | **17 / 17** | `ui-smoke-it.json` |
| Windows UI smoke EN | **17 / 17** | `ui-smoke-en.json` |
| Windows accessibility audit IT | **43 / 43** | `accessibility-audit.json` |
| Windows ad-block smoke | **10 / 10** | `adblock-smoke.json` |
| Windows session preservation smoke | **9 / 9** | `session-smoke.json` |
| Windows compatibility smoke (MV3/DNR/SW/storage/DevTools) | **12 / 12** | `compat-smoke.json` |
| Windows privacy audit (NetLog) | 7 expected hosts, **0 unexpected** (23 URLs) | `privacy-audit.json` |
| Windows smoothness smoke (32 tabs) | cold median 33.5 ms, warm 33.3 ms, scroll p95 16.8 ms, 0 frames >25 ms | `smoothness.json` |
| Windows `ui-audit.ps1 -CheckLavaUi` | **58 / 58** | console |
| Windows Chrome import smoke | history 4,641; bookmarks 4; search engines 12; Chrome files read via temp copies; encrypted output bookmarks round-trip | `chrome-import-smoke.txt` |
| Linux package structure/checksums/launchers | **40 / 40** | `linux/linux-package-checks.txt` |
| Linux UI smoke IT / EN | **17 / 17** each | `linux/ui-smoke-it.json`, `linux/ui-smoke-en.json` |
| Linux accessibility / ad-block / session / compatibility | **43 / 43**, **10 / 10**, **9 / 9**, **12 / 12** | `linux/*.json` |
| Linux privacy audit | 5 expected hosts, **0 unexpected** (11 URLs) | `linux/privacy-audit.json` |
| Linux `dpkg -i` 1.1.0 → 1.1.1 upgrade | exit 0, config sentinel preserved, sandbox `4755 root:root` | `linux/environment.txt` |
| Patch series | 25 patches, 218 file diffs, clean cumulative apply from upstream `03d90ed006` | `verify-patches.ps1` |

Windows reports are in this directory; Linux reports and package checks are in
`linux/`. Both sets were generated on 2026-12-24 after the 1.1.1 version bump,
with `chrome://version` reporting `Cindra 1.1.1 (Chromium 162.0.8223.0)`.

## What changed since 1.1.0

- **Chrome password import:** reads `Login Data` and `Login Data For Account`;
  decrypts legacy `v10` and app-bound `v20` blobs. On Windows, a one-time
  elevated `chrome.exe --cindra-abe-helper` launched with `ShellExecuteExW`
  `runas` unwraps Chrome's app-bound key using SYSTEM + user DPAPI and CNG
  `Google Chromekey1`/`Google Chromekey2` (blob versions 1–4), validates the
  calling browser executable path, and returns the key in a temporary file
  deleted by the importer. Canceling UAC leaves `v20` passwords in Chrome and
  the rest of the import continues.
- **Chrome bookmark import:** reads clear and encrypted local/account stores
  (`Bookmarks`, `EncryptedBookmarks2`, `AccountBookmarks`,
  `EncryptedAccountBookmarks2` and `.bak` variants), decrypts `v10`/`v20`,
  prefers encrypted storage when the key is available, and deduplicates.
- **Cindra backup export:** bookmarks are encoded from the live
  `BookmarkModel` with `BookmarkCodec::Encode`, fixing empty bookmark backups
  on profiles using encrypted-only bookmark storage; the save dialog now
  receives the suggested filename as `default_path`.
- **Version/UI:** Cindra 1.1.1 in `chrome://version`, Settings About and
  package metadata; bilingual Chrome import note explains the UAC step.

## Known limitations accepted for this release

- No publicly trusted Authenticode certificate; unsigned and self-signed test
  installers only. SmartScreen and trusted update feed activation are postponed
  until SignPath Foundation review/onboarding completes.
- Interactive Windows UAC consent for the elevated `v20` helper could not be
  auto-approved in this automation session. The helper executable-path check
  and non-elevated behavior were tested (exit 5 at the expected privilege
  step), and the import flow with passwords unchecked passed end-to-end; live
  UAC approval remains a manual desktop verification item. Denying UAC is a
  supported path: `v20` entries stay in Chrome and the import completes.
- Manual gates not fully executed: full PM-1..PM-9 importer pass on a
  disposable Chrome profile, manual click-through of the native Windows
  save/open picker for Cindra backup, Web Store representative extensions,
  manual DevTools inspection, NVDA/Narrator/Orca, High Contrast/200% manual
  pass, Widevine licensed playback, clean-VM signed two-version update cycle.
- PGO profile not refreshed after the final patch set; Linux preview uses no
  PGO/ThinLTO.
- Chromium base remains 162.0.8223.0 (no upstream rebase completed yet).
- Linux preview: Chrome importer and working-set trim are Windows-only;
  updates manual/package-manager; desktop VM/Wayland/GPU/Widevine checks pending.
- In-browser "Check for updates" UI is not wired yet; the PowerShell updater
  (`cindra-updater.ps1 -Check/-Install` + scheduled task via
  `install-updater.ps1`) implements automatic/manual checks and requires a
  trusted signed feed to activate.
