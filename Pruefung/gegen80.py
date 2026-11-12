#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zum Erfassungsknopf (0.69.0).

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["voll_dry.lua", "bindung_dry.lua", "vererbung_dry.lua",
          "klickprofil_dry.lua"]

MUTATIONEN = [
    ("Nullmutation", None, None, None, []),

    # ---- DER TEXT AM KNOPF ----
    ("Der Knopf zeigt die Belegung nicht", "Oberflaeche/Fenster.lua",
     '            Beschriften(k, Z and Z.Belegungstext(vorsatz, taste)\n'
     '                or "nicht belegt")',
     '            Beschriften(k, "")',
     ["voll_dry.lua"]),
    ("Der fangende Knopf sagt nichts an", "Oberflaeche/Fenster.lua",
     '            Beschriften(k, "|cff66ccffTaste drücken|r")',
     '            Beschriften(k, "")',
     ["voll_dry.lua"]),
    ("Der Vorsatz faellt aus dem Text", "Klick/Klickzauber.lua",
     '    return v .. " + " .. t',
     "    return t",
     ["bindung_dry.lua"]),
    ("Eine unbelegte Zeile zeigt keinen Text", "Klick/Klickzauber.lua",
     '    if not Z.IstTaste(taste) then return "nicht belegt" end',
     '    if not Z.IstTaste(taste) then return "" end',
     ["bindung_dry.lua"]),

    # ---- DAS FANGEN ----
    ("Der Klick startet die Erfassung nicht", "Oberflaeche/Fenster.lua",
     "        if not self._sanaFangt then\n            An()\n            return\n        end",
     "        if not self._sanaFangt then return end",
     ["voll_dry.lua", "bindung_dry.lua"]),
    ("Die Erfassung endet nach einem Treffer nicht",
     "Oberflaeche/Fenster.lua",
     "    local function Nehmen(vorsatz, taste)\n        Aus()",
     "    local function Nehmen(vorsatz, taste)",
     ["voll_dry.lua", "bindung_dry.lua"]),
    ("Der Tastendruck kommt nicht an", "Oberflaeche/Fenster.lua",
     "        if Z then Nehmen(Z.VorsatzJetzt(), taste) end",
     "        if Z then end",
     ["voll_dry.lua", "bindung_dry.lua"]),
    ("Das Rad kommt nicht an", "Oberflaeche/Fenster.lua",
     '        Nehmen(Z.VorsatzJetzt(),\n'
     '            (type(delta) == "number" and delta > 0) and "SCROLLUP"\n'
     '                or "SCROLLDOWN")',
     "        local _ = delta",
     ["voll_dry.lua"]),
    ("Das Rad kennt keine Richtung", "Oberflaeche/Fenster.lua",
     '            (type(delta) == "number" and delta > 0) and "SCROLLUP"\n'
     '                or "SCROLLDOWN")',
     '            "SCROLLDOWN")',
     ["voll_dry.lua"]),
    ("Die Maustaste kommt nicht an", "Oberflaeche/Fenster.lua",
     "        if n then Nehmen(Z.VorsatzJetzt(), n) end",
     "        if n then end",
     ["voll_dry.lua"]),
    ("ESCAPE bricht nicht ab", "Oberflaeche/Fenster.lua",
     '        if taste == "ESCAPE" then Aus() return end',
     "        -- MUTATION",
     ["voll_dry.lua", "bindung_dry.lua"]),
    ("Eine reine Zusatztaste wird angenommen", "Oberflaeche/Fenster.lua",
     '        if type(IsKeyPressIgnoredForBinding) == "function"\n'
     "            and W.Ruf(IsKeyPressIgnoredForBinding, taste) then\n"
     "            return\n"
     "        end",
     "        -- MUTATION",
     ["voll_dry.lua"]),
    ("Der Knopf hoert bei OnHide nicht auf", "Oberflaeche/Fenster.lua",
     '    k:SetScript("OnHide", function(self)\n'
     "        if self._sanaFangt then Aus() end\n"
     "    end)",
     "    -- MUTATION",
     ["voll_dry.lua"]),
    ("Zwei Knoepfe horchen zugleich", "Oberflaeche/Fenster.lua",
     "        if FANGT and FANGT ~= k and FANGT._sanaAus then FANGT._sanaAus() end",
     "        -- MUTATION",
     ["voll_dry.lua"]),

    # ---- DER VORSATZ AUS DEM TASTENZUSTAND ----
    ("Der Vorsatz wird nicht gelesen", "Klick/Klickzauber.lua",
     '    if W.Ruf(IsShiftKeyDown) then v = v .. "shift-" end',
     "    -- MUTATION",
     ["voll_dry.lua"]),
    ("Der Vorsatz nimmt W.Bool auf die Funktion", "Klick/Klickzauber.lua",
     "    if W.Ruf(IsAltKeyDown) then v = v .. \"alt-\" end",
     "    if W.Bool(IsAltKeyDown) then v = v .. \"alt-\" end",
     ["voll_dry.lua"]),

    # ---- DIE MAUSNUMMER ----
    ("LeftButton ist keine 1 mehr", "Klick/Klickzauber.lua",
     "    LeftButton = 1, RightButton = 2, MiddleButton = 3,",
     "    RightButton = 2, MiddleButton = 3,",
     ["voll_dry.lua"]),
    ("Jede Maustaste wird angenommen", "Klick/Klickzauber.lua",
     "    if z and z >= 1 and z <= 5 then return z end",
     "    if z then return z end",
     ["voll_dry.lua"]),

    # ---- DIE ZEILE ----
    ("Der Vorsatz wird nach der Taste gesetzt", "Oberflaeche/Fenster.lua",
     '                ZeileSetzen(i, "vorsatz", vorsatz)\n'
     '                ZeileSetzen(i, "taste", taste)',
     '                ZeileSetzen(i, "taste", taste)\n'
     '                ZeileSetzen(i, "vorsatz", vorsatz)',
     []),
    ("Der Fang schreibt die Taste nicht", "Oberflaeche/Fenster.lua",
     '                ZeileSetzen(i, "taste", taste)',
     "                -- MUTATION",
     ["voll_dry.lua"]),
    ("Der Fang schreibt den Vorsatz nicht", "Oberflaeche/Fenster.lua",
     '                ZeileSetzen(i, "vorsatz", vorsatz)',
     "                -- MUTATION",
     ["voll_dry.lua"]),
    ("Der Fang wird bei leerer Zeile nicht ausgeblendet",
     "Oberflaeche/Fenster.lua",
     "            fangH:SetShown(da)",
     "            -- MUTATION",
     ["voll_dry.lua"]),
    ("Der Text ohne Vorsatz nennt doch \"ohne\"", "Klick/Klickzauber.lua",
     '    if v == nil or vorsatz == "" then return t end',
     "    if v == nil then return t end",
     ["bindung_dry.lua"]),

    # ---- DIE SPALTEN ----
    ("Die Wertspalte ist nicht mehr die breiteste",
     "Oberflaeche/Fenster.lua",
     "local KLICK_SPALTEN = {6, 3, 7, 3, 3}",
     "local KLICK_SPALTEN = {7, 3, 6, 3, 3}",
     ["voll_dry.lua"]),
    ("Die Kopfzeile nennt die Taste nicht", "Oberflaeche/Fenster.lua",
     '        local NAMEN = {"Taste", "Art", "Zauber oder Makro", "Tote", ""}',
     '        local NAMEN = {"", "Art", "Zauber oder Makro", "Tote", ""}',
     ["voll_dry.lua"]),

    # ---- DIE RIEGEL AN DEN RIEGELN ----
    ("Der Platzriegel sucht die Art nach der Anzahl",
     "Pruefung/vererbung_dry.lua",
     '                    if x.wert == "zauber" then istArt = true break end',
     "                    if true then istArt = true break end",
     ["vererbung_dry.lua"]),
    ("Der Platzriegel nimmt den ersten statt den zehnten",
     "Pruefung/vererbung_dry.lua",
     "            local wahl = arten[10]",
     "            local wahl = arten[1]",
     ["vererbung_dry.lua"]),
    ("Die Stube kennt die Zusatztasten nicht", "Pruefung/stube.lua",
     "            return (type(welt.zusatz) == \"table\" and welt.zusatz.shift) and true or false",
     "            return false",
     ["voll_dry.lua"]),
    ("Die Stube verwirft keine Zusatztaste", "Pruefung/stube.lua",
     "                if meta[taste] then return true end",
     "                -- MUTATION",
     ["voll_dry.lua"]),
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
