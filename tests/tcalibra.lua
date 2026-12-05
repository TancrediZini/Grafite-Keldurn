-- Mappe del client di Keldurn diverse da quelle del 1.12 (Fase 4, 0.9.12).
-- Stonetalon: dieci PNG misurati in gioco dall'utente stavano 41-167 iarde
-- lontano dal punto del database; con la correzione di Grafite 1-10.
local G = Grafite
local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local function plain(s) return (string.gsub(string.gsub(s or "", "|c%x%x%x%x%x%x%x%x", ""), "|r", "")) end
local function chatHas(txt)
  for _, m in ipairs(_chat) do if string.find(plain(m), txt, 1, true) then return true end end
end
local ST = "Stonetalon Mountains"

-- le misure dell'utente: punto del database (1.12) e dove stava davvero
local MISURE = {
  { "Veenix", 58.2, 51.7, 59.0, 55.0 }, { "Ziz Fizziks", 59.0, 62.6, 59.6, 63.5 },
  { "Innkeeper Jayka", 47.5, 62.1, 50.2, 63.5 }, { "Maggran Earthbinder", 47.2, 61.2, 50.0, 62.7 },
  { "Krond", 46.2, 58.4, 49.2, 60.6 }, { "Grawnal", 45.9, 58.7, 49.0, 60.7 },
  { "Braelyn Firehand", 45.9, 60.4, 49.0, 62.1 }, { "Tharm", 45.1, 59.8, 48.3, 61.6 },
  { "Kulwia", 45.4, 59.3, 48.4, 61.2 }, { "Borand", 45.4, 59.1, 48.5, 61.0 },
}

-- 1. la correzione di Grafite per Stonetalon: ogni PNG a meno di 11 iarde
local zd = G.ZoneData(ST)
print("Stonetalon sul client di Keldurn:", zd.w, "x", zd.h)
_check(math.floor(zd.w) == 5982 and math.floor(zd.h) == 4078, "le dimensioni della mappa di Keldurn")
local peggio = 0
for _, m in ipairs(MISURE) do
  local cx, cy = G.FromDB(ST, m[2], m[3])
  local d = G.Dist(ST, cx, cy, ST, m[4], m[5])
  if d > peggio then peggio = d end
  print(string.format("  %-20s database %.1f, %.1f -> %.1f, %.1f  (misurato %.1f, %.1f: %.1f iarde)", m[1], m[2], m[3], cx, cy, m[4], m[5], d))
end
-- 13 iarde e non 10: sulla mappa di Keldurn le iarde per punto sono il 22%
-- in piu'. Il peggiore e' Ziz Fizziks (12.4), che per Wowhead ha due posizioni.
_check(peggio < 13, "con la correzione ogni PNG misurato sta entro 13 iarde")

-- 2. dove la mappa e' la stessa (Barrens) non cambia niente
local bx, by = G.FromDB("The Barrens", 51.9, 30.3)
_check(bx == 51.9 and by == 30.3 and G.ZoneData("The Barrens").w == 10133.34, "Barrens: nessuna correzione")

-- 3. anche i servizi del database passano dalla correzione: la locanda di
-- Sun Rock Retreat sta dove l'utente ha trovato Innkeeper Jayka
local jayka
for _, s in ipairs(G.ZonePoints(ST).services) do if s.name == "Innkeeper Jayka" then jayka = s end end
print("Innkeeper Jayka fra i servizi:", jayka and jayka.x, jayka and jayka.y)
_check(jayka and G.Dist(ST, jayka.x, jayka.y, ST, 50.2, 63.5) < 10, "servizi di Stonetalon sulla mappa del client")

-- 4. dalle stesse misure X.Calibra ritrova la correzione di Grafite
GrafiteDB.misure = {}
for _, m in ipairs(MISURE) do
  GrafiteDB.misure[ST .. "|" .. m[1]] = { zone = ST, name = m[1], dbx = m[2], dby = m[3], x = m[4], y = m[5] }
end
local fix, n, prima, dopo = G.X.Calibra(ST)
print("X.Calibra su Stonetalon:", fix and table.concat(fix, ", "), n, prima, dopo)
_check(fix and n == 10 and prima > 100 and dopo < 6, "dieci PNG, scarto mediano da oltre 100 a meno di 6 iarde")
local f0 = G.MAPFIX[ST]
for i = 1, 4 do _check(math.abs(fix[i] - f0[i]) < 1, "X.Calibra rifa' la correzione scritta in Grafite") end
GrafiteDB.misure = {}

-- 5. tutto il percorso dei dati: con una correzione (finta) sul Barrens, il
-- nodo di Gazrog, che consegna Raptor Thieves, si sposta come deve
local function gazrog()
  for _, nd in ipairs(G.AllNodes()[G.DBZoneId("The Barrens")] or {}) do
    if nd.spawn == "Gazrog" and nd.kind == "turnin" then return nd end
  end
end
local e = G.WORLD["The Barrens"]
GrafiteDB.mapfix = { ["The Barrens"] = { e[3] * 2, e[4] * 2, e[5], e[6] } }   -- mappa grande il doppio
G.X.MapsChanged()
local g = gazrog()
print("Gazrog con la mappa grande il doppio:", g and g.x, g and g.y)
_check(g and math.abs(g.x - 51.9 / 2) < 0.01 and math.abs(g.y - 30.3 / 2) < 0.01, "i nodi del database seguono la correzione")
GrafiteDB.mapfix = {}
G.X.MapsChanged()
g = gazrog()
_check(g and g.x == 51.9 and g.y == 30.3, "tolta la correzione, i nodi tornano come prima")

-- 6. una zona senza correzione predefinita: Ashenvale. PNG spostati con una
-- trasformazione nota (0.9 x database + 4 su ogni asse), piu' uno che cammina
-- e sta da tutt'altra parte. Grafite deve ricavare la correzione da solo.
local AV = "Ashenvale"
local zid = G.DBZoneId(AV)
local cand = {}
for id, d in pairs(G.DATI.png) do
  local nm = G.DATI.pngn[id]
  -- solo PNG fermi: quelli che si spostano (data/db_cammina.lua, per esempio
  -- Lady Vespia, un raro che compare in piu' punti) si provano a parte
  if d.c and table.getn(d.c) == 1 and d.c[1][3] == zid and nm and table.getn(G.DBIds("pngn", nm)) == 1
     and not G.DATI.cammina[id] then
    table.insert(cand, { name = nm, x = d.c[1][1], y = d.c[1][2] })
  end
end
-- cinque PNG ben distribuiti: i piu' a ovest, est, nord, sud, e uno in mezzo
local function estremo(cmp) local b for _, c in ipairs(cand) do if not b or cmp(c, b) then b = c end end return b end
local scelti = {
  estremo(function(a, b) return a.x < b.x end), estremo(function(a, b) return a.x > b.x end),
  estremo(function(a, b) return a.y < b.y end), estremo(function(a, b) return a.y > b.y end),
  estremo(function(a, b) return math.abs(a.x - 50) + math.abs(a.y - 50) < math.abs(b.x - 50) + math.abs(b.y - 50) end),
}
local function parla(nm, x, y)
  _player.zone, _player.x, _player.y = AV, x / 100, y / 100
  core._scripts.OnEvent(core, "ZONE_CHANGED_NEW_AREA"); tick(5, 0.05)
  _npc = nm
  core._scripts.OnEvent(core, "GOSSIP_SHOW")
end
for i, c in ipairs(scelti) do
  print(string.format("  %s  %.1f, %.1f", c.name, c.x, c.y))
  parla(c.name, 0.9 * c.x + 4, 0.9 * c.y + 4)
  if i == 2 then
    _check(GrafiteDB.mapfix[AV] == nil, "con due PNG non si calibra")
  end
end
-- due PNG che camminano: uno fermato lontanissimo dal punto di comparsa
-- (10% della zona, ~700 iarde), uno poco lontano (0.5% e 0.5%, ~40 iarde,
-- il caso piu' insidioso). Tutti e due devono essere scartati.
local ultimi = {}
for _, c in ipairs(cand) do
  local nuovo = true
  for _, s in ipairs(scelti) do if s.name == c.name then nuovo = false end end
  if nuovo and c.x > 20 and c.x < 80 and c.y > 20 and c.y < 80 then table.insert(ultimi, c) end
  if table.getn(ultimi) == 2 then break end
end
local ultimo = ultimi[1]
parla(ultimi[1].name, 0.9 * ultimi[1].x + 4 + 10, 0.9 * ultimi[1].y + 4)
parla(ultimi[2].name, 0.9 * ultimi[2].x + 4 + 0.5, 0.9 * ultimi[2].y + 4 + 0.5)
local af = GrafiteDB.mapfix[AV]
print("correzione imparata per Ashenvale:", af and table.concat(af, ", "))
_check(af, "dopo cinque PNG ben distribuiti la correzione si impara da sola")
_check(chatHas("Ashenvale: la mappa di Keldurn non coincide con quella del database. Corretti tutti i punti della zona"),
       "e lo si dice una volta")
-- un PNG che non e' servito a calcolarla: deve cadere dove la trasformazione dice
local prova
for _, c in ipairs(cand) do
  local usato = (c.name == ultimi[1].name or c.name == ultimi[2].name)
  for _, s in ipairs(scelti) do if s.name == c.name then usato = true end end
  if not usato and c.x > 20 and c.x < 80 then prova = c break end
end
local px, py = G.FromDB(AV, prova.x, prova.y)
print(string.format("controllo su %s: %.2f, %.2f (atteso %.2f, %.2f)", prova.name, px, py, 0.9 * prova.x + 4, 0.9 * prova.y + 4))
_check(math.abs(px - (0.9 * prova.x + 4)) < 0.1 and math.abs(py - (0.9 * prova.y + 4)) < 0.1,
       "la correzione imparata vale anche per i PNG non misurati (i PNG che camminano sono stati scartati)")

-- Lady Vespia e' nell'elenco dei PNG che si spostano. Misurata a ~10 iarde da
-- dove la correzione la mette: abbastanza vicino perche' lo scarto delle
-- misure fuori posto (oltre 20 iarde) la tenga. A tenerla fuori deve essere
-- l'elenco, non quello: se entrasse, i PNG usati sarebbero 6.
local primaFix = GrafiteDB.mapfix[AV]
local vid = G.DBIds("pngn", "Lady Vespia")[1]
_check(vid and G.DATI.cammina[vid], "Lady Vespia e' fra i PNG che si spostano")
local vc = G.EntryCoords(vid)[1]
parla("Lady Vespia", 0.9 * vc[1] + 4 + 0.15, 0.9 * vc[2] + 4 + 0.1)
local _, nV = G.X.Calibra(AV)
_check(nV == 5 and GrafiteDB.mapfix[AV] == primaFix, "un PNG che si sposta non entra nella correzione")
GrafiteDB.misure[AV .. "|Lady Vespia"] = nil

-- troppi PNG che camminano: la zona non si calibra. Cinque PNG ben messi e
-- quattro fermati a caso: meno del 60% sta sulla retta.
local _, nOk = G.X.Calibra(AV)
print("PNG usati per la correzione:", nOk)
_check(nOk == 5, "i due PNG che camminano sono fuori dal conto")
local caos = 0
for _, c in ipairs(cand) do
  local usato = false
  for _, s in ipairs(scelti) do if s.name == c.name then usato = true end end
  if not usato and caos < 4 then
    caos = caos + 1
    GrafiteDB.misure[AV .. "|" .. c.name] = { zone = AV, name = c.name, dbx = c.x, dby = c.y,
      x = 0.9 * c.x + 4 + 3 * caos, y = 0.9 * c.y + 4 - 2 * caos }
  end
end
_check(G.X.Calibra(AV) == nil, "troppe misure fuori posto: nessuna correzione")

-- 7. dove la mappa coincide (Barrens) le misure non producono correzioni
GrafiteDB.misure = {}
for _, nm in ipairs({ "Gazrog", "Nalpak", "Devrak", "Thork" }) do
  local id = G.DBIds("pngn", nm)[1]
  local c = id and G.EntryCoords(id)[1]
  if c then GrafiteDB.misure["The Barrens|" .. nm] = { zone = "The Barrens", name = nm, dbx = c[1], dby = c[2], x = c[1] + 0.05, y = c[2] - 0.05 } end
end
_check(G.X.Calibra("The Barrens") == nil, "Barrens: la mappa coincide, nessuna correzione")

-- /gf misure ricalcola lo scarto con la correzione di adesso: una misura di
-- Stonetalon presa con la 0.9.11 (scarto salvato 141 iarde) ne mostra 5
GrafiteDB.misure = { [ST .. "|Innkeeper Jayka"] = { zone = ST, name = "Innkeeper Jayka",
  dbx = 47.5, dby = 62.1, x = 50.2, y = 63.5, d = 141, dx = 132, dy = 46 } }
_player.zone = ST
SlashCmdList["GRAFITE"]("misure tutte")
_check(chatHas("Stonetalon Mountains: 1 PNG, scarto medio 5 iarde") and chatHas("correzione di Grafite: la mappa di Keldurn qui e' 5982 x 4079 iarde"),
       "/gf misure: scarto ricalcolato e correzione della zona")

-- /gf misure azzera toglie anche le correzioni imparate, non quella di Grafite
SlashCmdList["GRAFITE"]("misure azzera")
_check(GrafiteDB.mapfix[AV] == nil and G.MapFix(ST) ~= nil, "/gf misure azzera: via quelle imparate, resta quella di Grafite")
_player.zone, _player.x, _player.y = "The Barrens", 0.5, 0.5
core._scripts.OnEvent(core, "ZONE_CHANGED_NEW_AREA"); tick(5, 0.05)
