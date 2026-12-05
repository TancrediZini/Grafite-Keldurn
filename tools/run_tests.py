"""Prove di Grafite in un ambiente di gioco finto (tests/mock.lua).

Uso:  python tools/run_tests.py            (tutte le prove)
      python tools/run_tests.py t14.lua    (t11.lua avvia l'addon, poi la prova scelta)
Ogni prova stampa cosa vede: pannello, freccia, mappa. Un errore Lua interrompe la prova.

Con i file separati ogni file e' un chunk a se': un nome preso da un altro file
senza importarlo diventa una lettura di globale che vale nil, e in gioco non da'
errore, smette solo di funzionare. Per questo le prove registrano ogni lettura di
globale sconosciuto e la segnalano.
"""
import os, sys
import lupa.lua51 as L

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import FILES, build

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
T = os.path.join(ROOT, "tests")
# t12.lua mancava (dal primo commit fino alla 0.9.9): non girava mai.
SUITES = [["t11.lua", "t12.lua"], ["t11.lua", "t13.lua"], ["t11.lua", "t14.lua"], ["t11.lua", "t15.lua"], ["t11.lua", "t16.lua"],
          ["t11.lua", "tatlas.lua"], ["t11.lua", "tfly.lua"], ["t11.lua", "tzoom.lua"], ["t11.lua", "ttitolo.lua"], ["t11.lua", "tcerchio.lua"], ["t11.lua", "tdati.lua"], ["t11.lua", "tistanze.lua"], ["t11.lua", "tatlante.lua"], ["t11.lua", "tdb.lua"], ["t11.lua", "tmisure.lua"], ["t11.lua", "tcalibra.lua"], ["t11.lua", "tvisti.lua"], ["t11.lua", "timpara.lua"], ["txp.lua"]]

# globali nuovi che l'addon ha il diritto di creare
ALLOWED_NEW = ("Grafite", "GrafiteDB", "SLASH_GRAFITE1", "SLASH_GRAFITE2")

# Globali che l'addon legge di proposito anche se non esistono. Ogni voce in
# piu' e' un buco: un import dimenticato con quel nome non verrebbe segnalato.
# Quindi solo i nomi che il codice legge davvero (ripulita nella 0.9.8: c'erano
# ancora quelli di pfQuest, Atlas e AtlasLoot, che Grafite non legge piu').
ALLOWED_MISSING = (
    # addon: pfQuest solo per dire all'avvio di spegnerlo; gli altri facoltativi
    "pfQuest", "pfDB", "FiloniDB", "KeldurnSellPriceDB",
    # API che il gioco finto non simula, o che su Keldurn possono mancare
    "IsIndoors", "MiniMapCompassRing", "GetQuestDifficultyColor",
    "CT_QuestLevels_oldGetQuestLogTitle",
    # della 2.x: sulla 1.12 di Keldurn non c'e', si legge solo come ripiego
    "ChatEdit_InsertLink",
)

# BuffButton...: i riquadri dei buff, cercati per nome perche' quanti e come
# si chiamano cambia da client a client (vedi /gf buff in minimappa.lua).
# (Fino alla 0.9.8 c'era anche "Inst", per le variabili globali di AtlasQuest:
# dalla 0.4.0 stanno in Grafite.AQUEST e non si leggono piu' come globali.)
ALLOWED_PREFIX = ("BuffButton", "DebuffButton", "TempEnchant")

# chiavi che le prove stesse creano
TEST_GLOBALS = ("event", "arg1", "panelDump", "arrowText", "panelRows", "IsControlKeyDown")

SPY = """
_missing = {}
setmetatable(_G, { __index = function(t, k)
  _missing[k] = (_missing[k] or 0) + 1
  return nil
end })
"""


def lua_files():
    """i file dell'addon, nell'ordine di caricamento"""
    return [os.path.join(ROOT, d, name) for d, name in FILES]


def run(files, quiet):
    lua = L.LuaRuntime(unpack_returned_tuples=True)
    G = lua.globals()
    lua.execute(open(os.path.join(T, "mock.lua"), encoding="utf-8").read())
    before = set(G.keys())
    lua.execute(SPY)
    # carica con il nome del file, cosi' gli errori dicono dove sono
    loader = lua.eval('function(code, name) local f, e = loadstring(code, name)'
                      ' if not f then error(e, 0) end return f end')
    for path in lua_files():
        loader(open(path, encoding="utf-8").read(), "@" + os.path.basename(path))()
    if quiet:
        lua.execute("print = function() end")
    for f in files:
        lua.execute(open(os.path.join(T, f), encoding="utf-8").read())
    if not quiet:
        for m in G._chat.values():
            print("CHAT:", m)
    leaked = sorted(str(k) for k in set(G.keys()) - before
                    if not str(k).startswith("_") and k not in TEST_GLOBALS)
    missing = sorted(str(k) for k in G._missing.keys()
                     if not str(k).startswith("_")
                     and str(k) not in ALLOWED_MISSING
                     and str(k) not in ALLOWED_NEW
                     and str(k) not in TEST_GLOBALS
                     and not str(k).startswith(ALLOWED_PREFIX))
    return leaked, missing


if __name__ == "__main__":
    if len(sys.argv) > 1:
        files = sys.argv[1:] if sys.argv[1] == "txp.lua" else ["t11.lua"] + sys.argv[1:]
        leaked, missing = run(files, quiet=False)
        if missing:
            print("GLOBALI LETTI E MAI DEFINITI (import dimenticato?):", ", ".join(missing))
        sys.exit(0)
    failed = 0
    for s in SUITES:
        try:
            leaked, missing = run(s, quiet=True)
            extra = [k for k in leaked if k not in ALLOWED_NEW]
            note = []
            if extra:
                note.append("globali creati: %s" % ", ".join(extra))
            if missing:
                note.append("import dimenticati: %s" % ", ".join(missing))
            if note:
                failed += 1
                print("MALE", " + ".join(s), "->", "; ".join(note))
            else:
                print("OK  ", " + ".join(s))
        except Exception as e:
            failed += 1
            print("ERRORE", " + ".join(s), "->", str(e).splitlines()[0])
    sys.exit(1 if failed else 0)
