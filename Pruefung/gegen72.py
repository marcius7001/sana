#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zu den Dispels (0.65.0).

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["dispel_dry.lua", "dispelprobe_dry.lua",
          "designer_dry.lua", "voll_dry.lua"]

MUTATIONEN = [
    ("Nullmutation", None, None, None, []),

    # ---- DER TESTMODUS AUF DEM TEMPLATE ----
    ("Auren: fuellen wieder leer", "Module/Auren.lua",
     "            fuellen = VorschauFuellen,",
     "            fuellen = function() end,",
     ["dispel_dry.lua"]),
    ("Auren: Vorschau fragt die Probe nicht nach der Art",
     "Module/Auren.lua",
     "    if P and type(P.VorschauArt) == \"function\" then\n"
     "        art = W.Ruf(P.VorschauArt, eintrag)\n"
     "    end",
     "    -- MUTATION",
     ["dispel_dry.lua"]),
    ("Auren: Vorschau faerbt das Bild nicht", "Module/Auren.lua",
     "        local r, g, b = D.FarbeVon(art)\n"
     "        if r then W.Gelingt(k.SetVertexColor, k, r, g, b, 1) end",
     "    -- MUTATION",
     ["dispel_dry.lua"]),
    # Die Wache auf die Quelle: ohne sie bekaeme ein Buff-Indikator
    # ein Dispelbild. Das faengt 19f -- und 19f faengt es nur, weil
    # die Stube seit 0.65.0 weiss, dass eine Textur EINE Quelle hat.
    ("Auren: Vorschau prueft die Quelle nicht", "Module/Auren.lua",
     "    if eintrag.quelle ~= \"aurenEntfernbar\" then return end\n"
     "    local vorrat = teil.kaestchen",
     "    local vorrat = teil.kaestchen",
     ["dispel_dry.lua"]),
    ("Dispelprobe: der Durchschalter steht still",
     "Module/Dispelprobe.lua",
     "    vorschauArt = liste[(platz % #liste) + 1].art",
     "    vorschauArt = liste[platz].art",
     ["dispel_dry.lua"]),
    ("Dispelprobe: ohne Wahl kommt die erste statt der angehakten",
     "Module/Dispelprobe.lua",
     "    return ersteAn or erste",
     "    return erste",
     ["dispel_dry.lua"]),

    # ---- DIE FLACHE SPIELART ----
    ("Dispelbilder: flach gibt doch die Rampe", "Module/Dispelbilder.lua",
     "    if spielart == \"flach\" then name = FLAECHE end",
     "    -- MUTATION",
     ["dispel_dry.lua"]),
    ("Dispelbilder: der Verlauf gibt die Flaeche", "Module/Dispelbilder.lua",
     "    local name = FLUT\n"
     "    if spielart == \"flach\" then name = FLAECHE end",
     "    local name = FLAECHE",
     ["dispel_dry.lua"]),
    ("Auren: die Spielart wird nicht weitergereicht", "Module/Auren.lua",
     "    local flutKarte = D.FlutKarte(spielart)",
     "    local flutKarte = D.FlutKarte()",
     ["dispelprobe_dry.lua"]),
    ("Vorlage: flutArt faellt weg", "Kern/Vorlage.lua",
     "    {name = \"flutArt\", art = \"auswahl\", werte = {\"verlauf\", \"flach\"}},",
     "    -- MUTATION",
     ["dispel_dry.lua"]),

    # ---- DIE BEIDEN NEUEN REIHEN IM DESIGNER ----
    ("Designer: die Reihe fuer die Spielart faellt weg",
     "Oberflaeche/Designer.lua",
     "    Reihe(\"aurenFlutArt\", {hoehe = 24,",
     "    if false then Reihe(\"aurenFlutArt\", {hoehe = 24,",
     ["designer_dry.lua"]),

    # ---- DIE ATTRAPPE: EINE TEXTUR HAT EINE QUELLE ----
    #
    # Die Korrektur an der Stube ist kein Beiwerk: ohne sie bleibt ein
    # Dispelbild im Vorrat liegen und 19f meldet einen Fehler, den es
    # im Spiel nicht gibt. Diese Mutation dreht sie zurueck.
    # ---- DIE EINFAERBUNG IN DER VORSCHAU (0.65.1) ----
    ("Designer: die Einfaerbung wird nie gestellt",
     "Oberflaeche/Designer.lua",
     "    FlutStellen(liste, anzahl)",
     "    -- MUTATION",
     ["designer_dry.lua"]),
    ("Designer: die Einfaerbung ignoriert den Haken",
     "Oberflaeche/Designer.lua",
     "            and e.an ~= false and e.flut == true then",
     "            and e.an ~= false then",
     ["designer_dry.lua"]),
    ("Designer: die Einfaerbung ignoriert die Spielart",
     "Oberflaeche/Designer.lua",
     "    local spielart = eintrag.flutArt\n"
     "    if spielart ~= \"flach\" then spielart = \"verlauf\" end",
     "    local spielart = \"verlauf\"",
     ["designer_dry.lua"]),
    ("Designer: die Einfaerbung ignoriert die Staerke",
     "Oberflaeche/Designer.lua",
     "    W.Gelingt(flutFlaeche.SetVertexColor, flutFlaeche, r, g, b,\n"
     "        staerke / 100)",
     "    W.Gelingt(flutFlaeche.SetVertexColor, flutFlaeche, r, g, b, 0.7)",
     ["designer_dry.lua"]),
    ("Designer: die Einfaerbung bleibt weiss",
     "Oberflaeche/Designer.lua",
     "        local rr, gg, bb = D.FarbeVon(art)\n"
     "        if rr then r, g, b = rr, gg, bb end",
     "    -- MUTATION",
     ["designer_dry.lua"]),

    ("Stube: SetColorTexture laesst die Textur stehen",
     "Pruefung/stube.lua",
     "            self._farbe = {r, g, b, a}\n"
     "            self._textur, self._atlas = nil, nil",
     "            self._farbe = {r, g, b, a}",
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
