# Cindra

A high-performance Windows browser built as a downstream of Chromium.

Cindra keeps full Chrome compatibility (Web Store extensions, DevTools,
inspect) while targeting lower memory use, faster startup and smoother
scrolling.

**Status:** M0 - repository and build environment.

## Build

Prerequisites: Windows x64, Visual Studio 18 with the C++ workload,
Python 3.11, Git, depot_tools on `PATH`.

    # once
    fetch chromium        # untracked checkout in chromium/
    gclient sync -D
    gclient runhooks

    # every build
    scripts/build.ps1

Output: `chromium/src/out/Dev/chrome.exe`.

## Architecture in brief

Cindra is a downstream of Chromium: a small, versioned patch set plus
GN args and overrides on top of an unmodified upstream checkout. The
checkout is never committed; only our work is.

## Credits and license

Cindra is based on the Chromium open-source project - Copyright The
Chromium Authors, licensed under the BSD 3-Clause License. See
`LICENSE` (added with the first release) for the full text.

## Docs

- Design: `docs/superpowers/specs/`
- Plans: `docs/superpowers/plans/`
