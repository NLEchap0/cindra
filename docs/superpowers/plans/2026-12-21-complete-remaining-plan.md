# Cindra 0.1.x — Complete Remaining Plan Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Close every remaining non-certificate-blocked item from M3–M5 in one batch and perform a single final Chromium build.

**Architecture:** Keep existing patch-series architecture (Cindra repo patches + `src/overrides` + scripts). Add release/M5 tooling as repo scripts, add one or more focused Chromium patches for version branding, ad-block extension wiring, Chrome importer and native Lava polishing, then run one `ninja -C out/PgoUse chrome mini_installer` build at the end. Signing remains blocked on the user's Authenticode certificate; release scripts fail closed without it.

**Tech Stack:** Chromium 162 on Windows x64, PowerShell 5.1, Python 3.11, Node.js, CDP smoke/benchmark harnesses, GN/Ninja.

**Spec:** `docs/superpowers/specs/2026-12-16-cindra-design.md`, `docs/release-checklist.md`, `docs/superpowers/plans/2026-12-19-m5-installer-updater.md`.

## Global Constraints

- Single final build only: no `ninja` invocation until all code/resources/patches are complete.
- Always commit atomically with Conventional Commits (English); keep repo clean; never commit `chromium/`, `out/`, `.superpowers/`, certs, secrets.
- Never publish unsigned binaries; keep release `v0.1.0` source-only until signed; scripts must fail closed on signature/trust.
- Keep WCAG 2.2 AA, Italian/English strings, no sync/sign-in/telemetry/AI, Safe Browsing/Web Store/component updates intact.
- Patch series rule: one source file belongs to one patch; export/regenerate patches with `scripts/export-patch.ps1`; verify `script-checks.ps1`.

## Review Focus

- Build path relocation: never edit checkout while ninja runs; preserve `.ninja_log`/`.ninja_deps` consistency; a single build must end with `ninja -n chrome` clean.
- Updater security: reject HTTP/file/UNC feeds, bad hash, unsigned or wrong-signer installer, downgrade, malformed state; no unsigned auto-install.
- Ad-block default: must stay disabled by default even when bundled; pref change from setup must toggle it.
- Chrome import: never modify Chrome profile files; handle locked Chrome DB; preserve existing Cindra data.
- Accessibility/UI: all new controls/strings pass `ui-audit`/`accessibility-audit`; no regression in session trim.

---

### Task 1: Release/M5 scripts, updater and tests (no certificate required)

**Files:**
- Create: `scripts/updater/CindraUpdater.ps1`, `scripts/updater/cindra-updater.ps1`, `scripts/updater/install-updater.ps1`
- Create: `scripts/verify-installer.ps1`, `scripts/build-installer.ps1`, `scripts/collect-licenses.ps1`, `scripts/release-feed.ps1`, `scripts/sign-release.ps1`
- Create: `scripts/tests/updater-tests.ps1`, `scripts/tests/installer-tests.ps1`
- Modify: `scripts/tests/script-checks.ps1`, `docs/release-checklist.md`, `docs/superpowers/notes/2026-12-20-m5-installer-build.md`

- [x] Implement fail-closed updater library + entrypoint (HTTPS-only allowlist, feed schema, SHA-256, Authenticode `Valid` + pinned publisher thumbprint, monotonic Cindra/Chromium version, mutex, atomic state, silent installer via fresh `--installerdata`, rollback cache/state).
- [x] Implement installer build/verify/license/feed/sign scaffolding scripts (PS 5.1 compatible; signing fails closed without cert; signing-order documented before archive).
- [x] Add offline updater tests (corrupt/tampered/unsigned/wrong-signer/downgrade/bad-url/state/rollback logic) and opt-in installer integration tests (per-user silent install/uninstall, exit 19 semantics, HKCU backup/restore). Offline suite: 47 pass.
- [x] Add read-only installer checks to script-checks and update M5 docs/checklists.

### Task 2: Cindra version branding and release metadata

**Files:** `version.json`, `scripts/release-metadata.ps1`, patch `0023-cindra-about-version`.

- [x] Add machine-readable Cindra version `0.1.0` and surface it alongside Chromium base in About/version UI (`chrome://version`: `0.1.0 (Chromium 162.0.8223.0)`; `chrome://settings/help`: `Cindra 0.1.0 · Version 162.0.8223.0 ...`).
- [x] Make release scripts generate `release-metadata.json` from version + git commit + Chromium VERSION (`scripts/release-metadata.ps1`).

### Task 3: Opt-in bundled ad-block extension

**Files:** `src/overrides/adblock/`, `scripts/build-adblock-override.py`, patch `0020-cindra-adblock`, `scripts/adblock-smoke.mjs`, patch `0022-cindra-italian-strings`.

- [x] Bundle a self-contained MV3 DNR filter extension (off by default, 228 local rules, local CRX3 with stable extension ID) and wire `cindra.adblock_enabled` to enable/disable it through a local external loader.
- [x] Add Settings → Privacy toggle + IT/EN strings and automated verification (`scripts/adblock-smoke.mjs`, script-checks metadata checks).

### Task 4: Chrome profile importer

**Files:** patch `0021-cindra-chrome-importer`; docs update in `docs/extension-compat-checklist.md`.

- [x] Implement practical Chrome profile discovery/import for bookmarks/history/v10 passwords/search engines/homepage (or documented best feasible scope: v20 passwords skipped, startup pages not imported, Chrome Beta/Dev/Canary not detected) and test hooks PM-1..PM-9 (manual gates documented; static/offline checks).

### Task 5: Remaining Lava native UI polish

**Files:** patch `0024-lava-native-polish`, updated patches `0016`, `0018`.

- [x] Apply feasible low/medium-risk Lava geometry/typography/caption refinements (38px tab strip, 44px toolbar, 30px bookmark bar, 12px radii, 13px medium tab titles, rounded AA caption glyphs, Lava caption colours); system-font fallback accepted for native Views (Instrument Sans WOFF2 remains NTP-only; no TTF asset bundling).

### Task 6: Benchmarks, smoothness, compatibility evidence

**Files:**
- Create: `scripts/smoothness-smoke.mjs` (32-tab tab-switch latency + scroll frame sampling)
- Create/extend: release verification runbook outputs under `docs/evidence/<build-id>/`
- Update: `docs/evidence/batch2/README.md` / `docs/evidence/ui-ux/README.md` as appropriate

- [x] Add smoothness harness (`scripts/smoothness-smoke.mjs`); run 32-tab responsiveness measurement on Cindra and Chrome for Testing 162 (33.3 ms median tab switch, zero scroll frames >25 ms; parity).
- [x] Download/compare Chrome for Testing 162.0.8223.0; run 20 & 50-tab private WS/commit benchmarks, 3 runs (20 tabs: 164 vs 959 MB private WS, 886 vs 1203 MB commit; 50 tabs: 213 vs 2179 MB private WS, 1826 vs 2694 MB commit); cold/warm startup metrics (FirstPaint 345/329 vs 367/352 ms).
- [x] Test Widevine component/CDM availability (build enables Widevine; CDM component not bundled in fresh profile, EME unavailable until component download; licensed playback remains manual); document manual/VM-only gaps in `docs/evidence/completion-2026-12-22/README.md`.

### Task 7: Single final build and verification

- [x] Regenerate patches (`0011`, `0016`, `0018`, new `0020`–`0024`); `script-checks.ps1` green (43 pass / 0 fail) before ninja.
- [x] Run one final build `ninja -C out/PgoUse chrome mini_installer` (incremental target set after GN/relocation path alignment; no further source edits after the final link); resolved compile errors in importer only; `ninja -n` clean, build exit 0.
- [x] Run all browser tests (`ui-audit` 58/58, `accessibility-audit` 40/40, `ui-smoke` IT/EN 15/15, `compat-smoke` 12/12, `session-smoke` 9/9, `adblock-smoke` 10/10, smoothness/benchmarks, installer-tests 8/8), verify fresh installer (4/4 metadata; signature NotSigned), collect licenses/metadata/hashes.
- [x] Update plans/README/evidence/ledger; commit and push all code/docs/evidence (`develop` at 499afc0); update source-only GitHub pre-release `v0.1.0+chromium.162.0.8223.0` with release metadata and licence bundle; update GitHub About description/topics.
- [ ] Signed installer: blocked (no Authenticode code-signing certificate in Windows certificate store or PFX found); scripts fail closed and unsigned installer is not published.
