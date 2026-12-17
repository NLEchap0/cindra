# Cindra M2/M3 tuning recon (read-only)

Checkout: `E:\Repositories\cindra\chromium\src`. Nothing under it was modified.
Legend: **Verified** = read in source. **Not verified** = not located or not read.

## Summary

| Area | Item | Source (exact path) | Default in source | Cindra suggestion |
|---|---|---|---|---|
| GN | `is_official_build` | `build/config/BUILDCONFIG.gn:136` | `false` (Verified) | `true` for shipping builds |
| GN | `chrome_pgo_phase` | `build/config/compiler/pgo/pgo.gni:26` | `0`; phase 2 set conditionally at `:31` (Verified) | `0` first; `2` after a profile exists |
| GN | `use_thin_lto` | `build/config/compiler/compiler.gni:91` | computed, value not read (Not verified) | `true` in official builds |
| GN | `is_cfi` | `build/config/sanitizers/sanitizers.gni:58`; forced false at `:203` | `is_official_build && is_clang && ...` (Verified) | `false` |
| GN | `symbol_level` | `build/config/compiler/compiler.gni:118-162` | `default_symbol_level` = 0 for release x86/x64 per comments `:125-128` (Verified) | `0` or `1` for release |
| GN | `enable_nacl` | none in `build/` or `chrome/*.gn*` | absent from this tree (Verified: zero hits) | Do not set; the arg does not exist here |
| Background | `background_mode.enabled` (`kBackgroundModeEnabled`) | `chrome/common/pref_names.h:2286`; registered in `chrome/browser/background/extensions/background_mode_manager.cc:361` | `true` (Verified) | Set `false` (also forced false at `chrome/browser/prefs/chrome_command_line_pref_store.cc:188`) |
| Discarding/freezing | `tab_freezing_enabled` (`kTabFreezingEnabled`) | `chrome/common/pref_names.h:2695`; registered in `chrome/browser/chrome_content_browser_client.cc:1781` | `true` (Verified) | Keep `true` for RAM, or `false` if freezing hurts UX; measure in M3 |
| Discarding | `kSustainedPMUrgentDiscarding` | `chrome/browser/performance_manager/policies/policy_features.cc:182` | DISABLED (Verified) | Keep default |
| Discarding | `kTrimOnMemoryPressure` | `chrome/browser/performance_manager/policies/policy_features.cc:22` | ENABLED (Verified) | Keep |
| Discarding | `kSkipDiscardsDrivenByStaleSignal` | `chrome/browser/performance_manager/policies/page_discarding_helper.cc:35` | not read (Not verified) | Verify |
| Tab loading | `kBackgroundTabLoadingPolicyTuning` | `chrome/browser/performance_manager/policies/policy_features.cc:142` | not read (Not verified) | Verify |
| Memory Saver | `kMemorySaverModeState` pref | `chrome/browser/performance_manager/public/user_tuning/memory_saver_policy_handler.h:13`; set by policy `kHighEfficiencyModeEnabled` in `chrome/browser/performance_manager/user_tuning/memory_saver_policy_handler.cc:36` | default not located (Not verified) | Find pref registration before M2 |
| Prerender | `kPrerender2` main flag | not found under `content/` or `chrome/browser/preloading/` (Not verified) | n/a | Open |
| Prerender | `kPrerender2ReuseHost` | `content/public/common/content_features.cc:905` | ENABLED (Verified) | Verify before disabling |
| Prerender | `kPrerender2FallbackPrefetchSpecRules` | `content/public/common/content_features.cc:900-901` | ENABLED (Verified) | Keep default or disable with prerender |
| Prerender | `kPrerenderActivationBeacon` | `content/public/common/content_features.cc:918` | DISABLED (Verified) | Keep |
| Prerender | `kPrerenderFallbackToPreconnect` | `chrome/common/chrome_features.cc:1579` | DISABLED (Verified) | Keep off |
| BFCache | `kBackForwardCache` | `content/public/common/content_features.h:61`, `content/public/common/content_features.cc:129` | ENABLED (Verified) | Keep ON |
| BFCache | `kBackForwardCacheEntryTimeout` | `content/public/common/content_features.cc:133` | ENABLED (Verified) | Keep |
| BFCache | `kBackForwardCacheMemoryControls` | `content/public/common/content_features.cc:145-152` | DISABLED on desktop (ENABLED only on Android) (Verified) | Consider enabling after M3 RAM test |
| Process model | `kIsolateOrigins` | `content/public/common/content_features.cc:634` | DISABLED (Verified) | Keep default |
| Process model | `kIsolateSubframeErrorPages` | `content/public/common/content_features.cc:641` | ENABLED (Verified) | Keep |
| Process model | `kProcessPerSiteUpToMainFrameThreshold` | `content/public/common/content_features.cc:1084-1090` | ENABLED on desktop (DISABLED only on Android) (Verified) | Tune threshold for RAM in M3 |
| Process model | `kProcessPerSiteForDSE` | `chrome/common/chrome_features.cc:1798` | not read (Not verified) | Verify |
| Google services | Sync service URL switch `kSyncServiceURL` | `components/sync/base/sync_util.cc:98-99` | Google default (Verified) | Replace or disable |
| Google services | Component dirs | `components/sync`, `components/signin`, `components/gcm_driver`, `components/metrics`, `components/ukm`, `components/variations`, `components/update_client`, `components/safe_browsing` | all present (Verified via Test-Path) | Strip per section 3 |
| Must keep | Extension CRX update URL | `extensions/common/extension_urls.cc:65-66` (`kChromeWebstoreUpdateURL`), `components/policy/core/common/policy_loader_common.cc:29,31` | `https://clients2.google.com/service/update2/crx` (Verified) | Keep |
| Must keep | Web Store install/launch URL | `extensions/common/extension_urls.cc:63-64` (`kChromeWebstoreBaseURL`, `kNewChromeWebstoreBaseURL`), `:84-96` (`GetWebstoreLaunchURL`, `GetNewWebstoreLaunchURL`) | `https://chrome.google.com/webstore`, `https://chromewebstore.google.com/` (Verified) | Keep |
| Must keep | Component update JSON | `components/component_updater/component_updater_url_constants.cc:18,21` | `https://update.googleapis.com/service/update2/json` (Verified) | Keep |
| Must keep | Safe Browsing v4/v5 | `components/safe_browsing/core/browser/db/sb_protocol_manager_util.cc:42-43` | `https://safebrowsing.googleapis.com/v4`, `/v5` (Verified) | Keep |
| Benchmarks | Telemetry benchmarks | `tools/perf/benchmarks/` | n/a | See section 5 |

---

## 1. GN args

All paths relative to `E:\Repositories\cindra\chromium\src`.

- **`is_official_build`**: `build/config/BUILDCONFIG.gn:136`, default `false`. Gates CFI (`build/config/sanitizers/sanitizers.gni:58`) and PGO phase 2 (`build/config/compiler/BUILD.gn:97`).
- **`use_thin_lto`**: `build/config/compiler/compiler.gni:91`. Computed default not read. Set `true` for release with clang (link cost is high).
- **`chrome_pgo_phase`**: `build/config/compiler/pgo/pgo.gni:26` (default `0`), phase 2 at `pgo.gni:31`. Flags in `build/config/compiler/pgo/BUILD.gn` (phase 1 at `:31`, phase 2 at `:84`). Debug builds assert `chrome_pgo_phase == 0` (`pgo.gni:68`). Keep `0` until a profile exists.
- **`is_cfi`**: `build/config/sanitizers/sanitizers.gni:58`; forced false at `:203`. Recommendation: `false`.
- **`symbol_level`**: `build/config/compiler/compiler.gni:118-162`; release x86/x64 default 0 (comments `:125-128`), assigned at `:162`. Use `0` for faster links; crash stacks are reduced (comment `:138`).
- **`enable_nacl`**: Verified absent. Zero hits under `build/` and under `chrome/` `*.gn*` files. Do not add it to args.gn.
- **Blink features**: not inspected. Standard location is `third_party/blink/renderer/platform/runtime_enabled_features.json5` (Not verified in this tree).

## 2. Background mode, prerender/prefetch, discarding/freezing, process model, memory saver, BFCache

**Background mode**
- `background_mode.enabled` (`kBackgroundModeEnabled`): declared `chrome/common/pref_names.h:2286`; registered with default `true` at `chrome/browser/background/extensions/background_mode_manager.cc:361`. Forced `false` by command-line pref store at `chrome/browser/prefs/chrome_command_line_pref_store.cc:188`. Used in `chrome/browser/background/omnibox_everywhere/omnibox_everywhere_background_mode_manager.cc:85`.

**Tab discarding / freezing**
- `tab_freezing_enabled` (`kTabFreezingEnabled`): declared `chrome/common/pref_names.h:2695`; registered default `true` at `chrome/browser/chrome_content_browser_client.cc:1781`. Read by `chrome/browser/performance_manager/user_tuning/user_performance_tuning_manager.cc:174`.
- `kTrimOnMemoryPressure`: `chrome/browser/performance_manager/policies/policy_features.cc:22`, ENABLED.
- `kTrimArcOnMemoryPressure`: same file `:24`, ENABLED (ChromeOS-oriented).
- `kSustainedPMUrgentDiscarding`: same file `:182`, DISABLED.
- `kBackgroundTabLoadingPolicyTuning`: same file `:142`, not read.
- `kSkipDiscardsDrivenByStaleSignal`: `chrome/browser/performance_manager/policies/page_discarding_helper.cc:35`, not read.
- `kIgnoreDiscardAttemptMarker`, `kAllowDevtoolsConnectedDiscard`: `chrome/browser/performance_manager/policies/discard_eligibility_policy.cc:32,37`, both DISABLED.

**Memory Saver**
- Pref `kMemorySaverModeState` (int): declared in `chrome/browser/performance_manager/public/user_tuning/` (header `memory_saver_policy_handler.h`, comment at `:13`). Set by enterprise policy `kHighEfficiencyModeEnabled` in `chrome/browser/performance_manager/user_tuning/memory_saver_policy_handler.cc:18,36`. Applied in `user_performance_tuning_manager.cc:155-168`.
- Default value of `kMemorySaverModeState` pref: Not verified (registration not located by grep under `chrome/browser/chrome_content_browser_client.cc` or `user_tuning/`). Next step: grep `RegisterIntegerPref` with `kMemorySaverModeState` across `chrome/browser`.
- Battery saver: `chrome/browser/performance_manager/user_tuning/battery_saver_mode_manager.cc:49` (`kBatterySaverModeFollowsSystemPowerSaver`).

**Prerender / prefetch**
- Main `kPrerender2` flag: not found by grep in `content/` (`*.cc`, `*.h`) or in `chrome/browser/preloading/`. Not verified; it is probably defined under a different name or in a file not matched. Open item.
- `kPrerender2ReuseHost`: `content/public/common/content_features.cc:905`, ENABLED.
- `kPrerender2FallbackPrefetchSpecRules`: `content/public/common/content_features.cc:900-901`, ENABLED.
- `kPrerenderActivationBeacon`: `content/public/common/content_features.cc:918`, DISABLED.
- `kPrerenderFallbackToPreconnect`: `chrome/common/chrome_features.cc:1579`, DISABLED.
- `kPrerender2WarmUpCompositorForBookmarkBar` / `...ForNewTabPage`: `chrome/browser/preloading/preloading_features.cc:54,56`, not read.
- `kNewTabPageTriggerForPrerender2`: `chrome/browser/browser_features.cc:101`, ENABLED. `kBookmarkTriggerForPrerender2KillSwitch`: `chrome/browser/browser_features.cc:27`.

**Process model / site isolation**
- `kIsolateOrigins`: `content/public/common/content_features.cc:634`, DISABLED.
- `kIsolateSubframeErrorPages`: `content/public/common/content_features.cc:641`, ENABLED.
- `kProcessPerSiteUpToMainFrameThreshold`: `content/public/common/content_features.cc:1084-1090`. Non-Android: ENABLED. Android: DISABLED. Threshold params at `:1092-1113` (`ProcessPerSiteMainFrameThreshold`, scaling factor, total memory limit).
- `kProcessPerSiteForDSE`: `chrome/common/chrome_features.cc:1798`, not read.
- `kProcessPerSiteSkipDevtoolsUsers` / `kProcessPerSiteSkipEnterpriseUsers`: `chrome/common/chrome_features.cc:1785,1790`, not read.
- Recommendation: keep site isolation on; tune only the per-site threshold.

**Back-forward cache**
- `kBackForwardCache`: declared `content/public/common/content_features.h:61`, defined `content/public/common/content_features.cc:129`, ENABLED.
- `kBackForwardCacheEntryTimeout`: `content/public/common/content_features.cc:133`, ENABLED.
- `kBackForwardCacheMemoryControls`: `content/public/common/content_features.cc:145-152`, DISABLED on desktop (ENABLED on Android).
- `kBackForwardCacheCCNSIgnoreUnchangedCookies`: `content/public/common/content_features.cc:157`, not read.

## 3. Google service entry points to strip

Directory presence verified with `Test-Path` under `E:\Repositories\cindra\chromium\src`: all eight exist.

- `components/sync` (present): `components/sync/base/sync_util.cc:98-99` reads `kSyncServiceURL` switch. Browser-side service under `chrome/browser/sync/` (not opened).
- `components/signin` (present): browser-side under `chrome/browser/signin/` (not opened).
- `components/gcm_driver` (present): Web Push depends on it. Not inspected.
- `components/metrics` (present): `metrics::MetricsService` not located by name in this recon. Not verified.
- `components/ukm` (present): `ukm::UkmService` not located by name in this recon. Not verified.
- `components/variations` (present): seed fetch from Google variations servers. Field trial testing config path not verified.
- `components/update_client/net/network_impl.cc:90` uses `update.googleapis.com` as API service name.

## 4. Endpoints that must keep working

- **Extension CRX install/update**: `https://clients2.google.com/service/update2/crx`
  - Defined: `extensions/common/extension_urls.cc:65-66` (`kChromeWebstoreUpdateURL`); accessor `GetDefaultWebstoreUpdateUrl()` at `:138-139`, `GetWebstoreUpdateUrl()` at `:142-147` (ExtensionsClient override first).
  - Also `components/policy/core/common/policy_loader_common.cc:29,31`.
- **Web Store install/launch page URL (UI)**: `extensions/common/extension_urls.cc:63` (`https://chrome.google.com/webstore`), `:64` (`https://chromewebstore.google.com/`), with `GetWebstoreLaunchURL()` at `:84-89` and `GetNewWebstoreLaunchURL()` at `:91-96`.
- **Web Store API**: `extensions/common/extension_urls.cc:67` (`https://chromewebstore.googleapis.com/`); used for item snippet/block status at `:113-132`.
- **Install-flow caller**: `chrome/browser/extensions/chrome_extensions_browser_client.cc:732-733` (checks `GetWebstoreUpdateUrl()` against default). Also `extensions/browser/api/webstore_private/` (`WebstorePrivateApi`, referenced in `extensions/browser/api/api_browser_context_keyed_service_factories.cc:101`).
- **Component/extension update JSON**: `https://update.googleapis.com/service/update2/json`, `components/component_updater/component_updater_url_constants.cc:18` (https), `:21` (http).
- **Safe Browsing**:
  - v4 prefix `https://safebrowsing.googleapis.com/v4` and v5 prefix `/v5`: `components/safe_browsing/core/browser/db/sb_protocol_manager_util.cc:42-43`.
  - v4 update: `components/safe_browsing/core/browser/db/v4_update_protocol_manager.cc:229`.
  - v5 update: `components/safe_browsing/core/browser/db/v5_update_protocol_manager.cc:158`.
  - v5 get-hash: `components/safe_browsing/core/browser/db/v5_get_hash_protocol_manager.cc:271`.
  - v4 get-hash: `components/safe_browsing/core/browser/db/v4_get_hash_protocol_manager.cc:353`.
  - Enterprise realtime (can be disabled): `components/safe_browsing/core/browser/realtime/chrome_enterprise_url_lookup_service.cc:215`.

## 5. Benchmark-relevant targets

Telemetry benchmark definitions: `tools/perf/benchmarks/`. Other tools dirs under `tools/perf/`: `core`, `measurements`, `metrics`, `page_sets`, `cli_tools`, `clear_system_cache`, `chrome_telemetry_build`, `contrib`, `experimental`.

- `tools/perf/benchmarks/memory.py`: RAM measurements. Use for "RAM with N tabs".
- `tools/perf/benchmarks/system_health.py`: system health stories (load/browse). General regression.
- `tools/perf/benchmarks/loading.py`: page-load timing.
- `tools/perf/benchmarks/rendering.py`: smoothness/frame metrics.
- `tools/perf/benchmarks/desktop_ui.py`: desktop UI interactions.
- `tools/perf/benchmarks/power.py`: power/energy.
- `tools/perf/benchmarks/speedometer3.py`, `speedometer2.py`, `jetstream2.py`, `octane.py`, `v8.py`, `v8_browsing.py`, `v8_loading.py`: JS throughput.
- `tools/perf/benchmarks/blink_perf.py`: Blink micro-benchmarks.
- `tools/perf/benchmarks/startup_mobile.py`: startup, mobile-targeted. Desktop startup story not confirmed; check `system_health.py` or add a custom story.

Recommended M3 mix: startup from `system_health.py` (verify story names); RAM from `memory.py`; smoothness from `rendering.py` and `desktop_ui.py`; JS from `speedometer3.py`.

Not verified: exact story names inside each file and whether they run unmodified on desktop Windows.

## Open items before M2

Resolved in this pass: `enable_nacl` (absent), the three "not read" defaults (`background_mode.enabled`, `tab_freezing_enabled`, `kBackForwardCacheMemoryControls`, `kProcessPerSiteUpToMainFrameThreshold`, `kPrerender2FallbackPrefetchSpecRules`), the eight component directories (present), and the Web Store URL builder (`extensions/common/extension_urls.cc`).

Still open:
1. Main `kPrerender2` flag: not found under `content/` or `chrome/browser/preloading/`. Search the whole tree with a broader pattern (e.g. `Prerender2` in `*.cc` under `content/browser/preloading/`).
2. Default of the `kMemorySaverModeState` pref: registration not located.
3. Blink runtime features file: not verified in this tree.
4. `use_thin_lto` computed default value (`compiler.gni:91`) not read.
5. Metrics/UKM service class names and `kProcessPerSiteForDSE` default not read.
6. Desktop startup story in `tools/perf/benchmarks/` not confirmed.
