-- Grafite - mappa in stile Carbonite per WoW 1.12 (Keldurn)
-- Minimappa integrata, mappa grande, percorso quest con freccia (anche tra zone),
-- pannello quest espandibile, pannello dungeon, filoni, punti personali, cadavere.
--
-- Copyright (C) 2026 Tancredi Zini
-- Questo programma e' software libero: puoi ridistribuirlo e modificarlo
-- secondo i termini della GNU General Public License pubblicata dalla Free
-- Software Foundation, versione 2 o, a tua scelta, una successiva.
-- Distribuito senza alcuna garanzia. Testo completo in COPYING.
--
-- Il database del mondo sta dentro Grafite: i dati in data/db_*.lua (database
-- di pfQuest, di Shagu, MIT), il motore in database.lua. Legge anche i filoni
-- registrati da Filoni e i prezzi di Keldurn Sell Price, se ci sono.
-- Posizione delle zone sul continente: dati di Astrolabe (James Carrothers,
-- LGPL 2.1, vedi lgpl.txt), riportati nella tabella WORLD.
-- Nomi globali: solo GrafiteDB (dati salvati) e i comandi /grafite e /gf.
-- Codice compatibile con Lua 5.0 e 5.1: niente #, %, select, gmatch.


---------------------------------------------------------------------------
-- Ogni file e' un chunk a se': quello che viene da un altro file passa
-- per la tabella Grafite. Vedi CLAUDE.md, "Struttura".
---------------------------------------------------------------------------
local G = Grafite
local S = G.S   -- stato condiviso e mutabile: vedi CLAUDE.md

local DUNGEONS, WORLD = G.DUNGEONS, G.WORLD

local VERSION = "0.9.15"

local function Print(msg)
  DEFAULT_CHAT_FRAME:AddMessage("|cff9fb7c9Grafite|r: " .. msg)
end

-- funzioni dei moduli aggiunti (guida, voli, bottino...), raccolte in una tabella
local X = {}

---------------------------------------------------------------------------
-- Utilita'
---------------------------------------------------------------------------
local TWO_PI = 2 * math.pi
local WHITE = "Interface\\Buttons\\WHITE8X8"

local function Mod(a, b) return a - math.floor(a / b) * b end

local function Clamp(v, lo, hi)
  if v < lo then return lo elseif v > hi then return hi end
  return v
end

local function Atan2(y, x)
  if math.atan2 then return math.atan2(y, x) end
  return math.atan(y, x)
end

local function Round(v) return math.floor(v + 0.5) end
local function Lower(s) return s and string.lower(s) or "" end

local function Trim(s)
  s = string.gsub(s or "", "^%s+", "")
  s = string.gsub(s, "%s+$", "")
  return s
end

-- cella dello sprite della freccia (9 x 12 = 108 pose).
-- angle: radianti in senso antiorario, 0 = avanti / nord.
local function SpriteCoords(angle)
  local cell = Mod(math.floor(Mod(angle, TWO_PI) / TWO_PI * 108 + 0.5), 108)
  local col = Mod(cell, 9)
  local row = math.floor(cell / 9)
  return col * 56 / 512, (col + 1) * 56 / 512, row * 42 / 512, (row + 1) * 42 / 512
end

-- Le immagini (freccia, segnalini, icone dei servizi e dei filoni) sono di
-- pfQuest, MIT: dalla Fase 3 stanno dentro Grafite, in Images/pf.
local function Img(name)
  return "Interface\\AddOns\\Grafite\\Images\\pf\\" .. name
end

-- Dove guardo. Sul client 1.12 GetPlayerFacing puo' non esserci: il ripiego
-- e' la freccia della minimappa, che il motore gira da se'.
--
-- pfQuest qui chiedeva la CVar "rotateMinimap" per sapere se la minimappa
-- gira. Su Keldurn quella CVar non esiste e GetCVar da' errore a schermo
-- anche da dentro un pcall (vedi CLAUDE.md): si guarda invece se l'anello
-- della bussola si vede, perche' il gioco lo mostra solo quando la
-- minimappa gira. In quel caso la freccia sta ferma e gira l'anello.
--
-- La freccia del giocatore non e' un riquadro con un nome: e' un Model senza
-- nome fra i figli di Minimap, e si riconosce dal file del modello. pfQuest
-- la cercava cosi' (compat/client.lua) e se la teneva in una variabile
-- locale sua, "minimaparrow". La 0.9.1 leggeva quel nome come se fosse un
-- globale: senza pfQuest valeva nil, Facing() tornava nil e la freccia
-- spariva (0.9.2).
-- Si cerca quando serve, non al caricamento, perche' Grafite si riaggancia
-- Minimap dentro di se'; finche' non si trova si riprova ogni due secondi.
local mmArrow, mmArrowT, mmFirst, mmOk
local function MinimapArrow()
  if mmArrow then return mmArrow end
  local now = GetTime and GetTime() or 0
  if mmArrowT and now - mmArrowT < 2 then return nil end
  mmArrowT = now
  if not Minimap or not Minimap.GetChildren then return nil end
  local kids = { Minimap:GetChildren() }
  local i = 1
  while kids[i] do
    local v = kids[i]
    if v.GetModel and v.GetFacing and v.IsObjectType and v:IsObjectType("Model")
       and not (v.GetName and v:GetName()) then
      local m = v:GetModel()
      -- il percorso intero, come pfQuest: fra i figli di Minimap ci sono
      -- anche otto "Rotating-MinimapArrow" (le frecce dei compagni), e
      -- cercando solo "minimaparrow" la 0.9.2-0.9.5 prendeva la prima di
      -- quelle, ferma a 0. Su Keldurn la freccia giusta e' la nona.
      if type(m) == "string" and string.find(string.lower(m), "interface\\minimap\\minimaparrow", 1, true) then
        mmArrow = v
        return v
      end
    end
    i = i + 1
  end
  -- ripiego di pfQuest: il nono figlio di Minimap, se e' un Model
  local v = kids[9]
  if v and v.GetFacing and v.IsObjectType and v:IsObjectType("Model") then
    mmArrow = v
    return v
  end
  return nil
end

local function Facing()
  if GetPlayerFacing then
    local f = GetPlayerFacing()
    if type(f) == "number" then return f end
  end
  local ring = MiniMapCompassRing
  if ring and ring.GetFacing and ring.IsShown and ring:IsShown() then
    local ok, f = pcall(function() return ring:GetFacing() * -1 end)
    if ok and type(f) == "number" then return f end
  end
  -- Della freccia della minimappa ci si fida solo dopo averla vista cambiare
  -- valore almeno una volta: una fonte che da' sempre lo stesso numero non
  -- vale niente. Nella 0.9.3-0.9.5 sembrava che su Keldurn stesse sempre a 0,
  -- ma era la freccia sbagliata (una delle otto Rotating-MinimapArrow, vedi
  -- MinimapArrow): quella giusta gira (verificato in gioco con la 0.9.7).
  -- Finche' non l'ha vista girare, vale la direzione del movimento.
  local mf
  local arrow = MinimapArrow()
  if arrow then
    local ok, f = pcall(function() return arrow:GetFacing() end)
    if ok and type(f) == "number" then
      if mmOk then return f end
      if mmFirst == nil then
        mmFirst = f
      elseif f ~= mmFirst then
        mmOk = true
        return f
      end
      mf = f
    end
  end
  -- da che parte ti stai muovendo (vedi TrackFacing). Fermo, vale l'ultima
  -- direzione presa, che e' ancora quella in cui guardi.
  if type(S.moveFacing) == "number" then return S.moveFacing end
  return mf
end

-- /gf freccia prova: vera se la freccia della minimappa si e' dimostrata buona
local function FacingLive() return mmOk and true or false end

local DIRS = { "N", "NO", "O", "SO", "S", "SE", "E", "NE" }

-- direzione cardinale da uno spostamento in iarde (y verso sud)
local function Compass(dx, dy)
  local a = Mod(-Atan2(dx, -dy), TWO_PI)
  local idx = Mod(math.floor(a / (TWO_PI / 8) + 0.5), 8)
  return DIRS[idx + 1]
end

local function TimeText(s)
  if not s or s > 359999 then return nil end
  s = math.floor(s)
  if s >= 3600 then
    return string.format("%d:%02d:%02d", math.floor(s / 3600), Mod(math.floor(s / 60), 60), Mod(s, 60))
  end
  return string.format("%d:%02d", math.floor(s / 60), Mod(s, 60))
end

local function Solid(tex, r, g, b, a)
  tex:SetTexture(WHITE)
  tex:SetVertexColor(r, g, b)
  tex:SetAlpha(a or 1)
end

local function HexColor(r, g, b)
  return string.format("|cff%02x%02x%02x", math.floor(r * 255), math.floor(g * 255), math.floor(b * 255))
end

local function Shift() return IsShiftKeyDown and IsShiftKeyDown() end
local function Ctrl() return IsControlKeyDown and IsControlKeyDown() end

-- argomenti dei gestori: funziona con lo stile 1.12 (arg1) e con quello di Keldurn (self, arg)
local function Arg(a, b)
  if b ~= nil then return b end
  if a ~= nil and type(a) ~= "table" then return a end
  return arg1
end

---------------------------------------------------------------------------
-- Dati salvati
---------------------------------------------------------------------------
local LAYERS = { "quest", "nuove", "filoni", "miniere", "servizi", "punti", "gruppo" }

local function DB()
  if type(GrafiteDB) ~= "table" then GrafiteDB = {} end
  local d = GrafiteDB
  local tables = { "files", "layers", "expanded", "untracked", "notes", "run", "collapsed" }
  for _, k in ipairs(tables) do
    if type(d[k]) ~= "table" then d[k] = {} end
  end
  for _, l in ipairs(LAYERS) do
    if d.layers[l] == nil then d.layers[l] = true end
  end
  if type(d.run.killed) ~= "table" then d.run.killed = {} end
  local defaults = {
    auto = true, arrow = true, panel = true, zoom = 2, follow = true,
    panelRows = 10, mini = true, info = true, hideGray = true, showUntracked = false,
    arrowSource = "quest", panelMode = "quest", warnings = true, panelLines = 26,
    alpha = 85, ring = true,
  }
  for k, v in pairs(defaults) do
    if d[k] == nil then d[k] = v end
  end
  return d
end

---------------------------------------------------------------------------
-- Trasparenza alla Carbonite: ogni riquadro grande si registra qui con
-- Fade(), e ApplyFade() li sbiadisce tutti insieme. Vale per il riquadro
-- intero, quindi anche per la minimappa del gioco agganciata dentro.
---------------------------------------------------------------------------
local faded = {}

local function Fade(f)
  table.insert(faded, f)
end

local function ApplyFade()
  local a = DB().alpha
  if type(a) ~= "number" then a = 85 end
  if a < 10 then a = 10 end
  if a > 100 then a = 100 end
  for _, f in ipairs(faded) do
    if f.SetAlpha then f:SetAlpha(a / 100) end
  end
end

---------------------------------------------------------------------------
-- Zone sul continente: la tabella WORLD sta in dati_zone.lua
---------------------------------------------------------------------------

local CONTINENTS = { [1] = "Kalimdor", [2] = "Regni Orientali" }

local DUNGEON_ALIAS = {
  ["Sunken Temple"] = "The Temple of Atal'Hakkar",
  ["Stormwind Stockade"] = "The Stockade",
  ["Deadmines"] = "The Deadmines",
}

-- I boss: la tabella DUNGEONS sta in dati_dungeon.lua

local function DungeonName(zone)
  if not zone then return nil end
  zone = DUNGEON_ALIAS[zone] or zone
  if DUNGEONS[zone] then return zone end
  return nil
end

---------------------------------------------------------------------------
-- Zone e posizione
---------------------------------------------------------------------------
local zoneCache = {}

-- Mappe del client di Keldurn diverse da quelle del 1.12 (Fase 4, 0.9.12).
-- Per le zone qui sotto il client di Keldurn disegna una mappa con altri
-- confini: GetPlayerMapPosition, le tessere della mappa e i filoni di Filoni
-- stanno su quella, mentre i dati del 1.12 (database di pfQuest, AtlasQuest,
-- guide di Atlas) stanno sulla mappa vecchia. Formato come WORLD[zona][3..6]:
-- { larghezza, altezza, x0, y0 } in iarde sul continente.
-- pfQuest non corregge niente: usa le coordinate come sono, e per mappe
-- diverse ha solo un insieme di dati per ogni espansione (patchtable).
-- Stonetalon: 10 PNG misurati in gioco dall'utente (Sun Rock Retreat e
-- Windshear Crag), scarto da 41-167 iarde a 1-10 con questa correzione.
-- Le correzioni imparate dalle misure (GrafiteDB.mapfix, X.Calibra in
-- moduli.lua) valgono piu' di queste.
local MAPFIX = {
  ["Stonetalon Mountains"] = { 5982.06, 4078.68, 13135.06, 9319.42 },
}

local function MapFix(zone)
  local db = GrafiteDB
  local learned = type(db) == "table" and type(db.mapfix) == "table" and db.mapfix[zone]
  return learned or MAPFIX[zone]
end

-- da una coordinata del 1.12 (0..100 sulla mappa vecchia) a una sulla mappa
-- che il client di Keldurn usa per quella zona; uguale se la mappa e' la stessa
local function FromDB(zone, x, y)
  local f = zone and MapFix(zone)
  local e = f and WORLD[zone]
  if not e or not x or not y then return x, y end
  local wx, wy = e[5] + x / 100 * e[3], e[6] + y / 100 * e[4]
  return (wx - f[3]) / f[1] * 100, (wy - f[4]) / f[2] * 100
end

-- id della zona nel database e sue dimensioni in iarde, sulla mappa del client
local function ZoneData(name)
  if not name then return nil end
  local z = zoneCache[name]
  if z then return z end
  z = {}
  if G.DBZoneId then z.id = G.DBZoneId(name) end
  local size = z.id and G.DBZoneYards and G.DBZoneYards(z.id)
  local f = MapFix(name)
  if f then
    z.w, z.h = f[1], f[2]
  elseif size and size[1] and size[2] then
    z.w, z.h = size[1], size[2]
  elseif WORLD[name] then
    z.w, z.h = WORLD[name][3], WORLD[name][4]
  else
    z.w, z.h, z.approx = 3000, 2000, true
  end
  zoneCache[name] = z
  return z
end

-- dopo una correzione nuova: le dimensioni delle zone si rifanno
local function ResetZoneCache() zoneCache = {} end

local function ZoneNameByID(id)
  if G.DBZoneName then return G.DBZoneName(id) end
  return nil
end

-- posizione sul continente in iarde, da una coordinata sulla mappa del client
local function World(zone, x, y)
  local e = WORLD[zone]
  if not e then return nil end
  local f = MapFix(zone)
  if f then return e[1], f[3] + x / 100 * f[1], f[4] + y / 100 * f[2] end
  return e[1], e[5] + x / 100 * e[3], e[6] + y / 100 * e[4]
end

-- distanza in iarde e spostamento (dx est, dy sud) tra due punti, anche in zone diverse
-- dello stesso continente. nil se non calcolabile.
local function Dist(z1, x1, y1, z2, x2, y2)
  if not z1 or not z2 then return nil end
  local dx, dy
  if z1 == z2 then
    local z = ZoneData(z1)
    dx = (x2 - x1) / 100 * z.w
    dy = (y2 - y1) / 100 * z.h
  else
    local c1, a1, b1 = World(z1, x1, y1)
    local c2, a2, b2 = World(z2, x2, y2)
    if not c1 or not c2 or c1 ~= c2 then return nil end
    dx, dy = a2 - a1, b2 - b1
  end
  return math.sqrt(dx * dx + dy * dy), dx, dy
end

local function MapOpen()
  return WorldMapFrame and WorldMapFrame:IsVisible()
end

local function MapZoneName()
  if GetCurrentMapContinent and GetCurrentMapZone and GetMapZones then
    local c, z = GetCurrentMapContinent(), GetCurrentMapZone()
    if c and z and c > 0 and z > 0 then
      local zones = { GetMapZones(c) }
      if zones[z] then return zones[z] end
    end
  end
  return nil
end

-- Da che parte ti stai muovendo: l'ultimo ripiego di Facing(), per un client
-- che non abbia ne' GetPlayerFacing ne' la freccia della minimappa. Si
-- guarda ogni 0,4 secondi, e la direzione si aggiorna solo dopo tre iarde:
-- sotto, il punto di riferimento resta dov'e' e la direzione non balla.
local fh = { ck = 0 }
local function TrackFacing(zone, x, y)
  local now = GetTime()
  if now - fh.ck < 0.4 then return end
  fh.ck = now
  if fh.zone == zone then
    local d, dx, dy = Dist(zone, fh.x, fh.y, zone, x, y)
    if not d or d < 3 then return end
    S.moveFacing = Mod(-Atan2(dx, -dy), TWO_PI)
  end
  fh.zone, fh.x, fh.y = zone, x, y
end

local here = { t = 0 }
S.lastReset = 0        -- condiviso con eventi.lua

-- zona, x, y (0..100) del giocatore, oppure nil (dungeon, posizione ignota)
local function Here()
  local now = GetTime()
  if not MapOpen() and (now - S.lastReset > 1 or not here.zone) then
    S.lastReset = now
    if SetMapToCurrentZone then SetMapToCurrentZone() end
  end
  local x, y = GetPlayerMapPosition("player")
  if x and y and (x > 0 or y > 0) then
    local zone = MapZoneName()
    local fromMap = zone and true
    if not zone and not MapOpen() then zone = GetRealZoneText and GetRealZoneText() end
    if zone and zone ~= "" then
      if fromMap and here.zone ~= zone and not MapOpen() and GetMapInfo and not WORLD[zone] then
        local f = GetMapInfo()
        if f and f ~= "" then DB().files[zone] = f end
      end
      here.zone, here.x, here.y, here.t = zone, x * 100, y * 100, now
      TrackFacing(zone, here.x, here.y)
      return zone, here.x, here.y
    end
  end
  if MapOpen() and here.zone and now - here.t < 60 then
    return here.zone, here.x, here.y
  end
  if not MapOpen() then here.zone = nil end
  return nil
end

local zoneOrder
local function ZoneOrder()
  if zoneOrder then return zoneOrder end
  zoneOrder = {}
  if GetMapZones then
    for c = 1, 2 do
      local zs = { GetMapZones(c) }
      for z = 1, table.getn(zs) do
        table.insert(zoneOrder, { name = zs[z], c = c, z = z })
      end
    end
  end
  return zoneOrder
end

-- nome del file delle tessere della mappa di una zona
local function MapFile(zone)
  if not zone then return nil end
  if WORLD[zone] then return WORLD[zone][2] end
  local f = DB().files[zone]
  if f then return f end
  if MapOpen() or not SetMapZoom or not GetMapInfo then return nil end
  for _, e in ipairs(ZoneOrder()) do
    if e.name == zone then
      SetMapZoom(e.c, e.z)
      f = GetMapInfo()
      if SetMapToCurrentZone then SetMapToCurrentZone() end
      S.lastReset = GetTime()
      if f and f ~= "" then DB().files[zone] = f return f end
      return nil
    end
  end
  return nil
end

---------------------------------------------------------------------------
-- Registro delle quest
---------------------------------------------------------------------------
-- CTMod sostituisce GetQuestLogTitle con una sua versione: se c'e',
-- l'originale e' questo (lo stesso riguardo che aveva pfQuest).
local function QuestLogTitle(i)
  local f = CT_QuestLevels_oldGetQuestLogTitle or GetQuestLogTitle
  return f(i)
end

-- id delle quest del registro: li ricava database.lua, che carica dopo
local function PfQuestIDs()
  if G.QuestIDs then return G.QuestIDs() end
  return {}, {}
end

-- { idx, title, level, header, complete, failed, objectives = { {text, done} }, qid }
local function QuestLog()
  local list, byIdx, byTitle = {}, {}, {}
  local n = GetNumQuestLogEntries and GetNumQuestLogEntries() or 0
  local header
  local idByIdx, idByTitle = PfQuestIDs()
  for i = 1, n do
    local title, level, _, isHeader, _, complete = QuestLogTitle(i)
    if title and isHeader then
      header = title
    elseif title then
      local q = { idx = i, title = title, level = level or 0, header = header, objectives = {} }
      local num = GetNumQuestLeaderBoards(i) or 0
      local allDone = true
      for j = 1, num do
        local text, _, done = GetQuestLogLeaderBoard(j, i)
        table.insert(q.objectives, { text = text or "", done = done and true or false })
        if not done then allDone = false end
      end
      q.complete = (complete and complete == 1) or (num > 0 and allDone) or (num == 0) or false
      if complete and complete == -1 then q.failed = true q.complete = false end
      q.qid = idByTitle[title] or idByIdx[i]
      table.insert(list, q)
      byIdx[i] = q
      byTitle[title] = q
    end
  end
  return list, byIdx, byTitle
end

-- formula della 1.12 calcolata qui: la GetQuestGreenRange del client Keldurn
-- vuole argomenti diversi e da' errore
local function GreenRange(level)
  if level <= 5 then return 5 end
  if level <= 39 then return math.floor(level / 10) + 4 end
  return math.floor(level / 5)
end

local function IsGray(qlvl)
  qlvl = tonumber(qlvl)
  if not qlvl then return false end
  local level = UnitLevel("player") or 1
  return (level - qlvl) > GreenRange(level)
end

local function DiffColor(level)
  local c
  if GetDifficultyColor then c = GetDifficultyColor(level or 0) end
  if not c and GetQuestDifficultyColor then c = GetQuestDifficultyColor(level or 0) end
  if c and c.r then return HexColor(c.r, c.g, c.b) end
  return "|cffffd200"
end

---------------------------------------------------------------------------
-- Esportati per i file successivi
---------------------------------------------------------------------------
G.Arg = Arg G.Atan2 = Atan2 G.CONTINENTS = CONTINENTS G.Clamp = Clamp
G.Compass = Compass G.Ctrl = Ctrl G.DB = DB G.DiffColor = DiffColor
G.Dist = Dist G.DungeonName = DungeonName G.Facing = Facing G.Here = Here
G.MapFix = MapFix G.FromDB = FromDB G.ResetZoneCache = ResetZoneCache G.MAPFIX = MAPFIX
G.MinimapArrow = MinimapArrow G.FacingLive = FacingLive
G.Img = Img G.IsGray = IsGray G.Lower = Lower G.MapFile = MapFile
G.MapOpen = MapOpen G.Mod = Mod G.Print = Print G.QuestLog = QuestLog
G.Round = Round G.Shift = Shift G.Solid = Solid G.SpriteCoords = SpriteCoords
G.Fade = Fade G.ApplyFade = ApplyFade
G.TWO_PI = TWO_PI G.TimeText = TimeText G.Trim = Trim G.VERSION = VERSION
G.World = World G.X = X G.ZoneData = ZoneData G.ZoneNameByID = ZoneNameByID
G.ZoneOrder = ZoneOrder G.here = here
