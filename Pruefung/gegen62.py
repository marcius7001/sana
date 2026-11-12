#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zu den neuen Pruefzeilen von 0.55.0: die EINE Farbweiche
I.BalkenFarbe und die vier Balkenarten, die sie lesen.

Gemessen werden die Abschnitte, die mit dieser Fassung dazugekommen
sind:

  lebensbalken_dry  Abschnitt 11  Klasse, Gesinnung, eigene Farbe,
                                  Verlauf -- und die Reihenfolge
  faehigkeiten_dry  Abschnitt 10b die Einheitenfarbe NUR auf "Wirken",
                                  und das Alpha des Eintrags
  ressourcen_dry    Abschnitt 9   je Balken, die Punkteleiste als
                                  Ganzes, sonst die Kraftartfarbe
  designer_dry      Abschnitt 5y  I.NimmtBalkenfarbe ist die EINE
                                  Liste, und die zwei Haken stehen
                                  fuer genau diese Arten

JEDE Mutation verbiegt GENAU EINE Stelle im Produktionscode und
erwartet GENAU den Fehler, der dazu gehoert. Bleibt ein Lauf gruen,
ist das ein BEFUND und kein Erfolg -- es sei denn, die MUTATION ist
untauglich, also aendert nichts Beobachtbares. Solche stehen hier mit
null=True und muessen gruen bleiben; wird eine davon rot, ist der Lauf
verfaelscht.

VIER RIEGEL (Begruendung im Skill sana-betrieb, "Mutationsskripte"):
  (a) Abdruck aller angefassten Dateien VOR dem ersten Eingriff,
      zurueckgespielt ueber atexit UND die Signale TERM/INT/HUP.
  (b) Eine Marke, solange eine Mutation steht -- und ein Abbruch,
      wenn eine FREMDE .gegen*marke liegt: ein Abdruck, der eine
      fremde Mutation mitnimmt, schreibt sie beim Zuruecksetzen
      wieder hinein.
  (c) Eine Probefahrt auf dem UNBERUEHRTEN Baum, die gruen sein MUSS.
      Ist sie rot, wird nichts gemessen und nichts behauptet.
  (d) Das Suchmuster VOR und NACH jeder Fahrt: vorher genau einmal im
      Abdruck, nachher "Datei geaendert UND Ersatz steht drin". Eine
      Mutation, die nicht griff, zaehlt nicht als Erfolg.

UND EIN FUENFTER, aus 0.46.0 gelernt: ein Abbruch des Laufes (Lua
wirft) ist KEINE stumme Mutation. Gezaehlt wird darum der
Rueckgabewert mit, nicht nur die FEHLER-Zeilen.

NIE zusammen mit einem Weltenlauf fahren.

Aufruf:  python3 Pruefung/gegen62.py [--muster]
"""

import atexit
import glob
import os
import signal
import subprocess
import sys

HIER = os.path.dirname(os.path.abspath(__file__))
BAUM = os.path.dirname(HIER)
MARKE = os.path.join(HIER, ".gegen62.marke")

# ---------------------------------------------------------------
# Die Mutationen
#
# datei     -- relativ zur Baumwurzel
# muster    -- muss im Abdruck GENAU EINMAL vorkommen
# ersatz    -- was statt dessen hineingeht ("" loescht)
# lauf      -- welcher Trockenlauf gefahren wird
# erwartet  -- Teilzeichenketten; MINDESTENS EINE muss in der
#              Ausgabe stehen
# null      -- True: die Mutation aendert nichts Beobachtbares und
#              der Lauf MUSS gruen bleiben
# ---------------------------------------------------------------
MUTATIONEN = [

    # --- Die eine Weiche: I.BalkenFarbe ----------------------------
    dict(
        name="I.BalkenFarbe liest reaktionsfarbe nicht",
        datei="Rahmen/Indikator.lua",
        muster="    if not r and eintrag.reaktionsfarbe then\n"
               "        r, g, b = Reaktionsfarbe(charakter)\n"
               "    end",
        ersatz="    if not r and false then\n"
               "        r, g, b = Reaktionsfarbe(charakter)\n"
               "    end",
        lauf="lebensbalken",
        erwartet=["11c OHNE KLASSE GREIFT DIE REAKTIONSFARBE NICHT"],
    ),
    dict(
        name="I.BalkenFarbe liest klassenfarbe nicht",
        datei="Rahmen/Indikator.lua",
        muster="    if eintrag.klassenfarbe then r, g, b = Klassenfarbe(charakter) end",
        ersatz="    if false then r, g, b = Klassenfarbe(charakter) end",
        lauf="lebensbalken",
        erwartet=["11b die Klassenfarbe kommt nicht an"],
    ),

    # --- DIE REIHENFOLGE, und zwar in allen drei Modulen -----------
    #
    # Dieselbe Mutation dreimal gefahren, auf drei Laeufen: jeder
    # muss sie FUER SICH bemerken. Ein Modul, dessen Lauf sie nicht
    # bemerkt, haette die Reihenfolge nur geerbt und nicht gemessen
    # -- und beim naechsten Umbau faellt genau dort nichts auf.
    dict(
        name="die Reihenfolge umgedreht: Gesinnung vor Klasse"
             " (Lebensbalken)",
        datei="Rahmen/Indikator.lua",
        muster="    if eintrag.klassenfarbe then r, g, b = Klassenfarbe(charakter) end\n"
               "    if not r and eintrag.reaktionsfarbe then\n"
               "        r, g, b = Reaktionsfarbe(charakter)\n"
               "    end",
        ersatz="    if eintrag.reaktionsfarbe then r, g, b = Reaktionsfarbe(charakter) end\n"
               "    if not r and eintrag.klassenfarbe then\n"
               "        r, g, b = Klassenfarbe(charakter)\n"
               "    end",
        lauf="lebensbalken",
        erwartet=["11d MIT BEIDEN HAKEN GEWINNT DIE GESINNUNG"],
    ),
    dict(
        name="die Reihenfolge umgedreht: Gesinnung vor Klasse"
             " (Faehigkeitenbalken)",
        datei="Rahmen/Indikator.lua",
        muster="    if eintrag.klassenfarbe then r, g, b = Klassenfarbe(charakter) end\n"
               "    if not r and eintrag.reaktionsfarbe then\n"
               "        r, g, b = Reaktionsfarbe(charakter)\n"
               "    end",
        ersatz="    if eintrag.reaktionsfarbe then r, g, b = Reaktionsfarbe(charakter) end\n"
               "    if not r and eintrag.klassenfarbe then\n"
               "        r, g, b = Klassenfarbe(charakter)\n"
               "    end",
        lauf="faehigkeiten",
        erwartet=["10b d MIT BEIDEN HAKEN GEWINNT DIE GESINNUNG"],
    ),
    dict(
        name="die Reihenfolge umgedreht: Gesinnung vor Klasse"
             " (Ressourcenbalken)",
        datei="Rahmen/Indikator.lua",
        muster="    if eintrag.klassenfarbe then r, g, b = Klassenfarbe(charakter) end\n"
               "    if not r and eintrag.reaktionsfarbe then\n"
               "        r, g, b = Reaktionsfarbe(charakter)\n"
               "    end",
        ersatz="    if eintrag.reaktionsfarbe then r, g, b = Reaktionsfarbe(charakter) end\n"
               "    if not r and eintrag.klassenfarbe then\n"
               "        r, g, b = Klassenfarbe(charakter)\n"
               "    end",
        lauf="ressourcen",
        erwartet=["9 MIT BEIDEN HAKEN GEWINNT DIE GESINNUNG"],
    ),

    # --- Die EINE Liste und ihre Nachbarin -------------------------
    dict(
        name="I.NimmtBalkenfarbe gibt fuer eine Art false",
        datei="Rahmen/Indikator.lua",
        muster='    ["ressourcen"]   = true,',
        ersatz='    ["ressourcen"]   = false,',
        lauf="designer",
        erwartet=["5y I.NimmtBalkenfarbe(ressourcen)",
                  "ressourcen: Klassenfarbe"],
    ),
    dict(
        name="I.NimmtEinheitenfarbe nimmt die Balkenarten nicht vorweg",
        datei="Rahmen/Indikator.lua",
        muster="    if BALKENFARBE[art] then return true end\n"
               "    if NUR_VORSCHAU[art] then return false end",
        ersatz="    if NUR_VORSCHAU[art] then return false end",
        lauf="designer",
        erwartet=["5y I.NimmtEinheitenfarbe("],
    ),

    # --- Der Faehigkeitenbalken: NUR die Grundfarbe ----------------
    dict(
        name="der Faehigkeitenbalken faerbt auch den Kanal",
        datei="Module/Faehigkeitenbalken.lua",
        muster="    if not kanal then\n"
               "        local fr, fg, fb = I.BalkenFarbe(b.eintrag, charakter)",
        ersatz="    if true then\n"
               "        local fr, fg, fb = I.BalkenFarbe(b.eintrag, charakter)",
        lauf="faehigkeiten",
        erwartet=["10b c DIE KLASSENFARBE FAERBT AUCH DEN KANAL",
                  "10b d DIE REAKTIONSFARBE FAERBT AUCH DEN KANAL"],
    ),
    dict(
        name="der Faehigkeitenbalken faerbt auch farbeFest",
        datei="Module/Faehigkeitenbalken.lua",
        muster="            CreateColor(b.farbeFest[1], b.farbeFest[2], b.farbeFest[3],\n"
               "                b.farbeFest[4]),",
        ersatz="            CreateColor(grund[1], grund[2], grund[3],\n"
               "                b.farbeFest[4]),",
        lauf="faehigkeiten",
        erwartet=["10b e DIE EINHEITENFARBE FAERBT AUCH farbeFest"],
    ),
    dict(
        name="das Alpha wird festgenagelt",
        datei="Module/Faehigkeitenbalken.lua",
        muster="        if fr then grund = {fr, fg, fb, grund[4]} end",
        ersatz="        if fr then grund = {fr, fg, fb, 1} end",
        lauf="faehigkeiten",
        erwartet=["10b b die Klassenfarbe kommt beim Wirken nicht an",
                  "10b e die Grundfarbe verliert ihr Alpha"],
    ),

    # --- Der Ressourcenbalken: je Balken, nicht je Knopf -----------
    #
    # DREI ERWARTETE ZEILEN, und das ist Absicht: die Mutation fragt
    # mit dem Eintrag, den next(satz) zuerst hergibt, und pairs hat
    # keine Reihenfolge. Welcher der zwei Eintraege das ist, wechselt
    # von Lauf zu Lauf -- dass GEMESSEN wird, wechselt nicht.
    dict(
        name="der Ressourcenbalken fragt einmal je Knopf",
        datei="Module/Ressourcenbalken.lua",
        muster="        local er, eg, eb = I.BalkenFarbe(balken.eintrag, charakter)",
        ersatz="        local _, erstes = next(satz)\n"
               "        local er, eg, eb = I.BalkenFarbe(erstes and erstes.eintrag, charakter)",
        lauf="ressourcen",
        erwartet=["9a DER HAKEN DES EINEN EINTRAGS FAERBT AUCH DEN ANDEREN",
                  "9a die Klassenfarbe kommt am Balken mit Haken nicht an",
                  "9a der Haken am zweiten Eintrag wirkt nicht",
                  "9a der Haken am zweiten Eintrag faerbt den ersten mit"],
    ),
    dict(
        name="die Punkteleiste fragt die Weiche nicht",
        datei="Module/Ressourcenbalken.lua",
        muster='    local kr, kg, kb = I.BalkenFarbe(leiste.eintrag, "player")',
        ersatz="    local kr, kg, kb = nil, nil, nil",
        lauf="ressourcen",
        erwartet=["9b DIE KLASSENFARBE ERREICHT DIE PUNKTE NICHT"],
    ),

    # --- Der Lebensbalken holt die Weiche, statt sie abzuschreiben --
    dict(
        name="der Lebensbalken fragt die Weiche gar nicht",
        datei="Module/Lebensbalken.lua",
        muster="        local r, g, b = I.BalkenFarbe(e, charakter)",
        ersatz="        local r, g, b = nil, nil, nil",
        lauf="lebensbalken",
        erwartet=["11b die Klassenfarbe kommt nicht an",
                  "11c OHNE KLASSE GREIFT DIE REAKTIONSFARBE NICHT"],
    ),

    # --- Der Designer: die zwei Haken fuer genau diese Arten -------
    dict(
        name="der Klassenhaken gilt den Balkenarten nicht",
        datei="Oberflaeche/Designer.lua",
        muster="    local KlassenhakenGilt = Oder(Und(IstAlteArt, NimmtEinheitenfarbe),\n"
               "        NimmtBalkenfarbe)",
        ersatz="    local KlassenhakenGilt = Und(IstAlteArt, NimmtEinheitenfarbe)",
        lauf="designer",
        erwartet=["faehigkeiten: Klassenfarbe",
                  "ressourcen: Klassenfarbe"],
    ),
    dict(
        name="der Satz zur Reaktionsfarbe steht bei jeder Art",
        datei="Oberflaeche/Designer.lua",
        muster='            .. " Grün, gelb oder rot nach Gesinnung.",\n'
               "            RECHTS_INHALT),\n"
               "        linksGilt = KlassenhakenGilt})",
        ersatz='            .. " Grün, gelb oder rot nach Gesinnung.",\n'
               "            RECHTS_INHALT),\n"
               "        linksGilt = nil})",
        lauf="designer",
        erwartet=["heilvorschau: Hinweis Reaktionsfarbe"],
    ),
    dict(
        name="der zweite Klassenfarbhaken kehrt in lebenHaken zurueck",
        datei="Oberflaeche/Designer.lua",
        muster='    Reihe("lebenHaken", {hoehe = 24,\n'
               '        rechts = HakenFeld(rechtsFach, "Farbverlauf", "verlauf", HALB),',
        ersatz='    Reihe("lebenHaken", {hoehe = 24,\n'
               '        links = HakenFeld(rechtsFach, "Klassenfarbe", "klassenfarbe", HALB),\n'
               "        linksGilt = IstLebensbalken,\n"
               '        rechts = HakenFeld(rechtsFach, "Farbverlauf", "verlauf", HALB),',
        lauf="designer",
        erwartet=["DER ZWEITE KLASSENFARBHAKEN STEHT WIEDER IN lebenHaken"],
    ),

    # --- UND DIE NULLMUTATIONEN ------------------------------------
    #
    # Sie muessen GRUEN bleiben. Wird eine davon rot, ist der Lauf
    # verfaelscht -- etwa durch eine liegengebliebene Mutation aus
    # einem abgebrochenen Durchgang.
    dict(
        name="Nullmutation: Maske und Glanz getauscht",
        datei="Module/Lebensbalken.lua",
        muster="                MaskeStellen(knopf, balken)\n"
               "                GlanzStellen(knopf, balken, e)",
        ersatz="                GlanzStellen(knopf, balken, e)\n"
               "                MaskeStellen(knopf, balken)",
        lauf="lebensbalken",
        erwartet=[],
        null=True,
    ),
    # UND EINE, DIE GRUEN BLEIBT UND DAMIT ETWAS SAGT (Regel 13).
    #
    # Der fruehe Ausstieg in I.BalkenFarbe ist ein ZWEITER RIEGEL VOR
    # DEMSELBEN TOR: die zwei ifs darunter fragen dieselben zwei
    # Felder noch einmal, und ohne den Ausstieg faellt die Funktion
    # genauso auf "return nil". Auch die Zaehlerbehauptung
    # ("UnitSelectionColor wird ohne Haken nicht gerufen") bleibt
    # wahr, weil der Aufruf im zweiten if steckt.
    #
    # Hier steht sie als null=True, weil sie nichts BEOBACHTBARES
    # aendert -- und sie ist der Befund dazu: eine Zeile, die auf
    # "weg" gesetzt gruen bleibt, gehoert nach Regel 13 weg.
    # DIESE MUTATION IST ENTFALLEN. Sie entfernte den frueheren
    # zweiten Riegel in I.BalkenFarbe ("wenn weder klassenfarbe noch
    # reaktionsfarbe gesetzt ist, gleich nil") und blieb gruen -- weil
    # die beiden if darunter dieselben Felder noch einmal fragen. Das
    # war KEINE schwache Pruefung, sondern toter Code (Regel 13): der
    # Riegel ist mit 0.55.0 aus Rahmen/Indikator.lua entfernt worden,
    # und damit hat diese Mutation kein Muster mehr.
    dict(
        name="Lebensbalken nagelt das Alpha wieder auf 1",
        datei="Module/Lebensbalken.lua",
        muster="        if r then tex:SetVertexColor(r, g, b, alpha);"
               " return end",
        ersatz="        if r then tex:SetVertexColor(r, g, b, 1);"
               " return end",
        lauf="lebensbalken",
        erwartet="11 die Klassenfarbe nagelt das Alpha auf 1 fest",
    ),
]

# ---------------------------------------------------------------
# (a) Abdruck
# ---------------------------------------------------------------
DATEIEN = sorted({m["datei"] for m in MUTATIONEN})
ABDRUCK = {}
for d in DATEIEN:
    with open(os.path.join(BAUM, d), encoding="utf-8") as f:
        ABDRUCK[d] = f.read()


def zurueck():
    for d, t in ABDRUCK.items():
        p = os.path.join(BAUM, d)
        try:
            with open(p, encoding="utf-8") as f:
                if f.read() == t:
                    continue
        except OSError:
            pass
        with open(p, "w", encoding="utf-8") as f:
            f.write(t)
    if os.path.exists(MARKE):
        os.remove(MARKE)


atexit.register(zurueck)


def _signal(nummer, rahmen):
    zurueck()
    sys.exit(128 + nummer)


for _n in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
    signal.signal(_n, _signal)

# ---------------------------------------------------------------
# (b) Die Marke -- und ein Abbruch bei einer FREMDEN
# ---------------------------------------------------------------
fremd = [m for m in glob.glob(os.path.join(HIER, ".gegen*marke"))
         if m != MARKE]
if fremd:
    print("ABBRUCH: fremde Marke liegt: " + ", ".join(fremd))
    print("Ein Abdruck, der eine fremde Mutation mitnimmt, schreibt"
          " sie beim Zuruecksetzen wieder hinein.")
    sys.exit(2)
if os.path.exists(MARKE):
    print("ABBRUCH: die eigene Marke " + MARKE + " liegt noch.")
    print("Ein voriger Durchgang ist abgebrochen; der Baum kann"
          " mutiert sein. Erst pruefen (git status), dann loeschen.")
    sys.exit(2)

# ---------------------------------------------------------------
# (d) Die Musterprobe, auch allein zu fahren
# ---------------------------------------------------------------


def muster_pruefen():
    schlecht = 0
    for i, m in enumerate(MUTATIONEN, 1):
        n = ABDRUCK[m["datei"]].count(m["muster"])
        if n != 1:
            print("M%-2d %dx in %s: %r" % (i, n, m["datei"],
                                           m["muster"][:60]))
            schlecht += 1
    if schlecht:
        print("\n%d Muster passen nicht genau einmal." % schlecht)
        return False
    print("Muster: alle %d passen genau einmal." % len(MUTATIONEN))
    return True


if "--muster" in sys.argv:
    sys.exit(0 if muster_pruefen() else 1)

if not muster_pruefen():
    sys.exit(2)
print()


def lauf(name):
    p = subprocess.run(["lua5.1", name + "_dry.lua"], cwd=HIER,
                       env=dict(os.environ, SANA=BAUM),
                       capture_output=True, text=True)
    return p.stdout + p.stderr, p.returncode


def schreiben(datei, text):
    with open(os.path.join(BAUM, datei), "w", encoding="utf-8") as f:
        f.write(text)


# ---------------------------------------------------------------
# (c) Die Probefahrt auf dem unberuehrten Baum
# ---------------------------------------------------------------
LAEUFE = sorted({m["lauf"] for m in MUTATIONEN})
for n in LAEUFE:
    aus, rc = lauf(n)
    if "alles gut" not in aus or rc != 0:
        print("ABBRUCH: der unberuehrte Baum ist bei " + n
              + " nicht gruen (rc=" + str(rc) + ")")
        print(aus[-2000:])
        sys.exit(2)
print("Probefahrt auf dem unberuehrten Baum: alle "
      + str(len(LAEUFE)) + " gruen\n")

# ---------------------------------------------------------------
# Die Fahrt
# ---------------------------------------------------------------
gut = stumm = daneben = 0
for i, m in enumerate(MUTATIONEN, 1):
    datei, quelle = m["datei"], ABDRUCK[m["datei"]]
    ist_null = m.get("null") is True

    # (d) vorher
    if quelle.count(m["muster"]) != 1:
        print("M%-2d DANEBEN  %s: Muster %dx"
              % (i, m["name"], quelle.count(m["muster"])))
        daneben += 1
        continue

    neu = quelle.replace(m["muster"], m["ersatz"])
    with open(MARKE, "w", encoding="utf-8") as f:
        f.write(datei + "\n")
    schreiben(datei, neu)

    # (d) nachher: Datei geaendert UND der Ersatz steht drin
    with open(os.path.join(BAUM, datei), encoding="utf-8") as f:
        jetzt = f.read()
    gegriffen = (jetzt != quelle
                 and (m["ersatz"] == "" or m["ersatz"] in jetzt))

    aus, rc = lauf(m["lauf"]) if gegriffen else ("", 0)

    schreiben(datei, quelle)
    os.remove(MARKE)

    if not gegriffen:
        print("M%-2d DANEBEN  %s: die Mutation griff nicht"
              % (i, m["name"]))
        daneben += 1
        continue

    gruen = ("alles gut" in aus) and rc == 0
    getroffen = any(e in aus for e in m["erwartet"])

    if ist_null:
        if gruen:
            print("M%-2d ok/null  %s" % (i, m["name"]))
            gut += 1
        else:
            print("M%-2d DANEBEN  %s: die Nullmutation ist ROT"
                  " -- der Lauf ist verfaelscht" % (i, m["name"]))
            for z in aus.splitlines():
                if "FEHLER" in z or "lua5.1" in z:
                    print("        " + z)
            daneben += 1
        continue

    if getroffen:
        print("M%-2d ok       %s" % (i, m["name"]))
        gut += 1
    elif gruen:
        print("M%-2d STUMM !! %s -- der Lauf blieb gruen"
              % (i, m["name"]))
        stumm += 1
    else:
        # Auch ein Abbruch landet hier, nicht bei "stumm": rc != 0
        # ohne "alles gut" ist ein Fehlschlag, nur nicht der
        # erwartete.
        print("M%-2d DANEBEN  %s -- anderer Fehler (rc=%d)"
              % (i, m["name"], rc))
        for z in aus.splitlines():
            if "FEHLER" in z or "lua5.1" in z:
                print("        " + z)
        daneben += 1

print("\n---- %d Gegenproben: %d ok, %d stumm, %d daneben"
      % (len(MUTATIONEN), gut, stumm, daneben))
sys.exit(1 if (stumm or daneben) else 0)
