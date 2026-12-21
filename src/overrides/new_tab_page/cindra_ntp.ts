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
  searchClear: string;
  tilesLabel: string;
  footer: string;
  setupMicro: string;
  setupTitle: string;
  setupLead: string;
  setupDefaultTitle: string;
  setupDefaultHint: string;
  setupAdblockTitle: string;
  setupAdblockHint: string;
  setupPrivacy: string;
  setupStart: string;
  setupImport: string;
}

const STRINGS: Record<'it' | 'en', CindraStrings> = {
  it: {
    title: 'Nuova scheda',
    tagline: 'Calmo, veloce, tuo.',
    searchLabel: 'Cerca',
    searchPlaceholder: 'Cerca con Google',
    searchClear: 'Cancella ricerca',
    tilesLabel: 'Collegamenti rapidi',
    footer: 'Cindra',
    setupMicro: 'Primo avvio',
    setupTitle: 'Benvenuto in Cindra',
    setupLead: 'Calmo, veloce, tuo. Scegli come iniziare.',
    setupDefaultTitle: 'Imposta Cindra come browser predefinito',
    setupDefaultHint: 'Potrai cambiarlo quando vuoi dalle impostazioni di Windows.',
    setupAdblockTitle: 'Abilita il blocco annunci',
    setupAdblockHint: 'Disattivato di default. Potrai gestirlo dalle impostazioni.',
    setupPrivacy: 'Nessun account. Le tue preferenze restano su questo dispositivo.',
    setupStart: 'Inizia',
    setupImport: 'Importa preferiti',
  },
  en: {
    title: 'New tab',
    tagline: 'Calm, fast, yours.',
    searchLabel: 'Search',
    searchPlaceholder: 'Search with Google',
    searchClear: 'Clear search',
    tilesLabel: 'Quick links',
    footer: 'Cindra',
    setupMicro: 'First run',
    setupTitle: 'Welcome to Cindra',
    setupLead: 'Calm, fast, yours. Choose how to start.',
    setupDefaultTitle: 'Set Cindra as your default browser',
    setupDefaultHint: 'You can change this any time in Windows settings.',
    setupAdblockTitle: 'Enable ad blocking',
    setupAdblockHint: 'Off by default. You can manage it in settings.',
    setupPrivacy: 'No account. Your choices stay on this device.',
    setupStart: 'Get started',
    setupImport: 'Import bookmarks',
  },
};

const isItalian = (navigator.language || 'en').toLowerCase().startsWith('it');
const lang: 'it' | 'en' = isItalian ? 'it' : 'en';
const t = STRINGS[lang];

document.documentElement.lang = lang;
document.title = t.title;

function applyText(selector: string, attribute: string | null): void {
  for (const node of document.querySelectorAll<HTMLElement>(selector)) {
    const key = node.getAttribute(attribute ?? 'data-i18n') as
        keyof CindraStrings | null;
    if (!key || !t[key]) {
      continue;
    }
    if (attribute) {
      node.setAttribute(attribute === 'data-i18n-placeholder'
          ? 'placeholder'
          : attribute === 'data-i18n-aria' ? 'aria-label' : 'title', t[key]);
    } else {
      node.textContent = t[key];
    }
  }
}

applyText('[data-i18n]', null);
applyText('[data-i18n-placeholder]', 'data-i18n-placeholder');
applyText('[data-i18n-aria]', 'data-i18n-aria');

// ---------- Search ----------

const searchForm = document.getElementById('search') as HTMLFormElement | null;
const input = document.getElementById('q') as HTMLInputElement | null;
const clearButton = document.getElementById('q-clear') as HTMLButtonElement | null;

function syncSearchState(): void {
  if (!input) {
    return;
  }
  const hasValue = input.value.length > 0;
  if (clearButton) {
    clearButton.hidden = !hasValue;
  }
  if (searchForm) {
    searchForm.classList.toggle('has-value', hasValue);
  }
}

function clearSearch(): void {
  if (!input) {
    return;
  }
  input.value = '';
  syncSearchState();
  input.focus();
}

if (input) {
  input.addEventListener('input', syncSearchState);
}

if (clearButton) {
  clearButton.addEventListener('click', clearSearch);
}

syncSearchState();

function isEditable(target: EventTarget | null): boolean {
  if (!(target instanceof HTMLElement)) {
    return false;
  }
  const tag = target.tagName;
  return tag === 'INPUT' || tag === 'TEXTAREA' || target.isContentEditable;
}

document.addEventListener('keydown', (event: KeyboardEvent) => {
  if (event.defaultPrevented || event.isComposing) {
    return;
  }
  if (event.key === '/' && !event.ctrlKey && !event.metaKey &&
      !event.altKey && !isEditable(event.target)) {
    event.preventDefault();
    if (input) {
      input.focus();
      input.select();
    }
    return;
  }
  if (event.key === 'Escape' && input && document.activeElement === input) {
    if (input.value.length > 0) {
      event.preventDefault();
      clearSearch();
    }
  }
});

// ---------- Footer clock ----------

const clock = document.getElementById('clock') as HTMLTimeElement | null;
let clockFormatter: Intl.DateTimeFormat | null = null;
try {
  clockFormatter = new Intl.DateTimeFormat(isItalian ? 'it-IT' : 'en-GB', {
    hour: '2-digit',
    minute: '2-digit',
  });
} catch {
  clockFormatter = null;
}

function updateClock(): void {
  if (!clock) {
    return;
  }
  const now = new Date();
  if (clockFormatter) {
    clock.textContent = clockFormatter.format(now);
  } else {
    clock.textContent =
        `${String(now.getHours()).padStart(2, '0')}:${String(now.getMinutes()).padStart(2, '0')}`;
  }
  clock.dateTime = now.toISOString();
}

updateClock();
window.setInterval(updateClock, 30000);
document.addEventListener('visibilitychange', () => {
  if (!document.hidden) {
    updateClock();
  }
});

// ---------- First-run setup ----------

interface CindraLoadTimeData {
  getBoolean(name: string): boolean;
}
interface CindraChromeSend {
  send(name: string, args: unknown[]): void;
}

const loadTimeData =
  (globalThis as unknown as { loadTimeData?: CindraLoadTimeData }).loadTimeData;
const setupPending =
  loadTimeData ? loadTimeData.getBoolean('cindraSetupPending') : false;
const setupSection = document.getElementById('setup');

if (setupPending && setupSection) {
  document.body.classList.add('setup-open');
  setupSection.hidden = false;
  const defaultBox =
    document.getElementById('setup-default') as HTMLInputElement | null;
  const adblockBox =
    document.getElementById('setup-adblock') as HTMLInputElement | null;
  const startButton = document.getElementById('setup-start');
  if (startButton) {
    startButton.addEventListener('click', () => {
      const makeDefault = defaultBox ? defaultBox.checked : false;
      const adblock = adblockBox ? adblockBox.checked : false;
      const chromeApi =
        (window as unknown as { chrome?: CindraChromeSend }).chrome;
      if (chromeApi) {
        chromeApi.send('cindraCompleteSetup', [makeDefault, adblock]);
      }
      setupSection.hidden = true;
      document.body.classList.remove('setup-open');
      // The focused button just disappeared; move focus to the next logical
      // action so keyboard and screen-reader users do not lose their place.
      if (input) {
        input.focus();
      }
    });
  }
}
