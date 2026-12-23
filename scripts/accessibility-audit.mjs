#!/usr/bin/env node
// Automated accessibility and UX audit for the Cindra Lava new tab page.
// Drives the built browser through the Chrome DevTools Protocol and checks:
//   - accessible names, roles, heading order and labelled descriptions (AX tree)
//   - rendered text/placeholder/non-text contrast (WCAG 2.2 AA)
//   - target sizes (24px minimum, 44px comfortable targets)
//   - keyboard order, visible focus rings, focus not obscured, focus handoff
//   - search clear, "/" shortcut, Escape, first-run setup flow
//   - reflow at 320/390 px and 200% text size (no horizontal scroll)
//   - prefers-reduced-motion, prefers-contrast, forced-colors support
//
// Usage:
//   node scripts/accessibility-audit.mjs [--exe <chrome.exe>] [--report <json>]
//        [--screenshots <dir>]
import { spawn } from 'node:child_process';
import { createServer as createNetServer } from 'node:net';
import { mkdtempSync, mkdirSync, writeFileSync, existsSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = dirname(dirname(fileURLToPath(import.meta.url)));
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function parseArgs(argv) {
  const args = { exe: null, report: null, screenshots: null };
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === '--exe') args.exe = argv[++i];
    else if (argv[i] === '--report') args.report = argv[++i];
    else if (argv[i] === '--screenshots') args.screenshots = argv[++i];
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

async function waitFor(fn, timeoutMs = 20000, intervalMs = 150, label = 'condition') {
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

async function evaluate(cdp, sessionId, expression, awaitPromise = true) {
  const res = await cdp.send('Runtime.evaluate',
    { expression, awaitPromise, returnByValue: true }, sessionId);
  if (res.exceptionDetails) {
    throw new Error('JS exception: ' +
      (res.exceptionDetails.exception?.description || res.exceptionDetails.text));
  }
  return res.result.value;
}

const HELPERS = `(() => {
  function parseColor(value) {
    if (!value) return null;
    const m = String(value).match(/rgba?\\(([^)]+)\\)/);
    if (!m) return null;
    const parts = m[1].split(/[\\s,\\/]+/).filter(Boolean).map(Number);
    if (parts.length < 3) return null;
    return [parts[0], parts[1], parts[2], parts.length > 3 ? parts[3] : 1];
  }
  function composite(fg, bg) {
    const a = fg[3];
    return [
      fg[0] * a + bg[0] * (1 - a),
      fg[1] * a + bg[1] * (1 - a),
      fg[2] * a + bg[2] * (1 - a),
      1,
    ];
  }
  function luminance(rgb) {
    const lin = rgb.slice(0, 3).map((v) => {
      const c = v / 255;
      return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
    });
    return 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2];
  }
  function contrast(a, b) {
    const la = luminance(a);
    const lb = luminance(b);
    const hi = Math.max(la, lb);
    const lo = Math.min(la, lb);
    return (hi + 0.05) / (lo + 0.05);
  }
  function effectiveBg(el) {
    const layers = [];
    let node = el;
    while (node && node.nodeType === 1) {
      const c = parseColor(getComputedStyle(node).backgroundColor);
      if (c && c[3] > 0) {
        layers.push(c);
        if (c[3] >= 0.999) break;
      }
      node = node.parentElement;
    }
    let base;
    if (layers.length && layers[layers.length - 1][3] >= 0.999) {
      base = layers.pop();
    } else {
      const bodyBg = parseColor(getComputedStyle(document.body).backgroundColor);
      base = bodyBg && bodyBg[3] >= 0.999 ? bodyBg : [22, 18, 15, 1];
    }
    layers.reverse();
    let out = base;
    for (const layer of layers) out = composite(layer, out);
    return out;
  }
  function rgbText(rgb) {
    return 'rgb(' + rgb.slice(0, 3).map((v) => Math.round(v)).join(',') + ')';
  }
  window.__cindraAudit = { parseColor, composite, luminance, contrast, effectiveBg, rgbText };
})()`;

async function screenshot(cdp, sessionId, dir, name) {
  if (!dir) return;
  mkdirSync(dir, { recursive: true });
  const { data } = await cdp.send('Page.captureScreenshot', { format: 'png' }, sessionId);
  writeFileSync(join(dir, name), Buffer.from(data, 'base64'));
}

async function pressKey(cdp, sessionId, key, code, windowsVirtualKeyCode, modifiers = 0) {
  const common = { key, code, windowsVirtualKeyCode, nativeVirtualKeyCode: windowsVirtualKeyCode, modifiers };
  await cdp.send('Input.dispatchKeyEvent', { type: 'rawKeyDown', ...common }, sessionId);
  await cdp.send('Input.dispatchKeyEvent', { type: 'keyUp', ...common }, sessionId);
  await sleep(60);
}

async function setViewport(cdp, sessionId, width, height) {
  await cdp.send('Emulation.setDeviceMetricsOverride', {
    width, height, deviceScaleFactor: 1, mobile: width < 500,
  }, sessionId);
  await sleep(180);
}

async function clearViewport(cdp, sessionId) {
  await cdp.send('Emulation.clearDeviceMetricsOverride', {}, sessionId);
  await sleep(150);
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (!existsSync(args.exe)) throw new Error(`Missing executable: ${args.exe}`);
  const profile = mkdtempSync(join(tmpdir(), 'cindra-a11y-'));
  const port = await freePort();
  const child = spawn(args.exe, [
    `--user-data-dir=${profile}`,
    '--no-first-run',
    '--no-default-browser-check',
    '--lang=it',
    '--window-size=1280,800',
    `--remote-debugging-port=${port}`,
    'about:blank',
  ], { stdio: 'ignore', windowsHide: true });

  const results = [];
  const check = (id, name, ok, detail = '') => {
    results.push({ id, name, pass: Boolean(ok), detail: String(detail) });
    console.log(`${ok ? 'PASS' : 'FAIL'} ${id} ${name}${detail ? ' - ' + detail : ''}`);
  };

  let cdp = null;
  try {
    const version = await waitFor(async () => {
      if (child.exitCode !== null) throw new Error('browser exited early');
      try {
        const res = await fetch(`http://127.0.0.1:${port}/json/version`);
        return res.ok ? res.json() : null;
      } catch { return null; }
    }, 30000, 250, 'DevTools endpoint');
    cdp = new Cdp(version.webSocketDebuggerUrl);
    await cdp.open();

    const { targetId } = await cdp.send('Target.createTarget', { url: 'chrome://newtab/' });
    const { sessionId } = await cdp.send('Target.attachToTarget', { targetId, flatten: true });
    await cdp.send('Page.enable', {}, sessionId);
    await cdp.send('Runtime.enable', {}, sessionId);
    await cdp.send('Accessibility.enable', {}, sessionId);
    await waitFor(async () => await evaluate(cdp, sessionId,
      "document.body.classList.contains('setup-open') && document.querySelector('.wordmark span')?.textContent === 'cindra'"),
    20000, 200, 'Lava NTP document');
    await evaluate(cdp, sessionId, HELPERS);
    await setViewport(cdp, sessionId, 1280, 800);
    await sleep(250);
    await screenshot(cdp, sessionId, args.screenshots, 'ntp-first-run-1280.png');

    // ---------- Static semantics and structure ----------
    const structure = await evaluate(cdp, sessionId, `(() => {
      const ids = {};
      for (const el of document.querySelectorAll('[id]')) ids[el.id] = (ids[el.id] || 0) + 1;
      const duplicates = Object.entries(ids).filter(([, n]) => n > 1).map(([id]) => id);
      const headings = [...document.querySelectorAll('h1,h2,h3,h4,h5,h6')]
        .filter((h) => h.getClientRects().length > 0 && !h.closest('[hidden]'))
        .map((h) => ({ level: Number(h.tagName.slice(1)), text: h.textContent.trim() }));
      const svgs = [...document.querySelectorAll('svg')].map((svg) => ({
        hidden: svg.getAttribute('aria-hidden') === 'true',
        focusable: svg.getAttribute('focusable') === 'false',
        role: svg.getAttribute('role'),
        label: svg.getAttribute('aria-label'),
      }));
      return {
        lang: document.documentElement.lang,
        title: document.title,
        duplicates,
        headings,
        activeTag: document.activeElement?.tagName,
        activeId: document.activeElement?.id || '',
        autofocus: document.querySelectorAll('[autofocus]').length,
        metaViewport: document.querySelector('meta[name="viewport"]')?.content || '',
        metaColorScheme: document.querySelector('meta[name="color-scheme"]')?.content || '',
        svgCount: svgs.length,
        svgBad: svgs.filter((s) => !s.hidden && !s.label && s.role !== 'img').length,
        main: document.querySelectorAll('main').length,
        navLabel: document.querySelector('nav')?.getAttribute('aria-label') || '',
        footer: document.querySelectorAll('.shell > footer.status').length,
        searchForm: !!document.querySelector('form[role="search"]'),
      };
    })()`);

    check('lang-it', 'Document language is Italian', structure.lang === 'it', structure.lang);
    check('title-it', 'Page title is localised', structure.title === 'Nuova scheda', structure.title);
    check('unique-ids', 'All element ids are unique', structure.duplicates.length === 0,
      structure.duplicates.join(', '));
    check('landmarks', 'Main, navigation, search form and footer landmarks exist',
      structure.main === 1 && structure.navLabel === 'Collegamenti rapidi' &&
      structure.footer === 1 && structure.searchForm,
      `main=${structure.main} nav="${structure.navLabel}" footer=${structure.footer}`);
    check('heading-order', 'First-run wizard exposes a single visible h1',
      structure.headings.length === 1 && structure.headings[0].level === 1 &&
      structure.headings[0].text === 'Benvenuto in Cindra',
      JSON.stringify(structure.headings));
    check('decorative-svg', 'Every inline SVG is hidden from assistive tech',
      structure.svgCount > 0 && structure.svgBad === 0,
      `${structure.svgCount} svg, ${structure.svgBad} unlabelled`);
    check('no-autofocus', 'No element steals initial keyboard focus', structure.autofocus === 0,
      `active=${structure.activeTag}#${structure.activeId}`);
    check('viewport-meta', 'Viewport allows zoom and uses device width',
      /width=device-width/.test(structure.metaViewport) && !/user-scalable=no|maximum-scale=1/.test(structure.metaViewport),
      structure.metaViewport);
    check('color-scheme-meta', 'Declares a dark color scheme', structure.metaColorScheme === 'dark',
      structure.metaColorScheme);

    // ---------- Accessibility tree ----------
    const ax = await cdp.send('Accessibility.getFullAXTree', {}, sessionId);
    const axNodes = ax.nodes.filter((n) => !n.ignored);
    const roleOf = (n) => n.role?.value || '';
    const nameOf = (n) => n.name?.value || '';
    const propOf = (n, key) => n.properties?.find((p) => p.name === key)?.value?.value;
    const axInteractive = new Set(['button', 'link', 'checkbox', 'textbox', 'searchbox', 'combobox']);
    const unnamed = axNodes.filter((n) => axInteractive.has(roleOf(n)) && !nameOf(n).trim())
      .map((n) => roleOf(n));
    check('ax-names', 'Every interactive control has an accessible name', unnamed.length === 0,
      unnamed.join(', '));
    const axHeadings = axNodes.filter((n) => roleOf(n) === 'heading');
    check('ax-headings', 'AX tree exposes the wizard h1 while onboarding',
      axHeadings.length === 1 && propOf(axHeadings[0], 'level') === 1 &&
      /Benvenuto in Cindra/.test(nameOf(axHeadings[0])),
      axHeadings.map((h) => `${propOf(h, 'level')}:${nameOf(h)}`).join(', '));
    check('ax-landmarks', 'AX tree exposes the main landmark on the wizard',
      axNodes.some((n) => roleOf(n) === 'main'),
      axNodes.filter((n) => ['main', 'search', 'contentinfo', 'navigation'].includes(roleOf(n)))
        .map((n) => `${roleOf(n)}:${nameOf(n)}`).join(', '));

    // ---------- Contrast helpers (luminance uses WCAG 0.04045 threshold) ----------
    const contrastInfo = await evaluate(cdp, sessionId, `(() => {
      const A = window.__cindraAudit;
      const failures = [];
      const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
      let textCount = 0;
      let node;
      while ((node = walker.nextNode())) {
        const text = node.nodeValue.trim();
        if (!text) continue;
        const el = node.parentElement;
        if (!el || el.closest('script,style,.sr-only,svg')) continue;
        const cs = getComputedStyle(el);
        if (cs.visibility === 'hidden' || cs.display === 'none' || Number(cs.opacity) === 0) continue;
        const rect = el.getBoundingClientRect();
        if (rect.width === 0 || rect.height === 0) continue;
        if (!el.closest('[hidden]') && el.getClientRects().length === 0) continue;
        textCount++;
        const fg = A.parseColor(cs.color);
        const bg = A.effectiveBg(el);
        const ratio = A.contrast(fg, bg);
        const size = parseFloat(cs.fontSize);
        const bold = Number(cs.fontWeight) >= 700;
        const need = size >= 24 || (size >= 18.66 && bold) ? 3 : 4.5;
        if (ratio + 0.005 < need) {
          failures.push({ kind: 'text', text: text.slice(0, 32), color: cs.color, bg: A.rgbText(bg), ratio: +ratio.toFixed(2), need });
        }
      }
      for (const input of document.querySelectorAll('input[placeholder]')) {
        if (input.closest('[hidden]') || input.getClientRects().length === 0) continue;
        const ph = getComputedStyle(input, '::placeholder');
        const fg = A.parseColor(ph.color);
        const bg = A.effectiveBg(input);
        const ratio = A.contrast(fg, bg);
        if (ratio + 0.005 < 4.5) failures.push({ kind: 'placeholder', ratio: +ratio.toFixed(2), need: 4.5 });
      }
      return { failures, textCount };
    })()`);
    check('contrast-text', 'All visible text and placeholder text meets WCAG AA contrast',
      contrastInfo.failures.length === 0,
      `${contrastInfo.textCount} text nodes; ${contrastInfo.failures.length} failures` +
      (contrastInfo.failures.length ? ': ' + JSON.stringify(contrastInfo.failures.slice(0, 4)) : ''));

    // ---------- Wizard steps: default browser, import, ad-blocker ----------
    const nextStep = async () => {
      await evaluate(cdp, sessionId, "document.getElementById('wizard-next').click(); true");
      await sleep(150);
    };
    const axAtCurrentStep = async () => {
      const tree = await cdp.send('Accessibility.getFullAXTree', {}, sessionId);
      return tree.nodes.filter((n) => !n.ignored);
    };

    await nextStep();  // Welcome -> Default browser.
    const defaultAxNodes = await axAtCurrentStep();
    const defaultCb = defaultAxNodes.find((n) => roleOf(n) === 'checkbox');
    const defaultNonText = await evaluate(cdp, sessionId, `(() => {
      const A = window.__cindraAudit;
      const out = {};
      function ratioFor(el, againstBgOf) {
        const fg = A.parseColor(getComputedStyle(el).borderTopColor);
        const bg = A.effectiveBg(againstBgOf);
        return { ratio: +A.contrast(fg, bg).toFixed(2), fg: getComputedStyle(el).borderTopColor, bg: A.rgbText(bg) };
      }
      const search = document.getElementById('q');
      out.searchInside = ratioFor(search, search.parentElement);
      const searchBg = A.effectiveBg(search);
      const border = A.parseColor(getComputedStyle(search).borderTopColor);
      out.searchBorderVsField = +A.contrast(border, searchBg).toFixed(2);
      const checked = document.getElementById('wizard-default');
      out.checkboxBorder = ratioFor(checked, checked.closest('.setup-row'));
      const checkedBg = A.parseColor(getComputedStyle(checked).backgroundColor);
      const rowBg = A.effectiveBg(checked.closest('.setup-row'));
      out.checkedFill = +A.contrast(checkedBg, rowBg).toFixed(2);
      const markColor = A.parseColor(getComputedStyle(checked, '::before').borderRightColor);
      out.checkmark = +A.contrast(markColor, checkedBg).toFixed(2);
      const link = document.querySelector('.wizard-actions .btn-secondary');
      out.secondaryBorder = ratioFor(link, link.parentElement);
      const kbd = document.querySelector('.hint');
      const kbdColor = A.parseColor(getComputedStyle(kbd).color);
      out.hintText = +A.contrast(kbdColor, A.effectiveBg(kbd)).toFixed(2);
      // Do not trigger the OS default-browser prompt while finishing the audit.
      if (checked.checked) checked.click();
      return out;
    })()`);

    await nextStep();  // Default browser -> Import.
    const importStep = await evaluate(cdp, sessionId, `(() => {
      const browser = document.getElementById('wizard-import-browser');
      const backup = document.getElementById('wizard-import-backup');
      return {
        title: document.getElementById('wizard-title').textContent.trim(),
        browser: browser ? browser.textContent.replace(/\\s+/g, ' ').trim() : '',
        href: browser ? browser.getAttribute('href') : '',
        backup: backup ? backup.textContent.replace(/\\s+/g, ' ').trim() : '',
        backupTag: backup ? backup.tagName : '',
      };
    })()`);
    check('wizard-import-options', 'Import step offers browser import and Cindra backup import',
      importStep.browser.includes('Importa da browser') &&
      importStep.href === 'chrome://settings/importData' &&
      importStep.backup.includes('Importa da backup') && importStep.backupTag === 'BUTTON',
      JSON.stringify(importStep));

    await nextStep();  // Import -> Ad-blocker.
    const adblockAxNodes = await axAtCurrentStep();
    const adblockCb = adblockAxNodes.find(
      (n) => roleOf(n) === 'checkbox' && nameOf(n) === 'Abilita il blocco di annunci e tracker');
    const defaultName = defaultCb ? nameOf(defaultCb) : '';
    const defaultDesc = defaultCb ? String(defaultCb.description?.value || '') : '';
    const defaultIsRight =
      (defaultName === 'Imposta Cindra come browser predefinito' &&
       defaultDesc.includes('impostazioni di Windows')) ||
      (defaultName === 'Cindra è già il browser predefinito' &&
       defaultDesc.includes('Non devi fare altro'));
    check('ax-checkbox-names', 'Checkboxes expose concise title names (hint as description)',
      Boolean(defaultCb && adblockCb) && defaultIsRight &&
      String(adblockCb.description?.value || '').includes('Disattivato di default'),
      `default=${defaultName || 'missing'} [${defaultDesc}] adblock=${adblockCb ? nameOf(adblockCb) : 'missing'}`);
    check('ax-checkbox-state', 'Checkbox states are exposed (default on, adblock off)',
      defaultCb && adblockCb && propOf(defaultCb, 'checked') === 'true' &&
      propOf(adblockCb, 'checked') === 'false',
      `default=${defaultCb ? propOf(defaultCb, 'checked') : 'missing'} adblock=${adblockCb ? propOf(adblockCb, 'checked') : 'missing'}`);
    const adblockNonText = await evaluate(cdp, sessionId, `(() => {
      const A = window.__cindraAudit;
      const cb = document.getElementById('wizard-adblock');
      const fg = A.parseColor(getComputedStyle(cb).borderTopColor);
      const bg = A.effectiveBg(cb.closest('.setup-row'));
      return { checkboxBorder: +A.contrast(fg, bg).toFixed(2) };
    })()`);
    const nonText = {...defaultNonText, checkboxBorder: {ratio: adblockNonText.checkboxBorder}};
    const nonTextOk = nonText.searchInside.ratio >= 3 && nonText.searchBorderVsField >= 3 &&
      nonText.checkboxBorder.ratio >= 3 && nonText.checkedFill >= 3 &&
      nonText.checkmark >= 3 && nonText.secondaryBorder.ratio >= 3 && nonText.hintText >= 4.5;
    check('contrast-nontext', 'Control borders, checkbox states and focus/selection markers meet 3:1',
      nonTextOk, JSON.stringify(nonText));

    // ---------- Target sizes ----------
    const targets = await evaluate(cdp, sessionId, `(() => {
      const rows = [];
      const sel = 'a[href], button:not([hidden]), input:not([type="hidden"])';
      for (const el of document.querySelectorAll(sel)) {
        if (el.closest('[hidden]') || el.getClientRects().length === 0) continue;
        const r = el.getBoundingClientRect();
        const label = el.labels?.[0];
        const lr = label ? label.getBoundingClientRect() : null;
        rows.push({
          id: el.id || el.textContent.trim().slice(0, 18) || el.tagName,
          type: el.type || el.tagName,
          w: Math.round(r.width), h: Math.round(r.height),
          labelW: lr ? Math.round(lr.width) : null,
          labelH: lr ? Math.round(lr.height) : null,
        });
      }
      return rows;
    })()`);
    const smallTargets = targets.filter((t) => {
      if (t.type === 'checkbox') {
        // WCAG 2.5.8: the checkbox itself and its wrapping label target.
        return t.w < 24 || t.h < 24 || (t.labelW !== null && (t.labelW < 24 || t.labelH < 24));
      }
      return t.w < 24 || t.h < 24;
    });
    check('target-size-aa', 'All targets meet WCAG 2.2 24x24 minimum',
      smallTargets.length === 0, smallTargets.length ? JSON.stringify(smallTargets) : `${targets.length} targets`);
    const comfortable = targets.filter((t) => t.type !== 'checkbox' && (t.w < 44 || t.h < 44));
    check('target-size-comfort', 'Buttons, links and field meet the 44px target',
      comfortable.length === 0, comfortable.length ? JSON.stringify(comfortable) : `${targets.length} active targets`);

    // ---------- Keyboard focus order and visible focus rings ----------
    await evaluate(cdp, sessionId, "document.activeElement?.blur(); true");
    const focusSequence = [];
    const seen = new Set();
    let focusFailures = 0;
    for (let i = 0; i < 16; i++) {
      await pressKey(cdp, sessionId, 'Tab', 'Tab', 9);
      const info = await evaluate(cdp, sessionId, `(() => {
        const A = window.__cindraAudit;
        const el = document.activeElement;
        if (!el || el === document.body) return { body: true };
        const indicator = el.classList.contains('setup-check') ? el.closest('.setup-row') : el;
        const cs = getComputedStyle(indicator);
        const outlineWidth = parseFloat(cs.outlineWidth) || 0;
        const outlineStyle = cs.outlineStyle;
        const ringBg = A.effectiveBg(indicator.parentElement || indicator);
        const ringColor = A.parseColor(cs.outlineColor);
        const ratio = A.contrast(ringColor, ringBg);
        const r = el.getBoundingClientRect();
        const ir = indicator.getBoundingClientRect();
        const fullyVisible = r.top >= -1 && r.left >= -1 && r.bottom <= innerHeight + 1 && r.right <= innerWidth + 1;
        const cx = Math.min(Math.max(r.left + r.width / 2, 0), innerWidth - 1);
        const cy = Math.min(Math.max(r.top + r.height / 2, 0), innerHeight - 1);
        const top = document.elementFromPoint(cx, cy);
        const notObscured = !!top && (top === el || el.contains(top) || top === indicator || indicator.contains(top));
        const key = el.id || ((el.textContent || '').trim().slice(0, 24) + ':' + el.tagName);
        return {
          key, tag: el.tagName, id: el.id, name: (el.getAttribute('aria-label') || el.textContent || '').trim().slice(0, 32),
          targetW: Math.round(r.width), targetH: Math.round(r.height),
          outlineStyle, outlineWidth, ratio: +ratio.toFixed(2), ringBg: A.rgbText(ringBg),
          fullyVisible, notObscured,
        };
      })()`);
      if (info.body) break;
      if (seen.has(info.key)) break;
      seen.add(info.key);
      focusSequence.push(info);
      const ringOk = info.outlineStyle !== 'none' && info.outlineWidth >= 2 && info.ratio >= 3;
      if (!ringOk || !info.fullyVisible || !info.notObscured || info.targetW < 24 || info.targetH < 24) {
        focusFailures++;
        results.push({
          id: 'focus-detail', name: `focus ${info.key}`, pass: false,
          detail: JSON.stringify(info),
        });
        console.log('FAIL focus-detail', JSON.stringify(info));
      }
    }
    const visibleInteractiveCount = await evaluate(cdp, sessionId,
      "[...document.querySelectorAll('a[href], button:not([hidden]), input:not([type=\"hidden\"])')].filter((el) => !el.closest('[hidden]') && el.getClientRects().length > 0).length");
    check('keyboard-order', 'Tab reaches every control in order with no trap',
      focusSequence.length === visibleInteractiveCount &&
      focusSequence.some((f) => f.id === 'wizard-adblock') &&
      focusSequence.some((f) => f.id === 'wizard-next'),
      `${focusSequence.length}/${visibleInteractiveCount} focusables: ` +
      focusSequence.map((f) => f.id || f.key).join(' -> '));
    check('focus-visible', 'Every focused control shows a >=2px, 3:1 focus ring, unobscured',
      focusFailures === 0, `${focusSequence.length} focus stops, ${focusFailures} failures`);

    // ---------- Reflow and 200% text (first-run) ----------
    const overflowAt = async (width, height, label) => {
      await setViewport(cdp, sessionId, width, height);
      const info = await evaluate(cdp, sessionId, `(() => {
        const doc = document.documentElement;
        const off = [];
        for (const el of document.querySelectorAll('.hero, .wizard, .search, .tile, .status')) {
          if (el.closest('[hidden]') || el.getClientRects().length === 0) continue;
          const r = el.getBoundingClientRect();
          if (r.left < -1 || r.right > innerWidth + 1) off.push(el.className + ':' + Math.round(r.left) + '..' + Math.round(r.right));
        }
        return { cw: doc.clientWidth, sw: doc.scrollWidth, sh: doc.scrollHeight, ih: innerHeight, off };
      })()`);
      check(`reflow-${label}`, `No horizontal overflow at ${width}px viewport`,
        info.sw <= info.cw + 1 && info.off.length === 0, JSON.stringify(info));
      return info;
    };

    await overflowAt(390, 844, 'setup-390');
    await screenshot(cdp, sessionId, args.screenshots, 'ntp-first-run-390.png');
    await overflowAt(320, 720, 'setup-320');
    await screenshot(cdp, sessionId, args.screenshots, 'ntp-first-run-320.png');

    await setViewport(cdp, sessionId, 1280, 800);
    await evaluate(cdp, sessionId, "document.documentElement.style.fontSize = '200%'; true");
    await sleep(150);
    const zoomSetup = await evaluate(cdp, sessionId, `(() => {
      const doc = document.documentElement;
      return { cw: doc.clientWidth, sw: doc.scrollWidth };
    })()`);
    check('text-zoom-200-setup', 'Setup reflows without horizontal scroll at 200% text size',
      zoomSetup.sw <= zoomSetup.cw + 1, JSON.stringify(zoomSetup));
    await screenshot(cdp, sessionId, args.screenshots, 'ntp-first-run-200pct.png');
    await evaluate(cdp, sessionId, "document.documentElement.style.fontSize = ''; true");
    await setViewport(cdp, sessionId, 1280, 800);

    // ---------- Preferences: reduced motion, contrast, forced colors ----------
    const prefs = await evaluate(cdp, sessionId, `(() => {
      const rules = [];
      for (const sheet of document.styleSheets) {
        try {
          for (const rule of sheet.cssRules) {
            if (rule.type === CSSRule.MEDIA_RULE) rules.push(rule.conditionText);
          }
        } catch {}
      }
      return { rules };
    })()`);
    check('pref-css-rules', 'CSS includes reduced-motion, high-contrast and forced-colors media rules',
      prefs.rules.some((r) => /prefers-reduced-motion:\s*reduce/.test(r)) &&
      prefs.rules.some((r) => /prefers-contrast:\s*more/.test(r)) &&
      prefs.rules.some((r) => /forced-colors:\s*active/.test(r)),
      prefs.rules.join(' | '));

    await cdp.send('Emulation.setEmulatedMedia', {
      features: [{ name: 'prefers-reduced-motion', value: 'reduce' }],
    }, sessionId);
    const motion = await evaluate(cdp, sessionId, `(() => {
      const sels = ['.tile', '.btn-primary', '.setup-row', '.setup-check'];
      return sels.map((sel) => {
        const el = document.querySelector(sel);
        const cs = el ? getComputedStyle(el) : null;
        return { sel, duration: cs ? cs.transitionDuration : 'missing' };
      });
    })()`);
    check('prefers-reduced-motion', 'Reduced-motion removes transitions and animations',
      motion.every((m) => m.duration.split(',').every((d) => parseFloat(d) === 0)),
      JSON.stringify(motion));

    await cdp.send('Emulation.setEmulatedMedia', {
      features: [{ name: 'prefers-contrast', value: 'more' }],
    }, sessionId);
    const highContrast = await evaluate(cdp, sessionId, `(() => {
      const cs = getComputedStyle(document.documentElement);
      return {
        muted: cs.getPropertyValue('--c-muted').trim().toUpperCase(),
        control: cs.getPropertyValue('--c-line-control').trim().toUpperCase(),
        matches: matchMedia('(prefers-contrast: more)').matches,
      };
    })()`);
    check('prefers-contrast', 'More-contrast preference raises muted text and control borders',
      highContrast.muted === '#C2B4A5' && highContrast.control === '#B39C88',
      JSON.stringify(highContrast));
    await cdp.send('Emulation.setEmulatedMedia', {}, sessionId);
    await sleep(80);

    // ---------- Complete setup, focus handoff and completed state ----------
    const handoff = await evaluate(cdp, sessionId, `(() => {
      for (let i = 0; i < 8; i++) {
        const btn = document.getElementById('wizard-next');
        if (!btn) break;
        const label = (btn.textContent || '').trim();
        btn.click();
        if (label === 'Inizia a navigare' || document.getElementById('wizard').hidden) break;
      }
      const wizard = document.getElementById('wizard');
      return {
        hidden: wizard.hidden,
        bodyOpen: document.body.classList.contains('setup-open'),
        focused: document.activeElement?.id || document.activeElement?.tagName,
        tilesVisible: [...document.querySelectorAll('#tiles > .tile')].filter((t) => t.getBoundingClientRect().width > 0).length,
      };
    })()`);
    await sleep(200);
    check('setup-handoff', 'Completing setup hides the card and moves focus to search',
      handoff.hidden && !handoff.bodyOpen && handoff.focused === 'q' && handoff.tilesVisible === 2,
      JSON.stringify(handoff));

    // ---------- Keyboard shortcuts and search clear (completed NTP) ----------
    await evaluate(cdp, sessionId, "document.activeElement?.blur(); true");
    await cdp.send('Input.dispatchKeyEvent', {
      type: 'rawKeyDown', key: '/', code: 'Slash', windowsVirtualKeyCode: 191, nativeVirtualKeyCode: 191,
    }, sessionId);
    await cdp.send('Input.dispatchKeyEvent', {
      type: 'keyUp', key: '/', code: 'Slash', windowsVirtualKeyCode: 191, nativeVirtualKeyCode: 191,
    }, sessionId);
    await sleep(120);
    const slashFocus = await evaluate(cdp, sessionId, "document.activeElement?.id");
    check('shortcut-slash', 'Pressing "/" focuses the search field', slashFocus === 'q', slashFocus);

    await cdp.send('Input.insertText', { text: 'test ricerca' }, sessionId);
    await sleep(120);
    const clearVisible = await evaluate(cdp, sessionId, `(() => {
      const b = document.getElementById('q-clear');
      const r = b.getBoundingClientRect();
      return { hidden: b.hidden, w: Math.round(r.width), h: Math.round(r.height), value: document.getElementById('q').value };
    })()`);
    check('search-clear-visible', 'Typing reveals a 44px labelled clear button',
      !clearVisible.hidden && clearVisible.w === 44 && clearVisible.h === 44 && clearVisible.value === 'test ricerca',
      JSON.stringify(clearVisible));
    await pressKey(cdp, sessionId, 'Escape', 'Escape', 27);
    const afterEscape = await evaluate(cdp, sessionId,
      "({ value: document.getElementById('q').value, hidden: document.getElementById('q-clear').hidden, focused: document.activeElement?.id })");
    check('shortcut-escape', 'Escape clears the query, hides clear button and keeps focus',
      afterEscape.value === '' && afterEscape.hidden && afterEscape.focused === 'q',
      JSON.stringify(afterEscape));

    await cdp.send('Input.insertText', { text: 'da cancellare' }, sessionId);
    await sleep(80);
    await evaluate(cdp, sessionId, "document.getElementById('q-clear').click(); true");
    const afterClearClick = await evaluate(cdp, sessionId,
      "({ value: document.getElementById('q').value, hidden: document.getElementById('q-clear').hidden, focused: document.activeElement?.id })");
    check('search-clear-click', 'Clear button clears the field and returns focus to the input',
      afterClearClick.value === '' && afterClearClick.hidden && afterClearClick.focused === 'q',
      JSON.stringify(afterClearClick));
    const focusAfterSetup = await evaluate(cdp, sessionId, `(() => {
      const A = window.__cindraAudit;
      const el = document.activeElement;
      const cs = getComputedStyle(el);
      const ratio = A.contrast(A.parseColor(cs.outlineColor), A.effectiveBg(el.parentElement));
      return { outline: cs.outlineStyle, width: parseFloat(cs.outlineWidth), ratio: +ratio.toFixed(2) };
    })()`);
    check('setup-focus-ring', 'Search field shows a visible focus ring after setup handoff',
      focusAfterSetup.outline !== 'none' && focusAfterSetup.width >= 2 && focusAfterSetup.ratio >= 3,
      JSON.stringify(focusAfterSetup));

    const completedAx = await cdp.send('Accessibility.getFullAXTree', {}, sessionId);
    const completedNodes = completedAx.nodes.filter((n) => !n.ignored);
    const completedRoleOf = (n) => n.role?.value || '';
    const completedNameOf = (n) => n.name?.value || '';
    const completedHeadings = completedNodes.filter((n) => completedRoleOf(n) === 'heading');
    check('ax-headings-completed', 'Completed NTP exposes the Cindra h1 and hides wizard headings',
      completedHeadings.length === 1 && /Cindra/i.test(completedNameOf(completedHeadings[0])),
      completedHeadings.map((h) => completedNameOf(h)).join(', '));
    const completedSearchNode = completedNodes.find(
      (n) => ['searchbox', 'textbox'].includes(completedRoleOf(n)) && completedNameOf(n) === 'Cerca');
    check('ax-search-name', 'Search field is named "Cerca" from its label', Boolean(completedSearchNode),
      `searchboxes=${completedNodes.filter((n) => ['searchbox', 'textbox'].includes(completedRoleOf(n))).map(completedNameOf).join(' | ')}`);
    check('ax-landmarks-completed', 'AX tree exposes main, navigation, search and contentinfo landmarks',
      completedNodes.some((n) => completedRoleOf(n) === 'main') &&
      completedNodes.some((n) => completedRoleOf(n) === 'navigation') &&
      completedNodes.some((n) => completedRoleOf(n) === 'search') &&
      completedNodes.some((n) => completedRoleOf(n) === 'contentinfo'),
      completedNodes.filter((n) => ['main', 'search', 'contentinfo', 'navigation'].includes(completedRoleOf(n)))
        .map((n) => `${completedRoleOf(n)}:${completedNameOf(n)}`).join(', '));
    check('ax-setup-removed', 'Completed setup card is removed from the accessibility tree',
      !completedNodes.some((n) => roleOf(n) === 'checkbox') &&
      !completedNodes.some((n) => roleOf(n) === 'heading' && nameOf(n) === 'Benvenuto in Cindra'),
      `checkboxes=${completedNodes.filter((n) => roleOf(n) === 'checkbox').length}`);

    const completedContrast = await evaluate(cdp, sessionId, `(() => {
      const A = window.__cindraAudit;
      const failures = [];
      const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
      let node;
      while ((node = walker.nextNode())) {
        const text = node.nodeValue.trim();
        if (!text) continue;
        const el = node.parentElement;
        if (!el || el.closest('script,style,.sr-only,svg,[hidden]')) continue;
        if (!el.getClientRects().length) continue;
        const cs = getComputedStyle(el);
        const fg = A.parseColor(cs.color);
        const bg = A.effectiveBg(el);
        const ratio = A.contrast(fg, bg);
        const size = parseFloat(cs.fontSize);
        const bold = Number(cs.fontWeight) >= 700;
        const need = size >= 24 || (size >= 18.66 && bold) ? 3 : 4.5;
        if (ratio + 0.005 < need) failures.push({ text: text.slice(0, 24), ratio: +ratio.toFixed(2), need });
      }
      return failures;
    })()`);
    check('contrast-completed', 'Completed NTP (tiles and footer) meets WCAG AA contrast',
      completedContrast.length === 0,
      completedContrast.length ? JSON.stringify(completedContrast.slice(0, 3)) : 'all text passes');

    const completedTargets = await evaluate(cdp, sessionId, `(() => {
      const rows = [];
      for (const el of document.querySelectorAll('a[href], button:not([hidden]), input:not([type="hidden"])')) {
        if (el.closest('[hidden]') || el.getClientRects().length === 0) continue;
        const r = el.getBoundingClientRect();
        rows.push({ id: el.id || el.textContent.trim().slice(0, 16), w: Math.round(r.width), h: Math.round(r.height) });
      }
      return rows;
    })()`);
    const smallCompleted = completedTargets.filter((t) => t.w < 44 || t.h < 44);
    check('target-size-completed', 'All completed-page controls (search + two tiles) are >=44px',
      smallCompleted.length === 0 && completedTargets.length === 4,
      smallCompleted.length ? JSON.stringify(smallCompleted) : `${completedTargets.length} targets`);

    // Keyboard focus on tiles (hidden during the first-run focus loop).
    // Focus is still on the search field after the setup handoff; one Tab
    // moves to the first quick link.
    await pressKey(cdp, sessionId, 'Tab', 'Tab', 9);
    const tileFocus = await evaluate(cdp, sessionId, `(() => {
      const A = window.__cindraAudit;
      const el = document.activeElement;
      const cs = getComputedStyle(el);
      const ratio = A.contrast(A.parseColor(cs.outlineColor), A.effectiveBg(el.parentElement));
      return {
        isTile: el.classList.contains('tile'), name: el.textContent.trim(),
        style: cs.outlineStyle, width: parseFloat(cs.outlineWidth), ratio: +ratio.toFixed(2),
      };
    })()`);
    check('tile-focus-ring', 'Quick-link tiles show the same visible ember focus ring',
      tileFocus.isTile && tileFocus.style !== 'none' && tileFocus.width >= 2 && tileFocus.ratio >= 3,
      JSON.stringify(tileFocus));

    await evaluate(cdp, sessionId, "document.activeElement?.blur(); true");
    await sleep(100);
    await screenshot(cdp, sessionId, args.screenshots, 'ntp-home-1280.png');
    await overflowAt(390, 844, 'home-390');
    await screenshot(cdp, sessionId, args.screenshots, 'ntp-home-390.png');
    await overflowAt(320, 720, 'home-320');
    await screenshot(cdp, sessionId, args.screenshots, 'ntp-home-320.png');

    await setViewport(cdp, sessionId, 1280, 800);
    await evaluate(cdp, sessionId, "document.documentElement.style.fontSize = '200%'; true");
    await sleep(150);
    const zoomHome = await evaluate(cdp, sessionId, `(() => {
      const doc = document.documentElement;
      return { cw: doc.clientWidth, sw: doc.scrollWidth };
    })()`);
    check('text-zoom-200-home', 'Completed NTP reflows without horizontal scroll at 200% text size',
      zoomHome.sw <= zoomHome.cw + 1, JSON.stringify(zoomHome));
    await screenshot(cdp, sessionId, args.screenshots, 'ntp-home-200pct.png');
    await evaluate(cdp, sessionId, "document.documentElement.style.fontSize = ''; true");
  } catch (err) {
    check('harness', 'Accessibility audit completed without errors', false, err.message);
  } finally {
    if (cdp) {
      try { await cdp.send('Browser.close'); } catch { /* ignore */ }
      cdp.close();
    }
    await sleep(800);
    try { child.kill(); } catch { /* ignore */ }
    await sleep(300);
    try { rmSync(profile, { recursive: true, force: true }); } catch { /* ignore */ }
  }

  const failed = results.filter((r) => !r.pass).length;
  console.log(`== summary: ${results.length - failed} pass, ${failed} fail ==`);
  if (args.report) {
    mkdirSync(dirname(args.report), { recursive: true });
    writeFileSync(args.report, JSON.stringify({
      exe: args.exe, passed: results.length - failed, failed, results,
    }, null, 2) + '\n');
  }
  process.exit(failed ? 1 : 0);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
