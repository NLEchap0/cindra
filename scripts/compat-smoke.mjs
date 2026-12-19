#!/usr/bin/env node
// Automated compatibility smoke test for Cindra (Chromium downstream).
// Drives the browser through the Chrome DevTools Protocol using Node's built-in
// WebSocket (Node 22+). Covers the automatable part of
// docs/extension-compat-checklist.md:
//   EXT-8 (load unpacked), MV3-1, MV3-2 (static DNR ruleset), SW, POP, CS,
//   STO (storage persists across a full restart), ALM (alarm registered),
//   MSG (content <-> service worker), DNR-1 (block), DNR-2 (dynamic redirect),
//   DT-12 (remote debugging JSON) and DT-13 (target list).
//
// Usage:
//   node scripts/compat-smoke.mjs [--exe <chrome.exe>] [--report <json>] [--keep-profile]
import { spawn } from 'node:child_process';
import { createServer } from 'node:net';
import { createServer as createHttpServer } from 'node:http';
import { mkdtempSync, mkdirSync, cpSync, rmSync, existsSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = dirname(dirname(fileURLToPath(import.meta.url)));
const EXTENSION = join(ROOT, 'tests', 'compat-extension');

function parseArgs(argv) {
  const args = { exe: null, report: null, keepProfile: false };
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === '--exe') args.exe = argv[++i];
    else if (argv[i] === '--report') args.report = argv[++i];
    else if (argv[i] === '--keep-profile') args.keepProfile = true;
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
    this.events = [];
    this.ws.addEventListener('message', (event) => {
      const msg = JSON.parse(event.data);
      if (msg.id && this.pending.has(msg.id)) {
        const { resolve, reject } = this.pending.get(msg.id);
        this.pending.delete(msg.id);
        if (msg.error) reject(new Error(msg.error.message));
        else resolve(msg.result);
      } else if (msg.method) {
        this.events.push(msg);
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

async function sleep(ms) {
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

async function evaluate(cdp, sessionId, expression) {
  const res = await cdp.send('Runtime.evaluate',
    { expression, awaitPromise: true, returnByValue: true }, sessionId);
  if (res.exceptionDetails) {
    throw new Error('JS exception: ' +
      (res.exceptionDetails.exception?.description || res.exceptionDetails.text));
  }
  return res.result.value;
}

async function launchBrowser(exe, profileDir, port, extensionPath) {
  const args = [
    `--user-data-dir=${profileDir}`,
    '--no-first-run',
    '--no-default-browser-check',
    `--remote-debugging-port=${port}`,
    `--load-extension=${extensionPath}`,
    '--disable-search-engine-choice-screen',
    'about:blank',
  ];
  return spawn(exe, args, { stdio: 'ignore', windowsHide: true });
}

async function connectBrowser(port, child) {
  const versionUrl = `http://127.0.0.1:${port}/json/version`;
  const version = await waitFor(async () => {
    if (child.exitCode !== null) throw new Error('browser exited early');
    const res = await fetch(versionUrl);
    return res.ok ? res.json() : null;
  }, 30000, 250, 'DevTools endpoint');
  const cdp = new Cdp(version.webSocketDebuggerUrl);
  await cdp.open();
  return { cdp, version };
}

async function findExtensionWorker(cdp) {
  const target = await waitFor(async () => {
    const { targetInfos } = await cdp.send('Target.getTargets');
    return targetInfos.find((t) =>
      t.type === 'service_worker' && t.url.startsWith('chrome-extension://') &&
      t.url.endsWith('/sw.js'));
  }, 20000, 250, 'extension service worker');
  const url = new URL(target.url);
  const { sessionId } = await cdp.send('Target.attachToTarget',
    { targetId: target.targetId, flatten: true });
  await cdp.send('Runtime.enable', {}, sessionId);
  return { target, sessionId, extensionId: url.host };
}

// Evaluate in a session using an explicit execution context when available.
// Service worker targets need Runtime.enable and an execution context before
// extension APIs such as chrome.* are visible to Runtime.evaluate.
async function evaluateInContext(cdp, sessionId, expression) {
  let context = cdp.events.find((e) =>
    e.method === 'Runtime.executionContextCreated' &&
    e.sessionId === sessionId &&
    e.params.context.auxData && e.params.context.auxData.isDefault);
  if (!context) {
    for (let i = 0; i < 20 && !context; i++) {
      await sleep(150);
      context = cdp.events.find((e) =>
        e.method === 'Runtime.executionContextCreated' &&
        e.sessionId === sessionId &&
        e.params.context.auxData && e.params.context.auxData.isDefault);
    }
  }
  const params = { expression, awaitPromise: true, returnByValue: true };
  if (context) params.contextId = context.params.context.id;
  const res = await cdp.send('Runtime.evaluate', params, sessionId);
  if (res.exceptionDetails) {
    throw new Error('JS exception: ' +
      (res.exceptionDetails.exception?.description || res.exceptionDetails.text));
  }
  return res.result.value;
}

async function openTarget(cdp, url) {
  const { targetId } = await cdp.send('Target.createTarget', { url });
  const { sessionId } = await cdp.send('Target.attachToTarget',
    { targetId, flatten: true });
  return { targetId, sessionId };
}

async function closeBrowser(cdp, child) {
  try { await cdp.send('Browser.close'); } catch { /* socket may close first */ }
  cdp.close();
  await Promise.race([
    new Promise((r) => child.once('exit', r)),
    sleep(10000).then(() => { try { child.kill(); } catch { /* ignore */ } }),
  ]);
}

function createTestServer() {
  return new Promise((resolvePromise) => {
    const server = createHttpServer((req, res) => {
      const path = new URL(req.url, 'http://127.0.0.1').pathname;
      if (path === '/blocked.txt') {
        res.writeHead(200, { 'content-type': 'text/plain' });
        res.end('blocked resource');
        return;
      }
      if (path === '/redirected') {
        res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' });
        res.end('<!doctype html><title>redirected</title><h1 id="where">redirected</h1>');
        return;
      }
      res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' });
      res.end('<!doctype html><title>compat</title><h1 id="page">compat</h1>' +
        '<script>window.__messages=[];window.addEventListener("message",e=>window.__messages.push(e.data));</script>');
    });
    server.listen(0, '127.0.0.1', () => {
      resolvePromise({ server, port: server.address().port });
    });
  });
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (!existsSync(args.exe)) {
    console.error(`chrome.exe not found: ${args.exe}`);
    process.exit(2);
  }
  const profileDir = mkdtempSync(join(tmpdir(), 'cindra-compat-'));
  // Chromium writes indexed DNR rulesets into the loaded extension directory;
  // load a throwaway copy so the tracked tests/ folder stays clean.
  const extensionCopy = mkdtempSync(join(tmpdir(), 'cindra-compat-ext-'));
  cpSync(EXTENSION, extensionCopy, { recursive: true });
  const { server, port: httpPort } = await createTestServer();
  const results = [];
  const check = (id, name, ok, detail = '') => {
    results.push({ id, name, ok: Boolean(ok), detail });
    console.log(`${ok ? 'PASS' : 'FAIL'}  ${id} ${name}${detail ? ' - ' + detail : ''}`);
  };
  let child = null;
  let cdp = null;
  try {
    const debugPort = await freePort();
    child = await launchBrowser(args.exe, profileDir, debugPort, extensionCopy);
    const connected = await connectBrowser(debugPort, child);
    cdp = connected.cdp;
    check('DT-12', 'remote debugging JSON served', Boolean(connected.version.Browser),
      connected.version.Browser || '');

    const worker = await findExtensionWorker(cdp);
    const extId = worker.extensionId;
    const swEval = (expr) => evaluateInContext(cdp, worker.sessionId, expr);
    check('EXT-8', 'unpacked extension loaded (MV3 service worker)', Boolean(extId), extId);

    const manifestVersion = await swEval('chrome.runtime.getManifest().manifest_version');
    check('MV3-1', 'MV3 extension runs', manifestVersion === 3, `manifest_version=${manifestVersion}`);

    const rulesets = await swEval(
      'chrome.declarativeNetRequest.getEnabledRulesets().then(r => JSON.stringify(r))');
    check('MV3-2', 'static DNR ruleset enabled', rulesets.includes('cindra_rules'), rulesets);

    const alarm = await swEval(
      "chrome.alarms.get('cindra-test').then(a => a ? a.periodInMinutes : null)");
    check('ALM', 'alarm registered in service worker', alarm === 0.5, `period=${alarm}`);

    const page = await openTarget(cdp, `http://127.0.0.1:${httpPort}/`);
    const pageEval = (expr) => evaluate(cdp, page.sessionId, expr);
    const marker = await waitFor(async () =>
      pageEval("document.querySelector('#cindra-ext-marker')?.textContent || null"),
      15000, 250, 'content script marker');
    check('CS', 'content script injects marker', marker === 'content-script-ok', marker);

    const messages = await waitFor(async () => {
      const raw = await pageEval('JSON.stringify(window.__messages)');
      const parsed = JSON.parse(raw);
      const ping = parsed.find((m) => m && m.type === 'ping-result' && m.res && m.res.ok);
      return ping ? parsed : null;
    }, 15000, 250, 'content <-> SW message');
    check('MSG', 'content script message reaches SW and returns',
      messages.some((m) => m && m.type === 'content-ready'), `${messages.length} message(s)`);

    const blocked = await pageEval(
      "fetch('/blocked.txt').then(r => 'loaded:' + r.status).catch(() => 'blocked')");
    check('DNR-1', 'static block rule blocks request', blocked === 'blocked', String(blocked));

    const ruleResult = await swEval(
      `chrome.declarativeNetRequest.updateDynamicRules({removeRuleIds:[100],addRules:[{` +
      `id:100,priority:1,action:{type:'redirect',redirect:{url:'http://127.0.0.1:${httpPort}/redirected'}},` +
      `condition:{urlFilter:'redirect-me',resourceTypes:['main_frame']}}]})` +
      ".then(() => 'ok').catch(e => 'err:' + e.message)");
    let redirectOk = false;
    if (ruleResult === 'ok') {
      const redirectPage = await openTarget(cdp, `http://127.0.0.1:${httpPort}/redirect-me`);
      redirectOk = await waitFor(async () =>
        (await evaluate(cdp, redirectPage.sessionId, 'location.pathname')) === '/redirected',
        15000, 250, 'redirect').then(() => true).catch(() => false);
    }
    check('DNR-2', 'dynamic redirect rule works', redirectOk, ruleResult);

    const popup = await openTarget(cdp, `chrome-extension://${extId}/popup.html`);
    const popupEval = (expr) => evaluate(cdp, popup.sessionId, expr);
    const popupReady = await waitFor(async () => {
      const text = await popupEval("document.getElementById('status')?.textContent || ''");
      return text.startsWith('counter=') ? text : null;
    }, 15000, 250, 'popup status');
    await popupEval("document.getElementById('inc').click()");
    const popupAfter = await waitFor(async () => {
      const text = await popupEval("document.getElementById('status')?.textContent || ''");
      return text.includes('counter=1') ? text : null;
    }, 15000, 250, 'popup increment');
    check('POP', 'popup renders and talks to SW/storage', popupReady.includes('installed=yes'),
      `${popupReady} -> ${popupAfter}`);

    const targets = await cdp.send('Target.getTargets');
    const hasPage = targets.targetInfos.some((t) => t.type === 'page' && t.url.startsWith(`http://127.0.0.1:${httpPort}/`));
    const hasSw = targets.targetInfos.some((t) => t.type === 'service_worker' && t.url.includes(extId));
    check('DT-13', 'target list includes page and extension worker', hasPage && hasSw,
      `page=${hasPage} sw=${hasSw}`);

    await closeBrowser(cdp, child);
    cdp = null;

    // Restart the browser on the same profile: storage and extension must persist.
    child = await launchBrowser(args.exe, profileDir, debugPort, extensionCopy);
    const connected2 = await connectBrowser(debugPort, child);
    cdp = connected2.cdp;
    const worker2 = await findExtensionWorker(cdp);
    const state = JSON.parse(await evaluateInContext(cdp, worker2.sessionId,
      "chrome.storage.local.get(['installedAt','counter']).then(s => JSON.stringify(s))"));
    check('STO', 'storage.local persists across restart',
      Boolean(state.installedAt) && state.counter === 1, JSON.stringify(state));
    await closeBrowser(cdp, child);
    cdp = null;
  } catch (err) {
    check('RUN', 'harness completed', false, err.message);
    if (cdp) { try { await closeBrowser(cdp, child); } catch { /* ignore */ } }
  } finally {
    server.close();
    try { rmSync(extensionCopy, { recursive: true, force: true }); } catch { /* ignore */ }
    if (!args.keepProfile) {
      try { rmSync(profileDir, { recursive: true, force: true }); } catch { /* ignore */ }
    } else {
      console.log(`profile kept: ${profileDir}`);
    }
  }
  const passed = results.filter((r) => r.ok).length;
  const failed = results.length - passed;
  console.log(`== summary: ${passed} pass, ${failed} fail ==`);
  if (args.report) {
    mkdirSync(dirname(resolve(args.report)), { recursive: true });
    writeFileSync(args.report, JSON.stringify({ exe: args.exe, results, passed, failed }, null, 2));
  }
  process.exit(failed > 0 ? 1 : 0);
}

main();
