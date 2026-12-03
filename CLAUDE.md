# Grafite: istruzioni per Claude Code

Grafite è un addon in stile Carbonite per **WoW 1.12.1 sul server Keldurn**: minimappa integrata, mappa grande, percorso quest con freccia, guida di livellamento, pannello dungeon, filoni e bottino all'ora.
Rispondi all'utente in italiano.

## Struttura

- `src/src_part1.lua` … `src_part6.lua` (più `src_part3b.lua`): i sorgenti, in quest'ordine:
  - 1: utilità, dati salvati, zone e posizione, registro quest
  - 2: punti di zona, percorso, bersaglio, freccia
  - 3: dungeon, pulsanti, pannello
  - 3b: moduli in `X` (guida, AtlasQuest, AtlasLoot, voli, percorso, bottino)
  - 4: segnalini, viste mappa, mappa grande
  - 5: minimappa, aggancio, riga informazioni
  - 6: eventi, comandi `/gf`
- `data/world.lua`: posizione delle zone sul continente (dati di Astrolabe, LGPL 2.1, vedi `src/lgpl.txt`).
- `data/dungeons.lua`: i boss in ordine di percorso.
- `tools/build.py`: unisce tutto in `dist/Grafite/Grafite.lua`, controlla i limiti e crea `dist/Grafite.zip`.
- `tools/run_tests.py`: prove in un ambiente di gioco finto (`tests/mock.lua`).
- `tools/upvals.py`: conta gli upvalue di ogni funzione.
- `pfQuest/`, `Atlas/`, `AtlasQuest/`, `AtlasLoot/`, `Filoni/`: sorgenti degli altri addon, **in questa cartella**, solo da consultare (vedi "Obiettivo del progetto"). Non fanno parte della build.

**Non modificare mai** `dist/Grafite/Grafite.lua` a mano: si rigenera. Modifica i file in `src/` e `data/`.

## Ciclo di lavoro

1. Modifica `src/` o `data/`.
2. `python tools/build.py`: deve dire 0 funzioni oltre il limite e almeno 5 variabili principali libere.
3. `python tools/run_tests.py`: tutte le prove OK. Per una nuova funzione, aggiungi una prova in `tests/` e estendi `tests/mock.lua` con le API che servono.
4. Aggiorna `local VERSION` in `src/src_part1.lua` e `## Version` in `src/Grafite.toc` (devono coincidere).
   Se cambi o aggiungi una funzione visibile all'utente, aggiorna **tutti e tre** i README: `README.md` (italiano), `README.en.md`, `README.es.md`.
5. L'utente installa `dist/Grafite.zip` dal sito di Keldurn (AddOns → Install ZIP) e ricarica con Ctrl+Shift+R.

## Regole del client Keldurn (scoperte a nostre spese)

- **Lua 5.0**: massimo **32 upvalue per funzione** (l'errore è "too many upvalues (limit=32)") e massimo **200 variabili locali** nel blocco principale del file.
  - Per far spazio: raccogli le funzioni nuove nella tabella `X` (`X.Nome = function ... end`), oppure chiudile in `do ... end` esportando solo ciò che serve. Dividi le funzioni grandi (vedi la tabella `CMD` dei comandi).
- **Sintassi Lua 5.0**: niente `#`, niente operatore `%` (usa `Mod`), niente `select`, `string.match`, `string.gmatch`, `...` nelle funzioni. Usa `table.getn` e `string.find`.
- **Una funzione locale si usa solo dopo la sua definizione nel file.** Altrimenti diventa un globale nil e dà errore solo durante il gioco.
- **Nessun nome globale** tranne `GrafiteDB`, `SLASH_GRAFITE1`, `SLASH_GRAFITE2` e `SlashCmdList["GRAFITE"]`. Niente frame con nome. Le prove controllano che non ne compaiano altri.
- **Gestori degli eventi**: Keldurn li chiama sia nello stile 1.12 (globali `event`, `arg1`, `this`) sia come `(self, event, arg1)`. Accetta entrambi (vedi `Arg()` e il gestore in `src_part6.lua`). OnUpdate: `elapsed = b or arg1`.
- **Gli errori dentro `pcall` possono comparire comunque a schermo.** Non contare su `pcall` per provare API incerte. Esempio: `GetQuestGreenRange` su Keldurn vuole argomenti diversi; Grafite calcola la formula da sé.
- **Non chiamare `Minimap:SetZoom` per capire se sei al chiuso**: insieme allo stesso trucco di pfQuest fa lampeggiare la minimappa nelle città.
- **Non reimpostare texture uguali** a ogni disegno: salva il percorso e chiama `SetTexture` solo quando cambia.
- **Prestazioni**: il client gira nel browser. Limita la frequenza degli aggiornamenti (freccia 20 Hz, pannello 1 Hz, minimappa solo se ti sei spostato di 2 iarde o è cambiato lo zoom) e metti in cache i dati per zona.
- **Pacchetto**: uno ZIP con **una sola cartella e un solo `.toc`**, `## Interface: 11200`.

## Dipendenze

- **pfQuest-Keldurn**: obbligatorio oggi. Grafite legge `pfDB` (database) e `pfMap.nodes["PFQUEST"]` (punti delle quest del registro).
  - Per rendere Grafite indipendente: copiare il database (licenza MIT, tenere il copyright di Shagu, solo enUS ≈ 11 MB) e riscrivere il collegamento registro → obiettivi → coordinate. Rifare anche le correzioni di pfQuest-Keldurn, elencate in `pfQuest/README-Keldurn.md`.
  - Grafite e pfQuest non devono restare attivi insieme con due database.
- **Facoltativi, solo in lettura** (senza di loro la funzione semplicemente non compare):
  - **Atlas**: `AtlasMaps`, cioè mappe dei dungeon e guide di livellamento.
  - **AtlasQuest**: globali `InstNQuestK_HORDE...`.
  - **AtlasLoot Enhanced**: `AtlasLoot_Data["AtlasLootItems"]`, `AtlasLootBossButtons`.
  - **Keldurn Sell Price**: `KeldurnSellPriceDB.prices`.
  - **Filoni**: `FiloniDB.nodes`.
- **Addon dell'utente con cui non entrare in conflitto**: aux e Bagshui (niente modifiche ai tooltip degli oggetti), Bartender2, OmniCC, WarHelper, Keldurn Frames/Timers/Desk e gli altri addon di sistema Keldurn. Questie va lasciato disattivato.

## Pubblicazione

Grafite è pubblico: repository **`Grafite-Keldurn`** su GitHub, per altri giocatori di Keldurn, non più solo a uso personale.

- **La cartella dell'addon resta `Grafite`**, come il `.toc` e lo ZIP. Il client ricava da quel nome il file dei dati salvati: rinominarla farebbe perdere `GrafiteDB` a chi usa già l'addon. Il nome del repository non c'entra con il nome dell'addon.
- **Versioni**: serie **0.x** finché Grafite dipende da pfQuest. Il **1.0.0** è il traguardo della Fase 3, cioè la prima versione che funziona da sola. Le versioni fino alla 1.4.2 erano private e non contano: si è ripartiti da 0.1.0.
- **Tre README da tenere allineati**: `README.md` (italiano, quello che GitHub mostra), `README.en.md`, `README.es.md`. L'interfaccia dell'addon è solo in italiano, e i due README stranieri lo dicono.
- `CONTRIBUTING.md` è per chi vuole compilare o contribuire; `CLAUDE.md` (questo file) resta il documento interno di lavoro.

## Obiettivo del progetto: Grafite unico, senza dipendenze

Decisione dell'utente: un solo addon che contenga tutto. L'unica dipendenza facoltativa che resta è **Keldurn Sell Price**, solo per leggere i prezzi di vendita.
pfQuest va sostituito: su Keldurn alcune quest hanno punti sbagliati, e i PNG che camminano lungo un percorso spesso non sono segnalati, perché il database ha solo il punto di comparsa.

In questa cartella, accanto a `src/`, ci sono i sorgenti degli altri addon, **solo da consultare**:
- `pfQuest/`: **pfQuest-Keldurn 7.0.1-Keldurn.3**, fork di pfQuest 7.0.1 di shagu, licenza MIT. Contiene le correzioni per Keldurn: `README-Keldurn.md` (elenco), `minimap-index.lua`, `Tests/`.
- `Atlas/` e `AtlasQuest/`: GPL v2 o successiva.
- `AtlasLoot/`: solo per capire come legge i dati. Licenza non dichiarata, **non incorporare** (vedi "Licenze").
- `Filoni/`: per il formato di `FiloniDB.nodes`.

### Licenze
- **Deciso: GPL-2.0-or-later.** `COPYING` (testo GPL v2), `CREDITS.txt` e la nota di copyright in testa a `src_part1.lua` ci sono già, e il `.toc` dichiara `X-License` e `X-Credits`. Era obbligatorio comunque per la Fase 2, e scegliendola subito non si cambia licenza quando altri hanno già il codice.
- Chi aggiunge codice di terzi aggiorna `CREDITS.txt`: nome reale degli autori (presi dal loro `.toc`, non a memoria), licenza, e cosa Grafite usa di loro.
- I dati di Astrolabe in `data/world.lua` sono LGPL 2.1 (`src/lgpl.txt`): compatibili con la GPL, ma la nota va tenuta.
- Il database di pfQuest è MIT: tieni la nota di copyright di Shagu.
- **AtlasLoot non va incorporato**: i suoi autori non hanno dichiarato una licenza. Per i drop usa il database di pfQuest (`items` → `U`), che è già in Grafite.

### Fase 1: struttura a più file
- Il `.toc` elenca più file. Ogni file è sotto i 200 locali e ogni funzione sotto i 32 upvalue.
- Un **solo globale condiviso**, `Grafite`, come spazio dei nomi tra i file (oltre a `GrafiteDB` e ai comandi). Aggiorna di conseguenza le prove dei globali in `tools/run_tests.py`.
- Adatta `tools/build.py` per copiare più file e i dati in `dist/Grafite/`.

### Fase 2: incorporare Atlas e AtlasQuest
- Copia le immagini delle mappe dei dungeon e delle guide (`Images/Maps`, circa 29 MB) e i dati `AtlasMaps`. Solo inglese.
- Rinomina le tabelle globali dentro lo spazio `Grafite`, così non entrano in conflitto se l'utente tiene installato anche Atlas.
- AtlasQuest: solo le variabili inglesi delle quest Horde e Alliance, convertite in una tabella.
- Le funzioni di Grafite che oggi leggono `AtlasMaps` e `InstN...` devono leggere i dati interni.

### Fase 3: database proprio (al posto di pfQuest)
- Parti dal database di pfQuest in inglese: `pfQuest/db/*.lua` più `pfQuest/db/enUS`, circa 11 MB.
- Riscrivi il collegamento registro → quest ID → obiettivi (mostri, oggetti, oggetti di gioco) → coordinate. Riferimento: `pfQuest/database.lua`, `SearchQuestID` e dintorni, e `pfQuest/quest.lua`.
- Rifai quello che oggi fa pfQuest e che Grafite usa:
  - segnalini delle quest **dentro** il cerchio della minimappa;
  - righe di avanzamento nei tooltip dei mostri. Aggiungi le righe senza toccare quelle di aux e Bagshui.
- Rifai anche le correzioni di prestazioni elencate in `pfQuest/README-Keldurn.md`: indice spaziale della minimappa (`pfQuest/minimap-index.lua`) e frequenze limitate.

### Fase 4: correzioni per Keldurn (il motivo del progetto)
Il database generico non corrisponde sempre a Keldurn. Due fonti di correzione:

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
Fase 1, poi 2, poi 4.1 e 4.2 (si possono fare anche prima della 3: correggono già i punti di pfQuest), poi 3.
Ogni fase finisce con uno ZIP che l'utente prova in gioco.

## Prova in gioco

Le prove simulate non vedono il client vero. Dopo ogni versione, chiedi all'utente uno screenshot delle parti toccate e degli eventuali errori, con il numero di riga.
