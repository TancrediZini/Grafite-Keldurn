-- Punti gia' visti (0.9.16): la freccia non resta sul punto di un mostro
-- appena ucciso (o che non c'era), ma passa al prossimo.
-- Quest: Plainstrider Menace, coi suoi Plainstrider sparsi per il Barrens.
local G = Grafite
local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local function plain(s) return (string.gsub(string.gsub(s or "", "|c%x%x%x%x%x%x%x%x", ""), "|r", "")) end
local QUEST = "Plainstrider Menace"

local function voce(titolo)
  for _, q in ipairs(G.QuestBoard(true).list) do if q.title == titolo then return q end end
end
local function vai(x, y)
  _player.x, _player.y = x / 100, y / 100
  tick(3, 0.05)
end

-- 1. all'avvio: il Plainstrider piu' vicino, a 29 iarde
local q = voce(QUEST)
local A = q.point
print(string.format("primo punto: %s %.1f, %.1f a %d iarde", A.spawn, A.x, A.y, q.dist))
_check(A and math.floor(q.dist + 0.5) == 29, "all'avvio il punto piu' vicino, a 29 iarde")
_check(not G.X.Visto("The Barrens", A), "non ancora visto")

-- 2. ci arrivi (entro 20 iarde): il punto e' visto, e la freccia passa al
-- piu' vicino fra quelli che restano
vai(A.x, A.y)
voce(QUEST)
_check(G.X.Visto("The Barrens", A), "arrivato al punto: visto")
q = voce(QUEST)
print(string.format("dopo l'arrivo: %s %.1f, %.1f a %d iarde", q.point.spawn, q.point.x, q.point.y, q.dist))
_check(q.point ~= A and not G.X.Visto("The Barrens", q.point), "la freccia passa a un punto non ancora visto")
tick(25, 0.05)
_check(G.S.resolved and G.S.resolved.x == q.point.x and G.S.resolved.y == q.point.y, "anche la freccia sullo schermo")

-- 3. dopo 5 minuti il mostro e' ricomparso: il punto vale di nuovo
vai(50, 50)
_advance(301)
q = voce(QUEST)
_check(q.point == A and math.floor(q.dist + 0.5) == 29, "dopo 5 minuti il punto torna buono")

-- 4. uccidi il mostro da lontano (30 iarde): i suoi punti qui intorno sono
-- visti lo stesso, e la freccia va avanti
G.S.visti = {}
local nome = A.spawn
core._scripts.OnEvent(core, "CHAT_MSG_COMBAT_HOSTILE_DEATH", nome .. " dies.")
_check(G.X.Visto("The Barrens", A), "ucciso un " .. nome .. " a 29 iarde: il suo punto e' visto")
q = voce(QUEST)
_check(q.point ~= A, "dopo l'uccisione la freccia passa al prossimo")
-- un mostro che non c'entra con le quest non segna niente
G.S.visti = {}
_check(G.X.SegnaUcciso("Kolkar Drudge") == 0 and next(G.S.visti) == nil, "un mostro che non serve: niente")

-- 5. visti tutti: la freccia torna al piu' vicino, non si ferma. (Tutti vuol
-- dire anche quelli di Durotar: finche' ne resta uno non visto, anche in
-- un'altra zona, la freccia sceglie quello.)
for zid, list in pairs(G.AllNodes()) do
  local zn = G.DBZoneName(zid)
  for _, p in ipairs(list) do
    if zn and p.title == QUEST and p.kind == "objective" then G.S.visti[zn .. ":" .. p.x .. ":" .. p.y] = GetTime() end
  end
end
q = voce(QUEST)
_check(q.point == A, "visti tutti: di nuovo il piu' vicino")
G.S.visti = {}

-- 6. chi chiude una quest non si salta mai: accanto a Gazrog (Raptor Thieves,
-- fatta) il suo punto resta quello
vai(51.9, 30.3)
local r = voce("Raptor Thieves")
voce("Raptor Thieves")
print("Raptor Thieves:", r.point.kind, r.point.spawn, math.floor(r.dist + 0.5))
_check(r.point.kind == "turnin" and r.point.spawn == "Gazrog" and not G.X.Visto("The Barrens", r.point),
       "accanto a chi chiude la quest: non si salta")
vai(50, 50)
