# Cindra — Design

Date: 2026-12-16
Status: draft for approval

## Intent and why

Cindra is a Chromium-based browser for Windows, designed to be the "perfect" high-performance browser: full Chrome compatibility (extensions from the Chrome Web Store, DevTools, inspect element) but with minimal resource consumption, fast startup and high smoothness.

Cindra is also meant to be distributed to other users (not just personal use): installer, code signing and a secure updater are part of the release scope.

The current pains the user has with Chrome, which Cindra must eliminate:
- excessive RAM usage with many tabs
- slow startup
- stutters / poor smoothness on heavy pages

## Goals

1. Full Chrome compatibility: extensions (including the Web Store), DevTools, inspect, import of profiles/bookmarks.
2. "Absolute minimum" resource consumption compared to Chrome on the same hardware.
3. Faster cold start than Chrome.
4. Superior perceived smoothness (scroll, animations, many open tabs).

## Non-goals (for now)

- macOS and Linux (Windows only in this phase; the UI architecture is nonetheless not tied to Windows).
- Own engine (Blink remains the engine).
- Accounts, sync, Google services, AI features.
- Mobile version.
- Self-hosting of extensions: the Chrome Web Store is used.

## Anti-goals (what would make the project a failure)

- A popular extension no longer works.
- Weakened security (sandbox, site isolation, slow security updates).
- Unmaintainable fork: diff too large to rebase at every release.

## Constraints

- Windows (x64) only in this phase.
- Extension compatibility = we stay within Chromium (Blink + V8 + the Chrome extension system).
- Development machine: AMD Ryzen 5 7430U (6 cores / 12 threads), 31 GB RAM, Windows 11 Home. Disks: C: 491 GB free, D: 14 GB free of 30, E: 727 GB free → checkout and builds on E:, where the repo lives.
- Toolchain present: Visual Studio 18, Python 3.11, Git, Rust.
- Timing note: the CPU is a laptop-class part, so full Chromium builds take many hours; this is mitigated with incremental builds, Ninja and sccache/ccache if possible.

## Approaches considered

| # | Approach | Pros | Cons | Outcome |
|---|----------|------|------|---------|
| A | Full Chromium fork with own UI and optimizations | 100% compatibility, maximum control over consumption and startup | Heavy build, continuous rebase and maintenance | **Chosen** |
| B | Shell on CEF (Chromium Embedded Framework) | Much faster to get running | Partial extensions, less control over deep consumption | Discarded (incomplete compatibility) |
| C | Shell on WebView2 (Edge runtime) | Very light installation and startup | Zero Chrome extensions | Discarded (violates the hard requirement) |

## Design decisions

The following are the builder's choices (me), proposed and correctable.

### Base and rebase strategy
- Base: Chromium stable channel, latest stable at the time of starting.
- The `chrome` target is built (the browser layer, not `content_shell`), which is necessary for extensions and DevTools.
- The diff relative to upstream stays small: **runtime flags and feature params** are preferred over source changes. Every source change lives in a versioned patch series, on a branch for each upstream tag.
- Rebase at every stable (~every 4 weeks).

### UI
- Chromium's native toolkit (Views, C++).
- **Visual identity chosen by the user: "Lava"** - decided after an exploration of 20 directions (material in `docs/ui-exploration/`, with an interactive gallery and tournament and the review minutes). Mood: warm dark, ember, premium and calm. Palette: background `#16120F`, panels `#201A16`, text `#F2E9E1`, muted `#9A8B7E`, ember accent `#FF7A45`, lines `#33291F`. Typography: Instrument Sans for the UI, JetBrains Mono for URLs and micro-labels. Shapes: 10px radii, warm glow only under the active tab, accent used sparingly.
- UI nonetheless kept lean: tab strip, omnibox, toolbar, context menus; system dialogs remain Chromium's.
- Branding: product name "Cindra", exe `cindra.exe`, own user data directory, own icons.
- UI language: Italian and English, follows the system language (decided by the user).

### What to remove (for RAM and startup)
- Google services: sync, sign-in, GCM, Google updater (replaced by a minimal own updater), metrics/UKM, server-driven field trials (local config frozen).
- **Exception decided by the user**: the Google endpoints strictly necessary for the extensions Web Store and for security component updates are kept. All other Google services are removed.
- Heavy crashpad (a minimal crash handling remains), background mode, prerender/prefetch by default (configurable).
- Unrequested features: Translate, optimization guide, various AI/ML services.
- To keep: extensions + Web Store, DevTools, sandbox, site isolation, Safe Browsing (updatable asynchronously).

### Optimizations for performance and smoothness
- Build with `is_official_build=true` with ThinLTO + PGO trained on our usage.
- GPU acceleration kept and curated (smoothness depends on it).
- Process model: tuning is under study (shared renderer processes per site when possible, fewer utility processes, a single GPU process).
- Tab management: configurable aggressive tab discarding, freezing of background tabs, back-forward cache tuned for the RAM/smoothness trade-off.
- Startup: minimal UI initialization, non-critical services delayed or lazy, no blocking update check at startup.

### Measurement (how we know if we won)
Chrome baseline on the same machine, same sites, same test profile:
- Total RAM with 10 / 20 / 50 open tabs.
- Cold and warm startup (time until the first usable page).
- Smoothness: frame drops while scrolling heavy pages, reaction time with 30+ tabs.
- Compatibility: popular extension suite + DevTools + inspect.
Initial targets (adjustable): −30% RAM at 20 tabs, cold startup faster than Chrome, no smoothness regression. Targets are consolidated after the first baseline.

**Priority in case of conflict (decided by the user): smoothness first.** Scroll and responsiveness are never sacrificed for RAM; memory saving is best-effort within that constraint, and extension compatibility is defended except for breakage caused by smoothness choices.

### First usable release
Decided by the user, everything within the first release:
- bookmarks, history, downloads
- import from Chrome (bookmarks, history, passwords, settings)
- incognito mode
- password manager and autofill
- PDF viewer and printing
- extensions from the Web Store, DevTools, inspect
- DRM (Widevine) as a downloadable component: streaming sites must work
- ad blocker included in the browser but **disabled by default**: the initial setup asks whether to enable it (decided by the user)

### Browser defaults
- Default search engine: Google (decided by the user). It is an additional Google endpoint beyond those already kept for the Web Store and security.
- Ad blocker installed but off by default, can be enabled in the initial setup.

### Milestones
1. **M0** Environment: depot_tools, Chromium checkout on E:, first test build.
2. **M1** Chromium vanilla built with Cindra branding, working.
3. **M2** Stripping of services and features + flags/process tuning.
4. **M3** Benchmark vs Chrome and first serious measurement.
5. **M4** LTO/PGO and number-driven optimizations.
6. **M5** Installer, code signing, secure updater, first distributable release to other users (watch out for SmartScreen and distribution licenses).

## Risks

- **Fork maintenance**: it is the main cost. Mitigation: minimal diff, small patches, regular rebase.
- **Extensions that depend on Google APIs** (e.g. `chrome.identity`): some will not work without Google endpoints. To be evaluated case by case.
- **DRM (Widevine)**: decided to support it as a separate downloadable component. Requires care in the component update chain.
- **Build times**: hours for a full build; mitigated by incremental builds and an adequate machine.

## Repo and conventions

Decided by the user:

- **Single repo**: `E:\Repositories\cindra` contains everything, including the Chromium checkout in a subfolder (e.g. `chromium/src/`). The Chromium checkout is never tracked by git (it lives in `.gitignore`).
- **Structure**:
  ```
  cindra/
  ├─ src/
  │  ├─ patches/     # versioned patches per upstream tag
  │  ├─ overrides/   # our files (Lava UI, branding)
  │  └─ args/        # gn args per build profile
  ├─ scripts/        # sync, apply, build, benchmark
  ├─ branding/       # icons, logos, resources
  ├─ docs/           # design, plans, notes
  └─ README.md
  ```
- **Commits**: Conventional Commits in English (`feat:`, `fix:`, `docs:`, `build:`, `chore:` with scope), atomic: one commit per logical change.
- **Branching**: full Gitflow (`main`, `develop`, `feature/*`, `release/*`, `hotfix/*`).
- **Language**: README, docs and comments in English.
- **Never commit**: build artifacts (`out/`), Chromium checkout, `.superpowers/`, credentials and certificates, session exports, `node_modules`, scratch files generated by AI sessions. (The curated documentation in `docs/` stays tracked.)
- **README**: what Cindra is + status, Lava-style screenshots, how to build, architecture in brief, Chromium credits and license.

## What is left to the builder

- Exact GN args, precise patch list, benchmark harness, updater details, icons and branding, choice of the exact starting Chromium version.
