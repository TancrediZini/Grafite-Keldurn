
---------------------------------------------------------------------------
-- Dungeon: boss, drop e quest dal database del mondo (database.lua)
---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Ogni file e' un chunk a se': quello che viene da un altro file passa
-- per la tabella Grafite. Vedi CLAUDE.md, "Struttura".
---------------------------------------------------------------------------
local G = Grafite
local Fade = G.Fade   -- registra il riquadro per la trasparenza
local S = G.S   -- stato condiviso e mutabile: vedi CLAUDE.md

local Compass, DB, DUNGEONS, DiffColor, DungeonName, FollowQuest = G.Compass, G.DB, G.DUNGEONS, G.DiffColor, G.DungeonName, G.FollowQuest
local Lower, Mod, Print, QuestBoard, QuestLog, ResolveTarget = G.Lower, G.Mod, G.Print, G.QuestBoard, G.QuestLog, G.ResolveTarget
local Round, SetAuto, SetTargetPoint, Shift, Solid, X = G.Round, G.SetAuto, G.SetTargetPoint, G.Shift, G.Solid, G.X
local ZoneData, arrow, here = G.ZoneData, G.arrow, G.here
local ATLAS = G.ATLAS   -- mappe dei dungeon, dentro Grafite dalla 0.4.0
local DATI = G.DATI     -- il database del mondo: vedi database.lua
local DBIds, DBItemName = G.DBIds, G.DBItemName

-- gli id dei PNG che portano quel nome (indice in database.lua)
local function UnitIDs(name)
  return DBIds and DBIds("pngn", name) or {}
end

local QUALITY = {
  [0] = "|cff9d9d9d", [1] = "|cffffffff", [2] = "|cff1eff00", [3] = "|cff0070dd", [4] = "|cffa335ee", [5] = "|cffff8000",
}

local function ItemText(id)
  local name = DBItemName and DBItemName(id)
  local color = "|cffffffff"
  if GetItemInfo then
    local n, _, q = GetItemInfo(id)
    if n then name = n end
    if q and QUALITY[q] then color = QUALITY[q] end
  end
  return color .. (name or ("oggetto " .. id)) .. "|r"
end

-- mappe dei dungeon: ATLAS[chiave] con ZoneName = { nome, id area }.
-- I dati vengono da Atlas e stanno in data/dati_atlas.lua; le immagini in Images/Maps.
local function AtlasEntries(dname)
  if type(ATLAS) ~= "table" or not dname then return {} end
  -- raid e campi di battaglia: il nome e' gia' la chiave della mappa
  if ATLAS[dname] then
    local t = ATLAS[dname]
    return { { key = dname, ent = false,
               name = (type(t.ZoneName) == "table" and t.ZoneName[1]) or dname } }
  end
  local zd = ZoneData(dname)
  local id = zd and zd.id
  local out = {}
  if not id then return out end
  for key, t in pairs(ATLAS) do
    if type(t) == "table" and type(t.ZoneName) == "table" and t.ZoneName[2] == id then
      table.insert(out, { key = key, name = t.ZoneName[1] or key, ent = string.find(key, "Ent$") and true or false })
    end
  end
  table.sort(out, function(a, b)
    if a.ent ~= b.ent then return b.ent end
    return a.key < b.key
  end)
  return out
end

local function StripColors(s)
  s = string.gsub(s or "", "|c%x%x%x%x%x%x%x%x", "")
  s = string.gsub(s, "|r", "")
  return s
end

local dungeonCache = {}

local function DungeonInfo(dname)
  if dungeonCache[dname] then return dungeonCache[dname] end
  local def = DUNGEONS[dname]
  if not def then return nil end
  local info = { name = dname, levels = def.levels, bosses = {}, idset = {} }
  for i, b in ipairs(def.bosses) do
    local boss = { name = b[1], opt = b[2], note = b[3], ids = UnitIDs(b[1]), drops = {} }
    for _, id in ipairs(boss.ids) do
      info.idset[id] = boss
      local lvl = G.EntryLevel and G.EntryLevel(id)
      if lvl and not boss.lvl then boss.lvl = lvl end
    end
    info.bosses[i] = boss
  end
  -- numeri dei boss sulle mappe dei dungeon
  info.atlas = AtlasEntries(dname)
  for _, e in ipairs(info.atlas) do
    for li, line in ipairs(ATLAS[e.key]) do
      if type(line) == "table" and line[2] == 2 and line[3] and info.idset[line[3]] then
        local _, _, lab = string.find(StripColors(line[1]), "^%s*(%w+)%)")
        local boss = info.idset[line[3]]
        if lab and not boss.atlas then
          boss.atlas = lab
          boss.atlasKey, boss.atlasIndex = e.key, li
          if table.getn(info.atlas) > 1 and not e.ent then boss.atlasMap = e.name end
        end
      end
    end
  end
  -- drop: un solo passaggio sulla tabella degli oggetti
  local items = DATI and DATI.item
  if items then
    for itemId, data in pairs(items) do
      local u = data.U
      if u then
        for uid, chance in pairs(u) do
          local boss = info.idset[uid]
          if boss then
            table.insert(boss.drops, { id = itemId, chance = tonumber(chance) or 0 })
          end
        end
      end
    end
  end
  for _, boss in ipairs(info.bosses) do
    table.sort(boss.drops, function(a, b) return a.chance > b.chance end)
  end
  dungeonCache[dname] = info
  return info
end

local function IsDungeonQuest(q, info)
  if q.header and DungeonName(q.header) == info.name then return true end
  local quests = DATI and DATI.quest
  local data = q.qid and quests and quests[q.qid]
  local obj = data and data.o
  if obj then
    if obj.U then
      for _, u in pairs(obj.U) do if info.idset[u] then return true end end
    end
    if obj.I then
      local items = DATI.item
      for _, it in pairs(obj.I) do
        local d = items and items[it]
        if d and d.U then
          for u in pairs(d.U) do if info.idset[u] then return true end end
        end
      end
    end
  end
  return false
end

local function Now() return time and time() or 0 end

local function CheckRun(dname)
  local run = DB().run
  if run.zone ~= dname or Now() - (run.t or 0) > 4 * 3600 then
    DB().run = { zone = dname, killed = {}, t = Now() }
  end
end

local function MarkKilled(name)
  local dname = DungeonName(GetRealZoneText and GetRealZoneText())
  if not dname then return end
  local info = DungeonInfo(dname)
  if not info then return end
  for _, b in ipairs(info.bosses) do
    if b.name == name then
      CheckRun(dname)
      DB().run.killed[name] = true
      DB().run.t = Now()
      Print("boss ucciso: " .. name)
      return
    end
  end
end

-- S.previewDungeon: condiviso con eventi.lua, parte da nil

local function ActiveDungeon()
  local inside = DungeonName(GetRealZoneText and GetRealZoneText())
  if inside then return inside, true end
  return S.previewDungeon, false
end

-- dungeon da proporre col pulsante: prima quelli delle tue quest, poi quelli del tuo livello
local function DungeonCandidates()
  local out, seen = {}, {}
  local log = QuestLog()
  for _, q in ipairs(log) do
    local d = DungeonName(q.header)
    if d and not seen[d] then seen[d] = true table.insert(out, d) end
  end
  local level = UnitLevel("player") or 1
  local byLevel = {}
  for name, def in pairs(DUNGEONS) do
    local _, _, lo, hi = string.find(def.levels, "(%d+)-(%d+)")
    lo, hi = tonumber(lo), tonumber(hi)
    if lo and hi and level >= lo - 2 and level <= hi and not seen[name] then
      table.insert(byLevel, { name = name, lo = lo })
    end
  end
  table.sort(byLevel, function(a, b) return a.lo < b.lo end)
  for _, e in ipairs(byLevel) do table.insert(out, e.name) end
  return out
end

---------------------------------------------------------------------------
-- Pulsanti
---------------------------------------------------------------------------
local BACKDROP = {
  bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
  edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
  tile = true, tileSize = 16, edgeSize = 12,
  insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local function Backdrop(f, a)
  if f.SetBackdrop then
    f:SetBackdrop(BACKDROP)
    f:SetBackdropColor(0, 0, 0, a or 0.75)
    f:SetBackdropBorderColor(0.5, 0.55, 0.6, 1)
  end
end

local function ShowTip(owner, lines, anchor)
  GameTooltip:SetOwner(owner, anchor or "ANCHOR_TOP")
  for i, l in ipairs(lines) do
    if i == 1 then GameTooltip:AddLine(l, 1, 0.82, 0) else GameTooltip:AddLine(l, 1, 1, 1, 1) end
  end
  GameTooltip:Show()
end

-- pulsante con scritta, bordo che si illumina e suggerimento
local function Button(parent, text, w, tip)
  local b = CreateFrame("Button", nil, parent)
  b:SetWidth(w or 50)
  b:SetHeight(18)
  Backdrop(b, 0.9)
  local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  fs:SetText(text)
  b.label = fs
  b.tip = tip
  b:SetScript("OnEnter", function()
    if b.SetBackdropBorderColor then b:SetBackdropBorderColor(1, 0.82, 0, 1) end
    if b.tip then ShowTip(b, b.tip) end
  end)
  b:SetScript("OnLeave", function()
    if b.SetBackdropBorderColor then b:SetBackdropBorderColor(0.5, 0.55, 0.6, 1) end
    GameTooltip:Hide()
  end)
  return b
end

---------------------------------------------------------------------------
-- Pannello: quest espandibili / dungeon
---------------------------------------------------------------------------
local PANEL_W = 280
local LINE_H = 14

local panel = CreateFrame("Frame", nil, UIParent)
panel:SetWidth(PANEL_W)
panel:SetHeight(60)
panel:SetMovable(true)
panel:EnableMouse(true)
panel:RegisterForDrag("LeftButton")
panel:SetFrameStrata("LOW")
Backdrop(panel, 0.6)
Fade(panel)
panel:Hide()
panel:SetScript("OnDragStart", function() panel:StartMoving() end)
panel:SetScript("OnDragStop", function()
  panel:StopMovingOrSizing()
  DB().panelPos = { x = panel:GetLeft(), y = panel:GetTop() }
end)

local P = {}
P.head = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
P.head:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -6)
P.head:SetWidth(PANEL_W - 16)
P.head:SetJustifyH("LEFT")

-- Il conteggio dei boss sta sempre a destra, in un campo suo: cosi' il nome
-- del dungeon non lo spinge a capo. P.m serve solo a misurare, non si vede:
-- la larghezza di una scritta che va a capo non direbbe quanto serve davvero.
P.count = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
P.count:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -8, -6)
P.count:SetJustifyH("RIGHT")
P.m = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
P.m:Hide()

-- Titolo: a sinistra il nome (accorciato se non ci sta), a destra il conteggio.
local function SetHead(left, right)
  right = right or ""
  P.count:SetText(right)
  P.m:SetText(right)
  local avail = PANEL_W - 16 - (P.dprev:IsShown() and 46 or 0)
  if right ~= "" then avail = avail - (P.m:GetStringWidth() or 0) - 10 end
  if avail < 40 then avail = 40 end
  P.head:SetWidth(avail)
  P.m:SetText(left)
  if (P.m:GetStringWidth() or 0) <= avail then P.head:SetText(left) return end
  -- non ci sta: accorcio la parte chiara, tenendo la coda grigia fra parentesi
  local plain, tail = left, ""
  local cut = string.find(left, " |cff", 1, true)
  if cut then plain = string.sub(left, 1, cut - 1) tail = string.sub(left, cut) end
  local n = string.len(plain)
  while n > 4 do
    n = n - 1
    local try = string.sub(plain, 1, n) .. "..." .. tail
    P.m:SetText(try)
    if (P.m:GetStringWidth() or 0) <= avail then P.head:SetText(try) return end
  end
  P.head:SetText(left)
end

-- frecce per scorrere i dungeon (visibili solo in anteprima)
P.dprev = Button(panel, "<", 20, { "Dungeon precedente", "In ordine di livello" })
P.dprev:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -28, -3)
P.dnext = Button(panel, ">", 20, { "Dungeon successivo", "In ordine di livello" })
P.dnext:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -3)
P.dprev:Hide()
P.dnext:Hide()

P.auto = Button(panel, "Freccia: Quest", 96, { "Cosa segue la freccia", "Quest: l'obiettivo piu' vicino delle quest che segui.", "Guida: il passo attuale della guida di livellamento.", "Spenta: nessuna freccia (i punti scelti a mano funzionano sempre).", "Clic: passa da una all'altra." })
P.auto:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -22)
P.map = Button(panel, "Mappa", 46, { "Mappa grande", "Apre o chiude la mappa Grafite." })
P.map:SetPoint("LEFT", P.auto, "RIGHT", 3, 0)
P.guide = Button(panel, "Guida", 46, { "Guida di livellamento", "Mostra nel pannello la guida di livellamento invece delle quest.", "Clic di nuovo: torna alle quest." })
P.guide:SetPoint("LEFT", P.map, "RIGHT", 3, 0)
P.dungeon = Button(panel, "Dungeon", 62, { "Dungeon", "Clic: mostra / nasconde boss, drop e quest dei dungeon.", "Con le frecce < > in alto passi da un dungeon all'altro.", "Dentro un dungeon si apre da solo." })
P.dungeon:SetPoint("LEFT", P.guide, "RIGHT", 3, 0)

local rows = {}
local PanelClick, PanelTip -- definite piu' sotto
-- G.ShowDungeonMap: definita in mappa.lua, letta al momento della chiamata

local function GetRow(i)
  if rows[i] then return rows[i] end
  local row = CreateFrame("Button", nil, panel)
  row:SetHeight(LINE_H)
  row:SetWidth(PANEL_W - 12)
  if row.RegisterForClicks then row:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
  local hl = row:CreateTexture(nil, "BACKGROUND")
  hl:SetAllPoints(row)
  Solid(hl, 1, 1, 1, 0.08)
  hl:Hide()
  row.hl = hl
  row.left = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.left:SetPoint("LEFT", row, "LEFT", 2, 0)
  row.left:SetWidth(PANEL_W - 100)
  row.left:SetJustifyH("LEFT")
  row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.right:SetPoint("RIGHT", row, "RIGHT", -2, 0)
  row.right:SetJustifyH("RIGHT")
  row:SetScript("OnEnter", function()
    row.hl:Show()
    if row.spec and PanelTip then PanelTip(row, row.spec) end
  end)
  row:SetScript("OnLeave", function() row.hl:Hide() GameTooltip:Hide() end)
  row:SetScript("OnClick", function(a, b)
    local button = (type(b) == "string" and b) or arg1
    if row.spec and PanelClick then PanelClick(row.spec, button) end
  end)
  -- pulsantini: +/- (obiettivi) a sinistra, x (nascondi) a destra
  row.exp = CreateFrame("Button", nil, row)
  row.exp:SetWidth(14)
  row.exp:SetHeight(14)
  row.exp:SetPoint("LEFT", row, "LEFT", 0, 0)
  row.exp.text = row.exp:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  row.exp.text:SetPoint("CENTER", row.exp, "CENTER", 0, 0)
  row.exp:SetScript("OnClick", function() if row.spec and PanelClick then PanelClick(row.spec, "expand") end end)
  row.exp:SetScript("OnEnter", function() ShowTip(row.exp, { "Obiettivi", "Mostra o nasconde gli obiettivi" }, "ANCHOR_LEFT") end)
  row.exp:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row.hide = CreateFrame("Button", nil, row)
  row.hide:SetWidth(14)
  row.hide:SetHeight(14)
  row.hide:SetPoint("RIGHT", row, "RIGHT", 0, 0)
  row.hide.text = row.hide:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  row.hide.text:SetPoint("CENTER", row.hide, "CENTER", 0, 0)
  row.hide:SetScript("OnClick", function() if row.spec and PanelClick then PanelClick(row.spec, "hide") end end)
  row.hide:SetScript("OnEnter", function()
    local tracked = row.spec and row.spec.q and row.spec.q.tracked
    ShowTip(row.hide, { tracked and "Nascondi" or "Rimetti", tracked and "Toglie la quest dal pannello, dalla mappa e dalla freccia. La ritrovi nel gruppo Nascoste." or "Torna a seguire questa quest." }, "ANCHOR_LEFT")
  end)
  row.hide:SetScript("OnLeave", function() GameTooltip:Hide() end)
  rows[i] = row
  return row
end

local function QuestRight(q)
  if q.dist then return Round(q.dist) .. " yd " .. Compass(q.dx, q.dy) end
  if q.elsewhere then return "|cffffcc00" .. q.elsewhere .. "|r" end
  -- quest di Keldurn che il database non ha: si impara mentre la fai
  if q.ignota then return "|cff888888da imparare|r" end
  return ""
end

local function IsExpanded(q)
  local e = DB().expanded[q.title]
  if e ~= nil then return e end
  return S.resolved and S.resolved.quest == q.title
end

local function AddQuestSpecs(specs, q)
  local db = DB()
  local exp = IsExpanded(q)
  local mark = ""
  if S.resolved and S.resolved.quest == q.title then mark = "|cff55ff55> |r" end
  if S.target.mode == "quest" and S.target.title == q.title then mark = "|cff55ff55>> |r" end
  local left = mark .. DiffColor(q.level) .. "[" .. (q.level or "?") .. "] " .. q.title .. "|r"
  if q.complete then left = left .. " |cff55ff55(fatta)|r" end
  if q.failed then left = left .. " |cffff5555(fallita)|r" end
  if not q.tracked then left = "|cff777777" .. left .. "|r" end
  table.insert(specs, { kind = "quest", q = q, left = left, right = QuestRight(q), exp = exp })
  if exp then
    if q.complete then
      local who = q.point and q.point.spawn
      table.insert(specs, { kind = "obj", left = "    |cff55ff55Consegna" .. (who and (" a " .. who) or "") .. "|r" .. ((q.pzone and q.pzone ~= here.zone) and (" (" .. q.pzone .. ")") or "") })
    else
      for _, o in ipairs(q.objectives) do
        local c = o.done and "|cff55ff55" or "|cffdddddd"
        table.insert(specs, { kind = "obj", left = "    " .. c .. o.text .. "|r" })
      end
    end
  end
end

local function BuildSpecs()
  local db = DB()
  local specs = {}
  local board = QuestBoard()
  local dname, inside = ActiveDungeon()

  -- raid o campo di battaglia scelto dai pulsanti: ha la precedenza sui
  -- dungeon in anteprima, non su quello in cui sei davvero dentro
  local inst = (not inside) and S.previewInstance and X.InstanceInfo and X.InstanceInfo(S.previewInstance)
  if inst then
    local killed = (db.run.zone == inst.key) and db.run.killed or {}
    SetHead(inst.name .. " |cffaaaaaa(" .. inst.levels .. ")|r",
            (inst.kind == "pvp") and "PvP" or "raid")
    if table.getn(inst.bosses) > 0 then
      for i, b in ipairs(inst.bosses) do
        local k = killed[b.name]
        local left = (k and "|cff777777" or "|cffffffff") .. i .. ". " .. b.name .. "|r"
        local right = k and "|cff55ff55ucciso|r" or ("|cffaaaaaalv " .. (b.lvl or "?") .. "|r")
        if b.atlas then right = "|cff88ccffmappa " .. b.atlas .. "|r  " .. right end
        table.insert(specs, { kind = "boss", boss = b, dungeon = inst.key, left = left, right = right })
      end
    else
      -- i campi di battaglia non hanno boss: vale la legenda della mappa
      for _, l in ipairs(inst.lines) do
        if table.getn(specs) < 20 then
          table.insert(specs, { kind = "obj", left = "  |cffcccccc" .. l .. "|r" })
        end
      end
    end
    table.insert(specs, { kind = "sep", left = "|cffffd200Quest|r" })
    local aq = (inst.caption and X.AQCap) and X.AQCap(inst.caption) or {}
    local byLow = {}
    for _, q in ipairs(board.list) do byLow[Lower(q.title)] = q end
    local level = UnitLevel("player") or 1
    for _, a in ipairs(aq) do
      local q = byLow[Lower(a.title)]
      if q then
        AddQuestSpecs(specs, q)
      else
        local right = (a.attain and a.attain > level) and ("|cffff6666liv. " .. a.attain .. "|r") or "|cffffcc00da prendere|r"
        table.insert(specs, { kind = "aq", q = a, left = "  " .. DiffColor(a.level or level) .. "[" .. (a.level or "?") .. "] " .. a.title .. "|r", right = right })
      end
    end
    if table.getn(aq) == 0 then
      table.insert(specs, { kind = "obj", left = "  |cff888888nessuna|r" })
    end
    table.insert(specs, { kind = "more", left = "|cff88aaffApri la mappa|r", action = "dmap", dungeon = inst.key })
    table.insert(specs, { kind = "more", left = "|cff88aaffTorna alle quest|r", action = "closepreview" })
    return specs
  end

  if dname then
    local info = DungeonInfo(dname)
    if inside then CheckRun(dname) end
    local killed = (db.run.zone == dname) and db.run.killed or {}
    local nk, nt = 0, 0
    for _, b in ipairs(info.bosses) do
      if not b.opt then nt = nt + 1 if killed[b.name] then nk = nk + 1 end end
    end
    SetHead(dname .. " |cffaaaaaa(" .. info.levels .. ")|r", "boss " .. nk .. "/" .. nt)
    for i, b in ipairs(info.bosses) do
      local k = killed[b.name]
      local left = (k and "|cff777777" or "|cffffffff") .. i .. ". " .. b.name .. "|r"
      if b.opt then left = left .. " |cff999999(opz.)|r" end
      local right = k and "|cff55ff55ucciso|r" or ("|cffaaaaaalv " .. (b.lvl or "?") .. "|r")
      if b.atlas then right = "|cff88ccffmappa " .. b.atlas .. "|r  " .. right end
      table.insert(specs, { kind = "boss", boss = b, dungeon = dname, left = left, right = right })
      if b.note ~= "" and not k then
        table.insert(specs, { kind = "obj", left = "      |cff999999" .. b.note .. "|r" })
      end
    end
    table.insert(specs, { kind = "sep", left = "|cffffd200Quest del dungeon|r" })
    local any, used = false, {}
    local aq = X.AQ and X.AQ(dname) or {}
    if table.getn(aq) > 0 then
      local byLow = {}
      for _, q in ipairs(board.list) do byLow[Lower(q.title)] = q end
      local level = UnitLevel("player") or 1
      for _, a in ipairs(aq) do
        local q = byLow[Lower(a.title)]
        any = true
        if q then
          used[q.title] = true
          AddQuestSpecs(specs, q)
        else
          local right = (a.attain and a.attain > level) and ("|cffff6666liv. " .. a.attain .. "|r") or "|cffffcc00da prendere|r"
          table.insert(specs, { kind = "aq", q = a, left = "  " .. DiffColor(a.level or level) .. "[" .. (a.level or "?") .. "] " .. a.title .. "|r", right = right })
        end
      end
    end
    for _, q in ipairs(board.list) do
      if not used[q.title] and IsDungeonQuest(q, info) then
        any = true
        AddQuestSpecs(specs, q)
      end
    end
    if not any then table.insert(specs, { kind = "obj", left = "  |cff888888nessuna nel registro|r" }) end
    if table.getn(info.atlas) > 0 then
      table.insert(specs, { kind = "more", left = "|cff88aaffApri la mappa del dungeon|r", action = "dmap", dungeon = dname })
    end
    if inside then
      table.insert(specs, { kind = "more", left = "|cff88aaffAzzera i boss uccisi|r", action = "resetrun" })
    else
      table.insert(specs, { kind = "more", left = "|cff88aaffTorna alle quest|r", action = "closepreview" })
    end
    return specs
  end

  if db.panelMode == "guida" and X.GuideSpecs then
    X.GuideSpecs(specs)
    return specs
  end
  SetHead("Quest" .. (board.zone and (" |cffaaaaaa- " .. board.zone .. "|r") or ""), "")
  -- gruppi per zona (le intestazioni del registro delle quest)
  local groups, order, hidden = {}, {}, {}
  for _, q in ipairs(board.list) do
    if q.tracked then
      local key = q.header or "Altre"
      local g = groups[key]
      if not g then
        g = { name = key, list = {} }
        groups[key] = g
        table.insert(order, g)
      end
      table.insert(g.list, q)
      if q.dist and (not g.best or q.dist < g.best) then g.best = q.dist end
    else
      table.insert(hidden, q)
    end
  end
  local function Rank(g)
    if db.focusZone and g.name == db.focusZone then return 0 end
    if g.name == board.zone then return 1 end
    return 2
  end
  table.sort(order, function(x, y)
    local rx, ry = Rank(x), Rank(y)
    if rx ~= ry then return rx < ry end
    if x.best and y.best then return x.best < y.best end
    if x.best then return true end
    if y.best then return false end
    return x.name < y.name
  end)
  local limit = db.panelLines or 26
  local more = 0
  for _, g in ipairs(order) do
    local collapsed = db.collapsed[g.name]
    if collapsed == nil then
      collapsed = not (g.name == board.zone or g.name == db.focusZone)
      for _, q in ipairs(g.list) do
        if S.resolved and S.resolved.quest == q.title then collapsed = false end
      end
    end
    local right = X.ZoneLevelText and X.ZoneLevelText(g.name) or ""
    if db.focusZone == g.name then right = "|cff55ff55freccia qui|r"
    elseif collapsed and g.best then right = "|cffaaaaaa" .. Round(g.best) .. " yd|r" end
    if table.getn(specs) < limit then
      table.insert(specs, { kind = "group", name = g.name, collapsed = collapsed,
        left = "|cffffd200" .. g.name .. "|r |cffaaaaaa(" .. table.getn(g.list) .. ")|r", right = right })
      if not collapsed then
        for _, q in ipairs(g.list) do
          if table.getn(specs) < limit then AddQuestSpecs(specs, q) else more = more + 1 end
        end
      end
    else
      more = more + table.getn(g.list)
    end
  end
  if table.getn(order) == 0 then
    table.insert(specs, { kind = "obj", left = "|cff888888Nessuna quest seguita|r" })
  end
  if more > 0 then
    table.insert(specs, { kind = "obj", left = "|cff888888... altre " .. more .. " quest (chiudi qualche gruppo o /gf righe N)|r" })
  end
  if table.getn(hidden) > 0 then
    table.insert(specs, { kind = "group", name = "#nascoste", collapsed = not db.showUntracked,
      left = "|cff999999Nascoste|r |cffaaaaaa(" .. table.getn(hidden) .. ")|r", right = "" })
    if db.showUntracked then
      for _, q in ipairs(hidden) do AddQuestSpecs(specs, q) end
    end
  end
  return specs
end

local function UpdatePanel()
  local db = DB()
  if not db.panel then panel:Hide() return end
  local src = db.arrowSource
  if src == "guida" then P.auto.label:SetText("|cff55ff55Freccia: Guida|r")
  elseif src == "off" then P.auto.label:SetText("|cff888888Freccia: Spenta|r")
  else P.auto.label:SetText("|cff55ff55Freccia: Quest|r") end
  local dname = ActiveDungeon()
  P.dungeon.label:SetText(dname and "|cff55ff55Dungeon|r" or "Dungeon")
  local _, insideNow = ActiveDungeon()
  if dname and not insideNow then
    P.dprev:Show() P.dnext:Show()
    P.count:ClearAllPoints()
    P.count:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -52, -6)
  else
    P.dprev:Hide() P.dnext:Hide()
    P.count:ClearAllPoints()
    P.count:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -8, -6)
  end
  P.guide.label:SetText((db.panelMode == "guida" and not dname) and "|cff55ff55Guida|r" or "Guida")
  local specs = BuildSpecs()
  local y = -44
  for i, s in ipairs(specs) do
    local row = GetRow(i)
    row.spec = s
    row.left:SetText(s.left or "")
    row.right:SetText(s.right or "")
    local isQuest = s.kind == "quest"
    local hasExp = isQuest or s.kind == "group"
    if hasExp then
      local open = (isQuest and s.exp) or (s.kind == "group" and not s.collapsed)
      row.exp.text:SetText(open and "|cffcccccc-|r" or "|cffcccccc+|r")
      row.exp:Show()
    else
      row.exp:Hide()
    end
    if isQuest then
      row.hide.text:SetText(s.q.tracked and "|cffaa6666x|r" or "|cff66aa66+|r")
      row.hide:Show()
    else
      row.hide:Hide()
    end
    row.left:ClearAllPoints()
    row.left:SetPoint("LEFT", row, "LEFT", hasExp and 15 or 2, 0)
    row.right:ClearAllPoints()
    row.right:SetPoint("RIGHT", row, "RIGHT", isQuest and -16 or -2, 0)
    row.left:SetWidth((s.right and s.right ~= "") and (PANEL_W - 110) or (PANEL_W - 30))
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, y)
    if s.kind == "sep" then row.left:SetPoint("LEFT", row, "LEFT", 2, -2) end
    row:Show()
    y = y - LINE_H
  end
  for i = table.getn(specs) + 1, table.getn(rows) do
    rows[i].spec = nil
    rows[i]:Hide()
  end
  panel:SetHeight(-y + 6)
  panel:Show()
end

PanelTip = function(row, s)
  if s.kind == "quest" then
    local q = s.q
    local lines = { q.title }
    for _, o in ipairs(q.objectives) do
      table.insert(lines, (o.done and "|cff55ff55" or "|cffdddddd") .. o.text .. "|r")
    end
    if q.dist then table.insert(lines, "|cff9fd0ff" .. Round(q.dist) .. " yd " .. Compass(q.dx, q.dy) .. (q.pzone and q.pzone ~= here.zone and (" (" .. q.pzone .. ")") or "") .. "|r") end
    if q.ignota then
      table.insert(lines, "|cffaaaaaaQuest di Keldurn, non e' nel database. Grafite impara chi te l'ha data e")
      table.insert(lines, "|cffaaaaaadove fai progressi: la prossima volta la freccia sapra' dove andare.|r")
    end
    table.insert(lines, "|cff80ff80Clic: freccia su questa quest (di nuovo: automatica)|r")
    table.insert(lines, "|cff80ff80+/- o clic destro: obiettivi|r")
    table.insert(lines, "|cff80ff80x: " .. (q.tracked and "nascondi la quest" or "rimettila") .. "|r")
    ShowTip(row, lines, "ANCHOR_LEFT")
  elseif s.kind == "group" then
    if s.name == "#nascoste" then
      ShowTip(row, { "Quest nascoste", "Clic: mostra / nascondi l'elenco", "Su ogni quest, + la rimette nel pannello" }, "ANCHOR_LEFT")
    else
      ShowTip(row, { s.name, "Clic: apri / chiudi il gruppo",
        "Clic destro: la freccia automatica sceglie prima le quest di questa zona" .. (DB().focusZone == s.name and " (attivo: clic destro per toglierlo)" or "") }, "ANCHOR_LEFT")
    end
  elseif s.kind == "aq" then
    local a = s.q
    local lines = { a.title, "Livello " .. (a.level or "?") .. ", si prende dal " .. (a.attain or "?") }
    if a.part then table.insert(lines, "|cffaaaaaa" .. a.part .. "|r") end
    if a.aim ~= "" then table.insert(lines, a.aim) end
    if a.location ~= "" then table.insert(lines, "|cff9fd0ffDa: " .. a.location .. "|r") end
    if a.prequest ~= "" and a.prequest ~= "No" then table.insert(lines, "|cffffcc00Prima: " .. a.prequest .. "|r") end
    if a.note ~= "" then table.insert(lines, "|cffcccccc" .. a.note .. "|r") end
    table.insert(lines, a.x and "|cff80ff80Clic: freccia su chi la da'|r" or "|cff888888(coordinate non indicate)|r")
    ShowTip(row, lines, "ANCHOR_LEFT")
  elseif s.kind == "gstep" then
    local g = X.GuideCurrent and X.GuideCurrent()
    local st = g and g.steps[s.step]
    if st then
      local lines = { "Passo " .. (st.n or s.step) }
      for _, l in ipairs(X.Wrap(st.text, 50)) do table.insert(lines, l) end
      if st.x then table.insert(lines, "|cff9fd0ff" .. (st.zone or "?") .. " " .. st.x .. "," .. st.y .. "|r") end
      table.insert(lines, "|cff80ff80Clic: diventa il passo attuale|r")
      ShowTip(row, lines, "ANCHOR_LEFT")
    end
  elseif s.kind == "boss" then
    local b = s.boss
    local lines = { b.name, "Livello " .. (b.lvl or "?") .. (b.opt and ", opzionale" or "") }
    if b.atlas then table.insert(lines, "|cff88ccffNumero " .. b.atlas .. " sulla mappa" .. (b.atlasMap and (" (" .. b.atlasMap .. ")") or "") .. "|r") end
    if b.note ~= "" then table.insert(lines, "|cffcccccc" .. b.note .. "|r") end
    local n = 0
    local loot = X.LootFor and X.LootFor(b)
    if loot and table.getn(loot) > 0 then
      table.insert(lines, "|cffffd200Bottino:|r")
      for _, it in ipairs(loot) do
        if n >= 10 then break end
        n = n + 1
        table.insert(lines, it.text .. " |cffaaaaaa" .. (it.chance or "") .. "|r")
      end
    end
    for _, d in ipairs(n == 0 and b.drops or {}) do
      if n >= 8 then break end
      n = n + 1
      if n == 1 then table.insert(lines, "|cffffd200Drop:|r") end
      local pct = d.chance >= 1 and string.format("%d%%", Round(d.chance)) or string.format("%.1f%%", d.chance)
      table.insert(lines, ItemText(d.id) .. " |cffaaaaaa" .. pct .. "|r")
    end
    if n == 0 then table.insert(lines, "|cff888888drop non presenti nel database|r") end
    table.insert(lines, "|cff80ff80Clic: segna come ucciso / vivo|r")
    ShowTip(row, lines, "ANCHOR_LEFT")
  end
end

PanelClick = function(s, button)
  local db = DB()
  if s.kind == "group" then
    if s.name == "#nascoste" then
      db.showUntracked = not db.showUntracked
    elseif button == "RightButton" then
      db.focusZone = (db.focusZone ~= s.name) and s.name or nil
      db.collapsed[s.name] = false
      Print(db.focusZone and ("la freccia automatica sceglie prima le quest di: " .. s.name) or "la freccia automatica sceglie di nuovo tra tutte le zone.")
      S.boardCache = nil
      ResolveTarget()
    else
      db.collapsed[s.name] = not s.collapsed
    end
  elseif s.kind == "quest" then
    local q = s.q
    if button == "LeftButton" and not Shift() then
      if S.target.mode == "quest" and S.target.title == q.title then
        SetAuto()
        Print("freccia: percorso automatico.")
      else
        FollowQuest(q.title)
        Print("freccia su: " .. q.title)
      end
      ResolveTarget()
    elseif button == "hide" or Shift() then
      if db.untracked[q.title] then
        db.untracked[q.title] = nil
        Print("seguo di nuovo: " .. q.title)
      else
        db.untracked[q.title] = true
        if S.target.mode == "quest" and S.target.title == q.title then SetAuto() end
        Print("non seguo piu': " .. q.title .. " (la ritrovi nel gruppo Nascoste in fondo)")
      end
      S.boardCache = nil
      ResolveTarget()
    else
      db.expanded[q.title] = not IsExpanded(q)
    end
  elseif s.kind == "aq" then
    local a = s.q
    if a.x and a.zone then
      SetTargetPoint(a.zone, a.x, a.y, a.giver)
      S.target.sub = a.title
      ResolveTarget()
      Print("freccia su " .. a.giver .. " (" .. a.title .. ")")
    else
      Print(a.title .. ": " .. (a.location ~= "" and a.location or "luogo non indicato"))
    end
  elseif s.kind == "gstep" then
    X.GuideSet(s.step)
    if db.arrowSource == "guida" then SetAuto() end
    ResolveTarget()
  elseif s.kind == "boss" then
    local run = db.run
    if run.zone ~= s.dungeon then db.run = { zone = s.dungeon, killed = {}, t = Now() } run = db.run end
    run.killed[s.boss.name] = not run.killed[s.boss.name] or nil
    run.t = Now()
  elseif s.kind == "more" then
    if s.action == "showhidden" then db.showUntracked = true
    elseif s.action == "resetrun" then db.run = { zone = ActiveDungeon(), killed = {}, t = Now() } Print("boss azzerati.")
    elseif s.action == "closepreview" then S.previewDungeon = nil S.previewInstance = nil
    elseif s.action == "dmap" and G.ShowDungeonMap then G.ShowDungeonMap(s.dungeon)
    elseif s.action == "hidehidden" then db.showUntracked = false
    elseif s.action == "gprev" then X.GuideMove(-1) ResolveTarget()
    elseif s.action == "gnext" then X.GuideMove(1) ResolveTarget()
    elseif s.action == "gsec" then
      X.GuideSection((button == "RightButton" or Shift()) and -1 or 1)
      ResolveTarget()
    elseif s.action == "gsource" then
      db.arrowSource = "guida" db.arrow = true SetAuto() ResolveTarget()
      Print("la freccia segue la guida.")
    end
  end
  UpdatePanel()
end

local function PlacePanel()
  panel:ClearAllPoints()
  local p = DB().panelPos
  if p and p.x and p.y then
    panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p.x, p.y)
  else
    panel:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -20, -330)
  end
end

P.auto:SetScript("OnClick", function()
  local db = DB()
  if db.arrowSource == "quest" then db.arrowSource = "guida"
  elseif db.arrowSource == "guida" then db.arrowSource = "off"
  else db.arrowSource = "quest" end
  db.auto = true
  db.arrow = true
  SetAuto()
  Print("la freccia segue: " .. (db.arrowSource == "quest" and "le quest" or (db.arrowSource == "guida" and "la guida" or "niente (spenta)")))
  ResolveTarget()
  UpdatePanel()
end)

P.guide:SetScript("OnClick", function()
  local db = DB()
  db.panelMode = (db.panelMode == "guida") and "quest" or "guida"
  S.previewDungeon = nil
  UpdatePanel()
end)

-- tutti i dungeon in ordine di livello
X.DungeonList = function()
  local list = {}
  for name, def in pairs(DUNGEONS) do
    local _, _, lo = string.find(def.levels, "(%d+)")
    table.insert(list, { name = name, lo = tonumber(lo) or 0 })
  end
  table.sort(list, function(a, b)
    if a.lo ~= b.lo then return a.lo < b.lo end
    return a.name < b.name
  end)
  return list
end

X.StepDungeon = function(delta)
  local list = X.DungeonList()
  local n = table.getn(list)
  local cur = 1
  for i, e in ipairs(list) do if e.name == S.previewDungeon then cur = i break end end
  cur = Mod(cur - 1 + delta, n) + 1
  S.previewDungeon = list[cur].name
  DB().lastDungeon = S.previewDungeon
  UpdatePanel()
end

P.dprev:SetScript("OnClick", function() X.StepDungeon(-1) end)
P.dnext:SetScript("OnClick", function() X.StepDungeon(1) end)

local function ToggleDungeon()
  local _, inside = ActiveDungeon()
  if inside then Print("sei dentro un dungeon: il pannello lo mostra gia'.") return end
  S.previewInstance = nil
  if S.previewDungeon then
    S.previewDungeon = nil
  else
    local db = DB()
    S.previewDungeon = db.lastDungeon or DungeonCandidates()[1] or X.DungeonList()[1].name
    db.lastDungeon = S.previewDungeon
  end
  UpdatePanel()
end
P.dungeon:SetScript("OnClick", ToggleDungeon)

G.SetHead = SetHead G.ToggleDungeon = ToggleDungeon

---------------------------------------------------------------------------
-- Esportati per i file successivi
---------------------------------------------------------------------------
G.ActiveDungeon = ActiveDungeon G.AtlasEntries = AtlasEntries G.Backdrop = Backdrop G.Button = Button
G.CheckRun = CheckRun G.DungeonCandidates = DungeonCandidates G.DungeonInfo = DungeonInfo G.MarkKilled = MarkKilled
G.P = P G.PlacePanel = PlacePanel G.QUALITY = QUALITY G.ShowTip = ShowTip
G.StripColors = StripColors G.UpdatePanel = UpdatePanel G.panel = panel
