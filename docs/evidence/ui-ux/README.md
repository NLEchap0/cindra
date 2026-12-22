# UI/UX deep analysis and Lava accessibility pass (2026-12-21)

Evidence for the line-by-line UI/UX review and the resulting Lava refresh.
Full findings, sources and design rationale are in
`docs/superpowers/notes/2026-12-21-ui-ux-deep-analysis.md`.

## What changed

- **New tab page:** semantic order hero -> setup -> search -> tiles -> footer,
  `color-scheme: dark`, `<time>` clock, trust note, honest "Importa preferiti"
  label, 24px custom checkbox with drawn check mark, 44px actions/clear
  button, 56px search/tiles, visible 3:1 control borders, 2.5px ember focus
  ring (>=2.4px after 125% scaling), no `autofocus`, guard on `/` modifiers
  and IME composition, custom clear button, focus handoff to search after
  setup, responsive 2/1-column tiles, short-height first-run layout, and
  reduced-motion / more-contrast / reduced-transparency / forced-colors
  support.
- **Palette:** warm five-step surface ramp (never `#000`), brighter muted text
  (>=5.6:1), 3:1 control outline, ember hover/pressed, semantic danger/warn/ok
  >=4.5:1; all pairs checked unrounded in `scripts/ui-audit.ps1`.
- **Native chrome + Settings:** full Material 3 system role mapping in
  `AddCindraColorMixer` (paired on-colors, surfaces, outlines, states,
  inverse), so Settings/WebUI are warm dark Lava with ember focus instead of
  cool blue-grey; always-visible omnibox outline + ember editing border via
  patch 0018; Settings AI page and AI controls hidden via patch 0019
  (consistent with stripped AI).
- **Tooling:** `scripts/ui-audit.ps1` now checks 35 contrast pairs without
  early rounding, 6 static NTP accessibility contracts, and is DPI-aware for
  PrintWindow so the native screenshot captures the full physical window on
  scaled displays. New `scripts/accessibility-audit.mjs` drives the built
  browser via CDP; `scripts/ui-smoke.mjs` covers initial focus, clear button
  and focus handoff.

## Final verification (PgoUse build, 2026-12-21)

| Check | Result | Evidence |
|---|---|---|
| `scripts/tests/script-checks.ps1` | **22 / 22 pass** | `script-checks` run |
| `scripts/ui-audit.ps1 -CheckLavaUi -SaveScreenshot` | **58 / 58 pass** (35 token pairs, 6 NTP contracts, assets, built window) | `ui-audit.txt` |
| `node scripts/accessibility-audit.mjs` | **40 / 40 pass** | `accessibility-audit.json` |
| `node scripts/ui-smoke.mjs` (IT + EN) | **15 / 15 pass** each | `ui-smoke-it.json`, `ui-smoke-en.json` |
| `node scripts/compat-smoke.mjs` | **12 / 12 pass** | `compat-smoke.json` |
| `node scripts/session-smoke.mjs` | **9 / 9 pass** | `session-smoke.json` |

Accessibility audit coverage (rendered, not static-only): Italian `lang` and
title, unique ids, landmark roles (main/navigation/search/contentinfo),
heading order h1 -> h2, 11 decorative SVGs hidden, no autofocus, zoomable
viewport, dark color-scheme meta; AX tree names/descriptions/states, h1/h2
levels, checkbox concise names + hint descriptions; all visible text and
placeholder contrast (0 failures); control/checkbox/checkmark/border/hint
non-text contrast; 24px AA targets and 44px comfortable targets (5 first-run,
7 completed); 5-stop keyboard order with per-stop >=2px, 6.3:1+ focus rings,
fully visible/unobscured; `/`, Escape, clear button click, setup focus
handoff; tile focus ring; reflow at 390x844 and 320x720 with no horizontal
scroll; 200% text size setup and home with no horizontal scroll; CSS rules
for prefers-reduced-motion, prefers-contrast, forced-colors; reduced-motion
computed durations 0s; more-contrast token overrides; setup card removed from
AX tree after completion; completed-state text contrast.

## Before / after screenshots

`before/` (previous build) and `after/` (this pass):

- `ntp-first-run-1280.png`, `ntp-first-run-390.png`, `ntp-first-run-320.png`
- `ntp-home-1280.png`, `ntp-home-390.png`, `ntp-home-320.png`
- `ntp-home-200pct.png`, `ntp-first-run-200pct.png`
- `build-window.png` (native Windows window at 1280x800 DIP / 125% scaling;
  demonstrates full first-run flow, warm Lava chrome, visible omnibox outline)
- `settings-1280.png`, `settings-appearance-1280.png` (warm dark Settings,
  ember selected/focus states, AI entry removed)

`docs/ui-exploration/build-window.png` is refreshed to the new native window
capture.

## Honest limits

- Native frame/tab-strip geometry and native Views font remain Chromium stock;
  this pass restyles colours, focus, omnibox outline and NTP geometry.
- Settings uses the warm Lava palette through the ColorProvider, but its
  layout/typography remains Chromium WebUI Settings; "Servizi Google" and
  profile rows remain upstream.
- Manual screen-reader (NVDA/Narrator) and Windows High Contrast visual passes
  still belong in the release checklist; the automated AX/contrast/forced-
  colors checks passed.
- Ad-block option is still stored preference only; extension bundling remains
  open.
- `Importa preferiti` links to `chrome://settings/importData`, which in
  unbranded Chromium 162 supports bookmarks HTML / Firefox / IE / Edge but not
  a full Chrome profile import.

## Completion build (2026-12-22)

The final 0.1.0 build adds native Lava polish (38px tab strip, 44px toolbar,
30px bookmark bar, 12px radii, 13px medium tab titles, rounded caption glyphs),
opt-in ad-blocker and Chrome importer. Full test/benchmark evidence for that
build is in [`../completion-2026-12-22/`](../completion-2026-12-22/README.md).
The updated first-run window screenshot is `after/build-window.png`.
