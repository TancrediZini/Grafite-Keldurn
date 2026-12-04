-- L'atlante: una finestra a se' per mappe, boss, bottino e quest.
-- Prende il posto delle finestre di Atlas e AtlasLoot. Non deve toccare
-- ne' la minimappa ne' il pannello delle quest: si controlla anche questo.
local gf = SlashCmdList["GRAFITE"]
local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end

local atl = Grafite.atlante
print("finestra creata:", atl ~= nil, " visibile all'avvio:", atl and atl:IsShown())

-- i figli della finestra
local function kids(parent, kind)
  local out = {}
  for _, f in ipairs(_allFrames) do if f._parent == parent and f._kind == kind then table.insert(out, f) end end
  return out
end
local cols = {}
for _, f in ipairs(kids(atl, "Frame")) do
  if f._w == 180 then cols.list = f elseif f._w == 356 then cols.map = f elseif f._w == 192 then cols.side = f end
end
local function rows(col)
  local out = {}
  for _, f in ipairs(_allFrames) do
    if f._parent == col and f._kind == "Button" and f._shown then
      local l, r = "", ""
      for _, t in ipairs(_allFrames) do
        if t._parent == f and t._kind == "FontString" then
          if t._points and t._points[1] and t._points[1][1] == "LEFT" then l = t._text or "" else r = t._text or "" end
        end
      end
      table.insert(out, { f = f, txt = Grafite.StripColors(l), right = Grafite.StripColors(r) })
    end
  end
  return out
end
local function btn(label)
  for _, f in ipairs(kids(atl, "Button")) do
    for _, t in ipairs(_allFrames) do
      if t._parent == f and t._kind == "FontString" and Grafite.StripColors(t._text or "") == label and f._shown then return f end
    end
  end
end
local function titolo()
  for _, t in ipairs(_allFrames) do
    if t._parent == atl and t._kind == "FontString" and t._text and string.find(t._text, "^Atlante") then return t._text end
  end
end
local function mappa()
  for _, t in ipairs(_allFrames) do
    if t._parent == cols.map and t._kind == "Texture" and t._shown then return t._tex end
  end
end

-- /gf atlante wailing: la finestra si apre sul dungeon chiesto
gf("atlante wailing"); tick(2, 0.05)
print("aperta:", atl:IsShown(), " titolo:", Grafite.StripColors(titolo() or ""))
print("immagine:", mappa())
local lista = rows(cols.list)
print("dungeon in elenco:", table.getn(lista), " primo:", lista[1] and (lista[1].txt .. "  " .. lista[1].right))
local sel = 0
for _, r in ipairs(lista) do if string.find(r.txt, "Wailing") then sel = 1 end end
print("Wailing Caverns nell'elenco:", sel == 1)

-- i boss a destra, col numero di oggetti del bottino
local lato = rows(cols.side)
print("righe a destra:", table.getn(lato))
for i = 1, 3 do if lato[i] then print("  " .. lato[i].txt .. "   oggetti: " .. lato[i].right) end end

-- clic su un boss: compare il suo bottino
local bossRow
for _, r in ipairs(lato) do if string.find(r.txt, "Lady Anacondra") then bossRow = r.f end end
bossRow._scripts.OnClick(bossRow, "LeftButton")
local bott = rows(cols.side)
print("bottino di Lady Anacondra:", table.getn(bott))
for i = 1, 3 do if bott[i] then print("  " .. bott[i].txt .. "   " .. bott[i].right) end end
-- il tooltip usa il collegamento vero dell'oggetto. Mai visto in gioco: il
-- client lo chiede al server, e quando arriva il tooltip si rifa' da solo
local riga = bott[1].f
_link = nil
riga._scripts.OnEnter(riga)
print("collegamento al tooltip:", _link)
print("tooltip in attesa:", GameTooltip._lines[1], " | ", GameTooltip._lines[2])
print("si aspetta il server:", riga._scripts.OnUpdate ~= nil)
_check(_link == "item:10412:0:0:0", "il tooltip chiede l'oggetto vero (Belt of the Fang)")
_check(string.find(GameTooltip._lines[2] or "", "Mai visto", 1, true), "mai visto: si dice che si aspetta il server")
_check(riga._scripts.OnUpdate ~= nil, "mai visto: si resta in attesa della risposta")
_serverReplies()
riga._scripts.OnUpdate(riga, 0.3)
print("arrivato:", GameTooltip._lines[1], " attesa finita:", riga._scripts.OnUpdate == nil)
_check(GameTooltip._lines[1] == "[statistiche di 10412]", "arrivata la risposta: il tooltip vero")
_check(riga._scripts.OnUpdate == nil, "arrivata la risposta: l'attesa finisce")
riga._scripts.OnLeave(riga)
-- Maiusc+clic: nella casella di scrittura della chat (aperta se era chiusa),
-- non stampato in chat dove non si puo' mandare
local nchat = table.getn(_chat)
_shift = true
riga._scripts.OnClick(riga, "LeftButton")
_shift = false
print("casella aperta:", ChatFrameEditBox:IsVisible(), " testo:", ChatFrameEditBox._text)
print("niente stampato in chat:", table.getn(_chat) == nchat)
_check(ChatFrameEditBox:IsVisible(), "Maiusc+clic apre la casella della chat")
_check(string.find(ChatFrameEditBox._text, "|Hitem:10412:0:0:0|h[Belt of the Fang]|h", 1, true),
       "Maiusc+clic: il collegamento nella casella")
_check(table.getn(_chat) == nchat, "Maiusc+clic: niente stampato in chat")
-- col mouse su un oggetto mai visto si chiude l'atlante: l'attesa del server
-- si spegne, senza bisogno dell'OnLeave della riga (il gioco non lo garantisce)
local riga2 = bott[2].f
riga2._scripts.OnEnter(riga2)
_check(riga2._scripts.OnUpdate ~= nil, "mai visto: in attesa")
atl:Hide()
print("attesa dopo la chiusura:", riga2._scripts.OnUpdate ~= nil)
_check(riga2._scripts.OnUpdate == nil, "chiudendo l'atlante l'attesa si spegne")
atl:Show()

-- "< Boss" torna all'elenco
local back = btn("< Boss")
back._scripts.OnClick()
print("tornato ai boss:", table.getn(rows(cols.side)) > 3)

-- "Quest": le quest del dungeon, da AtlasQuest
btn("Quest")._scripts.OnClick()
local q = rows(cols.side)
print("quest di Wailing Caverns:", table.getn(q))
for i = 1, 3 do if q[i] then print("  " .. q[i].txt .. "   lv " .. q[i].right) end end
-- clic su una quest: le sue ricompense, con gli id di AtlasQuest
local rw
for k = 1, table.getn(q) do
  q[k].f._scripts.OnClick(q[k].f, "LeftButton")
  rw = rows(cols.side)
  if table.getn(rw) > 1 then print("quest aperta:", q[k].txt) break end
  btn("< Quest")._scripts.OnClick()
  q = rows(cols.side)
end
print("  " .. rw[1].txt)
for i = 2, table.getn(rw) do print("  " .. rw[i].txt) end
local premio = rw[2].f
_link = nil
premio._scripts.OnEnter(premio)
print("tooltip della ricompensa:", _link, " | ", GameTooltip._lines[2])
premio._scripts.OnLeave(premio)
ChatFrameEditBox._text = ""
_shift = true
premio._scripts.OnClick(premio, "LeftButton")
_shift = false
print("ricompensa nella chat:", ChatFrameEditBox._text)
_check(string.find(rw[1].txt, "^Ricompensa") and table.getn(rw) >= 2, "le ricompense della quest")
_check(_link == "item:6480:0:0:0", "il tooltip della ricompensa chiede l'oggetto vero")
_check(string.find(ChatFrameEditBox._text, "|Hitem:6480:", 1, true), "Maiusc+clic sulla ricompensa")
btn("< Quest")._scripts.OnClick()
print("tornato alle quest:", table.getn(rows(cols.side)) == table.getn(q))
_check(table.getn(rows(cols.side)) == table.getn(q), "< Quest torna all'elenco delle quest")
btn("Boss")._scripts.OnClick()

-- un altro dungeon dall'elenco
for _, r in ipairs(rows(cols.list)) do if string.find(r.txt, "Deadmines") then r.f._scripts.OnClick() end end
print("ora:", Grafite.StripColors(titolo() or ""), " ", mappa())
btn("Quest")._scripts.OnClick()
local dq = rows(cols.side)
print("quest dei Deadmines (Orda):", table.getn(dq), " ", dq[1] and dq[1].txt)
btn("Boss")._scripts.OnClick()

-- raid: Molten Core, coi suoi boss
btn("Raid")._scripts.OnClick()
for _, r in ipairs(rows(cols.list)) do if string.find(r.txt, "Molten Core") then r.f._scripts.OnClick() end end
print("raid:", Grafite.StripColors(titolo() or ""), " boss:", table.getn(rows(cols.side)))
_check(string.find(titolo() or "", "Molten Core", 1, true) and table.getn(rows(cols.side)) == 10,
       "il pulsante Raid porta ai raid, e Molten Core ha dieci boss")

-- campo di battaglia: niente boss, vale la legenda
btn("PvP")._scripts.OnClick()
for _, r in ipairs(rows(cols.list)) do if string.find(r.txt, "Warsong") then r.f._scripts.OnClick() end end
local leg = rows(cols.side)
print("Warsong Gulch:", Grafite.StripColors(titolo() or ""), " righe di legenda:", table.getn(leg))
print("  " .. (leg[1] and leg[1].txt or "-"))

-- /gf atlante chiude, e il pannello delle quest non e' stato toccato
local prima = table.getn(panelRows())
gf("atlante"); tick(2, 0.05)
print("chiusa:", not atl:IsShown(), " righe del pannello invariate:", table.getn(panelRows()) == prima)

-- il pulsante Dungeon della minimappa apre la finestra, non il pannello
local mini = find(function(f) return f._kind == "Frame" and f._w == 228 end)
local mb
for _, f in ipairs(_allFrames) do
  if f._kind == "Button" and f.tip and f.tip[1] == "Dungeon" then mb = f end
end
mb._scripts.OnClick(mb, "LeftButton"); tick(2, 0.05)
print("il pulsante Dungeon apre l'atlante:", atl:IsShown(),
      " pannello invariato:", table.getn(panelRows()) == prima)
mb._scripts.OnClick(mb, "LeftButton"); tick(2, 0.05)
print("e il secondo clic la chiude:", not atl:IsShown())
