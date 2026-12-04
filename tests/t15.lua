local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local panel = find(function(f) return f._kind == "Frame" and f._w == 280 end)
local function dump(label)
  print("== " .. label)
  local rs = {}
  for _, f in ipairs(_allFrames) do
    if f._parent == panel and f._kind == "Button" and f._h == 14 and f._shown then
      local t = {}
      if f.exp and f.exp._shown then table.insert(t, "[" .. (f.exp.text._text or "") .. "]") end
      for _, g in ipairs(_allFrames) do if g._parent == f and g._kind == "FontString" then table.insert(t, g._text or "") end end
      if f.hide and f.hide._shown then table.insert(t, "{" .. (f.hide.text._text or "") .. "}") end
      table.insert(rs, { y = f._lastpt[5], txt = table.concat(t, " | "), f = f })
    end
  end
  table.sort(rs, function(a, b) return a.y > b.y end)
  for _, r in ipairs(rs) do print("  " .. r.txt) end
  return rs
end
local function row(rs, txt) for _, r in ipairs(rs) do if string.find(r.txt, txt, 1, true) then return r.f end end end
local function plain(s) return (string.gsub(string.gsub(s or "", "|c%x%x%x%x%x%x%x%x", ""), "|r", "")) end
local function has(rs, txt)
  for _, r in ipairs(rs) do if string.find(plain(r.txt), txt, 1, true) then return plain(r.txt) end end
end
-- la posizione di una riga nel pannello (1 = la prima in alto)
local function pos(rs, txt)
  for i, r in ipairs(rs) do if string.find(plain(r.txt), txt, 1, true) then return i end end
end
local function chatHas(txt)
  for _, m in ipairs(_chat) do if string.find(plain(m), txt, 1, true) then return true end end
end
-- Attenzione: dopo ogni clic il pannello si ridisegna e le righe possono
-- scorrere. Si rilegge sempre il pannello prima di cliccare: fino alla 0.9.9
-- la prova cliccava con l'elenco vecchio, il primo clic destro finiva sulla
-- riga sbagliata, e la parte del focus non provava niente.
local rs = dump("gruppi iniziali")
_check(has(rs, "The Barrens (3)") and has(rs, "Wailing Caverns (1)") and not has(rs, "Leaders of the Fang"),
       "all'avvio Wailing Caverns e' chiuso")
-- apro gruppo Wailing Caverns
row(rs, "Wailing Caverns")._scripts.OnClick(row(rs, "Wailing Caverns"), "LeftButton"); tick(21, 0.05)
rs = dump("aperto WC")
_check(has(rs, "[22] Leaders of the Fang"), "clic sul gruppo: si apre")
-- nascondo Plainstrider con la x: la freccia passa a un'altra quest
row(rs, "Plainstrider").hide._scripts.OnClick(); tick(21, 0.05)
rs = dump("nascosta Plainstrider")
print("FRECCIA:", arrowText())
_check(has(rs, "The Barrens (2)") and has(rs, "Nascoste (1)"), "la x nasconde la quest e la mette fra le nascoste")
_check(string.find(plain(arrowText()), "ON Rite of Vision", 1, true), "nascosta la quest seguita, la freccia ne sceglie un'altra")
-- espando Raptor con +
row(rs, "Raptor").exp._scripts.OnClick(); tick(21, 0.05)
rs = dump("espansa Raptor")
_check(has(rs, "Consegna a Gazrog"), "il + apre la quest")
-- focus su gruppo Wailing Caverns (clic destro): il gruppo sale in cima
row(rs, "Wailing Caverns")._scripts.OnClick(row(rs, "Wailing Caverns"), "RightButton"); tick(21, 0.05)
rs = dump("focus WC")
print("FRECCIA:", arrowText())
_check(chatHas("la freccia automatica sceglie prima le quest di: Wailing Caverns"), "clic destro sul gruppo: focus")
_check(pos(rs, "Wailing Caverns (1)") == 1 and string.find(has(rs, "Wailing Caverns (1)"), "freccia qui", 1, true),
       "il gruppo col focus sta in cima e lo dice")
-- Il focus da' la precedenza, non l'esclusiva: Leaders of the Fang si fa
-- dentro il dungeon e non ha coordinate, quindi la freccia ripiega su una
-- quest che ne ha. (Fino alla 0.9.9 il messaggio diceva "solo".)
_check(string.find(plain(arrowText()), "ON Rite of Vision", 1, true), "focus su un gruppo senza coordinate: la freccia ripiega")
-- apro nascoste e rimetto Plainstrider
row(rs, "Nascoste")._scripts.OnClick(row(rs, "Nascoste"), "LeftButton"); tick(21, 0.05)
rs = dump("nascoste aperte")
_check(has(rs, "[12] Plainstrider Menace"), "aperto il gruppo Nascoste, la quest c'e'")
row(rs, "Plainstrider").hide._scripts.OnClick(); tick(21, 0.05)
rs = dump("rimessa")
_check(chatHas("seguo di nuovo: Plainstrider Menace") and has(rs, "The Barrens (3)"), "il + fra le nascoste la rimette")
-- tolgo il focus (di nuovo clic destro)
row(rs, "Wailing Caverns")._scripts.OnClick(row(rs, "Wailing Caverns"), "RightButton"); tick(21, 0.05)
rs = dump("senza focus")
_check(chatHas("la freccia automatica sceglie di nuovo tra tutte le zone"), "secondo clic destro: niente focus")
_check(not string.find(has(rs, "Wailing Caverns (1)") or "", "freccia qui", 1, true), "senza focus non si dice piu' freccia qui")
-- clic sinistro su una quest = freccia
row(rs, "Raptor")._scripts.OnClick(row(rs, "Raptor"), "LeftButton"); tick(21, 0.05)
print("FRECCIA:", arrowText())
_check(string.find(plain(arrowText()), "ON Raptor Thieves | consegna: Gazrog | 1345 yd N", 1, true), "clic sinistro: freccia sulla quest")
