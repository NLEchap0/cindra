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
}

const STRINGS: Record<'it' | 'en', CindraStrings> = {
  it: {
    title: 'Nuova scheda',
    tagline: 'Calmo, veloce, tuo.',
    searchLabel: 'Cerca',
    searchPlaceholder: 'Cerca con Google',
    tilesLabel: 'Collegamenti rapidi',
    footer: 'Cindra',
  },
  en: {
    title: 'New tab',
    tagline: 'Calm, fast, yours.',
    searchLabel: 'Search',
    searchPlaceholder: 'Search with Google',
    tilesLabel: 'Quick links',
    footer: 'Cindra',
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
