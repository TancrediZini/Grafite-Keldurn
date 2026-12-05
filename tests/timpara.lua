-- Quest che il database non ha (Keldurn ne aggiunge di sue): Grafite le
-- impara mentre le fai (Fase 4, 0.9.17).
local G = Grafite
local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local gf = SlashCmdList["GRAFITE"]
local function plain(s) return (string.gsub(string.gsub(s or "", "|c%x%x%x%x%x%x%x%x", ""), "|r", "")) end
local function chatHas(txt)
  for _, m in ipairs(_chat) do if string.find(plain(m), txt, 1, true) then return true end end
end
local function vai(x, y) _player.x, _player.y = x / 100, y / 100 tick(3, 0.05) end
local function evento(e) core._scripts.OnEvent(core, e) tick(3, 0.05) end
local function voce(title)
  for _, q in ipairs(G.QuestBoard(true).list) do if q.title == title then return q end end
end
-- le posizioni passano da 0..1 a 0..100: 0.55 * 100 non e' esattamente 55
local function eq(a, b) return a ~= nil and math.abs(a - b) < 0.001 end
local T = "Trader's Misfortune"
_check(G.QuestID(T, 13, {}) == nil, "la quest non e' nel database (e' di Keldurn)")

-- 1. ti offrono la quest a 52, 31: si tiene da parte chi e dove
vai(52, 31)
_npc, _questTitle = "Merchant Grizzik", T
evento("QUEST_DETAIL")
_check(GrafiteDB.learned == nil or GrafiteDB.learned.quests[T] == nil, "finche' non l'accetti non si impara niente")
-- la accetti: entra nel registro, nel gruppo del Barrens
local quest = { title = T, level = 13, objs = { { "Stolen Crate: 0/3", false } } }
table.insert(_log, 2, quest)
evento("QUEST_LOG_UPDATE")
local L = GrafiteDB.learned and GrafiteDB.learned.quests[T]
print("chi te l'ha data:", L and L.giver and L.giver.name, L and L.giver and L.giver.x, L and L.giver and L.giver.y)
_check(L and L.giver and L.giver.name == "Merchant Grizzik" and eq(L.giver.x, 52) and eq(L.giver.y, 31),
       "accettata: chi te l'ha data e dove")

-- 2. nessun avanzamento ancora: il pannello dice "da imparare", la freccia lo spiega
local q = voce(T)
_check(q.ignota and not q.point, "nessun punto ancora")
local row
for _, r in ipairs(panelRows()) do if string.find(r.txt, T, 1, true) then row = r end end
_check(row and string.find(plain(row.txt), "da imparare", 1, true), "pannello: da imparare")
gf("segui trader")
tick(25, 0.05)
print("FRECCIA:", arrowText())
_check(string.find(plain(arrowText()), "Grafite la impara mentre la fai", 1, true), "la freccia dice che la sta imparando")

-- 3. a 55, 40 il contatore sale: quel posto e' un punto dell'obiettivo
vai(55, 40)
quest.objs[1][1] = "Stolen Crate: 1/3"
evento("QUEST_LOG_UPDATE")
local pts = L.obj and L.obj["stolen crate"]
_check(pts and table.getn(pts) == 1 and eq(pts[1].x, 55) and eq(pts[1].y, 40), "contatore salito: punto imparato dove eri")
-- un altro a 56, 41
vai(56, 41)
quest.objs[1][1] = "Stolen Crate: 2/3"
evento("QUEST_LOG_UPDATE")
_check(table.getn(L.obj["stolen crate"]) == 2, "un secondo punto")
-- la freccia ora va al piu' vicino dei due
vai(50, 50)
q = voce(T)
print(string.format("punto: %s %.1f, %.1f a %d iarde", tostring(q.point and q.point.spawn), q.point and q.point.x or 0, q.point and q.point.y or 0, q.dist or -1))
_check(q.point and eq(q.point.x, 55) and eq(q.point.y, 40) and q.point.learned, "la freccia va al punto imparato piu' vicino")
_check(string.find(plain(G.NodeDesc(q.point)), "Stolen Crate (qui sei andato avanti)", 1, true), "tooltip del punto imparato")
tick(25, 0.05)
print("FRECCIA:", arrowText())
_check(string.find(plain(arrowText()), "ON " .. T .. " | Stolen Crate", 1, true), "freccia sull'obiettivo imparato")

-- 4. finita: la freccia torna da chi te l'ha data (probabilmente la chiude lui)
quest.objs[1] = { "Stolen Crate: 3/3", true }
quest.complete = 1
evento("QUEST_LOG_UPDATE")
q = voce(T)
_check(q.point and q.point.kind == "turnin" and q.point.spawn == "Merchant Grizzik" and q.point.guess,
       "finita: da chi te l'ha data")
_check(string.find(plain(G.NodeDesc(q.point)), "Consegna probabilmente a Merchant Grizzik", 1, true), "tooltip: probabilmente")

-- 5. la consegni a un altro, a 60, 20: la prossima volta si sa
vai(60, 20)
_npc, _questTitle = "Trader Vex", T
evento("QUEST_COMPLETE")
_check(L.turnin and L.turnin.name == "Trader Vex" and eq(L.turnin.x, 60), "chi la chiude, imparato")
q = voce(T)
_check(q.point.spawn == "Trader Vex" and not q.point.guess, "ora la freccia va da chi la chiude davvero")

-- 6. le quest del database non si imparano: Plainstrider Menace che sale
local pm
for _, e in ipairs(_log) do if e.title == "Plainstrider Menace" then pm = e end end
pm.objs[1][1] = "Plainstrider Beak: 4/7"
evento("QUEST_LOG_UPDATE")
_check(GrafiteDB.learned.quests["Plainstrider Menace"] == nil, "una quest del database non si impara")
_questTitle = "Plainstrider Menace"
evento("QUEST_DETAIL")
evento("QUEST_COMPLETE")
_check(GrafiteDB.learned.quests["Plainstrider Menace"] == nil, "neanche dai dialoghi")

-- 7. /gf impara e /gf impara cancella
gf("impara")
-- tre punti: anche il terzo pezzo (2/3 -> 3/3, a 50, 50) e' un avanzamento
_check(chatHas(T .. ": da Merchant Grizzik, consegna a Trader Vex, 3 punti degli obiettivi"), "/gf impara elenca")
gf("impara cancella trader")
_check(GrafiteDB.learned.quests[T] == nil and chatHas("cancellato quello che sapevo di 1 quest"), "/gf impara cancella")
q = voce(T)
_check(not q.point and q.ignota, "dimenticata: di nuovo da imparare")
table.remove(_log, 2)
vai(50, 50)
