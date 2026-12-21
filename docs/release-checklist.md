# Cindra release checklist (M5)

Run this for every published build. Nothing is published unsigned.

## Versioning

- Base: Chromium `MAJOR.MINOR.BUILD.PATCH` from `chromium/src/chrome/VERSION`.
- Cindra release tag: `v<CindraMajor>.<CindraMinor>.<CindraPatch>+chromium.<base>`
  (for example `v0.1.0+chromium.162.0.8223.0`). Record the exact base and the
  repo commit in the release notes.
- Update the version shown in Cindra's about page before tagging (M5 task).

## Build and package

1. Clean checkout at the release commit; apply the patch series
   (`scripts/apply-patches.ps1`); verify with `scripts/tests/script-checks.ps1`.
2. Build the release args with PGO phase 2:
   `scripts/build.ps1 -Config PgoUse` (profile merged by
   `scripts/collect-pgo.ps1`; V8 builtins profiles downloaded).
3. Build the installer target: `ninja -C out/PgoUse mini_installer` and copy
   `mini_installer.exe` plus `CHROME_VERSION` metadata. Verify the installer
   icon, product name, uninstall entry and install path are Cindra's.
4. Bundle `LICENSE`, Chromium's `LICENSE`/`about:credits` and third-party
   notices (OFL fonts, Widevine terms). Update docs/evidence with the
   licence files.

## Signing

- Sign `chrome.exe`, `chrome.dll`, `chrome_elf.dll`, `chrome_renderer.dll`,
  `elevation_service.exe`, `notification_helper.exe`, `mini_installer.exe`
  and the updater binary with SHA-256 Authenticode and a timestamp.
- Verify with `signtool verify /pa /all`.
- Never commit certificates or passwords; use the secure store. SmartScreen
  reputation starts at zero for a new certificate.

## Tests on the release candidate

1. `scripts/tests/script-checks.ps1` green.
2. `scripts/ui-audit.ps1 -Exe <release chrome.exe> -CheckLavaUi` green (Lava
   toolbar/content surfaces, unrounded WCAG token pairs and NTP accessibility
   contract).
3. `node scripts/accessibility-audit.mjs --exe <release chrome.exe>` green
   (AX tree, rendered contrast, targets, keyboard/focus order, reflow, 200%
   text, reduced motion, high contrast, forced colors CSS), plus
   `node scripts/ui-smoke.mjs` and `node scripts/session-smoke.mjs`.
4. `node scripts/compat-smoke.mjs --exe <release chrome.exe> --report
   docs/evidence/<build-id>/compat-smoke.json` green.
5. Full manual compatibility checklist (`docs/extension-compat-checklist.md`)
   sections 1-4 with evidence under `docs/evidence/<build-id>/`.
6. Benchmarks: `scripts/measure-baseline.ps1` with 10/20/50 tabs and
   `scripts/startup-metrics.mjs` (Startup.BrowserWindow.FirstPaint) against
   Chrome for Testing of the same Chromium version; record results.
7. Manual assistive-technology pass: NVDA/Narrator on first-run card and new
   tab page, Windows High Contrast visual check, 200% display scaling check.
8. Clean-machine install, run, default-browser prompt, uninstall leaving user
   data intact.
9. Update-cycle test: install previous version, publish new version, verify
   automatic update, version, extensions and profile survive; negative tests
   (bad signature, corrupted payload, downgrade) are rejected.

## Publish

- Tag the release commit; attach signed installer, checksums (SHA-256), licences
  and release notes; publish the update feed entry only after the artifacts are
  uploaded and verified.
- Record the release in `docs/evidence/<build-id>/` and update the README
  status.
