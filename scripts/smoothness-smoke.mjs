#!/usr/bin/env node
// Lightweight smoothness/responsiveness smoke for Cindra and Chrome.
// Opens many local tabs through CDP, waits for background freezing/trimming,
// measures tab-switch latency to the first two animation frames (cold and warm)
// and records rAF frame intervals during a synthesized scroll gesture.
// This is a practical in-repo metric, not Chromium's full Telemetry harness.
//
// Usage:
//   node scripts/smoothness-smoke.mjs [--exe <chrome.exe>] [--tabs 32]
//        [--settle 15000] [--label cindra] [--report <json>]
import { spawn } from 'node:child_process';
import { createServer as createNetServer } from 'node:net';
import { createServer as createHttpServer } from 'node:http';
import { mkdtempSync, mkdirSync, rmSync, existsSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = dirname(dirname(fileURLToPath(import.meta.url)));
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function parseArgs(argv) {
  const args = { exe: null, tabs: 32, settle: 15000, label: 'cindra', report: null };
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === '--exe') args.exe = argv[++i];
    else if (argv[i] === '--tabs') args.tabs = Number(argv[++i]);
    else if (argv[i] === '--settle') args.settle = Number(argv[++i]);
    else if (argv[i] === '--label') args.label = argv[++i];
    else if (argv[i] === '--report') args.report = argv[++i];
  }
  if (!args.exe) {
    const candidates = ['PgoUse', 'Release', 'Dev'].map((c) => join(ROOT, 'chromium', 'src', 'out', c, 'chrome.exe'));
    args.exe = candidates.find((p) => existsSync(p)) || candidates[0];
  }
  return args;
}

function freePort() {
  return new Promise((resolvePromise, reject) => {
    const srv = createNetServer();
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
        const { resolve: resolvePromise, reject } = this.pending.get(msg.id);
        this.pending.delete(msg.id);
        if (msg.error) reject(new Error(msg.error.message));
        else resolvePromise(msg.result);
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
  close() { try { this.ws.close(); } catch { /* ignore */ } }
}

async function waitFor(fn, timeoutMs = 30000, intervalMs = 200, label = 'condition') {
  const deadline = Date.now() + timeoutMs;
  let lastError = null;
  while (Date.now() < deadline) {
    try {
      const value = await fn();
      if (value) return value;
    } catch (err) { lastError = err; }
    await sleep(intervalMs);
  }
  throw new Error(`timeout waiting for ${label}${lastError ? ': ' + lastError.message : ''}`);
}

async function evaluate(cdp, sessionId, expression, timeoutMs = 8000) {
  const res = await Promise.race([
    cdp.send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true }, sessionId),
    sleep(timeoutMs).then(() => ({ __timeout: true })),
  ]);
  if (res.__timeout) throw new Error('Runtime.evaluate timed out');
  if (res.exceptionDetails) {
    throw new Error('JS exception: ' + (res.exceptionDetails.exception?.description || res.exceptionDetails.text));
  }
  return res.result.value;
}

function percentile(sorted, p) {
  if (!sorted.length) return 0;
  const idx = Math.min(sorted.length - 1, Math.max(0, Math.ceil((p / 100) * sorted.length) - 1));
  return sorted[idx];
}

function summarize(values) {
  const clean = values.filter((v) => Number.isFinite(v) && v >= 0).map((v) => Math.round(v * 10) / 10).sort((a, b) => a - b);
  if (!clean.length) return { count: 0, median: 0, p95: 0, min: 0, max: 0 };
  return {
    count: clean.length,
    median: Math.round(percentile(clean, 50) * 10) / 10,
    p95: Math.round(percentile(clean, 95) * 10) / 10,
    min: clean[0],
    max: clean[clean.length - 1],
  };
}

function scrollPageHtml(index) {
  return `<!doctype html><html><head><meta charset="utf-8"><title>Tab ${index}</title>` +
    '<style>body{margin:0;background:#16120F;color:#F2E9E1;font-family:system-ui,sans-serif}' +
    'section{height:700px;border-bottom:1px solid #33291F;padding:24px;box-sizing:border-box}' +
    '.card{background:#201A16;border-radius:12px;padding:18px;margin-bottom:10px}</style></head><body>' +
    '<div id="root"></div><script>' +
    `const i=${index};const root=document.getElementById('root');` +
    'for(let n=0;n<36;n++){const s=document.createElement("section");s.textContent="Tab "+i+" section "+n;' +
    'for(let k=0;k<6;k++){const d=document.createElement("div");d.className="card";d.textContent="Row "+n+"."+k+" — Cindra smoothness probe";s.appendChild(d);}root.appendChild(s);}' +
    'window.__frames=[];window.__recording=false;' +
    'function tick(t){if(window.__recording)window.__frames.push(t);requestAnimationFrame(tick);}requestAnimationFrame(tick);' +
    '</script></body></html>';
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (!existsSync(args.exe)) throw new Error(`Missing executable: ${args.exe}`);
  const profile = mkdtempSync(join(tmpdir(), 'cindra-smooth-'));
  const httpPort = await freePort();
  const server = createHttpServer((req, res) => {
    const url = new URL(req.url, 'http://127.0.0.1');
    const index = Number(url.searchParams.get('i') || 0);
    res.writeHead(200, { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store' });
    res.end(scrollPageHtml(index));
  });
  await new Promise((resolvePromise) => server.listen(httpPort, '127.0.0.1', resolvePromise));
  const debugPort = await freePort();
  const child = spawn(args.exe, [
    `--user-data-dir=${profile}`, '--no-first-run', '--no-default-browser-check',
    '--disable-search-engine-choice-screen', '--window-size=1280,800',
    `--remote-debugging-port=${debugPort}`, 'about:blank',
  ], { stdio: 'ignore', windowsHide: true });

  let cdp;
  try {
    const version = await waitFor(async () => {
      if (child.exitCode !== null) throw new Error('browser exited early');
      const res = await fetch(`http://127.0.0.1:${debugPort}/json/version`);
      return res.ok ? res.json() : null;
    }, 30000, 250, 'DevTools endpoint');
    cdp = new Cdp(version.webSocketDebuggerUrl);
    await cdp.open();

    const tabs = [];
    for (let i = 0; i < args.tabs; i++) {
      const { targetId } = await cdp.send('Target.createTarget', { url: `http://127.0.0.1:${httpPort}/scroll?i=${i}` });
      const { sessionId } = await cdp.send('Target.attachToTarget', { targetId, flatten: true });
      await cdp.send('Runtime.enable', {}, sessionId);
      tabs.push({ targetId, sessionId, index: i });
    }
    await waitFor(async () => {
      for (const tab of tabs) {
        const ok = await evaluate(cdp, tab.sessionId, 'document.readyState === "complete"', 5000).catch(() => false);
        if (!ok) return false;
      }
      return true;
    }, 30000, 250, 'all tabs loaded');
    await sleep(args.settle);

    // Tab-switch latency: two passes. Pass 1 is cold (hidden/frozen tabs),
    // pass 2 revisits the same tabs (warm).
    const cold = [];
    const warm = [];
    const coldPass = async () => {
      for (let i = 0; i < tabs.length; i++) {
        const tab = tabs[i];
        const start = performance.now();
        await cdp.send('Target.activateTarget', { targetId: tab.targetId });
        const elapsed = await evaluate(cdp, tab.sessionId, `new Promise((resolve) => {
          let done = false;
          const finish = () => { if (!done) { done = true; resolve(performance.now()); } };
          requestAnimationFrame(() => requestAnimationFrame(finish));
          setTimeout(finish, 4000);
        })`, 6000);
        cold.push({ index: i, ms: Math.max(0, performance.now() - start), pageNow: elapsed });
      }
    };
    const warmPass = async () => {
      for (let i = 0; i < tabs.length; i++) {
        const tab = tabs[i];
        const start = performance.now();
        await cdp.send('Target.activateTarget', { targetId: tab.targetId });
        await evaluate(cdp, tab.sessionId, `new Promise((resolve) => {
          let done = false;
          const finish = () => { if (!done) { done = true; resolve(performance.now()); } };
          requestAnimationFrame(() => requestAnimationFrame(finish));
          setTimeout(finish, 4000);
        })`, 6000);
        warm.push({ index: i, ms: Math.max(0, performance.now() - start) });
      }
    };
    await coldPass();
    await warmPass();

    // Scroll frame sampling on the active tab.
    const scrollTab = tabs[tabs.length - 1];
    await cdp.send('Target.activateTarget', { targetId: scrollTab.targetId });
    await sleep(400);
    await evaluate(cdp, scrollTab.sessionId, 'window.scrollTo(0, 0); window.__frames = []; window.__recording = true; true');
    try {
      await cdp.send('Input.synthesizeScrollGesture', {
        x: 640, y: 420, yDistance: -2400, speed: 1200,
        gestureSourceType: 'mouse', repeatCount: 1, repeatDelayMs: 0,
      }, scrollTab.sessionId);
    } catch {
      // Fallback if synthesizeScrollGesture is unavailable.
      await evaluate(cdp, scrollTab.sessionId, `new Promise((resolve) => {
        let n = 0;
        function step() { window.scrollBy(0, 60); n++; if (n < 80) requestAnimationFrame(step); else resolve(true); }
        requestAnimationFrame(step);
      })`, 10000);
    }
    await sleep(700);
    const frameTs = await evaluate(cdp, scrollTab.sessionId, 'window.__recording = false; window.__frames.slice()');
    const intervals = [];
    for (let i = 1; i < frameTs.length; i++) intervals.push(frameTs[i] - frameTs[i - 1]);
    const long25 = intervals.filter((v) => v > 25).length;
    const long50 = intervals.filter((v) => v > 50).length;
    const scroll = {
      frames: frameTs.length,
      durationMs: frameTs.length ? Math.round(frameTs[frameTs.length - 1] - frameTs[0]) : 0,
      intervals: summarize(intervals),
      over25ms: long25,
      over50ms: long50,
      pctOver25ms: intervals.length ? Math.round((long25 / intervals.length) * 1000) / 10 : 0,
    };

    const report = {
      exe: args.exe,
      label: args.label,
      tabs: args.tabs,
      settleMs: args.settle,
      timestampUtc: new Date().toISOString(),
      tabSwitchCold: summarize(cold.map((x) => x.ms)),
      tabSwitchWarm: summarize(warm.map((x) => x.ms)),
      tabSwitchColdMs: cold.map((x) => Math.round(x.ms * 10) / 10),
      tabSwitchWarmMs: warm.map((x) => Math.round(x.ms * 10) / 10),
      scroll,
      pageTimers: { cold: cold.every((x) => x.pageNow > 0), warm: warm.every((x) => x.ms >= 0) },
    };
    console.log(`${args.label} tabs=${args.tabs} settle=${args.settle}ms`);
    console.log(`tab switch cold: median=${report.tabSwitchCold.median}ms p95=${report.tabSwitchCold.p95}ms max=${report.tabSwitchCold.max}ms`);
    console.log(`tab switch warm: median=${report.tabSwitchWarm.median}ms p95=${report.tabSwitchWarm.p95}ms max=${report.tabSwitchWarm.max}ms`);
    console.log(`scroll: frames=${scroll.frames} p95=${scroll.intervals.p95}ms >25ms=${scroll.over25ms} >50ms=${scroll.over50ms}`);
    if (args.report) {
      const out = resolve(args.report);
      mkdirSync(dirname(out), { recursive: true });
      writeFileSync(out, JSON.stringify(report, null, 2) + '\n');
      console.log('report saved:', out);
    }
  } finally {
    try { if (cdp) await cdp.send('Browser.close'); } catch { /* ignore */ }
    try { cdp?.close(); } catch { /* ignore */ }
    await sleep(600);
    if (child.exitCode === null) child.kill();
    server.close();
    await sleep(250);
    try { rmSync(profile, { recursive: true, force: true }); } catch { /* ignore */ }
  }
}

main().catch((err) => { console.error(err); process.exit(1); });
