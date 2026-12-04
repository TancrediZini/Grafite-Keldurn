local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local sets = 0
local old = Minimap.SetZoom
Minimap.SetZoom = function(s, z) sets = sets + 1 old(s, z) end
for i = 1, 10 do core._scripts.OnEvent(core, "ZONE_CHANGED") tick(5, 0.1) end
print("SetZoom chiamate da Grafite in 10 cambi di sottozona:", sets)
-- SetZoom per capire se sei al chiuso fa lampeggiare la minimappa (CLAUDE.md)
_check(sets == 0, "Grafite non chiama mai Minimap:SetZoom da solo")
