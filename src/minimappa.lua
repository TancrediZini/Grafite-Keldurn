
---------------------------------------------------------------------------
-- Minimappa Grafite: mappa della zona + minimappa del gioco al centro +
-- pulsanti della minimappa raccolti sotto
---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Ogni file e' un chunk a se': quello che viene da un altro file passa
-- per la tabella Grafite. Vedi CLAUDE.md, "Struttura".
---------------------------------------------------------------------------
local G = Grafite
local S = G.S   -- stato condiviso e mutabile: vedi CLAUDE.md
local Fade, ApplyFade, Arg2 = G.Fade, G.ApplyFade, G.Arg   -- trasparenza

local Arg, Backdrop, Button, Clamp, CursorIn, DB = G.Arg, G.Backdrop, G.Button, G.Clamp, G.CursorIn, G.DB
local DrawDynamic, FromView, Here, InsideDungeon, InvalidatePins, MAP_W = G.DrawDynamic, G.FromView, G.Here, G.InsideDungeon, G.InvalidatePins, G.MAP_W
local MM_YARDS, Mod, NewView, Print, QuestLog, RenderView = G.MM_YARDS, G.Mod, G.NewView, G.Print, G.QuestLog, G.RenderView
local ResolveTarget, Round, SaveNote, SetTargetPoint, SetViewZone, Shift = G.ResolveTarget, G.Round, G.SaveNote, G.SetTargetPoint, G.SetViewZone, G.Shift
local ShowTip, ToggleMap, UpdateArrow, UpdatePanel, X, ZoneData = G.ShowTip, G.ToggleMap, G.UpdateArrow, G.UpdatePanel, G.X, G.ZoneData
local arrow, panel, zoomIn, zoomOut = G.arrow, G.panel, G.zoomIn, G.zoomOut
local ToggleDungeon, ToggleAtlas = G.ToggleDungeon, G.ToggleAtlas

local MINI_W, MINI_H = 220, 220

local mini = CreateFrame("Frame", nil, UIParent)
mini:SetWidth(MINI_W + 8)
mini:SetHeight(MINI_H + 91)   -- ricalcolata da LayoutButtons
mini:SetMovable(true)
mini:EnableMouse(true)
mini:RegisterForDrag("LeftButton")
mini:SetFrameStrata("LOW")
mini:SetClampedToScreen(true)
Backdrop(mini, 0.9)
Fade(mini)
mini:Hide()
mini:SetScript("OnDragStart", function() mini:StartMoving() end)
mini:SetScript("OnDragStop", function()
  mini:StopMovingOrSizing()
  DB().miniPos = { x = mini:GetLeft(), y = mini:GetTop() }
end)

local M = {}
M.zone = mini:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
M.zone:SetPoint("TOPLEFT", mini, "TOPLEFT", 7, -6)
M.zone:SetWidth(MINI_W - 60)
M.zone:SetJustifyH("LEFT")

M.coord = mini:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
M.coord:SetPoint("TOPRIGHT", mini, "TOPRIGHT", -7, -6)
M.coord:SetJustifyH("RIGHT")

local small = NewView(mini, true)
small.frame:SetWidth(MINI_W)
small.frame:SetHeight(MINI_H)
small.frame:SetPoint("TOPLEFT", mini, "TOPLEFT", 4, -20)

M.tools = CreateFrame("Frame", nil, mini)
M.tools:SetWidth(MINI_W)
M.tools:SetHeight(18)
M.tools:SetPoint("TOPLEFT", small.frame, "BOTTOMLEFT", 0, -3)

M.map = Button(M.tools, "Mappa", 44, { "Mappa grande", "Apre o chiude la mappa Grafite (anche clic sinistro sulla minimappa, fuori dal cerchio)." })
M.map:SetPoint("LEFT", M.tools, "LEFT", 0, 0)
M.map:SetScript("OnClick", function() ToggleMap() end)
M.quest = Button(M.tools, "Quest", 42, { "Pannello quest", "Mostra o nasconde il pannello delle quest." })
M.quest:SetPoint("LEFT", M.map, "RIGHT", 2, 0)
M.arrow = Button(M.tools, "Freccia", 44, { "Freccia", "Mostra o nasconde la freccia." })
M.arrow:SetPoint("LEFT", M.quest, "RIGHT", 2, 0)
M.zoomOut = Button(M.tools, "-", 20, { "Allontana", "Anche con la rotella sulla minimappa." })
M.zoomOut:SetPoint("LEFT", M.arrow, "RIGHT", 5, 0)
M.zoomIn = Button(M.tools, "+", 20, { "Avvicina", "Anche con la rotella sulla minimappa." })
M.zoomIn:SetPoint("LEFT", M.zoomOut, "RIGHT", 2, 0)

-- Trasparenza: il numero sul pulsante e' l'opacita' in percentuale.
M.alpha = Button(M.tools, "85", 22, { "Trasparenza" })
M.alpha:SetPoint("LEFT", M.zoomIn, "RIGHT", 3, 0)
M.alpha:RegisterForClicks("LeftButtonUp", "RightButtonUp")

local function AlphaSet(v)
  if type(v) ~= "number" then v = 85 end
  if v < 10 then v = 10 end
  if v > 100 then v = 100 end
  DB().alpha = v
  ApplyFade()
  M.alpha.label:SetText("" .. v)
  M.alpha.tip = { "Trasparenza " .. v .. "%",
                  "Clic: piu' trasparente.  Clic destro: piu' opaca.",
                  "Anche /gf trasparenza 70 per un valore preciso." }
  return v
end

M.alpha:SetScript("OnClick", function(a, b)
  local btn = Arg2(a, b)
  local cur = DB().alpha
  if type(cur) ~= "number" then cur = 85 end
  local v = cur + ((btn == "RightButton") and 5 or -5)
  if v > 100 then v = 40 end
  if v < 40 then v = 100 end
  AlphaSet(v)
end)

---------------------------------------------------------------------------
-- Seconda riga: dungeon, raid e campi di battaglia. Prima ci si arrivava dai
-- pulsanti di Atlas e AtlasLoot sulla minimappa; adesso i dati sono dentro
-- Grafite e l'accesso deve esserci lo stesso.
---------------------------------------------------------------------------
M.tools2 = CreateFrame("Frame", nil, mini)
M.tools2:SetWidth(MINI_W)
M.tools2:SetHeight(18)
M.tools2:SetPoint("TOPLEFT", M.tools, "BOTTOMLEFT", 0, -3)

M.dungeon = Button(M.tools2, "Dungeon", 62, { "Dungeon",
  "Clic: apre l'atlante, la finestra con mappa, boss e bottino.",
  "Clic destro: il dungeon nel pannello qui sotto, col percorso dei boss." })
M.dungeon:SetPoint("LEFT", M.tools2, "LEFT", 0, 0)
M.raid = Button(M.tools2, "Raid", 44, { "Raid e boss del mondo",
  "Molten Core, Blackwing Lair, Naxxramas, i due Ahn'Qiraj, Zul'Gurub,",
  "Onyxia, Azuregos, Kazzak, i draghi di smeraldo.",
  "Clic: l'atlante.   Clic destro: nel pannello qui sotto." })
M.raid:SetPoint("LEFT", M.dungeon, "RIGHT", 3, 0)
M.pvp = Button(M.tools2, "PvP", 40, { "Campi di battaglia",
  "Warsong Gulch, Arathi Basin, Alterac Valley: mappa, punti e quest.",
  "Clic: l'atlante.   Clic destro: nel pannello qui sotto." })
M.pvp:SetPoint("LEFT", M.raid, "RIGHT", 3, 0)

M.dungeon:RegisterForClicks("LeftButtonUp", "RightButtonUp")
M.raid:RegisterForClicks("LeftButtonUp", "RightButtonUp")
M.pvp:RegisterForClicks("LeftButtonUp", "RightButtonUp")

-- apre nel pannello l'ultimo raid o campo di battaglia guardato
local function ShowInstance(kind)
  local list = X.InstanceList and X.InstanceList(kind) or {}
  if table.getn(list) == 0 then Print("non ho mappe di questo tipo.") return end
  local db = DB()
  local memo = (kind == "pvp") and "lastPvp" or "lastRaid"
  local pick = list[1]
  for _, e in ipairs(list) do if e.key == db[memo] then pick = e end end
  if S.previewInstance == pick.key then
    S.previewInstance = nil        -- gia' aperto: il clic lo chiude
    UpdatePanel()
    return
  end
  db[memo] = pick.key
  db.panel = true
  S.previewDungeon = nil
  S.previewInstance = pick.key
  UpdatePanel()
end

-- Clic: l'atlante, una finestra a se' che non tocca ne' minimappa ne' pannello.
-- Clic destro: il vecchio pannello, utile mentre si corre il dungeon.
M.dungeon:SetScript("OnClick", function(a, b)
  if Arg2(a, b) == "RightButton" then
    S.previewInstance = nil
    if not S.previewDungeon then ToggleDungeon() elseif X.StepDungeon then X.StepDungeon(1) end
  elseif ToggleAtlas then
    ToggleAtlas("dungeon")
  end
end)
M.raid:SetScript("OnClick", function(a, b)
  if Arg2(a, b) == "RightButton" then ShowInstance("raid") elseif ToggleAtlas then ToggleAtlas("raid") end
end)
M.pvp:SetScript("OnClick", function(a, b)
  if Arg2(a, b) == "RightButton" then ShowInstance("pvp") elseif ToggleAtlas then ToggleAtlas("pvp") end
end)

M.bar = CreateFrame("Frame", nil, mini)
M.bar:SetWidth(MINI_W)
M.bar:SetHeight(1)
M.bar:SetPoint("TOPLEFT", M.tools2, "BOTTOMLEFT", 0, -3)

M.info = mini:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
M.info:SetPoint("TOPLEFT", M.bar, "BOTTOMLEFT", 2, -3)
M.info:SetWidth(MINI_W)
M.info:SetJustifyH("LEFT")
M.infoHover = CreateFrame("Frame", nil, mini)
M.infoHover:SetPoint("TOPLEFT", M.info, "TOPLEFT", 0, 2)
M.infoHover:SetPoint("BOTTOMRIGHT", M.info, "BOTTOMRIGHT", 0, -2)
M.infoHover:EnableMouse(true)

-- aggancio della minimappa del gioco
local dock = { docked = false, saved = {}, buttons = {}, known = {} }

local ButtonName, LayoutButtons, CollectButtons, MinimapYards, DockMinimap, UndockMinimap
local HideSaved, HideByName, RingReport, HideRing, RingToggle, RingTexture  -- definite dentro il do-block qui sotto
do
local SKIP_BUTTONS = {
  Minimap = true, MinimapBackdrop = true, MinimapBorder = true, MinimapBorderTop = true,
  MinimapZoneTextButton = true, MinimapToggleButton = true, MinimapZoomIn = true, MinimapZoomOut = true,
  MiniMapWorldMapButton = true, MinimapCluster = true,
}

local function SafeChildren(f)
  if not f or not f.GetChildren then return {} end
  local ok, t = pcall(function() return { f:GetChildren() } end)
  if ok and type(t) == "table" then return t end
  return {}
end

local function SavePoint(f)
  local ok, p, rel, rp, x, y = pcall(f.GetPoint, f, 1)
  local parent = f.GetParent and f:GetParent()
  return { parent = parent, p = ok and p or nil, rel = ok and rel or nil, rp = ok and rp or nil, x = ok and x or 0, y = ok and y or 0 }
end

local function RestorePoint(f, s)
  if not s then return end
  pcall(function()
    if s.parent then f:SetParent(s.parent) end
    f:ClearAllPoints()
    if s.p then f:SetPoint(s.p, s.rel, s.rp, s.x, s.y) end
  end)
end

ButtonName = function(f)
  return f and f.GetName and f:GetName()
end

local function IsMinimapButton(f)
  local name = ButtonName(f)
  if not name or SKIP_BUTTONS[name] then return false end
  if f == mini or f == small.frame then return false end
  if string.find(name, "^pfMiniMap") or string.find(name, "Gather") or string.find(name, "Note")
    or string.find(name, "Ping") or string.find(name, "Pin") then
    return false
  end
  local w = f.GetWidth and f:GetWidth() or 0
  return w >= 14 and w <= 48
end

LayoutButtons = function()
  local x, y, rowH = 0, 0, 0
  local per = 7
  local cell = math.floor(MINI_W / per)
  local i = 0
  for _, b in ipairs(dock.buttons) do
    local vis = b.IsShown and b:IsShown()
    if vis then
      pcall(function()
        b:ClearAllPoints()
        b:SetPoint("CENTER", M.bar, "TOPLEFT", Mod(i, per) * cell + cell / 2, -(math.floor(i / per) * cell + cell / 2))
      end)
      i = i + 1
    end
  end
  local rowsN = math.ceil(i / per)
  M.bar:SetHeight(math.max(1, rowsN * cell))
  mini:SetHeight(MINI_H + 20 + 21 + 21 + math.max(1, rowsN * cell) + 6 + (DB().info and 28 or 0) + 4)
end

---------------------------------------------------------------------------
-- Diagnosi della cornice rotonda. Su Keldurn il cerchio dorato resta visibile
-- anche con MinimapCluster nascosto, quindi non e' quello di Blizzard: questo
-- comando dice chi lo disegna, e permette di nasconderlo per nome.
---------------------------------------------------------------------------
local function Regions(f)
  if not f or not f.GetRegions then return {} end
  local ok, t = pcall(function() return { f:GetRegions() } end)
  if ok and type(t) == "table" then return t end
  return {}
end

-- i tre riquadri che possono portarsi dietro la cornice rotonda
local function RingFrames()
  local t = {}
  if Minimap then table.insert(t, { "Minimap", Minimap }) end
  if MinimapBackdrop then table.insert(t, { "MinimapBackdrop", MinimapBackdrop }) end
  if MinimapCluster then table.insert(t, { "MinimapCluster", MinimapCluster }) end
  return t
end

local function TexFile(r)
  if not r or not r.GetObjectType then return nil end
  local ok, kind = pcall(function() return r:GetObjectType() end)
  if not ok or kind ~= "Texture" then return nil end
  local ok2, file = pcall(function() return r:GetTexture() end)
  if not ok2 or type(file) ~= "string" then return "" end
  return file
end

-- Una texture di cornice: il nome del file contiene "border". Sono le uniche
-- che Grafite tocca da sola; la mappa vera la disegna il motore del gioco,
-- non una texture, quindi nasconderle non nasconde la mappa.
local function IsBorder(r)
  local file = TexFile(r)
  if not file or file == "" then return false end
  return string.find(string.lower(file), "border", 1, true) and true or false
end

-- Pulsanti e scritte che Blizzard appende alla minimappa. Sono ancorati al
-- cluster nascosto, ma appesi a Minimap: Grafite se li porta dietro e
-- restano a galleggiare in alto a destra. Lo zoom Grafite ce l'ha gia' suo.
local RING_FRAMES = {
  "MinimapZoomIn", "MinimapZoomOut", "MinimapNorthTag", "MinimapBorderTop",
  "MinimapToggleButton", "MinimapZoneTextButton",
}
local ringShown = {}   -- quali erano visibili prima che li nascondessimo

HideRing = function(hide)
  local n = 0
  for _, pair in ipairs(RingFrames()) do
    for _, r in ipairs(Regions(pair[2])) do
      if IsBorder(r) and r.Hide then
        pcall(function() if hide then r:Hide() else r:Show() end end)
        n = n + 1
      end
    end
  end
  for _, nm in ipairs(RING_FRAMES) do
    local f = getglobal(nm)
    if f and f.Hide then
      if hide then
        if f:IsShown() then
          ringShown[nm] = true
          pcall(function() f:Hide() end)
          n = n + 1
        end
      elseif ringShown[nm] then
        ringShown[nm] = nil
        pcall(function() f:Show() end)
      end
    end
  end
  return n
end

HideSaved = function()
  local db = DB()
  if type(db.hideFrames) == "table" then
    for name in pairs(db.hideFrames) do
      local f = getglobal(name)
      if f and f.Hide then pcall(function() f:Hide() end) end
    end
  end
  if type(db.hideRegions) == "table" then
    local regs = Regions(Minimap)
    for i in pairs(db.hideRegions) do
      local r = regs[i]
      if r and r.Hide then pcall(function() r:Hide() end) end
    end
  end
  HideRing(db.ring ~= false)
end

HideByName = function(name, hide)
  local f = name and getglobal(name)
  if not f or not f.Hide then Print("non trovo un riquadro che si chiama " .. (name or "?") .. ".") return end
  local db = DB()
  if type(db.hideFrames) ~= "table" then db.hideFrames = {} end
  if hide then
    db.hideFrames[name] = true
    pcall(function() f:Hide() end)
    Print(name .. " nascosto. Resta nascosto anche ai prossimi accessi.")
  else
    db.hideFrames[name] = nil
    pcall(function() f:Show() end)
    Print(name .. " di nuovo visibile.")
  end
end

-- /gf cerchio bordo: accende o spegne il nascondimento automatico delle cornici
RingToggle = function()
  local db = DB()
  db.ring = (db.ring == false)
  local n = HideRing(db.ring)
  Print("cornici rotonde " .. (db.ring and "nascoste" or "di nuovo visibili")
        .. " (" .. n .. " texture). Se il cerchio resta, prova /gf cerchio e poi /gf cerchio texture N.")
end

-- /gf cerchio texture N: nasconde la texture numero N della minimappa
RingTexture = function(n)
  n = tonumber(n)
  local regs = Regions(Minimap)
  local r = n and regs[n]
  if not r or not r.Hide then Print("la minimappa non ha una texture numero " .. tostring(n) .. ". Prova /gf cerchio.") return end
  local db = DB()
  if type(db.hideRegions) ~= "table" then db.hideRegions = {} end
  if db.hideRegions[n] then
    db.hideRegions[n] = nil
    pcall(function() r:Show() end)
    Print("texture " .. n .. " di nuovo visibile.")
  else
    db.hideRegions[n] = true
    pcall(function() r:Hide() end)
    Print("texture " .. n .. " nascosta. Resta nascosta anche ai prossimi accessi.")
  end
end

RingReport = function()
  local w, h = UIParent:GetWidth(), UIParent:GetHeight()
  local seen, n = {}, 0
  local function look(f, depth)
    if not f or depth > 2 then return end
    for _, c in ipairs(SafeChildren(f)) do
      if not seen[c] then
        seen[c] = true
        local nm = c.GetName and c:GetName()
        local vis = c.IsVisible and c:IsVisible()
        local ww = c.GetWidth and c:GetWidth()
        local lf = c.GetLeft and c:GetLeft()
        local bt = c.GetBottom and c:GetBottom()
        if vis and nm and ww and lf and bt and ww < 400 and n < 24 then
          local cx, cy = lf + ww / 2, bt + (c:GetHeight() or 0) / 2
          if cx > w * 0.55 and cy > h * 0.5 then
            Print("  " .. nm .. "  " .. math.floor(ww) .. "x" .. math.floor(c:GetHeight() or 0))
            n = n + 1
          end
        end
        look(c, depth + 1)
      end
    end
  end
  Print("riquadri visibili in alto a destra (dove sta il cerchio):")
  look(UIParent, 0)
  if n == 0 then Print("  nessuno con un nome: la cornice la disegna qualcosa senza nome.") end
  for _, pair in ipairs(RingFrames()) do
    local regs, first = Regions(pair[2]), true
    for i, r in ipairs(regs) do
      local file = TexFile(r)
      if file then
        if first then Print("texture di " .. pair[1] .. ":") first = false end
        local shown = r.IsShown and r:IsShown()
        Print("  " .. i .. ". " .. (file ~= "" and file or "(senza file)")
              .. (shown and "" or "  (gia' nascosta)"))
      end
    end
  end
  Print("MinimapCluster visibile: " .. tostring(MinimapCluster and MinimapCluster:IsVisible() and true or false)
        .. "   Minimap dentro Grafite: " .. tostring(Minimap and small.frame and Minimap:GetParent() == small.frame)
        .. "   cornici nascoste: " .. tostring(DB().ring ~= false))
  Print("/gf cerchio bordo  nasconde cornice e pulsanti di Blizzard    /gf cerchio texture N  una sola texture")
  Print("/gf cerchio nascondi NomeRiquadro  (e /gf cerchio mostra NomeRiquadro)")
end

CollectButtons = function()
  local found = 0
  local parents = { MinimapCluster, Minimap, MinimapBackdrop }
  for _, parent in ipairs(parents) do
    for _, c in ipairs(SafeChildren(parent)) do
      if not dock.known[c] and IsMinimapButton(c) then
        dock.known[c] = SavePoint(c)
        pcall(function() c:SetParent(M.bar) end)
        if c.SetFrameLevel then pcall(function() c:SetFrameLevel(M.bar:GetFrameLevel() + 3) end) end
        table.insert(dock.buttons, c)
        found = found + 1
      end
    end
  end
  if found > 0 then LayoutButtons() end
  return found
end

-- iarde mostrate dalla minimappa. Niente piu' trucchi con SetZoom (facevano lampeggiare
-- la minimappa nelle citta', in coppia con il controllo identico di pfQuest).
MinimapYards = function()
  if not Minimap or not Minimap.GetZoom then return nil end
  local z = Minimap:GetZoom()
  local indoor
  if IsIndoors then
    local ok, r = pcall(IsIndoors)
    if ok then indoor = r and true or false end
  end
  if indoor == nil and GetCVar then
    local out, ins = tonumber(GetCVar("minimapZoom")), tonumber(GetCVar("minimapInsideZoom"))
    if out and ins and out ~= ins then
      if z == ins then indoor = true elseif z == out then indoor = false end
    end
  end
  if indoor == nil then indoor = dock.indoor or false end
  dock.indoor = indoor
  return MM_YARDS[indoor and 0 or 1][z] or MM_YARDS[1][0]
end

-- I Model di Minimap (la freccia del giocatore, quelle del gruppo, il ping)
-- non seguono il livello di Minimap quando lo si alza per agganciarla:
-- restavano al livello di prima, sotto le tessere e i segnalini di Grafite,
-- e la freccia del gioco si vedeva solo un attimo all'avvio, poi sfocata
-- sotto la mappa (0.9.18, visto in gioco). All'aggancio vanno sopra tutto,
-- come fa pfQuest con la freccia della mappa del mondo; allo sgancio
-- tornano dov'erano.
local function MinimapModels()
  local out = {}
  if not Minimap or not Minimap.GetChildren then return out end
  local kids = { Minimap:GetChildren() }
  local i = 1
  while kids[i] do
    local v = kids[i]
    if v.IsObjectType and v.SetFrameLevel and v:IsObjectType("Model") then table.insert(out, v) end
    i = i + 1
  end
  return out
end

local function RaiseModels()
  local lvl = small.meLayer:GetFrameLevel() + 1
  if not dock.saved.models then dock.saved.models = {} end
  for _, m in ipairs(MinimapModels()) do
    local cur = m:GetFrameLevel()
    if cur ~= lvl then
      if not dock.saved.models[m] then dock.saved.models[m] = cur end
      m:SetFrameLevel(lvl)
    end
  end
end
dock.RaiseModels = RaiseModels   -- anche da TickMini: il gioco potrebbe rimetterli giu'

local function RestoreModels()
  for m, l in pairs(dock.saved.models or {}) do m:SetFrameLevel(l) end
  dock.saved.models = nil
end

DockMinimap = function()
  if dock.docked or not DB().mini then return end
  if not Minimap or not MinimapCluster then return end
  local ok, err = pcall(function()
    dock.saved.minimap = SavePoint(Minimap)
    dock.saved.minimapLevel = Minimap:GetFrameLevel()
    CollectButtons()
    Minimap:SetParent(small.frame)
    Minimap:ClearAllPoints()
    Minimap:SetPoint("CENTER", small.frame, "CENTER", 0, 0)
    Minimap:SetFrameLevel(small.frame:GetFrameLevel() + 2)
    RaiseModels()
    MinimapCluster:Hide()
    HideRing(DB().ring ~= false)   -- cornice e pulsanti di Blizzard: vengono dietro a Minimap
  end)
  if ok then
    dock.docked = true
    small.docked = true
  else
    Print("|cffff8800non riesco ad agganciare la minimappa|r (" .. tostring(err) .. "). Uso solo la mappa Grafite.")
    pcall(function() RestorePoint(Minimap, dock.saved.minimap) MinimapCluster:Show() end)
  end
end

UndockMinimap = function()
  if not dock.docked then return end
  pcall(function()
    RestorePoint(Minimap, dock.saved.minimap)
    if dock.saved.minimapLevel then Minimap:SetFrameLevel(dock.saved.minimapLevel) end
    RestoreModels()
    for _, b in ipairs(dock.buttons) do RestorePoint(b, dock.known[b]) end
    HideRing(false)
    MinimapCluster:Show()
  end)
  dock.buttons, dock.known = {}, {}
  dock.docked = false
  small.docked = false
end

end

local function MiniZoom(delta)
  if not Minimap or not Minimap.GetZoom then return end
  local levels = Minimap.GetZoomLevels and Minimap:GetZoomLevels() or 6
  local z = Clamp(Minimap:GetZoom() + delta, 0, levels - 1)
  Minimap:SetZoom(z)
  small.yards = nil
  small.dirty = true
end
M.zoomIn:SetScript("OnClick", function() MiniZoom(1) end)
M.zoomOut:SetScript("OnClick", function() MiniZoom(-1) end)

small.frame:SetScript("OnMouseWheel", function(a, b)
  local delta = Arg(a, b)
  if type(delta) == "number" then MiniZoom(delta > 0 and 1 or -1) end
end)

small.frame:SetScript("OnMouseUp", function(a, b)
  local button = (type(b) == "string" and b) or arg1
  local vx, vy = CursorIn(small)
  if button == "RightButton" and vx and small.zone then
    local x, y = FromView(small, vx, vy)
    if Shift() then
      SaveNote(small.zone, x, y)
    else
      SetTargetPoint(small.zone, x, y, string.format("Punto %.1f, %.1f", x, y))
      ResolveTarget()
      InvalidatePins()
    end
    small.dirty = true
  elseif button ~= "RightButton" then
    ToggleMap()
  end
end)

small.frame:SetScript("OnEnter", function()
  ShowTip(small.frame, { "Minimappa Grafite", "Rotella: zoom", "Clic: mappa grande", "Clic destro: freccia qui", "Maiusc+clic destro: salva un punto" }, "ANCHOR_LEFT")
end)
small.frame:SetScript("OnLeave", function() GameTooltip:Hide() end)

local function MiniScale()
  local zone = small.zone
  if not zone then return 1 end
  local zd = ZoneData(zone)
  local yards = small.yards or MinimapYards() or 466
  small.yards = yards
  local S = (dock.docked and Minimap and Minimap:GetWidth()) or 140
  small.mmRadius = dock.docked and (S / 2 - 2) or nil
  -- S pixel = yards iarde; una zona larga zd.w iarde = MAP_W pixel mappa
  return (S / yards) * (zd.w / MAP_W)
end

local function PlaceMini()
  mini:ClearAllPoints()
  local p = DB().miniPos
  if p and p.x and p.y then
    mini:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p.x, p.y)
  else
    mini:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -6, -6)
  end
end

---------------------------------------------------------------------------
-- Barra informazioni: XP/ora, tempo al livello, borse, riparazioni
---------------------------------------------------------------------------
local XPUpdate, ResetXP, InfoLine
do
-- XP: ogni guadagno viene registrato con l'ora; la media all'ora si calcola
-- sugli ultimi 20 minuti (o da quando hai effettuato l'accesso, se e' meno).
local XP_WINDOW = 1200
local xp = { start = nil, last = nil, lastMax = nil, gains = {}, session = 0 }

XPUpdate = function()
  local cur, max = UnitXP("player") or 0, UnitXPMax("player") or 0
  if max <= 0 then return end -- dati del personaggio non ancora pronti
  if not xp.start then
    xp.start, xp.last, xp.lastMax = GetTime(), cur, max
    return
  end
  local gained
  if cur >= xp.last then
    gained = cur - xp.last
  else
    gained = (xp.lastMax - xp.last) + cur -- livello nuovo
  end
  xp.last, xp.lastMax = cur, max
  if gained > 0 and gained < max then
    table.insert(xp.gains, { t = GetTime(), xp = gained })
    xp.session = xp.session + gained
  end
end

local function XPStats()
  if not xp.start then return nil end
  local now = GetTime()
  while xp.gains[1] and now - xp.gains[1].t > XP_WINDOW do table.remove(xp.gains, 1) end
  local sum = 0
  for _, g in ipairs(xp.gains) do sum = sum + g.xp end
  local span = math.min(XP_WINDOW, now - xp.start)
  local s = { recent = sum, span = span, session = xp.session, sessionTime = now - xp.start }
  if span >= 120 and sum > 0 then s.perHour = sum / span * 3600 end
  s.missing = (UnitXPMax("player") or 0) - (UnitXP("player") or 0)
  if s.perHour then s.toLevel = s.missing / s.perHour * 3600 end
  return s
end

local function Short(n)
  if n >= 1000 then return string.format("%.1fk", n / 1000) end
  return tostring(Round(n))
end

local function Duration(sec)
  if not sec then return "?" end
  if sec < 60 then return "<1 min" end
  local m = math.floor(sec / 60)
  if m < 60 then return m .. " min" end
  return math.floor(m / 60) .. "h " .. Mod(m, 60) .. "m"
end

local function FreeSlots()
  if not GetContainerNumSlots then return nil end
  local free = 0
  for bag = 0, 4 do
    local n = GetContainerNumSlots(bag) or 0
    for slot = 1, n do
      if not GetContainerItemLink(bag, slot) then free = free + 1 end
    end
  end
  return free
end

local function RepairCount()
  if not GetInventoryAlertStatus then return 0, 0 end
  local yellow, red = 0, 0
  for slot = 1, 18 do
    local ok, s = pcall(GetInventoryAlertStatus, slot)
    if ok and s == 1 then yellow = yellow + 1 elseif ok and s == 2 then red = red + 1 end
  end
  return yellow, red
end

-- pietra del focolare: secondi di attesa (0 = pronta) oppure nil se non ce l'hai
local function HearthCooldown()
  if not GetContainerNumSlots then return nil end
  for bag = 0, 4 do
    for slot = 1, (GetContainerNumSlots(bag) or 0) do
      local link = GetContainerItemLink(bag, slot)
      if link and string.find(link, "item:6948:") then
        local start, dur = GetContainerItemCooldown(bag, slot)
        if start and dur and start > 0 and dur > 0 then
          return math.max(0, start + dur - GetTime())
        end
        return 0
      end
    end
  end
  return nil
end

local warned = {}
local function Warn(key, active, text)
  if not DB().warnings then return end
  if active and not warned[key] then
    warned[key] = true
    Print("|cffffcc00" .. text .. "|r")
    if UIErrorsFrame and UIErrorsFrame.AddMessage then pcall(UIErrorsFrame.AddMessage, UIErrorsFrame, text, 1, 0.8, 0.1, 1) end
  elseif not active then
    warned[key] = nil
  end
end

InfoLine = function()
  local l1, l2 = {}, {}
  local level = UnitLevel("player") or 1
  if level < 60 then
    local s = XPStats()
    if s and s.perHour then
      table.insert(l1, Short(s.perHour) .. " XP/ora")
      table.insert(l1, "livello in " .. Duration(s.toLevel))
    else
      table.insert(l1, "|cff888888XP/ora: in calcolo|r")
    end
    local rested = GetXPExhaustion and GetXPExhaustion()
    if rested and rested > 0 then table.insert(l1, "|cff66aaffRiposo " .. Short(rested) .. "|r") end
  end
  local loot = X.LootStats and X.LootStats()
  if loot and loot.perHour then table.insert(l2, "|cffffd700" .. X.Money(loot.perHour) .. "/ora|r") end
  local free = FreeSlots()
  if free then
    local c = free == 0 and "|cffff4444" or (free <= 3 and "|cffffcc00" or "|cffffffff")
    table.insert(l2, c .. "Borse " .. free .. "|r")
    Warn("bags", free <= 2, "Borse quasi piene: " .. free .. " posti liberi")
  end
  local y, r = RepairCount()
  if r > 0 then table.insert(l2, "|cffff4444Rotti " .. r .. "|r")
  elseif y > 0 then table.insert(l2, "|cffffcc00Ripara " .. y .. "|r") end
  Warn("broken", r > 0, "Equipaggiamento rotto: vai a riparare")
  local hs = HearthCooldown()
  if hs then
    table.insert(l2, hs == 0 and "|cff55ff55Focolare pronto|r" or ("Focolare " .. Duration(hs)))
  end
  return table.concat(l1, "  ") .. "\n" .. table.concat(l2, "  ")
end


local function InfoTip()
  local lines = { "Informazioni" }
  local s = XPStats()
  if (UnitLevel("player") or 1) < 60 and s then
    if s.perHour then
      table.insert(lines, "XP all'ora: " .. Short(s.perHour) .. " (media degli ultimi " .. Duration(s.span) .. ")")
      table.insert(lines, "XP negli ultimi " .. Duration(s.span) .. ": " .. Short(s.recent))
      table.insert(lines, "Ti mancano " .. Short(s.missing) .. " XP: livello in circa " .. Duration(s.toLevel) .. " a questo ritmo")
    else
      table.insert(lines, "XP all'ora: servono almeno 2 minuti di gioco con XP guadagnata")
    end
    table.insert(lines, "XP da quando sei entrato: " .. Short(s.session) .. " in " .. Duration(s.sessionTime))
  end
  local rested = GetXPExhaustion and GetXPExhaustion()
  if rested and rested > 0 then table.insert(lines, "|cff66aaffXP riposata: " .. Short(rested) .. " (conta doppio sui mostri)|r") end
  local loot = X.LootStats and X.LootStats()
  if loot then
    if loot.perHour then
      table.insert(lines, "|cffffd700Bottino all'ora: " .. X.Money(loot.perHour) .. "|r (ultimi " .. Duration(loot.span) .. ")")
    end
    table.insert(lines, "Oro raccolto: " .. X.Money(loot.gold) .. ", oggetti (valore al mercante): " .. X.Money(loot.items))
    if type(KeldurnSellPriceDB) ~= "table" then table.insert(lines, "|cff888888Il valore degli oggetti richiede Keldurn Sell Price|r") end
  end
  local hs = HearthCooldown()
  if hs then
    local bind = GetBindLocation and GetBindLocation() or "?"
    table.insert(lines, "Pietra del focolare: " .. bind .. (hs == 0 and " |cff55ff55(pronta)|r" or (" (tra " .. Duration(hs) .. ")")))
  end
  table.insert(lines, "|cffaaaaaaBorse: posti liberi. Ripara/Rotti: pezzi danneggiati.|r")
  table.insert(lines, "|cffaaaaaa/gf info azzera: ricomincia i conteggi. /gf info: nascondi. /gf avvisi: avvisi si/no.|r")
  ShowTip(M.infoHover, lines, "ANCHOR_LEFT")
end
M.infoHover:SetScript("OnEnter", function() InfoTip() end)
M.infoHover:SetScript("OnLeave", function() GameTooltip:Hide() end)

ResetXP = function()
  xp.start, xp.gains, xp.session = nil, {}, 0
  XPUpdate()
  if X.LootReset then X.LootReset() end
end

end

local function UpdateMini()
  local db = DB()
  if not db.mini then mini:Hide() return end
  mini:Show()
  local zone, px, py = Here()
  local sub = GetMinimapZoneText and GetMinimapZoneText() or nil
  local zname = zone or (GetRealZoneText and GetRealZoneText()) or ""
  if sub and sub ~= "" and sub ~= zname then M.zone:SetText(sub .. " |cffaaaaaa(" .. zname .. ")|r")
  else M.zone:SetText(zname) end
  M.coord:SetText(zone and string.format("%.1f, %.1f", px, py) or "")
  M.quest.label:SetText(db.panel and "|cff55ff55Quest|r" or "Quest")
  M.arrow.label:SetText(db.arrow and "|cff55ff55Freccia|r" or "Freccia")
  if db.info then M.info:SetText(InfoLine()) M.info:Show() else M.info:Hide() end
end

M.quest:SetScript("OnClick", function() DB().panel = not DB().panel UpdatePanel() UpdateMini() end)
M.arrow:SetScript("OnClick", function() DB().arrow = not DB().arrow UpdateArrow() UpdateMini() end)

-- segue il giocatore (sempre centrato)
local lastMini = {}
local function TickMini(force)
  if not DB().mini then return end
  -- la freccia del gioco resta sopra la mappa anche se il gioco la rimette giu'
  if dock.docked and dock.RaiseModels and GetTime() - (dock.raisedT or 0) > 5 then
    dock.raisedT = GetTime()
    dock.RaiseModels()
  end
  local zone, px, py = Here()
  if zone then
    if zone ~= small.zone then SetViewZone(small, zone) small.yards = nil end
    local z = Minimap and Minimap.GetZoom and Minimap:GetZoom()
    -- ridisegna solo se ti sei spostato di almeno 2 iarde o e' cambiato lo zoom
    local zd = ZoneData(zone)
    local moved = (math.abs(px - (lastMini.x or 0)) / 100 * zd.w) + (math.abs(py - (lastMini.y or 0)) / 100 * zd.h)
    if force or zone ~= lastMini.zone or z ~= lastMini.z or moved > 2 then
      if z ~= lastMini.z then small.yards = nil end
      lastMini.zone, lastMini.x, lastMini.y, lastMini.z = zone, px, py, z
      small.cx, small.cy = px / 100, py / 100
      small.dirty = true
    end
  end
  -- dentro un dungeon: mappa del dungeon sotto la minimappa
  local inside = InsideDungeon()
  if inside ~= small.dungeon then
    small.dungeon, small.dindex = inside, 1
    small.dirty = true
  end
  if small.dirty then
    small.k = MiniScale()
    RenderView(small)
  else
    DrawDynamic(small)
  end
end

---------------------------------------------------------------------------
-- Notifiche quest completate
---------------------------------------------------------------------------
local lastComplete = nil
local function CheckCompleted()
  local log = QuestLog()
  local now = {}
  for _, q in ipairs(log) do now[q.title] = q.complete end
  if lastComplete then
    for title, c in pairs(now) do
      if c and lastComplete[title] == false then
        local msg = "Quest completata: " .. title
        Print("|cff55ff55" .. msg .. "|r")
        if UIErrorsFrame and UIErrorsFrame.AddMessage then pcall(UIErrorsFrame.AddMessage, UIErrorsFrame, msg, 0.3, 1, 0.3, 1) end
        if PlaySound then pcall(PlaySound, "igQuestListComplete") end
      end
    end
  end
  lastComplete = now
end

G.AlphaSet = AlphaSet G.RingReport = RingReport G.HideByName = HideByName G.HideSaved = HideSaved
G.HideRing = HideRing G.RingToggle = RingToggle G.RingTexture = RingTexture

---------------------------------------------------------------------------
-- Esportati per i file successivi
---------------------------------------------------------------------------
G.ButtonName = ButtonName G.CheckCompleted = CheckCompleted G.CollectButtons = CollectButtons G.DockMinimap = DockMinimap
G.LayoutButtons = LayoutButtons G.PlaceMini = PlaceMini G.ResetXP = ResetXP G.TickMini = TickMini
G.UndockMinimap = UndockMinimap G.UpdateMini = UpdateMini G.XPUpdate = XPUpdate G.dock = dock

---------------------------------------------------------------------------
-- Buff e malus: toglierli da sotto la finestra di Grafite
--
-- La finestra sta in alto a destra, dove il gioco mette buff e malus, e li
-- copre. Qui si prendono in mano: si cercano i riquadri che esistono (i
-- nomi cambiano fra client, percio' si va per prefisso), si ordinano come
-- stanno adesso e si rimettono in righe sotto la finestra di Grafite.
--
-- Il gioco li riposiziona da se' a ogni cambio di aura, quindi la cosa va
-- rifatta: due volte al secondo basta e non si vede. Con /gf buff off si
-- rimettono dove stavano e non si tocca piu' niente.
---------------------------------------------------------------------------
do
  local PREFIXES = { "BuffButton", "DebuffButton", "TempEnchant" }
  local PER_ROW, GAP = 8, 4
  local saved, taken = {}, false

  -- tutti i riquadri dei buff che esistono e si vedono, in ordine
  local function BuffFrames()
    local out = {}
    for _, pre in ipairs(PREFIXES) do
      for i = 0, 32 do
        local f = getglobal(pre .. i)
        if f and f.IsShown and f.GetWidth then
          local ok, shown = pcall(function() return f:IsShown() end)
          if ok and shown then table.insert(out, { f = f, name = pre .. i, pre = pre, i = i }) end
        end
      end
    end
    -- prima i buff, poi i malus, e dentro ognuno nell'ordine del gioco
    table.sort(out, function(a, b)
      if a.pre ~= b.pre then return a.pre < b.pre end
      return a.i < b.i
    end)
    return out
  end

  local function Remember(e)
    if saved[e.name] then return end
    local ok, p = pcall(function()
      local point, rel, relPoint, x, y = e.f:GetPoint(1)
      return { point = point, rel = rel, relPoint = relPoint, x = x, y = y }
    end)
    saved[e.name] = (ok and p) or false
  end

  -- rimette tutto dove stava
  local function RestoreBuffs()
    for name, p in pairs(saved) do
      local f = getglobal(name)
      if f and p and p.point then
        pcall(function()
          f:ClearAllPoints()
          f:SetPoint(p.point, p.rel or UIParent, p.relPoint or p.point, p.x or 0, p.y or 0)
        end)
      end
    end
    saved = {}
    taken = false
  end

  local function PlaceBuffs()
    if DB().buffs == "off" then
      if taken then RestoreBuffs() end
      return
    end
    local list = BuffFrames()
    local n = table.getn(list)
    if n == 0 then return end
    taken = true
    local row, col = 0, 0
    local size = list[1].f:GetWidth()
    if not size or size <= 0 then size = 30 end
    local pre = list[1].pre
    for _, e in ipairs(list) do
      Remember(e)
      -- buff e malus su righe diverse, come fa il gioco
      if e.pre ~= pre then
        pre = e.pre
        if col > 0 then row = row + 1 col = 0 end
      end
      pcall(function()
        e.f:ClearAllPoints()
        e.f:SetPoint("TOPRIGHT", mini, "BOTTOMRIGHT",
                     -col * (size + GAP), -6 - row * (size + GAP))
      end)
      col = col + 1
      if col >= PER_ROW then col = 0 row = row + 1 end
    end
  end

  local buffTick, buffAcc = CreateFrame("Frame"), 0
  buffTick:SetScript("OnUpdate", function(a, b)
    buffAcc = buffAcc + (b or arg1 or 0)
    if buffAcc < 0.5 then return end
    buffAcc = 0
    if DB().buffs ~= "off" then PlaceBuffs() end
  end)

  -- /gf buff: sotto la finestra, oppure lasciali al gioco
  local function BuffToggle(what)
    local db = DB()
    if what == "off" or what == "gioco" then
      db.buffs = "off"
      RestoreBuffs()
      Print("buff e malus: lasciati dove li mette il gioco. |cffaaaaaaRicarica (Ctrl+Shift+R) per rimetterli a posto del tutto.|r")
      return
    end
    db.buffs = "sotto"
    PlaceBuffs()
    local n = table.getn(BuffFrames())
    Print("buff e malus: sotto la finestra di Grafite (" .. n .. " riquadri). |cffaaaaaa/gf buff off per lasciarli al gioco.|r")
  end

  G.PlaceBuffs = PlaceBuffs
  G.BuffToggle = BuffToggle
end

G.mini = mini G.small = small
