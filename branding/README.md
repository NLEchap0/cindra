# Cindra branding

Visual identity direction: **Lava** - warm dark, ember accent, premium and calm.

## Palette (from the chosen direction)

| Token      | Value     | Use                                   |
|------------|-----------|---------------------------------------|
| `ground`   | `#16120F` | app / window background               |
| `panel`    | `#201A16` | surfaces, toolbar, omnibox             |
| `ink`      | `#F2E9E1` | primary text and the C ring           |
| `muted`    | `#9A8B7E` | secondary text, micro-labels           |
| `ember`    | `#FF7A45` | the one accent: active tab, focus, dot |
| `line`     | `#33291F` | hairlines and borders                 |

## Type

- UI: **Instrument Sans** (Google Fonts)
- URL and micro-labels: **JetBrains Mono**

## Files

- `cindra-app-icon.svg` - app icon concept: an open "C" ring with an ember at its core.
- `cindra-wordmark.svg` - wordmark lockup on the dark ground.
- `cindra.ico` - multi-size Windows icon (16, 24, 32, 48, 64, 128, 256 px).
- `favicon.ico` - 16/24/32/48 px favicon built from `cindra.ico`.
- `png/cindra-<size>.png` - PNG exports used for tiles and web assets.
- `fonts/InstrumentSans-var.woff2`, `fonts/JetBrainsMono-var.woff2` - bundled
  OFL fonts (licence texts next to them); `chrome://` pages must not fetch
  fonts from the network.
- `make-icon.ps1` - regenerates `cindra.ico` from the Lava mark using GDI+.
- `export-assets.ps1` - exports the PNG frames and builds `favicon.ico`.

## Rules of thumb

- One idea per surface: the ember is an accent, never a fill.
- No gradients except the ember glow itself.
- Icons: 1.5px stroke, round caps, drawn on a 24px grid.
