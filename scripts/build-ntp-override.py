#!/usr/bin/env python3
"""Builds the Cindra Lava new tab page HTML from its template.

Inlines cindra_ntp.css and embeds branding/fonts/*.woff2 as base64 data URIs
(CSP allows data: fonts via the new_tab_page_ui.cc patch). The output is what
gets copied to chrome/browser/resources/new_tab_page/new_tab_page.html.

Usage:
    python scripts/build-ntp-override.py [--out <path>]
"""
from __future__ import annotations

import argparse
import base64
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def font_face(family: str, path: Path) -> str:
    encoded = base64.b64encode(path.read_bytes()).decode('ascii')
    return (f"@font-face {{ font-family: '{family}'; "
            f"src: url(data:font/woff2;base64,{encoded}) format('woff2'); "
            f"font-weight: 400 700; font-style: normal; font-display: swap; }}")


def build_html() -> str:
    ntp_dir = ROOT / 'src' / 'overrides' / 'new_tab_page'
    template = (ntp_dir / 'new_tab_page.template.html').read_text(encoding='utf-8')
    css = (ntp_dir / 'cindra_ntp.css').read_text(encoding='utf-8')
    fonts = ROOT / 'branding' / 'fonts'
    fonts_css = '\n'.join([
        font_face('Instrument Sans', fonts / 'InstrumentSans-var.woff2'),
        font_face('JetBrains Mono', fonts / 'JetBrainsMono-var.woff2'),
    ])
    return (template.replace('/*__CINDRA_FONTS__*/', fonts_css)
                    .replace('/*__CINDRA_CSS__*/', css))


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description='Build the Cindra Lava NTP HTML')
    parser.add_argument('--out', type=Path, help='write to this path instead of stdout')
    args = parser.parse_args(argv)
    html = build_html()
    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(html, encoding='utf-8', newline='\n')
        print(f'wrote {args.out} ({len(html)} chars)')
    else:
        sys.stdout.write(html)
    return 0


if __name__ == '__main__':
    sys.exit(main())
