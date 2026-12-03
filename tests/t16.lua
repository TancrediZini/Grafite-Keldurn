local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local panel = find(function(f) return f._kind == "Frame" and f._w == 280 end)
local function head() for _, f in ipairs(_allFrames) do if f._kind == "FontString" and f._parent == panel and f._text then return f._text end end end
local dbtn = find(function(f) return f._kind == "Button" and f.tip and f.tip[1] == "Dungeon" end)
local prev = find(function(f) return f._kind == "Button" and f.tip and f.tip[1] == "Dungeon precedente" end)
local nxt = find(function(f) return f._kind == "Button" and f.tip and f.tip[1] == "Dungeon successivo" end)
print("frecce visibili all'inizio:", prev._shown, nxt._shown)
dbtn._scripts.OnClick(); tick(3, 0.05); print("ON:", head(), "frecce:", prev._shown)
nxt._scripts.OnClick(); print(">", head())
nxt._scripts.OnClick(); print(">", head())
prev._scripts.OnClick(); prev._scripts.OnClick(); prev._scripts.OnClick(); print("<<<", head())
dbtn._scripts.OnClick(); tick(3, 0.05); print("OFF:", head(), "frecce:", prev._shown)
dbtn._scripts.OnClick(); tick(3, 0.05); print("ON di nuovo:", head())
