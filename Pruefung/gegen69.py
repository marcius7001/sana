#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zu 0.62.0: der Regler zeigt, was im Template gilt.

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
MARKE = os.path.join(PRUEF, ".gegen69.marke")

# (a) Abdruck
DATEIEN = ["Oberflaeche/Designer.lua", "Oberflaeche/Fenster.lua"]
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
  "        if w == 0 and MESSUNG[name] then",
  "        if false and MESSUNG[name] then",
  "designer", "7c der Regler zeigt nicht den wirksamen Wert",
  "Der Regler zeigt wieder die gespeicherte 0"),

 ("Oberflaeche/Designer.lua",
  "            if gemessen and gemessen >= min and gemessen <= max then",
  "            if gemessen then",
  "designer", None,
  "Grenze: ein gemessener Wert ausserhalb der Reglergrenzen kommt"
  " durch -- faengt ein Lauf das?"),

 ("Oberflaeche/Designer.lua",
  "    if type(w) ~= \"number\" or w ~= w or w <= 0 then return nil end",
  "    if type(w) ~= \"number\" then return nil end",
  "designer", "7c eine Breite von 0 gilt als wirksamer Wert",
  "Eine 0 aus einem noch nicht gelegten Teil gilt als Messwert"),

 ("Oberflaeche/Designer.lua",
  "    schriftGroesse = function(r)\n"
  "        return W.Zahl(select(2, W.Ruf(r.GetFont, r)))\n    end,",
  "    schriftGroesse = function(r)\n"
  "        return W.Zahl(W.Ruf(r.GetHeight, r))\n    end,",
  "designer", "7c D.Wirksam misst nicht dieselbe Schriftgroesse",
  "Die Schriftgroesse wird an der falschen Methode gemessen"),

 ("Oberflaeche/Designer.lua",
  '            return text .. " |cff808080(Vorgabe)|r"',
  "            return text",
  "designer", "7c die Beschriftung sagt nicht, dass es die Vorgabe ist",
  "Die Beschriftung verschweigt, dass die Zahl nur die Vorgabe ist"),

 ("Oberflaeche/Designer.lua",
  "        if MESSUNG[name] and Gespeichert() == 0 then",
  "        if MESSUNG[name] then",
  "designer", "7c ein fester Wert gilt als Vorgabe",
  "Auch ein fest eingestellter Wert wird als Vorgabe ausgegeben"),

 ("Oberflaeche/Fenster.lua",
  "    schritt = (type(schritt) == \"number\" and schritt > 0) and schritt or 1\n"
  "\n    local halter = Ohne(\"Frame\", eltern)\n"
  "    Einhaengen(eltern, halter, 46)\n    Anmelden(eltern, halter)\n\n"
  "    local Schreiben = Riegel(halter, schreiben)",
  "    schritt = (type(schritt) == \"number\" and schritt > 0) and schritt or 1\n"
  "\n    local halter = Ohne(\"Frame\", eltern)\n"
  "    Einhaengen(eltern, halter, 46)\n    Anmelden(eltern, halter)\n\n"
  "    local Schreiben = schreiben",
  "designer", None,
  "Grenze: der Auffrischer-Riegel faellt -- der Vergleich im Rueckruf"
  " liegt dahinter und faengt es schon"),

 # BEIDE RIEGEL ZUGLEICH ausgehebelt: der angezeigte Wert weicht vom
 # gespeicherten ab, und dann MUSS der Rueckruf feuern. Einzeln decken
 # die beiden einander -- erst so ist die Behauptung bewiesen.
 ("Oberflaeche/Designer.lua",
  "            if gemessen and gemessen >= min and gemessen <= max then\n"
  "                return gemessen\n            end",
  "            if gemessen and gemessen >= min and gemessen < max then\n"
  "                return gemessen + 1\n            end",
  "designer", "7c der Regler zeigt nicht den wirksamen Wert",
  "Der angezeigte Wert weicht vom gemessenen ab. Gefangen wird das"
  " vom Wertvergleich, NICHT von der Schreibschutzzeile: die liegt"
  " hinter dem Auffrischer-Riegel, den es laengst gibt, und wird"
  " darum erst rot, wenn auch der faellt"),

 ("Oberflaeche/Fenster.lua",
  "        if gerundet == wert then",
  "        if false then",
  "designer", None,
  "Grenze: der Vergleich im Rueckruf faellt -- der Auffrischer-Riegel"
  " liegt davor und faengt es schon"),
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
