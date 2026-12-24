# Cindra release checklist (M5)

Run this for every published build. **Nothing is published unsigned.**
Several gates stay blocked until the user provides an Authenticode
certificate in the Windows certificate store and a clean VM is available;
scripts fail closed rather than weakening those gates.

## Versioning

- Base: Chromium `MAJOR.MINOR.BUILD.PATCH` from `chromium/src/chrome/VERSION`.
- Cindra release: `version.json` (`version`, `chromiumVersion`); keep
  `VersionUI::kCindraVersion` in `chrome/browser/ui/webui/version/version_ui.h`
  and the About page prefix in
  `chrome/browser/resources/settings/about_page/about_page.html.ts` in sync,
  and bump the bundled ad-block manifest version if its rules/package changed.
  `chrome://version` shows `1.1.3 (Chromium 162.0.8223.0)` and
  `chrome://settings/help` shows `Cindra 1.1.3 · Version 162.0.8223.0 ...`.
- Cindra release tag: `v<CindraMajor>.<CindraMinor>.<CindraPatch>+chromium.<base>`
  (for example `v1.1.3+chromium.162.0.8223.0`).
- Generate machine-readable metadata before publishing:
  `powershell -File scripts/release-metadata.ps1` →
  `dist/release-metadata.json` (version, Chromium base, git commit, artifact
  SHA-256 hashes). Commit the repo-side version files, not `dist/`.
- Generate the release SBOM from the built artifacts:
  `powershell -File scripts/sbom.ps1` →
  `dist/cindra-<version>-sbom.cdx.json` (CycloneDX 1.5: Cindra app, Chromium
  base, bundled ad blocker, bundled fonts, licence IDs, artifact hashes and
  dependency graph; deterministically serialised and checked by
  `script-checks.ps1`). Publish it with a `.sha256` alongside the installer.

## Build and package

1. Clean checkout at the release commit; apply the patch series
   (`scripts/apply-patches.ps1`). Verify the series with
   `powershell -File scripts/verify-patches.ps1` (hygiene + clean cumulative
   apply from upstream HEAD in a temporary index), then run
   `powershell -File scripts/tests/script-checks.ps1` (syntax, patch reverse
   apply, NTP/branding/adblock/version metadata checks, offline updater tests,
   installer metadata).
2. Prepare the bundled ad-block CRX if its rules/manifest/icons changed:
   `python scripts/build-adblock-override.py` (needs the local, untracked
   `src/overrides/adblock/cindra_adblock.key.pem`; the CRX is committed via
   patch `0020-cindra-adblock` and copied to `out/PgoUse/extensions/` by the
   `default_extensions` target). Never commit the key.
3. Build the release args with PGO phase 2:
   `scripts/build.ps1 -Config PgoUse` (profile merged by
   `scripts/collect-pgo.ps1`; V8 builtins profiles downloaded). For the normal
   incremental verification build use
   `powershell -File scripts/build-installer.ps1` or
   `ninja -C out/PgoUse chrome mini_installer`.
4. Verify the installer with
   `powershell -File scripts/verify-installer.ps1 -Config PgoUse -OutFile
   dist/installer-report.json` (product name, description, company, Chromium
   version, hashes of `mini_installer.exe`/`setup.exe`/`chrome.exe`/
   `chrome.dll`; add `-RequireSigned` for the release gate, and
   `-PublisherThumbprint <64-hex SHA-256 cert hash>` to verify the pinned
   signer). There is no `CHROME_VERSION` metadata file; metadata comes from the
   PE version resource and `release-metadata.json`.
5. Collect licences and notices:
   `powershell -File scripts/collect-licenses.ps1` → `dist/licenses/` and
   `THIRD_PARTY_NOTICES.md` (root + Chromium LICENSE, Instrument Sans and
   JetBrains Mono OFL texts, Widevine files, and the bundled ad-block
   extension's self-authored scope note).
6. Optional opt-in installer integration test (backs up/restores
   `HKCU\Software\Cindra`, refuses to run if an installed Cindra already
   exists): `powershell -File scripts/tests/installer-tests.ps1
   -AllowSystemChange`. Silent install success is exit 0; silent uninstall
   (`setup.exe --uninstall --force-uninstall`) returns 19 (or 29) and removes
   the app directory plus `HKCU\Software\Cindra`; `%LOCALAPPDATA%\Cindra\User
   Data` survives unless `--delete-profile` is passed.

## Signing and release feed

Blocked on the Authenticode certificate; **never bypass**.

- Signing order is mandatory because the installer embeds signed binaries:
  1. `powershell -File scripts/sign-release.ps1 -Stage PreArchive
     -CertificateThumbprint <40-hex SHA-1 or 64-hex SHA-256 cert hash>`
     signs `chrome.exe`, `chrome.dll`, `chrome_elf.dll`,
     `chrome_renderer.dll`, `chrome_proxy.exe`, `chrome_pwa_launcher.exe`,
     `notification_helper.exe`, `chrome_wer.dll`, `elevation_service.exe` (if
     present) and `setup.exe` with SHA-256 Authenticode + timestamp.
  2. Build/repackage `mini_installer.exe` from those signed binaries (e.g.
     `ninja -C out/PgoUse mini_installer`).
  3. `powershell -File scripts/sign-release.ps1 -Stage Installer
     -CertificateThumbprint <same cert>` signs `mini_installer.exe`.
- Verify with `signtool verify /pa /all` and with
  `verify-installer.ps1 -RequireSigned -PublisherThumbprint <64-hex SHA-256
  cert hash>`.
- Build the update feed only for a signed installer and only with the pinned
  publisher thumbprint:
  `powershell -File scripts/release-feed.ps1 -Version 0.1.0 -InstallerPath
  <signed mini_installer.exe> -Url https://github.com/.../mini_installer.exe
  -PublisherThumbprint <64-hex SHA-256 Authenticode cert hash>`.
  `release-feed.ps1` rejects unsigned/invalid installers, wrong publishers and
  versions that do not match `version.json`.
- Install the updater only with the same pinned SHA-256 thumbprint:
  `powershell -File scripts/updater/install-updater.ps1 -PublisherThumbprint
  <64-hex SHA-256 cert hash>` (scheduled task at logon + daily, HKCU Run
  fallback; `-Uninstall` removes the task/Run entry and keeps logs).
- Attach `mini_installer.exe`, its SHA-256, `release-metadata.json`,
  `cindra-<version>-sbom.cdx.json` (+ `.sha256`), licences and release notes to
  the GitHub release; attach `update.json` only after the signed installer is
  uploaded and verified. Record the release under
  `docs/evidence/<build-id>/`.

## Tests on the release candidate

1. `scripts/tests/script-checks.ps1` green.
2. `scripts/ui-audit.ps1 -Exe <release chrome.exe> -CheckLavaUi` green (Lava
   toolbar/content surfaces, unrounded WCAG token pairs and NTP accessibility
   contract).
3. `node scripts/accessibility-audit.mjs --exe <release chrome.exe>` green
   (AX tree, rendered contrast, targets, keyboard/focus order, reflow, 200%
   text, reduced motion, high contrast, forced colors CSS), plus
   `node scripts/ui-smoke.mjs` (IT and EN) and `node scripts/session-smoke.mjs`.
4. `node scripts/adblock-smoke.mjs --exe <release chrome.exe>` green
   (bundled extension off by default; pref on installs CRX and blocks;
   Settings toggle/allowlist works; off uninstalls and allows; persists across
   restart), plus `node scripts/compat-smoke.mjs --exe <release chrome.exe>
   --report docs/evidence/<build-id>/compat-smoke.json` and
   `node scripts/smoothness-smoke.mjs --exe <release chrome.exe> --tabs 32
   --report docs/evidence/<build-id>/smoothness.json`.
5. Chrome profile importer usable end-to-end against
   `docs/extension-compat-checklist.md` PM-1..PM-9 using disposable Chrome
   profiles (never the personal profile): the profile picker lists multiple
   Chrome profiles with readable names; import is reachable from first-run and
   Settings; bookmarks (including encrypted/account stores), history, classic
   password v10 and app-bound v20 passwords (one Windows administrator/UAC
   confirmation; cancel leaves v20 entries in Chrome), cookies and sign-in
   sessions, search engines and homepage import reliably. On Windows, cookies
   require Chrome to be closed because Chrome holds an exclusive lock on its
   cookie database: with Chrome running and cookies selected, the import must
   abort before UAC/importer work and show the IT/EN locked-file message asking
   to close Chrome and retry (never silent success); non-cookie items still
   import with Chrome running via WAL sidecars. Progress/result feedback is
   shown, including skipped-cookie warnings; startup pages
   are documented as not imported unless implemented; Chrome file hashes are
   unchanged before/after and neither profile is corrupted. Verify encrypted
   Cindra backup v2 rejects wrong passwords, contains no plaintext cookie
   secrets, restores cookies, and still imports legacy v1 backups without a
   password. Verify Linux Chrome import on a synthetic/real profile (clear and
   v10 data; v11 keyring entries skipped with warning). Linux import is either
   verified equivalently or documented as a clear limitation.
6. Full manual compatibility checklist (`docs/extension-compat-checklist.md`)
   sections 1–4 with evidence under `docs/evidence/<build-id>/`.
7. Benchmarks: `scripts/measure-baseline.ps1` with 10/20/50 tabs and
   `scripts/startup-metrics.mjs` against Chrome for Testing 162.0.8223.0
   (same Chromium base); record medians and raw runs.
8. Manual assistive-technology pass: NVDA/Narrator on first-run card, new tab
   page and Settings ad-block toggle; Windows High Contrast visual check;
   200% display scaling check.
9. Clean-machine install, run, default-browser prompt, uninstall leaving user
   data intact (not yet automated: no VM tooling installed on the current
   machine; run before publishing).
10. Update-cycle and continuity test: install previous signed version, publish
    new signed version + update feed, verify the automatic check reports
    availability and the manual “Check for updates” action matches; install the
    update and verify version, extensions and **all profile data survive**
    (bookmarks, history, passwords, cookies/logins, open sessions, settings,
    extension storage, download records). The updater snapshots key profile
    files (Local State, Bookmarks, History, Login Data, Preferences, Secure
    Preferences, Web Data, Cookies) before installing and rejects/rolls back
    any update that removes or rewrites them; offline positive/negative tests
    live in `scripts/tests/updater-tests.ps1` (52/52). Run the pre/post
    data-continuity check on the clean VM, then repeat after rollback. Negative tests (bad signature, wrong
    thumbprint, corrupt payload, hash mismatch, downgrade, HTTP URL) are
    rejected. Offline negative tests run in
    `scripts/tests/updater-tests.ps1`; positive signed-update validation needs
    the certificate and two releases. On Linux, upgrade the `.deb` over the
    previous version and reinstall the portable tree, verifying
    `~/.config/cindra` and `~/.cache/cindra` are preserved.

## Publish

- Tag the release commit; attach signed installer, checksums (SHA-256), licences
  and release notes; publish the update feed entry only after the artifacts are
  uploaded and verified.
- Record the release in `docs/evidence/<build-id>/` and update the README
  status.

## Known blocked/manual-only items (as of 2026-12-22)

- Authenticode signing, SmartScreen reputation and positive signed updater
  cycle: blocked on the user's code-signing certificate.
- Clean-VM/two-machine install test: no VM tooling (VirtualBox/VMware/Hyper-V/
  QEMU) on this machine.
- Widevine DRM playback and signed-in/Web Store paid content: build has
  Widevine enabled and component update reachable; real DRM playback needs a
  licensed external test service.
- v20 app-bound Chrome passwords: imported through a one-time elevated helper
  that triggers a Windows UAC prompt; if the user cancels (or the key cannot be
  unwrapped), v20 entries stay in Chrome and the import continues.
