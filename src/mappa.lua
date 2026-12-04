
---------------------------------------------------------------------------
-- Segnalini di una zona (condivisi tra mappa grande e minimappa)
---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Ogni file e' un chunk a se': quello che viene da un altro file passa
-- per la tabella Grafite. Vedi CLAUDE.md, "Struttura".
---------------------------------------------------------------------------
local G = Grafite
local Fade = G.Fade   -- registra il riquadro per la trasparenza
local S = G.S   -- stato condiviso e mutabile: vedi CLAUDE.md

local Arg, AtlasEntries, Backdrop, Button, Clamp, Compass = G.Arg, G.AtlasEntries, G.Backdrop, G.Button, G.Clamp, G.Compass
local Ctrl, DB, Dist, DungeonInfo, DungeonName, Facing = G.Ctrl, G.DB, G.Dist, G.DungeonInfo, G.DungeonName, G.Facing
local FollowQuest, Here, Img, IsGray, MapFile, MapOpen = G.FollowQuest, G.Here, G.Img, G.IsGray, G.MapFile, G.MapOpen
local MiningSkill, Mod, P, Print, QuestBoard, ResolveTarget = G.MiningSkill, G.Mod, G.P, G.Print, G.QuestBoard, G.ResolveTarget
local Round, SERVICES, SetTargetPoint, Shift, Solid, SpriteCoords = G.Round, G.SERVICES, G.SetTargetPoint, G.Shift, G.Solid, G.SpriteCoords
local NodeDesc = G.NodeDesc
local DATI = G.DATI   -- il database del mondo: vedi database.lua
local StripColors, VeinInfo, X, ZoneOrder, ZonePoints, arrow = G.StripColors, G.VeinInfo, G.X, G.ZoneOrder, G.ZonePoints, G.arrow
local ATLAS = G.ATLAS   -- mappe dei dungeon, dentro Grafite dalla 0.4.0

local QuestColor
do
local QCOLORS = {
  { 1.00, 0.35, 0.35 }, { 0.35, 0.85, 1.00 }, { 0.55, 1.00, 0.35 }, { 1.00, 0.85, 0.25 },
  { 0.85, 0.45, 1.00 }, { 1.00, 0.60, 0.20 }, { 0.30, 1.00, 0.80 }, { 1.00, 0.50, 0.75 },
  { 0.65, 0.75, 1.00 }, { 0.85, 1.00, 0.55 },
}
QuestColor = function(title)
  local sum = 0
  for i = 1, string.len(title or "") do sum = sum + string.byte(title, i) * i end
  local c = QCOLORS[Mod(sum, table.getn(QCOLORS)) + 1]
  return c[1], c[2], c[3]
end

end

-- icone dei filoni (img\tracking\mines\Copper, ...): sono quelle di pfQuest
local function VeinIcon(name)
  local rel = name and DATI and DATI.icone and DATI.icone[name]
  if rel then return Img(rel) end
  return nil
end

local pinCache = {}

-- lato della casella con cui si raggruppano i segnalini di una quest,
-- in centesimi di zona: 2.5 sono 250 iarde nel Barrens e 87 a Elwynn.
-- Nel Barrens porta 331 punti di comparsa a un centinaio di segnalini.
local CLUSTER = 2.5

-- descrittori dei segnalini, in ordine di priorita' (i primi vincono il limite)
local function PinData(zone)
  local c = pinCache[zone]
  if c and GetTime() - c.t < 1.5 then return c.list end
  local list = {}
  local db = DB()
  local layers = db.layers
  local data = ZonePoints(zone)
  local board = QuestBoard()
  local byTitle = board.byTitle
  local skill = MiningSkill()
  local level = UnitLevel("player") or 1

  if S.resolved and S.resolved.x and S.resolved.zone == zone then
    table.insert(list, { x = S.resolved.x, y = S.resolved.y, size = 22, tex = Img("node"), r = 1, g = 0.2, b = 1, level = 9,
      tipTitle = "Freccia: " .. (S.resolved.label or ""), tipText = S.resolved.sub, isTarget = true })
  end

  if layers.punti then
    for i, n in ipairs(db.notes) do
      if n.zone == zone then
        table.insert(list, { x = n.x, y = n.y, size = 16, tex = Img("fav"), level = 8, note = i,
          tipTitle = n.name, tipText = "Punto personale", label = layers.nomi ~= false and n.name or nil })
      end
    end
  end

  -- Un mostro comune ha anche centocinquanta punti di comparsa: tutti
  -- segnalini non si possono disegnare (il limite e' MAX_PINS, e gli altri
  -- strati resterebbero fuori). I punti dello stesso obiettivo che cadono
  -- nella stessa casella di CLUSTER per cento della zona diventano un
  -- segnalino solo, piu' grande, col numero di punti che rappresenta.
  -- I dati restano interi: freccia e percorso usano i nodi, non questi.
  if layers.quest then
    for pass = 1, 2 do
      local cells, order, nc = {}, {}, 0
      for _, p in ipairs(data.quests) do
        local q = byTitle[p.title] or nil
        local title = q and q.title or p.title
        local kind = p.kind or "objective"
        if not db.untracked[title] and
           ((pass == 1 and kind == "turnin") or (pass == 2 and kind == "objective")) then
          -- la casella raggruppa per quest, non per mostro: tre specie di
          -- struzzo nello stesso prato sono un segnalino solo
          local key = title .. ":" .. math.floor(p.x / CLUSTER) .. ":" .. math.floor(p.y / CLUSTER)
          local cell = cells[key]
          if not cell then
            cell = { x = 0, y = 0, n = 0, p = p, title = title, q = q }
            cells[key] = cell
            nc = nc + 1
            order[nc] = cell
          end
          cell.x, cell.y, cell.n = cell.x + p.x, cell.y + p.y, cell.n + 1
        end
      end
      for _, cell in ipairs(order) do
        local p, title = cell.p, cell.title
        local x, y = cell.x / cell.n, cell.y / cell.n
        local quest = cell.q and title or nil
        if pass == 1 then
          table.insert(list, { x = x, y = y, size = 18, tex = Img("complete"), level = 7,
            tipTitle = title, node = p, quest = quest, questPin = true })
        else
          local r, g, b = QuestColor(title)
          local many = cell.n > 1
          table.insert(list, { x = x, y = y, size = many and 14 or 10,
            tex = Img(many and "cluster_mob" or "node"), r = r, g = g, b = b, level = many and 6 or 5,
            tipTitle = title, node = p, count = many and cell.n or nil,
            quest = quest, questPin = true, label = many and p.spawn or nil })
        end
      end
    end
  end

  if layers.nuove then
    for _, p in ipairs(data.quests) do
      if p.kind == "giver" then
        local tooLow = db.hideGray and IsGray(p.qlvl)
        local tooHigh = tonumber(p.qmin) and tonumber(p.qmin) > level
        if not tooLow and not tooHigh then
          table.insert(list, { x = p.x, y = p.y, size = 16, tex = Img("available"), level = 6,
            tipTitle = (p.qlvl and ("[" .. p.qlvl .. "] ") or "") .. p.title, node = p, questPin = true })
        end
      end
    end
  end

  if layers.servizi then
    for _, s in ipairs(data.services) do
      local info = SERVICES[s.kind]
      -- icone dei servizi (img\tracking\flight, vendor, ...)
      table.insert(list, { x = s.x, y = s.y, size = 16, tex = Img("tracking\\" .. s.kind), level = 4,
        tipTitle = s.name, tipText = info.label })
    end
  end

  if layers.filoni then
    for _, f in ipairs(data.filoni) do
      local info = VeinInfo(f.name)
      local ok = not skill or info.req <= skill
      local icon = VeinIcon(f.name)
      table.insert(list, { x = f.x, y = f.y, size = icon and 16 or 12, tex = icon or Img("node"),
        r = not icon and info.r or nil, g = not icon and info.g or nil, b = not icon and info.b or nil,
        a = ok and 1 or 0.4, level = 3, tipTitle = f.name,
        tipText = "Registrato da Filoni" .. (f.count and (", visto " .. f.count .. " volte") or "") ..
          (ok and "" or "\n|cffff5555serve Mining " .. info.req .. "|r") })
    end
  end

  if layers.miniere then
    for _, m in ipairs(data.mines) do
      if not skill or m.req <= skill then
        local info = VeinInfo(m.name)
        local icon = VeinIcon(m.name)
        table.insert(list, { x = m.x, y = m.y, size = icon and 13 or 7, tex = icon or Img("node"),
          r = not icon and info.r or nil, g = not icon and info.g or nil, b = not icon and info.b or nil,
          a = icon and 0.8 or 0.55, level = 2, tipTitle = m.name, tipText = "Punto possibile (database), Mining " .. m.req })
      end
    end
  end

  pinCache[zone] = { t = GetTime(), list = list }
  return list
end

local function InvalidatePins() pinCache = {} end

---------------------------------------------------------------------------
-- Vista mappa (usata dalla mappa grande e dalla minimappa)
---------------------------------------------------------------------------
local MAP_W, MAP_H = 1002, 668
local ZOOMS = { 1, 1.41, 2, 2.83, 4, 5.66, 8 }
local MAX_PINS = 400
local MM_YARDS = {
  [0] = { [0] = 300, [1] = 240, [2] = 180, [3] = 120, [4] = 80, [5] = 50 },
  [1] = { [0] = 466 + 2 / 3, [1] = 400, [2] = 333 + 1 / 3, [3] = 266 + 2 / 6, [4] = 200, [5] = 133 + 1 / 3 },
}

local PinClick -- definita dopo

local function NewView(parent, mini)
  local v = { mini = mini, cx = 0.5, cy = 0.5, k = 1, dirty = true, pins = {}, pinCount = 0, tiles = {}, party = {} }
  local f = CreateFrame("Frame", nil, parent)
  v.frame = f
  f:EnableMouse(true)
  if f.EnableMouseWheel then f:EnableMouseWheel(true) end
  local bg = f:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints(f)
  Solid(bg, 0.05, 0.05, 0.06, 1)
  v.noMap = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  v.noMap:SetPoint("CENTER", f, "CENTER", 0, 0)
  v.noMap:SetText("Mappa non disponibile qui")
  v.noMap:Hide()
  for i = 1, 12 do
    local t = f:CreateTexture(nil, "ARTWORK")
    t:Hide()
    v.tiles[i] = t
  end
  v.pinLayer = CreateFrame("Frame", nil, f)
  v.pinLayer:SetAllPoints(f)
  v.pinLayer:SetFrameLevel(f:GetFrameLevel() + 6)
  -- "Tu sei qui" sta su un riquadro suo, sopra i segnalini: prima stava
  -- sullo stesso livello delle quest e i segnalini ci finivano sopra.
  v.meLayer = CreateFrame("Frame", nil, f)
  v.meLayer:SetAllPoints(f)
  v.meLayer:SetFrameLevel(f:GetFrameLevel() + 8)
  v.player = v.meLayer:CreateTexture(nil, "OVERLAY")
  v.player:SetWidth(30)
  v.player:SetHeight(22)
  v.player:Hide()
  -- Il ripiego, quando non si sa da che parte guarda il giocatore: una croce
  -- celeste bordata di nero. Era un quadratino bianco di 8 pixel e sulla
  -- mappa non si distingueva (0.9.2).
  v.dot = {}
  local function Bar(bw, bh, r, g, b, a)
    local t = v.meLayer:CreateTexture(nil, "OVERLAY")
    t:SetWidth(bw)
    t:SetHeight(bh)
    Solid(t, r, g, b, a)
    t:Hide()
    table.insert(v.dot, t)
  end
  Bar(26, 9, 0, 0, 0, 0.85)
  Bar(9, 26, 0, 0, 0, 0.85)
  Bar(24, 4, 0.2, 1, 1, 1)
  Bar(4, 24, 0.2, 1, 1, 1)
  for i = 1, 4 do
    local p = v.pinLayer:CreateTexture(nil, "OVERLAY")
    p:SetWidth(8)
    p:SetHeight(8)
    p:Hide()
    v.party[i] = p
  end
  return v
end

local function ViewSize(v)
  local w, h = v.frame:GetWidth() or 0, v.frame:GetHeight() or 0
  if w < 10 then w = 10 end
  if h < 10 then h = 10 end
  return w, h
end

local function ToView(v, x, y)
  local w, h = ViewSize(v)
  return w / 2 + (x / 100 - v.cx) * MAP_W * v.k, h / 2 + (y / 100 - v.cy) * MAP_H * v.k
end

local function FromView(v, vx, vy)
  local w, h = ViewSize(v)
  return ((vx - w / 2) / (MAP_W * v.k) + v.cx) * 100, ((vy - h / 2) / (MAP_H * v.k) + v.cy) * 100
end

local function CursorIn(v)
  if not GetCursorPosition then return nil end
  local cx, cy = GetCursorPosition()
  local s = v.frame:GetEffectiveScale()
  cx, cy = cx / s, cy / s
  local left, top = v.frame:GetLeft(), v.frame:GetTop()
  if not left or not top then return nil end
  local vx, vy = cx - left, top - cy
  local w, h = ViewSize(v)
  if vx < 0 or vy < 0 or vx > w or vy > h then return nil end
  return vx, vy
end

local function ClampCenter(v)
  local w, h = ViewSize(v)
  local halfX = w / (2 * v.k) / MAP_W
  local halfY = h / (2 * v.k) / MAP_H
  if halfX >= 0.5 then v.cx = 0.5 else v.cx = Clamp(v.cx, halfX, 1 - halfX) end
  if halfY >= 0.5 then v.cy = 0.5 else v.cy = Clamp(v.cy, halfY, 1 - halfY) end
end

local function DrawTiles(v)
  local file = v.zone and MapFile(v.zone)
  if not file then
    for i = 1, 12 do v.tiles[i]:Hide() end
    v.noMap:Show()
    return
  end
  v.noMap:Hide()
  local w, h = ViewSize(v)
  local k = v.k
  local vx0 = v.cx * MAP_W - w / (2 * k)
  local vx1 = v.cx * MAP_W + w / (2 * k)
  local vy0 = v.cy * MAP_H - h / (2 * k)
  local vy1 = v.cy * MAP_H + h / (2 * k)
  for i = 1, 12 do
    local t = v.tiles[i]
    local col = Mod(i - 1, 4)
    local row = math.floor((i - 1) / 4)
    local x0, y0 = col * 256, row * 256
    local x1, y1 = math.min(x0 + 256, MAP_W), math.min(y0 + 256, MAP_H)
    local a0, a1 = math.max(x0, vx0), math.min(x1, vx1)
    local b0, b1 = math.max(y0, vy0), math.min(y1, vy1)
    if a1 - a0 > 0.5 and b1 - b0 > 0.5 then
      -- la texture si imposta solo quando cambia: rimetterla a ogni disegno la fa lampeggiare
      local path = "Interface\\WorldMap\\" .. file .. "\\" .. file .. i
      if t.path ~= path then t:SetTexture(path) t.path = path end
      t:SetTexCoord((a0 - x0) / 256, (a1 - x0) / 256, (b0 - y0) / 256, (b1 - y0) / 256)
      t:ClearAllPoints()
      t:SetPoint("TOPLEFT", v.frame, "TOPLEFT", (a0 - vx0) * k, -(b0 - vy0) * k)
      t:SetWidth((a1 - a0) * k)
      t:SetHeight((b1 - b0) * k)
      t:Show()
    else
      t:Hide()
    end
  end
end

-- didascalia: tutti i segnalini vicini a quello sotto il mouse
local function PinEnter(v, pin)
  local d = pin.data
  if not d then return end
  GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
  local shown, n = {}, 0
  for i = 1, v.pinCount do
    local o = v.pins[i]
    local od = o.data
    if od and od.tipTitle and math.abs(o.vx - pin.vx) < 7 and math.abs(o.vy - pin.vy) < 7 then
      -- la riga del nodo si scrive adesso: farla per ogni punto a ogni
      -- giro sarebbe lavoro buttato (vedi NodeDesc in percorso.lua)
      local text = od.tipText or (od.node and NodeDesc and NodeDesc(od.node)) or ""
      if od.count then text = text .. " |cffaaaaaa(" .. od.count .. " punti)|r" end
      local key = od.tipTitle .. "|" .. text
      if not shown[key] and n < 6 then
        shown[key] = true
        n = n + 1
        GameTooltip:AddLine(od.tipTitle, 1, 0.82, 0)
        if text ~= "" then GameTooltip:AddLine(text, 1, 1, 1, 1) end
      end
    end
  end
  local zone, px, py = Here()
  local dd, dx, dy = Dist(zone, px, py, v.zone, d.x, d.y)
  if dd then GameTooltip:AddLine(Round(dd) .. " yd " .. Compass(dx, dy), 0.6, 0.85, 1) end
  GameTooltip:AddLine(string.format("%.1f, %.1f", d.x, d.y), 0.6, 0.6, 0.6)
  GameTooltip:AddLine("Clic: freccia qui", 0.5, 1, 0.5)
  if d.quest then GameTooltip:AddLine("Maiusc+clic: segui la quest", 0.5, 1, 0.5) end
  if d.note then GameTooltip:AddLine("Ctrl+clic: cancella il punto", 0.5, 1, 0.5) end
  GameTooltip:Show()
end

local function GetPin(v, i)
  if v.pins[i] then return v.pins[i] end
  local pin = CreateFrame("Button", nil, v.pinLayer)
  pin:SetWidth(12)
  pin:SetHeight(12)
  pin.tex = pin:CreateTexture(nil, "ARTWORK")
  pin.tex:SetAllPoints(pin)
  pin.letter = pin:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  pin.letter:SetPoint("CENTER", pin, "CENTER", 0, 0)
  pin.label = pin:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  pin.label:SetPoint("TOP", pin, "BOTTOM", 0, 1)
  pin:SetScript("OnEnter", function() PinEnter(v, pin) end)
  pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
  pin:SetScript("OnClick", function() if PinClick then PinClick(v, pin) end end)
  v.pins[i] = pin
  return pin
end

local function DrawPins(v)
  v.pinCount = 0
  if v.zone then
    local w, h = ViewSize(v)
    local labels = DB().layers.nomi ~= false and not v.mini
    for _, d in ipairs(PinData(v.zone)) do
      if v.pinCount >= MAX_PINS then break end
      local vx, vy = ToView(v, d.x, d.y)
      local inside = vx >= 0 and vy >= 0 and vx <= w and vy <= h
      -- Dentro il cerchio della minimappa i segnalini si disegnano: fino alla
      -- Fase 3 li faceva pfQuest e Grafite li saltava per non raddoppiarli.
      -- pinLayer sta sopra Minimap (livello +6 contro +2), quindi si vedono.
      if inside then
        v.pinCount = v.pinCount + 1
        local pin = GetPin(v, v.pinCount)
        local size = v.mini and math.max(6, d.size * 0.75) or d.size
        pin.data = d
        pin.vx, pin.vy = vx, vy
        pin:SetWidth(size)
        pin:SetHeight(size)
        pin:ClearAllPoints()
        pin:SetPoint("CENTER", v.frame, "TOPLEFT", vx, -vy)
        if pin.texPath ~= d.tex then pin.tex:SetTexture(d.tex) pin.texPath = d.tex end
        pin.tex:SetTexCoord(0, 1, 0, 1)
        pin.tex:SetVertexColor(d.r or 1, d.g or 1, d.b or 1)
        pin.tex:SetAlpha(d.a or 1)
        pin.letter:SetText(v.mini and "" or (d.letter or ""))
        pin.label:SetText(labels and d.label or "")
        pin:SetFrameLevel(v.pinLayer:GetFrameLevel() + (d.level or 1))
        pin:Show()
      end
    end
  end
  for i = v.pinCount + 1, table.getn(v.pins) do
    v.pins[i]:Hide()
    v.pins[i].data = nil
  end
end

-- La croce "tu sei qui": quattro barre da mettere nello stesso punto.
local function ShowDot(v, vx, vy)
  for i = 1, table.getn(v.dot) do
    local t = v.dot[i]
    t:ClearAllPoints()
    t:SetPoint("CENTER", v.frame, "TOPLEFT", vx, -vy)
    t:Show()
  end
end

local function HideDot(v)
  for i = 1, table.getn(v.dot) do v.dot[i]:Hide() end
end

local function ClassColor(unit)
  local _, class = UnitClass(unit)
  local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  if c then return c.r, c.g, c.b end
  return 0.4, 0.7, 1
end

local function DrawDynamic(v)
  if v.dungeon then return end
  local zone, px, py = Here()
  local w, h = ViewSize(v)
  -- giocatore (sulla minimappa c'e' gia' la freccia della minimappa)
  if zone and zone == v.zone and not (v.mini and v.docked) then
    local vx, vy = ToView(v, px, py)
    if vx >= 0 and vy >= 0 and vx <= w and vy <= h then
      local f = Facing()
      if f then
        if not v.player.set then v.player:SetTexture(Img("arrow")) v.player.set = true end
        local l, r, t, b = SpriteCoords(f)
        v.player:SetTexCoord(l, r, t, b)
        v.player:ClearAllPoints()
        v.player:SetPoint("CENTER", v.frame, "TOPLEFT", vx, -vy)
        v.player:Show()
        HideDot(v)
      else
        ShowDot(v, vx, vy)
        v.player:Hide()
      end
    else
      v.player:Hide()
      HideDot(v)
    end
  else
    v.player:Hide()
    HideDot(v)
  end
  -- gruppo
  local showParty = DB().layers.gruppo and zone and zone == v.zone and not MapOpen()
  for i = 1, 4 do
    local t = v.party[i]
    local unit = "party" .. i
    local shown = false
    if showParty and UnitExists and UnitExists(unit) then
      local x, y = GetPlayerMapPosition(unit)
      if x and y and (x > 0 or y > 0) then
        local vx, vy = ToView(v, x * 100, y * 100)
        local ok = vx >= 0 and vy >= 0 and vx <= w and vy <= h
        if ok and v.mini and v.mmRadius then
          local ex, ey = vx - w / 2, vy - h / 2
          if ex * ex + ey * ey < v.mmRadius * v.mmRadius then ok = false end
        end
        if ok then
          if not t.set then Solid(t, 1, 1, 1, 1) t.set = true end
          t:SetVertexColor(ClassColor(unit))
          t:ClearAllPoints()
          t:SetPoint("CENTER", v.frame, "TOPLEFT", vx, -vy)
          t:Show()
          shown = true
        end
      end
    end
    if not shown then t:Hide() end
  end
end

local RenderView
do
-- mappa di un dungeon (immagine in Images/Maps): niente posizione dentro le istanze nella 1.12
local function HideZoneLayers(v)
  for i = 1, 12 do v.tiles[i]:Hide() end
  for i = 1, table.getn(v.pins) do v.pins[i]:Hide() v.pins[i].data = nil end
  v.pinCount = 0
  v.player:Hide()
  HideDot(v)
  for i = 1, 4 do v.party[i]:Hide() end
end

local function DrawDungeon(v)
  HideZoneLayers(v)
  if not v.dmap then
    v.dmap = v.frame:CreateTexture(nil, "ARTWORK")
  end
  local entries = AtlasEntries(v.dungeon)
  local e = entries[Clamp(v.dindex or 1, 1, math.max(1, table.getn(entries)))]
  if not e then
    v.dmap:Hide()
    if v.legend then v.legend:Hide() end
    v.noMap:SetText("Mappa di " .. (v.dungeon or "?") .. " non disponibile")
    v.noMap:Show()
    v.dirty = false
    return
  end
  v.noMap:Hide()
  local w, h = ViewSize(v)
  local lw = (not v.mini and w > 430) and 220 or 0
  local size = math.min(w - lw - 6, h - 6)
  local dpath = "Interface\\AddOns\\Grafite\\Images\\Maps\\" .. e.key
  if v.dmap.path ~= dpath then v.dmap:SetTexture(dpath) v.dmap.path = dpath end
  v.dmap:SetTexCoord(0, 1, 0, 1)
  v.dmap:SetAlpha(v.mini and 0.75 or 1)
  v.dmap:ClearAllPoints()
  v.dmap:SetPoint("TOPLEFT", v.frame, "TOPLEFT", (w - lw - size) / 2, -(h - size) / 2)
  v.dmap:SetWidth(size)
  v.dmap:SetHeight(size)
  v.dmap:Show()
  if lw > 0 then
    if not v.legend then
      v.legend = v.pinLayer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      v.legend:SetJustifyH("LEFT")
      v.legend:SetJustifyV("TOP")
    end
    local db = DB()
    local killed = (db.run.zone == v.dungeon) and db.run.killed or {}
    local info = DungeonInfo(v.dungeon)
    local lines = { "|cffffd200" .. e.name .. "|r" }
    for _, line in ipairs(ATLAS[e.key]) do
      if type(line) == "table" and line[1] and line[1] ~= "" and table.getn(lines) < 34 then
        local t = line[1]
        local boss = line[2] == 2 and line[3] and info and info.idset[line[3]]
        if boss and killed[boss.name] then t = "|cff777777" .. StripColors(t) .. " (ucciso)|r" end
        table.insert(lines, t)
      end
    end
    if table.getn(entries) > 1 then
      table.insert(lines, " ")
      table.insert(lines, "|cff88aaffMappa " .. (v.dindex or 1) .. " di " .. table.getn(entries) .. ": < Mappa / Mappa > per le altre|r")
    end
    v.legend:SetText(table.concat(lines, "\n"))
    v.legend:ClearAllPoints()
    v.legend:SetPoint("TOPLEFT", v.frame, "TOPRIGHT", -lw, -4)
    v.legend:SetWidth(lw - 6)
    v.legend:Show()
  elseif v.legend then
    v.legend:Hide()
  end
  v.dirty = false
end

-- percorso: puntini tra il giocatore e gli obiettivi nell'ordine piu' corto
local function DrawRoute(v)
  if not v.route then v.route = {} end
  local n = 0
  local pts = DB().layers.percorso ~= false and v.zone and X.RoutePoints and X.RoutePoints(v.zone)
  if pts then
    local w, h = ViewSize(v)
    -- anche il percorso entra nel cerchio: prima lo disegnava pfQuest
    local r2 = nil
    for i = 1, table.getn(pts) - 1 do
      local ax, ay = ToView(v, pts[i].x, pts[i].y)
      local bx, by = ToView(v, pts[i + 1].x, pts[i + 1].y)
      local dx, dy = bx - ax, by - ay
      local steps = math.floor(math.sqrt(dx * dx + dy * dy) / 9)
      for s = 1, steps do
        if n >= 250 then break end
        local x, y = ax + dx * s / (steps + 1), ay + dy * s / (steps + 1)
        local ok = x >= 0 and y >= 0 and x <= w and y <= h
        if ok and r2 then
          local ex, ey = x - w / 2, y - h / 2
          if ex * ex + ey * ey < r2 then ok = false end
        end
        if ok then
          n = n + 1
          local dot = v.route[n]
          if not dot then
            dot = v.pinLayer:CreateTexture(nil, "ARTWORK")
            dot:SetWidth(4)
            dot:SetHeight(4)
            Solid(dot, 1, 0.85, 0.2, 0.9)
            v.route[n] = dot
          end
          dot:ClearAllPoints()
          dot:SetPoint("CENTER", v.frame, "TOPLEFT", x, -y)
          dot:Show()
        end
      end
    end
  end
  for i = n + 1, table.getn(v.route) do v.route[i]:Hide() end
end

RenderView = function(v)
  if v.dungeon then
    if v.route then for i = 1, table.getn(v.route) do v.route[i]:Hide() end end
    DrawDungeon(v)
    return
  end
  if v.dmap then v.dmap:Hide() end
  if v.legend then v.legend:Hide() end
  v.noMap:SetText("Mappa non disponibile qui")
  if not v.mini then ClampCenter(v) end
  DrawTiles(v)
  DrawPins(v)
  DrawRoute(v)
  DrawDynamic(v)
  v.dirty = false
end

end

local function SetViewZone(v, zone)
  if zone ~= v.zone then
    v.zone = zone
    v.cx, v.cy = 0.5, 0.5
  end
  v.dirty = true
end

---------------------------------------------------------------------------
-- Mappa grande
---------------------------------------------------------------------------
local win = CreateFrame("Frame", nil, UIParent)
win:SetWidth(620)
win:SetHeight(460)
win:SetMovable(true)
if win.SetResizable then win:SetResizable(true) end
if win.SetMinResize then win:SetMinResize(600, 320) end
win:EnableMouse(true)
win:RegisterForDrag("LeftButton")
win:SetFrameStrata("MEDIUM")
win:SetClampedToScreen(true)
Backdrop(win, 0.94)
Fade(win)
win:Hide()

local winTitle = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
winTitle:SetPoint("TOPLEFT", win, "TOPLEFT", 10, -9)
winTitle:SetText("Grafite")

local big = NewView(win, false)
big.frame:SetPoint("TOPLEFT", win, "TOPLEFT", 6, -30)
big.frame:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -6, 46)

local coordText = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
coordText:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 10, 30)
coordText:SetJustifyH("LEFT")

do
local hintText = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
hintText:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -20, 30)
hintText:SetJustifyH("RIGHT")
hintText:SetText("Rotella: zoom - Trascina: sposta - Destro: freccia - Maiusc+destro: salva punto")
end

local function BigScale()
  local w, h = ViewSize(big)
  local fit = math.min(w / MAP_W, h / MAP_H)
  return fit * ZOOMS[Clamp(DB().zoom, 1, table.getn(ZOOMS))]
end

local function InsideDungeon()
  return DungeonName(GetRealZoneText and GetRealZoneText())
end

local function FollowPlayer()
  local zone, px, py = Here()
  local inside = InsideDungeon()
  if inside then
    if big.dungeon ~= inside then big.dindex = 1 end
    big.dungeon = inside
  else
    big.dungeon = nil
  end
  if zone then
    SetViewZone(big, zone)
    big.cx, big.cy = px / 100, py / 100
  end
  DB().follow = true
  big.dirty = true
end

local function MapTitle()
  if big.dungeon then
    -- per raid e campi di battaglia big.dungeon e' la chiave della mappa
    local inst = X.InstanceInfo and X.InstanceInfo(big.dungeon)
    return "Grafite - " .. ((inst and inst.name) or big.dungeon)
  end
  return "Grafite - " .. (big.zone or "?") .. (X.ZoneLevelText and X.ZoneLevelText(big.zone) or "")
end

G.ShowDungeonMap = function(dname)
  if not dname then return end
  DB().follow = false
  if big.dungeon ~= dname then big.dindex = 1 end
  big.dungeon = dname
  big.dirty = true
  winTitle:SetText(MapTitle())
  win:Show()
end

local function ShowZone(zone)
  if not zone then return end
  big.dungeon = nil
  DB().follow = false
  SetViewZone(big, zone)
  winTitle:SetText(MapTitle())
  win:Show()
end

local function SaveNote(zone, x, y, name)
  local db = DB()
  name = (name and name ~= "") and name or string.format("Punto %d", table.getn(db.notes) + 1)
  table.insert(db.notes, { zone = zone, x = x, y = y, name = name })
  InvalidatePins()
  big.dirty = true
  Print(string.format("salvato \"%s\" (%s %.1f, %.1f)", name, zone, x, y))
end

PinClick = function(v, pin)
  local d = pin.data
  if not d then return end
  local db = DB()
  if d.note and Ctrl() then
    local n = db.notes[d.note]
    table.remove(db.notes, d.note)
    InvalidatePins()
    v.dirty = true
    Print("punto cancellato: " .. (n and n.name or "?"))
    return
  end
  if d.quest and Shift() then
    FollowQuest(d.quest)
    Print("freccia su: " .. d.quest)
  else
    SetTargetPoint(v.zone, d.x, d.y, d.tipTitle)
    Print("freccia su: " .. (d.tipTitle or "punto"))
  end
  ResolveTarget()
  InvalidatePins()
  v.dirty = true
end

local drag = nil

big.frame:SetScript("OnMouseWheel", function(a, b)
  local delta = Arg(a, b)
  if type(delta) ~= "number" then return end
  local db = DB()
  local vx, vy = CursorIn(big)
  local mx, my
  if vx then mx, my = FromView(big, vx, vy) end
  local old = db.zoom
  if delta > 0 then db.zoom = math.min(db.zoom + 1, table.getn(ZOOMS)) else db.zoom = math.max(db.zoom - 1, 1) end
  if db.zoom == old then return end
  big.k = BigScale()
  if mx and not db.follow then
    local w, h = ViewSize(big)
    big.cx = mx / 100 - (vx - w / 2) / (MAP_W * big.k)
    big.cy = my / 100 - (vy - h / 2) / (MAP_H * big.k)
  end
  big.dirty = true
end)

big.frame:SetScript("OnMouseDown", function(a, b)
  local button = (type(b) == "string" and b) or arg1
  local vx, vy = CursorIn(big)
  if button == "RightButton" then
    if vx and big.zone then
      local x, y = FromView(big, vx, vy)
      if x >= 0 and x <= 100 and y >= 0 and y <= 100 then
        if Shift() then
          SaveNote(big.zone, x, y)
        else
          SetTargetPoint(big.zone, x, y, string.format("Punto %.1f, %.1f", x, y))
          Print(string.format("freccia su %.1f, %.1f (%s)", x, y, big.zone))
          ResolveTarget()
          InvalidatePins()
        end
        big.dirty = true
      end
    end
    return
  end
  if vx then drag = { vx = vx, vy = vy, cx = big.cx, cy = big.cy, moved = false } end
end)

big.frame:SetScript("OnMouseUp", function() drag = nil end)

local function UpdateDrag()
  if not drag then return end
  if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then drag = nil return end
  local vx, vy = CursorIn(big)
  if not vx then return end
  local dx, dy = vx - drag.vx, vy - drag.vy
  if not drag.moved and math.abs(dx) + math.abs(dy) < 4 then return end
  drag.moved = true
  DB().follow = false
  big.cx = drag.cx - dx / (MAP_W * big.k)
  big.cy = drag.cy - dy / (MAP_H * big.k)
  big.dirty = true
end

win:SetScript("OnDragStart", function() win:StartMoving() end)
win:SetScript("OnDragStop", function()
  win:StopMovingOrSizing()
  DB().winPos = { x = win:GetLeft(), y = win:GetTop(), w = win:GetWidth(), h = win:GetHeight() }
  big.dirty = true
end)

do
local closeBtn = Button(win, "Chiudi", 52, { "Chiudi la mappa" })
closeBtn:SetPoint("TOPRIGHT", win, "TOPRIGHT", -6, -6)
closeBtn:SetScript("OnClick", function() win:Hide() end)

local hereBtn = Button(win, "Su di me", 62, { "Torna alla tua posizione", "La mappa ti segue mentre ti muovi." })
hereBtn:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
hereBtn:SetScript("OnClick", function() FollowPlayer() winTitle:SetText(MapTitle()) end)

local zoomIn = Button(win, "Zoom +", 54, { "Ingrandisci", "Anche con la rotella del mouse." })
zoomIn:SetPoint("RIGHT", hereBtn, "LEFT", -8, 0)
zoomIn:SetScript("OnClick", function() DB().zoom = math.min(DB().zoom + 1, table.getn(ZOOMS)) big.dirty = true end)

local zoomOut = Button(win, "Zoom -", 54, { "Rimpicciolisci", "Anche con la rotella del mouse." })
zoomOut:SetPoint("RIGHT", zoomIn, "LEFT", -3, 0)
zoomOut:SetScript("OnClick", function() DB().zoom = math.max(DB().zoom - 1, 1) big.dirty = true end)
G.zoomIn, G.zoomOut = zoomIn, zoomOut   -- dentro il do-block: esportati qui

local function StepZone(step)
  if big.dungeon then
    local n = table.getn(AtlasEntries(big.dungeon))
    if n > 0 then
      big.dindex = Mod((big.dindex or 1) - 1 + step, n) + 1
      big.dirty = true
    end
    return
  end
  local order = ZoneOrder()
  local n = table.getn(order)
  if n == 0 then return end
  local cur = 1
  for i, e in ipairs(order) do if e.name == big.zone then cur = i break end end
  cur = Mod(cur - 1 + step, n) + 1
  ShowZone(order[cur].name)
end

local nextBtn = Button(win, "Zona >", 54, { "Zona successiva", "Sfoglia le zone dei due continenti.", "Su una mappa di dungeon: passa alla mappa successiva (ali, ingresso)." })
nextBtn:SetPoint("RIGHT", zoomOut, "LEFT", -8, 0)
nextBtn:SetScript("OnClick", function() StepZone(1) end)

local prevBtn = Button(win, "< Zona", 54, { "Zona precedente", "Sfoglia le zone dei due continenti.", "Su una mappa di dungeon: passa alla mappa precedente (ali, ingresso)." })
prevBtn:SetPoint("RIGHT", nextBtn, "LEFT", -3, 0)
prevBtn:SetScript("OnClick", function() StepZone(-1) end)

end

local LAYER_INFO = {
  { "quest", "Quest", "Obiettivi e consegne delle quest che segui" },
  { "nuove", "Nuove", "Dove prendere nuove quest (senza le grigie)" },
  { "nomi", "Nomi", "Nomi di mostri e punti accanto alle icone" },
  { "filoni", "Filoni", "Filoni registrati da Filoni" },
  { "miniere", "Miniere", "Punti possibili dei filoni dal database (per il tuo Mining)" },
  { "servizi", "Servizi", "Volo, locanda, riparazioni, mercante, posta, banca..." },
  { "punti", "Punti", "I tuoi punti salvati (Maiusc+clic destro sulla mappa)" },
  { "gruppo", "Gruppo", "Membri del gruppo" },
  { "percorso", "Percorso", "Puntini gialli: l'ordine piu' corto per passare dagli obiettivi delle quest" },
}

local layerBtns = {}
local function RefreshLayerButtons()
  local db = DB()
  for _, e in ipairs(LAYER_INFO) do
    local b = layerBtns[e[1]]
    local on = db.layers[e[1]] ~= false
    b.label:SetText((on and "|cff55ff55" or "|cff666666") .. e[2] .. "|r")
  end
end
do
local prevLayer
for _, e in ipairs(LAYER_INFO) do
  local key = e[1]
  local b = Button(win, e[2], 62, { e[2], e[3], "Clic: mostra / nascondi" })
  if prevLayer then b:SetPoint("LEFT", prevLayer, "RIGHT", 3, 0)
  else b:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 8, 7) end
  b:SetScript("OnClick", function()
    local db = DB()
    db.layers[key] = not (db.layers[key] ~= false)
    RefreshLayerButtons()
    InvalidatePins()
    big.dirty = true
  end)
  layerBtns[key] = b
  prevLayer = b
end
end

do
local grip = CreateFrame("Button", nil, win)
grip:SetWidth(12)
grip:SetHeight(12)
grip:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -3, 3)
local gripTex = grip:CreateTexture(nil, "OVERLAY")
gripTex:SetAllPoints(grip)
Solid(gripTex, 0.8, 0.8, 0.8, 0.5)
grip:SetScript("OnMouseDown", function() if win.StartSizing then win:StartSizing("BOTTOMRIGHT") end end)
grip:SetScript("OnMouseUp", function()
  win:StopMovingOrSizing()
  if win:GetWidth() < 600 then win:SetWidth(600) end
  if win:GetHeight() < 320 then win:SetHeight(320) end
  DB().winPos = { x = win:GetLeft(), y = win:GetTop(), w = win:GetWidth(), h = win:GetHeight() }
  big.dirty = true
end)

end

local function PlaceWin()
  win:ClearAllPoints()
  local p = DB().winPos
  if p and p.x and p.y then
    win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p.x, p.y)
    if p.w and p.h then win:SetWidth(math.max(600, p.w)) win:SetHeight(math.max(320, p.h)) end
  else
    win:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  end
end

local function ToggleMap()
  if win:IsShown() then
    win:Hide()
  else
    if DB().follow or not big.zone or InsideDungeon() then FollowPlayer() end
    winTitle:SetText(MapTitle())
    RefreshLayerButtons()
    win:Show()
    big.dirty = true
  end
end

P.map:SetScript("OnClick", function() ToggleMap() end)

local function UpdateCoords()
  local zone, px, py = Here()
  local s = ""
  if zone and zone == big.zone then s = string.format("Tu: %.1f, %.1f", px, py) end
  local vx, vy = CursorIn(big)
  if vx then
    local x, y = FromView(big, vx, vy)
    if x >= 0 and x <= 100 and y >= 0 and y <= 100 then
      s = s .. string.format("    Cursore: %.1f, %.1f", x, y)
    end
  end
  coordText:SetText(s)
end

---------------------------------------------------------------------------
-- Esportati per i file successivi
---------------------------------------------------------------------------
G.BigScale = BigScale G.CursorIn = CursorIn G.DrawDynamic = DrawDynamic G.FromView = FromView
G.InsideDungeon = InsideDungeon G.InvalidatePins = InvalidatePins G.PinData = PinData G.MAP_W = MAP_W G.MM_YARDS = MM_YARDS
G.MapTitle = MapTitle G.NewView = NewView G.PlaceWin = PlaceWin G.RenderView = RenderView
G.SaveNote = SaveNote G.SetViewZone = SetViewZone G.ToggleMap = ToggleMap G.UpdateCoords = UpdateCoords
G.UpdateDrag = UpdateDrag G.big = big G.win = win G.winTitle = winTitle
