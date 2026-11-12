# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen106.py
"""Gegenproben zu 0.90.0: immer der hoechste Rang, je Zuweisung."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Klick/Klickzauber.lua", "Oberflaeche/Fenster.lua"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen106-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
K, F = DATEIEN
M = [
("null", None, None, None, False),
("der Haken wirkt nicht", K, '        if not d.hoechsterRang then\n            name = VollerName', '        if true then\n            name = VollerName', True),
("immer der hoechste Rang", K, '        if not d.hoechsterRang then\n            name = VollerName', '        if false then\n            name = VollerName', True),
("der Haken verkehrt", K, '        if not d.hoechsterRang then\n            name = VollerName', '        if d.hoechsterRang then\n            name = VollerName', True),
("das Feld wird nicht gelesen", K, '        d.hoechsterRang = zeile["hoechsterRang"] and true or false', '        d.hoechsterRang = false', True),
("das Feld der falschen Zeile", K, '        d.hoechsterRang = zeile["hoechsterRang"] and true or false', '        d.hoechsterRang = zeile["tot"] and true or false', True),
("der Bericht verschweigt es", K, '                    if d.hoechsterRang then was = was .. " (höchster Rang)" end\n', '', True),
("kein Haken auf der Seite", F, '        local rangH = F.Haken(f[5], "Max. Rang",', '        local rangH = F.Haken(f[5], "Rang",', True),
("der Haken schreibt nicht", F, '            function(w) ZeileSetzen(i, "hoechsterRang", w) end)', '            function(w) end)', True),
("der Haken schreibt ein anderes Feld", F, '            function(w) ZeileSetzen(i, "hoechsterRang", w) end)', '            function(w) ZeileSetzen(i, "tot", w) end)', True),
("der Haken liest ein anderes Feld", F, '            function() local z = Zeile(i) return z and z["hoechsterRang"] end,', '            function() local z = Zeile(i) return z and z["tot"] end,', True),
("der Haken steht auch ohne Rang da", F, '            rangH:SetShown((da and z["art"] == "zauber"\n                and Z.Untertitel(z["zauber"]) ~= nil) and true or false)', '            rangH:SetShown(da and z["art"] == "zauber")', True),
("der Haken steht bei jeder Art da", F, '            rangH:SetShown((da and z["art"] == "zauber"\n                and Z.Untertitel(z["zauber"]) ~= nil) and true or false)', '            rangH:SetShown((da and Z.Untertitel(z["zauber"]) ~= nil) and true or false)', True),
("der Haken ist nie zu sehen", F, '            rangH:SetShown((da and z["art"] == "zauber"\n                and Z.Untertitel(z["zauber"]) ~= nil) and true or false)', '            rangH:SetShown(false)', True),
("die Kopfzeile nennt ihn nicht", F, '                       "Max. Rang", ""}', '                       "", ""}', True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, p, a, b, soll in M:
    if soll is None: continue
    if a is not None:
        s = SRC[p]
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        open(p, "w", encoding="utf8", newline="\n").write(s.replace(a, b))
    rot = []
    for lauf in ("rang",):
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
