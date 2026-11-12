#!/bin/sh
# Syntaxprüfung über den ganzen Baum.
#
# Läuft dort, wo lua vorhanden ist (in der Windows-VM gibt es keines,
# also im Linux-Container). Geprüft wird:
#   *.lua  mit luac -p
#   *.xml  mit einem echten Parser, falls python3 da ist
WURZEL="${SANA:-$(cd "$(dirname "$0")/.." && pwd)}"
fehler=0

LUAC=""
for k in luac5.1 luac5.4 luac; do
    if command -v "$k" >/dev/null 2>&1; then LUAC="$k"; break; fi
done

if [ -z "$LUAC" ]; then
    echo "syntax: kein luac gefunden, Lua-Pruefung uebersprungen"
else
    n=0
    for f in $(find "$WURZEL" -name "*.lua" -not -path "*/.git/*" | sort); do
        n=$((n+1))
        if ! "$LUAC" -p "$f" 2>&1; then fehler=$((fehler+1)); fi
    done
    echo "syntax: $n Lua-Dateien mit $LUAC geprueft"
fi

if command -v python3 >/dev/null 2>&1; then
    m=0
    for f in $(find "$WURZEL" -name "*.xml" -not -path "*/.git/*" | sort); do
        m=$((m+1))
        if ! python3 -I -c "import xml.etree.ElementTree as E,sys; E.parse(sys.argv[1])" "$f"; then
            fehler=$((fehler+1))
        fi
    done
    echo "syntax: $m XML-Dateien geprueft"
else
    echo "syntax: kein python3, XML-Pruefung uebersprungen"
fi

if [ "$fehler" -eq 0 ]; then echo "syntax: alles gut"; else echo "syntax: $fehler Fehler"; fi
exit $fehler
