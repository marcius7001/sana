#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zu den drei Trockenlaeufen, die mit 0.54.0 nachgezogen
wurden: heilvorschau_dry, faehigkeiten_dry, rahmen_dry.

Jede Mutation verbiegt GENAU EINE Stelle im Produktionscode und
erwartet GENAU den Fehler, der dazu gehoert. Bleibt ein Lauf gruen,
ist die zugehoerige Pruefzeile wertlos -- das ist ein Befund, kein
Erfolg.

VIER RIEGEL:
  (a) Abdruck aller angefassten Dateien vorher, Rueckschreiben ueber
      atexit UND ueber die Signale TERM/INT/HUP -- ein Abbruch darf
      den Baum nicht mutiert zuruecklassen.
  (b) Eine Marke, solange eine Mutation steht.
  (c) Eine Probefahrt auf dem UNBERUEHRTEN Baum, die gruen sein MUSS.
  (d) Das Suchmuster wird vor UND nach jeder Fahrt geprueft -- eine
      Mutation, die nicht griff, zaehlt nicht als Erfolg.
"""
import atexit, os, signal, subprocess, sys, glob

PRUEF_DIR = os.path.dirname(os.path.abspath(__file__))
BAUM = os.path.dirname(PRUEF_DIR)
PRUEF = PRUEF_DIR
MARKE = os.path.join(PRUEF, ".gegen63.marke")

# (a) Abdruck
DATEIEN = ["Oberflaeche/Designer.lua", "Pruefung/stube.lua"]
ABDRUCK = {}
for d in DATEIEN:
    with open(os.path.join(BAUM, d), encoding="utf-8") as f:
        ABDRUCK[d] = f.read()

def zurueck():
    for d, t in ABDRUCK.items():
        p = os.path.join(BAUM, d)
        with open(p, encoding="utf-8") as f:
            if f.read() == t:
                continue
        with open(p, "w", encoding="utf-8") as f:
            f.write(t)
    if os.path.exists(MARKE):
        os.remove(MARKE)

atexit.register(zurueck)
def _sig(n, r):
    zurueck()
    sys.exit(128 + n)
for n in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
    signal.signal(n, _sig)

# Fremde Marken: ein Abdruck, der eine fremde Mutation mitnimmt,
# schreibt sie dem Nachbarn beim Zuruecksetzen wieder hinein.
fremd = [m for m in glob.glob(os.path.join(PRUEF, ".gegen*marke"))
         if m != MARKE]
if fremd:
    print("ABBRUCH: fremde Marke liegt: " + ", ".join(fremd))
    sys.exit(2)

def lauf(name):
    p = subprocess.run(["lua5.1", name + "_dry.lua"], cwd=PRUEF,
                       env=dict(os.environ, SANA=BAUM),
                       capture_output=True, text=True)
    return p.stdout + p.stderr

def schreiben(datei, text):
    with open(os.path.join(BAUM, datei), "w", encoding="utf-8") as f:
        f.write(text)

# (c) Probefahrt
LAEUFE = ["designer"]
for n in LAEUFE:
    aus = lauf(n)
    if "alles gut" not in aus:
        print("ABBRUCH: der unberuehrte Baum ist bei " + n + " nicht gruen")
        print(aus[-2000:])
        sys.exit(2)
print("Probefahrt auf dem unberuehrten Baum: gruen\n")

# datei, suchen, ersetzen, lauf, erwarteter Text
M = [
 ("Oberflaeche/Designer.lua",
  "    umriss = RingBauen",
  "    local balkenAttrappe = flaeche:CreateTexture(nil, \"BACKGROUND\")\n"
  "    balkenAttrappe:SetColorTexture(0.2, 0.7, 0.3, 1)\n"
  "    umriss = RingBauen",
  "designer", "4d auf der leeren Vorschauflaeche liegt etwas",
  "Das feste Balkenabbild kehrt auf die Vorschauflaeche zurueck"),

 ("Pruefung/stube.lua",
  "            self._regionen = self._regionen or {}\n"
  "            self._regionen[#self._regionen + 1] = tx\n",
  "",
  "designer", "4d die Stube zaehlt Texturen nicht mit",
  "Die Stube vermerkt Texturen nicht mehr am Elternteil -- der Fall"
  " ist nicht mehr nachstellbar"),

 ("Oberflaeche/Designer.lua",
  "    griff.ox, griff.oy = ox, oy\n",
  "",
  "designer", "4b Mitführen merkt die gesetzte Lage nicht",
  "Mitfuehren merkt die gesetzte Lage nicht mehr -- ZugEnde muesste"
  " wieder messen"),

 ("Oberflaeche/Designer.lua",
  "    local anker, x, y = BesterAnker(teil.region, griff.ox, griff.oy)",
  "    local anker, x, y = BesterAnker(teil.region)",
  "designer", "4b ein Zug mit geheimen Massen schreibt keinen Anker",
  "ZugEnde misst wieder die Region statt die gemerkte Lage zu nehmen"),

 ("Oberflaeche/Designer.lua",
  "        griff.dx, griff.dy = 0, 0",
  "        griff.dx, griff.dy = Zahl(rl, 0) - mx, Zahl(ru, 0) - my",
  "designer", "4b der Greifabstand ist nicht null",
  "Der Rueckfall aus 0.55.1 kehrt zurueck -- dx = -mx, der Indikator"
  " springt aus der Vorschau"),

 ("Oberflaeche/Designer.lua",
  "    griff.ox, griff.oy = nil, nil\n",
  "",
  "designer", "15e Versatz x nach dem Zug",
  "Die gemerkte Lage wird beim Zugbeginn nicht geleert -- ein Klick"
  " ohne Bewegung legt den Indikator dorthin, wo zuletzt einer lag"),

 ("Pruefung/stube.lua",
  "            if type(v) == \"number\" and type(welt.geheimzahlen) == \"table\"\n"
  "                and welt.geheimzahlen[v] then\n"
  "                return true\n"
  "            end\n",
  "",
  "designer", "4b der Greifabstand ist nicht null",
  "Die Stube kennt keine geheimen ZAHLEN mehr -- der Fall ist"
  " nicht mehr nachstellbar"),
]

gut = bzahl = stumm = daneben = 0
for i, (datei, suchen, ersetzen, name, erwartet, was) in enumerate(M, 1):
    bzahl += 1
    quelle = ABDRUCK[datei]
    # (d) Muster VORHER
    if quelle.count(suchen) != 1:
        print("G%-2d DANEBEN  %s: Muster %dx in %s"
              % (i, name, quelle.count(suchen), datei))
        daneben += 1
        continue
    neu = quelle.replace(suchen, ersetzen)
    open(MARKE, "w").write(datei)
    schreiben(datei, neu)
    # (d) Muster NACHHER: Datei geaendert UND Ersatz steht da
    with open(os.path.join(BAUM, datei), encoding="utf-8") as f:
        jetzt = f.read()
    gegriffen = (jetzt != quelle) and (ersetzen == "" or ersetzen in jetzt)
    aus = lauf(name) if gegriffen else ""
    schreiben(datei, quelle)
    os.remove(MARKE)

    if not gegriffen:
        print("G%-2d DANEBEN  %s: die Mutation griff nicht" % (i, name))
        daneben += 1
    elif erwartet is None:
        if "alles gut" in aus:
            print("G%-2d Grenze   %s: %s" % (i, name, was))
            gut += 1
        else:
            print("G%-2d DANEBEN  %s: %s -- unerwartet rot" % (i, name, was))
            daneben += 1
    elif erwartet in aus:
        print("G%-2d ok       %s: %s" % (i, name, was))
        gut += 1
    elif "alles gut" in aus:
        print("G%-2d STUMM !! %s: %s -- Lauf blieb gruen" % (i, name, was))
        stumm += 1
    else:
        print("G%-2d DANEBEN  %s: %s -- anderer Fehler" % (i, name, was))
        for z in aus.splitlines():
            if "FEHLER" in z or "lua5.1" in z:
                print("        " + z)
        daneben += 1

print("\n---- %d Gegenproben: %d ok, %d stumm, %d daneben"
      % (bzahl, gut, stumm, daneben))
sys.exit(1 if (stumm or daneben) else 0)
