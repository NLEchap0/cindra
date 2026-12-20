#!/usr/bin/env node
// Regression check: Cindra must keep live page sessions intact while background
// tabs are frozen and their renderer working sets are trimmed. Opens several
// locally served tabs, stores DOM + JS state in each, hides them long enough
// for a trim cycle, then verifies on return that nothing was reloaded or
// discarded and that the state survived.
//
// Usage:
//   node scripts/session-smoke.mjs [--exe <chrome.exe>] [--report <json>] [--wait-ms 25000]
import { spawn } from 'node:child_process';
import { createServer as createNetServer } from 'node:net';
import { createServer as createHttpServer } from 'node:http';
import { mkdtempSync, rmSync, existsSync, writeFileSync, mkdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = dirname(dirname(fileURLToPath(import.meta.url)));
const TAB_COUNT = 4;

function parseArgs(argv) {
  const args = { exe: null, report: null, waitMs: 25000 };
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === '--exe') args.exe = argv[++i];
    else if (argv[i] === '--report') args.report = argv[++i];
    else if (argv[i] === '--wait-ms') args.waitMs = Number(argv[++i]);
  }
  if (!args.exe) {
    const candidates = ['Release', 'PgoUse', 'Dev'].map((c) =>
      join(ROOT, 'chromium', 'src', 'out', c, 'chrome.exe'));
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

function sleep(ms) {
  return new Promise((r) => setTimeout(r, ms));
}

async function waitFor(fn, timeoutMs = 20000, intervalMs = 200, label = 'condition') {
  const deadline = Date.now() + timeoutMs;
  let lastError = null;
  while (Date.now() < deadline) {
    try {
      const value = await fn();
      if (value) return value;
    } catch (err) {
      lastError = err;
    }
    await sleep(intervalMs);
  }
  throw new Error(`timeout waiting for ${label}${lastError ? ': ' + lastError.message : ''}`);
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

async function evaluate(cdp, sessionId, expression) {
  const res = await cdp.send('Runtime.evaluate',
    { expression, awaitPromise: true, returnByValue: true }, sessionId);
  if (res.exceptionDetails) {
    throw new Error('JS exception: ' +
      (res.exceptionDetails.exception?.description || res.exceptionDetails.text));
  }
  return res.result.value;
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (!existsSync(args.exe)) throw new Error(`Missing executable: ${args.exe}`);
  const profileDir = mkdtempSync(join(tmpdir(), 'cindra-session-'));
  const httpPort = await freePort();
  const server = createHttpServer((req, res) => {
    res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' });
    res.end('<!doctype html><meta charset="utf-8"><title>session test</title>' +
      '<input id="note"><div id="out"></div><script>' +
      'window.__loads = (window.__loads || 0) + 1;' +
      'document.getElementById("out").textContent = location.search;' +
      '</script>');
  });
  await new Promise((resolvePromise) => server.listen(httpPort, '127.0.0.1', resolvePromise));
  const debugPort = await freePort();
  const child = spawn(args.exe, [
    `--user-data-dir=${profileDir}`,
    '--no-first-run',
    '--no-default-browser-check',
    '--disable-search-engine-choice-screen',
    `--remote-debugging-port=${debugPort}`,
    'about:blank',
  ], { stdio: 'ignore', windowsHide: true });

  const results = [];
  const check = (id, name, pass, detail) => {
    results.push({ id, name, pass, detail });
    console.log(`${pass ? 'PASS' : 'FAIL'} ${id} ${name}${detail ? ' - ' + detail : ''}`);
  };

  let cdp = null;
  try {
    const version = await waitFor(async () => {
      if (child.exitCode !== null) throw new Error('browser exited early');
      const res = await fetch(`http://127.0.0.1:${debugPort}/json/version`);
      return res.ok ? res.json() : null;
    }, 30000, 250, 'DevTools endpoint');
    cdp = new Cdp(version.webSocketDebuggerUrl);
    await cdp.open();

    // Create one tab per iteration. Each new tab takes focus, so once the last
    // one is created we explicitly activate tab 0 to hide all the others.
    const tabs = [];
    for (let i = 0; i < TAB_COUNT; i++) {
      const url = `http://127.0.0.1:${httpPort}/tab?i=${i}`;
      const { targetId } = await cdp.send('Target.createTarget', { url });
      const { sessionId } = await cdp.send('Target.attachToTarget',
        { targetId, flatten: true });
      await cdp.send('Runtime.enable', {}, sessionId);
      await waitFor(async () => {
        return await evaluate(cdp, sessionId,
          'document.readyState === "complete" && location.search === "?i=' + i + '"');
      }, 20000, 150, `tab ${i} load`);
      const token = `tab-${i}-token`;
      await evaluate(cdp, sessionId, `
        window.__sessionToken = ${JSON.stringify(token)};
        window.__timeOrigin = performance.timeOrigin;
        document.getElementById('note').value = ${JSON.stringify('kept-' + i)};
        window.__loads
      `);
      tabs.push({ targetId, sessionId, token, url });
    }

    // Keep tab 0 active so tabs 1..3 stay hidden for a full trim cycle (the
    // trim policy skips visible tabs and trims hidden renderers every 10 s
    // after a 5 s grace period). Tab 0 stays visible as a control.
    await cdp.send('Target.activateTarget', { targetId: tabs[0].targetId });
    const waitMs = args.waitMs;
    await sleep(waitMs);

    let allStatePreserved = true;
    let allNotReloaded = true;
    for (let i = 0; i < tabs.length; i++) {
      const tab = tabs[i];
      await cdp.send('Target.activateTarget', { targetId: tab.targetId });
      await sleep(400);
      const state = await evaluate(cdp, tab.sessionId, `({
        token: window.__sessionToken,
        input: document.getElementById('note').value,
        timeOrigin: window.__timeOrigin,
        nowTimeOrigin: performance.timeOrigin,
        perfNow: performance.now(),
        loads: window.__loads,
        wasDiscarded: document.wasDiscarded === true
      })`);
      const stateOk = state.token === tab.token &&
        state.input === `kept-${i}` && state.loads === 1 &&
        state.timeOrigin === state.nowTimeOrigin;
      const noReload = state.timeOrigin === state.nowTimeOrigin &&
        state.perfNow > waitMs && !state.wasDiscarded;
      if (!stateOk) allStatePreserved = false;
      if (!noReload) allNotReloaded = false;
      check(`in-session-${i}`, `tab ${i} keeps DOM and JS session state`,
        stateOk, `token=${state.token} input=${state.input} loads=${state.loads}`);
      check(`no-reload-${i}`, `tab ${i} was not reloaded or discarded`,
        noReload, `perfNow=${Math.round(state.perfNow)}ms wasDiscarded=${state.wasDiscarded}`);
    }
    check('session-preserved', 'all page sessions intact after background trim',
      allStatePreserved && allNotReloaded,
      `${tabs.length - 1} hidden tabs kept live for ${waitMs} ms`);
  } catch (err) {
    check('harness', 'session smoke completed without errors', false, err.message);
  } finally {
    try { if (cdp) await cdp.send('Browser.close'); } catch { /* ignore */ }
    try { cdp?.close(); } catch { /* ignore */ }
    await sleep(500);
    if (child.exitCode === null) child.kill();
    server.close();
    await sleep(300);
    try { rmSync(profileDir, { recursive: true, force: true }); } catch { /* ignore */ }
  }

  const failed = results.filter((r) => !r.pass).length;
  if (args.report) {
    mkdirSync(dirname(args.report), { recursive: true });
    writeFileSync(args.report, JSON.stringify({
      exe: args.exe, waitMs: args.waitMs, results,
    }, null, 2) + '\n');
  }
  console.log(`== summary: ${results.length - failed} pass, ${failed} fail ==`);
  process.exit(failed ? 1 : 0);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
