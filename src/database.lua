---------------------------------------------------------------------------
-- Database: il motore che prende il posto di pfQuest (Fase 3).
--
-- I dati stanno in data/db_*.lua (database di pfQuest, di Shagu, MIT) dentro
-- la tabella Grafite.DATI. Qui c'e' il collegamento che prima faceva pfQuest:
--   registro delle quest -> id della quest -> obiettivi -> coordinate.
--
-- Quello che pfQuest fa in database.lua (SearchQuestID, SearchMobID,
-- GetQuestIDs) qui e' rifatto con due differenze volute:
--  - gli indici nome -> id si costruiscono una volta sola, invece di
--    scorrere diecimila nomi a ogni obiettivo;
--  - i nodi si ricalcolano solo quando il registro cambia, non a ogni giro.
---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Ogni file e' un chunk a se': quello che viene da un altro file passa
-- per la tabella Grafite. Vedi CLAUDE.md, "Struttura".
---------------------------------------------------------------------------
local G = Grafite
local S = G.S   -- stato condiviso e mutabile: vedi CLAUDE.md
local DATI = G.DATI
local Lower, Mod, Trim = G.Lower, G.Mod, G.Trim

---------------------------------------------------------------------------
-- Indici: nome -> id. Costruiti alla prima richiesta, non al caricamento:
-- all'avvio il client ha altro da fare.
---------------------------------------------------------------------------
local idx = {}

local function Index(kind)
  if idx[kind] then return idx[kind] end
  local t = {}
  local src = DATI and DATI[kind]
  if src then
    for id, name in pairs(src) do
      if type(name) == "string" then
        local k = Lower(name)
        if not t[k] then t[k] = {} end
        table.insert(t[k], id)
      end
    end
  end
  idx[kind] = t
  return t
end

-- tutti gli id che portano quel nome ("pngn", "oggn", "itemn")
local function Ids(kind, name)
  if not name or name == "" then return {} end
  return Index(kind)[Lower(name)] or {}
end

-- il nome di un PNG (id > 0) o di un oggetto del mondo (id < 0)
local function EntryName(entry)
  if not DATI or not entry then return nil end
  if entry < 0 then return DATI.oggn and DATI.oggn[-entry] end
  return DATI.pngn and DATI.pngn[entry]
end

-- le posizioni di un PNG o di un oggetto del mondo: { {x, y, zona}, ... }
local function EntryCoords(entry)
  if not DATI or not entry then return nil end
  local d
  if entry < 0 then
    d = DATI.ogg and DATI.ogg[-entry]
  else
    d = DATI.png and DATI.png[entry]
  end
  return d and d.c
end

local function EntryLevel(id)
  local d = DATI and DATI.png and DATI.png[id]
  return d and d.l
end

-- un PNG della mia fazione non si ammazza, gli si parla
local myFac
local function IsFriendly(id)
  local d = DATI and DATI.png and DATI.png[id]
  if not d or not d.f then return false end
  if not myFac then
    local f = UnitFactionGroup and UnitFactionGroup("player")
    myFac = (f == "Horde" and "H") or (f == "Alliance" and "A") or "-"
  end
  return string.find(d.f, myFac, 1, true) and true or false
end

local function ItemName(id)
  return DATI and DATI.itemn and DATI.itemn[id]
end

local function QuestTitle(id)
  local d = DATI and DATI.questn and DATI.questn[id]
  return d and d.T
end

local function ZoneName(id)
  return DATI and DATI.zone and DATI.zone[tonumber(id) or 0]
end

local zoneByName
local function ZoneId(name)
  if not name or not DATI or not DATI.zone then return nil end
  if not zoneByName then
    zoneByName = {}
    for id, n in pairs(DATI.zone) do
      if type(n) == "string" and not zoneByName[n] then zoneByName[n] = id end
    end
  end
  return zoneByName[name]
end

-- larghezza e altezza della zona in iarde (serve alla minimappa)
local function ZoneYards(id)
  return DATI and DATI.iarde and DATI.iarde[tonumber(id) or 0]
end

---------------------------------------------------------------------------
-- Maschere di razza e classe
--
-- Lua 5.0 non ha la libreria bit e nemmeno gli operatori: per sapere se un
-- bit e' accesso basta una divisione. Le maschere sono quelle del database.
---------------------------------------------------------------------------
local RACE_BIT = { Human = 1, Orc = 2, Dwarf = 4, NightElf = 8,
                   Scourge = 16, Tauren = 32, Gnome = 64, Troll = 128 }
local CLASS_BIT = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16,
                    SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024 }

local function HasBit(mask, bit)
  if not mask or not bit or bit == 0 then return true end
  return Mod(math.floor(mask / bit), 2) == 1
end

local myRace, myClass
local function MyBits()
  if not myRace then
    local _, r = UnitRace("player")
    local _, c = UnitClass("player")
    -- se la razza non si riconosce vale la maschera della fazione intera
    myRace = RACE_BIT[r or ""] or
             ((UnitFactionGroup and UnitFactionGroup("player")) == "Alliance" and 77 or 178)
    myClass = CLASS_BIT[c or ""] or 0
  end
  return myRace, myClass
end

---------------------------------------------------------------------------
-- Dal registro all'id della quest
--
-- Il registro da' titolo, livello e obiettivi; il database ha 4433 quest.
-- Il titolo basta quasi sempre; quando due quest si chiamano uguale vince
-- quella che corrisponde anche per livello, razza e classe. In mancanza di
-- meglio si tiene la prima: un id sbagliato fra due quest omonime sposta il
-- segnalino, non rompe niente.
---------------------------------------------------------------------------
local titleIdx
local function TitleIds(title)
  if not titleIdx then
    titleIdx = {}
    local qn = DATI and DATI.questn
    if qn then
      for id, d in pairs(qn) do
        if type(d) == "table" and d.T then
          local k = Lower(d.T)
          if not titleIdx[k] then titleIdx[k] = {} end
          table.insert(titleIdx[k], id)
        end
      end
    end
  end
  return titleIdx[Lower(title or "")] or {}
end

-- quanto una quest del database somiglia a quella del registro.
-- pfQuest confrontava le descrizioni lunghe con la distanza di Levenshtein;
-- qui bastano i nomi degli obiettivi, che il registro mostra e il database
-- conosce: piu' preciso e senza portarsi dietro due megabyte di testo.
local function Score(id, level, prace, pclass, want)
  local q = DATI.quest and DATI.quest[id]
  if not q then return -1 end
  local s = 1
  if level and q.l == level then s = s + 8 end
  if q.r and HasBit(q.r, prace) then s = s + 8 end
  if q.c and HasBit(q.c, pclass) then s = s + 8 end
  if want and q.o then
    local hit = 0
    if q.o.U then for _, u in ipairs(q.o.U) do
      if want[Lower(DATI.pngn[u] or "")] then hit = hit + 1 end
    end end
    if q.o.O then for _, o in ipairs(q.o.O) do
      if want[Lower(DATI.oggn[o] or "")] then hit = hit + 1 end
    end end
    if q.o.I then for _, it in ipairs(q.o.I) do
      if want[Lower(ItemName(it) or "")] then hit = hit + 1 end
    end end
    s = s + hit * 12
  end
  return s
end

local qidCache = {}

-- want: i nomi degli obiettivi del registro, in minuscolo (facoltativo)
local function QuestID(title, level, want)
  if not title then return nil end
  local key = title .. ":" .. tostring(level)
  local hit = qidCache[key]
  if hit ~= nil then
    if hit == false then return nil end
    return hit
  end
  local list = TitleIds(title)
  local n = table.getn(list)
  if n == 0 then qidCache[key] = false return nil end
  local best, bestScore = list[1], -1
  if n > 1 then
    local prace, pclass = MyBits()
    for _, id in ipairs(list) do
      local s = Score(id, level, prace, pclass, want)
      if s > bestScore then best, bestScore = id, s end
    end
  end
  qidCache[key] = best
  return best
end

---------------------------------------------------------------------------
-- Il registro: che quest ho, a che punto sono
--
-- Si legge con le API del gioco, senza toccare la selezione del registro.
-- Il risultato sta in cache e si rifa' solo quando il registro cambia:
-- QUEST_LOG_UPDATE arriva spesso, e scorrere il registro costa.
---------------------------------------------------------------------------
local LOG_SLAIN = "^(.+) slain: (%d+)/(%d+)$"
local LOG_COUNT = "^(.+): (%d+)/(%d+)$"

-- nome e avanzamento di una riga di obiettivo ("Kobold Vermin slain: 2/7")
local function ParseObjective(text)
  if not text or text == "" then return nil end
  local _, _, name, have, need = string.find(text, LOG_SLAIN)
  if not name then
    _, _, name, have, need = string.find(text, LOG_COUNT)
  end
  if not name then return Trim(text), nil, nil end
  return Trim(name), tonumber(have), tonumber(need)
end

local log, logT = nil, -100

local function ReadLog()
  local now = GetTime and GetTime() or 0
  if log and now - logT < 0.5 then return log end
  logT = now
  log = {}
  local n = GetNumQuestLogEntries and GetNumQuestLogEntries() or 0
  for i = 1, n do
    local title, level, _, isHeader, _, complete = GetQuestLogTitle(i)
    if title and not isHeader then
      local e = { idx = i, title = title, level = level or 0, obj = {} }
      local num = GetNumQuestLeaderBoards and GetNumQuestLeaderBoards(i) or 0
      local allDone = (num > 0)
      local want = {}
      for j = 1, num do
        local text, kind, done = GetQuestLogLeaderBoard(j, i)
        local name, have, need = ParseObjective(text)
        if have and need and have >= need then done = true end
        if not done then allDone = false end
        if name then want[Lower(name)] = true end
        table.insert(e.obj, { text = text or "", kind = kind, name = name,
                              have = have, need = need, done = done and true or false })
      end
      -- l'id si cerca dopo gli obiettivi: i loro nomi aiutano a scegliere
      -- fra due quest che si chiamano uguale (tre "Rite of Vision")
      e.qid = QuestID(title, level, want)
      e.complete = (complete == 1) or allDone or (num == 0) or false
      if complete == -1 then e.failed = true e.complete = false end
      table.insert(log, e)
    end
  end
  return log
end

-- gli id delle quest del registro, come li dava pfQuest: [indice] e [titolo]
local function QuestIDs()
  local byIdx, byTitle = {}, {}
  for _, e in ipairs(ReadLog()) do
    if e.qid then
      byIdx[e.idx] = e.qid
      byTitle[e.title] = e.qid
    end
  end
  return byIdx, byTitle
end

---------------------------------------------------------------------------
-- Dagli obiettivi alle coordinate: i nodi
--
-- Un nodo e' un punto sulla mappa di una zona:
--   { x, y, title, kind, qlogid, spawn, qlvl, qmin, desc }
-- kind e' "objective" (dove andare), "turnin" (chi chiude la quest) o
-- "giver" (chi la da'). Grafite li legge in percorso.lua e mappa.lua.
--
-- Si rifanno solo quando il registro cambia: Invalidate() li butta, il
-- primo che li chiede li ricostruisce.
---------------------------------------------------------------------------
local nodes = nil
-- [nome in minuscolo] = { { title = "...", prog = "3/7", item = "..." }, ... }
-- Serve al tooltip dei mostri: vedi X.TipScan in moduli.lua.
local tips = nil

local function Tip(name, base)
  if not name or name == "" then return end
  local k = Lower(name)
  local l = tips[k]
  if not l then l = {} tips[k] = l end
  for _, t in ipairs(l) do
    if t.title == base.title and t.item == base.item then return end
  end
  table.insert(l, { title = base.title, prog = base.prog, item = base.item })
end

local function Add(zoneId, node)
  if not zoneId or zoneId <= 0 or not node.x or not node.y then return end
  if not nodes[zoneId] then nodes[zoneId] = {} end
  table.insert(nodes[zoneId], node)
end

-- Una coordinata del database (mappa del 1.12) sulla mappa che il client di
-- Keldurn usa per quella zona: per quasi tutte le zone e' la stessa, per
-- alcune no (vedi MAPFIX in core.lua). Si converte qui, dove i dati entrano:
-- da qui in poi freccia, segnalini, percorso e distanze lavorano solo sulla
-- mappa del client, come la posizione del giocatore.
local function FixXY(zoneId, x, y)
  local zn = ZoneName(zoneId)
  if zn and G.FromDB then return G.FromDB(zn, x, y) end
  return x, y
end

-- Tutte le posizioni di un PNG o di un oggetto del mondo diventano nodi,
-- una per una: la freccia punta al punto piu' vicino e deve essere esatta.
-- Un mostro comune ne ha anche centocinquanta; a raggrupparli per disegnarli
-- pensa mappa.lua, che sa a che ingrandimento siamo.
local function AddEntry(entry, base)
  local coords = EntryCoords(entry)
  if not coords then return end
  local name = EntryName(entry)
  local lvl, talk
  if entry > 0 then
    lvl = EntryLevel(entry)
    talk = IsFriendly(entry) or nil
  end
  if base.kind == "objective" then Tip(name, base) end
  for _, c in ipairs(coords) do
    local node = {}
    for k, v in pairs(base) do node[k] = v end
    node.x, node.y = FixXY(c[3], c[1], c[2])
    node.spawn, node.level, node.talk = name, lvl, talk
    -- un PNG che si sposta: il punto e' solo indicativo (data/db_cammina.lua)
    if entry > 0 and DATI.cammina and DATI.cammina[entry] then node.cammina = true end
    Add(c[3], node)
  end
end

-- un oggetto: da chi cade (PNG, oggetti del mondo, tabelle condivise,
-- mercanti). La probabilita' finisce nella descrizione del nodo.
local MIN_DROP = 0

local function AddItem(itemId, base)
  local it = DATI.item and DATI.item[itemId]
  if not it then return end
  local name = ItemName(itemId)
  local function one(entry, chance, how)
    local b = {}
    for k, v in pairs(base) do b[k] = v end
    b.item = name
    b.droprate = chance
    b.vendor = (how == "V") or nil
    AddEntry(entry, b)
  end
  -- i mercanti non vanno nel tooltip dei mostri
  if it.U then for u, c in pairs(it.U) do if c >= MIN_DROP then one(u, c, "U") end end end
  if it.O then for o, c in pairs(it.O) do if c > 0 then one(-o, c, "O") end end end
  if it.R then
    for ref, c in pairs(it.R) do
      local r = DATI.refloot and DATI.refloot[ref]
      if r then
        if r.U then for u in pairs(r.U) do one(u, c, "U") end end
        if r.O then for o in pairs(r.O) do one(-o, c, "O") end end
      end
    end
  end
  if it.V then for u in pairs(it.V) do one(u, nil, "V") end end
end

-- gli obiettivi di una quest che il registro dice gia' fatti: i loro
-- segnalini non servono piu'. Si riconoscono dal nome nella riga.
local function DoneSets(e)
  local done = { U = {}, O = {}, I = {} }
  for _, o in ipairs(e.obj) do
    if o.done and o.name then
      if o.kind == "item" then
        for _, id in ipairs(Ids("itemn", o.name)) do done.I[id] = true end
      else
        for _, id in ipairs(Ids("pngn", o.name)) do done.U[id] = true end
        for _, id in ipairs(Ids("oggn", o.name)) do done.O[id] = true end
      end
    end
  end
  return done
end

local function AddQuest(e)
  local q = DATI.quest and DATI.quest[e.qid]
  if not q then return end
  local base = { title = e.title, qlogid = e.idx, qlvl = q.l, qmin = q.m }
  -- "3/7" per nome dell'obiettivo: il tooltip del mostro lo mostra
  local prog = {}
  for _, o in ipairs(e.obj) do
    if o.name and o.have and o.need then
      prog[Lower(o.name)] = o.have .. "/" .. o.need
    end
  end

  -- quest finita: conta solo chi la chiude
  if e.complete then
    local b = {}
    for k, v in pairs(base) do b[k] = v end
    b.kind = "turnin"
    if q.e then
      if q.e.U then for _, u in ipairs(q.e.U) do AddEntry(u, b) end end
      if q.e.O then for _, o in ipairs(q.e.O) do AddEntry(-o, b) end end
    end
    return
  end

  if not q.o then return end
  local done = DoneSets(e)
  local b = {}
  for k, v in pairs(base) do b[k] = v end
  b.kind = "objective"

  -- PNG da ammazzare
  if q.o.U then
    for _, u in ipairs(q.o.U) do
      if not done.U[u] then
        b.prog = prog[Lower(EntryName(u) or "")]
        AddEntry(u, b)
      end
    end
  end
  -- oggetti del mondo da usare
  if q.o.O then
    for _, o in ipairs(q.o.O) do
      if not done.O[o] then
        b.prog = prog[Lower(EntryName(-o) or "")]
        AddEntry(-o, b)
      end
    end
  end
  b.prog = nil
  -- oggetti da raccogliere: vanno cercati da chi li porta
  if q.o.I then
    for _, it in ipairs(q.o.I) do
      if not done.I[it] then
        b.prog = prog[Lower(ItemName(it) or "")]
        AddItem(it, b)
      end
    end
  end
  b.prog = nil
  -- oggetti richiesti per fare qualcosa (chiavi, bombe): dove si usano
  if q.o.IR then
    for _, it in ipairs(q.o.IR) do
      local req = DATI.itemreq and DATI.itemreq[it]
      if req then
        local b2 = {}
        for k, v in pairs(b) do b2[k] = v end
        b2.itemreq = ItemName(it)
        for who in pairs(req) do AddEntry(who, b2) end
      end
    end
  end
  -- posti dove bisogna andare
  if q.o.A then
    for _, a in ipairs(q.o.A) do
      local coords = DATI.atrig and DATI.atrig[a]
      if coords then
        for _, c in ipairs(coords) do
          local node = {}
          for k, v in pairs(b) do node[k] = v end
          node.x, node.y = FixXY(c[3], c[1], c[2])
          Add(c[3], node)
        end
      end
    end
  end
  -- zone da esplorare: il centro della zona
  if q.o.Z then
    for _, z in ipairs(q.o.Z) do
      local node = {}
      for k, v in pairs(b) do node[k] = v end
      node.x, node.y, node.spawn = 50, 50, ZoneName(z)
      Add(z, node)
    end
  end
end

-- Quest che il database non ha: Keldurn ne aggiunge di sue (Fase 4, 0.9.17).
-- I punti si imparano in gioco (X.Impara in moduli.lua) e stanno in
-- GrafiteDB.learned.quests[titolo]: chi la da', chi la chiude, dove sono
-- saliti i contatori degli obiettivi. Sono posizioni del giocatore, quindi
-- gia' sulla mappa del client: niente FixXY. Valgono solo per le quest che
-- il database non conosce.
local function AddLearned(e)
  local db = G.DB and G.DB()
  local learned = type(db) == "table" and type(db.learned) == "table" and db.learned.quests
  local L = type(learned) == "table" and learned[e.title]
  if type(L) ~= "table" then return end
  local function put(p, kind, spawn, guess)
    local zid = p and ZoneId(p.zone)
    if not zid then return end
    Add(zid, { title = e.title, qlogid = e.idx, qlvl = e.level, x = p.x, y = p.y,
               kind = kind, spawn = spawn, learned = true, guess = guess })
  end
  if e.complete then
    -- chi la chiude; se non lo sappiamo ancora, di solito e' chi l'ha data
    if L.turnin then put(L.turnin, "turnin", L.turnin.name)
    elseif L.giver then put(L.giver, "turnin", L.giver.name, true) end
    return
  end
  for _, o in ipairs(e.obj) do
    if not o.done and o.name and type(L.obj) == "table" then
      for _, p in ipairs(L.obj[Lower(o.name)] or {}) do put(p, "objective", o.name) end
    end
  end
end

local function Build()
  nodes, tips = {}, {}
  if not DATI or not DATI.quest then return nodes end
  for _, e in ipairs(ReadLog()) do
    if e.qid and not e.failed then AddQuest(e)
    elseif not e.failed then AddLearned(e) end
  end
  return nodes
end

local function AllNodes()
  if not nodes then Build() end
  return nodes
end

-- che quest vogliono questo PNG (o questo oggetto del mondo), e a che punto
local function QuestTips(name)
  if not nodes then Build() end
  return (name and tips[Lower(name)]) or nil
end

local function QuestNodes(zoneId)
  local all = AllNodes()
  return (zoneId and all[zoneId]) or {}
end

-- il registro e' cambiato: nodi e registro da rifare
local function Invalidate()
  nodes, tips = nil, nil
  log = nil
  logT = -100
end

---------------------------------------------------------------------------
-- Un oggetto: da chi cade. Serve al pannello dungeon e al cerca oggetti.
---------------------------------------------------------------------------
local function ItemSources(itemId)
  local out = {}
  local it = DATI and DATI.item and DATI.item[itemId]
  if not it then return out end
  if it.U then for u, c in pairs(it.U) do table.insert(out, { id = u, chance = c }) end end
  if it.R then
    for ref, c in pairs(it.R) do
      local r = DATI.refloot and DATI.refloot[ref]
      if r and r.U then for u in pairs(r.U) do table.insert(out, { id = u, chance = c }) end end
    end
  end
  return out
end

---------------------------------------------------------------------------
-- Esportati per i file successivi
---------------------------------------------------------------------------
G.DBIds = Ids
G.EntryName = EntryName
G.EntryCoords = EntryCoords
G.EntryLevel = EntryLevel
G.DBItemName = ItemName
G.DBQuestTitle = QuestTitle
G.DBZoneName = ZoneName
G.DBZoneId = ZoneId
G.DBZoneYards = ZoneYards
G.QuestID = QuestID
G.QuestIDs = QuestIDs
G.ReadLog = ReadLog
G.QuestNodes = QuestNodes
G.QuestTips = QuestTips
G.AllNodes = AllNodes
G.InvalidateDB = Invalidate
G.ItemSources = ItemSources
G.DBFriendly = IsFriendly
G.DBReady = (DATI and DATI.quest and DATI.png) and true or false
