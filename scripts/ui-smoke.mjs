#!/usr/bin/env node
// Lava UI smoke test: drives the built browser via CDP and verifies the new tab
// page (bundled fonts, Italian/English localisation, Lava palette), the
// first-run setup card defaults (default browser on, ad blocker off) and that
// completing the card persists the pref and hides the card on the next load.
//
// Usage:
//   node scripts/ui-smoke.mjs [--exe <chrome.exe>] [--lang it|en] [--report <json>]
import { spawn } from 'node:child_process';
import { createServer } from 'node:net';
import { mkdtempSync, mkdirSync, existsSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = dirname(dirname(fileURLToPath(import.meta.url)));
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function parseArgs(argv) {
  const args = { exe: null, lang: 'it', report: null };
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === '--exe') args.exe = argv[++i];
    else if (argv[i] === '--lang') args.lang = argv[++i];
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

async function waitFor(fn, timeoutMs = 20000, intervalMs = 200, label = 'condition') {
  const deadline = Date.now() + timeoutMs;
  let last = null;
  while (Date.now() < deadline) {
    try {
      const value = await fn();
      if (value) return value;
    } catch (err) {
      last = err;
    }
    await sleep(intervalMs);
  }
  throw new Error(`timeout waiting for ${label}${last ? ': ' + last.message : ''}`);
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

async function openNtp(cdp) {
  const { targetId } = await cdp.send('Target.createTarget', { url: 'chrome://newtab/' });
  const { sessionId } = await cdp.send('Target.attachToTarget', { targetId, flatten: true });
  await waitFor(async () =>
    evaluate(cdp, sessionId,
      "document.querySelector('.wordmark span')?.textContent === 'cindra'"),
  20000, 250, 'Lava NTP document');
  return sessionId;
}

async function openTarget(cdp, url) {
  const { targetId } = await cdp.send('Target.createTarget', { url });
  const { sessionId } = await cdp.send('Target.attachToTarget', { targetId, flatten: true });
  return sessionId;
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (!existsSync(args.exe)) {
    console.error(`chrome.exe not found: ${args.exe}`);
    process.exit(2);
  }
  const profile = mkdtempSync(join(tmpdir(), 'cindra-ui-smoke-'));
  const port = await freePort();
  const child = spawn(args.exe, [
    `--user-data-dir=${profile}`,
    '--no-first-run',
    '--no-default-browser-check',
    `--lang=${args.lang}`,
    `--remote-debugging-port=${port}`,
    'about:blank',
  ], { stdio: 'ignore', windowsHide: true });
  const results = [];
  const check = (name, ok, detail = '') => {
    results.push({ name, ok: Boolean(ok), detail: String(detail) });
    console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}${detail ? ' - ' + detail : ''}`);
  };
  let cdp = null;
  try {
    const version = await waitFor(async () => {
      if (child.exitCode !== null) throw new Error('browser exited early');
      try {
        const res = await fetch(`http://127.0.0.1:${port}/json/version`);
        return res.ok ? await res.json() : null;
      } catch { return null; }
    }, 30000, 250, 'DevTools endpoint');
    cdp = new Cdp(version.webSocketDebuggerUrl);
    await cdp.open();

    const page = await openNtp(cdp);
    const ev = (expr) => evaluate(cdp, page, expr);
    const expected = args.lang === 'it'
      ? { title: 'Nuova scheda', tagline: 'Calmo, veloce, tuo.', placeholder: 'Cerca con Google' }
      : { title: 'New tab', tagline: 'Calm, fast, yours.', placeholder: 'Search with Google' };

    const state = await waitFor(async () => {
      const raw = await ev(`JSON.stringify({
        title: document.title,
        tagline: document.querySelector('[data-i18n="tagline"]')?.textContent || '',
        placeholder: document.getElementById('q')?.getAttribute('placeholder') || '',
        bg: getComputedStyle(document.body).backgroundColor,
        tiles: document.querySelectorAll('.tile').length
      })`);
      const parsed = JSON.parse(raw);
      const jsReady = await ev("document.body.classList.contains('setup-open')");
      if (!jsReady) return null;
      parsed.fonts = await ev(
        "document.fonts.ready.then(() => document.fonts.check('12px \"Instrument Sans\"') && document.fonts.check('12px \"JetBrains Mono\"'))");
      return parsed.title === expected.title ? parsed : null;
    }, 15000, 250, 'NTP localisation and fonts');

    check('NTP title', state.title === expected.title, state.title);
    check('NTP tagline', state.tagline === expected.tagline, state.tagline);
    check('NTP search placeholder', state.placeholder === expected.placeholder, state.placeholder);
    check('NTP Lava ground colour', state.bg === 'rgb(22, 18, 15)', state.bg);
    check('NTP default quick tiles', state.tiles === 2, `${state.tiles} tiles`);
    const tileHrefs = await ev("JSON.stringify([...document.querySelectorAll('.tile')].map(t => t.getAttribute('href')))");
    check('NTP default quick links', tileHrefs.includes('https://www.webdevinnovations.ch/') &&
      tileHrefs.includes('https://cindra.webdevinnovations.ch/'), tileHrefs);
    check('bundled fonts loaded', state.fonts === true, `fonts=${state.fonts}`);

    const initialFocus = await ev("document.activeElement?.id || ''");
    check('NTP search does not steal initial focus', initialFocus !== 'q',
      `active=${initialFocus || 'body'}`);

    const wizard = JSON.parse(await ev(`(() => {
      const next = () => document.getElementById('wizard-next').click();
      const title = () => document.getElementById('wizard-title').textContent.trim();
      const progress = () => document.getElementById('wizard-progress').textContent.trim();
      const hidden = () => document.getElementById('wizard').hidden;
      const out = { initialHidden: hidden(), firstTitle: title(), firstProgress: progress(),
        defaultChecked: null, adblockDefault: null, steps: [title()], makeDefault: false };
      next(); // welcome -> default browser
      const defaultBox = document.getElementById('wizard-default');
      out.defaultChecked = defaultBox ? defaultBox.checked : null;
      out.steps.push(title());
      if (defaultBox && defaultBox.checked) defaultBox.click();
      next(); // default browser -> import
      out.importBrowser = Boolean(document.getElementById('wizard-import-browser'));
      out.importBackup = Boolean(document.getElementById('wizard-import-backup'));
      out.steps.push(title());
      next(); // import -> adblock
      const adblock = document.getElementById('wizard-adblock');
      out.adblockDefault = adblock ? adblock.checked : null;
      if (adblock && !adblock.checked) adblock.click();
      out.steps.push(title());
      for (let i = 0; i < 4; i++) {
        const btn = document.getElementById('wizard-next');
        const label = btn.textContent.trim().toLowerCase();
        if (label.includes('navigare') || label.includes('browsing')) {
          btn.click();
          break;
        }
        btn.click();
        out.steps.push(title());
      }
      out.hiddenAfter = hidden();
      out.makeDefault = false;
      return JSON.stringify(out);
    })()`));
    check('first-run onboarding wizard shown', wizard.initialHidden === false &&
      wizard.firstProgress.length > 0, JSON.stringify({hidden: wizard.initialHidden, progress: wizard.firstProgress}));
    check('default-browser checkbox on by default', wizard.defaultChecked === true, '');
    check('ad blocker off by default', wizard.adblockDefault === false, `checked=${wizard.adblockDefault}`);
    check('wizard offers browser and backup import',
      wizard.importBrowser && wizard.importBackup, '');
    const hiddenAfter = await waitFor(async () =>
      (await ev("document.getElementById('wizard').hidden")) === true, 5000, 150, 'wizard hidden');
    check('wizard hides after Start browsing', hiddenAfter === true, '');
    const focusAfterSetup = await ev("document.activeElement?.id || ''");
    check('setup completion hands focus to the search field',
      focusAfterSetup === 'q', `active=${focusAfterSetup || 'none'}`);

    const clearState = await ev(`(() => {
      const q = document.getElementById('q');
      q.value = 'ciao';
      q.dispatchEvent(new Event('input', { bubbles: true }));
      const clear = document.getElementById('q-clear');
      const visible = !clear.hidden;
      clear.click();
      return JSON.stringify({
        visible,
        hiddenAfter: clear.hidden,
        valueAfter: q.value,
        focused: document.activeElement?.id || '',
      });
    })()`);
    const parsedClear = JSON.parse(clearState);
    check('NTP clear button appears and clears the query',
      parsedClear.visible && parsedClear.hiddenAfter && parsedClear.valueAfter === '' &&
      parsedClear.focused === 'q', clearState);

    const page2 = await openNtp(cdp);
    const setup2 = await waitFor(async () => {
      const raw = await evaluate(cdp, page2, `JSON.stringify({
        hidden: document.getElementById('wizard').hidden,
        tiles: document.querySelectorAll('#tiles > .tile').length
      })`);
      const parsed = JSON.parse(raw);
      return parsed.tiles > 0 ? parsed : null;
    }, 10000, 200, 'second NTP quick links');
    check('setup completion persists to profile pref',
      setup2.hidden === true && setup2.tiles === 2,
      `hidden=${setup2.hidden} tiles=${setup2.tiles}`);

    const versionSession = await openTarget(cdp, 'chrome://version/');
    const versionText = await waitFor(async () => {
      const text = await evaluate(cdp, versionSession,
        "document.body ? document.body.innerText : ''");
      return text.includes('Cindra') ? text : null;
    }, 15000, 250, 'chrome://version page');
    check('chrome://version shows Cindra build', versionText.includes('Cindra'),
      versionText.split('\n').find((l) => l.includes('Cindra')) || '');
  } catch (err) {
    check('harness completed', false, err.message);
  } finally {
    if (cdp) {
      try { await cdp.send('Browser.close'); } catch { /* ignore */ }
      cdp.close();
    }
    await Promise.race([
      new Promise((r) => child.once('exit', r)),
      sleep(8000).then(() => { try { child.kill(); } catch { /* ignore */ } }),
    ]);
    try { rmSync(profile, { recursive: true, force: true }); } catch { /* ignore */ }
  }
  const passed = results.filter((r) => r.ok).length;
  const failed = results.length - passed;
  console.log(`== summary: ${passed} pass, ${failed} fail ==`);
  if (args.report) {
    mkdirSync(dirname(resolve(args.report)), { recursive: true });
    writeFileSync(args.report,
      JSON.stringify({ exe: args.exe, lang: args.lang, results, passed, failed }, null, 2));
  }
  process.exit(failed > 0 ? 1 : 0);
}

main();
