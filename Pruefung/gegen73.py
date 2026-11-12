#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zur Einfaerbung auf dem Template (0.65.2).

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["designer_dry.lua", "dispel_dry.lua", "dispelprobe_dry.lua"]

MUTATIONEN = [
    ("Nullmutation", None, None, None, []),

    # ---- DIE EBENE: DER GEMELDETE FEHLER ----
    #
    # "wenn ich Flaeche auswaehle passiert auch nichts". Die
    # Einfaerbung war da und war sichtbar -- sie lag nur unter dem
    # Hintergrund. 4e war gruen und hat es durchgelassen; 4e2 faengt
    # es. Diese Mutation legt den Fehler wieder hin.
    ("Designer: die Einfaerbung bleibt auf der untersten Ebene",
     "Oberflaeche/Designer.lua",
     "    W.Gelingt(flutFlaeche.SetParent, flutFlaeche, eltern)",
     "    -- MUTATION",
     ["designer_dry.lua"]),
    ("Designer: die Ebene wird nicht aus dem Eintrag gerechnet",
     "Oberflaeche/Designer.lua",
     "    local eltern = I.Schicht(band, vorschau,\n"
     "        I.EbeneFuer(eintrag.ebene, platz, anzahl))",
     "    local eltern = flaeche",
     ["designer_dry.lua"]),

    # ---- DIE REICHWEITE ----
    ("Dispelbilder: die Reichweite wird nicht gelesen",
     "Module/Dispelbilder.lua",
     "    return OBEN + (h / 100) * 0.9",
     "    return OBEN",
     ["designer_dry.lua", "dispel_dry.lua"]),
    ("Dispelbilder: die Reichweite laeuft bis an die Oberkante",
     "Module/Dispelbilder.lua",
     "    return OBEN + (h / 100) * 0.9",
     "    return OBEN + (h / 100) * 1.0",
     ["dispel_dry.lua"]),
    ("Dispelbilder: die Reichweite wird nicht geklemmt",
     "Module/Dispelbilder.lua",
     "    if h < 0 then h = 0 elseif h > 100 then h = 100 end\n"
     "    -- Nicht bis 1 hinauf",
     "    -- Nicht bis 1 hinauf",
     ["dispel_dry.lua"]),
    ("Dispelbilder: die Karte nimmt die Reichweite nicht auf",
     "Module/Dispelbilder.lua",
     "    local oben = OberkanteFuer(hoehe)",
     "    local oben = OBEN",
     ["dispel_dry.lua"]),
    ("Auren: die Reichweite wird nicht weitergereicht",
     "Module/Auren.lua",
     "    local flutKarte = D.FlutKarte(spielart, eintrag.flutHoehe)",
     "    local flutKarte = D.FlutKarte(spielart)",
     []),
    ("Designer: die Vorschau setzt die Reichweite nicht",
     "Oberflaeche/Designer.lua",
     "        local oben = D.OberkanteFuer(eintrag.flutHoehe)\n"
     "        W.Gelingt(flutFlaeche.SetTexCoord, flutFlaeche, 0, 1, oben, 1)",
     "    -- MUTATION",
     ["designer_dry.lua"]),
    ("Designer: die flache Spielart setzt den Ausschnitt nicht zurueck",
     "Oberflaeche/Designer.lua",
     "    else\n"
     "        W.Gelingt(flutFlaeche.SetTexCoord, flutFlaeche, 0, 1, 0, 1)\n"
     "    end",
     "    end",
     ["designer_dry.lua"]),
    ("Vorlage: flutHoehe faellt weg", "Kern/Vorlage.lua",
     "    {name = \"flutHoehe\", art = \"zahl\", min = 0, max = 100},",
     "    -- MUTATION",
     ["designer_dry.lua"]),

    # ---- DIE ATTRAPPE: EINE REGION HAENGT AN EINEM RAHMEN ----
    ("Stube: SetParent laesst die Region beim alten Elternteil",
     "Pruefung/stube.lua",
     "            if type(alt) == \"table\" and type(alt._regionen) == \"table\" then\n"
     "                for i, r in ipairs(alt._regionen) do\n"
     "                    if r == self then table.remove(alt._regionen, i) break end\n"
     "                end\n"
     "            end",
     "            -- MUTATION",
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
