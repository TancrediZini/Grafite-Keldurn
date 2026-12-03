local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
-- giocatore Barrens 50,50 ; bersaglio Mulgore 40,60; voli vicini a entrambi
local px, py = 14443.68 + 0.5 * 10133.33, 11187.40 + 0.5 * 6756.25
local tx, ty = 15018.68 + 0.4 * 5137.5, 13072.8 + 0.6 * 3425
GrafiteDB.flights = { [1] = { ["Crossroads, The Barrens"] = { x = px + 60, y = py }, ["Thunder Bluff, Mulgore"] = { x = tx + 80, y = ty } } }
SlashCmdList["GRAFITE"]("segui rite"); tick(60, 0.05)
for _, f in ipairs(_allFrames) do if f._kind == "FontString" and f._text and string.find(f._text, "Volo") then print("hint:", f._text) end end
