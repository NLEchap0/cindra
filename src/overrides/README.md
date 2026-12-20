# Cindra overrides

Cindra-owned source files that are copied into the Chromium checkout and
captured as patches (the checkout itself is never committed).

## new_tab_page/

Lava new tab page replacing Chromium's stock NTP HTML for Cindra:

- `new_tab_page.template.html` - HTML shell; `scripts/build-ntp-override.py`
  inlines `cindra_ntp.css` and the bundled fonts (base64 `data:` fonts) and
  writes the final `new_tab_page.html` for the checkout.
- `cindra_ntp.css` - Lava tokens, Instrument Sans / JetBrains Mono, focus
  rings, reduced-motion support, responsive tiles.
- `cindra_ntp.ts` - Italian/English strings, `/` to focus search, Escape to
  clear, clock in the footer, and the first-run setup card. No `innerHTML` so
  it is Trusted Types safe. It is installed as
  `chrome/browser/resources/new_tab_page/cindra_ntp.ts`, added to
  `all_ts_files` in `new_tab_page.gni` and to `optimize_webui_in_files` in
  `BUILD.gn` so the bundle is served as `cindra_ntp.js` (CSP: script-src
  'self'). The card is shown when load-time data has
  `cindraSetupPending = true`; its button sends
  `chrome.send('cindraCompleteSetup', [makeDefault, adblock])`, handled in
  `new_tab_page_ui.cc` (sets profile prefs `cindra.setup_complete` /
  `cindra.adblock_enabled`, and asks Windows to set Cindra as default browser
  when requested). The "Import from Chrome" link opens
  `chrome://settings/importData`.
- `chrome/browser/ui/webui/new_tab_page/new_tab_page_ui.cc` gets `data:` in
  its font-src CSP so the inline data-URI fonts load; styles are inline in
  the HTML (style-src 'unsafe-inline' is already allowed for WebUI).

The page is installed in the checkout by running
`python scripts/build-ntp-override.py --out <checkout>/chrome/browser/resources/new_tab_page/new_tab_page.html`,
copying `cindra_ntp.ts`, and patching `new_tab_page.gni`, `BUILD.gn` and
`new_tab_page_ui.cc`; it is then exported with `scripts/export-patch.ps1`.

## theme/

- `cindra_color_mixer.h` / `cindra_color_mixer.cc` - the Lava palette applied
  as the last `ui::ColorProvider` mixer (window frame, tab strip, toolbar,
  omnibox, bookmark bar, menus, bubbles, dialogs, text fields, status colors).
- Installed as `chrome/browser/ui/color/cindra_color_mixer.{h,cc}`, added to
  `chrome/browser/ui/color/BUILD.gn`, and called from
  `AddChromeColorMixers()` in `chrome/browser/ui/color/chrome_color_mixers.cc`
  after `AddNativeChromeColorMixer`.
