# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen99.py
"""Gegenproben zu 0.82.0: Bezeichnungen nach Blizzards Sprachgebrauch,
Texte aus dem Client."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Kern/Werte.lua", "Oberflaeche/Designer.lua", "Oberflaeche/Fenster.lua"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen99-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
W, D, F = DATEIEN
M = [
("null", None, None, None, False),
("Clienttext nimmt nie den Client", W, '    if type(roh) == "string" and W.Lesbar(roh) and roh:find("%a%a") then', '    if false then', True),
("Clienttext nimmt jedes Zeichen", W, 'and W.Lesbar(roh) and roh:find("%a%a") then', 'and W.Lesbar(roh) then', True),
("Clienttext nimmt auch Zahlen", W, '    if type(roh) == "string" and W.Lesbar(roh) and roh:find("%a%a") then', '    if roh and W.Lesbar(roh) then', True),
("Clienttext merkt nichts", W, "    W.clienttexte[#W.clienttexte + 1] = {schluessel = schluessel,\n        ersatz = ersatz, text = text, vomClient = vomClient}\n", "", True),
("Clienttext merkt immer vomClient", W, "ersatz = ersatz, text = text, vomClient = vomClient}", "ersatz = ersatz, text = text, vomClient = true}", True),
("Bereitschaft fest statt Client", D, '{name = W.Clienttext("READY_CHECK", "Bereitschaft"), vorgabe', '{name = "Bereitschaft", vorgabe', True),
("alter Name Lebensbalken", D, '{name = "Gesundheitsleiste", vorgabe', '{name = "Lebensbalken", vorgabe', True),
("alter Name Aggro", D, '{name = "Bedrohung (Rand)", vorgabe', '{name = "Aggro (Rand)", vorgabe', True),
("alter Name Auren: Buffs", D, '{name = "Buffs", vorgabe', '{name = "Auren: Buffs", vorgabe', True),
("Seite Rahmen statt Unitframes", F, 'F.Seite("rahmen", "Unitframes",', 'F.Seite("rahmen", "Rahmen",', True),
("Anordnen fest", F, 'F.Seite("anordnen", W.Clienttext("HUD_EDIT_MODE_MENU", "Bearbeitungsmodus"),', 'F.Seite("anordnen", "Bearbeitungsmodus",', True),
("Ziel fest", F, '    ziel      = W.Clienttext("TARGET", "Ziel"),', '    ziel      = "Ziel",', True),
("Loeschen fest", F, 'F.Knopf(reihe[3], W.Clienttext("DELETE", "Löschen"), function()\n        if meldung', 'F.Knopf(reihe[3], "Löschen", function()\n        if meldung', None),
("Eckradius des Knopfes", F, '    aussehen   = "Eckradius des Unitframes",', '    aussehen   = "Eckradius des Knopfes",', True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, p, a, b, soll in M:
    if soll is None: continue
    if a is not None:
        s = SRC[p]
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        open(p, "w", encoding="utf8", newline="\n").write(s.replace(a, b))
    rot = []
    for lauf in ("voll", "leiste"):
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
