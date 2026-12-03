-- Titolo del pannello che non va a capo, e trasparenza regolabile.
-- Nel gioco finto una lettera e' larga 6 punti: vedi GetStringWidth in mock.lua.
local function find(pred) for _, f in ipairs(_allFrames) do if pred(f) then return f end end end
local panel = find(function(f) return f._kind == "Frame" and f._w == 280 end)
local mini = find(function(f) return f._kind == "Frame" and f._w == 228 end)  -- MINI_W + 8

local fs = {}
for _, f in ipairs(_allFrames) do
  if f._kind == "FontString" and f._parent == panel then table.insert(fs, f) end
end
local head, count = fs[1], fs[2]

Grafite.SetHead("Ragefire Chasm |cffaaaaaa(13-18)|r", "boss 0/4")
print("titolo corto:  [" .. (head._text or "") .. "]  conteggio [" .. (count._text or "") .. "]")
print("  il conteggio non sta nel titolo:", string.find(head._text, "boss") == nil)

local lungo = "Dire Maul Est, biblioteca dei Capricorni |cffaaaaaa(55-60)|r"
Grafite.SetHead(lungo, "boss 0/14")
print("titolo lungo:  [" .. (head._text or "") .. "]  conteggio [" .. (count._text or "") .. "]")
print("  accorciato con i puntini:", string.find(head._text, "%.%.%.") ~= nil)
print("  la coda fra parentesi resta:", string.find(head._text, "55%-60") ~= nil)

-- la scritta accorciata deve stare nella larghezza concessa
local plain = string.gsub(head._text, "|c%x%x%x%x%x%x%x%x", "")
plain = string.gsub(plain, "|r", "")
print("  larghezza finta", string.len(plain) * 6, "su", head._w, "concessi:", string.len(plain) * 6 <= head._w)

Grafite.AlphaSet(60)
print("trasparenza 60 -> minimappa", mini._alpha, "pannello", panel._alpha)
Grafite.AlphaSet(100)
print("trasparenza 100 -> minimappa", mini._alpha, "pannello", panel._alpha)
Grafite.AlphaSet(5)
print("trasparenza 5 (sotto il minimo) -> minimappa", mini._alpha)
