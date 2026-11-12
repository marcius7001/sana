#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Gegenproben zu den neuen und geaenderten Behauptungen in
Pruefung/voll_dry.lua, Stand 0.54.0 (der Lebensbalken als zehnte
Indikatorart).

JEDE Mutation greift GENAU EINE Stelle im Produktionscode an und
erwartet GENAU den Fehler, der dazu gehoert. Eine Mutation, die den
Lauf gruen laesst, ist ein BEFUND: dann ist die Pruefzeile wertlos.

Die vier Riegel, die diese Sorte Skript immer hat (Begruendung im
Skill sana-betrieb, "Mutationsskripte"):

  (a) Abdruck aller betroffenen Dateien VOR dem ersten Eingriff,
      zurueckgespielt ueber atexit UND signal.SIGTERM/SIGINT.
  (b) Eine Marke, solange eine Mutation eingespielt ist. Fehlt sie,
      wird nicht zurueckgespielt.
  (c) Eine Probefahrt auf dem UNBERUEHRTEN Baum als erstes. Ist die
      rot, wird nichts gemessen und nichts behauptet (exit 2).
  (d) Das Suchmuster VOR und NACH jeder Fahrt pruefen: genau einmal
      passen. Das findet eine Mutation, die nicht griff, und eine
      liegengebliebene sofort.

Aufruf:  python3 Pruefung/gegen_voll54.py [--muster]
"""

import atexit
import os
import signal
import subprocess
import sys

HIER = os.path.dirname(os.path.abspath(__file__))
BAUM = os.path.dirname(HIER)
MARKE = os.path.join(HIER, ".gegen_voll54.marke")
LAUF = os.path.join(HIER, "voll_dry.lua")

# ---------------------------------------------------------------
# Die Mutationen
#
# feld "muster"  -- muss im Baum GENAU EINMAL vorkommen
# feld "ersatz"  -- was statt dessen hineingeht
# feld "erwartet"-- Teilzeichenketten; MINDESTENS EINE muss in einer
#                   FEHLER-Zeile des Laufs stehen
# ---------------------------------------------------------------
MUTATIONEN = [
    # --- Der neue Besitzer des Maskenradius: Module/Grund.lua -------
    dict(
        name="Grund setzt den Maskenradius nicht mehr",
        datei="Module/Grund.lua",
        muster="local maske = A.Maske(knopf.flaeche, W.Zahl(e and e.radius) or VORGABE.radius)",
        ersatz="local maske = A.Maske(knopf.flaeche)",
        erwartet=["2c Module/Grund hat den Radius nicht gesetzt"],
    ),
    dict(
        name="Grund merkt die Maske nicht als knopf.teile.grundMaske",
        datei="Module/Grund.lua",
        muster="    if maske then knopf.teile.grundMaske = maske end",
        ersatz="    if maske and false then knopf.teile.grundMaske = maske end",
        erwartet=["2a ohne Lebensbalken keine Knopfmaske"],
    ),
    dict(
        name="Grund legt die Maske gar nicht an",
        datei="Module/Grund.lua",
        muster="    if not knopf.flaeche then return end\n"
               "    local maske = A.Maske(knopf.flaeche,",
        ersatz="    if knopf.flaeche then return end\n"
               "    local maske = A.Maske(knopf.flaeche,",
        erwartet=["2a ohne Lebensbalken keine Knopfmaske"],
    ),

    # --- Der Lebensbalken haengt sich NUR an ------------------------
    dict(
        name="Lebensbalken gibt A.Maske doch einen Radius mit",
        datei="Module/Lebensbalken.lua",
        muster="    local maske = A.Maske(knopf.flaeche)\n    if not maske then return end",
        ersatz="    local maske = A.Maske(knopf.flaeche, 4)\n    if not maske then return end",
        erwartet=["2c MaskeStellen hat den Maskenradius mitgesetzt"],
    ),
    dict(
        name="die Glanzkante gibt A.Maske doch einen Radius mit",
        datei="Module/Lebensbalken.lua",
        muster="            and A.Maske(knopf.flaeche) or nil",
        ersatz="            and A.Maske(knopf.flaeche, 4) or nil",
        erwartet=["2c GlanzStellen hat den Maskenradius mitgesetzt"],
    ),
    dict(
        name="Lebensbalken merkt seine Maske nicht (maskeDa)",
        datei="Module/Lebensbalken.lua",
        muster="    balken.maskeDa = maske\nend",
        ersatz="end",
        erwartet=["2 keine Maske am Lebensbalken",
                  "2c der zweite Balken hat keine Maske"],
    ),
    dict(
        name="die Glanzkante merkt ihre Maske nicht (glanzMaske)",
        datei="Module/Lebensbalken.lua",
        muster="            balken.glanzMaske = maske",
        ersatz="            balken.glanzMaske = nil",
        erwartet=["2c keine Glanzmaske nach dem Einzelauffrischen",
                  "2c Glanzmaske und Balkenmaske sind zwei verschiedene",
                  "2c keine Lebensmaske -- Vergleich nicht möglich"],
    ),
    dict(
        name="die Glanzkante holt gar keine Maske",
        datei="Module/Lebensbalken.lua",
        muster="        local maske = (A and type(A.Maske) == \"function\")",
        ersatz="        local maske = (false and type(A.Maske) == \"function\")",
        erwartet=["2c Glanzlinie ohne Maske",
                  "2c keine Glanzmaske nach dem Einzelauffrischen"],
    ),

    # --- Die Masse: I.FlaechenMasse, nicht I.BalkenMasse -----------
    # Die zwei alten Namen am Knopf. Sie sind Waechter (Regel 13) --
    # also braucht jeder seine Mutation, sonst ist nicht gesagt, dass
    # die Zeile ueberhaupt etwas sehen koennte.
    dict(
        name="die Maske haengt wieder als knopf.teile.lebenMaske am Knopf",
        datei="Module/Lebensbalken.lua",
        muster="    maske:An(balken.verlust)\n    balken.maskeDa = maske",
        ersatz="    maske:An(balken.verlust)\n    balken.maskeDa = maske\n"
               "    knopf.teile.lebenMaske = maske",
        erwartet=["2 knopf.teile.lebenMaske gibt es wieder"],
    ),
    dict(
        name="die Verlustflaeche haengt wieder als knopf.teile.lebenVerlust",
        datei="Module/Lebensbalken.lua",
        muster="    balken.verlust = verlust",
        ersatz="    balken.verlust = verlust\n"
               "    knopf.teile.lebenVerlust = verlust",
        erwartet=["2 knopf.teile.lebenVerlust gibt es wieder"],
    ),
    dict(
        name="Lebensbalken bemisst sich mit I.BalkenMasse",
        datei="Module/Lebensbalken.lua",
        muster="    local breite, hoehe = I.FlaechenMasse(eintrag, knopf)",
        ersatz="    local breite, hoehe = I.BalkenMasse(eintrag, knopf)",
        erwartet=["2 die Höhe folgt nicht I.FlaechenMasse"],
    ),
    dict(
        name="I.FlaechenMasse nimmt bei Hoehe 0 nicht die Knopfhoehe",
        datei="Rahmen/Indikator.lua",
        muster="    if h <= 0 then\n        h = bezug and W.Zahl(bezug:GetHeight()) or nil\n"
               "        if type(h) ~= \"number\" or h <= 0 then h = MASS_RUECKFALL end\n"
               "    end\n    return b, h\nend",
        ersatz="    if h <= 0 then\n        h = nil\n"
               "        if type(h) ~= \"number\" or h <= 0 then h = MASS_RUECKFALL end\n"
               "    end\n    return b, h\nend",
        erwartet=["2 Höhe 0 gibt nicht die Knopfhöhe"],
    ),

    # --- Die Textur kommt aus dem Eintrag --------------------------
    dict(
        name="M.Textur liest den Pfad nicht aus dem Eintrag",
        datei="Module/Lebensbalken.lua",
        muster="    local e = Eintrag(rahmen, kennung)\n    local pfad = e and e.wert",
        ersatz="    local e = Eintrag(rahmen, kennung)\n    local pfad = nil",
        erwartet=["2 Bericht nennt die Textur nicht",
                  "2 M.Textur weicht vom Bericht ab"],
    ),
    dict(
        name="AussehenStellen nimmt die Textur nicht aus dem Eintrag",
        datei="Module/Lebensbalken.lua",
        muster="    local pfad = (type(e.wert) == \"string\" and e.wert ~= \"\")\n"
               "        and e.wert or R_TEXTUR",
        ersatz="    local pfad = R_TEXTUR",
        erwartet=["2 Balkenpfad nicht gesetzt",
                  "2 kachelnder Atlas kachelt nicht"],
    ),

    # --- Farbe und Verlauf aus dem Eintrag -------------------------
    # NACHGEZOGEN AUF 0.55.0. Das alte Muster war
    #   "    if e.klassenfarbe and charakter then"
    # -- die halbe Abschrift der Farbweiche, die bis 0.54.1 in
    # AussehenStellen stand. Seit 0.55.0 holt die Datei die EINE
    # Weiche I.BalkenFarbe (Klasse zuerst, Gesinnung als Rueckfall),
    # und das Muster gab es nicht mehr: die Gegenprobe meldete
    # "Muster 0x" und hat nichts mehr gemessen.
    #
    # Gegriffen wird jetzt der Aufruf selbst. Damit faellt beides
    # weg -- Klassen- UND Reaktionsfarbe --, und voll_dry schlaegt
    # an derselben Zeile an wie vorher.
    dict(
        name="die Farbweiche wird gar nicht gefragt",
        datei="Module/Lebensbalken.lua",
        muster="        local r, g, b = I.BalkenFarbe(e, charakter)",
        ersatz="        local r, g, b = nil, nil, nil",
        erwartet=["2 Klassenfarbe Rot"],
    ),
    dict(
        name="die eigene Farbe des Eintrags wird nicht gelesen",
        datei="Module/Lebensbalken.lua",
        muster="    local f = type(e.farbe) == \"table\" and e.farbe or R_EIGEN",
        ersatz="    local f = R_EIGEN",
        erwartet=["2 eigene Farbe kommt nicht am Balken an"],
    ),
    dict(
        name="prozentSkala wird nicht je Eintrag gelesen",
        datei="Module/Lebensbalken.lua",
        muster="local function Skala(e)\n    local n = W.Zahl(e and e.prozentSkala)",
        ersatz="local function Skala(e)\n    local n = 1",
        erwartet=["5 Zielzielkurve nicht auf Skala 100",
                  "5 VerlaufNeu hat den alten Satz behalten"],
    ),

    # --- Der Satz je Kennung und der oeffentliche Weg --------------
    dict(
        name="der Satz haengt wieder unter knopf.teile.leben",
        datei="Module/Lebensbalken.lua",
        muster="    local s = teile[NAME]\n    if type(s) ~= \"table\" then s = {} teile[NAME] = s end",
        ersatz="    local s = teile[\"leben\"]\n    if type(s) ~= \"table\" then s = {} teile[\"leben\"] = s end",
        erwartet=["2a knopf.teile.leben gibt es wieder",
                  "2 kein Lebensbalken"],
    ),
    dict(
        name="M.Balken ohne Kennung findet den ersten nicht",
        datei="Module/Lebensbalken.lua",
        muster="    for _, e in ipairs(Eintraege(knopf.rahmen)) do\n        local k = Kennung(e)\n"
               "        if k and satz[k] then return satz[k] end\n    end",
        ersatz="    for _, e in ipairs({}) do\n        local k = Kennung(e)\n"
               "        if k and satz[k] then return satz[k] end\n    end",
        erwartet=["2 kein Lebensbalken"],
    ),
    dict(
        name="Eintraege siebt die Art nicht aus (jeder Indikator gilt)",
        datei="Module/Lebensbalken.lua",
        muster="        if type(e) == \"table\" and e.art == NAME and e.an ~= false then",
        ersatz="        if type(e) == \"table\" and e.an ~= false then",
        erwartet=["2a lebensbalken steht in der Werksvorgabe der Gruppe"],
    ),
    dict(
        name="Auffrischen kennt \"indikatoren\" nicht",
        datei="Module/Lebensbalken.lua",
        muster="    local neu = (was == nil or was == \"aussehen\" or was == \"groesse\"\n"
               "        or was == \"indikatoren\")",
        ersatz="    local neu = (was == nil or was == \"aussehen\" or was == \"groesse\")",
        erwartet=["2c der zweite Balken entstand nicht"],
    ),

    # --- Die Art ist angemeldet ------------------------------------
    dict(
        name="lebensbalken ist nicht mehr NurVorschau",
        datei="Rahmen/Indikator.lua",
        muster="[\"punkte\"] = true, [\"lebensbalken\"] = true}",
        ersatz="[\"punkte\"] = true, [\"lebensbalken\"] = false}",
        erwartet=["2a lebensbalken ist nicht NurVorschau",
                  "2a nicht sechs Arten sind NurVorschau"],
    ),
    dict(
        name="die Quelle lebensbalken traegt jede Art",
        datei="Module/Lebensbalken.lua",
        muster="        arten = {[NAME] = true},",
        ersatz="        arten = nil,",
        erwartet=["2a lebensbalken trägt ", "2a nicht sechs Arten"],
    ),

    # --- Die acht entfallenen Schluessel ---------------------------
    dict(
        name="\"textur\" steht wieder in den Vorgaben von aussehen",
        datei="Kern/Speicher.lua",
        muster="        [\"schattenStaerke\"] = 100,      -- Prozent, 10 bis 200",
        ersatz="        [\"schattenStaerke\"] = 100,      -- Prozent, 10 bis 200\n"
               "        [\"textur\"] = \"Interface\\\\Buttons\\\\WHITE8x8\",",
        erwartet=["\"textur\" steht noch"],
    ),
    dict(
        name="\"glanz\" steht wieder in den Vorgaben von aussehen",
        datei="Kern/Speicher.lua",
        muster="        [\"schatten\"] = false,\n        [\"schattenStaerke\"] = 100,",
        ersatz="        [\"schatten\"] = false,\n        [\"glanz\"] = false,\n"
               "        [\"schattenStaerke\"] = 100,",
        erwartet=["\"glanz\" steht noch"],
    ),
    dict(
        name="V.NeuerEintrag traegt glanz nicht mehr",
        datei="Kern/Vorlage.lua",
        muster="        glanz = false,",
        ersatz="        glanz = nil,",
        erwartet=["2c V.NeuerEintrag trägt glanz nicht",
                  "2c Glanz aus der Vorgabe des Eintrags"],
    ),
]


# ---------------------------------------------------------------
# Riegel (a) und (b): Abdruck und Marke
# ---------------------------------------------------------------
BETROFFEN = sorted({m["datei"] for m in MUTATIONEN})
ABDRUCK = {}


def abdruck_nehmen():
    for rel in BETROFFEN:
        pfad = os.path.join(BAUM, rel)
        with open(pfad, "rb") as f:
            ABDRUCK[rel] = f.read()


def zurueckspielen(grund="atexit"):
    """Spielt NUR zurueck, wenn die Marke steht (Riegel b)."""
    if not os.path.exists(MARKE):
        return
    for rel, roh in ABDRUCK.items():
        with open(os.path.join(BAUM, rel), "wb") as f:
            f.write(roh)
    os.remove(MARKE)
    sys.stderr.write("** Baum zurueckgespielt (%s)\n" % grund)


def marke_setzen(text):
    with open(MARKE, "w", encoding="utf-8") as f:
        f.write(text + "\n")


def signal_fangen(signum, _rahmen):
    zurueckspielen("Signal %d" % signum)
    sys.exit(128 + signum)


atexit.register(zurueckspielen)
signal.signal(signal.SIGTERM, signal_fangen)
signal.signal(signal.SIGINT, signal_fangen)


# ---------------------------------------------------------------
# Hilfsmittel
# ---------------------------------------------------------------
def lesen(rel):
    with open(os.path.join(BAUM, rel), encoding="utf-8") as f:
        return f.read()


def schreiben(rel, text):
    with open(os.path.join(BAUM, rel), "w", encoding="utf-8") as f:
        f.write(text)


def fahren():
    """Faehrt voll_dry.lua und gibt (fehlerzeilen, abbruch) zurueck.

    Ein Gegenprobenzaehler, der nur FEHLER-Zeilen zaehlt, haelt eine
    Mutation, die den Lauf WIRFT, fuer stumm. Darum wird der Abbruch
    mitgezaehlt und mitgemeldet.
    """
    p = subprocess.run(
        ["lua5.1", "voll_dry.lua"],
        cwd=HIER, env=dict(os.environ, SANA=BAUM),
        capture_output=True, text=True, timeout=300)
    ausgabe = (p.stdout or "") + (p.stderr or "")
    zeilen = [z for z in ausgabe.splitlines() if z.startswith("FEHLER:")]
    abbruch = None
    if p.returncode != 0 or "stack traceback" in ausgabe:
        for z in ausgabe.splitlines():
            if z.startswith("lua5.1:"):
                abbruch = z.strip()
                break
        if abbruch is None:
            abbruch = "Rueckgabe %d" % p.returncode
    return zeilen, abbruch


def muster_zaehlen():
    """Riegel (d): jedes Muster muss GENAU EINMAL im Baum stehen."""
    schlecht = []
    for m in MUTATIONEN:
        n = lesen(m["datei"]).count(m["muster"])
        if n != 1:
            schlecht.append("%s: Muster %dx in %s -- %s"
                            % (m["name"], n, m["datei"], m["muster"][:60]))
    return schlecht


# ---------------------------------------------------------------
def main():
    nur_muster = "--muster" in sys.argv

    # Riegel (d), vor allem anderen: ein Muster, das nicht genau
    # einmal passt, heisst entweder "der Code hat sich geaendert" oder
    # "eine Mutation ist liegengeblieben". Beides macht jede Messung
    # danach wertlos.
    schlecht = muster_zaehlen()
    if schlecht:
        print("MUSTER PASSEN NICHT:")
        for z in schlecht:
            print("  " + z)
        return 2
    print("Muster: alle %d passen genau einmal." % len(MUTATIONEN))
    if nur_muster:
        return 0

    abdruck_nehmen()

    # Riegel (c): Probefahrt auf dem UNBERUEHRTEN Baum.
    print("Nullmutation (unberuehrter Baum) ...")
    zeilen, abbruch = fahren()
    if abbruch or zeilen:
        print("  ROT -- es wird nichts gemessen und nichts behauptet.")
        if abbruch:
            print("  Abbruch: " + abbruch)
        for z in zeilen[:20]:
            print("  " + z)
        return 2
    print("  gruen.")

    stumm = []
    falsch = []
    for i, m in enumerate(MUTATIONEN, 1):
        rel = m["datei"]
        roh = lesen(rel)
        assert roh.count(m["muster"]) == 1
        marke_setzen("%s | %s" % (rel, m["name"]))
        schreiben(rel, roh.replace(m["muster"], m["ersatz"]))

        # Riegel (d) in der Mitte: griff die Mutation ueberhaupt?
        # NICHT ueber "das Muster ist weg": eine Mutation, die eine
        # Zeile HINZUFUEGT, laesst das Muster absichtlich stehen.
        # Gefragt wird darum: hat sich die Datei geaendert, und steht
        # der Ersatz drin?
        nachher = lesen(rel)
        gegriffen = (nachher != roh and nachher.count(m["ersatz"]) >= 1)

        zeilen, abbruch = fahren()

        schreiben(rel, roh)
        os.remove(MARKE)
        # Riegel (d) danach: das Muster muss wieder genau einmal da sein.
        if lesen(rel).count(m["muster"]) != 1:
            print("!! Zuruecknahme misslungen in %s -- Abbruch" % rel)
            return 2

        if not gegriffen:
            falsch.append(m["name"] + " (Mutation griff nicht)")
            print("%2d. %-58s MUTATION GRIFF NICHT" % (i, m["name"][:58]))
            continue

        getroffen = None
        for erw in m["erwartet"]:
            for z in zeilen:
                if erw in z:
                    getroffen = erw
                    break
            if getroffen:
                break

        if getroffen:
            print("%2d. %-58s laut: %s" % (i, m["name"][:58], getroffen))
        elif abbruch:
            # Laut, aber nicht der erwartete Fehler. Das ist kein
            # Erfolg: eine Behauptung, die nur "irgendwo wirft es",
            # misst nicht die gemeinte Sache.
            falsch.append("%s (wirft statt zu melden: %s)"
                          % (m["name"], abbruch))
            print("%2d. %-58s WIRFT: %s" % (i, m["name"][:58], abbruch))
        elif zeilen:
            falsch.append("%s (andere Fehler: %s)"
                          % (m["name"], zeilen[0]))
            print("%2d. %-58s ANDERER FEHLER: %s"
                  % (i, m["name"][:58], zeilen[0]))
        else:
            stumm.append(m["name"])
            print("%2d. %-58s STUMM -- die Pruefzeile ist wertlos"
                  % (i, m["name"][:58]))

    print("")
    print("%d Mutationen, %d stumm, %d daneben."
          % (len(MUTATIONEN), len(stumm), len(falsch)))
    for z in stumm:
        print("  STUMM: " + z)
    for z in falsch:
        print("  DANEBEN: " + z)

    # Und am Ende noch einmal Riegel (d) ueber den ganzen Baum.
    schlecht = muster_zaehlen()
    if schlecht:
        print("ACHTUNG -- nach dem Lauf passen Muster nicht mehr:")
        for z in schlecht:
            print("  " + z)
        return 2
    return 0 if not (stumm or falsch) else 1


if __name__ == "__main__":
    sys.exit(main())
