# Patch series

Cindra is a set of patches on top of an unmodified Chromium checkout. The
checkout lives in `chromium/src` and is never committed. Our changes live as
numbered patch files in `src/patches/`, which are versioned.

## Layout and numbering

- Files: `src/patches/NNNN-<name>.patch`, for example
  `0001-disable-sync-service.patch`.
- `NNNN` is a four-digit sequence starting at `0001`. Patches apply in sorted
  order, so the number is the order of application.
- `<name>` is short kebab-case (`[a-z0-9]+(-[a-z0-9]+)*`) and describes the
  concern, not the file.
- Patches are English-commented, like all code and docs in this repo. Comments
  added in C++ must explain behavior that the code does not show.

## Current series (2026-12-20)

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
| `0015-lava-new-tab-page` | Lava new tab page, first-run setup card, prefs and CSP |
| `0016-lava-color-mixer` | Lava palette applied via the Views colour pipeline |
| `0017-freeze-trim-working-set` | Periodically return hidden, loaded renderers' working sets to the OS (sessions stay alive) |
| `0018-omnibox-lava-border` | Always draw the Lava 3:1 omnibox outline and ember focus border |
| `0019-hide-ai-settings-page` | Hide the Settings AI page and AI controls after stripping AI features |
| `0020-cindra-adblock` | Bundle the opt-in MV3 ad-block CRX (`default_extensions`), pref-driven external loader, Settings → Privacy toggle, allowlisted pref and English strings |
| `0021-cindra-chrome-importer` | Windows Chrome profile importer: discovery, bookmarks, history, v10 passwords, search engines, homepage; copies DBs to temp, skips v20 |
| `0022-cindra-italian-strings` | Italian translations for the ad-block Settings toggle and Chrome import bookmark group |
| `0023-cindra-about-version` | Show Cindra `0.1.0` alongside Chromium `162.0.8223.0` on `chrome://version` and Settings → About |
| `0024-lava-native-polish` | Lava native geometry/typography/caption polish: 38px tab strip, 44px toolbar, 30px bookmark bar, 12px radii, 13px medium tab titles, rounded AA caption glyphs |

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

Run this every stable release (about every four weeks):

1. Update the checkout to the new tag (`scripts/sync.ps1` after changing
   `chromium/src` to the tag, or `git -C chromium/src fetch` and checkout the
   tag), then run `gclient sync -D`.
2. Make sure the checkout is clean at the new upstream `HEAD`, with no series
   patches applied. Stash or discard leftovers from the previous series first.
3. Run `scripts/apply-patches.ps1`.
4. For each failing patch: fix the conflict in `chromium/src`, then regenerate
   that patch with `export-patch.ps1 -Number <NNNN>`. Continue with the next
   patch by re-running `apply-patches.ps1`.
5. Build (`scripts/build.ps1`) and run the smoke tests.
6. Commit the regenerated patches on a `feature/rebase-<tag>` branch, then merge
   through the usual Gitflow path.

Patches that become unnecessary upstream are removed. Remove the file and
renumber nothing; gaps in the numbering are allowed.

## Troubleshooting

- *"Chromium checkout not found"*: run `fetch chromium` (see README).
- *apply fails on a file that already has our change*: the checkout is not
  clean at upstream `HEAD`. Reset the affected files and re-run.
- *export reports "No changes found"*: the files have no diff against `HEAD`.
  Check the paths are relative to `chromium/src`.
