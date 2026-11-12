#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zu 0.59.0: die Knopfreihe der linken Designerspalte.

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
MARKE = os.path.join(PRUEF, ".gegen66.marke")

# (a) Abdruck
DATEIEN = ["Oberflaeche/Designer.lua"]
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

# datei, suchen, ersetzen, lauf, erwarteter Text, was
M = [
 ("Oberflaeche/Designer.lua",
  '    Setzen(F.Knopf(linksFach, "Ebene +", function()\n'
  "        if not (V and gewaehlt) then return end\n"
  "        V.Verschieben(vorlagenart, gewaehlt, -1)",
  '    Setzen(F.Knopf(linksFach, "Ebene +", function()\n'
  "        if not (V and gewaehlt) then return end\n"
  "        V.Verschieben(vorlagenart, gewaehlt, 1)",
  "designer", '7b "Ebene +" schiebt nicht nach OBEN',
  "Die beiden Ebenenknoepfe tun das Gegenteil ihrer Beschriftung"),

 ("Oberflaeche/Designer.lua",
  '    Setzen(F.Knopf(linksFach, "Ebene +", function()',
  '    Setzen(F.Knopf(linksFach, "Hoch", function()',
  "designer", '7b der Knopf "Ebene +" fehlt',
  "Der alte Name kehrt zurueck"),

 ("Oberflaeche/Designer.lua",
  "    end, LINKS_BREITE), 0, 2)",
  "    end, LINKS_BREITE), 0, 0)",
  "designer", "7b Entfernen steht nicht unter den Ebenenknoepfen",
  "Entfernen steht wieder oben statt ganz unten"),

 ("Oberflaeche/Designer.lua",
  "    end, EBENE_BREITE), EBENE_BREITE + 4, 1)",
  "    end, EBENE_BREITE), 0, 0)",
  "designer", "7b die Ebenenknoepfe stehen nicht in derselben Reihe",
  "Die zwei Ebenenknoepfe stehen uebereinander statt nebeneinander"),

 ("Oberflaeche/Designer.lua",
  '    local katalogHalter = F.Liste(linksFach, nil, KatalogEintraege,',
  '    local katalogHalter = F.Liste(linksFach, "Anlegen", KatalogEintraege,',
  "designer", "7b die Katalogliste traegt wieder eine Beschriftung",
  "Die Beschriftung kehrt zurueck und nimmt der Liste die halbe Breite"),

 ("Oberflaeche/Designer.lua",
  "    local EBENE_BREITE = math.floor((LINKS_BREITE - 4) / 2)",
  "    local EBENE_BREITE = math.floor((LINKS_BREITE - 4) / 2) + 0",
  "designer", None,
  "Grenze: Nullmutation -- der Lauf MUSS gruen bleiben"),

 # --- Die Flucht (0.59.1) ---
 ("Oberflaeche/Designer.lua",
  "local LINKS_BREITE = 200",
  "local LINKS_BREITE = 206",
  "designer", "endet nicht am rechten Rand",
  "Die Spalte ist wieder breiter als Blizzards Knopfdeckel --"
  " Entfernen bleibt schmaler als der Rest"),

 ("Oberflaeche/Designer.lua",
  '        function(wert) AusKatalog(wert) end,\n        LINKS_BREITE)',
  '        function(wert) AusKatalog(wert) end,\n        LINKS_INHALT)',
  "designer", "endet nicht am rechten Rand",
  "Die Katalogliste bekommt wieder die Rollfachbreite und endet zu frueh"),

 ("Oberflaeche/Designer.lua",
  "    local EBENE_BREITE = math.floor((LINKS_BREITE - 4) / 2)",
  "    local EBENE_BREITE = math.floor((LINKS_BREITE - 4) / 2) - 20",
  "designer", "endet nicht am rechten Rand",
  "Die zwei Ebenenknoepfe fuellen ihre Reihe nicht mehr aus"
  " (die Luecken-Zeile liegt hinter demselben Tor und ist der"
  " schwaechere Riegel -- der Randvergleich meldet zuerst)"),

 ("Oberflaeche/Designer.lua",
  "    end, LINKS_BREITE), 0, 2)",
  "    end, LINKS_BREITE - 30), 0, 2)",
  "designer", "endet nicht am rechten Rand",
  "Entfernen wird schmaler als die Spalte"),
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
