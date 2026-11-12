#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zur Bedrohungsstufe am Eintrag (0.67.0).

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["aggro_dry.lua", "designer_dry.lua", "modulseiten_dry.lua",
          "voll_dry.lua"]

MUTATIONEN = [
    ("Nullmutation", None, None, None, []),

    # ---- DIE SCHWELLE KOMMT AUS DEM EINTRAG ----
    ("AbStufe liest wieder den Rahmenabschnitt", "Module/Aggro.lua",
     "    local n = W.Zahl(type(eintrag) == \"table\" and eintrag.aggroAbStufe or nil)",
     "    local n = W.Zahl(VORGABE.abStufe)",
     ["aggro_dry.lua"]),
    ("AbStufe wird gar nicht gefragt", "Module/Aggro.lua",
     "    if stufe == nil or stufe < AbStufe(eintrag) then",
     "    if stufe == nil then",
     ["aggro_dry.lua"]),
    ("AbStufe wird nicht nach unten geklemmt", "Module/Aggro.lua",
     "    if n < 1 then return 1 end\n    if n > 3 then return 3 end",
     "    -- MUTATION",
     ["aggro_dry.lua"]),

    # ---- DIE STATUSFARBE ----
    ("Die Statusfarbe wird nie gefragt", "Module/Aggro.lua",
     "    if type(eintrag) == \"table\" and eintrag.aggroStatusFarbe == true then",
     "    if false then",
     ["aggro_dry.lua"]),
    ("Die Statusfarbe gilt immer", "Module/Aggro.lua",
     "    if type(eintrag) == \"table\" and eintrag.aggroStatusFarbe == true then",
     "    if true then",
     ["aggro_dry.lua"]),

    # ---- DIE FELDER ----
    ("Vorlage: aggroAbStufe faellt weg", "Kern/Vorlage.lua",
     '    {name = "aggroAbStufe", art = "zahl", min = 1, max = 3},',
     "    -- MUTATION",
     ["designer_dry.lua"]),
    ("Vorlage: aggroStatusFarbe faellt weg", "Kern/Vorlage.lua",
     '    {name = "aggroStatusFarbe", art = "auswahl", werte = {true, false}},',
     "    -- MUTATION",
     ["designer_dry.lua"]),
    ("Vorlage: die Vorgabe der Stufe aendert sich", "Kern/Vorlage.lua",
     "        aggroAbStufe = 2, aggroStatusFarbe = false,",
     "        aggroAbStufe = 1, aggroStatusFarbe = false,",
     ["aggro_dry.lua"]),

    # ---- DER DESIGNER ----
    ("Die Stufenreihe faellt weg", "Oberflaeche/Designer.lua",
     '    Reihe("aggroStufe", {hoehe = 46,',
     '    if false then Reihe("aggroStufe", {hoehe = 46,',
     ["designer_dry.lua"]),
    ("Die Stufenreihe gilt fuer jede Quelle", "Oberflaeche/Designer.lua",
     "        rechts = HakenFeld(rechtsFach, \"Statusfarbe\",\n"
     "            \"aggroStatusFarbe\", Halb),\n"
     "        rechtsGilt = IstAggro})",
     "        rechts = HakenFeld(rechtsFach, \"Statusfarbe\",\n"
     "            \"aggroStatusFarbe\", Halb)})",
     ["designer_dry.lua"]),

    # ---- DIE AGGROSEITE HAT SIE NICHT MEHR ----
    ("Auf der Aggroseite steht wieder ein Regler",
     "Oberflaeche/Modulseiten.lua",
     "    -- DER REGLER \"Färbt ab Stufe\" IST SEIT 0.67.0 IM DESIGNER,",
     "    F.Regler(inhalt, \"Probe\", 1, 3, 1, function() return 2 end,\n"
     "        function() end)\n"
     "    -- DER REGLER \"Färbt ab Stufe\" IST SEIT 0.67.0 IM DESIGNER,",
     ["modulseiten_dry.lua"]),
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
