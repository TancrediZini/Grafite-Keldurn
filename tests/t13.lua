local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local gf = SlashCmdList["GRAFITE"]
-- minimappa
local mini = find(function(f) return f._kind == "Frame" and f._w == 228 end)
local smallv = find(function(f) return f._parent == mini and f._w == 220 and f._h == 220 end)
local function countPins(view)
  local n, layers = 0, {}
  for _, f in ipairs(_allFrames) do
    if f._kind == "Button" and f._shown and f._lastpt and f._lastpt[2] == view and f.data then
      n = n + 1
    end
  end
  return n
end
local function tilesOK(view, W, H)
  local n, ok = 0, true
  for _, f in ipairs(_allFrames) do
    if f._parent == view and f._kind == "Texture" and f._shown and f._tex and string.find(f._tex, "WorldMap") then
      n = n + 1
      for _, v in ipairs(f._tc) do if v < -1e-9 or v > 1 + 1e-9 then ok = false end end
      local x, y = f._lastpt[4], -f._lastpt[5]
      if x < -0.01 or y < -0.01 or x + f._w > W + 0.01 or y + f._h > H + 0.01 then ok = false end
    end
  end
  return n, ok
end
smallv._fill = { w = 220, h = 220 }
tick(10, 0.05)
local n, ok = tilesOK(smallv, 220, 220)
print("MINI: tessere", n, "ok", ok, "segnalini", countPins(smallv), "altezza finestra", mini._h)
for _, f in ipairs(_allFrames) do if f._parent == mini and f._kind == "FontString" and f._text and f._text ~= "" then print("  testo:", f._text) end end
-- zoom minimappa con rotella
smallv._scripts.OnMouseWheel(smallv, 1); smallv._scripts.OnMouseWheel(smallv, 1); tick(5, 0.05)
print("zoom minimappa:", Minimap._zoom, "segnalini", countPins(smallv))
-- mappa grande
gf(""); local win = find(function(f) return f._kind == "Frame" and f._w == 620 end)
local bigv = find(function(f) return f._parent == win and f._scripts.OnMouseWheel end)
bigv._fill = { w = 588, h = 384 }
tick(10, 0.05)
n, ok = tilesOK(bigv, 588, 384)
print("GRANDE: tessere", n, "ok", ok, "segnalini", countPins(bigv))
-- etichette (Nomi)
for _, f in ipairs(_allFrames) do if f._kind == "FontString" and f._text and f._text ~= "" and f._parent and f._parent.data and f._parent._lastpt and f._parent._lastpt[2] == bigv and f._parent._shown then print("  etichetta:", f._text) end end
-- salva punto con Maiusc+clic destro
_cursor = { 100 + 294, 700 - 192 }; _shift = true
bigv._scripts.OnMouseDown(bigv, "RightButton"); _shift = false; tick(35, 0.05)
gf("salva Rari kodo"); gf("punti"); tick(35, 0.05)
print("segnalini dopo punti:", countPins(bigv))
-- tooltip combinato su un segnalino
local lines = {}
GameTooltip.AddLine = function(s, t) table.insert(lines, t) end
for _, f in ipairs(_allFrames) do if f._kind == "Button" and f._shown and f._lastpt and f._lastpt[2] == bigv and f.data and f.data.label == "Plainstrider" then f._scripts.OnEnter() break end end
print("DIDASCALIA:", table.concat(lines, " / "))
-- Ctrl+clic cancella un punto
for _, f in ipairs(_allFrames) do if f._kind == "Button" and f._shown and f.data and f.data.note then _ctrl = true IsControlKeyDown = function() return true end f._scripts.OnClick() IsControlKeyDown = function() return false end break end end
gf("cancella Rari kodo"); gf("punti")
-- strati
for _, f in ipairs(_allFrames) do if f._parent == win and f._kind == "Button" and f._w == 66 then f._scripts.OnClick() end end
tick(35, 0.05); print("tutti gli strati spenti, segnalini:", countPins(bigv))
for _, f in ipairs(_allFrames) do if f._parent == win and f._kind == "Button" and f._w == 66 then f._scripts.OnClick() end end
gf("grigie"); tick(35, 0.05)
gf("dungeon wailing"); gf("dungeon"); gf("dungeon zzz")
gf("mini"); print("dopo /gf mini: Minimap col cluster?", Minimap._parent == MinimapCluster, "cluster visibile", MinimapCluster._shown, "GameTimeFrame col cluster?", find(function(f) return f._name == "GameTimeFrame" end)._parent == MinimapCluster)
gf("mini"); tick(5, 0.05); print("riattivata: Minimap nella mini?", Minimap._parent ~= MinimapCluster)
gf("info"); gf("info"); gf("volo"); gf("nuove"); gf("filone"); gf("reset"); gf("aiuto")
tick(10, 0.05)
print("FINE OK")
