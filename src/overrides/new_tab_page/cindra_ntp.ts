// Copyright 2026 The Cindra Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

// Cindra Lava new tab page behaviour. No innerHTML (Trusted Types safe);
// strings follow the system language (Italian and English).

interface CindraStrings {
  title: string;
  tagline: string;
  searchLabel: string;
  searchPlaceholder: string;
  tilesLabel: string;
  footer: string;
  setupMicro: string;
  setupTitle: string;
  setupLead: string;
  setupDefaultTitle: string;
  setupDefaultHint: string;
  setupAdblockTitle: string;
  setupAdblockHint: string;
  setupStart: string;
  setupImport: string;
}

const STRINGS: Record<'it' | 'en', CindraStrings> = {
  it: {
    title: 'Nuova scheda',
    tagline: 'Calmo, veloce, tuo.',
    searchLabel: 'Cerca',
    searchPlaceholder: 'Cerca con Google',
    tilesLabel: 'Collegamenti rapidi',
    footer: 'Cindra',
    setupMicro: 'Primo avvio',
    setupTitle: 'Benvenuto in Cindra',
    setupLead: 'Un browser calmo e veloce. Scegli come iniziare.',
    setupDefaultTitle: 'Imposta Cindra come browser predefinito',
    setupDefaultHint: 'Puoi cambiarlo in qualsiasi momento dalle impostazioni di Windows.',
    setupAdblockTitle: 'Abilita il blocco annunci',
    setupAdblockHint: 'Disattivato di default. Potrai attivarlo o disattivarlo dalle impostazioni.',
    setupStart: 'Inizia',
    setupImport: 'Importa da Chrome',
  },
  en: {
    title: 'New tab',
    tagline: 'Calm, fast, yours.',
    searchLabel: 'Search',
    searchPlaceholder: 'Search with Google',
    tilesLabel: 'Quick links',
    footer: 'Cindra',
    setupMicro: 'First run',
    setupTitle: 'Welcome to Cindra',
    setupLead: 'A calm, fast browser. Choose how to start.',
    setupDefaultTitle: 'Set Cindra as your default browser',
    setupDefaultHint: 'You can change this any time in Windows settings.',
    setupAdblockTitle: 'Enable ad blocking',
    setupAdblockHint: 'Off by default. You can turn it on or off in settings.',
    setupStart: 'Get started',
    setupImport: 'Import from Chrome',
  },
};

const isItalian = (navigator.language || 'en').toLowerCase().startsWith('it');
const lang: 'it' | 'en' = isItalian ? 'it' : 'en';
const t = STRINGS[lang];

document.documentElement.lang = lang;
document.title = t.title;

for (const node of document.querySelectorAll<HTMLElement>('[data-i18n]')) {
  const key = node.getAttribute('data-i18n') as keyof CindraStrings | null;
  if (key && t[key]) {
    node.textContent = t[key];
  }
}

for (const node of document.querySelectorAll<HTMLElement>('[data-i18n-placeholder]')) {
  const key = node.getAttribute('data-i18n-placeholder') as keyof CindraStrings | null;
  if (key && t[key]) {
    node.setAttribute('placeholder', t[key]);
  }
}

for (const node of document.querySelectorAll<HTMLElement>('[data-i18n-aria]')) {
  const key = node.getAttribute('data-i18n-aria') as keyof CindraStrings | null;
  if (key && t[key]) {
    node.setAttribute('aria-label', t[key]);
  }
}

const input = document.getElementById('q') as HTMLInputElement | null;

function isEditable(target: EventTarget | null): boolean {
  if (!(target instanceof HTMLElement)) {
    return false;
  }
  const tag = target.tagName;
  return tag === 'INPUT' || tag === 'TEXTAREA' || target.isContentEditable;
}

document.addEventListener('keydown', (event: KeyboardEvent) => {
  if (event.key === '/' && !isEditable(event.target)) {
    event.preventDefault();
    if (input) {
      input.focus();
      input.select();
    }
  } else if (event.key === 'Escape' && document.activeElement === input && input) {
    input.value = '';
  }
});

const clock = document.getElementById('clock');
function updateClock(): void {
  if (!clock) {
    return;
  }
  try {
    const formatter = new Intl.DateTimeFormat(isItalian ? 'it-IT' : 'en-GB', {
      hour: '2-digit',
      minute: '2-digit',
    });
    clock.textContent = formatter.format(new Date());
  } catch {
    clock.textContent = '';
  }
}
updateClock();
setInterval(updateClock, 30000);

// First-run setup card: shown while the browser-side pref says setup is
// pending (new_tab_page_ui.cc injects `cindraSetupPending` into load time
// data). Completing it sends the two choices to the browser and hides the card.
interface CindraLoadTimeData {
  getBoolean(name: string): boolean;
}
interface CindraChromeSend {
  send(name: string, args: unknown[]): void;
}

const loadTimeData =
  (globalThis as unknown as { loadTimeData?: CindraLoadTimeData }).loadTimeData;
const setupPending = loadTimeData ? loadTimeData.getBoolean('cindraSetupPending') : false;
const setupSection = document.getElementById('setup');

if (setupPending && setupSection) {
  document.body.classList.add('setup-open');
  setupSection.hidden = false;
  const defaultBox = document.getElementById('setup-default') as HTMLInputElement | null;
  const adblockBox = document.getElementById('setup-adblock') as HTMLInputElement | null;
  const startButton = document.getElementById('setup-start');
  if (startButton) {
    startButton.addEventListener('click', () => {
      const makeDefault = defaultBox ? defaultBox.checked : false;
      const adblock = adblockBox ? adblockBox.checked : false;
      const chromeApi = (window as unknown as { chrome?: CindraChromeSend }).chrome;
      if (chromeApi) {
        chromeApi.send('cindraCompleteSetup', [makeDefault, adblock]);
      }
      setupSection.hidden = true;
      document.body.classList.remove('setup-open');
    });
  }
}
