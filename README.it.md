<div align="center">

<img src="branding/cindra-app-icon.svg" alt="Logo di Cindra: punto color brace dentro un arco a forma di C" width="96" height="96">

# Cindra

**Un browser calmo, veloce e rispettoso della privacy per Windows — basato su Chromium.**

[English](README.md) · [Italiano](README.it.md)

[![Ultima release](https://img.shields.io/github/v/release/NLEchap0/cindra?include_prereleases&label=release&style=flat-square)](https://github.com/NLEchap0/cindra/releases)
[![Stato: anteprima per sviluppatori](https://img.shields.io/badge/stato-anteprima%20sviluppatori-FF7A45?style=flat-square)](#stato-del-progetto)
[![Chromium 162](https://img.shields.io/badge/Chromium-162.0.8223.0-201A16?style=flat-square&logo=chromium&logoColor=F2E9E1)](https://www.chromium.org/)
[![Windows 10/11 x64](https://img.shields.io/badge/piattaforma-Windows%2010%2F11%20x64-85705C?style=flat-square&logo=windows&logoColor=F2E9E1)](#requisiti-di-sistema)
[![Licenza: BSD-3-Clause](https://img.shields.io/badge/licenza-BSD--3--Clause-201A16?style=flat-square)](LICENSE)

</div>

> [!IMPORTANT]
> **Cindra è in anteprima per sviluppatori.** Non esiste ancora un installer Windows firmato: Cindra non pubblica binari non firmati. Il tag `0.1.0` attuale è una **release di codice sorgente** per tester e contributori; installer firmato, aggiornamento automatico e blocco annunci integrato sono i prossimi traguardi. [Scopri cosa è pronto oggi.](#stato-del-progetto)

<img src="docs/evidence/ui-ux/after/build-window.png" alt="Finestra di Cindra al primo avvio: interfaccia Lava scura e calda con la scheda di benvenuto e il campo di ricerca" width="100%">

## Perché Cindra?

Cindra è un browser Windows indipendente, derivato da Chromium. Mantiene tutto ciò su cui conti ogni giorno — estensioni, DevTools, ispezione, profili, un motore di navigazione familiare — e migliora le parti che di solito danno fastidio.

- **Familiare per natura.** Chromium 162 sotto il cofano, con estensioni Chrome, DevTools, ispezione e tutte le funzioni quotidiane del browser che già conosci.
- **Interfaccia Lava calma e leggibile.** Un tema scuro caldo con un unico accento color brace: riposante per gli occhi, chiaro su dove si trova il focus e progettato per rispettare WCAG 2.2 AA.
- **Meno memoria senza perdere le schede.** Le schede nascoste restano vive mentre la loro working set viene restituita a Windows. Quando torni trovi pagina, login, posizione di scorrimento e dati inseriti — nessun ricaricamento, nessuna sessione scartata.
- **Silenzioso di default.** Nessun account, accesso o sincronizzazione, nessun invio di metriche/UKM o crash, nessuna funzione AI di Google, nessun Translate/Compose, nessun prewarming. Solo navigazione, Safe Browsing e aggiornamenti dei componenti.
- **Italiano e inglese in primo piano.** Nuova scheda e configurazione iniziale seguono la lingua del sistema.

## Screenshot

<p align="center">
  <img src="docs/evidence/ui-ux/after/ntp-home-1280.png" alt="Nuova scheda di Cindra con palette Lava, campo di ricerca e sei collegamenti rapidi" width="420">
  <img src="docs/evidence/ui-ux/after/ntp-home-390.png" alt="Nuova scheda di Cindra a finestra stretta" width="215">
</p>
<p align="center">
  <img src="docs/evidence/ui-ux/after/settings-1280.png" alt="Impostazioni di Cindra nel tema scuro caldo Lava, senza la sezione AI" width="420">
  <img src="docs/evidence/ui-ux/after/ntp-first-run-390.png" alt="Scheda di configurazione iniziale di Cindra a finestra stretta" width="215">
</p>

Altri screenshot (desktop, riflusso a 390px e 320px, testo al 200%, prima/dopo) sono in [`docs/evidence/ui-ux/`](docs/evidence/ui-ux/README.md).

## Funzionalità

### Basato su Chromium 162

Cindra è un derivato di Chromium, non un motore diverso. Questo significa:

- Supporto alle estensioni Chromium e al Chrome Web Store
- DevTools e Ispeziona
- Preferiti, cronologia, download, navigazione in incognito, gestore password, compilazione automatica
- Visualizzazione e stampa PDF
- Widevine abilitato nella configurazione di build per i servizi di streaming; la verifica della riproduzione è nella checklist di rilascio

### L'interfaccia Lava

- Cinque superfici scure calde a gradazioni (mai nero puro), accento color brace usato solo per azione, focus e stato attivo.
- Colori semantici di stato accompagnati da forme e testo, mai dal solo colore.
- Accessibile per costruzione: contrasto testo 4.5:1, bordi dei controlli 3:1, anelli di focus color brace ben visibili, azioni da 44px, checkbox da 24px, configurazione iniziale utilizzabile da tastiera.
- Preferenze di sistema rispettate: movimento ridotto, contrasto maggiore, trasparenza ridotta, Contrasto elevato di Windows (forced colors).
- Layout adattivo fino a finestre larghe 320px e testo al 200%.
- Nuova scheda, configurazione iniziale e Impostazioni/WebUI nel tema scuro caldo.

### Memoria senza sacrificare le sessioni

Di default Cindra **non** scarta le schede in background. Una policy del Performance Manager congela le pagine nascoste, svuota le cache e restituisce periodicamente a Windows la working set dei renderer nascosti, caricati e senza audio. Le pagine restano mappate e vive; tornando sulla scheda vengono riportate in memoria.

Misurato su 20 siti reali, 45 secondi di assestamento, 3 run, profilo nuovo, Windows 11 x64 (Ryzen 5 7430U, 31 GB RAM):

| Metrica (mediana) | Cindra 0.1.0 | Chrome stable 159 | Variazione |
|---|---:|---:|---:|
| Working set privata (memoria in Task Manager) | **525 MB** | 1.951 MB | **-73,1%** |
| Working set totale | **1.081 MB** | 4.105 MB | **-73,7%** |
| Commit privato | 2.316 MB | 2.430 MB | -4,7% |
| Processi / renderer | 36 / 28 | 40 / 31 | -4 / -3 |
| Avvio appaiato | 944 ms | 984 ms | -40 ms |

La working set privata è la memoria fisica residente attribuibile ai processi. Il commit privato resta simile perché le pagine alleggerite vanno in standby/pagefile, non vengono scartate dallo spazio di indirizzi. I risultati variano per macchina, rete e siti aperti; run grezzi e metodologia sono in [`docs/evidence/batch2/README.md`](docs/evidence/batch2/README.md) e [`docs/evidence/ui-ux/`](docs/evidence/ui-ux/README.md).

**Le sessioni restano intatte:** `scripts/session-smoke.mjs` tiene schede nascoste per 25 secondi e verifica valori DOM, stato JS, navigazione singola e `wasDiscarded=false` (9/9 controlli superati).

### Default rispettosi della privacy

- Accesso, sincronizzazione, driver GCM del browser e integrazione account Google disattivati.
- Metriche, UKM e invio crash disattivati.
- AI Mode di Google, Lens, Translate, Compose e Optimization Guide disattivati; la voce AI ormai inutile è stata rimossa dalle Impostazioni.
- Modalità background, prewarming, prerendering dell'omnibox e preload delle ricerche disattivati.
- Google è il motore di ricerca predefinito; Safe Browsing e aggiornamenti dei componenti restano attivi.
- Il blocco annunci è disponibile come scelta **disattivata** nella configurazione iniziale e viene salvato come preferenza; l'estensione con i filtri e il controllo nelle Impostazioni sono ancora in programma.

### Accessibilità e qualità

La build attuale (PgoUse, Chromium 162.0.8223.0) supera tutti i controlli automatici:

| Controllo | Risultato |
|---|---:|
| Audit di accessibilità renderizzata (albero AX, contrasto, target, tastiera/focus, riflusso, zoom, preferenze) | **40 / 40** |
| Audit UI (35 coppie di contrasto non arrotondate, 6 contratti NTP, asset, finestra reale) | **58 / 58** |
| Smoke UI Lava: italiano e inglese | **15 / 15** ciascuno |
| Smoke compatibilità (MV3, DNR, service worker, storage, DevTools JSON) | **12 / 12** |
| Smoke integrità sessioni | **9 / 9** |
| Controlli script e patch del repository | **22 / 22** |

Analisi completa ed evidenze: [`docs/superpowers/notes/2026-12-21-ui-ux-deep-analysis.md`](docs/superpowers/notes/2026-12-21-ui-ux-deep-analysis.md), [`docs/evidence/ui-ux/README.md`](docs/evidence/ui-ux/README.md).

## Download e installazione

**Release attuale:** [Cindra 0.1.0 — Anteprima per sviluppatori](https://github.com/NLEchap0/cindra/releases) (release di codice sorgente, nessun installer allegato).

Cindra segue una regola semplice: **non vengono pubblicati binari non firmati.** Installer Windows e aggiornamento automatico non sono ancora pronti per la firma, quindi il tag attuale contiene solo codice sorgente e strumenti di build. Quando l'installer firmato sarà disponibile verrà pubblicato nella [pagina Releases](https://github.com/NLEchap0/cindra/releases) con checksum e note.

Per ora:

- **Tester e contributori:** [compila dal sorgente](CONTRIBUTING.md) con la serie di patch riproducibile e la configurazione PGO.
- **Segui i progressi:** metti una stella o controlla la roadmap qui sotto.
- **Cronologia e note di rilascio:** [`docs/releases/`](docs/releases/).

## Stato del progetto

- [x] Build derivata da Chromium 162 (ThinLTO ufficiale + PGO fase 2)
- [x] Branding Cindra, icona Lava e stringhe di configurazione in italiano/inglese
- [x] Nuova scheda Lava, scheda di primo avvio, tema scuro caldo su chrome nativo e Impostazioni
- [x] Ottimizzazione memoria che preserva le sessioni (nessuno scarto automatico delle schede)
- [x] Default privacy-first (niente accesso, metriche, AI, Translate, prewarming)
- [x] Audit automatici di accessibilità, UI, compatibilità, sessioni e script
- [ ] Installer Windows firmato e aggiornamento automatico
- [ ] Estensione blocco annunci integrata e controllo nelle Impostazioni (opt-in)
- [ ] Importatore completo del profilo Chrome
- [ ] Geometria personalizzata di frame e barra schede e tipografia nativa
- [ ] Verifica manuale di Web Store, DevTools, Widevine e installazione su VM pulita

**Non fa parte di Cindra:** account e sincronizzazione, telemetria, funzioni AI di Google, Translate/Compose, preloading e modalità background.

## Compatibilità in sintesi

| Funzione | Stato nell'anteprima 0.1.0 |
|---|---|
| Estensioni Chrome / Web Store | Supporto estensioni Chromium incluso; smoke automatico MV3/DNR/service worker/storage superato; verifica manuale completa sul Web Store ancora da fare |
| DevTools e Ispeziona | Inclusi da Chromium; checklist manuale ancora da fare |
| Preferiti, cronologia, download, incognito, password, autofill, PDF, stampa | Inclusi da Chromium |
| Importa da Chrome | La pagina Chromium "Importa preferiti e impostazioni" supporta preferiti HTML, Firefox, IE ed Edge; l'importatore completo del profilo Chrome non è ancora implementato |
| Blocco annunci | Scelta disattivata di default nella configurazione iniziale, salvata nelle preferenze; estensione con filtri e controllo nelle Impostazioni non ancora integrati |
| Streaming Widevine | Abilitato nella configurazione di build; verifica della riproduzione ancora da fare |
| Sync, accesso, AI Google, Translate/Compose | Intenzionalmente esclusi |

## Requisiti di sistema

| | |
|---|---|
| Sistema operativo | Windows 10 o Windows 11, 64 bit (sviluppato e testato su Windows 11 x64) |
| Architettura | x64 |
| Schermo | 1280×720 o superiore consigliato; l'interfaccia si adatta fino a 320px e supporta testo al 200% |
| Lingue | Italiano e inglese per nuova scheda e configurazione iniziale; l'interfaccia Chromium segue la lingua di sistema |
| Dati del profilo | Salvati localmente nel profilo utente di Windows |

La compilazione dal sorgente richiede Visual Studio, Windows SDK, Python e gli strumenti Chromium — vedi [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Domande frequenti

**Cindra è solo Chrome con una skin diversa?**  
No. Cindra è un derivato di Chromium con una serie di patch versionata, default ottimizzati, un livello Lava dedicato per nuova scheda/tema/accessibilità e una policy di memoria che preserva le sessioni. Il motore di rendering e la base di compatibilità sono quelli di Chromium, per scelta.

**Cindra raccoglie i miei dati?**  
Nessun account, nessuna sincronizzazione e invio di metriche/UKM/crash disattivato. Safe Browsing e aggiornamenti dei componenti restano attivi e Google è il motore di ricerca predefinito (le ricerche vanno a Google quando cerchi). Puoi cambiare motore di ricerca nelle Impostazioni.

**Le mie estensioni Chrome funzioneranno?**  
Cindra include il sistema di estensioni di Chromium e il Chrome Web Store. I controlli automatici coprono MV3, declarativeNetRequest, service worker, storage e messaggi; la checklist manuale completa del Web Store fa parte della verifica di rilascio. Segnala qualsiasi cosa non funzioni.

**Cindra scarta le schede in background per risparmiare RAM?**  
No — lo scarto automatico è disattivato di default. Le schede nascoste vengono congelate e la loro working set residente viene alleggerita, ma la sessione resta viva. Se preferisci risparmiare ancora più RAM a costo di ricaricare le schede, puoi attivare Memory Saver in Impostazioni → Prestazioni.

**Dov'è l'installer?**  
Non è ancora pubblicato: Cindra non distribuisce installer non firmati. Installer firmato, aggiornamento automatico e test di installazione su VM pulita sono il prossimo traguardo. Attiva le notifiche delle Release per sapere quando sarà disponibile.

**Cindra è affiliata a Google?**  
No. Cindra è un progetto indipendente basato sul progetto open source Chromium. Chrome e Google sono marchi di Google LLC.

**Quali lingue supporta l'interfaccia?**  
La nuova scheda Lava e la configurazione iniziale sono localizzate in italiano e inglese e seguono la lingua di sistema. Il resto dell'interfaccia Chromium usa la localizzazione di Chromium.

## Contribuire

Contributi, segnalazioni di bug, problemi di accessibilità, traduzioni e test sono benvenuti.

- Leggi [`CONTRIBUTING.md`](CONTRIBUTING.md) per istruzioni di build, struttura del repository, flusso delle patch e suite di test.
- Apri una [issue](https://github.com/NLEchap0/cindra/issues) per segnalare un bug o chiedere una funzione. Includi versione di Windows, versione Cindra/Chromium, passi per riprodurre e comportamento atteso/effettivo.
- Gli standard UI e di accessibilità sono in [`docs/quality-standards.md`](docs/quality-standards.md); i criteri di compatibilità e rilascio sono in [`docs/extension-compat-checklist.md`](docs/extension-compat-checklist.md) e [`docs/release-checklist.md`](docs/release-checklist.md).

## Crediti e licenza

Cindra è basato su [The Chromium Projects](https://www.chromium.org/), Copyright The Chromium Authors, con licenza BSD 3-Clause. Le modifiche specifiche di Cindra sono Copyright 2026 The Cindra Authors. Vedi [`LICENSE`](LICENSE) per il testo completo e le note di terze parti.

Font inclusi: [Instrument Sans](https://github.com/Instrument/instrument-sans) e [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono), entrambi con SIL Open Font License (vedi [`branding/fonts/`](branding/fonts/)). Cindra non è affiliata né approvata da Google LLC.

<div align="center">
  <sub>Fatto con calore e misura · <a href="README.md">Read in English</a></sub>
</div>
