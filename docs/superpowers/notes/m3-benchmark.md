# M3 benchmark - first Cindra vs Chrome comparison

Measured 2026-12-19 on this laptop (Ryzen 5 7430U, 31 GB RAM), Windows 11.
Harness: `scripts/measure-baseline.ps1` (startup = launch to main window handle;
RAM = sum of working sets of the browser processes after 6 s idle).
Tabs: 10 x `about:blank`. Runs: 2 per browser - variance is high, treat as a
first signal, not a verdict.

| Browser | Startup avg (ms) | Idle RAM avg (MB) | Processes |
|---------|------------------|-------------------|-----------|
| Cindra (M2 exit) | 484 | 1100 | 19-22 |
| Chrome (stable) | 556 | 994 | 21-22 |

Honest reading:
- Startup is comparable (Cindra slightly faster, within noise).
- Cindra uses ~10% MORE RAM than Chrome in this test - the -30% goal is not
  met yet. This is the useful finding of the first benchmark.

## What was tried after that comparison

Memory Saver was disabled by default in the build (`kMemorySaverModeState =
kDisabled` in `components/performance_manager/user_tuning/prefs.cc`), while
Chrome enables it. Patch `0010-enable-memory-saver` flips the default to
`kEnabled`. Re-measured Cindra: 746 ms / 1124 MB - no visible change with 10
blank tabs, because Memory Saver only discards tabs that have been inactive
for minutes, and blank tabs are tiny. Kept because it matches Chrome's default
and helps with many real tabs; the effect must be measured with real pages.

## Caveats

- `about:blank` measures browser + per-tab overhead without page content.
- Working-set sums double-count shared pages; use only for relative comparison.
- 2 runs per browser: startup variance across runs was 386-1002 ms.

## Next M3 steps

- Real page set (news, video, a heavy web app), 10/20/50 tabs.
- More runs and medians.
- Then review process-model and discarding settings against the numbers.

## Real-page run (10 real sites, 2 runs each)

Same harness, `-Urls` with: it.wikipedia.org, github.com, rsi.ch,
developer.mozilla.org, google.com, youtube.com, stackoverflow.com,
netflix.com, mail.google.com, webdevinnovations.ch.

| Browser | Startup avg (ms) | Idle RAM avg (MB) | Processes |
|---------|------------------|-------------------|-----------|
| Cindra  | 476 | 2378 | 26-27 |
| Chrome  | 415 | 1532 | 20-23 |

Cindra uses ~55% more RAM than Chrome on real pages. Leads to investigate, in
order of suspicion:
1. More processes in Cindra (26 vs 20) - measure per-process working sets and
   list process types.
2. No PGO/LTO in this dev build (M4) - code size differs from official Chrome.
3. Chrome receives server-tuned memory features via field trials; Cindra has
   them frozen (by design). Some may be worth enabling locally.

### Follow-up: per-process breakdown (same URLs, 30 s wait)

| Type | Cindra | Chrome |
|------|--------|--------|
| renderer | 15 proc, 1698 MB | 16 proc, 1669 MB |
| browser | 203 MB | 184 MB |
| gpu-process | 153 MB | 145 MB |
| utility | 151 MB | 129 MB |
| crashpad | 10 MB | 10 MB |
| **total** | **~2215 MB** | **~2137 MB** |

Correction: the +55% figure was NOT reproducible. This run puts Cindra at about
+4% over Chrome, and renderers dominate both. The first real-page numbers were
noise (Chrome likely had background tabs frozen/lazily loaded at capture time).
Conclusion so far: Cindra and Chrome are comparable on RAM with these pages;
more runs with a fixed settle time are needed before quoting any delta.

### Averages (3 runs each, 45 s settle, same URLs)

| Browser | Startup avg (ms) | Idle RAM avg (MB) | Processes |
|---------|------------------|-------------------|-----------|
| Cindra  | 489 | 1934 | 19 |
| Chrome  | 391 | 1801 | 19 |

Correction (2026-12-20): this table was originally mislabeled as medians; the
harness prints averages (`Measure-Object -Average`). Raw logs for the Chrome
rows are kept in `docs/evidence/m3/`; the Cindra raw rows were not saved by
that run and are not recoverable from the repo.

Comparison caveat: Chrome on this machine is 159.0.8154.112 while the Cindra
checkout is Chromium 162.0.8223.0 (trunk), so version skew is part of the
delta. Use Chrome for Testing of the same version for fair comparisons; the
updated harness reports private memory and medians.

Stable numbers now (run-to-run spread is small). Cindra is ~7% heavier on RAM
and ~25% slower to start than Chrome. The -30% RAM goal is far; the real levers
left are M4 (ThinLTO + PGO, which official Chrome has and we do not) and
discarding/process-model tuning.
