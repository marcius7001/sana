#!/bin/sh
# Sechs Welten: 2 TOC x (voll | KARG=1 | KEINEAUREN=1)
cd "$(dirname "$0")"
fehler=0
for toc in Sana.toc Sana_Camelot.toc; do
  for welt in "" "KARG=1" "KEINEAUREN=1"; do
    echo "===== $toc ${welt:-voll}"
    if ! env TOC="$toc" $welt sh ./lauf.sh >/tmp/w.log 2>&1; then
      fehler=$((fehler+1)); echo "ROT:"; grep -i "fehler\|FEHLER" /tmp/w.log | head -20
    else
      # Auch im grünen Fall zeigen, was laut gesagt wurde (0.168.22).
      grep "^####" /tmp/w.log
      tail -1 /tmp/w.log
    fi
  done
done
echo "#### $fehler Welten rot"
exit $fehler
