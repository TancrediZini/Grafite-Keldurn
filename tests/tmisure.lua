-- Misure: dove stanno davvero i PNG (Fase 4, primo passo). Parlando con un
-- PNG la tua posizione e' la sua; Grafite la confronta col database.
-- Gazrog nel database: The Barrens 51.9, 30.3.
local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local gf = SlashCmdList["GRAFITE"]
local function plain(s) return (string.gsub(string.gsub(s or "", "|c%x%x%x%x%x%x%x%x", ""), "|r", "")) end
local function chatHas(txt)
  for _, m in ipairs(_chat) do if string.find(plain(m), txt, 1, true) then return true end end
end
local function dialogo(evento)
  core._scripts.OnEvent(core, evento)
end

-- accanto a Gazrog dove dice il database: misura salvata, nessun avviso
_player.x, _player.y = 0.519, 0.303
tick(10, 0.05)
_npc = "Gazrog"
local prima = table.getn(_chat)
dialogo("QUEST_COMPLETE")
local m = GrafiteDB.misure and GrafiteDB.misure["The Barrens|Gazrog"]
print("misura:", m and m.d, m and m.dbx, m and m.dby)
_check(m and m.d < 1 and m.dbx == 51.9 and m.dby == 30.3, "Gazrog dove dice il database: scarto zero")
_check(table.getn(_chat) == prima, "sotto le 10 iarde nessun avviso")

-- Gazrog 0.4% piu' a est e 0.6% piu' a sud: 40.5 e 40.5 iarde, 57 in
-- diagonale verso sud-est (Barrens 10133 x 6756 iarde)
_player.x, _player.y = 0.523, 0.309
tick(10, 0.05)
dialogo("GOSSIP_SHOW")
m = GrafiteDB.misure["The Barrens|Gazrog"]
print("misura:", m.d, m.x, m.y)
_check(math.floor(m.d + 0.5) == 57, "scarto di 57 iarde")
_check(chatHas("Gazrog non e' dove dice il database: 57 iarde piu' a SE (database 51.9, 30.3; qui 52.3, 30.9)"),
       "avviso con lo scarto, la direzione e le due posizioni")
-- un secondo dialogo con lo stesso PNG non ripete l'avviso
local n = table.getn(_chat)
dialogo("MERCHANT_SHOW")
_check(table.getn(_chat) == n, "un avviso per PNG a sessione")

-- un PNG che il database non conosce, o nessun PNG: niente
_npc = "Qualcuno Che Non Esiste"
dialogo("GOSSIP_SHOW")
_check(GrafiteDB.misure["The Barrens|Qualcuno Che Non Esiste"] == nil, "PNG sconosciuto: nessuna misura")
_npc = nil
dialogo("GOSSIP_SHOW")

-- un secondo PNG nella stessa zona, spostato nello stesso verso: lo
-- spostamento comune e' grande quanto lo scarto medio (sistematico)
_player.x, _player.y = 0.464, 0.363          -- Nalpak nel database: 46.0, 35.7
tick(10, 0.05)
_npc = "Nalpak"
dialogo("QUEST_DETAIL")
gf("misure")
_check(chatHas("The Barrens: 2 PNG, scarto medio 57 iarde, spostamento comune 57 iarde SE"),
       "/gf misure: due misure nello stesso verso, spostamento comune pari allo scarto")
_check(chatHas("Gazrog: 57 iarde SE (database 51.9, 30.3; misurato 52.3, 30.9)"), "/gf misure: la riga di ogni PNG")
gf("misure azzera")
_check(GrafiteDB.misure and next(GrafiteDB.misure) == nil, "/gf misure azzera")
gf("misure")
_check(chatHas("nessuna misura"), "/gf misure senza misure")
