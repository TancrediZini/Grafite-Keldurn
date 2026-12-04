-- Il consiglio di volo sul riquadro della freccia.
-- Fino alla 0.9.9 questa prova seguiva "Rite of Vision" contando che portasse
-- in Mulgore, a 40,60: col database di Grafite il punto piu' vicino e' a 1180
-- iarde, sotto la soglia del volo (1200), e il consiglio non compariva mai.
-- La prova stampava niente e diceva OK. Adesso il bersaglio si fissa a mano.
local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local function hint()
  for _, f in ipairs(_allFrames) do
    if f._kind == "FontString" and f._text and string.find(f._text, "Volo:", 1, true) then return f._text end
  end
  return nil
end

-- al Crossroads, coi voli registrati dalla finestra del maestro di volo
_player.x, _player.y = 0.52, 0.30
tick(10, 0.05)
core._scripts.OnEvent(core, "TAXIMAP_OPENED")
-- bersaglio accanto a Thunder Bluff: 2892 iarde a piedi, poco piu' di 2
-- minuti e mezzo in volo
Grafite.SetTargetPoint("Mulgore", 38, 31, "Accanto a Thunder Bluff")
Grafite.ResolveTarget()
tick(60, 0.05)
print("hint:", tostring(hint()))
_check(hint() and string.find(hint(), "Volo: Crossroads > Thunder Bluff", 1, true),
       "bersaglio lontano accanto a un volo: il consiglio compare sotto la freccia")

-- bersaglio a 700 iarde: il consiglio sparisce
Grafite.SetTargetPoint("The Barrens", 52, 40, "Vicino")
Grafite.ResolveTarget()
tick(60, 0.05)
print("hint per un punto vicino:", tostring(hint()))
_check(hint() == nil, "bersaglio vicino: niente consiglio di volo")
