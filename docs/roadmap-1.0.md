# Cindra 1.0 roadmap and exit criteria

**Objective:** reach a trustworthy **Cindra 1.0** release. 1.0 is not "more
features": it is the point where Cindra is signed, updatable, maintainable and
verified by a repeatable release process.

Status at writing: 0.1.0 Windows preview (unsigned installer available for
testing), Linux x64 port in progress, patches 0001–0024.

## Product scope for 1.0

Cindra 1.0 is a calm, private, accessible Chromium downstream for desktop:

- **Primary platform:** Windows 10/11 x64.
- **Supported platform:** Linux x64 (`.deb` and portable `.tar.gz`; updates
  through the distribution package/repository, not a custom updater).
- **Not required for 1.0:** macOS, Windows ARM64, cloud sync, accounts,
  telemetry, AI features. These remain explicitly out of scope.
- **Feature freeze for 1.0:** Lava UI/accessibility, session-preserving memory
  policy, opt-in local ad blocker, Chrome importer, privacy defaults, Italian/
  English Cindra strings. New large features land only after 1.0.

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
- Importer: Linux Chrome profile support (or documented limitation), startup
  pages if feasible, clear UI messaging for v20 app-bound passwords.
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
