---------------------------------------------------------------------------
-- Atlante: una finestra a se' per guardare con calma mappe, boss e bottino.
-- Prende il posto delle finestre di Atlas e AtlasLoot, che prima si aprivano
-- dai loro pulsanti sulla minimappa. Non tocca ne' la minimappa ne' il
-- pannello delle quest: e' una finestra in piu', che si apre e si chiude.
---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Ogni file e' un chunk a se': quello che viene da un altro file passa
-- per la tabella Grafite. Vedi CLAUDE.md, "Struttura".
---------------------------------------------------------------------------
local G = Grafite

local ATLAS, Backdrop, Button, Clamp, DB = G.ATLAS, G.Backdrop, G.Button, G.Clamp, G.DB
local Fade, Print, ShowTip, StripColors, X = G.Fade, G.Print, G.ShowTip, G.StripColors, G.X

local W, H = 760, 436
local LIST_W, MAP_SIZE, SIDE_W = 180, 356, 192
local ROW_H = 14
local TOP = 56                 -- sotto titolo e pulsanti
local ROWS = math.floor((H - TOP - 12) / ROW_H)

-- mappa dell'ingresso, dove Atlas la tiene con un'altra chiave
local ENT = {
  SMArmory = "SMEnt", SMCathedral = "SMEnt", SMGraveyard = "SMEnt", SMLibrary = "SMEnt",
  DireMaulEast = "DireMaulEnt", DireMaulNorth = "DireMaulEnt", DireMaulWest = "DireMaulEnt",
  BlackrockSpireLower = "BlackrockMountainEnt", BlackrockSpireUpper = "BlackrockMountainEnt",
  BlackrockDepths = "BlackrockMountainEnt",
}

local A = { kind = "dungeon", view = "boss", list = {}, rows = {}, side = {}, off = 0, soff = 0 }

---------------------------------------------------------------------------
-- La finestra
---------------------------------------------------------------------------
local win = CreateFrame("Frame", nil, UIParent)
win:SetWidth(W)
win:SetHeight(H)
win:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
win:SetMovable(true)
win:EnableMouse(true)
win:RegisterForDrag("LeftButton")
win:SetFrameStrata("DIALOG")
win:SetClampedToScreen(true)
Backdrop(win, 0.92)
Fade(win)
win:Hide()
win:SetScript("OnDragStart", function() win:StartMoving() end)
win:SetScript("OnDragStop", function()
  win:StopMovingOrSizing()
  DB().atlantePos = { x = win:GetLeft(), y = win:GetTop() }
end)

local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("TOPLEFT", win, "TOPLEFT", 10, -8)
title:SetJustifyH("LEFT")
title:SetText("Atlante")

local close = Button(win, "Chiudi", 52, { "Chiude l'Atlante", "Anche /gf atlante." })
close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -8, -6)
close:SetScript("OnClick", function() win:Hide() end)

---------------------------------------------------------------------------
-- Righe: un pulsante con scritta a sinistra e a destra
---------------------------------------------------------------------------
local function NewRow(parent, w)
  local r = CreateFrame("Button", nil, parent)
  r:SetWidth(w)
  r:SetHeight(ROW_H)
  r:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
  local hl = r:GetHighlightTexture()
  if hl and hl.SetVertexColor then hl:SetVertexColor(0.3, 0.45, 0.7, 0.35) end
  r.left = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  r.left:SetPoint("LEFT", r, "LEFT", 2, 0)
  r.left:SetJustifyH("LEFT")
  r.right = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  r.right:SetPoint("RIGHT", r, "RIGHT", -2, 0)
  r.right:SetJustifyH("RIGHT")
  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetWidth(ROW_H - 2)
  r.icon:SetHeight(ROW_H - 2)
  r.icon:SetPoint("LEFT", r, "LEFT", 1, 0)
  r.icon:Hide()
  r:Hide()
  return r
end

---------------------------------------------------------------------------
-- Colonna di sinistra: le istanze
---------------------------------------------------------------------------
local listF = CreateFrame("Frame", nil, win)
listF:SetWidth(LIST_W)
listF:SetHeight(H - TOP - 10)
listF:SetPoint("TOPLEFT", win, "TOPLEFT", 8, -TOP)
listF:EnableMouse(true)
listF:EnableMouseWheel(true)

local kinds = {}
local function KindButton(label, kind, w, prev)
  local b = Button(win, label, w, { label, "Clic: cambia elenco." })
  if prev then b:SetPoint("LEFT", prev, "RIGHT", 3, 0)
  else b:SetPoint("TOPLEFT", win, "TOPLEFT", 8, -32) end
  b.kind = kind
  b.base = label
  table.insert(kinds, b)
  return b
end
local bD = KindButton("Dungeon", "dungeon", 62, nil)
local bR = KindButton("Raid", "raid", 44, bD)
local bP = KindButton("PvP", "pvp", 40, bR)

---------------------------------------------------------------------------
-- Centro: l'immagine della mappa
---------------------------------------------------------------------------
local mapF = CreateFrame("Frame", nil, win)
mapF:SetWidth(MAP_SIZE)
mapF:SetHeight(MAP_SIZE)
mapF:SetPoint("TOPLEFT", listF, "TOPRIGHT", 8, 0)
local mapTex = mapF:CreateTexture(nil, "ARTWORK")
mapTex:SetAllPoints(mapF)
local mapNote = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
mapNote:SetPoint("TOPLEFT", mapF, "BOTTOMLEFT", 0, -6)
mapNote:SetWidth(MAP_SIZE)
mapNote:SetJustifyH("LEFT")

local entB = Button(win, "Ingresso", 62, { "Mappa dell'ingresso", "Clic: passa dall'interno all'ingresso e viceversa." })
entB:SetPoint("TOPRIGHT", mapF, "BOTTOMRIGHT", 0, -4)
entB:Hide()

---------------------------------------------------------------------------
-- Colonna di destra: boss, poi il bottino di uno di loro
---------------------------------------------------------------------------
local sideF = CreateFrame("Frame", nil, win)
sideF:SetWidth(SIDE_W)
sideF:SetHeight(H - TOP - 10)
sideF:SetPoint("TOPLEFT", mapF, "TOPRIGHT", 8, 0)
sideF:EnableMouse(true)
sideF:EnableMouseWheel(true)

local sideHead = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
sideHead:SetPoint("BOTTOMLEFT", sideF, "TOPLEFT", 2, 2)
sideHead:SetText("Boss")

local backB = Button(win, "< Boss", 52, { "Torna all'elenco" })
backB:SetPoint("BOTTOMRIGHT", sideF, "TOPRIGHT", 0, 0)
backB:Hide()

-- gira fra i boss e le quest dell'istanza; sta dove sta "< Boss", e i due
-- non si vedono mai insieme: "< Boss" c'e' solo col bottino di un boss aperto
local viewB = Button(win, "Quest", 44, { "Quest dell'istanza",
  "Clic: passa dai boss alle quest e viceversa." })
viewB:SetPoint("BOTTOMRIGHT", sideF, "TOPRIGHT", 0, 0)

---------------------------------------------------------------------------
-- Dati: l'elenco di una categoria
---------------------------------------------------------------------------
local function MinLevel(t)
  local _, _, lo = string.find(t.LevelRange or "", "(%d+)")
  return tonumber(lo) or 99
end

-- I dungeon da 5 (piu' le due meta' di Blackrock Spire) presi da ATLAS:
-- cosi' l'Atlante elenca le ali separate come faceva Atlas.
local function DungeonList()
  local out = {}
  for key, t in pairs(ATLAS) do
    if type(t) == "table" and t.PlayerLimit and t.ZoneName
      and (t.PlayerLimit == "5" or key == "BlackrockSpireLower" or key == "BlackrockSpireUpper") then
      table.insert(out, { key = key, name = t.ZoneName[1] or key, levels = t.LevelRange or "", lo = MinLevel(t) })
    end
  end
  table.sort(out, function(a, b)
    if a.lo ~= b.lo then return a.lo < b.lo end
    return a.name < b.name
  end)
  return out
end

local function Lista(kind)
  if kind == "dungeon" then return DungeonList() end
  return (X.InstanceList and X.InstanceList(kind)) or {}
end

---------------------------------------------------------------------------
-- Disegno
---------------------------------------------------------------------------
local Draw   -- definita sotto, serve ai gestori

-- |cff...|Hitem:id:0:0:0|h[Nome]|h|r: il formato che la chat riconosce
local function ItemLink(it)
  local _, _, color = string.find(it.text or "", "^(|cff%x%x%x%x%x%x)")
  return (color or "|cffffffff") .. "|Hitem:" .. (it.id or 0)
         .. ":0:0:0|h[" .. StripColors(it.text or "") .. "]|h|r"
end

-- Oggetti: il bottino dei boss e le ricompense delle quest passano tutti da
-- qui. Il client 1.12 conosce le statistiche solo degli oggetti che ha gia'
-- in memoria (GetItemInfo non nil). Per gli altri SetHyperlink da' un
-- tooltip vuoto e intanto chiede l'oggetto al server, ma quando la risposta
-- arriva il tooltip non si rifa' da solo: fino alla 0.9.6 restava vuoto.
-- Adesso, finche' il mouse e' sopra, si riguarda quattro volte al secondo e
-- appena l'oggetto c'e' si rifa' il tooltip, statistiche comprese.
local function Known(id)
  return id ~= nil and id > 0 and GetItemInfo ~= nil and GetItemInfo(id) ~= nil
end

-- vero se il tooltip e' completo, falso se si aspetta il server
local function ItemTip(r)
  local it = r.data and r.data.item
  if not it then return true end
  local id = (it.id and it.id > 0) and it.id or nil
  GameTooltip:SetOwner(r, "ANCHOR_LEFT")
  local known = Known(id)
  if id and GameTooltip.SetHyperlink then GameTooltip:SetHyperlink("item:" .. id .. ":0:0:0") end
  if not known then
    GameTooltip:ClearLines()
    GameTooltip:AddLine(it.text or "")
    if it.kind and it.kind ~= "" then GameTooltip:AddLine(it.kind, 1, 1, 1) end
    if id then GameTooltip:AddLine("Mai visto in gioco: chiedo le statistiche al server...", 0.6, 0.6, 0.6, 1) end
  end
  if it.chance and it.chance ~= "" then GameTooltip:AddLine("Probabilita': " .. it.chance, 1, 0.82, 0) end
  GameTooltip:AddLine("Maiusc+clic: nella chat", 0.5, 1, 0.5)
  GameTooltip:Show()
  return known or not id
end

local function WaitItem(r)
  r.waitT, r.waitN = 0, 0
  r:SetScript("OnUpdate", function(a, b)
    r.waitT = r.waitT + (b or arg1 or 0)
    if r.waitT < 0.25 then return end
    r.waitT = 0
    r.waitN = r.waitN + 1
    local it = r.data and r.data.item
    if not it then r:SetScript("OnUpdate", nil) return end
    if Known(it.id) then
      r:SetScript("OnUpdate", nil)
      ItemTip(r)
    elseif r.waitN >= 20 then
      r:SetScript("OnUpdate", nil)
      GameTooltip:AddLine("Il server non ha risposto: riprova piu' tardi.", 1, 0.4, 0.4, 1)
      GameTooltip:Show()
    end
  end)
end

-- Maiusc+clic: il collegamento nella casella di scrittura della chat, come
-- fanno AtlasLoot e pfQuest sulla 1.12 (ChatFrameEditBox:Insert).
-- ChatEdit_InsertLink e' della 2.x e su Keldurn non c'e': fino alla 0.9.6
-- Grafite ripiegava sempre sulla stampa in chat, dove il collegamento si
-- vede ma non si puo' mandare. Se la casella e' chiusa la apre, come Invio.
local function ToChat(text)
  local eb = ChatFrameEditBox
  if eb and eb.Insert then
    if not eb:IsVisible() then
      if ChatFrame_OpenChat then ChatFrame_OpenChat("") else eb:Show() end
    end
    eb:Insert(text)
    return
  end
  if ChatEdit_InsertLink and ChatEdit_InsertLink(text) then return end
  Print(text)
end

local function SideRow(i)
  if A.side[i] then return A.side[i] end
  local r = NewRow(sideF, SIDE_W)
  r:SetPoint("TOPLEFT", sideF, "TOPLEFT", 0, -(i - 1) * ROW_H)
  r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  r:SetScript("OnEnter", function()
    local d = r.data
    if d and d.item then
      if not ItemTip(r) then WaitItem(r) end
    elseif d and d.boss then
      local lines = { d.boss.name, "Livello " .. (d.boss.lvl or "?") }
      if d.boss.atlas then table.insert(lines, "|cff88ccffNumero " .. d.boss.atlas .. " sulla mappa|r") end
      table.insert(lines, "|cff80ff80Clic: il suo bottino|r")
      ShowTip(r, lines, "ANCHOR_LEFT")
    elseif r.tip then
      ShowTip(r, r.tip, "ANCHOR_LEFT")
    end
  end)
  r:SetScript("OnLeave", function()
    r:SetScript("OnUpdate", nil)
    GameTooltip:Hide()
  end)
  r:SetScript("OnClick", function()
    local d = r.data
    if not d then return end
    if d.boss then
      A.boss = d.boss
      A.soff = 0
      Draw()
    elseif d.quest then
      A.quest = d.quest
      A.soff = 0
      Draw()
    elseif d.item and IsShiftKeyDown and IsShiftKeyDown() then
      -- senza id (quattro ricompense di AtlasQuest) va il nome fra parentesi
      if d.item.id and d.item.id > 0 then ToChat(ItemLink(d.item))
      else ToChat("[" .. StripColors(d.item.text or "") .. "]") end
    end
  end)
  A.side[i] = r
  return r
end

-- riempie una riga della colonna di destra con del testo e niente di piu'
local function PlainRow(i, testo, destra, tip)
  local r = SideRow(i)
  r.data = nil
  r.tip = tip
  r.icon:Hide()
  r.left:SetPoint("LEFT", r, "LEFT", 2, 0)
  r.left:SetText(testo)
  r.left:SetWidth(SIDE_W - (destra and 44 or 4))
  r.right:SetText(destra or "")
  r:Show()
  return r
end

-- Una riga di oggetto: icona, nome col colore della qualita', a destra la
-- probabilita' (bottino) o niente (ricompense). Le ricompense di AtlasQuest
-- non hanno l'icona: se il client conosce l'oggetto la prende da li'.
local function ItemRow(i, it, prefix, right)
  local r = SideRow(i)
  r.data = { item = it }
  r.tip = nil
  local path = it.icon and ("Interface\\Icons\\" .. it.icon)
  if not path and Known(it.id) then
    local _, _, _, _, _, _, _, _, tex = GetItemInfo(it.id)
    path = tex
  end
  r.icon:SetTexture(path)
  if path then r.icon:Show() else r.icon:Hide() end
  r.left:SetPoint("LEFT", r, "LEFT", path and (ROW_H + 2) or 2, 0)
  r.left:SetText((prefix or "") .. (it.text or ""))
  r.left:SetWidth(SIDE_W - (path and ROW_H or 0) - 44)
  r.right:SetText(right or "")
  r:Show()
  return r
end

local function HideSideFrom(i)
  for k = i, ROWS do
    if A.side[k] then A.side[k]:Hide() A.side[k].data = nil A.side[k].tip = nil end
  end
end

local function ListRow(i)
  if A.rows[i] then return A.rows[i] end
  local r = NewRow(listF, LIST_W)
  r:SetPoint("TOPLEFT", listF, "TOPLEFT", 0, -(i - 1) * ROW_H)
  r:SetScript("OnClick", function()
    if not r.key then return end
    A.key, A.boss, A.quest, A.soff, A.ent = r.key, nil, nil, 0, false
    DB().atlanteKey = r.key
    Draw()
  end)
  A.rows[i] = r
  return r
end

-- la mappa mostrata: quella dell'istanza o quella dell'ingresso
local function MapKey()
  if A.ent and A.entKey then return A.entKey end
  return A.key
end

Draw = function()
  for _, b in ipairs(kinds) do
    b.label:SetText((b.kind == A.kind) and ("|cff55ff55" .. b.base .. "|r") or b.base)
  end
  A.list = Lista(A.kind)
  -- elenco a sinistra
  local n = table.getn(A.list)
  if A.off > n - ROWS then A.off = math.max(0, n - ROWS) end
  for i = 1, ROWS do
    local r, e = ListRow(i), A.list[i + A.off]
    if e then
      r.key = e.key
      local sel = (e.key == A.key)
      r.left:SetText((sel and "|cff55ff55" or "|cffffffff") .. e.name .. "|r")
      r.left:SetWidth(LIST_W - 44)
      r.right:SetText("|cffaaaaaa" .. (e.levels or "") .. "|r")
      r:Show()
    else
      r.key = nil
      r:Hide()
    end
  end

  local info = A.key and X.InstanceInfo and X.InstanceInfo(A.key)
  if not info then
    title:SetText("Atlante")
    mapTex:Hide()
    mapNote:SetText("")
    for i = 1, ROWS do if A.side[i] then A.side[i]:Hide() end end
    return
  end
  title:SetText("Atlante  |cffffd200" .. info.name .. "|r |cffaaaaaa(" .. info.levels .. ")|r")

  -- la mappa
  local key = MapKey()
  local path = "Interface\\AddOns\\Grafite\\Images\\Maps\\" .. key
  if mapTex.path ~= path then mapTex:SetTexture(path) mapTex.path = path end
  mapTex:Show()
  A.entKey = (ATLAS[A.key .. "Ent"] and (A.key .. "Ent")) or ENT[A.key]
  if A.entKey then entB:Show() else entB:Hide() A.ent = false end
  mapNote:SetText(A.ent and "|cffaaaaaaIngresso|r" or ("|cffaaaaaa" .. (ATLAS[A.key].Location and ATLAS[A.key].Location[1] or "") .. "|r"))

  -- a destra: le ricompense di una quest aperta dall'elenco delle quest
  if A.quest then
    local q = A.quest
    sideHead:SetText("|cffffd200" .. q.title .. "|r")
    backB.label:SetText("< Quest")
    backB:Show()
    viewB:Hide()
    local rw = q.rewards or {}
    PlainRow(1, "|cff88ccff" .. (q.rewardText or "Ricompensa") .. "|r")
    local m = table.getn(rw)
    if m == 0 then HideSideFrom(2) return end
    if A.soff > m - (ROWS - 1) then A.soff = math.max(0, m - (ROWS - 1)) end
    for i = 2, ROWS do
      local it = rw[i - 1 + A.soff]
      if not it then HideSideFrom(i) return end
      ItemRow(i, it, "|cffaaaaaa" .. it.n .. ".|r ", "")
    end
    return
  end

  -- a destra: i boss, oppure il bottino di uno
  if A.boss then
    local items = (X.LootFor and X.LootFor(A.boss)) or {}
    sideHead:SetText("|cffffd200" .. A.boss.name .. "|r")
    backB.label:SetText("< Boss")
    backB:Show()
    viewB:Hide()
    local m = table.getn(items)
    if m == 0 then
      PlainRow(1, "|cff888888nessun bottino noto per questo boss|r")
      HideSideFrom(2)
      return
    end
    if A.soff > m - ROWS then A.soff = math.max(0, m - ROWS) end
    for i = 1, ROWS do
      local it = items[i + A.soff]
      if it then
        ItemRow(i, it, "", "|cffaaaaaa" .. (it.chance or "") .. "|r")
      else
        local r = SideRow(i)
        r.data = nil
        r:Hide()
      end
    end
    return
  end

  A.boss = nil
  backB:Hide()
  viewB:Show()
  viewB.label:SetText((A.view == "quest") and "Boss" or "Quest")

  -- le quest dell'istanza, da AtlasQuest
  if A.view == "quest" then
    sideHead:SetText("Quest")
    local aq = (X.AQCap and info.caption) and X.AQCap(info.caption) or {}
    local m = table.getn(aq)
    if m == 0 then
      PlainRow(1, "|cff888888nessuna quest conosciuta qui|r")
      HideSideFrom(2)
      return
    end
    if A.soff > m - ROWS then A.soff = math.max(0, m - ROWS) end
    for i = 1, ROWS do
      local q = aq[i + A.soff]
      if q then
        local tip = { q.title }
        if q.level then table.insert(tip, "Livello della quest: " .. q.level) end
        if q.attain then table.insert(tip, "Si prende dal livello " .. q.attain) end
        if q.giver and q.giver ~= "" then table.insert(tip, "|cff88ccffDa: " .. q.giver .. "|r") end
        if q.aim ~= "" then table.insert(tip, "|cffffffff" .. q.aim .. "|r") end
        if q.prequest ~= "" then table.insert(tip, "|cffff8080Prima: " .. q.prequest .. "|r") end
        if q.note ~= "" then table.insert(tip, "|cff999999" .. q.note .. "|r") end
        local nr = table.getn(q.rewards or {})
        table.insert(tip, nr > 0 and ("|cff80ff80Clic: le ricompense (" .. nr .. ")|r")
                                  or "|cff888888nessuna ricompensa|r")
        local r = PlainRow(i, "|cffffffff" .. q.title .. "|r",
                 q.level and ("|cffaaaaaa" .. q.level .. "|r") or "", tip)
        r.data = { quest = q }
      else
        HideSideFrom(i)
        return
      end
    end
    return
  end

  sideHead:SetText("Boss")
  local bosses = info.bosses
  local m = table.getn(bosses)
  if A.soff > m - ROWS then A.soff = math.max(0, m - ROWS) end
  for i = 1, ROWS do
    local r, b = SideRow(i), bosses[i + A.soff]
    if b then
      r.data = { boss = b }
      r.icon:Hide()
      r.left:SetPoint("LEFT", r, "LEFT", 2, 0)
      local loot = X.LootFor and X.LootFor(b)
      local c = (loot and table.getn(loot) > 0) and "|cffffffff" or "|cff999999"
      r.left:SetText(c .. (b.atlas and (b.atlas .. ") ") or "") .. b.name .. "|r")
      r.left:SetWidth(SIDE_W - 44)
      r.right:SetText(loot and table.getn(loot) > 0 and ("|cff88ccff" .. table.getn(loot) .. "|r") or "")
      r:Show()
    else
      r.data = nil
      r:Hide()
    end
  end
  if m == 0 then
    -- i campi di battaglia non hanno boss numerati: mostra la legenda
    local lines = info.lines or {}
    sideHead:SetText((table.getn(lines) > 0) and "Legenda della mappa" or "Boss")
    if table.getn(lines) == 0 then
      PlainRow(1, "|cff888888nessun boss numerato|r")
      HideSideFrom(2)
      return
    end
    if A.soff > table.getn(lines) - ROWS then A.soff = math.max(0, table.getn(lines) - ROWS) end
    for i = 1, ROWS do
      local t = lines[i + A.soff]
      if t then PlainRow(i, "|cffdddddd" .. t .. "|r") else HideSideFrom(i) return end
    end
  end
end

---------------------------------------------------------------------------
-- Gestori
---------------------------------------------------------------------------
listF:SetScript("OnMouseWheel", function(a, b)
  local d = b or arg1 or 0
  A.off = math.max(0, A.off - d)
  Draw()
end)
sideF:SetScript("OnMouseWheel", function(a, b)
  local d = b or arg1 or 0
  A.soff = math.max(0, A.soff - d)
  Draw()
end)
entB:SetScript("OnClick", function() A.ent = not A.ent Draw() end)
-- Chiudendo la finestra si spengono le attese del server (WaitItem). Il gioco
-- non garantisce l'OnLeave di una riga quando la finestra sparisce sotto il
-- mouse: l'attesa restava accesa, ripartiva alla riapertura, e poteva aprire
-- un tooltip col mouse altrove o attaccare "il server non ha risposto" al
-- tooltip di qualcos'altro (trovato rileggendo la 0.9.8).
win:SetScript("OnHide", function()
  for i = 1, ROWS do
    if A.side[i] then A.side[i]:SetScript("OnUpdate", nil) end
  end
end)
viewB:SetScript("OnClick", function()
  A.view = (A.view == "quest") and "boss" or "quest"
  A.soff, A.quest = 0, nil
  Draw()
end)
backB:SetScript("OnClick", function() A.boss, A.quest, A.soff = nil, nil, 0 Draw() end)
for _, kb in ipairs(kinds) do
  -- Lua 5.0: la variabile del ciclo e' una sola per tutto il ciclo e alla
  -- fine vale nil. Senza questa copia, che invece e' una per giro, i tre
  -- pulsanti davano "attempt to index a nil value" (dalla 0.7.0 alla 0.9.7).
  -- tools/build.py ora controlla che non ricapiti.
  local b = kb
  b:SetScript("OnClick", function()
    A.kind, A.off, A.soff, A.boss, A.quest, A.ent = b.kind, 0, 0, nil, nil, false
    A.list = Lista(A.kind)
    A.key = A.list[1] and A.list[1].key
    DB().atlanteKind = A.kind
    Draw()
  end)
end

---------------------------------------------------------------------------
-- Apertura
---------------------------------------------------------------------------
local function OpenAtlas(kind, key)
  local db = DB()
  A.kind = kind or db.atlanteKind or "dungeon"
  A.list = Lista(A.kind)
  if key then
    A.key = key
  elseif not A.key or kind then
    A.key = db.atlanteKey
    local ok = false
    for _, e in ipairs(A.list) do if e.key == A.key then ok = true end end
    if not ok then A.key = A.list[1] and A.list[1].key end
  end
  A.boss, A.quest, A.soff, A.ent, A.view = nil, nil, 0, false, "boss"
  db.atlanteKind = A.kind
  if db.atlantePos and db.atlantePos.x then
    win:ClearAllPoints()
    win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", db.atlantePos.x, db.atlantePos.y)
  end
  Draw()
  win:Show()
end

-- trova per nome dentro una categoria: /gf atlante maraudon
local function FindKey(kind, testo)
  if not testo or testo == "" then return nil end
  testo = string.lower(testo)
  for _, e in ipairs(Lista(kind)) do
    if string.find(string.lower(e.name), testo, 1, true) then return e.key end
  end
  return nil
end

-- Il clic sullo stesso pulsante della minimappa chiude: percio' basta che
-- la categoria sia quella che si vede, non che manchi.
local function ToggleAtlas(kind, testo)
  if win:IsShown() and (not testo or testo == "")
     and (not kind or kind == A.kind) then win:Hide() return end
  local key
  if testo and testo ~= "" then
    for _, k in ipairs({ kind or "dungeon", "dungeon", "raid", "pvp" }) do
      key = key or FindKey(k, testo)
      if key then kind = k break end
    end
    if not key then Print("non trovo: " .. testo) return end
  end
  OpenAtlas(kind, key)
end

---------------------------------------------------------------------------
-- Esportati per i file successivi
---------------------------------------------------------------------------
G.OpenAtlas = OpenAtlas G.ToggleAtlas = ToggleAtlas G.atlante = win
