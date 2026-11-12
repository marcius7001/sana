# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen102.py
"""Gegenproben zu 0.85.0: die englischen Befehle."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Sana.lua"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen102-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
H = DATEIEN[0]
M = [
("null", None, None, None, False),
("Befehle werden nicht umgesetzt", H, '    befehl = BEFEHL_EN[befehl] or befehl\n', '', True),
("Zusatzwoerter werden nicht umgesetzt", H, '        rest = WORT_EN[rest] or rest\n', '', True),
("ein Befehl fehlt", H, 'scale = "skala", ', '', True),
("ein Befehl zeigt ins Leere", H, 'fonts = "schriften"', 'fonts = "schrift"', True),
("ein Befehl zeigt auf den falschen", H, 'health = "leben"', 'health = "auren"', True),
("ein Zusatzwort fehlt", H, 'repair = "richten", ', '', True),
("ein Unitframe fehlt", H, 'focus = "fokus", ', '', True),
("eine Seite fehlt", H, 'editmode = "anordnen", ', '', True),
("der Name eines Klickprofils wird uebersetzt", H, '    if befehl == "klickprofil" then\n        if rest == "page" then rest = "seite" end\n    else\n        rest = WORT_EN[rest] or rest\n    end', '    rest = WORT_EN[rest] or rest', True),
("clickprofile page geht nicht", H, '        if rest == "page" then rest = "seite" end\n', '', True),
("help ist deutsch", H, '        Hilfe(getippt == "help" and "en" or "de")', '        Hilfe("de")', True),
("hilfe folgt der Sprache", H, '        Hilfe(getippt == "help" and "en" or "de")', '        Hilfe(getippt == "help" and "en" or nil)', True),
("Unbekanntes immer deutsch", H, '        sprache = (L and L.Jetzt and L.Jetzt()) or "de"', '        sprache = "de"', True),
("die deutsche Hilfe verschweigt die englische", H, '    print("  English: /" .. S.BEFEHL .. " help")\n', '', True),
("die englische Hilfe vergisst einen englischen Befehl", H, '    print(b .. "opacity        -- fading; also a number in seconds (0 = hard)")\n', '', True),
("die englische Hilfe vergisst einen Befehl", H, '    print(b .. "preset         -- the starter profile; also: write, discard")\n', '', True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, p, a, b, soll in M:
    if soll is None: continue
    if a is not None:
        s = SRC[p]
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        open(p, "w", encoding="utf8", newline="\n").write(s.replace(a, b))
    rot = []
    for lauf in ("befehle",):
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
