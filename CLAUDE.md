# Grafite: istruzioni per Claude Code

Grafite è un addon in stile Carbonite per **WoW 1.12.1 sul server Keldurn**: minimappa integrata, mappa grande, percorso quest con freccia, guida di livellamento, pannello dungeon, filoni e bottino all'ora. Dalla 0.9.0 **non dipende da nessun altro addon**: il database del mondo sta dentro.
Rispondi all'utente in italiano.

## Struttura

L'addon e' fatto di **venti file Lua** che il client carica nell'ordine del `.toc`.
**Ogni file e' un chunk a se'**: le variabili locali non attraversano il confine fra file. Vedi "Nomi condivisi".

- `data/dati_zone.lua`: `Grafite.WORLD`, posizione e dimensione delle zone sui continenti (dati di Astrolabe, LGPL 2.1, vedi `src/lgpl.txt`). E' il **primo** file caricato: crea la tabella `Grafite`.
- `data/dati_dungeon.lua`: `Grafite.DUNGEONS`, i boss in ordine di percorso.
- `data/dati_atlas.lua`: `Grafite.ATLAS`, le voci di `AtlasMaps` (mappe dei dungeon e guide di livellamento). **Generato**, vedi `tools/estrai_atlas.py`.
- `data/dati_aquest.lua`: `Grafite.AQUEST`, le variabili `Inst...` di AtlasQuest (quest dei dungeon). **Generato**.
- `data/dati_bottino.lua`: `Grafite.LOOTBOSS` e `Grafite.LOOT`, il bottino dei boss da AtlasLoot. **Generato**.
- `data/db_zone.lua`, `db_png.lua`, `db_oggetti.lua`, `db_quest.lua`, `db_drop.lua`: il database del mondo, tutto dentro `Grafite.DATI`. Vengono dal database di pfQuest (MIT, Shagu), solo inglese, 7,2 MB. **Generati**, vedi `tools/estrai_db.py`.
- `data/db_cammina.lua`: `Grafite.DATI.cammina`, gli id dei PNG che si spostano (185). Elenco generato con una regola (vedi Fase 4).
- `Images/pf/*.tga`: freccia, segnalini e icone dei servizi e dei filoni, da pfQuest (MIT).
- `Images/Maps/*.blp`: le 115 immagini delle mappe, da Atlas. La chiave del file e' quella di `ATLAS`.
- `src/core.lua`: utilita', dati salvati, zone e posizione, registro quest.
- `src/database.lua`: il motore del database. Dal registro all'id della quest, dagli obiettivi alle coordinate. Prende il posto di pfQuest.
- `src/percorso.lua`: punti di zona, percorso, bersaglio, freccia.
- `src/dungeon.lua`: dungeon, pulsanti, pannello.
- `src/moduli.lua`: moduli raccolti nella tabella `X` (guida, AtlasQuest, AtlasLoot, voli, percorso, bottino).
- `src/atlante.lua`: l'atlante, la finestra a se' con elenco, mappa, boss, bottino e quest.
- `src/mappa.lua`: segnalini, viste mappa, mappa grande.
- `src/minimappa.lua`: minimappa, aggancio, riga informazioni.
- `src/eventi.lua`: eventi e comandi `/gf`.
- `tools/build.py`: copia i file in `dist/Grafite/`, controlla i limiti di Lua **file per file**, verifica che il `.toc` elenchi gli stessi file nello stesso ordine, e crea `dist/Grafite.zip`.
- `tools/run_tests.py`: prove in un ambiente di gioco finto (`tests/mock.lua`).
- `tools/upvals.py`: conta gli upvalue di ogni funzione.
- `tools/estrai_atlas.py`: rifa' `data/dati_atlas.lua`, `data/dati_aquest.lua` e `Images/Maps` leggendo `Atlas/` e `AtlasQuest/`. Serve solo se un giorno si aggiorna Atlas: i file generati sono gia' nel repository.
- `tools/estrai_db.py`: rifa' `data/db_*.lua` e `Images/pf` leggendo `pfQuest/db` e `pfQuest/img`. Come sopra: i file generati sono gia' nel repository.
- `pfQuest/`, `Atlas/`, `AtlasQuest/`, `AtlasLoot/`, `Filoni/`: sorgenti degli altri addon, **in questa cartella**. Non fanno parte della build: di Atlas, AtlasQuest e AtlasLoot servono solo a rigenerare i dati con `tools/estrai_atlas.py`.

**Non modificare mai** i file dentro `dist/`: sono copie e si rigenerano. Modifica `src/` e `data/`.

### Nomi condivisi fra i file

Un solo globale nuovo: **`Grafite`**. Ogni file inizia con `local G = Grafite`, poi importa quello che gli serve e in coda esporta quello che serve agli altri:

```lua
local Print, Round = G.Print, G.Round      -- in testa
G.Print = Print  G.Round = Round           -- in coda
```

Tre regole, tutte imparate sbagliando durante la Fase 1:

- **Si importa solo da un file precedente.** L'import copia il valore, quindi un nome definito in un file successivo vale `nil`. Se serve davvero qualcosa definito dopo (`ShowDungeonMap` sta in `mappa.lua` e serve a `dungeon.lua`), chiamalo come `G.Nome(...)`: la lettura avviene al momento della chiamata, non al caricamento.
- **Lo stato mutabile sta in `Grafite.S`.** `local S = G.S`, poi `S.target`, `S.resolved`, `S.boardCache`, `S.previewDungeon`, `S.samples`, `S.lastReset`. Importarli per valore non funziona: la copia resta ferma al valore iniziale mentre l'originale cambia.
- **Quello che nasce dentro un `do ... end` si esporta dentro quel blocco**, non a fine file, dove non e' piu' visibile. Vedi `zoomIn`/`zoomOut` in `mappa.lua`.

Un import dimenticato **non da' errore in gioco**: il nome diventa una lettura di globale che vale `nil`, e la funzione smette di funzionare in silenzio. Per questo `tools/run_tests.py` registra ogni lettura di globale sconosciuto e la segnala; i nomi legittimi (addon facoltativi, API che il gioco finto non simula) stanno in `ALLOWED_MISSING`.

## Ciclo di lavoro

1. Modifica `src/` o `data/`.
2. `python tools/build.py`: nessun errore di compilazione, 0 funzioni oltre i 32 upvalue, almeno 20 variabili locali libere in ogni file, nessuna funzione creata in un ciclo che usa la variabile del ciclo, e niente che esista solo dal Lua 5.1 in poi (vedi "Regole del client Keldurn"). La build compila con lupa, che e' Lua 5.1: senza questi due controlli il 5.1 accetterebbe cose che il gioco rifiuta.
3. `python tools/run_tests.py`: tutte le prove OK e nessun "import dimenticato". Per una nuova funzione, aggiungi una prova in `tests/` e estendi `tests/mock.lua` con le API che servono. **Le prove verificano con `_check(condizione, "cosa ci si aspetta")`**, non solo stampando: "OK" deve voler dire "risultato giusto", non solo "nessun errore Lua". Fino alla 0.9.8 nessuna prova verificava niente; dalla 0.9.10 lo fanno tutte (160 verifiche). Quando si trasforma una stampa in verifica, **prima si controlla a mano che il valore sia giusto**, non solo che sia quello di oggi: altrimenti si fissa per sempre un errore. Facendolo sono saltate fuori sette parti di prove che da tempo non provavano niente (vedi "Le prove che non provavano niente"), un difetto vero di Grafite (la velocita' dopo un salto) e una lacuna della Fase 3 (le quest disponibili). E la controprova: si reintroduce un difetto e si guarda che la prova lo fermi.
4. Aggiorna `local VERSION` in `src/core.lua` e `## Version` in `src/Grafite.toc` (devono coincidere).
   Se cambi o aggiungi una funzione visibile all'utente, aggiorna **tutti e tre** i README: `README.md` (italiano), `README.en.md`, `README.es.md`.
5. L'utente installa `dist/Grafite.zip` dal sito di Keldurn (AddOns → Install ZIP) e ricarica con Ctrl+Shift+R.

## Regole del client Keldurn (scoperte a nostre spese)

- **Lua 5.0**: massimo **32 upvalue per funzione** (l'errore è "too many upvalues (limit=32)") e massimo **200 variabili locali** nel blocco principale di ogni file (dalla Fase 1 ogni file ha il suo spazio: la build riporta quante ne restano libere).
  - Per far spazio: raccogli le funzioni nuove nella tabella `X` (`X.Nome = function ... end`), oppure chiudile in `do ... end` esportando solo ciò che serve. Dividi le funzioni grandi (vedi la tabella `CMD` dei comandi).
- **Sintassi Lua 5.0**: niente `#`, niente operatore `%` (usa `Mod`), niente `select`, `string.match`, `string.gmatch`, `...` nelle funzioni, niente metodi sulle stringhe (`s:find(...)`: usa `string.find(s, ...)`), niente `math.huge`, `math.fmod`, `table.maxn`, e niente `os`, `io`, `require` (il sandbox di WoW non li ha). Usa `table.getn` e `string.find`. **La build lo controlla** (`lua51_isms` in `tools/build.py`, dalla 0.9.8): compila con lupa, che e' Lua 5.1 e accetterebbe tutto questo.
- **Lua 5.0: la variabile di un ciclo `for` e' una sola per tutto il ciclo.** Nel 5.0 (`lparser.c`, `forbody`) le variabili del ciclo si dichiarano prima del blocco del ciclo: una funzione creata dentro il ciclo e chiamata **dopo** (un `SetScript`, una funzione messa in tabella) non ha la sua copia e vede l'ultimo valore, che per un `for ... in` e' **nil**. Il 5.1 ne crea una per giro, quindi **le prove con lupa non lo vedono**. Visto in gioco nella 0.9.7: i pulsanti Dungeon/Raid/PvP dell'atlante davano `atlante.lua:559: attempt to index a nil value`, e c'era dalla 0.7.0. Rimedio: dentro il ciclo `local b = kb`, e la funzione usa quella. **`tools/build.py` ora lo controlla** (`loop_closures`, sui token dei file di `src/`) e ferma la build; le funzioni passate a `pcall` o `table.sort` girano subito, nello stesso giro, e non vengono segnalate.
- **Una funzione locale si usa solo dopo la sua definizione nel file.** Altrimenti diventa un globale nil e dà errore solo durante il gioco.
- **Nessun nome globale** tranne `GrafiteDB`, `SLASH_GRAFITE1`, `SLASH_GRAFITE2` e `SlashCmdList["GRAFITE"]`. Niente frame con nome. Le prove controllano che non ne compaiano altri.
- **Gestori degli eventi**: Keldurn li chiama sia nello stile 1.12 (globali `event`, `arg1`, `this`) sia come `(self, event, arg1)`. Accetta entrambi (vedi `Arg()` e il gestore in `eventi.lua`). OnUpdate: `elapsed = b or arg1`.
- **Gli errori dentro `pcall` possono comparire comunque a schermo.** Non contare su `pcall` per provare API incerte. Esempio: `GetQuestGreenRange` su Keldurn vuole argomenti diversi; Grafite calcola la formula da sé. Stessa cosa con `GetCVar("rotateMinimap")`: la CVar non esiste e l'errore compare lo stesso (0.9.1).
- **La direzione dello sguardo (`Facing()` in `core.lua`)**. Su Keldurn `GetPlayerFacing` non c'e'. In ordine, Grafite prova:
  1. `GetPlayerFacing`, se un giorno ci fosse;
  2. l'anello della bussola, `MiniMapCompassRing`, solo se e' visibile (cioe' se la minimappa gira). **Non** si chiede la CVar `rotateMinimap`: su Keldurn non esiste e l'errore compare anche da dentro un `pcall` (0.9.1);
  3. **la freccia del giocatore della minimappa**: un **Model senza nome fra i figli di `Minimap`**. Su Keldurn i figli sono **otto `Rotating-MinimapArrow`** (le frecce dei compagni di gruppo, ferme a 0) e la **nona**, `Interface\Minimap\MinimapArrow`, che e' quella giusta. `MinimapArrow()` la cerca col **percorso intero** `interface\minimap\minimaparrow`, come pfQuest, quando serve e non al caricamento (Grafite riaggancia `Minimap` dentro di se'). **Verificato in gioco con la 0.9.7**: `/gf freccia prova` da' `Minimap #9 ... MinimapArrow: GIRA (da 0.04 a 6.16)`;
  4. **il movimento**: `TrackFacing`, chiamata da `Here()`, ogni 0,4 secondi, dopo tre iarde ricava la direzione con la formula di `Compass`; fermo, vale l'ultima presa.
- **Su Keldurn alcune zone hanno una mappa con confini diversi dal 1.12** (Stonetalon: 5982 x 4079 iarde invece di 4883 x 3256; Barrens e Thunder Bluff uguali). Il client mette su quella mappa la posizione del giocatore, le tessere e i filoni di Filoni; i dati del 1.12 (database di pfQuest, AtlasQuest, guide di Atlas) stanno sulla mappa vecchia. Regola: **tutto quello che viene da dati del 1.12 passa da `FromDB(zona, x, y)` in `core.lua` nel punto in cui entra** (nodi in `database.lua`, servizi e filoni in `percorso.lua`, AtlasQuest e guide in `moduli.lua`); quello che viene dal gioco no. `ZoneData` e `World` usano i confini del client. pfQuest non corregge niente (lo ha chiesto l'utente: `database.lua` prende le coordinate come sono, `map.lua` le disegna diritte; per mappe diverse ha solo dati diversi per espansione). Vedi la Fase 4.
- **La freccia non resta sui mostri gia' uccisi (0.9.16).** L'API della 1.12 non dice dove stanno i mostri, e la freccia puntava al punto di comparsa piu' vicino anche dopo l'uccisione, finche' il mostro non ricompariva (visto in gioco dall'utente). In `QuestBoard` (`percorso.lua`) un punto di un obiettivo da uccidere o raccogliere (`Saltabile`: `kind == "objective"`, con un `spawn`, non `talk`) diventa **visto** quando ci arrivi entro `ARRIVO` (20 iarde) o quando uccidi quel mostro entro `UCCISO` (40 iarde; `X.SegnaUcciso` dal gestore di `CHAT_MSG_COMBAT_HOSTILE_DEATH`). Per `RINASCE` (300 secondi, la ricomparsa tipica) vale come se fosse lontano un milione di iarde: si sceglie il piu' vicino fra i non visti, anche in un'altra zona; se sono visti tutti, torna il piu' vicino. Chi da' o chiude le quest e i PNG con cui parlare non si saltano mai. Stato in `S.visti`, per posizione del punto (i dati delle quest si rifanno a ogni giro). Prova: `tests/tvisti.lua`.
- **Un salto non e' una velocita'.** `Speed()` in `percorso.lua` misura dagli ultimi campioni di posizione (stima d'arrivo, consiglio di volo). Dopo una pietra del focolare, un atterraggio o una risurrezione nella stessa zona dava centinaia di iarde al secondo per qualche secondo. Dalla 0.9.10 `TrackSpeed` tratta come un salto ogni spostamento oltre `MAX_SPEED` (50 iarde al secondo: i voli vanno a ~30, la cavalcatura piu' veloce a ~14) e i campioni ripartono da li'.

  Della freccia della minimappa `Facing()` **si fida solo dopo averla vista cambiare valore** almeno una volta: una fonte che da' sempre lo stesso numero non vale niente, e su questo client un'API puo' esserci, non dare errore e restituire sempre lo stesso numero.
  `/gf freccia prova` stampa da dove viene la direzione, elenca i figli di `Minimap` col loro modello e, per cinque secondi mentre il giocatore gira su se stesso, **misura** quali fonti cambiano davvero.
- **Lezioni della freccia (0.9.1-0.9.6), da non ripetere:**
  - **Quello che un altro addon ti prestava puo' essere un suo locale.** pfQuest teneva la freccia in un locale, `minimaparrow`; Grafite lo leggeva come un globale, e spento pfQuest valeva `nil` (0.9.2).
  - **Copia il criterio di ricerca alla lettera, non riassumerlo.** Cercando solo `minimaparrow`, che sta anche dentro `rotating-minimaparrow`, dalla 0.9.2 alla 0.9.5 Grafite prendeva la prima freccia di gruppo, ferma a 0, e si e' costruito tutto un giro di ripieghi su un'idea sbagliata ("il Model non gira"). Il codice di pfQuest era nella cartella: andava copiato, non ricordato. Il gioco finto ha gli otto Model davanti a quello vero, come su Keldurn, e `tests/tdb.lua` lo verifica.
  - **Meglio misurare che indovinare**: la misura di `/gf freccia prova` ha chiuso la questione in un passaggio.
- **"Tu sei qui" sulla mappa grande e' la freccia disegnata da Grafite.** **Celeste** (bianca si perdeva, 0.9.8), 30 pixel; se la direzione non si sa punta a nord ed e' grigia. Sta su un riquadro suo, `meLayer`, a **`pinLayer + 12`**: **i livelli dei segnalini arrivano a `pinLayer + 9`** (`d.level` nella lista dei punti), e con `+8` le icone dei filoni le finivano sopra (0.9.5). **Sulla minimappa agganciata no**: li' c'e' la freccia del gioco. Dalla 0.9.5 alla 0.9.14 su Keldurn non si vedeva e Grafite ne disegnava una sua; nella 0.9.15 l'utente ha visto che la freccia del gioco c'e' di nuovo, e Grafite ha smesso (`not (v.mini and v.docked)` in `DrawDynamic`). Se un giorno sparisse di nuovo, basta togliere quella condizione. **La freccia del gioco c'era sempre, era sotto la mappa** (0.9.18, visto in gioco: si vedeva un attimo all'avvio, poi sfocata sotto le tessere). E' un Model figlio di `Minimap`, e quando `DockMinimap` alza `Minimap` con `SetFrameLevel` i Model figli (freccia del giocatore, frecce del gruppo, ping) **restano al livello di prima**, sotto le tessere e i segnalini di Grafite. `RaiseModels` in `minimappa.lua` li porta sopra `meLayer` all'aggancio, li rialza ogni 5 secondi da `TickMini` se il gioco li rimette giu', e `RestoreModels` li rimette com'erano allo sgancio. Stessa cosa che fa pfQuest con la freccia della mappa del mondo (`SetFrameLevel(255)`).
- **Keldurn non ha tutta l'API della 1.12.** `GameTooltip:GetUnit`, che sulla 1.12 vera c'è, qui manca (0.9.1: errore dieci volte al secondo). Prima di usare un metodo nuovo, controlla che ci sia (`if GameTooltip.GetUnit then`), e prevedi un ripiego. **Il gioco finto non bastava a prenderlo**: restituiva una funzione vuota per qualunque metodo. Adesso c'è `_noMethod` in `tests/mock.lua`: mettici il nome e quel metodo vale `nil` davvero, come sul client.
- **I collegamenti nella chat si mettono con `ChatFrameEditBox:Insert(link)`**, come fanno AtlasLoot e pfQuest. `ChatEdit_InsertLink` e' della 2.x e su Keldurn non c'e': fino alla 0.9.6 lo shift-clic nell'atlante ripiegava sempre su `Print`, e il collegamento finiva stampato in chat, dove si vede ma non si puo' mandare. Se la casella e' chiusa si apre con `ChatFrame_OpenChat("")`. Il gioco finto ora ha `ChatFrameEditBox` e non ha piu' `ChatEdit_InsertLink`.
- **Le statistiche di un oggetto il client le sa solo se l'ha gia' in memoria** (`GetItemInfo(id)` non nil). Per gli altri `GameTooltip:SetHyperlink` da' un tooltip vuoto e intanto chiede l'oggetto al server; la risposta arriva dopo e il tooltip **non** si rifa' da solo. L'atlante (`ItemTip`/`WaitItem`) mostra nome e tipo, e finche' il mouse e' sopra riguarda `GetItemInfo` quattro volte al secondo: appena l'oggetto c'e' rifa' il tooltip vero (0.9.7). AtlasLoot avvisa che sui server di Blizzard la domanda poteva disconnettere; su Keldurn Grafite la faceva gia' a ogni passaggio del mouse dalla 0.7.0 senza disconnessioni. **Verificato in gioco con la 0.9.7**: tooltip con le statistiche nell'atlante, e il collegamento mandato in chat con Maiusc+clic si apre con le statistiche anche per chi lo riceve. Il gioco finto ha `_itemCache`, `_pending` e `_serverReplies()`. **Chiudendo l'atlante le attese si spengono** (`OnHide` della finestra, 0.9.9): il gioco non garantisce l'`OnLeave` di una riga quando la finestra sparisce sotto il mouse, e un'attesa rimasta accesa ripartiva alla riapertura e poteva scrivere sul tooltip di qualcos'altro. Il gioco finto ora chiama `OnShow`/`OnHide` quando un riquadro cambia stato, come quello vero.
- **Non chiamare `Minimap:SetZoom` per capire se sei al chiuso**: insieme allo stesso trucco di pfQuest fa lampeggiare la minimappa nelle città.
- **Non reimpostare texture uguali** a ogni disegno: salva il percorso e chiama `SetTexture` solo quando cambia.
- **Prestazioni**: il client gira nel browser. Limita la frequenza degli aggiornamenti (freccia 20 Hz, pannello 1 Hz, minimappa solo se ti sei spostato di 2 iarde o è cambiato lo zoom) e metti in cache i dati per zona.
- **Pacchetto**: uno ZIP con **una sola cartella e un solo `.toc`**, `## Interface: 11200`.

## Dipendenze

- **Nessuna obbligatoria dalla 0.9.0.** Il database di pfQuest sta dentro Grafite (`data/db_*.lua`, `Grafite.DATI`) e il collegamento registro → obiettivi → coordinate e' riscritto in `src/database.lua`.
  - **pfQuest va spento**: due database insieme vogliono dire il doppio della memoria e due serie di segnalini. Grafite lo dice all'avvio se trova `pfQuest` o `pfDB` fra i globali.
  - Resta da rifare dentro Grafite quello che pfQuest-Keldurn aveva corretto a mano (vedi `pfQuest/README-Keldurn.md`): sono correzioni di **prestazioni e interfaccia**, non di dati. Il limite di frequenza Grafite ce l'ha gia' suo; manca l'indice spaziale della minimappa, se un giorno servira'.
- **Atlas, AtlasQuest e AtlasLoot**: non sono piu' dipendenze. Dalla 0.4.0 (Atlas, AtlasQuest) e dalla 0.5.0 (AtlasLoot) i loro dati stanno dentro Grafite (`Grafite.ATLAS`, `Grafite.AQUEST`, `Grafite.LOOT`, `Images/Maps`). Se l'utente li tiene installati non succede niente: Grafite non legge piu' i loro globali.
- **Facoltativi, solo in lettura** (senza di loro la funzione semplicemente non compare):
  - **Keldurn Sell Price**: `KeldurnSellPriceDB.prices`.
  - **Filoni**: `FiloniDB.nodes`.
- **Addon dell'utente con cui non entrare in conflitto**: aux e Bagshui (niente modifiche ai tooltip degli oggetti), Bartender2, OmniCC, WarHelper, Keldurn Frames/Timers/Desk e gli altri addon di sistema Keldurn. Altri aiuti per le quest con segnalini propri vanno lasciati disattivati.

## Pubblicazione

Grafite è pubblico: repository **`Grafite-Keldurn`** su GitHub, per altri giocatori di Keldurn, non più solo a uso personale.

- **La cartella dell'addon resta `Grafite`**, come il `.toc` e lo ZIP. Il client ricava da quel nome il file dei dati salvati: rinominarla farebbe perdere `GrafiteDB` a chi usa già l'addon. Il nome del repository non c'entra con il nome dell'addon.
- **Versioni**: serie **0.x** finché Grafite non e' confermato funzionare da solo in gioco (dalla 0.9.0 non dipende piu' da pfQuest nel codice). Il **1.0.0** è il traguardo della Fase 3, cioè la prima versione che funziona da sola. Le versioni fino alla 1.4.2 erano private e non contano: si è ripartiti da 0.1.0.
- **Tre README da tenere allineati**: `README.md` (italiano, quello che GitHub mostra), `README.en.md`, `README.es.md`. L'interfaccia dell'addon è solo in italiano, e i due README stranieri lo dicono.
- `CONTRIBUTING.md` è per chi vuole compilare o contribuire; `CLAUDE.md` (questo file) resta il documento interno di lavoro.

## Obiettivo del progetto: Grafite unico, senza dipendenze

Decisione dell'utente: un solo addon che contenga tutto. L'unica dipendenza facoltativa che resta è **Keldurn Sell Price**, solo per leggere i prezzi di vendita.
pfQuest va sostituito: su Keldurn alcune quest hanno punti sbagliati, e i PNG che camminano lungo un percorso spesso non sono segnalati, perché il database ha solo il punto di comparsa.

In questa cartella, accanto a `src/`, ci sono i sorgenti degli altri addon, **solo da consultare**:
- `pfQuest/`: **pfQuest-Keldurn 7.0.1-Keldurn.3**, fork di pfQuest 7.0.1 di shagu, licenza MIT. Contiene le correzioni per Keldurn: `README-Keldurn.md` (elenco), `minimap-index.lua`, `Tests/`.
- `Atlas/` e `AtlasQuest/`: GPL v2 o successiva.
- `AtlasLoot/`: da `Instances/instances.en.lua` viene il bottino dei boss. GPL v2 (vedi "Licenze").
- `Filoni/`: per il formato di `FiloniDB.nodes`.

### Licenze
- **Deciso: GPL-2.0-or-later.** `COPYING` (testo GPL v2), `CREDITS.txt` e la nota di copyright in testa a `core.lua` ci sono già, e il `.toc` dichiara `X-License` e `X-Credits`. Era obbligatorio comunque per la Fase 2, e scegliendola subito non si cambia licenza quando altri hanno già il codice.
- Chi aggiunge codice di terzi aggiorna `CREDITS.txt`: nome reale degli autori (presi dal loro `.toc`, non a memoria), licenza, e cosa Grafite usa di loro.
- I dati di Astrolabe in `data/dati_zone.lua` sono LGPL 2.1 (`src/lgpl.txt`): compatibili con la GPL, ma la nota va tenuta.
- Il database di pfQuest è MIT: tieni la nota di copyright di Shagu.
- **AtlasLoot Enhanced e' GPL v2**, quindi incorporabile. Attenzione: la copia 1.12 che abbiamo **non ha un `COPYING`** e nessuno dei suoi 47 file Lua ha l'intestazione GPL, a differenza di Atlas e AtlasQuest; nemmeno il repository da cui viene (`laytya/Atlas`, forkato da `Lulleh/Atlas`) dichiara una licenza. La licenza risulta dalla pagina del progetto a monte su CurseForge, che indica GNU GPL v2 su tutte le release e in alcune include il testo della licenza. Se un giorno salta fuori una fonte migliore o contraria, va riaperta la questione: e' l'unica licenza del progetto che poggia su una fonte esterna invece che su un file nel pacchetto.

### Fase 1: struttura a più file — **FATTA** (0.2.0)
- Il `.toc` elenca nove file, ognuno con il suo spazio di 200 locali: da 9 locali libere in tutto si è passati a 119-200 per file. Vedi "Struttura" e "Nomi condivisi".
- Un solo globale condiviso, `Grafite`, con `Grafite.S` per lo stato mutabile. Le prove accettano `Grafite` fra i globali nuovi e segnalano gli import dimenticati.
- `tools/build.py` copia i file, controlla i limiti file per file e confronta il `.toc` con l'ordine di caricamento.

### Fase 2, parte interfaccia — **FATTA** (0.3.0)
Due cose che l'utente ha visto provando la 0.2.0:
- **Trasparenza regolabile**: `Fade(f)` in `core.lua` registra i riquadri grandi, `ApplyFade()` li sbiadisce insieme leggendo `DB().alpha` (predefinito 85). Si regola dal pulsante col numero sulla minimappa (clic piu' trasparente, clic destro piu' opaca) o con `/gf trasparenza N`. Vale per il riquadro intero, quindi anche per la minimappa del gioco agganciata dentro.
- **Titolo del pannello che non va a capo**: `SetHead(sinistra, destra)` in `dungeon.lua` mette il conteggio dei boss in un campo suo allineato a destra e accorcia il nome con i puntini se non ci sta. Misura con `P.m`, una FontString nascosta: la larghezza di una scritta che gia' va a capo non direbbe quanto serve.
### Cerchio dorato della minimappa — **CHIUSO** (0.3.1)
`/gf cerchio` in gioco non ha trovato nessun riquadro grande quanto l'anello: la cornice **non e' un riquadro, e' una texture di `Minimap`**. `MinimapCluster:Hide()` non la tocca perche' Grafite riaggancia `Minimap` dentro di se', e le texture seguono il riquadro.
- `HideRing(hide)` in `minimappa.lua` nasconde le texture di `Minimap`, `MinimapBackdrop` e `MinimapCluster` il cui file contiene "border", e i riquadri di `RING_FRAMES` (`MinimapZoomIn`, `MinimapZoomOut`, `MinimapNorthTag`, `MinimapBorderTop`, `MinimapToggleButton`, `MinimapZoneTextButton`). Quei pulsanti sono ancorati al cluster nascosto ma **appesi a `Minimap`**: Grafite se li porta dietro e restano a galleggiare in alto a destra (visto in gioco nella 0.3.1). Di chi era visibile si tiene nota, cosi' lo sgancio rimette solo quelli. La mappa non sparisce: quella la disegna il motore, non una texture. Si chiama all'aggancio e si annulla allo sgancio; `DB().ring` (predefinito `true`) la spegne con `/gf cerchio bordo`.
- Ripiego se un giorno la cornice si chiamasse altrimenti: `/gf cerchio` elenca anche le texture numerate con il loro file, e `/gf cerchio texture N` ne nasconde una, ricordata in `DB().hideRegions`.
- Resta `/gf cerchio nascondi NOME` per i riquadri (`DB().hideFrames`).
- `tests/mock.lua` ha ora `GetRegions`/`GetObjectType`, due texture finte su `Minimap`, i riquadri di Blizzard, e `CreateFrame` registra i riquadri con nome in `_G` come fa il gioco. La prova e' `tests/tcerchio.lua`.

### L'atlante: una finestra a se' — 0.7.0
L'utente voleva "poter aprire la mappa del dungeon e poter guardare i boss e i loot con calma da una finestra senza modificare la minimappa di Grafite". `src/atlante.lua` (760x436, tre colonne: elenco 180, mappa 356, boss/bottino 192) non tocca ne' la minimappa ne' il pannello: si apre, si guarda, si chiude. Prende il posto delle finestre di Atlas e AtlasLoot.
- **I pulsanti della minimappa hanno cambiato mestiere**: clic sinistro apre l'atlante sulla categoria, clic destro fa quello che facevano prima (il dungeon o l'istanza nel pannello, utile mentre si corre). Anche `/gf atlante [nome]`, che cerca il nome in tutte e tre le categorie.
- L'elenco dei dungeon viene da `ATLAS` (`PlayerLimit == "5"`, piu' le due meta' di Blackrock Spire), ordinato per livello minimo: 25 voci, cioe' le ali separate come in Atlas. Raid e PvP vengono da `X.InstanceList`.
- Il pulsante **Quest** gira la colonna di destra dai boss alle quest. Perche' funzionasse anche per i dungeon, `X.InstanceInfo` ora da' una `caption` a tutti: `CAP[chiave] or nome della zona`. Le dieci chiavi che AtlasQuest chiama in un altro modo (`TheDeadmines` → `"Deadmines"`, `SMArmory` → `"SM: Armory"`, ...) stanno in `CAP`; per le altre il nome della zona e' gia' la didascalia giusta. Una didascalia che non esiste da' zero quest, quindi il ripiego non fa danni.
- I campi di battaglia non hanno boss numerati: la colonna di destra mostra la **legenda della mappa** (`info.lines`).
- Il bottino: l'icona, il nome col colore della qualita', la probabilita'. Il tooltip e' quello **vero** del gioco (`GameTooltip:SetHyperlink("item:ID:0:0:0")`), e lo shift-clic mette il collegamento nella casella della chat (`ChatFrameEditBox:Insert`, vedi le regole del client).
- **Ricompense delle quest (0.9.7)**: nella vista Quest un clic su una quest apre le sue ricompense nella colonna di destra, come un clic su un boss apre il bottino; `< Quest` torna all'elenco. Bottino e ricompense passano dalla stessa `ItemRow`/`ItemTip`/`ToChat`, quindi hanno lo stesso tooltip e lo stesso shift-clic. I dati vengono da `AtlasQuest_Items.lua`, che `tools/estrai_atlas.py` ora esegue dopo la localizzazione: `Inst<n>Quest<k>ID<m>` (id), `ITC<m>` (colore), `description<m>` (tipo), `Rewardtext` (la scelta, "Reward: 1 or 2", tradotta in "Ricompensa: 1 o 2"); per l'Orda con `_HORDE` in coda. 581 ricompense su 585 hanno l'id; alle altre quattro lo shift-clic manda il nome fra parentesi. `X.AQ`/`X.AQCap` danno `q.rewards` e `q.rewardText`.
- `tests/mock.lua` ha ora `GameTooltip.SetHyperlink` e `ChatEdit_InsertLink`; la prova e' `tests/tatlante.lua`, che controlla anche che il pannello delle quest resti identico.

### Raid e campi di battaglia — 0.6.0
I 19 dungeon hanno un percorso dei boss scritto a mano in `data/dati_dungeon.lua`. Raid e PvP no, e non lo avranno: `X.InstanceInfo(chiave)` in `moduli.lua` ricava l'elenco dalle **righe numerate della mappa di Atlas** (quelle con tipo PNG e l'id), e da li' vengono nome, livello (da `pfDB`), numero sulla mappa e bottino (`LOOTBOSS[chiave][riga]`, stessa riga).
- `X.InstanceList("raid"|"pvp")` legge due elenchi scritti a mano in `moduli.lua`: 10 raid (compresi i tre boss del mondo) e 4 voci PvP. Scritti a mano e non dedotti da `PlayerLimit` perche' LBRS e UBRS risultano da 10 e sono gia' nei dungeon, e i campi di battaglia non si distinguono dai raid.
- `CAP` traduce la chiave della mappa nella didascalia con cui AtlasQuest chiama l'istanza (`MoltenCore` → `"Molten Core"`), e `X.AQCap(didascalia)` ne prende le quest. Warsong Gulch non ne ha nemmeno in AtlasQuest ("No Quests"): il pannello scrive "nessuna", ed e' giusto cosi'.
- I campi di battaglia non hanno boss numerati: il pannello mostra la **legenda della mappa** (`inst.lines`) al posto dell'elenco.
- `AtlasEntries(nome)` accetta ora anche una chiave di `ATLAS`: cosi' `ShowDungeonMap("MoltenCore")` e la legenda funzionano senza altro codice. `MapTitle` usa `X.InstanceInfo` per scrivere "Molten Core" invece di "MoltenCore".
- Interfaccia: **seconda riga di pulsanti sulla minimappa** (`M.tools2`: Dungeon, Raid, PvP; clic apre, clic destro scorre). Rimpiazza i pulsanti di Atlas e AtlasLoot che l'utente aveva perso spegnendo quegli addon. Anche `/gf raid [nome]` e `/gf pvp [nome]`. Se aggiungi una riga di pulsanti, ricordati di `mini:SetHeight` in `LayoutButtons`.
- Il bottino dei boss del mondo sta in tabelle a parte di AtlasLoot (`AtlasLootWBBossButtons`, `AtlasLootWBItems`): l'estrattore le unisce alle altre.

### Fase 2: incorporare Atlas e AtlasQuest — **FATTA** (0.4.0)
- `tools/estrai_atlas.py` esegue `Atlas/AtlasMaps.lua` in lupa con `AceLibrary` finta: le librerie Babble e AceLocale diventano tabelle che restituiscono la chiave, e le chiavi **sono gia' l'inglese**. Poi serializza in `data/dati_atlas.lua` (115 voci, 206 KB) con le chiavi in ordine alfabetico, cosi' due estrazioni di seguito danno lo stesso file. Stessa cosa per i globali `Inst...` di `AtlasQuest/Locale/localization.en.lua` e, dalla 0.9.7, di `AtlasQuest_Items.lua` (le ricompense) in `data/dati_aquest.lua` (6817 variabili, 455 KB), e copia le 115 immagini in `Images/Maps` (28 MB; nello ZIP diventano 16 MB).
- Chi li leggeva da fuori ora li legge da dentro: `AtlasEntries` e `DungeonInfo` in `dungeon.lua`, `DrawDungeon` e la legenda in `mappa.lua`, `X.Guides` e `X.AQ` in `moduli.lua` (dove `Glob(nome)` e' diventata `AQV(nome)`, una lettura di `AQUEST`). Il percorso delle immagini e' `Interface\\AddOns\\Grafite\\Images\\Maps\\<chiave>`.
- `build.py` copia la cartella `Images` tale e quale (lista `TREES`).
- **Le guide di livellamento sono solo dell'Orda**: Atlas non ne ha per l'Alleanza (60 voci "Leveling Guide", tutte Orda/Tauren/Troll-Orco/Non morto). Il messaggio quando manca lo dice.
- **AtlasLoot entra nella 0.5.0**: `Grafite.LOOTBOSS[chiave della mappa][riga]` da' la chiave del bottino, `Grafite.LOOT[chiave]` l'elenco `{ id, nome con =qN=, probabilita', icona }`. Di ogni oggetto Grafite usa solo questi quattro campi: il quarto campo di AtlasLoot (`=ds=#s9#...`) e' una sigla che solo AtlasLoot sa tradurre, e non viene portata. Le righe separatrici (id 0) si buttano in fase di estrazione. 382 tabelle, 3021 oggetti, 196 KB (dalla 0.6.0, coi boss del mondo: 390 tabelle, 3121 oggetti, 203 KB).
- Gli indici di `LOOTBOSS` sono le righe della mappa di Atlas, le stesse di `ATLAS`: verificato riga per riga su Wailing Caverns. In Blackfathom Deeps il bottino di Baron Aquanis sta sulla riga della Fathom Stone invece che sulla sua: e' cosi' anche in AtlasLoot, non e' colpa dell'estrazione.
- Le prove girano sui dati veri: `tests/mock.lua` non ha piu' `AtlasMaps` ne' `Inst...` finti, e `tests/tdati.lua` controlla che i conti tornino (115 mappe, 7 quest a Wailing Caverns, 54 sezioni di guida per un Tauren).

### Fase 3: database proprio (al posto di pfQuest) — **FATTA** (0.9.0)
**7,2 MB di dati** in `data/db_*.lua` dentro `Grafite.DATI`, estratti da `pfQuest/db` con `tools/estrai_db.py` (contro gli 11 MB di pfQuest: solo inglese, senza le descrizioni lunghe delle quest e senza la colonna del respawn). Chiavi corte perche' restano in memoria tutto il tempo: `c` posizioni `{x, y, zona}`, `l` livello, `f` fazione; nelle quest `s` chi la da', `e` chi la chiude, `o` obiettivi, `m` livello minimo, `r` e `c` le maschere di razza e classe.
- **`src/database.lua`** e' il motore, cioe' quello che faceva `pfDatabase` di pfQuest:
  - **registro → id della quest**: per titolo, e quando due quest si chiamano uguale si sceglie col livello, le maschere di razza e classe e soprattutto **i nomi degli obiettivi** che il registro mostra. pfQuest confrontava le descrizioni lunghe con la distanza di Levenshtein; questo e' piu' preciso e permette di non portarsi dietro 2 MB di testo. Prova: tre quest si chiamano "Rite of Vision" e si becca la 771 dal nome "Well Stone".
  - **obiettivi → coordinate**: PNG, oggetti del mondo, oggetti da raccogliere (passando da chi li lascia, `refloot` compreso, e dai mercanti), oggetti richiesti (`itemreq`), areatrigger, zone. Gli obiettivi gia' fatti spariscono dalla mappa, e a quest finita restano solo i punti di chi la chiude.
  - **nodi ricalcolati solo quando il registro cambia** (`InvalidateDB` su `QUEST_LOG_UPDATE`, `QUEST_ACCEPTED`, `QUEST_FINISHED`, `UNIT_QUEST_LOG_CHANGED`), non a ogni giro.
  - **indici nome → id** costruiti una volta sola: pfQuest scorreva diecimila nomi per ogni obiettivo.
  - niente libreria `bit` (in Lua 5.0 non c'e'): per sapere se un bit di razza o classe e' acceso basta una divisione.
- **Segnalini dentro il cerchio della minimappa**: li disegnava pfQuest e Grafite li saltava apposta. Adesso li disegna Grafite (`pinLayer` sta sopra `Minimap`, livello +6 contro +2), e dentro il cerchio entra anche il percorso.
- **Raggruppamento dei segnalini**: un mostro comune ha 150 punti di comparsa e il limite e' `MAX_PINS` 400. I **dati restano interi** (freccia e percorso usano i nodi, uno per posizione, e devono essere esatti); a raggruppare pensa `PinData` in `mappa.lua`, con una casella di `CLUSTER` = 2,5% della zona. Nel Barrens 331 punti diventano un centinaio di segnalini, col numero di punti nel tooltip.
- **Tooltip dei mostri** (`X.TipScan` in `moduli.lua`): quali quest lo vogliono e a che punto sei. Il client 1.12 non ha `HookScript`, quindi si guarda il tooltip mentre e' aperto, dieci volte al secondo, e si scrive solo quando cambia. Si tocca **solo** il tooltip di un'unita': quelli degli oggetti restano ad aux e Bagshui. Per sapere di chi e' il tooltip, `X.TipUnit` prova `GameTooltip:GetUnit()` e, siccome su Keldurn non c'e' (0.9.1), ripiega sull'unita' sotto il mouse (`UnitName("mouseover")`); quale dei due funziona si prova una volta sola.
- **Compatibilita' che dava pfQuest**: `GetQuestLogTitle` (il riguardo per CTMod), `GetPlayerFacing` col ripiego sulla freccia della minimappa, `GetDifficultyColor`. Il percorso delle immagini e' `Interface\AddOns\Grafite\Images\pf\`.
- Le prove girano **sul database vero**: `tests/mock.lua` non ha piu' `pfDB` ne' `pfMap` finti e i nomi delle quest del registro finto sono quelli veri di WoW. La prova e' `tests/tdb.lua`.
- **LACUNA APERTA: le quest disponibili non sono state portate.** Prima della Fase 3 i datori di quest (lo strato **Nuove** della mappa e `/gf nuove`) arrivavano da pfQuest, che metteva sulla mappa le quest che puoi prendere. `src/database.lua` costruisce solo obiettivi e consegne del registro: nessun nodo di tipo `"giver"`, anche se il commento sui nodi lo nomina. Dalla 0.9.0 lo strato Nuove e' vuoto (l'unico segnalino che mostra e' il bersaglio della freccia) e `/gf nuove` risponde sempre "nessuna nuova quest". Scoperto nella 0.9.10 sistemando le prove, che si limitavano a stampare quel messaggio.
  Per rifarlo come pfQuest (`pfDatabase:QuestFilter` in `pfQuest/database.lua`) servono: i campi `pre` (quest precedenti), `skill` ed `event` nell'estrazione di `db_quest.lua`, che oggi non ci sono; e uno **storico delle quest completate** in `GrafiteDB`, perche' la 1.12 non ha un'API per chiederlo al server: pfQuest segnava come completata una quest quando spariva dal registro senza essere abbandonata. Conseguenza da far sapere all'utente: le quest fatte prima che Grafite cominci a ricordare comparirebbero come nuove. **Decisione dell'utente**, da prendere prima di scrivere codice.

### Buff e malus sotto la finestra — 0.9.0
La finestra di Grafite sta in alto a destra, dove il gioco mette buff e malus, e li copriva. `/gf buff` li prende in mano: cerca i riquadri **per prefisso** (`BuffButton`, `DebuffButton`, `TempEnchant`, da 0 a 32) perche' quanti sono e come si chiamano cambia da client a client, si ricorda dove stavano e li rimette in righe da otto sotto `mini`. Il gioco li riposiziona a ogni cambio di aura, quindi la cosa si rifa' due volte al secondo. `/gf buff off` li rimette dove stavano. Le prove cercano nomi che non esistono: i tre prefissi stanno in `ALLOWED_PREFIX`.

### Fase 4: correzioni per Keldurn (il motivo del progetto)
Il database generico non corrisponde sempre a Keldurn. Due fonti di correzione:

**Primo passo fatto: le misure (0.9.11).** L'utente ha visto la freccia indicare Ziz Fizziks (Stonetalon) a 46 iarde NO mentre ci stava davanti, e capita in altre zone. Verificato fuori dal gioco che il problema non sta in Grafite: il punto del database (59.0, 62.6) e' identico a quello del file originale di pfQuest; le dimensioni delle zone coincidono fra Astrolabe e pfQuest; il calcolo delle distanze, rifatto a mano sui numeri di uno screenshot, torna all'iarda (303 contro 301 mostrate). Wowhead dice che Ziz Fizziks a Stonetalon ha "(2)" posizioni, pfQuest una sola.
Restano due ipotesi molto diverse: scarti **sparsi** (PNG messi altrove su Keldurn, da imparare uno per uno) o **sistematici per zona** (la mappa del client di Keldurn proiettata diversamente: si correggono tutti con una calibrazione per zona). Per distinguerle, `X.Misura` in `moduli.lua`: a ogni dialogo con un PNG (`GOSSIP_SHOW`, `QUEST_GREETING`, `QUEST_DETAIL`, `QUEST_PROGRESS`, `QUEST_COMPLETE`, `MERCHANT_SHOW`, `TRAINER_SHOW`, `BANKFRAME_OPENED`, `TAXIMAP_OPENED`) salva in `GrafiteDB.misure` la tua posizione accanto al punto del database piu' vicino con quel nome, e avvisa una volta sola per PNG se lo scarto supera 10 iarde. `/gf misure` da' per ogni zona lo scarto medio e lo **spostamento comune** (la media dei vettori): se e' grande quasi quanto lo scarto medio, le misure puntano tutte dalla stessa parte ed e' sistematico. Per ora **si misura soltanto, non si corregge niente**: la correzione si sceglie guardando le misure vere.

**Secondo passo fatto: la correzione per zona (0.9.12).** Le misure dell'utente: Barrens e Thunder Bluff coincidono col database; a **Stonetalon** dieci PNG (Sun Rock Retreat e Windshear Crag) stavano 41-167 iarde lontano, e **una sola trasformazione per asse** (reale = 0.816 x database + 11.46; 0.798 x database + 13.82) li porta tutti a 1-10 iarde. Stesso fattore sui due assi: sul client di Keldurn la mappa di Stonetalon copre un'area piu' grande del 25% circa. Non sono PNG spostati uno per uno.
- `MAPFIX` in `core.lua`: i confini della mappa del client per le zone diverse, `{ larghezza, altezza, x0, y0 }` in iarde come `WORLD`. Stonetalon c'e' gia'. `MapFix(zona)` preferisce quella imparata (`GrafiteDB.mapfix`).
- `X.Calibra(zona)` in `moduli.lua` la ricava dalle misure, e `X.Misura` la ricalcola dopo ogni misura: retta dei minimi quadrati per asse; almeno 4 PNG sparsi per almeno il 4% della zona su ogni asse; scala tra 0.5 e 2 e uguale sui due assi entro 0.1; serve solo se lo scarto mediano prima e' almeno 20 iarde e dopo al massimo 12. Si annuncia solo la prima correzione di una zona; gli aggiornamenti successivi sono silenziosi. Quando cambia, `X.MapsChanged()` svuota tutte le cache con coordinate (zone, punti, nodi, segnalini, AtlasQuest, guide).
- **PNG che camminano**: quando gli parli stanno dove li hai fermati, non nel punto di comparsa. Si scarta **una misura alla volta, la peggiore**, finche' tutte stanno entro 20 iarde dalla retta: scartarle tutte insieme non funziona, perche' un PNG fermato a centinaia di iarde tira la prima retta dalla sua parte e si porta via anche i PNG buoni (successo nella prova). E se a restare e' meno del 60% delle misure, la zona non si calibra.
- `/gf misure` ricalcola gli scarti con la correzione in vigore e dice se la zona ne ha una (di Grafite o imparata); `/gf misure azzera` cancella misure e correzioni imparate, non quelle di Grafite.
- Prova: `tests/tcalibra.lua` (le dieci misure vere di Stonetalon; una zona, Ashenvale, imparata da PNG spostati apposta, con due PNG che camminano, uno lontanissimo e uno a ~40 iarde; troppe misure fuori posto; il Barrens che non si calibra). Controprova: cinque difetti reintrodotti, tutti fermati.
- **Controllo incrociato con un altro database della 1.12, chiesto dall'utente.** Sui 1162 PNG delle quest in comune coincide col nostro (mediana 1.2 iarde, 96% entro 5): stessa fonte, stessa mappa del 1.12. A Stonetalon i dieci PNG misurati sono identici fino al decimo, quindi lo spostamento di Stonetalon e' del client di Keldurn, non del database. Dove i due database non vanno d'accordo (~2% oltre 20 iarde) sono quasi tutti **PNG che camminano** (Cork Gizelton, Morin Cloudstalker, Watcher Backus, Bluff Runner Windstrider): ognuno ha fotografato un punto diverso del giro.
- **PNG che si spostano (0.9.13), idea dell'utente**: un PNG si sposta se il database di Grafite gli da' **un solo punto di comparsa** ma e' stato visto **in posti distanti** (avvistamenti frequenti, a piu' di 30 iarde, o in due zone): un PNG unico visto in posti diversi puo' solo essersi mosso. 185 PNG, in `data/db_cammina.lua`. Provata sui casi noti: segna Cork Gizelton, Watcher Backus, Gordo, Lizzarik, Nikova Raskol, Somnus, i rari a comparsa variabile; non segna nessuno dei dieci PNG misurati a Stonetalon, ne' Gazrog, Nalpak, Devrak. Con una soglia piu' bassa i segnati sarebbero 265, ma entrava anche Thrall, che sta fermo: gli avvistamenti rari sono rumore. Meglio non segnare un PNG che si sposta (lo scarta comunque il calcolo della correzione, o lo impara Grafite) che segnarne uno fermo.
  Grafite lo usa cosi': `X.Calibra` non usa le misure dei PNG che si spostano; `X.Misura` non fa l'avviso "non e' dove dice il database" per loro; `NodeDesc` e `PointSub` (tooltip e freccia) aggiungono "(si sposta)"; `/gf misure` li elenca col segno e li tiene fuori dalle medie. E **lo impara da solo**: lo stesso PNG misurato in due posti lontani piu' di 20 iarde finisce in `GrafiteDB.cammina` (copre anche quelli che l'elenco non ha, come Bluff Runner Windstrider).
- **Terzo passo fatto: le quest che il database non ha (0.9.17).** Keldurn aggiunge quest sue (Trader's Misfortune, A Profitable Acquisition, Horde Defender's Axe, Pest Control, con mostri che non esistono nel 1.12 come Deepmoss Lurker): non sono in nessun database, e la freccia non sapeva dove mandarti. L'utente pensava fosse colpa del grigio (sono di livello basso): non lo era, Verog the Dervish e' grigia e ha la distanza. Grafite le impara mentre le fai, in `GrafiteDB.learned.quests[titolo]` (`moduli.lua`, blocco "Imparare le quest"):
  - **chi la da'**: al `QUEST_DETAIL` si tiene da parte titolo (`GetTitleText`), PNG (`UnitName("npc")`) e posizione; quando la quest entra nel registro e' lui (`X.ImparaOfferta`, `X.ImparaRegistro`);
  - **chi la chiude**: al `QUEST_PROGRESS` e al `QUEST_COMPLETE` (`X.ImparaConsegna`);
  - **gli obiettivi**: ogni volta che un contatore sale sei nel posto giusto, e la tua posizione diventa un punto dell'obiettivo (al massimo 30 per obiettivo). Anche l'ultimo pezzo conta.
  - `AddLearned` in `database.lua` ne fa i nodi, **solo per le quest che il database non conosce**: obiettivi non ancora fatti, oppure, a quest finita, chi la chiude (o, se non si sa ancora, chi l'ha data: "consegna probabilmente a"). Le posizioni vengono dal giocatore, quindi niente `FromDB`. I punti imparati sono saltabili come gli altri (punti gia' visti).
  - Senza niente di imparato il pannello scrive "da imparare" e lo spiega nel tooltip, e la freccia, se la segui, dice "non e' nel database: Grafite la impara mentre la fai" (`S.resolved.nota`) invece di sparire. `q.ignota` in `QuestBoard`.
  - `/gf impara` elenca le quest imparate, `/gf impara cancella <titolo>` ne dimentica una.
  - Le quest gia' accettate prima della 0.9.17 non sanno chi te le ha date: per quelle si parte dagli obiettivi.
  - Prova: `tests/timpara.lua`. Controprova: sei difetti reintrodotti, tutti fermati. La prova ha preso anche un `Print` non importato nel blocco nuovo, che in gioco avrebbe dato errore al primo `/gf impara`.
- Restano della Fase 4: i **PNG che camminano** veri e propri (seguirli con gli avvistamenti, vedi sotto), i PNG che su Keldurn stanno davvero altrove (imparati uno per uno), e il radar.

1. **Apprendimento in gioco**, salvato in `GrafiteDB.learned`:
   - **PNG delle quest**: quando si apre un dialogo con un PNG (`GOSSIP_SHOW`, `QUEST_DETAIL`, `QUEST_PROGRESS`, `QUEST_COMPLETE`, `MERCHANT_SHOW`), sei a portata di interazione. La tua posizione in quel momento è quella del PNG, con un errore di pochi metri. Salva nome, zona e coordinate.
   - **Mostri degli obiettivi**: alla loro morte (`CHAT_MSG_COMBAT_HOSTILE_DEATH`, con il nome tra gli obiettivi del registro) salva la tua posizione, perché li hai appena combattuti da vicino.
   - **PNG che camminano**: quando il PNG è bersaglio o sotto il mouse e `CheckInteractDistance(unit, 4)` è vero (circa 28 iarde), salva un avvistamento con l'ora. Più avvistamenti formano il **percorso**: disegnalo sulla mappa e punta la freccia all'avvistamento più recente o al punto del percorso più vicino.
   - Quando ci sono dati appresi, prevalgono su quelli del database. Prevedi un comando per cancellare un punto sbagliato.
2. **Radar dei PNG cercati** (l'addon è per il server Keldurn normale: niente accesso al database del server).
   - L'API 1.12 non dà la posizione di PNG e mostri. Neanche i puntini di Find Minerals sono leggibili: li disegna il motore del gioco.
   - Trucco possibile: fuori combattimento e senza bersaglio, ogni pochi secondi `TargetByName(nome, true)` con i nomi dei PNG e mostri degli obiettivi attivi. Se il bersaglio esiste ed è quello giusto, il PNG è nei paraggi. Distanza a fasce con `CheckInteractDistance`: 10, 11 o 28 iarde. Poi `ClearTarget()` (o `TargetLastTarget()` se c'era un bersaglio).
   - Quando è entro 10-11 iarde, salva la posizione del giocatore come avvistamento (vedi punto 1).
   - Non toccare **mai** il bersaglio in combattimento o mentre l'utente ne ha uno scelto da sé.
   - **Prima** verifica in gioco che `TargetByName` funzioni sul client di Keldurn e fino a che distanza.
   - Filoni: quando l'utente passa il mouse su un puntino della minimappa (il tooltip mostra "Copper Vein"…), la posizione del cursore rispetto al centro della minimappa, con la scala in iarde, dà la **posizione vera del filone** e non quella del giocatore.

### Ordine consigliato
Fatte la 1, la 2 e la 3. **Resta la Fase 4**, che e' il motivo del progetto.
Ogni fase finisce con uno ZIP che l'utente prova in gioco.

### Versione
La **0.9.0** e' la Fase 3 finita nel codice. Diventa **1.0.0** appena l'utente conferma che in gioco funziona senza pfQuest: 1.0.0 vuol dire "funziona da sola", e prometterlo prima della prova sul campo sarebbe avventato.

## Prova in gioco

Le prove simulate non vedono il client vero. Dopo ogni versione, chiedi all'utente uno screenshot delle parti toccate e degli eventuali errori, con il numero di riga.

### Le prove che non provavano niente (trovate nella 0.9.10)

Finche' le prove stampavano soltanto, una parte che smetteva di provare qualcosa non se ne accorgeva nessuno. Le sette trovate, da tenere a mente come tipi di errore:

- **Riquadro cercato per una misura che cambia** (`t13`): i pulsanti degli strati cercati larghi 66, diventati 62; la prova non ne trovava nessuno e non spegneva niente. Si cercano per qualcosa di stabile (il tooltip).
- **Nome che i dati non usano piu'** (`t13`): la didascalia cercava un segnalino "Plainstrider", che dalla Fase 3 si chiama "Greater Plainstrider"; non ne trovava, e stampava una riga vuota.
- **Scenario impossibile nel gioco vero** (`t14`): pietra del focolare in ricarica "da 600 secondi" con l'orologio finto a ~250, cioe' un inizio negativo; Grafite lo scartava giustamente.
- **Scenario che non esercita niente** (`t14`): il percorso guardato da un punto dove i tre punti sono vicini, un puntino solo.
- **Scenario legato ai dati di prima** (`t14`, `tfly`): il consiglio di volo contava su un punto di pfQuest in Mulgore; col nostro database e' sotto la soglia. Il bersaglio si fissa a mano.
- **Riga del pannello letta prima di un ridisegno** (`t15`): dopo un clic le righe scorrono; il clic dopo finiva sulla riga sbagliata. Si rilegge il pannello prima di ogni clic.
- **Prova fuori dalle suite** (`t12`): c'era dal primo commit e non girava mai.
- In piu', un errore del **gioco finto**: Thunder Bluff aveva coordinate di zona inventate e il suo volo cadeva fuori da Mulgore. Il gioco finto ora prende le posizioni dalle zone vere di Grafite.
