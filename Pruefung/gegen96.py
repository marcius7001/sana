# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen96.py
"""Gegenproben zu 0.79.0: Freiraum um den Knopf in der Designer-Vorschau."""
import subprocess, shutil, atexit, sys, os
P = "Oberflaeche/Designer.lua"; B = "/tmp/sana-gegen96.abdruck"
shutil.copy(P, B); atexit.register(lambda: shutil.copy(B, P))
src = open(P, encoding="utf8").read()
M = [
("null", None, None, False),
("kein Freiraum", "            D.Hinausragen(frei, teil.region, eintrag, breite, hoehe)\n", "", True),
("Kasten waechst nicht in der Breite", "        local kastenB = breite + frei.links + frei.rechts + 2 * VORSCHAU_RAND", "        local kastenB = breite + 2 * VORSCHAU_RAND", True),
("Kasten waechst nicht in der Hoehe", "        local kastenH = hoehe + frei.oben + frei.unten + 2 * VORSCHAU_RAND", "        local kastenH = hoehe + 2 * VORSCHAU_RAND", True),
("Kasten waechst rundum gleich", "        local kastenB = breite + frei.links + frei.rechts + 2 * VORSCHAU_RAND", "        local kastenB = breite + 2 * frei.oben + 2 * VORSCHAU_RAND", True),
("Knopf rueckt links nicht ein", "                    VORSCHAU_RAND + frei.links, VORSCHAU_RAND + frei.unten)", "                    VORSCHAU_RAND, VORSCHAU_RAND + frei.unten)", True),
("Knopf rueckt unten nicht ein", "                    VORSCHAU_RAND + frei.links, VORSCHAU_RAND + frei.unten)", "                    VORSCHAU_RAND + frei.links, VORSCHAU_RAND)", True),
("Knopf rueckt um oben statt unten ein", "                    VORSCHAU_RAND + frei.links, VORSCHAU_RAND + frei.unten)", "                    VORSCHAU_RAND + frei.links, VORSCHAU_RAND + frei.oben)", True),
("Knopf wird nie neu gesetzt", "            if vorschau.sanaFreiLinks ~= frei.links\n                or vorschau.sanaFreiUnten ~= frei.unten then", "            if false then", True),
("keine Rundung", "        return math.ceil(z / D.FREI_STUFE) * D.FREI_STUFE", "        return z", True),
("Rundung nach unten", "        return math.ceil(z / D.FREI_STUFE) * D.FREI_STUFE", "        return math.floor(z / D.FREI_STUFE) * D.FREI_STUFE", True),
("Bruchteil zaehlt", "        if z < 1 then return 0 end", "        if z <= 0 then return 0 end", True),
("Anker weicht nicht zurueck", "            local x, y = AnkerLegen(ankerX - dl, ankerY + dob)", "            local x, y = AnkerLegen(ankerX, ankerY)", True),
("Anker weicht seitlich falsch herum", "            local x, y = AnkerLegen(ankerX - dl, ankerY + dob)", "            local x, y = AnkerLegen(ankerX + dl, ankerY + dob)", True),
("Anker weicht in der Hoehe falsch herum", "            local x, y = AnkerLegen(ankerX - dl, ankerY + dob)", "            local x, y = AnkerLegen(ankerX - dl, ankerY - dob)", True),
("Anker weicht auch beim Vorlagenwechsel", '        if type(vorher) == "table" and vorher.art == vorlagenart then', '        if type(vorher) == "table" then', True),
("gemerkte Lage wandert nicht mit", '                    t["position"] = {"TOPLEFT", "TOPLEFT", x, y}\n                end\n            end\n        end\n    end\n    MarkierungStellen()', '                end\n            end\n        end\n    end\n    MarkierungStellen()', True),
("Rechnung: links vergessen", "    frei.links = math.max(frei.links, -links)\n", "", True),
("Rechnung: Ankerpunkt der Region vergessen", "    local links, unten = px + x - ix, py + y - iy", "    local links, unten = px + x, py + y", True),
("Rechnung: Versatz vergessen", "    local links, unten = px + x - ix, py + y - iy", "    local links, unten = px - ix, py - iy", True),
("Rechnung: letzte Region gewinnt", "    frei.oben = math.max(frei.oben, unten + rh - hoehe)", "    frei.oben = unten + rh - hoehe", True),
("Rechnung: Groesse roh gelesen", "    local rb = Zahl(W.Zahl(W.Ruf(region.GetWidth, region)), 0)", "    local rb = region:GetWidth()", True),
("Lupe erst nach den Indikatoren", "    if vorschauAnker then\n        W.Gelingt(vorschauAnker.SetScale, vorschauAnker, LupeLesen())\n    end\n", "", True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, a, b, soll in M:
    s = src
    if a is not None:
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        s = s.replace(a, b)
    open(P, "w", encoding="utf8", newline="\n").write(s)
    rot = []
    for lauf in ("designer", "lupe"):
        r = subprocess.run("cd Pruefung && lua5.1 %s_dry.lua 2>&1" % lauf, shell=True, capture_output=True, text=True, env=env)
        if "FEHLER" in r.stdout or r.returncode != 0:
            rot += [l for l in r.stdout.splitlines() if "FEHLER" in l or "lua5.1:" in l][:1] or ["Abbruch"]
    open(P, "w", encoding="utf8", newline="\n").write(src)
    if name == "null" and rot:
        print("Probefahrt auf dem unberuehrten Baum ist ROT -- nichts gemessen:", rot); sys.exit(2)
    gut = (len(rot) > 0) == soll
    if not gut: schlecht += 1
    print(("ok   " if gut else "STUMM/FALSCH "), name, "->", rot[:1])
print("schlecht:", schlecht)
