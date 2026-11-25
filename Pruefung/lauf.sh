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
elif [ -n "$SANA_GEHEIM_AUS" ]; then
    echo "#### OHNE GEHEIMWERT-PRUEFUNG: SANA_GEHEIM_AUS ist gesetzt"
else
    # ROT, NICHT NUR LAUT (0.168.22, zweite Revision, Prüfer 3, 3.4):
    # ohne den Interpreter sieht kein Lauf einen angefassten Geheimwert,
    # und "0 Fehlschlaege" hieße dann etwas anderes. Wer bewusst ohne
    # fahren will, setzt SANA_GEHEIM_AUS=1.
    echo "FEHLER: geheimlua/lua5.1-geheim fehlt -- sh geheimlua/bau.sh (oder SANA_GEHEIM_AUS=1)"
    fehler=$((fehler+1))
fi

# GESPERRTE HANDLUNGEN IM KAMPF (0.168.22): die Attrappe schreibt jede
# mit, auch die, die ein pcall schluckt (Stube.Verboten).
VERBOTEN="${TMPDIR:-/tmp}/sana-verboten-$$.log"
rm -f "$VERBOTEN"

# ZEITGRENZE JE LAUF (0.168.10, Revision 7.3.7): ein Lauf in einer
# Endlosschleife hielt bis dahin alles an, ohne dass etwas rot wurde.
# Der längste Lauf braucht unter einer Minute; SANA_ZEIT stellt um.
GRENZE=""
if command -v timeout >/dev/null 2>&1; then GRENZE="timeout ${SANA_ZEIT:-300}"; fi

for f in *_dry.lua; do
    SANA="$WURZEL" SANA_GEHEIM_LOG="$WUERFE" SANA_VERBOTEN="$VERBOTEN" $GRENZE "$LUA" "$f"
    aus=$?
    if [ "$aus" -eq 124 ]; then echo "FEHLER: $f laeuft laenger als ${SANA_ZEIT:-300} s -- abgebrochen"; fi
    if [ "$aus" -ne 0 ]; then fehler=$((fehler+1)); fi
done

# Kern/Probe.lua ist keine Datei des Addons: unter dem Namen prüft
# geheimlauf_dry den Interpreter selbst -- diese Würfe sind gewollt.
if [ -n "$WUERFE" ] && [ -f "$WUERFE" ] && grep -qv "^Kern/Probe.lua:" "$WUERFE"; then
    echo "#### GEHEIMWERTE ANGEFASST ODER WURF HINTER DER FEHLERSCHRANKE:"
    grep -v "^Kern/Probe.lua:" "$WUERFE" | sort | uniq -c | sort -rn | head -40
    fehler=$((fehler+1))
fi
[ -n "$WUERFE" ] && rm -f "$WUERFE"
if [ -s "$VERBOTEN" ]; then
    echo "#### GESPERRTE HANDLUNG IM KAMPF (FEHLER):"
    cut -f1,2 "$VERBOTEN" | sort | uniq -c | sort -rn | head -40
    fehler=$((fehler+1))
fi
rm -f "$VERBOTEN"

echo "---- $(ls *_dry.lua | wc -l) Durchlaeufe + Syntax, $fehler Fehlschlaege"
exit $fehler
