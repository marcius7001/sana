# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen98.py
"""Gegenproben zu 0.81.0: das mitgelieferte Preset, "Profile" unten in
der Leiste."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Kern/Profil.lua", "Oberflaeche/Fenster.lua", "Kern/Preset.lua"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen98-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
P, F, D = DATEIEN
M = [
("null", None, None, None, False),
("PresetLaden schreibt in das aktive Profil", P, "    DB().profile[name] = daten\n    local ok, grund = P.Wechseln(name)", "    _G.SanaDB = daten\n    local ok, grund = P.Wechseln(name)", True),
("PresetLaden wechselt nicht", P, "    local ok, grund = P.Wechseln(name)\n    if not ok then\n        -- Angelegt ist es", "    local ok, grund = true, nil\n    if not ok then\n        -- Angelegt ist es", True),
("PresetLaden ersetzt ein vorhandenes", P, "    local name = wunsch\n    local n = 2\n    while Vorhanden(name) do\n        local anhang = \" (\" .. n .. \")\"\n        name = wunsch:sub(1, P.NAME_MAX - #anhang) .. anhang\n        n = n + 1\n        if n > 99 then return nil, \"zu viele gleichnamige Profile\" end\n    end\n\n    DB().profile[name] = daten\n    local ok, grund = P.Wechseln(name)", "    local name = wunsch\n\n    DB().profile[name] = daten\n    local ok, grund = P.Wechseln(name)", True),
("Daten roh gerufen", P, "    local daten = W.Ruf(S.kern.preset.Daten)", "    local daten = S.kern.preset.Daten()", True),
("keine Tabelle wird angenommen", P, '    if type(daten) ~= "table" then return nil, "das Preset ist nicht zu lesen" end\n', "", True),
("Preset ohne Datei", P, '    if type(pr) ~= "table" or type(pr.Daten) ~= "function" then return nil end', '    if type(pr) ~= "table" then return {name = "Preset"} end', True),
("Preset teilt eine Tabelle", D, "    Daten = function()\n        return {", "    Daten = function()\n        if S.sanaPresetGeteilt then return S.sanaPresetGeteilt end\n        S.sanaPresetGeteilt = {", True),
("Knopf fehlt", F, '    if type(P.Preset) == "function" and P.Preset() then\n        F.Ueberschrift(inhalt, "Preset")', '    if false then\n        F.Ueberschrift(inhalt, "Preset")', True),
("Knopf auch ohne Preset", F, '    if type(P.Preset) == "function" and P.Preset() then\n        F.Ueberschrift(inhalt, "Preset")', '    if type(P.Preset) == "function" then\n        F.Ueberschrift(inhalt, "Preset")', True),
("Knopf tut nichts", F, "            local neu, grund = P.PresetLaden()\n", "            local neu, grund = nil, \"x\"\n", True),
("profile wieder oben", F, "F.UNTEN = {profile = true}", "F.UNTEN = {}", True),
("alles unten", F, "        local unten = F.UNTEN[seite.schluessel] == true\n", "        local unten = true\n", True),
("oben bleibt eine Luecke", F, "            if (F.UNTEN[schluessel] == true) == unten then\n                zaehler = zaehler + 1", "            if true then\n                zaehler = zaehler + 1", True),
("unten haengt oben", F, '        P.Punkt(k, "BOTTOMLEFT", leiste, "BOTTOMLEFT", 0,\n            (nr - 1) * (LEISTE_ZEILE + LEISTE_LUFT))', '        P.Punkt(k, "TOPLEFT", leiste, "TOPLEFT", 0,\n            -(nr - 1) * (LEISTE_ZEILE + LEISTE_LUFT))', True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, p, a, b, soll in M:
    if a is not None:
        s = SRC[p]
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        open(p, "w", encoding="utf8", newline="\n").write(s.replace(a, b))
    rot = []
    for lauf in ("profil", "voll"):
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
