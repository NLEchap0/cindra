# Cindra Extension and DevTools Compatibility Checklist

Run this checklist on every milestone build (M1 onward) before a build is marked as
"compatible". Its purpose is to prove that Chrome compatibility has not regressed.
A single FAIL in sections 1 to 4 blocks the milestone unless the team has recorded
an accepted exception (see section 6).

Scope source: `docs/superpowers/specs/2026-12-16-cindra-design.md` (full Chrome
extension compatibility, Web Store, DevTools, inspect, profile import). The fluidity
priority in that spec means a compatibility break caused by a performance decision
must be logged as a known regression, not silently accepted.

## 0. Test setup

- Machine: Windows 11 x64, the reference box (Ryzen 5 7430U, 31 GB RAM).
- Build under test: `chrome.exe` from the Cindra milestone build (the
  executable name is kept as `chrome.exe` for compatibility; the spec still
  mentions `cindra.exe`). Record the build ID, Chromium base version, and the
  commit hash of this repo.
- Baseline: the same profile and the same steps run on stable Chrome on the same
  machine. Chrome is the reference for "expected behaviour".
- Use a fresh profile for sections 1 to 3. Use a populated Chrome profile (a copy
  made from a real test profile, never the personal one) for section 4.
- Keep the Web Store reachable. Note in the report if a failure is a network problem
  (check the endpoints in the design spec: Web Store and component updates only).
- Record the Web Store extension IDs used. Take them from the store URL, the
  32-character string after `/detail/`, and paste them into the results table.

## 1. Extensions (Chrome Web Store)

### 1.1 Install and lifecycle

| ID    | Step                                                                                              | Pass condition                                                                                 |
|-------|---------------------------------------------------------------------------------------------------|------------------------------------------------------------------------------------------------|
| EXT-1 | Open the Web Store detail page of each test extension (section 1.3) and click "Add to Cindra".    | Install dialog shows the correct name, icon and permission list. No "unsupported browser" message. |
| EXT-2 | Accept the install.                                                                               | Extension appears at `chrome://extensions` (or the equivalent page) enabled, with no error badge. |
| EXT-3 | Restart Cindra fully (exit from the tray too).                                                    | Extension is still installed and enabled after restart.                                        |
| EXT-4 | Update one installed extension. Force the check with "Update" on `chrome://extensions`, or use an older version copy.  | Version number increases, the extension keeps its ID, and its storage data is still present afterwards. |
| EXT-5 | Disable the extension, then enable it again.                                                      | After disable: no toolbar icon, no content script runs on a matching page (check in DevTools). After enable: all behaviour in 1.2 returns without a restart. |
| EXT-6 | Remove the extension and reinstall it.                                                            | Clean install works. Removal asks for confirmation and clears the extension's storage.         |
| EXT-7 | Turn on "Allow in Incognito" for one extension and open an incognito window.                      | Extension works in incognito only when allowed. Off by default, same as Chrome.                |
| EXT-8 | Load an unpacked extension via "Load unpacked" (a local folder with a valid manifest).            | Loads, shows errors in its "Errors" button if the manifest is broken, and reloads on the reload button. |

### 1.2 Behaviour checks (run for each extension in 1.3)

For each extension, verify every item that applies to it:

- **SW**: the service worker starts. In `chrome://extensions`, the "service worker" link
  opens DevTools attached to it, with no uncaught error at startup. After 30 s idle
  the worker stops, and it wakes again when an event fires (click the toolbar icon or
  open a matching page).
- **POP**: the popup (or options page) opens from the toolbar and renders fully. No
  blank panel, no console error on open, and the layout stays inside the popup size.
- **CS**: the content script injects on a matching page. Check with the extension's
  visible effect, or with `document.querySelector` on a marker the extension adds, or
  via the "Sources" panel under the extension's isolated world.
- **STO**: `chrome.storage.local` persists after restart. Set a value in the popup,
  close and reopen Cindra, read it back.
- **ALM**: `chrome.alarms` fire. Use an extension that schedules an alarm, or set a
  short test alarm in the service worker console, and confirm the listener runs.
- **MSG**: messages between popup, content script and service worker arrive
  (`chrome.runtime.sendMessage`, `chrome.tabs.sendMessage`).
- **NET**: the extension's network requests succeed or are blocked as designed
  (visible in the Network panel of the page).

### 1.3 Representative extensions

Pick the exact version from the Web Store on the build day and record it. The ten
extensions cover the categories the spec calls out.

| #  | Extension (category)                              | Key behaviour to test                                                       | "Works" means                                                                                              |
|----|---------------------------------------------------|-----------------------------------------------------------------------------|------------------------------------------------------------------------------------------------------------|
| 1  | uBlock Origin Lite (ad blocker, MV3)              | Static rulesets, dynamic rules, badge count                                 | SW starts, popup shows the block count, a known ad domain on a test page is blocked (request shows as blocked in Network). Built-in ad blocker stays OFF on a fresh profile. |
| 2  | Bitwarden (password manager)                      | Content script autofill, popup vault, storage, native messaging (optional)  | Popup unlocks with the test account, autofill fills a test login form, `chrome.storage` persists after restart. |
| 3  | 1Password (password manager, content-script heavy)| Inline autofill, popup, storage                                             | Autofill button appears on a login form, fill works, popup opens without a console error.                  |
| 4  | React Developer Tools (dev tool)                  | DevTools panel injection, content script, hooks into page                   | The "Components" and "Profiler" tabs appear in DevTools on a React test page and show the component tree.  |
| 5  | Vue.js devtools (dev tool)                        | DevTools panel, background worker                                           | Vue panel appears on a Vue test page and lists components.                                                  |
| 6  | Dark Reader (content-script heavy, CSS injection) | Injects CSS and a script into every page, dynamic per-site settings          | Dark theme applies on a light test page, toggling per site works, no page breakage on the test site list.  |
| 7  | Vimium or Vimium C (keyboard, content script)     | Key listeners in every page, popup, options storage                          | `f` shows link hints on a test page, hints are clickable, options persist.                                 |
| 8  | Tampermonkey (userscripts, MV3)                   | Dynamic script registration, `GM_*` storage, options page                    | A test userscript runs on a matching URL, `GM_setValue` / `GM_getValue` persists, options page opens.      |
| 9  | Wappalyzer (page analysis, tabs API)              | `chrome.tabs`, content script, popup results                                 | Popup lists the expected technologies for a known test site.                                               |
| 10 | Google Translate extension (uses Google endpoints)| Context menu, content script, outgoing calls to Google                       | Context menu item appears, translation returns on a test selection. Expected to depend on Google endpoints; record the result, do not block the milestone on a Google-side outage. |

If a listed extension is no longer on the Web Store, swap it for another with the
same category and record the change in the results table.

### 1.4 Extensions with known risk (must be tested separately)

These depend on Google-hosted APIs or on OS/browser integration. Each one needs a
dedicated result line in the table. See section 2 for the API checks.

- Any extension using `chrome.identity.getAuthToken` or `launchWebAuthFlow` (Google
  sign-in). Expected: the flow reaches the consent screen. Failure caused by removed
  Google services is a known limitation (design spec, risks section), so record it as
  "known limitation" and keep it visible.
- Any extension that uses Google Cast, Google Drive APIs or GCM push. Same rule.

## 2. Manifest V3 and risky APIs

### 2.1 Manifest V3 baseline

- MV3-1: A minimal MV3 test extension (manifest `manifest_version: 3`, service worker
  background, one action, one content script) installs and runs. Its service worker
  starts on the first event.
- MV3-2: `declarativeNetRequest` static ruleset loads from `rule_resources`. Check
  that `chrome.declarativeNetRequest.getEnabledRulesets()` lists it.
- MV3-3: A manifest declaring `"manifest_version": 2` is rejected with the same
  behaviour as Chrome stable for the current Chrome version (Chrome no longer runs
  MV2 extensions). Record the exact message Cindra shows; it may differ from Chrome,
  which is acceptable only if it is a clear error and not a crash.
- MV3-4: `chrome.scripting.executeScript` and `chrome.scripting.registerContentScripts`
  work and survive a browser restart (registered scripts are persisted).
- MV3-5: `chrome.action.setBadgeText` and `setIcon` update the toolbar and survive a
  tab switch.
- MV3-6: `chrome.sidePanel` (if the build exposes it) opens from the action and from
  `chrome.sidePanel.open` inside a user gesture. Record "not exposed" as a fail only
  if Chrome exposes it on the same version.
- MV3-7: `chrome.offscreen.createDocument` creates a document and the document can
  run its script. Destroy it with `closeDocument`.

### 2.2 Risky APIs

Each API below is a separate test. Record PASS, FAIL, or KNOWN LIMITATION.

**chrome.identity**
- ID-1: `chrome.identity.getProfileUserInfo` returns an empty object (no sign-in) and
  does not throw.
- ID-2: `chrome.identity.launchWebAuthFlow` opens a window with the given URL and
  returns the redirect URL to the caller when the test page redirects to
  `chrome.identity.getRedirectURL()`.
- ID-3: `chrome.identity.getAuthToken` with a test OAuth client returns a token or the
  expected error. No crash, no hang beyond 10 s.
- Note: Google account features are out of scope (spec non-goals). ID-2 is the
  important one for third-party OAuth; ID-3 is a known limitation if it needs Google.

**chrome.storage.sync** (the spec and the request call it "syncStorage"; the real
API name is `chrome.storage.sync`; test that one)
- SYNC-1: `chrome.storage.sync.set` and `get` work within one profile, and return the
  same values after a restart.
- SYNC-2: `chrome.storage.sync.QUOTA_BYTES` and `QUOTA_BYTES_PER_ITEM` return the
  documented values (102400 and 8192).
- SYNC-3: With no sync service (no sign-in), the call still resolves and data stays
  local. It must not hang on a network timeout at startup.
- SYNC-4: `chrome.storage.onChanged` fires with the `sync` area name.

**Native messaging** (`chrome.runtime.connectNative`, `sendNativeMessage`)
- NM-1: A test host (a small Python or Node script that echoes JSON on stdin/stdout)
  is registered. Registration must use the Cindra registry path under
  `HKCU\Software\<vendor>\Cindra\NativeMessagingHosts\<host name>` (record the exact
  key used in the build). Chrome's own path must not be used.
- NM-2: `chrome.runtime.sendNativeMessage` returns the echoed reply.
- NM-3: `connectNative` port: send two messages, receive two replies, `disconnect`
  closes the host process (check Task Manager, no orphan process).
- NM-4: An unregistered host name returns `runtime.lastError` with "Specified native
  messaging host not found." and does not crash the browser.
- NM-5: The `allowed_origins` check rejects an extension ID that is not listed.

**declarativeNetRequest**
- DNR-1: A static ruleset with a block rule blocks the matching request (Network
  panel shows it as blocked by client).
- DNR-2: `updateDynamicRules` adds a redirect rule; the request is redirected.
- DNR-3: `getMatchedRules` (requires the `declarativeNetRequestFeedback` permission in
  an unpacked test extension) returns the matched rule ID.
- DNR-4: `chrome.declarativeNetRequest.MAX_NUMBER_OF_ENABLED_STATIC_RULESETS` and
  `GUARANTEED_MINIMUM_STATIC_RULES` return the same values as Chrome stable for the
  same Chromium base version. Record both values.
- DNR-5: Rules survive a browser restart (dynamic) and static rulesets stay enabled
  as configured.

## 3. DevTools and inspect

Run each item on a test page with a known DOM, a known JS error, a fetch request and
a React or plain JS interaction.

- DT-1 Open: F12 opens DevTools docked. Ctrl+Shift+I opens it. The right-click menu
  "Inspect" opens it focused on the clicked element. Undocked mode works ("Dock side"
  menu, all three positions).
- DT-2 Elements and inspect: "Inspect" (Ctrl+Shift+C) highlights an element on hover,
  and clicking it selects the element in the Elements panel with the correct node. Edit
  an attribute and see it change in the page.
- DT-3 Breakpoint: in Sources, set a line breakpoint in a test script, trigger it from
  the page, the debugger pauses, the Scope panel shows the local variables, and
  Continue resumes. Conditional breakpoint `i === 3` pauses only on that iteration.
- DT-4 Step: Step over, into, and out each move one step as expected on a 3-line function.
- DT-5 Network: the Network panel records a `fetch` and an XHR. Filter by "Fetch/XHR".
  Preserve log across navigation works. "Copy as cURL" produces a runnable command.
- DT-6 Console: `console.log` and `console.error` show with the right source link.
  An uncaught error shows the stack trace and a clickable source location. `$0` in
  the console refers to the selected element.
- DT-7 Performance trace: Record a 5 s trace while scrolling a heavy test page. The
  trace contains frames, a flame chart, and the Main thread. Frame rate numbers match
  within 10% of Chrome stable on the same page (this doubles as a fluidity check).
- DT-8 Memory: a heap snapshot is taken and loads. Record the size.
- DT-9 Extension DevTools: an extension's DevTools panel (React DevTools, 1.3 item 4)
  appears in the DevTools tab strip.
- DT-10 Settings: DevTools settings (`F1`) save and survive a restart.
- DT-11 Service worker DevTools: from `chrome://extensions`, the service worker link
  opens DevTools on the worker and the Console receives its logs.
- DT-12 Remote debugging: starting Cindra with `--remote-debugging-port=9222` serves
  `http://127.0.0.1:9222/json/version`. Open `chrome://inspect` on the same build and
  confirm the local target list is shown.
- DT-13 `chrome://inspect` lists the Cindra tabs and the extension targets. "inspect"
  on a target opens DevTools for it.

## 4. Profile migration

Use a test Chrome profile with known data: at least 20 bookmarks in 2 folders, 30
history entries, and 3 saved passwords for a test site. Record the counts before
migration.

- PM-1: `chrome://settings` (Import data) offers "Google Chrome" when Chrome is
  installed. The source list matches the profile data that exists.
- PM-2: Import bookmarks only. Count after import equals the source count, folder
  structure is preserved, and no duplicate entries are created.
- PM-3: Import history only. The history page shows the imported entries with the
  original visit dates.
- PM-4: Import saved passwords only. The password manager shows the same entries.
  Passwords are not visible until the OS authentication prompt succeeds (Windows
  Hello or PIN). Autofill fills one imported login.
- PM-5: Import settings (search engine, homepage, start-up pages). Values match the
  source. Default search engine is Google, per the spec.
- PM-6: Import into a profile that already has data. Existing bookmarks stay; imported
  ones are added. No data loss in either direction.
- PM-7: Chrome must not be modified by the import. Its `Default` profile files
  (`Bookmarks`, `History`, `Login Data`) keep their hash before and after import. Record
  the SHA-256 of each file before and after. Cindra must only read them.
- PM-8: Extensions are not imported silently. The import either lists them for manual
  install or skips them, and the choice is shown to the user.
- PM-9: Import while Chrome is running. Cindra shows the locked-file message or copies
  the file, and does not corrupt either profile. Record which behaviour was observed.

**Implemented Cindra Chrome importer (1.1.3, patch `0021-cindra-chrome-importer`):**
detects Windows Chrome profiles in `%LOCALAPPDATA%\Google\Chrome\User Data`
and Linux profiles in `~/.config/google-chrome` (fallback `~/.config/chromium`)
from `Local State` (`profile.info_cache`, `last_used`,
`last_active_profiles`) with a directory scan fallback; copies `History`,
`Login Data`, `Login Data For Account`, `Web Data` and `Network/Cookies` plus
SQLite sidecars to a temp directory before opening (so PM-7/PM-9 never write
to Chrome's files); imports bookmarks (toolbar/other/synced roots, folders,
clear and encrypted local/account stores with backup fallbacks), history,
passwords (legacy Windows DPAPI + `v10` AES-256-GCM and app-bound `v20`
AES-256-GCM after one elevated helper/UAC confirmation; Linux `v10` basic
store), cookies and sign-in sessions (plain/v10/v20 through `CookieManager`,
including session cookies, attributes and partition keys), search engines and
homepage. On Windows Chrome holds an exclusive lock on `Network/Cookies` while
running: 1.1.3 preflights the database before UAC/importer work, aborts the
import without touching data, and shows a bilingual locked-file message asking
to close Chrome completely and retry; cookie read/skip failures are shown in the
dialog instead of silent success. The Settings dialog lists Chrome profiles
with their names, automatically includes `HOME_PAGE` when the user imports any
supported item, shows a default-on **Cookie e sessioni di accesso / Cookies and
sign-in sessions** checkbox, and a bilingual IT/EN note explaining the
temporary copy, close-Chrome requirement and UAC/keyring behavior. Explicit
limitations: canceling UAC leaves `v20` entries in Chrome (the import
continues with a skipped-cookie warning); Linux `v11` keyring-protected
passwords/cookies are skipped with a warning; Snap/Flatpak Chrome paths are not
scanned; startup pages and autofill data are not imported; Chrome
Beta/Dev/Canary directories are not detected. PM-1..PM-9 remain manual
verification gates on a disposable Chrome profile; automated coverage includes
the locked/unlocked Windows cookie tests, dialog UI checks and 1.1.3 Linux
Chrome import smoke evidence.

## 5. Pass/fail results table (template)

Copy this table per build. One row per check. Use `PASS`, `FAIL`, `KNOWN LIMITATION`,
or `N/A` (with reason).

| Build | Date | Tester | Chromium base | Commit |
|-------|------|--------|---------------|--------|
|       |      |        |               |        |

| Section | ID    | Item                                | Result | Chrome stable result | Evidence (file or link) | Notes |
|---------|-------|-------------------------------------|--------|----------------------|-------------------------|-------|
| 1.1     | EXT-1 | Web Store install (ext: ____ )      |        | PASS                 |                         |       |
| 1.1     | EXT-4 | Update keeps ID and storage         |        | PASS                 |                         |       |
| 1.1     | EXT-5 | Disable and enable without restart  |        | PASS                 |                         |       |
| 1.2     | SW    | Service worker starts (ext: ____ )  |        | PASS                 |                         |       |
| 1.2     | POP   | Popup opens and renders (ext: ____) |        | PASS                 |                         |       |
| 1.2     | CS    | Content script injects (ext: ____)  |        | PASS                 |                         |       |
| 1.2     | STO   | storage.local persists restart      |        | PASS                 |                         |       |
| 1.2     | ALM   | alarms fire (ext: ____)             |        | PASS                 |                         |       |
| 1.3     | 1-10  | Representative extensions (per row) |        | PASS                 |                         |       |
| 2.1     | MV3-1 | Minimal MV3 extension runs          |        | PASS                 |                         |       |
| 2.1     | MV3-2 | DNR static ruleset loads            |        | PASS                 |                         |       |
| 2.1     | MV3-4 | Registered scripts survive restart  |        | PASS                 |                         |       |
| 2.2     | ID-2  | launchWebAuthFlow redirect          |        | PASS                 |                         |       |
| 2.2     | SYNC-1| storage.sync set/get after restart  |        | PASS                 |                         |       |
| 2.2     | NM-2  | sendNativeMessage echo              |        | PASS                 |                         |       |
| 2.2     | NM-4  | Unregistered host error             |        | PASS                 |                         |       |
| 2.2     | DNR-1 | Static block rule blocks request    |        | PASS                 |                         |       |
| 2.2     | DNR-4 | MAX rulesets and minimum rules      |        | PASS                 |                         |       |
| 3       | DT-1  | DevTools open (all methods)         |        | PASS                 |                         |       |
| 3       | DT-2  | Inspect selects element             |        | PASS                 |                         |       |
| 3       | DT-3  | Breakpoint and conditional          |        | PASS                 |                         |       |
| 3       | DT-5  | Network panel records fetch/XHR     |        | PASS                 |                         |       |
| 3       | DT-6  | Console logs and error locations    |        | PASS                 |                         |       |
| 3       | DT-7  | Performance trace within 10%        |        | PASS                 |                         |       |
| 3       | DT-12 | Remote debugging port serves JSON   |        | PASS                 |                         |       |
| 4       | PM-2  | Bookmarks import count and folders  |        | PASS                 |                         |       |
| 4       | PM-3  | History import with dates           |        | PASS                 |                         |       |
| 4       | PM-4  | Passwords import, OS auth, autofill |        | PASS                 |                         |       |
| 4       | PM-7  | Source Chrome profile unchanged     |        | PASS                 |                         |       |

Summary line for the milestone report:
`Compatibility: X PASS / Y FAIL / Z KNOWN LIMITATION / N N/A, out of T checks. Build: ____.`

## 6. Failure handling and exceptions

- A FAIL on any EXT, SW, CS, STO, DNR, NM (except NM-4 wording), DT-1 to DT-6, PM-2, PM-4,
  or PM-7 blocks the milestone.
- A FAIL on a Google-dependent item (identity with Google, Google Translate endpoints,
  Google Cast, GCM) is recorded as KNOWN LIMITATION only if the design spec's risk
  section already covers it. Otherwise it is a FAIL.
- A FAIL caused by a fluidity or memory decision (for example, a background-tab freeze
  that breaks an extension timer) is logged as a regression with a link to the
  decision. It goes to the milestone owner for an explicit accept or reject. It is not
  closed by the tester.
- Any exception must name the owner, the reason, and the milestone where it is revisited.

## 7. How to record evidence

Store evidence in `docs/evidence/<build-id>/` only for small files (under 2 MB). Do not
commit profile data, passwords, cookies, or session exports (repo rules). Put large
traces and heap snapshots in the shared test store and link them in the table.

- **Screenshots**: PNG, full window, taken with Win+Shift+S or the Cindra capture
  tool. Name: `<ID>-<short-desc>.png`, for example `DT-2-inspect-selects-button.png`.
  Crop out the Windows account name and any personal bookmarks bar before saving.
- **Console logs**: Export the Console panel (right-click, "Save as...") and name it
  `<ID>-console.log`. For SW logs, export from the service worker DevTools.
- **Network**: "Save all as HAR with content" only on the test profile. Check the file
  for cookies or tokens before saving. Strip them or use "Save as HAR without content"
  if the page is logged in.
- **Performance trace**: Export the `.json` trace from the Performance panel. Name
  `DT-7-trace-<page>.json`.
- **Extension state**: Screenshot of `chrome://extensions` with the version numbers
  visible, plus the output of the minimal test extension's logs.
- **Native messaging**: Save the host's stdout/stdin log and the registry key export
  (`reg export` of the key only), named `NM-<n>-registry.reg`.
- **Import**: File hashes before and after (PowerShell `Get-FileHash -Algorithm SHA256`),
  saved to `PM-7-hashes.txt`.

Every evidence file must be linked in the results table row for its ID. A PASS without
evidence is recorded as "PASS (no evidence)" and counts as a FAIL for the milestone.

Each run is archived in the build folder with the results table, the list of extension
versions, and the Chromium base version. Re-run only the failing IDs after a fix, and
keep the failed run's evidence next to the re-run.
