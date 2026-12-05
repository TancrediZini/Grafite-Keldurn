
---------------------------------------------------------------------------
-- Moduli 1.3: livelli delle zone, guida di livellamento (Atlas), quest dei
-- dungeon (AtlasQuest), bottino dei boss (AtlasLoot), voli, percorso, bottino all'ora.
-- Tutto dentro la tabella X per restare sotto i limiti di Lua 5.0.
---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Ogni file e' un chunk a se': quello che viene da un altro file passa
-- per la tabella Grafite. Vedi CLAUDE.md, "Struttura".
---------------------------------------------------------------------------
local G = Grafite
local SetHead = G.SetHead   -- titolo del pannello che non va a capo

local Clamp, Compass, DB, DiffColor, Dist, DungeonName = G.Clamp, G.Compass, G.DB, G.DiffColor, G.Dist, G.DungeonName
local Here, Lower, Mod, P, QUALITY, QuestBoard = G.Here, G.Lower, G.Mod, G.P, G.QUALITY, G.QuestBoard
local Round, Speed, StripColors, TimeText, Trim, WORLD = G.Round, G.Speed, G.StripColors, G.TimeText, G.Trim, G.WORLD
local World, X, here = G.World, G.X, G.here
local ATLAS, AQUEST = G.ATLAS, G.AQUEST   -- dati di Atlas e AtlasQuest, dentro Grafite dalla 0.4.0
local LOOT, LOOTBOSS = G.LOOT, G.LOOTBOSS   -- bottino dei boss, da AtlasLoot, dalla 0.5.0

X.ZONE_LEVELS = {
  ["Durotar"] = { 1, 10 }, ["Mulgore"] = { 1, 10 }, ["Teldrassil"] = { 1, 10 },
  ["Dun Morogh"] = { 1, 10 }, ["Elwynn Forest"] = { 1, 10 }, ["Tirisfal Glades"] = { 1, 10 },
  ["Darkshore"] = { 10, 20 }, ["The Barrens"] = { 10, 25 }, ["Loch Modan"] = { 10, 20 },
  ["Silverpine Forest"] = { 10, 20 }, ["Westfall"] = { 10, 20 }, ["Redridge Mountains"] = { 15, 25 },
  ["Stonetalon Mountains"] = { 15, 27 }, ["Ashenvale"] = { 18, 30 }, ["Duskwood"] = { 18, 30 },
  ["Hillsbrad Foothills"] = { 20, 30 }, ["Wetlands"] = { 20, 30 }, ["Thousand Needles"] = { 25, 35 },
  ["Alterac Mountains"] = { 30, 40 }, ["Arathi Highlands"] = { 30, 40 }, ["Desolace"] = { 30, 40 },
  ["Stranglethorn Vale"] = { 30, 45 }, ["Dustwallow Marsh"] = { 35, 45 }, ["Badlands"] = { 35, 45 },
  ["Swamp of Sorrows"] = { 35, 45 }, ["Feralas"] = { 40, 50 }, ["Tanaris"] = { 40, 50 },
  ["The Hinterlands"] = { 40, 50 }, ["Searing Gorge"] = { 43, 50 }, ["Azshara"] = { 45, 55 },
  ["Blasted Lands"] = { 45, 55 }, ["Felwood"] = { 48, 55 }, ["Un'Goro Crater"] = { 48, 55 },
  ["Burning Steppes"] = { 50, 58 }, ["Western Plaguelands"] = { 51, 58 }, ["Eastern Plaguelands"] = { 53, 60 },
  ["Silithus"] = { 55, 60 }, ["Winterspring"] = { 55, 60 }, ["Deadwind Pass"] = { 55, 60 },
}

-- "The Barrens |cff..(10-25)|r" colorato rispetto al tuo livello
X.ZoneLevelText = function(zone)
  local r = zone and X.ZONE_LEVELS[zone]
  if not r then return "" end
  local mid = math.floor((r[1] + r[2]) / 2)
  return " " .. DiffColor(mid) .. "(" .. r[1] .. "-" .. r[2] .. ")|r"
end

-- zona citata in un testo (es. "Thunder Bluff - Spirit Rise", "in the barrens")
X.ZoneFromText = function(text)
  local low = Lower(text)
  local best, bestLen
  for name in pairs(WORLD) do
    local key = Lower(name)
    key = string.gsub(key, "^the ", "")
    if string.find(low, key, 1, true) and (not bestLen or string.len(key) > bestLen) then
      best, bestLen = name, string.len(key)
    end
  end
  return best
end

-- prime coordinate "71.94" o "47,36" in un testo (numeri da 1-2 cifre)
X.CoordsFromText = function(text, sep)
  local init = 1
  local pat = sep == "," and "(%d+),(%d+)" or "(%d+)%.(%d+)"
  while true do
    local s, e, a, b = string.find(text, pat, init)
    if not s then return nil end
    if string.len(a) <= 2 and string.len(b) <= 2 then
      local x, y = tonumber(a), tonumber(b)
      if x and y and x <= 100 and y <= 100 then return x, y end
    end
    init = e + 1
  end
end

---------------------------------------------------------------------------
-- Guida di livellamento (dalle mappe "Leveling Guide" di Atlas, ora in ATLAS).
-- Atlas ne ha solo per l'Orda: per l'Alleanza la guida non c'e'.
---------------------------------------------------------------------------
do
  local guides

  local function ForMe(name)
    local fac = UnitFactionGroup and UnitFactionGroup("player")
    local race = UnitRace and UnitRace("player") or ""
    local horde = string.find(name, "Horde") or string.find(name, "Tauren") or string.find(name, "Undead")
      or string.find(name, "Troll") or string.find(name, "Orc")
    if fac == "Horde" and not horde then return false end
    if fac == "Alliance" and horde then return false end
    -- guide di razza (1-12): solo la tua
    if string.find(name, "Tauren") then return race == "Tauren" end
    if string.find(name, "Undead") then return race == "Undead" or race == "Scourge" end
    if string.find(name, "Troll/Orc") then return race == "Troll" or race == "Orc" end
    return true
  end

  local function ParseSteps(t, zone)
    local steps, cur = {}, nil
    for _, line in ipairs(t) do
      if type(line) == "table" then
        local text = Trim(StripColors(line[1] or ""))
        if text == "" then
          cur = nil
        else
          local _, _, n, rest = string.find(text, "^(%d+)%)%s*(.*)$")
          if n then
            cur = { n = tonumber(n), text = rest }
            table.insert(steps, cur)
          elseif cur then
            cur.text = cur.text .. " " .. text
          else
            cur = { text = text }
            table.insert(steps, cur)
          end
        end
      end
    end
    local prev = zone
    for _, s in ipairs(steps) do
      s.zone = X.ZoneFromText(s.text) or zone or prev
      prev = s.zone
      s.x, s.y = X.CoordsFromText(s.text)
      -- coordinate del 1.12: sulla mappa del client (FromDB in core.lua)
      if s.x and s.zone then s.x, s.y = G.FromDB(s.zone, s.x, s.y) end
    end
    return steps
  end

  X.GuidesReset = function() guides = nil end

  X.Guides = function()
    if guides then return guides end
    guides = {}
    if type(ATLAS) ~= "table" then return guides end
    for key, t in pairs(ATLAS) do
      local name = type(t) == "table" and type(t.ZoneName) == "table" and t.ZoneName[1]
      if type(name) == "string" and string.find(name, "Leveling Guide") and ForMe(name) then
        local _, _, lo, hi = string.find(name, "%((%d+)%-(%d+)%)")
        local zone = type(t.Location) == "table" and t.Location[1] or nil
        local steps = ParseSteps(t, zone)
        if table.getn(steps) > 0 then
          table.insert(guides, { key = key, name = name, lo = tonumber(lo) or 0, hi = tonumber(hi) or 0, zone = zone, steps = steps })
        end
      end
    end
    table.sort(guides, function(a, b)
      if a.lo ~= b.lo then return a.lo < b.lo end
      if a.hi ~= b.hi then return a.hi < b.hi end
      return a.key < b.key
    end)
    return guides
  end

  local function IndexOf(key)
    for i, g in ipairs(X.Guides()) do if g.key == key then return i end end
    return nil
  end

  -- sezione e passo attuali; alla prima volta sceglie la sezione del tuo livello
  X.GuideCurrent = function()
    local list = X.Guides()
    if table.getn(list) == 0 then return nil end
    local db = DB()
    if type(db.guide) ~= "table" then db.guide = {} end
    local gi = db.guide.key and IndexOf(db.guide.key)
    if not gi then
      local level = UnitLevel("player") or 1
      gi = 1
      for i, g in ipairs(list) do
        if g.lo <= level then gi = i end
        if g.lo <= level and g.hi >= level then gi = i break end
      end
      db.guide.key, db.guide.step = list[gi].key, 1
    end
    local g = list[gi]
    local si = Clamp(db.guide.step or 1, 1, table.getn(g.steps))
    db.guide.step = si
    return g, g.steps[si], gi, si
  end

  X.GuideMove = function(delta)
    local g, _, gi, si = X.GuideCurrent()
    if not g then return end
    local list = X.Guides()
    si = si + delta
    if si > table.getn(g.steps) then
      if gi < table.getn(list) then gi, si = gi + 1, 1 else si = table.getn(g.steps) end
    elseif si < 1 then
      if gi > 1 then gi = gi - 1 si = table.getn(list[gi].steps) else si = 1 end
    end
    DB().guide = { key = list[gi].key, step = si }
  end

  X.GuideSection = function(delta)
    local g, _, gi = X.GuideCurrent()
    if not g then return end
    local list = X.Guides()
    gi = Clamp(gi + delta, 1, table.getn(list))
    DB().guide = { key = list[gi].key, step = 1 }
  end

  X.GuideSet = function(step)
    local g = X.GuideCurrent()
    if g then DB().guide.step = Clamp(step, 1, table.getn(g.steps)) end
  end

  -- bersaglio della freccia in modalita' guida
  X.GuideTarget = function()
    local g, s, _, si = X.GuideCurrent()
    if not g then
      return { label = "Guida non disponibile", sub = "Atlas ne ha solo per l'Orda", guideText = true }
    end
    local label = "Guida " .. (s.n or si) .. ")"
    if s.x and s.zone then
      return { zone = s.zone, x = s.x, y = s.y, label = label, sub = s.text, guide = true }
    end
    return { label = label, sub = s.text, guideText = true, guide = true }
  end
end

-- testo spezzato in righe da circa n caratteri
X.Wrap = function(text, n)
  local out, line = {}, ""
  local pos = 1
  while true do
    local s, e, word = string.find(text, "(%S+)", pos)
    if not s then break end
    pos = e + 1
    if line == "" then line = word
    elseif string.len(line) + 1 + string.len(word) > n then
      table.insert(out, line)
      line = word
    else
      line = line .. " " .. word
    end
  end
  if line ~= "" then table.insert(out, line) end
  return out
end

---------------------------------------------------------------------------
-- AtlasQuest: tutte le quest di un dungeon per la tua fazione
---------------------------------------------------------------------------
do
  local AQ_CAPTION = {
    ["Deadmines"] = "The Deadmines", ["Lower Blackrock Spire"] = "Blackrock Spire",
    ["Upper Blackrock Spire"] = "Blackrock Spire", ["The Sunken Temple"] = "The Temple of Atal'Hakkar",
    ["Dire Maul (East)"] = "Dire Maul", ["Dire Maul (North)"] = "Dire Maul", ["Dire Maul (West)"] = "Dire Maul",
    ["SM: Library"] = "Scarlet Monastery", ["SM: Armory"] = "Scarlet Monastery",
    ["SM: Cathedral"] = "Scarlet Monastery", ["SM: Graveyard"] = "Scarlet Monastery",
  }
  local cache = {}

  -- un valore di AtlasQuest: prima erano globali (Inst1Quest1_Aim...),
  -- adesso sono chiavi di AQUEST, dentro Grafite.
  local function AQV(name)
    return AQUEST and AQUEST[name]
  end

  -- "Reward: 1 or 2 and 3" di AtlasQuest, in italiano. I numeri restano:
  -- sono quelli delle righe delle ricompense.
  local function Ricompensa(t)
    if type(t) ~= "string" then return nil end
    t = Trim(StripColors(t))
    if string.find(t, "^No Reward") then return "Nessuna ricompensa" end
    t = string.gsub(t, "^Reward:%s*", "Ricompensa: ")
    t = string.gsub(t, " or ", " o ")
    t = string.gsub(t, " and ", " e ")
    return t
  end

  -- Le ricompense di una quest: Inst1Quest1name1 (nome), ...ID1 (id
  -- dell'oggetto), ...ITC1 (colore), ...description1 (tipo), fino a sei; per
  -- l'Orda con _HORDE in coda, come le legge AtlasQuest. Gli id vengono da
  -- AtlasQuest_Items.lua (0.9.7).
  local function Ricompense(pre, suf)
    local out = {}
    for n = 1, 6 do
      local nm = AQV(pre .. "name" .. n .. suf)
      if type(nm) == "string" and nm ~= "" then
        table.insert(out, { n = n, id = tonumber(AQV(pre .. "ID" .. n .. suf)),
          text = (AQV(pre .. "ITC" .. n .. suf) or "|cffffffff") .. nm .. "|r",
          kind = AQV(pre .. "description" .. n .. suf) })
      end
    end
    return out
  end

  -- tutte le quest delle istanze la cui didascalia soddisfa Vuoi()
  local function Raccogli(Vuoi)
    local out = {}
    local horde = (UnitFactionGroup and UnitFactionGroup("player")) == "Horde"
    for i = 1, 40 do
      local caption = AQV("Inst" .. i .. "Caption")
      if type(caption) == "string" then
        if Vuoi(caption) then
          local count = tonumber((string.gsub(AQV("Inst" .. i .. (horde and "QAH" or "QAA")) or "", "%D.*$", ""))) or 0
          for k = 1, math.max(count, 1) + 3 do
            local base = "Inst" .. i .. "Quest" .. k .. (horde and "_HORDE" or "")
            local title = AQV(base)
            if type(title) == "string" and title ~= "" then
              local loc = StripColors(AQV(base .. "_Location") or "")
              local q = {
                title = Trim(string.gsub(title, "^%d+%.%s*", "")),
                level = tonumber(AQV(base .. "_Level")), attain = tonumber(AQV(base .. "_Attain")),
                aim = StripColors(AQV(base .. "_Aim") or ""), location = loc,
                note = StripColors(AQV(base .. "_Note") or ""), prequest = StripColors(AQV(base .. "_Prequest") or ""),
                part = (AQ_CAPTION[caption] and caption) or nil,
              }
              q.zone = X.ZoneFromText(loc)
              q.x, q.y = X.CoordsFromText(loc, ",")
              if q.x and q.zone then q.x, q.y = G.FromDB(q.zone, q.x, q.y) end
              local _, _, giver = string.find(loc, "^([^%(]+)%(")
              q.giver = giver and Trim(giver) or loc
              local suf = horde and "_HORDE" or ""
              q.rewardText = Ricompensa(AQV("Inst" .. i .. "Quest" .. k .. "Rewardtext" .. suf))
              q.rewards = Ricompense("Inst" .. i .. "Quest" .. k, suf)
              table.insert(out, q)
            end
          end
        end
      end
    end
    return out
  end

  X.AQReset = function() cache = {} end

  X.AQ = function(dname)
    if cache[dname] then return cache[dname] end
    cache[dname] = Raccogli(function(cap) return DungeonName(AQ_CAPTION[cap] or cap) == dname end)
    return cache[dname]
  end

  -- per raid e campi di battaglia la didascalia la sappiamo gia'
  X.AQCap = function(want)
    if not want then return {} end
    local k = "#" .. want
    if cache[k] then return cache[k] end
    cache[k] = Raccogli(function(cap) return cap == want end)
    return cache[k]
  end
end

---------------------------------------------------------------------------
-- Raid e campi di battaglia
---------------------------------------------------------------------------
-- Per i 19 dungeon Grafite ha un percorso dei boss scritto a mano
-- (data/dati_dungeon.lua). Per raid e PvP non ce l'ha, ma le mappe di Atlas
-- hanno le righe numerate con l'id del PNG: bastano per elenco, livelli,
-- bottino (stessa riga in LOOTBOSS) e quest.
---------------------------------------------------------------------------
do
  local RAID = { "MoltenCore", "BlackwingLair", "OnyxiasLair", "ZulGurub",
    "TheRuinsofAhnQiraj", "TheTempleofAhnQiraj", "Naxxramas",
    "Azuregos", "LordKazzak", "FourDragons" }
  local PVP = { "WarsongGulch", "ArathiBasin", "AlteracValleyNorth", "AlteracValleySouth" }
  -- didascalia con cui AtlasQuest le chiama
  local CAP = {
    MoltenCore = "Molten Core", BlackwingLair = "Blackwing Lair",
    OnyxiasLair = "Onyxias Lair", ZulGurub = "Zul'Gurub",
    TheRuinsofAhnQiraj = "Ruins of Ahn'Qiraj", TheTempleofAhnQiraj = "Temple of Ahn'Qiraj",
    Naxxramas = "Naxxramas", Azuregos = "Azuregos", LordKazzak = "Lord Kazzak",
    FourDragons = "Dragons of Nightmare", WarsongGulch = "Warsong Gulch",
    ArathiBasin = "Arathi Basin", AlteracValleyNorth = "Alterac Valley",
    AlteracValleySouth = "Alterac Valley",
    -- i dungeon che AtlasQuest chiama in un altro modo; per gli altri basta
    -- il nome della zona, e una didascalia che non esiste da' zero quest
    TheDeadmines = "Deadmines", TheSunkenTemple = "The Sunken Temple",
    BlackrockSpireLower = "Lower Blackrock Spire",
    BlackrockSpireUpper = "Upper Blackrock Spire",
    SMArmory = "SM: Armory", SMCathedral = "SM: Cathedral",
    SMGraveyard = "SM: Graveyard", SMLibrary = "SM: Library",
  }
  local cache = {}

  local function Nome(key, t)
    return (type(t.ZoneName) == "table" and t.ZoneName[1]) or key
  end

  X.InstanceKind = function(key)
    for _, k in ipairs(RAID) do if k == key then return "raid" end end
    for _, k in ipairs(PVP) do if k == key then return "pvp" end end
    return nil
  end

  X.InstanceList = function(kind)
    local out = {}
    for _, key in ipairs((kind == "pvp") and PVP or RAID) do
      local t = ATLAS and ATLAS[key]
      if t then
        table.insert(out, { key = key, kind = kind, name = Nome(key, t), levels = t.LevelRange or "" })
      end
    end
    return out
  end

  X.InstanceInfo = function(key)
    if cache[key] then return cache[key] end
    local t = ATLAS and ATLAS[key]
    if not t then return nil end
    local e = { key = key, kind = X.InstanceKind(key), name = Nome(key, t),
                levels = t.LevelRange or "", caption = CAP[key] or Nome(key, t),
                bosses = {}, lines = {} }
    for i, line in ipairs(t) do
      if type(line) == "table" and line[1] then
        local text = Trim(StripColors(line[1]))
        if text ~= "" then table.insert(e.lines, text) end
        if line[2] == 2 and line[3] then
          local _, _, num, nome = string.find(text, "^(%w+)%)%s*(.+)$")
          if num and nome then
            local b = { name = Trim(nome), ids = { line[3] }, atlas = num,
                        atlasKey = key, atlasIndex = i, note = "", drops = {} }
            local lvl = G.EntryLevel and G.EntryLevel(line[3])
            if lvl then b.lvl = lvl end
            table.insert(e.bosses, b)
          end
        end
      end
    end
    cache[key] = e
    return e
  end
end

---------------------------------------------------------------------------
-- Bottino curato di un boss: dati di AtlasLoot, dentro Grafite dalla 0.5.0.
-- LOOTBOSS[chiave della mappa][riga] da' la chiave del bottino; la riga e'
-- la stessa riga della mappa di Atlas, cioe' boss.atlasIndex.
---------------------------------------------------------------------------
X.LootFor = function(boss)
  if not boss.atlasKey or not boss.atlasIndex then return nil end
  if type(LOOTBOSS) ~= "table" or type(LOOT) ~= "table" then return nil end
  local keys = LOOTBOSS[boss.atlasKey]
  local lootKey = keys and keys[boss.atlasIndex]
  local items = lootKey and lootKey ~= "" and LOOT[lootKey]
  if type(items) ~= "table" then return nil end
  local out = {}
  for _, it in ipairs(items) do
    local raw = it[2] or ""
    local _, _, q = string.find(raw, "=q(%d)=")
    local name = string.gsub(raw, "=q%d=", "")
    table.insert(out, { id = it[1], text = (QUALITY[tonumber(q or 1)] or "|cffffffff") .. name .. "|r",
                        chance = it[3], icon = it[4] })
  end
  return out
end

---------------------------------------------------------------------------
-- Voli: i nodi scoperti (dalla finestra del maestro di volo) e il consiglio
---------------------------------------------------------------------------
X.CONT = { [1] = { 36799.81, 24533.20 }, [2] = { 35199.90, 23466.60 } }

X.RecordFlights = function()
  if not NumTaxiNodes or not TaxiNodePosition then return end
  local zone = Here() or here.zone
  local e = zone and WORLD[zone]
  local c = e and e[1]
  if not c then return end
  local db = DB()
  if type(db.flights) ~= "table" then db.flights = {} end
  if type(db.flights[c]) ~= "table" then db.flights[c] = {} end
  local n = 0
  for i = 1, NumTaxiNodes() do
    local kind = TaxiNodeGetType and TaxiNodeGetType(i)
    if kind ~= "NONE" then
      local name = TaxiNodeName(i)
      local x, y = TaxiNodePosition(i)
      if name and x and y and (x > 0 or y > 0) then
        db.flights[c][name] = { x = x * X.CONT[c][1], y = y * X.CONT[c][2] }
        n = n + 1
      end
    end
  end
  return n
end

X.ShortNode = function(name)
  local _, _, a = string.find(name or "", "^([^,]+)")
  return a or name or "?"
end

-- "Volo: Crossroads -> Thunder Bluff (~2:40 invece di 6:10)" oppure nil
X.FlightHint = function(zone, px, py, tzone, tx, ty, dist)
  if not dist or dist < 1200 then return nil end
  local c1, ax, ay = World(zone, px, py)
  local c2, bx, by = World(tzone, tx, ty)
  if not c1 or c1 ~= c2 then return nil end
  local nodes = DB().flights and DB().flights[c1]
  if type(nodes) ~= "table" then return nil end
  local function D(x1, y1, x2, y2) local dx, dy = x2 - x1, y2 - y1 return math.sqrt(dx * dx + dy * dy) end
  local A, dA, B, dB
  for name, p in pairs(nodes) do
    local d1 = D(ax, ay, p.x, p.y)
    local d2 = D(bx, by, p.x, p.y)
    if not dA or d1 < dA then A, dA = name, d1 end
    if not dB or d2 < dB then B, dB = name, d2 end
  end
  if not A or not B or A == B then return nil end
  local v = math.max(Speed() or 7, 7)
  local fly = D(nodes[A].x, nodes[A].y, nodes[B].x, nodes[B].y) * 1.25 / 30 + 15
  local tFly = dA / v + fly + dB / v
  local tWalk = dist / v
  if tFly < tWalk * 0.8 and tWalk - tFly > 45 then
    return "Volo: " .. X.ShortNode(A) .. " > " .. X.ShortNode(B) .. " (~" .. TimeText(tFly) .. " invece di " .. TimeText(tWalk) .. ")"
  end
  return nil
end

---------------------------------------------------------------------------
-- Percorso: ordine piu' corto (vicino piu' vicino) tra gli obiettivi della zona
---------------------------------------------------------------------------
X.RoutePoints = function(zone)
  local hz, px, py = Here()
  if not hz or hz ~= zone then return nil end
  local pts = {}
  for _, q in ipairs(QuestBoard().list) do
    if q.tracked and q.point and q.pzone == zone then
      table.insert(pts, { x = q.point.x, y = q.point.y })
    end
  end
  local route = { { x = px, y = py } }
  local cx, cy = px, py
  while table.getn(pts) > 0 and table.getn(route) <= 6 do
    local bi, bd
    for i, p in ipairs(pts) do
      local d = Dist(zone, cx, cy, zone, p.x, p.y)
      if d and (not bd or d < bd) then bi, bd = i, d end
    end
    if not bi then break end
    local p = table.remove(pts, bi)
    table.insert(route, p)
    cx, cy = p.x, p.y
  end
  if table.getn(route) < 2 then return nil end
  return route
end

---------------------------------------------------------------------------
-- Bottino: oro raccolto + valore al mercante degli oggetti (Keldurn Sell Price)
---------------------------------------------------------------------------
do
  local WINDOW = 1200
  local events, start = {}, nil

  X.LootStart = function() if not start then start = GetTime() end end
  X.LootReset = function() events, start = {}, GetTime() end

  local function Add(copper, kind)
    if copper and copper > 0 then
      X.LootStart()
      table.insert(events, { t = GetTime(), c = copper, kind = kind })
    end
  end

  X.OnMoneyMsg = function(msg)
    if type(msg) ~= "string" then return end
    local _, _, g = string.find(msg, "(%d+) Gold")
    local _, _, s = string.find(msg, "(%d+) Silver")
    local _, _, c = string.find(msg, "(%d+) Copper")
    Add((tonumber(g) or 0) * 10000 + (tonumber(s) or 0) * 100 + (tonumber(c) or 0), "oro")
  end

  X.OnLootMsg = function(msg)
    if type(msg) ~= "string" or not string.find(msg, "^You receive loot") then return end
    local _, _, id = string.find(msg, "item:(%d+)")
    local _, _, n = string.find(msg, "x(%d+)%.?$")
    id, n = tonumber(id), tonumber(n) or 1
    local prices = type(KeldurnSellPriceDB) == "table" and type(KeldurnSellPriceDB.prices) == "table" and KeldurnSellPriceDB.prices
    local p = id and prices and tonumber(prices[id])
    if p then Add(p * n, "oggetti") end
  end

  X.LootStats = function()
    if not start then return nil end
    local now = GetTime()
    while events[1] and now - events[1].t > WINDOW do table.remove(events, 1) end
    local gold, items = 0, 0
    for _, e in ipairs(events) do
      if e.kind == "oro" then gold = gold + e.c else items = items + e.c end
    end
    local span = math.min(WINDOW, now - start)
    if span < 120 or gold + items == 0 then return { gold = gold, items = items, span = span } end
    return { gold = gold, items = items, span = span, perHour = (gold + items) / span * 3600 }
  end
end

X.Money = function(copper)
  copper = math.floor(copper or 0)
  local g = math.floor(copper / 10000)
  local s = math.floor(Mod(copper, 10000) / 100)
  local c = Mod(copper, 100)
  if g > 0 then return g .. "g " .. s .. "s" end
  if s > 0 then return s .. "s " .. c .. "c" end
  return c .. "c"
end

---------------------------------------------------------------------------
-- Pannello in modalita' guida
---------------------------------------------------------------------------
X.Cut = function(text, n)
  if string.len(text) > n then return string.sub(text, 1, n - 3) .. "..." end
  return text
end

X.GuideSpecs = function(specs)
  local db = DB()
  local g, s, gi, si = X.GuideCurrent()
  if not g then
    SetHead("Guida", "")
    table.insert(specs, { kind = "obj", left = "|cff888888Guida di livellamento: Atlas ne ha solo per l'Orda|r" })
    return
  end
  SetHead("Guida " .. g.lo .. "-" .. g.hi .. " |cffaaaaaa" .. (g.zone or "") .. "|r", si .. "/" .. table.getn(g.steps))
  if si > 1 then
    local p = g.steps[si - 1]
    table.insert(specs, { kind = "gstep", step = si - 1, left = "|cff777777" .. (p.n or (si - 1)) .. ") " .. X.Cut(p.text, 46) .. "|r" })
  end
  for i, l in ipairs(X.Wrap(s.text, 48)) do
    local prefix = i == 1 and ("|cff55ff55> " .. (s.n or si) .. ")|r ") or "    "
    table.insert(specs, { kind = "gstep", step = si, left = prefix .. "|cffffffff" .. l .. "|r" })
  end
  if s.x then
    local zone, px, py = Here()
    local d, dx, dy = Dist(zone, px, py, s.zone, s.x, s.y)
    local where = (s.zone or "?") .. " " .. s.x .. "," .. s.y
    table.insert(specs, { kind = "obj", left = "    |cff9fd0ff" .. (d and (Round(d) .. " yd " .. Compass(dx, dy) .. " - ") or "") .. where .. "|r" })
  end
  for k = 1, 3 do
    local n = g.steps[si + k]
    if n then
      table.insert(specs, { kind = "gstep", step = si + k, left = "|cffbbbbbb" .. (n.n or (si + k)) .. ") " .. X.Cut(n.text, 46) .. "|r" })
    end
  end
  table.insert(specs, { kind = "more", left = "|cff88aaff<  Passo precedente|r", action = "gprev" })
  table.insert(specs, { kind = "more", left = "|cff88aaffPasso successivo  >|r", action = "gnext" })
  table.insert(specs, { kind = "more", left = "|cff6688ccSezione successiva >>   (clic destro: precedente)|r", action = "gsec" })
  if db.arrowSource ~= "guida" then
    table.insert(specs, { kind = "more", left = "|cff55ff55Metti la freccia sulla guida|r", action = "gsource" })
  end
end

---------------------------------------------------------------------------
-- Righe di avanzamento nel tooltip dei mostri (Fase 3)
--
-- Fino alla 0.7.0 le scriveva pfQuest. Il client 1.12 non ha HookScript, e
-- GameTooltip:SetUnit non si puo' agganciare senza sostituire l'API a tutti:
-- si guarda il tooltip mentre e' aperto, dieci volte al secondo, e si
-- aggiunge la riga quando il nome cambia. E' lo stesso rimedio della
-- pfQuest-Keldurn, e per lo stesso motivo (vedi pfQuest/README-Keldurn.md).
--
-- Si tocca solo il tooltip di un'unita': quelli degli oggetti restano agli
-- addon dell'utente (aux, Bagshui), che non vanno disturbati.
---------------------------------------------------------------------------
do
  local last, lastN = nil, 0
  local watcher = CreateFrame("Frame")

  local function Lines()
    local n = GameTooltip.NumLines and GameTooltip:NumLines() or 0
    return n
  end

  -- Di chi e' il tooltip aperto, se e' di un'unita'. Il client di Keldurn
  -- non ha GameTooltip:GetUnit, che sulla 1.12 vera c'e' (la 0.9.0 ci e'
  -- cascata e dava errore dieci volte al secondo): il ripiego e' l'unita'
  -- sotto il mouse, che se non c'e' vale nil, ed e' proprio quello che
  -- serve per non toccare i tooltip degli oggetti di aux e Bagshui.
  --
  -- Quale dei due funziona si prova una volta sola e ci si ricorda: se non
  -- ne funziona nessuno la funzione si spegne da sola invece di riprovare
  -- in eterno. Vale anche per "mouseover", che su questo client potrebbe
  -- non esserci.
  local mode   -- nil = da provare, "unit", "mouseover", false = non si puo'

  local function TipUnit()
    if mode == false then return nil end
    if mode == nil then
      if GameTooltip.GetUnit then
        local ok = pcall(function() return GameTooltip:GetUnit() end)
        if ok then mode = "unit" end
      end
      if not mode and UnitName then
        local ok = pcall(function() return UnitName("mouseover") end)
        if ok then mode = "mouseover" end
      end
      if not mode then
        mode = false
        return nil
      end
    end
    local ok, name
    if mode == "unit" then
      ok, name = pcall(function() return GameTooltip:GetUnit() end)
    else
      ok, name = pcall(function() return UnitName("mouseover") end)
    end
    if ok and name and name ~= "" then return name end
    return nil
  end

  local function Scan()
    if not GameTooltip or not GameTooltip.IsShown or not GameTooltip:IsShown() then
      last = nil
      return
    end
    local name = TipUnit()
    if not name then
      -- non e' il tooltip di un'unita': non si tocca
      last = nil
      return
    end
    local n = Lines()
    -- gia' scritte: il tooltip non e' cambiato sotto di noi
    if last == name and n == lastN then return end
    last, lastN = name, n
    local tips = G.QuestTips and G.QuestTips(name)
    if not tips then return end
    for _, t in ipairs(tips) do
      local right = t.prog and ("|cffaaaaaa" .. t.prog .. "|r") or ""
      local left = "|cffffd200" .. t.title .. "|r"
      if t.item then left = left .. " |cffffffff(" .. t.item .. ")|r" end
      if GameTooltip.AddDoubleLine then
        GameTooltip:AddDoubleLine(left, right)
      elseif GameTooltip.AddLine then
        GameTooltip:AddLine(left .. (t.prog and ("  " .. t.prog) or ""))
      end
    end
    if GameTooltip.Show then GameTooltip:Show() end
    lastN = Lines()
  end

  local acc = 0
  watcher:SetScript("OnUpdate", function(a, b)
    acc = acc + (b or arg1 or 0)
    if acc < 0.1 then return end
    acc = 0
    Scan()
  end)

  X.TipScan = Scan
  X.TipUnit = TipUnit
end

---------------------------------------------------------------------------
-- Misure: dove stanno davvero i PNG su Keldurn (Fase 4, primo passo)
--
-- Quando parli con un PNG (dialogo, quest, mercante, volo, addestratore,
-- banca) sei a pochi passi da lui: la tua posizione in quel momento e' la
-- sua, con l'errore della distanza di interazione (5-6 iarde). Grafite la
-- confronta col punto del database, la salva in GrafiteDB.misure e avvisa
-- se lo scarto supera SOGLIA.
-- Per ora si misura soltanto, non si corregge niente. Serve a capire se gli
-- scarti sono sparsi (PNG messi altrove su Keldurn, da imparare uno per
-- uno) o sistematici per zona (la mappa del client di Keldurn proiettata in
-- modo diverso, da correggere con una calibrazione). Vedi /gf misure.
-- (0.9.11: l'utente ha visto Ziz Fizziks a 46 iarde dal punto del database.
-- Estrazione e calcolo sono stati verificati: il punto e' identico a quello
-- di pfQuest, e le distanze tornano col conto a mano.)
---------------------------------------------------------------------------
do
  local SOGLIA = 10      -- iarde: sotto, e' la distanza di interazione
  local Print = G.Print
  local detto = {}       -- un avviso per PNG a sessione

  -- Il punto del database piu' vicino a x, y per un PNG con quel nome nella
  -- zona. x, y sono grezzi (mappa del 1.12: servono a calcolare la
  -- correzione); cx, cy sono sulla mappa del client, e da li' si misurano
  -- d, dx, dy, che vanno dal punto a te (cioe' al PNG vero).
  local function DBPoint(name, zone, x, y)
    local zid = G.DBZoneId and G.DBZoneId(zone)
    if not zid then return nil end
    local best
    for _, id in ipairs(G.DBIds("pngn", name)) do
      for _, c in ipairs(G.EntryCoords(id) or {}) do
        if c[3] == zid then
          local cx, cy = G.FromDB(zone, c[1], c[2])
          local d, dx, dy = Dist(zone, cx, cy, zone, x, y)
          if d and (not best or d < best.d) then
            best = { x = c[1], y = c[2], cx = cx, cy = cy, d = d, dx = dx, dy = dy }
          end
        end
      end
    end
    return best
  end

  -- Un PNG che si sposta: lo dice l'elenco di Grafite (DATI.cammina, vedi
  -- data/db_cammina.lua) oppure lo ha imparato Grafite, misurandolo in due
  -- posti lontani piu' di CAMMINA_DIST iarde. Quando gli parli sta dove l'hai
  -- fermato, non nel punto del database: le sue misure non servono alla
  -- correzione delle mappe e non fanno avvisi.
  local CAMMINA_DIST = 20
  local function Cammina(zone, name)
    local db = DB()
    if type(db.cammina) == "table" and db.cammina[zone .. "|" .. name] then return true end
    local list = G.DATI and G.DATI.cammina
    if list then
      for _, id in ipairs(G.DBIds("pngn", name)) do
        if list[id] then return true end
      end
    end
    return false
  end
  X.Cammina = Cammina

  -- Dopo una correzione nuova o cambiata: tutto quello che aveva coordinate
  -- del database in memoria si rifa'.
  X.MapsChanged = function()
    G.ResetZoneCache()
    if G.InvalidatePoints then G.InvalidatePoints(true) end
    if G.InvalidateDB then G.InvalidateDB() end
    if G.InvalidatePins then G.InvalidatePins() end
    if X.AQReset then X.AQReset() end
    if X.GuidesReset then X.GuidesReset() end
    G.S.boardCache = nil
    if G.ResolveTarget then G.ResolveTarget() end
  end

  -- Retta dei minimi quadrati: reale = a * database + b
  local function Retta(xs, ys)
    local n, sx, sy = table.getn(xs), 0, 0
    for i = 1, n do sx, sy = sx + xs[i], sy + ys[i] end
    local mx, my = sx / n, sy / n
    local num, den = 0, 0
    for i = 1, n do num, den = num + (xs[i] - mx) * (ys[i] - my), den + (xs[i] - mx) * (xs[i] - mx) end
    if den == 0 then return nil end
    local a = num / den
    return a, my - a * mx
  end

  local function Mediana(t)
    local c = {}
    for i = 1, table.getn(t) do c[i] = t[i] end
    table.sort(c)
    local n = table.getn(c)
    if n == 0 then return 0 end
    return c[math.floor((n + 1) / 2)]
  end

  -- Dalle misure di una zona, i confini della mappa che il client usa per
  -- quella zona: per ogni asse reale = a * database + b, con a uguale (o
  -- quasi) sui due assi perche' una mappa resta in proporzione. Le misure
  -- che restano lontane dalla retta (un PNG che cammina, un PNG che su
  -- Keldurn sta davvero altrove) si scartano e si rifa' il conto.
  -- Attenzione ai PNG che camminano:
  -- quando gli parli stanno dove li hai fermati, non nel punto di comparsa
  -- del database. Tre difese: almeno MIN_PNG PNG sparsi per la zona; le misure
  -- lontane dalla retta piu' di MAX_RESID iarde si scartano e si rifa' il
  -- conto; e se a scartarne sono troppe (piu' di 1 - MIN_TENUTE) la zona non
  -- si calibra: misure cosi' confuse non stanno su una sola correzione.
  -- Restituisce { w, h, x0, y0 }, il numero di PNG usati, lo scarto mediano
  -- prima e dopo; oppure nil se le misure non bastano o non serve.
  local MIN_PNG, MIN_SPREAD, MAX_RESID, MIN_TENUTE = 4, 4, 20, 0.6

  X.Calibra = function(zone)
    local e = WORLD[zone]
    if not e then return nil end
    local W, H = e[3], e[4]
    local pts = {}
    for _, m in pairs(DB().misure or {}) do
      if m.zone == zone and m.dbx and m.x and not Cammina(zone, m.name) then table.insert(pts, m) end
    end
    local tutte = table.getn(pts)
    local ax, bx, ay, by
    -- Si scarta una misura alla volta, la peggiore, e si rifa' la retta.
    -- Scartare in un colpo tutte quelle oltre MAX_RESID non funziona: un PNG
    -- fermato a centinaia di iarde tira la prima retta dalla sua parte, i PNG
    -- buoni ne risultano lontani anche loro e si buttano via insieme a lui
    -- (trovato con la prova, 0.9.12).
    while true do
      if table.getn(pts) < MIN_PNG then return nil end
      local dx, kx, dy, ky = {}, {}, {}, {}
      local lox, hix, loy, hiy = 100, 0, 100, 0
      for i, m in ipairs(pts) do
        dx[i], kx[i], dy[i], ky[i] = m.dbx, m.x, m.dby, m.y
        lox, hix = math.min(lox, m.dbx), math.max(hix, m.dbx)
        loy, hiy = math.min(loy, m.dby), math.max(hiy, m.dby)
      end
      -- PNG tutti nello stesso posto: una retta non si puo' tracciare
      if hix - lox < MIN_SPREAD or hiy - loy < MIN_SPREAD then return nil end
      ax, bx = Retta(dx, kx)
      ay, by = Retta(dy, ky)
      if not ax or not ay then return nil end
      local worst, wd = nil, 0
      for i, m in ipairs(pts) do
        local rx = (m.x - (ax * m.dbx + bx)) * W / 100
        local ry = (m.y - (ay * m.dby + by)) * H / 100
        local r = math.sqrt(rx * rx + ry * ry)
        if r > wd then worst, wd = i, r end
      end
      if wd <= MAX_RESID then break end
      table.remove(pts, worst)
    end
    if table.getn(pts) < MIN_PNG or table.getn(pts) < MIN_TENUTE * tutte then return nil end
    -- una mappa: scala plausibile e uguale sui due assi
    if ax < 0.5 or ax > 2 or ay < 0.5 or ay > 2 or math.abs(ax - ay) > 0.1 then return nil end
    local prima, dopo = {}, {}
    for i, m in ipairs(pts) do
      local px, py = (m.x - m.dbx) * W / 100, (m.y - m.dby) * H / 100
      local rx, ry = (m.x - (ax * m.dbx + bx)) * W / 100, (m.y - (ay * m.dby + by)) * H / 100
      prima[i], dopo[i] = math.sqrt(px * px + py * py), math.sqrt(rx * rx + ry * ry)
    end
    local mp, md = Mediana(prima), Mediana(dopo)
    -- serve solo se la mappa del database sbaglia davvero, e la correzione rimedia
    if mp < 20 or md > 12 then return nil end
    local w, h = W / ax, H / ay
    return { w, h, e[5] - bx * w / 100, e[6] - by * h / 100 }, table.getn(pts), mp, md
  end

  -- dopo ogni misura: se le misure della zona danno una correzione nuova (o
  -- diversa da quella che c'e'), la si adotta e lo si dice
  local function Aggiorna(zone)
    local fix, n, mp, md = X.Calibra(zone)
    if not fix then return end
    local db = DB()
    if type(db.mapfix) ~= "table" then db.mapfix = {} end
    local old = G.MapFix(zone)
    local cambia = not old
    if old then
      for i = 1, 4 do if math.abs(old[i] - fix[i]) > 1 then cambia = true end end
    end
    if not cambia then return end
    db.mapfix[zone] = fix
    X.MapsChanged()
    -- si annuncia solo la prima correzione di una zona: ogni misura nuova la
    -- sposta di qualche iarda, e ripeterlo a ogni PNG sarebbe rumore
    if old then return end
    Print(string.format("%s: la mappa di Keldurn non coincide con quella del database. Corretti tutti i punti della zona (%d PNG misurati: scarto da %d a %d iarde).",
      zone, n, Round(mp), Round(md)))
  end

  X.Misura = function()
    local name = UnitName and UnitName("npc")
    if type(name) ~= "string" or name == "" then return nil end
    local zone, x, y = Here()
    if not zone then return nil end
    local p = DBPoint(name, zone, x, y)
    if not p then return nil end
    local db = DB()
    if type(db.misure) ~= "table" then db.misure = {} end
    local key = zone .. "|" .. name
    -- misurato prima altrove: si sposta
    local old = db.misure[key]
    if old and old.x then
      local dd = Dist(zone, old.x, old.y, zone, x, y)
      if dd and dd > CAMMINA_DIST then
        if type(db.cammina) ~= "table" then db.cammina = {} end
        db.cammina[key] = true
      end
    end
    db.misure[key] = { zone = zone, name = name, x = x, y = y, dbx = p.x, dby = p.y,
                       d = p.d, dx = p.dx, dy = p.dy, t = time and time() or 0 }
    Aggiorna(zone)
    -- lo scarto si rifa' con la correzione di adesso (magari appena nata)
    p = DBPoint(name, zone, x, y)
    db.misure[key].d, db.misure[key].dx, db.misure[key].dy = p.d, p.dx, p.dy
    if p.d > SOGLIA and not detto[key] and not Cammina(zone, name) then
      detto[key] = true
      Print(string.format("%s non e' dove dice il database: %d iarde piu' a %s (database %.1f, %.1f; qui %.1f, %.1f). /gf misure per il riepilogo.",
        name, Round(p.d), Compass(p.dx, p.dy), p.cx, p.cy, x, y))
    end
    return p
  end

  -- /gf misure [tutte | azzera]: le misure della zona in cui sei (o di tutte),
  -- e per ogni zona lo spostamento medio. Se le misure di una zona puntano
  -- tutte dalla stessa parte, lo spostamento medio e' grande quasi quanto lo
  -- scarto medio: e' sistematico. Se puntano a caso, e' piccolo.
  X.Misure = function(rest)
    local db = DB()
    if rest == "azzera" then
      db.misure, db.mapfix, db.cammina = {}, {}, {}
      X.MapsChanged()
      Print("misure e correzioni imparate cancellate (restano quelle che Grafite conosce gia').")
      return
    end
    local list = {}
    -- lo scarto si rifa' con la correzione di adesso: le misure salvate prima
    -- che la zona avesse una correzione (o con una vecchia) direbbero il falso
    for _, m in pairs(db.misure or {}) do
      if m.dbx and m.x then
        local cx, cy = G.FromDB(m.zone, m.dbx, m.dby)
        local d, dx, dy = Dist(m.zone, cx, cy, m.zone, m.x, m.y)
        if d then m.d, m.dx, m.dy = d, dx, dy end
      end
      table.insert(list, m)
    end
    if table.getn(list) == 0 then
      Print("nessuna misura: parla con qualche PNG (quest, mercanti, voli) e riprova.")
      return
    end
    local cur = Here()
    local zones, order = {}, {}
    for _, m in ipairs(list) do
      if rest == "tutte" or m.zone == cur then
        local z = zones[m.zone]
        if not z then z = { n = 0, sd = 0, sx = 0, sy = 0, list = {} } zones[m.zone] = z table.insert(order, m.zone) end
        -- chi si sposta si elenca ma non entra nelle medie della zona
        m.cammina = Cammina(m.zone, m.name) or nil
        if not m.cammina then
          z.n, z.sd, z.sx, z.sy = z.n + 1, z.sd + m.d, z.sx + m.dx, z.sy + m.dy
        end
        table.insert(z.list, m)
      end
    end
    if table.getn(order) == 0 then
      Print("nessuna misura in questa zona (/gf misure tutte per le altre).")
      return
    end
    table.sort(order)
    for _, zn in ipairs(order) do
      local z = zones[zn]
      local nn = math.max(z.n, 1)
      local mx, my = z.sx / nn, z.sy / nn
      local comune = math.sqrt(mx * mx + my * my)
      Print(string.format("%s: %d PNG, scarto medio %d iarde, spostamento comune %d iarde %s",
        zn, z.n, Round(z.sd / nn), Round(comune), Compass(mx, my)))
      local f = G.MapFix(zn)
      if f then
        local imparata = type(db.mapfix) == "table" and db.mapfix[zn]
        Print(string.format("  correzione %s: la mappa di Keldurn qui e' %d x %d iarde",
          imparata and "imparata dalle tue misure" or "di Grafite", Round(f[1]), Round(f[2])))
      end
      table.sort(z.list, function(a, b) return a.d > b.d end)
      for i, m in ipairs(z.list) do
        if i > 8 then Print("  ...") break end
        Print(string.format("  %s: %d iarde %s (database %.1f, %.1f; misurato %.1f, %.1f)%s",
          m.name, Round(m.d), Compass(m.dx, m.dy), m.dbx, m.dby, m.x, m.y, m.cammina and " (si sposta)" or ""))
      end
    end
  end
end

---------------------------------------------------------------------------
-- Imparare le quest che il database non ha (Fase 4, 0.9.17)
--
-- Keldurn aggiunge quest sue (Trader's Misfortune, A Profitable Acquisition,
-- Pest Control...): non sono in nessun database del 1.12, e la freccia non
-- sapeva dove mandarti. Grafite le impara mentre le fai:
--   - chi te la da': al dialogo della quest (QUEST_DETAIL) si tiene da
--     parte PNG e posizione; quando la quest entra nel registro e' lui;
--   - chi la chiude: al dialogo di consegna (QUEST_PROGRESS, QUEST_COMPLETE);
--   - gli obiettivi: ogni volta che un contatore sale ("1/3" -> "2/3") sei
--     nel posto giusto, e la tua posizione diventa un punto dell'obiettivo
--     (al massimo MAXPUNTI per obiettivo, i piu' vecchi escono).
-- Tutto in GrafiteDB.learned.quests[titolo]; database.lua ne fa i punti.
-- Solo per le quest che il database non conosce.
---------------------------------------------------------------------------
do
  local MAXPUNTI = 30
  local Print = G.Print
  local pendente = nil   -- dialogo di una quest non ancora accettata
  local prima = nil      -- contatori all'ultima lettura: [titolo][obiettivo] = n

  local function Imparate()
    local db = DB()
    if type(db.learned) ~= "table" then db.learned = {} end
    if type(db.learned.quests) ~= "table" then db.learned.quests = {} end
    return db.learned.quests
  end

  local function Voce(title)
    local all = Imparate()
    if type(all[title]) ~= "table" then all[title] = {} end
    return all[title]
  end

  -- dove sei adesso, col nome di chi o di cosa
  local function Qui(name)
    local zone, x, y = Here()
    if not zone then return nil end
    return { zone = zone, x = x, y = y, name = name, t = time and time() or 0 }
  end

  -- il database la conosce? (allora non serve impararla)
  local function Nota(title)
    return title ~= nil and G.QuestID ~= nil and G.QuestID(title, 0, {}) ~= nil
  end

  -- imparato qualcosa: punti da rifare subito (nodi, punti della zona, tabellone)
  local function Rifai()
    if G.InvalidateDB then G.InvalidateDB() end
    if G.InvalidatePoints then G.InvalidatePoints() end
    G.S.boardCache = nil
  end

  local function Titolo()
    local t = GetTitleText and GetTitleText()
    if type(t) == "string" and t ~= "" then return t end
    return nil
  end

  -- QUEST_DETAIL: la quest che ti stanno offrendo
  X.ImparaOfferta = function()
    local title = Titolo()
    if not title or Nota(title) then pendente = nil return end
    local npc = UnitName and UnitName("npc")
    pendente = { title = title, punto = Qui(npc) }
  end

  -- QUEST_PROGRESS, QUEST_COMPLETE: chi la chiude
  X.ImparaConsegna = function()
    local title = Titolo()
    if not title or Nota(title) then return end
    local p = Qui(UnitName and UnitName("npc"))
    if not p or not p.name then return end
    Voce(title).turnin = p
    Rifai()
  end

  -- QUEST_LOG_UPDATE: quest appena accettate e contatori saliti
  X.ImparaRegistro = function()
    if not G.ReadLog then return end
    local log = G.ReadLog()
    local cambiato = false
    local ora = {}
    for _, e in ipairs(log) do
      if not e.qid then
        if pendente and pendente.title == e.title and pendente.punto and pendente.punto.name then
          Voce(e.title).giver = pendente.punto
          pendente = nil
          cambiato = true
        end
        ora[e.title] = {}
        for _, o in ipairs(e.obj) do
          if o.name and o.have then
            local k = Lower(o.name)
            ora[e.title][k] = o.have
            local prec = prima and prima[e.title] and prima[e.title][k]
            if prec and o.have > prec then
              local p = Qui(o.name)
              if p then
                local v = Voce(e.title)
                if type(v.obj) ~= "table" then v.obj = {} end
                if type(v.obj[k]) ~= "table" then v.obj[k] = {} end
                table.insert(v.obj[k], p)
                while table.getn(v.obj[k]) > MAXPUNTI do table.remove(v.obj[k], 1) end
                cambiato = true
              end
            end
          end
        end
      end
    end
    prima = ora
    if cambiato then Rifai() end
    return cambiato
  end

  -- /gf impara [cancella <parte del titolo>]
  X.ImparaComando = function(rest)
    local all = Imparate()
    local _, _, cosa = string.find(rest or "", "^cancella%s+(.+)$")
    if cosa then
      local n = 0
      for title in pairs(all) do
        if string.find(Lower(title), Lower(cosa), 1, true) then all[title] = nil n = n + 1 end
      end
      Rifai()
      Print(n > 0 and ("cancellato quello che sapevo di " .. n .. " quest.") or ("nessuna quest imparata contiene \"" .. cosa .. "\"."))
      return
    end
    local titles = {}
    for title in pairs(all) do table.insert(titles, title) end
    table.sort(titles)
    if table.getn(titles) == 0 then
      Print("nessuna quest imparata: quelle che il database non ha si imparano mentre le fai.")
      return
    end
    Print("quest imparate in gioco (" .. table.getn(titles) .. "):")
    for _, title in ipairs(titles) do
      local v = all[title]
      local np = 0
      for _, pts in pairs(v.obj or {}) do np = np + table.getn(pts) end
      Print(string.format("  %s: da %s, consegna a %s, %d punti degli obiettivi", title,
        v.giver and v.giver.name or "?", v.turnin and v.turnin.name or "?", np))
    end
    Print("/gf impara cancella <titolo> per dimenticarne una.")
  end
end
