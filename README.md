# Grafite

**Italiano** · [English](README.en.md) · [Español](README.es.md)

Mappa e minimappa in stile Carbonite per **World of Warcraft 1.12.1 sul server
Keldurn**. La minimappa si ingrandisce e diventa mappa, una freccia ti porta
all'obiettivo della quest attraverso le zone, e un pannello tiene insieme
quest, guida di livellamento e dungeon.

Versione **0.9.18** · licenza GPL-2.0-or-later · **nessun altro addon**

## Cosa fa

- **Database del mondo incluso**: quest, PNG, oggetti, drop, servizi delle
  città e filoni. Dalla 0.9.0 Grafite non ha più bisogno di pfQuest: legge il
  registro delle quest, ne ricava gli obiettivi e li mette sulla mappa da sé.
- **Minimappa** integrata con i segnalini delle quest dentro al cerchio, zoom e
  aggancio ai bordi dello schermo.
- **Tooltip dei mostri** con le quest che lo vogliono e a che punto sei
  (`Plainstrider Menace (Plainstrider Beak) 3/7`).
- **Mappa grande** con `/gf`: segnalini delle quest, punti salvati, cadavere.
- **Freccia** verso l'obiettivo, anche quando sta in un'altra zona: calcola il
  percorso e la distanza. Segue le quest o il passo della guida, come preferisci.
- **Pannello quest** espandibile, con la quest più vicina a portata di clic.
- **Guida di livellamento** passo per passo (`/gf guida`, poi `avanti` e
  `indietro`).
- **Pannello dungeon** con i boss in ordine di percorso, la mappa del dungeon,
  le quest che ci si fanno dentro e il bottino di ogni boss con la probabilità:
  tutto incluso, senza altri addon.
- **Atlante**: una finestra a sé con l'elenco delle istanze, la mappa, i boss
  col numero di oggetti del bottino, il bottino di ognuno e le quest che ci si
  fanno dentro, con le loro ricompense (clic sulla quest). Ogni oggetto, del
  bottino o delle ricompense, ha il **tooltip vero con le statistiche**: se il
  gioco non l'ha mai visto lo chiede al server e il tooltip si completa da solo
  appena arriva. **Maiusc+clic** lo mette nella casella della chat, pronto da
  mandare. Si apre coi pulsanti **Dungeon**, **Raid** e **PvP** sulla minimappa o
  con `/gf atlante [nome]`, e non tocca né la minimappa né il pannello: la
  guardi con calma e la chiudi. Prende il posto delle finestre di Atlas e
  AtlasLoot.
- **Raid e campi di battaglia**: Molten Core, Blackwing Lair, Naxxramas, i due
  Ahn'Qiraj, Zul'Gurub, Onyxia e i boss del mondo; Warsong Gulch, Arathi Basin,
  Alterac Valley. Nell'atlante, o nel pannello col clic destro sui pulsanti
  (`/gf raid molten`, `/gf pvp arathi`).
- **Consigli** per il tuo livello: dove andare a fare esperienza, quali dungeon
  sono alla tua portata (`/gf consigli`).
- **Servizi delle città**: il più vicino fra volo, locanda, riparazione,
  mercante, posta, asta, banca, spirito, stalla.
- **Filoni** registrati, se usi l'addon Filoni (`/gf filone` per il più vicino).
- **Punti personali**: `/gf salva <nome>` dove sei, oppure
  `/gf punto 45.2 61.0`.
- **Voli** che hai già preso, con la durata registrata (`/gf voli`).
- **Riga informazioni**: esperienza all'ora, bottino all'ora, tempo stimato al
  livello.
- **Trasparenza regolabile**: il pulsante con il numero sulla minimappa rende i
  riquadri più trasparenti (clic destro: più opachi), così si vede il gioco
  attraverso. Anche `/gf trasparenza 70`.
- **Senza la cornice dorata**: la minimappa agganciata perde l'anello e i
  pulsanti di zoom di Blizzard, così sta dentro il riquadro di Grafite (lo zoom
  Grafite ce l'ha suo). `/gf cerchio bordo` li rimette.

- **Buff e malus** spostati sotto la finestra, che altrimenti li copre:
  `/gf buff`. Con `/gf buff off` tornano dove li mette il gioco.
- **Misure dei PNG**: quando parli con un PNG, Grafite confronta la tua
  posizione con quella del database e ti avvisa se su Keldurn sta altrove
  (oltre 10 iarde). `/gf misure` mostra il riepilogo della zona. Serve a
  correggere i punti sbagliati di Keldurn.
- **Quest di Keldurn**: le quest aggiunte da Keldurn non sono in nessun
  database. Grafite le impara mentre le fai: chi te le dà, chi le chiude e
  dove sono gli obiettivi (ogni volta che un contatore sale). Finché non sa
  niente, il pannello dice "da imparare". `/gf impara` le elenca.
- **La freccia va avanti da sola**: quando arrivi a un punto di un mostro da
  uccidere (o lo uccidi), quel punto si salta per 5 minuti, il tempo che il
  mostro ricompaia, e la freccia passa al più vicino fra quelli non ancora
  visti.
- **Mappe di Keldurn corrette**: su Keldurn alcune zone hanno una mappa diversa
  da quella del database (a Stonetalon i punti erano spostati di 40-170 iarde).
  Stonetalon è già corretta; per le altre zone Grafite impara la correzione da
  solo dalle misure dei PNG con cui parli, e scarta quelli che camminano.
- **PNG che si spostano**: per le pattuglie, le carovane e i mostri rari che
  compaiono in posti diversi, il tooltip e la freccia dicono "(si sposta)":
  il punto sulla mappa è solo uno dei posti dove possono trovarsi.

`/gf aiuto` elenca tutti i comandi in gioco.

## Cosa serve

- Il client di **Keldurn** (WoW 1.12.1, interfaccia 11200).
- **Nient'altro.** Dalla 0.9.0 Grafite ha dentro tutto quello che gli serve.
- **pfQuest va spento**: il suo database adesso è dentro Grafite, e tenerli
  accesi tutti e due vuol dire il doppio della memoria e due serie di
  segnalini sovrapposti. Grafite te lo ricorda all'avvio se lo trova acceso.
- **Atlas, AtlasQuest e AtlasLoot** non servono dalla 0.4.0: mappe dei dungeon,
  guide di livellamento, quest dei dungeon e bottino dei boss sono dentro.
- Facoltativi, e senza di loro la funzione semplicemente non compare:
  **Filoni** (filoni registrati), **Keldurn Sell Price** (prezzi di vendita).

## Installazione

1. Prendi `Grafite.zip`: dalla pagina **Releases** se c'è una versione
   pubblicata, altrimenti compilalo con `python tools/build.py` (vedi
   [CONTRIBUTING.md](CONTRIBUTING.md)).
2. Sul sito di Keldurn: **AddOns → Install ZIP**, e scegli il file. Pesa
   18 MB: le immagini delle mappe dei dungeon e il database del mondo.
   In alternativa, scompatta la cartella `Grafite` dentro
   `%LOCALAPPDATA%\Keldurn\settings\AddOns`.
3. Nel client, Ctrl+Shift+R per ricaricare.
4. `/gf` apre la mappa, `/gf aiuto` mostra i comandi.

## Stato

Questa è la prima versione pubblica. Le precedenti erano a uso personale, ed è
per questo che si riparte da 0.1.0.

Dalla 0.9.0 Grafite **funziona da solo**: il database del mondo è dentro
l'addon e pfQuest non serve più. La serie 0.9 si sta provando sul campo;
diventa **1.0.0** appena il funzionamento in gioco è confermato.

Quello che resta è il motivo per cui il progetto è nato: le **correzioni per
Keldurn**, dove alcune quest hanno punti sbagliati e i PNG che camminano lungo
un percorso spesso non sono segnalati, perché il database ha solo il punto di
comparsa. Grafite imparerà dove sono davvero mentre giochi. Il piano diviso in
fasi sta in [CLAUDE.md](CLAUDE.md).

Segnalazioni e idee: apri una issue. Se è un errore in gioco, allega lo
screenshot con il numero di riga.

## Licenza e crediti

GPL-2.0-or-later, testo completo in [COPYING](COPYING).

Il database del mondo e i segnalini vengono da **pfQuest** di Shagu (MIT). I
dati di posizione delle zone sui continenti vengono da **Astrolabe** di James
Carrothers (LGPL 2.1, `src/lgpl.txt`). Mappe dei dungeon, quest delle istanze e
bottino dei boss vengono da **Atlas**, **AtlasQuest** e **AtlasLoot Enhanced**
(GPL v2+). L'elenco completo è in [CREDITS.txt](CREDITS.txt).
