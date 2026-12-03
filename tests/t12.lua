local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local gf = SlashCmdList["GRAFITE"]
local function rowWith(txt)
  for _, r in ipairs(panelRows()) do if string.find(r.txt, txt, 1, true) then return r.f end end
end
-- espandi Raptor (clic sinistro stile Keldurn)
local r = rowWith("Raptor Thieves"); r._scripts.OnClick(r, "LeftButton"); tick(21, 0.05)
-- non seguire Rite of Vision (Maiusc+clic)
_shift = true; r = rowWith("Rite of Vision"); r._scripts.OnClick(r, "LeftButton"); _shift = false; tick(21, 0.05)
-- freccia su Raptor (clic destro, stile 1.12)
r = rowWith("Raptor Thieves"); arg1 = "RightButton"; r._scripts.OnClick(); tick(21, 0.05)
panelDump("dopo clic")
print("FRECCIA:", arrowText())
-- anteprima dungeon con il pulsante
local dbtn = find(function(f) return f._kind == "Button" and f._w == 62 and f.tip and f.tip[1] == "Dungeon" end)
dbtn._scripts.OnClick(); tick(21, 0.05)
local rs = panelDump("dungeon")
-- tooltip di Lady Anacondra
local lines = {}
GameTooltip.AddLine = function(s, t) table.insert(lines, t) end
for _, x in ipairs(rs) do if string.find(x.txt, "Anacondra") then x.f._scripts.OnEnter() end end
print("TOOLTIP: " .. table.concat(lines, " / "))
-- entro nel dungeon: posizione 0,0
_player.zone = "Wailing Caverns"; core._scripts.OnEvent(core, "ZONE_CHANGED_NEW_AREA"); tick(21, 0.05)
core._scripts.OnEvent(core, "CHAT_MSG_COMBAT_HOSTILE_DEATH", "Lady Anacondra dies."); tick(21, 0.05)
event = "CHAT_MSG_COMBAT_HOSTILE_DEATH"; arg1 = "You have slain Lord Cobrahn!"; core._scripts.OnEvent(); tick(21, 0.05)
panelDump("dentro WC")
print("FRECCIA in dungeon:", arrowText())
-- esco, muoio nelle Barrens, mi sposto da fantasma
_player.zone = "The Barrens"; _player.x, _player.y = 0.50, 0.50; core._scripts.OnEvent(core, "ZONE_CHANGED_NEW_AREA"); tick(21, 0.05)
core._scripts.OnEvent(core, "PLAYER_DEAD"); _dead = true; _player.x, _player.y = 0.45, 0.40
core._scripts.OnEvent(core, "PLAYER_ALIVE"); tick(25, 0.05)
print("DA FANTASMA:", arrowText())
_dead = false; core._scripts.OnEvent(core, "PLAYER_UNGHOST"); tick(25, 0.05)
print("RISORTO:", arrowText(), "cadavere salvato:", tostring(GrafiteDB.corpse))
-- quest completata
_log[2].objs[1][2] = true; _log[2].objs[1][1] = "Plainstrider Beak: 7/7"
core._scripts.OnEvent(core, "QUEST_LOG_UPDATE"); tick(25, 0.05)
print("suono:", tostring(_sound))
print("FRECCIA dopo completamento:", arrowText())
