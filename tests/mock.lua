-- mock minimale dell'API WoW 1.12 per provare Grafite
local T = 100 -- tempo
function GetTime() return T end
function _advance(dt) T = T + dt end

local allFrames = {}
local function newObj(kind, parent)
  local o = { _kind = kind, _shown = (kind ~= "Frame" and kind ~= "Button") or true, _scripts = {}, _points = {}, _w = 0, _h = 0, _parent = parent, _level = 1 }
  o._shown = true
  table.insert(allFrames, o)
  return setmetatable(o, { __index = function(t, k)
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
M.Show = function(s) s._shown = true end
M.Hide = function(s) s._shown = false end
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
M.GetChildren = function(s) local out = {} for _, f in ipairs(_allFrames) do if f._parent == s and (f._kind == "Frame" or f._kind == "Button") then table.insert(out, f) end end return unpack(out) end
M.GetObjectType = function(s) return s._kind end
M.GetRegions = function(s) local out = {} for _, f in ipairs(_allFrames) do if f._parent == s and (f._kind == "Texture" or f._kind == "FontString") then table.insert(out, f) end end return unpack(out) end
M.GetFrameLevel = function(s) return s._level end
M.SetFrameLevel = function(s, l) s._level = l end
M.RegisterEvent = function(s, e) s._events = s._events or {} s._events[e] = true end
M.CreateTexture = function(s) local t = newObj("Texture", s) return t end
M.CreateFontString = function(s) local t = newObj("FontString", s) return t end
local meta = { __index = function(t, k) if M[k] then return M[k] end if string.find(k, "^%u") then return function() end end return nil end }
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
function GetCVar(k) if k == "minimapZoom" then return "0" end if k == "minimapInsideZoom" then return "3" end end
function UnitXP() return _xp or 1000 end
function UnitXPMax() return 11000 end
function UnitLevel() return 22 end
function GetContainerNumSlots(b) return b == 0 and 16 or 10 end
function GetContainerItemLink(b, s) if s <= 8 then return "x" end return nil end
function GetInventoryAlertStatus(s) if s == 5 then return 1 end return 0 end
function UnitIsDeadOrGhost() return _dead end
function UnitExists(u) return u == "party1" end
function UnitClass() return "Warrior", "WARRIOR" end
RAID_CLASS_COLORS = { WARRIOR = { r = 0.78, g = 0.61, b = 0.43 } }
function GetMinimapZoneText() return "The Crossroads" end
function time() return 1000000 + GetTime() end
UIErrorsFrame = CreateFrame("Frame")
function PlaySound() _sound = true end

GameTooltip = CreateFrame("Frame")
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
function GetQuestLogLeaderBoard(j, i) local o = _log[i].objs[j] return o[1], "item", o[2] end

-- pfQuest
pfQuestConfig = { path = "Interface\\AddOns\\pfQuest" }
pfDatabase = { icons = { ["Copper Vein"] = "Interface\\AddOns\\pfQuest\\img\\tracking\\mines\\Copper" } }
pfDB = {
  minimap = { [17] = { 10133.34, 6756.25 }, [215] = { 5137.5, 3425.0 }, [14] = { 5287.5, 3525.0 } },
  zones = { loc = { [17] = "The Barrens", [215] = "Mulgore", [14] = "Durotar", [331] = "Ashenvale" } },
  meta = {
    flight = { [3615] = "H", [352] = "A" },
    innkeeper = { [3934] = "H" },
    mines = { [-1731] = 1, [-1732] = 65, [-2040] = 230 },
  },
  units = {
    data = {
      [3615] = { coords = { { 51.5, 30.3, 17, 300 } } },
      [352] = { coords = { { 52, 50, 17, 300 } } },
      [3934] = { coords = { { 52.0, 29.8, 17, 300 } } },
      [3671] = { coords = {}, lvl = "20", rnk = "1" }, [3669] = { coords = {}, lvl = "20" }, [3654] = { coords = {}, lvl = "22" },
    },
    loc = { [3615] = "Devrak", [352] = "Dungar Longdrink", [3934] = "Innkeeper Boorand Plainswind",
      [3671] = "Lady Anacondra", [3669] = "Lord Cobrahn", [3654] = "Mutanus the Devourer", [3655] = "Mad Magglish" },
  },
  items = { data = { [9739] = { U = { [3671] = 100 } }, [6629] = { U = { [3671] = 12.5 } }, [10441] = { U = { [3654] = 100 } }, [6463] = { U = { [3654] = 30 } }, [5] = { U = { [3] = 1 } } },
    loc = { [9739] = "Gem of Anacondra", [6629] = "Sporid Cape", [10441] = "Glowing Shard", [6463] = "Deep Fathom Ring" } },
  quests = { data = { [914] = { obj = { I = { 9739 } } } } },
  objects = {
    data = {
      [1731] = { coords = { { 55, 55, 17, 600 }, { 40, 60, 215, 600 } } },
      [1732] = { coords = { { 45, 45, 17, 600 } } },
      [2040] = { coords = { { 50.5, 50.5, 17, 600 } } },
    },
    loc = { [1731] = "Copper Vein", [1732] = "Tin Vein", [2040] = "Mithril Deposit" },
  },
}
local tex = "Interface\\AddOns\\pfQuest\\img\\"
pfQuest = { questlog = { [914] = { title = "Leaders of the Fang", qlogid = 6 } } }
pfMap = { nodes = { PFQUEST = {
  [17] = {
    ["53.0|52.0"] = { ["Plainstrider Menace"] = { x = 53.0, y = 52.0, qlogid = 2, QTYPE = "UNIT_OBJECTIVE", spawn = "Plainstrider", description = "Kill Plainstrider" } },
    ["60.0|40.0"] = { ["Plainstrider Menace"] = { x = 60.0, y = 40.0, qlogid = 2, QTYPE = "UNIT_OBJECTIVE", spawn = "Plainstrider" } },
    ["49.0|49.0"] = { ["Raptor Thieves"] = { x = 49.0, y = 49.0, qlogid = 3, QTYPE = "UNIT_OBJECTIVE", spawn = "Raptor" } },
    ["51.6|30.0"] = { ["Raptor Thieves"] = { x = 51.6, y = 30.0, qlogid = 3, QTYPE = "NPC_END", spawn = "Gazrog", texture = tex .. "complete_c" } },
    ["52.2|31.0"] = { ["Disciple of Naralex"] = { x = 52.2, y = 31.0, QTYPE = "NPC_START", spawn = "Mebok", texture = tex .. "available", qlvl = 22, qmin = 17 } },
    ["52.4|31.2"] = { ["Gray Quest"] = { x = 52.4, y = 31.2, QTYPE = "NPC_START", spawn = "Old", texture = tex .. "available", qlvl = 10, qmin = 5 } },
    ["55.0|35.0"] = { ["Plainstrider Menace"] = { x = 55.0, y = 35.0, qlogid = 2, QTYPE = "UNIT_OBJECTIVE", spawn = "Plainstrider", texture = tex .. "cluster_mob" } },
  },
  [215] = {
    ["40.0|60.0"] = { ["Rite of Vision"] = { x = 40, y = 60, qlogid = 4, QTYPE = "OBJECT_OBJECTIVE", spawn = "Well Stone" } },
  },
} } }
function pfMap:GetMapIDByName(n) for id, name in pairs(pfDB.zones.loc) do if name == n then return id end end end
function pfMap:GetMapNameByID(id) return pfDB.zones.loc[id] end

FiloniDB = { nodes = { ["The Barrens"] = { { t = "Copper Vein", x = 0.505, y = 0.495, c = 3 }, { t = "Iron Deposit", x = 0.6, y = 0.6, c = 1 } } } }
pfDB.zones.loc[718] = "Wailing Caverns"
AtlasMaps = {
  WailingCaverns = { ZoneName = { "Wailing Caverns", 718 }, Acronym = "WC",
    { "|cff6666ffA) Entrance" },
    { "|cff9999991) Disciple of Naralex", 2, 3678 },
    { "|cff9999992) Lord Cobrahn", 2, 3669 },
    { "|cff9999993) Lady Anacondra", 2, 3671 },
    { "|cff9999999) Mutanus the Devourer", 2, 3654 },
    { "" },
  },
  WailingCavernsEnt = { ZoneName = { "Wailing Caverns (Entrance)", 718 }, { "|cff6666ffA) Entrance" } },
  RagefireChasm = { ZoneName = { "Ragefire Chasm", 2437 } },
}
function getglobal(n) return _G[n] end
function UnitRace() return "Tauren", "Tauren" end
function GetXPExhaustion() return 3200 end
function GetBindLocation() return "Crossroads" end
function GetContainerItemCooldown(b, s) if _hsBag == b and _hsSlot == s then return _hsStart or 0, _hsDur or 0, 1 end return 0, 0, 1 end
_hsBag, _hsSlot = 0, 1
local oldLink = GetContainerItemLink
function GetContainerItemLink(b, s) if b == 0 and s == 1 then return "|cffffffff|Hitem:6948:0:0:0|h[Hearthstone]|h|r" end return oldLink(b, s) end
-- guida Atlas
AtlasMaps.HordeLeveling5 = { ZoneName = { "Horde Leveling Guide (20-21)" }, Location = { "Stonetalon Mountains" },
  { "|cffffffff01) run to malaka'jin (at 71.94)" }, { "" },
  { "|cffffffff02) accept blood feeders." }, { "" },
  { "|cffffffff03) turn in letter to jin'zil (74.97 in the cave)" }, { "|cffffffffaccept jin'zil's forest magic." }, { "" },
  { "|cffffffff15) turn in goblin invaders at 35.27 in the " }, { "|cffffffffbarrens accept shredding machines" }, { "" },
  { "|cffffffff16) hearth to xrs." },
}
AtlasMaps.HordeLeveling4 = { ZoneName = { "Horde Leveling Guide (18-20)" }, Location = { "The Barrens" }, { "|cffffffff01) do stuff at 52.30" } }
AtlasMaps.TaurenLeveling1 = { ZoneName = { "Tauren Leveling Guide (1-6)" }, Location = { "Mulgore" }, { "|cffffffff01) start 44.76" } }
AtlasMaps.UndeadLeveling1 = { ZoneName = { "Undead Leveling Guide (1-6)" }, Location = { "Tirisfal Glades" }, { "|cffffffff01) x 30.71" } }
AtlasMaps.AllianceX = { ZoneName = { "Alliance Leveling Guide (20-21)" }, { "|cffffffff01) nope 1.1" } }
-- AtlasQuest
Inst2Caption = "Wailing Caverns"
Inst2QAH = "2 Quests"
Inst2Quest1_HORDE = "1. Deviate Hides"
Inst2Quest1_HORDE_Level = "17"
Inst2Quest1_HORDE_Attain = "13"
Inst2Quest1_HORDE_Aim = "Nalpak wants 20 Deviate Hides."
Inst2Quest1_HORDE_Location = "Nalpak (Barrens - Wailing Caverns; |cffffff0047,36|cffffffff)"
Inst2Quest1_HORDE_Prequest = "No"
Inst2Quest2_HORDE = "2. Leaders of the Fang"
Inst2Quest2_HORDE_Level = "22"
Inst2Quest2_HORDE_Attain = "11"
Inst2Quest2_HORDE_Location = "Nara Wildmane (Thunder Bluff - Elder Rise; |cffffff0075,31|cffffffff)"
Inst2Quest2_HORDE_Prequest = "The Barrens Oases -> Nara Wildmane"
-- AtlasLoot
AtlasLootBossButtons = { WailingCaverns = { "", "", "WCLordCobrahn", "WCLadyAnacondra" } }
AtlasLoot_Data = { AtlasLootItems = { WCLadyAnacondra = { { 10412, "INV", "=q2=Belt of the Fang", "=ds=", "8.63%" }, { 0, "", "", "" }, { 5404, "INV", "=q1=Serpent's Shoulders", "", "58.61%" } } } }
KeldurnSellPriceDB = { prices = { [4865] = 5, [2589] = 13 } }
-- voli
pfDB.zones.loc[1638] = "Thunder Bluff"
function NumTaxiNodes() return 3 end
function TaxiNodeName(i) return ({ "Crossroads, The Barrens", "Thunder Bluff, Mulgore", "Ratchet, The Barrens" })[i] end
function TaxiNodeGetType(i) return i == 3 and "NONE" or "REACHABLE" end
function TaxiNodePosition(i)
  if i == 1 then return (14443.68 + 0.516 * 10133.33) / 36799.81, (11187.40 + 0.303 * 6756.25) / 24533.20 end
  if i == 2 then return (14635.0 + 0.47 * 1043.75) / 36799.81, (11558.0 + 0.50 * 695.83) / 24533.20 end
  return 0.6, 0.5
end
