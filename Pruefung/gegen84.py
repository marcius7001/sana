#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zum Fehler "Gruppenzuwachs toetet die Klickzauber" (0.70.1).

Die Mutationen stellen den Fehler WIEDER HER. Jede muss rot werden,
sonst bewacht die Korrektur nichts.

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["bindung_dry.lua", "rahmen_dry.lua", "voll_dry.lua"]

MUTATIONEN = [
    ("Nullmutation", None, None, None, []),

    # ---- DER FEHLER AUS 0.68.0 BIS 0.70.0, WIEDERHERGESTELLT ----
    ("Das _onhide kommt zurueck", "Klick/Klickzauber.lua",
     '    knopf:SetAttribute("_onleave", ONLEAVE)\nend',
     '    knopf:SetAttribute("_onleave", ONLEAVE)\n'
     '    knopf:SetAttribute("_onhide", ONLEAVE)\nend',
     ["bindung_dry.lua", "rahmen_dry.lua"]),
    ("Die ShowHide-Vorlage kommt zurueck", "Rahmen/Knopf.xml",
     'inherits="SecureUnitButtonTemplate, SecureHandlerEnterLeaveTemplate"',
     'inherits="SecureUnitButtonTemplate, SecureHandlerEnterLeaveTemplate,'
     ' SecureHandlerShowHideTemplate"',
     ["bindung_dry.lua"]),
    ("Ein _onshow schleicht sich ein", "Klick/Klickzauber.lua",
     '    knopf:SetAttribute("_onenter", ONENTER)',
     '    knopf:SetAttribute("_onenter", ONENTER)\n'
     '    knopf:SetAttribute("_onshow", ONENTER)',
     ["bindung_dry.lua", "rahmen_dry.lua"]),

    # ---- WAS BLEIBEN MUSS ----
    ("Der _onenter faellt weg", "Klick/Klickzauber.lua",
     '    knopf:SetAttribute("_onenter", ONENTER)',
     "    -- MUTATION",
     ["bindung_dry.lua", "rahmen_dry.lua"]),
    ("Der _onleave faellt weg", "Klick/Klickzauber.lua",
     '    knopf:SetAttribute("_onleave", ONLEAVE)',
     "    -- MUTATION",
     ["bindung_dry.lua"]),
    ("Die EnterLeave-Vorlage faellt weg", "Rahmen/Knopf.xml",
     'inherits="SecureUnitButtonTemplate, SecureHandlerEnterLeaveTemplate"',
     'inherits="SecureUnitButtonTemplate"',
     ["bindung_dry.lua"]),

    # ---- DER STRUKTURELLE RIEGEL SELBST ----
    # DIE NAMENSLISTE IST NUR MITTELBAR ZU PRUEFEN. Auf einem gesunden
    # Baum findet der Riegel nichts -- das ist sein Wesen. Er schlaegt
    # erst an, wenn jemand den Fehler einbaut, und GENAU DAS zeigt die
    # Mutation "Das _onhide kommt zurueck" weiter oben: mit falschen
    # Namen waere SIE still. Diese hier bleibt erwartungsgemaess stumm.
    ("Der Riegel sucht die falschen Namen", "Pruefung/rahmen_dry.lua",
     '    local verboten = {"_on" .. "show", "_on" .. "hide"}',
     '    local verboten = {"_on" .. "xxshow", "_on" .. "xxhide"}',
     []),
    ("Der Riegel sieht keine Datei an", "Pruefung/rahmen_dry.lua",
     '        .. \' -not -path "*/.git/*" -not -path "*/Pruefung/*"\')\n'
     "    local gefunden, dateien, belegTreffer = 0, 0, 0",
     '        .. \' -not -path "*/.git/*" -not -path "*/Pruefung/*"'
     ' -not -name "*.lua"\')\n'
     "    local gefunden, dateien, belegTreffer = 0, 0, 0",
     ["rahmen_dry.lua"]),
    ("Der Riegel meldet nicht mehr", "Pruefung/rahmen_dry.lua",
     "                        gefunden = gefunden + 1\n"
     '                        melde("6b " .. muster',
     "                        gefunden = gefunden + 1\n"
     '                        if false then melde("6b " .. muster',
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
