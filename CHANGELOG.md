# Sana — Changelog

Heilerrahmen für World of Warcraft. Ein Quellbaum, zwei Clients:
Midnight (`Sana.toc`, Interface 120005) und Forever
(`Sana_Camelot.toc`, Interface 16001).

Neueste Fassung unten.

---

## 0.1.0 — Durchstich

Der erste lauffähige Stand: Gruppenrahmen mit Lebensbalken und Namen,
und Klick-Zaubern. Mehr nicht — der Zweck war festzustellen, ob das
Fundament trägt.

### Was das Fundament ausmacht

| | |
|---|---|
| `Kern/Kennung` | Der Name an genau einer Stelle. Umbenennen heißt: diese Datei, die XML, die beiden TOC, der Ordner. |
| `Kern/Faehigkeiten` | Fragt den Client, statt aus der Version zu schließen — `C_EventUtils.IsEventValid` statt „Forever kennt keinen Fokus". |
| `Kern/Werte` | Die Schale um die Spiel-API. Kein roher Geheimwert geht nach innen. |
| `Kern/Pixel` | Pixelgenaue Größen, mit Rückfall für Clients ohne `PixelUtil`. |
| `Kern/Deckkraft` | Die **eine** Stelle, die Alpha besitzt: Quellen melden Wünsche an, der niedrigste gewinnt. |
| `Rahmen/Knopf` | Schmaler Knopf, der nur Zustand hält. Module hängen sich mit Anlegen/Auffrischen/Abschalten ein. |
| `Rahmen/Gruppe` | Einheitenliste und Auslegung — eigene Knöpfe statt `SecureGroupHeader`. |
| `Klick/Klickzauber` | Attribute statt sicherer Schnipsel. |

### Zwei Entscheidungen, die aus der API kamen

**Der Lebensbalken braucht keinen Trick.** `StatusBar:SetValue` darf
einen geheimen Wert bekommen — die Maschine rechnet die Füllung, Lua
sieht die Zahl nie. So steht es in Blizzards 12.0-Notizen.
`SetMinMaxValues`/`SetValue` haben dort auch ein Interpolationsargument
bekommen: glatte Balken ohne eigenen Takt.

**Klick-Zaubern ohne sichere Schnipsel.** Über `type1`/`spell1` samt
Vorsätzen (`shift-`, `ctrl-`, `alt-`), außerhalb des Kampfes gesetzt.
Damit braucht es weder `initialConfigFunction` noch einen
`SecureHandler` — und das auf der Forever-Beta gemeldete fehlende
`loadstring_untainted` kann nicht stören. Ein Trockenlauf prüft, dass im
ganzen Addon kein Schnipsel auftaucht.

### Prüfung

`Pruefung/` liegt **im Repo**, nicht in einer VM, die beim nächsten
Verbindungsabbruch weg ist. Die Trockenläufe laden die echten Dateien
*ganz* in eine Attrappen-Umgebung, statt Funktionen herauszuschneiden —
geprüft wird damit immer der wirkliche Stand.

Drei Läufe, sieben Gegenproben.

---

## 0.1.1 — Ein XML-Kommentar brach den Parser

In `Rahmen/Knopf.xml` stand in einem Kommentar ein doppelter
Bindestrich. **XML verbietet `--` innerhalb von `<!-- -->`.** Der Parser
brach bei Zeile 6 ab, die virtuelle Vorlage `SanaKnopfVorlage` wurde nie
angelegt, und `CreateFrame` meldete danach „Couldn't find inherited
node" — weit weg von der Ursache. In Lua ist genau dieser Bindestrich
ein Kommentarzeichen, darum rutscht er so leicht an die falsche Stelle.

Das Eigentliche war nicht der Tippfehler, sondern dass das Prüfgerüst
**XML gar nicht angesehen hatte**: drei Trockenläufe grün, und die Datei
lud nicht. Neuer Abschnitt in `gerippe_dry.lua`:

- doppelter Bindestrich in XML-Kommentaren
- unbeendete Kommentare (zählt Anfänge gegen Enden)
- ein echter Parse mit `python3`, wo vorhanden
- jede virtuelle Vorlage muss irgendwo auch benutzt werden

Die Gegenprobe baut den Bindestrich wieder ein, und der Parser meldet
„line 6, column 52" — dieselbe Stelle, die der Client genannt hatte.

---

## 0.2.0 — Verschieben, gespeicherte Position, Pixelrundung

### Verschieben ging nicht

Aus demselben Grund wie seinerzeit im Vorgänger: **die Unit-Knöpfe
füllen ihren Halter vollständig aus und nehmen die Maus entgegen.**
`EnableMouse` auf dem Halter erreicht den Zeiger nie — man klickt immer
auf einen Knopf.

Neu ist darum `Kern/Verschieben.lua`: ein Griff mit eigener Fläche,
höherer Ebene und Beschriftung, sichtbar nur im Verschiebemodus. Als
eigenes Stück, weil die Einheitenrahmen später denselben Griff brauchen
— statt derselben Falle ein zweites Mal.

`/sana frei` schaltet alle Griffe gemeinsam, `/sana zurueck` holt die
Rahmen in die Bildmitte.

### Die Position überlebt jetzt einen Neustart

`Kern/Speicher.lua`: `SanaDB` mit Vorgaben, aufgefüllt statt
überschrieben. Gespeichert wird nur, was eingestellt wurde.

### Ein echter Fehler in der Pixelrundung

Das Mindestmaß von einem Bildpunkt — gedacht, damit ein dünner Rand
nicht verschwindet — lag auch auf den **Versätzen**. Jedes negative y
wurde auf +0,53 nach oben geklemmt. Im Spiel wäre das nie aufgefallen,
weil dort `PixelUtil` greift und der Rückfall gar nicht läuft; der
Trockenlauf fährt genau diesen Rückfall und hat es gefunden.

Getrennt in `Runde` (Versatz, Vorzeichen bleibt) und `RundeGroesse`
(nie null). Eine Gegenprobe legt das Mindestmaß wieder auf die Versätze.

Fünf Gegenproben.

---

## 0.3.0 — Sieben Fehler aus einem unabhängigen Durchgang

Ein zweiter, nicht vorbelasteter Blick über den Quellcode. Sieben
Befunde, alle echt. Der wichtigste ist nicht einer der sieben, sondern
das Muster dahinter.

### Die Lücke: aufgeschobene Geometrie

Im Kampf sind auf einem geschützten Rahmen gesperrt: `SetAttribute`,
`RegisterUnitWatch`, `Show`/`Hide` — **und die Geometrie**:
`SetPoint`, `ClearAllPoints`, `SetSize`. Die ersten drei waren
abgesichert, die Geometrie nicht. Daraus entstanden drei der sieben
Befunde auf einmal:

- `Auslegen()` lief im Kampf in blockierte Aufrufe (bei 20 Knöpfen 60
  Meldungen in einem Durchgang)
- ein im Kampf entstandener Knopf bekam danach seine Einheit, aber nie
  einen Ankerpunkt — und blieb unsichtbar
- niemand rief nach dem Kampf die Anordnung nach

Vorher hatte jedes Stück seinen eigenen `PLAYER_REGEN_ENABLED`-Lauscher,
die Anordnung gar keinen. Jetzt gibt es **`Kern/Kampf.lua`**: eine
Stelle, die aufschiebt, mit Schlüssel gegen Mehrfachvormerkung, und
einem Lauscher für alle. `Knopf`, `Klickzauber` und `Gruppe` benutzen
sie.

### Die übrigen Befunde

**Ein Vergleich mit einem Geheimwert** (`Module/Namenstext.lua`).
`if name == nil then` — `UnitName` kann im Kampf geheim sein, und ein
Vergleich damit wirft. `name or ""` wäre ebenso falsch, das ist ein
Wahrheitstest. Jetzt wird gar nichts geprüft: `SetText` verträgt sowohl
den Geheimwert als auch `nil`. Dass die Schale `S.kern.werte` in der
Datei importiert, aber nirgends benutzt wurde, war der Beleg, dass es
ein Versehen war.

**Im Kampf angelegte Knöpfe blieben tot.** Der Klick-Modul-Rückruf
erkannte den Kampf, merkte aber nichts vor — der Knopf hatte bis zum
nächsten Neuladen kein `type1`, Klicks darauf bewirkten nichts.

**Jeder Klick löste zweimal aus.** `RegisterForClicks("AnyUp",
"AnyDown")` lässt den geschützten `OnClick` zweimal je Klick laufen: ein
Rechtsklick öffnete das Einheitenmenü beim Drücken und schloss es beim
Loslassen. Jetzt nur `"AnyDown"`.

**Der Halter behielt die Größe der größten Gruppe.** Überzählige Knöpfe
werden absichtlich nicht gelöscht (ein geschützter Rahmen lässt sich
nicht wegwerfen), zählten aber weiter für die Ausdehnung. Nach einem
25er-Schlachtzug überdeckte der Verschiebegriff den halben Bildschirm.
Gerechnet wird jetzt über die Knöpfe, die wirklich eine Einheit tragen.

**Die Vorgabe der Anordnung stand auf dem Kopf.** `spalten = 1` bei
`senkrecht = true` ergab einen waagerechten Streifen. Die Rechnung war
richtig, der Name irreführend: das Feld heißt jetzt `jeBlock` (wie viele
Knöpfe in einen Block gehen) und steht auf 5 — eine Spalte je Gruppe.

**Einheitenereignisse liefen über alle Knöpfe.** `UNIT_HEALTH` feuert
für jede Einheit in Sichtweite; in einer Stadt sind das Hunderte je
Sekunde, und jedes lief über die ganze Knopfliste. Jetzt gibt es eine
Zuordnung `einheit → knopf`, die beim Zuweisen und Leeren gepflegt wird.

Dazu Kleinigkeiten: der Verschiebegriff merkt sich den ganzen Anker
statt nur den eigenen Punkt (für Rahmen, die nicht CENTER an CENTER
hängen), `Aufbauen` lief beim Anmelden doppelt, und zwei ungenutzte
Verweise sind raus.

### Prüfung

Neuer Abschnitt 8 in `rahmen_dry.lua` — ein Punkt je Befund, jeder mit
Gegenprobe. Dazu Abschnitt 3b in `kern_dry.lua` für die gemeinsame
Kampfstelle: sofort ausführen ohne Kampf, aufschieben im Kampf,
derselbe Schlüssel nur einmal nachholen, Nachholen während des Kampfes
verweigern.

`Pruefung/syntax.sh` prüft jetzt den ganzen Baum (`luac -p` über alle
Lua-Dateien, echter XML-Parse) und läuft als erster Schritt in
`Pruefung/lauf.sh` mit.

Sieben Gegenproben.

---

## 0.3.1 — Der Name war hinter dem Lebensbalken

Der Namenstext war gesetzt, aber nicht zu sehen. Grund: **ein
`StatusBar` ist ein eigener Rahmen, kein Zeichenlayer.** Er wird damit
über allem gezeichnet, was auf derselben Fläche liegt — auch über einem
`FontString` im Layer `OVERLAY`. Der Lebensbalken entsteht vor dem
Namen und deckte ihn zu.

Keine Ausnahme für den Namen, sondern die Schichtung, die ohnehin
gebraucht wird. Jeder Knopf hat jetzt zwei Ebenen:

| | |
|---|---|
| `knopf.flaeche` | Balken: Leben, Ressourcen, Schilde — alles, was die Breite füllt |
| `knopf.ueber` | Texte und Symbole: Name, Stufe, Statussymbole |

Das trifft später jedes Textelement genauso, darum gleich als Struktur
statt als Einzelfall.

Zwei Gegenproben: den Namen zurück auf die Balkenfläche legen, und die
obere Ebene nicht höher setzen als die Balkenfläche.

---

## 0.4.0 — Aussehen, Ressourcen, Auren, Einzelrahmen, Oberfläche

Der große Schritt. Fünf neue Bausteine, dazu drei Berichtigungen an
Vorhandenem. Vorher lief Recherche in Blizzards Quelltext beider
Clients — zwei Befunde haben den Umfang verändert, nicht nur
erweitert.

### Was sich am Umfang geändert hat

**Auren sind im Kampf nicht mehr lesbar.** Nicht geheim — die
Lese-Funktionen *werfen*. Seit 12.1 trägt jede Funktion, die über
Index, Platz oder Instanzkennung an Auren kommt, das Prädikat
`RequiresUnitAuraAccess` mit `FailureMode = "Error"`; `AuraData` ist
„always fully secret"; `UNIT_AURA` liefert eine voll geheime Nutzlast,
und Aurenvektoren lassen sich nicht durchlaufen. Blizzards Antwort ist
der `AuraContainer`, und er ist der **einzige** Weg:
`SecureAuraHeaderTemplate` ist auf Mainline entfernt.

Daraus folgt eine Streichung: **„bestimmter Schwächungszauber nach
Zauberkennung auf einem Gruppenmitglied" ist nicht baubar.** Blizzards
`CanApplyIdentityCandidateFilters` verweigert Kennungsfilter für
schädliche Auren auf unterstützbaren Einheiten, mit der ausdrücklichen
Begründung, dass sonst „Move now!"-Anzeigen möglich wären. Und die
Falle dahinter: `DoesAuraPassCandidateFilters` weist dann **alles** ab,
statt ungefiltert durchzulassen — eine Gruppe mit `includeSpellIDs`
bleibt dort leer. Die Prüfung hat keine Kampf-Wache, sie gilt immer.
Das Vorbild konnte das in 12.0 noch; in 12.1 kann es niemand.

Ersatz, und für einen Heiler sogar der bessere: `includeDispelTypes`,
`processedAuraType = Dispel` (Blizzards eigene Einordnung „schädlich
und `isRaid` und entfernbar"), dazu die Filtermarken `RAID`,
`DISPELLABLE`, `RAID_PLAYER_DISPELLABLE`, `CROWD_CONTROL`. Diese
Filter sind **nicht** beschränkt.

**Bei Ressourcen ist die Lage umgekehrt zur Erwartung.** Blizzard hat
in der Beta gelockert: Primärressourcen (Mana, Wut, Energie, Fokus,
Runenmacht …) sind geheim, **Sekundärressourcen nicht** (Combopunkte,
Runen, Seelensplitter, Heilige Kraft, Chi, Arkane Ladungen, Essenz).
`UnitPowerType` und `PowerBarColor` sind nie geheim — die
Ressourcenfarbe braucht also **keine Kurve**. Geprüft wird trotzdem
zur Laufzeit, über `C_Secrets.GetPowerTypeSecrecy`: die Notiz ist aus
der Beta, der Client ist die Wahrheit.

### Kern/Aussehen.lua — runde Ecken

Es gibt im Spiel **keine** Vorlage und **keinen** Atlas für
abgerundete Ecken; die Suche nach „rounded" im Atlas-Dump ist leer.
`SetTextureSliceMargins` existiert auf beiden Clients, aber es fehlt
die passende Einzeldatei mit neutralem dünnem Rundrahmen, und Blizzard
ruft es selbst nirgends auf.

Also selbst gemalt: eine Kreistextur (`common-mask-circle`, in beiden
Clients mit gleicher Dateikennung) per `SetTexCoord` in vier Quadranten
geschnitten, dazwischen reine Farbflächen aus `SetColorTexture` — das
braucht gar keine Datei. Der 1-Pixel-Rand entsteht aus zwei
gestapelten Formen: außen Randfarbe, innen um die Dicke eingerückt.
Der Radius bleibt bei jeder Rahmengröße gleich; eine gestreckte Maske
hätte aus 300×60 ein Oval gemacht.

Ein Befund beim Bauen, der nicht in der Planung stand: **ein gefüllter
Kreisquadrant taugt nicht, um die spitze Ecke eines StatusBar zu
verdecken.** Gebraucht wird die Gegenform — „Quadrat minus Kreis" —
und die gibt es als Textur nicht. Masken multiplizieren, lassen sich
also nicht invertieren. `A.Ecken` deckt den Winkel darum mit einer
Treppe aus Farbflächen ab, eine Stufe je Bildpunkt Radius, mit dem
ungünstigsten Punkt der Stufe gerechnet.

### Module/Lebensbalken.lua — drei Berichtigungen

1. **`SetValue(wert, 0.2)` war falsch.** Das zweite Argument ist
   `Enum.StatusBarInterpolation`, keine Dauer. 0.2 ist kein gültiger
   Enumwert — der Balken lief hart statt zu gleiten. Richtig ist
   `ExponentialEaseOut`.
2. **Die Farbe kommt aus der Klasse, nicht aus dem Lebenswert.** Das
   ist kein Geschmack: `UnitHealthPercent` trägt `SecretReturns = true`,
   ist also *immer* geheim, und eine Farbkurve darauf gibt ein
   Farbobjekt zurück, das sich in getaintetem Code nicht auspacken
   lässt — `GetRGB` auf einem Geheimwert ist ein indizierter Zugriff
   und wirft.
3. **Der Farbverlauf nach Lebensanteil steht als Schalter da, aber
   aus.** Grund: der Wertebereich von `UnitHealthPercent` ist nicht
   belegt. Blizzards Doku sagt nur „percentage value"; dass
   `CurveConstants.ScaleTo100` als „[0,1] → [0,100]" existiert,
   spricht für 0 bis 1, beweist es nicht. Statt zu raten sagt
   `/sana leben`, ob der Weg auf *diesem* Client trägt — erst danach
   wird er Vorgabe. Der eingebaute Weg umgeht das Auspacken ganz: drei
   Zahlenkurven, je eine für Rot, Grün, Blau, deren geheime Ergebnisse
   direkt in `SetVertexColor` gehen. Nichts wird gelesen.

### Module/Ressourcenbalken.lua

Primärbalken je Knopf, Farbe aus `UnitPowerType` + `PowerBarColor`
(Essenz hat dort keinen Eintrag und bekommt eine eigene Farbe).
Klassenressourcenleiste nur auf Einzelrahmen und nur für den Spieler —
auf einem Gruppenknopf wäre sie sinnlos und teuer.

Diskrete Punkte ohne einen einzigen Vergleich in Lua: je Punkt ein
StatusBar mit `SetMinMaxValues(i-1, i)`, einmal gesetzt, dann derselbe
rohe Wert hinein. Die Maschine klemmt auf 0 oder 1.

Zwei Fallen, beide eingeplant: **`RUNE_POWER_UPDATE` hat
`SecretPayloads`** — die Nutzlast wird nicht angesehen, das Ereignis
ist nur Anstoß, danach werden alle sechs Runen über
`GetRuneCooldown` neu abgefragt. Und das globale `GetSpecialization`
ist **entfernt**; nur `C_SpecializationInfo.GetSpecialization`.

`UnitPowerMax("player", typ) > 0` ist der belegte Test „hat diese
Klasse diese Ressource" — und zugleich die richtige Verzweigung für
beide Clients: auf Forever sind Blizzards Klassenressourcen-Anzeigen
per `[ExcludeLoadGameType camelot]` ausgeschlossen, die APIs melden
dort eine nicht-geheime 0.

### Module/Auren.lua

Ein `AuraContainer` je Knopf. Dass Sana **keinen** SecureGroupHeader
benutzt, zahlt sich hier aus: die Knöpfe entstehen ohnehin außerhalb
des Kampfes, der Behälter darf also ganz gewöhnlich im Anlegen
entstehen — einen Behälter im Kampf zu erzeugen ist ein Lua-Fehler.
Trotzdem durch `S.kern.kampf` abgesichert.

Drei Anzeigen: ein **Platz** `entfernbar` (nur ein Platz ist selbst
verankerbar — bei einem Heiler muss das Entfernbare immer an derselben
Stelle liegen), eine Gruppe `eigene` für HoTs und Schilde (hier sind
Kennungsfilter erlaubt) und eine Gruppe `schwaechung`, die
**grundsätzlich kein** `includeSpellIDs` bekommt.

Kein eigener `UNIT_AURA`-Lauscher: der Behälter meldet sich selbst an.
Keine Skripte, keine Hooks, keine Ereignisanmeldung auf den
Aurenknöpfen — alles verbotene Aspekte. Kein `SetSize` und kein
`SetAllPoints` auf dem Behälter: er bemisst sich nach seinem Inhalt.

### Rahmen/Einheit.lua

Fünf Einzelrahmen (Spieler, Ziel, Ziel des Ziels, Fokus, Begleiter),
jeder einzeln schaltbar, mit eigener Größe und eigener gespeicherter
Position. Halter an `UIParent`, Knopf am Halter — **nie umgekehrt**:
ein `SetText(geheimerWert)` macht die Anker eines Rahmens und aller
daran hängenden geheim, und `Module/Namenstext.lua` tut genau das.

Blizzards Rahmen gehen über Zustandstreiber weg, nicht über `Hide()`:
`RegisterStateDriver(f, "visibility", "hide")` plus Umparken plus
`hooksecurefunc` auf `SetParent`, das das Zurücksetzen wieder einfängt.
Jeder Rahmenname wird einzeln in `_G` nachgesehen — auf dem einen
Client fehlt, was der andere hat.

Die Anfangsanordnung legt die fünf **nicht** übereinander. `/sana
zurueck` stellt erst alle Griffe in die Mitte und trägt dann die
Einzelrahmen nach; dafür hat `Kern/Verschieben.lua` jetzt ein
Nachtrag-Register, damit der Kern die Rahmenmodule nicht kennen muss.

### Oberflaeche — Settings als Eingangstür, eigenes Fenster als Werkstatt

Blizzards `Settings` ist auf beiden Clients API-gleich und bringt drei
Dinge umsonst: den Ort, an dem Nutzer zuerst suchen, die Suche des
Panels und die Standardtaste. Es hat aber **kein Textfeld** (die
einzige EditBox im ganzen Settings-Ordner ist das Suchfeld des Panels),
keine Reiter, kein Ziehen und Ablegen, keine freie Anordnung, keine
Vorschau und genau drei Werttypen. Ein Heileraddon passt dort nicht
hinein.

Also beides: eine kleine Kategorie mit zwei Schaltern und einem Knopf,
der das eigene Fenster öffnet — der Knopf über
`CreateSettingsButtonInitializer`, das auf beiden Clients existiert
(Falle: sein `assert(addSearchTags ~= nil)` verbietet `nil`). Und
daneben ein eigenes Fenster mit Reitern „Gruppe", „Aussehen",
„Anordnen", einem Baukasten aus Regler, Haken, Farbfeld, Knopf und
Liste, und einem Rückfall für **jede** Blizzard-Vorlage: fehlt sie,
geht das Fenster trotzdem auf.

`UIDropDownMenu` ist nicht benutzt — es ist ersatzlos veraltet,
Blizzard hat ausdrücklich keine Shims geliefert. Auswahllisten laufen
über `DropdownButton` + `WowStyle1DropdownTemplate`.

Das Fenster wird träge gebaut, zweifach: der Rahmen beim ersten
Öffnen, jeder Reiterinhalt bei der ersten Wahl.

### Berichte statt Vermutungen

Für jede Stelle, an der Blizzard seit 12.0 etwas geheim gemacht oder
weggenommen hat, gibt es einen Unterbefehl. Dann muss niemand raten,
was auf *diesem* Client gilt:

| | |
|---|---|
| `/sana` | Fenster auf und zu |
| `/sana leben` | Interpolation, Klassenfarbe, ob der Kurvenweg trägt |
| `/sana ressourcen` | welche Typen der Spieler hat, welche geheim sind |
| `/sana auren` | ob Behälter gehen, ob Auren gerade geheim sind |
| `/sana einheiten` | welcher Rahmen an ist, welcher Blizzard-Rahmen gefunden wurde |
| `/sana kann` | wie bisher, jetzt mit `rundeEcken` |
| `/sana blizz` | Blizzards Einstellungen |

### Prüfung

`Pruefung/stube.lua` ist erheblich ausgebaut: `Enum`, `C_Secrets`,
`C_CurveUtil`, `C_Texture`, `C_RestrictedActions`, `AuraUtil`,
`PowerBarColor`, `RAID_CLASS_COLORS`, Zustandstreiber, `Settings` und
eine `AuraContainer`-Attrappe, die **wirft**, wo der echte wirft (im
Kampf angelegt, `SetSize`, `SetAllPoints`, `SetUnit(nil)`).

Zwei Dinge daran waren selbst ein Befund. Erstens: die Attrappe gab
für **jedes** unbekannte Feld eine Funktion zurück — damit war
`f.TitleText` nie `nil`, der Rückfall im Addon lief nie, und geprüft
wurde der seltenere Fall. Jetzt entscheidet eine Verbenliste zwischen
Methode und Feld, und bekannte Vorlagen bringen ihre Kinder mit.
Zweitens: `keineVorlagen` muss Sanas **eigene** XML-Vorlage
durchlassen — die fällt nicht weg, nur weil der Client älter ist.

Neu: `Pruefung/voll_dry.lua`. Die Dateiliste kommt aus `Sana.toc`,
nicht aus einer Abschrift — damit prüft der Lauf zugleich, dass die
Ladereihenfolge trägt. Drei Welten: ein gewöhnlicher Client, ein
karger (keine Blizzard-Vorlagen, keine Aurenbehälter, kein `Settings`,
kein Atlas, keine Zahlenkurve) und einer, der von der ersten Sekunde
an im Kampf ist.

Sechs Gegenproben, alle schlagen an: Interpolation wieder als
Sekunden, Aurenbehälter ohne Kampfaufschub, Klassenfarbe abgeschaltet,
Nachtrag nach dem Zurücksetzen entfernt, Einzelrahmen alle in die
Mitte, `SetSize` auf dem Aurenbehälter, Punkteleiste auf einem
Gruppenknopf.

### Was ungemessen bleibt

Im Spiel geprüft ist davon noch nichts. Die drei Fragen, die nur der
Client beantwortet:

1. Ob `common-mask-circle` die Kreisscheibe randlos füllt. Hat die
   Datei Polster, sitzen die Ecken nach innen versetzt — eine Zeile
   `SetTexCoord`.
2. Der Wertebereich von `UnitHealthPercent`. `/sana leben` sagt, ob
   der Kurvenweg trägt; der Bereich selbst zeigt sich erst am Balken.
3. Ob `/sana auren` im Kampf `ShouldAurasBeSecret = true` und draußen
   `false` meldet — und ob die drei Anzeigen dann wirklich etwas
   zeigen.

---

## 0.4.1 — Runde Ecken richtig, und zwei eigene Fehler

Zwei Sachen aus 0.4.0 waren falsch, beide meine, nicht die des Clients.

### Die Ecken waren gestuft

0.4.0 hat die Ecken aus vier Kreisquadranten und einer **Treppe aus
Farbflächen** gebaut — weil es im Spiel keine Gegenform („Quadrat minus
Kreis") als Textur gibt und ein *gefüllter* Kreisquadrant eine spitze
Ecke nicht verdecken kann. Technisch richtig, optisch gestuft.

Der Fehler lag eine Ebene höher: **die Gegenform braucht man gar
nicht.** Eine Maske schneidet die Textur selbst zu, kantengeglättet.
Was 0.4.0 dafür fehlte, war ein Beleg, dass `SetTextureSliceMargins`
auf einer `MaskTexture` wirkt — Blizzards Doku sagt dazu nichts, und
die Recherche hatte es ausdrücklich als „nicht belegt" markiert.

Den Beleg liefert der **Vorgänger**: dort läuft genau das seit f1.2.0,
auf demselben Client. Das ist die Regel
„im Zweifelsfall den Code eines nachweislich laufenden Addons
analysieren statt zu raten" — angewandt auf unsere eigene Arbeit.

Das Verfahren, jetzt in `Kern/Aussehen.lua`:

```lua
maske:SetTexture(datei, "CLAMP", "CLAMP")
maske:SetTextureSliceMargins(r, r, r, r)
maske:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
```

Der Client zeichnet eine Eckzelle so viele UI-Einheiten groß, wie der
Rand in **Texeln** angibt. Darum gibt es eine Datei je Radius: die
Ecken behalten ihre Form bei jeder Rahmengröße, gedehnt werden nur
Kanten und Mitte. Eine einzelne gestreckte Maske macht aus 300×60 ein
Oval — das war der Grund, sie in 0.4.0 auszuschließen.

Der 1-Pixel-Rand entsteht aus **zwei Masken auf derselben Textur**.
Masken multiplizieren, der Schnitt bleibt stehen: innerhalb der
Außenform **und** außerhalb des Lochs — ein Ring. Dass Masken sich
nicht vereinigen lassen, stand schon in 0.4.0 als Einschränkung da;
dass sich genau daraus der Ring ergibt, war der blinde Fleck.

Neu: `Media/Rund/` mit `RundNN.tga` und `LochNN.tga` für Radius 0 bis
16, erzeugt von `Media/Rund/Grafiken_erzeugen.py` — Sanas eigenes
Skript, achtfach überabgetastet für glatte Kanten. Kein fremdes
Material, kein fremder Code.

Dazu `Module/Grund.lua`: jeder Knopf bekommt eine runde
Hintergrundfläche mit Rand, eine Ebene unter sich. Sichtbar wird sie
dort, wo der Lebensbalken nicht deckt — in den vier Ecken, die dessen
Maske freistellt.

`A.Ecken` ist ersatzlos weg, an seine Stelle tritt
`A.Maske(eltern, radius)`. Die Maske liegt auf der **ganzen** Fläche,
nicht auf der Füllung: damit ist das linke Ende rund und das rechte
Ende eines halb gefüllten Balkens gerade.

### Der Farbverlauf war nie kaputt — ich habe ihn abgeschaltet

`/sana leben` meldete „Kurvenweg trägt: nein", obwohl `C_CurveUtil`
und `UnitHealthPercent` beide da sind. Der Grund steht in Blizzards
eigener Doku: `LuaCurveObject:SetType` und `:AddPoint` haben **keinen
Returns-Block** — sie geben nichts zurück.

`W.Ruf` wirft „hat geworfen" und „hat nichts zurückgegeben" in
denselben Topf. Mein Code las das `nil` als Fehlschlag und stieg nach
dem **ersten gelungenen** Aufruf aus.

Neu in `Kern/Werte.lua`: **`W.Gelingt(fn, ...)`** — fragt nur, ob der
Aufruf durchlief, und verliert den Rückgabewert absichtlich. Das war
eine fehlende Grundfunktion, nicht ein Einzelfall.

Und die Prüfung hat das nicht gefunden, weil **die Attrappe höflicher
war als der Client**: `Stube.Kurve` gab brav `self` zurück. Eine
Attrappe, die mehr liefert als das Echte, lässt genau den Code
bestehen, der im Spiel durchfällt. Jetzt geben die Kurvensetter
nichts zurück, und die Gegenprobe („wieder mit `W.Ruf` prüfen")
schlägt an.

Dazu `aussehen.prozentSkala` (1 oder 100): welchen Bereich
`UnitHealthPercent` liefert, ist weiterhin nicht belegt. Bleibt der
Balken mit Verlauf immer grün, liefert dieser Client 0 bis 100 — dann
ist es ein Wert in der Einstellung, keine Codeänderung. `/sana leben`
nennt Skala und Grund.

### Was im Spiel gemessen wurde

`/sana auren` auf dem laufenden Client: Behälter möglich, sechs Knöpfe
mit Behälter, Verarbeitungsrichtlinie greift, alle vier
Filterzeichenketten gültig, alle drei Anzeigen stehen. Die
Umstellung auf `AuraContainer` trägt.

`/sana ressourcen`: Mana (0) und Wahnsinn (13) — beide Primär — Wert
geheim, Max nicht geheim. Genau das, was die Recherche gesagt hat.

### Prüfung

`/sana rund` neu. `voll_dry.lua` prüft jetzt auch: Slice-Rand folgt
dem Radius (bei einem **anderen** Radius als dem ersten, sonst fällt
eine fest verdrahtete Zahl nicht auf), Maskendatei folgt dem Radius,
Radius wird nach oben und unten geklemmt, keine Maske doppelt
angehängt (die Attrappe zählt den **Versuch** mit, bevor sie wirft —
ein `pcall` darum herum schluckt ihn sonst spurlos), Ring trägt zwei
Masken und Fläche eine, Verlustfläche ist maskiert, Grund liegt unter
dem Knopf und folgt der Einstellung.

Acht Gegenproben, alle schlagen an.

---

## 0.5.0 — Vorlagen, Indikatoren, Framedesigner

Die zwei Stücke aus dem ursprünglichen Auftrag, die noch fehlten.
Reihenfolge mit Absicht: der Designer ist die Oberfläche für das, was
das Indikatorsystem möglich macht, und das Indikatorsystem braucht die
Vorlage als Speicher. Also von unten nach oben.

Zwei Entscheidungen des Nutzers haben den Zuschnitt bestimmt:
**genau zwei Vorlagen** (Einheitenrahmen, Gruppenrahmen) — keine je
Gruppengröße, keine frei benannten — und als erste Indikatoren die
**frei belegbaren**. Die eingebauten (Rolle, Anführer, Schild, Aggro)
werden später Instanzen desselben Systems; sie bekommen keinen
Sonderweg.

### Kern/Vorlage.lua

Eine Vorlage trägt die Rahmenmaße und eine Liste von
Indikatordefinitionen. `V.Setzen` prüft jeden Wert gegen `V.FELDER` —
die Vorlage ist die Stelle, an der Nutzereingaben geprüft werden, nicht
die Oberfläche. Eine belegte Kennung wird eindeutig gemacht
(„text", „text2"), nicht abgewiesen; ein Designer, der mit einer
Fehlermeldung antwortet, ist ein schlechter Designer.

Zwei Dinge, die aus früheren Fehlern dieses Projekts stammen:

`V.Entfernen` benutzt `table.remove`, nie `liste[i] = nil`. **Ein Loch
bricht jedes `ipairs` darüber still mittendrin ab** — genau das ist hier
schon einmal passiert. Beim Laden läuft zusätzlich eine Funktion über
beide Listen und schiebt sie zusammen: in SanaDB kann nach einem
Absturz alles stehen.

Die Vorgaben stehen **nicht** in `Kern/Speicher.lua`, und das ist
begründet: `Sp.Auffuellen` ergänzt Fehlendes rekursiv, bei einer Liste
also Eintrag für Eintrag. Stünden die Vorgabe-Indikatoren dort, bekäme
jeder, der seine Indikatoren gelöscht hat, sie beim nächsten Laden
zurück. `Auffuellen` kann „nur beim ersten Mal" nicht ausdrücken — ein
Merker `eingerichtet` je Vorlage kann es.

### Rahmen/Indikator.lua und Module/Indikatoren.lua

Vier Arten (`text`, `symbol`, `kasten`, `rahmen`), fünf Quellen
(`fest`, `name`, `leben`, `kraft`, `klasse`). Regionen werden nie
weggeworfen — WoW kann FontStrings und Texturen nicht löschen —,
sondern in einen Vorrat zurückgegeben und wiederverwendet.

Geheimwerte: `UnitName` geht ungeprüft in `SetText`, Leben und Kraft
über `SetFormattedText("%s", …)`. Dass letzteres Geheimwerte annimmt,
ist in Blizzards Doku nachgelesen und nicht angenommen:
`SecretArguments = "AllowedWhenTainted"`, Aspekt `Text`. `"%s"` statt
`"%d"`, damit die Umwandlung keine Annahme über Ganzzahligkeit trifft.
`UnitClassBase` geht erst durch `W.Lesbar` — ein Geheimwert als
Tabellenschlüssel wirft.

Die Lauscher für `UNIT_HEALTH`, `UNIT_POWER_UPDATE` und
`UNIT_NAME_UPDATE` werden **nur angemeldet, wenn wirklich ein
Indikator dieser Quelle in einer Vorlage steht**, und beim
Vorlagenwechsel neu entschieden. `UNIT_HEALTH` feuert für jede Einheit
in Sichtweite; ein Lauscher für nichts ist teuer.

### Oberflaeche/Designer.lua

Ein Reiter im vorhandenen Fenster: Vorlagenwahl, Vorschau, Liste,
Eigenschaften. Jeder Indikator ist in der Vorschau mit der Maus zu
fassen; beim Loslassen wird aus der Lage der nächstgelegene der neun
Ankerpunkte und der Versatz dazu gerechnet.

**Gezogen wird auf einer Attrappe, nicht auf echten Rahmen.** Das ist
keine Bequemlichkeit: ein `SetText(geheimerWert)` macht die Anker eines
Rahmens und aller daran hängenden geheim, die Ankerkette abwärts — und
`UnitName` darf geheim sein. Auf einem echten Knopf lieferten
`GetLeft()` und `GetPoint()` danach Geheimwerte und die Versatzrechnung
kippt. Die Vorschau zeigt darum ausschließlich feste Beispielwerte und
fasst nie eine Einheit an. Nebeneffekt: sie ist ungeschützt, also ist
Ziehen auch im Kampf erlaubt.

Gerechnet wird aus `GetLeft/GetBottom/GetWidth/GetHeight`, nie aus
`GetPoint` — dort steht nach einem Zug der Punkt des Ziehens, nicht der
gesuchte. Zu jedem der neun Anker gehört derselbe benannte Punkt auf
beiden Rechtecken; der Versatz ist genau ihre Differenz, bester Anker
der mit dem kürzesten Abstand.

### Maße: eine Quelle, zwei Vorlagen, fünf Zuschnitte

Die Knopfmaße kommen jetzt aus der Vorlage, die Anordnung
(`jeBlock`, Abstände, senkrecht) bleibt bei der Gruppe — sie gehört
nicht zu einem Knopf. `breite`/`hoehe` sind aus `Kern/Speicher.lua`
**entfernt**: lägen sie an zwei Stellen, gewänne beim nächsten Umbau
still die falsche.

Mit genau einer Vorlage „einheit" bekämen alle fünf Einzelrahmen die
Größe des Spielerrahmens. Dagegen steht ein **Faktor je Rahmen**
(`mass`): Ziel des Ziels, Fokus und Begleiter behalten ihren kleineren
Zuschnitt, und es bleibt bei zwei Vorlagen.

### Prüfung

Neu: `Pruefung/designer_dry.lua`. Die Welt setzt `UnitName` und
`UnitHealth` von Anfang an auf „GEHEIM" — steht danach ein
Beispielwert in der Vorschau, hat sie die Einheit nicht angefasst. Und
der Zug wird über die **echten Skripte** des Greifrahmens gefahren:
abgelegt an der rechten unteren Ecke, erwartet `BOTTOMRIGHT` mit
Versatz 0/0.

Die Stube hat dafür drei Dinge dazubekommen, und zwei davon waren
echte Lücken:

1. **`SetPoint` rechnet jetzt.** Vorher schrieb es nur mit, `GetLeft`
   lieferte immer 0 — die Versatzrechnung wäre nicht nachzurechnen
   gewesen, also genau der Teil, der im Spiel am teuersten zu messen
   ist.
2. **Das Reitersystem ruft seinen Rückruf.** Der echte
   `TabSystemMixin:SetTab` tut das ohne Prüfung, und daran hängt, dass
   ein Reiterinhalt überhaupt gebaut wird. Die Attrappe verschluckte
   ihn — der Designer-Reiter blieb leer und die Prüfung grün.
3. `SetFormattedText` und `UnregisterEvent` fehlten ganz. Ohne das
   erste landet jeder Leben- und Kraftindikator beim Mitschreiber und
   setzt keinen Text; ohne das zweite ist Abmelden nicht prüfbar.

Das ist jetzt das dritte Mal, dass eine zu nachgiebige Attrappe einen
Fehler versteckt hat. Die Regel daraus: **eine Attrappe, die mehr kann
oder mehr liefert als das Echte, prüft nichts.**

Zehn Gegenproben, alle schlagen an.

### Offene Schuld

`Oberflaeche/Fenster.lua` gibt seinen Bausteinen kein Auffrischen mit
und hält seine Helfer lokal. Der Designer musste deshalb sechs Helfer
kopieren, sich ein Textfeld selbst bauen und das Farbfeld über
`GetChildren()` suchen. Das gehört in `Fenster.lua`: `F.Feld`,
`F.Blatt`, ein `halter.Auffrischen` je Baustein und die Helfer als
`F.roh`. Bewusst nicht in dieser Runde — ein Umbau von 700 Zeilen
neben einem neuen Teilsystem wäre zwei Baustellen auf einmal.

---

## 0.6.0 — Oberfläche neu, Indikatorquellen, Aggrorahmen

Die Oberfläche aus 0.5.0 war im Spiel nicht benutzbar: die Vorschau
blieb schwarz, die Bedienelemente standen so eng, dass ein Rollbalken
nötig wurde, und sie hießen „Art / Quelle / Wert" — Datenfeldnamen,
keine Bedienung. Dazu fehlten eine Texturauswahl und ein
Klassenfarbschalter.

### Seitenleiste statt Reiter

Das Fenster ist neu: links die Navigation, oben eine Kopfzeile mit
Titel und einer Zeile Beschreibung, rechts der Inhalt. 760 × 520 statt
400 × 300, **kein Rollbalken** — eine Seite muss hineinpassen, und
dafür gibt es `F.Spalten`, das Fächer nebeneinander legt.

Der Aufbau ist der, der sich im Vorgänger bewährt hat — eigene Arbeit,
übernommenes Verfahren, kein Code.

Die Bausteine haben drei Lücken verloren:

- **`:Auffrischen()` je Baustein.** Vorher lasen sie ihren Wert einmal
  beim Bauen; der Designer musste 15 Bedienelemente von Hand neu
  stellen und dafür über `GetChildren()` in die Struktur von
  `Fenster.lua` greifen. Jetzt genügt ein `F.Alles(fach)`.
  Dazu gehört ein **Riegel je Baustein**: `regler:Init()` zum
  Auffrischen löst den Rückruf des Reglers aus, der schreibt, was
  wieder auffrischt — endlos. Während eines Auffrischens weist
  `schreiben` ab, und der Riegel fällt auch nach einem Fehler (pcall),
  sonst nähme der Baustein nie wieder eine Eingabe an.
- **`F.Feld` und `F.Textur`** gab es nicht. Die Texturauswahl hat eine
  Vorschau daneben — ein falscher Pfad ist aus Lua nicht erkennbar,
  `SetTexture` meldet Erfolg und der Balken bleibt leer. Das Auge ist
  hier das einzige Prüfwerkzeug.
- **Die Helfer sind herausgegeben** (`F.roh`), statt kopiert zu werden.

### Der Designer zeigt jetzt etwas

Die wahrscheinliche Ursache des schwarzen Kastens: `A.Rundrahmen` hängt
seinen Hintergrund eine Ebene **unter** das Ziel — und das war genau
die Ebene, auf der schon die dunkle Fläche des Fachs lag. Die Vorschau
sitzt jetzt ausdrücklich höher.

Links die Indikatorenliste mit sprechenden Namen, rechts die
Eigenschaften, **nach Zweck gegliedert und auf Deutsch benannt**: „Was
wird gezeigt", „Wo", „Aussehen". Bedienelemente, die zur gewählten Art
nicht passen, werden **ausgeblendet**, nicht abgeblendet — und ihr
Platz fällt weg. Ein Textfeld „Schrift" an einem Rahmenindikator ist
genau das Rauschen, das die alte Seite unbenutzbar machte.

### Quellen, die Module anmelden

Damit der Aggrorahmen kein Sonderfall wird, hat das Indikatorgerüst
eine Anmeldung bekommen:

```lua
I.QuelleAnmelden("aggro", {beispiel =, fuellen =, ereignisse =, arten =})
```

Angemeldet wird in drei Tabellen zugleich: `I.QUELLEN` (was der
Designer anzeigt), `IST_QUELLE` (die Prüfung) und das Register (das
Verhalten). `Module/Indikatoren.lua` meldet die Ereignisse einer
Quelle nur an, solange sie wirklich benutzt wird.

**Ein Fehler, den das sofort zutage gefördert hat:** `V.Setzen` prüft
gegen `V.FELDER`. Eine Quelle, die nur im Indikatorgerüst steht, lässt
sich nicht speichern — der Aggro-Indikator landete mit
`quelle = "fest"` in SanaDB. Ursache war eine Reihenfolge:
`Module/Aggro.lua` legt seinen Vorgabe-Indikator in seinem *eigenen*
`PLAYER_LOGIN`, und Lauscher feuern in Anmeldereihenfolge — also vor
`Sana.lua`, wo der Abgleich stand. **Eine Reihenfolgeabhängigkeit
behebt man nicht, indem man die Reihenfolge richtigstellt, sondern
indem man sie wegnimmt:** `V.Hinzufuegen` und `V.Setzen` gleichen
jetzt selbst ab, über einen Standzähler, der im Normalfall einen
Vergleich kostet.

### Klassenfarbe ist ein eigenes Feld

Der verlangte Schalter hing zuerst an `quelle == "klasse"`. Damit
könnte ein Textindikator aber nicht gleichzeitig den Namen der Einheit
zeigen **und** klassenfarben sein — und genau das will ein Heiler.
`klassenfarbe` ist jetzt ein Feld neben der Quelle. Die alte Quelle
„klasse" gilt weiter.

### Der Aggrorahmen

Die Bedrohung trägt `SecretWhenUnitThreatStateRestricted`. Der
entscheidende Satz steht in Blizzards Prädikat-Doku:

> „Queries where only one unit token is specified … are generally not
> secret."

`UnitThreatSituation(einheit)` mit **einem** Token ist also normalerweise
lesbar — genau der Aufruf, den eine Aggroanzeige am Gruppenrahmen
braucht. „Generally" ist aber keine Zusage, darum zwei Wege:

1. **Vergleich**, wenn `C_Secrets.ShouldUnitThreatStateBeSecret` nein
   sagt *und* der Wert lesbar ankommt.
2. **Maschine**, sonst: `isTanking` aus
   `UnitDetailedThreatSituation` geht als möglicherweise geheimer
   Wahrheitswert in `SetVertexColorFromBoolean` — ohne gelesen zu
   werden. (Die nimmt **ColorMixin-Objekte**, nicht r,g,b,a.)
3. Weder noch: die letzte Farbe bleibt stehen. Lieber eine Anzeige, die
   kurz stehenbleibt, als eine, die im Kampf auf null fällt.

Kein `Hide`: `SetShown` nimmt von Addons keine Geheimwerte, und zwei
verschiedene Arten, „kein Aggro" zu zeigen, will niemand pflegen —
beide Wege gehen über Alpha.

**Und eine echte Lücke im Gerüst:** ein Rahmenindikator mit Breite und
Höhe 0 ergab ein 12 × 12-Kästchen oben links statt eines Rings um den
Knopf. Das sieht nach einem kaputten Indikator aus und war keiner.
0/0 heißt jetzt: um alles herum.

### Der Name war doppelt

Auf dem Screenshot stand „Nolaf" zweimal auf dem Rahmen:
`Module/Namenstext.lua` zeichnete ihn, und der Namensindikator aus der
Vorlage zeichnete ihn auch. Das Modul ist **entfallen** — der Indikator
kann alles, was es konnte, und lässt sich im Designer verschieben.

### Prüfung

Neu: `Pruefung/aggro_dry.lua` für das, was beim **Zusammenführen**
entstanden ist und quer über drei Dateien liegt. Der Anlass war
unangenehm und gehört hierher: von sechs Mutationen an der
Zusammenführung blieben zuerst **fünf unentdeckt**. Ein Teilsystem
ohne eigene Prüfung ist ein Teilsystem auf Verdacht.

Beim Nachziehen fiel auf, dass zwei meiner Mutationen an der falschen
Stelle saßen — `stufe >= AbStufe()` steht nur im Bericht, die Logik
lautet `stufe < AbStufe()`. Eine Gegenprobe, die den falschen Text
trifft, beweist nichts; wo sie landet, gehört mitgeprüft.

Die Stube hat wieder dazugelernt, und wieder waren es Lücken, die
etwas verdeckt haben:

- **Das Reglermixin hatte kein `Event`.** Damit nahm `F.Regler` im
  Trockenlauf **immer** den Rückfall — der Weg mit Blizzard-Vorlage
  war auf keinem Lauf geprüft. Jetzt feuert `Init` seinen Rückruf
  wirklich, und zwei `assert` halten die bekannten Fallen fest (der
  Besitzer darf keine Zahl sein, das vierte Argument ist die
  Stufenzahl).
- `SetChecked`/`GetChecked` wurden nicht geführt — ein Haken war nicht
  prüfbar.
- `SetVertexColorFromBoolean`, `SetAlphaFromBoolean` und
  `SetTextColor` fehlten; ohne sie ist weder der Maschinenweg der
  Aggroanzeige noch die Klassenfarbe nachweisbar.
- `SetupMenu` wurde nur mitgeschrieben; jetzt lässt sich ein Eintrag
  wirklich anklicken.

Zwölf Gegenproben, alle schlagen an.

### Offene Schuld

Die linke Indikatorenliste zeigt sieben Einträge und dann „… n
weitere". Ohne Rollbalken ist das die einzige Lösung, die trägt; wer
regelmäßig mehr anlegt, braucht dort eine Seitenblätterung.

---

## 0.7.0 — Umlaute, Charakter, Schriftauswahl, Modulseiten

Vier Aufträge aus einer Zeile: Umlaute grundsätzlich, „Einheit" heißt
„Charakter", die Schrift wird **gewählt** statt getippt, und der
Ressourcenbalken wird einstellbar. Der vierte brachte die drei
anderen Modulseiten mit — Auren und Aggro hatten ebenfalls keine.

### Umlaute und Charakter

Beides mit einem Werkzeug, nicht per Hand, und beides mit einer
Einschränkung, die **gemessen** ist und nicht geraten:

**Umlaute gehen in Kommentaren und Zeichenketten, nicht in
Bezeichnern.** `local Größe` ist in Lua 5.1 ein Syntaxfehler
(„unexpected symbol"). Der Wandler fasst darum nur Kommentare und
Prosatexte an; Bezeichner, gespeicherte Schlüssel und alles, was nach
Pfad oder Shell-Befehl aussieht (`/ \ * | -- %s %d`), bleibt ASCII.
Eine Fassung davor hat genau daran einen Trockenlauf zerbrochen: in
einem Shell-Befehl wurde aus dem **Ordnernamen** `Pruefung` ein
`Prüfung`.

**„Einheit" ist jetzt „Charakter", die Maßeinheit bleibt Einheit.**
`Rahmen/Einheit.lua` → `Rahmen/Charakter.lua`, `einheiten` →
`charaktere` in SanaDB, die Vorlagenart `einheit` → `charakter`. Das
Schutzmuster hält den messenden Wortsinn fest (`440 Einheiten hoch`,
`UI-Einheiten`).

**Die Wanderung läuft, bevor aufgefüllt wird.** `Sp.Wandern` in
`Kern/Speicher.lua` zieht die alten Schlüssel um, und zwar in
`Sp.Laden` **vor** `Auffuellen` — andernfalls legt `Auffuellen` den
neuen Abschnitt leer an und die alten Daten liegen daneben, ohne
dass jemand es merkt. Zweimal wandern schadet nicht, und eine schon
neue Datenbank wird nicht überschrieben. Beides hat eine Gegenprobe.

### Die Schrift wird gewählt (`Oberflaeche/Schriftwahl.lua`)

Vorher war das Feld „Schrift" eines Indikators ein freies Textfeld mit
vier Vorschlägen. Wer es benutzen wollte, musste den Namen eines
Schriftobjekts kennen **und** richtig tippen und sah erst hinterher am
Indikator, was dabei herauskam — ein Tippfehler sah aus wie ein
kaputter Indikator, weil `Rahmen/Indikator.lua` auf `_G[schrift]`
prüft und still auf `GameFontHighlightSmall` zurückfällt.

Jetzt zwei Dinge:

| | |
|---|---|
| `F.Schriftwahl` | Ein Baustein fürs Fenster: Name **und** Probetext in genau dieser Schrift, daneben ein Knopf. |
| `Sw.Oeffnen` | Ein eigenes Fenster, in dem **jede Zeile in ihrer eigenen Schrift steht**. Das ist der ganze Punkt. |

Der Probetext ist `Nolaf 84% ÄÖÜäöüß 123` — wer eine Schrift für
Zahlen sucht, sieht Ziffern; wer Namen anzeigen will, sieht Umlaute.

**Welche Schriften es gibt, wird zur Laufzeit gefragt.** Auf Forever
fehlen Schriftobjekte, die es auf Midnight gibt, und umgekehrt. Jeder
Name aus der Wunschliste wird einzeln geprüft — `_G["Irgendwas"]` kann
alles sein, also muss es eine Tabelle mit `GetFont` und `SetFont` sein.
Für die vier Schriftdateien wird nicht die Datei geprüft, sondern der
**Versuch**: `SetFont` gibt laut Doku einen Erfolgswert zurück, und wo
der fehlt, wird der Pfad mit `GetFont` zurückgelesen. Was nicht trägt,
kommt nicht in die Liste und steht in `/sana schriften`.

Gespeichert wird der **Name eines Schriftobjekts**, kein Pfad: ein Pfad
würde bei `_G[schrift]` durchfallen. Für jede tragende Datei entsteht
darum zur Laufzeit ein Schriftobjekt (`CreateFont`) —
`Rahmen/Indikator.lua` braucht dafür keine Zeile Änderung.

### Vier Modulseiten (`Oberflaeche/Modulseiten.lua`)

„Ich kann den Ressourcenbalken nicht konfigurieren" — richtig, und
Auren und Aggro auch nicht. Jetzt vier Seiten in der Seitenleiste:
`ressourcen`, `auren`, `aurenarten`, `aggro`.

**Vier, nicht drei.** „Auren" wäre als eine Seite gemessen 620
Einheiten hoch bei 440 nutzbaren. Geteilt in „Auren" (was gezeigt wird)
und „Auren-Arten" (Entfernungsarten und Bericht). Rollbalken gibt es
nicht, gequetscht wird nicht.

**Die Höhe wird gemessen, nicht nur gerechnet.** Jede Seite trägt ihre
Rechnung als Kommentar, und `Pruefung/modulseiten_dry.lua` misst
`inhalt._sanaY` nach dem Aufbau gegen 440. Genau das hat die erste
Fassung der Auren-Seite mit 444 erwischt: zwei lange `F.Hinweis`
kosteten 168 statt der gerechneten 100, weil `F.Hinweis` seine Höhe
über `GetStringHeight` **misst**.

Jede Seite geht auch dann auf, wenn ihr Modul fehlt — mit genau einem
roten Hinweis statt eines Lua-Fehlers. Geprüft mit entfernten Modulen,
ohne Blizzard-Vorlagen, ohne `AuraContainer` und gegen beide TOC.

### Was dabei an den Modulen fehlte

Drei Lücken, die erst sichtbar wurden, als eine Oberfläche sie
benutzen wollte:

**`Module/Auren.lua`: `Einstellung()` rastete ein.** Beim ersten Aufruf
ohne `Sp.Teil("auren")` hing die Einstellung **für immer** an der
modullokalen Vorgabentabelle — und ein Modul wird beim Laden gefragt,
bevor SanaDB da ist. Alles Gestellte landete danach in einer Tabelle,
die niemand speichert, und war beim nächsten Start weg. Jetzt wird
nicht mehr gemerkt; der Preis ist ein `Sp.Teil` je Aufruf, und der ist
tragbar, weil `Einstellung()` nicht in `Auffrischen` läuft.

**`Module/Auren.lua`: `Anwenden()` schaltete nur ein und aus.**
`groesse`, `abstand`, `versatzX/Y`, `platzGroesse`, `platzX/Y` und die
drei Filterkarten gingen in `Aufbauen()` ein und wurden danach nie
wieder angefasst — sie wirkten erst nach `/reload`. Nachgelesen statt
geraten: `Blizzard_CustomAuraContainer.lua` hat
`SetAuraGroupLayout(schluessel, layout)`,
`SetAuraGroupCandidateFilters` und `SetAuraSlotCandidateFilters`, und
zwar mit **denselben** Prüfern, durch die auch die Werte von
`AddAuraGroup`/`AddAuraSlot` laufen — die bestehende `Filterwerte()`
taugt unverändert. Die Methodenliste des Mixin ist auf Midnight und
Forever Zeile für Zeile dieselbe.

**`Module/Ressourcenbalken.lua` hatte kein `Einstellung()`.** Die Seite
musste auf `Sp.Teil("ressourcen")` ausweichen — und dann ist die Seite
tot, sobald die Vorgaben in `Kern/Speicher.lua` fehlen, während das
Modul auf seinen **eigenen** Vorgaben weiterläuft. Zwei Wahrheiten, und
die eine sieht man nicht.

**`Module/Aggro.lua` hatte kein `Anwenden()`.** Die drei Zeilen
(`K.AlleAuffrischen("aggro")`) standen in der Oberfläche — dann steht
der Weg, auf dem die Aggrofarbe wirksam wird, in
`Oberflaeche/Modulseiten.lua`, und wer im Modul etwas ändert, muss
davon wissen.

### `F.Zeilen` und `F.roh`

Beide neuen Dateien hatten dasselbe abgeschrieben, weil
`Oberflaeche/Fenster.lua` es nicht herausgab: das Riegelmuster und die
Anmeldung bei `F.Alles`. Ein abgeschriebener Riegel ist einer, der
beim nächsten Nachdenken nur in **einer** der Kopien fallen lernt.
Jetzt stehen `Anmelden`, `Riegel` und `Auffrischer` in `F.roh`, und der
Textblock mit fester Zeilenzahl ist `F.Zeilen(eltern, anzahl, holen,
befehl)` — ein Berichtsblock ist kein Sonderfall der Modulseiten.

### `Enrage` steht mit `false` in den Vorgaben

`Auffuellen` zieht jeden **fehlenden** Schlüssel nach, einen auf `false`
nicht. „Steht gar nicht da" und „steht auf aus" sind also nicht
dasselbe: ein Haken, dessen Schlüssel in den Vorgaben fehlt, kommt beim
nächsten Anmelden zurück, auch wenn der Nutzer ihn abgeschaltet hat.
Raserei ist Besänftigen und kein Entfernen, die Vorgabe gehört also auf
aus — aber sie muss dastehen. Dieselbe Regel gilt für das Abschalten
einer Entfernungsart: geschrieben wird `false`, nie `nil`.

### Neue Unterbefehle

```
/sana schriften          welche Schriften dieser Client hat
/sana modulseiten        Zustand der vier Modulseiten
/sana seite <name>       diese Seite aufmachen (alle acht, eine Zeile)
/sana ressourcen seite   dasselbe, vom Bericht aus
/sana auren seite
/sana aggro seite
```

### Prüfung

Acht Durchläufe, 0 Fehlschläge, gegen beide TOC. Dazu
`Pruefung/schriftwahl_dry.lua` und `Pruefung/modulseiten_dry.lua`.

**Vierzehn Gegenproben, und drei davon haben beim ersten Lauf nicht
angeschlagen** — genau der Fehler von 0.6.0, Verhalten ohne Behauptung:

- **Der Riegel im Schriftbaustein war nicht geprüft.** Der Test setzte
  `_stellt` und klickte den Knopf — der öffnet aber nur das Fenster.
  Geschrieben wird erst, wenn eine Zeile gewählt ist. Jetzt geht der
  Test bis dahin, mit Gegenprobe ohne Riegel.
- **`SetWordWrap(false)` im Berichtsblock war nicht geprüft.** Ohne es
  schreibt eine lange Zeile in die nächste hinein und zwei
  Berichtszeilen liegen übereinander.
- **Die `Enrage`-Vorgabe war nicht geprüft.** Sie ließe sich wieder
  entfernen, ohne dass etwas rot wird.

Die Stube hat wieder dazugelernt, und wieder waren es Lücken, die etwas
verdeckt haben:

- **Schriftobjekte und `CreateFont` fehlten ganz.** Jetzt
  `Stube.Schriftobjekt`: `SetFont` gibt einen Erfolgswert zurück **und**
  `GetFont` liest zurück, damit beide Prüfwege der Schriftwahl tragen.
  `welt.keinCreateFont` und `welt.schriftLeer` stellen die beiden
  Clients nach, auf denen es nicht trägt.
- **`AddAuraSlot` gab bei jedem Aufruf einen neuen Rahmen zurück.** Der
  echte gibt dasselbe Objekt, das auch `GetAuraSlotFrame` liefert — eine
  Attrappe, die jedes Mal einen neuen liefert, verbirgt genau den
  Fehler, bei dem jemand den Platz zweimal holt und auf zwei
  verschiedenen Rahmen arbeitet.
- **Die Setzer für Auslegung und Filterkarte fehlten.** Sie schreiben
  jetzt in dieselben Optionen, die `AddAuraGroup` bekommen hat, und sie
  **werfen** bei einem unbekannten Schlüssel, weil der echte das tut
  (`GetRequiredAuraGroup` hat ein `assertf`).

### Was nicht belegt ist

**Ob die Auren-Masse im Spiel wirklich nachgezogen werden.** Der
Behälter trägt nach der ersten Gruppe
`Enum.ForbiddenAspect.UntrustedLayoutScriptExecution`, und der
Platzrahmen ist sein Kind. Beim Aufbauen werden Punkt und Größe
gesetzt, **bevor** die erste Gruppe dazukommt — beim Nachziehen danach.
Laut Doku sperrt der Aspekt Auslegungsskripte (`OnSizeChanged`), nicht
`SetPoint`; gemessen ist das nur in der Attrappe. Darum geht jeder
Aufruf durch `pcall`, das Ergebnis wird je Teil gemerkt, und
`/sana auren` sagt in der Zeile „nachgezogen", welcher Teil sich
gesperrt hat. Steht dort ein Fehlschlag, hilft nur `/reload`.

**Ob die Pipe-Verdopplung in einem FontString nötig ist.** Ein
FontString geht durch denselben Auswerter für Steuerfolgen wie der
Chat — das ist die Begründung, keine Messung. Sie ist die Entscheidung
mit dem harmlosen Fehlschlag: täusche ich mich, steht ein Strich zu
viel in einer Berichtszeile; nehme ich sie zurück und täusche mich,
verschluckt der Auswerter Text (`HARMFUL|RAID` → `HARMFULAID`).
Nachprüfbar nur im Spiel: `/sana auren` im Chat gegen die
Berichtszeilen auf der Seite „Auren-Arten" vergleichen.

**`SetWordWrap` auf einem FontString auf Forever** (Interface 16001).
Über `W.Gelingt` abgesichert; fehlt es, ist es ein Schönheitsfehler.

**Ob die vier Schriftdateien auf beiden Clients liegen.** Deswegen wird
der Versuch geprüft und nicht die Datei — aber welche durchkommen,
sagt erst `/sana schriften` im Spiel.

**Wie „Auren-Arten" als Knopfbeschriftung bei 108 Einheiten
Leistenbreite aussieht.** Gerechnet passt es.

### Offene Schuld

`eigeneKennungen` und `laermKennungen` sind leer und bleiben es: dafür
braucht es ein Eingabefeld und eine Liste zum Entfernen, und eine
Zauberkennung gehört im Spiel geprüft, nicht geraten. Die Schriftwahl
bietet Schrift**objekte** an, also Schrift samt Größe und Umriss — eine
eigene Größe wäre ein zweites Feld in `V.FELDER` und ist ausdrücklich
nicht gebaut.

---

## 0.7.1 — Umlaute wirklich überall

„Primaerbalken" stand noch so auf der Ressourcenseite. Grund: der Wandler
lief in 0.7.0, **bevor** `Oberflaeche/Schriftwahl.lua` und
`Oberflaeche/Modulseiten.lua` entstanden — die beiden hat er nie gesehen.
Dazu kamen Lücken im Wörterbuch und zwei Regeln, die zu streng waren.

### Was der Wandler jetzt anders macht

**Ein einzelnes Wort in Anführungszeichen bleibt unangetastet** — das sind
Schlüssel und Feldnamen (`BRAUCHT = {"Einhaengen", …}` schlägt in `F.roh`
nach; ein Umlaut darin hätte die Schriftwahl stumm abgeschaltet). Die
wenigen, die doch Anzeigetexte sind, stehen namentlich in `EINWORT_TEXTE`:
`Hoehe`, `Masse`, `Oeffnen`, `Primaerbalken`, `Linksbuendig`,
`Rechtsbuendig`. Nachgesehen, nicht geraten — eine Regel, die das selbst
erkennen will, hätte `Einhaengen` mitgenommen.

**Pfade und Schlüssel werden auch im Kommentar ausgespart.** Ein Kommentar
mit `SanaDB["ressourcen"]["hoehe"] = 6` ist ein Befehl zum Abtippen, keine
Prosa, und `Oberflaeche/Fenster.lua` ist ein Dateiname. Beim ersten Versuch
wurde aus dem Schlüssel ein `["höhe"]` — die Zeile hätte dem Nutzer einen
falschen Befehl gezeigt. Ein Pfad, der über einen Zeilenumbruch geht, ist
dabei nicht erkennbar; die zwei, die es gab, sind vorher zusammengezogen
worden.

**Funktionsnamen bleiben nur noch dort stehen, wo sie als Funktion
dastehen** — hinter Punkt oder Doppelpunkt (`P.Groesse`, `I:Fuellen`) oder
vor einer Klammer. Vorher waren sie überall geschützt, und darum stand in
einem Fließtext „gleiche Groesse ohne eigene Rechnung". Ein bloßes Wort im
Kommentar ist Prosa, und der Nutzer liest diesen Satz.

### Gegenprobe

**Die Code-Bereiche jeder Datei müssen davor und danach Byte für Byte
gleich sein.** Das ist die Prüfung, die zu diesem Werkzeug gehört: sie
findet jeden Bezeichner, den ein zu gieriges Muster erwischt hätte, ohne
dass man die 632 geänderten Zeilen einzeln lesen muss. Dazu die ganze
Suite gegen beide TOC und alle Varianten — acht Durchläufe, 0 Fehlschläge.

### Das Werkzeug liegt jetzt im Repo

`Werkzeug-umlaute.py`, mit den Regeln im Kopf. Es lag bisher nur im
Arbeitsverzeichnis der Sitzung — und beim nächsten Mal wäre es wieder von
vorn zu bauen gewesen, samt der Fehler, die es schon einmal gemacht hat.
`Werkzeug-verteilen.sh` kopiert `Werkzeug-*` nicht mit ins Spiel.

Mitgewandert sind auch die Kommentare in `Werkzeug-verteilen.sh`,
`Pruefung/lauf.sh`, `Pruefung/syntax.sh` und
`Media/Rund/Grafiken_erzeugen.py` — dort mit strengerer Hand, weil es
keine Lua-Zerlegung gibt: Konstantennamen wie `GROESSE` und `RADIUS_MAX`
bleiben ASCII.

---

## 0.8.0 — Jeder Rahmen hat seine eigenen Einstellungen

„Der Ressourcenbalken verändert sein Aussehen auf beiden Frames, das ist nicht
gewollt — ich habe zu Anfang gesagt, in der Konfiguration sind beide Frames
getrennt zu behandeln." Richtig, und der Befund war schlimmer als die Meldung:
die **Vorlagen** waren getrennt (`V.ARTEN = {"charakter","gruppe"}`), die
**Moduleinstellungen** nicht. `ressourcen`, `auren`, `aussehen` und `aggro`
lagen je einmal in `SanaDB` und galten für alles.

Jetzt liegen sie **je Rahmen**, und zwar einzeln je Rahmen, nicht nur
Charakter gegen Gruppe:

```
SanaDB.rahmen.spieler.ressourcen   = { hoehe = 8, … }
SanaDB.rahmen.gruppe.ressourcen    = { hoehe = 4, … }
```

Sechs Rahmen: `spieler`, `ziel`, `zielziel`, `fokus`, `begleiter`, `gruppe`.

### Warum nach Rahmen gruppiert und nicht nach Bereich

`SanaDB.ressourcen[<rahmen>]` wäre die andere Form gewesen. Sie scheitert an
der Wanderung: „alt oder neu?" wäre dann nicht die Frage, **ob** es
`SanaDB.ressourcen` gibt, sondern welche **Gestalt** der Schlüssel gerade hat.
Eine Wanderung, die die Gestalt desselben Schlüssels abtasten muss, ist eine,
die man zweimal laufen lässt und dabei Daten verliert. So ist `rahmen` ein
Schlüssel, den es vorher nicht gab, und Idempotenz ist trivial: nach dem
ersten Lauf steht der alte Abschnitt auf `nil`, der zweite findet nichts.

Nebenwirkung, die zum Vorteil wurde: die vier alten Schlüssel sind nach dem
Laden **weg**, und zwei Prüfungen bestehen darauf. Ein vergessener Aufrufer
fällt damit auf — genau so wurde der letzte gefunden (`Fenster.lua`, Seite
„Aussehen").

### Die Wanderung kopiert, sie weist nicht zu

Die bestehenden Werte gehen in **alle sechs** Rahmen. Nicht mit `r[name] =
alt` — das gäbe sechs Rahmen, die sich **eine** Tabelle teilen, also genau den
behobenen Fehler, nur schlimmer. Sondern über `Auffuellen`, das je Tabelle
eine eigene neue anlegt. Und weil `Auffuellen` nur Fehlendes füllt,
überschreibt die Wanderung eine schon neue Datenbank nicht. Der alte Abschnitt
wird **nach** dem Kopieren gelöscht: wirft es dazwischen, bleibt die Quelle
stehen und der nächste Start versucht es wieder.

Nach dem Laden ändert sich sichtbar **nichts** — alles Eingestellte gilt
weiter, jetzt eben sechsfach.

### `M.Einstellung(rahmen)`, nicht `M.Einstellung(knopf)`

Zwei Gründe, und beide sind praktisch: die Oberfläche hat keinen Knopf (ein
abgeschalteter Fokusrahmen hat keinen, soll aber einstellbar sein), und
`Module/Aggro.lua` sieht nie einen — es liefert `Rahmen/Indikator.lua` eine
Füllfunktion. Ein Rahmenschlüssel ist überall zu haben.

Der Knopf weiß jetzt, wohin er gehört: `R.Anlegen(eltern, art, rahmen)` setzt
`knopf.rahmen`. `I.Fuellen` reicht den Schlüssel durch.

### Eine Rahmenauswahl, fünf Seiten

Oben auf „Aussehen", „Ressourcen", „Auren", „Auren-Arten" und „Aggro" steht
jetzt eine Auswahl. Sie ist **eine** für alle fünf (`F.Rahmen` in
`Oberflaeche/Fenster.lua`): wer auf „Aussehen" den Fokusrahmen eingestellt
hat, will auf „Auren" nicht wieder umschalten.

Die Wahl ist Zustand der Oberfläche, **keine** Einstellung. Sie wird nicht
gespeichert — ein gespeicherter Oberflächenzustand ist ein Schlüssel, den jede
spätere Wanderung mitschleppen muss, und beim nächsten Anmelden stünde die
Seite auf einem Rahmen, an den sich niemand erinnert.

### Jede Seite wird jetzt gemessen

Die Auswahl kostet 32 Einheiten je Seite, und es gibt keinen Rollbalken. Bisher
maß `modulseiten_dry` nur die vier Modulseiten; `voll_dry` misst jetzt **jede**
Seite gegen 440:

| Seite | Höhe |
|---|---|
| gruppe | 210 |
| aussehen | **414** |
| anordnen | 122 |
| designer | 64 |
| ressourcen | **429** |
| auren | 404 |
| aurenarten | 405 |
| aggro | 391 |

„Aussehen" war die Lücke: sie liegt in `Fenster.lua`, nicht in
`Modulseiten.lua`, und war von keiner Messung gedeckt. Bei „ressourcen" sind es
11 Einheiten Luft — dafür ist der Berichtsblock von 8 auf 7 Zeilen gekürzt.
Gekürzt ist die Anzeige, nicht der Bericht.

### Neu: der Rahmen als Unterbefehl

```
/sana ressourcen fokus     Bericht für den Fokusrahmen
/sana auren spieler
/sana leben zielziel
```

Ein erfundener Schlüssel wird abgewiesen — er bekäme von `Sp.Rahmenteil` sonst
einen eigenen Abschnitt, den niemand mehr sieht.

### Prüfung: 25 Gegenproben

18 vom Bauenden, 7 von mir unabhängig nachgesetzt. Alle rot. Drei Befunde, die
nur durch die Gegenproben ans Licht kamen:

- **Die Auren-Masse je Rahmen waren von keiner Prüfung gedeckt.** `voll_dry`
  stellte nur den Gruppenrahmen — und der ist genau der Rückfall, auf den eine
  rahmenblinde Fassung trifft. Eine Prüfung, die nur den Rückfall misst, misst
  nichts.
- **Der Aggro-Weg ebenso:** der Gruppenknopf ist `"gruppe"`. `aggro_dry` geht
  jetzt den ganzen Weg über einen **Spieler**knopf.
- **Meine erste Prüfung für `VerlaufNeu` war eine Prüfung ohne Gegenstand.**
  Sie maß, ob Skala 100 ankommt — das stimmt auch ohne das Leeren des
  Kurvensatzes, weil die Kurve für 100 schon gebaut dalag. Der echte Schaden
  liegt woanders: `Kurven()` merkt sich ein `false` („für diese Skala schon
  gescheitert") und baut danach **nie wieder**. Die Prüfung verdirbt den Satz
  jetzt erst und sieht nach, ob `VerlaufNeu` ihn wiederherstellt.

### Was nicht belegt ist

**Alles Spielseitige.** Die Trockenläufe messen gegen die Attrappe: dass der
`AuraContainer` `initializeFrame` zu diesem Zeitpunkt und mit dieser Signatur
ruft, dass die gemerkte Schale je Rahmen im Spiel trägt, dass der
`UntrustedLayoutScriptExecution`-Aspekt `SetPoint` weiter zulässt.

**Die Seitenhöhen stehen gegen die Attrappe.** `F.Hinweis` misst über
`GetStringHeight`, und was die Attrappe dafür liefert, ist nicht die
Schriftmetrik des Spiels. Bei „ressourcen" sind es 11 Einheiten Luft — wenn im
Spiel etwas unten hängt, ist es diese Seite.

**Die Wanderung ist nur gegen handgebaute Tabellen geprüft**, nicht gegen eine
echte alte `SanaDB` aus dem `WTF`-Ordner.

**`prozentSkala` je Rahmen ist sachlich fragwürdig.** Welchen Wertebereich
`UnitHealthPercent` liefert, ist eine Eigenschaft des Clients, nicht des
Rahmens. Die Entscheidung „alle vier Bereiche getrennt" bringt sie trotzdem je
Rahmen; damit zwei verschieden eingestellte Rahmen nicht still falsch färben,
werden die Kurven je Skala gemerkt.

### Offene Schuld

`Oberflaeche/Einstellungen.lua` (Blizzards eigene Tafel) hat je Einstellung
einen Haken und kein Feld für „welcher Rahmen" — die Haken dort stellen den
**Gruppenrahmen** und sagen das in ihrer Beschriftung. Sechs Haken je Wert
wären dort unbrauchbar; die Rahmenauswahl hat das Fenster.

Der Designer zeigt in seiner Vorschau eine **Vorlagenart**, die Einstellungen
liegen je **Rahmen**; für „charakter" nimmt er den Spielerrahmen. Steht die
Aggrofarbe am Fokusrahmen anders, zeigt die Vorschau das nicht. Eine Wahl für
eine Vorschau, keine Zusicherung.

In `Module/Auren.lua` heißt die lokale Variable `rahmen` der **Aurenbehälter**,
schon vor diesem Umbau; der Rahmenschlüssel heißt dort ebenfalls `rahmen`, ist
aber immer eine Zeichenkette und immer der erste Wert. Ein Kommentar im
Dateikopf hält das fest — eine Umbenennung wäre eine Aufräumarbeit wert.

---

## 0.9.0 — Das Fenster sieht aus wie das Spiel

„Dieses alte WoW Design der UI passt weder zu Midnight noch zu Forever — das UI
Design können wir komplett übernehmen." Der Goldrahmen mit Holzmaserung und die
roten Knöpfe in der Seitenleiste sind weg.

### Der entscheidende Befund

**Forever lädt `[Family]` als *Mainline*.** Belegt in
`Blizzard_Settings_Shared.toc:35/36`: dort wird `[Family]\LanguagesOverrides.lua`
für camelot **aus**geschlossen und `[Game]\LanguagesOverrides.lua`
**ein**geschlossen — und im Ordner liegen nur `Mainline/` und `Camelot/`, wobei
`Camelot/` *ausschließlich* diese eine Datei enthält. Das ist der Schlüssel
dazu, dass fast alle „Mainline"-Vorlagen auf Forever vorhanden sind.

Damit trägt **`SettingsFrameTemplate`**
(`Blizzard_Settings_Shared/Mainline/Blizzard_SettingsPanelTemplates.xml:4`) auf
beiden Clients — `md5sum` beider Bäume: `1b179edeb523b1e7a75390071e6949ef`,
byte-gleich. Es ist `virtual`, nicht `protected`, und **hat keine eigene
`<Size>`**, trägt also jede Größe. Es bringt `Bg`
(`FlatPanelBackgroundTemplate`), `NineSlice` (Layout
`ButtonFrameTemplateNoPortrait`, Metall-Atlanten) und einen `ClosePanelButton`
mit.

### Drei Vorlagen, die man NICHT erben darf

`SettingsCategoryListTemplate`, `SettingsCategoryListButtonTemplate` und
`SettingsListTemplate` sind zwar `virtual` — aber unbrauchbar:
`Blizzard_CategoryList.lua:4` hält ein **Datei-Singleton**
`local g_selectionBehavior`, das `OnLoad` (`:260/261`) neu zuweist. Eine zweite
Instanz **beschädigt Blizzards eigene Seitenleiste**.
`Blizzard_SettingsList.lua:25` ruft hart `SettingsPanel:SelectCategory(...)`.

Die Seitenleiste ist darum **nachgebaut**, mit Blizzards Zahlen und Atlanten:
Zeilen 175x20, Abstand 2, Einzug 36, Markierung über `Options_List_Active`
(gewählt) und `Options_List_Hover` (Maus). `ZeileStellen` ist 1:1
`SettingsCategoryListButtonMixin:UpdateStateInternal`
(`CategoryList.lua:46-69`), nur ohne Blizzards Unterkategorie-Zweig.

### Was sonst getauscht wurde

| | vorher | jetzt |
|---|---|---|
| Fenster | `BasicFrameTemplate` | `SettingsFrameTemplate` |
| Seitenleiste | `UIPanelButtonTemplate`, rot, Gold-Umfärbung | nachgebaut, `Options_List_*` |
| Haken | `UICheckButtonTemplate`, golden | `SettingsCheckboxTemplate`, `checkbox-minimal` |
| Auswahlliste | `WowStyle1DropdownTemplate` | `WowStyle2DropdownTemplate` |
| Kopfzeile | — | Titel `GameFontHighlightHuge`, Strich `Options_HorizontalDivider` |

Der Trennstrich läuft **ohne** `UseAtlasSize`, damit er sich in die Breite
streckt; seine Dicke kommt aus `GetAtlasInfo`, nicht aus einer geratenen Zahl.

Der `ClosePanelButton` bekommt einen **eigenen** `OnClick`. Was `HideUIPanel`
mit einem Rahmen macht, der nicht in `UIPanelWindows` steht, ist aus den
Quellen nicht belegbar (`SharedUIPanelTemplates.lua:150` ruft es blind) — also
wird nicht darauf gehofft.

### Sechs Rückfälle, jeder mit eigener Gegenprobe

Fehlt `SettingsFrameTemplate`, entsteht ein eigener Flachrahmen —
**ausdrücklich nicht der Goldrahmen als Zwischenstufe**. Dazu: Atlas fehlt →
Farbfläche; `SettingsCheckboxTemplate` → `UICheckButtonTemplate` → Knopf mit
„[x] " im Text (drei Stufen); `WowStyle2` → `WowStyle1` → Durchschaltknopf;
`ClosePanelButton` → eigener „X"-Knopf; `GameFontHighlightHuge` →
`GameFontHighlight`.

**Eine Falle dabei, die vorher gefragt statt hinterher geprüft wurde:**
`SetAtlas` mit einem unbekannten Namen **wirft nicht**, es lässt die Fläche
leer. Ein Rückfall, der auf einen Fehler wartet, spränge also nie an. `AtlasDa`
fragt darum vorher `C_Texture.GetAtlasInfo`.

### Die Seiten sind nicht gewachsen

| Seite | Höhe | | Seite | Höhe |
|---|---|---|---|---|
| gruppe | 210 | | ressourcen | 429 |
| aussehen | 414 | | auren | 404 |
| anordnen | 122 | | aurenarten | 405 |
| designer | 64 | | aggro | 391 |

Grenze 440, unverändert, kein Rollbereich. Der Inhaltsbereich ist exakt
derselbe (608x452), `F.INHALT_BREITE` bleibt 596. Gewachsen ist nur das
**Fenster**: 760x520 → **817x552** (breitere Leiste, Titelband, Kopfzeile).
Blizzards eigenes Panel ist 920x724, das ist also unauffällig.

### Die Attrappe wurde schärfer, nicht gefälliger

- **`C_Texture.GetAtlasInfo` kennt jetzt eine Liste** und gibt für alles andere
  `nil`, wie das Spiel. Vorher bejahte sie **jeden** Namen — ein Tippfehler
  wäre durchgelaufen. Die Maße dort sind absichtlich ungerade (der Trennstrich
  steht auf 7), damit eine Prüfung sieht, ob ein Wert wirklich von
  `GetAtlasInfo` kommt oder zufällig stimmt.
- **`welt.ohneVorlage = {Name = true}`** schaltet *einzelne* Vorlagen ab. Das
  war die Lücke: mit `keineVorlagen` fehlt **alles**, und dann wird immer die
  **letzte** Stufe jeder Rückfallkette genommen — die Stufen dazwischen prüfte
  nichts.
- `SetFontObject` wirft jetzt für Namen in `welt.ohneSchrift`, wie das Spiel.

### Prüfung: 29 Gegenproben

26 vom Bauenden, 3 von mir nachgesetzt, alle rot. Dazu drei neue Fremdwelten:
Vorlagen da / Atlanten weg, einzelne Vorlagen weg, eine Schriftvorlage weg.

**Eine Lücke fand erst meine eigene Gegenprobe:** `TITELBAND = 0` lief grün
durch. `SettingsFrameTemplate` hängt sein `Bg` bei TOPLEFT 7,**-18** auf —
darüber liegt der Zierrand mit dem Fenstertitel, und was dort hineinragt, ist
im Spiel nicht zu lesen. Die Attrappe malt keine Pixel, aber sie **rechnet
SetPoint**: gemessen wird jetzt der Ankerversatz von Kopfzeile und Leiste gegen
die 18. Drei Mutationen (0, 9, Leiste an den Rand) schlagen an.

### Was nicht belegt ist

**Die Maße der Atlanten.** In keinem der beiden Quellbäume liegt eine
Atlasdatenbank. Dass `Options_List_Active` etwa 175x20 ist, ist ein **Schluss
aus Blizzards Verwendung**, keine Messung. Wie dick der Trennstrich im Spiel
wird, weiß ich nicht.

**Der Maustreffer.** Die Leiste liegt vier Ebenen über dem Ziehgriff, und das
wird behauptet — aber die Attrappe stellt keine Mausprobe an. Ob die obersten
Zeilen wirklich klicken statt das Fenster zu ziehen, sieht erst das Auge.

**Alles Optische:** ob `GameFontHighlightHuge` in die 70er Kopfzeile passt, ob
die Beschreibung bei y=-48 unter die Unterlängen gerät, ob 817x552 stimmig
wirkt, ob der 36er Einzug zu breit aussieht.

**Der überhängende Grund der Auswahlliste.** `WowStyle2`s
`common-dropdown-c-button` hängt 7 Einheiten über den Knopf hinaus
(`MenuTemplates.xml:22-23`) — kein Rückschritt, `WowStyle1` hatte denselben
Überhang, aber möglicherweise zu eng. Ebenso ist die Beschriftung von
`WowStyle2` zentriert statt linksbündig; Blizzard macht es im
Einstellungsfenster auch so, ob es hier gefällt, entscheidet das Auge.

**Der Haken läuft auf Skala 0,828**, damit die Zeile 24 hoch bleibt (die
Vorlage ist 30x29 und ihre Texturen tragen `useAtlasSize`, schrumpfen also
nicht mit). Dass das sauber aussieht, ist nicht geprüft. Eine 26er Zeile hätte
„ressourcen" und „aussehen" über die 440 gehoben.

### Offene Schuld

**Keine Gruppenköpfe in der Seitenleiste.** `Options_CategoryHeader_%d` liegt
bereit, aber `F.Seite(schlüssel, titel, beschreibung, aufbauen)` hat keinen
Gruppenparameter. Eine Gliederung „Allgemein / Module" wäre der nächste
Schritt — sie braucht eine Erweiterung der API.

---

## 0.9.1 — Das Fenster ließ sich nicht mehr verschieben

Ein Fehler aus 0.9.0, und zwar einer, den keine der 29 Gegenproben gesehen hat.

### Was passiert war

Der Ziehgriff bekam in 0.9.0 ausdrücklich die Ebene des **Fensters**:

```lua
local ebene = math.max(0, W.Zahl(W.Ruf(f.GetFrameLevel, f)) or 1)
W.Gelingt(kopf.SetFrameLevel, kopf, ebene)
```

Die Absicht war richtig — die Seitenleiste soll über dem Griff liegen, sonst
zieht ein Klick auf die obersten Zeilen das Fenster, statt die Seite zu wählen.
Der Weg war falsch: damit lag der Griff auch unter allem, was
`SettingsFrameTemplate` **selbst** anlegt. Und davon deckt eines die ganze
Fläche ab:

```xml
<Frame name="NineSlicePanelTemplate" inherits="NineSliceCodeTemplate"
       frameLevel="500" setAllPoints="true" virtual="true"/>
```
(`Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:381`)

Griff auf Ebene 1, ein Frame über die ganze Fensterfläche auf Ebene 500.

**Nötig war die Herabsetzung ohnehin nicht:** die Leiste setzt ihre Ebene
selbst und lag schon vorher darüber (601 gegen 605 in der heutigen Rechnung).
Richtig ist es andersherum — der Griff **über** die Vorlagenkinder, die Leiste
über den Griff.

`GRIFF_UEBER` ist mit 600 bewusst größer als jene 500. Ob `useParentLevel` in
`SettingsFrameTemplate` das geerbte `frameLevel="500"` wirklich überschreibt,
ist aus der XML nicht zu entscheiden — und eine Ebene, die in beiden Fällen
trägt, ist billiger als die Antwort.

### Die Reparatur hätte beinahe den nächsten Fehler erzeugt

Der Griff geht über die **volle Breite** und ist 88 hoch — der Schließknopf
sitzt mitten darin. Er behält die Ebene, die ihm die Vorlage gibt, und läge
damit unter dem Griff: nicht mehr klickbar.

Das `SetFrameLevel(ebene + 10)` dafür stand bisher **nur im Rückfall** — also
genau dort, wo es nicht nötig war, und nicht dort, wo es nötig ist. Jetzt in
beiden Fällen.

### Warum keine Prüfung das gesehen hat

Die Behauptung lautete „der Griff hat ein `OnDragStart`" — und das hatte er die
ganze Zeit. Der Mechanismus war intakt; erreichbar war er nicht. **Eine
Prüfung, die den Mechanismus misst statt der Erreichbarkeit, misst nicht, was
der Nutzer tut.**

Dazu kam eine Lücke in der Attrappe: die Vorlagenkinder entstanden **ohne
Ebene**. Eine Prüfung „mein Griff liegt darüber" hätte nichts gehabt, wogegen
sie messen könnte. Die Attrappe trägt die Zahlen jetzt so, wie sie in der XML
stehen — `NineSlice` auf 500, `Bg` auf 0
(`Blizzard_SettingsPanelTemplates.xml:6`).

Neu behauptet wird jetzt:

- Der Griff nimmt die Maus an und das Fenster ist beweglich.
- Ein ausgelöstes `OnDragStart` lässt `StartMoving` **am Fenster** ankommen.
- Jedes **flächendeckende** Vorlagenkind liegt unter dem Griff.
- Der Schließknopf liegt **über** dem Griff — er ist ausdrücklich
  ausgenommen, denn er sitzt mitten darin.
- Die Seitenleiste liegt über dem Griff.

Sechs Gegenproben, alle rot; die erste setzt den Fehler aus 0.9.0 wörtlich
wieder ein und wird gefunden.

### Was nicht belegt ist

**Dass `NineSlice` den Klick wirklich abgefangen hat.** In seiner XML steht
kein `enableMouse`, und ein Frame ohne das ist für Klicks durchlässig. Die
Belege reichen für „der Griff lag unter einem Frame, das die ganze Fläche
abdeckt" — nicht für „genau dieses hat ihn verschluckt". Die Reparatur hebt
den Griff über **alle** Vorlagenkinder und trägt deshalb unabhängig davon,
welches es war.

Bleibt es nach diesem Stand dabei, liegt es nicht an den Ebenen, und ich messe
an anderer Stelle weiter.

---

## 0.9.2 — Der Ressourcenbalken macht die Rundung mit

Er saß rechteckig in der unteren Ecke und ragte über die abgerundeten Ecken
hinaus. Der Lebensbalken macht sie seit jeher mit — der Ressourcenbalken holte
die Maske schlicht nicht ab.

### Der Weg kommt aus dem eigenen Vorgänger

dort, eingeführt mit dem Commit *„r277-beta-f1.2.0:
abgerundete Ecken und Schlagschatten"* — **eigener Code**, im Vorbild gibt
es das nicht. Nachgeprüft über `git log --diff-filter=A` und daran erkennbar,
dass die Datei durchweg deutsche Bezeichner trägt (`MaskeFormen`, `Maskieren`,
`InhalteMaskieren`).

Dort steht die Regel, auf die es ankommt:

```lua
local INHALTE = {
    "healthBar", "healthBarLoss", "powerBar", "powerBarLoss",
    "incomingHeal", "shieldBar", …
}
…
if w and w.GetStatusBarTexture then w = w:GetStatusBarTexture() end
Maskieren(w, maske, an)
```

**Eine** Maske je Knopf, und alles, was sie treffen kann, hängt sich daran —
nicht je Balken eine eigene. Und: bei einem StatusBar wird die **Fülltextur**
maskiert, nicht der Rahmen; ein Rahmen trägt keine Maske, wer ihn übergibt,
bekommt lautlos nichts.

### Was das in Sana hieß

Fast nichts — `A.Maske` merkt die Maske bereits am Elternteil
(`knopf.flaeche._sanaMaske`) und gibt dieselbe zurück. Lebens- und
Ressourcenbalken sind beide Kinder derselben Fläche, bekommen also automatisch
dieselbe Maskeninstanz, und `maske:An` hängt nie doppelt an. Es fehlte nur der
Abruf.

Maskiert werden jetzt: die Fülltextur des Ressourcenbalkens, sein Grund
dahinter (ein ungerundeter Grund schaut sonst unter dem gerundeten Balken
hervor), und jeder Punkt der Klassenressourcenleiste samt dessen Grund.

**Die Punkte brauchen einen zweiten Durchgang.** Sie entstehen erst in
`LeisteEinrichten`, und ihre Zahl hängt an Klasse und Spielweise — eine Maske,
die nur beim Anlegen gehängt wird, erreicht sie nie. Sie sitzen über dem
Balken; ist der aus, rutschen sie selbst an die Unterkante und brauchen die
Maske dann genauso.

### Prüfung

Gemessen wird nicht „hat irgendeine Maske", sondern **„hat dieselbe wie der
Lebensbalken"** — zwei eigene Masken wären zwei Radien, die auseinanderlaufen
können, und das sieht man erst im Spiel.

Eine Lücke fiel dabei auf und wurde geschlossen: die Punkteleiste war **nicht
geprüft**, weil der Priester der Prüfwelt keine Sekundärressource hat — die
Prüfung druckte nur eine Zeile und behauptete nichts. Sie stellt jetzt
Kombopunkte (Typ 4) und misst danach wirklich, und stellt die Welt hinterher
zurück.

Fünf Gegenproben, alle rot: keine Maske am Balken; Balken maskiert, Grund
nicht; eine eigene Maske statt der des Knopfes; der Rahmen statt der Fülltextur
maskiert; die Punkte nicht maskiert.

### Was nicht belegt ist

Wie es **aussieht**. Die Attrappe führt Masken als Liste, sie zeichnet nicht —
dass der Balken an der Rundung sauber abschneidet und nicht einen Pixel
daneben, sieht erst das Auge. Der Radius kommt aus derselben Einstellung wie
beim Lebensbalken, die beiden sollten also zueinander passen.

---

## 0.9.3 — Der Eckradius-Regler wirkte nicht mehr

Ein Fehler aus 0.9.2, und zwar aus genau der Änderung, die den Ressourcenbalken
die Rundung mitmachen ließ.

### Was passiert war

`MaskeStellen` im Ressourcenbalken las den Radius so:

```lua
local e = Einstellung(knopf.rahmen)      -- der RESSOURCEN-Abschnitt
local radius = W.Zahl(e.radius) or 4     -- dort gibt es kein radius → 4
…
maske:Radius(radius)
```

Der Radius gehört zu `aussehen`, nicht zu `ressourcen`. Dort fand sich keiner,
der Rückfall `4` griff — und weil es **eine gemeinsame Maske je Knopf** ist, zog
der Ressourcenbalken sie stur auf 4 zurück, unmittelbar nachdem der
Lebensbalken sie auf den eingestellten Wert gebracht hatte. Die Modulreihenfolge
entschied, und der Ressourcenbalken läuft später.

Der Regler schrieb also korrekt in die Datenbank, die Grundform zog auch nach —
aber die Balken, die man sieht, blieben eckig. Der Regler schien tot.

### Der Weg zum Befund

Der Trockenlauf zeigte zuerst **nichts**: die Kette schien zu tragen. Erst die
neue Behauptung „der Eckradius kommt am Knopf an" machte ihn sichtbar, und die
Spur lief über `print`-Ausgaben in beiden Modulen:

```
DBG leben/spieler     radius=11   ← der Lebensbalken setzt den gestellten Wert
DBG ressource/spieler radius=4    ← der Ressourcenbalken zieht ihn zurück
```

Zwei eigene Fehlschläge auf dem Weg dorthin, beide lehrreich: der erste Versuch
maß den Knopf eines **anderen** Rahmens als den, den die Seite gerade stellte,
und meldete darum einen Fehler, wo keiner war. Und die Attrappe schaltet `print`
stumm (`welt.print`), weshalb die ersten Diagnoseausgaben spurlos verschwanden.

### Die Korrektur

Der Ressourcenbalken holt den Radius aus `aussehen` — wie der Lebensbalken —
und **setzt ihn nicht mehr**; er gibt ihn nur noch als Anfangswert mit, falls er
die Maske als Erster anlegt.

Dazu eine zweite Verteidigungslinie in `A.Maske(eltern, radius)`: ein `radius`
von `nil` lässt den vorhandenen Wert jetzt **unberührt**. Wer sich nur anhängt,
muss den Radius nicht kennen — und kann ihn damit auch nicht versehentlich
überschreiben.

**Die Regel, die dahintersteht** — dieselbe wie in 0.9.2, nur eine Stufe
weiter gedacht: eine Maske je Knopf heißt auch **ein** Radius. Wer sich
anhängt, bestimmt ihn nicht.

### Zwei neue Behauptungen

1. *Der Eckradius kommt am Knopf an.* Gemessen an beiden Enden — Maske und
   Grundform des gestellten Rahmens — und zugleich daran, dass der Knopf eines
   anderen Rahmens sich **nicht** mitändert. Bis hierher war nur geprüft, dass
   der Regler in die Datenbank schreibt.
2. *Nur das Aussehen bestimmt den Eckradius.* Für **jeden** Knopf muss der
   Maskenradius dem eingestellten Wert seines Rahmens entsprechen. Diese Regel
   ist allgemein und fängt auch den nächsten Mitschreiber, nicht nur den von
   damals — eine Mutation, die irgendwo wieder `maske:Radius(4)` einsetzt, wird
   rot.

Die Gegenprobe, die den Fehler aus 0.9.2 wörtlich wieder einsetzt, schlägt an.

### Was dabei offen bleibt

Die Härtung in `A.Maske` gegen `nil` ist **Vorsorge**, keine Reparatur: solange
alle Aufrufer den richtigen Radius übergeben, ändert sie nichts, und eine
Gegenprobe dafür läuft folgerichtig ins Leere. Sie steht da für den nächsten
Aufrufer, der sich nur anhängen will.

---

## 0.10.0 — Sechs Vorlagen, Schriftgröße, Texturen, Minimapknopf

Vier Wünsche in einer Runde, dazu eine Frage, die ich ehrlich mit „nein"
beantworten musste.

### Zuerst: der Skill des Vorgängers wurde nicht genutzt

Der Nutzer fragte, ob der Skill verwendet wird, den wir im Lauf des
Vorgängerprojekts aufgebaut haben. Antwort: **nein** — bis zu dieser Runde nicht.
Die Quellen des Vorgängers wurden gelesen, als es um die Rundung ging (0.9.2), der Skill
selbst aber nie geladen. Das ist nachgeholt, und der Auftrag gilt ab jetzt:
eigener Code des Vorgängers, der für Sana taugt, wird verwendet statt neu erfunden.

### Sechs Vorlagen statt zwei

> „ich kann im Designer nur Charakterrahmen und Gruppe auswählen, kein Ziel,
> ZielDesZiels und Pet"

`V.ARTEN` ist jetzt eine **Kopie von `Sp.RAHMEN`** — dieselben sechs Schlüssel,
die die Einstellungen seit 0.8.0 führen: `spieler`, `ziel`, `zielziel`,
`fokus`, `begleiter`, `gruppe`. Keine zweite Liste von Hand. Jeder Rahmen hat
sein eigenes Indikator-Layout.

**Die Wanderung** kopiert die alte „charakter"-Vorlage in alle fünf
Charakterrahmen — über `Auffuellen`, **nie** per Zuweisung: fünf Vorlagen, die
auf dieselbe Tabelle zeigen, wären ein Fehler, den man erst bemerkt, wenn eine
Änderung überall erscheint. Dafür steht eine eigene Prüfung, und eine zweite
verlangt, dass sie bei einer Zuweisung auch wirklich anschlägt.

**Der Faktor `mass` ist mitgewandert, nicht geblieben.** Er existierte nur,
weil fünf Rahmen eine Vorlage teilten (0,78 für die kleinen). Mit sechs
Vorlagen wäre er eine **zweite Quelle für dieselbe Zahl** — der Designer zeigte
140 und der Rahmen wäre 109 breit. Er wird einmalig in die Maße eingerechnet,
und zwar nur in die, die wirklich aus der alten Vorlage kommen.

**`knopf.art` ist weg.** Mit sechs Vorlagen benennt „charakter" keine Vorlage
mehr; ein Knopf mit `art = "charakter"` bekäme eine leere Indikatorenliste.
Die einzige Frage, die `art` zuletzt noch beantwortete — „braucht dieser Rahmen
eine Klassenressourcenleiste?" — ist eine Frage über den **Rahmen** und heißt
jetzt `Sp.IstEinzel(rahmen)`. `Sp.RahmenZuArt` fiel mit: es wäre die Identität
geworden, und ein Name, der nur durchreicht, wird irgendwann wieder mit
Bedeutung gefüllt.

### Schriftgröße

Ein zweites Feld in `V.FELDER`, mit Regler im Designer. **0 heißt „Größe des
Schriftobjekts"**, damit alles Bestehende unverändert aussieht.

Der Weg ist `region:SetFontHeight(h)` am **FontString** — belegt in
`SimpleFontAPIDocumentation.lua` („Preserves all flags, does correct height
conversion due to fixedHeight") und von Blizzard selbst so benutzt:
`Blizzard_UnitFrame/Shared/CompactUnitFrameUtil.lua`, `ScaleFontString`. Die
Datei ist in beiden Bäumen byte-gleich.

**Nie am Schriftobjekt.** `Blizzard_AccessibilityTemplates/TextSizeManager.lua`
ruft `fontData.object:SetFontHeight(...)` und ändert damit *absichtlich* jeden
Text im Spiel, der dieses Objekt benutzt. Eine Prüfung hält fest, dass
`GameFontHighlightSmall` seine Größe behält.

Die Designerseite wuchs dadurch von 348 auf 358 von 372 — ohne neue Reihe: die
Schriftwahl-Reihe trägt jetzt „Schrift | Größe", der feste Text ist in die
freie rechte Hälfte der Überschriftsreihe gewandert.

### Balkentexturen: 6 → 13, und geprüft statt geraten

Glatt · Schlachtzug · Statusbalken · Zielfenster · Fähigkeiten · Ressource ·
Zauberbalken · Abklingleiste · Beruf · Fortschritt · Schild · Absorption ·
Schildgitter. Erst die ruhigen Flächen — für einen Heilerbalken das
Brauchbarste —, dann die Verläufe, zuletzt die Muster.

**Das Entscheidende ist nicht die Liste, sondern das Netz darunter.** Ein Pfad,
den es nicht gibt, wirft nicht: die Fläche bleibt einfach leer. Darum wird
jeder Eintrag beim ersten Bedarf **gefragt**:

- Atlanten über `C_Texture.GetAtlasInfo` (`MayReturnNothing` — die einzige
  Existenzprüfung, die es gibt; für Dateipfade gibt es keine).
- Jede Füllung über den Rückgabewert von `SetStatusBarTexture`, das mit
  `Nilable = false` dokumentiert ist und darum **immer** etwas zurückgibt.

Wer durchfällt, **erscheint gar nicht erst** in der Liste. Fällt alles durch,
bleibt „Glatt" — und der Knopf wird trotzdem gebaut.

Dazu die Kachelung: `AtlasInfo.tilesHorizontally` →
`GetStatusBarTexture():SetHorizTile(true)`, genau wie Blizzard es in
`Blizzard_UIWidgetTemplateBase.lua:907-917` macht. Ohne das wird ein
kachelbarer Atlas über die Breite gestreckt.

**`StatusBar:SetStatusBarAtlas` gibt es nicht** — null Treffer in beiden
Bäumen. Atlanten gehen über `SetStatusBarTexture(name)`.

Die drei Rund-TGA sind aus der Liste: das sind **Masken**, keine Füllungen.
Abgerundet wird über `A.Maske`.

Und eine Kleinigkeit mit Folgen: die Schreibweise bleibt `WHITE8x8`, nicht
`WHITE8X8`. Der gespeicherte Wert jedes bestehenden Nutzers lautet so, und die
Auswahl vergleicht zeichengleich — mit großem X hätte jeder plötzlich den rohen
Pfad statt „Glatt" gesehen.

### Minimapknopf

`Oberflaeche/Minimapknopf.lua`, **keine fremde Zeile** — kein LibDBIcon, kein
LibStub. Platte aus `ui-hud-minimap-button`, Symbol `roleicon-tiny-healer`,
beides Blizzards eigene Atlanten, beide Clients belegt; am Kreis ziehbar, der
Winkel wird gespeichert.

Links öffnet die Einstellungen, **rechts gibt die Rahmen frei** — das Fenster
liegt genau dort, wo die Rahmen stehen, und wer sie anordnen will, braucht den
Schalter *ohne* das Fenster davor.

`GetMinimapShape` gibt es **nicht** (null Treffer in beiden Bäumen) — das ist
eine Verabredung unter Addons, keine Spiel-API, und wird darum nicht benutzt.
Gerechnet wird der Kreis.

Abschaltbar über einen Haken auf der Seite „Anordnen" (die hatte mit 122 von
440 die meiste Luft) und über `/sana minimap an|aus`. Beim Abschalten wird
`false` geschrieben, **nie `nil`** — sonst holt `Auffuellen` ihn zurück.

### Eine Trennung, die eine Runde zu spät kam

`A.Atlas` beantwortete zwei Fragen auf einmal: „gibt es den Atlas?" und „taugt
er als Füllung?". Für Balken ist die zweite richtig — eine Scheibengrafik über
beliebige Breite gezogen sieht falsch aus. Für einen **Knopfhintergrund** ist
sie falsch: der *darf* eine Scheibengrafik sein. Hätte `ui-hud-minimap-button`
im Spiel `sliceData`, wäre der Knopf grundlos auf seinen Rückfall gefallen,
obwohl es den Atlas gibt.

Jetzt getrennt: `A.Atlas` fragt nur nach Existenz, `A.Fuellatlas` nach
Tauglichkeit. Die Attrappe gibt der Minimap-Platte dafür ausdrücklich
`sliceData` — ohne das lief der Knopf durch denselben Zweig wie eine flache
Grafik und der Unterschied war unprüfbar.

### Neue Befehle

```
/sana texturen            welche Balkentexturen dieser Client trägt
/sana minimap             Zustand des Knopfes
/sana minimap an|aus      ein- und ausschalten
```

### Prüfung

Neun Durchläufe (neu: `minimap_dry.lua`), 0 Fehlschläge in allen sechs
Varianten. **Über 40 Gegenproben** aus drei Strängen, dazu dreizehn von mir
unabhängig nachgesetzte.

Drei Attrappenfunde, alle derselben Art — **eine Attrappe, die anders antwortet
als das Spiel, prüft nichts**:

- `IsProtected` gab, wie jede unbekannte Verb-Methode, **sich selbst** zurück
  — also eine Tabelle, also „wahr". Jede Prüfung nahm damit den Kampfweg, und
  der gewöhnliche Weg lief auf keinem Lauf.
- `SetStatusBarTexture` gab **nichts** zurück. Damit wäre jede Textur
  durchgefallen, die Auswahl hätte immer nur „Glatt" gezeigt — und wäre grün
  gewesen. Eine Attrappe, die *weniger* zurückgibt als das Spiel, prüft
  genauso wenig wie eine, die mehr kann.
- `GetEffectiveScale` gab pauschal 1, womit die Umrechnung Zeiger → Rahmenmaß
  auf keinem Lauf zu sehen war.

Dazu ein Fund in einer Prüfung selbst: eine Behauptung „Modulvorgabe ==
Kernvorgabe" war **blind**, weil der Abschnitt schon in `SanaDB` steht und
`Auffuellen` nichts überschreibt. Ersetzt durch eine Textprüfung — der
Vorgabepfad darf nur in **einer** Datei stehen. Sie fand sofort zwei weitere
Abschriften, nach denen niemand gesucht hatte.

### Was nicht belegt ist

**Wie die Texturen aussehen.** Das ist die größte Lücke. In den Quellbäumen
liegt kein einziges Bild — nur Namen und Verwendung. „Glatt mit Glanzkante",
„sanfter Verlauf", „Muster" ist aus Namen und Fundstelle **geschlossen**, nicht
gesehen. Prüfwerkzeug ist allein die Vorschau im Spiel.

**Welcher Atlas wirklich kachelt.** `tilesHorizontally` steht in der
Atlasdatenbank des Clients, die in keinem Quellbaum liegt. Sana *fragt* zur
Laufzeit — das ist der tragende Teil; die Werte in der Attrappe sind erfunden.
`/sana texturen` nennt es je Eintrag.

**`Interface\Buttons\WHITE8x8` kommt in keinem der beiden Quellbäume vor.** Der
einzige Beleg ist, dass Sana damit läuft. Als Rückfall steht es ungeprüft in
der Liste — eine leere Auswahl wäre schlechter.

**Ob `SetStatusBarTexture` für einen formal gültigen, aber fehlenden Dateipfad
`false` gibt.** Vermutlich nicht. Für Atlanten ist `GetAtlasInfo` die scharfe
Prüfung; für Dateien gibt es keine.

**Wie der Minimapknopf sitzt** — ob 25 Einheiten und 6 Abstand ihn auf den
Zierring legen oder halb darüber, ob `roleicon-tiny-healer` in 15×15 lesbar
ist. Nur im Spiel.

**Ob `SetFontObject` eine mit `SetFontHeight` gesetzte Höhe wieder abräumt.**
Dazu steht in keiner Doku ein Wort, und Blizzard tut es nirgends. Der Weg hängt
darum nicht davon ab: es wird **immer** eine Höhe gesetzt, bei 0 die gemessene
Grundgröße.

---

## 0.11.0 — Schlagschatten und Glanzkante

> „wir hatten im Vorgänger noch einen Schatteneffekt und die Glanzkante"

Gemeint ist der **eigene Vorgänger** des Nutzers, Commit
„r277-beta-f1.2.0: abgerundete Ecken und Schlagschatten" — nicht
Vorbild, in dem es beides nie gab. Dieselbe Quelle hat Sana schon die
Neun-Teile-Masken geliefert (0.4.1) und die Regel „eine Maske je Knopf"
(0.9.2). Übernommen ist die **Technik**, nicht die Datei: in Sanas Begriffen
neu gebaut, mit Sanas Radiusbereich und Sanas Kampfaufschiebung.

### Die Glanzkante

Zwei Texturen oben auf dem Lebensbalken, in `Module/Lebensbalken.lua`:

- `glanzLinie` — ein Bildpunkt hoch, über die volle Breite, weiß,
  Deckkraft `0,7 · Stärke`.
- `glanzSchimmer` — von der Oberkante bis zur Mitte, oben hell
  (`0,24 · Stärke`), nach unten auslaufend.

**Die Stärke des Schimmers steht in der Scheitelfarbe, nicht im Verlauf.** Der
Verlauf läuft immer von Alpha 0 unten auf 1 oben, `SetVertexColor` trägt die
`0,24 · Stärke`; beides multipliziert sich, das Bild ist dasselbe. Der
**Fehlschlag** ist ein anderer: schluckt eine Maske den Verlauf, wäre die
Stärke im Verlauf ein deckendes Weiß über der halben Balkenhöhe — mit der
Stärke in der Scheitelfarbe ist derselbe Fall ein gleichmäßiger Hauch von
24 %. Falsch, aber nicht kaputt. Die Gegenproben dazu schlagen an: Stärke
zurück in den Verlauf, Scheitelfarbe weggelassen, Scheitelfarbe nicht weiß.

**Beide tragen die Knopfmaske**, sonst stünden sie über die runden Ecken
hinaus. Geholt wird sie mit `A.Maske(knopf.flaeche)` **ohne Radius** — seit
0.9.2 gibt es eine Maske je Knopf, und wer sich nur anhängt, bestimmt ihren
Radius nicht. Genau dieser Fehler hat damals den Regler „Eckradius" scheinbar
wirkungslos gemacht.

**`SetGradient` ist belegt, nicht vermutet.**
`Blizzard_APIDocumentationGenerated/SimpleTextureBaseAPIDocumentation.lua`,
Zeile 439 in **beiden** Quellbäumen zeichengleich (forever 1.60.1.70009,
retail 12.1.5.70688):

```
Name = "SetGradient", SecretArguments = "AllowedWhenUntainted",
orientation (Orientation), minColor / maxColor (colorRGBA, Mixin = "ColorMixin")
```

Drei Folgerungen daraus:

1. **Kein `Returns`-Block** → die Funktion gibt nichts zurück. Also
   `W.Gelingt`, nicht `W.Ruf`. Die Gegenprobe (`W.Ruf` eingesetzt) schlägt an:
   der Schimmer bliebe unsichtbar, obwohl der Aufruf lief — derselbe Fehler
   wie bei den Farbkurven in 0.4.0.
2. **`Mixin = "ColorMixin"`** → die Farben sind Objekte aus `CreateColor`
   (beide Bäume: `Blizzard_SharedXMLBase/Color.lua:3`), nicht `r, g, b, a`.
   Die Attrappe wirft jetzt bei allem anderen.
3. **Welches Ende oben liegt, sagt die Doku nicht** — Blizzards eigener Code
   sagt es: `Blizzard_NamePlates.lua`, `SetUnderlineColor` (forever Zeile 655,
   retail Zeile 640) setzt `Top` durchsichtig, `Bottom` voll und den Seiten
   `SetGradient("VERTICAL", <voll>, <Alpha 0>)`. **`minColor` ist unten,
   `maxColor` oben.**

**Rückfall:** fehlt `SetGradient` oder `CreateColor`, bleibt der Schimmer aus
und nur die helle Linie steht. Die Linie *ist* die Glanzkante, der Schimmer
die Zugabe. Ein deckendes Weiß über der halben Balkenhöhe wäre kein Rückfall,
sondern ein Fehler. `/sana leben` nennt den Grund.

### Der Schlagschatten

`A.Schatten(ziel, optionen)` in `Kern/Aussehen.lua` — dort, wo schon
`A.Maske`, `A.Rundrahmen`, der Radiusbereich, die Dateipfade und
`A.KannRunden()` liegen. `Module/Grund.lua` hängt ihn an den Knopf und sagt
nur noch *wann* und *wie stark*; es ist dasselbe Modul, das den runden Grund
unter dem Knopf führt, denselben Abschnitt `aussehen` liest und dieselbe
Kampfaufschiebung schon hat.

Ein eigener Rahmen, der den Knopf um `SCHATTEN = 7` überragt und um
`VERSATZ = 2` nach unten gerückt ist, **eine Ebene unter dem Knopf**, mit
einer Neun-Teile-Grafik und `SetTextureSliceMargins(m, m, m, m)`,
`m = SCHATTEN + VERSATZ + Radius`. **Zwei Lagen** derselben Grafik, damit
Stärken über 100 % gehen — eine Textur kann nicht mehr als Deckkraft 1.

Drei Abweichungen von der Vorlage, jede mit Grund:

- **Ein- und Ausschalten über Alpha, nicht `Show`/`Hide`.** Der
  Schattenrahmen ist ein Kind des geschützten Knopfes und erbt dessen Schutz;
  `Show`/`Hide` darauf ist im Kampf gesperrt. Der Vorgänger ruft es trotzdem — das
  ist genau die Falle, die `Kern/Kampf.lua` sonst abfängt.
- **`EnableMouse(false)`** ausdrücklich. Der Schatten ragt sieben Einheiten
  über den Knopf und liegt damit über den Nachbarn.
- **Angelegt wird erst beim Einschalten.** Ein Schlachtzug hat 40 Knöpfe, die
  Vorgabe ist aus.

**`SchattenRund00.tga` gibt es nicht.** Bei Radius 0 ist der Kasten eckig, und
das ist Texel für Texel `SchattenEckig.tga`. Zwei Namen für eine Grafik wären
zwei Wahrheiten.

### Die Grafiken: 64 × 64, und warum

`Media/Rund/Grafiken_erzeugen.py` erzeugt sie jetzt mit — **nicht** die
Dateien des Vorgängers übernommen, die passen nicht: dort sind nur die Radien 2
bis 10 vorgesehen, Sana erlaubt 0 bis 16.

Der Neun-Teile-Rand ist `SCHATTEN + VERSATZ + Radius`, also höchstens
`7 + 2 + 16 = 25` Texel je Seite. Die Datei muss darum **mehr als
2 · 25 = 50** Texel breit sein, sonst überlappen linker und rechter Rand und
es bleibt keine Mitte zum Dehnen. **64** ist die nächste Zweierpotenz darüber
(die Masken sind 32) und lässt im schlimmsten Fall ein Mittelband von 14
Texeln. Der Vorgänger hatte 48 bei Rand 19 — ab Radius 15 wäre `2 · rand = 48` und
die Mitte weg.

17 Dateien, je 16 402 Byte (18 Byte Kopf + 64 · 64 · 4), schwarz mit
Alphakanal, innen leer. **Die 34 Masken sind byteweise unverändert** — geprüft
über MD5 vor und nach dem Lauf.

### Die Seite „Schatten und Glanz"

Vier Einstellungen **je Rahmen** im Abschnitt `aussehen`: `schatten`,
`schattenStaerke`, `glanz`, `glanzStaerke`. Die beiden `false` stehen
ausdrücklich in den Vorgaben — `Auffuellen` zieht nur fehlende Schlüssel nach.

**Warum eine eigene Seite:** „Aussehen" steht bei **414 von 440** nutzbaren
Einheiten (gemessen, nicht gerechnet). Eine Reihe aus Haken und Regler kostet
54, eine Überschrift 28 — zwei Reihen, zwei Überschriften und ein Trenner sind
180. Ein Aufklappabschnitt hätte ein neues Mittel im Baukasten gebraucht, das
`inhalt._sanaY` rückwärts aufrollt; „Aussehen" umzubauen hätte bekannte
Bedienelemente verschoben und höchstens 54 Einheiten gewonnen. Eine Seite
kostet eine Leistenzeile (20 + 2 von 452) und baut erst beim Öffnen.

Danach messen die neun Seiten: gruppe 210, aussehen **414 (unverändert)**,
schatten **306**, anordnen 246, designer 64, ressourcen 429, auren 404,
aurenarten 405, aggro 391 — alle von 440.

### Prüfung

Neun Durchläufe, 0 Fehlschläge in sieben Varianten (beide TOC, `KARG`,
`KEINEAUREN`, `OHNEFONT`, `LEERFONT`). Neu: Abschnitt 2c (Schatten und Glanz),
2d (Rückfall ohne Verlauf), 2e (Client ohne Neun-Teile-Grafik), 7b2 (die neue
Seite über die Oberfläche), 5c in `gerippe_dry.lua` (die Grafiken liegen da und
sind gültige TGA) und ein Kampfteil in Abschnitt 10.

**23 von 26 Gegenproben schlagen an.** Die drei, die es nicht tun, stehen
unten — benannt, nicht verschwiegen. Dazu **19 eigene Gegenproben** gegen
denselben Stand, unabhängig von jenen 26 gesetzt: Schattenebene, Maus,
Versatzrichtung, zweite Lage, Radius im Neun-Teile-Rand, `SchattenRund00`
statt `SchattenEckig`, Ebene der Glanzkante, Maskenradius vom Anhänger
gesetzt, Verlauf verdreht, Stärke ignoriert (Linie und Schimmer),
Kampfaufschiebung weggelassen, `F.Haken` schreibt `nil`, beide Seiten lesen
statt der Rahmenwahl fest „gruppe", die vier Vorgaben fehlen in
`Kern/Speicher.lua`, und die drei neuen zur Scheitelfarbe. **19 von 19
schlagen an.**

Drei Attrappenfunde, wieder derselben Art:

- **`SetGradient` fiel an den Mitschreiber** und gab höflich `self` zurück —
  damit wäre jede Prüfung „trägt der Verlauf?" mit „ja" durchgegangen, und ein
  Aufruf mit `r, g, b, a` statt `CreateColor` wäre still unsichtbar geblieben.
  Jetzt wirft die Attrappe bei allem, was kein `ColorMixin` ist, und gibt
  nichts zurück.
- **`IsMouseEnabled` gab für jede Art „aus".** Im Spiel nimmt ein `Button`
  von sich aus Maus an, ein `Frame` nicht. Ohne diesen Unterschied liesse sich
  nicht prüfen, dass der Schatten die Maus wirklich abgeschaltet hat.
- **`CreateTexture` warf Ebene und Unterebene weg.** „Liegt die Glanzkante
  über der Füllung, der Schatten im Hintergrund?" war damit nicht zu stellen.

Dazu ein neues Mittel, `welt.ohneMethode = {Name = true}`: ein Client, dem
**eine** Methode fehlt. Ohne das lässt sich kein Rückfall prüfen, der an
`type(obj.Irgendwas) ~= "function"` hängt — der Mitschreiber gibt für jeden
Verbnamen eine Funktion zurück, und damit ist jede solche Frage immer „ja".
Erst damit war `A.KannRunden() == false` überhaupt in einem Lauf zu erreichen.

### Was nicht belegt ist

**Wie der Schatten aussieht.** Die Deckkraft läuft über einen Gauss mit
`sigma = SCHATTEN / 3`, die Form ragt `AUSDEHNUNG = 1` über den Kasten — das
sind die Zahlen des Vorgängers, und dass sie dort gut aussahen, ist der einzige
Beleg. Ob 7 Einheiten bei einem 140 × 46 großen Knopf zu viel sind, sieht nur
das Auge.

**Ob die Neun-Teile-Technik auf einer gewöhnlichen Textur genauso trägt wie
auf einer Maske.** `A.KannRunden()` probt sie auf einer `MaskTexture`; der
Schatten benutzt sie auf einer normalen. `SetTextureSliceMargins` steht für
`SimpleTextureBase` in beiden Bäumen (Zeile 622), die Maske ist der schwerere
Fall — aber geprüft ist nur der schwerere.

**Ob ein fehlender Dateipfad auffällt. Nein.** `SetTexture` wirft nicht, die
Fläche bleibt leer. Der einzige Schutz ist Abschnitt 5c im Trockenlauf: die 17
Grafiken liegen im Repo, haben 16 402 Byte und einen gültigen TGA-Kopf. Geht
eine beim Verteilen verloren, sieht man im Spiel einen Knopf ohne Schatten und
keinen Fehler.

**Ob `Show`/`Hide` auf dem Schattenrahmen im Kampf wirklich geworfen hätte.**
Der Weg über Alpha umgeht die Frage. Dass Geometrie und `Show`/`Hide` auf
einem geschützten Rahmen gesperrt sind, ist belegt; dass der Schutz sich über
Elternschaft erbt, auch — ob dieser Rahmen danach *als geschützt zählt*, ist
nur im Spiel messbar.

**Ob `SetGradient` auf einer maskierten Textur wirkt.** Masken und Verlauf
treffen hier zum ersten Mal in Sana aufeinander. Beide sind einzeln belegt,
ihr Zusammenspiel nicht — und es ist auch nicht abzuschauen: in **beiden**
Quellbäumen trägt keine einzige Textur beides. Gesucht wurde nach allen
Aufrufstellen von `SetGradient` (7 Dateien forever, 14 retail) und allen
`<Gradient>`-Blöcken in XML; die Schnittmenge mit `AddMaskTexture` bzw.
`MaskedTextures` ist auf Texturebene **leer**. Darum trägt die Scheitelfarbe
jetzt die Stärke (siehe oben) — wirkt der Verlauf nicht, ist das Ergebnis
schwächer, nicht falsch.

Nebenbei ein zweiter Beleg für die Reihenfolge der Farben:
`Blizzard_SharedXML/MarchingAnts.lua` setzt den Seiten und den Ecken
`SetGradient(richtung, endColor, startColor)` und oben/unten
`(richtung, startColor, endColor)` — dieselbe Umkehrung wie bei
`SetUnderlineColor`, also `minColor` unten.

### Offene Schuld: drei Gegenproben, die nicht anschlagen

1. **„Beim Abschalten `false`, nie `nil`."** Schreibt die Seite `nil`, bleibt
   der Lauf grün. Grund: `Module/Grund` und `Module/Lebensbalken` füllen ihre
   eigenen Vorgaben über dieselbe Tabelle auf, und die tragen `false`. Die
   Regel hat ihre Zähne erst, wo die **Vorgabe `true`** ist (`minimap.an`,
   `randAn`). Sie wird hier trotzdem eingehalten, damit ein späteres Umdrehen
   der Vorgabe nicht still jeden abgeschalteten Schalter zurückholt. Dass die
   vier Schlüssel in `Kern/Speicher.lua` **dastehen**, ist dagegen scharf
   geprüft — über `RahmenAuffuellen` auf einer leeren Datenbank, damit die
   Modulvorgaben die Lücke nicht zudecken.
2. **Die Reihenfolge `MaskeStellen` vor `GlanzStellen`.** Wer sie tauscht,
   bricht nichts: die Glanzkante holt `A.Maske` ohne Radius, und
   `MaskeStellen` stellt die vorhandene Maske gleich danach richtig. Die
   Reihenfolge ist Vorsorge, keine Abhängigkeit — und das steht jetzt im Code,
   damit niemand sie für geprüft hält.
3. **`EnableMouse(false)` weggelassen.** Ein `Frame` nimmt von sich aus keine
   Maus an, die Zeile ist also im Spiel folgenlos. Die Probe fängt dafür die
   wirklichen Gefahren: `EnableMouse(true)` und ein `Button` an dieser Stelle
   schlagen beide an.

## 0.12.0 — Klickzauber je Rahmen

> „jetzt die klick-zauber auch hier muss jeder Frame mit einer eigenen Liste
> konfigurierbar sein"

`Klick/Klickzauber.lua` war bis 0.11.0 das letzte Stück, das **global** war —
und das einzige, das **gar nichts speicherte**: `belegung` war eine Tabelle im
Dateigültigkeitsbereich, zwei Vorgabezeilen darin, keine Oberfläche. Wer einen
Heilzauber auf Umschalt+Links legen wollte, konnte das nur im Code.

Jetzt liegt die Belegung unter

    SanaDB["rahmen"][<rahmen>]["klick"]["liste"]

und jeder Knopf bekommt die Liste **seines** Rahmens (`knopf.rahmen`). Damit
sind alle Bereiche je Rahmen getrennt; `Sp.BEREICHE` hat fünf Einträge.

**Eine Wanderung braucht es nicht**, und das steht als Kommentar im Code: die
alte Belegung stand nie in `SanaDB`. Es gibt keinen alten Schlüssel, der
umzuziehen wäre — wer danach sucht, sucht umsonst. Eine Gegenprobe hält fest,
dass `Sp.Wandern` einen von Hand eingetragenen Abschnitt `klick` **nicht**
anfasst.

### Ein Zauber wird über Makrotext gewirkt, nicht über `type="spell"`

```
type<N>      = "macro"
macro<N>     = nil
macrotext<N> = "/cast [@mouseover,nodead] <Zaubername>\n/stopspelltarget"
```

Das ist der Weg aus dem **eigenen Vorgänger** des Nutzers,
dort — im Vorbild gab es ihn
nicht. Dieselbe Quelle hat Sana schon die Neun-Teile-Masken geliefert (0.4.1),
die Regel „eine Maske je Knopf" (0.9.2) und Schatten samt Glanzkante (0.11.0).
Übernommen ist die **Technik**, nicht die Datei: in Sanas Begriffen neu gebaut,
mit Sanas Wertebereichen und Sanas Kampfaufschiebung.

Zwei Gründe, beide im Vorgänger kommentiert und in Blizzards Code nachzulesen:

1. `type="spell"` ruft `CastSpellByName(spell, unit)`
   (`Blizzard_FrameXML/SecureTemplates.lua:396-405`). Trifft der Zauber sein
   Ziel nicht — zu weit weg, ungültig —, bleibt der Zeiger in der Zielauswahl
   stehen („blaue leuchtende Hand"). Der Vorgänger nennt das wörtlich als Grund,
   es **nicht** zu nehmen.
2. `/stopspelltarget` bricht genau diese Zielauswahl ab. Der Kommentar dort:
   `--! NOTE: cancels the "blue glowing hand" cursor`.

**Die Einheit ist `@mouseover` auf beiden Clients.** Im Vorgänger hängt das an
`isRetail`, und `isRetail = isForever or ...` —
auf Forever ist es also `@mouseover`, und dort läuft der Vorgänger.

**`macro<N>` und `macrotext<N>` nie zusammen.** `SECURE_ACTIONS.macro`
(`SecureTemplates.lua:450-468`) nimmt `macro<N>`, **wenn** es da ist, und sieht
`macrotext<N>` nur sonst an. Zwei gesetzte Werte hießen also: der Makrotext ist
still folgenlos. Die Gegenprobe (beide setzen) schlägt an.

### Gespeichert wird die Kennung, gewirkt wird über den Namen

`C_Spell.GetSpellInfo(spellIdentifier)` ist **`MayReturnNothing`**
(`Blizzard_APIDocumentationGenerated/SpellDocumentation.lua:399-414`) und gibt
**eine Tabelle** `SpellInfo` mit dem Feld `name` (`:1166-1178`), nicht mehrere
Werte. Es ist zugleich die **einzige Existenzprüfung**, die es für eine
Zauberkennung gibt — darum `W.Ruf` davor, und „nichts zurück" heißt „diesen
Zauber gibt es hier nicht".

Gespeichert wird die **Kennung**: eindeutig und prüfbar. Ein Name ist es nicht
— zwei Zauber dürfen gleich heißen, und er ist sprachabhängig. In den Makrotext
geht der **Name**, weil in der Doku des Arguments wörtlich steht: „Spell ID,
name, name(subtext), or link; **Using name will always check for an override on
that spell**". Ein ersetzender Zauber wird damit mitaufgelöst.

`C_Spell.GetOverrideSpell(id)` (`:189-203`) gibt die ersetzende Kennung oder
**die hineingegebene** zurück („Returns the spellID passed in if there is no
override"). Das benutzt nur die **Anzeige** (`-> Ersatzname` auf der Seite und
im Bericht), nie der Makrotext — die Gegenprobe „Ersatzzauber in den Makrotext"
schlägt an.

`tot = true` dreht `nodead` auf `dead` um. Damit ist ein
Wiederbelebungszauber belegbar, **ohne** dass Sana eine Liste solcher Zauber
pflegen muss — und das ist der ganze Grund für das Feld.

### Blizzards eigener Klick-Handler liegt VOR unseren Attributen

Das ist eine echte **Grenze** dieses Entwurfs. Sie wird benannt, nicht
umgangen: Blizzards Handler ist geschützt.

`SecureUnitButtonTemplate` setzt `<OnClick function="SecureUnitButton_OnClick"/>`
(`Blizzard_FrameXML/SecureTemplates.xml:21-25`), und Sanas Knopf erbt die
Vorlage (`Rahmen/Knopf.xml`). `SecureUnitButton_OnClick`
(`SecureTemplates.lua:841-875`, in beiden Bäumen) fragt **zuerst**
`C_ClickBindings.GetBindingType(button, modifiers)`:

- Antwort `Spell`, `Macro` oder `PetAction` → `ExecuteBinding` und **`return`**.
  Unsere Attribute kommen für diese Taste+Zusatztaste **nie** zum Zug.
- Ist unser `type` gleich `target`, `menu` oder `togglemenu` und die Antwort
  `None`, **tut der Klick gar nichts**:
  `local expectBinding = type == "target" or type == "menu" or type == "togglemenu"; if expectBinding and bindingType == Enum.ClickBindingType.None then return; end`
- Alles andere geht normal über `SecureButton_GetModifiedAttribute`.

Darum listet `/sana klick` die Bindungen des Spielers mit auf
(`C_ClickBindings.GetProfileInfo`, `ClickBindingsConstantsDocumentation.lua:32-40`)
und sagt den Satz dazu: eine eigene Zauber-, Makro- oder Begleiterbindung
**gewinnt**, und `ziel`/`menue` brauchen dort eine `Interaction`-Bindung. Dazu
`GetModifiedClick("SELFCAST")` und `("MOUSEOVERCAST")`, wenn sie nicht `"NONE"`
sind — beide greifen in Klicks auf Einheitenrahmen ein. Der Vorgänger bietet an,
`SELFCAST` zu entfernen; **Sana ändert nichts** an den Einstellungen des
Spielers, es sagt es nur.

Den Zusatztasten-Text gibt `GetStringFromModifiers(modifiers)`
(`InputDocumentation.lua:63-76`, Argument `number`, Rückgabe `string`). **Das
Format dieser Zeichenkette ist nicht belegt** — sie wird darum nur ausgegeben,
nie verglichen, und aus `modifiers` wird keine Zahl gebaut: die Bitbelegung ist
nirgends beschrieben. Wer eine Überschneidung sehen will, liest die Zeilen.

### Tasten und Vorsätze sind belegt, nicht geraten

`SecureButton_GetButtonSuffix` (`SecureTemplates.lua:96-117`):
`LeftButton`→`"1"`, `RightButton`→`"2"`, `MiddleButton`→`"3"`,
`Button4`…`Button31`→`"4"`…`"31"`. Angeboten werden die ersten fünf — eine Maus
mit 31 Tasten ist kein Grund für 31 Zeilen in einer Auswahlliste.

`SecureButton_GetModifierPrefix` (`SecureTemplates.lua:70-93`) baut den Vorsatz,
indem erst `shift-`, dann `ctrl-`, dann `alt-` **vorangestellt** wird. Die
gültige Folge ist damit genau **`alt-ctrl-shift-`**; `ctrl-alt-` gibt es nicht,
auch wenn es sich gleich anhört. Der Vorgänger hat dieselbe Folge
, unabhängig davon entstanden — **zwei
Belege**. Angeboten werden alle acht Kombinationen.

### Erst löschen, dann setzen — und zwar genau das, was dastand

Eine Zeile, die der Nutzer entfernt, muss ihr Attribut verlieren. Sonst bleibt
sie als Altlast am Knopf stehen und löst weiter aus — genau die Falle, die auch
im Vorgänger kommentiert ist. Darum merkt sich **jeder Knopf** in
`knopf._sanaKlick` die Attributnamen, die er zuletzt bekommen hat, und beim
nächsten Anwenden werden genau **diese** geleert.

Nicht stumpf 8 Vorsätze × 5 Tasten × 3 Namen auf jedem der 40 Knöpfe auf `nil`
setzen: das wären 4800 `SetAttribute` je Anwenden, und jedes davon ist im Kampf
verboten.

Eine Zeile mit unbekannter Art, ungültiger Taste, unbekanntem Vorsatz oder
fehlendem Wert wird **übersprungen**, nicht halb gesetzt — ein `type1 = "macro"`
ohne `macrotext1` wäre ein Klick, der nichts tut, und das ist schlimmer als
einer, der den Charakter wählt. Zwei Zeilen auf derselben Taste+Zusatztaste:
die **erste** gilt, die zweite steht im Bericht. Still die letzte gewinnen zu
lassen wäre die schlechtere Hälfte von beidem.

### Ein Fehler von 0.11.0 nebenbei behoben

`K.ModulAnmelden("klickzauber", ...)` rief `Z.AlleAnwenden()`. Der neue Knopf
steht dort aber **noch nicht in `K.alle`**: `Rahmen/Knopf.lua` trägt ihn erst
**nach** allen Anlegen-Rückrufen ein. Der Aufruf lief also über alle **anderen**
Knöpfe und liess genau den neuen leer. Es fiel nicht auf, weil die Anordnung
danach ohnehin jeden Knopf anfasste und irgendwann ein `AlleAnwenden` folgte —
ein Fehler, der von einer Nebenwirkung verdeckt wird, ist einer, der beim
nächsten Umbau zurückkommt. Jetzt setzt der Rückruf **diesen** Knopf; im Kampf
wird unter dem gemeinsamen Schlüssel vorgemerkt, weil ein
Schlachtzugsbeitritt 40 Knöpfe anlegt und 40 Vormerkungen für dieselbe Arbeit
39 zu viel wären.

### Die Vorgabezeilen stehen EINMAL da

`JE_RAHMEN["klick"]` trägt `{gefuellt = false, liste = {}}` — die Liste **leer**,
und das ist der Kern. `Auffuellen` zieht **fehlende** Schlüssel nach; in einer
**Liste** heißt das: eine vom Nutzer gelöschte Zeile käme beim nächsten
Anmelden zurück. Dieselbe Falle wie bei einem gelöschten Vorgabe-Indikator
(Regel 10). Darum trägt ein eigener Schritt `KlickVorgabe(r)` die zwei Zeilen
**einmal** ein — Linksklick wählt, Rechtsklick öffnet das Menü, wie bisher und
wie im Vorgänger — und setzt danach `gefuellt = true`.

Je Rahmen und je Zeile eine **neue** Tabelle, über `Auffuellen`. Sechs Rahmen,
die sich eine Zeile teilen, wären schlimmer als der Fehler, den die Trennung je
Rahmen überhaupt behebt. `Z.Uebernehmen` kopiert aus demselben Grund je Zeile
über `Sp.Auffuellen` in eine neue Tabelle; die Gegenprobe (Zuweisung statt
Kopie) schlägt an, und zwar an der scharfen Frage: ändert sich die eine Liste,
bleibt die andere?

Steht in einer Liste schon etwas, deren Merker aber fehlt (eine von Hand
bearbeitete Datenbank, ein Absturz), wird **nichts angehängt** — sonst stünde
die Vorgabezeile zweimal da.

### Die Seite „Klickzauber"

Hinter „Schatten und Glanz", **je Rahmen**, mit derselben geteilten Rahmenwahl
(`F.Rahmenauswahl`, `Sp.Rahmenteil(F.Rahmen(), "klick")` bei **jedem** Zugriff
neu gefragt und nie gemerkt).

Je Zeile eine Reihe aus sechs Spalten — Taste, Zusatztaste, Art, Wert,
„Tote", entfernen — und darunter eine Zeile, die den **aufgelösten** Wert
zeigt: den Zaubernamen (mit `-> Ersatzname`, wenn `GetOverrideSpell` eine
andere Kennung gibt), den Makronamen, den Makrotext — oder
`|cffff4040ungültig|r` samt Grund. Dazu „Zeile hinzufügen", „weiter" und
„übernehmen von" mit der Rahmenwahl daneben.

**Die Seitenhöhe ist KONSTANT, und das ist eine Entwurfsentscheidung.** Die
Liste ändert ihre Länge, die Seite baut aber nur **einmal** und kennt kein
Abräumen: `F.Spalten` und `Einhaengen` hängen an und rücken `inhalt._sanaY`
weiter, es gibt kein Gegenstück. Ein Neubau müsste alles verstecken, beide
Merker zurückdrehen und bei jeder Bearbeitung neue Rahmen anlegen — Rahmen
lassen sich in WoW nicht löschen, das wären bei zwanzig Bearbeitungen
sechshundert tote Rahmen. Darum **fünf feste Zeilenplätze**; jeder zeigt die
Zeile `versatz + i` und blendet sich sonst aus.

**Und darum blättert die Seite.** Feste Plätze **ohne** Blätterung wären eine
Falle: „Zeile hinzufügen" legte eine sechste Zeile an, die niemand mehr sehen
und also auch nicht mehr löschen könnte. Der Versatz ist Zustand der
Oberfläche und gehört nicht in `SanaDB`. Die Gegenprobe dazu ist scharf — sie
fragt nicht nur, was angezeigt wird, sondern **welche Zeile der
entfernen-Knopf von Platz 1 trifft**.

Gemessen (nicht gerechnet): **430 von 440**. Die Rechnung steht im Kommentar
(10 Anfangseinzug + 32 Rahmenwahl + 28 Überschrift + 5 × 56 + 24 Standzeile +
32 Knopfreihe + 24 Hinweis), und der Trockenlauf besteht zusätzlich darauf,
dass die Höhe sich bei **zwölf** Zeilen **nicht ändert**.

**`F.Liste` und `F.Feld` kennen jetzt `beschriftung == nil`:** keine Marke, das
Bedienelement nimmt die ganze Spaltenbreite. In einer Spalte von 87 nähme die
Marke 80 Einheiten für einen Text, der nicht da ist, und das Feld stünde mit
seiner Mindestbreite 90 über den Rand hinaus. **`beschriftung == ""` gibt weiter
eine leere Marke** und damit dieselbe Geometrie wie bisher — „steht gar nicht
da" und „ist leer" sind nicht dasselbe, dieselbe Unterscheidung wie bei
`Sp.Auffuellen`. Die fünf bestehenden Aufrufstellen (`F.Rahmenauswahl`, die
Seite „Aussehen", zwei im Designer, das Textfeld im Designer) geben alle eine
Zeichenkette mit. Beide Fälle sind mit Gegenprobe festgehalten, gemessen am
**Ankerversatz** — eine Behauptung über die Breite allein wäre auch mit Marke
wahr.

### Was absichtlich fehlt

Kluge Wiederbelebung, Immer-Zielen, Gegenstandsplätze, Mausrad und Tastatur als
Auslöser, Export/Import, Profile je Spezialisierung. Der Vorgänger hat das; verlangt
war es nicht, und „nicht unnötig verkomplizieren" gilt.

Auch die `pcall`-Hülle um `SetAttribute` aus dem Vorgänger fehlt: die gibt es dort
nur, weil die Knöpfe des Vorbilds `_onattributechanged`-Schnipsel tragen. **Sana hat keine
Schnipsel** — `gerippe_dry.lua` besteht darauf.

### Prüfung

Neun Durchläufe, 0 Fehlschläge in allen Varianten (beide TOC, `KARG`,
`KEINEAUREN`, `OHNEFONT`, `LEERFONT`). Neu: Abschnitt 6a bis 6k in
`rahmen_dry.lua` (die Belegung selbst), Abschnitt „K" in `kern_dry.lua` (der
fünfte Bereich, die Vorgabezeilen, keine geteilten Tabellen, keine Wanderung),
7b3 in `voll_dry.lua` (die Seite über die Oberfläche) und Abschnitt 11 (zwei
Gegenproberunden: ein Client **ohne `C_ClickBindings`** und einer **ohne
`C_Spell`**).

Die Attrappe hat dazugelernt, und wieder ging es um „nicht mehr können als das
Spiel":

- **`C_Spell.GetSpellInfo` gibt für eine unbekannte Kennung wirklich nichts.**
  `MayReturnNothing` ist hier nicht Zierde: es ist die einzige Existenzprüfung,
  die es für eine Zauberkennung gibt. Eine Attrappe, die höflich eine Tabelle
  gäbe, hätte sie weggenommen — die Gegenprobe dazu schlägt an.
- **`C_Spell.GetOverrideSpell` gibt die hineingegebene Kennung zurück**, nicht
  `nil`, genau wie die Doku es sagt.
- **`GetStringFromModifiers` gibt etwas Beliebiges, aber eine Zeichenkette.**
  Mehr kann die echte auch nicht zusagen — und ein Addon, das damit
  vergleicht, prüft sich damit selbst ins Knie, im Spiel genauso.
- **`GetModifiedClick` gibt `"NONE"`**, wenn nichts gesetzt ist — so vergleicht
  Blizzard selbst (`Blizzard_ClickBindingUI.lua:395/415`,
  `Blizzard_SettingsDefinitions_Frame/Combat.lua:69`).
- Zwei neue Weltschalter: `welt.ohneKlickbindungen` (kein `C_ClickBindings` —
  den Client gibt es wirklich, `SecureTemplates.lua:844` hat eigens einen Zweig
  dafür) und `welt.ohneSpell`.

**21 eigene Gegenproben** gegen denselben Stand, unabhängig von jenen 49
gesetzt: geteilte Tabelle beim Übernehmen, Auffüllen statt Ersetzen, Merker
weggelassen, alte Schlüssel nicht gelöscht, `dead`/`nodead` verdreht,
`/stopspelltarget` weg, `@target` statt `@mouseover`, Zauber trägt `macro`
UND `macrotext`, letzte Zeile gewinnt, Knopf liest festen Rahmen,
`Einstellung` rastet ein, Vorsatzfolge `shift-ctrl-`, ungültige
Zauberkennung nicht übersprungen, Makrozeile ohne Namen, Vorgabe kehrt nach
dem Löschen zurück, Vorgabe hängt an eine gefüllte Liste an, Vorgabezeilen
als geteilte Tabelle, Seite liest fest `gruppe`, Blätterung ohne Versatz,
Versatz nicht geklemmt, Anlegen-Rückruf nimmt wieder `K.alle`.

**Eine davon hat eine echte Lücke gefunden: die Klemmung des
Blätterversatzes war ungeprüft.** `Klemmen()` nach unten zu entfernen blieb
grün. Im Spiel wäre das so ausgegangen: der Spielerrahmen steht auf Versatz
5, der Nutzer wechselt auf den Fokusrahmen mit seinen zwei Zeilen — die
Plätze zeigen die Zeilen 6 und 7 einer zweizeiligen Liste, also **nichts**,
und an seine beiden Zeilen kommt er nicht mehr heran. Nachgelegt ist eine
Behauptung an der Zahl **sichtbarer** Plätze nach dem Rahmenwechsel; sie
schlägt jetzt an. Daran hing das, was den Fall überhaupt messbar macht: die
Klemmung läuft bei **jedem** Zugriff und nicht nur beim Blättern.

**Und eine meiner eigenen Gegenproben war selbst der Fehler.** „Zauber trägt
`macro` UND `macrotext`" blieb zunächst grün — gesetzt war sie an der
falschen Stelle. Die Ausschließlichkeit der beiden Felder sitzt nicht in
`Setzen`, sondern in `Deuten`: eine Zeile bekommt entweder `d.makro` oder
`d.makrotext`, nie beides, und ein zusätzlicher Zweig in `Setzen` ist darum
folgenlos. In `Deuten` gesetzt schlägt dieselbe Gegenprobe an. Das ist
wieder die Regel „wo die Gegenprobe landet, gehört mitgeprüft" — diesmal
gegen mich selbst.

**47 von 49 Gegenproben des Bauteils schlagen an.** Die zwei, die es nicht tun, stehen
unten — benannt, nicht verschwiegen. Vier davon haben beim Setzen eine Lücke
gefunden: die Blätterung liess sich zunächst nur an der **Anzeige** messen
(nicht daran, welche Zeile der entfernen-Knopf trifft), `/sana klick` war nur
über „wirft nicht" gedeckt (ein Unterbefehl, den es gar nicht gibt, fällt still
auf die Hilfe), und die Sichtbarkeitsprobe hing am **Bedienelement** statt am
Halter — ein Kind eines versteckten Rahmens bleibt im Spiel selbst „shown", die
Probe hätte also nie angeschlagen.

### Was nicht belegt ist

**Ob Blizzards Klickbindungen und Sanas Attribute sich im Spiel so verhalten,
wie `SecureUnitButton_OnClick` es liest.** Der Code ist eindeutig, aber kein
Trockenlauf ruft ihn — die Attrappe wertet keine Attribute aus. Was geprüft
ist: dass die richtigen Attribute mit den richtigen Namen am Knopf stehen. Was
nur im Spiel messbar ist: dass ein Klick dann wirklich zaubert.

**Das Format von `GetStringFromModifiers`.** Nirgends beschrieben. Darum wird
es nur angezeigt. Ebenso die **Bitbelegung** von `ClickBindingInfo.modifiers` —
Sana baut keine solche Zahl und vergleicht keine. Eine automatische Warnung
„deine Bindung überschneidet sich mit Zeile 3" wäre damit geraten, und sie
fehlt deshalb.

**Ob `name` aus `SpellInfo` schon der Name des ersetzenden Zaubers ist.** Die
Doku sagt es für `iconID` („may be the icon for the overriding spell"), für
`name` nicht. Es ist auch gleichgültig: `/cast` nach **Namen** löst die
Ersetzung selbst auf, in beiden Fällen.

**Ob die sechs Spalten im Spiel lesbar sind.** 87 Einheiten je Spalte, abzüglich
Einzug 67 für das Bedienelement. Die Beschriftungen sind darum kurz gewählt
(„Umsch", „A+S+U"); ob „Alt+Strg" bei dieser Breite noch ganz dasteht, sieht
nur das Auge. Die Attrappe rechnet keine Textbreiten.

**Ob `SetShown` auf einem Zeilenplatz trägt.** Die Halter sind gewöhnliche
Rahmen im Fenster, nicht Kinder des geschützten Knopfes — gesperrt wäre es nur
dort. Geprüft ist, dass Sana es ruft und dass der Halter danach versteckt ist.

### Offene Schuld

1. **Zwei Gegenproben schlagen nicht an.**
   - **`gefuellt = false` in `JE_RAHMEN["klick"]` weggelassen.** Bleibt grün,
     weil `KlickVorgabe` den Merker ohnehin bedingungslos auf `true` setzt — der
     fehlende Schlüssel ist nicht zu beobachten. Die Zeile bleibt trotzdem
     stehen: sie nennt die Gestalt des Abschnitts, und sie schützt den Tag, an
     dem `KlickVorgabe` eine Bedingung bekommt. Sie ist damit **unbelegt**, und
     das steht jetzt hier.
   - **`GetOverrideSpell` gibt `nil` statt der hineingegebenen Kennung.** Sana
     behandelt „keine Ersetzung" und „nichts zurückgegeben" absichtlich gleich
     (`W.Ruf` davor, dann `neu == kennung` oder `nil`) — beide Wege führen zu
     „kein Ersatzname". Die Mutation ist folgenlos, weil der Code gegen beides
     robust ist. Die Attrappe bleibt bei dem, was die Doku sagt.
2. **Fünf Zeilen sind sichtbar, nicht alle.** Die Grenze ist die nutzbare Höhe
   von 440, nicht die Zahl der Zeilen: die Liste darf beliebig lang werden,
   „weiter" blättert, `/sana klick` zeigt alles. Eine rollende Fläche
   (`WowScrollBoxList`) wäre der richtige Weg und ist derselbe, der für die
   Indikatorenliste des Designers schon aussteht — eine Blätterung an zwei
   Stellen ist ein Mittel, das in den Baukasten gehört, nicht in zwei Seiten.
3. **Der Hinweis auf der Seite ist einzeilig, und er muss es bleiben.** 430 von
   440: zwei Zeilen kosten dort 36 statt 24 und die Seite wäre bei 442. Der
   ganze Befund steht im Kopf von `Klick/Klickzauber.lua` und in `/sana klick`.
4. **Keine Überschneidungswarnung.** Siehe „Was nicht belegt ist" — sie wäre
   geraten.
5. **`Oberflaeche/Einstellungen`** (Blizzards eigene Optionsseite) stellt immer
   noch nur den Gruppenrahmen, während jetzt **fünf** Bereiche je Rahmen
   trennen.
6. Die übrige offene Schuld aus 0.11.0 steht unverändert: keine Gruppenköpfe in
   der Seitenleiste, die Vorschau des Designers liest `aussehen` einmal beim
   Aufbau, der Designer führt eine eigene Vorlagenliste, und der eigene
   Vorgänger ist noch nicht systematisch nach `F.KlarerBool`,
   `F.IsValueNonSecret` und der `C_UnitAuras`-Aurensuche durchgesehen.

---

## 0.13.0 — Eine Zauberliste zum Auswählen

> „bitte eine Zauberliste zur Verfügung stellen aus der dann ausgewählt werden
> kann"

Seit 0.12.0 ist die Belegung je Rahmen konfigurierbar — aber die Zauberkennung
musste der Nutzer in ein Textfeld **tippen**. Eine Kennung ist nichts, was man
weiß; man schlägt sie nach. Jetzt steht in der Wertspalte eine Auswahl mit den
Zaubern dieses Charakters, nach Fähigkeitsgruppen geteilt.

### Welche Zauber die Liste zeigt

> „für Gruppe ,Spieler, Pet kuratierte Liste, für Ziel und Ziel des Ziels und
> Fokus die komplette Liste"

| Rahmen | Liste |
|---|---|
| `gruppe`, `spieler`, `begleiter` | nur, was auf einen Verbündeten wirkt |
| `ziel`, `zielziel`, `fokus` | das ganze Zauberbuch |

Die Aufteilung steht in **einer** Tabelle (`Z.ZAUBERLISTE`), damit es je Frage
nur eine Quelle gibt. **Nicht** aus `Sp.IstEinzel` abgeleitet: `spieler` ist
ein Einzelrahmen und bekommt trotzdem die kurze Liste. Eine Ableitung wäre
falsch gewesen und hätte richtig ausgesehen — eine Gegenprobe hält beides fest
(`Sp.IstEinzel("spieler")` ist wahr **und** `Z.NurFreundlich("spieler")` ist
es auch).

### „Kuratiert" heißt nicht „handgepflegt" — der Client kuratiert

Der **eigene Vorgänger** des Nutzers löst dieselbe Aufgabe mit einer Tabelle:
dort, 783 Zeilen, je Klasse und
Spezialisierung von Hand gepflegt. (Pfad und Zeilenzahl nach Angabe des
Nutzers; der Baum des Vorgängers lag bei diesem Bau nicht vor.)

**Sana übernimmt sie nicht.** Der Client beantwortet dieselbe Frage zur
Laufzeit, und eine Tabelle veraltet mit jedem Aufbau, während die Frage immer
richtig bleibt. Das ist dieselbe Regel, auf der `Kern/Faehigkeiten.lua` steht:
fragen, nicht aus der Version schließen und nicht abschreiben. Von den 783
Zeilen bleibt eine Zeile Code:

```lua
C_Spell.IsSpellHelpful(kennung)
```

`SpellDocumentation.lua:899-913` (Forever 1.60.1; retail 12.1.5 `:847-861`, in
beiden Bäumen zeichengleich), Doku wörtlich: „Returns true if the spell can be
cast on the player or other friendly targets". **Kein `MayReturnNothing`**, und
`isHelpful` trägt `Nilable = false` → also `W.Ruf` und **nicht** `W.Gelingt`:
es gibt einen Rückgabewert, und der **ist** die Antwort. (Zum Vergleich:
`C_Spell.GetSpellInfo` ist `MayReturnNothing` und darum die einzige
Existenzprüfung, die es für eine Kennung gibt — siehe 0.12.0.)

### Das Zauberbuch wird über die Fähigkeitsgruppen gelesen

Belegstellen, alle in `Blizzard_APIDocumentationGenerated/`, Zeilen des
Forever-Baums:

| | |
|---|---|
| `SpellBookDocumentation.lua:137-144` | `C_SpellBook.GetNumSpellBookSkillLines()` → `numSpellBookSkillLines`, `Nilable = false`, **kein** `MayReturnNothing` |
| `:486-500` | `GetSpellBookSkillLineInfo(skillLineIndex)` — **`MayReturnNothing`** |
| `:290-305` | `GetSpellBookItemInfo(slotIndex, spellBank)` — **`MayReturnNothing`** |
| `:1028-1041` | `SpellBookSkillLineInfo`: `name`, `itemIndexOffset`, `numSpellBookItems`, `shouldHide`, `specID`, `offSpecID` |
| `:1012-1026` | `SpellBookItemInfo`: `actionID`, `spellID`, `itemType`, `name`, `isPassive`, `isOffSpec` |
| `SpellBookConstantsDocumentation.lua:6-44` | `Enum.SpellBookSkillLineIndex`, `Enum.SpellBookItemType` (`Spell` 1), `Enum.SpellBookSpellBank` (`Player` 0) |

**Die Plätze einer Gruppe stehen in der Gruppe**, und zwar als
`itemIndexOffset + 1` bis `itemIndexOffset + numSpellBookItems` — so steht es
wörtlich in der Doku („This value + 1 is the first Spell Book Item slotIndex
within this skill line"). Es wird **nicht** von 1 bis zu einer geratenen Zahl
gezählt. Die Gegenprobe (Versatz weggelassen) schlägt an.

Übersprungen wird:

| | |
|---|---|
| `shouldHide` | das Spiel zeigt diese Gruppe selbst nicht |
| `offSpecID` gesetzt | eine **fremde** Spezialisierung — ganze Gruppe weg |
| `itemType ~= Spell` | kein Flyout, kein `FutureSpell`, keine Begleiteraktion |
| `isPassive` | ein passiver Zauber ist nicht wirkbar |
| `isOffSpec` | derselbe Grund, eine Ebene tiefer |
| nicht `IsSpellHelpful` | nur bei den drei freundlichen Rahmen |

Eine **doppelte Kennung** nur einmal: ein Zauber darf in der allgemeinen **und**
in der Klassengruppe stehen.

### Gespeichert wird `actionID`, nicht `spellID`

Die Doku sagt zu `spellID` wörtlich: „**Will be the overriding spellID if spell
is overriden**, otherwise will match actionID". Das ist die **ersetzende**
Kennung. Sana speichert die **Grundkennung** und wirkt über den **Namen** (so
seit 0.12.0) — und ein Name löst die Ersetzung selbst auf. Stünde `spellID` in
der Datenbank, hielte der Nutzer nach einem Talentwechsel eine Kennung in der
Hand, die es dann nicht mehr gibt.

Das ist die Behauptung, für die die Attrappe **scharf gemacht** werden musste:
im Zauberbuch der Prüfung trägt Flutwelle `actionID = 61295` und
`spellID = 77472`. Eine Attrappe, die beide gleich setzt, lässt die Gegenprobe
„`spellID` statt `actionID`" **nicht** anschlagen — nachgemessen, und genau
deshalb steht die Differenz dort. (Dasselbe Muster wie `welt.keineZahlkurve`
in 0.11.0: eine Behauptung, die auch ohne die Ursache wahr ist, beweist
nichts.)

### Kein Zwischenspeicher, und das ist Absicht

Ein Menü klappt selten auf; hundert Plätze zu lesen kostet nichts. Ein
Zwischenspeicher müsste dagegen bei `SPELLS_CHANGED` **und** beim Wechsel der
Spezialisierung geleert werden — und genau diese Falle hat in 0.11.0 bei den
Farbkurven zugeschlagen, wo eine Probe grün blieb, obwohl der Speicher nie
geleert wurde. **Eine veraltete Liste ist schlimmer als ein paar
Schleifendurchläufe.** Die Begründung steht als Kommentar an der Funktion,
damit der nächste Umbau sie nicht „optimiert".

**Begleiterzauber sind nicht dabei**, und auch das steht als Kommentar da:
gelesen wird `Enum.SpellBookSpellBank.Player`. Der Rahmen `begleiter` zeigt den
Begleiter, gewirkt werden darauf aber die **eigenen** Zauber des Spielers — ein
Klick auf den Begleiterrahmen lässt nicht den Begleiter zaubern.

### Die Wertspalte: Auswahl **oder** Feld, nie beide

Bei `art == "zauber"` steht dort die Zauberauswahl. Der **letzte** Eintrag
heißt „Kennung eintippen"; wird er gewählt, zeigt **diese Zeile** wieder das
Textfeld. Damit bleibt eine Kennung belegbar, die nicht im Zauberbuch steht —
Volksfähigkeit, Gegenstandszauber, ein Zauber, den dieser Client gerade nicht
hergibt. Zurück zur Liste kommt der Nutzer, indem er in der **Art**-Spalte
`Zauber` erneut wählt; das setzt den Merker dieser Zeile zurück. Es braucht
dafür keinen eigenen Knopf — die Spalte steht direkt daneben, und ein Knopf
mehr wäre eine **siebte** Spalte in einer Reihe, die bei sechs schon 87
Einheiten je Spalte hat.

`art == "makro"` und `art == "text"` behalten das Textfeld unverändert.

**Der Merker ist Zustand der Oberfläche und gehört nicht in `SanaDB`** —
dieselbe Begründung, die 0.12.0 schon für den Blätterversatz und für die
Quellwahl hat. Er hängt an der **Zeilentabelle**, nicht an der Zeilennummer:
die Nummer verschiebt sich beim Entfernen, die Tabelle behält ihre Identität
über das Blättern hinweg. Die Gegenprobe (Merker an der Nummer) ist scharf
gesetzt — die Zeile **davor** wird entfernt, und dann wandert das Tippfeld auf
die falsche Zeile.

**Eine Kennung, die die Liste nicht enthält, zeigt die Auswahl trotzdem an** —
mit Namen, wenn `C_Spell.GetSpellInfo` ihn kennt, sonst mit der Kennung in Rot
unter der Überschrift „Nicht im Zauberbuch". Eine Zeile, die der Nutzer nicht
mehr sehen und darum nicht mehr richtigstellen kann, ist ein Fehler, keine
Kleinigkeit.

### Die Seitenhöhe ist unverändert: 430 von 440

Auswahl und Feld liegen in **derselben** Spalte **übereinander** und werden
abwechselnd gezeigt. Dafür wird der Stapelmerker des Spaltenfaches nach dem
ersten Baustein zurückgedreht; ohne das stapelt `Einhaengen` sie untereinander,
das Fach wird doppelt hoch und `ReiheNachziehen` zieht die ganze Reihe mit.
**Gemessen, nicht gerechnet:** die Gegenprobe dazu bringt die Seite auf **590
von 440**, und der Trockenlauf sagt es.

Zwei neue Behauptungen halten die Höhe fest, und beide gab es vorher nicht: mit
**allen fünf** Plätzen auf `art == "zauber"` und mit allen fünf auf „Kennung
eintippen". Der bestehende Lauf mit zwölf Zeilen hätte es **nicht** gefunden —
die zwölf waren Makrotextzeilen, und eine Textzeile zeigt gar keine Auswahl.

### Der Seitenhinweis hat zwei Zeichen Luft — gemessen

Der Hinweis unten heißt jetzt „Zauber: Liste oder Kennung tippen. `/sana
klick`" (58 Zeichen). Blizzards Vorrang ist von der Seite **verschwunden**, und
das ist eine Abwägung, keine Nachlässigkeit: `F.Hinweis` misst seine Höhe über
`GetStringHeight`, die Prüfung rechnet mit 60 Zeichen je Zeile, und eine zweite
Zeile kostet 12 von den 10 Einheiten, die die Seite noch hat. Beides
zusammen (76 Zeichen) hat die Seite im Trockenlauf auf **442 von 440** gebracht
— die Gegenprobe ist gefahren, sie schlägt an. Der ganze Befund steht weiter in
`/sana klick`, dort mit Begründung statt in vier Wörtern.

Dass `Zauber` erneut zu wählen die Liste zurückholt, sagt der **Wertehinweis
der betroffenen Zeile**. Der kostet keine Höhe: er misst sie beim Bauen, und
gebaut wird er leer.

### `F.Liste` kann jetzt Überschriften

Ein Eintrag `{kopf = "..."}` ist kein Wert, sondern eine Gliederung im
aufgeklappten Menü. Belegt bei Blizzard selbst:
`Blizzard_Menu/11_0_0_MenuImplementationGuide.lua:411-412` zeigt genau die
Folge `CreateDivider()`, dann `CreateTitle("…")`. Beide stehen in
`MenuUtilPrivate.Inserters` (`MenuUtil.lua:278`/`:284` im Forever-Baum,
`:268`/`:273` in retail) und liegen damit auf der Wurzelbeschreibung jeder
Auswahl. `MenuTemplates.CreateTitle` bringt **keinen** Strich mit
(`MenuTemplates.lua:294-303`) — darum beides.

| | |
|---|---|
| `kopf == nil` | gewöhnlicher Eintrag |
| `kopf == ""` | nur der Trennstrich |
| `kopf == Text` | Trennstrich und Titel |

„Steht gar nicht da" und „ist leer" sind also wieder nicht dasselbe — dieselbe
Unterscheidung wie bei `F.Liste(beschriftung)` und bei `Sp.Auffuellen`. Vor dem
**ersten** Element kein Strich: ein Menü, das mit einem Trennstrich anfängt,
trennt nichts.

Und: eine Überschrift darf **nicht** als Wert gelten. `TextZu` und der
Rückfallknopf gehen darum über `Waehlbare()`. Ohne diese Trennung fände die
Anzeige die erste Überschrift — ihr `wert` ist `nil`, und ein ungesetzter Wert
ist auch `nil`. Die Gegenprobe schlägt an: die leere Zauberzeile zeigt dann
`nil` statt des Platzhalters `--`.

### Kern/Faehigkeiten: `K.zauberbuch`

Nach dem Vorbild von `K.klickbindungen`, und nach **allen drei** Funktionen
gefragt, die gebraucht werden. Eine halbe Liste wäre schlimmer als keine: der
Nutzer suchte den fehlenden Zauber, statt die Kennung zu tippen. Damit das
überhaupt prüfbar ist, kennt die Attrappe jetzt `welt.ohneBuchteil` — ein
Client, der `C_SpellBook` hat, aber nicht ganz. Ohne diesen Weg wäre eine Frage
nach **zweien** genauso grün geblieben (Gegenprobe gefahren, schlägt jetzt an).

### Was die Attrappe dazugelernt hat

Wieder in beide Richtungen, und die zweite ist die, die unbemerkt grün bleibt:

- **`C_SpellBook.GetSpellBookItemInfo` gibt eine Tabelle oder nichts.** Für
  einen Platz, den es nicht gibt, wirklich nichts — `MayReturnNothing` ernst
  genommen.
- **`GetSpellBookSkillLineInfo` ebenso**, und `welt.zauberbuchLuecke = <index>`
  stellt genau das her: eine Gruppe, die gezählt wird und nichts hergibt. Die
  Behauptung dazu: die **anderen** Gruppen kommen trotzdem durch.
- **`GetNumSpellBookSkillLines` ist `MayReturnNothing` NICHT** und gibt darum
  immer eine Zahl, auch 0.
- **`IsSpellHelpful` gibt einen Wahrheitswert, nie nichts** — `Nilable = false`.
  Eine Attrappe, die hier nichts gäbe, prüfte einen Rückfall, den es im Spiel
  nicht gibt.
- **Die Plätze laufen über alle Gruppen durch**, auch über versteckte und über
  fremde Spezialisierungen. Liesse die Attrappe die übersprungenen Gruppen aus
  der Nummerierung heraus, wäre nicht zu sehen, dass der Code ihre Plätze
  wirklich meidet — ein Lauf über `1..alle` fände sie dann gar nicht erst.
- **Der Mitschreiber der Auswahl kann jetzt `Aufbau()`.** `Angebot()` lässt die
  Überschriften weg, und das ist richtig — sie sind keine Werte. Aber ob ein
  Menü nach Gruppen **geteilt** ist, war damit nicht zu sehen, und ein Addon,
  das `CreateTitle` gar nicht ruft, wäre grün geblieben.

Drei neue Weltschalter: `welt.zauberbuch` (mit `shouldHide`, `offSpecID`,
`isPassive`, `isOffSpec`, `itemType` und `luecke` je Eintrag einzeln setzbar),
`welt.ohneSpellBook`, `welt.ohneHelpful`, `welt.ohneBuchteil`,
`welt.freundlich`.

### Gegenproben

**Neue Behauptungen**: jeder der sechs Filter einzeln, die Reihenfolge nach
Gruppe und nach Buchreihenfolge, `actionID` statt `spellID`, doppelte Kennung,
die Gruppenlücke, die Aufteilung der sechs Rahmen (und dass `spieler` ein
Einzelrahmen ist und trotzdem die kurze Liste bekommt), die Gruppenteilung im
Menü samt Strichzahl, der letzte Menüeintrag, die Auswahl schreibt die Kennung
in die Zeile und setzt die Attribute am Knopf, „Kennung eintippen" zeigt das
Feld und wirft die Kennung **nicht** weg, erneutes `Zauber` holt die Liste
zurück, der Merker hängt an der Zeilentabelle, eine unbekannte Kennung wird
angezeigt (mit Namen und, ohne Namen, in Rot) und bleibt änderbar, die
Seitenhöhe bei fünf Zauberzeilen und bei fünf getippten, die Überschrift gilt
nicht als Wert, und der Bericht nennt Zahl **und** welche der beiden Listen.

**Zwei Gegenproberunden** als eigene Welten: ein Client ohne `C_SpellBook` und
einer ohne `C_Spell.IsSpellHelpful`. Beide Seiten gehen auf, beide Berichte
laufen, und das Textfeld bleibt der Weg — ohne Zauberbuch bietet die Auswahl
genau einen Eintrag („Kennung eintippen"), und die getippte Kennung kommt am
Knopf an. **Ohne `IsSpellHelpful` ist die kurze Liste leer, nicht die ganze**:
ohne die Frage ist „wirkt das auf einen Verbündeten?" nicht zu beantworten, und
geraten wird nicht — eine kurze Liste, die in Wahrheit alles zeigt, wäre genau
das Gegenteil des Verlangten.

**24 von 28 Gegenproben schlagen an.** Die vier, die es nicht tun, stehen unter
„Offene Schuld" — benannt, nicht verschwiegen. Drei haben beim Setzen eine
Lücke gefunden: die Frage nach **allen drei** Buchfunktionen war ungedeckt (es
gab keinen Client mit zweien), die Normalisierung eines unbekannten Rahmens
ebenso (ein Tippfehler hätte **still** die ganze Liste bekommen, also den
unvorsichtigeren Fall), und dass eine Überschrift nicht als Wert gilt, war nur
über „wirft nicht" gedeckt.

### Was nicht belegt ist

**Wie die Liste im Spiel aussieht.** 87 Einheiten je Spalte: ob ein
Zaubername wie „Beschwörung des Wassertotems" in der zugeklappten Auswahl noch
lesbar dasteht, sieht nur das Auge. Die Attrappe rechnet keine Textbreiten.
Dass die **Auswahl** in ihr Fach passt, ist gemessen (Breite gegen Fachbreite);
dass der **Text darin** passt, nicht.

**Wie viele Zauber ein echtes Zauberbuch hergibt.** Die Prüfung arbeitet mit
vier. Ein Priester in Midnight hat eher sechzig, und ein Menü mit sechzig
Einträgen rollt oder nicht — das entscheidet Blizzards Menü, nicht Sana. Ob es
bei sechzig noch bedienbar ist, ist im Spiel zu sehen; eine eigene Suche oder
Blätterung ist **nicht** gebaut (siehe „Offene Schuld").

**Ob `CreateTitle` und `CreateDivider` auf beiden Clients wirklich das tun, was
ihr Code sagt.** Die Dateien sind gelesen, die Inserters-Tabelle ist in beiden
Bäumen dieselbe — aber das Menü wird im Trockenlauf nicht gezeichnet. Darum
laufen beide Aufrufe über `W.Gelingt`: fehlt einem Client einer der beiden,
zeigt das Menü seine Einträge trotzdem. Eine Auswahl ohne Gliederung ist
unschön, eine Auswahl, die beim Aufklappen wirft, ist kaputt.

**Ob `IsSpellHelpful` genau die Zauber bestätigt, die ein Heiler erwartet.**
Die Doku sagt „can be cast on the player or other friendly targets", und das
ist, was gefragt ist. Welche Zauber dieser Client darunter zählt, ist eine
Antwort des Clients — und das ist der Punkt der Entscheidung: eine
handgepflegte Tabelle wäre **unsere** Antwort und würde veralten. Zeigt die
Liste im Spiel einen Zauber zu viel oder zu wenig, ist das kein Fehler in Sana,
sondern die Antwort des Clients, und `/sana klick` nennt die Zahl.

### Offene Schuld

1. **Vier Gegenproben schlagen nicht an.**
   - **`W.Ruf` um `GetSpellBookSkillLineInfo` und um `GetSpellBookItemInfo`
     weggenommen** (zwei Proben). Bleibt grün, und das ist richtig:
     `MayReturnNothing` heißt „gibt nichts", nicht „wirft". Ein unmittelbarer
     Aufruf verhält sich hier genau wie `W.Ruf`, und abgefangen wird das Nichts
     ohnehin von `type(e) == "table"`. Die Hülle bleibt trotzdem stehen — jeder
     Aufruf der Spiel-API in dieser Datei geht durch `W.Ruf`, und eine Ausnahme
     wäre eine Stelle, an der der nächste Leser nachdenken muss. Sie ist damit
     **unbelegt**, und das steht jetzt hier.
   - **Die Prüfung auf `Enum.SpellBookItemType.Spell` und
     `Enum.SpellBookSpellBank.Player` weggenommen.** Bleibt grün, weil beide
     Wege zu einer **leeren** Liste führen: ohne `SPELL` vergleicht
     `e.itemType == nil` mit jedem Eintrag negativ, und ohne `BANK` gibt
     `GetSpellBookItemInfo(pi, nil)` nichts. Die Zeile sagt die Absicht und
     kostet nichts; belegt ist sie nicht.
   - **Die schwachen Schlüssel am Merker (`__mode = "k"`) weggenommen.** Ein
     Trockenlauf sieht keinen Speicherverlust. Die Gegenprobe kann hier nicht
     anschlagen, und eine, die es könnte, gibt es nicht.
2. **Kein Suchen in der Liste.** Bei vielen Zaubern wird das Menü lang.
   `MenuUtil.CreateSearchEntry` gibt es — **aber nur auf Forever**
   (`MenuUtil.lua:261-264`, in den Inserters `:287`); in retail 12.1.5 ist der
   Name weder in `MenuUtil.lua` noch in `MenuTemplates.lua` zu finden
   (Nulltreffer). Wer es baut, braucht also einen Rückfall und darf es nicht
   als gegeben nehmen — genau die Lage, in der `K.*`-Fragen stehen. Gebaut ist
   es nicht: verlangt war es nicht, und „nicht unnötig verkomplizieren" gilt.
   Dies ist die Stelle, an der es hingehört, wenn es gebraucht wird.
3. **Blizzards Vorrang steht nicht mehr auf der Seite.** Nur noch in
   `/sana klick`. Grund und Messung oben; der eigentliche Mangel ist, dass die
   Seite bei 430 von 440 steht und kein Platz mehr frei ist. Eine eigene Seite
   wäre der Weg — „eine volle Seite ist ein Grund für eine neue Seite, nicht
   für einen Umbau".
4. **Die Liste wird bei jedem Aufklappen neu gelesen, und das soll so sein**
   (Begründung oben). Sollte sich das im Spiel als zu langsam erweisen, ist die
   Antwort **nicht** ein Zwischenspeicher ohne Leerung, sondern einer mit
   `SPELLS_CHANGED` und `PLAYER_SPECIALIZATION_CHANGED`.
5. **`Oberflaeche/Einstellungen`** (Blizzards eigene Optionsseite) stellt immer
   noch nur den Gruppenrahmen.
6. Die übrige offene Schuld aus 0.12.0 steht unverändert: fünf sichtbare
   Zeilenplätze statt einer rollenden Fläche, keine
   Überschneidungswarnung, keine Gruppenköpfe in der Seitenleiste, die Vorschau
   des Designers liest `aussehen` einmal beim Aufbau, der Designer führt eine
   eigene Vorlagenliste, und der eigene Vorgänger ist noch nicht systematisch
   nach `F.KlarerBool`, `F.IsValueNonSecret` und der `C_UnitAuras`-Aurensuche
   durchgesehen.

---

## 0.14.0 — Symbole statt der Auswahlpunkte

> „bitte die Icons statt der Punkte in der Zauberliste anzeigen"

Dazu ein Bildschirmfoto der Liste aus 0.13.0: Allgemein, Priester, Heilig,
und vor jedem Namen ein leerer Auswahlpunkt.

### Das Bild kommt über Blizzards eigene Funktion

`CreateTextureMarkup(datei, dbreite, dhöhe, breite, höhe, l, r, o, u, xv, yv)`
in `Blizzard_SharedXMLBase/TextureUtil.lua` — **Zeile 263 in beiden
Quellbäumen, zeichengleich**. Sie baut die Folge

```
|T<datei>:<höhe>:<breite>:<xv>:<yv>:<dbreite>:<dhöhe>:<l>:<r>:<o>:<u>|t
```

**Höhe vor Breite.** Das ist keine Verwechslung, so steht es dort — und genau
darum wird die Folge nicht von Hand getippt, sondern von der Funktion des
Spiels gebaut. Die Zahlen `64, 64, 16, 16, 0, 1, 0, 1, 0, 0` sind die, mit
denen Blizzard sie selbst aufruft
(`Blizzard_GarrisonBase/GarrisonBaseUtils.lua:576`,
`Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua:940`).

Das Symbol kommt aus `SpellBookItemInfo.iconID` — es liegt beim Lesen des
Zauberbuchs schon vor, ein zweiter API-Aufruf ist dafür nicht nötig. Eine
Kennung, die **nicht** im Zauberbuch steht, bekommt ihr Symbol über
`C_Spell.GetSpellInfo(...).iconID`; kennt das Spiel sie nicht, bleibt die
Zeile eben ohne. Ein Rückfallsymbol wäre eine Behauptung über einen Zauber,
den es nicht gibt.

### „Statt der Punkte" heißt: ein Knopf, kein Auswahlpunkt

Ein Eintrag mit Symbol wird jetzt mit `CreateButton` angelegt statt mit
`CreateRadio`. Der Auswahlpunkt und das Symbol säßen an derselben Stelle, und
zwei Zeichen links vom Namen sind eines zu viel.

Was damit fehlt, ist das Zeichen für „dieser ist gewählt" im **offenen** Menü.
Das übernimmt die Farbe: der gewählte Eintrag steht in `|cffffd100`. Der
geschlossene Knopf zeigt ohnehin Symbol und Namen des Gewählten — dieselbe
Zeile, aus der er stammt.

„Kennung eintippen" behält seinen Punkt: das ist eine **Handlung**, kein Wert
mit Symbol.

### Ein Attrappenfund, und diesmal einer, der nötig war

`MenuUtil.CreateButton(text, callback, data)` reicht die **Daten** an den
Rückruf durch, genau wie `CreateRadio`. Belegt: `Blizzard_Menu/Menu.lua:892`
ruft `responder(descriptionProxy:GetData(), menuInputData, menuProxy)`.

Die Attrappe gab hier **weniger her als das Spiel**: ihr `CreateButton` rief
`fn()` ohne Argument und traf einen Eintrag nur über seinen **Text**. Solange
Text und Wert gleich waren, fiel das nicht auf. Ein Zauber trägt aber ein
Symbol im Text und eine Kennung als Wert — die Umstellung auf `CreateButton`
wäre damit nie richtig geprüft worden, und ein `nil` in der Datenbank wäre
nicht aufgefallen. Jetzt reicht sie die Daten durch, an allen drei Stellen
(`Klicken`, `Angebot`, `Aufbau`).

Dazu zwei Schärfungen am Prüfgerüst:

- `Aufbau()` schreibt neu die **Sorte** mit (`knopf` oder `punkt`). Ohne sie
  wäre nicht zu prüfen, ob ein Zauber als Knopf oder als Auswahlpunkt im Menü
  steht — und das ist genau der Unterschied, den der Nutzer sieht. Beides
  gehört gemessen: dass das Symbol dasteht **und** dass der Punkt weg ist. Ein
  Eintrag mit Symbol **und** Punkt wäre sonst grün.
- Das Prüf-Zauberbuch gab jedem Eintrag `iconID = 1`. „Jeder Eintrag trägt
  **sein** Symbol" wäre damit auch grün, wenn der Code überall dasselbe nähme.
  Jetzt trägt jeder Eintrag seine eigene Zahl, und die Behauptung nennt die
  ganze Folge, nicht nur „fängt mit `|T` an" — eine verdrehte Folge
  (Breite vor Höhe) käme sonst durch.

### Prüfung

Neun Durchläufe, 0 Fehlschläge in sechs Varianten. Die Seite „Klickzauber"
steht unverändert bei **430 von 440**: ein Symbol im Text kostet keine Höhe.

Neu: Abschnitt 11c, ein Client **ohne `CreateTextureMarkup`**. Erwartet und
geprüft: die Liste läuft weiter, ohne Bild, mit Namen und richtiger Kennung,
und der Eintrag bleibt ein **Knopf**. Die Sorte hängt am Symbol der Zeile und
nicht daran, ob die Folge gebaut werden konnte — sonst hätte so ein Client
wieder Auswahlpunkte, und zwar still.

### Was nicht belegt ist

**Wie es aussieht.** Ob 16 Einheiten die richtige Größe sind, ob die Symbole
in einer 87 Einheiten breiten Spalte neben dem Namen noch Platz lassen und ob
die Einfärbung des Gewählten im offenen Menü genügt — das sieht nur das Auge.
Die Attrappe rechnet keine Textbreiten und zeichnet nichts.

**Ob `|T...|t` in einem Menüeintrag wirklich gezeichnet wird.** Dass ein
FontString die Folge auswertet, ist Alltag; dass Blizzard sie in einem
**Menüeintrag** verwendet, ist in keinem der beiden Bäume zu finden (gesucht
nach `CreateButton`/`CreateRadio` mit `|T` und mit `CreateTextureMarkup` —
Nulltreffer). Der Menüeintrag ist ein gewöhnlicher FontString
(`MenuTemplates.lua:307-309`, `MenuVariants.CreateFontString`), es spricht
also nichts dagegen — belegt ist es nicht.

### Offene Schuld

Die Einfärbung des Gewählten ist eine feste Farbe im Code (`|cffffd100`) und
keine der Schriftfarben, die das Spiel führt. Richtiger wäre
`NORMAL_FONT_COLOR:WrapTextInColorCode(...)` — so macht es Blizzard in
`Blizzard_ClickBindingUI.lua:222`. Nicht gemacht, weil `NORMAL_FONT_COLOR` ein
globales Objekt ist, dessen Vorhandensein erst zu prüfen wäre, und der
Rückfall dann doch wieder eine feste Farbe ist.

---

## 0.15.0 — Der Gruppenrahmen bemerkte den eigenen Verlust nicht

> „wieso registriert der gruppenframe nicht meinen Lebens bzw. Manaverlust"

Ein echter Fehler, und ein lehrreicher: er stand seit 0.1.0 im Code und ist
durch **jeden** Prüflauf gekommen.

### Was passiert ist

In einer Gruppe steht der Spieler mit dem Token `"player"` in der
**Gruppenliste** — `Rahmen/Gruppe.lua:63/66` baut sie so, und das ist richtig:
die `party`-Token zählen einen selbst nicht mit, `party1` ist der erste
*andere*. Derselbe Token trägt den **Spielerrahmen**
(`Rahmen/Charakter.lua:37`).

**Zwei Knöpfe auf einem Token.** Das Verzeichnis `nachEinheit` in
`Rahmen/Knopf.lua` trug aber einen **einzelnen** Knopf je Token:

```lua
nachEinheit[charakter] = knopf
```

`Rahmen/Charakter.lua` weist nach `Rahmen/Gruppe.lua` zu — der Spielerrahmen
hat den Gruppenknopf also verdrängt. `UNIT_HEALTH` und `UNIT_POWER_UPDATE`
fanden über `ZuEinheit` nur noch den Spielerrahmen, und die eigene Zeile im
Gruppenrahmen blieb stehen. Betroffen waren Lebensbalken, Ressourcenbalken
**und** Indikatoren — alle drei Lauscher gingen denselben Weg.

Im Schlachtzug fällt es nicht auf: dort heißt die eigene Zeile `raid<N>`, und
der Spielerrahmen bleibt `player`. In einer Gruppe und allein fällt es sofort
auf.

### Die Behebung

`nachEinheit[token]` trägt jetzt eine **Liste**. Dazu zwei Mittel:
`K.AlleZuEinheit(token)` (nie `nil`, notfalls leer) und
`K.EinheitAuffrischen(token, was)` für die drei Lauscher.

**`K.ZuEinheit` gibt es nicht mehr.** Den Namen stehen zu lassen und nur die
Rückgabe zu ändern wäre die schlechtere Wahl gewesen: ein Aufrufer, der weiter
einen einzelnen Knopf erwartete, bekäme eine Tabelle, und `if knopf then` wäre
immer wahr — der Fehler wäre still zurück. So fällt jede Aufrufstelle beim
Laden auf. Genau das ist beim Umbau passiert: `Pruefung/rahmen_dry.lua`
Abschnitt 8e brach ab und ist dabei gleich geschärft worden.

Ebenso die Liste der Spielerknöpfe im Ressourcenbalken (`spielerKnoepfe` statt
`spielerKnopf`): dieselbe Falle, dieselbe Behebung.

### Warum kein Prüflauf das gefunden hat

**`UNIT_HEALTH` und `UNIT_POWER_UPDATE` wurden in keinem Trockenlauf je
gefeuert.** Die Lauscher waren angemeldet, ihr Inhalt war ungeprüft. Eine
Prüfung, die ein Ereignis nie auslöst, prüft den Lauscher nicht — und ein
Lauscher, der nie läuft, ist einer, der beim ersten Bedarf das Falsche tut.

Neu ist darum Abschnitt 12 in `voll_dry.lua`, der den gemeldeten Fall
nachstellt: Gruppe mit drei, Ereignis mit `"player"` gefeuert, und **am Balken
gemessen** — nicht am Verzeichnis. Dass zwei Knöpfe eingetragen sind, ist die
halbe Antwort; der Nutzer sieht den Balken. Mit dem alten Verzeichnis meldet
der Abschnitt wörtlich „der Lebensbalken von gruppe geht beim Verlust nicht
mit" und „der Ressourcenbalken von gruppe geht beim Verbrauch nicht mit".

Dazu drei Proben, die beim Setzen der Gegenproben erst entstehen mussten:

- **`UNIT_POWER_FREQUENT`** geht im Modul einen eigenen Weg (nur die Knöpfe des
  Spielers, weil es mehrmals je Sekunde feuert). Eigener Weg heißt eigene
  Probe — sonst wäre dort wieder ein einzelner Knopf möglich.
- **Die Indikatoren** haben ihren eigenen Lauscher. Eine Probe über
  `UNIT_HEALTH` genügte **nicht**: dort läuft auch der Lebensbalken, und sein
  `K.EinheitAuffrischen` frischt jedes Modul des Knopfes mit auf — der eigene
  Weg der Indikatoren wäre verdeckt gewesen und hätte kaputt sein dürfen.
  Gemessen wird darum über `UNIT_NAME_UPDATE`: das hat genau **einen**
  Lauscher.
- Für den Lebensindikator musste der Fall erst **hergestellt** werden: die
  Vorgabevorlagen sind verschieden — `gruppe` trägt Name und Aggro, `spieler`
  Name und Leben. Einen Lebensindikator auf beiden hat erst, wer ihn im
  Designer dazulegt.

### Prüfung

Neun Durchläufe, 0 Fehlschläge in sechs Varianten. Acht eigene Gegenproben,
**sechs schlagen an**. Die zwei anderen:

1. **„Nie doppelt eintragen" weggenommen** — bleibt grün. `Zuweisen` trägt den
   vorherigen Token immer zuerst aus, und beim zweiten Aufruf mit demselben
   Token ist das genau dieser Eintrag; die Zahl bleibt gleich. Die Prüfung ist
   also Vorsorge für einen Weg, den es heute nicht gibt. Sie bleibt stehen,
   weil sie nichts kostet und der Tag kommt, an dem jemand `Zuweisen` ohne den
   vorherigen Austrag ruft.
2. **Die Liste der Spielerknöpfe wieder einwertig** — bleibt grün, und der
   Grund ist eine Entwurfsentscheidung: die Punkteleiste entsteht **nur auf
   Einzelrahmen** (`Sp.IstEinzel`), weil eine Leiste an jedem der vierzig
   Schlachtzugsknöpfe der teurere der beiden Fehler wäre. Zwei Einzelrahmen auf
   `"player"` gibt es nicht. Die Liste ist dort also ebenfalls Vorsorge — die
   Probe hält jetzt dafür fest, dass der Gruppenknopf **keine** Leiste bekommt,
   damit diese Entscheidung beim nächsten Umbau nicht still verschwindet.

### Was nicht belegt ist

**Ob ein Charakterereignis einmal je Token feuert oder nur einmal überhaupt.**
`UNIT_HEALTH` trägt in der Doku `UniqueEvent = true` und als Nutzlast einen
`UnitTokenVariant` — beides ist in keinem der beiden Quellbäume erklärt. Dafür,
dass es je Token feuert, spricht Blizzards eigener Code: `Blizzard_RaidUI.lua`
sucht in der Nutzlast nach `raid([0-9]+)`, `TargetFrame.lua` vergleicht sie mit
`"target"` — beide können nicht derselbe eine Token sein.

Gilt das, ist mit der Liste alles erledigt. Gilt es nicht, bliebe ein zweiter
Fall offen: zwei **verschiedene** Token, die denselben Charakter meinen (die
eigene Zeile `raid3` und der Spielerrahmen `player`). Dagegen hilft keines der
naheliegenden Mittel sauber — `UnitIsUnit` ist
`SecretWhenUnitComparisonRestricted`, `UnitGUID` ist
`SecretWhenUnitIdentityRestricted`; beide könnten einen Geheimwert geben, und
ein Geheimwert als Tabellenschlüssel wirft. Der belegte Weg wäre dann
`RegisterUnitEvent` je Knopf, das die Maschine abgleichen lässt — der fügt
allerdings `Enum.ForbiddenAspect.EventRegistrations` am Knopf hinzu, und Sanas
Knöpfe sind geschützt. Nicht gebaut, weil nicht belegt ist, dass es gebraucht
wird.

### Offene Schuld

Die eigene Zeile im Gruppenrahmen bekommt **keine** Punkteleiste (Kombopunkte,
Runen) — siehe oben, das ist die Entscheidung von 0.1.0. Ob sie dort gewollt
wäre, ist eine Frage an den Nutzer und keine, die der Code beantworten kann.

---

## 0.16.0 — Vererbung, und das Ziel des Mitglieds

> „was noch fehlt ist der Targetframe an der Gruppe, das haben wir im Vorgänger auch
> selber gebaut können es also komplett übernehmen ohne gross zu was neu zu
> bauen, dann hätte ich noch gern eine Verbungsfunktion, zum Beispiel Zielframe
> gleiches Design wie Player die Klickzauber aber nicht vererben"

Zwei Sachen in einer Auslieferung, auf Wunsch des Nutzers. Gebaut und geprüft
wurden sie nacheinander.

# Teil 1: Vererbung je Bereich

**Lebendig, nicht abgeschrieben.** Ändert sich die Quelle, ändert sich der Erbe
mit. Das ist die Entscheidung des Nutzers; die Alternative (einmal kopieren)
gab es bei den Klickzaubern schon.

```lua
SanaDB.rahmen[<rahmen>]["erbt"] = { ["aussehen"] = "spieler", ... }
```

Sechs vererbbare Dinge je Rahmen: die fünf Bereiche (`aussehen`, `ressourcen`,
`auren`, `aggro`, `klick`) **und die Vorlage** (Knopfmaße und Indikatoren).

`erbt` steht **neben** den Bereichen, ist aber keiner. Damit das so bleibt,
läuft `RahmenAuffuellen` jetzt über `Sp.BEREICHE` statt über `pairs(JE_RAHMEN)`
— `Sp.BEREICHE` ist die eine Wahrheit, und `Sp.BereicheStimmen()` hält den
Abgleich fest.

**`Sp.Rahmenteil` ist die eine Stelle, an der die Vererbung wirkt** — eine
Zeile, die den Rahmen auf `Sp.Quelle(rahmen, bereich)` umschreibt. Weil jedes
Modul und jede Seite ohnehin darüber liest, erben sie alle auf einmal.

**Ein `nil` im Vorgabenkonstruktor ist hier richtig** und nicht der Fall von
Regel 9 („Vorgaben, die aus heißen, müssen dastehen"): dort ging es um einen
Haken mit zwei Zuständen, hier gibt es keinen zweiten Zustand — „nicht geerbt"
**ist** der fehlende Schlüssel.

**Kreise.** `Sp.Erben` verweigert jede Einstellung, die einen Kreis ergäbe, und
die Oberfläche bietet eine solche Quelle gar nicht erst an. Die Auflösung
selbst ist trotzdem gesichert: eine Datenbank kann nach einem Absturz alles
enthalten, und `Sp.Rahmenteil` läuft bei jedem Auffrischen. Bei einem Kreis
fällt sie auf den eigenen Abschnitt zurück und **nennt den Grund** — still
zurückfallen wäre falsch, `/sana vererbung` sagt es.

**Die gesperrte Oberfläche ist eine Zusage, keine Garantie.** Der eigentliche
Riegel liegt im Datenmodell: `Sp.Setzen`, `V.Gesperrt`, `Z.Gesperrt`. Schrieben
die Seiten durch, änderte der Nutzer beim Bearbeiten des **Erben** still die
**Quelle** — und damit jeden anderen Erben derselben Quelle gleich mit. Er legt
einen Indikator im Zielrahmen und findet ihn hinterher im Spielerrahmen. Das
ist der Fehler, den „lebendig" am ehesten erzeugt, und er ist nicht
zurückzunehmen.

Die Vererbung bekam eine **eigene Seite**, und der Grund ist gemessener Platz:
„Aussehen" steht bei 414 von 440, „Klickzauber" bei 430, „Ressourcen" bei 429 —
eine Auswahl kostet 26. Die Rahmenseiten zeigen den geerbten Zustand darum in
ihrer **Überschrift**, die es schon gibt; das kostet nichts.

Ein Rest-Loch bleibt bewusst offen: `Oberflaeche/Einstellungen.lua` gibt die
Tabelle einmal beim Anmelden an `Settings.RegisterAddOnSetting`, und Blizzard
schreibt selbst hinein. Erbt der Rahmen, wird der Haken dort jetzt
**weggelassen**. Wer die Vererbung **nach** dem Anmelden einstellt, hat einen
Haken, der in den eigenen (dann ungelesenen) Abschnitt schreibt — er wirkt
nicht, er zerstört nichts.

# Teil 2: Das Ziel des Mitglieds

An jedem Gruppenknopf hängt jetzt ein kleiner Rahmen mit dem Ziel dieses
Mitglieds. Die Technik kommt aus dem **eigenen Vorgänger** des Nutzers
(dort, Mitgliederlogik Z. 254-528) — im
Vorbild gab es das nicht. Übernommen ist die Technik, neu gebaut in
Sanas Begriffen.

**Ein siebter Rahmen**, `gruppenziel` („Ziel des Mitglieds"). Damit bekommt er
alles, was die sechs haben: fünf Bereiche, eine Vorlage, eine Klickzauberliste,
eine Zeile in jeder Rahmenwahl — und er ist Quelle wie Ziel der Vererbung aus
Teil 1. Genau darum war das die Reihenfolge.

**Der Kern ist ein Befund aus dem Vorgänger:** Einheiten der Art `raid3target`
bekommen **keine eigenen Ereignisse**. In Sana wiegt das schwerer als im Vorbild,
denn seit 0.15.0 geht jedes Auffrischen über das Verzeichnis `nachEinheit` —
ein Token ohne Ereignisse findet dort nie etwas. Darum ein Takt: alle 0,25 s,
**nur für sichtbare** Knöpfe, und ein volles Auffrischen genau dann, wenn das
Mitglied sein Ziel wechselt (`UNIT_TARGET`). Der Takt wird **abgeschaltet**
(`SetScript("OnUpdate", nil)`), wenn die Sache aus ist — ein `OnUpdate`, das
nichts tut, läuft trotzdem sechzigmal je Sekunde.

Was der Takt auffrischt, ist abgeleitet und nicht abgeschrieben: `leben`,
`ressource`, `kraft` plus die Quellen, die Module angemeldet haben (heute
`aggro`). Eine Liste von Hand wäre die nächste, die beim Hinzufügen einer
Quelle vergessen wird.

Belegstellen, alle in beiden Quellbäumen zeichengleich:

- **`SetIgnoreParentAlpha`** (`SimpleFrameAPIDocumentation.lua:1362-1370`) ist
  **nicht** `IsProtectedFunction` — `SetIgnoreParentScale` direkt daneben
  (`:1372-1381`) schon. Ohne das Alpha-Ignorieren verblasst das Bild des Ziels,
  wenn sein Besitzer außer Reichweite ist, obwohl das Ziel danebensteht.
- **`RegisterUnitWatch`** (`Blizzard_RestrictedAddOnEnvironment/SecureStateDriver.lua:38-44`,
  `:73-90`) stellt die Sichtbarkeit nach `UnitExists` und setzt `statehidden`;
  `UnregisterUnitWatch` (`:47-49`) **versteckt nicht**. Ein Lua-`Show`/`Hide`
  auf einem geschützten Knopf wäre im Kampf verboten.
- **`UNIT_TARGET`** (`UnitDocumentation.lua:4852-4861`), Nutzlast `unitTarget`.

Der Token ist `<einheit>target`, **beim Spieler aber `target`**. Gesetzt wird er
über `K.Charakter`, läuft damit durch die Kampfaufschiebung und durch das
Verzeichnis.

**Die Reparatur.** Der sichere Gruppen-Header verteilt die Einheiten *nach*
`GROUP_ROSTER_UPDATE`; wer dann schon nachzieht, liest den alten Stand. Im Vorgänger
war das gemessen: ein Knopf trug `party4target` statt `target`. Eine Prüfung im
Takt, höchstens alle zwei Sekunden, stellt das richtig. Die Gegenprobe dazu
(kein `PLAYER_REGEN_ENABLED`-Lauscher) reißt in Sana mit **genau diesem
Fehlerbild** — die Lücke ist also keine Eigenheit des Vorgängers.

Der Halter der Gruppe und ihr Verschiebegriff bleiben unberührt: `AuslegenJetzt`
**rechnet** die Maße aus `Masse()` und `Belegte()`, es misst keine Kinder.
Nachgemessen und mit zwei Mutationen scharf gemacht.

# Nebenbei behoben: die Blätterung erreichte die letzten Zeilen nicht

Gefunden beim Bau von Teil 1. Auf der Seite „Klickzauber" stand

```lua
versatz = Klemmen() + KLICK_ZEILEN
if versatz > #Liste() - KLICK_ZEILEN then versatz = 0 end
```

Bei **sieben** Zeilen ist `0 + 5 = 5` und `5 > 7 - 5 = 2`, also sofort zurück
auf 0: der Knopf blätterte **gar nicht**, die Zeilen 6 und 7 waren nicht zu
sehen. Bei zwölf Zeilen kamen 11 und 12 nie dran. Eine Zeile, die der Nutzer
nicht sehen kann, kann er auch nicht löschen — genau der Grund, aus dem die
Blätterung in 0.12.0 überhaupt gebaut wurde.

Jetzt geht es eine Seite weiter, aber höchstens bis zum größten Versatz, der
die letzte Zeile noch zeigt; erst wer dort steht, fängt wieder vorn an. Die
Probe fährt 7, 12, 5 und 3 Zeilen und verlangt, dass **jede** Zeile einmal auf
Platz 1 gestanden hat — und sie frischt vorher mit leerer Liste auf, damit sie
eine frisch geöffnete Seite misst. Ohne das deckte der Versatz der vorigen
Runde gerade den Fall zu, der kaputt war.

# Prüfung

Elf Durchläufe, 0 Fehlschläge in sechs Varianten. Zwei neue Trockenläufe
(`vererbung_dry.lua`, `gruppenziel_dry.lua`). Höhen: gruppe 388 (vorher 210),
aussehen 414, schatten 306, klick 430, vererbung 350, anordnen 246, designer
64, ressourcen 429, auren 404, aurenarten 405, aggro 391 — alle von 440, und
alle unverändert, auch wenn ein Rahmen alle sechs Dinge erbt.

Von den Bauteilen 45 von 47 und 43 von 44 Gegenproben. Dazu **26 eigene,
unabhängig gesetzte** — elf zur Vererbung, eine zur Blätterung, vierzehn zum
Zielrahmen. **26 von 26 schlagen an**, nachdem ich eine eigene fehlerhafte
korrigiert hatte: „Vorgabe an = true" blieb zunächst grün, weil meine Mutation
einen zweiten Schlüssel **vor** den bestehenden setzte — im Lua-Konstruktor
gewinnt der spätere, die Mutation war folgenlos.

Vier Attrappenfunde in dieser Runde, zwei in jede Richtung:
`RegisterAddOnSetting` gab nicht her, **was** angemeldet wurde, und schrieb
nicht in die Tabelle, obwohl das Spiel es tut; `IsMouseEnabled` ist auf einem
**Frame** von sich aus falsch, eine Sperrprobe an einem Frame wäre also auch
ohne Sperre wahr; `SetIgnoreParentAlpha` fiel an den Mitschreiber und gab
höflich `self` zurück, wo das Spiel nichts gibt; und `RegisterUnitWatch` setzte
nur einen Merker, statt die Sichtbarkeit wie das Spiel **sofort** zu stellen —
damit war „nur sichtbare auffrischen" überhaupt nicht zu prüfen.

# Was nicht belegt ist

- Ob `RegisterUnitWatch` den Zielknopf im Spiel wirklich zeigt und versteckt,
  und ob ein Kind eines geschützten Knopfes selbst als geschützt zählt.
  `/sana gruppenziel` nennt darum je Knopf Token **und** Sichtbarkeit.
- Ob `SetIgnoreParentAlpha` auf einem geschützten Kind trägt.
- Ob die Zielknöpfe am Bildrand abgeschnitten erscheinen: der Halter ist
  `SetClampedToScreen(true)`, die Zielknöpfe ragen darüber hinaus.
- Wie 60 × 20 aussieht, und ob die Seitenleiste mit elf Seiten noch passt
  (gerechnet 242 von 452, nicht gemessen — eine Leiste misst kein Trockenlauf).
- Ob `EnableMouse(false)` im Spiel jeden Klick abhält und wie ein gesperrter
  Baustein aussieht.

# Offene Schuld

- **Der Aurenbehälter eines Zielknopfes bekommt bei `UNIT_TARGET` kein neues
  `SetUnit`**: der Token bleibt `party1target`, der Charakter dahinter ist ein
  anderer. Ob der Behälter von selbst nachzieht, ist nicht belegt und auch
  nicht abzuschauen.
- `Module/Aggro.VorgabeLegen` setzt seinen Merker auch dann, wenn
  `V.Hinzufuegen` auf einer geerbten Vorlage verweigert — der Vorgabe-Indikator
  wird dann nie gelegt. Betrifft nur eine Vererbung, die vor dem ersten
  Anmelden eingestellt ist.
- `Oberflaeche/Einstellungen.lua` kennt den siebten Rahmen nicht, wie schon die
  anderen sechs nicht.
- Zwei Gegenproben des ersten Bauteils schlagen nicht an: `F.Sperren` stellt
  die Sperre beim Bauen (jeder heutige Aufrufer frischt danach ohnehin auf) und
  `Sp.Abdruck` sortiert (alle Proben vergleichen denselben Abschnitt mit sich
  selbst). Beide bleiben als Vorsorge stehen.

---

## 0.17.0 — Der Glanzregler war wirkungslos

> „der regelr für die Glanzkante ist ohne Funktion aktuell schein überall
> Glanzkante auf maximal eingestellt"

Ein Fehler von mir aus 0.11.0, und zwar genau an der Stelle, an der ich damals
besonders sorgfältig zu sein glaubte.

### Was falsch war

0.11.0 hat die Stärke des Schimmers aus dem Verlauf in die **Scheitelfarbe**
verschoben, mit der Überlegung, beides multipliziere sich — und der Fehlschlag
sei dann der schonendere, falls eine Maske den Verlauf schluckt.

**Beides multipliziert sich nicht.** `SetVertexColor` und `SetGradient`
schreiben **denselben Kanal**: die Scheitelfarben des Vierecks. Der spätere
Aufruf gewinnt, der frühere ist weg. `SchimmerStellen` lief **nach**
`SetVertexColor` — der Schimmer stand damit immer auf 1, also auf Anschlag,
und der Regler war wirkungslos. Genau das, was gemeldet wurde.

Belegt in Blizzards eigenem Code, an der deutlichsten Stelle, die es dafür
gibt: `Blizzard_SharedXML/MarchingAnts.lua` setzt in `SetColor` (Z. 136-143)
allen fünf Texturen eine Scheitelfarbe, und in `SetGradient` (Z. 145-170) denen,
die einen Verlauf bekommen, einen Verlauf — und denen, die „den vollen Verlauf
nicht bekommen", **ersatzweise eine flache Scheitelfarbe** (Z. 161-162 und
167-168, Kommentar dort: „TODO: Interpolate the sides that don't get the full
gradient"). Entweder-oder, nie beides. In beiden Quellbäumen trägt keine
einzige Textur beides — was ich in 0.11.0 noch als Hinweis darauf gelesen
hatte, dass das Zusammenspiel *unbelegt* sei. Es war der Beleg selbst.

Die Sorge von damals hat sich erledigt: eine Maske wirkt je Bildpunkt auf das
Alpha, Scheitelfarben sind ein anderer Weg — und der Nutzer **sieht** den
Schimmer ja. Er sah ihn nur immer voll.

### Die Behebung

Die Stärke steht wieder im Verlauf (`0` unten, `0,24 · Stärke` oben), und der
Schimmer bekommt **keine** Scheitelfarbe mehr. Eine Zeile, die aussieht, als
bestimme sie etwas, und die der nächste Aufruf wegwischt, ist schlimmer als
keine. Die **Linie** behält ihre Scheitelfarbe: sie hat keinen Verlauf, es gibt
dort nichts, was sie überschriebe.

Sana hat nur diese eine Stelle mit `SetGradient` — nachgesehen, keine zweite
Textur bekommt beides.

### Warum sechzehn Gegenproben das nicht gefunden haben

**Die Attrappe schrieb `_vertex` und `_gradient` getrennt mit.** Eine
Behauptung über die Scheitelfarbe war damit auch dann wahr, wenn ein späterer
Verlauf sie im Spiel längst überschrieben hatte. 0.11.0 hat genau diese
Behauptung aufgestellt — „der Schimmer trägt bei 100 % eine Scheitelfarbe von
0,24" — und sie war im Trockenlauf wahr und im Spiel bedeutungslos.

Die Attrappe stellt die Überschreibung jetzt nach: `SetGradient` löscht
`_vertex`, `SetVertexColor` löscht `_gradient`. Mit dieser einen Änderung
meldet der bestehende Lauf den Fehler sofort.

**Ehrlich dazugesagt:** die neuen Behauptungen messen den **Verlauf** und
kommen darum auch ohne die Attrappenänderung zum Ziel — nachgemessen, die
Mutation „Attrappe wieder stumpf" allein schlägt nicht an. Die Änderung bleibt
trotzdem, weil sie die Klasse des Fehlers festhält: wer künftig wieder beides
auf eine Textur setzt, fällt auf.

### Und eine Lücke in der Prüfung selbst

Bis hierher fuhr der Lauf auf der Seite „Schatten und Glanz" **nur den
Schattenregler**, und auch den nur bis in die Datenbank. Der **Glanzregler** war
von keiner Behauptung gedeckt — und der Weg von der Datenbank bis an die Textur
ist genau der, der kaputt war.

Neu wird er gefahren wie der Nutzer ihn fährt: Haken an, Regler auf 100,
messen; Regler auf 50, messen. Gemessen wird am **Verlauf des Knopfes**, nicht
an der Datenbank, und zwei Stellungen statt einer — eine einzelne Messung wäre
auch dann wahr, wenn der Regler nichts bewirkt. Gegen den Stand von 0.16.0
meldet sie wörtlich: „der Glanzregler kommt nicht an der Textur an: 100 % gibt
1, 50 % gibt 1".

### Prüfung

Elf Durchläufe, 0 Fehlschläge in sechs Varianten. Sechs eigene Gegenproben,
drei schlagen an. Die drei anderen, benannt:

1. **Der Deckel `math.min(1, …)` auf der Stärke** — unerreichbar: der Regler
   geht bis 200 %, und `0,24 · 2 = 0,48`. Erst ab etwa 417 % griffe er. Bleibt
   als Vorsorge stehen.
2. und 3. **Die beiden Attrappenänderungen** — siehe oben, die Behauptungen
   messen den Verlauf unmittelbar.

### Was nicht belegt ist

Wie stark 0,24 im Spiel aussieht, und ob der Unterschied zwischen 50 % und
100 % am Bildschirm deutlich genug ist. Die Zahl stammt aus dem Vorgänger; dass der
Regler jetzt **wirkt**, ist gemessen, wie weit er wirken sollte, nicht.

---

## 0.18.0 — Indikatorenkatalog und neun neue Quellen

Der Designer bietet die Indikatoren jetzt als **Katalog** an: siebzehn fertige
Einträge mit Vorgaben, statt eines leeren Textfeldes, das man selbst
einstellen muss. Neun davon sind neue Quellen, die Sana vorher nicht hatte —
Zustand, Rolle, Anführer, Kampf, Bereitschaftsprüfung, Schlachtzugsmarker,
Stufe, Einstufung und Zielzähler. Dazu zwei alte Fehler in
`Module/Indikatoren.lua`, die vorher nicht auffallen **konnten**.

### Der Katalog

| | |
|---|---|
| Einträge | 17 (Leerer Text, Namenstext, Statustext, Gesundheitstext, Ressourcentext, Statussymbol, Rollensymbol, Anführersymbol, Kampfsymbol, Ready-Check, Marker (Spieler), Marker (Ziel), Stufe und Art, Einstufung, Zielzähler, Aggro (Rand), Aggro (Leiste)) |
| Wo | an der Stelle des alten Knopfes „Neu" |
| Neue Grafiken | **keine** — alle siebzehn laufen mit Blizzards eigenen Atlanten und Dateien |

Der Knopf **„Neu" ist weg**, weil der Katalog alles kann, was er konnte: sein
erster Eintrag („Leerer Text") legt genau dasselbe an. Gemessen hatte die
linke Spalte des Designers 353 von 372 Einheiten — für eine dritte Reihe
fehlten zehn. Der Tausch kostet null. „Hoch"/„Runter" sind auf 48 geschmälert
und teilen die Reihe mit „Entfernen" (98 + 8 + 48 + 4 + 48 = 206, genau die
Spaltenbreite).

Die **Quellenliste ist nach der Art gefiltert**: wer „Fläche" wählt, bekommt
„Stufe" nicht angeboten — sonst stellt man es ein und wundert sich, dass still
nichts erscheint. Die bereits gespeicherte Quelle bleibt in der Liste, auch
wenn sie nicht passt; sonst fiele sie beim nächsten Öffnen heraus.

### Die neun Quellen, und was sie dürfen

| Quelle | Arten | Ereignisse |
|---|---|---|
| Zustand (tot, offline) | Text, Symbol, Fläche, Rahmen | `UNIT_CONNECTION`, `UNIT_FLAGS`, `UNIT_HEALTH` |
| Rolle | Text, Symbol | `PLAYER_ROLES_ASSIGNED`, `GROUP_ROSTER_UPDATE` |
| Anführer | Symbol, Fläche, Rahmen | `PARTY_LEADER_CHANGED`, `GROUP_ROSTER_UPDATE` |
| Im Kampf | Text, Symbol, Fläche, Rahmen | `UNIT_FLAGS`, `PLAYER_REGEN_ENABLED`, `PLAYER_REGEN_DISABLED` |
| Bereitschaftsprüfung | Text, Symbol | `READY_CHECK`, `READY_CHECK_CONFIRM`, `READY_CHECK_FINISHED` |
| Schlachtzugsmarker | Symbol | `RAID_TARGET_UPDATE` |
| Stufe und Art | Text | `UNIT_LEVEL` |
| Einstufung | Text | `UNIT_CLASSIFICATION_CHANGED` |
| Zielzähler | Text | `UNIT_TARGET`, `GROUP_ROSTER_UPDATE` |

Jeder Ereignisname ist in **beiden** Quellbäumen nachgelesen.
`Kern/Faehigkeiten.EreignisGilt` fragt trotzdem jedes einzeln — mit Gegenprobe,
die zeigt, dass ein fehlendes Ereignis nur **sich** mitnimmt.

### Das Rollensymbol braucht keine eigene Grafik

Die Rolle darf ein Geheimwert sein, und sie als Tabellenschlüssel zu benutzen,
um daraus eine Grafik zu wählen, wirft. Blizzard hat dafür eine Schnittstelle
und sie **ausdrücklich für Addons freigegeben** —
`Blizzard_UnitFrame/Shared/UnitFrameUtil.lua:467-473` (forever), `:436-442`
(retail):

> „Returns possibly-secret roleIconTexture/showRoleIcon for callers that draw
> the role icon themselves. … Tainted callers must apply showRoleIcon with
> `SetAlphaFromBoolean`; `SetShown` does not accept secret arguments from
> tainted execution."

Sana reicht `roleIconTexture` unangesehen an `SetAtlas` und `showRoleIcon` an
`SetAlphaFromBoolean`. **Ohne eigene `textureMap`**, und das ist kein
Vergessen: ohne sie sind alle möglichen Werte Atlasnamen aus Blizzards eigenen
Tabellen, damit ist ohne Blick auf den Wert sicher, dass `SetAtlas` der
richtige Setzer ist. Mit eigener Karte wäre es „Pfad **oder** Atlas", und das
ließe sich an einem Geheimwert nicht fragen.

### Der Zielzähler geht über `UnitGUID`, nicht über `UnitIsUnit`

Das ist keine Sparsamkeit, sondern der einzige Weg, der überhaupt zählen kann.
`UnitIsUnit` (`UnitDocumentation.lua:2410`) trägt
`SecretWhenUnitComparisonRestricted`, und `SecretPredicatesDocumentation.lua`
sagt wörtlich: *„Comparisons involving compound unit tokens (eg.
'boss1target') are always secret."* `party1target` **ist** so ein
zusammengesetzter Token — die Antwort wäre immer geheim, und aus geheimen
Wahrheitswerten lässt sich nicht summieren.

**Einmal je Ereignis für alle Knöpfe.** Je Knopf eine Schleife über die Gruppe
wäre O(n²): im 40er 1600 Aufrufe, und `UNIT_TARGET` feuert im Kampf vielfach
je Sekunde. Stattdessen baut ein Durchlauf die Karte „Kennung des Ziels →
Anzahl", jeder Knopf schlägt darin nach. Gemessen: **10 `UnitGUID`-Aufrufe**
bei 5 Mitgliedern und 10 Knöpfen; der naive Weg wäre über 25 gewesen.

**Alles oder nichts.** Ein einziger Token, der nicht zu lesen ist, macht die
ganze Zahl **zu klein** — und eine zu kleine Zahl ist schlimmer als keine.
Also bricht der erste unlesbare Token ab, und die Anzeige bleibt stehen.
„Niemand hat ein Ziel" ist dagegen ein **Ergebnis**, kein Misserfolg: leere
Karte, Zähler zeigt 0.

### Drei Behebungen, die nicht im Auftrag standen

**Zwei alte Fehler in `Module/Indikatoren.lua`**, die mit einer einzigen
Quelle je Ereignis nie auffallen konnten:

1. `QUELLE_VON[ereignis]` war **ein** Name, jetzt eine Liste. `UNIT_FLAGS`
   tragen „Zustand" **und** „Kampf", `GROUP_ROSTER_UPDATE` drei Quellen —
   vorher gewann, wer zuletzt eingetragen wurde, und `pairs` ist ungeordnet.
2. `LauscherStellen` entschied **je Paar**: ein Paar mit gerade unbenutzter
   Quelle meldete das Ereignis wieder ab und zog der anderen Quelle den
   Lauscher weg. Jetzt je Ereignis.

Dazu: ein Ereignis **ohne Charaktertoken** endete in `K.AlleZuEinheit(nil)` —
einer leeren Liste, und es geschah schlicht nichts. Betrifft sieben der neun
neuen Quellen. Jetzt: alle Knöpfe.

**Und ein Loch seit 0.6.0:** `V.NeuerEintrag` setzte `klassenfarbe` nicht,
obwohl `V.FELDER` es als Auswahl über `{true, false}` führt. Unsichtbar, weil
`nil` genauso falsch wirkt wie `false` — gefunden von der neuen Behauptung
„jeder Katalogeintrag besteht `V.Pruefen` in jedem Feld".

### Die Schieberegler

`x`, `y`, `breite`, `hoehe` waren im Designer **schon** Schieberegler, mit
`min`/`max` aus `V.FELDER`. Offen blieb die Schrittweite, und die bleibt
**1** — nicht aus Trägheit:

- `F.Regler` rechnet daraus die **Stufenzahl** für
  `MinimalSliderWithSteppersMixin:Init` (das vierte Argument, nicht die
  Schrittweite). Bei −600…600 sind das 1200 Stufen.
- Eine gröbere Schrittweite wäre **falsch**, nicht nur gröber: das **Ziehen**
  auf der Vorschau schreibt jede ganze Zahl, auch 37. Bei Schritt 2 zeigte der
  Regler 38, während in der Vorlage 37 steht — und der erste Schritt am Regler
  machte die Lüge wahr.

Nebenbei beseitigt: die Knopfmaßgrenzen des Designers waren vier eigene Zahlen
neben `V.MASSE_GRENZEN`. Die Kommentare an beiden Stellen behaupteten seit
0.16.0, das sei erledigt — war es nicht.

### Prüfung

Zwölf Durchläufe, 0 Fehlschläge in sechs Varianten (`Pruefung/zustand_dry.lua`
kam dazu, 1072 Zeilen in 12 Abschnitten). Gemessene Höhen **jeder** Seite
unverändert gegenüber 0.17.0; die **linke** Spalte des Designers war bis
0.17.0 gar nicht gemessen und ist es jetzt — 353 von 372, über `GetTop`/
`GetBottom` gemessen und nicht gerechnet, denn genau dort kommt der Katalog
hin.

**31 Gegenproben aus dem Bau, alle 31 schlagen an.** Fünf schlugen zuerst
nicht an und haben je eine echte Lücke genannt, darunter zwei, die bleiben
müssen:

- **Ein Geheimwert ist im Prüfgerüst die Zeichenkette `"GEHEIM"`**, und in Lua
  5.1 lässt sich nicht erreichen, dass `not wert` darauf **wirft**. Im Spiel
  tut es das, in der Attrappe nie — ein nackter Wahrheitstest ist am
  **Ergebnis** nicht zu erkennen. Behoben, indem die Attrappe die **Fragen an
  `issecretvalue` mitschreibt**: `W.Lesbar` ist die einzige Stelle in Sana, die
  sie ruft, wer den Riegel wegnimmt, fragt nicht mehr.
- **Geheimhaltung gilt je Charakter.** Eine Attrappe mit einem „alles oder
  nichts"-Schalter kann die entscheidende Lage („einer der Gruppe ist nicht zu
  lesen, ich schon") nicht herstellen — und damit bleibt genau der Riegel
  ungeprüft, der eine zu kleine Zahl verhindert. Die Attrappe hält die
  Geheimhaltung jetzt **je Token**, so wie das Spiel.

**Dazu 14 eigene, unabhängige Gegenproben**, mit denen der Bau nachgeprüft
wurde. Zehn schlugen sofort an. **Drei Lücken kamen dabei heraus und sind
geschlossen:**

1. **Die Rolle war nur als Symbol geprüft.** Ein fest verdrahtetes `"TANK"`
   anstelle von `UnitGroupRolesAssigned` bestand jeden Lauf. Neuer Abschnitt
   6b fährt den Textweg: Wort, Wechsel, und der geheime Wert geht unangesehen
   durch.
2. **Der Riegel `teil.art ~= "symbol"` vor `Atlas` wurde von keinem Lauf
   getroffen** — die Arten-Karte lässt Atlas nur beim Symbol zu. Ein Riegel,
   den kein Lauf trifft, gibt beim nächsten Zusatz still nach. `M.Atlas` ist
   jetzt nach außen gegeben und der Riegel wird von Hand gefragt.
3. **„Der Spieler allein" fehlte.** `GetNumGroupMembers` gibt außerhalb jeder
   Gruppe 0; ein `return 0` statt `return 1` bestand jeden Lauf, und allein in
   der Welt stand der Zähler auf 0, obwohl man selbst zielte. Jetzt
   behauptet: allein mit Ziel zeigt 1, allein ohne Ziel zeigt 0 — und nicht
   die Zahl von vorhin.

Eine vierte eigene Gegenprobe („der Haken `vorher` wird zweimal je Ereignis
gerufen") schlägt nicht an, und das ist richtig: `KarteVeralten` ist
idempotent, ein zweiter Aufruf ändert nichts. Mein Fehler, keiner im Code.

### Was nicht belegt ist

- Ob ein **geheimer** Markerindex „kein Marker" bedeuten kann. `result` ist
  `Nilable = true`, und was nichts liefert, ist nicht geheim — darum ist der
  `nil`-Fall hinter `W.Lesbar` sauber. Kommt aber ein Geheimwert, der „kein
  Marker" heißt, bleibt die letzte Zelle stehen. Blizzards eigener Code trifft
  die Frage nicht. **Nur im Spiel messbar.**
- Ob `SingleColorValue` bei `SetAlphaFromBoolean` von 0…1 oder 0…255 läuft.
  Übergeben werden **1 und 0** — die beiden Werte, die in **beiden** Lesarten
  „ganz da" und „ganz weg" heißen.
- Ob `GetReadyCheckStatus` geheim sein kann. Sie steht in **keiner**
  Dokumentationsdatei, in keinem der beiden Bäume. Behandelt wie ein möglicher
  Geheimwert.
- Ob `UnitFrameUtil.GetUnitRoleIconDisplayInfo` auf **beiden** Clients liegt.
  Sie steht in beiden Quellbäumen (forever `:473`, retail `:442`), aber in
  keiner Dokumentationsdatei. Darum zur Laufzeit gefragt, mit Rückfall und
  einem Text-Weg daneben.
- Wie der Katalog **aussieht** — siebzehn Einträge in einer 114 Einheiten
  breiten Auswahlliste; „Marker (Spieler)" ist dort knapp.

### Nebenbei: Umlaute

`Werkzeug-umlaute.py` ist über den ganzen Baum gelaufen und hat in Kommentaren
und Anzeigetexten `oe`/`ae`/`ue` zu Umlauten gemacht —
`Kern/Aussehen.lua`, `Kern/Speicher.lua`, `Klick/Klickzauber.lua`,
`Oberflaeche/Fenster.lua`, `Oberflaeche/Minimapknopf.lua`. Der einzige echte
Nutzertext darunter ist `"geschützt: "` im `/sana`-Bericht des Minimapknopfes.
Nachgeprüft, und das ist der Punkt, auf den es hier ankommt: **kein
Tabellenschlüssel** hat einen Umlaut bekommen — die Quellennamen
(`["anfuehrer"]`, `["zielzahl"]`) stehen weiter in ASCII, nur ihre deutschen
**Anzeigenamen** tragen Umlaute. Zwei Stellen in `Module/Zustand.lua`, an denen
das Werkzeug einen Quellennamen im Kommentar umgestellt hatte, sind von Hand
zurückgesetzt.

### Noch offen

Die Seitenblätterung der Indikatorenliste (7 Zeilen) wird dringender — mit dem
Katalog sind Indikatoren jetzt billig anzulegen. `Oberflaeche/Designer.lua`
führt weiter keine Gruppenköpfe, und die Vorschau liest `aussehen` einmal beim
Aufbau. Die Auren sind in dieser Fassung **nicht** angefasst: Laufzeiten,
Stapel, Cooldownwischer und die Dispel-Grafiken kommen als eigene Runde.

---

## 0.19.0 — Die Gruppe nach Rollen sortieren

Ein Haken „Nach Rollen sortieren" auf der Seite „Gruppe", daneben drei
Rollensymbole, die per **Linksziehen** umzuordnen sind: Tank/Heiler/Schaden,
Tank/Schaden/Heiler, und so weiter — alle sechs Reihenfolgen sind erreichbar,
ohne dass eine Auswahlliste sie aufzählen muss. Gilt im Schlachtzug **und** in
der Gruppe.

### Die Rolle ist für Gruppenmitglieder nicht geheim — belegt

Das war die Frage, an der alles hing, und sie ist mit einem Satz beantwortet.
`UnitGroupRolesAssigned` trägt `SecretWhenUnitIdentityRestricted`
(`UnitDocumentation.lua:1318-1332`), und `SecretPredicatesDocumentation.lua:125-128`
sagt dazu wörtlich:

> „Guarded APIs and events produce secret values when the unit isn't
> player-controlled **or in the party/raid**."

Für `raid7` oder `party3` kommt also ein echter Wert. Die Sortierung ist damit
ganz gewöhnlich baubar — anders als der Zielzähler aus 0.18.0, dessen
`party1target` ein **zusammengesetzter** Token ist und dessen Ziel nicht in der
Gruppe sein muss.

**Blizzards eigener `CRFSort_Role` ist trotzdem kein Vorbild**
(`Blizzard_CompactRaidFrameContainer.lua:512-533` forever, `:458-479` retail):
dort steht `roleValues[role1]` — die Rolle **als Tabellenschlüssel**. Blizzards
Code ist untainted und darf das, ein Addon nicht. Sana fragt vorher `W.Lesbar`
und schlägt erst danach nach.

**Und bei einem unlesbaren Wert wird gar nicht sortiert.** Ein einziger Wert,
der nicht zu lesen ist, und die Gruppenreihenfolge bleibt unverändert stehen.
Eine halb sortierte Liste ist schlimmer als eine unsortierte: sie sieht aus wie
eine Sortierung, die genau einen Charakter an die falsche Stelle setzt, und man
sucht den Fehler bei sich. Dieselbe Hausregel wie beim Zielzähler.

### Eimer, nicht `table.sort`

Innerhalb derselben Rolle bleibt die **Gruppenreihenfolge** erhalten — raid1
vor raid2 vor raid3. Das verlangt eine **stabile** Sortierung, und
`table.sort` ist in Lua nicht stabil. Also ein Eimer je Rolle in der gewählten
Folge, die Liste einmal durchlaufen, hinten anhängen, Eimer aneinanderhängen:
O(n), keine Vergleichsfunktion, und „hinten anhängen" **ist** die
Ankunftsreihenfolge. Ein vierter Eimer am Ende nimmt alle, die keine Rolle
haben — hinten ist die einzige Stelle, die nichts behauptet, und Blizzard
wertet es ebenso (`NONE = 6`). In denselben Eimer fallen auch „Client ohne die
Funktion" und „der Aufruf wirft".

### `PLAYER_ROLES_ASSIGNED` muss an den Lauscher

Ohne dieses Ereignis sortiert sich bei einem Rollenwechsel **ohne**
Gruppenänderung nichts um — genau der Fund aus 0.18.0, wo die Quelle „Rolle"
daran hängt (`CompactUnitFrame.lua:39`, in beiden Bäumen). Es ist **fest**
angemeldet und nicht nur, wenn die Sortierung an ist: ein Lauscher, der mit dem
Haken an- und abgemeldet wird, wäre eine zweite Stelle, die von der Einstellung
wissen muss, und beim Laden steht der Haken schon in `SanaDB`, während die
Oberfläche noch nicht geladen ist. Regel 5 — eine Reihenfolgeabhängigkeit nimmt
man weg, statt sie richtigzustellen. Kosten: das Ereignis feuert bei einer
Rollenzuweisung, also praktisch nie.

### Eine Liste in den Vorgaben braucht einen Heiler

`rollenFolge` steht als `{"TANK", "HEALER", "DAMAGER"}` in den Vorgaben, und
das ist bei **fester** Länge tragbar — eine heile Folge trägt immer genau die
drei Rollen, nur anders geordnet, es gibt also nichts zu löschen, was
`Auffuellen` zurückbringen könnte (anders als bei `klick.liste`, wo genau das
der Grund war, die Vorgabezeilen nicht dorthin zu schreiben).

**`Auffuellen` genügt aber nicht.** Auf ein gespeichertes `{"HEALER"}` legt es
Platz 2 und 3 aus der Vorgabe und macht `{"HEALER","HEALER","DAMAGER"}` daraus
— Tank fehlt, Heiler doppelt, und jeder Tank fiele in den Eimer „keine Rolle".
Darum heilt `Rahmen/Gruppe.lua` die Folge bei **jedem Lesen**: Fremdes und
Doppeltes fliegt weg, Fehlendes wird in Vorgabefolge ergänzt, überzählige
Plätze werden geräumt. Gelaufen wird über die Plätze 1 bis 3 und nicht mit
`ipairs` — das bricht am ersten Loch ab.

### Das Zieh-Widget

Ein neuer Baustein `F.Rollenfolge`. **Ein** Greifrahmen für alle drei Symbole,
nicht drei: welches Symbol angefasst wurde, sagt die Zeigerstelle, und die
braucht die Rechnung beim Ablegen ohnehin. Nebeneffekt, der sich gelohnt hat —
der Streifen ist **ein** bedienbares Teil, und damit greift `F.Sperren` ohne
eine neue Zeile in `BEDIENTEILE`.

Gezogen wird selbst gerechnet, wie im Designer: `GetCursorPosition()` geteilt
durch die wirksame Skalierung. Gemessen wird die **Mitte** des gezogenen
Symbols, nicht der Zeiger — wer ein Symbol halb über seinen Nachbarn zieht, hat
den Nachbarn gemeint. Der Hinweis („Linksziehen: Reihenfolge ändern") steht im
`GameTooltip` und nicht in einem `F.Hinweis`: der **misst** seine Höhe, und
zwei Zeilen Prosa hätten mehr gekostet als der ganze Baustein.

Keine Blizzard-Vorlage, also kein karger Rückfall nötig — ein `Button` und drei
Texturen gibt es auf jedem Client. Fehlen können die **Atlanten**; dafür gibt
es T/H/S auf farbiger Fläche. Drei nicht zu unterscheidende Vierecke wären
nicht umzuordnen.

### Prüfung

Dreizehn Durchläufe, 0 Fehlschläge in sechs Varianten.
`Pruefung/rollen_dry.lua` kam dazu (1002 Zeilen, 14 Abschnitte). Die Seite
„Gruppe" steht jetzt bei **420 von 440** nutzbaren Einheiten — gemessen, nicht
gerechnet. Kosten: genau eine Spaltenreihe, 32 Einheiten. Zwanzig bleiben, und
die nächste Sache, die dort hin will, braucht eine eigene Seite.

Die Attrappe hält die Rolle jetzt **je Token** (`welt.rollen`), nicht einen
Wert für alle — stehen alle auf Heiler, ist jede Reihenfolge dieselbe und ein
Lauf wäre auch grün, wenn gar nicht sortiert wird. Dazu `welt.rollenGeheim`
für den Fall „die Rolle eines Mitglieds ist unlesbar, die Identität aber
nicht".

**46 Gegenproben aus dem Bau, 45 schlagen an.** Die eine, die es nicht tut, ist
ehrlich benannt: der Riegel `type(rolle) == "string"` vor dem
Tabellennachschlag ist in Lua 5.1 nicht messbar — ein Tabellen**lesen** mit
`nil`-Schlüssel ist erlaubt und ergibt `nil`, nur das Schreiben wirft. Der
Riegel bleibt als Absichtserklärung stehen, aber er hat kein Verhalten, über
das sich eine Behauptung aufstellen ließe.

**Dazu 8 eigene, unabhängige Gegenproben.** Fünf schlugen sofort an
(Eimer-Aliasing, Folge umgekehrt, Spieler wieder vorn angehängt, Eimer „keine
Rolle" nicht ausgeschüttet, `G.Rollenfolge` gibt eine Kopie). **Eine Lücke kam
heraus und ist geschlossen:**

> `G.Rollenfolge()` gibt die Tabelle **aus der Datenbank** zurück, keine Kopie.
> Ordnete das Ziehen sie an ihrem Platz um, statt in einer eigenen Liste zu
> rechnen, wäre die Einstellung schon verändert, **bevor** `G.FolgeStellen` sie
> geprüft und geheilt hat — und bei einem gesperrten Baustein, der das
> Schreiben abweist, bliebe die Änderung trotzdem stehen. Das Widget kopiert
> richtig, aber keine Behauptung hielt es fest. Jetzt wird an der **alten**
> Tabelle gemessen: sie muss hinterher tragen, was sie vorher trug — gesperrt
> und ungesperrt.

Zwei weitere eigene Gegenproben schlugen nicht an, und beide Male war es mein
Fehler, keiner im Code: eine Mutation griff auf einen Namen zu, der an jener
Stelle noch nicht deklariert ist (und war damit folgenlos), und eine zweite
traf denselben nicht messbaren Riegel wie oben, nur im Widget
(`PLAETZE = #Jetzt()` ist bei geheilter Folge immer 3).

### Ein Fund außerhalb der Aufgabe

**`F.Sperren(halter, nil)` hat die Sperre nie zurückgenommen.** Die
Hilfsfunktion stieg bei fehlender Frage mit `return false` aus — Maus blieb aus,
Deckkraft bei 0,55, der Merker auf dem alten Stand. Ein einmal gesperrter
Baustein blieb für immer gesperrt, obwohl der Kommentar an `F.Sperren`
ausdrücklich verspricht, dass `nil` die Sperre zurücknimmt. In 0.18.0 war es
von keinem Aufrufer erreichbar — die Rahmenseiten geben eine *Frage* und lassen
sie `false` beantworten, nicht `nil`. Gefunden hat es die Prüfung des neuen
Widgets, die genau diesen dokumentierten Weg benutzt. Eine Zeile, mit
Gegenprobe.

### Was nicht belegt ist

- **Dass `UnitGroupRolesAssigned` für `raid7` tatsächlich keinen Geheimwert
  liefert.** Belegt ist der *Satz* in Blizzards Prädikatsdoku; dass die Maschine
  sich daran hält, ist es nicht. Kommt doch ein Geheimwert, sortiert Sana **gar
  nicht** — die Gruppe sieht aus wie ohne Sortierung, und das ist die harmlose
  Richtung.
- **Wie das Ziehen sich anfühlt.** Schrittweite 24 (Symbol 20, Luft 4) ist
  gerechnet und nachgerechnet; ob 20 Pixel bequem zu greifen sind, sagt nur die
  Maus.
- **Ob die drei Mikro-Atlanten auf dem Forever-Client Bilder haben.** Die Namen
  stehen in Blizzards Tabelle (`TextureUtil.lua:185-191`, in beiden Bäumen an
  derselben Zeile), Bilder liegen in keinem Quellbaum.
- Ob `GameTooltip` an einem Baustein im Einstellungsfenster an der richtigen
  Stelle erscheint.

### Noch offen

`Oberflaeche/Einstellungen.lua` kennt die neue Einstellung nicht — dieselbe
offene Schuld wie bisher, nur eine Zeile länger. Und es gibt keinen
`/sana`-Bericht zur Sortierung; für die erste nicht belegbare Sache oben wäre
eine Zeile je Mitglied („Token, Rolle lesbar ja/nein, Eimer") genau das
Werkzeug.

---

## 0.20.0 — Die Auren sind Indikatoren

Buffs, Debuffs und der Entfernbar-Platz stehen jetzt im **Indikatorenkatalog**
(zwanzig Einträge statt siebzehn), werden im Designer **mit der Maus
positioniert** wie jeder andere Indikator, und ihre ganze Einstellung —
Position, Größe, Laufzeit, Stapel, Wischer, Filter, Zauberkennungen,
Entfernarten — steht dort. Dazu **eigene hochauflösende Entfernart-Grafiken**
mit Verlauf, selbst erzeugt. Die Seiten „Auren" und „Aurenarten" sind damit
weg; neun Seiten statt elf.

### Mit der Maus positionieren: warum das überhaupt geht

Das war die Frage, an der die Runde hing, und sie ist mit zwei Belegstellen
beantwortet. `Enum.ForbiddenAspect.UntrustedLayoutScriptExecution` kommt auf
den Behälter, sobald die erste Gruppe dazukommt
(`Blizzard_CustomAuraContainer.lua:324`). Die Doku dazu
(`ForbiddenAspectConstantsDocumentation.lua:16`) sagt: *„Restricts execution of
**layout scripts** (eg. OnSizeChanged) … Propagates to any children of this
object, and anything anchored to this object."* — also Auslegungsskripte, nicht
`SetPoint`. Und Blizzards eigener Kommentar direkt über der Sperre
(`:316-323`) nennt sogar den Ausweg für fremde Rahmen am Behälter:
`DisableUntrustedLayoutScriptsTemplate`, in beiden Bäumen vorhanden
(`ForbiddenAspectTemplates.xml:18`).

Gebraucht wird er nicht: jeder Behälter ist **Kind von `knopf.ueber`** und wird
daran verankert, nie am Behälter eines anderen Indikators. Und die
Designer-Vorschau ist ein **ungeschützter** Rahmen — dort wird an einem Raster
grauer Kästchen gezogen, nicht an echten Aurensymbolen.

### Drei Einträge heißen drei Behälter

Alle Gruppen eines Behälters teilen seine Position, und er bemisst sich selbst.
Drei frei positionierbare Einträge sind also **drei Behälter je Knopf**:
„Auren: Buffs" (HELPFUL, mit Haken „nur eigene"), „Auren: Debuffs" (HARMFUL),
„Auren: Entfernbar" (RAID_PLAYER_DISPELLABLE). `Aufbauen` ist mehrfach
ausführbar: was wegfällt oder seine Quelle wechselt, wird stillgelegt und
vergessen — löschen kann WoW einen Rahmen nicht, der Bericht zählt die
verwaisten.

### Laschen statt Rollrahmen

Die rechte Spalte des Designers hat 372 Einheiten, der höchste alte Fall
braucht 364, und ein Aurenindikator braucht rund zwanzig Felder. Ein
Rollrahmen wäre naheliegend gewesen — er war aber in 0.5.0 **bewusst
entfernt** worden („die Seite muss in den Inhaltsbereich passen"). Also wechselt
der Inhalt über drei Laschen (Anzeige / Zeit / Filter), und die Spalte bleibt
so hoch wie vorher. Für die vier alten Arten ändert sich nichts: ihre
gemessenen Höhen sind auf den Einheit genau die von 0.19.0.

`TabSystemTemplate` trägt das, mit zwei Einschränkungen, die erst der Vergleich
beider Bäume zeigte: **`RemoveAllTabs` gibt es nur auf Forever**
(`TabSystemTemplates.lua:299`), und `AddTab` nimmt dort ein Symbol, auf Retail
nicht — und der Symbolweg ruft `SetSquareMode`, das das **dateiweite**
`TabSideExtraSpacing` umsetzt. Also kein Symbol, auf keinem Client, und
`RemoveAllTabs` wird nicht benutzt.

### Zwei Funde zum Filtern, die eine alte Begründung widerlegen

`processedAuraType` und `includeDispelTypes` sind **zwei unabhängige
UND-Bedingungen** (`Blizzard_AuraContainerUtil.lua:112` und `:122`). Der
Kommentar aus 0.19.0 — „mit der Richtlinie wären die Arten eine zweite
Wahrheit" — war falsch gelesen: die Richtlinie sagt „ich kann es wegnehmen", die
Arten sagen „welche davon ich sehen will". Erst damit kommen die Entfernarten
wirklich an.

`includeSpellIDs` und `excludeSpellIDs` verhalten sich **nicht** symmetrisch
(`:94-108`): `includeSpellIDs` auf einer schädlichen Aura eines unterstützbaren
Ziels lässt die Gruppe **leer** rendern, `excludeSpellIDs` ist dort nur
wirkungslos — gedacht ist es für `NeverSecret`-Zauber, Blizzards Kommentar
nennt „Exhaustion/Sated" (`:63-68`). Darum zwei getrennte Felder mit je einer
Bedeutung: Kennungen (nur Buffs), Lärmliste (nur Debuffs). Entschieden wird
nach der **Quelle**, nicht danach, ob das Feld belegt ist — eine von Hand
bearbeitete Datenbank darf keine leere Gruppe erzeugen.

### Die Entfernart-Grafiken

Sechs Formen (Funke, Sechseck, Blasen, Tropfen, Krallenstriche, Winkel) in je
32 und 64 Pixeln, erzeugt von `Media/Dispel/Grafiken_erzeugen.py` nach dem
Muster der Rundungen: achtfache Überabtastung, Abstandsfeld je Form, Mittelung
**vormultipliziert** (sonst dunkle Fransen am Rand). Eingehängt über
`CustomAuraButtonDispelTypeTextureStyle.CustomAsset` (= 4) plus
`customDispelAssetMap`, `customDispelColorMap` und — vorbereitet —
`customDispelColorCurve`.

**Form und Verlauf stecken in der Datei, Farbe in der Karte**, und das hat
einen zwingenden Grund: Sana bekommt die Fläche nie in die Hand, sie gehört
nach `AddDispelTypeTexture` Blizzard. `SetGradient` ist auf ihr nicht zu rufen
— und selbst wenn, wäre es der Fehler von 0.11.0: Blizzard ruft dort bei jeder
Auffrischung `SetVertexColor` (`Blizzard_CustomAuraButton.lua:536` und `:545`),
und `SetVertexColor` und `SetGradient` schreiben denselben Kanal. Die Dateien
sind darum graustufig (geprüft, Texel für Texel), mit einem Verlauf von
Leuchtkraft 1,00 oben nach 0,52 unten und einem dunklen Saum bei 0,12, der die
Form auf einem hellen Zaubersymbol lesbar hält.

**Die Farben kommen von Blizzard, nicht aus einer Abschrift.** `DebuffTypeColor`
und `DispelTypeColor` gibt es in **keinem** der beiden Bäume — null Treffer, die
Namen stammen aus älteren FrameXML-Fassungen. Was es gibt, ist
`AuraUtil.GetAuraBorderColor` (`AuraUtil.lua:609-612`) über
`DEBUFF_DISPLAY_INFO`, und die Zahlen selbst sind Globale des Clients, im Baum
nur gelesen, nie gesetzt. Also fragt Sana sie zur Laufzeit — dieselbe Quelle,
aus der Blizzards eigener Aurenrand schöpft. Mit zwei Ausnahmen: **`Enrage`
steht nicht in `DEBUFF_DISPLAY_INFO`** und fiele klaglos auf die Farbe von „gar
keine Art" zurück, trägt also immer Sanas eigenes Orange; und ohne die Funktion
gelten Sanas Rückfallwerte, die **in keinem Quellbaum zu belegen** sind und so
auch im Kommentar stehen.

`customDispelColorCurve` bleibt **leer, und zwar begründet**: die Kurve nimmt
laut `UnitAuraDocumentation.lua:271` die **Entfernart-Kennung als x-Wert**, und
diese Kennungen stehen in keinem der beiden Bäume. Eine gesetzte Kurve
überschreibt die Farbkarte vollständig (`Blizzard_CustomAuraButton.lua:493-495`)
— geratene Stützstellen wären also nicht „etwas schlechter", sie machten die
richtigen Farben kaputt. Der Weg steht fertig daneben: wer die Kennungen im
Spiel nachmisst, trägt sie an einer Stelle ein.

### Prüfung

Vierzehn Durchläufe, 0 Fehlschläge in sechs Varianten.
`Pruefung/dispel_dry.lua` kam dazu. Die beiden Teile wurden parallel gebaut und
von mir zusammengeführt; **64 + 42 Gegenproben** aus den Teilen, dazu **6
eigene an der Naht**. Gemessene Höhen: die vier alten Arten unverändert
(text 358, symbol 364, kasten/rahmen 306, linke Spalte 353), die fünfte Art
höchstens 288 von 372 (Anzeige), Filter je Quelle 206/236/244, Zeit 184.

**Drei Funde an der Naht, die keiner der beiden Teile hatte** — und das ist der
Grund, aus dem eine Naht zwischen zwei Baustände geprüft gehört und nicht nur
zusammengesetzt:

1. **`Module/Auren.Zeitkurve` prüfte, ob `C_CurveUtil.CreateColorCurve` DA
   ist, aber nicht, was sie hergibt.** Sie ist `MayReturnNothing`. Gab sie
   nichts, warf das erste `SetType` auf einem `nil` — und weil die Funktion aus
   dem Aufbau eines Behälters gerufen wird, nahm der Wurf den **ganzen
   Behälter** mit: keine Auren, nicht nur keine Farbe der Restzeit. Der zweite
   Teil hatte den Riegel von Anfang an, der erste nicht. Behoben, jeder Schritt
   durch `W.Gelingt`, mit Behauptung und Gegenprobe.
2. **Die Rückfallprüfung „ohne Dispelbilder" prüfte den Rückfall dadurch, dass
   die Datei fehlte.** Jetzt steht sie in der TOC. Sie nimmt das Modul nun
   zeitweise weg und **legt es zurück** — und die Nachstellung der Schnittstelle
   räumte am Ende das echte Modul weg, womit alles dahinter den Rückfall geprüft
   und ihn das Ergebnis genannt hätte.
3. **`Enum.LuaCurveType` war in der Attrappe vertauscht**:
   `{Step = 0, Linear = 1}` gegen `LuaCurveObjectConstantsDocumentation.lua:13-16`,
   das `Linear = 0`, `Step = 1` nennt. Am Verhalten **nicht** zu erkennen, weil
   jede Stelle gegen dasselbe Enum vergleicht und in Lua auch 0 wahr ist —
   gefunden von einer Gegenprobe, die nicht anschlug. Die Zahlen sind jetzt
   festgeschrieben.

Dazu eine neue Behauptung, die keiner der Teile hatte: das **echte**
Dispelbilder-Modul am echten Behälter — jede Entfernart der Vorlage hat eine
Grafik, und jeder Pfad liegt unter `Interface\AddOns\Sana\Media\Dispel\`. Die
Nachstellung prüft, dass `Module/Auren.lua` die Schnittstelle richtig
**benutzt**; sie prüft nicht, dass `Module/Dispelbilder.lua` sie richtig
**erfüllt**.

### Entscheidungen, die benannt gehören

**`"auren"` fällt aus `Sp.BEREICHE` und `Sp.ERBBAR`.** Nach dem Umbau liest
niemand mehr `SanaDB.rahmen[<r>]["auren"]` — ein Bereich, den niemand liest,
ist Regel 11 in ihrer unangenehmsten Form. Geerbt wird weiter, aber über
`"vorlage"`, und dort stehen die Auren jetzt. Eine **Datenbank aus 0.19.0
behält ihren alten Abschnitt**: er wird nicht mehr gefüllt, nicht gelesen und
**nicht gelöscht** — eine Wanderung war nicht verlangt, und ein Löschen wäre
der einzige unumkehrbare Schritt von allen.

**Was verlorengeht:** der Aurenbericht stand auf der Seite „Aurenarten" und ist
mit ihr aus dem Fenster verschwunden — er ist nur noch über `/sana auren` im
Chat zu haben. Im Designer ist kein Platz dafür. Dafür ist er deutlich reicher
geworden: er nennt jeden Indikator, seinen Filter, die Zahl der verstandenen
Zauberkennungen, die Entfernarten und je Behälter das Nachgezogene.

### Was nur im Spiel messbar ist

- **Ob `SetPoint` und `SetSize` auf Behälter und Platz tragen, nachdem der
  Behälter den Aspekt bekommen hat.** Die Doku sagt „Auslegungsskripte, nicht
  `SetPoint`"; gemessen ist es nur in der Attrappe. Neu gegenüber 0.19.0: es
  sind drei Behälter, und bei den Gruppen wird der Behälter bei **jedem**
  Nachziehen gesetzt, nicht nur beim Anlegen. **Das ist die Stelle, die im Spiel
  als erste nachzusehen ist** — jeder Aufruf geht durch `W.Gelingt` und das
  Ergebnis steht je Teil in `/sana auren`.
- Wie die sechs Grafiken **aussehen**, besonders auf 22 Einheiten verkleinert,
  und ob `customDispelColorMap` auf einer `CustomAsset`-Fläche wirkt (Blizzard
  setzt dort erst `SetVertexColor(1,1,1,1)` und dann die Karte — die Reihenfolge
  ist belegt, das Ergebnis nicht).
- Ob `CustomAsset` den Dateipfad durch `secretwrap` unbeschadet übersteht
  (`Blizzard_CustomAuraButton.lua:535`).
- Ob **`Enrage` überhaupt als `dispelName`** ankommt. `includeDispelTypes` nimmt
  den Schlüssel an; dass `auraData.dispelName` jemals `"Enrage"` ist, folgt
  daraus nicht.
- Die Entfernart-Kennungen für die Farbkurve. Eine Zeile `/dump` im Spiel.
- Ob die drei Laschen in 360 Einheiten sauber nebeneinander liegen —
  `UpdateTabWidth` rechnet aus Textbreiten, die nur das Spiel kennt.

### Noch offen

- **Der Aurenbehälter eines Zielknopfes zieht bei `UNIT_TARGET` nicht nach** —
  der Token bleibt `party1target`, der Charakter dahinter wechselt, und
  `SetUnit` läuft nur bei einem Tokenwechsel. Dieselbe offene Schuld wie seit
  0.16.0, jetzt für drei Behälter statt einen.
- Die Schalter für Laufzeit, Stapel und Wischer wirken für **neu gebaute**
  Aurenknöpfe; an die schon gebauten kommt niemand heran, weil
  `ClearDurationText` & Co. Methoden *auf* ihnen sind und nur
  `initializeFrame` sie zu sehen bekommt.
- Für die **vier alten** Indikatorarten zieht ein Erbe bei einer Änderung an der
  Quellvorlage nicht mit; für die fünfte ist es behoben. Dieselbe Zeile in
  `Module/Indikatoren.lua` wäre der nächste Schritt.
- `Oberflaeche/Einstellungen.lua` kennt von allem nichts.

---

## 0.20.1 — Zwei Fehler aus dem Spiel

Beide vom Nutzer gemeldet, beide bestätigt, beide mit Gegenprobe abgesichert.
Dazu drei Lücken im Prüfgerüst, die sie durchgelassen haben.

### 1. Die Haken „Laufzeit", „Stapelzahl", „Cooldownwischer" taten nichts

Gemeldet als *„das Kästchen setzt sich, aber die Auren ändern sich nicht"* —
und genau so war es gebaut. Es stand sogar als offene Schuld im Changelog zu
0.20.0, was es nicht besser macht: eine Einstellung, die sich stellen lässt und
nichts bewirkt, ist ein Fehler und keine Schuld.

Der Grund: Laufzeittext, Stapelzahl und Wischer werden in `AusstattenJe`
gesetzt, und das läuft **nur**, wenn Blizzard einen Aurenknopf baut
(`initializeFrame`). An einen schon gebauten kommt niemand heran —
`ClearDurationText` und seine Geschwister sind Methoden **auf** ihm, und der
Behälter gibt sie nicht heraus.

Der einzige Weg ist, den Behälter stillzulegen und einen neuen anzulegen; dann
baut Blizzard seine Knöpfe neu. Dafür trägt jeder Behälter jetzt einen
**Abdruck** seiner baugebundenen Felder (`Module/Auren.BAUFELDER`), und ändert
sich einer, entsteht er neu.

**Nur vier Felder stehen in dieser Liste** — `quelle`, `laufzeit`, `stapel`,
`wischer`. Jeder Neubau kostet einen Rahmen, den WoW nicht mehr löschen kann;
wäre die Liste großzügiger, sammelten sich bei jedem Reglerzug Leichen an. Und
`symbolGroesse` steht ausdrücklich **nicht** dort, obwohl `AusstattenJe` sie
setzt: sie geht auch in die Auslegung (`elementWidth`/`Height`), und die zieht
am stehenden Behälter nach. Das ist nicht geraten — die bestehende Behauptung
dazu hat den Eintrag beim ersten Versuch sofort gemeldet.

### 2. „Art" und „Inhalt" zeigten den vorigen Indikator

Im Bild stand oben „Symbol | Rolle", während links längst ein Aurenindikator
gewählt war — und darunter die Laschen, die zu einem Symbol nicht gehören. Die
Laschen waren die ganze Zeit richtig; **die Anzeige darüber war alt**.

`SetDefaultText` ist bei Blizzard der **Platzhalter für „nichts gewählt"**. In
ihrem eigenen Code steht dort „CATEGORY"
(`Blizzard_LFGVanilla_Browse.lua:995`) oder „Make a selection"
(`ReportFrameShared.lua:15`). Sobald das Menü einen Eintrag als gewählt meldet
— und Sanas `SetupMenu` baut Radio-Einträge mit `IsSelected` —, zeigt der Knopf
**dessen** Text, und der entsteht beim Bauen des Menüs. Das baute Sana nur bei
offenem Menü neu, aus einem guten Grund: eine Liste, die sich beim Auffrischen
selbst öffnet, wäre schlimmer als eine veraltete Zeile.

Der Weg dazwischen ist `DropdownButtonMixin:Update()`
(`Blizzard_Menu/DropdownButton.lua:330` → `SignalUpdate` `:279` →
`UpdateSelections`), in beiden Bäumen auf denselben Zeilen: es wertet die
Auswahl des **bestehenden** Menüs neu aus und stellt den Knopftext danach, ohne
zu öffnen und ohne neu zu bauen. Geänderte **Einträge** (die Quellenliste hängt
an der Art) sieht man weiter beim nächsten Aufklappen.

### Drei Lücken im Prüfgerüst, die das durchgelassen haben

1. **Der Schreibweg der Designer-Haken war von keiner Behauptung gedeckt.** Eine
   Gegenprobe, die `HakenFeld` das Schreiben ganz wegnahm, lief grün durch.
   Gelesen war geprüft, geschrieben nicht. Der neue Abschnitt 8z in
   `designer_dry.lua` geht den Weg des Nutzers: Aurenindikator wählen, Lasche
   „Zeit" öffnen, Haken klicken, in der Vorlage nachsehen — und dazu den
   Wechsel auf einen Symbolindikator, nach dem die Laschen verschwinden müssen.
2. **`SetDefaultText` fiel in der Attrappe an den Mitschreiber** und merkte
   nichts. Damit war „was zeigt die Auswahl" überhaupt nicht messbar. Jetzt
   merkt die Attrappe den Platzhalter in `_vorgabetext`, und `_text` entsteht
   **erst** durch `Update` — wer es nicht ruft, hat keinen Text, und im Spiel
   hätte er den alten. Beides lässt dieselbe Behauptung anschlagen. Zwei
   bestehende Proben maßen am Mitschreiber und sind mitgezogen; sie hatten die
   ganze Zeit das Falsche gemessen.
3. **Die Proben hielten ihre Behältertabelle über mehrere Setzvorgänge fest.**
   Nach einem Neubau zeigte sie auf den stillgelegten alten. Vier Behauptungen
   sind daran aufgelaufen, und sie hatten recht — jetzt wird jedes Mal frisch
   geholt.

### Prüfung

Vierzehn Durchläufe, 0 Fehlschläge in sechs Varianten. Drei eigene Gegenproben
zur Behebung, alle schlagen an — und zwar **in beide Richtungen**: zu wenig
Neubau (die Schalter wirken nur für neue Knöpfe) und zu viel (ein nachziehbares
Feld verbrennt einen Rahmen).

### Was noch offen ist: die Vorschau

Der zweite Wunsch — *„das Frame-Template muss größer sein damit sauber
postionieren kann"* — ist in dieser Fassung **nicht** erledigt, und zwar
begründet. Die Vorschau skaliert auf das Minimum aus Breite und Höhe:

    Breite: (206 − 6) / 154 = 1,30
    Höhe:   (104 − 6) /  58 = 1,69

Bei flachen Knöpfen bindet die **Breite**. Mehr Höhe bringt also exakt nichts,
und breiter geht nur auf Kosten der rechten Spalte, die ihre 360 Einheiten für
zwei Bedienelemente nebeneinander braucht. Das ist keine Kleinigkeit mehr,
sondern eine Entscheidung über die Aufteilung der Seite — sie kommt als eigene
Runde.

---

## 0.21.0 — Die Designer-Vorschau schwebt

*„das Frame-Template muss größer sein damit sauber postionieren kann"* — und die
Lösung stand im eigenen Vorgänger, nur anders als erwartet: **er skaliert die
Vorschau gar nicht.** Der Vorgänger legt dort
`LayoutPreviewFrame` an, mit `SetFrameStrata("HIGH")`, `SetToplevel(true)`
und einem eigenen, frei verschiebbaren Anker — die Vorschau liegt **nicht im
Fenster**, und die Knöpfe darin haben echte Größe. Das Platzproblem stellt sich
dort nie.

Genau das macht Sana jetzt auch. Die Vorschau verlässt das linke Fach und
schwebt an einem Greifband über dem Bildschirm, in **Originalgröße**. Ein
Unterschied zum Vorgänger bleibt und ist der wichtige: dort ist sie `EnableMouse(false)`
— man sieht nur. Sanas Vorschau **bleibt bedienbar**, die Indikatoren lassen
sich weiter mit der Maus ziehen.

### Warum die alte Rechnung nicht aufging

Die Vorschau skalierte auf das Minimum aus Breite und Höhe:

    Breite: (206 − 6) / 154 = 1,30
    Höhe:   (104 − 6) /  58 = 1,69

Bei flachen Knöpfen bindet die **Breite**. Mehr Höhe hätte exakt nichts
gebracht, und breiter ging nur auf Kosten der rechten Spalte, die ihre 360
Einheiten für zwei Bedienelemente nebeneinander braucht.

### Dass die Rahmenfunktionen tragen, ist belegt

`SetToplevel` (`SimpleFrameAPIDocumentation.lua:1494`), `SetFrameStrata`
(`:1292`) und `SetClampedToScreen` (`:1206`) tragen **genau dieselbe** Marke
`IsProtectedFunction = true` wie `SetPoint`
(`SimpleScriptRegionResizingAPIDocumentation.lua:135`) und `SetSize` (`:163`) —
also keine stärkere. Und die Einschränkung hängt laut Blizzards eigener Doku am
**Objekt**: `C_RestrictedActions.CheckAllowProtectedFunctions` gibt true, wenn
der Aufrufer sie *„on the supplied object"* benutzen darf
(`RestrictedActionsDocumentation.lua:15`). Für einen ungeschützten Rahmen gilt
damit dasselbe, was in `Oberflaeche/Designer.lua` seit 0.5.0 für `SetPoint` und
`SetSize` gilt. Dazu der Beweis aus dem eigenen Baum: `Oberflaeche/Fenster.lua`
ruft alle drei auf dem Einstellungsfenster, und das läuft seit 0.9.0.

**Die Vorschau baut nichts Geschütztes** — nachgelesen in
`Rahmen/Indikator.lua:458-500`: `CreateFontString`, `CreateTexture`,
`CreateFrame("Frame")`. Kein Knopf aus `Rahmen/Knopf.lua`, kein
`AuraContainer`, keine Charaktere. Also keine Kampfaufschiebung — und das ist
nicht nur gelesen, sondern gemessen: ein Abschnitt setzt `welt.kampf = true`
und prüft, dass die Vorschau vollständig entsteht und `Kern/Kampf.offen` leer
bleibt.

### Der Riegel, und warum er vier Kanten braucht

`SetClampedToScreen` kann „ganz im Bild" für einen zu großen Rahmen nicht
erfüllen; das Spiel klemmt dann gegen jede Bewegung. Darum setzt Sana es nur,
solange der Anker überhaupt passt, und hat **immer** einen eigenen Riegel, der
nur das **Greifband** im Bild hält — der Kasten darf hinausragen, verkleinert
wird nicht. Er läuft an drei Stellen: beim Ziehen, beim Herstellen und nach
jeder Größenänderung. Die dritte ist die, die man vergisst, und sie wird vom
**Maßregler der Kopfzeile** erreicht, nicht vom Auffrischen.

Nebenbei eine Richtigstellung: die Knöpfe können nicht 600 × 600 werden.
`V.MASSE_GRENZEN` ist `breite {40, 300}`, `hoehe {20, 120}` — der Kasten ist
höchstens 312 × 148. Gefangen wird der Fall trotzdem, weil die Grenzen sich
ändern können und weil eine auf einem größeren Bildschirm gespeicherte Position
nach einem Monitorwechsel sonst außerhalb läge.

### Die Ankerposition gehört in `SanaDB["designer"][<vorlage>]`

Sieben Vorlagen, sieben Positionen — wer die Gruppenvorlage legt, will die
Vorschau woanders haben als beim schmalen Zielrahmen (60 × 20).

**Nicht** in die Vorlagentabelle, und der zweite Grund ist der harte: `V.Holen`
löst die **Vererbung** auf, und die schreibenden Wege verweigern auf einer
geerbten Vorlage. Läge die Position dort, teilten Erbe und Quelle einen Platz —
und wer eine geerbte Vorlage ansieht, könnte die Vorschau nicht mehr aus dem
Weg ziehen. **Nicht** unter `SanaDB["rahmen"]`: dort liegt, wie *ein Knopf*
aussieht; wo ein Fenster der Oberfläche steht, ist keine Eigenschaft eines
Knopfes.

### Die Indikatorenliste wird länger

Das linke Fach gewinnt 104 + 8 Einheiten, und die gehen an die Liste: **7 → 11
Zeilen** (182 → 286). Zwölf wären 312 und zusammen mit Katalog- und Knopfreihe
genau 372 — die nutzbare Höhe ohne eine Einheit Luft, und die Regel in dieser
Datei heißt seit 0.5.0 „alles *unter* den 372". Die offene Schuld
„Seitenblätterung" ist damit **entschärft, nicht erledigt**.

Gemessen: linke Spalte 353 → **345** von 372. Die rechte Spalte ist auf die
Einheit unverändert (text 358, symbol 364, kasten/rahmen 306, auren/anzeige 288,
zeit 184, filter 206/236/244).

### Prüfung

Vierzehn Durchläufe, 0 Fehlschläge in sechs Varianten. **39 Gegenproben aus dem
Bau**, alle schlagen an; fünf taten es zuerst nicht und waren jedes Mal eine
fehlende Behauptung, keine falsche Mutation.

Dazu **vier eigene am Riegel, und eine davon fand eine Lücke:** der Riegel hat
vier Kanten, und eine Mutation, die nur die **linke** untere Grenze von x
verstellte (auf −3000), lief grün durch. Rechts und unten waren gedeckt, links
nicht — und ein Anker bei x = −3000 ist genau das, was der Riegel verhindern
soll: unerreichbar. Jetzt mit Behauptung, samt Gegenrichtung (y darf dabei nicht
mitgeklemmt werden).

### Die Attrappe gab wieder weniger als das Spiel

`IsVisible` gab bloß `self._gezeigt` zurück und lief die **Elternkette nicht
hoch**. Damit wäre „ist die schwebende Vorschau nach dem Schließen weg?" mit
„nein" beantwortet worden, obwohl der Rahmen selbst nie versteckt wird — er
hängt nur an einem versteckten Elternteil. Das ist die tragende
Attrappenkorrektur dieser Runde. Dazu echt geführt statt an den Mitschreiber
gegeben: `SetToplevel`/`IsToplevel` (gab vorher die Attrappe selbst zurück, also
immer wahr), `GetFrameStrata`, `IsClampedToScreen`, `IsMovable`,
`StartMoving`/`StopMovingOrSizing` — letztere **weiterhin mitgeschrieben**, weil
eine bestehende Behauptung in `voll_dry` die Aufrufe zählt. Eine Attrappe, die
eine Methode echt führt und dabei das Mitschreiben verliert, nimmt einer
bestehenden Behauptung die Grundlage.

Und `UIParent` ist jetzt so groß wie der Bildschirm (vorher 100 × 40, die
Attrappen-Vorgabe) — gerechnet aus `GetPhysicalScreenSize`, nicht frei gesetzt.

### Was nur im Spiel messbar ist

- **Ob sich die schwebende Vorschau gut bedienen lässt.** Das Greifband ist 16
  Einheiten hoch und so breit wie der Kasten; ob das zum Anfassen reicht, ohne
  beim Ziehen eines Indikators im Weg zu sein, sagt nur die Maus.
- **Ob sie an der richtigen Stelle erscheint.** Die Vorgabe ist „rechts neben
  dem Fenster, oben ausgerichtet"; bei schmalen Seitenverhältnissen oder hoher
  Oberflächenskalierung schiebt der Riegel sie an die Kante.
- **Wer nach mehreren Klicks oben liegt.** Fenster und Anker sind beide
  `toplevel` in derselben Schicht; die Attrappe hat keine Z-Reihenfolge und kein
  Treffertesten. Bewusst **nicht** `FULLSCREEN_DIALOG` — dort sitzt der
  Schriftwähler, den dieselbe Seite öffnet.

### Als nächstes

Die globale Rahmenskalierung nach dem Muster von `P.GetRecommendedScale`
(`Libs/PixelPerfect.lua:48-59` im Vorgänger): `768/vRes`, Faktor 1 / 1,2 / 1,7 je
nach 1080p / 1440p / 2160p, geklemmt auf 0,5 bis 2. Die ist in dieser Fassung
ausdrücklich **nicht** angefasst.

---

## 0.22.0 — Die globale Skala und das Porträt

Zwei Dinge, die der eigene Vorgänger hat und Sana nicht: ein Regler, der **alle
Sana-Rahmen zugleich** größer oder kleiner macht, und das **Porträt des
Charakters** als Indikator. Beide sind in Sanas Begriffen neu gebaut, nicht
übernommen. Im Vorbild gab es von der Skalierung nichts; der Vorgänger hat sie
in `Libs/PixelPerfect.lua:37-59` (`GetPixelPerfectScale`,
`GetRecommendedScale`).

### Der Regler: Seite „Anordnen", 0,5 bis 2, Schritt 0,01

`SanaDB["skala"]["wert"]`, Vorgabe **1**. Dazu ein Knopf „Empfohlen: 0.60", der
den Vorschlag **auf der Beschriftung** nennt — wer 1,00 hat, soll sehen, was ihn
erwartet, und nicht erst nach dem Klick.

Die Rechnung ist die des Vorgängers, aber durchgerechnet statt abgeschrieben:
Quotient `768/vRes`, Aufschlag 1 (≥ 0,71) / 1,2 (≥ 0,53) / 1,7 (sonst), geteilt
durch die Skala von `UIParent`, gerastet auf zwei Stellen, geklemmt auf 0,5 bis
2. Gemessen: 1080p → **0,71**, 1440p → **0,64**, 2160p → **0,60**.

**Wichtig für den Schirm:** das ist eine *Pixelgenauigkeits*-Formel. Bei
`UIParent`-Skala 1 liefert sie Werte **unter** 1, macht die Rahmen also kleiner.
Steht die Oberflächenskalierung im Spiel z. B. auf 0,5, kommt bei 1440p **1,28**
heraus. `/sana skala` nennt darum alle drei Zwischenwerte — ohne die ist nicht zu
sagen, welche daneben liegt.

**Jeder Halter einzeln, kein gemeinsamer Elternrahmen.** Ein gemeinsamer Eltern
ändert die Elternkette aller Rahmen, und an der hängt dreierlei, das heute
trägt: der Schutz (`Rahmen/Charakter.lua:8-13` begründet, warum der Halter an
`UIParent` hängt „und nie umgekehrt"), `Kern/Deckkraft` als die eine Stelle, die
Alpha besitzt (Alpha multipliziert sich über die Kette), und `Kern/Verschieben`,
das den Anker **gegen `UIParent`** merkt. Mathematisch sind beide Wege
gleichwertig; eingetauscht würden fünf Funktionsaufrufe, die nur beim Bewegen
des Reglers geschehen. Der siebte Rahmen (`gruppenziel`) braucht keinen eigenen
Aufruf — er hängt am Gruppenknopf und erbt.

**Keine Wanderung.** Eine Positionsangabe aus 0.21.0 bedeutet nach dem Umbau
genau dasselbe wie vorher: nichts wird umgehängt, und die Vorgabe ist 1.
Umgerechnet wird nur bei einer *echten* Änderung. Eine Wanderung, die mit Faktor
1 multipliziert, wäre beim zweiten Lauf nicht von einer zu unterscheiden, die
etwas tun müsste.

**Eine globale Skala, nicht je Rahmen.** Wie groß *ein* Rahmen ist, steht schon
je Rahmen in seiner Vorlage. Ein zweiter Faktor daneben wäre die zweite Quelle
für dieselbe Zahl — genau die, die 0.9.3 weggeräumt hat. Die Frage, die diese
Skala beantwortet, ist eine andere: wie viele Bildpunkte eine Rahmeneinheit auf
*diesem Schirm* ist. Das ist eine Eigenschaft des Schirms.

**Nicht für das Einstellungsfenster** (anders als im Vorgänger): der Regler steht
*im* Fenster, und ein Fenster, das sich unter dem Zeiger mitskaliert, zieht den
Schieber weg, den man hält. Dazu skaliert `Oberflaeche/Designer.lua:1315` seine
Vorschau **selbst**, damit sie in ihren Kasten passt.

### `P.Runde` und `P.RundeGroesse` stimmten nicht mehr

Beide nehmen jetzt die Skala. Belegt: `PixelUtil.GetNearestPixelSize(uiUnitSize,
layoutScale, minPixels)` rechnet `Round((uiUnitSize*layoutScale)/f)*f/layoutScale`
(`Blizzard_SharedXML/PixelUtil.lua:8-27`, in beiden Bäumen zeichengleich), und
`PixelUtil.SetWidth/SetHeight/SetPoint` geben als `layoutScale` **immer**
`region:GetEffectiveScale()` mit (`:38-61`).

Mit Skala 1 rechnen sie Zeile für Zeile wie vorher (gemessen über alle Werte von
−200 bis 200); unter 1,5 lagen sie vorher um einen halben Bildpunkt daneben.
Im Spiel fiel das nicht auf, weil `PixelUtil` greift — **auf einem Client ohne
wären unter einer Skala ≠ 1 alle Maße verwaschen gewesen.**

`GetPhysicalScreenSize` gibt es in beiden Bäumen
(`Blizzard_APIDocumentationGenerated/ScreenDocumentation.lua:19`, beide
Rückgaben `Nilable = false`), und Blizzards eigenes `PixelUtil.lua:3-5` baut
darauf. Trotzdem jetzt durch `pcall`: bis 0.21.0 stand in `Kern/Pixel.Faktor`
ein **roher** Aufruf, und auf einem Client ohne die Funktion wäre das ein
„attempt to call a nil value" in der **vierten geladenen Datei** — ein Addon,
das gar nicht startet. Der Rückfall ist 1, der Vorschlag wird dann 1 („lass es,
wie es ist, und stell es selbst"). Dazu `Kann.schirmmass` für den Bericht.

### Das Porträt: zwei Quellen, Art `symbol`

`portrait` zeigt das Bild der Einheit über `SetPortraitTexture`,
`portraitKlasse` das runde Klassensymbol aus `UI-Classes-Circles` mit Rückfall
auf das Einheitenbild. Der Katalog hat damit **22** Einträge statt 20.

**Keine zusätzliche Textur je Knopf:** `teil.region` ist bei Art `symbol` schon
eine `Texture` (`BauSymbol`), und genau die geht in `SetPortraitTexture`. Es
entsteht keine Region mehr als bei jedem anderen Symbolindikator.

**Eigene Datei, nicht bei den neun.** `Module/Zustand.lua` heißt „die neun
**billigen** Quellen" und nennt die Bedingung ausdrücklich: ein API-Aufruf je
Charakter und Ereignis, keine eigenen Grafikfragen. Das Porträt reißt drei
davon — eigene Ereignisse, `SetTexCoord` und damit Zustand im Vorrat, und zwei
Wege zum Bild mit Rückfall dazwischen.

**Nur `symbol`.** Bei `kasten`/`rahmen` ist `teil.region` ein Frame, und
`SetPortraitTexture` verlangt `SimpleTexture` (`UnitDocumentation.lua:574`
forever / `:565` retail) — im Spiel ein Lua-Fehler. Bei `text` wäre das einzig
Mögliche der Klassenname, und für den hat Sana schon zwei Stellen.

**Die Klassenmarke geht durch `W.Lesbar`.** `UnitClassBase` trägt
`SecretWhenUnitIdentityRestricted` (`UnitDocumentation.lua:930-947` forever /
`:919-936` retail), und es gibt **keine freigegebene Schnittstelle** für das
Klassensymbol: `CreateSecureDelegate` steht in
`Blizzard_UnitFrame/Shared/UnitFrameUtil.lua` an sieben Stellen, und das sind
PvP-Indikator, Rollensymbol und Arena-Spezialisierung — keine für die Klasse.
Also Hausregel: lesbar prüfen, sonst Rückfall auf das Einheitenbild.

`CLASS_ICON_TCOORDS` (`Blizzard_SharedXML/SharedConstants.lua:27`, beide Bäume
zeichengleich, vierzehn Klassen) steht in **`SetTexCoord`-Reihenfolge** — belegt
durch `CommunitiesMemberList.lua:1280` in beiden Bäumen. Den Variablennamen in
`PortraitFrame.lua:67-71` („left, right, bottom, top") nicht glauben.

**Das Rückfallbild ist nicht das des Vorgängers.**
`Interface\CharacterFrame\TemporaryPortrait-Monster` hat in **beiden**
Quellbäumen null Treffer, und für einen Dateipfad gibt es keine
Existenzprüfung — `SetTexture` wirft nicht, die Fläche bleibt leer. Genommen:
`Interface\Icons\INV_Misc_QuestionMark`, belegt in beiden Bäumen auf denselben
Zeilen (`Blizzard_TalentButtonSelect.lua:295` und `:377`), quadratisch, und der
Designer führt es schon als Vorschlag.

**`disableMasking = true`**, wie Blizzards eigener Spielerrahmen
(`PlayerFrame.xml:19` forever / `:20` retail,
`<KeyValue key="disablePortraitMask" value="true"/>`). Ein Sana-Indikator ist
ein Rechteck in der Größe, die der Nutzer stellt; auf einem nicht quadratischen
Rechteck wäre eine runde Maske eine Ellipse, die niemand bestellt hat.

**`PORTRAITS_UPDATED` trägt gar keine Nutzlast** (`UnitDocumentation.lua:3989`
forever / `:3879` retail, kein Payload-Block). `Module/Indikatoren` sieht „kein
Token" und frischt von selbst jeden Knopf auf — darum kein `alle = true`. Ein
Merker, der nie den Unterschied macht, ist einer, den keine Gegenprobe trifft.

### Die Naht: ein Skalenwechsel liess die Teile auf dem alten Gitter stehen

Beide Hälften waren je für sich grün — und genau an der Stelle, an der sie sich
berühren, lag ein Fehler, den keine von beiden sehen konnte: `skala_dry` kannte
das Porträt nicht, `portrait_dry` lief unter Skala 1.

`SetScale` auf dem Halter ändert das Bildpunktgitter **aller Kinder**
(`Kern/Pixel` rechnet mit `Faktor()/Skala`), aber niemand stellte sie deswegen
neu. Gemessen: ein Symbol von 26 Einheiten ist unter Skala 1 genau 49
Bildpunkte breit und **bleibt** 26,133 Einheiten — unter 0,71 sind das **34,80
Bildpunkte statt 35,00**. Eine Fünftelpixelkante an jedem Indikator, an jedem
Balken, an jedem Text, bis irgendwann zufällig etwas anderes die Geometrie
anfasst. Bei *ganzzahliger* Skala fällt es nicht auf (2 × 49 = 98); die drei
empfohlenen Werte sind alle nicht ganzzahlig.

`Kern/Skala` merkt darum ein Auffrischen vor — **`"groesse"` und nicht
`"indikatoren"`**: das ist genau die Frage, die Sana für diesen Fall schon hat
(`Module/Indikatoren.Auffrischen`: „der Knopf ist jetzt anders groß, die Anker
sitzen also woanders"), sie *stellt* neu statt neu zu *bauen*, und jedes Modul
behandelt sie. Am Ergebnis ist der Unterschied nicht zu sehen — ein Neubau füllt
sofort wieder —, am Aufwand sehr wohl; `naht_dry` misst darum die **Identität**
der Teile.

Der Preis ist kein Versehen: der Regler schreibt auf jede Raste, also wird auf
jede Raste gestellt. Blizzards eigener Regler für die Oberflächenskala tut
dasselbe — `MinimalSliderWithSteppers` kennt nur `OnValueChanged` und keinen
Abschluss (`Blizzard_SharedXML/Shared/Slider/MinimalSlider.lua`, beide Bäume) —
und skaliert daraufhin die ganze Oberfläche neu. Ein eigener Entprell-Zeitgeber
wäre eine zweite Aufschiebemechanik neben `Kern/Kampf`; `C_Timer` kommt im
ganzen Addon nicht vor, und so soll es bleiben.

### `Kern/Kampf` hält jetzt die Reihenfolge

Daraus folgte ein zweiter Fund. `Kampf.Nachholen` lief über `pairs`, und `pairs`
ist in Lua **ungeordnet**. Das war folgenlos, solange die vorgemerkten Stücke
nichts voneinander wussten — jedes legte seinen eigenen Anker. Mit der Skala ist
das vorbei: ein Wechsel merkt sechs `SetScale` vor **und** das Auffrischen, und
läuft das Auffrischen zuerst, stellt es die Teile auf das **alte** Gitter.

Gemessen, nicht vermutet: mit verkehrter Folge steht das Teil nach dem Kampf auf
26,133 statt 25,833. `offen` bleibt unverändert die Karte (`Module/Indikatoren`
fragt mit dem Schlüssel nach, `Kern/Skala` und `rahmen_dry` zählen); daneben
steht die Folge, und ein Schlüssel kommt nur **einmal** hinein — wer den Regler
im Kampf bewegt, merkt jede Raste vor.

### Die Attrappe gab wieder weniger als das Spiel — dreimal

`GetEffectiveScale` gab **glatt `return 1`** und lief die Elternkette nicht
hoch. Das war die teuerste Lüge, die sie hatte: „die Skala kommt an jedem Rahmen
an" wäre damit **immer wahr** gewesen. Jetzt das Produkt über die Kette, samt
`SetIgnoreParentScale`, das sie bricht (`SimpleFrameAPIDocumentation.lua`
`:1371-1380`).

`SetScale` nahm alles an; jetzt wirft sie zweimal, weil das Spiel wirft — bei
einem Argument, das keine Zahl ist, und im Kampf auf einem geschützten Rahmen.
Das ist die erste geschützte Funktion, die die Attrappe wirklich bewacht, und
sie tut es genau deshalb, weil diese Runde die Halter und nicht die Knöpfe
skaliert.

`SetTexCoord` warf nie (alle vier Argumente sind `Nilable = false`), und
`SetPortraitTexture` wäre an den Mitschreiber gefallen — der gibt sich selbst
zurück und wirft nie. Dazu drei neue Schalter: `welt.ohneSchirmmass`,
`welt.ohnePortrait`, `welt.ohneKlassenCoords`, `welt.texCoordWirft`.

### Prüfung

**Siebzehn Durchläufe, 0 Fehlschläge in sechs Varianten** (ohne,
`Sana_Camelot.toc`, `KARG`, `KEINEAUREN`, `OHNEFONT`, `LEERFONT`). Drei neue
Trockenläufe: `skala_dry` (9 Abschnitte), `portrait_dry` (11), `naht_dry` (7).

**97 Gegenproben, alle schlagen an** — 36 für die Skala, 47 für das Porträt, 14
an der Naht. **Elf schlugen zuerst nicht an**, und das war jedes Mal
aufschlussreich:

| | |
|---|---|
| Skala M17 | `RundeGroesse` wurde nur auf „größer als null" geprüft — beides ist auch wahr, wenn die Skala gar nicht ankommt. Jetzt „liegt auf einem **ganzen** Bildpunkt". |
| Skala M32 | Der Schritt des Reglers war abgeschrieben und von keiner Messung gedeckt. Jetzt wird nach „Empfohlen" geprüft, dass der Regler **den gespeicherten Wert zeigt**. |
| Skala M19 | Eine Abfrage `Kann.schirmmass` **vor** dem `pcall` war wirkungslos — `pcall(nil)` gibt in Lua 5.1 schon `false`. Zeile entfernt, M34 trifft jetzt den `pcall` selbst. |
| Porträt M02 | Der Rückfall **vor** dem Versuch war ohne Behauptung. Jetzt muss die Vorschau ohne `CLASS_ICON_TCOORDS` das Rückfallbild zeigen. |
| Porträt M09 | `W.Ruf` statt `W.Gelingt` blieb folgenlos, **weil niemand die Auskunft las** — der Fund aus 0.4.0 an einer neuen Funktion. Jetzt werden die Setzer direkt befragt. |
| Porträt M22 | Die Weiche `art ~= "symbol"` wegzunehmen blieb folgenlos: ein Frame wirft, und `W.Gelingt` fängt es. Jetzt werden drei Dinge gemessen statt einem. |
| Porträt M40 | Dass die Attrappe bei einem Geheimwert wirft, war unbelegt. |
| Porträt M14/M48 | Zwei Riegel von mir waren **toter Code** — ein zweiter Riegel vor demselben Tor, und ein Alpha-Rücksetzen, das nie erreichbar war. Beide entfernt. |
| Naht N03 | „stellt neu statt neu zu bauen" war unmessbar, weil ein Neubau sofort wieder füllt. Jetzt an der **Identität** der Teile gemessen. |
| Naht N07 | „ein Schlüssel steht nur einmal in der Folge" war ungedeckt, weil der Lauf nur eine Raste fuhr. Jetzt drei Rasten im Kampf. |

Nebenbei zeigte Skala M23: eine Vorgabe ≠ 1 bricht `gruppenziel_dry`, weil die
bestehenden Trockenläufe gegen `P.RundeGroesse(60)` bei Skala 1 vergleichen. Das
ist der zweite, gemessene Grund für die Vorgabe 1.

Gemessene Seitenhöhen von 440: gruppe 420 · aussehen 414 · schatten 306 · klick
430 · vererbung 318 · **anordnen 392** (war 246) · designer 64 · ressourcen 429 ·
aggro 391. Der Reglerblock kostet 146, es bleiben 48 Einheiten Luft. Die rechte
Designer-Spalte ist auf die Einheit unverändert (text 358, symbol 364,
kasten/rahmen 306) — darum **zwei Quellen** und kein neues Feld: eine neue Reihe
kostete 30, und „Symbol" stand bei 364 von 372.

### Was nur im Spiel messbar ist

- **Ob der Vorschlag auf dem Schirm richtig aussieht.** Die Zahlen sind die des
  Vorgängers; dass sie dort gut aussahen, ist der einzige Beleg. Zeigt der Vorschlag
  in die falsche Richtung, ist nicht der Regler falsch, sondern die Stufenwahl
  des Vorgängers für diesen Fall — sie steht in `Sk.STUFEN`/`Sk.STUFE_REST` an einer
  Stelle.
- **Ob `SetScale` auf einem Halter, der einen geschützten Knopf trägt, im Kampf
  wirklich geworfen hätte.** Der Schutz erbt sich belegt die Kette *abwärts*,
  die Gegenrichtung ist unbelegt. Aufgeschoben wird darum immer; der Preis des
  Gegenteils wäre ein Lua-Fehler mitten im Kampf.
- **Ob der Regler beim Ziehen flüssig bleibt.** Jede Bewegung setzt sechs
  `SetScale`, sechs `SetPoint` und ein Stellen aller Teile. Im Trockenlauf
  kostenlos.
- **Wie das Porträt in Knopfgröße aussieht.** 26 × 26 ist die Katalogvorgabe und
  eine Vermutung, keine Messung — Blizzards eigene Porträts sitzen in 56 bis 64
  Einheiten. Dasselbe für die vierzehn Klassensymbole; in keinem Quellbaum
  liegen Bilder.
- **Was `disableMasking` wirklich tut.** Die Doku sagt dazu nichts. Umstellen
  ist eine Zeile.

### Offen

`u.UnitClassBase` in der Attrappe beachtet `welt.identitaetGeheim` **nicht** und
gibt dort weniger Geheimhaltung als das Spiel. Für diese Runde reichte der
direkte Schalter `welt.klasse = "GEHEIM"`; eine Änderung hätte `rollen_dry` und
`zustand_dry` mitgetroffen. Lohnt eine eigene Runde, zusammen mit
`Rahmen/Indikator.Klassenfarbe` und `Module/Lebensbalken.lua`.

---

## 0.23.0 — Die Lupe

Die zweite Hälfte dessen, was 0.21.0 begonnen hat. Dort flog die automatische
**Verkleinerung** der Designer-Vorschau heraus — sie musste in ein Fach passen
und war darum zu klein zum Legen, genau der Mangel im Fehlerbericht („das
Frame-Template muss größer sein damit sauber postionieren kann"). Jetzt kommt
die willentliche **Vergrößerung** dazu: ein Regler „Lupe" in der Kopfreihe des
Designers, 1 bis 4, Schritt 0,25.

### Die Entscheidungen

**Nur hinauf, 1 bis 4.** Unter 1 wäre genau die Pixelgenauigkeit weg, um die es
beim Legen geht — und verkleinern musste niemand mehr, seit die Vorschau
schwebt. Gerechnet: bei 4 ist ein Gruppenknopf von 100 × 40 auf dem Schirm
400 × 160, ein Indikator von 16 Einheiten also 64 — da ist ein einzelner
Bildpunkt Versatz mit der Maus zu treffen. Bei 8 wäre ein 100er Knopf 800
Einheiten breit, breiter als die halbe Oberfläche bei 16:9 (1366), und der
Riegel schöbe ihn dauernd an die Kante.

**Schritt 0,25, also dreizehn Rasten.** Die Lupe ist ein Arbeitsmittel und kein
pixelgenauer Wert — anders als bei `Kern/Skala`, wo der Vorschlag ein
Bildpunktquotient ist und ein grobes Gitter genau das Gemeinte zerstört hätte.
Dreizehn Rasten sind mit der Maus zu treffen, hundertzwanzig nicht. Ein
Trockenlauf hält fest, dass der Schritt den Bereich **ganz** teilt: sonst wäre
das obere Ende mit dem Schieber nicht erreichbar.

**Je Vorlagenart**, in `SanaDB["designer"][<art>]["lupe"]` — im selben Abschnitt
wie die Position der schwebenden Vorschau und aus demselben Grund: nicht in der
Vorlagentabelle, weil `V.Holen` die Vererbung auflöst und die schreibenden Wege
auf einer geerbten Vorlage verweigern. Wer eine geerbte Vorlage **ansieht**,
soll sie trotzdem vergrößern können. Darum ist der Regler auch **nicht
gesperrt**: er ändert nichts an der Vorlage, nur daran, wie groß man sie ansieht.

**Auf dem Anker, nicht auf der Vorschau.** Kasten, Greifband und Beschriftung
wachsen mit — wer einen Knopf vierfach vergrößert, will auch das Band in
derselben Größe anfassen. Und nur **eine** Stelle trägt die Lupe, sonst
multiplizierten sich zwei.

**Eine eigene Reihe**, kein dritter Regler neben Breite und Höhe: die beiden
stellen, wie groß der Knopf **im Spiel** ist, die Lupe nur, wie groß er **hier**
zu sehen ist. Drei Regler in der halben Reihe wären je 68 Einheiten breit — ein
Schieber, der nicht zu treffen ist. Platz ist da, gemessen: die Designer-Seite
stand bei 64 von 440 und steht jetzt bei **118**.

### Am Ziehen war keine Zeile zu ändern

Und das ist der Lohn von 0.21.0: `Mauslage()` teilt `GetCursorPosition()` schon
seit 0.17.0 durch `GetEffectiveScale()`, weil die Vorschau damals verkleinert
war. Dieselbe Rechnung trägt die Vergrößerung. Ein Trockenlauf hält die Zusage
fest, um die es geht: **derselbe Punkt auf dem Schirm landet unter Lupe 1 und
unter Lupe 4 an derselben Stelle im Knopf.**

### Vier Stellen mischten die Einheiten

Das war die eigentliche Arbeit. `SetPoint` rechnet den Versatz in den Einheiten
des **verankerten** Rahmens: ein x von 100 auf einem Anker mit Lupe 2 schiebt
ihn 200 Einheiten von `UIParent` weg. `GetLeft`, `GetTop` und `GetWidth` des
Ankers geben ebenfalls seine eigenen Einheiten — `GetScreenWidth`/`GetScreenHeight`
dagegen die Maße von `UIParent`. Bis 0.22.0 war das dieselbe Zahl, weil der
Anker keine Skala trug.

Daraus eine Regel für die Datei und ein neues `SchirmEigen()`: **alles, was
`ankerX`/`ankerY` erzeugt oder liest, rechnet in Anker-Einheiten.** Betroffen
waren der Riegel (`AnkerKlemmen`), die Frage „passt der Kasten überhaupt?"
(`ankerPasst`) und das Zurücklesen nach dem Zug (`AnkerLage`). Die eine Ausnahme
ist `AnkerVorgabe`: die liest die Geometrie des **Fensters**, und das trägt keine
Lupe — sie rechnet in `UIParent`-Einheiten und teilt am Ende.

**Die Position wird umgerechnet**, Faktor alt/neu, genau wie in
`Kern/Skala.Stellen`. Damit bleibt die **linke obere** Ecke stehen, wo sie war,
und der Kasten wächst nach rechts unten: das Greifband liegt oben links, der
Nutzer hält also weiter dasselbe in der Hand. Gemessen an `ankerX`/`ankerY`
**und** an der gespeicherten Position — und daran, dass das Stellen der Lupe
**keine** Position anlegt, wo keine war: sonst hörte die Vorschau auf, dem
Fenster zu folgen, bevor der Nutzer sie einmal selbst hingezogen hat.

**Und das Bildpunktgitter folgt**, der Fund aus 0.22.0 an einer neuen Stelle:
nach dem Stellen baut die Vorschau neu, damit jedes Teil auf dem Gitter der
**neuen** Lupe sitzt und nicht auf dem der alten.

### Prüfung

**Achtzehn Durchläufe, 0 Fehlschläge in sechs Varianten.** Neuer Trockenlauf
`lupe_dry.lua`, elf Abschnitte. **22 Gegenproben, alle schlagen an.**

**Fünf schlugen zuerst nicht an, und alle fünf waren Löcher in meiner Prüfung,
keine falschen Mutationen** — und zwar genau an den vier Stellen, die ich am
genauesten bedacht hatte:

| | |
|---|---|
| L09, L10 | Der Riegel und `ankerPasst` in `UIParent`-Einheiten blieben folgenlos: auf 2560 × 1440 passt ein 300er Knopf auch bei Lupe 4 noch bequem (312 von 640 Anker-Einheiten), und „passt" ist dann in **beiden** Rechnungen wahr. *Behoben:* der Trockenlauf macht den Schirm schmal (800 × 600 auf `UIParent`, das die Attrappe als `GetScreenWidth` liest) und misst die **Grenze selbst** — ein nach rechts unten gedrängter Anker muss genau auf `schirm/lupe − kasten` landen, nicht irgendwo im Bild. |
| L11 | `AnkerLage` mit gemischten Einheiten blieb folgenlos, weil „liegt im Bild" auch nach einem Sprung wahr ist. *Behoben:* nach einem Zug am Band wird der **gemerkte Wert** gegen `oben − schirmH/lupe` geprüft, mit Werten, die der Riegel nicht anfasst — sonst misst man den Riegel. |
| L12 | `AnkerVorgabe` ohne das Teilen blieb folgenlos, weil der **Riegel** die Vorgabe rettete und damit das Loch zudeckte. *Behoben:* gemessen wird das **Produkt** x · Lupe, das bei jeder Lupe dasselbe sein muss — rechts neben dem Fenster. Ohne Konstante abzuschreiben: verglichen werden nur die Produkte untereinander. |
| L20 | Der Schreibweg der **Seite** war ungedeckt — gemessen wurde `LupeSetzen`, nicht der Regler. Das ist derselbe Fund wie bei den Designer-Haken in 0.20.1. *Behoben:* der Halter des Reglers wird nach außen gegeben, der Trockenlauf zieht ihn selbst (wie `designer_dry` die Versatzregler) und prüft dabei auch die **Stufenzahl** bei `Init` — damit ist die Schrittweite belegt und nicht abgeschrieben. |

Dazu ein eigener Fehler im Lauf selbst: die erste Fassung suchte das Teil als
„das erste in `D.teile`" und maß damit den Abbildbalken — 100 statt 26 Einheiten
breit. Jetzt über die Griffe, die die Kennung tragen.

Gemessene Seitenhöhen von 440: designer **118** (war 64), alle anderen
unverändert (gruppe 420 · aussehen 414 · schatten 306 · klick 430 ·
vererbung 318 · anordnen 392 · ressourcen 429 · aggro 391).

### Was nur im Spiel messbar ist

- **Ob 4 genug ist.** Die Zahl folgt aus einer Rechnung (ein 16er Indikator wird
  64), nicht aus einer Messung mit der Maus.
- **Ob der Regler beim Ziehen flüssig bleibt.** Jede Raste setzt die Skala und
  baut die Vorschau neu — das sind so viele Teile, wie die Vorlage Indikatoren
  hat, nicht vierzig Knöpfe wie bei der globalen Skala.
- **Wie das Greifband unter Lupe 4 zu fassen ist.** Es wächst mit, ist also
  64 Einheiten hoch — das sollte leichter sein, nicht schwerer, aber gesehen hat
  es noch niemand.
- **Ob `SetScale` auf dem Anker im Kampf trägt.** Der Anker ist ungeschützt und
  hängt im Seiteninhalt; die Frage stellt sich nur, wenn jemand das
  Einstellungsfenster im Kampf offen hat. Aufgeschoben wird hier **nicht** —
  anders als in `Kern/Skala`, wo die Halter geschützte Knöpfe tragen.

---

## 0.24.0 — Der Designer wird aufgeräumt

Ein Fehlerbericht mit vier Teilen: „das sieht alles eher gepresst und unruhig
aus, die Liste mit den aktivierten Indikatoren ist unformatiert, dinge die aus
dem Katalog ausgewählt wurden sollten dann auch ausgegraut werden. Die letzte
Zeile geht über das Fenster hinaus."

Der vierte war der schwerste, und er war **hausgemacht**.

### Zwei Höhen, die angenommen statt gemessen waren

**`NUTZBAR = 372`** stand seit 0.17.0 als Zahl in `Pruefung/designer_dry.lua`.
Als in 0.23.0 die Lupenreihe dazukam, nahm sie 54 Einheiten weg — die Zahl
blieb, **jeder Lauf blieb grün**, und im Spiel lief die letzte Zeile aus dem
Fenster. Gemessen sind es jetzt **294**, gebraucht werden für die Art „Symbol"
**364**: der Überlauf war 70 Einheiten, nicht 50.

**`KOPF_SEITE = 70`** war derselbe Fehlertyp eine Etage höher. Die Kopfzeile
trug ihre Höhe fest — ausgelegt für *eine* Beschreibungszeile —, und
`inhaltsFach` hing an einem festen `-KOPF`. Die Designer-Beschreibung hatte seit
0.23.0 **vier** Zeilen, und der Text lief quer über die Vorlagenauswahl. Genau
das ist auf dem Bildschirmfoto zu sehen.

Beides ist jetzt gemessen: `KopfNachmessen` fragt `GetStringHeight` (wie
`F.Hinweis` seit 0.9.0), `inhaltsFach` hängt am **unteren Rand der Kopfzeile**,
und `F.NutzHoehe()` plus `D.NutzHoehe()` geben die nutzbare Höhe aus zwei
Messungen statt aus einer Zahl. Die Kopfzeile schrumpft nie unter 70 — sonst
verschöbe der Umbau alle neun Seitenhöhen auf einmal.

### Die Spalten rollen

`F.Rollfach(eltern, hoehe, breite)` in `Oberflaeche/Fenster.lua` — die **eine**
Stelle, die das Rollsystem kennt. `WowScrollBox` + `MinimalScrollBar` +
`ScrollUtil.InitScrollBoxWithScrollBar`, also die Variante **ohne** Liste und
ohne Datenanbieter: `child.scrollable` ist ein schlichtes Lua-Feld
(`ScrollBoxLinearView.lua:262`), der Inhaltsrahmen entsteht also ganz in Lua und
die Spalten behalten ihren Stapelcode. Blizzards vollständiges Beispiel dafür
steht in `Blizzard_GlueXML/SocialContract.lua:34-38`; der ganze Rollunterbau
steht in **keiner** API-Doku, ist also weder `IsProtectedFunction` noch
`SecretArguments`.

So löst es Blizzard in der eigenen Optionsliste, und so löst es der eigene
Vorgänger für genau diese Seite (dort,
`CreateScrollFrame(settingsFrame)`).

Rückfall auf einem Client ohne das Rollsystem: ein gewöhnlicher Rahmen mit
`SetClipsChildren(true)` (`SimpleFrameAPIDocumentation.lua:1217`, beide Bäume,
kein `Returns`-Block → `W.Gelingt`). Welcher Weg lief, sagt `/sana rollfach`.

### Die Liste ist einzeilig — und hat keinen Deckel mehr

Statt zweier Prosazeilen („leben" / „Text - Leben") jetzt: **Name links, Symbol
für die Art rechts**, Zeile 20 hoch. So macht es der Vorgänger in derselben Liste
(`Indicators.lua:2396-2399`: Knopf 20, typeIcon 16 × 16 bei `RIGHT -2`), und so
hoch ist auch Blizzards eigene Kategorienzeile
(`SettingsCategoryListButtonTemplate`, `<Size x="175" y="20"/>`). Abgeschaltete
Einträge werden grau, Text **und** Symbol — auch das wie im Vorgänger
(`:2470-2476`). Das „(aus)" hinter dem Namen fällt damit weg: zwei Zeichen für
dieselbe Aussage sind eines zu viel.

Die fünf Symbole erzeugt Sana selbst (`Media/Arten/Grafiken_erzeugen.py`, nach
dem Muster der Entfernarten): drei Zeilen für Text, ein gefülltes Quadrat für
Symbol, eine Leiste für Fläche, ein Ring für Rahmen, drei Kästchen für Auren.
**Kein Atlas**, weil es in den beiden Quellbäumen keinen gibt, der diese fünf
unterscheidbar zeigt — und ein Atlas aus nur einem Baum ist für Sana
unbrauchbar. Zwei Maße sind erst am **gerenderten 16er Bild** entstanden und
nicht am Entwurf: die Leiste war bei 0,46 von der untersten Textzeile kaum zu
unterscheiden, die drei Kästchen zerfielen bei 0,28 zu Punkten.

Und die Liste liegt selbst in einem Rollfach: **kein `LISTE_MAX` mehr, kein
„... n weitere"**. Damit ist die offene Schuld „Seitenblätterung" aus 0.5.0
**erledigt** statt entschärft — in 0.21.0 war sie von sieben auf elf Zeilen
gemildert worden.

### Angelegte Katalogeinträge sind gesperrt

`e.aus = true` an einem Menüeintrag, und das Menü färbt selbst:
`MenuTemplates.SetHierarchyEnabled` setzt `DISABLED_FONT_COLOR` auf die Texte
und entsättigt die Texturen, der Hover-Streifen geht auf
`MenuVariants.DisabledHighlightOpacity = .4`. Sana **sperrt** also nur
(`MenuElementDescriptionProxyMixin:SetEnabled`, `Menu.lua:830`, in beiden Bäumen
dieselbe Zeile) — gefärbt wird nicht selbst.

Erkannt wird an der **Kennung** der Vorgabe, nicht am Namen: die Kennung ist
das, was in der Vorlage steht. Vorher legte ein zweiter Klick auf „Porträt
(Klasse)" einen zweiten Indikator an, dessen Kennung eine Nummer bekam — zwei
Zeilen, die gleich hießen.

### Blizzards Maße, soweit sie zu Sana passen

Übernommen sind die **waagerechten Deckel**: Knopf 200
(`Blizzard_SettingControls.lua:924`), Regler 250 (`:695`), Liste 220 (`:818`),
und `GameFontHighlightLarge` für Gruppenüberschriften
(`Blizzard_SettingControls.xml:12`). Als Deckel und nicht als Festwerte — in
einem Spaltenfach bindet weiter die Fachbreite.

**Nicht übernommen, und zwar gemessen statt geschätzt:** Blizzards Zeilenhöhe 26
(statt Sanas 24) hebt die Seite „Klickzauber" von 430 auf **444** von 440, der
Abstand 9 (statt 10) allein auf **445**, beides zusammen auf **459** und
„Ressourcen" auf **446**. Sieben der neun Seiten trügen das Raster, zwei nicht.
Und die Gruppenüberschrift mit 45 statt 20 kostet je Überschrift 25 — **sechs**
Seiten gingen darüber (gruppe 470, aussehen 464, anordnen 467, ressourcen 504,
klick 455, aggro 441).

Die **senkrechten Festversätze** (Beschriftung bis `CENTER-85`, Bedienelement ab
`CENTER-80`) sind bewusst draußen: Blizzards Zeile ist die Liste eines 920
breiten Fensters, Sanas Inhalt ist 596, und dieselben Bausteine stehen in
Spaltenfächern von 280 und weniger — dort ist `CENTER` minus 80 ein negativer
Rand und die Beschriftung hätte gar keine Breite mehr. **Blizzards Maße gelten
für Blizzards Breite.** Anteilige Regeln sind übertragbar, absolute nur als
Deckel.

### Prüfung

**Neunzehn Durchläufe, 0 Fehlschläge in sechs Varianten.** Neuer Trockenlauf
`rollfach_dry.lua` (583 Zeilen). **55 Gegenproben, alle schlagen an** — 38 für
das Rollfach, 17 für den Designer.

**Vier schlugen zuerst nicht an:**

| | |
|---|---|
| Rollfach 22 | Ein Riegel auf „gibt `CreateButton` eine Beschreibung zurück?" war ein zweites Tor vor demselben Tor — dass sie zurückkommt, ist belegt. *Der Code wurde geändert*, nicht die Prüfung: ein `W.Gelingt` um den ganzen Zugriff deckt beide Fälle. |
| Rollfach 31 | `SetParent` durfte das Kind in der alten Kinderliste stehenlassen. Jetzt wird gemessen, dass genau die drei Vorlagenkinder übrig sind. |
| Rollfach 39 | `P.Hoehe(rollbox, sicht)` war wegzunehmen, solange das Fach seine Höhe schon vom Bauen trägt. Jetzt fährt ein eigener Abschnitt den Fall **ohne** gegebene Höhe. |
| Designer D03 | „Eine kurze Beschreibung schrumpft die Kopfzeile" lief nie — **keine** der neun Seiten hat eine unter 60 Zeichen. Jetzt setzt der Lauf die Beschreibung selbst, kurz und lang, und misst beide Richtungen. |

Die Behauptungen über die Spaltenhöhe sind dabei **umgebaut statt angepasst**:
gemessen wird nicht mehr „passt in 372", sondern „die Höhe wird ans Rollfach
gemeldet" — und dass der Balken **genau an der Raste** erscheint, an der der
Inhalt die Sicht übersteigt, misst `rollfach_dry` an einem Fach mit gesetzter
Höhe. In `designer_dry` wäre es nicht zu messen: der Halter hängt an zwei
gegenüberliegenden Ankern, und die Attrappe trägt dann die Vorgabehöhe. Eine
Behauptung darauf wäre eine über die Attrappe.

### Die Attrappe gab wieder weniger als das Spiel

**`GetChildren` gab immer leer zurück.** Damit war `ScrollBoxMixin:SetView`
(`ScrollBox.lua:914` → `view:ReparentScrollChildren(self:GetChildren())`) gar
nicht nachstellbar und der `.scrollable`-Filter ungeprüft. `CreateFrame`,
Vorlagenkinder und `SetParent` führen jetzt eine Kinderliste.

Dazu: alle Menüeinträge teilten sich **eine** Elementbeschreibung mit einem
stummen `SetEnabled` — „genau dieser Eintrag ist gesperrt" war nicht zu stellen,
und ein einziges Sperren hätte das ganze Menü getroffen. Und `Klicken` feuerte
den Rückruf **mitten im Aufbau**, also bevor der Aufrufer sein `SetEnabled`
geben konnte.

### Was nur im Spiel messbar ist

- **Ob sich das Rollfach gut bedienen lässt** — Mausrad, Schwung, der Daumen des
  Balkens. Davon ist in der Attrappe nichts da.
- **Ob ein Bedienelement halb unter dem Rand noch anklickbar ist.** Genau das
  war 0.5.0 der Grund, Rollbalken zu verbannen.
- **Ob `SetClipsChildren` auf dem Halter im kargen Fall genügt.** Die Doku sagt
  nur, dass es das Argument nimmt.
- **Wie die fünf Artsymbole in der Liste wirken.** Bei 16 Bildpunkten sind sie
  hier unterscheidbar; auf dem Schirm entscheidet das Auge.
- **Ob 200/250/220 in Sanas 596 breitem Inhalt gut aussehen** und ob eine
  deutsche Beschriftung bei 220 Listenbreite irgendwo abgeschnitten wird.

### Offen

**Blizzards senkrechtes Raster** (Zeile 26, Abstand 9) ist erst zu übernehmen,
wenn „Klickzauber" und „Ressourcen" auch ein Rollfach haben — gemessen gingen
sie sonst auf 459 und 446 von 440. Der Baustein steht jetzt bereit.

---

## 0.25.0 — Die Reichweite

Knöpfe außerhalb der eigenen Heilreichweite werden abgeblendet. Eine globale
Einstellung für alle sechs Rahmen, mit Haken und Regler auf einer eigenen
Seite.

### Die Antwort stand in der API-Doku, nicht im Vorgänger

Der eigene Vorgänger hatte an dieser Stelle einen Absturz —
*„attempt to perform boolean test on a secret boolean value in F.IsInRange"* —
und einen ganzen Apparat, um ihn zu umgehen. Zwei Nachlesen haben beides
erledigt:

| | |
|---|---|
| **`UnitInRange` ist `SecretReturns = true`, bedingungslos** | `UnitDocumentation.lua:1700` (Forever), `:1626` (Retail). Lua sieht das Ergebnis **nie**; jeder Vergleich darauf wirft. Der Weg des Vorgängers lief deshalb immer in die Vorgabe. Dazu misst `UnitInRange` die feste Unterstützungsreichweite und gilt nur für Gruppenmitglieder — nicht, was ein Heiler wissen will. |
| **`C_Spell.IsSpellInRange` hat KEIN `SecretReturns`** | `SpellDocumentation.lua:931` / `:879`, `Namespace = "C_Spell"` in Zeile 5 beider Dateien. `SecretArguments = "AllowedWhenTainted"` betrifft nur den Weg **hinein**. Der Rückgabewert ist lesbar — und damit ist der ganze Geheimwert-Apparat unnötig und **`Kern/Deckkraft` bleibt unangetastet**. |

Gemessen wird also die **Zauberreichweite je Klasse** (die Entscheidung des
Nutzers), nicht die Unterstützungsreichweite. `UNIT_IN_RANGE_UPDATE`
(`UnitDocumentation.lua:4315` / `:4195`, `SecretPayloads = true`) wäre das
billigere Ereignis — Blizzards `CompactUnitFrame` meldet es einheitengefiltert
an (`CompactUnitFrame.lua:367`) — liefert aber dieselbe falsche Zahl.

### `== false` und nicht `not inRange`

`inRange` trägt `Nilable = true`: *„May be nil if the range check was invalid,
ie due to unknown/invalid spell, missing/invalid target, etc"*. **`nil` heißt
„nicht prüfbar", nicht „außer Reichweite".** Nur ein ausdrückliches `false`
blendet ab — so macht es Blizzard selbst
(`Blizzard_CooldownViewer/CooldownViewer.lua:737`:
`self.spellOutOfRange = C_Spell.IsSpellInRange(...) == false`), und so lautet
die Regel, die der Vorgänger teuer gelernt hat: *ein grauer Rahmen ohne Not ist
schlimmer als eine Reichweitenanzeige, die einmal zu wohlwollend ist.*

Dieselbe Richtung gilt für den Zauber selbst. Drei Bedingungen, jede einzeln
im Bericht begründet: die Klasse hat einen Eintrag, der Charakter **kennt** den
Zauber (`C_SpellBook.IsSpellKnown`, `SpellBookDocumentation.lua:738` / `:684`)
und der Zauber **hat** eine Reichweite (`C_Spell.SpellHasRange`, `:1017` /
`:960`). Fällt eine weg, blendet Sana **gar nicht** ab und der Takt läuft
nicht. Der Vorgänger fällt hier auf `UnitInRange` zurück — ein Rückfall, der
schlechter ist als nichts, ist keiner.

### Was im Haus bleibt

- **Alpha gehört `Kern/Deckkraft`.** Das Modul ruft nie `SetAlpha`, es meldet
  einen Wunsch an (`Dk.Wunsch(knopf, "reichweite", 0.45)`) — und der Wunsch ist
  der **Zahlwert**, nicht `true`: `Stellen` nimmt das Minimum aller
  Zahlwünsche und überspringt alles andere. Im Vorbild riefen Reichweite,
  Ausblender und Todeszustand unabhängig `SetAlpha` und überschrieben sich.
- **Der Takt wird abgenommen, nicht übersprungen.** Ein `OnUpdate`, der nichts
  tut, läuft trotzdem sechzigmal je Sekunde. 0,2 s statt jedes Bildes: der Vorgänger
  prüfte je Bild je Knopf und hat sich damit die 1197 Geheimwert-Treffer in
  fünf Minuten geholt.
- **Beim Abschalten gehen die Wünsche zurück** — sonst blieben sechs Rahmen
  gedämpft stehen.
- **Der Regler rastet über einen ganzzahligen Nenner** (1/20). `floor(0.7/0.05
  + 0.5) * 0.05` landet auf `0.7000000000000001`; der erste Lauf der Prüfung
  hat genau das gemeldet (*„-> 0.7, erwartet 0.7"*). Derselbe Grund steht schon
  in `Kern/Skala.lua`.

### Der dritte Modulhaken war seit immer toter Code

`K.ModulAnmelden(name, anlegen, auffrischen, **abschalten**)` nimmt sein viertes
Argument seit der ersten Fassung — und **niemand hat es je gerufen**. Eine
Schnittstelle, die etwas annimmt und nicht anstößt, ist schlimmer als keine:
wer sich darauf verlässt, baut toten Code und merkt es nicht. Seit 0.25.0 ruft
`Rahmen/Knopf.lua` ihn, wenn einem Knopf der Charakter **genommen** wird — der
Fall, in dem `R.Auffrischen` in der ersten Zeile umkehrt und ein Knopf sonst
behält, was der vorige Charakter ihm eingetragen hat.

### Die Prüfung

`Pruefung/reichweite_dry.lua` ist der zwanzigste Trockenlauf. Die Attrappe
kennt jetzt `C_Spell.IsSpellInRange`, `C_Spell.SpellHasRange` und
`C_SpellBook.IsSpellKnown` — und sie ist mit Absicht **unbequem**: was nicht in
`welt.zauberBekannt` bzw. `welt.zauberHatReichweite` steht, gibt es nicht, und
eine Einheit, die nicht in `welt.inReichweite` steht, ist der **nil-Fall**.
Eine Attrappe, die pauschal `true` gäbe, hätte jede der drei Bedingungen
unprüfbar gemacht (`R25`, `R26`, `R27` messen genau das).

Dazu zwei Schalter, ohne die Riegel toter Code wären:

- **`welt.reichweiteGeheim`** — der Rückgabewert ist geheim, obwohl die Doku
  kein `SecretReturns` trägt. Kein erfundener Fall: der Vorgänger hat gemessen, dass
  `UnitIsUnit` auf Midnight geheim wurde, ohne dass es irgendwo stand.
- **`UnitClassBase` beachtet endlich `welt.identitaetGeheim`.** Die Marke steht
  an der **Funktion** (`SecretWhenUnitIdentityRestricted = true`,
  `UnitDocumentation.lua:930` / `:919`) — bis jetzt konnte kein Lauf eine Welt
  herstellen, in der die Klasse des Spielers unlesbar ist.

**32 Gegenproben (`gegen26.py`), 31 schlagen an.** Die eine stumme ist `R02`
und soll es sein: `drin ~= nil and drin == false` ist derselbe Zweig, nur
umgeschrieben.

### Drei Löcher, die die Gegenproben gefunden haben

| | |
|---|---|
| **R15** | Der Riegel in `M.Alpha` gegen einen Wert außerhalb 0..1 war ungedeckt: `AlphaStellen` klemmt ja. Er fängt aber die **verdorbene Datenbank** — eine alte Fassung, eine Wanderung, ein `/run` des Nutzers. Der Lauf schreibt jetzt `5`, `-1`, `"viel"` und `"GEHEIM"` direkt in den Abschnitt. Die `0` bleibt dabei ausdrücklich erlaubt. |
| **R29** | „Die Seite baut" war zu wenig. Ein Haken, der statt `R.An()` ein festes `true` liest, ging durch. Jetzt wird gemessen, **was** auf Haken und Regler steht — in beide Richtungen und auf beiden Wegen (Blizzards Vorlage und der karge Rückfall). |
| **R31/R32** | Mein Reglertest lief **gar nicht**: Blizzards Regler ist ein CallbackRegistry-Rahmen, `rg.regler._skripte.OnValueChanged` war `nil`, und der ganze Block wurde stumm übersprungen. Eine Behauptung, die nicht gestellt wird, ist grün. Jetzt über `SetValue`. |

### Und ein Fehler am Werkzeug selbst

Die erste Fahrt von `gegen26.py` wurde nach zwei Minuten mit `SIGTERM`
abgeräumt, **während eine Mutation im Baum stand** — das `finally` kam nie
dran. Der nächste Lauf nahm den mutierten Stand als Original und schrieb ihn
jedes Mal brav zurück: **alle 30 Ergebnisse waren damit wertlos** und meldeten
„stumm: keine", obwohl der Nulleingriff `R02` anschlug. Das Skript hat jetzt
zwei Riegel: einen Abdruck aller Dateien, der auch bei `SIGTERM`/`SIGINT`
zurückgespielt wird, und eine **Probefahrt auf dem unberührten Baum** — fällt
die durch, wird nichts gemessen und nichts behauptet.

### Wo die Einstellung liegt

Eine eigene Seite in `Oberflaeche/Modulseiten.lua`, die **einzige globale** dort
und darum ohne Rahmenauswahl: die Heilreichweite ist eine Eigenschaft des
Spielers, nicht eines Rahmens — wie die Skala eine des Schirms ist. Ein
Rahmenwähler darüber wären zwei Wahrheiten über dieselbe Frage.

Nicht auf „Anordnen", obwohl die Seite dort global ist: **gemessen** stand sie
bei 392 von 440 nutzbaren Einheiten, und dieser Block kostet 371. Die neue
Seite liegt bei 371 von 440.

### Was nur im Spiel messbar ist

- **Ob 0,45 die richtige Dämpfung ist.** Hier ist es eine Zahl, dort das Auge.
- **Ob 0,2 s nachhinken sichtbar ist** — und ob 40 Abfragen je Takt auf einem
  vollen Schlachtzug spürbar sind.
- **Ob die acht Zauberkennungen stimmen.** Sie kommen aus dem eigenen Vorgänger, wo
  sie jahrelang gelaufen sind; eine Zauberkennung steht in keinem Quellbaum.
  Der Vorgänger warnt bei `EVOKER` ausdrücklich vor `361469` (*„IsSpellInRange gibt
  immer nil"*) — übernommen ist `355913` samt Warnung.
- **Ob `C_Spell.IsSpellInRange` auf Midnight wirklich lesbar bleibt.** Die Doku
  sagt es; `/sana reichweite` sagt, was auf diesem Client gilt.

---

## 0.26.0 — Die Reichweite, diesmal richtig

**0.25.0 war grün und hat im Spiel nicht gemessen.** Gemeldet: „Die Messung
funktioniert nicht zuverlässig." Der Nutzer hat auf den eigenen Vorgänger
verwiesen — „dort konnte man sogar die Reichweiten über selbst ausgewählte
Zauber für bestimmte Ziele festlegen" —, und beim vollständigen Lesen von
dort lagen **drei Fehler** da, alle in Sanas Code:

### 1. Die Bekanntheitsfrage war die falsche

Blizzards eigener Umweg sagt, was die alten Namen heute bedeuten
(`Blizzard_DeprecatedSpellBook/Deprecated_SpellBook.lua:11-26`, in beiden
Bäumen zeichengleich):

| alt | neu |
|---|---|
| `IsPlayerSpell(id)` | `C_SpellBook.IsSpellKnown(id, Player)` |
| `IsSpellKnown(id)` | `IsSpellInSpellBook(id, Player, **false**)` |
| `IsSpellKnownOrOverridesKnown(id)` | `IsSpellInSpellBook(id, Player, **true**)` |

Und die Doku sagt, dass die beiden **verschiedene Fragen** stellen:

- `IsSpellKnown` — *„Returns true if a player knows a spell. This function can
  also return true for spells that aren't in the spellbook, such as
  temporarily-granted abilities"*
- `IsSpellInSpellBook` — *„Returns true if a spell should be found in the
  spellbook. This function can also return true for spells that **aren't
  known**, such as override spells granted by an aura linked to class talents"*

Der Vorgänger fragt **beide** und verknüpft sie mit *oder*. 0.25.0 fragte nur
`C_SpellBook.IsSpellKnown` — und zwar **ohne den Vorrat**. Ein Zauber, den ein
Heldentalent ersetzt, fällt damit durch, und dann blendet nichts ab.

### 2. Gemessen werden muss der NAME, nicht die Kennung

Darum der ganze `ContinueOnSpellLoad`-Umweg im Vorgänger, und darum sein FIXME beim
Rufer: *„[361469] wird durch [431443] ersetzt — IsSpellInRange gibt immer
nil"*. Eine ersetzte Kennung löst nicht mehr auf; der Name löst auf den Zauber
auf, den der Charakter gerade hat. Sana nimmt jetzt den Namen und fällt danach
auf die Kennung zurück.

Den asynchronen Weg braucht Sana nicht: `C_Spell.GetSpellName` ist
`MayReturnNothing` (`SpellDocumentation.lua:501` / `:477`), und ein noch nicht
geladener Name wird im **Takt** nachgeholt, der ohnehin läuft — begrenzt auf 25
Versuche, also fünf Sekunden. Kein `C_Timer`, und so soll es bleiben.

### 3. Ein Riegel, den es nicht geben durfte

0.25.0 verlangte zusätzlich `C_Spell.SpellHasRange`. Das steht **nirgends** im
Vorgänger und war meine eigene Erfindung — ein dritter Riegel, der nur fälschlich
abweisen kann. Er ist weg, und ein Trockenlauf liest den Quelltext daraufhin.

### Was ganz gefehlt hat: vier Arten statt einer

Das war der größere Fehler. 0.25.0 kannte nur den Heilzauber. Sana stellt aber
**sechs** Rahmen — Ziel, Zielziel und Fokus können feindlich sein —, und auf
einem **Toten** misst kein Heilzauber, wohl aber die Wiederbelebung.

| | |
|---|---|
| `freund` | der Heilzauber, auf einem unterstützbaren Ziel |
| `tot` | die Wiederbelebung (im Vorgänger nur beim Evoker hinterlegt) |
| `begleiter` | für den eigenen Begleiter, wenn kein Heilzauber da ist |
| `feind` | der Schadenszauber, mit Gegenstand als letztem Rückfall |

Dazu die vollständige Kaskade aus `IsInRangeIntern`: nachweislich unsichtbar →
der Spieler selbst (immer in Reichweite) → unterstützbar (**verbunden**,
**gleiche Phase**, tot/lebend) → Begleiter → feindlich (tot →
Interaktionsweite) → außerhalb des Kampfes die Interaktionsweite.

### Und die eigene Zauberwahl

Vier Listen auf der Seite „Reichweite", gefüllt aus dem **eigenen Zauberbuch**
(passive Zauber und fremde Spezialisierungen bleiben weg, je Name ein Eintrag,
alphabetisch). Gespeichert **je Klasse** — auf einem Konto stehen ein Druide
und ein Priester. „Vorgabe" löscht den Schlüssel; eine gespeicherte `0` wäre
eine zweite Schreibweise für dasselbe.

Ein selbst gewählter Zauber, den der Charakter nicht kennt, lässt die Art
**leer** und wechselt nicht heimlich auf die Vorgabe — eine Messung, die nicht
die bestellte ist, wäre schlimmer als keine.

### Eine Stelle anders als der Vorgänger

Wo er `isRetail and 19750 or 635` schreibt, hinterlegt Sana **beide**
Kennungen als Kandidatenliste und nimmt die erste, die der Charakter wirklich
kennt. Das ist Sanas Grundsatz „fragen, nicht aus der Version schließen"
(`Kern/Faehigkeiten`), es ist auf Midnight und Forever richtig, und wenn
Blizzard einen Zauber austauscht, wird die Liste länger und sonst nichts.

**`UnitInRange` kommt nicht vor.** Der Vorgänger hat dafür zwei Zweige und prüft in
beiden vorher `issecretvalue(checked)`. Es trägt `SecretReturns = true`
**bedingungslos** (`UnitDocumentation.lua:1700` / `:1626`) — Lua sieht keine der
beiden Rückgaben, der Ausweichzweig ist also immer der genommene, und ein
Zweig, der nie trägt, ist toter Code (Regel 13).

### Der Bericht ist jetzt die Antwort auf „es tut nichts"

Genau daran hat 0.25.0 gelitten: er nannte einen Grund, aber nicht, **welcher
Name** je Art gemessen wird. `/sana reichweite` sagt es:

```
Anzeige: an
Alpha ausserhalb: 0.45
Klasse: PRIEST
  Freundlich: Blitzheilung (2061)      (Vorgabe)
  Tot: nichts hinterlegt               (Vorgabe)
  Begleiter: nichts hinterlegt         (Vorgabe)
  Feindlich: Schattenwort: Schmerz (589)  (Vorgabe)
Takt: 0.2 s
Knoepfe: 10, davon abgeblendet 2
Zauberbuch: 2 waehlbare Zauber
```

### Die Prüfung

`Pruefung/reichweite_dry.lua` ist neu geschrieben und auf die drei Fehler hin
gebaut — je ein Abschnitt, der die Welt herstellt, in der 0.25.0 versagt hat:
ein Zauber, der **nur im Buch** steht; eine Mitschrift jedes Bezeichners, mit
dem `IsSpellInRange` gerufen wird (der erste muss der Name sein); und eine
Quelltextprüfung auf `SpellHasRange`.

Die Attrappe kennt jetzt die ganze Kaskade. Zwei Stellen brauchten dabei
**zwei** Tabellen statt einer, und das ist der Kern:

- `welt.zauberBekannt` **und** `welt.zauberImBuch` — mit einer Tabelle für
  beides wäre der Override-Fall nicht herstellbar gewesen.
- `welt.inReichweite[einheit]` darf eine **Tabelle nach Bezeichner** sein — mit
  einem bloßen Wahrheitswert je Einheit wären Name und Kennung gleich grün.

**45 Gegenproben (`gegen27.py`), 44 schlagen an.** Die eine stumme ist `V09`
und soll es sein. Fünf blieben zuerst stumm, und alle fünf waren Löcher in der
Prüfung:

| | |
|---|---|
| **V14** | „Jede Einheit gilt als Begleiter" ging durch, weil die fremde Einheit unter dem Begleiterzauber keinen Eintrag hatte — „gibt nil" war auch ohne die Prüfung wahr. |
| **V21** | `sichtbar == false` gegen `not sichtbar` ist an einem Geheimwert **nicht** zu unterscheiden (`not "GEHEIM"` ist in Lua falsch). Sichtbar wird es erst an einem Aufruf, der **wirft**: `W.Ruf` gibt dann nil, und `not nil` blendete ab, wo nichts nachgewiesen ist. Dafür gibt es jetzt `welt.sichtbarWirft`. |
| **V38** | Die Sortierprüfung lief gegen ein Buch, das schon sortiert war. Jetzt steht es umgekehrt. |
| **V45/V46** | Die vier Listen wurden **gezählt, nicht bedient** — dieselbe Lücke wie beim Regler in 0.25.0: *eine Behauptung, die nicht gestellt wird, ist grün.* |

### Was nur im Spiel messbar ist

- **Ob es jetzt greift.** Das ist die eine Frage, die dieser Stand beantworten
  muss. `/sana reichweite` nennt je Art den gemessenen Namen; steht dort ein
  Name und blendet trotzdem nichts ab, liegt es an der Reichweite des Zaubers
  und nicht an der Bekanntheitsfrage.
- **Ob die acht freundlichen und dreizehn feindlichen Kennungen stimmen** und ob
  die Kandidatenlisten auf Forever greifen. Sie kommen aus dem Vorgänger; eine
  Zauberkennung steht in keinem Quellbaum.
- **Ob vier Listen auf der Seite zu viel sind.** Gemessen steht sie bei 431 von
  440 — es ist eng, und die Hinweise sind dafür auf eine Zeile gekürzt.
- **Ob `CheckInteractDistance(unit, 4)` wirklich 28 Meter sind.** Die Zuordnung
  Index → Meter steht in keiner der beiden Dokus; die 28 kommt aus dem Vorgänger.
- **Ob 0,2 s Takt bei vier Arten und vierzig Knöpfen spürbar sind.**

---

## 0.27.0 — Der Übergang

Gemeldet: „das umschalten bzw. ablenden erfolgt sehr hart ohne Übergang". Die
Schnittstelle dafür gab es seit der **ersten** Fassung (`D.Dauer`) — nur hat
sie niemand gesetzt. Und der Weg darunter war eine Falle.

### `UIFrameFadeIn` wäre im Spiel ein Fehler gewesen

In `Kern/Deckkraft` stand bis 0.26.0:

```lua
if ziel > jetzt then UIFrameFadeIn(knopf, dauer, jetzt, ziel)
else UIFrameFadeOut(knopf, dauer, jetzt, ziel) end
```

**`UIFrameFade` ruft `frame:Show()`** (`Blizzard_SharedXMLBase/FrameUtil.lua:361`,
in beiden Quellbäumen byteidentisch). Sanas Knöpfe sind geschützt, und ihre
Sichtbarkeit gehört `RegisterUnitWatch`:

- Ein Lua-`Show` auf einem geschützten Rahmen ist **im Kampf verboten** — ein
  Lua-Fehler bei jedem Wechsel der Reichweite, mitten im Kampf.
- Und außerhalb des Kampfes übergeht es den Zustandstreiber: ein Knopf ohne
  Einheit, der versteckt sein soll, würde sichtbar.

Zugeschlagen hat die Zeile nie, weil `D.Dauer` nie gesetzt wurde — ein Rückfall,
den kein Lauf betritt, und genau die Sorte toter Code, die Regel 13 wegnimmt.
Das ist das zweite Mal in drei Runden, dass eine ungenutzte Schnittstelle sich
als falsch herausstellt (das erste Mal war der dritte Modulhaken in 0.25.0).

### Stattdessen das Animationssystem

Belegt, und in **beiden** Bäumen sind die vier Dokudateien
(`SimpleAnimatableObject-`, `SimpleAnimGroup-`, `SimpleAnim-`,
`SimpleAnimAlphaAPIDocumentation`) **Byte für Byte dieselben**. Entscheidend:
in keiner davon steht ein einziges `IsProtectedFunction` — also auch im Kampf
auf einem geschützten Knopf erlaubt, und Show/Hide bleibt unberührt.

```lua
gruppe = knopf:CreateAnimationGroup()      -- SecretArguments = "NotAllowed"
anim   = gruppe:CreateAnimation("Alpha")
anim:SetFromAlpha(jetzt)                   -- SecretArgumentsAddAspect = Alpha
anim:SetToAlpha(ziel)
anim:SetDuration(dauer)
gruppe:SetToFinalAlpha(true)
gruppe:Play()
```

| | |
|---|---|
| **`SetToFinalAlpha(true)`** | Ohne das springt der Rahmen nach dem Lauf auf den Wert zurück, den er vorher hatte — also genau auf den, von dem weg geblendet wurde. Gefragt wird darum nach **allen** Methoden, nicht nur nach `CreateAnimationGroup`: ein Client, der sie nicht ganz hat, setzt hart. |
| **Eine Gruppe je Knopf** | `CreateAnimationGroup` hat kein Gegenstück zum Abräumen; je Wechsel eine neue hieße, an einem Knopf Hunderte aufzuhäufen. |
| **Erst anhalten, dann lesen** | Zwei Läufe auf demselben Rahmen überlagern sich, und der Startwert soll der sein, auf dem der Knopf **jetzt** steht — mitten in einer Blende irgendwo zwischen alt und neu. Ein Sprung dorthin wäre genau das Harte, gegen das die Blende gebaut ist. |

### Die Falle im Rückgabeweg

`SetFromAlpha` und `SetToAlpha` tragen
`SecretArgumentsAddAspect = { Enum.SecretAspect.Alpha }`
(`SimpleAnimAlphaAPIDocumentation.lua:38` und `:49`, beide Bäume). Gibt ihnen
irgendwer einen geheimen Wert, ist **`GetAlpha` auf diesem Rahmen danach
geheim** — und genau dort liest Deckkraft, wo die Blende anfangen soll. Sana
gibt nur gewöhnliche Zahlen hinein, aber der Rahmen gehört nicht Sana allein.
Das Lesen geht darum durch `W.Lesbar`; das alte `knopf:GetAlpha() or 1` wäre
ein Wahrheitstest auf einem Geheimwert gewesen und hätte geworfen.

### Wie lange

Global, weil Deckkraft global ist: dieselbe Dauer gilt für **jede** Quelle, die
je einen Wunsch anmeldet — heute die Reichweite, morgen ein Ausblender.
Vorgabe **0,25 s**, Grenzen 0 bis 1, Raster 0,05 über einen ganzzahligen
Nenner. `D.Dauer(knopf, 0)` bleibt für den Knopf, der hart schalten soll.

Gestellt wird über **`/sana deckkraft 0.4`**; einen Regler gibt es noch nicht,
weil keine Seite Platz hat (die Reichweitenseite steht bei 431 von 440, die
globale Seite „Anordnen" bei 392, und ein Regler kostet 54). Das ist derselbe
Stau, der auch Blizzards senkrechtes Raster aufhält — beides löst sich, sobald
die vollen Seiten ein Rollfach bekommen.

`/sana deckkraft` ohne Zahl berichtet, und er sagt etwas, das nur diese Stelle
weiß: **welche Quelle gerade einen Wunsch hat**. „Bei mir ist alles grau" ist
damit auflösbar.

### Die Prüfung

`Pruefung/deckkraft_dry.lua` ist der **einundzwanzigste** Trockenlauf. Die
Attrappe hat jetzt das Animationssystem — und die Grenze dieses Prüfgerüsts
steht dort im Kopf: **sie hat keine Zeitachse.** `Play()` setzt sofort den
Zielwert; das ist der Zustand *nach* dem Lauf, und mit `SetToFinalAlpha(true)`
der, auf dem der Rahmen stehenbleibt. Damit bleibt jede bestehende Behauptung
(„der Knopf steht am Ende auf 0,45") gültig — aber „hart gesetzt" und
„geblendet" enden auf demselben Alpha.

**Der Unterschied ist am Ergebnis also nicht zu sehen.** Gemessen wird er darum
an der Animation selbst (`_von`, `_nach`, `_dauer`, `_gespielt`,
`_angehalten`) — dieselbe Regel wie bei „stellt neu statt neu zu bauen": ein
Unterschied, der am Ergebnis nicht zu sehen ist, wird an der Identität gemessen.

Dazu zwei Dinge, die die Attrappe neu kann, und beide machen einen Riegel erst
messbar:

- **`welt.alphaGeheim`** — ein Rahmen, dessen `GetAlpha` geheim ist. Ohne das
  wäre der `W.Lesbar`-Riegel toter Code.
- **`UIFrameFadeIn`/`Out` zählen ihre Aufrufe mit** und rufen jetzt wirklich
  `Show()`. Die scharfe Behauptung lautet: **der Zähler bleibt 0.** Dazu eine
  Quelltextprüfung — der Zähler allein wäre auch 0, wenn gar nicht geblendet
  würde.

**27 Gegenproben (`gegen28.py`).**

### Was nur im Spiel messbar ist

- **Ob 0,25 s sich richtig anfühlen.** Hier ist es eine Zahl.
- **Ob `GetAlpha` mitten in einer laufenden Blende den Zwischenwert gibt.** Die
  Doku sagt dazu nichts. Gibt es den Startwert, springt ein Wechsel, der eine
  laufende Blende unterbricht, einmal zurück — sichtbar nur bei schnellem
  Hin und Her an der Reichweitengrenze.
- **Ob `Stop()` nach `SetToFinalAlpha(true)` den erreichten Wert stehenlässt**
  oder auf den Startwert zurückfällt.
- **Ob eine Alpha-Animation auf einem geschützten Knopf im Kampf wirklich
  trägt.** Die Doku trägt kein `IsProtectedFunction`, und das ist der ganze
  Beleg — gemessen ist es nur dort.

---

## 0.28.0 — Die Kopfleiste

Verlangt war: „die Kopfleiste die wir im Vorgänger gebaut haben fehlt noch als
Indikator". Im eigenen Vorgänger ist das ein **eigener Indikatortyp**:
ein Hintergrundstreifen in voller Breite des
Rahmens, auf dem Name, Stufe und Art stehen können.

In Sana ist es **kein neuer Typ**, sondern ein `kasten` — und das ging erst,
nachdem zwei Dinge dazugekommen sind.

### Breite 0 heißt jetzt: das Maß des Knopfes

Der Vorgänger muss die Breite mit `SetWidth` nachziehen und hängt sich dafür an
`OnSizeChanged` — sein Kommentar sagt, warum: *„Sie laesst sich nicht als
zweiter Anker setzen: die Auslegeschleife des Vorbilds ruft P.ClearPoints und dann genau
ein P.Point aus ["position"], ein Anker fuer die Breite waere danach weg."*

Sana hat diese Einschränkung nicht, aber dieselbe Lösung ist auch hier die
richtige: ein zweiter Anker links **und** rechts schlägt jedes `P.Punkt`
danach aus, und der Designer rechnet mit genau einem Ankerpunkt — mit zwei
ließe sich der Kasten nicht mehr mit der Maus setzen. Gesetzt wird also die
**Breite**, und nachgezogen wird über `R.AlleAuffrischen("groesse")`, das
`Rahmen/Knopf` bei jeder Größenänderung ohnehin gibt.

Dieselbe Falle stand bei `rahmen` schon einmal da und ist dort mit demselben
Satz behoben: *„aus 0/0 wurde ein 12x12-Kästchen oben links, was nach einem
kaputten Indikator aussieht und keiner war."* Bei `kasten` gilt es jetzt **je
Achse** (bei `rahmen` nur beide zugleich): ein Streifen in voller Breite mit
eigener Höhe ist der häufigste Fall, den es gibt. Ohne ausdrücklichen Bezug
gilt der Elternrahmen, und erst ein Bezug **ohne Maß** gibt das Rückfallmaß.

**Beifang:** der Katalogeintrag „Aggro (Leiste)" hatte `breite = 100` — eine
Vermutung über die Knopfbreite. Wer seine Knöpfe anders stellt, bekam eine
Leiste, die nicht passt. Jetzt 0.

### Eine dritte Ebene

Das war der eigentliche Grund, warum es den Indikator noch nicht gab. Eine
Leiste ist ein Hintergrundstreifen, auf dem Texte **stehen** sollen, und mit
zwei Ebenen gibt es dafür keinen Platz:

| | |
|---|---|
| `flaeche` (+1) | Darunter liegt sie **unter** dem Lebensbalken und ist unsichtbar — ein StatusBar ist ein eigener Rahmen und deckt alles auf seiner Fläche zu, auch einen FontString im Layer `OVERLAY`. |
| `ueber` (+10) | Dort liegt sie auf **derselben** Ebene wie die Texte, und unter Rahmen gleicher Ebene ist die Zeichenfolge nicht festgelegt — der Streifen deckt den Namen zu oder nicht, je nach Anlegereihenfolge. |

Der Vorgänger löst es im Indikatorrahmen mit festen Ebenen (Leiste 1, Texte 10).
`knopf.mitte` bei **+5** ist dieselbe Ordnung in Sanas Begriffen — mit Absicht
mit Abstand nach beiden Seiten, damit eine vierte Ebene später keine
gespeicherten Werte anfassen muss. Im Designer heißt sie „Über den Balken,
unter dem Text".

**Zugeordnet wird an einer Stelle.** Bis 0.27.0 stand die Zeile
`(eintrag.ebene == "flaeche") and knopf.flaeche or knopf.ueber` **zweimal** —
in `Module/Indikatoren.lua` und in `Oberflaeche/Designer.lua`. Mit einem
dritten Wert wäre das die dritte Gelegenheit gewesen, sie auseinanderlaufen zu
lassen (Regel 8). Jetzt gibt es `I.EbeneZu(schluessel, flaeche, mitte, ueber)`,
und der Designer reicht seine eigenen drei Unterrahmen hinein.

Die Vorgabe bleibt `ueber`: was ohne Angabe gespeichert ist, lag bisher oben,
und eine neue Ebene darf bestehende Vorlagen nicht umsortieren.

### Nur im Katalog

Entscheidung des Nutzers. Die Kopfleiste ist ein Katalogeintrag wie Porträt
oder Aggro-Leiste — **keine Werksvorgabe**: niemand soll nach einem Neuladen
plötzlich einen schwarzen Streifen haben. Höhe 14 (die Schriftgröße fällt ohne
eigene Angabe auf 12, und der Namenstext sitzt bei y = -2), Farbe
`{0, 0, 0, 0.8}` wie im Vorgänger, Anker TOP. Alles im Designer zu stellen.

### Die Prüfung

`Pruefung/leiste_dry.lua` ist der **zweiundzwanzigste** Trockenlauf. Dass die
beiden Ebenenlisten (`I.EBENEN` und das Feld `ebene` in `V.FELDER`) gleich
sind, wird gemessen: `Kern/Vorlage` lädt **vor** `Rahmen/Indikator` und kann
die Liste nicht lesen, die Werte stehen also zwangsläufig zweimal da.

**23 Gegenproben (`gegen29.py`).** Vier blieben zuerst stumm, und jede hat
einen echten Fehler aufgedeckt:

| | |
|---|---|
| **L05** | „Ohne Bezug steht das Rückfallmaß" — meine Behauptung war **falsch**, nicht der Code: `I.Stellen` hat `bezug = bezug or region:GetParent()`, es gibt also immer einen Bezug. Erreichbar ist das Rückfallmaß erst über einen Bezug **ohne Maß** (ein Rahmen, der noch nicht ausgelegt ist). Dazu war die alte Zeile „größer als 0" ohnehin blind — die Attrappe trägt 100 als Anfangsbreite. |
| **L16** | Die Vorschau ordnete ungeprüft zu. Ich hatte nur die **Ordnung** der drei Rahmen gemessen, und die sagt nichts darüber, **wer** darauf gelegt wird. Jetzt landet eine Leiste in der Vorschau und ihr Elternteil wird gelesen — in beide Richtungen. |
| **L17** | `D.VorschauEbenen()` stand **vor** der Deklaration der drei Locals und schloss damit über Globale dieses Namens: es gab immer `nil` zurück, der Trockenlauf übersprang seinen eigenen Abschnitt stillschweigend, und zwei Gegenproben blieben stumm. Dieselbe Lehre wie in 0.25.0 beim Regler: **eine Behauptung, die nicht gestellt wird, ist grün.** |
| **L23** | Ich hatte der Attrappe beigebracht, beim Anlegen auch den Eltern am Kind zu merken — und keine Messung verlangte das (Indikatorteile kommen aus einem Vorrat und gehen durch `SetParent`). Eine Änderung an der Attrappe, die keine Behauptung fordert, ist genau das, was dieses Projekt nicht macht. **Zurückgenommen.** |

`I.MASS_RUECKFALL` ist jetzt herausgegeben, damit der Lauf gegen die Konstante
misst und nicht gegen eine 12 in der Prüfung (Regel 11).

### Was nur im Spiel messbar ist

- **Ob Höhe 14 und `0,0,0,0.8` gut aussehen** und ob die Leiste bei kleinen
  Gruppenknöpfen zu viel Platz nimmt.
- **Ob die Zeichenfolge wirklich stimmt:** Balken unter der Leiste, Texte
  darauf. Die Ebenen sind gesetzt, aber die Attrappe hat keine
  Z-Reihenfolge — gesehen wird es erst im Spiel.
- **Ob die Breite einer Größenänderung im Kampf folgt.** `R.AlleAuffrischen`
  geht über `Kern/Kampf`, wird also nachgeholt — der Streifen hinkt dann bis
  zum Kampfende nach.

---

## 0.29.0 — Der Schleier, und ein Rahmen, der nie abblendete

Gemeldet mit Bildschirmfoto: „das Abblenden scheint auf dem Zielframe anders zu
funktionieren als am Frame für Ziel von Mitglied, in großem Zielframe wird die
Farbe Braun zu gelb beim abblenden während der andere Targetframe das korrekt
braun läss".

Es waren **zwei verschiedene Dinge**, und das zweite war ein echter Fehler.

### Der kleine Rahmen blendete nicht „korrekt" ab — er blendete gar nicht ab

Gemessen, vor der Behebung:

```
                       ausser Kampf    im Kampf
  party1               false           false
  target               false           false
  party1target         nil             nil
```

`party1target` ist ein **zusammengesetzter** Token, und die sind laut Blizzards
Prädikatsdoku immer geheim. Damit fielen in der Kaskade *beide* Tore auf ihre
sichere Vorgabe — `UnitCanAssist` → nicht lesbar → „nein", `UnitCanAttack`
ebenso —, keiner der zwei Zweige wurde genommen, und am Ende stand „keine
Aussage". Der Zielrahmen eines Gruppenmitglieds war nie abgeblendet.

**Dabei hätte die Messung getragen.** `C_Spell.IsSpellInRange` trägt
`SecretArguments = "AllowedWhenTainted"` (`SpellDocumentation.lua:931` / `:879`)
— ein geheimer Einheitentoken ist ausdrücklich erlaubt, und der Rückgabewert
trägt kein `SecretReturns`. Nur die Tore davor haben aufgegeben.

Daraus `Dreifach(fn, ...)` neben `Wahr(fn, vorgabe, ...)`: **drei** Zustände
statt zwei — true, false und *nicht lesbar*. Für die meisten Fragen ist es
richtig, „nachgewiesen nein" und „nicht lesbar" gleich zu behandeln; für die
**Beziehung** ist es falsch. Ist sie unlesbar, wird jetzt gemessen statt
aufgegeben: erst mit dem freundlichen Zauber, dann mit dem feindlichen. Beide
Richtungen sind selbst die Probe darauf, welche passt — ein Heilzauber gibt auf
einem Gegner `nil`, ein Schadenszauber auf einem Freund ebenso. Antwortet
keiner, bleibt es bei „keine Aussage".

**Eine Behauptung im Trockenlauf hielt den Fehler fest.** Dort stand „eine
geheime Einheit blendet nicht ab" als *Soll*. Sie ist umgeschrieben; so eine
Zeile ist schlimmer als eine fehlende, weil sie den Fehler bewacht.

### Der große Rahmen blendete richtig ab — und wurde dabei gelb

Das war kein Farbfehler, sondern Durchsichtigkeit. Der Hintergrund eines
Knopfes ist `{0.08, 0.08, 0.08, 0.9}` — dunkel und zu 90 % deckend. Bei
Deckkraft 0,45 bleiben davon 0,405, und der Nutzer stand auf glühendem Boden:
das Orange scheint durch und mischt sich mit dem Grün des Balkens zu Oliv. Über
einem dunklen Torbogen bleibt derselbe Knopf braun.

**Alpha macht aus einem Rahmen ein Fenster**, und was man sieht, hängt an der
Landschaft dahinter.

Darum **zwei Arten**, und der Schleier ist die neue Vorgabe:

| | |
|---|---|
| `schleier` | Eine schwarze Fläche über allem, deren Deckkraft steigt, während der Knopf selbst voll sichtbar bleibt. Sieht überall gleich aus. |
| `deckkraft` | Wie bisher — der Weg, den auch das Vorbild geht. Bleibt wählbar. |

`/sana deckkraft schleier` bzw. `… deckkraft`; der Bericht nennt die Art und
sagt dazu, was sie bedeutet.

**Die vierte Ebene.** Der Schleier liegt bei `+15`, also über `flaeche` (+1),
`mitte` (+5) und `ueber` (+10). Angelegt wird er in `Rahmen/Knopf` und nicht in
`Kern/Deckkraft`, und das hat einen harten Grund: ein Kind eines geschützten
Rahmens ist selbst geschützt — `SetAllPoints` wäre im Kampf gesperrt, und genau
dann braucht man den Schleier zum ersten Mal. Beim Anlegen des Knopfes ist kein
Kampf. Er nimmt keine Maus: eine Fläche darüber, die Klicks nähme, machte das
Klickzaubern unbrauchbar.

Ein Rahmen **ohne** Schleier — die Designer-Vorschau, ein Prüfrahmen — blendet
weiter über die Deckkraft. Das ist der Rückfall, kein Versehen, und er wird
gemessen.

Beim **Wechsel der Art** werden alle stehenden Knöpfe neu gestellt, samt
`_deckkraftZiel = nil`: `Stellen` vergleicht sonst gegen das gemerkte Ziel und
steigt aus — man hätte Knöpfe, die noch durchsichtig sind, und einen Schleier,
der nichts tut.

### Die Prüfung

**21 Gegenproben (`gegen30.py`).** Sechs blieben zuerst stumm:

| | |
|---|---|
| **S13** | „Die Vorgabe ist der Schleier" stand **nach** dem Abschnitt, der die Art schreibt — gemessen wurde der eigene Schreibvorgang, nicht die Vorgabe (Regel 11). Jetzt im Abschnitt, der die frische Datenbank liest. |
| **S17** | „Ein frischer Schleier ist unsichtbar" lief gegen einen Knopf, den ein früherer Abschnitt schon gedämpft und zurückgenommen hatte — er stand ohnehin auf 0. Jetzt gegen eine frische Welt. |
| **S21/S22** | `/sana deckkraft schleier` und die Art im Bericht waren von keiner Behauptung gedeckt. |
| **S15** | Der Typtest in `Schleier()` hatte **keine erreichbare Welt**: `knopf.schleier` wird nur in `Rahmen/Knopf` gesetzt, und dort ist es ein Rahmen. Ein zweiter Riegel vor demselben Tor — **entfernt** (Regel 13). |

Und eine Behauptung war zu grob: „die Blende läuft nicht auf dem Knopf" prüfte
die **Existenz** der Animationsgruppe. Die wird bewusst wiederverwendet und
bleibt am Rahmen stehen — wer einmal die Art gewechselt hat, hat am Knopf eine
Gruppe, auch wenn sie seither nicht mehr läuft. Gemessen wird jetzt der
**Zähler**: „dieses Mal lief sie nicht."

### Was nur im Spiel messbar ist

- **Ob der Schleier das Bild wirklich beruhigt** — und ob 0,45 unter dem
  Schleier dieselbe gefühlte Stärke hat wie vorher als Durchsichtigkeit. Die
  Zahl bedeutet jetzt etwas anderes: 0,45 heißt „Schleier mit 0,55".
- **Ob Schwarz die richtige Farbe ist.** Sie steht fest im Code; ein Regler
  dafür wäre die nächste Frage, wenn es nicht passt.
- **Ob der Zielrahmen eines Mitglieds jetzt wirklich abblendet.**
  `/sana reichweite` nennt je Art den gemessenen Zauber; dass der Weg dorthin
  offen ist, ist gemessen, aber ob `IsSpellInRange` auf einem zusammengesetzten
  Token im Spiel antwortet, steht in keiner Doku.

## 0.30.0 — Der Schleier ist wieder weg

Gemeldet: „der ganze Abblendeffekt ist nicht so schön wie wurde das in im
Vorgänger gelöst, eigentlich reicht es doch die Opazität entsprechend zu
verändern also ausser Reichweite wird durchscheinend".

Die Antwort war ein Rückbau. Der Schleier aus 0.29.0 — eine schwarze Lage über
dem Knopf, deren Deckkraft stieg, während der Knopf selbst voll sichtbar blieb
— ist vollständig entfernt. Abgeblendet wird wieder über die Deckkraft des
Knopfes, und zwar als einziger Weg.

### Was der Vorgänger tut

Nachgesehen statt ausgedacht, in dort
(`UnitButton_UpdateInRange`):

```lua
A.FrameFadeOut(self, 0.25, self:GetAlpha(),
               DB["appearance"]["outOfRangeAlpha"])
```

`SetAlpha` auf dem **Knopf selbst**, Zielwert 0,45
(dort — derselbe Wert, den Sana seit 0.25.0
als Vorgabe trägt), Übergang 0,25 s. Keine Lage darüber, kein Trick.

Die Blende darunter ist ein eigener
`OnUpdate`-Verwalter im Takt 0,025 s, nach dem Muster von ElvUI. Sana kommt über
Blizzards Animationssystem zum selben Ergebnis, und das ist der sauberere Weg:
der Vorgänger muss `frame:Show()` mit `if not frame:IsProtected()` umgehen
(`Animation.lua:61`) — also mit einer Blende, die auf geschützten Rahmen genau
das nicht tut, wofür der Aufruf da ist. Sana fasst `Show` gar nicht an.

### Und die gelbe Farbe bleibt

Das gehört dazugesagt, weil es der Befund war, gegen den 0.29.0 gebaut wurde.
Durchscheinend heißt, dass sich die Knopffarbe mit dem Boden mischt: was man
sieht, ist `ziel · Knopffarbe + (1 - ziel) · Landschaft`. Braun über glühendem
Boden ergibt gelb, über einem dunklen Torbogen bleibt es braun — derselbe Code,
zwei Farben. Der Vorgänger hat das genauso; sein `bgAlpha` steht auf 1 und Sanas
Knopfhintergrund auf 0,9, aber das sind 11 Prozent und erklärt nichts. Es ist,
was Durchsichtigkeit **tut**. Wer das nicht will, braucht eine Lage darüber —
und genau die war nicht gewollt.

### Was weg ist

| | |
|---|---|
| `Kern/Deckkraft` | `D.ARTEN`, `D.ART_VORGABE`, `D.Art()`, `D.ArtStellen()`, `D.Schleier()` und die Verzweigung in `Stellen`. `Fahren` nimmt wieder den Knopf statt eines beliebigen Rahmens. |
| `Rahmen/Knopf` | Die vierte Ebene (`+15`), `knopf.schleier`, `knopf.schleierTextur` — ein Rahmen und eine Textur je Knopf weniger. |
| `Kern/Speicher` | Die Vorgabe `deckkraft.art`. |
| `Sana.lua` | Die Unterbefehle `/sana deckkraft schleier` und `… deckkraft`; die Zeile nennt jetzt nur noch die Zahl. |

Die drei Indikatorebenen (`flaeche` +1, `mitte` +5, `ueber` +10) bleiben
unverändert — die Kopfleiste aus 0.28.0 liegt weiter auf `mitte`.

**Eine halbe Schnittstelle ist schlimmer als keine** (Regel 18). Darum ist
nichts als Stub stehengeblieben, und ein Trockenlauf hält das fest: `D.Art`,
`D.ArtStellen`, `D.ARTEN`, `D.ART_VORGABE` und `D.Schleier` müssen `nil` sein.
Wer eine davon noch fände, würde darauf bauen.

### Der alte Schlüssel wird geräumt

`Auffuellen` zieht nur **fehlende** Schlüssel nach; einen überzähligen räumt es
nicht. `deckkraft.art` stünde also für immer in der `SavedVariables` jedes
Nutzers, der 0.29.0 gefahren hat — und wäre beim nächsten Blick in die Datei
eine Lüge über den Stand des Addons. Neu in `Kern/Speicher`:

```lua
local ENTFALLEN = {
    {"deckkraft", "art"},
}
```

Die Schleife in `Wandern` räumt jeden Eintrag und ist mehrfach ausführbar, weil
ein zweiter Lauf nichts mehr findet. Jeder künftige Rückbau trägt sich hier
ein.

### Die Prüfung

**23 Gegenproben (`gegen31.py`), 21 echte und zwei Nullmutationen.** Alle 21
schlagen an, beide Nullmutationen bleiben stumm. Abschnitt 11 in
`deckkraft_dry` misst den Rückbau aus vier Richtungen, weil „der Schleier ist
weg" als bloße Abwesenheit auch wahr wäre, wenn `Rahmen/Knopf` ihn weiter
anlegte und nur niemand ihn fährt: das Feld, das Verhalten am **echten** Knopf,
die Schnittstelle, und der alte Schlüssel in der Datenbank. Dazu eine Messung
am Quelltext — sonst bezahlte jeder Heiler einen Rahmen und eine Textur je
Knopf für nichts.

**Und ein Fund in der Prüfung selbst.** Die Behauptung „die Blende lief auf dem
Knopf" war zuerst rot, ohne dass am Code etwas falsch war: Abschnitt 6 lädt drei
weitere Welten, und `Stube.Attrappe` kennt nur die **zuletzt** geladene. In der
ersten Welt griff hier noch `animWirft` aus Welt 4, `Play` warf, und der Knopf
wurde hart gesetzt. Abschnitt 11 lädt sich jetzt eine eigene, frische Welt.
Derselbe Fund wie in 0.22.0, und er kostet jedes Mal eine halbe Stunde.

In `reichweite_dry` ist die Verzweigung auf die Abblendart weg: eine
Verzweigung, deren einer Zweig nie betreten wird, ist stummer Riegel (Regel 13).

### Was nur im Spiel messbar ist

- **Ob 0,45 als Deckkraft die richtige Stärke ist.** Die Zahl bedeutet jetzt
  wieder, was sie bis 0.28.0 bedeutete — der Regler auf der Reichweiten-Seite
  ist unverändert.
- **Ob der Zielrahmen eines Mitglieds abblendet.** Unverändert offen aus
  0.29.0: dass `IsSpellInRange` auf einem zusammengesetzten Token wie
  `party1target` antwortet, steht in keiner Doku. `/sana reichweite` nennt je
  Art den gemessenen Zauber.

## 0.30.1 — Der Zielrahmen blendet jetzt wie die Ziele der Mitglieder ab

Gemeldet: „warum passt es bei den Zielen der Gruppenmitglieder von der
Einfärbung Opacity und der Frame Ziel verfärbt sich anders — warum wird hier
nicht das gleich gut funktionierende Verfahren der Mitglieder Ziele
verwendet?"

Der Abblendweg ist bei beiden derselbe — `Module/Reichweite` meldet einen
Zahlwunsch an, `Kern/Deckkraft` setzt `SetAlpha` auf dem Knopf, und ein zweites
`SetAlpha` auf einem Knopf gibt es im ganzen Addon nicht (Regel 1; nachgezählt,
alle anderen Treffer sitzen auf Texturen **innerhalb** eines Knopfes). Bis auf
**eine Zeile**, die der Zielknopf des Mitglieds hatte und die fünf Einzelrahmen
nicht:

```lua
W.Gelingt(knopf.SetIgnoreParentAlpha, knopf, true)
```

Sie steht jetzt in `Rahmen/Charakter` an derselben Stelle im Ablauf wie in
`Rahmen/Gruppenziel`: direkt nach `K.Anlegen`.

**Was sie bewirkt.** Der Elternrahmen ist hier der Halter unter `UIParent`.
Sana setzt auf keinem von beiden ein Alpha — aber `UIParent` gehört Sana nicht:
Blizzard dimmt es in Zwischensequenzen, und viele Addons tun es ebenso. Was
dort steht, multipliziert sich sonst auf den Wert, den `Kern/Deckkraft` gesetzt
hat, und der Knopf steht auf einem anderen Alpha, als der Wunsch sagt. Beim
Zielknopf des Mitglieds war genau das im Vorgänger eine Fehlerbehebung: war der
Besitzer außer Reichweite, verblasste auch das Bild seines Ziels, obwohl das
Ziel danebenstand.

`SetIgnoreParentAlpha` ist **nicht** `IsProtectedFunction`
(`SimpleFrameAPIDocumentation.lua:1361-1369`, in beiden Bäumen zeichengleich,
`SecretArguments = "AllowedWhenUntainted"`, kein `Returns`-Block) — anders als
das direkt daneben stehende `SetIgnoreParentScale` (`:1371`,
`IsProtectedFunction = true`). Kein `Returns`-Block heißt `W.Gelingt`, nicht
`W.Ruf`.

### Die Prüfung

Die Behauptung steht in `gruppenziel_dry` neben der, die sie für den Zielknopf
des Mitglieds schon machte — und sie misst **alle fünf** Einzelrahmen, nicht
nur den Zielrahmen: „der Zielrahmen hat sie" wäre auch wahr, wenn sie nur dort
stünde und beim nächsten Rahmen wieder fehlte. Dazu zwei Zeilen, die die
Schleife gegen Stummheit absichern (sie zählt, und sie prüft, dass der
Zielrahmen wirklich dabei war) — eine Schleife über eine leere Liste ist grün
und prüft nichts.

**5 Gegenproben (`gegen32.py`),** vier echte und eine Nullmutation. Alle vier
schlagen an: die Zeile entfernt, auf `false` gesetzt, auf den Halter statt den
Knopf gerichtet, und die Vorlage im Gruppenziel selbst entfernt.

### Was bleibt, wenn das nicht reicht

Dann liegt der Rest an der **Balkenfarbe**, nicht am Abblenden: Sana nimmt für
eine Einheit ohne lesbare Klassenfarbe den Rückfall `{0.2, 0.7, 0.3}`, ein
kräftiges Grün. Der Vorgänger gibt an derselben Stelle `1, 1, 1` — Weiß
(dort und `:1427`, und der Vorgänger sagt es im Kommentar
noch einmal). Grün ist die eine Farbe, deren Rot- und Grünkanal sich über
glühendem Boden angleichen; damit kippt sie bei 45 % nach Gelb, während Weiß
nur blasser wird. Ein Gruppenmitglied ist immer ein Spieler und hat darum immer
eine Klassenfarbe — das Ziel eines Spielers oft nicht. Diese Änderung ist nicht
gemacht; sie wäre eine Zeile.

## 0.31.0 — Jeder Einzelrahmen lässt sich abschalten

Gefragt war: „gibt es für jeden Frametyp eine Abschaltmöglichkeit?" Die Antwort
war nein, und zwar auf die unangenehme Art: `an` und `blizzAus` standen seit
jeher je Einzelrahmen in den Vorgaben, `Rahmen/Charakter` las sie bei jedem
Herstellen und jedem Aufbauen — und **geschrieben hat sie niemand**. Kein
Haken, kein Chatbefehl, keine Stelle in der ganzen Oberfläche.

Das ist Regel 18 von der anderen Seite: eine Schnittstelle, die etwas annimmt
und nie ruft, ist schlimmer als keine — und eine Einstellung, die alles kann
außer bedient werden, ebenso. Beides war in diesem Projekt schon einmal da
(`K.ModulAnmelden` mit seinem ungerufenen vierten Argument, 0.25.0).

### Die Schaltwege im Modul

`Rahmen/Charakter` bietet jetzt `E.An`, `E.Umschalten`, `E.BlizzAus` und
`E.BlizzUmschalten`. Dort und nicht in der Oberfläche, weil das Modul weiß, wie
seine Einstellung wirksam wird (Regel 6): der Schlüssel wird geprüft, der Wert
**ausdrücklich als `false` geschrieben und nie als `nil`** (Regel 9 —
`Auffuellen` zieht nur fehlende Schlüssel nach, ein abgeschalteter Rahmen käme
sonst beim nächsten Anmelden zurück), und die Änderung wird sofort wirksam.

`Herstellen` konnte beide Richtungen schon: anlegen, wenn der Rahmen noch nicht
existiert, und den Halter verstecken, wenn er aus ist — der Halter ist
ungeschützt, ihn zu verstecken nimmt den geschützten Knopf mit, ohne ihn
anzufassen. Dazu `K.Charakter(knopf, nil)`, also wird der Knopf auch geleert.

Beim Ausblenden von Blizzards Rahmen war der **Rückweg** schon gebaut und nur
nie erreichbar: `BlizzJetzt` nimmt bei `aus = false` den Zustandstreiber weg,
hängt den Rahmen zurück an `UIParent` und zeigt ihn. Im Kampf schiebt
`BlizzSchalten` auf — geschützte Rahmen sind dort tabu.

### Die Seite

Neu: **„Rahmen"**, direkt nach „Gruppe". Je Einzelrahmen eine Zeile mit zwei
Haken — der Rahmenname selbst, und „Blizzards Rahmen aus" — dazu die zwei
Knöpfe aus `/sana charaktere` (neu herstellen, in die Bildmitte).
`/sana charaktere seite` öffnet sie, nach demselben Muster wie
`vererbung seite` und `reichweite seite`.

**Keine Rahmenauswahl oben.** Die Seite gilt für alle fünf auf einmal; ein
Rahmenwähler, unter dem ein Haken für einen *anderen* Rahmen steht, wären zwei
Wahrheiten über dieselbe Frage (Regel 14) — dasselbe Argument wie bei
„Anordnen".

**Das Ziel des Mitglieds steht nicht darauf.** Sein Haken sitzt auf der Seite
„Gruppe", wo auch Seite und Versatz stehen; ein zweiter Haken für denselben
Wert wäre genau das, was Regel 14 verbietet. Der Hinweis unten sagt, wo er ist.

**Zwei Haken je Zeile und keine zweite Reihe.** Fünf Reihen kosten 150
Einheiten, zehn kosteten 300 — die Seite stünde dann über den 440. Gemessen,
nicht geschätzt (Regel 15): sie steht bei **294 von 440**.

Der **Gruppenrahmen** bekommt bewusst keinen Schalter: ihn abzuschalten hieße,
das Addon abzuschalten. Das war bis jetzt nie entschieden, sondern einfach
nicht da; jetzt ist es entschieden.

### Die Prüfung

Abschnitt 13 in `voll_dry` misst den Rückbau aus drei Richtungen, weil keine
davon allein reicht: den Schaltweg im Modul (beide Richtungen, `false` statt
`nil`, Halter und Charakter, ein unbekannter Schlüssel legt nichts an), den
**Rückweg** bei Blizzards Rahmen (Treiber weg, wieder an `UIParent`, gezeigt),
und die Seite selbst — ein Lauf, der nur `E.Umschalten` ruft, prüft die
Oberfläche nicht, und ein Haken, der nur in die Datenbank schreibt, zeigt im
Spiel nichts. Der erste Haken wird wirklich gedrückt, nicht nur gezählt.

Dazu drei Zeilen gegen Stummheit: ohne ein `TargetFrame` in der Welt liefe der
ganze Blizz-Teil grün durch, ohne gebauten Zielrahmen die Hälfte des ersten.
Die Zahl der Haken steht fest bei zehn — das fängt einen sechsten Rahmen ohne
Haken genauso wie einen doppelt angemeldeten.

Die Zahl der Seiten ist von zehn auf **elf** nachgezogen, und eine Zeile prüft,
dass es wirklich `rahmen` ist, die dazugekommen ist: sonst wäre die Elf auch
erreicht, wenn eine andere Seite doppelt angemeldet wäre.

**12 Gegenproben (`gegen33.py`),** elf echte und eine Nullmutation. Alle elf
schlagen an.

## 0.32.0 — Profile, mit Import und Export

Verlangt: „wir benötigen noch eine Profilfunktion mit Import und Export auch
hier kannst du im Vorgänger schauen und übernehmen."

Ein Profil umfasst **alles**, was in `SanaDB` steht. Vorgegeben ist „Standard"
— das sind die Einstellungen von vor den Profilen.

### Das Datenmodell

Aus `Profile.lua` des eigenen Vorgängers (dort wieder nach DandersFrames)
übernommen ist der **Gedanke**, nicht die Datei. Eine zweite SavedVariable:

```
SanaProfile
    inDB        Name des Profils, das GERADE in SanaDB steht
    profile     [Name] = die Einstellungen aller ANDEREN Profile
    charaktere  ["Name - Realm"] = Profilname
```

Der Kniff ist `inDB`. Das aktive Profil liegt nicht in `profile`, sondern in
`SanaDB` selbst — dort, wo der ganze Rest des Addons es ohnehin sucht.
`P.Laden` läuft **vor** `Sp.Laden` (in `Sana.lua` bei `PLAYER_LOGIN`): will
dieser Charakter ein anderes Profil, wandert `SanaDB` nach `profile` und das
gewünschte nach `SanaDB`. So steht jedes Profil genau **einmal** in der Datei,
und beim Ausloggen muss nichts getauscht werden.

Der Preis ist ein `/reload` beim Wechsel, und der ist ehrlich: Sana baut beim
Anmelden alles aus `SanaDB` auf — Vorlagen, Indikatoren, Knöpfe,
Klickbelegung. Ein Wechsel zur Laufzeit hieße, jedes dieser Stücke neu
aufzubauen, und ein geschützter Knopf lässt sich im Kampf nicht einmal
verstecken.

**Eine Kopie geht über `Sp.Auffuellen`, nie über eine Zuweisung.** Eine
Zuweisung gäbe zwei Profile, die sich *eine* Tabelle teilen — wer das eine
ändert, ändert das andere mit. Derselbe Fund wie beim Vervielfältigen der
Rahmen in 0.8.0, und die schärfste Behauptung des neuen Trockenlaufs.

### Import und Export ohne Fremdbibliothek

Der Vorgänger nimmt LibSerialize + LibDeflate. Sana trägt keine Fremdbibliothek —
und seit **Retail 11.1.5 / Forever 1.60.1** braucht es auch keine:

```
C_EncodingUtil.SerializeCBOR(wert [, optionen])
C_EncodingUtil.CompressString(text [, methode [, stufe]])
C_EncodingUtil.EncodeBase64(text [, variante])
```

und zurück `DecodeBase64` → `DecompressString` → `DeserializeCBOR`. Beide
Clients, die Sana bedient, haben es; `P.Kann()` fragt trotzdem nach **jeder**
der sechs Funktionen, denn ein Client mit `SerializeCBOR`, aber ohne
`CompressString` bliebe sonst auf halbem Weg stehen.

Drei Stellen, an denen es schiefgehen kann, und darum überall `W.Ruf`:

| | |
|---|---|
| `CompressString` trägt `MayReturnNothing` | Es kann **nichts** kommen. Ein `or` dahinter finge das nicht, ein Vergleich würde werfen. |
| `SerializeCBOR` wirft | bei einem Tabellenzyklus und ab 100 Ebenen Tiefe. `SanaDB` hat keine Zyklen, eine verdorbene Datenbank schon — und ein Fehler mitten im Anmelden ist das Unangenehmste, was ein Addon tun kann. Darum `ignoreSerializationErrors`. |
| `DeserializeCBOR` bekommt **fremden** Text | Was herauskommt, ist erst einmal gar nichts Bestimmtes: eine Zahl, ein Text, eine Tabelle ohne die erwarteten Felder. Jedes Stück wird geprüft, bevor etwas abgelegt wird. |

**Der Import schreibt nie in das aktive Profil.** Er legt immer ein neues an
und nennt den Namen zurück; zweimal dieselbe Kette gibt zwei Profile statt
einer Fehlermeldung. Wer eine fremde Kette einfügt, kann damit nichts
verlieren.

### Die Seite „Profile"

Liste, Namensfeld, drei Knöpfe (Neu, Kopie des aktiven, Löschen), darunter
Ausgeben und Übernehmen samt Kettenfeld. 290 von 440.

**Ein neuer Baustein `F.Kette`,** und er war nötig: `F.Feld` setzt
`SetMaxLetters(250)`, und eine Export-Kette ist ein Vielfaches davon — das
Feld schnitte sie stillschweigend ab. `SetMaxLetters(0)` hebt die Grenze auf,
`HighlightText()` markiert den ganzen Inhalt. Ein Addon kann die Zwischenablage
nicht beschreiben; es kann den Text nur hinlegen und markieren, Strg+C drückt
der Nutzer.

`F.Kette` ist auch das Feld für den **Namen**, und das ist ein Fund aus der
kargen Welt (`KARG=1`): `F.Feld` fällt ohne `InputBoxTemplate` auf einen Knopf
zurück, der durch *Vorschläge* schaltet — für einen Profilnamen, den es noch
nicht gibt, ist das keine Hilfe, sondern eine Sackgasse. Auf einem solchen
Client war kein Profil anzulegen.

### Die Prüfung

`Pruefung/profil_dry.lua`, zwölf Abschnitte — darunter der Tausch beim Laden
(jedes Profil genau einmal), die Kopie an der **Identität** statt am Inhalt,
sieben Sorten Müll beim Import, jede der sechs fehlenden Funktionen einzeln,
`MayReturnNothing`, ein unlesbarer eigener Name, und die Seite, auf der die
Knöpfe wirklich gedrückt werden.

**In der Attrappe neu:** ein `C_EncodingUtil`, das wirklich umkehrbar ist —
eine, die nur durchreicht, ließe jeden Rundlauf grün aussehen, ohne dass je
etwas transportiert wurde. Sie wirft, wo das Spiel wirft (Zyklus, 100 Ebenen),
und `welt.verdichtetNicht` stellt `MayReturnNothing` her. Dazu `GetRealmName`,
`SetMaxLetters`/`HighlightText` am EditBox — und `UnitName` beachtet jetzt
`identitaetGeheim`: bis hierher gab es **immer** den Namen, und damit war der
Riegel in `P.Charakter()` toter Code. Derselbe Fund wie bei `UnitClassBase` in
0.25.0, zweimal dieselbe Lücke an zwei Funktionen.

`Stube.Bausteine` sammelt die Bausteine einer Seite — dieses Muster stand in
zwei Trockenläufen abgeschrieben, und ein abgeschriebenes Muster wird beim
nächsten Nachdenken nur in *einer* Kopie gelernt (Regel 8).

**20 Gegenproben (`gegen34.py`),** neunzehn echte und eine Nullmutation. Vier
blieben zuerst stumm, und jede nannte eine fehlende Behauptung:

| | |
|---|---|
| **W03** | Der Rückfall bei unbekanntem Wunschprofil wurde *aus Standard heraus* gemessen — dort geben „zurück auf Standard" und „zurück auf das, was dasteht" dasselbe. Jetzt aus einem anderen Profil heraus. |
| **W07** | „Das aktive Profil lässt sich löschen" wurde mit Standard als aktivem gemessen, und der Standard-Riegel fing den Fall mit. Der eigene Riegel existiert für die **Begründung** — jetzt wird sie gemessen. |
| **W10** | `MayReturnNothing` nicht zu fangen scheitert erst einen Schritt später: dasselbe `nil`, andere Begründung. Jetzt wird der Grund geprüft. |
| **W13** | Alle Müll-Ketten scheiterten schon an Base64 oder am Verdichten; der Riegel um `DeserializeCBOR` war ungeprüft. Jetzt eine Kette mit heiler Hülle und Unsinn darin. |

Nach dem Nachziehen schlagen alle neunzehn an.

## 0.32.1 — Stärker packen, und markieren wie im Vorgänger

Gefragt: „das profil kann man auch packen" — und danach: „im Vorgänger hat das doch
funktioniert wie wurde es dort gelöst?"

Nachgesehen. Das Vorbild setzt in **allen sechs** Import/Export-Dateien dieselbe Zeile:

```lua
local deflateConfig = {level = 9}
```

Also die höchste Deflate-Stufe, nicht die Vorgabe. In Sanas Begriffen ist das
`Enum.CompressionLevel.OptimizeForSize`.

**Gemessen an einem echten Profil** (38 kB SavedVariables, rohes Deflate plus
Base64):

| Stufe | Kette |
|---|---|
| `Default` (bis 0.32.0) | 4168 Zeichen |
| `OptimizeForSize` | **4028 Zeichen** |
| `OptimizeForSpeed` | 5524 Zeichen |

3,4 Prozent, kein Sprung. Kostenlos ist es trotzdem: ein Export passiert einmal
auf Knopfdruck, und niemand wartet darauf.

**Die Methode steht jetzt auf beiden Seiten ausdrücklich da.** Die Doku zu
`DecompressString` nennt keinen Vorgabewert für sie und verlangt zugleich, dass
es dieselbe sein muss wie beim Verdichten. Bis 0.32.0 hing das Entpacken also
an einer Vorgabe, die nirgends zugesagt ist. `Deflate` ist ohnehin die Vorgabe
von `CompressString` — Ketten aus 0.32.0 bleiben lesbar.

Beide Werte werden **nachgeschlagen, nicht hingeschrieben** (dieselbe Haltung
wie bei `Enum.StatusBarInterpolation` im Lebensbalken): ein Client ohne diese
Aufzählung bekommt `nil`, und dann greifen die Vorgaben von `C_EncodingUtil`.
Eine hingeschriebene `2` wäre dort eine Zahl ohne Bedeutung.

### Der zweite Unterschied, und er wiegt schwerer

dort im Vorgänger:

```lua
textArea.eb:SetScript("OnEditFocusGained", function() textArea.eb:HighlightText() end)
textArea.eb:SetScript("OnMouseUp", function()
    if not isImport then textArea.eb:HighlightText() end
end)
```

Das Vorbild markiert bei **jedem** Hineinklicken neu — nicht nur einmal nach dem
Export. Das ist der Unterschied zwischen „funktioniert" und „man muss die Kette
von Hand ziehen": ein Addon kann die Zwischenablage nicht beschreiben, es kann
den Text nur markiert hinlegen, und wer einmal woanders hinklickt, verliert die
Markierung.

`F.Kette` macht das jetzt genauso, mit der Unterscheidung, die der Vorgänger über
`isImport` trifft: markiert wird nur, was **wir** hingelegt haben. Sobald der
Nutzer tippt oder einfügt (`OnTextChanged` mit `userInput`), ist es seine Kette
— ab da nicht mehr markieren, sonst löschte das nächste Zeichen alles. Ein
`SetText` aus dem Code nimmt die Markierbarkeit ebenfalls zurück, sonst wäre
jedes Auffrischen der Seite eine Markierung.

Was Sana **nicht** übernimmt: das mehrzeilige Rollfeld in einem eigenen Fenster
(`CreateScrollEditBox`). Zu lesen ist eine Kette ohnehin nicht, und eine
EditBox rollt waagerecht von selbst.

### Die Prüfung

**11 Gegenproben (`gegen35.py`),** zehn echte und eine Nullmutation. Zwei
blieben zuerst stumm und nannten je eine fehlende Behauptung: die Stufe wurde
nur an `P.Stufe()` gemessen und nicht daran, ob sie bei `CompressString`
**ankommt**; und „ein `SetText` aus dem Code markiert nicht" prüfte einen
Zustand, der schon vorher falsch war — die Behauptung prüfte sich selbst.

Die Attrappe schreibt Methode und Stufe jetzt mit. Gemessen wird, **was**
übergeben wird, nicht wie kurz die Kette wird: eine Attrappe, die gar nicht
verdichtet, kann über Längen nichts sagen.

## 0.33.0 — Gruppenvorschau von 5 bis 40

Verlangt: „vorschau optionen wie sieht eine 5er, 10, 15, 20, 25, 30, 35, 40
Gruppe aus" — ohne vierzig Leute zusammenzutrommeln.

### Sie hängt an genau einer Stelle

`G.Charaktere()` ist die eine Stelle, an der die Token-Liste entsteht; alles
andere — Anordnung, Module, Reichweite, Auren, Indikatoren — hängt daran. Die
Vorschau verlängert nur diese Liste, und damit füllt sich der Rest von selbst.

Eine Vorschau, die eigene Knöpfe baut (so macht es das Vorbild in
dort mit `previewButton`, samt `UnregisterAllEvents`
und abgeschalteten Skripten), wäre eine **zweite** Stelle, die weiß, wie ein
Gruppenknopf aussieht — und damit genau die Sorte Fehler, gegen die Regel 1
steht. Das Vorbild braucht sie, weil seine Vorschau im Optionsfenster steht; Sanas
Vorschau steht dort, wo die Gruppe steht.

### Aufgefüllt wird mit `player`, nicht mit `raid7`

Das ist der Kern und der einzige Trick dabei. `raid7` gibt es außerhalb eines
Schlachtzugs **nicht** — ein Knopf darauf trägt `RegisterUnitWatch`, und der
versteckt ihn. Man sähe vierzig unsichtbare Knöpfe.

`player` gibt es immer: jedes Modul liefert echte Werte, der Knopf ist wirklich
sichtbar, und was dasteht, ist genau das Bild, das später im Schlachtzug steht
— samt Indikatoren, Aurenplätzen und Abblenden. Die echten Mitglieder stehen
vorn und bleiben sie selbst; aufgefüllt wird nur der Rest.

**Erst sortieren, dann auffüllen.** Umgekehrt landeten die Platzhalter zwischen
den echten Mitgliedern: die Rollensortierung liest für jeden von ihnen
`UnitGroupRolesAssigned("player")` und würfe alle in denselben Korb.

### Sie wird nicht gespeichert

Eine Vorschau ist ein Zustand und keine Einstellung — dasselbe wie beim
Verschiebegriff. Wer sich neu anmeldet, soll seine Gruppe sehen und nicht
vierzig Kopien von sich selbst, die er erst wieder abschalten muss. Ein
Trockenlauf durchsucht `SanaDB` vier Ebenen tief danach.

### Die Auswahl steht auf „Anordnen", nicht auf „Gruppe"

Zwei Gründe, beide gemessen: die Seite „Gruppe" steht bei 420 von 440, eine
Auswahl kostet 30 — sie passt dort nicht (Regel 15). Und sie gehört hierher:
wer Rahmen legt und Maße stellt, will sehen, wie der Block aussieht, wenn er
voll ist. „Anordnen" steht jetzt bei 424.

Die Stufe ist eine **Anzahl und kein Aufzählungswert**: wer 13 stellt, bekommt
13. Über 40 wird geklemmt, 0 und alles Unlesbare schaltet aus.

### Die Prüfung

Neuer Abschnitt in `rollen_dry` — dort, wo `G.Charaktere` ohnehin das Thema
ist. Gemessen wird der **Token** der Platzhalter und nicht nur die Länge der
Liste, dazu dass jeder Knopf wirklich belegt ist (eine längere Liste allein
hieße nichts, wenn `G.Aufbauen` sie nicht zuwiese), und die Auswahl auf der
Seite wird wirklich bedient.

**9 Gegenproben (`gegen36.py`),** acht echte und eine Nullmutation. Eine blieb
zuerst stumm: „erst auffüllen, dann sortieren" wurde mit **ausgeschalteter**
Rollensortierung gemessen — dann gibt `NachRollen` die Liste unverändert
zurück, und beide Reihenfolgen sind dieselbe. Jetzt mit eingeschalteter
Sortierung und drei verschiedenen Rollen, in einem eigenen Block am Ende, weil
er die Welt umstellt.

---

## 0.34.0 — Die Seitenleiste wird kürzer: Laschen in „Aussehen"

Verlangt war, die Oberfläche zu straffen: „der Menüpunkt *Glanz und Schatten*
gehört als Kategorie in Aussehen, ebenfalls Ressourcen". Die Leiste war auf
**zwölf** Zeilen gewachsen, und drei davon stellten dasselbe — wie ein Knopf
aussieht. Jetzt sind es **zehn**, und „Aussehen" hat drei Laschen: *Fläche und
Rand*, *Schatten und Glanz*, *Ressourcen*.

### Laschen melden sich an, sie werden nicht aufgezählt

`F.Lasche(seite, schlüssel, text, aufbauen)` — dieselbe Form wie `F.Seite`.
`Oberflaeche/Modulseiten.lua` meldet seine Ressourcen-Lasche selbst an, und
`Oberflaeche/Fenster.lua` weiß nichts von ihr. Sonst hinge die Reihenfolge an
zwei Dateien; so ist sie die Ladereihenfolge der TOC, an einer Stelle
nachzulesen.

Die gewählte Lasche ist ein **Zustand und keine Einstellung** — wie die
Gruppenvorschau und der Verschiebegriff. Wer das Fenster öffnet, sieht die
erste.

### Die Fächer liegen übereinander, nicht untereinander

Ein Rahmen lässt sich in WoW nicht wegwerfen. Getauscht wird darum nichts: alle
Laschen werden **einmal** gebaut und danach nur gezeigt und versteckt —
dasselbe Verfahren, das der Designer mit seinen Reihen fährt. Ein Neubau bei
jedem Umschalten häufte Rahmen an.

Einhängen schreibt die Y-Marke des Stapels fort, also wird sie vor jedem Fach
zurückgesetzt. Drei Zeilen, und sie brauchen keinen neuen Baustein.

**Die Fachhöhe kommt aus dem Stapelstand, nicht aus einer Rechnung.** Die erste
Fassung rechnete „nutzbare Höhe minus Laschenreihe" und übersah damit, was die
Seite *vor* der Leiste noch hinstellt — die Rahmenauswahl. Die Seite stand
damit bei **482 von 440**. Jetzt `F.NutzHoehe() + y - STUFE`, und sie steht bei
432 (Regel 15: messen, nicht abschreiben).

Der Inhalt steht **immer** in einem Rollfach. Die Laschenreihe kostet 32 der
440; „Aussehen" stand bei 414 und „Ressourcen" bei 429, beide wären über die
Kante gelaufen. Ein Rollfach nimmt der Frage jede Schärfe — auch für jede
Lasche, die später dazukommt.

### Die Rahmenauswahl steht einmal, nicht dreimal

Beim Umbau stand sie zuerst noch in jeder Lasche: **zwei gleiche
Auswahllisten übereinander** auf derselben Seite. Jetzt steht sie oben auf der
Seite, über der Laschenreihe, und gilt für alle drei. Das sind 32 Einheiten je
Lasche und eine Frage, die nicht mehr zweimal gestellt wird.

### Das Fenster ist breiter — 680 statt 596

„Das Fenster kann ruhig breiter werden." Die Obergrenze ist **gemessen** und
nicht geschätzt: neben dem Fenster muss die schwebende Vorschau des Designers
Platz haben. Auf 2560×1440 (virtuell 1365,33 × 768) bleibt je Seite
`(1365,33 − Breite) / 2`, und der Vorschaukasten braucht bei Lupe 2 rund 224.
Daraus folgt `Breite ≤ 917`, also `INHALT_BREITE ≤ 696`. Mit 760 lag die
Vorschau mitten auf dem Fenster — `lupe_dry` hat es gefangen. Gewählt sind
**680**; Full HD bleibt unberührt.

Dazu weicht die Vorschau jetzt nach links aus, wenn rechts kein Platz ist, und
ihr Kasten wird am Anker **gemessen** statt gerechnet.

### Was das Addon in der Welt hinterlässt: genau zwei Namen

Eine Gegenprobe blieb zuerst stumm — die fehlende Vorwärtsdeklaration von
`Zeigen`. Sie tat nichts Sichtbares, weil die Zuweisung dann eine **globale**
anlegt, und die ist zur Laufzeit da. In WoW ist der globale Namensraum geteilt:
ein Addon, das dort `Zeigen` ablegt, kollidiert still mit jedem anderen, das
denselben Namen vergibt, und was dann geschieht, hängt an der
Ladereihenfolge — der unangenehmste Fehler, den es gibt, weil er beim Nutzer
auftritt und bei uns nie.

`gerippe_dry` misst darum jetzt die **Umgebung**: was nach dem Laden darin steht
und vorher nicht, hat das Addon angelegt. Erlaubt sind zwei Namen — `Sana`
(die Addon-Tabelle) und `SLASH_SANA1` (den liest Blizzard aus dem globalen
Raum, er muss dort stehen). Verglichen wird gegen eine **frische** Attrappe und
nicht gegen eine abgeschriebene Liste, die beim nächsten API-Zuwachs falsch
wäre.

### Die Prüfung

`modulseiten_dry` und `vererbung_dry` gehen den Weg, den ein Klick nimmt —
Seite öffnen, Lasche wählen — und zählen danach **im Fach**. Auf der ganzen
Seite liegen auch die Bausteine der Nachbarlaschen: beim ersten Versuch waren
„15 von 21 Bausteinen gesperrt", und das zu Recht — nur zählte die Probe Äpfel
und Birnen. Dieselbe Falle wie die Haken-Suche beim Bau.

`voll_dry` behauptet neu, dass **genau ein** Fach sichtbar ist: frisch gebaut,
nach jedem Umschalten, und auch nachdem ein unbekannter Laschenname abgelehnt
wurde. Ohne diese Zeilen bliebe still, wenn alle drei Fächer offen stünden —
die Höhenmessung sieht Sichtbarkeit nicht.

Zwei Behauptungen wurden **weicher statt strenger**, weil sie an der falschen
Sache maßen: die Höhe einer Lasche darf ihr Fach überschreiten (dafür rollt
es), und die Zahl der von der Sperre ausgenommenen Bausteine hängt am Client —
mit Blizzards Vorlagen sind die Laschen Reiter, ohne sie ein Durchschaltknopf.
Statt einer Zahl werden jetzt beide Ausnahmen **genannt**: Rahmenauswahl und
Laschenreihe gehören zur Navigation, nicht zur Einstellung. Dafür trägt
`F.Laschen` einen Merker `laschenreihe`, der auf beiden Wegen steht.

Die Seite „Schatten und Glanz" war der Gegenstand der Probe „eine frisch
gebaute geerbte Seite ist sofort gesperrt". Da sie jetzt mit der Seite
mitgebaut wird, ist sie dort nicht mehr frisch — die Probe steht jetzt auf
„Aggro", und dass die noch nicht gebaut ist, behauptet sie in ihrer ersten
Zeile.

**16 Gegenproben (`gegen37.py`),** fünfzehn echte und eine Nullmutation. Vier
blieben zuerst stumm und haben die vier Ergänzungen oben veranlasst.

---

## 0.35.0 — Ein Aussehen für alle Bedienelemente

„Der Mischmasch aus roten und grünen Buttons muss weg, ich finde das Design im
Vorgänger angenehmer, das können wir verwenden, da wir das selbst entwickelt haben."

Das Fenster bestand aus zwei Formensprachen: goldgerahmte
`UIPanelButtonTemplate`-Knöpfe neben den flachen grauen Kästen der neuen
Einstellungsoberfläche. Jetzt sind **alle** Bedienelemente aus denselben zwei
Dingen gebaut — einer flachen Fläche mit einem Bildpunkt Rand, und einer
einzigen Buntfarbe.

### Was dabei an Code wegfällt

Das ist der eigentliche Gewinn. Ein Element, das keine Vorlage braucht, braucht
auch keinen Rückfall:

| | bis 0.34.0 | jetzt |
|---|---|---|
| Knopf | `UIPanelButtonTemplate` + Rückfall | ein Weg |
| Haken | flacher, goldener, `[x]`-Knopf | ein Weg |
| Regler | `MinimalSliderWithSteppers` + Knopfpaar | ein Weg |
| Auswahlliste | zwei Vorlagen + Durchschaltknopf | ein Weg (+ Notnagel) |
| Eingabefeld | `InputBoxTemplate` + Durchschaltknopf | ein Weg |
| Laschen | `TabSystemTemplate` + Durchschaltknopf | ein Weg |
| Farbfeld | `ColorSwatchTemplate` + eigene Fläche | ein Weg |

Der **karge Client** ist damit kein Sonderfall mehr, sondern derselbe Fall. Die
Verzweigungen nach `KARG` in `minimap_dry` und `designer_dry` sind ersatzlos
verschwunden, Abschnitt 14b von `designer_dry` ganz — er prüfte den Rückfall
einer Vorlage, die es nicht mehr gibt, und wäre von da an grün geblieben, was
auch geschieht (Regel 13).

Übrig bleiben zwei Vorlagen, und beide sind **Mechanik, kein Aussehen**:
`WowScrollBox` und `MinimalScrollBar` für die Rollfächer.

### `Oberflaeche/Stil.lua`

Die Farbtafel ist die des eigenen Vorgängers — Fläche `0.133/0.149/0.180`, Rand
`0.204/0.224/0.267`, Hover eine Spur heller. Sie hat sich dort bewährt, und
zwei verschiedene Grautöne für dieselbe Sache wären nur Geschmack.

**Die runden Ecken kommen aus `Kern/Aussehen.lua`,** nicht aus einem zweiten
Apparat. `A.Rundrahmen` konnte das schon für die Gruppenknöpfe, samt Rückfall
auf eckig, wo der Client keine Masken kann.

**Die Akzentfarbe ist die Klassenfarbe.** Sie ist schon da, sie ist je
Charakter verschieden, und sie ist genau die Farbe, die der Spieler ohnehin mit
sich verbindet. Eine Einstellung dafür wäre eine Frage, die niemand gestellt
hat. Sie sitzt überall da, wo es heißt *das hier gilt*: der angehakte Kasten,
der gefüllte Teil des Reglers, der Rand des Feldes unter der Maus und im Fokus,
die offene Lasche.

Priester sind weiß, Magier hellblau — als Fläche unter Text ist das grell. Der
Vorgänger fängt den Priester mit einem Namensvergleich ab; hier wird stattdessen die
**Helligkeit** gemessen und darüber gedämpft. Das ist der Grund, und es deckt
jede helle Klasse ab, auch eine, die es noch nicht gibt.

### Zwei Zeichen mehr in `Media/Rund`

`Haken.tga` und `Pfeil.tga`, aus dem vorhandenen Erzeuger. Er hat dafür einen
Linienzug bekommen, der als **Abstandsfeld** gerechnet wird — runde Enden und
runde Ecken fallen damit ab, während ein Linienzug Segment für Segment an jeder
Ecke eine Kerbe ließe. Beide sind weiß und werden in Lua eingefärbt; mit festen
Farben bräuchte es vier Dateien statt zwei.

### Die Auswahlliste: eigener Knopf, Blizzards Menü

Den geschlossenen Knopf baut Sana selbst, das Menü dahinter bleibt Blizzards —
dort stecken Auswahlpunkte, Überschriften, Trenner, Symbole, gesperrte
Einträge, Tastatur und Gamepad. Geöffnet wird über
`MenuUtil.CreateContextMenu(besitzer, erzeuger)`
(`Blizzard_Menu/MenuUtil.lua:151`, in beiden Quellbäumen zeichengleich); der
Erzeuger hat **dieselbe Signatur** wie der von `SetupMenu` und ist darum genau
dieselbe Funktion wie vorher.

Damit fallen `SetDefaultText`, `Update()` und `GenerateMenu()` weg — der ganze
Tanz darum, Blizzards Knopftext aus der Auswahl des Menüs nachzuziehen. Es war
der Weg, auf dem oben „Symbol | Rolle" stehenblieb, während links längst etwas
anderes gewählt war.

**Was es kostet:** das Menü erscheint am Mauszeiger statt angeheftet unter dem
Feld. Da man zum Aufklappen ohnehin auf dem Feld steht, ist das derselbe Ort.

### Zwei Fehler, die dabei aufgefallen sind

**`rand = (optionen.rand == false) and false or Kopie(...)`** in
`Kern/Aussehen.lua` — in Lua gibt das **immer** den zweiten Zweig, weil `false`
die Und-Kette nicht übersteht. Ein randloser Rundrahmen war also nie randlos.
Gemerkt hat es bis jetzt niemand, weil kein einziger Aufrufer `false` übergab;
der Zweig war toter Code. Der erste randlose Rundrahmen in `Oberflaeche/Stil.lua`
hat ihn gefunden.

**`Slider:SetValue` löste in der Attrappe kein `OnValueChanged` aus.** Belegt
ist das Gegenteil: Blizzards eigener `MinimalSliderWithSteppersMixin` setzt in
`:Init` den Wert mit `self.Slider:SetValue(value)` (`MinimalSlider.lua:129`)
und hat das Skript zwölf Zeilen tiefer registriert (`:141`) — genau daraus
macht er sein Ereignis. Ohne diese Zeilen wäre ein Regler ohne Vorlage in jeder
Prüfung stumm gewesen.

### Was das Addon in der Welt hinterlässt

Die Messung aus 0.34.0 ist schärfer geworden, in zwei Richtungen.

**Sie misst jetzt auch nach dem Bauen der Seiten.** Eine Zuweisung innerhalb
einer Funktion läuft erst, wenn die Funktion läuft — eine vergessene
Vorwärtsdeklaration in einem Baustein entsteht also nicht beim Laden. Genau so
eine Lücke hatte dieser Umbau: `Zeigen` in der neuen Auswahlliste, und die
Messung beim Laden blieb stumm. (Es ist das **vierte** Mal, dass diese Falle
zuschlägt — nach `D.VorschauEbenen`, `D.ArtStellen` und `Zeigen` in
`F.Laschenseite`.)

**Und die Regel ist jetzt ein Präfix statt einer Liste:** ein globaler Name muss
mit dem Addon-Namen anfangen. Das deckt die Schriftobjekte ab (`CreateFont`
meldet seinen Namen global an, anders referenziert WoW kein Schriftobjekt) und
alles, was später dazukommt — ein verrutschtes `Zeigen` trägt das Präfix nicht.
Die eine Ausnahme bleibt `SLASH_SANA1`, und keine beliebige: Blizzard liest
diesen Namen aus dem globalen Raum.

### Die Prüfung

Zwei neue Läufe. **`stil_dry`** belegt das Instrument, bevor damit gemessen
wird: die Farbtafel ist vollständig und hat keine unbenannten Einträge, die
Akzentfarbe ist die Klassenfarbe und wird gedämpft, wenn sie zu hell ist, eine
geheime Identität gibt die Vorgabe statt eines Fehlers, und die flache Fläche
geht wirklich über `A.Rundrahmen`. **`bedienteile_dry`** behauptet für jedes
Element einzeln: keine Blizzard-Vorlage, die Farben **aus der Tafel** statt
abgeschrieben, die Maus färbt wirklich um (in beide Richtungen), und die
Akzentfarbe sitzt an der Stelle, die sie meint. Gemessen in beiden Welten — die
Zahlen müssen gleich sein, das ist der ganze Punkt des Umbaus.

**23 Gegenproben (`gegen38.py`),** 22 echte und eine Nullmutation. Drei blieben
zuerst stumm:

* Die erste Mutation war **untauglich, nicht die Prüfung**: ein anderer
  Grundton in der Tafel ändert alles mit, weil die Läufe gegen die Tafel messen
  — und genau das sollen sie. Gemessen wird jetzt ein Knopf, der seine Farbe
  abschreibt, statt sie zu holen.
* Der Riegel im Regler schien überflüssig, weil beim Auffrischen schon der
  Rückkopplungsriegel greift. Er trägt aber einen anderen Fall: beim **Bauen**
  bekommt der Regler seinen Anfangswert mit `SetValue`, und dort steht kein
  Riegel — jeder Seitenaufbau schriebe jeden Reglerwert einmal zurück. Auf
  einem geerbten Rahmen bräche das die Vererbung allein durch das Öffnen der
  Seite.
* Die fehlende Vorwärtsdeklaration — siehe oben.

---

## 0.36.0 — Flucht, Breite, und eine Tabelle statt Blätterei

Fünf Meldungen aus dem Spiel, alle am selben Tag: der Designer nutzt das
Fenster nicht, drei Knöpfe stehen nicht in einer Flucht, die Klickseite
verschwendet Platz und blättert statt zu rollen, die Profilknöpfe heißen nicht,
wonach man sucht, und es fehlen Umlaute.

### Die senkrechte Flucht

Ein beschriftetes Feld fing bei 45 % der Breite an, ein Spaltenfach bei der
Hälfte. Auf „Anordnen" standen damit die beiden Knöpfe bei x = 355 und die
Auswahl darunter bei 307. **Gemessen, nicht geschätzt:** die 48 Unterschied
sind genau `(680 + 10) / 2 − 0,45 · 680`.

Jetzt rechnet ein `MarkenVersatz` für alle drei Bausteine dasselbe wie
`F.Spalten` für sein zweites Fach. Dazu fiel die 6-Einheiten-Zugabe vor dem
Eingabefeld weg — das waren die Ränder, die `InputBoxTemplate` links **neben**
das Feld legte, und die Vorlage ist seit 0.35.0 weg.

### Spaltenfächer: ungleich breit, und ohne eigenen Rand

Zwei Änderungen an `F.Spalten`, und die zweite war die eigentliche
Verschwendung:

**Gewichte.** `F.Spalten(eltern, {3, 3, 3, 7, 3, 3})` gibt sechs Fächer, von
denen das vierte mehr als das Doppelte trägt. Vorher gab es nur gleich breite,
und in der Spalte mit dem Zaubernamen stand „Blit…". Gewichte und nicht
Breiten: eine Breite müsste jeder Aufrufer gegen seinen Elternteil rechnen, und
genau solche nachgerechneten Zahlen sind beim Fensterwechsel aus dem Ruder
gelaufen.

**Kein Innenrand im Fach.** `Nutzbreite` zog auch in einem Spaltenfach zweimal
`EINZUG` ab — bei sechs Spalten **120 verschenkte Einheiten**, ein Fünftel der
Breite. Ein Fach braucht keinen eigenen Rand: es liegt in einer Reihe, und die
hat ihren vom Elternteil. Die Seite behält ihren, und ein Lauf hält beides
fest.

### Der Designer rechnet wieder

`206 + 10 + 360 = 576` stand dort als feste Zahl — die Inhaltsbreite 596 minus
zweimal Einzug. Als das Fenster in 0.34.0 auf 680 wuchs, blieben rechts 84
Einheiten leer, während die Beschriftungen abgeschnitten wurden. Jetzt wächst
die rechte Spalte mit `F.INHALT_BREITE` mit; `designer_dry` misst, dass beide
Spalten die Seite ausfüllen.

Der Zuwachs geht ganz nach rechts: die Namensliste links ist eine Spalte kurzer
Wörter, die von mehr Breite nichts hat.

### Klickzauber: eine Tabelle, die rollt

Bis jetzt fünf feste Plätze und ein Knopf „weiter (2/3)". Beides hing an
derselben Ursache: die Seite rollte nicht, also musste die Zahl der Plätze fest
sein, damit die Höhe messbar blieb.

Jetzt stehen die Plätze in einem **Rollfach**, und es werden so viele, wie
gebraucht werden — acht beim Aufbau, nachgelegt wenn die Belegung wächst. Jeder
wird genau einmal gebaut; tote Rahmen entstehen keine. Der Blätterknopf ist
ersatzlos weg, und mit ihm der Versatz, das Klemmen und die Falle, dass eine
angelegte Zeile unerreichbar war.

Dazu eine **Kopfzeile** — bis 0.35.0 sagte nichts, was die drei Auswahlen
bedeuten; man musste es aus dem Wertehinweis darunter erschließen. Sie steht
außerhalb des Rollfachs: eine Kopfzeile, die mitrollt, ist keine.

Die Wertspalte misst damit 181 statt 85, die übrigen 77 statt 60.

### Export und Import heißen jetzt so

„Aktives ausgeben" und „Kette übernehmen" beschrieben, was der Knopf **tut**;
gesucht hat der Nutzer aber das Wort, das er aus jedem anderen Programm kennt.
Ein Knopf, den man erst lesen muss, um ihn zu finden, ist der falsche Knopf.

Dazu ein Lauf von `Werkzeug-umlaute.py` über den ganzen Baum — die Profilseite
kam in 0.32.0 dazu und war nie durchgelassen worden. „Profil waehlen",
„Loeschen", „Einstellungssaetze", „blaue Flaechen", „wie gross sie alle sind":
alle jetzt mit Umlaut, in der Oberfläche wie in den Kommentaren.

### Die Prüfung

`bedienteile_dry` behauptet neu die Flucht (gemessen an den **Ankern**, nicht
an nachgerechneten Zahlen) und beide Eigenschaften der Spaltenfächer, mit
Gegenprobe in beide Richtungen: eine Auswahl **ohne** Beschriftung fängt links
an, und eine Seite behält ihren Rand. `designer_dry` misst die Spaltensumme
gegen `F.INHALT_BREITE`. `voll_dry` zählt jetzt zwölf Plätze für zwölf Zeilen
statt fünf und eine Blätterrechnung.

Zwei Abschnitte, die nur noch die Blätterung prüften, sind umgeschrieben statt
gelöscht: die Frage dahinter — *trifft der Platz die Zeile, auf die er zeigt?* —
ist dieselbe geblieben und wird jetzt am **nachgelegten zehnten** Platz
gestellt. Ein nachgelegter Platz, der auf die falsche Zeile zeigt, wäre der
schlimmere Fehler.

**12 Gegenproben (`gegen39.py`),** elf echte und eine Nullmutation.

---

## 0.37.0 — Die Seitenleiste fängt dort an, wo der Inhalt anfängt

„Die linke Navigation ist zu hoch." Sie hing zehn Einheiten unter dem Titelband
und begann damit **über** dem Inhalt rechts: der erste Eintrag stand auf der
Höhe der Seitenüberschrift, der zweite neben ihrer Beschreibung.

Jetzt liegt ihre Oberkante auf einer Linie mit dem Inhaltskasten. Überschrift
und Beschreibung stehen oben für sich, darunter Navigation und Inhalt
nebeneinander.

**Verankert am unteren Rand der Kopfzeile** und nicht an einem gerechneten
`-(TITELBAND + KOPF_SEITE)`: die Kopfzeile wächst für eine lange Beschreibung
(`KopfNachmessen`), und mit diesem Anker rückt die Leiste mit. Dieselbe Lösung
wie bei `inhaltsFach`, und aus demselben Grund — eine gerechnete Zahl wäre die
nächste, die auseinanderläuft.

### Die Prüfung

Die Messung gegen das Titelband löst jetzt die **Ankerkette** auf. Vorher las
sie den rohen Versatz; der ist seit dieser Fassung 0, weil die Leiste an der
Kopfzeile hängt statt am Fenster — die alte Messung hätte Alarm geschlagen,
obwohl die Leiste um die ganze Kopfhöhe tiefer liegt.

Dazu zwei neue Behauptungen: die Leiste fängt auf derselben Höhe an wie das
Inhaltsfach (gemessen gegeneinander, nicht gegen eine Zahl), und sie trägt alle
Seiten — tiefer heißt kürzer, und eine Leiste, aus der die letzte Zeile unten
herausfällt, wäre schlimmer als eine, die zu hoch anfängt.

**Und das Instrument dazu belegt:** die Platzrechnung nimmt an, dass die Leiste
bis zum Fensterboden reicht. Eine Gegenprobe, die ihr eine feste Höhe gab, lief
zuerst grün durch — die Rechnung war frei erfunden. Jetzt wird der untere Anker
erst geprüft und dann gerechnet.

**5 Gegenproben (`gegen40.py`),** vier echte und eine Nullmutation.

---

## 0.38.0 — Klickprofile: die Tasten gehören dem Charakter

„Wir brauchen charakterbasierte Klickzauberprofile."

Bis 0.37.0 stand die Belegung unter `SanaDB["rahmen"][<rahmen>]["klick"]["liste"]`
— also mitten im Einstellungsprofil. Zwei Charaktere mit demselben Aussehen
brauchten darum **zwei vollständige Profile**, nur weil der eine Erneuerung auf
die mittlere Maustaste legt und der andere Nachwachsen. Und jeder Wechsel
kostete ein `/reload`.

Jetzt ist die Klickbelegung eine Sache für sich: mehrere benannte Profile,
accountweit gespeichert, **eine Wahl je Charakter** — und der Wechsel wirkt
**sofort**.

### Erst nachgesehen, ob der Client das schon kann

Er kann es fast. `C_ClickBindings` hat einen Profilbegriff — `GetProfileInfo`,
`SetProfileByInfo`, `ResetCurrentProfile` (`ClickBindingsDocumentation.lua`, in
beiden Quellbäumen gleich), und Blizzards eigene Oberfläche liest ihn neu,
sobald die Spezialisierung wechselt (`Blizzard_ClickBindingUI.lua:625`).

Nur: es gibt dort **genau ein** Profil — „das aktuelle". Die API kann es lesen,
setzen und zurücksetzen, aber nicht benennen, nicht auflisten und keine zweite
Belegung daneben halten. Verlangt waren mehrere **benannte** Belegungen mit
einer Wahl je Charakter; dafür trägt der Client nichts. Dazu kommt, dass Sana
gar nicht über `C_ClickBindings` wirkt, sondern über eigene Attribute am eigenen
Knopf. Also eigener Speicher — aber die **Form** ist die des Clients: eine Wahl
je Charakter.

### Eine geteilte Tabelle, keine Kopie

Gespeichert wird im schon vorhandenen `SanaProfile` (accountweit), unter einem
eigenen Schlüssel:

```
SanaProfile.klick = {
    profile    = { [Name] = { [rahmen] = <die klick-Tabelle> } },
    charaktere = { ["Name - Realm"] = Name },
    aktiv      = <Name>,
}
```

Und die Tabelle des aktiven Profils ist **dieselbe** wie die in `SanaDB` — nicht
eine gleiche:

```
SanaProfile.klick.profile[aktiv][rahmen] == SanaDB.rahmen[rahmen].klick
```

Darum muss nichts abgeglichen werden: jedes `Sp.Setzen`, jedes `Z.Hinzufuegen`,
jedes `Z.Uebernehmen` schreibt in **eine** Tabelle, und die liegt in beiden
Sichten. Ein Abgleich wäre die zweite Wahrheit (Regel 11) — und zwar die, die
man erst Wochen später bemerkt.

Beim Speichern zerfällt die Teilung, und das ist in Ordnung: WoW schreibt jede
SavedVariable für sich und damit den Inhalt zweimal. Nach dem Anmelden stehen
zwei **inhaltsgleiche** Tabellen da, und `Kl.Laden` legt die Teilung wieder an.

### Die Wanderung

Beim ersten Anmelden nach diesem Umbau gibt es noch kein Klickprofil. Dann wird
die Belegung, die in `SanaDB` steht, zum Profil **Standard** — durch Übernahme
der Tabellen selbst, nicht durch Kopie. Der Nutzer merkt vom Umbau nichts, und
niemand verliert eine Zeile.

### Wer gewinnt, wenn sich beide Profilarten widersprechen

Das Klickprofil. Ein Einstellungsprofil trägt in seinen Rahmenabschnitten weiter
einen `klick`-Teil — es ist ja dieselbe Datenbank —, aber beim Anmelden legt
`Kl.Laden` die Tabellen des Klickprofils darüber. **Wer ein fremdes
Einstellungsprofil einfügt, bekommt dessen Aussehen und behält die eigenen
Tasten.** Das ist Absicht: eine Tastenbelegung ist Muskelgedächtnis, und sie
still gegen eine fremde zu tauschen wäre das Unfreundlichste, was ein Import tun
kann. Beide Laschen sagen es in einem Satz.

### Der Wechsel braucht kein `/reload`

Anders als beim Einstellungsprofil, und das ist kein Versehen, sondern der
Unterschied der beiden Aufgaben: ein Einstellungssatz ändert **gebaute** Dinge —
Vorlagen, Indikatoren, Knopfmaße. Eine Klickbelegung ist nichts als eine Handvoll
Attribute am fertigen Knopf, und die setzt `Z.AlleAnwenden` neu — im Kampf
aufgeschoben, wie jedes Attribut in Sana.

### Die Oberfläche: zwei Laschen, keine elfte Seite

Die Seite **Profile** trägt jetzt zwei Laschen: *Einstellungen* (was bisher
dastand) und *Klickzauber* (die neuen Profile). Eine eigene Seite in der Leiste
wäre der Weg zurück zu den zwölf Seiten, die 0.34.0 gerade auf zehn gebracht
hat; untereinander auf **einer** Seite gingen sie nicht, denn 440 Einheiten
tragen die beiden Abschnitte nicht.

Die Klickseite nennt das aktive Profil in ihrer Überschrift — `Belegung — 4
Zeilen [Heiler]`. Ohne diesen Zusatz bearbeitete man eine Tabelle, ohne zu
sehen, **welche**, und das ist genau die Verwechslung, die eine zweite
Profilart mitbringt.

**Der Hinweis darunter blieb, wie er war — gemessen.** Er stand bei 57 Zeichen
und damit auf einer Zeile; der Satz „welches Profil gilt und wo man es wählt"
machte drei daraus und die Seite 460 hoch von 440. Der Höhenlauf hat es
gefangen. Er steht jetzt da, wo in diesem Projekt der Rest immer steht: in
`/sana klick`.

Dazu `/sana klickprofil` für den Bericht und `/sana klickprofil <Name>` zum
Wechseln von der Kommandozeile — der Wechsel wirkt sofort, also darf er dort
stehen.

### Die Prüfung

`klickprofil_dry.lua`, elf Abschnitte. Die schärfste Behauptung: ein Wechsel
ändert die **Attribute am Knopf**, und zwar sofort — gemessen an
`knopf:GetAttribute("type1")` und nicht daran, dass eine andere Tabelle in
`SanaDB` hängt. Die zweitschärfste: die Teilung, gemessen an der **Identität**
aller sechs Rahmen *und* an der Wirkung — eine Zeile, die über den gewöhnlichen
Weg dazukommt, muss im Profil stehen. Davor steht der Instrumentbeleg: bei einem
**anderen** Profil müssen die Tabellen verschieden sein, sonst prüft die
Identitätsfrage nichts.

**Und die Reihenfolge des Anmeldens wird gemessen, nicht abgeschrieben.** Alle
Abschnitte bis 9 rufen die drei `Laden`-Funktionen selbst — sie prüfen damit die
Reihenfolge, die der *Trockenlauf* wählt, nicht die, die `Sana.lua` wählt.
Abschnitt 10 feuert darum `PLAYER_LOGIN`.

Nur: **Abschnitt 10 war zuerst zu schwach, und die Gegenprobe hat es gezeigt.**
Die Mutation „`Kl.Laden` nach `Sp.Laden`" blieb stumm, weil bei einer frischen
oder wandernden Datenbank beide Reihenfolgen dasselbe ergeben — läuft `Sp.Laden`
zuerst, füllt es `SanaDB`s eigene Tabellen, und die Wanderung nimmt danach eben
diese. Sichtbar wird der Unterschied erst bei einem Profil, das **nicht**
Standard ist und dessen Tabelle für einen Rahmen leer ist: in der richtigen
Reihenfolge füllt `Sp.Laden` die eingehängte leere Tabelle, in der falschen
füllt es die, die gleich weggeworfen wird — und ein Klick auf diesen Rahmen täte
dann nichts. Abschnitt 10b stellt genau diesen Fall.

**Und der Zähler der Gegenproben war selbst zu schwach:** er zählte nur
`FEHLER`-Zeilen. Die erste Mutation brachte einen Lauf zum **Werfen**, und das
wäre als „stumm" durchgegangen. Jetzt zählt er beides — und der Trockenlauf
greift seine Zeilenzahlen über einen Helfer ab, der nie wirft: ein abgebrochener
Lauf verschweigt alles, was danach noch gemessen würde.

**12 Gegenproben (`gegen41.py`),** elf echte und eine Nullmutation.

---

## 0.39.0 — Die Dispels sehen, ohne auf einen Schlachtzug zu warten

„Die Dispels sind unklar zu konfigurieren, ich würde das gern mit einer
Testfunktion sehen." Auf die Rückfrage nach dem Grund kamen alle vier zurück:
man findet sie nicht, sechs Haken ohne Bild, die Wirkung ist unsichtbar, und
das Zusammenspiel der Farben ist unklar. Diese Fassung beantwortet alle vier.

### Erst nachgesehen, ob der Client das schon kann

Fast. Der Client hat eine eingebaute **Aurenattrappe**:

```
C_UnitAuras.SwitchAuraDataProvider()   -- ohne Argumente, öffentlich
C_UnitAuras.ResetAuraDataProvider()
```

(`UnitAuraDocumentation.lua:551` und `:588`). Der Client feuert daraufhin
`AURA_DATA_PROVIDER_SWITCH` mit `useRealDataProvider = false`; `AuraUtil` hängt
dann `GetEditModeAuraDataProvider()` ein (`AuraUtil.lua:654-663`), und jeder
Aurenbehälter mit `SetEditModePreviewEnabled(true)` liest neu
(`Blizzard_ManagedAuraContainer.lua:124-125`). Genau so zeigt Blizzards
Bearbeitungsmodus seine Auren. Die Attrappe selbst
(`Blizzard_FrameXMLUtil/EditModeAuraDataProvider.lua`, in beiden Quellbäumen
zeichengleich — md5 `5732e646…`) trägt fertige Probeauren, eine je Entfernart.

**Nur: für Sanas Dispel-Platz liefert sie nichts.** Nachgerechnet an
`BuildAuraSlotsFromFilter` (ebd.:66-80). Sana filtert den Platz „entfernbar" mit
`RAID_PLAYER_DISPELLABLE`. Die Attrappe liest daraus `wantsRaid = true`,
`wantsHarmful = false` — und verlangt dann `aura.isHarmful == false`. Alle fünf
Dispel-Probeauren tragen aber `isHarmful = true`, die einzige mit
`isRaid = true` (Bleed) ebenfalls. **Kein einziger Treffer.** Dazu fehlt
„Enrage" in der Attrappe ganz.

Blizzards Weg fällt damit aus — nicht aus Geschmack, sondern gemessen. Also
eine eigene Probe.

### Die Probe erfindet nichts

`Module/Dispelprobe.lua` legt Sanas **eigene** Dispelgrafiken in Sanas **eigenen**
Farben genau dorthin, wo der Platz „entfernbar" sitzt, und in genau der Größe,
die dort eingestellt ist — Anker, Versatz und `symbolGroesse` kommen aus
demselben Eintrag, den `Module/Auren.lua` in `Geometrie` an den Platz gibt.
Was man sieht, ist das, was im Kampf erscheint; nur ohne Kampf.

**Nicht angehakte Arten stehen blass mit** (Deckkraft 0,25). Ohne sie wäre „aus"
nicht von „gibt es nicht" zu unterscheiden — und gerade das war unklar.

**Was sie nicht ist,** und das steht auch im Bericht: keine Aura. Keine Laufzeit,
kein Stapel, kein Mauszeiger-Fenster, keine Prüfung, ob der Spieler die Art
wirklich entfernen kann. Sie beantwortet eine Frage — wie sieht es aus —, und
alles andere vorzutäuschen wäre eine Attrappe, die man für den Ernstfall hält.

Sie wird **nicht gespeichert**: ein Probebetrieb, der ein `/reload` überlebt, ist
ein Addon, das kaputt aussieht und niemand weiß warum. Dieselbe Entscheidung wie
bei der Gruppenvorschau.

### Die Legende: sechs Haken mit ihrem Bild

Neben jedem der sechs Haken steht jetzt die Grafik dieser Art in ihrer Farbe —
**dieselbe** Grafik, die der Aurenbehälter bekommt, in **derselben** Farbe. Keine
zweite Quelle, nichts nachgezeichnet. Immer in voller Farbe, auch wenn der Haken
aus ist: ob die Art gezeigt wird, sagt der Haken; das Bild sagt, wie sie
aussieht.

Dafür gibt es `D.FarbeVon(art)` — die Kette „Blizzard fragen, sonst Sanas
eigene, Enrage immer Sanas eigene" stand bisher nur innerhalb von `D.Farben()`
als ColorMixin. Legende und Probe brauchen Zahlen; sie dreimal nachzubauen wären
drei Wahrheiten über eine Farbe.

### Der Weg dorthin, und welche Farbe gewinnt

`/sana dispel` berichtet: welcher Platz, welche Arten an und aus, welche Farbe
je Art — und die Reihenfolge, in der der Behälter entscheidet
(`Blizzard_CustomAuraButton.lua:489-498`, `:536-545`): **die Artfarbe gewinnt**,
die „Randfarbe" tönt nur, wo es keine gibt, und die Grafik selbst ist graustufig,
die Farbe wird aufmultipliziert. `/sana dispel probe` schaltet die Probe um,
`/sana dispel seite` führt in den Designer — denn „man findet sie nicht" war
einer der vier Gründe, und die Dispels hängen an einem Indikator statt auf einer
eigenen Seite.

Auf der Seite selbst steht nur `Artfarbe gewinnt. /sana dispel`. **Gemessen:** ein
Hinweis bricht jenseits von 60 Zeichen um und schiebt die Seite über ihre Höhe —
der Fund aus 0.38.0, hier gleich angewandt.

### Die Prüfung

`dispelprobe_dry.lua`, zehn Abschnitte. Die schärfste Behauptung: ein Probebild
sitzt an **demselben** Anker, mit **demselben** Versatz und in **derselben**
Größe wie der Platz — gemessen gegen die Werte des Eintrags, nicht gegen eine
zweite Rechnung. Die zweitschärfste: angehakt deckend, nicht angehakt blass,
gemessen an der Scheitelfarbe.

**Und der Lauf hat beim ersten Durchgang einen echten Fehler gefangen:**
`(type(eintrag) == "table") and eintrag[feld] or nil` macht aus einem
ausdrücklichen `false` ein `nil` — worauf die Vorgabe griff, die „an" heißt. Die
Probe zeigte abgehakte Arten als angehakt. **Das ist dieselbe Lua-Falle zum
dritten Mal** in diesem Projekt (`Kern/Aussehen.lua` und `Oberflaeche/Stil.lua`,
beide 0.35.0). Sie steht jetzt hinter einem Namen — `Feld(eintrag, name)` — und
nicht dreimal als Kette im Code.

**Zwei stumme Gegenproben, zwei Verbesserungen.** „Nimm immer die 32er Datei"
blieb stumm, weil der Lauf die Symbolgröße auf genau **32** stellte — das ist die
Grenze, nicht darüber, und `Aufloesung(32)` gibt noch die 32er. Die Behauptung
verglich zwei gleiche Zeichenketten und konnte nie Nein sagen; jetzt steht sie
bei 40, mit dem Instrumentbeleg, dass die beiden Dateien wirklich verschieden
heißen. „Nimm den Farbrückfall weg" blieb stumm, weil in jeder Welt
`CreateColor` und `AuraUtil.GetAuraBorderColor` da sind und der Rückfall nie
lief — jetzt wird er mit **weggenommenen** Werkzeugen gemessen und die Welt
danach wieder angeschraubt.

**14 Gegenproben (`gegen42.py`),** dreizehn echte und eine Nullmutation.

---

## 0.40.0 — Der Rahmen färbt sich ein

„Für dispell noch eine Einfärbung des Rahmens, am besten ein Gradient." Gewählt
wurde die Form **von unten nach oben** — unten kräftig, oben frei —, und sie
kommt mit dem Dispel-Platz, abschaltbar.

### Wer die Farbe setzt, und warum nicht Sana

Die Fläche gehört Blizzard, sobald sie an `AddDispelTypeTexture` gegangen ist:
`texture:AddSecretAspect` macht **Alpha, VertexColor, TexCoords und Shown** zu
Geheimaspekten (`Blizzard_CustomAuraButton.lua:117-120`). Sana kann sie danach
nicht mehr setzen — und will es auch nicht: Blizzard färbt bei jeder
Auffrischung mit der Farbe der Art und zeigt oder versteckt die Fläche je
nachdem, ob eine entfernbare Aura liegt (`ApplyDispelTypeTexture`, ebd.:550-560).

Der Gewinn ist größer als die Bequemlichkeit: **Sana muss die Entfernart nicht
lesen.** Im Kampf ist sie ein Geheimwert — ein Addon, das selbst färben wollte,
käme gar nicht an die Information. So reicht Sana nur die Karten hinein.

Daraus folgt, wo der Verlauf steckt: **in der Datei.** `SetGradient` schreibt
denselben Kanal wie `SetVertexColor`, der spätere Aufruf gewinnt — ein zur
Laufzeit gesetzter Verlauf wäre beim nächsten Aurenwechsel still weg. Genau die
Regel, die seit 0.19.0 in `Dispelbilder.lua` steht; hier wird sie zum zweiten Mal
angewandt.

### Die Flut

`Media/Dispel/Flut.tga`, 64 × 64, graustufig, **der Verlauf im Alpha** — nicht in
der Leuchtkraft. Das ist der Unterschied zu den sechs Formen und er hat einen
Grund: eine Rampe in der Leuchtkraft wäre eine deckende Fläche, die den
Lebensbalken begräbt; eine Rampe im Alpha lässt ihn durchscheinen und färbt ihn
nur. Die Leuchtkraft bleibt überall 1,0, damit die Artfarbe unverändert
durchkommt.

**Gamma 2,0 und nicht linear:** linear färbt die Mitte des Knopfes schon zur
Hälfte ein, und dort steht der Name. Mit dem Quadrat liegt die halbe Deckung erst
bei 71 Prozent der Höhe — gemessen am erzeugten Bild: oben 0, Mitte 66, unten 251.

Eine Datei für alle sechs Arten. Die Form unterscheidet sie nicht, das tut die
Farbe — und die Silhouette steht ohnehin am Aurensymbol daneben. **Kein
Größenpaar**, anders als bei den sechs Formen: eine lineare Rampe hat keine Kante,
die beim Skalieren verschmiert.

### Der Kniff: Kind des Aurenknopfes, verankert am Charakterknopf

`AuraContainerUtil.ValidateInboundScriptObject` verlangt
`RegionUtil.IsDescendantOf(object, owner)` (`Blizzard_AuraContainerUtil.lua:329`)
— die Fläche **muss** unter dem Aurenknopf hängen, sonst wirft
`AddDispelTypeTexture`. Geprüft wird aber nur das **Elternteil**, nicht die
Verankerung, und Punkte und Maße sind keine Geheimaspekte. Eine Textur zeichnet
dort, wo ihre Punkte hinzeigen, nicht dort, wo ihr Elternteil liegt. Also: Kind
des Aurenknopfes, zwei Punkte auf `knopf.flaeche`.

Die **Stärke** (0..100 wie `glanzStaerke`) geht als **Alpha der Farbe** in die
Karte und multipliziert dort die Rampe. Endalpha = Rampe × Stärke. An der Fläche
wäre es nicht zu setzen.

`Ausstatter` kennt jetzt den Charakterknopf — `initializeFrame` bekommt von
Blizzard nur den Aurenknopf. Die Schale liegt **am Knopf selbst** und fällt mit
ihm weg; eine modullokale Tabelle mit Knöpfen als Schlüssel wäre ein Leck.
`flut` und `flutStaerke` stehen in **BAUFELDER**: für die Optionen von
`AddDispelTypeTexture` gibt es keinen Setzer am stehenden Behälter.

### Die Prüfung — und zwei echte Funde

**Die Attrappe rief `initializeFrame` nicht.** Der echte Behälter ruft es, sobald
er einen Aurenknopf baut (`securecallfunction(self.initializeFrame,
auraFrame:GetObjectTable())`, `Blizzard_AuraContainerFrameProviders.lua:78-79`).
Damit lief `AusstattenJe` — die Funktion, die Symbol, Rand, Wischer und jetzt die
Flut anlegt — **in keinem einzigen Trockenlauf**. Die Gegenprobe hat es
aufgedeckt: „reiche den Charakterknopf nicht herein", womit es im Spiel überhaupt
keine Einfärbung mehr gäbe, blieb **stumm**. Das ist der häufigste Fehler dieser
Datei in Reinform — die Attrappe gab weniger als das Spiel, und die Prüfung war
grün, ohne etwas zu wissen.

Seit sie es tut, fiel sofort der zweite Fund heraus: **`AusstattenJe` warf auf
einem Client ohne `CooldownFrameTemplate`.** Das ist besonders unangenehm, weil
Blizzard die Funktion über `securecallfunction` ruft und den Fehler **schluckt** —
der Aurenknopf wäre ganz ohne Symbol, ohne Rand und ohne Flut geblieben, und
niemand hätte gesehen, warum. Jetzt steht ein `pcall` davor.

Dazu `dispel_dry` Abschnitt 6: die Flutdatei liegt da, ist ein gültiges TGA, ist
graustufig, ihre Leuchtkraft ist überall voll, ihr Alpha steigt **durchweg** nach
unten (jede Zeile, nicht drei Stichproben), waagerecht ändert sich nichts, und
die Mitte liegt unter 100 — das ist der Zweck des Gammas.
`dispelprobe_dry` Abschnitt 12 misst den **echten** Weg: zwei Dispelflächen
gehen an den Aurenknopf, die zweite hängt an `knopf.flaeche` und trägt die
Flutkarte mit der Stärke im Alpha.

**Und das Gegenprobenskript selbst war fehlerhaft:** es stellte beim Start immer
aus der Sicherung her — und die war die des vorigen Laufs. Damit hat es eine
Korrektur überschrieben, die zwischen zwei Läufen gemacht worden war, und die
Nullmutation war danach rot. Jetzt liegt eine Marke, solange eine Mutation
eingespielt ist; fehlt sie, wird nicht zurückgespielt. Ein Prüfwerkzeug, das den
Prüfling ändert, ist schlimmer als keines.

**15 Gegenproben (`gegen43.py`),** vierzehn echte und eine Nullmutation, keine stumm.

---

## 0.41.0 — Vor- und Nachname auf Forever

„In Forever haben Spieler einen Vor- und Nachnamen, wir haben das im Vorgänger auch
schon gelöst." Sana zeigte bis hier nur den Vornamen.

### Der Grund ist ein zweiter Rückgabewert

`UnitName(unit)` gibt **zwei** Werte zurück:

```lua
local name, nachname = UnitName(unit)
```

Sana nahm nur den ersten. Belegt an Blizzards eigenem Namensbauer:
`Blizzard_FrameXMLUtil/Camelot/NameUtil.lua:4-12` setzt genau diese zwei Werte
zusammen — und *Camelot* ist der Forever-Client, derselbe Name, den Sanas zweite
TOC trägt.

**Und der zweite Wert ist nicht überall der Nachname.** Auf Midnight ist es der
**Realm**: die Mainline-Fassung von `NameUtil.lua` nennt die Variable zwar
`surname`, hängt sie aber über `CHARACTERNAME_REALMNAME_SEPARATOR` an und lässt
sie in `GetFullNameWithoutRealm` ausdrücklich weg. Ihn blind anzuhängen gäbe dort
`Nolaf-Onyxia` auf jedem Rahmen — genau der Fall, vor dem die Vorgabe „Code
anderer Plattformversionen nicht einfach übernehmen" warnt.

### Sana fügt nicht selbst zusammen

Gefragt wird `NameUtil.GetFullNameWithoutRealm(name, zweiter)` — Blizzards eigene
Funktion. Sie beantwortet beide Fragen auf einmal:

| | |
|---|---|
| Camelot (Forever) | Vorname + Trenner + Nachname |
| Mainline (Retail) | nur der Vorname, der Realm fällt weg |
| gibt es sie nicht | Rückfall auf den ersten Wert |

Das ist *„fragen, nicht aus der Version schließen"* (der Grundsatz aus
`Kern/Faehigkeiten.lua`) in der stärksten Form: gefragt wird nicht, **welcher**
Client läuft, sondern Blizzards Namensbauer selbst. Zieht Blizzard die Nachnamen
eines Tages nach Retail, bleibt die Zeile richtig, ohne dass jemand sie anfasst.

**Der dritte Zustand ist kein erfundener Fall:** im Midnight-Quellbaum (120005)
fehlt `NameUtil.lua` vollständig — es steht nicht einmal in der TOC von
`Blizzard_FrameXMLUtil`. Der Rückfall ist also der heutige Zustand, und der ist
dort richtig.

### Den Trenner kennt nur der Client

`Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR` steht in
**keinem** der beiden Quellbäume als Wert — dieselbe Lage wie bei
`DEBUFF_TYPE_MAGIC_COLOR` in `Module/Dispelbilder.lua`. Im Vorgänger ist er als
Leerzeichen **beobachtet** („Maartac Forever"), und eine Beobachtung ist keine
Zusage. Darum steht in Sana kein Leerzeichen: gefügt wird vom Client.

Die Attrappe stellt dafür mit Absicht ein auffälliges `~` — findet der
Trockenlauf es im Ergebnis wieder, ist belegt, dass Sana gefragt und nicht
geraten hat. Ein hingeschriebenes Leerzeichen macht die Zeile rot.

### Der Beispielwert des Designers wächst mit

In `Rahmen/Indikator.lua` steht seit 0.10.0 die Regel: *„Sie müssen in der Breite
ungefähr dem echten Inhalt entsprechen, sonst schätzt man im Designer die Größe
falsch ein."* Auf einem Client mit Nachnamen bricht `"Nolaf"` genau diese Regel —
wer die Namensbreite danach einstellt, sieht im Spiel `Nolaf Sturmklinge`
abgeschnitten. Das Beispiel wird darum vom Client gefügt, nicht hier getippt.

### Die Prüfung

**Die Attrappe gab auch hier weniger als das Spiel:** ihr `UnitName` lieferte nur
**einen** Wert. Damit war ein Addon, das den zweiten vergisst, in keinem Lauf zu
entlarven — genau die Lücke, durch die der fehlende Nachname unentdeckt blieb.
Derselbe Fund wie bei `initializeFrame` zwei Fassungen zuvor, und das ist kein
Zufall: es ist die häufigste Fehlerquelle dieses Gerüsts.

Die Behauptung aus 0.6.0 — *am Namen darf vor dem `SetText` kein Vergleich
stehen, der wirft bei Geheimwerten* — ist **mitgewandert**, nicht gelöscht: die
Vergleiche sind jetzt in `W.Name`, wo sie sein müssen (ohne Vergleich kein
Nachname). `rahmen_dry` 8a2 prüft darum am Rumpf von `W.Name`, dass die
Lesbarkeitsfrage **vor** jedem `type()` und jedem `==` steht. Eine Bewachung, die
nach dem Umzug auf eine leere Zeile zeigt, wäre schlimmer als keine.

`name_dry.lua`, sechs Abschnitte: ohne zweiten Wert bleibt alles wie es war
(Instrumentbeleg), mit Nachnamen steht er da und trägt den Trenner **des
Clients**, auf Midnight bleibt der Realm weg, ohne `NameUtil` wirft nichts, ein
geheimer Name wird roh durchgereicht, und das Designer-Beispiel wächst mit.

**12 Gegenproben (`gegen44.py`),** elf echte und eine Nullmutation, keine stumm.
Eine davon mutiert die **Attrappe** selbst: gibt sie wieder nur einen Wert, muss
es auffallen — sonst wäre die Erweiterung von vorhin nicht tragend.

### Was NICHT geändert wurde

**Der Profilschlüssel.** `Kern/Profil.Charakter()` baut ihn aus
`UnitName("player")` und dem Realm — also auf Forever aus dem **Vornamen allein**.
Zwei Charaktere mit gleichem Vornamen und verschiedenem Nachnamen teilten damit
ein Einstellungsprofil **und** ein Klickprofil. Das ist bewusst offen: den
Schlüssel zu ändern würde jede vorhandene Zuordnung verwaisen lassen
(`charaktere["Nolaf - Onyxia"]` passt nicht mehr auf `Nolaf~Sturmklinge - Onyxia`),
und das ist eine Datenwanderung, die eine eigene Entscheidung braucht.

---

## 0.41.1 — Die Kopfleiste folgt dem Knopf wieder

Gemeldet: „Wenn ich das Spiel starte, wird die Kopfleiste nur zu einem Drittel
angezeigt; sobald ich im Designer aber kurz die Rahmengröße ändere, springt sie
wieder auf die ganze Länge."

### Gemessen, nicht geraten

Drei naheliegende Verdächtige haben sich an den Zahlen aus dem laufenden Spiel
**widerlegt**: die Maske (sie hängt per `SetAllPoints` an der Region und kann
nichts abschneiden), das Pixelgitter (`P.Groesse` geht über `PixelUtil.SetSize`
und rastet nur) und die Zeichenreihenfolge (`mitte` lag auf Ebene 7, der
Lebensbalken auf 4 — die Leiste war also nicht verdeckt).

Die Messung, die es entschied: **Knopf 269,17 breit, Kopfleiste 100,00** — bei
`breite = 0`, also „folge dem Knopf". Und 100 ist genau die Breite, die der Knopf
beim **ersten** Stellen hatte.

### Die Reihenfolge war der Fehler

```
1. Knopf anlegen (klein), Indikatoren stellen   -> Leiste 100
2. Knopf auf seine Größe bringen,
   R.Auffrischen(knopf, "groesse")              -> ABGEMELDET
3. Charakter zuweisen, R.Auffrischen(knopf)     -> was == nil,
                                                   macht keine Geometrie
```

Schritt 2 lief ins Leere, weil `R.Auffrischen` mit `if not charakter then return`
anfängt — und der Knopf hat beim Bemessen noch keinen Charakter. Schritt 3 füllt
ausdrücklich nur und fasst die Geometrie nicht an (das steht so im Code und ist
richtig: eine neue Charakter ändert keine Maße). Also blieb der Kasten auf der
Breite von vorhin.

Im Designer wirkt es, weil das Ändern der Größe einen **Neubau** auslöst — daher
„springt es auf die ganze Länge", sobald man dort etwas anfasst.

**Die Zeile sagt jetzt, was sie meint:** ohne Charakter gibt es nichts zu
*füllen* — aber die Geometrie hängt nicht am Charakter. Die drei Module, die auf
`"groesse"` hören (Auren, Lebensbalken, Ressourcenbalken), reichen den Charakter
nur weiter oder brauchen ihn gar nicht; `Module/Indikatoren` füllt ausdrücklich
nur, wenn einer da ist.

### Die Prüfung

`rahmen_dry` 8a3 stellt die Reihenfolge des Spiels nach: ein Knopf wird bemessen,
**solange er noch keinen Charakter hat**. Mit Instrumentbeleg davor (die Leiste
folgt dem *kleinen* Knopf — sonst sagt der Vergleich danach nichts) und mit der
Frage danach, ob das Zuweisen sie wieder verstellt.

Die Gegenprobe zur Behebung meldet genau den gemeldeten Fehler, mit genau den
gemessenen Zahlen: `100.26666666667, erwartet 268.8`.

**Warum es kein Trockenlauf vorher gefunden hat:** die Läufe bauten ihre Knöpfe
immer *mit* Charakter oder in einer Reihenfolge, in der das Bemessen zufällig
danach kam. Der erste Nachbau des Anmeldewegs war darum grün — erst das
ausdrückliche Nachstellen der Reihenfolge („groß werden, ohne Charakter") hat ihn
reproduziert. Eine Reihenfolge, die man nicht herstellt, ist nicht geprüft.

---

## 0.41.2 — Die grüne Fläche zurücknehmen

**0.41.1 war zu breit gefasst.** Aus dem Spiel kam: *„Fehler immer noch da und
der Gruppenzielframe zeigt jetzt alles grün."* Beides stimmt, und beides ist
getrennt zu behandeln.

### Was 0.41.1 falsch gemacht hat

Die Zeile lautete:

```lua
if not charakter and was ~= "groesse" then return end
```

Damit lief bei `"groesse"` die **ganze** Modulschleife — für einen Knopf, auf dem
niemand steht. Lebens- und Ressourcenbalken stellen dabei Farbe und Textur. Ein
leerer Knopf, der vorher still blieb, malte sich eine Vorgabefarbe an: die
gemeldete grüne Fläche auf dem Gruppenzielrahmen.

Richtig war an 0.41.1 nur der Teil, um den es ging: **die Indikatoren**.
`Module/Indikatoren` trennt Stellen (Geometrie) und Füllen (Inhalt)
ausdrücklich und füllt nur, wenn ein Charakter da ist. Ein Kasten mit Breite 0
folgt dem Knopf — und soll das auch tun, bevor jemand auf dem Knopf steht.

### Was jetzt dasteht

Ohne Charakter wird bei `"groesse"` **nur** das Indikatormodul gerufen, sonst
nichts. Keine Balken, keine Auren.

### Die Prüfung

`rahmen_dry` 8a4 misst nicht mehr einen Nebeneffekt, sondern **die Eigenschaft
selbst**: welche Module überhaupt gerufen werden. Die zwei Anläufe davor haben
nichts geprüft — erst `balken._farbe` (das ist `SetColorTexture`, nicht
`SetStatusBarColor`; ein Feld, das ein Balken nie bekommt), dann `_balkenFarbe`
und `_balkenPfad` (die stehen nach dem Anlegen schon richtig und ändern sich
nicht). Beide Male war die Behauptung wahr, ohne etwas zu wissen.

Jetzt hüllt der Lauf jedes angemeldete `auffrischen` ein und zählt. Belegt wird
vorher, dass der Lebensbalken überhaupt angemeldet ist — sonst weiß die Prüfung
nichts über die Färbung. Gefragt wird danach pauschal: außer den Indikatoren darf
keines gerufen worden sein, und die Meldung nennt den Schuldigen beim Namen.

Die Gegenprobe mit der 0.41.1-Fassung:

```
FEHLER: 8a4 ohne Charakter gerufen, obwohl nur Geometrie ansteht:
        lebensbalken -- die gemeldete gruene Flaeche -> 1, erwartet 0
```

### Offen bleibt

**Die Kopfleiste ist damit nicht behoben.** 0.41.1 hat eine echte, falsche
Reihenfolge gefunden und beseitigt — sie war nicht die Ursache. Was gemessen und
widerlegt ist: Maske (`SetAllPoints`), Bildpunktgitter (`PixelUtil.SetSize`),
Zeichenreihenfolge, globale Skala, Vorlagenvererbung. Die Suche geht weiter.

---

## 0.41.3 — Die Kopfleiste, zum dritten und richtig

**Gefunden.** Es war eine fehlende Zeile in `Rahmen/Charakter.lua`.

### Was es war

`Herstellen` bemisst Halter und Knopf und meldete das nicht weiter:

```lua
P.Groesse(r.knopf, breite, hoehe)
r.halter:Show()            -- <- und nichts dazwischen
```

`Rahmen/Gruppe.AuslegenJetzt` und `Rahmen/Gruppenziel.AusrichtenJetzt`
haben an genau dieser Stelle **zwei** Zeilen, seit je als Paar:

```lua
P.Groesse(knopf, breite, hoehe)
K.Auffrischen(knopf, "groesse")
```

Hier fehlte die zweite. Damit erfuhr kein Indikator davon, dass der Knopf
inzwischen größer ist — und ein Kasten mit Breite 0 („folge dem Knopf") blieb
auf dem Maß, das er beim Stellen vorgefunden hatte.

### Warum genau 100

Die Reihenfolge beim Spielstart:

```
1. K.Anlegen                 -> P.Groesse(knopf, 100, 40)   (Vorgabe)
2. Module/Indikatoren stellt -> Kopfleiste 100 breit
3. Herstellen bemisst        -> Knopf 269 breit, STILL
```

`100` ist die Vorgabegröße aus `Rahmen/Knopf.lua`. Die Messung aus dem Spiel —
Knopf 269,17, Kopfleiste 100,00 — war die ganze Zeit die Quittung dafür.

### Warum es im Designer wirkte

Eine Maßeingabe löst `V.Geaendert` aus. Daran hängen **zwei** Hörer: erst
`Rahmen/Charakter` (bemisst neu), dann `Module/Indikatoren` (baut die Kästen
neu auf — jetzt auf der neuen Breite). Dieser zweite Weg hat die fehlende
Meldung verdeckt, solange man nur im Designer hinsah.

### 0.41.1 und 0.41.2 waren die Vorbedingung

`Herstellen` ruft `K.Charakter` **nach** dem Bemessen. Beim Spielstart ist der
Knopf an dieser Stelle also leer — und `R.Auffrischen` kehrte bis 0.41.0 ohne
Charakter sofort zurück. Die neue Zeile hätte dort nichts getan.

Belegt, nicht behauptet: nimmt man den 0.41.2-Zweig heraus und lässt die neue
Zeile stehen, ist `voll_dry` 14 **rot**, mit derselben Zahl.

### Die Prüfung

`voll_dry` 14 stellt den Spielstart her statt des Designerwegs:

| Schritt | | |
|---|---|---|
| Probekasten in die Spielervorlage | Breite 0, Höhe 14, Anker TOP | |
| Instrumentbeleg | `K.Auffrischen(k, "groesse")` | Leiste folgt dem Knopf |
| Zustand nach `K.Anlegen` | `P.Groesse(k, 100, 40)` | Leiste steht auf 100 |
| **Charakter abnehmen** | `K.Charakter(k, nil)` | der Punkt |
| die zweite Bemessung | `E.Aufbauen()` | Leiste muss folgen |

Das Abnehmen des Charakters ist nicht Beiwerk. **Ohne es wäre der Abschnitt
schon vor 0.41.2 grün gewesen** — er hätte den bequemen Fall geprüft und nicht
den gemeldeten. Im Lauf trägt der Spielerknopf `player`, im Spiel an dieser
Stelle nichts.

Drei Gegenproben, alle wie erwartet: neue Zeile heraus → rot; 0.41.2-Zweig
heraus → rot; Nullmutation → grün.

### Was daraus zu lernen ist

Dreimal ist dieselbe Falle zugeschnappt: **ein Weg, der im Trockenlauf nicht
hergestellt wird, ist nicht geprüft** — und „mit Charakter" ist ein anderer Weg
als „ohne". 0.41.1 hat eine echte, falsche Reihenfolge gefunden und beseitigt;
sie war nur nicht die, die der Nutzer sah.

---

## 0.42.0 — Die Vorschau zeigt den eigenen Charakter

Gemeldet: *„das Template vom Designer aktualisiert nicht den Namen des aktuellen
Charakters."* Die Vorschau füllte bis hierher immer mit `charakter == nil` — und
`I.Fuellen` setzt dann die Beispielwerte: ein Priester namens Nolaf Sturmklinge,
248500 Leben, 80 Elite, Offline.

### Welche Einheit die Vorschau zeigt

`I.VorschauCharakter(art)` bildet die Vorlagenart auf eine Einheit ab. **Die
Zuordnung steht nicht neu da**: `Rahmen/Charakter.RAHMEN` trägt sie schon, und
eine zweite Liste daneben wäre die übliche Gelegenheit, sie auseinanderlaufen zu
lassen. Geholt wird sie erst bei Bedarf, nicht beim Laden.

| Vorlage | Einheit |
|---|---|
| spieler | `player` |
| ziel | `target` |
| zielziel | `targettarget` |
| fokus | `focus` |
| begleiter | `pet` |
| gruppe, gruppenziel | `player` — sie haben keinen festen Token |

Gibt es die Einheit gerade nicht — die Zielvorlage ohne Ziel —, steht der
Spieler da. Wer eine Vorlage aufmacht, soll etwas sehen und nicht eine leere
Zeile.

`UnitExists` gibt einen einfachen Wahrheitswert und trägt keine Geheimmarke,
anders als `UnitName`, `UnitClassBase` und `UnitGUID`. `W.Ruf` und `W.Bool`
stehen trotzdem davor.

### Was der Charakter nicht hergibt, zeigt weiter das Beispiel

Die neun Zustandsquellen — Offline, Tot, Bereit, Rolle, Kampf, Zielzahl,
Marker — sind an einem lebenden Spieler, der allein herumsteht, fast alle leer.
Und **ein leerer FontString ist im Designer nicht anzufassen**: sein Griff
bekommt die Kanten der Region (`SetAllPoints`), und die sind dann null breit.
Wer einen Offline-Indikator legt, hätte ihn nach dem Ablegen nie wiedergefunden.

Darum füllt `I.Vorschau` nach: ist der Text danach leer, kommt der Beispielwert.
Nur für die Vorschau — auf einem echten Knopf ist leer die richtige Antwort.
`W.Lesbar` steht vor dem Vergleich, denn `GetText` gibt zurück, was `SetText`
bekommen hat, und das kann geheim sein.

### Drei Prüfungen haben ihr Vorzeichen gewechselt

Keine wurde gelöscht — die Anforderung hat sich geändert, nicht die Frage:

| | vorher | jetzt |
|---|---|---|
| `designer_dry` 3 | „Vorschau zeigt einen Geheimwert statt eines Beispiels" ist ein Fehler | ein Textindikator **trägt genau den Wert der Welt** |
| `portrait_dry` 7 | die Vorschau darf keinen Charakter anfassen | sie holt das Einheitenbild |
| `portrait_dry` 8 | `UnitClassBase`/`SetPortraitTexture` dürfen **nicht** gerufen werden | sie **müssen** gerufen werden |

Die Zählhülle in 8 bleibt und wird damit stärker: ohne sie wäre „die Vorschau
zeigt ein Bild" auch wahr, wenn das Bild aus dem Beispielsatz käme.

Neu in `designer_dry` 10: die Vorschau zeigt den echten Namen und zieht einen
geänderten nach — und die Zuordnung selbst, einschließlich des Rückfalls ohne
Ziel. Ohne diesen Block wäre sie stumm: kein Lauf macht die Zielvorlage auf, und
„immer `player`" wäre in allem anderen genauso grün.

Vier Gegenproben: Vorschau wieder ohne Charakter → sieben Behauptungen rot;
Nachfüllung heraus → `zustand_dry` rot; „immer `player`" → die Zuordnung rot;
Nullmutation → grün.

### Die Grenze

Die Vorschau baut sich bei jeder Designer-Aktion neu, aber sie horcht nicht auf
das Spiel. Wer bei offenem Designer das Ziel wechselt, sieht das erst beim
nächsten Klick in der Vorlage.

### Was der Beispielsatz verliert

Er war so gewählt, dass er **in der Breite** dem echten Inhalt entspricht — ein
langer Name zeigte im Designer, ob der Platz reicht. Mit einem kurzen eigenen
Namen ist diese Probe schwächer. Der Satz bleibt im Code: `I.Fuellen` braucht
ihn weiterhin für jeden Teil, der ohne Charakter gefüllt wird, und die
Nachfüllung oben greift darauf zurück.

---

## 0.43.0 — Der Fähigkeitenbalken

Die sechste Indikatorart. Sie zeigt auf dem Knopf, was die Einheit gerade wirkt —
Zauber ebenso wie Fähigkeiten von Gegnern. Für den Client ist beides dasselbe:
`UnitCastingInfo` und `UnitChannelInfo` liefern es gleich.

Übernommen aus dem eigenen Vorgänger, wo der Balken über f1.24.0 bis f1.36.0
gewachsen ist. Übernommen wurde, was dort **teuer erarbeitet** war: die
Ereignisliste, der Wächter, der Engine-Weg, die Falle mit dem geheimen
Wahrheitswert. Nicht übernommen wurde alles, was am Gerüst des Vorbilds hängt.

### Die Zeitführung

Der Balken läuft über `UNIT_SPELLCAST_*`, nicht über eine Abfrage je Bild — ein
`RegisterUnitEvent` je Einheitenwechsel statt zehn Abfragen je Sekunde und Knopf.
Im Schlachtzug ist das der Unterschied zwischen 40 und 400 Aufrufen in der
Sekunde.

Gefüllt wird er vom Client selbst, wenn der es kann: `UnitCastingDuration`
liefert ein Dauer-Objekt, `StatusBar:SetTimerDuration` nimmt es entgegen, und die
Engine zeichnet ohne Lua. Fehlt die Funktion oder weist sie ab, greift der alte
Weg — Anfang und Ende als Bereich, die Uhr als Wert. Der springt in Stufen von
etwa 60 ms, weil ein StatusBar in einfacher Genauigkeit rechnet und Zeitstempel
um eine Milliarde Millisekunden liegen.

Zwei Einheiten bekommen keine Ereignisse: `party1target` und `targettarget` nimmt
`RegisterUnitEvent` zwar an, aber es kommt nichts an. Die fragen zehnmal je
Sekunde nach. `target` und `focus` sind echte Einheiten und lauschen.

### Was Sana anders macht als der Vorgänger

| | Vorgänger | Sana |
|---|---|---|
| Anlegen | an **jedem** Knopf, geschaltet über `enabled` | nur, wenn ein Indikator ihn verlangt |
| Sichtbarkeit | `Show`/`Hide` auf dem Körper | **Alpha 0** — der Balken hängt an einem geschützten Knopf, und dort ist Hide im Kampf gesperrt |
| Balkentextur | eigene Vorgabe | die des Lebensbalkens desselben Rahmens |
| Entzauber-Marke | ja | **nein**, siehe unten |

### Die Marke „Entzauberbares" entfällt

Im Vorgänger sitzt oben rechts ein Zeichen, wenn die Einheit etwas trägt, das du
wegnehmen kannst. Es liest `knopf._debuffs_dispel` — die eigene Rechnung des Vorbilds — und
für Gegner `ledger`, eine Aurenbuchführung, die über den Kampf hinweg
mitzählt, weil die API dort wirft.

Sana hat beides bewusst nicht: die Frage „kann ich das wegnehmen?" beantwortet
hier Blizzards Filter im AuraContainer, und als Lua-Wert ist sie nicht zu haben.
Eine Marke, die rät, wäre schlimmer als keine.

### Einstellbar

Lage, Ebene, Breite und Höhe, Schrift und Schriftgröße, Ein/Aus — wie bei jedem
Indikator. Dazu:

- **Vier Farben einzeln**: Wirken, Kanalisieren, nicht unterbrechbar, Schrift.
  „Wirken" *ist* das Feld `farbe`; ein eigenes `farbeWirken` neben einem
  ungenutzten `farbe` wären zwei Namen für dieselbe Sache.
- **Laufzeit zeigen** — dasselbe Feld, das die Auren benutzen. Es heißt dort
  dasselbe, und zwei Haken, von denen je nach Art mal der eine, mal der andere
  wirkt, wären Regel 11 in ihrer stillsten Form.
- **Unterbrechbarkeit zeigen** — nicht unterbrechbare Züge bekommen die dritte
  Farbe. Der Client entscheidet darüber (`SetVertexColorFromBoolean`), ohne dass
  der Wert gelesen wird.

Breite 0 heißt „so breit wie der Knopf". **Höhe 0 heißt dagegen nicht „so hoch
wie der Knopf"**, sondern 14 — ein Balken in Knopfhöhe ist kein Balken mehr,
sondern eine Fläche, und wer das will, nimmt einen Kasten. Die beiden Achsen
bedeuten hier also Verschiedenes, und das steht da, wo es gerechnet wird.

### Zwei Abschriften sind verschwunden

`Rahmen/Indikator.QuelleTraegt` fragte `art ~= "auren"`, und derselbe Satz stand
ein zweites Mal im Designer (`IstAlteArt`). Mit der sechsten Art wären beide zu
ändern gewesen — und genau so eine wird vergessen. Beide fragen jetzt
`I.NurVorschau`: das Kriterium ist ohnehin dasselbe.

Dazu ein Farbwähler-Baustein im Designer (`FarbFeld`), nach dem Muster von
`HakenFeld`. Dieselben acht Zeilen standen schon zweimal abgeschrieben da, und der
Balken brauchte vier weitere.

### Was die Prüfungen gefunden haben

Drei Dinge, bevor sie ins Spiel kamen:

1. **Die Balkentextur stand fest im Code.** `gerippe_dry` 5b zählt die Dateien,
   in denen der Vorgabepfad vorkommt, und schlug beim ersten Versuch sofort an.
   Jetzt kommt sie aus `Kern/Aussehen.BALKEN_VORGABE`, über die Einstellung des
   Rahmens.
2. **`W.Ruf` gibt nur vier Werte zurück**, gebraucht werden zehn. Der Balken bekam
   `SetMinMaxValues(1000, nil)` und stand still — das Ende steht an Platz 5.
3. **Ein Rückfall, den kein Lauf erreicht.** Die erste Fassung der
   Texturprüfung blieb grün, als der Rückfall durch einen festen Pfad ersetzt
   wurde: der Zweig war nie betreten. Jetzt stellt die Prüfung die Bedingung her,
   unter der er greift.

`faehigkeiten_dry` prüft dreizehn Abschnitte, darunter beide Rückfälle ohne
Engine, beide Wege der Geheimwert-Falle (Wirken **und** Kanalisieren — im Vorgänger
hat nur das Kanalisieren geworfen, 65 Mal in einer Sitzung), und dass ein kurzer
Tick den Balken **nicht** startet: sonst wäre die ganze Ereignisführung
ungeprüft.

Dreizehn Gegenproben. Zwei davon bissen beim ersten Versuch nicht und wurden
nachgeschärft — die Texturprüfung und die Frage, ob der Symbolplatz im Abbild
auch *gezeigt* wird.

### Der Balken steht nicht von selbst da

Nur im Katalog, keine Werksvorgabe — derselbe Grund wie bei der Kopfleiste:
niemand soll nach einem Neuladen plötzlich einen Balken auf jedem Knopf haben.
Im Designer unter „Fähigkeitenbalken" hinzufügen.

---

## 0.44.0 — Die Heilvorschau

Gemeldet: *„beim casten Heilzaubern fehlt noch die Vorschau wieviel das Ziel
geheilt wird."* Die siebte Indikatorart zeigt drei Dinge, die derselbe Rechner
liefert: eingehende Heilung, abgefangener Schaden (Schilde) und Heilung, die am
Ziel verpufft (Heilabsorption).

### Es wird nirgends gerechnet

Alle drei Werte sind in 12.x **unbedingt** geheim: `UnitGetIncomingHeals`,
`UnitGetTotalAbsorbs` und `UnitGetTotalHealAbsorbs` tragen alle
`SecretReturns = true` (`UnitDocumentation.lua:1269`, `:1286`, `:1302`). Eine
bedingte Marke für Lebenswerte gibt es nicht — `SecretWhenUnitHealthRestricted`
kommt im ganzen Doku-Ordner nicht vor.

Der Wert geht darum als Argument in die C-Seite: `SetMinMaxValues(0, hoechstes)`
und `SetValue(wert)` auf einem StatusBar. Beide tragen
`SecretArguments = "AllowedWhenTainted"` mit
`SecretArgumentsAddAspect = { Enum.SecretAspect.BarValue }` — ein geheimer Wert
ist dort ausdrücklich erlaubt.

### Der Rechner ist der einzige Weg

```lua
local rechner = CreateUnitHealPredictionCalculator()
UnitGetDetailedHealPrediction(einheit, "player", rechner)
local alles, vomHeiler, vonAnderen, ueber = rechner:GetIncomingHeals()
```

**Blizzard benutzt diesen Rechner in der eigenen Oberfläche nirgends.** Ein grep
über beide Quellbäume findet außerhalb der erzeugten Doku keinen Treffer:
`CompactUnitFrame_UpdateHealPrediction` rechnet unverändert in Lua
(`CompactUnitFrame.lua:1186-1192`). Das darf sie, weil ihr Code untainted ist —
`SecretReturns` greift gegen Addon-Code. Für ein Addon ist der Rechner also nicht
eine von zwei Möglichkeiten, sondern die einzige. Gegenprobe aus laufendem
Fremdcode: BetterBlizzFrames geht in `forever/modules/overshields.lua:76-129`
denselben Weg.

**Eine Annahme war falsch und ist gemessen widerlegt:** `usePredicted` in
`UnitHealth`/`UnitHealthPercent` hat mit Heilvorschau nichts zu tun. Es wählt
zwischen dem letzten Serverstand und dem aus dem Kampflog vorausgesagten
Lebenswert; die Doku gibt ihm nicht einmal einen eigenen Satz.

### Eigene und fremde Heilung, ohne eine Differenz

`GetIncomingHeals` gibt **vier** Werte: `amount`, `amountFromHealer`,
`amountFromOthers` und `clamped`. Die Trennung ist also fertig zu haben, ohne
dass irgendwo subtrahiert wird. Der eigene Vorgänger lässt das liegen — er übergibt
`"player"` als Heiler und liest dann doch nur den Gesamtwert.

Zwei Balken: der eigene hängt an der Füllkante des Lebensbalkens, der fremde an
der Füllkante des eigenen. So macht es auch Blizzards `CompactUnitFrame`. Wer
nur eine Farbe will, schaltet die Trennung ab; dann trägt der erste Balken
`amount` und der zweite steht auf Alpha 0.

### Die Klammer macht die Geometrie, nicht die Breite

Die Balken sind so breit wie der ganze Lebensbalken. Dass die Vorschau trotzdem
nicht über den Knopfrand hinausläuft, hängt allein am Klammermodus
(`SetIncomingHealClampMode(MissingHealth)`, Überlauf 1.0). Fällt die Klammer
weg, läuft sie aus dem Rahmen — **und zwar ohne dass eine Lua-Zeile das merken
könnte**, weil der Wert geheim ist. Darum prüft der Trockenlauf den gesetzten
Modus gegen den Enum-Wert, nicht gegen eine eigene Konstante.

### Keine Lage im Designer

Die Art steht in der Indikatorenliste und trägt dort ihre vier Farben und drei
Schalter — aber **kein** „Wo", keine Breite und keine Höhe. Sie baut auch kein
Vorschauteil: ihre Balken hängen an der Füllkante, eine Vorschau, die man
daneben legen könnte, zeigte nichts, und ein Griff, der x und y schreibt,
schriebe in Felder, die niemand liest.

Technisch steht sie darum **nicht** in `BAU` — `I.Anlegen` gibt ohne Eintrag
dort nil, und damit entsteht weder am Knopf noch in der Vorschau ein Teil.

### Aus vier Abschriften wurde eine Stelle

`Module/Leben.Textur(rahmen)` bringt jetzt den Vorgabepfad aus
`Kern/Aussehen.BALKEN_VORGABE` mit der Einstellung des Rahmens zusammen. Dieselbe
Zeile stand zweimal im Lebensbalken, seit 0.43.0 ein drittes Mal im
Fähigkeitenbalken und wäre hier zum vierten Mal entstanden.
`Pruefung/gerippe_dry` 5b zählt die Dateien, in denen der Pfad vorkommt, und hat
beide Male sofort angeschlagen.

### Was die Prüfungen gefunden haben

**Die Lua-Falle `x and nil or y`** — in der Attrappe, von mir selbst
geschrieben. `welt.ohneRechner and nil or function() ... end` gibt **immer** die
Funktion; der Lauf meldete „der Rechner gilt als vorhanden -> true, erwartet
false". Dieselbe Falle wie `x and false or y`, die im Projekt schon dreimal
zugeschnappt ist, nur mit `nil`. Jetzt wird das Feld ausdrücklich gelöscht.

**Eine Behauptung, die an der falschen Sache maß.** `designer_dry` 15j verglich
die Zahl der Vorschauteile mit der Zahl der Vorlageneinträge — „so viele Teile
wie Einträge". Das galt, solange jede Art ein Teil baut. Ihre Absicht war aber
nie die Zahl, sondern der Vergleich: im Kampf muss dasselbe geschehen wie
außerhalb. So steht es jetzt da, und es bleibt richtig, wenn eine achte Art
dazukommt.

**Eine Gegenprobe, die untauglich war, nicht die Prüfung.** Der erste Versuch,
15j zu brechen, stieg aus `VorschauBauen` aus, **bevor** gelöst wurde — die
alten Teile blieben stehen, die Zahl stimmte, und der Lauf blieb grün. Erst der
Ausstieg nach dem Lösen hat gezeigt, dass die Prüfung beißt.

`heilvorschau_dry` prüft zehn Abschnitte, darunter: dass die Attrappe
`amountFromOthers` **nicht** selbst ausrechnet (nähme das Modul den falschen der
drei Werte oder bildete es eine Differenz, stünde eine andere Zahl da), dass ein
Client vor 12.0 still bleibt, und dass ein Client, dem **nur eine** der beiden
Funktionen fehlt, ebenso still bleibt — der zweite Fall war beim ersten Versuch
ungeprüft, weil in der Welt ohne Rechner beide fehlen.

Elf Gegenproben. Zwei bissen beim ersten Versuch nicht.

### Was noch fehlt

**Der Überlauf-Glanz.** Ob ein Schild über die volle Gesundheit hinausgeht, wäre
zu haben: `GetDamageAbsorbs` gibt als zweiten Wert einen geheimen Wahrheitswert
`clamped`, und `SetAlphaFromBoolean` macht daraus Sichtbarkeit, ohne ihn zu
lesen. Die **Menge** des Überlaufs ist dagegen nicht zu bestimmen, und ohne eine
eigene Glanzgrafik wäre der Hinweis nur ein heller Streifen ohne Aussage.

### Nur im Spiel messbar

Ob sich vier halbdurchsichtige Lagen auf einem Lebensbalken unterscheiden
lassen — die Vorgabefarben sind Anfänge, keine Zusagen. Und ob die Klammer im
Spiel wirklich auf die fehlende Gesundheit begrenzt: läuft die Vorschau über den
Knopfrand hinaus, greift sie nicht, und Lua kann das nicht sehen.

---

## 0.45.0 — Klassenfarbe und ein Deckkraftregler für die Heilvorschau

Zwei Wünsche zur gerade gebauten Vorschau.

### Klassenfarbe, aber nur für die Heilung

Eigene und fremde Heilung nehmen auf Wunsch die Klassenfarbe des Ziels an. Dann
sieht die Vorschau aus wie eine Verlängerung des Lebensbalkens — und das ist sie
auch.

**Schild und Heilabsorption behalten ihre eigene Farbe.** Die rote
Heilabsorption ist das einzige der vier, das „Achtung" sagen soll, und eine
klassenfarbene Warnung ist keine.

Der Haken hängt am Feld `klassenfarbe`, das die alten Arten schon haben — kein
zweites `heilKlassenfarbe` daneben. Dass er nur die Hälfte färbt, steht in der
Beschriftung, sonst sieht es nach einem Fehler aus.

**Die Klassenfarbe ersetzt den Farbton, nicht das Alpha.** Wer die Vorschau auf
halbe Deckung gestellt hat, will sie auch in Klassenfarbe halb durchsichtig —
sonst legt sich ein deckender Balken über das Leben, sobald man den Haken setzt.

### Ein Deckkraftregler für alle vier

0 bis 100, wie `glanzStaerke`, `schattenStaerke` und `flutStaerke` — dieselbe
Einheit wie überall in Sana.

Er **multipliziert** das Alpha der vier Farbwähler, er ersetzt es nicht. Dann
bleiben die Verhältnisse der Lagen zueinander erhalten: wer alles herunterzieht,
behält die Heilabsorption kräftiger als den Schild. Ein Regler, der setzte,
machte vier Alphawähler zu Reglern, die nichts tun.

### Die Farben sind aus der Geometrie heraus

Sie hängen jetzt am **Charakter**, und der wechselt öfter als die Größe eines
Knopfes. Stünden sie weiter in `Stellen`, bliebe die Vorschau beim
Charakterwechsel in der Farbe des Vorgängers — genau die Sorte Fehler, die man
erst im Schlachtzug sieht. `Faerben` läuft darum bei jedem Füllen mit, und ein
eigener Prüfabschnitt (6c) stellt den Wechsel her.

### Zwei Anmerkungen zur Prüfung

Die Farbtabelle der Attrappe trägt sechs Klassen, und `WARRIOR` ist keine davon
— der erste Entwurf von 6c hat deshalb über sich selbst gemeldet. Verglichen
wird jetzt Priester gegen Druide, und zwar am **grünen** Kanal: beide haben
rot = 1, und ein Vergleich darauf sähe keinen Unterschied.

Fünf Gegenproben, alle beißend. Die aufschlussreichste ist M14 („Deckkraft setzt
statt zu multiplizieren"): sie fällt über *zwei* Behauptungen, weil ein Setzer
auch die Klassenfarben-Probe kippt — das Alpha kommt dann nicht mehr aus dem
Farbwähler.

---

## 0.46.0 — Die Reaktionsfarbe

„für den Namenstext noch einen Automatismus der je nach Verhalten des Mobs
färbt NPC freundlich grün, neutral gelb, aggro rot."

### Nichts davon ist nachgebaut

`UnitSelectionColor(einheit)` ist genau diese Farbe, und sie gehört dem Client:
freundlicher NPC grün, neutral gelb, feindlich rot, freundlicher Spieler blau —
samt der Sonderfälle einzelner Spielmodi. Blizzard selbst benutzt sie für den
Namen in den eigenen Gruppenrahmen
(`Blizzard_UnitFrame/Shared/CompactUnitFrame.lua`,
`CompactUnitFrame_UpdateName`) und auf den Namensplaketten.

Sie gibt **vier gewöhnliche Zahlen**, keinen Geheimwert: in
`UnitDocumentation.lua` steht an ihr kein `SecretReturns` und kein
`SecretWhen…`, nur `SecretArguments = "AllowedWhenUntainted"` — ein Addon darf
ihr also keinen geheimen Einheitentoken reichen, und Sana reicht immer einen
gewöhnlichen. Eine eigene Farbtabelle nach `UnitReaction` wäre eine Abschrift
gewesen, die beim ersten neuen Spielmodus falsch liegt.

### Ein Haken, und die Klasse geht vor

Das neue Feld heißt `reaktionsfarbe` und steht **neben** `klassenfarbe`, nicht
statt ihr. Beide Haken dürfen zugleich sitzen: dann bekommt ein Spieler seine
Klassenfarbe und ein NPC die Gesinnungsfarbe — ein NPC hat keine Klasse, also
greift dort der zweite Zweig. Das ist Blizzards Reihenfolge, wo
`colorNameWithClassColor` vor `colorNameBySelection` steht.

**Eine Weiche und nicht zwei Blöcke.** Zwei getrennte `if` hätten die Gesinnung
über die Klassenfarbe geschrieben, weil der zweite gewinnt — ein Heiler hätte
seine Gruppe gelb gesehen, sobald beide Haken sitzen. Der Trockenlauf stellt
genau diesen Fall her (Abschnitt 4, beide Haken, einmal `player` und einmal ein
NPC), und zwei Mutationen prüfen jede Hälfte der Weiche einzeln.

Der Haken gilt für dieselben vier Arten wie die Klassenfarbe. Der
Fähigkeitenbalken bekommt ihn nicht — ein Balken, der sich nach der Gesinnung
färbt, könnte nicht zugleich Wirken von Kanalisieren unterscheiden —, und die
Heilvorschau hat ihren eigenen.

### „Aggro rot" ist Blizzards Zusatzregel

Ein feindlicher Mob ist über die Gesinnung ohnehin rot. Gemeint ist der
**neutrale**, der gerade kämpft: steht die Einheit auf einer Bedrohungsliste und
ist nicht freundlich, wird sie rot. Drüben heißt das
`IsOnThreatList(threatStatus)`, und das ist nichts weiter als
`threatStatus ~= nil`.

**Hier steht dieser Vergleich hinter `W.Lesbar`**, und nur darum ist er erlaubt:
`UnitDetailedThreatSituation` ist `SecretWhenUnitThreatValuesRestricted`, und
ein Vergleich auf einem Geheimwert ist genau das, was `Kern/Werte` verbietet.
Ist der Status geheim, gilt „nicht auf der Liste" — dann bleibt es bei der
Gesinnung. Das ist die vorsichtige Antwort: sie färbt nichts rot, was
vielleicht gar nicht kämpft.

Die Regel steht **vor** der Gesinnungsfarbe, sonst gewinnt bei einem neutralen
Mob im Kampf das Gelb.

### Eine Lua-Falle, diesmal vorher gesehen

Der `W.Ruf` auf `UnitIsFriend` steht in seiner **eigenen Zeile**. Hätte er
direkt in `W.Bool(…)` gestanden, hätte seine zweite Rückgabe die *Vorgabe* von
`W.Bool` gefüllt — dieselbe Falle wie bei `W.Ruf` und `UnitCastingInfo` in
0.43.0, nur anders herum.

### Zur Prüfung

`Pruefung/reaktion_dry.lua`, acht Abschnitte, und zwölf Mutationen, die alle
beißen. Drei Dinge daran sind erwähnenswert:

**Die Attrappe musste genauer werden, nicht großzügiger.** Die Stube gibt
`welt.klasse` für *jede* Einheit heraus — damit wäre „die Klasse geht vor" nicht
von „es gibt keine Klasse" zu unterscheiden gewesen. Der Lauf führt darum eine
Liste, welche Einheitentoken NPCs sind, und `UnitClassBase` gibt für die nil,
so wie im Spiel.

**Stellen und dann Füllen.** Der erste Entwurf hat nur gefüllt und beim zweiten
Durchgang die Farbe des *vorigen* Teils gemessen: `I.Loesen` legt es in den
Vorrat, `I.Anlegen` nimmt dasselbe wieder heraus. Der Fehler lag in der Prüfung,
nicht im Code — aber er hätte als Fund durchgehen können.

**Eine Mutation war untauglich.** `if true then` statt der Weiche ändert nichts
Beobachtbares: sind beide Haken aus, färbt die Weiche mit `eintrag.farbe`, und
genau die steht nach `I.Stellen` schon da. An ihre Stelle sind die zwei
halbierten Weichen getreten, und die beißen beide.

### Was nur im Spiel messbar ist

- Ob die Gesinnungsfarben auf **Forever** dieselben vier sind wie auf Midnight.
  Die API ist in beiden Clients dokumentiert, die Farbwerte stehen nirgends in
  Lua — sie kommen aus der Maschine.
- Ob die Bedrohungsregel im Schlachtzug greift oder der Status dort geheim ist.
  Greift sie nicht, bleibt ein neutraler Mob im Kampf gelb; das ist der
  vorsichtige Fall und kein Fehler, aber es ist der Unterschied zwischen „tut
  nichts" und „tut das Falsche", und nur das Auge sieht ihn.
- Ob „Reaktionsfarbe (NPC)" als Beschriftung genügt oder ein Hinweis darunter
  gehört. Im Designer zeigt die Vorschau den eigenen Charakter — einen Spieler
  —, der Haken hat dort also nie eine sichtbare Wirkung.

### Offene Schuld

Unverändert aus 0.45.0: Überlauf-Glanz für Schild und Heilabsorption,
Profilschlüssel ohne Nachnamen auf Forever, die Designer-Vorschau horcht nicht
aufs Spiel, der Beispielsatz als Breitenprobe ist geschwächt. Dazu neu: die
Reaktionsfarbe gilt nicht für die Quelle `klasse` — ein Textindikator mit dieser
Quelle zeigt seinen festen Text in Klassenfarbe und bleibt bei einem NPC bei
`eintrag.farbe`. Das ist kein Versehen, aber auch keine Entscheidung, die
jemand gefordert hat.

---

## 0.47.0 — Das Porträt bekommt eine Form

„wir werden uns jetzt alle Indikatoren nacheinander ansehen und sie falls
notwendig ein wenig erweitern der erste Indikator ist das Portrait (charakter)
wäre schön wenn man hier noch etwas gestalten könnte."

Drei Dinge, die an der **vorhandenen** Textur hängen: keine zweite Region je
Knopf, kein eigener Takt, nichts, was im Kampf angelegt werden müsste. Der
bestellte Ring in Klassenfarbe braucht genau das und kommt darum in 0.48.0.

### Form: eckig, abgerundet, rund

Sana setzt beim Holen des Bildes `disableMasking = true` — Blizzards eigene
Maske ist abgeschaltet, das Bild war eckig. Jetzt hängt auf Wunsch eine eigene
Maske daran, und zwar über `Kern/Aussehen.A.Teilmaske`.

**Warum eine neue Funktion und nicht `A.Maske`.** Die deckt den ganzen
Elternrahmen ab (`SetAllPoints`) und hält genau *eine* Maske je Rahmen — ein
Indikator ist aber nur ein Stück des Knopfes, und mehrere Stücke desselben
Knopfes brauchen verschiedene Formen. Die neue Maske hängt darum an der
**Region** und wird an ihr gemerkt. Sie ist Kind des Rahmens (`CreateMaskTexture`
gibt es nur dort), ihre Punkte zeigen aber auf die Region — dasselbe Muster wie
bei der Dispelflut, eine Ebene tiefer.

**Zwei Formen, zwei Wege, und beide mit Grund:**

| | |
|---|---|
| „Abgerundet" | Sanas `RundNN`-Masken, Radius 0–16 in Rahmeneinheiten. Eine Neun-Teile-Maske: die Ecken behalten ihre Größe, die Mitte wird gedehnt — bei jeder Kantenlänge gleich stark abgerundet, und **nicht rund**, sobald die Kante mehr als 32 Einheiten beträgt. |
| „Rund" | Blizzards eigene Kreismaske `Interface\CharacterFrame\TempPortraitAlphaMask`. Eine Grafik ohne Slice-Margins, als Ganzes gedehnt, also bei **jeder** Größe ein Kreis. |

Blizzards Maske ist belegt an ihrem eigenen Gebrauch — `Blizzard_AdventuresPuck.xml:21`,
`AzeriteEmpoweredItemPowerMixin.xml:92`, `GamepadReticle.xml`,
`CommunitiesList.xml`, in beiden Bäumen —, immer mit
`hWrapMode`/`vWrapMode = CLAMPTOBLACKADDITIVE`. Genau so setzt Sana sie, und der
Trockenlauf prüft beide Wrap-Modi: ohne das wäre „gesetzt wie Blizzard" nicht von
„irgendwie gesetzt" zu unterscheiden.

Mit Sanas Masken allein wäre ein 60 Einheiten großes Porträt nicht rund zu
bekommen; mit Blizzards allein gäbe es keine Zwischenstufe.

### Zoom, und warum nur für das Einheitenbild

Blizzards Porträtbilder haben Luft am Rand; bei 26 × 26 Bildpunkten ist das viel.
Der Regler zieht den Ausschnitt je Seite um 0 bis 30 Prozent enger — das Modul
fasst `SetTexCoord` ohnehin an.

**Beim Klassensymbol gilt er nicht.** Dort steht der Ausschnitt schon in
`CLASS_ICON_TCOORDS`, und ein Zoom darauf schnitte die Nachbarklassen der
Streifengrafik an — vierzehn Symbole auf einer Datei. Der Designer zeigt den
Regler darum nur bei der Quelle „Porträt", und im Modul steht derselbe Riegel noch
einmal: ein Feld lässt sich von Hand verbiegen. **Im Rückfall gilt er wieder**,
denn dort steht das Einheitenbild und nicht die Streifengrafik.

### Grau bei tot oder offline

`SetDesaturated` trägt `SecretArguments = "AllowedWhenTainted"`
(`SimpleTextureBaseAPIDocumentation.lua:417-426`) — ein Addon darf ihr sogar
einen **Geheimwert** reichen. Gelesen wird hier trotzdem, und zwar weil zwei
Bedingungen zu *verknüpfen* sind: ein „oder" auf einem Geheimwert wirft. Beide
Marken tragen keine Geheimmarke (`UnitIsDeadOrGhost:1931-1943`,
`UnitIsConnected:1855-1867`).

Ist eine davon doch unlesbar, gilt „nein" und das Bild bleibt farbig. Ein graues
Porträt heißt „da ist nichts zu heilen", und das darf nicht geraten werden.
`UnitIsConnected` gibt true, **solange** verbunden — entfärbt wird das Gegenteil,
und die Vorgabe ist darum true.

Die **Designer-Vorschau bleibt farbig**: ohne Charakter gibt es nichts zu fragen,
und ein graues Beispiel sähe aus wie ein Fehler.

### Die Reihen hängen an der QUELLE, nicht an der Art

Das Porträt ist keine eigene Indikatorart, sondern eine Quelle der Art „Symbol" —
zwei davon. Der Designer fragt darum `IstPortrait`, und die Liste der
Quellennamen kommt aus `Module/Portrait.ORDNUNG` und steht nicht ein zweites Mal
dort (Regel 8): mit einer dritten Quelle wären sonst beide zu ändern, und genau
so eine wird vergessen. Gefragt wird zur **Laufzeit** — welche Datei zuerst lädt,
soll das nicht entscheiden.

**Das ist der Teil, der still schiefgehen könnte**, und er hat eine eigene
Gegenprobe: wer nach der *Art* fragt statt nach der *Quelle*, zeigt die vier
Porträtreihen jedem Symbol. `designer_dry` prüft darum ausdrücklich, dass ein
Symbol mit der Quelle „fest" sie **nicht** hat.

### Lösen räumt jetzt drei Spuren

Dasselbe Argument wie beim Ausschnitt seit 0.22.0: das Teil geht in den Vorrat
von `Rahmen/Indikator`, und was dort liegenbleibt, trägt der nächste Mieter. Ein
Statustext mit rundem Loch oder grauer Schrift sieht aus wie „Indikator kaputt"
und lässt sich nur im Vorrat erklären. Die Maske wird dabei **abgenommen**, nicht
gelöscht — Masken lassen sich in WoW so wenig wegwerfen wie Texturen.

Dasselbe beim **Wechsel der Form** am laufenden Teil: wer von rund auf eckig
stellt, bekommt die Maske ab, nicht liegen gelassen.

### Zur Prüfung

Fünf neue Abschnitte in `Pruefung/portrait_dry.lua` (12–16), zwölf Mutationen,
alle beißend. `SetDesaturated` ist neu in der Attrappe, mit Belegstelle im
Kommentar und ohne Getter: `IsDesaturated` trägt
`RequiresScriptObjectDesaturationAccess` mit `FailureMode = "ReturnWithError"` —
wer den Wert lesen will, soll es am aufgezeichneten Feld tun und nicht an einer
Funktion, die das Spiel nicht hergibt.

Die aufschlussreichste Gegenprobe ist „Zoom auch beim Klassensymbol": sie fällt
über die Behauptung, dass der Ausschnitt eines Priesters genau der aus
`CLASS_ICON_TCOORDS` ist — eine Zahl, die im Lauf seit 0.22.0 steht und jetzt
einen zweiten Zweck bekommt.

### Was nur im Spiel messbar ist

- **Ob „rund" bei 26 × 26 wirklich rund aussieht** und ob die abgerundete Form
  bei kleinen Porträts überhaupt zu erkennen ist. Die Maskengrafik ist 32 × 32;
  was eine Neun-Teile-Maske auf 26 Einheiten macht, sieht nur das Auge.
- **Ob der Zoom das Gesicht trifft.** Blizzards Porträtausschnitt ist nicht
  mittig zentriert; 30 Prozent könnten das Kinn abschneiden.
- **Ob ein entfärbtes Porträt neben einem entfärbten Knopf noch zu
  unterscheiden ist** — außer Reichweite blendet Sana den ganzen Knopf ab, und
  zwei Grautöne übereinander sind vielleicht einer zu viel.

### Offene Schuld

Neu: **der Ring fehlt** (0.48.0). Er braucht einen eigenen Rahmen über der
Porträt-Textur, und der will beim Anlegen des Teils entstehen — `SetAllPoints`
auf einem Kind eines geschützten Knopfes ist im Kampf gesperrt. Alles übrige aus
0.46.0 unverändert.

---

## 0.47.1 — Das Fenster war rechts abgeschnitten

Gemeldet mit Bildschirmfoto: in den Eigenschaften des Designers lag der zweite
Regler jeder Reihe unter dem Rollbalken, und die Zahl dahinter war weg.

### Was falsch war

Beide Spalten der Designerseite liegen seit 0.21.0 in einem `F.Rollfach`. Dessen
**Sichtfenster ist um die Balkenspur schmaler als die Spalte** — zwanzig
Einheiten. `F.Rollfach` misst das selbst und schreibt die Zahl beim Anlegen nach
`inhalt._sanaBreite`; jeder Baustein, der danach eingehängt wird, rechnet damit.

Der Designer setzte sie unmittelbar danach wieder auf die **Spaltenbreite**:

```lua
    linksFach._sanaBreite = LINKS_BREITE
    rechtsFach._sanaBreite = RECHTS_BREITE
```

Das waren zwanzig Einheiten zu viel. Die halbe Breite `HALB`, nach der die zwei
Bedienelemente einer Reihe nebeneinander stehen, wurde ebenfalls aus der
Spaltenbreite gerechnet. Die rechte Hälfte lief damit genau um die Balkenspur
über den sichtbaren Rand hinaus.

### Was jetzt gilt

`F.RollfachBreite(breite)` in `Oberflaeche/Fenster.lua` gibt an, **was in einem
Rollfach dieser Breite wirklich Platz hat** — eine Stelle, an der der Abzug
steht. Der Designer leitet `RECHTS_INHALT` und `LINKS_INHALT` daraus ab und baut
jeden Baustein nach diesen; `RECHTS_BREITE` und `LINKS_BREITE` gelten nur noch
für den Halter und den Aufruf von `F.Rollfach`.

Die beiden überschreibenden Zeilen sind weg. Die Zeile im Fach

```lua
    inhalt._sanaBreite = inhalt:GetWidth()
```

trägt jetzt den Vermerk, dass sie **gemessen und nicht gerechnet** ist und wer
sie von außen überschreibt, sich genau diesen Riegel wegnimmt.

### Der eigentliche Fund: es gab keine Behauptung über eine Breite

Einunddreißig Durchläufe in sechs Welten, und der Fehler saß ein ganzes
Hauptversionsschritt-Fenster lang unbemerkt. Der Grund ist einfach: im ganzen
Prüfgerüst stand **keine einzige Behauptung über eine Breite**. `SpaltePruefen`
in `Pruefung/designer_dry.lua` maß die Höhe der Spalte gegen die nutzbare Höhe,
die Reihenhöhen, die Seitenhöhen — die senkrechte Richtung war dicht, die
waagerechte offen.

Neu ist `BreitePruefen`, aufgerufen an **jedem** Messpunkt, an dem bisher nur die
Höhe geprüft wurde (Abschnitte 4, 5 und 14, in beiden Welten und in allen
Laschen). Zwei Riegel:

1. **Jedes sichtbare Bedienelement endet innerhalb des Sichtfensters.** Der Ort
   kommt aus `GetPoint` des Elements, die Breite aus `GetWidth`, der Platz aus
   `rechtsFach._sanaBreite`. Keine Zahl aus `Oberflaeche/Designer.lua` steht in
   der Prüfung — hätte dort eine gestanden, wäre sie mit dem Fehler mitgewandert
   und die Prüfung grün geblieben. Dieselbe Lehre wie bei `NUTZBAR = 372` in
   0.21.0.
2. **Die gemeldete Inhaltsbreite ist die gemessene.** Das fängt genau den Griff,
   der den Fehler überhaupt unsichtbar machte: wer dem Fach eine Breite
   aufzwingt, nimmt der ersten Behauptung ihren Maßstab.

### Zur Prüfung

Fünf Gegenproben (`gegen49.py`), alle wie behauptet:

| Mutation | |
|---|---|
| `HALB` wieder aus `RECHTS_BREITE` (der Stand bis 0.47.0) | rot |
| `RECHTS_INHALT` ohne Balkenabzug | rot |
| Dem Fach die Spaltenbreite aufzwingen | rot (zweiter Riegel) |
| `F.RollfachBreite` zieht nichts ab | rot |
| `F.RollfachBreite` zieht **zu viel** ab | **grün, und das ist richtig** |

Die letzte ist keine Nachlässigkeit, sondern die Gegenrichtung: eine Spalte,
die schmaler bleibt als ihr Fenster, ist kein abgeschnittenes Bild. Die
Behauptung ist eine Grenze und kein Gleichheitszeichen, und diese Zeile hält
fest, dass sie das bleiben soll.

### Offene Schuld

Unverändert: **der Ring in Klassenfarbe** um das Porträt (0.48.0). Dazu neu aus
derselben Meldung: **für die Größe eines Porträts sind zwei Regler für Breite und
Höhe nicht das Richtige** — dort gehört ein Größenregler hin.

---

## 0.48.0 — Ein Regler für die Größe

Aus derselben Meldung wie 0.47.1: „für die Vergrösserung sind Breiten- und
Höhenregler nicht sinnvoll, da gehört ein Vergrößern-Regler hin."

Richtig. Ein Symbol ist quadratisch — eine Porträttextur, ein Klassensymbol, ein
Dispelbild. Zwei Regler können dort nur verzerren.

### Was sich ändert

Für die Art **Symbol** steht in den Eigenschaften jetzt eine Reihe **Größe** mit
einem Regler. Die beiden Regler **Breite** und **Höhe** sind dort weg; alle
anderen Arten behalten sie.

Die beiden Reihen schließen sich gegenseitig aus, und zwar über eine einzige
Weiche:

```lua
local MasseGilt = Ohne(Oder(IstAlteArt, IstFaehigkeiten), IstSymbol)
```

`Ohne(a, b)` ist das Gegenstück zum vorhandenen `Oder(a, b)` und aus demselben
Grund da: zwei Reihen bieten **dasselbe Feldpaar** verschieden an, und stünden
beide, wären es drei Regler auf zwei Felder.

**Der Fähigkeitenbalken behält beide Achsen, und das ist keine Nachlässigkeit.**
Bei ihm bedeutet Breite 0 „so breit wie der Knopf" und Höhe 0 „die Vorgabehöhe
eines Balkens" — nicht „so hoch wie der Knopf". Die Achsen bedeuten
Verschiedenes, und ein Größenregler wäre dort falsch, nicht nur knapper. Fläche
und Rahmen sind ebenfalls keine Quadrate.

### So macht es auch der eigene Vorgänger

Kein geratenes Verhalten: `size-square` in dort
ist ein Regler, dessen Rückruf `{wert, wert}` schreibt, und das Porträt nimmt
dort genau diesen (dort, `["portrait"] = {…
"size-square" …}`). Sein `SetDBValue` zeigt `sizeTable[1]` — die Breite.

### Die Vorlage behält `breite` und `hoehe`

Kein neues Feld. Drei Gründe:

- `Rahmen/Indikator` rechnet weiter mit zwei Achsen (der Balken braucht sie).
- Das **Ziehen auf der Vorschau** setzt weiter beide — daran ändert sich nichts.
- Ein Eintrag, der schon 26 × 20 steht, soll beim Öffnen der Seite nicht anders
  aussehen als vorher.

Der Regler **zeigt** die Breite und **zieht die Höhe nach**, genau wie
`SetDBValue` des Vorbilds. Ein Symbol mit altem Seitenverhältnis wird darum erst beim ersten
Schieben quadratisch. Stillschweigend etwas umzuschreiben, was der Nutzer
eingestellt hat, wäre schlimmer als ein Regler, der beim ersten Anfassen
gleichzieht.

### Zur Prüfung

Abschnitt 5 in `Pruefung/designer_dry.lua` prüft die Weiche **in beiden
Richtungen** für alle sieben Arten: `Breite`/`Höhe` da und `Größe` weg (Text,
Fläche, Rahmen, Fähigkeitenbalken), `Größe` da und `Breite`/`Höhe` weg (Symbol),
alle drei weg (Heilvorschau, Auren).

Neu ist Abschnitt 16, der prüft, was der Regler **tut** — das ist der Teil, der
still schiefgehen könnte, denn ein Regler, der nur `breite` schreibt, sieht aus
wie ein Größenregler und verzerrt das Bild weiter:

- Er schreibt **beide** Felder, auf denselben Wert.
- Er zeigt die **Breite**, auch wenn die Höhe davon abweicht.
- Seine Grenzen kommen aus `V.FELDER` und sind nicht abgeschrieben — gemessen am
  Regler, verglichen gegen das Feld.

Sechs Gegenproben (`gegen50.py`), alle beißend: Höhe nicht nachgezogen, falsches
Feld nachgezogen, Regler am Feld `hoehe`, Maßreihe gilt auch für Symbole,
Größenreihe gilt jeder Art, `Ohne()` gibt `a` unverändert durch.

### Was nur im Spiel messbar ist

Ob ein Symbol, das bisher 26 × 20 stand, nach dem ersten Schieben auf 26 × 26
dort noch passt, wo es hing — der Anker bleibt, die Höhe wächst nach unten oder
oben, je nach Punkt.

### Offene Schuld

Unverändert: **der Ring in Klassenfarbe** um das Porträt. Er braucht einen
eigenen Rahmen über der Porträt-Textur, und der will beim Anlegen des Teils
entstehen — `SetAllPoints` auf einem Kind eines geschützten Knopfes ist im Kampf
gesperrt.

---

## 0.48.1 — Die Klassenfarben nachgeschlagen

Auftrag: die genauen Farbcodes recherchieren und unsere korrigieren, wo sie
abweichen.

### Erst der Befund: Sana schreibt keine Klassenfarbe auf

Alle drei Stellen, die eine Klassenfarbe brauchen — `Rahmen/Indikator.lua`,
`Module/Lebensbalken.lua`, `Oberflaeche/Stil.lua` — lesen `RAID_CLASS_COLORS` aus
dem Client. Damit ist nichts zu korrigieren: was der Client sagt, gilt.

Und das ist auch die einzige richtige Antwort, denn **Blizzards eigene Datei
trägt die Zahlen gar nicht.** `Blizzard_SharedXML/ClassColors.lua`, in beiden
Quellbäumen zeichengleich:

```lua
for i, className in ipairs(classes) do
    RAID_CLASS_COLORS[className] = C_ClassColor.GetClassColor(className)
end
```

In keinem der beiden Bäume steht eine einzige Klassenfarbe als Zahl oder als
Hexwert — gesucht nach allen vierzehn in Frage kommenden Werten, null Treffer.
Sie liegen in den Clientdaten (`ChrClasses.db2`). Nachgeschlagen sind sie darum
in der Dokumentation (`warcraft.wiki.gg/wiki/Class_colors`), und zwar als
**0-255-Werte** — das ist die Form, in der der Client sie hält.

Nebenbei aus derselben Datei: Blizzards Klassenliste enthält **`ADVENTURER` und
`TRAVELER`**. Für die beiden gibt es keine dokumentierte Farbe; sie bleiben
draußen, statt geraten zu werden.

### Was abwich: der Mönch, und zwar in der Attrappe

Die einzigen aufgeschriebenen Klassenfarben im ganzen Baum standen in
`Pruefung/stube.lua` — sechs Klassen, auf zwei Stellen gerundet. Eine davon war
**falsch, nicht nur gerundet**:

| | Attrappe bis 0.48.0 | Client |
|---|---|---|
| Mönch | `0 / 1 / 0.59` = **00FF96** | **00FF98** = `0 / 1 / 0,596` |

`00FF96` ist die Farbe **vor Dragonflight**; seit Patch 10.0.0 ist der Mönch
`00FF98`. Die übrigen fünf stimmten auf zwei Stellen.

### Was jetzt gilt

- **Die Attrappe trägt alle dreizehn Klassen**, jede als `x/255` mit dem Hexwert
  im Kommentar daneben. Geteilt und nicht gerundet: `0.49` ist eine Abschrift,
  `124/255` ist die Zahl — und `C_ClassColor.GetClassColor` gibt genau die
  geteilte heraus (die „präziseren normalisierten Werte“ aus Patch 8.1.5).
- **Drei weitere Abschriften richtiggestellt**, die auf zwei Stellen gerundet
  waren: zwei Erwartungen in `Pruefung/stil_dry.lua` und eine in
  `Pruefung/aggro_dry.lua` (`0,49` lag `0,004` daneben und wäre an der neuen,
  genauen Zahl durchgefallen — sie ist dabei rot geworden, wie sie soll).
- **Nur `r`, `g`, `b` in der Attrappe.** Im Spiel sind die Einträge
  ColorMixin-Objekte mit `colorStr` und `GenerateHexColor`; Sana liest
  ausschließlich die drei Felder, und eine Attrappe, die mehr kann als gebraucht
  wird, wäre eine Behauptung über das Spiel, die kein Lauf prüft.

### Der Beifang: der Kommentar über die Dämpfung war falsch

`Oberflaeche/Stil.lua` dämpft die Akzentfarbe, wenn sie zu hell ist (Rec. 601,
Schwelle 0,72), und nannte als Beispiele „Priester weiß, **Magier** hellblau“.
Mit den echten Farben nachgerechnet trifft es den Magier **nicht**: `3FC7EB`
kommt auf 0,637 — und auch mit dem alten `69CCF0` wären es nur 0,700 gewesen.
Der Satz stimmte also nie.

Wirklich gedämpft werden genau drei:

| | Helligkeit | Deckkraft |
|---|---|---|
| Priester `FFFFFF` | 1,000 | 0,72 |
| Schurke `FFF468` | 0,907 | 0,79 |
| Jäger `AAD372` | 0,736 | 0,98 |

Der Jäger liegt zwei Hundertstel über der Schwelle; sichtbar ist das nicht. Die
Schwelle bleibt unverändert — sie zu verschieben wäre eine Gestaltungsfrage und
keine Korrektur.

### Zur Prüfung

Zwei neue Abschnitte in `Pruefung/stil_dry.lua`:

1. **Das Instrument zuerst:** alle dreizehn Farben der Attrappe gegen die
   0-255-Werte der Dokumentation. Hier steht die Liste **ein zweites Mal**, und
   das ist der einzige Ort, an dem das richtig ist: ein Instrument kann sich
   nicht selbst belegen, und eine Prüfung, die ihre Zahlen aus der Tabelle holt,
   die sie prüft, ist mit sich einig und weiß nichts. Die Toleranz ist eine
   Viertelstufe — geteilt werden muss es, gerundet darf es nicht sein.
2. **Wen die Dämpfung trifft, namentlich.** Die Schwelle nachzurechnen wäre
   tautologisch (dieselbe Formel zweimal); die drei **Namen** sind eine
   Behauptung über die Welt. Gefahren mit *einem* Laden und `St.AkzentNeu()`
   dazwischen — denselben Wegen, die `Sana.lua` bei `PLAYER_LOGIN` geht.

Acht Gegenproben (`gegen51.py`), alle wie behauptet — darunter die, die 0.48.1
ausgelöst hat: Mönch zurück auf `00FF96` wird jetzt rot. Dazu Druide gerundet,
eine Klasse fehlt, Magier so hell wie der Priester, Schurke dunkel, Schwelle auf
0,74, Helligkeitsgewichte vertauscht, Dämpfung abgeschaltet.

### Offene Schuld

Unverändert: **der Ring in Klassenfarbe** um das Porträt.

---

## 0.49.0 — Die Zauberränge

Gemeldet: „bei der Zauberliste der Klickzauber fehlen die Ränge." Auf Forever
stand damit sechsmal „Heilung" untereinander, und kein Eintrag war vom anderen zu
unterscheiden.

### Nicht nur die Liste — auch der Makrotext

Das war der zweite, unsichtbare Teil desselben Fehlers. Sana wirkt über
Makrotext, und `/cast Heilung` nimmt **immer den höchsten Rang**. Eine Liste, die
Ränge zeigt und dann einen anderen wirkt, wäre schlimmer als eine ohne Ränge —
also bekommt der Makrotext den Rang mit:

```
/cast [@mouseover,nodead] Heilung(Rang 2)
```

An der Datenbank ändert sich **nichts**: dort steht weiter nur die `actionID`, und
die ist auf einem Client mit Rängen je Rang eine **eigene** Kennung — der Rang
steckt also schon darin. Den Untertitel mitzuspeichern wäre eine zweite Stelle,
die veraltet.

### Nicht gefragt, ob der Client Ränge hat

Das ist der ganze Trick: gefragt wird nach dem **Untertitel** eines Zaubers, und
ein Client mit Rängen antwortet mit einem. Auf Midnight ist er leer, und dann
bleibt alles, wie es war — keine Weiche, keine Clientabfrage.

Der eigene Vorgänger trägt für dasselbe eine Tabelle von Rangmustern für **neun
Sprachen** (dort, `MATCH_PATTERN`/`FORMAT_PATTERN`, „Rang (%d+)",
„Rango (%d+)", „等級 (%d+)" …). Die braucht hier niemand: der Untertitel kommt
schon übersetzt.

### Die Form kommt von Blizzard, und zwar für genau diesen Zweck

`Blizzard_SpellBookItem.lua:628` (Forever) / `:618` (retail), im Zweig *„Macro
frame is open, so chat link inserts spell name into macro text"*:

```lua
if subName and strlen(subName) > 0 then
    ChatFrameUtil.InsertLink(spellName.."("..subName..")")
else
    ChatFrameUtil.InsertLink(spellName)
```

Dieselbe Regel, dieselbe Form, derselbe Zweck. Dazu nennt die Doku
`name(subtext)` ausdrücklich als eine der Gestalten eines `SpellIdentifier`.

**Eine Form für Anzeige und Makro, nicht zwei.** Ein graues
`|cff777777(Rang 4)|r` sieht in der Liste besser aus — so macht es der Vorgänger —,
wäre aber eine zweite Schreibweise derselben Sache, und die Liste zeigte dann
nicht mehr, was wirklich gewirkt wird.

### Zwei Wege zum Rang, und beide werden gebraucht

| | |
|---|---|
| `SpellBookItemInfo.subName` | der Wert aus dem Buch — zuerst |
| `C_Spell.GetSpellSubtext(kennung)` | nachgefragt, wenn der Buchwert leer ist |

Beide können leer sein, und das steht so in der Doku: *„May be empty if spell's
data isn't loaded yet; Listen for SPELL_TEXT_UPDATE event, or use SpellMixin to
load asynchronously"*. Zwei Versuche sind besser als einer. Einen dritten —
`SpellMixin` mit `ContinueOnSpellLoad` — gibt es nicht: das wäre eine zweite
Aufschiebemechanik neben der Kampfaufschiebung, und für eine Beschriftung ist
sie es nicht wert.

`GetSpellSubtext` ist `MayReturnNothing` („Returns nil if spell is not found"),
also `W.Ruf`. Nach außen sind **leer** und **nichts** dasselbe: kein Rang.

### Zur Prüfung

Der Rang wird an **drei** Stellen gemessen, und alle drei gehören dazu — die
Liste könnte ihn tragen und das Menü ihn wegwerfen:

- `Pruefung/voll_dry.lua` 7b3a: `Z.Zauberliste` — Rang aus dem Buch (2061) und
  Rang nachgefragt (2060), dazu Flutwelle **ohne** Rang; ein Client ohne
  `GetSpellSubtext`; und der Vertrag von `Z.Untertitel` mit seinen **drei**
  Antworten (Untertitel, leer, nichts).
- `Pruefung/voll_dry.lua` 7b3: derselbe Text im **gebauten Menüeintrag**, neben
  dem Symbol.
- `Pruefung/rahmen_dry.lua` 6b und 6b2: der **Makrotext** am Knopf, mit und ohne
  `GetSpellSubtext`.

Die Attrappe trägt dafür `subName` je Bucheintrag (`e.rang`) und
`C_Spell.GetSpellSubtext` mit **drei** Antworten statt zwei — eine Attrappe, die
für eine unbekannte Kennung höflich `""` gäbe, nähme der Prüfung den Unterschied
zwischen „kein Rang" und „kein Zauber".

Neun Gegenproben (`gegen52.py`), alle wie behauptet. Zwei davon haben während des
Baus zugeschlagen: „leerer Untertitel gilt als Untertitel" blieb zuerst **stumm**,
weil `Z.VollerName` ein `""` ohnehin abfängt — daraufhin ist die Behauptung auf
`Z.Untertitel` selbst dazugekommen. Und eine Mutation der **Attrappe** („gibt `""`
statt nichts") bleibt mit Absicht grün: Sana behandelt beide Fälle gleich.

### Was nur im Spiel messbar ist

- **Ob der Rang gleich nach dem Anmelden dasteht.** Die Doku sagt, der Untertitel
  kann leer sein, solange die Zauberdaten nicht geladen sind. Trifft das zu,
  steht im Makrotext kurzzeitig der blanke Name — also der höchste Rang. Alle
  späteren Anwendungen holen ihn nach. Zeigt sich das im Spiel, ist die Antwort
  ein Lauscher auf `SPELL_TEXT_UPDATE`; vorher wäre er Vorsorge gegen eine
  Vermutung.
- **Ob die Liste mit allen Rängen zu lang wird.** Sie ist genauso lang wie
  vorher — vorher waren die Einträge nur nicht zu unterscheiden. Ein Filter „nur
  der höchste Rang" wäre eine Gestaltungsfrage und würde das Herunterwirken
  unmöglich machen, das auf Forever Absicht ist.

### Offene Schuld

Unverändert: **der Ring in Klassenfarbe** um das Porträt.

---

## 0.49.1 — Was beim Porträt nichts zu suchen hatte

Gemeldet mit Bildschirmfoto: „der Portrait-Indikator ist von der Oberfläche nicht
gut konfiguriert, warum sind dort Optionen wie Farbe, Reaktionsfarbe (NPC),
Klassenfarbe verfügbar" — und „dann werden rechts immer noch Werte
abgeschnitten".

### Zwei Haken, die nachweislich nichts taten

`I.Fuellen` reicht einen Eintrag mit **angemeldeter Quelle** sofort an sein Modul
weiter und **steigt davor aus**:

```lua
local eigen = quellen[quelle]
if eigen then
    W.Gelingt(eigen.fuellen, teil, eintrag, charakter, rahmen)
    return
end
```

Der Block, der `klassenfarbe` und `reaktionsfarbe` auswertet, steht **dahinter**.
Für ein Porträt — und für jede andere Quelle mit eigenem Modul — wird er nie
erreicht. Die beiden Haken standen trotzdem da, weil der Designer sie nach der
**Art** einblendete („Symbol"), nicht nach der Quelle. Ein Bedienelement, das
nichts tut, ist schlimmer als keines.

Neu ist **`I.NimmtEinheitenfarbe(art, quelle)`** in `Rahmen/Indikator.lua` — die
Antwort steht dort, wo die Weiche steht. Im Designer ein zweites Mal „außer
Porträt" hinzuschreiben wäre genau die zweite Liste, die beim nächsten Umbau
stehenbleibt.

### Was NICHT wegfällt, und warum

**`farbe` bleibt.** Sie ist nicht tot: `Module/Zustand.lua:216` und
`Module/Auren.lua:437` lesen sie, und beim Porträt färbt sie das **Rückfallbild**
(`Module/Portrait.RueckfallSetzen`) — dasselbe gilt für den **Texturpfad**, der
dort das Rückfallbild *auswählt*. Beides ist an der Beschriftung nicht zu
erkennen, darum steht beim Porträt jetzt eine Zeile darunter:

> Farbe und Texturpfad gelten dem Rückfallbild.

### Warum rechts immer noch abgeschnitten wurde

Die Korrektur aus 0.47.1 stimmte, ließ aber **keinen Spalt**. `F.RollfachBreite`
zog genau die Balkenspur ab — der Inhalt war also exakt so breit wie das
Sichtfenster —, und `F.Regler` setzt seine Zahl rechtsbündig an den rechten Rand
(`TOPRIGHT`, `SetJustifyH("RIGHT")`). Die Zahl endete damit auf der Schnittkante
der ScrollBox und klebte am Balken. Es fehlte Luft, nicht Breite: neu sind sechs
Einheiten (`ROLL_LUFT`), so viel wie jeder andere Baustein zu seinem Nachbarn
hat.

### Zur Prüfung

- `BreitePruefen` misst jetzt **zwei** Dinge: dass jeder Baustein im Fenster endet
  (seit 0.47.1) **und dass keiner auf der Schnittkante klebt**. Gemessen wird,
  *dass* ein Spalt da ist, nicht wie breit er ist — eine Zahl wäre dieselbe
  Abschrift, die schon einmal mit dem Fehler mitgewandert ist.
- Ein neuer Block in Abschnitt 5 stellt ein **echtes Porträt** her und misst beide
  Richtungen: die Porträtreihen sind da, die zwei Haken sind weg, „Farbe" bleibt,
  der Satz zum Rückfallbild steht — und mit einer Quelle ohne eigenes Modul
  kommen die Haken zurück.
- **Dabei kam ein stiller Fehler im Lauf selbst heraus:** `Pruefe(art, soll)`
  setzte nur die Art und maß mit der Quelle, die der Eintrag zufällig gerade
  trug — `aurenEntfernbar`, während ein Kommentar daneben „die Quelle bleibt
  fest" behauptete. Jetzt setzt `Pruefe` beides.

Acht Gegenproben (`gegen53.py`), alle wie behauptet; die letzte („doppelter
Spalt") bleibt mit Absicht grün — die Behauptung ist eine Grenze, kein
Gleichheitszeichen.

### Offene Schuld

Unverändert: **der Ring in Klassenfarbe** um das Porträt. Neu beauftragt und in
Arbeit: **das Fenster in der Größe veränderbar** (0.50.0).

---

## 0.50.0 — Das Fenster lässt sich ziehen

Verlangt: „können wir diesen internen Scrollbereich nicht entfernen und
stattdessen das Hauptfenster scrollbar und in seiner Größe veränderbar
[machen]". Gewählt wurde davon die Fassung, die die inneren Rollfächer stehen
lässt — ein höheres Fenster braucht sie gar nicht erst, und die Indikatorliste
links bleibt stehen, während rechts gerollt wird.

### Was neu ist

Am unteren Rand des Fensters sitzt ein **Strich**. Wer ihn zieht, macht das
Fenster höher oder niedriger; das Maß steht in `SanaDB` und ist beim nächsten
Anmelden wieder da.

Ein Strich und kein Eckdreieck, und das ist Absicht: er sagt, was er tut — hoch
und runter. **Die Breite bleibt fest**, und zwar festgenagelt durch die Grenze
selbst (`SetResizeBounds` bekommt für die Breite zweimal dieselbe Zahl), nicht
durch ein Skript, das sie hinterher zurücksetzt.

### Warum nur die Höhe

Das ist keine Faulheit, sondern der Stand der Bausteine: `Einhaengen()` hängt
jeden Baustein **nur links** an (`TOPLEFT`), seine Breite bekommt er einmal beim
Bauen (`P.Breite(halter, b)`). Ein breiteres Fenster wäre also ein Fenster mit
denselben schmalen Bausteinen darin — wirkungslos und obendrein hässlich. Damit
die Breite mitwächst, braucht **jeder** Baustein ein „neu bemessen"; das sind
vierzehn Stellen und eine eigene Runde. Sie steht unten als offene Schuld.

### Drei Fälle beim Nachrechnen

`F.Rollfach(eltern, hoehe, breite)` nimmt als Höhe jetzt auch eine **Funktion**.
Daraus ergeben sich genau drei Verhaltensweisen, und die Unterscheidung ist die,
mit der das Fach ohnehin gebaut wurde:

| | |
|---|---|
| **Funktion** | „meine Höhe hängt am Fenster" — neu rechnen und setzen (die Laschenfächer, das Fach der Klickseite) |
| **nichts** | „ich hänge an zwei Ankern und messe mich selbst" (die beiden Designerspalten) — die Höhe kommt vom Rahmen, aber die **Rollweite** muss nachgerechnet werden, sonst rollt die Spalte nach dem Ziehen weiter über die alte Sichthöhe |
| **Zahl** | „so hoch und nicht anders" — in Ruhe lassen |

Nachgerechnet wird **während** des Ziehens (`OnSizeChanged`), nicht erst beim
Loslassen: sonst sieht man ein leeres Fenster, bis man die Maus hebt.

### Gemessen, geklemmt, belegt

- **`F.NutzHoehe()` liest jetzt die gezogene Höhe**, nicht mehr die Vorgabe.
  `F.HOEHE` bleibt daneben stehen und ist die **Vorgabe** — zwei verschiedene
  Fragen, und wer die eine mit der anderen beantwortet, misst das Fenster von
  gestern. Die gezogene Höhe gibt `F.InhaltHoehe()` / `F.FensterHoehe()`.
- **Die neue Höhe wird am Rahmen gemessen**, nicht gerechnet: beim Ziehen steht
  die Wahrheit im Rahmen.
- **Geklemmt in beide Richtungen.** Nach unten `MIN_INHALT = 240`; nach oben der
  **gemessene** Bildschirm (`UIParent:GetHeight()` minus Rand) — ein Fenster, das
  unten hinausläuft, lässt sich nicht mehr zuziehen. Geklemmt wird auch beim
  **Lesen** aus der Datenbank: dort kann eine Zahl stehen, die nie durch den
  Griff ging (alte Fassung, anderer Bildschirm, `/run`).
- **Belegt:** `SetResizable` (:1435), `SetResizeBounds` (:1445), `StartSizing`
  (:1557) und `StopMovingOrSizing` (:1569) stehen in
  `SimpleFrameAPIDocumentation.lua` in **beiden** Quellbäumen. Die letzten beiden
  tragen `IsProtectedFunction` — dieser Rahmen ist aber ungeschützt, genau wie
  beim Verschieben am Kopf, und darum auch im Kampf erlaubt.

### Zur Prüfung

Neu ist Abschnitt 7c2 in `Pruefung/voll_dry.lua`. Gezogen wird in der Attrappe
nicht — wie beim Verschieben am Titelband setzt der Lauf die Höhe selbst und ruft
dann das Skript. Gemessen wird alles außer dem Mausweg: der Griff, die Grenzen
(Breite festgenagelt, Höhe beweglich), dass die nutzbare Höhe mitwächst, dass ein
Laschenfach wirklich höher wird, dass die Höhe in der Datenbank landet, und das
Klemmen in beide Richtungen.

Die Attrappe kann jetzt `SetResizable`, `SetResizeBounds` und `StartSizing`, jede
mit ihrer Belegstelle im Kommentar — und `StartSizing` wird mitgeschrieben, damit
der Lauf sieht, dass der Griff wirklich am Fenster anzieht.

Zehn Gegenproben (`gegen54.py`), alle wie behauptet. Die letzte bleibt mit
Absicht grün: ein Fach mit **fester** Höhe darf beim Ziehen nicht mitwachsen, und
dass es das nicht tut, ist keine Behauptung, die ein Lauf heute sehen kann —
die Zeile hält fest, dass sie so gemeint ist.

### Offene Schuld

- **Die Breite** zieht noch nicht mit (0.51.0): dafür braucht jeder Baustein ein
  „neu bemessen", siehe oben.
- Unverändert: **der Ring in Klassenfarbe** um das Porträt.

---

## 0.51.0 — Dauerbuffs bekommen ihren eigenen Platz

Gemeldet: „ich habe den Effekt, dass im Kampf die Buffs (Ausdauer usw.)
ausgeblendet werden; nach Ende des Kampfes kommt es wieder."

### Das ist kein Fehler, das ist die Sortierung

Und sie ist Blizzards. `AuraUtil.ExpirationAuraCompare` sagt es im eigenen
Kommentar (`Blizzard_FrameXMLUtil/AuraUtil.lua:211`, in **beiden** Quellbäumen):

```lua
-- Permanent auras sort after timed auras.
```

Sana gibt dem Behälter für Stärkungen genau diese Sortierung mit
(`AuraContainerSortMethod.Expiration`). Dauerbuffs stehen damit **per
Definition hinten**. Außerhalb des Kampfes liegt wenig an und sie sind zu
sehen; im Kampf drängen sich die zeitlich begrenzten davor — HoTs, Procs,
kurze Effekte —, und was nicht mehr in die Reihe passt (Höchstzahl oder
Zeilenbreite), fällt hinten heraus. Nach dem Kampf laufen sie ab, und Ausdauer
ist wieder da.

**Nichts davon ist ein Geheimwert-Problem.** Sanas Aurencode läuft im Kampf
gar nicht: `Aufbauen` ist über `Kern/Kampf` aufgeschoben, gezeichnet wird vom
Behälter selbst.

### Die Antwort kommt aus dem eigenen Vorgänger

Dort steht derselbe Befund von der anderen Seite aufgeschrieben (f1.52.0, zur
Benutzung der Klassenbuffs):

> Die sechs sind Dauerbuffs und würden in einer gemeinsamen Reihe die
> Heil-Auren verdrängen (ein Indikator zeigt höchstens `num` Symbole). Ein
> eigener kleiner Indikator an einer anderen Ecke des Knopfes zeigt dafür auf
> einen Blick, wem einer fehlt.

Genau das ist jetzt ein Katalogeintrag: **„Auren: Dauerbuffs"** — klein
(14 Einheiten), unten links, mit den Kennungen eingegrenzt.

### Drei Felder machen den Unterschied, und nur sie

| | |
|---|---|
| `nurEigene = false` | **Der wichtigste.** Ausdauer kommt vom Priester nebenan. Mit der Vorgabe `true` (Filter `HELPFUL\|PLAYER`) zeigte der Indikator nie einen fremden Buff — das ist die Falle, in die man ohne diesen Eintrag zuerst tritt. |
| `symbolGroesse = 14` | Er soll nur sagen, **dass** der Buff da ist. |
| `laufzeit = false` | Ein Dauerbuff hat keine Restzeit; eine Zahl darauf wäre eine leere Stelle. |

Der gewöhnliche Buff-Indikator bleibt unverändert bei der Vorgabe — das wird
eigens geprüft, sonst wäre „`nurEigene` überall false" genauso grün.

### Die Kennungen bleiben Handarbeit, und das hat einen Grund

Das Feld „Nur diese Kennungen" bleibt **leer**. Eine Liste der Klassenbuffs
steht in **keinem** der beiden Quellbäume — gesucht, nicht gefunden. Im Vorgänger
liest der Knopf „Klassenbuffs" die Tabelle des eigenen **Buff-Trackers**
(`F.KlassenbuffIds`); den gibt es in Sana nicht. Sie hier abzuschreiben hieße,
sie beim nächsten Aufbau falsch dastehen zu lassen — dieselbe Regel wie bei
den Klassenfarben in 0.48.1.

Stattdessen sagt die Seite daneben, wofür das Feld gut ist:

> Dauerbuffs stehen hinten — dafür ein eigener Indikator.

Der Satz steht bei dem Feld, das er erklärt, und nur bei der Quelle, die es
hat — nicht im Changelog, denn dort liegt nicht die Hand, die ihn braucht.

### Zur Prüfung

- Abschnitt 12 misst den Katalogeintrag an seinen **Feldern**, nicht am Namen:
  Art, Quelle, `nurEigene`, `laufzeit` — und in der Gegenrichtung, dass der
  gewöhnliche Buff-Indikator sie nicht bekommt.
- Abschnitt 14 misst den Satz an derselben Frage wie das Kennungsfeld, aber als
  **eigene Zeile**: zwei Gilt-Angaben sind zwei Fragen, und eine vergessene
  ließe ihn unter den Schwächungen stehen, wo es gar kein Kennungsfeld gibt.

Sechs Gegenproben (`gegen55.py`), alle beißend — darunter die beiden, auf die
es ankommt: der Eintrag ohne `nurEigene = false` und der Satz, der jeder
Aurenquelle gilt.

### Was nur im Spiel messbar ist

**Ob sechs Kennungen reichen.** Welche Buffs ein Heiler sehen will, hängt an
der Gruppe; der Indikator zeigt, was in der Liste steht, und nicht mehr.

### Offene Schuld

- **Die Breite des Fensters** zieht noch nicht mit — dafür braucht jeder
  Baustein ein „neu bemessen".
- Unverändert: **der Ring in Klassenfarbe** um das Porträt.

---

## 0.52.0 — Der Minimapknopf lässt sich einsammeln

Gemeldet: „ich verwende das Addon MinimapButtonButton, das sammelt alle Icons
von Addons in einer eigenen Box — das von Sana leider nicht."

### Es lag am Namen, und zwar an einem deutschen Wort

Nachgesehen statt geraten: MinimapButtonButton geht die Kinder des
Minimaprahmens durch und entscheidet am **Namen** (`Logic/Main.lua`,
`nameMatchesButtonPattern`):

```lua
'^LibDBIcon10_', 'MinimapButton', 'MinimapFrame',
'MinimapIcon', '[-_]Minimap[-_]', 'Minimap$'
```

Dazu zwei Ausschlüsse: ein Name, der auf eine **Ziffer** endet, fällt durch
(`nameEndsWithNumber`), und Kartennadeln ebenso (`^HandyNotes`, `^TomTom`,
`^Questie` …).

Sanas Knopf hieß **`SanaMinimapknopf`** — und traf damit kein einziges der
sechs Muster: dort, wo „Button" stehen müsste, stand das deutsche „knopf". Er
hing richtig (als Kind von `Minimap`), hatte einen Namen, war sichtbar — nur
gelesen hat ihn keiner.

Er heißt jetzt **`SanaMinimapButton`**. Das ist der **einzige** Rahmen des
Addons mit einem englischen Namen, und das ist Absicht: dieser Name gehört
nicht uns, sondern den Sammlern, die ihn lesen. `Kern/Kennung.lua` setzt
weiterhin das Präfix. Die Form ist auch die übliche, auf die andere Sammler
sehen — nicht nur MinimapButtonButton.

### Und Sana zieht ihn nicht mehr zurück

Ein Sammler hängt den Knopf unter seinen eigenen Rahmen
(`collectButton`: `SetParent`). Stellte Sana danach wieder seinen Winkel, risse
es ihn aus der fremden Leiste. Neu ist darum `Eingesammelt()`:

```lua
local eltern = W.Ruf(knopf.GetParent, knopf)
return (eltern ~= nil) and (eltern ~= karte)
```

**Gemessen am Elternteil, nicht an einem Addonnamen** — welches Addon
eingesammelt hat, ist gleichgültig, und eine Liste von Sammlern wäre eine
zweite Liste, die veraltet. `Stellen()` steigt dann aus.

MinimapButtonButton nimmt uns das eigentlich ab: es setzt `ClearAllPoints`,
`SetPoint`, `SetParent` und `SetScale` des Knopfes auf eine leere Funktion
(*„we try to block moving the frame"*). Der Riegel gilt aber nicht nur ihm —
ein Sammler, der das **nicht** tut, bekäme sonst beim nächsten Winkel einen
Knopf aus seiner Leiste gerissen.

**Der Winkel wird weiter gespeichert**, nur nicht mehr gestellt: wer den
Sammler einmal abschaltet, soll seine Einstellung wiederfinden. Und `/sana
minimap` sagt es, statt dass man rätselt, warum der Regler nichts tut:

```
Knopf: gebaut   EINGESAMMELT (ein anderes Addon hält ihn -- Winkel wirkt nicht)
```

### Zur Prüfung

Abschnitt 4 misst den Namen nicht nur gegen „SanaMinimapButton", sondern gegen
**das, wofür er da ist**: die sechs Muster, der Ziffernausschluss und die sieben
Kartennadel-Muster stehen ausgeschrieben im Lauf. Eine Behauptung auf den Namen
allein sähe nicht, **warum** er so aussieht — und der nächste Umbau nennte ihn
wieder deutsch.

Neu ist Abschnitt 5b mit drei Behauptungen: dass Sana das Einsammeln merkt,
dass `Stellen()` dann nichts mehr anfasst, und — die Gegenrichtung — dass alles
wieder läuft, sobald der Knopf zurück an der Karte hängt. Ohne die letzte wäre
„nie stellen" genauso grün.

Sieben Gegenproben (`gegen56.py`), alle beißend: Name wieder deutsch, Name auf
einer Ziffer, Knopf ohne Namen, Riegel weg, `Eingesammelt` immer nein, immer
ja, und der Bericht, der es verschweigt.

### Was nur im Spiel messbar ist

**Ob der Knopf in der Box auch gut aussieht.** MinimapButtonButton skaliert die
eingesammelten Knöpfe (`options.buttonScale`); Sanas Platte und Symbol sind für
25 Einheiten gezeichnet.

### Offene Schuld

- **Die Breite des Fensters** zieht noch nicht mit.
- Unverändert: **der Ring in Klassenfarbe** um das Porträt.

---

## 0.52.1 — Der Knopf trägt den goldenen Ring

Gemeldet: der Sanaknopf solle in der Box von MinimapButtonButton **ähnlich
gestaltet** sein wie die anderen Knöpfe. Fünf der sieben dort tragen den
goldenen Ring, Sanas Platte nicht — sie war Blizzards graue Addonknopf-Platte
(`ui-hud-minimap-button`). Nicht falsch, nur nicht die, die die Nachbarn
tragen.

### Woraus die anderen Knöpfe bestehen

**Nachgesehen, nicht geraten — an zwei Stellen, die sich decken.**

LibDBIcon-1.0, die Bibliothek hinter den Nachbarknöpfen (`createButton`,
Zeilen 250–279 der Fassung in `AtlasLootContinued/Libs`): zwei Dateien, als
FileID geschrieben — `136430` = `Interface\Minimap\MiniMap-TrackingBorder`
(der Ring) und `136467` = `Interface\Minimap\UI-Minimap-Background` (der dunkle
Grund). Dazwischen das Symbol, darüber ein Leuchten.

Und Blizzard selbst, mit **denselben zwei Dateien** — der Knopf am Rand der
Weltkarte (`WorldMapTrackingPinButtonTemplate`,
`Blizzard_WorldMap/Blizzard_WorldMapTemplates.xml`:6–60 Forever / :88–142
Midnight, in beiden Quellbäumen zeichengleich):

| Schicht | Datei bzw. Atlas | Größe | Anker |
|---|---|---|---|
| BACKGROUND | `UI-Minimap-Background` | 25×25 | TOPLEFT 3,−4 |
| ARTWORK | *das Symbol* | 20×20 | TOPLEFT 7,−6 |
| OVERLAY | `MiniMap-TrackingBorder` | 54×54 | TOPLEFT 0,0 |
| Highlight | `UI-Minimap-ZoomButton-Highlight`, alphaMode ADD | | |

Der Knopf selbst: 32×32.

**Genommen sind Blizzards Maße.** Sie stehen in beiden Bäumen zeichengleich,
während LibDBIcon zwei Maßsätze führt und an `WOW_PROJECT_ID` entscheidet
(Knopf 31, Ring 53 bzw. 50, Grund 20 bzw. 24) — eine Verzweigung, die hier
nichts trägt, weil beide Sätze auf denselben zwei Dateien liegen.

### Der Ring sitzt in seiner Datei nicht mittig

Darum stehen Grund und Symbol **nicht auf CENTER**, sondern auf Blizzards
Versatz. Belegt an einer dritten Stelle: `Blizzard_HelpPlate.xml`:255 legt
dieselbe Ringdatei 64×64 auf `CENTER 12,-13` — die Ringmitte liegt also bei
(32−12)/64 und (32−13)/64 der Dateikante, auf 54 gerechnet bei (16.9, 16.0) vom
oberen linken Eck. Die Knopfmitte liegt bei 16, Blizzards Symbolmitte (7+10,
6+10) bei (17, 16). Das deckt sich. Auf CENTER gesetzt stünde alles eine
Einheit neben dem Ring.

### Kein Rückfall mehr für die Platte

Bis 0.52.0 fiel sie auf `A.Rundrahmen` zurück, weil der Hauptweg an einem
**Atlas** hing und ein Atlas auf einem Client fehlen kann. Jetzt hängt er an
zwei Flächen mit `SetTexture` — und `A.Rundrahmen` legt seine eigenen Flächen
mit demselben `SetTexture`. **Ein Rückfall, der dieselbe Fähigkeit braucht wie
der Hauptweg, fängt nichts auf**; er wäre nur ein zweiter Weg, den kein Lauf
betritt. Geblieben ist der Riegel: kommen die Flächen nicht, steht der Knopf
ohne Platte — anklickbar und mit Symbol, nur schmucklos.

Dateien lassen sich nicht abfragen: `SetTexture` wirft bei einer fehlenden
Datei nicht, und ein Gegenstück zu `A.Atlas` gibt es für Dateipfade nicht.
Nötig ist es auch nicht — beide Dateien werden in **beiden** Bäumen von
Blizzards eigener Oberfläche benutzt.

Das Symbol bleibt `roleicon-tiny-healer`, mit `UI-LFG-RoleIcon-Healer` und dem
Anfangsbuchstaben als Rückfall. Nur sitzt es jetzt auf Größe plus **einem**
Anker statt zwischen zwei gegenüberliegenden: zwei Anker rechneten die Größe
aus dem Knopf und höben Blizzards Versatz wieder auf.

### Zur Prüfung

Abschnitt 4 misst nicht mehr nur, *welcher Zweig* gegangen wurde (`"ring"`),
sondern **was auf dem Knopf liegt**: für Ring, Grund und Symbol je Art, Datei,
Schicht, Größe, Anker und — neu — dass jede Fläche an **genau einem** Anker
hängt. Das Leuchten wird am Mitschreiber gelesen, weil
`SetHighlightTexture` nichts zurückgibt.

Dazu die scharfe Probe: **liegt die Symbolmitte auf der Ringmitte?** Gerechnet
wird sie aus der Fundstelle oben, mit kleinerer Luft als sonst (0.3) — die
Zahlen 7,−6 stehen im Lauf absichtlich **nicht** noch einmal, sonst wäre die
Herleitung nie geprüft und eine Verschiebung um eine Einheit stillschweigend
grün.

Abschnitt 7 sagt jetzt ausdrücklich, dass „kein Atlas" die Platte **nicht
mehr trifft** — der Ring steht, nur das Symbol fällt auf den Buchstaben.

**14 Gegenproben (`gegen57.py`), alle mit dem erwarteten Ausgang:** falsche
Ringdatei, Ring im BACKGROUND, Grund im OVERLAY, Ring auf Knopfgröße, Ring auf
CENTER, Grund ohne Versatz, Symbol auf CENTER, Symbol an zwei Ankern, Symbol
eine Einheit nach links, Knopf wieder 25 groß, Leuchten weg, Leuchten aus der
alten Datei, Zustand merkt die Flächen nicht — und eine, **die grün bleiben
muss**: der Riegel vor den Flächen. Er ist kein Pfad, sondern ein Schutz vor
einem Aufruf auf `nil`; eine Prüfung, die ihn beißen könnte, müsste einen
Client bauen, den es nicht gibt.

### Was nur im Spiel messbar ist

**Wie groß er in der Box wirkt.** MinimapButtonButton skaliert die
eingesammelten Knöpfe (`options.buttonScale`). Sanas Knopf ist nun 32 statt 25
Einheiten groß — also einen Hauch größer als die LibDBIcon-Nachbarn (31) und
genauso wie Blizzards eigener.

### Offene Schuld

- **Die Breite des Fensters** zieht noch nicht mit.
- Unverändert: **der Ring in Klassenfarbe** um das Porträt.

---

## 0.53.0 — Der Ressourcenbalken wird ein Indikator

Gewünscht: „den Ressourcenbalken auch als Indikator anlegen und aus der
Kategorie Aussehen herauslösen".

Er war seit 0.5.0 eine **Eigenschaft des Rahmens**: ein Abschnitt `ressourcen`
mit fünf Feldern, eine Lasche unter „Aussehen" und eine Lage, die festlag —
unten am Knopf, über die ganze Breite. Jetzt sind es **zwei Indikatorarten**,
die achte und die neunte:

| Art | Was | Felder |
|---|---|---|
| `ressourcen` | der Primärbalken (Mana, Energie, Wut …) | Lage, Ebene, Breite, Höhe |
| `punkte` | die Klassenressourcenleiste (Combopunkte, Runen …) | dazu `abstand` |

### Zwei Arten und nicht eine mit Haken

Das war die Entscheidung, die alles andere bestimmt hat. Eine Art mit einem
Haken „Punkteleiste zeigen" wäre näher am alten Stand gewesen — und hätte die
Leiste an den Balken geheftet. Die Punkte gehören aber dorthin, wo man sie
haben will; wer zwei Dinge an zwei Stellen legen können soll, braucht zwei
Einträge mit je eigener Lage.

**Keine Farbe.** Im Spiel färbt der Ressourcentyp (`PowerBarColor`), und ein
Farbwähler, der daneben nichts tut, wäre ein Regler ohne Wirkung. Der `abstand`
der Punkte ist **dasselbe Feld, das die Auren benutzen** — es heißt dort
dasselbe, und zwei Felder mit derselben Bedeutung wären Regel 11.

### Keine Werksvorgabe

Beide stehen nur im Katalog des Designers, unter „Ressourcenbalken" und
„Klassenressourcen" — derselbe Grund wie bei der Kopfleiste, dem
Fähigkeitenbalken und der Heilvorschau: niemand soll nach einem Neuladen
plötzlich etwas auf jedem Knopf haben. Die Katalogmaße sind die alten Vorgaben
(Höhe 4 für den Balken, Höhe 6 und Abstand 2 für die Punkte, Anker BOTTOMLEFT,
Breite 0 = Knopfbreite), also genau die Lage, die der Balken vorher fest hatte.

**Wer den Balken also wiederhaben will, legt ihn im Designer einmal je Rahmen
an.** Das war die Wahl zwischen „nichts verschwindet stillschweigend" und
„nichts entsteht ungefragt" — und gewählt wurde die zweite, wie bei jeder Art
davor.

### Was dabei verschwunden ist

- Die **Lasche „Ressourcen"** unter „Aussehen". Dort stehen jetzt zwei Laschen
  statt drei.
- Der **Abschnitt `ressourcen`** je Rahmen. `Sp.BEREICHE` ist von vier auf drei
  gefallen, `Sp.ERBBAR` von fünf auf vier, und die Vererbungsseite zeigt eine
  Auswahl weniger.
- `Module/Ressourcenbalken.M.Einstellung`. An seiner Stelle steht
  `M.Eintraege(rahmen, art)` — das Modul sagt selbst, was seine Einstellung ist.

**Der alte Abschnitt wird geräumt**, und das ist anders als bei „auren" 0.20.0,
wo er liegenblieb. Der Grund ist `Kern/Profil.lua`: es kopiert `SanaDB` in
voller Tiefe und kennt keine Abschnittsliste — ein Profil aus 0.52 brächte den
Abschnitt sonst wieder mit, in eine Datenbank, die ihn nie hatte. Dafür gibt es
jetzt `ENTFALLEN_JE_RAHMEN` neben dem bestehenden `ENTFALLEN`; das alte griff
nur auf der obersten Ebene, und der Kommentar daneben („jeder Rückbau trägt
sich hier ein") war für einen Rahmen-Abschnitt schlicht nicht wahr.

**Was bleibt:** `/sana ressourcen` — der Messbericht, der auf *diesem* Client
nachsieht, welche Ressourcentypen geheim sind. Er stand vor 0.7.1 schon im Chat
und steht jetzt wieder nur dort. `/sana ressourcen seite` öffnet den Designer
(vorher öffnete es eine Seite, die es seit 0.34.0 nicht mehr gab — toter Code,
der im Lauf grün blieb, weil der Lauf nur prüfte, dass der Befehl *durchläuft*).

### Gerechnet wird an einer Stelle

`I.BalkenMasse` gab es schon — dieselbe Funktion, mit der der Fähigkeitenbalken
bemessen wird und die das Abbild im Designer rechnet. Neu daneben:
`I.PunkteMasse(eintrag, bezug, anzahl)`, die eine Leiste auf *ihre* Punktzahl
verteilt. Beide sind öffentlich, und zwar aus genau diesem Grund: liefen die
Rechnungen im Modul und im Abbild auseinander, läge der Griff des Designers
neben dem, was im Spiel steht.

Das Abbild selbst trägt **keinen Symbolplatz** (eine Ressource hat kein
Zaubersymbol) und bei den Punkten teilgefüllte Kästchen statt grauer Quadrate —
fünf graue Quadrate hätte man für Aurensymbole gehalten.

### Zwei neue Artbilder

`Media/Arten/ressourcen32/64.tga` und `punkte32/64.tga`, erzeugt vom selben
Skript wie die sieben davor. **Gemessen an der Anzeigegröße**, wie die Auren
0.24.0: der Ressourcenbalken ist eine schmale Leiste am *unteren* Rand (halb so
dick wie `kasten` und nicht mittig — nur eines von beiden reichte bei 16
Bildpunkten nicht), die Punkte sind vier senkrechte Striche (fünf kämen auf
unter zwei Bildpunkte je Strich und zerfielen). Beim ersten Versuch saß die
Leiste oben: in der Datei wächst Y nach unten, und das sah man erst am
gerenderten 16er Bild.

### Zur Prüfung

Neu ist `Pruefung/ressourcen_dry.lua` mit acht Abschnitten — die vier Listen,
die sich decken müssen (I.ARTEN, `V.FELDER.art`, die Quellen, NUR_VORSCHAU);
ein Eintrag wird zu einem Balken und zwei zu zweien; die Maße gegen
`I.BalkenMasse` und `I.PunkteMasse`; die Punkteleiste nur auf Einzelrahmen;
beide Abbilder; das Stilllegen; und dass keine Werksvorgabe zurückkommt.

**Vierzehn Gegenproben (`gegen58.py`), alle beißend.** Drei blieben beim ersten
Versuch stumm und haben die Prüfung geschärft:

1. **„Das Punkteabbild zeigt drei Kästchen statt fünf"** blieb grün, weil die
   Prüfung ihre Erwartung aus `I.VORSCHAU_PUNKTE` las — also aus dem Prüfling.
   Jetzt steht die Fünf im Lauf.
2. **„Die Leiste zieht den Eintrag nicht nach"** blieb grün, weil `V.Setzen` die
   Tabelle an Ort und Stelle ändert: eine Leiste mit dem Eintrag von gestern
   sieht genauso aus. Jetzt legt der Lauf eine **neue** Tabelle unter derselben
   Kennung, wie ein eingespieltes Profil sie mitbrächte.
3. **Die Mutation zur Werksvorgabe** traf die falsche Stelle und sagte damit
   nichts; sie legt jetzt wirklich einen Eintrag in `Vorgaben()`.

Dazu hat jede der sechs nachgezogenen Prüfdateien ihre eigenen Gegenproben
bekommen. `modulseiten_dry` Teil 5b — die scharfe Zweirahmenprobe — stand ganz
auf der Ressourcen-Lasche und ist auf „Fläche und Rand" umgezogen, nicht
gestrichen; dabei musste eine Behauptung umformuliert werden („im Fach steht
keine Auswahlliste" stimmt dort nicht mehr, weil die Lasche eine *richtige*
Liste trägt — gefragt wird jetzt nach der Ausnahme von der Sperre).

### Offene Schuld

- **Die Breite des Fensters** zieht noch nicht mit.
- Unverändert: **der Ring in Klassenfarbe** um das Porträt.

---

## 0.54.0 — Der Lebensbalken wird ein Indikator

> **Achtung, einmalig:** Nach dem Einspielen sind die Knöpfe **leer** — kein
> Lebensbalken mehr. Das ist kein Fehler, sondern die Folge des Umbaus: der
> Balken hat keine Werksvorgabe, er steht nur im **Katalog des Designers**. Wer
> ihn wiederhaben will, legt ihn an: `/sana leben seite`, dann im Katalog
> „Lebensbalken" auf die Vorschau ziehen — je Rahmen, den man nutzt. Zwei
> Klicks pro Rahmen, und danach steht er dort, wo man ihn haben will, in der
> Größe, die man ihm gibt, so viele, wie man mag.

„Den Lebensbalken auch als Indikator anlegen" — derselbe Satz wie bei 0.53.0,
und derselbe Weg. Damit ist der letzte feste Bestandteil eines Knopfes aus dem
Abschnitt „Aussehen" heraus und in die Vorlage gewandert.

Entschieden wurde dreierlei, und alle drei Entscheidungen sind die
unbequemeren:

- **Nur über den Katalog**, keine Werksvorgabe und keine Wanderung. Ein Balken,
  der von selbst wieder auftaucht, wäre kein Indikator, sondern ein Indikator
  mit Heimweh. Der Preis steht oben im Kasten.
- **Alle acht Einstellungen in den Eintrag.** Es kann jetzt mehrere
  Lebensbalken je Knopf geben; eine Einstellung, die für alle gilt, hätte den
  zweiten sinnlos gemacht.
- **Der Heilvorschau-Eintrag wählt seinen Balken.** Sie liegt auf *einem*
  Balken, also muss sie sagen können, auf welchem.

### Was in den Eintrag gewandert ist

Acht Schlüssel sind aus `rahmen[<r>].aussehen` verschwunden und stehen jetzt im
Indikatoreintrag; `Kern/Speicher.lua` räumt die alten über
`ENTFALLEN_JE_SCHLUESSEL` weg, damit keine toten Werte in den Profilen liegen
bleiben.

| war in `aussehen` | ist im Eintrag |
|---|---|
| `textur` | `wert` |
| `eigen` | `farbe` |
| `klassenfarbe` | `klassenfarbe` |
| `verlauf` | `verlauf` |
| `prozentSkala` | `prozentSkala` |
| `verlust` | `farbeVerlust` |
| `glanz` | `glanz` |
| `glanzStaerke` | `glanzStaerke` |

`prozentSkala` ist dabei ein **Zahlfeld** geworden, kein Auswahlfeld:
`V.Pruefen` lässt in Auswahlen nur Strings und Booleans zu. Der Designer bietet
trotzdem genau die zwei sinnvollen Werte an (1 und 100), und das Modul klemmt
auf diese beiden. `glanzStaerke` behält ausdrücklich seinen Bereich 10–200 und
wird *nicht* auf 0–100 gestaucht wie die anderen Stärken: 100 heißt hier „wie
gezeichnet", und eine Stauchung hätte jede gespeicherte Einstellung halbiert.

Die Lasche „Fläche und Rand" ist um sechs Bausteine leichter (etwa 240
Einheiten), der Glanzkanten-Block ist aus „Schatten und Glanz" verschwunden.
Dort bleibt, was wirklich zum Knopf gehört: Radius, Rand, Hintergrund,
Schatten.

### Der Maskenradius hat einen neuen Besitzer

Die Regel aus dem eigenen Vorgänger — **eine Maske je Knopf heißt auch ein
Radius** — ist der Grund für die einzige Änderung, die nichts mit dem
Lebensbalken zu tun hat. Bis 0.53.0 besaß den Radius `Module/Lebensbalken`: es
rief `A.Maske` *mit* dem Radius, alle anderen hingen sich nur an. Als Indikator
kann der Balken fehlen — und ein Besitzer, den es nicht immer gibt, ist keiner.
Wer sich als erster anhängte, bekäme die Maske mit dem Rückfallradius 4, und
der Regler „Eckradius" wirkte scheinbar nicht mehr. Genau das war der Fehler
von 0.9.2.

Besitzer ist jetzt **`Module/Grund`**: es läuft auf jedem Knopf, es liest den
Radius ohnehin, und es lädt vor allen, die sich anhängen. Die Maske entsteht
dort **außerhalb** der Kampfaufschiebung — eine Maskentextur ist kein Rahmen
und erbt keinen Schutz —, damit der Radius steht, bevor sich der erste
anhängt. Ein im Kampf angelegter Knopf hätte ihn sonst erst nach dem Kampf.

Dabei ist ein **zweiter Besitzer** aufgefallen, der seit 0.53.0 unbemerkt
mitschrieb: `Module/Ressourcenbalken.MaskeStellen` gab `A.Maske` weiterhin
einen Radius mit, mit dem Kommentar, das sei „nur noch ein Anfangswert, falls
diese Datei die Maske als erste anlegt". Das stimmte nicht — `A.Maske` stellt
auch an einer **schon vorhandenen** Maske nach, sobald ein Radius mitkommt. Am
Bild war es nicht zu sehen (gleicher Wert, gleicher Abschnitt), teuer war es
an der **Prüfbarkeit**: wer den Besitz über ein Auffrischen *aller* Module
messen wollte, bekam immer den richtigen Radius zu sehen — auch dann, wenn der
eigentliche Besitzer ihn gar nicht mehr setzte. Fünf Behauptungen in zwei
Trockenläufen waren dadurch still wertlos. Das Modul hängt sich jetzt nur noch
an.

### Was sonst nachgezogen werden musste

Sieben Stellen, dasselbe Muster wie bei 0.43.0 und 0.53.0: `I.ARTEN` (jetzt
**zehn**), `IST_ART` und `NUR_VORSCHAU` (jetzt **sechs**); `BauLebensbalken`,
`BAU` und ein Zweig in `I.Stellen`; die öffentliche Maßfunktion
**`I.FlaechenMasse`** (0 heißt „so groß wie der Knopf" in *beiden* Achsen —
anders als `I.BalkenMasse`, wo Höhe 0 die Vorgabehöhe 14 ist);
`V.FELDER.art.werte` und sechs neue Felder mit Vorgaben; `K.ModulAnmelden` und
`I.QuelleAnmelden`; `ART_NAME`, Katalogeintrag und sieben Reihen im Designer;
und ein eigener Trockenlauf mit zwei Artbildern.

Die Quelle heißt **`lebensbalken`**, nicht `leben` — die gibt es schon als
Textquelle. Das Artbild ist ein hoher Block (0,88 hoch, 0,52 breit), nach zwei
verworfenen Entwürfen: ein Ring mit Füllung zerfiel bei 16 Bildpunkten, und
0,62 breit war dem Quadrat von `symbol` zu ähnlich.

`Module/Heilvorschau` hängt ihre vier Lagen weiter an die Füllkante eines
Lebensbalkens, holt ihn aber über das Eintragsfeld `balken`. Eine **unbekannte**
Kennung fällt absichtlich auf den ersten Balken zurück: wer seinen
Lebensbalken löscht, soll nicht auch die Heilvorschau verlieren.

Neu: `/sana leben seite` öffnet den Designer.

### Zur Prüfung

**33 Durchläufe, sechs Welten, alles grün.** Neu ist
`Pruefung/lebensbalken_dry.lua` mit zehn Abschnitten und 236 Prüfzeilen; vier
Läufe (`voll_dry`, `heilvorschau_dry`, `faehigkeiten_dry`, `rahmen_dry`) sind
nachgezogen, `designer_dry` mitgewachsen.

**66 Gegenproben in drei Skripten** (`gegen_voll54.py` 26, `gegen_leben54.py`
30, `gegen60.py` 10). **Elf blieben beim ersten Versuch stumm** und haben die
Prüfungen geschärft. Die lehrreichsten:

1. **Der Besitz einer gemeinsamen Ressource ist über ein Auffrischen aller
   Module nicht messbar**, wenn ein zweiter Setzer die Antwort gibt (siehe
   oben). Gemessen wird jetzt je Modulhaken einzeln — und das bleibt so, auch
   wenn der zweite Setzer weg ist: beim nächsten neuen Modul wäre die Messung
   sonst wieder stumm.
2. **„MaskeStellen gibt keinen Radius mit" war doppelt stumm.** Die Funktion
   läuft je Balken genau *einmal*, und dieses eine Mal lag mitten in einem
   vollen Auffrischen. Hergestellt wird der Fall jetzt **im Kampf** — was
   zugleich der echte Weg des Nutzers ist: einen Lebensbalken anlegen, während
   gekämpft wird.
3. **„Der Name liegt über dem Lebensbalken"** (`rahmen_dry` 8h) war eine
   Tautologie: in der Prüfstube erbt ein frischer Rahmen die Ebene seines
   Elternteils nicht, `GetFrameLevel` gibt ohne `SetFrameLevel` immer 1. Der
   Vergleich 11 > 1 war wahr, ganz gleich, woran der Balken hing. Gemessen wird
   jetzt die Kette, die wirklich zu haben ist: `ueber` liegt über `flaeche`,
   und der Balken hängt an `flaeche`.
4. **Die Klassenfarbenprobe in `voll_dry`** war stumm, weil die Vorgabe
   `farbe = {1,1,1,1}` genau das Priesterweiß ist. Die eigene Farbe wird jetzt
   vorher auf Schwarz gestellt.
5. **Drei Prüfungen in `heilvorschau_dry`**, die „ohne Rechner entsteht nichts"
   meinten, wären still richtig geblieben, weil ohne Lebensbalken sowieso
   nichts entsteht. Der Balken wird jetzt in *jeder* Welt gelegt, auch in denen,
   die das Nichtentstehen prüfen — als Instrumentbeleg.

### Offene Schuld

- **Die Breite des Fensters** zieht noch nicht mit.
- Unverändert: **der Ring in Klassenfarbe** um das Porträt.

---

## 0.54.1 — Der Rollenstreifen bekommt seinen Rand, und eine Diagnose

Gemeldet: „die Knöpfe zur Gruppenreihenfolge lassen sich nicht mehr verschieben"
— die drei Rollensymbole auf der Seite „Gruppe", die man per Linksziehen
umordnet.

### Was behoben ist

**Der Greifrahmen war `SYMBOL` (20) hoch bei einem Halter von `ZEILE` (24).**
Zwei Einheiten oben und zwei unten waren sichtbare Fläche ohne Griff; wer dort
fasste, griff ins Leere — und ein Zug, der gar nicht anfängt, sieht aus wie
einer, der nicht geht. Der Streifen ist jetzt so hoch wie seine Zeile.

Die **Breite** bleibt ausdrücklich, wie sie war: jede Rechnung dort
(`PlatzUnter`, `Mitfuehren`, `ZugStart`) misst gegen `streifen:GetLeft()`, ein
Rand nach links verschöbe die Nullstelle, und drei Stellen müssten ihn
mitführen. Waagerecht ist der Streifen ohnehin durchgehend — die Lücken
zwischen den Symbolen liegen auf ihm.

**Ehrlich dazu:** dass genau das der gemeldete Fehler war, ist **nicht belegt**.
Belegt ist nur, dass `GetMouseFoci()` im Spiel unter dem Zeiger nicht diesen
Streifen lieferte, sondern einen `Frame` ohne Zieh-Skript. Zwei Einheiten Rand
an einem Greifrahmen sind aber für sich ein Fehler, gleich was die Meldung
ausgelöst hat.

### `/sana rollen`

Die Diagnose, die bei der Suche gefehlt hat: Art, Maße, linke Kante,
Rahmenebene, ob der Streifen die Maus annimmt, ob Linksziehen angemeldet ist,
ob er gesperrt ist. Der Befehl öffnet die Seite „Gruppe" selbst, bevor er
berichtet — ohne gebaute Seite gibt es keinen Streifen, und wer fragt, will die
Antwort und nicht den Hinweis, zuerst woanders hinzuklicken.

### Was dabei herauskam und *nicht* geändert wurde

Eine Hypothese ließ sich sauber **widerlegen**, und das ist hier das Ergebnis:
`F.Rollenfolge` setzt auf dem Streifen nie `EnableMouse(true)` und verlässt sich
auf den Vorgabewert der Engine. Die naheliegende Korrektur wäre eine Zeile
gewesen — gemessen wurde statt dessen, wie viele Bedienteile im ganzen Fenster
es ebenso halten: **alle**, über alle Seiten, Knöpfe wie Haken, Regler und
Eingabefelder. Da die alle funktionieren, greift der Vorgabewert, und die Zeile
hätte nur so ausgesehen, als hätte sie etwas behoben. Sie ist wieder
herausgenommen.

### Eine Lehre über die Prüfstube

`Pruefung/stube.lua` gab für die Art `Button` `IsMouseEnabled() == true`
zurück, ohne dass je jemand `EnableMouse` gerufen hatte — die Attrappe spielte
einen **Vorgabewert der Engine** nach. Genau das darf eine Attrappe nicht: sie
behauptet dann dasselbe wie der Code, und die Frage „gilt der Vorgabewert
überhaupt noch?" ist nicht mehr zu stellen. Die Zeile bleibt (sie bildet den
Client richtig ab), aber sie steht ab jetzt mit dieser Begründung da — und
`rollen_dry` fragt den Wert ausdrücklich ab, damit die Zeile rot wird, sobald
irgendwer dem Streifen die Maus abschaltet.

Nachgemessen: die Umstellung auf „kein Vorgabewert" hätte **keinen einzigen**
der 33 Läufe rot gemacht. Die Annahme hat also nie etwas getragen — sie hat nur
verhindert, dass jemand auf die Idee kam, es zu prüfen.

### Zur Prüfung

`rollen_dry` Abschnitt 13 prüft jetzt zusätzlich: der Greifrahmen ist so hoch
wie **seine Zeile** (gegen den Halter gemessen, nicht gegen die Zahl 24 — eine
abgeschriebene Zahl wäre die zweite Wahrheit), er ist höher als ein Symbol, er
nimmt die Maus an, und `F.StreifenBericht` liefert Zeilen, die die Maus und das
Linksziehen nennen. `voll_dry` prüft, dass `/sana rollen` wirklich auf der Seite
„Gruppe" landet — gemessen wird **wohin**, nicht nur **dass** der Befehl nicht
wirft (dieselbe Lehre wie bei `/sana ressourcen seite` in 0.53.0).

**Sieben Gegenproben (`gegen61.py`), alle beißend.** Eine war zunächst stumm und
war — wie es im Betriebsskill steht — eine **untaugliche Mutation**, keine
schwache Prüfung: sie tauschte den Berichtsaufruf gegen `nil`, ließ aber das
Öffnen der Seite unberührt, und genau das prüft die Zeile. Ersetzt statt die
Behauptung aufzuweichen.

### Nebenbei

`Werkzeug-verteilen.sh` gleicht seit dem Forever-Release in **zwei** Ordner ab
(`_retail_` und `_forever_`); ein fehlendes Ziel wird übersprungen statt
abzubrechen. Zwei Fehler darin behoben: ein nacktes `shift` beendet das Skript
in `dash`, wenn es keine Argumente gibt (der normale Lauf war still folgenlos),
und `--exclude` schützt Dateien **auch im Ziel** vor dem Löschen — `Pruefung/`
hieß damit „nicht anfassen" statt „nicht mitkopieren". Behoben mit
`--delete-excluded`.

### Offene Schuld

- **Die Breite des Fensters** zieht noch nicht mit.
- Unverändert: **der Ring in Klassenfarbe** um das Porträt.

---

## 0.55.0 — Die Gesinnungsfarbe für die Balken

Gemeldet: „bei den Gruppenzielen funktioniert die Klassenfarbe nicht, ich hätte
dort auch gern die NPC-Reaktionsfarbe".

**Der erste Teil war kein Fehler.** Ein Gruppenziel ist meistens ein NPC, und
ein NPC hat keine Klasse — `UnitClassBase` ist `MayReturnNothing`, der Balken
fällt also korrekt auf die eingestellte Farbe zurück. Gefehlt hat der zweite
Teil, und zwar schon länger, als es den Bericht gibt.

### Eine Weiche statt vier

Die Reaktionsfarbe (`UnitSelectionColor`: freundlicher NPC grün, neutral gelb,
feindlich rot, dazu Blizzards Bedrohungsregel) gab es seit 0.46.0 — aber nur
für `text`, `symbol`, `kasten` und `rahmen`. Der Lebensbalken hatte eine halbe
Abschrift davon (nur Klassenfarbe), der Fähigkeiten- und der Ressourcenbalken
lasen gar keine Farbquelle aus dem Eintrag.

Neu ist **`I.BalkenFarbe(eintrag, charakter)`** in `Rahmen/Indikator.lua` — die
eine Weiche, die alle vier Arten rufen. Die Reihenfolge ist die von 0.46.0 und
bleibt es: **Klasse zuerst, Gesinnung als Rückfall**, dann die eingestellte
Farbe. Eine Weiche und nicht zwei Blöcke — zwei hätten die Gesinnung über die
Klassenfarbe geschrieben, und ein Heiler sähe seine Gruppe in Blau, sobald
beide Haken sitzen. Dieselbe Falle wurde 0.46.0 schon einmal gestellt.

`UnitSelectionColor` trägt übrigens **keine** Geheimmarke, `UnitClassBase`
dagegen `SecretWhenUnitIdentityRestricted` — für die zusammengesetzten Token
der Gruppenziele ist die Gesinnung also die robustere Quelle.

### Was je Art gilt

| Art | was die Einheitenfarbe trifft |
|---|---|
| `lebensbalken` | die ganze Füllung |
| `faehigkeiten` | **nur** die Grundfarbe „Wirken" |
| `ressourcen` | den Balken, je Eintrag einzeln |
| `punkte` | alle Punkte der Leiste |

**Beim Fähigkeitenbalken war das die Bedingung, unter der der Umbau überhaupt
vertretbar war.** Seine drei Farben (`farbe` wirken, `farbeKanal`, `farbeFest`)
sind eine *Zustandsanzeige*, die man im Kampf abliest; eine Gesinnungsfarbe
über alle drei hätte genau die Information zerstört. `farbeKanal` und
`farbeFest` bleiben darum unberührt — gemessen in `faehigkeiten_dry` 10b. Der
alte Einwand im Lauf („ein Balken, der sich nach der Klasse färbt, könnte nicht
zugleich Wirken von Kanalisieren unterscheiden") wurde nicht gelöscht, sondern
umgeschrieben: er gilt weiter, und so wird er beantwortet.

Bei `punkte` fragt die Leiste fest nach `"player"` — den Haken
„Reaktionsfarbe" gibt es dort, er tut aber fast nichts, weil die Gesinnung zu
sich selbst konstant ist. Steht als Warnung im Code; ihn für diese eine Art zu
sperren wäre teurer als der Gewinn.

### Drei Doppelungen, die dabei weggefallen sind

1. **Die halbe Abschrift im Lebensbalken.** Der Kommentar in
   `Rahmen/Indikator.lua` sagte seit jeher: „wenn es eine dritte Stelle gibt,
   gehört das nach `Kern/Werte.lua`". Die dritte und vierte kamen jetzt — statt
   umzuziehen fällt die zweite weg: `Module/` darf von `Rahmen/` holen, und
   `Module/Lebensbalken` tut das ohnehin an zwanzig Stellen.
2. **Zwei Wahrheiten über „nimmt diese Art die Einheitenfarbe an?"**. Die vier
   Balkenarten stehen in `I.NurVorschau`, also sagte `I.NimmtEinheitenfarbe`
   für sie *nein* — der Designer hatte sich daraufhin eine eigene Liste gebaut.
   Die Liste steht jetzt **einmal** (`I.NimmtBalkenfarbe`, Tabelle
   `BALKENFARBE`), und der Designer fragt sie. Wer eine fünfte Balkenart baut,
   trägt sie dort ein.
3. **Zwei gleichnamige Haken „Klassenfarbe"** auf der Lebensbalken-Lasche. Der
   eigene ist entfallen, die gemeinsame Reihe trägt ihn — dort steht auch die
   Reaktionsfarbe, die ohne die Klassenfarbe über sich sinnlos wäre.

### Zwei Befunde aus den Gegenproben

**Das Alpha wurde festgenagelt.** `Module/Lebensbalken` schrieb
`SetVertexColor(r, g, b, 1)` — ein halbdurchsichtiger Balken wäre deckend
geworden, sobald man den Haken setzt. `Module/Faehigkeitenbalken` macht es an
*derselben* Weiche richtig und begründet es dort auch. Zwei Module an einer
Weiche dürfen nicht zwei Antworten auf dieselbe Frage geben; jetzt behalten
beide die eingestellte Deckkraft.

**Ein toter Riegel in `I.BalkenFarbe`** („wenn weder `klassenfarbe` noch
`reaktionsfarbe` gesetzt ist, gleich `nil`") ist entfallen: die beiden `if`
darunter fragen dieselben Felder noch einmal. Aufgefallen ist er, weil eine
Gegenprobe ihn entfernte und **nichts Beobachtbares** sich änderte — das war
keine schwache Prüfung, sondern eine untaugliche Mutation, und die richtige
Antwort darauf ist, den Code zu entfernen, nicht die Behauptung aufzuweichen.

### Zur Prüfung

**33 Durchläufe, sechs Welten grün. 44 Gegenproben** (`gegen62.py` 18,
`gegen_voll54.py` 26), keine stumme.

Neu sind drei Abschnitte, die den neuen Zweig wirklich messen — vorher tat es
**keine einzige** Bestandsprüfung, weil die Haken ab Werk aus sind und alle
Läufe daran vorbeiliefen. Jeder stellt zwei Gruppenknöpfe gegenüber (einer mit
Klasse, einer als NPC ohne), misst beide Haken **in einem Durchgang** (nur so
ist die Reihenfolge herstellbar), trägt einen Instrumentbeleg, dass die
verglichenen Farben wirklich verschieden sind, und einen Riegel „der Weg geht
über `I.BalkenFarbe`".

`gegen_voll54.py` hielt den alten Lebensbalken fest: seine Mutation suchte eine
Zeile, die es nach dem Umbau nicht mehr gab, und maß damit **nichts**.
Nachgezogen. `designer_dry` heißt in seiner Schlusszeile endlich auch
`designer_dry` und nicht mehr `designer2_dry`.

### Offene Schuld

- **Die Breite des Fensters** zieht noch nicht mit.
- Unverändert: **der Ring in Klassenfarbe** um das Porträt.
- Neu: die vier Läufe `reaktion`, `lebensbalken`, `faehigkeiten` und
  `ressourcen` stellen die drei Gesinnungs-APIs jetzt **je einzeln** nach. Beim
  nächsten Lauf, der sie braucht, gehören sie nach `Pruefung/stube.lua`.

---

## 0.55.1 — `type(x) == "number"` ist kein Schutz vor Geheimwerten

Gemeldet aus dem Spiel, beim Ziehen eines Indikators auf der Vorlage „Ziel des
Mitglieds":

```
Designer.lua:1232: attempt to perform arithmetic on local 'breite'
(a secret number value, while execution tainted by 'Sana')
Locals: links=<secret number> unten=<secret number>
        breite=<secret number> hoehe=<secret number>
```

### Der Fehler

`Oberflaeche/Designer.lua` hat eine eigene Schutzschicht `Zahl(wert, ersatz)`,
durch die jeder Wert von außen geht. Sie fragte `type(wert) == "number"` — und
**ein Geheimwert ist vom Typ `number`**. Der Riegel ließ ihn also durch, und
`PunktAuf` rechnete damit. Dieselbe falsche Frage stand noch dreimal direkt im
Code (`BesterAnker`, `Mitfuehren`), und in `Mauslage` sogar doppelt: dort war
zusätzlich ein `s == 0`, und ein **Vergleich** mit einem Geheimwert wirft
genauso wie das Rechnen.

Die richtige Frage steht seit jeher in `Kern/Werte.lua`: **`W.Lesbar`**, die
einzige Stelle, die `issecretvalue` ruft. Sie fragt jetzt in `Zahl()` und vor
jeder Rechnung mit einem Rahmenmaß.

### Warum kein Lauf das finden konnte

`Pruefung/stube.lua` macht `issecretvalue(v) = (v == "GEHEIM")` — ein
**String**. In der Prüfstube fing `type(x) == "number"` den Geheimwert also
korrekt ab; im Spiel ließ dieselbe Zeile ihn durch. Die Attrappe machte die
Frage unstellbar und jede Prüfung darüber grün.

Das ist dasselbe Muster wie bei `IsMouseEnabled` in 0.54.1, und es ist das
zweite Mal in zwei Fassungen: **eine Attrappe, die einen Zug der Engine
nachspielt, statt ihn abzubilden, behauptet dasselbe wie der Code — und dann
ist die Frage nicht mehr zu stellen.**

Die Stube kennt jetzt geheime **Zahlen** (`welt.geheimzahlen`). Sie werfen dort
nicht — das kann Lua 5.1 nicht nachstellen —, aber sie gehen durch `type()`
hindurch und werden von `W.Lesbar` erkannt. Damit ist die ganze Klasse dieser
Fehler prüfbar.

### Der Kopfkommentar war zu zuversichtlich

Er begründet seit jeher, warum auf einer Attrappe gezogen wird und nicht auf
einem echten Knopf, und schließt: „darum fasst die Vorschau nie einen Charakter
an". Die Meldung beweist das Gegenteil. **Woher der Geheimwert stammt, ist
damit noch nicht beantwortet** — die Rechnung hält ihn seitdem aus, und das ist
die Hausregel: kein roher Geheimwert geht nach innen.

### Zur Prüfung

`designer_dry` Abschnitt 4b ist neu: derselbe Zug wie 4, aber mit geheimen
Maßen. Gemessen wird, dass `W.Lesbar` wirklich gefragt wurde (Instrumentbeleg
über den Fragenzähler der Stube) und dass der Eintrag danach **unverändert**
bleibt — kein Anker, also kein geratener Versatz. Ein Indikator, der
zurückspringt, sagt dem Nutzer, dass der Zug nicht gezählt hat; ein geratener
Versatz wäre schlimmer.

Die Getter werden dabei direkt ersetzt und nicht die Felder dahinter:
`Mitfuehren` setzt die Region während des Zuges neu, über die Felder wäre das
Maß beim Loslassen also wieder gewöhnlich. Im Spiel bleibt es geheim, weil die
ganze Ankerkette es ist.

**Vier Gegenproben (`gegen63.py`), alle beißend — nach einer Verschärfung.**
Eine blieb zunächst stumm (die Skalierung in `Mauslage`), weil der Lauf sie nie
geheim machte. Die Prüfung macht das jetzt auch, statt die Mutation
wegzulassen.

### Offene Schuld

- **Woher der Geheimwert in der Designer-Vorschau kommt**, ist noch offen. Er
  wirft nicht mehr, aber die Frage steht.
- Unverändert: die Breite des Fensters, der Ring in Klassenfarbe.

---

## 0.55.2 — Ein Zug, der nicht rechnen kann, fängt nicht an

0.55.1 hat den Wurf beim Ziehen behoben, indem `Zahl()` auf den Rückfall `0`
ging. **Das war schlimmer als der Fehler davor.** Gemeldet:

> wenn ich jetzt mit der Maus die Stufe anfasse springt sie nach unten in die
> Ecke

Und das stimmt genau: `ZugStart` rechnet `dx = Zahl(region:GetLeft(), 0) - mx`.
Mit dem Rückfall wird daraus `0 - mx`, und `Mitfuehren` setzt die Region
daraufhin auf `-vl` — in die untere linke Ecke. Ein Wurf ist zu sehen; ein
Sprung sieht nach einer Einstellung aus.

`ZugStart` prüft jetzt selbst, ob die Lage lesbar ist, und **steigt aus, bevor
es anfängt**: kein `OnUpdate`, kein Verschieben. Der Indikator bleibt liegen,
wo er liegt.

### Die Ursache ist gefunden

`I.Vorschau` ruft `I.Fuellen(teil, eintrag, I.VorschauCharakter(rahmen), …)` —
also **mit** einem echten Charakter. `UnitName` darf geheim sein, ein `SetText`
mit einem geheimen Wert macht die Ankerkette abwärts geheim, und der Designer
kann die Region danach nicht mehr ausmessen.

Der Kopfkommentar von `Oberflaeche/Designer.lua` hielt genau das für
ausgeschlossen („darum fasst die Vorschau nie einen Charakter an"). Das war
einmal wahr — bis **0.42.0** die Vorschau auf den echten Charakter umstellte.
Der Kommentar hat die alte Annahme konserviert, und die ganze Ziehrechnung hing
daran.

### Was absichtlich *nicht* geändert wurde

Die naheliegende Behebung wäre, einen geheimen Text in der Vorschau durch den
Beispielwert zu ersetzen. Sie war schon gebaut — und ist wieder herausgenommen:
sie kippt die Entscheidung von 0.42.0, und `designer_dry` hält diese
ausdrücklich fest („ein Geheimwert in einem FontString ist kein Fehler, sondern
der Zweck der Sache"). Dann stünde in der Vorschau wieder „Beispiel" statt des
eigenen Namens. Das ist eine Produktentscheidung und keine, die beim Beheben
eines Absturzes nebenbei fällt.

**Die Folge, offen benannt:** Auf einer Vorlage, deren Vorschau einen geheimen
Namen zeigt, lässt sich derzeit **kein Indikator ziehen**. Versatz und Anker
sind weiter über die Regler auf der rechten Seite zu stellen. Welcher Weg der
richtige ist — Vorschau mit Beispielwerten, oder die Ziehrechnung von den
Regionmaßen unabhängig machen —, gehört in eine eigene Runde.

### Zur Prüfung

`designer_dry` 4b misst jetzt das Richtige: nicht mehr, *womit* `ZugStart`
rechnet, sondern dass er **gar nicht erst anfängt** (kein `OnUpdate`).

**Fünf Gegenproben (`gegen63.py`), alle wie bestellt — davon zwei als Grenze.**
Seit der Riegel in `ZugStart` sitzt, liegen die Riegel in `Zahl()` und
`Mauslage` dahinter und werden von diesem Lauf nicht mehr erreicht. Sie bleiben
trotzdem stehen: `Zahl()` wird in der ganzen Datei benutzt und nicht nur beim
Ziehen, `Mauslage` auch aus `Mitfuehren`. Das ist im Skript als Grenze benannt
und nicht als Erfolg verbucht.

### Offene Schuld

- **Ziehen auf Vorlagen mit geheimem Namen** (siehe oben).
- Unverändert: die Breite des Fensters, der Ring in Klassenfarbe.

---

## 0.55.3 — Ziehen geht wieder, ohne die Vorschau zu entkernen

0.55.2 hat das Ziehen auf Vorlagen mit geheimem Namen ganz abgeschaltet — die
offene Schuld stand dort benannt, und sie ist jetzt eingelöst. Die Kette, dreimal
teuer bezahlt:

| | |
|---|---|
| 0.55.0 | `GetLeft`/`GetWidth` kamen geheim, die Rechnung **warf** |
| 0.55.1 | `Zahl()` ging auf den Rückfall `0` — der Indikator **sprang** beim Anfassen in die Ecke |
| 0.55.2 | der Zug fing gar nicht erst an — Ziehen **ging nicht mehr** |
| 0.55.3 | der Text wird **für die Dauer des Zuges** getauscht |

### Wie

`ZugStart` prüft, ob die Lage lesbar ist. Ist sie es nicht und handelt es sich um
einen Textindikator, setzt es für die Dauer des Zuges den **Beispielwert der
Quelle** ein — nicht irgendeinen: er ist ungefähr so breit wie das Echte, ein
„X" ließe den Indikator beim Anfassen in der Breite springen. Damit ist die
Ankerkette wieder messbar. Das Ende des Zuges ruft ohnehin `Auffrischen()`, und
die Vorschau steht wieder mit dem echten Charakter da.

**Die Entscheidung von 0.42.0 bleibt damit unangetastet:** im Ruhezustand zeigt
die Vorschau den echten Charakter, Geheimwerte eingeschlossen. Nur während die
Region ausgemessen werden *muss*, steht der Beispielwert da.

Der Riegel von 0.55.2 bleibt dahinter stehen: hilft der Tausch nicht (kein Text,
oder die Lage ist aus einem anderen Grund geheim), fängt der Zug weiterhin nicht
an. Der Rückfall `0` wäre das Falscheste von allem.

### Zur Prüfung

`designer_dry` 4c ist neu und stellt den Fall **getreu** nach: die Getter geben
den Geheimwert, *solange der Text geheim ist* — wie im Spiel. 4b bleibt daneben
stehen und stellt den härteren Fall (die Lage bleibt geheim, komme was wolle);
ohne 4c wäre der ganze neue Weg ungeprüft, weil in 4b der Tausch nichts bringt.

Gemessen wird dabei ein Textindikator und nicht der aus Abschnitt 4 — dort wird
der *letzte* Griff genommen, und das ist ein `auren`-Teil ohne Text.

**Sieben Gegenproben (`gegen63.py`), alle wie bestellt**, zwei davon als
**Grenze** benannt: seit der Riegel in `ZugStart` sitzt, liegen die in `Zahl()`
und `Mauslage` dahinter und werden von diesem Lauf nicht mehr erreicht. Sie
bleiben trotzdem stehen — `Zahl()` wird in der ganzen Datei benutzt, `Mauslage`
auch aus `Mitfuehren` — und sind als Grenze verbucht, nicht als Erfolg.

Eine war zunächst stumm: der Rückfall, wenn `I.Beispiel` für eine Quelle nichts
hergibt. In der Prüfstube liefert es immer. Die Prüfung nimmt es jetzt
vorübergehend weg — ein **leerer** FontString ist im Designer nicht anzufassen,
der Indikator wäre nach dem Ablegen nie wieder zu finden.

### Offene Schuld

- Unverändert: die Breite des Fensters, der Ring in Klassenfarbe.

---

## 0.55.4 — Die Frage war vier Fassungen lang die falsche

Gemeldet: „geht immer noch nicht, reagiert zwar auf Klick aber bewegt sich
nicht — was mich wundert, dass es bereits funktioniert hat".

Beides stimmt. Der Texttausch aus 0.55.3 **konnte nicht wirken**: WoW rechnet
das Layout erst im nächsten Durchlauf, `GetLeft()` unmittelbar nach `SetText()`
gibt noch den alten, geheimen Wert. Der Zug stieg also weiter aus.

| | |
|---|---|
| 0.55.0 | gerechnet → es **warf** |
| 0.55.1 | Rückfall `0` auf `GetLeft` → `dx = -mx`, der Indikator **sprang aus der Vorschau** |
| 0.55.2 | Zug fängt nicht an → Ziehen **ging gar nicht** |
| 0.55.3 | Text für den Zug getauscht → **wirkungslos** |
| 0.55.4 | gemessen wird **gar nichts mehr** |

### Die Einsicht

Während des Zuges setzt `Mitfuehren` die Region **selbst**:

```lua
P.Punkt(region, "BOTTOMLEFT", vorschau, "BOTTOMLEFT", ox, oy)
```

Der Designer *weiß* also, wo sie liegt — er hat sie dorthin gesetzt. Vier
Fassungen lang hat `ZugEnde` sie trotzdem ausgemessen. `Mitfuehren` merkt sich
jetzt `ox/oy`, und `BesterAnker` nimmt sie entgegen. Gemessen wird nur noch,
wenn es keine gemerkte Lage gibt (ein Klick ohne Zug).

Die **Maße** fehlen dann immer noch; ist die Region nicht messbar, gilt sie als
Punkt (0 × 0). Dann fallen die neun Ankerpunkte zusammen, und gewählt wird der
Vorschauanker, der ihrer linken unteren Ecke am nächsten liegt. Nicht so genau
wie mit echten Maßen — aber richtig genug, um abzulegen.

Der Greifabstand ist bei nicht messbarer Lage **null**: der Indikator fängt mit
seiner Ecke unter dem Zeiger an. Das ist *nicht* der Rückfall aus 0.55.1 — dort
stand `dx = Zahl(GetLeft(), 0) - mx`, also `dx = -mx`, und `Mitfuehren` setzte
die Region auf `-vl`. Zwischen „die Ecke liegt unter dem Zeiger" und „der
Indikator ist weg" liegen genau diese zwei Zeichen.

Der Texttausch aus 0.55.3 ist wieder entfernt — er hat nichts bewirkt und war
nur eine Stelle mehr, an der etwas schiefgehen kann.

### Zur Prüfung

`designer_dry` 4b prüft jetzt nicht mehr „es wirft nicht", sondern **dass der
Zug läuft und am Ende ein Anker dasteht, der zur Zeigerstelle passt**. „Wirft
nicht" wäre auch wahr, wenn gar nichts passierte — und genau das war 0.55.2.

Zwei stumme Stellen in der eigenen Prüfung sind dabei aufgefallen und
geschärft: Der erwartete Anker war zufällig derselbe, den Abschnitt 4 kurz
zuvor geschrieben hatte — eine Gegenprobe, die `ZugEnde` wieder messen ließ,
blieb damit grün. Jetzt wird vorher ausdrücklich ein anderer gesetzt.

**Fünf Gegenproben (`gegen63.py`), alle beißend**, keine stumm, keine als
Grenze.

### Offene Schuld

- Unverändert: die Breite des Fensters, der Ring in Klassenfarbe.

---

## 0.55.5 — Eine leere Vorlage sieht jetzt leer aus

Gemeldet: „eigentlich müsste der Rahmen ohne Indikatoren komplett leer sein, er
sieht aber so aus, das verwirrt" — bei einer Vorlage mit **leerer**
Indikatorliste zeigte die Vorschau eine grüne Fläche über die halbe Knopfbreite.

Auf der Vorschaufläche lag ein **festes Balkenabbild**, einmal eingebaut „damit
die Vorschau nicht leer aussieht". Mit 0.54.0 ist es doppelt falsch geworden,
und beides fiel erst jetzt auf:

- **Der Lebensbalken ist seitdem ein Indikator** und bringt sein eigenes Abbild
  mit. Das feste zeigte einen Balken, den es in der Vorlage gar nicht gibt — und
  wer ihn dort sieht, sucht ihn in der Liste links vergeblich.
- **Gefärbt hat es sich aus `aussehen.eigen`** — einem Schlüssel, den
  `Kern/Speicher` mit 0.54.0 geräumt hat (die Farbe steht jetzt im Eintrag). Es
  griff also immer der Rückfall, und das war das Grün.

Die Attrappe ist weg. Eine leere Vorlage sieht jetzt leer aus, und das ist die
Wahrheit: am echten Knopf stünde dort auch nichts.

### Zur Prüfung

**Gemessen wird auf der Fläche und nicht an den Teilen.** `#D.teile` war die
ganze Zeit richtig (null), die Fläche trug trotzdem etwas — eine Behauptung über
die Zahl der Teile hätte den Fehler nie gefunden. Dafür zwei kleine
Erweiterungen, beide keine Nachbildung eines Engine-Verhaltens, sondern eine
Messmöglichkeit:

- `Pruefung/stube.lua` vermerkt erzeugte Texturen am Elternteil (im Spiel gibt
  es dafür `GetRegions()`).
- Der Designer gibt seine Vorschaufläche heraus (`D.Flaeche()`).

`designer_dry` 4d prüft: leere Vorlage → keine Teile **und** nichts auf der
Fläche; mit Indikator wieder ein Abbild; und ein **Instrumentbeleg für die
Messung selbst** — eine selbst angelegte Textur muss auftauchen, sonst wäre die
Null auch wahr, wenn die Fläche voll wäre.

Der Abschnitt sichert die Einträge **vollständig** und die Auswahl, bevor er die
Vorlage leert. Beides hat beim Schreiben gefehlt und die folgenden Abschnitte
rot gemacht — an Stellen, die mit dieser Frage nichts zu tun haben.

**Sieben Gegenproben (`gegen63.py`), alle beißend**, keine stumm.

### Offene Schuld

- Unverändert: die Breite des Fensters, der Ring in Klassenfarbe.

---

## 0.56.0 — Die Liste bestimmt, was vorn liegt

Gemeldet: „die Ebeneneinteilung beim Bau der einzelnen Frames muss überarbeitet
werden, da wir jetzt fast alles über Indikatoren machen muss die Möglichkeit
bestehen den Lebensbalken zum Beispiel immer auf die unterste Schicht zu
bringen, aktuell überlagert er immer alles".

Der Befund stimmt, und der Grund stand seit jeher im Kommentar von
`Rahmen/Knopf.lua`: **ein StatusBar ist ein eigener Rahmen, kein Zeichenlayer.**
Er liegt damit über *allen* Regionen seines Elternteils — auch über einem
FontString im Layer OVERLAY. Alle Indikatoren einer Ebene hingen am selben
Rahmen, innerhalb einer Ebene gab es also keine Reihenfolge, und mit drei
Schaltern war „ganz unten" nicht erreichbar.

### Die Entscheidung

Auf Rückfrage: **Ebene grob, Liste fein** — die drei Ebenen bleiben als grobe
Einteilung, und innerhalb einer Ebene entscheidet die Reihenfolge der
Indikatorliste. **Oben in der Liste liegt vorn**, wie Ebenen in einem
Bildbearbeitungsprogramm. Den Lebensbalken schiebt man mit „Runter" nach unten.

### Wie

**Je Indikator ein eigener Zwischenrahmen**, Kind des Ebenenrahmens, mit eigener
Rahmenebene. Anders ist es nicht zu haben: eine Region hat keine eigene
Rahmenebene, sie erbt die ihres Elternteils.

Drei neue öffentliche Stellen in `Rahmen/Indikator.lua`, und sie sind die
einzigen: `I.EbeneBasis` (die drei Bandbasen), `I.EbeneFuer(ebene, position,
anzahl)` (die Rechnung) und `I.Schicht` (legt den Zwischenrahmen an und merkt
ihn). Knopf und Designer rufen dieselbe Rechnung — **eine vorhandene Doppelung
ist dabei weggefallen**: die Zahlen 1/5/10 standen bis 0.55.5 in
`Rahmen/Knopf.lua` *und* in `Oberflaeche/Designer.lua`.

Die Bandbasen sind jetzt **1 / 301 / 601**, Stufe 10, 30 Plätze je Band.
Vorgerechnet statt geraten: innerhalb einer Stufe brauchen die Module −1 bis +6
(`Kern/Aussehen` −1, `Module/Ressourcenbalken` +5 und +6, `Module/Auren` +1,
`Module/Heilvorschau` +1), also acht — zehn gewählt. Dass die Zahlen frei sind,
wurde vorher nachgeprüft: gespeichert ist der **Schlüssel**
(`"flaeche"`/`"mitte"`/`"ueber"`), nie die Zahl. `SetFrameLevel` hat keine
dokumentierte Obergrenze (`SimpleFrameAPIDocumentation.lua:1279-1289`, kein
`Min`/`Max`); Blizzard selbst benutzt bis 10000.

**Abgeschaltete und reine Vorschau-Arten zählen beim Platz mit.** Der Designer
zeigt alle Einträge, und ein Haken „aus" darf die Schichtung der Nachbarn nicht
verschieben.

Die Arten, die ein Modul baut (Lebens-, Ressourcen-, Fähigkeitenbalken), holen
ihren Elternrahmen über `I.EbeneZu` — das kennt nur den Schlüssel, nie den
Listenplatz. `Module/Indikatoren` setzt ihre Rahmenebene darum selbst, in einem
**zweiten Modulhaken, der sich bei `PLAYER_LOGIN` anmeldet** und damit als
letzter läuft: die Rahmen der später geladenen Module gibt es beim Aufbauen noch
nicht. Nicht die TOC umsortieren, sondern den Haken sich hinten anstellen
lassen.

Zwei Funde aus Blizzards Quellbaum sind dabei eingebaut worden:
`GetFrameLevel` trägt `SecretReturnsForAspect` (kann also einen Geheimwert
liefern — `Rahmen/Knopf.lua` las ihn bis jetzt roh), und `SetFrameLevel` ist
`IsProtectedFunction`, im Kampf auf einem Kind eines geschützten Knopfes also
gesperrt. Beide Wege liegen jetzt in `Kern/Kampf.Aufschieben`, der
Schichtungsblock unter eigenem Schlüssel.

Im Designer steht die Richtung im Seitentext, und `/sana indikatoren` nennt
Bänder, Stufe, Plätze und den Satz „Oben in der Liste liegt vorn."

### Zur Prüfung

**33 Durchläufe, sechs Welten grün.** Sieben Behauptungen in drei Läufen hielten
den alten Zustand fest und sind nachgezogen — vier davon prüfen jetzt über den
Zwischenrahmen (`:GetParent():GetParent()`), zwei Quelltext-Riegel in
`deckkraft_dry` fragen nach `I.EbeneBasis` statt nach den alten festen Zahlen.
Gegengeprüft: lässt man `I.Schicht` den Ebenenrahmen selbst zurückgeben,
schlagen genau diese Zeilen wieder an.

**19 Gegenproben, keine stumm.** Zwei haben echte Änderungen erzwungen: ein
zweiter Aufruf der Schichtung am Ende von `Aufbauen` war ein Riegel vor
demselben Tor und zugleich der schwächere (dort fehlen die Rahmen der
nachgeladenen Module) — entfernt. Und eine Behauptung maß eine Ungleichung, wo
sie die genaue Ebene messen musste; sie blieb grün, weil im Spiel immer
mindestens zwei Auffrischdurchgänge laufen und ein falsch gelegter Balken dabei
von selbst heilt. Jetzt gibt es einen Abschnitt mit **genau einem** Durchgang.

### Zwei Funde am Werkzeug

Beim Bauen der Pakete lag ein `__pycache__` im Baum — angelegt von mir selbst,
als ich `Werkzeug-umlaute.py` als Modul importiert habe, um nicht fünfzehn
Minuten über den ganzen Baum zu laufen. Es hätte **mit ausgeliefert** werden
können: `--exclude "Werkzeug-*"` greift darauf nicht. Jetzt steht
`__pycache__` in der `.gitignore` und in beiden Zweigen von
`Werkzeug-verteilen.sh`. Die Dateizahl des Spielpakets bleibt bei **134** — und
sie ist genau der Riegel, der den Fund gemacht hat.

### Offene Schuld

- **`Module/Heilvorschau.lua` setzt seine Ebene in `Anlegen` statt in
  `Stellen`** und schreibt die `+1` ab. Ein Einzeiler dort macht das Mitziehen
  in `Module/Indikatoren` überflüssig und nimmt eine zweite Wahrheit weg.
- **`Module/Auren` benutzt `I.EbeneZu` gar nicht**, sondern eine eigene
  Zweiweiche — ein Aurenindikator mit `ebene = "mitte"` landet auf „ueber". Alte
  Schuld, jetzt sichtbarer.
- **`Module/Ressourcenbalken` +5/+6** sind toter Ballast geworden: der
  Schichtungslauf überschreibt sie mit der genauen Stufe.
- Unverändert: die Breite des Fensters, der Ring in Klassenfarbe.

---

## 0.57.0 — Das Fenster wird breit, und alles darin wächst mit

Gemeldet: „bitte das Hauptfenster vergrößern und variabel machen mit der
Zugecke".

Die Höhe ließ sich seit 0.50.0 ziehen. Die Breite nicht, und der Grund stand
als Kommentar genau dort: **`Einhaengen()` hängt jeden Baustein nur links an
und gibt ihm seine Breite einmal beim Bauen.** Ein breiteres Fenster wäre ein
Fenster mit denselben schmalen Reglern darin gewesen. Das Mitwachsen stand
seitdem als offene Schuld im Changelog; diese Runde löst sie ein.

### Die Entscheidungen des Nutzers

Drei, alle vorab gefragt: **Ecke plus rechter Rand** (drei Griffe statt einem),
**größere Vorgabe** (880 statt 680), und der gewonnene Platz geht **ganz in die
rechte Designerspalte**.

Dazu eine vierte, die sich erst beim Bauen stellte. Die schwebende
Designer-Vorschau braucht neben dem Fenster rund 224 Einheiten; auf einem Schirm
von 2560 × 1440 deckelte das die Inhaltsbreite auf 684 — genau daher kamen die
680. Gefragt, was ihm lieber ist, hat der Nutzer **„880 trotzdem, Vorschau
weicht"** gewählt: der Kasten ist frei ziehbar und merkt sich seine Lage je
Vorlage.

### Wie

**`Bemessung(halter, eltern, breite, fn)`** ist die eine neue Stelle. Ein
Baustein gibt seine Breitenrechnung dort ab, statt sie im Rumpf zu verbrauchen;
sie läuft **sofort** und noch einmal bei jedem Zug. Dass sie sofort läuft, ist
der Punkt: so nimmt das Bauen genau denselben Weg wie das Ziehen, und es gibt
keine zweite Wahrheit darüber, wie breit eine Marke ist.

Dazu nimmt **`Nutzbreite` jetzt auch eine Funktion** als Breite an — dieselbe
Form, die `F.Rollfach` seit 0.50.0 für die Höhe hat. Das ist der Weg, auf dem
eine *abgeleitete* Breite mitwächst: die halbe Spalte im Designer reicht
`Halb` weiter, nicht die Zahl 204, und braucht sich nirgends anzumelden.

**Achtzehn Bausteine** sind umgebaut, nicht siebzehn. Der achtzehnte ist
`F.Schriftwahl` — er lebt in einer eigenen Datei, weil er additiv an den
Baukasten geht, und wurde genau deshalb beim Zählen übersehen. Gefunden hat ihn
eine Gegenprobe, die **jeden** Baustein der rechten Designerspalte vor und nach
dem Zug nachgemessen hat: 83 gewachsen, einer stehengeblieben.

Die Reihenfolge in `F.BreiteGesetzt()` ist nicht beliebig: erst die Breiten,
dann die Kopfzeile, dann die Höhen. Zwei Bausteine leiten ihre **Höhe aus ihrer
Breite** ab — `F.Hinweis` misst den umgebrochenen Text, und die Kopfzeile jeder
Seite tut dasselbe mit ihrer Beschreibung. Wer nur die Breite nachzieht, bekommt
abgeschnittenen Text.

Die drei Griffe teilen sich eine Funktion; was sie unterscheidet, sind vier
Dinge: Sitz, Größe, Striche und der Punkt für `StartSizing`. Die Ecke ist ein
**Winkel aus zwei kurzen Strichen**, kein Dreieck — eine eigene Grafikdatei
wollte sie nicht wert sein, und Sana baut seine Formen seit 0.35.0 aus Flächen
und Rändern. Was nach dem Ziehen gespeichert wird, hängt davon ab, welcher
Griff gezogen wurde: der Höhengriff schreibt keine Breite zurück.

### Der eigentliche Fund

**Die Attrappe war blind.** `GetStringHeight` gab die Höhe aus der *Textlänge*
zurück — 60 Zeichen je Zeile, ganz gleich, wie breit der Text gesetzt war. Damit
war „ein Hinweis wird im schmaleren Fenster höher" im ganzen Prüfgerüst **nicht
zu fragen**. Das ist dieselbe Lehre wie bei `IsMouseEnabled` (0.54.1) und
`issecretvalue` (0.55.1), nur von der anderen Seite: sie hat nichts Falsches
behauptet, sie konnte nichts sehen — und das fällt nicht auf, weil blinde Läufe
grün sind.

Die neue Fassung ist **kalibriert, nicht geraten**: 680 Einheiten tragen 60
Zeichen, also genau das Verhältnis, das bisher stillschweigend galt. Neu ist nur
die Abhängigkeit. Eine selbstgewählte Zahl hätte ein Dutzend Läufe rot gefärbt,
ohne dass sich am Code etwas geändert hätte — rot aus Willkür, und das ist
schlimmer als gar keine Messung.

Sie meldete sofort zwei echte Mängel:

- **`KLICK_UNTEN` war von Hand gezählt** (76 = Knopfreihe plus Hinweis) und galt
  nur, solange der Hinweis darunter auf eine Zeile passte. Die Klickseite lief
  unten hinaus — mit der alten Breite um 20 Einheiten. Die Zahl steht jetzt auf
  dem **gemessenen** Wert 84. Richtig wäre, die unteren Teile an den unteren Rand
  zu hängen statt in den Stapel; das steht unten als Schuld.
- **Die Kopfzeilenprüfung lief gegen einen toten Zweig.** Ihr Kommentar sagte es
  selbst: keine der zehn Beschreibungen war kurz genug, um die Kopfzeile auf ihr
  Mindestmaß schrumpfen zu lassen. Im breiteren Fenster bricht dieselbe
  Beschreibung eine Zeile früher um, und der tote Zweig ist der Normalfall.

Und ein dritter kam aus der Gegenprobe des Designer-Umbaus: **unter 596
Inhaltsbreite hängt die rechte Spalte aus dem Fenster**, weil ihr Boden bei 360
liegt. `INHALT_MIN` stand auf 560 — jetzt auf 596, und zwar gerechnet:
206 + 10 + 360 + 20.

### Zur Prüfung

**33 Durchläufe, sechs Welten grün. 13 Gegenproben, keine stumm.**

Nachgezogen sind fünf Behauptungen, die den alten Zustand festhielten — darunter
die, die die Breite *festnagelte* („min und max sind dieselbe Zahl"); sie bewacht
jetzt das Gegenteil. Zwei Läufe messen ihre Frage neu in einer **schmal
gemachten** Welt: „die Vorschau steht rechts daneben" und „die Lupe verschiebt
sie nicht" sind nur dort zu stellen, wo der Kasten überhaupt frei liegt —
geklemmt läge er bei jeder Lupe gleich, aus dem falschen Grund. Wegdefinieren
wäre der Fehler gewesen.

Neu sind `7c3` (die drei Griffe, der Zug in der Breite, das getrennte
Speichern, und dass der Hinweis im schmaleren Fenster wirklich höher wird),
`2b2` (der Zuwachs kommt ganz rechts an, links behält seine 206) und `2b3` (am
unteren Anschlag hängt nichts heraus).

Eine Zahl ist dabei gefallen, die niemand hätte treffen können:
`MaxInhaltBreite()` gab 904,33 zurück, während `BreiteGeklemmt` auf 904 rundet —
eine Obergrenze, die selbst nie erreichbar ist. Gefunden beim ersten Lauf der
neuen Behauptung.

### Was nur im Spiel zu sehen ist

- **Ob die Ecke beim Anfassen springt.** Blizzard gibt seinem eigenen Eckgriff
  `StartSizing("BOTTOMRIGHT", alwaysStartFromMouse)` mit
  (`SimpleFrameAPIDocumentation.lua:1565`). Der Strich von 0.50.0 läuft ohne das
  zweite Argument, und darum haben alle drei Griffe es nicht — eine Änderung an
  etwas, das nachweislich trägt, braucht einen Grund. Springt die Ecke, ist das
  der Grund.
- Ob 880 auf dem Schirm des Nutzers als Startbreite angenehm ist, und wo die
  Vorschau beim ersten Öffnen landet.

### Offene Schuld

- **Die unteren Teile der Klickseite hängen im Stapel statt am unteren Rand.**
  Darum muss `KLICK_UNTEN` überhaupt stimmen. Nachträglich messen wirkt nicht:
  ein zweiter Durchgang setzt die Höhe des Rollfachs neu, aber nicht den
  Stapelmerker — die Teile darunter hängen an festen Punkten.
- Unverändert aus 0.56.0: `Module/Heilvorschau` setzt seine Ebene in `Anlegen`
  statt in `Stellen`, `Module/Auren` benutzt `I.EbeneZu` nicht, die +5/+6 im
  Ressourcenbalken sind toter Ballast, und der Ring in Klassenfarbe fehlt.

---

## 0.58.0 — Der Regler bekommt eine Zahl zum Tippen und zwei Knöpfe

Gemeldet: „bei den Slidern auch direkte Zahleneingaben ermöglichen und
einzelschritt mit + und - pro slider".

### Erst die API

Blizzard hat dafür `MinimalSliderWithSteppersMixin`
(`Blizzard_SharedXML/Shared/Slider/MinimalSlider.lua`). Er bringt **Stepper**
mit, aber **keine Zahleneingabe** — nur ein Label —, und er hängt an der Vorlage
`MinimalSliderWithSteppersTemplate` samt Blizzards Knöpfen und Atlas. Genau
diese Vorlage ist in 0.35.0 aus Sana herausgeflogen, zusammen mit ihrem kargen
Rückfall.

Übernommen ist darum die **Technik, nicht die Datei** — dieselbe Regel, die für
den Vorgänger gilt. Zwei Dinge daraus waren das Lesen wert:

- `OnStepperClicked` (`:94-104`) rechnet `SetValue(wert ± GetValueStep)` und
  überlässt dem `OnValueChanged` alles Weitere. Sanas Regler rundet, klemmt und
  schreibt dort schon — ein zweiter Weg dorthin wäre die zweite Wahrheit
  gewesen.
- `UpdateStepperStates` (`:118-120`) prüft den Anschlag mit **`schritt * 0,5`
  als Toleranz** statt mit einem Gleichheitsvergleich. Der Grund ist
  Gleitkomma: ein Regler mit Schrittweite 0,05 trifft sein Maximum als Summe von
  Zwanzigsteln oft nur auf zwölf Stellen genau. Das hätte ich selbst falsch
  gemacht.

### Die Entscheidungen des Nutzers

Drei, alle vorab gefragt: **+ und − in die obere Zeile**, links und rechts der
Zahl; **die Zahl ist immer ein Eingabefeld**, nicht erst auf Klick; und eine
Eingabe außerhalb der Grenzen wird **auf die Grenze geklemmt**, nicht verworfen.

Neben der Schiene wäre der naheliegende Platz für die Knöpfe gewesen — auf einer
ganzen Seite ist dort frei, weil die Schiene auf `BLIZZ_REGLER` (250) gedeckelt
ist. In der halben Designerspalte aber **ist** die Schiene der ganze Baustein,
und die Knöpfe hätten sie jedes Mal gekürzt. Oben kostet es nur Beschriftung,
und davon ist mehr da als Schiene.

### Wie

Das Zahlfeld baut **`FeldBauen`** — dieselbe Funktion, die hinter `F.Feld`
steht. Damit kommen Fokusrand, „Escape verwirft", „kein AutoFocus" und das
Enter-Verhalten mit, ohne dass irgendetwas davon ein zweites Mal dasteht. Die
Knöpfe sind `KnopfRoh`, wie jeder andere Knopf in Sana.

`halter.anzeige` **behält seinen Namen**, obwohl aus dem FontString ein
Eingabefeld geworden ist: die Frage „was steht neben der Beschriftung" ist
dieselbe geblieben, und eine Prüfung, die sie stellt, soll sie weiter stellen
können.

Zwei Vorwärtsdeklarationen waren nötig — `FeldBauen` steht dreihundert Zeilen
hinter `F.Regler`, weil die Datei nach Bausteinen sortiert ist und nicht nach
Abhängigkeiten. Den Regler nach hinten zu schieben wäre die größere Änderung
gewesen.

### Eine Zeile, die nichts tat

Die Gegenprobe zum Klemmen blieb **stumm**: man konnte das `Runden(z)` im
Feld-Schreiber ersatzlos herausnehmen, ohne dass ein Lauf es merkte. Der Grund
ist einfach — das `OnValueChanged` des Reglers rundet und klemmt jeden Wert, der
hereinkommt, und tat es schon vorher. Die Zeile war dieselbe Rechnung ein
zweites Mal.

Sie ist gestrichen. Dass eine Gegenprobe stumm bleibt, ist kein Formfehler,
sondern genau das Kennzeichen einer Zeile, die nichts tut.

Was bleibt, ist die Prüfung auf `tonumber`: `Runden()` gibt bei allem, was keine
Zahl ist, das **Minimum** zurück — wer es ungeprüft füttert, macht aus einem
Vertipper eine 0.

### Zur Prüfung

**33 Durchläufe, sechs Welten grün. 10 Gegenproben, keine stumm.**

Eine Behauptung war nachzuziehen, und sie ist die interessanteste der Runde:
`bedienteile_dry` verlangte, dass `h.minus` **nicht** existiert — „der Regler ist
in ein Knopfpaar zurückgefallen". Gemeint war der karge Rückfall aus der Zeit vor
0.35.0: zwei Knöpfe **statt** eines Reglers. Seit dieser Runde gibt es die zwei
Knöpfe wieder, aber als Teil desselben einen Weges und nicht als Ersatz. Was die
alte Zeile wirklich bewacht hat — *ein Weg, kein Zweig nach Client* —, bewachen
jetzt Regler und Stepper gemeinsam, und der Weltenlauf fährt sie auch mit
`KARG=1`.

Neu ist der Abschnitt `3b`: dass die Zahl ein Feld ist, dass ein Klick genau
einen `schritt` geht, dass Getipptes erst bei Enter ankommt, dass 500 zu 10 und
−7 zu 0 wird, dass ein Vertipper den Wert **nicht** ändert, und dass die Knöpfe
am Anschlag sperren **und** abblenden — zwei Zeugen, denn wer nur eines tut, hat
entweder einen Knopf, der aussieht als könnte er und nicht tut, oder einen, der
stumm bleibt, ohne dass man sieht warum. Dazu, dass sie in der Mitte wieder
aufmachen: „geht aus" ohne „geht wieder an" hätte einen Knopf durchgelassen, der
einmal sperrt und nie mehr öffnet.

Die letzte Zeile kam aus einer Gegenprobe, die als Grenze begann: setzt man
`OBEN_FEST` auf 0, läuft die Beschriftung unter den Minusknopf, und **kein Lauf
fing das**. Jetzt wird an den Rändern gemessen, nicht gegen die Konstante — eine
abgeschriebene Zahl wäre genau dann falsch, wenn sie es im Code auch ist.

### Was nur im Spiel zu sehen ist

- Ob die obere Zeile mit vier Teilen noch ruhig wirkt, und ob 18 Einheiten für
  die Knöpfe mit der Maus gut zu treffen sind.
- Ob die Beschriftung in der halben Designerspalte noch lang genug bleibt.
- **Das Komma.** `tonumber("0,25")` ist `nil`, die Eingabe wird also verworfen;
  getippt werden muss `0.25`. Ob das stört, zeigt erst der Gebrauch — eine
  stillschweigende Umdeutung von Komma zu Punkt wäre eine Annahme über die
  Spracheinstellung, die Sana nicht treffen will.

---

## 0.59.0 — Drei Reihen links, und die Knöpfe sagen, was sie tun

Gemeldet, mit Bild: „den Button aus Kata.... so gestalten das man das komplette
Wort lesen kann, Hoch unt Runter bitte durch Ebene+ und Ebene - ersetzen".

### Warum „aus Kata..." abgeschnitten war

Nicht die Spalte war zu schmal, sondern die **Teilung darin**. `F.Liste` gibt
einer Beschriftung die halbe Breite (`MarkenVersatz`) — von den 180 Einheiten
der linken Spalte blieben der Liste also 90, und „aus Katalog" braucht mehr.

Die Beschriftung ist jetzt weg, die Liste hat alle 180, und der Satz steht im
Wert: **„Anlegen: aus Katalog"**. Das Wort fehlt damit nicht, es ist dorthin
gewandert, wo es hingehört — eine Liste, die nichts liest, sondern etwas
*anlegt*, beschreibt sich besser durch das, was sie tun wird, als durch ein
Wort daneben. `F.Liste` konnte das längst (`beschriftung = nil`), es hatte nur
niemand gebraucht.

### Drei Reihen statt zwei

„Entfernen", „Hoch" und „Runter" teilten sich eine Reihe, und die Rechnung ging
genau auf: 98 + 8 + 48 + 4 + 48 ist die Spaltenbreite. Genau auf heißt aber
auch: kein Wort darf länger werden. „Ebene +" braucht rund 57 statt 48.

Gewählt hat der Nutzer **„Entfernen nach ganz unten"**, und das ist mehr als
Platzgewinn: der Knopf, der etwas wegwirft, steht jetzt für sich und nicht mehr
neben zweien, die man oft hintereinander drückt. Er nimmt die volle Breite, die
beiden Ebenenknöpfe je die halbe — doppelt so viel wie vorher.

### Die Wörter sind genauer geworden

„Hoch" sagte, wohin der Eintrag rutscht. **„Ebene +"** sagt, was dabei
geschieht — denn seit 0.56.0 *ist* die Listenreihenfolge die Schichtung, und
oben liegt vorn. Plus schiebt also in der Liste nach vorn (`-1`).

### Zur Prüfung

**33 Durchläufe, sechs Welten grün. 6 Gegenproben, keine stumm.**

Der Umbau lief beim ersten Versuch grün durch — und das war kein gutes Zeichen,
sondern ein Befund: **von dieser Knopfreihe war nichts geprüft.** Die
Katalogliste wurde über ihre Angebotsfunktion gefunden, nie über ihren Text, und
die drei Knöpfe kamen in keiner einzigen Behauptung vor. Man hätte sie
umbenennen *oder vertauschen* können, ohne dass ein Lauf es meldet.

Der neue Abschnitt `7b` prüft die Namen, dass die alten weg sind, die
Anordnung (Entfernen unter den Ebenenknöpfen, die beiden nebeneinander) — und
vor allem die **Richtung**: dass „Ebene +" den Eintrag wirklich nach oben
schiebt. Das ist die Behauptung, die zählt; zwei vertauschte Rückrufe sieht man
einem Klick nicht an. Dazu, dass die Katalogliste keine Beschriftung trägt und
fast so breit ist wie ihr Halter — gemessen an den Teilen, nicht gegen 180.

### Was nur im Spiel zu sehen ist

Ob „Anlegen: aus Katalog" bei 180 Einheiten vollständig steht, und ob die dritte
Reihe der linken Spalte an Listenhöhe fehlt. Die Liste rollt, es geht also
nichts verloren — aber sichtbar bleiben jetzt ein, zwei Zeilen weniger.

---

## 0.59.1 — Die linke Spalte fluchtet

Gemeldet, mit Bild: „das bitte so anordnen das das vertikal in der flucht
rechts und links".

Zwei Ursachen, und beide hingen an einer Zahl, die am falschen Ort richtig war:

- **Die Katalogliste bekam `LINKS_INHALT`** — die Breite *innerhalb* eines
  Rollfachs, also um Balken und Spalt schmaler. Diese Liste sitzt aber direkt
  im `linksFach` und hat keinen Balken neben sich. Sie war damit 180 statt 200
  breit und endete 20 Einheiten vor den Knöpfen darunter.
- **`F.Knopf` deckelt jeden Knopf auf `BLIZZ_KNOPF` (200)**, Blizzards eigene
  Knopfbreite. Die Spalte war 206 — „Entfernen" also sechs Einheiten schmaler
  als die Reihe darüber, und zwar rechts.

Die Spalte steht jetzt auf **200**, also genau auf dem Deckel. Das löst es an
der Wurzel: jeder Teil bekommt dieselbe Breite, ohne dass irgendwo gegen eine
Grenze gerechnet wird.

### Die Behauptung, die gefehlt hat

Dass der Nutzer das melden musste, ist der eigentliche Befund — die Flucht war
von nichts geprüft.

Die erste Fassung der neuen Behauptung war trotzdem falsch gestellt: sie
verlangte von jedem Teil, dass er „links **oder** rechts" steht. Damit ließ sie
genau den gemeldeten Fall durch, denn „Entfernen" stand ja links bündig und
endete nur zu früh. **Drei Gegenproben blieben stumm**, bis die Frage richtig
gestellt war: nicht der Teil fluchtet, sondern die **Reihe** — sie beginnt
links und endet rechts, ob sie nun einen Teil trägt oder zwei.

Gemessen wird dabei der **sichtbare** Teil, nicht der Halter. Genau darin lag
der Fehler: der Halter von „Entfernen" war 206 breit und richtig gesetzt, der
Knopf darin nur 200. Wer den Halter misst, sieht eine Flucht, die auf dem Schirm
keine ist.

Dazu eine Zeile gegen die Lücke in der Mitte: zwei Teile, die links und rechts
stehen, könnten dazwischen auseinanderfallen, und beide Randzeilen wären
trotzdem grün.

**33 Durchläufe, sechs Welten grün. 10 Gegenproben, keine stumm.**

---

## 0.60.0 — Die Katalogliste steht im Alphabet

Gemeldet: „die Katalogliste bitte noch alphabetisch sortieren".

**Nur die Anzeige, nicht die Tabelle.** In `KATALOG` stehen die Einträge
thematisch beieinander — erst die Texte, dann die Symbole, dann Porträt, Auren,
Balken —, und so liest sich der Quelltext besser. Die Oberfläche hat die andere
Aufgabe: dort sucht man einen Namen, den man schon kennt, und dafür ist das
Alphabet der kürzeste Weg. Zwei Reihenfolgen, zwei Gründe.

### Die Umlaute

Lua vergleicht Zeichenketten **byteweise**, und ein Umlaut ist in UTF-8 zwei
Bytes, die hinter jedem ASCII-Buchstaben liegen. „Anführersymbol" landete damit
hinter „Zielzähler".

Bei den heutigen 29 Namen fällt das nicht auf, weil sich keine zwei erst am
Umlaut unterscheiden. Der Katalog wächst aber mit jeder neuen Art, und ein
Sortierfehler, der erst beim dreißigsten Eintrag sichtbar wird, ist schwerer zu
finden als die fünf Zeilen, die ihn verhindern. Sortiert wird darum über einen
Schlüssel nach **DIN 5007-1**, der Wörterbuchregel: der Umlaut zählt wie sein
Grundbuchstabe, das scharfe s wie „ss".

### Die stumme Gegenprobe

Die erste Fassung der Prüfung war grün und wertlos. Nimmt man den Schlüssel
heraus und sortiert wieder byteweise, **merkt es niemand** — weil sich eben
keiner der heutigen Namen erst am Umlaut unterscheidet. Die Behauptung war nur
so stark wie ihre Daten.

Der Lauf stellt sich die Daten jetzt selbst her: er hängt dem Katalog einen
Eintrag „Überschrift" an, der sich **nur** am Umlaut einordnet — byteweise ganz
hinten, nach DIN zwischen „Stufe und Art" und „Zielzähler" —, misst seinen Platz
und nimmt ihn wieder weg.

Dazu zwei Riegel, die nichts mit dem Alphabet zu tun haben: dass kein Eintrag
verlorengeht, und dass die Liste nicht einfach die Tabellenreihenfolge ist. Die
zweite ist nötig, weil der Sortierriegel sonst genau dann grün wäre, wenn die
Tabelle **zufällig** sortiert ist.

Eine Gegenprobe hat dabei etwas gezeigt, das ich falsch erwartet hatte: eine
nicht-strenge Vergleichsfunktion (`<=` statt `<`) lässt Lua hier **nicht**
werfen — es liefert still eine kaputte Reihenfolge. Genau dafür steht der
Riegel da.

**33 Durchläufe, sechs Welten grün. 7 Gegenproben, keine stumm.**

---

## 0.61.0 — Die Liste sagt, wie der Indikator heißt

Gemeldet, mit zwei Bildern: „die Texte im Katalog und die ausgewählten
Indikatoren bitte mit Umlauten und Gross-und Kleinschreibung also stufe ist
Stufe usw."

Die Bilder zeigten beides: in der linken Liste standen `name`, `leben`,
`kopfleiste`, `stufe`, `aurendauerbuffs` — die rohen Kennungen, klein
geschrieben. Und im Katalog stand „Faehigkeitenbalken".

### Der Widerspruch war der eigentliche Punkt

Man wählt im Katalog **„Auren: Dauerbuffs"** und findet danach in der Liste
**„aurendauerbuffs"**. Zwei Namen für dieselbe Sache, und der zweite ist
derjenige, den man nicht gewählt hat.

Die Liste zeigt jetzt den **Katalognamen**. Für die Einträge ohne
Katalogeintrag — `V.Hinzufuegen` macht aus einer zweiten „rolle" eine
„rolle2" — bleibt die Kennung mit großem Anfang: lesbar genug, und ehrlicher
als ein erfundener Name.

**Die Kennung selbst bleibt, was sie ist**: der Schlüssel, unter dem der
Eintrag in SanaDB steht und an dem Vererbung und Heilvorschau hängen. Sie wird
nur nicht mehr angezeigt — und ausdrücklich *nicht* mit Umlauten geschrieben.
Aus „zielzahl" ließe sich „Zielzähler" ohnehin nicht zurückrechnen, und ein
„ae" ist nicht immer ein „ä" (Maelstrom).

### Die Umlaute

Gefunden und behoben, alles sichtbarer Text: „Faehigkeitenbalken" im Katalog
und in `ART_NAME`, „Flaeche" als Artname, „Haengt am Lebensbalken — Lage und
Groesse" als Hinweis der Heilvorschau, und „Blizzards Rahmen gehen ueber einen
Zustandstreiber" auf der Gruppenzielseite.

Dazu ein Fund, der mit Umlauten nichts zu tun hat: die Quelle `name` hieß
**„Name der Charakter"**. Jetzt „Name des Charakters".

Nicht angefasst: die Kommentare. Der Baum ist dort gemischt, und das ist in
Ordnung — was auf dem Schirm steht, ist kein Kommentar, und dieser Unterschied
ist in 0.31.0 schon einmal teuer geworden.

### Zur Prüfung

**33 Durchläufe, sechs Welten grün. 6 Gegenproben, keine stumm.**

Eine Behauptung hat den Umbau sofort gefangen (`11c der Text ist nicht die
Kennung`) — sie ist nachgezogen und hat dabei eine zweite bekommen, die
wichtiger ist: dass der Anzeigename die **Kennung nicht verändert**. An ihr
hängen SanaDB, Vererbung und Heilvorschau; ein Anzeigename, der bis dorthin
durchschlägt, wäre ein stiller Datenverlust.

Neu ist außerdem ein Riegel gegen den Rückfall: **kein Artname und kein
Katalogname schreibt einen Umlaut mehr als zwei Buchstaben aus.** Geprüft wird
gegen eine Liste bekannter Wörter („Faehig", „Flaeche", „Groesse", „Portraet",
„Zaehler", „waehl", „Rueck", „ueber") und nicht gegen das Muster „ae" an sich —
„Maelstrom" und „Duell" sind richtig geschrieben, ein Riegel auf die bloße
Buchstabenfolge wäre falsch und obendrein nicht abzustellen.

### Was nur im Spiel zu sehen ist

Ob die längeren Namen in die 200er Spalte passen. „Porträt (Charakter)" und
„Auren: Entfernbar" sind deutlich länger als „portrait" und „aurenentfernbar";
die Zeile schneidet ab, statt umzubrechen. Und ob „Leerer Text" als Name stört,
wenn in dem Eintrag längst etwas anderes steht — er behält den Namen, unter dem
er angelegt wurde.

---

## 0.62.0 — Der Regler zeigt, was im Template gilt

Gemeldet: „einige Slider korrelieren nicht mit den Einstellungen im Template",
mit Bild — der Gesundheitstext stand im Spiel sichtbar da, und Schriftgröße und
Breite zeigten **0**. Auf Rückfrage: „wir haben den Gesundheitstext (450) aber
links wird die Schriftgröße mit 0 angegeben", und daraus die Vorgabe: **„ich
möchte links immer die Werte sehen die im Template zur Anwendung kommen"**.

### Der Regler zeigte nicht falsch

Bei vier Feldern heißt 0 **„nimm die Vorgabe"**: die Schriftgröße kommt dann aus
dem Schriftobjekt, Breite und Höhe aus dem Text selbst. Die 0 war die Wahrheit
über die *Datenbank* und sagte nichts über den *Schirm*.

Jetzt zeigt der Regler bei 0 den wirksamen Wert, und die Beschriftung sagt
dazu **„(Vorgabe)"** — ohne das wäre nicht zu sehen, ob 10 fest eingestellt ist
oder gerade nur gilt, und der Weg zurück (eine 0 tippen) nicht zu erraten.

**Gemessen, nicht nachgerechnet.** Der gewählte Indikator steht in der Vorschau
als echter FontString; ihn zu fragen ist billiger als die Rechnung aus
`Rahmen/Indikator` hier zu wiederholen — und es bleibt richtig, wenn sich die
Rechnung dort ändert. Eine zweite Wahrheit wäre genau das nicht.

Dafür nimmt `F.Regler` jetzt auch eine **Funktion** als Beschriftung, wie
`F.Knopf` seit jeher.

### Drei stumme Gegenproben

Alle drei waren Befunde, keiner davon kosmetisch:

- **Ein Ruf, der nichts tat.** Die Beschriftung wurde im Auffrischer nachgezogen
  — und `Zeigen()` tat es schon. Die Zeile ist gestrichen; dass ihre Gegenprobe
  stumm blieb, ist das Kennzeichen.
- **Die Prüfung maß sich selbst.** Sie verglich `D.Wirksam()` mit `D.Wirksam()`,
  also beide Seiten durch denselben Code. Die Mutation „miss die Schriftgröße an
  `GetHeight` statt an `GetFont`" blieb darum grün. Jetzt wird an der Region
  selbst gemessen — und weil die Attrappe für beide zufällig dieselbe 12 lieferte,
  zieht der Lauf die Höhe vorher auf 41 auseinander. Zwei Wege, die zufällig
  dasselbe liefern, sind nicht zu unterscheiden.
- **Zwei Riegel vor einem Tor.** Dass das bloße Anzeigen die Vorgabe nicht
  festschreibt, sichern der Auffrischer-Riegel *und* der Wertvergleich im
  Rückruf — beide gab es schon. Einzeln ausgehebelt bleibt die neue Behauptung
  grün; rot wird sie erst, wenn beide fallen. Das steht jetzt als Kommentar
  dort, denn es ist kein Mangel: wer einen der beiden entfernt, soll nicht auch
  noch die Frage verlieren.

### Was die Attrappe nicht kann

`GetWidth` gibt dort jedem Rahmen 100 mit; im Spiel meldet ein FontString ohne
gesetzte Breite die **Textbreite**. Das ist nicht nachzustellen — geprüft wird
darum der Weg: dass `Wirksam()` genau liefert, was die Region sagt, und keine
eigene Rechnung anstellt.

**33 Durchläufe, sechs Welten grün. 9 Gegenproben, keine stumm.**

### Was nur im Spiel zu sehen ist

Ob die Breite bei 0 eine brauchbare Zahl zeigt — im Spiel ist das die gemessene
Textbreite, und die ändert sich mit jedem Wert, den der Text gerade trägt. Wenn
das unruhig wirkt, ist die Breite der Kandidat, es bei der 0 zu belassen.

---

## 0.63.0 — Der Hintergrund wird ein Indikator

> **Achtung, einmalig:** Nach dem Einspielen sind die Knöpfe **durchsichtig** —
> kein Hintergrund, kein Rand, kein Schatten. Das ist kein Fehler, sondern die
> Folge des Umbaus: der Hintergrund hat keine Werksvorgabe, er steht im
> **Katalog des Designers**. Wer ihn wiederhaben will, legt ihn an: Designer
> öffnen, im Katalog „Hintergrund" wählen — je Rahmen, den man nutzt. Danach
> steht er dort, wo man ihn haben will, in der Farbe, die man ihm gibt, so
> viele, wie man mag. Derselbe Weg wie beim Lebensbalken in 0.54.0, und
> derselbe Preis.

„Den Hintergrund ebenfalls als Indikator anlegen."

### Der Befund vor dem Bau

Beim Messen zeigte sich, dass Sana das **fast schon konnte**: die Art `kasten`
(„Fläche") füllt bei Breite 0 und Höhe 0 den ganzen Knopf, und seit 0.56.0
lässt sie sich nach ganz unten schichten. Es fehlte kein Bauteil — es fehlten
drei Eigenschaften: ein einstellbarer **Eckradius**, der **Rand** am selben
Eintrag und der **Schatten**.

Darum ist daraus keine elfte Art geworden. Der Nutzer hat entschieden, **die
vorhandene zu erweitern**: zwei Arten für fast dasselbe wären zwei Wege.

### Die drei Entscheidungen

- **Ersetzen, nicht ergänzen** — wie beim Lebensbalken. Der Preis steht oben.
- **Der Eckradius des Knopfes bleibt am Knopf.** Er besitzt die Maske, die
  Lebensbalken und Auren an den Ecken beschneidet, und eine Form kann nur
  **einem** gehören — zwei Besitzer desselben Radius haben in 0.55.x schon
  einmal Stunden gekostet. `Module/Grund` ist genau darauf zurückgebaut; sein
  Name ist ein Rest, und der Kopfkommentar sagt das.
- **Die Fläche erweitern**, sechs neue Felder im Eintrag.

### Zwei Funde, die niemand gesucht hat

- In `Oberflaeche/Einstellungen.lua` meldete Blizzards Optionspanel einen Haken
  „Rand zeigen" an, der auf einen Schlüssel schrieb, den der Räumweg beim
  nächsten Anmelden wieder entfernt hätte — ein Bedienelement, das sichtbar
  nichts tut.
- Die **Designer-Vorschau malte den Grund selbst nach**, mit hartcodiertem
  `0.08, 0.08, 0.08, 0.9`. Das wäre eine zweite Wahrheit genau neben der, die
  der Katalogeintrag gerade vermeidet.

### Zur Prüfung

**33 Durchläufe, sechs Welten grün. 16 Gegenproben, keine stumm.**

31 Behauptungen hielten den alten Zustand fest. Der Leitsatz beim Nachziehen
war **verlegen, nicht löschen**: `A.Schatten` ist weiter in Gebrauch, nur vom
Kasten statt vom Knopf — der ganze Schattenteil von Abschnitt 2c ist also
mitgezogen und misst weiter Lage, Ebene, Mausdurchlässigkeit, Stärke und
Radius, nur an einer Fläche. Dasselbe für die Kampfaufschiebung: sie ist nicht
verschwunden, sie liegt eine Ebene höher, in `Module/Indikatoren`.

**Drei Zeilen waren still grün geworden** — nicht rot, aber wertlos, weil ihre
Bedingung nie mehr zutraf. Eine davon (`Schatten im Kampf angelegt`) beißt nach
der Verlegung wieder.

Und beim Nachziehen fielen weitere **still tote Stellen** auf, die mit diesem
Umbau nichts zu tun hatten: `modulseiten_dry` 5b hing an einem `if` ohne
`else` und lief nie; von den vier Dingen, die `voll_dry` 7b2 maß, liefen drei
schon vorher ins Leere. Alles nachgezogen oder namentlich dorthin verwiesen, wo
die Frage jetzt zu Hause ist.

Der Farbvergleich der Katalogprüfung fragte nach dem Feld**namen** `farbe` statt
nach der Feld**art** — mit `randFarbe` kam das zweite Farbfeld, und der Riegel
brach. Er fragt jetzt die Art und deckt damit jedes künftige Farbfeld mit ab.

Ein `kern_dry`-Abschnitt ist dabei **ergiebiger** geworden, als er war: dass
entfallene Schlüssel **nach** dem Wandern geräumt werden (sonst holt das
Auffüllen sie wieder hervor), stand als Begründung in `Kern/Speicher.lua` — und
war von keiner Behauptung gedeckt.

### Offene Schuld

- **Der je-Rahmen-Zweig von `Schalter()` in `Oberflaeche/Einstellungen.lua` ist
  toter Code.** Es gibt genau einen Aufruf, und der gibt keinen Rahmen mit. Das
  war die Lücke, die `vererbung_dry` Abschnitt 9 bewacht hat — jetzt ist sie
  unbewacht. Entweder der Zweig geht weg, oder die alte offene Schuld
  („Einstellungen.lua stellt nur den Gruppenrahmen") wird angegangen.
- **Die sechs neuen Bedienelemente des Designers werden von keinem Lauf
  bedient.** Geprüft ist, dass die Reihen da sind — nicht, dass ein Reglerzug
  bis an die Textur kommt. Bis 0.62.0 war genau das der Beitrag von 7b2, und
  der Glanzregler-Fehler aus 0.17.0 war einer, der nur auf diesem Weg sichtbar
  wurde. Das ist die nächste Runde.

## 0.64.0 — Die Vorschau zeigt den Balken, wie er im Spiel aussieht

Gemeldet war:

> „das Template bitte immer mit vollem lebensbalken und den Einstellungen die
> dafür gestzt wurden wie zuimB eispiel Klassenfarbe usw."

und auf die Rückfrage, ob dafür ein erfundener Beispielcharakter herhalten
solle, kam die Klarstellung:

> „es soll ja gerade der aktuelle charakter geziegt werden"

Damit bleibt die Entscheidung von 0.42.0 stehen — die Vorschau hängt am echten
Charakter —, und es ging allein um die **Füllung** und die **Farbe**.

### Was man sah

Zwei Dinge, und das zweite war das schwerere:

Die Füllung stand auf **60 Prozent**. Das war ein Bild davon, dass ein Balken
überhaupt füllt; im Designer geht es aber um Lage, Größe und Farbe, und dafür
ist der volle Balken die ehrlichere Vorlage — so groß wird er im Spiel, so viel
Platz nimmt er den Nachbarn weg.

Und die **Farbe war fest**. Ein Lebensbalken war im Designer immer grün, ein
Ressourcenbalken immer blau — auch mit angehaktem „Klassenfarbe", auch bei
einem Krieger, dessen Wut im Spiel rot ist. Der Fähigkeitenbalken war halb in
Ordnung: seine eingestellte Farbe kam an, die Klassenfarbe nicht.

### Warum die vorhandene Weiche nicht griff

Die Farbweiche gibt es seit 0.55.0, und sie ist richtig: `I.Fuellen` fragt
`I.BalkenFarbe` und färbt danach. Der erste Verdacht war deshalb, `Faerben()`
kenne die Balkenarten nicht — es hat Zweige für Text, Symbol, Kasten und
Rahmen, aber für keinen Balken. Ein solcher Zweig war schon geschrieben.

**Er wäre toter Code gewesen.** `I.Fuellen` gibt bei einer *angemeldeten*
Quelle alles an sie ab und kehrt zurück — noch vor dem Farbblock. Und
angemeldet war in allen vier Balkenmodulen ein leeres `fuellen = function() end`.
Die Weiche wurde für diese Arten also nie erreicht; der Zweig in `Faerben` wäre
unerreichbar gewesen und ist zurückgenommen.

Gemessen, nicht geschlossen: eine Sonde über `I.Vorschau` gab vor dem Umbau
0.20/0.70/0.30 für einen Priester, dessen Klassenfarbe 1/1/1 ist.

### Was gebaut wurde

Jedes der drei Module füllt seine Vorschau jetzt **selbst**, mit seiner eigenen
Farbquelle und über dieselbe `I.BalkenFarbe`, die sein echter Balken benutzt:

- **Lebensbalken** — `eintrag.farbe` als Grundwert, Klassen- oder
  Gesinnungsfarbe darüber. Dieselbe Reihenfolge wie am echten Balken.
- **Ressourcen und Punkte** — die **Kraftartfarbe** als Grundwert, über
  `FarbeZu`/`TypVon` derselben Datei. Das ist der Unterschied zu den anderen
  beiden, und er ist der des echten Balkens: wie ein Ressourcenbalken
  grundsätzlich aussieht, sagt die Ressource, nicht eine Einstellung. Ein
  Wut-Balken ist im Designer jetzt rot.
- **Fähigkeiten** — hier fehlte nur die Stufe über der eingestellten Farbe.

Das Alpha bleibt überall das der eingestellten Farbe. Diese Antwort gab
`Module/Faehigkeitenbalken` an seiner eigenen Weiche schon richtig, und
`Module/Lebensbalken` wurde in 0.54.x genau dafür einmal korrigiert — die
Vorschau durfte sie nicht zum dritten Mal anders geben.

**Eindeutig und nicht doppelt:** `Module/Indikatoren.Aufbauen` überspringt jede
Art, für die `I.NurVorschau` wahr ist. Am echten Knopf läuft keine dieser
Funktionen; gefärbt wird dort weiter von den Modulen.

### Die Prüfungen

Zwei Behauptungen hielten die alte Teilfüllung fest („die Füllung ist nicht
schmaler als der Balken"). Sie sind **umgedreht**, nicht gestrichen: dass die
Füllung genau die Breite des Balkens nimmt, ist die stärkere Aussage. Beim
Fähigkeitenbalken bleibt „schmaler" richtig — er hat einen Symbolplatz links,
und die Füllung fängt dahinter an.

Dazu drei neue Abschnitte, jeder mit seiner Gegenrichtung, weil ein Fall nichts
beweist: mit Haken die Klassenfarbe, ohne Haken die eingestellte — und bei den
Ressourcen ein **dritter** Schritt mit gewechselter Kraftart. Ohne den wäre ein
fest eingebautes Blau beim Mana-Token immer noch grün gewesen, und genau das
war der Fehler. Jeder Vergleich beweist zuerst, dass die beiden Farben sich
überhaupt unterscheiden, und holt sie aus derselben Tabelle, die das Addon
liest.

Dreizehn Gegenproben, am Ende keine stumme. Eine war es zuerst: das **Alpha**
der Vorschaufüllung war von keiner Behauptung gedeckt — derselbe Mangel, durch
den die feste 1 am echten Balken in 0.54.x durchkam. Die Behauptung ist
nachgelegt.

### Ein Nebenbefund, der stehen bleibt

Zwei Gegenproben, die `LEBEN_GRUEN` und `RESSOURCEN_BLAU` in
`Rahmen/Indikator.lua` auf Schwarz setzten, laufen **stumm** — die Farben sieht
seit diesem Umbau niemand mehr, weil `I.Fuellen` immer gleich darüber färbt.

Sie bleiben trotzdem stehen, und das ist kein Nachsehen: `I.Loesen` setzt die
*Scheitel*farbe zurück, nicht die Grundfarbe. Ohne einen Grundwert trüge ein
Teil aus dem Vorrat die Farbe seines Vorgängers — ein Lebensbalken kurz das
Blau des Ressourcenbalkens, der das Teil vorher hatte. Was sie **nicht** mehr
sind, ist eine Vorgabefarbe: `LEBEN_GRUEN` war Zeichen für Zeichen das
`R_EIGEN` aus `Module/Lebensbalken` — zwei Wahrheiten über eine Vorgabe. Die
Vorgabe gehört dem Modul; das hier ist ein Grundton, den niemand sieht. Beides
steht jetzt im Kommentar.

### Offene Schuld

Die Punkte aus 0.63.0 bleiben offen (der tote je-Rahmen-Zweig in
`Oberflaeche/Einstellungen.lua`, die sechs unbedienten Flächen-Bedienelemente
des Designers). Neu dazu:

- **Die zwei Grundtöne in `Rahmen/Indikator.lua` sind von keinem Lauf
  gedeckt** und können es auf diesem Weg nicht sein — sichtbar würden sie nur,
  wenn `I.Fuellen` ausfällt. Wer den Vorratsweg einmal prüfbar macht (ein Teil
  lösen, als andere Art wieder anfordern, die Farbe messen), deckt sie mit ab.

## 0.65.0 — Die Dispels: neue Symbole, eine flache Einfärbung, die Probe auf dem Template

Drei Dinge waren verlangt:

> „jetzt die Dispels (Auren entfernbar) hier möchte ich einen Testmodus der
> anzeigt wie Magie ,Krankheit,Fluch usw. auf dem Template aussehen wenn ein
> Debuff anliegt, dazu noch, ein Möglichkeit dien ganz Frame mit einer Farbe und
> eingetllter Opazität oder ein Gradient ähnlich der Glanzkante die bisherigen
> Symbole finde ich nicht so gelungen recherchiere dazu und entwickle andere"

Zwei davon gab es halb. **Auf dem Template** war das entscheidende Wort.

### Der Testmodus war da — nur an der falschen Stelle

`/sana dispel probe` gibt es seit 0.39.0, und im Designer steht der Knopf „Probe
auf dem Rahmen". Sie läuft aber auf den **echten Gruppenknöpfen**. Die
Designer-Vorschau zeigte für „Auren: Entfernbar" weiter ein **graues Kästchen** —
man stellte also blind ein, derselbe Mangel, der 0.39.0 ausgelöst hatte, nur eine
Ebene weiter innen.

Der Grund war **genau der aus 0.64.0**, und er stand hier sogar als Begründung im
Code: `Module/Auren` meldete `fuellen = function() end` an, mit dem Kommentar,
das sei richtig. `I.Fuellen` gibt bei einer angemeldeten Quelle ab und kehrt
zurück — ein leeres `fuellen` schaltet die Vorschau einer Art damit still ab.
Dieselbe Falle, vier Module in der Runde davor, eines in dieser.

Jetzt zeigt die Vorschau das **echte Dispelbild in der echten Artfarbe**, und ein
Knopf „Zeigt: Magic" schaltet die Arten durch. Welche Art gerade zu sehen ist,
weiß `Module/Dispelprobe` — dort ist „die Entfernarten sehen" zu Hause, und
gespeichert wird es nicht, wie die Probe selbst.

### Die flache Einfärbung

Den Gradienten gibt es seit 0.40.0 („Flut"). Neu ist seine flache Spielart: ganzer
Knopf in einer Farbe, Deckung aus dem **vorhandenen** Stärkeregler — die
„eingestellte Opazität" war also schon da, sie hieß nur anders.

Gebaut ist sie als **zweite Datei in derselben Karte**, nicht als zweiter Weg. Die
Flut geht als `customDispelAssetMap` in `AddDispelTypeTexture` hinein; danach
gehört die Fläche Blizzard und wird von ihm gefärbt — und genau deshalb muss Sana
die Entfernart nicht lesen, die im Kampf ein Geheimwert ist. Eine eigene flache
Fläche daneben hätte diesen Gewinn für die halbe Sache wieder hergegeben.

Im Designer ist es **eine Auswahl und kein zweiter Haken**: es sind zwei
Spielarten einer Einfärbung. Zwei Haken ließen sich beide setzen, und dann müsste
irgendwo stehen, welcher gewinnt.

### Die Symbole: zweimal gemessen, zweimal umgeworfen

Der erste Satz brach an vier Stellen, alle am gerenderten Bild nachgemessen: das
Fluch-Sechseck wurde bei 16 Bildpunkten ein runder Klotz (ab sechs Ecken ist die
Abweichung vom Kreis kleiner als ein Texel), die drei Krankheits-Blasen
verschmolzen, Blutung und Wut waren beide dünn-schräg und sahen sich ähnlich — und
die Vierspitze für Magie besetzte den „zackig"-Platz, den Spieler aus Blizzards UI
für den **Fluch** gelernt haben.

Der neue Satz gibt jeder Art eine eigene Silhouette statt einer eigenen
Verzierung: **Ring** (die einzige Form mit Loch), **Hexagramm**, **Andreaskreuz**
(die einzige, die sich selbst schneidet), **Tropfen** (unverändert), **liegende
Linse** (die einzige, die breiter als hoch ist) und **offener Winkel** (die
einzige offene Form — Besänftigen ist kein Entfernen, und das trägt jetzt die
Silhouette).

**Und dann war der Fluch beim zweiten Mal falsch.** Der erste Entwurf war ein
sechsstrahliger Stern, und auf weißem Papier sah er richtig aus. **Eingefärbt war
er fast schwarz**: der Saum ist `g/16` breit, eine Sternzacke wird zur Spitze hin
beliebig dünn, und vom Körper waren nur **19 Prozent** kein Saum. Ein dünnerer
Saum half kaum, ein größerer Innenradius machte nur den Kern dicker und die Zacken
nicht — bei 0,70 sah er aus wie ein Ring mit Noppen und kam der Magie zu nahe.
Spitze Zacken und ein Saum vertragen sich nicht; das ist eine Eigenschaft, keine
Einstellung. Das Hexagramm behält die eingebürgerte Fluchform, hat aber Zacken mit
60 Grad Öffnung — die tragen den Saum und leuchten.

Das ist die Lehre der Runde: **ein Symbol beurteilt man eingefärbt und klein, nicht
als Silhouette.** Der Vergleich, auf dessen Grundlage der Satz gewählt wurde, zeigte
die Formen ohne Saum — und verbarg damit genau den Fehler.

### Eine Attrappe, die einen unmöglichen Zustand zuließ

Die Prüfung „ein Buff-Abbild trägt kein Dispelbild" schlug an, und der Fehler lag
nicht im Addon: `SetTexture`, `SetAtlas` und `SetColorTexture` schrieben in der
Stube in **drei getrennte Felder**, die nebeneinander stehenblieben. Im Spiel
schließen sie einander aus — eine Textur hat genau **eine** Quelle. Ein Teil aus
dem Vorrat behielt so sein altes Dispelbild neben der neuen Farbfläche, und die
Prüfung sah einen Fehler, den es im Spiel nicht gibt.

Die vierte Attrappen-Lehre dieser Art: eine Attrappe, die einen Zustand zulässt,
den die Engine nicht kennt, **erfindet Fehler und verdeckt echte**.

### Eine Prüfung, die die Form maß statt den Verlauf

Der Riegel „jede Grafik hat einen Verlauf" lag bei −60 je Bildhöhe und war auf den
alten, durchweg kompakten Satz kalibriert. Gemessen über alle zwölf Dateien
springt dieselbe Form zwischen den Größen um das Dreifache (Blutung −39 bei 32,
−128 bei 64): eine schlanke Form hat wenig saumfreien Körper in einem schmalen
y-Band, und eine Ausgleichsgerade darüber ist bedeutungslos. Der Riegel liegt jetzt
bei −30, und die Schärfe bleibt dort, wo sie hingehört — Abschnitt 6 misst den
Verlauf an `Flut.tga`, wo er **rein** vorliegt.

### Die Prüfungen

Dreizehn Gegenproben, am Ende keine stumme. **Drei waren es zuerst**, und jede war
ein echter Mangel: der Durchschalter wurde nur an der Probe gemessen, nicht am
Bild der Vorschau (eine Vorschau, die stur dasselbe zeigte, wäre grün geblieben);
dass `Module/Auren` die eingestellte Spielart überhaupt hineinreicht, prüfte
niemand; und dass `flutArt` als Feld in der Vorlage steht, auch nicht. Alle drei
sind nachgelegt — die erste misst jetzt am **zweiten** Durchgang, dass ein
anderes Bild und eine andere Farbe kommen.

### Offene Schuld

Die Punkte aus 0.63.0 und 0.64.0 bleiben offen. Neu dazu:

- **Die neue Reihe „Zeigt: …" wird von keinem Lauf bedient.** Geprüft ist, dass
  der Durchschalter im Modul im Kreis geht und dass die Vorschau ihm folgt — nicht,
  dass ein Klick auf den Knopf im Designer dort ankommt. Das ist dieselbe Schuld wie
  bei den sechs Flächen-Bedienelementen aus 0.63.0, und sie wächst.

## 0.65.1 — Die Einfärbung war auf dem Template nicht zu sehen

Gemeldet, mit Bild:

> „Die EInfärbung sehe ich nicht"

Im Bild war der Haken „Rahmen einfärben" aus — aber das war nicht die ganze
Antwort. **Auch mit Haken war nichts zu sehen.**

### Warum

Am echten Knopf baut `Module/Auren` die Flut über `AddDispelTypeTexture`: die
Fläche geht an Blizzards Aurenbehälter, der sie färbt und zeigt. In der
Designer-Vorschau gibt es keinen Behälter — also auch keine Flut.

0.65.0 hat das Dispel**bild** auf das Template gebracht und die **Fläche**
vergessen, obwohl beides zu derselben gemeldeten Sache gehörte („einen Testmodus
der anzeigt wie Magie, Krankheit, Fluch usw. auf dem Template aussehen"). Die
neue Auswahl „Verlauf / Fläche" stand im Designer und wirkte nur im Spiel.

### Was gebaut wurde

Eine Dauertextur auf der Vorschaufläche, die `VorschauBauen` stellt: Datei nach
der eingestellten Spielart, Farbe der gerade gezeigten Art, Deckung aus der
Stärke. Sie liegt auf `flaeche` — unter allem anderen, wie am echten Knopf.

**Hier darf Sana selbst färben**, und das ist kein Rückfall: der Grund für den
Umweg über Blizzard ist, dass die Entfernart am echten Knopf ein **Geheimwert**
ist. In der Vorschau gibt es keine Aura und keinen Geheimwert — die Art kommt aus
dem Durchschalter. Es wird nichts gelesen, was nicht gelesen werden darf.

**Der erste Eintrag mit Haken gewinnt.** Am echten Knopf baut jeder Eintrag seine
eigene Fläche, und mehrere lägen übereinander. Das in der Vorschau nachzubilden
hieße, mehrere Texturen zu führen, um einen Fall abzubilden, den niemand
einstellt — zwei Entfernbar-Indikatoren auf einem Knopf, beide mit Einfärbung.
Das ist eine Vereinfachung, keine Abbildung, und steht hier als das.

### Eine Prüfung, die genauer geworden ist

Der Riegel aus 0.55.5 („ein Abbild ohne Indikator verwirrt") zählte **jede**
Region auf der Vorschaufläche, auch versteckte — und schlug sofort an, weil die
neue Einfärbung eine Dauertextur ist (Texturen lassen sich in WoW nicht löschen).

Er zählt jetzt nur noch **sichtbare**. Das ist nicht schwächer, sondern genauer:
gemeint war von Anfang an ein sichtbares Abbild, eine versteckte Textur verwirrt
niemanden. Und damit die Umstellung nichts verdeckt, misst 4e daneben
ausdrücklich, dass die Einfärbung ohne Haken wirklich versteckt ist.

### Die Prüfungen

Achtzehn Gegenproben, keine stumme. Die fünf neuen treffen je eine Zeile der
Einfärbung: dass sie überhaupt gestellt wird, dass sie den Haken liest, die
Spielart, die Stärke und die Artfarbe. Ohne die letzten drei wären „sie ist da"
und „sie ist sichtbar" auch grün, wenn Auswahl, Regler und Farbe nichts täten.

## 0.65.2 — Die Einfärbung lag unter allem, und die Rampe bekommt einen Regler

Gemeldet, mit Bild (Haken gesetzt, „Fläche" gewählt, Stärke 100):

> „wenn ich flächeauswähle passiert auch nichts, der Gradient sollte intensiver
> und größer sein, schön wäre wenn der Regler mehr intensität möglich macht"

### Sie war da, sie war sichtbar — und doch nicht zu sehen

0.65.1 hängte die Einfärbung als Textur an den `flaeche`-Rahmen, also auf Ebene 1.
Jeder Indikator hängt dagegen in einem **eigenen Rahmen** mit höherer Ebene, und
ein Rahmen liegt immer über den Texturen seines Elternteils. Der
Hintergrund-Indikator deckte sie zu — bei beiden Spielarten, nicht nur bei
„Fläche".

Am echten Knopf ist es andersherum, und das stand seit 0.40.0 in `Module/Auren`:
die Flut ist Kind des **Aurenknopfes**, der Behälter hängt an `knopf.ueber`,
„über dem Charakterknopf liegt sie trotzdem". Die Vorschau muss dasselbe tun,
sonst zeigt sie nicht, was im Spiel erscheint — und das ist ihr einziger Zweck.

Sie wandert jetzt auf die Ebene **ihres eigenen Indikators**, gerechnet mit
denselben zwei Funktionen wie für jeden anderen (`I.EbeneZu`, `I.EbeneFuer`). Eine
eigene Zahl dort wäre eine zweite Rechnung über dieselbe Ordnung gewesen — und
liefe auseinander, sobald jemand den Indikator eine Ebene tiefer legt.

**Die Prüfung von gestern war grün und hat es durchgelassen.** Sie maß „ist da"
und „ist sichtbar", nicht die Ebene. Das reicht nicht, und 4e2 misst jetzt gegen
einen echten Hintergrund-Indikator, dass die Einfärbung darüber liegt.

### Ein Regler für die Reichweite

Verlangt war „intensiver und größer" und „mehr Intensität am Regler". Die
**Stärke** kann das nicht leisten: sie ist das Alpha der Farbe und multipliziert
die Rampe gleichmäßig — bei 100 ist unten schon voll gedeckt, und oben bleibt die
Rampe trotzdem bei null. Was begrenzt, ist die Rampe selbst: mit Gamma 2.0 ist sie
bewusst steil, damit der Name im Klaren bleibt, und die Mitte des Knopfes ist bei
voller Stärke nur zu **25 Prozent** gedeckt.

Der neue Regler „Reichweite" schneidet oben von der Rampe ab und streckt den Rest:
bei 50 sieht man nur noch ihre untere Hälfte — den kräftigen Teil — über den
ganzen Knopf, und die Mitte ist zu 53 Prozent gedeckt.

Gesteuert wird das über die **Texturkanten**, nicht über eine zweite Datei: fünf
Dateien mit fünf Gammawerten wären dieselbe Auskunft fünfmal. Und es geht denselben
Weg wie alles andere — `texCoords` sind an der fertigen Fläche ein Geheimaspekt,
aber in der **Karte** nimmt Blizzard sie entgegen und setzt sie selbst. Sana fällt
also nicht aus dem Verfahren heraus, auf dem die ganze Flut beruht.

**0 ist die ganze Rampe und bleibt die Vorgabe:** wer nichts einstellt, bekommt
genau das Bild von 0.40.0. Nach oben läuft sie nur bis 0,9 — bei 1 fiele die Textur
zu einer Zeile zusammen und zeigte nichts.

### Noch eine Attrappe, die einen unmöglichen Zustand zuließ

`SetParent` nahm eine Textur zwar aus den *Kindern* des alten Elternteils, nicht
aber aus seinen *Regionen*. Eine Textur hängt an genau **einem** Rahmen; die
umgehängte Einfärbung blieb in der alten Liste stehen, und eine Prüfung, die „was
liegt auf dieser Fläche" fragt, bekam sie doppelt.

Das ist die fünfte Lehre dieser Art, und sie hat sich zum zweiten Mal in zwei
Fassungen gemeldet: eine Attrappe, die einen Zustand zulässt, den die Engine nicht
kennt, erfindet Fehler und verdeckt echte.

### Die Prüfungen

Elf Gegenproben, am Ende keine stumme. **Zwei waren es zuerst**, beide echte
Mängel: dass `Module/Auren` die eingestellte Reichweite überhaupt hineinreicht,
prüfte niemand (dieselbe Lücke wie gestern bei der Spielart, auf demselben Weg
gefunden), und die Attrappenkorrektur selbst war von keinem Lauf gedeckt.

## 0.65.3 — Die Farben: vorgegeben, belegt, und eine bewusste Abweichung

Zwei Meldungen, kurz nacheinander:

> „bitte diese Farben verwenden recherier zur Sicherheit nochmal evtl. findest du
> ja konkrete Farbcodes" (Fluch Lila · Krankheit Braun · Magie Blau · Gift Grün ·
> Physisch/Sonstige Rot)

> „Krankheit ist auf der Klassenfarbe des Druiden kaum zusehen"

### Was die Recherche ergab

**Im Quellbaum von 12.0 sind die Zahlen nicht zu belegen.** Das Global
`DebuffTypeColor` ist weg; `DEBUFF_TYPE_MAGIC_COLOR` und seine Geschwister werden
in `Blizzard_FrameXMLUtil/AuraUtil.lua` nur noch **gelesen**, nirgends gesetzt.
Ersetzt wurde es durch `C_UnitAuras.GetAuraDispelTypeColor`, das die Farbe über
eine Kurve liefert. Der ganze Baum wurde durchsucht.

Zwei unabhängige Sekundärquellen nennen dieselben Zahlen: die API-Dokumentation
eines Classic-Projekts und der `DebuffTypeColorFallback` im eigenen Vorgänger
 (dort mit dem Kommentar, dass 12.0 das Global entfernt hat). Die Liste
des Nutzers bestätigt sie ein drittes Mal — und **Sana trug sie bereits**, bei
allen vier Hauptfarben zeichengleich.

Geändert hat sich nur **Blutung**: von `0.80/0.10/0.10` auf das reine
`0.80/0.00/0.00`, den hergebrachten Wert für einen Debuff ohne Entfernart. Das
ist das „Physisch / Sonstige: Rot" der Liste. Raserei bleibt bei Sanas eigenem
Orange — Blizzard führt sie nicht als Entfernart.

### Ein Fund, der die Vorgabe fast unwirksam gemacht hätte

**Sanas Farben sind nur der Rückfall.** `D.Farben` fragt erst Blizzard
(`AuraUtil.GetAuraBorderColor`) und nimmt die eigenen Werte nur, wenn von dort
nichts kommt. Eine vorgegebene Farbe, die von Blizzards abweicht, wäre im Spiel
also nie zu sehen gewesen.

Aufgefallen ist das erst, als die neue Farbprüfung die **Attrappenwerte** maß
(0.11/0.21/0.31 für Magie) statt Sanas — der Prüfgegenstand war falsch gegriffen.
Sie läuft jetzt in einer Welt ohne Blizzards Farbquelle und hält dort alle sechs
Farben fest, samt dem Instrumentbeleg, dass es sechs **verschiedene** sind.

### Krankheit, und warum der Kontrast nicht die Antwort war

Gerechnet über alle sechs Farben gegen alle dreizehn Klassenfarben liegt
Krankheit auf Druide bei **1,92** — nicht einmal das schlechteste Paar. Schlimmer
sind Raserei auf Krieger (1,01), Fluch auf Dämonenjäger (1,01), Blutung auf
Todesritter (1,01) und Krankheit auf **Schamane** (1,03).

Der Eindruck stimmt trotzdem, und der Grund steht nicht in der Zahl: Braun ist
**dunkles Orange**. Es teilt den Farbton mit der Druidenfarbe, und dann trennt nur
noch die Helligkeit — das verschwimmt stärker, als eine Kontrastzahl es ausdrückt.

Krankheit ist darum `0.85/0.65/0.10` geworden: heller und gelblicher, noch als
Braun erkennbar, auf Druide, Krieger und Schamane deutlich besser zu sehen. Ein
heller Rand um das Symbol wurde probiert und verworfen — der Verlauf im Symbol
frisst ihn.

Damit das im Spiel überhaupt ankommt, steht Krankheit jetzt in `OHNE_BLIZZARD` —
derselben Liste, in der Raserei schon stand, und die genau dafür gebaut war
(„damit die Liste wächst, und nicht ein `if` irgendwo im Code"). **Das ist eine
bewusste Abweichung von Blizzard:** bei den anderen vier Arten bleibt die Regel,
dass gefragt und nicht abgeschrieben wird.

### Die Prüfungen

Acht Gegenproben, keine stumme. Die Prüfung, die festhielt „Krankheit kommt von
Blizzard", ist **umgedreht** statt gestrichen: 10b misst jetzt, dass sich Sanas
Krankheit und Raserei von Blizzards Werten **unterscheiden** — ohne das wäre das
Weglassen nur eine Prüfung weniger gewesen.

## 0.66.0 — Der Aggroindikator bekommt Animationen

Gemeldet:

> „für den Aggroindikator möchte ich Animationen in der Fläche einstellen können
> zumeinen ein blinken und zum anderen der pulsierende Effekt den wir im Vorgänger
> eingebaut mit der mÖglichkeit Animationen auch zu drehen damit sie auch
> vertikal laufen können"

### Was im Vorgänger stand

Der „pulsierende Effekt" ist dort **dieselbe Animation wie das Blinken**
(`Indicators/Built-in.lua`, Abschnitt „aggro blink", Zeilen 2355–2364). Der Vorgänger
schaltet drei Werte um und hat damit beide:

| | bis | Schleife | Glättung | Dauer |
|---|---|---|---|---|
| Blinken | 0 | `REPEAT` | `NONE` | 0,5 s |
| Pulsieren | 0,15 | `BOUNCE` | `IN_OUT` | 0,6 s |

Geholt ist die **Erkenntnis**, nicht die Datei — in Sanas Begriffen neu gebaut,
mit Sanas Feldnamen und Wertebereichen. Ein zweiter Apparat für das Pulsieren
wäre eine zweite Wahrheit über dieselbe Sache gewesen; es steht deshalb eine
Tabelle da und nicht zwei Zweige.

Der Vorgänger hat außerdem **vier** Arten, nicht zwei: dazu ein Lauflicht, waagerecht
und senkrecht. Alle vier sind übernommen.

### „Drehen" braucht keine Drehung

Das Lauflicht läuft über eine `Translation`; Richtung und Weg stecken beide in
`SetOffset`. Aus waagerecht wird senkrecht, indem zwei Zahlen und zwei Anker
tauschen — so löst es auch der Vorgänger (`Built-in.lua:2280–2308`).

Eine echte Rotation wäre der schlechtere Weg: sie zieht `SecretAspect.Rotation`
nach sich, beschneidet an den Texturgrenzen, und Blizzard hält für sie einen
eigenen `ForbiddenAspect` vor (`QueryRotation`).

### Was Blizzard schon hat — und was nicht

Nach der Regel „erst fragen, was es gibt" durchsucht: **fertige Puls-Optik gibt
es nicht zum Mitnehmen**, alle Glow-Vorlagen hängen an Blizzards eigenen Rahmen
und Atlanten. Fertige **Ablaufsteuerung** dagegen schon, und die ist der
nützlichere Teil — `PlaySynced` (`Blizzard_SharedXML/AnimationTemplates.lua:36–68`)
lässt alle Gruppen mit demselben Schlüssel **phasengleich** laufen.

Das ist der neue Haken „Im Gleichtakt". Ohne ihn startet jeder Knopf bei seinem
eigenen Aggro, und vierzig Rahmen pulsen gegeneinander — **der Zustand, den der
Vorgänger heute hat**. Kann der Client `PlaySynced` nicht, wird gewöhnlich gespielt;
ein Gleichtakt, den es nicht gibt, ist kein Grund, gar nicht zu blinken.

### Ein Fehler, den erst die Messung zeigte

Die Dicke des Lauflichts war als „so dick wie die Querseite, mindestens ein
Viertel der Strecke" gedacht — wie im Vorgänger. Waagerecht geht das auf: auf 60 × 20
ist das Licht 20 dick und hat 40 Weg. **Senkrecht nicht**: dort ist die Querseite
60 und die Strecke 20, das Licht wäre dicker als der Weg. Gemessen kam `dy = 0`
heraus — eine Animation, die sich nicht bewegt, während „läuft" trotzdem wahr war.

Die Dicke ist jetzt zusätzlich auf die **halbe Strecke** geklemmt. Dann bleibt in
jeder Richtung und bei jedem Seitenverhältnis mindestens die halbe Strecke als Weg.

### Die Vorratsfalle, zum dritten Mal

Ein Teil geht nach `I.Loesen` in den Vorrat zurück — und eine laufende Animation
liefe dort **weiter**, so dass beim nächsten Gebrauch ein Textindikator blinkte.
`Module/Aggro` meldet darum ein `loesen` an, das beide Gruppen anhält, die
Deckkraft auf voll zurückstellt und das Lauflicht versteckt.

Dieselbe Falle hat in dieser Sitzung schon die Füllfarbe (0.64.0) und das
Dispelbild (0.65.0) getroffen. Sie ist kein Sonderfall mehr, sondern die Regel:
**wer an einem Teil etwas anschaltet, muss es im `loesen` wieder abschalten.**

### Die Prüfungen

Die Stube kannte nur `Alpha`-Animationen und kein `SetLooping`. Sie kennt jetzt
auch `Translation` — und **prüft die Namen**: `SetLooping` nimmt nur die drei
Werte aus `UI.xsd:1495–1501`, `SetSmoothing` nur die fünf aus 1503–1511. Eine
Attrappe, die jeden Namen annimmt, ließe einen Tippfehler durch, und die
Aggroanimation lebt genau davon, dass `REPEAT` und `BOUNCE` richtig geschrieben
sind.

Neunzehn Gegenproben, am Ende keine stumme. **Drei waren es zuerst:**

- „Das Auge wird nicht gezeigt" lief stumm, weil eine frisch erzeugte Textur
  schon sichtbar ist — dieselbe Lehre wie in 0.65.1. Gemessen wird jetzt der
  **Wechsel** zwischen Lauflicht und Blinken an demselben Teil.
- Dass die drei neuen Reihen nur bei der Quelle `aggro` gelten, prüfte niemand.
- Und die Namensprüfung der Attrappe war selbst ungedeckt.

### Offene Schuld

- **`PlaySynced` ist nur im Rückfall geprüft.** Die Stube kennt die Methode nicht,
  also misst jeder Lauf den Weg über `Play`. Dass der Gleichtakt im Spiel wirklich
  greift, ist unbewiesen — die Stube müsste `PlaySynced` erst lernen.

## 0.67.0 — Die Bedrohungsstufen wandern an den Indikator

Gefragt:

> „werden auch einzelnen Stufen der Aggroübernahme nitgenommen also wenn jemand
> ein hohes Aggropotential das es dann zm Beispiel gelbes Lauflicht kommt"

### Es gab sie schon — nur an der falschen Stelle

Gemessen, mit dem Lauflicht auf allen drei Stufen und gesetztem Haken
„Statusfarbe":

| Stufe | Farbe |
|---|---|
| 1 — hohe Bedrohung, tankt nicht | **gelb** `1.00 / 1.00 / 0.47` |
| 2 — tankend | **orange** `1.00 / 0.60 / 0.00` |
| 3 — sicher tankend | **rot** `1.00 / 0.00 / 0.00` |

Das Lauflicht nahm die Farbe mit — Verlaufshälften und abgedunkelter Grund folgen
ihr. Nur stand der Haken auf der **Aggroseite** und galt je Rahmen, und die
Vorgabe ist „aus"; deshalb war davon nichts zu sehen.

### Jetzt je Eintrag

„Färbt ab Stufe" und „Statusfarbe" stehen im **Designer**, beim Aggroindikator
selbst — wie die Animation. Das ist der Gewinn: ein Rand kann ab Stufe 1 gelb
laufen, während ein Balken auf demselben Knopf erst ab Stufe 2 rot wird. Darunter
steht ein Hinweis, was die drei Stufen bedeuten und welche Farbe sie tragen.

**Auf der Aggroseite stehen sie nicht mehr auch.** Zwei Bedienelemente für
dieselbe Sache an zwei Orten wären zwei Wahrheiten, und niemand wüsste, welches
gilt. Was dort bleibt, ist die **Farbe** — die kommt weiter je Rahmen, und daran
hat sich nichts geändert.

Die Vorgaben sind die alten (Stufe 2, Statusfarbe aus), damit sich an einer
bestehenden Vorlage nichts ändert. **Wer die Stufe auf der Aggroseite verstellt
hatte, stellt sie einmal neu ein** — im Designer, je Indikator.

### Die Grenze, die bleibt

Die Stufe kommt aus `UnitThreatSituation`, und in Midnight ist sie im Kampf oft
ein **Geheimwert**. Sana darf ihn nicht lesen und geht dann den Maschinenweg, der
nur zwei Zustände kennt: tankt / tankt nicht. Drei abgestufte Farben sind darüber
nicht zu haben. Außerhalb des Kampfes und überall, wo der Client die Stufe
herausgibt, erscheinen alle drei.

### Die Prüfungen

Der Abschnitt, der die Schwelle an **zwei Rahmen** maß, misst sie jetzt an **zwei
Einträgen auf einem Rahmen** — genau umgekehrt, denn genau das ist die Änderung.
Dass die Farbe weiter je Rahmen kommt, steht unverändert daneben, und auf der
Aggroseite misst `modulseiten_dry` jetzt ausdrücklich **null** Regler: wären die
Bedienelemente nur vergessen worden, stünden sie noch da.

Elf Gegenproben, am Ende keine stumme. **Zwei waren es zuerst**: dass die Stufe
auf 1 bis 3 geklemmt wird, und dass ihre Vorgabe 2 ist. Beides ungedeckt — und
die Vorgabe ist die Zusage, dass der Umzug bestehende Vorlagen nicht verändert.

## 0.68.0 — Das Mausrad als Klickzauber

Verlangt war: „bei den Klickzaubern möchte ich scrollup und Scrolldown von der
Maus noch belegbar sowie jede beliebige Taste, am besten über die Funktion das
man bei Neuanlage eine Taste (Maus oder Keyboard) bindet" — mit den Entscheidungen
**„Schnipsel wie im Vorgänger"** und **„Auch für bestehende Zeilen"**.

Diese Fassung bringt **die Mechanik vollständig** und das **Mausrad sofort
bedienbar**: in der Tastenauswahl jeder Klickzeile stehen jetzt „Rad hoch" und
„Rad runter", mit allen acht Zusatztasten — sechzehn neue Belegungen je Rahmen.
Tastaturtasten kann der Code ebenso, nur fehlt ihnen noch der Erfassungsknopf;
eine Auswahlliste aller Tasten wäre unbedienbar. Der kommt als Nächstes, und
dann für neue **und** bestehende Zeilen, wie entschieden.

### Warum das Rad keine Klicktaste ist

`RegisterForClicks` nimmt es nicht. Im ganzen Blizzard-Quellbaum kommt keine
einzige Mausradmarke dort vor, und die drei Maustastentabellen des Clients
(`BindingUtil.lua:28-64`, `KeyCommand.lua:28-92`, `SecureTemplates.lua:96-117`)
kennen nur `Button1` bis `Button31`. Rad und Tastatur brauchen eine **Bindung**,
die auf einen Klick umlenkt — und Bindungen setzen darf im Kampf nur die
eingeschränkte Umgebung, also ein **sicherer Schnipsel**.

Darum erbt die Knopfvorlage zwei Vorlagen mehr: `SecureHandlerEnterLeaveTemplate`
und `SecureHandlerShowHideTemplate`. Beide reichen nur ein Ereignis weiter. Im
`_onenter` legt Sana die Bindungen, im `_onleave` und `_onhide` nimmt es sie
zurück — die Bindung gilt also **nur, solange die Maus auf dem Knopf steht**.
Sonst würde jedes Radscrollen irgendwo am Schirm heilen.

### Erst gemessen, ob Schnipsel hier überhaupt wirken

Das war die Zusage, und sie steht als `K.schnipsel` in `Kern/Faehigkeiten.lua`.
**Gemessen am Ergebnis, nicht am Vorhandensein:** ein Schnipsel setzt ein
Attribut, und danach wird nachgesehen, ob es dasteht. Auf Forever fehlt
`loadstring_untainted` (`RestrictedExecution.lua:22`), Schnipsel werden klaglos
**angenommen** und tun nichts — „`SecureHandlerExecute` gibt es" wäre dort wahr
und trotzdem falsch.

Fällt die Messung aus, setzt Sana **keinen** Schnipsel und **keine** Horcher. Die
Zeile bleibt in der Datenbank, damit sie auf einem Client mit Schnipseln
zurückkommt; weggenommen wird nur die Bindung, die nichts täte. Der eigene Vorgänger
misst dasselbe an einer Stelle und schaltet Rad und
Tastatur dann ganz ab.

### Was aus dem eigenen Vorgänger kam — und was nicht

Die **Technik** ist von dort: der Schnipsel als Attribut, ausgeführt im
`_onenter`, mit `ClearBindings` davor, und der
Modifikator, der vom Attributpräfix in den **Suffix** wandert (`:442-452`, dort
mit einem FIXME versehen). Im Vorbild gab es davon nichts.

Zwei Stellen weichen **bewusst** ab:

- Der Vorgänger zerlegt seinen gespeicherten Schlüssel mit `DecodeKeyboard`
  (`:200-210`) wieder in Vorsatz und Taste — mit drei `gsub` über „alt", „ctrl",
  „shift", die jeden Tastennamen treffen, der diese Buchstaben enthält. Sana
  speichert Vorsatz und Taste von Anfang an getrennt, also gibt es nichts zu
  zerlegen und nichts zu zerbrechen.
- Der Vorgänger entkommt Backslash und Anführungszeichen in zwei eigenen Zweigen
  (`:470-479`). `%q` erledigt beide und alles weitere in einem. Eine Taste mit
  Anführungszeichen zerbricht sonst das Lua-Literal — und dann bindet der ganze
  Schnipsel nichts, auch nicht die anderen Zeilen.

### Die Weiche am Attributnamen

Eine echte Maustaste geht weiter über den **Präfix** (`shift-type3`), Rad und
Tastatur über den **Suffix** (`type-shiftSCROLLUP`) — und `macro`/`macrotext`
gehen jeweils denselben Weg, weil Blizzard sie mit demselben Präfix und Suffix
liest (`SecureTemplates.lua:119-126`). Ein Typ im Suffix und ein Makrotext im
Präfix hieße: der Typ findet nichts.

Dass das trifft, obwohl Blizzard beim Suchen den Präfix aus dem Tastenzustand
voranstellt, beruht auf dem **Rückfall der dreiteiligen `GetAttribute`-Form**.
Der ist nicht dokumentiert, aber zweifach belegt: der Vorgänger setzt genau diesen
Namen ohne Präfix und seine Mausrad-Klickzauber wirken; und Sana selbst setzt
`unit` ohne Präfix und ohne Suffix (`Rahmen/Knopf.lua:248`), während
`SecureUnitButton_OnClick` es mit beiden sucht — **jeder** Klickzauber in Sana
hängt daran.

### Der Vorbehalt, den der Nutzer kennen soll

Der Vorgänger hält in einem FIXME fest: ist das Rad in den
**Spieltasten** schon belegt — unmodifiziert ist es der Kamerazoom —, kann die
Bindung wirkungslos bleiben. Sana setzt sie mit Vorrang (`SetBindingClick(true,
...)`), was das schlagen sollte; getestet ist es nicht. **Wer „Rad hoch" ohne
Zusatztaste belegt und nichts passiert, probiert es mit Shift oder Ctrl.**

### Ein Fehler, den die Prüfung erst nach ihrer Erweiterung fand

Der Einschub der Schnipselmessung hat eine Fortsetzungszeile von
`K.klickbindungen` abgeschnitten. Das Ergebnis: `K.klickbindungen` prüfte nur
noch die halbe Bedingung, und `K.schnipsel` indizierte `C_ClickBindings` roh —
ein Absturz beim Anmelden auf jedem Client ohne diese Tabelle.

**33 Durchläufe liefen trotzdem grün.** Lua wertet `and` faul aus: solange
`K.schnipsel` an der ersten Bedingung abbrach, kam die zweite nie dran — und sie
brach ab, weil die Attrappe `SecureHandlerExecute` nicht kannte. Erst als die
Stube die Schnipsel-Engine nachbildete, fiel es heraus. Dieselbe Lehre wie in
0.66.1, von der anderen Seite: eine Prüflücke sieht wie ein grüner Lauf aus.

### Die Prüfungen

`bindung_dry.lua` ist neu, 34 Durchläufe jetzt. Die schärfste Behauptung: **nach
dem `_onenter` trägt der Knopf die Bindung, nach dem `_onleave` ist sie weg** —
gemessen an dem, was gebunden ist, nicht daran, dass ein Schnipsel am Knopf
steht. Das war der Fehler von 0.66.1, und er soll sich nicht wiederholen.

Die Stube bekam dafür die eingeschränkte Umgebung, soweit Sana sie braucht:
`Run`, `ClearBindings`, `SetBindingClick` und das einfache Ereignis. Sie führt
den Schnipsel **wirklich** aus. `welt.ohneSchnipsel` bildet den Forever-Fall
nach, und zwar genau so, wie er dort aussieht: die Funktion ist da und tut
nichts.

Was dieser Lauf **nicht** beweisen kann: den undokumentierten `GetAttribute`-
Rückfall. Eine Attrappe, die ihn erfindet, würde prüfen, was sie selbst
behauptet.

Der Riegel „kein sicherer Schnipsel im ganzen Addon" bleibt — mit einer engen,
namentlichen Ausnahmeliste für die zwei Dateien, die ihn brauchen, und einer
Zählprüfung, damit die Liste nicht still wächst. `Pruefung/` ist jetzt
ausgenommen: dort steht die Stube, und was dort liegt, geht nicht ins
Spielpaket.

**24 Gegenproben, am Ende keine stumme — sieben waren es zuerst**, und jede war
ein echter Befund:

- Zwei **Prüfmängel**: die beiden XML-Riegel fanden ihre Muster im **Kommentar**
  über der Vorlage. Die Vorlage konnte kaputt sein, der Lauf lief still durch.
  Gemessen wird jetzt im `<Button>`- und im `<OnLoad>`-Tag.
- Eine **fehlende Behauptung**: dass der Makrotext einer Maustaste den Präfixweg
  geht. Nur „type" war gemessen.
- Eine zweite: das `ClearBindings` im `_onenter`, für sich allein. Abschnitt 4
  prüfte es scheinbar, aber dort war vorher nichts gebunden. Abschnitt 4b bindet
  erst, wechselt dann die Belegung und betritt wieder — **ohne** `_onleave`
  dazwischen.
- Drei **tote Zeilen**, alle entfernt oder ehrlich benannt: der Merker, der die
  drei Horcher nur einmal setzte (nichts Beobachtbares, drei `SetAttribute`
  gespart — weg), der `schnipsel`-Eintrag in der Löschliste (die Zeile schreibt
  den Wert ohnehin bei jedem Anwenden neu — weg), und die zwei Vorprüfungen in
  der Schnipselprobe (das `pcall` fängt beide Fälle; sie sparen einen Rahmen und
  ändern das Ergebnis nicht — stehen geblieben, mit genau diesem Kommentar).

### Offen

- Der **Erfassungsknopf** für beliebige Tasten, an neuen und bestehenden Zeilen.
- Und damit die Frage, wie die Zeile dann aussieht: Erfassungsknopf **neben** den
  zwei Auswahllisten, oder **statt** ihnen — die Erfassung setzt Taste und
  Zusatztaste ohnehin zusammen.

## 0.69.0 — Jede beliebige Taste

Die zweite Hälfte des Auftrags aus 0.68.0: „sowie jede beliebige Taste, am besten
über die Funktion das man bei Neuanlage eine Taste (Maus oder Keyboard) bindet",
mit der Entscheidung **„Auch für bestehende Zeilen"** und, auf die Frage nach dem
Zeilenaufbau, **„Knopf statt der zwei Listen"**.

### Die Klickzeile hat einen Erfassungsknopf

Wo bis 0.68.0 zwei Auswahllisten standen — Taste und Zusatztaste —, steht jetzt
**ein** Knopf. Er zeigt, was belegt ist („Umsch + Rad hoch"), und auf einen Klick
nimmt er die nächste Taste auf: Tastatur, Maus oder Rad, mit den gehaltenen
Zusatztasten in einem Griff. An **jeder** Zeile, nicht nur bei neuen.

Das ist der Grund, dass er die Listen **ersetzt** und nicht neben ihnen steht:
ein Tastendruck sagt beides auf einmal, und zwei Wege zum selben Wert wären zwei
Wahrheiten. Eine Liste mit allen Tasten des Clients wäre ohnehin unbedienbar —
„jede beliebige Taste" kann keine Auswahl sein.

**ESCAPE bricht ab**, wie bei Blizzard. Eine reine Zusatztaste nimmt er nicht an
— Shift allein ist kein Zauber, sondern ein halber Griff; gemessen mit Blizzards
eigener Liste (`IsKeyPressIgnoredForBinding`), nicht mit einer nachgebauten, denn
die kennt auch `LALT` und `RSHIFT`. Eine sechste Maustaste nimmt er auch nicht:
die Tastenliste bietet fünf an, und ein Abbruch sähe aus wie „angenommen".

### Der Start ist ein Up, das Fangen ein Down

Sonst nimmt der Knopf den Klick, mit dem man ihn anklickt, gleich als Belegung
auf. Dass die zwei Phasen getrennt kommen, ist dasselbe Wissen, auf dem
`Rahmen/Knopf.xml` beruht: mit beiden registriert, feuert `OnClick` zweimal je
Klick.

Es horcht immer **genau einer**. Der nächste löst den vorigen, und verschwindet
der Knopf, hört er von selbst auf — `EnableKeyboard` bleibt sonst am Rahmen
stehen, auch wenn niemand ihn sieht, und dann frisst eine andere Seite die
Tastatur.

### Wo der Vorgänger half und wo nicht

Die Erfassung selbst ist Blizzards Ablauf (`Blizzard_Keybindings.lua:76-99`):
Rad über `delta > 0`, ESCAPE zuerst, dann `GetConvertedKeyOrButton` und
`IsKeyPressIgnoredForBinding`. Der eigene Vorgänger hat dasselbe in
dort.

Eine Stelle weicht **bewusst** ab: `IsKeyPressIgnoredForBinding` verwirft auch
`BUTTON1` und `BUTTON2`. Für Blizzards Tastenbindung ist das richtig — damit
bedient man die Oberfläche. Hier wäre es falsch: **Links- und Rechtsklick soll
man belegen können**, das ist der Kern der Sache. Darum fängt Sana die Maustasten
über `OnClick` und nicht über `OnKeyDown`, und `Z.MausNummer` ist die Umkehrung
von `SecureButton_GetButtonSuffix` statt ein Aufruf jener Funktion.

### Der Vorbehalt zum Mausrad gilt weiter

Ist das Rad in den **Spieltasten** schon belegt — unmodifiziert ist es der
Kamerazoom —, kann die Bindung wirkungslos bleiben. Wer „Rad hoch" ohne
Zusatztaste belegt und nichts passiert, probiert es mit Shift oder Ctrl.

### Ein Riegel, der seit 0.35.0 still war

Der Trockenlauf, der prüft, ob ein **nachgelegter** Platz auf seine Zeile zeigt
(`vererbung_dry`, Abschnitt 6c), rechnete den Platz aus einer Zahl:
`tasten[1 + 9*4 + 1]`. Dahinter standen zwei Annahmen — die Rahmenauswahl kommt
zuerst, und jeder Platz hat vier Auswahllisten. Die erste war falsch (sie kommt
in der Sammelreihenfolge **zuletzt**), die zweite ist es seit dieser Fassung.

Dass es nicht auffiel, lag am Aufbau: der ganze innere Block stand in einem `if`,
und die **zwei schärfsten Behauptungen liefen still durch**. Jetzt wird die
zehnte Art-Auswahl **gesucht** statt gerechnet — am Inhalt und nicht an der
Anzahl, denn die Rahmenauswahl bietet ebenfalls sieben Einträge an —, und ob der
innere Block überhaupt läuft, ist eine **eigene** Behauptung. Ein stiller Riegel
soll auffallen.

Dabei kam noch heraus: `Klicken(wert)` der Attrappe nimmt den **Wert**, nicht den
Index. Der alte Lauf traf mit `Klicken(4)` die Taste 4 und nicht den vierten
Eintrag — richtig, aber nicht, was dort zu lesen war.

### Die Prüfungen

Die Stube bekam die drei Zusatztasten-Abfragen (`welt.zusatz`) und Blizzards
`IsKeyPressIgnoredForBinding` (`welt.ohneBindingUtil` nimmt sie weg). Ohne sie
wäre der halbe Erfassungsknopf nicht zu prüfen: der Vorsatz käme immer leer, und
„Shift allein ist kein Zauber" wäre eine ungeprüfte Behauptung.

Beim Einbau trat **derselbe Lua-Fehler** auf wie zwei Tage vorher bei
`SecureHandlerExecute`: `x and nil or f` gibt immer `f`, weil `nil` falsch ist und
das `or` greift. Diesmal wurde er sofort gemessen statt geglaubt, und der
Kommentar daneben nennt beide Stellen und warum sie **verschieden** gelöst sind —
bei `SecureHandlerExecute` soll die Funktion im Forever-Fall da sein und nichts
tun, hier soll sie fehlen.

**29 Gegenproben, am Ende eine stumme — und die ist im Code benannt.** Vier waren
es zuerst:

- Drei echte **Prüfmängel**, jetzt gedeckt: der Anzeigetext mit Vorsatz
  („Umsch + Links"), der Text einer unbelegten Zeile („nicht belegt" — ein leerer
  Knopf wäre nicht zu verstehen), und das Ausblenden des Fangknopfes bei einer
  leeren Zeile. Der Anzeigetext ist das **einzige**, was dem Nutzer jetzt sagt,
  was belegt ist — eine ungedeckte Anzeige wäre hier schlimmer als sonst.
- Eine bleibt stumm: dass der Vorsatz **vor** der Taste gesetzt wird. Der
  Zwischenstand besteht einen Aufruf lang und ist von außen nicht zu sehen. Statt
  eines Riegels, den es nicht gibt, steht das jetzt als Satz im Code.

### Offen

- `KLICK_UNTEN` ist weiter eine gemessene Zahl statt einer Verankerung am unteren
  Rand (seit 0.57.0 offen). Die Klickseite steht bei 428 von 440.

## 0.69.1 — Der Erfassungsknopf sprang zurück

Gemeldet mit einem Video: „die alte Belegung lässt sich wieder setzen wenn ich
eine Taste zuweisen will springt es immer wieder zurück auf Taste drücken".

Im Video steht die Ursache. **„Rad runter" blieb stehen, „Umsch + Links" sprang
zurück auf „Taste drücken".** Ein Radschub hat kein Loslassen, ein Mausklick
schon — und genau darin lag der Fehler.

### Was 0.69.0 falsch gemacht hat

Der Knopf registrierte im Fangmodus `AnyDown` und beim Nehmen wieder `AnyUp`.
Der Gedanke dahinter: der Klick, mit dem man den Knopf anklickt, soll nicht
gleich als Belegung gelten. **Die Sorge war unbegründet** — ein Klick gibt ein
Up, und beim Starten steht der Fang noch auf aus.

Die Umstellung erzeugte dann genau den Fehler, den sie verhindern sollte: das
`OnClick` des **Down** nimmt die Belegung an und stellt auf `AnyUp` zurück — und
das **Up desselben Klicks** trifft diese neue Registrierung und startet den
nächsten Fang. Der Knopf sprang nach jeder Maus-Belegung sofort wieder auf
„Taste drücken", und man kam nie heraus.

Jetzt steht `RegisterForClicks("AnyUp")` **einmal** beim Bauen und wird nie
gewechselt. Ohne zweite Phase gibt es den Zyklus nicht — und einen Zustand
weniger.

### Warum die 34 Durchläufe es nicht gefunden haben

Weil der Trockenlauf `OnClick` **von Hand** rief, einmal je Klick. Ein Mausklick
ist aber zwei Ereignisse, und `RegisterForClicks` entscheidet, welches den
`OnClick` auslöst. Wer eines schickt, prüft die halbe Wirklichkeit.

Die Stube hat jetzt `Mausklick(knopf, name)`: sie feuert Down **und** Up, jedes
nur wenn registriert, in der Reihenfolge des Spiels — und liest die
Registrierung **vor jedem** Ereignis frisch, denn genau darauf beruht der
Fehler. Ein erster Entwurf las sie einmal am Anfang und ließ die Mutation still
durch; das ist dieselbe Attrappen-Lehre wie immer, nur von der teuren Seite:
**eine Attrappe, die vereinfacht, baut den Knopf nach, den man sich wünscht.**

Dazu fehlte eine Behauptung, und es war die wichtigste am ganzen Knopf: **nach
einer Maus-Belegung ist der Fang aus.** Geprüft war nur, dass die Taste in der
Zeile ankommt — und das tat sie ja.

Und eine zweite fehlte: dass eine **andere** Maustaste als die linke ankommt.
Ohne `RegisterForClicks` gilt Blizzards Vorgabe `LeftButtonUp`
(`SimpleButtonAPIDocumentation.lua:271-280`) — dann wäre allein die linke Taste
belegbar, und einer Prüfung, die nur links klickt, fällt das nie auf.

### Die Gegenproben

Die entscheidende Mutation musste **beide** Umstellungen auf einmal
wiederherstellen. Einzeln sind sie harmlos: bleibt die Registrierung dauerhaft
auf `AnyDown`, passt das Up nirgends; bleibt sie auf `AnyUp`, gibt es nichts
umzustellen. Erst das Paar erzeugt den Zyklus — zwei getrennte Mutationen liefen
erwartungsgemäß still.

Zwei Mutationen auf die Stube selbst bleiben stumm, und das ist in Ordnung: das
Senden des Down und das frische Lesen der Registrierung greifen erst, wenn ein
Knopf zwischen den Phasen umstellt. Die Mutation „0.69.0 wiederhergestellt"
deckt sie **mittelbar** — ohne sie wäre **sie** stumm. Ein Messinstrument darf
Vorsicht tragen, die erst bei einem Fehler greift; das ist sein Zweck und der
Unterschied zu totem Code im Addon.

### Was noch offen ist

**Ob die Tastatur ankommt, ist damit nicht beantwortet.** Der Knopf setzt
`EnableKeyboard(true)` und `SetPropagateKeyboardInput(false)`, und keine andere
Stelle in Sana greift die Tastatur — aber im Video war nicht zu sehen, ob ein
Tastendruck je angekommen ist, und der beschriebene Rückspringer erklärt sich
auch ohne. Wenn eine Tastaturtaste weiterhin nichts tut, braucht der Knopf
Blizzards Weg: einen eigenen Horchrahmen über dem Fenster statt des Knopfes
selbst (`Blizzard_Keybindings.lua` mit `KeybindListener` und dem
`InputBlocker`).

## 0.69.2 — Tastaturtasten kommen jetzt an

„Maustasten funktionieren normale Tasten vom Keyboard nicht?" — richtig, und der
Grund steht in Blizzards eigenem Quellbaum.

### Ein Rollfach-Knopf ist nie der Horcher

`OnKeyDown` hing am Erfassungsknopf, und der sitzt im **Rollfach** der Klickseite.
Dass `EnableKeyboard` geschützt ist, war nicht die Ursache: `EnableMouseWheel`
trägt dasselbe Flag (`SimpleScriptRegionAPIDocumentation.lua:95-99`) und
funktionierte.

**Blizzard nimmt Tasten nirgends auf einem Rollfach-Knopf auf.** Es gibt dort
genau zwei Wege, und beide heben den Horcher heraus:

- den Knopf für die Dauer der Erfassung per `SetParent` in einen `DIALOG`-Riegel
  **neben** der ScrollBox hängen (`Blizzard_Keybindings.lua:481-493`, der Riegel
  in `Blizzard_SettingsList.xml:49`, auf `DIALOG` gehoben in
  `Blizzard_SettingsList.lua:91`);
- einen **eigenen** Rahmen horchen lassen, der `toplevel` ist und auf `DIALOG`
  liegt (`QuickKeybind.xml:20` und `:89`), und die Taste an eine Logikeinheit
  weiterreichen (`QuickKeybind.lua:195-213` → `KeybindListener`).

Sana nimmt den zweiten: ein Rollfach recycelt seine Zeilen, und ein Knopf, der
dabei den Eltern wechselt, ist eine Fehlerquelle mehr. Der Horcher entsteht erst
beim ersten Fang, steht nur währenddessen, fängt **keine** Maus (sonst schluckte
er jeden Klick) und reicht Taste und Rad an den aktiven Fang weiter. Der Knopf
behält sein `OnClick` — die Maustasten kamen ja an.

### `SetPropagateKeyboardInput` ist weg

Der Vorgabewert ist bereits `false` (`UI.xsd:844`), der Aufruf also ein No-op.
Die Doku nennt die Funktion `HasRestrictions`, ohne zu sagen welche
(`SimpleFrameAPIDocumentation.lua:1426`), und **Blizzard ruft sie im ganzen UI
nie auf**. Nutzen null, Risiko unbekannt.

### Was sich nicht beweisen lässt

Dass `frameStrata` und `toplevel` darüber **entscheiden**, welcher
tastaturfähige Rahmen einen Druck bekommt, steht nirgends — die generierte
API-Doku kennt überhaupt keine Skript-Handler. Belegt ist nur, dass Blizzard
beides in der überwiegenden Mehrheit zusammen mit `enableKeyboard` setzt (38 von
64 Vorkommen mit `toplevel`, 25 mit `DIALOG` oder höher) und den horchenden
Rahmen im Belegungsmoment aktiv dorthin hebt. Sana folgt dem Muster, das läuft.

### Die Prüfungen

Die Trockenläufe feuern jetzt **am Horcher**, nicht am Knopf — so ist zugleich
geprüft, dass er den aktiven Fang überhaupt findet. Dazu vier neue Behauptungen
über seine Eigenschaften (Tastatur an, `toplevel`, `DIALOG`, Maus aus).

Das ist **Buchführung**, und hier ist sie das einzig Mögliche: ob ein Rahmen
Tastendrücke bekommt, entscheidet die Engine nach Regeln, die nirgends
geschrieben stehen. Eine Attrappe, die sie nachbaute, prüfte ihre eigene
Erfindung. Gemessen wird darum nur, **dass** Sana die vier Aufrufe macht — ohne
sie wären vier Zeilen ungedeckt, von denen alles abhängt.

**16 Gegenproben, am Ende keine stumme — sechs waren es zuerst.** Eine war eine
tote Zeile: „nur verstecken, wenn niemand mehr fängt" — beim Wechsel ruft `An()`
danach ohnehin `Show()`, die Bedingung war folgenlos. Vier waren die eben
genannten Eigenschaften, eine die Weiche „ohne Fang wird nichts angenommen".

## 0.70.0 — Indikatoren im Designer ausblenden

Verlangt war: „in der Liste der geladenen Indikatoren die Möglichkeit hat die
Indikatoren auszublenden, evtl. ein schalter hinter jeder Position? Das
Ausschalten soll das konfigurieren vereinfachen damit man nicht mit zuviel
geladenen Ebenen hantieren muss."

Jede Zeile der Indikatorliste trägt jetzt rechts einen **Punkt**: gefüllt heißt
sichtbar, leer heißt ausgeblendet. Ein Klick nimmt den Indikator aus der
Vorschau, ein zweiter bringt ihn zurück.

### Eine Ansichtshilfe, keine Einstellung

Auf die Frage, ob der Schalter nur die Vorschau betreffen oder den Indikator
wirklich abschalten soll, lautete die Antwort **„Nur die Vorschau ausblenden"**.
Das ist der ganze Entwurf:

- Nichts davon geht nach `SanaDB`. Am Knopf im Spiel ändert sich **nichts**, und
  ein `/reload` räumt die Ausblendungen weg.
- Es ist **nicht** dasselbe wie der Haken „Indikator an" in der rechten Spalte.
  Der steht in der Vorlage und schaltet den Indikator wirklich ab —
  `Module/Indikatoren.Aufbauen` baut ihn dann am Knopf gar nicht erst.
- Darum zeigt die Liste beides **verschieden**: „aus" färbt den Namen grau,
  „ausgeblendet" leert den Punkt. Wären es dieselben Zeichen, sähe ein
  ausgeblendeter Indikator aus wie ein abgeschalteter — und man suchte im Spiel
  nach etwas, das dort längst da ist.

**Verborgen heißt: gar nicht erst bauen**, nicht „bauen und verstecken". Ein
versteckter Teil ginge beim nächsten Lösen in den Vorrat und käme dort versteckt
wieder heraus — die Vorratsfalle, die in dieser Reihe dreimal zugeschlagen hat.
Wer nichts baut, hat nichts zurückzusetzen.

**Die Schichtung der anderen verschiebt sich nicht.** Die Rahmenebene eines
Indikators hängt an seinem Listenplatz (`I.EbeneFuer`); Listenplatz und Anzahl
bleiben beim Überspringen unverändert. Sonst sähe man beim Ausblenden eines
Nachbarn eine andere Reihenfolge als im Spiel.

**Je Vorlagenart getrennt**, und das ist kein Beiwerk: Kennungen sind nur
*innerhalb* einer Vorlage eindeutig (`Kern/Vorlage.lua` vergibt „feld1",
„feld2", … je Liste). Ein gemeinsamer Satz verbärge beim Wechsel einen fremden
Eintrag, der zufällig gleich heißt.

Kein neues Bild und kein Atlas: der Punkt ist Sanas eigener Baustein
(`St.Flaeche`), gibt es auf jedem Client, und der Unterschied „gefüllt / leer"
ist auf zwölf Bildpunkten besser zu sehen als jedes Symbol.

### Ein Versäumnis, das vier Fassungen alt war

**Der Weltenlauf war seit 0.68.0 nicht mehr gefahren.** Die Auslieferung
verlangt ihn, und ich habe ihn bei 0.68.0, 0.69.0, 0.69.1 und 0.69.2
übersprungen. Diesmal gefahren, meldete er zwei rote Welten — beide `KARG=1`,
also ohne Blizzard-Vorlagen.

Der Befund war echt und lag an der Prüfung, nicht am Addon: ohne
`SecureHandlerBaseTemplate` **wirft** `CreateFrame` („Couldn't find inherited
node"), genau wie im Spiel. `K.schnipsel` ist dort also zu Recht `false`, und
Sana bindet nichts — richtiges Verhalten. `bindung_dry` behauptete aber
Bindungen, die es dort nicht geben kann.

Die Abschnitte werden jetzt **nicht stumm übersprungen** — das wäre die Falle
„eine Behauptung, die gar nicht gestellt wird, ist grün". In jedem steht das
Gegenteil: ohne Schnipsel ist nichts gesetzt und nichts gebunden. Das
Überspringen hatte ausgerechnet den Fall verdeckt, für den `K.schnipsel`
überhaupt gebaut wurde.

### Die Prüfungen

Ein neuer Abschnitt 9 in `designer_dry`, und er hat sich sofort bezahlt: beim
ersten Lauf stand er **hinter `os.exit`** und lief nie — grün, ohne etwas zu
prüfen. Erst eine Probeausgabe hat es gezeigt. Dieselbe Falle wie in 0.69.0,
nur an anderer Stelle: ein Riegel, der nicht läuft, ist nicht von einem zu
unterscheiden, der hält.

Dann war die schärfste Behauptung falsch formuliert: „`an` ist nicht
geschrieben" prüfte gegen `nil`, aber `an` steht mit Vorgabe auf `true`
(`Kern/Vorlage.lua:191`). Gemessen wird jetzt die **Unverändertheit** gegen den
vorher gemerkten Wert — eine Vorgabe für einen Beweis zu halten ist kein Beweis.

Die Vorlagenart wechselt der Lauf über die **Auswahl der Kopfzeile**, nicht über
einen Setzer: das ist der Weg des Nutzers, und ein `D.VorlagenartSetzen` wäre
der Griff in einen inneren Wert, vor dem der Kommentar an `D.Vorlagenart` warnt.

**13 Gegenproben, am Ende keine stumme — vier waren es zuerst**, und alle vier
waren echte Lücken: dass der Schalter die Liste auffrischt (gemessen an der
Farbe des Punktes, **vor** dem allgemeinen Auffrischen), dass die zwei Farben
verschieden sind, und dass der Satz je Vorlagenart getrennt ist — in beide
Richtungen, denn „getrennt" wäre auch durch „beim Wechsel alles vergessen"
erfüllt.

Eine Gegenprobe hat außerdem einen **Kommentar widerlegt**: „beides auffrischen,
und in dieser Reihenfolge" stand im Code und war falsch — beide lesen den Satz,
der schon gesetzt ist. Der Satz ist richtiggestellt.

### Offen

- Das Ausblenden überlebt kein `/reload`. Das ist Absicht, aber es steht nirgends
  in der Oberfläche — wer viel ausblendet und das Fenster lange offen lässt, hat
  nur den leeren Punkt als Hinweis.

## 0.70.1 — Gruppenzuwachs tötete die Klickzauber

Gemeldet: „sobald ein Gruppenmitglied aufgenommen wird funktionieren die
Klickzauber nicht mehr, ein reload behebt den Fehler."

Der Fehler war meiner, und er stammt aus **0.68.0**.

### Die Kette

`Rahmen/Gruppe.G.Aufbauen` gibt überzähligen Knöpfen `K.Charakter(knopf, nil)`,
und das ruft `knopf:Hide()` — aus **gewöhnlichem Addon-Lua**. Seit 0.68.0 trug
der Einheitenknopf ein `_onhide`-Attribut und erbte
`SecureHandlerShowHideTemplate`. Damit löste jedes `Hide()` das OnHide-Skript
der Vorlage aus (`SecureHandlerTemplates.xml:61-63`), das über
`SecureHandler_OnSimpleEvent` in `CallRestrictedClosure` landet.

Dort steht die Sperre: **„Cannot call restricted closure from insecure code"**
(`RestrictedExecution.lua:469-472`). Dauerhaft bis zum nächsten Laden wird es
durch die **Forbidden-Propagierung** (`:393-404`), die jeden während der
Ausführung berührten Rahmen markiert. Daher heilte nur `/reload`.

### Was der eigene Vorgänger dazu sagt

Er schreibt die Regel selbst in seinen Changelog: *„ein Lua-Show/Hide auf einem
geschützten Knopf wäre im Kampf verboten"* — und hängt `_onshow`/`_onhide`
konsequent an einen **Helfer**-Rahmen (`NPCFrame.lua:206-207`,
`RaidFrame.lua:186-187`), nie an den Einheitenknopf. Die Sichtbarkeit überlässt
er `RegisterUnitWatch` und `RegisterAttributeDriver`. Sein `_onenter` hängt
dagegen sehr wohl am Knopf — und läuft, weil er dort
nie `Hide()` ruft.

### Und was Blizzard dazu sagt

**Blizzard mischt `SecureUnitButtonTemplate` nirgends mit einer
`SecureHandler`-Vorlage** — im ganzen Quellbaum kein einziger Fall. Sein Muster
ist ein eigener Verwaltungsrahmen, der die Knöpfe über `SetFrameRef` kennt
(`SecureGroupHeaders.xml:5-13`, `SecureStateDriver.lua:178`,
`SecureHandlers.lua:586`). Dass der Vorgänger es trotzdem so macht und läuft, ist der
Grund, warum `SecureHandlerEnterLeaveTemplate` hier bleiben darf — es ist kein
Freibrief für ShowHide.

### Die Behebung

`SecureHandlerShowHideTemplate` ist aus der Knopfvorlage raus, und `_onhide`
wird nicht mehr gesetzt. `_onenter` und `_onleave` bleiben: die löst die
**Engine** aus, wenn die Maus sich bewegt, also aus sicherem Kontext.

**Was damit entfällt:** verschwindet ein Knopf, während die Maus darauf steht,
kommt kein `_onleave` mehr, und eine Radbindung bleibt stehen. Sie trifft dann
ins Leere — die Bindung zeigt auf einen Knopf ohne Charakter —, und das
`ClearBindings` im nächsten `_onenter` räumt sie weg. Ein stehengebliebener
Zauber ist das nicht.

### Der Riegel, damit es nicht zurückkommt

Neu in `rahmen_dry`, Abschnitt 6b: **kein `_onshow` und kein `_onhide` irgendwo
im ausgelieferten Code.** Gemessen am Quelltext und nicht an einem Knopf — ein
Lauf trifft nur die Knöpfe, die er baut; dieser Riegel trifft jede Zeile, die
jemand künftig schreibt.

Warum gerade diese zwei und nicht alle `_on*`: `_onenter` und `_onleave` löst die
Engine aus, `_onshow` und `_onhide` dagegen **jedes** `Show()` und `Hide()`, auch
eines aus Addon-Lua. Und Sana ruft `Hide()` auf seinen Knöpfen.

Der Riegel trägt seinen Instrumentbeleg **in derselben Schleife**: er zählt die
angesehenen Dateien und die Treffer auf `_onenter`, das es geben *muss*. „Null
Verstöße" und „die Schleife lief nie" wären sonst dasselbe Ergebnis — und genau
so sieht ein Riegel aus, der nichts bewacht.

**9 Gegenproben, alle rot außer einer** — und die ist es erwartungsgemäß: die
Namensliste des Riegels ist auf einem gesunden Baum nicht direkt prüfbar, denn
dort gibt es nichts zu finden. Gedeckt ist sie **mittelbar** durch die Mutation
„Das `_onhide` kommt zurück": mit falschen Namen wäre *die* still.

### Offen

- Die Mischung von `SecureUnitButtonTemplate` mit `SecureHandlerEnterLeaveTemplate`
  bleibt ohne Blizzard-Vorbild. Sie läuft im Vorgänger seit langem, und `_onenter`
  kommt aus sicherem Kontext — aber der saubere Weg wäre ein eigener
  Treiberrahmen, der die Knöpfe über `SetFrameRef` kennt. Das ist ein Umbau und
  keine Fehlerbehebung; er steht hier, damit die Frage nicht verloren geht.

## 0.71.0 — Hervorheben unter der Maus

Verlangt war: „ich fahre mit der Maus über einen und dieser wird hervorgehoben."

Neu ist die Quelle **`mouseover`**, und zwei Katalogeinträge dazu: „Hervorheben
(Rand)" und „Hervorheben (Fläche)". Dein Vorgänger hat dafür eine feste Textur in
fester Größe (`mouseoverColor = {1, 1, 1, 0.6}`, `highlightSize`); hier ist es
ein **Indikator wie jeder andere** — leg ihn hin, färbe ihn, bemiss ihn, schieb
ihn auf die Ebene, die du willst. Die Fläche liegt auf `flaeche`, also unter den
Texten: eine Aufhellung über dem Namen machte ihn unlesbar.

### `HookScript` und nicht `SetScript` — der Kern dieser Fassung

Der Einheitenknopf erbt `SecureHandlerEnterLeaveTemplate`, und dessen `OnEnter`
ist ein **XML-Skript**. Ein `SetScript("OnEnter", …)` ersetzt es — und damit
fiele der `_onenter`-Schnipsel aus, also die Bindungen für Mausrad und Tastatur
als Klickzauber. Dein Vorgänger schreibt sich genau das als Kommentar hinter die
Zeile: `button:HookScript("OnEnter", UnitButton_OnEnter) --
SecureHandlerEnterLeaveTemplate`.

Nach 0.70.1 ist das keine Kleinigkeit mehr, sondern die Regel: **an einem
geschützten Knopf wird angehängt, nicht ersetzt.** Und es wird kein `Show`/`Hide`
gerufen, auch nicht auf seinen Teilen — gezeigt wird über die Deckkraft, wie in
`Module/Aggro.lua`.

### Am Knopf und nicht am Charakter

Welcher Knopf unter der Maus steht, sagt **kein** Einheiten-Token: zwei Knöpfe
können dieselbe Einheit zeigen (ein Gruppenknopf und ein Zielknopf), und
hervorgehoben gehört nur der eine. Dafür merkt `I.Stellen` jetzt den Knopf am
Teil (`teil.knopf`) — dort, weil Stellen den Knopf ohnehin bekommt und bei jedem
Auffrischen **vor** Füllen läuft. `I.Fuellen` um einen fünften Parameter zu
erweitern hieße, jede angemeldete Quelle anzufassen.

Und **kein Ereignis**: `UPDATE_MOUSEOVER_UNIT` wäre der naheliegende Weg und der
schlechtere — es feuert auch für Weltobjekte, und das Verlassen meldet es nicht
zuverlässig.

### Die Prüfungen

`hervorheben_dry.lua` ist neu, 35 Durchläufe jetzt. Die schärfste Behauptung:
**Sana hat kein `OnEnter` mit `SetScript` gesetzt** — gemessen daran, dass
`_skripte["OnEnter"]` leer und `_skripte["OnEnter_haken"]` belegt ist. Die
zweitschärfste: zwei Knöpfe mit **demselben** Charakter, und nur der unter der
Maus leuchtet.

Beim Bauen zwei Fehlschläge, die beide am Lauf lagen und nicht am Addon:

- `QuellenNachziehen` läuft bei `PLAYER_LOGIN` (`Sana.lua:53-55`), nicht beim
  Laden — ohne gefeuertes Ereignis prüft ein Lauf eine Lage, die es im Spiel
  nicht gibt.
- `KatalogTaugt` liest `V` über eine Modulvariable, die der Designer erst in
  `Aufbauen()` setzt — also beim ersten **Öffnen** der Seite. Ohne aufgebaute
  Oberfläche gibt es für **jeden** Eintrag `false`, auch für die alten. Der Lauf
  prüft darum die drei Bedingungen selbst; dass `KatalogTaugt` sie liest, steht
  in `voll_dry` Abschnitt 9 mit aufgebauter Oberfläche. Ein Instrumentbeleg
  daneben hätte den Irrtum sofort gezeigt — er steht jetzt dort.

Dazu ein Fund beim Bauen: **`flaeche` ist keine Art.** `I.ARTEN` kennt sie
nicht; was den Hintergrund ausmacht, sind Felder an einem **Kasten** (0.63.0).
Der Katalogeintrag legt deshalb einen Kasten auf die Ebene `flaeche`.

**15 Gegenproben, am Ende eine stumme — und die ist im Skript benannt.** Vier
waren es zuerst, zwei davon echte Lücken: ein Teil **ohne** Knopf wurde nie
geprüft (und „kein Knopf" darf nicht „immer sichtbar" heißen), und dass
`I.Stellen` den Knopf wirklich merkt — mein Lauf hatte `teil.knopf` von Hand
gesetzt und damit seine eigene Vorbereitung geprüft.

Die eine stumme: dass der Haken den Knopf auffrischt. Der Lauf ruft die Füllung
selbst; ob der Haken sie auch anstößt, zeigt erst ein echter Indikator am echten
Knopf mit aufgebauter Oberfläche. Im Spiel ist diese Zeile der ganze Unterschied
zwischen „der Merker steht" und „man sieht es".

### Offen

- `/sana hervorheben` sagt, ob die Quelle angemeldet ist und wie viele Knöpfe
  gerade einen Haken tragen.
- Nur Mouseover. Ziel- und Fokus-Hervorhebung wären zwei weitere Quellen
  derselben Machart — gefragt war das nicht.

## 0.71.1 — Die Hervorhebung rundet mit

Gemeldet war: „das hervorheben funktioniert überschreibt aber die runden Ecken
im Moment des hervorhebns wird alles ohne rundung angezeigt".

**Zwei Ursachen, eine je Katalogeintrag — und beide lagen in meinen Vorgaben
aus 0.71.0, nicht in der Maschine.**

**„Hervorheben (Rand)" war ein `rahmen`, und die Art kann grundsätzlich nicht
runden.** `KantenStellen` legt vier **gerade** Kantentexturen an; bei Breite und
Höhe 0 nimmt der Rahmen `SetAllPoints(bezug)` und spannt sich über den ganzen
Knopf. An einem Knopf mit Eckradius 4 stehen die Enden über die Rundung hinaus,
und zu sehen ist ein scharfkantiges weißes Rechteck um einen runden Knopf —
genau der Eindruck „alles ohne Rundung". Der Eintrag ist jetzt ein **Kasten mit
`randAn = true`**: derselbe Strich, aber als Rundrahmen, der dem Radius folgt.

**„Hervorheben (Fläche)" war ein Kasten ohne `kastenRadius`.** Ohne Radius und
ohne Rand gibt `KastenForm` nichts zurück, und dann bekommt die Fläche die
Rückfallmaske mit `KASTEN_RADIUS = 2` — zwei gegen die vier des Knopfes, also
auch überstehende Ecken, nur weniger auffällig. Der Eintrag trägt jetzt
`kastenRadius = 4`.

**Die 4 ist der Vorgaberadius des Knopfes** (`Kern/Speicher: radius = 4`),
dieselbe Zahl, die der Eintrag „Hintergrund" seit 0.63.0 benutzt. Wer seine
Knöpfe anders rundet, stellt `kastenRadius` im Designer nach. Ein Feld, das dem
Knopf von selbst folgt, gibt es für **keinen** Indikator — ein Sonderweg nur
hier wäre eine zweite Wahrheit über den Eckradius, und die hat in 0.9.2 schon
einmal den Regler „Eckradius" scheinbar wirkungslos gemacht.

**Der Rand hat Flächenfarbe mit Alpha 0.** Zu sehen sein soll nur der Strich.
Alpha 0 und nicht „kein Kasten": die Form trägt Fläche und Rand gemeinsam, und
ohne Fläche gäbe es nichts, was gerundet werden könnte.

### Was die Prüfung gelernt hat

**Abschnitt 7 in `hervorheben_dry.lua`, und zwei seiner vier Teile sind erst
beim Messen entstanden.**

7a liest die beiden Katalogvorgaben **am Quelltext**: der Katalog braucht eine
aufgebaute Oberfläche, die Vorgaben stehen aber als Text in der Datei — und
genau dort ist der Fehler entstanden. Mit Instrumentbeleg, dass wirklich beide
Einträge geschnitten wurden.

7b fährt die Felder durch `I.Stellen` und verlangt eine Form. **Dann fiel in der
Gegenprobe auf, dass „die Form ist da" auch zu erfüllen ist, indem `KastenForm`
immer eine baut** — dann trüge jeder scharfkantige Kasten im ganzen Addon einen
Rundrahmen, und 7b sähe es nicht. Die Kehrseite steht jetzt daneben: ein Kasten
ohne Radius und ohne Rand bekommt **keine** Form.

**7c war zuerst eine Behauptung, die immer wahr ist.** Er sollte belegen, dass
ein `rahmen` keine Form bekommt — aber `KastenForm` steht allein im
`kasten`-Zweig von `I.Stellen`, ein `rahmen` kommt dort nie vorbei. Die
Behauptung wäre also auch wahr geblieben, wenn jemand `KastenForm` kaputtmacht.
Die Gegenprobe hat es gezeigt: die Mutation blieb stumm. Das ist in dieser Runde
die vierte Behauptung dieser Art — die Lehre bleibt dieselbe und steht jetzt als
Satz im Lauf: **wer eine Behauptung aufstellt, muss sie auch zum Scheitern
bringen können.**

7d ist daraus geworden: ein Riegel am Quelltext, der verlangt, dass der
`rahmen`-Zweig **kein** `KastenForm` und **keine** Maske ruft und wirklich
`KantenStellen` legt. Wer das ändert, nimmt der Begründung im Katalog den Boden
weg — und bekommt hier einen Fehler, der ihn daran erinnert.

**Neun Gegenproben, drei stumme — alle drei im Skript benannt.** Der
Musterriegel hat vorab eine Zweideutigkeit gefangen: die Radiuszeile des
Randeintrags steht wörtlich auch im Eintrag „Hintergrund".

Die drei stummen: dass der Radius auf 0 gestellt wird (7a prüft, **dass** ein
`kastenRadius` dasteht, nicht welcher — die Zahl gehört dem Nutzer); dass die
Form die einfache Textur nicht wegräumt (zwei Flächen übereinander sind im Spiel
zu sehen, aber kein Lauf misst Deckkraft gegen Deckkraft an derselben Stelle);
und dass `I.Faerben` den Form-Zweig verliert (zu messen nur mit einer Farbprobe
am echten Rundrahmen, den die Stube nachbildet, aber nicht färbend prüft).

### Offen

- Der Eckradius des Knopfes und der `kastenRadius` eines Indikators bleiben
  zwei Zahlen. Wer den Knopf runder stellt, muss die Hervorhebung nachstellen.
  Das gilt für alle Kästen gleich und ist kein Sonderfall der Hervorhebung —
  ein „folgt dem Knopf"-Wert wäre eine Erweiterung für alle.

## 0.71.2 — Die Hervorhebung war im Designer unsichtbar

Gemeldet war: „der Slider Eckradius hat bei Hervorheben (fläche) keine
Wirkung". **Der Regler war in Ordnung — zu sehen war nur nichts davon.**

**`I.Vorschau` füllt mit `I.VorschauCharakter(rahmen)`, also mit `"player"` und
nie mit `nil`** (`Rahmen/Indikator.lua:1934`). Meine Sichtbarkeitsregel aus
0.71.0 lautete aber:

```lua
local an = (charakter == nil) or UnterDerMaus(teil)
```

In der Designer-Vorschau steht keine Maus auf dem Knopf, und ein Charakter ist
da — also **Deckkraft 0**. Die Hervorhebung war im Designer schlicht nicht
vorhanden, und mit ihr jede Einstellung daran: Farbe, Rand, Eckradius. Der
Nutzer hat am sichtbarsten Regler gemerkt, dass er ins Leere greift.

**Die Frage lautet jetzt „gibt es einen Knopf", nicht „gibt es einen
Charakter":**

```lua
local an = (teil.knopf == nil) or UnterDerMaus(teil)
```

`I.Stellen` setzt `teil.knopf` nur, wenn der Bezug eine `zustand`-Tabelle hat —
am echten Knopf also, und in der Vorschau nicht, wo der Bezug der
Vorschaurahmen ist. **Kein Knopf heißt: hier kann keine Maus stehen, also
zeigen.**

**Die Sorge von 0.71.0 trug nicht.** Sie stand als Begründung im Trockenlauf:
„kein Knopf darf nicht immer sichtbar heißen, sonst leuchtete jeder Rahmen
dauerhaft". `I.Stellen` läuft bei jedem Auffrischen **vor** `Fuellen`
(`Module/Indikatoren.lua:146` und `:295`), und am echten Knopf ist der Bezug
der Knopf — „kein Knopf" gibt es dort nicht. Abschnitt 4 misst das seit 0.71.0
mit zwei echten Knöpfen.

### Was die Prüfung gelernt hat

**Der Lauf war grün und hat eine Lage geprüft, die es nicht gibt.** Abschnitt 5
rief `I.Fuellen(teil, eintrag, nil, "gruppe")` von Hand und behauptete „in der
Vorschau sichtbar". Nur ruft die echte Vorschau nie mit `nil`. **Eine
nachgebaute Lage ist keine Messung** — wer den echten Einstieg hat, nimmt ihn.

Daraus Abschnitt 8: er fährt **`I.Vorschau`** und verlangt Deckkraft 1, dazu den
eingestellten Eckradius und dass er dem Regler **folgt** (ein Wert, der nur beim
ersten Stellen ankommt, sieht sonst genauso aus). Die beiden Behauptungen in
Abschnitt 5 sind umgedreht, und die alte Begründung steht dort jetzt als das,
was sie war: der Satz, der den Fehler gedeckt hat.

**Und der Instrumentbeleg zu Abschnitt 8 war zuerst selbst falsch gebaut.** Er
fragte `I.VorschauCharakter("gruppe") ~= nil` — die Funktion gibt aber immer
einen Charakter; gemessen werden muss der **Ruf** in `I.Vorschau`. Die
Gegenprobe hat es gezeigt: die Mutation „die Vorschau nimmt keinen Charakter
mehr" ging glatt durch. Jetzt ein Riegel am Quelltext, wie bei 7d.

**Sechs Gegenproben (`gegen87.py`), keine stumme.**

### Offen

- Dieselbe Regel steckt in jeder künftigen Quelle, die „nur unter bestimmten
  Umständen sichtbar" ist. Die Frage ist immer „gibt es einen Knopf", nie „gibt
  es einen Charakter" — und ein Abschnitt, der `I.Vorschau` fährt, gehört dazu.

## 0.72.0 — Einkürzen: lange Namen laufen nicht mehr über

Gemeldet war: „die Namen von NPC sind teilweise sehr lang und werden nicht
abgeschnitten hier sollt der Indikator ‚Namenstext' verbessert das eine
Einkürzung vorgenommen wird" — im Bild „Abgesandte des Kriegshymnenklans",
quer über den Nachbarknopf hinaus.

**Breite 0 hieß beim Text bisher „gar nicht bemessen", und ein FontString ohne
Breite wächst mit seinem Inhalt.** Darum lief der Name über. Mit dem neuen Haken
**Einkürzen** heißt 0 stattdessen „bis zum Knopfrand", und die Engine kürzt
selbst mit „…".

**Gekürzt wird über die Breite, nicht über den String.** `SetWordWrap(false)`
stand ohnehin schon da; was fehlte, war die Breite. Blizzard macht es am eigenen
Einheitenrahmen genauso: `wordwrap="false"` in `CompactUnitFrame.xml:31`, dazu
zwei Anker `LEFT` und `RIGHT` (`CompactUnitFrame.lua:2007-2008`), was dasselbe
bewirkt wie eine gesetzte Breite. Dass daraus drei Punkte werden und kein harter
Schnitt, belegt Blizzards eigenes `IsTruncated()` an denselben FontStrings.

**Zwei Anker gehen in Sana nicht** — der Designer rechnet mit genau einem
Ankerpunkt, und ein zweiter schlüge jedes `P.Punkt` danach aus (dieselbe
Überlegung wie beim Kasten in 0.28.0). Also eine **gerechnete** Breite:

- Text hängt links → Platz = Knopfbreite − Versatz
- Text hängt rechts → Platz = Knopfbreite + Versatz (der ist dort negativ)
- Text hängt mittig → Platz = Knopfbreite − 2 × Versatz, denn in der Mitte
  frisst der Versatz auf **beiden** Seiten

Mindestens 16 — weniger zeigt nicht einmal die drei Punkte.

**Der Name wird nicht angefasst.** Die Rechnung kennt nur Knopfbreite und
Versatz. Ein `string.sub` auf einem geheimen Namen wäre genau der Griff, den
`Kern/Werte` überall verhindert — und er zerschnitte obendrein UTF-8 mitten im
Zeichen.

**Eine eingetragene Breite gewinnt weiter.** Wer eine Zahl pflegt, meint sie
auch; der Haken ist für den Fall, dass man **keine** pflegen will. Und er geht
zurück: ein FontString behält seine Breite, und ein Teil aus dem Vorrat brächte
sonst die des vorigen Eintrags mit.

**Die Feldvorgabe ist aus** — ein Text, der bisher über den Knopf hinausragen
durfte, soll das nach einem Spielstart nicht plötzlich nicht mehr dürfen. Der
**Katalogeintrag „Namenstext" bringt den Haken trotzdem an mit**, weil ein Name
der Fall ist, für den er gebaut wurde. Das gilt für **neu angelegte**
Namenstexte; ein Indikator, der schon in einer Vorlage steht, behält seinen
Stand. Eine Wanderung, die bestehende Einstellungen umstellt, wäre ein Eingriff
in die Arbeit des Nutzers.

### Was die Prüfung gelernt hat

`Pruefung/einkuerzen_dry.lua`, sechs Abschnitte. Die schärfste Behauptung ist
Abschnitt 4: **`SetWordWrap(false)` bleibt gesetzt.** Ein FontString mit Breite
**und** Umbruch kürzt nicht — er bricht in die zweite Zeile um, und dann ist der
Name nicht abgeschnitten, sondern zweizeilig.

**Zwölf Gegenproben (`gegen88.py`), am Ende keine stumme — zwei Befunde
unterwegs.**

Die erste stumme war eine **echte Lücke**: „das Feld fällt aus `V.FELDER`" fing
allein `designer_dry`, und der Lauf des Hakens sah nichts. `V.Setzen` prüft gegen
`V.FELDER` und weist alles ab, was dort nicht steht — ein Feld, das nur in der
Vorgabetabelle hängt, ist im Designer tot. Abschnitt 1 setzt den Haken jetzt über
`V.Setzen` und liest ihn zurück.

Die zweite war eine **wirkungslose Mutation**: „die eigene Breite verliert"
tauschte die beiden Zweige, blieb aber folgenlos, weil `platz` bei gesetzter
Breite ohnehin `nil` ist. Die eigene Breite ist **doppelt** gesichert — durch die
Bedingung beim Rechnen und durch die Reihenfolge der Zweige. Die Mutation trifft
jetzt beides; stumm war nicht die Prüfung, sondern der Griff.

### Offen

- Der Haken gilt für jede Art `text`, nicht nur für den Namen. Das ist Absicht:
  ein Statustext oder ein eigener Text kann genauso zu lang sein.
- Ob am Ende wirklich „…" steht und nicht hart geschnitten wird, entscheidet die
  Engine. Die Attrappe bildet FontStrings nach, aber nicht ihren Textumbruch —
  geprüft ist, dass Breite und `SetWordWrap(false)` gesetzt sind, belegt ist der
  Rest durch Blizzards eigenen Einheitenrahmen.

## 0.72.1 — Die Dispel-Texturen erschienen nicht

Gemeldet war: „die Dispel Texturen funktionieren nicht, weder Symbol noch
overlay, nichts erscheint im echten Kampf — das Thema haben wir im Vorgänger
auch gelöst und kann von dort übernommen werden."

**Zwei Fehler, und der erste erklärt, warum es keine Fehlermeldung gab.**

### Die Form der Bildkarte

`D.Karte` schickte je Art `{asset = pfad, useAtlasSize = false, texCoords =
{0,1,0,1}}`. Beide Zusatzfelder waren **wirkungslos** — kein Atlas, also hat
„Atlasgröße übernehmen" ohnehin keinen Sinn, und 0/1/0/1 ist genau der volle
Bereich. Wirkungslos, aber nicht folgenlos.

Die Technik kommt aus dem **eigenen Vorgänger**, der sich das Ergebnis als
Kommentar hinter `SymbolKarte()` geschrieben hat
(dort, die Form dort belegt an BetterBlizzFrames,
`forever/modules/auras.lua`, `UniformDispelMap`):

- geschlüsselt nach den **Namen** der Entfernarten
- jeder Wert eine **Tabelle `{asset = …}`**, keine nackte Zeichenkette
- „Nach den Zahlenwerten der Aufzählung geschlüsselt oder mit nackten Pfaden
  wird die Karte **angenommen, zeichnet aber nichts**."

Der letzte Satz ist der, auf den es ankommt: **eine Karte in falscher Form wirft
nicht, sie schweigt.** Darum half kein `pcall`, darum stand die Anzeige leer da,
und darum war der Fehler so schwer zu fassen. Sanas Namen und das `asset`-Feld
stimmten längst — die zwei Zusatzfelder waren der ganze Unterschied zwischen der
belegten Form und einer, die nur so aussieht. Im Vorbild gab es davon
nichts.

Die Flutkarte trägt ihre `texCoords` jetzt **nur noch, wenn sie etwas tun**: die
Höhe sitzt in `top`, und steht sie auf der Vorgabe 0, ist das Rechteck der volle
Bereich und das Feld reiner Ballast. Der häufigste Fall geht damit über die
schmale Form.

### Der ungeschützte Ruf

`ak:AddDispelTypeTexture(rand, optionen)` stand **roh** da — ohne `W.Gelingt`,
ohne `pcall`. Der Ruf läuft mitten in `initializeFrame`, also in **Blizzards**
Code. Wirft er, bricht der Aurenknopf unfertig ab: kein Symbol, kein Rand, keine
Flut. Genau das beschreibt „nichts erscheint". Ein geworfener Ruf meldet sich
dabei nicht an der schuldigen Stelle, sondern als leere Anzeige.

Der Vorgänger sichert **jeden** dieser Rufe mit `pcall` (ebd.:915, 987, 2169) und
merkt sich das Ergebnis für seine Diagnose. Sana tut jetzt beides, und räumt
vorher mit `ClearDispelTypeTextures` — Blizzard gibt Aurenknöpfe aus einem
Vorrat wieder aus, ohne Räumen sammeln sich die Anmeldungen am selben Knopf.

Dazu der Rückfall, wenn `E.CustomAsset` auf einem Client fehlt. **Aber auf
`Border` und nicht auf `Icon`**, und das ist der Unterschied zwischen der
Technik und der Datei: der Vorgänger zeichnet dort ein **Zeichen**, und für ein
Zeichen ist `Icon` der nächste Verwandte. Sanas Textur ist ein **Rand** — sie
hängt einen Bildpunkt außerhalb des Aurenknopfes. Ein Zeichen statt eines Randes
wäre ein anderes Bild, nicht derselbe Indikator in bescheidener Form. Die
Prüfung hat genau das gemeldet, als hier erst `Icon` stand.

`/sana dispel` zeigt jetzt, was beim letzten Knopfbau ankam — und sagt dazu, dass
„angenommen" nur heißt, dass der Ruf durchging, nicht dass gezeichnet wird.

### Was die Prüfung gelernt hat

**Abschnitt 9 ist der Riegel gegen die Regression:** kein roher
`AddDispelTypeTexture` im ausgelieferten Code. Er hat beim ersten Lauf sofort
eine **zweite** Stelle gemeldet, die ich übersehen hatte — und die war ein
Fehlalarm: der Kopfkommentar von `Module/Dispelbilder.lua` zeigt die
Schnittstelle als Beispiel. Der Riegel schneidet Blockkommentare jetzt weg.
Abschnitt 10 verlangt, dass **vor** dem Hinzufügen geräumt wird.

Die Behauptungen über `useAtlasSize` und `texCoords` sind **umgedreht**, nicht
gelöscht: die Frage dahinter — „hat die Karte die Form, die Blizzard zeichnet?"
— ist dieselbe geblieben, die Antwort war falsch. Die alte Begründung kam aus der
Doku („Nilable = false, Default = false") und war nicht verkehrt; sie war nur
kein Grund, das Feld **mitzuschicken**.

**Neun Gegenproben (`gegen89.py`), eine stumme — im Skript benannt.**

### Offen

- `D.Kurve()` gibt weiterhin `nil`, und das bleibt richtig: eine gesetzte
  `customDispelColorCurve` **überschreibt** die Farbkarte vollständig
  (`Blizzard_CustomAuraButton.lua:489-498`), und die Artkennungen als
  Stützstellen stehen in keinem der beiden Quellbäume. Der Vorgänger setzt eine
  Kurve; Sana rät die Stützstellen nicht.
- Ob am Ende wirklich gezeichnet wird, entscheidet der Client. Die Prüfung
  belegt die Form und die Absicherung; den Rest zeigt `/sana dispel` im Spiel.

## 0.72.2 — Die Dispel-Textur gehört in einen Träger

„klappt immer noch nicht … wie gesagt, im Vorgänger funktioniert alles."

0.72.1 hat zwei echte Fehler behoben (die Kartenform und den ungeschützten
Ruf) — nur war keiner davon **der** Fehler. Statt weiter an Sana zu schrauben,
war der Vorgänger im Ganzen durchzugehen, und dort steht die Abweichung, die ich
zweimal überlesen habe:

> Zeichen auf OVERLAY in einem eigenen Träger, der bei Alpha 0 startet und erst
> nach angenommener Bindung auf 1 geht. Genau der Aufbau, den DandersFrames für
> sein „badge" nutzt (`Features/Dispel.lua`).

**Sana hängte die Textur direkt an den Aurenknopf** (`ak:CreateTexture`), der
Vorgänger hängt sie in einen **eigenen Frame**, der Kind des Aurenknopfes ist.
Rand und Flut haben jetzt beide einen
solchen Träger.

Die **Punkte** zeigen weiter auf den Knopf beziehungsweise auf die
Charakterfläche — eine Textur zeichnet dort, wo ihre Punkte hinzeigen, nicht wo
ihr Elternteil liegt. Lage und Maße bleiben also, wie sie waren. Und
`ValidateInboundScriptObject` ist weiter zufrieden: sie prüft
`RegionUtil.IsDescendantOf`, und ein Kind des Trägers ist ein Nachkomme des
Knopfes. Im Vorbild gab es nichts davon.

**Alpha 0 bis die Bindung steht:** Nimmt `AddDispelTypeTexture` die Textur nicht
an, bleibt der Träger unsichtbar, statt eine ungefärbte Fläche stehenzulassen —
schlimmer als nichts.

### Und ein Zähler, damit die nächste Suche nicht wieder rät

`/sana dispel` sagt jetzt als **erstes**, wie viele Aurenknöpfe Blizzard
überhaupt gebaut hat. Steht da eine 0, liegt es **nicht** an der Textur, sondern
am Filter, am Behälter oder an der Einheit — und jede Arbeit an der Bildkarte
wäre vergeblich. Diese Zahl fehlte, und ohne sie waren die letzten beiden
Anläufe Stochern.

Der Zähler steht **vor** dem ersten Ausstieg in `AusstattenJe`: ein Knopf, den
Sana selbst verwirft, ist trotzdem einer, den Blizzard gebaut hat. Zwei Zahlen
also; klaffen sie auseinander, liegt es an Sana.

### Was die Prüfung gelernt hat

Zwei Behauptungen sind beim ersten Lauf **sofort rot geworden**, und beide zu
Recht:

- Abschnitt 13 stand zuerst in `dispel_dry` — dort lädt aber nur eine Teilliste
  ohne `Rahmen/Gruppe`, und `G.Aufbauen()` baut nichts. Er steht jetzt in
  `dispelprobe_dry`, wo echte Knöpfe entstehen.
- Die erste Fassung verlangte, dass der Zähler bei **jedem** Aufbau wächst.
  `initializeFrame` läuft aber nur für **neue** Knöpfe — wiederverwendete
  bekommen es nicht, und das steht so im Kommentar zu `AusstattenJe`.
- Und Abschnitt 11 zählte erst die Träger am Aurenknopf: da hängt ein dritter
  Frame (die Stapelzahl), den die Zahl mitgezählt hat. Jetzt namentlich.

### Offen

- Ob es jetzt wirklich zeichnet, entscheidet der Client. Was Sana belegen kann
  — Form der Karte, Absicherung, Träger, Artnamen — ist belegt; den Rest zeigt
  `/sana dispel` im Spiel, und zwar mit der Knopfzahl als erster Zeile.

## 0.72.3 — Ein echter Fehler aus BugSack, und was BugSack über die Dispels sagt

„du kannst auch selber in BugSack nachlesen."

Konnte ich — `_forever_\WTF\...\SavedVariables\!BugGrabber.lua` liegt im
verbundenen Ordner. **Das hätte ich von selbst tun sollen, statt dreimal eine
Ursache zu vermuten.**

### Was dort steht

**Zum Aurenweg: nichts.** Kein `AddDispelTypeTexture`, kein `AuraContainer`,
kein `initializeFrame`, kein Eintrag aus `Module/Auren.lua`. Das ist eine
Aussage, keine Lücke: **Sana wirft auf dem Dispel-Weg nicht.** Der Code läuft
durch, es wird nur nichts gezeichnet. Die Suche gehört damit nicht mehr zu
Abstürzen, sondern zur Frage, ob überhaupt Aurenknöpfe ankommen — und genau
dafür steht seit 0.72.2 die Knopfzahl im Bericht.

**Dafür ein anderer, echter Fehler, aus der laufenden Sitzung (103):**

```
Module/Ressourcenbalken.lua: attempt to index local 'k' (a nil value)
```

`LeisteNeu` lief **vorwärts** über `spielerKnoepfe` und entfernte dabei aus
derselben Liste. `#liste` wird genau **einmal** ausgewertet, im Schleifenkopf —
nach dem ersten `table.remove` ist die Liste kürzer als die Grenze, und der
letzte Griff holt `nil`. Dazu übersprang die Schleife jeden zweiten Knopf, weil
der nachrückende denselben Platz bekommt.

Jetzt rückwärts: dann ändert ein Entfernen nur Plätze, die schon abgearbeitet
sind. Der Fehler stand seit 0.53.0 da und brauchte genau einen Rosterwechsel mit
einem Knopf, der den Charakter gewechselt hat.

### Und die beiden Berichte unter einem Befehl

`/sana dispel` zeigte nur die Dispelprobe — die Knopfzahl stand unter
`/sana auren`. Wer bei leerer Anzeige `dispel` tippt, bekam die halbe Antwort
und keinen Hinweis auf die andere Hälfte. `/sana dispel` hängt die
entscheidenden Zeilen jetzt an.

### Was die Prüfung gelernt hat

**Die Behauptung zum Rosterwechsel ist dreimal grün geblieben, bevor sie gegriffen
hat** — und jedes Mal aus einem anderen Grund:

1. Der Weg über das Modul füllte die Liste nie: in `spielerKnoepfe` kommt nur,
   wer eine Klassenressourcenleiste hat, und der Priester dieser Welt hat keine.
2. Der Instrumentbeleg fragte das Falsche — „es gibt Knöpfe" statt „die **Liste**
   hat drei Einträge".
3. Und dann hieß das Modul `S.module.ressourcen`, nicht `ressourcenbalken`:
   `R` war `nil`, der ganze Block lief **nie**, und der Lauf meldete „alles gut".

Der dritte Fall ist der, der in dieser Runde am häufigsten auftrat. Die Griffe
stehen jetzt **einzeln als Behauptung** da statt als stille Bedingung: wer nicht
findet, was er prüfen will, meldet das, statt zu schweigen. Und
`M.spielerKnoepfe` ist öffentlich — die Liste herauszugeben ist das kleinere
Übel gegenüber einer Behauptung, die nie an ihren Fall kommt.

Die fertige Behauptung reproduziert den BugSack-Eintrag wörtlich: „attempt to
index local 'k' (a nil value)".

### Offen

- Die Dispel-Anzeige selbst ist damit **nicht** erklärt. Was BugSack sagt, ist:
  es stürzt nichts ab. Der nächste Schritt ist die Knopfzahl aus
  `/sana dispel` — kommt dort 0, liegt es am Filter oder am Behälter; kommt dort
  eine Zahl, am Zeichnen, und dann wäre der Weg des Vorgängers mit `PreserveAsset` zu
  gehen (eine feste Grafik, die Blizzard nur einfärbt).
- Ältere Einträge aus Sitzung 93/95 (`Indikator.lua:42`, `Indikator.lua:1270`)
  stammen aus früheren Fassungen und sind in der laufenden Sitzung nicht mehr
  aufgetreten.

## 0.72.4 — Der Kartenpfad darf keine Dateiendung tragen

**Das war der Fehler**, gefunden durch die Messung im Spiel, die seit 0.72.2 im
Bericht steht:

```
Behälter möglich: true        Auren gerade geheim: true
Aurenknöpfe gebaut: 147  (zuletzt: aurenentfernbar)
letzter Rand: angenommen      letzte Flut: angenommen
Bildkarte: 6 Arten, Form nur asset, wie belegt
```

Knöpfe kommen an, die Anmeldung geht durch, die Kartenform stimmt — und trotzdem
war nichts zu sehen. Damit war klar: es liegt am **Zeichnen**, und der
Unterschied musste im Vorgänger stehen.

Er steht dort an einer einzigen Stelle.
Auf der Platte liegt
`Media/Debuffs/Magic.tga`, im Code steht:

```lua
local DEBUFF_PFAD = "Interface\\AddOns\\<Addon>\\Media\\Debuffs\\"
karte[n] = { asset = DEBUFF_PFAD .. n }
```

Also `…\Debuffs\Magic` — **ohne `.tga`**. Sana schickte
`…\Dispel\Magic32.tga` **mit** Endung.

**`SetTexture` nimmt beide Schreibweisen, der `asset`-Wert einer Bildkarte
nicht.** Blizzard löst ihn erst als Atlasnamen auf, dann als Dateipfad — und ein
Pfad mit Endung fällt durch beide Raster. Er wird angenommen und zeichnet
nichts: genau das Verhalten, das der Vorgänger für falsch geformte Karten beschreibt,
nur diesmal nicht wegen der Form, sondern wegen des Werts darin.

`D.KartenPfad` schneidet die Endung jetzt ab — für die Artgrafiken **und** für
die Flut. `D.Datei` gibt weiter den vollen Namen: wer eine Textur **selbst**
setzt (die Dispelprobe tut das), braucht ihn so. Im Vorbild gab es von
alldem nichts.

### Was die Prüfung gelernt hat

Vier Abschnitte mussten nachziehen, und einer davon zeigt die eigentliche
Trennlinie: **„Karte" und „Textur direkt" sind zwei verschiedene Dinge.** Mein
erster Durchgang hat alle `D.FlutDatei`-Vergleiche über einen Kamm geschoren und
damit Abschnitt 10 in `dispelprobe_dry` rot gemacht — der prüft eine Textur, die
die Probe selbst setzt, und dort ist die Endung richtig. Die Zeile steht jetzt
mit genau dieser Begründung da.

Dazu ein neuer Riegel in Abschnitt 3: **der Kartenpfad trägt kein `.tga`.** Ohne
ihn wäre alles auch grün, wenn die Endung zurückkäme — und sie war der Fehler.

### Offen

- Ob die Grafiken jetzt im Kampf erscheinen, zeigt der nächste Pull. Was belegt
  ist: der Pfad hat dieselbe Form wie der, der im Vorgänger nachweislich zeichnet.
- Die Flut nutzt denselben Weg und war damit aus demselben Grund stumm.

## 0.72.5 — Der Bericht sagt jetzt, welche Fassung ihn geschrieben hat

Zweimal stand derselbe Bericht da — gleiche Knopfzahl, gleiche Zeilen — und es
war **nicht zu unterscheiden, ob die Korrektur nicht wirkt oder nur nicht
geladen ist**. Ein Bericht, der das offenlässt, kostet eine ganze Runde.

Darum zwei Zeilen mehr:

- **Die Fassung** steht als erstes (`Sana 0.72.5   Rahmen: gruppe`).
- **Der Kartenpfad im Klartext**, und zwar der erste, den die Karte wirklich
  trägt — mit der Bewertung dahinter: `(ohne Endung, richtig)` oder
  `<- MIT ENDUNG, das zeichnet nicht`.

Damit beantwortet ein Blick, was bisher zwei Runden gebraucht hat.

### Was gemessen wurde

Zum Stand vor dieser Fassung, alles am Gerät geprüft, nichts vermutet:

- **0.72.4 liegt im Spielordner**, mit `KartenPfad` und dem `gsub`, das die
  Endung abschneidet.
- **BugSack, Sitzung 105: kein einziger Sana-Eintrag.** Nur `WIM` und dessen
  Taint-Meldungen zu `GetAuraDataByIndex`. Sana wirft nicht.
- **Die TGA-Dateien sind formatgleich mit denen des Vorgängers**: Typ 2
  (unkomprimiert), 32 bit, `desc = 0x08`, Kantenlängen als Zweierpotenz. Der
  einzige Unterschied ist die Größe (32×32 gegen 64×64) und die Zahl im
  Dateinamen. Am Format liegt es nicht.

### Zur Hausregel

Der Riegel „harter Name außerhalb von `Kennung.lua`" hat sofort angeschlagen,
als die neue Zeile `"Sana "` wörtlich enthielt. Sie geht jetzt über `S.NAME` —
beide Stellen, auch das Suchmuster in `Sana.lua`.

### Offen

- Falls die Dispelgrafiken weiter fehlen und der Bericht `0.72.5` sowie
  `(ohne Endung, richtig)` zeigt, ist der Pfad nicht die Ursache. Dann bleibt
  der Weg des Vorgängers mit `PreserveAsset`: **eine** feste Grafik, die Blizzard
  nach Entfernart einfärbt, statt sechs eigener Bilder. Der Vorgänger hält beide
  Wege vor und schaltet zur Laufzeit um — „ein gespeicherter Schalter auf einen
  stummen Weg würde die Anzeige über jedes Neuladen hinweg abwürgen".

## 0.73.0 — Ein zweiter Dispelweg: eigene Fläche, Blizzard färbt

**„der Testmodus funktioniert ja…"** — dieser Satz hat die Suche entschieden.

- `Module/Dispelprobe` setzt seine Texturen **selbst** (`SetTexture`, voller
  Pfad) — und sie sind zu sehen.
- Der echte Weg reicht Blizzard eine `customDispelAssetMap` — und da ist nichts
  zu sehen.

**Dieselben Dateien, dieselben Pfade.** Am Gerät nachgemessen:
`Interface\AddOns\Sana\Media\Dispel\Magic32` findet `Magic32.tga`, Ordnername
und Schreibweise stimmen, und die TGA sind formatgleich mit denen des Vorgängers
(Typ 2, 32 bit, `desc 0x08`, Zweierpotenz). BugSack zeigt keinen einzigen
Sana-Eintrag. Es liegt also **an der Karte**, nicht an Grafik, Pfad oder Code
drumherum.

### Der zweite Weg

Der Vorgänger hält dafür `PreserveAsset` vor (dort,
sein Stil „rhombus"): **eigene Textur setzen, Blizzard färbt sie nach Entfernart
ein.** Damit fällt die Karte weg — und mit ihr das, was nicht zeichnet. Im
Vorbild gab es davon nichts.

Sana setzt dann `Media/Dispel/Flaeche.tga` und lässt färben. **Eine Form, sechs
Farben** — mehr ist nicht zu haben: die Entfernart ist ein Geheimwert, Sana kann
sie nicht lesen und also auch nicht die passende Gestalt wählen. Für einen
**Rand** ist die Farbe ohnehin das Richtige; er soll die Art tragen, nicht eine
Gestalt.

**Umschaltbar nur zur Laufzeit**, und das ist wörtlich vom Vorgänger übernommen
(ebd.:764-767): „ein gespeicherter Schalter auf einen stummen Weg würde die
Anzeige über jedes Neuladen hinweg abwürgen; so setzt ein Neuladen ihn
garantiert zurück." Darum steht der Stil an `M.dispelStil` und **nicht** in
`SanaDB`.

```
/sana dispel stil
```

schaltet um und baut die Aurenknöpfe neu auf. `/sana dispel` zeigt den Stand.

### Was die Prüfung gelernt hat

Abschnitt 12 prüft den **Aufbau**, und die Grenze steht als Satz daneben: ob
Blizzard am Ende zeichnet, bildet die Stube nicht nach. Prüfbar ist, dass der
zweite Weg eine eigene Textur setzt und die Karte dann **nicht mehr**
mitschickt — wären beide gesetzt, wüsste niemand mehr, welcher gilt. Genau das
fängt der Riegel: die Mutation, die die Bildkarte aus dem `else`-Zweig holt,
wird rot.

**Und ein Fehler, den ich selbst gemacht habe:** Beim Verschieben eines
missratenen Prüfabschnitts habe ich zu viel weggeschnitten und einen
funktionierenden Abschnitt in `dispelprobe_dry.lua` zerstört. Aufgefallen ist es
sofort — die Datei war syntaktisch kaputt —, und wiederhergestellt wurde sie aus
`sana-0.72.5-voll.tgz`. **Dafür sind die Vollpakete da.**

### Offen

- Wenn `/sana dispel stil` die Grafiken erscheinen lässt, ist die Sache geklärt
  und der Stil wird zur Vorgabe. Dann ist auch zu überlegen, ob die sechs
  Artsymbole überhaupt noch einen Weg haben — über eine Bildkarte offenbar
  nicht.
- Bleibt es auch umgeschaltet leer, liegt es weder an der Karte noch am Pfad,
  und die nächste Frage wäre der Behälter selbst.

## 0.73.1 — Der Dispel-Platz sucht jetzt Schwächungszauber

**Der Filter war es, nicht die Grafik.** Der Platz „entfernbar" fragte Blizzard
mit dem nackten Wort `RAID_PLAYER_DISPELLABLE`. Das Wort ist aber keine
Aurenart, sondern ein **Zusatz** zu `HELPFUL` oder `HARMFUL`:

> „With HELPFUL, auras someone in the player's raid can purge or steal. With
> HARMFUL, auras someone in the player's raid can dispel."
> (warcraft.wiki.gg, `C_UnitAuras.GetUnitAuraInstanceIDs` — die Funktion, mit
> der der Behälter sucht, `Blizzard_AuraContainerSources.lua:38`)

Ohne Art findet der Platz keinen Schwächungszauber. Das passt auf jede
Messung der letzten Fassungen: Knöpfe gebaut, Rand *angenommen*, Flut
*angenommen*, kein Fehler in BugSack — und trotzdem „weder Symbol noch overlay,
nichts". Es lag nie eine Aura auf dem Knopf, also hatte Blizzard nichts zu
färben und nichts zu zeigen. Und es erklärt, warum **beide** Wege stumm waren,
die Bildkarte und die Flut: sie hängen am selben Platz. Der Testmodus war
davon nicht betroffen, weil er gar keine Aura sucht.

Jetzt steht dort `HARMFUL|RAID_PLAYER_DISPELLABLE`.

### Woran es belegt ist

Niemand, dessen Anzeige läuft, schreibt das Wort allein:

| | Filter |
|---|---|
| Blizzard, Gruppenrahmen | `Harmful` + `Raid` (`PartyMemberFrame.lua:143`, `Blizzard_PrivateAurasUI.lua:484`) |
| eigener Vorgänger | `HARMFUL|RAID` (dort; im Vorbild gab es davon nichts) |
| BetterBlizzFrames | hängt es an `HARMFUL` (`forever/modules/auras.lua:1371-1375`) |
| BetterNamePlates | `HELPFUL|RAID_PLAYER_DISPELLABLE` (`AuraDisplay.lua:19`) |

Im ganzen Forever-Quellbaum (1.60.1, 70009) kommt `RaidPlayerDispellable`
außer in seiner Definition nicht vor — abzuschauen war es bei Blizzard also
nicht, und genau deshalb ist es durchgerutscht.

**Der Hinweis lag schon im Skill.** Beim Nachrechnen von Blizzards
Bearbeitungsmodus-Attrappe stand: aus `RAID_PLAYER_DISPELLABLE` liest sie
`wantsHarmful = false`. Das wurde als Schwäche der Attrappe abgelegt statt als
Frage an den eigenen Filter.

### Was 0.73.0 damit ist

Die Diagnose „es liegt an der Karte" war **falsch**. Die Karte hat Blizzards
Form (`{asset = pfad}`, nach Namen geschlüsselt,
`Blizzard_CustomAuraButton.lua:484-517`) und dürfte jetzt zeichnen. Der zweite
Weg (`/sana dispel stil`, eine Fläche, Blizzard färbt) bleibt stehen, bis im
Spiel gesehen ist, dass die sechs Artsymbole erscheinen; dann wird entschieden,
ob er bleibt.

### Prüfung

`voll_dry`, Abschnitt 4: jeder Filtertext nennt seine Art, gemessen am ganzen
Wort; der von „entfernbar" nennt dazu weiter `RAID_PLAYER_DISPELLABLE`. Zwei
Gegenproben, beide rot: der alte Wert zurück, und `HARMFUL` allein.

### Was nur im Spiel messbar ist

- **Ob jetzt gezeichnet wird.** Die Stube bildet Blizzards Aurensuche nicht
  nach; belegt ist die Ursache an Doku und an vier laufenden Vorbildern, gesehen
  hat es noch niemand. Dass der Filter ohne Art wirklich leer sucht, steht in
  keinem Lua-Quelltext — das entscheidet die Maschine.
- **Welche Arten erscheinen.** Die Filterkarte verlangt zusätzlich
  `processedAuraType == Dispel`, und das setzt Blizzard nur für Auren, die der
  **Spieler selbst** entfernen kann (`AuraUtil.ProcessAura`, `aura.isRaid`). Auf
  einem Charakter ohne Entfernzauber bleibt der Platz also zu Recht leer.

### Offene Schuld

- Der Filtertext eines **Platzes** wird beim Anwenden nicht nachgezogen (nur
  der einer Gruppe, `SetAuraGroupFilterString`). Heute folgenlos, weil er an
  keiner Einstellung hängt.

## 0.74.0 — Der Statustext kennt vier Zustände mehr

Verlangt: „ich finde es gut wenn das alles vom Indikator Statustext angezeigt
werden kann". Bisher zeigte er Offline, Geist und Tot.

| Text | Abfrage | Ereignis |
|---|---|---|
| **Belebung** | `UnitHasIncomingResurrection` | `INCOMING_RESURRECT_CHANGED` |
| **Beschwörung** / **Angenommen** / **Abgelehnt** | `C_IncomingSummon.IncomingSummonStatus` | `INCOMING_SUMMON_CHANGED` |
| **Andere Gruppe** | `UnitInOtherParty` | `UNIT_OTHER_PARTY_CHANGED` |
| **AFK** | `UnitIsAFK` | `PLAYER_FLAGS_CHANGED` |

**Die Rangfolge:** Offline, Geist, Tot — wer tot ist und gerade wiederbelebt
wird, zeigt „Belebung" statt „Tot". Danach Beschwörung, andere Gruppe, AFK; die
leichten kommen nur, wenn kein schwerer gilt.

### Woran es belegt ist

Alle Abfragen und Ereignisse stehen in Blizzards Doku des Forever-Quellbaums
(1.60.1, `UnitDocumentation.lua`, `IncomingSummonDocumentation.lua`), und drei
der vier zeigt Blizzards eigener Schlachtzugsrahmen in der Knopfmitte
(`CompactUnitFrame.lua:1462-1488`) — von dort sind die Aufrufe abgeschaut. Im
Vorbild und im Vorgänger steht dieselbe Sache anders (ein eigener Statustext mit
Zeitgeber); übernommen ist davon nichts.

- `UnitHasIncomingResurrection` steht in **keiner** Dokudatei, Blizzard ruft sie
  aber selbst (ebd.:1474).
- `UnitIsAFK` trägt `SecretInChatMessagingLockdown`: in Dungeon, Schlachtzug,
  Mythisch+ und PvP-Match ist die Antwort **geheim**. Dann schweigt die Anzeige.
- Die Zahlen von `Enum.SummonStatus` werden nachgeschlagen, nicht
  hingeschrieben.

### Symbol, Fläche und Rahmen bleiben, wie sie waren

Dieselbe Quelle lässt sich auch als Symbol, Kasten oder Rahmen legen. Die
zeigen weiter **nur die schweren** Zustände (Offline, Geist, Tot, Belebung): ein
Totenkopf auf jemandem, der nur AFK ist, wäre eine andere Anzeige als die
gelegte.

### Prüfung

`zustand_dry`, Abschnitt 5: jedes der vier neuen Ereignisse kommt an, die
Rangfolge in beiden Richtungen, geheimes AFK, fehlende Aufzählung, die Fläche
bei leichtem und schwerem Zustand. Die API steht im Lauf, nicht in der Stube.
`gegen90.py`: 15 Gegenproben rot, Nullmutation grün.

### Was nur im Spiel messbar ist

- **Ob die vier Ereignisse auf Forever wirklich feuern** und ob
  `UnitHasIncomingResurrection` dort tut, was der Name sagt. `/sana zustand`
  zeigt, ob die Funktionen da sind.
- **Ob „Andere Gruppe" und „Beschwörung" auf einem schmalen Schlachtzugsknopf
  Platz haben.** Das Beispiel im Designer ist weiter „Offline" und damit kürzer
  als das längste Wort.
- Ob `UnitIsAFK` in der offenen Welt lesbar ist, wie die Doku sagt.

### Offene Schuld

- **Trinken fehlt noch.** Die Namen sind gemessen (`430` „Trinken", `167152`
  „Erfrischung"; `23698` heißt „Alteracquellwasser" und ist ein einzelnes
  Getränk). Offen ist der Leseweg: `C_UnitAuras.GetAuraDataBySpellName` trägt
  `RequiresNonSecretAura`, liefert also nur für Auren, die Blizzard als nicht
  geheim führt. Das wird erst im Spiel gemessen, dann gebaut.
- Phase, Fahrzeug, „außer Sicht" sind lesbar und nicht gebaut — nicht verlangt.

## 0.74.1 — Der Statustext zeigt „Trinkt"

Gemeldet: „beim Trinken bleibt der Status leer" — das war die offene Schuld aus
0.74.0. Die Messung dazu kam mit: `GetAuraDataBySpellName("player", "Trinken",
"HELPFUL")` gibt außerhalb des Kampfes die Aura zurück.

Trinken ist kein Zustand der Einheit, sondern ein **Buff**. Erkannt wird er am
**Namen**, und das ist die Technik des Vorbilds (`Defaults/
Indicator_DefaultSpells.lua`, `I.IsDrinking`): jede Getränkestufe hat einen
eigenen Zauber, aber fast alle heißen gleich. Neu gebaut, nicht übernommen —
Das Vorbild geht alle Buffs durch und vergleicht, Sana fragt gezielt nach dem Namen.

### Im Spiel gemessen (Forever, 11.11.2026)

| | |
|---|---|
| `C_Spell.GetSpellName(430)` | „Trinken" |
| `C_Spell.GetSpellName(167152)` | „Erfrischung" |
| `C_Spell.GetSpellName(23698)` | „Alteracquellwasser" — ein einzelnes Getränk, **nicht** aufgenommen |
| `GetAuraDataBySpellName("player","Trinken","HELPFUL")` | die Aura, `spellId = 432` — eine andere Stufe unter demselben Namen |
| `C_Secrets.GetSpellAuraSecrecy(430)` | 2 = `ContextuallySecret` |

Die Namen holt der Client aus den zwei Kennungen; sie stimmen damit in jeder
Sprache. Rangfolge: „Trinkt" kommt als Letztes, nach AFK.

### Im Kampf schweigt es

Die Abfrage trägt `RequiresNonSecretAura`: „This does not raise a blocked action
error - instead, protected APIs will return no values"
(`SecretPredicatesDocumentation.lua:28-31`). Darum steht keine Kampfwache davor.
`UNIT_AURA` ist neu angemeldet; im Kampf ist dessen Nutzlast geheim, und der
Lauscher steigt vor dem ersten Vergleich aus.

### Prüfung

`zustand_dry` 5h: ohne Namen vom Client wird nicht gefragt, der Name wird
nachgeholt, beide Namen zählen, AFK geht vor, eine geheime Antwort ist keine,
ohne Buff wieder leer. Die Stube kennt dafür jetzt geheime **Tabellen**
(`welt.geheimtabellen`) — mit `"GEHEIM"` wäre `W.Lesbar` nie gefragt worden.
`gegen90.py`: 23 Gegenproben rot, Nullmutation grün. Die Nullmutation hat dabei
einen Fehler im Skript selbst gefangen (falscher `SANA`-Pfad, jeder Lauf warf).

### Was nur im Spiel messbar ist

- **Ob die Abfrage auch für Gruppenmitglieder antwortet.** Gemessen ist nur
  `player`.
- **Ob der Text beim Kampfbeginn verschwindet.** `UNIT_AURA` kommt dann geheim
  an; der Text wird erst mit dem nächsten lesbaren Ereignis der Einheit
  (`UNIT_FLAGS`, `UNIT_HEALTH`) neu gefragt.
- Welche Getränke auf Forever einen eigenen Buffnamen tragen wie das
  Alteracquellwasser. `/sana zustand` nennt die Namen, nach denen gesucht wird.

## 0.75.0 — Eine zehnte Quelle: „Erholt"

Verlangt: „was noch fehlt ist ein Indikator für den Status erholt wenn man in
einem Gasthaus oder Stadt ist". Gewählt: als **eigene Quelle**, mit Blizzards
**animiertem Zzz** als Symbol.

Im Designer steht die Quelle „Erholt (Gasthaus, Stadt)" und im Katalog das
„Erholt-Symbol". Legen lässt sie sich als Symbol, Text, Kasten oder Rahmen.

### Nur am eigenen Charakter

`IsResting()` nimmt **keine Einheit** (`PlayerScriptDocumentation.lua`): das
Spiel gibt den Zustand nur für den Spieler selbst her. Auf jedem anderen Knopf
bleibt die Quelle leer — ein Gruppenmitglied als „erholt" zu zeigen, weil *ich*
im Gasthaus stehe, wäre gelogen. Gefragt wird mit `UnitIsUnit(…, "player")`;
ist die Antwort geheim, schweigt die Anzeige. Ereignis: `PLAYER_UPDATE_RESTING`
(ohne Nutzlast, `PlayerFrame.lua:61`).

### Das Zzz

Nachgebaut nach `Blizzard_UnitFrame/Mainline/PlayerFrame.xml:395-413`: der Atlas
`UI-HUD-UnitFrame-Player-Rest-Flipbook` ist ein Bogen aus 7 Zeilen und 6
Spalten, 42 Bilder; eine FlipBook-Animation spielt sie in 1,5 Sekunden und
wiederholt. Ein stehendes Erholt-Symbol gibt es im Forever-Quellbaum nicht.

- **Ein eigenes Bild neben der Region**, nicht die Region selbst: die Animation
  verstellt die Texturkanten ihres Ziels, und ein Teil geht nach dem Lösen in
  den Vorrat. Die Quelle meldet darum ein **eigenes Lösen** an, das Bild und
  Animation abschaltet (die Vorratsfalle, zum vierten Mal — diesmal vorher).
- **Die Animation gehört dem Bild selbst** und hat kein eigenes Ziel; so steht
  es auch bei Blizzard (`Blizzard_ProfessionsRecipeCrafterDetails.xml:42-49`).
- **Nicht neu gestartet** bei jedem Auffrischen — sonst spränge das Zzz auf sein
  erstes Bild (dieselbe Lehre wie beim Aggro-Lauflicht, 0.66.1).
- **Ohne Animation kein Zzz:** der Atlas allein wäre der ganze Bogen. Ein
  fehlgeschlagener Bau wird gemerkt, damit nicht jedes Auffrischen ein weiteres
  Bild anlegt.
- **Ein eigener Symbolpfad geht vor:** dann zeigt die Region selbst.

### Prüfung

`zustand_dry`: die zehnte Quelle läuft durch alle Abschnitte der neun mit
(Anmeldung, Arten, Lauscher, Teil am Knopf); dazu der eigene Abschnitt in 5.
Die Stube kennt jetzt die Animationsart `FlipBook` mit ihren fünf Setzern
(`SimpleAnimFlipBookAPIDocumentation.lua:75-123`), `IsResting` steht im Lauf.
`gegen91.py`: 26 Gegenproben rot, Nullmutation grün. **Eine war zuerst stumm
und echt:** dass die Quelle ihr eigenes Lösen auch *anmeldet*, prüfte nichts —
der Lauf rief die Funktion von Hand. Jetzt wird die Anmeldung gemessen.

### Was nur im Spiel messbar ist

- **Ob das Zzz läuft und wie es aussieht.** Die Stube hat keine Zeitachse und
  kein Bild; belegt ist der Aufbau, nicht der Anblick. Insbesondere: ob ein
  FlipBook ohne Ziel auf seiner eigenen Textur spielt, wenn es in Lua statt in
  XML angelegt ist — in Blizzards Lua gibt es dafür kein Vorbild, nur in XML.
- Ob 20 × 20 für das Zzz auf einem Gruppenknopf passt (Blizzard zeichnet die
  Textur 30 × 30 in einem Rahmen von 20 × 20).
- Ob `PLAYER_UPDATE_RESTING` beim Betreten und Verlassen sofort kommt.

### Offene Schuld

- Die Farbe des Eintrags färbt das Zzz **nicht** (Blizzards Bild bleibt, wie es
  ist); bei Text, Kasten und Rahmen gilt sie.
- Im Trockenlauf heißt die Liste der Quellen weiter `NEUN`.

## 0.75.1 — Das Zzz auch stehend

Gemeldet zu 0.75.0: „Läuft alles" — das animierte Zzz spielt im Spiel, die
offene Frage aus 0.75.0 (FlipBook ohne Ziel, in Lua angelegt) ist damit
beantwortet. Dazu verlangt: „bitte noch Option zur statischen Anzeige verfügbar
machen".

Im Designer steht bei der Quelle „Erholt" als Symbol der Haken **„Zzz
animiert"**. Ohne Haken zeigt das Symbol **ein** Feld des Bogens und steht
still.

- **Dasselbe Bild, ein Feld:** `SetSpriteSheetCell(21, 7, 6)`
  (`SimpleTextureBaseAPIDocumentation.lua:565-577`) — derselbe Aufruf, mit dem
  Sana den Schlachtzugsmarker aus seiner Streifengrafik holt. Kein zweites
  Bild, keine zweite Datei.
- **Feld 21 von 42 ist gewählt, nicht belegt:** die Mitte des Ablaufs. Es steht
  an einer Stelle (`ERHOLT_STANDBILD`).
- **Bewegt ist die Vorgabe** (`erholtBewegt = true`): ein Eintrag aus 0.75.0
  bleibt nach dem Laden animiert.
- **Ein Client ohne FlipBook bekommt jetzt das Standbild** statt gar nichts —
  das Bild braucht die Animation nicht mehr. Kann er auch kein Feld setzen,
  bleibt das Symbol weg; der ganze Bogen wäre schlimmer als nichts.
- **Erst anhalten, dann das Feld setzen:** die Animation schreibt dieselben
  Texturkanten.

### Prüfung

`zustand_dry` 5i–5l: Standbild mit seinen drei Zahlen, Umschalten in beide
Richtungen am selben Teil, ohne Animation, ohne `SetSpriteSheetCell`, ein
Eintrag ohne das Feld, ein gemerkter Fehlbau. `designer_dry` 5z: der Haken
steht nur bei „erholt" **und** Symbol (drei Fälle). `gegen91.py`: 34 Gegenproben
rot, Nullmutation grün; dazu vier von Hand am Designer. **Zwei waren zuerst
stumm und echt:** „ein Eintrag ohne das Feld" war nirgends hergestellt, und der
Haken im Designer war von keinem Lauf bewacht.

### Was nur im Spiel messbar ist

- **Ob `SetSpriteSheetCell` auf einem Atlas das richtige Feld trifft.** Blizzard
  ruft es auf Dateien (Schlachtzugsmarker); für einen Atlas gibt es im Quellbaum
  kein eindeutiges Vorbild.
- **Ob Feld 21 ein gutes Bild ist** — und ob nach dem Umschalten von bewegt auf
  stehend das Feld sauber steht.

## 0.76.0 — Zwölf eigene Balkentexturen, und eine Texturauswahl für alle Balkenarten

Verlangt: „ich hätte gern mehr Texturen für die Balken … kannst du welche
erzeugen und vorschlagen", und nach der Vorschau: „ja mach die alle fertig und
füge bei den Indikatoren noch dort wo es sinnvoll ist eine Texturauswahl hinzu".

### Die Texturen

`Media/Balken`, erzeugt von `Grafiken_erzeugen.py` (numpy, fester Keim — zwei
Läufe geben Byte für Byte dieselben Dateien). 256 × 32, graustufig, überall
deckend; die Farbe kommt aus der Scheitelfarbe des Balkens.

| glatt in der Breite | mit Muster, gekachelt |
|---|---|
| Sanft, Matt, Glas, Wölbung, Kante, Tal, Glut, Stahl, Band | Streifen, Rippen, Korn |

Sie stehen in der vorhandenen Texturauswahl hinter Blizzards eigenen; „Glatt"
bleibt der erste Eintrag und die Vorgabe. Die Liste selbst steht in
`Kern/Aussehen` (`A.BALKEN_EIGENE`), weil die Balkenmodule dort fragen, ob eine
Textur kachelt; `Oberflaeche/Fenster` hängt sie nur an.

### Texturauswahl bei allen Balkenarten

Die Reihe „Texturpfad" stand bisher nur bei Symbol und Lebensbalken. Jetzt auch
bei **Ressourcenbalken, Punkteleiste, Fähigkeitenbalken und Heilvorschau** —
dasselbe Feld `wert` (Regel 11), kein neues.

**Leer heißt „wie bisher":** glatt bei Ressourcen und Punkten, die Textur des
Lebensbalkens bei Fähigkeiten und Heilvorschau. Ein Eintrag, der schon liegt,
sieht nach dem Laden also aus wie vorher.

Bei Text, Kasten und Rahmen gibt es **keine**: ein Text hat keine Fläche, und
Kasten und Rahmen tragen Farbe, Rundung und Rand — eine Textur darunter wäre
ein zweiter Weg zu demselben Bild.

### Eine Stelle stellt die Füllung

`A.BalkenStellen(balken, pfad)` setzt die Textur **und** die Kachelung. Bis
hierher tat das nur der Lebensbalken; die anderen drei Module setzten die
Textur allein — ein kachelnder Atlas wäre dort gestreckt worden.
`A.KachelStellen(textur, pfad)` ist der Teil davon, den auch die Verlustspur
des Lebensbalkens braucht.

### Kacheln einer eigenen Datei

Ein Atlas sagt selbst, ob er kachelt. Eine Datei nicht — bei den dreien steht
es in der Liste, und sie brauchen dazu den Wiederholungsmodus:
`SetTexture(pfad, "REPEAT", "REPEAT")`, dann `SetHorizTile(true)`. So macht es
der eigene Vorgänger mit seinem Schildmuster (dort;
das steht so auch im Vorbild — übernommen ist die Technik, nicht die
Datei).

### Prüfung

Neu: `balken_dry` (37 Durchläufe). Liste und Ordner decken sich in beiden
Richtungen; jede Datei hat Format und Maße; die neun glatten ändern sich
wirklich nur von oben nach unten, die drei kachelnden schließen in ihrer
Periode nahtlos; keine ist dunkler als 240/255 am hellsten Punkt. Dazu je ein
Abschnitt in `ressourcen_dry`, `faehigkeiten_dry`, `heilvorschau_dry`,
`lebensbalken_dry` und drei geänderte Erwartungen in `designer_dry`.
`gegen92.py`: 27 Gegenproben rot, Nullmutation grün. **Zwei waren zuerst
stumm:** die Kachelung des Lebensbalkens und seiner Verlustspur prüfte nur
`voll_dry` am Atlas; für eine eigene Datei gab es nichts.

### Was nur im Spiel messbar ist

- **Ob die drei gekachelten wirklich kacheln.** Der Vorgänger setzt `REPEAT` auf
  einer gewöhnlichen Textur; auf der Fülltextur eines StatusBar ist es
  unbelegt. Geht es nicht, sieht man verzerrte oder verschmierte Streifen —
  die neun glatten sind davon nicht betroffen. `/sana texturen` nennt, welche
  als kachelnd gelten.
- **Wie die zwölf im Spiel aussehen.** Die Vorschau war gerechnet. Helligkeit,
  Kanten bei kleinen Balken (eine Manaleiste von 6 Einheiten zeigt von „Kante"
  kaum etwas), Wirkung unter den Rundungsmasken.
- Ob eine Textur auf der Heilvorschau gut aussieht — vier Lagen tragen
  dieselbe.

### Offene Schuld

- **Schild und Absorption haben keine eigene Textur.** Die Heilvorschau hat
  EIN Texturfeld für alle vier Lagen. Ein eigenes Muster nur für den Schild
  (wie im Vorgänger) wäre ein zweites Feld — nicht verlangt, aber naheliegend.
- **`Media/Balken/Grafiken_erzeugen.py` liegt im Spielpaket**, wie die drei
  anderen Erzeuger (alte offene Schuld).
- Kein Knopfhintergrund mit Textur.

## 0.76.1 — Das Artzeichen steht am Platz „Entfernbar", nicht auf dem Debuff

Gemeldet mit Bild: „sieht gut aus nur das Icon ist auf der falschen seite", und
auf Nachfrage: „eigentlich hatte ich erwartet das es genauso wie im Template
aussieht, das das Icon rechts ist".

**Das Bild ist zugleich die Bestätigung für 0.73.1:** der Knopf färbt sich in
der Artfarbe ein, der entfernbare Effekt steht mit Laufzeit da. Der Filter war
die Ursache.

Im Designer steht das Artzeichen beim Platz „Entfernbar" (rechts), die Debuffs
sind schlichte Symbole (links). Im Spiel lag der Tropfen für Gift **links** —
auf dem Debuff — und rechts fehlte er. Zwei Fehler, einer je Seite:

### Links: jeder Aurenknopf bekam die Bildkarte

Seit 0.20.0 ging die Karte der Artzeichen an **jeden** Aurenknopf, auch an die
der Gruppen „Buffs" und „Debuffs". Aufgefallen ist es erst jetzt, weil vorher
gar nichts erschien. Ein Zeichen, das das Symbol eines Debuffs zudeckt, nimmt
ihm die Auskunft, für die er dasteht.

Jetzt trägt **nur der Platz „Entfernbar"** das Artzeichen. Die Gruppen behalten
Blizzards eigenen Rand in der Farbe der Entfernart (Stil `Border`) — das, was
der Kommentar an der Stelle seit jeher verspricht.

### Rechts: die Flut lag über dem Zeichen

Seit 0.72.2 liegt die Flut in einem eigenen Träger. Ein Rahmen liegt über allen
Regionen seines Elternteils — also über dem Aurensymbol — und als später
angelegter Geschwisterrahmen auch über dem Artzeichen. Ein grüner Tropfen unter
einer grünen Flut ist nicht zu sehen; das Aurensymbol darunter schien nur
verdunkelt durch.

Der Träger der Flut liegt jetzt eine Rahmenebene **unter** dem Aurenknopf. Ist
dessen Ebene geheim (`GetFrameLevel` trägt einen Aspekt), bleibt sie, wie sie
ist.

### Wie es gefunden wurde

Verglichen wurden die gespeicherte Vorlage (`SanaDB.vorlagen.gruppe`, als Lua
geladen), die Designer-Vorschau und das Spielbild — alle drei Positionen
stimmten. Der Unterschied lag im **Inhalt**: der „grüne Trank" links ist Sanas
eigene Giftgrafik (`Media/Dispel/Poison*.tga`, ein Tropfen), nicht das Symbol
eines Zaubers. Erst das Nebeneinanderlegen der sechs eigenen Grafiken hat das
gezeigt. Die erste Antwort („sitzt, wo die Vorlage es hinlegt") war richtig
gemessen und trotzdem am Fehler vorbei.

### Prüfung

`voll_dry` 4 k2: Stil und Bildkarte **je Teil** (Buffs, Debuffs, Platz), die
Ebene des Flutträgers, die geheime Ebene. `gegen93.py`: sechs Gegenproben rot,
Nullmutation grün. **Die Behebung lief zuerst durch 37 grüne Durchläufe, ohne
dass sich eine Zeile rührte** — kein Lauf hatte je gefragt, welcher Knopf
welchen Stil trägt.

### Was nur im Spiel messbar ist

- **Ob das Zeichen rechts jetzt zu sehen ist.** Die Stube hat keine
  Zeichenreihenfolge; geprüft ist, dass die Ebene gesetzt wird, nicht, was man
  sieht. Insbesondere: wie Zeichen, Abklingwischer und Laufzeit zueinander
  liegen (Zeichen und Wischer teilen sich eine Rahmenebene).
- **Wie Blizzards Rand auf den Debuffs aussieht** — und ob er mit dem einen
  Bildpunkt Überstand sauber um das Symbol liegt.
- Ob die Flut eine Ebene tiefer noch über allem liegt, worüber sie liegen soll
  (Lebensbalken), und unter dem, was lesbar bleiben muss.

### Offene Schuld

- Das Artzeichen **deckt das Aurensymbol am Platz zu** — so zeigt es auch der
  Designer. Wer beides sehen will, bräuchte das Zeichen kleiner oder daneben.

## 0.76.2 — Hinter dem Artzeichen steht nichts mehr

Gemeldet mit Bild zu 0.76.1: „sieht ja ganz gut aus muss nur mal sehen was da
hinter dem icon ist, lt. Template sollte da nichts sein".

**Das Bild bestätigt 0.76.1:** das Artzeichen (der Tropfen) steht jetzt rechts
am Platz „Entfernbar", der Debuff links zeigt sein eigenes Symbol mit Blizzards
Rand.

Hinter dem Tropfen stand das **Symbol des Zaubers**. Das Artzeichen ist eine
Form auf durchsichtigem Grund — es deckt nichts zu, anders als die offene
Schuld aus 0.76.1 behauptet hat. Der Designer zeigt am Platz nur das Zeichen.

Jetzt ist das Zaubersymbol dort **durchsichtig**, sobald der Platz ein
Artzeichen trägt. Über Alpha 0 und nicht ohne `SetIcon`: der eigene Vorgänger hat
gemessen, dass das Artzeichen nur an Knöpfen erscheint, an denen auch `SetIcon`
gerufen wurde (dort; im Vorbild gab es
davon nichts). Das Alpha gehört Sana — `SetIcon` hängt keinen Geheimaspekt an
die Textur (`Blizzard_CustomAuraButton.lua:243-250`).

Fällt der Platz auf Blizzards Rand zurück (kein Dispelbilder-Modul), bleibt das
Symbol: ein Rand um nichts wäre eine leere Anzeige. Buffs und Debuffs sind
nicht betroffen.

### Prüfung

`voll_dry` 4 k2 um drei Behauptungen erweitert (Platz durchsichtig, Gruppen
sichtbar, Rückfall sichtbar); `gegen93.py` jetzt neun Gegenproben, alle rot,
Nullmutation grün.

### Was nur im Spiel messbar ist

- **Ob hinter dem Zeichen noch etwas steht.** Der **Abklingwischer** ist ein
  eigener Rahmen über dem Knopf und dunkelt ein Quadrat ab, auch wo kein
  Symbol ist. Stört er, lässt er sich am Indikator abschalten (Haken
  „Wischer"); abgeschaltet habe ich ihn nicht, das ist eine Einstellung des
  Nutzers.
- Ob das Artzeichen nach dem Durchsichtigstellen weiter erscheint (die Messung
  dazu stammt aus dem Vorgänger, nicht aus Sana).

### Offene Schuld

- Der Stil „eingefärbt" (`/sana dispel stil`) stellt das Symbol ebenfalls
  durchsichtig; geprüft ist das nur am Stil mit Bildkarte.
- Die offene Schuld aus 0.76.1 („das Artzeichen deckt das Aurensymbol zu") war
  falsch beschrieben und ist hiermit erledigt.

## 0.77.0 — Einstellseiten der Indikatoren vereinheitlicht, Muster in der Texturauswahl

Verlangt: „die einzelnen Indikatoreinstellseiten harmonisieren, so dass die
üblichen Regler und Checkboxen durchgängig gleich platziert werden, und bei der
Texturauswahl noch ein Sample neben den Text".

### Die rechte Spalte des Designers

Oben steht jetzt bei **jeder** der zehn Arten dasselbe in derselben Folge;
darunter erst, was nur eine Art oder eine Quelle hat:

```
Was wird gezeigt              [x] Indikator an
Art                           Inhalt
(Auren: Laschen)
Wo:        Punkt | Ebene,  Versatz X | Y,  Breite | Höhe (bzw. Größe)
Aussehen:  Farbe | Klassenfarbe,  Reaktionsfarbe,  Textur,  Schrift | Größe
— danach das Besondere: Text | Ausrichtung, Einkürzen, Aggro, Erholt,
  Portrait, Fläche, Balken, Heilvorschau, Leben, Ressourcen …
```

Was sich dafür bewegt hat:

- **„Indikator an"** steht neben der Überschrift. Vorher hing der Haken als
  rechte Hälfte der Reihe „Ausrichtung" mitten in der Seite — je nach Art auf
  sieben verschiedenen Höhen. Bei den Auren gilt er jetzt auf **jeder** Lasche
  (vorher nur „Anzeige"): er liegt über den Laschen.
- **Der feste Text** hat eine eigene Reihe und teilt sie mit der
  **Ausrichtung** (neue Reihe `text`; die Reihe `ausrichtung` entfällt — es
  bleiben 70).
- **Textur** und **Schrift** standen vor „Wo" und stehen jetzt unter
  „Aussehen".
- **Überschrift „Aussehen"** auch bei Lebensbalken, Ressourcen, Punkten,
  Fähigkeiten und Heilvorschau. Deren Klassenfarbhaken und Textur hingen ohne
  Überschrift da. Die Auren haben keine: ihr Aussehen steht auf den Laschen.

Gespeichert wird nichts anders — kein Feld der Vorlage hat sich geändert.

### Muster in der Texturauswahl

Jeder Eintrag der Texturliste zeigt rechts neben dem Namen einen Streifen
seiner Textur (72 × 12). Gebaut auf Blizzards eigenem Weg aus dem Leitfaden des
Menüs (`Blizzard_Menu/11_0_0_MenuImplementationGuide.lua:272-294`):
`AddInitializer`, darin `button:AttachTexture()`, und die Zeile meldet ihre
Breite zurück.

Die Textur dafür ist **geliehen**: `AttachTexture` holt sie aus einem Vorrat,
den sich alle Menüs des Spiels teilen (`Compositor.lua:31`). Darum wird sie
weder gefärbt noch gekachelt — ob `SetToDefaults` das zurücknimmt, steht
nirgends, und bliebe es hängen, träfe es Blizzards eigene Menüs. Die drei
kachelnden eigenen Dateien (Streifen, Rippen, Korn) zeigen stattdessen ihren
linken Ausschnitt in Originalbreite — dasselbe Bild wie gekachelt.

Fehlt einem Client `AddInitializer` oder `AttachTexture`, gibt es kein Muster;
die Auswahl bleibt, wie sie war.

### Prüfung

- `balken_dry` Abschnitt 5 (Muster je Eintrag, richtige Textur, Maße, Zeilen-
  breite, nichts gefärbt/gekachelt, zwei Clients ohne die Methoden).
- `designer_dry`: Namen der Reihen nachgezogen, „Indikator an" auf jeder
  Aurenlasche, „Aussehen" je Art.
- `gegen94.py`: 22 Gegenproben, alle rot, Nullmutation grün.
- 37 Durchläufe, 6 Welten grün.

### Zwei stumme Prüfungen gefunden und repariert

- `rollfach_dry` Abschnitt 5 („gesperrte Menüeinträge") fragte nach
  `liste.sanaVorlage` — einem Feld, das seit 0.35.0 niemand mehr setzt. Der
  Block lief in keiner Variante. Er fragt jetzt nach `sanaMenue` und ist grün.
- `designer_dry` Abschnitt 13 griff die Versatzreihe über ihre Nummer
  (`D.reihen[8]`) und hätte nach dem Umsortieren den Breitenregler geprüft. Er
  greift sie jetzt über den Namen.

### Was nur im Spiel messbar ist

- Ob das Muster in der Zeile sitzt, wo es soll, und der Name nicht darunter
  läuft (die Breitenrückgabe ist nachgelesen, nicht gesehen).
- Ob Streifen, Rippen und Korn im Ausschnitt so aussehen wie auf dem Balken.

## 0.78.0 — Die Seite „Aussehen" entfällt, der Eckradius steht im Designer

Verlangt: „Der Navigationspunkt Aussehen enthält nur noch ein Objekt, wo passt
das am besten hin? Wenn man den Punkt Aussehen einsparen möchte" — und auf den
Vorschlag „im Designer neben Breite und Höhe": „ja mach das".

### Was sich ändert

- **Der Regler „Eckradius" steht im Designer**, in der Kopfzeile rechts neben
  der Lupe und damit direkt unter Breite und Höhe. Der Eckradius ist die Form
  des Knopfes; seine Maße stehen eine Reihe darüber.
- **Die Seite „Aussehen" gibt es nicht mehr** (neun Seiten statt zehn), samt
  ihrer einen Lasche „Fläche und Rand".
- **Auf der Seite „Vererbung"** heißt der Bereich jetzt „Eckradius des
  Knopfes" statt „Aussehen des Knopfes" — der alte Name hätte nach einer Seite
  geklungen, die man nicht mehr findet.

### Was gleich bleibt

- **Kein Feld ist gewandert.** Der Wert liegt weiter in
  `rahmen[<r>].aussehen.radius` und wird über `Sp.Setzen` geschrieben.
  Gespeicherte Werte und Vererbungen gelten unverändert.
- **Er erbt weiter über „aussehen", nicht über „vorlage".** Der Regler hat
  darum eine eigene Sperre: Erbt der Rahmen sein Aussehen, ist er grau und
  heißt „Eckradius (geerbt)"; erbt der Rahmen nur seine Vorlage, bleibt er
  bedienbar, während Breite und Höhe gesperrt sind.
- Gewählt wird der Rahmen über die Vorlagenauswahl des Designers.

### Was man wissen muss

Die **Vorschau des Designers zeigt den Eckradius nicht** — sie baut
Indikatoren, nicht den Knopf mit seiner Maske (`A.Maske` hängt nur an
`knopf.flaeche`, `Module/Grund.lua:78`). Zu sehen ist er an den echten Knöpfen;
die werden bei jedem Zug am Regler aufgefrischt.

### Prüfung

- `designer_dry` Abschnitt 17: schreibt in den gewählten Rahmen und nur in den,
  Knöpfe werden aufgefrischt, Sperre/Beschriftung/Riegel bei geerbtem
  „aussehen", keine Sperre bei geerbter Vorlage.
- `voll_dry` 7b misst die Kette Regler → Datenbank → Maske des Knopfes jetzt am
  Designer; 7b1/7b2 (Seite „Aussehen") entfallen, ihr Rest steht in 7b1b auf
  „Profile". Die Abschnitte 7c bis 9e nutzten „Aussehen" als beliebige
  Beispielseite und nehmen jetzt „Aggro".
- `modulseiten_dry`: Probelasche ist „Profile/Einstellungen"; Teil 5/5b sind
  nach `designer_dry` 17 gezogen.
- `vererbung_dry` 5: nach `designer_dry` 17 gezogen.
- `gegen95.py`: 13 Gegenproben, alle rot, Nullmutation grün.
- 37 Durchläufe, 6 Welten grün.

### Was nur im Spiel messbar ist

- Ob „Eckradius (geerbt)" in die halbe Kopfzeile passt.

## 0.79.0 — Freiraum um den Knopf in der Designer-Vorschau

Verlangt (mit Bild): „Ich möchte einige Auren ‚außerhalb' des Rahmens
platzieren, dazu wäre es schön, wenn im Template-Fenster Platz geschaffen
wird."

### Was war

Der Kasten der Vorschau war immer Knopf plus 6 Einheiten Rand. Was darüber
hinausragte, lag oben auf dem blauen Greifband — und war dort nicht anzufassen,
weil das Band über der Vorschau liegt und die Maus nimmt — und unten im Freien.

### Was jetzt gilt

- **Der Kasten wächst um das, was hinausragt** — je Seite einzeln, auf 8
  Einheiten aufgerundet. Wer nichts nach draußen legt, sieht denselben Kasten
  wie bisher. Keine Einstellung.
- **Der Knopf bleibt auf dem Schirm stehen**, wenn der Freiraum sich ändert:
  wächst links oder oben Platz dazu, weicht der Anker des Kastens um denselben
  Betrag zurück (und die gemerkte Lage der Vorlage gleich mit). Nur wenn der
  Kasten dabei an den Schirmrand stößt, wandert der Knopf.
- Die Vorgaben legen die Debuffs schon unter den Knopf; dort ist der Kasten
  jetzt 8 bis 24 Einheiten höher.

### Wie

Gerechnet, nicht gemessen: `I.Stellen` setzt jeden Indikator mit
`SetPoint(anker, bezug, anker, x, y)`, Anker und Versatz stehen im Eintrag, die
Größe hat die Region (`D.Hinausragen`). `GetLeft`/`GetBottom` werden nicht
gefragt — die können geheim sein und stimmen erst nach dem nächsten Layoutlauf
(0.55.0 bis 0.55.3). Eine Region ohne lesbare Größe zählt als Punkt. Unter
einer Einheit zählt nicht (Rundung auf Bildpunkte).

Der Kasten wird dafür jetzt **nach** den Indikatoren bemessen; die Lupe bleibt
davor, weil die Indikatoren ihre Maße mit der wirksamen Skala runden
(`lupe_dry` 5 hat das beim Umbau gemeldet).

`Oberflaeche/Designer.lua` steht an Luas Grenze von 200 lokalen Namen im
Hauptteil; `Hinausragen` und das Raster hängen darum an `D`.

### Prüfung

- `designer_dry` Abschnitt 18: die Rechnung für 13 Lagen, der Kasten je Seite,
  die Rundung, der Knopf im Kasten, der zurückweichende Anker samt gemerkter
  Lage, kein Verschieben beim Vorlagenwechsel, geheime Größe.
- `gegen96.py`: 22 Gegenproben, alle rot, Nullmutation grün.
- 37 Durchläufe, 6 Welten grün.

### Was nur im Spiel messbar ist

- Ob die Auren über dem Knopf jetzt unter dem Greifband frei liegen und sich
  greifen lassen.
- Ob der Knopf beim Ablegen nach draußen wirklich stehen bleibt (der Kasten
  wächst erst nach dem Loslassen, nicht während des Zuges).
- Beim ersten Öffnen nach dem Update sitzt der Knopf einmalig um den Freiraum
  versetzt: die gemerkte Lage meint die Ecke des Kastens, und der ist größer
  geworden.

## 0.79.1 — Verborgener Eintrag „Entfernbar" nimmt seine Einfärbung mit

Gemeldet: „wenn ich die Auren: Entfernbar abschalte in der Liste (nicht
Indikator aus), verschwindet der Verlauf nicht aus dem Template, nur das Icon
wird ausgeblendet."

Das Auge in der Indikatorenliste nahm nur den Indikator aus der Vorschau; die
Einfärbung des Knopfes (Verlauf oder flach) blieb stehen, weil `FlutStellen`
nicht nach dem Auge fragte. Jetzt verschwindet sie mit.

Gefragt wird **nach** der Suche des maßgeblichen Eintrags: am echten Knopf
gewinnt der erste Eintrag mit Haken, ob er in der Vorschau verborgen ist oder
nicht. Übersprungen, zeigte die Vorschau die Einfärbung eines zweiten Eintrags
— eine, die es im Spiel nie gibt.

Nur die Vorschau ist betroffen; am echten Rahmen ändert das Auge nichts.

### Prüfung

`designer_dry` 4e: über das Auge der Zeile verbergen (Einfärbung weg) und
wieder zeigen (Einfärbung da). Gegenprobe ohne die neue Zeile: rot. 37
Durchläufe, 6 Welten grün.

## 0.80.0 — Die Seite „Aggro" entfällt, die Aggrofarbe gehört dem Indikator

Verlangt: „der Navigationspunkt Aggroanzeige kann auch aufgelöst werden und in
den Indikator integriert werden, was meinst du?" — und auf den Vorschlag: „ja
das klingt gut".

### Was war

Die Seite „Aggro" trug noch einen Wert, die **Farbe des Rahmens**
(`rahmen[<r>].aggro.farbe`); Stufe und Statusfarbe standen seit 0.66.0 am
Aggroindikator im Designer. Dort gab es außerdem schon ein Feld „Farbe" — und
das wirkte nicht: `Module/Aggro` las die Farbe allein aus dem Rahmenabschnitt.
Zwei Stellen für eine Farbe, eine davon tot.

### Was jetzt gilt

- **Die Aggrofarbe ist das Feld „Farbe" des Aggroindikators** im Designer —
  je Indikator, wie Stufe, Statusfarbe und Animation.
- **Die bisherige Farbe wandert einmalig hinüber** (`Sp.AggroFarbeWandern`): in
  jeden Indikator mit der Quelle „aggro", je Rahmen. Wer „Aggro" von einem
  anderen Rahmen erbte, bekommt die Farbe der Quelle — das, was er heute sieht.
- **Die Seite „Aggro" gibt es nicht mehr** (acht Seiten statt neun).
- **Auf der Seite „Vererbung" entfällt „Aggro"**: der Bereich trägt keine
  Einstellung mehr. Farbe, Stufe und Animation erben mit der Vorlage. Eine
  bestehende Vererbung von „Aggro" wird mit geräumt.
- **`/sana aggro seite`** öffnet den Designer; **`/sana aggro`** berichtet
  weiter im Chat, jetzt je Aggroindikator (Stufe, Farbe, Statusfarbe).

### Was man wissen muss

- Erbt ein Rahmen seine **Vorlage** von einem anderen, zeigt er dessen
  Indikatoren und damit dessen Aggrofarbe — eine abweichende eigene Farbe je
  Rahmen ist dann nicht mehr möglich (vorher schon: über „Aggro eigen").
- Der Abschnitt `aggro` bleibt in der Datenbank ein Bereich: `Module/Aggro`
  merkt sich dort, dass der Vorgabe-Indikator gelegt ist. `abStufe` und
  `statusFarbe` liegen dort weiter als Altlast und werden nicht gelesen.

### Nebenbei behoben

`/sana aggro` nannte seit 0.66.0 als Stufe immer die Vorgabe (2): `AbStufe`
bekam den Rahmennamen statt eines Eintrags.

### Prüfung

- `kern_dry` W3: die Wanderung (eigene Farbe, geerbte, Kette, Alpha, keine
  geteilten Listen, nur Aggroindikatoren, geräumt wird nur Farbe und
  Aggro-Vererbung, einmalig auch über `Sp.Laden`, alter globaler Stand, leere
  Datenbank).
- `aggro_dry` 3b/3c: die Farbe kommt aus dem Eintrag — am Vergleichsweg, in
  der Vorschau, am echten Knopf über `V.Setzen`; der Abschnitt wirkt nicht
  mehr und wird vom Modul nicht wieder gefüllt.
- `modulseiten_dry`, `vererbung_dry`, `voll_dry`: auf „Reichweite", „Klick"
  und „Vererbung" als Beispielseiten umgestellt; `/sana aggro seite` wird auf
  sein Ziel gemessen.
- `gegen97.py`: 20 Gegenproben, alle rot, Nullmutation grün. Zusätzlich gegen
  die echten SavedVariables gefahren: ein Indikator (`aggroleiste`) bekommt
  seine Farbe, der zweite Lauf schreibt nichts.
- 37 Durchläufe, 6 Welten grün.

### Was nur im Spiel messbar ist

- Ob der Aggrorahmen nach dem Update dieselbe Farbe zeigt wie vorher.
- Ob ein Zug am Farbwähler des Aggroindikators sofort an den Rahmen kommt.

## 0.81.0 — Mitgeliefertes Preset, „Profile" unten in der Leiste

Verlangt: „ich hätte gern den Punkt Profile ganz unten links verankert und
innerhalb der Profile einen Preset-Schalter … damit können sich neue Anwender
erstmal das Preset laden, um etwas Brauchbares an der Hand zu haben" — und
präzisiert: „ich meine mein aktuelles Profil, das auch nicht durch ein Reset
oder Löschen der SavedVariables gelöscht [wird], es soll als Initialprofil
mitgeliefert werden".

### Das Preset

- **`Kern/Preset.lua`** trägt das Profil des Autors als Addon-Datei. Es steht
  damit nicht in der Datenbank und überlebt jeden Reset und gelöschte
  SavedVariables.
- **Seite „Profile", ganz oben: Knopf „Preset laden".** Er legt das Preset als
  **neues** Profil „Preset" an (ist der Name vergeben: „Preset (2)" …) und
  wählt es für diesen Charakter; wie jeder Profilwechsel wirkt das nach
  `/reload`. Das bisherige Profil bleibt unangetastet — dieselbe Regel wie
  beim Import.
- **Gebaut wird die Datei von `Werkzeug-preset.lua`** aus einer
  SavedVariables-Datei (`lua5.1 Werkzeug-preset.lua <Sana.lua> > Kern/Preset.lua`).
  Ein Addon kann seine eigenen Dateien nicht schreiben; das Preset zu erneuern
  heißt, das Werkzeug noch einmal laufen zu lassen. Die Ausgabe ist
  deterministisch (Schlüssel sortiert).
- **Stand dieses Presets:** die SavedVariables vom 11.11.2026, 13:59 Uhr.

Was im Preset steht: Vorlagen (alle Indikatoren), die Rahmenbereiche
(Eckradius, Vererbung), Gruppe und Gruppenziel, welche Rahmen an sind und wo
sie liegen, Deckkraft, Reichweite (an, Deckkraft außerhalb).

Was nicht: Skala (gehört zum Schirm), Fenster, Minimapknopf, Lage der
Designer-Vorschau, die **Klickbelegung** (gehört dem Klickprofil des
Charakters und nennt Zauber einer Klasse) und die Zauberwahl der Reichweite.

`S.kern.preset.Daten` ist eine Funktion und keine Tabelle: wer das Preset nie
lädt, hat es nicht als Tabelle im Speicher, und jeder Aufruf gibt eine frische
— zwei geladene Presets teilen sich nichts.

### Die Leiste

„Profile" hängt unten links in der Navigation; die übrigen Punkte rücken oben
ohne Lücke zusammen (`F.UNTEN`).

### Prüfung

- `profil_dry` 13: mitgeliefert, neues Profil, aktives unangetastet, zweimal
  geladen = zwei getrennte Profile, Inhalt (was drin ist, was nicht), das
  nächste Anmelden über `PLAYER_LOGIN` mit dem Preset samt Designer, Knopf auf
  der Seite, fehlende und stolpernde Datei.
- `voll_dry` 7c: „profile" unten an der Leiste, die anderen im Raster oben.
- `gerippe_dry`: `Werkzeug-*` gehört in keine TOC; `Kern/Preset.lua` ist als
  erzeugte Datei von der Ein-Besitzer-Regel der Vorgabetextur ausgenommen.
- `gegen98.py`: 14 Gegenproben, alle rot, Nullmutation grün.
- 37 Durchläufe, 6 Welten grün.

### Was nur im Spiel messbar ist

- Ob die Lage der Rahmen auf einem Schirm mit anderer Auflösung brauchbar ist
  (sie ist gegen Bildmitte und unteren Rand gemerkt).
- Ob „Profile" bei kleinster Fensterhöhe die oberen Zeilen nicht berührt.

### Offene Schuld

- Ein frisch installiertes Sana startet weiter mit den eingebauten Vorgaben,
  nicht mit dem Preset; geladen wird es über den Knopf.
- Das Preset ist ein Schnappschuss. Nach Änderungen am Aussehen muss es neu
  erzeugt werden, sonst liefert das Addon den alten Stand aus.

## 0.82.0 — Bezeichnungen nach Blizzards Sprachgebrauch

Verlangt: „World of Warcraft hat für seine UI übliche Bezeichnungen, Sana
weicht hier ab" — entschieden: „das, was wir aus dem Client holen können, wird
genommen; der Begriff Buff ist auch im Deutschen üblich …, wir können auch
Unitframe im Deutschen verwenden"; und: „wir nehmen Bedrohung und Rest wie
Client oder unsere Festlegung".

### Aus dem Client (`W.Clienttext`)

Neue Funktion in `Kern/Werte.lua`: nimmt Blizzards globalen Text, wenn er wie
ein Wort aussieht, sonst den Ersatz. Gemessen am Forever-Client (11.11.2026):
`RANGE_INDICATOR` ist dort „●", `CLICK_CASTING` gibt es nicht — ein Schlüssel,
der existiert, ist noch kein brauchbarer Text.

| Wo | Schlüssel | Ersatz |
|---|---|---|
| Indikator und Quelle „Ready-Check" | `READY_CHECK` | Bereitschaft |
| Seite „Anordnen" | `HUD_EDIT_MODE_MENU` | Bearbeitungsmodus |
| Ziel, Fokus, Begleiter | `TARGET`, `FOCUS`, `PET` | wie bisher |
| Tank, Heiler, Schaden | `TANK`, `HEALER`, `DAMAGER` | wie bisher |
| Knopf „Löschen" (zweimal) | `DELETE` | Löschen |

**`/sana texte`** zeigt, was davon aus dem Client kam und wo der Ersatz gilt.
`TARGET`, `FOCUS`, `PET`, `TANK`, `HEALER` und `DELETE` sind im Spiel noch
nicht nachgesehen — dort steht, was der Client liefert.

### Von Hand festgelegt

| Bisher | Jetzt |
|---|---|
| Rahmen, Knopf (das Ding, auf das man klickt) | Unitframe(s) |
| Vorlage | Template |
| Marker (Spieler) / (Ziel) | Zielmarkierungssymbol (Spieler) / (Ziel) |
| Aggro (Rand) / (Leiste), Quelle „Aggro" | Bedrohung (Rand) / (Leiste), „Bedrohung" |
| Hervorheben (Rand) / (Fläche) | Mouseover (Rand) / (Fläche) |
| Auren: Buffs / Debuffs / Dauerbuffs | Buffs / Debuffs / Dauerbuffs |
| Auren: Entfernbar | Bannbare Debuffs |
| Lebensbalken, Quelle „Leben" | Gesundheitsleiste, „Gesundheit" |
| Ressourcenbalken | Ressourcenleiste |
| Fähigkeitenbalken | Zauberleiste |
| Heilvorschau | Eintreffende Heilung |
| Einstufung | Elite/Selten |
| „Balken" in Ebenen und Hinweisen | „Leiste" |

### Was bleibt

- **Gespeichert wird nichts anders.** Geändert sind nur Beschriftungen; alle
  Schlüssel (`aurenEntfernbar`, `lebensbalken`, `rahmen` …) bleiben.
- **Die Chatbefehle** heißen weiter `/sana aggro`, `/sana leben`,
  `/sana vorlagen` …; nur ihre Hilfetexte und Überschriften nennen die neuen
  Wörter.
- **Die Diagnoseberichte** der Module (`/sana … bericht`) sprechen weiter die
  Sprache des Codes.
- **„Ziel des Mitglieds"** bleibt: „Ziel des Gruppenmitglieds" ist für die
  Auswahl (175 breit) zu lang.
- **„Rahmen" als Indikatorart** (der Rand um ein Unitframe) bleibt.

### Prüfung

- `voll_dry` 18: die festgelegten Namen an der Kennung, kein alter Name im
  Katalog, eine Welt mit Clienttexten (genau die stehen da), eine mit
  Unbrauchbarem (Punktzeichen, Zahl, leer, ein Buchstabe, `false`), das
  Verzeichnis für `/sana texte`.
- `gegen99.py`: 13 Gegenproben, alle rot, Nullmutation grün.
- 37 Durchläufe, 6 Welten grün.

### Eine stumme Prüfung gefunden und repariert

`leiste_dry` 5 suchte den Katalogeintrag über seinen NAMEN („Aggro (Leiste)").
Nach dem Umbenennen fand die Schleife ihn nicht mehr und prüfte nichts — grün.
Sie sucht jetzt über die Kennung und verlangt, dass er gefunden wird.

### Was nur im Spiel messbar ist

- Ob die längeren Namen passen: „Zielmarkierungssymbol (Spieler)" in der
  Indikatorenliste, „Unitframes je Block" am Regler, „Eckradius des
  Unitframes" auf der Vererbungsseite.
- Was `/sana texte` für die sechs ungesehenen Schlüssel zeigt.

## 0.83.0 — Englische Sprachvariante

Sana spricht jetzt Deutsch oder Englisch. Die Sprache richtet sich nach dem
Client oder nach einer festen Wahl auf der Seite „Profile".

### Was sich ändert

- **Automatisch:** ein deutscher Client (`deDE`) zeigt Deutsch, jeder andere
  Englisch.
- **Von Hand:** Seite „Profile", Abschnitt „Sprache / Language" — Automatisch
  (Client), Deutsch, English. Die Wahl gilt für das ganze Konto
  (`SanaProfile.sprache`) und überlebt damit Profilwechsel und das Laden des
  Presets.
- **Der Wechsel wirkt nach `/reload`** — wie der Profilwechsel. Die Seite
  sagt das nach dem Klick. Mitten im Betrieb wechselt nichts.

### Was übersetzt ist

- Das Einstellungsfenster mit allen Seiten, der Designer, Auswahllisten,
  Knöpfe, Tooltips, der Minimapknopf.
- Die Statuswörter auf den Unitframes (Tot, Geist, Offline …).

### Was deutsch bleibt

- **Die Chat-Hilfe und die Diagnoseberichte** (`/sana …`): das sind
  Werkzeuge für die Fehlersuche, sie sprechen weiter die Sprache des Codes.
- **Der Berichtsblock auf der Seite Reichweite** (dieselbe Diagnose).
- **Eigene Namen:** Profile, Vorlagen und Indikatoren, die der Anwender
  benannt hat, werden nicht angefasst.
- **Was aus dem Client kommt** (seit 0.82.0), kommt ohnehin in dessen Sprache.

### Wie es gebaut ist

- Der Quelltext bleibt deutsch; der deutsche Text ist der Schlüssel. Übersetzt
  wird an den wenigen Stellen, an denen Text auf den Bildschirm geht
  (Schrift, Knopf, Menüeintrag, Tooltip, Statuswort) — nicht an den
  Hunderten, an denen er entsteht.
- `Kern/Sprache.lua`: Wahl, Erkennung, `L.T(text)`. Zusammengesetzte Texte
  („10 Mitglieder") laufen über Muster.
- `Sprache/Englisch.lua` wird erzeugt: Quelle ist `Werkzeug-sprache.py`
  (429 Einträge und die Musterliste). Ein neuer Text wird dort eingetragen,
  dann `python3 Werkzeug-sprache.py` aus der Wurzel.
- Fehlt eine Übersetzung, bleibt der Text deutsch stehen — kein Fehler, kein
  leeres Feld.

### Prüfung

- `sprache_dry` (neu, 7 Abschnitte): die Wahl und ihre Speicherung, der
  deutsche Client bleibt unberührt, ein englischer Client öffnet jede Seite
  und den Designer und meldet jeden Text, der deutsch geblieben ist,
  Stichproben, Muster, fremde Texte bleiben heil, die Sprachwahl auf der
  Seite.
- `gegen100.py`: 21 Gegenproben, alle rot, Nullmutation grün.
- 38 Durchläufe, 6 Welten grün.

### Was nur im Spiel messbar ist

- **Textlängen:** englische Wörter sind teils länger oder kürzer als die
  deutschen; ob jede Beschriftung in ihr Feld passt, zeigt nur der Bildschirm.
- **Die automatische Erkennung** auf einem wirklich englischen Client.
- Die Prüfung öffnet jede Seite, aber nicht jeden Zustand jeder Seite — ein
  Text, der nur in einer seltenen Lage erscheint, kann deutsch geblieben sein.

## 0.83.1 — Englisch: zusammengesetzte Begriffe zusammen oder mit Bindestrich

In der Leiste standen „Unit frames", „Click casting", „Edit mode" — getrennt
geschrieben und mit kleinem zweitem Wort. Die festen Begriffe stehen jetzt in
ganz Sana zusammen oder mit Bindestrich, in Beschriftungen, Erklärtexten und
zusammengesetzten Meldungen.

### Die Festlegung

| vorher | jetzt |
|---|---|
| Unit frame(s) | Unitframe(s) |
| Health bar | Healthbar |
| Cast bar | Castbar |
| Click casting | Click-casting |
| Click profile | Click-profile |
| Click bindings | Click-bindings |
| Edit mode | Edit-mode |
| Ready check | Ready-check |
| Heal absorb | Heal-absorb |

Zusammen, wo die Schreibweise unter Addons üblich ist (Unitframe, Healthbar,
Castbar — wie schon Minimap, Spellbook, Mouseover, Cooldown); sonst Bindestrich.
50 Stellen.

### Was getrennt bleibt, und warum

- **Eigenschaft + Ding** („Border colour", "Icon size", "Corner radius",
  „Role icon", „Resource bar"): das ist im Englischen die richtige
  Schreibweise, ein Bindestrich wäre dort ein Fehler.
- **Eigenschaftswort + Hauptwort** („Incoming heals", „Permanent buffs").
- **Die deutschen Texte** sind geprüft: kein zusammengesetztes Hauptwort
  steht getrennt.

### Was man wissen muss

Ein wirklich englischer Client liefert seinen eigenen Text für den
Bearbeitungsmodus („Edit Mode", Blizzards Schreibweise). „Edit-mode" steht
also nur, wenn Sana von Hand auf Englisch gestellt ist.

### Prüfung

- `sprache_dry` 8: keine Zeile der englischen Tabelle und kein Muster
  schreibt einen der neun Begriffe getrennt; die drei aus der Leiste heißen
  wie festgelegt.
- `gegen100.py`: drei Gegenproben dazu (Beschriftung, Satz, Muster), alle rot.
- 38 Durchläufe, 6 Welten grün.

## 0.84.0 — `/sana preset schreiben`

Verlangt: ein Schalter als Text-Option, der das Preset neu schreibt.

### Die Befehle

- `/sana preset schreiben` — das aktive Profil wird das Preset.
- `/sana preset verwerfen` — zurück zum mitgelieferten.
- `/sana preset` — was gerade gilt (eigenes oder mitgeliefertes, mit Stand).

### Was der Befehl kann, und was nicht

**Ein Addon kann seine eigenen Dateien nicht schreiben.** `Kern/Preset.lua`
ändert sich aus dem Spiel heraus also nie. Der Befehl legt den Stand deshalb
kontoweit in die gespeicherten Daten (`SanaProfile.preset`):

- **Sofort:** „Preset laden" auf der Seite „Profile" nimmt von da an diesen
  Stand — für alle Charaktere des Kontos. Die Seite sagt „Das eigene Preset
  (Stand …)".
- **Erst mit der nächsten Fassung:** die mitgelieferte Datei. Dafür läuft
  `Werkzeug-preset.lua` über die SavedVariables; es nimmt jetzt genau den
  Stand, den der Befehl geschrieben hat, und nicht mehr das, was beim
  Abmelden gerade aktiv war. Erst damit überlebt der neue Stand gelöschte
  SavedVariables und kommt zu anderen Anwendern.

Der Befehl sagt das im Chat dazu.

### Was hineinkommt

Dasselbe wie bisher: Templates, Unitframes, Gruppe, Lage, Deckkraft,
Reichweite — ohne Klickbelegung, Zauberwahl der Reichweite, Skala, Fenster
und Minimapknopf. Geschrieben und geladen wird als Kopie: das Preset hängt
nicht am Profil, und ein daraus geladenes Profil verändert es nicht.

### Prüfung

- `profil_dry` 14: mitgeliefert ohne Befehl; schreiben legt das aktive Profil
  ab und lässt aus, was nicht hineingehört; Kopie in beide Richtungen;
  verwerfen; das Werkzeug nimmt den geschriebenen Stand samt Zeitangabe, ohne
  ihn weiter `SanaDB`; Werkzeug und Spiel nennen dieselben Teile.
- `gegen101.py`: 17 Gegenproben, alle rot, Nullmutation grün.
- 38 Durchläufe, 6 Welten grün.

## 0.85.0 — Englische Befehle

Verlangt: für alle deutschen Befehle ein englisches Äquivalent.

### Was sich ändert

Jeder Befehl, jedes Zusatzwort, jedes Unitframe und jede Seite hat ein
englisches Wort. **Beide Sprachen gehen immer** — gleich, wie Sana
eingestellt ist.

| deutsch | englisch |
|---|---|
| hilfe | help |
| kann | can |
| frei | unlock |
| zurueck | reset |
| skala | scale |
| seite, seiten | page, pages |
| vorlagen | templates |
| vererbung | inheritance |
| indikatoren | indicators |
| zustand | state |
| rollfach | roleslots |
| rollen | roles |
| deckkraft | opacity |
| reichweite | range |
| aggro | threat (aggro geht weiter) |
| hervorheben | highlight |
| schriften, texte, texturen | fonts, texts, textures |
| modulseiten | modulepages |
| klick | click |
| rund | round |
| leben | health |
| ressourcen | resources |
| auren | auras |
| faehigkeiten | abilities |
| heilvorschau | healprediction |
| gruppenziel | grouptarget |
| profile | profiles |
| klickprofil | clickprofile |
| charaktere | characters |

Gleich in beiden Sprachen: blizz, designer, minimap, portrait, preset, dispel.

**Zusatzwörter:** an/on, aus/off, bericht/report, empfohlen/recommended,
neu/new, probe/test, richten/repair, schreiben/write, seite/page, stil/style,
verwerfen/discard, zurueck/reset.

**Unitframes:** spieler/player, ziel/target, zielziel/targettarget,
fokus/focus, begleiter/pet, gruppe/group, gruppenziel/grouptarget.

**Seiten** (`/sana page …`): group, unitframes, clickcasting, inheritance,
editmode, designer, range, profiles.

### Die Hilfe

- `/sana help` zeigt die englische Hilfe, `/sana hilfe` die deutsche.
- Ein unbekanntes Wort zeigt die Hilfe in der Sprache, die Sana spricht.
- Jede nennt die andere.

### Was man wissen muss

- **Die Berichte bleiben deutsch** (seit 0.83.0 so entschieden): der
  englische Befehl ruft denselben Bericht. Die englische Hilfe sagt das.
- **Der Name eines Klickprofils wird nicht übersetzt:**
  `/sana clickprofile new` meint das Profil „new".

### Wie es gebaut ist

Die englischen Wörter sind Zweitnamen: ganz oben im Befehl werden sie auf das
deutsche Wort umgesetzt, danach läuft alles wie immer. Es gibt keinen zweiten
Zweig.

### Prüfung

- `befehle_dry` (neu, 6 Abschnitte): gelesen wird der Quelltext — jeder
  Befehl und jedes Zusatzwort darin hat ein englisches Wort oder ist als
  gleichlautend geführt; jedes englische Wort zeigt auf einen Befehl, den es
  gibt; der englische Befehl sagt Zeile für Zeile dasselbe wie der deutsche;
  Zusatzwörter, Unitframes, Seiten; Klickprofilnamen; die Hilfe.
  Ein neuer Befehl ohne englisches Wort fällt damit auf.
- `gegen102.py`: 16 Gegenproben, alle rot, Nullmutation grün.
- 39 Durchläufe, 6 Welten grün.

## 0.86.0 — Deckkraft aller Unitframes

Verlangt: ein genereller Opacity-Regler für die Unitframegruppen.

### Was sich ändert

- **Ein Regler „Deckkraft"** auf der Seite „Bearbeitungsmodus", neben der
  Skala (die Überschrift heißt jetzt „Größe und Deckkraft aller Unitframes").
  Von 0,20 bis 1,00 in Schritten von 0,05; Vorgabe 1,00 — wer nichts stellt,
  sieht keinen Unterschied.
- **Gilt für alle sieben Unitframes** auf einmal, sofort und auch im Kampf.
- **Die Reichweite wird daraufgerechnet:** bei Deckkraft 0,50 und „Deckkraft
  außerhalb" 0,45 steht ein Unitframe außer Reichweite auf 0,225. So bleibt
  „außer Reichweite" auch bei durchscheinenden Unitframes erkennbar.
- **Nicht bis null:** ein unsichtbares Unitframe nähme weiter Klicks an.
- `/sana deckkraft` (`/sana opacity`) nennt den Wert.
- Der Wert gehört zum Profil und kommt mit ins Preset.

### Wie es gebaut ist

`Kern/Deckkraft.lua` bleibt die eine Stelle, die `SetAlpha` ruft. Die Wünsche
gewinnen wie bisher über das Minimum; die Grunddeckkraft wird danach
malgenommen. Ein neuer Knopf steht gleich auf dem Wert, und der Regler setzt
hart — eine Blende je Rastpunkt liefe dem Zeiger hinterher.

### Zur Auslegung

„Für die Unitframegruppen" ist als EIN Wert für alle umgesetzt. Ein eigener
Wert je Unitframe (Spieler, Ziel, Gruppe …) wäre ein zweiter Schritt.

### Prüfung

- `deckkraft_dry` 12: Vorgabe voll; Stellen speichert und zieht jeden Knopf
  hart nach; Grund mal Wunsch; Zurücksetzen geht auf den Grund; rasten,
  klemmen, Unsinn, verdorbene Datenbank; ein neuer Knopf; Bericht; der Regler
  auf der Seite.
- Die Seite „Bearbeitungsmodus" war mit einer eigenen Reglerzeile 466 hoch bei
  440 nutzbaren — darum drei Spalten in einer Zeile.
- `gegen103.py`: 18 Gegenproben, alle rot, Nullmutation grün.
- 39 Durchläufe, 6 Welten grün.

### Was nur im Spiel messbar ist

- Ob drei Spalten (Skala, Deckkraft, Empfohlen) nebeneinander gut aussehen.
- Wie durchscheinende Unitframes über der Landschaft wirken — Farben mischen
  sich mit dem Boden.

## 0.87.0 — Porträt (3D): der bewegte Kopf des Charakters

Verlangt: ein Portraitindikator mit dem 3D-animierten Bild des Charakters
(Kopf).

### Was sich ändert

- **Neuer Katalogeintrag „Porträt (3D)"** im Designer (Inhalt `portrait3d`,
  Art Symbol, Vorgabe 40 × 40). Frei legbar und in der Größe stellbar wie
  jeder Indikator.
- Gezeigt wird das Modell der Einheit, die Kamera fest auf dem Kopf; es
  bewegt sich, wie es der Client für ein Portrait bewegt.
- Die Vorschau des Designers zeigt den eigenen Kopf.
- `/sana portrait` zählt die Modelle mit.

### Der Rückfall: das flache Bild

Ein Modell gibt es nur für eine Einheit, die der Client gerade darstellt —
ein Gruppenmitglied am anderen Ende der Zone hat keines. Darunter liegt darum
immer das flache Portrait; das Modell kommt nur darüber, wenn die Einheit
sichtbar ist und nach dem Setzen wirklich ein Modell geladen wurde. Sonst
steht das flache Bild da, kein Loch.

### Was das 3D-Portrait nicht kann

- **Keine Form:** rund und abgerundet gehen über eine Maske, und die schneidet
  nur Texturen. Das 3D-Portrait ist eckig.
- **Kein Grau bei tot/offline, kein Zoomregler.** Der Designer zeigt diese
  Reihen für das 3D-Portrait darum nicht.
- **Es liegt über den flachen Indikatoren:** ein Modell ist ein eigener
  Rahmen. Ein Text, der auf dem 3D-Portrait liegt, wird verdeckt.
- **Es kostet:** für Spieler, Ziel und Fokus nichts; in einem Schlachtzug mit
  vierzig Knöpfen ist ein bewegtes Modell je Knopf spürbar.

### Wie es gebaut ist

`Module/Portrait3D.lua` (neu), eine dritte Quelle neben den zwei flachen —
die bleiben unberührt. Die API ist nachgelesen (PlayerModel: `SetUnit`,
`SetPortraitZoom`, `ClearModel`, `GetModelFileID`; `UnitIsVisible`); keine
dieser Funktionen ist im Kampf gesperrt, hineingegeben werden nur der
Einheitenname und feste Zahlen. Ein Modell je Indikator, einmal angelegt und
wiederverwendet. Die Kamera wird nach jedem Setzen, Erscheinen und
Größenwechsel neu gestellt.

### Prüfung

- `portrait3d_dry` (neu, 8 Abschnitte): beide Ladedateien, Katalog,
  Ereignisse; Modell am Knopf mit Einheit und Kopfkamera; der Rückfall bei
  unsichtbarer Einheit, leerem Modell, werfendem `SetUnit`, Client ohne
  PlayerModel oder ohne `SetPortraitZoom`; ein Modell je Teil; der Vorrat.
- Die Stube hat dafür ein PlayerModel bekommen, das wirklich lädt, leer
  bleibt oder wirft.
- `gegen104.py`: 24 Gegenproben, alle rot, Nullmutation grün.
- 40 Durchläufe, 6 Welten grün.

### Was nur im Spiel messbar ist — und hier ist es viel

Die Prüfung kann nicht zeichnen. Offen ist:

- ob der Kopf gut im Bild sitzt (bei manchen Völkern und Kreaturen
  schneidet die Portraitkamera knapp),
- ob das Modell sich bewegt wie erwartet,
- wie es über dem Unitframe liegt und ob etwas Wichtiges verdeckt wird,
- ob es beim Zielwechsel und beim Näherkommen eines Gruppenmitglieds
  zuverlässig nachzieht.

## 0.88.0 — Neun neue Katalogeinträge: Mein Ziel, Defensive, Phase, Belebung, Beschwörung, PvP, Gruppennummer

Verlangt: Zielhervorhebung; Defensiv-Cooldowns als eigene Aurengruppe;
Phasen-, Wiederbelebungs- und Beschwörungs-Symbol; Gruppennummer und
PvP-Symbol.

### Was es im Katalog des Designers neu gibt

| Eintrag | Zeigt | Art |
|---|---|---|
| Mein Ziel (Rand) | gelber Rand um den, den ich im Ziel habe | Fläche mit Rand |
| Mein Ziel (Fläche) | dasselbe als gelbe Aufhellung | Fläche |
| Defensive Cooldowns | die großen eigenen Schadensreduktionen | Auren |
| Externe Defensive | was ein anderer auf jemanden gewirkt hat | Auren |
| Phasen-Symbol | in einer anderen Phase (nicht heilbar) | Symbol |
| Wiederbelebungs-Symbol | wird gerade wiederbelebt | Symbol |
| Beschwörungs-Symbol | beschworen / angenommen / abgelehnt | Symbol |
| PvP-Symbol | PvP-markiert: Horde, Allianz, jeder gegen jeden | Symbol |
| Gruppennummer | die Schlachtzugsgruppe 1 bis 8 | Text |

Phase, Belebung, Beschwörung und PvP gehen auch als Text; Phase und Belebung
dazu als Fläche oder Rand. Nichts davon liegt nach dem Laden von selbst auf
einem Unitframe — der Katalog ist der Weg.

Alles auch auf Englisch (My target, Defensive cooldowns, External defensives,
Phase icon, Resurrection icon, Summon icon, PvP icon, Group number).

### Was man wissen muss

- **Welche Zauber „defensiv" sind, entscheidet der Client**, nicht Sana: die
  zwei Gruppen filtern mit Blizzards eigenen Wörtern `BIG_DEFENSIVE` und
  `EXTERNAL_DEFENSIVE`. Es gibt keine eigene Zauberliste und keinen
  Kennungsfilter. Zwei Einträge statt einem, weil ein Filter die beiden
  Wörter nicht mit „oder" verbinden kann.
- **Mein Ziel** geht über denselben Weg wie das Anführersymbol: die Antwort
  auf „ist das mein Ziel?" kann geheim sein und wird darum nur
  weitergereicht, nie gelesen. Es wirkt also auch dann.
- **Phase** muss den Wert lesen. Ist er geheim, schweigt die Anzeige; für
  jemanden, der offline ist, zeigt sie nichts (so fragt auch Blizzard).
- **Die drei Symbole liegen in der Mitte**, wo Blizzards Schlachtzugsrahmen
  sie zeigt. Wer zwei davon zugleich benutzt, rückt eines.
- **Gruppennummer:** im Gruppenrahmen kommt sie aus dem Platz im
  Schlachtzug; außerhalb eines Schlachtzugs bleibt das Feld leer.
- **PvP:** wo der Client Blizzards eigene Auskunft für Addons hat, wird die
  genommen; sonst fragt Sana selbst und zeigt nur, was lesbar ist.

### Wie es gebaut ist

- Sechs neue Quellen in `Module/Zustand.lua` (`meinziel`, `phase`,
  `belebung`, `beschwoerung`, `pvp`, `gruppennummer`); die Bilder sind
  Blizzards Atlanten aus dem Schlachtzugsrahmen und dem Spielerrahmen.
- Zwei neue Sorten in `Module/Auren.lua` (`aurenDefensiv`, `aurenExtern`),
  je ein eigener Behälter wie bei Buffs und Debuffs.
- Alle Funktionen und Ereignisse sind in Blizzards Quellbaum nachgelesen;
  die Belegstellen stehen an den Stellen im Code.

### Prüfung

- `sechs_dry` (neu, 10 Abschnitte): Anmeldung, Arten, Katalog; je Quelle der
  Weg über das Ereignis bis an die Fläche, mit lesbarem und mit geheimem
  Wert; die Vorschau ohne Charakter; der Vorrat; die zwei Aurengruppen mit
  ihrem Filter und ohne die Karte der Entfernbaren.
- `gegen105.py`: 30 Gegenproben, alle rot, Nullmutation grün. Eine Gegenprobe
  fand einen überflüssigen Haken — er ist entfernt.
- 41 Durchläufe, 6 Welten grün.

### Was nur im Spiel messbar ist

- **Ob die Atlasnamen auf dem Forever-Client ein Bild tragen**
  (`RaidFrame-Icon-Rez`, `-Phasing`, `-SummonPending` …,
  `UI-HUD-UnitFrame-Player-PVP-…`). Sie stehen in seinem Quelltext; gesehen
  hat sie die Prüfung nicht. Bleibt ein Symbol leer, lässt sich am Indikator
  eine eigene Datei wählen.
- **Welche Zauber die zwei defensiven Gruppen wirklich zeigen** — und ob der
  Forever-Client die Filterwörter schon bedient.
- Ob der gelbe Zielrand neben Bedrohung und Mouseover gut zu unterscheiden ist.

## 0.89.0 — Englisch, wie es Muttersprachler schreiben

Verlangt: die Begriffe für englische Muttersprachler anpassen.

### Was sich ändert

0.83.1 hatte die festen Begriffe zusammen oder mit Bindestrich geschrieben
(„Unitframes", „Click-casting", „Edit-mode"). Das ist zurückgenommen. Das
Englische folgt jetzt dem, was Blizzards englischer Client schreibt:

| vorher (0.83.1) | jetzt |
|---|---|
| Unitframes | Unit Frames |
| Click-casting | Click Casting |
| Edit-mode | Edit Mode |
| Ready-check | Ready Check |
| Healthbar, Castbar | Health Bar, Cast Bar |
| Heal-absorb | Heal Absorb |
| Click-profile, Click-bindings | Click Profile, Click Bindings |

- **Title Case für kurze Beschriftungen** (Seitennamen, Regler, Haken,
  Katalogeinträge): „Border Color", „Icon Size", „Show Minimap Button",
  „Gray When Dead". Sätze und Hinweistexte bleiben normale Sätze.
  Das behebt auch, was in der Leiste ursprünglich störte: das kleine zweite
  Wort in „Unit frames".
- **Amerikanische Schreibung**, wie der Client: color, center, gray,
  channeling, catalog.
- Die englische Chat-Hilfe ist mitgezogen.

203 Einträge geändert. Das Deutsche ist unberührt.

### Prüfung

- `sprache_dry` 8 (umgestellt): keine alte Schreibweise und keine britische
  mehr, in Einträgen und Mustern; kurze Beschriftungen enden groß; keine
  Farbmarke ist dabei großgeschrieben worden (`|C…`, `|R` kennt der Client
  nicht — das war beim Umstellen zweimal passiert und ist behoben).
  Die Prüfung fand zwei Beschriftungen, die das Umstellen übersehen hatte
  („Measured with", „Indicator on").
- `gegen100.py`: fünf Gegenproben dazu, alle rot.
- 41 Durchläufe, 6 Welten grün.

### Was offen bleibt

Geprüft ist die Schreibweise, nicht der Stil: ob jede Formulierung so klingt,
wie ein Muttersprachler sie wählen würde, sieht nur einer. Vor einer
Veröffentlichung lohnt ein Gegenlesen der längeren Hinweistexte.

## 0.89.1 — Seite „Reichweite": der Berichtsblock ist weg

Gemeldet mit Bild: „ich glaub das kann raus".

Unter den Einstellungen der Seite „Reichweite" stand ein Diagnoseblock:
Überschrift „Bericht von diesem Client", Knopf „Neu messen", sieben
abgeschnittene Zeilen — deutsch auch im englischen Fenster. Er ist entfernt.

Der Bericht selbst bleibt, ungekürzt: `/sana reichweite` (`/sana range`).

`modulseiten_dry` 4 hält fest, dass Block, Überschrift und Knopf nicht mehr
auf der Seite stehen und der Befehl weiter berichtet. 41 Durchläufe, 6 Welten
grün.

## 0.90.0 — Klickzauber: „Max. Rang" je Zuweisung

Verlangt: eine Option, dass automatisch immer der höchste Rang verwendet
wird — einstellbar an jeder Zuweisung.

### Was sich ändert

- **Neuer Haken „Max. Rang"** an jeder Zeile der Seite „Klickzauber"
  (englisch „Max Rank"), mit eigener Spalte in der Kopfzeile.
- **Gesetzt:** der Klick wirkt immer den höchsten Rang, den der Charakter
  kann — auch den, der erst mit dem nächsten Stufenaufstieg dazukommt. Die
  Zuweisung muss dann nicht mehr nachgezogen werden.
- **Nicht gesetzt:** wie bisher genau der Rang, der in der Liste gewählt ist
  (zum Beispiel bewusst ein kleiner Rang zum Manasparen).
- **Je Zuweisung:** derselbe Zauber kann auf einer Taste mit festem Rang und
  auf einer anderen mit dem höchsten liegen.
- Der Haken steht nur da, wo der gewählte Zauber einen Rang hat. Bei einem
  Zauber ohne Rang, bei Makros und auf einem Client ohne Ränge erscheint er
  nicht — er täte dort nichts.
- Bestehende Zuweisungen bleiben, wie sie sind: der Haken ist anfangs aus.
- `/sana klick` nennt es („höchster Rang").

### Wie es gebaut ist

Der Weg ist der des Spiels: `/cast Heilung` nimmt den höchsten Rang,
`/cast Heilung(Rang 4)` genau den vierten. Mit dem Haken geht der bloße Name
in den Makrotext. Sana fragt dafür nichts ab und führt keine Rangliste; das
Spiel entscheidet beim Wirken.

Die Zeile hat jetzt sechs Spalten statt fünf; Taste, Zauber und „Tote" haben
je etwas Breite abgegeben.

### Prüfung

- `rang_dry` (neu, 6 Abschnitte): der Makrotext mit und ohne Haken; zwei
  Zuweisungen desselben Zaubers nebeneinander; zusammen mit „Tote"; ein
  Zauber ohne Rang; was wirklich am Knopf steht, auch nach dem Umschalten;
  der Haken auf der Seite — er schreibt nur seine Zeile und steht nur da, wo
  es einen Rang gibt; der Bericht.
- `gegen106.py`: 14 Gegenproben, alle rot, Nullmutation grün. Eine fand eine
  zu weiche Prüfung der Kopfzeile (der Haken trägt dieselben Wörter) — sie
  ist geschärft.
- 42 Durchläufe, 6 Welten grün.

### Was nur im Spiel messbar ist

- Ob sechs Spalten in der Zeile gut Platz haben — vor allem, ob lange
  Zaubernamen in der schmaleren Spalte noch lesbar sind.
- Dass der Klick wirklich den höchsten Rang wirkt: die Prüfung sieht den
  Makrotext, nicht den Zauber.

## 0.90.1 — Fenster ziehen: alles rückt mit, auf jeder Seite

Gemeldet mit Film: beim Vergrößern und Verkleinern des Fensters blieben auf
der Seite „Klickzauber" die Knopfreihe und der Hinweis unter der Liste stehen
— kleiner gezogen hingen sie unter dem Fenster heraus, größer gezogen lief
die Liste über sie hinweg. Verlangt: komplett prüfen, damit nicht an anderer
Stelle Ähnliches auftritt.

### Der Grund — und er galt für jede Seite

Jeder Baustein hing an einem festen Punkt unter der Oberkante, gerechnet
einmal beim Bauen. Ändert später ein Baustein seine Höhe, wusste alles
darunter nichts davon. (Für die Klickseite stand das seit 0.57.0 als offene
Schuld im Kommentar.)

### Was gefunden und behoben ist

1. **Klickzauber: Knopfreihe und Hinweis unter der Liste** — der Fall aus
   dem Film. Sie rücken jetzt mit der Liste.
2. **Hinweistexte, die beim Schmalerziehen umbrechen** („Bearbeitungsmodus",
   „Reichweite"): der Hinweis wurde eine Zeile höher, was darunter stand,
   blieb stehen und wurde überdeckt. Rückt jetzt.
3. **Das Fenster ließ sich kleiner ziehen, als seine Seiten hoch sind.** Auf
   „Gruppe" und „Bearbeitungsmodus" hing der untere Teil dann um über 100
   Einheiten heraus. Die Mindesthöhe ist jetzt die Vorgabehöhe: größer
   ziehen geht, kleiner als die Vorgabe nicht mehr.
4. **Die Liste der Klickseite war je nach Vorgeschichte 8 Einheiten zu hoch**
   — ihre Höhe wurde mit der Kopfzeile der Seite gerechnet, die vorher offen
   war. Wird jetzt bei jedem Seitenwechsel nachgerechnet.
5. **Der Hinweis „Zauber: Liste oder Kennung tippen" stand doppelt da**, über
   und unter der Knopfreihe (im Film zu sehen). Einer ist weg; die Liste hat
   seinen Platz bekommen.

### Wie es gebaut ist

Der Stapel wird mitgeschrieben: was wohin gehängt wurde und woran es hängt.
`F.Neustapeln` legt ihn daraus neu, mit den Höhen von jetzt — bei jedem Zug
am Fenster und bei jedem Seitenwechsel. Ein Weg für alle Fälle, statt je
Seite eine Sonderlösung. Die rechte und linke Spalte des Designers legen ihre
Teile selbst und sind ausgenommen (`F.LegtSelbst`).

### Prüfung

- `ziehen_dry` (neu): für **jede Seite und jede Lasche**, bei sieben
  Fenstergrößen (höher, niedriger, breiter, schmaler, zurück), wird jedes
  sichtbare Teil mit einer Welt verglichen, in der das Fenster gleich in
  dieser Größe gebaut wurde — die Lage muss dieselbe sein. Dazu: nichts ragt
  unten heraus, nichts liegt in einem Rollfach, unter dem es steht; Neulegen
  ohne Anlass bewegt nichts.
- Die Attrappe rechnet einen Ankerpunkt nur einmal — genau dieser Fehler war
  in ihr unsichtbar. Der Lauf rechnet die Lage darum selbst aus Ankern und
  aktuellen Höhen nach.
- Die Fälle 2, 3 und 4 hat erst dieser Lauf gefunden, ebenso dass ein
  Neulegen die Designerspalte zerreißen würde (in der kargen Welt).
- `gegen107.py`: 16 Gegenproben, alle rot, Nullmutation grün.
- 43 Durchläufe, 6 Welten grün.

### Was nur im Spiel messbar ist

- Ob das Mitrücken beim Ziehen flüssig aussieht.
- Der Designer: seine zwei Spalten haben eigenes Legen und sind mitverglichen,
  aber die schwebende Vorschau daneben ist nicht Teil dieses Laufs.

## 0.90.2 — Jeder Charakter hat sein eigenes Klickprofil

Gemeldet: ein neuer Charakter (Priester) hat Klickzauber belegt — und damit
die Belegung des anderen Charakters überschrieben. Verlangt: das Klickprofil
muss immer charakterbezogen sein.

### Der Fehler

Jeder Charakter ohne eigene Wahl fiel auf das gemeinsame Profil „Standard".
„Charakterbasiert" hieß bis 0.90.1 nur: je Charakter eine *Wahl* — die
Belegung selbst teilten sich alle, die nie etwas gewählt hatten. Wer als
neuer Charakter belegte, schrieb in die Belegung der anderen.

### Was sich ändert

- **Ein neuer Charakter bekommt ein eigenes, frisches Klickprofil** mit den
  zwei Vorgabezeilen (Ziel wählen, Menü) — nicht die Zauber einer anderen
  Klasse. Es heißt wie der Charakter.
- **Charaktere, die sich bisher „Standard" geteilt haben, werden getrennt:**
  beim nächsten Anmelden bekommt jeder eine eigene Kopie. Keiner verliert
  dabei etwas, und was er danach ändert, trifft keinen anderen mehr.
- **Bewusst teilen geht weiter:** wer auf der Seite „Profile" das Klickprofil
  eines anderen Charakters wählt, teilt es mit ihm — und das bleibt so.
- Derselbe Charaktername auf zwei Realms bekommt zwei Profile.
- `/sana klickprofil` nennt die Regel.

### Was das Update NICHT zurückholt

Die Belegung, die schon überschrieben wurde. Das Trennen kopiert, was beim
Anmelden in „Standard" steht — und das ist jetzt die des Priesters. Die alte
Belegung steht noch in der Sicherung, die der Client beim Speichern anlegt
(`Sana.lua.bak`); sie ist gesichert und wird getrennt zurückgespielt.

### Prüfung

- `klickprofil_dry` 11: der gemeldete Fall (Druide belegt, neuer Priester
  belegt, der Druide hat seine Belegung noch); die Lage aus dem Feld (vier
  Charaktere auf „Standard" — jeder bekommt seine Kopie, keiner sieht danach
  die Änderung eines anderen); der erste Charakter behält „Standard"; zwei
  Realms; bewusst geteilt bleibt geteilt; nichts entsteht doppelt.
- `gegen108.py`: 10 Gegenproben, alle rot, Nullmutation grün.
- 43 Durchläufe, 6 Welten grün.

## 0.90.3 — „Charakter wählen" wirkt auf jeder Taste

Gemeldet mit Bild: „Umsch + Links" auf „Charakter wählen" (Choose Character)
— und der Klick tut nichts.

### Der Grund

Blizzards eigener Klick-Handler liegt vor Sanas Belegung, und er lässt die
Arten „Ziel wählen" und „Menü" nur auf den Tasten durch, auf denen das Spiel
sie von Haus aus führt: Linksklick und Rechtsklick, beide ohne Zusatztaste.
Auf jeder anderen Taste verwirft er den Klick stillschweigend. Das stand seit
langem als Grenze im Kopf von `Klick/Klickzauber.lua` — benannt, aber nicht
behoben.

### Was sich ändert

- **„Charakter wählen" auf jeder anderen Taste als dem bloßen Linksklick**
  wird als Makro gesetzt (`/target [@mouseover]`) — das hält Blizzard nicht
  auf. Es ist derselbe Weg, den die alte Belegung schon von Hand gebaut
  hatte (Umsch + Links als Makrotext). Gilt auch für Mausrad und Tastatur.
- **Auf dem bloßen Linksklick bleibt es, wie es war:** nur dort legt ein
  Klick einen Zauber, der gerade auf sein Ziel wartet, auf den angeklickten
  Charakter.
- **„Menü öffnen" lässt sich so nicht retten** — ein Menü öffnet kein Makro.
  Auf einer anderen Taste als dem bloßen Rechtsklick tut es weiter nichts;
  die Zeile sagt das jetzt in Rot direkt auf der Seite, und `/sana klick`
  schreibt „WIRKT NICHT" dazu.
- „Fokus setzen" und „Unterstützen" waren nie betroffen.

### Prüfung

- `bindung_dry` 12: „Charakter wählen" auf acht Tasten (bloßer Linksklick,
  mit Zusatztasten, Rechts, Mitte, Rad, Tastatur); das Menü mit und ohne
  Warnung; am Knopf die Belegung aus dem Bild; der Bericht.
- `gegen109.py`: 10 Gegenproben, alle rot, Nullmutation grün.
- 43 Durchläufe, 6 Welten grün.

### Was nur im Spiel messbar ist

Die Attrappe führt Blizzards Handler nicht aus. Geprüft ist, was am Knopf
steht — dass der Klick damit durchkommt, folgt aus Blizzards Quelltext und
daraus, dass derselbe Makrotext in der alten Belegung schon funktioniert hat.

## 0.91.0 — Jeder Charakter hat sein eigenes Einstellungsprofil

Verlangt: nach den Klickprofilen auch charakterbezogene Unitframe-Profile.

### Was sich ändert

Bisher stand jeder Charakter ohne eigene Wahl auf „Standard" — und alle, die
darauf standen, teilten sich eine Einstellung: was einer verschob oder
umstellte, galt für alle. Jetzt:

- **Ein neuer Charakter bekommt ein eigenes Profil**, benannt nach ihm — als
  **Kopie** dessen, was gerade eingestellt ist. Das Aussehen der Unitframes
  kommt also mit; was er danach ändert, ist seins.
  (Anders als bei den Klickprofilen, die frisch anfangen: fremde Zauber nützen
  einer anderen Klasse nichts, das Aussehen schon.)
- **Charaktere, die sich ein Profil geteilt haben, werden getrennt:** beim
  nächsten Anmelden bekommt jeder eine eigene Kopie. Keiner verliert etwas.
- **Wer allein auf seinem Profil steht, behält es** — auch unter seinem
  bisherigen Namen (zum Beispiel „Preset").
- **Bewusst teilen geht weiter:** wer auf der Seite „Profile" das Profil eines
  anderen Charakters wählt, teilt es mit ihm, und das bleibt so.
- Der erste Charakter eines Kontos behält „Standard".
- `/sana profile` nennt die Regel.

Der Profilwechsel wirkt wie bisher nach `/reload`; das Trennen geschieht beim
Anmelden und braucht kein eigenes.

### Prüfung

- `profil_dry` 15: erster Charakter; neuer Charakter mit Kopie, deren
  Änderung den ersten nicht trifft; vier Charaktere auf „Standard" (jeder
  bekommt seine Kopie, keiner sieht die Änderung eines anderen, jedes Profil
  steht genau einmal in der Datei); bewusst geteilt bleibt geteilt; nichts
  entsteht doppelt; ein Bestandsnutzer bekommt keine Kopie neben „Standard".
- Gegen die echten gespeicherten Daten gefahren: alle vier Charaktere melden
  sich fehlerfrei an, jeder mit eigenem Einstellungs- und Klickprofil.
- `gegen110.py`: 9 Gegenproben, alle rot, Nullmutation grün.
- 43 Durchläufe, 6 Welten grün.

## 0.91.1 — Der Name des Vorbilds steht nirgends mehr

Verlangt: Sana ist eine komplett eigene Entwicklung — alle Hinweise auf das
Addon, das einmal Inspiration war, sollen aus dem Paket; die Nennung kommt
später in die Beschreibung.

### Was sich ändert

- In **53 Dateien** — Quelltext, Prüfungen, Changelog, README — stand der
  Name in rund 440 Kommentarzeilen. Er ist überall ersetzt:
  - „Vorgänger" meint das frühere private Addon-Projekt des Autors, aus dem
    einzelne Techniken stammen;
  - „Vorbild" meint das fremde Addon, wo von dessen Verhalten die Rede war.
- Bezeichner aus dessen Quelltext, die in Erklärungen zitiert waren
  (Tabellen-, Rahmen- und Pfadnamen), sind neutral geschrieben.
- Wörtliche Zitate aus Aufträgen sind an dieser einen Stelle angepasst.
- Das README beschreibt die Herkunft ohne Namen.

**Am Code ist nichts geändert** — es sind ausschließlich Kommentare und Texte.

### Prüfung

- `gerippe_dry` 4a (neu): kein einziges der mitgelieferten und
  mitversionierten Textstücke nennt den Namen noch — nicht im Code und nicht
  in Kommentaren. Ausgenommen sind zwei Stellen, die Blizzard gehören (eine
  Methode zum Schneiden von Bildkacheln und ihr Argument). Eine Gegenprobe
  mit einer eingefügten Zeile schlägt an.
- 43 Durchläufe, 6 Welten grün.

### Was bleibt

- Die Versionsgeschichte (git) enthält die alten Fassungen weiter.
- Verweise auf Dateien des Vorgängers (Pfad und Zeile) stehen noch als
  Belegstellen in den Kommentaren; sie nennen den Namen nicht.

## 0.91.2 — Die Begleittexte auch auf Englisch

Verlangt: die entsprechenden Dateien auch in Englisch verfügbar machen.

### Was sich ändert

- **`README.md` ist jetzt englisch** (das ist die Datei, die Portale und
  Repositorien als erste zeigen); die deutsche Fassung liegt daneben als
  `README.de.md`. Beide verweisen aufeinander.
- **Beide README sind auf dem heutigen Stand.** Die alte nannte noch „Stand
  0.31.0" und kannte weder Designer-Templates noch Sprachen, Preset,
  Profile je Charakter oder die neueren Indikatoren.
- **`CHANGELOG.en.md` (neu):** die Versionsgeschichte auf Englisch, eine Zeile
  je Fassung, von 0.1.0 an. Der ausführliche Changelog — Begründungen,
  Belegstellen, Prüfnotizen — bleibt deutsch und ist dort verlinkt.
- **Die Addon-Beschreibung in beiden TOC** ist englisch, mit deutscher
  Fassung für deutsche Clients (`Notes-deDE`). „Arbeitstitel" steht nicht
  mehr da.
- `CHANGELOG.en.md` wird wie `CHANGELOG.md` nicht in die Spielordner verteilt.

### Was deutsch bleibt

Quelltext, Kommentare und Prüfgerüst. Beide README sagen das.

### Prüfung

- `gerippe_dry` 4c (neu): jede Fassung, die der deutsche Changelog führt,
  hat ihre Zeile in der englischen Versionsgeschichte, in derselben
  Reihenfolge — eine neue Fassung ohne englische Zeile fällt auf. Dazu: beide
  README sind da und verweisen aufeinander; beide TOC tragen die englische
  und die deutsche Beschreibung.
- 43 Durchläufe, 6 Welten grün.

## 0.91.3 — Die Reichweite auf eigenen Füßen

Verlangt: vor einer Veröffentlichung die Herkunft des Codes und den
Verlauf prüfen und bereinigen, was dabei auffällt.

### Was die Prüfung ergab

Sanas 46 Lua-Dateien gegen den Quelltext des Vorbilds verglichen: keine
einzige gleiche Codezeile. Eine Stelle fiel auf -- die Vorgaben der
Reichweitenmessung trugen dieselben Kennungen in derselben Anordnung.

### Was sich ändert

- **Die Kandidaten der Reichweite sind neu hergeleitet,** aus
  LibRangeCheck-3.0 (MIT); Auswahl und Reihenfolge sind Sanas. Beide
  README nennen die Quelle.
- **Jede Klasse mit Wiederbelebung hat jetzt einen Zauber für Tote**
  (bisher nur der Rufer): ein toter Mitspieler außer Reichweite wird
  abgeblendet. Der Hexenmeister misst seinen Begleiter mit Lebenslinie.
- **Mehr Kandidaten je Klasse,** damit auch ein niedriger Charakter
  einen Zauber findet. Der Paladin misst Gegner zuerst mit Heiliger
  Schock (40 Meter), der Schurke mit Vergiftetes Messer.
- **Der Gegenstandsrückfall geht nach der Weite der Klasse** (40 Meter,
  Rufer 25) und hat je Weite mehrere Gegenstände: schweigt der erste,
  antwortet der nächste. Der Paladin misst dort jetzt 40 statt 30 Meter.
- **Kommentare:** Verweise mit Datei und Zeile in einen fremden Quellbaum
  sind entfernt, ebenso zwei wörtliche Zitate.
- **Prüfdaten:** die Namen in zwei Trockenläufen sind erfunden.

### Geprüft

`reichweite_dry` 4g (Auferstehung des Priesters) und 4h (Weite der
Klasse, zweiter Gegenstand), je mit Gegenprobe. `gerippe_dry` 4d hält
fremde Dateipfade und die alten Namen aus dem Paket.

Im Spiel ungeprüft: die neuen Kandidaten und die Messung auf Toten.

## 0.91.4 — Ein eigenes Logo, auch am Minimapknopf

Verlangt: ein Logo entwickeln (gewählt: das goldene S im grünen
Medaillon) und den Minimapknopf daran anpassen.

### Was sich ändert

- **Sana hat ein Logo:** `Media/Logo/Sana.tga`, ein goldgerahmtes
  Medaillon mit dem S als Balken. Beide TOC nennen es als `IconTexture`,
  es steht damit in der Addon-Liste des Spiels.
- **Der Minimapknopf zeigt das Logo** (`Media/Logo/Knopf.tga`, die Scheibe
  ohne Goldrand -- den Rand stellt Blizzards Ring). Bisher lag dort
  Blizzards Heilersymbol, das viele Addons tragen.
- **Kein Atlas mehr am Knopf.** Das Symbol ist eine Datei im Addon selbst;
  die Atlasfrage und der Rückfall auf den Anfangsbuchstaben sind weg.
- **Das Spielpaket ist schlanker:** die Python-Erzeuger unter `Media` und
  die SVG-Quellen des Logos werden nicht mehr mitverteilt.

### Geprüft

`minimap_dry` 4 und 7 (Symbol ist das Logo, mit und ohne Atlas, Datei
liegt im Paket), mit Gegenprobe. `gerippe_dry` 4e: beide TOC nennen das
Logo, beide Dateien sind unkomprimierte 32-Bit-TGA mit Zweierpotenz.

Im Spiel ungeprüft: wie das Logo im Ring und in der Addon-Liste sitzt.

## 0.91.5 — Das Logo am Optionsfenster

Verlangt: das Logo auch oben links in das Optionsfenster.

### Was sich ändert

- **Das Fenster trägt das Logo an der linken oberen Ecke,** 36 groß und
  ein Stück über die Ecke hinaus, wie die Portraits an Blizzards
  Fenstern. Es ist eine Fläche des Griffs: das Fenster lässt sich auch
  am Logo ziehen.

### Geprüft

`voll_dry` 7c: Datei, Lage über der Ecke, oberhalb des Seitentitels,
nimmt keine Maus; mit Gegenprobe.

Im Spiel ungeprüft: wie es auf dem Rahmen der Vorlage sitzt.

## 0.92.0 — Klassenressourcen: runde Punkte und eigene Farbe

Verlangt: bei den Klassenressourcen die Option für runde Punkte und die
Festlegung einer eigenen Farbe.

### Was sich ändert

- **„Runde Punkte"** (Designer, Indikator „Klassenressourcen"): jeder
  Punkt wird ein Kreis. Der Durchmesser ist die kleinere seiner zwei
  Kanten, die Plätze verteilen sich wie bisher -- die Leiste bleibt so
  breit, wie sie eingestellt ist. Eine Rune, die sich füllt, ist ein
  Kreis, der sich füllt.
- **„Eigene Punktfarbe"** mit dem Farbwähler „Punktfarbe" daneben. Ohne
  den Haken färbt weiter der Ressourcentyp; die Klassenfarbe geht der
  eigenen Farbe vor, wie bei jeder anderen Art.
- **Die Vorschau im Designer zeigt beides.**
- Zwei neue Felder in der Vorlage (`punkteRund`, `eigenfarbe`), beide in
  der Vorgabe aus: eine bestehende Leiste sieht aus wie vorher.
- Englisch: Round Points, Custom Point Color, Point Color.

### Geprüft

`ressourcen_dry` 9c (Farbe nur mit Haken, Klasse geht vor, abschaltbar),
9d (Kreis, eine Maske an Grund und Füllung, nichts doppelt, abschaltbar)
und 9e (Abbild im Designer), mit sieben Gegenproben. `designer_dry` führt
die zwei neuen Reihen.

Im Spiel ungeprüft: wie Blizzards Kreismaske auf einem StatusBar wirkt.

## 0.93.0 — Klassenressourcen: enger und als Stapel

Verlangt: „die Punkte müssen enger zusammenrückbar sein" und „die
Klassenressourcen 90 Grad drehbar, dass man die fünf Punkte oder Balken
neben oder im Unitframe wie einen Stapel hat".

### Was sich ändert

- **Runde Punkte stehen jetzt im Abstand nebeneinander.** Der
  Durchmesser ist die Höhe des Indikators, der Schritt ist Durchmesser
  plus „Abstand der Punkte" -- mit Abstand 0 berühren sie sich. Die
  Breite gilt bei runden Punkten nicht mehr; 0.92.0 hatte die Kreise auf
  die Breite verteilt, und dann ließ sich der Zwischenraum nicht
  verkleinern.
- **„Senkrecht stapeln"**: die Leiste um 90 Grad gedreht, der erste
  Punkt unten. „Breite" ist dann die Länge des Stapels, „Höhe" seine
  Dicke; Breite 0 heißt die Höhe des Knopfes. Die Punkte füllen sich
  auch senkrecht -- eine Rune lädt von unten nach oben. Geht mit
  eckigen wie mit runden Punkten.
- Ein Hinweis unter den Haken sagt, was Breite und Höhe in den beiden
  Fällen bedeuten. Die Vorschau im Designer zeigt beides.
- Gerechnet wird an einer Stelle (`I.PunkteLage`), für Spiel und Abbild.
- Englisch: Stack Vertically, dazu der Hinweis.

### Geprüft

`ressourcen_dry` 9f (Schritt und Leistenbreite runder Punkte, Abstand 0)
und 9g (Stapel: Maße, Reihenfolge, Füllrichtung, Breite 0, rund und
senkrecht zusammen, zurück), mit fünf Gegenproben.

Im Spiel ungeprüft.

## 0.93.1 — Klassenressourcen: das Maß eines Punktes

Gemeldet am Bild: senkrecht gestapelt standen die Balken hochkant
übereinander, eine schmale Säule. Verlangt: „die einzelnen Balken müssten
auch gedreht, oder besser wäre, wenn sie einen eigenen Breite/Höhe-Regler
bekommen, der dann die fünf Balken gemeinsam ändert".

### Was sich ändert

- **„Breite eines Punktes" und „Höhe eines Punktes"**, zwei Regler für
  alle Punkte gemeinsam. So wird aus fünf breiten, flachen Balken ein
  Stapel -- oder eine Reihe, wenn „Senkrecht stapeln" aus ist.
- **0 heißt wie bisher:** die Punkte teilen sich Breite und Höhe des
  Indikators. Ist ein Punktmaß gesetzt, ist die Leiste so groß wie ihre
  Punkte samt Abständen.
- **Gefüllt wird entlang der längeren Kante:** ein breiter Balken lädt
  von links, ein hoher von unten -- gleich in welcher Lage die Leiste
  steht.
- **Rund:** der Durchmesser ist die kleinere Kante des Punktes.
- Englisch: Point Width, Point Height, dazu der Hinweis.

### Geprüft

`ressourcen_dry` 9h (Maße im Stapel und in der Reihe, Schritt,
Leistengröße, Füllrichtung, 0 stellt zurück), mit vier Gegenproben.

Im Spiel ungeprüft.

## 0.94.0 — Senkrecht für Auren und Balken

Verlangt: „die gleiche Möglichkeit bei allen Indikatoren für Buff,
Debuff, Entfernbar, Kopfleiste, Gesundheit -- also überall, wo es
sinnvoll sein könnte". Nachgefragt und bestätigt: die Drehung für Auren,
Gesundheitsleiste, Ressourcenbalken und Zauberbalken; runde Auren nicht.

### Was sich ändert

- **Auren (Buffs, Debuffs, Defensiv, Extern): „Senkrecht stapeln".** Die
  Symbole stehen als Spalte statt als Reihe. Das legt der Client selbst
  aus (`SetFlowLayoutAxis`); umgebrochen wird dann an der Höhe des
  Unitframes statt an seiner Breite. Der einzelne Platz der bannbaren
  Debuffs hat den Haken nicht -- ein Symbol lässt sich nicht stapeln.
- **Gesundheitsleiste: „Senkrecht füllen".** Sie füllt von unten nach
  oben. Die Heilvorschau liest die Richtung am Balken ab, hängt sich an
  die Oberkante der Füllung und wächst nach oben; Schild und
  Heilabsorption füllen ebenfalls senkrecht.
- **Ressourcenbalken: „Senkrecht füllen".**
- **Zauberbalken: „Senkrecht füllen".** Das Symbol sitzt dann unten und
  ist so breit wie der Balken, die Leiste steht darüber. Zaubername und
  Zeit haben hochkant wenig Platz.
- **Ein Feld für alle:** `senkrecht`. Der Haken der Klassenressourcen
  hieß bis 0.93.1 `punkteSenkrecht`; bestehende Einträge ziehen beim
  Laden um.
- Der Haken steht im Designer in einer gemeinsamen Reihe, je nach Art
  mit der passenden Beschriftung. Englisch: Stack Vertically, Fill
  Vertically.
- Die Kopfleiste und Flächen brauchen keinen Haken: sie sind Rechtecke,
  hochkant macht man sie über Breite und Höhe.

### Geprüft

`voll_dry` 4h3 (Achse, Umbruch, zurück), `heilvorschau_dry` 2b
(Lebensbalken und alle Lagen senkrecht, Anker an der Oberkante, zurück),
`faehigkeiten_dry` 3b, `ressourcen_dry` 3b und 3c (Umzug des alten
Feldes), `designer_dry` 14 (Abbild der Auren als Spalte). Neun
Gegenproben.

Im Spiel ungeprüft -- insbesondere, in welche Richtung der Client eine
senkrechte Aurengruppe wachsen lässt.

## 0.94.1 — Die Maus lässt das 3D-Portrait in Ruhe

Gemeldet: „wenn ich mit der Maus über das 3D-Portrait hovere, resettet
sich die Animation, das ist schon störend -- die Maus sollte da keine
Reaktion auslösen".

### Die Ursache

Das Überfahren eines Unitframes frischte den GANZEN Knopf auf, damit der
Mouseover-Indikator seinen Rand zeigt. Dabei wurde auch das 3D-Portrait
neu gefüllt -- `SetUnit`, und die Animation begann von vorn.

### Was sich ändert

- **Die Maus frischt nur noch die Quelle „mouseover" auf.** Sie ändert
  genau einen Zustand, und den liest genau diese Quelle. Alles andere am
  Unitframe bleibt beim Überfahren, wie es ist -- auch billiger.

### Geprüft

`portrait3d_dry` 9: Betreten und Verlassen setzen das Modell nicht neu,
mit Gegenprobe. `hervorheben_dry` unverändert grün: der Mouseover-
Indikator schaltet weiter.

## 0.94.2 — Die Lücke im Kopf des Designers

Gemeldet am Bild: „die UI sieht etwas unaufgeräumt aus, bitte aufräumen".

### Die Ursache

Im Kopf des Designers klaffte zwischen der Reihe mit Vorlage, Breite und
Höhe und der Reihe mit Lupe und Eckradius eine Lücke: die obere Reihe war
91 hoch, ihr Inhalt 46. Breite und Höhe stehen in einer Reihe, die selbst
in einem Fach liegt. Ihren Zuwachs schrieb das Bauen auf den Merker des
Fachs -- und das erste `F.Neustapeln` (seit 0.90.1) rechnete denselben
Zuwachs als Unterschied aus und schrieb ihn ein zweites Mal dazu.

### Was sich ändert

- **Der Platz einer Reihe im Stapel kennt ihre Höhe,** sobald das Bauen
  sie auf den Merker geschrieben hat. Die Lücke ist weg, alles darunter
  rückt 45 Einheiten nach oben.

### Geprüft

`ziehen_dry` 5: jede Reihe auf jeder Seite ist so hoch wie ihr höchstes
Fach, nach dem Bauen, nach dem Ziehen und nach dem Zurückziehen; mit
Gegenprobe. Betroffen war genau eine Reihe.

## 0.94.3 — Klassenressourcen nur, wo sie gebraucht werden

Verlangt: „die Klassenressource soll nur am Unitframe sichtbar sein, wenn
die Klasse das benötigt -- sind ja erstmal nur Druide und Schurke".

### Was sich ändert

- **Combopunkte zeigt nur noch, wer sie benutzt.** Bisher entschied allein
  `UnitPowerMax`, und Combopunkte meldet der Client auch dort mit einem
  Höchstwert, wo niemand sie hat. Jetzt gelten Blizzards zwei Leisten:
  - **Schurke:** immer.
  - **Druide:** nur mit Energie, also in Katzengestalt
    (`DruidComboPointBar.lua`: `showBar = powerType == Energy`). In
    Normal-, Bären- oder Reisegestalt ist die Leiste weg und kommt mit
    dem Gestaltwechsel wieder (`UNIT_DISPLAYPOWER`).
  - **Jede andere Klasse:** keine Combopunktleiste.
- **Andere Punktarten** (Heilige Kraft, Chi, Seelensplitter, Arkane
  Ladungen, Essenz, Runen) bleiben wie bisher: wer den Typ hat, sieht ihn.
- Ist die Klasse nicht lesbar, gilt die alte Regel -- im Zweifel zeigen.

### Geprüft

`ressourcen_dry` 9i: Priester nichts, Druide mit Mana und mit Wut
nichts, Druide mit Energie fünf, Schurke fünf, unlesbare Klasse zeigt;
mit vier Gegenproben. Die Läufe, die bisher einem Priester Combopunkte
gaben, nehmen jetzt einen Schurken oder eine Katze.

## 0.94.4 — Das Preset auf dem heutigen Stand

Verlangt: die aktuellen Einstellungen als neues Preset einrichten.

### Was sich ändert

- **`Kern/Preset.lua` ist neu gebaut,** mit `Werkzeug-preset.lua` aus den
  SavedVariables des Forever-Clients (gespeichert am 12.11.2026, 10:01).
  Quelle ist das aktive Profil; ein `/sana preset schreiben` lag nicht
  vor. Wer auf der Seite „Profile" das Preset lädt, bekommt diesen Stand.
- Wie immer bleiben draußen: Skala, Fenster, Minimapknopf, Designer-Lage,
  Klickbelegung und die Zauberwahl der Reichweite.

### Geprüft

Alle Trockenläufe mit dem neuen Preset. In der Datei stehen keine Namen
von Charakteren oder Konten und kein Pfad außerhalb von Blizzards und
Sanas eigenen Dateien.

## 0.94.5 — Ein Buff steht nicht mehr in zwei Indikatoren

Gemeldet am Bild: „wir haben Buffs und Dauerbuffs -- wenn ich Mal der
Wildnis auf mich lege, sehe ich es in beiden Indikatoren".

### Die Ursache

Beide sind Buff-Indikatoren. „Dauerbuffs" zeigt die Kennungen, die man
ihm einträgt; „Buffs" hat keine Liste und zeigt alles -- also auch das,
wofür daneben der eigene Indikator liegt.

### Was sich ändert

- **Ein Buff-Indikator ohne eigene Kennungen lässt aus, was ein anderer
  Buff-Indikator desselben Unitframes ausdrücklich zeigt.** Trägt
  „Dauerbuffs" die Kennung von Mal der Wildnis, steht es nur noch dort.
- Ein ausgeschalteter oder entfernter Nachbar zählt nicht -- dann zeigt
  wieder der allgemeine Indikator den Buff.
- Ein Indikator MIT eigenen Kennungen bleibt, wie er ist.

### Was es nicht löst

Ein „Dauerbuffs"-Indikator OHNE eingetragene Kennungen zeigt weiterhin
alle Buffs, und dann stehen sie doppelt. Ob der Client Dauerbuffs von
selbst von Kampfbuffs trennen kann (Filter `RAID_IN_COMBAT`), ist auf
Forever nicht gemessen.

### Geprüft

`voll_dry` 4h4: Ausschluss der Nachbarkennungen, Nachbar behält seine
Liste, Debuffs unberührt, ausgeschaltet und entfernt hebt es auf; mit
drei Gegenproben.

## 0.95.0 — Dauerbuffs werden gelernt, nicht getippt

Gemeldet nach 0.94.5: „erscheint immer noch". Der Dauerbuff-Indikator
wartete auf von Hand getippte Kennungen, und ohne sie zeigte er alle
Buffs -- also stand Mal der Wildnis in beiden Indikatoren.

### Gemessen

- `/run ... GetAuraDataByIndex("player",i,"HELPFUL")` nennt die Kennung
  (5232 für Mal der Wildnis, Rang 2) -- außerhalb des Kampfes ist eine
  Aura lesbar.
- Dasselbe mit dem Filter `HELPFUL|RAID_IN_COMBAT`: keine Ausgabe. Der
  Filter, mit dem der Client Kampfbuffs von Dauerbuffs trennen soll,
  liefert auf Forever nichts.

### Was sich ändert

- **Sana lernt Dauerbuffs selbst.** Außerhalb des Kampfes liest das Modul
  die hilfreichen Auren der Einheiten an seinen Unitframes; was eine
  Gesamtdauer ab fünf Minuten hat, kommt in eine Liste. Die Liste gilt
  auch im Kampf und liegt kontoweit (`SanaProfile.dauerbuffs`).
- **„Nur Dauerbuffs (ab 5 Minuten)"**, ein neuer Haken bei Buff-
  Indikatoren (Lasche Filter). Der Katalogeintrag „Dauerbuffs" hat ihn
  gesetzt; bestehende Dauerbuff-Indikatoren ohne getippte Kennungen
  bekommen ihn beim Laden.
- **Der Dauerbuff-Indikator zeigt nur das Gelernte** (plus getippte
  Kennungen), und solange nichts gelernt ist, nichts.
- **Der allgemeine Buff-Indikator lässt das Gelernte aus,** sobald auf
  demselben Unitframe ein Dauerbuff-Indikator eingeschaltet ist. Ohne
  einen solchen bleibt alles wie vorher.
- Auren ohne Laufzeit (Gestalten, Auren, Reittiere) zählen nicht.
- Englisch: der Indikator heißt jetzt „Long Buffs", der Haken „Long
  Buffs Only (5 Minutes or More)".

### Geprüft

`voll_dry` 4h5: Umzug alter Einträge, leerer Indikator zeigt nichts, im
Kampf wird nicht gelernt, die Grenze von fünf Minuten, nichts doppelt,
kontoweit, beide Filter, der Weg über `UNIT_AURA`, getippte Kennungen
obendrauf, ohne Indikator wie vorher; mit sieben Gegenproben.

Im Spiel ungeprüft.

## 0.95.1 — Die Symbolgröße der Auren wirkt sofort

Gemeldet: „es gibt noch den Bug in diesem Indikator, dass bei Resize erst
ein Reload die ausgewählte Größe anzeigt -- andere Indikatoren zeigen das
sofort an".

### Die Ursache

Die Symbolgröße geht an zwei Stellen: in die Auslegung der Gruppe
(`elementWidth`/`elementHeight`) und, beim Bau jedes Aurenknopfes, in
dessen Größe. Am stehenden Behälter zog Sana nur die Auslegung nach. Der
Client nimmt das Maß dort aber nur als RASTER und setzt am Knopf allein
den Punkt (`CustomAuraContainerFlowLayoutMixin:ApplyElementLayout`:
`ClearAllPoints` und `SetPoint`, kein `SetSize`). Die Symbole rückten also
auf das neue Raster und blieben so groß, wie sie gebaut waren -- bis zum
Reload. Die Behauptung im Code, das sei gemessen, galt nur für die
Attrappe.

### Was sich ändert

- **Eine neue Symbolgröße baut den Aurenbehälter neu,** wie es Laufzeit,
  Stapelzahl und Wischer schon tun. Das gilt für alle Auren-Gruppen
  (Buffs, Dauerbuffs, Debuffs, Defensiv, Extern).
- Der einzelne Platz der bannbaren Debuffs bleibt beim alten Weg: er
  trägt seine Größe selbst.
- Abstand, Lage, Filter und Höchstzahl ziehen weiter am stehenden
  Behälter nach.

### Geprüft

`voll_dry` 4: die neue Größe baut neu, der alte Behälter ist abgeschaltet,
ein neu ausgestatteter Aurenknopf hat die neue Größe, der Abstand baut
nicht neu; mit Gegenprobe.

Im Spiel ungeprüft.

## 0.95.2 — Dauerbuffs bleiben im Kampf stehen

Gemeldet: „im Kampf werden die Long Buffs ausgeblendet, kann man das
ändern?"

### Die Ursache

Jeder Aurenbehälter trug Blizzards Verarbeitungsrichtlinie `ProcessAura`
-- gebraucht wird sie für die bannbaren Debuffs. Mit ihr ordnet der Client
jede Aura ein, und was er als „None" einordnet, zeigt eine Gruppe nicht
(`Blizzard_AuraContainerGroups.lua:550`). Für Buffs entscheidet
`AuraUtil.ShouldDisplayBuff`, die Regel von Blizzards Schlachtzugsrahmen:
im Kampf zählt die Sichtbarkeit „RaidInCombat" (`AuraUtil.lua:407`), und
die hat ein Klassenbuff wie Mal der Wildnis nicht. Außerhalb des Kampfes
da, im Kampf weg.

Das war auch der wahre Grund hinter der Meldung zu 0.51.0 („im Kampf
werden die Buffs ausgeblendet"), damals der Sortierung zugeschrieben.

### Was sich ändert

- **Ein Buff-Indikator mit eigener Liste bekommt die Richtlinie nicht
  mehr** -- also „Dauerbuffs" und jeder Buff-Indikator mit getippten
  Kennungen. Ihn filtert seine Liste; die zweite Regel darüber nahm ihm
  im Kampf genau das weg, wofür er da ist.
- **Der allgemeine Buff-Indikator behält sie:** im Kampf zeigt er, was
  Blizzards Schlachtzugsrahmen zeigen würden, also vor allem HoTs.
- Debuffs, Defensiv, Extern und die bannbaren sind unverändert.
- Ob ein Behälter die Richtlinie trägt, steht beim Bau fest; ändert es
  sich (Haken „Nur Dauerbuffs", Kennungen ja oder nein), wird er neu
  gebaut.

### Geprüft

`voll_dry` 4h5: Dauerbuff-Behälter ohne Richtlinie, Buffs und Debuffs
mit, Kennungen nehmen sie weg und bauen neu, ohne Kennungen ist sie
zurück; mit zwei Gegenproben.

Im Spiel ungeprüft -- die Ursache ist aus Blizzards Quelltext gelesen.

## 0.96.0 — Bufftracker für die Gruppe

Verlangt: „jetzt noch ein Bufftracker für die Gruppe, der überwacht, dass
die Long Buffs verteilt wurden". Nachgefragt und entschieden: die Buffs
selbst auswählen, die Anzeige als eigene Liste, im Kampf ausgeblendet.

### Was neu ist

- **Ein kleines Fenster „Fehlende Buffs":** je überwachtem Buff eine
  Zeile mit den Namen der Gruppenmitglieder, denen er fehlt. Haben ihn
  alle, ist das Fenster weg. Es lässt sich mit der Maus verschieben.
- **Die Seite „Bufftracker"** im Einstellungsfenster: an und aus, einen
  Buff zur Überwachung hinzufügen oder wieder herausnehmen. Gewählt wird
  aus den Dauerbuffs, die Sana gelernt hat (0.95.0).
- **Nach dem Namen:** jeder Rang eines Buffs genügt. Die Gruppenfassung
  eines Buffs heißt anders und zählt als eigener Buff.
- **Nur außerhalb des Kampfes.** Im Kampf darf ein Addon Auren nicht
  lesen; das Fenster verschwindet mit Kampfbeginn und prüft danach neu.
- **Wer nicht zählt:** wer nicht verbunden, tot oder außer Sichtweite
  ist. Sind die Auren einer Einheit nicht zu lesen, gibt es über sie
  keine Aussage statt „fehlt".
- Gruppe und Schlachtzug; allein prüft es nur den eigenen Charakter.
- Die Auswahl liegt im Profil, also je Charakter.
- Befehl: `/sana bufftracker` (englisch `/sana buffs`), dazu an, aus,
  seite. Englische Oberfläche: Buff Tracker.

### Geprüft

Neuer Lauf `bufftracker_dry` mit elf Abschnitten und acht Gegenproben.

Im Spiel ungeprüft.

## 0.97.0 -- Bufftracker: ein Knopf je Buff

Verlangt: „für jeden getrackten Buff soll ein Button mit Icon vorhanden
sein der automatisch bei Klick die Mitglieder mit fehlendem Buff
versorgt".

- **Ein Knopf mit dem Symbol des Buffs** vor jeder Zeile im Fenster
  „Fehlende Buffs". Ein Klick mit der linken Taste gibt den Buff dem
  Ersten, dem er fehlt.
- **Ein Klick, ein Zauber.** Das setzt der Client: zaubern darf ein
  Addon nur über einen sicheren Knopf, und jeder Zauber braucht seinen
  eigenen Tastendruck. Ist der Buff angekommen, zeigt der Knopf auf den
  Nächsten -- so oft klicken, wie Leute fehlen.
- **In Reichweite zuerst:** wer gemessen zu weit weg steht, rückt in
  der Liste nach hinten und kommt zuletzt dran. Der Name ganz vorn in
  der Zeile ist der, den der nächste Klick versorgt.
- **Der Knopf wirkt nur, wenn der eigene Charakter den Zauber kann.**
  Sonst geschieht beim Klick nichts; die Liste bleibt.
- Das Fenster ist mit den Knöpfen ein geschützter Rahmen. Im Kampf
  fasst Sana es nicht mehr an; versteckt wird es mit Kampfbeginn.
- `/sana bufftracker` nennt je Buff die Einheit, auf die der Knopf zeigt.
- Auf einem Client ohne die Knopfvorlage bleibt es bei der Liste.

### Geprüft

`bufftracker_dry` hat einen zwölften Abschnitt, mit sechs Gegenproben.
Nachgelesen in Blizzards SecureTemplates.lua (Forever-Baum):
SECURE_ACTIONS.spell und SecureActionButton_OnClick.

Im Spiel ungeprüft -- die Attrappe zaubert nicht.

## 0.97.1 -- Bufftracker: Größe einstellbar

Verlangt: „das Bufftrackerfenster bitte größenveränderbar machen für
Schrift und Icons".

- **Ein Regler „Größe von Schrift und Symbolen"** auf der Seite
  Bufftracker, von 0,50 bis 2,50. Er skaliert das ganze Fenster: Schrift,
  Symbole, Breite und Abstände wachsen zusammen.
- Das Fenster bleibt dabei an seinem Platz; die Größe liegt im Profil.
- Im Kampf gestellt, wird die Größe nach dem Kampf nachgeholt.

### Geprüft

`bufftracker_dry` Abschnitt 13, mit drei Gegenproben. Im Spiel ungeprüft.

## 0.97.2 -- Senkrechte Auren bleiben nach dem Anmelden senkrecht

Gemeldet: „der longterm Buff indikator merkt sich nach reload nicht das
vertikal eingestellt wurde".

- **Gespeichert war es.** In der Datei stand der Haken, und der
  Behälter bekam auch die senkrechte Achse. Falsch war das Maß, an dem
  die Spalte umbricht: die Höhe des Knopfes, gelesen bevor er seine
  Größe hatte -- 40 statt 96. Bei 40 passt ein Symbol in die Spalte,
  jedes weitere beginnt eine neue, und die Spalte liegt als Reihe da.
- **Ursache:** die Meldung „der Knopf ist jetzt anders groß" erreichte
  die Auren nicht, solange der Knopf noch keinen Charakter trug -- und
  so ist es beim Anmelden. Sie geht jetzt durch (Rahmen/Knopf.lua).
- **Dasselbe traf waagerechte Aurenindikatoren** an Spieler, Ziel und
  den anderen Einzelrahmen: ihre Reihe brach nach dem Anmelden an 100
  statt an der Breite des Unitframes.
- Im Designer wirkte es, weil eine Änderung dort neu aufbaut.
- `/sana auren` nennt die Achse jetzt unter „nachgezogen".

### Geprüft

Nachgestellt mit der gespeicherten Datei vom 12.11.: Zeilenmaß am
Spielerknopf vorher 40, jetzt 96. Neuer Lauf `aurenmass_dry` mit
Gegenprobe. Im Spiel ungeprüft.

## 0.98.0 -- Die Gruppenvorschau lebt

Verlangt: „ich hätte gern eine Gruppenvorschau die eine lebendige Gruppe
simuliert mit Buffs, lebenden Lebensbalken, Fluch, Gift, Tot".

- **Haken „Probegruppe beleben"** auf der Seite Bearbeitungsmodus, unter
  „Gruppe zur Probe". War die Vorschau aus, stellt er sie auf fünf.
- **Jeder aufgefüllte Knopf bekommt ein erfundenes Mitglied:** eigener
  Name, eigene Klasse. Die echten Mitglieder und der eigene Charakter
  bleiben, wie sie sind.
- **Lebensbalken** bewegen sich: Schaden, Heilung, mit derselben
  Glättung wie im Spiel. Klassenfarbe nach der erfundenen Klasse,
  Verlauf nach dem erfundenen Leben.
- **Tod:** der Balken ist leer, der Status-Indikator erscheint, die
  Buffs sind weg; nach einigen Sekunden steht das Mitglied wieder auf.
- **Fluch und Gift:** der Platz „Auren: Entfernbar" zeigt Sanas
  Dispelbild der Art, der Debuff-Indikator ein Symbol; nach einigen
  Sekunden ist es „entfernt".
- **Buffs:** Dauerbuffs mit den Symbolen der gelernten, der
  Buff-Indikator mit Heilzaubern, die kommen und ablaufen. Sie liegen
  genau dort, wo der Designer den Indikator zeigt -- auch senkrecht.
- **Nur außerhalb des Kampfes;** mit Kampfbeginn ist sie aus. Sie wird
  nicht gespeichert.
- Befehl `/sana gruppenprobe` (englisch `/sana simulate`): an, aus oder
  eine Zahl für die Größe; ohne Zusatz der Bericht.

### Was sie nicht ist

Keine Aura geht durch einen Aurenbehälter: keine Laufzeit, kein Stapel,
kein „Rahmen einfärben", höchstens drei Symbole je Indikator. Mana,
Reichweite, Aggro und Heilvorschau bleiben die des eigenen Charakters.
Sie zeigt, wie es aussieht -- nicht, ob ein Filter im Ernstfall greift.

### Dazu

- `Rahmen/Gruppe`: G.Echte(), die Zahl der echten Mitglieder.
- `Module/Lebensbalken`: VerlaufFarbe(anteil).
- `Module/Auren`: DispelbildLegen und ScheinSchalten; ein Neuaufbau
  lässt die Behälter eines belebten Knopfes aus.
- Seite Bearbeitungsmodus: der Trenner ist dem Haken gewichen.

### Geprüft

Neuer Lauf `gruppenprobe_dry`, dreizehn Abschnitte (einer mit 400
Takten echtem Zufall), acht Gegenproben. Im Spiel ungeprüft.

## 0.99.0 -- Bufftracker: für wen ein Buff gilt

Gefragt: „kann man den Bufftracker auch mit Bedingungen versehen, Dornen
nur auf Nahkämpfer oder/und Tank Rolle?"

- **Je Buff wählbar, für welche Rollen und Klassen er gilt.** Auf der
  Seite Bufftracker unter „Nur für bestimmte Rollen oder Klassen":
  links den Buff wählen, rechts Rolle oder Klasse an- und ausschalten.
  Was an ist, trägt ein grünes Plus; die Liste „Überwacht" nennt es.
- **Eines genügt:** wer eine der gewählten Rollen ODER eine der
  gewählten Klassen hat, braucht den Buff.
- **Ohne Auswahl gilt ein Buff für alle** -- wie bisher.
- **Nahkämpfer** kennt der Client bei Gruppenmitgliedern nicht, nur die
  Klasse. Darum wählt man die Klassen selbst.
- Lässt sich Rolle oder Klasse nicht lesen, zählt das Mitglied nicht.
- Wird ein Buff abgewählt, geht seine Bedingung mit.
- `/sana bufftracker` nennt die Bedingungen.
- Die beiden Auswahllisten stehen jetzt nebeneinander; „Überwacht" zeigt
  sechs statt acht Zeilen.

### Geprüft

`bufftracker_dry` Abschnitt 14, vier Gegenproben. Im Spiel ungeprüft.

## 0.99.1 -- Bufftracker: der Druide nach Form

Gemeldet: „für den Druiden fehlt die Form, es müsste Druide (Katze),
Druide (Bär), Druide (Eule), Druide (Heiler) -- ist halt ein Sonderfall".

- **Vier Einträge hinter „Druide"** in „Rolle oder Klasse an/aus":
  Druide (Katze), (Bär), (Eule), (Heiler). „Druide" allein meint
  weiter jeden Druiden.
- **Woran Sana die Art erkennt:** Rolle Tank ist der Bär, Rolle Heiler
  der Heiler. Sonst die Form, die er trägt: Wut heißt Bär, Energie
  Katze, dazu die Formaura (Mondkin, Baum).
- **Sana merkt sich die zuletzt gesehene Form** je Spieler für die
  Sitzung -- gebufft wird oft, wenn der Druide gerade in keiner Form
  steht.
- **Grenze:** was ein fremder Druide spielt, sagt der Client nicht.
  Ein Schadens-Druide, den Sana noch in keiner Form gesehen hat, ist
  unbekannt und zählt für eine Formbedingung nicht.

### Geprüft

`bufftracker_dry` Abschnitt 15, drei Gegenproben. Im Spiel ungeprüft.

## 0.99.2 -- Bufftracker: „Alle" statt „Auswählen"

Gefragt: „sollte dann die Auswahlliste Select nicht Everyone heißen?"

- Die Liste „Rolle oder Klasse an/aus" zeigt **„Alle"**, solange ein
  Buff keine Bedingung hat -- denn dann gilt er für alle.
- Hat er eine, zeigt die Liste sie in Worten („Tank, Krieger").
- **„Alle" zu wählen, räumt die Bedingung** des Buffs.
- Ohne gewählten Buff steht dort weiter „Auswählen".

## 0.100.0 -- Designer: Raster und Einrasten

Verlangt: „es wäre gut ein Raster im Template zu haben (verstellbar) mit
aktivierbarer Einrastfunktion (damit Balken passgenau angelegt werden
können)".

- **Regler „Raster (0 = aus)"** im Designer, unter der Lupe: die Weite
  in Einheiten des Unitframes, 1 bis 40. Die Linien liegen über der
  Vorschau, gezählt von oben links, und sind einen Bildpunkt stark --
  auch unter der Lupe.
- **Haken „Einrasten":** beim Ziehen springt die obere linke
  Ecke des Indikators auf den nächsten Rasterpunkt. Zwei Balken, deren
  Maße Vielfache der Weite sind, liegen damit Kante an Kante.
- Ohne Raster (Weite 0) rastet nichts; das Raster lässt sich auch ohne
  Einrasten nur als Hilfslinien nutzen.
- **Ein Werkzeug, keine Vorlage:** beides gilt für alle Unitframes,
  liegt im Profil neben der Lupe und ist auch auf einer geerbten
  Vorlage zu stellen. An den Unitframes im Spiel ändert es nichts.
- `/sana designer` nennt Weite, Schalter und Linienzahl.

### Dazu

Oberflaeche/Designer.lua steht bei Luas Grenze von 200 lokalen Namen im
Hauptteil; alles vom Raster hängt darum an `D.Ra`.

### Geprüft

Neuer Lauf `raster_dry`, sieben Abschnitte, sechs Gegenproben. Im Spiel
ungeprüft.

## 0.101.0 -- Designer: Bündig ausrichten

Verlangt: „eine Funktion, mit der ich Größen von Objekten pixelgenau
anpassen kann. Beispiel: Framegröße 300*96, darin ein Portrait,
Lebensbalken, Ressourcenbalken und noch eine Kopfleiste; per Knopfdruck
sollen alle ihre Platzierung so optimieren, dass sie genau und gerade
aneinander übereinander liegen".

- **Knopf „Bündig ausrichten"** im Designer, rechts in der Reihe mit
  dem Raster. Er zieht Kanten zusammen, die fast aufeinander liegen:
  kleine Lücken und Überlappungen zwischen den Flächen verschwinden,
  und was knapp neben dem Rand des Unitframes liegt, schließt mit ihm
  ab. Lage UND Größe werden angepasst, immer auf ganze Einheiten.
- **Er erfindet keine Anordnung.** Die grobe Lage legst du selbst; der
  Knopf macht sie genau.
- **Wer mitmacht:** Lebens-, Ressourcen- und Zauberbalken, Kästen (die
  Kopfleiste) und das Portrait. Texte, Auren, Punkte und kleine Symbole
  bleiben, wo sie sind.
- **Wer nachgibt:** der Rand des Unitframes geht vor; sonst bleibt die
  größte Fläche stehen, und die kleineren rücken heran.
- **Regler „Fangweite"** (1 bis 20, Vorgabe 6): wie weit zwei Kanten
  auseinander liegen dürfen, um noch zusammengezogen zu werden.
- **Knopf „Zurücknehmen"** nimmt den letzten Schritt zurück -- einen.
- Auf einer geerbten Vorlage tun beide Knöpfe nichts.
- Raster, Fangweite, Einrasten und die beiden Knöpfe teilen sich EINE
  Reihe; der Haken heißt jetzt kurz „Einrasten". Eine zweite Reihe hätte
  den Spalten darunter zu viel Höhe genommen.

### Geprüft

Neuer Lauf `ordnen_dry`, acht Abschnitte, sieben Gegenproben. Das
Beispiel mit vier Flächen füllt danach das Unitframe genau aus. Im
Spiel ungeprüft.

## 0.102.0 -- Blockliste für Buff- und Dauerbuff-Indikator

Verlangt: „wir brauchen in den Dauerbuff und Buff Indikatoren eine
Blockliste, die Liste soll automatisch gelernt werden und dann kann
ausgewählt werden was man dort nicht sehen möchte".

- **Sana lernt jetzt jeden Buff**, den es außerhalb des Kampfes an dir
  oder einem angezeigten Gruppenmitglied sieht -- nicht mehr nur die
  langen. Für das ganze Konto.
- **Zwei Listen im Designer**, Lasche „Filter" eines Buff-Indikators:
  „Buff ausblenden" bietet die gelernten Buffs an, „Ausgeblendeten Buff
  wieder zeigen" die geblockten -- dort siehst du auch, was gerade
  geblockt ist.
- **Je Indikator:** jeder Buff- und Dauerbuff-Indikator hat seine
  eigene Blockliste.
- **Nach Namen:** ein geblockter Buff ist mit allen Rängen weg. Lernt
  Sana später einen weiteren Rang, ist auch der geblockt.
- Ein Dauerbuff-Indikator bietet nur lange Buffs zum Ausblenden an.
- Neues Feld `ausNamen` in der Vorlage (Namen, mit „;" getrennt).

### Grenze

Angeboten wird nur, was Sana schon gesehen hat. Im Kampf lernt es
nichts dazu -- dort sind die Auren nicht lesbar.

### Geprüft

Neuer Lauf `blockliste_dry`, sieben Abschnitte, vier Gegenproben. Im
Spiel ungeprüft.

## 0.103.0 -- „Nur eigene" mit Ausnahmen

Gemeldet: „Dauerbuffs wie Mal der Wildnis können ja auch von einem
anderen Mitglied kommen; wenn ich jetzt den Filter own only aktiviere,
sehe ich diesen ja nicht -- da hätte ich gern noch eine Möglichkeit".

- **Zwei neue Listen** im Designer, Lasche „Filter" eines Buff- oder
  Dauerbuff-Indikators: „Buff auch von anderen zeigen" und „Buff wieder
  nur von mir zeigen". Angeboten werden die gelernten Buffs.
- **Was auf der Liste steht, zeigt der Indikator von jedem** -- alles
  andere weiter nur, wenn du es selbst gewirkt hast.
- Ohne den Haken „Nur eigene" zeigt der Indikator ohnehin alles; die
  Liste wirkt dann nicht.
- Nach Namen, wie die Blockliste: alle Ränge, auch später gelernte.

### Wie

„Nur eigene" ist der Filter einer ganzen Aurengruppe und kennt keine
Ausnahme je Zauber. Jeder Buff-Behälter trägt darum jetzt eine ZWEITE
Gruppe ohne diesen Filter, die nur die Ausnahmen zeigt; die erste lässt
sie aus, damit ein selbst gewirkter nicht doppelt steht. Nachgelesen in
Blizzard_CustomAuraContainer.lua (AddAuraGroup, Reihenfolge der
Gruppen).

### Grenzen

- Die Höchstzahl gilt je Gruppe: Ausnahmen zählen eigens.
- Die Ausnahmen stehen HINTER den eigenen Buffs, nicht dazwischen.
- Ein Buff-Indikator mit Ausnahmen zeigt im Kampf alle eigenen Buffs,
  nicht nur die, die Blizzards Raidframe im Kampf zeigt (dieselbe
  Folge wie beim Dauerbuff-Indikator seit 0.95.2).

### Geprüft

`blockliste_dry` Abschnitt 8, fünf Gegenproben. Im Spiel ungeprüft.

## 0.103.1 -- Bufftracker: die Druidenform, wie sie jetzt ist

Gemeldet: „der Bufftracker erkennt nicht zuverlässig die Druiden-
Haltungen für Dornen ... ich wechsele in Katze, jetzt wird Dornen als
missing Buff angezeigt (korrekt); ich wechsele wieder zurück zu normal,
Anzeige von missing Buff Dornen bleibt weiterhin sichtbar (nicht
korrekt)".

- **Es zählt die Form, die der Druide gerade trägt.** Verlässt er sie,
  ist er sofort keine Katze, kein Bär und keine Eule mehr.
- **Sana merkt sich keine Form mehr.** Das Merken aus 0.99.1 war meine
  Annahme, was gewollt ist; sie war falsch.
- **Die Form geht vor der Rolle:** ein Heiler in Katzengestalt ist
  Katze. Die Rolle Tank macht ohne Form keinen Bären mehr.
- **Druide (Heiler):** Baumgestalt, oder ohne Form die Rolle Heiler.
- Der Bufftracker prüft jetzt auch beim Wechsel der Kraft neu
  (UNIT_DISPLAYPOWER), nicht nur bei einer Aurenänderung.

### Folge

Ein Wilder Druide, der vor dem Kampf ohne Form dasteht, wird für
„Dornen auf Katze" nicht gemeldet, bis er die Form annimmt.

### Geprüft

`bufftracker_dry` Abschnitt 15 neu gefasst, drei Gegenproben. Im Spiel
ungeprüft.

## 0.104.0 -- Designer: drei Bereiche, sichtbar getrennt

Gemeldet: „im Designer-Bereich müssen wir den Indikatorbereich
deutlicher vom oberen allgemeinen Bereich abgrenzen" -- gebaut nach dem
abgenommenen Entwurf.

- **Überschrift „Unitframe"** mit Linie über Template, Maßen, Lupe und
  Eckradius: das gilt für das ganze Unitframe.
- **Die Werkzeuge in einem leisen Kasten** mit dem Wort „Werkzeuge zum
  Anordnen": Raster, Fangweite, Einrasten, Ausrichten, Zurücknehmen.
- **Der Indikator in einer eigenen Tafel** mit Rand in der Akzentfarbe.
  Die Titelzeile nennt den gewählten Indikator („Indikator ·
  Dauerbuffs") und folgt der Auswahl. Zwischen Liste und Eigenschaften
  läuft eine Linie.

### Anders als im Entwurf

- Der Haken „Indikator an" bleibt, wo er war (neben „Was wird
  gezeigt"), und wandert nicht in die Titelzeile.
- Der Werkzeugkasten hat einen durchgezogenen statt gestrichelten Rand,
  und sein Wort steht im Kasten statt als eigene Zeile darüber -- das
  spart Höhe.

### Der Preis

Überschrift und Titelzeile nehmen den beiden Spalten zusammen rund 60
Einheiten Höhe (im kleinsten Fenster 160 statt 218). Sie rollen.

### Geprüft

Neuer Lauf `tafel_dry`, fünf Abschnitte, vier Gegenproben. Wie es
aussieht, zeigt nur das Spiel -- ungeprüft.

## 0.104.1 -- Designer: Tafel tiefer, Überschrift gefärbt

Gemeldet am Bild: „den Indikator-Frame noch etwas tiefer und den
Unitframe-Header auch so färben wie den Indikator-Frame".

- Die Indikator-Tafel sitzt zehn Einheiten tiefer; zwischen ihr und dem
  Werkzeugkasten ist jetzt sichtbar Luft.
- Die Überschrift „Unitframe" trägt dasselbe Band in der Akzentfarbe
  wie die Titelzeile der Tafel, mit demselben Rand. Die graue Linie
  daneben entfällt.

## 0.104.2 -- Designer: Kopf über der Indikatorliste

Gemeldet: „die Tabelle mit den geladenen Indikatoren braucht einen
kleinen Header, aus dem hervorgeht, dass der viereckige Button zum
Verstecken ist".

- Über der Liste stehen zwei leise Wörter: links „Name", rechts --
  bündig über dem Kästchen -- „Verstecken".
- Unter der Maus sagt das Kästchen es genauer: „In der Vorschau
  verstecken". Es blendet den Indikator nur in der Vorschau des
  Designers aus, nicht im Spiel.

## 0.105.0 -- Designer: roter Rand am echten Unitframe

Gefragt: „ist es möglich, um den Unitframe, der gerade im Designer
ausgewählt wurde, an dem echten Unitframe einen roten Rahmen zu setzen,
so als Verdeutlichung, welcher gerade bearbeitet wird".

- Solange der Designer offen ist, tragen die echten Unitframes des
  gewählten Templates einen roten Rand, knapp außerhalb des Unitframes.
- Bei „Gruppe" trägt ihn jeder Gruppenrahmen -- das Template gilt für
  alle.
- Wechselt das Template, wandert der Rand mit; mit Seitenwechsel oder
  Schließen des Fensters verschwindet er.
- Ein Unitframe, das gerade nicht zu sehen ist (kein Ziel), zeigt auch
  keinen Rand.

### Neues Preset

Verlangt: „und bitte noch ein neues Preset mitliefern". Kern/Preset.lua
ist neu erzeugt (Werkzeug-preset.lua) aus den gespeicherten
Einstellungen vom 13.11.2026, 13:53 Uhr, Profil „Kopie von Standard".
Es ersetzt das Preset vom 12.11.

## 0.105.1 -- Roter Rand auch bei Klickzauber

Gemeldet: „bei Klickzauber auch den roten Rahmen".

- Auf der Seite Klickzauber trägt das echte Unitframe, das oben unter
  „Unitframe" gewählt ist, den roten Rand -- solange die Seite offen
  ist. Er wandert mit der Auswahl.
- Dasselbe gilt für jede Seite mit dieser Auswahl (Vererbung,
  Reichweite): überall, wo ein Unitframe gewählt wird, zeigt das echte,
  welches gemeint ist.
- Der Rand wird jetzt in Oberflaeche/Fenster.lua gezeichnet (F.Rand);
  der Designer meldet dort nur noch sein Template.

## 0.106.0 -- Klickzauber: das Mausrad löst erst nach N Rasten aus

Gemeldet: „wheelup und wheeldown reagieren doch sehr empfindlich; da
das Mausrad auch als mittlere Taste dient, kann es sein, dass man
dauernd einen sinnlosen Dispel auslöst".

- **Regler „Mausrad: Rasten bis zum Auslösen (1 = sofort)"** unten auf
  der Seite Klickzauber, 1 bis 4. Bei 2 tut eine einzelne Raste nichts;
  erst die zweite in dieselbe Richtung löst den Zauber aus.
- **Der Zähler fällt zurück**, wenn die Maus das Unitframe verlässt
  oder betritt, wenn die Richtung wechselt, und bei jedem anderen Klick
  auf das Unitframe -- also auch beim Mittelklick selbst.
- Eine Einstellung für alle Unitframes und Klickprofile. Vorgabe 1: es
  ändert sich nichts, bis man sie stellt.
- Wirkt auch im Kampf; umstellen lässt sie sich wie alle Klickzauber
  nur außerhalb.

### Grenzen

- **Keine Zeitsperre:** die eingeschränkte Umgebung, durch die ein
  Radklick läuft, hat keine Uhr (RestrictedEnvironment.lua kennt kein
  GetTime). Gezählt werden darum Rasten, nicht Millisekunden.
- Rutscht das Rad erst NACH dem Mittelklick eine Raste weiter, bleibt
  sie gemerkt, bis die Maus das Unitframe verlässt.
- Absichtliches Zaubern mit dem Rad braucht dann ebenso viele Rasten.

### Wie

SecureHandlerWrapScript legt einen Schnipsel vor den Klick des Knopfes;
gibt der false zurück, findet der Klick nicht statt (SecureHandlers.lua,
Wrapped_Click). Ob eine Raste als ein Aufruf oder als zwei (gedrückt,
losgelassen) ankommt, ist am Client nicht gemessen -- der Schnipsel
zählt Rasten und kommt mit beidem zurecht.

### Geprüft

Neuer Lauf `rad_dry`, fünf Abschnitte, sechs Gegenproben. Der Schnipsel
läuft dort als gewöhnliches Lua; dass der Client ihn annimmt, zeigt nur
das Spiel -- ungeprüft.

## 0.107.0 -- Bufftracker: die Liste gehört dem Charakter

Gefragt: „sind Bufftrackerlisten charakterbezogen?" -- sie hingen am
Profil. Entschieden: „Bufftracker an den Charakter binden".

- **Je Charakter:** welche Buffs überwacht werden und für wen sie
  gelten (Rolle, Klasse, Druidenform). Zwei Charaktere mit demselben
  Profil haben damit jeder ihre eigene Liste.
- **Weiter im Profil:** ob der Bufftracker an ist, Größe und Lage des
  Fensters. Die Linie: was von der Klasse abhängt, gehört dem
  Charakter; was Geschmack ist, dem Profil.
- **Niemand startet leer:** beim ersten Einloggen nach dem Update
  bekommt jeder Charakter eine Kopie der Liste, die in seinem Profil
  stand. Danach gehen die Listen getrennte Wege.
- Die Seite sagt es in der Überschrift: „Überwacht (dieser Charakter)".
  `/sana bufftracker` nennt, wessen Liste gezeigt wird.

### Folgen

- Ein Profil-Export und das Preset tragen die Bufftracker-Liste nicht
  mehr -- nur noch den Stand von vor diesem Update, als Startwert.
- Ein Charakter, der das Profil wechselt, behält seine Liste.

### Geprüft

`bufftracker_dry` Abschnitt 16, vier Gegenproben. Im Spiel ungeprüft.

## 0.107.1 -- Klickzauber: „Max. Rang“ zeigt sich in der Auswahl

- Klickzauber: Mit dem Haken „Max. Rang“ zeigt die Zauberauswahl jetzt
  „Name (höchster Rang)“ statt des gespeicherten Rangs. Gemeldet nach
  einem neu gelernten Rang von Heilende Berührung: gewirkt wurde bereits
  der neue Rang (am Client gemessen: der blosse Name löst auf Rang 5
  auf), die Liste zeigte aber weiter „Rang 4“.

## 0.108.0 -- Ressourcenbalken: eigene Farbe

- Der Ressourcenbalken nimmt eine frei gewählte Farbe an. Im Designer
  stehen dafür am Balken der Haken „Eigene Balkenfarbe“ und das Feld
  „Balkenfarbe“ -- dieselben zwei Felder wie bei der Punkteleiste seit
  0.92.0. Ohne den Haken färbt weiter der Ressourcentyp (Mana blau, Wut
  rot); Klassen- und Gesinnungsfarbe gehen der eigenen vor.
- Nachgesehen, welche Balken noch keine freie Farbe hatten: Lebensbalken,
  Fähigkeitenbalken, Heilvorschau und Punkteleiste hatten sie schon. Es
  fehlte nur dieser.

## 0.108.1 -- Designer: Haken ohne Lücken, Farben beieinander

- Gemeldet mit Bild der Ressourcenleiste: „Senkrecht füllen“ und
  „Klassenfarbe“ standen rechts neben einer leeren linken Spalte, die
  „Reaktionsfarbe“ eine Reihe tiefer links, die eigene Balkenfarbe weit
  unten unter „Ressourcen“.
- Steht in einer Reihe nur das rechte Element, rückt es jetzt nach
  links. Das gilt für jede Art (auch „Farbverlauf“ der Gesundheitsleiste
  und „Höchstzahl“ der Debuffs).
- „Klassenfarbe“ und „Reaktionsfarbe (NPC)“ teilen sich eine Zeile, wo
  links kein Farbfeld davor steht.
- „Eigene Balkenfarbe“ und „Balkenfarbe“ stehen direkt bei den anderen
  Farben statt unter „Ressourcen“.
- Punkteleiste: „Eigene Punktfarbe“ und „Punktfarbe“ stehen
  nebeneinander wie beim Balken.

## 0.109.0 -- Gerenderte Leistentexturen und Zierrahmen

- Sechs neue Leistentexturen in der Texturauswahl: Rohr, Rillen,
  Segmente, Schuppen, Diamant und Sand. Sie sind mit Blender als
  beleuchtete Höhenfelder gerendert (Media/Balken/Grafiken_rendern.py)
  und graustufig wie die bisherigen zwölf -- die Farbe kommt weiter vom
  Balken. Segmente, Schuppen, Diamant und Sand kacheln nahtlos.
- „Sand“ ist einem Foto von Fließsand nachempfunden, das der Nutzer
  zeigte, aber selbst erzeugt und nicht daraus gemacht.
- Neu: Zierrahmen. Ein Indikator der Art „Rahmen“ kann statt seiner
  vier Linien einen gerenderten Rahmen tragen: Stahl, Gold, Bronze (mit
  Nieten), Eisen, Silber oder Stein (Feld „Zierrahmen“ im Designer). Die
  Ecken bleiben, die Kanten strecken sich auf jede Größe
  (Texture:SetTextureSliceMargins). Die „Farbe“ des Indikators tönt den
  Rahmen; Weiß lässt das Material unverändert.
- Der Zierrahmen steht nur an Rahmen ohne eigenes Modul zur Wahl --
  Aggro- und Mouseover-Ränder färben ihre Linien selbst.
- Im Spiel ungeprüft; neue Dateien brauchen einen Neustart des Clients.

## 0.109.1 -- Zierrahmen im Katalog

- Gemeldet: die Zierrahmen-Option war nicht zu finden. Sie steht nur an
  einem Rahmen ohne eigenes Modul, und einen solchen gab es im Katalog
  nicht -- man hätte Art und Inhalt eines Indikators von Hand umstellen
  müssen. Der Katalog führt jetzt einen Eintrag „Zierrahmen“ (Stahl, um
  den ganzen Unitframe, über den Leisten).

## 0.110.0 -- Akzentrand um Leisten, feine Rahmen

- Verlangt: „um Leisten oder andere Flächen innerhalb des Unitframes noch
  feine Akzentrahmen setzen“. Gesundheits-, Ressourcen-, Zauber- und
  Punkteleiste nehmen jetzt einen Rand an: im Designer der Haken
  „Akzentrand“, dazu „Dicke des Akzentrands“ (1 bis 4) und „Farbe des
  Akzentrands“. Es sind dieselben Felder wie beim Rand der Fläche.
- Vier feine gerenderte Rahmen (Stahl, Gold, Eisen, Silber, rund drei
  Bildpunkte stark) stehen unter „Akzentrahmen“ zur Wahl -- an den vier
  Leisten und an der Fläche. „Linie“ ist der einfarbige Rand wie bisher.
  Das Band wird nicht getönt; Dicke und Farbe gelten nur der Linie und
  verschwinden, solange ein Band gewählt ist.
- Der Rand liegt innen auf der Leiste und folgt ihr bei jeder Änderung
  von Lage und Größe. Im Spiel ungeprüft; die neuen Dateien brauchen
  einen Neustart des Clients.

## 0.111.0 -- Begleiter der Gruppe im eigenen Fenster

- Verlangt: „ein eigenes Begleiterfenster -- in größeren Gruppen macht
  sich das besser, als wenn die Begleiter am Frame hängen“, einschaltbar
  für 5er und Raid. Neu ist der achte Rahmen „Gruppenbegleiter“
  (Rahmen/Gruppenbegleiter.lua): ein verschiebbares Fenster mit einem
  Unitframe je Begleiter eines Gruppenmitglieds.
- Eigene Seite „Gruppenbegleiter“ in den Einstellungen: an/aus, je ein
  Haken für die 5er-Gruppe und den Schlachtzug, Begleiter je Reihe,
  nebeneinander oder untereinander, Abstand. Befehl
  `/sana gruppenbegleiter` (dazu: an, aus, neu; englisch `grouppets`).
- Eigene Vorlage im Designer (Vorgabe 80 × 24) mit eigenen Indikatoren.
  Die Klickbelegung erbt beim ersten Einschalten einmal von der Gruppe.
- Die vorhandenen Begleiter stehen lückenlos vorn. Wer im Kampf einen
  Begleiter ruft, erscheint sofort auf einem hinteren Platz und rückt
  nach dem Kampf auf -- umsortiert wird wie bei der Gruppe nur außerhalb
  des Kampfes.
- Ohne Gruppe bleibt das Fenster leer; den eigenen Begleiter zeigt dann
  der Einzelrahmen „Begleiter“.
- Im Spiel ungeprüft. Neue Lua-Datei: der Client muss neu gestartet
  werden.

## 0.111.1 -- Vorschau für das Begleiterfenster

- Verlangt: „wir brauchen dafür auch eine Gruppenvorschau“. Das
  Begleiterfenster zeigt seine Vorschau jetzt zusammen mit der der
  Gruppe (Liste auf der Seite „Bearbeitungsmodus“): zwei Begleiter je
  fünf Mitglieder, also 2 bei 5, 4 bei 10, 10 bei 25 und 16 bei 40.
- Die Vorschau gilt auch allein und in jeder Gruppenart, solange das
  Fenster eingeschaltet ist. Echte Begleiter stehen vor den
  Vorschauplätzen.

## 0.111.2 -- Probegruppe: Lebensbalken bewegen sich sanft

- Gemeldet: „die Simulation der Lebensbalken wirkt so ruckartig, das
  sieht mit echten Werten smoother aus“. Drei Ursachen:
  alle Balken sprangen im selben Augenblick, zweimal je Sekunde; ein
  Schritt nahm bis zu 28 und gab bis zu 24 zugleich; und bei jedem
  Strich wurden die Grenzen des Balkens neu gesetzt.
- Jedes erfundene Mitglied hat jetzt eigene, versetzte Zeiten. Schaden
  kommt in vielen kleinen Hieben (selten ein grosser), Heilung als Ticks
  über Zeit und gelegentlich direkt. Der Takt ist ein Zehntel statt
  einer halben Sekunde; Texte und Auren werden nur neu gelegt, wenn sich
  der Zustand ändert, und der Balken bekommt im laufenden Takt nur noch
  seinen Wert.
- Verlangt: „Flüche, Krankheiten, Gifte sollten auch mit simuliert
  werden“. Fluch und Gift gab es schon; neu sind Krankheit und Magie,
  alle vier gleich häufig und etwas öfter als zuvor.

## 0.111.3 -- Probegruppe zeigt Fläche und Verlauf der bannbaren Debuffs

- Gemeldet: „bei den bannbaren Debuffs kommt die Fläche und Verlauf
  nicht, die Icons schon“. In der Probegruppe fehlte die Flut: im Spiel
  zeichnet sie Blizzards Aurenbehälter, und den schaltet die Probe ab.
  Das Symbol legte die Probe selbst nach, die Flut nicht.
- Die Probe zeichnet die Flut jetzt selbst, mit denselben Zutaten wie
  die Vorschau im Designer: Fläche oder Verlauf nach „flutArt“, Farbe
  der Debuffart, Deckkraft und Höhe aus dem Indikator. Tote tragen keine.

## 0.112.0 -- Titelleisten für die Gruppen des Schlachtzugs

- Verlangt: „Titelleisten für die Gruppen in einem Raid, ‚Gruppe 1‘
  usw.“ Neu ist die Seite „Schlachtzug“ mit dem Haken dafür.
- Mit Titelleisten stehen die Mitglieder nach ihrer ECHTEN
  Schlachtzugsgruppe: jede Gruppe ist ein Block mit ihrem Titel darüber,
  leere Gruppen fallen weg. Bis dahin stand der Schlachtzug in der
  Reihenfolge seiner Nummern in Blöcken, und die Nummer sagt nichts über
  die Gruppe.
- „Senkrecht anordnen“ stellt die Gruppen als Spalten nebeneinander,
  sonst als Zeilen untereinander. „Unitframes je Block“ gilt mit
  Titelleisten nicht.
- Umgeordnet wird nur außerhalb des Kampfes: wer im Kampf die Gruppe
  wechselt, steht bis zum Kampfende unter dem alten Titel.
- Die Gruppenvorschau zeigt die Titel ab sechs Plätzen, in Blöcken zu
  fünf. Im Spiel ungeprüft.

## 0.113.0 -- Eigene Unitframes je Gruppengröße

- Verlangt: „die Möglichkeit, für Gruppengrößen eigene
  Unitframeprofile anzulegen“. Auf der Seite „Schlachtzug“ gibt es je
  einen Haken für die Stufen bis 10, bis 25 und bis 40 Mitglieder; die
  Grundeinstellung gilt bis 5.
- Ein Profil trägt das Aussehen der Unitframes (Maße, Indikatoren) und
  ihr Raster (je Block, Richtung, Abstände). Es beginnt als Kopie
  dessen, was für diese Größe bisher galt. Die Position des Fensters
  und die Klickbelegung bleiben gemeinsam.
- Bearbeitet wird über die Gruppenvorschau: steht sie auf 25, zeigen und
  ändern Designer und Seite „Gruppe“ das Profil „bis 25“. Eine Zeile im
  Chat nennt das Profil, wenn es wechselt.
- Ohne eigenes Profil gilt das der nächstkleineren Größe. Ein
  abgewählter Haken schaltet das Profil ab, löscht es aber nicht.
- Gewechselt wird nur außerhalb des Kampfes. Es ist kein neuer Rahmen:
  dieselben Knöpfe und Module, nur eine andere Vorlage
  (Kern/Vorlage.lua, „gruppe@10“ usw.). Im Spiel ungeprüft.

## 0.113.1 -- Größenprofile in der Unitframe-Auswahl

- Gewünscht: „die Profile für die Schlachtzüge sollen ganz normal in
  der Liste auftauchen, wo auch die anderen Frames im Designer
  ausgewählt werden“. Unter „Gruppe“ stehen in der Liste „Unitframe“
  jetzt „Gruppe (bis 10)“, „(bis 25)“ und „(bis 40)“ -- je eines für
  jedes eingeschaltete Profil. Der einfache Eintrag „Gruppe“ ist die
  Grundeinstellung bis 5.
- Wer einen Eintrag wählt, sieht und ändert dieses Profil, gleich wie
  groß die Gruppe oder die Vorschau gerade ist. Die Seite „Gruppe“
  stellt das Raster des zuletzt gewählten Profils.
- Nur solange eine dieser Seiten offen ist: danach richtet sich die
  Gruppe wieder nach ihrer Größe. Die Chatzeile zum Profilwechsel
  entfällt, während die Auswahl bestimmt.

## 0.113.2 -- Größenprofile in der Liste „Template“ des Designers

- Gemeldet mit Bild: in der Liste „Template“ des Designers standen die
  Profile nicht. 0.113.1 hatte sie in die Liste „Unitframe“ der übrigen
  Seiten gesetzt; der Designer hat aber seine eigene Liste, und gemeint
  war diese.
- „Gruppe (bis 10)“, „(bis 25)“ und „(bis 40)“ stehen jetzt auch dort,
  je eines für jedes eingeschaltete Profil. Wer einen Eintrag wählt,
  bearbeitet dieses Profil; die Seite „Gruppe“ stellt danach dessen
  Raster. Beim Schließen des Designers richtet sich die Gruppe wieder
  nach ihrer Größe.

## 0.113.3 -- „Gruppe (bis 5)“ neben den Größenprofilen

- Gewünscht: den Eintrag „Gruppe“ mit einer 5 versehen, sobald Profile
  für andere Größen aktiv sind. Er heißt dann „Gruppe (bis 5)“ -- in
  der Liste „Template“ des Designers und in der Liste „Unitframe“ der
  Seiten. Ohne andere Profile bleibt es bei „Gruppe“.

## 0.114.0 -- Vorschau des Designers hängt am Fenster

- Gewünscht: „das Template-Fenster am Hauptfenster initial verankern,
  aber lösbar machen; es soll bei Start aber immer rechts verankert
  sein“.
- Die Vorschau steht jetzt zu Beginn jeder Sitzung rechts am
  Einstellungsfenster, oben bündig, und folgt ihm, wenn man es
  verschiebt.
- Ein Zug am Band der Vorschau löst sie; sie bleibt dann, wo man sie
  loslässt (je Vorlage gemerkt wie bisher). Ein Rechtsklick auf das Band
  verankert sie wieder -- das Band sagt es, solange sie gelöst ist.
- Der Zustand wird nicht gespeichert: nach `/reload` oder Anmelden ist
  sie wieder verankert. Immer rechts, auch wenn dort kein Platz ist;
  dann hält sie der Bildrand. Bis dahin wich sie in dem Fall nach links
  aus.

## 0.114.1 -- Verankerte Vorschau bleibt mit der Lupe am Fenster

- Gemeldet mit Video: ist die Vorschau verankert und man stellt die
  Lupe, wandert sie vom Fenster weg (über dem Ausgangswert) oder über
  das Fenster (darunter).
- Ursache: beim Lupenwechsel wurde die verankerte Vorschau nicht neu
  gelegt. Der alte Versatz stand unter der neuen Skala, und Versatz mal
  Lupe ist der Ort auf dem Schirm. 0.114.0 hatte den Zweig, der die Lage
  nachführt, für „verankert“ nur übersprungen.
- Jetzt wird sie bei jedem Lupenschritt neu am Fenster ausgerichtet.
  Der Trockenlauf misst es am Ankerpunkt des Rahmens selbst; die
  gemerkte Zahl allein hatte den Fehler nicht gezeigt.

## 0.115.0 -- Buffs als Fläche, Verlauf oder Form; Restzeit-Balken

- Neu am Indikator **Buffs** (auch Dauerbuffs), Lasche „Anzeige“:
  **Darstellung**. Zur Wahl stehen Zaubersymbol (wie bisher),
  Farbfläche, Farbverlauf und fünf Formen -- Quadrat, Kreis, Raute,
  Dreieck, Stern. Daneben die **Farbe der Darstellung**.
- Neu auf der Lasche „Zeit“: **Restzeit-Balken**. Ein schmaler Balken
  am unteren Rand des Buffs, der mit der Restzeit schrumpft; er trägt
  dieselbe Farbe. Er geht mit jeder Darstellung zusammen, auch mit dem
  Zaubersymbol.
- Neuer Katalogeintrag **Buff (Farbform)**: ein kleines farbiges
  Quadrat oben rechts, gedacht für *einen* Zauber. Die Kennung trägt man
  unter „Filter“ bei „Nur diese Kennungen“ ein, die Farbe unter
  „Anzeige“. Für mehrere Zauber legt man ihn mehrmals an -- jeder mit
  eigener Kennung, Ecke, Form und Farbe.
- Die Vorschau im Designer und die Probegruppe zeigen dasselbe Bild;
  gemalt wird an einer Stelle für alle drei.
- Nur für Buffs: ein Debuff ohne Symbol sagt nicht mehr, welcher er ist.
- Nachgelesen: Symbol und Restzeit füllt weiter Blizzard. Das
  Zaubersymbol wird nur ausgeblendet (derselbe Weg wie am Platz
  „Bannbare Debuffs“), der Balken hängt über `SetDurationBar` am
  Aurenknopf (`Blizzard_CustomAuraButton.lua:224`), Richtung
  `RemainingTime`. Beides funktioniert damit auch im Kampf.
- Fünf neue Grafiken unter `Media/Formen` -- nach dem Update den Client
  einmal ganz neu starten, `/reload` lädt neue Dateien nicht.
- Im Spiel ungeprüft; geprüft per Trockenlauf mit fünf Gegenproben.

## 0.116.0 -- Eigene Zauber am Buff-Indikator: je Zauber Form und Farbe

- Verlangt: verschiedenfarbige Symbole, „einzelne Indikatoren, die
  sozusagen als Subindikatoren in Buffs oder Dauerbuffs liegen“.
- Neu am Indikator **Buffs** (auch Dauerbuffs), Lasche „Anzeige“:
  - **Eigenen Zauber hinzufügen / entfernen** -- aus der Liste der
    gelernten Buffs, wie bei der Blockliste. Alle Ränge sind damit
    abgedeckt. Höchstens acht je Indikator.
  - **Einstellen für** -- wählt, wessen Darstellung und Farbe die zwei
    Felder darüber zeigen und ändern: die eines eigenen Zaubers oder
    die der „Übrigen Buffs“.
  - **Übrige Buffs zeigen** -- ohne Haken zeigt der Indikator nur noch
    die eigenen Zauber.
- Die eigenen Zauber stehen vorn, in der Reihenfolge, in der sie
  angelegt wurden, je mit einem Symbol. Fehlt ein Buff, rücken die
  anderen auf. Ein neuer Zauber beginnt als Quadrat in der nächsten von
  acht Farben.
- Größe, Abstand, Laufzeit, Stapel, Wischer und Restzeit-Balken gelten
  vom Indikator für alle; der Balken trägt die Farbe des Zaubers.
- Wie es gebaut ist: je Zauber eine eigene Aurengruppe im Behälter des
  Indikators. Nachgelesen: Gruppen ordnen sich nach `layoutIndex`, bei
  Gleichstand nach der Anmeldung
  (`Blizzard_CustomAuraContainer.lua:716-730`), und leere Gruppen nehmen
  keinen Platz (`AnchorUtil.lua:615`). Es geht nur für Buffs -- bei
  Debuffs lässt der Client den Einschluss nach Zauber nicht zu.
- Eine geänderte Liste baut die Behälter neu, außerhalb des Kampfes.
- Vorschau im Designer und Probegruppe zeigen je Zauber ein Kästchen in
  seiner Darstellung.
- Umsortieren gibt es noch nicht: entfernen und in der gewünschten
  Reihenfolge neu anlegen.
- Im Spiel ungeprüft; geprüft per Trockenlauf mit neun Gegenproben.

## 0.116.1 -- Buff-Listen: nur die eigene Klasse, und ein Suchfeld

- Gemeldet: „die Liste der filterbaren Buffs ist sehr lang“. Sana lernt
  jeden Buff, den es an irgendwem sieht -- nach einem Schlachtzug sind
  das die Buffs aller Klassen.
- Neu am Indikator **Buffs**, auf den Laschen „Anzeige“ und „Filter“:
  - **Nur Zauber meiner Klasse** (am Anfang gesetzt): die Listen zeigen
    nur Buffs, deren Name im Zauberbuch dieses Charakters steht. Ohne
    Haken wie bisher alles Gelernte -- so holt man sich einen fremden
    Buff.
  - **Buff suchen**: Teilwort genügt, Groß und Klein egal. Eingabe mit
    Enter bestätigen.
- Beides gilt für alle drei Listen: „Eigenen Zauber hinzufügen“, „Buff
  ausblenden“ und „Buff auch von anderen zeigen“. Es ist eine Ansicht
  und wird nicht gespeichert; nach `/reload` steht wieder der Haken und
  die Suche ist leer.
- Was der Haken nicht kennt: Buffs aus passiven Talenten und solche,
  die anders heißen als ihr Zauber. Dafür den Haken kurz lösen.
- Ist das Zauberbuch nicht zu lesen, wird nicht gefiltert.
- Im Spiel ungeprüft; geprüft per Trockenlauf mit sechs Gegenproben.

## 0.117.0 -- Info-Symbole im Designer: jede Einstellung erklärt sich

- Verlangt: statt eines Handbuchs „kleine Info-Symbole an Funktionen,
  dann wäre das immer zur Hand“.
- Im Designer steht hinter jeder Beschriftung der rechten Spalte ein
  kleines **i**. Mit der Maus darauf erscheint ein Hinweisfenster: was
  die Einstellung tut, wann man sie braucht, und die Falle, falls es
  eine gibt. 105 Texte, deutsch und englisch.
- Listen ohne Beschriftung („Buff ausblenden“, „Eigenen Zauber
  hinzufügen“ ...) zeigen das Fenster, wenn die Maus auf der Liste
  steht.
- Noch ohne Symbol: die Schriftauswahl, die Knöpfe und die linke Spalte
  des Designers; die übrigen Seiten folgen.
- Die Hinweiszeilen im Designer bleiben vorerst stehen. Welche davon
  jetzt entfallen können, entscheidet sich, wenn die Symbole im Spiel
  gesehen sind.
- Für später: ein neuer Text ist eine Zeile in
  `Oberflaeche/Hilfetexte.lua`. Der Trockenlauf meldet jede Beschriftung
  des Designers ohne Text, jeden Text ohne Bedienelement und jeden ohne
  englische Fassung.
- Neue Datei -- nach dem Update den Client einmal ganz neu starten.
- Im Spiel ungeprüft; geprüft per Trockenlauf mit sieben Gegenproben.

## 0.117.1 -- Seite „Einstellungen“, Hilfe abschaltbar, Farbthemen; Info-Symbole berichtigt

- Gemeldet: „einige Info-Knöpfe sind ohne Text, bitte prüfe alle“.
  - Wahrscheinliche Ursache: der Haken dehnt seine Trefferfläche über
    die ganze Zeile und lag auf derselben Ebene wie das Symbol -- wer
    von beiden die Maus bekam, war nicht festgelegt. Das Symbol liegt
    jetzt auf einer eigenen, höheren Ebene und hat etwas mehr
    Trefferfläche. Im Spiel ist das noch zu bestätigen.
  - Alle Symbole des Designers sind jetzt einzeln geprüft: jedes hat
    einen Text, zeigt ihn beim Überfahren und liegt über seinen
    Nachbarn (110 Stück).
  - Acht Texte berichtigt, nachdem ich sie am Code nachgelesen habe:
    Einrasten, Fangweite, Form, Rundung, Zoom, Reichweite sowie Dicke
    und Farbe des Akzentrands.
  - Neu erklärt ist die linke Spalte des Designers: Template, Lupe,
    Raster, Einrasten, Fangweite.
- Neue Seite **Einstellungen**, unten in der Leiste über „Profile“
  (`/sana seite optionen`, englisch `/sana page settings`):
  - **Info-Symbole zeigen** -- schaltet die Hilfe ab und wieder an,
    sofort und für alle Charaktere.
  - **Farbthema** -- sechs Themen für das Fenster: Standard (wie
    bisher, Akzent in Klassenfarbe), Nachtblau, Wald, Glut, Violett und
    Graphit (neutral grau, Akzent in Klassenfarbe). Die übrigen bringen
    ihren eigenen Akzent mit.
  - Ein neues Thema gilt nach dem Neuladen; der Knopf **Oberfläche neu
    laden** steht daneben.
- Die Themen ändern die Farben des Fensters, nicht die der Unitframes,
  und nicht den Rahmen, den Blizzards Vorlage um das Fenster zeichnet.
- Im Spiel ungeprüft; geprüft per Trockenlauf mit acht Gegenproben.

## 0.117.2 -- Farbthema wechselt sofort, ohne Neuladen

- Gefragt: „der Themewechsel geht nicht ohne Neuladen?“ Jetzt schon:
  ein Thema auf der Seite „Einstellungen“ wählen, und das Fenster
  färbt sich um. Der Knopf „Oberfläche neu laden“ ist wieder weg.
- Wie es gebaut ist: jede Fläche merkt sich, womit sie gefärbt wurde,
  und wird beim Wechsel neu gestrichen; was einen Zustand hat (ein
  gesetzter Haken, ein Knopf in Akzentfarbe, die Spur eines Reglers,
  die Tafel des Designers), meldet sich mit einem eigenen Rückruf.
- Die große Tafel des Designers und sein Werkzeugkasten gehören jetzt
  zur Palette. Bisher waren sie fest bläulich und hätten in „Wald“
  oder „Glut“ fremd gewirkt.
- Was nicht mitwechselt: der äußere Fensterrahmen und die aufgeklappten
  Auswahllisten -- beide zeichnet Blizzard.
- Bleibt nach einem Wechsel irgendwo ein Stück in der alten Farbe
  stehen, ist das ein übersehenes Element: bitte melden, wo. `/reload`
  bringt es bis dahin in Ordnung.
- Im Spiel ungeprüft; geprüft per Trockenlauf mit sieben Gegenproben.

## 0.118.0 -- Eigenes Fenster für Tanks

- Verlangt: „für Tanks wäre ein eigenes Fenster gut, in dem alle
  Spieler mit der Tankrolle nochmal extra geführt werden (optional
  aktivierbar)“.
- Neue Seite **Tanks** mit dem Haken **Tanks in eigenem Fenster
  zeigen**. Das Fenster ist verschiebbar wie die Gruppe; die Tanks
  bleiben zusätzlich in der Gruppe stehen.
- Als Tank gilt, wer die Rolle Tank hat oder im Schlachtzug als
  Haupttank eingeteilt ist.
- Einstellbar: im Schlachtzug (Vorgabe an), in der 5er-Gruppe (Vorgabe
  aus), untereinander oder nebeneinander, Tanks je Reihe, Abstand.
- Aussehen, Indikatoren und Klickbelegung erbt das Fenster beim ersten
  Einschalten von der Gruppe -- ein Tank sieht dort aus und lässt sich
  heilen wie in der Gruppe. Wer die Tanks größer oder anders will, löst
  das Erbe auf der Seite „Vererbung“ und gestaltet das neunte Unitframe
  „Tanks“ im Designer.
- Die Gruppenvorschau zeigt das Fenster mit: ein Tank je zehn
  Mitglieder.
- Ein Rollenwechsel im Kampf gilt nach dem Kampf.
- Befehl: `/sana gruppentanks` (dazu `an`, `aus`, `neu`; englisch
  `grouptanks`) druckt, wen das Fenster als Tank sieht.
- Die Seite hat von Anfang an Info-Symbole.
- Im Spiel zu bestätigen: ob Forever Rollen liefert und die
  Rollen-Ereignisse feuert. Der Befehl oben zeigt es.
- Neue Datei -- nach dem Update den Client einmal ganz neu starten.
- Im Spiel ungeprüft; geprüft per Trockenlauf mit acht Gegenproben.

## 0.119.0 -- Sechs Seiten werden eine: „Allgemein“ mit Laschen

- Verlangt: „eigentlich könnten die Navigationsbereiche Tanks, Gruppe,
  Schlachtzug zusammengefasst werden“, dann „Bufftracker und Reichweite
  auch noch mit rein“, Name „Allgemein (engl. General)“.
- Die Leiste links hat statt sechs Einträgen einen: **Allgemein**, mit
  sechs Laschen oben -- **Gruppe · Schlachtzug · Tanks · Begleiter ·
  Bufftracker · Reichweite**. Die Seite öffnet auf „Gruppe“.
- Am Inhalt der sechs ändert sich nichts, an den gespeicherten
  Einstellungen auch nicht.
- Eine Lasche darf höher sein als das Fenster: sie rollt. Die alte
  Grenze „die Seite Gruppe ist voll“ gibt es damit nicht mehr.
- Die Befehle finden die Laschen weiter: `/sana seite schlachtzug`,
  `/sana bufftracker seite` usw. Englisch neu: `page general`,
  `page tanks`, `page pets`.
- Zwei Hinweistexte sagen jetzt „Lasche Gruppe“ statt „Seite Gruppe“.
- Im Spiel ungeprüft; geprüft per Trockenlauf mit fünf Gegenproben.

## 0.119.1 -- Info-Symbole auf allen Seiten

- Verlangt: „jetzt die restlichen Hilfetooltips fertigstellen“.
- Jede Beschriftung im Fenster hat jetzt ihr **i**: zu den 110 des
  Designers kommen 54 auf den übrigen Seiten -- Allgemein (alle sechs
  Laschen), Unitframes, Klickzauber, Vererbung, Bearbeitungsmodus und
  Profile. Deutsch und englisch.
- Auch die Schriftauswahl im Designer hat eines.
- Auf der Seite „Unitframes“ kommen die Namen (Spieler, Ziel ...) vom
  Client; das Hinweisfenster trägt dort den Namen als Titel und einen
  gemeinsamen Text.
- Weiter ohne Symbol: Knöpfe -- ihre Beschriftung sagt, was sie tun.
- Der Trockenlauf öffnet jetzt jede Seite und jede Lasche und meldet
  jede Beschriftung ohne Text, jeden Text ohne Bedienelement und jeden
  ohne englische Fassung -- auch für Seiten, die erst noch kommen.
- Drei Texte nach dem Code berichtigt (Sprache, Unitframe der
  Klickzauber, Unitframes je Block).
- Im Spiel ungeprüft; geprüft per Trockenlauf mit vier Gegenproben.

## 0.120.0 -- Dauer am Statustext, „Erste Schritte“, Versionshinweis, Goldkette

Verlangt: „dann bitte 4-7 umsetzen“ und „aus diesem Muster bitte einen
feinen Goldzierrahmen basteln“.

### Dauer am Statustext

- Neuer Haken „Dauer zeigen“ am Statustext (Designer, nur Quelle
  „Status“ als Text): „Tot 1:23“, „Offline 12:40“, „AFK 0:45“, auch für
  „Geist“. Vorgabe aus.
- Gezählt wird ab dem Moment, in dem Sana den Zustand zuerst sieht --
  der Client sagt nicht, seit wann jemand tot ist. Nach dem Anmelden
  oder `/reload` beginnt die Uhr bei null.
- Die Uhr hängt an der Einheit (GUID), nicht am Platz in der Gruppe.
  „Wird belebt“ setzt sie nicht zurück.
- Ein Takt von einer Sekunde, nur solange ein Text eine Uhr zeigt.

### Seite „Erste Schritte“

- Unten in der Leiste, über „Einstellungen“: 21 typische Aufgaben in
  sechs Laschen (Einstieg, Designer, Buffs und Debuffs, Klickzauber,
  Schlachtzug, Profile), jede in zwei, drei Sätzen. Deutsch und
  englisch.
- Der Trockenlauf prüft, dass jede dort genannte Beschriftung im Addon
  wirklich so heißt.

### Hinweis auf eine neuere Version

- Ein Addon kann nicht ins Netz. Sana sagt Gilde und Gruppe seine
  Versionsnummer (`C_ChatInfo.SendAddonMessage`) und hört die der
  anderen; wer eine höhere hört, bekommt EINE Zeile im Chat -- sofort
  und beim nächsten Anmelden wieder, bis das Update da ist.
- Gesendet wird nur die Versionsnummer, je Kanal höchstens einmal in
  der Minute, nie im Kampf. Geglaubt werden nur drei Zahlen.
- Abschaltbar auf der Seite „Einstellungen“ („Auf neuere Version
  hinweisen“). `/sana update` zeigt, was gesendet und gehört wurde.
- Wer allein spielt und in keiner Gilde ist, erfährt so nichts.

### Zierrahmen „Goldkette“

- Ein siebter Zierrahmen: eine fein gedrehte, dünne Goldkette, dem
  Foto nachempfunden und gerechnet (`Media/Zier/Kette_erzeugen.py`),
  nicht das Foto selbst.
- Anders als die übrigen wird ihre Kante GEKACHELT statt gestreckt
  (`Texture:SetTextureSliceMode`), damit die Windungen ihre Form
  behalten. Die Farbe des Indikators tönt sie wie die anderen.

### Aufgeräumt

- Fünf Hinweiszeilen im Designer sind weg (Reaktion, Gesundheit,
  Heilvorschau, Buff-Darstellung, Buff-Liste); was sie sagten, steht
  hinter dem Info-Symbol der Einstellung.

Neue Dateien (`Module/Update.lua`, `Media/Zier/Goldkette.tga`): das
Spiel einmal ganz neu starten, `/reload` genügt nicht.

Im Spiel ungeprüft -- zu messen: ob Forever Addon-Nachrichten in Gilde
und Gruppe zustellt und ob es Zierrahmen kachelt. Geprüft per
Trockenlauf mit sechzehn Gegenproben; eine fand einen echten Fehler
(die Goldkette ließ sich in der Vorlage nicht speichern).

## 0.120.1 -- Goldkette, zweite Fassung

- Gemeldet: „die Goldkette muss nochmal überarbeitet werden, die Ecken
  dürfen ruhig spitzer sein und die Kette noch viel feiner ausarbeiten
  ... es darf schon fast fotorealistisch sein“. Aus drei Entwürfen
  gewählt: C, lang gezogene Windungen.
- Neu gerechnet: ein gedrehter Strang mit schräg umlaufenden Rillen,
  zwei Drähte je Strang, Metallglanz, Schatten in den Rillen und ein
  weicher Schlagschatten. Rund 4 Einheiten stark, Eckradius 2,6 statt
  14.
- Doppelt so fein: die Datei ist 128 x 128. Der Client kann den
  Schnittrand nicht skalieren; die Kette wird darum auf einem halb
  skalierten Unterrahmen gezeichnet.
- Die Farbe des Indikators tönt sie weiter -- für reines Gold Weiß
  wählen.
- Im Spiel ungeprüft (vor allem: sitzt der Unterrahmen sauber?);
  geprüft per Trockenlauf mit sechs Gegenproben. Die Datei hat sich
  geändert: das Spiel einmal neu starten.

## 0.121.0 -- Zierrahmen „Blattkette“

- Verlangt: ein Zierrahmen nach dem Foto einer Goldkette aus
  überlappenden, mandelförmigen Gliedern („und in dem Stil?“). Aus drei
  Entwürfen gewählt: B, größere Glieder mit Knopf und Ösendraht.
- Achter Zierrahmen: polierte Goldplättchen, die sich wie Schuppen
  überlappen und abwechselnd leicht nach innen und außen verdreht sind;
  jedes mit erhabenem Saum und rundem Knopf, an beiden Rändern ein
  dünner Draht. Dem Foto nachempfunden und gerechnet
  (`Media/Zier/Blattkette_erzeugen.py`), nicht das Foto selbst.
- Die Kette läuft um die Ecken und steht nicht über das Unitframe
  hinaus.
- Vierfach fein gerendert (512 x 512), gekachelt, auf dem skalierten
  Unterrahmen der Goldkette gezeichnet.
- Zu erwarten bei gekachelten Rahmen (im Spiel nicht gemessen): geht
  die Kantenlänge nicht auf, ist an einer Ecke ein Glied angeschnitten
  -- bei der Blattkette wiederholt sich das Muster alle 14,7 Einheiten.
- Im Spiel ungeprüft; geprüft per Trockenlauf mit vier Gegenproben.
  Neue Datei: das Spiel einmal neu starten.

## 0.122.0 -- Drei Zierrahmen: Holzleisten, Messingprofil, Bronzefries

- Verlangt: „hier noch ein paar Anregungen für Rahmen, hochauflösend“
  (drei Fotos) -- und zu den drei Entwürfen: „alle drei“.
- **Holzleisten:** dunkle Leisten mit Maserung, an den Ecken überkreuzt,
  auf jeder Kreuzung ein Messingnagel. Die Enden stehen 3 Einheiten
  über den Indikator hinaus (neu: `Kern/Aussehen.ZIER_UEBERSTAND`).
- **Messingprofil:** schmal, gebürstet, mit Außenlippe und Kehle, an den
  Ecken auf Gehrung.
- **Bronzefries:** dunkles Band zwischen zwei blanken Stegen, darin ein
  Zickzack mit Punkten; in jeder Ecke eine Platte mit Messingniete.
  („Bronze“ gab es als Namen schon, darum „Bronzefries“.)
- Alle drei vierfach fein gerendert (256 x 256) und den Fotos
  nachempfunden (`Media/Zier/Rahmen_erzeugen.py`). Holz und Messing
  werden gestreckt -- ihre Kante ist längs gleichförmig --, der
  Bronzefries gekachelt (Zickzack alle 4 Einheiten).
- Damit elf Zierrahmen. Die Indikatorfarbe tönt auch diese; für das
  gerechnete Aussehen Weiß wählen.
- Im Spiel ungeprüft; geprüft per Trockenlauf mit sechs Gegenproben.
  Neue Dateien: das Spiel einmal neu starten.

## 0.123.0 -- Gesundheitswarnung

- Verlangt: „Warnung bei niedriger Gesundheit bitte prüfen“ -- und nach
  der Prüfung: „Bauen kann man ihn ja erstmal, mal schauen ob es
  funktioniert“.
- Neuer Indikator **Gesundheitswarnung (Rand)** im Katalog des
  Designers: erscheint, solange die Gesundheit unter einer Schwelle
  liegt („Warnt unter (%)“, 5 bis 95, Vorgabe 35), rot und pulsierend.
  Als Rand oder als Kasten; Farbe, Animation, Tempo und Gleichtakt wie
  bei der Bedrohung. Keine Werksvorgabe -- wer ihn will, fügt ihn hinzu.
- **Wie es im Kampf geht:** die Gesundheit ist dann geheim, und das
  Addon darf nicht vergleichen. `UnitHealthPercent(einheit, false,
  kurve)` wertet eine Stufenkurve aus (unter der Schwelle 1, darüber
  0), und das Ergebnis geht ungelesen in `SetAlpha` -- derselbe Weg wie
  beim Farbverlauf des Gesundheitsbalkens. Die Skala (0 bis 1 oder 0
  bis 100) kommt vom Gesundheitsbalken desselben Rahmens.
- Tote und Abwesende warnen nicht.
- **Was nicht geht:** ein Ton, eine Meldung oder Zählen -- dafür müsste
  das Addon das Ergebnis lesen.
- `/sana warnung` sagt, ob der Kurvenweg trägt und wie oft gefüllt
  wurde.
- Neue Datei `Module/Warnung.lua`: das Spiel einmal neu starten.
- **Im Spiel ungeprüft, und das ist hier die eigentliche Frage:** ob
  die Warnung im Kampf erscheint und wieder verschwindet. Bleibt sie
  immer sichtbar oder kommt nie, am Gesundheitsbalken den „Bereich von
  UnitHealthPercent“ umstellen. Geprüft per Trockenlauf mit dreizehn
  Gegenproben; eine fand einen echten Fehler (die Skala wurde nie
  gelesen).

## 0.123.1 -- Rahmendicke

- Gemeldet: „es fehlt die Rahmendicke bei der Gesundheitswarnung“. Die
  Linie eines Rahmens war bisher immer einen Bildpunkt stark, an jedem
  Rahmen-Indikator.
- Neuer Regler **„Rahmendicke“** (1 bis 8) im Designer, an jedem
  Indikator der Art Rahmen: Gesundheitswarnung, Bedrohung, Mein Ziel,
  Mouseover und der einfache Rahmen. Vorgabe 1 -- an bestehenden
  Vorlagen ändert sich nichts.
- Das Feld ist `randDicke`, dasselbe wie am Rand einer Fläche; sein
  Bereich reicht darum jetzt auch dort bis 8 statt 4.
- Ein Zierrahmen bringt seine eigene Stärke mit, der Regler wirkt dann
  nicht.
- Im Spiel ungeprüft; geprüft per Trockenlauf mit drei Gegenproben.

## 0.123.2 -- Gesundheitswarnung: dauerhaftes Blinken

- Gemeldet: „die Gesundheitswarnung blinkt dauerhaft, unabhängig vom
  eingestellten Wert“. `/sana warnung` zeigte: der Kurvenweg trägt, aber
  `UnitHealthPercent` ist auf Forever auch außerhalb des Kampfes
  GEHEIM. Die Ursache ist damit nicht bewiesen; geändert sind die zwei
  Stellen, an denen die Fassung von 0.123.0 auf Unbelegtes baute.
- **Die Kurve deckt beide Wertebereiche.** Ob der Client 0 bis 1 oder 0
  bis 100 liefert, lässt sich nicht messen -- die Einstellung am
  Gesundheitsbalken, auf die sich die Warnung verließ, kann also
  niemand prüfen. Eine Kurve mit acht Punkten warnt jetzt in beiden
  Bereichen richtig; die Warnung fragt die Einstellung nicht mehr.
- **Die Stufe geht in die Scheitelfarbe** (`SetVertexColor(1, 1, 1,
  wert)`) statt in `SetAlpha` -- der Kanal, über den auch die
  Bedrohungsanzeige im Kampf ein- und ausblendet.
- `/sana warnung` zählt jetzt jeden Weg einzeln (tot, abwesend, Abfrage
  warf, unlesbar), ob der Setter den Wert annahm, und nennt den letzten
  Fehler.
- Offen: an einem Kasten mit Eckradius oder Rand trägt die Stufe
  vermutlich nicht (die Fläche zeichnet dann eine eigene Form).
- Im Spiel ungeprüft; geprüft per Trockenlauf mit acht Gegenproben.

## 0.123.3 -- Gesundheitswarnung: Sichtprobe

- Gemeldet, mit Video: bei voller Gesundheit pulsiert die Warnung auch
  nach 0.123.2 weiter. Der Wert der Kurve ist geheim -- das Addon kann
  nicht nachsehen, was der Client liefert, der Spieler schon.
- Neu: **`/sana warnung probe`**. Stellt an jedem Warnindikator
  nacheinander sechs Lagen her, je drei Sekunden, und sagt im Chat, was
  zu sehen sein müsste: fester Wert 0 und 1, eine Kurve, die immer 0
  bzw. immer 1 liefert, und je eine Kurve „unter 50 %“ für den Bereich
  0 bis 1 und für 0 bis 100. Welche Schritte anders aussehen als
  angesagt, sagt, wo der Fehler liegt (Setter, Kurve oder Bereich).
- `/sana warnung` nennt zusätzlich je Charakter den Weg des letzten
  Füllens und die Zahl der Indikatoren.
- An der Anzeige selbst ist nichts geändert -- diese Fassung misst nur.
- Gelesen in Blizzards Quelltext: `CurveConstants.ScaleTo100` trägt den
  Kommentar „re-scales any percentage value from [0, 1] to [0, 100]“ --
  das spricht dafür, dass `UnitHealthPercent` 0 bis 1 liefert.

## 0.123.4 -- Gesundheitswarnung: zweite Sichtprobe

- Ergebnis der ersten Probe: „bei allen 6 Schritten hat der Rahmen
  pulsiert“ -- auch bei einem FESTEN Alpha 0 in der Scheitelfarbe. Die
  Kurve ist damit entlastet. Offen sind zwei Fragen: blendet die
  Scheitelfarbe eine Farbfläche auf Forever überhaupt aus, und ist der
  Rand, den man sieht, überhaupt dieser Indikator?
- `/sana warnung probe` prüft jetzt genau das, wieder sechs Schritte zu
  je drei Sekunden: den ganzen Indikator verstecken (`Hide`),
  `SetAlpha(0)` auf den Linien, Farbe mit Alpha 0, Scheitelfarbe mit
  Alpha 0, Animation angehalten, und eine Kurve aus Nullen in
  `SetAlpha`. Vor jedem Schritt wird der Grundzustand wiederhergestellt.
- `/sana warnung` nennt je Indikator den Knopf, an dem er hängt, ob er
  zu sehen ist, seine Größe, die Liniendicke und ob die Animation läuft.
- An der Anzeige selbst ist wieder nichts geändert -- gemessen wird,
  bevor zum dritten Mal umgebaut wird.

## 0.123.5 -- Gesundheitswarnung: die Ursache des Dauerblinkens

- **Gemessen** mit der zweiten Sichtprobe (Video, sechs Schritte, die
  Röte des Rands Bild für Bild ausgewertet):

  | Schritt | Ergebnis |
  |---|---|
  | `Hide` auf dem Indikator | weg |
  | `SetAlpha(0)` auf den Linien | **pulsiert weiter** |
  | `SetColorTexture(r, g, b, 0)` | weg |
  | `SetVertexColor(1, 1, 1, 0)` | **pulsiert weiter** |
  | Animation angehalten | steht, voll sichtbar |
  | Kurve aus Nullen in `SetAlpha` | **pulsiert weiter** |

- **Die Ursache:** solange die Alpha-Animation (Pulsieren, Blinken) auf
  dem Rahmen des Indikators spielt, gilt auf Forever weder die Deckkraft
  noch die Scheitelfarbe einer Linie darunter -- nur das Alpha der Farbe
  selbst. 0.123.0 setzte die Stufe in `SetAlpha`, 0.123.2 in die
  Scheitelfarbe; beides konnte nicht wirken. Kurve und Wertebereich
  waren nie der Fehler.
- **Behoben:** die Stufe geht jetzt in das Alpha der Farbe
  (`SetColorTexture(r, g, b, wert)`; nimmt laut Doku Geheimwerte an).
  Die Deckkraft der eingestellten Farbe steckt dafür in der Kurve.
- Ein Lauflicht pulsiert an der Warnung stattdessen -- seine Flächen
  tragen einen Verlauf und lassen sich so nicht ausblenden.
- `/sana warnung probe` bleibt; Schritt 6 prüft jetzt den neuen Weg
  (Kurve aus Nullen in das Alpha der Farbe).
- Im Spiel ungeprüft: ob `SetColorTexture` den GEHEIMEN Wert wirklich
  annimmt. Fest gesetzt (Schritt 3) ist der Weg bewiesen. Geprüft per
  Trockenlauf mit sieben Gegenproben.

## 0.124.0 -- Balkentextur „Holz“

- Verlangt: „hier noch eine schöne Textur für Balken“ (Bild eines
  Bretts) -- aus zwei Fassungen gewählt: A, grau.
- Neue Balkentextur **„Holz“**: wellige Maserung mit drei Astaugen und
  abgedunkelten Kanten, dem Bild nachempfunden und gerechnet
  (`Media/Balken/Holz_erzeugen.py`). Grau wie alle Balkentexturen --
  Klassenfarbe, Farbverlauf und eigene Farbe tönen sie. Kachelt nahtlos
  mit der ganzen Breite.
- Damit neunzehn eigene Balkentexturen.
- Bestätigt vom Nutzer: die Gesundheitswarnung aus 0.123.5 funktioniert
  -- `SetColorTexture` nimmt auf Forever den geheimen Wert der Kurve an.
- Im Spiel ungeprüft; geprüft per Trockenlauf. Neue Datei: das Spiel
  einmal neu starten.

## 0.124.1 -- Designer: der Rand einer Fläche steht beisammen

- Gemeldet: „die Einstellungen für die Kopfleiste sind etwas unlogisch,
  der Akzentrahmen scheint vererbt und die Schatteneinstellung ist zu
  weit weg vom Akzentrahmen“.
- Bisher stand an einer Fläche die Auswahl „Akzentrahmen“ allein unter
  „Aussehen“, ihr Haken „Rand“ aber vier Reihen tiefer unter „Fläche“
  neben dem Eckradius; Dicke und Farbe der Linie blieben stehen, auch
  wenn ein Band gewählt war; der Schatten kam ganz unten.
- Jetzt unter „Fläche“ in der Reihenfolge, in der man es einstellt:
  **Rand | Art des Randes** (Linie oder ein Band), **Randdicke | Farbe
  des Randes** (nur bei der Linie), **Schatten | Stärke des Schattens**,
  **Eckradius**. Mit einem Band folgt der Schatten direkt auf die Art
  des Randes.
- Die Auswahl heißt an der Fläche „Art des Randes“; an den Leisten
  bleibt „Akzentrahmen“, wo er war.
- Mit einem Band wird die Linie darunter nicht mehr gezeichnet -- ihre
  Einstellungen stehen dann nicht mehr da, also wirken sie auch nicht.
- Gespeichert bleibt alles in denselben Feldern; an Vorlagen ändert
  sich nichts außer der Linie unter einem Band.
- Im Spiel ungeprüft; geprüft per Trockenlauf mit drei Gegenproben.

## 0.125.0 -- Eigene Skala je Unitframe

- Verlangt: „ich möchte einzelne Skalierungsoptionen in den Frames,
  aktuell gibt es ja nur eine für alle“.
- Neuer Regler **„Eigene Skala“** (0,50 bis 2,00) bei jedem Unitframe:
  - Seite „Unitframes“: je einer für Spieler, Ziel, Ziel des Ziels,
    Fokus und Begleiter, in der Zeile des Unitframes;
  - Seite „Allgemein“: Lasche „Gruppe“ (gilt für Gruppe und
    Schlachtzug zusammen -- sie teilen ein Fenster), Lasche „Tanks“,
    Lasche „Begleiter“.
- Die eigene Skala wird mit der gemeinsamen **malgenommen**. Der Regler
  „Skala“ und „Empfohlen“ auf der Seite „Bearbeitungsmodus“ machen
  weiter alles zusammen größer oder kleiner; die Verhältnisse bleiben.
- Ein Unitframe bleibt beim Skalieren liegen, wo es ist (der
  gespeicherte Versatz wird umgerechnet, nur für dieses eine).
- Das Ziel des Mitglieds hängt an seinem Gruppenknopf und erbt die Skala
  der Gruppe.
- Im Kampf wirkt die Skala erst danach, wie bisher. `/sana skala` nennt
  die eigenen Werte.
- Vorgabe überall 1,00 -- an bestehenden Aufstellungen ändert sich
  nichts.
- Im Spiel ungeprüft; geprüft per Trockenlauf mit sieben Gegenproben.

## 0.125.1 -- „Skalierung“ statt „Skala“

- Verlangt: „mach aus dem Wort Skala bitte Skalierung“.
- Überall, wo man es liest: der Regler „Skalierung“ im
  Bearbeitungsmodus, „Eigene Skalierung“ bei jedem Unitframe, die
  Hilfetexte dazu, der Abschnitt in „Erste Schritte“ und die Ausgabe
  von `/sana skala`.
- Der Befehl selbst heißt weiter `/sana skala` (englisch `/sana scale`),
  und an den gespeicherten Einstellungen ändert sich nichts. Englisch
  bleibt „Scale“.

## 0.126.0 -- Sprungknöpfe, klarere Begriffe, Farbenblind-Palette

Die ersten drei von sechs Verbesserungen aus der Recherche zur
Bedienbarkeit.

- **„Erste Schritte“ führt hin:** jede der 21 Aufgaben hat rechts neben
  der Überschrift den Knopf „Dorthin“, der die Seite öffnet, um die es
  geht.
- **Begriffe vereinheitlicht** (an den gespeicherten Einstellungen
  ändert sich nichts):
  - „Akzentrahmen“ → „Art des Akzentrands“
  - „Randdicke“ → „Dicke des Randes“
  - „Versatz X / Y“ → „Versatz waagerecht / senkrecht“
  - „Begleiter untereinander“, „Tanks untereinander“ → „… senkrecht
    anordnen“
  - „Restzeit-Balken“ → „Laufzeit-Balken“
- **Farbenblind-Palette:** neuer Haken auf der Seite „Einstellungen“
  unter „Aussehen“. Er färbt die sechs Debuff-Arten in den Farben von
  Okabe und Ito, die bei allen Formen der Farbfehlsichtigkeit
  auseinanderzuhalten sind (Magie Blau, Fluch Rotviolett, Krankheit
  Gelb, Gift Blaugrün, Blutung Zinnober, Raserei Orange). Gilt für
  Symbolränder, Dispelbilder, Flut und Legende, für alle Charaktere,
  und sofort -- die Aurenanzeigen werden dafür neu aufgebaut.
- Im Spiel ungeprüft; geprüft per Trockenlauf mit Gegenproben.

## 0.127.0 -- Auf Vorgabe zurück, je Einstellung

Der vierte von sechs Punkten aus der Recherche zur Bedienbarkeit.

- Im Designer steht hinter jeder Einstellung, die von der Vorgabe
  abweicht, ein kleiner Punkt in der Akzentfarbe. So ist auf einen
  Blick zu sehen, was an einem Indikator verstellt ist.
- Ein Klick auf den Punkt stellt die Vorgabe dieser einen Einstellung
  wieder her; der Punkt verschwindet.
- „Vorgabe“ heißt: so, wie der Indikator aus dem Katalog kam -- ein
  Statustext also rot und mittig, nicht weiß und links oben. Hat der
  Katalog für ein Feld keinen eigenen Wert, gilt die allgemeine Vorgabe
  des Feldes. Wer die Quelle eines Indikators umgestellt hat, bekommt
  die allgemeinen Vorgaben.
- Gilt für Regler, Listen, Haken und Farbfelder der Indikatoren. Art
  und Quelle haben keinen Punkt, ebenso wenig Breite und Höhe des
  Unitframes und die Einstellungen der eigenen Zauber.
- Ein frisch angelegter Indikator trägt keinen Punkt (geprüft für
  jeden Katalogeintrag).
- Im Spiel ungeprüft; neuer Trockenlauf `vorgabe_dry.lua` mit
  Gegenproben.

## 0.127.1 -- Kehrtpfeil statt Punkt

- Verlangt: „anstatt des Vierecks hätte ich gern ein U-Turn-Pfeil“.
- Das Zeichen hinter einer geänderten Einstellung ist jetzt ein Pfeil
  nach links mit Rückbogen (Entwurf C aus drei Vorschlägen), 14 statt 9
  Bildpunkte groß, in der Akzentfarbe und unter der Maus weiß.
- Neue Grafik `Media/Rund/Kehre.tga` -- das Spiel muss dafür einmal
  ganz neu gestartet werden, ein `/reload` reicht nicht.

## 0.128.0 -- Eine Seite, die nicht passt, rollt

Der fünfte Punkt aus der Recherche zur Bedienbarkeit.

- Bisher galt: keine Seite rollt, jede ist auf die Vorgabegröße des
  Fensters gemessen. Wer das Fenster aber schmal zog, bekam mehr
  Zeilenumbrüche in Hinweisen und Seitenkopf -- die Seite wurde höher,
  und ihr unteres Ende hing über den Fensterrand hinaus.
- Jetzt rollt eine solche Seite mit dem Mausrad. Am rechten Rand zeigt
  ein schmaler Streifen in der Akzentfarbe, wie viel es gibt und wo man
  steht; was über- oder untersteht, wird am Rand des Inhalts
  abgeschnitten.
- An einer Seite, die passt, ändert sich nichts: kein Balken, keine
  schmalere Spalte, kein Abschneiden, und das Mausrad zoomt über ihr
  weiter die Kamera. In der Vorgabegröße passt jede Seite; die Messung
  gegen die nutzbare Höhe bleibt bestehen.
- Beim Seitenwechsel fängt jede Seite oben an; wird das Fenster wieder
  größer gezogen, kehrt eine gerollte Seite von selbst zurück.
- Gerollt wird nur mit dem Mausrad -- der Streifen lässt sich nicht
  ziehen.
- Im Spiel ungeprüft; neuer Trockenlauf `roll_dry.lua` mit acht
  Gegenproben.

## 0.128.1 -- Kein Kehrtpfeil an Haken

- Verlangt: „Checkboxen brauchen keinen Zurückbutton, da sie nur zwei
  Zustände kennen“.
- Der Pfeil „auf Vorgabe zurück“ steht nur noch an Reglern, Listen und
  Farbfeldern. An einem Haken ist der Klick auf den Haken selbst der
  Weg zurück.

## 0.129.0 -- Designer aus einem Guss

Gemeldet mit vier Bildern der rechten Designerspalte: „damit alles
einheitlicher und übersichtlicher wirkt“.

- **Beschriftungen auf einer Linie:** Die Beschriftung eines Reglers
  sitzt jetzt auf der Höhe seiner Zahl -- und damit auf derselben Höhe
  wie die einer Liste oder eines Hakens daneben. Bisher stand sie sechs
  Bildpunkte höher („Zierrahmen“ neben „Rahmendicke“, „Animation“ neben
  „Tempo“). Gilt für jeden Regler im ganzen Fenster.
- **Abschnitte sind Absätze:** Über „Wo“, „Aussehen“ und jeder weiteren
  Abschnittsüberschrift liegt jetzt Luft; sie klebten an der Reihe
  darüber wie eine weitere Zeile.
- **Auren haben „Aussehen“:** Auf der Lasche „Anzeige“ steht die
  Überschrift jetzt zwischen der Lage und Stapelrichtung, Symbolgröße
  und Darstellung -- wie bei jeder anderen Art.
- **Die Liste „Inhalt“ spricht Deutsch:** Zehn Quellen standen dort mit
  ihrem inneren Namen („warnung“, „portraitKlasse“, „faehigkeiten“ …).
  Sie heißen jetzt wie im Katalog: Gesundheitswarnung, Porträt
  (Klasse), Zauberleiste und so weiter.
- **„Immer sichtbar“ statt „Fester Text“:** bei allem, was kein Text
  ist -- ein Zierrahmen mit dem Inhalt „Fester Text“ ergab keinen Sinn.
- Im Spiel ungeprüft; neuer Trockenlauf `guss_dry.lua` mit Gegenproben.

## 0.129.1 -- Der Unitframe-Bereich ist ein Kasten

- Gemeldet mit Bild: „der Bereich Indikator ist als geschlossener
  Kasten angelegt, der Unitframe-Bereich aber nicht“.
- Der obere Bereich des Designers (Template, Breite, Höhe, Lupe,
  Eckradius und die Werkzeuge zum Anordnen) liegt jetzt in einem Kasten,
  gebaut wie der des Indikators: dieselbe Fläche, derselbe Rand in der
  Akzentfarbe, dieselbe Rundung, dieselbe Titelzeile mit Strich
  darunter.
- „Unitframe“ steht in derselben Schrift und an derselben Stelle wie
  „Indikator“.
- Der Kasten um die Werkzeuge liegt jetzt innerhalb und reicht nicht
  mehr bis an die Kante.
- Im Spiel ungeprüft; `tafel_dry.lua` erweitert.

## 0.129.2 -- Beide Kästen gleich breit und mittig

- Gemeldet mit Bild: „die Breite der Kästen ist nicht einheitlich“ --
  und als Grundsatz: eine Oberfläche soll, wo machbar, symmetrisch
  aufgebaut sein.
- Der Kasten um den Indikator war rechts zehn Einheiten breiter als der
  um das Unitframe, und beide standen links näher am Fensterrand als
  rechts. Der Grund: die Kopfreihen rechneten mit der Seitenbreite, der
  untere Teil hing am Rand des Fachs -- und das Fach ist zwölf
  Einheiten breiter als die Seite.
- Die Designerseite rechnet jetzt mit der ganzen Fachbreite. Beide
  Kästen sind gleich breit und haben links und rechts denselben Abstand
  zum Rand; die rechte Spalte gewinnt dabei zwölf Einheiten.
- Andere Seiten bleiben, wie sie sind.
- Im Spiel ungeprüft; `tafel_dry.lua` erweitert, drei Gegenproben.

## 0.130.0 -- Eigene Fenster

Verlangt: „ich möchte gern selber Fenster erzeugen können und festlegen,
welche Frames darin enthalten sind -- wenn ich zum Beispiel mir ein
zweites Fenster mit rudimentären Gruppenframes aufbauen möchte, um
einfaches Decurse zu betreiben“. Auf Nachfrage: Mitglieder von Gruppe
und Schlachtzug, eigenes Template je Fenster, dieselbe Klickbelegung
wie überall, beliebig viele.

- **Anlegen:** Seite „Allgemein“, neue Lasche „Eigene Fenster“. Name
  eintippen, wählen, womit es anfängt -- „Kopie der Gruppe“ (sieht
  zunächst aus wie die Gruppe) oder „Nur der Name“ (leeres Template) --
  und „Fenster anlegen“.
- **Wer darin steht:** alle Mitglieder, nur Tanks, nur Heiler oder nur
  Schadensklassen. Dazu Haken für Schlachtzug und 5er-Gruppe,
  senkrecht oder waagerecht, Mitglieder je Reihe und Abstand.
- **Eigenes Template:** Jedes Fenster steht im Designer unter seinem
  Namen in der Liste „Template“ -- mit eigener Größe und eigenen
  Indikatoren. Für ein Decurse-Fenster also: „Nur der Name“ anlegen und
  im Designer „Bannbare Debuffs“ aus dem Katalog dazulegen.
- **Verschieben:** im Bearbeitungsmodus, am Griff mit dem Namen des
  Fensters.
- **Klickzauber:** die der Gruppe (als Erbe auf der Seite „Vererbung“
  zu sehen). Wer das Erbe löst, bekommt eine eigene Belegung -- die
  hängt dann nicht an den Klickprofilen.
- **Umbenennen und Löschen** auf derselben Lasche. Löschen entfernt das
  Fenster samt Template und lässt sich nicht zurücknehmen.
- Ein Fenster zeigt dieselben Mitglieder ein weiteres Mal; in der
  Gruppe bleiben sie stehen. Ohne Gruppe ist es leer -- die Vorschau
  der Gruppe füllt es zum Einrichten.
- Anlegen, Löschen und Umordnen geschehen außerhalb des Kampfes; ein
  Rollenwechsel im Kampf gilt danach.
- `/sana eigen` (englisch `/sana windows`) nennt, was es gibt; mit
  `seite` öffnet es die Lasche.
- Die Fenster gehören zum Profil und wandern in ein Preset mit.
- **Im Spiel ungeprüft.** Ob Forever Rollen liefert, entscheidet, ob
  die Filter Heiler und Schadensklassen dort etwas zeigen. Noch ohne
  eigene Skalierung je Fenster. Neue Datei `Rahmen/Eigen.lua` -- das
  Spiel muss einmal ganz neu gestartet werden.
- Neuer Trockenlauf `eigen_dry.lua` mit dreizehn Abschnitten und zwölf
  Gegenproben.

## 0.130.1 -- Eigene Fenster auch allein

- Verlangt: „ich möchte custom windows auch solo sehen können“.
- Neuer Haken „Fenster auch allein“ auf der Lasche „Eigene Fenster“,
  Vorgabe an -- auch für Fenster, die es schon gab. Ohne Gruppe steht
  dann der eigene Charakter darin, sofern der Filter ihn nimmt (ein
  Fenster „Nur Tanks“ bleibt für einen Heiler leer).
- Der Haken „Mitglieder senkrecht anordnen“ steht jetzt neben den
  beiden Reglern.

## 0.131.0 -- Allein, 5er-Gruppe, Schlachtzug: für jedes Gruppenfenster

- Verlangt: „diese Option brauchen alle Gruppenfenster, dass ich wählen
  kann, ob solo, Gruppe oder Schlachtzug enabled oder disabled“.
- Jedes der vier Gruppenfenster hat jetzt drei Haken -- allein, in der
  5er-Gruppe, im Schlachtzug:
  - **Gruppe** (Lasche „Gruppe“): neu alle drei, Vorgabe an -- es
    ändert sich nichts, bis man einen abwählt. Damit lässt sich die
    Gruppe etwa allein oder im Schlachtzug ganz ausblenden.
  - **Tanks:** neu „Tanks allein“ (Vorgabe aus) -- zeigt den eigenen
    Charakter, wenn er die Rolle Tank hat.
  - **Begleiter:** neu „Begleiter allein“ (Vorgabe aus) -- zeigt den
    eigenen Begleiter.
  - **Eigene Fenster:** seit 0.130.1.
- Die Vorschau der Gruppe füllt auch ein ausgeschaltetes Fenster, damit
  es sich einrichten lässt.
- Auf der Lasche „Gruppe“ ist dafür der Trennstrich über dem Hinweis
  entfallen.
- Im Spiel ungeprüft; neuer Trockenlauf `zeigen_dry.lua` mit vier
  Gegenproben.

## 0.131.1 -- Die belebte Gruppenprobe belebt auch eigene Fenster

- Gefragt: „sind eigene Fenster auch im belebten Testmodul
  integriert?“ -- sie waren es nicht. Die Gruppenprobe belebte nur die
  Vorschauknöpfe der Gruppe; ein eigenes Fenster zeigte daneben den
  eigenen Charakter bei vollem Leben, so oft die Vorschau reichte.
- Jetzt leben die aufgefüllten Knöpfe eigener Fenster mit: erfundene
  Namen und Klassen, bewegte Lebensbalken, Tod, Buffs -- und Fluch oder
  Gift am Indikator „Bannbare Debuffs“. Ein Fenster fürs Entfluchen
  lässt sich so einrichten, ohne dass jemand verflucht sein muss.
- Echte Mitglieder (auch der eigene Charakter) bleiben echt, wie in
  der Gruppe. Jedes Fenster zeigt andere erfundene Mitglieder.
- Die Fenster für Tanks und Begleiter belebt die Probe weiterhin nicht.
- Im Spiel ungeprüft; `eigen_dry.lua` Abschnitt 14, zwei Gegenproben.

## 0.131.2 -- Abstände bis 60

- Verlangt: „die Abstände zwischen Mitgliedern bitte auf 60 erweitern,
  20 ist zu wenig“.
- Die Abstandsregler aller vier Gruppenfenster gehen jetzt bis 60 statt
  bis 20: Gruppe (waagerecht und senkrecht), Tanks, Begleiter und
  eigene Fenster.

## 0.132.0 -- Fenstertitel als Reiter

- Verlangt: „dann noch die Fenstertitel einblendbar machen wie ein
  Karteireiter“.
- Neuer Haken „Titel als Reiter“ bei jedem eigenen Fenster, dazu
  „Titel der Tanks als Reiter“ und „Titel der Begleiter als Reiter“.
  Vorgabe aus.
- Der Reiter ist ein kleines Schild über der linken oberen Ecke des
  Fensters mit dessen Namen und einem Strich in der Akzentfarbe -- im
  Spiel zu sehen, nicht nur im Bearbeitungsmodus.
- Er liegt außerhalb des Fensters: kein Mitglied rückt, die Größe
  bleibt. Über einem leeren Fenster steht keiner. Wird ein Fenster
  umbenannt, folgt der Reiter.
- Der Reiter nimmt keine Maus -- verschoben wird weiter am Griff im
  Bearbeitungsmodus.
- Die Gruppe selbst hat keinen Reiter; im Schlachtzug gibt es dort die
  Titelleisten je Gruppe.
- Im Spiel ungeprüft; `zeigen_dry.lua` Abschnitt 7, zwei Gegenproben.

## 0.132.1 -- Lasche „Gruppe“ aufgeräumt, Markierung der Laschen

- **Fehler behoben:** Gemeldet mit Bild -- „Gruppe ist geöffnet, aber
  der Fokus liegt noch auf Eigene Fenster“. Beim Wechsel der Lasche
  wechselte der Inhalt sofort, die Markierung in der Leiste aber erst
  beim nächsten Auffrischen der Seite: sie hing immer einen Schritt
  hinterher. Das galt für den Klick auf eine Lasche genauso wie für
  das Öffnen über einen Befehl oder einen „Dorthin“-Knopf, und auf
  jeder Seite mit Laschen. Jetzt stellt dieselbe Stelle beides.
- **Lasche „Gruppe“ aufgeräumt:** ein Raster aus drei Spalten durch die
  ganze Lasche, wo vorher jede Reihe anders geteilt war.
  - „Anordnung“: die drei Regler in einer Reihe (Unitframes je Block,
    Abstand waagerecht, Abstand senkrecht), darunter „Senkrecht
    anordnen“, „Nach Rollen sortieren“ und die Reihenfolge.
  - Neuer Absatz „Sichtbarkeit und Größe“: allein / 5er-Gruppe /
    Schlachtzug und die eigene Skalierung.
  - „Ziel des Mitglieds“: der Haken, darunter Seite und die beiden
    Versatzregler in einer Reihe. Der Trennstrich davor ist entfallen,
    die Überschrift ist der Absatz.
- Im Spiel ungeprüft; `allgemein_dry.lua` prüft die Markierung auf
  allen drei Wegen, mit Gegenprobe.

## 0.133.0 -- „Erste Schritte“ als Tabelle

- Gemeldet mit Bild: „die Texte sind schlecht zu lesen, die
  Zeilenabstände etwas eng, ich schlage einen tabellarischen Aufbau
  vor“.
- Jede Aufgabe ist jetzt eine Tabellenzeile mit drei Spalten: links der
  Titel, in der Mitte die Erklärung, rechts ein schmaler Knopf
  „Dorthin“ -- in jeder Zeile an derselben Stelle. Bisher stand der
  Titel als Überschrift neben einem Knopf über die halbe Breite, und
  der Text lief darunter über das ganze Fenster.
- Jede zweite Zeile ist leicht hinterlegt.
- Mehr Zeilenabstand in Titel und Erklärung; die Erklärung läuft in
  einer schmaleren Spalte und damit in kürzeren Zeilen.
- Jede Zeile misst ihre Höhe aus dem eigenen Text -- die ungleiche
  Lücke vor einzelnen Aufgaben ist damit weg.
- Im Spiel ungeprüft; `v120_dry.lua` prüft Lage, Höhe, Hinterlegung und
  Knopf jeder der 21 Zeilen, drei Gegenproben.

## 0.134.0 -- Schriften und Texturen anderer Addons

- Verlangt, nach dem Vergleich mit anderen Unitframe-Addons: Schriften
  und Texturen anderer Addons sollen zur Auswahl stehen.
- Sana liest jetzt **LibSharedMedia-3.0**, die Bibliothek, bei der
  Addons ihre Medien anmelden -- wenn ein anderes Addon sie mitbringt:
  - **Balkentexturen** stehen hinten in jeder Texturauswahl, mit dem
    Vorsatz „SM:“. Was Sana oder Blizzard schon führt, erscheint nicht
    doppelt.
  - **Schriften** stehen in der Schriftwahl, ebenfalls mit „SM:“, jede
    in ihrer eigenen Schrift gezeigt. Die Größe stellt wie bisher der
    Regler daneben.
- **Die Bibliothek ist nicht eingebettet.** Sana bringt weiter keinen
  fremden Code mit; ohne ein Addon, das sie lädt (etwa ein
  SharedMedia-Paket oder eine der großen Oberflächen), ändert sich
  nichts.
- Meldet ein Addon seine Medien erst später an, kommen sie dazu.
- Wird das liefernde Addon entfernt, fällt eine gewählte Schrift still
  auf die Standardschrift zurück. Eine gewählte Textur bleibt als Pfad
  gespeichert; fehlt die Datei dann, muss eine andere gewählt werden.
- `/sana schriften` nennt, ob die Bibliothek geladen ist und wie viele
  ihrer Schriften tragen.
- Im Spiel ungeprüft; neuer Trockenlauf `medien_dry.lua` mit sechs
  Gegenproben. Die Schnittstelle ist aus der Dokumentation der
  Bibliothek belegt (`:List`, `:Fetch`, der Rückruf
  `LibSharedMedia_Registered`).

## 0.135.0 -- Alle Skalierungen an einem Ort

- Verlangt, mit Bild der Seite „Unitframes“: „dann bitte alle
  Skalierungen hierher legen“.
- Die Seite „Unitframes“ hat jetzt zwei Laschen:
  - **Anzeigen:** wie bisher -- je Unitframe „zeigen“ und „Blizzards
    Unitframe aus“, dazu die beiden Knöpfe. Ohne die Regler.
  - **Skalierung:** jede Skalierung in einem Raster aus drei Spalten --
    oben die gemeinsame mit dem Knopf „Empfohlen“, darunter Spieler,
    Ziel, Ziel des Ziels, Fokus, Begleiter, dann Gruppe und
    Schlachtzug, Tanks, Gruppenbegleiter.
- **Neu: eigene Fenster haben eine eigene Skalierung** -- auf derselben
  Lasche, über eine Auswahl und einen Regler. Sie hängt an der Kennung
  des Fensters, bleibt also beim Umbenennen, und geht beim Löschen mit.
- An den alten Stellen stehen die Regler nicht mehr: Laschen Gruppe,
  Tanks und Begleiter, und die gemeinsame Skalierung im
  Bearbeitungsmodus. Dort bleibt die Deckkraft, daneben ein Knopf „Zur
  Skalierung“.
- Auf der Lasche „Gruppe“ heißt der Absatz jetzt „Sichtbarkeit“; die
  Lasche hat wieder Luft.
- Gespeicherte Skalierungen bleiben, wie sie sind.
- Im Spiel ungeprüft; `skala_dry.lua` prüft jeden Regler der Lasche
  gegen sein Unitframe, vier Gegenproben.

## 0.136.0 -- Eigene Fenster aus einem anderen Profil holen

- Gefragt: „sind custom windows charakterbezogen? Auf einem anderen
  Charakter sehe ich mein custom window nicht mehr“ -- ja, sie liegen
  im Profil, und jeder Charakter hat seines. Gewählt: die Trennung
  bleibt, dazu eine **kontoweite Bibliothek**.
- Lasche „Eigene Fenster“, neue Reihe **„Aus einem anderen Profil“**:
  eine Liste aller eigenen Fenster aus den anderen Profilen dieses
  Kontos („Name (Profil)“) und der Knopf **„Fenster holen“**.
- Geholt wird eine **Kopie** in das aktuelle Profil: Filter, Anordnung,
  Sichtbarkeit, Lage, das Template des Fensters und seine Skalierung.
  Die Klickbelegung ist wie bei jedem eigenen Fenster die der Gruppe.
  Danach sind beide unabhängig -- eine Änderung hier ändert das Fenster
  im anderen Profil nicht, und umgekehrt.
- Die Kopie bekommt eine neue Kennung; dasselbe Fenster lässt sich
  mehrfach holen. Im Kampf wird nichts geholt.
- Ohne anderes Profil mit eigenen Fenstern sind Liste und Knopf
  gesperrt.
- Zu sehen ist der Stand, den das andere Profil beim letzten Abmelden
  oder `/reload` jenes Charakters hatte.
- Im Spiel ungeprüft; `eigen_dry.lua` Abschnitt 15 prüft Bibliothek,
  Kopie, Unabhängigkeit, Skalierung und den Knopf, sechs Gegenproben.

## 0.137.0 -- Bossrahmen

- Verlangt: „dann jetzt erstmal die BossRahmen“.
- **Neu: der zehnte Rahmen „Bosse“** (`Rahmen/Boss.lua`). Bis zu fünf
  Unitframes für `boss1` bis `boss5`, jeder an seinem festen Platz.
  Sichtbar ist nur, wen das Spiel gerade als Boss führt.
- **Feste Plätze, keine Umordnung:** ein Boss erscheint im Kampf, und
  dort darf niemand einen geschützten Knopf anlegen oder verschieben.
  Alle fünf entstehen darum vorher. Fehlt der zweite und der dritte ist
  da, bleibt der zweite Platz leer.
- **Eigenes Template „Bosse“** im Designer, mit eigener Vererbung und
  Klickbelegung. Beim ersten Einschalten erbt es Aussehen, Template und
  Klickbelegung vom Ziel -- einmal; wer ein Erbe löst, behält das.
- Seite „Unitframes“, neue Lasche **„Bosse“**: „Bosse zeigen“,
  „Blizzards Bossrahmen aus“, „Bosse senkrecht anordnen“, „Abstand der
  Bosse“ (0 bis 60). Vorgabe: aus.
- Blizzards Bossrahmen gehen nur weg, solange Sanas gezeigt werden --
  auf demselben Weg wie bei Spieler und Ziel.
- Eigene Skalierung auf der Lasche „Skalierung“; verschieben im
  Bearbeitungsmodus über den Griff „Bosse“, der alle fünf Plätze
  umschließt.
- Die Gruppenprobe zeigt alle fünf Plätze zum Einrichten.
- `/sana boss` (englisch `bosses`) druckt je Platz, ob das Spiel dort
  einen Boss führt; dazu `an`, `aus`, `neu`.
- **Nachgelesen, nicht gemessen:** die Einheiten `boss1..5`, die
  Ereignisse `INSTANCE_ENCOUNTER_ENGAGE_UNIT` und
  `UNIT_TARGETABLE_CHANGED` und der Rahmen `BossTargetFrameContainer`
  stehen in Blizzards Forever-Quelltext
  (`Blizzard_UnitFrame/Mainline/TargetFrame.lua` und `.xml`). Ob
  Forever die Plätze im Spiel wirklich besetzt, zeigt erst ein Bosskampf.
- Neue Datei: der Client muss neu gestartet werden.
- `boss_dry.lua` mit sieben Gegenproben; sechs fallen wie erwartet auf.
  Die siebte (Aufschieben im Kampf) bleibt grün, weil `K.Charakter`
  selbst aufschiebt -- das Anlegen der Knöpfe im Kampf ist damit nicht
  eigens belegt.

## 0.137.1 -- „Erste Schritte“ und README nachgezogen

- Verlangt: „erste Schritte und Readme aktualisieren“.
- **„Erste Schritte“, drei neue Zeilen** (24 statt 21): „Ein eigenes
  Fenster, etwa zum Entfluchen“ und „Bosse in eigenen Unitframes“ auf
  der Lasche „Schlachtzug“, „Ein eigenes Fenster auf einem anderen
  Charakter“ auf der Lasche „Profile“. Jede mit dem Knopf „Dorthin“.
- **Berichtigt:** „Größe ändern“ nannte noch den Bearbeitungsmodus; die
  Skalierung steht seit 0.135.0 auf der Seite „Unitframes“, Lasche
  „Skalierung“. Der Knopf führt jetzt dorthin.
- **README (deutsch und englisch):** Bossrahmen, Gruppenfenster mit den
  Schaltern für allein/5er/Schlachtzug und Titelreiter, eigene Fenster
  samt Holen aus einem anderen Profil, Skalierung je Unitframe,
  LibSharedMedia (wahlweise, nicht eingebettet), „Erste Schritte“,
  Hilfetexte, „Auf Vorgabe zurück“, Farbenblind-Palette. Die Angabe
  „zwölf Balkentexturen“ ist ohne Zahl ersetzt.
- Keine Änderung am Verhalten der Unitframes.

## 0.137.2 -- Fehler: Debuffs des alten Ziels blieben am Zielrahmen stehen

- Gemeldet: „wenn ich einen Gegner anvisiere und einen Debuff auf ihn
  lege (Schattenwort: Schmerz), sehe ich das am Targetframe; wenn ich
  das Ziel wechsele, bleibt die Debuffanzeige bestehen, obwohl das neue
  Target den Debuff gar nicht hat“ -- die ganze Zeit im Kampf.
- **Ursache:** Auren zeichnet Blizzards `AuraContainer`, und der hört
  nur auf `UNIT_AURA`. Beim Zielwechsel bleibt der Token `target`
  derselbe: Sanas `SetUnit` tat dann nichts (Blizzard prüft „nur bei
  anderem Token“, `Blizzard_AuraContainer.lua:40-47`), und für den
  Wechsel selbst feuert kein `UNIT_AURA`. Der Behälter zeigte die Auren
  des alten Ziels, bis am neuen eine kam oder ging.
- **Behoben:** wird ein Unitframe aufgefrischt, weil hinter seinem Token
  jemand anderes steht, ruft `Module/Auren` jetzt `UpdateAllAuras` --
  genau dafür stellt Blizzard es bereit (`:50-54`, „e.g. target
  changes“).
- Das gilt für **Ziel, Ziel des Ziels, Fokus, das Ziel eines Mitglieds
  und die Bosse** -- Buffs, Debuffs und bannbare Debuffs.
- Nicht bei jedem Auffrischen: eine Änderung der Gesundheit oder der
  Maße baut die Auren nicht neu.
- Im Spiel ungeprüft; `aurenziel_dry.lua` prüft es außerhalb und im
  Kampf, zwei Gegenproben.

## 0.138.0 -- Begrüßungsfenster und „Was ist neu“

- Verlangt: „Was wir noch brauchen ist ein Begrüßungsfenster für den
  Start und bei Updates ein Hinweisfenster das kurz beschreibt was
  geändert wurde.“
- **Begrüßungsfenster** beim allerersten Start (es gab noch keine
  gespeicherten Daten): ein Satz und vier Handgriffe -- Einstellungen
  öffnen, Unitframes verschieben, Designer, „Erste Schritte“.
- **Fenster „Was ist neu“** nach einem Update: je Version ein, zwei
  kurze Zeilen, die neuesten zuerst, höchstens fünf Versionen. Gezeigt
  wird, was seit der zuletzt gesehenen Version dazukam.
- Beide einmal je Konto und Version, **nie im Kampf** (dann danach),
  mittig, mit Logo. Zwei Knöpfe: „Erste Schritte“ und „Schließen“;
  Escape schließt auch.
- Wer von einer Version vor 0.138.0 kommt, sieht einmal „Was ist neu“
  mit den letzten fünf Einträgen.
- **Abschaltbar** auf der Seite „Einstellungen“: „Nach einem Update
  zeigen, was neu ist“; daneben der Knopf „Was ist neu“, der das
  Fenster jederzeit zeigt. Die Begrüßung kommt genau einmal.
- `/sana neuigkeiten` (englisch `whatsnew`) und `/sana willkommen`
  (`welcome`) zeigen die Fenster; `/sana neuigkeiten bericht` sagt, was
  beim Start fällig wäre.
- Die Texte stehen in `Kern/Neuigkeiten.lua`, von Hand gepflegt und für
  den Spieler geschrieben, deutsch und englisch. Ein Test hält fest,
  dass jede Zeile übersetzt ist und kein Eintrag der Version vorauseilt.
- Der Hinweis auf eine neuere Version im Chat (0.120.0) bleibt, wie er
  ist: der sagt, dass es ein Update GIBT; das neue Fenster, was es
  gebracht hat.
- In `CHANGELOG.en.md` heißt die Seite bei 0.133.0 jetzt „First Steps“
  wie im Spiel.
- Zwei neue Dateien: der Client muss neu gestartet werden.
- Im Spiel ungeprüft; `neu_dry.lua` mit sechs Gegenproben.

## 0.138.1 -- Fehler: Lasche „Bosse“ blieb nach dem Einschalten grau

- Gemeldet mit Bild: „Show Bosses“ angehakt, aber „Hide Blizzard Boss
  Frames“, „Stack Bosses Vertically“ und „Boss Spacing“ ausgegraut und
  nicht benutzbar.
- **Ursache:** die drei sind gesperrt, solange die Bossrahmen aus sind.
  Eine Sperre wird beim Auffrischen der Seite bewertet -- und der Haken
  „Bosse zeigen“ löste keines aus. Die drei wurden erst frei, wenn man auf
  eine andere SEITE und zurück wechselte; ein Laschenwechsel frischt
  nicht auf (nachgestellt im Trockenlauf).
- **Behoben:** der Haken frischt die Lasche auf; die drei folgen ihm
  sofort, in beide Richtungen.
- Die übrigen Sperren im Fenster durchgesehen: dieselbe Lücke gibt es
  sonst nirgends.
- `boss_dry.lua` drückt den Haken und prüft die drei; eine Gegenprobe.

## 0.139.0 -- Komfort: Regler laufen weiter, Felder übernehmen beim Verlassen

- Verlangt: „wenn man + oder minus bei den Slidern drückt, möchte ich
  bei gedrückter Maustaste ein automatisches Weiterlaufen der Werte, und
  bei Eingabefenstern wie zum Beispiel Custom-Windows-Titel sollte auch
  ein leave box ausreichen, um den Text zu übernehmen, und nicht
  unbedingt Enter notwendig sein“.
- **+ und − laufen weiter:** ein kurzer Klick bleibt ein Schritt. Wer
  die Taste hält, bekommt nach 0,4 Sekunden den ersten Schritt und dann
  etwa vierzehn je Sekunde, bis zum Anschlag. Das Loslassen gibt keinen
  Schritt dazu. Gilt für jeden Regler im Fenster und im Designer.
- **Eingabefelder übernehmen beim Verlassen:** bisher verwarf ein Feld,
  was nicht mit Enter bestätigt war. Jetzt übernimmt es auch, wenn man
  woandershin klickt oder in ein anderes Feld wechselt. Escape verwirft
  weiterhin. Ein Feld, in das man nur hineingeklickt hat, schreibt
  nichts.
- **Dazu nötig:** ein Eingabefeld behält im Client den Fokus, auch wenn
  man daneben klickt. Sana hört deshalb, solange eines seiner Felder
  den Fokus hat, auf `GLOBAL_MOUSE_DOWN` und gibt den Fokus ab, wenn die
  Maus nicht über dem Feld liegt. Der Mausdruck kommt vor dem Klick des
  getroffenen Knopfes: wer einen Namen tippt und gleich „Fenster
  anlegen“ drückt, hat den Namen schon übernommen.
- Das gilt auch für das Zahlfeld der Regler. Nicht für die großen
  Felder für Import und Export.
- **Nachgelesen, nicht gemessen:** `GLOBAL_MOUSE_DOWN` steht im
  Forever-Quelltext (Blizzard nutzt es in der Talentauswahl für
  denselben Zweck). Kennt der Client es nicht, bleibt es bei Enter und
  dem Wechsel in ein anderes Feld.
- Im Spiel ungeprüft; `bedienteile_dry.lua` Abschnitt 9, sieben
  Gegenproben (fünf fallen auf, zwei treffen Zeilen ohne eigene
  Wirkung -- eine davon ist entfernt).

## 0.139.1 -- Die Seite „Klickzauber“ ist kompakt

- Gemeldet mit Bild: „das Click-Casting-Fenster verschwendet viel
  Platz, kann man das nicht kompakter gestalten?“ Acht Belegungen
  füllten das ganze Fenster.
- **Ursache, zwei Dinge:** unter jeder Belegung stand eine eigene Zeile
  mit dem Namen des Zaubers -- demselben, den die Liste darüber schon
  zeigt. Und diese Zeile war im Spiel 44 hoch statt 18: `F.Hinweis`
  nimmt 40 an, solange der Text noch nicht gemessen ist. Zusammen 84 je
  Belegung.
- **Jetzt 32 je Belegung.** Die Zeile darunter steht nur noch, wo sie
  etwas sagt, das die Belegung nicht schon zeigt: eine Warnung, eine
  ungültige Angabe, der Text eines Makros, der Name zu einer getippten
  Kennung, ein Ersatzzauber. Dann einzeilig, 16 hoch.
- Ändert sich eine Belegung, rücken die darunter mit.
- Acht Belegungen brauchen damit rund 260 statt 670 Einheiten.
- Im Spiel ungeprüft; `klickkompakt_dry.lua` misst die Abstände, vier
  Gegenproben.

## 0.140.0 -- Die Sprache wechselt ohne /reload

- Verlangt: „bekommt den Sprachwechsel auch ohne reload hin“.
- **Die Auswahl „Sprache“ auf der Seite „Profile“ wirkt sofort.** Bis
  0.139.1 galt die Sprache bis zum nächsten `/reload`.
- **Wie:** Sana übersetzt beim Zeigen. Jede Schrift und jeder Knopf des
  Fensters merkt sich jetzt seinen deutschen Text; beim Wechsel wird er
  neu gezeigt (`L.Wechseln` in `Kern/Sprache`, `F.SpracheGewechselt`).
  Danach frischt jede gebaute Seite auf und das Fenster stapelt und
  bemisst neu -- ein englischer Text ist anders lang.
- Außerhalb des Fensters ziehen nach: die Statustexte der Unitframes
  („Tot“, „Offline“), die Gruppentitel, die Titelreiter der Fenster, der
  Bufftracker, der Designer und die Griffe des Bearbeitungsmodus.
  Tooltips, Menüs und Meldungen im Chat entstehen ohnehin bei jedem
  Zeigen neu.
- **Nebenbei behoben:** die Griffe des Bearbeitungsmodus („Spieler“,
  „Ziel“, „Gruppe“ …) standen auf einem englischen Client deutsch da.
  Sie werden jetzt übersetzt. Der Name eines eigenen Fensters bleibt,
  wie du ihn vergeben hast.
- Der Hilfetext der Auswahl sagt jetzt „Ein Wechsel gilt sofort“.
- **Geprüft:** `sprache_dry.lua` Abschnitt 9 schreibt jede Schrift und
  jeden Knopf der Welt mit, wechselt deutsch → englisch → zurück und
  verlangt, dass kein übersetzbarer Text in der alten Sprache stehen
  bleibt. Vier Gegenproben; drei fallen auf.
- **Nicht eigens belegt:** das Nachziehen der Statustexte, Gruppentitel
  und des Bufftrackers -- die Prüfwelt hat dafür keine Gruppe und
  keinen Toten. Im Spiel ungeprüft.

## 0.141.0 -- Französisch, Spanisch, Russisch

- Gefragt: „welche Sprachen sollten noch mit rein, und kannst du sie
  muttersprachlich so gestalten, dass sie für einen Native auch wie
  gewohnt klingen?“ -- und dann: „mach das für den ersten Punkt fertig“
  (Französisch, Spanisch, Russisch).
- **Drei neue Sprachen, je 926 Texte und 37 Muster.** Sana folgt dem
  Client: `frFR` französisch, `esES` und `esMX` spanisch (eine
  gemeinsame Tabelle), `ruRU` russisch; alles andere wie bisher
  englisch. Von Hand: Seite „Profile“, Auswahl „Sprache“ -- jede
  Sprache steht dort unter ihrem eigenen Namen (Deutsch, English,
  Français, Español, Русский).
- **Die Spielbegriffe heißen wie im jeweiligen Client.** Nachgeschlagen
  in Blizzards vollständigen Textlisten je Sprache (GlobalStrings,
  rund 24 700 Einträge je Sprache): Ziel, Fokus, Begleiter,
  Schlachtzug, Rollen, Bannarten, Bereitschaft, Bearbeitungsmodus und
  so weiter. Anrede wie im Client: „vous“, „tú“, „вы“; Typografie wie
  im Client (französisch mit geschütztem Leerzeichen vor „:“ und « »,
  russisch ohne „ё“).
- Wo der amtliche Begriff für eine Beschriftung zu lang oder im
  Zusammenhang falsch war, steht eine kürzere, übliche Form: russisch
  „бафф/дебафф“ statt „положительные/отрицательные эффекты“ und „Фокус“
  statt „запомненная цель“; französisch „cadre d’unité“ statt
  „portrait d’unité“ (Portrait ist bei Sana ein eigener Indikator).
- **Was in einer Sprache fehlt, erscheint englisch** und nicht mehr
  deutsch. Ein neuer Text ohne alle drei Übersetzungen lässt den
  Erzeuger (`Werkzeug-sprache.py`) abbrechen.
- **Behoben nebenbei:** einige Wörter kamen bisher aus den Texten des
  Clients statt aus Sanas Tabelle (Ziel, Fokus, Begleiter, Tank,
  Heiler, Schaden, Bereitschaft, Bearbeitungsmodus, Löschen). Im
  französischen Client ist `TARGET` aber das Verb „Cibler“, im
  russischen `FOCUS` die Jägerressource -- und wer die Sprache von Hand
  umstellte, behielt diese Wörter in der Sprache des Clients. Sie
  kommen jetzt nur noch dort vom Client, wo Sana die Sprache nicht
  selbst spricht (etwa Italienisch oder Koreanisch).
- **Geprüft:** ein Prüfskript je Übersetzung (Vollständigkeit,
  Farbcodes, Platzhalter, Zahlen, Befehle, und dass ein Satz, der eine
  Beschriftung zitiert, genau deren Übersetzung trägt);
  `sprache_dry.lua` Abschnitt 10 öffnet auf jedem der drei Clients jede
  Seite, jede Lasche und den Designer und verlangt, dass kein Text in
  der Tabelle fehlt.
- **Nicht geprüft und zu sagen:** kein Muttersprachler hat gegengelesen.
  Ob eine längere Beschriftung im Fenster abgeschnitten wird, ist nur
  im Spiel zu sehen (auffällig länger als Deutsch und Englisch sind 19
  französische, 9 spanische und 3 russische Beschriftungen). Russisch
  braucht eine Schrift mit kyrillischen Zeichen -- die hat der
  russische Client; wer Russisch auf einem anderen Client von Hand
  wählt, sieht je nach Schrift Kästchen.
- Drei neue Dateien (`Sprache/Franzoesisch.lua`, `Spanisch.lua`,
  `Russisch.lua`): der Client muss neu gestartet werden.

## 0.142.0 -- Vererbung lösen und das Geerbte behalten

- Verlangt: „wenn ich Eigenschaften vererbe und die Vererbung auflöse,
  möchte ich die Möglichkeit haben, die vererbten Werte als eigen
  festzulegen -- damit kann ich schnell eine Basiskonfiguration
  einrichten und später einzelne Unitframes bearbeiten, ohne alles
  einstellen zu müssen“.
- Seite „Vererbung“: neben jeder der drei Auswahlen (Eckradius,
  Klickzauber, Template) steht der Knopf **„Als eigen übernehmen“**. Er
  schreibt ab, was das Unitframe gerade erbt, und löst dann die
  Vererbung. Danach sind beide unabhängig -- eine Änderung an der
  Quelle kommt nicht mehr an, und umgekehrt.
- Bei einer Kette (A erbt von B, B von C) wird übernommen, was am Ende
  der Kette steht -- also das, was das Unitframe wirklich zeigt.
- **„eigen“ in der Auswahl bleibt, was es war:** es löst nur, und das
  Unitframe steht wieder auf seinen früheren eigenen Werten. Der Knopf
  ist der zweite Weg; er überschreibt diese früheren Werte. Darum ist
  er ein eigener Schritt und nicht das Verhalten der Auswahl.
- Der Knopf ist gesperrt, solange das Unitframe in dem Bereich nichts
  erbt.
- Die Klickbelegung wird in die bestehende Tabelle hineinkopiert: sie
  ist dieselbe, die im Klickprofil hängt.
- Text und Knopf in allen fünf Sprachen.
- Im Spiel ungeprüft; `uebernehmen_dry.lua` mit sechs Gegenproben.

## 0.143.0 -- Manaampel für Heiler

- Verlangt: „wir brauchen noch eine Tank-Ampel, mit der das Heilermana
  überwacht werden kann: 100-80 % grün, 80-30 % gelb, 30-0 % rot“ --
  und auf Nachfrage: „Role Healer, Mana überwachen, als Indikator“.
- **Neuer Indikator „Manaampel (Heiler)“** im Katalog des Designers
  (`Module/Manaampel.lua`, Quelle „Heilermana“): ein runder Punkt, grün
  ab 80 %, gelb ab 30 %, darunter rot. Er lässt sich wie jeder
  Indikator legen, bemessen und auch als Rand statt als Fläche führen.
- **Nur bei Heilern:** gezeigt wird, wessen Rolle Heiler ist. Tote und
  Abwesende zeigen nichts. Ist die Rolle nicht lesbar, wird gezeigt
  statt versteckt.
- **Das Mana anderer ist im Kampf geheim.** Sana liest den Wert darum
  nicht, sondern lässt den Client eine Farbkurve damit auswerten
  (`UnitPowerPercent` mit `C_CurveUtil.CreateColorCurve`) und reicht
  die Farbe ungelesen weiter -- derselbe Weg wie bei der
  Gesundheitswarnung.
- **Die Grenzen sind fest** (80 und 30), wie verlangt. Die Farben
  folgen der Farbenblind-Palette, wenn sie an ist.
- **Was so nicht geht:** eine einzige Ampel für „den Heiler mit dem
  wenigsten Mana“, ein Ton oder eine Meldung -- dafür müsste das Addon
  den Wert lesen. Es ist eine Ampel je Heiler.
- **Eine bekannte Unschärfe:** ob der Client den Anteil als 0 bis 1 oder
  0 bis 100 liefert, ist nicht messbar; die Kurve deckt beide Bereiche.
  Liefert er 0 bis 100, zeigte die Ampel zwischen 0,3 und 1 Prozent Mana
  gelb oder grün statt rot. Blizzards eigene Kurvenkonstanten sprechen
  für 0 bis 1.
- `/sana mana` druckt, welcher Weg gilt und was die Ampel je Einheit
  zuletzt getan hat.
- Neue Datei: der Client muss neu gestartet werden.
- **Im Spiel zu messen:** ob es im Kampf trägt und ob Forever Rollen
  liefert. `manaampel_dry.lua` mit sieben Gegenproben.

## 0.143.1 -- Die Grenzen der Manaampel sind einstellbar

- Verlangt: „wir sollten die Stufen variabel machen in der Manaampel“.
- Im Designer hat der Indikator „Manaampel (Heiler)“ zwei Regler:
  **„Grün ab (% Mana)“** (2 bis 99, Vorgabe 80) und **„Gelb ab
  (% Mana)“** (1 bis 98, Vorgabe 30). Darunter ist die Ampel rot.
- Die Grenzen stehen am Indikator, nicht am Addon: zwei Ampeln auf
  verschiedenen Templates können verschiedene Grenzen haben.
- Gelb liegt immer unter Grün. Wer die beiden verkehrt stellt, bekommt
  Gelb ein Prozent unter Grün.
- Je Grenzpaar baut Sana eine Farbkurve und merkt sie sich; beim
  Auffrischen entsteht keine neue.
- Wer nichts einstellt, behält 80 und 30.
- Regler und Hilfetexte in allen fünf Sprachen.
- Im Spiel ungeprüft; `manaampel_dry.lua` Abschnitt 9, vier
  Gegenproben.

## 0.144.0 -- Eigene Fenster nach Rollen sortieren

- Verlangt: „für custom windows brauch ich auch die Heiler-Tank-DD-
  Sortieroption“.
- Lasche „Eigene Fenster“: neuer Haken **„Nach Rollen sortieren“** je
  Fenster. Die Mitglieder stehen dann in der Reihenfolge der Rollen,
  wie die Gruppe sie führt (Lasche „Gruppe“, „Reihenfolge“) -- eine
  Reihenfolge für alle Fenster, ein Haken je Fenster.
- Unabhängig vom Haken der Gruppe: ein eigenes Fenster kann sortieren,
  während die Gruppe es nicht tut, und umgekehrt.
- Mit dem Filter „Wer darin steht“ zusammen benutzbar.
- Wie bei der Gruppe: ist die Rolle eines Mitglieds nicht lesbar, bleibt
  die Reihenfolge, wie sie ist; umgeordnet wird nur außerhalb des
  Kampfes. Ein Rollenwechsel ordnet neu.
- Hilfetext und Neuigkeitenzeile in allen fünf Sprachen.
- Im Spiel ungeprüft; `eigen_dry.lua` Abschnitt 16, eine Gegenprobe.

## 0.145.0 -- Boss-Debuffs und Schlachtzugsgruppen für eigene Fenster

- Verlangt: Raid-Debuffs und der Filter nach Schlachtzugsgruppen für
  eigene Fenster.
- **Boss-Debuffs.** Neue Aurenquelle `aurenBoss`, im Katalog des
  Designers als „Boss-Debuffs“ (Symbolgröße 26, unten mittig, höchstens
  zwei). Sie zeigt, was der CLIENT als Boss-Debuff kennzeichnet:
  `candidateFilters.isBossAura = true`
  (Blizzard_CustomAuraContainer.lua:132, geprüft in
  Blizzard_AuraContainerUtil.lua:133) -- dasselbe Feld, nach dem
  Blizzards eigene Schlachtzugsrahmen einen Boss-Debuff groß zeigen
  (AuraUtil.lua:355).
- **Keine Listen je Instanz**, und das ist keine Wahl: auf einem
  Verbündeten weist der Aurenbehälter einen Kennungsfilter für
  Schwächungszauber ab (Kopfkommentar von Module/Auren.lua). Eine
  gepflegte Zauberliste wie in älteren Heileraddons ist in 12.x nicht
  baubar. Dafür gilt der Indikator ohne Pflege in jedem Schlachtzug und
  Dungeon, auf Forever wie auf Midnight.
- Liegt auf einem Rahmen ein eingeschalteter Boss-Indikator, lässt der
  Debuff-Indikator daneben die Boss-Debuffs aus (`isBossAura = false`)
  -- sonst stünde jeder doppelt.
- Nicht `isBossOrRoleAura`: mit `false` verglichen wiese es jede
  gewöhnliche Aura ab, wenn die Rollenfelder nil sind
  (AuraUtil.lua:606).
- **Schlachtzugsgruppen.** Lasche „Eigene Fenster“: neues Feld
  „Schlachtzugsgruppen (leer = alle)“ unter „Wer darin steht“. `1,2`
  zeigt nur die ersten beiden Gruppen; was keine Ziffer 1..8 ist, fällt
  heraus. Gilt nur im Schlachtzug. Ist die Gruppe eines Mitglieds nicht
  lesbar, bleibt es stehen. Mit dem Rollenfilter und der
  Rollensortierung zusammen benutzbar.
- `/sana fenster` nennt die Gruppen je Fenster, `/sana auren` den
  Boss-Filter.
- UNGEMESSEN: ob `isBossAura` auf Forever je gesetzt wird (dort gibt es
  noch keinen Schlachtzug) und ob das Feld für gewöhnliche Debuffs
  `false` und nicht `nil` ist -- wäre es `nil`, zeigte der
  Debuff-Indikator neben einem Boss-Indikator nichts mehr. Messbefehl,
  außerhalb des Kampfes mit einem Debuff auf sich:
  `/run local a=C_UnitAuras.GetAuraDataByIndex("player",1,"HARMFUL") print(a and a.name,a and a.isBossAura)`
- Tests: `sechs_dry.lua` Abschnitt 11, `eigen_dry.lua` Abschnitt 17,
  sechs Gegenproben.

## 0.146.0 -- Zurück-Knopf im Einstellungsfenster

- Verlangt: „ein Zurück-Button auf der Hauptnavigation ... rechts oben
  -- wenn ich bei Erste Schritte etwas auswähle und direkt dort lande,
  wäre es gut, wenn ich wieder zum vorherigen kann“.
- Kopfzeile der Seite, rechts oben: Knopf „<“ mit Hilfetext „Zurück“.
  Er führt zur zuletzt gezeigten Seite UND Lasche.
- Verlauf von zehn Schritten (`F.VERLAUF_MAX`). Ohne Verlauf bleibt der
  Knopf sichtbar und ist gesperrt -- die Kopfzeile springt nicht.
- Gemerkt wird nach jedem Wechsel an den drei Stellen, an denen einer
  geschieht (Seitenwahl, `F.LascheWaehlen`, Klick auf eine Lasche). Ein
  Sprung auf eine Lasche einer anderen Seite (`F.Oeffnen`, so springt
  „Erste Schritte“) ist EIN Schritt. Wer sich nicht bewegt, legt nichts
  ab; Zurück selbst auch nicht.
- Kein „Vorwärts“. Ein Zeichen statt einer Grafik.
- Nicht erfasst: die Auswahl INNERHALB einer Seite (welches Unitframe,
  welcher Indikator im Designer) -- Zurück führt auf die Seite, nicht
  auf die Auswahl darin.
- Im Spiel ungeprüft; neuer Trockenlauf `zurueck_dry.lua`, fünf
  Gegenproben.

## 0.146.1 -- Der Zurück-Knopf nimmt Klicks an

- Gemeldet: „der Zurückknopf reagiert nicht“.
- Ursache: Der Ziehgriff des Fensters ist so hoch wie Titelband UND
  Kopfzeile der Seite und liegt über allem, was die Vorlage mitbringt.
  Der neue Knopf saß in der Kopfzeile auf der Ebene des Fensters, also
  UNTER dem Griff -- ein Klick zog das Fenster, statt den Knopf zu
  treffen. Derselbe Fall wie 0.9.1 beim Schließknopf.
- Behoben: der Knopf liegt auf derselben Ebene wie der Schließknopf
  (Griff + 10).
- Warum der Trockenlauf es nicht sah: er rief das Klickskript direkt.
  `zurueck_dry.lua` prüft jetzt die Ebenen von Zurück- und Schließknopf
  gegen den Griff; Gegenprobe schlägt an.

## 0.147.0 -- Profile wechseln ohne /reload

- Verlangt: „ist es möglich, das Umschalten von Profilen ohne reload zu
  ermöglichen?“
- **Der Wechsel wirkt sofort.** `P.Wechseln` tauscht die Datenbank und
  geht dann die Schritte des Anmeldens: Klickprofil einhängen, Speicher
  laden (damit melden sich die eigenen Fenster an und ab), und danach
  ruft es, wer sich mit `P.BeiWechsel` eingetragen hat. Der Neuaufbau
  steht in `Sana.lua` -- 26 Schritte und einer je Rahmenart, in der Reihenfolge des Anmeldens:
  Vorlagen, Schriften, Lage und Skala der Halter, alle Rahmenmodule, je
  Rahmenart Maße und Indikatoren, die Module, Klickbelegung, Fenster und
  Designer. Jeder Schritt einzeln abgefangen; `S.ProfilSchritte` nennt,
  was lief.
- **Im Kampf** wird nur gemerkt und nach dem Kampf getauscht
  (Kern/Kampf); wer im Kampf zweimal wählt, bekommt den letzten Wunsch.
  Die Seite sagt „sofort“ oder „nach dem Kampf“.
- **Die Griffe** des Bearbeitungsmodus hielten die Tabelle fest, die
  beim Bau in der Datenbank stand -- Ziehen hätte nach einem Wechsel ins
  ALTE Profil geschrieben. `V.Griff` nimmt jetzt eine Funktion, die die
  Tabelle liefert; `V.NeuBinden` fragt neu, `V.AlleStellen` stellt jeden
  Halter auf die Lage des neuen Profils oder auf seinen Anfangspunkt.
- **Was liegen bleibt:** Rahmen und Aurenbehälter lassen sich nicht
  löschen. Was das neue Profil nicht hat (ein eigenes Fenster, ein
  abgeschalteter Rahmen, ein Aurenindikator), wird geleert, versteckt
  oder abgeschaltet und bleibt bis zum nächsten /reload als Hülle.
- **Der Designer** verlässt ein Template, eine Stufe oder einen
  Indikator, den es im neuen Profil nicht gibt (`D.ProfilGewechselt`).
- **Klickprofile ohne eigene Fenster.** `Kl.Rahmen()` lässt die eigenen
  Fenster aus: ihre Belegung hängt laut Entwurf nicht an den
  Klickprofilen, beim Anmelden ergab sich das aus der Reihenfolge, beim
  Wechsel zur Laufzeit nicht. Nebenbei behoben: ein Wechsel des
  KLICKprofils legte einem eigenen Fenster mit gelöster Belegung bisher
  eine leere Tabelle unter.
- **Drei Fehler beim ANMELDEN gefunden und behoben** -- sie trafen, wer
  sich mit einem anderen Profil anmeldet als der Charakter davor. Vier
  Module richten sich bei PLAYER_LOGIN ein, und ihre Hörer laufen, bevor
  Kern/Profil das Profil eingehängt hat: die Ereignisse der Indikatoren,
  der Minimapknopf (Winkel) und die Schriften stammten dann aus dem
  FREMDEN Profil, die Vorlagen blieben ungerichtet. `Sana.lua` zieht
  alle vier nach dem Laden nach.
- `/sana profil <Name>` wechselt jetzt, wie `/sana klickprofil <Name>`.
- Texte: der Hinweis der Profilseite, „Preset geladen ...“, „Eingefügt
  ...“ nennen kein /reload mehr; „sofort“, „nach dem Kampf“, „schon
  aktiv“ sind übersetzt (waren es auch beim Klickprofil nicht). Alle
  fünf Sprachen.
- **Geprüft** mit `profilwechsel_dry.lua`: zwei Welten -- eine wechselt
  zur Laufzeit, eine meldet sich gleich mit dem Zielprofil an -- und
  verglichen wird, was zu sehen ist: die Berichte aller Module, Lage und
  Maße aller benannten Rahmen, je Knopf Maße, Einheit, Attribute und
  alles, was malt (530 Zeilen). Dazu ein leeres Profil, Hin und Zurück,
  ein abgeschalteter Rahmen, der Kampf -- und ein GIFTTEST: die Tabellen
  des alten Profils zählen nach dem Wechsel jeden Zugriff, während
  Ereignisse, Auffrischen, alle Seiten des Fensters und das Ziehen an
  jedem Griff laufen. Null Zugriffe.
- Gegenproben: jeder der Schritte einzeln weggelassen. Fünf fängt der
  Vergleich (Lagen, Skala, eigene Fenster, Minimapknopf, Rahmenarten);
  die übrigen überdecken sich gegenseitig oder ändern nichts, was der
  Vergleich sieht -- sie bleiben als zweite Sicherung.
- UNGEPRÜFT im Spiel. Besonders: ob das Umstellen aller Halter und das
  Neusetzen der Einheiten in einem Zug ohne Meldung des Clients
  durchgeht, und wie lange der Wechsel in einem 40er dauert.

## 0.147.1 -- Der Löschen-Knopf der Profile sagt, was er braucht

- Gemeldet mit Bild: „das Löschen von Profilen scheint nicht zu
  funktionieren“ -- Meldung „Geht nicht: gibt es nicht“.
- Kein Fehler im Löschen: gelöscht wird, was im Feld „Name“ steht (nicht
  das Gewählte -- die Liste zeigt das aktive Profil, und das lässt sich
  nicht löschen). Das Feld war leer. Die Meldung war richtig und keine
  Auskunft.
- Jetzt: ohne Namen nennt der Knopf, was zu tun ist, und zählt die
  löschbaren Profile auf („Zum Löschen den Namen des Profils in das Feld
  „Name“ eintragen. Löschbar: ...“); gibt es keines, sagt er das.
- Die Liste zeigt hinter dem Namen die Zahl der Charaktere. Wer
  „Raid (1)“ abtippt, meint „Raid“ -- der Knopf nimmt es an. Ein Profil,
  das wirklich „Preset (2)“ heißt, bleibt treffbar.
- Beim aktiven Profil steht dabei, was zu tun ist: „erst oben ein
  anderes wählen“.
- Alle fünf Sprachen. Nebenbei: in den französischen Texten seit 0.144
  standen gewöhnliche statt geschützter Leerzeichen vor Doppelpunkt und
  in den Anführungszeichen; vereinheitlicht.
- `profil_dry.lua` Abschnitt 16, zwei Gegenproben.

## 0.148.0 -- Auswahlliste für Löschen und Export von Profilen

- Verlangt: „dann bitte diese Liste auch als Auswahlliste für die
  Auswahl der zu löschenden oder exportierenden Profile“.
- Seite „Profile“, neu gegliedert:
  * „Profil wählen“: die Liste „Aktiv“, das Feld „Name“, darunter
    „Neu“ und „Kopie des aktiven“ (zu zweit).
  * „Löschen, Export und Import“: die neue Liste „Profil für Löschen
    und Export“, darunter „Löschen“, „Exportieren“, „Importieren“ (zu
    dritt), darunter die Kette.
- **Gelöscht und exportiert wird das Gewählte.** Bis dahin löschte der
  Knopf, was im Namensfeld stand, und exportiert wurde immer das aktive
  Profil. Das Namensfeld gehört jetzt nur noch „Neu“ und „Kopie“.
- Die Auswahl WECHSELT NICHTS. Sie steht am Anfang auf dem aktiven
  Profil und fällt dorthin zurück, wenn es das Gewählte nicht mehr gibt
  -- ein zweiter Druck auf „Löschen“ löscht also nicht das nächste.
- Das aktive Profil und „Standard“ bleiben wie bisher; die Meldung sagt
  beim aktiven, was zu tun ist.
- Nach dem Export nennt die Meldung das Profil und erscheint sofort
  (bisher erst beim nächsten Auffrischen der Seite) -- aufgefrischt wird
  nur die Meldungszeile, damit die Kette markiert bleibt.
- Die zwei Auskunftsmeldungen aus 0.147.1 („Zum Löschen den Namen ...“,
  „Es gibt kein Profil ...“) sind damit weg, samt Übersetzungen.
- Alle fünf Sprachen, mit Hilfetext an der neuen Liste.
  `profil_dry.lua` Abschnitte 12 und 16, zwei Gegenproben. Im Spiel
  ungeprüft.

## 0.148.1 -- Größeres Feld für die Export-/Import-Kette

- Verlangt: „den Profilexport/-Import kann doch sicherlich eine größere
  Textbox sein“.
- Das Feld der Kette auf der Seite „Profile“ ist sechs Zeilen hoch statt
  einer. Zu lesen ist eine Kette nicht -- aber man sieht jetzt, DASS
  eine darin steht und wie viel.
- `F.Kette` nimmt dafür einen sechsten Wert „zeilen“. Mit mehr als einer
  Zeile: ein ScrollFrame (er schneidet ab) mit einer mehrzeiligen
  EditBox als Rollkind -- ohne Vorlage, wie alles im Fenster. Das
  Mausrad rollt, geklemmt auf den Rollbereich; der Rollstand folgt dem
  Cursor; ein Klick in die leere Fläche setzt den Cursor ins Feld; ein
  neu gesetzter Text fängt oben an.
- Das Namensfeld bleibt einzeilig. Markieren nach dem Export und beim
  Hineinklicken bleibt, wie es war.
- Ein Zeilenumbruch in der Kette schadet dem Import nicht (P.Einfuegen
  nimmt Leerzeichen und Umbrüche heraus) -- jetzt auch geprüft.
- UNGEMESSEN im Spiel: ob eine Kette ohne Leerzeichen in der
  mehrzeiligen EditBox an der Feldbreite umbricht, und ob Enter dort
  einen Umbruch einfügt statt zu übernehmen. Beides ändert am Kopieren
  und am Import nichts.
- `profil_dry.lua` Abschnitt 17, drei Gegenproben.

## 0.149.0 -- Profil nach Ort, und Fenster ausblenden (experimentell)

- Verlangt: „Wäre es möglich (dadurch dass wir jetzt ja viel on the fly
  umschalten können), Bedingungen zu setzen, dass beim Betreten ein
  bestimmtes Profil geladen wird und ausgewählte Addons ausgeblendet
  werden ...?“ -- und: „beides gern, mit dem Hinweis, dass die
  Rahmenliste experimentell ist“.
- Neue Datei `Kern/Ortsprofil.lua` (in beiden Ladelisten), neue Lasche
  „Nach Ort“ auf der Seite „Profile“, Befehl `/sana ort` (englisch
  `place`; auch `seite`, `neu`).
- **Profil nach Ort.** Sechs Orte -- Offene Welt, Dungeon, Schlachtzug,
  Schlachtfeld, Arena, Szenario -- aus `IsInInstance()` (so liest es
  auch Blizzard, UnitPopupSharedButtonMixins.lua:545). Je Ort ein Profil
  oder „(nicht wechseln)“. Beim Betreten wechselt Kern/Profil dorthin,
  ohne /reload, im Kampf nach dem Kampf.
  * Ohne Regel bleibt, was ist. Wer DURCH eine Regel gewechselt hat und
    an einen Ort ohne Regel geht, bekommt sein voriges Profil zurück --
    auch über zwei Regeln hinweg (Dungeon -> Schlachtzug -> hinaus).
  * Gewechselt wird nur beim ORTSWECHSEL. Wer im Dungeon von Hand ein
    anderes Profil wählt, behält es, bis er hinausgeht.
  * Abschalten lässt geladen, was geladen ist.
  * Ein gelöschtes Profil fällt aus den Regeln.
  * Je Charakter, kontoweit abgelegt (`SanaProfile.orte`): eine Regel,
    die im Profil läge, verschwände mit dem Wechsel, den sie auslöst.
- **Fenster ausblenden -- experimentell**, und so steht es in der
  Überschrift und im Hinweis. Ein Addon kann ein anderes zur Laufzeit
  nicht abschalten (`C_AddOns.DisableAddOn` wirkt erst nach /reload);
  was geht, ist einzelne RAHMEN über ihren globalen Namen zu verstecken.
  * Feld „Rahmennamen“ (durch Komma), Auswahl „In allen Instanzen“ /
    „In Dungeons und Schlachtzügen“ / „Nur in Schlachtzügen“.
  * Beim Verlassen wird wieder gezeigt -- aber nur, was dieses Modul
    versteckt hat und was vorher zu sehen war.
  * Ein Fenster, das sein Addon von selbst wieder zeigt, wird wieder
    versteckt: ein Haken hinter `Show` (hooksecurefunc, ersetzt nichts).
  * Geschützte Rahmen werden im Kampf nicht angefasst, sondern nach dem
    Kampf gestellt.
  * `UIParent`, `WorldFrame` und Sanas eigene Rahmen werden abgewiesen.
    Die Seite nennt, welche Namen sie nicht findet.
- Alle Texte in fünf Sprachen, zehn Hilfetexte, README, Neuigkeiten.
- UNGEMESSEN im Spiel: welche Art `IsInInstance` auf Forever für
  Szenarien und neue Inhalte meldet (eine unbekannte Art in einer
  Instanz löst keine Regel aus -- `/sana ort` druckt den rohen Wert);
  ob `ZONE_CHANGED_NEW_AREA` dort kommt (PLAYER_ENTERING_WORLD genügt
  für Instanzen); und wie sich fremde Fenster wirklich verhalten.
- Neuer Trockenlauf `ortsprofil_dry.lua`, zehn Gegenproben (neun
  schlagen an; die zehnte nahm eine Prüfung heraus, die Kern/Profil
  ohnehin selbst macht).

## 0.150.0 -- Zu wem ein Begleiter gehört

- Verlangt: „Im Namen des Begleiters hätte ich gern noch eine
  Möglichkeit, dass gezeigt wird, zu wem der Begleiter gehört.“
- Zwei neue Textquellen (Module/Zustand.lua), beide im Katalog des
  Designers:
  * **„Name mit Besitzer“** -- „Wolf (Nolaf)“ in einem Text. Als Ersatz
    für den Namenstext gedacht; auf einem Spieler zeigt er einfach den
    Namen.
  * **„Besitzer des Begleiters“** -- nur der Name des Besitzers, frei zu
    legen (etwa klein unter den Namen). Auf einem Spieler leer.
- Der Besitzer steht im Token: `pet` gehört `player`, `partypetN`
  gehört `partyN`, `raidpetN` gehört `raidN` -- dieselbe Zuordnung, mit
  der Rahmen/Gruppenbegleiter die Token baut, nur rückwärts. Der Client
  wird dafür nicht gefragt.
- Namen können geheim sein: verglichen wird nur Lesbares, und
  zusammengesetzt wird von `SetFormattedText("%s (%s)", ...)`, das
  Geheimwerte annimmt -- kein „..“ auf einem Namen.
- Fehlt einer der beiden Namen, steht der Name allein da, keine leere
  Klammer.
- Die Vorgaben ändern sich nicht: wer es will, legt den Eintrag im
  Designer auf das Template „Gruppenbegleiter“ oder „Begleiter“.
- UNGEMESSEN im Spiel: ob `SetFormattedText` mit ZWEI Geheimwerten im
  Kampf durchgeht (mit einem tut es das, so zeigt Sana die Lebenszahl),
  und ob `UNIT_PET` auf Forever kommt (GROUP_ROSTER_UPDATE frischt
  ebenfalls auf).
- Neuer Trockenlauf `besitzer_dry.lua`, vier Gegenproben.

## 0.151.0 -- Fenster am Titelreiter ziehen

- Verlangt: „noch eine Komfortfunktion: Fenster an den Titelleisten
  ziehbar machen“.
- Der Titelreiter (Haken „Titel als Reiter“ bei Tanks, Begleitern und
  eigenen Fenstern) nimmt jetzt die Maus: mit der linken Taste ziehen
  bewegt das Fenster, ohne Bearbeitungsmodus.
- NUR AUSSERHALB DES KAMPFES: der Halter trägt geschützte Knöpfe, ihn im
  Kampf zu bewegen ist ein gesperrter Zug. Im Kampf fängt der Zug nicht
  an, und das Loslassen schreibt nichts.
- Die Lage wird über `V.LageMerken` gemerkt -- dieselbe Stelle, die
  jetzt auch der Griff des Bearbeitungsmodus benutzt, also im geladenen
  Profil und im selben Format.
- Der Reiter liegt außerhalb des Fensters über dessen Ecke und verdeckt
  keinen Knopf.
- NICHT erfasst: die Gruppentitel im Schlachtzug („Gruppe 1“ ...) -- das
  sind Texte im Raster der Gruppe, keine Leisten. Die Gruppe selbst hat
  keinen Reiter.
- Hilfetext und Neuigkeit in fünf Sprachen. `eigen_dry.lua` Abschnitt
  18, drei Gegenproben. Im Spiel ungeprüft.

## 0.152.0 -- Der Rang richtet sich nach der Stufe des Ziels

- Gemeldet: „wir haben gerade gemerkt, dass ein Spieler, der 12 Level
  unter mir ist, meine Verjüngung mit max. Rang nicht annehmen kann,
  weil er zu klein ist“. Der Client weist dann ab (SPELL_FAILED_LOWLEVEL,
  „Stufe des Ziels ist zu niedrig“) und wählt nicht von selbst einen
  kleineren Rang.
- Eine Klickzeile mit „Max. Rang“ bekommt jetzt JE KNOPF den höchsten
  Rang, den die Stufe des Charakters auf diesem Knopf annimmt -- als
  „Name(Rang N)“ im Makrotext, wie bei einem fest gewählten Rang. Passt
  der höchste, bleibt es beim blossen Namen wie bisher.
- Die Ränge kommen aus dem Zauberbuch (jeder Rang steht dort mit eigener
  Kennung und demselben Namen), die Lernstufe aus
  `C_Spell.GetSpellLevelLearned` (SpellDocumentation.lua:416).
- **Die Grenze ist nicht nachzulesen**, sie liegt beim Server. Aus
  Classic bekannt: ein Rang wirkt bis ZEHN Stufen unter seiner
  Lernstufe. `Z.RANG_ABSTAND = 10` steht als eine Zahl da; `/sana rang`
  (englisch `rank`) druckt je Mitglied Stufe und gewählten Rang und zu
  jedem Zauber die Lernstufen. Rechnet Forever anders, ist es eine Zahl.
- **Nur an Knöpfen mit festem Charakter**: Spieler, Begleiter, Gruppe,
  Schlachtzug, eigene Fenster, Tanks. NICHT an Ziel, Ziel des Ziels,
  Fokus, Boss: wer dort steht, wechselt mitten im Kampf, und im Kampf
  lässt sich ein Makrotext nicht umstellen -- ein Rang vom vorigen Ziel
  heilte still zu wenig.
- Nachgezogen wird, wenn ein anderer Charakter auf den Knopf kommt, bei
  einem Aufstieg (UNIT_LEVEL, PLAYER_LEVEL_UP) und bei einem neu
  gelernten Rang (SPELLS_CHANGED) -- im Kampf nach dem Kampf, und nur an
  Knöpfen, an denen sich wirklich etwas ändert.
- Ist die Stufe eines Mitglieds oder die Lernstufe eines Rangs nicht
  lesbar, bleibt es beim höchsten Rang.
- Ein fest gewählter Rang und Zeilen ohne „Max. Rang“ bleiben, wie sie
  sind.
- Abschaltbar: Haken „Rang an die Stufe des Ziels anpassen“ unten auf
  der Seite „Klickzauber“ (neben dem Mausrad), oder `/sana rang aus`.
  Vorgabe an.
- Fünf Sprachen, Hilfetext, Neuigkeit. Neuer Trockenlauf
  `klickrang_dry.lua`, neun Gegenproben (acht schlagen an; die neunte
  nahm einen Auslöser heraus, den ein zweiter mit abdeckt).
- UNGEMESSEN im Spiel: die Grenze von zehn Stufen, ob alle Ränge im
  Zauberbuch von Forever stehen, und ob UnitLevel für Gruppenmitglieder
  immer lesbar ist.

## 0.153.0 -- Reiter für die Gruppe

- Verlangt: „der Reiter für die Gruppe bitte“.
- Lasche „Gruppe“: neuer Haken „Gruppe mit Reiter“ (unter „Gruppe in der
  5er-Gruppe“). Er blendet „Gruppe“ als Reiter über der linken oberen
  Ecke des Gruppenfensters ein; am Reiter lässt sich die Gruppe
  außerhalb des Kampfes ziehen -- wie Tanks, Begleiter und eigene
  Fenster seit 0.151.0.
- Ein eigener Schlüssel `reiter`, nicht `titel`: `titel` heißt an der
  Gruppe seit 0.112.0 die Titelleisten der Schlachtzugsgruppen
  („Gruppe 1“ ...), und die stehen IM Raster. Beides zugleich geht.
- Der Reiter steht nur über einer besetzten Gruppe. Vorgabe aus.
- Fünf Sprachen, Hilfetext, Neuigkeit. `zeigen_dry.lua` Abschnitt 9,
  drei Gegenproben, zwei schlagen an. Im Spiel ungeprüft.

## 0.154.0 -- Aktionsliste; die Sprache steht bei den Einstellungen

- Verlangt: „ist es möglich ein eigenes Log zu führen also wen habe ich
  wann mit was um wieviel geheilt?“, dann: „sollte im Spiel lesbar sein,
  ist aber eher zu Kontrollzwecken gedacht, kennst du das Streaming-Addon
  von Details, sowas in der Art“ und „bitte optional einschaltbar“.
- **Neu: die Aktionsliste** (`Module/Aktionsliste.lua`, in beiden
  Ladelisten). Ein kleines, verschiebbares Fenster schreibt jeden
  eigenen Zauber mit: Uhrzeit, Symbol, Zauber mit Rang, Ziel und Ausgang
  -- läuft, Erfolg, Fehlschlag, Abbruch. Das Neueste steht oben.
- **Aus als Vorgabe.** Eingeschaltet auf „Allgemein“, neue Lasche
  „Aktionsliste“: Haken, Zeilenzahl (3 bis 15), Größe, „Aktionsliste
  leeren“. Oder `/sana aktionen an|aus|leeren|seite` (englisch
  `actions`); ohne Zusatz druckt der Befehl, was die Liste hält. Solange
  die Liste aus ist, ist kein einziges Zauberereignis angemeldet.
- Quelle sind die Zauberereignisse der eigenen Einheit
  (UnitDocumentation.lua): `UNIT_SPELLCAST_SENT` nennt als einziges das
  Ziel und öffnet die Zeile; `SUCCEEDED`, `FAILED`, `FAILED_QUIET` und
  `INTERRUPTED` schließen sie über die castGUID. Der erste Ausgang gilt.
- Nicht in die Liste kommt, was niemand gewirkt hat (`SUCCEEDED` ohne
  `SENT` -- ausgelöste Effekte). Ein `FAILED` ohne `SENT` (kein Mana,
  außer Reichweite) gibt eine Zeile ohne Ziel; derselbe Zauber mehrfach
  zählt in einer Zeile hoch („Fehlschlag x3“).
- **Keine Heilmenge.** Das Kampflog ist für Addons gesperrt (im Spiel
  gemessen: `C_CombatLog.IsCombatLogRestricted()` = true). Zahlen gäbe
  nur der Schadensmesser des Clients (`C_DamageMeter`, verfügbar
  gemessen), und der zählt je Kampf, nicht je Zauber. Was er liefert,
  ist noch nicht gemessen; bis dahin steht keine Zahl da.
- Geheimwerte: alle fünf Ereignisse tragen
  `SecretWhenUnitSpellCastRestricted`. Eine geheime castGUID wird nicht
  verglichen (der Ausgang geht an die jüngste offene Zeile), ein
  geheimer Name oder ein geheimes Ziel wird nur an `SetText`
  durchgereicht, nie verkettet.
- Die Liste hält 50 Einträge und lebt nur im Speicher. Im Profil stehen
  an/aus, Lage, Größe und Zeilenzahl; ein Profilwechsel zieht sie nach.
- **Die Sprachauswahl** steht jetzt auf „Einstellungen“ ganz oben statt
  auf „Profile“. Gefragt: „die Sprachauswahl gehört ja eher in die
  Einstellungen als zu Profile oder?“ -- ja: die Sprache gilt
  kontoweit, nicht je Profil.
- Fünf Sprachen, Hilfetexte, Neuigkeit. Neuer Trockenlauf
  `aktionen_dry.lua`, acht Gegenproben, alle schlagen an.
- UNGEMESSEN im Spiel: ob `SENT` auf Forever das Ziel als Namen nennt,
  ob eine der Angaben für eigene Zauber je geheim ist, und wie viel ein
  abgelehnter Tastendruck an `FAILED` erzeugt.
- NEUE DATEI: der Client muss einmal ganz neu gestartet werden.

## 0.155.0 -- Die Aktionsliste bekommt ein richtiges Fenster

- Verlangt: „das Fenster bitte wertiger gestalten und variabel in der
  Größe mit Spalten und Kopfzeile“ (gemeint: das Fenster der
  Aktionsliste).
- **Aufbau:** Titelleiste mit Akzentstrich in der Klassenfarbe, darunter
  eine Kopfzeile mit den vier Spaltennamen (Zeit, Zauber, Ziel,
  Ausgang), dann die Zeilen im Wechselton; ringsum ein Bildpunkt Rand.
  Die Farben kommen aus `Oberflaeche/Stil` und folgen dem Farbthema --
  dieselben wie im Einstellungsfenster. Keine Texturdatei, nur Flächen
  und Striche.
- **Größe ziehen:** ein Griff rechts unten (drei Striche, färbt sich
  unter der Maus). Die Breite geht von 300 bis 720 und verteilt sich auf
  „Zauber“ und „Ziel“ (58 zu 42); Zeit und Ausgang bleiben fest, weil
  ihr Inhalt es ist. Die Höhe rastet auf ganze Zeilen (3 bis 15) und IST
  die Zeilenzahl -- Griff und Regler „Zeilen der Aktionsliste“ schreiben
  denselben Wert. Beim Ziehen laufen Spalten und Zeilen mit; gemerkt
  wird beim Loslassen.
- Neuer Schlüssel `breite` im Profil (Vorgabe 430).
  `SetResizable`, `SetResizeBounds`, `StartSizing`:
  SimpleFrameAPIDocumentation.lua :1435, :1445, :1557. Das Fenster ist
  ungeschützt, Ziehen geht auch im Kampf.
- Fünf Sprachen („Ausgang“, Hinweistext, Neuigkeit). `aktionen_dry.lua`
  Abschnitt 11: Spalten überlappen bei keiner Breite, Höhe und
  Zeilenzahl gehen in beide Richtungen auf, Ziehen am Griff. Sechs
  Gegenproben, alle schlagen an.
- UNGEPRÜFT im Spiel: das Aussehen selbst.

## 0.155.1 -- Das Preset auf dem heutigen Stand

- Verlangt: „bitte das Preset aktualisieren“.
- `Kern/Preset.lua` ist neu erzeugt (`Werkzeug-preset.lua`) aus den
  gespeicherten Einstellungen des Forever-Clients vom 18.11.2026,
  11:36 Uhr, Profil „Standard“. Ein `/sana preset schreiben` lag nicht
  vor; Quelle ist das aktive Profil. Es ersetzt das Preset vom 13.11.
- Neu darin gegenüber dem alten: eigene Templates für die
  Schlachtzugsgrößen 10 und 25, für Tanks, Begleiter, Boss und ein
  eigenes Fenster („Decurse“); dazu die Einstellungen von
  Gruppenbegleitern, Gruppentanks und Boss.
- Draußen bleibt wie immer, was zum Rechner oder Charakter gehört
  (Skala, Fensterlage, Minimapknopf, Klickbelegung, Zauberwahl der
  Reichweite) -- und die Aktionsliste: sie bleibt für neue Anwender aus.
- Keine Namen von Charakteren in der Datei (durchsucht).

## 0.155.2 -- Riegel-Diagnose (noch keine Behebung)

- Gemeldet: „[ADDON_ACTION_FORBIDDEN] AddOn 'Sana' hat versucht die
  geschützte Funktion 'RunMacroText()' aufzurufen“, fünfmal im Kampf,
  und: „ich konnte nicht mehr heilen, befand mich aber noch
  versehentlich in Katzenform, auch nach Formwechsel ging es nicht
  mehr“.
- **Die Ursache ist nicht gefunden.** Belegt ist:
  - Der Klick kommt aus `SecureUnitButton_OnClick`
    (SecureTemplates.lua:841-885) und scheitert in
    `SECURE_ACTIONS.macro` (:461). Sana wirkt Zauber seit jeher als
    Makrotext; daran ist nichts neu.
  - Im Fehlerspeicher (`!BugGrabber.lua`) stand aus derselben Sekunde
    25-mal „Invalid 'self' frame handle“ aus dem OnEnter von
    `SanaKnopf7` (SecureHandlers.lua:52), und am Knopf
    `_sanaRadWrap=false` -- SecureHandlerWrapScript hat ihn abgelehnt.
  - Alle drei Stellen prüfen den KNOPF: SecureHandlers lehnt Rahmen ab,
    für die `HasAccessConstraints()` oder `HasAnyForbiddenAspects()`
    gilt (SecureHandlers.lua:591-610). Solche Marken setzt der Client
    selbst, etwa der Aurenbehälter
    (Blizzard_CustomAuraContainer.lua:317-324), und sie breiten sich
    auf Kinder und Verankertes aus.
  - Sana setzt keinen globalen Namen, den dieser Weg liest (geprüft:
    SETGLOBAL, `_G[...] =`).
  - Derselbe Fehler mit denselben Zeilen ist im Oktober 2026 für ein
    anderes Addon gemeldet und ungeklärt geblieben.
- **Neu: `/sana riegel`** (englisch `locks`). Fragt jeden Knopf, seine
  Ebenen und seine Eltern nach ausdrücklichem Schutz,
  Zugriffsbeschränkung, verbotenen und geheimen Aspekten -- je Marke
  beim Namen -- und druckt nur Auffälliges, sonst einen Knopf als
  Muster. Dazu Kampf, Gestalt, ob Auren geheim sind und welche
  Addon-Einschränkung aktiv ist.
- **Vorfälle werden festgehalten:** meldet der Client für Sana
  `ADDON_ACTION_FORBIDDEN` oder `ADDON_ACTION_BLOCKED`, hält Sana den
  Stand in diesem Augenblick fest (Rahmen unter der Maus samt Kette),
  die letzten fünf, kontoweit unter `SanaProfile.riegel` -- lesbar auch
  außerhalb des Spiels. Die Diagnose ändert nichts an den Knöpfen.
- Neuer Trockenlauf `riegel_dry.lua`, vier Gegenproben schlagen an.

## 0.156.0 -- Das 3D-Porträt wird bei Tod schwarzweiß

- Verlangt: „kann man den Indikator Portrait 3D auch auf schwarz weiss
  umfärben wenn der Charakter tot ist, deaktivierbar in den
  Indikatoreinstellungen“.
- Im Designer zeigt ein 3D-Porträt jetzt die Reihe „Portrait“ mit
  **„Grau wenn tot“** und **„Grau wenn offline“** -- dieselbe Reihe und
  dieselben zwei Felder wie beim flachen Porträt (`D.MitGrau`); Form,
  Rundung und Zoom bleiben dem flachen Bild. Ein NEU angelegtes 3D-Porträt hat
  „Grau wenn tot“ an. Bei einem VORHANDENEN steht der Wert schon als
  „aus“ im Profil; dort den Haken einmal setzen.
- Gefärbt wird mit `Model:SetDesaturation(strength)`
  (SimpleModelAPIDocumentation.lua:487-495). Sie trägt
  `SecretArguments = "AllowedWhenUntainted"`, nimmt von einem Addon
  also keinen Geheimwert; hinein geht nur 0 oder 1. Ob tot oder
  offline, beantwortet `Module/Portrait.Grau` -- dieselbe Frage wie
  beim flachen Bild, jetzt als eigene Funktion; ein unlesbarer Wert
  heißt „nein“, das Bild bleibt farbig.
- Wann: die Portraitereignisse feuern beim Sterben nicht verlässlich.
  Modelle mit gesetztem Haken hören darum auf `UNIT_HEALTH`,
  `UNIT_FLAGS` und `UNIT_CONNECTION`; die stellen nur die Farbe, das
  Modell wird nicht neu geladen. Angemeldet werden sie erst mit dem
  ersten Haken -- wer ihn nicht setzt, zahlt nichts.
- `/sana portrait` nennt, wie viele Modelle den Haken tragen und wie
  viele gerade grau sind.
- `IstPortrait3D` und `MitGrau` hängen am Modul statt als lokale Namen: der Designer
  steht an Luas Grenze von 200 lokalen Namen je Hauptblock.
- `portrait3d_dry.lua` Abschnitt 9, acht Gegenproben; sieben schlagen
  an. Die achte (Prüfung, ob der Client die Methode hat) ist doppelt
  gesichert -- der Aufruf läuft ohnehin durch `W.Gelingt`.
- UNGEMESSEN im Spiel: wie ein entsättigtes Modell aussieht, und ob
  der Client die Entsättigung beim Neuladen behält (darum setzt jedes
  Füllen sie hart). Nebenbefund: das FLACHE Porträt hört nur auf
  Portraitereignisse und wird beim Sterben womöglich erst verspätet
  grau -- nicht geändert, nicht gemessen.

## 0.157.0 -- Der Bufftracker wählt den Rang nach der Stufe des Ziels

- Gefragt: „benutzt der Bufftracker immer max Rang und können wir dort
  ebenfalls die Downgrade-Automatik für niedriglevelige Ziele wie bei
  den Druiden-HoTs einbauen“.
- Ja, bisher immer den höchsten: der Knopf trug den blossen Buffnamen,
  und `CastSpellByName(name, unit)` (SECURE_ACTIONS.spell,
  SecureTemplates.lua:396-405) nimmt damit den höchsten Rang.
- Jetzt fragt der Knopf dieselbe Rangwahl wie die Klickzauber --
  `Z.RangFuerName(name, einheit)`, aus `Z.RangFuer` herausgelöst, weil
  der Bufftracker seine Buffs nach dem Namen führt -- für den
  Charakter, auf den er gerade zeigt, und trägt „Name(Rang N)“, wenn
  der höchste Rang für diesen zu hoch ist (Lernstufe des Rangs höchstens
  zehn über der Stufe des Ziels, wie seit 0.152.0).
- **Ein Schalter für beide:** „Rang an die Stufe des Ziels anpassen“
  auf der Klickseite. Kein neuer Haken.
- Stufenaufstieg, neu gelernte Ränge und Gruppenwechsel stossen den
  Bufftracker mit an; gestellt wird wie immer nur außerhalb des Kampfes.
  `/sana bufftracker` nennt je Zeile, was der Knopf wirkt.
- GRENZE: gewählt wird für den EINEN Charakter am Knopf. Eine
  Gruppenfassung („Gabe der Wildnis“) trifft alle; wer niedriger ist als
  der Angezielte, bekommt sie dann womöglich nicht und bleibt in der
  Liste, bis der Knopf auf ihn zeigt.
- `klickrang_dry.lua` Abschnitt 9, `bufftracker_dry.lua` Abschnitt 12;
  fünf Gegenproben, alle schlagen an.
- UNGEMESSEN im Spiel: ob der Client „Name(Rang N)“ in
  `CastSpellByName` auf Forever so annimmt wie im Makrotext, und die
  Zehn-Stufen-Grenze selbst (`/sana rang`).

## 0.157.1 -- Bei Tod stehen Leben und Ressource auf 0

- Verlangt: „bei Tod sollte Gesundheitstext, -balken sowie
  Ressourcenbalken und -text auf 0 gesetzt werden“.
- Der Client tut das nicht von selbst: ein Geist hat 1 Leben, und die
  Ressource eines Toten bleibt stehen, wo sie war.
- Neu `W.Tot(charakter)` (Kern/Werte.lua) über `UnitIsDeadOrGhost`
  (UnitDocumentation.lua:1931). Lebensbalken, Ressourcenbalken und die
  Zahlentexte „leben“ und „kraft“ fragen diese EINE Stelle; ist der
  Charakter tot oder Geist, geht 0 an Balken und Text. Ein unlesbarer
  Wert heißt „nicht tot“ -- dann steht der Wert des Clients da.
- Beim Sterben kommt für die Ressource kein eigenes Ereignis. Der
  Lebenslauscher merkt sich darum je Charakter, ob er tot war, und
  stellt beim WECHSEL Ressourcenbalken und Ressourcentext neu -- nicht
  bei jedem Lebensereignis.
- Nicht betroffen: die Klassenleiste des eigenen Charakters (Punkte,
  Runen), die Heilvorschau, Manaampel und Warnung (die blenden bei Tod
  schon aus).
- Neuer Trockenlauf `tot_dry.lua`, sieben Gegenproben.
- UNGEMESSEN im Spiel.

## 0.157.2 -- Luft über „Was wird gezeigt“

- Gemeldet mit Bild: „die Überschrift ‚Was wird gezeigt‘ liegt sehr nah
  an der oben im Fenster, kann man das ein wenig nach unten verlegen“.
- Die rechte Spalte des Designers begann bündig an der Oberkante ihres
  Fachs. Jetzt liegen 8 Bildpunkte darüber (`D.OBEN_LUFT`); alles
  darunter rückt um dasselbe Maß, die Abstände untereinander bleiben.
  Die gemeldete Höhe ans Rollfach wächst mit.
- `designer_dry.lua` und `guss_dry.lua` nachgezogen.

## 0.158.0 -- Raster über das ganze Templatefenster, wahlweise dunkel

- Verlangt: „das Gitter im Template bitte so ändern, dass es auch
  außerhalb des Unitframes vorhanden ist, also im gesamten
  Templatefenster, und wir brauchen eine alternative Farbe zu Weiß, da
  das Gitter bei hellen Klassenfarben nicht mehr zu erkennen ist“.
- **Über den ganzen Kasten:** die Linien zählen weiter von der oberen
  linken Ecke des Unitframes -- dorthin rastet ein Indikator ein --,
  laufen jetzt aber in beide Richtungen bis an den Rand des Kastens:
  der feste Rand von 6 plus der Freiraum, den die Vorschau für
  hinausragende Indikatoren lässt (`D.Ra.Rand`). Auch auf den Kanten
  des Unitframes selbst steht nun eine Linie.
- **„Raster dunkel“:** neuer Werkzeughaken unter „Einrasten“. Zeichnet
  das Raster schwarz und kräftiger (0,55 statt 0,22 Deckkraft). Wie
  Raster und Lupe ein Werkzeug: gespeichert im Designer-Teil des
  Profils, nicht in der Vorlage, und auf geerbten Vorlagen stellbar.
  Die Werkzeugreihe wird dadurch nicht höher.
- Hinweis: außerhalb des Unitframes ist der Kasten dunkel hinterlegt;
  dort ist das dunkle Raster schwächer zu sehen als das helle.
- Fünf Sprachen, Hilfetext, Neuigkeit. `raster_dry.lua` Abschnitt 2
  neu (Zählung mit und ohne Freiraum, Reichweite der Linien, jedes
  Vielfache genau einmal, hell/dunkel), fünf Gegenproben schlagen an.
- UNGEMESSEN im Spiel: das Aussehen.

## 0.158.1 -- Kein Text mehr hinter „Raster dunkel“

- Gemeldet mit Bild: hinter dem neuen Haken „Raster dunkel“ schimmert
  der Text „Werkzeuge zum Anordnen“.
- Mein Fehler aus 0.158.0: das leise Wort im Werkzeugkasten stand unten
  im dritten Fach -- genau dort habe ich den Haken hingesetzt. Der
  Trockenlauf prüft Maße und Fächer, aber nicht, ob eine Beschriftung
  unter einem Bedienelement liegt.
- Das Wort ist entfernt, samt seiner Übersetzungen: die Reihe hat
  keinen freien Platz mehr dafür, der Kasten gruppiert auch ohne Wort,
  und jedes Werkzeug trägt seine eigene Beschriftung.

## 0.159.0 -- Die Bosse haben ihre eigene Vorschau, mit Reiter

- Gemeldet mit Bild: „die Gruppenvorschau zeigt jetzt auch den Zielframe
  an als Gruppe, das ist falsch“. Das waren die fünf Bossplätze: sie
  sehen aus wie das Ziel (ihr Template erbt von ihm), standen seit
  0.137.0 mit in der Gruppenvorschau und trugen als einzige keinen
  Reiter.
- Entschieden: „Variante 2 ist mir lieber, aber wenn der Frame in die
  Vorschau aktiviert, dann mit Reiter.“
- **Die Gruppenvorschau zeigt die Bosse nicht mehr.**
- **Eigene Vorschau:** Haken „Vorschau der Bosse“ auf „Unitframes“,
  Lasche „Bosse“ (gesperrt, solange „Bosse zeigen“ aus ist), oder
  `/sana boss vorschau` (englisch `preview`). Sie zeigt alle fünf
  Plätze mit dem eigenen Charakter zum Einrichten und Verschieben.
- **Mit Reiter „Bosse“** über dem Stapel -- nur in der Vorschau; im
  Ernstfall brauchen Bosse keinen Titel. Am Reiter lässt sich der
  Stapel ziehen wie die anderen Fenster.
- Nicht gespeichert, wie jede Vorschau. Mit Kampfbeginn endet sie
  sofort (`PLAYER_REGEN_DISABLED` kommt vor der Sperre) und kommt
  danach nicht von selbst zurück.
- Fünf Sprachen, Hilfetext, Hinweistext der Lasche, Neuigkeit.
  `boss_dry.lua` Abschnitt 8 neu, vier Gegenproben schlagen an.
- UNGEMESSEN im Spiel.

## 0.159.1 -- Das 3D-Porträt blendet außer Reichweite mit ab

- Gemeldet: „wenn ein Ziel außerhalb von meiner Reichweite ist, greift
  der Reichweitencheck; mir ist aufgefallen, dass das 3D-Portrait nicht
  an Deckkraft verliert, das wirkt dann etwas unstimmig“.
- Ein 3D-Modell erbt die Deckkraft seines Elternrahmens nicht; es hat
  eine eigene: `SetModelAlpha` / `GetModelAlpha`
  (SimpleModelAPIDocumentation.lua:585, :193).
- `Kern/Deckkraft` ruft jetzt bei jedem Stellen angemeldete Hörer
  (`D.BeiFahren`); `Module/Portrait3D` stellt damit die Modelle DIESES
  Knopfes auf denselben Wert -- Reichweite und Grunddeckkraft zusammen,
  und im selben Takt wie die Blende des Knopfes (ein OnUpdate, der sich
  am Ende selbst abmeldet). Ein frisch gefülltes Modell übernimmt
  sofort den Stand seines Knopfes; zurück in den Vorrat geht es voll
  deckend.
- `SetModelAlpha` trägt `SecretArguments = "AllowedWhenUntainted"`:
  hinein geht nur die Zahl, die Sana selbst gerechnet hat.
- `portrait3d_dry.lua` Abschnitt 10, sieben Gegenproben; sechs schlagen
  an, die siebte (fehlende Methode) ist durch `W.Gelingt` doppelt
  gesichert.
- UNGEMESSEN im Spiel: ob `SetModelAlpha` auf Forever sichtbar wirkt.

## 0.160.0 -- Ausnahmen von „Nur eigene“ gelten je Charakter

- Gemeldet mit Bild: bei den Dauerbuffs ist „Nur eigene“ gewählt, auf
  dem Priester steht trotzdem „Mal der Wildnis“ -- „eigene Buffs müssen
  sich immer auf den aktuellen Charakter beziehen“.
- Gefunden in den gespeicherten Daten: am Indikator stand in „Buff auch
  von anderen zeigen“ der Eintrag „Mal der Wildnis“. Die Liste steht im
  Template, also im Profil, und galt für jeden Charakter, der es nutzt.
  Der Filter „Nur eigene“ (HELPFUL|PLAYER) selbst war richtig.
- Entschieden, drei Stufen:
  1. „Nur eigene“: was der Charakter selbst gewirkt hat.
  2. „Buff auch von anderen zeigen“ ist die Erweiterung: Buffs, die der
     Charakter ZAUBERN KANN, müssen nicht von ihm stammen.
  3. „Nur eigene“ aus: alle Buffs, von jedem.
- **Umsetzung:** eine Ausnahme wirkt nur noch, wenn ihr Name im
  Zauberbuch des aktuellen Charakters steht (`M.EigeneNamen`, dieselbe
  Frage wie „Nur Zauber meiner Klasse“). Sonst RUHT sie: sie bleibt
  gespeichert -- der andere Charakter braucht sie -- und wirkt hier
  nicht. Ist das Buch nicht zu lesen, wird nicht gefiltert.
- Ändert sich das Zauberbuch (`SPELLS_CHANGED`), werden die Ausnahmen
  neu gerechnet -- aber nur, wenn sich die Namen wirklich geändert
  haben; das Ereignis kommt beim Anmelden mehrfach.
- **Das mitgelieferte Preset trägt keine Bufflisten mehr.** Mein Fehler
  aus 0.155.1: es enthielt „Mal der Wildnis“ und „Dornen“ als Ausnahmen
  in sechs Templates und „Lagervorteile“ als ausgeblendeten Buff -- die
  Listen eines Druiden für jeden, der das Preset lädt. In
  `Kern/Preset.lua` geleert; `Werkzeug-preset.lua` leert `auchFremde`
  und `ausNamen` künftig beim Erzeugen. Wer das Preset schon geladen
  hat, behält die Einträge im eigenen Profil; mit der neuen Regel ruhen
  sie bei Charakteren, die den Buff nicht wirken können.
- Der Tooltip von „Buff auch von anderen zeigen“ sagt das jetzt: Buffs,
  die der Charakter wirken kann, auch wenn sie nicht von ihm stammen.
- Hilfetext in fünf Sprachen, Neuigkeit. `buffsuche_dry.lua` Abschnitt
  9, Gegenproben schlagen an.
- UNGEMESSEN im Spiel.

## 0.161.0 -- „Übernommen“ als Farbmarke, „Totgestellt“ im Statustext

- Verlangt, nach dem Abgleich der Einheiten-Funktionen des Clients mit
  Sana: „dann bitte die beiden hohen Eigenschaften, am besten sollten
  übernommene Spieler mit einer Farbe wie bei den Dispels markiert
  werden, evtl. LILA, bitte den ‚übernommen‘-Indikator so gestalten,
  dass eine eigene Farbwahl möglich ist; Totstellen könnte doch auch in
  den Statustext-Indikator?“
- **Neue Quelle „Übernommen“** (`Module/Zustand.lua`) für Kasten,
  Rahmen und Text. Im Katalog: „Übernommen (Rand)“ und „Übernommen
  (Fläche)“, beide lila. Die Farbe ist die des Indikators und im
  Designer frei wählbar wie bei jedem Kasten. Anlegen je Template über
  „Anlegen: aus Katalog“ -- vorhandene Templates bekommen sie nicht von
  selbst.
- `UnitIsCharmed` (UnitDocumentation.lua:1839) trägt
  `SecretWhenUnitPossessionRestricted`: die Antwort kann geheim sein.
  Darum derselbe Weg wie bei „Mein Ziel“: `SetAlphaFromBoolean`, die
  Maschine entscheidet, Lua liest den Wert nie. Ereignisse:
  `UNIT_FACTION`, `UNIT_FLAGS`, `GROUP_ROSTER_UPDATE`.
- **„Totgestellt“ im Statustext** (`UnitIsFeignDeath`, :1962): steht
  vor „Tot“ und ist kein schwerer Zustand -- der Jäger lebt und ist
  heilbar. Der erste der leichten Zustände.
- **Ein Totgestellter behält seine Werte:** `W.Tot` fragt
  `W.Totgestellt` zuerst. Sonst hätte 0.157.1 (bei Tod alles auf 0)
  einen Jäger im Totstellen womöglich leer gezeigt -- ob der Client ihn
  als tot meldet, ist nicht gemessen.
- Berichtigung zu meiner Liste: die eingehende Beschwörung ist seit
  0.88.0 drin (Quelle „Beschwörung“, Statuswort); sie stand zu Unrecht
  unter „fehlt“.
- Fünf Sprachen, Neuigkeit. Neuer Trockenlauf `uebernommen_dry.lua`,
  sechs Gegenproben schlagen an.
- UNGEMESSEN im Spiel: ob `UnitIsCharmed` auf Forever für
  Gruppenmitglieder antwortet und ob die drei Ereignisse beim
  Übernehmen feuern; ob `UnitIsFeignDeath` für Gruppenmitglieder gilt.

## 0.162.0 -- Die Bedrohung in Prozent

- Verlangt, nach der Auskunft zum Stand der Bedrohungsanzeige: „dann
  jetzt die Prozentanzeige auch bereitstellen“.
- **Neue Textquelle „Bedrohung in Prozent“** (`Module/Aggro.lua`), im
  Katalog als „Bedrohung (Prozent)“. Zeigt `scaledPercentage` aus
  `UnitDetailedThreatSituation(unit, mob)` (UnitDocumentation.lua:1086)
  -- 100 % heißt: zieht die Aufmerksamkeit des Gegners.
- **Gegen wen:** an einem freundlichen Unitframe (Gruppe, Schlachtzug,
  Tanks) die Bedrohung dieses Charakters bei DEINEM ZIEL; an einem
  angreifbaren (Ziel, Fokus, Boss) DEINE Bedrohung bei diesem Gegner.
  Ohne Ziel oder ohne Bedrohung bleibt der Text leer.
- Die Zahl kann geheim sein (`SecretWhenUnitThreatValuesRestricted`).
  Sie wird darum nie gerechnet oder verglichen, sondern geht ungelesen
  in `SetFormattedText("%.0f%%")`; gerundet wird in der Maschine.
- Aufgefrischt bei `UNIT_THREAT_SITUATION_UPDATE`,
  `UNIT_THREAT_LIST_UPDATE` und `PLAYER_TARGET_CHANGED`, immer an ALLEN
  Unitframes: das Listen-Ereignis trägt den Token des Gegners, die Zahl
  ändert sich aber an jedem, der bei ihm auf der Liste steht.
- Farbe, Schrift, Lage wie bei jedem Text im Designer. Anlegen je
  Template über „Anlegen: aus Katalog“.
- Fünf Sprachen, Neuigkeit. Neuer Trockenlauf `aggroprozent_dry.lua`,
  fünf Gegenproben; vier schlagen an, die fünfte (eigene nil-Prüfung)
  nicht -- die Prüfung war überflüssig und ist entfernt.
- UNGEMESSEN im Spiel: ob die Zahl auf Forever im Kampf lesbar oder
  geheim kommt und ob `SetFormattedText` einen geheimen Wert mit
  „%.0f“ annimmt (belegt ist es für „%s“).

## 0.163.0 -- Bufftracker: „Nur ich selbst“

Gefragt: „beachtet der Bufftracker auch Buffs, die man sich nur selber
geben kann, wie zum Beispiel Inneres Feuer beim Priester“.

Bisher nicht: geprüft wurde jedes Mitglied, und in der Gruppe standen
bei einem solchen Buff alle anderen dauerhaft als „fehlt“ in der Liste.

- **Neu je Buff: „Nur ich selbst“**, in der Liste „Rolle oder Klasse
  an/aus“ gleich nach „Alle“. Ist es gesetzt, prüft der Bufftracker
  diesen Buff nur am eigenen Charakter, und der Knopf zielt auf ihn.
- Rollen und Klassen gelten zusätzlich weiter.
- `/sana bufftracker` nennt die Buffs, für die es gesetzt ist.

**Von Hand, nicht erkannt.** Der Client hat `C_Spell.IsSelfBuff`, aber
was es auf diesem Client für Inneres Feuer sagt, ist nicht gemessen.

`/reload` genügt.

## 0.164.0 -- Klickzauber: „Stopp“ je Belegung

Verlangt: „können wir bei Klickzauber noch eine Stopcasting-Option
einfügen als Checkbox, zum Beispiel wenn man schießt, dass damit
abgebrochen wird“.

- **Neuer Haken „Stopp“ je Belegung**, in einer eigenen Spalte neben
  „Max. Rang“. Mit Haken steht `/stopcasting` als erste Zeile im
  Makrotext der Belegung, vor dem `/cast`.
- **Je Belegung und nicht für alle:** `/stopcasting` bricht auch einen
  eigenen laufenden Zauber ab. Auf einer langen Heilung, die man
  zweimal klickt, will das niemand.
- Nur für die Art „Zauber“; ein eigener Makrotext bleibt, wie er ist.
- `/sana klick` nennt die Belegungen „(mit /stopcasting)“.
- Die Belegungszeile hat jetzt sieben Spalten statt sechs.

**Nicht gemessen:** ob `/stopcasting` auf diesem Client das Schießen
mit dem Zauberstab abbricht. Den Befehl selbst führt der Client
(Blizzard_ChatFrameBase/Shared/SlashCommands.lua:390).

`/reload` genügt.

## 0.165.0 -- Schnellschalter am Minimapknopf

Verlangt: „wir benötigen noch ein paar Schnelltasten, die man ohne die
Oberfläche von Sana erreicht, zuerst der Button für Gruppenziele“ --
gewählt: am Minimapknopf, „es soll noch was dazu kommen“; und: „das
Aktionsfenster auch gleich mit einbinden als Schnellknopf“.

- **Rechtsklick auf den Minimapknopf öffnet ein Menü** mit Haken:
  „Unitframes verschieben“, „Ziel des Mitglieds“, „Aktionsliste“.
  Ein zweiter Rechtsklick schließt es.
- **„Verschieben“ ist umgezogen:** bis 0.164.0 schaltete der
  Rechtsklick selbst das Verschieben um, jetzt ist es der erste
  Eintrag des Menüs.
- **Im Kampf** wird „Ziel des Mitglieds“ gemerkt und nach dem Kampf
  wirksam; der Chat sagt es.
- Die Schalter stehen in EINER Liste (`M.SCHALTER` in
  Oberflaeche/Minimapknopf.lua); ein weiterer ist ein Eintrag dort.
- Der Hinweis am Knopf nennt „Rechts: Schnellschalter“.

Das Menü ist Blizzards Kontextmenü (`MenuUtil.CreateContextMenu`), wie
bei den Auswahllisten des Einstellungsfensters. Fehlt es, bleibt der
Rechtsklick beim alten Umschalten.

`/reload` genügt.

## 0.165.1 -- Schnellschalter: das Tankfenster

Verlangt: „Tankfenster auch auf die Schnellknopfliste“.

- Vierter Eintrag im Menü am Minimapknopf: **„Tankfenster“**. Es ist
  derselbe Schalter wie „Tanks in eigenem Fenster zeigen“; für welche
  Gruppenart das Fenster gilt, bleibt auf der Seite.

`/reload` genügt.

## 0.166.0 -- Aurenindikatoren: Füllrichtung und Umbruch

Gemeldet mit Bild: „bei den Dauerbuffs kann ich die Größe der Box nicht
verändern, und ich hätte gern, dass, wenn mehrere Reihen/Spalten
aufgehen, von rechts nach links gefüllt wird und nicht wie jetzt von
links nach rechts“.

Bisher brach eine Reihe (senkrecht: eine Spalte) immer am Rand des
Unitframes um, und die nächste ging immer rechts bzw. unten auf.

- **„Umbruch nach (0 = Rand)“**: nach so vielen Symbolen beginnt die
  nächste Reihe oder Spalte. 0 ist das bisherige Verhalten.
- **„Füllrichtung“**: nach rechts unten (wie bisher), links unten,
  rechts oben, links oben. Sie gilt für die Symbole in der Reihe UND
  dafür, wohin neue Reihen oder Spalten aufgehen.
- **Das erste Symbol bleibt, wo es stand.** Der Behälter hängt dann
  mit der Ecke am Unitframe, von der aus er wächst; „Punkt“ und
  Versatz bleiben, was sie sind.
- **Die Vorschau im Designer** zeigt mit „Umbruch nach“ eine volle
  Reihe und ein Kästchen der nächsten -- so sieht man, wohin sie
  aufgeht. Bei einer anderen Richtung als rechts unten liegt der
  Griff auf dem ersten Symbol.
- Beides auf der Lasche „Anzeige“, bei Buffs, Debuffs, Dauerbuffs,
  Boss-Debuffs und Cooldowns; nicht beim einzelnen Platz der bannbaren
  Debuffs.

Der Client legt selbst aus: `SetFlowLayoutGrowthDirection`,
`SetFlowLayoutAnchorPoint`, `SetFlowLayoutMaximumLineSize`
(Blizzard_AuraContainerFlowLayout.lua). Fehlen die Richtungen, bleibt
es beim Bisherigen.

`/reload` genügt.

## 0.167.0 -- Designer: „Aussehen je Zauber“ als Ablauf

Gemeldet mit Bild: unter „Einstellen für“ stand nur „Übrige Buffs“ --
das Hinzufügen lag zwei Zeilen tiefer in einer zweiten Liste. Verlangt:
„das sollten wir überarbeiten und eine Art Workflow abbilden, der das
Ganze nachvollziehbar macht“.

Die Funktion gibt es seit 0.116.0; neu ist nur, wie man hinkommt.

- **Eigener Abschnitt „Aussehen je Zauber“**, von oben nach unten:
  - **1  Zauber wählen** -- EINE Liste: „Übrige Buffs“, darunter
    „Eingerichtet“ und „Neu einrichten“. Ein Zauber unter „Neu
    einrichten“ wird beim Wählen aufgenommen und ist sofort gewählt.
    Suche und „Nur Zauber meiner Klasse“ stehen direkt daneben.
  - **2  Aussehen für: <Zauber>** -- die Überschrift nennt, wofür
    Darstellung und Farbe gelten. Daneben „Diesen Zauber entfernen“
    (nur, wenn ein Zauber gewählt ist).
  - **Der Stand** -- eine Zeile nennt alle eingerichteten Zauber mit
    ihrem Farbfeld.
- Weg sind „Einstellen für“ und die zwei Listen „Eigenen Zauber
  hinzufügen“ / „entfernen“.
- Gilt wie bisher für Buff- und Dauerbuff-Indikatoren. Gespeicherte
  Einstellungen bleiben gültig.
- „Erste Schritte“ und die Hilfetexte nennen den neuen Weg.

**Nicht für Debuffs, und das liegt am Client:** der Aurenbehälter
verweigert eine Einschlussliste nach Zauberkennung für
Schwächungszauber auf Verbündeten (Blizzard_AuraContainerUtil.lua,
DoesAuraPassCandidateFilters; siehe den Kopf von Module/Auren.lua).
Ein Debuff-Indikator kann also nicht „diesen einen Debuff in dieser
Farbe“ zeigen.

`/reload` genügt.

## 0.167.1 -- Ziehen im Kampf, und die Diagnose sieht den verweigerten Zugriff

Beides aus dem Fehlerspeicher und der eigenen Aufzeichnung.

- **Behoben: Verschieben im Kampf.** Aufgezeichnet:
  `ADDON_ACTION_BLOCKED SanaGruppentanks:StartMoving()`, kampf=true.
  Der blaue Griff im Verschieben-Modus fragte nicht nach dem Kampf
  (der Titelreiter schon). Jetzt eine Stelle für beide
  (`V.ZiehenFrei`); im Kampf geschieht nichts, und der Chat sagt
  einmal, warum.
- **Diagnose: der Puls.** Am 21.11. wieder 45-mal „Invalid 'self'
  frame handle“ aus dem OnEnter eines Gruppenknopfes -- der Client gab
  dem Knopf keinen sicheren Zugriff. Die Diagnose schrieb bisher nur
  bei den Verboten-Meldungen des Clients mit und hatte von diesem Fall
  nichts. Jetzt zählt das `_onenter` jedes Knopfes mit
  (Attribut `sanaherz`), und zweimal je Sekunde prüft Sana am Knopf
  unter der Maus, ob der Zähler weiterging. Blieb er stehen, wird der
  Stand festgehalten: Kampf, Einschränkungen, die Marken des Knopfes,
  seiner Ebenen, Eltern und Anker. Zu lesen mit `/sana riegel` und in
  `SanaProfile.riegel`.

Die URSACHE des verweigerten Zugriffs ist weiter unbekannt; die
Diagnose misst, sie behebt nichts.

`/reload` genügt.

## 0.167.2 -- Klickzauber: der Haken für den Rang steht oben

Gemeldet mit Bild: „die Checkbox für die automatische Ranganpassung ist
etwas unglücklich platziert“.

- „Rang an die Stufe des Ziels anpassen“ stand ganz unten rechts neben
  dem Regler für das Mausrad. Jetzt in der Zeile der Überschrift
  „Belegung“, bündig über den Haken der Zeilen -- bei der Spalte
  „Max. Rang“, zu der er gehört.
- Der Regler für das Mausrad steht unten allein.

`/reload` genügt.

## 0.168.0 -- Eigene Schriftfarbe je Klasse

Verlangt: „wir hatten [im Vorgänger] eine klassenbezogene Schriftfarbe, da
heller Namenstext bei einem Priester, wo der Lebensbalken in
Klassenfarbe ist, ungünstig ist -- das bitte in unseren Indikator für
den Namen einbauen“.

- **Neu am Namenstext** (und an jedem anderen einfachen
  Textindikator): **„Schriftfarbe je Klasse“**. Links die Klasse
  wählen, rechts ihre Farbe. Eine Klasse mit eigener Farbe trägt ihr
  Farbfeld in der Liste; darunter „Eigene Farbe dieser Klasse
  entfernen“.
- **Sie hat Vorrang** vor der Farbe des Indikators, vor „Klassenfarbe“
  und vor „Reaktionsfarbe“.
- **Nur für Spieler.** Ein NPC hat zwar eine Klasse, aber die sagt
  nichts; sein Name wird nicht umgefärbt.
- Am Anfang ist die eigene Klasse gewählt.
- Gespeichert je Template im Feld `klassenFarben`
  („PRIEST=0.10,0.10,0.10;…“).

Nicht an Textindikatoren mit eigenem Modul (Statustext,
Gesundheitstext mit Schwellenfarben): die färben selbst.

`/reload` genügt.

## 0.168.1 -- Klickzauber: Magiebannung fehlte in der Liste

Gemeldet mit Bild: „wieso wird Magiebannung nicht in der Liste
angezeigt?“

Die kurze Liste (Gruppe, Spieler, Begleiter, eigene Fenster) zeigte
nur, was der Client „hilfreich“ nennt. **Gemessen im Spiel:** für
Magiebannung sind `C_Spell.IsSpellHelpful(527)` UND
`C_Spell.IsSpellHarmful(527)` beide false -- ein Zauber auf Freund und
Feind ist für den Client keins von beiden.

- **Neue Regel:** aus der kurzen Liste fällt nur, was der Client
  ausdrücklich schädlich nennt. Hilfreiche Zauber und solche, die
  weder noch sind, stehen drin.
- Ohne `IsSpellHarmful` oder bei unlesbarer Antwort gilt die alte
  Regel.

`/reload` genügt.

## 0.168.2 -- Aggroauswertung: fünf Funde der Revision

Erster Block aus der Revision von 0.168.1. Kein Fund ist im Spiel
gemeldet worden; alle stammen aus gelesenem Code und Trockenläufen.

- **Last (Fehler aus 0.162.0):** der Verteiler in Module/Indikatoren
  entschied je EREIGNIS, ob alle Knöpfe aufgefrischt werden. Die
  Prozentanzeige verlangte „alle“ -- und damit ging auch der
  Aggrorahmen bei jedem Bedrohungsereignis an jeden Knopf, 40 statt 1,
  auch ohne Prozentanzeige. Jetzt je QUELLE, und „alle“ darf auf
  einzelne Ereignisse beschränkt sein (`alle = {EREIGNIS = true}`).
  Die Prozentanzeige geht nur noch bei `UNIT_THREAT_LIST_UPDATE` und
  beim Zielwechsel an alle.
- **Rahmen blieb stehen:** sind die Bedrohungswerte geheim, fragt Sana
  „tankt dieser Charakter mein Ziel?“. Lieferte der Client darauf
  lesbar nichts (kein Ziel, Ziel tot), blieb die letzte Farbe stehen.
  Jetzt wird der Rahmen unsichtbar.
- **Zielwechsel:** der Aggrorahmen hört auf `PLAYER_TARGET_CHANGED`.
- **Neues Profil:** der Vorgabe-Indikator wird auch beim Profilwechsel
  und beim Anmelden NACH dem Einhängen des Profils gelegt. Der Merker
  „gelegt“ liegt im Profil; wer den Indikator dort löscht, bekommt ihn
  nicht zurück.
- **Tote Vorgaben:** `rahmen.<r>.aggro.abStufe` und `.statusFarbe`
  stehen nicht mehr in den Vorgaben (gelesen wird seit 0.67.0 am
  Indikator). Gespeichertes bleibt liegen. Kern/Preset.lua ist erzeugt
  und trägt die zwei Zeilen noch, ohne Wirkung.

Neu: `Pruefung/aggroverteiler_dry.lua` (neun Abschnitte, neun
Gegenproben schlagen an). Es deckt auch die drei Fehlerproben der
Revision ab, die bisher kein Lauf bemerkte (Prädikat unlesbar, Schutz
im Vergleichsweg, nil im Maschinenweg), und sein Feuern meldet einen
Wurf des Handlers.

`/reload` genügt.

## 0.168.3 -- Einstellungen und Hilfe: zwölf Funde der Revision

Zweiter Block aus der Revision von 0.168.1 („Einstellung und Wirkung
passen nicht zusammen“). Kein Fund ist im Spiel gemeldet worden.

**Designer**
- Die Reihe **„Randfarbe“** bei Debuffs und beim Platz „Entfernbar“
  ist weg. Sie wirkte nie: die Farben je Entfernart aus
  Module/Dispelbilder gehen vor, und das Modul ist immer geladen.
- Das Feld **„Text“** steht nur noch bei den Inhalten „Fester Text“
  und „Klassenfarbe“ -- nur dort wird es gelesen.
- **„Texturpfad“** steht nicht mehr bei den Symbolen Rolle,
  Bereitschaft, PvP und Status: sie setzen immer das Bild des Clients.
- Das **Rollensymbol** nimmt die eingestellte Farbe jetzt auch im
  Spiel, nicht nur in der Vorschau.
- **„Senkrecht stapeln“** steht bei Auren nur noch in der Lasche
  „Anzeige“.
- **Manaampel:** liegt „Gelb ab“ nicht unter „Grün ab“, wird der
  wirksame Wert geschrieben und angezeigt (bisher still geklemmt).
- **„Dicke des Akzentrands“** wirkt an Leisten bis 8 wie der Regler
  (bisher höchstens 4).

**Fenster**
- „Begleiter je Reihe“ und „Tanks je Reihe“ gehen bis 40 wie bei den
  eigenen Fenstern; der Versatz der Gruppenziele bis zur Grenze des
  Moduls (200 statt 60).

**Hilfe und Befehle**
- Hilfetext „Eigene getrennt färben“ nannte die falsche Farbe: ohne
  Haken gilt „Eigene Heilung“.
- `/sana warnung` (englisch `warning`) und `/sana hervorheben` stehen
  in der Hilfe; ebenso die Zusatzwörter `boss vorschau`, `dispel seite`
  und `klickprofil seite`.
- Die Hilfe schrieb „zurück“, der Befehl verstand nur „zurueck“. Die
  Hilfe nennt jetzt „zurueck“, und die Schreibweise mit Umlaut geht
  auch.

**Statustext**
- Gemeldet: „beim Statustext kein Wechsel von AFK zu Trinkt“. Das
  Trinken hebt den AFK-Status auf Forever nicht auf, und AFK stand in
  der Rangfolge davor. **„Trinkt“ geht jetzt vor AFK**; endet das
  Trinken und gilt AFK noch, steht wieder AFK da (mit „Dauer zeigen“
  beginnt dessen Uhr dann neu).
- Revision, Fund 3.1: ein Statustext mit laufender Uhr, der in den
  Vorrat zurückging, blieb im Sekundentakt -- wurde das Teil danach
  als Namenstext gebraucht, stand dort „Tot 0:05“. Nur beim Umbau der
  Indikatoren bei laufender Uhr. Das Zurückgeben räumt die Uhr jetzt.

**Nicht geändert:** das Rückfallbild des 3D-Porträts (Form und Zoom
ohne eigenes Bedienelement) -- ein Bedienelement, das nur im seltenen
Rückfall wirkt, wäre selbst eine Einstellung ohne sichtbare Wirkung.
Die toten Schlüssel der Aggroanzeige sind seit 0.168.2 erledigt.

Neu: `Pruefung/einstellungen_dry.lua`; `befehle_dry` verlangt jetzt
jeden behandelten Befehl in beiden Hilfen; `akzent_dry` misst die
Dicke 8. Fünfzehn Gegenproben schlagen an.

`/reload` genügt.

## 0.168.4 -- Prüfgerüst: geschützte Methoden werfen im Kampf

Dritter Block aus der Revision von 0.168.1 (Prüfgerüst, Lücke 1): im
Kampf liefen SetAttribute, SetSize, Show, Hide, SetPoint und
ClearAllPoints auf einem geschützten Rahmen in der Attrappe klaglos.
Eine vergessene Kampfsperre war in keinem Lauf zu sehen.

**Attrappe (Pruefung/stube.lua)**
- `Stube.GESCHUETZT`: die Liste der geschützten Methoden, gelesen aus
  Blizzards Doku (jede Methode mit `IsProtectedFunction = true` in
  Simple*APIDocumentation.lua, Forever-Baum), dazu SetAttribute.
- Geschützt ist, was aus einer Secure-Vorlage kommt -- auch über eine
  eigene XML-Vorlage (SanaKnopfVorlage, aus der XML gelesen). STILL
  geschützt ist, wer einen geschützten Rahmen trägt oder an dem einer
  verankert ist (die Halter). Das ist die Hausregel dieses Projekts
  und eine Beobachtung im Spiel, kein Satz aus der Doku.
- Im Kampf wirft eine solche Methode und wird in `Stube.verboten`
  mitgeschrieben -- auch wenn ein pcall im Addon den Wurf schluckt.
  `SANA_VERBOTEN=<Datei>` schreibt über alle Läufe mit.
- Nicht gesperrt: beim Laden der Dateien, im Ereignis
  PLAYER_REGEN_DISABLED (es feuert vor der Sperre) und in einem
  sicheren Schnipsel.
- Ein im Kampf angelegter AuraContainer wird ebenfalls mitgeschrieben.

**Neu: Pruefung/kampfschutz_dry.lua.** Geht im Kampf durch alles, was
Client oder Nutzer anstoßen können (Ereignisse, Gruppenwechsel,
Auffrischen, jedes Modul, jede Vorlagenänderung, Befehle,
Profilwechsel, Fenster) und verlangt: nichts Verbotenes, kein Wurf,
nach dem Kampf nachgeholt. Von 36 Kampfsperren im Addon bemerkt der
Lauf 20, wenn man sie einzeln ausschaltet; die übrigen 16 betreffen
ungeschützte Kindrahmen, den Minimapknopf oder Blizzards eigene Rahmen.

**Drei Funde des neuen Laufs, behoben**
- `/sana zurueck` und der Knopf „Zurücksetzen“ löschten im Kampf die
  gespeicherte Lage, der Halter blieb aber stehen (Revision, Fund 2.3).
  Jetzt nach dem Kampf; der Befehl sagt es.
- `/sana charaktere zurueck` ebenso.
- `V.AlleStellen` hielt „nur außerhalb des Kampfes“ nur im Kommentar.

**Noch nicht in dieser Version: Geheimwerte, die bei Vergleich
werfen** (Lücke 2). In Lua 5.1 lässt sich `x == nil` für keinen Wert
zum Wurf bringen; es braucht einen geänderten Interpreter für die
Läufe. Er folgt mit 0.168.5.

`/reload` genügt.

## 0.168.5 -- Geheimwerte: erst lesbar, dann vergleichen

Vierter Block aus der Revision von 0.168.1 (Geheimwerte, und Lücke 2
des Prüfgerüsts).

**Der Interpreter der Läufe (Pruefung/geheimlua/)**
- Die Attrappe stellt einen Geheimwert als die Zeichenkette "GEHEIM"
  dar; gewöhnliches Lua vergleicht sie klaglos. Für die Läufe gibt es
  jetzt ein Lua 5.1.5 mit einer Änderung (geheim.patch, rund 60 Zeilen
  in lvm.c): in ADDON-Code wirft es, sobald "GEHEIM" verglichen, auf
  wahr geprüft oder als Tabellenschlüssel benutzt wird. Durchreichen,
  Speichern und type() bleiben erlaubt; Attrappe und Läufe dürfen die
  Marke ansehen.
- `sh Pruefung/geheimlua/bau.sh` baut es (Quelltext von GitHub,
  LuaDist/lua 5.1.5). Das Ergebnis wird nicht eingecheckt.
- `lauf.sh` nimmt es, wenn es da ist, und sagt es laut, wenn nicht.
  Jeder Wurf wird mitgeschrieben -- auch der, den ein pcall im Addon
  schluckt -- und macht den Lauf rot.
- **Belegt** ist der Wurf beim Indizieren mit einem Geheimwert
  (Blizzard_ScriptErrorsFrame.lua:103-104). Der Wurf bei Vergleich und
  Wahrheitstest ist die Arbeitsannahme dieses Projekts und im Spiel
  noch zu messen. Was der Interpreter findet, ist in jedem Fall
  harmlos zu beheben.

**Funde, behoben**
- `W.Lesbar` begann selbst mit `wert == nil` -- ein Vergleich mit dem
  Wert, dessen Vergleichbarkeit die Funktion erst feststellen soll.
  Die Zeile ist weg (issecretvalue(nil) ist false).
- Neu `W.Nichts(wert)`: lesbar UND nil. Ersetzt das nackte
  `wert == nil` vor der Lesbarkeitsprüfung.
- Kern/Sprache: `L.T` verglich einen Text mit "" bevor es die
  Lesbarkeit prüfte (16 Würfe in den Läufen).
- Zauberbalken: `fest ~= nil` (nicht unterbrechbar) und
  `dauer ~= nil` (Revision 1.1, 1.2).
- Aktionsliste: vier Stellen (Name, Ziel, Kennung, Bericht).
- Name mit Besitzer: `wer and W.Name(wer) or nil` war ein
  Wahrheitstest auf dem Namen.
- Heilvorschau (Höchstgesundheit), Gruppennummer, Diagnosehelfer am
  Knopf (Revision 1.3, 1.4, 1.5).

Neu: `Pruefung/geheimlauf_dry.lua`. Zwölf Gegenproben; zehn schlagen
an. Zwei Korrekturen sind nur gelesen und von keinem Lauf belegt:
`dauer ~= nil` am Zauberbalken und die Höchstgesundheit der
Heilvorschau.

Nicht angefasst (Revision 1.6): die Aura-Tabellen in Bufftracker und
Auren -- dort wird ein Feld einer Tabelle gelesen, kein Geheimwert
verglichen; der Interpreter meldet nichts.

`/reload` genügt.

## 0.168.6 -- Kampfblock: sieben Funde der Revision

Fünfter Block aus der Revision von 0.168.1 (Kampfschutz). Kein Fund ist
im Spiel gemeldet worden.

- **Wer im Kampf dazukommt** (Fund 2.1): `Kampf.Aufschieben` hielt den
  Platz der ERSTEN Vormerkung eines Schlüssels. Die Größenarbeit eines
  im Kampf angelegten Knopfs stand darum hinter dem längst vorgemerkten
  Auslegen und stellte den Knopf nach dem Kampf auf 100x40 zurück; der
  Halter war für die alte Zahl bemessen. Eine wiederholte Vormerkung
  rückt jetzt ans Ende -- die Folge ist die der letzten Aufrufe.
- **Ein Zug, der in den Kampf hineinreicht** (2.2, 2.8): die Prüfung
  stand nur am Anfang des Ziehens. Bei PLAYER_REGEN_DISABLED -- vor der
  Sperre -- wird ein laufender Zug jetzt beendet und die Lage gemerkt;
  das Loslassen im Kampf tut dann nichts mehr. Für die Halter
  (`V.ZugBeenden`) und für das Fenster des Bufftrackers.
- **Skalenregler im Kampf** (2.4): mehrere Rasten laufen jetzt auf.
  Bisher wurde der lebende Anker nur um die letzte gerückt, der
  gespeicherte Versatz um alle.
- **Fehlerschranke** (2.5, 4.5): neu `Kampf.Getrennt`. Beim Nachholen
  nach dem Kampf, in den Modulschleifen am Knopf, beim Zuweisen der
  Gruppe und im Verteiler der Indikatoren reißt ein Stück, das wirft,
  die anderen nicht mehr mit. Der Fehler geht an den Fehlerhandler des
  Clients, steht also weiter im Fehlerspeicher.
- **Blizzards Rahmen** (2.6): Haken im Kampf gesetzt und wieder
  genommen -- die erste Vormerkung wird verworfen (neu
  `Kampf.Verwerfen`).
- **Ortsprofil** (2.7): ein geschütztes Fremdfenster, das sich im
  Kampf zeigt, wird nach dem Kampf versteckt. Nur gelesen, von keinem
  Lauf belegt.

**Prüfgerüst:** die Attrappe hat einen Fehlerhandler; ein Wurf hinter
der Fehlerschranke macht den Lauf rot (dieselbe Mitschrift wie bei
Geheimwerten, jetzt mit jedem Interpreter). Neu:
`Pruefung/kampfblock_dry.lua`, `bufftracker_dry` 7b. Elf Gegenproben
schlagen an.

`/reload` genügt.

## 0.168.7 -- Profilblock: zwei Funde der Revision

Sechster Block aus der Revision von 0.168.1. Kein Fund ist im Spiel
gemeldet worden.

- **Neues Profil ohne Auren** (Fund 4.7): die Vorgabe-Auren (Buffs,
  Debuffs, Entfernbar) legte nur das Anmelden. Wer in ein neues, leeres
  Profil wechselte, hatte dort keine. Der Profilwechsel legt sie jetzt
  (Schritt `auren.vorgabe`); der Merker `aurenGelegt` liegt in der
  Vorlage des Profils -- wer eine dort löscht, bekommt sie nicht
  zurück. Beim Aggrorahmen seit 0.168.2.
- **Anmelden mit einem anderen Profil** (Fund 4.6): Auren und
  Aktionsliste richteten sich in ihrem eigenen Hörer bei PLAYER_LOGIN
  ein -- bevor Kern/Profil das Profil dieses Charakters eingehängt
  hatte. Die Vorgabe-Auren gingen ins Profil des Charakters davor, die
  Aktionsliste nahm dessen an/aus und dessen Lage. Beide stehen jetzt
  im Nachholblock von Sana.lua.
- **Ein „leer“ angelegtes eigenes Fenster blieb nicht leer** (gefunden
  von profilwechsel_dry, als der Wechsel die Vorgaben zu legen begann):
  seiner Vorlage fehlte der Merker `aurenGelegt`, und das nächste Laden
  legte drei Vorgabe-Auren hinein. Ein neues Fenster trägt den Merker
  jetzt von Anfang an. Bestehende leere Fenster, die seit ihrer Anlage
  kein /reload gesehen haben, bekommen die Auren beim nächsten Laden
  noch einmal -- danach nicht mehr.
- Neu `M.Lauscht()` an der Aktionsliste (für Bericht und Läufe).

Geprüft und in Ordnung: Reichweite und Bufftracker richten sich auch
bei PLAYER_ENTERING_WORLD ein, also nach dem Einhängen; Zustand,
Portrait und Hervorheben melden bei PLAYER_LOGIN nur ihre Quellen an.

Neu: `Pruefung/profilvorgabe_dry.lua`. Fünf Gegenproben schlagen an.

`/reload` genügt.

## 0.168.8 -- Anzeigen, die stehenblieben: acht Funde der Revision

Siebter Block aus der Revision von 0.168.1. Kein Fund ist im Spiel
gemeldet worden.

- **Farbverlauf des Lebensbalkens** (Fund 3.2): die Farbe wurde nur
  beim Vollauffrischen gesetzt. Der Balken schrumpfte und blieb grün.
  Sie folgt jetzt jedem UNIT_HEALTH (`VerlaufFaerben`).
- **Gruppenwechsel im Kampf** (3.3): rückt jemand auf denselben Token
  nach, wurde auch das ungeschützte Auffrischen bis zum Kampfende
  aufgeschoben -- Leben und Mana des Neuen unter Namen und Farbe des
  Vorgängers. `R.Charakter` frischt bei gleichem Token im Kampf sofort
  auf; ein ANDERER Token bleibt aufgeschoben (geschützt).
- **Graues 2D-Portrait** (3.4): folgt jetzt Tod, Belebung und
  Verbindung über einen eigenen, leichten Lauscher -- wie das
  3D-Portrait seit 0.156.0. Das Bild wird dabei nicht neu geholt.
- **Uhr am Statustext** (3.6): eine Uhr gilt nur, solange jemand
  hinsieht (5 Sekunden). Bisher: Ziel tot, abgewählt, belebt, später
  wieder tot, wieder angewählt -- „Tot 10:00“. Die Merkliste wird
  gefegt und wächst nicht mehr über die Sitzung.
- **Zauberbalken** (3.7): bei gleichem Token (Zielwechsel) wird der
  Client gefragt, statt den Zauber des alten Ziels bis zu einer
  Sekunde stehenzulassen.
- **Zielzahl** (3.8): ist dieser Charakter nicht nachzuschlagen, wird
  sie leer statt die Zahl des Vorgängers zu behalten.
- **Aus dem Vorrat** (3.9, 3.10): ein Symbol bekommt beim Stellen den
  ganzen Ausschnitt zurück, ein Text mit Höhe 0 die automatische Höhe.

Nicht geändert (3.11): Tanks, Begleiter und eigene Fenster frischen bei
gleichem Token weiter nur „groesse“ auf. Ein Vollauffrischen bei jeder
Gruppenänderung wäre genau die Last, die Fund 4.2 bemängelt; ob
Blizzards Aurenbehälter den Wechsel selbst bemerkt, ist ungemessen.
Bereitschaft und Rolle bei unlesbarem Stand bleiben ebenfalls, wie sie
sind.

Neu: `Pruefung/anzeige_dry.lua`. Zehn Gegenproben schlagen an; der
Zauberbalken ist nur am Quelltext geprüft.

`/reload` genügt.

## 0.168.9 -- Last im Schlachtzug

Aus der Revision von 0.168.1, Block 4. Nichts davon ändert, was zu
sehen ist; es geht um Arbeit, die niemand brauchte.

- **Gruppenereignis ohne Änderung** (4.2): `GROUP_ROSTER_UPDATE` und
  `PLAYER_ROLES_ASSIGNED` wiesen jedem Knopf seinen Token neu zu, und
  jede Zuweisung frischte den Knopf voll auf und meldete seine Größe --
  im 40er-Schlachtzug rund 480 Moduldurchläufe und 400 Setzer an den
  Aurenbehältern je Ereignis, und diese Ereignisse kommen in Salven.
  Der Knopf merkt sich jetzt, wer auf ihm steht (GUID). Ist es derselbe
  Token und derselbe Charakter, geschieht nichts. Als „derselbe“ gilt
  nur, wessen GUID lesbar und wessen Klasse bekannt ist; sonst wird
  aufgefrischt wie bisher. Die Größe meldet das Auslegen auf dem Weg
  der Gruppenereignisse nur noch, wenn sie sich geändert hat -- eine
  Vorlagenänderung meldet weiter immer.
- **Takt der Gruppenziele** (4.3): frischte je Zielknopf viermal je
  Sekunde jede Quelle auf, die irgendein Ereignis hat (29 Stück). Jetzt
  nur Leben, Ressource, Kraft und die Quellen, die die Vorlage der
  Gruppenziele wirklich benutzt; neu gerechnet wird, wenn sich eine
  Vorlage ändert.
- **Bufftracker** (4.10): hörte `UNIT_AURA` für jede Einheit, auch für
  Namensplaketten und ausgeschaltet. Jetzt nur für Spieler, Gruppe und
  Schlachtzug, und nur, wenn er an ist.
- **Lebensbalken** (4.11): `UNIT_HEALTH` und `UNIT_MAXHEALTH` für
  Einheiten, die kein Unitframe zeigt, kehren sofort um.

Nicht geändert, mit Grund:

- Aurenbehälter wiederverwenden (4.8): ob Blizzards Behälter einen
  Wechsel der Einheit ohne Neuaufbau verträgt, ist ungemessen.
- Gelernte Buffs ohne Obergrenze (4.9): eine Grenze würde Einträge aus
  den Auswahllisten nehmen, die jemand benutzt.
- Zauberbalken läuft je Bild (4.12): gewollt, sonst ruckt der Balken;
  in der Vorgabe hat kein Gruppenframe einen.

Neu: `Pruefung/last_dry.lua` (99 Durchläufe). Neun Gegenproben schlagen
an. `heilvorschau_dry` und `faehigkeiten_dry` haben beim ersten Versuch
gezeigt, dass eine Vorlagenänderung auf das „groesse“ des Auslegens
angewiesen ist -- darum spart nur der Ereignisweg.

`/reload` genügt.

## 0.168.10 -- Prüfgerüst: die Reste der Revision

Aus der Revision von 0.168.1, Abschnitt 7. Am Addon selbst ändert sich
nur, dass fünf Funktionen ohne Aufrufer fort sind und ein Kommentar
stimmt.

**Prüfgerüst**

- **Leere Aurenläufe** (7.3.1, 7.3.2): neun Läufe (`aurenmass`,
  `aurenziel`, `blockliste`, `buffsuche`, `unterbuffs`, `aurenfluss`,
  `gruppenprobe`, `dispel`, `dispelprobe`) stiegen grün aus oder
  übersprangen ihren Kern, wenn es keine Aurenbehälter gab. Gemessen
  stellt keiner dieser Läufe eine solche Welt her -- „keine Behälter“
  heißt dort immer „Auren kaputt“. Jetzt ist das rot. Gegenprobe:
  `M.Kann` liefert falsch, alle neun schlagen an.
- **Werfende Ereignis-Handler** (7.3.3): 55 Helfer feuern Ereignisse
  hinter einem `pcall` und sehen nicht hin. Statt 55 Stellen zu ändern,
  schreibt die Attrappe jeden Wurf aus einem `OnEvent` in die
  Mitschrift, die `lauf.sh` rot macht. Gegenprobe: ein Lebens-Handler,
  der immer wirft -- zehn Läufe sehen ihn, zwei davon waren ohne
  Mitschrift grün.
- **Syntaxprüfung** (7.3.6): nur noch mit luac 5.1; ohne ist der Lauf
  rot statt „übersprungen“. Ein luac 5.4 nähme Sprachmittel hin, die
  im Client ein Ladefehler sind.
- **Zeitgrenze** (7.3.7): jeder Lauf höchstens 300 s (`SANA_ZEIT`).
- **Unbemerkte Fehlerproben** (7.1): neu `Pruefung/luecken_dry.lua` --
  Versionsmeldung über `CHAT_MSG_ADDON`, `UNIT_MAXPOWER`, Lernen der
  Dauerbuffs über `UNIT_AURA` und Kampfende, die Grenze von 300 s, die
  Drossel von einer Sekunde, die Grunddeckkraft nicht unter 0,20, die
  erste Behälterprobe im Kampf. Dazu `reichweite_dry` 14
  (`SPELLS_CHANGED`) und `gruppentanks_dry` 3 (`ROLE_CHANGED_INFORM`).
  Zehn Gegenproben schlagen an. Nachgemessen: der Aurenneubau ohne
  Aufschieben (zwei Stellen) wird seit 0.168.4 von `kampfschutz_dry`
  bemerkt, der fehlende Geheimwert-Schutz in `Aggro.GeheimJetzt` seit
  0.168.5 vom geänderten Interpreter.

**Addon**

- Entfernt, weil ohne Aufrufer (7.4): `G.StufeLoeschen`,
  `V.StufeLoeschen`, `B.Anwenden` in Boss, Gruppenbegleiter und
  Gruppentanks. `R.Groesse` bleibt -- zwei Läufe benutzen es als Hebel.
- `Kern/Faehigkeiten.lua` (6.9): der Kommentar nannte das Fehlen von
  `loadstring_untainted` einen Beleg. Die Globale fehlt auf jedem
  Client (Blizzard entfernt sie, `EnvironmentCleanup.lua:279`).
- `M.taktgeber` am Bufftracker ist seit 0.168.9 für die Prüfung offen.

Weiter offen aus 7.1: die geringen Proben und die umgedrehten Antworten
bei unlesbarem Wert in Reichweite und Zustand; aus 7.2 die Attrappe,
die für jede Einheit dasselbe Leben liefert; aus 7.4 die 161
unbetretenen Funktionen der Oberfläche.

100 Durchläufe. `/reload` genügt.

## 0.168.11 -- Klickzauber: Ziel mit anwählen

Verlangt: „bei Klickzauber noch eine Checkbox, dass man auch gleich
damit das Target setzt“.

- Neuer Haken **„Ziel“** je Belegung (nur bei der Art „Zauber“), neben
  „Stopp“. Gesetzt, bekommt der Makrotext die Zeile
  `/target [@mouseover]` vor `/cast` (und nach `/stopcasting`). Es ist
  dasselbe Makro, mit dem „Charakter wählen“ auf einer anderen Taste
  als dem bloßen Linksklick seit 0.90.3 arbeitet.
- Je Zeile und nicht für alle: auf der einen Heilung will man das Ziel
  behalten, auf einer anderen wechseln.
- Das Ziel wechselt vor dem Zauber und auch dann, wenn er nicht gelingt
  (außer Reichweite, kein Mana). Das steht im Hilfetext.
- Die Zeile hat jetzt acht Spalten (Gewichte 5, 3, 6, 2, 3, 2, 2, 3);
  die Zeile der Überschrift teilt 14 : 12, damit „Rang an die Stufe des
  Ziels anpassen“ weiter bündig über „Tote“ beginnt.
- `/sana klick` nennt die Zeile mit „(wählt das Ziel an)“.

Neu: `Pruefung/klickziel_dry.lua` (101 Durchläufe), vier Gegenproben
schlagen an. `stopp_dry` 5 zählt acht Spalten.

`/reload` genügt.

## 0.168.12 -- Verschieben auch im Bearbeitungsmodus des Spiels

Verlangt: „können wir die Verschiebefunktion auch noch zusätzlich im
Bearbeitungsmodus mit anbieten“.

- Öffnet man den Bearbeitungsmodus des Spiels (Esc -> Bearbeitungsmodus),
  stehen Sanas blaue Griffe da wie nach `/sana frei`; schließt man ihn,
  gehen sie wieder. `/sana frei`, der Knopf auf der Seite und der
  Minimapknopf bleiben, wie sie sind.
- Woher: `EditModeManagerFrameMixin` meldet `EditMode.Enter` und
  `EditMode.Exit` über `EventRegistry` (EditModeManager.lua:107 und
  :126, forever); `TriggerEvent` ruft jeden Hörer hinter
  `securecallfunction`, der Bearbeitungsmodus wird also nicht eingefärbt.
- Wer vorher schon verschiebt, behält es nach dem Schließen. Wer
  mittendrin von Hand ausschaltet, bekommt beim Schließen nichts wieder
  angeschaltet.
- Gespeichert wird wie immer beim Loslassen -- „Änderungen verwerfen“
  im Bearbeitungsmodus nimmt Sanas Lage NICHT zurück.
- Ein Client ohne `EventRegistry` lädt unverändert.

Attrappe: `EventRegistry` mit `RegisterCallback` und `TriggerEvent`.
Neu: `Pruefung/bearbeitungsmodus_dry.lua` (102 Durchläufe), fünf
Gegenproben schlagen an.

`/reload` genügt.

## 0.168.13 -- Bearbeitungsmodus, Stufe 1: der Auswahlrahmen des Spiels

Gemeldet mit Bild: „das Addon WIM kann das aber besser“ -- dessen
Fenster trägt im Bearbeitungsmodus denselben Rahmen wie Blizzards
eigene Elemente. Angesehen wurde, WIE es das tut (drei Vorlagen des
Spiels); übernommen ist kein Code.

- Im Bearbeitungsmodus des Spiels trägt jeder Sana-Griff statt der
  blauen Fläche `EditModeSystemSelectionTemplate`
  (EditModeSystemTemplates.xml:35, forever): blau beim Überfahren,
  nach dem Anklicken gelb mit dem Namen des Unitframes.
- Gezogen wird am Rahmen, über dieselben Funktionen wie am Griff
  (Kampffrage, Lage merken).
- Ein angeklicktes Sana-Unitframe löst die Auswahl des Spiels
  (`ClearSelectedSystem`); wählt man ein Element des Spiels, ist Sanas
  nicht mehr gelb (`hooksecurefunc` auf `SelectSystem`).
- Die drei Skripte der Vorlage rufen ihren Elternrahmen als
  Blizzard-System und sind darum ersetzt.
- `/sana frei` außerhalb des Bearbeitungsmodus zeigt weiter die blaue
  Fläche. Ein Client ohne die Vorlage auch im Bearbeitungsmodus.

Noch nicht: das Feld unter dem Bearbeitungsmodus-Fenster (Stufe 2) und
der Dialog beim Anklicken (Stufe 3).

Attrappe: die Vorlage (ihre Skripte werfen an einem fremden Rahmen) und
`EditModeManagerFrame`. `bearbeitungsmodus_dry` 6 und 7, zehn
Gegenproben schlagen an.

`/reload` genügt.

## 0.168.14 -- Bearbeitungsmodus, Stufe 2: das Feld mit den Haken

- Neue Datei `Oberflaeche/Bearbeitungsmodus.lua` (in beiden TOC).
- Im Bearbeitungsmodus des Spiels steht neben dessen Fenster ein Feld
  mit einem Haken je Sana-Unitframe, aus
  `EditModeManagerSettingCheckButtonTemplate` und
  `DialogBorderTranslucentTemplate` (forever). Ohne Haken zeigt das
  Unitframe dort keinen Auswahlrahmen und keinen Griff.
- LINKS neben dem Fenster, oben bündig; rechts, wenn links kein Platz
  ist. Nicht darunter: dort hängt schon das Feld eines anderen Addons.
- Gemerkt werden nur die ausgeblendeten, unter dem Namen des Griffs, in
  `SanaDB["bearbeitungsmodus"]["aus"]` -- ein neues Unitframe ist ohne
  Zutun zu sehen. Geschrieben wird nur beim Klick des Nutzers
  (`SetControlChecked` ruft den Rückruf auch).
- Der Haken gilt nur im Bearbeitungsmodus: `/sana frei` zeigt weiter
  alle Griffe.
- Die Haken werden bei jedem Öffnen auf den Stand der Griffe gebracht
  (Tanks und Bosse kommen später dazu, ein eigenes Fenster kann anders
  heißen).
- Fehlt eine der Vorlagen, gibt es kein Feld; sonst ändert sich nichts.

Attrappe: die Haken-Vorlage, `EditModeManagerFrame` als Rahmen,
`Stube.HakenKlick`. `bearbeitungsmodus_dry` 8, 8b, 8c; neun
Gegenproben schlagen an. Eine zehnte (Schreiben auch ohne Klick) ist
gleichwertig und bleibt grün: der Rückruf beim Öffnen schreibt, was
schon dasteht.

Neue Datei: der Client muss NEU GESTARTET werden, `/reload` genügt
nicht.

## 0.168.15 -- Bearbeitungsmodus, Stufe 3: der Dialog

- Ein im Bearbeitungsmodus angeklicktes Sana-Unitframe öffnet unter dem
  Feld einen Dialog: sein Name, die EIGENE SKALIERUNG als Regler
  (50 bis 200 %, in Schritten von 5 %), „In die Bildmitte“ (nur dieses
  Unitframe) und „Einstellungen“ (Sanas Seite „Bearbeitungsmodus“).
- Der Regler ist `MinimalSliderWithSteppersTemplate`, derselbe, der in
  der Reglerzeile des Spiels steckt. Die Zeile selbst wird nicht
  genommen: ihre Rückrufe gehen an den Dialog des Spiels
  (EditModeTemplates.lua:117-129).
- Keine Breite und Höhe: die Maße eines Unitframes stehen in der
  Vorlage (Designer) und gelten für jeden Knopf darin.
- Das bloße Anklicken stellt nichts: `Init` rastet den Wert auf sein
  Raster und meldet ihn -- 1,23 von Sanas eigener Seite wäre sonst
  beim Öffnen zu 1,25 geworden.
- Der Dialog folgt der Auswahl und schließt mit ihr: anderes Unitframe,
  Element des Spiels, Haken herausgenommen, Bearbeitungsmodus zu.
  `Kern/Verschieben` meldet jeden Wechsel an EINER Stelle
  (`V.beiAuswahl`).
- Neu: `V.EinenZuruecksetzen(eintrag)`.

Attrappe: der Regler rastet in `Init`. `bearbeitungsmodus_dry` 9, zehn
Gegenproben schlagen an.

`/reload` genügt.

## 0.168.16 -- Bearbeitungsmodus: der Regler ruckelt nicht mehr

Gemeldet: „funktioniert, aber der Regler und die Animation sind
ziemlich ruckelig“. Zwei Ursachen, beide in 0.168.15:

- **Zu grobe Stufen.** Der Regler ging in Schritten von 5 % -- das
  Unitframe sprang in dreißig Stufen. Jetzt ein Hundertstel (150
  Stufen), wie auf Sanas eigener Seite.
- **Zu viel Arbeit je Schritt.** `Sk.EigenStellen` zog nach jedem
  Schritt die Teile ALLER Knöpfe ALLER Unitframes nach
  (`K.AlleAuffrischen("groesse")` -- Ränder, Aurenbehälter, Schriften).
  Beim Ziehen wird jetzt nur die Skala des einen Rahmens gesetzt
  (neuer dritter Wert `ohneTeile`); das Nachziehen kommt EINMAL, eine
  Viertelsekunde nach der letzten Bewegung, oder sofort, wenn die
  Auswahl wechselt oder der Dialog schließt. Der Wecker ist ein
  `OnUpdate` am Dialog, kein `C_Timer`.

Sanas eigene Seite „Skalierung“ ruft unverändert und zieht weiter je
Schritt nach.

`bearbeitungsmodus_dry` 9 erweitert, sieben Gegenproben schlagen an.

`/reload` genügt.

## 0.168.17 -- Versionsmeldung: das Ergebnis des Sendens zählt

Aus der Messung im Spiel (zweimal): `C_ChatInfo.SendAddonMessage(...,
"GUILD")` mit einem Charakter ohne Gilde gibt `10` zurück
(`NotInGuild`) und wirft nicht.

- `M.Senden` sah bisher nur, ob der Aufruf warf. Jede Absage des
  Clients zählte als „gesendet“, und die Minutensperre des Kanals lief
  auch danach. Jetzt wird das Ergebnis gelesen
  (`SendAddonMessageResult`, ChatInfoDocumentation.lua:531, forever):
  nur `0` (oder `true` eines älteren Clients) ist gesendet.
- Gesperrt wird der Kanal nach einem Erfolg und nach einer DROSSELUNG
  (3, 8) -- dort muss man warten. Jede andere Absage (keine Gilde,
  keine Gruppe) sperrt nichts.
- `/sana update` nennt jetzt die Zahl der Absagen und das letzte
  Ergebnis.
- Unverändert: an die Gilde wird ohnehin nur gesendet, wenn
  `IsInGuild` ja sagt. Der Fund kam aus dem Messbefehl, nicht aus
  einem Fehlverhalten im Spiel.

`v120_dry` 3b, sechs Gegenproben schlagen an.

`/reload` genügt.

## 0.168.18 -- Zweite Revision: die Folgefehler aus 0.168.8 und 0.168.9

Zwei Prüfer haben unabhängig voneinander dieselben beiden schweren
Funde gemeldet; beide kamen aus Reparaturen der ersten Revision. Die
Berichte liegen unter `Revision2/`.

- **Leeres Unitframe nach dem Kampf** (schwer, belegt). Ging im Kampf
  einer und kam im selben Kampf Ersatz auf denselben Token, blieb das
  vorgemerkte „leeren“ stehen: nach dem Kampf war der besetzte Knopf
  leer und versteckt. `R.Charakter` verwirft die ältere Vormerkung
  jetzt (`Kampf.Verwerfen`).
- **Kein Auffrischen nach Ladebildschirm und Gruppenereignis** (schwer,
  Mechanismus belegt). Das Überspringen bei „gleicher Token, gleiche
  GUID“ aus 0.168.9 ist ZURUECKGENOMMEN: `Zuweisen` frischt wieder
  immer voll auf, wie Blizzards eigene Rahmen (CompactUnitFrame.lua:
  77-78, CompactRaidGroup.lua:47). Geblieben ist die Ersparnis bei
  „groesse“ -- aber nicht mehr nach `PLAYER_ENTERING_WORLD`.
- **Name des Vorgängers bei Rollensortierung** (mittel, belegt).
  Verlangt die Sortierung im Kampf einen ANDEREN Token, behält der
  Knopf seinen alten -- und zeigte weiter den Vorgänger, während ein
  Klick den Nachrücker traf. Jetzt zeigt er sofort, wer auf seinem
  Token steht.
- **Alte Geometrie nach Profilwechsel** (mittel, belegt). Wechselte das
  Gruppenprofil durch ein Gruppenereignis (5 -> 10 Spieler) bei
  gleicher Knopfgröße, meldete das Auslegen kein „groesse“. Der
  Vorlagen-Hörer spart jetzt nie.
- **Wieder besetzter Knopf** (gering, belegt): bekommt einmal „groesse“
  -- eine Vorlagenänderung, während er leer war, lief an ihm vorbei.

Geprüft mit den Belegskripten der Prüfer (d1, d2, d3, beleg_01, 03,
04, 05, 06: alle ohne Befund) und `last_dry` 7; fünf Gegenproben
schlagen an. Der Fall „Profilwechsel“ hat noch keinen eigenen Lauf, nur
den Beleg des Prüfers (mit Gegenprobe).

Offen aus der zweiten Revision: die mittleren Funde im
Bearbeitungsmodus (Sperrzustand des Spiels, Klick im Kampf, hängende
Auswahl, Feld bei großer Oberflächenskala), Griffe im Kampf, Tanks und
Begleiter bei Personenwechsel im Kampf, die geringen Funde. Der dritte
Prüfer (Prüfgerüst) ist nicht fertig geworden.

`/reload` genügt.

## 0.168.19 -- Zweite Revision: der Bearbeitungsmodus

Die mittleren Funde des zweiten Prüfers im neuen Code (0.168.12 bis
0.168.16), dazu drei geringe und die Lücken, die der dritte Prüfer mit
seinen Fehlerproben in genau diesen beiden Dateien fand.

- **Sperrzustand des Spiels** (M2). Wer aus dem Bearbeitungsmodus die
  Schnelltasten, die Einstellungen oder die Abklingzeit-Einstellungen
  öffnet, bekommt kein „EditMode.Exit“: das Spiel versteckt Fenster und
  Auswahlrahmen, beendet den Modus aber nicht
  (EditModeManager.lua:130-161). Sanas Rahmen, Feld und Dialog standen
  darum über dem anderen Fenster weiter. Jetzt hängen zwei Haken am
  Fenster des Spiels (OnHide/OnShow): Sana „ruht“ und kommt mit dem
  Fenster wieder (`V.ModusRuhen`, `V.ModusFortsetzen`).
- **Klick im Kampf** (M3). Das Spiel schließt den Bearbeitungsmodus bei
  Kampfbeginn NICHT (der Kommentar behauptete es). Ein Klick auf einen
  Sana-Auswahlrahmen rief dort `ClearSelectedSystem` aus Addon-Code
  ungeschirmt (ebd.:766-772) und konnte Blizzards Elemente einfärben.
  Im Kampf wird jetzt nichts gewählt.
- **Hängende Auswahl** (M4). Jeder Haken im Feld machte auch den
  gewählten Rahmen blau -- gewählt blieb er, ein Klick tat nichts. Er
  bleibt jetzt gelb. „Verschieben aus“ löst die Auswahl und schließt
  den Dialog. Und wer im Modus von Hand aus- und wieder einschaltet,
  behält es nach dem Schließen: wer von Hand schaltet, hat entschieden.
- **Platz für das Feld** (M5). Das Fenster des Spiels ist 510 breit und
  steht mittig; bei 16:9 und Oberflächenskala 1 bleiben je Seite 427,
  das Feld brauchte 482 und ragte aus dem Bild. Jetzt: zweispaltig
  links, sonst rechts, sonst EINSPALTIG (257); ans Bild geklemmt;
  gemessen in den Einheiten des Fensters und nach dem Setzen der
  Skala. Der Dialog ist so breit wie das Feld -- einspaltig steht die
  Beschriftung über dem Regler.
- **Griff bei offenem Modus angemeldet** (G1): hat sofort Rahmen und
  Haken. **Profilwechsel bei offenem Modus** (G2): Haken, Rahmen und
  Regler zeigen das neue Profil (neuer Schritt in `Sana.lua`).
  **Kommentare** (G4): Kampf im Bearbeitungsmodus; der Regler des
  Spiels kennt `OnInteractEnd`.

Das Prüfgerüst: die Attrappe des Bearbeitungsmodus-Fensters ist jetzt
510 breit und mittig, öffnet, schließt und sperrt wie
EditModeManager.lua:130-161 und schreibt `ClearSelectedSystem` im Kampf
als gesperrte Handlung mit. `bearbeitungsmodus_dry` 10 bis 15 neu;
34 Gegenproben schlagen an, darunter die Kampfsperre von „In die
Bildmitte“ (Probe 8 des dritten Prüfers) und sieben weitere seiner
Proben, die bis dahin niemand bemerkte (10, 12, 18, 19, 26, 37, 39).

Nicht geändert: „In die Bildmitte“ läuft weiter ohne die Nachträge
(G6) -- die legen die Anfangsanordnung ALLER Unitframes.

Von mir nicht im Client geprüft. `/reload` genügt.

## 0.168.20 -- Im Kampf sind die Griffe weg

Nebenbefund des ersten Prüfers zu Abschnitt 2 (Beleg 08), mittel,
belegt: wer „Verschieben“ anließ und in den Kampf geriet, konnte nicht
heilen -- die Griffe liegen mausempfindlich in der Schicht HIGH über
den Unitframes und nahmen jeden Klick. Ziehen lässt sich im Kampf
ohnehin nichts.

- Bei Kampfbeginn (`PLAYER_REGEN_DISABLED`) verschwinden alle Griffe,
  die Auswahl im Bearbeitungsmodus löst sich, der Dialog schließt.
  Nach dem Kampf stehen sie wieder, wie der Nutzer sie gestellt hat --
  `V.offen` bleibt unberührt, auch wer im Kampf umschaltet, bekommt
  danach seinen Stand.
- `V.Umschalten` und `V.Aussehen` zeigen im Kampf keinen Griff
  (`V.Kampfzeit`: ein eigener Merker UND `InCombatLockdown` -- während
  des Ereignisses sagt die Sperre noch nein, nach `/reload` im Kampf
  kommt das Ereignis nicht).
- Gilt auch im Bearbeitungsmodus des Spiels, der im Kampf offen bleibt.

`bearbeitungsmodus_dry` 16 (in jeder Welt); neun Gegenproben schlagen
an; der Beleg 08 des Prüfers meldet „in Ordnung“.

Von mir nicht im Client geprüft. `/reload` genügt.

## 0.168.21 -- Tanks, Begleiter, eigene Fenster: im Kampf kein Vorgänger

Zweite Revision, Prüfer 1, Abschnitt 3.6 (gering bis mittel, belegt):
diese drei Rahmenarten schieben ihr ganzes Aufbauen im Kampf auf.
Wechselte im Kampf die Person hinter einem Token, geschah bis zum
Kampfende nichts -- ein Hexenmeister ruft einen anderen Dämon, der
Begleiterknopf nennt den alten; ein Tank geht, Ersatz kommt auf seinen
Token, das Tankfenster zeigt den Gegangenen.

- Neu `K.Nachsehen(knopf)`: steht hinter dem Token noch derselbe
  (GUID)? Wenn nicht, oder wenn es nicht zu sagen ist, voll
  auffrischen. Fasst nichts Geschütztes an. `K.Charakter` benutzt
  dieselbe Stelle (bis dahin stand die Prüfung dort allein).
- `Gruppentanks`, `Gruppenbegleiter` und `Eigen` rufen sie im Kampf für
  jeden ihrer Knöpfe, bevor sie das Aufbauen vormerken -- bei
  `GROUP_ROSTER_UPDATE`, den Rollenereignissen und `UNIT_PET`.
- Dieselbe Person: zwei Client-Aufrufe je Knopf, kein Auffrischen.

Außerhalb des Kampfes unverändert (dort frischt das Auslegen ohnehin
auf). Neuer Lauf `vorgaenger_dry` (103 Läufe); sieben Gegenproben
schlagen an; Beleg 16 des Prüfers meldet für den Kampf „in Ordnung“.

Von mir nicht im Client geprüft. `/reload` genügt.

## 0.168.22 -- Zweite Revision: das Prüfgerüst gehärtet, die geringen Funde

Die Punkte 4 und 5 der Liste nach der zweiten Revision.

### Das Prüfgerüst (Prüfer 3)

- **Geheimwerte mit richtigem Typ** (2.1, 2.4). Bis dahin war ein
  Geheimwert hier immer die Zeichenkette „GEHEIM“; im Client hat eine
  geheime Zahl den Typ `number`, und jedes `type(x) == "number"` fing
  den Stellvertreter ab. Der Interpreter (`geheimlua/geheim.patch`)
  kennt jetzt eine geheime Zahl und einen geheimen Wahrheitswert
  (`sana_geheimzahl()`, `sana_geheimbool()`; `Stube.GEHEIMZAHL`,
  `Stube.GEHEIMBOOL`): `type()` nennt sie „number“/„boolean“, und in
  Addon-Code werfen Vergleich, Wahrheitstest -- und NEU auch Rechnen
  und `#`, auch für die Zeichenkette. Neuer Lauf `geheimtyp_dry`: ein
  Kampf auf dem Preset, in Gruppe und Schlachtzug, mit und ohne
  Kurven, in dem Leben, Kraft, Prozentwerte, Heilvorschau, Bedrohung
  und Reichweite geheim UND typrichtig sind.
  **Gefunden: eine Stelle** -- `Module/Warnung.lua`, Diagnose
  (`... and W.Ruf(UnitHealthPercent, ...) or nil`, ein Wahrheitstest
  auf dem Prozentwert); behoben. Sonst hält das Addon stand.
- **Gesperrte Handlungen machen jeden Lauf rot** (2.7). 6 von 34
  Läufen, die in den Kampf gehen, sahen `Stube.verboten` an. Jetzt
  schreibt die Attrappe jede mit (`Stube.Verboten`, `SANA_VERBOTEN`),
  auch die, die ein pcall schluckt, und `lauf.sh` wird davon rot. Wer
  die Sperre selbst prüft, setzt `Stube.verbotErwartet`.
- **Argumente werden geprüft** (2.3, 2.5). `SetSize`, `SetWidth`,
  `SetHeight` verlangen Zahlen und nehmen keinen Geheimwert;
  `SetPoint` verlangt einen der neun Ankerpunkte und nimmt keinen
  Geheimwert; `SetFrameStrata` eine bekannte Schicht; `SetFrameLevel`
  0 bis 10000. Ein Verstoß wirft und wird mitgeschrieben. Im Addon
  nichts gefunden.
- **Ohne den Interpreter ist `lauf.sh` rot** (3.4), nicht nur laut;
  `SANA_GEHEIM_AUS=1` für den, der bewusst ohne fährt. `welten.sh`
  zeigt die lauten Zeilen auch im grünen Fall.
- **Unbemerkte Fehlerproben** (4): `luecken_dry` 6 bis 11 für die
  Proben 62, 65, 68, 69, 70, 72, 93, 109, 110, 117; 87 bemerkt jetzt
  `geheimtyp_dry`. 95, 96, 99, 104 bleiben unbemerkt: hinter ihnen
  steht eine zweite Wache (`W.Zahl`, Probe 119 -- die wird jetzt von
  zwei Läufen bemerkt), oder der Zweig ist im Sturm nicht erreicht
  (Manaampel ist nicht im Preset, Bufftracker aus).
- **Ein Test, der nichts prüfte** (5): `dispel_dry` 18 hatte keinen
  Knopf und lief darum in keiner Welt -- und rief eine Funktion, die
  es nie gab (`laeuft`). Jetzt baut er die Gruppe auf und prüft.

Offen am Prüfgerüst: abgeleitete Geheimwerte verlieren weiter die
Marke (2.2); eine Methodentabelle für alle Objektarten und unbekannte
Vorlagennamen (2.5); Schutzvererbung über `SetAllPoints` (2.6);
Schnipsel in voller Umgebung (2.9); die übrigen nie gelaufenen
Abschnitte aus 5 (`modulseiten` 279, `dispel` 6, `voll` 7b1b,
`vererbung` 865, `einkuerzen` 114, `zier` 285).

### Die geringen Funde

- **Uhr am Statustext** (Prüfer 1, 3.7): „Tot 3:20“ begann nach einem
  Ladebildschirm bei 0:00, weil der Sekundentakt stand und damit
  „niemand hinsah“. Stand der Takt selbst, gilt jede Uhr, die bei
  seinem letzten Schlag noch angesehen wurde, als durchgehend
  angesehen. Lauf `uhr_dry`. Dass der Takt beim Ladebildschirm ruht,
  ist nicht im Client gemessen.
- **Last bei Tanks, Begleitern, eigenen Fenstern** (3.8): ein
  Gruppenereignis ohne Änderung meldet dort kein „groesse“ mehr
  (`K.GroesseMelden`, dieselbe Regel wie in der Gruppe). Was dieses
  „groesse“ mit abdeckte, bleibt: Personenwechsel (`K.Nachsehen`),
  Vorlagenänderung, Ladebildschirm, Einstellungen -- `vorgaenger_dry`
  6. Die Gruppenziele melden weiter immer.
- **Fehlerschranke** (3.9): wirft ein Modul beim Anlegen oder
  Abschalten eines Knopfs, laufen die übrigen, der Knopf entsteht und
  die Überzähligen werden geleert.
- **Portrait-Grau** (3.10): ein Ereignis für eine Einheit ohne
  Unitframe läuft nicht mehr über alle Portraits.
- **Versionsmeldung** (Prüfer 2, G3): nach einer Absage ohne Drossel
  zehn Sekunden Pause je Kanal -- ein Kanal, der dauerhaft absagt,
  wurde bei jedem Gruppenereignis neu gefragt.
- **Kommentar** (G4): `CallbackRegistry.lua` liegt in
  `Blizzard_SharedXMLBase`.

Nicht geändert: G5 (Haken „Ziel“ an Rahmen, deren Token vom Ziel
abhängt) braucht eine Messung im Spiel; G6 („In die Bildmitte“ ohne
Nachträge) ist Absicht.

105 Läufe; rund 45 Gegenproben schlagen an. Unwirksam blieb eine: die
äußere Schranke in `G.Aufbauen` -- die innere fängt denselben Wurf.

Von mir nicht im Client geprüft. `/reload` genügt.

## 0.168.23 -- Bannbare Debuffs: das Symbol blinkt

Verlangt: „bei den bannbaren Debuffs noch eine Blinkoption einbauen
fürs Icon“.

- Neuer Haken **„Symbol blinkt“** im Designer am Indikator „Bannbare
  Debuffs“, unter „Unitframe einfärben“. Feld `blinken`, Vorgabe aus.
- **Blizzard spielt die Animation, nicht Sana.** Am Aurenknopf gibt es
  keine Skripte, und ob er etwas zeigt, ist nicht zu lesen -- Sana
  könnte eine Animation weder starten noch anhalten. Der Knopf hat
  dafür eine eigene Schnittstelle: `AddAuraShownAnimation`
  (Blizzard_AuraContainer/Blizzard_CustomAuraButton.lua:327); Blizzard
  spielt die Gruppe, solange eine Aura auf dem Knopf liegt
  (ebd.:694-705). Sana baut sie beim Ausstatten und übergibt sie.
- Die Gruppe hängt am Träger des Artzeichens (unter dem Aurenknopf, wie
  `InitializeInboundAnimationGroup` es verlangt,
  Blizzard_AuraContainerUtil.lua:367-392) -- nicht am Knopf selbst,
  sonst blinkte die Einfärbung des Unitframes mit. Fällt der Platz auf
  Blizzards Rand zurück, blinkt auch das Zaubersymbol.
- Ein weiches Blinken: 1 -> 0,15 und zurück, je 0,45 s. Ganz auf 0 wäre
  ein Symbol, das die halbe Zeit fehlt.
- In der Vorschau des Designers blinkt nichts: die Animation spielt nur
  das Spiel, sobald ein Debuff da ist. Der Hilfetext sagt es.
- Ein Client ohne die Schnittstelle: kein Blinken, kein Fehler.

Die Attrappe kennt `AddAuraShownAnimation` und
`ClearAuraShownAnimations` und wirft wie das Spiel, wenn die Gruppe
nicht unter dem Knopf hängt oder nach der Übergabe noch eine Animation
dazukommt. Neuer Lauf `blinken_dry` (106 Läufe); elf Gegenproben
schlagen an.

Von mir nicht im Client geprüft -- insbesondere nicht, ob die
Animation auf dem Träger so aussieht wie gedacht. `/reload` genügt.

## 0.168.24 -- Zwei Beobachtungen: Klassenfarbe nach dem Einladen, überschriebener Buff

Gemeldet: „ein Gruppenmitglied, Paladin, das beim Einladen außerhalb
meiner Reichweite war, wurde mit meiner Klassenfarbe gezeigt, nach
Reload hat es gepasst“ und „wenn ich einen fremden Ausdauerbuff
überschreibe, wird er nicht angezeigt -- der alte müsste vorher beendet
werden?“

- **Die Klasse kommt später.** Beim Einladen kennt der Client von
  jemandem außer Sichtweite erst nur den Token; Name und Klasse liefert
  der Server nach. Solange `UnitClassBase` nichts nennt, hat der
  Lebensbalken keine Klassenfarbe und nimmt seine eingestellte -- und
  dabei blieb es bis zum nächsten Gruppenereignis. Das Zeichen für die
  nachgelieferte Klasse ist `UNIT_NAME_UPDATE`; Blizzards eigener
  Schlachtzugsrahmen frischt darauf die Farbe auf, mit dieser
  Begründung (Blizzard_UnitFrame/Shared/CompactUnitFrame.lua:125-127).
  `Rahmen/Knopf.lua` hört es jetzt und ruft `K.Nachsehen` für die
  Knöpfe dieser Einheit: voll auffrischen, wenn die Person noch nicht
  bekannt war; sonst zwei Client-Aufrufe.
  Nicht geklärt ist, warum es gerade die EIGENE Klassenfarbe war -- der
  Rückfall ist die eingestellte Farbe des Balkens.
- **Was die Drossel verschluckt, wird nachgelesen.** Das Lernen der
  Buffs liest je Einheit höchstens einmal je Sekunde. Beim
  Überschreiben kommen zwei `UNIT_AURA` kurz nacheinander (der alte
  geht, der neue kommt); das zweite fiel in die Sekunde und wurde
  VERWORFEN. Ein Buff, dessen Kennung Sana noch nicht kannte, blieb
  ungelernt und unsichtbar bis zum nächsten `UNIT_AURA` dieser Einheit.
  Ohne den alten Buff kam nur ein Ereignis, und es ging. Jetzt merkt
  sich die Drossel die Einheit und liest nach, sobald die Sekunde um
  ist (ein OnUpdate nur für diese Zeit).
  Das erklärt die Beobachtung nur, wenn der eigene Buff eine Kennung
  hat, die Sana bis dahin nicht kannte (anderer Rang, Gruppen- statt
  Einzelzauber). War sie schon gelernt, liegt es woanders -- Blizzards
  Behälter prüft eine geänderte Aura selbst neu gegen den Filter
  (Blizzard_AuraContainerGroups.lua:150-185).

`vorgaenger_dry` 7, `luecken_dry` 3b; fünf Gegenproben schlagen an, zwei
sind gleichwertig mit dem Original.

Von mir nicht im Client geprüft. `/reload` genügt.

## 0.168.25 -- Bannbare Debuffs: Blinkdauer und Blinktiefe einstellbar

Verlangt: „das einstellbar machen“ (Tempo und Tiefe des Blinkens aus
0.168.23).

- Zwei Regler im Designer unter dem Haken „Symbol blinkt“:
  **„Blinkdauer“** -- ein Blinken hin und zurück in Zehntelsekunden,
  2 bis 30, Vorgabe 9 (0,9 s) -- und **„Blinktiefe“** -- wie weit das
  Symbol verblasst in Prozent, 10 bis 100, Vorgabe 85 (bleibt zu 15 %
  sichtbar; 100 = verschwindet ganz).
- Felder `blinkDauer` und `blinkTiefe`; die Vorgabe ist genau das
  Blinken aus 0.168.23. Beide sind Baufelder: die Animation lässt sich
  nach der Übergabe an den Aurenknopf nicht mehr ändern, also wird der
  Knopf neu gebaut. Werte außerhalb der Grenzen werden geklemmt
  (`M.BlinkMasse`).

`blinken_dry` 8; sieben Gegenproben schlagen an.

Von mir nicht im Client geprüft. `/reload` genügt.

## 0.168.26 -- Neuer Indikator: Kontrollverlust

Verlangt: „ja dann das noch mit einbauen bitte“ -- nach der Frage, ob
die beiden „Übernommen“-Indikatoren das nicht schon abdecken. Sie tun
es nicht: `UnitIsCharmed` sagt „kämpft für den Gegner“. Hier geht es
um den, der zur Gruppe gehört und gerade nichts tun kann -- betäubt,
in Furcht, verwandelt, entwaffnet, zum Schweigen gebracht.

- Neue Quelle **„Kontrollverlust“** (`kontrolle`) für die Arten Symbol,
  Text, Kasten und Rahmen. Im Designer zwei Vorgaben:
  „Kontrollverlust-Symbol“ (das Symbol des Zaubers, in der Mitte) und
  „Kontrollverlust (Rand)“ (orange). Als Text steht, was das Spiel
  dazu sagt („Betäubt“, „Furcht“).
- Die Schnittstelle ist `C_LossOfControl`
  (Blizzard_APIDocumentationGenerated/LossOfControlDocumentation.lua).
  Die Zählung je Einheit trägt keine Geheimmarke -- daran hängt
  „zeigen oder nicht“. Die Daten des Effekts können geheim sein, außer
  `priority` (NeverSecret): gewählt wird nach `priority`, wie in
  Blizzards Arena-Rahmen (CompactArenaFrame.lua:475-480); Symbol und
  Text gehen unangesehen in die Senken.
- Ereignisse `LOSS_OF_CONTROL_UPDATE` und `LOSS_OF_CONTROL_ADDED`.
- Keine Restzeit: das Dauer-Objekt nimmt nur Blizzards eigener Code.
- Ein Client ohne die Schnittstelle: der Indikator bleibt leer.

**Nicht im Client gemessen:** ob die Zählung für Gruppenmitglieder
etwas liefert. Blizzard selbst nutzt die Schnittstelle nur in der Arena
und schreibt dort „I don't think this will work any more“
(CompactArenaFrame.lua:470-471). Liefert sie nichts, bleibt der
Indikator leer -- er wirft nicht. `S.module.zustand.kontrolle` zählt,
was gefragt, gezählt, gelesen und unlesbar war.

Die Attrappe kennt `C_LossOfControl` (`welt.kontrolle`,
`welt.kontrolleGeheim`, `welt.ohneKontrolle`). Neuer Lauf
`kontrolle_dry` (107 Läufe); elf Gegenproben schlagen an.

`/reload` genügt.

## 0.168.27 -- Neue Indikatoren: Private Aura 1 und 2

**Neue Indikatoren „Private Aura 1“ und „Private Aura 2“.** Verlangt:
„dann die privaten Auren jetzt“.

Private Auren sind die Schwächungszauber der Bosskämpfe, die ein Addon
nicht lesen darf. Das Spiel zeichnet sie selbst; das Addon gibt nur
den Platz her: `C_UnitAuras.AddPrivateAuraAnchor`
(UnitAuraDocumentation.lua:40-53, die Felder in
UnitConstantsDocumentation.lua:6-21 und :32-41), so wie Blizzards
eigener Gruppenrahmen (CompactUnitFrame.lua,
`CompactUnitIndividualPrivateAuraAnchorMixin`).

- Zwei Quellen der Art Symbol, `privat` und `privat2`: die erste und
  die zweite private Aura der Einheit (`auraIndex`). Lage und Größe
  sind die des Indikators, die Abklingspirale ist an.
- Der Anker hängt am Token. Wechselt die Einheit des Knopfes oder die
  Größe, wird er entfernt und neu angelegt; sonst bleibt er stehen.
  Wird der Indikator entfernt, geht der Anker mit.
- Der Indikator selbst zeigt kein Bild; im Designer steht ein
  Fragezeichen als Platzhalter.
- Zwei Vorgaben im Designer, nebeneinander über der Mitte.

**Nachgelesen, nicht gemessen:** der Aurenbehälter, mit dem Sana
Debuffs zeigt, bekommt die privaten Auren auf beiden Clients als
zweite Quelle ohnehin (Blizzard_ManagedAuraContainer.lua:138-140 und
:159-167). Ein Debuff-Indikator ohne Kennungsliste kann sie also schon
zeigen -- mit dem neuen Indikator stünde dieselbe Aura dann zweimal
da. **Nicht im Client geprüft**; `S.module.zustand.privat` zählt, was
angelegt, entfernt und abgelehnt wurde.

Die Attrappe kennt die beiden Ankerfunktionen (`welt.privatAnker`,
`welt.ohnePrivat`, `welt.privatAblehnen`) und prüft die Argumente.
Neuer Lauf `privat_dry` (108 Läufe).

`/reload` genügt.

## 0.168.28 -- Drei kleine Zeichen: Assistent, Haupttank, Hauptassistent; DND im Status

Verlangt: „dann mach die kleinen Zeichen, könnte DND nicht in die
normale Statusleiste, wo auch AFK steht?“

- **Assistent** (`UnitIsGroupAssistant`, UnitDocumentation.lua:2023-2037),
  **Haupttank** und **Hauptassistent** (`GetPartyAssignment("MAINTANK" /
  "MAINASSIST", unit)`, in keiner Dokudatei, aber von Blizzard gerufen:
  SecureGroupHeaders.lua:306-308). Drei Quellen nach dem Muster des
  Anführers: Symbol, Kasten oder Rahmen; die Bilder sind die des
  Schlachtzugsfensters (Blizzard_RaidUI.lua:384, :391, :393), ein
  eigener Texturpfad geht vor. Der Wahrheitswert geht ungelesen in
  `SetAlphaFromBoolean`.
- Drei Vorgaben im Designer. Der Assistent sitzt auf dem Platz des
  Anführers (niemand ist beides), Haupttank und Hauptassistent teilen
  sich den Platz links daneben.
- **DND im Status**, als letzter der leichten Zustände nach AFK
  (`UnitIsDND`, ebd.:1900-1913; dasselbe Ereignis
  PLAYER_FLAGS_CHANGED). In Instanzen ist der Wert wie AFK geheim --
  dann schweigt die Anzeige.

Der Prüfinterpreter fand beim Bau einen Fehler: `wert == nil` an einem
geheimen Rückgabewert wirft; dort steht jetzt `type(wert) == "nil"`.

**Nicht im Client gemessen** -- vor allem nicht, ob
`GetPartyAssignment` in Instanzen einen Geheimwert gibt (dann trägt
ihn `SetAlphaFromBoolean`). Sana schreibt „DND“ wie „AFK“ als Kürzel.

Die Attrappe kennt `UnitIsGroupAssistant`, `GetPartyAssignment`
(`welt.zuweisung`, nil = kein Schlachtzug) und `UnitIsDND`. Neuer Lauf
`zeichen_dry` (109 Läufe); elf Gegenproben schlagen an.

`/reload` genügt.

## 0.168.29 -- Designer: der Katalog in Untermenüs

Gemeldet mit Bild: „der Katalog ist inzwischen sehr gross geworden,
der Screenshot ist WQHD, in FHD wird das nicht mehr gut darstellbar“.
60 Einträge untereinander sind höher als ein Full-HD-Bildschirm.
Gewählt aus drei Vorschlägen: Untermenüs.

- Der Katalog zeigt sieben Gruppen, jede klappt zur Seite auf: Texte,
  Leisten, Auren, Gruppe und Rollen, Zustand, Hervorhebung, Aussehen.
  Innerhalb der Gruppe bleibt es beim Alphabet.
- Die Gruppe steht am Katalogeintrag (Feld `gruppe`), die Reihenfolge
  in `D.KATALOG_GRUPPEN`. Ein Eintrag ohne bekannte Gruppe landet in
  „Weitere“, statt zu verschwinden.
- `F.Liste` kennt dafür Einträge mit dem Feld `unter` (eine Liste
  gewöhnlicher Einträge). Blizzards Weg, aus dem Leitfaden des Menüs
  (11_0_0_MenuImplementationGuide.lua:27-32): eine Elementbeschreibung,
  der man Elemente gibt, wird ein Untermenü.
- Als Sicherung rollt ein Untermenü ab 400 Einheiten Höhe
  (`SetScrollMode`, Menu.lua:227; gerollt wird erst, wenn der Inhalt
  höher ist, :1449-1456). Heute hat die größte Gruppe zwölf Einträge.

Die Menü-Attrappe kennt Untermenüs (`art = "gruppe"`, Kinder mit
`gruppe = Name`, `rollhoehe`). `designer_dry` 12b prüft das Alphabet
je Gruppe, neu 12c: Reihenfolge der Gruppen, keine leer, jede mit
Rollgrenze, keine höher als die Grenze, jeder Katalogeintrag mit
bekannter Gruppe.

**Nicht im Client geprüft.** `/reload` genügt.

## 0.168.30 -- Angetippte Gegner grau; alternative Kraft in der Ressourcenleiste

Verlangt: „gut mach das“ zu den zwei nächsten offenen Indikatoren.

**Angetippte Gegner.** Ein Gegner, den ein anderer zuerst getroffen
hat, wird grau -- überall, wo „Reaktionsfarbe (NPC)“ angehakt ist, und
VOR Gesinnung und Bedrohungsregel. Blizzards Regel
(CompactUnitFrame.lua:561-563 und :675, TargetFrame.lua:326-327):
`not UnitPlayerControlled(unit) and UnitIsTapDenied(unit)`, das Grau
0.5 des Zielfensters. Kein eigener Haken. Die Klassenfarbe geht weiter
vor; ein Client ohne eine der beiden Abfragen färbt nie grau.

**Alternative Kraft.** Die Sonderleiste mancher Bosskämpfe erscheint
an der Stelle der gewöhnlichen Ressource, nach Blizzards Regel für den
Gruppenrahmen (CompactUnitFrame.lua:741-748):
`barInfo and barInfo.showOnRaid and (UnitInParty or UnitInRaid)`.
Dann fragt der Balken Typ 10 (`ALTERNATE_POWER_INDEX`,
UnitPowerBarAlt.lua:1) und trägt Blizzards Farbe 0.7/0.7/0.6
(CompactUnitFrame.lua:773-775) -- vor Klassen- und Eigenfarbe, damit
man den Wechsel sieht. Neue Ereignisse UNIT_POWER_BAR_SHOW und
UNIT_POWER_BAR_HIDE. Der Ressourcentext bleibt bei der gewöhnlichen
Ressource.

**Nicht im Client gemessen.**

Die Attrappe kennt `GetUnitPowerBarInfo` (`welt.altKraft`,
`welt.ohneAltKraft`), `UnitInParty`, `UnitInRaid` und merkt den
gefragten Krafttyp. Neuer Lauf `altkraft_dry`, `reaktion_dry`
Abschnitt 9 (110 Läufe).

`/reload` genügt.

## 0.168.31 -- Behoben: Begleiter, Tanks und eigene Fenster erbten nach dem Preset den Klickzauber nicht

Gemeldet: „das Vererben der Klickzauber von Gruppe auf Begleiter
scheint nicht zu funktionieren, es wird zwar angezeigt, was vererbt
wurde, aber die Klickzauber funktionieren nicht“.

**Gemessen am Client:** die fünf Knöpfe von „gruppenbegleiter“ trugen
auf Links `target`, die der Gruppe das Makro. **Gelesen in den
gespeicherten Einstellungen:** bei „gruppenbegleiter“ der Merker
`klickGelegt`, aber keine Vererbung; bei „gruppentanks“ `erbeGelegt`
mit Aussehen und Vorlage, ohne Klick; bei „eigen1“ eine leere
Erbtabelle. Das aktive Profil war das mitgelieferte Preset.

**Der Grund:** beim Schreiben eines Presets flog mit der Klickbelegung
(zu Recht, sie nennt Zauber einer Klasse) auch die Klick-VERERBUNG
hinaus (`P.PresetSchreiben`, `Werkzeug-preset.lua`). Die Merker
blieben. Wer das Preset lud, hatte Fenster, die sich für eingerichtet
hielten und doch nur die zwei Vorgabezeilen trugen. Im Prüfgerüst mit
den echten Einstellungen nachgestellt.

- Presets behalten die Klick-Vererbung; nur die Belegung bleibt
  draußen.
- Das mitgelieferte Preset (`Kern/Preset.lua`) trägt sie für
  „gruppenbegleiter“, „gruppentanks“ und „eigen1“ -- von Hand
  nachgetragen, die Datei ist sonst erzeugt.
- `Sp.KlickErbeHeilen` repariert beim Laden EINMAL (Merker
  `klickErbeGeheilt`), und nur, wo nichts dagegen spricht: das Fenster
  ist eines, dem Sana die Vererbung von sich aus legt, es gilt als
  eingerichtet, es erbt den Klick nicht, und seine eigene Liste ist
  noch genau die zwei Vorgabezeilen. Eine eigene Belegung bleibt; wer
  das Erbe danach löst, bekommt es nicht zurück.
- Der einzelne Unitframe „Begleiter“ erbt den Klick nicht von selbst
  und wird nicht angefasst -- das stellt man auf der Seite Vererbung
  ein.

`profil_dry` 13d und 14b prüfen jetzt, dass die Vererbung im Preset
STEHT. Neuer Lauf `klickerbe_dry` (111 Läufe).

**Nicht im Client geprüft.** `/reload` genügt.

## 0.168.32 -- Die Indikatoren komplettiert: Totems, Sprachchat, Ehrenstufe, Kampfzahlen, Fahrzeugzeichen, Pings

Verlangt: „dann bitte jetzt die Indikatoren komplettieren“.

**Vier neue Arten von Quellen** (Module/Zustand.lua, Abschnitt 22),
mit sieben Vorgaben im Designer:

- **Totem 1 bis 4** (Symbol): `GetTotemInfo(slot)`
  (TotemDocumentation.lua:59-80), wie Blizzards eigene Leiste
  (TotemFrame.lua:29-31), die am Spielerfenster hängt und mit ihm
  verschwindet. Nur am eigenen Charakter. Bild und Wahrheitswert gehen
  ungelesen durch. **Ohne Restzeit**: die Zahl wäre im Kampf geheim,
  und eine Abklinguhr aus einem Dauerobjekt darf nur Blizzards eigener
  Code stellen.
- **Sprachchat-Symbol** (Symbol, Kasten, Rahmen): wer gerade spricht.
  `VOICE_CHAT_CHANNEL_MEMBER_SPEAKING_STATE_CHANGED` nennt Mitglied und
  Kanal; `C_VoiceChat.GetMemberGUID` (VoiceChatDocumentation.lua:
  261-275) führt zur Einheit. Was nicht lesbar ist, wird nicht gemerkt.
- **Ehrenstufe** (Text): `UnitHonorLevel`; 0 ist leer, ein Geheimwert
  geht ungelesen in den Text.
- **Kampfzahlen** (Text): Schaden, Heilung, „Verfehlt“ ... kurz
  eingeblendet, Farben und Wörter wie Blizzards Zahlen am Porträt
  (CombatFeedback.lua:24-95, `UNIT_COMBAT`). Ausgeblendet mit einer
  Animation, nicht mit einer Uhr; ohne Animationsgruppe wird nichts
  gezeigt.

**Fahrzeug.** Die Rolle hört jetzt auf UNIT_ENTERED_VEHICLE und
UNIT_EXITED_VEHICLE: Blizzards Auskunft gibt im Fahrzeug das
Fahrzeugzeichen statt der Rolle (UnitFrameUtil.lua:243-244); bis dahin
blieb die Rolle stehen, bis sich die Gruppe änderte. **Nicht gebaut:**
dass das Unitframe im Fahrzeug Gesundheit und Kraft des FAHRZEUGS
zeigt -- dafür müsste jeder Knopf eine Anzeige-Einheit neben seiner
Klick-Einheit führen.

**Pings.** Der Knopf entsteht zusätzlich aus Blizzards
`PingableUnitFrameTemplate` (PingAttributes.xml:17) und ist damit
Ping-Ziel -- wie Blizzards eigene Unitframes und oUF (ouf.lua:848).
Dazu Blizzards Ping-Zeichen (`UnitPingIconFrameTemplate`), das selbst
auf die Ping-Ereignisse hört; Sana sagt nur, ob die GUID passt. Wirft
der Bau mit der Vorlage, entsteht der Knopf wie bisher.

**Nicht gebaut: die Stufen aufgeladener Zauber.** Sanas Zauberbalken
kennt aufgeladene Zauber noch gar nicht (keine EMPOWER-Ereignisse);
die Stufenmarken brauchten ausserdem Rechnung mit Zeiten, die geheim
sein dürfen. Das ist ein eigener Umbau am Zauberbalken und nur mit
einem Rufer auf Midnight zu prüfen.

Der Prüfinterpreter fand beim Bau wieder einen Fehler: `a and b or c`
auf einer GUID, die geheim sein darf.

Die Attrappe: `GetTotemInfo`, `UnitHonorLevel`, `C_VoiceChat`,
`CombatFeedbackText`, die zwei Ping-Vorlagen (`welt.ping`) -- und
Vorlagenlisten mit Komma zählen jetzt je Vorlage. Neue Läufe
`rest_dry` und `ping_dry` (113 Läufe).

**Nicht im Client geprüft.** Neue Dateien gibt es nicht; `/reload`
genügt.

## 0.168.33 -- Zauberleiste: aufgeladene Zauber mit Stufenmarken

Verlangt: „naja wir deployen ja auch für Midnight“ -- zu den zwei
Indikatoren, die nach 0.168.32 offen waren. Dies ist der erste.

Bis hierher kannte die Zauberleiste aufgeladene Zauber nicht: keines
der drei EMPOWER-Ereignisse war angemeldet, der Wächter fand den
Zauber erst nach bis zu einer Sekunde und zeigte ihn als Kanal, der
sich LEERT.

- **Ereignisse:** UNIT_SPELLCAST_EMPOWER_START, _UPDATE, _STOP. Sie
  kommen wie ein Kanal -- Blizzard liest aufgeladene Zauber über
  `UnitChannelInfo` (CastingBarFrame.lua:365-366).
- **Erkannt** an `numEmpowerStages`, der zehnten Rückgabe, NeverSecret
  (UnitDocumentation.lua:891).
- **Das Dauerobjekt** ist `UnitEmpoweredChannelDuration(unit, true)`
  -- mit der Haltezeit am Ende, wie Blizzards Balken sie aufschlägt
  (CastingBarFrame.lua:378-381).
- **Gefüllt, nicht geleert** (Blizzard: reverseChanneling).
- **Stufenmarken** an den Grenzen der Stufen, aus
  `UnitEmpoweredStagePercentages` (UnitDocumentation.lua:1174-1190).
  OHNE BREITENRECHNUNG: je Marke trägt ein unsichtbarer StatusBar den
  Anteil, der Strich hängt am rechten Rand seiner Fülltextur. Der
  Massstab steht nicht in der Doku, darum ist das Maximum die Summe
  aller Anteile. Sind die Anteile nicht zu rechnen (geheim), läuft
  der Balken ohne Marken.
  Gefragt wird VOR dem Rechnen (`W.Lesbar`): der erste Entwurf fing
  den Wurf mit einem pcall, und das Prüfgerüst hat ihn zu Recht rot
  gemeldet -- angefasst ist ein Geheimwert auch dann.

**Nicht im Client geprüft** -- vor allem nicht, in welche Richtung das
Dauerobjekt den Balken führt. Auf Forever gibt es keine aufgeladenen
Zauber; dort ändert sich nichts.

**Weiter offen: die Fahrzeug-Anzeige.** Blizzards Gruppenrahmen setzt
im Fahrzeug das Attribut „unit“ auf das Fahrzeug
(CompactUnitFrame.lua:505-509) -- das darf ein Addon im Kampf nicht.
Bliebe die reine Anzeige; dafür müsste auch der Aurenbehälter mitten
im Kampf die Einheit wechseln (`SetUnit`), und ob das geht, ist nicht
belegt.

Die Attrappe kennt die zwei Funktionen (`welt.aufgeladen`,
`welt.ohneAufgeladen`, `welt.anteileGeheim`). Neuer Lauf
`aufgeladen_dry` (114 Läufe).

`/reload` genügt.
