# Grafite

[Italiano](README.md) · **English** · [Español](README.es.md)

A Carbonite-style map and minimap for **World of Warcraft 1.12.1 on the Keldurn
server**. The minimap expands into a full map, an arrow walks you to your quest
objective across zones, and one panel holds your quests, a levelling guide and
dungeon routes together.

Version **0.9.7** · GPL-2.0-or-later · requires pfQuest

> **Note:** the addon's own interface and messages are in Italian. This page
> explains what it does; the in-game text is not translated yet.

## What it does

- **Minimap** with quest markers drawn inside the circle, zoom, and docking to
  the screen edges.
- **Full map** with `/gf`: quest markers, your saved spots, your corpse.
- **Arrow** pointing at the objective even when it sits in another zone: it
  works out the route and the distance. It follows your quests or the current
  step of the guide, whichever you prefer.
- **Quest panel**, expandable, with the nearest quest one click away.
- **Levelling guide**, step by step (`/gf guida`, then `avanti` and `indietro`).
- **World database included**: quests, NPCs, objects, drops, city services and
  mineral veins. From 0.9.0 Grafite no longer needs pfQuest: it reads your quest
  log, works out the objectives and puts them on the map itself.
- **Mob tooltips** show which quests want that mob and your progress
  (`Plainstrider Menace (Plainstrider Beak) 3/7`).
- **Buffs and debuffs** moved below the window, which would otherwise cover
  them: `/gf buff`; `/gf buff off` puts them back.
- **Dungeon panel** listing bosses in route order, the dungeon map, the quests
  you can do inside and each boss's loot with drop chances: all built in, no
  other addon needed.
- **Atlas window** of its own: instance list, map, bosses with their loot
  count, each boss's loot and the quests you can do inside, with their rewards
  (click a quest). Every item, loot or reward, shows the **real tooltip with
  its stats**: if the game has never seen it, Grafite asks the server and the
  tooltip fills in by itself as soon as the answer arrives. **Shift-click** puts
  the link in the chat box, ready to send. Opened by the **Dungeon**,
  **Raid** and **PvP** buttons on the minimap or with `/gf atlante [name]`; it
  leaves both the minimap and the quest panel alone. It replaces the Atlas and
  AtlasLoot windows.
- **Raids and battlegrounds**: Molten Core, Blackwing Lair, Naxxramas, both
  Ahn'Qiraj, Zul'Gurub, Onyxia and the world bosses; Warsong Gulch, Arathi
  Basin, Alterac Valley. In the atlas window, or in the panel by right-clicking
  those buttons (`/gf raid molten`, `/gf pvp arathi`).
- **Suggestions** for your level: where to grind, which dungeons you can handle
  (`/gf consigli`).
- **City services**: the nearest flight master, inn, repair, vendor, mailbox,
  auction house, bank, spirit healer or stable.
- **Mining and herb nodes** you have recorded, if you use the Filoni addon
  (`/gf filone` finds the closest one).
- **Personal waypoints**: `/gf salva <name>` where you stand, or
  `/gf punto 45.2 61.0`.
- **Flight paths** you have already taken, with the recorded duration
  (`/gf voli`).
- **Info line**: experience per hour, loot per hour, estimated time to level.
- **Adjustable transparency**: the numbered button on the minimap makes the
  frames more see-through (right-click for more opaque), so the game shows
  through them. Also `/gf trasparenza 70`.
- **No golden ring**: the docked minimap drops Blizzard's round border and
  zoom buttons so it sits inside Grafite's frame (Grafite has its own zoom).
  `/gf cerchio bordo` brings them back.

`/gf aiuto` lists every command in game.

## Requirements

- The **Keldurn** client (WoW 1.12.1, interface 11200).
- **pfQuest for Keldurn**: required. Grafite reads its database to know where
  quests, NPCs, objects and drops are.
- Optional, and the related feature simply does not show up without them:
  **Filoni** (recorded nodes), **Keldurn Sell Price** (sell prices).
- **Atlas, AtlasQuest and AtlasLoot are no longer needed**: the dungeon maps,
  the levelling guides, the dungeon quests and the boss loot ship inside
  Grafite. Keeping them installed does no harm, but Grafite reads its own
  copy.

## Installing

1. Get `Grafite.zip`: from the **Releases** page if a version has been
   published, otherwise build it with `python tools/build.py` (see
   [CONTRIBUTING.md](CONTRIBUTING.md), which is in Italian).
2. On the Keldurn website: **AddOns → Install ZIP**, then pick the file. It
   weighs 16 MB, nearly all of it the dungeon map images.
   Alternatively, unpack the `Grafite` folder into
   `%LOCALAPPDATA%\Keldurn\settings\AddOns`.
3. In the client, press Ctrl+Shift+R to reload.
4. `/gf` opens the map, `/gf aiuto` shows the commands.

## Status

This is the first public release. Earlier versions were for personal use, which
is why the numbering restarts at 0.1.0.

Today Grafite **does not work without pfQuest**. The plan is to make it
self-sufficient: its own database, dungeon maps built in, and above all the
fixes Keldurn needs, where some quests have wrong coordinates and NPCs that
walk a patrol route often are not marked at all. **1.0.0** will be that
release. The phased plan lives in [CLAUDE.md](CLAUDE.md) (in Italian).

Bug reports and ideas: open an issue. For an in-game error, attach the
screenshot with the line number.

## Licence and credits

GPL-2.0-or-later, full text in [COPYING](COPYING).

Zone positions and sizes on the continents come from **Astrolabe** by James
Carrothers (LGPL 2.1, `src/lgpl.txt`). The quest database is read from
**pfQuest** by Shagu (MIT). The full list is in [CREDITS.txt](CREDITS.txt).
