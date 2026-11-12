# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen95.py
"""Gegenproben zu 0.78.0: der Eckradius steht im Designer, die Seite
"Aussehen" ist weg."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Oberflaeche/Designer.lua", "Oberflaeche/Fenster.lua"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen95-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
D, F = DATEIEN
SETZEN = '            and Sp.Setzen(VorschauRahmen(), "aussehen", "radius", wert)) then'
M = [
("null", None, None, None, False),
("Regler schreibt nichts", D, SETZEN, '            and false) then', True),
("Regler schreibt immer in spieler", D, SETZEN, '            and Sp.Setzen("spieler", "aussehen", "radius", wert)) then', True),
("Regler schreibt roh in die Tabelle (an der Erbsperre vorbei)", D, SETZEN, '            and (function() Sp.Rahmenteil(VorschauRahmen(), "aussehen").radius = wert return true end)()) then', True),
("Regler liest immer spieler", D, '            and Sp.Rahmenteil(VorschauRahmen(), "aussehen")\n        local r =', '            and Sp.Rahmenteil("spieler", "aussehen")\n        local r =', True),
("Knoepfe werden nicht aufgefrischt", D, '            K.AlleAuffrischen("aussehen")\n        end\n        return true\n    end\n    local function RadiusGeerbt', '        end\n        return true\n    end\n    local function RadiusGeerbt', True),
("abgewiesen: Regler wird nicht zurueckgestellt", D, '            -- Abgewiesen (geerbt): der Regler zeigt wieder, was gilt.\n            if seiteninhalt then F.Alles(seiteninhalt) end', '', True),
("keine eigene Sperre", D, "    F.Sperren(D.radiusHalter, RadiusGeerbt)\n", "", True),
("Sperre haengt an der Vorlage", D, "    D.radiusHalter = F.KeineSperre(F.Regler(unten[2], function()", "    D.radiusHalter = (F.Regler(unten[2], function()", True),
("Sperre fragt immer spieler", D, '            and Sp.Erbt(VorschauRahmen(), "aussehen")) and true or false', '            and Sp.Erbt("spieler", "aussehen")) and true or false', True),
("Beschriftung sagt geerbt nicht", D, 'return RadiusGeerbt() and "Eckradius |cffffd100(geerbt)|r"', 'return RadiusGeerbt() and "Eckradius"', True),
("Beschriftung sagt immer geerbt", D, 'return RadiusGeerbt() and "Eckradius |cffffd100(geerbt)|r"\n                or "Eckradius"', 'return "Eckradius |cffffd100(geerbt)|r"', True),
("Seite aussehen steht wieder da", F, '-- DIE SEITE "Aussehen" GIBT ES SEIT 0.78.0 NICHT MEHR.', 'F.Seite("aussehen", "Aussehen", "x", function(inhalt) end)\n-- DIE SEITE', True),
("Lasche an aussehen angemeldet", F, '-- DIE SEITE "Aussehen" GIBT ES SEIT 0.78.0 NICHT MEHR.', 'F.Lasche("aussehen", "flaeche", "x", function(inhalt) end)\n-- DIE SEITE', True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, p, a, b, soll in M:
    if a is not None:
        s = SRC[p]
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        open(p, "w", encoding="utf8", newline="\n").write(s.replace(a, b))
    rot = []
    for lauf in ("designer", "voll", "modulseiten", "vererbung"):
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
