-- Misure: dove stanno davvero i PNG (Fase 4). Parlando con un PNG la tua
-- posizione e' la sua; Grafite la confronta col database.
-- Nel database: Gazrog 51.9, 30.3; Nalpak 46.0, 35.7 (The Barrens).
local G = Grafite
local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local gf = SlashCmdList["GRAFITE"]
local function plain(s) return (string.gsub(string.gsub(s or "", "|c%x%x%x%x%x%x%x%x", ""), "|r", "")) end
local function chatHas(txt)
  for _, m in ipairs(_chat) do if string.find(plain(m), txt, 1, true) then return true end end
end
-- parli con un PNG stando a x, y (in percentuale)
local function parla(nome, x, y, evento)
  _player.x, _player.y = x / 100, y / 100
  tick(10, 0.05)
  _npc = nome
  core._scripts.OnEvent(core, evento or "GOSSIP_SHOW")
end

-- 1. Gazrog dove dice il database: misura salvata, nessun avviso
local prima = table.getn(_chat)
parla("Gazrog", 51.9, 30.3, "QUEST_COMPLETE")
local m = GrafiteDB.misure and GrafiteDB.misure["The Barrens|Gazrog"]
print("Gazrog:", m and m.d, m and m.dbx, m and m.dby)
_check(m and m.d < 1 and m.dbx == 51.9 and m.dby == 30.3, "Gazrog dove dice il database: scarto zero")
_check(table.getn(_chat) == prima, "sotto le 10 iarde nessun avviso")

-- 2. Nalpak 0.4% piu' a est e 0.6% piu' a sud: 40.5 e 40.5 iarde, 57 in
-- diagonale verso sud-est (Barrens 10133 x 6756 iarde)
parla("Nalpak", 46.4, 36.3, "QUEST_DETAIL")
m = GrafiteDB.misure["The Barrens|Nalpak"]
print("Nalpak:", m.d, m.x, m.y)
_check(math.floor(m.d + 0.5) == 57, "scarto di 57 iarde")
_check(chatHas("Nalpak non e' dove dice il database: 57 iarde piu' a SE (database 46.0, 35.7; qui 46.4, 36.3)"),
       "avviso con lo scarto, la direzione e le due posizioni")
-- un secondo dialogo con lo stesso PNG, nello stesso punto: nessun avviso nuovo
local n = table.getn(_chat)
parla("Nalpak", 46.4, 36.3, "MERCHANT_SHOW")
_check(table.getn(_chat) == n, "un avviso per PNG a sessione")
_check(not G.X.Cammina("The Barrens", "Nalpak"), "stesso punto due volte: non si sposta")

-- 3. un PNG che il database non conosce, o nessun PNG: niente
_npc = "Qualcuno Che Non Esiste"
core._scripts.OnEvent(core, "GOSSIP_SHOW")
_check(GrafiteDB.misure["The Barrens|Qualcuno Che Non Esiste"] == nil, "PNG sconosciuto: nessuna misura")
_npc = nil
core._scripts.OnEvent(core, "GOSSIP_SHOW")

-- 4. /gf misure: lo scarto medio e lo spostamento comune della zona
gf("misure")
_check(chatHas("The Barrens: 2 PNG, scarto medio 29 iarde"), "/gf misure: scarto medio della zona")
_check(chatHas("Nalpak: 57 iarde SE (database 46.0, 35.7; misurato 46.4, 36.3)"), "/gf misure: la riga di ogni PNG")

-- 5. PNG che si spostano.
-- Imparato: Gazrog misurato una seconda volta 30 iarde piu' in la'.
parla("Gazrog", 52.2, 30.3)
_check(G.X.Cammina("The Barrens", "Gazrog"), "lo stesso PNG in due posti lontani: si sposta")
-- Dall'elenco: Lizzarik, il goblin che gira per il Barrens, e' in
-- data/db_cammina.lua. Lontano dal suo punto: nessun avviso.
local lid = G.DBIds("pngn", "Lizzarik")[1]
_check(lid and G.DATI.cammina[lid], "Lizzarik e' fra i PNG che si spostano")
local lc = G.EntryCoords(lid)[1]
n = table.getn(_chat)
parla("Lizzarik", lc[1] + 2, lc[2] + 2)
_check(GrafiteDB.misure["The Barrens|Lizzarik"] and table.getn(_chat) == n, "PNG che si sposta: misura salvata, nessun avviso")
-- /gf misure li elenca col loro segno, ma non li conta nelle medie
_chat = {}
gf("misure")
_check(chatHas("The Barrens: 1 PNG, scarto medio 57 iarde"), "chi si sposta non entra nelle medie")
_check(chatHas("(si sposta)"), "/gf misure segna chi si sposta")

-- 6. sulla freccia e nei tooltip: "(si sposta)"
_check(string.find(plain(G.NodeDesc({ spawn = "Lizzarik", kind = "turnin", cammina = true })), "Consegna a Lizzarik (si sposta)", 1, true),
       "tooltip del segnalino: si sposta")
-- il segno arriva dai nodi del database: Gazrog finto fra quelli che si spostano
G.DATI.cammina[3464] = 1
G.InvalidateDB()
local g
for _, nd in ipairs(G.AllNodes()[G.DBZoneId("The Barrens")] or {}) do
  if nd.spawn == "Gazrog" and nd.kind == "turnin" then g = nd end
end
_check(g and g.cammina, "il nodo del database di un PNG che si sposta lo dice")
G.DATI.cammina[3464] = nil
G.InvalidateDB()

-- 7. /gf misure azzera: via misure, correzioni e PNG che si spostano imparati
gf("misure azzera")
_check(next(GrafiteDB.misure) == nil and next(GrafiteDB.cammina) == nil and not G.X.Cammina("The Barrens", "Gazrog"),
       "/gf misure azzera")
_check(G.X.Cammina("The Barrens", "Lizzarik"), "l'elenco di Grafite resta")
gf("misure")
_check(chatHas("nessuna misura"), "/gf misure senza misure")
_player.x, _player.y = 0.5, 0.5
