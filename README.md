<div align="center">

<img src="branding/cindra-app-icon.svg" alt="Cindra logo: warm ember dot inside a C-shaped arc" width="96" height="96">

# Cindra

**A calm, fast, privacy-respecting browser for Windows — powered by Chromium.**

[English](README.md) · [Italiano](README.it.md)

[![Latest release](https://img.shields.io/github/v/release/NLEchap0/cindra?include_prereleases&label=release&style=flat-square)](https://github.com/NLEchap0/cindra/releases)
[![Status: developer preview](https://img.shields.io/badge/status-developer-preview-FF7A45?style=flat-square)](#project-status)
[![Chromium 162](https://img.shields.io/badge/Chromium-162.0.8223.0-201A16?style=flat-square&logo=chromium&logoColor=F2E9E1)](https://www.chromium.org/)
[![Windows 10/11 x64](https://img.shields.io/badge/platform-Windows%2010%2F11%20x64-85705C?style=flat-square&logo=windows&logoColor=F2E9E1)](#system-requirements)
[![License: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-201A16?style=flat-square)](LICENSE)

</div>

> [!IMPORTANT]
> **Cindra is in early developer preview.** There is no signed Windows installer yet — Cindra does not publish unsigned binaries. The current `0.1.0` tag is a **source release** for testers and contributors; the signed installer, automatic updater and bundled ad blocker are the next milestones. [See what's ready today.](#project-status)

<img src="docs/evidence/ui-ux/after/build-window.png" alt="Cindra browser window on first run: warm dark Lava interface with the Cindra welcome card and search bar" width="100%">

## Why Cindra?

Cindra is an independent Windows browser built downstream of Chromium. It keeps the things you rely on every day — extensions, DevTools, inspect, profiles, a familiar browsing engine — and changes the parts that usually get in the way.

- **Familiar by design.** Chromium 162 underneath, with Chrome extensions, DevTools, inspect and the everyday browser features you already know.
- **Calm, legible Lava UI.** A warm dark interface with one ember accent: easy on the eyes, clear about what has focus, and designed to meet WCAG 2.2 AA.
- **Lower memory without losing your tabs.** Hidden tabs stay alive while their renderer working set is returned to Windows. Switch back and your page, login, scroll position and form input are still there — no reload, no discarded session.
- **Quiet by default.** No account, sign-in or sync, no metrics/UKM or crash uploads, no Google AI features, no Translate/Compose, no prewarming. Just browsing, Safe Browsing and component updates.
- **Italian and English first-class.** The new tab page and first-run setup follow your system language.

## Screenshots

<p align="center">
  <img src="docs/evidence/ui-ux/after/ntp-home-1280.png" alt="Cindra new tab page with Lava palette, search field and six quick links" width="420">
  <img src="docs/evidence/ui-ux/after/ntp-home-390.png" alt="Cindra new tab page at narrow window width" width="215">
</p>
<p align="center">
  <img src="docs/evidence/ui-ux/after/settings-1280.png" alt="Cindra Settings in the warm dark Lava theme, without the AI section" width="420">
  <img src="docs/evidence/ui-ux/after/ntp-first-run-390.png" alt="Cindra first-run setup card on a narrow window" width="215">
</p>

More captures (desktop, 390px and 320px reflow, 200% text size, before/after) are in [`docs/evidence/ui-ux/`](docs/evidence/ui-ux/README.md).

## Features

### Built on Chromium 162

Cindra is a Chromium downstream, not a Chromium fork with a new engine. That means:

- Chromium extension support and the Chrome Web Store
- DevTools and Inspect
- Bookmarks, history, downloads, incognito, password manager, autofill
- PDF viewing and printing
- Widevine enabled in the build configuration for streaming services; playback verification is on the release checklist.

### The Lava interface

- Warm five-step dark surfaces (no pure black), ember accent used only for action, focus and live state.
- Semantic status colours with shape/text cues, never colour alone.
- Accessible by construction: 4.5:1 text contrast, 3:1 control boundaries, visible ember focus rings, 44px actions, 24px checkboxes, keyboard-friendly first-run setup.
- System preferences respected: reduced motion, higher contrast, reduced transparency, Windows High Contrast (forced colors).
- Reflows cleanly down to 320px wide windows and up to 200% text size.
- New tab page, first-run setup, and warm dark Settings/WebUI.

### Memory without sacrificing sessions

By default Cindra does **not** discard background tabs. Instead, a Performance Manager policy freezes hidden pages, purges caches, and periodically returns the working set of hidden, loaded, non-audible renderers to Windows. Pages stay mapped and alive; returning to a tab faults them back in.

Measured on 20 real websites, 45 seconds settle, 3 runs, fresh profile, Windows 11 x64 (Ryzen 5 7430U, 31 GB RAM):

| Metric (median) | Cindra 0.1.0 | Chrome stable 159 | Change |
|---|---:|---:|---:|
| Private working set (Task Manager memory) | **525 MB** | 1,951 MB | **-73.1%** |
| Total working set | **1,081 MB** | 4,105 MB | **-73.7%** |
| Private commit | 2,316 MB | 2,430 MB | -4.7% |
| Processes / renderers | 36 / 28 | 40 / 31 | -4 / -3 |
| Paired startup | 944 ms | 984 ms | -40 ms |

Private working set is resident physical memory attributable to the processes. Private commit stays close because trimmed pages are paged/standby rather than discarded from the address space. Measurements vary by machine, network and loaded sites; raw runs and methodology are in [`docs/evidence/batch2/README.md`](docs/evidence/batch2/README.md) and [`docs/evidence/ui-ux/`](docs/evidence/ui-ux/README.md).

**Sessions stay intact:** `scripts/session-smoke.mjs` keeps hidden tabs for 25 seconds and verifies DOM values, JS state, single navigation and `wasDiscarded=false` (9/9 checks pass).

### Privacy-respecting defaults

- Sign-in, sync, browser GCM driver and Google account integration disabled.
- Metrics, UKM and crash uploads disabled.
- Google AI Mode, Lens, Translate, Compose and Optimization Guide disabled; the dead AI entry is removed from Settings.
- Background mode, prewarming, omnibox prerendering and search preloading off.
- Google is the default search engine; Safe Browsing and component updates stay enabled.
- Ad blocking is available as an out-of-the-box **off** choice in first-run setup and is stored as a preference; the bundled filter extension and its Settings control are still on the roadmap.

### Accessibility and quality

Cindra's current build passes the automated checks below on the PgoUse build (Chromium 162.0.8223.0):

| Check | Result |
|---|---:|
| Rendered accessibility audit (AX tree, contrast, targets, keyboard/focus, reflow, zoom, media preferences) | **40 / 40** |
| UI audit (35 unrounded contrast pairs, 6 NTP contracts, assets, built window) | **58 / 58** |
| Lava UI smoke: Italian and English | **15 / 15** each |
| Compatibility smoke (MV3, DNR, service worker, storage, DevTools JSON) | **12 / 12** |
| Session-preservation smoke | **9 / 9** |
| Repository script and patch checks | **22 / 22** |

Full analysis and evidence: [`docs/superpowers/notes/2026-12-21-ui-ux-deep-analysis.md`](docs/superpowers/notes/2026-12-21-ui-ux-deep-analysis.md), [`docs/evidence/ui-ux/README.md`](docs/evidence/ui-ux/README.md).

## Download and installation

**Current release:** [Cindra 0.1.0 — Developer Preview](https://github.com/NLEchap0/cindra/releases) (source release, no installer binary attached).

Cindra follows a simple release rule: **no unsigned binaries are published.** The Windows installer and automatic updater are not ready for signing yet, so the current tag contains the source code and build tooling only. When the signed installer is available, it will be published on the [Releases page](https://github.com/NLEchap0/cindra/releases) with checksums and notes.

For now:

- **Testers and contributors:** [build from source](CONTRIBUTING.md) with the reproducible patch series and PGO profile setup.
- **Follow progress:** watch the repository or check the roadmap below.
- **Release history and notes:** [`docs/releases/`](docs/releases/).

## Project status

- [x] Chromium 162 downstream build (official ThinLTO + PGO phase 2)
- [x] Cindra branding, Lava icon and Italian/English setup strings
- [x] Lava new tab page, first-run card, warm dark theme across native chrome and Settings
- [x] Session-preserving memory optimisation (no background tab discards by default)
- [x] Privacy-first defaults (no sign-in, metrics, AI, Translate, prewarming)
- [x] Automated accessibility, UI, compatibility, session and script audits
- [ ] Signed Windows installer and automatic updater
- [ ] Bundled ad-block extension and Settings control (opt-in)
- [ ] Full Chrome profile importer
- [ ] Custom frame/tab-strip geometry and native typography
- [ ] Manual Web Store, DevTools, Widevine and clean-VM verification

**Not part of Cindra:** accounts and sync, telemetry, Google AI features, Translate/Compose, preloading and background mode.

## Compatibility at a glance

| Capability | Status in 0.1.0 preview |
|---|---|
| Chrome extensions / Web Store | Chromium extension support included; automated MV3/DNR/service worker/storage smoke passes; full manual Web Store pass pending |
| DevTools and Inspect | Included from Chromium; manual checklist pending |
| Bookmarks, history, downloads, incognito, passwords, autofill, PDF, print | Included from Chromium |
| Import from Chrome | Chromium's "Import bookmarks and settings" page supports bookmarks HTML, Firefox, IE and Edge; a full Chrome profile importer is not implemented yet |
| Ad blocking | Off-by-default choice from first-run setup, stored in preferences; bundled filter extension and Settings control not yet integrated |
| Widevine streaming | Enabled in the build configuration; playback verification pending |
| Sync, sign-in, Google AI, Translate/Compose | Intentionally not included |

## System requirements

| | |
|---|---|
| Operating system | Windows 10 or Windows 11, 64-bit (developed and tested on Windows 11 x64) |
| Architecture | x64 |
| Display | 1280×720 or larger recommended; interface reflows down to 320px and supports 200% text size |
| Languages | Italian and English for the new tab page and first-run setup; the Chromium interface follows your system language |
| Profile data | Stored locally in your Windows user profile |

Building from source requires Visual Studio, the Windows SDK, Python and Chromium tooling — see [`CONTRIBUTING.md`](CONTRIBUTING.md).

## FAQ

**Is Cindra just Chrome with a different skin?**  
No. Cindra is a Chromium downstream with a versioned patch series, tuned defaults, a custom Lava new tab/theme/accessibility layer and a session-preserving memory policy. The rendering engine and compatibility foundation are Chromium's, which is intentional.

**Does Cindra collect my data?**  
No accounts, no sync, and metrics/UKM/crash uploads are disabled. Safe Browsing and component updates remain enabled, and Google is the default search engine (searches go to Google when you search). You can change the search engine in Settings.

**Will my Chrome extensions work?**  
Cindra includes Chromium's extension system and the Chrome Web Store. Automated checks cover MV3, declarativeNetRequest, service workers, storage and messaging; the full manual Web Store checklist is part of release verification. Please report anything that does not work.

**Does Cindra throw away my background tabs to save RAM?**  
No — automatic tab discarding is off by default. Hidden tabs are frozen and their resident working set is trimmed, but the session stays alive. If you prefer maximum RAM savings over instant tab switching, you can enable Memory Saver in Settings → Performance.

**Where is the installer?**  
Not published yet: Cindra does not release unsigned installers. The signed installer, updater and clean-VM install test are the next milestone. Watch Releases to be notified.

**Is Cindra affiliated with Google?**  
No. Cindra is an independent project based on the open-source Chromium project. Chrome and Google are trademarks of Google LLC.

**Which languages does the interface support?**  
The Lava new tab page and first-run setup are localised in Italian and English and follow the system language. The rest of the Chromium interface uses Chromium's localisation.

## Contributing

Contributions, bug reports, accessibility findings, translations and testing are welcome.

- Read [`CONTRIBUTING.md`](CONTRIBUTING.md) for build instructions, repository layout, patch workflow and the test suite.
- Open an [issue](https://github.com/NLEchap0/cindra/issues) to report a bug or request a feature. Include your Windows version, Cindra/Chromium version, steps to reproduce and expected/actual behaviour.
- UI and accessibility standards are documented in [`docs/quality-standards.md`](docs/quality-standards.md); compatibility and release gates are in [`docs/extension-compat-checklist.md`](docs/extension-compat-checklist.md) and [`docs/release-checklist.md`](docs/release-checklist.md).

## Credits and license

Cindra is based on [The Chromium Projects](https://www.chromium.org/), Copyright The Chromium Authors, under the BSD 3-Clause License. Cindra-specific changes are Copyright 2026 The Cindra Authors. See [`LICENSE`](LICENSE) for the full text and third-party notices.

Bundled fonts: [Instrument Sans](https://github.com/Instrument/instrument-sans) and [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono), both under the SIL Open Font License (see [`branding/fonts/`](branding/fonts/)). Cindra is not affiliated with or endorsed by Google LLC.

<div align="center">
  <sub>Made with warmth and restraint · <a href="README.it.md">Leggi in italiano</a></sub>
</div>
