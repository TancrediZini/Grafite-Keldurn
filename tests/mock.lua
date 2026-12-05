-- mock minimale dell'API WoW 1.12 per provare Grafite
local T = 100 -- tempo
function GetTime() return T end
function _advance(dt) T = T + dt end

-- Una verifica: se non torna, la prova si ferma con un errore e run_tests.py
-- la segna come ERRORE. Fino alla 0.9.8 le prove stampavano soltanto, e "OK"
-- voleva dire "nessun errore Lua", non "risultato giusto".
function _check(cond, msg)
  if not cond then error("verifica fallita: " .. tostring(msg), 2) end
end

local allFrames = {}

-- Metodi che questo client NON ha. Serve perche' qui sotto un metodo che non
-- esiste restituisce una funzione vuota, e cosi' il gioco finto non poteva
-- accorgersi che su Keldurn GameTooltip:GetUnit non c'e' (0.9.0, errore a
-- schermo dieci volte al secondo). Mettendoli qui, il nome vale nil davvero.
_noMethod = {}

local function newObj(kind, parent)
  local o = { _kind = kind, _shown = (kind ~= "Frame" and kind ~= "Button") or true, _scripts = {}, _points = {}, _w = 0, _h = 0, _parent = parent, _level = 1 }
  o._shown = true
  table.insert(allFrames, o)
  return setmetatable(o, { __index = function(t, k)
    if _noMethod[k] then return nil end
    local m = getmetatable(t).methods[k]
    if m then return m end
    return function() end
  end, methods = nil })
end
local M = {}
M.SetWidth = function(s, w) s._w = w end
M.SetAlpha = function(s, a) s._alpha = a end
M.GetAlpha = function(s) return s._alpha or 1 end
M.RegisterForClicks = function(s, a, b) s._clicks = { a, b } end
M.SetHeight = function(s, h) s._h = h end
M.GetWidth = function(s)
  if s._allpts and s._parent then return s._parent:GetWidth() end
  if s._fill then return s._fill.w end
  return s._w end
M.GetHeight = function(s)
  if s._allpts and s._parent then return s._parent:GetHeight() end
  if s._fill then return s._fill.h end
  return s._h end
-- come nel gioco: OnShow e OnHide quando il riquadro cambia davvero stato
M.Show = function(s)
  local was = s._shown
  s._shown = true
  if not was and s._scripts and s._scripts.OnShow then s._scripts.OnShow(s) end
end
M.Hide = function(s)
  local was = s._shown
  s._shown = false
  if was and s._scripts and s._scripts.OnHide then s._scripts.OnHide(s) end
end
M.IsShown = function(s) return s._shown end
M.IsVisible = function(s) return s._shown end
M.SetScript = function(s, k, f) s._scripts[k] = f end
M.GetScript = function(s, k) return s._scripts[k] end
M.SetPoint = function(s, a, rel, b, x, y) table.insert(s._points, {a, rel, b, x, y}) s._lastpt = {a, rel, b, x, y} end
M.ClearAllPoints = function(s) s._points = {} end
M.SetAllPoints = function(s) s._allpts = true end
M.SetTexture = function(s, t) s._tex = t end
M.GetTexture = function(s) return s._tex end
M.SetTexCoord = function(s, a, b, c, d) s._tc = {a, b, c, d} end
M.SetText = function(s, t) s._text = t end
M.GetText = function(s) return s._text end
-- larghezza finta di una scritta: i codici colore |cff... non si contano,
-- serve a provare il titolo che si accorcia quando non ci sta
M.GetStringWidth = function(s)
  local t = s._text or ""
  t = string.gsub(t, "|c%x%x%x%x%x%x%x%x", "")
  t = string.gsub(t, "|r", "")
  return string.len(t) * 6
end
M.GetLeft = function(s) return 100 end
M.GetTop = function(s) return 700 end
M.GetEffectiveScale = function() return 1 end
M.GetName = function(s) return s._name end
M.GetParent = function(s) return s._parent end
M.SetParent = function(s, p) s._parent = p end
M.GetPoint = function(s, i) local p = s._points[1] if p then return p[1], p[2], p[3], p[4], p[5] end end
M.GetChildren = function(s) local out = {} for _, f in ipairs(_allFrames) do if f._parent == s and (f._kind == "Frame" or f._kind == "Button" or f._kind == "Model") then table.insert(out, f) end end return unpack(out) end
M.GetObjectType = function(s) return s._kind end
M.IsObjectType = function(s, k) return s._kind == k end
M.GetModel = function(s) return s._model end
M.GetRegions = function(s) local out = {} for _, f in ipairs(_allFrames) do if f._parent == s and (f._kind == "Texture" or f._kind == "FontString") then table.insert(out, f) end end return unpack(out) end
M.GetFrameLevel = function(s) return s._level end
M.SetFrameLevel = function(s, l) s._level = l end
M.RegisterEvent = function(s, e) s._events = s._events or {} s._events[e] = true end
M.CreateTexture = function(s) local t = newObj("Texture", s) return t end
M.CreateFontString = function(s) local t = newObj("FontString", s) return t end
-- _noMethod: i metodi che questo client non ha (vedi sopra). Senza, qualunque
-- nome che comincia per maiuscola diventa una funzione vuota e un metodo che
-- in gioco non esiste qui sembra esserci.
local meta = { __index = function(t, k)
  if _noMethod[k] then return nil end
  if M[k] then return M[k] end
  if string.find(k, "^%u") then return function() end end
  return nil
end }
function CreateFrame(kind, name, parent)
  local o = { _name = name, _kind = kind, _shown = true, _scripts = {}, _points = {}, _w = 0, _h = 0, _parent = parent, _level = 1 }
  table.insert(allFrames, o)
  setmetatable(o, meta)
  if name then _G[name] = o end   -- come nel gioco: un riquadro con nome e un globale
  return o
end
-- redefine newObj with same metatable
newObj = function(kind, parent)
  local o = { _kind = kind, _shown = true, _scripts = {}, _points = {}, _w = 0, _h = 0, _parent = parent, _level = 1 }
  table.insert(allFrames, o)
  return setmetatable(o, meta)
end
M.CreateTexture = function(s) return newObj("Texture", s) end
M.CreateFontString = function(s) return newObj("FontString", s) end
_allFrames = allFrames

UIParent = CreateFrame("Frame")
UIParent._w, UIParent._h = 1920, 1080
WorldMapFrame = CreateFrame("Frame") WorldMapFrame._shown = false
MinimapCluster = CreateFrame("Frame")
Minimap = CreateFrame("Frame", "Minimap", MinimapCluster)
Minimap._w, Minimap._h = 140, 140
Minimap._zoom = 0
-- La freccia del giocatore, come nel gioco: un Model senza nome fra i figli
-- di Minimap, riconoscibile dal file del modello. Non e' un globale: la
-- 0.9.1 lo leggeva come tale (era un locale di pfQuest) e la freccia spariva.
-- Come su Keldurn (visto in gioco con /gf freccia prova): prima otto
-- "Rotating-MinimapArrow", le frecce dei compagni, ferme a 0, e solo la nona
-- e' quella del giocatore. Cercando "minimaparrow" e basta si prendeva la
-- prima delle otto (0.9.2-0.9.5).
for i = 1, 8 do
  local r = newObj("Model", Minimap)
  r._model = "Interface\\Minimap\\Rotating-MinimapArrow"
  r.GetFacing = function() return 0 end
end
_mmArrow = newObj("Model", Minimap)
_mmArrow._model = "Interface\\MiniMap\\MiniMapArrow"
_mmFacing = 1.25
_mmArrow.GetFacing = function() return _mmFacing end
function Minimap:GetZoom() return self._zoom end
function Minimap:SetZoom(z) self._zoom = z end
function Minimap:GetZoomLevels() return 6 end
MinimapBackdrop = CreateFrame("Frame", "MinimapBackdrop", MinimapCluster)
-- la cornice dorata: nel client vero e' una texture di Minimap, e resta visibile
-- anche con MinimapCluster nascosto perche' Grafite si porta dietro Minimap
_mmBorder = Minimap:CreateTexture()
_mmBorder:SetTexture("Interface\\Minimap\\UI-Minimap-Border")
_mmBlob = Minimap:CreateTexture()
_mmBlob:SetTexture("Interface\\Minimap\\ObjectIcons")

local function namedBtn(name, parent, w) local b = CreateFrame("Button", name, parent) b._w, b._h = w, w b._name = name return b end
_btns = { namedBtn("GameTimeFrame", MinimapCluster, 34), namedBtn("MiniMapTrackingFrame", MinimapBackdrop, 33),
  namedBtn("KeldurnDungeonFinderButton", Minimap, 32), namedBtn("pfMiniMapPin1", Minimap, 16), namedBtn("MinimapZoomIn", MinimapCluster, 32),
  namedBtn("AtlasButtonFrame", Minimap, 32) }
-- quello che Blizzard appende alla minimappa e che Grafite nasconde all'aggancio
_mmExtra = { CreateFrame("Button", "MinimapZoomOut", MinimapCluster), CreateFrame("Frame", "MinimapNorthTag", Minimap),
  CreateFrame("Frame", "MinimapBorderTop", MinimapCluster), CreateFrame("Button", "MinimapToggleButton", MinimapCluster),
  CreateFrame("Button", "MinimapZoneTextButton", MinimapCluster) }
_btns[2]._shown = false -- tracking nascosto finche' non attivo
function GetCVar(k)
  if k == "minimapZoom" then return "0" end
  if k == "minimapInsideZoom" then return "3" end
  -- come Keldurn: una CVar che non esiste da' errore (e l'errore si vede a
  -- schermo anche da dentro un pcall). Vedi core.lua, Facing().
  error("Couldn't find CVar named '" .. tostring(k) .. "'")
end
function UnitXP() return _xp or 1000 end
function UnitXPMax() return 11000 end
function UnitLevel() return 22 end
function GetContainerNumSlots(b) return b == 0 and 16 or 10 end
function GetContainerItemLink(b, s) if s <= 8 then return "x" end return nil end
function GetInventoryAlertStatus(s) if s == 5 then return 1 end return 0 end
function UnitIsDeadOrGhost() return _dead end
function UnitExists(u) return u == "party1" or (u == "mouseover" and _tipUnit ~= nil) end
function UnitClass() return "Warrior", "WARRIOR" end
RAID_CLASS_COLORS = { WARRIOR = { r = 0.78, g = 0.61, b = 0.43 } }
function GetMinimapZoneText() return "The Crossroads" end
function time() return 1000000 + GetTime() end
UIErrorsFrame = CreateFrame("Frame")
function PlaySound() _sound = true end

GameTooltip = CreateFrame("Frame")
-- Gli oggetti come sulla 1.12: il client conosce solo quelli che ha gia' in
-- memoria (_itemCache). SetHyperlink di uno sconosciuto da' un tooltip vuoto
-- e lo chiede al server; _serverReplies() fa arrivare le risposte.
_itemCache, _pending = {}, {}
function GetItemInfo(id)
  if _itemCache[id] then
    return "Oggetto " .. id, "item:" .. id .. ":0:0:0", 3, 1, "Armor", "Cloth", 1, "", "Interface\\Icons\\INV_Prova"
  end
  return nil
end
function _serverReplies() for id in pairs(_pending) do _itemCache[id] = true end _pending = {} end
GameTooltip.SetHyperlink = function(s, l)
  _link = l
  s._lines = {}
  local _, _, id = string.find(l, "item:(%d+)")
  id = tonumber(id)
  if id and _itemCache[id] then table.insert(s._lines, "[statistiche di " .. id .. "]")
  elseif id then _pending[id] = true end
end
-- quel tanto di tooltip che serve alle righe di avanzamento sui mostri
GameTooltip._lines = {}
-- niente GetUnit: il client di Keldurn non ce l'ha (vedi TipUnit in moduli.lua)
_noMethod.GetUnit = true
-- "npc": il PNG con cui stai parlando (dialoghi, quest, mercanti); vedi X.Misura
function UnitName(u) if u == "mouseover" then return _tipUnit end if u == "npc" then return _npc end return "Tu" end
GameTooltip.NumLines = function(s) return table.getn(s._lines) end
GameTooltip.AddLine = function(s, t) table.insert(s._lines, t) end
GameTooltip.AddDoubleLine = function(s, l, r) table.insert(s._lines, l .. "  ||  " .. (r or "")) end
GameTooltip.ClearLines = function(s) s._lines = {} end
-- La casella di scrittura della chat, come sulla 1.12: ChatFrameEditBox con
-- Insert. ChatEdit_InsertLink e' della 2.x e su Keldurn non c'e' (0.9.7):
-- per questo qui non c'e' piu'.
ChatFrameEditBox = CreateFrame("Frame")
ChatFrameEditBox._shown = false
ChatFrameEditBox._text = ""
ChatFrameEditBox.Insert = function(s, t) s._text = (s._text or "") .. t end
-- il titolo della quest nel dialogo (QUEST_DETAIL, QUEST_COMPLETE...)
function GetTitleText() return _questTitle end
function ChatFrame_OpenChat(t) ChatFrameEditBox._shown = true ChatFrameEditBox._text = t or "" end
_chat = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(s, m) table.insert(_chat, m) end }
SlashCmdList = {}

-- mondo
_player = { zone = "The Barrens", x = 0.50, y = 0.50, facing = 0 }
local zonesK = { "Ashenvale", "Durotar", "Mulgore", "The Barrens" }
local files = { ["The Barrens"] = "Barrens", Mulgore = "Mulgore", Durotar = "Durotar", Ashenvale = "Ashenvale" }
local mapC, mapZ = 1, 4
_setMapZoomCalls = 0
function GetMapZones(c) if c == 1 then return "Ashenvale", "Durotar", "Mulgore", "The Barrens" end return "Elwynn Forest" end
function GetCurrentMapContinent() return mapC end
function GetCurrentMapZone() return mapZ end
function SetMapZoom(c, z) mapC, mapZ = c, z _setMapZoomCalls = _setMapZoomCalls + 1 end
function SetMapToCurrentZone() mapC = 1 for i, n in ipairs(zonesK) do if n == _player.zone then mapZ = i end end end
function GetMapInfo() if mapC == 1 then return files[zonesK[mapZ]] end return "Elwynn" end
function GetPlayerMapPosition() if mapC == 1 and zonesK[mapZ] == _player.zone then return _player.x, _player.y end return 0, 0 end
function GetRealZoneText() return _player.zone end
function GetPlayerFacing() return _player.facing end
function UnitFactionGroup() return "Horde" end
function GetCursorPosition() return _cursor and _cursor[1] or 0, _cursor and _cursor[2] or 0 end
function IsShiftKeyDown() return _shift end
function IsMouseButtonDown() return _mouseDown end
function GetNumSkillLines() return 2 end
function GetSkillLineInfo(i) if i == 1 then return "Mining", nil, nil, 70 end return "Swords", nil, nil, 50 end
function GetDifficultyColor(l) return { r = 1, g = 1, b = 0 } end

-- registro quest
_log = {
  { header = true, title = "The Barrens" },
  { title = "Plainstrider Menace", level = 12, objs = { { "Plainstrider Beak: 3/7", false } } },
  { title = "Raptor Thieves", level = 15, objs = { { "Raptor Head: 12/12", true } }, complete = 1 },
  { title = "Rite of Vision", level = 10, objs = { { "Well Stone: 0/2", false } } },
  { header = true, title = "Wailing Caverns" },
  { title = "Leaders of the Fang", level = 22, objs = { { "Gem of Anacondra: 0/1", false } } },
}
function GetNumQuestLogEntries() return table.getn(_log) end
function GetQuestLogTitle(i) local q = _log[i] if not q then return nil end return q.title, q.level, nil, q.header, nil, q.complete end
function GetNumQuestLeaderBoards(i) return _log[i].objs and table.getn(_log[i].objs) or 0 end
function GetQuestLogLeaderBoard(j, i)
  local o = _log[i].objs[j]
  return o[1], o[3] or "item", o[2]
end

-- Niente pfQuest finto: dalla Fase 3 il database del mondo sta dentro
-- Grafite (data/db_*.lua) e le prove girano sui dati veri. I nomi delle
-- quest del registro qui sopra sono quelli veri di WoW: "Plainstrider
-- Menace" e' la 844, "Rite of Vision" ne ha tre e si sceglie dai nomi
-- degli obiettivi (vedi QuestID in database.lua).
FiloniDB = { nodes = { ["The Barrens"] = { { t = "Copper Vein", x = 0.505, y = 0.495, c = 3 }, { t = "Iron Deposit", x = 0.6, y = 0.6, c = 1 } } } }
-- Niente AtlasMaps ne' variabili Inst... finte: dalla 0.4.0 i dati di Atlas
-- e AtlasQuest stanno dentro Grafite (data/dati_atlas.lua, data/dati_aquest.lua)
-- e le prove girano su quelli veri.
function getglobal(n) return _G[n] end
-- buff e malus del gioco, in alto a destra come li mette Blizzard
for i = 1, 3 do
  local b = CreateFrame("Button", "BuffButton" .. i, UIParent)
  b:SetWidth(30) b:SetHeight(30)
  b:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -15 - (i - 1) * 34, -15)
end
local d = CreateFrame("Button", "DebuffButton1", UIParent)
d:SetWidth(30) d:SetHeight(30)
d:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -15, -60)

-- quante voci ha una tabella: comodo nelle prove sul database
function _conta(t) local n = 0 if type(t) == "table" then for _ in pairs(t) do n = n + 1 end end return n end
function UnitRace() return "Tauren", "Tauren" end
function GetXPExhaustion() return 3200 end
function GetBindLocation() return "Crossroads" end
function GetContainerItemCooldown(b, s) if _hsBag == b and _hsSlot == s then return _hsStart or 0, _hsDur or 0, 1 end return 0, 0, 1 end
_hsBag, _hsSlot = 0, 1
local oldLink = GetContainerItemLink
function GetContainerItemLink(b, s) if b == 0 and s == 1 then return "|cffffffff|Hitem:6948:0:0:0|h[Hearthstone]|h|r" end return oldLink(b, s) end
-- Niente AtlasLoot finto: dalla 0.5.0 il bottino dei boss e dentro Grafite.
KeldurnSellPriceDB = { prices = { [4865] = 5, [2589] = 13 } }
-- voli
function NumTaxiNodes() return 3 end
function TaxiNodeName(i) return ({ "Crossroads, The Barrens", "Thunder Bluff, Mulgore", "Ratchet, The Barrens" })[i] end
function TaxiNodeGetType(i) return i == 3 and "NONE" or "REACHABLE" end
-- Posizione sulla mappa dei voli del continente (0..1). Si ricava dalle zone
-- vere di Grafite: fino alla 0.9.9 Thunder Bluff aveva coordinate di zona
-- inventate e il suo volo cadeva fuori da Mulgore, a nord-ovest.
function TaxiNodePosition(i)
  local function at(zone, x, y)
    local w = Grafite.WORLD[zone]
    return (w[5] + x * w[3]) / 36799.81, (w[6] + y * w[4]) / 24533.20
  end
  if i == 1 then return at("The Barrens", 0.516, 0.303) end   -- Crossroads
  if i == 2 then return at("Thunder Bluff", 0.47, 0.50) end   -- Thunder Bluff
  return 0.6, 0.5
end
