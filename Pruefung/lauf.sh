#!/bin/sh
# Alles prüfen: erst die Syntax, dann die Trockenläufe.
# Aufruf aus dem Addon-Ordner oder mit SANA=<pfad>.
WURZEL="${SANA:-$(cd "$(dirname "$0")/.." && pwd)}"
cd "$(dirname "$0")"
fehler=0

SANA="$WURZEL" sh ./syntax.sh || fehler=$((fehler+1))

for f in *_dry.lua; do
    if ! SANA="$WURZEL" lua5.1 "$f"; then fehler=$((fehler+1)); fi
done
echo "---- $(ls *_dry.lua | wc -l) Durchlaeufe + Syntax, $fehler Fehlschlaege"
exit $fehler
