#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zu 0.58.0: Zahleneingabe und Stepper am Regler.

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
MARKE = os.path.join(PRUEF, ".gegen65.marke")

# (a) Abdruck
DATEIEN = ["Oberflaeche/Fenster.lua"]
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
LAEUFE = ["bedienteile"]
for n in LAEUFE:
    aus = lauf(n)
    if "alles gut" not in aus:
        print("ABBRUCH: der unberuehrte Baum ist bei " + n + " nicht gruen")
        print(aus[-2000:])
        sys.exit(2)
print("Probefahrt auf dem unberuehrten Baum: gruen\n")

# datei, suchen, ersetzen, lauf, erwarteter Text, was
M = [
 ("Oberflaeche/Fenster.lua",
  "            Runden(wert + richtung * schritt))",
  "            Runden(wert + richtung * schritt * 2))",
  "bedienteile", "3b + geht nicht einen Schritt weiter",
  "Ein Stepperklick geht zwei Schritte statt einen"),

 ("Oberflaeche/Fenster.lua",
  "            local z = tonumber(text)\n            if not z then return end\n"
  "            W.Gelingt(regler.SetValue, regler, z)",
  "            W.Gelingt(regler.SetValue, regler, tonumber(text))",
  "bedienteile", "3b ein Vertipper aendert den Wert",
  "Unsinn im Feld wird nicht mehr verworfen -- Runden macht eine 0 daraus"),

 ("Oberflaeche/Fenster.lua",
  "        return math.min(max, math.max(min, w))",
  "        return w",
  "bedienteile", "3b eine zu grosse Zahl wird nicht geklemmt",
  "Runden klemmt nicht mehr -- die getippte Zahl geht durch"),

 ("Oberflaeche/Fenster.lua",
  "        W.Gelingt(minus.SetEnabled, minus, not amMin)\n"
  "        W.Gelingt(plus.SetEnabled, plus, not amMax)\n",
  "",
  "bedienteile", "3b + ist am oberen Anschlag nicht gesperrt",
  "Am Anschlag wird nicht mehr gesperrt -- man klickt ins Leere"),

 ("Oberflaeche/Fenster.lua",
  "        minus:SetAlpha(amMin and 0.35 or 1)\n"
  "        plus:SetAlpha(amMax and 0.35 or 1)\n",
  "",
  "bedienteile", "3b + ist am oberen Anschlag nicht abgeblendet",
  "Am Anschlag sieht man nicht, dass der Knopf aus ist"),

 ("Oberflaeche/Fenster.lua",
  "        local amMin = wert <= min + schritt * 0.5\n"
  "        local amMax = wert >= max - schritt * 0.5",
  "        local amMin = wert <= min\n        local amMax = wert >= max",
  "bedienteile", None,
  "Grenze: die Gleitkomma-Toleranz faellt weg -- faengt ein Lauf das?"),

 ("Oberflaeche/Fenster.lua",
  "    local function Zeigen()\n        FeldZeigen()",
  "    local function Zeigen()\n        local _ = FeldZeigen",
  "bedienteile", "3 die Zahl neben der Beschriftung stimmt nicht",
  "Das Zahlfeld wird nicht mehr nachgezogen"),

 ("Oberflaeche/Fenster.lua",
  "    local function Zeigen()\n        FeldZeigen()\n        SteppernStellen()",
  "    local function Zeigen()\n        FeldZeigen()",
  "bedienteile", "3b + ist am oberen Anschlag nicht gesperrt",
  "Die Stepper werden nach einer Wertaenderung nicht nachgestellt"),

 ("Oberflaeche/Fenster.lua",
  "    local feld, FeldZeigen = FeldBauen(halter, ZAHL,",
  "    local feld, FeldZeigen = FeldBauen(halter, ZAHL + 0 * 1,",
  "bedienteile", None,
  "Grenze: Nullmutation -- der Lauf MUSS gruen bleiben"),

 ("Oberflaeche/Fenster.lua",
  "    local OBEN_FEST = STEPPER + OBEN_LUFT + ZAHL + OBEN_LUFT + STEPPER",
  "    local OBEN_FEST = 0",
  "bedienteile", "3b die Beschriftung laeuft unter den Minusknopf",
  "Die Beschriftung rechnet die Knoepfe nicht ein und ueberlappt sie"),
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
