-- Minimappa e mappa grande: tessere, segnalini, zoom, punti salvati, strati,
-- didascalie, e i comandi che cercano qualcosa di vicino.
local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local core = find(function(f) return f._events and f._events["QUEST_LOG_UPDATE"] end)
local function tick(n, dt) for i = 1, n do _advance(dt) core._scripts.OnUpdate(core, dt) end end
local gf = SlashCmdList["GRAFITE"]
local function plain(s) return (string.gsub(string.gsub(s or "", "|c%x%x%x%x%x%x%x%x", ""), "|r", "")) end
local function chatHas(txt)
  for _, m in ipairs(_chat) do if string.find(plain(m), txt, 1, true) then return true end end
end
-- minimappa
local mini = find(function(f) return f._kind == "Frame" and f._w == 228 end)
local smallv = find(function(f) return f._parent == mini and f._w == 220 and f._h == 220 end)
local function pins(view, pred)
  local n = 0
  for _, f in ipairs(_allFrames) do
    if f._kind == "Button" and f._shown and f._lastpt and f._lastpt[2] == view and f.data and (not pred or pred(f.data)) then
      n = n + 1
    end
  end
  return n
end
local function tilesOK(view, W, H)
  local n, ok = 0, true
  for _, f in ipairs(_allFrames) do
    if f._parent == view and f._kind == "Texture" and f._shown and f._tex and string.find(f._tex, "WorldMap") then
      n = n + 1
      for _, v in ipairs(f._tc) do if v < -1e-9 or v > 1 + 1e-9 then ok = false end end
      local x, y = f._lastpt[4], -f._lastpt[5]
      if x < -0.01 or y < -0.01 or x + f._w > W + 0.01 or y + f._h > H + 0.01 then ok = false end
    end
  end
  return n, ok
end
smallv._fill = { w = 220, h = 220 }
tick(10, 0.05)
local n, ok = tilesOK(smallv, 220, 220)
local miniPins = pins(smallv)
print("MINI: tessere", n, "ok", ok, "segnalini", miniPins, "altezza finestra", mini._h)
_check(n >= 1 and ok, "minimappa: tessere della zona dentro la vista, coordinate fra 0 e 1")
_check(miniPins > 0, "minimappa: ci sono segnalini")
local testi = {}
for _, f in ipairs(_allFrames) do if f._parent == mini and f._kind == "FontString" and f._text and f._text ~= "" then
  print("  testo:", f._text) testi[plain(f._text)] = true
end end
_check(testi["The Crossroads (The Barrens)"] and testi["50.0, 50.0"], "minimappa: sottozona, zona e coordinate")
-- zoom minimappa con rotella: piu' vicino, meno segnalini
smallv._scripts.OnMouseWheel(smallv, 1); smallv._scripts.OnMouseWheel(smallv, 1); tick(5, 0.05)
print("zoom minimappa:", Minimap._zoom, "segnalini", pins(smallv))
_check(Minimap._zoom == 2 and pins(smallv) < miniPins, "rotella sulla minimappa: zoom 2, meno segnalini")

-- mappa grande
gf(""); local win = find(function(f) return f._kind == "Frame" and f._w == 620 end)
local bigv = find(function(f) return f._parent == win and f._scripts.OnMouseWheel end)
bigv._fill = { w = 588, h = 384 }
tick(10, 0.05)
n, ok = tilesOK(bigv, 588, 384)
local bigPins = pins(bigv)
print("GRANDE: tessere", n, "ok", ok, "segnalini", bigPins)
_check(n == 12 and ok, "mappa grande: le 12 tessere della zona, dentro la vista")
-- nel Barrens fra quest, servizi e filoni i punti sono piu' di 400: vale il
-- limite MAX_PINS, e i primi (bersaglio, punti salvati, quest) vincono
_check(bigPins > 100 and bigPins <= 400, "mappa grande: tanti segnalini, ma non oltre il limite di 400")
-- etichette (Nomi)
local etichette = 0
for _, f in ipairs(_allFrames) do if f._kind == "FontString" and f._text and f._text ~= "" and f._parent and f._parent.data and f._parent._lastpt and f._parent._lastpt[2] == bigv and f._parent._shown then etichette = etichette + 1 end end
print("etichette coi nomi:", etichette)
_check(etichette > 0, "strato Nomi: i nomi dei mostri accanto ai segnalini")

-- punti salvati: Maiusc+clic destro sulla mappa, poi /gf salva
_cursor = { 100 + 294, 700 - 192 }; _shift = true
bigv._scripts.OnMouseDown(bigv, "RightButton"); _shift = false; tick(35, 0.05)
gf("salva Rari kodo"); gf("punti"); tick(35, 0.05)
local salvati = pins(bigv, function(d) return d.note end)
print("punti salvati sulla mappa:", salvati)
_check(chatHas("salvato \"Punto 1\"") and chatHas("salvato \"Rari kodo\""), "Maiusc+clic destro e /gf salva salvano un punto")
_check(salvati == 2, "i due punti salvati compaiono sulla mappa")

-- didascalia di un segnalino della quest: titolo, distanza, coordinate, cosa fa il clic
local lines = {}
GameTooltip.AddLine = function(s, t) table.insert(lines, t) end
for _, f in ipairs(_allFrames) do
  if f._kind == "Button" and f._shown and f._lastpt and f._lastpt[2] == bigv and f.data and f.data.quest == "Plainstrider Menace" then
    f._scripts.OnEnter() break
  end
end
local tip = plain(table.concat(lines, " / "))
print("DIDASCALIA:", tip)
_check(string.find(tip, "Plainstrider Menace", 1, true) and string.find(tip, " yd ", 1, true)
       and string.find(tip, "Maiusc+clic: segui la quest", 1, true), "didascalia del segnalino della quest")

-- Ctrl+clic cancella un punto, e /gf cancella l'altro
for _, f in ipairs(_allFrames) do if f._kind == "Button" and f._shown and f.data and f.data.note then _ctrl = true IsControlKeyDown = function() return true end f._scripts.OnClick() IsControlKeyDown = function() return false end break end end
gf("cancella Rari kodo"); gf("punti")
_check(chatHas("punto cancellato: Punto 1") and chatHas("punto cancellato: Rari kodo") and chatHas("nessun punto salvato"),
       "Ctrl+clic e /gf cancella tolgono i punti")

-- strati: spegnendoli tutti resta solo il bersaglio della freccia, che non
-- e' uno strato; riaccendendoli tornano. (I pulsanti si cercano dal tooltip:
-- fino alla 0.9.9 la prova li cercava larghi 66, erano diventati 62, e
-- questa parte non spegneva niente.)
local layerBtns = {}
for _, f in ipairs(_allFrames) do
  if f._parent == win and f._kind == "Button" and f.tip and f.tip[3] == "Clic: mostra / nascondi" then table.insert(layerBtns, f) end
end
_check(table.getn(layerBtns) == 9, "nove pulsanti degli strati sulla mappa grande")
for _, f in ipairs(layerBtns) do f._scripts.OnClick() end
tick(35, 0.05)
local spenti = pins(bigv)
print("tutti gli strati spenti, segnalini:", spenti)
_check(spenti <= 1, "strati spenti: resta al massimo il bersaglio della freccia")
for _, f in ipairs(layerBtns) do f._scripts.OnClick() end
tick(35, 0.05)
print("strati riaccesi, segnalini:", pins(bigv))
_check(pins(bigv) > 100, "strati riaccesi: i segnalini tornano")

gf("grigie"); tick(35, 0.05)
_check(chatHas("quest grigie visibili"), "/gf grigie")
gf("dungeon wailing"); gf("dungeon"); gf("dungeon zzz")
_check(chatHas("dungeon non trovato: zzz"), "/gf dungeon con un nome che non c'e'")
gf("mini"); print("dopo /gf mini: Minimap col cluster?", Minimap._parent == MinimapCluster, "cluster visibile", MinimapCluster._shown, "GameTimeFrame col cluster?", find(function(f) return f._name == "GameTimeFrame" end)._parent == MinimapCluster)
_check(Minimap._parent == MinimapCluster and MinimapCluster._shown
       and find(function(f) return f._name == "GameTimeFrame" end)._parent == MinimapCluster,
       "/gf mini: la minimappa del gioco torna com'era, pulsanti compresi")
gf("mini"); tick(5, 0.05); print("riattivata: Minimap nella mini?", Minimap._parent ~= MinimapCluster)
_check(Minimap._parent ~= MinimapCluster, "/gf mini di nuovo: Minimap torna dentro Grafite")
gf("info"); gf("info")
_check(chatHas("riga informazioni nascosta") and chatHas("riga informazioni visibile"), "/gf info nasconde e rimostra")
-- il maestro di volo piu' vicino a 50,50 e' quello di Camp Taurajo (44.4,
-- 59.2: 567 e 621 iarde, 842 in diagonale), non Devrak al Crossroads (~1350)
gf("volo")
_check(chatHas("Maestro di volo: Omusa Thunderhorn, 842 yd"), "/gf volo: il maestro di volo piu' vicino")
-- /gf nuove: dalla 0.9.0 non trova nessuna quest, perche' nella Fase 3 i
-- datori di quest non sono stati portati da pfQuest (vedi CLAUDE.md). Qui
-- nessuna verifica finche' non si decide come rimetterli.
gf("nuove")
gf("filone")
_check(chatHas("Copper Vein (Filoni), 61 yd"), "/gf filone: il filone registrato piu' vicino")
gf("reset"); gf("aiuto")
_check(chatHas("posizioni ripristinate") and chatHas("comandi (/gf oppure /grafite)"), "/gf reset e /gf aiuto")
tick(10, 0.05)
print("FINE OK")
