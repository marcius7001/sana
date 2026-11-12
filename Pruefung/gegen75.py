#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zur Aggroanimation (0.66.0).

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["aggro_dry.lua", "designer_dry.lua", "deckkraft_dry.lua",
          "voll_dry.lua"]

MUTATIONEN = [
    ("Nullmutation", None, None, None, []),

    # ---- DIE KENNZAHLEN DER VIER ARTEN ----
    ("Blinken geht nicht mehr bis 0", "Module/Aggro.lua",
     '["blinken"]   = {0.00, "REPEAT", "NONE",   0.5},',
     '["blinken"]   = {0.20, "REPEAT", "NONE",   0.5},',
     ["aggro_dry.lua"]),
    ("Blinken schleift wie Pulsieren", "Module/Aggro.lua",
     '["blinken"]   = {0.00, "REPEAT", "NONE",   0.5},',
     '["blinken"]   = {0.00, "BOUNCE", "NONE",   0.5},',
     ["aggro_dry.lua"]),
    ("Pulsieren ist hart wie Blinken", "Module/Aggro.lua",
     '["pulsieren"] = {0.15, "BOUNCE", "IN_OUT", 0.6},',
     '["pulsieren"] = {0.15, "BOUNCE", "NONE",   0.6},',
     ["aggro_dry.lua"]),
    ("Pulsieren verschwindet ganz", "Module/Aggro.lua",
     '["pulsieren"] = {0.15, "BOUNCE", "IN_OUT", 0.6},',
     '["pulsieren"] = {0.00, "BOUNCE", "IN_OUT", 0.6},',
     ["aggro_dry.lua"]),

    # ---- DAS LAUFLICHT ----
    #
    # Die Dicke gegen die halbe Strecke zu klemmen war die Korrektur,
    # die den gemessenen Fehler "dy = 0" behoben hat. Diese Mutation
    # legt ihn wieder hin -- und zwar genau so, wie er dastand.
    ("Die Dicke des Lichts ist wieder ungeklemmt (senkrecht)",
     "Module/Aggro.lua",
     "        local hoehe = math.min(h * 0.5, math.max(b, h * 0.25))",
     "        local hoehe = math.max(math.min(h, b), h * 0.25)",
     ["aggro_dry.lua"]),
    ("Die Dicke des Lichts ist wieder ungeklemmt (waagerecht)",
     "Module/Aggro.lua",
     "        local breite = math.min(b * 0.5, math.max(h, b * 0.25))",
     "        local breite = math.max(math.min(b, h), b * 0.25)",
     []),  # waagerecht bleibt auf 60x20 unauffaellig -- siehe 8c
    ("Das senkrechte Licht laeuft waagerecht", "Module/Aggro.lua",
     "        dy = -(h - hoehe)",
     "        dx = h - hoehe",
     ["aggro_dry.lua"]),
    ("Das Auge wird nicht gezeigt", "Module/Aggro.lua",
     "    W.Gelingt(auge.Show, auge)\n    return g\nend",
     "    return g\nend",
     ["aggro_dry.lua"]),

    # ---- DAS TEMPO ----
    ("Das Tempo wird nicht geteilt", "Module/Aggro.lua",
     "    W.Gelingt(a.SetDuration, a, satz[4] / tempo)",
     "    W.Gelingt(a.SetDuration, a, satz[4])",
     ["aggro_dry.lua"]),
    ("Das Tempo wird nicht geklemmt", "Module/Aggro.lua",
     "    if p < 25 then p = 25 elseif p > 300 then p = 300 end",
     "    -- MUTATION",
     ["aggro_dry.lua"]),

    # ---- "AUS" UND UNBEKANNT ----
    ("Ein unbekannter Name wird zu blinken", "Module/Aggro.lua",
     "    return ANIM[name] and name or nil",
     '    return ANIM[name] and name or "blinken"',
     ["aggro_dry.lua"]),

    # ---- DIE VORRATSFALLE ----
    #
    # Ohne das angemeldete "loesen" liefe die Animation im Vorrat
    # weiter, und beim naechsten Gebrauch blinkte ein Textindikator.
    ("Module/Aggro meldet kein loesen an", "Module/Aggro.lua",
     "        loesen = AnimationLoesen,",
     "        -- MUTATION",
     ["aggro_dry.lua"]),
    ("Das Loesen haelt die Alphagruppe nicht an", "Module/Aggro.lua",
     "    local g = teil.sanaAggroAnim\n    if g then W.Gelingt(g.Stop, g) end",
     "    local g = teil.sanaAggroAnim",
     ["aggro_dry.lua"]),
    ("Das Loesen stellt die Deckkraft nicht zurueck",
     "Module/Aggro.lua",
     "    if teil.region then W.Gelingt(teil.region.SetAlpha, teil.region, 1) end",
     "    -- MUTATION",
     ["aggro_dry.lua"]),

    # ---- NEU STELLEN, NICHT NEU BAUEN ----
    ("Die Alphagruppe wird bei jedem Fuellen neu gebaut",
     "Module/Aggro.lua",
     "    local g = teil.sanaAggroAnim\n    if not g then\n"
     "        if type(region.CreateAnimationGroup) ~= \"function\" then return nil end",
     "    local g = nil\n    if not g then\n"
     "        if type(region.CreateAnimationGroup) ~= \"function\" then return nil end",
     ["aggro_dry.lua"]),

    # ---- DER DESIGNER ----
    ("Die Animationsreihe gilt fuer jede Quelle",
     "Oberflaeche/Designer.lua",
     "        return e ~= nil and e.quelle == \"aggro\"",
     "        return e ~= nil",
     ["designer_dry.lua"]),
    ("Die Reihe fuer den Gleichtakt faellt weg",
     "Oberflaeche/Designer.lua",
     "    Reihe(\"aggroGleichtakt\", {hoehe = 24,",
     "    if false then Reihe(\"aggroGleichtakt\", {hoehe = 24,",
     ["designer_dry.lua"]),
    ("Vorlage: aggroEffekt faellt weg", "Kern/Vorlage.lua",
     '    {name = "aggroEffekt", art = "auswahl",',
     '    if false then x = {name = "aggroEffekt", art = "auswahl",',
     ["designer_dry.lua", "voll_dry.lua"]),

    # ---- DIE ATTRAPPE ----
    ("Stube: SetLooping nimmt jeden Namen an", "Pruefung/stube.lua",
     "                if not SCHLEIFEN[v] then\n"
     "                    error(\"SetLooping: unbekannt -- \" .. tostring(v))\n"
     "                end",
     "                -- MUTATION",
     ["deckkraft_dry.lua"]),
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
