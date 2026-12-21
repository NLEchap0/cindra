# Cindra UI - Lava design tokens and component inventory

Draft for M1. The direction is Lava (warm dark, ember accent, premium and calm).
This document pins the tokens and the components the browser chrome needs; it
is not a pixel spec - the M1 plan turns it into work.

## Principles

- Warm dark ground, one ember accent. The accent marks state (active, focus,
  attention), it is never a fill.
- Hairlines, not shadows. Depth comes from tone steps (ground -> panel -> raised).
- Dense but calm: small type, generous line height around it, no shouting.
- Icons: 24px grid, 1.5px stroke, round caps and joins, no fills except dots.

## Color tokens

| Token            | Value                  | Use                                        |
|------------------|------------------------|--------------------------------------------|
| `--c-ground`     | `#16120F`              | window background, base surface            |
| `--c-panel-2`    | `#1A1512`              | low surface: omnibox well, inactive rows   |
| `--c-panel`      | `#201A16`              | default container: toolbar, cards, menus   |
| `--c-panel-3`    | `#271F1A`              | raised surface: hover, selected navigation |
| `--c-panel-4`    | `#2E241E`              | highest surface: menus, tooltips, active   |
| `--c-line`       | `#33291F`              | decorative hairlines, separators           |
| `--c-line-strong`| `#4A3A2C`              | card/tile outline, quiet emphasis          |
| `--c-line-control`| `#85705C`             | control outlines (>=3:1 on every surface)  |
| `--c-line-hover` | `#B39C88`              | hover outlines on controls                 |
| `--c-ink`        | `#F2E9E1`              | primary text (>=12.6:1 on surfaces)         |
| `--c-muted`      | `#A99B8D`              | secondary text, hints, micro-labels (>=5.5:1)|
| `--c-disabled`   | `#786A5E`              | disabled text/icons (exempt, still legible)|
| `--c-ember`      | `#FF7A45`              | accent, focus, active state                 |
| `--c-ember-hover`| `#FF9165`              | primary action hover                        |
| `--c-ember-pressed`| `#F06532`            | primary action pressed                      |
| `--c-ember-soft` | `rgba(255,122,69,.14)` | hover/selection tint                        |
| `--c-focus`      | `#FF7A45`              | 2px focus ring (>=6.6:1 on surfaces)        |
| `--c-danger`     | `#FF7468`              | destructive actions, errors                 |
| `--c-warn`       | `#F2B85A`              | warnings                                    |
| `--c-ok`         | `#A3D28D`              | success, secure indicator                   |

Text on ember: `#16120F` (ground), never white (ground on ember is 7.2:1).

### Color psychology and accessibility rules

- **One ember accent, used sparingly (60-30-10):** warm dark neutrals own
  ~90% of the screen; ember marks action, focus and live state only. Warm
  orange reads as energy and approachability without the alarm of red, while
  the dark warm ground feels calm and lower-glare than cool blue-grey chrome.
- **No pure black or pure white:** `#16120F` ground and `#F2E9E1` ink avoid
  halation on dark screens and keep room for five tonal elevation steps.
- **Semantic colors are never the only signal:** checkboxes use a drawn check
  mark, icons accompany labels, and state also changes shape/border/position.
- **Every control boundary reaches 3:1** against the surfaces on both sides
  (`--c-line-control`); focus rings use a 2.5px token that stays >=2px after
  device-pixel rounding and reach >=6.3:1 against surfaces.
- **System preferences:** honor `prefers-reduced-motion` (no transitions),
  `prefers-contrast: more` (brighter muted text and outlines),
  `prefers-reduced-transparency` (remove glow) and `forced-colors: active`
  (native controls, system colors, visible borders).

## Typography

| Role        | Family           | Weight | Size / leading (rem)                   |
|-------------|------------------|--------|----------------------------------------|
| Tab title   | Instrument Sans  | 500    | .8125 / 1.25                           |
| Omnibox     | Instrument Sans  | 400    | .875 / 1.4                             |
| URL         | JetBrains Mono   | 400    | .75 / 1.5                              |
| Micro-label | JetBrains Mono   | 500    | .6875 / 1.25, tracking .14em, UPPER    |
| NTP hero    | Instrument Sans  | 600    | clamp(2.25rem, 5vw, 2.75rem) / 1.05    |
| NTP card h2 | Instrument Sans  | 600    | clamp(1.5rem, 2.5vw, 1.875rem) / 1.15  |
| NTP body    | Instrument Sans  | 400    | .9375 / 1.5                            |
| NTP search  | Instrument Sans  | 400    | 1rem / 1.5                             |
| NTP hint    | Instrument Sans  | 400    | .8125 / 1.5                            |
| NTP tile    | Instrument Sans  | 500    | .875 / 1.4                             |
| Footer/micro| JetBrains Mono   | 500    | .6875 / 1.5, tracking .12em, UPPER     |

Both families are OFL: bundle them with the browser (no network dependency),
subset to Latin + Latin Extended. Body copy never drops below 12px; primary
reading and input sizes are 14-16px.

## Spacing and shape

- Spacing scale: 4px based in `rem`: 0.25, 0.5, 0.75, 1, 1.25, 1.5, 2 rem.
- Radii: .5rem (small controls), .75rem (tabs, omnibox, buttons, cards), 1rem
  (NTP setup card and search).
- Toolbar height: 44. Tab strip height: 38. Bookmark bar: 30.
- Hit targets: WCAG 2.2 AA minimum 24x24 CSS px; our NTP primary actions,
  links, fields and tiles are >=44px tall, checkboxes are 24x24 inside a
  >=64px clickable row.
- Focus indicator: 2.5px solid ember (`--c-focus`), 2px offset; never rely on
  color alone. Reduced motion: zero-duration transitions.
- Layout: 39rem max content width, single-column flow with the footer in
  normal flow so it cannot cover focused content when zoomed.

## Icon set (drawn on 24 grid, 1.5 stroke)

back, forward, reload, stop, home, lock, tune (site controls), star, extensions,
downloads, profile, menu, plus, close, search, history, settings, pin, mute.

Status dots are the only filled shapes (6px).

## Component inventory

1. **Window frame** - custom caption area, draggable regions, Windows caption
   buttons restyled to Lava.
2. **Tab strip** - active / inactive / hovered tabs, close affordance, "+" button,
   overflow handling.
3. **Toolbar** - nav buttons (with disabled state), omnibox, extension area,
   profile avatar, menu button.
4. **Omnibox** - idle, focus ring, typing, security states (lock, info, warn),
   chip for extension/page actions.
5. **Bookmarks bar** - item, folder, overflow.
6. **New tab page** - wordmark, search field, quick tiles, footer status line.
7. **Menus** - app menu, context menus, tab context menu.
8. **Find bar** - in-page search.
9. **Bubbles** - downloads, permissions, profile.
10. **First-run setup** - default browser ask, ad blocker toggle (off by default),
    import from Chrome entry point.
11. **Dialogs** - settings pages stay Chromium's (light restyle deferred).

## Interaction states

| State    | Treatment                                              |
|----------|--------------------------------------------------------|
| hover    | `rgba(242,233,225,.06)` fill, ink unchanged            |
| active   | `--c-ember-soft` fill, ember indicator on the tab      |
| focused  | 2px `--c-focus` ring, offset 1px                        |
| disabled | 40% opacity, no hover                                  |
| selected | ember 2px top bar on tabs, ember text on the active item |

## Do / Don't

- Do keep one ember element per region - two accents fight.
- Do prefer tone steps over shadows.
- Don't put gradients anywhere except the ember glow behind the NTP mark.
- Don't use pure black or pure white; the ground and ink are warm.
- Don't mix icon styles: every glyph comes from the same 24px set.

## Open questions for M1

- Bundle Instrument Sans + JetBrains Mono as web fonts for `chrome://` pages,
  and use them in native Views UI where Chromium allows custom fonts.
- How far to restyle Chromium's built-in dialogs in M1 vs later.
- Whether the NTP tiles show real favicons (network) or drawn glyphs (offline,
  consistent) - drawn glyphs fit the "no external requests" stance.
