
---------------------------------------------------------------------------
-- Eventi e aggiornamento periodico
---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Ogni file e' un chunk a se': quello che viene da un altro file passa
-- per la tabella Grafite. Vedi CLAUDE.md, "Struttura".
---------------------------------------------------------------------------
local G = Grafite
local S = G.S   -- stato condiviso e mutabile: vedi CLAUDE.md

local ActiveDungeon, BigScale, ButtonName, CONTINENTS, CheckCompleted, CheckRun = G.ActiveDungeon, G.BigScale, G.ButtonName, G.CONTINENTS, G.CheckCompleted, G.CheckRun
local Clamp, ClearTarget, CollectButtons, DB, DUNGEONS, Dist = G.Clamp, G.ClearTarget, G.CollectButtons, G.DB, G.DUNGEONS, G.Dist
local DockMinimap, DrawDynamic, DungeonCandidates, DungeonName, FollowQuest, Here = G.DockMinimap, G.DrawDynamic, G.DungeonCandidates, G.DungeonName, G.FollowQuest, G.Here
local InsideDungeon, InvalidatePins, IsDead, IsGray, LayoutButtons, Lower = G.InsideDungeon, G.InvalidatePins, G.IsDead, G.IsGray, G.LayoutButtons, G.Lower
local MapTitle, MarkKilled, MiningSkill, PlaceArrow, PlaceMini, PlacePanel = G.MapTitle, G.MarkKilled, G.MiningSkill, G.PlaceArrow, G.PlaceMini, G.PlacePanel
local PlaceWin, Print, QuestLog, RenderView, ResetXP, ResolveTarget = G.PlaceWin, G.Print, G.QuestLog, G.RenderView, G.ResetXP, G.ResolveTarget
local Round, SERVICES, SERVICE_WORDS, SaveNote, SetAuto, SetTargetPoint = G.Round, G.SERVICES, G.SERVICE_WORDS, G.SaveNote, G.SetAuto, G.SetTargetPoint
local SetViewZone, TickMini, ToggleMap, Trim, UndockMinimap, UpdateArrow = G.SetViewZone, G.TickMini, G.ToggleMap, G.Trim, G.UndockMinimap, G.UpdateArrow
local AlphaSet, RingReport, HideByName, HideSaved = G.AlphaSet, G.RingReport, G.HideByName, G.HideSaved
local BuffToggle = G.BuffToggle
local ToggleAtlas = G.ToggleAtlas
local RingToggle, RingTexture = G.RingToggle, G.RingTexture
local UpdateCoords, UpdateDrag, UpdateMini, UpdatePanel, VERSION, VeinInfo = G.UpdateCoords, G.UpdateDrag, G.UpdateMini, G.UpdatePanel, G.VERSION, G.VeinInfo
local X, XPUpdate, ZonePoints, arrow, big, dock = G.X, G.XPUpdate, G.ZonePoints, G.arrow, G.big, G.dock
local InvalidateDB = G.InvalidateDB   -- registro e nodi del database: database.lua
local mini, panel, small, win, winTitle = G.mini, G.panel, G.small, G.win, G.winTitle

local core = CreateFrame("Frame")
local EVENTS = {
  "VARIABLES_LOADED", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED",
  "ZONE_CHANGED_INDOORS", "QUEST_LOG_UPDATE", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST",
  "CHAT_MSG_COMBAT_HOSTILE_DEATH", "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP",
  "QUEST_ACCEPTED", "QUEST_FINISHED", "UNIT_QUEST_LOG_CHANGED",
  "TAXIMAP_OPENED", "CHAT_MSG_MONEY", "CHAT_MSG_LOOT",
  -- un dialogo con un PNG: per le misure di dove sta davvero (X.Misura)
  "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE",
  "MERCHANT_SHOW", "TRAINER_SHOW", "BANKFRAME_OPENED",
}
for _, e in ipairs(EVENTS) do core:RegisterEvent(e) end

local started = false
local dockAt = nil
local T = { arrow = 0, target = 0, panel = 0, big = 0, fast = 0, mini = 0, info = 0, scan = 0, questCheck = 0 }
local lastFollow = {}

local function Start()
  if started then return end
  started = true
  DB()
  PlaceArrow()
  PlacePanel()
  PlaceWin()
  PlaceMini()
  if not G.DBReady then
    Print("|cffff5555database non caricato|r: i file data/db_*.lua non ci sono o non sono nel .toc.")
  end
  -- Dalla 0.9.0 Grafite ha il suo database: pfQuest non serve piu' e tenerlo
  -- acceso vuol dire due database in memoria e due serie di segnalini.
  if pfQuest or pfDB then
    Print("|cffffcc00pfQuest e' ancora attivo|r: adesso Grafite ha il suo database. Spegni pfQuest dalla schermata dei personaggi: due database insieme occupano il doppio e raddoppiano i segnalini.")
  end
end

core:SetScript("OnEvent", function(a, b, c)
  local e, a1
  if type(b) == "string" then e, a1 = b, c else e, a1 = event, arg1 end
  if e == "VARIABLES_LOADED" then
    Start()
  elseif e == "PLAYER_ENTERING_WORLD" then
    Start()
    XPUpdate()
    X.LootStart()
    S.lastReset = 0
    dockAt = GetTime() + 2 -- dopo che gli altri addon hanno creato i loro pulsanti
    small.yards = nil
  elseif e == "ZONE_CHANGED_NEW_AREA" or e == "ZONE_CHANGED" or e == "ZONE_CHANGED_INDOORS" then
    S.lastReset = 0
    if e == "ZONE_CHANGED_NEW_AREA" then S.samples = {} end
    small.yards = nil
    small.dirty = true
    T.target, T.panel = 1, 1
    local d = DungeonName(GetRealZoneText and GetRealZoneText())
    if d then CheckRun(d) end
  elseif e == "QUEST_LOG_UPDATE" or e == "QUEST_ACCEPTED"
      or e == "QUEST_FINISHED" or e == "UNIT_QUEST_LOG_CHANGED" then
    S.boardCache = nil
    InvalidateDB()      -- il registro e' cambiato: id e nodi da rifare
    if X.ImparaRegistro then X.ImparaRegistro() end   -- quest di Keldurn: si imparano
    InvalidatePins()
    T.target, T.panel = 1, 1
    T.questCheck = 0.6
  elseif e == "PLAYER_DEAD" then
    S.samples = {}
    local zone, x, y = Here()
    if zone then
      DB().corpse = { zone = zone, x = x, y = y }
    else
      DB().corpse = nil
    end
    T.target = 1
  elseif e == "PLAYER_ALIVE" or e == "PLAYER_UNGHOST" then
    S.samples = {}
    if not IsDead() then DB().corpse = nil end
    T.target = 1
  elseif e == "CHAT_MSG_COMBAT_HOSTILE_DEATH" then
    if type(a1) == "string" then
      local _, _, who = string.find(a1, "^(.+) dies%.$")
      if not who then _, _, who = string.find(a1, "^You have slain (.+)!$") end
      if who then
        MarkKilled(who)
        -- i suoi punti di comparsa qui intorno: visti, la freccia va avanti
        if X.SegnaUcciso and X.SegnaUcciso(who) > 0 then T.target = 1 end
        T.panel = 1
      end
    end
  elseif e == "PLAYER_XP_UPDATE" or e == "PLAYER_LEVEL_UP" then
    XPUpdate()
  elseif e == "GOSSIP_SHOW" or e == "QUEST_GREETING" or e == "QUEST_DETAIL" or e == "QUEST_PROGRESS"
      or e == "QUEST_COMPLETE" or e == "MERCHANT_SHOW" or e == "TRAINER_SHOW" or e == "BANKFRAME_OPENED" then
    X.Misura()
    if e == "QUEST_DETAIL" and X.ImparaOfferta then X.ImparaOfferta() end
    if (e == "QUEST_PROGRESS" or e == "QUEST_COMPLETE") and X.ImparaConsegna then X.ImparaConsegna() end
  elseif e == "TAXIMAP_OPENED" then
    X.Misura()
    local n = X.RecordFlights()
    if n and n > 0 and not X.flightsSaid then X.flightsSaid = true Print("voli registrati: " .. n .. " (per i consigli di viaggio)") end
  elseif e == "CHAT_MSG_MONEY" then
    X.OnMoneyMsg(a1)
  elseif e == "CHAT_MSG_LOOT" then
    X.OnLootMsg(a1)
  end
end)

core:SetScript("OnUpdate", function(a, b)
  if not started then return end
  local elapsed = b or arg1 or 0
  if type(a) == "number" and not b then elapsed = a end
  T.arrow = T.arrow + elapsed
  T.target = T.target + elapsed
  T.panel = T.panel + elapsed
  T.big = T.big + elapsed
  T.fast = T.fast + elapsed
  T.mini = T.mini + elapsed
  T.info = T.info + elapsed
  T.scan = T.scan + elapsed

  if dockAt and GetTime() >= dockAt then
    dockAt = nil
    CheckCompleted()
    DockMinimap()
    AlphaSet(DB().alpha)      -- applica la trasparenza salvata e aggiorna il pulsante
    HideSaved()               -- rinasconde i riquadri tolti con /gf cerchio
    UpdateMini()
    LayoutButtons()
  end

  if T.questCheck > 0 then
    T.questCheck = T.questCheck - elapsed
    if T.questCheck <= 0 then CheckCompleted() end
  end

  if T.target >= 1 then
    T.target = 0
    ResolveTarget()
  end
  if T.arrow >= 0.05 then
    T.arrow = 0
    UpdateArrow()
  end
  if T.panel >= 1 then
    T.panel = 0
    UpdatePanel()
  end
  if T.mini >= 0.2 then
    T.mini = 0
    TickMini()
  end
  if T.info >= 2 then
    T.info = 0
    UpdateMini()
  end
  if T.scan >= 5 then
    T.scan = 0
    if dock.docked then
      CollectButtons()
      LayoutButtons()
    end
  end
  if win:IsShown() then
    UpdateDrag()
    if T.fast >= 0.1 then
      T.fast = 0
      local inside = InsideDungeon()
      if DB().follow and inside and big.dungeon ~= inside then
        big.dungeon, big.dindex = inside, 1
        big.dirty = true
        winTitle:SetText(MapTitle())
      elseif DB().follow and not inside and big.dungeon then
        big.dungeon = nil
        big.dirty = true
        winTitle:SetText(MapTitle())
      end
      if DB().follow then
        local zone, px, py = Here()
        if zone and (zone ~= lastFollow.zone or math.abs(px - (lastFollow.x or 0)) + math.abs(py - (lastFollow.y or 0)) > 0.15) then
          lastFollow.zone, lastFollow.x, lastFollow.y = zone, px, py
          big.dungeon = nil
          SetViewZone(big, zone)
          winTitle:SetText(MapTitle())
          big.cx, big.cy = px / 100, py / 100
        end
      end
      DrawDynamic(big)
      UpdateCoords()
    end
    if T.big >= 1.5 then
      T.big = 0
      big.dirty = true
    end
    if big.dirty then
      big.k = BigScale()
      RenderView(big)
    end
  end
end)

---------------------------------------------------------------------------
-- Comandi
---------------------------------------------------------------------------
do
local function NearestService(kind)
  local zone, px, py = Here()
  if not zone then return nil end
  local best, bestD
  for _, s in ipairs(ZonePoints(zone).services) do
    if s.kind == kind then
      local d = Dist(zone, px, py, zone, s.x, s.y)
      if d and (not bestD or d < bestD) then best, bestD = s, d end
    end
  end
  return best, bestD, zone
end

local function NearestGiver()
  local zone, px, py = Here()
  if not zone then return nil end
  local db = DB()
  local level = UnitLevel("player") or 1
  local best, bestD
  for _, p in ipairs(ZonePoints(zone).quests) do
    if p.kind == "giver" and not (db.hideGray and IsGray(p.qlvl)) and not (tonumber(p.qmin) and tonumber(p.qmin) > level) then
      local d = Dist(zone, px, py, zone, p.x, p.y)
      if d and (not bestD or d < bestD) then best, bestD = p, d end
    end
  end
  return best, bestD, zone
end

local function NearestVein()
  local zone, px, py = Here()
  if not zone then return nil end
  local skill = MiningSkill()
  local data = ZonePoints(zone)
  local best, bestD, src
  for _, f in ipairs(data.filoni) do
    if not skill or VeinInfo(f.name).req <= skill then
      local d = Dist(zone, px, py, zone, f.x, f.y)
      if d and (not bestD or d < bestD) then best, bestD, src = { x = f.x, y = f.y, name = f.name }, d, "Filoni" end
    end
  end
  if not best then
    for _, m in ipairs(data.mines) do
      if not skill or m.req <= skill then
        local d = Dist(zone, px, py, zone, m.x, m.y)
        if d and (not bestD or d < bestD) then best, bestD, src = { x = m.x, y = m.y, name = m.name }, d, "database" end
      end
    end
  end
  return best, bestD, zone, src
end

local function Help()
  Print("v" .. VERSION .. " - comandi (/gf oppure /grafite):")
  Print("  /gf  -  mappa grande     /gf mini  -  minimappa Grafite si/no")
  Print("  /gf pannello | freccia | info  -  mostra/nasconde     /gf info azzera  -  azzera XP/ora")
  Print("  /gf freccia quest | guida | off  -  cosa segue la freccia     /gf via  -  spegne la freccia")
  Print("  /gf freccia prova  -  da dove viene la direzione dello sguardo, se la freccia gira male")
  Print("  /gf guida  -  pannello guida     /gf avanti | indietro  -  passo della guida")
  Print("  /gf consigli  -  zone e dungeon per il tuo livello     /gf voli  -  voli registrati     /gf avvisi")
  Print("  /gf segui <nome>  -  freccia su una quest     /gf punto 45.2 61.0")
  Print("  /gf volo | locanda | riparazione | mercante | posta | asta | banca | spirito | stalla")
  Print("  /gf nuove  -  nuova quest piu' vicina     /gf filone  -  filone piu' vicino")
  Print("  /gf salva <nome>  -  salva un punto qui     /gf punti  -  elenco     /gf cancella <nome>")
  Print("  /gf atlante [nome]  -  finestra con mappa, boss e bottino di dungeon, raid e PvP")
  Print("  /gf buff  -  buff e malus sotto la finestra     /gf buff off  -  li lascia al gioco")
  Print("  /gf misure [tutte | azzera]  -  dove stanno davvero i PNG con cui hai parlato, rispetto al database")
  Print("  /gf impara [cancella <titolo>]  -  le quest di Keldurn che il database non ha, imparate mentre le fai")
  Print("  /gf dungeon [nome]  -  pannello dungeon     /gf raid [nome]     /gf pvp [nome]")
  Print("  /gf grigie  -  mostra/nasconde quest grigie")
  Print("  /gf righe N     /gf bottoni  -  pulsanti raccolti     /gf reset  -  riposiziona tutto")
  Print("  /gf trasparenza 70  -  quanto si vede il gioco attraverso i riquadri (anche dal pulsante sulla minimappa)")
  Print("  /gf cerchio  -  chi disegna la cornice rotonda     /gf cerchio bordo  -  la mostra o la nasconde")
end

-- comandi divisi in piccole funzioni: Lua 5.0 ammette al massimo 32 upvalue per funzione
local CMD = {}

CMD.mappa = function() ToggleMap() end
CMD.map = CMD.mappa
CMD[""] = CMD.mappa
CMD.aiuto = function() Help() end
CMD.help = CMD.aiuto
CMD["?"] = CMD.aiuto

CMD.pannello = function(rest, db)
  db.panel = not db.panel
  UpdatePanel()
  Print("pannello " .. (db.panel and "visibile." or "nascosto."))
end
CMD.quest = CMD.pannello

-- /gf freccia prova: da dove viene la direzione dello sguardo. Serve se un
-- giorno la freccia torna a girare male: dice quale dei modi funziona ed
-- elenca i figli di Minimap col loro modello.
-- La misura: cinque secondi in cui Grafite guarda il valore di ogni fonte
-- possibile mentre il giocatore gira su se stesso, e dice quali cambiano.
-- E' quella che ha chiuso la questione nella 0.9.7: le otto
-- Rotating-MinimapArrow ferme a 0, la nona, MinimapArrow, che gira.
-- Meglio misurare che indovinare.
local probe, probeFrame

local function R2(x) return math.floor(x * 100 + 0.5) / 100 end

local function ProbeEnd()
  local p = probe
  probe = nil
  probeFrame:SetScript("OnUpdate", nil)
  Print("--- misura finita ---")
  for i = 1, table.getn(p.c) do
    local c = p.c[i]
    if c.min == nil then
      Print("  " .. c.name .. ": non da' numeri")
    elseif c.max - c.min > 0.05 then
      Print("  |cff55ff55" .. c.name .. ": GIRA|r (da " .. R2(c.min) .. " a " .. R2(c.max) .. ")")
    else
      Print("  |cffaaaaaa" .. c.name .. ": fermo a " .. R2(c.min) .. "|r")
    end
  end
  Print("se nessuna gira, la direzione puo' venire solo dal movimento.")
end

local function ProbeTick()
  local p = probe
  if not p then return end
  local now = GetTime()
  if now - p.tick < 0.2 then return end
  p.tick = now
  for i = 1, table.getn(p.c) do
    local c = p.c[i]
    local ok, f = pcall(function() return c.o:GetFacing() end)
    if ok and type(f) == "number" then
      if c.min == nil or f < c.min then c.min = f end
      if c.max == nil or f > c.max then c.max = f end
    end
  end
  if now - p.t0 > 5 then ProbeEnd() end
end

local function ProbeStart()
  local list = {}
  if Minimap and Minimap.GetChildren then
    local kids = { Minimap:GetChildren() }
    local i = 1
    while kids[i] do
      local v = kids[i]
      if v.GetFacing then
        local kind = v.GetObjectType and v:GetObjectType() or "?"
        local m = (v.GetModel and kind == "Model") and v:GetModel() or ""
        table.insert(list, { o = v, name = "Minimap #" .. i .. " " .. kind .. " " .. tostring(m) })
      end
      i = i + 1
    end
  end
  if MiniMapCompassRing and MiniMapCompassRing.GetFacing then
    table.insert(list, { o = MiniMapCompassRing, name = "MiniMapCompassRing" })
  end
  if table.getn(list) == 0 then
    Print("nessuna fonte da misurare: niente Model con GetFacing.")
    return
  end
  probeFrame = probeFrame or CreateFrame("Frame")
  probe = { c = list, t0 = GetTime(), tick = 0 }
  probeFrame:SetScript("OnUpdate", function() ProbeTick() end)
  Print("|cffffcc00gira su te stesso per cinque secondi|r (" .. table.getn(list) .. " fonti sotto misura)")
end

local function FacingTest()
  Print("GetPlayerFacing: " .. (GetPlayerFacing and ("c'e', da' " .. tostring(GetPlayerFacing())) or "non c'e'"))
  local ring = MiniMapCompassRing
  Print("anello bussola: " .. ((ring and ring.IsShown and ring:IsShown()) and "visibile" or "no"))
  local a = G.MinimapArrow and G.MinimapArrow()
  Print("freccia minimappa: " .. (a and ("trovata, da' " .. tostring(a:GetFacing())
    .. (G.FacingLive() and " (gira: buona)" or " (non l'ho ancora vista girare)")) or "non trovata"))
  Print("direzione dal movimento: " .. tostring(G.S.moveFacing))
  if Minimap and Minimap.GetChildren then
    local kids = { Minimap:GetChildren() }
    local i = 1
    while kids[i] do
      local v = kids[i]
      local kind = v.GetObjectType and v:GetObjectType() or "?"
      local m = (v.GetModel and kind == "Model") and v:GetModel() or ""
      Print("  " .. i .. ": " .. kind .. " " .. (v.GetName and v:GetName() or "(senza nome)") .. " " .. tostring(m))
      i = i + 1
    end
  end
  Print("Facing() = " .. tostring(G.Facing and G.Facing()))
  ProbeStart()
end

CMD.freccia = function(rest, db)
  local r = Lower(rest)
  if r == "prova" then FacingTest() return end
  if r == "quest" or r == "guida" or r == "off" or r == "spenta" then
    db.arrowSource = (r == "spenta") and "off" or r
    db.arrow = true
    SetAuto()
    ResolveTarget()
    UpdatePanel()
    Print("la freccia segue: " .. (db.arrowSource == "quest" and "le quest" or (db.arrowSource == "guida" and "la guida" or "niente")))
    return
  end
  db.arrow = not db.arrow
  UpdateArrow()
  Print("freccia " .. (db.arrow and "visibile." or "nascosta.") .. " (/gf freccia quest | guida | off | prova)")
end

CMD.guida = function(rest, db)
  db.panelMode = (db.panelMode == "guida") and "quest" or "guida"
  db.panel = true
  S.previewDungeon = nil
  UpdatePanel()
end

CMD.avanti = function(rest, db)
  X.GuideMove(1)
  ResolveTarget()
  UpdatePanel()
  local g, s, _, si = X.GuideCurrent()
  if s then Print("passo " .. (s.n or si) .. ": " .. s.text) end
end

CMD.indietro = function(rest, db)
  X.GuideMove(-1)
  ResolveTarget()
  UpdatePanel()
  local g, s, _, si = X.GuideCurrent()
  if s then Print("passo " .. (s.n or si) .. ": " .. s.text) end
end

CMD.avvisi = function(rest, db)
  db.warnings = not db.warnings
  Print("avvisi borse/equipaggiamento " .. (db.warnings and "attivi." or "spenti."))
end

CMD.consigli = function()
  local level = UnitLevel("player") or 1
  local zones = {}
  for name, r in pairs(X.ZONE_LEVELS) do
    if r[1] <= level + 1 and r[2] >= level + 2 then table.insert(zones, { name = name, lo = r[1], hi = r[2] }) end
  end
  table.sort(zones, function(a, b) return a.lo < b.lo end)
  local zt = {}
  for _, z in ipairs(zones) do table.insert(zt, z.name .. " (" .. z.lo .. "-" .. z.hi .. ")") end
  Print("zone per il livello " .. level .. ": " .. (table.getn(zt) > 0 and table.concat(zt, ", ") or "nessuna"))
  local dl = {}
  for _, d in ipairs(DungeonCandidates()) do table.insert(dl, d .. " (" .. DUNGEONS[d].levels .. ")") end
  if table.getn(dl) > 0 then Print("dungeon: " .. table.concat(dl, ", ")) end
end

CMD.voli = function(rest, db)
  local n = 0
  for c, nodes in pairs(db.flights or {}) do
    local names = {}
    for name in pairs(nodes) do table.insert(names, name) n = n + 1 end
    table.sort(names)
    Print((CONTINENTS[c] or c) .. ": " .. table.concat(names, "; "))
  end
  if n == 0 then Print("nessun volo registrato: apri la mappa di un maestro di volo.") end
end

CMD.info = function(rest, db)
  if rest == "azzera" or rest == "reset" then
    ResetXP()
    Print("conteggi di XP e bottino azzerati.")
    return
  end
  db.info = not db.info
  LayoutButtons()
  UpdateMini()
  Print("riga informazioni " .. (db.info and "visibile." or "nascosta."))
end

CMD.mini = function(rest, db)
  db.mini = not db.mini
  if db.mini then
    UpdateMini()
    DockMinimap()
    LayoutButtons()
    Print("minimappa Grafite attiva.")
  else
    UndockMinimap()
    mini:Hide()
    Print("minimappa del gioco ripristinata.")
  end
end
CMD.minimappa = CMD.mini

CMD.auto = function(rest, db)
  db.auto = true
  db.arrow = true
  SetAuto()
  ResolveTarget()
  Print("freccia: percorso automatico.")
end

CMD.via = function()
  ClearTarget()
  Print("freccia spenta (/gf auto per riprendere).")
end
CMD.stop = CMD.via

CMD.segui = function(rest, db)
  if rest == "" then Print("uso: /gf segui <parte del nome della quest>") return end
  for _, q in ipairs(QuestLog()) do
    if string.find(Lower(q.title), Lower(rest), 1, true) then
      db.untracked[q.title] = nil
      FollowQuest(q.title)
      ResolveTarget()
      Print("freccia su: " .. q.title)
      return
    end
  end
  Print("nessuna quest nel registro contiene \"" .. rest .. "\".")
end

CMD.punto = function(rest)
  local _, _, sx, sy = string.find(rest, "^([%d%.]+)[,%s]+([%d%.]+)")
  local x, y = tonumber(sx), tonumber(sy)
  local zone = Here()
  if not x or not y or x < 0 or x > 100 or y < 0 or y > 100 then Print("uso: /gf punto 45.2 61.0") return end
  if not zone then Print("posizione non disponibile qui.") return end
  SetTargetPoint(zone, x, y, string.format("Punto %.1f, %.1f", x, y))
  ResolveTarget()
  Print(string.format("freccia su %.1f, %.1f (%s)", x, y, zone))
end
CMD.way = CMD.punto

CMD.salva = function(rest)
  local zone, x, y = Here()
  if not zone then Print("posizione non disponibile qui.") return end
  SaveNote(zone, x, y, rest)
end

CMD.punti = function(rest, db)
  if table.getn(db.notes) == 0 then Print("nessun punto salvato (/gf salva <nome>).") return end
  local zone, px, py = Here()
  for i, n in ipairs(db.notes) do
    local d = Dist(zone, px, py, n.zone, n.x, n.y)
    Print(string.format("%d. %s - %s %.1f, %.1f%s", i, n.name, n.zone, n.x, n.y, d and (", " .. Round(d) .. " yd") or ""))
  end
end

CMD.cancella = function(rest, db)
  for i, n in ipairs(db.notes) do
    if rest ~= "" and (Lower(n.name) == Lower(rest) or tostring(i) == rest) then
      table.remove(db.notes, i)
      InvalidatePins()
      big.dirty = true
      Print("punto cancellato: " .. n.name)
      return
    end
  end
  Print("uso: /gf cancella <nome o numero> (vedi /gf punti)")
end

local function ServiceCommand(kind)
  local s, d, zone = NearestService(kind)
  if not s then
    Print(SERVICES[kind].label .. ": nessuno noto in " .. (zone or "questa zona") .. ".")
    return
  end
  SetTargetPoint(zone, s.x, s.y, s.name)
  S.target.sub = SERVICES[kind].label
  ResolveTarget()
  Print(SERVICES[kind].label .. ": " .. s.name .. ", " .. Round(d) .. " yd.")
end

CMD.nuove = function()
  local p, d, zone = NearestGiver()
  if not p then Print("nessuna nuova quest adatta in questa zona.") return end
  SetTargetPoint(zone, p.x, p.y, p.title)
  S.target.sub = p.spawn or ""
  ResolveTarget()
  Print("nuova quest: " .. p.title .. (p.spawn and (" da " .. p.spawn) or "") .. ", " .. Round(d) .. " yd.")
end
CMD.giver = CMD.nuove

CMD.filone = function()
  local v, d, zone, src = NearestVein()
  if not v then Print("nessun filone noto che puoi scavare in questa zona.") return end
  SetTargetPoint(zone, v.x, v.y, v.name)
  ResolveTarget()
  Print(v.name .. " (" .. src .. "), " .. Round(d) .. " yd.")
end
CMD.miniera = CMD.filone

-- raid, boss del mondo e campi di battaglia: stessa logica dei pulsanti
-- Raid e PvP sulla minimappa, ma col nome si va diretti.
local function OpenInstance(kind, rest)
  local list = X.InstanceList and X.InstanceList(kind) or {}
  if table.getn(list) == 0 then Print("non ho mappe di questo tipo.") return end
  local db = DB()
  local memo = (kind == "pvp") and "lastPvp" or "lastRaid"
  local pick
  if rest and rest ~= "" then
    for _, e in ipairs(list) do
      if string.find(Lower(e.name), Lower(rest), 1, true) then pick = e break end
    end
    if not pick then Print("non trovo: " .. rest) return end
  else
    pick = list[1]
    for _, e in ipairs(list) do if e.key == db[memo] then pick = e end end
  end
  db[memo] = pick.key
  db.panel = true
  S.previewDungeon = nil
  S.previewInstance = pick.key
  UpdatePanel()
  Print(pick.name .. " nel pannello.")
end

-- l'atlante: finestra a se', non tocca minimappa ne' pannello
CMD.atlante = function(rest)
  if not ToggleAtlas then Print("atlante non disponibile.") return end
  ToggleAtlas(nil, rest)
end
CMD.atlas = CMD.atlante

-- buff e malus sotto la finestra, che altrimenti li copre
CMD.misure = function(rest) X.Misure(Lower(Trim(rest or ""))) end
CMD.impara = function(rest) X.ImparaComando(Trim(rest or "")) end

CMD.buff = function(rest) BuffToggle(Lower(Trim(rest or ""))) end
CMD.buffs = CMD.buff

CMD.raid = function(rest) OpenInstance("raid", rest) end
CMD.pvp = function(rest) OpenInstance("pvp", rest) end
CMD.bg = CMD.pvp

CMD.dungeon = function(rest, db)
  S.previewInstance = nil
  if rest == "" then
    if S.previewDungeon then
      S.previewDungeon = nil
    else
      S.previewDungeon = DungeonCandidates()[1]
      if not S.previewDungeon and not ActiveDungeon() then Print("nessun dungeon adatto (/gf dungeon <nome>).") end
      db.panel = true
    end
  else
    local found
    for name in pairs(DUNGEONS) do
      if string.find(Lower(name), Lower(rest), 1, true) then found = name break end
    end
    if not found then Print("dungeon non trovato: " .. rest) return end
    S.previewDungeon = found
    db.panel = true
  end
  UpdatePanel()
end

CMD.grigie = function(rest, db)
  db.hideGray = not db.hideGray
  InvalidatePins()
  big.dirty = true
  small.dirty = true
  Print("quest grigie " .. (db.hideGray and "nascoste." or "visibili."))
end

CMD.righe = function(rest, db)
  local n = tonumber(rest)
  if not n then Print("uso: /gf righe 26 (righe massime del pannello)") return end
  db.panelLines = Clamp(math.floor(n), 8, 60)
  UpdatePanel()
end

CMD.cerchio = function(rest)
  local _, _, verbo, nome = string.find(rest or "", "^(%a+)%s*(%S*)")
  if verbo == "bordo" then RingToggle() return end
  if verbo == "texture" then RingTexture(nome) return end
  if verbo == "nascondi" and nome ~= "" then HideByName(nome, true) return end
  if verbo == "mostra" and nome ~= "" then HideByName(nome, false) return end
  RingReport()
end

CMD.trasparenza = function(rest, db)
  local n = tonumber(rest)
  if not n then
    Print("trasparenza " .. (db.alpha or 85) .. "%. Uso: /gf trasparenza 70 (10 = quasi invisibile, 100 = pieno).")
    Print("Anche con il pulsante del numero sulla minimappa: clic piu' trasparente, clic destro piu' opaca.")
    return
  end
  Print("trasparenza " .. AlphaSet(Clamp(math.floor(n), 10, 100)) .. "%.")
end
CMD.alpha = CMD.trasparenza

CMD.bottoni = function()
  if not dock.docked then Print("minimappa del gioco non agganciata (/gf mini).") return end
  local names = {}
  for _, b in ipairs(dock.buttons) do table.insert(names, ButtonName(b) or "?") end
  Print("pulsanti raccolti (" .. table.getn(names) .. "): " .. table.concat(names, ", "))
end

CMD.reset = function(rest, db)
  db.arrowPos, db.panelPos, db.winPos, db.miniPos = nil, nil, nil, nil
  PlaceArrow()
  PlacePanel()
  PlaceWin()
  PlaceMini()
  Print("posizioni ripristinate.")
end

local function Command(msg)
  msg = Trim(msg)
  local _, _, cmd, rest = string.find(msg, "^(%S*)%s*(.*)$")
  cmd = Lower(cmd)
  rest = Trim(rest)
  local f = CMD[cmd]
  if f then
    f(rest, DB())
  elseif SERVICE_WORDS[cmd] then
    ServiceCommand(SERVICE_WORDS[cmd])
  else
    Help()
  end
end

SLASH_GRAFITE1 = "/grafite"
SLASH_GRAFITE2 = "/gf"
SlashCmdList["GRAFITE"] = Command
end
