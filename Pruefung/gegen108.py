# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen108.py
"""Gegenproben zu 0.90.2: jeder Charakter hat sein eigenes Klickprofil."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Kern/Klickprofil.lua"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen108-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
K = DATEIEN[0]
M = [
("null", None, None, None, False),
("wie bis 0.90.1: jeder auf Standard (der gemeldete Fehler)", K, '    if ich then\n        gewuenscht = EigenesSorgen(db, ich)\n    else', '    if false then\n        gewuenscht = EigenesSorgen(db, ich)\n    else', True),
("ein neuer Charakter erbt die Belegung", K, '    local neu = name and Frisch(gibtEs and db.profile[jetzt] or nil) or nil', '    local neu = name and Frisch(db.profile[jetzt] or db.profile[STANDARD]) or nil', True),
("beim Trennen eine leere statt der Kopie", K, '    local neu = name and Frisch(gibtEs and db.profile[jetzt] or nil) or nil', '    local neu = name and Frisch(nil) or nil', True),
("beim Trennen dieselbe Tabelle statt einer Kopie", K, '    db.profile[name] = neu\n    db.eigen[ich] = true\n    return name', '    db.profile[name] = (gibtEs and db.profile[jetzt]) or neu\n    db.eigen[ich] = true\n    return name', True),
("geteilt wird nicht erkannt", K, '        if charakter ~= ich and p == profil then return true end', '        if false then return true end', True),
("auch wer allein steht, wird getrennt", K, '    if gibtEs and not Geteilt(db, ich, jetzt) then\n        db.eigen[ich] = true\n        return jetzt\n    end\n', '', True),
("die bewusste Wahl wird wieder getrennt", K, '    if db.eigen[ich] and gibtEs then return jetzt end\n', '', True),
("es wird nicht gemerkt, dass geregelt ist", K, '    db.profile[name] = neu\n    db.eigen[ich] = true\n    return name', '    db.profile[name] = neu\n    return name', None),
("der erste Charakter verliert Standard", K, '    if not gibtEs and next(db.charaktere) == nil then\n        db.eigen[ich] = true\n        return STANDARD\n    end\n', '', True),
("derselbe Name auf zwei Realms teilt", K, '        if name ~= "" and name ~= STANDARD and db.profile[name] == nil then\n            return name\n        end', '        if name ~= "" and name ~= STANDARD then\n            return name\n        end', True),
("das eigene Profil heisst Standard", K, '    local wahl = {kurz, ich}', '    local wahl = {STANDARD, kurz, ich}', None),
("der Bericht verschweigt die Regel", K, '    z[#z + 1] = "Jeder Charakter hat sein eigenes Profil; geteilt wird nur,"\n        .. " was auf der Seite bewusst gewählt ist."\n', '', True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, p, a, b, soll in M:
    if soll is None: continue
    if a is not None:
        s = SRC[p]
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        open(p, "w", encoding="utf8", newline="\n").write(s.replace(a, b))
    rot = []
    for lauf in ("klickprofil",):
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
