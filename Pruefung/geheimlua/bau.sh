#!/bin/sh
# Der Interpreter für die Trockenläufe: Lua 5.1.5 mit einer Änderung.
#
# WARUM. Die Attrappe (Pruefung/stube.lua) stellt einen Geheimwert des
# Clients als die Zeichenkette "GEHEIM" dar. Im Client wirft ein
# Vergleich, ein Wahrheitstest und ein Tabellenzugriff mit einem
# Geheimwert; gewöhnliches Lua tut das nicht, und für "x == nil" lässt
# es sich in Lua 5.1 mit keinem Metamechanismus erreichen. Die Revision
# von 0.168.1 fand sechs solche Stellen im Addon, die darum nie ein
# Lauf gesehen hatte.
#
# WAS GEAENDERT IST (geheim.patch, lvm.c und lbaselib.c): in
# ADDON-Code wirft der Interpreter, wenn "GEHEIM"
#   - verglichen wird (==, ~=, <, <=),
#   - auf wahr geprüft wird (if, not, and, or),
#   - Schlüssel eines Tabellenzugriffs ist oder selbst indiziert wird.
#   - gerechnet wird (+, -, *, /, %, ^, Vorzeichen) oder mit # gemessen
#     (0.168.22).
# SEIT 0.168.22 AUCH MIT RICHTIGEM TYP: sana_geheimzahl() und
# sana_geheimbool() liefern eine geheime Zahl und einen geheimen
# Wahrheitswert -- type() nennt sie "number" und "boolean", tostring
# gibt "GEHEIM", Verketten ist erlaubt. Erst damit läuft ein Geheimwert
# hinter einem type(x) == "number" in den Vergleich
# (Pruefung/geheimtyp_dry.lua).
# Durchreichen, Speichern und type() bleiben erlaubt. Die Attrappe und
# die Läufe selbst (stube.lua, *_dry.lua) dürfen die Marke ansehen --
# erkannt am Namen der Quelle.
#   SANA_GEHEIM_LOG=<Datei>  schreibt jeden Wurf mit Fundstelle mit,
#                            auch den, den ein pcall im Addon schluckt.
#   SANA_GEHEIM_AUS=1        schaltet die Prüfung ab.
#
# WAS DARAN BELEGT IST UND WAS NICHT. Belegt: der Wurf beim Indizieren
# mit einem Geheimwert (Blizzard_ScriptErrorsFrame.lua:103-104, "would
# trigger a Lua error when indexing 'seen' with a secret value"). Der
# Wurf bei Vergleich und Wahrheitstest ist die Arbeitsannahme dieses
# Projekts, im Spiel noch zu messen:
#   /run local _,_,_,_,_,_,_,n=UnitCastingInfo("target")print(issecretvalue(n),pcall(function()return n~=nil end))
# Was der Interpreter findet, ist in jedem Fall harmlos zu beheben:
# erst W.Lesbar, dann vergleichen.
#
# Das Ergebnis (lua5.1-geheim) wird nicht eingecheckt. lauf.sh nimmt es,
# wenn es da ist, und sagt es laut, wenn nicht.
set -e
HIER="$(cd "$(dirname "$0")" && pwd)"
BAU="${TMPDIR:-/tmp}/sana-geheimlua-$$"
rm -rf "$BAU"
git clone -q --depth 1 --branch 5.1.5 https://github.com/LuaDist/lua.git "$BAU"
cd "$BAU/src"
cp luaconf.h.orig luaconf.h
patch -s -p0 < "$HIER/geheim.patch"
gcc -O2 -w -DLUA_USE_POSIX -o "$HIER/lua5.1-geheim" \
    lapi.c lcode.c ldebug.c ldo.c ldump.c lfunc.c lgc.c llex.c lmem.c \
    lobject.c lopcodes.c lparser.c lstate.c lstring.c ltable.c ltm.c \
    lundump.c lvm.c lzio.c lauxlib.c lbaselib.c ldblib.c liolib.c \
    lmathlib.c loslib.c ltablib.c lstrlib.c loadlib.c linit.c lua.c -lm -ldl
rm -rf "$BAU"
"$HIER/lua5.1-geheim" -v
echo "gebaut: $HIER/lua5.1-geheim"
