# Quality standards

Standing rules for every artifact in this repo (code, UI, docs). User directive,
2026-12-19.

## Accessibility (WCAG 2.2 AA minimum)

- Text contrast at least 4.5:1 (large text 3:1); UI components and focus
  indicators at least 3:1. The Lava palette passes this - `scripts/ui-audit.ps1`
  checks every text pair.
- Every interactive element is reachable by keyboard and has a visible
  `:focus-visible` state. Focus order follows the visual order.
- Use real semantics: `button` for actions, `a` for navigation, proper lists,
  landmarks (`main`, `nav`, `header`, `footer`), headings in order.
  Never nest interactive controls inside one another.
- Every icon-only control has an accessible name (`aria-label` or visually
  hidden text). Decorative images use empty `alt`.
- Do not convey meaning by color alone - pair it with text or a shape.
- Respect `prefers-reduced-motion` for any animation that is not essential.
- Dialogs: role, labelled title, focus trapped and restored on close.

## UI/UX

- One primary action per surface; the ember accent marks state, never decorates.
- Hit targets at least 28x28 (24x24 minimum per WCAG 2.2), 8px between them.
- Consistent spacing (4-based scale), radii and icon family - see the Lava
  design system document.
- Loading, empty and error states are designed, not left blank.
- Text: sentence case, short labels, no jargon in user-facing strings.
- Italian and English UI strings are both supported from the start; no string
  concatenation for grammar.

## Code

- Small focused files with one responsibility; clear names; no dead code.
- Comments explain why, not what. Every non-obvious decision gets one line.
- Optimize where it matters (startup path, hot loops, memory per tab) and
  measure before/after with the M3 harness - no premature micro-optimizations.
- PowerShell: `$ErrorActionPreference = 'Stop'`, quoted paths, exit codes
  checked, no secrets in output. Python: stdlib first, type-honest, no globals.
- Tests or a verification command for every script and every build-affecting
  change. Repo scripts and patch integrity: `scripts/tests/script-checks.ps1`;
  browser compatibility smoke: `scripts/compat-smoke.mjs`; startup and memory
  checks: `scripts/measure-baseline.ps1`, `scripts/startup-metrics.mjs`.

## Process

- Conventional Commits, English. Gitflow. Patches exported to `src/patches/`.
- Every milestone runs `scripts/ui-audit.ps1` and the extension/DevTools
  checklist before it is marked done.
