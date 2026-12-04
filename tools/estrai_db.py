"""Estrae il database di pfQuest e lo scrive dentro Grafite (Fase 3).

Uso:  python tools/estrai_db.py
Richiede: pip install lupa, e i sorgenti di pfQuest/ in questa cartella.

Scrive in data/ cinque file, tutti dentro Grafite.DATI:
  db_zone.lua     zone, dimensioni in iarde, servizi e filoni, areatrigger
  db_png.lua      PNG: posizioni, livello, fazione, nomi
  db_oggetti.lua  oggetti del mondo (forzieri, erbe, filoni): posizioni e nomi
  db_quest.lua    quest: chi la da', chi la chiude, obiettivi, titoli
  db_drop.lua     oggetti: da chi cadono e i nomi
e copia in Images/pf le immagini di pfQuest (freccia, segnalini, icone).

Il database e' quello di pfQuest (MIT, Shagu), solo in inglese. Le chiavi sono
accorciate (coords -> c, lvl -> l, fac -> f) e la quarta colonna delle
coordinate (il respawn, che Grafite non mostra) non viene portata: su due
milioni di coordinate sono megabyte.
"""
import os, shutil, sys
import lupa.lua51 as L

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PF = os.path.join(ROOT, "pfQuest", "db")
OUT = os.path.join(ROOT, "data")
LOCALE = "enUS"

# i file del database di pfQuest, nell'ordine in cui li carica lui
ICONE = r"""
-- icons.lua di pfQuest chiama pfDatabase:AddCustomIcon(id, "img\\\\tracking\\\\...").
-- Lo id negativo e' un oggetto del mondo, positivo un PNG; a noi serve il
-- nome, che e' la chiave con cui Grafite cerca l'icona di un filone.
pfDatabase = { icons = {} }
function pfDatabase:AddCustomIcon(id, img, root)
  if not id or not img then return end
  local nome
  if id < 0 then nome = pfDB["objects"][LOCALE][-id] else nome = pfDB["units"][LOCALE][id] end
  if not nome then return end
  -- via il prefisso "img\\\\": in Grafite le immagini stanno in Images/pf
  local rel = string.gsub(img, "^img\\", "")
  pfDatabase.icons[nome] = rel
end
function Icone() return pfDatabase.icons end
"""

DB_FILES = ["init.lua", "areatrigger.lua", "items.lua", "meta.lua", "minimap.lua",
            "objects.lua", "quests.lua", "quests-itemreq.lua", "refloot.lua",
            "units.lua", "zones.lua"]
LOC_FILES = ["items.lua", "objects.lua", "quests.lua", "units.lua", "zones.lua"]

# ---------------------------------------------------------------------------
# Serializzatore: tabella Lua -> sorgente Lua compatto e sempre identico.
# Le chiavi numeriche in ordine crescente, quelle di testo in ordine
# alfabetico: due estrazioni di seguito danno lo stesso file, byte per byte.
# ---------------------------------------------------------------------------
SER = r"""
local fmt, rep, cat = string.format, string.rep, table.concat

local function keystr(k)
  if type(k) == "number" then return "[" .. k .. "]" end
  if string.find(k, "^[%a_][%w_]*$") then return k end
  return "[" .. fmt("%q", k) .. "]"
end

local function numkeys(t)
  local ks, n = {}, 0
  for k in pairs(t) do
    if type(k) ~= "number" then return nil end
    n = n + 1 ks[n] = k
  end
  table.sort(ks)
  return ks, n
end

local function strkeys(t)
  local ks, n = {}, 0
  for k in pairs(t) do n = n + 1 ks[n] = tostring(k) end
  table.sort(ks)
  return ks, n
end

-- true se la tabella e' una lista 1..n senza buchi: si scrive senza chiavi
local function islist(t)
  local n = 0
  for k in pairs(t) do
    if type(k) ~= "number" or k < 1 or k ~= math.floor(k) then return false end
    if k > n then n = k end
  end
  for i = 1, n do if t[i] == nil then return false end end
  return n > 0
end

local ser
ser = function(v)
  local tv = type(v)
  if tv == "string" then return fmt("%q", v) end
  if tv == "number" then
    -- i numeri interi senza la virgola, cosi' il file non si gonfia
    if v == math.floor(v) and math.abs(v) < 1e14 then return fmt("%d", v) end
    return tostring(v)
  end
  if tv == "boolean" then return tostring(v) end
  if tv ~= "table" then return "nil" end
  local parts, n = {}, 0
  if islist(v) then
    for i = 1, table.getn(v) do n = n + 1 parts[n] = ser(v[i]) end
  else
    local nk = numkeys(v)
    if nk then
      for _, k in ipairs(nk) do n = n + 1 parts[n] = "[" .. k .. "]=" .. ser(v[k]) end
    else
      for _, k in ipairs(strkeys(v)) do n = n + 1 parts[n] = keystr(k) .. "=" .. ser(v[k]) end
    end
  end
  return "{" .. cat(parts, ",") .. "}"
end

-- una riga per ogni voce di primo livello: file leggibili e diff sensati
function SerTop(t)
  local parts, n = {}, 0
  local nk, count = numkeys(t)
  if nk then
    for _, k in ipairs(nk) do n = n + 1 parts[n] = "[" .. k .. "]=" .. ser(t[k]) end
  else
    for _, k in ipairs(strkeys(t)) do n = n + 1 parts[n] = keystr(k) .. "=" .. ser(t[k]) end
  end
  return "{\n" .. cat(parts, ",\n") .. ",\n}"
end

function Conta(t)
  local n = 0
  for _ in pairs(t) do n = n + 1 end
  return n
end
"""

# ---------------------------------------------------------------------------
# Trasformazioni: da pfDB alle tabelle di Grafite, con le chiavi corte
# ---------------------------------------------------------------------------
TRASF = r"""
-- posizioni: {x, y, zona, respawn} -> {x, y, zona}. Il respawn non si usa.
-- Le posizioni con zona 0 (sconosciuta) non servono a nessuno: fuori.
local function Coords(src)
  if type(src) ~= "table" then return nil end
  local out, n = {}, 0
  for _, c in pairs(src) do
    local z = tonumber(c[3])
    if z and z > 0 and c[1] and c[2] then
      n = n + 1
      out[n] = { c[1], c[2], z }
    end
  end
  if n == 0 then return nil end
  return out
end

-- PNG e oggetti del mondo: stessa forma
function Spawns(src)
  local out = {}
  for id, d in pairs(src) do
    local e = {}
    local c = Coords(d["coords"])
    if c then e.c = c end
    if d["lvl"] then e.l = d["lvl"] end
    if d["fac"] then e.f = d["fac"] end
    out[id] = e
  end
  return out
end

-- Nomi: li teniamo tutti, anche di chi non ha posizioni: Grafite cerca i boss
-- dei dungeon per nome, e il nome di un oggetto serve al pannello.
function Nomi(src)
  local out = {}
  for id, n in pairs(src) do
    if type(n) == "string" and n ~= "" then out[id] = n end
  end
  return out
end

-- Oggetti: da chi cadono (U = PNG, O = oggetti del mondo, R = tabella
-- condivisa, V = mercanti). La probabilita' resta: il pannello la mostra.
function Drop(src, tieniV)
  local out = {}
  for id, d in pairs(src) do
    local e, any = {}, false
    for _, k in ipairs({ "U", "O", "R", "V" }) do
      if d[k] and (k ~= "V" or tieniV) then
        local sub, n = {}, 0
        for who, chance in pairs(d[k]) do
          sub[who] = tonumber(chance) or 0
          n = n + 1
        end
        if n > 0 then e[k] = sub any = true end
      end
    end
    -- un oggetto senza provenienza non serve, il nome sta nell'altra tabella
    if any then out[id] = e end
  end
  return out
end

-- Quest: chi la da' (s), chi la chiude (e), gli obiettivi (o), il livello (l),
-- il livello minimo (m), razze (r) e classi (c) ammesse.
function Quests(src)
  local out = {}
  for id, d in pairs(src) do
    local e = {}
    if d["lvl"] then e.l = d["lvl"] end
    if d["min"] then e.m = d["min"] end
    if d["race"] then e.r = d["race"] end
    if d["class"] then e.c = d["class"] end
    for src2, dst in pairs({ start = "s", ["end"] = "e", obj = "o" }) do
      local g = d[src2]
      if g then
        local sub, any = {}, false
        for _, k in ipairs({ "U", "O", "I", "IR", "A", "Z" }) do
          if g[k] then
            local l, n = {}, 0
            for _, v in pairs(g[k]) do n = n + 1 l[n] = v end
            if n > 0 then sub[k] = l any = true end
          end
        end
        if any then e[dst] = sub end
      end
    end
    out[id] = e
  end
  return out
end

-- Titolo e obiettivo di ogni quest. La descrizione lunga (D) non viene
-- portata: Grafite non la mostra, e sono due megabyte.
function QuestLoc(src)
  local out = {}
  for id, d in pairs(src) do
    if type(d) == "table" and d["T"] then
      local e = { T = d["T"] }
      if d["O"] and d["O"] ~= "" then e.O = d["O"] end
      out[id] = e
    end
  end
  return out
end

function Minimappa(src)
  local out = {}
  for id, d in pairs(src) do
    if type(d) == "table" and d[1] and d[2] then out[id] = { d[1], d[2] } end
  end
  return out
end

-- I servizi e i filoni: [tipo] = { [id PNG o -id oggetto] = "AH" o requisito }
function Meta(src, tieni)
  local out = {}
  for kind, list in pairs(src) do
    if tieni[kind] and type(list) == "table" then
      local sub, n = {}, 0
      for id, v in pairs(list) do sub[id] = v n = n + 1 end
      if n > 0 then out[kind] = sub end
    end
  end
  return out
end

function AreaTrigger(src)
  local out = {}
  for id, d in pairs(src) do
    local c = Coords(d["coords"])
    if c then out[id] = c end
  end
  return out
end

function ItemReq(src)
  local out = {}
  for item, list in pairs(src) do
    local sub, n = {}, 0
    for who, spell in pairs(list) do sub[who] = tonumber(spell) or 0 n = n + 1 end
    if n > 0 then out[item] = sub end
  end
  return out
end
"""

INTESTAZIONE = """---------------------------------------------------------------------------
-- %s
--
-- GENERATO da tools/estrai_db.py: non modificare a mano.
-- Dati: database di pfQuest (https://github.com/shagu/pfQuest), di Shagu,
-- licenza MIT. Solo inglese. Vedi CREDITS.txt.
--
-- Le chiavi sono corte perche' il file sta in memoria tutto il tempo:
--   c = posizioni { x, y, id zona }   l = livello   f = fazione ("A", "H", "AH")
--   quest: s = chi la da', e = chi la chiude, o = obiettivi, m = livello minimo,
--          r = maschera delle razze, c = maschera delle classi
--   dentro: U = PNG, O = oggetto del mondo, I = oggetto, IR = oggetto richiesto,
--           A = areatrigger, Z = zona
---------------------------------------------------------------------------
local G = Grafite
G.DATI = G.DATI or {}
"""


def main():
    if not os.path.isdir(PF):
        sys.exit("manca pfQuest/db: serve la cartella di pfQuest in %s" % ROOT)
    lua = L.LuaRuntime(unpack_returned_tuples=True)
    g = lua.globals()
    # Lua 5.1 non ha "loadstring in un ambiente": basta eseguire i file,
    # sono solo assegnamenti di tabelle su pfDB.
    for name in DB_FILES:
        p = os.path.join(PF, name)
        with open(p, encoding="utf-8") as f:
            lua.execute(f.read())
    for name in LOC_FILES:
        p = os.path.join(PF, LOCALE, name)
        with open(p, encoding="utf-8") as f:
            lua.execute(f.read())
    # le icone dei filoni: serve LOCALE dentro Lua
    lua.execute("LOCALE = " + repr(LOCALE).replace("'", '"'))
    lua.execute(ICONE)
    with open(os.path.join(ROOT, "pfQuest", "icons.lua"), encoding="utf-8") as f:
        lua.execute(f.read())
    lua.execute(SER)
    lua.execute(TRASF)
    pf = g.pfDB

    def loc(kind):
        return pf[kind][LOCALE]

    conta, ser = g.Conta, g.SerTop
    pezzi = []   # (file, [(nome tabella, valore, quante voci)])

    # --- zone, dimensioni, servizi, areatrigger ---------------------------
    # le sedici liste di meta.lua: servizi delle citta', filoni, erbe, forzieri,
    # rari, pietre dei ritrovi, pesca. Sono 25 KB in tutto: si tengono tutte.
    tieni = lua.eval("setmetatable({}, { __index = function() return true end })")
    pezzi.append(("db_zone.lua", "zone del mondo, dimensioni in iarde, servizi, areatrigger", [
        ("zone", g.Nomi(loc("zones"))),
        ("iarde", g.Minimappa(pf["minimap"])),
        ("meta", g.Meta(pf["meta"], tieni)),
        ("atrig", g.AreaTrigger(pf["areatrigger"]["data"])),
        ("icone", g.Icone()),
    ]))

    # --- PNG ---------------------------------------------------------------
    pezzi.append(("db_png.lua", "PNG: dove stanno, che livello hanno, come si chiamano", [
        ("png", g.Spawns(pf["units"]["data"])),
        ("pngn", g.Nomi(loc("units"))),
    ]))

    # --- oggetti del mondo -------------------------------------------------
    pezzi.append(("db_oggetti.lua", "oggetti del mondo: forzieri, erbe, filoni, porte", [
        ("ogg", g.Spawns(pf["objects"]["data"])),
        ("oggn", g.Nomi(loc("objects"))),
    ]))

    # --- quest -------------------------------------------------------------
    pezzi.append(("db_quest.lua", "quest: chi le da', chi le chiude, gli obiettivi", [
        ("quest", g.Quests(pf["quests"]["data"])),
        ("questn", g.QuestLoc(loc("quests"))),
        ("itemreq", g.ItemReq(pf["quests-itemreq"]["data"])),
    ]))

    # --- oggetti e provenienza --------------------------------------------
    pezzi.append(("db_drop.lua", "oggetti: da chi cadono, chi li vende, come si chiamano", [
        ("item", g.Drop(pf["items"]["data"], True)),
        ("itemn", g.Nomi(loc("items"))),
        ("refloot", g.Drop(pf["refloot"]["data"], True)),
    ]))

    # le immagini: freccia, segnalini, icone dei servizi e dei filoni.
    # Sono di pfQuest (MIT, Shagu) e Grafite le disegna tali e quali.
    img_src = os.path.join(ROOT, "pfQuest", "img")
    img_dst = os.path.join(ROOT, "Images", "pf")
    if os.path.isdir(img_src):
        if os.path.isdir(img_dst):
            shutil.rmtree(img_dst)
        shutil.copytree(img_src, img_dst)
        n = sum(len(f) for _, _, f in os.walk(img_dst))
        kb = sum(os.path.getsize(os.path.join(d, f))
                 for d, _, fs in os.walk(img_dst) for f in fs) / 1024.0
        print("Images/pf        %8.0f KB   %d immagini" % (kb, n))

    tot = 0
    for fname, titolo, tabelle in pezzi:
        parti = [INTESTAZIONE % titolo]
        righe = []
        for nome, val in tabelle:
            righe.append("G.DATI.%s = %s" % (nome, ser(val)))
        parti.append("\n".join(righe) + "\n")
        testo = "\n".join(parti)
        p = os.path.join(OUT, fname)
        with open(p, "w", encoding="utf-8", newline="\n") as f:
            f.write(testo)
        kb = len(testo.encode("utf-8")) / 1024.0
        tot = tot + kb
        print("%-16s %8.0f KB   %s" % (fname, kb,
              "  ".join("%s: %d" % (n, conta(v)) for n, v in tabelle)))
    print("%-16s %8.0f KB" % ("in tutto", tot))


if __name__ == "__main__":
    main()
