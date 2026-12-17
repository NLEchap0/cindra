# M1 Branding Recon: vanilla Chromium with Cindra branding

Read-only recon of `chromium/src` (paths relative to `chromium/src`). Nothing under that directory was modified.

## Key finding

Cindra should build with the **non-branded** flavour (`is_chrome_branded = false`, the default). That path resolves to `chrome/app/theme/chromium/` and `chrome/app/chromium_strings.grd`. No GN arg or gclient variable overrides the product name, icons, or copyright. Changing branding therefore needs **source patches** to the Chromium branding inputs (the `BRANDING` file, the strings `.grd`, and the icons), plus a small GN patch if a separate `cindra` branding directory is wanted.

## Summary table

| # | Area | Primary file (relative to chromium/src) | Current value | Cindra target | Tool |
|---|------|------------------------------------------|---------------|---------------|------|
| 1 | Product full/short name, installer name, company, copyright, bundle id | `chrome/app/theme/chromium/BRANDING` | `PRODUCT_FULLNAME=Chromium`, `PRODUCT_SHORTNAME=Chromium`, `PRODUCT_INSTALLER_FULLNAME=Chromium Installer`, `COMPANY_FULLNAME=The Chromium Authors`, `COPYRIGHT=Copyright @LASTCHANGE_YEAR@ The Chromium Authors...`, `MAC_BUNDLE_ID=org.chromium.Chromium`, `MAC_CREATOR_CODE=Cr24` | e.g. `Cindra`, `Cindra`, `Cindra Installer`, `Cindra` company, `Copyright @LASTCHANGE_YEAR@ Cindra...`, `MAC_BUNDLE_ID=<cindra bundle id>` | Source patch |
| 2 | Localised product-name strings (EN source) | `chrome/app/chromium_strings.grd` lines ~296-300 (`IDS_PRODUCT_NAME`, `IDS_SHORT_PRODUCT_NAME`), ~311 (`IDS_PRODUCT_DESCRIPTION`, Windows only), ~514-525 (`IDS_ABOUT_VERSION_COMPANY_NAME`, `IDS_ABOUT_VERSION_COPYRIGHT`), ~2752 (`IDS_FRIENDLY_COMPANY_NAME`), ~1161 (`IDS_HELPER_NAME`) | "Chromium" text in each | "Cindra" text | Source patch |
| 3 | Translations of the above | `chrome/app/resources/chromium_strings_<lang>.xtb` (about 60 files, listed by `chrome/app/chromium_strings.grd` `<outputs>`/`<translations>` block, lines ~189-234) | Translated strings still contain "Chromium" | Retranslate or accept English fallback for M1 | Source patch or leave for later |
| 4 | Settings-page strings | `chrome/app/settings_chromium_strings.grdp` (for example, "About Chromium", "Relaunch Chromium?", "Updating Chromium") | "Chromium" | "Cindra" | Source patch |
| 5 | Default-browser and FRE strings | `chrome/app/chromium_strings.grd` lines ~609-884 (`IDS_DEFAULT_BROWSER_*`, `IDS_DEFAULT_BROWSER_INFOBAR_TEXT`, etc.), ~2620-2643 (`IDS_FRE_*DEFAULT_BROWSER*`) | Body text refers to "Chromium" | "Cindra" | Source patch |
| 6 | Full string count to review | `chrome/app/chromium_strings.grd` (about 780 lines containing "Chromium") | Mostly descriptions and body text | Review and rename only user-visible strings | Source patch |
| 7 | Branding GN flags | `build/config/chrome_build.gni` lines 12 (`is_chrome_branded = false`), 29 (`is_chrome_for_testing_branded = false`), 53 (`is_internal_chrome_branded`), 84-101 (`branding_path_component`, `branding_path_product`, `branding_file_path`) | Chromium branch | Keep `is_chrome_branded = false`; optionally add a `cindra` branch | GN arg for flags; source patch for new branch |
| 8 | BRANDING file reader | `build/util/branding.gni` (uses `version.py` to read the BRANDING file into `chrome_product_full_name`, `chrome_product_short_name`, `chrome_product_installer_full_name`, `chrome_product_installer_short_name`, `chrome_mac_bundle_id`, `chrome_mac_creator_code`, `chrome_mac_team_id`) | Derived from #1 | Derived from #1 | No change needed |
| 9 | Strings GRD selection | `chrome/app/BUILD.gn` line 157 (`source = "${branding_path_product}_strings.grd"`) | `chromium_strings.grd` | `chromium_strings.grd` (edit in place) or a new `cindra_strings.grd` | Source patch |
| 10 | Executable name (Win/Linux) | `chrome/common/chrome_constants.cc` lines 35-37, 45-59, 75-79 (`FPL("chrome.exe")`, `FPL("chrome")`) | `chrome.exe` / `chrome` | Decide: keep `chrome.exe` or rename to `cindra.exe` | Source patch |
| 11 | Output name (executable, bundle) | `chrome/BUILD.gn` line 588 (`output_name = chrome_product_full_name`), lines 514-515 (`chrome_helper_name`, `chrome_framework_name`), 666, 809, 1549, 1632 | Derived from `chrome_product_full_name` | Follows #1 | Derived from #1 |
| 12 | Mac app/helper/framework Info.plists | `chrome/app/app-Info.plist`, `chrome/app/helper-Info.plist`, `chrome/app/framework-Info.plist`, `chrome/app/helper-alerts-Info.plist`, `chrome/app/helper-alerts-InfoPlist.strings`, `chrome/app/app-entitlements.plist` | Placeholders filled from BRANDING | Follows #1; check bundle identifiers | Source patch if literal values are hard-coded |
| 13 | Mac executable constant | `chrome/common/chrome_constants.cc` lines 69-70 (`kChromiumBrowserProcessExecutablePath = "Chromium.app/Contents/MacOS/Chromium"`) | Chromium | Cindra | Source patch |
| 14 | User data dir, Windows | `chrome/common/chrome_paths_win.cc` line 40 (`product_dir_name = "Chromium"`) | `%LOCALAPPDATA%\Chromium\User Data` | `Cindra` | Source patch |
| 15 | User data dir, Linux | `chrome/common/chrome_paths_linux.cc` line 99 (`data_dir_basename = "chromium"`), comments at lines 69, 79 | `~/.config/chromium` | `cindra` | Source patch |
| 16 | User data dir, Mac | `chrome/common/chrome_paths_mac.mm` (default user data dir logic, not yet traced line by line) | "Chromium" under Application Support | `Cindra` | Source patch (verify line numbers before editing) |
| 17 | Mac native-messaging and Linux extension paths | `chrome/common/chrome_paths.cc` lines 75 (`/usr/share/chromium/extensions`), 485 (`/Library/Application Support/Chromium/NativeMessagingHosts`), 496 (`/etc/chromium/native-messaging-hosts`) | Chromium paths | Cindra paths | Source patch |
| 18 | Windows install registry and app identity | `chrome/install_static/install_modes.h` (comments lines 5-10, 48 include `chromium_install_modes.h`, 58-59 `Software\Chromium`), `chrome/install_static/chromium_install_modes.h` (exists; the `.cc` referenced by the build is not in this checkout), `chrome/install_static/install_util.cc` line 626 (`*product_name = L"Chrome"`), line 651 (`#if BUILDFLAG(GOOGLE_CHROME_BRANDING)`) | Chromium install modes | Cindra install modes and product name | Source patch; the GN flag `is_chrome_branded` stays false |
| 19 | Windows exe icon and version | `chrome/app/chrome_exe.rc` line 59 (`IDR_MAINFRAME ICON "theme\\chromium\\win\\chromium.ico"`), `chrome/app/chrome_exe.ver`, `chrome/app/chrome_dll.ver`, `chrome/app/chrome_dll.rc`, `chrome/app/chrome_version.rc.version` | Chromium icon, company, product strings | Cindra icon and strings | Source patch |
| 20 | Windows icon file | `chrome/app/theme/chromium/win/chromium.ico` | Chromium logo | Cindra `.ico` | Source asset replacement |
| 21 | Windows tile logos | `chrome/app/theme/chromium/win/tiles/Logo.png`, `SmallLogo.png` (referenced at `chrome/BUILD.gn` lines 1764-1765) | Chromium | Cindra | Asset replacement |
| 22 | Mac icon and Assets | `chrome/app/theme/chromium/mac/app.icns`, `chrome/app/theme/chromium/mac/Assets.car` (referenced at `chrome/BUILD.gn` lines 745, 750) | Chromium | Cindra | Asset replacement |
| 23 | Linux and product logos | `chrome/app/theme/chromium/product_logo_*.png`, `chrome/app/theme/chromium/linux/product_logo_256.png`, `chrome/app/theme/default_100_percent/chromium/` (for example `product_logo_16.png`, `product_logo_32.png`, `product_logo_name_22.png`) | Chromium logo | Cindra logo | Asset replacement |
| 24 | Vector product logo source | `chrome/app/theme/chromium/product_logo.svg`, `chrome/app/theme/chromium/product_logo.ai` | Chromium | Cindra source | Asset replacement |
| 25 | Theme resources | `chrome/app/theme/chromium/theme_resources.grd` (if present in this layout), `chrome/app/theme/chromium/chrome_unscaled_resources.grd`, `chrome/app/theme/chromium/webui_theme_resources.grd`, `chrome/app/theme/BUILD.gn` | Chromium resource list | Cindra overrides where needed | Source patch |
| 26 | Installer `.ico` | `chrome/installer/mini_installer/mini_installer.ico`, `chrome/installer/mini_installer/mini_installer.rc` | Chromium-style installer icon and resources | Cindra | Asset replacement and source patch |
| 27 | Mini installer GN | `chrome/installer/mini_installer/BUILD.gn` line 177 (`--distribution=_${branding_path_product}`) | `_chromium` | `_cindra` or stay `_chromium` | Source patch |
| 28 | Setup and installer GN | `chrome/installer/setup/BUILD.gn` (branding inputs), `chrome/installer/BUILD.gn`, `chrome/installer/linux/BUILD.gn` lines 348-421 (`branding_dir`, `branding_dir_100`, product_logo copies), `chrome/installer/mac/BUILD.gn` lines 15-239 (`is_chrome_branded` gates, `IS_CHROME_BRANDED` env, signing) | Chromium branding | Cindra | Source patch |
| 29 | Windows installer and tools | `chrome/tools/build/win/FILES.cfg`, `chrome/tools/build/win/create_installer_archive.py`, `chrome/tools/build/win/makecab.py`, `chrome/tools/build/win/resedit.py` | Chromium file names and product paths | Cindra names | Source patch (inspect before editing) |
| 30 | Crash reporter client | `chrome/app/chrome_crash_reporter_client.cc`, `chrome/app/chrome_crash_reporter_client_win.cc`, `chrome/app/chrome_crash_reporter_client_mac.mm`, `chrome/app/chrome_crash_reporter_client_win.h` | Chromium-named dumps and crash keys | Cindra product name | Source patch |
| 31 | Crashpad handler naming | `chrome/BUILD.gn` line 320-322 (`chrome_crashpad_handler_named_as_so`), `components/crash/core/app/BUILD.gn` | Chromium | Cindra | Source patch |
| 32 | Chromium-specific paths and bundle names (Mac) | `chrome/BUILD.gn` lines 1549, 1632, 1675 (dSYM and app name), `chrome/installer/mac/BUILD.gn` line 27 (`$chrome_product_full_name Packaging`) | Derived | Follows #1 | Derived from #1 |
| 33 | Mac `CHROMIUM_FULL_NAME` substitution | `chrome/BUILD.gn` line 1037 (`substitutions = [ "CHROMIUM_FULL_NAME=$chrome_product_full_name" ]`) | Derived | Follows #1 | Derived from #1 |
| 34 | Chrome Resources GN | `chrome/app/resources/BUILD.gn` line 26 (`if (is_chrome_branded)`), `chrome/chrome_paks.gni` | Chromium | Cindra | Source patch if the branded branch is needed |
| 35 | Google Update / branded-only logic | `chrome/install_static/BUILD.gn` lines 11, 53 (`is_chrome_branded`), `chrome/installer/linux/BUILD.gn` 107, 271, 332, 387 | Gated on `is_chrome_branded`, so off for Cindra | Keep off | No change |
| 36 | Google-branded copies (ignore) | `chrome/app/google_chrome_strings.grd`, `chrome/app/settings_google_chrome_strings.grdp`, `chrome/app/theme/google_chrome/` (not present as `BRANDING` in this checkout) | Not used when `is_chrome_branded = false` | Ignore | None |
| 37 | Gclient custom vars | none in this checkout. No `.gclient` in `chromium/src` or `E:\Repositories\cindra`. | n/a | n/a | None; GN args are the only supported switch |

## Area 1: Product names, company, copyright, bundle id

**File:** `chrome/app/theme/chromium/BRANDING`

Defines `COMPANY_FULLNAME`, `COMPANY_SHORTNAME`, `PRODUCT_FULLNAME`, `PRODUCT_SHORTNAME`, `PRODUCT_INSTALLER_FULLNAME`, `PRODUCT_INSTALLER_SHORTNAME`, `COPYRIGHT` (with `@LASTCHANGE_YEAR@`), `MAC_BUNDLE_ID`, `MAC_CREATOR_CODE`, `MAC_TEAM_ID`.

Cindra change: replace values. This is the single source of truth for the GN variables in `build/util/branding.gni` and for the mac plist substitutions.

Tool: source patch.

## Area 2: Localised English product strings

**File:** `chrome/app/chromium_strings.grd`

- Lines ~296-300: `IDS_PRODUCT_NAME` and `IDS_SHORT_PRODUCT_NAME` in the `<else>` branch of `_is_chrome_for_testing_branded`. Value "Chromium".
- Line ~311: `IDS_PRODUCT_DESCRIPTION` (Windows only). Body text starts "Chromium is a web browser...".
- Lines ~514-525: `IDS_ABOUT_VERSION_COMPANY_NAME` and `IDS_ABOUT_VERSION_COPYRIGHT`.
- Line ~1161: `IDS_HELPER_NAME`.
- Line ~2752: `IDS_FRIENDLY_COMPANY_NAME`.
- Lines ~609-884: default-browser strings (`IDS_DEFAULT_BROWSER_*`).
- Lines ~2620-2643: FRE default-browser titles and subtitles.

Note: the grd file contains about 780 occurrences of "Chromium". Rename only user-facing text; leave code comments and descriptions alone.

Tool: source patch.

## Area 3: Translations

**Files:** `chrome/app/resources/chromium_strings_<lang>.xtb` (about 60 files, referenced by the `<translations>` block of `chromium_strings.grd`).

Translated strings still say "Chromium" until retranslated. For M1, accept English fallback or accept the risk of mixed branding in non-English locales. Flag this for the user.

## Area 4: Settings strings

**File:** `chrome/app/settings_chromium_strings.grdp`

Contains "About Chromium", "Relaunch Chromium?", "Updating Chromium" and similar. Include it in the edit alongside `chromium_strings.grd`.

## Area 5: Default-browser and first-run strings

**File:** `chrome/app/chromium_strings.grd` (see Area 2 line ranges).

Covers the default-browser prompt, infobar, FRE, and "Set as default" flows.

## Area 6: Branding GN flags

**File:** `build/config/chrome_build.gni`

- Line 12: `is_chrome_branded = false`.
- Line 29: `is_chrome_for_testing_branded = false`.
- Line 53: `is_internal_chrome_branded = enable_src_internal && is_chrome_branded`.
- Lines 84-101: `branding_path_component` and `branding_path_product` are chosen as `chromium` (default), `google_chrome`, or `google_chrome/google_chrome_for_testing`. `branding_file_path = "//chrome/app/theme/$branding_path_component/BRANDING"`.
- Line 106: `enable_builtin_search_provider_assets = is_internal_chrome_branded`.

No GN arg sets the product name directly. Setting `is_chrome_branded = false` (already the default) keeps the open-source branch. A dedicated `cindra` branch would need a source patch in the `if/else` chain at lines 84-96, plus `chrome/app/cindra_strings.grd` (or edit `chromium_strings.grd` in place to avoid that).

Tool: GN arg for the flags, source patch for any new branch.

## Area 7: BRANDING reader

**File:** `build/util/branding.gni`

Runs `version.py` on `branding_file_path` and exposes `chrome_product_full_name`, `chrome_product_short_name`, `chrome_product_installer_full_name`, `chrome_product_installer_short_name`, `chrome_mac_bundle_id`, `chrome_mac_creator_code`, `chrome_mac_team_id`. Helper script: `build/util/version.py`.

No change needed if Area 1 is patched.

## Area 8: Strings GRD selection

**File:** `chrome/app/BUILD.gn` line 157: `source = "${branding_path_product}_strings.grd"`.

With `branding_path_product = "chromium"`, this resolves to `chrome/app/chromium_strings.grd`. Changing the branch in Area 6 would change this too.

## Area 9: Executable and output names

**File:** `chrome/common/chrome_constants.cc`

- Lines 35-37, 45-59: `FPL("chrome.exe")` and `FPL("chrome")` for browser and helper process names.
- Lines 69-70: `kChromiumBrowserProcessExecutablePath = "Chromium.app/Contents/MacOS/Chromium"`.
- Lines 75-79: `kBrowserProcessExecutablePath` and `kHelperProcessExecutablePath`.

Decision needed: keep `chrome.exe` (smaller patch, matches upstream expectations for some tools) or rename to `cindra.exe`. Renaming also requires updating `chrome/installer/` and `chrome/tools/build/win/FILES.cfg` references.

**File:** `chrome/BUILD.gn` line 588: `output_name = chrome_product_full_name` (derived from Area 1). Lines 514-515 define `chrome_helper_name` and `chrome_framework_name` from the product name.

Tool: source patch for the C++ constants. The GN output name follows automatically from Area 1.

## Area 10: User data directory

- **Windows:** `chrome/common/chrome_paths_win.cc` lines 35-40. `product_dir_name = "Chromium"` (the non-branded branch). Resolves to `%LOCALAPPDATA%\Chromium\User Data`. Change to `Cindra`.
- **Linux:** `chrome/common/chrome_paths_linux.cc` line 99: `std::string data_dir_basename = "chromium";`. Comments at lines 69 and 79 describe the naming rule. Resolves to `~/.config/chromium`. Change to `cindra`.
- **Mac:** `chrome/common/chrome_paths_mac.mm` contains the default user-data logic. Line numbers were not traced in this pass; confirm before editing.
- **Install-mode registry keys (Windows):** `chrome/install_static/install_modes.h` lines 58-59 describe `Software\Chromium`. The concrete mode definitions are in `chrome/install_static/chromium_install_modes.h`. The `.cc` file referenced by `install_modes.h` is not in this checkout; search for the symbols before editing.

Tool: source patch. Changing these names moves user data directories, so the M1 notes should say that existing Chromium profiles will not migrate.

## Area 11: Mac bundle and plist

**Files:** `chrome/app/app-Info.plist`, `chrome/app/helper-Info.plist`, `chrome/app/framework-Info.plist`, `chrome/app/helper-alerts-Info.plist`, `chrome/app/helper-alerts-InfoPlist.strings`, `chrome/app/app-entitlements.plist`, `chrome/app/helper-gpu-entitlements.plist`, `chrome/app/helper-renderer-entitlements.plist`.

Values such as `CFBundleName` and `CFBundleIdentifier` come from `chrome_product_full_name` and `chrome_mac_bundle_id` (Area 1) through `chrome/BUILD.gn`. Check the plist files for any literal "Chromium" that is not substituted.

Mac bundle id source: `chrome/BUILD.gn` near lines 1037, 1549, 1632, 1675. `chrome/installer/mac/BUILD.gn` line 27 uses `$chrome_product_full_name Packaging`.

## Area 12: Icons and theme assets

| Asset | Path (relative to chromium/src) | Used by |
|-------|--------------------------------|---------|
| Windows app icon | `chrome/app/theme/chromium/win/chromium.ico` | `chrome/app/chrome_exe.rc` line 59 (`IDR_MAINFRAME`) |
| Windows tiles | `chrome/app/theme/chromium/win/tiles/Logo.png`, `SmallLogo.png` | `chrome/BUILD.gn` lines 1764-1765 |
| Mac app icon | `chrome/app/theme/chromium/mac/app.icns` | `chrome/BUILD.gn` line 745 |
| Mac Assets | `chrome/app/theme/chromium/mac/Assets.car` | `chrome/BUILD.gn` line 750 |
| Linux 48px logo | `chrome/app/theme/chromium/linux/product_logo_48.png` (also `_256.png`, `_128.png`, `_24.png`, `_64.png`) | `chrome/BUILD.gn` line 2088; installer copies at `chrome/installer/linux/BUILD.gn` 414-421 |
| 100% scale logos | `chrome/app/theme/default_100_percent/chromium/linux/product_logo_16.png`, `product_logo_32.png` | `chrome/installer/linux/BUILD.gn` 420-421 |
| Product logo sources | `chrome/app/theme/chromium/product_logo.svg`, `product_logo.ai`, `product_logo_animation.svg` | Asset source for regeneration |
| Mini installer icon | `chrome/installer/mini_installer/mini_installer.ico` | `chrome/installer/mini_installer/mini_installer.rc` |
| Theme resource lists | `chrome/app/theme/chromium/chrome_unscaled_resources.grd`, `chrome/app/theme/chromium/webui_theme_resources.grd`, `chrome/app/theme/BUILD.gn` | Resource packing |

Missing or not present in this checkout (do not expect them):
- `chrome/app/theme/chromium/win/chromium_sxs.ico`
- `chrome/app/theme/chromium/product_logo.ico`
- `chrome/app/theme/chromium/product_logo_name_22.png` (exists under `default_100_percent/chromium/`, not at the top of `theme/chromium/`)
- `chrome/app/theme/google_chrome/win/chrome.ico` and `chrome/app/theme/google_chrome/BRANDING` (absent; not needed for Chromium branding)

Tool: asset replacement (same file names keep the build untouched).

## Area 13: Windows executable resources and version info

- `chrome/app/chrome_exe.rc` line 59: `IDR_MAINFRAME ICON "theme\\chromium\\win\\chromium.ico"`. Lines 46-73 are the branded alternatives.
- `chrome/app/chrome_exe.ver`, `chrome/app/chrome_dll.ver`, `chrome/app/chrome_dll.rc`, `chrome/app/chrome_version.rc.version`: `CompanyName`, `ProductName`, `LegalCopyright`, `FileDescription`. These take values from the BRANDING file via GN.
- `chrome/installer/mini_installer/mini_installer.rc` and `mini_installer_exe_version.rc.version`.

Tool: source patch for the `.rc` and `.ver` files if they hard-code strings; asset replacement for the `.ico`.

## Area 14: Installer

- `chrome/installer/mini_installer/BUILD.gn` line 177: `--distribution=_${branding_path_product}`. Passes the distribution tag to the mini installer. Keep `_chromium` or change to `_cindra` (requires a matching source change in `chrome/installer/mini_installer/`).
- `chrome/installer/setup/BUILD.gn`: setup branding inputs.
- `chrome/installer/linux/BUILD.gn` lines 107, 271, 332, 387 are gated on `is_chrome_branded` (off for Cindra). Lines 348-421 choose `branding_dir` and copy logos.
- `chrome/installer/mac/BUILD.gn` lines 15-239: `is_chrome_branded` gates, `IS_CHROME_BRANDED` env var (lines 81-101), and `rebranding_test.py` (line 222). Signing and notarisation are branded-only.
- `chrome/tools/build/win/FILES.cfg`, `create_installer_archive.py`, `makecab.py`, `resedit.py`: Windows packaging. Inspect for hard-coded `chrome.exe` / `Chromium` before editing.

Tool: source patch and asset replacement.

## Area 15: Crash reporter

- `chrome/app/chrome_crash_reporter_client.cc`, `chrome/app/chrome_crash_reporter_client_win.cc`, `chrome/app/chrome_crash_reporter_client_mac.mm`, `chrome/app/chrome_crash_reporter_client_win.h`: crash-client product name and dump directory.
- `chrome/BUILD.gn` lines 320-322: `chrome_crashpad_handler_named_as_so` (handler named after the product).
- `components/crash/core/app/BUILD.gn`: crash-handler build rules, gated on `branding_buildflags`.

Tool: source patch.

## Area 16: Taskbar, app name, and default-browser prompt

- Windows taskbar identity: `chrome/install_static/install_util.cc` line 626 (`*product_name = L"Chrome"`). Window-class and AppUserModelID names derive from install modes (Area 10).
- Default-browser prompt: strings in Area 5. Code path is in `chrome/installer/util/shell_util.cc` (present in this checkout; not traced line by line in this pass).
- Setup strings: `chrome/installer/setup/setup_main.cc` (present).

Tool: source patch.

## Area 17: GN args and custom vars

- **Existing GN args for branding:** `is_chrome_branded` (default false), `is_chrome_for_testing_branded`, `is_internal_chrome_branded` (derived), `enable_builtin_search_provider_assets` (derived), `use_stable_package_name` (Android only).
- **Search results:** grep for `chrome_branding` returned no matches in `.gn`/`.gni` files under `build/` or `chrome/`. The only hits are in `build/config/chrome_build.gni`, `build/config/features.gni` (proprietary codecs), and the BUILD files listed above.
- **Gclient custom vars:** none found. `.gclient` is absent from `chromium/src` and the cindra root.

Recommended M1 GN args: keep `is_chrome_branded = false` and `is_chrome_for_testing_branded = false`. Put product-name changes in source, not GN args.

## Risks and notes

1. Changing the user data directory name means existing Chromium profiles will not be found. This is intentional for a new brand but needs a note in M1.
2. Translated `.xtb` files still say "Chromium" until retranslated.
3. Renaming `chrome.exe` affects installer tooling; keep the name unless there is a clear reason to change it.
4. Some of the Windows and Mac installer details above were not traced line by line. They are marked "not traced" and must be checked before the patch is written.
