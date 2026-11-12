#!/usr/bin/env python3
"""
Gegenproben zu Pruefung/lebensbalken_dry.lua (Umbau 0.54.0).

Eine gruene Pruefung, die nichts prueft, ist schlimmer als keine. Dieses
Skript widerlegt jede Behauptung von lebensbalken_dry.lua EINZELN: eine
gezielte Mutation im Produktionscode, dann der Lauf, und GENAU der
zugehoerige Fehler muss kommen.

VIER RIEGEL, die diese Sorte Skript hier immer hat:

  (a) ABDRUCK. Jede .lua unter Module/, Rahmen/, Kern/ und Oberflaeche/
      wird vorher im Speicher gesichert und ueber atexit UND einen
      Signalhandler (TERM/INT/HUP) zurueckgeschrieben. Ein Abbruch --
      auch ein harter -- laesst den Baum nicht mutiert stehen.
      Pruefung/ wird ABSICHTLICH NICHT gesichert und nie angefasst:
      dort arbeiten andere parallel, und ein Zurueckschreiben waere
      genau das, was deren Arbeit verliert.

  (b) MARKE. Solange eine Mutation steht, liegt
      Pruefung/.gegen_leben54.marke mit Datei und Suchmuster darin. Wer
      sie findet, weiss, dass der Baum mutiert ist und welche Stelle.
      (Ein Punktdatei und kein *_dry.lua -- lauf.sh sieht sie nicht.)

  (c) PROBEFAHRT. Erst ein Lauf auf dem UNBERUEHRTEN Baum, in allen
      sechs Welten (2 TOC x voll/KARG/KEINEAUREN). Der MUSS gruen sein;
      sonst sagt eine rote Gegenprobe nichts.

  (d) MUSTERPROBE VOR UND NACH JEDER FAHRT. Das Suchmuster muss vorher
      genau einmal vorkommen, nachher gar nicht, und das Ersatzmuster
      muss dastehen. Eine Mutation, die nicht gegriffen hat, zaehlt
      sonst als Erfolg -- und das ist der haeufigste Weg, auf dem eine
      Gegenprobe luegt.

ZWEI MUTATIONEN BEHAUPTEN EINE GRENZE und muessen GRUEN BLEIBEN. Sie
stehen ausdruecklich als solche da (gruen=True) -- siehe G31 und G32.

EINE STUMME GEGENPROBE (gruen geblieben, obwohl sie es nicht durfte)
ist ein BEFUND: die Pruefzeile ist wertlos und muss geschaerft werden.
Das Skript nennt sie "STUMM" und endet rot.

VORSICHT BACKSLASH: in keinem Suchmuster und in keinem Ersatz dieses
Skripts steht ein Backslash. Lua-Kommentare tragen einen, Lua-Strings
zwei, und Blockersetzungen darueber sind hier schon mehrfach
schiefgegangen. Darum ausschliesslich index-basierte Schnitte ueber
Muster ohne Backslash.

NIE GLEICHZEITIG mit einem anderen Lauf fahren: das Skript mutiert den
gemeinsamen Baum.

Aufruf:  python3 gegen_leben54.py            (aus Pruefung/)
         SANA=<baum> python3 gegen_leben54.py
"""

import atexit
import os
import signal
import subprocess
import sys

HIER = os.path.dirname(os.path.abspath(__file__))
BAUM = os.environ.get("SANA") or os.path.dirname(HIER)
PRUEFUNG = os.path.join(BAUM, "Pruefung")
LAUF = os.path.join(PRUEFUNG, "lebensbalken_dry.lua")
MARKE = os.path.join(PRUEFUNG, ".gegen_leben54.marke")

QUELLORDNER = ("Module", "Rahmen", "Kern", "Oberflaeche")

# -------------------------------------------------
# FREMDE MARKEN -- VOR DEM ABDRUCK
#
# "NIE GLEICHZEITIG mit einem anderen Lauf fahren" ist leicht gesagt
# und beim ersten Versuch sofort passiert: ein Nachbarskript
# (gegen_voll54.py) stand mitten in einer Mutation, und die Probefahrt
# hier wurde rot, weil der Baum nicht der Baum war.
#
# GEFRAGT WIRD VOR DEM ABDRUCK und nicht danach, und das ist der
# Punkt: ein Abdruck, der eine FREMDE Mutation mitnimmt, schreibt sie
# dem Nachbarn beim Zuruecksetzen wieder hinein -- aus einem gestoerten
# Lauf wuerde ein zerstoerter Baum. Jede .gegen*marke in Pruefung/
# heisst "der Baum ist gerade mutiert".
# -------------------------------------------------
_fremd = [n for n in sorted(os.listdir(PRUEFUNG))
          if n.startswith(".gegen") and n.endswith("marke")
          and os.path.join(PRUEFUNG, n) != MARKE]
if _fremd:
    sys.exit("ABBRUCH: ein anderes Mutationsskript steht mitten in"
             " einer Mutation (" + ", ".join(_fremd) + ")."
             " Erst dessen Marke abwarten -- der Baum ist gerade nicht"
             " der Baum.")

# -------------------------------------------------
# (a) Abdruck des Baums
# -------------------------------------------------
abdruck = {}
for _ordner in QUELLORDNER:
    _p = os.path.join(BAUM, _ordner)
    for _n in sorted(os.listdir(_p)):
        if _n.endswith(".lua"):
            _f = os.path.join(_p, _n)
            with open(_f, "rb") as _fh:
                abdruck[_f] = _fh.read()

if not abdruck:
    sys.exit("kein Produktionscode unter " + BAUM + " gefunden")


def zuruecksetzen():
    """Jede gesicherte Datei wieder auf ihren Abdruck. Mehrfach
    ausfuehrbar: was schon stimmt, wird nicht angefasst."""
    for datei, roh in abdruck.items():
        try:
            with open(datei, "rb") as fh:
                if fh.read() == roh:
                    continue
        except OSError:
            pass
        with open(datei, "wb") as fh:
            fh.write(roh)
    if os.path.exists(MARKE):
        os.remove(MARKE)


atexit.register(zuruecksetzen)


def _signal(nummer, _rahmen):
    zuruecksetzen()
    sys.exit(128 + nummer)


for _s in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
    signal.signal(_s, _signal)


# -------------------------------------------------
# Lesen, schneiden, zaehlen
# -------------------------------------------------
def lesen(rel):
    with open(os.path.join(BAUM, rel), "r", encoding="utf-8") as fh:
        return fh.read()


def schreiben(rel, text):
    with open(os.path.join(BAUM, rel), "w", encoding="utf-8") as fh:
        fh.write(text)


def zaehlen(rel, muster):
    return lesen(rel).count(muster)


def schneiden(rel, muster, ersatz):
    """Index-basierter Schnitt: Stelle suchen, Stueck herausnehmen,
    Ersatz einsetzen. Kein Regex, keine Flucht-Zeichen -- und darum
    kein Backslash-Unfall."""
    text = lesen(rel)
    i = text.index(muster)
    schreiben(rel, text[:i] + ersatz + text[i + len(muster):])


# -------------------------------------------------
# Eine Fahrt
# -------------------------------------------------
WELTEN = [("Sana.toc", None), ("Sana_Camelot.toc", None),
          ("Sana.toc", "KARG"), ("Sana_Camelot.toc", "KARG"),
          ("Sana.toc", "KEINEAUREN"), ("Sana_Camelot.toc", "KEINEAUREN")]


def fahren(toc="Sana.toc", schalter=None):
    umgebung = dict(os.environ)
    umgebung["SANA"] = BAUM
    umgebung["TOC"] = toc
    for name in ("KARG", "KEINEAUREN"):
        umgebung.pop(name, None)
    if schalter:
        umgebung[schalter] = "1"
    fertig = subprocess.run(["lua5.1", LAUF], cwd=PRUEFUNG, env=umgebung,
                            stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT)
    return fertig.returncode, fertig.stdout.decode("utf-8", "replace")


# -------------------------------------------------
# DIE MUTATIONEN
#
# Je Eintrag: Kennung, was behauptet wird, Datei, Suchmuster, Ersatz
# und der Text, der im Lauf GENAU dann erscheinen muss. gruen=True
# heisst: diese Mutation behauptet eine GRENZE und muss gruen bleiben.
# -------------------------------------------------
MUTATIONEN = [
    dict(
        kennung="G01",
        sagt="die Art steht in I.ARTEN (und V.FELDER.art deckt sich)",
        datei="Rahmen/Indikator.lua",
        muster='"punkte",\n           "lebensbalken"}',
        ersatz='"punkte"}',
        erwartet="1 lebensbalken fehlt in I.ARTEN",
    ),
    dict(
        kennung="G02",
        sagt="I.ARTEN und V.FELDER.art sind gleich lang und elementweise"
             " gleich (eine Art nur in EINER Liste faellt auf)",
        datei="Rahmen/Indikator.lua",
        # Die Art bleibt in I.ARTEN, wandert aber an das ENDE -- die
        # Mengenprobe bliebe gruen, nur der Reihenvergleich sieht es.
        muster='I.ARTEN = {"text", "symbol", "kasten", "rahmen", "auren",',
        ersatz='I.ARTEN = {"lebensbalken", "symbol", "kasten", "rahmen",'
               ' "auren",',
        erwartet="1 Art 1 weicht ab",
    ),
    dict(
        kennung="G03",
        sagt="die Art ist NurVorschau -- ihr Echtes baut das Modul",
        datei="Rahmen/Indikator.lua",
        muster='["punkte"] = true, ["lebensbalken"] = true}',
        ersatz='["punkte"] = true}',
        erwartet="1 lebensbalken ist nicht NurVorschau",
    ),
    dict(
        kennung="G04",
        sagt="die Quelle ist angemeldet",
        datei="Module/Lebensbalken.lua",
        muster="    return I.QuelleAnmelden(NAME, {",
        ersatz="    if true then return false end\n"
               "    return I.QuelleAnmelden(NAME, {",
        erwartet="1 Quelle lebensbalken ist nicht angemeldet",
    ),
    dict(
        kennung="G05",
        sagt="die Quelle traegt GENAU ihre Art (ohne arten truege sie"
             " jede -- und keine der NurVorschau-Arten)",
        datei="Module/Lebensbalken.lua",
        muster="        arten = {[NAME] = true},\n",
        ersatz="",
        erwartet="1 lebensbalken traegt lebensbalken",
    ),
    dict(
        kennung="G06",
        sagt="KEINE WERKSVORGABE -- und zwar fuer MEHRERE Rahmen. Diese"
             " Mutation trifft nur die Einzelrahmen; ein Blick auf"
             " \"gruppe\" allein haette sie nicht gesehen",
        datei="Kern/Vorlage.lua",
        muster="    return {name, leben}",
        ersatz="    local lb = NeuerEintrag(\"lebensbalken\")\n"
               "    lb.art = \"lebensbalken\"\n"
               "    lb.quelle = \"lebensbalken\"\n"
               "    lb.anker = \"TOPLEFT\"\n"
               "    lb.x, lb.y = 0, 0\n"
               "    lb.breite, lb.hoehe = 0, 0\n"
               "    lb.ebene = \"flaeche\"\n"
               "    return {name, leben, lb}",
        erwartet="2 lebensbalken steht in der Werksvorgabe von spieler",
    ),
    dict(
        kennung="G07",
        sagt="ohne Kennung gilt der erste in der REIHENFOLGE DER"
             " VORLAGE -- nicht eine eigene Ordnung des Satzes",
        datei="Module/Lebensbalken.lua",
        muster="    for _, e in ipairs(Eintraege(knopf.rahmen)) do\n"
               "        local k = Kennung(e)\n"
               "        if k and satz[k] then return satz[k] end\n"
               "    end",
        # Alphabetisch statt Vorlagenreihenfolge. ABSICHTLICH
        # DETERMINISTISCH und nicht pairs(): eine Mutation, deren
        # Ergebnis vom Zufall der Hashordnung abhaengt, ist keine
        # Gegenprobe. Anfangs stimmt sie zufaellig; erst nach dem Zug
        # am Band (V.Verschieben) laeuft sie auseinander.
        ersatz="    local kk = {}\n"
               "    for k in pairs(satz) do kk[#kk + 1] = k end\n"
               "    table.sort(kk)\n"
               "    for _, k in ipairs(kk) do\n"
               "        if satz[k] then return satz[k] end\n"
               "    end",
        erwartet="3 L.BALKEN FOLGT DER REIHENFOLGE DER VORLAGE NICHT",
    ),
    dict(
        kennung="G08",
        sagt="die Masse kommen aus I.FlaechenMasse (0 = Knopfmass in"
             " BEIDEN Achsen) und nicht aus I.BalkenMasse",
        datei="Module/Lebensbalken.lua",
        muster="I.FlaechenMasse(eintrag, knopf)",
        ersatz="I.BalkenMasse(eintrag, knopf)",
        erwartet="4 die Hoehe des Balkens folgt nicht I.FlaechenMasse",
    ),
    dict(
        kennung="G09",
        sagt="die Prozentskala wirkt AUS DEM EINTRAG",
        datei="Kern/Vorlage.lua",
        muster='    {name = "prozentSkala",   art = "zahl", min = 1,'
               ' max = 100},',
        # Als Auswahl -- genau der Fehler, den der Kommentar dort
        # abwehrt: V.Pruefen laesst in einer Auswahl nur Zeichenketten
        # und Wahrheitswerte zu, eine Auswahl {1, 100} fiele durch.
        ersatz='    {name = "prozentSkala",   art = "auswahl",'
               ' werte = {1, 100}},',
        erwartet="5e prozentSkala ist keine Zahl",
    ),
    dict(
        kennung="G10",
        sagt="glanzStaerke geht 10 bis 200 und nicht 0 bis 100 (100"
             " heisst \"wie gezeichnet\", nicht \"voll\")",
        datei="Kern/Vorlage.lua",
        muster='    {name = "glanzStaerke",   art = "zahl", min = 10,'
               ' max = 200},',
        ersatz='    {name = "glanzStaerke",   art = "zahl", min = 0,'
               ' max = 100},',
        erwartet="5h glanzStaerke faengt nicht bei 10 an",
    ),
    dict(
        kennung="G11",
        sagt="M.Textur liest den Pfad aus dem EINTRAG und nicht mehr"
             " aus aussehen.textur",
        datei="Module/Lebensbalken.lua",
        muster="    local pfad = e and e.wert",
        ersatz='    local pfad = (Sp.Rahmenteil(rahmen, "aussehen")'
               " or {}).textur",
        erwartet="6 M.Textur liest den Pfad nicht aus dem Eintrag",
    ),
    dict(
        kennung="G12",
        sagt="DEN MASKENRADIUS BESITZT Module/Grund -- der Lebensbalken"
             " haengt sich nur an und zieht ihn nicht auf den Rueckfall"
             " zurueck (der Fehler von 0.9.2)",
        datei="Module/Lebensbalken.lua",
        muster="    local maske = A.Maske(knopf.flaeche)\n",
        ersatz="    local maske = A.Maske(knopf.flaeche, 4)\n",
        erwartet="7 DER LEBENSBALKEN ZIEHT DEN RADIUS AUF SEINEN"
                 " RUECKFALL ZURUECK",
    ),
    dict(
        kennung="G13",
        sagt="Module/Grund setzt den Radius WIRKLICH (ohne ihn haette"
             " die Maske keinen Besitzer, und der Regler waere still"
             " wirkungslos)",
        datei="Module/Grund.lua",
        muster="A.Maske(knopf.flaeche, W.Zahl(e and e.radius)"
               " or VORGABE.radius)",
        ersatz="A.Maske(knopf.flaeche)",
        erwartet="7 MODULE/GRUND SETZT DEN MASKENRADIUS NICHT",
    ),
    dict(
        kennung="G14",
        sagt="der Lebensbalken haengt sich wirklich an die Maske an"
             " (die Gegenprobe zu G12: ohne diese Zeile waere \"der"
             " Radius steht noch\" auch mit gar keiner Maske gruen)",
        datei="Module/Lebensbalken.lua",
        muster='    if not A or type(A.Maske) ~= "function" then'
               " return end\n    if not balken then return end",
        ersatz="    if true then return end\n"
               "    if not balken then return end",
        erwartet="7 der Balken merkt die Maske nicht als maskeDa",
    ),
    dict(
        kennung="G15",
        sagt="ein verschwundener Eintrag legt den Balken STILL (und"
             " wirft ihn nicht weg -- ein Rahmen laesst sich in WoW"
             " nicht loeschen)",
        datei="Module/Lebensbalken.lua",
        muster="    W.Gelingt(balken.Hide, balken)",
        ersatz="",
        erwartet="8 DER BALKEN STEHT NOCH, OBWOHL DER EINTRAG WEG IST",
    ),
    dict(
        kennung="G16",
        sagt="der Geheimwert geht UNVERAENDERT durch SetValue -- wer"
             " unterwegs rechnet, liefert eine Zahl",
        datei="Module/Lebensbalken.lua",
        muster="        balken:SetValue(wert, GLATT)",
        ersatz="        balken:SetValue(1, GLATT)",
        erwartet="9 DER GEHEIMWERT KOMMT NICHT UNVERAENDERT AM BALKEN AN",
    ),
    dict(
        kennung="G19",
        sagt="die acht Schluessel sind aus den Vorgaben von"
             " \"aussehen\" verschwunden (eine frische Datenbank darf"
             " sie nicht mitbringen)",
        datei="Kern/Speicher.lua",
        muster='        ["schattenStaerke"] = 100,      -- Prozent,'
               " 10 bis 200",
        ersatz='        ["schattenStaerke"] = 100,      -- Prozent,'
               ' 10 bis 200\n        ["textur"] = "irgendwas",',
        erwartet="1 aussehen.textur steht noch in den Vorgaben",
    ),
    dict(
        kennung="G20",
        sagt="ein Satz JE KENNUNG -- zwei Eintraege geben zwei Balken"
             " und nicht zweimal denselben",
        datei="Module/Lebensbalken.lua",
        muster='    return (type(k) == "string" and k ~= "") and k or nil',
        ersatz='    return (type(k) == "string" and k ~= "") and "einer"'
               " or nil",
        erwartet="3 beide Eintraege zeigen auf denselben Balken",
    ),
    dict(
        kennung="G21",
        sagt="der Anker kommt AUS DEM EINTRAG",
        datei="Module/Lebensbalken.lua",
        muster="    local anker = eintrag and eintrag.anker",
        ersatz="    local anker = nil",
        erwartet="4 der zweite Balken haengt nicht an seinem Anker",
    ),
    dict(
        kennung="G22",
        sagt="gemessen wird gegen den KNOPF und nicht gegen das"
             " Elternteil -- die Ebene sagt, worauf der Balken liegt,"
             " nicht wogegen er gemessen wird",
        datei="Module/Lebensbalken.lua",
        muster="    P.Punkt(balken, anker, knopf, anker,",
        ersatz="    P.Punkt(balken, anker, balken:GetParent(), anker,",
        erwartet="4 der Balken misst nicht gegen den Knopf",
    ),
    dict(
        kennung="G23",
        sagt="\"wert\" aus dem Eintrag ist die Textur des Balkens"
             " (gemessen am Balken, nicht an M.Textur -- das ist G11)",
        datei="Module/Lebensbalken.lua",
        muster='    local pfad = (type(e.wert) == "string"'
               ' and e.wert ~= "")\n        and e.wert or R_TEXTUR',
        ersatz="    local pfad = R_TEXTUR",
        erwartet="5a der Balken traegt nicht die Textur aus dem Eintrag",
    ),
    dict(
        kennung="G24",
        sagt="\"klassenfarbe\" aus dem Eintrag geht vor der eigenen"
             " Farbe",
        datei="Module/Lebensbalken.lua",
        muster="    if e.klassenfarbe and charakter then",
        ersatz="    if false and charakter then",
        erwartet="5c die Klassenfarbe kommt nicht an (Rot)",
    ),
    dict(
        kennung="G25",
        sagt="\"verlauf\" und die Prozentskala aus dem Eintrag faerben"
             " den Balken ueber UnitHealthPercent",
        datei="Module/Lebensbalken.lua",
        muster="    local skala = Skala(e)",
        ersatz="    local skala = Skala(nil)",
        erwartet="5e DIE PROZENTSKALA AUS DEM EINTRAG WIRKT NICHT",
    ),
    dict(
        kennung="G26",
        sagt="\"farbeVerlust\" aus dem Eintrag faerbt die"
             " Verlustflaeche",
        datei="Module/Lebensbalken.lua",
        muster='    local fv = type(e.farbeVerlust) == "table"'
               " and e.farbeVerlust or R_VERLUST",
        ersatz="    local fv = R_VERLUST",
        erwartet="5f die Verlustfarbe kommt nicht an (Rot)",
    ),
    dict(
        kennung="G27",
        sagt="\"glanz\" aus dem Eintrag legt Linie und Schimmer an",
        datei="Module/Lebensbalken.lua",
        muster="    local an = e.glanz and true or false",
        ersatz="    local an = false",
        erwartet="5g die Glanzlinie entsteht nicht aus dem Eintrag",
    ),
    dict(
        kennung="G28",
        sagt="M.Textur nimmt die KENNUNG und nicht immer den ersten"
             " Eintrag -- sonst truege die Heilvorschau am zweiten"
             " Balken die Textur des ersten",
        datei="Module/Lebensbalken.lua",
        muster="    local e = Eintrag(rahmen, kennung)",
        ersatz="    local e = Eintrag(rahmen)",
        erwartet="6 M.Textur gibt fuer den zweiten den falschen Pfad",
    ),
    dict(
        kennung="G29",
        sagt="ein abgeschalteter Eintrag (an = false) zaehlt wie keiner",
        datei="Module/Lebensbalken.lua",
        muster='if type(e) == "table" and e.art == NAME'
               " and e.an ~= false then",
        ersatz='if type(e) == "table" and e.art == NAME then',
        erwartet="8 ein abgeschalteter Eintrag zaehlt noch",
    ),
    dict(
        kennung="G30",
        sagt="der Balken laeuft GLATT -- das zweite Argument von"
             " SetValue ist Enum.StatusBarInterpolation und keine Dauer",
        datei="Module/Lebensbalken.lua",
        muster="local GLATT = Enum and Enum.StatusBarInterpolation",
        ersatz="local GLATT = nil and Enum and Enum.StatusBarInterpolation",
        erwartet="9 GLATT ist nicht ExponentialEaseOut",
    ),
    # -------------------------------------------------
    # GRENZEN. Diese zwei MUESSEN GRUEN BLEIBEN -- sie behaupten, dass
    # lebensbalken_dry an dieser Stelle AUSDRUECKLICH nichts zusagt.
    # Wird eine davon rot, ist der Lauf zu streng geworden.
    # -------------------------------------------------
    dict(
        kennung="G31",
        gruen=True,
        sagt="GRENZE: die Reihenfolge von MaskeStellen und GlanzStellen"
             " ist Vorsorge, KEINE Abhaengigkeit -- beide holen A.Maske"
             " ohne Radius. Module/Lebensbalken.lua sagt das"
             " ausdruecklich (\"Wer die zwei Zeilen tauscht, bricht"
             " nichts\"), und genau das wird hier getan",
        datei="Module/Lebensbalken.lua",
        muster="                MaskeStellen(knopf, balken)\n"
               "                GlanzStellen(knopf, balken, e)",
        ersatz="                GlanzStellen(knopf, balken, e)\n"
               "                MaskeStellen(knopf, balken)",
    ),
    dict(
        kennung="G32",
        gruen=True,
        sagt="GRENZE: die FARBE DES ABBILDS im Designer ist"
             " absichtlich NICHT eintrag.farbe (die gilt im Spiel nur"
             " ohne Klassenfarbe und ohne Verlauf), und"
             " lebensbalken_dry sagt darueber nichts zu -- nur ueber"
             " seine MASSE",
        datei="Rahmen/Indikator.lua",
        muster="local LEBEN_GRUEN = {0.2, 0.7, 0.3, 1}",
        ersatz="local LEBEN_GRUEN = {1, 0, 1, 1}",
    ),
]


# -------------------------------------------------
# (c) Probefahrt auf dem UNBERUEHRTEN Baum
# -------------------------------------------------
def kopf(text):
    print("")
    print("=" * 70)
    print(text)
    print("=" * 70)


kopf("PROBEFAHRT auf dem unberuehrten Baum -- MUSS gruen sein")
for toc, schalter in WELTEN:
    code, aus = fahren(toc, schalter)
    name = toc + " " + (schalter or "voll")
    if code != 0:
        print("ROT: " + name)
        print(aus)
        sys.exit("die Probefahrt ist rot -- eine rote Gegenprobe sagt"
                 " dann nichts. Erst den Lauf gruen machen.")
    print("gruen: " + name + "  " + aus.strip().splitlines()[-1])

# Und die Muster sind alle da, EINMAL. Erst danach wird geschnitten:
# ein Muster, das zweimal vorkommt, traefe die falsche Stelle.
kopf("MUSTERPROBE: jedes Suchmuster genau einmal im Baum")
fehlende = []
for m in MUTATIONEN:
    n = zaehlen(m["datei"], m["muster"])
    print("%-5s %-26s %dx" % (m["kennung"], m["datei"], n))
    if n != 1:
        fehlende.append(m["kennung"] + " (" + str(n) + "x)")
if fehlende:
    sys.exit("Suchmuster nicht eindeutig: " + ", ".join(fehlende))


# -------------------------------------------------
# Die Gegenproben
# -------------------------------------------------
ergebnis = []

kopf("GEGENPROBEN")
for m in MUTATIONEN:
    kennung = m["kennung"]
    datei = m["datei"]
    muster = m["muster"]
    ersatz = m["ersatz"]
    will_gruen = m.get("gruen", False)

    print("")
    print("-- " + kennung + "  " + datei)
    print("   sagt: " + m["sagt"])

    # (d) VOR der Fahrt: Muster genau einmal da.
    if zaehlen(datei, muster) != 1:
        ergebnis.append((kennung, "FEHLER",
                         "Suchmuster vor dem Schnitt nicht genau einmal"
                         " da -- eine fruehere Mutation steht noch"))
        zuruecksetzen()
        continue

    # (b) Marke setzen, SOLANGE die Mutation steht.
    with open(MARKE, "w", encoding="utf-8") as fh:
        fh.write(kennung + "\n" + datei + "\n" + muster + "\n")

    vorher_text = lesen(datei)
    schneiden(datei, muster, ersatz)

    # (d) NACH dem Schnitt: der Baum MUSS sich geaendert haben, das
    # Ersatzmuster MUSS dastehen, und das Suchmuster darf nur noch so
    # oft vorkommen, wie der Ersatz es selbst mitbringt. Letzteres ist
    # kein Nachlass, sondern noetig: G04 setzt eine Zeile VOR das
    # Muster und traegt es darum selbst weiter. Eine Mutation, die
    # nicht gegriffen hat, darf nicht als Erfolg zaehlen.
    soll_nachher = ersatz.count(muster)
    nachher_muster = zaehlen(datei, muster)
    if lesen(datei) == vorher_text:
        ergebnis.append((kennung, "FEHLER",
                         "der Schnitt hat die Datei nicht geaendert"))
        zuruecksetzen()
        continue
    if nachher_muster != soll_nachher:
        ergebnis.append((kennung, "FEHLER",
                         "der Schnitt hat nicht gegriffen (Muster "
                         + str(nachher_muster) + "x, erwartet "
                         + str(soll_nachher) + "x)"))
        zuruecksetzen()
        continue
    if ersatz and zaehlen(datei, ersatz) < 1:
        ergebnis.append((kennung, "FEHLER",
                         "der Ersatz steht nicht in der Datei"))
        zuruecksetzen()
        continue

    code, aus = fahren()
    letzte = aus.strip().splitlines()[-1] if aus.strip() else "(stumm)"

    if will_gruen:
        if code == 0:
            ergebnis.append((kennung, "gruen (Grenze)", letzte))
        else:
            ergebnis.append((kennung, "BEFUND",
                             "die Grenze ist rot geworden -- der Lauf"
                             " sagt mehr zu, als er soll: " + letzte))
            print(aus)
    else:
        erwartet = m["erwartet"]
        if code == 0:
            ergebnis.append((kennung, "STUMM",
                             "gruen geblieben -- die Pruefzeile zu \""
                             + erwartet + "\" ist wertlos"))
        elif erwartet in aus:
            ergebnis.append((kennung, "rot, wie bestellt", erwartet))
        else:
            ergebnis.append((kennung, "BEFUND",
                             "rot, aber NICHT mit \"" + erwartet
                             + "\" -- getroffen hat: " + letzte))
            print(aus)

    print("   -> " + ergebnis[-1][1])

    # Zuruecksetzen und (d) nachsehen, dass der Baum wieder steht.
    zuruecksetzen()
    if zaehlen(datei, muster) != 1:
        ergebnis.append((kennung + "/zurueck", "FEHLER",
                         "der Baum steht nach dem Zuruecksetzen nicht"
                         " wieder -- HIER ABBRECHEN"))
        break


# -------------------------------------------------
# Der Bericht
# -------------------------------------------------
kopf("BERICHT")
schlecht = 0
for kennung, lage, text in ergebnis:
    print("%-12s %-20s %s" % (kennung, lage, text))
    if lage not in ("rot, wie bestellt", "gruen (Grenze)"):
        schlecht += 1

print("")
print("%d Gegenproben, %d nicht wie bestellt" % (len(ergebnis), schlecht))

# Zum Schluss noch einmal: der Baum steht wieder genau so da.
zuruecksetzen()
offen = [d for d, roh in abdruck.items()
         if open(d, "rb").read() != roh]
if offen:
    print("ACHTUNG: diese Dateien stehen nicht wieder auf dem Abdruck:")
    for d in offen:
        print("  " + d)
    schlecht += 1
else:
    print("der Baum steht wieder auf seinem Abdruck")

sys.exit(1 if schlecht else 0)
