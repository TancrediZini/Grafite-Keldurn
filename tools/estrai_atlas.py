"""Estrae da Atlas e AtlasQuest i dati che Grafite si porta dentro (Fase 2).

Uso:  python tools/estrai_atlas.py
Richiede: pip install lupa, e i sorgenti di Atlas/ e AtlasQuest/ in questa
cartella (non stanno nel repository: vedi CLAUDE.md).

Scrive:
  data/dati_atlas.lua    Grafite.ATLAS   = le voci di AtlasMaps (inglese)
  data/dati_aquest.lua   Grafite.AQUEST  = le variabili Inst... di AtlasQuest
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
    lua = lua_run(read("AtlasQuest", "Locale", "localization.en.lua"))
    names = sorted(str(k) for k in lua.globals().keys()
                   if str(k).startswith("Inst") and type(lua.globals()[k]) in (str, int, float, bool))
    tbl = lua.table_from(names)
    text = lua.globals().DumpQuests(tbl)
    write("dati_aquest.lua", HEAD_AQUEST + text + "\n")
    print("  %d variabili" % len(names))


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
    images()
