# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen104.py
"""Gegenproben zu 0.87.0: das 3D-Portrait."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Module/Portrait3D.lua", "Oberflaeche/Designer.lua", "Sana.toc", "Sana_Camelot.toc"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen104-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
M3, DS, T1, T2 = DATEIEN
M = [
("null", None, None, None, False),
("fehlt in Sana.toc", T1, 'Module\\Portrait3D.lua\n', '', True),
("fehlt in Sana_Camelot.toc", T2, 'Module\\Portrait3D.lua\n', '', True),
("kein Katalogeintrag", DS, 'art = "symbol", quelle = "portrait3d", anker', 'art = "symbol", quelle = "portrait", anker', True),
("die Kamera wird nicht gestellt", M3, '    W.Gelingt(modell.SetPortraitZoom, modell, 1)\n', '', True),
("die ganze Figur statt des Kopfes", M3, '    W.Gelingt(modell.SetPortraitZoom, modell, 1)', '    W.Gelingt(modell.SetPortraitZoom, modell, 0)', True),
("die Kamera vor SetUnit", M3, '    Kamera(m)\n    W.Gelingt(m.Show, m)', '    W.Gelingt(m.Show, m)', True),
("OnShow stellt nicht nach", M3, '    W.Gelingt(m.SetScript, m, "OnShow", Kamera)\n', '', True),
("OnSizeChanged stellt nicht nach", M3, '    W.Gelingt(m.SetScript, m, "OnSizeChanged", Kamera)\n', '', True),
("je Auffrischen ein neues Modell", M3, '    if teil._sanaModell ~= nil then return teil._sanaModell or nil end\n', '', True),
("ohne Modell wird immer neu versucht", M3, '    teil._sanaModell = false       -- einmal versucht, nicht wieder\n', '', True),
("ein halbes Modell wird genommen", M3, '        or type(m.SetPortraitZoom) ~= "function" then', '        then', True),
("das Modell haengt nicht am Knopf", M3, '    local m = W.Ruf(CreateFrame, "PlayerModel", nil, eltern)', '    local m = W.Ruf(CreateFrame, "PlayerModel", nil, nil)', True),
("das flache Bild wird nicht gefuellt", M3, '    Flach(teil, eintrag, charakter)\n\n    local m = Modell(teil)', '    local m = Modell(teil)', True),
("das flache Bild scheint durch", M3, '    W.Gelingt(teil.region.SetAlpha, teil.region, 0)\n', '', True),
("unsichtbar wird nicht gefragt", M3, '    if W.Lesbar(sichtbar) and sichtbar == false then return false end\n', '', True),
("unlesbar gilt als unsichtbar", M3, '    if W.Lesbar(sichtbar) and sichtbar == false then return false end', '    if sichtbar ~= true then return false end', True),
("ein leeres Modell wird gezeigt", M3, '    if not W.Gelingt(m.SetUnit, m, charakter) or not Geladen(m) then', '    if not W.Gelingt(m.SetUnit, m, charakter) then', True),
("ein werfendes SetUnit wird gezeigt", M3, '    if not W.Gelingt(m.SetUnit, m, charakter) or not Geladen(m) then', '    W.Gelingt(m.SetUnit, m, charakter)\n    if not Geladen(m) then', None),  # gleichwertig: nach ClearModel ist ein gescheitertes SetUnit immer auch leer
("SetUnit roh gerufen", M3, '    if not W.Gelingt(m.SetUnit, m, charakter) or not Geladen(m) then', '    m:SetUnit(charakter)\n    if not Geladen(m) then', True),
("im Rueckfall bleibt das Modell stehen", M3, '    if charakter == nil or not Darstellbar(charakter) then\n        W.Gelingt(m.Hide, m)\n        return', '    if charakter == nil or not Darstellbar(charakter) then\n        return', True),
("Loesen laesst das Modell stehen", M3, '        W.Gelingt(m.ClearModel, m)\n        W.Gelingt(m.Hide, m)\n    end\n    if teil.region', '        W.Gelingt(m.ClearModel, m)\n    end\n    if teil.region', True),
("Loesen laesst die Einheit stehen", M3, '        W.Gelingt(m.ClearModel, m)\n        W.Gelingt(m.Hide, m)\n    end\n    if teil.region', '        W.Gelingt(m.Hide, m)\n    end\n    if teil.region', True),
("Loesen laesst die Flaeche unsichtbar", M3, '    if teil.region then W.Gelingt(teil.region.SetAlpha, teil.region, 1) end\n', '', None),
("ein Ereignis fehlt", M3, 'local EREIGNISSE = {"UNIT_MODEL_CHANGED", ', 'local EREIGNISSE = {', True),
("die Quelle traegt jede Art", M3, '        arten = ARTEN,\n', '', True),
("kein Loesen angemeldet", M3, '        loesen = Loesen,\n', '', True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, p, a, b, soll in M:
    if soll is None: continue
    if a is not None:
        s = SRC[p]
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        open(p, "w", encoding="utf8", newline="\n").write(s.replace(a, b))
    rot = []
    for lauf in ("portrait3d",):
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
