# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen110.py
"""Gegenproben zu 0.91.0: jeder Charakter hat sein eigenes Einstellungsprofil."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Kern/Profil.lua"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen110-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
K = DATEIEN[0]
M = [
("null", None, None, None, False),
("wie bis 0.90.3: jeder auf Standard", K, '    local gewuenscht = EigenesSorgen(db, ich)\n', '    local gewuenscht = db.charaktere[ich]\n', True),
("dieselbe Tabelle statt einer Kopie", K, '    local ziel = {}\n    Sp.Auffuellen(ziel, quelle)\n    db.profile[name] = ziel\n    db.eigen[ich] = true\n    return name', '    db.profile[name] = quelle\n    db.eigen[ich] = true\n    return name', True),
("ein leeres Profil statt der Kopie", K, '    local ziel = {}\n    Sp.Auffuellen(ziel, quelle)\n    db.profile[name] = ziel\n    db.eigen[ich] = true\n    return name', '    db.profile[name] = {}\n    db.eigen[ich] = true\n    return name', True),
("geteilt wird nicht erkannt", K, '        if charakter ~= ich and p == profil then return true end\n    end\n    return false\nend\n\n-- Gibt den Namen des Profils, das dieser Charakter tragen soll.\nlocal function EigenesSorgen', '        if false then return true end\n    end\n    return false\nend\n\n-- Gibt den Namen des Profils, das dieser Charakter tragen soll.\nlocal function EigenesSorgen', True),
("auch wer allein steht, wird getrennt", K, '    if gibtEs and not Geteilt(db, ich, jetzt) then\n        db.eigen[ich] = true\n        return jetzt\n    end\n    -- Der erste Charakter', '    -- Der erste Charakter', True),
("die bewusste Wahl wird wieder getrennt", K, '    if db.eigen[ich] and gibtEs then return jetzt end\n', '', True),
("der erste Charakter verliert Standard", K, '    if not gibtEs and next(db.charaktere) == nil then\n        db.eigen[ich] = true\n        return STANDARD\n    end\n', '', True),
("ein Tippfehler macht ein Profil", K, '    if type(jetzt) == "string" and jetzt ~= "" and not gibtEs then return jetzt end\n', '', True),
("der Name des aktiven Profils wird vergeben", K, '        return name ~= "" and name ~= STANDARD and name ~= db.inDB\n            and db.profile[name] == nil', '        return name ~= "" and name ~= STANDARD\n            and db.profile[name] == nil', None),
("Loeschen laesst die Marke stehen", K, '            if type(db.eigen) == "table" then db.eigen[charakter] = nil end\n', '', None),
("der Bericht verschweigt die Regel", K, '    z[#z + 1] = "Jeder Charakter hat sein eigenes Profil; geteilt wird nur,"\n        .. " was auf der Seite bewusst gewählt ist."\n    do', '    do', True),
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
