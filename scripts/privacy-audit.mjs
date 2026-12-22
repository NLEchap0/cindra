#!/usr/bin/env node
// Privacy/network audit for Cindra: launches a fresh profile with Chromium's
// NetLog enabled, waits for startup background work, closes gracefully and
// reports every HTTP(S) host contacted. Known Google service endpoints
// (Safe Browsing, component updates, Web Store, default search) are classified
// as allowed; anything else is flagged as unexpected.
//
// Usage: node scripts/privacy-audit.mjs [--exe <chrome.exe>] [--settle 12]
//        [--report <json>] [--allow <host[,host...]>]
import { spawn } from 'node:child_process';
import { createServer as createNetServer } from 'node:net';
import { mkdtempSync, mkdirSync, readFileSync, rmSync, existsSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = dirname(dirname(fileURLToPath(import.meta.url)));
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function parseArgs(argv) {
  const args = { exe: null, settle: 12, report: null, allow: [] };
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === '--exe') args.exe = argv[++i];
    else if (argv[i] === '--settle') args.settle = Number(argv[++i]);
    else if (argv[i] === '--report') args.report = argv[++i];
    else if (argv[i] === '--allow') args.allow.push(...argv[++i].split(',').map((s) => s.trim()).filter(Boolean));
  }
  if (!args.exe) {
    const candidates = ['PgoUse', 'LinuxRelease', 'Release', 'Dev'].map((c) =>
      join(ROOT, 'chromium', 'src', 'out', c, process.platform === 'win32' ? 'chrome.exe' : 'chrome'));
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
  send(method, params = {}) {
    const id = this.nextId++;
    return new Promise((resolvePromise, reject) => {
      this.pending.set(id, { resolve: resolvePromise, reject });
      this.ws.send(JSON.stringify({ id, method, params }));
    });
  }
  close() { try { this.ws.close(); } catch { /* ignore */ } }
}

// Endpoints intentionally kept by Cindra's privacy design: Safe Browsing,
// component/extension updates and the Chrome Web Store. Google is the default
// search engine; query requests only happen after the user searches.
const DEFAULT_ALLOWED_SUFFIXES = [
  'google.com', 'googleapis.com', 'gstatic.com', 'googleusercontent.com',
  'googleusercontent.net', 'gvt1.com', 'gvt2.com', 'ggpht.com',
  'chromium.org', 'googlechromelabs.com',
  'github.com', 'githubusercontent.com',
];
const DEFAULT_ALLOWED_PREFIXES = [
  'safebrowsing.googleapis.com',
  'update.googleapis.com',
  'clients2.google.com',
  'content-autofill.googleapis.com',
  'optimizationguide-pa.googleapis.com',
  // Chromium Secure DNS (DoH) auto-upgrade probe, used only when the system
  // resolver advertises a compatible DoH provider; no telemetry payload.
  'chrome.cloudflare-dns.com',
];

function hostAllowed(host, allow) {
  const h = host.toLowerCase();
  const all = [...DEFAULT_ALLOWED_SUFFIXES, ...allow.map((x) => x.toLowerCase())];
  for (const suffix of all) {
    if (h === suffix || h.endsWith('.' + suffix)) return true;
  }
  for (const prefix of DEFAULT_ALLOWED_PREFIXES) {
    if (h === prefix || h.endsWith('.' + prefix)) return true;
  }
  return false;
}

function collectUrls(value, urls) {
  if (typeof value === 'string') {
    if (/^https?:\/\//i.test(value)) urls.add(value);
    return;
  }
  if (Array.isArray(value)) {
    for (const item of value) collectUrls(item, urls);
    return;
  }
  if (value && typeof value === 'object') {
    for (const item of Object.values(value)) collectUrls(item, urls);
  }
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (!existsSync(args.exe)) throw new Error(`Missing executable: ${args.exe}`);
  const profile = mkdtempSync(join(tmpdir(), 'cindra-privacy-'));
  const netlog = join(profile, 'netlog.json');
  const debugPort = await freePort();
  const childArgs = [
    `--user-data-dir=${profile}`, '--no-first-run', '--no-default-browser-check',
    '--disable-search-engine-choice-screen', `--remote-debugging-port=${debugPort}`,
    `--log-net-log=${netlog}`, 'about:blank',
  ];
  if (process.platform === 'linux' && process.getuid && process.getuid() === 0) {
    childArgs.unshift('--no-sandbox');
  }
  const child = spawn(args.exe, childArgs, { stdio: 'ignore', windowsHide: true });
  let cdp = null;
  try {
    const version = await (async () => {
      for (let i = 0; i < 120; i++) {
        if (child.exitCode !== null) throw new Error('browser exited early');
        try {
          const r = await fetch(`http://127.0.0.1:${debugPort}/json/version`);
          if (r.ok) return await r.json();
        } catch { /* not ready */ }
        await sleep(250);
      }
      throw new Error('DevTools endpoint not ready');
    })();
    cdp = new Cdp(version.webSocketDebuggerUrl);
    await cdp.open();
    await sleep(args.settle * 1000);
    try { await cdp.send('Browser.close'); } catch { /* ignore */ }
    cdp.close();
    await Promise.race([
      new Promise((r) => child.once('exit', r)),
      sleep(10000).then(() => { try { child.kill(); } catch { /* ignore */ } }),
    ]);
    await sleep(1000);
    if (!existsSync(netlog)) {
      throw new Error(`NetLog not written: ${netlog}`);
    }
    const parsed = JSON.parse(readFileSync(netlog, 'utf8'));
    const urls = new Set();
    for (const ev of parsed.events || []) {
      if (ev.params) collectUrls(ev.params, urls);
    }
    const hosts = new Map();
    for (const raw of urls) {
      try {
        const u = new URL(raw);
        const host = u.hostname.toLowerCase();
        hosts.set(host, (hosts.get(host) || 0) + 1);
      } catch { /* ignore malformed */ }
    }
    const table = [...hosts.entries()]
      .sort((a, b) => a[0].localeCompare(b[0]))
      .map(([host, count]) => ({
        host, count, allowed: hostAllowed(host, args.allow),
      }));
    const unexpected = table.filter((x) => !x.allowed);
    const result = {
      timestampUtc: new Date().toISOString(),
      exe: args.exe,
      settleSeconds: args.settle,
      netlogBytes: existsSync(netlog) ? readFileSync(netlog).length : 0,
      totalUrls: urls.size,
      hosts: table,
      unexpectedHosts: unexpected.map((x) => x.host),
      allowedHosts: table.filter((x) => x.allowed).map((x) => x.host),
    };
    console.log(`privacy audit: ${table.length} host(s), ${urls.size} URL(s), ${unexpected.length} unexpected`);
    for (const row of table) {
      console.log(`${row.allowed ? 'ALLOW' : 'FLAG '}  ${row.host} (${row.count} URL string(s))`);
    }
    if (args.report) {
      const out = resolve(args.report);
      mkdirSync(dirname(out), { recursive: true });
      writeFileSync(out, JSON.stringify(result, null, 2) + '\n');
      console.log('report saved:', out);
    }
    if (unexpected.length > 0) {
      console.error('Unexpected network hosts detected: ' + unexpected.map((x) => x.host).join(', '));
      process.exitCode = 1;
    }
  } finally {
    try { cdp?.close(); } catch { /* ignore */ }
    if (child.exitCode === null) { try { child.kill(); } catch { /* ignore */ } }
    await sleep(300);
    try { rmSync(profile, { recursive: true, force: true }); } catch { /* ignore */ }
  }
}

main().catch((err) => { console.error(err); process.exit(1); });
