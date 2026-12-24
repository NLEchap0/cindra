// Copyright 2026 The Cindra Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

// Cindra Lava new tab page behaviour: search, local quick links, and the
// first-run onboarding wizard. No innerHTML (Trusted Types safe); strings
// follow the system language (Italian and English).

interface CindraStrings {
  title: string;
  tagline: string;
  searchLabel: string;
  searchPlaceholder: string;
  searchWith: string;
  searchClear: string;
  tilesLabel: string;
  footer: string;
  customizeLinks: string;
  linksTitle: string;
  linksSubtitle: string;
  linksAdd: string;
  linksSave: string;
  linksCancel: string;
  linksClose: string;
  linksRemove: string;
  linksMoveUp: string;
  linksMoveDown: string;
  linksTitlePlaceholder: string;
  linksUrlPlaceholder: string;
  linksEmpty: string;
  linksErrorTitle: string;
  linksErrorUrl: string;
  linksErrorMax: string;
  wizardBack: string;
  wizardNext: string;
  wizardFinish: string;
  wizardStep: string;
  wizardWelcomeTitle: string;
  wizardWelcomeLead: string;
  wizardWelcomePoint1: string;
  wizardWelcomePoint2: string;
  wizardWelcomePoint3: string;
  wizardDefaultTitle: string;
  wizardDefaultLead: string;
  wizardDefaultCheckbox: string;
  wizardDefaultHint: string;
  wizardDefaultAlreadyTitle: string;
  wizardDefaultAlreadyHint: string;
  wizardImportTitle: string;
  wizardImportLead: string;
  wizardImportBrowser: string;
  wizardImportBrowserDesc: string;
  wizardImportBackup: string;
  wizardImportBackupDesc: string;
  wizardImportNote: string;
  wizardBackupImported: string;
  wizardBackupFailed: string;
  wizardBackupCanceled: string;
  backupPasswordTitle: string;
  backupPasswordDescription: string;
  backupPasswordLabel: string;
  backupPasswordContinue: string;
  wizardAdblockTitle: string;
  wizardAdblockLead: string;
  wizardAdblockCheckbox: string;
  wizardAdblockHint: string;
  wizardSearchTitle: string;
  wizardSearchLead: string;
  wizardSearchDefault: string;
  wizardLinksTitle: string;
  wizardLinksLead: string;
  wizardLinksNote: string;
}

const STRINGS: Record<'it' | 'en', CindraStrings> = {
  it: {
    title: 'Nuova scheda',
    tagline: 'Calmo, veloce, tuo.',
    searchLabel: 'Cerca',
    searchPlaceholder: 'Cerca con Google',
    searchWith: 'Cerca con {name}',
    searchClear: 'Cancella ricerca',
    tilesLabel: 'Collegamenti rapidi',
    footer: 'Cindra',
    customizeLinks: 'Personalizza collegamenti',
    linksTitle: 'Collegamenti rapidi',
    linksSubtitle: 'Aggiungi, modifica, riordina o rimuovi i siti della nuova scheda.',
    linksAdd: 'Aggiungi sito',
    linksSave: 'Salva',
    linksCancel: 'Annulla',
    linksClose: 'Chiudi',
    linksRemove: 'Rimuovi collegamento',
    linksMoveUp: 'Sposta su',
    linksMoveDown: 'Sposta giù',
    linksTitlePlaceholder: 'Titolo',
    linksUrlPlaceholder: 'https://esempio.ch',
    linksEmpty: 'Nessun collegamento. Aggiungi il primo sito.',
    linksErrorTitle: 'Inserisci un titolo per ogni collegamento.',
    linksErrorUrl: 'Inserisci un indirizzo http o https valido.',
    linksErrorMax: 'Puoi aggiungere al massimo 24 collegamenti.',
    wizardBack: 'Indietro',
    wizardNext: 'Avanti',
    wizardFinish: 'Inizia a navigare',
    wizardStep: 'Passo {step} di {total}',
    wizardWelcomeTitle: 'Benvenuto in Cindra',
    wizardWelcomeLead: 'Calmo, veloce, tuo. In pochi passaggi scegli come vuoi iniziare.',
    wizardWelcomePoint1: 'Nessun account, nessuna telemetria, nessuna funzione AI.',
    wizardWelcomePoint2: 'Preferiti, cronologia e impostazioni restano su questo dispositivo.',
    wizardWelcomePoint3: 'Puoi importare da un altro browser o ripristinare un backup Cindra.',
    wizardDefaultTitle: 'Browser predefinito',
    wizardDefaultLead: 'Scegli se aprire i link delle altre app con Cindra.',
    wizardDefaultCheckbox: 'Imposta Cindra come browser predefinito',
    wizardDefaultHint: 'Potrai cambiarlo quando vuoi dalle impostazioni di Windows.',
    wizardDefaultAlreadyTitle: 'Cindra è già il browser predefinito',
    wizardDefaultAlreadyHint: 'Non devi fare altro: i link si apriranno in Cindra.',
    wizardImportTitle: 'Importa i tuoi dati',
    wizardImportLead: 'Porta con te i dati oppure inizia da zero. Potrai farlo anche dopo.',
    wizardImportBrowser: 'Importa da browser',
    wizardImportBrowserDesc: 'Preferiti, cronologia, password e motori di ricerca da Chrome o altri browser.',
    wizardImportBackup: 'Importa da backup',
    wizardImportBackupDesc: 'Ripristina un backup Cindra (.cindra.json) da un altro dispositivo.',
    wizardImportNote: 'Il backup Cindra è cifrato con password e include preferiti, cronologia, impostazioni, motori di ricerca e cookie/sessioni di accesso; le password non sono incluse.',
    wizardBackupImported: 'Backup importato: {bookmarks} preferiti, {history} voci di cronologia, {preferences} impostazioni, {engines} motori di ricerca, {cookies} cookie.',
    wizardBackupFailed: 'Backup non riuscito: {reason}',
    wizardBackupCanceled: 'Importazione del backup annullata.',
    backupPasswordTitle: 'Password del backup',
    backupPasswordDescription: 'Inserisci la password del backup. Per i backup precedenti non cifrati puoi lasciare vuoto.',
    backupPasswordLabel: 'Password',
    backupPasswordContinue: 'Continua',
    wizardAdblockTitle: 'Blocco annunci',
    wizardAdblockLead: 'Cindra può bloccare annunci e tracker con una lista integrata.',
    wizardAdblockCheckbox: 'Abilita il blocco di annunci e tracker',
    wizardAdblockHint: 'Disattivato di default. La lista è locale e si aggiorna solo con Cindra.',
    wizardSearchTitle: 'Motore di ricerca',
    wizardSearchLead: 'Scegli il motore usato dalla barra degli indirizzi e dalla nuova scheda.',
    wizardSearchDefault: 'Predefinito',
    wizardLinksTitle: 'Collegamenti rapidi',
    wizardLinksLead: 'La nuova scheda parte con i nostri siti, ma puoi personalizzarla come vuoi.',
    wizardLinksNote: 'Puoi aggiungere, modificare, riordinare o rimuovere i collegamenti in qualsiasi momento.',
  },
  en: {
    title: 'New tab',
    tagline: 'Calm, fast, yours.',
    searchLabel: 'Search',
    searchPlaceholder: 'Search with Google',
    searchWith: 'Search with {name}',
    searchClear: 'Clear search',
    tilesLabel: 'Quick links',
    footer: 'Cindra',
    customizeLinks: 'Customize quick links',
    linksTitle: 'Quick links',
    linksSubtitle: 'Add, edit, reorder or remove the sites on your new tab page.',
    linksAdd: 'Add site',
    linksSave: 'Save',
    linksCancel: 'Cancel',
    linksClose: 'Close',
    linksRemove: 'Remove link',
    linksMoveUp: 'Move up',
    linksMoveDown: 'Move down',
    linksTitlePlaceholder: 'Title',
    linksUrlPlaceholder: 'https://example.com',
    linksEmpty: 'No links yet. Add your first site.',
    linksErrorTitle: 'Enter a title for every link.',
    linksErrorUrl: 'Enter a valid http or https address.',
    linksErrorMax: 'You can add at most 24 links.',
    wizardBack: 'Back',
    wizardNext: 'Next',
    wizardFinish: 'Start browsing',
    wizardStep: 'Step {step} of {total}',
    wizardWelcomeTitle: 'Welcome to Cindra',
    wizardWelcomeLead: 'Calm, fast, yours. Choose how to get started in a few steps.',
    wizardWelcomePoint1: 'No accounts, no telemetry, no AI features.',
    wizardWelcomePoint2: 'Bookmarks, history and settings stay on this device.',
    wizardWelcomePoint3: 'Import from another browser or restore a Cindra backup.',
    wizardDefaultTitle: 'Default browser',
    wizardDefaultLead: 'Choose whether links from other apps should open in Cindra.',
    wizardDefaultCheckbox: 'Set Cindra as your default browser',
    wizardDefaultHint: 'You can change this any time in Windows settings.',
    wizardDefaultAlreadyTitle: 'Cindra is already your default browser',
    wizardDefaultAlreadyHint: 'Nothing else to do: links will open in Cindra.',
    wizardImportTitle: 'Bring your data',
    wizardImportLead: 'Move your data or start fresh. You can also do this later.',
    wizardImportBrowser: 'Import from browser',
    wizardImportBrowserDesc: 'Bookmarks, history, passwords and search engines from Chrome or other browsers.',
    wizardImportBackup: 'Import from backup',
    wizardImportBackupDesc: 'Restore a Cindra backup (.cindra.json) from another device.',
    wizardImportNote: 'Cindra backups are password-encrypted and include bookmarks, history, settings, search engines and cookies/sign-in sessions; passwords are not included.',
    wizardBackupImported: 'Backup imported: {bookmarks} bookmarks, {history} history entries, {preferences} settings, {engines} search engines, {cookies} cookies.',
    wizardBackupFailed: 'Backup failed: {reason}',
    wizardBackupCanceled: 'Backup import canceled.',
    backupPasswordTitle: 'Backup password',
    backupPasswordDescription: 'Enter the backup password. For older unencrypted backups you can leave it empty.',
    backupPasswordLabel: 'Password',
    backupPasswordContinue: 'Continue',
    wizardAdblockTitle: 'Ad blocking',
    wizardAdblockLead: 'Cindra can block ads and trackers with a built-in list.',
    wizardAdblockCheckbox: 'Enable ad and tracker blocking',
    wizardAdblockHint: 'Off by default. The list is local and only updates with Cindra.',
    wizardSearchTitle: 'Search engine',
    wizardSearchLead: 'Choose the engine used by the address bar and the new tab page.',
    wizardSearchDefault: 'Default',
    wizardLinksTitle: 'Quick links',
    wizardLinksLead: 'The new tab page starts with our sites, but you can make it your own.',
    wizardLinksNote: 'You can add, edit, reorder or remove links at any time.',
  },
};

const isItalian = (navigator.language || 'en').toLowerCase().startsWith('it');
const lang: 'it' | 'en' = isItalian ? 'it' : 'en';
const t = STRINGS[lang];

function format(template: string, vars: Record<string, string | number>): string {
  return template.replace(/\{(\w+)\}/g, (match, key: string) =>
    key in vars ? String(vars[key]) : match);
}

interface CindraLoadTimeData {
  getBoolean(name: string): boolean;
  getString(name: string): string;
}
interface CindraChromeSend {
  send(name: string, args?: unknown[]): void;
}
interface SearchEngineChoice {
  name: string;
  keyword: string;
  selected: boolean;
}
interface QuickLink {
  title: string;
  url: string;
}
interface BackupStatus {
  action?: string;
  ok?: boolean;
  path?: string;
  error?: string;
  bookmarks?: number;
  history?: number;
  preferences?: number;
  searchEngines?: number;
  cookies?: number;
}

interface Window {
  cindraBackupResult?: (status: BackupStatus) => void;
}

const loadTimeData =
  (globalThis as unknown as {loadTimeData?: CindraLoadTimeData}).loadTimeData;

function loadBool(name: string, fallback = false): boolean {
  try {
    return loadTimeData ? loadTimeData.getBoolean(name) : fallback;
  } catch {
    return fallback;
  }
}

function loadString(name: string, fallback = ''): string {
  try {
    return loadTimeData ? loadTimeData.getString(name) : fallback;
  } catch {
    return fallback;
  }
}

function sendChromeMessage(name: string, args: unknown[] = []): void {
  const chromeApi = (window as unknown as {chrome?: CindraChromeSend}).chrome;
  if (chromeApi && typeof chromeApi.send === 'function') {
    chromeApi.send(name, args);
  }
}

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
      node.setAttribute(attribute === 'data-i18n-placeholder' ?
          'placeholder' :
          attribute === 'data-i18n-aria' ? 'aria-label' : 'title', t[key]);
    } else {
      node.textContent = t[key];
    }
  }
}

applyText('[data-i18n]', null);
applyText('[data-i18n-placeholder]', 'data-i18n-placeholder');
applyText('[data-i18n-aria]', 'data-i18n-aria');

function el<K extends keyof HTMLElementTagNameMap>(
    tag: K, className?: string, text?: string): HTMLElementTagNameMap[K] {
  const node = document.createElement(tag);
  if (className) {
    node.className = className;
  }
  if (text !== undefined) {
    node.textContent = text;
  }
  return node;
}

function svgIcon(paths: string[], viewBox = '0 0 24 24'): SVGSVGElement {
  const ns = 'http://www.w3.org/2000/svg';
  const svg = document.createElementNS(ns, 'svg');
  svg.setAttribute('viewBox', viewBox);
  svg.setAttribute('fill', 'none');
  svg.setAttribute('stroke', 'currentColor');
  svg.setAttribute('stroke-width', '1.5');
  svg.setAttribute('stroke-linecap', 'round');
  svg.setAttribute('stroke-linejoin', 'round');
  svg.setAttribute('aria-hidden', 'true');
  svg.setAttribute('focusable', 'false');
  for (const d of paths) {
    const path = document.createElementNS(ns, 'path');
    path.setAttribute('d', d);
    svg.appendChild(path);
  }
  return svg;
}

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
  if (event.key === 'Escape' && !linksPanelHidden) {
    event.preventDefault();
    closeLinksEditor();
    return;
  }
  if (event.key === 'Escape' && backupPasswordPanel &&
      !backupPasswordPanel.hidden) {
    event.preventDefault();
    closeBackupPasswordDialog();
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

// ---------- Quick links ----------

const DEFAULT_LINKS: QuickLink[] = [
  {title: 'WebDev Innovations', url: 'https://www.webdevinnovations.ch/'},
  {title: 'Cindra', url: 'https://cindra.webdevinnovations.ch/'},
];

function isValidStoredLink(value: unknown): value is QuickLink {
  if (!value || typeof value !== 'object') {
    return false;
  }
  const link = value as QuickLink;
  return typeof link.title === 'string' && link.title.trim().length > 0 &&
      typeof link.url === 'string' && link.url.trim().length > 0;
}

function parseQuickLinks(raw: string): QuickLink[] {
  try {
    const parsed = JSON.parse(raw) as unknown;
    if (Array.isArray(parsed)) {
      const list = parsed.filter(isValidStoredLink).map((link) => ({
        title: link.title.trim().slice(0, 80),
        url: link.url.trim().slice(0, 2048),
      }));
      if (list.length <= 24) {
        return list;
      }
    }
  } catch {
    // Fall back to defaults.
  }
  return DEFAULT_LINKS.map((link) => ({...link}));
}

let quickLinks: QuickLink[] =
    parseQuickLinks(loadString('cindraQuickLinks', ''));

function normalizeUrl(value: string): string | null {
  let candidate = value.trim();
  if (!candidate) {
    return null;
  }
  if (!/^[a-zA-Z][a-zA-Z0-9+.-]*:/.test(candidate)) {
    candidate = 'https://' + candidate;
  }
  try {
    const parsed = new URL(candidate);
    if (parsed.protocol !== 'http:' && parsed.protocol !== 'https:') {
      return null;
    }
    return parsed.href;
  } catch {
    return null;
  }
}

function tileInitials(link: QuickLink): string {
  const words = link.title.trim().split(/\s+/).filter(Boolean);
  if (words.length >= 2) {
    return (words[0][0] + words[1][0]).toUpperCase();
  }
  const word = words[0] || link.url.replace(/^https?:\/\/(www\.)?/, '');
  return word.slice(0, 2).toUpperCase();
}

function createTile(link: QuickLink, small = false): HTMLAnchorElement {
  const tile = el('a', small ? 'tile tile-preview' : 'tile');
  tile.href = link.url;
  const mark = el('span', 'tile-mark', tileInitials(link));
  mark.setAttribute('aria-hidden', 'true');
  const label = el('span', 'tile-label', link.title);
  tile.append(mark, label);
  return tile;
}

const tilesNav = document.getElementById('tiles');

function renderTiles(): void {
  if (!tilesNav) {
    return;
  }
  tilesNav.replaceChildren();
  if (quickLinks.length === 0) {
    tilesNav.appendChild(el('p', 'tiles-empty', t.linksEmpty));
    return;
  }
  for (const link of quickLinks) {
    tilesNav.appendChild(createTile(link));
  }
}

function renderWizardLinksPreview(): void {
  const preview = document.getElementById('wizard-links-preview');
  if (!preview) {
    return;
  }
  preview.replaceChildren();
  if (quickLinks.length === 0) {
    preview.appendChild(el('p', 'tiles-empty', t.linksEmpty));
    return;
  }
  for (const link of quickLinks) {
    preview.appendChild(createTile(link, true));
  }
}

function saveQuickLinks(links: QuickLink[]): void {
  quickLinks = links.map((link) => ({title: link.title, url: link.url}));
  renderTiles();
  renderWizardLinksPreview();
  sendChromeMessage('cindraSetQuickLinks', [JSON.stringify(quickLinks)]);
}

// Backup password dialog.
const backupPasswordPanel = document.getElementById('backup-password-panel');
const backupPasswordTitle = document.getElementById('backup-password-title');
const backupPasswordDescription =
    document.getElementById('backup-password-description');
const backupPasswordLabel = document.getElementById('backup-password-label');
const backupPasswordInput = document.getElementById(
    'backup-password-input') as HTMLInputElement | null;
const backupPasswordCancel =
    document.getElementById('backup-password-cancel');
const backupPasswordContinue =
    document.getElementById('backup-password-continue');
let backupPasswordReturnFocus: HTMLElement | null = null;

function setupBackupPasswordText(): void {
  if (backupPasswordTitle) backupPasswordTitle.textContent = t.backupPasswordTitle;
  if (backupPasswordDescription) {
    backupPasswordDescription.textContent = t.backupPasswordDescription;
  }
  if (backupPasswordLabel) backupPasswordLabel.textContent = t.backupPasswordLabel;
  if (backupPasswordCancel) backupPasswordCancel.textContent = t.linksCancel;
  if (backupPasswordContinue) {
    backupPasswordContinue.textContent = t.backupPasswordContinue;
  }
}

function openBackupPasswordDialog(returnFocus: HTMLElement | null = null): void {
  if (!backupPasswordPanel) return;
  backupPasswordReturnFocus = returnFocus || document.activeElement as HTMLElement | null;
  setupBackupPasswordText();
  if (backupPasswordInput) backupPasswordInput.value = '';
  backupPasswordPanel.hidden = false;
  document.body.classList.add('links-open');
  if (backupPasswordInput) backupPasswordInput.focus();
}

function closeBackupPasswordDialog(): void {
  if (!backupPasswordPanel) return;
  backupPasswordPanel.hidden = true;
  document.body.classList.remove('links-open');
  if (backupPasswordInput) backupPasswordInput.value = '';
  if (backupPasswordReturnFocus && document.contains(backupPasswordReturnFocus)) {
    backupPasswordReturnFocus.focus();
  }
  backupPasswordReturnFocus = null;
}

if (backupPasswordCancel) {
  backupPasswordCancel.addEventListener('click', closeBackupPasswordDialog);
}
if (backupPasswordContinue) {
  backupPasswordContinue.addEventListener('click', () => {
    const password = backupPasswordInput ? backupPasswordInput.value : '';
    closeBackupPasswordDialog();
    sendChromeMessage('cindraImportBackup', [password]);
  });
}
if (backupPasswordPanel) {
  backupPasswordPanel.addEventListener('click', (event) => {
    if (event.target === backupPasswordPanel) closeBackupPasswordDialog();
  });
}

// Quick links editor dialog.
const linksPanel = document.getElementById('links-panel');
const linksList = document.getElementById('links-list');
const linksError = document.getElementById('links-error');
const linksTitle = document.getElementById('links-title');
const linksSubtitle = document.getElementById('links-subtitle');
const linksClose = document.getElementById('links-close');
const linksAdd = document.getElementById('links-add');
const linksCancel = document.getElementById('links-cancel');
const linksSave = document.getElementById('links-save');
let editingLinks: QuickLink[] = [];
let linksPanelHidden = true;
let linksReturnFocus: HTMLElement | null = null;

function setupLinksPanelText(): void {
  if (linksTitle) {
    linksTitle.textContent = t.linksTitle;
  }
  if (linksSubtitle) {
    linksSubtitle.textContent = t.linksSubtitle;
  }
  if (linksClose) {
    linksClose.setAttribute('aria-label', t.linksClose);
  }
  if (linksAdd) {
    linksAdd.textContent = t.linksAdd;
  }
  if (linksCancel) {
    linksCancel.textContent = t.linksCancel;
  }
  if (linksSave) {
    linksSave.textContent = t.linksSave;
  }
}

function showLinksError(message: string): void {
  if (!linksError) {
    return;
  }
  linksError.textContent = message;
  linksError.hidden = message.length === 0;
}

function renderLinksEditor(): void {
  if (!linksList) {
    return;
  }
  linksList.replaceChildren();
  if (editingLinks.length === 0) {
    linksList.appendChild(el('p', 'tiles-empty', t.linksEmpty));
  }
  editingLinks.forEach((link, index) => {
    const row = el('div', 'link-row');
    const titleInput = el('input', 'link-input link-title-input');
    titleInput.type = 'text';
    titleInput.value = link.title;
    titleInput.placeholder = t.linksTitlePlaceholder;
    titleInput.setAttribute('aria-label', t.linksTitlePlaceholder);
    titleInput.addEventListener('input', () => {
      editingLinks[index].title = titleInput.value;
    });

    const urlInput = el('input', 'link-input link-url-input');
    urlInput.type = 'text';
    urlInput.value = link.url;
    urlInput.placeholder = t.linksUrlPlaceholder;
    urlInput.setAttribute('aria-label', t.linksUrlPlaceholder);
    urlInput.spellcheck = false;
    urlInput.addEventListener('input', () => {
      editingLinks[index].url = urlInput.value;
    });

    const controls = el('div', 'link-row-controls');
    const up = el('button', 'icon-button link-move');
    up.type = 'button';
    up.setAttribute('aria-label', t.linksMoveUp);
    up.title = t.linksMoveUp;
    up.appendChild(svgIcon(['M12 19V5', 'M6 11l6-6 6 6']));
    up.disabled = index === 0;
    up.addEventListener('click', () => {
      if (index === 0) {
        return;
      }
      const [item] = editingLinks.splice(index, 1);
      editingLinks.splice(index - 1, 0, item);
      renderLinksEditor();
    });

    const down = el('button', 'icon-button link-move');
    down.type = 'button';
    down.setAttribute('aria-label', t.linksMoveDown);
    down.title = t.linksMoveDown;
    down.appendChild(svgIcon(['M12 5v14', 'M6 13l6 6 6-6']));
    down.disabled = index === editingLinks.length - 1;
    down.addEventListener('click', () => {
      if (index >= editingLinks.length - 1) {
        return;
      }
      const [item] = editingLinks.splice(index, 1);
      editingLinks.splice(index + 1, 0, item);
      renderLinksEditor();
    });

    const remove = el('button', 'icon-button link-remove');
    remove.type = 'button';
    remove.setAttribute('aria-label', t.linksRemove);
    remove.title = t.linksRemove;
    remove.appendChild(svgIcon(['M6 6l12 12M18 6L6 18']));
    remove.addEventListener('click', () => {
      editingLinks.splice(index, 1);
      renderLinksEditor();
    });

    controls.append(up, down, remove);
    row.append(titleInput, urlInput, controls);
    linksList.appendChild(row);
  });
}

function openLinksEditor(returnFocus: HTMLElement | null = null): void {
  if (!linksPanel) {
    return;
  }
  linksReturnFocus = returnFocus || (document.activeElement as HTMLElement | null);
  editingLinks = quickLinks.map((link) => ({...link}));
  linksPanelHidden = false;
  linksPanel.hidden = false;
  document.body.classList.add('links-open');
  showLinksError('');
  renderLinksEditor();
  const firstInput =
      linksList?.querySelector<HTMLInputElement>('.link-title-input') ||
      linksAdd;
  if (firstInput) {
    firstInput.focus();
  }
}

function closeLinksEditor(): void {
  if (!linksPanel) {
    return;
  }
  linksPanelHidden = true;
  linksPanel.hidden = true;
  document.body.classList.remove('links-open');
  showLinksError('');
  if (linksReturnFocus && document.contains(linksReturnFocus)) {
    linksReturnFocus.focus();
  }
  linksReturnFocus = null;
}

if (linksClose) {
  linksClose.addEventListener('click', closeLinksEditor);
}
if (linksCancel) {
  linksCancel.addEventListener('click', closeLinksEditor);
}
if (linksPanel) {
  linksPanel.addEventListener('click', (event) => {
    if (event.target === linksPanel) {
      closeLinksEditor();
    }
  });
}
if (linksAdd) {
  linksAdd.addEventListener('click', () => {
    if (editingLinks.length >= 24) {
      showLinksError(t.linksErrorMax);
      return;
    }
    editingLinks.push({title: '', url: ''});
    renderLinksEditor();
    const inputs =
        linksList?.querySelectorAll<HTMLInputElement>('.link-title-input');
    if (inputs && inputs.length > 0) {
      inputs[inputs.length - 1].focus();
    }
  });
}
if (linksSave) {
  linksSave.addEventListener('click', () => {
    if (editingLinks.length > 24) {
      showLinksError(t.linksErrorMax);
      return;
    }
    const normalized: QuickLink[] = [];
    for (const link of editingLinks) {
      const title = link.title.trim();
      const url = normalizeUrl(link.url);
      if (!title) {
        showLinksError(t.linksErrorTitle);
        const inputs =
            linksList?.querySelectorAll<HTMLInputElement>('.link-title-input');
        for (const inputEl of inputs || []) {
          if (!inputEl.value.trim()) {
            inputEl.focus();
            break;
          }
        }
        return;
      }
      if (!url) {
        showLinksError(t.linksErrorUrl);
        const inputs =
            linksList?.querySelectorAll<HTMLInputElement>('.link-url-input');
        for (const inputEl of inputs || []) {
          if (!normalizeUrl(inputEl.value)) {
            inputEl.focus();
            break;
          }
        }
        return;
      }
      normalized.push({title: title.slice(0, 80), url});
    }
    saveQuickLinks(normalized);
    closeLinksEditor();
  });
}

const customizeButton = document.getElementById('tiles-customize');
if (customizeButton) {
  customizeButton.addEventListener('click', () => {
    openLinksEditor(customizeButton);
  });
}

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

// ---------- Search engine ----------

const searchEngines: SearchEngineChoice[] = (() => {
  try {
    const parsed = JSON.parse(loadString('cindraSearchEngines', '[]')) as
        unknown;
    if (Array.isArray(parsed)) {
      return parsed.filter((item): item is SearchEngineChoice => {
        if (!item || typeof item !== 'object') {
          return false;
        }
        const engine = item as SearchEngineChoice;
        return typeof engine.name === 'string' &&
            typeof engine.keyword === 'string' && engine.keyword.length > 0;
      });
    }
  } catch {
    // No search engine choices.
  }
  return [];
})();

function searchActionFor(engine: SearchEngineChoice | null): string {
  const identity = engine ?
      `${engine.name} ${engine.keyword}`.toLowerCase() : 'google';
  if (identity.includes('duckduckgo')) {
    return 'https://duckduckgo.com/';
  }
  if (identity.includes('bing')) {
    return 'https://www.bing.com/search';
  }
  if (identity.includes('brave')) {
    return 'https://search.brave.com/search';
  }
  if (identity.includes('ecosia')) {
    return 'https://www.ecosia.org/search';
  }
  if (identity.includes('google')) {
    return 'https://www.google.com/search';
  }
  return 'https://www.google.com/search';
}

function applySearchEngine(engine: SearchEngineChoice | null): void {
  if (!searchForm || !input) {
    return;
  }
  const name = engine ? engine.name : 'Google';
  searchForm.action = searchActionFor(engine);
  input.setAttribute('placeholder', format(t.searchWith, {name}));
}

// ---------- Onboarding wizard ----------

interface WizardAnswers {
  makeDefault: boolean;
  adblock: boolean;
  searchEngine: string;
  backupImported: boolean;
}

interface WizardStep {
  id: 'welcome'|'default'|'import'|'adblock'|'search'|'links';
  title: string;
  lead: string;
}

const setupPending = loadBool('cindraSetupPending', false);
const isDefaultBrowser = loadBool('cindraIsDefaultBrowser', false);
const wizardSection = document.getElementById('wizard');
const wizardProgress = document.getElementById('wizard-progress');
const wizardTitle = document.getElementById('wizard-title');
const wizardLead = document.getElementById('wizard-lead');
const wizardBody = document.getElementById('wizard-body');
const wizardBack = document.getElementById('wizard-back') as
    HTMLButtonElement | null;
const wizardNext = document.getElementById('wizard-next') as
    HTMLButtonElement | null;
const wizardDots = document.getElementById('wizard-dots');

const initialEngine =
    searchEngines.find((engine) => engine.selected) || searchEngines[0] || null;
const answers: WizardAnswers = {
  makeDefault: !isDefaultBrowser,
  adblock: loadBool('cindraAdblockEnabled', false),
  searchEngine: initialEngine ? initialEngine.keyword : '',
  backupImported: false,
};
applySearchEngine(initialEngine);

const wizardSteps: WizardStep[] = [
  {id: 'welcome', title: t.wizardWelcomeTitle, lead: t.wizardWelcomeLead},
  {id: 'default', title: t.wizardDefaultTitle, lead: t.wizardDefaultLead},
  {id: 'import', title: t.wizardImportTitle, lead: t.wizardImportLead},
  {id: 'adblock', title: t.wizardAdblockTitle, lead: t.wizardAdblockLead},
];
if (searchEngines.length > 1) {
  wizardSteps.push(
      {id: 'search', title: t.wizardSearchTitle, lead: t.wizardSearchLead});
}
wizardSteps.push(
    {id: 'links', title: t.wizardLinksTitle, lead: t.wizardLinksLead});

let wizardStepIndex = 0;

function collectWizardAnswers(): void {
  if (!wizardBody) {
    return;
  }
  const defaultBox = document.getElementById('wizard-default') as
      HTMLInputElement | null;
  if (defaultBox && !defaultBox.disabled) {
    answers.makeDefault = defaultBox.checked;
  }
  const adblockBox = document.getElementById('wizard-adblock') as
      HTMLInputElement | null;
  if (adblockBox) {
    answers.adblock = adblockBox.checked;
  }
  const selectedRadio = wizardBody.querySelector<HTMLInputElement>(
      'input[name="wizard-search"]:checked');
  if (selectedRadio) {
    answers.searchEngine = selectedRadio.value;
  }
}

function checklistRow(
    id: string, title: string, hint: string, checked: boolean,
    disabled = false): HTMLLabelElement {
  const row = el('label', 'setup-row');
  row.htmlFor = id;
  const box = el('input', 'setup-check');
  box.id = id;
  box.type = 'checkbox';
  box.checked = checked;
  box.disabled = disabled;
  box.setAttribute('aria-labelledby', `${id}-title`);
  box.setAttribute('aria-describedby', `${id}-hint`);
  const text = el('span', 'setup-text');
  const titleEl = el('strong', undefined, title);
  titleEl.id = `${id}-title`;
  const hintEl = el('em', undefined, hint);
  hintEl.id = `${id}-hint`;
  text.append(titleEl, hintEl);
  row.append(box, text);
  return row;
}

function renderWizardWelcome(container: HTMLElement): void {
  const wrap = el('div', 'wizard-welcome');
  const mark = el('div', 'wizard-mark');
  mark.setAttribute('aria-hidden', 'true');
  wrap.appendChild(mark);
  const list = el('ul', 'wizard-points');
  for (const point of [
    t.wizardWelcomePoint1,
    t.wizardWelcomePoint2,
    t.wizardWelcomePoint3,
  ]) {
    const item = el('li');
    const tick = el('span', 'wizard-tick');
    tick.setAttribute('aria-hidden', 'true');
    tick.appendChild(svgIcon(['M5 12l5 5 9-10']));
    item.append(tick, el('span', undefined, point));
    list.appendChild(item);
  }
  wrap.appendChild(list);
  container.appendChild(wrap);
}

function renderWizardDefault(container: HTMLElement): void {
  if (isDefaultBrowser) {
    container.appendChild(checklistRow(
        'wizard-default', t.wizardDefaultAlreadyTitle,
        t.wizardDefaultAlreadyHint, true, true));
    return;
  }
  container.appendChild(checklistRow(
      'wizard-default', t.wizardDefaultCheckbox, t.wizardDefaultHint,
      answers.makeDefault));
}

function renderWizardImport(container: HTMLElement): void {
  const grid = el('div', 'import-grid');

  const browserCard = el('a', 'import-card');
  browserCard.id = 'wizard-import-browser';
  browserCard.href = 'chrome://settings/importData';
  browserCard.target = '_blank';
  browserCard.rel = 'noopener';
  const browserIcon = el('span', 'import-icon');
  browserIcon.setAttribute('aria-hidden', 'true');
  browserIcon.appendChild(svgIcon(['M12 4v11', 'M8 11l4 4 4-4', 'M5 19h14']));
  const browserText = el('span', 'import-text');
  browserText.append(
      el('strong', undefined, t.wizardImportBrowser),
      el('em', undefined, t.wizardImportBrowserDesc));
  browserCard.append(browserIcon, browserText);

  const backupCard = el('button', 'import-card');
  backupCard.id = 'wizard-import-backup';
  backupCard.type = 'button';
  const backupIcon = el('span', 'import-icon');
  backupIcon.setAttribute('aria-hidden', 'true');
  backupIcon.appendChild(
      svgIcon(['M12 20V9', 'M8 13l4-4 4 4', 'M5 5h14']));
  const backupText = el('span', 'import-text');
  backupText.append(
      el('strong', undefined, t.wizardImportBackup),
      el('em', undefined, t.wizardImportBackupDesc));
  backupCard.append(backupIcon, backupText);
  backupCard.addEventListener('click', () => {
    openBackupPasswordDialog(backupCard);
  });

  grid.append(browserCard, backupCard);
  container.appendChild(grid);

  const status = el('p', 'wizard-status');
  status.id = 'wizard-backup-status';
  status.setAttribute('role', 'status');
  status.setAttribute('aria-live', 'polite');
  status.hidden = true;
  container.appendChild(status);

  container.appendChild(el('p', 'wizard-note', t.wizardImportNote));
}

function renderWizardAdblock(container: HTMLElement): void {
  container.appendChild(checklistRow(
      'wizard-adblock', t.wizardAdblockCheckbox, t.wizardAdblockHint,
      answers.adblock));
}

function renderWizardSearch(container: HTMLElement): void {
  const group = el('div', 'search-options');
  group.setAttribute('role', 'radiogroup');
  group.setAttribute('aria-label', t.wizardSearchTitle);
  for (const engine of searchEngines) {
    const label = el('label', 'search-option');
    const radio = el('input');
    radio.type = 'radio';
    radio.name = 'wizard-search';
    radio.value = engine.keyword;
    radio.checked = engine.keyword === answers.searchEngine;
    const text = el('span', 'search-option-text');
    text.appendChild(el('strong', undefined, engine.name));
    if (engine.selected) {
      text.appendChild(el('em', undefined, t.wizardSearchDefault));
    }
    label.append(radio, text);
    group.appendChild(label);
  }
  container.appendChild(group);
}

function renderWizardLinks(container: HTMLElement): void {
  const preview = el('div', 'tiles wizard-links-preview');
  preview.id = 'wizard-links-preview';
  container.appendChild(preview);

  const customize = el('button', 'btn-secondary wizard-customize-button');
  customize.type = 'button';
  customize.textContent = t.customizeLinks;
  customize.addEventListener('click', () => openLinksEditor(customize));
  container.appendChild(customize);
  container.appendChild(el('p', 'wizard-note', t.wizardLinksNote));
  renderWizardLinksPreview();
}

function renderWizardDots(): void {
  if (!wizardDots) {
    return;
  }
  wizardDots.replaceChildren();
  wizardSteps.forEach((_step, index) => {
    const dot = el('span', 'wizard-dot');
    if (index < wizardStepIndex) {
      dot.classList.add('done');
    } else if (index === wizardStepIndex) {
      dot.classList.add('active');
    }
    wizardDots.appendChild(dot);
  });
}

function renderWizardStep(): void {
  if (!wizardSection || !wizardBody || !wizardTitle || !wizardLead ||
      !wizardProgress || !wizardNext || !wizardBack) {
    return;
  }
  const step = wizardSteps[wizardStepIndex];
  const total = wizardSteps.length;
  wizardProgress.textContent =
      format(t.wizardStep, {step: wizardStepIndex + 1, total});
  wizardTitle.textContent = step.title;
  wizardLead.textContent = step.lead;
  wizardBody.replaceChildren();
  switch (step.id) {
    case 'welcome':
      renderWizardWelcome(wizardBody);
      break;
    case 'default':
      renderWizardDefault(wizardBody);
      break;
    case 'import':
      renderWizardImport(wizardBody);
      break;
    case 'adblock':
      renderWizardAdblock(wizardBody);
      break;
    case 'search':
      renderWizardSearch(wizardBody);
      break;
    case 'links':
      renderWizardLinks(wizardBody);
      break;
  }
  wizardBack.hidden = wizardStepIndex === 0;
  wizardNext.textContent =
      wizardStepIndex === wizardSteps.length - 1 ? t.wizardFinish :
                                                   t.wizardNext;
  renderWizardDots();
  wizardTitle.setAttribute('tabindex', '-1');
  wizardTitle.focus({preventScroll: true});
}

function updateWizardBackupStatus(status: BackupStatus): void {
  const statusNode = document.getElementById('wizard-backup-status');
  if (!statusNode) {
    return;
  }
  statusNode.hidden = false;
  statusNode.classList.remove('is-error', 'is-ok');
  if (status.action === 'canceled') {
    statusNode.textContent = t.wizardBackupCanceled;
    return;
  }
  if (!status.ok) {
    statusNode.classList.add('is-error');
    statusNode.textContent = format(
        t.wizardBackupFailed, {reason: status.error || 'unknown'});
    return;
  }
  answers.backupImported = true;
  statusNode.classList.add('is-ok');
  statusNode.textContent = format(t.wizardBackupImported, {
    bookmarks: status.bookmarks ?? 0,
    history: status.history ?? 0,
    preferences: status.preferences ?? 0,
    engines: status.searchEngines ?? 0,
    cookies: status.cookies ?? 0,
  });
}

window.cindraBackupResult = (status: BackupStatus) => {
  updateWizardBackupStatus(status);
};

function finishWizard(): void {
  collectWizardAnswers();
  const payload = {
    makeDefault: answers.makeDefault,
    adblock: answers.adblock,
    searchEngine: answers.searchEngine,
    quickLinks: JSON.stringify(quickLinks),
  };
  sendChromeMessage('cindraCompleteSetup', [payload]);
  if (wizardSection) {
    wizardSection.hidden = true;
  }
  document.body.classList.remove('setup-open');
  const selectedEngine =
      searchEngines.find((engine) => engine.keyword === answers.searchEngine) ||
      initialEngine;
  applySearchEngine(selectedEngine);
  if (input) {
    input.focus();
  }
}

if (setupPending && wizardSection) {
  document.body.classList.add('setup-open');
  wizardSection.hidden = false;
  if (wizardBack) {
    wizardBack.textContent = t.wizardBack;
    wizardBack.addEventListener('click', () => {
      collectWizardAnswers();
      if (wizardStepIndex > 0) {
        wizardStepIndex--;
        renderWizardStep();
      }
    });
  }
  if (wizardNext) {
    wizardNext.addEventListener('click', () => {
      collectWizardAnswers();
      if (wizardStepIndex < wizardSteps.length - 1) {
        wizardStepIndex++;
        renderWizardStep();
      } else {
        finishWizard();
      }
    });
  }
  renderWizardStep();
}

setupLinksPanelText();
renderTiles();
