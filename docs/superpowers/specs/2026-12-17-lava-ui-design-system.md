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
| `--c-ground`     | `#16120F`              | window background                          |
| `--c-panel`      | `#201A16`              | toolbar, tab strip surface, menus           |
| `--c-panel-2`    | `#1A1512`              | raised/inactive tab, omnibox well           |
| `--c-line`       | `#33291F`              | hairlines, separators                      |
| `--c-line-strong`| `#4A3A2C`              | focus-adjacent borders, hovered outlines    |
| `--c-ink`        | `#F2E9E1`              | primary text                               |
| `--c-muted`      | `#9A8B7E`              | secondary text, URL, micro-labels           |
| `--c-ember`      | `#FF7A45`              | active tab, focus, accent dot              |
| `--c-ember-soft` | `rgba(255,122,69,.14)`  | active/hover fills, selection             |
| `--c-focus`      | `rgba(255,122,69,.45)`  | 2px focus ring                             |
| `--c-danger`     | `#E5533D`              | destructive actions                        |
| `--c-warn`       | `#E8A33D`              | warnings                                   |
| `--c-ok`         | `#8FBF7A`              | success, secure indicator                  |

Text on ember: `#16120F` (ground), never white.

## Typography

| Role        | Family           | Weight | Size / leading |
|-------------|------------------|--------|----------------|
| Tab title   | Instrument Sans  | 500    | 12.5 / 16      |
| Omnibox     | Instrument Sans  | 400    | 13.5 / 18      |
| URL         | JetBrains Mono   | 400    | 12 / 16        |
| Micro-label | JetBrains Mono   | 500    | 9.5 / 12, tracking .08em, UPPER |
| NTP hero    | Instrument Sans  | 600    | 44 / 46, tracking -0.03em |
| NTP search  | Instrument Sans  | 400    | 14 / 18        |
| Menu item   | Instrument Sans  | 400    | 13 / 18        |

Both families are OFL: bundle them with the browser (no network dependency),
subset to Latin + Latin Extended.

## Spacing and shape

- Spacing scale: 2, 4, 6, 8, 10, 12, 16, 20, 24, 32 (4-based).
- Radii: 6 (buttons, small controls), 10 (tabs, omnibox, panels), 14 (NTP cards).
- Toolbar height: 44. Tab strip height: 38. Bookmark bar: 30.
- Hit targets: minimum 28x28, icons centered on 24px grid.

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
