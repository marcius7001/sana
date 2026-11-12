#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gegenproben zu Rad und Tastatur als Klickzauber (0.68.0).

Vier Riegel, wie das Haus es verlangt:
  1. Abdruck aller betroffenen Dateien vor dem ersten Eingriff, über
     atexit UND SIGTERM/SIGINT zurückgespielt.
  2. Eine Marke, solange eine Mutation eingespielt ist.
  3. Eine Probefahrt auf dem unberührten Baum als erstes.
  4. --muster vor und nach jeder Fahrt: jedes Muster passt genau einmal.
"""
import atexit, io, os, signal, subprocess, sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAEUFE = ["bindung_dry.lua", "voll_dry.lua", "rahmen_dry.lua",
          "klickprofil_dry.lua"]

MUTATIONEN = [
    ("Nullmutation", None, None, None, []),

    # ---- DAS DATENMODELL ----
    ("Das Rad faellt aus der Tastenliste", "Klick/Klickzauber.lua",
     '    {wert = "SCROLLUP",   text = "Rad hoch"},',
     "    -- MUTATION",
     ["bindung_dry.lua", "voll_dry.lua"]),
    ("Freie Tastennamen gelten nicht mehr", "Klick/Klickzauber.lua",
     '    return Tastenart(t) == "tastatur"',
     "    return false",
     ["bindung_dry.lua"]),
    ("Die leere Taste gilt als Tastatur", "Klick/Klickzauber.lua",
     '    if type(taste) == "string" and taste ~= "" then return "tastatur" end',
     '    if type(taste) == "string" then return "tastatur" end',
     ["bindung_dry.lua"]),
    ("Das Rad gilt als Maustaste", "Klick/Klickzauber.lua",
     '    if taste == "SCROLLUP" or taste == "SCROLLDOWN" then return "rad" end',
     "    -- MUTATION",
     ["bindung_dry.lua"]),

    # ---- DER VIRTUELLE NAME ----
    ("Der Vorsatz behaelt seine Bindestriche", "Klick/Klickzauber.lua",
     '    v = v:gsub("%-", "")',
     "    -- MUTATION",
     ["bindung_dry.lua"]),
    ("Der Vorsatz faellt aus dem virtuellen Namen", "Klick/Klickzauber.lua",
     "    return v .. tostring(taste)",
     "    return tostring(taste)",
     ["bindung_dry.lua"]),

    # ---- DIE BINDUNGSZEICHENKETTE ----
    ("Das Rad heisst in der Bindung weiter SCROLLUP",
     "Klick/Klickzauber.lua",
     '    if taste == "SCROLLUP" then return "MOUSEWHEELUP" end',
     "    -- MUTATION",
     ["bindung_dry.lua"]),
    ("Die Bindung wird nicht grossgeschrieben", "Klick/Klickzauber.lua",
     "    return (v .. Bindungstaste(taste)):upper()",
     "    return v .. Bindungstaste(taste)",
     ["bindung_dry.lua"]),

    # ---- DER SCHNIPSEL ----
    ("Maustasten kommen in den Schnipsel", "Klick/Klickzauber.lua",
     '        if d and Tastenart(d.taste) ~= "maus" then',
     "        if d then",
     ["bindung_dry.lua"]),
    ("Der Schnipsel entdoppelt nicht", "Klick/Klickzauber.lua",
     "            if not gesehen[name] then\n                gesehen[name] = true",
     "            if true then\n                gesehen[name] = true",
     ["bindung_dry.lua"]),
    ("Der Schnipsel entkommt nichts mehr", "Klick/Klickzauber.lua",
     '                    "self:SetBindingClick(true, %q, self, %q)",',
     '                    "self:SetBindingClick(true, \\"%s\\", self, \\"%s\\")",',
     ["bindung_dry.lua"]),
    ("Die Bindung hat keinen Vorrang mehr", "Klick/Klickzauber.lua",
     "self:SetBindingClick(true, %q, self, %q)",
     "self:SetBindingClick(false, %q, self, %q)",
     ["bindung_dry.lua"]),

    # ---- DIE WEICHE AM ATTRIBUTNAMEN ----
    ("Rad und Tastatur gehen den Praefixweg", "Klick/Klickzauber.lua",
     '                if Tastenart(d.taste) == "maus" then\n'
     '                    name = d.vorsatz .. "type" .. d.taste\n'
     "                else\n"
     '                    name = "type-" .. VirtuellerName(d.vorsatz, d.taste)\n'
     "                end",
     '                name = d.vorsatz .. "type" .. d.taste',
     ["bindung_dry.lua"]),
    ("Maustasten gehen den Suffixweg", "Klick/Klickzauber.lua",
     '                    if Tastenart(d.taste) == "maus" then\n'
     '                        n = d.vorsatz .. feld .. d.taste\n'
     "                    else\n"
     '                        n = feld .. "-" .. VirtuellerName(d.vorsatz, d.taste)\n'
     "                    end",
     '                    n = feld .. "-" .. VirtuellerName(d.vorsatz, d.taste)',
     ["bindung_dry.lua"]),

    # ---- DIE HORCHER UND DAS AUFRAEUMEN ----
    ("Der _onenter loest die alten Bindungen nicht", "Klick/Klickzauber.lua",
     "local ONENTER = [=[\n    self:ClearBindings()",
     "local ONENTER = [=[",
     ["bindung_dry.lua"]),
    ("Der _onleave bindet nicht los", "Klick/Klickzauber.lua",
     'knopf:SetAttribute("_onleave", ONLEAVE)',
     "-- MUTATION",
     ["bindung_dry.lua"]),
    ("Der _onhide bindet nicht los", "Klick/Klickzauber.lua",
     'knopf:SetAttribute("_onhide", ONLEAVE)',
     "-- MUTATION",
     ["bindung_dry.lua"]),
    ("Der Schnipsel wird nicht gesetzt", "Klick/Klickzauber.lua",
     'knopf:SetAttribute("schnipsel", Schnipsel(liste))',
     "-- MUTATION",
     ["bindung_dry.lua"]),

    # ---- DER FOREVER-FALL ----
    ("Schnipsel werden ungefragt gesetzt", "Klick/Klickzauber.lua",
     "    if Kann.schnipsel then",
     "    if true then",
     ["bindung_dry.lua"]),
    ("Die Schnipselprobe fragt nur nach dem Namen",
     "Kern/Faehigkeiten.lua",
     '        return f:GetAttribute("sanaProbe") == 1',
     "        return true",
     ["bindung_dry.lua"]),

    # ---- DIE VORLAGE ----
    ("Die Vorlage erbt die Handler nicht mehr", "Rahmen/Knopf.xml",
     'inherits="SecureUnitButtonTemplate, SecureHandlerEnterLeaveTemplate,'
     ' SecureHandlerShowHideTemplate"',
     'inherits="SecureUnitButtonTemplate"',
     ["bindung_dry.lua"]),
    ("Das OnLoad ersetzt das geerbte", "Rahmen/Knopf.xml",
     '<OnLoad inherit="prepend">',
     "<OnLoad>",
     ["bindung_dry.lua"]),

    # ---- DIE RIEGEL AN DEN RIEGELN ----
    ("Die Schnipsel-Ausnahmeliste waechst still",
     "Pruefung/rahmen_dry.lua",
     '    ["Klick/Klickzauber.lua"] = true,',
     '    ["Klick/Klickzauber.lua"] = true,\n    ["Kern/Werte.lua"] = true,',
     ["rahmen_dry.lua"]),
    ("Der Schnipsel-Riegel nimmt den ganzen Baum aus",
     "Pruefung/rahmen_dry.lua",
     ' -not -path "*/Pruefung/*"',
     ' -not -path "*/Kern/*" -not -path "*/Klick/*"',
     ["rahmen_dry.lua"]),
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
