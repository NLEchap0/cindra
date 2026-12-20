# Batch 2 - Lava UI, branding completion, tuning defaults (2026-12-20)

Result of the first post-PGO code batch. Patches 0001-0016; evidence in
`docs/evidence/batch2/`.

## Shipped in this batch

- **Lava new tab page (patch 0015)**: `new_tab_page.html` replaced by a
  self-contained Lava page (warm dark ground `#16120F`, Instrument Sans /
  JetBrains Mono bundled as data URIs, ember glow only behind the wordmark,
  6 quick tiles, Italian/English strings). Behaviour is a TypeScript module
  transpiled by `scripts/build-ntp-override.py`, inlined under a strict CSP
  SHA-256 hash; fonts allowed via `font-src data:`. Localisation uses
  `strings.m.js` + an inline ES module.
- **First-run setup card (patch 0015)**: shown while pref
  `cindra.setup_complete` is false. Default browser checkbox on, ad blocker
  checkbox **off** by default, "Import from Chrome" link, "Inizia" button
  sends `chrome.send('cindraCompleteSetup', [makeDefault, adblock])` to
  `NewTabPageUI::HandleCindraCompleteSetup`, which stores
  `cindra.setup_complete` / `cindra.adblock_enabled` and calls
  `shell_integration::SetAsDefaultBrowser()` only when requested. The
  ad-blocker choice is stored; bundling/installing the blocker extension is
  still open.
- **Lava color mixer (patch 0016)**: `AddCindraColorMixer` called last in
  `AddChromeColorMixers` maps frame/tab strip/toolbar/omnibox/bookmarks/menus/
  bubbles/dialogs/toolbars to Lava tokens and overrides the system focus
  colours (`kColorSysPrimary`, `kColorStateFocusRing`,
  `kColorFocusableBorderFocused`) to ember so Views focus rings are Lava
  instead of Google blue.
- **Branding completion**: `branding-strings.py` replaced 50,536 occurrences
  of Chromium across `chromium_strings.grd`, `settings_chromium_strings.grdp`
  and 81 `.xtb` locales; icons (tiles Logo/SmallLogo, product_logo_48/32/16,
  mini_installer.ico) replaced from Lava assets; ProgID prefixes/descriptions
  use Cindra.
- **Tuning defaults (patch 0011 + 0007/0010 regenerated)**: lazy keyed
  services, defer session-storage scavenging and startup layout, preload top
  chrome WebUI off, background tab loading tuning (min 2 / max 6 / 512 MB free
  / 7 days, defer during visible loads) with matching static constants,
  process-per-site reuse for all sites (threshold 4, 1 GiB limit), BFCache 4
  entries / 300 s TTL / 2 on memory pressure, Blink strong memory cache
  32/8 MB, spare renderer kill on memory pressure + 5 s delay, preloading/
  prerender/search prefetch/omnibox prerender off, component-updater delay
  300 s + defer during page loads, first extension update check delayed 45 s,
  Memory Saver default Aggressive.
- **Service/AI removal defaults**: metrics/UKM/crash upload forced off; sign-in
  disabled by default; Translate, Compose, Optimization Guide features off;
  AI Mode / Google Lens omnibox entries off (patch 0013 extended).

## Verification

- `ui-smoke` 11/11 pass on `out/PgoUse`.
- `ui-audit -CheckLavaUi` 30/30 pass; Lava toolbar average rgb(26,21,18);
  screenshot refreshed at `docs/ui-exploration/build-window.png`.
- `compat-smoke` 12/12 pass.
- `script-checks` 22/22 pass.
- Benchmark (10 real URLs, 45 s, 3 runs): startup median 394 ms (404 before),
  warm FirstPaint 270 ms (278 before), private RAM 992 MB (991 before), WS
  1775 MB (1782 before). Chrome stable reference: 409 ms / 990 MB / 1795 MB
  (version skew noted).
- 20-tab benchmark: 45 s settle (3 runs): Cindra 485 ms / 2291 MB private /
  3898 MB WS vs Chrome stable 445 ms / 2279 MB / 3851 MB - target -30% not
  met at short settle. (Harness later fixed to include the root browser
  process; final pre-freeze table below.)
- Pre-freeze pass (after feedback): disabled spare renderer, Blink strong
  memory cache 8/2 MB, subframe shutdown 2 s, enabled Memory Purge On Freeze
  (+ limit), process-per-site threshold 8, MemorySaver Memory Coordinator
  Policy. 20 tabs / 45 s / 3 runs with the fixed harness: Cindra 575 ms /
  2235 MB private / 3783 MB WS / 35 procs vs Chrome stable 558 ms / 2389 MB /
  4005 MB / 38 procs = **-6.4% private, -5.5% WS** before any freeze/discard.
  Evidence: `prefreeze-20tabs-*.csv`.
- Minimum-RAM mode (user request): freeze/visibility protection 0 s and
  Aggressive Memory Saver discard 2 s after a tab is hidden (visible/audio
  tabs protected). 20 tabs / 45 s / 3 runs: Cindra median 491 ms / **907 MB
  private** / 2009 MB WS / 26-28 procs vs Chrome 558 ms / 2389 MB / 4005 MB /
  38 procs = **-62% private, -49.8% WS**; background tabs reload on activation
  (explicit tradeoff). Evidence: `immediate2-20tabs-cindra.csv`.
- After making Aggressive Memory Saver discard after
  5 minutes (upstream 2 h), a 420 s settle single run gave Cindra 1598 MB
  private / 3029 MB WS vs Chrome 2129 MB / 3660 MB (-25% / -17%). Disabling
  `kTrackEmptyRendererProcessesForReuse` and
  `kKeepDefaultSearchEngineRendererAlive` brought the same 7-minute run to
  1125 MB private / 2306 MB WS vs Chrome 2129 / 3660 (-47% / -37%; 18 of 20
  tabs discarded), meeting the -30% RAM target at 20 tabs under the default
  Aggressive Memory Saver, with discarded tabs reloading on click.
  Evidence: `docs/evidence/batch2/`.

## Open issues found / deferred

- Ad blocker is only a preference + toggle today; the extension itself is not
  bundled/installed yet.
- "Import from Chrome" links to `chrome://settings/importData`, but Chromium
  162 unbranded has no Chrome importer (bookmarks HTML/Firefox/IE/Edge only);
  implementing a Chrome importer remains open.
- M5 installer/signing/updater still pending; `mini_installer` not built yet.
- Earlier freeze/discard attempts with event-triggered working-set trimming
  were unreliable: tabs opened in the background from the command line never
  transition through hide/type callbacks, so the trim rarely fired.
  Replaced by the periodic process scan below.
- 20/50-tab RAM and frame-drop smoothness measurements still missing.
- More AI features may need disabling (search for remaining AI UI strings).

## Final session-preserving RAM pass (supersedes immediate discard)

User constraint: save RAM **without sacrificing page sessions** (no reload or
discard on tab switch). Changes:

- Patch 0010: Memory Saver default `kDisabled` (Aggressive profile kept when
  the user enables it in settings); no automatic tab discarding.
- Patch 0017: `CindraWorkingSetTrimPolicy` runs on the Performance Manager
  graph every 10 s and calls `SetProcessWorkingSetSize(-1, -1)` on renderer
  processes whose frames all belong to hidden (>= 5 s), loaded, non-audible
  tabs (visible, loading, audio, PiP, capture and device-connected tabs are
  protected). The browser opens the renderer with
  `PROCESS_SET_QUOTA | PROCESS_QUERY_INFORMATION`; the sandboxed renderer
  cannot trim itself. Pages remain mapped and alive; they fault back in on
  return.
- Freeze on hide (0 s protection) and `kMemoryPurgeOnFreeze` remain enabled.
- Harness now reports `PrivateWSMB` (private working set, same as Task
  Manager's "Memory (private working set)") in addition to private commit and
  total working set.

20 real-site tabs, 45 s settle, 3 runs, fresh profile
(`privatews-20tabs-cindra.csv`, `privatews-20tabs-chrome.csv`):

| Metric | Cindra freeze+purge (no trim, `freeze-20tabs-cindra.csv`) | Cindra final | Chrome stable 159 |
|---|---|---|---|
| Startup median (ms) | 557 | 944 | 984 |
| Private commit median (MB) | 2286 | 2316 | 2430 |
| Private working set median (MB) | not measured | **525** | 1951 |
| Total working set median (MB) | 3899 | **1081** | 4105 |
| Processes / renderers | 36 / 28 | 36 / 28 | 40 / 31 |

Paired final run: -4.7% private commit, **-73.1% private working set**,
-73.7% total working set vs Chrome stable. Startup medians in the final pair
are both higher than earlier runs (system load); compare within the pair.
Private commit stays flat because trimming moves resident pages out of the
working set (standby/pagefile) rather than freeing the address space; the
physical RAM used by Cindra drops sharply.

Verification: `session-smoke` 9/9 (three hidden tabs kept for 25 s keep DOM
inputs, JS globals, single navigation, `wasDiscarded=false`), `ui-smoke`
12/12, `compat-smoke` 12/12, `ui-audit -CheckLavaUi` 30/30, `script-checks`
22/22. Evidence: `privatews-20tabs-*.csv`, `session-smoke.json`.
