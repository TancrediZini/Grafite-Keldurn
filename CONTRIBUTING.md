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
   76 MB. Niente di tutto questo serve per compilare.

## Ciclo di lavoro

1. Modifica i file in `src/` o `data/`. **Non** `dist/Grafite/Grafite.lua`: è
   generato e si rigenera.
2. `python tools/build.py` — unisce i sorgenti, controlla i limiti di Lua di
   Keldurn e crea `dist/Grafite.zip`. Deve dire 0 funzioni oltre il limite e
   almeno 5 variabili principali libere.
3. `python tools/run_tests.py` — tutte le prove devono passare. Per una
   funzione nuova aggiungi una prova in `tests/` ed estendi `tests/mock.lua`
   con le API che servono.
4. Aggiorna `local VERSION` in `src/src_part1.lua` e `## Version` in
   `src/Grafite.toc`.
5. Installa lo ZIP dal sito di Keldurn (**AddOns → Install ZIP**) e ricarica
   con Ctrl+Shift+R.

## Com'è fatto

I sorgenti sono sette file che `tools/build.py` concatena in un unico
`Grafite.lua`, perché il client ha un limite di 200 variabili locali per file e
32 upvalue per funzione. L'ordine conta:

| File | Contenuto |
| --- | --- |
| `src_part1.lua` | utilità, dati salvati, zone e posizione, registro quest |
| `src_part2.lua` | punti di zona, percorso, bersaglio, freccia |
| `src_part3.lua` | dungeon, pulsanti, pannello |
| `src_part3b.lua` | moduli in `X` (guida, AtlasQuest, AtlasLoot, voli, percorso, bottino) |
| `src_part4.lua` | segnalini, viste mappa, mappa grande |
| `src_part5.lua` | minimappa, aggancio, riga informazioni |
| `src_part6.lua` | eventi, comandi `/gf` |

`data/world.lua` tiene la posizione delle zone sui continenti, `data/dungeons.lua`
i boss in ordine di percorso. `tools/upvals.py` conta gli upvalue di ogni
funzione quando la build si lamenta.

## Le prove non vedono il gioco

`tools/run_tests.py` esegue il codice in un client finto (`tests/mock.lua`):
coglie gli errori di sintassi, i globali di troppo e la logica, ma non sa niente
di come il client vero si comporta. Ogni versione va provata in gioco, e gli
errori riportati con il numero di riga.

## Numeri di versione

Siamo nella serie **0.x** finché Grafite dipende da pfQuest. Il **1.0.0** arriva
quando funziona da solo: database proprio e correzioni per Keldurn. Il piano per
arrivarci è in [CLAUDE.md](CLAUDE.md), diviso in quattro fasi.

## Licenza

GPL-2.0-or-later. Aprendo una pull request accetti che il tuo contributo sia
distribuito con la stessa licenza. Vedi [COPYING](COPYING) e
[CREDITS.txt](CREDITS.txt).
