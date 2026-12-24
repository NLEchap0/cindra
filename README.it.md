<div align="center">

<img src="branding/cindra-app-icon.svg" alt="Logo di Cindra: punto color brace dentro un arco a forma di C" width="96" height="96">

# Cindra

**Un browser calmo, veloce e rispettoso della privacy per Windows — basato su Chromium.**

[English](README.md) · [Italiano](README.it.md)

[![Ultima release](https://img.shields.io/github/v/release/NLEchap0/cindra?include_prereleases&label=release&style=flat-square)](https://github.com/NLEchap0/cindra/releases)
[![Stato: anteprima per sviluppatori](https://img.shields.io/badge/stato-anteprima%20sviluppatori-FF7A45?style=flat-square)](#download-e-installazione)
[![Chromium 162](https://img.shields.io/badge/Chromium-162.0.8223.0-201A16?style=flat-square&logo=chromium&logoColor=F2E9E1)](https://www.chromium.org/)
[![Windows 10/11 x64](https://img.shields.io/badge/piattaforma-Windows%2010%2F11%20x64-85705C?style=flat-square&logo=windows&logoColor=F2E9E1)](#requisiti-di-sistema)
[![Licenza: BSD-3-Clause](https://img.shields.io/badge/licenza-BSD--3--Clause-201A16?style=flat-square)](LICENSE)

</div>

Cindra è un browser per Windows basato su Chromium 162. Mantiene tutto quello che ti aspetti da Chrome — estensioni, Chrome Web Store, DevTools, ispezione, profili e il motore di navigazione di sempre — e toglie il rumore: niente accesso o sincronizzazione, niente telemetria, niente funzioni AI, un'interfaccia più calma e molta meno memoria usata senza chiudere le tue schede.

<img src="docs/evidence/ui-ux/after/build-window.png" alt="Finestra di Cindra al primo avvio: interfaccia Lava scura e calda con la scheda di benvenuto e il campo di ricerca" width="100%">

> [!IMPORTANT]
> **Cindra 1.1.3 è disponibile senza certificato Authenticode pubblico per ora** (decisione del maintainer). La [pagina Releases](https://github.com/NLEchap0/cindra/releases) pubblica un installer Windows **non firmato** e uno **self-signed di test**, più pacchetti Linux reali `.deb`/`.tar.gz`. Windows segnalerà che l'editore è sconosciuto. Firma pubblica e attivazione degli aggiornamenti firmati restano il prossimo passo. Vedi [Download e installazione](#download-e-installazione).

## Perché Cindra?

- **Familiare per natura.** Chromium 162 sotto il cofano, con estensioni Chrome, Chrome Web Store, DevTools, ispezione, password, compilazione automatica, visualizzazione e stampa PDF.
- **Un'interfaccia più calma.** Il tema scuro caldo **Lava** accompagna nuova scheda, configurazione iniziale, interfaccia nativa del browser e Impostazioni, con un unico accento color brace per azioni e focus.
- **Molta meno memoria, stesse schede aperte.** Cindra restituisce a Windows la memoria delle schede nascoste mantenendole vive. Quando torni trovi pagina, posizione di scorrimento, dati inseriti e login.
- **Silenzioso di default.** Nessun account, sincronizzazione, invio di metriche o crash, funzione AI di Google, Translate/Compose, modalità background o prewarming. Safe Browsing, aggiornamenti dei componenti e Web Store restano disponibili. I suggerimenti di ricerca, le pagine di errore Google, il controllo password compromesse e altre impostazioni che inviano dati sono disattivati di default; le sezioni Google/sincronizzazione/AI delle Impostazioni sono rimosse o nascoste.
- **Supporto quando lo chiedi.** Il blocco annunci integrato è disattivato di default e un pratico importatore porta da Chrome preferiti, cronologia, password salvate e impostazioni senza modificare i file di Chrome.
- **Italiano e inglese in primo piano.** Nuova scheda, configurazione iniziale e nuove voci delle Impostazioni seguono la lingua del sistema.
- **Accessibile per costruzione.** Progettato per WCAG 2.2 AA: contrasto leggibile, anelli di focus visibili, target comodi, uso da tastiera, movimento ridotto, contrasto elevato e forced colors, riflusso fino a 320px e testo al 200%.

## Funzionalità

### L'interfaccia Lava

- Cinque superfici scure calde (mai nero puro) con un unico accento color brace usato solo per azioni, focus e stato attivo.
- Colori semantici di stato accompagnati da forme e testo, mai dal solo colore.
- Accessibile fin dall'inizio: contrasto testo 4.5:1, bordi dei controlli 3:1, anelli di focus color brace, azioni principali da 44px e checkbox da 24px.
- Preferenze di sistema rispettate: movimento ridotto, contrasto maggiore, trasparenza ridotta e Contrasto elevato di Windows (forced colors).
- Rifiniture native: barra schede compatta da 38px, toolbar da 44px, barra preferiti da 30px, raggi più morbidi da 12px, titoli schede da 13px medium e glifi dei pulsanti finestra arrotondati. Toolbar, schede, preferiti, menu, dialoghi, Impostazioni e fumetti condividono la stessa palette.
- Layout adattivo fino a finestre larghe 320px e testo al 200%.

### Memoria senza perdere il segno

Di default Cindra **non scarta le schede in background**. Le schede nascoste vengono congelate, le cache svuotate e la memoria residente restituita con delicatezza a Windows, mentre la pagina resta viva. Tornando sulla scheda viene ripristinata subito: nessun ricaricamento, nessun dato perso, nessuna sessione scartata. Memory Saver resta disponibile nelle Impostazioni se preferisci un compromesso più aggressivo.

Misurato su 20 siti reali, dopo 45 secondi di assestamento, 3 run, profilo nuovo, Windows 11 x64:

| Metrica (mediana) | Cindra 0.1.0 | Chrome stabile 159 | Variazione |
|---|---:|---:|---:|
| Working set privata (memoria in Task Manager) | **525 MB** | 1.951 MB | **-73,1%** |
| Working set totale | **1.081 MB** | 4.105 MB | **-73,7%** |
| Commit privato | 2.316 MB | 2.430 MB | -4,7% |
| Processi / renderer | 36 / 28 | 40 / 31 | -4 / -3 |
| Avvio appaiato | 944 ms | 984 ms | -40 ms |

I risultati dipendono dal computer, dalla rete e dai siti aperti. Le sessioni restano intatte: le schede nascoste mantengono DOM, stato JavaScript, dati dei moduli e cronologia, e non vengono mai scartate automaticamente di default.

### Privacy alle tue condizioni

- Accesso, sincronizzazione, integrazione account Google e driver GCM del browser disattivati.
- Metriche, UKM e invio crash disattivati.
- AI Mode di Google, Lens, Translate, Compose e Optimization Guide rimossi o disattivati; la voce AI ormai inutile non compare più nelle Impostazioni.
- Modalità background, prewarming, prerendering dell'omnibox e preload delle ricerche disattivati.
- Google resta il motore di ricerca predefinito (puoi cambiarlo nelle Impostazioni) e Safe Browsing e aggiornamenti dei componenti restano attivi.
- La versione di Cindra è mostrata accanto a Chromium in Impostazioni → Informazioni e su `chrome://version` (`Cindra 1.1.3 (Chromium 162.0.8223.0)`).

### Blocco annunci, spento finché non lo scegli

Un blocco annunci autonomo è integrato in Cindra e **disattivato di default**. Puoi attivarlo al primo avvio o in seguito da **Impostazioni → Privacy → Blocca annunci e tracker**.

- Blocca domini pubblicitari e di tracciamento noti con il motore `declarativeNetRequest` di Chromium.
- Include una lista compatta di domini scritta internamente: nessuna lista di terze parti, nessun permesso host, nessuna pagina in background.
- Funziona completamente offline e si aggiorna solo insieme a Cindra.
- Disattivando l'interruttore, il blocco integrato viene rimosso.

### Passare da Chrome in pochi clic

Apri **Impostazioni → Importa preferiti e impostazioni** e scegli Google Chrome. Cindra rileva i profili di Chrome e importa:

- Preferiti (barra dei preferiti, altri preferiti e preferiti mobili, inclusa la struttura delle cartelle; archivi locali/account in chiaro e cifrati)
- Cronologia con le date originali delle visite
- Password salvate (Windows DPAPI + `v10` e app-bound `v20`; su Linux dati in chiaro e `v10` basic store), pronte per la compilazione automatica
- Cookie e sessioni di accesso (cookie persistenti e di sessione, `HttpOnly`, `Secure`, `SameSite`, priorità e chiavi di partizione), attivi di default
- Motori di ricerca e homepage

I database di Chrome vengono copiati in una cartella temporanea prima della lettura, quindi **Chrome non viene mai modificato**. I preferiti e i dati già presenti in Cindra vengono mantenuti e quelli importati vengono aggiunti. L'importatore è disponibile su Windows e Linux (su Linux rileva `~/.config/google-chrome` e `~/.config/chromium`).

Qualche limite da conoscere: su Windows, annullando la conferma UAC i dati app-bound (`v20`) restano in Chrome e il resto dell'importazione prosegue; su Linux i dati `v11` protetti dal portachiavi del desktop vengono saltati con un avviso; le pagine di avvio non vengono importate; i percorsi Snap/Flatpak di Chrome non sono ancora scansionati; le estensioni non vengono mai importate in silenzio.

### Configurazione guidata, backup Cindra e collegamenti rapidi

Al primo avvio si apre una procedura guidata Cindra passo dopo passo (senza pagine Chrome di accesso o vetrina funzioni): benvenuto, browser predefinito, importazione da browser o da backup Cindra, blocco annunci opzionale, motore di ricerca e collegamenti rapidi. La scelta del browser predefinito viene applicata subito con il flusso corretto di Windows.

Cindra può esportare un backup `.cindra.json` **formato v2 cifrato con password** con preferiti, cronologia, impostazioni (inclusi blocco annunci, homepage, pagine di avvio e collegamenti rapidi), motori di ricerca e **cookie/sessioni di accesso**, e unirlo a un altro profilo Cindra da **Impostazioni → Profilo e backup**. L'intero backup è protetto con AES-256-GCM e chiave derivata con scrypt; password errata o file manomessi vengono rifiutati e la password non viene mai salvata. I backup v1 in chiaro restano importabili. Password del browser, schede aperte e localStorage/IndexedDB/sessionStorage non sono inclusi; se dimentichi la password del backup il file non è recuperabile.

La nuova scheda parte con i collegamenti **WebDev Innovations** (`https://www.webdevinnovations.ch/`) e **Cindra** (`https://cindra.webdevinnovations.ch/`). Usa **Personalizza collegamenti** per aggiungere, modificare, riordinare o rimuovere siti; le modifiche vengono salvate in locale e incluse nei backup Cindra.

### Basato su Chromium 162

- Estensioni Chrome e Chrome Web Store
- DevTools e Ispeziona
- Preferiti, cronologia, download, navigazione in incognito, gestore password e compilazione automatica
- Visualizzazione e stampa PDF
- Widevine abilitato nella build per i servizi di streaming (la verifica della riproduzione fa parte dei test di rilascio)
- Italiano e inglese per l'interfaccia di Cindra; il resto del browser segue la localizzazione di Chromium

## Screenshot

<p align="center">
  <img src="docs/evidence/ui-ux/after/ntp-home-1280.png" alt="Nuova scheda di Cindra con palette Lava, campo di ricerca e sei collegamenti rapidi" width="420">
  <img src="docs/evidence/ui-ux/after/ntp-home-390.png" alt="Nuova scheda di Cindra a finestra stretta" width="215">
</p>
<p align="center">
  <img src="docs/evidence/ui-ux/after/settings-1280.png" alt="Impostazioni di Cindra nel tema scuro caldo Lava, senza la sezione AI" width="420">
  <img src="docs/evidence/ui-ux/after/ntp-first-run-390.png" alt="Scheda di configurazione iniziale di Cindra a finestra stretta" width="215">
</p>

Altri screenshot (desktop, riflusso a 390px e 320px, testo al 200%) sono in [`docs/evidence/ui-ux/`](docs/evidence/ui-ux/README.md).

## Download e installazione

Cindra **1.1.3** è allegata alla [release 1.1.3](https://github.com/NLEchap0/cindra/releases/tag/v1.1.3%2Bchromium.162.0.8223.0) per Windows x64 e Linux x64. Non essendoci ancora un certificato Authenticode pubblico, gli artefatti Windows sono **non firmati** oppure **self-signed di test**, con nomi espliciti:

> [!WARNING]
> Gli installer Windows **non sono firmati con un certificato pubblico**: SmartScreen mostrerà l'avviso "Editore sconosciuto". Eseguili solo se ne comprendi il rischio e verifica prima l'hash SHA-256:
> `a940d5199ecb660d89b73b9908f30841ca9f72f0e0dd63e7c2f7b906740aa1c4  CindraSetup-1.1.3-x64-unsigned.exe`

- **Windows non firmato:** `CindraSetup-1.1.3-x64-unsigned.exe` (+ `.sha256`) dalla [pagina Releases](https://github.com/NLEchap0/cindra/releases), oppure [compila dal sorgente](CONTRIBUTING.md).
- **Windows self-signed di test:** `CindraSetup-1.1.3-x64-selfsigned.exe` (+ `.sha256`), `Cindra-Test-Root.cer`, `Cindra-Test-CodeSigning.cer`. Fidati di `Cindra-Test-Root.cer` solo manualmente su una macchina di test; non sostituisce un certificato Authenticode pubblico.
- **Linux x64:** pacchetti reali `.deb` e `.tar.gz` portabile compilati da Chromium 162 + serie patch Cindra:
  - `cindra_1.1.3+chromium.162.0.8223.0_amd64.deb` — `sudo apt install ./cindra_1.1.3+chromium.162.0.8223.0_amd64.deb`, poi avvia `cindra`;
  - `cindra-1.1.3-linux-x64.tar.gz` — estrai, poi `./install.sh` oppure `./bin/cindra`;
  - `cindra-1.1.3-linux-x64.sha256` — verifica entrambi i pacchetti con `sha256sum -c`.
  - Verificato in Ubuntu 24.04 x64 (controlli pacchetto 40/40, UI IT/EN 17/17, accessibilità 43/43, blocco annunci 10/10, sessioni 9/9, compatibilità 12/12, privacy 0 host inattesi, upgrade reale `dpkg -i` 1.1.2 → 1.1.3 con configurazione preservata, smoke importatore Chrome Linux con cookie in chiaro e v10). Limiti: su Windows Chrome deve essere chiuso completamente per importare cookie/sessioni (se è aperto Cindra mostra un chiaro messaggio di file bloccato); su Linux i dati Chrome `v11` protetti dal portachiavi vengono saltati, trim memoria Windows-only, aggiornamenti Linux via package manager/manuale, niente PGO/ThinLTO Linux per ora, validazione desktop/VM/Wayland/GPU/Widevine ancora da fare.
- **Infrastruttura aggiornamenti/release:** script di controllo automatico/manuale, validazione feed firmato con publisher pinnato, rollback e guardia di continuità dei dati del profilo sono implementati e testati offline; l'attivazione attende un certificato pubblico. SBOM (`cindra-1.1.3-sbom.cdx.json`), metadati e licenze sono allegati alla release.
- **Code signing policy:** free code signing provided by [SignPath.io](https://about.signpath.io), certificate by [SignPath Foundation](https://signpath.org). Vedi [`docs/code-signing-policy.md`](docs/code-signing-policy.md) per ruoli, approvazione e verifica; il workflow SignPath è `.github/workflows/signpath-sign.yml`. Firma pubblica e aggiornamenti automatici fidati sono il prossimo passo; segui le Releases.
- **Note di rilascio ed evidenza:** [`docs/releases/v1.1.3.md`](docs/releases/v1.1.3.md) e [`docs/evidence/v1.1.3-2026-12-24/`](docs/evidence/v1.1.3-2026-12-24/README.md).

## Compatibilità in sintesi

| Funzione | Stato nella 1.1.3 |
|---|---|
| Estensioni Chrome / Web Store | Supporto estensioni Chromium incluso; i controlli automatici MV3, DNR, service worker, storage e DevTools passano; la verifica manuale completa sul Web Store è nella checklist di rilascio |
| DevTools e Ispeziona | Inclusi da Chromium |
| Preferiti, cronologia, download, incognito, password, autofill, PDF, stampa | Inclusi da Chromium |
| Importa da Chrome | Windows e Linux: preferiti (archivi in chiaro/cifrati/account), cronologia, password `v10`/`v20`, cookie e sessioni di accesso (chiaro/v10/v20), motori di ricerca e homepage; i file di Chrome vengono copiati e lasciati intatti |
| Configurazione guidata, backup e collegamenti rapidi | Wizard Cindra in 6 passi (browser predefinito, importa da browser/backup, blocco annunci, motore di ricerca, collegamenti rapidi); export/import `.cindra.json` v2 cifrato con password che include cookie/sessioni (AES-256-GCM/scrypt, import v1 legacy supportato; escluse password browser/schede/localStorage); collegamenti con aggiunta/modifica/riordino/rimozione |
| Blocco annunci | Blocco integrato opt-in, disattivato di default; controllato dalla configurazione iniziale e da Impostazioni → Privacy |
| Streaming Widevine | Abilitato nella build; verifica della riproduzione ancora da fare |
| Sync, accesso, AI Google, Translate/Compose | Intenzionalmente esclusi |

## Requisiti di sistema

| | |
|---|---|
| Sistema operativo | Windows 10 o Windows 11, 64 bit (sviluppato e testato su Windows 11 x64) |
| Architettura | x64 |
| Schermo | 1280×720 o superiore consigliato; l'interfaccia si adatta fino a 320px e supporta testo al 200% |
| Lingue | Italiano e inglese per nuova scheda, configurazione iniziale e nuove voci delle Impostazioni; il resto segue la lingua di sistema di Chromium |
| Dati del profilo | Salvati localmente nel profilo utente di Windows |

## Domande frequenti

**Cindra è solo Chrome con una skin diversa?**
No. Cindra è un derivato di Chromium con interfaccia Lava, lavoro sull'accessibilità, default privacy-first, politica di memoria, blocco annunci opzionale, importatore da Chrome e strumenti di rilascio propri. Il motore di rendering e la base di compatibilità sono quelli di Chromium, per scelta.

**Cindra raccoglie i miei dati?**
Nessun account, nessuna sincronizzazione e invio di metriche/UKM/crash disattivato. Safe Browsing e aggiornamenti dei componenti restano attivi e Google è il motore di ricerca predefinito (le ricerche vanno a Google quando cerchi). Puoi cambiare motore di ricerca nelle Impostazioni.

**Le mie estensioni Chrome funzioneranno?**
Cindra include il sistema di estensioni di Chromium e il Chrome Web Store. I controlli automatici coprono MV3, declarativeNetRequest, service worker, storage e DevTools; la checklist manuale completa del Web Store fa parte della verifica di rilascio. Segnala qualsiasi cosa non funzioni.

**Cindra scarta le schede in background per risparmiare RAM?**
No — lo scarto automatico è disattivato di default. Le schede nascoste vengono congelate e la loro memoria residente restituita a Windows, ma la sessione resta viva. Se preferisci risparmiare ancora più RAM a costo di ricaricare le schede, puoi attivare Memory Saver in Impostazioni → Prestazioni.

**Posso importare i miei dati da Chrome?**
Sì. Impostazioni → Importa preferiti e impostazioni elenca i profili di Chrome e importa preferiti (anche archivi cifrati/account), cronologia, password salvate (`v10` e `v20`), cookie e sessioni di accesso, motori di ricerca e homepage. Chrome non viene mai modificato. Su Windows chiudi completamente Chrome prima di importare cookie e sessioni di accesso: mentre Chrome è in esecuzione il suo database dei cookie è bloccato e Cindra mostra un messaggio chiaro che invita a chiudere Chrome e riprovare, invece di fingere che l'importazione sia riuscita. Gli altri dati possono essere importati anche con Chrome aperto. Su Windows può essere chiesta una conferma UAC per i dati `v20` (se annulli restano in Chrome); su Linux importa dati in chiaro e `v10` basic store, mentre i dati `v11` del portachiavi desktop vengono saltati con un avviso. Le pagine di avvio non vengono importate.

**Il blocco annunci è attivo di default?**
No. Su un profilo nuovo è disattivato finché non lo attivi nella configurazione iniziale o in Impostazioni → Privacy. Disattivandolo, il blocco integrato viene rimosso.

**Dov'è l'installer?**
Cindra 1.1.3 ha un **installer non firmato** (`CindraSetup-1.1.3-x64-unsigned.exe`) e un installer self-signed di test nella [pagina Releases](https://github.com/NLEchap0/cindra/releases). Poiché nessuno dei due usa un certificato Authenticode pubblico, Windows mostrerà l'avviso "Editore sconosciuto": verifica l'hash SHA-256 prima di eseguirlo. Firma pubblica e aggiornamenti automatici fidati sono ancora in preparazione.

**Quali lingue supporta Cindra?**
Nuova scheda, wizard iniziale in 6 passi, pagine backup/collegamenti rapidi/Profilo e backup, stringhe del blocco annunci nelle Impostazioni e gruppo dei preferiti importati da Chrome sono localizzati in italiano e inglese e seguono la lingua di sistema. Il resto dell'interfaccia usa la localizzazione di Chromium.

**Cindra è affiliata a Google?**
No. Cindra è un progetto indipendente basato sul progetto open source Chromium. Chrome e Google sono marchi di Google LLC.

## Contribuire

Contributi, segnalazioni di bug, problemi di accessibilità, traduzioni e test sono benvenuti.

- Leggi [`CONTRIBUTING.md`](CONTRIBUTING.md) per istruzioni di build, struttura del repository, flusso delle patch e suite di test.
- Apri una [issue](https://github.com/NLEchap0/cindra/issues) per segnalare un bug o chiedere una funzione. Includi versione di Windows, versione Cindra/Chromium, passi per riprodurre e comportamento atteso/effettivo.
- Gli standard UI e di accessibilità sono in [`docs/quality-standards.md`](docs/quality-standards.md); i criteri di compatibilità e rilascio sono in [`docs/extension-compat-checklist.md`](docs/extension-compat-checklist.md) e [`docs/release-checklist.md`](docs/release-checklist.md).
- Gli impegni privacy sono in [`PRIVACY.md`](PRIVACY.md); le segnalazioni di sicurezza in [`SECURITY.md`](SECURITY.md); il percorso verso la 1.0 in [`docs/roadmap-1.0.md`](docs/roadmap-1.0.md).

## Crediti e licenza

Cindra è basato su [The Chromium Projects](https://www.chromium.org/), Copyright The Chromium Authors, con licenza BSD 3-Clause. Le modifiche specifiche di Cindra sono Copyright 2026 The Cindra Authors. Vedi [`LICENSE`](LICENSE) per il testo completo.

Font inclusi: [Instrument Sans](https://github.com/Instrument/instrument-sans) e [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono), entrambi con SIL Open Font License (vedi [`branding/fonts/`](branding/fonts/)). Cindra non è affiliata né approvata da Google LLC.

<div align="center">
  <sub>Fatto con calore e misura · <a href="README.md">Read in English</a></sub>
</div>
