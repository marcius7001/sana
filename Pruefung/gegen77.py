#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zum Lauflicht nach Vorbild (0.66.2).

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["aggro_dry.lua", "voll_dry.lua"]

MUTATIONEN = [
    ("Nullmutation", None, None, None, []),

    # ---- ES BEWEGTE SICH NICHT ----
    #
    # Die Gruppe hing an der REGION und zielte ueber SetTarget auf
    # eine Textur. Der Vorgänger haengt sie an das AUGE und setzt kein
    # Ziel -- eine Translation ohne Target bewegt ihren Besitzer.
    ("Die Gruppe haengt wieder an der Region", "Module/Aggro.lua",
     "        g = W.Ruf(auge.CreateAnimationGroup, auge)",
     "        g = W.Ruf(region.CreateAnimationGroup, region)",
     ["aggro_dry.lua"]),

    # ---- ES WAR NUR EIN BALKEN ----
    #
    # Zwei gegenlaeufige Verlaufshaelften machen das Auge. Eine
    # einfarbige Flaeche ist ein Balken.
    ("Beide Haelften laufen gleich", "Module/Aggro.lua",
     "        W.Gelingt(links.SetGradient, links, achse, leer, voll)\n"
     "        W.Gelingt(rechts.SetGradient, rechts, achse, voll, leer)",
     "        W.Gelingt(links.SetGradient, links, achse, leer, voll)\n"
     "        W.Gelingt(rechts.SetGradient, rechts, achse, leer, voll)",
     ["aggro_dry.lua"]),
    ("Der Verlauf laeuft immer waagerecht", "Module/Aggro.lua",
     '    local achse = (richtung == "senkrecht") and "VERTICAL" or "HORIZONTAL"',
     '    local achse = "HORIZONTAL"',
     ["aggro_dry.lua"]),
    ("Die Haelften werden nie gefaerbt", "Module/Aggro.lua",
     "        AugeFaerben(teil, r, g, b, a, teil.sanaAggroRichtung)",
     "        -- MUTATION",
     ["aggro_dry.lua"]),

    # ---- DIE SICHTBARKEIT ----
    ("Das Alpha kommt nicht in den Verlauf", "Module/Aggro.lua",
     "    local voll = W.Ruf(CreateColor, r, g, b, a or 1)",
     "    local voll = W.Ruf(CreateColor, r, g, b, 1)",
     ["aggro_dry.lua"]),
    ("Region kennt die Haelften nicht", "Module/Aggro.lua",
     "    if i == 5 then return teil.sanaAggroLinks end\n"
     "    if i == 6 then return teil.sanaAggroRechts end",
     "    -- MUTATION",
     ["aggro_dry.lua"]),
    ("JedeRegion laeuft nur bis 4", "Module/Aggro.lua",
     "    for i = 1, 6 do",
     "    for i = 1, 4 do",
     ["aggro_dry.lua"]),

    # ---- DER ABGEDUNKELTE GRUND ----
    ("Der Grund wird nicht abgedunkelt", "Module/Aggro.lua",
     "            W.Gelingt(I2.Faerben, teil, r * AUGE_GRUND, g * AUGE_GRUND,\n"
     "                b * AUGE_GRUND, a)",
     "    -- MUTATION",
     []),

    # ---- DER MERKER (aus 0.66.1, muss weiter halten) ----
    ("Der Merker fragt die falsche Gruppe", "Module/Aggro.lua",
     "    local g = satz[5] and teil.sanaAggroLauf or teil.sanaAggroAnim",
     "    local g = teil.sanaAggroAnim or teil.sanaAggroLauf",
     ["aggro_dry.lua"]),
    ("Der Merker wird nie gelesen", "Module/Aggro.lua",
     "    if teil.sanaAggroStand == stand and g and W.Ruf(g.IsPlaying, g) then",
     "    if false then",
     ["aggro_dry.lua"]),
    ("Die Masse werden ohne Neustart nicht nachgemessen",
     "Module/Aggro.lua",
     "        if satz[5] then LaufMasse(teil, satz[5]) end",
     "        -- MUTATION",
     ["aggro_dry.lua"]),
    ("Die Dicke ist wieder ungeklemmt (senkrecht)", "Module/Aggro.lua",
     "        local hoehe = math.min(h * 0.5, math.max(b, h * 0.25))",
     "        local hoehe = math.max(math.min(h, b), h * 0.25)",
     ["aggro_dry.lua"]),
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
