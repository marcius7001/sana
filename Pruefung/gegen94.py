# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen94.py
"""Gegenproben zu 0.77.0: die harmonisierte Designer-Spalte und das
Muster in der Texturauswahl."""
import subprocess, shutil, atexit, sys, os
DATEIEN = ["Oberflaeche/Designer.lua", "Oberflaeche/Fenster.lua", "Kern/Aussehen.lua"]
SRC = {}
for p in DATEIEN:
    b = "/tmp/sana-gegen94-" + p.replace("/", "_") + ".abdruck"
    shutil.copy(p, b); atexit.register(lambda p=p, b=b: shutil.copy(b, p))
    SRC[p] = open(p, encoding="utf8").read()
D, F, A = DATEIEN
M = [
("null", None, None, None, False),
# --- Muster
("Muster wird nie gebaut", F, 'if type(e.muster) == "string" and e.muster ~= "" then', 'if false then', True),
("Liste traegt kein Muster", F, "art = k.art, muster = k.wert}", "art = k.art}", True),
("Muster zeigt immer dieselbe Textur", F, "        W.Gelingt(tex.SetTexture, tex, e.muster)\n    end\n    if type(A)", '        W.Gelingt(tex.SetTexture, tex, "Interface\\\\Buttons\\\\WHITE8x8")\n    end\n    if type(A)', True),
("Atlas als Datei gesetzt", F, '    if e.art == "atlas" then\n        W.Gelingt(tex.SetAtlas, tex, e.muster)', '    if false then\n        W.Gelingt(tex.SetAtlas, tex, e.muster)', True),
("Datei als Atlas gesetzt", F, '    if e.art == "atlas" then\n        W.Gelingt(tex.SetAtlas, tex, e.muster)', '    if true then\n        W.Gelingt(tex.SetAtlas, tex, e.muster)', True),
("Muster ohne Groesse", F, "    W.Gelingt(tex.SetSize, tex, MUSTER_BREITE, MUSTER_HOEHE)\n", "", True),
("Zeile meldet keine Breite", F, "    return breite + 2 * MUSTER_LUFT + MUSTER_BREITE + 24, 20", "    return nil", True),
("Zeile nur so breit wie der Text", F, "    return breite + 2 * MUSTER_LUFT + MUSTER_BREITE + 24, 20", "    return breite, 20", True),
("geliehene Textur gefaerbt", F, "    local breite = 0\n    local fs = knopf.fontString", "    tex:SetVertexColor(1, 0, 0)\n    local breite = 0\n    local fs = knopf.fontString", True),
("geliehene Textur gekachelt", F, "    local breite = 0\n    local fs = knopf.fontString", "    A.KachelStellen(tex, e.muster)\n    local breite = 0\n    local fs = knopf.fontString", True),
("kein Ausschnitt bei kachelnden", F, "        W.Gelingt(tex.SetTexCoord, tex, 0, MUSTER_BREITE / A.EIGEN_BREITE, 0, 1)\n", "", True),
("Ausschnitt bei allen", F, "        and A.EigenKachelt(e.muster) then", "        and true then", True),
("Ausschnitt falsch breit", A, "A.EIGEN_BREITE = 256", "A.EIGEN_BREITE = 128", True),
("AttachTexture ungeschuetzt", F, "    local tex = W.Ruf(knopf.AttachTexture, knopf)", "    local tex = knopf:AttachTexture()", True),
("AddInitializer ungeschuetzt", F, "    return W.Gelingt(function()\n        beschreibung:AddInitializer(function(knopf)\n            return MusterStellen(knopf, e)\n        end)\n    end)", "    beschreibung:AddInitializer(function(knopf)\n        return MusterStellen(knopf, e)\n    end)", True),
("jeder Eintrag bekommt ein Muster", F, 'if type(e.muster) == "string" and e.muster ~= "" then', 'e.muster = e.muster or "x" if true then', True),
# --- Spalte
("Indikator an nur auf der Lasche Anzeige", D, "        rechtsGilt = IstGewaehlt})\n\n    Reihe(\"art\", {hoehe = 24,\n        links = Auswahl", "        rechtsGilt = function() if IstAuren() then return AurenReihe(\"anzeige\")() end return IstGewaehlt() end})\n\n    Reihe(\"art\", {hoehe = 24,\n        links = Auswahl", True),
("Indikator an fehlt den Balkenarten", D, "        rechtsGilt = IstGewaehlt})\n\n    Reihe(\"art\", {hoehe = 24,\n        links = Auswahl", "        rechtsGilt = Oder(IstAlteArt, IstAuren)})\n\n    Reihe(\"art\", {hoehe = 24,\n        links = Auswahl", True),
("Ausrichtung bei jeder Art", D, '            AUSRICHTUNG_NAME, Halb),\n        rechtsGilt = IstArt("text")})', '            AUSRICHTUNG_NAME, Halb),\n        rechtsGilt = IstGewaehlt})', True),
("Text bei jeder Art", D, "        links = wertFeld, linksGilt = TraegtText,", "        links = wertFeld, linksGilt = IstGewaehlt,", True),
("Aussehen nur bei den alten Arten", D, "        linksGilt = Oder(Oder(IstAlteArt, IstLebensbalken),\n            Oder(IstRessourcenart, Oder(IstFaehigkeiten, IstHeilvorschau)))})", "        linksGilt = IstAlteArt})", True),
("Aussehen auch bei den Auren", D, "        linksGilt = Oder(Oder(IstAlteArt, IstLebensbalken),\n            Oder(IstRessourcenart, Oder(IstFaehigkeiten, IstHeilvorschau)))})", "        linksGilt = IstGewaehlt})", True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, p, a, b, soll in M:
    if a is not None:
        s = SRC[p]
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        open(p, "w", encoding="utf8", newline="\n").write(s.replace(a, b))
    rot = []
    for lauf in ("balken", "designer", "rollfach", "bedienteile"):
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
