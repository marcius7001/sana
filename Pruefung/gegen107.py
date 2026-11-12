# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen107.py
"""Gegenproben zu 0.90.1: das Fenster ziehen, auf jeder Seite."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Oberflaeche/Fenster.lua"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen107-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
F = DATEIEN[0]
M = [
("null", None, None, None, False),
("gar nicht neu gestapelt (der Film)", F, 'function F.HoehenNachziehen()\n    F.Neustapeln()\n    for i = 1, #hoehenNachzieher do\n        W.Gelingt(hoehenNachzieher[i])\n    end\n    F.Neustapeln()', 'function F.HoehenNachziehen()\n    for i = 1, #hoehenNachzieher do\n        W.Gelingt(hoehenNachzieher[i])\n    end', True),
("nicht NACH den Faechern gestapelt", F, '        W.Gelingt(hoehenNachzieher[i])\n    end\n    F.Neustapeln()\n    return #hoehenNachzieher', '        W.Gelingt(hoehenNachzieher[i])\n    end\n    return #hoehenNachzieher', True),
("das Rollfach sagt seine Hoehe nicht", F, '            halter._sanaSlot.hoeheJetzt = function()\n                return halter._sanaHoeheRoh\n            end\n', '', True),
("das Rollfach sagt die gemessene Hoehe", F, '                return halter._sanaHoeheRoh\n', '                return halter:GetHeight()\n', None),
("die Rohhoehe wird nicht fortgeschrieben", F, '            halter._sanaHoeheRoh = neu\n', '', True),
("der Hinweis sagt seine Hoehe nicht", F, '    halter._sanaSlot.hoeheJetzt = function() return hoehe end\n', '', True),
("die Reihe sagt ihre Hoehe nicht", F, '    reihe._sanaSlot.hoeheJetzt = function() return reihe._sanaHoch end\n', '', True),
("gleich wird nicht erkannt", F, '            if math.abs(stapel[i].y - y) < 0.01 then\n                eintrag.gleich = stapel[i]\n                break\n            end', '            if false then\n                eintrag.gleich = stapel[i]\n                break\n            end', True),
("nur ein Durchgang und von aussen nach innen", F, 'function F.HoehenNachziehen()\n    F.Neustapeln()\n', 'function F.HoehenNachziehen()\n', None),
("die Reihe wird beim Neulegen nicht nachgezogen", F, '    if eltern._sanaReihe then ReiheNachziehen(eltern._sanaReihe, true) end\n    return delta', '    return delta', True),
("der Stapelmerker wandert nicht mit", F, '    if delta ~= 0 then\n        eltern._sanaY = (eltern._sanaY or 0) + delta\n    end', '', True),
("kein Nachziehen beim Seitenwechsel", F, '    -- hoch. Darum hier, bei JEDEM Seitenwechsel, noch einmal.\n    F.HoehenNachziehen()\n', '    -- hoch. Darum hier, bei JEDEM Seitenwechsel, noch einmal.\n', True),
("das Fenster laesst sich wieder kleiner ziehen", F, 'local MIN_INHALT = 452', 'local MIN_INHALT = 240', True),
("der Hinweis steht wieder doppelt", F, '    -- weg; KLICK_UNTEN war ohnehin nur fuer einen gerechnet.\n', '    -- weg; KLICK_UNTEN war ohnehin nur fuer einen gerechnet.\n    F.Hinweis(inhalt, "Zauber: Liste oder Kennung tippen.")\n', True),
("die Liste fragt nicht, wo sie sitzt", F, '        if slot then oben = slot.y end\n', '', None),
("wer selbst legt, wird trotzdem neu gelegt", F, '    if eltern._sanaLegtSelbst then return 0 end\n', '', True),
("zu wenig Platz unter der Liste", F, 'local KLICK_UNTEN = 60', 'local KLICK_UNTEN = 20', True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, p, a, b, soll in M:
    if soll is None: continue
    if a is not None:
        s = SRC[p]
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        open(p, "w", encoding="utf8", newline="\n").write(s.replace(a, b))
    rot = []
    for lauf in ("ziehen",):
        # AUCH DIE KARGE WELT: nur dort legt der Stapel der rechten
        # Designerspalte beim Ziehen etwas um -- und nur dort ist zu
        # sehen, ob F.LegtSelbst wirkt.
        for zusatz in ({}, {"KARG": "1"}):
            r = subprocess.run("cd Pruefung && lua5.1 %s_dry.lua 2>&1" % lauf, shell=True, capture_output=True, text=True, env=dict(env, **zusatz))
            if "FEHLER" in r.stdout or r.returncode != 0:
                rot += [l for l in r.stdout.splitlines() if "FEHLER" in l or "lua5.1:" in l][:1] or ["Abbruch"]
    if p: open(p, "w", encoding="utf8", newline="\n").write(SRC[p])
    if name == "null" and rot:
        print("Probefahrt auf dem unberuehrten Baum ist ROT -- nichts gemessen:", rot); sys.exit(2)
    gut = (len(rot) > 0) == soll
    if not gut: schlecht += 1
    print(("ok   " if gut else "STUMM/FALSCH "), name, "->", rot[:1])
print("schlecht:", schlecht)
