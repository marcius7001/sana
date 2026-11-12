#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zur Verlegung des Knopfgrundes (0.63.0).

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["voll_dry.lua", "modulseiten_dry.lua", "vererbung_dry.lua",
          "kern_dry.lua"]

MUTATIONEN = [
    # (Name, Datei, alt, neu, Laeufe die rot werden muessen)
    ("Nullmutation", None, None, None, []),
    ("Schatten: An-Schalter faellt weg", "Rahmen/Indikator.lua",
     "    W.Gelingt(teil.schatten.An, teil.schatten, an)",
     "    -- MUTATION",
     ["voll_dry.lua"]),
    ("Schatten: Staerke wird nicht nachgestellt", "Rahmen/Indikator.lua",
     "    W.Gelingt(teil.schatten.Staerke, teil.schatten,\n"
     "        W.Zahl(eintrag.schattenStaerke) or 100)",
     "    -- MUTATION",
     ["voll_dry.lua"]),
    ("Schatten: Radius immer 0", "Rahmen/Indikator.lua",
     "    W.Gelingt(teil.schatten.Radius, teil.schatten,\n"
     "        W.Zahl(eintrag.kastenRadius) or 0)",
     "    W.Gelingt(teil.schatten.Radius, teil.schatten, 0)",
     ["voll_dry.lua"]),
    ("Schatten: kein KastenSchatten mehr", "Rahmen/Indikator.lua",
     "        KastenSchatten(teil, eintrag)",
     "        -- MUTATION",
     ["voll_dry.lua"]),
    ("A.Schatten: keine eigene Ebene", "Kern/Aussehen.lua",
     "    rahmen:SetFrameLevel(math.max(0, ebene - 1))\n"
     "    -- KEINE MAUS. Der Schatten ragt über den Knopf hinaus",
     "    rahmen:SetFrameLevel(ebene + 1)\n"
     "    -- KEINE MAUS. Der Schatten ragt über den Knopf hinaus",
     ["voll_dry.lua"]),
    ("A.Schatten: nimmt Maus an", "Kern/Aussehen.lua",
     "    rahmen:EnableMouse(false)",
     "    rahmen:EnableMouse(true)",
     ["voll_dry.lua"]),
    ("V.NeuerEintrag: schatten fehlt", "Kern/Vorlage.lua",
     "        schatten = false, schattenStaerke = 100,",
     "        schattenStaerke = 100,",
     ["voll_dry.lua"]),
    ("Kern/Speicher: schatten steht wieder in den Vorgaben",
     "Kern/Speicher.lua",
     '        ["radius"] = 4,',
     '        ["radius"] = 4, ["schatten"] = false,',
     ["voll_dry.lua"]),
    ("Kern/Speicher: hintergrund wird nicht geraeumt", "Kern/Speicher.lua",
     '    {"aussehen", "hintergrund"},',
     "    -- MUTATION",
     ["kern_dry.lua"]),
    ("Module/Grund: legt wieder etwas unter teile.schatten",
     "Module/Grund.lua",
     "    if maske then knopf.teile.grundMaske = maske end",
     "    if maske then knopf.teile.schatten = maske end",
     ["voll_dry.lua"]),
    ("Laschen: alle Faecher bleiben sichtbar", "Oberflaeche/Fenster.lua",
     "            W.Gelingt(halter.SetShown, halter, schluessel == jetzt)",
     "            W.Gelingt(halter.SetShown, halter, true)",
     ["voll_dry.lua"]),
    ("Laschen: LascheWaehlen stellt nicht um", "Oberflaeche/Fenster.lua",
     "            lascheJetzt[seite] = schluessel\n            Zeigen(seite)",
     "            Zeigen(seite)",
     ["voll_dry.lua"]),
    ("Eckradius schreibt immer in den Gruppenrahmen",
     "Oberflaeche/Fenster.lua",
     '        if Sp.Setzen(F.Rahmen(), "aussehen", schluessel, wert) then',
     '        if Sp.Setzen("gruppe", "aussehen", schluessel, wert) then',
     ["voll_dry.lua", "modulseiten_dry.lua"]),
    # DIE MUTATION AN F.SperrenAlle WAR UNTAUGLICH: die Klickseite
    # ruft es an ZWEI Stellen (PlaetzeFuer und am Ende des Aufbaus),
    # eine davon wegzunehmen deckt die andere zu. Gemessen wird darum
    # an der Stelle, die den Merker in eine WIRKUNG uebersetzt -- und
    # genau darum geht die verlegte Behauptung: _gesperrt ist ein
    # Merker, IsMouseEnabled ist das, was im Spiel zaehlt.
    ("F.Sperren: der Merker wird nicht zur Maussperre",
     "Oberflaeche/Fenster.lua",
     "        W.Gelingt(teil.EnableMouse, teil, not aus)",
     "        W.Gelingt(teil.EnableMouse, teil, true)",
     ["vererbung_dry.lua"]),
    ("Klickseite: F.Erbgesperrt wird nicht gefragt",
     "Oberflaeche/Fenster.lua",
     '    F.SperrenAlle(inhalt, F.Erbgesperrt("klick"))',
     "    -- MUTATION",
     ["vererbung_dry.lua"]),
    ("Module/Indikatoren: kein Aufschieben im Kampf",
     "Module/Indikatoren.lua",
     "    return Kampf.Aufschieben(Schluessel(knopf), function()\n"
     "        Aufbauen(knopf)\n    end)",
     "    Aufbauen(knopf)\n    return true",
     ["voll_dry.lua"]),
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
