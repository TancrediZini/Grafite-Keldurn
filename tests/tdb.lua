-- Fase 3: il database del mondo dentro Grafite.
-- Dal registro delle quest agli id, dagli id agli obiettivi, dagli obiettivi
-- alle coordinate. Niente pfQuest: i dati sono quelli di data/db_*.lua.
local G = Grafite
local gf = SlashCmdList["GRAFITE"]
local D = G.DATI
print("database caricato:", G.DBReady)
print("zone:", _conta(D.zone), " PNG:", _conta(D.png), " oggetti:", _conta(D.ogg),
      " quest:", _conta(D.quest), " oggetti con provenienza:", _conta(D.item))

-- il registro: titolo e livello -> id della quest
print("")
print("-- il registro --")
for _, e in ipairs(G.ReadLog()) do
  local t = D.questn[e.qid or 0]
  print(string.format("  [%d] %-22s lv %2d  id %s  (%s)  fatta: %s",
        e.idx, e.title, e.level, tostring(e.qid), tostring(t and t.T), tostring(e.complete)))
end

-- tre quest si chiamano "Rite of Vision": si deve scegliere dagli obiettivi
local tre = {}
for id, d in pairs(D.questn) do if d.T == "Rite of Vision" then table.insert(tre, id) end end
table.sort(tre)
print("quest che si chiamano Rite of Vision:", table.concat(tre, ", "))
print("scelta:", G.QuestID("Rite of Vision", 10, { ["well stone"] = true }), " (771: Well Stone, Ambercorn)")
_check(G.QuestID("Rite of Vision", 10, { ["well stone"] = true }) == 771, "Rite of Vision: dagli obiettivi si sceglie la 771")

-- i nodi, zona per zona
print("")
print("-- i nodi --")
local all = G.AllNodes()
local zone = {}
for z in pairs(all) do table.insert(zone, z) end
table.sort(zone)
for _, z in ipairs(zone) do
  local per = {}
  for _, n in ipairs(all[z]) do per[n.title] = (per[n.title] or 0) + 1 end
  local s = ""
  for t, c in pairs(per) do s = s .. t .. "=" .. c .. "  " end
  print(string.format("  %-22s (%4d) %3d nodi:  %s", tostring(D.zone[z]), z, table.getn(all[z]), s))
end

-- un nodo per bene
local barrens = G.DBZoneId("The Barrens")
print("")
print("The Barrens id:", barrens, " iarde:", table.concat(G.DBZoneYards(barrens), " x "))
local primo
for _, n in ipairs(all[barrens]) do if n.title == "Plainstrider Menace" and not primo then primo = n end end
print(string.format("primo nodo di Plainstrider Menace: %.1f, %.1f  %s  (%s)  gruppo di %s",
      primo.x, primo.y, tostring(primo.spawn), tostring(primo.kind), tostring(primo.n)))

-- la quest finita manda dal PNG che la chiude, non dagli obiettivi
local fine
for _, n in ipairs(all[barrens]) do if n.title == "Raptor Thieves" then fine = n end end
print("Raptor Thieves (fatta):", fine.kind, fine.spawn)
_check(fine.kind == "turnin" and fine.spawn == "Gazrog", "quest finita: si va da chi la chiude")

-- servizi e filoni dal nostro meta
local p = G.ZonePoints("The Barrens")
print("")
print("servizi noti nel Barrens:", table.getn(p.services), " filoni:", table.getn(p.mines))
local visti = {}
for _, s in ipairs(p.services) do visti[s.kind] = (visti[s.kind] or 0) + 1 end
local ks = {}
for k in pairs(visti) do table.insert(ks, k .. "=" .. visti[k]) end
table.sort(ks)
print("  " .. table.concat(ks, "  "))
print("icona del Copper Vein:", tostring(D.icone["Copper Vein"]))

-- quanti segnalini fa ogni strato: il limite e' 400 e i primi vincono
print("")
print("-- segnalini per strato (The Barrens) --")
local function conta(solo)
  for k in pairs(Grafite.DB().layers) do
    if k ~= "nomi" and k ~= "percorso" and k ~= "gruppo" then Grafite.DB().layers[k] = (k == solo) end
  end
  Grafite.InvalidatePins()
  return table.getn(Grafite.PinData and Grafite.PinData("The Barrens") or {})
end
for _, k in ipairs({ "quest", "nuove", "servizi", "filoni", "miniere", "punti" }) do
  print(string.format("  %-9s %4d", k, conta(k)))
end

-- le righe nel tooltip dei mostri: prima le scriveva pfQuest
print("")
print("-- tooltip dei mostri --")
local function tips(nome)
  local l = Grafite.QuestTips(nome)
  if not l then print("  " .. nome .. ": niente") return end
  for _, t in ipairs(l) do
    print(string.format("  %-22s %-24s %s %s", nome, t.title, tostring(t.item), tostring(t.prog)))
  end
end
tips("Ornery Plainstrider")
tips("Greater Plainstrider")
tips("Well Stone")
tips("Kolkar Drudge")
-- e il tooltip vero
-- su Keldurn GameTooltip:GetUnit non esiste: si passa da "mouseover"
print("GameTooltip:GetUnit c'e':", GameTooltip.GetUnit ~= nil, "(su Keldurn no)")
_tipUnit = "Ornery Plainstrider"
GameTooltip._shown = true
Grafite.X.TipScan()
print("chi e' sotto il mouse:", tostring(Grafite.X.TipUnit()))
print("righe aggiunte al tooltip:")
for _, l in ipairs(GameTooltip._lines or {}) do print("  " .. l) end
_check(GameTooltip.GetUnit == nil, "il gioco finto non ha GetUnit, come Keldurn")
_check(string.find(GameTooltip._lines[1] or "", "Plainstrider Menace", 1, true), "la quest sul tooltip del mostro")
-- il tooltip di un oggetto non si tocca: niente unita' sotto il mouse
_tipUnit = nil
GameTooltip._lines = {}
Grafite.X.TipScan()
print("righe sul tooltip di un oggetto:", table.getn(GameTooltip._lines))
_check(table.getn(GameTooltip._lines) == 0, "il tooltip di un oggetto non si tocca (aux, Bagshui)")
GameTooltip._shown = false

-- la freccia: senza GetPlayerFacing si ripiega sul Model senza nome fra i
-- figli di Minimap (la freccia del giocatore), e senza chiedere la CVar
-- rotateMinimap, che su Keldurn non esiste
print("")
print("-- direzione dello sguardo --")
local vero = GetPlayerFacing
GetPlayerFacing = function() return nil end
local trovata = Grafite.MinimapArrow()
print("freccia della minimappa trovata:", trovata == _mmArrow)
_check(trovata == _mmArrow, "la freccia e' la nona, non una delle otto Rotating-MinimapArrow")
-- non ci si fida della freccia finche' non la si vede girare almeno una
-- volta: una fonte che da' sempre lo stesso numero non vale niente
Grafite.S.moveFacing = nil
_mmFacing = 0
local f1 = Grafite.Facing()
local live1 = Grafite.FacingLive()
print("ferma a 0:      Facing() =", f1, " buona?", live1)
_mmFacing = 2
local f2 = Grafite.Facing()
local live2 = Grafite.FacingLive()
print("dopo che gira:  Facing() =", f2, " buona?", live2)
_check(f1 == 0 and not live1, "prima che giri la freccia non e' ancora creduta")
_check(f2 == 2 and live2, "appena gira, la freccia della minimappa vale")

-- e se non ci fosse nemmeno quella: la direzione del movimento
local suaFacing = _mmArrow.GetFacing
_mmArrow.GetFacing = function() return nil end
Grafite.S.moveFacing = nil
_player.x, _player.y = 0.50, 0.50
_advance(1)
Grafite.Here()
_player.y = 0.40                      -- dieci punti verso nord
_advance(1)
Grafite.Here()
local m = Grafite.S.moveFacing
print("direzione dal movimento (nord = 0):", m and (math.floor(m * 100 + 0.5) / 100))
print("Facing() ripiega sul movimento:", Grafite.Facing() == m)
_check(m and (math.abs(m) < 0.01 or math.abs(m - 2 * math.pi) < 0.01), "andando a nord la direzione e' 0")
_check(Grafite.Facing() == m, "senza freccia della minimappa vale il movimento")
_player.y = 0.50
_mmArrow.GetFacing = suaFacing
GetPlayerFacing = vero

-- La freccia del gioco e' un Model figlio di Minimap. Alzando Minimap per
-- agganciarla il Model restava al livello di prima, sotto le tessere di
-- Grafite: in gioco si vedeva sfocata sotto la mappa. Deve stare sopra tutto.
local sopra = Grafite.small.meLayer:GetFrameLevel()
print("freccia del gioco: livello", _mmArrow:GetFrameLevel(), " tessere e segnalini fino a", sopra)
_check(Grafite.small.docked and _mmArrow:GetFrameLevel() > sopra, "agganciata: la freccia del gioco sopra la mappa e i segnalini")
gf("mini")
_check(_mmArrow:GetFrameLevel() == 1, "sganciata: la freccia torna al suo livello")
gf("mini")
_check(_mmArrow:GetFrameLevel() > sopra, "riagganciata: di nuovo sopra")

-- la freccia del giocatore: sulla minimappa agganciata c'e' quella del
-- gioco, e Grafite non ne disegna una seconda; sulla mappa grande la disegna
-- Grafite, sopra i segnalini (le icone dei filoni le finivano sopra)
Grafite.small.zone = _player.zone
Grafite.DrawDynamic(Grafite.small)
print("freccia di Grafite sulla minimappa agganciata:", Grafite.small.player:IsShown())
_check(Grafite.small.docked and not Grafite.small.player:IsShown(), "minimappa agganciata: niente seconda freccia")
Grafite.big.zone = _player.zone
Grafite.DrawDynamic(Grafite.big)
print("freccia sulla mappa grande:", Grafite.big.player:IsShown())
_check(Grafite.big.player:IsShown(), "mappa grande: la freccia del giocatore")
_check(Grafite.big.meLayer:GetFrameLevel() - Grafite.big.pinLayer:GetFrameLevel() > 9,
       "la freccia sopra tutti i segnalini (arrivano a pinLayer + 9)")

-- buff e malus: la finestra di Grafite sta dove li mette il gioco
print("")
print("-- buff e malus --")
local function dove(n)
  local f = getglobal(n)
  if not f then return n .. ": non c'e'" end
  local p, rel, rp, x, y = f:GetPoint(1)
  return string.format("  %-14s %s di %s  %.0f, %.0f", n, p, tostring(rel == Grafite.mini and "mini" or "UIParent"), x, y)
end
print(dove("BuffButton1")); print(dove("DebuffButton1"))
local function appeso(n) local _, r = getglobal(n):GetPoint(1) return r end
gf("buff")
print(dove("BuffButton1")); print(dove("BuffButton3")); print(dove("DebuffButton1"))
_check(appeso("BuffButton1") == Grafite.mini and appeso("DebuffButton1") == Grafite.mini, "/gf buff: sotto la finestra")
gf("buff off")
print("dopo /gf buff off:")
print(dove("BuffButton1"))
_check(appeso("BuffButton1") ~= Grafite.mini, "/gf buff off: tornano dove li mette il gioco")
