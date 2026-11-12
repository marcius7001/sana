# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen100.py
"""Gegenproben zu 0.83.0/0.83.1: die englische Sprachvariante und ihre Schreibweise."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Kern/Sprache.lua", "Oberflaeche/Fenster.lua", "Module/Zustand.lua", "Sprache/Englisch.lua", "Sana.lua"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen100-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
K, F, Z, E, H = DATEIEN
M = [
("null", None, None, None, False),
("jeder Client gilt als deutsch", K, '    if loc == nil or loc == "deDE" then return L.DE end\n    return L.EN', '    return L.DE', True),
("jeder Client gilt als englisch", K, '    if loc == nil or loc == "deDE" then return L.DE end', '    if false then return L.DE end', True),
("ohne GetLocale englisch", K, '    if loc == nil or loc == "deDE" then return L.DE end', '    if loc == "deDE" then return L.DE end', True),
("die gespeicherte Wahl zaehlt nicht", K, "    local w = L.Wahl()\n    if w == L.AUTO then return L.Client() end\n    return w", "    return L.Client()", True),
("die Wahl wirkt sofort", K, "    return aktiv or L.Client()\nend\n\n-- DER KERN", "    return L.Gewollt()\nend\n\n-- DER KERN", True),
("T fragt die Wahl statt des Festgelegten", K, "    local jetzt = aktiv or L.Client()\n    if jetzt == L.DE then return text end", "    local jetzt = L.Gewollt()\n    if jetzt == L.DE then return text end", True),
("auto wird als Wert gespeichert", K, '    _G.SanaProfile["sprache"] = (wahl ~= L.AUTO) and wahl or nil', '    _G.SanaProfile["sprache"] = wahl', True),
("Unsinn wird angenommen", K, "    if wahl ~= L.AUTO and wahl ~= L.DE and wahl ~= L.EN then return false end\n", "", True),
("Festlegen laeuft nicht", H, "        S.kern.sprache.Festlegen()\n", "", True),
("Muster werden nicht gefragt", K, "    for _, m in ipairs(muster[jetzt] or {}) do", "    for _, m in ipairs({}) do", True),
("Muster roh gerufen", K, "            local ok, neu = pcall(string.gsub, text, m[1], m[2])", "            local ok, neu = true, string.gsub(text, m[1], m[2])", True),
("schon Uebersetztes gilt als fehlend", K, "    if L.merken and not fertig[text] then L.fehlt[text] = true end", "    if L.merken then L.fehlt[text] = true end", True),
("Schriften uebersetzen nicht", F, "        return roh(self, Lz(text), ...)", "        return roh(self, text, ...)", True),
("Knoepfe uebersetzen nicht", F, '    k:SetText(Lz(text or ""))', '    k:SetText(text or "")', True),
("Menueeintraege uebersetzen nicht", F, "                local eintrag = wurzel:CreateRadio(Lz(e.text),", "                local eintrag = wurzel:CreateRadio(e.text,", None),
("Statuswort bleibt deutsch", Z, "    if L and L.T then wert = L.T(wert) end\n", "", True),
("Sprachwahl fehlt auf der Seite", F, '        if type(Lg) == "table" and type(Lg.Wahl) == "function" then\n            F.Ueberschrift(inhalt, "Sprache / Language")', '        if false then\n            F.Ueberschrift(inhalt, "Sprache / Language")', True),
("Sprachwahl speichert nicht", F, "                    if Lg.Setzen(wert) then", "                    if true then", True),
("Sprachwahl sagt nichts vom reload", F, '                            and "Die Sprache wechselt nach /reload." or ""', '                            and "" or ""', True),
("ein Eintrag fehlt in der Uebersetzung", E, '    ["Gesundheitsleiste"] = "Health Bar",\n', "", True),
("die Ueberschrift der Sprachwahl uebersetzt", E, '    ["Sprache / Language"] = "Sprache / Language",', '    ["Sprache / Language"] = "Language",', True),
("ein Begriff wieder mit Bindestrich", E, '    ["Klickzauber"] = "Click Casting",', '    ["Klickzauber"] = "Click-casting",', True),
("ein Begriff wieder zusammen, in einem Satz", E, 'Protected unit frames cannot', 'Protected unitframes cannot', True),
("kein Title Case", E, '    ["Unitframes"] = "Unit Frames",', '    ["Unitframes"] = "Unit frames",', True),
("britische Schreibung", E, '    ["Randfarbe"] = "Border Color",', '    ["Randfarbe"] = "Border Colour",', True),
("eine Farbmarke gross", E, '"|cff66ccffPress a Key|r"', '"|Cff66ccffPress a Key|R"', True),
("ein Muster fehlt", E, '    {"^(%d+) Mitglieder$", "%1 members"},\n', "", True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, p, a, b, soll in M:
    if soll is None: continue
    if a is not None:
        s = SRC[p]
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        open(p, "w", encoding="utf8", newline="\n").write(s.replace(a, b))
    rot = []
    for lauf in ("sprache",):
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
