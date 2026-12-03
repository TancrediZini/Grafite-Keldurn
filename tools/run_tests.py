"""Prove di Grafite in un ambiente di gioco finto (tests/mock.lua).

Uso:  python tools/run_tests.py            (tutte le prove)
      python tools/run_tests.py t14.lua    (t11.lua avvia l'addon, poi la prova scelta)
Ogni prova stampa cosa vede: pannello, freccia, mappa. Un errore Lua interrompe la prova.
"""
import os, sys
import lupa.lua51 as L

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
T = os.path.join(ROOT, "tests")
ADDON = os.path.join(ROOT, "dist", "Grafite", "Grafite.lua")
SUITES = [["t11.lua", "t13.lua"], ["t11.lua", "t14.lua"], ["t11.lua", "t15.lua"], ["t11.lua", "t16.lua"],
          ["t11.lua", "tatlas.lua"], ["t11.lua", "tfly.lua"], ["t11.lua", "tzoom.lua"], ["txp.lua"]]


def run(files, quiet):
    lua = L.LuaRuntime(unpack_returned_tuples=True)
    G = lua.globals()
    lua.execute(open(os.path.join(T, "mock.lua"), encoding="utf-8").read())
    before = set(G.keys())
    lua.execute(open(ADDON, encoding="utf-8").read())
    if quiet:
        lua.execute("print = function() end")
    for f in files:
        lua.execute(open(os.path.join(T, f), encoding="utf-8").read())
    if not quiet:
        for m in G._chat.values():
            print("CHAT:", m)
    leaked = sorted(str(k) for k in set(G.keys()) - before
                    if not str(k).startswith("_") and k not in ("event", "arg1", "panelDump", "arrowText", "panelRows", "IsControlKeyDown"))
    return leaked


if __name__ == "__main__":
    if len(sys.argv) > 1:
        files = sys.argv[1:] if sys.argv[1] == "txp.lua" else ["t11.lua"] + sys.argv[1:]
        run(files, quiet=False)
        sys.exit(0)
    failed = 0
    for s in SUITES:
        try:
            leaked = run(s, quiet=True)
            extra = [k for k in leaked if k not in ("GrafiteDB", "SLASH_GRAFITE1", "SLASH_GRAFITE2")]
            print("OK  " if not extra else "GLOBALI?", " + ".join(s), extra if extra else "")
        except Exception as e:
            failed += 1
            print("ERRORE", " + ".join(s), "->", str(e).splitlines()[0])
    sys.exit(1 if failed else 0)
