"""Estrae da Atlas e AtlasQuest i dati che Grafite si porta dentro (Fase 2).

Uso:  python tools/estrai_atlas.py
Richiede: pip install lupa, e i sorgenti di Atlas/, AtlasQuest/ e AtlasLoot/
in questa cartella (non stanno nel repository: vedi CLAUDE.md).

Scrive:
  data/dati_atlas.lua    Grafite.ATLAS   = le voci di AtlasMaps (inglese)
  data/dati_aquest.lua   Grafite.AQUEST  = le variabili Inst... di AtlasQuest,
                         ricompense comprese (id, colore, tipo)
  data/dati_bottino.lua  Grafite.LOOTBOSS e Grafite.LOOT = il bottino dei boss
  Images/Maps/*.blp      le immagini delle mappe

I due file generati stanno nel repository gia' fatti: questo script serve solo
a rifarli se un giorno si aggiorna Atlas. Perche' funzioni basta sostituire le
librerie Ace/Babble con tabelle che restituiscono la chiave: le chiavi di
Babble e AceLocale sono gia' l'inglese, che e' l'unica lingua che ci serve.
"""
import os, shutil, sys
import lupa.lua51 as L

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

STUB = """
local function Ident()
  return setmetatable({}, { __index = function(t, k) return k end })
end
function AceLibrary(name)
  local t = Ident()
  rawset(t, "new", function(self, n) return Ident() end)
  return t
end
"""

# serializzatore: tabelle Lua -> sorgente Lua, con le chiavi in ordine
# alfabetico cosi' due estrazioni di seguito danno lo stesso file
SER = """
local buf = {}
local function w(s) buf[table.getn(buf) + 1] = s end

local function key(k)
  if type(k) == "number" then return "[" .. k .. "]" end
  if string.find(k, "^[%a_][%w_]*$") then return k end
  return "[" .. string.format("%q", k) .. "]"
end

local function val(v)
  local t = type(v)
  if t == "string" then return string.format("%q", v) end
  if t == "number" or t == "boolean" then return tostring(v) end
  return "nil"
end

local ser
ser = function(t, indent)
  local parts, n = {}, 0
  local function add(s) n = n + 1 parts[n] = s end
  -- parte numerata, nell'ordine
  local i, max = 1, table.getn(t)
  while i <= max do
    local v = t[i]
    if type(v) == "table" then add(ser(v, indent)) else add(val(v)) end
    i = i + 1
  end
  -- parte a chiavi, in ordine alfabetico
  local keys = {}
  for k in pairs(t) do
    if not (type(k) == "number" and k >= 1 and k <= max) then keys[table.getn(keys) + 1] = tostring(k) end
  end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local v = t[k]
    if type(v) == "table" then add(key(k) .. "=" .. ser(v, indent))
    elseif type(v) ~= "function" then add(key(k) .. "=" .. val(v)) end
  end
  return "{" .. table.concat(parts, ",") .. "}"
end

function DumpMaps()
  local keys = {}
  for k in pairs(AtlasMaps) do keys[table.getn(keys) + 1] = k end
  table.sort(keys)
  w("Grafite.ATLAS = {")
  for _, k in ipairs(keys) do
    w("[" .. string.format("%q", k) .. "]=" .. ser(AtlasMaps[k], "") .. ",")
  end
  w("}")
  return table.concat(buf, "\\n")
end

-- Il bottino: di ogni oggetto Grafite usa id, nome (col marcatore =qN= della
-- qualita') e probabilita'. Il quarto campo di AtlasLoot (=ds=#s9#...) e' una
-- sigla che solo AtlasLoot sa tradurre, quindi non lo portiamo. L'icona si'.
function DumpLoot()
  local out = { "Grafite.LOOTBOSS = {" }
  local function add(s) out[table.getn(out) + 1] = s end

  -- i boss del mondo stanno in tabelle a parte: le uniamo, le chiavi non si pestano
  if AtlasLootWBBossButtons then
    for k, v in pairs(AtlasLootWBBossButtons) do AtlasLootBossButtons[k] = v end
  end
  if AtlasLoot_Data["AtlasLootWBItems"] then
    for k, v in pairs(AtlasLoot_Data["AtlasLootWBItems"]) do AtlasLoot_Data["AtlasLootItems"][k] = v end
  end

  local keys = {}
  for k in pairs(AtlasLootBossButtons) do keys[table.getn(keys) + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do
    -- le caselle vuote contano: l'indice e' la riga della mappa di Atlas
    local t, parts = AtlasLootBossButtons[k], {}
    for i = 1, table.getn(t) do parts[i] = val(t[i]) end
    add("[" .. string.format("%q", k) .. "]={" .. table.concat(parts, ",") .. "},")
  end
  add("}")
  add("Grafite.LOOT = {")

  local items, n = AtlasLoot_Data["AtlasLootItems"], 0
  keys = {}
  for k in pairs(items) do keys[table.getn(keys) + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local rows = {}
    for _, it in ipairs(items[k]) do
      local id = tonumber(it[1])
      if id and id > 0 then
        n = n + 1
        rows[table.getn(rows) + 1] = "{" .. id .. "," .. val(it[3] or "") .. ","
          .. val(it[5] or "") .. "," .. val(it[2] or "") .. "}"
      end
    end
    if table.getn(rows) > 0 then
      add("[" .. string.format("%q", k) .. "]={" .. table.concat(rows, ",") .. "},")
    end
  end
  add("}")
  _loot_count = n
  return table.concat(out, "\\n")
end

function DumpQuests(names)
  local out = { "Grafite.AQUEST = {" }
  local m = table.getn(names)
  for i = 1, m do
    local k = names[i]
    out[table.getn(out) + 1] = "[" .. string.format("%q", k) .. "]=" .. val(_G[k]) .. ","
  end
  out[table.getn(out) + 1] = "}"
  return table.concat(out, "\\n")
end
"""

HEAD_ATLAS = """-- Mappe dei dungeon: dati di Atlas (GPL v2 o successiva), vedi CREDITS.txt.
-- Generato da tools/estrai_atlas.py: non si modifica a mano.
-- Le immagini stanno in Images/Maps, con la stessa chiave di questa tabella.
if not Grafite then Grafite = {} end
if not Grafite.S then Grafite.S = {} end

"""

HEAD_LOOT = """-- Bottino dei boss: dati di AtlasLoot Enhanced (GPL v2, vedi CREDITS.txt).
-- Generato da tools/estrai_atlas.py: non si modifica a mano.
-- LOOTBOSS[chiave della mappa][riga] = chiave del bottino; LOOT[chiave] =
-- { { id, nome con =qN=, probabilita', icona }, ... }
if not Grafite then Grafite = {} end
if not Grafite.S then Grafite.S = {} end

"""

HEAD_AQUEST = """-- Quest dei dungeon: dati di AtlasQuest (GPL v2 o successiva), vedi CREDITS.txt.
-- Generato da tools/estrai_atlas.py: non si modifica a mano.
-- Le chiavi sono quelle di AtlasQuest: Inst<n>Caption, Inst<n>Quest<k>_Aim...
if not Grafite then Grafite = {} end
if not Grafite.S then Grafite.S = {} end

"""


def lua_run(*sources):
    lua = L.LuaRuntime(encoding="utf-8")
    lua.execute(STUB)
    for src in sources:
        lua.execute(src)
    lua.execute(SER)
    return lua


def read(*parts):
    path = os.path.join(ROOT, *parts)
    if not os.path.exists(path):
        sys.exit("manca %s: servono i sorgenti di Atlas e AtlasQuest in questa cartella" % path)
    return open(path, encoding="utf-8").read()


def write(name, text):
    path = os.path.join(ROOT, "data", name)
    open(path, "w", encoding="utf-8", newline="\n").write(text)
    print("%-22s %7.0f KB" % (name, os.path.getsize(path) / 1024.0))


def maps():
    lua = lua_run(read("Atlas", "AtlasMaps.lua"))
    n = lua.eval("(function() local c = 0 for _ in pairs(AtlasMaps) do c = c + 1 end return c end)()")
    text = lua.globals().DumpMaps()
    write("dati_atlas.lua", HEAD_ATLAS + text + "\n")
    print("  %d voci" % n)


def quests():
    # AtlasQuest_Items.lua dopo la localizzazione: usa le sue AQITEM_... e
    # aggiunge, per ogni ricompensa, l'id dell'oggetto (Inst1Quest1ID1), il
    # colore (ITC1), il tipo (description1) e la scelta (Rewardtext). I nomi
    # (Inst1Quest1name1) stanno gia' nella localizzazione.
    lua = lua_run(read("AtlasQuest", "Locale", "localization.en.lua"),
                  read("AtlasQuest", "AtlasQuest_Items.lua"))
    names = sorted(str(k) for k in lua.globals().keys()
                   if str(k).startswith("Inst") and type(lua.globals()[k]) in (str, int, float, bool))
    tbl = lua.table_from(names)
    text = lua.globals().DumpQuests(tbl)
    write("dati_aquest.lua", HEAD_AQUEST + text + "\n")
    print("  %d variabili" % len(names))


def loot():
    # instances.en.lua riempie AtlasLootBossButtons e AtlasLoot_Data["AtlasLootItems"],
    # che il Core di AtlasLoot dichiara: qui basta la tabella vuota.
    lua = lua_run("AtlasLoot_Data = {}",
                  read("AtlasLoot", "Instances", "instances.en.lua"),
                  read("AtlasLoot", "WorldBosses", "worldbosses.en.lua"))
    text = lua.globals().DumpLoot()
    write("dati_bottino.lua", HEAD_LOOT + text + "\n")
    print("  %d oggetti" % lua.globals()._loot_count)


def images():
    src = os.path.join(ROOT, "Atlas", "Images", "Maps")
    dst = os.path.join(ROOT, "Images", "Maps")
    if not os.path.isdir(src):
        sys.exit("manca %s" % src)
    if not os.path.isdir(dst):
        os.makedirs(dst)
    n, size = 0, 0
    for name in sorted(os.listdir(src)):
        if name.lower().endswith(".blp"):
            full = os.path.join(src, name)
            shutil.copy(full, os.path.join(dst, name))
            n += 1
            size += os.path.getsize(full)
    print("Images/Maps            %7.0f KB  (%d immagini)" % (size / 1024.0, n))


if __name__ == "__main__":
    maps()
    quests()
    loot()
    images()
