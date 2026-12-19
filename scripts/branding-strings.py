#!/usr/bin/env python3
"""Replace user-visible Chromium branding strings with Cindra in the checkout.

Works on the message text of chrome/app/chromium_strings.grd,
chrome/app/settings_chromium_strings.grdp and all
chrome/app/resources/chromium_strings_*.xtb translation files. Descriptions,
code comments and attribution lines are left alone so legal notices stay
accurate.

Usage:
    python scripts/branding-strings.py            # dry run: report counts
    python scripts/branding-strings.py --apply    # rewrite the files
    python scripts/branding-strings.py --root <checkout> [--apply]
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

BRAND = 'Chromium'
NEW_BRAND = 'Cindra'
# Lines that must keep the upstream name for attribution/legal reasons or
# that describe ChromeOS internals irrelevant to Cindra.
SKIP_MARKERS = ('The Chromium Authors', 'Not used in Chromium', 'ChromiumOS')

MESSAGE_GRD = re.compile(r'(<message\b[^>]*>)(.*?)(</message>)', re.S)
TRANSLATION_XTB = re.compile(r'(<translation\b[^>]*>)(.*?)(</translation>)', re.S)


def rebrand_text(body: str) -> tuple[str, int]:
    lines = body.splitlines(keepends=True)
    changed = 0
    out: list[str] = []
    for line in lines:
        if BRAND in line and not any(marker in line for marker in SKIP_MARKERS):
            count = line.count(BRAND)
            line = line.replace(BRAND, NEW_BRAND)
            changed += count
        out.append(line)
    return ''.join(out), changed


def process_block_file(path: Path, pattern: re.Pattern[str]) -> tuple[str, int]:
    text = path.read_text(encoding='utf-8')
    total = 0

    def repl(match: re.Match[str]) -> str:
        nonlocal total
        body, count = rebrand_text(match.group(2))
        total += count
        return match.group(1) + body + match.group(3)

    return pattern.sub(repl, text), total


def main(argv: list[str] | None = None) -> int:
    default_root = Path(__file__).resolve().parents[1] / 'chromium' / 'src'
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--root', type=Path, default=default_root, help='Chromium checkout root')
    parser.add_argument('--apply', action='store_true', help='write changes (default: dry run)')
    args = parser.parse_args(argv)

    root: Path = args.root
    grd = root / 'chrome' / 'app' / 'chromium_strings.grd'
    grdp = root / 'chrome' / 'app' / 'settings_chromium_strings.grdp'
    xtb_dir = root / 'chrome' / 'app' / 'resources'
    if not grd.exists():
        print(f'error: {grd} not found', file=sys.stderr)
        return 1

    targets: list[tuple[Path, re.Pattern[str]]] = [(grd, MESSAGE_GRD), (grdp, MESSAGE_GRD)]
    targets += [(p, TRANSLATION_XTB) for p in sorted(xtb_dir.glob('chromium_strings_*.xtb'))]

    total_count = 0
    changed_files = 0
    for path, pattern in targets:
        if not path.exists():
            continue
        new_text, count = process_block_file(path, pattern)
        if count:
            changed_files += 1
            total_count += count
            print(f'{"write" if args.apply else "would change"} {path.relative_to(root)}: {count} occurrence(s)')
            if args.apply:
                path.write_text(new_text, encoding='utf-8', newline='')
    print(f'total: {total_count} occurrence(s) in {changed_files} file(s)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
