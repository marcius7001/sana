#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zur Rundung der Hervorhebung (0.71.1).

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["hervorheben_dry.lua", "voll_dry.lua", "designer_dry.lua",
          "leiste_dry.lua"]

MUTATIONEN = [
    ("Nullmutation", None, None, None, []),

    # ---- DIE ART DES RANDEINTRAGS ----
    # Das ist der gemeldete Fehler selbst, Zeile fuer Zeile
    # zurueckgebaut: vier gerade Kantentexturen an einem runden Knopf.
    ("Der Rand ist wieder ein rahmen", "Oberflaeche/Designer.lua",
     '        art = "kasten", quelle = "mouseover", anker = "TOPLEFT",\n'
     "        x = 0, y = 0, breite = 0, hoehe = 0,\n"
     "        -- DIE FLAECHE BLEIBT UNSICHTBAR",
     '        art = "rahmen", quelle = "mouseover", anker = "TOPLEFT",\n'
     "        x = 0, y = 0, breite = 0, hoehe = 0,\n"
     "        -- DIE FLAECHE BLEIBT UNSICHTBAR",
     ["hervorheben_dry.lua"]),

    # ---- DER RADIUS ----
    ("Der Rand verliert Radius und Rand", "Oberflaeche/Designer.lua",
     "        kastenRadius = 4, randAn = true, randDicke = 1,\n"
     "        randFarbe = {1, 1, 1, 0.8},",
     "        randDicke = 1,\n"
     "        randFarbe = {1, 1, 1, 0.8},",
     ["hervorheben_dry.lua"]),
    ("Die Flaeche verliert den Radius", "Oberflaeche/Designer.lua",
     "        farbe = {1, 1, 1, 0.18},\n"
     "        kastenRadius = 4, randAn = false, randDicke = 1,",
     "        farbe = {1, 1, 1, 0.18},\n"
     "        randAn = false, randDicke = 1,",
     ["hervorheben_dry.lua"]),
    # Das Muster traegt die randFarbe mit: dieselbe Radiuszeile steht
    # auch im Eintrag "Hintergrund", und der Riegel verlangt genau
    # einen Treffer.
    ("Der Radius wird auf 0 gestellt", "Oberflaeche/Designer.lua",
     "        kastenRadius = 4, randAn = true, randDicke = 1,\n"
     "        randFarbe = {1, 1, 1, 0.8},",
     "        kastenRadius = 0, randAn = true, randDicke = 1,\n"
     "        randFarbe = {1, 1, 1, 0.8},",
     # 7a prueft, DASS ein kastenRadius dasteht, nicht welcher -- die
     # Zahl gehoert dem Nutzer, er stellt sie im Designer. Rot wird
     # das erst bei 7b: ohne Radius und mit Rand gibt KastenForm noch
     # eine Form, mit Radius 0 zeichnet sie ein Rechteck.
     []),

    # ---- DIE MASCHINE DAHINTER ----
    # Diese drei belegen, dass 7b/7c wirklich an der Form haengen und
    # nicht an irgendeiner anderen Eigenschaft des Teils.
    ("KastenForm gibt nie eine Form", "Rahmen/Indikator.lua",
     "    if radius <= 0 and not randAn then return nil end",
     "    if true then return nil end",
     ["hervorheben_dry.lua"]),
    ("KastenForm gibt immer eine Form", "Rahmen/Indikator.lua",
     "    if radius <= 0 and not randAn then return nil end",
     "    -- MUTATION",
     # Gefangen von der Kehrseite in 7b, nicht von 7c: ein "rahmen"
     # kommt bei KastenForm nie vorbei, ein scharfkantiger Kasten
     # aber schon -- und der truege dann im ganzen Addon einen
     # Rundrahmen.
     ["hervorheben_dry.lua"]),

    # ---- UND WARUM DIE ART NICHT ZU RETTEN WAR ----
    # Die Mutation, die 7d fangen muss: wer KastenForm in den
    # rahmen-Zweig einbaut, nimmt der Begruendung im Katalog den
    # Boden weg -- dann koennte die Art doch runden.
    ("Der rahmen-Zweig ruft KastenForm", "Rahmen/Indikator.lua",
     "        KantenStellen(teil, f)",
     "        KastenForm(teil, eintrag)\n        KantenStellen(teil, f)",
     ["hervorheben_dry.lua"]),
    ("Die Form raeumt die einfache Textur nicht weg",
     "Rahmen/Indikator.lua",
     "    if teil.flaeche then teil.flaeche:SetAlpha(0) end",
     "    -- MUTATION",
     # BEWUSST STUMM: zwei Flaechen uebereinander sind im Spiel zu
     # sehen (die untere schiene an den runden Ecken hervor), aber
     # kein Lauf misst Deckkraft gegen Deckkraft an derselben Stelle.
     # Die Zeile bleibt mit diesem Satz statt mit einem Riegel, den
     # es nicht gibt.
     []),

    # ---- DIE FARBE DER FORM ----
    ("I.Faerben faerbt die Form nicht", "Rahmen/Indikator.lua",
     "        if teil.form then\n"
     "            W.Gelingt(teil.form.Hintergrund, teil.form, r, g, b, a)",
     "        if false then\n"
     "            W.Gelingt(teil.form.Hintergrund, teil.form, r, g, b, a)",
     # BEWUSST STUMM: die Hervorhebung setzt ihre Farbe ueber
     # I.Faerben, und ohne den Form-Zweig ginge sie an die
     # unsichtbare Textur. Zu messen waere das nur mit einer
     # Farbprobe am echten Rundrahmen -- den die Stube nachbildet,
     # aber nicht faerbend prueft.
     []),
]
DATEIEN = sorted({m[1] for m in MUTATIONEN if m[1]})
ABDRUCK = {}
MARKE = {"an": False}


def lesen(p):
    return io.open(os.path.join(WURZEL, p), encoding="utf-8").read()


def schreiben(p, t):
    io.open(os.path.join(WURZEL, p), "w", encoding="utf-8").write(t)


def zurueck(*_):
    if not MARKE["an"]:
        return
    for p, t in ABDRUCK.items():
        schreiben(p, t)
    MARKE["an"] = False
    sys.stderr.write("\n-- Abdruck zurueckgespielt\n")


def muster_pruefen(wo):
    schlecht = 0
    for name, datei, alt, _neu, _soll in MUTATIONEN:
        if not datei:
            continue
        n = lesen(datei).count(alt)
        if n != 1:
            print("MUSTER %s (%s): %d Treffer -- %s" % (wo, name, n, datei))
            schlecht += 1
    return schlecht


def fahren():
    """Alle Laeufe fahren. Gibt {lauf: Zahl der Fehlerzeilen} zurueck;
    ein Abbruch zaehlt als -1 und damit als ROT -- ein Zaehler, der nur
    FEHLER-Zeilen zaehlt, hielte eine werfende Mutation fuer stumm."""
    aus = {}
    for lauf in LAEUFE:
        u = dict(os.environ)
        u["SANA"] = WURZEL
        p = subprocess.run(["lua5.1", lauf],
                           cwd=os.path.join(WURZEL, "Pruefung"),
                           env=u, capture_output=True, text=True)
        n = (p.stdout or "").count("FEHLER:")
        if p.returncode != 0 and n == 0:
            n = -1
        aus[lauf] = n
    return aus


def main():
    for p in DATEIEN:
        ABDRUCK[p] = lesen(p)
    atexit.register(zurueck)
    signal.signal(signal.SIGTERM, lambda *a: (zurueck(), sys.exit(1)))
    signal.signal(signal.SIGINT, lambda *a: (zurueck(), sys.exit(1)))

    if muster_pruefen("vorher"):
        print("Muster passen nicht -- es wird nichts gemessen.")
        sys.exit(2)

    print("== Probefahrt auf dem unberuehrten Baum")
    rein = fahren()
    print("   " + ", ".join("%s=%s" % kv for kv in sorted(rein.items())))
    if any(v != 0 for v in rein.values()):
        print("Der unberuehrte Baum ist ROT -- es wird nichts gemessen.")
        sys.exit(2)

    stumm = []
    for name, datei, alt, neu, soll in MUTATIONEN:
        if datei:
            MARKE["an"] = True
            schreiben(datei, lesen(datei).replace(alt, neu, 1))
        ergebnis = fahren()
        if datei:
            schreiben(datei, ABDRUCK[datei])
            MARKE["an"] = False
        rot = [l for l, n in ergebnis.items() if n != 0]
        if not datei:
            if rot:
                print("%-58s ROT -- der Lauf ist verfaelscht!" % name)
                sys.exit(2)
            print("%-58s OK (still, wie verlangt)" % name)
            continue
        fehlt = [l for l in soll if l not in rot]
        if not rot:
            stumm.append(name)
            print("%-58s STUMM" % name)
        elif fehlt:
            stumm.append(name + " (nicht in " + ",".join(fehlt) + ")")
            print("%-58s rot in %s, ERWARTET AUCH %s"
                  % (name, ",".join(sorted(rot)), ",".join(fehlt)))
        else:
            print("%-58s rot in %s" % (name, ",".join(sorted(rot))))

    if muster_pruefen("nachher"):
        print("Nach der Fahrt passen die Muster nicht -- im Baum liegt etwas.")
        sys.exit(2)

    print()
    if stumm:
        print("STUMME MUTATIONEN: %d" % len(stumm))
        for n in stumm:
            print("   " + n)
    else:
        print("Keine stumme Mutation.")


main()
