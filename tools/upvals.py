"""Conta gli upvalue di ogni funzione dal bytecode Lua 5.1.
Keldurn usa il limite di Lua 5.0: 32 upvalue per funzione.
Uso: python tools/upvals.py dist/Grafite/core.lua 32   (un file per volta)
"""
import sys, struct, lupa.lua51 as L
lua = L.LuaRuntime(encoding=None)
src = open(sys.argv[1], 'rb').read()
dump = lua.eval('function(s) local f, e = loadstring(s) if not f then error(e) end return string.dump(f) end')(src)
b = bytes(dump); pos = 12
sizet = b[8]; intsz = b[7]
def rint():
    global pos; v = int.from_bytes(b[pos:pos+intsz], 'little'); pos += intsz; return v
def rsize():
    global pos; v = int.from_bytes(b[pos:pos+sizet], 'little'); pos += sizet; return v
def rstr():
    global pos; n = rsize(); s = b[pos:pos+n]; pos += n; return s
res = []
def func():
    global pos
    rstr(); line = rint(); rint()
    nups = b[pos]; pos += 4
    n = rint(); pos += 4 * n
    n = rint()
    for _ in range(n):
        t = b[pos]; pos += 1
        if t == 1: pos += 1
        elif t == 3: pos += 8
        elif t == 4: rstr()
    n = rint()
    for _ in range(n): func()
    n = rint(); pos += intsz * n
    n = rint()
    for _ in range(n): rstr(); rint(); rint()
    n = rint()
    for _ in range(n): rstr()
    res.append((nups, line))
func()
lim = int(sys.argv[2]) if len(sys.argv) > 2 else 32
bad = sorted([r for r in res if r[0] > lim], key=lambda r: r[1])
print("funzioni:", len(res), "upvalue massimi in una funzione:", max(r[0] for r in res), "(limite", lim, ")")
for n, line in bad: print("  TROPPI: funzione alla riga", line, "usa", n, "upvalue")
sys.exit(1 if bad else 0)
