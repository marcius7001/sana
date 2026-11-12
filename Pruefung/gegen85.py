#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zur Quelle "mouseover" (0.71.0).

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["hervorheben_dry.lua", "voll_dry.lua", "designer_dry.lua"]

MUTATIONEN = [
    ("Nullmutation", None, None, None, []),

    # ---- DER HAKEN ----
    ("Der Haken wird mit SetScript gesetzt", "Module/Hervorheben.lua",
     '    W.Gelingt(knopf.HookScript, knopf, "OnEnter",\n'
     "        function(self) Stellen(self, true) end)",
     '    W.Gelingt(knopf.SetScript, knopf, "OnEnter",\n'
     "        function(self) Stellen(self, true) end)",
     ["hervorheben_dry.lua"]),
    ("Es gibt gar keinen OnLeave-Haken", "Module/Hervorheben.lua",
     '    W.Gelingt(knopf.HookScript, knopf, "OnLeave",\n'
     "        function(self) Stellen(self, false) end)",
     "    -- MUTATION",
     ["hervorheben_dry.lua"]),
    ("Der Haken wird mehrfach gehaengt", "Module/Hervorheben.lua",
     "    if type(knopf) ~= \"table\" or knopf._sanaMouseover then return false end",
     '    if type(knopf) ~= "table" then return false end',
     ["hervorheben_dry.lua"]),
    ("Der Merker wird nicht gesetzt", "Module/Hervorheben.lua",
     "        self.zustand.mouseover = an",
     "        -- MUTATION",
     ["hervorheben_dry.lua"]),
    # DAS AUFFRISCHEN IST HIER NICHT ZU PRUEFEN: der Lauf ruft die
    # Fuellung selbst, und ob der Haken sie auch anstoesst, zeigt erst
    # ein echter Indikator am echten Knopf mit aufgebauter Oberflaeche.
    # Die Zeile bleibt mit diesem Satz statt mit einem Riegel, den es
    # nicht gibt -- im Spiel ist sie der ganze Unterschied zwischen
    # "der Merker steht" und "man sieht es".
    ("Der Knopf wird nicht aufgefrischt", "Module/Hervorheben.lua",
     "        W.Gelingt(K.Auffrischen, self)",
     "        -- MUTATION",
     []),

    # ---- DIE QUELLE HAENGT AM KNOPF, NICHT AM CHARAKTER ----
    ("Die Quelle sieht nicht auf den Knopf", "Module/Hervorheben.lua",
     "    local knopf = teil.knopf\n"
     '    if type(knopf) ~= "table" then return false end',
     "    local knopf = teil.knopf\n"
     '    if type(knopf) ~= "table" then return true end',
     ["hervorheben_dry.lua"]),
    ("I.Stellen merkt den Knopf nicht mehr", "Rahmen/Indikator.lua",
     '    if type(bezug) == "table" and type(bezug.zustand) == "table" then\n'
     "        teil.knopf = bezug\n"
     "    end",
     "    -- MUTATION",
     ["hervorheben_dry.lua"]),

    # ---- DIE FUELLUNG ----
    ("Die Fuellung zeigt immer", "Module/Hervorheben.lua",
     "    local an = (charakter == nil) or UnterDerMaus(teil)",
     "    local an = true",
     ["hervorheben_dry.lua"]),
    ("Die Fuellung zeigt in der Vorschau nicht",
     "Module/Hervorheben.lua",
     "    local an = (charakter == nil) or UnterDerMaus(teil)",
     "    local an = UnterDerMaus(teil)",
     ["hervorheben_dry.lua"]),
    ("Das Loesen nimmt die Deckkraft nicht zurueck",
     "Module/Hervorheben.lua",
     "    W.Gelingt(teil.region.SetAlpha, teil.region, 1)\nend\n\nlocal function Faerben",
     "    -- MUTATION\nend\n\nlocal function Faerben",
     ["hervorheben_dry.lua"]),

    # ---- DIE ARTEN ----
    ("Die Quelle traegt auch Text", "Module/Hervorheben.lua",
     "local ARTEN = {rahmen = true, kasten = true}",
     "local ARTEN = {rahmen = true, kasten = true, text = true}",
     ["hervorheben_dry.lua"]),
    ("Die Quelle traegt gar keinen Rahmen", "Module/Hervorheben.lua",
     "local ARTEN = {rahmen = true, kasten = true}",
     "local ARTEN = {kasten = true}",
     ["hervorheben_dry.lua"]),

    # ---- DER KATALOG ----
    ("Der Randeintrag faellt weg", "Oberflaeche/Designer.lua",
     '    {name = "Hervorheben (Rand)", vorgabe = {kennung = "mouseoverrand",',
     '    if false then end\n    {name = "Hervorheben (Rand)x", vorgabe = {kennung = "mouseoverrand",',
     ["hervorheben_dry.lua", "voll_dry.lua"]),
    ("Der Flaecheneintrag bekommt eine falsche Quelle",
     "Oberflaeche/Designer.lua",
     '        art = "kasten", quelle = "mouseover", ebene = "flaeche",',
     '        art = "kasten", quelle = "aggro", ebene = "flaeche",',
     ["hervorheben_dry.lua"]),

    # ---- DAS ABSCHALTEN ----
    ("Abschalten raeumt den Merker nicht", "Module/Hervorheben.lua",
     "    knopf.zustand.mouseover = false\n    return true\nend",
     "    return true\nend",
     ["hervorheben_dry.lua"]),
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
