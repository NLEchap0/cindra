# Contributing to Cindra

Thanks for helping improve Cindra. Cindra is a Windows browser built as a
downstream of Chromium: our work lives in a versioned patch series, GN args,
Cindra-owned UI sources, scripts and docs. The Chromium checkout itself is
never committed.

## Ways to help

- **Bug reports and feature requests:** open an [issue](https://github.com/NLEchap0/cindra/issues).
  Include your Windows version (and display scaling if relevant), the Cindra
  and Chromium version from `chrome://version`, steps to reproduce, expected
  and actual behaviour, and screenshots or logs if they help.
- **Accessibility findings:** screen reader, High Contrast, keyboard-only,
  zoom and reflow reports are especially valuable. Attach the relevant test
  from `scripts/accessibility-audit.mjs` or a clear manual reproduction.
- **Testing:** run the check suite on real websites and report compatibility
  findings against [`docs/extension-compat-checklist.md`](docs/extension-compat-checklist.md).
- **Documentation and translations:** improvements to the English/Italian
  user guides and review of new tab/setup strings are welcome.

Please never paste secrets, API keys, certificates or personal browsing data
in issues or pull requests.

## Ground rules

- Work on `develop` (the default branch); create a topic branch for larger
  changes and open a pull request against `develop`.
- Use Conventional Commits in English (`feat(ui): ...`, `fix(tuning): ...`,
  `docs: ...`).
- Keep changes small and reviewable; one concern per patch (see
  [`docs/patches.md`](docs/patches.md)).
- Every user-visible change needs a verification step (test, audit, or
  evidence in `docs/evidence/`). Accessibility and UX rules are in
  [`docs/quality-standards.md`](docs/quality-standards.md).
- Never commit `chromium/`, `out/`, build artifacts, `.superpowers/`,
  credentials or personal profile data.

## Repository layout

- `src/patches/` - numbered, deterministic patch series applied to the
  Chromium checkout (`scripts/apply-patches.ps1`). One source file belongs to
  one patch; regenerate patches with `scripts/export-patch.ps1`.
- `src/args/` - GN args per build profile: `dev.gn`, `release.gn`,
  `pgogen.gn`, `pgouse.gn`.
- `src/overrides/` - Cindra-owned sources copied into the checkout and
  captured as patches:
  - `new_tab_page/` - Lava NTP HTML template, CSS and TypeScript; built into
    the checkout's `new_tab_page.html` by `scripts/build-ntp-override.py`.
  - `theme/` - Lava `ui::ColorProvider` mixer.
  - `adblock/` - bundled opt-in MV3 ad-block extension source, local rules
    seed list and reserved CRX key (the untracked `.key.pem` stays local);
    rebuilt with `python scripts/build-adblock-override.py`.
- `scripts/` - sync, patch apply/export, build, PGO collection, benchmarking,
  UI/accessibility audits, session/adblock/smoothness/compatibility smoke,
  installer/licence/release-metadata/feed/signing helpers, updater library and
  the script test suite.
- `version.json` - machine-readable Cindra release and Chromium base version
  (keep in sync with the version UI and release tags).
- `branding/` - Lava icons, wordmark, PNG exports and bundled OFL fonts.
- `tests/` - fixtures, including the MV3/DNR compatibility extension.
- `docs/` - design specs, architecture notes, release notes, checklists,
  analysis and evidence.
- `README.md` / `README.it.md` - user-facing documentation.

## Development setup (Windows x64)

Prerequisites on the reference machine:

- Windows 11 x64 (Windows 10 x64 is supported by Chromium).
- Visual Studio 18 with the Desktop C++ workload and ATL.
- Windows SDK `10.0.28000.0`.
- Python 3.11, Git, and standalone `gn.exe` / `ninja.exe` on `PATH`. The
  depot_tools wrappers need CIPD, which is unavailable on the reference
  machine; environment assembly and network workarounds are documented in
  `docs/superpowers/notes/m0-build-environment.md`.
- Node.js (the checkout also provides `third_party/node/win/node.exe`) for the
  `.mjs` smoke/audit scripts.

Fetch the Chromium checkout into `chromium/` (untracked):

```powershell
fetch chromium
gclient sync -D
gclient runhooks
```

Apply the Cindra patch series and build:

```powershell
scripts/apply-patches.ps1
scripts/build.ps1 -Config Dev        # or Release, PgoGen, PgoUse
```

The equivalent manual form from `chromium/src`:

```powershell
Copy-Item ..\..\src\args\<config>.gn out\<Config>\args.gn
gn gen out/<Config>
ninja -C out/<Config> chrome
```

Output: `chromium/src/out/<Config>/chrome.exe`. The executable name stays
`chrome.exe` for Chromium compatibility.

Close any running `out/<Config>/chrome.exe` before rebuilding; open browser
processes lock `chrome.dll` and snapshot files. Incremental builds relink with
ThinLTO and can take 10-20 minutes; avoid changing GN args or cleaning unless
necessary.

### PGO builds

`scripts/collect-pgo.ps1` runs the instrumented `out/PgoGen` build, merges raw
profiles into `out/pgo/profile.profdata`; `src/args/pgouse.gn` consumes it.
`llvm-profdata.exe` is fetched with:

```powershell
python tools/clang/scripts/update.py --package=coverage_tools
```

V8 builtins profiles are downloaded with:

```powershell
python v8/tools/builtins-pgo/download_profiles.py download
```

For UI override changes, run:

```powershell
python scripts/build-ntp-override.py --out chromium/src/chrome/browser/resources/new_tab_page/new_tab_page.html
```

The script prints the CSP `sha256-...` hash for the inline module; keep the
`script-src` hash in `new_tab_page_ui.cc` in sync (checked by
`scripts/tests/script-checks.ps1`). Edit `src/overrides/theme/` and copy the
mixer into `chromium/src/chrome/browser/ui/color/` before rebuilding patch
0016. Never edit generated patch files by hand; regenerate them after changing
the checkout:

```powershell
scripts/export-patch.ps1 -Files <paths relative to chromium/src> -Name <name> -Number <NNNN>
```

See [`docs/patches.md`](docs/patches.md) for applying, rebasing and
troubleshooting patches.

## Linux build (preview)

Cindra's build scripts are PowerShell-oriented on Windows; on Linux x64 use
the Bash wrapper after syncing the Chromium checkout and applying the patch
series (`apply-patches.ps1` under PowerShell 7, or `git apply` each patch in
`src/patches/` in order):

```bash
scripts/build-linux.sh --jobs 10
```

The script copies `src/args/linux-release.gn` into `out/LinuxRelease`, runs
`gn gen` and `ninja chrome chrome_sandbox` (the setuid sandbox helper is not
built by the `chrome` target alone), then calls `scripts/package-linux-installer.sh`
to produce in `dist/linux/`:

- `cindra_<version>+chromium.<base>_amd64.deb` (Debian/Ubuntu installer);
- `cindra-<version>-linux-x64.tar.gz` (portable tree with `install.sh`);
- `cindra-<version>-linux-x64.sha256`.

Linux requires Chromium's Linux clang/rust/sysroot dependencies, `gn`,
`ninja`, Node and the system libraries installed by
`build/install-build-deps.sh`. The prebuilt `cindra_adblock.crx` is installed
next to the binary under `extensions/` (`/usr/lib/cindra/extensions/` in the
`.deb`, `lib/extensions/` in the portable tree) so the Settings ad-block toggle
works the same as on Windows. The portable launcher resolves its own directory
both before and after running `install.sh`.

After packaging, validate the artifacts offline with:

```bash
scripts/tests/linux-package-checks.sh --out-dir dist/linux
```

It verifies checksums, `.deb` metadata/dependencies/setuid sandbox/CRX/icons,
portable archive layout, relocatable desktop entries and that both launchers
run from another working directory.

## Tests and checks

Run these before opening a pull request:

```powershell
powershell -File scripts/verify-patches.ps1           # patch hygiene + clean apply from HEAD (temp index)
powershell -File scripts/tests/script-checks.ps1      # scripts and patch integrity
powershell -File scripts/ui-audit.ps1 -CheckLavaUi # contrast, NTP contracts, built window
node scripts/accessibility-audit.mjs               # AX, contrast, focus, reflow, preferences
node scripts/ui-smoke.mjs --lang it                # Lava NTP and setup, IT
node scripts/ui-smoke.mjs --lang en                # Lava NTP and setup, EN
node scripts/compat-smoke.mjs                      # extensions/MV3/DNR/SW/storage/DevTools
node scripts/session-smoke.mjs                     # background trim keeps sessions
node scripts/adblock-smoke.mjs                     # opt-in bundled ad blocker + Settings toggle
node scripts/privacy-audit.mjs                     # NetLog host audit (no unexpected endpoints)
node scripts/smoothness-smoke.mjs --tabs 32        # tab-switch latency and scroll frames
powershell -File scripts/measure-baseline.ps1 -Urls <urls...> -Runs 3
node scripts/startup-metrics.mjs --urls <urls...>
powershell -File scripts/release-metadata.ps1      # dist/release-metadata.json
powershell -File scripts/verify-installer.ps1      # installer metadata/hashes (add -RequireSigned for release)
```

Optional installer integration (backs up/restores `HKCU\Software\Cindra`;
refuses to run if an installed Cindra already exists):

```powershell
powershell -File scripts/tests/installer-tests.ps1 -AllowSystemChange
```

Signing and release-feed scripts fail closed without a certificate and pinned
publisher thumbprint; see [`docs/release-checklist.md`](docs/release-checklist.md).
Never commit certificates, `.pem` keys or personal Chrome profiles.

Reports can be written with `--report <json>` / `--screenshots <dir>`.
Benchmark evidence goes under `docs/evidence/`; UI evidence goes under
`docs/evidence/ui-ux/`.

## Performance and accessibility expectations

- Memory changes must not sacrifice live page sessions. Background tabs stay
  alive and preserve DOM/JS/form state; do not enable automatic tab discarding
  by default.
- Measure memory with `scripts/measure-baseline.ps1` (private working set,
  private commit and total working set medians) and verify sessions with
  `scripts/session-smoke.mjs`.
- UI changes must keep WCAG 2.2 AA: 4.5:1 text contrast, 3:1 control/focus
  boundaries, visible focus, keyboard order, 24px minimum targets (44px for
  primary controls), reduced-motion/high-contrast/forced-colors support, and
  Italian/English coverage. See `docs/quality-standards.md` and
  `docs/superpowers/notes/2026-12-21-ui-ux-deep-analysis.md`.

## Releases

- Tags follow `v<CindraMajor>.<CindraMinor>.<CindraPatch>+chromium.<base>`
  (for example `v0.1.0+chromium.162.0.8223.0`).
- The release process is in [`docs/release-checklist.md`](docs/release-checklist.md).
- **Signed binaries are the goal; unsigned preview installers must be clearly
  labelled.** Installer and updater tooling exist and pass offline negative
  tests, but signing and the signed update cycle remain blocked on the
  Authenticode certificate. The 0.1.0 preview exposes an explicitly named
  `-unsigned` test installer with a published SHA-256 and warning; prefer
  building from source. Release notes live in
  [`docs/releases/`](docs/releases/).
- Record tests, benchmarks and compatibility evidence in `docs/evidence/`.

## Credits and license

Cindra is based on [The Chromium Projects](https://www.chromium.org/),
Copyright The Chromium Authors, under the BSD 3-Clause License. Cindra
changes are Copyright 2026 The Cindra Authors. See [`LICENSE`](LICENSE).
Bundled fonts (Instrument Sans, JetBrains Mono) are under the SIL Open Font
License in `branding/fonts/`. Cindra is not affiliated with or endorsed by
Google LLC.
