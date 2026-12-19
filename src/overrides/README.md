# Cindra overrides

Cindra-owned source files that are copied into the Chromium checkout and
captured as patches (the checkout itself is never committed).

## new_tab_page/

Lava new tab page replacing Chromium's stock NTP HTML for Cindra:

- `new_tab_page.html` - replaces
  `chromium/src/chrome/browser/resources/new_tab_page/new_tab_page.html`.
- `cindra_ntp.css` - Lava tokens, Instrument Sans / JetBrains Mono, focus
  rings, reduced-motion support, responsive tiles.
- `cindra_ntp.js` - Italian/English strings, `/` to focus search, Escape to
  clear, clock in the footer. No `innerHTML` so it is Trusted Types safe.

Fonts (`branding/fonts/InstrumentSans-var.woff2` and
`JetBrainsMono-var.woff2`) are copied next to the pages as
`cindra-instrument-sans.woff2` and `cindra-jetbrains-mono.woff2` and listed in
`static_files` of `chrome/browser/resources/new_tab_page/BUILD.gn`, together
with the CSS and JS files, so the NTP loads only from `chrome://newtab/`
(CSP: script-src 'self', font-src 'self').

The page is installed in the checkout by copying these files and patching
`BUILD.gn`; it is then exported with `scripts/export-patch.ps1`.

## theme/

- `cindra_color_mixer.h` / `cindra_color_mixer.cc` - the Lava palette applied
  as the last `ui::ColorProvider` mixer (window frame, tab strip, toolbar,
  omnibox, bookmark bar, menus, bubbles, dialogs, text fields, status colors).
- Installed as `chrome/browser/ui/color/cindra_color_mixer.{h,cc}`, added to
  `chrome/browser/ui/color/BUILD.gn`, and called from
  `AddChromeColorMixers()` in `chrome/browser/ui/color/chrome_color_mixers.cc`
  after `AddNativeChromeColorMixer`.
