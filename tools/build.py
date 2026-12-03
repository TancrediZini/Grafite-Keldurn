"""Costruisce Grafite: unisce i sorgenti, controlla i limiti di Lua 5.0 di Keldurn e crea lo ZIP.

Uso:  python tools/build.py
Richiede: pip install lupa
"""
import os, sys, shutil, zipfile, subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PARTS = ["src_part1.lua", "src_part2.lua", "src_part3.lua", "src_part3b.lua",
         "src_part4.lua", "src_part5.lua", "src_part6.lua"]


def build():
    src = "".join(open(os.path.join(ROOT, "src", p), encoding="utf-8").read() for p in PARTS)
    world = open(os.path.join(ROOT, "data", "world.lua"), encoding="utf-8").read().rstrip()
    dungeons = open(os.path.join(ROOT, "data", "dungeons.lua"), encoding="utf-8").read().rstrip()
    src = src.replace("--@@WORLD@@", world).replace("--@@DUNGEONS@@", dungeons)
    out = os.path.join(ROOT, "dist", "Grafite")
    if os.path.isdir(out):
        shutil.rmtree(out)
    os.makedirs(out)
    with open(os.path.join(out, "Grafite.lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write(src)
    for extra in ("Grafite.toc", "lgpl.txt"):
        shutil.copy(os.path.join(ROOT, "src", extra), out)
    # la GPL vuole che la licenza accompagni il programma distribuito
    for extra in ("COPYING", "CREDITS.txt"):
        shutil.copy(os.path.join(ROOT, extra), out)
    return os.path.join(out, "Grafite.lua")


def check(path):
    import lupa.lua51 as L
    lua = L.LuaRuntime()
    compile_err = lua.eval("function(s) local f, e = loadstring(s) return e end")
    src = open(path, encoding="utf-8").read()
    err = compile_err(src)
    if err:
        print("ERRORE di compilazione:", err)
        return False
    # margine sulle 200 variabili principali (limite uguale in Lua 5.0)
    margin = 0
    for k in range(1, 80):
        extra = "\nlocal " + ",".join("zz%d" % i for i in range(k)) + "\n"
        if compile_err(src + extra):
            margin = k - 1
            break
    print("variabili principali libere:", margin, "(sotto 5: riorganizza in tabelle o do-block)")
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "upvals.py"), path, "32"])
    return r.returncode == 0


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
    path = build()
    ok = check(path)
    zipit()
    sys.exit(0 if ok else 1)
