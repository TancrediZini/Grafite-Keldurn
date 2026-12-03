local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local gf = SlashCmdList["GRAFITE"]
-- guida nel pannello
gf("guida"); tick(21, 0.05); panelDump("GUIDA")
-- freccia sulla guida (pulsante Freccia: Quest -> Guida)
local pa = find(function(f) return f._kind == "Button" and f._w == 96 end)
pa._scripts.OnClick(); tick(21, 0.05)
print("FRECCIA guida:", arrowText())
gf("avanti"); tick(21, 0.05); print("avanti:", arrowText())
gf("avanti"); tick(21, 0.05); print("avanti (testo senza coord? no, 74.97):", arrowText())
gf("avanti"); tick(21, 0.05); print("passo 15 (barrens 35.27):", arrowText())
gf("avanti"); tick(21, 0.05); print("passo 16 (senza coordinate):", arrowText())
pa._scripts.OnClick(); tick(21, 0.05); print("freccia spenta:", arrowText())
pa._scripts.OnClick(); tick(21, 0.05); print("freccia quest:", arrowText())
gf("guida")
-- dungeon con AtlasQuest e AtlasLoot
gf("dungeon wailing"); tick(21, 0.05)
local rs = panelDump("DUNGEON")
local lines = {} GameTooltip.AddLine = function(s, t) table.insert(lines, t) end
for _, r in ipairs(rs) do if string.find(r.txt, "Lady Anacondra") then r.f._scripts.OnEnter() end end
print("TIP boss: " .. table.concat(lines, " / "))
lines = {}
for _, r in ipairs(rs) do if string.find(r.txt, "Deviate Hides") then r.f._scripts.OnEnter() r.f._scripts.OnClick(r.f, "LeftButton") end end
print("TIP aq: " .. table.concat(lines, " / "))
tick(21, 0.05); print("FRECCIA su Nalpak:", arrowText())
gf("dungeon")
-- voli
core._scripts.OnEvent(core, "TAXIMAP_OPENED"); gf("voli")
gf("punto 30 30"); _player.x, _player.y = 0.52, 0.30; tick(45, 0.05)
SlashCmdList["GRAFITE"]("auto")
-- target lontano in Mulgore: Rite of Vision
gf("segui rite"); tick(45, 0.05); print("VOLO:", arrowText())
for _, f in ipairs(_allFrames) do if f._kind == "FontString" and f._text and string.find(f._text, "Volo:") then print("  hint:", f._text) end end
-- bottino
core._scripts.OnEvent(core, "CHAT_MSG_MONEY", "You loot 2 Silver, 34 Copper")
core._scripts.OnEvent(core, "CHAT_MSG_LOOT", "You receive loot: |cff9d9d9d|Hitem:4865:0:0:0|h[Ruined Pelt]|h|rx2.")
core._scripts.OnEvent(core, "CHAT_MSG_LOOT", "Gorm receives loot: |Hitem:2589:0:0:0|h[Linen Cloth]|h.")
tick(130, 1)
local info = find(function(f) return f._kind == "FontString" and f._text and string.find(f._text, "Borse") end)
print("INFO:\n" .. info._text)
_hsStart, _hsDur = GetTime() - 600, 3600; tick(3, 1); print("INFO focolare:\n" .. info._text)
lines = {}
find(function(f) return f._scripts and f._scripts.OnEnter and f._points[1] and f._points[1][2] == info end)._scripts.OnEnter()
print("TIP info: " .. table.concat(lines, " / "))
gf("consigli")
-- percorso sulla mappa grande
gf("auto"); gf("")
local win = find(function(f) return f._kind == "Frame" and f._w == 620 end)
local bigv = find(function(f) return f._parent == win and f._scripts.OnMouseWheel end)
bigv._fill = { w = 608, h = 384 }
tick(40, 0.05)
local dots = 0
for _, f in ipairs(_allFrames) do if f._kind == "Texture" and f._shown and f._w == 4 and f._parent and f._parent._parent == bigv then dots = dots + 1 end end
print("puntini percorso:", dots)
for _, f in ipairs(_allFrames) do if f._kind == "FontString" and f._parent == win and f._text and string.find(f._text, "^Grafite") then print("TITOLO:", f._text) end end
