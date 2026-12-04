-- Guida di livellamento, dungeon con AtlasQuest e AtlasLoot, voli e consiglio
-- di volo, bottino all'ora, focolare, percorso sulla mappa grande.
local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local gf = SlashCmdList["GRAFITE"]
local function plain(s) return (string.gsub(string.gsub(s or "", "|c%x%x%x%x%x%x%x%x", ""), "|r", "")) end
local function has(rs, txt)
  for _, r in ipairs(rs) do if string.find(plain(r.txt), txt, 1, true) then return plain(r.txt) end end
end
local function chatHas(txt)
  for _, m in ipairs(_chat) do if string.find(plain(m), txt, 1, true) then return true end end
end
local function arrow() return plain(arrowText()) end

-- guida nel pannello: sezione 21-23 del Barrens per un Tauren
gf("guida"); tick(21, 0.05)
local rs = panelDump("GUIDA")
_check(has(rs, "> 1) fly to ct.") and has(rs, "Metti la freccia sulla guida"), "la guida nel pannello, al passo 1")
-- freccia sulla guida (pulsante Freccia: Quest -> Guida)
local pa = find(function(f) return f._kind == "Button" and f._w == 96 end)
pa._scripts.OnClick(); tick(21, 0.05)
print("FRECCIA guida:", arrowText())
_check(string.find(arrow(), "ON Guida 1) | fly to ct. | nessuna coordinata", 1, true), "passo senza coordinate: si segue il testo")
gf("avanti"); tick(21, 0.05); print("avanti:", arrowText())
gf("avanti"); tick(21, 0.05); print("avanti:", arrowText())
gf("avanti"); tick(21, 0.05); print("avanti:", arrowText())
_check(string.find(arrow(), "ON Guida 4)", 1, true), "/gf avanti: passo 4")
-- il passo 5 ha "(by 45.62)": 45,62 nel Barrens, da 50,50 sono 507 iarde a
-- ovest e 811 a sud, 956 in diagonale (conto fatto a mano)
gf("avanti"); tick(21, 0.05); print("passo 5 (by 45.62):", arrowText())
_check(string.find(arrow(), "ON Guida 5)", 1, true) and string.find(arrow(), "956 yd SO", 1, true),
       "passo con le coordinate nel testo: la freccia ci punta")
pa._scripts.OnClick(); tick(21, 0.05); print("freccia spenta:", arrowText())
_check(string.find(arrow(), "^OFF"), "pulsante Freccia: Guida -> spenta")
pa._scripts.OnClick(); tick(21, 0.05); print("freccia quest:", arrowText())
_check(string.find(arrow(), "ON Plainstrider Menace", 1, true), "pulsante Freccia: spenta -> Quest")
gf("guida")

-- dungeon con AtlasQuest e AtlasLoot
gf("dungeon wailing"); tick(21, 0.05)
rs = panelDump("DUNGEON")
-- 12 boss, di cui 4 opzionali: il conteggio e' sugli 8 che contano
local headOK = false
for _, f in ipairs(_allFrames) do if f._kind == "FontString" and f._text == "boss 0/8" then headOK = true end end
_check(headOK, "titolo del pannello: boss 0/8 (i 4 opzionali non contano)")
_check(has(rs, "[17] Deviate Hides") and has(rs, "da prendere"), "quest del dungeon da AtlasQuest")
local lines = {} GameTooltip.AddLine = function(s, t) table.insert(lines, t) end
for _, r in ipairs(rs) do if string.find(r.txt, "Lady Anacondra") then r.f._scripts.OnEnter() end end
print("TIP boss: " .. table.concat(lines, " / "))
_check(string.find(plain(table.concat(lines, " / ")), "Belt of the Fang 8.63%", 1, true), "tooltip del boss col bottino")
lines = {}
for _, r in ipairs(rs) do if string.find(r.txt, "Deviate Hides") then r.f._scripts.OnEnter() r.f._scripts.OnClick(r.f, "LeftButton") end end
print("TIP aq: " .. table.concat(lines, " / "))
_check(string.find(plain(table.concat(lines, " / ")), "Da: Nalpak", 1, true), "tooltip della quest: chi la da'")
-- Nalpak a 47,36: da 50,50 sono 304 iarde a ovest e 946 a nord, 994 in tutto
tick(21, 0.05); print("FRECCIA su Nalpak:", arrowText())
_check(string.find(arrow(), "ON Nalpak | Deviate Hides | 994 yd N", 1, true), "clic sulla quest: freccia su chi la da'")
gf("dungeon")

-- voli: la finestra del maestro di volo li registra
core._scripts.OnEvent(core, "TAXIMAP_OPENED"); gf("voli")
_check(chatHas("voli registrati: 2") and chatHas("Kalimdor: Crossroads, The Barrens; Thunder Bluff, Mulgore"),
       "TAXIMAP_OPENED registra i voli conosciuti")
gf("punto 30 30"); _player.x, _player.y = 0.52, 0.30; tick(45, 0.05)
_check(chatHas("freccia su 30.0, 30.0 (The Barrens)"), "/gf punto")
SlashCmdList["GRAFITE"]("auto")
gf("segui rite"); tick(45, 0.05); print("segui rite:", arrowText())
_check(string.find(arrow(), "ON Rite of Vision | Ambercorn (Mulgore)", 1, true), "/gf segui: freccia sulla quest scelta, anche in un'altra zona")

-- Il consiglio di volo, provato da solo (quello che succede col pannello lo
-- prova tfly.lua). Sotto le 1200 iarde non si vola mai; da Crossroads a
-- Thunder Bluff, per un punto accanto a Thunder Bluff, conviene.
local X, Dist = Grafite.X, Grafite.Dist
local corto = X.FlightHint("The Barrens", 52, 30, "The Barrens", 52, 45, Dist("The Barrens", 52, 30, "The Barrens", 52, 45))
print("volo per 1000 iarde:", tostring(corto))
_check(corto == nil, "consiglio di volo: sotto le 1200 iarde niente")
local dTB = Dist("The Barrens", 52, 30, "Mulgore", 38, 31)
local lungo = X.FlightHint("The Barrens", 52, 30, "Mulgore", 38, 31, dTB)
print("volo per Thunder Bluff (" .. math.floor(dTB) .. " iarde):", tostring(lungo))
-- A piedi 2892 iarde a 7 al secondo sono quasi 7 minuti; in volo: 45 iarde
-- fino al maestro, ~2740 di volo (x1.25 / 30 + 15 s), 153 dall'arrivo al
-- punto, poco piu' di 2 minuti e mezzo. Due cose che la prova ha scoperto
-- nella 0.9.10: il gioco finto metteva Thunder Bluff fuori da Mulgore, e
-- dopo il salto al Crossroads la velocita' risultava 455 iarde al secondo.
_check(lungo and string.find(lungo, "^Volo: Crossroads > Thunder Bluff"), "consiglio di volo: Crossroads > Thunder Bluff")
_check(Grafite.Speed() == nil or Grafite.Speed() < 50, "dopo un salto la velocita' non e' quella del salto")

-- bottino: 2s 34c raccolti piu' due Ruined Pelt da 5c (Keldurn Sell Price);
-- il Linen Cloth l'ha preso un altro e non conta
core._scripts.OnEvent(core, "CHAT_MSG_MONEY", "You loot 2 Silver, 34 Copper")
core._scripts.OnEvent(core, "CHAT_MSG_LOOT", "You receive loot: |cff9d9d9d|Hitem:4865:0:0:0|h[Ruined Pelt]|h|rx2.")
core._scripts.OnEvent(core, "CHAT_MSG_LOOT", "Gorm receives loot: |Hitem:2589:0:0:0|h[Linen Cloth]|h.")
tick(130, 1)
local info = find(function(f) return f._kind == "FontString" and f._text and string.find(f._text, "Borse") end)
print("INFO:\n" .. info._text)
_check(string.find(plain(info._text), "/ora", 1, true), "riga informazioni: bottino all'ora")
-- Pietra del focolare in ricarica da un minuto: ne mancano 59. (Fino alla
-- 0.9.9 la prova la metteva in ricarica "da 600 secondi" con l'orologio
-- finto a ~250: un inizio negativo, che il gioco non da' mai, e Grafite lo
-- scartava giustamente; la riga diceva "pronto" e la prova non se ne
-- accorgeva.)
_hsStart, _hsDur = GetTime() - 60, 3600; tick(3, 1); print("INFO focolare:\n" .. info._text)
_check(not string.find(plain(info._text), "Focolare pronto", 1, true) and string.find(plain(info._text), "Focolare ", 1, true),
       "focolare in ricarica: si dice quanto manca")
_hsStart, _hsDur = 0, 0; tick(3, 1)
_check(string.find(plain(info._text), "Focolare pronto", 1, true), "focolare carico: pronto")
lines = {}
find(function(f) return f._scripts and f._scripts.OnEnter and f._points[1] and f._points[1][2] == info end)._scripts.OnEnter()
local tip = plain(table.concat(lines, " / "))
print("TIP info: " .. tip)
_check(string.find(tip, "Oro raccolto: 2s 34c, oggetti (valore al mercante): 10c", 1, true),
       "tooltip della riga: oro e valore degli oggetti, solo i tuoi")
gf("consigli")
_check(chatHas("zone per il livello 22: The Barrens (10-25)") and chatHas("dungeon: Wailing Caverns (17-24)"), "/gf consigli")

-- Percorso sulla mappa grande. Da 50,50: il Plainstrider a pochi passi, poi
-- Gazrog al Crossroads, quasi 1350 iarde a nord: un tratto lungo, tanti puntini.
-- (Fino alla 0.9.9 la prova lo guardava dal Crossroads, dove i tre punti
-- sono vicini e i puntini erano uno.)
_player.x, _player.y = 0.50, 0.50
gf("auto"); gf("")
local win = find(function(f) return f._kind == "Frame" and f._w == 620 end)
local bigv = find(function(f) return f._parent == win and f._scripts.OnMouseWheel end)
bigv._fill = { w = 608, h = 384 }
tick(40, 0.05)
local dots = 0
for _, f in ipairs(_allFrames) do if f._kind == "Texture" and f._shown and f._w == 4 and f._parent and f._parent._parent == bigv then dots = dots + 1 end end
print("puntini percorso:", dots)
_check(dots >= 5, "percorso: un tratto lungo fa tanti puntini")
local titolo
for _, f in ipairs(_allFrames) do if f._kind == "FontString" and f._parent == win and f._text and string.find(f._text, "^Grafite") then titolo = plain(f._text) end end
print("TITOLO:", titolo)
_check(titolo == "Grafite - The Barrens (10-25)", "titolo della mappa grande con i livelli della zona")
