-- Fase 2: i dati di Atlas e AtlasQuest sono dentro Grafite, non piu' globali
-- di altri addon. Qui si controlla che siano quelli veri e che le funzioni che
-- li leggevano da fuori li trovino dentro.
local A, Q = Grafite.ATLAS, Grafite.AQUEST
local function conta(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
print("mappe:", conta(A), " variabili di AtlasQuest:", conta(Q))
print("Wailing Caverns:", A.WailingCaverns.ZoneName[1], A.WailingCaverns.ZoneName[2],
      A.WailingCaverns.LevelRange, "righe:", table.getn(A.WailingCaverns))

-- quest del dungeon per la tua fazione (il giocatore finto e' Tauren)
local qs = Grafite.X.AQ("Wailing Caverns")
print("quest di Wailing Caverns:", table.getn(qs))
for i, q in ipairs(qs) do
  if i <= 3 then
    print("  " .. q.title .. "  liv " .. tostring(q.level) .. "  da " .. (q.giver or "?")
          .. "  zona " .. tostring(q.zone) .. "  " .. tostring(q.x) .. "," .. tostring(q.y))
  end
end

-- guida di livellamento: Atlas ne ha solo per l'Orda
local g = Grafite.X.Guides()
print("sezioni della guida:", table.getn(g))
if table.getn(g) > 0 then
  print("  prima:", g[1].name, "passi:", table.getn(g[1].steps))
  print("  ultima:", g[table.getn(g)].name)
end

-- il percorso dell'immagine deve stare dentro Grafite, non dentro Atlas
local e = Grafite.AtlasEntries("Wailing Caverns")
print("mappe del dungeon:", table.getn(e), e[1] and e[1].key, e[2] and e[2].key)

-- Bottino dei boss (dati di AtlasLoot, dentro Grafite dalla 0.5.0)
print("mappe con bottino:", conta(Grafite.LOOTBOSS), " tabelle di bottino:", conta(Grafite.LOOT))
local info = Grafite.DungeonInfo("Wailing Caverns")
local trovati = 0
for _, b in ipairs(info.bosses) do
  local loot = Grafite.X.LootFor(b)
  if loot and table.getn(loot) > 0 then
    trovati = trovati + 1
    if trovati <= 2 then
      print("  " .. b.name .. " (riga " .. tostring(b.atlasIndex) .. "): " .. table.getn(loot) .. " oggetti")
      print("    " .. loot[1].text .. "  " .. tostring(loot[1].chance) .. "  id " .. tostring(loot[1].id))
    end
  end
end
print("boss con bottino:", trovati, "su", table.getn(info.bosses))
