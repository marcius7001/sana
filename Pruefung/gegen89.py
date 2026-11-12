#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zu den Dispel-Texturen (0.72.1).

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["dispel_dry.lua", "dispelprobe_dry.lua", "voll_dry.lua"]

MUTATIONEN = [
    ("Nullmutation", None, None, None, []),

    # ---- DIE FORM DER BILDKARTE ----
    # Der gemeldete Fehler selbst: ein Feld zuviel, und die Karte wird
    # angenommen, zeichnet aber nichts.
    ("useAtlasSize steht wieder in der Karte",
     "Module/Dispelbilder.lua",
     "            karte[art] = {asset = pfad}",
     "            karte[art] = {asset = pfad, useAtlasSize = false}",
     ["dispel_dry.lua", "voll_dry.lua"]),
    ("texCoords stehen wieder in der Karte",
     "Module/Dispelbilder.lua",
     "            karte[art] = {asset = pfad}",
     "            karte[art] = {asset = pfad,\n"
     "                texCoords = {left = 0, right = 1, top = 0, bottom = 1}}",
     ["dispel_dry.lua", "voll_dry.lua"]),
    ("Die Flutkarte traegt immer texCoords",
     "Module/Dispelbilder.lua",
     "        if oben > OBEN then",
     "        if true then",
     ["dispel_dry.lua"]),
    ("Die Flutkarte traegt NIE texCoords",
     "Module/Dispelbilder.lua",
     "        if oben > OBEN then",
     "        if false then",
     # Dann wirkt der Hoehenregler nicht mehr -- gefangen von der
     # Kehrseite in Abschnitt 6e2 und von der Probe.
     ["dispel_dry.lua", "dispelprobe_dry.lua"]),

    # ---- DIE ABSICHERUNG ----
    ("Der Rand-Ruf ist wieder roh", "Module/Auren.lua",
     "    local randOk = W.Gelingt(ak.AddDispelTypeTexture, ak, rand, optionen)",
     "    local randOk = ak:AddDispelTypeTexture(rand, optionen)",
     ["dispel_dry.lua"]),
    ("Es wird nicht mehr geraeumt", "Module/Auren.lua",
     "    W.Gelingt(ak.ClearDispelTypeTextures, ak)",
     "    -- MUTATION",
     ["dispel_dry.lua"]),
    ("Geraeumt wird NACH dem Hinzufuegen", "Module/Auren.lua",
     "    W.Gelingt(ak.ClearDispelTypeTextures, ak)\n"
     "    local randOk = W.Gelingt(ak.AddDispelTypeTexture, ak, rand, optionen)",
     "    local randOk = W.Gelingt(ak.AddDispelTypeTexture, ak, rand, optionen)\n"
     "    W.Gelingt(ak.ClearDispelTypeTextures, ak)",
     ["dispel_dry.lua"]),

    # ---- DER STIL ----
    ("CustomAsset ohne Frage genommen", "Module/Auren.lua",
     "    local bilder = (E.CustomAsset ~= nil) and Dispelkarte(groesse) or nil",
     "    local bilder = Dispelkarte(groesse)",
     # BEWUSST STUMM: zu messen waere das nur an einem Client OHNE
     # E.CustomAsset, und die Stube bringt die Aufzaehlung immer mit.
     # Die Zeile bleibt mit diesem Satz statt mit einem Riegel, den es
     # nicht gibt -- im Spiel ist sie der Unterschied zwischen einem
     # Rueckfall und einem style = nil.
     []),

    # ---- DIE ARTNAMEN ----
    # Der Vorgänger hat sie belegt: "Magic" "Curse" "Disease" "Poison"
    # "Bleed" "Enrage" -- nach Zahlen geschluesselt zeichnet nichts.
    ("Eine Art heisst anders", "Module/Dispelbilder.lua",
     'local ARTEN = {"Magic", "Curse", "Disease", "Poison", "Bleed", "Enrage"}',
     'local ARTEN = {"magic", "Curse", "Disease", "Poison", "Bleed", "Enrage"}',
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
