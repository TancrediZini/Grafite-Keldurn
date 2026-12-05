"""Costruisce Grafite: copia i file dell'addon, controlla i limiti di Lua 5.0 di Keldurn e crea lo ZIP.

Uso:  python tools/build.py
Richiede: pip install lupa
"""
import os, re, sys, shutil, zipfile, subprocess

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
    ("data", "db_cammina.lua"),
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


# ---------------------------------------------------------------------------
# Lua 5.0: le variabili di un ciclo for sono UNA per tutto il ciclo.
# Nel Lua 5.0 (lparser.c, forbody) le variabili del ciclo si dichiarano prima
# di entrare nel blocco del ciclo: una funzione creata dentro il ciclo non ha
# la sua copia, le condivide tutte, e quando viene chiamata dopo vede l'ultimo
# valore, che per un for ... in vale nil. Il Lua 5.1 delle prove (lupa) ne
# crea una per giro, quindi le prove non se ne accorgono: lo controlla la
# build. Visto in gioco nella 0.9.7: i pulsanti Dungeon/Raid/PvP dell'atlante
# davano "attempt to index a nil value" (c'era dalla 0.7.0).
# Si segnalano solo le funzioni conservate per dopo (SetScript, tabelle...):
# quelle passate a pcall o table.sort girano subito, nello stesso giro.
# Rimedio: dentro il ciclo, "local x = x" e la funzione usa quella.
# ---------------------------------------------------------------------------
TOKEN = re.compile(r"""
   (?P<comment>--\[\[.*?\]\]|--[^\n]*)
  |(?P<lstr>\[\[.*?\]\])
  |(?P<str>"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*')
  |(?P<name>[A-Za-z_][A-Za-z_0-9]*)
  |(?P<num>\d+(?:\.\d*)?(?:[eE][+-]?\d+)?)
  |(?P<op>\.\.\.|\.\.|==|~=|<=|>=|[^\sA-Za-z_0-9])
  """, re.S | re.X)
OPEN = ("function", "do", "if", "repeat")
CLOSE = ("end", "until")
IMMEDIATE = ("pcall", "xpcall", "sort")


def tokens(src):
    out, line, pos = [], 1, 0
    for m in TOKEN.finditer(src):
        line += src.count("\n", pos, m.start())   # a-capo dal token prima
        pos = m.start()
        kind = m.lastgroup
        if kind == "comment":
            continue
        out.append((kind, m.group(kind), line))
    return out


def match_end(tk, i):
    """indice del token che chiude il blocco aperto in tk[i]"""
    depth = 0
    for j in range(i, len(tk)):
        k, t, _ = tk[j]
        if k == "name" and t in OPEN:
            depth += 1
        elif k == "name" and t in CLOSE:
            depth -= 1
            if depth == 0:
                return j
    return len(tk) - 1


def caller(tk, i):
    """nome della funzione alla cui chiamata appartiene la funzione tk[i]"""
    depth = 0
    for j in range(i - 1, -1, -1):
        t = tk[j][1]
        if t == ")":
            depth += 1
        elif t == "(":
            if depth == 0:
                return tk[j - 1][1] if j > 0 and tk[j - 1][0] == "name" else None
            depth -= 1
        elif tk[j][0] == "name" and t in ("local", "end", "do", "then") and depth == 0:
            return None
    return None


def loop_closures(src):
    tk = tokens(src)
    found = []
    for i, (k, t, line) in enumerate(tk):
        if k != "name" or t != "for":
            continue
        names, j = [], i + 1
        while j < len(tk) and tk[j][1] not in ("in", "="):
            if tk[j][0] == "name" and tk[j][1] != "_":
                names.append(tk[j][1])
            j += 1
        while j < len(tk) and tk[j][1] != "do":
            j += 1
        stop = match_end(tk, j)
        f = j + 1
        while f < stop:
            # "local b = b" dentro il ciclo: da qui in poi b e' una per giro
            if tk[f][0] == "name" and tk[f][1] == "local":
                g = f + 1
                while g < stop and (tk[g][0] == "name" or tk[g][1] == ","):
                    if tk[g][1] in names:
                        names.remove(tk[g][1])
                    g += 1
            if tk[f][0] == "name" and tk[f][1] == "function":
                fend = match_end(tk, f)
                if caller(tk, f) not in IMMEDIATE:
                    # parametri della funzione: se ne ha uno con lo stesso nome, e' suo
                    p, params = f + 1, set()
                    while p < fend and tk[p][1] != ")":
                        if tk[p][0] == "name":
                            params.add(tk[p][1])
                        p += 1
                    for q in range(p, fend):
                        kq, tq, lq = tk[q]
                        if kq == "name" and tq in names and tq not in params \
                                and tk[q - 1][1] not in (".", ":"):
                            found.append((tk[f][2], tq))
                            break
                f = fend
            f += 1
    return found


# ---------------------------------------------------------------------------
# Lua 5.0: cose che esistono solo dal 5.1 in poi, o che il sandbox di WoW non
# ha. La build compila con lupa, cioe' col 5.1, che le accetta; il gioco no.
# Sui token, quindi quello che sta dentro le stringhe non conta (un "%d" in
# un formato va bene). Aggiunto nella 0.9.8 dopo i cicli: zero trovati, ma
# niente lo impediva.
# ---------------------------------------------------------------------------
STRING_METHODS = {"find", "sub", "gsub", "lower", "upper", "len", "rep", "format",
                  "byte", "char", "match", "gmatch", "reverse"}
NEW_FIELDS = {("string", "match"), ("string", "gmatch"), ("math", "huge"), ("math", "fmod"),
              ("table", "maxn"), ("table", "unpack"), ("table", "pack")}
NEW_CALLS = {"select", "require", "module", "load", "rawlen"}
NO_SANDBOX = {"os", "io", "debug", "coroutine", "dofile", "loadfile"}


def lua51_isms(src):
    tk = tokens(src)
    found = []
    for i, (k, t, line) in enumerate(tk):
        prev = tk[i - 1][1] if i else ""
        prev2 = tk[i - 2][1] if i > 1 else ""
        nxt = tk[i + 1][1] if i + 1 < len(tk) else ""
        if k == "op" and t == "#":
            found.append((line, "operatore # (lunghezza): usa table.getn o string.len"))
        elif k == "op" and t == "%":
            found.append((line, "operatore % (modulo): usa Mod"))
        elif k == "op" and t == "...":
            found.append((line, "...: nel 5.0 gli argomenti in piu' stanno in arg"))
        elif k == "name" and prev == "." and (prev2, t) in NEW_FIELDS:
            found.append((line, "%s.%s non c'e' nel 5.0" % (prev2, t)))
        elif k == "name" and prev == ":" and t in STRING_METHODS and nxt == "(":
            found.append((line, ":%s(): i metodi sulle stringhe sono del 5.1, usa string.%s" % (t, t)))
        elif k == "name" and t in NEW_CALLS and prev not in (".", ":") and nxt == "(":
            found.append((line, "%s() non c'e' nel 5.0 o in WoW" % t))
        elif k == "name" and t in NO_SANDBOX and prev not in (".", ":") and nxt in (".", "("):
            found.append((line, "%s non c'e' nel sandbox di WoW" % t))
        elif k in ("str", "lstr") and re.search(r"\\x[0-9a-fA-F]|\\z|\\u\{", t):
            found.append((line, "\\x, \\z o \\u{} in una stringa: sono del 5.2"))
    for m in re.finditer(r"\[=+\[", src):
        found.append((src.count("\n", 0, m.start()) + 1, "stringa lunga [=[: e' del 5.1"))
    return found


def check(out):
    import lupa.lua51 as L
    lua = L.LuaRuntime()
    compile_err = lua.eval("function(s) local f, e = loadstring(s) return e end")
    ok = True
    print("%-20s %7s  %s" % ("file", "libere", "upvalue"))
    for where, name in FILES:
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
        # solo il codice: i file di data/ sono tabelle generate, senza cicli
        for line, var in (loop_closures(src) if where == "src" else []):
            print("  %s:%d: funzione creata in un ciclo che usa \"%s\", la variabile del ciclo."
                  % (name, line, var))
            print("    Su Lua 5.0 e' una sola per tutto il ciclo e alla fine vale nil:"
                  " dentro il ciclo metti \"local %s = %s\"." % (var, var))
            ok = False
        for line, what in (lua51_isms(src) if where == "src" else []):
            print("  %s:%d: %s (il gioco ha il Lua 5.0)" % (name, line, what))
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
