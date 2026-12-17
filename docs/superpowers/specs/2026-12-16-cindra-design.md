# Cindra — Design

Data: 2026-12-16
Stato: bozza per approvazione

## Intent e perché

Cindra è un browser per Windows, basato su Chromium, pensato per essere il browser
"perfetto" ad alte prestazioni: compatibilità completa con Chrome (estensioni dal
Chrome Web Store, DevTools, ispeziona elemento) ma con consumo di risorse minimo,
avvio rapido e fluidità elevata.

Cindra è pensato per essere distribuito anche ad altri utenti (non solo uso personale):
installer, firma del codice e updater sicuro fanno parte dello scope della release.

I fastidi attuali dell'utente con Chrome, che Cindra deve eliminare:
- consumo RAM eccessivo con molte schede
- avvio lento
- scatti / poca fluidità su pagine pesanti

## Obiettivi

1. Compatibilità Chrome completa: estensioni (incluso Web Store), DevTools, ispeziona, import profili/segnalibri.
2. Consumo di risorse "minimo assoluto" rispetto a Chrome sullo stesso hardware.
3. Avvio a freddo più rapido di Chrome.
4. Fluidità percepita superiore (scroll, animazioni, molte schede aperte).

## Non-obiettivi (per ora)

- macOS e Linux (solo Windows in questa fase; architettura dell'UI comunque non legata a Windows).
- Motore proprio (Blink resta il motore).
- Account, sync, servizi Google, funzioni AI.
- Versione mobile.
- Hosting proprio di estensioni: si usa il Chrome Web Store.

## Anti-obiettivi (cosa renderebbe il progetto un fallimento)

- Un'estensione popolare non funziona più.
- Sicurezza indebolita (sandbox, site isolation, aggiornamenti di sicurezza lenti).
- Fork non manutenibile: diff troppo grande da ribasare ad ogni release.

## Vincoli

- Solo Windows (x64) in questa fase.
- Compatibilità estensioni = si resta dentro Chromium (Blink + V8 + sistema estensioni Chrome).
- Macchina di sviluppo: AMD Ryzen 5 7430U (6 core / 12 thread), 31 GB RAM, Windows 11 Home. Dischi: C: 491 GB liberi, D: 14 GB liberi su 30, E: 727 GB liberi → checkout e build su E:, dove vive il repo.
- Toolchain presente: Visual Studio 18, Python 3.11, Git, Rust.
- Nota tempi: la CPU è una classe laptop, quindi le build complete di Chromium richiedono molte ore; si mitigano con build incrementali, Ninja e sccache/ccache se possibile.

## Approcci considerati

| # | Approccio | Pro | Contro | Esito |
|---|-----------|-----|--------|-------|
| A | Fork Chromium completo con UI propria e ottimizzazioni | Compatibilità 100%, controllo massimo su consumi e avvio | Build pesante, rebase e manutenzione continua | **Scelto** |
| B | Shell su CEF (Chromium Embedded Framework) | Molto più rapido da avere in mano | Estensioni parziali, meno controllo sui consumi profondi | Scartato (compatibilità incompleta) |
| C | Shell su WebView2 (runtime Edge) | Installazione e avvio leggerissimi | Zero estensioni Chrome | Scartato (viola il requisito rigido) |

## Decisioni di design

Le seguenti sono scelte del builder (me), proposte e correggibili.

### Base e strategia di rebase
- Base: Chromium stable channel, ultima stable al momento dell'avvio.
- Si compila il target `chrome` (il layer browser, non `content_shell`), necessario per estensioni e DevTools.
- Il diff rispetto ad upstream resta piccolo: si preferiscono **runtime flags e feature params** alle modifiche al sorgente. Ogni modifica al sorgente vive in una serie di patch versionata, su un branch per ogni tag upstream.
- Rebase ad ogni stable (~ogni 4 settimane).

### UI
- Toolkit nativo di Chromium (Views, C++).
- **Identità visiva scelta dall'utente: "Lava"** - decisa dopo un'esplorazione di 20 direzioni (materiale in `docs/ui-exploration/`, con galleria e torneo interattivi e il verbale di revisione). Mood: scuro caldo, ember, premium e calmo. Palette: sfondo `#16120F`, pannelli `#201A16`, testo `#F2E9E1`, muted `#9A8B7E`, accento ember `#FF7A45`, linee `#33291F`. Tipografia: Instrument Sans per la UI, JetBrains Mono per URL e micro-label. Forme: raggi 10px, glow caldo solo sotto la scheda attiva, accento usato con parsimonia.
- UI comunque snella: tab strip, omnibox, toolbar, menu contestuali; i dialoghi di sistema restano quelli di Chromium.
- Branding: nome prodotto "Cindra", exe `cindra.exe`, directory dati utente propria, icone proprie.
- Lingua della UI: italiano e inglese, segue la lingua di sistema (deciso dall'utente).

### Cosa togliere (per RAM e avvio)
- Servizi Google: sync, sign-in, GCM, updater Google (sostituito da un updater minimale proprio), metrics/UKM, field trials server-driven (config locale congelata).
- **Eccezione decisa dall'utente**: si mantengono gli endpoint Google strettamente necessari al Web Store delle estensioni e agli aggiornamenti dei componenti di sicurezza. Tutto il resto dei servizi Google si toglie.
- Crashpad pesante (resta una gestione crash minima), background mode, prerender/prefetch di default (configurabili).
- Funzioni non richieste: Translate, optimization guide, AI/ML servizi vari.
- Da mantenere: estensioni + Web Store, DevTools, sandbox, site isolation, Safe Browsing (aggiornabile in modo asincrono).

### Ottimizzazioni per prestazioni e fluidità
- Build `is_official_build=true` con ThinLTO + PGO addestrato sul nostro uso.
- GPU acceleration mantenuta e curata (la fluidità dipende da quella).
- Modello a processi: si studia il tuning (processi renderer condivisi per sito quando possibile, meno utility processes, GPU process unico).
- Gestione schede: tab discarding aggressivo configurabile, freezing delle schede in background, back-forward cache tarata sul compromesso RAM/fluidità.
- Avvio: inizializzazione UI minima, servizi non critici ritardati o lazy, nessun check di aggiornamento bloccante all'avvio.

### Misurazione (come sappiamo se abbiamo vinto)
Baseline Chrome sulla stessa macchina, stessi siti, stesso profilo di test:
- RAM totale con 10 / 20 / 50 schede aperte.
- Avvio a freddo e a caldo (tempo fino alla prima pagina utilizzabile).
- Fluidità: frame drop nello scroll di pagine pesanti, tempo di reazione con 30+ schede.
- Compatibilità: suite di estensioni popolari + DevTools + ispeziona.
Target iniziali (aggiustabili): −30% RAM a 20 schede, avvio a freddo più veloce di Chrome, nessuna regressione di fluidità. I target si consolidano dopo la prima baseline.

**Priorità in caso di conflitto (deciso dall'utente): fluidità prima.** Scroll e reattività non si sacrificano mai per la RAM; il risparmio di memoria è best-effort entro quel vincolo, e la compatibilità estensioni si difende salvo rotture dovute a scelte di fluidità.

### Prima release utilizzabile
Deciso dall'utente, tutto dentro la prima release:
- segnalibri, cronologia, download
- import da Chrome (segnalibri, cronologia, password, impostazioni)
- modalità incognito
- gestore password e autofill
- visualizzatore PDF e stampa
- estensioni dal Web Store, DevTools, ispeziona
- DRM (Widevine) come componente scaricabile: i siti di streaming devono funzionare
- ad blocker incluso nel browser ma **disattivato di default**: il setup iniziale chiede se attivarlo (deciso dall'utente)

### Default del browser
- Motore di ricerca predefinito: Google (deciso dall'utente). È un endpoint Google aggiuntivo rispetto a quelli già mantenuti per Web Store e sicurezza.
- Ad blocker installato ma off di default, attivabile nel setup iniziale.

### Milestone
1. **M0** Ambiente: depot_tools, checkout Chromium su E:, prima build di prova.
2. **M1** Chromium vanilla compilato con branding Cindra, funzionante.
3. **M2** Strip di servizi e funzioni + tuning flags/processi.
4. **M3** Benchmark vs Chrome e prima misurazione seria.
5. **M4** LTO/PGO e ottimizzazioni guidate dai numeri.
6. **M5** Installer, firma del codice, updater sicuro, prima release distribuibile ad altri utenti (attenzione a SmartScreen e licenze di distribuzione).

## Rischi

- **Manutenzione del fork**: è il costo principale. Mitigazione: diff minimo, patch piccole, rebase regolare.
- **Estensioni che dipendono da API Google** (es. `chrome.identity`): alcune non funzioneranno senza endpoints Google. Da valutare caso per caso.
- **DRM (Widevine)**: deciso di supportarlo come componente scaricabile a parte. Richiede cura nella catena di aggiornamento dei componenti.
- **Tempi di build**: ore per build completa; mitigato da build incrementali e macchina adeguata.

## Repo e convenzioni

Deciso dall'utente:

- **Repo unica**: `E:\Repositories\cindra` contiene tutto, incluso il checkout Chromium in una sottocartella (es. `chromium/src/`). Il checkout Chromium non è mai tracciato da git (vive in `.gitignore`).
- **Struttura**:
  ```
  cindra/
  ├─ src/
  │  ├─ patches/     # patch versionate per tag upstream
  │  ├─ overrides/   # file nostri (UI Lava, branding)
  │  └─ args/        # gn args per profilo di build
  ├─ scripts/        # sync, apply, build, benchmark
  ├─ branding/       # icone, loghi, risorse
  ├─ docs/           # design, piani, note
  └─ README.md
  ```
- **Commit**: Conventional Commits in inglese (`feat:`, `fix:`, `docs:`, `build:`, `chore:` con scope), atomici: un commit per cambiamento logico.
- **Branching**: Gitflow completo (`main`, `develop`, `feature/*`, `release/*`, `hotfix/*`).
- **Lingua**: README, docs e commenti in inglese.
- **Mai committare**: build artifacts (`out/`), checkout Chromium, `.superpowers/`, credenziali e certificati, export delle sessioni, `node_modules`, file scratch generati dalle sessioni AI. (La documentazione curata in `docs/` resta tracciata.)
- **README**: cos'è Cindra + stato, screenshot stile Lava, come compilare, architettura in breve, crediti Chromium e licenza.

## Cosa resta al builder

- Gn args esatti, lista patch precisa, harness di benchmark, dettagli dell'updater, icone e branding, scelta della versione Chromium esatta di partenza.
