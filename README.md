# Grafite

**Italiano** · [English](README.en.md) · [Español](README.es.md)

Mappa e minimappa in stile Carbonite per **World of Warcraft 1.12.1 sul server
Keldurn**. La minimappa si ingrandisce e diventa mappa, una freccia ti porta
all'obiettivo della quest attraverso le zone, e un pannello tiene insieme
quest, guida di livellamento e dungeon.

Versione **0.7.0** · licenza GPL-2.0-or-later · richiede pfQuest

## Cosa fa

- **Minimappa** integrata con i segnalini delle quest dentro al cerchio, zoom e
  aggancio ai bordi dello schermo.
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
  col numero di oggetti del bottino, il bottino di ognuno (passa il mouse per il
  tooltip vero, shift-clic per mandarlo in chat) e le quest che ci si fanno
  dentro. Si apre coi pulsanti **Dungeon**, **Raid** e **PvP** sulla minimappa o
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

`/gf aiuto` elenca tutti i comandi in gioco.

## Cosa serve

- Il client di **Keldurn** (WoW 1.12.1, interfaccia 11200).
- **pfQuest per Keldurn**: obbligatorio. Grafite legge il suo database per
  sapere dove sono le quest, i PNG, gli oggetti e i drop.
- Facoltativi, e senza di loro la funzione semplicemente non compare:
  **Filoni** (filoni registrati), **Keldurn Sell Price** (prezzi di vendita).
- **Atlas, AtlasQuest e AtlasLoot non servono più**: le mappe dei dungeon, le
  guide di livellamento, le quest dei dungeon e il bottino dei boss sono dentro
  Grafite. Se li tieni installati non danno fastidio, ma Grafite legge i suoi.

## Installazione

1. Prendi `Grafite.zip`: dalla pagina **Releases** se c'è una versione
   pubblicata, altrimenti compilalo con `python tools/build.py` (vedi
   [CONTRIBUTING.md](CONTRIBUTING.md)).
2. Sul sito di Keldurn: **AddOns → Install ZIP**, e scegli il file. Pesa
   16 MB: quasi tutto sono le immagini delle mappe dei dungeon.
   In alternativa, scompatta la cartella `Grafite` dentro
   `%LOCALAPPDATA%\Keldurn\settings\AddOns`.
3. Nel client, Ctrl+Shift+R per ricaricare.
4. `/gf` apre la mappa, `/gf aiuto` mostra i comandi.

## Stato

Questa è la prima versione pubblica. Le precedenti erano a uso personale, ed è
per questo che si riparte da 0.1.0.

Oggi Grafite **non funziona senza pfQuest**. Il piano è renderlo autosufficiente:
database proprio, mappe dei dungeon incorporate, e soprattutto le correzioni per
Keldurn, dove alcune quest hanno punti sbagliati e i PNG che camminano lungo un
percorso spesso non sono segnalati. Il **1.0.0** sarà quella versione. Il piano
diviso in fasi sta in [CLAUDE.md](CLAUDE.md).

Segnalazioni e idee: apri una issue. Se è un errore in gioco, allega lo
screenshot con il numero di riga.

## Licenza e crediti

GPL-2.0-or-later, testo completo in [COPYING](COPYING).

I dati di posizione delle zone sui continenti vengono da **Astrolabe** di James
Carrothers (LGPL 2.1, `src/lgpl.txt`). Il database delle quest è letto da
**pfQuest** di Shagu (MIT). L'elenco completo è in [CREDITS.txt](CREDITS.txt).
