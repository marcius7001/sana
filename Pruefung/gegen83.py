#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zum Ausblenden im Designer (0.70.0).

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["designer_dry.lua", "voll_dry.lua", "lupe_dry.lua"]

MUTATIONEN = [
    ("Nullmutation", None, None, None, []),

    # ---- DAS AUSBLENDEN WIRKT ----
    ("Die Vorschau achtet nicht auf verborgen",
     "Oberflaeche/Designer.lua",
     "        local teil = (not IstVerborgen(eintrag.kennung))\n"
     "            and I.Vorschau(eltern, eintrag, vorschau, VorschauRahmen())\n"
     "            or nil",
     "        local teil = I.Vorschau(eltern, eintrag, vorschau, VorschauRahmen())",
     ["designer_dry.lua"]),
    ("IstVerborgen sagt immer nein", "Oberflaeche/Designer.lua",
     "    return VerborgenSatz()[kennung] == true",
     "    return false",
     ["designer_dry.lua"]),
    ("IstVerborgen sagt immer ja", "Oberflaeche/Designer.lua",
     "    return VerborgenSatz()[kennung] == true",
     "    return true",
     ["designer_dry.lua"]),

    # ---- DER SCHALTER ----
    ("Der Schalter legt nicht um", "Oberflaeche/Designer.lua",
     "        satz[k] = (satz[k] ~= true) and true or nil",
     "        satz[k] = nil",
     ["designer_dry.lua"]),
    ("Der Schalter legt nur hin, nicht zurueck",
     "Oberflaeche/Designer.lua",
     "        satz[k] = (satz[k] ~= true) and true or nil",
     "        satz[k] = true",
     ["designer_dry.lua"]),
    ("Der Schalter frischt die Vorschau nicht auf",
     "Oberflaeche/Designer.lua",
     "        if VorschauBauen then VorschauBauen() end",
     "        -- MUTATION",
     ["designer_dry.lua"]),
    ("Der Schalter frischt die Liste nicht auf",
     "Oberflaeche/Designer.lua",
     "        if ListeFuellen then ListeFuellen() end",
     "        -- MUTATION",
     ["designer_dry.lua"]),

    ("Es gibt gar keinen Schalter", "Oberflaeche/Designer.lua",
     "    z.auge = F.roh.Ohne(\"Button\", z)",
     "    z.auge = nil\n    if false then z.auge = F.roh.Ohne(\"Button\", z) end",
     ["designer_dry.lua"]),

    # ---- ES BLEIBT EINE ANSICHTSHILFE ----
    ("Das Ausblenden schreibt \"an\" in die Vorlage",
     "Oberflaeche/Designer.lua",
     "        satz[k] = (satz[k] ~= true) and true or nil\n",
     "        satz[k] = (satz[k] ~= true) and true or nil\n"
     "        V.Setzen(vorlagenart, k, \"an\", satz[k] ~= true)\n",
     ["designer_dry.lua"]),

    # ---- JE VORLAGENART GETRENNT ----
    ("Der Satz gilt fuer alle Vorlagen zugleich",
     "Oberflaeche/Designer.lua",
     "    local satz = verborgen[art]\n"
     "    if not satz then satz = {} verborgen[art] = satz end\n"
     "    return satz",
     "    local satz = verborgen.alle\n"
     "    if not satz then satz = {} verborgen.alle = satz end\n"
     "    return satz",
     ["designer_dry.lua"]),
    ("Der Satz wird beim Vorlagenwechsel vergessen",
     "Oberflaeche/Designer.lua",
     "    local satz = verborgen[art]\n"
     "    if not satz then satz = {} verborgen[art] = satz end\n"
     "    return satz",
     "    local satz = {}\n"
     "    verborgen[art] = satz\n"
     "    return satz",
     ["designer_dry.lua"]),

    # ---- DIE ANZEIGE IN DER ZEILE ----
    ("Die Zeile zeigt den Zustand nicht", "Oberflaeche/Designer.lua",
     "            St.Grund(z.auge, weg and AUGE_LEER or AUGE_VOLL)",
     "            St.Grund(z.auge, AUGE_VOLL)",
     ["designer_dry.lua"]),
    ("Verborgen sieht aus wie abgeschaltet", "Oberflaeche/Designer.lua",
     "local AUGE_LEER = {0.173, 0.192, 0.227, 1}   -- St.FARBE.spur",
     "local AUGE_LEER = {0.627, 0.655, 0.706, 1}   -- MUTATION",
     ["designer_dry.lua"]),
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
