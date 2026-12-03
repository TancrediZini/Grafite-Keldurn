-- Raid e campi di battaglia: elenco, pannello, mappa.
-- I 19 dungeon hanno un percorso scritto a mano; raid e PvP no, e l'elenco
-- dei boss si ricava dalle righe numerate della mappa di Atlas.
local gf = SlashCmdList["GRAFITE"]
local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end

local raid, pvp = Grafite.X.InstanceList("raid"), Grafite.X.InstanceList("pvp")
print("raid:", table.getn(raid), " campi di battaglia:", table.getn(pvp))
for _, e in ipairs(raid) do if e.key == "MoltenCore" or e.key == "Azuregos" then
  print("  " .. e.name .. "  (" .. e.levels .. ")")
end end
for _, e in ipairs(pvp) do print("  " .. e.name .. "  (" .. e.levels .. ")") end

local mc = Grafite.X.InstanceInfo("MoltenCore")
print("Molten Core:", mc.name, mc.levels, " boss:", table.getn(mc.bosses), " didascalia:", mc.caption)
for i, b in ipairs(mc.bosses) do
  if i <= 2 or i == table.getn(mc.bosses) then
    local loot = Grafite.X.LootFor(b)
    print("  " .. i .. ". " .. b.name .. "  mappa " .. b.atlas
          .. "  oggetti: " .. tostring(loot and table.getn(loot) or 0))
  end
end

-- le quest del raid arrivano da AtlasQuest per didascalia
local q = Grafite.X.AQCap("Molten Core")
print("quest di Molten Core:", table.getn(q), q[1] and q[1].title)

-- un campo di battaglia non ha boss: vale la legenda della mappa
local wsg = Grafite.X.InstanceInfo("WarsongGulch")
print("Warsong Gulch: boss", table.getn(wsg.bosses), " righe di legenda", table.getn(wsg.lines))

-- il comando apre il pannello sul raid
gf("raid molten"); tick(5, 0.05)
local righe = panelRows()
print("righe del pannello:", table.getn(righe))
for i = 1, 4 do if righe[i] then print("  " .. righe[i].txt) end end
local apri = false
for _, r in ipairs(righe) do if string.find(r.txt, "Apri la mappa") then apri = true end end
print("c'e' la riga della mappa:", apri)

-- e la mappa grande usa l'immagine di Molten Core, non quella di un dungeon
Grafite.ShowDungeonMap("MoltenCore"); tick(5, 0.05)
local win = find(function(f) return f._kind == "Frame" and f._w == 620 end)
local bigv = find(function(f) return f._parent == win and f._scripts.OnMouseWheel end)
for _, f in ipairs(_allFrames) do
  if f._parent == bigv and f._kind == "Texture" and f._shown and f._tex and string.find(f._tex, "Images") then
    print("immagine:", f._tex)
  end
end
for _, f in ipairs(_allFrames) do
  if f._kind == "FontString" and f._parent == win and f._text and string.find(f._text, "^Grafite") then
    print("titolo:", f._text)
  end
end

-- /gf pvp
gf("pvp warsong"); tick(5, 0.05)
local r2 = panelRows()
print("pannello PvP, prime righe:")
for i = 1, 3 do if r2[i] then print("  " .. r2[i].txt) end end
