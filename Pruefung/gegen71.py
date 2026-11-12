#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zur Faerbung der Balkenvorschau (0.64.0).

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["lebensbalken_dry.lua", "ressourcen_dry.lua",
          "faehigkeiten_dry.lua", "voll_dry.lua"]

MUTATIONEN = [
    # (Name, Datei, alt, neu, Laeufe die rot werden muessen)
    ("Nullmutation", None, None, None, []),

    # ---- DIE FUELLUNG IST WIEDER NUR TEILWEISE ----
    #
    # Der sichtbare Teil des Auftrags. Die 1 zurueck auf 0.6, und die
    # zwei umgedrehten Breitenbehauptungen muessen anschlagen.
    ("VORSCHAU_ANTEIL wieder 0.6", "Rahmen/Indikator.lua",
     "local VORSCHAU_ANTEIL = 1",
     "local VORSCHAU_ANTEIL = 0.6",
     ["lebensbalken_dry.lua", "ressourcen_dry.lua"]),

    # ---- DIE DREI ANGEMELDETEN "fuellen" ----
    #
    # Das Herz der Runde: jede war ein leeres "function() end", und
    # weil I.Fuellen bei einer angemeldeten Quelle abgibt und
    # zurueckkehrt, kam KEINE Farbeinstellung in der Vorschau an.
    # Jede Mutation legt genau diesen Zustand wieder her.
    ("Lebensbalken: fuellen wieder leer", "Module/Lebensbalken.lua",
     "        fuellen = VorschauFuellen,",
     "        fuellen = function() end,",
     ["lebensbalken_dry.lua"]),
    ("Ressourcen: fuellen des Balkens wieder leer",
     "Module/Ressourcenbalken.lua",
     "        fuellen = BalkenVorschauFuellen,",
     "        fuellen = function() end,",
     ["ressourcen_dry.lua"]),
    ("Ressourcen: fuellen der Punkte wieder leer",
     "Module/Ressourcenbalken.lua",
     "        fuellen = PunkteVorschauFuellen,",
     "        fuellen = function() end,",
     ["ressourcen_dry.lua"]),
    ("Faehigkeiten: fuellen wieder leer", "Module/Faehigkeitenbalken.lua",
     "        fuellen = VorschauFuellen,",
     "        fuellen = function() end,",
     ["faehigkeiten_dry.lua"]),

    # ---- DIE WEICHE IN JEDER DER DREI ----
    #
    # Nicht nur "wird gefuellt", sondern "die Klassenfarbe gewinnt".
    # Ohne diese drei waere eine fuellen, die immer die eigene Farbe
    # nimmt, oben schon gruen.
    ("Lebensbalken: Vorschau fragt I.BalkenFarbe nicht",
     "Module/Lebensbalken.lua",
     "    local r, g, b = I.BalkenFarbe(e, charakter)\n"
     "    if not r then r, g, b = f[1], f[2], f[3] end",
     "    local r, g, b = f[1], f[2], f[3]",
     ["lebensbalken_dry.lua"]),
    ("Ressourcen: Balkenvorschau fragt I.BalkenFarbe nicht",
     "Module/Ressourcenbalken.lua",
     "    local r, g, b = TypfarbeFuer(charakter)\n"
     "    local kr, kg, kb = I.BalkenFarbe(e, charakter)\n"
     "    if kr then r, g, b = kr, kg, kb end\n"
     "    local f = type(e.farbe) == \"table\" and e.farbe or nil\n"
     "    teil.fuellung:SetColorTexture(r, g, b, (f and f[4]) or 1)",
     "    local r, g, b = TypfarbeFuer(charakter)\n"
     "    local f = type(e.farbe) == \"table\" and e.farbe or nil\n"
     "    teil.fuellung:SetColorTexture(r, g, b, (f and f[4]) or 1)",
     ["ressourcen_dry.lua"]),
    ("Ressourcen: Punktevorschau fragt I.BalkenFarbe nicht",
     "Module/Ressourcenbalken.lua",
     "    local r, g, b = TypfarbeFuer(charakter)\n"
     "    local kr, kg, kb = I.BalkenFarbe(e, charakter)\n"
     "    if kr then r, g, b = kr, kg, kb end\n"
     "    local f = type(e.farbe) == \"table\" and e.farbe or nil\n"
     "    local alpha = (f and f[4]) or 1",
     "    local r, g, b = TypfarbeFuer(charakter)\n"
     "    local f = type(e.farbe) == \"table\" and e.farbe or nil\n"
     "    local alpha = (f and f[4]) or 1",
     ["ressourcen_dry.lua"]),
    ("Faehigkeiten: Vorschau fragt I.BalkenFarbe nicht",
     "Module/Faehigkeitenbalken.lua",
     "    local r, g, b = I.BalkenFarbe(e, charakter)\n"
     "    if not r then return end",
     "    local r, g, b = nil, nil, nil\n"
     "    if not r then return end",
     ["faehigkeiten_dry.lua"]),

    # ---- DIE KRAFTART ALS GRUNDWERT ----
    #
    # Der Fall, der vorher am deutlichsten falsch war: ein Wut-Balken
    # stand im Designer blau. Wer hier eintrag.farbe nimmt statt der
    # Typfarbe, faellt auf -- und zwar an der Zeile "DIE VORSCHAU
    # FOLGT DER KRAFTART NICHT", nicht nur am Mana-Fall.
    ("Ressourcen: Vorschau nimmt die eigene Farbe statt der Kraftart",
     "Module/Ressourcenbalken.lua",
     "local function TypfarbeFuer(charakter)\n"
     "    local typ, token = TypVon(charakter)\n"
     "    return FarbeZu(token, typ)\n"
     "end",
     "local function TypfarbeFuer(charakter)\n"
     "    return 0, 0, 1\n"
     "end",
     ["ressourcen_dry.lua"]),

    # ---- DAS ALPHA ----
    #
    # Module/Faehigkeitenbalken hat das an seiner eigenen Weiche
    # richtig und Lebensbalken wurde deswegen einmal korrigiert; die
    # Vorschau darf die Antwort nicht zum dritten Mal anders geben.
    ("Lebensbalken: Vorschau macht die Fuellung immer deckend",
     "Module/Lebensbalken.lua",
     "    local alpha = f[4] or 1\n"
     "    local r, g, b = I.BalkenFarbe(e, charakter)",
     "    local alpha = 1\n"
     "    local r, g, b = I.BalkenFarbe(e, charakter)",
     []),

    # ---- SIND DIE ZWEI FESTEN FARBEN NOCH ERREICHBAR? ----
    #
    # I.Stellen setzt der Fuellung erst einen Grundton, dann faerbt
    # I.Fuellen darueber. Wenn I.Vorschau immer beides ruft, ist der
    # Grundton unerreichbar -- und dann gehoert er weg, statt als
    # zweite Vorgabefarbe neben R_EIGEN und FarbeZu zu stehen.
    # GEFRAGT, NICHT VERMUTET: diese zwei Mutationen antworten.
    ("Indikator: LEBEN_GRUEN wird Schwarz", "Rahmen/Indikator.lua",
     "local LEBEN_GRUEN = {0.2, 0.7, 0.3, 1}",
     "local LEBEN_GRUEN = {0, 0, 0, 1}",
     []),
    ("Indikator: RESSOURCEN_BLAU wird Schwarz", "Rahmen/Indikator.lua",
     "local RESSOURCEN_BLAU = {0.0, 0.0, 1.0, 1}",
     "local RESSOURCEN_BLAU = {0, 0, 0, 1}",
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
