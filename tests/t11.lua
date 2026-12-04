local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local arrow = find(function(f) return f._kind == "Button" and f._w == 56 end)
local panel = find(function(f) return f._kind == "Frame" and f._w == 280 end)
local gf = SlashCmdList["GRAFITE"]
function arrowText()
  local t = {} for _, f in ipairs(_allFrames) do if f._parent == arrow and f._kind == "FontString" then table.insert(t, f._text or "") end end
  return (arrow._shown and "ON " or "OFF ") .. table.concat(t, " | ")
end
function panelDump(label)
  print("== PANNELLO " .. (label or ""))
  for _, f in ipairs(_allFrames) do if f._kind == "FontString" and f._parent == panel and f._text then print("  HEAD " .. f._text) end end
  local rs = {}
  for _, f in ipairs(_allFrames) do
    if f._parent == panel and f._kind == "Button" and f._h == 14 and f._shown then
      local t = {}
      for _, g in ipairs(_allFrames) do if g._parent == f and g._kind == "FontString" then table.insert(t, g._text or "") end end
      table.insert(rs, { y = f._lastpt[5], txt = table.concat(t, "  ||  "), f = f })
    end
  end
  table.sort(rs, function(a, b) return a.y > b.y end)
  for _, r in ipairs(rs) do print("  " .. r.txt) end
  return rs
end
_G.panelRows = function() return panelDump("") end
core._scripts.OnEvent(core, "VARIABLES_LOADED")
event = "PLAYER_ENTERING_WORLD"; core._scripts.OnEvent()
tick(70, 0.05)
print("FRECCIA:", arrowText())
local rs = panelDump("avvio")
-- la riga del pannello che contiene un testo (senza i codici colore)
local function riga(txt)
  for _, r in ipairs(rs) do
    local plain = string.gsub(string.gsub(r.txt, "|c%x%x%x%x%x%x%x%x", ""), "|r", "")
    if string.find(plain, txt, 1, true) then return plain end
  end
end
-- All'avvio: la freccia segue la quest piu' vicina, Plainstrider Menace, verso
-- il Plainstrider piu' vicino. Il registro finto ha tre quest nel Barrens e una
-- a Wailing Caverns; Raptor Thieves e' fatta e manda da Gazrog al Crossroads
-- (51.9, 30.3: da 50,50 sono 1345 iarde a nord, conto fatto a mano).
_check(string.find(arrowText(), "ON Plainstrider Menace | Ornery Plainstrider | 29 yd NE", 1, true),
       "freccia all'avvio sul Plainstrider piu' vicino")
_check(riga("The Barrens (3)"), "gruppo The Barrens con tre quest")
_check(riga("> [12] Plainstrider Menace") and string.find(riga("> [12] Plainstrider Menace"), "29 yd NE", 1, true),
       "Plainstrider Menace seguita, a 29 iarde NE")
_check(riga("Plainstrider Beak: 3/7"), "obiettivo con l'avanzamento")
_check(riga("[10] Rite of Vision") and string.find(riga("[10] Rite of Vision"), "yd SO", 1, true), "Rite of Vision a sud-ovest")
_check(riga("[15] Raptor Thieves (fatta)") and string.find(riga("[15] Raptor Thieves (fatta)"), "1345 yd N", 1, true),
       "Raptor Thieves fatta: 1345 iarde a nord, da Gazrog")
_check(riga("Wailing Caverns (1)"), "gruppo Wailing Caverns")
-- docking
print("Minimap parent e' la vista mini:", Minimap._parent ~= MinimapCluster, "Cluster visibile:", MinimapCluster._shown)
_check(Minimap._parent ~= MinimapCluster and not MinimapCluster._shown, "Minimap agganciata dentro Grafite, cluster nascosto")
gf("bottoni")
print("MinimapZoomIn spostato?", find(function(f) return f._name == "MinimapZoomIn" end)._parent == MinimapCluster and "no (bene)" or "SI")
print("pfMiniMapPin1 spostato?", find(function(f) return f._name == "pfMiniMapPin1" end)._parent == Minimap and "no (bene)" or "SI")
_check(find(function(f) return f._name == "MinimapZoomIn" end)._parent == MinimapCluster, "i pulsanti di Blizzard non si raccolgono")
_check(find(function(f) return f._name == "pfMiniMapPin1" end)._parent == Minimap, "i segnalini di altri addon non si raccolgono")
