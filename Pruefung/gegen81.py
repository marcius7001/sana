#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zur Korrektur am Erfassungsknopf (0.69.1).

Die erste Mutation stellt den Fehler aus 0.69.0 WIEDER HER. Sie muss
rot werden, sonst prueft die Korrektur nichts.

DASS SIE BEIDE STELLEN AUF EINMAL AENDERT, ist der Kern: einzeln sind
die zwei Umstellungen harmlos. Bleibt die Registrierung dauerhaft auf
"AnyDown", passt das Up nirgends; bleibt sie auf "AnyUp", gibt es
nichts umzustellen. Erst das Paar -- im Fang auf Down, beim Nehmen
zurueck auf Up -- laesst das Up DESSELBEN Klicks den naechsten Fang
starten. Zwei einzelne Mutationen liefen darum erwartungsgemaess still.

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["voll_dry.lua", "bindung_dry.lua"]

# Der Block von Aus() bis in An() hinein, so wie er JETZT dasteht.
BLOCK_NEU = (
    "        k._sanaFangt = false\n"
    "        W.Gelingt(k.EnableKeyboard, k, false)\n"
    "        W.Gelingt(k.EnableMouseWheel, k, false)\n"
    "        W.Gelingt(k.SetPropagateKeyboardInput, k, true)\n"
    "        Stellen()\n"
    "    end\n"
    "\n"
    "    local function An()\n"
    "        -- Erst den vorigen loesen. Ohne das horchen zwei.\n"
    "        if FANGT and FANGT ~= k and FANGT._sanaAus then FANGT._sanaAus() end\n"
    "        FANGT = k\n"
    "        k._sanaFangt = true\n"
    "        W.Gelingt(k.EnableKeyboard, k, true)\n"
)
# Derselbe Block mit den zwei Umstellungen aus 0.69.0.
BLOCK_ALT = (
    "        k._sanaFangt = false\n"
    '        W.Gelingt(k.RegisterForClicks, k, "AnyUp")\n'
    "        W.Gelingt(k.EnableKeyboard, k, false)\n"
    "        W.Gelingt(k.EnableMouseWheel, k, false)\n"
    "        W.Gelingt(k.SetPropagateKeyboardInput, k, true)\n"
    "        Stellen()\n"
    "    end\n"
    "\n"
    "    local function An()\n"
    "        -- Erst den vorigen loesen. Ohne das horchen zwei.\n"
    "        if FANGT and FANGT ~= k and FANGT._sanaAus then FANGT._sanaAus() end\n"
    "        FANGT = k\n"
    "        k._sanaFangt = true\n"
    '        W.Gelingt(k.RegisterForClicks, k, "AnyDown")\n'
    "        W.Gelingt(k.EnableKeyboard, k, true)\n"
)

MUTATIONEN = [
    ("Nullmutation", None, None, None, []),

    # ---- DER FEHLER AUS 0.69.0, GANZ WIEDERHERGESTELLT ----
    ("0.69.0 wiederhergestellt -- der Zyklus ist zurueck",
     "Oberflaeche/Fenster.lua", BLOCK_NEU, BLOCK_ALT, ["voll_dry.lua"]),

    # ---- DIE EINE REGISTRIERUNG ----
    ("Der Knopf registriert gar keine Klicks", "Oberflaeche/Fenster.lua",
     '    W.Gelingt(k.RegisterForClicks, k, "AnyUp")\n\n    local function Lesen()',
     "    local function Lesen()",
     ["voll_dry.lua"]),

    # ---- DIE ATTRAPPE, DIE IHN DURCHLIESS ----
    ("Die Attrappe liest die Registrierung nur einmal",
     "Pruefung/stube.lua",
     '                for _, m in ipairs(self._klicks or {"LeftButtonUp"}) do',
     "                local reg = self._klicks or {\"LeftButtonUp\"}\n"
     "                for _, m in ipairs(reg) do",
     []),
    ("Die Attrappe schickt kein Down", "Pruefung/stube.lua",
     '            if Passt("Down") then fn(self, knopfname, true) n = n + 1 end',
     "            -- MUTATION",
     []),
    ("Die Attrappe schickt kein Up", "Pruefung/stube.lua",
     '            if Passt("Up") then fn(self, knopfname, false) n = n + 1 end',
     "            -- MUTATION",
     ["voll_dry.lua"]),
    ("Die Attrappe feuert ohne Registrierung alles",
     "Pruefung/stube.lua",
     '                for _, m in ipairs(self._klicks or {"LeftButtonUp"}) do\n'
     '                    if m == "Any" .. phase then return true end\n'
     '                    if m == knopfname .. phase then return true end\n'
     "                end\n"
     "                return false",
     "                return true",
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
