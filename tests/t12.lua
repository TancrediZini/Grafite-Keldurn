-- Il pannello delle quest, l'anteprima e i boss di un dungeon, la morte e il
-- cadavere, una quest che si completa.
-- (Fino alla 0.9.9 questa prova non girava: non era in nessuna suite.)
local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local gf = SlashCmdList["GRAFITE"]
local function plain(s) return (string.gsub(string.gsub(s or "", "|c%x%x%x%x%x%x%x%x", ""), "|r", "")) end
local function rowWith(txt)
  for _, r in ipairs(panelRows()) do if string.find(r.txt, txt, 1, true) then return r.f end end
end
local function has(rs, txt)
  for _, r in ipairs(rs) do if string.find(plain(r.txt), txt, 1, true) then return plain(r.txt) end end
end
local function chatHas(txt)
  for _, m in ipairs(_chat) do if string.find(plain(m), txt, 1, true) then return true end end
end

-- clic sinistro su una quest (come lo passa Keldurn: (self, button)): la
-- freccia la segue, e la quest si apre con chi la chiude
local r = rowWith("Raptor Thieves"); r._scripts.OnClick(r, "LeftButton"); tick(21, 0.05)
_check(chatHas("freccia su: Raptor Thieves"), "clic sinistro: la freccia segue la quest")
_check(has(panelRows(), ">> [15] Raptor Thieves") and has(panelRows(), "Consegna a Gazrog"), "la quest seguita, aperta")
-- Maiusc+clic: non seguire Rite of Vision, che finisce fra le nascoste
_shift = true; r = rowWith("Rite of Vision"); r._scripts.OnClick(r, "LeftButton"); _shift = false; tick(21, 0.05)
_check(has(panelRows(), "Nascoste (1)") and not has(panelRows(), "[10] Rite of Vision"), "Maiusc+clic: la quest va fra le nascoste")
-- clic destro nello stile 1.12 (nessun argomento, il tasto sta nel globale
-- arg1): apre e chiude la quest
r = rowWith("Raptor Thieves"); arg1 = "RightButton"; r._scripts.OnClick(); tick(21, 0.05)
local rs = panelDump("dopo clic")
_check(not has(rs, "Consegna a Gazrog"), "clic destro stile 1.12: la quest si chiude")
print("FRECCIA:", arrowText())
_check(string.find(arrowText(), "ON Raptor Thieves | consegna: Gazrog | 1345 yd N", 1, true), "freccia su chi chiude Raptor Thieves")

-- anteprima dungeon con il pulsante
local dbtn = find(function(f) return f._kind == "Button" and f._w == 62 and f.tip and f.tip[1] == "Dungeon" end)
dbtn._scripts.OnClick(); tick(21, 0.05)
rs = panelDump("dungeon")
_check(has(rs, "4. Lady Anacondra") and has(rs, "12. Mutanus the Devourer"), "anteprima: i boss di Wailing Caverns in ordine")
-- tooltip di Lady Anacondra: il bottino di AtlasLoot
local lines = {}
GameTooltip.AddLine = function(s, t) table.insert(lines, t) end
for _, x in ipairs(rs) do if string.find(x.txt, "Anacondra") then x.f._scripts.OnEnter() end end
print("TOOLTIP: " .. table.concat(lines, " / "))
local tip = plain(table.concat(lines, " / "))
_check(string.find(tip, "Numero 3 sulla mappa", 1, true) and string.find(tip, "Belt of the Fang 8.63%", 1, true),
       "tooltip del boss: numero sulla mappa e bottino")

-- dentro il dungeon: i boss uccisi, nei due stili di messaggio del gioco
_player.zone = "Wailing Caverns"; core._scripts.OnEvent(core, "ZONE_CHANGED_NEW_AREA"); tick(21, 0.05)
core._scripts.OnEvent(core, "CHAT_MSG_COMBAT_HOSTILE_DEATH", "Lady Anacondra dies."); tick(21, 0.05)
event = "CHAT_MSG_COMBAT_HOSTILE_DEATH"; arg1 = "You have slain Lord Cobrahn!"; core._scripts.OnEvent(); tick(21, 0.05)
rs = panelDump("dentro WC")
_check(has(rs, "4. Lady Anacondra") and string.find(has(rs, "4. Lady Anacondra"), "ucciso", 1, true), "\"X dies.\": boss ucciso")
_check(has(rs, "7. Lord Cobrahn") and string.find(has(rs, "7. Lord Cobrahn"), "ucciso", 1, true), "\"You have slain X!\": boss ucciso")
print("FRECCIA in dungeon:", arrowText())
_check(string.find(arrowText(), "^OFF"), "dentro un dungeon la freccia si nasconde (la posizione non c'e')")

-- esco, muoio nel Barrens a 50,50 e da fantasma vado a 45,40: la freccia va
-- al cadavere (5% e 10% della zona: 507 e 676 iarde, 845 in diagonale, SE)
_player.zone = "The Barrens"; _player.x, _player.y = 0.50, 0.50; core._scripts.OnEvent(core, "ZONE_CHANGED_NEW_AREA"); tick(21, 0.05)
core._scripts.OnEvent(core, "PLAYER_DEAD"); _dead = true; _player.x, _player.y = 0.45, 0.40
core._scripts.OnEvent(core, "PLAYER_ALIVE"); tick(25, 0.05)
print("DA FANTASMA:", arrowText())
_check(string.find(arrowText(), "ON Il tuo cadavere |  | 845 yd SE", 1, true), "da fantasma la freccia va al cadavere")
_dead = false; core._scripts.OnEvent(core, "PLAYER_UNGHOST"); tick(25, 0.05)
print("RISORTO:", arrowText(), "cadavere salvato:", tostring(GrafiteDB.corpse))
_check(string.find(arrowText(), "ON Raptor Thieves", 1, true) and GrafiteDB.corpse == nil,
       "risorto: la freccia torna alla quest e il cadavere si dimentica")

-- la quest si completa: avviso in chat e suono
_log[2].objs[1][2] = true; _log[2].objs[1][1] = "Plainstrider Beak: 7/7"
core._scripts.OnEvent(core, "QUEST_LOG_UPDATE"); tick(25, 0.05)
print("suono:", tostring(_sound))
_check(_sound == true and chatHas("Quest completata: Plainstrider Menace"), "quest completata: avviso e suono")
print("FRECCIA dopo completamento:", arrowText())
_check(string.find(arrowText(), "ON Raptor Thieves", 1, true), "la freccia resta sulla quest seguita")
