#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zu den Dispelfarben (0.65.3).

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["dispel_dry.lua", "voll_dry.lua"]

MUTATIONEN = [
    ("Nullmutation", None, None, None, []),

    # ---- DIE SECHS FARBEN ----
    #
    # Der Nutzer hat sie vorgegeben; bis 0.65.2 war keine einzige von
    # einer Behauptung gedeckt. Je eine Mutation auf jede Zahl waere
    # achtzehn Stueck -- drei genuegen, um zu zeigen, dass 20 jede
    # Komponente jeder Art wirklich liest.
    ("Magic bekommt eine andere Farbe", "Module/Dispelbilder.lua",
     '["Magic"]   = {0.20, 0.60, 1.00},',
     '["Magic"]   = {0.20, 0.60, 0.90},',
     ["dispel_dry.lua"]),
    ("Curse bekommt eine andere Farbe", "Module/Dispelbilder.lua",
     '["Curse"]   = {0.60, 0.00, 1.00},',
     '["Curse"]   = {0.50, 0.00, 1.00},',
     ["dispel_dry.lua"]),
    ("Bleed ist wieder nicht ganz rot", "Module/Dispelbilder.lua",
     '["Bleed"]   = {0.80, 0.00, 0.00},',
     '["Bleed"]   = {0.80, 0.10, 0.10},',
     ["dispel_dry.lua"]),
    ("Disease ist wieder Blizzards Braun", "Module/Dispelbilder.lua",
     '["Disease"] = {0.85, 0.65, 0.10},',
     '["Disease"] = {0.60, 0.40, 0.00},',
     ["dispel_dry.lua"]),
    # Zwei Arten mit derselben Farbe: das faengt der Instrumentbeleg
    # am Ende von 20, nicht die Schleife darueber.
    ("Zwei Arten teilen sich eine Farbe", "Module/Dispelbilder.lua",
     '["Enrage"]  = {1.00, 0.50, 0.10},',
     '["Enrage"]  = {0.80, 0.00, 0.00},',
     ["dispel_dry.lua"]),

    # ---- DISEASE NIMMT SANAS EIGENE FARBE ----
    #
    # Ohne den Eintrag in OHNE_BLIZZARD waere die hellere Farbe im
    # Spiel wirkungslos: D.Farben fragt erst Blizzard. Das faengt 10b.
    ("Disease steht nicht mehr in OHNE_BLIZZARD",
     "Module/Dispelbilder.lua",
     'local OHNE_BLIZZARD = {["Enrage"] = true, ["Disease"] = true}',
     'local OHNE_BLIZZARD = {["Enrage"] = true}',
     ["dispel_dry.lua"]),
    ("OHNE_BLIZZARD wird gar nicht gefragt", "Module/Dispelbilder.lua",
     "        if vonBlizzard and not OHNE_BLIZZARD[art] then",
     "        if vonBlizzard then",
     ["dispel_dry.lua"]),

    # ---- UND DIE PRUEFUNG MISST WIRKLICH SANA ----
    #
    # Beim ersten Versuch mass 20 die ATTRAPPE (0.11/0.21/0.31 fuer
    # Magic), weil D.FarbeVon erst Blizzard fragt. Diese Mutation
    # dreht die Welt zurueck, in der das passiert.
    ("Die Farbpruefung laeuft wieder mit Blizzards Quelle",
     "Pruefung/dispel_dry.lua",
     "    local S20, u20 = Laden({ohneAuraFarbe = true})",
     "    local S20, u20 = Laden({})",
     ["dispel_dry.lua"]),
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
