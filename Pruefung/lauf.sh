#!/bin/sh
# Alles prüfen: erst die Syntax, dann die Trockenläufe.
# Aufruf aus dem Addon-Ordner oder mit SANA=<pfad>.
#
# DER INTERPRETER (0.168.5): geheimlua/lua5.1-geheim, wenn er gebaut
# ist -- Lua 5.1.5, das in Addon-Code wirft, sobald ein Geheimwert
# verglichen, auf wahr geprüft oder als Schlüssel benutzt wird
# (Begründung und Bau: geheimlua/bau.sh). Sonst das gewöhnliche lua5.1,
# und das wird LAUT gesagt: dann sieht kein Lauf diese Fehlerart.
# Jeder Wurf wird mitgeschrieben; steht am Ende etwas in der Liste, ist
# der Lauf rot -- auch wenn ein pcall im Addon den Wurf geschluckt hat.
WURZEL="${SANA:-$(cd "$(dirname "$0")/.." && pwd)}"
cd "$(dirname "$0")"
fehler=0

SANA="$WURZEL" sh ./syntax.sh || fehler=$((fehler+1))

# Die Mitschrift gibt es IMMER (0.168.6): auch die Fehlerschranke des
# Addons (Kern/Kampf.Getrennt) schreibt hinein -- ein dort abgefangener
# Wurf macht den Lauf rot, mit jedem Interpreter.
LUA="lua5.1"
WUERFE="${TMPDIR:-/tmp}/sana-geheim-$$.log"
rm -f "$WUERFE"
if [ -x ./geheimlua/lua5.1-geheim ] && [ -z "$SANA_GEHEIM_AUS" ]; then
    LUA="./geheimlua/lua5.1-geheim"
else
    echo "#### OHNE GEHEIMWERT-PRUEFUNG: geheimlua/lua5.1-geheim fehlt (sh geheimlua/bau.sh)"
fi

for f in *_dry.lua; do
    if ! SANA="$WURZEL" SANA_GEHEIM_LOG="$WUERFE" "$LUA" "$f"; then fehler=$((fehler+1)); fi
done

# Kern/Probe.lua ist keine Datei des Addons: unter dem Namen prüft
# geheimlauf_dry den Interpreter selbst -- diese Würfe sind gewollt.
if [ -n "$WUERFE" ] && [ -f "$WUERFE" ] && grep -qv "^Kern/Probe.lua:" "$WUERFE"; then
    echo "#### GEHEIMWERTE ANGEFASST ODER WURF HINTER DER FEHLERSCHRANKE:"
    grep -v "^Kern/Probe.lua:" "$WUERFE" | sort | uniq -c | sort -rn | head -40
    fehler=$((fehler+1))
fi
[ -n "$WUERFE" ] && rm -f "$WUERFE"

echo "---- $(ls *_dry.lua | wc -l) Durchlaeufe + Syntax, $fehler Fehlschlaege"
exit $fehler
