# Patch series

Cindra is a set of patches on top of an unmodified Chromium checkout. The
checkout lives in `chromium/src` and is never committed. Our changes live as
numbered patch files in `src/patches/`, which are versioned.

## Layout and numbering

- Files: `src/patches/NNNN-<name>.patch`, for example
  `0008-disable-google-services.patch`.
- `NNNN` is a four-digit sequence starting at `0001`. Patches apply in sorted
  order, so the number is the order of application.
- `<name>` is short kebab-case (`[a-z0-9]+(-[a-z0-9]+)*`) and describes the
  concern, not the file.
- Patches are English-commented, like all code and docs in this repo. Comments
  added in C++ must explain behavior that the code does not show.

## Current series (2026-12-24, 1.1.3 release, 25 patches)

| Patch | Concern |
|---|---|
| `0001-fix-trusted-types-casts` | TypeScript Trusted Types casts needed by the assembled toolchain |
| `0002-win-color-space-dxgi-constants` | Handle two DXGI colour-space enum values from SDK 28000 |
| `0003-cindra-install-paths` | Cindra install/product path names and ProgIDs |
| `0004-cindra-icon` | Lava icon for the executable, tiles, product logos and installer |
| `0005-cindra-identity-strings` | Cindra product strings in `.grd`, settings `.grdp` and all 81 `.xtb` translations |
| `0006-disable-background-mode` | Background mode off by default |
| `0007-disable-prewarm` | Prewarm and omnibox DUI prerendering off by default |
| `0008-disable-google-services` | Disable variations seed fetch, sync and delay component updates |
| `0009-skip-gcm-driver` | Skip the browser-level GCM driver (profile GCM for Web Push kept) |
| `0010-enable-memory-saver` | Memory Saver off by default (no automatic tab discarding, sessions kept); Aggressive profile when enabled, hidden-tab protection 0 |
| `0011-performance-defaults` | Startup/memory tuning defaults (lazy keyed services, defer layout/scavenging, background tab loading policy, process-per-site reuse, BFCache, Blink memory cache, spare renderer, preloading off, delayed extension update check) |
| `0012-disable-metrics-and-ukm` | Disable UMA/UKM/crash reporting and upload |
| `0013-disable-translate-compose-optimization` | Disable Translate, Compose and Optimization Guide features |
| `0014-disable-signin` | Sign-in disabled by default |
| `0015-lava-new-tab-page` | Lava new tab page, first-run setup card, prefs, CSP and password prompt for encrypted backup import |
| `0016-lava-color-mixer` | Lava palette applied via the Views colour pipeline |
| `0017-freeze-trim-working-set` | Periodically return hidden, loaded renderers' working sets to the OS (sessions stay alive) |
| `0018-omnibox-lava-border` | Always draw the Lava 3:1 omnibox outline and ember focus border |
| `0019-hide-ai-settings-page` | Hide the Settings AI page and AI controls after stripping AI features; register the `import_dialog_cookies` pref |
| `0020-cindra-adblock` | Bundle the opt-in MV3 ad-block CRX (`default_extensions`), pref-driven external loader, Settings → Privacy toggle, allowlisted prefs (ad-block and import-cookies) and English strings |
| `0021-cindra-chrome-importer` | Windows and Linux Chrome profile importer: multi-profile discovery, bookmarks (clear and encrypted v20 stores), history, `Login Data` and `Login Data For Account` v10/v20 passwords (Windows one elevated helper/UAC confirmation; Linux v10 basic store), cookies and sign-in sessions (clear/v10/v20 with CookieManager, `Cookies` checkbox default on), search engines, homepage; copies DBs + WAL + sidecars to temp; Chrome files untouched; locked-cookie preflight with bilingual locked/skip/retry warnings (Windows Chrome must be closed for cookies); bilingual IT/EN dialog note |
| `0022-cindra-italian-strings` | Italian translations for the ad-block Settings toggle and Chrome import bookmark group |
| `0023-cindra-about-version` | Show Cindra `1.1.3` alongside Chromium `162.0.8223.0` on `chrome://version` and Settings → About |
| `0024-lava-native-polish` | Lava native geometry/typography/caption polish: 38px tab strip, 44px toolbar, 30px bookmark bar, 12px radii, 13px medium tab titles, rounded AA caption glyphs |
| `0025-cindra-ux-wizard-backup` | Cindra onboarding wizard (welcome/default/import/adblock/search/quick links), password-encrypted `.cindra.json` v2 backup export/import service including cookies with scrypt/AES-256-GCM and password dialogs, Settings UI, Cindra-branded intro/default-browser/logo, Settings Italian/branding and Cindra help URLs, privacy-safe defaults, AI/sync/Google settings hidden |

## Verification matrix

Every patch must have a way to prove it still works after a rebase or edit.

| Area | Patches | Automated verification | Manual gate |
|---|---|---|---|
| Build/toolchain compatibility | 0001, 0002 | `script-checks.ps1` (PowerShell syntax, TypeScript strict check), successful `PgoUse` build | — |
| Identity, installer, version | 0003, 0004, 0005, 0022, 0023 | `verify-installer.ps1`, `installer-tests.ps1`, `script-checks.ps1` version/branding/About checks | Installer wizard on clean VM |
| Privacy and stripped services | 0006–0009, 0012–0014, 0019 | `privacy-audit.mjs` (NetLog hosts), `ui-audit.ps1`, Settings/`chrome://version` smoke | Manual network/Settings review |
| Performance and memory policy | 0010, 0011, 0017 | `session-smoke.mjs`, `measure-baseline.ps1`, `smoothness-smoke.mjs`, `startup-metrics.mjs` | 20/50-tab benchmark against same Chromium base |
| Lava UI, onboarding, backup and native polish | 0015, 0016, 0018, 0024, 0025 | `ui-audit.ps1 -CheckLavaUi`, `accessibility-audit.mjs`, `ui-smoke.mjs` IT/EN, `script-checks.ps1` NTP CSP hash, manual backup dialog check | NVDA/Narrator, High Contrast, 200% scaling |
| Opt-in ad blocker | 0020 | `build-adblock-override.py --check`, `adblock-smoke.mjs`, `script-checks.ps1` metadata/Settings checks | Toggle off/on on a fresh profile |
| Chrome importer | 0021 | `script-checks.ps1` compile/apply checks | PM-1..PM-9 on a disposable Chrome profile (`docs/extension-compat-checklist.md`) |
| Release and updater trust | all | `updater-tests.ps1`, `release-gates-tests.ps1`, `verify-installer.ps1 -RequireSigned -PublisherThumbprint …` | Signed two-version install/update/rollback on clean VM |

## Verifying the series before a build or rebase

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify-patches.ps1
```

The script is safe to run at any time: it never edits tracked files. It checks:

- filenames (`NNNN-kebab-case.patch`) and unique sequence numbers;
- UTF-8 without BOM, LF-only line endings, no NUL bytes, non-empty `diff --git` content;
- repository-relative paths with no absolute paths, `..`, `.git/` or `out/`;
- absence of obvious private-key material;
- **clean cumulative application from upstream `HEAD`** using a temporary Git
  index, so a conflict is caught before touching `chromium/src`;
- whether the current working tree already has the series applied (reverse
  check, informational).

Use `-SkipCheckout` for a hygiene-only check (for example in CI without a
Chromium checkout). The script is also exercised with positive and negative
fixtures by `scripts/tests/script-checks.ps1`.

## Patch updates in 1.1.3 (locked Chrome cookie detection)

- `0021-cindra-chrome-importer` adds the `CanReadChromeCookies` preflight
  before UAC/importer work, the `cindra-import-warning` WebUI event and
  IT/EN locked-file, unreadable-database and skipped-cookie messages in the
  import dialog, keeps the dialog open for retry on warning failures, and
  updates the Chrome import note to close Chrome on Windows before importing
  cookies/sessions.
- `0025-cindra-ux-wizard-backup` adds `CanReadChromeCookies`, legacy
  `Cookies` path fallback, `CopyAndOpenDatabase` status tracking and sidecar
  copy-failure handling, explicit `chrome_running`/`cookies_unreadable`
  errors from `ReadChromeCookiesFromDatabase`, and error propagation through
  `ImportChromeCookies`.
- `0023-cindra-about-version` bumped to Cindra 1.1.3.

## Patch updates in 1.1.2 (cookies, encrypted backups, Linux importer)

- `0015-lava-new-tab-page` adds the backup-password dialog and updated IT/EN
  backup strings, with the regenerated inline-script CSP hash.
- `0019-hide-ai-settings-page` registers `import_dialog_cookies`; `0020-cindra-adblock`
  exposes it through `prefs_util.cc`.
- `0021-cindra-chrome-importer` adds Chrome cookie import (plain/v10/v20,
  `CookieManager`, session cookies, partitioned keys), the default-on cookies
  checkbox, `Network/Cookies` in app-bound key detection, Linux Chrome profile
  detection (`chrome_importer_utils_linux.cc/.h`), `TYPE_CHROME` and the
  ChromeImporter on Linux, v10 Linux basic-store password/cookie decryption
  and cross-platform importer strings.
- `0025-cindra-ux-wizard-backup` bumps backup format to v2 (password-encrypted
  scrypt + AES-256-GCM envelope with authenticated metadata), exports/imports
  cookies through `CookieManager`, adds password dialogs in Settings/NTP,
  keeps v1 plaintext import compatibility and fixes backup bookmark encoding.

## Patch updates in 1.1.1 (Chrome import fix)

- `0021-cindra-chrome-importer` now also owns `chrome/app/chrome_main.cc` and
  `chrome/browser/cindra/cindra_chrome_import.h`: early elevated helper mode
  unwraps Chrome's app-bound (v20) master key with SYSTEM + user DPAPI layers
  and CNG `Google Chromekey1/2` (versions 1–4), then the importer decrypts
  `v20` passwords and encrypted bookmark stores. `Login Data For Account` is
  imported alongside `Login Data`; bookmarks read clear/encrypted local and
  account stores with v20 decryption and fallback ordering.
- `0025-cindra-ux-wizard-backup` exports bookmarks from the live
  `BookmarkModel` via `BookmarkCodec::Encode` instead of reading the plain
  `Bookmarks` file, which is absent when Chrome/Cindra stores only encrypted
  bookmarks; the backup save dialog now passes the suggested filename as
  `default_path` (not `default_extension`).
- `0023-cindra-about-version` bumped to Cindra 1.1.1.

## Patch updates in 0.1.0 completion pass

- `0011-performance-defaults` also excludes the bundled ad-block extension ID from
  the general extension update checker (it updates only with Cindra).
- `0016-lava-color-mixer` gained Lava caption-button, accent-border and close-hover
  mappings.
- `0018-omnibox-lava-border` uses the Lava 12px omnibox radius (clamped for small sizes).

## One patch per concern

- A patch does one logical change: one feature flag, one service removed, one
  UI component replaced. Small patches rebase more easily and conflict less.
- Each source file should belong to one patch. If two patches touch the same
  file, rebasing and regenerating become ambiguous.
- Prefer runtime flags and feature parameters over source edits. Add a patch
  only when a flag is not enough.

## Creating a patch

1. Edit files in `chromium/src`.
2. Export them, with paths relative to `chromium/src`:

   ```powershell
   scripts/export-patch.ps1 -Files components/foo/bar.cc, components/foo/bar.h -Name disable-foo
   ```

   The script assigns the next free number, includes new (untracked) files, and
   writes UTF-8 without BOM.
3. Commit the patch with a Conventional Commit, for example
   `feat(ui): add Lava tab strip patch`.

## Rules

- **Never edit a patch file by hand.** Hand edits drift from the checkout and
  break on the next apply. To change a patch, change the checkout, then
  regenerate it in place:

  ```powershell
  scripts/export-patch.ps1 -Files <same files> -Name <same-name> -Number <NNNN>
  ```

- Do not reorder or renumber existing patches. Add new patches at the end of
  the series, unless a dependency requires a specific position.
- Do not commit `chromium/`, `out/` or other build output.

## Applying the series

```powershell
scripts/apply-patches.ps1
```

Patches are applied with `git apply --3way` in sorted order. A patch that is
already applied (reverse check succeeds) is skipped, so the script is safe to
re-run. It stops at the first patch that fails, with a clear error. Because
`--3way` performs a merge, a conflicting patch leaves conflict markers and
unmerged index entries in the checkout: resolve the conflict in `chromium/src`,
regenerate the failing patch with `-Number`, and run the script again.

## Rebasing onto a new upstream tag

Cadence for 1.0: rebase on every Chromium security release that affects
Windows/Linux, and at least once per stable cycle (about every four weeks). Do
not let the base drift across multiple Chromium milestones without a written
reason in the release notes.

### Preconditions

- Work on a branch such as `feature/rebase-<chromium-version>`; the repository
  is clean and the previous release tag is known good.
- Record the old base from `chromium/src/chrome/VERSION` and the Cindra version
  from `version.json`.
- Back up any machine-local untracked toolchain files inside `chromium/src`
  that `gclient sync -D` would delete (see `docs/superpowers/notes/` and
  `CONTRIBUTING.md`); `scripts/sync.ps1` refuses unsafe dirty syncs for this
  reason.

### Procedure

1. Move `chromium/src` to the target upstream tag/commit, then run
   `scripts/sync.ps1` (or `gclient sync -D`) so `DEPS`-managed dependencies
   match. Confirm `chrome/VERSION` is the intended `MAJOR.MINOR.BUILD.PATCH`.
2. Ensure the Chromium checkout is clean at upstream `HEAD`, with no patches
   applied.
3. Run `scripts/verify-patches.ps1`. This applies the whole series in a
   temporary index against the new `HEAD` and lists the first conflicting
   patch without modifying files — useful even before `apply-patches.ps1`.
4. Run `scripts/apply-patches.ps1`. For each failing patch: resolve the
   conflict in `chromium/src`, regenerate that patch with
   `export-patch.ps1 -Files … -Name <same-name> -Number <NNNN>`, and continue
   with the next patch. Re-run `verify-patches.ps1` after every regeneration.
   When a patch becomes unnecessary upstream, remove its file and keep all
   other numbers unchanged (gaps are allowed).
5. Update `version.json` (Cindra SemVer and Chromium version), `docs/patches.md`,
   release notes and any version references covered by patch 0023. Rebuild the
   assets generated from overrides (`build-ntp-override.py`,
   `build-adblock-override.py --check`, branding export if affected).
6. Rebuild Windows (`scripts/build.ps1`; refresh PGO with `collect-pgo.ps1`
   after a Chromium base bump) and Linux (`scripts/build-linux.sh`), then
   package both.
7. Run the automated gates: `script-checks.ps1`, `ui-audit.ps1`,
   `accessibility-audit.mjs`, `ui-smoke.mjs` IT/EN, `compat-smoke.mjs`,
   `session-smoke.mjs`, `adblock-smoke.mjs`, `privacy-audit.mjs`,
   `updater-tests.ps1`, `release-gates-tests.ps1`, `installer-tests.ps1`,
   `verify-installer.ps1`, and re-run `script-checks.ps1` after packaging. Run
   the manual gates in
   `docs/extension-compat-checklist.md` and `docs/release-checklist.md`.
8. Record evidence under `docs/evidence/<date>-rebase-<version>/`: old/new
   Chromium version, patch series diff, test results, 20/50-tab benchmark and
   startup deltas against the previous base.
9. Commit the regenerated patches and docs on the rebase branch, open a PR
   through the usual Gitflow path, and only then tag the release.

### Rollback

The patch files in Git are the source of truth. If the rebase cannot be
completed safely inside the security window, stay on the previous base,
document the known Chromium security delta in the release notes, and ship only
reviewed fixes. Never commit conflict markers or unverified conflict
resolutions.

## Troubleshooting

- *"Chromium checkout not found"*: run `fetch chromium` (see README).
- *apply fails on a file that already has our change*: the checkout is not
  clean at upstream `HEAD`. Reset the affected files and re-run.
- *export reports "No changes found"*: the files have no diff against `HEAD`.
  Check the paths are relative to `chromium/src`.
