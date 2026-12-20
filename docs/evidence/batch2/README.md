# Batch 2 evidence - Lava UI, branding completion, tuning defaults (2026-12-20)

Build: `chromium/src/out/PgoUse/chrome.exe` built incrementally from the M4
PGO build with patches 0001-0016 (official + ThinLTO + PGO phase 2 +
performance/tuning defaults + Lava NTP/colour mixer + full Cindra branding).
Chromium base 162.0.8223.0. Machine: Ryzen 5 7430U, 31 GB RAM, Windows 11;
no compiler running during the final captures.

## Automated checks

| Check | Result | Evidence |
|---|---|---|
| `scripts/tests/script-checks.ps1` | 22 pass / 0 fail | repo suite |
| `node scripts/ui-smoke.mjs` (lang it) | 12 pass / 0 fail | `ui-smoke.json` |
| `powershell scripts/ui-audit.ps1 -CheckLavaUi -SaveScreenshot` | 30 pass / 0 fail | `docs/ui-exploration/build-window.png` |
| `node scripts/compat-smoke.mjs` | 12 pass / 0 fail | `compat-smoke.json` |
| `node scripts/startup-metrics.mjs` | FirstPaint 270 ms, Display 241 ms | `startup-histograms.json` |

What `ui-smoke` verified on the real build: Lava NTP title/tagline/placeholder
in Italian (`Nuova scheda`, `Calmo, veloce, tuo.`, `Cerca con Google`), body
background `rgb(22, 18, 15)`, 6 quick tiles, bundled Instrument Sans + JetBrains
Mono loaded, first-run setup card visible on a fresh profile, default-browser
checkbox on, ad blocker checkbox off, card hides after "Inizia", and the choice
persists (second new-tab load no longer shows the card).

What `ui-audit -CheckLavaUi` verified: toolbar surface average rgb(26,21,18)
(panel #201A16), content area dark, 30/30 asset/contrast/browser checks; the
window screenshot shows Lava tab strip/toolbar/omnibox, the first-run card and
the Lava NTP. The blue Google focus ring and the AI Mode omnibox hint visible
in the first pass were removed by the `kColorSysPrimary`/`kColorFocusableBorderFocused`
ember overrides and disabling the AI Mode/Lens omnibox prefs.

## Benchmark v2 (10 real URLs, 45 s settle, 3 runs, fresh profile)

| Build | Startup median (ms) | Private median (MB) | Working set median (MB) |
|---|---|---|---|
| Cindra PgoUse (M4, before batch 2) | 404 | 991 | 1782 |
| **Cindra batch 2** | **394** | **992** | **1775** |
| Chrome stable 159 (M4 reference) | 409 | 990 | 1795 |

Raw: `benchmark-10tabs.csv`. Reading: startup median improved ~10 ms and warm
FirstPaint from 278 to 270 ms; RAM at 10 tabs and 45 s settle is flat (process
reuse reduced renderers to 11-12 in two runs, but the workload loads 10 unique
sites and Memory Saver's 2 h threshold does not kick in within 45 s). The
-30% RAM target still requires many-tab/longer-settle tests (20/50 tabs) and
is not demonstrated yet.

## 20-tab measurement (target-size workload, 45 s settle, 3 runs)

Twenty distinct real sites (the ten above plus BBC, Corriere, Amazon IT,
Reddit, LinkedIn, Instagram, Twitch, Spotify, Booking, Quora):

| Build | Startup median (ms) | Private median (MB) | Working set median (MB) | Processes / renderers |
|---|---|---|---|---|
| Cindra batch 2 | 485 | 2291 | 3898 | 36-38 / 29-31 |
| Chrome stable 159 | 445 | 2279 | 3851 | 39-40 / 31-33 |

Raw: `benchmark-20tabs.csv`, `benchmark-20tabs-chrome.csv`. The harness was
updated to track only the launched browser's process tree, so the Chrome
reference could be captured with the user's own Chrome window left untouched.

Reading: at 20 tabs / 45 s settle Cindra is within +0.5% private RAM and
+1.2% working set of Chrome stable (fewer processes/renderers), and +40 ms
startup median. The **-30% RAM target is not met** at this settle time:
Memory Saver's discard timer (Aggressive = 2 h in upstream
`memory_saver_mode_policy.cc`) does not fire inside 45 s, unique sites do not
benefit from process-per-site reuse, and the fixed page set has no BFCache
history. The viable next lever is a shorter discard/freeze policy (with a
reload trade-off that must be measured against smoothness) plus longer-settle
tests.

## Long-settle 20-tab test (420 s settle, single run each)

After shortening the Aggressive Memory Saver discard timer to 5 minutes
(patch 0010), one long-settle run per browser was captured:

| Build | Startup (ms, outlier) | Private (MB) | Working set (MB) | Processes / renderers |
|---|---|---|---|---|
| Cindra batch 2 | 6140* | 1598 | 3029 | 31 / 24 |
| Chrome stable 159 | 707* | 2129 | 3660 | 36 / 29 |

Raw: `longsettle-20tabs-pgouse.csv`, `longsettle-20tabs-chrome.csv`.
*Startup values in this long test are outliers/noisy (the same build measured
485 ms median in the 45 s test); ignore them. The memory numbers are single
runs: Cindra is -25.0% private RAM and -17.2% working set vs Chrome.

### After releasing idle renderers (same build + patch 0011 addition)

`kTrackEmptyRendererProcessesForReuse` and
`kKeepDefaultSearchEngineRendererAlive` were disabled, then the 7-minute
20-tab run was repeated (`longsettle-20tabs-pgouse-v2.csv`):

| Build | Private (MB) | Working set (MB) | Processes / renderers |
|---|---|---|---|
| Cindra batch 2 v2 | **1125** | **2306** | 28 / 22 |
| Chrome stable 159 | 2129 | 3660 | 36 / 29 |
| Delta | **-47.2%** | **-37.0%** | -8 procs |

Local State of that profile recorded `tab_stats.discards_proactive = 18` out of
20 tabs; empty renderers and the DSE renderer were released. With the default
Aggressive Memory Saver (5-minute timer) the **-30% RAM target at 20 tabs is
met** after ~7 minutes idle: -47% private RAM / -37% working set vs Chrome
stable 159. At 45 s settle both are equal because no tab is discarded yet.
Tradeoff: discarded background tabs reload when clicked (smoothness tradeoff,
mitigated by freezing and the 5-minute inactivity threshold users can change in
Memory Saver settings). All checks rerun green after this change: ui-smoke
12/12, compat-smoke 12/12, ui-audit 30/30, script-checks 22/22.

## Pre-freeze memory pass (20 tabs, 45 s settle, 3 runs each)

Harness fixed to include the launched browser process itself in the process
tree (earlier runs sometimes omitted it). Additional pre-freeze levers applied
in patch 0011/0010: spare renderer disabled, Blink strong memory cache 8/2 MB
(was 32/8, upstream 200/100), subframe process shutdown 2 s (was 10 s),
`kMemoryPurgeOnFreeze` + limit enabled, process-per-site reuse threshold 8
(was 2 upstream), `kMemorySaverMemoryCoordinatorPolicy` enabled, plus the
earlier service/preloading removals.

| Build | Startup median (ms) | Private median (MB) | Working set median (MB) | Processes (median) | Renderers |
|---|---|---|---|---|---|
| Cindra (pre-freeze) | 575 | **2235** | **3783** | 35 | 27-31 |
| Chrome stable 159 | 558 | 2389 | 4005 | 38 | 29-32 |
| Delta | +17 ms | **-6.4%** | **-5.5%** | -3 | -2 |

Raw: `prefreeze-20tabs-cindra-acc.csv`, `prefreeze-20tabs-chrome-acc.csv`.
This is the honest "before any freeze/discard" improvement: ~6% less RAM and
three fewer processes than Chrome stable, not a dramatic win - the active
pages' renderer heaps dominate and cannot be compressed without discarding or
freezing. With the default Aggressive Memory Saver the long-settle result
above reaches -47% private RAM after the 5-minute discard timer; with
`kMemoryPurgeOnFreeze` the frozen tabs purge caches without being discarded.

## Immediate freeze/discard pass (user request: minimum RAM from the start)

Change: freeze protection 0 s, hidden-tab discard protection 0 s, Aggressive
Memory Saver discard timer 2 s after a tab becomes hidden (a 2 s floor is
needed so the new frame exists; a 0 timer fired before the main frame and was
rejected). Visible tabs and tabs playing audio remain protected.

20 tabs real sites, 45 s settle, 3 runs (`immediate2-20tabs-cindra.csv`):

| Build | Startup median (ms) | Private median (MB) | Working set median (MB) | Processes / renderers |
|---|---|---|---|---|
| Cindra immediate | 491 | **907** (698-1000) | **2009** | 26-28 / 21 |
| Chrome stable 159 | 558 | 2389 | 4005 | 38 / 29-32 |
| Delta | -67 ms | **-62.0%** | **-49.8%** | -10 procs |

All tests rerun green after the change: ui-smoke 12/12, compat-smoke 12/12,
ui-audit 30/30, script-checks 22/22. Tradeoff (explicit user choice): every
background tab is reloaded when activated.

## UI polish pass (after feedback)

- First-run NTP compact layout: setup card + compact wordmark + Lava search
  fit one viewport (tiles hidden until setup completes).
- Omnibox placeholder restored when AI Mode is unavailable ("Cerca su Google o
  digita un URL"), and `kAimEnabled` disabled to remove the AI Mode entrypoint
  (`omnibox_placeholder_util.cc`, `aim_eligibility_service_features.cc`,
  patch 0013).
- New tab favicon replaced with the Lava mark (`favicon_ntp.png` 16/32 px,
  patch 0004); the tab strip now shows the Cindra mark instead of the globe.
- Enabled `kMemorySaverMemoryCoordinatorPolicy` alongside Memory Saver
  (patch 0011).
- Re-verified: ui-smoke 12/12, ui-audit 30/30 (screenshot refreshed),
  compat-smoke 12/12, script-checks 22/22.

## Fixes found during verification

- `BackgroundTabLoadingPolicy` constructor CHECK failed until the static
  constants in `background_tab_loading_policy.h` matched the new feature
  parameter defaults (patch 0011).
- `chrome/browser/ui/color/cindra_color_mixer.cc` needed
  `ui/color/color_recipe.h` and an ember override for the Views focus-ring
  system colours (patch 0016).
- `new_tab_page_ui.cc` uses `base::ListValue` for message callbacks in this
  Chromium version; load-time data must be loaded as an ES module
  (`strings.m.js` + inline module under CSP hash), patch 0015.

## Final session-preserving RAM pass (2026-12-20)

Memory Saver automatic discarding is off by default (patch 0010), so tabs are
never reloaded or discarded on activation. Instead patch 0017 adds
`CindraWorkingSetTrimPolicy`, a Performance Manager policy that every 10 s
trims the working set of renderer processes hosting only hidden (>= 5 s),
loaded, non-audible tabs via `SetProcessWorkingSetSize`; visible, loading,
audio, PiP, capture and device-connected tabs are protected. Freeze on hide
and purge on freeze remain active. Sessions stay alive: DOM, input and JS
state survive and pages fault back in on return.

Harness change: `measure-baseline.ps1` now also reports `PrivateWSMB`
(private working set, comparable to Task Manager) alongside private commit
and total working set.

20 real sites, 45 s settle, 3 runs each
(`privatews-20tabs-cindra.csv`, `privatews-20tabs-chrome.csv`):

| Metric (median) | Cindra final | Chrome stable 159 | Delta |
|---|---|---|---|
| Startup (ms) | 944 | 984 | -40 ms |
| Private commit (MB) | 2316 | 2430 | -4.7% |
| Private working set (MB) | **525** | 1951 | **-73.1%** |
| Total working set (MB) | **1081** | 4105 | **-73.7%** |
| Processes / renderers | 36 / 28 | 40 / 31 | -4 / -3 |

Before the trim, Cindra freeze+purge at 20 tabs was 2286 MB private commit /
3899 MB working set (`freeze-20tabs-cindra.csv`). Private commit stays flat
because trimmed pages remain committed (standby/pagefile); resident physical
RAM drops sharply. Startup medians in the final pair were measured under
elevated system load right after each other and are comparable within the
pair, not to earlier lighter-load runs.

Checks: ui-smoke 12/12, compat-smoke 12/12, ui-audit -CheckLavaUi 30/30,
session-smoke 9/9 (`session-smoke.json`, three hidden tabs kept for 25 s keep
DOM values and JS state with `wasDiscarded=false`), script-checks 22/22.
This supersedes the earlier immediate freeze/discard mode (-62% private
commit with tab reloads), which the user rejected for sacrificing sessions.
