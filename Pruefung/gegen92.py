# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen92.py
"""Gegenproben zu den eigenen Balkentexturen und der Texturauswahl der
Balkenarten (0.76.0). Mehrere Dateien, darum je Mutation: Datei,
Muster, Ersatz, die Laeufe, die sie fangen sollen."""
import subprocess, shutil, atexit, sys, os, signal
DATEIEN = ["Kern/Aussehen.lua", "Oberflaeche/Fenster.lua", "Oberflaeche/Designer.lua",
           "Module/Lebensbalken.lua", "Module/Faehigkeitenbalken.lua",
           "Module/Heilvorschau.lua", "Module/Ressourcenbalken.lua"]
SICHER = "/tmp/sana-gegen92"
os.makedirs(SICHER, exist_ok=True)
for f in DATEIEN: shutil.copy(f, os.path.join(SICHER, f.replace("/", "_")))
def zurueck(*_):
    for f in DATEIEN: shutil.copy(os.path.join(SICHER, f.replace("/", "_")), f)
atexit.register(zurueck)
signal.signal(signal.SIGTERM, lambda *a: (zurueck(), sys.exit(3)))
ALLE = ["balken", "faehigkeiten", "heilvorschau", "ressourcen", "lebensbalken", "designer"]
M = [
("null", None, None, None, ALLE, False),
("eigene kacheln nicht", "Kern/Aussehen.lua", "    if EIGEN_KACHELT[pfad] then return true end\n", "", ["balken"], True),
("ohne REPEAT", "Kern/Aussehen.lua", '        W.Gelingt(tex.SetTexture, tex, pfad, "REPEAT", "REPEAT")\n', "", ["balken"], True),
("REPEAT fuer alle", "Kern/Aussehen.lua", '    if EIGEN_KACHELT[pfad] then\n        W.Gelingt(tex.SetTexture', '    if true then\n        W.Gelingt(tex.SetTexture', ["balken"], True),
("Kachelung nie zurueck", "Kern/Aussehen.lua", "    W.Gelingt(tex.SetHorizTile, tex, kacheln)\n    return kacheln", "    if kacheln then W.Gelingt(tex.SetHorizTile, tex, true) end\n    return kacheln", ["balken"], True),
("BalkenStellen ohne Kachel", "Kern/Aussehen.lua", "    A.KachelStellen(tex, pfad)\n    return tex", "    return tex", ["balken"], True),
("BalkenStellen ohne Textur", "Kern/Aussehen.lua", "    W.Gelingt(balken.SetStatusBarTexture, balken, pfad)\n    local tex = W.Ruf(balken.GetStatusBarTexture, balken)", "    local tex = W.Ruf(balken.GetStatusBarTexture, balken)", ["balken"], True),
("Rippen glatt", "Kern/Aussehen.lua", '{datei = "Rippen",   text = "Rippen",   kachelt = true},', '{datei = "Rippen",   text = "Rippen"},', ["balken"], True),
("Sanft kachelt", "Kern/Aussehen.lua", '{datei = "Sanft",    text = "Sanft"},', '{datei = "Sanft",    text = "Sanft", kachelt = true},', ["balken"], True),
("falscher Ordner", "Kern/Aussehen.lua", '\\\\Media\\\\Balken\\\\") or nil', '\\\\Media\\\\Balkenn\\\\") or nil', ["balken"], True),
("eine fehlt", "Kern/Aussehen.lua", '    {datei = "Glut",     text = "Glut"},\n', "", ["balken"], True),
("nicht in der Auswahl", "Oberflaeche/Fenster.lua", "            KANDIDATEN[#KANDIDATEN + 1] = {wert = e.wert, text = e.text}\n", "", ["balken"], True),
("vor Glatt", "Oberflaeche/Fenster.lua", "            KANDIDATEN[#KANDIDATEN + 1] = {wert = e.wert, text = e.text}\n", "            table.insert(KANDIDATEN, 1, {wert = e.wert, text = e.text})\n", ["balken"], True),
("Faehigkeiten: wert uebergangen", "Module/Faehigkeitenbalken.lua", "    local pfad = eintrag and eintrag.wert\n", "    local pfad = nil\n", ["faehigkeiten"], True),
("Faehigkeiten: ohne Kachel", "Module/Faehigkeitenbalken.lua", "    if pfad then S.kern.aussehen.BalkenStellen(b.leiste, pfad) end", "    if pfad then W.Gelingt(b.leiste.SetStatusBarTexture, b.leiste, pfad) end", ["faehigkeiten"], True),
("Faehigkeiten: nie der Lebensbalken", "Module/Faehigkeitenbalken.lua", "        pfad = Balkentextur(knopf.rahmen)\n    end\n    if pfad then S.kern", "        pfad = S.kern.aussehen.BALKEN_VORGABE\n    end\n    if pfad then S.kern", ["faehigkeiten"], True),
("Heilvorschau: wert uebergangen", "Module/Heilvorschau.lua", "    local pfad = eintrag and eintrag.wert\n", "    local pfad = nil\n", ["heilvorschau"], True),
("Heilvorschau: ohne Kachel", "Module/Heilvorschau.lua", "        if pfad then S.kern.aussehen.BalkenStellen(b, pfad) end", "        if pfad then W.Gelingt(b.SetStatusBarTexture, b, pfad) end", ["heilvorschau"], True),
("Ressourcen: wert uebergangen", "Module/Ressourcenbalken.lua", '    if type(pfad) == "string" and pfad ~= "" then return pfad end\n    return FUELLUNG', "    return FUELLUNG", ["ressourcen"], True),
("Ressourcen: Balken nicht gestellt", "Module/Ressourcenbalken.lua", "    S.kern.aussehen.BalkenStellen(balken, Fuellung(eintrag))\n", "", ["ressourcen"], True),
("Ressourcen: Punkte nicht gestellt", "Module/Ressourcenbalken.lua", "        S.kern.aussehen.BalkenStellen(punkt, Fuellung(eintrag))\n", "", ["ressourcen"], True),
("Ressourcen: leer nicht glatt", "Module/Ressourcenbalken.lua", '    if type(pfad) == "string" and pfad ~= "" then return pfad end\n    return FUELLUNG', '    if type(pfad) == "string" then return pfad end\n    return FUELLUNG', ["ressourcen"], True),
("Leben: Kachelung weg", "Module/Lebensbalken.lua", "        A.KachelStellen(tex, pfad)\n", "", ["lebensbalken"], True),
("Leben: Verlust kachelt nicht", "Module/Lebensbalken.lua", "        if verlust then A.KachelStellen(verlust, pfad) end\n", "", ["lebensbalken"], True),
("Designer: nur Symbol und Leben", "Oberflaeche/Designer.lua", "        linksGilt = Oder(Oder(IstArt(\"symbol\"), IstLebensbalken),\n            Oder(IstRessourcenart, Oder(IstFaehigkeiten, IstHeilvorschau)))})", "        linksGilt = Oder(IstArt(\"symbol\"), IstLebensbalken)})", ["designer"], True),
("Designer: ohne Heilvorschau", "Oberflaeche/Designer.lua", "Oder(IstRessourcenart, Oder(IstFaehigkeiten, IstHeilvorschau)))})", "Oder(IstRessourcenart, IstFaehigkeiten))})", ["designer"], True),
("Designer: ohne Ressourcen", "Oberflaeche/Designer.lua", "Oder(IstRessourcenart, Oder(IstFaehigkeiten, IstHeilvorschau)))})", "Oder(IstFaehigkeiten, IstHeilvorschau))})", ["designer"], True),
("Designer: ueberall", "Oberflaeche/Designer.lua", "        linksGilt = Oder(Oder(IstArt(\"symbol\"), IstLebensbalken),\n            Oder(IstRessourcenart, Oder(IstFaehigkeiten, IstHeilvorschau)))})", "        linksGilt = IstGewaehlt})", ["designer"], True),
]
env = dict(os.environ, SANA=os.getcwd())
def lauf(namen):
    aus = []
    for n in namen:
        r = subprocess.run("cd Pruefung && lua5.1 %s_dry.lua 2>&1" % n, shell=True, capture_output=True, text=True, env=env)
        if "FEHLER" in r.stdout or r.returncode != 0:
            z = [l for l in r.stdout.splitlines() if "FEHLER" in l or "lua5.1:" in l][:1]
            aus.append((n, z[0] if z else "Abbruch %d" % r.returncode))
    return aus
schlecht = 0
for name, datei, alt, neu, laeufe, soll in M:
    if datei:
        s = open(datei, encoding="utf8").read()
        if s.count(alt) != 1:
            print("MUSTER", name, s.count(alt)); schlecht += 1; continue
        open(datei, "w", encoding="utf8", newline="\n").write(s.replace(alt, neu))
    rot = lauf(laeufe)
    zurueck()
    gut = (len(rot) > 0) == soll
    if name == "null" and rot:
        print("Probefahrt auf dem unberuehrten Baum ist ROT -- nichts gemessen:", rot); sys.exit(2)
    if not gut: schlecht += 1
    print(("ok   " if gut else "STUMM/FALSCH "), name, "->", rot[:1])
print("schlecht:", schlecht)
