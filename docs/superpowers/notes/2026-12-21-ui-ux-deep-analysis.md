# Cindra UI/UX deep analysis and Lava accessibility pass (2026-12-21)

Line-by-line review of the current Lava interface (new tab page, first-run
setup card, native Chromium colour pipeline, Settings surface), the design
decisions behind the changes, and the measured before/after checks.

Scope reviewed:

- `src/overrides/new_tab_page/new_tab_page.template.html`
- `src/overrides/new_tab_page/cindra_ntp.css`
- `src/overrides/new_tab_page/cindra_ntp.ts`
- `src/overrides/theme/cindra_color_mixer.cc`
- `chrome/browser/ui/views/location_bar/location_bar_view.cc` (omnibox paint)
- `chrome://newtab/` and `chrome://settings/` rendered at 1280x800, 390x844
  and 320x720, plus 200% text size
- `scripts/ui-audit.ps1`, `scripts/ui-smoke.mjs` and the new
  `scripts/accessibility-audit.mjs`

Screenshots: `docs/evidence/ui-ux/before/` (pre-pass) and
`docs/evidence/ui-ux/after/` (post-pass).

## 1. Research basis (used for decisions, not copied blindly)

- **WCAG 2.2 AA, text and non-text contrast.** Text needs 4.5:1 (3:1 for large
  text) and UI component boundaries/states need 3:1 against adjacent colours.
  The W3C notes that borders are not required when text/icon already identifies
  a control, but also encourages delineating boundaries for cognitive
  accessibility; thin, low-contrast borders anti-alias to even weaker edges.
  Source: <https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html>.
- **WCAG 2.2 AA, target size (2.5.8).** Minimum 24x24 CSS pixels, with spacing
  or equivalent controls as exceptions. Author guidance recommends larger
  targets for important controls (AAA 44x44). Source:
  <https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html>.
- **WCAG 2.2 AA, focus not obscured (2.4.11).** A keyboard-focused component
  must not be entirely hidden by sticky/absolute author content. Absolute
  footers are called out as a common failure source. Source:
  <https://www.w3.org/WAI/WCAG22/Understanding/focus-not-obscured-minimum.html>.
- **WAI-ARIA APG checkbox pattern.** Native inputs with visible/associated
  labels are preferred; when extra descriptive text exists, connect it with
  `aria-describedby` rather than folding the hint into the accessible name.
  Source: <https://www.w3.org/WAI/ARIA/apg/patterns/checkbox/>.
- **Chromium accessibility guidance.** All controls must be keyboard reachable
  with a clear focus indication, native elements preferred, 300% zoom usable,
  and colour never the only distinction between states. Sources:
  <https://www.chromium.org/developers/accessibility/html-accessibility>,
  <https://chromium.googlesource.com/chromium/src/+/HEAD/docs/accessibility/overview.md>.
- **User preference media queries.** `prefers-reduced-motion: reduce` must
  remove non-essential motion; `prefers-contrast: more` raises contrast;
  `forced-colors` replaces author colours with system colours, so layouts must
  keep visible borders/outlines and native controls usable. Sources:
  <https://developer.mozilla.org/en-US/docs/Web/CSS/@media/prefers-reduced-motion>,
  <https://developer.mozilla.org/en-US/docs/Web/CSS/@media/prefers-contrast>,
  <https://developer.mozilla.org/en-US/docs/Web/CSS/@media/forced-colors>.
- **Material 3 tonal surfaces and roles.** Dark elevation is expressed with
  lightening neutral surface containers rather than shadows; `surface` and
  `onSurface` pairs, `outline` for required boundaries, `outlineVariant` for
  decoration, and primary/onPrimary are paired roles. Sources:
  <https://m3.material.io/styles/color/roles>,
  <https://m3.material.io/styles/color/system/overview>,
  <https://m3.material.io/blog/tone-based-surface-color-m3>.
- **Dark mode ergonomics.** NN/g's dark-mode research and Material guidance
  converge on a practical rule: users choose dark mode mostly for aesthetics
  and low-light comfort, but an aesthetically pleasing dark theme does not fix
  usability; avoid pure black (`#000`) and pure white, desaturate/slow down
  bright accents, limit accent area, and keep contrast compliant on every
  raised surface. Source: <https://www.nngroup.com/articles/dark-mode-users-issues>.
- **Progressive disclosure and onboarding.** A first-run surface should expose
  only the few decisions needed to start; grouping and lower choice count
  reduce decision time (Hick's law), and large, close targets improve pointer
  acquisition (Fitts's law). Source:
  <https://www.nngroup.com/articles/progressive-disclosure>.
- **Colour is not meaning by itself.** NN/g's visual accessibility guidance
  asks for a second cue (shape, stroke, icon, text) for every colour-coded
  state and recommends grayscale verification. Source:
  <https://www.nngroup.com/articles/visual-treatments-accessibility>.
- **Ethical choice architecture.** The FTC's 2022 dark-pattern report names
  pre-checked boxes and hidden/tricky choices as manipulative patterns. The
  first-run card therefore keeps every choice visible, explicitly editable,
  uses plain copy with no confirmshaming/fake urgency, and adds a short truthful
  privacy note ("No account. Your choices stay on this device."). The
  default-browser checkbox remains pre-checked per the product requirement, but
  it is a normal labelled checkbox inside an explicit "Get started" action,
  never a hidden opt-in. Source:
  <https://www.ftc.gov/system/files/ftc_gov/pdf/P214800%20Dark%20Patterns%20Report%209.14.2022%20-%20FINAL.pdf>.

### Colour psychology applied to Lava

Colour-psychology claims are cultural and contextual, so the design uses them
as directional heuristics rather than pseudo-scientific guarantees:

- **Warm ember orange (#FF7A45)** balances red's urgency with yellow's
  optimism: energy, friendliness, confidence. Used at roughly 10% of the
  surface (primary action, focus, live dot, glow) it draws attention without
  the alarm of red or the coldness of the stock Chrome blue.
- **Warm dark browns (#16120F -> #201A16 -> #271F1A -> #2E241E)** avoid pure
  black halation and blue-light coldness, feel calm and "hearth-like", and
  preserve tonal separation without drop shadows. Five steps mirror Material
  3's container hierarchy.
- **One accent, restrained semantic colours.** Green/sage (#A3D28D), amber
  (#F2B85A) and coral-red (#FF7468) are reserved for success/warning/error and
  are always accompanied by text, icon or shape. Ember is never reused as an
  error colour.
- **Trust through calm and honesty.** One screen, two decisions, one primary
  action, visible focus order, a lock icon trust note, no fake scarcity, and an
  honest "Import bookmarks" label instead of promising an importer that is not
  there.

## 2. Before-state line-by-line audit

Severity: **High** = blocks/impairs a WCAG AA flow or breaks identity,
**Medium** = friction/consistency/comfort, **Low** = polish.

### 2.1 `src/overrides/new_tab_page/new_tab_page.template.html`

| Lines | Element | Finding | Severity / criterion | Change |
|---|---|---|---|---|
| 1-11 | document head | `lang="it"` is correct but there was no `color-scheme` meta, no `theme-color`, no `viewport-fit`; JS changes title/language after parse. | Medium; polish / theming | Added dark `color-scheme`, warm `theme-color`, `viewport-fit=cover`; JS still localizes `lang`/title. |
| 13 | `<main class="ntp">` | Only one landmark; footer was placed *inside* `<main>` (line 112), so `<footer>` did not expose a `contentinfo` landmark. | Medium; 1.3.1 semantics | Footer moved outside `<main>` in a `.shell` column wrapper. |
| 14-36 | setup section | `aria-labelledby` set, but the lead paragraph was not `aria-describedby`; the `h2` appears before the only `h1` (line 40), producing an illogical heading order on first run. | High; 1.3.1 / 2.4.6 | Header `h1` moved before setup, setup `h2` is second, card now `aria-labelledby` + `aria-describedby`. |
| 18-31 | option rows | Native checkbox 16x16px (label row is clickable so 2.5.8 technically passes, but the visual indicator is small); native platform styling clashes with Lava; accessible name is the whole label text including the hint, making the name unnecessarily long. | High/Medium; 1.4.11, 2.5.8, 4.1.2 | Custom 24px checkbox with drawn check mark (shape cue), 3:1 border, row focus ring, `aria-labelledby` title + `aria-describedby` hint. |
| 25-31 | ad blocker copy | Correctly off by default, but copy was repetitive ("Disattivato di default. Potrai attivarlo o disattivarlo..."). | Low; clarity | Shorter, non-repetitive copy; privacy trust note added; support icon. |
| 32-35 | actions | Primary button only 34px tall; ghost link has a ~26px tall target and is distinguishable only by ember colour (2.16:1 against ink, below the 3:1 colour-only threshold); "Importa da Chrome" overpromises because Chromium 162 unbranded lacks the Chrome importer. | High/Medium; 1.4.1, 2.5.8 best practice, trust | 44px primary, outlined secondary button with import icon and 44px target; renamed "Importa preferiti" / "Import bookmarks". Actions wrap and stack on narrow screens. |
| 38-49 | hero | `h1` with `aria-label="Cindra"` and inner text duplicates the same name (benign); SVG lacked `focusable="false"`; heading appeared after setup `h2`. | Low; robustness | Hero now first in DOM; SVGs explicitly non-focusable; same visual identity preserved. |
| 51-62 | search form | `autofocus` on `#q` stole focus from the browser omnibox on every new tab, so typing a URL went to Google search instead of navigation; screenshot showed a permanent focus ring at rest. `type="search"` used the native clear affordance restyled with a filter hack; no `enterkeyhint`/`autocapitalize`/`autocorrect`; `/` advertised but unlabelled for AT. | High (UX + keyboard flow); 2.4.3, 3.3.2 | Removed `autofocus`; added `enterkeyhint`, `autocapitalize=off`, `autocorrect=off`, `aria-keyshortcuts="/"`; custom 44px clear button with localized name; improved label/role. |
| 64-105 | quick links | Six clear links with text, 52px height, good names; borders were 1.3:1 hairlines; at 320px the second column truncated "Stack Overflow" with no remaining cue; SVG lacked `focusable="false"`. | Medium; 1.4.11 boundary, reflow | Tiles are 56px, switch to two columns <=34rem and one column <=24rem, so labels fit; stronger outline; icon hover feedback; focus ring; `focusable="false"`. |
| 107-112 | footer | `position:absolute; bottom:18px` inside main; can overlap focused controls on short windows/zoom (2.4.11 failure pattern); 9.5px uppercase mono text is below comfortable microcopy size; plain `<span>` clock; no `<time>`/`datetime`; separator `opacity:.6` dimmed a decorative glyph. | High/Medium; 2.4.11, 1.4.4, semantics | Footer is now in normal flex flow at the bottom of `.shell`, `<time id="clock">` with `dateTime`, 11px mono, tabular numerals, 6.9:1 contrast, no opacity hack. |
| 114-115 | scripts | Module prelude + inline ES module under CSP hash; no `innerHTML` (Trusted Types safe). | Good | Preserved; CSP hash regenerated for the new script. |

### 2.2 `src/overrides/new_tab_page/cindra_ntp.css`

| Lines | Rule/tokens | Finding | Severity / criterion | Change |
|---|---|---|---|---|
| 5-18 | tokens | Palette lacked surface elevation steps, a distinct control-boundary colour, disabled colour; `--c-line #33291F` used for interactive borders (1.21-1.31:1 on surfaces) and native focus/selection relied on `rgba`; muted at #9A8B7E passed 4.5:1 but 12px/9.5px pairings strained readability. | High; 1.4.11, 1.4.3 | Expanded five-step warm surface ramp, semantic borders (`#85705C` >=3.2:1 on all surfaces, hover `#B39C88`), brighter muted `#A99B8D` (>=5.6:1), explicit disabled/status/ember hover/pressed tokens; 4px spacing scale, radius scale, motion tokens. |
| 20-58 | reset/body | No `color-scheme`, no `::selection`, no caret colour, no `[hidden] {display:none!important}`; `html,body{height:100%}` with flex min-height could clip on short content; `font-smoothing` only. | Medium | Box-sizing reset, `color-scheme: dark`, ember caret, high-contrast text selection, accessible body scale/line-height, `100dvh` shell, global `[hidden]`. |
| 22-34 | setup-open layout | Card pinned top-left flow at `padding-top:20px`; hero hidden tagline and tiles hidden, but footer was absolute; card, wordmark, search were spaced as unrelated blocks; long mobile cards could run under the footer. | Medium | Hero becomes compact brand header above the card; shell/main/footer flow; responsive gaps; reduced glow; no overlap. |
| 60-69 | `.ntp` | Flex centering with fixed 28px gap and no responsive gap; padding fixed 48/24/24. | Low | Fluid clamp gap/padding; `flex:1 0 auto`; min-height fallback. |
| 71-110 | setup card/typography | Micro label 9.5px, heading 24px, lead 13px; card padding 20px; no shadow/hierarchy issue (good restraint) but type hierarchy compressed; setup `gap:12px`; `[hidden]` only scoped to `.setup`. | Medium; readability | 11px eyebrow, fluid 24-30px heading, 15px lead, 13px hints, 28px card padding on desktop, 18px gaps. |
| 111-152 | rows/checkboxes | 10px padding, 16px native checkbox, border #33291F (1.21:1), hover #4A3A2C (1.58:1); focus outline only on 16px input rather than whole row; no active state. | High; 1.4.11, 2.4.7 | 68px min-height rows, 24px custom checkbox with 3.2:1 border, checkmark shape, ember checked fill, hover/active surfaces, 2px ember ring around the whole row via `:has(:focus-visible)`. |
| 154-196 | actions | 34px primary, hardcoded hover `#FF8C5C`, no pressed state, no wrapping (long translations/zoom overflow), ghost link colour-only distinction. | High/Medium; 1.4.1, reflow | 44px primary/secondary, tokens for hover/pressed, `flex-wrap`, outlined secondary with icon, stacked full-width buttons <=24rem, focus rings. |
| 198-240 | hero | Wordmark 44px mark 44px, glow 320x120 blur 6px; no fluid sizing; tagline 13px. | Low/Medium | Fluid clamp wordmark, mark scales with `1em`, compact 2rem mark in setup, 15px tagline, restrained smaller glow. |
| 242-300 | search | Input fixed height 50px; border #33291F (1.31:1); double ember border+box-shadow focus; 14px text; native cancel filter hack; hint 22px. | High; 1.4.11, 1.4.12 | Min-height 56px (not fixed so text spacing/zoom can grow), 16px text, 3.2-3.7:1 border, single 2px ember focus ring with 2px offset, 44px clear button, 24px `/` hint with 3:1 border. |
| 302-353 | tiles | Fixed 3/2 columns; min-height 52; 13px label; hairline border; hover border 1.58:1; truncation at 320; no 1-column breakpoint. | Medium; reflow/readability | 56px tiles, 14px labels, 1-column <=24rem, hover/active/focus states, icon ember cue + border/background change. |
| 355-380 | footer | Absolute positioning, 9.5px text/12px leading, letter-spacing .08em; separator opacity; no safe-area padding. | High/Medium; 2.4.11, 1.4.4 | In-flow flex footer, 11px/1.5 leading, `.12em` tracking, safe-area padding. |
| 382-389 | media | Only <=560px two columns and reduced-motion `transition:none`; no forced-colors, prefers-contrast, reduced-transparency, small-height or hover handling. | High; 1.4.10, media prefs | Breakpoints at 34rem and 24rem, full action stacking, forced-colors, prefers-contrast, reduced-motion (all transitions + animations 0s), reduced-transparency. |

### 2.3 `src/overrides/new_tab_page/cindra_ntp.ts`

| Lines | Behaviour | Finding | Severity | Change |
|---|---|---|---|---|
| 8-61 | strings | Complete IT/EN coverage; `setupImport` promised Chrome import; no clear-button or privacy strings. | Medium (trust) | Added `searchClear`, `setupPrivacy`; refined lead/hints; renamed import to bookmarks; all user-visible strings still IT/EN by system language. |
| 63-89 | localisation | Safe `textContent`/attribute assignment, no `innerHTML`; only supports text/placeholder/aria attributes with duplicated loops. | Good / Low | Centralised `applyText` helper; still no `innerHTML`; supports aria-label/title/placeholder; html `lang` and `document.title` update. |
| 91-111 | keyboard | `/` focuses search even with Ctrl/Alt/Meta modifiers and during IME composition (`isComposing` not checked); Escape only clears, no visible clear button to discover; `aria-keyshortcuts` missing in template. | High/Medium; 2.1.4 character shortcuts should be avoidable/remappable and must not steal modified shortcuts | Guarded defaultPrevented, `isComposing`, Ctrl/Meta/Alt; slash still focuses/selects; Escape clears only when text exists; added clear-button state sync (`has-value`, hidden toggle, 44px button). |
| 113-129 | clock | `span` updated every 30s; no `dateTime`; catch fallback empty text; no refresh on visibility change. | Low/Medium semantics | Uses `<time>` with ISO `dateTime`, formatted `HH:MM`, 30s tick, update on `visibilitychange`. |
| 131-164 | setup | Reads `cindraSetupPending`, shows card, sends `chrome.send('cindraCompleteSetup', ...)`, hides card. **After hiding, focus stayed on the now-hidden button and dropped to `<body>`**, losing keyboard/screen-reader position (2.4.3, 4.1.3); no focus handoff. | High; 2.4.3, 4.1.3 | Same pref/message contract; after hiding, focus moves to the search field; Trusted-Types-safe; module remains inline under CSP hash. |

### 2.4 `src/overrides/theme/cindra_color_mixer.cc`

| Lines | Mapping | Finding | Severity / criterion | Change |
|---|---|---|---|---|
| 17-29 | tokens | Limited token set; no raised surfaces or control border; old muted/status values did not match the revised accessible palette. | Medium | Full token set mirrored with CSS tokens, including surface ramp and 3:1 control outline. |
| 37-42 | system roles | Only `kColorSysPrimary` and focus rings were overridden. `OnPrimary`, containers, error/neutral/surface roles stayed on stock blue-grey Material values; in light OS mode `OnPrimary` stayed near-white on ember (about 2.2:1) and inverse focus ring used ember on light surfaces. | High; 1.4.3, 1.4.11 | All paired Material 3 roles mapped: onPrimary/on containers = ground/ink, surfaces = warm Lava ramp, outlines = control border, focus inverses = deep ember (5:1 on ink), state/disabled/scrim/header roles coherent. |
| 45-112 | frame/tabs | Good warm chrome; tab hover was `panel2` barely distinguishable from ground; toolbar hover used `line` for ink drop; toolbar icon disabled equalled muted active icon; tab selected-hover equalled selected. | Medium; state legibility | Toolbar hover fill `panel4`, disabled `#786A5E`, tab hover/selected-hover `panel3`, hover card `panel3`, control border for toolbar outlines, focus/tab rings ember. |
| 113-159 | omnibox | Resting omnibox border was `line` (1.2:1) and the Views painter drew no border at rest; hover/selected result backgrounds identical; selected used same tint as hover; disabled clear icons low separation. | High; 1.4.11, state clarity | Border `#85705C` (3.4-3.8:1), distinct selected tint `#45291E`, clear disabled `#786A5E`, results hover `#3F271D`, focus indicator ember. |
| 161-175 | bookmarks/pages | Decorative lines used `line`; link=ember; disabled muted; okay. | Low | Disabled token separated; warm ramp kept. |
| 176-225 | menus/bubbles | Hover and selected states used the same ember tint; tooltip background = panel; text field outline `line` (1.2:1); disabled fields looked active; menu icon disabled muted. | Medium; 1.1 / 1.4.11 | Tooltip `panel3`; text field outline control `#85705C`; disabled distinct; selected vs hover split; info bar/download icons aligned to new semantic colours. |
| 45+ (absence) | native Settings/WebUI | `chrome://settings/` rendered on stock cool blue-grey dark surfaces (`#202124`-style) with cool text and blue selection, visibly inconsistent with the warm Lava browser chrome (confirmed in before screenshot). | High; identity/consistency | System surface/container/text/outline/state roles now map to the Lava ramp, so Settings, side panels, bubbles and WebUI share the warm dark scheme and ember focus. |

### 2.5 Native omnibox (`location_bar_view.cc`)

`LocationBarView::RefreshBackground()` only set an omnibox border in high
contrast mode or when unfocused input was in progress; at rest it passed a
transparent border. The toolbar/surface tone difference is only ~1.1:1. This
made the omnibox rely on its placeholder/icon for identification and produced
an inconsistent focus treatment. **Fix (patch 0018):** paint the 1px control
border (`kColorLocationBarBorder`, #85705C) at rest and the ember focus border
(`ui::kColorFocusableBorderFocused`) while the caret is visible; keep the
danger mismatch and high-contrast branches.

### 2.6 Tooling gaps found

- `scripts/ui-audit.ps1` rounded ratios to 2 decimals before comparing, so
  2.996:1 could pass; it checked only a subset of pairs and no control-border
  3:1 pairs, and did not assert semantic/preferences structure.
- `scripts/ui-smoke.mjs` had no checks for initial focus, clear search, or
  focus handoff after setup.
- No automated keyboard-order/focus-ring/contrast-in-DOM/reflow/zoom/preference
  audit existed. Added `scripts/accessibility-audit.mjs` to drive the real
  built browser via CDP and verify the accessibility tree, rendered contrasts,
  targets, keyboard sequence, focus visibility/obscuring, search and setup
  behaviour, 320/390px reflow, 200% text size and media preferences.

## 3. Implemented design system

### 3.1 Palette and contrast

| Pair | Ratio | Requirement |
|---|---|---|
| Ink `#F2E9E1` on ground/panel-2/panel/panel-3/panel-4 | 15.5 / 15.1 / 14.4 / 13.5 / 12.6 | 4.5 text |
| Muted `#A99B8D` on ground/panel-2/panel/panel-3/panel-4 | 6.9 / 6.7 / 6.4 / 6.0 / 5.6 | 4.5 text |
| Ember `#FF7A45` on ground/panel-2/panel/panel-3 | 7.2 / 7.0 / 6.7 / 6.3 | 4.5 text/links |
| Ground on ember / hover / pressed | 7.2 / 8.4 / 5.9 | 4.5 text on primary |
| Deep ember `#A8431F` on ink (inverse focus/link) | 5.0 | 3.0 focus |
| Danger `#FF7468` on ground/panel/panel-3 | 7.1 / 6.5 / 6.1 | 4.5 status text |
| Warn `#F2B85A` on ground/panel | 10.5 / 9.7 | 4.5 |
| OK `#A3D28D` on ground/panel | 10.8 / 10.0 | 4.5 |
| Control border `#85705C` on ground/panel-2/panel/panel-3/panel-4 | 3.96 / 3.85 / 3.66 / 3.45 / 3.22 | 3.0 non-text |
| Hover border `#B39C88` on surfaces | 4.8-5.9 | 3.0 |
| Ember focus ring on ground/panel-2/panel/panel-3 | 7.2 / 7.0 / 6.7 / 6.3 | 3.0 focus |

Exact checks are automated in `scripts/ui-audit.ps1` (unrounded comparison).

### 3.2 Composition, typography, psychology

- **One focal point per state.** Completed: wordmark + ember glow -> search ->
  tiles. First run: compact brand header -> setup card -> search; tiles and
  tagline hidden. Primary action "Inizia" is the only filled ember shape; the
  secondary import action is an outlined button with an icon.
- **DOM order equals visual order:** hero, setup, search, tiles, footer; the
  only `h1` precedes the setup `h2`; the footer exposes `contentinfo`.
- **Readable scale:** eyebrow/footer 11px mono (decorative microcopy), hints
  13px, body/lead 15px, search 16px, tiles 14px, heading clamp(24-30px), hero
  clamp(36-44px). Instrument Sans + JetBrains Mono remain the only two
  families; all sizes in `rem` so text zoom scales the whole page.
- **Spacing:** 4px-based scale (4/8/12/16/20/24/32), 39rem content width,
  16px card/search radius, 12px control radius, 56px search/tiles, 44px
  buttons/clear. Layout uses flex/grid and wrap, no absolute positions except
  icons/hint inside the relative search field.
- **States:** hover darkens/lifts surface tone; active uses ember tint/ember
  frame; focus is always a 2.5px ember ring with 2px offset (row ring for
  checkboxes); disabled uses explicit `#786A5E`; checked uses ember fill plus
  drawn check mark (shape + colour), never colour alone.
- **Motion:** only 120ms colour/opacity transitions, no transforms except the
  checkbox check draw at 120ms; reduced motion sets all durations to 0.
- **Trust/copy:** "Calmo, veloce, tuo. Scegli come iniziare.", concise hints,
  lock icon + "Nessun account. Le tue preferenze restano su questo
  dispositivo.", honest "Importa preferiti".
- **Native chrome:** five warm dark surfaces, ember focus/primary, brighter
  muted secondary text, semantic warning/danger/ok, consistent warm dark
  Settings/side panels/bubbles. Omnibox always shows a 3:1 boundary and an
  ember focus outline. Dead AI Settings entry/controls are hidden (patch 0019)
  to match the stripped AI feature set and reduce choice overload.

### 3.3 Short-height first-run layout

A native 1280x800 window at 125% Windows scaling leaves roughly 700 CSS px of
content height. The full comfortable card could leave the search bar/footer
below the initial viewport on shorter windows; a `@media (max-height: 40rem)`
first-run mode tightens the hero, card padding/gaps, row padding and hint text
while keeping the 44px action targets and 24px checkbox, so the whole flow
(brand, card, search, footer) fits one viewport. Verified with the native
1601x1001 physical screenshot and a 1024x560 CSS preview (scrollHeight 560).

## 4. Verification and evidence

- `powershell -File scripts/tests/script-checks.ps1`: **22/22 pass** (includes
  NTP HTML generation and CSP SHA-256 hash consistency).
- `powershell -File scripts/ui-audit.ps1 -Exe <PgoUse chrome.exe> -CheckLavaUi -SaveScreenshot`:
  **58/58 pass**: 35 unrounded contrast pairs, 6 NTP accessibility contract
  checks, brand asset checks and built-window surface checks. The script is
  now DPI-aware before `GetWindowRect`/`PrintWindow` so screenshots on scaled
  displays capture the whole window (previously cropped because PowerShell was
  DPI-virtualised). Result: `docs/evidence/ui-ux/ui-audit.txt`.
- `node scripts/accessibility-audit.mjs --report docs/evidence/ui-ux/accessibility-audit.json --screenshots docs/evidence/ui-ux/after`:
  **40/40 pass**. AX-tree names/descriptions/heading levels/landmarks, DOM
  text/placeholder contrast (0 failures), non-text contrast, target sizes,
  5-stop keyboard sequence with per-stop focus-ring contrast/visibility, `/`
  and Escape, clear button, tile focus ring, setup focus handoff, reflow at
  390/320px, 200% text, reduced motion, higher contrast, forced colors CSS,
  and completed-state checks. Report: `docs/evidence/ui-ux/accessibility-audit.json`.
- `node scripts/ui-smoke.mjs`: **15/15 pass in Italian and 15/15 in English**
  (localisation, fonts, palette, setup defaults, clear button, focus handoff,
  preference persistence).
- `node scripts/compat-smoke.mjs`: **12/12 pass**; `node scripts/session-smoke.mjs`:
  **9/9 pass** (background trim still preserves sessions).
- Before/after visual captures at 1280x800, 390x844, 320x720, 200% text and
  native window/Settings screenshots are in
  `docs/evidence/ui-ux/{before,after}/`; summary in
  `docs/evidence/ui-ux/README.md`.

## 5. Known limits and follow-ups

- Native tab strip/frame geometry and Views typography remain Chromium stock;
  this pass restyles colours, focus and the omnibox outline, not custom
  caption/tab geometry.
- Settings/WebUI now share Lava colours and ember focus, and the dead AI
  Settings row is hidden; Chromium-specific icons/layout and the "Import from
  Chrome" importer gap remain upstream. Labeling on the first-run card is now
  accurate.
- The ad-block option is still a stored preference/toggle; bundling the
  extension is a separate feature.
- Automated checks cover rendered DOM/AX/contrast/layout; a manual screen
  reader and Windows High Contrast visual pass remain recommended before
  release.
- Colour psychology is contextual; the palette was chosen for calm/warmth and
  verified for contrast, not because a hue guarantees a behaviour.
