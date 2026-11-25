--[[
Vorlagen: Rahmenmasse und die Liste der Indikatoren, je Rahmen.

SIEBEN Vorlagen, seit 0.16.0 -- eine je Rahmen aus Sp.RAHMEN:
"spieler", "ziel", "zielziel", "fokus", "begleiter", "gruppe",
"gruppenziel". Bis 0.9.3 waren es zwei ("charakter" für alle fünf
Einzelrahmen gemeinsam und "gruppe"), und damit liess sich der
Zielrahmen nicht anders legen als der Spielerrahmen. Der Nutzer wollte
genau das. Seit 0.9.4 sind es so viele, wie es Rahmen gibt.

KEINE WANDERUNG FUER DIE SIEBTE, UND DAS IST GEMESSEN. Eine Datenbank
aus 0.15.0 hat sechs Vorlagen und die siebte nicht -- sie fällt aber
von selbst an, und zwar NICHT durch Sp.Auffuellen (das läuft über
SanaDB["rahmen"] und fasst SanaDB["vorlagen"] nie an), sondern durch
V.Holen weiter unten: es legt db["vorlagen"][art] an, wenn der Eintrag
fehlt, füllt MASSE hinein und setzt den Merker "eingerichtet". V.Laden
ruft V.Holen zu PLAYER_LOGIN für JEDE Art aus V.ARTEN, und V.ARTEN
leitet sich aus Sp.RAHMEN ab. Es gibt also keinen alten Schlüssel, der
umzuziehen wäre, und keinen Zustand, in dem die siebte Vorlage fehlt.
Wer hier nach einer Wanderung sucht, sucht umsonst; das steht hier,
damit der nächste nicht sucht. Pruefung/gruppenziel_dry.lua faehrt es
auf einer Datenbank mit genau den sechs alten Vorlagen.

Keine Vorlage je Gruppengröße und keine frei benannten: der Vorrat an
Vorlagen IST die Liste der Rahmen. Wer 25 Vorlagen pflegen muss,
pflegt keine -- sechs sind so viele, wie es Rahmen gibt, und keine
mehr.

DIE VORLAGENART IST DER RAHMENSCHLUESSEL. Beides ist derselbe
Schlüsselraum, und darum gibt es dafür nur EINEN Begriff. "art" heißt
in dieser Datei weiter so, weil V.FELDER eine Feldart kennt und
V.Indikatoren(art) überall so gerufen wird; gemeint ist aber immer ein
Rahmen. Das Feld knopf.art ("charakter"/"gruppe") ist dafür weggefallen
-- siehe Rahmen/Knopf.lua.

Hier werden Nutzereingaben geprüft, nicht in der Oberfläche: der
Designer schickt her, was jemand getippt hat, und bekommt true oder
false. V.FELDER ist dabei beides -- Prüfregel und die Beschreibung,
aus der der Designer seine Felder baut.

Der Kern kennt die Rahmenmodule nicht. Darum ruft V.Geaendert nur seine
Hörer und niemals K.AlleAuffrischen -- dieselbe Richtung wie bei
Kern/Verschieben.Nachtragen.
]]
local _, S = ...
local V = {}
S.kern.vorlage = V

local Sp = S.kern.speicher
local W = S.kern.werte

-- Lückenlose Liste: der Designer läuft mit ipairs darüber.
--
-- Die Arten SIND die sechs Rahmen. Abgeschrieben wird die Liste nicht,
-- sie wird KOPIERT -- eine zweite Liste von Hand wäre die nächste, die
-- beim Hinzufügen eines Rahmens vergessen wird. Eine Kopie und nicht
-- dieselbe Tabelle, damit ein Aufrufer, der hier etwas anhängt, nicht
-- still Sp.RAHMEN verändert.
local ARTEN_RUECKFALL =
    {"spieler", "ziel", "zielziel", "fokus", "begleiter", "gruppe",
     "gruppenziel", "gruppenbegleiter", "gruppentanks", "boss"}

V.ARTEN = {}
for i, rahmen in ipairs((Sp and Sp.RAHMEN) or ARTEN_RUECKFALL) do
    V.ARTEN[i] = rahmen
end

local ANKER = {
    "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT",
    "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT",
}

-- Je Feld eine Beschreibung. "kennung" steht absichtlich NICHT hier:
-- sie ist die Identität eines Eintrags, nicht eine Eigenschaft.
-- V.Setzen weist sie darum ab -- umbenennen heißt entfernen und neu
-- hinzufügen, dann bleibt die Eindeutigkeit an einer Stelle.
-- FUENF ARTEN SEIT 0.20.0. "auren" ist die einzige, die am echten
-- Knopf NICHT von Rahmen/Indikator.lua gebaut wird: dort entsteht ein
-- AuraContainer, und den baut Module/Auren.lua. In der Vorschau des
-- Designers ist es ein Raster aus Kästchen in Symbolgroesse --
-- genug, um Lage und Größe mit der Maus zu stellen, und ohne die
-- Frage, ob ein Behälter in einem ungeschützten Vorschaurahmen
-- taugt. Die drei Quellen dazu ("aurenBuffs", "aurenDebuffs",
-- "aurenEntfernbar") melden sich wie jede andere an; sie stehen darum
-- NICHT in der Liste unten.
V.FELDER = {
    {name = "art",         art = "auswahl",
     werte = {"text", "symbol", "kasten", "rahmen", "auren",
              "faehigkeiten", "heilvorschau", "ressourcen", "punkte",
              "lebensbalken"}},
    -- Die Quellenliste wird beim Laden aus S.rahmen.indikator.QUELLEN
    -- nachgezogen (siehe QuellenNachziehen weiter unten). Module
    -- können Quellen anmelden; stünden sie nur dort und nicht hier,
    -- wiese V.Setzen sie ab und der Designer könnte sie nicht
    -- speichern.
    {name = "quelle",      art = "auswahl", werte = {"fest", "name", "leben", "kraft", "klasse"}},
    {name = "wert",        art = "text"},
    {name = "anker",       art = "auswahl", werte = ANKER},
    {name = "x",           art = "zahl", min = -600, max = 600},
    {name = "y",           art = "zahl", min = -600, max = 600},
    {name = "breite",      art = "zahl", min = 0, max = 600},   -- 0: selbst bemessen
    {name = "hoehe",       art = "zahl", min = 0, max = 600},
    {name = "schrift",     art = "text"},
    -- Die Schriftgröße, UNABHAENGIG vom Schriftobjekt. Ein
    -- Schriftobjekt bringt seine Größe mit; bis 0.9.3 war sie damit
    -- fest, und Oberflaeche/Schriftwahl.lua hat ausdrücklich
    -- vermerkt, dass eine eigene Größe ein zweites Feld wäre. Das ist
    -- dieses Feld.
    --
    -- 0 heißt "Größe des Schriftobjekts" -- und nicht "unsichtbar".
    -- Darum ist 0 auch die Vorgabe und darum ist das Minimum 0:
    -- jeder Eintrag, der dieses Feld nicht hat (alles, was vor 0.9.4
    -- gelegt wurde), sieht damit unverändert aus.
    {name = "schriftGroesse", art = "zahl", min = 0, max = 64},
    {name = "ausrichtung", art = "auswahl", werte = {"LEFT", "CENTER", "RIGHT"}},
    -- EINKUERZEN (0.72.0). Gemeldet war: "die Namen von NPC sind
    -- teilweise sehr lang und werden nicht abgeschnitten".
    --
    -- Nur fuer die Art "text", und mit der Vorgabe AUS: ein Text, der
    -- bisher ueber den Knopf hinausragen durfte, soll das nach einem
    -- Spielstart nicht ploetzlich nicht mehr duerfen.
    {name = "einkuerzen", art = "auswahl", werte = {true, false}},
    {name = "farbe",       art = "farbe"},
    -- DIE FLAECHE WIRD DER HINTERGRUND (0.63.0).
    --
    -- Verlangt: "den Hintergrund ebenfalls als Indikator anlegen".
    -- Gemessen hat sich dabei gezeigt, dass Sana das fast schon kann:
    -- eine Flaeche mit Breite 0 und Hoehe 0 fuellt den ganzen Knopf,
    -- seit 0.56.0 laesst sie sich nach ganz unten schichten. Was
    -- fehlte, waren diese fuenf Felder -- und darum ist daraus KEINE
    -- elfte Art geworden, sondern die vorhandene hat gelernt, was ihr
    -- fehlte. So gewaehlt vom Nutzer ("Flaeche erweitern"); zwei Arten
    -- fuer fast dasselbe waeren zwei Wege.
    --
    -- SIE GELTEN NUR FUER DIE ART "kasten". V.Pruefen schert sich
    -- nicht darum -- ein Feld steht jedem Eintrag offen --, aber der
    -- Designer zeigt sie nur dort, und Rahmen/Indikator liest sie nur
    -- dort.
    {name = "kastenRadius", art = "zahl", min = 0, max = 16},
    {name = "randAn",      art = "auswahl", werte = {true, false}},
    -- BIS 8 SEIT 0.123.1: auch die Linie eines Rahmens nimmt das Feld,
    -- und eine Warnung darf kräftiger sein als ein Flächenrand.
    {name = "randDicke",   art = "zahl", min = 1, max = 8},
    {name = "randFarbe",   art = "farbe"},
    -- DER FEINE RAHMEN DES AKZENTRANDS (0.110.0): ein gerendertes
    -- Metallband statt der einfarbigen Linie, an Leisten und Flächen.
    -- "" heisst Linie. Namen wie in S.kern.aussehen.FEINRAHMEN.
    {name = "randZier",    art = "auswahl",
        werte = {"", "Stahl", "Gold", "Eisen", "Silber"}},
    -- DER ZIERRAHMEN (0.109.0): ein gerenderter Rahmen statt der vier
    -- Linien, nur an der Art "rahmen". "" heisst keiner. Die Namen sind
    -- die Dateinamen in Media/Zier (S.kern.aussehen.ZIERRAHMEN).
    {name = "zierrahmen",  art = "auswahl",
        werte = {"", "Stahl", "Gold", "Bronze", "Eisen", "Silber", "Stein",
            "Goldkette", "Blattkette", "Holzleisten", "Messingprofil",
            "Bronzefries"}},
    -- Der Schatten liegt UNTER der Flaeche und folgt ihrem Radius --
    -- dieselbe Technik, die Module/Grund bis 0.62.0 fuer den ganzen
    -- Knopf benutzt hat (A.Schatten in Kern/Aussehen).
    -- "schatten" und "schattenStaerke" heissen hier genauso wie im
    -- Abschnitt rahmen[<r>].aussehen, aus dem sie kommen -- und das
    -- ist kein Konflikt: ein Indikatoreintrag und ein Rahmenabschnitt
    -- sind getrennte Tabellen. Ein ausweichender Name waere ein Haken,
    -- den spaeter jemand suchen muesste.
    {name = "schatten",    art = "auswahl", werte = {true, false}},
    {name = "schattenStaerke", art = "zahl", min = 10, max = 200},
    -- Eigenes Feld statt Quelle "klasse": nur so kann ein Textindikator
    -- den Namen zeigen UND klassenfarben sein.
    {name = "klassenfarbe", art = "auswahl", werte = {true, false}},
    -- EIGENE SCHRIFTFARBE JE KLASSE (0.168.0), nur Textindikatoren:
    -- "PRIEST=0.10,0.10,0.10;MAGE=..." -- Rahmen/Indikator,
    -- I.KlassenFarben. Als Text wie unterBuffs: ein Feld, das eine
    -- Tabelle trüge, kennt die Vorlage nicht. Leer heißt: keine.
    {name = "klassenFarben", art = "text"},
    -- REAKTIONSFARBE, seit 0.46.0. Was Blizzard in den eigenen
    -- Gruppenrahmen tut (CompactUnitFrame_UpdateName): ein NPC wird
    -- nach seiner Gesinnung gefärbt -- freundlich grün, neutral
    -- gelb, feindlich rot -- und ein Mob, der jemanden im Kampf hat,
    -- rot. Steht NEBEN klassenfarbe und nicht statt ihr: die Klasse
    -- geht vor, so wie drueben auch, und ein NPC hat keine.
    {name = "reaktionsfarbe", art = "auswahl", werte = {true, false}},
    -- DIE FELDER DES PORTRAITS, seit 0.47.0.
    --
    -- Sie stehen hier bei den allgemeinen und nicht bei einer Art: das
    -- Portrait ist keine eigene Indikatorart, sondern eine QUELLE der
    -- Art "symbol" (zwei davon, siehe Module/Portrait). Der Designer
    -- zeigt sie darum nach der Quelle, nicht nach der Art.
    --
    -- "weich" nimmt Sanas RundNN-Masken mit dem Radius darunter,
    -- "rund" Blizzards Kreismaske -- die ist bei jeder Kantenlaenge
    -- ein Kreis, Sanas erst bis 32 Einheiten. Begründung in
    -- Kern/Aussehen.A.Teilmaske.
    {name = "portraitForm",  art = "auswahl",
     werte = {"eckig", "weich", "rund"}},
    {name = "portraitRadius", art = "zahl", min = 0, max = 16},
    -- Zoom in Prozent je Seite. Er gilt nur für das EINHEITENBILD:
    -- beim Klassensymbol ist der Ausschnitt durch CLASS_ICON_TCOORDS
    -- belegt, und ein Zoom darauf schnitte Nachbarklassen an.
    {name = "portraitZoom",  art = "zahl", min = 0, max = 30},
    -- Entfaerben. SetDesaturated trägt
    -- SecretArguments = "AllowedWhenTainted", nimmt also sogar einen
    -- Geheimwert; gelesen werden muss hier trotzdem, weil zwei
    -- Bedingungen zu VERKNUEPFEN sind und ein oder auf einem
    -- Geheimwert wirft. UnitIsDeadOrGhost und UnitIsConnected tragen
    -- beide keine Geheimmarke.
    {name = "portraitGrauTot",     art = "auswahl", werte = {true, false}},
    {name = "portraitGrauOffline", art = "auswahl", werte = {true, false}},
    -- DREI SEIT 0.28.0. Die mittlere ist der Platz einer Kopfleiste:
    -- über den Balken, unter den Texten. Dieselbe Liste steht in
    -- Rahmen/Indikator.I.EBENEN -- Kern/Vorlage lädt VOR jener Datei
    -- und kann sie nicht lesen, darum prüfen die Trockenläufe, dass
    -- die beiden gleich sind.
    {name = "ebene",       art = "auswahl",
     werte = {"flaeche", "mitte", "ueber"}},
    -- Als Auswahl und nicht als eigene Feldart: zwei Werte sind eine
    -- Auswahl wie jede andere.
    {name = "an",          art = "auswahl", werte = {true, false}},

    -------------------------------------------------
    -- DIE FELDER DER FUENFTEN ART, seit 0.20.0
    --
    -- Sie gelten nur für art == "auren". Dass sie auf einem
    -- Textindikator mitstehen, ist kein Versehen: V.NeuerEintrag MUSS
    -- jeden Schlüssel setzen (Regel 9 und der Fund "klassenfarbe"),
    -- sonst besteht ein Eintrag V.Pruefen nicht in jedem Feld. Der
    -- Designer blendet aus, was zur Art nicht passt -- er blendet es
    -- nicht ab, er legt es weg.
    --
    -- WARUM NICHT breite/hoehe FUER DIE SYMBOLGROESSE. Ein
    -- Aurenbehälter bemisst sich SELBST nach seinem Inhalt (SetSize
    -- darauf wirft). Einstellbar ist die Größe EINES Symbols, und
    -- die geht in die Auslegung (elementWidth/elementHeight) bzw. in
    -- die Größe des Platzes. breite/hoehe bleiben bei einem
    -- Aurenindikator also ungenutzt und auf 0.
    {name = "symbolGroesse", art = "zahl", min = 8, max = 64},
    {name = "abstand",     art = "zahl", min = 0, max = 20},
    -- 0 heißt "unbegrenzt" und nicht "keines": SetAuraGroupMaxFrameCount
    -- bekommt den Wert nur, wenn er über 0 liegt. Ohne diese Grenze
    -- deckt ein Pull mit zwanzig Schwaechungen den halben
    -- Schlachtzugsrahmen zu.
    {name = "maxZahl",     art = "zahl", min = 0, max = 40},
    -- FUELLRICHTUNG UND UMBRUCH (0.166.0), Module/Auren.Fluss. Der
    -- erste Wert ist die Vorgabe: nach rechts und nach unten, wie der
    -- Behälter des Clients von sich aus auslegt. jeLinie 0 heißt
    -- "bis zum Rand des Unitframes", wie bisher.
    {name = "wachstum",    art = "auswahl",
     werte = {"rechtsunten", "linksunten", "rechtsoben", "linksoben"}},
    {name = "jeLinie",     art = "zahl", min = 0, max = 20},
    -- Nur eigene Stärkungen (Filter "HELPFUL|PLAYER") oder alle
    -- hilfreichen ("HELPFUL"). Nachziehbar über
    -- SetAuraGroupFilterString.
    {name = "nurEigene",   art = "auswahl", werte = {true, false}},
    {name = "laufzeit",    art = "auswahl", werte = {true, false}},
    {name = "stapel",      art = "auswahl", werte = {true, false}},
    {name = "wischer",     art = "auswahl", werte = {true, false}},
    -- WIE EIN BUFF AUSSIEHT (0.115.0), nur fuer die Quelle "aurenBuffs":
    -- das Zaubersymbol (wie bisher), eine Farbflaeche, ein Farbverlauf
    -- oder eine von fuenf Formen. EIN Feld und nicht zwei ("Art" und
    -- "Form"): eine zweite Liste, die nur bei einem Wert der ersten
    -- etwas bedeutet, waere ein Regler ohne Wirkung. Die Farbe steht im
    -- Feld "farbe" wie bei jeder Art (Regel 11). Die fuenf Formnamen
    -- stehen auch in Kern/Aussehen.AURENFORMEN -- ein Trockenlauf
    -- haelt beide gleich.
    {name = "darstellung", art = "auswahl",
     werte = {"symbol", "flaeche", "verlauf",
              "quadrat", "kreis", "raute", "dreieck", "stern"}},
    -- Ein schmaler Balken am unteren Rand des Buffs, der mit der
    -- Restzeit schrumpft (SetDurationBar, Blizzard fuellt ihn).
    {name = "restBalken",  art = "auswahl", werte = {true, false}},
    -- DIE EIGENEN ZAUBER EINES BUFF-INDIKATORS (0.116.0): je Zauber
    -- eine eigene Darstellung und Farbe. ALS TEXT wie die Blockliste,
    -- "Name=darstellung=rrggbb", mit ";" getrennt, in der Reihenfolge,
    -- in der sie stehen sollen. Rahmen/Indikator.AurenUnter liest ihn.
    {name = "unterBuffs",  art = "text"},
    -- Ob die Buffs OHNE eigenen Eintrag dahinter weiter erscheinen.
    -- Wirkt nur, wenn es eigene Zauber gibt.
    {name = "restBuffs",   art = "auswahl", werte = {true, false}},
    -- ZAUBERKENNUNGEN ALS TEXT, nicht als Karte. Zwei Gründe: V.Pruefen
    -- kennt vier Feldarten und eine fuenfte nur für diese beiden
    -- Felder wäre Aufwand ohne Gewinn, und der Nutzer tippt sie
    -- ohnehin als Liste. Module/Auren.lua liest die Zahlen heraus und
    -- sagt im Bericht, wie viele es verstanden hat.
    --
    -- UND ZWEI GETRENNTE FELDER, jedes mit EINER Bedeutung:
    -- includeSpellIDs ist auf hilfreichen Auren eines Gruppenmitglieds
    -- erlaubt, auf schädlichen NICHT -- dort weist
    -- DoesAuraPassCandidateFilters alles ab und die Gruppe bleibt leer
    -- (Blizzard_AuraContainerUtil.lua:106). excludeSpellIDs dagegen
    -- trägt auch auf Schwaechungen, aber nur für NeverSecret-Zauber
    -- (Lärm wie Sättigung) -- genau dafür ist es da
    -- (Blizzard_AuraContainerUtil.lua:63-68, Kommentar).
    {name = "kennungen",   art = "text"},
    {name = "ausKennungen", art = "text"},
    -- DIE BLOCKLISTE DER BUFF-INDIKATOREN (0.102.0): Buffnamen, mit
    -- ";" getrennt. NAMEN und nicht Kennungen: ein Buff hat je Rang
    -- eine eigene Kennung, und wer "Mal der Wildnis" nicht sehen will,
    -- meint alle Ränge. Module/Auren macht daraus Kennungen.
    {name = "ausNamen", art = "text"},
    -- AUSNAHMEN VON "NUR EIGENE" (0.103.0): Buffnamen, mit ";"
    -- getrennt, die der Indikator auch dann zeigt, wenn ein anderer
    -- sie gewirkt hat.
    {name = "auchFremde", art = "text"},
    -- DIE SECHS ENTFERNARTEN, jede als eigenes Feld. Regel 9 woertlich:
    -- jede Art steht ausdrücklich da, auch die ausgeschalteten. Eine
    -- Karte in EINEM Feld brauchte eine fuenfte Feldart in V.Pruefen,
    -- und ein fehlender Schlüssel darin wäre genau der Fehler, den
    -- Regel 9 beschreibt. Die Namen sind die englischen der API --
    -- sie gehen unverändert als includeDispelTypes an den Behälter.
    {name = "entfernMagic",   art = "auswahl", werte = {true, false}},
    {name = "entfernCurse",   art = "auswahl", werte = {true, false}},
    {name = "entfernDisease", art = "auswahl", werte = {true, false}},
    {name = "entfernPoison",  art = "auswahl", werte = {true, false}},
    {name = "entfernBleed",   art = "auswahl", werte = {true, false}},
    {name = "entfernEnrage",  art = "auswahl", werte = {true, false}},
    -- DIE FLUT (0.40.0): der Charakterknopf färbt sich in der
    -- Artfarbe ein, von unten nach oben auslaufend. Zwei Felder, weil
    -- es zwei Fragen sind -- ob überhaupt, und wie stark.
    --
    -- "flut" STEHT AUSDRUECKLICH AUF false. Regel 9: eine Vorgabe,
    -- die "aus" heißt, muss dastehen -- sonst machte Auffüllen aus
    -- "steht nicht da" ein "an", und wer die Einfaerbung nie wollte,
    -- bekäme sie beim nächsten Anmelden.
    --
    -- DIE STAERKE IST 0..100 wie glanzStaerke und schattenStaerke --
    -- dieselbe Einheit wie überall in Sana. Sie geht als ALPHA der
    -- Farbe in die Karte (Module/Dispelbilder.FlutFarben) und
    -- multipliziert dort die Rampe aus der Datei.
    {name = "flut",        art = "auswahl", werte = {true, false}},
    -- DAS SYMBOL BLINKT (0.168.23), am Platz "Entfernbar"
    -- (Module/Auren.lua, BlinkGruppe). Steht ausdrücklich auf false,
    -- wie "flut" -- Regel 9.
    {name = "blinken",     art = "auswahl", werte = {true, false}},
    -- Einstellbar seit 0.168.25: ein Blinken hin und zurück in
    -- Zehntelsekunden, und wie weit das Symbol verblasst in Prozent.
    {name = "blinkDauer",  art = "zahl", min = 2, max = 30},
    {name = "blinkTiefe",  art = "zahl", min = 10, max = 100},
    {name = "flutStaerke", art = "zahl", min = 0, max = 100},
    -- DIE SPIELART DER FLUT (0.65.0): "verlauf" wie seit 0.40.0 oder
    -- "flach" -- ganzer Knopf in einer Farbe, Deckung aus
    -- flutStaerke. Verlangt war beides zur Wahl.
    --
    -- "verlauf" IST DIE VORGABE, damit eine bestehende Vorlage sich
    -- nicht veraendert: wer flut angehakt hat, hat den Gradienten
    -- gemeint, den es damals allein gab.
    {name = "flutArt", art = "auswahl", werte = {"verlauf", "flach"}},
    -- DIE REICHWEITE DER RAMPE (0.65.2): wie weit die Einfaerbung
    -- nach oben reicht. 0 ist die ganze Rampe wie seit 0.40.0, 100
    -- zeigt nur noch ihren kraeftigen unteren Teil ueber den ganzen
    -- Knopf. Begruendung ganz in Module/Dispelbilder.OberkanteFuer.
    {name = "flutHoehe", art = "zahl", min = 0, max = 100},

    -- DIE AGGROANIMATION (0.66.0)
    --
    -- Verlangt: "fuer den Aggroindikator moechte ich Animationen in
    -- der Flaeche einstellen koennen zum einen ein blinken und zum
    -- anderen der pulsierende Effekt den wir im Vorgänger eingebaut mit
    -- der Moeglichkeit Animationen auch zu drehen damit sie auch
    -- vertikal laufen koennen".
    --
    -- DIE VIER ARTEN SIND DIE DES VORGÄNGERS (Indicators/Built-in.lua,
    -- Abschnitt "aggro blink"): blink, pulse, scanner, scannerV. Die
    -- TECHNIK ist von dort geholt, nicht die Datei -- in Sanas
    -- Begriffen neu gebaut, mit Sanas Wertebereichen.
    --
    -- "AUS" IST DIE VORGABE und steht als erster Wert: eine Vorlage,
    -- die bisher nicht blinkte, soll es nach dem Laden auch nicht
    -- tun (Regel 9).
    {name = "aggroEffekt", art = "auswahl",
        werte = {"aus", "blinken", "pulsieren", "lauflicht",
                 "lauflichtSenkrecht"}},
    -- TEMPO IN PROZENT, wie im Vorgänger: 100 ist die Grundgeschwindigkeit
    -- der jeweiligen Art, 200 doppelt so schnell. Nicht in Sekunden,
    -- weil jede Art ihre eigene Grunddauer hat und eine Sekundenzahl
    -- dann je Art etwas anderes hiesse.
    {name = "aggroTempo", art = "zahl", min = 25, max = 300},
    -- GLEICHTAKT (0.66.0): laufen alle Rahmen phasengleich? Ueber
    -- Blizzards SyncedAnimGroupTemplate. Ohne ihn startet jeder
    -- Rahmen bei seinem eigenen OnShow, und vierzig Knoepfe pulsen
    -- gegeneinander -- das ist der Zustand, den der Vorgänger heute hat.
    {name = "aggroGleichtakt", art = "auswahl", werte = {true, false}},
    -- DAS ZZZ DER QUELLE "erholt" (0.75.1): bewegt oder stehend.
    -- BEWEGT IST DIE VORGABE -- so kam es in 0.75.0, und ein Eintrag,
    -- der schon liegt, soll nach dem Laden nicht stehenbleiben.
    {name = "erholtBewegt", art = "auswahl", werte = {true, false}},
    -- Der Statustext zeigt, wie lange ein Zustand schon gilt (0.120.0):
    -- "Tot 1:23". Nur für die Quelle "status" als Text.
    {name = "zustandDauer", art = "auswahl", werte = {true, false}},

    -- DIE BEDROHUNGSSTUFE AM EINTRAG (0.67.0)
    --
    -- Gefragt war: "werden auch einzelnen Stufen der Aggroübernahme
    -- mitgenommen also wenn jemand ein hohes Aggropotential das es
    -- dann zum Beispiel gelbes Lauflicht kommt". Die Stufenfarben gab
    -- es schon -- aber nur je RAHMEN, auf der Aggroseite. Jetzt je
    -- EINTRAG, wie die Animation: so kann ein Rand ab Stufe 1 gelb
    -- laufen, waehrend ein Balken auf demselben Knopf erst ab Stufe 2
    -- rot wird.
    --
    -- DIE VORGABEN SIND DIE ALTEN (2 und aus), damit sich an einer
    -- bestehenden Vorlage nichts aendert (Regel 9).
    -- Quelle "warnung" (0.123.0): unter wie viel Prozent Gesundheit der
    -- Indikator erscheint. Animation: die drei aggro-Felder, mitbenutzt.
    {name = "warnSchwelle", art = "zahl", min = 5, max = 95},
    -- Quelle "manaampel" (0.143.1): ab wie viel Prozent Mana gruen,
    -- ab wie viel gelb. Dass gelb unter gruen liegt, stellt
    -- Module/Manaampel sicher (Grenzen).
    {name = "ampelGruen", art = "zahl", min = 2, max = 99},
    {name = "ampelGelb", art = "zahl", min = 1, max = 98},
    {name = "aggroAbStufe", art = "zahl", min = 1, max = 3},
    {name = "aggroStatusFarbe", art = "auswahl", werte = {true, false}},

    -------------------------------------------------
    -- DIE FELDER DER SECHSTEN ART, seit 0.43.0
    --
    -- Der Faehigkeitenbalken. Vier Farben, und drei davon stehen hier:
    -- die vierte ist "farbe" selbst -- das Wirken ist der Normalfall,
    -- und ein Feld "farbeWirken" neben einem ungenutzten "farbe" wäre
    -- zwei Namen für dieselbe Sache.
    --
    -- "LAUFZEIT ANZEIGEN" STEHT NICHT HIER, sondern oben bei den
    -- Aurenfeldern. Es heißt dort dasselbe und soll darum dasselbe
    -- Feld sein; ein zweites "laufzeitBalken" daneben wäre Regel 11
    -- in ihrer stillsten Form -- zwei Haken, von denen mal der eine,
    -- mal der andere wirkt, je nachdem welche Art gerade gewählt ist.
    {name = "farbeKanal",  art = "farbe"},
    {name = "farbeFest",   art = "farbe"},
    {name = "farbeText",   art = "farbe"},
    -- Nicht unterbrechbare Zuege bekommen farbeFest. Der Client
    -- entscheidet darüber (SetVertexColorFromBoolean), ohne dass der
    -- Wert gelesen wird -- "nicht unterbrechbar" ist ein Geheimwert.
    {name = "unterbrechbar", art = "auswahl", werte = {true, false}},

    -------------------------------------------------
    -- DIE FELDER DER SIEBTEN ART, seit 0.44.0
    --
    -- Die Heilvorschau. Drei Anzeigen in einem Indikator, weil sie
    -- derselbe Rechner liefert und sie sich denselben Platz teilen:
    -- eingehende Heilung, Schadensabsorption, Heilabsorption.
    --
    -- "farbe" IST DIE EIGENE HEILUNG -- derselbe Grund wie beim
    -- Faehigkeitenbalken: der Normalfall nimmt das Feld, das es
    -- schon gibt, und ein ungenutztes "farbe" daneben wäre zwei
    -- Namen für dieselbe Sache.
    --
    -- KEINE LAGE UND KEINE MASSE. Die Balken hängen an der
    -- Fuellkante des Lebensbalkens; anker, x, y, breite und höhe
    -- liest dieses Modul nicht, und der Designer zeigt sie für
    -- diese Art darum nicht an.
    {name = "farbeFremd",     art = "farbe"},
    {name = "farbeSchild",    art = "farbe"},
    {name = "farbeHeilabsorb", art = "farbe"},
    -- Eigene und fremde Heilung getrennt einfaerben. Der Rechner
    -- gibt beide Betraege heraus, ohne dass irgendwo gerechnet wird
    -- (GetIncomingHeals liefert amountFromHealer und amountFromOthers
    -- als eigene Rückgaben) -- der Preis ist ein zweiter Balken je
    -- Knopf, und bei vierzig Knöpfen ist das messbar.
    {name = "eigenTrennen",   art = "auswahl", werte = {true, false}},
    {name = "schild",         art = "auswahl", werte = {true, false}},
    {name = "heilabsorb",     art = "auswahl", werte = {true, false}},
    -- DIE DECKKRAFT ALLER VIER LAGEN AUF EINMAL, 0..100 wie
    -- glanzStaerke, schattenStaerke und flutStaerke -- dieselbe
    -- Einheit wie überall in Sana.
    --
    -- Sie MULTIPLIZIERT das Alpha der vier Farbwaehler, sie ersetzt
    -- es nicht: dann bleiben die Verhaeltnisse der Lagen zueinander
    -- erhalten, und wer alles herunterzieht, behält die
    -- Heilabsorption kraeftiger als den Schild. Ein Regler, der
    -- setzte, machte vier Alphawaehler zu Reglern, die nichts tun.
    {name = "deckkraft",      art = "zahl", min = 0, max = 100},

    -------------------------------------------------
    -- DIE FELDER DER ZEHNTEN ART, seit 0.54.0
    --
    -- Der Lebensbalken. Bis 0.53.0 war er kein Indikator, sondern ein
    -- fester Teil des Knopfes, und seine acht Einstellungen lagen im
    -- Rahmenabschnitt "aussehen". Drei davon brauchten hier KEIN
    -- neues Feld, weil es sie schon gibt und sie dasselbe bedeuten
    -- (Regel 11):
    --
    --   textur  -> "wert"         (der Texturpfad, wie beim Symbol)
    --   eigen   -> "farbe"        (wie "Wirken" beim Faehigkeitenbalken)
    --   klassenfarbe              (unverändert, wie bei den vier
    --                              alten Arten und der Heilvorschau)
    --
    -- Die fünf hier sind die, die es noch nicht gab.
    {name = "verlauf",        art = "auswahl", werte = {true, false}},
    -- EINE ZAHL UND KEINE AUSWAHL, obwohl nur 1 und 100 Sinn haben:
    -- V.Pruefen lässt in einer Auswahl nur Zeichenketten und
    -- Wahrheitswerte zu (siehe dort), eine Auswahl {1, 100} fiele
    -- durch. Der Designer bietet trotzdem genau zwei Werte an, und
    -- Module/Lebensbalken.Skala klemmt alles andere auf 1 oder 100 --
    -- ein Zwischenwert aus einer von Hand bearbeiteten Datenbank
    -- richtet also nichts an.
    {name = "prozentSkala",   art = "zahl", min = 1, max = 100},
    {name = "farbeVerlust",   art = "farbe"},
    {name = "glanz",          art = "auswahl", werte = {true, false}},
    -- 10 BIS 200, nicht 0 bis 100 wie jede andere Stärke in Sana.
    -- 100 heißt hier "wie gezeichnet", nicht "voll" -- der Wert
    -- multipliziert zwei feste Alphawerte (0,7 und 0,24), und 200
    -- verdoppelt sie. Der Bereich kommt unverändert aus dem
    -- Abschnitt "aussehen", wo er bis 0.53.0 stand; ihn auf 0..100
    -- zu stauchen hiesse, jede gespeicherte Einstellung zu halbieren.
    {name = "glanzStaerke",   art = "zahl", min = 10, max = 200},
    -- ZWEI FELDER DER PUNKTELEISTE (0.92.0). Verlangt: "bei den
    -- Klassenressourcen die Option für runde Punkte und die Festlegung
    -- einer eigenen Farbe".
    --
    -- "eigenfarbe" ist der SCHALTER, die Farbe selbst steht in "farbe"
    -- (Regel 11). Ein Schalter und nicht "farbe gesetzt heißt eigen":
    -- jeder Eintrag trägt eine Farbe, die Vorgabe ist Weiß, und ohne
    -- Schalter wäre jede bestehende Leiste nach dem Update weiß statt
    -- in der Farbe ihres Ressourcentyps.
    {name = "eigenfarbe",  art = "auswahl", werte = {true, false}},
    {name = "punkteRund",  art = "auswahl", werte = {true, false}},
    -- SENKRECHT (0.93.0 für die Punkte, 0.94.0 für alle, die es
    -- tragen): Punkte und Auren stehen ÜBEREINANDER, ein Balken füllt
    -- von UNTEN. Ein Feld für alle Arten (Regel 11); bis 0.93.1 hieß
    -- es "punkteSenkrecht" -- Richten() zieht alte Einträge um.
    {name = "senkrecht", art = "auswahl", werte = {true, false}},
    -- NUR DAUERBUFFS (0.95.0): ein Buff-Indikator zeigt nur, was
    -- Module/Auren als Dauerbuff GELERNT hat (Gesamtdauer ab fünf
    -- Minuten), und der allgemeine Buff-Indikator daneben lässt genau
    -- das aus. Begründung dort.
    {name = "dauerbuffs", art = "auswahl", werte = {true, false}},
    -- DAS MASS EINES PUNKTES (0.93.1), für alle Punkte gemeinsam.
    -- 0 heißt "wie bisher": die Punkte teilen sich Breite und Höhe
    -- des Indikators. Rechnung in I.PunkteLage.
    {name = "punktBreite", art = "zahl", min = 0, max = 200},
    {name = "punktHoehe",  art = "zahl", min = 0, max = 200},

    -------------------------------------------------
    -- UND EINS FUER DIE SIEBTE ART, das erst mit der zehnten nötig
    -- wurde: WELCHER Lebensbalken die Heilvorschau trägt.
    --
    -- Eine KENNUNG, kein Verweis: die Vorlage wird gespeichert und
    -- wieder geladen, und ein Verweis auf eine Tabelle ueberlebt das
    -- nicht. Leer heißt "der erste Lebensbalken, den es gibt" --
    -- damit braucht der Normalfall (genau einer) die Angabe nicht,
    -- und eine Kennung, die gelöscht wurde, fällt auf denselben
    -- Weg zurück statt die Vorschau verschwinden zu lassen.
    {name = "balken",         art = "text"},
}

-- Die sechs Entfernarten in Anzeigereihenfolge: Feldname und der
-- Schlüssel, unter dem die API sie kennt. EINE Liste, und zwar hier --
-- Module/Auren.lua baut daraus includeDispelTypes, der Designer daraus
-- seine sechs Haken. Zwei Listen liefen auseinander.
V.ENTFERNARTEN = {
    {feld = "entfernMagic",   art = "Magic"},
    {feld = "entfernCurse",   art = "Curse"},
    {feld = "entfernDisease", art = "Disease"},
    {feld = "entfernPoison",  art = "Poison"},
    {feld = "entfernBleed",   art = "Bleed"},
    {feld = "entfernEnrage",  art = "Enrage"},
}

local nachName = {}
for _, feld in ipairs(V.FELDER) do nachName[feld.name] = feld end

-- Die Vorgabemasse je Rahmen. Sie sind nicht alle gleich, und das ist
-- Absicht: bis 0.9.3 trugen Ziel des Ziels, Fokus und Begleiter den
-- Faktor 0.78 auf die EINE Charaktervorlage (140 x 46 -> 109 x 36).
-- Seit jeder Rahmen seine eigene Vorlage hat, steht das Maß hier --
-- derselbe Zuschnitt, nur ohne zweite Quelle für dieselbe Zahl.
--
-- MASSE ist zugleich die Frage "gibt es diese Vorlage?" (V.Holen).
-- Darum stehen hier genau die sieben Rahmen und kein Schlüssel mehr.
local MASSE = {
    ["spieler"]   = {["breite"] = 140, ["hoehe"] = 46},
    ["ziel"]      = {["breite"] = 140, ["hoehe"] = 46},
    ["zielziel"]  = {["breite"] = 109, ["hoehe"] = 36},
    ["fokus"]     = {["breite"] = 109, ["hoehe"] = 36},
    ["begleiter"] = {["breite"] = 109, ["hoehe"] = 36},
    ["gruppe"]    = {["breite"] = 100, ["hoehe"] = 40},
    -- Das Ziel eines Mitglieds: ein KLEINER Knopf, der neben einem
    -- Gruppenknopf (100 x 40) hängt. Mehr als die halbe Breite und
    -- die halbe Höhe wäre kein Beiwerk mehr, sondern eine zweite
    -- Gruppe. 20 ist zugleich das Mindestmass aus V.MASSE_GRENZEN --
    -- kleiner lässt der Designer es gar nicht stellen.
    ["gruppenziel"] = {["breite"] = 60, ["hoehe"] = 20},
    -- Der Begleiter eines Mitglieds im eigenen Fenster (0.111.0):
    -- flacher als ein Gruppenknopf, breit genug für einen Namen.
    ["gruppenbegleiter"] = {["breite"] = 80, ["hoehe"] = 24},
    -- Ein Tank im eigenen Fenster (0.118.0): so gross wie ein
    -- Gruppenknopf. Solange der Rahmen die Vorlage der Gruppe erbt
    -- (das tut er beim ersten Einschalten), gilt ohnehin deren Mass.
    ["gruppentanks"] = {["breite"] = 100, ["hoehe"] = 40},
    -- Ein Boss (0.137.0): so breit wie das Ziel, flacher -- es stehen
    -- bis zu fuenf untereinander. Solange der Rahmen die Vorlage des
    -- Ziels erbt (das tut er beim ersten Einschalten), gilt deren Mass.
    ["boss"] = {["breite"] = 140, ["hoehe"] = 36},
}

-------------------------------------------------
-- DIE VORLAGE ERBT MIT, SEIT 0.16.0
--
-- Vererbbar ist sie als EIN Ding: Knopfmasse und Indikatorenliste
-- zusammen. Zwei getrennte Dinge daraus zu machen wäre der nächste
-- Schritt, aber keiner, der verlangt war -- und eine Indikatorenliste
-- in einem Knopf anderer Größe liegt an anderen Stellen.
--
-- Gefragt wird Sp.Quelle(art, "vorlage"): dieselbe Auflistung, die
-- die fünf Bereiche benutzen, mit demselben Schutz gegen Kreise und
-- zu lange Ketten. "vorlage" steht in Sp.ERBBAR, aber nicht in
-- Sp.BEREICHE -- die Vorlage liegt unter SanaDB["vorlagen"] und ist
-- darum kein Bereich.
--
-- MASSE[q] am Ende: aus einer Datenbank, in der ein Rahmen steht,
-- den es nicht mehr gibt, darf keine Vorlagenart werden -- V.Holen
-- legte sonst eine Vorlage an, die niemand stellt.
-------------------------------------------------
-- EINE ART ZUR LAUFZEIT (0.130.0): die Vorlage eines eigenen Fensters.
-- Angemeldet von Rahmen/Eigen.lua, sobald die Datenbank geladen ist --
-- NACH Sp.RahmenAnmelden, denn die Art IST der Rahmen.
V.EIGEN = {}
function V.ArtAnmelden(art, breite, hoehe)
    if type(art) ~= "string" or art == "" or MASSE[art] then return false end
    MASSE[art] = {["breite"] = tonumber(breite) or 100,
        ["hoehe"] = tonumber(hoehe) or 40}
    V.ARTEN[#V.ARTEN + 1] = art
    V.EIGEN[art] = true
    return true
end

function V.ArtAbmelden(art)
    if V.EIGEN[art] ~= true then return false end
    for i = #V.ARTEN, 1, -1 do
        if V.ARTEN[i] == art then table.remove(V.ARTEN, i) end
    end
    MASSE[art] = nil
    V.EIGEN[art] = nil
    return true
end

local function Quelle(art)
    if Sp and type(Sp.Quelle) == "function" then
        local q = Sp.Quelle(art, "vorlage")
        if type(q) == "string" and MASSE[q] then return q end
    end
    return art
end
V.Quelle = Quelle

function V.Geerbt(art)
    return Quelle(art) ~= art
end

-- DIE SCHREIBENDEN WEGE VERWEIGERN AUF EINER GEERBTEN VORLAGE.
--
-- Schrieben sie durch, aenderte der Nutzer beim Bearbeiten DES ERBEN
-- still die QUELLE -- und damit alle anderen Erben derselben Quelle
-- gleich mit. Er legt einen Indikator im Zielrahmen und findet ihn
-- hinterher im Spielerrahmen und im Fokusrahmen. Das ist der Fehler,
-- den "lebendig" am ehesten erzeugt, und er ist nicht
-- zurückzunehmen: die alte Liste ist dann weg.
--
-- Verweigert wird MIT GRUND und es wird NICHTS geändert -- auch
-- V.Geaendert fällt weg, denn es ist nichts geschehen.
local function Gesperrt(art)
    if not V.Geerbt(art) then return nil end
    return "die Vorlage ist von \"" .. tostring(Quelle(art)) .. "\" geerbt"
end
V.Gesperrt = Gesperrt

local function Pruefen(feld, wert)
    -- Erst Lesbar, dann alles andere: hier kommt an, was die
    -- Oberfläche liefert, und ein Vergleich mit einem Geheimwert
    -- wirft. Darum auch durchweg type() und nie ein Wahrheitstest.
    if not W.Lesbar(wert) then return false end
    if feld.art == "zahl" then
        if type(wert) ~= "number" then return false end
        if feld.min and wert < feld.min then return false end
        if feld.max and wert > feld.max then return false end
        return true
    elseif feld.art == "text" then
        return type(wert) == "string"
    elseif feld.art == "farbe" then
        if type(wert) ~= "table" then return false end
        for i = 1, 4 do
            local k = wert[i]
            -- Alpha darf fehlen, Rot/Grün/Blau nicht.
            if k == nil then
                if i <= 3 then return false end
            elseif type(k) ~= "number" or k < 0 or k > 1 then
                return false
            end
        end
        return true
    elseif feld.art == "auswahl" then
        if type(wert) ~= "string" and type(wert) ~= "boolean" then return false end
        for _, erlaubt in ipairs(feld.werte) do
            if wert == erlaubt then return true end
        end
    end
    return false
end
V.Pruefen = Pruefen

-------------------------------------------------
-- Einträge und Listen
-------------------------------------------------
-- Jeder Schlüssel ist gesetzt: ein nil im Tabellenkonstruktor legt
-- keinen Schlüssel an, und ein fehlendes Feld wäre für den Designer
-- ein Loch.
--
-- UND "klassenfarbe" FEHLTE GENAU SO EIN LOCH, von 0.6.0 bis 0.17.0.
-- Gefunden hat es die neue Behauptung "jeder Katalogeintrag legt einen
-- Eintrag an, der V.Pruefen in JEDEM Feld besteht"
-- (Pruefung/designer_dry.lua, Abschnitt 12): V.FELDER führt das Feld
-- als Auswahl über {true, false}, und nil besteht diese Prüfung nicht.
-- Sichtbar war es nicht -- der Designer liest Lesen("klassenfarbe",
-- false) und nil ist genauso falsch wie false --, aber es ist genau
-- der Fall aus Regel 9: eine Vorgabe, die "aus" heißt, MUSS dastehen.
-- Ein Eintrag, dessen Feld fehlt, ist nicht derselbe wie einer, dessen
-- Feld auf false steht.
local function NeuerEintrag(kennung)
    return {
        kennung = kennung, art = "text", quelle = "fest", wert = "",
        anker = "TOPLEFT", x = 3, y = -2, breite = 0, hoehe = 12,
        schrift = "GameFontHighlightSmall", schriftGroesse = 0,
        ausrichtung = "LEFT",
        farbe = {1, 1, 1, 1}, klassenfarbe = false,
        klassenFarben = "",
        einkuerzen = false,
        zierrahmen = "",
        randZier = "",
        reaktionsfarbe = false,
        -- Die Felder der Flaeche (0.63.0). ALLE Vorgaben heissen "wie
        -- eine Flaeche bisher aussah": scharfe Ecken, kein Rand, kein
        -- Schatten. Was den HINTERGRUND ausmacht, steht nicht hier,
        -- sondern im Katalogeintrag -- sonst saehe jede neue Flaeche
        -- aus wie ein Knopfgrund.
        --
        -- Die 1 bei randDicke und die 100 bei schattenStaerke stehen
        -- trotzdem da (Regel 9): sie sind der Wert, mit dem "an"
        -- anfaengt, nicht "aus".
        kastenRadius = 0, randAn = false, randDicke = 1,
        randFarbe = {0, 0, 0, 1},
        schatten = false, schattenStaerke = 100,
        -- Die Felder des Portraits. Alle Vorgaben heissen "wie
        -- bisher": eckig, kein Zoom, nicht entfaerbt. Der Radius 4
        -- steht trotzdem da (Regel 9) -- er ist der Wert, mit dem
        -- "weich" anfängt, nicht "aus".
        portraitForm = "eckig", portraitRadius = 4, portraitZoom = 0,
        portraitGrauTot = false, portraitGrauOffline = false,
        ebene = "ueber", an = true,
        -- Die Felder der fuenften Art. Jeder Schlüssel steht da, auch
        -- die, die "aus" heissen -- Regel 9. "Raserei" ist die eine
        -- Entfernart, die mit false anfängt: Besänftigen ist kein
        -- Entfernen, und die Vorgabe war schon in 0.19.0 aus.
        symbolGroesse = 18, abstand = 2, maxZahl = 0,
        wachstum = "rechtsunten", jeLinie = 0,
        nurEigene = true,
        laufzeit = true, stapel = true, wischer = true,
        darstellung = "symbol", restBalken = false,
        unterBuffs = "", restBuffs = true,
        kennungen = "", ausKennungen = "", ausNamen = "", auchFremde = "",
        entfernMagic = true, entfernCurse = true, entfernDisease = true,
        entfernPoison = true, entfernBleed = true, entfernEnrage = false,
        -- Die Flut ist AUS in der Vorgabe (Regel 9, siehe V.FELDER).
        -- 70 und nicht 100: die Rampe erreicht unten schon 98 Prozent
        -- Deckung, und volle Farbe darauf deckt den Lebensbalken am
        -- unteren Rand zu. 70 färbt deutlich und lässt ihn stehen --
        -- wer mehr will, zieht den Regler auf.
        flut = false, blinken = false, blinkDauer = 9, blinkTiefe = 85, flutStaerke = 70, flutArt = "verlauf",
        flutHoehe = 0,
        -- 0.66.0: die Aggroanimation. "aus" ist die Vorgabe (Regel 9).
        aggroEffekt = "aus", aggroTempo = 100, aggroGleichtakt = true,
        erholtBewegt = true,
        zustandDauer = false,
        aggroAbStufe = 2, aggroStatusFarbe = false,
        warnSchwelle = 35,
        ampelGruen = 80, ampelGelb = 30,
        -- Die Felder der sechsten Art, seit 0.43.0. "laufzeit" steht
        -- schon oben und wird mitbenutzt: bei den Auren heißt es
        -- "Laufzeit anzeigen" und hier genauso. Zwei Felder mit
        -- derselben Bedeutung wären Regel 11.
        farbeKanal = {0.3, 0.8, 0.3, 1},
        farbeFest = {0.6, 0.6, 0.65, 1},
        farbeText = {1, 1, 1, 1},
        unterbrechbar = true,
        -- DIE ACHTE UND NEUNTE ART (0.53.0) STEHEN HIER NICHT, und
        -- das ist die Aussage: "ressourcen" und "punkte" bringen KEIN
        -- eigenes Feld mit. Der Primärbalken braucht Lage, Maße und
        -- Ebene, die Punkteleiste dazu "abstand" -- und das steht
        -- oben bei den Auren, wo es dasselbe bedeutet (Regel 11).
        -- Eine FARBE haben beide absichtlich nicht: im Spiel färbt
        -- der Ressourcentyp (PowerBarColor), und ein Farbwähler, der
        -- daneben nichts tut, wäre ein Regler ohne Wirkung.
        -- SEIT 0.92.0 GILT DAS NUR NOCH FUER DEN PRIMAERBALKEN: die
        -- Punkteleiste nimmt "farbe", sobald "eigenfarbe" gesetzt ist
        -- (beide weiter unten bei den Vorgaben).
        --
        -- DIE ZEHNTE ART (0.54.0) bringt fünf mit. Drei weitere
        -- Felder, die sie braucht, stehen schon oben und werden
        -- MITBENUTZT, weil sie dasselbe bedeuten (Regel 11):
        -- "wert" trägt den Texturpfad (wie beim Symbol), "farbe" die
        -- eigene Balkenfarbe (wie beim Wirken des
        -- Faehigkeitenbalkens), "klassenfarbe" den Haken (wie bei den
        -- vier alten Arten und der Heilvorschau).
        verlauf = false,
        -- 1 oder 100. Welchen Bereich UnitHealthPercent liefert, ist
        -- nicht belegt; bleibt der Balken mit Verlauf immer grün,
        -- liefert dieser Client 0 bis 100. /sana leben sagt es.
        prozentSkala = 1,
        farbeVerlust = {0.15, 0.15, 0.15, 1},
        -- Die Glanzkante. AUS in der Vorgabe (Regel 9), und ihre
        -- Stärke geht bis 200 -- nicht bis 100 wie jede andere Stärke
        -- in Sana. Das ist kein Versehen: 100 ist hier nicht "voll",
        -- sondern "wie gezeichnet", und 200 verdoppelt. Der Faktor
        -- steht in Module/Lebensbalken.lua, wo er gerechnet wird.
        glanz = false,
        glanzStaerke = 100,
        eigenfarbe = false,
        punkteRund = false,
        senkrecht = false,
        dauerbuffs = false,
        punktBreite = 0,
        punktHoehe = 0,
        -- Welcher Lebensbalken die Heilvorschau trägt: die KENNUNG
        -- eines Eintrags der Art "lebensbalken" im selben Rahmen.
        -- Leer heißt "der erste, den es gibt" -- so bleibt eine
        -- Vorlage ohne diese Angabe lauffähig, und der Normalfall
        -- (genau ein Balken) braucht die Angabe gar nicht.
        balken = "",
        -- Die Felder der siebten Art. Die Farbwerte sind Anfaenge,
        -- keine Zusagen: ob sich vier halbdurchsichtige Lagen auf
        -- einem Lebensbalken unterscheiden lassen, beantwortet nur
        -- das Auge im Spiel.
        farbeFremd = {0.6, 0.8, 1, 0.4},
        farbeSchild = {1, 1, 1, 0.4},
        farbeHeilabsorb = {1, 0.1, 0.1, 1},
        eigenTrennen = true, schild = true, heilabsorb = true,
        -- 100 heißt "die Farbwaehler gelten unverändert" -- ein
        -- Regler, der in der Vorgabe schon daempft, wäre eine
        -- Einstellung, die man erst findet, wenn man sie sucht.
        deckkraft = 100,
    }
end
V.NeuerEintrag = NeuerEintrag

local function Freie(belegt, wunsch)
    if not belegt[wunsch] then return wunsch end
    local n = 2
    while belegt[wunsch .. n] do n = n + 1 end
    return wunsch .. n
end

-- Schiebt eine Liste zusammen. Der Grund: ipairs bricht am ERSTEN nil
-- ab, und zwar still -- eine Liste mit einem Loch verliert den Rest,
-- ohne dass irgendwo ein Fehler erscheint. In SanaDB kann nach einem
-- Absturz alles stehen, also wird jede Liste erst gerichtet.
local function Lueckenlos(liste)
    -- Höchster Zahlenschlüssel über pairs: # darf bei einer Liste
    -- mit Löchern jede der beiden Grenzen liefern, pairs sieht alles.
    local hoechster = 0
    for schluessel in pairs(liste) do
        if type(schluessel) == "number" and schluessel > hoechster then
            hoechster = schluessel
        end
    end
    local anzahl = 0
    for i = 1, hoechster do
        local eintrag = liste[i]
        liste[i] = nil
        if type(eintrag) == "table" then
            anzahl = anzahl + 1
            liste[anzahl] = eintrag
        end
    end
    return anzahl
end
V.Lueckenlos = Lueckenlos

-- Keine Löcher, jede Kennung eine nicht leere Zeichenkette, jede
-- eindeutig. Halb geschriebene Einträge fallen dabei heraus.
local function Richten(liste)
    local anzahl = Lueckenlos(liste)
    local belegt = {}
    for i = 1, anzahl do
        local e = liste[i]
        if type(e.kennung) ~= "string" or e.kennung == "" then
            e.kennung = "feld" .. i
        end
        e.kennung = Freie(belegt, e.kennung)
        belegt[e.kennung] = true
        -- UMZUG (0.94.0): "punkteSenkrecht" heißt "senkrecht". Der
        -- alte Schlüssel verschwindet, sonst trüge ein Eintrag zwei
        -- Stände derselben Sache.
        -- UMZUG (0.95.0): der Katalogeintrag "Dauerbuffs" war bis
        -- 0.94.5 ein gewöhnlicher Buff-Indikator, der auf getippte
        -- Kennungen wartete. Wer ihn so angelegt und nichts eingetragen
        -- hat, meinte "nur Dauerbuffs" -- das Feld gab es nur noch nicht.
        if e.dauerbuffs == nil and e.quelle == "aurenBuffs"
            and type(e.kennung) == "string"
            and e.kennung:find("^aurendauerbuffs")
            and (e.kennungen == nil or e.kennungen == "") then
            e.dauerbuffs = true
        end
        if e.punkteSenkrecht ~= nil then
            if e.punkteSenkrecht == true then e.senkrecht = true end
            e.punkteSenkrecht = nil
        end
    end
    return anzahl
end

-- Die Vorgaben einer frisch angelegten Vorlage. Ein Einzelrahmen
-- bekommt Name und Leben, ein Rahmen, den es VIELFACH gibt, nur den
-- Namen -- dieselbe Aufteilung wie bis 0.9.3, nur dass "Einzelrahmen"
-- jetzt fünf Schlüssel sind und nicht einer. Gefragt wird Sp.IstEinzel
-- und nicht art ~= "gruppe": welche Rahmen es vielfach gibt, weiß
-- Kern/Speicher.lua -- seit 0.16.0 sind es zwei ("gruppe" und
-- "gruppenziel"), und ein art ~= "gruppe" hier hätte dem kleinen
-- Zielknopf (60 x 20) zwei übereinanderliegende Textzeilen gegeben.
local function Vorgaben(art)
    local name = NeuerEintrag("name")
    name.quelle = "name"
    local einzel = Sp and Sp.IstEinzel and Sp.IstEinzel(art)
    if not einzel then return {name} end
    local leben = NeuerEintrag("leben")
    leben.quelle = "leben"
    leben.anker = "BOTTOMRIGHT"
    leben.ausrichtung = "RIGHT"
    leben.x, leben.y = -3, 2
    return {name, leben}
end

V.Richten = Richten

-------------------------------------------------
-- Holen
-------------------------------------------------
-- Je Art eine Marke: in dieser Sitzung schon gerichtet.
--
-- Der Grund: V.Holen wird je Knopf und je Auffrischung gerufen -- in
-- einem 25er-Schlachtzug bei jedem UNIT_HEALTH. Richten ist O(n) und
-- legt dabei eine Tabelle an; das gehört nicht in den Kampf. Gerichtet
-- werden muss nur, was von außen kommt (SanaDB nach einem Absturz).
-- Was V.Hinzufuegen, V.Entfernen und V.Verschieben tun, hält die
-- Lückenlosigkeit selbst ein -- sie fassen die Liste nur über
-- table.remove und table.insert an.
local gerichtet = {}

-- Vorwärts: QuellenFrisch steht weiter unten, wird aber schon von
-- V.Hinzufuegen und V.Setzen gebraucht.
local QuellenFrisch

-------------------------------------------------
-- VORLAGEN JE GRUPPENGROESSE (0.113.0)
--
-- Verlangt: "die Möglichkeit, für Gruppengrössen eigene
-- Unitframeprofile anzulegen" -- auf Nachfrage: feste Stufen bis 5,
-- 10, 25 und 40, und zu einem Profil gehören die Vorlage UND das
-- Raster (das Raster trägt Rahmen/Gruppe.lua).
--
-- KEIN NEUER RAHMEN. Es bleibt bei "gruppe": dieselben Knöpfe,
-- dieselbe Klickbelegung, dieselben Module. Geändert ist nur, WELCHE
-- Tabelle V.Holen("gruppe") herausgibt -- die der Stufe, wenn es sie
-- gibt. Wer V.Holen und V.Indikatoren fragt (alle), bekommt damit von
-- selbst das Richtige; ein Wechsel der Stufe ist für die Module eine
-- Vorlagenänderung wie jede andere (V.Geaendert).
--
-- ABGELEGT unter db.vorlagen["gruppe@10"], "gruppe@25", "gruppe@40",
-- neben der Grundvorlage "gruppe" (bis 5). Der Klammeraffe kann in
-- keinem Rahmennamen stehen; MASSE kennt die Schlüssel nicht, also
-- holt sie niemand versehentlich als Rahmen.
--
-- DIE AKTIVE STUFE setzt Rahmen/Gruppe.lua (nur ausserhalb des
-- Kampfes): V.StufeStellen(10) oder nil für die Grundvorlage.
-------------------------------------------------
V.STUFEN = {10, 25, 40}
local stufe = nil
local function StufenSchluessel(n)
    return "gruppe@" .. tostring(n)
end
V.StufenSchluessel = StufenSchluessel

local function Tiefkopie(t)
    if type(t) ~= "table" then return t end
    local k = {}
    for s, w in pairs(t) do k[s] = Tiefkopie(w) end
    return k
end

local function Vorlagen()
    local db = Sp.db or Sp.Laden()
    if type(db) ~= "table" then return nil end
    if type(db["vorlagen"]) ~= "table" then db["vorlagen"] = {} end
    return db["vorlagen"]
end

function V.StufeEigen(n)
    local v = Vorlagen()
    return v ~= nil and type(v[StufenSchluessel(n)]) == "table"
end

function V.Stufe() return stufe end

-- Welche Stufe gilt -- n oder nil. Nur eine, die es gibt.
function V.StufeStellen(n)
    if n ~= nil and not V.StufeEigen(n) then n = nil end
    if stufe == n then return false end
    stufe = n
    return true
end

-- Die Vorlage einer Stufe OHNE sie zu aktivieren: die eigene, sonst
-- die der nächstkleineren eigenen, sonst die Grundvorlage.
local function StufenVorlage(n)
    local v = Vorlagen()
    if not v then return nil end
    for i = #V.STUFEN, 1, -1 do
        local s = V.STUFEN[i]
        if s <= n and type(v[StufenSchluessel(s)]) == "table" then
            return v[StufenSchluessel(s)]
        end
    end
    return v["gruppe"]
end

-- Legt die eigene Vorlage einer Stufe an: als KOPIE dessen, was dort
-- bisher galt. Der Nutzer beginnt mit seinem Aussehen, nicht leer.
function V.StufeAnlegen(n)
    local gueltig = false
    for _, s in ipairs(V.STUFEN) do if s == n then gueltig = true end end
    if not gueltig then return false end
    local v = Vorlagen()
    if not v then return false end
    if type(v[StufenSchluessel(n)]) == "table" then return true end
    V.Holen("gruppe")           -- die Grundvorlage gibt es danach sicher
    v[StufenSchluessel(n)] = Tiefkopie(StufenVorlage(n))
    return true
end

function V.Holen(art)
    if not MASSE[art] then return nil end
    -- AB HIER IST art DIE QUELLE. Das ist die eine Stelle, an der
    -- die Vererbung der Vorlage wirkt: V.Indikatoren, V.Finden und
    -- V.Bericht gehen alle durch V.Holen, der Designer und
    -- Module/Indikatoren.lua ebenso.
    art = Quelle(art)
    local db = Sp.db or Sp.Laden()
    if type(db) ~= "table" then return nil end
    if type(db["vorlagen"]) ~= "table" then db["vorlagen"] = {} end
    if type(db["vorlagen"][art]) ~= "table" then db["vorlagen"][art] = {} end
    local v = db["vorlagen"][art]
    -- Die Stufe (0.113.0): nur für die Gruppe selbst, und nur, wenn
    -- sie ihre Vorlage nicht von einem anderen Rahmen erbt.
    local platz = art
    if art == "gruppe" and stufe ~= nil
        and type(db["vorlagen"][StufenSchluessel(stufe)]) == "table" then
        platz = StufenSchluessel(stufe)
        v = db["vorlagen"][platz]
    end

    -- Sp.Auffuellen bekommt NUR die Maße, nie die Indikatoren. Grund:
    -- Auffüllen ergänzt Fehlendes, bei einer Liste also Eintrag für
    -- Eintrag -- wer alle Indikatoren gelöscht hat, bekäme sie beim
    -- nächsten Laden samt und sonders zurück. Darum der Merker
    -- "eingerichtet": die Vorgaben kommen genau einmal hinein, beim
    -- ersten Anlegen, und danach nie wieder.
    Sp.Auffuellen(v, MASSE[art])
    if type(v["indikatoren"]) ~= "table" then v["indikatoren"] = {} end
    if v["eingerichtet"] ~= true then
        v["indikatoren"] = Vorgaben(art)
        v["eingerichtet"] = true
    end
    if not gerichtet[platz] then
        Richten(v["indikatoren"])
        gerichtet[platz] = true
    end
    return v
end

-- Immer eine Tabelle, nie nil: der Aufrufer soll mit ipairs darauf
-- losgehen können, ohne vorher zu fragen.
function V.Indikatoren(art)
    local v = V.Holen(art)
    return v and v["indikatoren"] or {}
end

function V.Finden(art, kennung)
    if type(kennung) ~= "string" then return nil end
    for i, eintrag in ipairs(V.Indikatoren(art)) do
        if eintrag.kennung == kennung then return eintrag, i end
    end
    return nil
end

-------------------------------------------------
-- Hörer und Änderungen
-------------------------------------------------
local hoerer = {}
V.hoerer = hoerer

function V.Horchen(fn)
    if type(fn) ~= "function" then return false end
    hoerer[#hoerer + 1] = fn
    return true
end

-- W.Gelingt und nicht der nackte Aufruf: wirft ein Hörer, dürfen die
-- anderen das nicht mitbekommen. Der Rückgabewert geht dabei verloren,
-- und das ist richtig -- ein Hörer hat nichts zu liefern.
function V.Geaendert(art)
    for _, fn in ipairs(hoerer) do W.Gelingt(fn, art) end
end

-- Eine belegte Kennung wird eindeutig gemacht, nicht abgewiesen: der
-- Designer soll einen zweiten Text anlegen können, ohne sich vorher
-- einen Namen auszudenken ("text", "text2", "text3").
function V.Hinzufuegen(art, eintrag)
    local gesperrt = Gesperrt(art)
    if gesperrt then return false, gesperrt end
    if QuellenFrisch then QuellenFrisch() end
    local v = V.Holen(art)
    if not v or type(eintrag) ~= "table" then return nil end
    local liste = v["indikatoren"]

    local belegt = {}
    for _, e in ipairs(liste) do belegt[e.kennung] = true end
    local wunsch = eintrag.kennung
    if type(wunsch) ~= "string" or wunsch == "" then wunsch = eintrag.art end
    if type(wunsch) ~= "string" or wunsch == "" then wunsch = "feld" end

    -- Nur Geprüftes übernehmen: was nicht durchkommt, behält die
    -- Vorgabe, statt einen halben Eintrag in SanaDB zu schreiben.
    local neu = NeuerEintrag(Freie(belegt, wunsch))
    for _, feld in ipairs(V.FELDER) do
        local wert = eintrag[feld.name]
        if wert ~= nil and Pruefen(feld, wert) then
            if feld.art == "farbe" then
                neu[feld.name] = {wert[1], wert[2], wert[3], wert[4] or 1}
            else
                neu[feld.name] = wert
            end
        end
    end

    liste[#liste + 1] = neu
    V.Geaendert(art)
    return neu
end

-- table.remove und nie liste[i] = nil: ein Loch in der Liste bricht
-- jedes ipairs darüber still mittendrin ab. Genau das ist in diesem
-- Projekt schon einmal passiert.
function V.Entfernen(art, kennung)
    local gesperrt = Gesperrt(art)
    if gesperrt then return false, gesperrt end
    local v = V.Holen(art)
    if not v then return false end
    local _, index = V.Finden(art, kennung)
    if not index then return false end
    table.remove(v["indikatoren"], index)
    V.Geaendert(art)
    return true
end

function V.Setzen(art, kennung, feld, wert)
    local gesperrt = Gesperrt(art)
    if gesperrt then return false, gesperrt end
    if QuellenFrisch then QuellenFrisch() end
    local beschreibung = type(feld) == "string" and nachName[feld] or nil
    if not beschreibung then return false end
    local eintrag = V.Finden(art, kennung)
    if not eintrag then return false end
    if not Pruefen(beschreibung, wert) then return false end
    if beschreibung.art == "farbe" then
        -- Eine Kopie: eine Tabelle von außen bliebe sonst mit SanaDB
        -- verbunden und könnte später unter uns verändert werden.
        eintrag[feld] = {wert[1], wert[2], wert[3], wert[4] or 1}
    else
        eintrag[feld] = wert
    end
    V.Geaendert(art)
    return true
end

function V.Verschieben(art, kennung, umPlaetze)
    local gesperrt = Gesperrt(art)
    if gesperrt then return false, gesperrt end
    if type(umPlaetze) ~= "number" or umPlaetze == 0 then return false end
    local v = V.Holen(art)
    if not v then return false end
    local eintrag, index = V.Finden(art, kennung)
    if not index then return false end
    local liste = v["indikatoren"]
    local ziel = index + math.floor(umPlaetze)
    if ziel < 1 or ziel > #liste then return false end
    table.remove(liste, index)
    table.insert(liste, ziel, eintrag)
    V.Geaendert(art)
    return true
end

-- Welche Vorlage gilt für diesen Knopf? Sein RAHMEN, denn die
-- Vorlagen liegen seit 0.9.4 je Rahmen.
--
-- Bis 0.9.3 stand hier knopf.art ("charakter" oder "gruppe"). Das Feld
-- ist weg: mit sechs Vorlagen benennt "charakter" keine mehr, und ein
-- Knopf, der eine Vorlage nennt, die es nicht gibt, bekäme eine leere
-- Liste und zeigte gar nichts.
--
-- Nicht raten: ist der Rahmen keiner der sechs (ein Aufrufer, der
-- K.Anlegen ohne Rahmen ruft), gilt der Gruppenrahmen -- der
-- Normalfall, und Rahmen/Knopf.lua setzt ihn selbst.
function V.ArtVon(knopf)
    local vorgabe = (Sp and Sp.RAHMEN_VORGABE) or "gruppe"
    if type(knopf) ~= "table" then return vorgabe end
    local rahmen = knopf.rahmen
    if type(rahmen) ~= "string" then return vorgabe end
    if MASSE[rahmen] then return rahmen end
    return vorgabe
end

-------------------------------------------------
-- Laden und Bericht
-------------------------------------------------
-- Beide Vorlagen einmal durch V.Holen: dort wird gerichtet. Erst zu
-- PLAYER_LOGIN und nicht beim Einlesen der Datei -- SanaDB gibt es zu
-- dem Zeitpunkt noch nicht.
--
-- Die Marken werden vorher geleert: wer eine ganze Vorlage von außen
-- ersetzt (ein eingelesenes Profil), ruft V.Laden und bekommt sie
-- gerichtet zurück.
function V.Laden()
    gerichtet = {}
    for _, art in ipairs(V.ARTEN) do V.Holen(art) end
end

local lauscher = CreateFrame("Frame")
lauscher:RegisterEvent("PLAYER_LOGIN")
lauscher:SetScript("OnEvent", function() V.Laden() end)

function V.Bericht()
    local zeilen = {"Hörer: " .. #hoerer}
    for _, art in ipairs(V.ARTEN) do
        local v = V.Holen(art)
        if not v then
            zeilen[#zeilen + 1] = art .. ": nicht vorhanden"
        else
            local liste = v["indikatoren"]
            -- Woher die Vorlage kommt, gehört in DIESE Zeile: sonst
            -- steht hier zweimal dieselbe Liste und niemand sieht,
            -- warum.
            local woher = ""
            if V.Geerbt(art) then
                woher = " [geerbt von " .. tostring(Quelle(art)) .. "]"
            end
            zeilen[#zeilen + 1] = string.format("%s: %sx%s, %d Indikatoren%s",
                art, tostring(v["breite"]), tostring(v["hoehe"]), #liste,
                woher)
            for i, e in ipairs(liste) do
                zeilen[#zeilen + 1] = string.format("  %d %s (%s/%s) %s %s,%s %s%s",
                    i, tostring(e.kennung), tostring(e.art), tostring(e.quelle),
                    tostring(e.anker), tostring(e.x), tostring(e.y),
                    tostring(e.ebene), e.an and "" or " [aus]")
            end
        end
    end
    return zeilen
end

-------------------------------------------------
-- Quellen nachziehen
--
-- Module melden Quellen bei S.rahmen.indikator an. V.Setzen prüft aber
-- gegen V.FELDER -- eine Quelle, die nur dort angemeldet ist, liesse
-- sich nicht speichern. Darum einmal beim Laden abgleichen, statt die
-- Liste an zwei Stellen zu pflegen.
-------------------------------------------------
-- Wie viele Quellen beim letzten Abgleich bekannt waren. Damit kostet
-- der Abgleich im Normalfall einen Vergleich und nicht eine Schleife.
local quellenStand = -1

-- Wird von V.Hinzufuegen und V.Setzen SELBST gerufen, nicht nur beim
-- Laden. Grund: ein Modul meldet seine Quelle beim Laden an und legt
-- im selben PLAYER_LOGIN seinen Vorgabe-Indikator -- und zwar BEVOR
-- Sana.lua dazu kommt, denn Lauscher feuern in Anmeldereihenfolge.
-- Hängt der Abgleich an Sana.lua, landet der Indikator mit
-- quelle = "fest" in SanaDB. Genau so ist es beim Zusammenführen
-- passiert. Eine Reihenfolgeabhängigkeit behebt man nicht, indem man
-- die Reihenfolge richtigstellt, sondern indem man sie wegnimmt.
function QuellenFrisch()
    local I = S.rahmen.indikator
    if not I or type(I.QUELLEN) ~= "table" then return end
    if #I.QUELLEN == quellenStand then return end
    V.QuellenNachziehen()
end

function V.QuellenNachziehen()
    local I = S.rahmen.indikator
    if not I or type(I.QUELLEN) ~= "table" then return 0 end
    local feld = nil
    for _, f in ipairs(V.FELDER) do
        if f.name == "quelle" then feld = f end
    end
    if not feld then return 0 end
    local da = {}
    for _, w in ipairs(feld.werte) do da[w] = true end
    local dazu = 0
    for _, name in ipairs(I.QUELLEN) do
        if not da[name] then
            feld.werte[#feld.werte + 1] = name
            da[name] = true
            dazu = dazu + 1
        end
    end
    quellenStand = #I.QUELLEN
    return dazu
end

-- Die Rahmenmasse einer Vorlage, mit Prüfung an EINER Stelle. Vorher
-- hat der Designer sie direkt geschrieben und selbst geklemmt -- dann
-- stehen die Grenzen an zwei Stellen und laufen auseinander.
V.MASSE_GRENZEN = {breite = {40, 300}, hoehe = {20, 120}}

-- MIT GESPERRT, und das ist eine Ergänzung zu den vier Wegen, die
-- in der Vorgabe genannt waren: die KNOPFMASSE sind Teil dessen, was
-- vererbt wird (Sp.ERBBAR nennt "vorlage" ausdrücklich als
-- "Knopfmasse und Indikatorenliste"). Bliebe dieser Weg offen, wäre
-- der Regler "Breite" im Designer der einzige, der durchschreibt --
-- und zwar in die Quelle.
function V.MassSetzen(art, name, wert)
    local gesperrt = Gesperrt(art)
    if gesperrt then return false, gesperrt end
    local v = V.Holen(art)
    if not v then return false end
    local g = V.MASSE_GRENZEN[name]
    if not g then return false end
    if type(wert) ~= "number" then return false end
    if wert < g[1] or wert > g[2] then return false end
    v[name] = math.floor(wert + 0.5)
    V.Geaendert(art)
    return true
end
