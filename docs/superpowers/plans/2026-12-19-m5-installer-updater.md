# Cindra M5 - Installer, signing and updater - Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A distributable Cindra: signed installer, a secure minimal updater, SmartScreen-friendly release, licenses in order.

**Architecture:** Chromium's own `mini_installer` (already in the checkout) produces the installer; Cindra branding flows through the M1 patches. The updater is our own minimal component (or the component updater only for browser updates via our endpoint), with signed update payloads. Signing uses an Authenticode certificate the user must provide.

**Tech Stack:** Chromium 162 installer targets, Authenticode (signtool), PowerShell packaging scripts.

**Spec:** `docs/superpowers/specs/2026-12-16-cindra-design.md` (M5, "per altri utenti") and `docs/superpowers/notes/m1-branding-recon.md` (installer paths).

## Global Constraints

- Never ship unsigned binaries to other users; SmartScreen reputation needs a stable certificate identity.
- The updater must verify signatures before applying anything (Chromium's installer already does this through Omaha-style payload hashes; our updater must too).
- Licenses: BSD-3 notices for Chromium + MPL/LGPL components; bundle `LICENSE` and `about:credits`.
- The certificate is a hard external dependency: without it, M5 stops at "installer built and locally tested".

## Review Notes

- **Code-signing certificate** is the hard blocker (user action: buy/obtain one).
- **Updater security**: an updater that accepts unsigned payloads is an anti-goal; signature check first.
- **SmartScreen**: reputation starts at zero for a new publisher; expect warnings until reputation builds.
- **Installer identity**: uninstall entry, registry paths and AUMID must be Cindra's (they follow the M1 install-mode patch).

---

### Task 1: Build the installer

- [ ] **Step 1:** Build the `mini_installer` target from `out/Release`: `ninja -C out/Release mini_installer` (after M4 gives a release build).
- [ ] **Step 2:** Install on a clean machine/VM; verify install dir, uninstall entry, default-browser registration, icon, and that the installed Cindra runs.
- [ ] **Step 3:** Uninstall and verify it removes files and registry entries (user data stays, as in Chrome).

### Task 2: Code signing

**Blocked on the user** (certificate). When available:

- [ ] **Step 1:** Sign `chrome.exe`, `chrome.dll`, the installer and the updater with `signtool` (SHA-256, timestamped).
- [ ] **Step 2:** Verify with `signtool verify /pa`.
- [ ] **Step 3:** Document the certificate handling (never commit the cert or password; use a secure store).

### Task 3: Minimal updater

- [ ] **Step 1:** Define the update feed (HTTPS JSON with version, URL, sha256, signature) and where it is hosted.
- [ ] **Step 2:** Implement the updater as a small separate binary (or PowerShell service task) that: checks the feed on a timer, downloads, verifies signature+hash, runs the installer silently, and rolls back on failure.
- [ ] **Step 3:** Test the full cycle: install v1, publish v2, watch it update, verify version and that extensions/profile survive.
- [ ] **Step 4:** Negative tests: corrupted payload, bad signature, downgrade attempt - all refused.

### Task 4: Release engineering

- [ ] **Step 1:** Versioning: `MAJOR.MINOR.PATCH` on top of the Chromium base version, visible in about page.
- [ ] **Step 2:** Release checklist doc: build, sign, test checklist (extension compat + ui-audit), publish, announce.
- [ ] **Step 3:** First release candidate: everything above green, signed, and installed on a second machine.

### Task 5: Exit verification

- [ ] **Step 1:** Full compatibility checklist on the installed signed build.
- [ ] **Step 2:** Update cycle test on two machines.
- [ ] **Step 3:** Record the result and tag the release in git.
