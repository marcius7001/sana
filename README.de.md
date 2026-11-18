# Sana

Heiler-Unitframes für World of Warcraft. Eigenes Addon, von Grund auf neu
geschrieben — Gruppenrahmen, Einzelrahmen, frei legbare Indikatoren,
Klickzauber.

*English version: [README.md](README.md)*

**Stand: in Entwicklung (0.x).** Einstellungen und Datenformat können sich
zwischen Versionen noch ändern.

## Zwei Clients, ein Quellbaum

Im Ordner liegen zwei TOC-Dateien, der Client wählt selbst:

| Datei | Interface | Flavor |
|---|---|---|
| `Sana.toc` | 120005 | `Mainline` (Midnight) |
| `Sana_Camelot.toc` | 16001 | `Camelot` (Forever) |

Beide tragen dieselbe Dateiliste; ein Trockenlauf prüft das. Entwickelt und
gespielt wird Sana auf dem Forever-Client.

## Installation

Den Ordner `Sana` nach `Interface/AddOns/` kopieren. Fremdbibliotheken sind
weder beigelegt noch nötig.

## Was es kann

- **Gruppenrahmen** mit eigenen Knöpfen, Sortierung nach Rollen, Vorschau von
  5 bis 40
- **Sechs Einzelrahmen**: Spieler, Ziel, Ziel des Ziels, Fokus, Begleiter — und
  das Ziel jedes Gruppenmitglieds
- **Bossrahmen**: bis zu fünf, an festen Plätzen, mit eigenem Template
- **Gruppenfenster**: Tanks und Gruppenbegleiter in eigenen Fenstern; jedes
  Gruppenfenster lässt sich für allein, 5er-Gruppe und Schlachtzug ein- und
  ausschalten und kann seinen Titel als Reiter zeigen
- **Eigene Fenster**: beliebig viele, jedes mit allen, Tanks, Heilern oder
  Schadensklassen und eigenem Template — etwa ein zweites, schlichtes Fenster
  nur zum Entfluchen. Ein Fenster lässt sich als Kopie aus jedem anderen
  Profil des Kontos holen
- **Designer** mit Indikatorenkatalog: Drag & Drop auf einer schwebenden
  Vorschau, Lupe 1× bis 4×, verstellbares Raster mit Einrasten, „Bündig
  ausrichten" per Knopfdruck, Templates je Unitframe
- **Indikatoren** für Gesundheitsleiste, Ressourcenleiste, Zauberleiste,
  Heilvorschau, Name, Statustext, Rolle, Anführer, Zielmarkierung,
  Bereitschaft, Bedrohung, Hervorhebung unter der Maus und für das eigene
  Ziel, Phase, Wiederbelebung, Beschwörung, PvP, Gruppennummer, Porträt flach
  und als bewegtes 3D-Modell
- **Auren** als Indikatoren: Buffs, Debuffs, bannbare Debuffs, defensive
  Cooldowns — über den `AuraContainer` des Clients, also auch im Kampf
- **Klickzauber** je Unitframe: Maustasten, Mausrad und Tastatur, mit
  Zauberrängen und wahlweise „Max. Rang" je Zuweisung
- **Reichweite**: abblenden, was außer Reichweite ist — mit eigener Zauberwahl
- **Bufftracker**: außerhalb des Kampfes zeigt eine kleine Liste, wem in der
  Gruppe einer der ausgewählten Dauerbuffs fehlt; ein Klick auf das Symbol
  gibt den Buff dem Nächsten, dem er fehlt
- **Lebendige Gruppenvorschau**: füllt die Gruppe mit erfundenen Mitgliedern,
  deren Leben sich bewegt, die Buffs, Fluch oder Gift bekommen, sterben und
  wiederkommen: das eigene Layout bei der Arbeit sehen, ohne Schlachtzug
- **Einstellungen je Unitframe**, mit lebendiger Vererbung zwischen ihnen
- **Profile je Charakter** — Einstellungen und Klickbelegung haben je ein
  eigenes — mit Import und Export als Text, dazu ein mitgeliefertes Preset.
  Profile wechseln ohne /reload
- **Profil nach Ort** — je Ort (Dungeon, Schlachtzug, Schlachtfeld, Arena,
  Szenario, offene Welt) ein Profil, das beim Betreten geladen wird.
  Experimentell: an denselben Orten Fenster anderer Addons ausblenden
- **Skalierung** für alle Unitframes gemeinsam und für jedes einzeln;
  globale Deckkraft, runde Ecken, Schlagschatten, mitgelieferte
  Balkentexturen
- **LibSharedMedia** (wahlweise): lädt ein anderes Addon die Bibliothek,
  stehen deren Schriften und Balkentexturen in Sanas Auswahl. Sie ist nicht
  eingebettet
- **Einstellungsfenster** mit der Seite „Erste Schritte", einem Hilfetext
  hinter fast jeder Beschriftung, „Auf Vorgabe zurück" je Einstellung und
  einer Farbenblind-Palette für Debuffarten
- **Deutsch, Englisch, Französisch, Spanisch und Russisch**, automatisch nach
  dem Client oder von Hand gewählt; die Spielbegriffe heißen wie im jeweiligen
  Client

## Befehle

`/sana` öffnet das Fenster. `/sana hilfe` listet alle Unterbefehle auf Deutsch,
`/sana help` auf Englisch; beide Wortsätze gehen immer. Jeder Bereich hat einen
Bericht, der sagt, was gerade gilt — etwa `/sana reichweite`,
`/sana deckkraft`, `/sana klick`.

## Prüfgerüst

Liegt im Repo unter `Pruefung/` und braucht Lua 5.1:

```sh
SANA=<pfad zum Addon-Ordner> sh Pruefung/lauf.sh     # Syntax + alle Trockenläufe
SANA=<pfad zum Addon-Ordner> sh Pruefung/syntax.sh   # nur luac -p und XML-Parse
```

Die Trockenläufe laden die **echten** Dateien in eine Attrappen-Umgebung
(`loadstring` + `setfenv`), es wird nichts mit Mustern herausgeschnitten.
Umgebungsvariablen stellen verschiedene Clients nach: `TOC`, `KARG=1` (keine
Blizzard-Vorlage), `KEINEAUREN=1`, `OHNEFONT=1`, `LEERFONT=1`, `LAUT=1`. Jede
Auslieferung fährt alle Varianten.

## Herkunft

Sana ist eine vollständig eigene Entwicklung und enthält **keinen fremden
Code**; ein Trockenlauf hält das fest. Wo im Quelltext und im Changelog vom
„Vorgänger" die Rede ist, ist ein früheres privates Addon-Projekt des Autors
gemeint: von dort stammen einzelne *Techniken*, in Sanas Begriffen neu gebaut.

## Versionsgeschichte

Ausführlich: [CHANGELOG.md](CHANGELOG.md). Kurz und auf Englisch:
[CHANGELOG.en.md](CHANGELOG.en.md).

## Dank

Die Kandidaten für die Reichweitenmessung (Zauber- und
Gegenstandskennungen) stammen aus
[LibRangeCheck-3.0](https://github.com/WeakAuras/LibRangeCheck-3.0)
(MIT, The WoWUIDev Community). Die Bibliothek selbst ist nicht eingebunden.

## Lizenz

GPL-3.0-or-later, siehe [LICENSE](LICENSE).
