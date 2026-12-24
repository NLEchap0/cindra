# Cindra 1.0 roadmap and exit criteria

**Objective:** reach a trustworthy **Cindra 1.0** release. 1.0 is not "more
features": it is the point where Cindra is signed, updatable, maintainable and
verified by a repeatable release process.

Status at writing: 0.1.0 preview with Windows unsigned installer and Linux x64
`.deb`/`.tar.gz` packages published, patches 0001–0025.

## Release note — 1.1.3 (2026-12-24)

Cindra 1.1.3 (`v1.1.3+chromium.162.0.8223.0`) fixes Chrome cookie/session
migration when Chrome is running. On Windows Chrome holds an exclusive lock on
`Network/Cookies`, so 1.1.2's cookie copy failed and the import silently
reported success with zero cookies. 1.1.3 preflights the cookie database before
UAC/importer work, aborts without importing anything, and shows a clear IT/EN
locked-file message asking to close Chrome completely and retry; cookie read
and skipped-cookie warnings (including canceled UAC and Linux v11 keyring) are
surfaced in the import dialog. Verified with locked-Chrome and unlocked
synthetic-profile cookie tests, Windows/Linux UI and security suites, and a
1.1.2 → 1.1.3 Linux package upgrade. The signing exception and pending manual
gates remain in force.

## Release note — 1.1.2 (2026-12-24)

Cindra 1.1.2 (`v1.1.2+chromium.162.0.8223.0`) adds Chrome cookie/session
import on Windows and Linux, a Linux Chrome importer (clear data plus v10
basic-store passwords/cookies; v11 keyring entries skipped), and
password-encrypted format v2 Cindra backups including cookies with
AES-256-GCM/scrypt and password dialogs. Legacy v1 backups remain importable.
The signing exception and pending manual gates remain in force.

## Release note — 1.1.1 (2026-12-24)

Cindra 1.1.1 (`v1.1.1+chromium.162.0.8223.0`) fixes Chrome migration:
Windows Chrome import now reads `Login Data For Account`, decrypts app-bound
`v20` passwords through a one-time elevated helper/UAC confirmation, imports
clear/encrypted local and account bookmark stores, and Cindra backup export
encodes bookmarks from the live `BookmarkModel` so encrypted-only profiles keep
their bookmarks. The 1.1.0 signing exception and pending manual gates remain.

## Release note — 1.1.0 (2026-12-23)

Cindra 1.1.0 (`v1.1.0+chromium.162.0.8223.0`) adds the guided Cindra
onboarding wizard, versioned `.cindra.json` backup export/import, customizable
new-tab quick links (default WebDev Innovations and Cindra), Cindra logo/intro
branding, corrected Italian strings and Cindra help URLs, hidden AI/sync/Google
Settings rows and privacy-safe defaults (search suggestions, alternate error
pages and leak detection off). The SignPath signing exception remains in force
until the foundation review completes; public Authenticode signing, trusted
update-feed activation and the manual compatibility/accessibility/DRM/importer
gates stay the next release-engineering tasks.

## Release note — 1.0.0 (2026-12-23)

Cindra 1.0.0 (`v1.0.0+chromium.162.0.8223.0`) was released from `main` with
the maintainer's explicit decision to defer publicly trusted Authenticode
signing. Accepted exceptions for that tag: unsigned / self-signed test Windows
installers, trusted update-feed activation, PGO refresh, a full Chromium
upstream rebase and the manual compatibility/accessibility/DRM/importer gates.
The exit criteria below remain the gate for a fully signed follow-up 1.0.x /
1.1 release.

## Product scope for 1.0

Cindra 1.0 is a calm, private, accessible Chromium downstream for desktop:

- **Primary platform:** Windows 10/11 x64.
- **Supported platform:** Linux x64 (`.deb` and portable `.tar.gz`; updates
  through the distribution package/repository, not a custom updater).
- **Not required for 1.0:** macOS, Windows ARM64, cloud sync, accounts,
  telemetry, AI features. These remain explicitly out of scope.
- **Feature freeze for 1.0:** Lava UI/accessibility, session-preserving memory
  policy, opt-in local ad blocker, usable Chrome profile importer, automatic
  update/release checker with data-preserving updates, privacy defaults,
  Italian/English Cindra strings. New large features land only after 1.0.

## Milestones

### 0.1.x — close the preview (now)
- Finish Linux x64 build, smoke tests and `.deb`/`.tar.gz` packaging.
- Refresh Windows PGO profile after the final patch set and re-verify
  startup/memory benchmarks against Chrome for Testing 162.
- Complete manual gates: Web Store, DevTools, Widevine licensed playback,
  importer PM-1..PM-9 on a disposable Chrome profile, NVDA/Narrator/High
  Contrast/200% scaling, clean VM install/uninstall.

### 0.2 — signed, updatable preview
- Authenticode-sign Windows binaries in the documented order (`PreArchive`
  then `Installer`), verify with `signtool verify /pa /all` and
  `verify-installer.ps1 -RequireSigned`.
- Publish a signed update feed (`release-feed.ps1` with pinned SHA-256
  publisher thumbprint). Test a real two-version update, rollback and
  downgrade refusal on a clean VM.
- **Automatic update check + user-visible update flow:** periodic background
  check of the signed release feed plus a manual “Check for updates” action in
  Settings/About; checks compare Cindra and Chromium versions, honor channels,
  never downgrade, and surface “up to date / update available / error” in
  Italian and English. Wire the verified installer flow (download, size/SHA-256
  + pinned-publisher Authenticode check, install, health check, rollback) to
  the same signed-feed gate and document what is automatic vs user-confirmed.
- **Data-preserving updates:** updates must upgrade in place over the existing
  user profile without deleting or resetting `User Data` (bookmarks, history,
  passwords, cookies, sessions, settings, extensions and extension storage,
  downloads metadata). Prove continuity with an automated pre/post-update
  data-continuity test and a two-version clean-VM test; rollback must keep the
  profile intact; Linux `.deb` upgrades and portable reinstalls must keep
  `~/.config/cindra` and `~/.cache/cindra`.
- Add signed ruleset/extension update path only if needed; keep the bundled
  ad blocker updated with Cindra releases.
- Add CI for patch/static checks, smoke tests and packaging on self-hosted
  Windows/Linux runners or equivalent; document Chromium rebase cadence.

### 0.5 — parity and polish
- Linux parity: sandbox, Wayland/X11, GPU/compositing basics, ad blocker,
  extension smoke, packaging, signed/checksummed packages, clean Ubuntu LTS
  and Debian validation.
- Native Views typography (bundle Instrument Sans/JetBrains Mono TTF/OTF with
  DirectWrite loading and metric retuning, or explicitly freeze system font),
  complete Lava icon set, menu/dialog/tab-group consistency.
- **Chrome profile importer made actually usable:** verify and harden profile
  discovery (Local State `info_cache` + fallback scan, multi-profile display
  names), expose a clear profile picker and import entry point in first-run and
  Settings, make bookmarks, history, passwords (v10), search engines and
  homepage import reliably from copied databases (including WAL sidecars and
  a running Chrome), add progress/result feedback and explicit skipped-item
  messaging (v20 app-bound passwords, unsupported entries), translate all UI
  strings IT/EN, cover Linux Chrome profile import or document the limitation
  clearly, and execute PM-1..PM-9 on a disposable Chrome profile without
  modifying Chrome's original files. Add automated fixture/integration tests
  for importer parsing and discovery where feasible.
- Ad blocker: reviewed and larger self-authored list; signed rule updates;
  test corpus of common sites; no third-party list without licence review.
- Linux memory policy evaluation with measured results; do not copy Windows
  trim blindly.

### 0.9 — release candidate
- At least one full upstream Chromium rebase completed through the documented
  process (patch series, PGO refresh, benchmarks, manual smoke).
- Feature freeze. Only security, stability, accessibility and packaging fixes.
- Automated + manual gates green on Windows and Linux; SBOM and licence bundle
  generated from CI; reproducible build instructions verified.
- Public beta channel with signed artifacts and clear privacy/security policy.

### 1.0 — stable
- All exit criteria below met; release tag `v1.0.0+chromium.<base>`, signed
  installers/packages, release notes, licences and checksums published.

## 1.0 exit criteria (measurable)

### Build, signing and updates
- Windows installer and binaries are Authenticode-signed with a valid,
  timestamped certificate; `verify-installer.ps1 -RequireSigned` passes.
- Signed update feed works end-to-end on a clean VM: install previous signed
  version, update to the new signed version, verify version/profile/extensions,
  and reject bad hash, wrong signer, unsigned installer, HTTP feed and
  downgrade. Rollback path verified.
- Automatic update checker is active by default (with manual “Check for
  updates”), uses only the signed feed/HTTPS allowlist and reports status in
  IT/EN. A real two-version update preserves all profile data and sessions
  (data-continuity test green); rollback preserves the profile; Linux package
  upgrades preserve `~/.config/cindra` and `~/.cache/cindra`.
- Chrome importer: PM-1..PM-9 pass on a disposable Windows Chrome profile
  (multi-profile discovery, bookmarks, history, classic passwords, search
  engines, homepage, running-Chrome WAL copy, v20 skip messaging, no writes to
  Chrome's profile); Linux import either passes equivalent checks or is
  documented as a clear limitation.
- Linux packages build from the tagged source and pass install/uninstall/
  launch/extension/ad-block smoke on a clean Ubuntu LTS environment; package
  checksums published.
- Release metadata (`release-metadata.json`), SBOM/licence notices and hashes
  generated automatically for every artifact.
- Chromium base is the current stable at release time; security patch process
  documented with a target response window.

### Quality and compatibility
- `script-checks.ps1`, UI/accessibility audits, `ui-smoke` IT/EN,
  `compat-smoke`, `session-smoke`, `adblock-smoke`, installer tests and
  relevant benchmarks green on the release candidate.
- Manual checklist sections 1–4 signed off: Web Store representative
  extensions, MV3/DNR/risky APIs, DevTools/inspect, profile migration.
- Accessibility: automated audits plus manual NVDA/Narrator (Windows) and Orca
  (Linux) pass on NTP, setup, Settings toggle, menus/dialogs; High Contrast,
  forced colors, 200% scaling and reduced motion verified.
- Performance: 20/50-tab memory and startup benchmarks recorded against the
  same Chromium base; no unacceptable regression vs 0.1 baseline; 50-tab
  session preservation passes; tab-switch/scroll smoothness measured.
- Privacy audit: no unsolicited network calls beyond documented Safe Browsing/
  component/Web Store/search endpoints; no telemetry/UKM/crash upload; no
  sign-in/sync/AI/Translate/Compose.

### Documentation and process
- User README IT/EN, install/uninstall instructions, privacy statement,
  security policy, changelog and release notes accurate for the tagged build.
- Issue templates and vulnerability reporting process published.
- Repeatable release runbook (`docs/release-checklist.md`) executed and
  evidenced under `docs/evidence/<release>/`.
- Maintenance owner/time budget identified for Chromium rebases, patch
  rebasing, PGO collection and release verification.

## Non-goals for 1.0
- Cloud sync/accounts, telemetry, AI features, Translate/Compose.
- macOS, Windows ARM64, mobile platforms.
- Third-party filter lists or bundled proprietary components without reviewed
  licences.
- Replacing Chromium's engine, sandbox, Safe Browsing or component updates.
