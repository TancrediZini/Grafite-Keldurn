"""Costruisce Grafite: copia i file dell'addon, controlla i limiti di Lua 5.0 di Keldurn e crea lo ZIP.

Uso:  python tools/build.py
Richiede: pip install lupa
"""
import os, sys, shutil, zipfile, subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# I file dell'addon nell'ordine in cui il client li carica: lo stesso del .toc.
# I due file di dati vengono per primi perche' creano la tabella Grafite.
FILES = [
    ("data", "dati_zone.lua"),
    ("data", "dati_dungeon.lua"),
    ("data", "dati_atlas.lua"),
    ("data", "dati_aquest.lua"),
    ("data", "dati_bottino.lua"),
    ("data", "db_zone.lua"),
    ("data", "db_png.lua"),
    ("data", "db_oggetti.lua"),
    ("data", "db_quest.lua"),
    ("data", "db_drop.lua"),
    ("src", "core.lua"),
    ("src", "database.lua"),
    ("src", "percorso.lua"),
    ("src", "dungeon.lua"),
    ("src", "moduli.lua"),
    ("src", "atlante.lua"),
    ("src", "mappa.lua"),
    ("src", "minimappa.lua"),
    ("src", "eventi.lua"),
]
# copiati nello ZIP senza controlli
EXTRA = [("src", "Grafite.toc"), ("src", "lgpl.txt"), (".", "COPYING"), (".", "CREDITS.txt")]
# cartelle copiate tali e quali: le immagini delle mappe dei dungeon (28 MB)
TREES = ["Images"]

LOCAL_LIMIT = 200       # variabili locali nel blocco principale di un file (Lua 5.0)
UPVAL_LIMIT = 32        # upvalue per funzione (Lua 5.0)
MIN_MARGIN = 20         # quante locali devono restare libere in ogni file


def build():
    out = os.path.join(ROOT, "dist", "Grafite")
    if os.path.isdir(out):
        shutil.rmtree(out)
    os.makedirs(out)
    for d, name in FILES + EXTRA:
        shutil.copy(os.path.join(ROOT, d, name), os.path.join(out, name))
    for tree in TREES:
        src = os.path.join(ROOT, tree)
        if os.path.isdir(src):
            shutil.copytree(src, os.path.join(out, tree))
        else:
            print("manca la cartella %s: rifalla con python tools/estrai_atlas.py" % tree)
    return out


def free_locals(compile_err, src):
    """Quante altre variabili locali ci starebbero nel blocco principale del file.
    Ricerca binaria: aggiunge n locali e guarda se compila ancora."""
    def fits(n):
        if n == 0:
            return True
        extra = "\nlocal " + ",".join("zz%d" % i for i in range(n)) + "\n"
        return not compile_err(src + extra)

    hi = LOCAL_LIMIT + 10
    if fits(hi):
        return hi           # file piccolo: piu' spazio del limite stesso
    lo = 0
    while lo < hi:
        mid = (lo + hi + 1) // 2
        if fits(mid):
            lo = mid
        else:
            hi = mid - 1
    return lo


def check_toc():
    """Il .toc deve elencare gli stessi file, nello stesso ordine di FILES:
    e' il client a deciderne l'ordine di caricamento, e un ordine diverso fa
    trovare le tabelle vuote al file che le usa."""
    toc = os.path.join(ROOT, "src", "Grafite.toc")
    listed = [l.strip() for l in open(toc, encoding="utf-8")
              if l.strip() and not l.startswith("#")]
    expected = [name for _, name in FILES]
    if listed != expected:
        print("Grafite.toc non corrisponde a FILES in build.py:")
        print("  toc:      ", ", ".join(listed))
        print("  atteso:   ", ", ".join(expected))
        return False
    return True


def check(out):
    import lupa.lua51 as L
    lua = L.LuaRuntime()
    compile_err = lua.eval("function(s) local f, e = loadstring(s) return e end")
    ok = True
    print("%-20s %7s  %s" % ("file", "libere", "upvalue"))
    for _, name in FILES:
        path = os.path.join(out, name)
        src = open(path, encoding="utf-8").read()
        err = compile_err(src)
        if err:
            print("%-20s ERRORE di compilazione: %s" % (name, err))
            ok = False
            continue
        free = free_locals(compile_err, src)
        r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "upvals.py"),
                            path, str(UPVAL_LIMIT)],
                           capture_output=True, text=True)
        if r.returncode != 0:
            ok = False
        up = (r.stdout or r.stderr).strip().replace("\n", "\n" + " " * 29)
        print("%-20s %7d  %s" % (name, free, up))
        if free < MIN_MARGIN:
            print("  %s: restano solo %d locali libere (minimo %d): sposta qualcosa in una tabella"
                  % (name, free, MIN_MARGIN))
            ok = False
    return ok


def zipit():
    z = os.path.join(ROOT, "dist", "Grafite.zip")
    if os.path.exists(z):
        os.remove(z)
    with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED) as zf:
        base = os.path.join(ROOT, "dist")
        for dirpath, _, files in os.walk(os.path.join(base, "Grafite")):
            for name in files:
                full = os.path.join(dirpath, name)
                zf.write(full, os.path.relpath(full, base))
    print("creato", z)


if __name__ == "__main__":
    out = build()
    ok = check_toc() and check(out)
    zipit()
    sys.exit(0 if ok else 1)
