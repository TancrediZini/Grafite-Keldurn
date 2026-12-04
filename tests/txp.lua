local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local realMax = UnitXPMax
UnitXPMax = function() return 0 end; _xp = 0
core._scripts.OnEvent(core, "VARIABLES_LOADED")
UnitXPMax = realMax; _xp = 8000
core._scripts.OnEvent(core, "PLAYER_ENTERING_WORLD"); tick(60, 0.05)
local info = find(function(f) return f._kind == "FontString" and f._text and string.find(f._text, "Borse") end)
local function plain(s) return (string.gsub(string.gsub(s or "", "|c%x%x%x%x%x%x%x%x", ""), "|r", "")) end
print("subito:", info._text)
_check(string.find(plain(info._text), "XP/ora: in calcolo", 1, true), "appena entrati l'XP all'ora non si sa ancora")
-- 10 minuti: un mostro da 150 XP ogni 30 s
for i = 1, 20 do tick(30, 1); _xp = _xp + 150; core._scripts.OnEvent(core, "PLAYER_XP_UPDATE") end
tick(3, 1); print("dopo 10 min:", info._text)
-- 20 mostri da 150 XP in 10 minuti: 3000 XP, cioe' 18k all'ora (17.8k: la
-- finestra e' di poco piu' di 10 minuti); a 11000 di 11000 manca niente
_check(string.find(plain(info._text), "17.8k XP/ora  livello in <1 min", 1, true), "XP all'ora e tempo al livello")
-- level up: 10900 -> 11000 max, passa a 200 nel livello nuovo
_xp = 200; core._scripts.OnEvent(core, "PLAYER_LEVEL_UP"); core._scripts.OnEvent(core, "PLAYER_XP_UPDATE"); tick(3, 1)
print("dopo level up:", info._text)
-- passando di livello l'XP non torna indietro: 3000 + 200 = 3200 in ~10 minuti,
-- 18.9k all'ora; ne mancano 10800 per il prossimo, 34 minuti
_check(string.find(plain(info._text), "18.9k XP/ora  livello in 34 min", 1, true), "il passaggio di livello non azzera il conto")
local lines = {} GameTooltip.AddLine = function(s, t) table.insert(lines, t) end
find(function(f) return f._scripts and f._scripts.OnEnter and f._points[1] and f._points[1][2] == info end)._scripts.OnEnter()
print("TOOLTIP: " .. table.concat(lines, " / "))
_check(string.find(plain(table.concat(lines, " / ")), "Ti mancano 10.8k XP: livello in circa 34 min", 1, true), "il tooltip spiega il conto")
SlashCmdList["GRAFITE"]("info azzera"); tick(3, 1); print("azzerato:", info._text)
_check(string.find(plain(info._text), "XP/ora: in calcolo", 1, true), "/gf info azzera ricomincia i conti")
