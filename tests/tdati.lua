-- Fase 2: i dati di Atlas e AtlasQuest sono dentro Grafite, non piu' globali
-- di altri addon. Qui si controlla che siano quelli veri e che le funzioni che
-- li leggevano da fuori li trovino dentro.
local A, Q = Grafite.ATLAS, Grafite.AQUEST
local function conta(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
print("mappe:", conta(A), " variabili di AtlasQuest:", conta(Q))
-- 6817 dalla 0.9.7: le 4573 della localizzazione piu' le ricompense
_check(conta(A) == 115 and conta(Q) == 6817, "115 mappe di Atlas e 6817 variabili di AtlasQuest")
_check(A.WailingCaverns.ZoneName[2] == 718 and A.WailingCaverns.LevelRange == "17-24", "Wailing Caverns: id dell'area e livelli")
print("Wailing Caverns:", A.WailingCaverns.ZoneName[1], A.WailingCaverns.ZoneName[2],
      A.WailingCaverns.LevelRange, "righe:", table.getn(A.WailingCaverns))

-- quest del dungeon per la tua fazione (il giocatore finto e' Tauren)
local qs = Grafite.X.AQ("Wailing Caverns")
print("quest di Wailing Caverns:", table.getn(qs))
_check(table.getn(qs) == 7 and qs[1].title == "Deviate Hides" and qs[1].giver == "Nalpak" and qs[1].x == 47 and qs[1].y == 36,
       "sette quest per un Tauren, la prima da Nalpak a 47,36")
for i, q in ipairs(qs) do
  if i <= 3 then
    print("  " .. q.title .. "  liv " .. tostring(q.level) .. "  da " .. (q.giver or "?")
          .. "  zona " .. tostring(q.zone) .. "  " .. tostring(q.x) .. "," .. tostring(q.y))
  end
end

-- guida di livellamento: Atlas ne ha solo per l'Orda
local g = Grafite.X.Guides()
print("sezioni della guida:", table.getn(g))
_check(table.getn(g) == 54 and g[1].name == "Tauren Leveling Guide (1-6)" and table.getn(g[1].steps) == 12,
       "54 sezioni di guida per un Tauren, la prima di 12 passi")
if table.getn(g) > 0 then
  print("  prima:", g[1].name, "passi:", table.getn(g[1].steps))
  print("  ultima:", g[table.getn(g)].name)
end

-- il percorso dell'immagine deve stare dentro Grafite, non dentro Atlas
local e = Grafite.AtlasEntries("Wailing Caverns")
print("mappe del dungeon:", table.getn(e), e[1] and e[1].key, e[2] and e[2].key)
_check(table.getn(e) == 2 and e[1].key == "WailingCaverns" and e[2].key == "WailingCavernsEnt", "dungeon e ingresso")

-- Bottino dei boss (dati di AtlasLoot, dentro Grafite dalla 0.5.0)
print("PNG che si spostano:", conta(Grafite.DATI.cammina))
_check(conta(Grafite.DATI.cammina) == 185 and Grafite.DATI.cammina[11625] and Grafite.DATI.cammina[840]
       and not Grafite.DATI.cammina[3464], "185 PNG che si spostano: Cork Gizelton e Watcher Backus si', Gazrog no")
print("mappe con bottino:", conta(Grafite.LOOTBOSS), " tabelle di bottino:", conta(Grafite.LOOT))
_check(conta(Grafite.LOOTBOSS) == 42 and conta(Grafite.LOOT) == 390, "bottino: 42 mappe, 390 tabelle")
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
_check(trovati == 12 and table.getn(info.bosses) == 12, "tutti e dodici i boss di Wailing Caverns hanno il bottino")
