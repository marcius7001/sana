# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen101.py
"""Gegenproben zu 0.84.0: /sana preset schreiben."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Kern/Profil.lua", "Sana.lua", "Werkzeug-preset.lua"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen101-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
K, H, G = DATEIEN
M = [
("null", None, None, None, False),
("schreiben legt nichts ab", K, '    DB().preset = {name = "Preset", stand = stand, daten = daten}', '    local _ = {name = "Preset", stand = stand, daten = daten}', True),
("keine Kopie beim Schreiben", K, '    for _, k in ipairs(P.PRESET_TEILE) do daten[k] = Tief(db[k]) end', '    for _, k in ipairs(P.PRESET_TEILE) do daten[k] = db[k] end', True),
("die Klickbelegung kommt mit", K, '            r.klick = nil\n            if type(r.erbt) == "table" then r.erbt.klick = nil end\n        end\n    end\n    if type(daten.reichweite)', '            if type(r.erbt) == "table" then r.erbt.klick = nil end\n        end\n    end\n    if type(daten.reichweite)', True),
("die Klick-Vererbung kommt mit", K, '            r.klick = nil\n            if type(r.erbt) == "table" then r.erbt.klick = nil end\n        end\n    end\n    if type(daten.reichweite)', '            r.klick = nil\n        end\n    end\n    if type(daten.reichweite)', True),
("die Zauberwahl kommt mit", K, '    if type(daten.reichweite) == "table" then daten.reichweite.zauber = nil end\n    local stand', '    local stand', True),
("das ganze Profil kommt mit", K, '    for _, k in ipairs(P.PRESET_TEILE) do daten[k] = Tief(db[k]) end', '    for k, v in pairs(db) do daten[k] = Tief(v) end', True),
("das eigene gilt nicht", K, '    local e = Eigenes()\n    if e then\n        return {name', '    local e = nil\n    if e then\n        return {name', True),
("Laden nimmt weiter das mitgelieferte", K, '    if info.eigen then', '    if false then', True),
("Laden gibt das Preset selbst her", K, '        daten = Tief(Eigenes().daten)', '        daten = Eigenes().daten', True),
("verwerfen laesst es stehen", K, '    DB().preset = nil\n    return true', '    return true', True),
("verwerfen meldet immer Erfolg", K, '    if not Eigenes() then return false end\n', '', True),
("ein Teil fehlt im Spiel", K, '"deckkraft", "reichweite"}\n\nlocal function Tief', '"reichweite"}\n\nlocal function Tief', True),
("der Befehl schreibt nicht", H, '            local stand, grund = Pr.PresetSchreiben()', '            local stand, grund = "x", nil', True),
("der Befehl verwirft nicht", H, '            print(kopf .. (Pr.PresetVerwerfen()', '            print(kopf .. (true', True),
("der Befehl verschweigt die Datei", H, '                    .. " seine Dateien nicht schreiben.")', '                    .. "")', True),
("das Werkzeug nimmt immer SanaDB", G, 'if type(eigen) == "table" and type(eigen.daten) == "table" then', 'if false then', True),
("das Werkzeug vergisst den Stand", G, '    if not arg[2] and type(eigen.stand) == "string" then stand = eigen.stand end\n', '', True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, p, a, b, soll in M:
    if soll is None: continue
    if a is not None:
        s = SRC[p]
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        open(p, "w", encoding="utf8", newline="\n").write(s.replace(a, b))
    rot = []
    for lauf in ("profil",):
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
