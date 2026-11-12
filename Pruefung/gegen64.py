#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zu 0.57.0: das Fenster laesst sich in der BREITE ziehen.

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
MARKE = os.path.join(PRUEF, ".gegen64.marke")

# (a) Abdruck
DATEIEN = ["Oberflaeche/Fenster.lua", "Oberflaeche/Designer.lua",
           "Oberflaeche/Schriftwahl.lua", "Pruefung/stube.lua"]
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
LAEUFE = ["designer", "voll", "rollfach"]
for n in LAEUFE:
    aus = lauf(n)
    if "alles gut" not in aus:
        print("ABBRUCH: der unberuehrte Baum ist bei " + n + " nicht gruen")
        print(aus[-2000:])
        sys.exit(2)
print("Probefahrt auf dem unberuehrten Baum: gruen\n")

# datei, suchen, ersetzen, lauf, erwarteter Text
# datei, suchen, ersetzen, lauf, erwarteter Text, was
M = [
 # --- Der Kern: die Breite wird weitergereicht ---
 ("Oberflaeche/Fenster.lua",
  "function F.BreitenNachziehen()\n    for i = 1, #breitenNachzieher do",
  "function F.BreitenNachziehen()\n    for i = 1, 0 do",
  "voll", "7c3 der Baustein ist nicht mitgewachsen",
  "Die Nachzieherliste laeuft leer -- die Bausteine bleiben schmal"),

 ("Oberflaeche/Fenster.lua",
  "    Lauf()\n    breitenNachzieher[#breitenNachzieher + 1] = Lauf",
  "    Lauf()",
  "voll", "7c3 der Baustein ist nicht mitgewachsen",
  "Bemessung traegt sich nicht mehr ein -- einmal gebaut, nie wieder"),

 ("Oberflaeche/Fenster.lua",
  "    local b = W.Zahl(W.Ruf(fenster.GetWidth, fenster))\n    if b then\n"
  "        inhaltBreite = BreiteGeklemmt(b - (RAND + LEISTE + LEISTE_SPALT\n"
  "            + 12 + RAND))\n    end\n",
  "",
  "voll", "7c3 die Inhaltsbreite waechst nicht mit",
  "BreiteGesetzt misst den Rahmen nicht mehr"),

 # --- Die Grenzen ---
 ("Oberflaeche/Fenster.lua",
  "            RAND + LEISTE + LEISTE_SPALT + MaxInhaltBreite() + 12 + RAND,",
  "            RAND + LEISTE + LEISTE_SPALT + INHALT_MIN + 12 + RAND,",
  "voll", "7c2 die Breite ist noch festgenagelt",
  "Min und Max fallen wieder zusammen -- der Riegel von 0.56.0 kehrt zurueck"),

 ("Oberflaeche/Fenster.lua",
  "local INHALT_MIN = 596",
  "local INHALT_MIN = 560",
  "designer", "2b3 BEI MINDESTBREITE HAENGT DIE RECHTE SPALTE HERAUS",
  "Die Mindestbreite unterbietet den 360er-Boden der rechten Spalte"),

 ("Oberflaeche/Fenster.lua",
  "    return math.floor(math.max(INHALT_MIN,",
  "    return math.floor(math.max(INHALT_MIN, 99999 * 0 +",
  "voll", None,
  "Grenze: MaxInhaltBreite ohne Schirmmass -- faengt die Klemme das?"),

 # --- Das Speichern, je Richtung getrennt ---
 ("Oberflaeche/Fenster.lua",
  "    local function BreiteMerken()\n        F.BreiteGesetzt()\n"
  "        Platz()[\"breite\"] = inhaltBreite\n    end",
  "    local function BreiteMerken()\n        F.BreiteGesetzt()\n    end",
  "voll", "7c3 die Breite steht nicht in der Datenbank",
  "Der Breitengriff speichert nicht mehr"),

 ("Oberflaeche/Fenster.lua",
  "    local function HoeheMerken()\n        F.HoeheGesetzt()\n"
  "        Platz()[\"hoehe\"] = inhaltHoehe\n    end",
  "    local function HoeheMerken()\n        F.HoeheGesetzt()\n"
  "        Platz()[\"hoehe\"] = inhaltHoehe\n"
  "        Platz()[\"breite\"] = 600\n    end",
  "voll", "7c3 der Hoehengriff hat die Breite angefasst",
  "Der Hoehengriff schreibt eine Breite mit, die niemand gezogen hat"),

 # --- Die drei Griffe ---
 ("Oberflaeche/Fenster.lua",
  "    f.sanaZiehgriffRechts = GriffBauen(\"RIGHT\", RAND, 80,",
  "    f.sanaZiehgriffRechts = f.sanaZiehgriff or GriffBauen(\"RIGHT\", RAND, 80,",
  "voll", "7c3 zwei Griffe sind derselbe Rahmen",
  "Der rechte Griff ist derselbe Rahmen wie der untere"),

 # --- Der Designer: der Zuwachs geht nach rechts ---
 ("Oberflaeche/Designer.lua",
  "local function RechtsBreite()",
  "local function RechtsBreite() do return 444 end",
  "designer", "2b2 der Zuwachs kommt nicht ganz rechts an",
  "Die rechte Spalte ist wieder eingefroren"),

 # --- Die Attrappe: GetStringHeight haengt an der Breite ---
 ("Pruefung/stube.lua",
  "            local je = BEZUGSZEICHEN\n"
  "            if type(b) == \"number\" and b > 0 then\n"
  "                je = math.max(1, math.floor(b * BEZUGSZEICHEN / BEZUGSBREITE))\n"
  "            end\n",
  "            local je = BEZUGSZEICHEN\n",
  "voll", "7c3 die Kopfzeile waechst beim schmaleren Fenster nicht",
  "Die Attrappe wird wieder blind fuer die Breite"),

 ("Oberflaeche/Fenster.lua",
  "    F.BreitenNachziehen()\n    KopfNachmessen()\n    F.HoehenNachziehen()",
  "    F.BreitenNachziehen()",
  "voll", "7c3 die nutzbare Hoehe folgt der Kopfzeile nicht",
  "BreiteGesetzt zieht die Hoehen nicht nach -- abgeschnittener Text"),

 ("Oberflaeche/Fenster.lua",
  "    if beschreibung ~= nil then kopfText = beschreibung end",
  "    kopfText = beschreibung",
  "voll", "7c3 die Kopfzeile waechst beim schmaleren Fenster nicht",
  "KopfNachmessen ohne Argument leert den Text wieder"),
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
