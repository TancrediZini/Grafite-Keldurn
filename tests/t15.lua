local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local panel = find(function(f) return f._kind == "Frame" and f._w == 280 end)
local function dump(label)
  print("== " .. label)
  local rs = {}
  for _, f in ipairs(_allFrames) do
    if f._parent == panel and f._kind == "Button" and f._h == 14 and f._shown then
      local t = {}
      if f.exp and f.exp._shown then table.insert(t, "[" .. (f.exp.text._text or "") .. "]") end
      for _, g in ipairs(_allFrames) do if g._parent == f and g._kind == "FontString" then table.insert(t, g._text or "") end end
      if f.hide and f.hide._shown then table.insert(t, "{" .. (f.hide.text._text or "") .. "}") end
      table.insert(rs, { y = f._lastpt[5], txt = table.concat(t, " | "), f = f })
    end
  end
  table.sort(rs, function(a, b) return a.y > b.y end)
  for _, r in ipairs(rs) do print("  " .. r.txt) end
  return rs
end
local function row(rs, txt) for _, r in ipairs(rs) do if string.find(r.txt, txt, 1, true) then return r.f end end end
local rs = dump("gruppi iniziali")
-- apro gruppo Wailing Caverns
row(rs, "Wailing Caverns")._scripts.OnClick(row(rs, "Wailing Caverns"), "LeftButton"); tick(21, 0.05)
rs = dump("aperto WC")
-- nascondo Plainstrider con la x
row(rs, "Plainstrider").hide._scripts.OnClick(); tick(21, 0.05)
rs = dump("nascosta Plainstrider")
print("FRECCIA:", arrowText())
-- espando Raptor con +
row(rs, "Raptor").exp._scripts.OnClick(); tick(21, 0.05)
-- focus su gruppo Wailing Caverns (clic destro)
row(rs, "Wailing Caverns")._scripts.OnClick(row(rs, "Wailing Caverns"), "RightButton"); tick(21, 0.05)
rs = dump("focus WC")
print("FRECCIA:", arrowText())
-- apro nascoste e rimetto Plainstrider
row(rs, "Nascoste")._scripts.OnClick(row(rs, "Nascoste"), "LeftButton"); tick(21, 0.05)
rs = dump("nascoste aperte")
row(rs, "Plainstrider").hide._scripts.OnClick(); tick(21, 0.05)
-- tolgo il focus
rs = dump("rimessa")
row(rs, "Wailing Caverns")._scripts.OnClick(row(rs, "Wailing Caverns"), "RightButton"); tick(21, 0.05)
-- clic sinistro su una quest = freccia
rs = dump("senza focus")
row(rs, "Raptor")._scripts.OnClick(row(rs, "Raptor"), "LeftButton"); tick(21, 0.05)
print("FRECCIA:", arrowText())
