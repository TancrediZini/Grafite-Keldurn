local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local gf = SlashCmdList["GRAFITE"]
local function plain(s) return (string.gsub(string.gsub(s or "", "|c%x%x%x%x%x%x%x%x", ""), "|r", "")) end
local win = find(function(f) return f._kind == "Frame" and f._w == 620 end)
local bigv = find(function(f) return f._parent == win and f._scripts.OnMouseWheel end)
bigv._fill = { w = 588, h = 384 }
local mini = find(function(f) return f._kind == "Frame" and f._w == 228 end)
local smallv = find(function(f) return f._parent == mini and f._w == 220 and f._h == 220 end)
smallv._fill = { w = 220, h = 220 }
-- anteprima dungeon dal pannello e apertura mappa
gf("dungeon wailing"); tick(21, 0.05)
local rs = panelRows()
for _, r in ipairs(rs) do if string.find(r.txt, "Apri la mappa") then r.f._scripts.OnClick(r.f, "LeftButton") end end
tick(10, 0.05)
local function img(view)
  for _, f in ipairs(_allFrames) do if f._parent == view and f._kind == "Texture" and f._shown and f._tex and string.find(f._tex, "Images") then return f._tex end end
end
local function tiles(view)
  local n = 0
  for _, f in ipairs(_allFrames) do if f._parent == view and f._kind == "Texture" and f._shown and f._tex and string.find(f._tex, "WorldMap") then n = n + 1 end end
  return n
end
local function show(view, label)
  local t
  for _, f in ipairs(_allFrames) do if f._parent == view and f._kind == "Texture" and f._shown and f._tex and string.find(f._tex, "Images") then t = f end end
  local tiles = 0
  for _, f in ipairs(_allFrames) do if f._parent == view and f._kind == "Texture" and f._shown and f._tex and string.find(f._tex, "WorldMap") then tiles = tiles + 1 end end
  print(label, "atlas:", t and t._tex, t and (t._w .. "x" .. t._h), "tessere visibili:", tiles)
end
show(bigv, "GRANDE anteprima")
_check(img(bigv) and string.find(img(bigv), "Grafite", 1, true) and string.find(img(bigv), "WailingCaverns$") and tiles(bigv) == 0,
       "Apri la mappa: l'immagine di Atlas dentro Grafite, senza le tessere della zona")
local legenda
for _, f in ipairs(_allFrames) do if f._kind == "FontString" and f._shown and f._text and string.find(f._text, "Mappa 1 di") then legenda = f._text print("LEGENDA:\n" .. f._text) end end
_check(legenda and string.find(legenda, "3) Lady Anacondra", 1, true) and string.find(legenda, "Mappa 1 di 2", 1, true),
       "la legenda della mappa, coi numeri dei boss")
for _, f in ipairs(_allFrames) do if f._kind == "FontString" and f._parent == win and f._text and string.find(f._text, "^Grafite") then print("TITOLO:", f._text) end end
-- mappa successiva (ingresso)
local nextBtn
for _, f in ipairs(_allFrames) do if f._parent == win and f._kind == "Button" and f.tip and f.tip[1] == "Zona successiva" then nextBtn = f end end
nextBtn._scripts.OnClick(); tick(5, 0.05); show(bigv, "dopo Zona >")
_check(img(bigv) and string.find(img(bigv), "WailingCavernsEnt$"), "Zona > su un dungeon: la mappa dell'ingresso")
-- su di me: torna alla zona
for _, f in ipairs(_allFrames) do if f._parent == win and f._kind == "Button" and f.tip and f.tip[1] == "Torna alla tua posizione" then f._scripts.OnClick() end end
tick(10, 0.05); show(bigv, "su di me")
_check(img(bigv) == nil and tiles(bigv) == 12, "Su di me: si torna alla zona")
-- entro nel dungeon
_player.zone = "Wailing Caverns"; core._scripts.OnEvent(core, "ZONE_CHANGED_NEW_AREA"); tick(30, 0.05)
show(bigv, "GRANDE dentro"); show(smallv, "MINI dentro")
_check(img(bigv) and string.find(img(bigv), "WailingCaverns$") and img(smallv) and string.find(img(smallv), "WailingCaverns$"),
       "dentro il dungeon: la sua mappa sulla mappa grande e sulla minimappa")
core._scripts.OnEvent(core, "CHAT_MSG_COMBAT_HOSTILE_DEATH", "Lady Anacondra dies."); tick(40, 0.05)
local dentro
for _, f in ipairs(_allFrames) do if f._kind == "FontString" and f._shown and f._text and string.find(f._text, "ucciso") and string.find(f._text, "Entrance") then dentro = f._text print("LEGENDA dentro:\n" .. f._text) end end
_check(dentro and string.find(plain(dentro), "3) Lady Anacondra (ucciso)", 1, true), "il boss ucciso si segna anche nella legenda")
panelRows()
_player.zone = "The Barrens"; core._scripts.OnEvent(core, "ZONE_CHANGED_NEW_AREA"); tick(30, 0.05)
show(bigv, "GRANDE fuori"); show(smallv, "MINI fuori")
_check(img(bigv) == nil and tiles(bigv) == 12 and img(smallv) == nil and tiles(smallv) >= 1, "uscendo tornano le mappe della zona")
-- un altro dungeon: la mappa c'e' sempre, i dati di Atlas sono dentro Grafite
gf("dungeon ragefire"); tick(21, 0.05)
local riga = false
for _, r in ipairs(panelRows()) do if string.find(r.txt, "Apri la mappa") then riga = true end end
print("riga della mappa per Ragefire Chasm:", riga)
_check(riga, "ogni dungeon ha la sua mappa: anche Ragefire Chasm")
