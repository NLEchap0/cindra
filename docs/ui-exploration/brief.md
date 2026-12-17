# Cindra UI exploration - brief for option designers

## Contesto

Cindra è un browser per Windows basato su Chromium, pensato per essere ad alte
prestazioni. L'interfaccia deve essere **distinta, con carattere proprio** - non
una copia di Chrome. Stiamo esplorando 20 direzioni visive prima di
implementarne una. Il tuo compito è progettarne una sola, fatta bene.

## Deliverable

Un singolo file HTML frammento, scritto al path che ti è stato indicato:

- Elemento radice: `<section class="opt" id="<ID>">` con l'id che ti è stato dato.
- Dentro: prima un blocco `<style>`, poi il markup del mockup.
- Ogni selettore CSS deve iniziare con `#<ID>` (scoping). Mai stilare elementi
  globali (`body`, `h2`, `button`...) senza prefisso. Nessun `<html>`, `<head>`,
  `<body>`: è un frammento che verrà incollato in una galleria con altri 19.
- Niente JS (o solo micro-interazioni opzionali).

## Il mockup

Una finestra del browser Cindra, larga al massimo ~880px (fluida sotto), che contiene:

1. **Tab strip**: 3 schede - la prima attiva titolata "Cindra", poi "GitHub" e
   "Netflix" - più il pulsante "+" per nuova scheda.
2. **Toolbar**: indietro, avanti, ricarica; omnibox con icona lucchetto e un URL
   plausibile; un'icona estensioni; avatar profilo.
3. **Bookmarks bar** (opzionale, 2-4 voci).
4. **Area contenuto**: la nuova scheda di Cindra nello stesso stile: wordmark
   "cindra", una grande casella di ricerca, 4-6 tile di link rapidi.

Altezza totale ~420-520px. È un mockup statico, non un browser vero.

## Qualità - la barra è alta

- **Tipografia**: massimo 2 famiglie Google Fonts, importate con `@import url(...)`
  in cima al blocco style, più una fallback stack solida. Scegli font con
  personalità e abbinali bene (es. display + sans neutra, o sans + mono).
- **Icone**: SOLO SVG inline disegnate da te. Coerenti tra loro: stesso spessore di
  tratto (es. tutte 1.5 o tutte 2), stesse terminazioni, stessa griglia. Niente
  emoji come icone, niente font-icone, niente immagini esterne.
- **Palette**: definisci le variabili CSS sulla radice (max ~6 colori). Uso
  disciplinato: 1 colore dominante, 1 accento, neutri con una punta di colore.
- **Niente AI slop**: evita gradienti arcobaleno, il look SaaS viola-su-bianco
  generico, glassmorphism ovunque, ombre ovunque. Un'idea eseguita con precisione
  batte dieci effetti.
- **Testi reali** ovunque (italiano o inglese), mai lorem ipsum.
- **Contrasto leggibile**: il testo deve passare un contrasto decente.
- **Coerenza**: scala di raggi, spaziature e ombre costanti dentro il tuo mockup.
- Il tuo stile deve essere autosufficiente e non "perdere" fuori dalla tua sezione.

## Prima di finire

Rileggi il tuo file e verifica: CSS tutto scoped sotto `#<ID>`, nessun emoji-icona,
icone SVG omogenee, testi reali, contrasto ok, nessun elemento esterno oltre ai
Google Fonts.
