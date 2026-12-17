#!/usr/bin/env python3
"""Cindra build progress dashboard.

Serves a small live page on 127.0.0.1:8137 that parses the newest
chromium/build-chrome*.log for [done/total] progress, estimates the rate and
ETA, and shows machine state (compiler processes, disk free).
Read-only: it never touches the build.
"""
import glob
import http.server
import json
import os
import re
import shutil
import subprocess
import time

ROOT = r'E:\Repositories\cindra\chromium'
PORT = 8137
TAIL_BYTES = 400_000

_state = {'t': None, 'n': 0, 'rate': 0.0}


def newest_log():
    logs = glob.glob(os.path.join(ROOT, 'build-chrome*.log'))
    if not logs:
        return None
    return max(logs, key=os.path.getmtime)


def read_tail(path, nbytes):
    """Read the tail of a file written by PowerShell Tee (UTF-16) or plain UTF-8."""
    size = os.path.getsize(path)
    with open(path, 'rb') as f:
        f.seek(max(0, size - nbytes))
        data = f.read()
    if data[:2] in (b'\xff\xfe', b'\xfe\xff'):
        return data.decode('utf-16', 'replace')
    if data.count(b'\x00') > len(data) // 4:
        return data.decode('utf-16-le', 'replace')
    return data.decode('utf-8', 'replace')


LEDGER = r'E:\Repositories\cindra\.superpowers\sdd\2026-12-17-m0-environment-and-repo\progress.md'


def agent_progress():
    """Recent lines of the execution ledger: what the agent is doing."""
    try:
        text = read_tail(LEDGER, 12000)
        lines = [l.strip() for l in text.splitlines() if l.strip() and not l.startswith('#')]
        return {'ok': True, 'lines': lines[-14:]}
    except Exception as e:  # the ledger is optional
        return {'ok': False, 'lines': [str(e)]}


def progress():
    log = newest_log()
    if not log:
        return {'ok': False, 'error': 'no build log found'}
    data = read_tail(log, TAIL_BYTES)
    matches = re.findall(r'\[(\d+)/(\d+)\]', data)
    n, m = (int(matches[-1][0]), int(matches[-1][1])) if matches else (0, 0)
    now = time.time()
    if _state['t'] is not None and n >= _state['n'] and now > _state['t']:
        inst = (n - _state['n']) / (now - _state['t'])
        _state['rate'] = inst if _state['rate'] == 0 else 0.7 * _state['rate'] + 0.3 * inst
    _state.update(t=now, n=n)

    rate = _state['rate']
    eta_s = int((m - n) / rate) if rate > 0 and m > n else None
    done = bool(re.search(r'FAILED:|build stopped', data)) is False and m > 0 and n >= m
    failed = 'FAILED:' in data or 'build stopped' in data
    last = [l for l in data.splitlines() if l.strip()][-1] if data.splitlines() else ''
    free = shutil.disk_usage('E:\\').free
    try:
        cp = subprocess.run(
            ['powershell', '-NoProfile', '-Command',
             "(Get-Process clang-cl -ErrorAction SilentlyContinue | Measure-Object).Count"],
            capture_output=True, text=True, timeout=10)
        procs = int((cp.stdout or '0').strip() or 0)
    except Exception:
        procs = -1
    return {
        'ok': True, 'log': os.path.basename(log), 'n': n, 'm': m,
        'pct': round(100 * n / m, 1) if m else 0,
        'rate': round(rate, 2), 'eta_s': eta_s,
        'free_gb': round(free / 1e9, 1), 'procs': procs,
        'done': done, 'failed': failed, 'last': last.strip(),
        'updated': time.strftime('%H:%M:%S'),
        'agent': agent_progress(),
    }


PAGE = """<!DOCTYPE html>
<html lang="it"><head><meta charset="utf-8"><title>Cindra build</title>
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
  .fill { height:100%; background:linear-gradient(90deg,#C25B33,var(--ember)); width:0%; }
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
    <span>velocità <b id="rate">-</b></span>
    <span>ETA <b id="eta">-</b></span>
    <span>compilatori <b id="procs">-</b></span>
    <span>disco <b id="disk">-</b></span>
  </div>
  <div class="last" id="last"></div>
  <div class="agent">
    <div class="agent-h">progressi agente</div>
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
    document.getElementById('sub').textContent = d.log + ' · aggiornato ' + d.updated;
    document.getElementById('pct').textContent = d.pct + '%';
    document.getElementById('count').textContent = '  ' + d.n.toLocaleString() + ' / ' + d.m.toLocaleString();
    document.getElementById('fill').style.width = d.pct + '%';
    document.getElementById('rate').textContent = d.rate + '/s';
    document.getElementById('eta').textContent = fmt(d.eta_s);
    document.getElementById('procs').textContent = d.procs;
    document.getElementById('disk').textContent = d.free_gb + ' GB';
    var st = document.getElementById('status'), dot = document.getElementById('dot');
    if (d.failed) { st.textContent = 'errore nella build'; dot.className = 'dot bad'; }
    else if (d.done) { st.textContent = 'completata'; dot.className = 'dot ok'; }
    else { st.textContent = 'in corso'; dot.className = 'dot'; }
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
    document.getElementById('sub').textContent = 'server non raggiungibile';
  }
}
tick(); setInterval(tick, 3000);
</script></body></html>"""


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path.startswith('/json'):
            body = json.dumps(progress()).encode()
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

    def log_message(self, *a):
        pass


if __name__ == '__main__':
    with http.server.ThreadingHTTPServer(('127.0.0.1', PORT), Handler) as srv:
        print('dashboard on http://127.0.0.1:%d' % PORT, flush=True)
        srv.serve_forever()
