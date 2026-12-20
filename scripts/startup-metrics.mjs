#!/usr/bin/env node
// Reads Chromium's own Startup.* histograms from a launched build via CDP
// (chrome://histograms/Startup) so startup is measured to first window paint
// rather than only to the main-window handle. Works on any Chromium build
// (Cindra, Chrome, Chrome for Testing).
//
// Usage:
//   node scripts/startup-metrics.mjs [--exe <chrome.exe>] [--settle 8]
//        [--urls url1,url2] [--profile <dir>] [--report <json>]
import { spawn } from 'node:child_process';
import { createServer } from 'node:net';
import { mkdtempSync, mkdirSync, existsSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = dirname(dirname(fileURLToPath(import.meta.url)));

function parseArgs(argv) {
  const args = { exe: null, settle: 8, urls: [], profile: null, report: null };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--exe') args.exe = argv[++i];
    else if (a === '--settle') args.settle = Number(argv[++i]);
    else if (a === '--urls') args.urls = argv[++i].split(',');
    else if (a === '--profile') args.profile = argv[++i];
    else if (a === '--report') args.report = argv[++i];
  }
  if (!args.exe) {
    const candidates = ['Release', 'PgoUse', 'Dev'].map((c) =>
      join(ROOT, 'chromium', 'src', 'out', c, 'chrome.exe'));
    args.exe = candidates.find((p) => existsSync(p)) || candidates[0];
  }
  return args;
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function freePort() {
  return new Promise((resolvePromise, reject) => {
    const srv = createServer();
    srv.once('error', reject);
    srv.listen(0, '127.0.0.1', () => {
      const port = srv.address().port;
      srv.close(() => resolvePromise(port));
    });
  });
}

class Cdp {
  constructor(url) {
    this.ws = new WebSocket(url);
    this.nextId = 1;
    this.pending = new Map();
    this.ws.addEventListener('message', (event) => {
      const msg = JSON.parse(event.data);
      if (msg.id && this.pending.has(msg.id)) {
        const { resolve, reject } = this.pending.get(msg.id);
        this.pending.delete(msg.id);
        if (msg.error) reject(new Error(msg.error.message));
        else resolve(msg.result);
      }
    });
  }
  open() {
    return new Promise((resolvePromise, reject) => {
      this.ws.addEventListener('open', () => resolvePromise(), { once: true });
      this.ws.addEventListener('error', () => reject(new Error('CDP socket error')), { once: true });
    });
  }
  send(method, params = {}, sessionId) {
    const id = this.nextId++;
    const payload = { id, method, params };
    if (sessionId) payload.sessionId = sessionId;
    return new Promise((resolvePromise, reject) => {
      this.pending.set(id, { resolve: resolvePromise, reject });
      this.ws.send(JSON.stringify(payload));
    });
  }
  close() {
    try { this.ws.close(); } catch { /* ignore */ }
  }
}

function parseMean(header) {
  const m = /recorded (\d+) samples?, mean = ([0-9.]+)/.exec(header || '');
  return m ? { samples: Number(m[1]), mean: Number(m[2]) } : null;
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (!existsSync(args.exe)) {
    console.error(`chrome.exe not found: ${args.exe}`);
    process.exit(2);
  }
  const freshProfile = mkdtempSync(join(tmpdir(), 'cindra-startup-'));
  const profile = args.profile || freshProfile;
  if (!args.profile && !existsSync(profile)) mkdirSync(profile, { recursive: true });
  const port = await freePort();
  const browserArgs = [
    `--user-data-dir=${profile}`,
    '--no-first-run',
    '--no-default-browser-check',
    `--remote-debugging-port=${port}`,
    ...args.urls,
  ];
  if (args.urls.length === 0) browserArgs.push('about:blank');
  const child = spawn(args.exe, browserArgs, { stdio: 'ignore', windowsHide: true });
  let cdp = null;
  const result = { exe: args.exe, profile: args.profile ? 'existing' : 'fresh', histograms: {} };
  try {
    const version = await (async () => {
      for (let i = 0; i < 200; i++) {
        if (child.exitCode !== null) throw new Error('browser exited early');
        try {
          const r = await fetch(`http://127.0.0.1:${port}/json/version`);
          if (r.ok) return await r.json();
        } catch { /* not ready */ }
        await sleep(200);
      }
      throw new Error('DevTools endpoint not ready');
    })();
    result.browser = version.Browser;
    cdp = new Cdp(version.webSocketDebuggerUrl);
    await cdp.open();
    await sleep(args.settle * 1000);

    const { targetId } = await cdp.send('Target.createTarget', { url: 'chrome://histograms/Startup' });
    const { sessionId } = await cdp.send('Target.attachToTarget', { targetId, flatten: true });
    await sleep(2500);
    const expr = `JSON.stringify(Array.from(document.querySelectorAll('[histogram-name^="Startup."]')).map(d => ({ name: d.getAttribute('histogram-name'), header: d.querySelector('.histogram-header-text')?.textContent || '' })))`;
    const res = await cdp.send('Runtime.evaluate', { expression: expr, returnByValue: true }, sessionId);
    const rows = JSON.parse(res.result.value || '[]');
    for (const row of rows) {
      const parsed = parseMean(row.header);
      if (parsed) result.histograms[row.name] = parsed;
    }
    await cdp.send('Browser.close').catch(() => {});
    cdp.close();
    await Promise.race([
      new Promise((r) => child.once('exit', r)),
      sleep(10000).then(() => { try { child.kill(); } catch { /* ignore */ } }),
    ]);
  } finally {
    if (cdp) cdp.close();
    if (!args.profile) {
      try { rmSync(freshProfile, { recursive: true, force: true }); } catch { /* ignore */ }
    }
  }

  const interesting = [
    'Startup.Temperature',
    'Startup.BrowserWindowDisplay',
    'Startup.BrowserWindow.FirstPaint',
    'Startup.BrowserMessageLoopFirstIdle',
    'Startup.LoadTime.ApplicationStartToChromeMain',
    'Startup.GPU.LoadTime.ApplicationStartToGpuInitialized',
    'Startup.FirstWebContents.FinishReason',
  ];
  console.log(`browser: ${result.browser}`);
  for (const name of interesting) {
    const h = result.histograms[name];
    if (h) console.log(`${name}: mean=${h.mean} ms (samples=${h.samples})`);
  }
  const others = Object.keys(result.histograms).filter((n) => !interesting.includes(n));
  if (others.length) {
    console.log('other Startup.* histograms collected: ' + others.length);
  }
  if (args.report) {
    mkdirSync(dirname(resolve(args.report)), { recursive: true });
    writeFileSync(args.report, JSON.stringify(result, null, 2));
    console.log(`report: ${args.report}`);
  }
  process.exit(0);
}

main().catch((err) => {
  console.error(err.stack || err.message);
  process.exit(1);
});
