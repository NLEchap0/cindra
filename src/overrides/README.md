# Cindra overrides

Cindra-owned source files that are copied into the Chromium checkout and
captured as patches (the checkout itself is never committed).

## new_tab_page/

Lava new tab page replacing Chromium's stock NTP HTML for Cindra:

- `new_tab_page.template.html` - semantic HTML shell (hero -> setup -> search ->
  tiles -> footer); `scripts/build-ntp-override.py` inlines `cindra_ntp.css`,
  the bundled fonts (base64 `data:` fonts) and the transpiled JS, and writes
  the final `new_tab_page.html` for the checkout.
- `cindra_ntp.css` - Lava tokens (warm surface ramp, 3:1 control borders,
  ember focus rings), Instrument Sans / JetBrains Mono, rem-based responsive
  layout, reduced-motion, high-contrast, reduced-transparency and
  forced-colors support.
- `cindra_ntp.ts` - Italian/English strings, localized `lang`/title, `/` to
  focus search (ignores modifiers and IME composition), Escape/clear button,
  `<time>` clock, and the first-run setup card. No `innerHTML` so it is
  Trusted Types safe. `scripts/build-ntp-override.py` transpiles it with the
  checkout's TypeScript compiler and inlines the JS into the HTML (no third
  Rollup bundle; WebUI's optimizer supports only two entries). The C++ CSP
  allows the inline script by its exact SHA-256 hash - regenerate the hash
  with the script and update `new_tab_page_ui.cc` if the JS changes
  (`script-hash consistency` is checked by `scripts/tests/script-checks.ps1`).
  The card is shown when load-time data has `cindraSetupPending = true`; its
  button sends `chrome.send('cindraCompleteSetup', [makeDefault, adblock])`,
  handled in `new_tab_page_ui.cc` (sets profile prefs `cindra.setup_complete`
  / `cindra.adblock_enabled`, and asks Windows to set Cindra as default
  browser when requested). After hiding the card, focus moves to the search
  field. The "Import bookmarks" link opens `chrome://settings/importData`.
- `chrome/browser/ui/webui/new_tab_page/new_tab_page_ui.cc` gets `data:` in
  its font-src CSP so the inline data-URI fonts load; styles are inline in
  the HTML (style-src 'unsafe-inline' is already allowed for WebUI).

The page is installed in the checkout by running
`python scripts/build-ntp-override.py --out <checkout>/chrome/browser/resources/new_tab_page/new_tab_page.html`,
copying `cindra_ntp.ts`, and patching `new_tab_page.gni`, `BUILD.gn` and
`new_tab_page_ui.cc`; it is then exported with `scripts/export-patch.ps1`.

## theme/

- `cindra_color_mixer.h` / `cindra_color_mixer.cc` - the Lava palette applied
  as the last `ui::ColorProvider` mixer. It maps the full Material 3 system
  role set (so Settings, bubbles and WebUI share the warm dark surfaces and
  paired contrast) plus window frame, tab strip, toolbar, omnibox, bookmark
  bar, menus, dialogs, text fields and semantic status colours.
- Installed as `chrome/browser/ui/color/cindra_color_mixer.{h,cc}`, added to
  `chrome/browser/ui/color/BUILD.gn`, and called from
  `AddChromeColorMixers()` in `chrome/browser/ui/color/chrome_color_mixers.cc`
  after `AddNativeChromeColorMixer`.
