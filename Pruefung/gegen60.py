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
MARKE = os.path.join(PRUEF, ".gegen60.marke")

# (a) Abdruck
DATEIEN = ["Module/Heilvorschau.lua", "Module/Lebensbalken.lua",
           "Module/Faehigkeitenbalken.lua", "Kern/Speicher.lua",
           "Rahmen/Knopf.lua"]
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
LAEUFE = ["heilvorschau", "faehigkeiten", "rahmen"]
for n in LAEUFE:
    aus = lauf(n)
    if "alles gut" not in aus:
        print("ABBRUCH: der unberuehrte Baum ist bei " + n + " nicht gruen")
        print(aus[-2000:])
        sys.exit(2)
print("Probefahrt auf dem unberuehrten Baum: gruen\n")

# datei, suchen, ersetzen, lauf, erwarteter Text
M = [
 ("Module/Heilvorschau.lua",
  "return W.Ruf(L.Balken, knopf, eintrag and eintrag.balken)",
  "return W.Ruf(L.Balken, knopf, nil)",
  "heilvorschau", "6d die Wahl kommt beim Modul nicht an",
  "Die Heilvorschau beachtet das Feld balken nicht mehr"),

 ("Module/Heilvorschau.lua",
  "    eigener.leben = leben\n",
  "",
  "heilvorschau", "6d ohne Wahl merkt sich das Modul den falschen Balken",
  "Stellen merkt sich nicht, worauf die Vorschau liegt"),

 ("Module/Heilvorschau.lua",
  "local pfad = Textur(knopf.rahmen, eintrag and eintrag.balken)",
  "local pfad = Textur(knopf.rahmen, nil)",
  "heilvorschau", "6d die Vorschau traegt nicht die Textur",
  "Die Textur kommt ohne Kennung -- also vom ersten Balken"),

 ("Module/Heilvorschau.lua",
  "            b:SetAllPoints(leben)",
  "            b:SetAllPoints(knopf.flaeche)",
  "heilvorschau", "6d der Schild wandert nicht mit",
  "Schild und Heilabsorption liegen auf der Flaeche statt am Balken"),

 ("Module/Lebensbalken.lua",
  "    if type(kennung) == \"string\" and kennung ~= \"\" and satz[kennung] then\n"
  "        return satz[kennung]\n"
  "    end",
  "    if type(kennung) == \"string\" and kennung ~= \"\" then\n"
  "        return satz[kennung]\n"
  "    end",
  "heilvorschau", "6d eine unbekannte Kennung faellt nicht",
  "M.Balken kennt den Rueckfall auf den ersten Balken nicht mehr"),

 ("Module/Faehigkeitenbalken.lua",
  "        local pfad = W.Ruf(L.Textur, rahmen)",
  "        local pfad = nil",
  "faehigkeiten", "3 die Balkentextur folgt nicht dem Lebensbalken",
  "Der Faehigkeitenbalken fragt den Lebensbalken nicht mehr"),

 ("Module/Lebensbalken.lua",
  "    local pfad = e and e.wert\n",
  "    local pfad = nil\n",
  "faehigkeiten", "3 die Balkentextur folgt nicht dem Lebensbalken",
  "M.Textur liest das Feld wert des Eintrags nicht"),

 ("Kern/Speicher.lua",
  '        ["radius"] = 4,',
  '        ["radius"] = 4,\n        ["textur"] = "Interface\\\\Alt\\\\Textur",',
  "faehigkeiten", "3 aussehen.textur steht noch im Abschnitt",
  "Der alte Schluessel steht wieder in den Vorgaben von aussehen"),

 ("Module/Lebensbalken.lua",
  "    local satz = Satz(knopf)\n",
  "    local satz = {}\n",
  "rahmen", "4 kein Lebensbalken angelegt",
  "BalkenAnlegen legt den Balken nicht in den Satz am Knopf"),

 ("Module/Lebensbalken.lua",
  "    local balken = CreateFrame(\"StatusBar\", nil, eltern)",
  "    local balken = CreateFrame(\"StatusBar\", nil, knopf.ueber)",
  "rahmen", "8h der Lebensbalken haengt nicht an der Flaeche",
  "Der Balken haengt an der oberen Ebene statt an seiner"),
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
