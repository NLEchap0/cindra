<div align="center">

<img src="branding/cindra-app-icon.svg" alt="Cindra logo: a warm ember dot inside a C-shaped arc" width="96" height="96">

# Cindra

**A calm, fast, privacy-respecting browser for Windows — powered by Chromium.**

[English](README.md) · [Italiano](README.it.md)

[![Latest release](https://img.shields.io/github/v/release/NLEchap0/cindra?include_prereleases&label=release&style=flat-square)](https://github.com/NLEchap0/cindra/releases)
[![Status: developer preview](https://img.shields.io/badge/status-developer-preview-FF7A45?style=flat-square)](#download-and-installation)
[![Chromium 162](https://img.shields.io/badge/Chromium-162.0.8223.0-201A16?style=flat-square&logo=chromium&logoColor=F2E9E1)](https://www.chromium.org/)
[![Windows 10/11 x64](https://img.shields.io/badge/platform-Windows%2010%2F11%20x64-85705C?style=flat-square&logo=windows&logoColor=F2E9E1)](#system-requirements)
[![License: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-201A16?style=flat-square)](LICENSE)

</div>

Cindra is a Windows browser built on Chromium 162. It keeps everything you expect from Chrome — extensions, the Web Store, DevTools, inspect, profiles and the familiar browsing engine — and removes the noise: no sign-in or sync, no telemetry, no AI features, a calmer interface and much lower memory use without closing your tabs.

<img src="docs/evidence/ui-ux/after/build-window.png" alt="Cindra browser window on first run: warm dark Lava interface with the Cindra welcome card and search bar" width="100%">

> [!IMPORTANT]
> **Cindra 1.1.3 is available without a publicly trusted Authenticode certificate for now** (maintainer decision). The [Releases page](https://github.com/NLEchap0/cindra/releases) publishes an **unsigned** Windows installer and a **self-signed test** installer plus real Linux `.deb`/`.tar.gz` packages. Windows will warn that the publisher is unknown. Publicly trusted signing and trusted update activation remain the next step. See [Download and installation](#download-and-installation).

## Why Cindra?

- **Familiar by design.** Chromium 162 underneath, with Chrome extensions, the Chrome Web Store, DevTools, inspect, passwords, autofill, PDF viewing and printing.
- **A calmer interface.** The warm dark **Lava** theme runs across the new tab page, first-run setup, native browser chrome and Settings, with one ember accent for action and focus.
- **Much less memory, same open tabs.** Cindra returns hidden tabs' memory to Windows while keeping the pages alive. Switch back and your page, scroll position, form input and login are still there.
- **Quiet by default.** No account, no sync, no metrics or crash uploads, no Google AI, no Translate/Compose, no background mode or prewarming. Safe Browsing, component updates and the Web Store stay available. Search suggestions, Google error pages, password leak checks and other data-sending settings are off by default, and the Google/sync/AI Settings pages are removed or hidden.
- **Help when you ask for it.** A built-in ad blocker is bundled and off by default, and a practical importer brings your bookmarks, history, saved passwords and settings over from Chrome without touching Chrome's files.
- **Italian and English first-class.** New tab, first-run setup and Cindra's Settings additions follow your system language.
- **Accessible by construction.** Designed for WCAG 2.2 AA: readable contrast, visible focus rings, comfortable targets, keyboard support, reduced motion, high contrast and forced colors, reflow down to 320px and 200% text size.

## Features

### The Lava interface

- Warm five-step dark surfaces (never pure black) with one ember accent used only for action, focus and live state.
- Semantic status colours paired with shape and text, never colour alone.
- Accessible from the start: 4.5:1 text contrast, 3:1 control boundaries, visible ember focus rings, 44px primary actions and 24px checkboxes.
- System preferences respected: reduced motion, higher contrast, reduced transparency and Windows High Contrast (forced colors).
- Native polish: a compact 38px tab strip, 44px toolbar, 30px bookmarks bar, softer 12px radii, 13px medium tab titles and rounded caption glyphs. Toolbar, tab strip, bookmark bar, menus, dialogs, Settings and bubbles all share the same palette.
- Responsive all the way down to 320px wide windows and up to 200% text size.

### Memory without losing your place

By default Cindra **does not discard background tabs**. Hidden tabs are frozen, their caches are purged, and their resident memory is gently returned to Windows while the page stays alive. Returning to a tab restores it instantly — no reload, no lost form input, no discarded session. Memory Saver is still available in Settings if you prefer a more aggressive trade-off.

Measured on 20 real websites, after a 45-second settle, 3 runs, fresh profile, Windows 11 x64:

| Metric (median) | Cindra 0.1.0 | Chrome stable 159 | Change |
|---|---:|---:|---:|
| Private working set (Task Manager memory) | **525 MB** | 1,951 MB | **-73.1%** |
| Total working set | **1,081 MB** | 4,105 MB | **-73.7%** |
| Private commit | 2,316 MB | 2,430 MB | -4.7% |
| Processes / renderers | 36 / 28 | 40 / 31 | -4 / -3 |
| Paired startup | 944 ms | 984 ms | -40 ms |

Measurements depend on your machine, network and the sites you open. Sessions stay intact: hidden tabs keep their DOM, JavaScript state, form values and history, and are never automatically discarded by default.

### Privacy on your terms

- Sign-in, sync, Google account integration and the browser GCM driver are disabled.
- Metrics, UKM and crash uploads are disabled.
- Google AI Mode, Lens, Translate, Compose and Optimization Guide are removed or disabled; the dead AI entry is gone from Settings.
- Background mode, prewarming, omnibox prerendering and search preloading are off.
- Google remains the default search engine (you can change it in Settings), and Safe Browsing and component updates stay enabled.
- Cindra's version is shown next to Chromium in Settings → About and on `chrome://version` (`Cindra 1.1.3 (Chromium 162.0.8223.0)`).

### Ad blocking, off until you choose it

A self-contained ad blocker is built into Cindra and **disabled by default**. Enable it once from first-run setup or later in **Settings → Privacy → Block ads and trackers**.

- Blocks known advertising and tracking domains with Chromium's built-in `declarativeNetRequest` engine.
- Ships a compact, self-authored domain list — no third-party filter list, no host permissions, no background page.
- Works completely offline and updates only together with Cindra.
- Turning the switch off removes the bundled blocker again.

### Switch from Chrome in a few clicks

Open **Settings → Import bookmarks and settings** and choose Google Chrome. Cindra detects your Chrome profiles and imports:

- Bookmarks (toolbar, other bookmarks and mobile bookmarks, including folder structure; clear and encrypted local/account bookmark stores)
- Browsing history with original visit dates
- Saved passwords (Windows DPAPI + `v10` and app-bound `v20`; Linux clear data and `v10` basic store), ready for autofill
- Cookies and sign-in sessions (persistent and session cookies, `HttpOnly`, `Secure`, `SameSite`, priorities and partition keys), enabled by default
- Search engines and homepage

Chrome's database files are copied to a temporary folder before reading, so **Chrome is never modified**. Your existing Cindra bookmarks and data are kept while imported items are added. The importer is available on Windows and Linux (Linux detects `~/.config/google-chrome` and `~/.config/chromium`).

A few limits are worth knowing: on Windows, canceling the UAC confirmation leaves app-bound (`v20`) entries in Chrome and the rest of the import continues; on Linux, `v11` entries protected by the desktop keyring are skipped with a warning; startup pages are not imported; Snap/Flatpak Chrome paths are not scanned yet; and extensions are never imported silently.

### Guided setup, Cindra backups and quick links

First launch opens a step-by-step Cindra onboarding wizard (no Chrome sign-in or feature-showcase pages): welcome, default browser, import from a browser or from a Cindra backup, optional ad blocker, search engine and quick links. The default-browser choice is applied immediately through the proper Windows default-browser flow.

Cindra can export a password-encrypted **format v2** `.cindra.json` backup of bookmarks, history, settings (including ad blocker, homepage, startup pages and quick links), search engines and **cookies/sign-in sessions**, and merge it into another Cindra profile from **Settings → Profile and backup**. The whole backup is encrypted with AES-256-GCM and a password-derived scrypt key; wrong passwords and tampered files are rejected, and the password is never saved. Legacy v1 plaintext backups remain importable. Browser passwords, open tabs and localStorage/IndexedDB/sessionStorage are not included; if you lose the backup password the file cannot be recovered.

The new tab page starts with **WebDev Innovations** (`https://www.webdevinnovations.ch/`) and **Cindra** (`https://cindra.webdevinnovations.ch/`) quick links. Use **Customize quick links** to add, edit, reorder or remove sites; changes are saved locally and included in Cindra backups.

### Built on Chromium 162

- Chrome extensions and the Chrome Web Store
- DevTools and Inspect
- Bookmarks, history, downloads, incognito, password manager and autofill
- PDF viewing and printing
- Widevine enabled in the build for streaming services (playback verification is part of release testing)
- Italian and English for Cindra's own UI; the rest of the browser follows Chromium's localisation

## Screenshots

<p align="center">
  <img src="docs/evidence/ui-ux/after/ntp-home-1280.png" alt="Cindra new tab page with the Lava palette, search field and six quick links" width="420">
  <img src="docs/evidence/ui-ux/after/ntp-home-390.png" alt="Cindra new tab page at a narrow window width" width="215">
</p>
<p align="center">
  <img src="docs/evidence/ui-ux/after/settings-1280.png" alt="Cindra Settings in the warm dark Lava theme, without the AI section" width="420">
  <img src="docs/evidence/ui-ux/after/ntp-first-run-390.png" alt="Cindra first-run setup card at a narrow window width" width="215">
</p>

More captures (desktop, 390px and 320px reflow, 200% text size) are in [`docs/evidence/ui-ux/`](docs/evidence/ui-ux/README.md).

## Download and installation

Cindra **1.1.3** is attached to the [1.1.3 release](https://github.com/NLEchap0/cindra/releases/tag/v1.1.3%2Bchromium.162.0.8223.0) for Windows x64 and Linux x64. Because there is no publicly trusted Authenticode certificate yet, the Windows artifacts are **unsigned** or **self-signed test builds**, clearly named:

> [!WARNING]
> The Windows installers are **not signed with a publicly trusted certificate**: SmartScreen will show an “Unknown publisher” warning. Only run them if you understand that, and verify the SHA-256 first:
> `a940d5199ecb660d89b73b9908f30841ca9f72f0e0dd63e7c2f7b906740aa1c4  CindraSetup-1.1.3-x64-unsigned.exe`

- **Windows unsigned:** `CindraSetup-1.1.3-x64-unsigned.exe` (+ `.sha256`) from the [Releases page](https://github.com/NLEchap0/cindra/releases), or [build from source](CONTRIBUTING.md).
- **Windows self-signed test build:** `CindraSetup-1.1.3-x64-selfsigned.exe` (+ `.sha256`), `Cindra-Test-Root.cer`, `Cindra-Test-CodeSigning.cer`. Only trust `Cindra-Test-Root.cer` manually on a test machine; it is not a substitute for a public Authenticode certificate.
- **Linux x64:** real `.deb` and portable `.tar.gz` packages built from Chromium 162 + the Cindra patch series:
  - `cindra_1.1.3+chromium.162.0.8223.0_amd64.deb` — `sudo apt install ./cindra_1.1.3+chromium.162.0.8223.0_amd64.deb`, then run `cindra`;
  - `cindra-1.1.3-linux-x64.tar.gz` — extract, then `./install.sh` or `./bin/cindra`;
  - `cindra-1.1.3-linux-x64.sha256` — verify both packages with `sha256sum -c`.
  - Verified in Ubuntu 24.04 x64 (package checks 40/40, UI IT/EN 17/17, accessibility 43/43, ad-block 10/10, session 9/9, compatibility 12/12, privacy 0 unexpected hosts, real `dpkg -i` upgrade 1.1.2 → 1.1.3 preserving config, Linux Chrome import smoke with plaintext and v10 cookies). Limits: on Windows Chrome must be completely closed to import cookies/sessions (Cindra shows a clear locked-file message if Chrome is running); Linux Chrome keyring v11 entries are skipped, working-set trim is Windows-only, Linux updates are package-manager/manual, no Linux PGO/ThinLTO yet, desktop VM/Wayland/GPU/Widevine validation pending.
- **Update/release infrastructure:** automatic/manual updater scripts, signed-feed validation with pinned publisher, rollback and a profile data-continuity guard are implemented and tested offline; activation awaits a publicly trusted certificate. SBOM (`cindra-1.1.3-sbom.cdx.json`), release metadata and licence bundle are attached to the release.
- **Code signing policy:** free code signing provided by [SignPath.io](https://about.signpath.io), certificate by [SignPath Foundation](https://signpath.org). See [`docs/code-signing-policy.md`](docs/code-signing-policy.md) for roles, approval and verification; the SignPath workflow is `.github/workflows/signpath-sign.yml`. Publicly trusted signing and trusted automatic updates are the next step; watch Releases.
- **Release notes and evidence:** [`docs/releases/v1.1.3.md`](docs/releases/v1.1.3.md) and [`docs/evidence/v1.1.3-2026-12-24/`](docs/evidence/v1.1.3-2026-12-24/README.md).

## Compatibility at a glance

| Capability | Status in 1.1.3 |
|---|---|
| Chrome extensions / Web Store | Chromium extension support included; automated MV3, DNR, service worker, storage and DevTools checks pass; full manual Web Store pass is on the release checklist |
| DevTools and Inspect | Included from Chromium |
| Bookmarks, history, downloads, incognito, passwords, autofill, PDF, print | Included from Chromium |
| Import from Chrome | Windows and Linux: bookmarks (clear/encrypted/account stores), history, `v10`/`v20` saved passwords, cookies and sign-in sessions (Clear/v10/v20), search engines and homepage; Chrome files are copied and left untouched |
| Onboarding, backups and quick links | Six-step Cindra wizard (default browser, browser/backup import, ad blocker, search engine, quick links); password-encrypted `.cindra.json` v2 export/import including cookies/sessions (AES-256-GCM/scrypt, legacy v1 import still supported; no browser passwords/tabs/localStorage); add/edit/reorder/remove quick links |
| Ad blocking | Opt-in bundled blocker, off by default; controlled from first-run setup and Settings → Privacy |
| Widevine streaming | Enabled in the build; playback verification pending |
| Sync, sign-in, Google AI, Translate/Compose | Intentionally not included |

## System requirements

| | |
|---|---|
| Operating system | Windows 10 or Windows 11, 64-bit (developed and tested on Windows 11 x64) |
| Architecture | x64 |
| Display | 1280×720 or larger recommended; interface reflows down to 320px and supports 200% text size |
| Languages | Italian and English for Cindra's new tab, setup and Settings additions; the rest follows Chromium's system language |
| Profile data | Stored locally in your Windows user profile |

## FAQ

**Is Cindra just Chrome with a different skin?**
No. Cindra is a Chromium downstream with its own Lava interface, accessibility work, privacy defaults, memory policy, optional ad blocker, Chrome importer and release tooling. The rendering engine and compatibility foundation are Chromium's, by design.

**Does Cindra collect my data?**
No accounts, no sync, and metrics/UKM/crash uploads are disabled. Safe Browsing and component updates stay enabled, and Google is the default search engine (searches go to Google when you search). You can change the search engine in Settings.

**Will my Chrome extensions work?**
Cindra includes Chromium's extension system and the Chrome Web Store. Automated checks cover MV3, declarativeNetRequest, service workers, storage and DevTools; the full manual Web Store checklist is part of release verification. Please report anything that does not work.

**Does Cindra throw away my background tabs to save RAM?**
No — automatic tab discarding is off by default. Hidden tabs are frozen and their resident memory is released to Windows, but the session stays alive. If you prefer maximum RAM savings over instant tab switching, you can enable Memory Saver in Settings → Performance.

**Can I import my existing Chrome data?**
Yes. Settings → Import bookmarks and settings lists your Chrome profiles and brings over bookmarks (including encrypted/account stores), history, saved passwords (`v10` and `v20`), cookies and sign-in sessions, search engines and homepage. Chrome is never modified. On Windows, close Chrome completely before importing cookies and sign-in sessions: while Chrome is running its cookie database is locked, and Cindra shows a clear message asking you to close Chrome and retry instead of pretending the import succeeded. Non-cookie items can still be imported while Chrome is running. On Windows one UAC confirmation may be requested for `v20` data (canceling leaves it in Chrome); on Linux clear data and `v10` basic-store entries import, while `v11` desktop-keyring entries are skipped with a warning. Startup pages are not imported.

**Is the ad blocker on by default?**
No. It is off on a fresh profile until you enable it in first-run setup or Settings → Privacy. Turning it off again removes the bundled blocker.

**Where is the installer?**
Cindra 1.1.3 has an **unsigned installer** (`CindraSetup-1.1.3-x64-unsigned.exe`) and a self-signed test installer on the [Releases page](https://github.com/NLEchap0/cindra/releases). Because neither uses a publicly trusted Authenticode certificate, Windows will show an "Unknown publisher" warning; verify the SHA-256 before running. Publicly trusted signing and trusted automatic updates are still being prepared.

**Which languages does Cindra support?**
Cindra's new tab page, six-step onboarding wizard, backup/quick-links/Profile & backup pages, ad-blocker Settings strings and Chrome import bookmark group are localised in Italian and English and follow your system language. The rest of the interface uses Chromium's localisation.

**Is Cindra affiliated with Google?**
No. Cindra is an independent project based on the open-source Chromium project. Chrome and Google are trademarks of Google LLC.

## Contributing

Contributions, bug reports, accessibility findings, translations and testing are welcome.

- Read [`CONTRIBUTING.md`](CONTRIBUTING.md) for build instructions, repository layout, patch workflow and the test suite.
- Open an [issue](https://github.com/NLEchap0/cindra/issues) to report a bug or request a feature. Include your Windows version, Cindra/Chromium version, steps to reproduce and expected/actual behaviour.
- UI and accessibility standards are in [`docs/quality-standards.md`](docs/quality-standards.md); compatibility and release gates are in [`docs/extension-compat-checklist.md`](docs/extension-compat-checklist.md) and [`docs/release-checklist.md`](docs/release-checklist.md).
- Privacy commitments are in [`PRIVACY.md`](PRIVACY.md); vulnerability reporting is in [`SECURITY.md`](SECURITY.md); the path to 1.0 is in [`docs/roadmap-1.0.md`](docs/roadmap-1.0.md).

## Credits and license

Cindra is based on [The Chromium Projects](https://www.chromium.org/), Copyright The Chromium Authors, under the BSD 3-Clause License. Cindra-specific changes are Copyright 2026 The Cindra Authors. See [`LICENSE`](LICENSE) for the full text.

Bundled fonts: [Instrument Sans](https://github.com/Instrument/instrument-sans) and [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono), both under the SIL Open Font License (see [`branding/fonts/`](branding/fonts/)). Cindra is not affiliated with or endorsed by Google LLC.

<div align="center">
  <sub>Made with warmth and restraint · <a href="README.it.md">Leggi in italiano</a></sub>
</div>
