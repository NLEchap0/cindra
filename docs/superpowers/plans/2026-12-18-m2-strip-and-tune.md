# Cindra M2 - Strip Google services and tune - Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Cindra runs without the Google services it does not need (sync, sign-in, GCM push for Google, Chrome updater, metrics/UKM, server-driven field trials), keeps what it does need (Web Store, component updates, Safe Browsing), and starts leaner.

**Architecture:** Prefer runtime defaults and build flags over deleting code; each change is a small patch in `src/patches/`. Verify behavior after each task with the compatibility checklist. Tuning values come from `docs/superpowers/notes/m2-tuning-recon.md` (exact paths and defaults).

**Tech Stack:** Chromium 162, GN args, patch series, PowerShell tooling.

**Spec:** `docs/superpowers/specs/2026-12-16-cindra-design.md` (sections "Cosa togliere", "Ottimizzazioni") and `docs/superpowers/notes/m2-tuning-recon.md`.

## Global Constraints

- Keep working: Chrome Web Store install/update (`extensions/common/extension_urls.cc`, `clients2.google.com`), component updates (`update.googleapis.com`), Safe Browsing (`safebrowsing.googleapis.com`), DevTools, sandbox, site isolation.
- Remove: sync, sign-in, GCM push (as used by Google services), Chrome's own updater, metrics/UKM upload, server-driven field trials.
- No extension compatibility regression: run `docs/extension-compat-checklist.md` sections 1-3 after every task that changes browser behavior.
- One patch per concern, exported with `scripts/export-patch.ps1`, English comments.
- Never commit the checkout or `out/`.

## Review Notes

- A feature disabled in GN can still be re-enabled by a server field trial: freeze the field-trial config when disabling variations.
- Removing sign-in can break `chrome.identity` for third-party OAuth: keep `launchWebAuthFlow` (checklist ID-2) working.
- Killing GCM affects Web Push for websites: decide explicitly (keep Web Push if cheap, drop Google's GCM backend only).
- Aggressive tab discarding can break extension timers (checklist ALM): smoothness has priority per the spec.

---

### Task 1: Baseline and instrumentation

**Files:** `docs/superpowers/notes/m2-baseline.md`

- [ ] **Step 1:** Measure the M1 build: cold/warm startup (time to first window), RAM with 1 / 10 tabs of a fixed page set, process count at idle.
- [ ] **Step 2:** Record the numbers and the exact command used in the note; commit.

### Task 2: Runtime defaults (no service removal yet)

**Files:** patch touching `chrome/browser/prefs/browser_prefs.cc` (pref defaults), `chrome/browser/performance_manager/policies/policy_features.cc` (feature defaults), `chrome/common/chrome_features.cc` / `content/public/common/content_features.cc` (feature defaults as needed).

- [ ] **Step 1:** background mode default off (`background_mode.enabled`).
- [ ] **Step 2:** prerender/prefetch triggers off by default (preloading_features.cc group), BFCache kept on, memory-saver/tab-freezing defaults per the recon.
- [ ] **Step 3:** Build, run, verify with the checklist (extensions still work), measure again.
- [ ] **Step 4:** Export the patch, commit.

### Task 3: Remove metrics, UKM and server-driven field trials

**Files:** patch in `components/metrics`, `components/ukm`, `components/variations` entry points.

- [ ] **Step 1:** Disable metrics/UKM upload (keep local histograms for DevTools).
- [ ] **Step 2:** Freeze variations: no seed fetch; local test config only.
- [ ] **Step 3:** Build, verify no crash, check no request to `clients2.google.com` on startup except extension updates.
- [ ] **Step 4:** Export patch, commit.

### Task 4: Remove sign-in, sync and GCM

**Files:** patches in `chrome/browser/signin`, `chrome/browser/sync`, `components/gcm_driver` usage.

- [ ] **Step 1:** Disable the sync service and the sign-in flow (keep the profile picker).
- [ ] **Step 2:** Drop GCM registration for Google services; keep Web Push decision recorded in the note.
- [ ] **Step 3:** Verify: `chrome.identity.launchWebAuthFlow` still works (ID-2), no crash at startup, profile creation ok.
- [ ] **Step 4:** Export patch, commit.

### Task 5: Updater and crash handling

**Files:** patch in `chrome/updater` integration and crashpad defaults.

- [ ] **Step 1:** Disable Chrome's own updater integration (keep component updater).
- [ ] **Step 2:** Keep minimal crash handling; disable upload.
- [ ] **Step 3:** Export patch, commit.

### Task 6: Startup leanness

- [ ] **Step 1:** Identify services initialized on the startup path that are non-critical (from the trace of a warm start) and delay or drop them.
- [ ] **Step 2:** Measure startup again; keep only changes with a measurable win.
- [ ] **Step 3:** Export patch, commit.

### Task 7: M2 exit verification

- [ ] **Step 1:** Full checklist run (extensions, DevTools, profile import).
- [ ] **Step 2:** `scripts/ui-audit.ps1` all green.
- [ ] **Step 3:** Record before/after numbers in the baseline note; commit.
