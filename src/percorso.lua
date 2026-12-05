
---------------------------------------------------------------------------
-- Punti di una zona: quest, nuove quest, filoni, miniere, servizi, punti personali
---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Ogni file e' un chunk a se': quello che viene da un altro file passa
-- per la tabella Grafite. Vedi CLAUDE.md, "Struttura".
---------------------------------------------------------------------------
local G = Grafite
local S = G.S   -- stato condiviso e mutabile: vedi CLAUDE.md

local Atan2, CONTINENTS, Compass, DB, Dist, DungeonName = G.Atan2, G.CONTINENTS, G.Compass, G.DB, G.Dist, G.DungeonName
local Facing, Here, Img, Mod, Print, QuestLog = G.Facing, G.Here, G.Img, G.Mod, G.Print, G.QuestLog
local Round, SpriteCoords, TWO_PI, TimeText, WORLD, X = G.Round, G.SpriteCoords, G.TWO_PI, G.TimeText, G.WORLD, G.X
local ZoneData, ZoneNameByID, here = G.ZoneData, G.ZoneNameByID, G.here
local DATI = G.DATI   -- il database del mondo: vedi database.lua

local SERVICES = {
  flight       = { label = "Maestro di volo",      short = "F", r = 0.30, g = 0.90, b = 0.30 },
  innkeeper    = { label = "Locandiere",           short = "L", r = 1.00, g = 0.80, b = 0.40 },
  repair       = { label = "Riparazioni",          short = "R", r = 0.80, g = 0.80, b = 0.80 },
  vendor       = { label = "Mercante",             short = "V", r = 0.90, g = 0.90, b = 0.50 },
  mailbox      = { label = "Cassetta postale",     short = "P", r = 0.40, g = 0.70, b = 1.00 },
  auctioneer   = { label = "Casa d'aste",          short = "A", r = 1.00, g = 0.60, b = 0.20 },
  banker       = { label = "Banca",                short = "B", r = 1.00, g = 0.95, b = 0.30 },
  spirithealer = { label = "Guaritore spirituale", short = "S", r = 0.60, g = 0.90, b = 1.00 },
  stablemaster = { label = "Stalliere",            short = "T", r = 0.70, g = 0.50, b = 0.30 },
}

local SERVICE_WORDS = {
  volo = "flight", flight = "flight", grifone = "flight", wyvern = "flight",
  locanda = "innkeeper", inn = "innkeeper", oste = "innkeeper",
  riparazione = "repair", riparazioni = "repair", ripara = "repair", repair = "repair",
  mercante = "vendor", vendor = "vendor", vendi = "vendor",
  posta = "mailbox", mail = "mailbox", cassetta = "mailbox",
  asta = "auctioneer", aste = "auctioneer", ah = "auctioneer",
  banca = "banker", bank = "banker",
  spirito = "spirithealer", guaritore = "spirithealer",
  stalla = "stablemaster", stalliere = "stablemaster",
}

local VEINS = {
  ["Copper Vein"]               = { req = 1,   r = 0.95, g = 0.55, b = 0.20 },
  ["Tin Vein"]                  = { req = 65,  r = 0.70, g = 0.80, b = 0.80 },
  ["Incendicite Mineral Vein"]  = { req = 65,  r = 1.00, g = 0.30, b = 0.10 },
  ["Silver Vein"]               = { req = 75,  r = 0.85, g = 0.85, b = 1.00 },
  ["Lesser Bloodstone Deposit"] = { req = 75,  r = 0.80, g = 0.10, b = 0.10 },
  ["Iron Deposit"]              = { req = 125, r = 0.60, g = 0.60, b = 0.60 },
  ["Indurium Mineral Vein"]     = { req = 150, r = 0.50, g = 0.60, b = 0.90 },
  ["Gold Vein"]                 = { req = 155, r = 1.00, g = 0.85, b = 0.10 },
  ["Mithril Deposit"]           = { req = 175, r = 0.30, g = 0.80, b = 0.90 },
  ["Truesilver Deposit"]        = { req = 230, r = 0.95, g = 0.95, b = 1.00 },
  ["Dark Iron Deposit"]         = { req = 230, r = 0.50, g = 0.20, b = 0.20 },
  ["Small Thorium Vein"]        = { req = 245, r = 0.30, g = 0.90, b = 0.40 },
  ["Rich Thorium Vein"]         = { req = 275, r = 0.10, g = 1.00, b = 0.50 },
}

local function VeinInfo(name)
  if name and VEINS[name] then return VEINS[name] end
  if name then
    for base, info in pairs(VEINS) do
      if string.find(name, base, 1, true) then return info end
    end
  end
  return { req = 0, r = 1, g = 1, b = 1 }
end

local skillCache, skillT = nil, -100
local function MiningSkill()
  if GetTime() - skillT < 10 then return skillCache end
  skillT = GetTime()
  skillCache = nil
  if not GetNumSkillLines then return nil end
  for i = 1, GetNumSkillLines() do
    local name, _, _, rank = GetSkillLineInfo(i)
    if name == "Mining" or name == "Estrazione" then skillCache = rank end
  end
  return skillCache
end

local function MyFaction()
  local f = UnitFactionGroup and UnitFactionGroup("player")
  if f == "Horde" then return "H" elseif f == "Alliance" then return "A" end
  return nil
end

local function NodeKind(node)
  local q = node.QTYPE
  if q == "NPC_START" or q == "OBJECT_START" then return "giver" end
  if q == "NPC_END" or q == "OBJECT_END" then return "turnin" end
  return "objective"
end

local ZonePoints, InvalidatePoints
do
-- PNG se l'id e' positivo, oggetto del mondo se negativo: come nel database.
-- Le due funzioni stanno in database.lua, che carica prima di questo file.
local DBName, DBCoords = G.EntryName, G.EntryCoords

local staticCache = {}

-- servizi e filoni del database, sulla mappa del client (vedi FromDB in core.lua)
local function StaticXY(zoneId, x, y)
  local zn = G.DBZoneName and G.DBZoneName(zoneId)
  if zn and G.FromDB then return G.FromDB(zn, x, y) end
  return x, y
end

local function StaticPoints(zoneId)
  local meta = DATI and DATI.meta
  if not zoneId or not meta then return { services = {}, mines = {} } end
  local s = staticCache[zoneId]
  if s then return s end
  s = { services = {}, mines = {} }
  local fac = MyFaction()
  for kind in pairs(SERVICES) do
    local list = meta[kind]
    if list then
      for entry, side in pairs(list) do
        if not fac or type(side) ~= "string" or string.find(side, fac, 1, true) then
          local coords = DBCoords(entry)
          if coords then
            for _, c in pairs(coords) do
              if c[3] == zoneId and c[1] and c[2] then
                local sx, sy = StaticXY(zoneId, c[1], c[2])
                table.insert(s.services, { x = sx, y = sy, kind = kind, name = DBName(entry) or SERVICES[kind].label })
              end
            end
          end
        end
      end
    end
  end
  local mines = meta["mines"]
  if mines then
    for entry, req in pairs(mines) do
      local coords = DBCoords(entry)
      if coords then
        local name = DBName(entry) or "Filone"
        for _, c in pairs(coords) do
          if c[3] == zoneId and c[1] and c[2] then
            local mx, my = StaticXY(zoneId, c[1], c[2])
            table.insert(s.mines, { x = mx, y = my, name = name, req = tonumber(req) or 0 })
          end
        end
      end
    end
  end
  staticCache[zoneId] = s
  return s
end

-- La riga del tooltip di un segnalino. pfQuest la scriveva in inglese in
-- BuildQuestDescription; qui e' in italiano come il resto di Grafite.
-- Si chiama quando il tooltip compare, non per ogni nodo a ogni giro.
local function NodeDesc0(n)
  local who = n.spawn or "?"
  -- punti imparati in gioco, per le quest che il database non ha
  if n.learned and n.kind == "turnin" then
    if n.guess then return "Consegna probabilmente a |cff33ffcc" .. who .. "|r |cffaaaaaa(te l'ha data lui)|r" end
    return "Consegna a |cff33ffcc" .. who .. "|r |cffaaaaaa(imparato)|r"
  end
  if n.learned then return "|cffffcc00" .. who .. "|r |cffaaaaaa(qui sei andato avanti)|r" end
  if n.kind == "turnin" then return "Consegna a |cff33ffcc" .. who .. "|r" end
  if n.kind == "giver" then return "Prendi da |cff33ffcc" .. who .. "|r" end
  if n.item then
    local d = ""
    if n.droprate and n.droprate > 0 then d = " |cffaaaaaa(" .. n.droprate .. "%)|r" end
    if n.vendor then return "Compra |cffffcc00[" .. n.item .. "]|r da |cff33ffcc" .. who .. "|r" end
    return "|cffffcc00[" .. n.item .. "]|r da |cff33ffcc" .. who .. "|r" .. d
  end
  if n.itemreq then return "Usa |cffffcc00" .. n.itemreq .. "|r su |cff33ffcc" .. who .. "|r" end
  local lvl = ""
  if n.level then lvl = " |cffaaaaaa(" .. n.level .. ")|r" end
  if n.talk then return "Parla con |cff33ffcc" .. who .. "|r" end
  return "Uccidi |cff33ffcc" .. who .. "|r" .. lvl
end

-- "(si sposta)": il PNG cammina (data/db_cammina.lua), il punto del database
-- e' solo uno dei posti dove puo' trovarsi
local function NodeDesc(n)
  local s = NodeDesc0(n)
  if n.cammina then s = s .. " |cffaaaaaa(si sposta)|r" end
  return s
end

-- I punti delle quest: dalla Fase 3 li calcola database.lua partendo dal
-- registro. Prima venivano da pfMap.nodes["PFQUEST"], cioe' da pfQuest.
-- I nodi si usano come sono: hanno gia' i campi che servono (x, y, title,
-- kind, qlogid, spawn, qlvl, qmin) e ricopiarne mille a ogni giro non ha
-- senso. Li costruisce database.lua solo quando il registro cambia.
local function QuestPoints(zoneId)
  return (G.QuestNodes and G.QuestNodes(zoneId)) or {}
end

local function FiloniPoints(zone)
  local out = {}
  local list = FiloniDB and FiloniDB.nodes and FiloniDB.nodes[zone]
  if type(list) ~= "table" then return out end
  for _, n in ipairs(list) do
    if n.x and n.y then
      table.insert(out, { x = n.x * 100, y = n.y * 100, name = n.t or "Filone", count = n.c })
    end
  end
  return out
end

local zonePointCache = {}

ZonePoints = function(zone)
  local c = zonePointCache[zone]
  local now = GetTime()
  if c and now - c.t < 1.5 then return c end
  local zd = ZoneData(zone)
  local st = StaticPoints(zd.id)
  c = {
    t = now, zone = zone,
    quests = QuestPoints(zd.id),
    filoni = FiloniPoints(zone),
    mines = st.mines,
    services = st.services,
  }
  zonePointCache[zone] = c
  return c
end

InvalidatePoints = function(all)
  zonePointCache = {}
  if all then staticCache = {} end   -- anche servizi e filoni: e' cambiata una mappa
end

-- NodeDesc nasce dentro questo do ... end: si esporta qui, non a fine file,
-- dove non si vedrebbe piu' (vedi CLAUDE.md, "Nomi condivisi").
G.NodeDesc = NodeDesc

end

-- in quali zone una quest ha punti: [titolo] = { [zoneId] = { objective = true, turnin = true } }
local questZones, questZonesT = {}, -100
local function QuestZones()
  local now = GetTime()
  if now - questZonesT < 5 then return questZones end
  questZonesT = now
  questZones = {}
  local all = G.AllNodes and G.AllNodes()
  if not all then return questZones end
  for zoneId, list in pairs(all) do
    for _, node in ipairs(list) do
      local kind = node.kind or "objective"
      local title = node.title
      if title and kind ~= "giver" then
        if not questZones[title] then questZones[title] = {} end
        if not questZones[title][zoneId] then questZones[title][zoneId] = {} end
        questZones[title][zoneId][kind] = true
      end
    end
  end
  return questZones
end

---------------------------------------------------------------------------
-- Percorso: per ogni quest il punto utile piu' vicino (anche in altre zone)
---------------------------------------------------------------------------
local boardT = -100    -- S.boardCache: condiviso, parte da nil

-- Punti gia' visti (0.9.16). L'API della 1.12 non dice dove stanno i
-- mostri: la freccia puntava al punto di comparsa piu' vicino anche dopo
-- che il mostro era stato ucciso, finche' non ricompariva. Grafite allora si
-- ricorda dove sei gia' stato: un punto di un mostro da uccidere o di un
-- oggetto da raccogliere diventa "visto" quando ci arrivi (ARRIVO iarde: il
-- mostro c'era e l'hai combattuto, o non c'era) o quando uccidi quel mostro
-- li' vicino (UCCISO iarde). Per RINASCE secondi, il tempo tipico di
-- ricomparsa, la freccia lo salta e punta al piu' vicino fra quelli non
-- visti; se li hai visti tutti, torna al piu' vicino. Chi da' o chiude le
-- quest e i PNG con cui parlare non si saltano mai.
local ARRIVO, UCCISO, RINASCE = 20, 40, 300
S.visti = {}

local function VistoKey(zone, p) return zone .. ":" .. p.x .. ":" .. p.y end

local function Saltabile(p)
  return p.kind == "objective" and p.spawn ~= nil and not p.talk
end

local function Visto(zone, p, now)
  local t = S.visti[VistoKey(zone, p)]
  return t ~= nil and (now or GetTime()) - t < RINASCE
end

local function SegnaVisto(zone, p, now)
  now = now or GetTime()
  for k, t in pairs(S.visti) do
    if now - t >= RINASCE then S.visti[k] = nil end
  end
  S.visti[VistoKey(zone, p)] = now
end

-- il secondo valore restituito (Lua 5.0 non ha select)
local function select2(a, b) return b end

local function QuestBoard(force)
  local now = GetTime()
  if S.boardCache and not force and now - boardT < 0.5 then return S.boardCache end
  boardT = now
  local zone, px, py = Here()
  local log, byIdx, byTitle = QuestLog()
  local db = DB()
  local qz = QuestZones()

  local scan = {}
  if zone then scan[zone] = true end
  for _, q in ipairs(log) do
    q.tracked = not db.untracked[q.title]
    local zs = qz[q.title]
    if zs then
      for id in pairs(zs) do
        local name = ZoneNameByID(id)
        if name then scan[name] = true end
      end
    end
  end

  for zname in pairs(scan) do
    for _, p in ipairs(ZonePoints(zname).quests) do
      if p.kind ~= "giver" then
        local q = byTitle[p.title] or (p.qlogid and byIdx[p.qlogid])
        if q then
          local want = (q.complete and p.kind == "turnin") or (not q.complete and p.kind == "objective")
          if want then
            local d, dx, dy
            if zone then d, dx, dy = Dist(zone, px, py, zname, p.x, p.y) end
            if d then
              -- un punto gia' visto vale solo se non resta altro
              local sc = d
              if Saltabile(p) and Visto(zname, p, now) then sc = d + 1000000 end
              if not q.score or sc < q.score then
                q.score, q.dist, q.dx, q.dy, q.point, q.pzone = sc, d, dx, dy, p, zname
              end
            elseif zname ~= zone and not q.elsewhere then
              q.elsewhere = zname
            end
          end
        end
      end
    end
  end

  -- quest che il database non ha e di cui non si e' ancora imparato niente
  -- qui: il pannello e la freccia lo dicono invece di restare vuoti
  local known = G.QuestIDs and select2(G.QuestIDs())
  for _, q in ipairs(log) do
    q.ignota = known and not known[q.title] or nil
  end

  -- arrivato al punto indicato: visto. Al prossimo giro la freccia passa al
  -- piu' vicino fra quelli che restano.
  for _, q in ipairs(log) do
    if q.point and q.pzone == zone and q.dist and q.dist <= ARRIVO and Saltabile(q.point)
       and not Visto(zone, q.point, now) then
      SegnaVisto(zone, q.point, now)
    end
  end

  table.sort(log, function(a, b)
    if a.tracked ~= b.tracked then return a.tracked end
    if a.dist and b.dist then return a.dist < b.dist end
    if a.dist then return true end
    if b.dist then return false end
    return a.idx < b.idx
  end)
  S.boardCache = { list = log, zone = zone, x = px, y = py, byTitle = byTitle }
  return S.boardCache
end

-- Hai ucciso un mostro: i suoi punti di comparsa entro UCCISO iarde da te
-- diventano visti (anche se l'hai colpito da lontano), e la freccia passa
-- al prossimo. Chiamata dal gestore di CHAT_MSG_COMBAT_HOSTILE_DEATH.
X.SegnaUcciso = function(name)
  local zone, px, py = Here()
  if not zone or not name then return 0 end
  local n, now = 0, GetTime()
  for _, p in ipairs(ZonePoints(zone).quests) do
    if p.spawn == name and Saltabile(p) then
      local d = Dist(zone, px, py, zone, p.x, p.y)
      if d and d <= UCCISO then
        SegnaVisto(zone, p, now)
        n = n + 1
      end
    end
  end
  if n > 0 then S.boardCache = nil end
  return n
end
X.Visto = function(zone, p) return Visto(zone, p) end

---------------------------------------------------------------------------
-- Bersaglio della freccia
---------------------------------------------------------------------------
-- target = { mode = "auto" | "quest" | "point" | "none", title, zone, x, y, label }
S.target = { mode = "auto" }
-- S.resolved = { zone, x, y, label, sub, quest, corpse }, condiviso

local function SetTargetPoint(zone, x, y, label)
  S.target = { mode = "point", zone = zone, x = x, y = y, label = label or "Punto" }
  S.resolved = nil
  DB().arrow = true
end

local function FollowQuest(title)
  S.target = { mode = "quest", title = title }
  S.resolved = nil
  DB().arrow = true
  DB().arrowSource = "quest"
end

local function SetAuto()
  S.target = { mode = "auto" }
  S.resolved = nil
end

local function ClearTarget()
  S.target = { mode = "none" }
  S.resolved = nil
end

local function ObjectiveLine(q)
  if q.complete then return "|cff55ff55completata|r" end
  for _, o in ipairs(q.objectives) do
    if not o.done then return o.text end
  end
  return ""
end

local function PointSub(q)
  local p = q.point
  if not p then return "" end
  local s
  if p.kind == "turnin" then s = "consegna" .. (p.spawn and (": " .. p.spawn) or "")
  else s = p.spawn or ObjectiveLine(q) end
  if p.cammina then s = s .. " (si sposta)" end
  if q.pzone and q.pzone ~= here.zone then s = s .. " (" .. q.pzone .. ")" end
  return s
end

local function IsDead()
  return UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")
end

local function ResolveTarget()
  local db = DB()
  -- da morto: freccia sul cadavere
  if IsDead() and db.corpse and db.corpse.zone then
    S.resolved = { zone = db.corpse.zone, x = db.corpse.x, y = db.corpse.y, label = "Il tuo cadavere", sub = "", corpse = true }
    return
  end
  if S.target.mode == "none" then S.resolved = nil return end
  if S.target.mode == "point" then
    S.resolved = { zone = S.target.zone, x = S.target.x, y = S.target.y, label = S.target.label, sub = S.target.sub or "" }
    return
  end
  -- sorgente della freccia: quest (percorso) o guida di livellamento
  if db.arrowSource == "off" then S.resolved = nil return end
  if db.arrowSource == "guida" and X.GuideTarget then S.resolved = X.GuideTarget() return end
  local board = QuestBoard().list
  local pick
  if S.target.mode == "quest" then
    for _, q in ipairs(board) do
      if q.title == S.target.title then pick = q break end
    end
    if not pick then S.target = { mode = "auto" } end
  end
  if S.target.mode == "auto" then
    if not db.auto then S.resolved = nil return end
    -- priorita': zona scelta col clic destro sul gruppo, poi la zona in cui sei, poi il resto
    local cur = here.zone
    for _, q in ipairs(board) do
      if q.tracked and q.point and db.focusZone and q.header == db.focusZone then pick = q break end
    end
    if not pick and not db.focusZone then
      for _, q in ipairs(board) do
        if q.tracked and q.point and cur and (q.header == cur or q.pzone == cur) then pick = q break end
      end
    end
    if not pick then
      for _, q in ipairs(board) do
        if q.tracked and q.point then pick = q break end
      end
    end
    if not pick then
      for _, q in ipairs(board) do
        if q.tracked and q.elsewhere then pick = q break end
      end
    end
  end
  if pick and pick.point then
    S.resolved = { zone = pick.pzone, x = pick.point.x, y = pick.point.y, label = pick.title, sub = PointSub(pick), quest = pick.title }
  elseif pick and pick.elsewhere then
    S.resolved = { zone = pick.elsewhere, label = pick.title, sub = "in " .. pick.elsewhere, quest = pick.title }
  elseif pick and pick.ignota then
    S.resolved = { label = pick.title, sub = "quest di Keldurn", quest = pick.title,
                   nota = "non e' nel database: Grafite la impara mentre la fai" }
  else
    S.resolved = nil
  end
end

---------------------------------------------------------------------------
-- Freccia a schermo
---------------------------------------------------------------------------
local arrow = CreateFrame("Button", nil, UIParent)
arrow:SetWidth(56)
arrow:SetHeight(42)
arrow:SetMovable(true)
arrow:EnableMouse(true)
arrow:RegisterForDrag("LeftButton")
if arrow.RegisterForClicks then arrow:RegisterForClicks("RightButtonUp") end
arrow:SetFrameStrata("MEDIUM")
arrow:Hide()

local A = {}
A.tex = arrow:CreateTexture(nil, "ARTWORK")
A.tex:SetAllPoints(arrow)

A.title = arrow:CreateFontString(nil, "OVERLAY", "GameFontNormal")
A.title:SetPoint("TOP", arrow, "BOTTOM", 0, -2)
A.title:SetWidth(280)

A.sub = arrow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
A.sub:SetPoint("TOP", A.title, "BOTTOM", 0, -1)
A.sub:SetWidth(280)

A.dist = arrow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
A.dist:SetPoint("TOP", A.sub, "BOTTOM", 0, -1)

A.hint = arrow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
A.hint:SetPoint("TOP", A.dist, "BOTTOM", 0, -1)
A.hint:SetTextColor(0.6, 0.85, 1)
A.hintT = 0

arrow:SetScript("OnDragStart", function() arrow:StartMoving() end)
arrow:SetScript("OnDragStop", function()
  arrow:StopMovingOrSizing()
  DB().arrowPos = { x = arrow:GetLeft() + arrow:GetWidth() / 2, y = arrow:GetTop() }
end)
arrow:SetScript("OnEnter", function()
  GameTooltip:SetOwner(arrow, "ANCHOR_BOTTOM")
  GameTooltip:AddLine("Freccia Grafite", 1, 0.82, 0)
  GameTooltip:AddLine("Trascina: sposta", 1, 1, 1)
  GameTooltip:AddLine("Clic destro: pausa / percorso automatico", 1, 1, 1)
  GameTooltip:Show()
end)
arrow:SetScript("OnLeave", function() GameTooltip:Hide() end)
arrow:SetScript("OnClick", function()
  if S.target.mode == "auto" then
    ClearTarget()
    Print("freccia in pausa (/gf auto per riprendere).")
  else
    SetAuto()
    Print("freccia: percorso automatico.")
  end
  ResolveTarget()
end)

local function PlaceArrow()
  arrow:ClearAllPoints()
  local p = DB().arrowPos
  if p and p.x and p.y then
    arrow:SetPoint("TOP", UIParent, "BOTTOMLEFT", p.x, p.y)
  else
    arrow:SetPoint("TOP", UIParent, "TOP", 0, -120)
  end
end

local sampleT = 0
S.samples = {}         -- condiviso con eventi.lua

-- Oltre questa velocita' non ci si muove: un salto (pietra del focolare,
-- atterraggio, risurrezione dal guaritore) non e' una velocita'. Senza questo
-- limite, dopo un salto nella stessa zona Speed() dava centinaia di iarde al
-- secondo per qualche secondo: stima d'arrivo assurda e consiglio di volo
-- sparito (trovato sistemando le prove, 0.9.10). I voli vanno a ~30 iarde al
-- secondo e la cavalcatura piu' veloce a ~14.
local MAX_SPEED = 50

local function TrackSpeed(zone, x, y)
  local now = GetTime()
  if now - sampleT < 0.5 then return end
  sampleT = now
  local last = S.samples[table.getn(S.samples)]
  if last and last.zone ~= zone then S.samples = {} end
  if last and last.zone == zone and now > last.t then
    local d = Dist(zone, last.x, last.y, zone, x, y)
    if d and d / (now - last.t) > MAX_SPEED then S.samples = {} end
  end
  table.insert(S.samples, { t = now, zone = zone, x = x, y = y })
  while table.getn(S.samples) > 6 do table.remove(S.samples, 1) end
end

local function Speed()
  local n = table.getn(S.samples)
  if n < 2 then return nil end
  local a, b = S.samples[1], S.samples[n]
  if b.t - a.t < 0.9 then return nil end
  local d = Dist(b.zone, a.x, a.y, b.zone, b.x, b.y)
  return d and d / (b.t - a.t)
end

local function UpdateArrow()
  local db = DB()
  if not db.arrow or not S.resolved then arrow:Hide() return end
  local zone, px, py = Here()
  if not zone and DungeonName(GetRealZoneText and GetRealZoneText()) and not S.resolved.corpse then
    arrow:Hide()
    return
  end
  arrow:Show()
  A.title:SetText(S.resolved.label or "")
  A.sub:SetText(S.resolved.sub or "")
  if not zone then
    A.tex:Hide()
    A.dist:SetText("|cffaaaaaaposizione non disponibile|r")
    return
  end
  A.hint:SetText(A.hintText or "")
  if S.resolved.nota then
    A.tex:Hide()
    A.dist:SetText("|cffaaaaaa" .. S.resolved.nota .. "|r")
    return
  end
  if S.resolved.guideText then
    A.tex:Hide()
    A.dist:SetText("|cffaaaaaanessuna coordinata: segui il testo, poi Avanti|r")
    return
  end
  if not S.resolved.x then
    A.tex:Hide()
    A.dist:SetText("|cffffcc00in " .. (S.resolved.zone or "un'altra zona") .. "|r")
    return
  end
  local d, dx, dy = Dist(zone, px, py, S.resolved.zone, S.resolved.x, S.resolved.y)
  if not d then
    A.tex:Hide()
    local e = WORLD[S.resolved.zone]
    local where = S.resolved.zone or "?"
    if e and CONTINENTS[e[1]] then where = where .. ", " .. CONTINENTS[e[1]] end
    A.dist:SetText("|cffffcc00in " .. where .. "|r")
    return
  end
  TrackSpeed(zone, px, py)
  -- consiglio di volo (ricalcolato ogni 2 secondi)
  if GetTime() - A.hintT > 2 then
    A.hintT = GetTime()
    A.hintText = X.FlightHint and X.FlightHint(zone, px, py, S.resolved.zone, S.resolved.x, S.resolved.y, d) or nil
  end
  if d < 8 then
    A.tex:Hide()
    A.dist:SetText(S.resolved.guide and "|cff55ff55sei arrivato: Avanti per il passo successivo|r" or "|cff55ff55sei arrivato|r")
    return
  end
  local approx = (S.resolved.zone == zone and ZoneData(zone).approx) and "~" or ""
  local text = approx .. Round(d) .. " yd " .. Compass(dx, dy)
  local v = Speed()
  if v and v > 2 then
    local eta = TimeText(d / v)
    if eta then text = text .. "  -  " .. eta end
  end
  A.dist:SetText(text)
  local facing = Facing()
  if facing then
    local dir = Mod(-Atan2(dx, -dy), TWO_PI)
    local rel = Mod(dir - facing, TWO_PI)
    local l, r, t, b = SpriteCoords(rel)
    if not A.texSet then A.tex:SetTexture(Img("arrow")) A.texSet = true end
    A.tex:SetTexCoord(l, r, t, b)
    local off = rel > math.pi and (TWO_PI - rel) or rel
    local perc = 1 - off / math.pi
    if S.resolved.corpse then
      A.tex:SetVertexColor(0.7, 0.8, 1)
    else
      A.tex:SetVertexColor(math.min(1, 2 * (1 - perc)), math.min(1, 2 * perc), 0.1)
    end
    A.tex:Show()
  else
    A.tex:Hide()
  end
end

---------------------------------------------------------------------------
-- Esportati per i file successivi
---------------------------------------------------------------------------
G.A = A G.ClearTarget = ClearTarget G.FollowQuest = FollowQuest G.IsDead = IsDead
G.MiningSkill = MiningSkill G.PlaceArrow = PlaceArrow G.QuestBoard = QuestBoard G.ResolveTarget = ResolveTarget
G.SERVICES = SERVICES G.SERVICE_WORDS = SERVICE_WORDS G.SetAuto = SetAuto G.SetTargetPoint = SetTargetPoint
G.Speed = Speed G.UpdateArrow = UpdateArrow G.VeinInfo = VeinInfo G.ZonePoints = ZonePoints
G.InvalidatePoints = InvalidatePoints
G.arrow = arrow
