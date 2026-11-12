# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen105.py
"""Gegenproben zu 0.88.0: sechs Zustandsquellen, zwei defensive Aurengruppen."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Module/Zustand.lua", "Module/Auren.lua", "Oberflaeche/Designer.lua"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen105-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
Z, A, DS = DATEIEN
M = [
("null", None, None, None, False),
("meinziel fragt den Fokus", Z, 'local ZIEL = "target"', 'local ZIEL = "focus"', True),
("meinziel liest statt weiterzureichen", Z, '    AlphaAus(teil, W.Ruf(UnitIsUnit, charakter, ZIEL))', '    Zeigen(teil, W.Bool(W.Ruf(UnitIsUnit, charakter, ZIEL), false))', True),
("meinziel hoert das Ereignis nicht", Z, '    ["meinziel"]   = {"PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE"},', '    ["meinziel"]   = {"GROUP_ROSTER_UPDATE"},', True),
("meinziel traegt Text", Z, '    ["meinziel"]   = {kasten = true, rahmen = true},', '    ["meinziel"]   = {text = true, kasten = true, rahmen = true},', True),
("phase vergleicht einen Geheimwert", Z, '    if not W.Lesbar(grund) then return false end\n    return grund ~= nil', '    return grund ~= nil', True),
("phase auch offline", Z, '    if not W.Bool(W.Ruf(UnitIsConnected, charakter), true) then return false end\n    local grund', '    local grund', True),
("phase verkehrt", Z, '    return grund ~= nil\nend\nM.InAndererPhase', '    return grund == nil\nend\nM.InAndererPhase', True),
("phase ohne Bild", Z, '    Bild(teil, eintrag, PHASE_ATLAS)\n', '', True),
("phase hoert UNIT_PHASE nicht", Z, '{"UNIT_PHASE", "UNIT_FLAGS", "UNIT_CONNECTION"}', '{"UNIT_FLAGS", "UNIT_CONNECTION"}', True),
("belebung falsches Bild", Z, 'local REZ_ATLAS = "RaidFrame-Icon-Rez"', 'local REZ_ATLAS = "RaidFrame-Icon-Phasing"', True),
("belebung immer an", Z, '    local an = W.Bool(W.Ruf(UnitHasIncomingResurrection, charakter), false)', '    local an = true', True),
("beschwoerung ein Bild fuer alles", Z, '    if wort ~= "" then Atlas(teil, RUF_ATLAS[wort]) end', '    if wort ~= "" then Atlas(teil, RUF_ATLAS[RUF]) end', True),
("beschwoerung bleibt stehen", Z, '    Zeigen(teil, wort ~= "")\nend', '    Zeigen(teil, true)\nend', True),
("pvp liest einen Geheimwert", Z, '    if not W.Lesbar(an) or not an then return nil end', '    if not an then return nil end', True),
("pvp neutral zeigt", Z, '    if not W.Lesbar(fraktion) or PVP_ATLAS[fraktion] == nil then return nil end\n    return fraktion', '    return W.Lesbar(fraktion) and fraktion or nil', True),
("pvp ohne FFA", Z, '    if W.Bool(W.Ruf(UnitIsPVPFreeForAll, charakter), false) then return "FFA" end\n', '', True),
("pvp fragt Blizzards Auskunft nicht", Z, '    if type(U) == "table" and type(U.GetUnitPvPIndicatorDisplayInfo) == "function" then', '    if false then', True),
("pvp liest Blizzards Wahrheitswert", Z, '            if AlphaAus(teil, info.showPvPIcon) then return end', '            if Zeigen(teil, W.Bool(info.showPvPIcon, false)) then return end', True),
("gruppennummer gibt den Geheimwert weiter", Z, '    if not W.Lesbar(platz) or type(platz) ~= "number" then return nil end\n    return platz', '    return platz', True),
("gruppennummer ohne Token", Z, '    local n = tonumber(string.match(charakter, "^raid(%d+)$"))\n    if n then return n end\n', '', True),
("gruppennummer nimmt raid17pet", Z, '"^raid(%d+)$"', '"^raid(%d+)"', True),
("gruppennummer zeigt den Platz", Z, '    Setzen(teil, gruppe)\nend', '    Setzen(teil, platz)\nend', True),
("die Vorschau bleibt unsichtbar (phase)", Z, '    if charakter == nil then\n        Loesen(teil)\n        if teil.art == "text" then Setzen(teil, PHASE) end\n        return', '    if charakter == nil then\n        if teil.art == "text" then Setzen(teil, PHASE) end\n        return', True),
("defensiv ohne Art davor", A, '        return f.Helpful .. "|" .. (f.BigDefensive or "BIG_DEFENSIVE")', '        return (f.BigDefensive or "BIG_DEFENSIVE")', True),
("extern mit dem Filter der defensiven", A, '        return f.Helpful .. "|" .. (f.ExternalDefensive or "EXTERNAL_DEFENSIVE")', '        return f.Helpful .. "|" .. (f.BigDefensive or "BIG_DEFENSIVE")', True),
("defensiv bekommt die Entfernarten", A, '    elseif eintrag.quelle == "aurenDefensiv" or eintrag.quelle == "aurenExtern" then\n        -- NICHTS', '    elseif false then\n        -- NICHTS', True),
("extern nicht angemeldet", A, '                 "aurenDefensiv", "aurenExtern"}', '                 "aurenDefensiv"}', True),
("kein Katalogeintrag Gruppennummer", DS, 'art = "text", quelle = "gruppennummer", anker', 'art = "text", quelle = "zielzahl", anker', True),
("Mein Ziel (Flaeche) fehlt", DS, 'art = "kasten", quelle = "meinziel", ebene = "flaeche",', 'art = "kasten", quelle = "mouseover", ebene = "flaeche",', True),
("Katalog legt PvP als Kasten", DS, 'art = "symbol", quelle = "pvp", anker', 'art = "kasten", quelle = "pvp", anker', True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, p, a, b, soll in M:
    if soll is None: continue
    if a is not None:
        s = SRC[p]
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        open(p, "w", encoding="utf8", newline="\n").write(s.replace(a, b))
    rot = []
    for lauf in ("sechs",):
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
