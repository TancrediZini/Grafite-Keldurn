# Lavorare su Grafite

Grafite è un addon per WoW 1.12.1 sul server **Keldurn**. Il client gira nel
browser e usa Lua 5.0, con limiti rigidi che decidono come è scritto il codice:
le regole stanno in [CLAUDE.md](CLAUDE.md) e vanno lette prima di toccare i
sorgenti.

## Preparazione (una volta)

1. Installa Python 3, poi: `pip install lupa` (serve alle prove).
2. Clona il repository fuori dalla cartella AddOns del gioco. Non lavorare mai
   dentro `%LOCALAPPDATA%\Keldurn\settings\AddOns`: la build lo sovrascrive.
3. Facoltativo, per consultare i sorgenti degli altri addon: copia in questa
   cartella `pfQuest/`, `Atlas/`, `AtlasQuest/`, `AtlasLoot/`, `Filoni/`. Sono
   esclusi dal repository (`.gitignore`) perché sono codice di terzi e pesano
   76 MB. Niente di tutto questo serve per compilare: i dati che Grafite ha
   preso da Atlas e AtlasQuest (`data/dati_atlas.lua`, `data/dati_aquest.lua`,
   `Images/Maps`) sono già nel repository. Si rifanno con
   `python tools/estrai_atlas.py`, e solo allora servono `Atlas/` e
   `AtlasQuest/`.

## Ciclo di lavoro

1. Modifica i file in `src/` o `data/`. I file dentro `dist/Grafite/` **non** si
   toccano: sono copie e si rigenerano a ogni build.
2. `python tools/build.py` — copia i file, controlla i limiti di Lua di Keldurn
   file per file e crea `dist/Grafite.zip`. Per ogni file deve dire 0 funzioni
   oltre i 32 upvalue e almeno 20 variabili locali libere, e non deve trovare
   né funzioni create in un ciclo che usano la variabile del ciclo, né cose che
   esistono solo dal Lua 5.1 in poi (vedi "Le prove non vedono il gioco").
3. `python tools/run_tests.py` — tutte le prove devono passare, e nessuna deve
   segnalare "import dimenticati". Per una funzione nuova aggiungi una prova in
   `tests/` ed estendi `tests/mock.lua` con le API che servono. Nella prova
   **verifica** il risultato con `_check(condizione, "cosa ci si aspetta")`:
   stampare non basta, perché "OK" vuol dire solo che non c'è stato un errore.
   Prima di scrivere la verifica controlla a mano che il valore sia giusto, non
   solo che sia quello di oggi; e fai la controprova: reintroduci il difetto e
   guarda che la prova si fermi.
4. Aggiorna `local VERSION` in `src/core.lua` e `## Version` in
   `src/Grafite.toc`, che devono coincidere. Se cambia qualcosa che chi gioca
   vede, aggiorna anche i tre README (italiano, inglese, spagnolo).
5. Installa lo ZIP dal sito di Keldurn (**AddOns → Install ZIP**) e ricarica
   con Ctrl+Shift+R.

## Com'è fatto

L'addon è fatto di **venti file Lua** che il client carica nell'ordine elencato nel
`.toc`. `tools/build.py` li copia in `dist/Grafite/` e ne controlla i limiti uno
per uno. L'ordine conta, perché ogni file usa quello che i precedenti hanno
messo a disposizione:

| File | Contenuto |
| --- | --- |
| `data/dati_zone.lua` | `Grafite.WORLD`: zone e continenti. Primo file: crea la tabella `Grafite` |
| `data/dati_dungeon.lua` | `Grafite.DUNGEONS`: i boss in ordine di percorso |
| `data/dati_atlas.lua` | `Grafite.ATLAS`: mappe dei dungeon e guide, da Atlas. Generato |
| `data/dati_aquest.lua` | `Grafite.AQUEST`: quest dei dungeon, da AtlasQuest. Generato |
| `data/dati_bottino.lua` | `Grafite.LOOT`: bottino dei boss, da AtlasLoot. Generato |
| `data/db_zone.lua` | `Grafite.DATI`: zone, servizi, filoni, icone. Generato |
| `data/db_png.lua` | PNG: dove stanno, che livello hanno, i nomi. Generato |
| `data/db_oggetti.lua` | oggetti del mondo: forzieri, erbe, filoni, porte. Generato |
| `data/db_quest.lua` | quest: chi le dà, chi le chiude, gli obiettivi. Generato |
| `data/db_drop.lua` | oggetti: da chi cadono, chi li vende, i nomi. Generato |
| `data/db_cammina.lua` | i PNG che si spostano. Elenco generato |
| `src/core.lua` | utilità, dati salvati, zone e posizione, registro quest |
| `src/database.lua` | il motore del database: registro → obiettivi → coordinate |
| `src/percorso.lua` | punti di zona, percorso, bersaglio, freccia |
| `src/dungeon.lua` | dungeon, pulsanti, pannello |
| `src/moduli.lua` | moduli nella tabella `X`: guida, AtlasQuest, voli, bottino |
| `src/atlante.lua` | l'atlante: finestra con elenco, mappa, boss, bottino e quest |
| `src/mappa.lua` | segnalini, viste mappa, mappa grande |
| `src/minimappa.lua` | minimappa, aggancio, riga informazioni |
| `src/eventi.lua` | eventi e comandi `/gf` |

### Nomi condivisi

Il client usa Lua 5.0: massimo 200 variabili locali per file e 32 upvalue per
funzione. Da qui la divisione in file, e il fatto che **ogni file è un chunk a
sé**: le variabili locali non si vedono da un file all'altro.

L'unico globale nuovo è `Grafite`. Ogni file apre con `local G = Grafite`,
importa quello che gli serve e in coda esporta quello che serve agli altri:

```lua
local Print, Round = G.Print, G.Round      -- in testa
G.Print = Print  G.Round = Round           -- in coda
```

Quattro trappole da conoscere:

- Si importa **solo da un file precedente**: l'import copia il valore, quindi un
  nome definito più avanti vale `nil`. Per quei casi si chiama `G.Nome(...)`,
  che legge al momento della chiamata.
- Lo **stato mutabile** sta in `Grafite.S` (`S.target`, `S.resolved`, …). Una
  copia presa al caricamento resterebbe ferma mentre l'originale cambia.
- Quello che nasce dentro un `do ... end` va esportato **dentro quel blocco**.
- Nel Lua 5.0 la **variabile di un ciclo `for` è una sola per tutto il ciclo**:
  una funzione creata nel ciclo e chiamata dopo (un `SetScript`) vede l'ultimo
  valore, cioè `nil`. Dentro il ciclo fatti una copia, `local b = kb`, e usa
  quella. La build lo controlla.

Un import dimenticato non dà errore: diventa una lettura di globale che vale
`nil`, e in gioco qualcosa smette di funzionare in silenzio. Per questo
`tools/run_tests.py` segnala ogni lettura di globale sconosciuto.
`tools/upvals.py` conta gli upvalue quando la build si lamenta.

## Le prove non vedono il gioco

`tools/run_tests.py` esegue il codice in un client finto (`tests/mock.lua`):
coglie gli errori, i globali di troppo e la logica, ma non sa niente di come il
client vero si comporta. Ogni versione va provata in gioco, e gli errori
riportati con il numero di riga.

C'è anche una differenza di lingua: le prove girano con **lupa, che è Lua
5.1**, e il gioco ha il **Lua 5.0**. Il 5.1 accetta cose che il gioco rifiuta
(`#`, `%`, `select`, i metodi sulle stringhe…) e crea una variabile nuova per
ogni giro di un ciclo, dove il 5.0 ne ha una sola. Le prove non possono
accorgersene: per questo è la build a controllare entrambe le cose.

## Numeri di versione

Siamo nella serie **0.x** finché non è confermato in gioco che Grafite funziona
da solo; nel codice non dipende più da pfQuest dalla 0.9.0. Il **1.0.0** arriva
con quella conferma. Dopo vengono le correzioni per Keldurn (la Fase 4). Il
piano è in [CLAUDE.md](CLAUDE.md), diviso in quattro fasi.

## Licenza

GPL-2.0-or-later. Aprendo una pull request accetti che il tuo contributo sia
distribuito con la stessa licenza. Vedi [COPYING](COPYING) e
[CREDITS.txt](CREDITS.txt).
