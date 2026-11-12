# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen97.py
"""Gegenproben zu 0.80.0: die Aggrofarbe gehoert dem Indikator, die
Seite "Aggro" ist weg."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Module/Aggro.lua", "Kern/Speicher.lua", "Oberflaeche/Modulseiten.lua", "Sana.lua"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen97-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
A, K, M, H = DATEIEN
M_ = [
("null", None, None, None, False),
("Farbe wieder aus dem Abschnitt", A, '    local f = type(eintrag) == "table" and eintrag.farbe or nil\n', '    local f = Einstellung("gruppe").farbe\n', True),
("Vorschau faerbt mit der Vorgabe", A, "        ScheitelLoesen(teil)\n        local r, g, b, a = EigeneFarbe(eintrag)", "        ScheitelLoesen(teil)\n        local r, g, b, a = EigeneFarbe(nil)", True),
("Vergleichsweg faerbt mit der Vorgabe", A, "    local r, g, b, a = EigeneFarbe(eintrag)\n    if stufe == nil or stufe < AbStufe(eintrag) then", "    local r, g, b, a = EigeneFarbe(nil)\n    if stufe == nil or stufe < AbStufe(eintrag) then", True),
("Vorgabe legt die Farbe wieder in den Abschnitt", A, "local VORGABE = {\n    abStufe = 2,\n    statusFarbe = false,\n}", "local VORGABE = {\n    abStufe = 2,\n    farbe = {1, 0.1, 0.1, 1},\n    statusFarbe = false,\n}", True),
("Speichervorgabe legt die Farbe wieder an", K, '        ["abStufe"] = 2,\n        -- "farbe" STEHT HIER', '        ["abStufe"] = 2, ["farbe"] = {1, 0.1, 0.1, 1},\n        -- "farbe" STEHT HIER', True),
("Wanderung laeuft nicht", K, "    -- global und bekommt es dort erst je Rahmen.\n    AggroFarbeWandern(db)\n", "", True),
("Wanderung vor RahmenWandern", K, "    RahmenWandern(db)\n    -- NACH RahmenWandern: ein ganz alter Stand hat \"aggro\" noch\n    -- global und bekommt es dort erst je Rahmen.\n    AggroFarbeWandern(db)\n", "    AggroFarbeWandern(db)\n    RahmenWandern(db)\n", True),
("Wanderung raeumt die Farbe nicht", K, '            if type(r["aggro"]) == "table" then r["aggro"]["farbe"] = nil end\n', "", True),
("Wanderung raeumt die Vererbung nicht", K, '            if type(r[ERBT]) == "table" then r[ERBT]["aggro"] = nil end\n', "", True),
("Wanderung raeumt die ganze Vererbung", K, '            if type(r[ERBT]) == "table" then r[ERBT]["aggro"] = nil end\n', '            r[ERBT] = nil\n', True),
("Wanderung raeumt den ganzen Abschnitt", K, '            if type(r["aggro"]) == "table" then r["aggro"]["farbe"] = nil end\n', '            r["aggro"] = nil\n', True),
("Wanderung nimmt die eigene statt der geerbten Farbe", K, "            zeigt[rahmen] = Eigene(Quelle(rahmen))", "            zeigt[rahmen] = Eigene(rahmen)", True),
("Wanderung folgt nur einem Glied der Kette", K, "            gesehen[von] = true\n            hier = von\n        end\n        -- Kette zu lang", "            gesehen[von] = true\n            hier = von\n            if true then return hier end\n        end\n        -- Kette zu lang", True),
("Wanderung teilt die Farbliste", K, '                    eintrag["farbe"] = {farbe[1], farbe[2], farbe[3], farbe[4]}', '                    eintrag["farbe"] = farbe', True),
("Wanderung faerbt jeden Indikator", K, '                    and eintrag["quelle"] == AGGRO_QUELLE then', '                    and true then', True),
("Wanderung verliert das Alpha", K, '                    eintrag["farbe"] = {farbe[1], farbe[2], farbe[3], farbe[4]}', '                    eintrag["farbe"] = {farbe[1], farbe[2], farbe[3], 1}', True),
("aggro wieder erbbar", K, 'local ERBBAR = {"aussehen", "klick", "vorlage"}', 'local ERBBAR = {"aussehen", "aggro", "klick", "vorlage"}', True),
("aggro kein Bereich mehr", K, 'Sp.BEREICHE = {"aussehen", "aggro", "klick"}', 'Sp.BEREICHE = {"aussehen", "klick"}', True),
("Seite aggro steht wieder da", M, '-- DIE SEITE "aggro" GIBT ES SEIT 0.80.0 NICHT MEHR.', 'F.Seite("aggro", "Aggro", "x", function(inhalt) end)\n-- DIE SEITE', True),
("aggro seite oeffnet nichts", H, '            if f then f.Oeffnen("designer") end\n        else\n            Zeilen("Aggro"', '            if f then f.Oeffnen("aggro") end\n        else\n            Zeilen("Aggro"', True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, p, a, b, soll in M_:
    if a is not None:
        s = SRC[p]
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        open(p, "w", encoding="utf8", newline="\n").write(s.replace(a, b))
    rot = []
    for lauf in ("aggro", "kern", "modulseiten", "vererbung", "voll"):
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
