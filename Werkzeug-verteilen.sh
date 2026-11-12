#!/bin/sh
# Sana aus dem Quellbaum in die Spiel-Ordner abgleichen.
#
# Es gibt nur EINEN Quellbaum: _classic_beta_\Interface\AddOns\Sana.
# Die anderen Ordner sind Kopien davon, keine zweiten Zweige -- beide
# TOC-Dateien liegen ohnehin nebeneinander, Midnight nimmt Sana.toc,
# Forever nimmt Sana_Camelot.toc.
#
# ZWEI ZIELE SEIT DEM FOREVER-RELEASE (4.11.2026): der Client ist
# seitdem ein eigener Ordner (_forever_) und nicht mehr die Beta
# (_classic_beta_). Der Quellbaum bleibt, wo er ist -- dort liegt die
# Versionsverwaltung, und ein Umzug waere ein eigener Vorgang.
#
# Aufruf ohne Argumente: Quelle und beide Vorgabeziele. Mit
# Argumenten: $1 ist die Quelle, alle weiteren sind Ziele.
#
# Nicht mitkopiert: .git und Pruefung -- das Spiel braucht weder die
# Versionsverwaltung noch die Trockenläufe.
Q="${1:-$HOME/mnt/_classic_beta_/Interface/AddOns/Sana}"
# Ein blosses "shift" BEENDET das Skript, wenn es nichts zu schieben
# gibt: dash meldet "can't shift that many" und steigt aus. Der Lauf
# OHNE Argumente -- also der normale -- war damit still folgenlos.
if [ "$#" -gt 0 ]; then shift; fi
if [ "$#" -gt 0 ]; then
    ZIELE="$*"
else
    ZIELE="$HOME/mnt/_retail_/Interface/AddOns/Sana $HOME/mnt/_forever_/Interface/AddOns/Sana"
fi

for Z in $ZIELE; do
    # EIN FEHLENDER ZIELORDNER IST KEIN FEHLER, SONDERN EIN HINWEIS:
    # wer einen Client nicht installiert hat, soll keinen Abbruch
    # bekommen -- aber auch nicht glauben, es sei abgeglichen worden.
    E="$(dirname "$Z")"
    if [ ! -d "$E" ]; then
        echo "uebersprungen (kein Ordner $E): $Z"
        continue
    fi
    mkdir -p "$Z"
    if command -v rsync >/dev/null 2>&1; then
        # --delete-excluded MUSS DAZU. Ohne es schuetzt --exclude die
        # betroffenen Dateien AUCH IM ZIEL: "Pruefung" ist dann nicht
        # "nicht mitkopieren", sondern "nicht anfassen". Am
        # Retail-Spiegel fiel das nie auf, weil dort nie welche lagen;
        # beim ersten Abgleich nach _forever_, wo das volle Paket
        # entpackt war, blieben 44 Dateien stehen und die Zahl am Ende
        # log. Genau dafuer steht sie da.
        rsync -a --delete --delete-excluded \
            --exclude ".git" --exclude "Pruefung" --exclude "*.sh" \
            --exclude "Werkzeug-*" --exclude ".gitignore" \
            --exclude "CHANGELOG.md" --exclude "CHANGELOG.en.md" --exclude "__pycache__" --exclude "*.py" --exclude "*.svg" \
            "$Q/" "$Z/"
    else
        # Ohne rsync: Ziel leeren und neu befüllen.
        find "$Z" -mindepth 1 -delete 2>/dev/null || true
        (cd "$Q" && find . -type f \
            -not -path "./.git/*" -not -path "./Pruefung/*" \
            -not -name "*.sh" -not -name "Werkzeug-*" \
            -not -path "./__pycache__/*" \
            -not -name ".gitignore" -not -name "CHANGELOG.md" -not -name "CHANGELOG.en.md" \
            | while read -r f; do
                mkdir -p "$Z/$(dirname "$f")"
                cp "$Q/$f" "$Z/$f"
            done)
    fi
    echo "abgeglichen: $(find "$Z" -type f | wc -l) Dateien -> $Z"
done
