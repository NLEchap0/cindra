#!/usr/bin/env node
// Automated smoke test for Cindra's opt-in bundled ad blocker.
// Verifies:
//  - off by default (fresh profile, no pref -> no extension, ad request loads)
//  - pref on installs the local CRX and blocks a rule-matched domain
//  - Settings privacy toggle exists and chrome.settingsPrivate can read/write
//    cindra.adblock_enabled (allowlisted pref)
//  - turning the pref off withdraws/uninstalls the extension and ads load
//  - turning it back on re-installs it and blocks again
//  - pref state persists across a browser restart
//
// Usage: node scripts/adblock-smoke.mjs [--exe <chrome.exe>] [--report <json>]
import { spawn } from 'node:child_process';
import { createServer as createNetServer } from 'node:net';
import { createServer as createHttpServer } from 'node:http';
import { mkdtempSync, mkdirSync, rmSync, existsSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = dirname(dirname(fileURLToPath(import.meta.url)));
const EXTENSION_ID = 'gceclfbdfehlpcccgnbgojklhadknkcc';
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function parseArgs(argv) {
  const args = { exe: null, report: null };
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === '--exe') args.exe = argv[++i];
    else if (argv[i] === '--report') args.report = argv[++i];
  }
  if (!args.exe) {
    const candidates = ['PgoUse', 'Release', 'Dev'].map((c) =>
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

async function waitFor(fn, timeoutMs = 20000, intervalMs = 250, label = 'condition') {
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

async function evaluate(cdp, sessionId, expression, timeoutMs = 10000) {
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

async function openPage(cdp, url) {
  const { targetId } = await cdp.send('Target.createTarget', { url });
  const { sessionId } = await cdp.send('Target.attachToTarget', { targetId, flatten: true });
  await cdp.send('Runtime.enable', {}, sessionId);
  await waitFor(async () => {
    try {
      return await evaluate(cdp, sessionId, 'document.readyState === "complete"', 4000);
    } catch { return false; }
  }, 20000, 200, `page load ${url}`);
  return { targetId, sessionId };
}

async function closePage(cdp, page) {
  try { await cdp.send('Target.closeTarget', { targetId: page.targetId }); } catch { /* ignore */ }
}

async function launch(exe, profile, port, hostResolverRules) {
  const debugPort = await freePort();
  const child = spawn(exe, [
    `--user-data-dir=${profile}`, '--no-first-run', '--no-default-browser-check',
    '--disable-search-engine-choice-screen', '--window-size=1200,800',
    `--remote-debugging-port=${debugPort}`,
    `--host-resolver-rules=${hostResolverRules}`,
    'about:blank',
  ], { stdio: 'ignore', windowsHide: true });
  const version = await waitFor(async () => {
    if (child.exitCode !== null) throw new Error('browser exited early');
    const res = await fetch(`http://127.0.0.1:${debugPort}/json/version`);
    return res.ok ? res.json() : null;
  }, 30000, 250, 'DevTools endpoint');
  const cdp = new Cdp(version.webSocketDebuggerUrl);
  await cdp.open();
  return { child, cdp };
}

async function stop(session) {
  try { await session.cdp.send('Browser.close'); } catch { /* ignore */ }
  try { session.cdp.close(); } catch { /* ignore */ }
  await sleep(600);
  if (session.child.exitCode === null) {
    try { session.child.kill(); } catch { /* ignore */ }
  }
  await sleep(250);
}

async function runTestPage(cdp, testUrl) {
  const page = await openPage(cdp, testUrl);
  try {
    return await waitFor(async () => {
      const result = await evaluate(cdp, page.sessionId, 'window.__adTest || ""');
      return result && result !== 'pending' ? result : null;
    }, 10000, 150, 'ad probe result');
  } finally {
    await closePage(cdp, page);
  }
}

function testPageHtml(port) {
  const adUrl = `http://doubleclick.net:${port}/ad.js`;
  return `<!doctype html><meta charset="utf-8"><title>adblock probe</title><body>
<script>
window.__adTest = 'pending';
fetch(${JSON.stringify(adUrl)}, {mode: 'no-cors', cache: 'no-store'})
  .then(() => { window.__adTest = 'loaded'; })
  .catch(() => { window.__adTest = 'blocked'; });
</script></body>`;
}

async function extensionInstalled(cdp) {
  const page = await openPage(cdp, 'chrome://extensions-internals');
  try {
    return await evaluate(cdp, page.sessionId, `(() => {
      const text = document.body ? document.body.innerText : '';
      return text.includes(${JSON.stringify(EXTENSION_ID)});
    })()`, 5000);
  } finally {
    await closePage(cdp, page);
  }
}

async function checkSettings(cdp) {
  const page = await openPage(cdp, 'chrome://settings/privacy');
  try {
    return await waitFor(async () => {
      const state = await evaluate(cdp, page.sessionId, `(async () => {
        const prefs = await new Promise((resolve) => {
          chrome.settingsPrivate.getAllPrefs((p) => resolve(p));
        });
        const pref = prefs.find((p) => p.key === 'cindra.adblock_enabled');
        if (!pref) return { found: false };
        function deepFind(root) {
          for (const el of root.querySelectorAll('*')) {
            if (el.id === 'cindraAdblockToggle') return el;
            if (el.shadowRoot) {
              const found = deepFind(el.shadowRoot);
              if (found) return found;
            }
          }
          return null;
        }
        const toggle = deepFind(document);
        return {
          found: true,
          value: pref.value,
          type: pref.type,
          toggleFound: !!toggle,
          toggleLabel: toggle ? (toggle.label || toggle.getAttribute('label') || '') : '',
        };
      })()`, 8000);
      return state.found && state.toggleFound ? state : null;
    }, 20000, 300, 'Settings privacy toggle');
  } finally {
    await closePage(cdp, page);
  }
}

async function setSettingsPref(cdp, value) {
  const page = await openPage(cdp, 'chrome://settings/privacy');
  try {
    return await evaluate(cdp, page.sessionId, `new Promise((resolve) => {
      if (!chrome.settingsPrivate || !chrome.settingsPrivate.setPref) {
        resolve({ ok: false, error: 'settingsPrivate unavailable' });
        return;
      }
      chrome.settingsPrivate.setPref('cindra.adblock_enabled', ${value ? 'true' : 'false'}, '', () => {
        resolve({ ok: true });
      });
      setTimeout(() => resolve({ ok: false, error: 'setPref timeout' }), 5000);
    })`, 8000);
  } finally {
    await closePage(cdp, page);
  }
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (!existsSync(args.exe)) throw new Error(`Missing executable: ${args.exe}`);
  const profile = mkdtempSync(join(tmpdir(), 'cindra-adblock-'));
  const httpPort = await freePort();
  const server = createHttpServer((req, res) => {
    const url = new URL(req.url, 'http://127.0.0.1');
    if (url.pathname === '/ad.js') {
      res.writeHead(200, { 'content-type': 'application/javascript', 'cache-control': 'no-store' });
      res.end('window.__adLoaded = true;');
      return;
    }
    res.writeHead(200, { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store' });
    res.end(testPageHtml(httpPort));
  });
  await new Promise((resolvePromise) => server.listen(httpPort, '127.0.0.1', resolvePromise));
  const testUrl = `http://127.0.0.1:${httpPort}/test`;
  const hostRules = 'MAP doubleclick.net 127.0.0.1';
  const checks = [];
  const check = (name, ok, detail = '') => {
    checks.push({ name, ok: !!ok, detail });
    console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}${detail ? ' - ' + detail : ''}`);
  };

  let session = null;
  try {
    // 1. Fresh profile: pref defaults false, extension absent, ad loads.
    session = await launch(args.exe, profile, httpPort, hostRules);
    await sleep(1500);
    const installedDefault = await extensionInstalled(session.cdp);
    check('fresh profile has no bundled adblock extension', !installedDefault, `installed=${installedDefault}`);
    const adDefault = await runTestPage(session.cdp, testUrl);
    check('ad request is allowed with adblock off by default', adDefault === 'loaded', `probe=${adDefault}`);
    await stop(session);
    session = null;

    // 2. Enable via profile Preferences and restart: extension installs.
    const prefsDir = join(profile, 'Default');
    mkdirSync(prefsDir, { recursive: true });
    writeFileSync(join(prefsDir, 'Preferences'), JSON.stringify({
      cindra: { setup_complete: true, adblock_enabled: true },
    }));
    session = await launch(args.exe, profile, httpPort, hostRules);
    await waitFor(async () => await extensionInstalled(session.cdp), 20000, 400, 'adblock extension install');
    check('pref on installs bundled adblock extension', true, `id=${EXTENSION_ID}`);
    const adOn = await runTestPage(session.cdp, testUrl);
    check('ad request is blocked with adblock enabled', adOn === 'blocked', `probe=${adOn}`);

    const settings = await checkSettings(session.cdp);
    check('Settings privacy toggle exists and reads pref', settings.found && settings.toggleFound && settings.value === true,
      `value=${settings.value} toggle=${settings.toggleFound} label=${settings.toggleLabel}`);

    // 3. Toggle off through settingsPrivate: extension withdrawn, ad loads.
    const off = await setSettingsPref(session.cdp, false);
    check('settingsPrivate can disable adblock pref', off.ok, off.error || '');
    await waitFor(async () => !(await extensionInstalled(session.cdp)), 20000, 400, 'extension uninstall');
    const adAfterOff = await runTestPage(session.cdp, testUrl);
    check('ad request is allowed after disabling adblock', adAfterOff === 'loaded', `probe=${adAfterOff}`);

    // 4. Toggle back on: extension reinstalls and blocks again.
    const on = await setSettingsPref(session.cdp, true);
    check('settingsPrivate can enable adblock pref', on.ok, on.error || '');
    await waitFor(async () => await extensionInstalled(session.cdp), 20000, 400, 'extension reinstall');
    const adAfterOn = await runTestPage(session.cdp, testUrl);
    check('ad request is blocked after re-enabling adblock', adAfterOn === 'blocked', `probe=${adAfterOn}`);

    // 5. Restart: pref true persists and blocking survives.
    await sleep(600);
    await stop(session);
    session = await launch(args.exe, profile, httpPort, hostRules);
    await waitFor(async () => await extensionInstalled(session.cdp), 20000, 400, 'extension install after restart');
    const adRestart = await runTestPage(session.cdp, testUrl);
    check('adblock state persists across restart', adRestart === 'blocked', `probe=${adRestart}`);
  } finally {
    if (session) await stop(session);
    server.close();
    await sleep(200);
    try { rmSync(profile, { recursive: true, force: true }); } catch { /* ignore */ }
  }

  const passed = checks.filter((c) => c.ok).length;
  const failed = checks.length - passed;
  console.log(`== summary: ${passed} pass, ${failed} fail ==`);
  if (args.report) {
    const out = resolve(args.report);
    mkdirSync(dirname(out), { recursive: true });
    writeFileSync(out, JSON.stringify({
      timestampUtc: new Date().toISOString(),
      exe: args.exe,
      extensionId: EXTENSION_ID,
      checks,
      passed,
      failed,
    }, null, 2) + '\n');
    console.log('report saved:', out);
  }
  if (failed > 0) process.exit(1);
}

main().catch((err) => { console.error(err); process.exit(1); });
