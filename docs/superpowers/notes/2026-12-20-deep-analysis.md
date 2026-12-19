# Cindra deep analysis - requirements, current state, performance and optimisations

Date: 2026-12-20. Inputs: full repo audit (specs, plans, notes, patches, scripts,
ledger, git history), Chromium checkout recon (PGO, GN args, tuning levers),
web research (Chromium docs, issues, downstream projects), and the M2-M4
measurements. Read-only analysis: no product code was changed for this note.

## 0. Executive summary

What is solid:
- The environment works: Chromium 162 (`162.0.8223.0`, `03d90ed006`) builds
  in `out/Dev`, `out/Release` (official + ThinLTO) and `out/PgoGen`
  (instrumented, link of `chrome.dll` in progress). Build recipes are documented.
- The unbranded Chromium path is the right base: no Chrome updater, no branded
  Google services, Web Store and component-updater endpoints intact.
- `out/Release` is a real official-style build. The 10-tab RAM improvement
  (1206 MB vs 1801 MB Chrome, -33%) is promising, but see section 2 before
  quoting it as a target win.

What is missing or wrong (ordered by impact):
1. **Lava UI: 0% implemented.** No native Views theming, no NTP, no first-run
   setup. Only docs, mockups and bundled fonts exist.
2. **Compatibility was never verified.** Zero checklist rows run, no
   `docs/evidence/`, and the checklist itself has wrong assumptions
   (`cindra://`, `cindra.exe`).
3. **Import from Chrome does not exist in Chromium 162.** The importer covers
   Edge, Firefox, Safari and IE only. This first-release requirement needs a
   new importer (or re-enabling a branded one); it is not a test task.
4. **Benchmark validity.** Startup is measured to window-handle appearance
   (not "first usable page"), RAM sums working sets (double counts shared
   pages), only 10 tabs were tested (target is 20), no smoothness metric, the
   "medians" are averages, and Chrome is 159.0.8154.112 while Cindra is
   Chromium 162 - different versions.
5. **M2 stripping is less than half done.** Missing: sign-in, metrics/UKM
   structural removal, Translate, optimisation guide/AI, crashpad
   minimalisation, full prerender/prefetch defaults, startup leanness.
   Patch 0008's variations switch is dead code in an unbranded build.
6. **Branding is partial.** 778 `Chromium` strings remain in
   `chromium_strings.grd`, 143 in `settings_chromium_strings.grdp`, all 81
   `chromium_strings_*.xtb` translations (Italian included) still say
   Chromium; Logo.png/SmallLogo.png/mini_installer.ico are still Chromium;
   ProgIDs and default-browser registration still say Chromium; the spec says
   `cindra.exe` while the build and M1 plan use `chrome.exe`.
7. **Patch series is not deterministically re-applicable.** Patches 0001 and
   0002 are CRLF (`0002` fails `git apply --check --reverse` against its LF
   target), so `scripts/apply-patches.ps1` throws on patch 0002; `0001`
   converted 10 `.ts` files to CRLF in the checkout.
8. **Repo hygiene.** `src/args/pgogen.gn` is untracked; README still says
   "Status: M0"; no `LICENSE`; plans/ledger stale; no M3 plan; Gitflow
   branches never used; several script-review findings still open.
9. **M5 untouched** except the plan. Installer, LICENSE/credits, release
   versioning and updater are not started; signing is externally blocked on a
   certificate.
10. **Upstream cadence changed.** Chrome ships Stable every 2 weeks since
    Chrome 153 (Sep 2026); the spec/plan "rebase every 4 weeks" is obsolete,
    and the checkout is trunk (162) rather than a stable tag.

## 1. Requirement coverage matrix

Legend: Done = implemented in Cindra patches/args and evidenced; Done* =
upstream Chromium feature untouched but never tested on Cindra; Partial;
Not started; Blocked.

### 1.1 Chrome compatibility and core browser features

| Requirement (spec) | Status | Evidence / gap |
|---|---|---|
| Full Chrome compatibility: extensions incl. Web Store, DevTools, inspect | Partial | `chrome` target built; no patch removes extensions/DevTools; endpoints `extensions/common/extension_urls.cc:63-67` intact. Zero checklist rows run; no evidence dir. |
| Extensions install/update, MV3, DNR, native messaging | Partial | Code untouched; no execution of EXT/MV3/DNR/NM/ID/SYNC checks. `chrome.identity`, GCM, storage.sync untested. |
| DevTools, inspect, `chrome://inspect` | Done* | Unchanged upstream; DT-1..DT-13 never run. |
| Import from Chrome (bookmarks, history, passwords, settings) | **Not started** | No Chrome importer in this tree: `components/user_data_importer/common/importer_type.h:15-31` has IE/Firefox/Safari/Bookmarks/Edge only; `chrome/browser/importer/importer_list.cc` detects IE/Edge (Edge FAVORITES only), Firefox, Safari. No `ChromeImporter` symbol anywhere. PM-1..PM-9 will fail. |
| Sandbox, site isolation, Safe Browsing kept | Done* | No patch touches them; SB endpoints kept (`sb_protocol_manager_util.cc:42-43`). No verification. |
| Keep Web Store + component updates + Google search only | Done* | URLs intact (`extension_urls.cc:63-67`, `component_updater_url_constants.cc:18`); default search falls back to `google.id` (`template_url_prepopulate_data.cc:291-296`). No network-level verification. |
| Bookmarks, history, downloads, incognito, passwords/autofill, PDF/print | Done* | Upstream untouched; no Cindra test/evidence. |
| Google default search | Done* | Fallback `google.id`; verify on fresh profile (PM-5). |
| First-run import entry point | Not started | `src/overrides/` empty; no first-run patch. |

### 1.2 Performance targets and measurement

| Requirement | Status | Evidence / gap |
|---|---|---|
| -30% RAM at 20 tabs | Partial | M3: 10 tabs +7% vs Chrome (1934 vs 1801 MB). M4 ThinLTO: 10 tabs -33% (1206 vs 1801 MB). 20/50 tabs never measured; working-set sum double counts; 3-run averages mislabeled medians; no Cindra raw logs stored. |
| Cold startup faster than Chrome | Not met | M3 489 ms vs Chrome 391 ms; M4 Release 600 ms (468-782) vs 391 ms. Metric is time to `MainWindowHandle`, not first usable page; no cold/warm split; PGO not yet applied. |
| Smoothness / frame drops / responsiveness 30+ tabs | Not started | No harness, no trace, no metric. |
| is_official_build + ThinLTO + PGO on our usage | Partial | `release.gn` committed and built; `pgogen.gn` untracked; `out/PgoGen` linking at 99.6%; no `pgouse.gn`, no profile, no PGO measurement. |
| Process model tuning, aggressive configurable discarding, freezing, BFCache tuning, GPU | Partial | Only patch 0010 (Memory Saver default enabled, effect unmeasured with real tabs). Nothing else. |
| Startup leanness (lazy services) | Partial | Only background mode off, prewarm off; M2 Task 6 not started. |
| Spec-conformant harness (10/20/50 tabs, cold+warm, frame drops, compat suite) | Partial | `measure-baseline.ps1` only startup-to-window + working-set sum, 10 tabs. |

### 1.3 Lava UI component inventory

All **Not started** in the product (`src/overrides/` has `.gitkeep` only; no UI
patch; no UI milestone plan). Mockups exist in `docs/ui-exploration/`
(`lava-components.html`, `options/18-lava.html`), fonts in `branding/fonts/`.

| Component | Status |
|---|---|
| Window frame / caption buttons / draggable regions | Not started |
| Tab strip (active/inactive/hover/close/+/overflow) | Not started |
| Toolbar (nav buttons, omnibox, extensions area, avatar, menu) | Not started |
| Omnibox states (idle/focus/typing/security/chip) | Not started |
| Bookmarks bar | Not started |
| New tab page (wordmark, search, tiles, footer) | Not started |
| Menus (app, context, tab) | Not started |
| Find bar | Not started |
| Bubbles (downloads, permissions, profile) | Not started |
| First-run setup (default browser, ad blocker toggle off, import entry) | Not started |
| Dialogs (settings stay Chromium, light restyle deferred) | Deferred |
| Tokens/type/icons/states in product | Not started (docs/mockups only; mockups import remote Google Fonts despite "bundle, no network" rule) |

### 1.4 Branding, localisation, defaults, first-release features

| Requirement | Status | Evidence / gap |
|---|---|---|
| Product name / branding strings | Partial | Patch 0005 changes BRANDING + 4 strings; 778 `Chromium` in `chromium_strings.grd`, 143 in `settings_chromium_strings.grdp`, 81/81 `.xtb` files untouched (IT examples `chromium_strings_it.xtb:21,117,214,265,297,403`). Italian title claim in ledger needs re-check with `--lang=it`. |
| Icons | Partial | Patch 0004 replaces only `win/chromium.ico`. `win/tiles/Logo.png`, `SmallLogo.png`, `product_logo_48.png`, `installer/mini_installer/mini_installer.ico` still Chromium; `favicon.ico` not wired. |
| Own user data dir / install paths | Done (dir), Partial (identity) | Patch 0003 sets `kProductPathName=Cindra`, `base_app_name/id=Cindra`; verified `%LOCALAPPDATA%\Cindra\User Data`. Still Chromium: `kSafeBrowsingName="chromium"`, `browser_prog_id_prefix="ChromiumHTM"`, `browser_prog_id_description`, PDF ProgIDs, `install_util.cc:626` fallback `"Chrome"`. |
| Executable name `cindra.exe` | Contradiction | Spec line 72 and checklist line 16 say `cindra.exe`; M1 plan explicitly kept `chrome.exe`; build outputs `chrome.exe`. Resolve in spec/docs or implement rename (touches installer, native messaging, helper paths). |
| Italian + English UI following system locale | Partial | Locale paks built (`it.pak`); Cindra strings EN-only, IT xtb still Chromium -> mixed-language UI; M1 plan accepted mixed branding, contradicting spec/quality standard. |
| Widevine downloadable, streaming works | Partial / unverified | `enable_widevine=true`, component installer present, no bundled CDM (expected). No download/playback test. Non-branded build has `enable_cdm_host_verification=false` and `enable_cdm_storage_id=false` (`media_options.gni:285-292`) - streaming compatibility risk, needs testing. Widevine LICENSE/approval text must be handled in M5. |
| Ad blocker included, off by default, first-run toggle | Not started | Only textual mentions in spec; no code, pref, bundled extension, patch or first-run UI. |

### 1.5 Removal / tuning list

| Item | Status | Evidence / gap |
|---|---|---|
| Remove sync | Partial | Patch 0008 appends `syncer::kDisableSync`; code remains; SYNC-1..4 not run. |
| Remove sign-in | Not started | No patch; sign-in allowed by default; profile/account UI remains. |
| Remove GCM | Partial | Patch 0009 early-returns in `BrowserProcessImpl::CreateGCMDriver()`; comment about WNS is inaccurate: Web Push uses the profile-level GCM driver created in `components/gcm_driver/gcm_profile_service.cc:55`, so Web Push should survive, but `chrome.gcm`, Push API and browser-level `gcm_driver()` callers are untested. |
| Remove Google updater / own updater | Done* (Chrome updater absent in unbranded build), own updater not started | `enable_updater = is_chrome_branded`; no `updater.exe` in out dirs. M5 updater design/implementation absent. |
| Remove metrics/UKM | Partial | Fresh-profile metrics off only because no registry consent (`google_update_settings_win.cc`); UMA/UKM code intact; `ChromeMetricsServiceClient` can create `UkmService` if `kUkmFeature` enabled; no patch in `components/metrics`/`components/ukm`; no network proof. |
| Remove server-driven field trials, freeze local config | Done by upstream default; patch 0008 part dead | `variations_service.cc:319-335` checks `IsFetchingEnabled()` and returns false for non-`GOOGLE_CHROME_BRANDING`; `kDisableVariationsSeedFetch` is checked only inside the branded branch -> appended switch is a no-op. Clean the patch/comment and document the freeze. |
| Remove Translate | Not started | `kTranslateTrigger` enabled by default (`components/translate/core/common/translate_features.cc:29`). |
| Remove optimisation guide / AI/ML | Not started | Features intact (`components/optimization_guide/core/optimization_guide_features.cc`, compose etc.). |
| Crashpad minimal / no upload | Not started | Crashpad handler intact (~10 MB process); no upload-disable patch. |
| Background mode off | Done | Patch 0006. |
| Prerender/prefetch off, configurable | Partial | Only `kPrewarm` disabled (patch 0007). Still enabled: `kOmniboxDuiPrerendering`, `kPrefetchProxy`, `kPrefetchUseContentRefactor`, `kPrerender2FallbackPrefetchSpecRules`, `kPrerender2ReuseHost` etc. No configurable pref/UI. |

### 1.6 Milestones and M5

| Milestone | Status | Gap |
|---|---|---|
| M0 | Done (stale docs) | Notes claim SDK/NTDDI local deviations that no longer exist (checkout is upstream again: SDK 28000 installed); sync/custom_deps residue; wrappers verification incomplete. |
| M1 | Partial | Incomplete strings/translations/icons; exe name contradiction; no M1 note; no checklist; plan unchecked. |
| M2 | Partial | Only patches 0006-0010; most strip tasks and startup leanness missing; checklist not run. |
| M3 | Partial | No M3 plan doc; only 10 tabs; startup metric wrong; no smoothness; notes mislabeled; raw logs missing/untracked. |
| M4 | Partial | Release built/measured; PgoGen linking; pgouse.gn/profile/measurement absent; plan unchecked. |
| M5 | Not started / Blocked | Only plan. No `mini_installer.exe`, no repo `LICENSE` (BSD text exists in `chromium/src/LICENSE`), no icons/identity in installer, no updater, no release checklist/versioning. Signing blocked on user certificate. |

## 2. Reading the numbers: what the current benchmarks really show

| Build | Startup (ms) | Idle RAM 10 real tabs (MB) | Notes |
|---|---|---|---|
| Cindra Dev (M2/M3) | 489 | 1934 | 3 runs, 45 s settle; no LTO/PGO |
| Cindra Release (official + ThinLTO) | 600 (468-782) | 1206 | 3 runs, 45 s settle |
| Chrome "stable" on this PC | 391 | 1801 | 159.0.8154.112 |

Caveats that must be fixed before any target claim:
- **Version skew**: Chrome is 159.0.8154.112; Cindra is Chromium 162.0.8223.0
  (trunk). Different V8/Blink/network stack, different default features. Use
  Chrome for Testing of the same Chromium version for the fair comparison and
  keep stable Chrome as the secondary reference.
- **Startup metric**: `scripts/measure-baseline.ps1:33-37` waits for
  `MainWindowHandle`, i.e. a window object exists, not first paint or first
  usable page. Official metrics are `Startup.BrowserWindowDisplay`,
  `Startup.BrowserWindow.FirstPaint`, `Startup.FirstWebContents.NonEmptyPaint3`
  (and `Startup.Temperature` for cold/warm). Use `chrome://histograms/Startup`
  (local histograms remain available even with metrics upload off) or
  Crossbench `browser-startup`.
- **RAM metric**: sum of `WorkingSet64` (`measure-baseline.ps1:42`) counts
  shared DLL/shared-memory pages once per process. Use private working set
  (`Win32_PerfFormattedData_PerfProc_Process.WorkingSetPrivate` or
  `PROCESS_MEMORY_COUNTERS_EX.PrivateUsage`) and report a per-process-type
  breakdown. Working-set sum is still useful only as a consistent secondary.
- **Tabs/target**: spec target is -30% at 20 tabs; only 10 tabs were measured,
  and never 50. The page mix includes YouTube/Netflix/Gmail, whose memory
  fluctuates; keep a deterministic set and run both browsers interleaved.
- **Statistics**: notes say "medians" but the script prints averages. Store
  raw runs and report median + min/max (P50/P90). Commit Cindra raw logs: the
  untracked `m3-*-run.log` files contain Chrome rows only.
- **Cold vs warm**: same persistent profile across runs, no cache reset, no
  first-run separation. Profile creation happens in run 1 only.
- **Smoothness is unmeasured**: no frame-drop, scroll jank or 30+ tab
  responsiveness measurement exists at all.
- **ThinLTO RAM result plausibility**: dropping 1934 -> 1206 MB is large; part
  of it can be code-size/page-fault and process-count differences (17-18 vs
  19 processes), partly run variance. Confirm with the private-WS harness,
  version-matched Chrome, more runs, and per-process breakdown.

## 3. Optimisation plan: where the wins are

### 3.1 Fix the ruler first (measurement harness v2)

1. Startup: read `Startup.BrowserWindow.FirstPaint` and
   `Startup.FirstWebContents.NonEmptyPaint3` (and `Startup.Temperature`) via
   `chrome://histograms` or Crossbench; keep window-handle time only as a
   diagnostic. Measure cold (after reboot/cache drop) and warm separately.
2. RAM: private working set total + per-process-type (browser, GPU, renderer,
   utility, crashpad), with 10 / 20 / 50 tabs, fresh copy of a seeded profile
   per run, fixed settle time, alternating browser runs.
3. Smoothness: `Graphics.Smoothness.PercentDroppedFrames3.AllInteractions`
   / `AllAnimations` or Telemetry `rendering.desktop`; one Perfetto trace
   (`--trace-startup` or chrome://tracing) on regression; reaction time with
   30+ tabs.
4. Record raw logs under `docs/evidence/<build-id>/` and reference them from
   notes; state browser versions/commits for every comparison.

### 3.2 PGO / ThinLTO / build layout (M4)

Verified mechanics in this checkout:
- Phase 1 (`chrome_pgo_phase=1`) compiles with `-fprofile-generate`; on Windows
  objects embed `clang_rt.profile-x86_64.lib`, no linker flag needed.
- Sandboxed children write profiles to `child_pool-0..3.profraw` inside the
  directory named by `LLVM_PROFILE_FILE`; the browser process writes the
  template file. Profiles flush on clean shutdown
  (`browser_shutdown.cc:403-411`, `child_process_launcher.cc:126` keeps
  children alive at shutdown for this).
- The 26 `default_*.profraw` files already in `out/PgoGen` come from build-time
  tools (torque, generators) and MUST NOT be merged; collect workload profiles
  in a fresh directory (e.g. `E:\Repositories\cindra\chromium\pgo-work\raw`).
- Merge with `llvm-profdata merge` (LLVM 24; `llvm-profdata.exe` was downloaded
  into `third_party/llvm-build/Release+Asserts/bin/` via
  `python tools/clang/scripts/update.py --package=coverage_tools`). A single
  merged `.profdata` is enough: `enable_separate_pgo` resolves false here.
- Phase 2 (`pgouse.gn`): `chrome_pgo_phase=2`, `pgo_data_path="//out/pgo/profile.profdata"`,
  all other args identical to `pgogen.gn`. This adds `-fprofile-use`, drops
  `/call-graph-profile-sort:no`, enables lld call-graph sorting and
  `-mllvm:-enable-ext-tsp-block-placement=1` with ThinLTO.
- Phase 1 with `use_thin_lto=true` is accepted (already linking); the official
  phase-1 preset omits ThinLTO and uses `symbol_level=0`, but redoing the
  instrumented build is not worth the hours now.
- `is_cfi=false` is a no-op on Windows in this checkout (Clang CFI is
  Linux/CrOS only). Windows Control Flow Guard (`win_enable_cfg_guards=true`,
  `/guard:cf`) and CET shadow stack are on by default. No security regression.
- Orderfiles are Android-only upstream (`build/config/compiler/BUILD.gn`), not
  a Windows lever; PGO block placement + call-graph sort is the supported path.
- Final release: set `symbol_level=0` (official default; faster link, no PDB
  size cost; runtime unchanged) once crash-symbol needs are decided.

Workload to train PGO on: startup to NTP, 10-20 real pages (the benchmark
set), settings page, tab switching, new tab, some scrolling; a few minutes;
graceful exit. Keep the workload script versioned so the profile is
reproducible.

### 3.3 Memory levers (after the harness is trustworthy)

- **Memory Saver**: patch 0010 is untested with real tabs because the 45 s
  settle is far below the discard timeout. Measure with 20/50 tabs over several
  minutes; consider tuning `kMemorySaverModeAggressiveness` /
  time-before-discard defaults to be useful sooner while respecting "smoothness
  first".
- **Process model**: evaluate `kProcessPerSiteUpToMainFrameThreshold` params
  (main-frame threshold, scaling factor, total memory limit) and spare
  renderer process behavior for multi-tab RAM; never weaken site isolation.
  Measure renderer count and private WS.
- **BFCache**: desktop currently has `kBackForwardCacheMemoryControls`
  disabled (no memory cap). Enable/limit it to bound BFCache memory while
  keeping back/forward instant.
- **Freezing / EcoQoS**: verify `tab_freezing_enabled` default and background
  process efficiency features; measure effect on timers/extensions.
- **Strip unused features at GN level** (reduces binary size -> cold-start page
  faults and RSS): candidates include `enable_compose=false`,
  `enable_supervised_users=false`, optimisation guide/screen AI/translate
  features, AI/ML components. Check each flag's supported values in the
  checkout and build a config that still passes the extension checklist.
- **Field-trial parity**: Chrome receives server-side feature config; Cindra
  freezes defaults. Explicitly set the features that help (Memory Saver,
  BFCache controls, etc.) as local defaults instead of relying on server seeds.
- **V8 build flags**: keep the security/smoothness defaults - pointer
  compression (`v8_enable_pointer_compression` derived true), sandbox, static
  roots, Maglev, Sparkplug, WebAssembly, i18n, external startup data. Do not
  use lite mode. One free bonus of phase 2: `v8_enable_builtins_optimization`
  resolves to true when `chrome_pgo_phase == 2` (`v8/gni/v8.gni:377-379`); it
  uses V8 profiles if present and fails silently (no optimisation) otherwise.

#### Concrete candidates from the checkout recon (exact defaults, 2026-12-20)

Ordered by value/risk; all are patch-sized default flips. Measure each with the
harness from 3.1, one batch at a time.

| # | Change (current default -> candidate) | Location | Risk |
|---|---|---|---|
| 1 | Lazy profile keyed services: disabled -> enabled (avoids eager construction of many profile services at startup, including Optimization Guide) | `chrome/common/chrome_features.cc:1391` (`kLazyKeyedServiceInstantiation`) | Low-medium; test extensions, autofill, passwords, Safe Browsing |
| 2 | Defer session-storage scavenging: disabled -> enabled (defers cleanup I/O ~1 min) | `content/public/common/content_features.cc:233-234` | Very low |
| 3 | Restored-tab loading tuning: off (4/20 tabs, 150 MB reserve) -> enabled, min 2 / max 4-6, reserve 512 MB, max age 7 d; enable deferral during visible page loads | `chrome/browser/performance_manager/policies/policy_features.cc:142-180` | Low; big RAM/startup win with many restored tabs |
| 4 | Memory Saver: Medium (4 h / 15 revisits) -> Aggressive (2 h / 15) and/or shorter times in policy (e.g. 2 h / 1 h / 30 min, revisits 5); optional `kMemorySaverMemoryCoordinatorPolicy` | `components/performance_manager/user_tuning/prefs.cc:47-49`; `chrome/browser/performance_manager/policies/memory_saver_mode_policy.cc:244-266`; `components/performance_manager/features.cc:164-165` | Low-medium; test forms/extension tabs |
| 5 | Preloaded top-chrome WebUI: enabled -> disabled (removes an extra WebUI renderer after first paint; Tab Search/organizer first open slower) | `chrome/browser/ui/ui_features.cc:319` (`kPreloadTopChromeWebUI`) | Low |
| 6 | Process-per-site reuse: `kProcessPerSiteForDSE` enabled -> disabled (reuse applies to all sites, same-site only, site isolation preserved); threshold 2 -> 4; total limit 2 GiB -> 1 GiB | `chrome/common/chrome_features.cc:1798-1804`; `content/public/common/content_features.cc:1093-1095,1112-1114` | Medium; test DevTools/localhost/extensions |
| 7 | BFCache: 6 entries / 600 s TTL -> 3-4 entries, optional `kBackForwardCacheSizeOnMemoryPressure` with 2, TTL 300 s | `content/browser/back_forward_cache/back_forward_cache_impl.cc:81-95,139` | Low-medium; back/forward less often instant |
| 8 | Blink strong memory cache: enabled, 200 MB total / 100 MB per resource -> 32 MB / 8 MB or disabled | `third_party/blink/common/features.cc:1567-1596` | Medium; more resource re-decoding |
| 9 | Spare renderer: kept at all times and respawned immediately -> enable `kKillSpareRenderOnMemoryPressure`, optionally 5 s delay for all URLs; max-RAM option disable `kSpareRendererForSitePerProcess` (slower first new-tab renderer) | `content/browser/renderer_host/spare_render_process_host_manager_impl.cc:36-37`; `chrome/browser/chrome_content_browser_client.cc:6170-6180`; `content/public/common/content_features.cc:1274-1277` | Low-medium |
| 10 | Deferred startup layout: disabled -> enabled | `chrome/browser/ui/ui_features.cc:655-656` (`kDeferLayoutDuringBrowserStartup`) | Low; check first-window sizing |

Other low/medium-risk extras:
- Component updater: default initial delay is already 1 min; raise with
  `--component-updater=initial-delay=300` appended in
  `chrome/browser/chrome_browser_main.cc`, and enable
  `kDeferComponentUpdatesDuringPageLoad` (`components/component_updater/component_updater_service.cc:91-102`).
  Never pass `--disable-component-update` (breaks CRLSet/security data/Widevine).
- Network prediction: `net.network_prediction_options` default is standard
  preloading (`chrome/browser/preloading/preloading_prefs.cc:15-21`). Disabling
  it (`kDisabled`) fits the spec's "prerender/prefetch off by default,
  configurable"; tradeoff is slower perceived navigations. Also review search
  prefetch (`chrome/browser/preloading/prefetch/search_prefetch/field_trial_settings.cc:45-46,96`)
  and the remaining prerender triggers (`chrome/browser/browser_features.cc:101`
  `kNewTabPageTriggerForPrerender2`; `:27-28` bookmark trigger).
- Extension updater: `ExtensionUpdater::Start()` checks soon after startup
  (`chrome/browser/extensions/updater/extension_updater.cc:210-226,268-281`);
  delaying only the initial check (30-60 s) is low risk; external-provider scan
  at `chrome/browser/extensions/extension_service.cc:410-412` could be
  postponed carefully.
- `kDeferExtensionServiceWorkerStartup` is disabled and its deferral hook
  (`ArmServiceWorkerStartupDeferral`) has no non-test caller: enabling it
  alone is a no-op, wiring it is medium/high extension-compat risk.
- Windows-specific feature check: `kGpuInitOptimization` disabled
  (`gpu/config/gpu_finch_features.cc:275`) and
  `kUseCompositorClockVSyncInterval` disabled on Windows - only as measured
  experiments, not defaults to flip blindly.

Do **not** touch: site isolation (`kSitePerProcess`, `kSiteIsolationForCrossOriginOpenerPolicy`,
origin isolation, `kIsolateSandboxedIframes`), sandbox/V8 sandbox, Safe
Browsing, `kIntensiveWakeUpThrottling`, `kUseEcoQoSForBackgroundProcess`,
native window occlusion, GPU raster/Graphite/VSync defaults, or
`kInfiniteTabsFreezing`/`kStopInBackground` (timer/extension regressions).

### 3.4 Compatibility and stability risks in the current patch series

- **0008**: variations switch is dead code (unbranded already disables seed
  fetch); remove or comment accurately. Sync switch only; sign-in remains.
- **0009**: Web Push uses the profile-level GCM driver, so push should work,
  but the comment ("Windows uses WNS") is wrong; test Push API and `chrome.gcm`,
  and audit browser-level `gcm_driver()` callers for null (policy/cloud
  management, invalidations, push notification service).
- **0007**: only `kPrewarm` off; the other prerender/prefetch features are still
  on; align with the spec "prerender/prefetch off by default, configurable".
- **0005/0003/0004**: complete strings/translations/icons/ProgIDs; fix the
  Italian mixed-branding; decide and document the executable name.
- **Widevine**: test component download + playback on a streaming site; verify
  the impact of `enable_cdm_host_verification=false` on non-branded builds;
  handle Widevine licence obligations in M5.
- **Import from Chrome**: implement a Chrome importer (profile discovery,
  bookmarks/history/passwords via OSCrypt + OS auth, settings) or an importer
  equivalent; add tests per checklist PM-1..PM-9.
- **Ad blocker**: uBlock Origin Lite (GPLv3; check licence obligations) as a
  default-installed (not component) extension, off by default, with a first-run
  toggle via a Cindra pref; Chrome-branded `--load-extension` removal does not
  affect unbranded builds but product installs should use the proper
  preinstall/external-extension mechanism. Legal review is needed before
  shipping GPL code.

### 3.5 Lava UI: lowest-risk path with a small diff

- Use Chromium's colour pipeline (`ui/color/` `ColorId` + `ColorProvider`
  mixers in `chrome/browser/ui/color/`) to remap tab strip, toolbar, omnibox and
  menu colours to Lava tokens without rewriting views. `ChromeRefresh2023` flag
  is gone; there is no supported flag to reskin top chrome, so colour mixer
  patches plus targeted Views changes are the realistic route.
- NTP: override the WebUI resources/controller
  (`chrome/browser/resources/new_tab_page/`,
  `chrome/browser/ui/webui/new_tab_page/`), bundle Instrument Sans/JetBrains
  Mono locally (already in `branding/fonts/`), implement the Lava NTP (wordmark,
  search field, quick tiles, footer status line).
- Custom frame/tab strip geometry later, after the colour/NTP layer is visible.
- First-run setup as a small WebUI/dialog: default-browser ask, ad blocker
  toggle (off), import entry; IT + EN strings via grd.
- Write the UI implementation plan (UI milestone plan absent) and keep every
  component accessibility-checked per `docs/quality-standards.md`.
- Not started items in the component inventory: all 11 (see 1.3).

### 3.6 Build, repo and process improvements

- Normalise patches 0001/0002 to LF (regenerate 0002 from the checkout, fix the
  10 `.ts` CRLF copies), then verify every patch with `git apply --check` and a
  full `apply-patches.ps1` cycle on a clean tree. Fix `apply-patches.ps1`
  header (contradicts `--3way`), `export-patch.ps1` delete-before-move risk,
  `sync.ps1` clean-tree guard + `--insecure-tls` opt-in + runhooks/flags match,
  `build.ps1` `ValidateSet`, `ui-audit.ps1` false pixel-sampling claim +
  Release default + no tracked-file overwrite + exit code, `measure-baseline.ps1`
  (section 3.1), dashboard docstring/glob/global/Italian/gradient,
  `add-defender-exclusions.ps1` exit code/log path, branding script review
  items 9/10.
- Commit `src/args/pgogen.gn` (and `pgouse.gn` when written); decide on
  untracked `scripts/remote-*.ps1` and M3 logs (delete scratch or move logs to
  evidence); add `LICENSE` (BSD-3 Chromium + third-party notices) and update
  README status/build steps/screenshot/docs list; update plans checkboxes and
  the ledger after each milestone.
- Gitflow: use `feature/*` branches for milestone work and `release/*` for
  release candidates; currently only `main` and `develop` exist and all commits
  are directly on `develop`.
- Rebase cadence: Chrome is on a 2-week Stable cadence since 153; update the
  spec/plan (either follow each stable with a small patch series or pin to
  Extended Stable for lower churn) and pin the checkout to a stable tag; trunk
  162 vs stable 159 currently skews benchmarks and rebases.
- Parallel build on pc195: worth unblocking (VS discovery inside SSH sessions)
  to run PgoUse or future milestone builds in parallel; also remove the 16.7 GB
  duplicate `out/Dev-pc195` and `_bad_scm`/`_gclient_src_*` leftovers when safe.
- Build speed: final `symbol_level=0` saves link time; optional `sccache` can be
  evaluated for incremental branches, though PGO phases compile with different
  flags and will not share objects with Release/Dev.

## 4. Prioritised action plan

| Priority | Action | Why / impact |
|---|---|---|
| P0 | Finish PgoGen link; collect PGO workload in a fresh dir with clean exit; merge with `llvm-profdata`; write `pgouse.gn` + `pgo_data_path`; build `out/PgoUse`; measure startup/RAM | Only planned lever for the failing startup target; phase 2 also speeds hot code |
| P0 | Commit `src/args/pgogen.gn`; fix LF/regeneration of patches 0001/0002 and verify `apply-patches.ps1` | Reproducible build; currently patch 0002 breaks the apply script |
| P0 | Build measurement harness v2: startup histograms (FirstPaint/NonEmptyPaint3), private working set, 10/20/50 tabs, median/range, raw logs, version-matched Chrome (Chrome for Testing 162) | Without it every performance claim is indefensible |
| P1 | Run the extension/DevTools/import checklist with automated tests and store evidence under `docs/evidence/<build-id>/` | Compatibility is the hard anti-goal; zero checks run today |
| P1 | Complete M2 strip: sign-in, metrics/UKM removal or verified off, Translate, optimisation guide/AI, crashpad minimal, prerender/prefetch defaults, startup leanness; fix patch 0008/0009 comments and dead code | Explicit spec requirements; startup/RAM and binary size |
| P1 | Tune and measure Memory Saver, BFCache memory controls, process-model thresholds, freezing; GN-level feature stripping | Real RAM wins at 20/50 tabs without sacrificing smoothness |
| P1 | Start Lava UI: design implementation plan, colour mixers for Lava tokens, bundled fonts, Lava NTP, then frame/tab strip/toolbar/menus/first-run setup | Core user-visible requirement; 0% implemented |
| P1 | Complete branding: strings `.grd`/`.grdp`, 81 `.xtb` IT/EN, tiles and installer icons, ProgIDs, Widevine/identity; resolve `chrome.exe` vs `cindra.exe` decision in docs | Italian/English branding requirement; M5 installer identity |
| P2 | Implement Chrome profile import (bookmarks/history/passwords/settings) and tests | First-release requirement; absent upstream |
| P2 | Implement ad blocker bundle (off by default) + first-run toggle with IT/EN strings; legal review of uBOL licence | First-release requirement |
| P2 | M5 scaffolding: LICENSE, mini_installer build, Cindra installer identity/icon, versioning, release checklist; prepare signing scripts (certificate blocked) | Final milestone path; licence/identity work does not need the certificate |
| P2 | Repo hygiene pass: script review fixes, README, plans/ledger, LICENSE, Gitflow branches, untracked files, rebase cadence stable pin, pc195 build fix | Maintainability and truthful documentation |

### 4.1 Optimisation changes found by this analysis (Blocco O)

Every item is a small default flip or script change in the patch series. Rule:
one wave at a time, measure with the harness from 3.1 before/after, keep only
changes with a reproducible win (or a spec-required behaviour change).

**O0 - build/codegen (needs the PgoUse build)**
- O0.1 PGO phase 2 per 3.2 (single merged `profile.profdata`, trained on
  startup + NTP + real pages + settings). Also unlocks
  `v8_enable_builtins_optimization` (`v8/gni/v8.gni:377-379`).
- O0.2 `symbol_level=0` in the final release args (faster link; no runtime
  cost).
- O0.3 GN-level stripping of unneeded features to shrink `chrome.dll` (fewer
  cold-start page faults, lower RSS): evaluate `enable_compose=false`,
  `enable_supervised_users=false`, optimisation-guide/screen-AI/translate
  build flags; confirm each flag exists in this tree and the build + extension
  checklist stay green.

**O1 - low-risk startup wave**
- O1.1 `kLazyKeyedServiceInstantiation` -> enabled (`chrome/common/chrome_features.cc:1391`).
- O1.2 `kDeferSessionStorageScavengingOnStartup` -> enabled (`content/public/common/content_features.cc:233-234`).
- O1.3 `kPreloadTopChromeWebUI` -> disabled (`chrome/browser/ui/ui_features.cc:319`).
- O1.4 `kDeferLayoutDuringBrowserStartup` -> enabled (`chrome/browser/ui/ui_features.cc:655-656`).
- O1.5 component updater: append `--component-updater=initial-delay=300` in
  `chrome/browser/chrome_browser_main.cc`; enable
  `kDeferComponentUpdatesDuringPageLoad` (`components/component_updater/component_updater_service.cc:91-102`).
  Never disable component updates.
- O1.6 delay only the initial extension update check 30-60 s
  (`chrome/browser/extensions/updater/extension_updater.cc:210-226,268-281`).

**O2 - memory / tab lifecycle wave (measure at 10/20/50 tabs)**
- O2.1 Memory Saver: default aggressiveness Medium -> Aggressive / shorter
  discard times (`components/performance_manager/user_tuning/prefs.cc:47-49`;
  `chrome/browser/performance_manager/policies/memory_saver_mode_policy.cc:244-266`);
  optionally `kMemorySaverMemoryCoordinatorPolicy`
  (`components/performance_manager/features.cc:164-165`).
- O2.2 background tab loading policy: enable `kBackgroundTabLoadingPolicyTuning`
  with min 2 / max 4-6 tabs, 512 MB free-memory reserve, 7-day max age; enable
  `kDeferBackgroundTabLoadsWhileVisiblePageLoads`
  (`chrome/browser/performance_manager/policies/policy_features.cc:142-180`).
- O2.3 process-per-site reuse: disable `kProcessPerSiteForDSE`
  (`chrome/common/chrome_features.cc:1798-1804`), raise main-frame threshold
  2 -> 4, lower total memory limit 2 GiB -> 1 GiB
  (`content/public/common/content_features.cc:1093-1095,1112-1114`); site
  isolation untouched.
- O2.4 BFCache: `cache_size` 6 -> 3-4, enable
  `kBackForwardCacheSizeOnMemoryPressure` (size 2), TTL 600 -> 300 s
  (`content/browser/back_forward_cache/back_forward_cache_impl.cc:81-95,139`).
- O2.5 Blink strong memory cache: 200/100 MB -> 32/8 MB or disable
  (`third_party/blink/common/features.cc:1567-1596`).
- O2.6 spare renderer: enable `kKillSpareRenderOnMemoryPressure`
  (`content/browser/renderer_host/spare_render_process_host_manager_impl.cc:36-37`),
  5 s delay for all URLs (`chrome/browser/chrome_content_browser_client.cc:6170-6180`);
  optional max-RAM experiment disabling `kSpareRendererForSitePerProcess`
  (`content/public/common/content_features.cc:1274-1277`).
- O2.7 optional: `kTrackEmptyRendererProcessesForReuse` false
  (`content/public/common/content_features.cc:1316-1327`); subframe process
  shutdown delay 10 s -> 2-3 s (`:1628-1638`).

**O3 - preloading/prerender compliance wave (spec: off by default, configurable)**
- O3.1 network prediction pref default -> `NetworkPredictionOptions::kDisabled`
  (`chrome/browser/preloading/preloading_prefs.cc:15-21`) so standard
  preloading/prefetch is off unless the user re-enables it.
- O3.2 disable search prefetch / navigation prefetch
  (`chrome/browser/preloading/prefetch/search_prefetch/field_trial_settings.cc:45-46,96`).
- O3.3 disable remaining prerender triggers:
  `kNewTabPageTriggerForPrerender2` (`chrome/browser/browser_features.cc:101`),
  bookmark prerender trigger (`:27-28`), `kOmniboxDuiPrerendering`
  (`chrome/browser/preloading/preloading_features.cc:59`),
  `kPrerender2FallbackPrefetchSpecRules` and `kPrerender2ReuseHost`
  (`content/public/common/content_features.cc:896-905`).

**O4 - experiments only (not defaults to flip blind)**
- `kGpuInitOptimization` (`gpu/config/gpu_finch_features.cc:275`) and
  `kUseCompositorClockVSyncInterval` (Windows 11 24H2+) as measured GPU startup
  experiments.

**Never change** (security/compatibility/smoothness): site isolation,
sandbox/V8 sandbox, Safe Browsing, `kIntensiveWakeUpThrottling`,
`kUseEcoQoSForBackgroundProcess`, native window occlusion, GPU
raster/Graphite/VSync defaults, `kInfiniteTabsFreezing`, `kStopInBackground`,
`kDeferExtensionServiceWorkerStartup` wiring without timer/alarm tests.

## 5. Research references

- Chromium PGO docs and GN: `docs/pgo.md`, `build/config/compiler/pgo/pgo.gni`,
  `pgo/BUILD.gn`, `tools/pgo/generate_profile.py` (checkout) and
  https://raw.githubusercontent.com/chromium/chromium/main/docs/pgo.md
- Startup histograms: `tools/metrics/histograms/metadata/startup/histograms.xml`,
  `docs/design/startup.md`; Crossbench `browser-startup` README
  (https://chromium.googlesource.com/crossbench/+/refs/heads/main/config/benchmark/browser_startup/README.md)
- Smoothness metrics: `docs/speed/graphics_metrics_definitions.md`, Telemetry
  `rendering.desktop`; tracing via `--trace-startup` or Perfetto
- Process model/site isolation: `docs/process_model_and_site_isolation.md`,
  `content/public/common/content_features.cc`;
  `content_switches.cc` (`--process-per-site`, `--renderer-process-limit`)
- Orderfiles: `docs/orderfile.md` (Android-only in `build/config/compiler/BUILD.gn`)
- Colour pipeline/theming: `ui/color/README.md`,
  `docs/ui/learn/bestpractices/colors.md`, `chrome/browser/themes/README.md`
- NTP: `chrome/browser/new_tab_page/README.md`,
  `chrome/browser/ui/webui/new_tab_page/new_tab_page_ui.cc`
- Chrome 2-week Stable cadence:
  https://developer.chrome.com/blog/chrome-two-week-release (2026-03-03),
  https://developer.chrome.com/blog/chrome-two-week-start (2026-09-08)
- Downstream maintenance: Igalia "Maintaining Chromium downstream" (2024-09-13),
  https://blogs.igalia.com/dape/2024/09/13/maintaining-chromium-downstream-update-strategies
- Ad blocker preinstall: Chromium default apps / external extensions docs
  (https://www.chromium.org/developers/design-documents/extensions/how-the-extension-system-works/default-apps/),
  uBlock Origin Lite licence (GPL-3.0), Brave/Vivaldi/Thorium/Supermium perf notes
- Downstream performance reports: Brave adblock memory (2026-01-05), Thorium GN
  args (https://github.com/Alex313031/thorium/blob/main/docs/ABOUT_GN_ARGS.md)
