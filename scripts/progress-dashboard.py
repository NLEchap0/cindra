#!/usr/bin/env python3
"""Cindra build progress dashboard.

Serves a small read-only page on 127.0.0.1:8137 that parses the newest
chromium/build-*.log for [done/total] progress, estimates the compiler rate and
ETA, and shows machine state (compiler processes, disk free) plus the latest
lines of the execution ledger. It never touches the build.

Usage:
    python scripts/progress-dashboard.py [--port 8137] [--once]
`--once` prints the current JSON snapshot and exits (useful for tests).
"""
from __future__ import annotations

import argparse
import glob
import http.server
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1] / 'chromium'
PORT = 8137
TAIL_BYTES = 400_000
STEP_RE = re.compile(r'\[(\d+)/(\d+)\]')


class RateTracker:
    """Smoothed build rate estimator carried across JSON requests."""

    def __init__(self) -> None:
        self.last_time: float | None = None
        self.last_done: int = 0
        self.rate: float = 0.0

    def update(self, done: int, now: float) -> float:
        if self.last_time is not None and done >= self.last_done and now > self.last_time:
            instant = (done - self.last_done) / (now - self.last_time)
            self.rate = instant if self.rate == 0 else 0.7 * self.rate + 0.3 * instant
        self.last_time = now
        self.last_done = done
        return self.rate


def newest_log() -> str | None:
    logs = glob.glob(os.path.join(ROOT, 'build-*.log'))
    if not logs:
        return None
    return max(logs, key=os.path.getmtime)


def read_tail(path: str, nbytes: int) -> str:
    """Read the tail of a PowerShell Tee log (UTF-16) or a plain UTF-8 file."""
    size = os.path.getsize(path)
    with open(path, 'rb') as handle:
        handle.seek(max(0, size - nbytes))
        data = handle.read()
    if data[:2] in (b'\xff\xfe', b'\xfe\xff'):
        return data.decode('utf-16', 'replace')
    if data.count(b'\x00') > len(data) // 4:
        return data.decode('utf-16-le', 'replace')
    return data.decode('utf-8', 'replace')


def ledger_path() -> Path | None:
    override = os.environ.get('CINDRA_LEDGER')
    if override:
        return Path(override)
    ledgers = glob.glob(str(ROOT.parent / '.superpowers' / 'sdd' / '*' / 'progress.md'))
    if not ledgers:
        return None
    return Path(max(ledgers, key=os.path.getmtime))


def agent_progress() -> dict[str, Any]:
    """Recent non-empty lines of the execution ledger."""
    path = ledger_path()
    if path is None or not path.exists():
        return {'ok': False, 'lines': ['no ledger found']}
    try:
        text = read_tail(str(path), 12000)
        lines = [line.strip() for line in text.splitlines() if line.strip() and not line.startswith('#')]
        return {'ok': True, 'lines': lines[-14:]}
    except OSError as exc:
        return {'ok': False, 'lines': [str(exc)]}


def snapshot(tracker: RateTracker) -> dict[str, Any]:
    log = newest_log()
    if not log:
        return {'ok': False, 'error': 'no build log found'}
    data = read_tail(log, TAIL_BYTES)
    matches = STEP_RE.findall(data)
    done, total = (int(matches[-1][0]), int(matches[-1][1])) if matches else (0, 0)
    rate = tracker.update(done, time.time())
    eta_s = int((total - done) / rate) if rate > 0 and total > done else None
    failed = 'FAILED:' in data or 'build stopped' in data
    finished = not failed and total > 0 and done >= total
    lines = [line for line in data.splitlines() if line.strip()]
    last = lines[-1] if lines else ''
    drive = os.path.splitdrive(str(ROOT))[0] or os.path.sep
    try:
        free = shutil.disk_usage(drive).free
    except OSError:
        free = 0
    try:
        cp = subprocess.run(
            ['powershell', '-NoProfile', '-Command',
             '(Get-Process clang-cl -ErrorAction SilentlyContinue | Measure-Object).Count'],
            capture_output=True, text=True, timeout=10)
        procs = int((cp.stdout or '0').strip() or 0)
    except (OSError, ValueError, subprocess.SubprocessError):
        procs = -1
    return {
        'ok': True, 'log': os.path.basename(log), 'n': done, 'm': total,
        'pct': round(100 * done / total, 1) if total else 0,
        'rate': round(rate, 2), 'eta_s': eta_s,
        'free_gb': round(free / 1e9, 1), 'procs': procs,
        'done': finished, 'failed': failed, 'last': last.strip(),
        'updated': time.strftime('%H:%M:%S'),
        'agent': agent_progress(),
    }


PAGE = """<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>Cindra build</title>
<style>
  :root { --ground:#16120F; --panel:#201A16; --ink:#F2E9E1; --muted:#9A8B7E; --ember:#FF7A45; --line:#33291F; }
  * { box-sizing:border-box; }
  body { margin:0; background:var(--ground); color:var(--ink); font-family:'Segoe UI',system-ui,sans-serif; display:flex; align-items:center; justify-content:center; min-height:100vh; }
  .card { width:min(680px, 92vw); background:var(--panel); border:1px solid var(--line); border-radius:14px; padding:30px 32px 26px; }
  h1 { margin:0; font-size:22px; letter-spacing:-0.02em; }
  h1 span { color:var(--ember); }
  .sub { color:var(--muted); font-size:12.5px; margin:4px 0 22px; font-family:ui-monospace,Consolas,monospace; }
  .big { font-size:42px; font-weight:600; letter-spacing:-0.03em; }
  .big small { font-size:16px; color:var(--muted); font-weight:400; }
  .bar { height:10px; border-radius:999px; background:var(--ground); border:1px solid var(--line); overflow:hidden; margin:14px 0 8px; }
  .fill { height:100%; background:var(--ember); width:0%; }
  .row { display:flex; gap:18px; flex-wrap:wrap; color:var(--muted); font-size:12.5px; margin-top:10px; }
  .row b { color:var(--ink); font-weight:500; }
  .last { margin-top:18px; padding-top:12px; border-top:1px solid var(--line); color:var(--muted); font-family:ui-monospace,Consolas,monospace; font-size:11px; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }
  .st { display:inline-flex; align-items:center; gap:7px; font-size:12px; color:var(--muted); }
  .dot { width:7px; height:7px; border-radius:50%; background:var(--ember); }
  .dot.ok { background:#8FBF7A; } .dot.bad { background:#E5533D; }
  .agent { margin-top:16px; padding-top:12px; border-top:1px solid var(--line); }
  .agent-h { font-family:ui-monospace,Consolas,monospace; font-size:9.5px; letter-spacing:.08em; text-transform:uppercase; color:var(--muted); margin-bottom:8px; }
  .agent ul { margin:0; padding:0; list-style:none; display:grid; gap:6px; }
  .agent li { font-size:11.5px; line-height:1.45; color:var(--muted); padding-left:14px; position:relative; }
  .agent li::before { content:''; position:absolute; left:0; top:6px; width:5px; height:5px; border-radius:50%; background:var(--line); }
  .agent li:last-child { color:var(--ink); }
  .agent li:last-child::before { background:var(--ember); }
</style></head>
<body><div class="card">
  <h1>cindra<span>.</span> build</h1>
  <div class="sub" id="sub">connecting...</div>
  <div class="big"><span id="pct">-</span><small id="count"></small></div>
  <div class="bar"><div class="fill" id="fill"></div></div>
  <div class="row">
    <span class="st"><span class="dot" id="dot"></span><span id="status">-</span></span>
    <span>rate <b id="rate">-</b></span>
    <span>ETA <b id="eta">-</b></span>
    <span>compilers <b id="procs">-</b></span>
    <span>disk free <b id="disk">-</b></span>
  </div>
  <div class="last" id="last"></div>
  <div class="agent">
    <div class="agent-h">agent progress</div>
    <ul id="agent"></ul>
  </div>
</div>
<script>
function fmt(s) {
  if (s === null) return '-';
  var h = Math.floor(s/3600), m = Math.floor((s%3600)/60);
  return (h ? h + 'h ' : '') + m + 'm';
}
async function tick() {
  try {
    var r = await fetch('json', {cache: 'no-store'});
    var d = await r.json();
    if (!d.ok) { document.getElementById('sub').textContent = d.error; return; }
    document.getElementById('sub').textContent = d.log + ' - updated ' + d.updated;
    document.getElementById('pct').textContent = d.pct + '%';
    document.getElementById('count').textContent = '  ' + d.n.toLocaleString() + ' / ' + d.m.toLocaleString();
    document.getElementById('fill').style.width = d.pct + '%';
    document.getElementById('rate').textContent = d.rate + '/s';
    document.getElementById('eta').textContent = fmt(d.eta_s);
    document.getElementById('procs').textContent = d.procs;
    document.getElementById('disk').textContent = d.free_gb + ' GB';
    var st = document.getElementById('status'), dot = document.getElementById('dot');
    if (d.failed) { st.textContent = 'build failed'; dot.className = 'dot bad'; }
    else if (d.done) { st.textContent = 'completed'; dot.className = 'dot ok'; }
    else { st.textContent = 'running'; dot.className = 'dot'; }
    document.getElementById('last').textContent = d.last;
    var ul = document.getElementById('agent');
    if (d.agent && d.agent.lines) {
      ul.innerHTML = '';
      d.agent.lines.forEach(function (l) {
        var li = document.createElement('li');
        li.textContent = l;
        ul.appendChild(li);
      });
    }
  } catch (e) {
    document.getElementById('sub').textContent = 'server not reachable';
  }
}
tick(); setInterval(tick, 3000);
</script></body></html>"""


class DashboardHandler(http.server.BaseHTTPRequestHandler):
    tracker: RateTracker

    def do_GET(self) -> None:  # noqa: N802 (http.server API)
        if self.path.startswith('/json'):
            body = json.dumps(snapshot(self.tracker)).encode()
            ctype = 'application/json'
        else:
            body = PAGE.encode()
            ctype = 'text/html; charset=utf-8'
        self.send_response(200)
        self.send_header('Content-Type', ctype)
        self.send_header('Content-Length', str(len(body)))
        self.send_header('Cache-Control', 'no-store')
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, format: str, *args: Any) -> None:
        pass


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description='Cindra build progress dashboard')
    parser.add_argument('--port', type=int, default=PORT)
    parser.add_argument('--once', action='store_true', help='print one JSON snapshot and exit')
    args = parser.parse_args(argv)
    tracker = RateTracker()
    if args.once:
        print(json.dumps(snapshot(tracker)))
        return 0
    handler = type('BoundDashboardHandler', (DashboardHandler,), {'tracker': tracker})
    with http.server.ThreadingHTTPServer(('127.0.0.1', args.port), handler) as srv:
        print(f'dashboard on http://127.0.0.1:{args.port}', flush=True)
        srv.serve_forever()
    return 0


if __name__ == '__main__':
    sys.exit(main())
