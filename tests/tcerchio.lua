-- La cornice dorata della minimappa non e' un riquadro: e' una texture di
-- Minimap, e Grafite si porta dietro Minimap quando lo aggancia. Il gioco finto
-- ne mette due (_mmBorder, la cornice; _mmBlob, una texture qualunque).
print("prima: cornice", _mmBorder:IsShown(), " altra texture", _mmBlob:IsShown())

local n = Grafite.HideRing(true)
print("texture di cornice trovate:", n)
print("  la cornice sparisce:", _mmBorder:IsShown() == false)
print("  la texture che non e' una cornice resta:", _mmBlob:IsShown() == true)

print("  i pulsanti di zoom di Blizzard spariscono:", MinimapZoomIn:IsShown() == false)
_check(n == 1 and not _mmBorder:IsShown() and _mmBlob:IsShown() and not MinimapZoomIn:IsShown(),
       "via la cornice e i pulsanti di Blizzard, resta il resto")
Grafite.HideRing(false)
print("  si puo' rimettere tutto:", _mmBorder:IsShown() == true, MinimapZoomIn:IsShown() == true)
_check(_mmBorder:IsShown() and MinimapZoomIn:IsShown(), "HideRing(false) rimette tutto")

-- /gf cerchio texture N: ripiego se la cornice non si chiama "border"
Grafite.RingTexture(2)
print("  texture 2 nascosta a mano:", _mmBlob:IsShown() == false)
print("  ricordata nei dati salvati:", GrafiteDB.hideRegions[2] == true)
_check(not _mmBlob:IsShown() and GrafiteDB.hideRegions[2] == true, "/gf cerchio texture 2: nascosta e ricordata")
Grafite.RingTexture(2)
print("  e rimessa:", _mmBlob:IsShown() == true, " dimenticata:", GrafiteDB.hideRegions[2] == nil)
_check(_mmBlob:IsShown() and GrafiteDB.hideRegions[2] == nil, "di nuovo: rimessa e dimenticata")

-- all'accesso successivo le scelte si riapplicano
Grafite.RingTexture(2)
_mmBlob:Show()
_mmBorder:Show()
Grafite.HideSaved()
print("  dopo un nuovo accesso: cornice", _mmBorder:IsShown(), " texture 2", _mmBlob:IsShown())
_check(not _mmBorder:IsShown() and not _mmBlob:IsShown(), "al nuovo accesso le scelte salvate si riapplicano")
