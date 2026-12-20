#!/usr/bin/env python3
"""Builds the Cindra Lava new tab page HTML from its template.

- transpiles src/overrides/new_tab_page/cindra_ntp.ts to JS with the checkout's
  TypeScript compiler (Node is in chromium/src/third_party/node/win/node.exe),
- inlines cindra_ntp.css and the JS,
- embeds branding/fonts/*.woff2 as base64 data: URIs (the new_tab_page_ui.cc
  patch adds data: to the font-src CSP),
- prints the CSP sha256 hash for the inline script (the new_tab_page_ui.cc
  patch allows exactly that hash in script-src).

Usage:
    python scripts/build-ntp-override.py [--out <path>] [--hash-out <path>]
"""
from __future__ import annotations

import argparse
import base64
import hashlib
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def font_face(family: str, path: Path) -> str:
    encoded = base64.b64encode(path.read_bytes()).decode('ascii')
    return (f"@font-face {{ font-family: '{family}'; "
            f"src: url(data:font/woff2;base64,{encoded}) format('woff2'); "
            f"font-weight: 400 700; font-style: normal; font-display: swap; }}")


def transpile_ts(ts_path: Path) -> str:
    checkout = ROOT / 'chromium' / 'src'
    node = checkout / 'third_party' / 'node' / 'win' / 'node.exe'
    tsc = checkout / 'third_party' / 'node' / 'node_modules' / 'typescript' / 'lib' / 'tsc.js'
    if not node.exists() or not tsc.exists():
        raise SystemExit(f'TypeScript toolchain not found under {checkout}/third_party/node')
    with tempfile.TemporaryDirectory(prefix='cindra-ntp-') as tmp:
        out_dir = Path(tmp)
        proc = subprocess.run(
            [str(node), str(tsc), '--target', 'ES2020', '--module', 'ESNext',
             '--lib', 'ESNext,DOM,DOM.Iterable', '--skipLibCheck',
             '--outDir', str(out_dir), str(ts_path)],
            capture_output=True, text=True)
        if proc.returncode != 0:
            sys.stderr.write(proc.stdout + proc.stderr)
            raise SystemExit('cindra_ntp.ts transpile failed')
        js_file = out_dir / (ts_path.stem + '.js')
        js = js_file.read_text(encoding='utf-8')
    # Strip a trailing sourceMappingURL comment if present.
    lines = [line for line in js.splitlines() if not line.startswith('//# sourceMappingURL=')]
    js = '\n'.join(lines).rstrip('\n')
    # The inline script is an ES module: strings.m.js loads the localized data
    # into the shared load_time_data module, and this import exposes the same
    # instance to the page logic below.
    prelude = (
        "import {loadTimeData as __cindraLoadTimeData} from "
        "'chrome://resources/js/load_time_data.js';\n"
        "if (!globalThis.loadTimeData) { globalThis.loadTimeData = __cindraLoadTimeData; }\n")
    return prelude + js


def build_outputs() -> tuple[str, str]:
    ntp_dir = ROOT / 'src' / 'overrides' / 'new_tab_page'
    template = (ntp_dir / 'new_tab_page.template.html').read_text(encoding='utf-8')
    css = (ntp_dir / 'cindra_ntp.css').read_text(encoding='utf-8')
    js = transpile_ts(ntp_dir / 'cindra_ntp.ts')
    fonts = ROOT / 'branding' / 'fonts'
    fonts_css = '\n'.join([
        font_face('Instrument Sans', fonts / 'InstrumentSans-var.woff2'),
        font_face('JetBrains Mono', fonts / 'JetBrainsMono-var.woff2'),
    ])
    html = (template.replace('/*__CINDRA_FONTS__*/', fonts_css)
                    .replace('/*__CINDRA_CSS__*/', css)
                    .replace('/*__CINDRA_JS__*/', js))
    digest = base64.b64encode(hashlib.sha256(js.encode('utf-8')).digest()).decode('ascii')
    return html, "sha256-" + digest


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description='Build the Cindra Lava NTP HTML')
    parser.add_argument('--out', type=Path, help='write the HTML to this path')
    parser.add_argument('--hash-out', type=Path, help='write the CSP script hash to this path')
    args = parser.parse_args(argv)
    html, csp_hash = build_outputs()
    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(html, encoding='utf-8', newline='\n')
        print(f'wrote {args.out} ({len(html)} chars)')
    else:
        sys.stdout.write(html)
    if args.hash_out:
        args.hash_out.parent.mkdir(parents=True, exist_ok=True)
        args.hash_out.write_text(csp_hash + '\n', encoding='utf-8', newline='\n')
    print(f'csp-hash: {csp_hash}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
