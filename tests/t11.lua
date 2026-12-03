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
-- docking
print("Minimap parent e' la vista mini:", Minimap._parent ~= MinimapCluster, "Cluster visibile:", MinimapCluster._shown)
gf("bottoni")
print("MinimapZoomIn spostato?", find(function(f) return f._name == "MinimapZoomIn" end)._parent == MinimapCluster and "no (bene)" or "SI")
print("pfMiniMapPin1 spostato?", find(function(f) return f._name == "pfMiniMapPin1" end)._parent == Minimap and "no (bene)" or "SI")
