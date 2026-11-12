# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen103.py
"""Gegenproben zu 0.86.0: die Grunddeckkraft."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Kern/Deckkraft.lua", "Kern/Speicher.lua", "Rahmen/Knopf.lua", "Oberflaeche/Fenster.lua"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen103-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
K, SP, KN, F = DATEIEN
M = [
("null", None, None, None, False),
("der Grund wird nicht gerechnet", K, '    local gesetzt = ziel * D.Grund()', '    local gesetzt = ziel', True),
("der Grund bietet mit statt malzunehmen", K, '    local gesetzt = ziel * D.Grund()', '    local gesetzt = math.min(ziel, D.Grund())', True),
("das Ziel nennt das Gesetzte", K, '    knopf._deckkraftZiel = ziel\n    knopf._deckkraftGesetzt', '    knopf._deckkraftZiel = gesetzt\n    knopf._deckkraftGesetzt', True),
("Stellen zieht die Knoepfe nicht nach", K, '    t["grund"] = g\n    D.AlleStellen(true)', '    t["grund"] = g', True),
("der Regler blendet", K, '    t["grund"] = g\n    D.AlleStellen(true)', '    t["grund"] = g\n    D.AlleStellen(false)', True),
("nicht gespeichert", K, '    t["grund"] = g\n', '', True),
("rastet nicht", K, '    g = math.floor(g * RASTER + 0.5) / RASTER\n    if g < D.GRUND_MIN', '    if g < D.GRUND_MIN', True),
("unten offen", K, '    if g < D.GRUND_MIN then g = D.GRUND_MIN end\n', '', True),
("oben offen", K, '    if g > D.GRUND_MAX then g = D.GRUND_MAX end\n', '', True),
("bis null", K, 'D.GRUND_MIN = 4 / RASTER', 'D.GRUND_MIN = 0 / RASTER', True),
("Lesen prueft die Grenzen nicht", K, '    if type(g) ~= "number" or g < D.GRUND_MIN or g > D.GRUND_MAX then return 1 end', '    if type(g) ~= "number" then return 1 end', True),
("Zuruecksetzen geht auf 1", K, '    local g = D.Grund()\n    knopf._deckkraftGesetzt = g', '    local g = 1\n    knopf._deckkraftGesetzt = g', True),
("Zuruecksetzen vergisst das Gesetzte", K, '    knopf._deckkraftGesetzt = g\n    Hart(knopf, g)', '    Hart(knopf, g)', True),
("der Bericht verschweigt sie", K, '    z[#z + 1] = string.format("Grunddeckkraft: %.2f%s", D.Grund(),\n        D.Grund() >= 1 and " (voll)" or "")\n', '', True),
("keine Vorgabe im Speicher", SP, '        ["grund"] = 1,\n', '', True),
("ein neuer Knopf steht voll", KN, '    if Dk and Dk.Stellen then W.Gelingt(Dk.Stellen, knopf, true) end\n', '', True),
("der Regler fehlt", F, '        if type(Dk) == "table" and type(Dk.GrundStellen) == "function" then\n            F.Regler(s[2]', '        if false then\n            F.Regler(s[2]', True),
("der Regler schreibt nicht", F, '                function(wert) Dk.GrundStellen(wert) end)', '                function(wert) end)', True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, p, a, b, soll in M:
    if soll is None: continue
    if a is not None:
        s = SRC[p]
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        open(p, "w", encoding="utf8", newline="\n").write(s.replace(a, b))
    rot = []
    for lauf in ("deckkraft", "voll"):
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
