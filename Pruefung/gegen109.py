# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen109.py
"""Gegenproben zu 0.90.3: Charakter waehlen auf einer anderen Taste."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Klick/Klickzauber.lua"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen109-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
K = DATEIEN[0]
M = [
("null", None, None, None, False),
("wie bis 0.90.2: ziel bleibt target (der gemeldete Fehler)", K, '        if not BlizzLaesst(art, vorsatz, taste) then\n            d.typ = "macro"', '        if false then\n            d.typ = "macro"', True),
("auch der blosse Linksklick wird ein Makro", K, '    if art == "ziel" then return vorsatz == "" and taste == 1 end', '    if art == "ziel" then return false end', True),
("jede Linkstaste gilt als frei", K, '    if art == "ziel" then return vorsatz == "" and taste == 1 end', '    if art == "ziel" then return taste == 1 end', True),
("jede Taste ohne Vorsatz gilt als frei", K, '    if art == "ziel" then return vorsatz == "" and taste == 1 end', '    if art == "ziel" then return vorsatz == "" end', True),
("der Typ wird Makro, der Text fehlt", K, '            d.makrotext = ZIEL_MAKRO\n            d.ueberMakro = true', '            d.ueberMakro = true', True),
("ein anderes Makro", K, 'local ZIEL_MAKRO = "/target [@mouseover]"', 'local ZIEL_MAKRO = "/target"', True),
("das Menue gilt ueberall als wirksam", K, '    if art == "menue" then return vorsatz == "" and taste == 2 end', '    if art == "menue" then return true end', True),
("keine Warnung zum Menue", K, '        return "Das Menü öffnet das Spiel nur auf Rechts ohne Zusatztaste."', '        return nil', True),
("der Bericht verschweigt das Makro", K, '                    was = was .. " (über Makro " .. ZIEL_MAKRO .. ")"', '                    was = was .. ""', True),
("der Bericht warnt nicht", K, '                    was = was .. " -- WIRKT NICHT: das Spiel öffnet das Menü"', '                    was = was .. " -- das Spiel öffnet das Menü"', True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, p, a, b, soll in M:
    if soll is None: continue
    if a is not None:
        s = SRC[p]
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        open(p, "w", encoding="utf8", newline="\n").write(s.replace(a, b))
    rot = []
    for lauf in ("bindung",):
        r = subprocess.run("cd Pruefung && lua5.1 %s_dry.lua 2>&1" % lauf, shell=True, capture_output=True, text=True, env=env)
        if "FEHLER" in r.stdout or r.returncode != 0:
            rot += [l for l in r.stdout.splitlines() if "FEHLER" in l or "lua5.1:" in l][:1] or ["Abbruch"]
    if p: open(p, "w", encoding="utf8", newline="\n").write(SRC[p])
    if name == "null" and rot:
        print("Probefahrt auf dem unberuehrten Baum ist ROT -- nichts gemessen:", rot); sys.exit(2)
    gut = (len(rot) > 0) == soll
    if not gut: schlecht += 1
    print(("ok   " if gut else "STUMM/FALSCH "), name, "->", rot[:1])
print("schlecht:", schlecht)
