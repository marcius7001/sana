--[[
Designer: die Seite, auf der eine Vorlage von Hand gelegt wird.

WAS AN 0.5.0 FALSCH WAR, und was hier daraus folgt:

  * Die Vorschau war ein schwarzer Kasten. Sie lag in einem Rollrahmen,
    und die Teile entstanden, bevor die Vorlage gelesen war. Jetzt baut
    VorschauBauen jedes Mal aus V.Indikatoren neu auf, und im
    Trockenlauf wird nachgezählt, dass dabei wirklich Teile entstehen.
  * Die Eigenschaften hiessen "Art", "Quelle", "Wert" -- die Namen der
    Datenfelder. Jetzt sind sie nach ZWECK gegliedert ("Was wird
    gezeigt", "Wo", "Aussehen") und auf Deutsch benannt, und was zur
    gewählten Art nicht passt, ist nicht abgeblendet, sondern weg.
  * Es gab keine Texturauswahl und keinen Klassenfarbschalter.
  * Es gab einen Rollrahmen. Den gibt es nicht mehr: die Seite muss in
    den Inhaltsbereich passen. Siehe HOEHENRECHNUNG.

AUFBAU, seit 0.21.0
    +--------------------------------------------------------------+
    | [Vorlage v]            [Breite ----]   [Höhe ----]          |
    +------------------+-------------------------------------------+
    | Indikatorenliste | Was wird gezeigt  Text [......]           |
    |   ...            | [Art v]          [Quelle v]               |
    |   ... (11 Zeilen)| [Schrift ......] [Größe ----]            |
    |   ...            | Wo                                        |
    | Anlegen [Kat. v] | [Anker v]        [Ebene v]                |
    | [Entf][Ho][Run]  | [X ----]         [Y ----]                 |
    +------------------+-------------------------------------------+

    und daneben, frei verschiebbar, NICHT im Fenster:

    +-------------------------+
    | Spieler  140 x 46       |  <- Greifband
    +-------------------------+
    |   +-----------------+   |
    |   | die Vorschau in |   |
    |   | ORIGINALGROESSE |   |
    |   +-----------------+   |
    +-------------------------+

DIE VORSCHAU SCHWEBT, seit 0.21.0 -- sie sass bis 0.20.1 im linken
Fach und wurde dort verkleinert, und bei einem Knopf von 154 x 58
("das Frame-Template muss größer sein damit sauber postionieren kann")
band die Breite auf Faktor 1,30. Warum ein eigener Anker, warum seine
Position zur Vorlage gehört, warum das auch im Kampf erlaubt ist und
warum keine Kampfaufschiebung nötig ist: alles bei DIE VORSCHAU
SCHWEBT weiter unten.

DER KATALOG steht da, wo bis hierher der Knopf "Neu" stand, und das
ist eine Platzentscheidung: siehe LinksBauen. Was er ist und warum er
keine zweite Wahrheit anlegt, steht beim KATALOG weiter unten.

HOEHENRECHNUNG. Der Inhaltsbereich ist F.INHALT_BREITE (596) breit und
etwa 440 Einheiten hoch nutzbar. Davon geht ab:

    Kopfzeile (F.Spalten, ein Regler bestimmt die Höhe)   46 + 8
    Luft über dem Hauptteil                                    8
    ----------------------------------------------------------------
    bleibt für den Hauptteil                            etwa 372

Der Hauptteil ist in zwei Fächer geteilt: links 206 (Liste 286, Luft
8, Katalogreihe 24, Luft 4, Knopfreihe 24 -> 346, GEMESSEN 345; bis
0.20.1 standen darüber noch Vorschau 104 und Luft 8, die Liste hatte
182, und gemessen waren es 353), rechts 360. Rechts stapeln sich
ZWEI Bedienelemente je Reihe, je 175 breit, und die Reihen werden bei
jedem Auswahlwechsel neu gelegt -- was nicht passt, kostet dann auch
keinen Platz. Der höchste Fall ist "Symbol" mit der Texturauswahl:

    Überschrift "Was wird gezeigt" | [Text ....]              24
    [Art | Quelle]                                             24
    [Texturpfad mit Vorschau]                                  52
    Überschrift "Wo"                                          20
    [Anker | Ebene]                                            24
    [X | Y]                                                    46
    [Breite | Höhe]                                           46
    Überschrift "Aussehen"                                    20
    [Farbe | Klassenfarbe]                                     24
    [Ausrichtung | An]                                         24
    zehn Reihen mit 6 Luft                                     60
    ----------------------------------------------------------------
                                                              364

"Text" braucht 358 (ohne die Texturzeile, dafür mit [Schrift | Größe]
zu 46), "Fläche" und "Rahmen" brauchen 306.

DIESE ZAHLEN SIND DIE VON 0.20.0, und seit 0.24.0 sind die 372 kein
Riegel mehr: die rechte Spalte liegt in einem Rollfach und meldet
ihre Höhe selbst. Was sie heute wirklich brauchen, misst der
Trockenlauf bei jedem Lauf und gibt es aus ("rechte Spalte n von m").
Seit 0.63.0 ist die FLAECHE der höchste Fall -- sie trägt vier Reihen,
die keine andere Art hat (Eckradius, Rand, Schatten).

DIE FUENFTE ART UND DIE LASCHEN, seit 0.20.0.

Ein Aurenindikator trägt mehr Bedienelemente, als in die 372 passen:
Lage, Symbolgröße, Abstand, Entfernarten, Zauberkennungen, Höchstzahl,
Laufzeit, Stapelzahl, Wischer. Ein Rollrahmen wäre der naheliegende
Weg -- und genau der, der in 0.5.0 bewusst entfernt wurde (siehe oben).
Also wechselt der INHALT der rechten Spalte über LASCHEN (F.Laschen in
Oberflaeche/Fenster.lua, TabSystemTemplate mit kargem Rückfall), und
die Spalte bleibt so hoch wie heute.

    "Anzeige"  Punkt, Ebene, Versatz X/Y, Symbolgröße, Abstand, an
    "Filter"   nur eigene, Höchstzahl, Zauberkennungen, Entfernarten,
               Randfarbe
    "Zeit"     Laufzeit, Stapelzahl, Cooldownwischer

Die Laschenreihe sitzt direkt unter [Art | Inhalt]: die Laschen
regieren alles darunter, und die beiden Auswahlen darüber regieren die
Laschen. Für die vier alten Arten ist sie WEG und nicht leer -- Umlegen
schiebt zusammen, ihre gemessenen Höhen bleiben damit auf den Punkt
gleich.

GEMESSEN (Pruefung/designer_dry.lua, Abschnitt 14), nicht gerechnet:

    auren / Anzeige                         288 von 372
    auren / Zeit                            184
    auren / Filter, Quelle Buffs            206
    auren / Filter, Quelle Debuffs          236
    auren / Filter, Quelle Entfernbar       244

DER WO-BLOCK IST GETEILT. Punkt, Ebene und Versatz bedeuten bei einem
Aurenbehälter dasselbe wie bei einem Text; zwei Reglerpaare für
dieselben Felder wären zwei Stände derselben Sache. Breite und Höhe
dagegen NICHT: ein Behälter bemisst sich selbst (SetSize darauf wirft),
und der Platz nimmt die Symbolgröße.

WARUM DER TEXT NEBEN DER UEBERSCHRIFT STEHT. Der Schriftgrößenregler
(0.9.4) ist 46 hoch -- F.Regler ist immer 46 hoch. Eine eigene Reihe
dafür hätte "Text" auf 400 gebracht. Die Schriftwahl-Reihe war 40 hoch
und hatte links den Text und rechts die Schrift; jetzt trägt sie
Schrift und Größe (46, also +6), und der Text ist in die freie rechte
Hälfte der Überschriftsreihe gewandert (20 -> 24, also +4). 348 + 10 =
358. F.Feld trägt seine Beschriftung innen links, die Reihe liest sich
also als "Was wird gezeigt | Text [....]".

WARUM AUF EINER ATTRAPPE GEZOGEN WIRD, NIE AUF EINEM ECHTEN KNOPF:

  * Ein SetText mit einem geheimen Wert macht die Anker der Region UND
    aller daran hängenden geheim, die Ankerkette abwärts -- und
    UnitName darf geheim sein. Auf einem echten Knopf lieferten
    GetLeft() und GetPoint() danach Geheimwerte, und die
    Versatzrechnung beim Loslassen kippt: ein Vergleich mit einem
    Geheimwert wirft. Darum fasst die Vorschau nie eine Charakter an --
    I.Vorschau ruft I.Fuellen ohne charakter und bekommt die festen
    Beispielwerte.

    DAS GENUEGT NICHT, und das ist gemessen (0.55.1). Beim Ziehen auf
    der Vorlage "Ziel des Mitglieds" kamen GetLeft, GetBottom,
    GetWidth UND GetHeight der Region geheim, und die Rechnung warf.
    Woher der Geheimwert stammt, ist damit noch nicht beantwortet --
    die Rechnung hält ihn seitdem aus. Was ihn durchliess, war die
    falsche Frage: type(x) == "number" ist auf einem Geheimwert WAHR.
    Gefragt wird jetzt W.Lesbar, und zwar in Zahl() und vor jeder
    Rechnung mit einem Rahmenmass.
  * Die Vorschau ist ein UNGESCHUETZTER Rahmen. Geometrie (SetPoint,
    SetSize) ist darauf auch im Kampf erlaubt, auf einem Unit-Knopf
    nicht. Ein Designer, der im Kampf nichts verschieben kann, ist
    keiner.

ZIEHEN OHNE StartMoving. Der Greifrahmen hängt mit SetAllPoints an der
Region und rechnet in OnUpdate selbst SetPoint auf der Region --
StartMoving würde den Greifrahmen bewegen, und die Region müsste
hinterherziehen. Die Rechnung dahinter ist die aus 0.5.0, von
Prüfung/designer_dry.lua gedeckt, und steht unverändert in
BesterAnker.

TRAEGE: beim Laden entsteht nur diese Tabelle, die Seite und der Hörer
auf Vorlagenänderungen. Kein einziges Rahmenobjekt. Den Inhalt baut
F.Seite beim ersten Öffnen.
]]
local _, S = ...

S.oberflaeche = S.oberflaeche or {}
local D = {}
S.oberflaeche.designer = D

local F = S.oberflaeche.fenster
local St = S.oberflaeche.stil
local P = S.kern.pixel
local W = S.kern.werte
local Sp = S.kern.speicher

local SCHLUESSEL = "designer"

-------------------------------------------------
-- Maße
--
-- GERECHNET AUS F.InhaltBreite() und nicht festgeschrieben. Bis
-- 0.35.0 standen hier 206 + 10 + 360 = 576 -- das war die alte
-- Inhaltsbreite 596 minus zweimal Einzug. Als das Fenster in 0.34.0
-- auf 680 wuchs, blieben rechts 84 Einheiten ungenutzt liegen,
-- während die Beschriftungen der rechten Spalte abgeschnitten
-- wurden ("Name de...", "Über allem"). Der Nutzer hat genau das
-- gemeldet. Eine abgeschriebene Breite läuft beim nächsten Umbau
-- wieder aus dem Ruder; eine gerechnete nicht.
--
-- Die Fächer sind ABSICHTLICH ungleich breit: links reicht eine
-- Spalte für Namen, rechts müssen ZWEI Bedienelemente nebeneinander
-- stehen, und ein F.Liste braucht dafür mindestens 170. F.Spalten
-- legt nur gleich breite Fächer -- zwei Listen nebeneinander gehen
-- darin nicht.
--
-- DER ZUWACHS GEHT GANZ NACH RECHTS: die Namensliste links ist eine
-- Spalte kurzer Wörter, die von mehr Breite nichts hat. Rechts
-- stehen die Beschriftungen, die abgeschnitten wurden.
-------------------------------------------------
-- 200 UND NICHT MEHR 206 (0.59.1): das ist Blizzards Knopfbreite
-- (BLIZZ_KNOPF in Oberflaeche/Fenster.lua, Beleg steht dort), und
-- F.Knopf deckelt JEDEN Knopf darauf. Mit 206 war "Entfernen" sechs
-- Einheiten schmaler als die Spalte und stand damit weder links noch
-- rechts in der Flucht der anderen -- gemeldet mit Bild.
--
-- Die Spalte auf den Deckel zu legen loest es an der Wurzel: so
-- bekommt jeder Teil der Spalte dieselbe Breite, ohne dass irgendwo
-- gegen eine Grenze gerechnet wird.
local LINKS_BREITE = 200
local SPALTE_LUFT = 10          -- zwischen den beiden Fächern
local EINZUG = 10               -- wie F.Einhaengen es links lässt
-- UND SEIT 0.57.0 IST ES EINE RECHNUNG UND KEINE ZAHL. Das Fenster
-- laesst sich in der Breite ziehen, und "alles in die rechte Spalte"
-- heisst: diese Rechnung muss bei JEDEM Ruf neu laufen. Gefragt wird
-- darum F.InhaltBreite() -- die Breite von JETZT -- und nicht
-- F.INHALT_BREITE, das nur noch die Vorgabe ist.
--
-- EINE FUNKTION UND KEINE EIGENE BEMESSUNG: F.Nutzbreite nimmt eine
-- Funktion als Breite an und ruft sie bei jedem Nachziehen neu. Wer
-- sie als Breitenparameter weitergibt, waechst mit, ohne sich
-- anzumelden.
local function RechtsBreite()
    return math.max(360,
        F.InhaltBreite() + (F.FACH_LUFT or 0) - 2 * EINZUG
            - LINKS_BREITE - SPALTE_LUFT)
end

-- WAS IM FACH WIRKLICH PLATZ HAT (0.47.1). Beide Spalten sind
-- Rollfächer, und deren Sichtfenster ist um den Rollbalken schmaler
-- als die Spalte. Jeder Baustein rechnet ab hier mit der INHALTS-
-- breite; die Spaltenbreite gilt nur noch für den Halter selbst.
--
-- Gemeldet mit Bildschirmfoto: „das Interface ist rechts
-- abgeschnitten“ -- der zweite Regler jeder Reihe lag unter dem
-- Balken, und die Zahl dahinter war weg.
local function RechtsInhalt()
    return F.RollfachBreite(RechtsBreite())
end
-- LINKS BLEIBT EINE ZAHL, weil LINKS_BREITE eine ist: die Namensliste
-- behaelt ihre Breite, der ganze Zuwachs geht nach rechts.
local LINKS_INHALT = F.RollfachBreite(LINKS_BREITE)
-- Zwei Bedienelemente nebeneinander in der rechten Spalte.
local HALB_LUFT = 10
local function Halb()
    return math.floor((RechtsInhalt() - HALB_LUFT) / 2)
end
-- Wo die rechte Hälfte anfängt. Umlegen verbraucht das beim Legen,
-- darum zieht es sich nach einer Breitenaenderung nicht von selbst
-- nach -- siehe die Bemessung bei Aufbauen.
local function HalbX()
    return Halb() + HALB_LUFT
end
local REIHE_LUFT = 6            -- zwischen zwei Reihen rechts
-- UEBER EINER ABSCHNITTSUEBERSCHRIFT zusaetzlich (0.129.0): "Wo" und
-- "Aussehen" klebten an der Reihe darueber wie eine weitere Zeile.
D.KOPF_LUFT = 10
-- Luft über der ERSTEN Reihe der rechten Spalte (0.157.2). Gemeldet
-- mit Bild: "die Überschrift 'Was wird gezeigt' liegt sehr nah an der
-- oben im Fenster" -- sie stand bündig an der Oberkante des Fachs.
D.OBEN_LUFT = 8
local LUFT = 8

-- DIE VORSCHAU LIEGT NICHT MEHR IM LINKEN FACH, seit 0.21.0. Darum
-- gibt es hier keine VORSCHAU_HOEHE mehr: sie war die Höhe des
-- Faches, gegen die die Vorschau verkleinert wurde. Was die
-- schwebende Vorschau braucht, steht bei DIE VORSCHAU SCHWEBT.
local VORSCHAU_RAND = 6         -- Luft zwischen Kastenrand und Knopf
local ANKER_BAND = 16           -- Höhe des Greifbandes über dem Kasten

-- DIE LUPE (0.23.0): wie stark die schwebende Vorschau vergroessert
-- wird. Die zweite Hälfte dessen, was 0.21.0 begonnen hat -- dort
-- flog die automatische VERKLEINERUNG heraus, hier kommt die
-- willentliche VERGROESSERUNG dazu.
--
-- NUR HINAUF, 1 bis 4. Unter 1 wäre genau die Pixelgenauigkeit weg,
-- um die es beim Legen geht -- und verkleinern musste niemand, seit
-- die Vorschau schwebt und nicht mehr in ein Fach passen muss.
-- Gerechnet, nicht geraten: bei 4 ist ein Gruppenknopf von 100 x 40
-- auf dem Schirm 400 x 160 groß, ein Indikator von 16 Einheiten also
-- 64 -- da ist ein einzelner Bildpunkt Versatz mit der Maus zu
-- treffen. Bei 8 wäre ein 100er Knopf 800 Einheiten breit, also
-- breiter als die halbe Oberfläche bei 16:9 (1366), und der Riegel
-- schoebe ihn dauernd an die Kante.
--
-- SCHRITT 0,25 und nicht feiner. Die Lupe ist ein Arbeitsmittel und
-- kein pixelgenauer Wert (anders als Kern/Skala, wo der Vorschlag ein
-- Bildpunktquotient ist und ein grobes Gitter genau das Gemeinte
-- zerstoert hätte) -- dreizehn Rasten sind mit der Maus zu treffen,
-- hundertzwanzig nicht.
local LUPE_MIN = 1
local LUPE_MAX = 4
local LUPE_SCHRITT = 0.25
-- EINE ZEILE, NICHT ZWEI, und 20 statt 26 (0.24.0).
--
-- Der Fehlerbericht des Nutzers: "die Liste mit den aktivierten
-- Indikatoren ist unformatiert". Bis 0.23.0 trug jede Zeile ZWEI
-- Texte untereinander -- die Kennung und darunter "Text - Name der
-- Charakter" --, und beides war Prosa in derselben Spalte.
--
-- Jetzt: der Name links, rechts ein 16er Symbol für die ART. So
-- macht es der eigene Vorgänger in genau dieser Liste
-- (dort: Knopf 20 hoch,
-- typeIcon 16 x 16 bei RIGHT -2), und so hoch ist auch Blizzards
-- eigene Kategorienzeile (SettingsCategoryListButtonTemplate,
-- Blizzard_CategoryList.xml:49-50, <Size x="175" y="20"/>).
local LISTE_ZEILE = 20

-- KEIN LISTE_MAX MEHR, und das ist die offene Schuld "Seitenblaetterung"
-- von 0.5.0, erledigt statt entschaerft: die Liste liegt seit 0.24.0 in
-- einem F.Rollfach. Wer dreissig Indikatoren legt, rollt eben. Bis
-- 0.23.0 stand in der letzten Zeile "... n weitere" und der Rest war
-- gar nicht zu erreichen.
--
-- Die Höhe des Fachs ist seitdem keine Zahl mehr, sondern das, was
-- zwischen Oberkante und Knopfreihen uebrig bleibt.

-- Die Symbole der fünf Arten. Sana erzeugt sie selbst
-- (Media/Arten/Grafiken_erzeugen.py, nach dem Muster der
-- Entfernarten) -- es gibt in den beiden Quellbaeumen keinen Atlas,
-- der Text, Fläche, Rahmen und Auren unterscheidbar zeigt, und ein
-- Atlas, den nur EIN Baum kennt, ist für Sana unbrauchbar.
--
-- Der Pfad wird aus dem ARTNAMEN gebaut, nicht aus einer zweiten
-- Tabelle: eine Art, die dazukommt, braucht dann nur ihre Datei.
local ART_ORDNER = "Interface\\AddOns\\" .. S.NAME .. "\\Media\\Arten\\"

-- 16, wie im Vorgänger und wie jedes andere kleine Symbol in Sana.
local ART_SYMBOL_MASS = 16

-- DER AUGENSCHALTER je Listenzeile (0.70.0). 12 und nicht 16: er steht
-- neben dem Artsymbol in einer Zeile von 20, und zwei gleich grosse
-- Felder nebeneinander lesen sich als Paar -- der Schalter soll aber
-- als das kleinere Zeichen dahinter erscheinen.
local AUGE_MASS = 12
-- Gefuellt heisst sichtbar, fast leer heisst verborgen. Die zwei
-- Farben kommen aus St.FARBE und nicht aus eigenen Zahlen: wer das
-- Aussehen des Fensters aendert, aendert sie mit.
-- Seit 0.117.2 die Tabellen der Palette selbst und keine Abschrift:
-- ein Farbthema schreibt in sie hinein.
local AUGE_VOLL = St.FARBE.pfeil
local AUGE_LEER = St.FARBE.spur

local function ArtSymbolPfad(art)
    if type(art) ~= "string" or art == "" then return nil end
    return ART_ORDNER .. art .. "32.tga"
end
local KNOPF_BREITE = 98
local PFEIL_BREITE = 48         -- Hoch und Runter, zwei neben Entfernen
local KNOPF_HOEHE = 24          -- wie die Zeilenhöhe eines F.Knopf

-- Maße der Vorlage. Die Grenzen sind die der echten Knöpfe, nicht die
-- der Vorschau: was breiter ist als das Fach, wird in der Vorschau
-- verkleinert gezeigt (siehe VorschauBauen).
--
-- SIE STEHEN IN Kern/Vorlage.MASSE_GRENZEN, und nur dort. Bis 0.17.0
-- standen sie zweimal da -- hier als vier Zahlen und dort als die
-- Grenzen, gegen die V.MassSetzen prüft. Die Kommentare an
-- V.MassSetzen und an MassSetzen weiter unten sagten beide, dass eine
-- Grenze in zwei Dateien auseinanderläuft; die vier Zahlen standen
-- trotzdem noch hier. Die Zahlen unten sind nur noch der Rückfall,
-- wenn Kern/Vorlage.lua fehlt -- dann baut die Seite ohnehin nur einen
-- Hinweis.
local MASS_RUECKFALL = {breite = {40, 300}, hoehe = {20, 120}}

-- DIE SCHRITTWEITE DER ZAHLENREGLER, für die Massregler in der
-- Kopfzeile und für x/y/breite/hoehe der Indikatoren dieselbe. Die
-- Begründung steht bei ZahlRegler weiter unten -- kurz: eine
-- groebere Schrittweite rastet den Wert, den das ZIEHEN auf der
-- Vorschau geschrieben hat, und damit loegen Regler und Vorlage
-- einander an.
local SCHRITT = 1

local MARKE = {1, 0.82, 0, 0.9}     -- Farbe der Auswahlmarkierung
local UMRISS = {0.7, 0.7, 0.8, 0.7} -- Farbe des Umrisses um die Vorschau

-- Die neun Ankerpunkte, in derselben Reihenfolge wie in
-- Kern/Vorlage.lua. Hier stehen sie nur für die Suche nach dem besten
-- Anker; die Auswahlliste liest ihre Werte aus V.FELDER.
local ANKER = {
    "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT",
    "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT",
}

-------------------------------------------------
-- Deutsche Namen
--
-- Nach ZWECK benannt, nicht nach Datenfeld: "Fester Text" statt
-- "fest", "Fläche" statt "kasten". Was hier fehlt, zeigt sich selbst
-- (Wort()) -- eine neue Quelle wie "aggro" erscheint also auch ohne
-- Eintrag, nur ohne schönen Namen.
-------------------------------------------------
local ART_NAME = {
    ["text"] = "Text", ["symbol"] = "Symbol",
    ["kasten"] = "Fläche", ["rahmen"] = "Rahmen",
    -- DIE NAMEN SEIT 0.82.0 NACH BLIZZARDS SPRACHGEBRAUCH: "Leiste"
    -- statt "Balken", "Gesundheit" statt "Leben", "Eintreffende
    -- Heilung" (so heisst die Option im Schlachtzugsfenster des
    -- Clients). Die SCHLUESSEL links bleiben, wie sie gespeichert
    -- sind.
    ["auren"] = "Auren", ["faehigkeiten"] = "Zauberleiste",
    ["heilvorschau"] = "Eintreffende Heilung",
    ["ressourcen"] = "Ressourcenleiste",
    ["punkte"] = "Klassenressourcen",
    ["lebensbalken"] = "Gesundheitsleiste",
}
local QUELLE_NAME = {
    ["fest"] = "Fester Text", ["name"] = "Name des Charakters",
    ["leben"] = "Gesundheit", ["kraft"] = "Ressource",
    -- "Bedrohung" und nicht "Aggro": so entschieden ("wir nehmen
    -- Bedrohung"); der Client nennt seine Option
    -- "Bedrohungsmarkierung".
    ["klasse"] = "Klassenfarbe", ["aggro"] = "Bedrohung",
    ["aggroprozent"] = "Bedrohung in Prozent",
    -- Die neun aus Module/Zustand.lua. Sie stehen hier und nicht
    -- dort, aus demselben Grund wie alle anderen: ein Modul kennt
    -- seine Quelle, die Oberfläche kennt ihren deutschen Namen. Was
    -- hier fehlt, zeigt sich selbst (Wort()).
    ["status"] = "Zustand (tot, offline, AFK ...)",
    ["rolle"] = "Rolle", ["anfuehrer"] = "Anführer",
    ["assistent"] = "Assistent", ["haupttank"] = "Haupttank",
    ["hauptassistent"] = "Hauptassistent",
    ["totem1"] = "Totem 1", ["totem2"] = "Totem 2",
    ["totem3"] = "Totem 3", ["totem4"] = "Totem 4",
    ["spricht"] = "Spricht (Sprachchat)", ["ehre"] = "Ehrenstufe",
    ["kampfzahl"] = "Kampfzahlen",
    ["kampf"] = "Im Kampf",
    ["bereit"] = W.Clienttext("READY_CHECK", "Bereitschaft"),
    ["marker"] = "Zielmarkierungssymbol", ["stufe"] = "Stufe und Art",
    ["einstufung"] = "Elite/Selten", ["zielzahl"] = "Zielzähler",
    ["erholt"] = "Erholt (Gasthaus, Stadt)",
    -- Die drei aus Module/Auren.lua. Sie stehen hier und nicht dort,
    -- aus demselben Grund wie alle anderen: ein Modul kennt seine
    -- Quelle, die Oberfläche kennt ihren deutschen Namen.
    ["aurenBuffs"] = "Buffs",
    ["aurenDebuffs"] = "Debuffs",
    ["aurenEntfernbar"] = "Bannbare Debuffs",
    ["aurenDefensiv"] = "Defensive Cooldowns",
    ["aurenExtern"] = "Externe Defensive",
    ["aurenBoss"] = "Boss-Debuffs",
    -- Die sechs aus 0.88.0 (Module/Zustand.lua).
    ["meinziel"] = "Mein Ziel", ["phase"] = "Andere Phase",
    ["uebernommen"] = "Übernommen",
    ["belebung"] = "Wiederbelebung", ["beschwoerung"] = "Beschwörung",
    ["kontrolle"] = "Kontrollverlust",
    ["privat"] = "Private Aura 1",
    ["privat2"] = "Private Aura 2",
    ["pvp"] = "PvP", ["gruppennummer"] = "Gruppennummer",
    ["besitzer"] = "Besitzer des Begleiters",
    ["namebesitzer"] = "Name mit Besitzer",
    -- 0.129.0: stand als rohes "warnung" in der Liste.
    ["warnung"] = "Gesundheitswarnung",
    -- 0.143.0, Module/Manaampel.lua.
    ["manaampel"] = "Heilermana",
    -- Und diese neun ebenso (gefunden von Pruefung/guss_dry.lua): sie
    -- sind an ihre Art gebunden und standen darum nie zur Wahl, aber
    -- GEZEIGT wurden sie -- als "portraitKlasse" oder "faehigkeiten".
    -- Dieselben Worte wie im Katalog und in der Liste "Art".
    ["lebensbalken"] = "Gesundheitsleiste",
    ["ressourcen"] = "Ressourcenleiste",
    ["punkte"] = "Klassenressourcen",
    ["faehigkeiten"] = "Zauberleiste",
    ["heilvorschau"] = "Eintreffende Heilung",
    ["portrait"] = "Porträt (Charakter)",
    ["portraitKlasse"] = "Porträt (Klasse)",
    ["portrait3d"] = "Porträt (3D)",
    ["mouseover"] = "Mouseover",
}
D.QUELLE_NAME = QUELLE_NAME
-- "fest" heisst nur bei einem TEXT "Fester Text". Ein Rahmen, eine
-- Flaeche oder ein Symbol mit dieser Quelle ist einfach immer da.
D.FEST_SONST = "Immer sichtbar"
local ANKER_NAME = {
    ["TOPLEFT"] = "Oben links", ["TOP"] = "Oben",
    ["TOPRIGHT"] = "Oben rechts", ["LEFT"] = "Links",
    ["CENTER"] = "Mitte", ["RIGHT"] = "Rechts",
    ["BOTTOMLEFT"] = "Unten links", ["BOTTOM"] = "Unten",
    ["BOTTOMRIGHT"] = "Unten rechts",
}
-- An D und nicht lokal: die Datei steht an der Grenze von 200 Namen.
D.WACHSTUM_NAME = {
    ["rechtsunten"] = "Nach rechts unten", ["linksunten"] = "Nach links unten",
    ["rechtsoben"] = "Nach rechts oben", ["linksoben"] = "Nach links oben",
}
local AUSRICHTUNG_NAME = {
    ["LEFT"] = "Linksbündig", ["CENTER"] = "Zentriert",
    ["RIGHT"] = "Rechtsbündig",
}
-- Die drei Portraitformen (0.47.0). "weich" heißt abgerundet mit dem
-- Radius darunter, "rund" nimmt Blizzards Kreismaske.
local PFORM_NAME = {
    ["eckig"] = "Eckig", ["weich"] = "Abgerundet", ["rund"] = "Rund",
}
local EBENE_NAME = {
    ["flaeche"] = "Hinter den Leisten",
    -- 0.28.0: der Platz für eine Kopfleiste -- über den Balken, aber
    -- unter Namen und Stufe. Der Name sagt, WOFUER sie da ist; dass sie
    -- technisch Ebene 5 ist, hilft beim Stellen nicht weiter.
    ["mitte"] = "Über den Leisten, unter dem Text",
    ["ueber"] = "Über allem",
}
-- Die deutschen Namen der sechs Vorlagen stehen NICHT hier: eine
-- Vorlagenart ist seit 0.9.4 einer der sechs Rahmen, und deren Namen
-- führt Oberflaeche/Fenster.lua in F.RAHMEN_NAME. Eine Abschrift wäre
-- die nächste, die beim Hinzufügen eines Rahmens vergessen wird --
-- und dann stünde im Designer "zielziel" und auf der Seite daneben
-- "Ziel des Ziels".
local function VorlagenName(art)
    local namen = (type(F) == "table" and type(F.RAHMEN_NAME) == "table")
        and F.RAHMEN_NAME or nil
    local n = namen and namen[art] or nil
    if type(n) == "string" then return n end
    return tostring(art)
end

-------------------------------------------------
-- DER KATALOG: fertige Indikatoren zum Anlegen
--
-- EIN KATALOGEINTRAG IST KEIN NEUER INDIKATORTYP. Er ist ein Satz
-- VORGABEN über die Felder, die V.FELDER ohnehin hat -- nichts
-- weiter. Angelegt wird damit ein ganz gewöhnlicher Eintrag über
-- V.Hinzufuegen, und danach weiß niemand mehr, dass er aus dem
-- Katalog kam: er ist änderbar wie jeder andere, lässt sich
-- verschieben, umfärben, abschalten. Eine zweite Wahrheit entsteht
-- hier also nicht, und der Trockenlauf hält das fest -- er prüft, dass
-- JEDER Schlüssel eines Katalogeintrags ein Feldname aus V.FELDER ist.
--
-- WARUM ES DEN KATALOG BRAUCHT. Bis hierher legte man einen Indikator
-- an ("Neu") und stellte Art und Inhalt von Hand -- mit sechzehn
-- Quellen und fünf Arten sind das achtzig Kombinationen, von denen die
-- meisten unsinnig sind. Der Katalog nennt die, die etwas zeigen, und
-- zwar mit dem Namen, unter dem der Nutzer sie kennt.
--
-- DIE VORGABEWERTE sind EIN zusammenhängendes Bild für den
-- Gruppenknopf (100 x 40, die Vorgabe aus Kern/Vorlage.MASSE), und
-- zwar dieses:
--
--     +------------------------------------------+
--     | Name                 [Anf][Rolle]        |   oben
--     | Stufe       [Marker/Bereit/Status]  Ziel |   Mitte
--     | Ressource     [Kampf] Einstufung  Leben  |   unten
--     +------------------------------------------+
--
-- Die Begründung dahinter, Zeile für Zeile:
--
--   * Name oben links und Leben unten rechts sind schon die Vorgaben
--     von Kern/Vorlage.Vorgaben. Der Katalog weicht davon nicht ab --
--     zwei verschiedene Vorgaben für denselben Indikator wären die
--     zweite Wahrheit, die er gerade nicht sein soll.
--   * Die Ressource kommt unten LINKS, gegenüber dem Leben: zwei
--     Zahlen in derselben Ecke überdecken sich, und welche oben liegt,
--     entscheidet dann die Reihenfolge in der Liste.
--   * Rolle und Anführer sind kleine Symbole (12) und gehören in die
--     obere rechte Ecke -- die einzige, in der kein Text steht. Der
--     Anführer sitzt 16 weiter innen, also genau links neben der
--     Rolle: beide 12 breit, 4 Luft.
--   * Marker, Bereitschaftsprüfung und Zustand liegen alle in der
--     MITTE und alle 16 groß. Das ist Absicht und kein Versehen: sie
--     treten nie gleichzeitig auf (ein Toter bekommt keine
--     Bereitschaftsprüfung), sie sind das Wichtigste, was ein Knopf zu
--     sagen hat, und die Mitte ist die einzige Stelle, die auch auf
--     einem 60 x 20 großen Zielknopf noch frei ist.
--   * Der Zielzähler steht rechts in der Mitte: eine einzelne Ziffer,
--     rechtsbündig, dort wo sonst nichts liegt.
--   * "Marker (Ziel)" ist derselbe Marker, aber für den KLEINEN
--     Zielknopf (gruppenziel, 60 x 20): 10 statt 16 und links statt
--     mittig, weil in der Mitte dieses Knopfes der Name steht. Zwei
--     Einträge auf EINER Quelle, und das ist richtig so -- der
--     Zielknopf trägt den Token "raid3target" (Rahmen/Gruppenziel.lua),
--     ein Markerindikator darauf liest also von selbst den Marker des
--     Ziels. Eine zweite Quelle dafür wäre dieselbe Abfrage unter
--     zweitem Namen.
--   * Aggro (Rand) ist der Eintrag, den Module/Aggro.lua selbst legt:
--     Art "rahmen", Breite und Höhe 0, also der ganze Knopf. Hier
--     steht er, damit man ihn WIEDERBEKOMMT, wenn man ihn gelöscht hat
--     -- der Merker "gelegt" bringt ihn nie zurück.
--   * Aggro (Leiste) ist dasselbe als 3 Einheiten hoher Streifen am
--     oberen Rand. Breite 100 und nicht 0: eine Fläche mit Breite 0
--     bekommt in Rahmen/Indikator.lua das Mindestmass 12, und ein
--     12 breiter Streifen ist keine Leiste. 100 ist die Vorgabebreite
--     des Gruppenknopfes; auf einem anderen Knopf zieht der Nutzer
--     nach.
--   * "Leerer Text" ist der Eintrag, der den Knopf "Neu" ersetzt --
--     dieselben Vorgaben, die V.NeuerEintrag ohnehin setzt. Er steht
--     als erster, damit die Liste auch das kann, was der Knopf konnte.
--
-- Der Totenkopf für "Statussymbol" ist Blizzards eigene Grafik
-- (Blizzard_ChatFrameBase/Shared/ChatFrameConstants.lua:38, in beiden
-- Quellbäumen) -- eine gewöhnliche Datei, kein Atlas. Marker und
-- Anführer bekommen KEINEN Pfad: den kennt die Quelle selbst
-- (Module/Zustand.lua), und ein zweites Mal hier wäre die zweite
-- Wahrheit.
-------------------------------------------------
local TOTENKOPF = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8"

local KATALOG = {
    {name = "Leerer Text", gruppe = "Texte",
        vorgabe = {kennung = "text",
        art = "text", quelle = "fest", wert = "",
        anker = "TOPLEFT", x = 3, y = -2}},
    -- DER NAMENSTEXT KUERZT AB WERK EIN (0.72.0). Die FELDvorgabe in
    -- Kern/Vorlage bleibt aus -- hier steht sie an, weil ein Name der
    -- Fall IST, fuer den der Haken gebaut wurde: "Abgesandte des
    -- Kriegshymnenklans" ist breiter als jeder Gruppenknopf.
    --
    -- Das gilt fuer NEU angelegte Namenstexte. Ein Indikator, der
    -- schon in einer Vorlage steht, behaelt seinen Stand -- eine
    -- Wanderung, die bestehende Einstellungen umstellt, waere ein
    -- Eingriff in die Arbeit des Nutzers.
    {name = "Namenstext", gruppe = "Texte",
        vorgabe = {kennung = "name",
        art = "text", quelle = "name", anker = "TOPLEFT", x = 3, y = -2,
        klassenfarbe = true, einkuerzen = true}},
    {name = "Statustext", gruppe = "Texte",
        vorgabe = {kennung = "status",
        art = "text", quelle = "status", anker = "CENTER", x = 0, y = 0,
        ausrichtung = "CENTER", farbe = {1, 0.35, 0.35, 1}}},
    {name = "Gesundheitstext", gruppe = "Texte",
        vorgabe = {kennung = "leben",
        art = "text", quelle = "leben", anker = "BOTTOMRIGHT",
        x = -3, y = 2, ausrichtung = "RIGHT"}},
    {name = "Ressourcentext", gruppe = "Texte",
        vorgabe = {kennung = "kraft",
        art = "text", quelle = "kraft", anker = "BOTTOMLEFT",
        x = 3, y = 2, ausrichtung = "LEFT"}},
    {name = "Statussymbol", gruppe = "Zustand",
        vorgabe = {kennung = "statussymbol",
        art = "symbol", quelle = "status", wert = TOTENKOPF,
        anker = "CENTER", x = 0, y = 0, breite = 16, hoehe = 16}},
    {name = "Rollensymbol", gruppe = "Gruppe und Rollen",
        vorgabe = {kennung = "rolle",
        art = "symbol", quelle = "rolle", anker = "TOPRIGHT",
        x = -2, y = -2, breite = 12, hoehe = 12}},
    {name = "Anführersymbol", gruppe = "Gruppe und Rollen",
        vorgabe = {kennung = "anfuehrer",
        art = "symbol", quelle = "anfuehrer", anker = "TOPRIGHT",
        x = -18, y = -2, breite = 12, hoehe = 12}},
    -- DREI KLEINE ZEICHEN (0.168.28). Der Assistent sitzt auf dem
    -- Platz des Anführers -- niemand ist beides. Haupttank und
    -- Hauptassistent teilen sich den Platz links daneben.
    {name = "Assistentensymbol", gruppe = "Gruppe und Rollen",
        vorgabe = {kennung = "assistent",
        art = "symbol", quelle = "assistent", anker = "TOPRIGHT",
        x = -18, y = -2, breite = 12, hoehe = 12}},
    {name = "Haupttanksymbol", gruppe = "Gruppe und Rollen",
        vorgabe = {kennung = "haupttank",
        art = "symbol", quelle = "haupttank", anker = "TOPRIGHT",
        x = -34, y = -2, breite = 12, hoehe = 12}},
    {name = "Hauptassistentensymbol", gruppe = "Gruppe und Rollen",
        vorgabe = {kennung = "hauptassistent",
        art = "symbol", quelle = "hauptassistent", anker = "TOPRIGHT",
        x = -34, y = -2, breite = 12, hoehe = 12}},
    -- DER REST VON BLIZZARDS UNITFRAMES (0.168.32). Die Totems
    -- gehören an den eigenen Charakter; vier Plätze nebeneinander
    -- unten links IM Unitframe. Nicht darunter: was übersteht, lässt
    -- den Kasten der Vorschau wachsen und liegt über dem nächsten
    -- Unitframe.
    {name = "Totem 1", gruppe = "Zustand",
        vorgabe = {kennung = "totem1", art = "symbol", quelle = "totem1",
        anker = "BOTTOMLEFT", x = 2, y = 2, breite = 16, hoehe = 16}},
    {name = "Totem 2", gruppe = "Zustand",
        vorgabe = {kennung = "totem2", art = "symbol", quelle = "totem2",
        anker = "BOTTOMLEFT", x = 20, y = 2, breite = 16, hoehe = 16}},
    {name = "Totem 3", gruppe = "Zustand",
        vorgabe = {kennung = "totem3", art = "symbol", quelle = "totem3",
        anker = "BOTTOMLEFT", x = 38, y = 2, breite = 16, hoehe = 16}},
    {name = "Totem 4", gruppe = "Zustand",
        vorgabe = {kennung = "totem4", art = "symbol", quelle = "totem4",
        anker = "BOTTOMLEFT", x = 56, y = 2, breite = 16, hoehe = 16}},
    {name = "Sprachchat-Symbol", gruppe = "Gruppe und Rollen",
        vorgabe = {kennung = "spricht", art = "symbol", quelle = "spricht",
        anker = "TOPLEFT", x = 2, y = -2, breite = 14, hoehe = 14}},
    {name = "Ehrenstufe", gruppe = "Texte",
        vorgabe = {kennung = "ehre", art = "text", quelle = "ehre",
        anker = "BOTTOMRIGHT", x = -2, y = 2}},
    {name = "Kampfzahlen", gruppe = "Texte",
        vorgabe = {kennung = "kampfzahl", art = "text", quelle = "kampfzahl",
        anker = "CENTER", x = 0, y = 0}},
    {name = "Kampfsymbol", gruppe = "Zustand",
        vorgabe = {kennung = "kampf",
        art = "symbol", quelle = "kampf", anker = "BOTTOM",
        x = 0, y = 2, breite = 12, hoehe = 12}},
    -- NUR AM EIGENEN CHARAKTER (0.75.0): IsResting nimmt keine
    -- Einheit. 20 x 20 ist der Rahmen, in dem Blizzards Zzz am
    -- Spielerrahmen sitzt (PlayerFrame.xml:395-396).
    {name = "Erholt-Symbol", gruppe = "Zustand",
        vorgabe = {kennung = "erholt",
        art = "symbol", quelle = "erholt", anker = "TOPLEFT",
        x = 2, y = -2, breite = 20, hoehe = 20}},
    {name = W.Clienttext("READY_CHECK", "Bereitschaft"),
        gruppe = "Gruppe und Rollen", vorgabe = {kennung = "bereit",
        art = "symbol", quelle = "bereit", anker = "CENTER",
        x = 0, y = 0, breite = 16, hoehe = 16}},
    {name = "Zielmarkierungssymbol (Spieler)", gruppe = "Gruppe und Rollen",
        vorgabe = {kennung = "marker",
        art = "symbol", quelle = "marker", anker = "CENTER",
        x = 0, y = 0, breite = 16, hoehe = 16}},
    {name = "Zielmarkierungssymbol (Ziel)", gruppe = "Gruppe und Rollen",
        vorgabe = {kennung = "markerziel",
        art = "symbol", quelle = "marker", anker = "LEFT",
        x = 2, y = 0, breite = 10, hoehe = 10}},
    {name = "Stufe und Art", gruppe = "Texte",
        vorgabe = {kennung = "stufe",
        art = "text", quelle = "stufe", anker = "LEFT",
        x = 3, y = 0, ausrichtung = "LEFT"}},
    {name = "Elite/Selten", gruppe = "Texte",
        vorgabe = {kennung = "einstufung",
        art = "text", quelle = "einstufung", anker = "BOTTOM",
        x = 0, y = 2, ausrichtung = "CENTER"}},
    {name = "Zielzähler", gruppe = "Texte",
        vorgabe = {kennung = "zielzahl",
        art = "text", quelle = "zielzahl", anker = "RIGHT",
        x = -3, y = 0, ausrichtung = "RIGHT"}},
    -- DIE SECHS AUS 0.88.0 (Module/Zustand.lua). Die drei Symbole
    -- liegen in der Mitte, wo sie Blizzards Schlachtzugsrahmen zeigt
    -- (centerStatusIcon); wer zwei davon zugleich will, rückt sie.
    {name = "Phasen-Symbol", gruppe = "Zustand",
        vorgabe = {kennung = "phase",
        art = "symbol", quelle = "phase", anker = "CENTER",
        x = 0, y = 0, breite = 18, hoehe = 18}},
    {name = "Wiederbelebungs-Symbol", gruppe = "Zustand",
        vorgabe = {kennung = "belebung",
        art = "symbol", quelle = "belebung", anker = "CENTER",
        x = 0, y = 0, breite = 18, hoehe = 18}},
    {name = "Beschwörungs-Symbol", gruppe = "Zustand",
        vorgabe = {kennung = "beschwoerung",
        art = "symbol", quelle = "beschwoerung", anker = "CENTER",
        x = 0, y = 0, breite = 18, hoehe = 18}},
    {name = "PvP-Symbol", gruppe = "Zustand",
        vorgabe = {kennung = "pvp",
        art = "symbol", quelle = "pvp", anker = "TOPLEFT",
        x = 2, y = -2, breite = 16, hoehe = 16}},
    {name = "Gruppennummer", gruppe = "Texte",
        vorgabe = {kennung = "gruppennummer",
        art = "text", quelle = "gruppennummer", anker = "BOTTOMRIGHT",
        x = -3, y = 3, ausrichtung = "RIGHT"}},
    -- ZU WEM EIN BEGLEITER GEHÖRT (0.150.0). Zwei Einträge für zwei
    -- Wünsche: der Besitzer allein, klein unter dem Namen -- oder beides
    -- in einem Text, als Ersatz für den Namenstext.
    {name = "Besitzer des Begleiters", gruppe = "Texte",
        vorgabe = {kennung = "besitzer",
        art = "text", quelle = "besitzer", anker = "BOTTOM",
        x = 0, y = 3, ausrichtung = "CENTER"}},
    {name = "Name mit Besitzer", gruppe = "Texte",
        vorgabe = {kennung = "namebesitzer",
        art = "text", quelle = "namebesitzer", anker = "CENTER",
        x = 0, y = 0, ausrichtung = "CENTER"}},
    -- DIE ZWEI PORTRAITS, seit 0.22.0. Verlangt war genau das: "es
    -- fehlt noch das Portrait des Spielers in der Liste steht auch im
    -- Vorgänger".
    --
    -- ZWEI EINTRAEGE AUF ZWEI QUELLEN, nicht zwei auf einer: das Bild
    -- der Einheit und das Klassensymbol sind zwei verschiedene
    -- Anzeigen und nicht dieselbe an zwei Stellen (anders als bei
    -- "Marker (Spieler)" und "Marker (Ziel)", wo dieselbe Quelle nur
    -- anders liegt). Die Begründung, warum es keine dritte Antwort
    -- und kein neues Feld dafür gibt, steht in Module/Portrait.lua.
    --
    -- OBEN LINKS UND 26 GROSS. Begründung:
    --   * Ein Portrait ist das einzige, was sich im Knopf nicht auf
    --     12 oder 16 Einheiten zusammenschieben lässt und trotzdem
    --     erkennbar bleibt -- es ist ein Gesicht, kein Zeichen. 26
    --     von 40 Einheiten Knopfhoehe lässt oben und unten je 7
    --     Luft.
    --   * Links, weil rechts oben Rolle (TOPRIGHT) und Anführer
    --     (TOPRIGHT -18) liegen und in der Mitte Marker,
    --     Bereitschaft und Zustand. Links oben steht in der
    --     Vorgabelage nur der Name, und den schiebt der Nutzer mit
    --     einem Griff daneben -- ein Portrait, das von Anfang an
    --     über dem Marker liegt, sieht nach "kaputt" aus.
    --   * KEIN Pfad: das Rueckfallbild kennt die Quelle selbst
    --     (Module/Portrait.lua). Ein zweites Mal hier wäre die
    --     zweite Wahrheit -- derselbe Grund wie bei Marker und
    --     Anführer.
    {name = "Porträt (Charakter)", gruppe = "Aussehen",
        vorgabe = {kennung = "portrait",
        art = "symbol", quelle = "portrait", anker = "TOPLEFT",
        x = 2, y = -2, breite = 26, hoehe = 26}},
    {name = "Porträt (Klasse)", gruppe = "Aussehen",
        vorgabe = {kennung = "portraitklasse",
        art = "symbol", quelle = "portraitKlasse", anker = "TOPLEFT",
        x = 2, y = -2, breite = 26, hoehe = 26}},
    -- 0.87.0: "mit dem 3D animierten Bild des Charakters (Kopf)".
    -- Größer als die flachen: bei 26 ist von einem Kopf nichts zu
    -- erkennen. Begründung und Grenzen in Module/Portrait3D.lua.
    {name = "Porträt (3D)", gruppe = "Aussehen",
        vorgabe = {kennung = "portrait3d",
        art = "symbol", quelle = "portrait3d", anker = "TOPLEFT",
        x = 2, y = -2, breite = 40, hoehe = 40,
        -- 0.156.0: ein neues 3D-Portrait wird bei Tod schwarzweiß;
        -- abschaltbar am Indikator.
        portraitGrauTot = true}},
    -- DER ZIERRAHMEN IM KATALOG (0.109.1). Gemeldet: "ich finde die
    -- Zierrahmen-Option nicht, welcher Indikator stellt diese bereit".
    -- Keiner: das Feld steht nur an einem Rahmen OHNE eigenes Modul,
    -- und die beiden Rahmen des Katalogs (Bedrohung, Mouseover) haben
    -- eines. Man haette Art und Inhalt von Hand umstellen muessen.
    -- "fest" ist die Quelle ohne Modul; "ueber" legt ihn auf die
    -- Leisten. Kennung ohne Umlaut wie alle.
    {name = "Zierrahmen", gruppe = "Aussehen",
        vorgabe = {kennung = "zierrahmen",
        art = "rahmen", quelle = "fest", anker = "TOPLEFT",
        x = 0, y = 0, breite = 0, hoehe = 0, ebene = "ueber",
        farbe = {1, 1, 1, 1}, zierrahmen = "Stahl"}},
    {name = "Bedrohung (Rand)", gruppe = "Hervorhebung",
        vorgabe = {kennung = "aggro",
        art = "rahmen", quelle = "aggro", anker = "TOPLEFT",
        x = 0, y = 0, breite = 0, hoehe = 0, farbe = {1, 0.1, 0.1, 1}}},
    -- DIE BREITE IST 0 UND NICHT MEHR 100 (0.28.0). Die 100 war eine
    -- Vermutung über die Knopfbreite: wer seine Knöpfe breiter oder
    -- schmaler stellt, bekam eine Leiste, die nicht passt. 0 heißt
    -- seit 0.28.0 "das Maß des Knopfes", und die Leiste FOLGT ihm.
    -- DIE GESUNDHEITSWARNUNG (0.123.0, Module/Warnung): erscheint unter
    -- der Schwelle. Pulsierend in der Vorgabe -- eine Warnung, die
    -- stillsteht, übersieht man. Nur im Katalog, keine Werksvorgabe.
    {name = "Gesundheitswarnung (Rand)", gruppe = "Hervorhebung",
        vorgabe = {kennung = "warnung",
        art = "rahmen", quelle = "warnung", anker = "TOPLEFT",
        x = 0, y = 0, breite = 0, hoehe = 0, farbe = {1, 0.1, 0.1, 1},
        warnSchwelle = 35, aggroEffekt = "pulsieren"}},
    -- DIE MANAAMPEL (0.143.0, Module/Manaampel): ein runder Punkt am
    -- rechten Rand, gruen, gelb oder rot nach dem Mana eines Heilers.
    -- Nur im Katalog, keine Werksvorgabe.
    {name = "Manaampel (Heiler)", gruppe = "Leisten",
        vorgabe = {kennung = "manaampel",
        art = "kasten", quelle = "manaampel", anker = "RIGHT",
        x = -4, y = 0, breite = 10, hoehe = 10, kastenRadius = 5,
        ebene = "ueber", farbe = {1, 1, 1, 1}}},
    {name = "Bedrohung (Leiste)", gruppe = "Leisten",
        vorgabe = {kennung = "aggroleiste",
        art = "kasten", quelle = "aggro", anker = "TOP",
        x = 0, y = 0, breite = 0, hoehe = 3, farbe = {1, 0.1, 0.1, 1}}},
    -- 0.162.0: die Zahl dazu.
    {name = "Bedrohung (Prozent)", gruppe = "Texte",
        vorgabe = {kennung = "aggroprozent",
        art = "text", quelle = "aggroprozent", anker = "TOPRIGHT",
        x = -2, y = -2, breite = 36, hoehe = 11, ausrichtung = "RIGHT",
        farbe = {1, 0.35, 0.35, 1}}},
    -- DIE HERVORHEBUNG UNTER DER MAUS (0.71.0). Weiss und
    -- halbdurchsichtig wie im eigenen Vorgänger (Appearance_Defaults.lua:30,
    -- mouseoverColor = {1, 1, 1, 0.6}) -- dort ist es eine feste
    -- Textur, hier ein Indikator, den man legen, faerben und bemassen
    -- kann.
    --
    -- KEINE WERKSVORGABE, nur der Katalog -- derselbe Grund wie bei
    -- allen Eintraegen, die nach 0.20.0 dazukamen: eine neue Ebene darf
    -- in einer bestehenden Vorlage nicht von selbst auftauchen.
    --
    -- BEIDE SIND EIN "kasten" MIT RADIUS, und das ist die Korrektur aus
    -- 0.71.1. Gemeldet war: "das hervorheben funktioniert ueberschreibt
    -- aber die runden Ecken, im Moment des hervorhebns wird alles ohne
    -- rundung angezeigt".
    --
    -- Der Rand war bis dahin ein "rahmen", und DIE ART KANN NICHT
    -- RUNDEN: BauRahmen legt vier gerade Kantentexturen an
    -- (Rahmen/Indikator.lua) -- an einem abgerundeten Knopf stehen die
    -- Enden ueber die Ecken hinaus, und genau das sah der Nutzer. Ein
    -- Kasten mit randAn traegt denselben Strich und folgt dem Radius,
    -- so wie es der Eintrag "Hintergrund" weiter unten schon tut.
    --
    -- DIE 4 IST DER VORGABERADIUS DES KNOPFES (Kern/Speicher:
    -- radius = 4), dieselbe Zahl wie beim Hintergrund. Wer seine
    -- Knoepfe anders rundet, stellt kastenRadius im Designer nach --
    -- ein Feld, das dem Knopf von selbst folgt, gibt es fuer keinen
    -- Indikator, und ein Sonderweg nur hier waere eine zweite Wahrheit.
    {name = "Mouseover (Rand)", gruppe = "Hervorhebung",
        vorgabe = {kennung = "mouseoverrand",
        art = "kasten", quelle = "mouseover", anker = "TOPLEFT",
        x = 0, y = 0, breite = 0, hoehe = 0,
        -- DIE FLAECHE BLEIBT UNSICHTBAR (Alpha 0): zu sehen sein soll
        -- nur der Strich. Alpha 0 und kein Verzicht auf die Flaeche --
        -- die Form traegt beides, und ohne Flaeche gaebe es nichts,
        -- was gerundet werden koennte.
        farbe = {1, 1, 1, 0},
        kastenRadius = 4, randAn = true, randDicke = 1,
        randFarbe = {1, 1, 1, 0.8},
        schatten = false, schattenStaerke = 100}},
    -- MEIN ZIEL (0.88.0): dasselbe wie Mouseover, nur für den, den
    -- ich im Ziel habe -- gelb statt weiß, damit beides zugleich zu
    -- unterscheiden ist.
    {name = "Mein Ziel (Rand)", gruppe = "Hervorhebung",
        vorgabe = {kennung = "meinzielrand",
        art = "kasten", quelle = "meinziel", anker = "TOPLEFT",
        x = 0, y = 0, breite = 0, hoehe = 0,
        farbe = {1, 1, 1, 0},
        kastenRadius = 4, randAn = true, randDicke = 2,
        randFarbe = {1, 0.82, 0, 1},
        schatten = false, schattenStaerke = 100}},
    {name = "Mein Ziel (Fläche)", gruppe = "Hervorhebung",
        vorgabe = {kennung = "meinzielflaeche",
        art = "kasten", quelle = "meinziel", ebene = "flaeche",
        anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
        farbe = {1, 0.82, 0, 0.2},
        kastenRadius = 4, randAn = false, randDicke = 1,
        randFarbe = {0, 0, 0, 1},
        schatten = false, schattenStaerke = 100}},
    -- UEBERNOMMEN (0.161.0): lila, wie eine Dispel-Marke -- Rand oder
    -- Fläche. Die Farbe ist die des Indikators und frei wählbar.
    {name = "Übernommen (Rand)", gruppe = "Hervorhebung",
        vorgabe = {kennung = "uebernommenrand",
        art = "kasten", quelle = "uebernommen", anker = "TOPLEFT",
        x = 0, y = 0, breite = 0, hoehe = 0,
        farbe = {1, 1, 1, 0},
        kastenRadius = 4, randAn = true, randDicke = 3,
        randFarbe = {0.64, 0.21, 0.93, 1},
        schatten = false, schattenStaerke = 100}},
    -- KONTROLLVERLUST (0.168.26): betäubt, in Furcht, verwandelt ...
    -- Das Symbol des Zaubers in der Mitte, oder ein Rand in Orange.
    {name = "Kontrollverlust-Symbol", gruppe = "Zustand",
        vorgabe = {kennung = "kontrolle",
        art = "symbol", quelle = "kontrolle", anker = "CENTER",
        x = 0, y = 0, breite = 22, hoehe = 22}},
    -- PRIVATE AUREN (0.168.27): das Spiel zeichnet sie selbst an den
    -- Platz des Indikators. Zwei Plätze nebeneinander über der Mitte.
    {name = "Private Aura 1", gruppe = "Auren",
        vorgabe = {kennung = "privat",
        art = "symbol", quelle = "privat", anker = "CENTER",
        x = -13, y = 10, breite = 24, hoehe = 24}},
    {name = "Private Aura 2", gruppe = "Auren",
        vorgabe = {kennung = "privat2",
        art = "symbol", quelle = "privat2", anker = "CENTER",
        x = 13, y = 10, breite = 24, hoehe = 24}},
    {name = "Kontrollverlust (Rand)", gruppe = "Zustand",
        vorgabe = {kennung = "kontrollerand",
        art = "kasten", quelle = "kontrolle", anker = "TOPLEFT",
        x = 0, y = 0, breite = 0, hoehe = 0,
        farbe = {1, 1, 1, 0},
        kastenRadius = 4, randAn = true, randDicke = 3,
        randFarbe = {1.00, 0.55, 0.10, 1},
        schatten = false, schattenStaerke = 100}},
    {name = "Übernommen (Fläche)", gruppe = "Hervorhebung",
        vorgabe = {kennung = "uebernommenflaeche",
        art = "kasten", quelle = "uebernommen", ebene = "flaeche",
        anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
        farbe = {0.64, 0.21, 0.93, 0.45},
        kastenRadius = 4, randAn = false, randDicke = 1,
        randFarbe = {0, 0, 0, 1},
        schatten = false, schattenStaerke = 100}},
    -- UND ALS FLAECHE, fuer wen den ganzen Knopf aufhellen will.
    --
    -- EIN KASTEN AUF DER EBENE "flaeche" und keine eigene Art: "flaeche"
    -- steht nicht in I.ARTEN -- was den Hintergrund ausmacht, sind
    -- FELDER an einem Kasten (0.63.0), keine Art. Die Ebene liegt unter
    -- den Texten; eine Aufhellung darueber machte den Namen unlesbar.
    {name = "Mouseover (Fläche)", gruppe = "Hervorhebung",
        vorgabe = {kennung = "mouseoverflaeche",
        art = "kasten", quelle = "mouseover", ebene = "flaeche",
        anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
        farbe = {1, 1, 1, 0.18},
        kastenRadius = 4, randAn = false, randDicke = 1,
        randFarbe = {0, 0, 0, 1},
        schatten = false, schattenStaerke = 100}},
    -- DIE KOPFLEISTE (0.28.0). Uebernommen aus dem eigenen Vorgänger
    -- -- die TECHNIK, nicht die Datei: dort
    -- ist es ein eigener Indikatortyp mit eigenem SetColor und einem
    -- BreiteNachziehen an OnSizeChanged, weil die Auslegeschleife des Vorbilds
    -- genau einen Ankerpunkt setzt und ein zweiter Anker danach weg
    -- wäre. In Sana ist es ein KASTEN -- Breite 0, eigene Höhe --,
    -- und das Nachziehen macht R.AlleAuffrischen("groesse"). In
    -- Vorbild gab es nichts davon.
    --
    -- ebene = "mitte" IST DER GANZE PUNKT: ein Hintergrundstreifen, auf
    -- dem Name und Stufe STEHEN. Auf "flaeche" laege er unter dem
    -- Lebensbalken und wäre unsichtbar, auf "ueber" bei denselben
    -- Ebene wie die Texte -- und unter Rahmen gleicher Ebene ist die
    -- Zeichenfolge nicht festgelegt. Der Vorgänger löst es mit festen
    -- Ebenen (Leiste 1, Texte 10); Rahmen/Knopf.mitte ist dieselbe
    -- Ordnung.
    --
    -- HÖHE 14: die Schriftgröße fällt ohne eigene Angabe auf die
    -- Grundgroesse des Schriftobjekts (12 bei GameFontNormal), und der
    -- Namenstext des Katalogs sitzt bei y = -2. 14 lässt ihn also
    -- hineinpassen. Beides ist im Designer zu stellen -- die Zahl hier
    -- ist ein Anfang, keine Zusage.
    --
    -- KEINE WERKSVORGABE, nur der Katalog: eine neue Ebene darf
    -- bestehende Vorlagen nicht umsortieren, und niemand soll nach
    -- einem Neuladen ploetzlich einen schwarzen Streifen haben. Die
    -- Entscheidung ist die des Nutzers.
    {name = "Kopfleiste", gruppe = "Aussehen",
        vorgabe = {kennung = "kopfleiste",
        art = "kasten", quelle = "fest", anker = "TOP",
        x = 0, y = 0, breite = 0, hoehe = 14,
        farbe = {0, 0, 0, 0.8}, ebene = "mitte"}},
    -- DER HINTERGRUND, seit 0.63.0. Verlangt war genau das: "den
    -- Hintergrund ebenfalls als Indikator anlegen".
    --
    -- ER IST EINE FLAECHE UND KEINE ELFTE ART. Gemessen hat sich
    -- gezeigt, dass eine Flaeche mit Breite 0 und Hoehe 0 den ganzen
    -- Knopf schon fuellt und sich seit 0.56.0 nach ganz unten
    -- schichten laesst; gefehlt haben Eckradius, Rand und Schatten.
    -- Also hat die Flaeche sie gelernt (Kern/Vorlage, sechs Felder) --
    -- so gewaehlt vom Nutzer. Zwei Arten fuer fast dasselbe waeren
    -- zwei Wege, auf denen dieselbe Frage zweimal beantwortet wird.
    --
    -- DIE WERTE SIND DIE DES KNOPFGRUNDES, abgelesen in
    -- Module/Grund.VORGABE: Radius 4, Randdicke 1, Rand an,
    -- 0.08/0.08/0.08/0.9 als Flaeche, Schwarz als Rand, Schatten aus
    -- mit Staerke 100. Wer den Eintrag anlegt, bekommt den Grund, den
    -- er kannte -- und kann ihn danach umfaerben, verschieben und
    -- abschalten wie jeden anderen Indikator. HIER stehen sie und
    -- sonst nirgends: eine zweite Stelle mit denselben Zahlen waere
    -- genau die zweite Wahrheit, die der Katalog nicht sein soll.
    --
    -- TOPLEFT / 0 / 0 UND EBENE "flaeche", derselbe Satz wie beim
    -- Lebensbalken: Breite und Hoehe 0 heissen bei einer Flaeche je
    -- Achse "das Mass des Knopfes" (0.28.0), und auf der untersten
    -- Ebene liegt der Grund unter allem anderen.
    --
    -- DER SCHATTEN STEHT AUF AUS, UND DASS ER DASTEHT, IST REGEL 9:
    -- "steht gar nicht da" und "steht auf aus" sind nicht dasselbe.
    -- Die 100 ist der Wert, mit dem "an" anfaengt, nicht "aus".
    --
    -- KEINE WERKSVORGABE, nur der Katalog -- derselbe Grund wie bei
    -- allen Arten seit der Kopfleiste: niemand soll nach einem
    -- Neuladen eine zweite Flaeche auf seinen Knoepfen finden.
    {name = "Hintergrund", gruppe = "Aussehen",
        vorgabe = {kennung = "hintergrund",
        art = "kasten", quelle = "fest", anker = "TOPLEFT",
        x = 0, y = 0, breite = 0, hoehe = 0, ebene = "flaeche",
        farbe = {0.08, 0.08, 0.08, 0.9},
        kastenRadius = 4, randAn = true, randDicke = 1,
        randFarbe = {0, 0, 0, 1},
        schatten = false, schattenStaerke = 100}},
    -- DIE DREI AURENANZEIGEN, seit 0.20.0. Verlangt war genau das:
    -- "die Auren gehören doch eigentlich auch in den Indikatorkatalog".
    --
    -- Die Vorgabewerte sind DIESELBEN wie in Module/Auren.VORGABEN --
    -- und das ist Absicht, nicht eine Abschrift: der Katalog legt an,
    -- was der Nutzer von Hand dazuholt, Module/Auren.lua legt es
    -- EINMAL beim ersten Laden. Zwei verschiedene Lagen für denselben
    -- Indikator wären genau die zweite Wahrheit, die der Katalog nicht
    -- sein soll (siehe "Namenstext" und Kern/Vorlage.Vorgaben).
    --
    -- DIE KENNUNG IST EINE ANDERE. Der Katalog soll einen ZWEITEN
    -- anlegen können, ohne den ersten zu treffen; V.Hinzufuegen macht
    -- sie eindeutig ("aurenbuffs2"). Dieselbe Kennung wäre dabei kein
    -- Fehler -- sie steht hier anders, damit im Bericht zu sehen ist,
    -- woher ein Eintrag kam.
    {name = "Buffs", gruppe = "Auren",
        vorgabe = {kennung = "aurenbuffs",
        art = "auren", quelle = "aurenBuffs", anker = "TOPLEFT",
        x = 2, y = -14, symbolGroesse = 18, abstand = 2}},
    {name = "Debuffs", gruppe = "Auren",
        vorgabe = {kennung = "aurendebuffs",
        art = "auren", quelle = "aurenDebuffs", anker = "TOPLEFT",
        x = 2, y = -34, symbolGroesse = 18, abstand = 2}},
    {name = "Bannbare Debuffs", gruppe = "Auren",
        vorgabe = {kennung = "aurenentfernbar",
        art = "auren", quelle = "aurenEntfernbar", anker = "CENTER",
        x = 0, y = 0, symbolGroesse = 22}},
    -- DIE ZWEI DEFENSIVEN (0.88.0), größer als die Buffs: darum geht
    -- es -- eine Schadensreduktion soll nicht zwischen Ausdauer und
    -- Machtwort untergehen. Begründung in Module/Auren.lua (SORTE).
    {name = "Defensive Cooldowns", gruppe = "Auren",
        vorgabe = {kennung = "aurendefensiv",
        art = "auren", quelle = "aurenDefensiv", anker = "RIGHT",
        x = -2, y = 0, symbolGroesse = 24, abstand = 2}},
    {name = "Externe Defensive", gruppe = "Auren",
        vorgabe = {kennung = "aurenextern",
        art = "auren", quelle = "aurenExtern", anker = "LEFT",
        x = 2, y = 0, symbolGroesse = 24, abstand = 2}},
    -- BOSS-DEBUFFS (0.145.0), gross und in der Mitte unten: was ein
    -- Boss auf ein Mitglied legt, soll nicht in der Debuffreihe
    -- untergehen. Begründung in Module/Auren.lua (SORTE).
    {name = "Boss-Debuffs", gruppe = "Auren",
        vorgabe = {kennung = "aurenboss",
        art = "auren", quelle = "aurenBoss", anker = "BOTTOM",
        x = 0, y = 2, symbolGroesse = 26, abstand = 2, maxZahl = 2}},
    -- AUREN: DAUERBUFFS, seit 0.51.0.
    --
    -- Gemeldet: „im Kampf werden die Buffs (Ausdauer usw.)
    -- ausgeblendet, nach Ende des Kampfes kommt es wieder“.
    --
    -- DAS IST KEIN FEHLER, SONDERN DIE SORTIERUNG, und sie ist
    -- Blizzards. AuraUtil.ExpirationAuraCompare sagt es im eigenen
    -- Kommentar (Blizzard_FrameXMLUtil/AuraUtil.lua:211, in beiden
    -- Quellbaeumen):
    --
    --     -- Permanent auras sort after timed auras.
    --
    -- Dauerbuffs stehen also hinten. Außerhalb des Kampfes liegt
    -- wenig an und sie sind zu sehen; im Kampf draengen sich die
    -- zeitlich begrenzten davor, und was nicht mehr in die Reihe
    -- passt, fällt hinten heraus.
    --
    -- DIE ANTWORT IST EIN ZWEITER INDIKATOR, und sie kommt aus dem
    -- eigenen Vorgänger (f1.52.0, zur Benutzung der Klassenbuffs):
    -- „Die sechs sind Dauerbuffs und würden in einer gemeinsamen
    -- Reihe die Heil-Auren verdraengen (ein Indikator zeigt höchstens
    -- num Symbole). Ein eigener kleiner Indikator an einer anderen
    -- Ecke des Knopfes zeigt dafür auf einen Blick, wem einer fehlt.“
    --
    -- DREI FELDER MACHEN DEN UNTERSCHIED, und nur sie:
    --   nurEigene = false  -- Ausdauer kommt vom Priester NEBENAN.
    --                         Mit der Vorgabe true (HELPFUL|PLAYER)
    --                         sähe man hier nie einen fremden Buff;
    --                         das ist die Falle, in die man ohne
    --                         diesen Eintrag zuerst tritt.
    --   symbolGroesse 14   -- klein, er soll nur sagen DASS der Buff
    --                         da ist.
    --   laufzeit = false   -- ein Dauerbuff hat keine Restzeit; eine
    --                         Zahl darauf wäre eine leere Stelle.
    --
    -- KEINE KENNUNGEN. Das Feld bleibt leer, und das ist kein
    -- Versaeumnis: eine Liste der Klassenbuffs steht in KEINEM der
    -- beiden Quellbaeume, und abschreiben hiesse, sie beim nächsten
    -- Aufbau falsch dastehen zu lassen. Im Vorgänger liest der Knopf
    -- „Klassenbuffs“ die Tabelle des eigenen Buff-Trackers -- den gibt
    -- es hier nicht. Der Nutzer trägt sie einmal ein; die Seite sagt
    -- ihm daneben, wofuer.
    {name = "Dauerbuffs", gruppe = "Auren",
        vorgabe = {kennung = "aurendauerbuffs",
        art = "auren", quelle = "aurenBuffs", anker = "BOTTOMLEFT",
        x = 2, y = 2, symbolGroesse = 14, abstand = 2,
        nurEigene = false, laufzeit = false, dauerbuffs = true}},
    -- DER BUFF ALS FARBFORM (0.115.0): ein kleines farbiges Quadrat statt
    -- des Zaubersymbols, gedacht für EINEN Zauber -- die Kennung trägt
    -- man unter "Filter" ein, die Farbe unter "Anzeige". Ohne Kennung
    -- zeigt er den ersten eigenen Buff. Mehrere davon in mehreren
    -- Ecken: mehrmals anlegen. ("Marker" heisst er nicht: das Wort
    -- gehoert den Zielmarkierungen.)
    {name = "Buff (Farbform)", gruppe = "Auren",
        vorgabe = {kennung = "aurenform",
        art = "auren", quelle = "aurenBuffs", anker = "TOPRIGHT",
        x = -2, y = -2, symbolGroesse = 10, abstand = 1, maxZahl = 1,
        laufzeit = false, stapel = false, wischer = false,
        darstellung = "quadrat", farbe = {0.3, 0.9, 0.4, 1}}},
    -- DER FAEHIGKEITENBALKEN, seit 0.43.0. Uebernommen aus dem
    -- eigenen Vorgänger, wo er über ein Jahr gewachsen ist.
    --
    -- UNTEN UND UEBER DIE GANZE BREITE. Breite 0 heißt "so breit wie
    -- der Knopf", Höhe 14 ist die Zahl, mit der er im Vorgänger
    -- ausgeliefert wurde -- hoch genug für Symbol und Schrift, flach
    -- genug, dass der Lebensbalken darunter noch zu sehen ist.
    -- BOTTOMLEFT und nicht BOTTOM: derselbe Anker wie im Vorgänger, und
    -- bei Breite 0 liegt er ohnehin über die ganze Breite.
    --
    -- EBENE "ueber": der Balken deckt, was unter ihm liegt. Auf
    -- "mitte" stuende er unter den Texten, und ein Name quer durch
    -- den Zaubernamen ist unlesbar.
    --
    -- KEINE WERKSVORGABE, nur der Katalog -- derselbe Grund wie bei
    -- der Kopfleiste: niemand soll nach einem Neuladen ploetzlich
    -- einen Balken auf jedem Knopf haben. Die Entscheidung ist die
    -- des Nutzers.
    {name = "Zauberleiste", gruppe = "Leisten",
        vorgabe = {kennung = "faehigkeiten",
        art = "faehigkeiten", quelle = "faehigkeiten",
        anker = "BOTTOMLEFT", x = 0, y = 0, breite = 0, hoehe = 14,
        ebene = "ueber"}},
    -- DIE HEILVORSCHAU, seit 0.44.0. Keine Lage und keine Maße: die
    -- Balken hängen an der Fuellkante des Lebensbalkens. Was hier
    -- steht, sind nur die Felder, die sie wirklich liest -- ein
    -- Katalogeintrag mit anker und x schriebe in Felder, die niemand
    -- liest.
    --
    -- KEINE WERKSVORGABE, nur der Katalog -- derselbe Grund wie bei
    -- der Kopfleiste und dem Faehigkeitenbalken.
    {name = "Eintreffende Heilung", gruppe = "Leisten",
        vorgabe = {kennung = "heilvorschau",
        art = "heilvorschau", quelle = "heilvorschau"}},
    -- DIE ZWEI RESSOURCENARTEN, seit 0.53.0. Bis 0.52.1 war der
    -- Balken eine Eigenschaft des Rahmens (Abschnitt "ressourcen",
    -- Lasche unter "Aussehen", feste Lage unten); gewuenscht war, ihn
    -- "als Indikator anzulegen und aus der Kategorie Aussehen
    -- herauszuloesen".
    --
    -- DIE MASSE SIND DIE ALTEN VORGABEN: Höhe 4 für den Balken,
    -- Höhe 6 und Abstand 2 für die Punkte -- die Zahlen, mit denen
    -- Sana seit 0.5.0 ausgeliefert wurde. Breite 0 heißt "so breit
    -- wie der Knopf", Anker BOTTOMLEFT: zusammen ist das genau die
    -- Lage, die der Balken vorher fest hatte.
    --
    -- ZWEI EINTRAEGE UND NICHT EINER MIT HAKEN: die Punkteleiste
    -- gehört dorthin, wo der Nutzer sie haben will, nicht unter den
    -- Balken. Ein Haken hätte die eine an die andere geheftet.
    --
    -- KEINE WERKSVORGABE, nur der Katalog -- derselbe Grund wie bei
    -- der Kopfleiste, dem Faehigkeitenbalken und der Heilvorschau.
    {name = "Ressourcenleiste", gruppe = "Leisten",
        vorgabe = {kennung = "ressourcen",
        art = "ressourcen", quelle = "ressourcen",
        anker = "BOTTOMLEFT", x = 0, y = 0, breite = 0, hoehe = 4,
        ebene = "flaeche"}},
    -- EBENE "flaeche" bei beiden: der Balken deckt den Lebensbalken
    -- an seiner Kante zu und trägt dieselbe Rundung -- beides geht
    -- nur auf derselben Fläche, an der die Maske des Knopfes hängt.
    --
    -- Y = 4 bei den Punkten: sie sitzen über dem Balken, so wie
    -- vorher auch. Wer den Balken woanders hinlegt, zieht sie nach.
    {name = "Klassenressourcen", gruppe = "Leisten",
        vorgabe = {kennung = "punkte",
        art = "punkte", quelle = "punkte",
        anker = "BOTTOMLEFT", x = 0, y = 4, breite = 0, hoehe = 6,
        abstand = 2, ebene = "flaeche"}},
    -- DER LEBENSBALKEN, seit 0.54.0. Bis 0.53.0 war er kein
    -- Indikator, sondern ein fester Teil des Knopfes mit acht
    -- Einstellungen im Rahmenabschnitt "aussehen".
    --
    -- BREITE UND HÖHE 0 heissen bei dieser Art "das Maß des
    -- Knopfes" (I.FlaechenMasse) -- zusammen mit Anker TOPLEFT und
    -- Ebene "flaeche" ist das genau die Lage, die der Balken vorher
    -- fest hatte. Wer ihn anlegt, bekommt den Balken, den er kannte.
    --
    -- KEINE WERKSVORGABE, nur der Katalog -- derselbe Grund wie bei
    -- allen Arten seit der Kopfleiste. Hier wiegt er schwerer als
    -- sonst: ohne Eintrag ist die Knopffläche leer. Das ist der Preis
    -- dafür, dass nichts ungefragt entsteht, und er steht so im
    -- Changelog.
    {name = "Gesundheitsleiste", gruppe = "Leisten",
        vorgabe = {kennung = "lebensbalken",
        art = "lebensbalken", quelle = "lebensbalken",
        anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
        ebene = "flaeche"}},
}
D.KATALOG = KATALOG
-- Fuer Pruefung/designer_dry.lua: die Anzeigenamen der Arten.
D.ART_NAME = ART_NAME
D.EBENE_NAME = EBENE_NAME

-- Nur für den Rückfall des Textfeldes: ohne InputBoxTemplate gibt es
-- nichts zu tippen, aber durch Vorschläge schalten kann man.
local VORSCHLAEGE_TEXT = {"", "Text", "Interface\\Icons\\INV_Misc_QuestionMark"}

-- Dasselbe für die Kennungsfelder -- und hier steht ABSICHTLICH nur
-- die leere Zeichenkette drin: welche Zauberkennung ein eigener HoT
-- hat, gehört im Spiel geprüft und nicht hier geraten. Ohne
-- InputBoxTemplate lässt sich also nur leeren, und das ist richtiger
-- als drei erfundene Zahlen.
local VORSCHLAEGE_KENNUNG = {""}

-- DIE DREI LASCHEN DER FUENFTEN ART.
--
-- Die Aufteilung folgt der Frage, die der Nutzer gerade hat: WO und WIE
-- GROSS (Anzeige), WAS überhaupt (Filter), und WAS AUF dem Symbol
-- steht (Zeit). Jede passt in die 372 Einheiten der rechten Spalte --
-- gemessen, nicht gerechnet: Pruefung/designer_dry.lua faehrt jede
-- Lasche und jede der drei Quellen durch und misst reihenHoehe.
local LASCHEN = {
    {wert = "anzeige", text = "Anzeige"},
    {wert = "filter",  text = "Filter"},
    {wert = "zeit",    text = "Zeit"},
}

-- Deutsche Beschriftung je Entfernart. Die SCHLUESSEL bleiben die
-- englischen der API -- sie gehen unverändert als includeDispelTypes
-- an den Behälter. Welche es gibt, steht in Kern/Vorlage.ENTFERNARTEN
-- und nur dort; hier stehen nur die Namen.
local ENTFERN_NAME = {
    ["Magic"] = "Magie", ["Curse"] = "Fluch", ["Disease"] = "Krankheit",
    ["Poison"] = "Gift", ["Bleed"] = "Blutung", ["Enrage"] = "Raserei",
}

local KLASSE = "klasse"         -- die Quelle, die der Klassenhaken setzt

-------------------------------------------------
-- Zustand
-------------------------------------------------
local V, I, A                   -- Vorlage, Indikator, Aussehen
local haupt, linksFach, rechtsFach, rechtsHalter, listeHalter
local kopfreihenHoehe = 0
-- Der Seiteninhalt selbst: die Kopfreihe hängt in SEINEM Stapel,
-- nicht in linksFach oder rechtsFach. Auffrischen und der
-- Sperrriegel brauchen ihn darum eigens.
local seiteninhalt
local vorschauFach, vorschau, flaeche, mitte, ueber, umriss, markierung
-- Die Einfaerbung des ganzen Knopfes in der Vorschau (0.65.1).
local flutFlaeche

-- Die drei Unterrahmen der Vorschau, nur zum LESEN -- und HINTER ihrer
-- Deklaration: davor schloss diese Funktion über Globale dieses
-- Namens und gab immer nil zurück. Sie sind dateilokal und sollen es
-- bleiben; ohne diesen Weg wäre "die mittlere Ebene liegt zwischen den
-- beiden anderen" in der VORSCHAU nicht zu stellen -- und die Vorschau
-- ist die Stelle, an der der Nutzer die Kopfleiste legt. Derselbe
-- Grund, aus dem 0.23.0 D.lupeHalter herausgegeben hat.
function D.VorschauEbenen()
    return flaeche, mitte, ueber
end
local listeFach
-- Welche Vorlage gerade gelegt wird. Das ist einer der sechs
-- Rahmenschluessel; Aufbauen setzt ihn auf V.ARTEN[1].
local vorlagenart = "spieler"
local gewaehlt = nil            -- Kennung des gewählten Indikators
local teile = {}                -- die Teile der Vorschau (lückenlos)

-------------------------------------------------
-- VERBORGENE INDIKATOREN (0.70.0)
--
-- Verlangt war: "in der Liste der geladenen Indikatoren die
-- Moeglichkeit hat die Indikatoren auszublenden ... damit man nicht
-- mit zuviel geladenen Ebenen hantieren muss".
--
-- EINE ANSICHTSHILFE UND KEINE EINSTELLUNG, so entschieden. Was hier
-- steht, geht NICHT nach SanaDB: es nimmt einen Indikator aus der
-- VORSCHAU und sonst nirgends. Am Knopf im Spiel aendert sich nichts,
-- und ein /reload raeumt es weg.
--
-- DAS IST NICHT DASSELBE WIE "an". Der Haken "Indikator an" in der
-- rechten Spalte steht in der Vorlage und schaltet den Indikator
-- WIRKLICH ab -- Module/Indikatoren.Aufbauen baut ihn dann am Knopf
-- gar nicht erst. Hier geht es nur darum, waehrend des Einrichtens
-- weniger Ebenen vor sich zu haben. Die Liste zeigt beides
-- verschieden an: "aus" faerbt den Namen grau, "verborgen" leert den
-- Punkt rechts.
--
-- JE VORLAGENART GETRENNT, und das ist kein Beiwerk: Kennungen sind
-- nur INNERHALB einer Vorlage eindeutig (Kern/Vorlage.lua:712-720
-- vergibt "feld1", "feld2", ... je Liste). Ein gemeinsamer Satz
-- verbaerge beim Wechsel der Vorlage einen fremden Eintrag, der
-- zufaellig gleich heisst.
local verborgen = {}

local function VerborgenSatz(art)
    art = art or vorlagenart
    if type(art) ~= "string" then return {} end
    local satz = verborgen[art]
    if not satz then satz = {} verborgen[art] = satz end
    return satz
end

local function IstVerborgen(kennung)
    if type(kennung) ~= "string" then return false end
    return VerborgenSatz()[kennung] == true
end

-- Nach aussen fuer den Trockenlauf UND fuer die Zeile: ohne das waere
-- von aussen nicht zu messen, dass ein verborgener Indikator aus der
-- Vorschau faellt und trotzdem waehlbar bleibt.
D.IstVerborgen = IstVerborgen
function D.VerborgenZahl()
    local n = 0
    for _ in pairs(VerborgenSatz()) do n = n + 1 end
    return n
end
local griffe = {}               -- Greifrahmen, Vorrat
local zeilen = {}               -- Listenzeilen, Vorrat
local reihen = {}               -- die Reihen der rechten Spalte
local letzteQuelle = {}         -- kennung -> Quelle vor dem Klassenhaken
local zeilenZahl = 0
local reihenHoehe = 0           -- was Umlegen zuletzt gebraucht hat
-- DIE SCHWEBENDE VORSCHAU. vorschauAnker trägt alles, ankerBand ist
-- das Greifband darüber, ankerText seine Beschriftung. ankerX/ankerY
-- sind die ZULETZT GELEGTE Lage (TOPLEFT an TOPLEFT von UIParent) --
-- die eine Wahrheit darüber, wo der Anker steht: nach einem
-- Groessenwechsel muss der Riegel noch einmal auf dieselbe Lage
-- laufen, und die aus dem Rahmen zurueckzulesen hiesse, sich auf das
-- Zusammenspiel von SetSize und dem gesetzten Punkt zu verlassen.
-- ankerPasst: ob der Kasten überhaupt auf den Bildschirm passt.
local vorschauAnker, ankerBand, ankerText
local ankerX, ankerY = nil, nil
local ankerPasst = true
-- WELCHE LASCHE der Aurenindikatoren gerade offen ist. Zustand der
-- OBERFLAECHE, keine Einstellung -- darum eine dateilokale Variable und
-- kein Schlüssel in SanaDB, genau wie die Rahmenauswahl in
-- Oberflaeche/Fenster.lua.
local lasche = "anzeige"
local eigeneAenderung = false   -- läuft gerade ein eigenes Schreiben?
local gebaut = false
local fehlende = {}             -- Felder, die V.FELDER nicht hat

-- Nach außen sichtbar, damit der Trockenlauf hineinsehen kann -- wie
-- R.alle in Rahmen/Knopf.lua und I.vorrat in Rahmen/Indikator.lua.
D.teile = teile
D.griffe = griffe
D.zeilen = zeilen
D.reihen = reihen

local Auffrischen, VorschauBauen, ListeFuellen, Umlegen, Waehlen
local MarkierungStellen, AnkerStellen

-------------------------------------------------
-- Kleinkram
-------------------------------------------------
-- EIN GEHEIMWERT IST VOM TYP "number" -- type() SCHUETZT NICHT.
--
-- Das war der Fehler aus 0.55.0: beim Ziehen eines Indikators auf der
-- Vorlage "Ziel des Mitglieds" warf Zeile 1232
--
--   attempt to perform arithmetic on local 'breite'
--   (a secret number value, while execution tainted by 'Sana')
--
-- und die Locals zeigten links, unten, breite UND höhe alle als
-- <secret number>. Jede davon war durch diese Funktion oder durch ein
-- type(x) ~= "number" gegangen und hatte beide passiert: Lua sagt zu
-- einem Geheimwert "number", die Frage war also von Anfang an die
-- falsche.
--
-- DIE RICHTIGE STEHT IN Kern/Werte.lua: W.Lesbar. Sie fragt
-- issecretvalue und ist die einzige Frage, die einen Geheimwert
-- erkennt.
--
-- UND DER KOPFKOMMENTAR DIESER DATEI WAR ZU ZUVERSICHTLICH. Er sagt,
-- auf einer Attrappe werde gezogen, "darum fasst die Vorschau nie
-- einen Charakter an" und es koenne gar kein Geheimwert entstehen.
-- Die Meldung beweist das Gegenteil. Woher er kommt, ist damit noch
-- nicht beantwortet -- aber die Rechnung muss ihn aushalten, und das
-- ist genau die Hausregel: KEIN ROHER GEHEIMWERT GEHT NACH INNEN.
local function Zahl(wert, ersatz)
    if not W.Lesbar(wert) then return ersatz end
    if type(wert) == "number" then return wert end
    return ersatz
end

local function Klemmen(wert, min, max)
    if wert < min then return min end
    if wert > max then return max end
    return wert
end

-- Die Grenzen der KNOPFMASSE, aus Kern/Vorlage.MASSE_GRENZEN. Hier
-- und nicht oben bei den Massen, weil V erst im Abschnitt "Zustand"
-- bekannt ist -- eine Funktion, die oben stuende, schloesse den
-- globalen Namen V ein und fand ihn nie.
local function Grenzen(name)
    local g = nil
    if V and type(V.MASSE_GRENZEN) == "table" then
        g = V.MASSE_GRENZEN[name]
    end
    if type(g) ~= "table" or type(g[1]) ~= "number"
        or type(g[2]) ~= "number" then
        g = MASS_RUECKFALL[name]
    end
    return g[1], g[2]
end

local function Wort(namen, wert)
    local n = namen[wert]
    if type(n) == "string" then return n end
    return tostring(wert)
end

-- Welcher RAHMEN wird gerade gelegt? Seit 0.9.4 ist das die
-- Vorlagenart selbst. Geprüft wird sie trotzdem: aus einer
-- Datenbank, in der eine Vorlage "charakter" überlebt hat, darf kein
-- Rahmenschlüssel werden, den es nicht gibt -- Sp.Rahmenteil legte
-- sonst einen Abschnitt an, den niemand stellt.
-- Der Eckradius des Knopfes: dieselben Grenzen wie auf der alten
-- Seite "Aussehen" (0 bis 16), die Vorgabe wie in Kern/Speicher.
local RADIUS_MIN, RADIUS_MAX, RADIUS_VORGABE = 0, 16, 4

local function VorschauRahmen()
    if Sp and type(Sp.IstRahmen) == "function" and Sp.IstRahmen(vorlagenart) then
        return vorlagenart
    end
    return (Sp and Sp.RAHMEN_VORGABE) or "gruppe"
end

-- F.Hinweis steht laut Schnittstelle nicht im Vertrag. Darum der
-- Rückfall auf F.Ueberschrift: lieber eine Zeile in der falschen
-- Schrift als eine Seite, die beim Aufbau wirft.
local function Hinweis(eltern, text, breite)
    if type(F.Hinweis) == "function" then
        return F.Hinweis(eltern, text, breite)
    end
    return F.Ueberschrift(eltern, text)
end

-------------------------------------------------
-- Zugriff auf die Vorlage
-------------------------------------------------
local function Vorlage()
    if not V then return nil end
    local v = V.Holen(vorlagenart)
    if type(v) ~= "table" then return nil end
    return v
end

local function Liste()
    if not V then return {} end
    local l = V.Indikatoren(vorlagenart)
    if type(l) ~= "table" then return {} end
    return l
end

local function Eintrag()
    if not (V and gewaehlt) then return nil end
    return (V.Finden(vorlagenart, gewaehlt))
end

-- DIE LEBENSBALKEN DIESER VORLAGE, als Auswahlliste (0.54.0).
--
-- Die einzige Liste im Designer, deren Werte aus der VORLAGE kommen
-- und nicht aus V.FELDER: es sind die Kennungen der angelegten
-- Lebensbalken, und die ändern sich mit jedem, den man hinzufügt.
-- Darum eine Funktion -- F.Liste ruft sie bei jedem Öffnen neu.
--
-- Der erste Eintrag ist der LEERE, und er heißt "der erste, den es
-- gibt". So braucht der Normalfall -- genau ein Lebensbalken -- keine
-- Wahl, und eine gelöschte Kennung fällt auf denselben Weg zurück,
-- statt die Heilvorschau verschwinden zu lassen
-- (Module/Lebensbalken.Balken).
local function BalkenListe()
    local liste = {{wert = "", text = "der erste"}}
    if not (V and type(V.Indikatoren) == "function") then return liste end
    for _, e in ipairs(V.Indikatoren(vorlagenart) or {}) do
        if type(e) == "table" and e.art == "lebensbalken"
            and type(e.kennung) == "string" and e.kennung ~= "" then
            liste[#liste + 1] = {wert = e.kennung, text = e.kennung}
        end
    end
    return liste
end

-- Die Beschreibung eines Feldes aus V.FELDER. Sie ist die Prüfregel
-- UND die Quelle der Auswahlwerte -- eine eigene Liste hier wäre ein
-- zweiter Stand, der still veraltet.
local function Beschreibung(name)
    if not (V and type(V.FELDER) == "table") then return nil end
    for _, feld in ipairs(V.FELDER) do
        if feld.name == name then return feld end
    end
    return nil
end

-- Einträge für eine F.Liste, zur LAUFZEIT aus V.FELDER geholt.
--
-- Und zwar aus V.FELDER und nicht aus I.QUELLEN: V.Setzen prüft gegen
-- V.FELDER, eine Quelle, die dort fehlt, liesse sich also gar nicht
-- speichern. Kommt "aggro" dazu, erscheint es hier von selbst, sobald
-- es in V.FELDER steht.
local function WerteListe(name, namen)
    return function()
        local liste = {}
        local feld = Beschreibung(name)
        if not (feld and type(feld.werte) == "table") then return liste end
        for i, wert in ipairs(feld.werte) do
            liste[i] = {wert = wert, text = Wort(namen, wert)}
        end
        return liste
    end
end

-- Die Quellenliste, GEFILTERT nach der gewählten Art.
--
-- "Nicht jede Quelle passt zu jeder Art": ein Kasten mit Quelle
-- "stufe" hat keinen Text zu zeigen und bliebe leer -- eine unsinnige
-- Kombination, die STILL nichts tut, und das ist die schlimmste Art
-- von Fehler, weil sie wie ein kaputter Indikator aussieht. Gefragt
-- wird die Quelle selbst (I.QuelleTraegt): nur sie weiß, welche
-- Arten sie tragen kann, und eine zweite Liste hier wäre die nächste,
-- die bei einer neuen Quelle vergessen wird.
--
-- DIE GESPEICHERTE QUELLE BLEIBT IMMER DABEI, auch wenn sie nicht
-- passt. Zwei Gründe: eine Vorlage aus einer älteren Fassung kann eine
-- unpassende Kombination enthalten, und eine Auswahlliste, in der der
-- eigene Wert fehlt, lässt sich nicht einmal mehr absichtlich ändern
-- -- F.Liste zeigt dann einen Wert an, den sie nicht anbietet.
local function QuellenListe()
    return function()
        local liste = {}
        local feld = Beschreibung("quelle")
        if not (feld and type(feld.werte) == "table") then return liste end
        local e = Eintrag()
        local art = e and e.art or nil
        for _, wert in ipairs(feld.werte) do
            local gilt = true
            if type(art) == "string" and I
                and type(I.QuelleTraegt) == "function" then
                gilt = I.QuelleTraegt(wert, art) and true or false
            end
            if gilt or (e and e.quelle == wert) then
                local text = Wort(QUELLE_NAME, wert)
                if wert == "fest" and type(art) == "string"
                    and art ~= "text" then
                    text = D.FEST_SONST
                end
                liste[#liste + 1] = {wert = wert, text = text}
            end
        end
        return liste
    end
end
D.QuellenListe = QuellenListe

-- Steht dieser Wert in den erlaubten Werten eines Feldes? Gefragt
-- wird V.FELDER und nicht I.QUELLEN: V.Setzen und V.Hinzufuegen
-- prüfen gegen V.FELDER, und was dort fehlt, liesse sich gar nicht
-- speichern.
-- Fuer den Trockenlauf: was die Liste "Inhalt" gerade anbietet.
D.QuellenTexte = function() return QuellenListe()() end

local function Erlaubt(name, wert)
    local feld = Beschreibung(name)
    if not (feld and type(feld.werte) == "table") then return false end
    for _, w in ipairs(feld.werte) do
        if w == wert then return true end
    end
    return false
end

-------------------------------------------------
-- Der Katalog: Einträge anlegen
--
-- EIN EINTRAG, DESSEN QUELLE ES NICHT GIBT, WIRD NICHT ANGEBOTEN.
-- Das ist der Punkt, an dem ein fehlendes Modul sichtbar wird statt
-- still falsch zu wirken: V.Hinzufuegen nimmt nur geprüfte Felder und
-- setzt eine unbekannte Quelle auf die Vorgabe "fest" zurück -- ein
-- Katalogeintrag "Rollensymbol", der am Ende einen festen Text
-- anlegt, wäre schlimmer als einer, der gar nicht dasteht.
--
-- Dasselbe für die ART: fehlt sie in V.FELDER, taugt der Eintrag
-- nicht. Und zuletzt die Frage, die nur die QUELLE beantworten kann --
-- trägt sie diese Art überhaupt (I.QuelleTraegt)? Ein Kasten mit
-- Quelle "stufe" zeigte still nichts.
-------------------------------------------------
local function KatalogTaugt(eintrag)
    local v = eintrag.vorgabe
    if type(v) ~= "table" then return false end
    if not Erlaubt("art", v.art) then return false end
    if not Erlaubt("quelle", v.quelle) then return false end
    if I and type(I.QuelleTraegt) == "function"
        and not I.QuelleTraegt(v.quelle, v.art) then
        return false
    end
    return true
end
D.KatalogTaugt = KatalogTaugt

-- WAS SCHON ANGELEGT IST, WIRD AUSGEGRAUT (0.24.0).
--
-- Der Nutzer: "dinge die aus dem Katalog ausgewaehlt wurden sollten
-- dann auch ausgegraut werden". Bis 0.23.0 stand jeder Eintrag immer
-- gleich da, und wer zweimal auf "Portraet (Klasse)" klickte, bekam
-- einen zweiten Indikator mit derselben Kennung -- V.Hinzufuegen
-- hängt dann eine Nummer an, und in der Liste standen zwei Zeilen,
-- die gleich hiessen.
--
-- ERKANNT WIRD AN DER KENNUNG der Vorgabe, nicht am Namen des
-- Katalogeintrags: die Kennung ist das, was in der Vorlage steht.
--
-- e.aus = true heißt in Oberflaeche/Fenster.lua "steht im Menü, ist
-- aber nicht zu wählen"; das Menü färbt es dann selbst grau
-- (MenuTemplates.SetHierarchyEnabled setzt DISABLED_FONT_COLOR, und
-- der Hover-Streifen geht auf MenuVariants.DisabledHighlightOpacity
-- = .4). Sana färbt also NICHT selbst -- es sperrt nur.
local function SchonAngelegt(kennung)
    if type(kennung) ~= "string" or kennung == "" then return false end
    for _, e in ipairs(Liste()) do
        if e.kennung == kennung then return true end
    end
    return false
end

-- ALPHABETISCH SORTIERT (0.60.0), auf Wunsch des Nutzers.
--
-- NUR DIE ANZEIGE, nicht die Tabelle KATALOG selbst: dort stehen die
-- Eintraege thematisch beieinander (erst die Texte, dann die Symbole,
-- dann Portraet, Auren, Balken), und so liest sich der Quelltext
-- besser. Die Oberflaeche hat die andere Aufgabe -- dort sucht man
-- einen Namen, den man schon kennt, und dafuer ist das Alphabet der
-- kuerzeste Weg.
--
-- MIT UMLAUTEN, und das ist der Grund fuer die Schluesselfunktion:
-- Lua vergleicht Zeichenketten BYTEWEISE, und ein "ae" ist in UTF-8
-- zwei Bytes, die hinter jedem ASCII-Buchstaben liegen. "Anfuehrer"
-- mit Umlaut landete damit hinter "Zielzaehler". Heute faellt das
-- noch nicht auf, weil sich die Namen frueher unterscheiden -- aber
-- der Katalog waechst mit jeder neuen Art, und ein Sortierfehler,
-- der erst beim dreissigsten Eintrag sichtbar wird, ist schwerer zu
-- finden als diese fuenf Zeilen.
--
-- NACH DIN 5007-1 (die Woerterbuchregel): der Umlaut zaehlt wie sein
-- Grundbuchstabe, das scharfe s wie "ss".
local UMLAUTE = {["ä"] = "a", ["ö"] = "o", ["ü"] = "u",
                 ["Ä"] = "A", ["Ö"] = "O", ["Ü"] = "U", ["ß"] = "ss"}

local function Sortierschluessel(name)
    if type(name) ~= "string" then return "" end
    local s = name:gsub("[\195][\164\182\188\132\150\156\159]",
        function(z) return UMLAUTE[z] or z end)
    return s:lower()
end
D.Sortierschluessel = Sortierschluessel

-- WIE EIN INDIKATOR IN DER LISTE HEISST (0.61.0).
--
-- Bis 0.60.0 stand dort die rohe KENNUNG, klein geschrieben:
-- "aurendauerbuffs", "stufe", "portrait". Gemeldet mit Bild, und der
-- Widerspruch war der eigentliche Punkt: man waehlt im Katalog
-- "Auren: Dauerbuffs" und findet danach in der Liste
-- "aurendauerbuffs" -- zwei Namen fuer dieselbe Sache.
--
-- DIE KENNUNG BLEIBT, WAS SIE IST: der Schluessel, unter dem der
-- Eintrag in SanaDB steht und an dem Vererbung und Heilvorschau
-- haengen. Sie wird hier nur nicht mehr ANGEZEIGT. Darum wird sie
-- auch nicht etwa mit Umlauten geschrieben -- aus "zielzahl" liesse
-- sich "Zielzähler" ohnehin nicht zurueckrechnen, und ein "ae" ist
-- nicht immer ein "ä" (Maelstrom).
--
-- ZWEI ZWEIGE, und der zweite ist nicht wegzulassen: V.Hinzufuegen
-- macht aus einer zweiten "rolle" eine "rolle2", und fuer die gibt es
-- keinen Katalogeintrag. Sie bekommt ihre Kennung mit grossem
-- Anfang -- lesbar genug, und ehrlicher als ein erfundener Name.
local function Anzeigename(eintrag)
    local kennung = eintrag and eintrag.kennung
    if type(kennung) ~= "string" or kennung == "" then return "?" end
    for _, e in ipairs(KATALOG) do
        if e.vorgabe and e.vorgabe.kennung == kennung then
            return e.name
        end
    end
    return kennung:sub(1, 1):upper() .. kennung:sub(2)
end
D.Anzeigename = Anzeigename

local function KatalogEintraege()
    local liste = {}
    for _, e in ipairs(KATALOG) do
        if KatalogTaugt(e) then
            local kennung = e.vorgabe and e.vorgabe.kennung
            liste[#liste + 1] = {wert = e.name, text = e.name,
                                 aus = SchonAngelegt(kennung),
                                 _sort = Sortierschluessel(e.name)}
        end
    end
    -- STABIL UEBER DEN NAMEN: zwei Eintraege mit demselben
    -- Sortierschluessel (etwa "Maelstrom" und "Malstrom") haetten
    -- sonst eine Reihenfolge, die von der Sortierung des Clients
    -- abhaengt und sich zwischen zwei Laeufen aendern kann.
    table.sort(liste, function(a, b)
        if a._sort ~= b._sort then return a._sort < b._sort end
        return a.wert < b.wert
    end)
    return liste
end
D.SchonAngelegt = SchonAngelegt
D.KatalogEintraege = KatalogEintraege

-- NACH GRUPPEN, IN UNTERMENUES (0.168.29). Gemeldet mit Bild: "der
-- Katalog ist inzwischen sehr gross geworden ... in FHD wird das
-- nicht mehr gut darstellbar". 60 Zeilen zu 20 sind höher als der
-- Bildschirm. Gewählt hat der Nutzer die Untermenüs.
--
-- DIE GRUPPE STEHT AM KATALOGEINTRAG (Feld "gruppe"), die REIHENFOLGE
-- der Gruppen hier. Innerhalb der Gruppe bleibt es beim Alphabet --
-- KatalogEintraege() sortiert, und hier wird nur verteilt. Eine
-- Gruppe ohne brauchbaren Eintrag erscheint nicht; ein Eintrag ohne
-- bekannte Gruppe landet in "Weitere", statt zu verschwinden.
--
-- OHNE EIGENE LOKALE: die Datei steht an Luas Grenze von 200.
D.KATALOG_GRUPPEN = {"Texte", "Leisten", "Auren", "Gruppe und Rollen",
                     "Zustand", "Hervorhebung", "Aussehen"}

function D.KatalogMenue()
    local KATALOG_GRUPPEN, WEITERE = D.KATALOG_GRUPPEN, "Weitere"
    local gruppeVon, fach, bekannt = {}, {}, {}
    for _, e in ipairs(KATALOG) do gruppeVon[e.name] = e.gruppe end
    for _, g in ipairs(KATALOG_GRUPPEN) do bekannt[g] = true end
    for _, e in ipairs(KatalogEintraege()) do
        local g = gruppeVon[e.wert]
        if not bekannt[g] then g = WEITERE end
        fach[g] = fach[g] or {}
        fach[g][#fach[g] + 1] = e
    end
    local liste = {}
    for _, g in ipairs(KATALOG_GRUPPEN) do
        if fach[g] then liste[#liste + 1] = {text = g, unter = fach[g]} end
    end
    if fach[WEITERE] then
        liste[#liste + 1] = {text = WEITERE, unter = fach[WEITERE]}
    end
    return liste
end

-- Legt den Eintrag an und wählt ihn. Der Rückgabewert ist der NEUE
-- Eintrag, damit der Trockenlauf nachsehen kann, was wirklich
-- entstanden ist -- nicht, was dastehen sollte.
--
-- V.Hinzufuegen und nichts anderes: es macht die Kennung eindeutig
-- ("rolle", "rolle2", "rolle3"), prüft jedes Feld gegen V.FELDER und
-- füllt den Rest aus V.NeuerEintrag. Was hier nicht dasteht, bekommt
-- also die gewöhnliche Vorgabe -- genau wie bei "Neu".
local function AusKatalog(name)
    if not (V and type(name) == "string") then return nil end
    local gefunden = nil
    for _, e in ipairs(KATALOG) do
        if e.name == name then gefunden = e end
    end
    if not gefunden or not KatalogTaugt(gefunden) then return nil end

    local neu = V.Hinzufuegen(vorlagenart, gefunden.vorgabe)
    if type(neu) ~= "table" then return nil end
    gewaehlt = neu.kennung
    Auffrischen()
    return neu
end
D.AusKatalog = AusKatalog

-- Was ein Bedienelement anzeigt, wenn nichts gewählt ist. Nie nil: die
-- Bausteine rechnen mit dem, was lesen() liefert.
local function Lesen(name, ersatz)
    local e = Eintrag()
    local wert = e and e[name]
    if wert ~= nil then return wert end
    return ersatz
end

-- Geschrieben wird IMMER über V.Setzen. Weist es ab, bleibt der alte
-- Wert in der Vorlage stehen, und das Bedienelement wird aus der
-- Vorlage zurückgestellt. Kein Fehler, keine Meldung.
local function Schreiben(name, wert)
    if not (V and gewaehlt) then return false end

    -- Der Riegel gegen die Rückkopplung sitzt seit dieser Fassung in
    -- den Bausteinen selbst (halter.Auffrischen). Hier wird nur noch
    -- gemerkt, dass die folgende Änderung die eigene ist -- der Hörer
    -- auf V.Geaendert soll darauf nicht die ganze Seite neu holen,
    -- sonst wird ein Regler mitten im Ziehen neu gesetzt.
    eigeneAenderung = true
    local ok = V.Setzen(vorlagenart, gewaehlt, name, wert)
    eigeneAenderung = false

    if not ok then
        F.Alles(rechtsFach)
        return false
    end

    VorschauBauen()
    if D.Vg then D.Vg.Marken() end
    if name == "art" or name == "quelle" or name == "an" then
        ListeFuellen()
    end
    if name == "art" or name == "quelle" then
        -- Die Art entscheidet, WELCHE Bedienelemente überhaupt passen,
        -- die Quelle den Klassenhaken. Beides ändert die Anordnung.
        F.Alles(rechtsFach)
        Umlegen()
    end
    return true
end

-- Maße der VORLAGE, nicht eines Indikators: breite und höhe stehen
-- nicht in V.FELDER (sie gehören dem Rahmen, nicht dem Indikator) und
-- werden darum direkt geschrieben -- danach V.Geaendert, damit die
-- echten Knöpfe nachziehen.
-- UEBER V.MassSetzen und nicht in die Tabelle, seit 0.16.0.
--
-- Zwei Gründe, und der zweite ist der neue: dort sitzt der Riegel
-- gegen eine GEERBTE Vorlage (ein rohes v[name] = wert aenderte die
-- Maße der QUELLE und damit jeden anderen Erben), und dort stehen
-- die Grenzen. Bis 0.16.0 stand beides zweimal da -- vier Zahlen oben
-- in dieser Datei und V.MASSE_GRENZEN in Kern/Vorlage.lua, und
-- V.MassSetzen war von niemandem gerufen. Seit 0.18.0 liest Grenzen()
-- oben wirklich dort nach; die vier Zahlen sind nur noch der
-- Rückfall. Eine Grenze, die in zwei Dateien steht, läuft
-- auseinander.
--
-- V.MassSetzen ruft V.Geaendert selbst; der Merker hält den eigenen
-- Hörer davon ab, die ganze Seite neu zu holen.
local function MassSetzen(name, wert)
    eigeneAenderung = true
    local ok = V.MassSetzen(vorlagenart, name, wert)
    eigeneAenderung = false
    if not ok then
        -- Abgewiesen: der Regler wird aus der Vorlage zurückgestellt,
        -- genau wie nach einem abgewiesenen V.Setzen.
        if seiteninhalt then F.Alles(seiteninhalt) end
        return false
    end
    VorschauBauen()
    return true
end

local function MassLesen(name, ersatz)
    local v = Vorlage()
    return Zahl(v and v[name], ersatz)
end

-------------------------------------------------
-- Ziehen und Ablegen
--
-- Die Rechnung aus 0.5.0, unverändert. Sie ist durch den Trockenlauf
-- gedeckt: ein Indikator, dessen rechte untere Ecke auf der rechten
-- unteren Ecke der Vorschau liegt, ergibt BOTTOMRIGHT mit 0/0.
-------------------------------------------------
-- Mauszeiger in den Charaktere der Vorschau. GetCursorPosition liefert
-- Bildschirmpunkte; GetLeft und GetBottom liefern die eigenen
-- Charaktere des Rahmens. Wer beides mischt, muss durch die wirksame
-- Skalierung teilen. Vorschau und Indikatoren hängen in derselben
-- Kette und haben darum dieselbe -- eine genügt. Das gilt auch unter
-- der Lupe (SetScale auf dem Anker, 0.23.0): die Vergrößerung steckt in
-- GetEffectiveScale, und genau darum musste für die Lupe am Ziehen
-- keine einzige Zeile geändert werden.
local function Mauslage()
    local x, y = GetCursorPosition()
    -- DIESELBE FALLE ZWEIMAL: type() erkennt den Geheimwert nicht,
    -- und "s == 0" ist ein VERGLEICH -- der wirft auf einem
    -- Geheimwert genauso wie das Rechnen. Zahl() beantwortet beides
    -- in einem Zug und gibt den Rückfall 1, der hier ohnehin gemeint
    -- ist.
    local s = Zahl(vorschau:GetEffectiveScale(), 1)
    if s == 0 then s = 1 end
    return Zahl(x, 0) / s, Zahl(y, 0) / s
end

-- Einer der neun Punkte eines Rechtecks. links und unten sind die
-- Bildschirmkanten in Rahmeneinheiten, y zählt nach oben.
local function PunktAuf(links, unten, breite, hoehe, punkt)
    local x = links + breite / 2
    local y = unten + hoehe / 2
    if punkt == "TOPLEFT" or punkt == "LEFT" or punkt == "BOTTOMLEFT" then
        x = links
    elseif punkt == "TOPRIGHT" or punkt == "RIGHT" or punkt == "BOTTOMRIGHT" then
        x = links + breite
    end
    if punkt == "TOPLEFT" or punkt == "TOP" or punkt == "TOPRIGHT" then
        y = unten + hoehe
    elseif punkt == "BOTTOMLEFT" or punkt == "BOTTOM" or punkt == "BOTTOMRIGHT" then
        y = unten
    end
    return x, y
end

-- Der nächstgelegene der neun Anker und der Versatz dazu.
--
-- Gerechnet wird aus GetLeft/GetBottom/GetWidth/GetHeight, NICHT aus
-- GetPoint: nach einem Zug steht dort der Punkt, den das Ziehen gesetzt
-- hat (BOTTOMLEFT an die Vorschau), nicht der, den wir speichern
-- wollen.
--
-- Zu jedem Anker gehört derselbe benannte Punkt auf beiden Rechtecken:
-- ein SetPoint(anker, vorschau, anker, x, y) legt den Punkt anker der
-- Region auf den Punkt anker der Vorschau, versetzt um x und y. Also
-- ist der Versatz genau die Differenz dieser beiden Punkte, und der
-- beste Anker der, bei dem sie am kürzesten ist. Verglichen wird das
-- Quadrat -- eine Wurzel ändert an der Reihenfolge nichts.
-- DIE LAGE DER REGION KOMMT VOM AUFRUFER, WENN SIE NICHT ZU MESSEN
-- IST (0.55.4).
--
-- Vier Fassungen lang wurde versucht, die Region auszumessen, obwohl
-- ihre Anker geheim sein können (I.Vorschau füllt mit einem echten
-- Charakter, und UnitName darf geheim sein):
--
--   0.55.0  gerechnet -> es WARF
--   0.55.1  Rückfall 0 -> der Indikator SPRANG in die Ecke
--   0.55.2  Zug fängt nicht an -> Ziehen ging gar nicht
--   0.55.3  Text für den Zug getauscht -> wirkungslos, weil WoW das
--           Layout erst im nächsten Durchlauf rechnet: GetLeft gibt
--           unmittelbar nach SetText noch den alten, geheimen Wert
--
-- DIE FRAGE WAR DIE GANZE ZEIT FALSCH. Während des Zuges setzt
-- Mitführen die Region SELBST -- der Designer WEISS also, wo sie
-- liegt, und braucht sie gar nicht zu messen. Seitdem gibt Mitführen
-- die gesetzte Lage weiter, und nur wenn es keine gibt (ein Klick
-- ohne Zug), wird gemessen.
--
-- DIE MASSE: ist die Region nicht messbar, gilt sie als PUNKT (0 x 0).
-- Dann fallen die neun Ankerpunkte zusammen, und gewählt wird der
-- Vorschauanker, der ihrer linken unteren Ecke am nächsten liegt.
-- Das ist nicht so genau wie mit echten Massen -- aber es ist richtig
-- genug, um einen Indikator abzulegen, und unendlich viel besser als
-- "geht nicht".
local function BesterAnker(region, ox, oy)
    local vl, vu = vorschau:GetLeft(), vorschau:GetBottom()
    local vb, vh = vorschau:GetWidth(), vorschau:GetHeight()
    if not W.Lesbar(vl) or not W.Lesbar(vu) then return nil end
    if type(vl) ~= "number" or type(vu) ~= "number" then return nil end
    vb, vh = Zahl(vb, 0), Zahl(vh, 0)

    -- Die gemerkte Lage ist RELATIV zur Vorschau (so setzt Mitführen
    -- sie), die gemessene absolut. Beides wird hier absolut.
    local rl, ru, rb, rh
    if type(ox) == "number" and type(oy) == "number" then
        rl, ru = vl + ox, vu + oy
        rb, rh = Zahl(region:GetWidth(), 0), Zahl(region:GetHeight(), 0)
    else
        rl, ru = region:GetLeft(), region:GetBottom()
        rb = Zahl(region:GetWidth(), 0)
        rh = Zahl(region:GetHeight(), 0)
        if not W.Lesbar(rl) or not W.Lesbar(ru) then return nil end
        if type(rl) ~= "number" or type(ru) ~= "number" then return nil end
    end

    local name, besterX, besterY, bestes
    for _, punkt in ipairs(ANKER) do
        local rx, ry = PunktAuf(rl, ru, rb, rh, punkt)
        local vx, vy = PunktAuf(vl, vu, vb, vh, punkt)
        local x, y = rx - vx, ry - vy
        local mass = x * x + y * y
        if bestes == nil or mass < bestes then
            bestes, name, besterX, besterY = mass, punkt, x, y
        end
    end
    return name, besterX, besterY
end

-------------------------------------------------
-- DAS RASTER (0.100.0)
--
-- Verlangt: "es wäre gut, ein Raster im Template zu haben
-- (verstellbar), mit aktivierbarer Einrastfunktion, damit Balken
-- passgenau angelegt werden können."
--
--   * DIE WEITE in Einheiten des Knopfes, 0 heißt aus. Linien liegen
--     über der Vorschau, gezählt von OBEN LINKS -- dort beginnt man
--     ein Unitframe zu lesen, und dort sitzen die meisten Anker.
--   * EINRASTEN ist ein eigener Schalter: beim Ziehen springt die
--     OBERE LINKE Ecke des Indikators auf den nächsten Rasterpunkt.
--     Zwei Balken, deren Maße Vielfache der Weite sind, liegen damit
--     Kante an Kante. Ohne Raster (Weite 0) rastet nichts.
--   * EIN WERKZEUG, KEINE VORLAGE: beides liegt in SanaDB["designer"]
--     neben der Lupe, gilt für alle Vorlagenarten und ist auch auf
--     einer geerbten Vorlage zu stellen.
--
-- Das Einrasten sitzt in Mitfuehren -- der einen Stelle, die beim
-- Ziehen die Lage rechnet. ZugEnde liest dieselben Zahlen und sucht
-- daraus den Anker; es muss vom Raster nichts wissen.
-------------------------------------------------
-- ALLES VOM RASTER HÄNGT AN D.Ra und ist kein lokaler Name: der
-- Hauptteil dieser Datei steht bei Luas Grenze von 200 lokalen
-- Variablen, und schon EINE weitere bricht das Laden
-- ("main function has more than 200 local variables").
D.Ra = {MAX = 40, VORGABE = 0, linien = {}}

function D.Ra.Werkzeug()
    if not (Sp and type(Sp.Teil) == "function") then return nil end
    local t = Sp.Teil("designer")
    return type(t) == "table" and t or nil
end

function D.Ra.Lesen()
    local t = D.Ra.Werkzeug()
    local w = t and Zahl(t["raster"], nil) or nil
    if not w then return D.Ra.VORGABE end
    return math.floor(Klemmen(w, 0, D.Ra.MAX) + 0.5)
end

function D.Ra.EinrastenLesen()
    local t = D.Ra.Werkzeug()
    return (t and t["einrasten"] == true) or false
end

-- ox, oy: die untere linke Ecke der Region, gemessen von der unteren
-- linken Ecke der Vorschau. Zurück dieselben beiden, eingerastet.
function D.Ra.Einrasten(ox, oy, region)
    local g = D.Ra.Lesen()
    if g <= 0 or not D.Ra.EinrastenLesen() then return ox, oy end
    local h = W.Zahl(W.Ruf(region.GetHeight, region))
    local gesamt = W.Zahl(W.Ruf(vorschau.GetHeight, vorschau))
    if not (h and gesamt) then return ox, oy end
    local function Rund(n) return math.floor(n / g + 0.5) * g end
    -- Von OBEN gezählt: wie weit liegt die Oberkante unter der
    -- Oberkante der Vorschau.
    local oben = Rund(gesamt - (oy + h))
    return Rund(ox), gesamt - h - oben
end

local function Mitfuehren(griff)
    local teil = griff.teil
    if not (teil and teil.region) then return end
    local mx, my = Mauslage()
    local vl, vu = vorschau:GetLeft(), vorschau:GetBottom()
    -- W.Lesbar ZUERST, aus demselben Grund wie in BesterAnker: ein
    -- Geheimwert ist vom Typ "number", und zwei Zeilen weiter wird
    -- mit vl gerechnet.
    if not W.Lesbar(vl) or not W.Lesbar(vu) then return end
    if type(vl) ~= "number" or type(vu) ~= "number" then return end
    -- Während des Zugs hängt die Region frei an BOTTOMLEFT der
    -- Vorschau. Welcher der neun Anker daraus wird, entscheidet erst
    -- das Loslassen.
    local region = teil.region
    -- GEMERKT, WAS GESETZT WIRD. Genau diese zwei Zahlen fehlten vier
    -- Fassungen lang: ZugEnde hat die Region danach ausgemessen,
    -- obwohl der Designer sie selbst gesetzt hatte.
    local ox = mx + griff.dx - vl
    local oy = my + griff.dy - vu
    ox, oy = D.Ra.Einrasten(ox, oy, region)
    griff.ox, griff.oy = ox, oy
    region:ClearAllPoints()
    P.Punkt(region, "BOTTOMLEFT", vorschau, "BOTTOMLEFT", ox, oy)
end

local function ZugStart(griff)
    local teil = griff.teil
    if not (teil and teil.region) then return end
    Waehlen(griff.kennung)
    local mx, my = Mauslage()
    -- Der Abstand vom Zeiger zur linken unteren Ecke der Region. Ohne
    -- ihn springt der Indikator beim Anfassen mit seiner Ecke unter
    -- den Zeiger.
    --
    -- IST DIE LAGE NICHT ZU MESSEN, IST DER ABSTAND NULL (0.55.4).
    -- Dann fängt der Indikator mit seiner linken unteren Ecke unter
    -- dem Zeiger an -- ein kleiner, verstaendlicher Versatz, und er
    -- lässt sich ganz normal ziehen.
    --
    -- NICHT ZU VERWECHSELN MIT DEM RUECKFALL AUS 0.55.1: dort stand
    -- dx = Zahl(GetLeft(), 0) - mx, also dx = -mx, und Mitführen
    -- setzte die Region daraufhin auf -vl -- weit aus der Vorschau
    -- heraus. Der Unterschied zwischen "die Ecke liegt unter dem
    -- Zeiger" und "der Indikator ist weg" sind genau diese zwei
    -- Zeichen.
    local region = teil.region
    local rl, ru = region:GetLeft(), region:GetBottom()
    if W.Lesbar(rl) and W.Lesbar(ru)
        and type(rl) == "number" and type(ru) == "number"
    then
        griff.dx, griff.dy = rl - mx, ru - my
    else
        griff.dx, griff.dy = 0, 0
    end

    -- Ein frischer Zug hat noch keine gemerkte Lage. Ohne diese Zeile
    -- naehme ZugEnde die des VORIGEN Zuges, und ein Klick ohne
    -- Bewegung legte den Indikator dorthin, wo zuletzt einer lag.
    griff.ox, griff.oy = nil, nil
    griff:SetScript("OnUpdate", Mitfuehren)
end

local function ZugEnde(griff)
    griff:SetScript("OnUpdate", nil)
    local teil = griff.teil
    if not (teil and teil.region and griff.kennung) then return end

    local anker, x, y = BesterAnker(teil.region, griff.ox, griff.oy)
    if anker and V then
        -- Geklemmt, nicht abgewiesen: V.Setzen weist einen Versatz
        -- außerhalb seiner Grenzen ab, und ein Zug, der still nichts
        -- tut, sieht nach einem Fehler aus. Die Grenzen sind weiter als
        -- jede Vorlage -- getroffen werden sie nur, wenn jemand den
        -- Indikator weit aus der Attrappe herauszieht.
        local feld = Beschreibung("x")
        local min = Zahl(feld and feld.min, -600)
        local max = Zahl(feld and feld.max, 600)
        x = math.floor(Klemmen(x, min, max) + 0.5)
        y = math.floor(Klemmen(y, min, max) + 0.5)
        eigeneAenderung = true
        V.Setzen(vorlagenart, griff.kennung, "anker", anker)
        V.Setzen(vorlagenart, griff.kennung, "x", x)
        V.Setzen(vorlagenart, griff.kennung, "y", y)
        V.Geaendert(vorlagenart)
        eigeneAenderung = false
    end
    -- Neu aufbauen, komme was wolle: hat V.Setzen abgewiesen, springt
    -- der Indikator damit auf seinen alten Platz zurück.
    Auffrischen()
end

local function GriffHolen(nr)
    local g = griffe[nr]
    if g then return g end
    g = F.roh.Ohne("Frame", vorschau)
    -- UEBER ALLEN DREI BAENDERN: der Greifrahmen muss die Maus zuerst
    -- bekommen. Eine Region fängt keine Maus -- das ist der ganze
    -- Grund, warum es ihn gibt. Derselbe Gedanke wie beim Griff in
    -- Kern/Verschieben.lua.
    --
    -- Bis 0.55.5 genügten +20, weil die höchste Ebene eines Indikators
    -- +10 war. Seit 0.56.0 reicht ein Indikator auf "ueber" bis 891 --
    -- ein Griff bei 20 lag darunter, und der oberste Indikator wäre
    -- nicht mehr anzufassen gewesen. I.EbeneFrei gibt die erste freie
    -- Ebene; UNTER Umriss und Markierung, damit die beiden Ringe
    -- sichtbar bleiben (sie fangen keine Maus).
    g:SetFrameLevel((W.Zahl(W.Ruf(vorschau.GetFrameLevel, vorschau)) or 1)
        + I.EbeneFrei())
    g:EnableMouse(true)
    g:RegisterForDrag("LeftButton")
    -- Wählen schon beim Drücken: man wählt, was man anfasst, und ein
    -- Klick ohne Zug wählt damit auch.
    g:SetScript("OnMouseDown", function(self) Waehlen(self.kennung) end)
    g:SetScript("OnDragStart", ZugStart)
    g:SetScript("OnDragStop", ZugEnde)
    griffe[nr] = g
    return g
end

-- Vier Kanten als Ring. Dieselben vier Punkte wie in
-- Rahmen/Indikator.lua, nur für einen eigenen Rahmen.
local function RingBauen(eltern, ebene, farbe)
    local m = F.roh.Ohne("Frame", eltern)
    m:SetFrameLevel(ebene)
    m:EnableMouse(false)
    m.kanten = {}
    for i = 1, 4 do
        m.kanten[i] = m:CreateTexture(nil, "OVERLAY")
        m.kanten[i]:SetColorTexture(farbe[1], farbe[2], farbe[3], farbe[4])
    end
    local oben, unten, links, rechts = m.kanten[1], m.kanten[2],
        m.kanten[3], m.kanten[4]
    P.Punkt(oben, "TOPLEFT", m, "TOPLEFT", 0, 0)
    P.Punkt(oben, "TOPRIGHT", m, "TOPRIGHT", 0, 0)
    P.Hoehe(oben, 1)
    P.Punkt(unten, "BOTTOMLEFT", m, "BOTTOMLEFT", 0, 0)
    P.Punkt(unten, "BOTTOMRIGHT", m, "BOTTOMRIGHT", 0, 0)
    P.Hoehe(unten, 1)
    P.Punkt(links, "TOPLEFT", m, "TOPLEFT", 0, 0)
    P.Punkt(links, "BOTTOMLEFT", m, "BOTTOMLEFT", 0, 0)
    P.Breite(links, 1)
    P.Punkt(rechts, "TOPRIGHT", m, "TOPRIGHT", 0, 0)
    P.Punkt(rechts, "BOTTOMRIGHT", m, "BOTTOMRIGHT", 0, 0)
    P.Breite(rechts, 1)
    return m
end

MarkierungStellen = function()
    if not markierung then return end
    if gewaehlt then
        for nr = 1, #teile do
            local g = griffe[nr]
            if g and g.kennung == gewaehlt and g:IsShown() then
                markierung:ClearAllPoints()
                P.Punkt(markierung, "TOPLEFT", g, "TOPLEFT", -2, 2)
                P.Punkt(markierung, "BOTTOMRIGHT", g, "BOTTOMRIGHT", 2, -2)
                markierung:Show()
                return
            end
        end
    end
    markierung:Hide()
end

-------------------------------------------------
-- DIE VORSCHAU SCHWEBT, seit 0.21.0
--
-- WARUM. Bis 0.20.1 sass die Vorschau im linken Fach (206 x 104) und
-- wurde auf das Mindeste aus Breite und Höhe verkleinert. Bei einem
-- Knopf von 154 x 58 band die BREITE: (206-6)/154 = 1,30 gegen
-- (104-6)/58 = 1,69. Mehr Höhe half also nichts, und breiter ging
-- nur auf Kosten der rechten Spalte, die ihre 360 Einheiten für zwei
-- Bedienelemente nebeneinander braucht. Der Bericht lautete: "das
-- Frame-Template muss größer sein damit sauber postionieren kann".
--
-- WIE. Nicht durch Skalieren -- die Vorschau liegt nicht mehr IM
-- Fenster. Sie hängt an einem eigenen, frei verschiebbaren Anker und
-- zeigt den Knopf in ORIGINALGROESSE. Die Technik ist die aus dem
-- EIGENEN Vorgänger (dort:
-- LayoutPreviewFrame mit SetFrameStrata, SetToplevel und einem
-- eigenen layoutPreviewAnchor mit SetMovable, RegisterForDrag und
-- SetClampedToScreen; :192 legt die Ankerposition über
-- P.SavePosition in die VORLAGE). Uebernommen ist die Technik, keine
-- Zeile Code: hier stehen P.Punkt und P.Groesse, Sanas Speicher und
-- Sanas Grenzen. Im Vorbild gab es nichts davon.
--
-- EIN UNTERSCHIED, UND ER IST DER WICHTIGE: der Vorgänger setzt
-- EnableMouse(false) -- dort sieht man nur zu. Sanas Vorschau ist
-- BEDIENBAR, die Indikatoren werden darauf mit der Maus gezogen. Das
-- geht weiter, und ohne eine Zeile Änderung am Ziehen: die
-- Greifrahmen sind Kinder der Vorschau (GriffHolen), und WO die
-- Vorschau hängt, ist dafür ohne Belang -- Mauslage rechnet über
-- GetCursorPosition und GetEffectiveScale, BesterAnker über
-- GetLeft/GetBottom. Beides sind Bildschirmmasse.
--
-- DASS DAS ERLAUBT IST, IST BELEGT UND NICHT GERATEN. SetToplevel,
-- SetFrameStrata und SetClampedToScreen tragen in
-- Blizzard_APIDocumentationGenerated/SimpleFrameAPIDocumentation.lua
-- (:1494, :1292, :1206; Forever-Baum und Retail-Baum sind an dieser
-- Datei zeichengleich) GENAU DIESELBE Marke IsProtectedFunction =
-- true wie SetPoint und SetSize
-- (SimpleScriptRegionResizingAPIDocumentation.lua:137 und :165) und
-- wie StartMoving (:1548). Die Marke hängt am OBJEKT, nicht am
-- Aufruf: C_RestrictedActions.CheckAllowProtectedFunctions
-- "returns true if the calling context has permissions to call
-- protected functions on the supplied object"
-- (RestrictedActionsDocumentation.lua:14). Die Vorschau ist ein
-- ungeschützter Rahmen (siehe Kopfkommentar), also gilt für die
-- drei dasselbe, was für SetPoint und SetSize schon seit 0.5.0 hier
-- gilt. Das Fenster selbst macht es seit 0.9.0 genauso
-- (Oberflaeche/Fenster.lua: f:SetToplevel(true), f:SetFrameStrata,
-- f:SetClampedToScreen, kopf -> f:StartMoving).
--
-- ZWEI GEHEIMWERTFALLEN, und hier ist keine von beiden eine:
-- SetFrameStrata und SetClampedToScreen sind SecretArguments =
-- "NotAllowed", SetToplevel trägt SecretArgumentsAddAspect =
-- Enum.SecretAspect.Toplevel -- ein geheimer Wahrheitswert machte also
-- die Rückgabe von IsToplevel geheim (dort SecretReturnsForAspect,
-- :928). Hier gehen nur feste Literale hinein.
--
-- KEINE KAMPFAUFSCHIEBUNG, und das ist gemessen am Code und nicht
-- vermutet: VorschauBauen baut nichts Geschuetztes. I.Vorschau ruft
-- I.Anlegen, und das legt je Art einen FontString (BauText), eine
-- Textur (BauSymbol) oder einen gewöhnlichen Frame (BauKasten,
-- BauRahmen, BauAuren) an -- keinen Knopf aus Rahmen/Knopf.lua,
-- keinen AuraContainer, keine Charakter. Der ganze Baum hängt unter
-- dem ungeschützten Fenster. Kern/Kampf.Aufschieben wäre hier eine
-- Verzögerung ohne Grund; der Kopfkommentar von I.Stellen sagt das
-- schon.
--
-- DER ANKER GEHOERT ZUR VORLAGE, aber NICHT in die Vorlagentabelle.
-- Zwei Gründe, und der zweite ist der harte:
--
--   * Kern/Vorlage.V.FELDER beschreibt INDIKATORfelder. Eine
--     Ankerposition ist keines davon -- sie gehört keinem Indikator,
--     und V.Setzen wiese sie darum auch ab.
--   * V.Holen löst die VERERBUNG auf (art = Quelle(art)), und die
--     schreibenden Wege verweigern auf einer geerbten Vorlage
--     (V.Gesperrt). Lag die Position dort, teilten Erbe und Quelle
--     EINEN Platz -- und wer eine geerbte Vorlage ansieht (ansehen
--     soll man sie können, siehe Aufbauen), könnte die Vorschau
--     nicht mehr aus dem Weg ziehen.
--
-- Darum SanaDB["designer"][<vorlagenart>]["position"], angelegt in
-- Kern/Speicher.VORGABEN wie ["charaktere"] -- und genau wie dort
-- steht die Position selbst NICHT in den Vorgaben: ein nil im
-- Tabellenkonstruktor legt keinen Schlüssel an, Auffüllen könnte
-- ihn also ohnehin nicht nachziehen. Gespeichert wird in der Form, die
-- Kern/Verschieben.Stellen liest: {punkt, bezugPunkt, x, y}.
--
-- SIEBEN VORLAGEN, SIEBEN POSITIONEN. Wer die Gruppenvorlage legt
-- (100 x 40), will die Vorschau woanders haben als beim schmalen
-- Zielrahmen (60 x 20) -- und beim Spielerrahmen (140 x 46) wieder
-- woanders.
-------------------------------------------------

-- Der Abschnitt, in dem die Ankerposition DIESER Vorlage liegt. Legt
-- an, was fehlt -- genau wie V.Holen es mit db["vorlagen"][art] tut.
local function AnkerSpeicher(art)
    art = art or vorlagenart
    if type(art) ~= "string" or art == "" then return nil end
    if not (Sp and type(Sp.Teil) == "function") then return nil end
    local alle = Sp.Teil("designer")
    if type(alle) ~= "table" then return nil end
    local t = alle[art]
    if type(t) ~= "table" then
        t = {}
        alle[art] = t
    end
    return t
end

-- DIE LUPE DIESER VORLAGE. Sie liegt im selben Abschnitt wie die
-- Position und aus demselben Grund (siehe darüber): nicht in der
-- Vorlagentabelle, weil V.Holen die Vererbung aufloest und die
-- schreibenden Wege auf einer geerbten Vorlage verweigern -- wer eine
-- geerbte Vorlage ansieht, soll sie trotzdem vergroessern können.
--
-- JE VORLAGENART, genau wie die Position: ein Gruppenknopf (100 x 40)
-- braucht mehr Lupe als ein Spielerrahmen (140 x 46), und beim
-- Wechsel der Art soll beides da bleiben, wo es war. Eine globale
-- Lupe liesse die Größe beim Umschalten springen, während die
-- Position je Art danebenliegt.
--
-- Die 1 steht NICHT in Kern/Speicher.VORGABEN -- genau wie die
-- Position: ein nil im Tabellenkonstruktor legt keinen Schlüssel an,
-- Auffüllen könnte ihn also ohnehin nicht nachziehen. Hier ist das
-- auch unschaedlich, anders als bei einem Haken (Regel 9): "steht
-- nicht da" und "steht auf 1" bedeuten dasselbe, naemlich keine
-- Vergroesserung.
local function LupeLesen(art)
    local t = AnkerSpeicher(art)
    local w = (type(t) == "table") and Zahl(t["lupe"], nil) or nil
    if not w then return LUPE_MIN end
    return Klemmen(w, LUPE_MIN, LUPE_MAX)
end

-- DIE LUPE STELLEN. Gibt den wirklich gespeicherten Wert zurück, also
-- den geklemmten.
--
-- DIE POSITION WIRD UMGERECHNET, und das ist der Teil, den man leicht
-- vergisst: ankerX/ankerY stehen in den Einheiten des Ankers, und
-- unter der Lupe bedeutet dieselbe Zahl eine andere Stelle auf dem
-- Schirm. Der Faktor ist alt/neu -- genau wie in Kern/Skala.Stellen
-- und aus demselben Grund. Damit bleibt die LINKE OBERE Ecke stehen,
-- wo sie war, und der Kasten wachst nach rechts unten: das Greifband
-- liegt oben links, der Nutzer hält also weiter dasselbe in der Hand.
--
-- DANACH VorschauBauen UND NICHT Auffrischen: VorschauBauen setzt die
-- Skala, klemmt neu und STELLT JEDES TEIL NEU -- und das Letzte ist
-- nicht Zierde, sondern der Fund aus 0.22.0: ein Skalenwechsel lässt
-- die Teile sonst auf dem Bildpunktgitter der ALTEN Skala stehen.
-- Ein ganzes Auffrischen wäre teurer und würde den Regler, der
-- gerade schreibt, neu setzen.
local function LupeSetzen(wert)
    local alt = LupeLesen()
    local neu = Klemmen(Zahl(wert, LUPE_MIN), LUPE_MIN, LUPE_MAX)

    local t = AnkerSpeicher()
    if type(t) == "table" then t["lupe"] = neu end

    if neu ~= alt and alt > 0 and neu > 0 then
        local faktor = alt / neu
        if ankerX and ankerY then
            ankerX, ankerY = ankerX * faktor, ankerY * faktor
        end
        -- Die gespeicherte Position mit, aber nur, wenn eine DA ist:
        -- solange nichts gespeichert wurde, rechnet AnkerVorgabe sie
        -- bei jedem Auffrischen neu, und ein hier angelegter Eintrag
        -- würde genau das abschalten.
        local pos = (type(t) == "table") and t["position"] or nil
        if type(pos) == "table" and #pos >= 4 then
            local px, py = Zahl(pos[3], nil), Zahl(pos[4], nil)
            if px and py then
                pos[3], pos[4] = px * faktor, py * faktor
            end
        end
    end

    if VorschauBauen then VorschauBauen() end
    return neu
end

-- Die Maße des Bildschirms in RAHMENEINHEITEN -- dieselbe Einheit, in
-- der x und y des Ankers stehen. GetScreenWidth und GetScreenHeight
-- geben die Maße von UIParent; fehlen sie auf einem Client, wird
-- UIParent selbst gefragt, und zuletzt steht ein Maß da, das jeden
-- Anker durchlaesst, statt ihn auf 0/0 zu klemmen.
local function Schirm()
    local b = W.Zahl(W.Ruf(GetScreenWidth))
    local h = W.Zahl(W.Ruf(GetScreenHeight))
    if type(UIParent) == "table" then
        if not (b and b > 0) then
            b = W.Zahl(W.Ruf(UIParent.GetWidth, UIParent))
        end
        if not (h and h > 0) then
            h = W.Zahl(W.Ruf(UIParent.GetHeight, UIParent))
        end
    end
    if not (b and b > 0) then b = 1024 end
    if not (h and h > 0) then h = 768 end
    return b, h
end

-- DER BILDSCHIRM IN DEN EINHEITEN DES ANKERS, und das ist seit der
-- Lupe nicht mehr dasselbe wie Schirm().
--
-- SetPoint rechnet den Versatz in den Einheiten des VERANKERTEN
-- Rahmens: ein x von 100 auf einem Anker mit Lupe 2 schiebt ihn 200
-- Einheiten von UIParent weg. GetLeft, GetTop und GetWidth des Ankers
-- geben ebenfalls seine eigenen Einheiten. Schirm() dagegen gibt die
-- Maße von UIParent. Bis 0.22.0 war das dieselbe Zahl, weil der Anker
-- keine Skala trug; mit der Lupe ist das Verhältnis genau die Lupe --
-- und wer die Zahlen ungeteilt mischt, klemmt bei Lupe 4 ein Viertel
-- des Bildschirms frei und drei Viertel nicht.
--
-- DIE REGEL FUER DIESE DATEI: alles, was ankerX/ankerY erzeugt oder
-- liest, rechnet in ANKER-Einheiten und nimmt SchirmEigen. Die eine
-- Ausnahme ist AnkerVorgabe -- die liest die Geometrie des FENSTERS,
-- und das trägt keine Lupe; sie rechnet darum in UIParent-Einheiten
-- und teilt am Ende.
--
-- Dieselbe Umrechnung wie Kern/Skala.PositionUmrechnen, nur in die
-- andere Richtung, und aus demselben Grund.
local function SchirmEigen()
    local b, h = Schirm()
    local lupe = LupeLesen()
    if not (type(lupe) == "number" and lupe > 0) then lupe = 1 end
    return b / lupe, h / lupe
end

-------------------------------------------------
-- DER RIEGEL: das Greifband bleibt erreichbar
--
-- SetClampedToScreen allein genügt nicht, und zwar genau dort, wo es
-- gebraucht würde: ein Kasten, der GROESSER ist als der Bildschirm --
-- bei 600 x 600 möglich, V.MASSE_GRENZEN lässt es zu -- kann die
-- Bedingung "ganz im Bild" gar nicht erfuellen. Was dann passiert:
-- das Spiel klemmt gegen jede Bewegung, der Rahmen hängt beim
-- Ziehen, und das Greifband lässt sich aus dem Bild schieben.
-- Danach ist die Vorschau unerreichbar und der Nutzer kommt nicht
-- mehr an seine Einstellung. Darum
--
--   * SetClampedToScreen nur, solange der Anker überhaupt passt,
--   * und IMMER dieser Riegel, der nur das GREIFBAND im Bild hält.
--     Der Kasten darf hinausragen -- verkleinert wird nicht.
--
-- Gerechnet wird in einer FESTEN Ankerform: TOPLEFT des Ankers an
-- TOPLEFT von UIParent, x >= 0 nach rechts, y <= 0 nach unten. Damit
-- sind zwei Zeilen Arithmetik genug statt einer Fallunterscheidung je
-- Ankerpunkt, und die gespeicherte Position ist nachrechenbar.
-------------------------------------------------
local function AnkerKlemmen(x, y)
    local schirmB, schirmH = SchirmEigen()
    local ab = Zahl(W.Zahl(W.Ruf(vorschauAnker and vorschauAnker.GetWidth,
        vorschauAnker)), 0)
    x = Klemmen(Zahl(x, 0), 0, math.max(0, schirmB - ab))
    y = Klemmen(Zahl(y, 0), math.min(0, ANKER_BAND - schirmH), 0)
    return x, y
end

-- Den Anker legen: klemmen, setzen, merken. ankerX/ankerY sind danach
-- die eine Wahrheit darüber, wo er steht.
local function AnkerLegen(x, y)
    if not vorschauAnker then return nil end
    x, y = AnkerKlemmen(x, y)
    vorschauAnker:ClearAllPoints()
    P.Punkt(vorschauAnker, "TOPLEFT", UIParent, "TOPLEFT", x, y)
    ankerX, ankerY = x, y
    return x, y
end

-- Wo der Anker nach einem Zug WIRKLICH steht. Über GetLeft/GetTop und
-- nicht über GetPoint: nach einem StartMoving steht dort der Punkt,
-- den das Ziehen gesetzt hat, und der ist nicht notwendig TOPLEFT --
-- derselbe Grund, aus dem BesterAnker nicht über GetPoint geht.
local function AnkerLage()
    if not vorschauAnker then return nil end
    local links = W.Zahl(W.Ruf(vorschauAnker.GetLeft, vorschauAnker))
    local oben = W.Zahl(W.Ruf(vorschauAnker.GetTop, vorschauAnker))
    if not (links and oben) then return nil end
    -- SchirmEigen: links und oben kommen aus dem Anker, stehen also in
    -- SEINEN Einheiten -- der Bildschirm muss in derselben gemessen
    -- werden, sonst sprang die Vorschau unter der Lupe nach jedem Zug.
    local _, schirmH = SchirmEigen()
    return links, oben - schirmH
end

-- Nach dem Ziehen: lesen, klemmen, legen, merken. Die Position gehört
-- der Vorlage, die gerade gelegt wird.
local function AnkerMerken()
    local x, y = AnkerLage()
    if not x then return false end
    x, y = AnkerLegen(x, y)
    local t = AnkerSpeicher()
    if type(t) ~= "table" then return false end
    t["position"] = {"TOPLEFT", "TOPLEFT", x, y}
    return true
end

-- DIE VORGABE, wenn für diese Vorlage noch nichts gespeichert ist:
-- rechts neben dem Fenster, oben ausgerichtet. Dort liegt sie dem
-- Fenster nicht im Weg, und man sieht beides gleichzeitig -- genau das
-- war die Bedingung. Ist das Fenster nicht zu messen, nimmt sie die
-- rechte Hälfte des Bildes; 0/0 wäre unter dem Fenster und sah nach
-- einem Fehler aus.
-- Solange nichts gespeichert ist, wird diese Vorgabe bei JEDEM
-- Auffrischen neu gerechnet -- die Vorschau folgt dem Fenster also, bis
-- der Nutzer sie einmal selbst hingezogen hat. Das ist Absicht und
-- nicht Nachlaessigkeit: eine Vorschau, die beim ersten Mal irgendwo
-- liegt, wäre beim verschobenen Fenster entweder darunter oder weit
-- weg. Nach dem ersten Zug am Band gewinnt die gespeicherte Lage, und
-- dann bleibt sie stehen.
local function AnkerVorgabe()
    -- DIE AUSNAHME VON DER REGEL (siehe SchirmEigen): hier wird die
    -- Geometrie des FENSTERS gelesen, und das trägt keine Lupe. Also
    -- in UIParent-Einheiten rechnen und am Ende EINMAL teilen -- dann
    -- liegt die Vorgabe auch unter der Lupe rechts neben dem Fenster
    -- und nicht bei Lupe 4 ein Stück außerhalb des Bildes.
    local schirmB, schirmH = Schirm()
    local lupe = LupeLesen()
    if not (type(lupe) == "number" and lupe > 0) then lupe = 1 end

    local f = (type(F) == "table") and F.rahmen or nil
    if type(f) == "table" then
        local rechts = W.Zahl(W.Ruf(f.GetRight, f))
        local links = W.Zahl(W.Ruf(f.GetLeft, f))
        local oben = W.Zahl(W.Ruf(f.GetTop, f))
        if rechts and oben then
            local x = (rechts + LUFT) / lupe
            -- RECHTS, WENN ES PASST -- SONST LINKS DANEBEN (0.34.0).
            --
            -- Bis hierher lag die Vorgabe IMMER rechts. Das ging gut,
            -- solange das Fenster schmal war; mit der breiteren
            -- Fassung bleiben auf einem Schirm von 2560 x 1440 nur
            -- noch 192 Einheiten rechts daneben, und der Kasten
            -- braucht bei Lupe 2 schon 224. AnkerKlemmen schob ihn
            -- dann über das Fenster -- die Vorschau lag MITTEN AUF
            -- den Einstellungen, also genau dort, wo man sie nicht
            -- gebrauchen kann.
            --
            -- Der Kasten wird am Anker GEMESSEN und nicht gerechnet:
            -- er trägt die Lupe schon in seinem SetScale, seine
            -- Breite steht also in denselben Einheiten wie x. Eine
            -- Rechnung "Knopfbreite plus zweimal Rand" wäre eine
            -- zweite Wahrheit über dieselbe Zahl.
            local kasten = vorschauAnker
                and W.Zahl(W.Ruf(vorschauAnker.GetWidth, vorschauAnker)) or nil
            if kasten and links and (x + kasten) > (schirmB / lupe) then
                x = (links - LUFT) / lupe - kasten
            end
            return x, (oben - schirmH) / lupe
        end
    end
    return schirmB / (2 * lupe), -(schirmH / (4 * lupe))
end

-- Die gespeicherte Position dieser Vorlage herstellen, sonst die
-- Vorgabe -- und in BEIDEN Fällen durch den Riegel. Eine Position,
-- die auf einem größeren Bildschirm gespeichert wurde, laege sonst
-- außerhalb, und die Vorschau wäre nach einem Monitorwechsel weg.
-------------------------------------------------
-- DIE VORSCHAU HAENGT AM FENSTER, UND LAESST SICH LOESEN (0.114.0)
--
-- Gewünscht: "das Template-Fenster am Hauptfenster initial verankern,
-- aber lösbar machen; es soll bei Start aber immer rechts verankert
-- sein."
--
--   VERANKERT (so beginnt JEDE Sitzung): die Vorschau steht rechts
--   neben dem Fenster, oben bündig, und FOLGT ihm, wenn man es
--   verschiebt (D.Dock.Folgen fragt die Lage des Fensters ab). Immer
--   rechts -- auch wenn dort kein Platz ist; dann hält sie der
--   Bildrand (SetClampedToScreen) und sie überdeckt den Fensterrand.
--   Die gespeicherte Lage wird in diesem Zustand NICHT gelesen und
--   nicht geschrieben.
--
--   GELOEST: ein Zug am Band löst sie. Sie bleibt, wo man sie
--   loslässt; die Lage wird je Vorlage gemerkt wie bisher, gilt aber
--   nur, solange sie gelöst ist.
--
--   WIEDER VERANKERN: Rechtsklick auf das Band.
--
-- Der Zustand ist NICHT gespeichert -- "bei Start immer verankert".
-- An D gehängt: der Hauptteil der Datei hat keine Lokalen mehr frei.
-------------------------------------------------
D.Dock = {an = true, rechts = nil, oben = nil}

-- Die verankerte Lage, in den Einheiten des Ankers (wie AnkerVorgabe:
-- am Fenster gemessen, EINMAL durch die Lupe geteilt). nil, wenn das
-- Fenster nicht zu messen ist.
function D.Dock.Lage()
    local f = (type(F) == "table") and F.rahmen or nil
    if type(f) ~= "table" then return nil end
    local rechts = W.Zahl(W.Ruf(f.GetRight, f))
    local oben = W.Zahl(W.Ruf(f.GetTop, f))
    if not (rechts and oben) then return nil end
    local _, schirmH = Schirm()
    local lupe = LupeLesen()
    if not (type(lupe) == "number" and lupe > 0) then lupe = 1 end
    D.Dock.rechts, D.Dock.oben = rechts, oben
    return (rechts + LUFT) / lupe, (oben - schirmH) / lupe
end

-- Hat sich das Fenster bewegt? Dann nachziehen. Billig genug für
-- jedes Bild: zwei Abfragen und zwei Vergleiche.
function D.Dock.Folgen()
    if not D.Dock.an or not vorschauAnker then return false end
    local f = (type(F) == "table") and F.rahmen or nil
    if type(f) ~= "table" then return false end
    local rechts = W.Zahl(W.Ruf(f.GetRight, f))
    local oben = W.Zahl(W.Ruf(f.GetTop, f))
    if rechts == D.Dock.rechts and oben == D.Dock.oben then return false end
    AnkerStellen()
    return true
end

-- Das Band sagt gelöst, wie man zurückkommt.
function D.Dock.Beschriften()
    if not (ankerText and D.Dock.text) then return end
    local zusatz = ""
    if not D.Dock.an then
        local L = S.kern.sprache
        local t = "Rechtsklick: andocken"
        if type(L) == "table" and type(L.T) == "function" then t = L.T(t) end
        zusatz = "   |cffa0a0a0" .. t .. "|r"
    end
    ankerText:SetText(D.Dock.text .. zusatz)
end

-- Für den Trockenlauf: das Band und sein Text.
function D.AnkerBand() return ankerBand end
function D.BandText() return ankerText and ankerText:GetText() or nil end

function D.Dock.Stellen(an)
    D.Dock.an = an and true or false
    if D.Dock.Beschriften then D.Dock.Beschriften() end
    if D.Dock.an then AnkerStellen() end
    return D.Dock.an
end

AnkerStellen = function()
    if not vorschauAnker then return false end
    if D.Dock.an then
        local dx, dy = D.Dock.Lage()
        if dx then
            AnkerLegen(dx, dy)
            return true
        end
    end
    local t = AnkerSpeicher()
    local pos = (type(t) == "table") and t["position"] or nil
    local x, y
    if type(pos) == "table" and #pos >= 4 then
        x, y = Zahl(pos[3], nil), Zahl(pos[4], nil)
    end
    if not (x and y) then x, y = AnkerVorgabe() end
    AnkerLegen(x, y)
    return true
end

-------------------------------------------------
-- Vorschau
-------------------------------------------------
local function VorschauLoesen()
    -- Zurück in den Vorrat von Rahmen/Indikator.lua, nicht wegwerfen:
    -- WoW kann FontStrings und Texturen nicht löschen, und wer im
    -- Designer zehnmal etwas umstellt, hätte sonst zehn verwaiste
    -- Regionen.
    for nr = #teile, 1, -1 do
        I.Loesen(teile[nr])
        teile[nr] = nil
    end
end

-- Die Einfaerbung des Knopfes in der Vorschau (0.65.1). Die
-- Begruendung, warum Sana hier selbst faerben darf, steht bei
-- flutFlaeche weiter unten.
local function FlutStellen(liste, anzahl)
    if not flutFlaeche then return end
    -- ZUR AUFRUFZEIT geholt, wie bei der Probe weiter unten:
    -- Module/Dispelbilder laedt nach dieser Datei nicht unbedingt,
    -- und ein Trockenlauf laedt oft nur einen Teil der Liste.
    local D = S.module and S.module.dispelbilder
    if type(D) ~= "table" then D = nil end
    local eintrag, platz = nil, nil
    for i = 1, anzahl do
        local e = liste[i]
        if type(e) == "table" and e.quelle == "aurenEntfernbar"
            and e.an ~= false and e.flut == true then
            eintrag, platz = e, i
            break
        end
    end
    -- IN DER LISTE VERBORGEN HEISST: AUCH SEINE EINFAERBUNG (0.79.1).
    -- Gemeldet: "wenn ich die Auren: Entfernbar abschalte in der
    -- Liste, verschwindet der Verlauf nicht aus dem Template, nur das
    -- Icon wird ausgeblendet." Die Einfaerbung gehoert zu diesem
    -- Eintrag; wer ihn mit dem Auge aus der Vorschau nimmt, will
    -- sehen, was darunter liegt.
    --
    -- NACH der Suche und nicht darin: der erste Eintrag mit Haken
    -- gewinnt am echten Knopf, ob er hier verborgen ist oder nicht.
    -- Uebersprungen, zeigte die Vorschau die Einfaerbung eines
    -- ZWEITEN Eintrags -- eine, die es im Spiel nie gibt.
    if eintrag and IstVerborgen(eintrag.kennung) then eintrag = nil end
    if not eintrag or not D or type(D.FlutDatei) ~= "function" then
        W.Gelingt(flutFlaeche.Hide, flutFlaeche)
        return
    end

    local spielart = eintrag.flutArt
    if spielart ~= "flach" then spielart = "verlauf" end
    local pfad = D.FlutDatei(spielart)
    if type(pfad) ~= "string" then
        W.Gelingt(flutFlaeche.Hide, flutFlaeche)
        return
    end

    -- DIE ART KOMMT AUS DEM DURCHSCHALTER, genau wie das Bild
    -- daneben: beides muss dieselbe Art zeigen, sonst sieht man einen
    -- blauen Ring auf gruenem Grund.
    local P = S.module and S.module.dispelprobe
    local art = nil
    if P and type(P.VorschauArt) == "function" then
        art = W.Ruf(P.VorschauArt, eintrag)
    end
    if type(art) ~= "string" or art == "" then art = "Magic" end

    -- DIE STAERKE IST DIE OPAZITAET, in denselben 0..100 wie ueberall
    -- in Sana. Am echten Knopf steckt sie im Alpha der FARBE, weil
    -- das Alpha der Flaeche dort ein Geheimaspekt ist (siehe
    -- Module/Dispelbilder.FlutFarben) -- hier geht beides, und der
    -- Weg ueber die Farbe ist derselbe.
    local staerke = W.Zahl(eintrag.flutStaerke)
    if staerke == nil then staerke = 70 end
    if staerke < 0 then staerke = 0 elseif staerke > 100 then staerke = 100 end

    W.Gelingt(flutFlaeche.SetTexture, flutFlaeche, pfad)
    local r, g, b = 1, 1, 1
    if type(D.FarbeVon) == "function" then
        local rr, gg, bb = D.FarbeVon(art)
        if rr then r, g, b = rr, gg, bb end
    end
    W.Gelingt(flutFlaeche.SetVertexColor, flutFlaeche, r, g, b,
        staerke / 100)

    -- DIE EBENE: DIESELBE WIE DER INDIKATOR, DEM SIE GEHOERT.
    --
    -- Gemeldet: "wenn ich Flaeche auswaehle passiert auch nichts" --
    -- und das galt fuer beide Spielarten. Die Einfaerbung WAR da, sie
    -- lag nur unter allem: 0.65.1 haengte sie als Textur an den
    -- flaeche-Rahmen (Ebene 1), und jeder Indikator haengt in einem
    -- EIGENEN Rahmen mit hoeherer Ebene. Ein Rahmen liegt immer ueber
    -- den Texturen seines Elternteils -- der gelbe Hintergrund deckte
    -- sie also zu.
    --
    -- AM ECHTEN KNOPF IST ES ANDERSHERUM, und das stand seit 0.40.0
    -- in Module/Auren: die Flut ist Kind des AURENKNOPFES, der
    -- Behaelter haengt an knopf.ueber, "ueber dem Charakterknopf
    -- liegt sie trotzdem". Die Vorschau muss dasselbe tun, sonst
    -- zeigt sie nicht, was im Spiel erscheint -- und genau das ist
    -- ihr einziger Zweck.
    --
    -- GERECHNET WIRD MIT DENSELBEN ZWEI FUNKTIONEN wie fuer jeden
    -- Indikator (I.EbeneZu und I.EbeneFuer). Eine eigene Zahl hier
    -- waere eine zweite Rechnung ueber dieselbe Ordnung (Regel 11) --
    -- und sie liefe auseinander, sobald jemand den Indikator eine
    -- Ebene tiefer legt.
    -- DIE REICHWEITE (0.65.2), ueber dieselbe Rechnung wie am echten
    -- Knopf: dort geht sie als texCoords in die Karte, hier direkt an
    -- die Textur. Die ZAHL kommt aus D.OberkanteFuer -- zwei
    -- Rechnungen ueber dieselbe Ordnung liefen auseinander (Regel 11).
    --
    -- NUR BEIM VERLAUF: die flache Datei ist ueberall gleich, ein
    -- Ausschnitt daraus saehe genauso aus -- aber ein stehengelassener
    -- TexCoord vom vorigen Mal nicht. Darum wird er zurueckgesetzt.
    if spielart == "verlauf" and type(D.OberkanteFuer) == "function" then
        local oben = D.OberkanteFuer(eintrag.flutHoehe)
        W.Gelingt(flutFlaeche.SetTexCoord, flutFlaeche, 0, 1, oben, 1)
    else
        W.Gelingt(flutFlaeche.SetTexCoord, flutFlaeche, 0, 1, 0, 1)
    end

    local band = I.EbeneZu(eintrag.ebene, flaeche, mitte, ueber)
    local eltern = I.Schicht(band, vorschau,
        I.EbeneFuer(eintrag.ebene, platz, anzahl))
    W.Gelingt(flutFlaeche.SetParent, flutFlaeche, eltern)
    flutFlaeche:ClearAllPoints()
    flutFlaeche:SetAllPoints(vorschau)
    W.Gelingt(flutFlaeche.Show, flutFlaeche)
end

-- Um wie viel ragt DIESE Region ueber den Knopf (breite x hoehe)
-- hinaus? Traegt das Groesste je Seite in "frei" ein. Die Rechnung
-- steht bei FREIRAUM in VorschauBauen.
--
-- AN D UND NICHT LOKAL, ebenso das Raster: die Datei steht an Luas
-- Grenze von 200 lokalen Namen im Hauptteil (luac sagt es beim
-- 201sten). Nebenbei ist die Rechnung so ohne Fenster zu pruefen.
D.FREI_STUFE = 8
function D.Hinausragen(frei, region, eintrag, breite, hoehe)
    if type(region) ~= "table" or type(eintrag) ~= "table" then return end
    local anker = eintrag.anker
    if type(anker) ~= "string" then anker = "CENTER" end
    local x = Zahl(W.Zahl(eintrag.x), 0)
    local y = Zahl(W.Zahl(eintrag.y), 0)
    local rb = Zahl(W.Zahl(W.Ruf(region.GetWidth, region)), 0)
    local rh = Zahl(W.Zahl(W.Ruf(region.GetHeight, region)), 0)
    -- Der Ankerpunkt auf dem Knopf, versetzt -- dort liegt derselbe
    -- Punkt der Region.
    local px, py = PunktAuf(0, 0, breite, hoehe, anker)
    local ix, iy = PunktAuf(0, 0, rb, rh, anker)
    local links, unten = px + x - ix, py + y - iy
    frei.links = math.max(frei.links, -links)
    frei.unten = math.max(frei.unten, -unten)
    frei.rechts = math.max(frei.rechts, links + rb - breite)
    frei.oben = math.max(frei.oben, unten + rh - hoehe)
end

-------------------------------------------------
-- Das Raster zeichnen. Ein eigener Rahmen über der Vorschau, unter den
-- Griffen und ohne Maus; die Linien aus einem Vorrat. Jede Linie ist
-- EINEN BILDPUNKT stark (P.Faktor durch die wirksame Skala) -- bei
-- Lupe 4 wäre eine Einheit ein Balken quer durch das Bild.
--
-- ÜBER DAS GANZE TEMPLATEFENSTER (0.158.0). Verlangt: "das Gitter im
-- Template bitte so ändern, dass es auch außerhalb des Unitframes
-- vorhanden ist, also im gesamten Templatefenster". Die Linien
-- zählen weiter von der OBEREN LINKEN ECKE DES UNITFRAMES -- dorthin
-- rastet ein Indikator ein --, laufen aber in beide Richtungen bis an
-- den Rand des Kastens. D.Ra.Rand() sagt, wie weit der auf jeder
-- Seite ist: der feste Rand plus der Freiraum, den VorschauBauen für
-- hinausragende Indikatoren lässt. Kasten und Unitframe tragen
-- dieselbe Skala (die Lupe sitzt auf dem Anker), also eine Rechnung.
--
-- HELL ODER DUNKEL (0.158.0). Verlangt: "wir brauchen eine
-- alternative Farbe zu Weiß, da das Gitter bei hellen Klassenfarben
-- nicht mehr zu erkennen ist". Ein Werkzeugschalter wie Einrasten:
-- "Raster dunkel" zeichnet schwarz und kräftiger.
-------------------------------------------------
D.Ra.HELL = {1, 1, 1, 0.22}
D.Ra.DUNKEL = {0, 0, 0, 0.55}

function D.Ra.DunkelLesen()
    local t = D.Ra.Werkzeug()
    return (t and t["rasterDunkel"] == true) or false
end

function D.Ra.DunkelSetzen(an)
    local t = D.Ra.Werkzeug()
    if t then t["rasterDunkel"] = an and true or false end
    D.Ra.Zeichnen()
end

-- Wie weit reicht der Kasten über das Unitframe hinaus?
function D.Ra.Rand()
    local f = type(D.freiraum) == "table" and D.freiraum or {}
    return VORSCHAU_RAND + Zahl(f.links, 0), VORSCHAU_RAND + Zahl(f.rechts, 0),
        VORSCHAU_RAND + Zahl(f.oben, 0), VORSCHAU_RAND + Zahl(f.unten, 0)
end

function D.Ra.Zeichnen()
    if not vorschau then return 0 end
    if not D.Ra.rahmen then
        D.Ra.rahmen = F.roh.Ohne("Frame", vorschau)
        D.Ra.rahmen:SetAllPoints(vorschau)
        W.Gelingt(D.Ra.rahmen.EnableMouse, D.Ra.rahmen, false)
    end
    W.Gelingt(D.Ra.rahmen.SetFrameLevel, D.Ra.rahmen,
        (W.Zahl(W.Ruf(vorschau.GetFrameLevel, vorschau)) or 1)
        + math.max(1, I.EbeneFrei() - 1))
    local g = D.Ra.Lesen()
    local breite = W.Zahl(W.Ruf(vorschau.GetWidth, vorschau)) or 0
    local hoehe = W.Zahl(W.Ruf(vorschau.GetHeight, vorschau)) or 0
    local links, rechts, oben, unten = D.Ra.Rand()
    local stark = P.Faktor() / P.Skala(D.Ra.rahmen)
    local farbe = D.Ra.DunkelLesen() and D.Ra.DUNKEL or D.Ra.HELL
    local n = 0
    local function Linie()
        n = n + 1
        local l = D.Ra.linien[n]
        if not l then
            l = D.Ra.rahmen:CreateTexture(nil, "OVERLAY")
            D.Ra.linien[n] = l
        end
        l:SetColorTexture(farbe[1], farbe[2], farbe[3], farbe[4])
        l:ClearAllPoints()
        l:Show()
        return l
    end
    if g > 0 then
        -- Senkrechte: jedes Vielfache der Weite, das INNERHALB des
        -- Kastens liegt -- auch 0 und die Kanten des Unitframes; auf
        -- dem Kastenrand selbst steht keine.
        local x = -math.floor((links - 0.001) / g) * g
        if x == 0 then x = 0 end      -- nie "-0"
        while x < breite + rechts do
            local l = Linie()
            l:SetPoint("TOPLEFT", D.Ra.rahmen, "TOPLEFT", x, oben)
            l:SetPoint("BOTTOMLEFT", D.Ra.rahmen, "BOTTOMLEFT", x, -unten)
            l:SetWidth(stark)
            x = x + g
        end
        local y = -math.floor((oben - 0.001) / g) * g
        if y == 0 then y = 0 end      -- nie "-0"
        while y < hoehe + unten do
            local l = Linie()
            l:SetPoint("TOPLEFT", D.Ra.rahmen, "TOPLEFT", -links, -y)
            l:SetPoint("TOPRIGHT", D.Ra.rahmen, "TOPRIGHT", rechts, -y)
            l:SetHeight(stark)
            y = y + g
        end
    end
    for i = n + 1, #D.Ra.linien do D.Ra.linien[i]:Hide() end
    D.Ra.rahmen.sanaLinien = n
    return n
end

function D.Ra.Setzen(wert)
    local t = D.Ra.Werkzeug()
    if not t then return end
    t["raster"] = math.floor(Klemmen(Zahl(wert, 0), 0, D.Ra.MAX) + 0.5)
    D.Ra.Zeichnen()
end

function D.Ra.EinrastenSetzen(an)
    local t = D.Ra.Werkzeug()
    if t then t["einrasten"] = an and true or false end
end

-------------------------------------------------
-- BÜNDIG AUSRICHTEN (0.101.0)
--
-- Verlangt: "eine Funktion, mit der ich Größen von Objekten
-- pixelgenau anpassen kann. Beispiel: Framegröße 300 x 96, darin ein
-- Portrait, Lebensbalken, Ressourcenbalken und eine Kopfleiste; per
-- Knopfdruck sollen alle ihre Platzierung so optimieren, dass sie
-- genau und gerade aneinander und übereinander liegen."
--
-- WAS DER KNOPF TUT: er nimmt die Lage, die der Nutzer grob gelegt
-- hat, und zieht KANTEN ZUSAMMEN, die fast aufeinander liegen. Er
-- erfindet keine Anordnung -- wer das Portrait links haben will, legt
-- es nach links.
--
--   * Je Achse für sich. Alle linken und rechten (unteren und oberen)
--     Kanten der Flächen, dazu die beiden Ränder des Unitframes.
--   * Kanten, die höchstens FANG auseinander liegen, bilden einen
--     Haufen und bekommen EINEN Wert: den Rand des Unitframes, wenn er
--     dabei ist, sonst die Kante der GRÖSSTEN Fläche -- die bleibt
--     stehen, die kleinen rücken heran. Immer eine ganze Zahl.
--   * Beide Kanten DERSELBEN Fläche kommen nie in einen Haufen: ein
--     Ressourcenbalken von vier Einheiten fiele sonst auf null.
--   * Daraus ergibt sich Lage UND Größe: eine Lücke von zwei Einheiten
--     schließt sich, indem die kleinere Fläche wächst.
--
-- WER MITMACHT: was eine Fläche ist und Breite und Höhe trägt --
-- Lebens-, Ressourcen- und Zauberbalken, Kästen (die Kopfleiste) und
-- das Portrait. Texte, Symbole, Auren und Punkte nicht: ein
-- Rollensymbol soll nicht wachsen, weil es nah an einer Kante sitzt.
--
-- GESCHRIEBEN wird wie beim Ziehen: Anker, x, y über V.Setzen, dazu
-- Breite und Höhe, wo sie sich ändern. Der Anker bleibt, solange die
-- Lage damit ganzzahlig ist (ein CENTER mit ungerader Breite wäre es
-- nicht); sonst TOPLEFT. EIN Schritt lässt sich zurücknehmen.
--
-- An D.Ord und nicht als lokale Namen -- siehe D.Ra.
-------------------------------------------------
D.Ord = {FANG = 6, FANG_MAX = 20, teil = {},
    ARTEN = {kasten = true, lebensbalken = true, ressourcen = true,
             faehigkeiten = true}}

function D.Ord.Nimmt(e)
    if type(e) ~= "table" then return false end
    if D.Ord.ARTEN[e.art] then return true end
    return e.art == "symbol" and type(e.quelle) == "string"
        and e.quelle:find("^portrait") ~= nil
end

function D.Ord.FangLesen()
    local t = D.Ra.Werkzeug()
    local w = t and Zahl(t["fang"], nil) or nil
    if not w then return D.Ord.FANG end
    return math.floor(Klemmen(w, 1, D.Ord.FANG_MAX) + 0.5)
end

function D.Ord.FangSetzen(wert)
    local t = D.Ra.Werkzeug()
    if t then
        t["fang"] = math.floor(Klemmen(Zahl(wert, D.Ord.FANG), 1, D.Ord.FANG_MAX) + 0.5)
    end
end

-- EINE ACHSE. strecken: Liste von {lo, hi, flaeche}; laenge: das Maß
-- des Unitframes auf dieser Achse. Zurück eine Liste von {lo, hi}.
function D.Ord.Achse(strecken, laenge, fang)
    local kanten = {
        {wert = 0, fest = true}, {wert = laenge, fest = true},
    }
    for i, st in ipairs(strecken) do
        kanten[#kanten + 1] = {wert = st.lo, nr = i, seite = "lo", flaeche = st.flaeche or 0}
        kanten[#kanten + 1] = {wert = st.hi, nr = i, seite = "hi", flaeche = st.flaeche or 0}
    end
    table.sort(kanten, function(a, b)
        if a.wert ~= b.wert then return a.wert < b.wert end
        if (a.fest and 1 or 0) ~= (b.fest and 1 or 0) then return a.fest == true end
        if (a.nr or 0) ~= (b.nr or 0) then return (a.nr or 0) < (b.nr or 0) end
        return (a.seite or "") < (b.seite or "")
    end)
    local haufen, h = {}, nil
    for _, k in ipairs(kanten) do
        if not h or (k.wert - h.erste) > fang or (k.nr and h.hat[k.nr]) then
            h = {erste = k.wert, kanten = {}, hat = {}}
            haufen[#haufen + 1] = h
        end
        h.kanten[#h.kanten + 1] = k
        if k.nr then h.hat[k.nr] = true end
    end
    local neu = {}
    for i, st in ipairs(strecken) do neu[i] = {lo = st.lo, hi = st.hi} end
    for _, hf in ipairs(haufen) do
        local ziel, gross = nil, -1
        for _, k in ipairs(hf.kanten) do
            if k.fest then ziel, gross = k.wert, math.huge
            elseif k.flaeche > gross then ziel, gross = k.wert, k.flaeche end
        end
        ziel = math.floor(ziel + 0.5)
        for _, k in ipairs(hf.kanten) do
            if k.nr then neu[k.nr][k.seite] = ziel end
        end
    end
    -- Nichts fällt zusammen: wer danach keine Ausdehnung hätte,
    -- behält seine alte, auf ganze Zahlen gerundet.
    for i, st in ipairs(strecken) do
        if neu[i].hi - neu[i].lo < 1 then
            local lo = math.floor(st.lo + 0.5)
            neu[i].lo, neu[i].hi = lo, lo + math.max(1, math.floor(st.hi - st.lo + 0.5))
        end
    end
    return neu
end

-- BEIDE ACHSEN. rechtecke: Liste von {l, u, b, h}; zurück dasselbe.
function D.Ord.Rechnen(rechtecke, breite, hoehe, fang)
    local wx, wy = {}, {}
    for i, r in ipairs(rechtecke) do
        local fl = r.b * r.h
        wx[i] = {lo = r.l, hi = r.l + r.b, flaeche = fl}
        wy[i] = {lo = r.u, hi = r.u + r.h, flaeche = fl}
    end
    local nx = D.Ord.Achse(wx, breite, fang)
    local ny = D.Ord.Achse(wy, hoehe, fang)
    local neu = {}
    for i in ipairs(rechtecke) do
        neu[i] = {l = nx[i].lo, u = ny[i].lo,
                  b = nx[i].hi - nx[i].lo, h = ny[i].hi - ny[i].lo}
    end
    return neu
end

-- Die Flächen der Vorlage, wie die Vorschau sie gerade zeigt: die
-- Größe von der Region, die Lage aus Anker und Versatz gerechnet --
-- dieselbe Rechnung wie I.Stellen, rückwärts.
function D.Ord.Sammeln()
    local liste = {}
    if not (vorschau and V and vorlagenart) then return liste, 0, 0 end
    -- GANZE ZAHLEN: Maße sind in der Vorlage ganze Einheiten, aber
    -- P.Groesse legt sie auf das Bildpunktgitter -- aus 140 werden
    -- 140,27. Gerechnet wird mit dem, was GEMEINT ist; sonst wäre
    -- kein Versatz von der rechten Kante je ganzzahlig.
    local function R(n) return n and math.floor(n + 0.5) or nil end
    local B = R(W.Zahl(W.Ruf(vorschau.GetWidth, vorschau))) or 0
    local H = R(W.Zahl(W.Ruf(vorschau.GetHeight, vorschau))) or 0
    for _, e in ipairs(V.Indikatoren(vorlagenart) or {}) do
        local teil = D.Ord.teil[e.kennung]
        if teil and teil.region and D.Ord.Nimmt(e) then
            local b = R(W.Zahl(W.Ruf(teil.region.GetWidth, teil.region)))
            local h = R(W.Zahl(W.Ruf(teil.region.GetHeight, teil.region)))
            if b and h and b > 0 and h > 0 then
                local anker = type(e.anker) == "string" and e.anker or "CENTER"
                local fx, fy = PunktAuf(0, 0, B, H, anker)
                local px, py = PunktAuf(0, 0, b, h, anker)
                liste[#liste + 1] = {eintrag = e, anker = anker,
                    l = fx + Zahl(e.x, 0) - px, u = fy + Zahl(e.y, 0) - py,
                    b = b, h = h}
            end
        end
    end
    return liste, B, H
end

function D.Ord.Ganz(n) return math.abs(n - math.floor(n + 0.5)) < 0.001 end

-- Der Knopf. Zurück: wie viele Indikatoren sich geändert haben.
function D.Ord.Ausrichten()
    if not (V and vorlagenart) then return 0 end
    if type(V.Gesperrt) == "function" and V.Gesperrt(vorlagenart) then return 0 end
    local liste, B, H = D.Ord.Sammeln()
    if #liste == 0 then return 0 end
    local neu = D.Ord.Rechnen(liste, B, H, D.Ord.FangLesen())
    local schritt, zahl = {}, 0
    local function Schreiben(e, feld, wert)
        if e[feld] == wert then return end
        schritt[#schritt + 1] = {kennung = e.kennung, feld = feld, alt = e[feld]}
        V.Setzen(vorlagenart, e.kennung, feld, wert)
    end
    local function Grenze(feld, wert)
        local f = Beschreibung(feld)
        return math.floor(Klemmen(wert, Zahl(f and f.min, -600), Zahl(f and f.max, 600)) + 0.5)
    end
    eigeneAenderung = true
    for i, r in ipairs(liste) do
        local n, e = neu[i], r.eintrag
        local lage = math.abs(n.l - r.l) > 0.01 or math.abs(n.u - r.u) > 0.01
        local bAnders = math.abs(n.b - r.b) > 0.01
        local hAnders = math.abs(n.h - r.h) > 0.01
        if lage or bAnders or hAnders then
            local vorher = #schritt
            local anker = r.anker
            local fx, fy = PunktAuf(0, 0, B, H, anker)
            local px, py = PunktAuf(n.l, n.u, n.b, n.h, anker)
            if not (D.Ord.Ganz(px - fx) and D.Ord.Ganz(py - fy)) then
                anker = "TOPLEFT"
                fx, fy = PunktAuf(0, 0, B, H, anker)
                px, py = PunktAuf(n.l, n.u, n.b, n.h, anker)
            end
            Schreiben(e, "anker", anker)
            Schreiben(e, "x", Grenze("x", px - fx))
            Schreiben(e, "y", Grenze("y", py - fy))
            if bAnders then Schreiben(e, "breite", Grenze("breite", n.b)) end
            if hAnders then Schreiben(e, "hoehe", Grenze("hoehe", n.h)) end
            if #schritt > vorher then zahl = zahl + 1 end
        end
    end
    if #schritt > 0 then
        D.Ord.letzter = {art = vorlagenart, schritt = schritt}
        V.Geaendert(vorlagenart)
    end
    eigeneAenderung = false
    if #schritt > 0 then Auffrischen() end
    return zahl
end

function D.Ord.Kann() return D.Ord.letzter ~= nil and D.Ord.letzter.art == vorlagenart end

-- Den letzten Schritt zurücknehmen -- einen, nicht eine Geschichte.
function D.Ord.Zurueck()
    local l = D.Ord.letzter
    if not (l and V and l.art == vorlagenart) then return 0 end
    if type(V.Gesperrt) == "function" and V.Gesperrt(vorlagenart) then return 0 end
    eigeneAenderung = true
    for i = #l.schritt, 1, -1 do
        local s = l.schritt[i]
        V.Setzen(l.art, s.kennung, s.feld, s.alt)
    end
    V.Geaendert(l.art)
    eigeneAenderung = false
    D.Ord.letzter = nil
    Auffrischen()
    return #l.schritt
end

VorschauBauen = function()
    if not (vorschau and V and I) then return 0 end
    VorschauLoesen()
    D.Ord.teil = {}

    local bMin, bMax = Grenzen("breite")
    local hMin, hMax = Grenzen("hoehe")
    local breite = Klemmen(MassLesen("breite", 100), bMin, bMax)
    local hoehe = Klemmen(MassLesen("hoehe", 40), hMin, hMax)
    P.Groesse(vorschau, breite, hoehe)

    -- Der Kasten um den Knopf wird seit 0.79.0 NACH den Indikatoren
    -- bemessen (siehe FREIRAUM weiter unten): wie viel Platz er
    -- braucht, haengt daran, was ueber den Knopf hinausragt.
    --
    -- DIE LUPE BLEIBT HIER OBEN, vor den Indikatoren: die runden ihre
    -- Masse auf ganze Bildpunkte (P.RundeGroesse), und das rechnet
    -- mit der wirksamen Skala. Stuende SetScale erst unten, rundeten
    -- sie nach der ALTEN Lupe (Pruefung/lupe_dry.lua, Abschnitt 5,
    -- hat genau das gemeldet).
    if vorschauAnker then
        W.Gelingt(vorschauAnker.SetScale, vorschauAnker, LupeLesen())
    end
    if ankerText then
        D.Dock.text = string.format("%s  %d x %d",
            VorlagenName(vorlagenart), breite, hoehe)
        D.Dock.Beschriften()
    end

    local nr = 0
    -- NICHT ipairs, und nicht mehr ohne Index (0.56.0): die
    -- Rahmenebene eines Indikators hängt an seinem LISTENPLATZ, also
    -- braucht diese Schleife ihn -- und #liste, denn Platz 1 liegt
    -- vorn. ipairs bricht am ersten Loch ab; SanaDB kann nach einem
    -- Absturz eines enthalten, und alles danach wäre still
    -- verschwunden. Dieselbe Form wie in Module/Indikatoren.Aufbauen.
    local liste = Liste()
    local anzahl = #liste
    -- Wie weit die Indikatoren ueber den Knopf hinausragen, je Seite
    -- (siehe FREIRAUM am Ende dieser Funktion).
    local frei = {links = 0, rechts = 0, oben = 0, unten = 0}

    -- DIE EINFAERBUNG STELLEN (0.65.1), vor den Indikatoren: sie
    -- gehoert zum KNOPF und nicht zu einem von ihnen.
    --
    -- DER ERSTE EINTRAG MIT HAKEN GEWINNT. Am echten Knopf baut JEDER
    -- Eintrag mit "flut" seine eigene Flaeche, und mehrere lägen
    -- uebereinander. Das in der Vorschau nachzubilden hiesse, mehrere
    -- Texturen zu fuehren, um einen Fall abzubilden, den niemand
    -- einstellt -- zwei Entfernbar-Indikatoren auf einem Knopf, beide
    -- mit Einfaerbung. Steht im Changelog als das, was es ist: eine
    -- Vereinfachung, keine Abbildung.
    FlutStellen(liste, anzahl)

    for i = 1, anzahl do
      local eintrag = liste[i]
      if type(eintrag) == "table" then
        -- DREI Unterrahmen, damit "ebene" überhaupt etwas bedeutet --
        -- genau wie knopf.flaeche, knopf.mitte und knopf.ueber in
        -- Rahmen/Knopf.lua. Ein StatusBar ist ein eigener RAHMEN und
        -- deckt FontStrings derselben Fläche zu, auch im Layer OVERLAY;
        -- und zwei Rahmen DERSELBEN Ebene haben keine festgelegte
        -- Zeichenfolge -- darum die mittlere für die Kopfleiste.
        --
        -- Zugeordnet wird über I.EbeneZu und nicht hier: bis 0.27.0
        -- stand dieselbe Zeile auch in Module/Indikatoren.lua, und mit
        -- drei Werten wäre das die dritte Gelegenheit, sie
        -- auseinanderlaufen zu lassen (Regel 8).
        --
        -- UND SEIT 0.56.0 EIN ZWISCHENRAHMEN DARIN (I.Schicht), dessen
        -- Ebene aus Ebene UND Listenplatz kommt. Gerechnet wird mit
        -- DERSELBEN Funktion wie am echten Knopf (I.EbeneFuer) -- zwei
        -- Rechnungen über dieselbe Ordnung laufen auseinander (Regel
        -- 11), und die Vorschau wäre dann genau das, was sie nicht
        -- sein darf: eine andere Schichtung als das Spiel.
        local band = I.EbeneZu(eintrag.ebene, flaeche, mitte, ueber)
        local eltern = I.Schicht(band, vorschau,
            I.EbeneFuer(eintrag.ebene, i, anzahl))
        -- Der Rahmenschlüssel für die Vorschau IST die Vorlagenart:
        -- seit 0.9.4 liegen Vorlagen und Einstellungen unter demselben
        -- Schlüssel. Bis 0.9.3 musste Sp.RahmenZuArt die Art
        -- "charakter" auf den Spielerrahmen abbilden, und wer die
        -- Aggrofarbe am Fokusrahmen anders gestellt hatte, sah sie in
        -- der Vorschau nicht. Das ist damit erledigt.
        -- VERBORGEN HEISST: GAR NICHT ERST BAUEN (0.70.0).
        --
        -- Und nicht "bauen und verstecken". Ein versteckter Teil ginge
        -- beim naechsten VorschauLoesen in den Vorrat und kaeme dort
        -- versteckt wieder heraus -- die Vorratsfalle, die in dieser
        -- Reihe dreimal zugeschlagen hat (0.64.0 Fuellfarbe, 0.65.0
        -- Dispelbild, 0.66.0 Animation). Wer nichts baut, hat nichts
        -- zurueckzusetzen.
        --
        -- i UND anzahl BLEIBEN UNVERAENDERT, auch fuer die
        -- uebersprungenen: die Rahmenebene der anderen haengt daran
        -- (I.EbeneFuer), und ein Ausblenden darf ihre Schichtung nicht
        -- verschieben. Sonst sieht man beim Ausblenden eines Nachbarn
        -- etwas anderes als im Spiel.
        local teil = (not IstVerborgen(eintrag.kennung))
            and I.Vorschau(eltern, eintrag, vorschau, VorschauRahmen())
            or nil
        if teil then
            nr = nr + 1
            teile[nr] = teil
            D.Ord.teil[eintrag.kennung] = teil
            -- Ausgeschaltete Indikatoren bleiben sichtbar, nur blass:
            -- sonst wären sie im Designer nicht anzufassen. "an" ist
            -- eine Nutzereinstellung und nie geheim, der Test also
            -- unbedenklich.
            teil.region:SetAlpha(eintrag.an and 1 or 0.35)

            D.Hinausragen(frei, teil.region, eintrag, breite, hoehe)

            local g = GriffHolen(nr)
            g.teil = teil
            g.kennung = eintrag.kennung
            g:ClearAllPoints()
            -- Gleiche Größe ohne eigene Rechnung: ein FontString mit
            -- Breite 0 bemisst sich selbst, und der Griff bekommt
            -- dessen Kanten mit. Beim Ziehen führt die Region den
            -- Griff mit, nicht umgekehrt.
            g:SetAllPoints(teil.region)
            g:Show()
        end
      end
    end

    for weiter = nr + 1, #griffe do
        local g = griffe[weiter]
        g.teil, g.kennung = nil, nil
        g:SetScript("OnUpdate", nil)
        g:Hide()
    end

    -------------------------------------------------
    -- FREIRAUM (0.79.0)
    --
    -- Verlangt: "Ich möchte einige Auren ausserhalb des Rahmens
    -- platzieren, dazu wäre es schön, wenn im Template-Fenster Platz
    -- geschaffen wird." Bis 0.78.0 war der Kasten immer Knopf plus
    -- 6 Einheiten Rand: was darueber hinausragte, lag oben auf dem
    -- Greifband (und war dort nicht anzufassen -- das Band liegt
    -- ueber der Vorschau und nimmt die Maus) und unten im Freien.
    --
    -- DER KASTEN WAECHST UM DAS, WAS HINAUSRAGT -- je Seite einzeln,
    -- und ohne Einstellung: wer nichts nach draussen legt, sieht
    -- denselben Kasten wie bisher.
    --
    -- GERECHNET, NICHT GEMESSEN. I.Stellen setzt jeden Indikator mit
    -- SetPoint(anker, bezug, anker, x, y) (Rahmen/Indikator.lua) --
    -- Anker und Versatz stehen im Eintrag, die Groesse hat die
    -- Region. GetLeft/GetBottom werden NICHT gefragt: die koennen
    -- geheim sein und stimmen erst nach dem naechsten Layoutlauf
    -- (die vier Fassungen 0.55.0 bis 0.55.3, siehe BesterAnker). Ist
    -- die Groesse nicht lesbar, zaehlt die Region als Punkt -- wie
    -- dort.
    --
    -- AUF 8 AUFGERUNDET: der Knopf sitzt im Kasten hinter dem linken
    -- und oberen Freiraum, er wandert also auf dem Schirm, wenn der
    -- sich aendert. Mit der Rundung tut er das in Stufen und nicht
    -- bei jedem Bildpunkt, um den ein Indikator verschoben wird.
    -------------------------------------------------
    -- UNTER EINER EINHEIT ZAEHLT NICHT: die Vorschau und ihre
    -- Indikatoren werden auf ganze Bildpunkte gerundet
    -- (P.RundeGroesse), ein Rahmen ueber den ganzen Knopf ist dann
    -- 100,27 breit und der Knopf rechnerisch 100. Ohne diese Zeile
    -- machte ein Viertelpunkt Rundung acht Einheiten Freiraum.
    local function Stufe(z)
        if z < 1 then return 0 end
        return math.ceil(z / D.FREI_STUFE) * D.FREI_STUFE
    end
    frei.links, frei.rechts = Stufe(frei.links), Stufe(frei.rechts)
    frei.oben, frei.unten = Stufe(frei.oben), Stufe(frei.unten)
    D.freiraum = frei

    -- ORIGINALGROESSE, KEINE SKALIERUNG. Bis 0.20.1 stand hier ein
    -- SetScale auf das Mindeste aus (LINKS_BREITE-6)/breite und
    -- (VORSCHAU_HOEHE-6)/höhe -- der ganze Mangel, siehe DIE
    -- VORSCHAU SCHWEBT. Der Kasten wächst jetzt mit dem Knopf, der
    -- Anker um das Greifband dazu.
    if vorschauAnker then
        -- DIE LUPE IST SCHON GESTELLT (oben, vor den Indikatoren) --
        -- und das muss sie sein, vor jeder Masszahl: SchirmEigen und
        -- AnkerKlemmen rechnen in den Einheiten des Ankers, und die
        -- hängen an ihr. W.Gelingt und nicht roh -- SetScale ist
        -- IsProtectedFunction (SimpleFrameAPIDocumentation.lua:1470)
        -- und hat KEINEN Returns-Block, "nichts geliefert" wäre also
        -- von "geworfen" nicht zu unterscheiden.
        --
        -- AUF DEM ANKER UND NICHT AUF DER VORSCHAU: der Kasten, das
        -- Greifband und seine Beschriftung sollen mitwachsen -- wer
        -- einen Knopf vierfach vergroessert, will auch das Band in
        -- derselben Größe anfassen. Und nur eine Stelle trägt die
        -- Lupe, sonst multiplizierten sich zwei.

        local kastenB = breite + frei.links + frei.rechts + 2 * VORSCHAU_RAND
        local kastenH = hoehe + frei.oben + frei.unten + 2 * VORSCHAU_RAND
        P.Groesse(vorschauAnker, kastenB, kastenH + ANKER_BAND)
        if vorschauFach then
            P.Groesse(vorschauFach, kastenB, kastenH)
            -- DER KNOPF SITZT NICHT MEHR IN DER MITTE, sondern so,
            -- dass auf jeder Seite genau der Platz ist, den sie
            -- braucht.
            --
            -- NUR, WENN SICH DARAN ETWAS AENDERT: diese Funktion
            -- laeuft bei jedem Reglerzug, und ein Knopf, der dabei
            -- jedes Mal geloest und neu gesetzt wird, ist Arbeit ohne
            -- Wirkung.
            if vorschau.sanaFreiLinks ~= frei.links
                or vorschau.sanaFreiUnten ~= frei.unten then
                vorschau.sanaFreiLinks = frei.links
                vorschau.sanaFreiUnten = frei.unten
                vorschau:ClearAllPoints()
                P.Punkt(vorschau, "BOTTOMLEFT", vorschauFach, "BOTTOMLEFT",
                    VORSCHAU_RAND + frei.links, VORSCHAU_RAND + frei.unten)
            end
        end

        -- SchirmEigen und nicht Schirm: der Kasten ist in seinen
        -- eigenen Einheiten immer gleich groß, der Bildschirm wird
        -- darin unter der Lupe GEMESSEN kleiner. Mit Schirm() wäre
        -- ein 200er Knopf bei Lupe 4 "passt" -- und ragte dann über
        -- den halben Bildschirm hinaus, ohne geklemmt zu werden.
        local schirmB, schirmH = SchirmEigen()
        ankerPasst = (kastenB <= schirmB)
            and ((kastenH + ANKER_BAND) <= schirmH)
        -- Nur klemmen, solange es überhaupt gehen kann -- siehe DER
        -- RIEGEL. false und nicht nil: ein Client merkt sich den
        -- letzten Stand, und 600 x 600 einmal gestellt und wieder
        -- zurück liesse ihn sonst ungeklemmt.
        W.Gelingt(vorschauAnker.SetClampedToScreen, vorschauAnker,
            ankerPasst and true or false)

        -- Die Größe hat sich geändert, also muss der Riegel noch
        -- einmal auf DIESELBE Lage laufen: ein gewachsener Kasten
        -- hängt sonst rechts oder unten hinaus. Aus ankerX/ankerY und
        -- nicht aus dem Rahmen zurueckgelesen -- das wäre ein Griff in
        -- das Zusammenspiel von SetSize und dem gesetzten Punkt.
        --
        -- DER KNOPF BLEIBT AUF DEM SCHIRM STEHEN, WENN DER FREIRAUM
        -- SICH AENDERT (0.79.0). Der Anker ist die linke obere Ecke
        -- des KASTENS; waechst links oder oben Freiraum dazu, saesse
        -- der Knopf sonst um genau so viel weiter rechts oder unten
        -- -- er spraenge also unter der Maus weg, sobald man einen
        -- Indikator nach draussen ablegt. Darum weicht der ANKER um
        -- denselben Betrag zurueck: der Kasten waechst nach aussen.
        --
        -- NUR INNERHALB DERSELBEN VORLAGE: jede hat ihre eigene Lage
        -- (SanaDB["designer"][<art>]["position"]), und beim Wechsel
        -- stellt AnkerStellen sie. Die verschobene Lage wird dort
        -- gleich eingetragen -- sonst stuende nach dem naechsten
        -- Oeffnen der Kasten da, wo er vor dem Wachsen stand.
        --
        -- Stoesst der Kasten dabei an den Schirmrand, klemmt
        -- AnkerLegen wie immer; dann wandert der Knopf doch.
        local vorher = D.freiVorher
        local dl, dob = 0, 0
        if type(vorher) == "table" and vorher.art == vorlagenart then
            dl = frei.links - vorher.links
            dob = frei.oben - vorher.oben
        end
        D.freiVorher = {art = vorlagenart, links = frei.links,
                        oben = frei.oben}
        -- VERANKERT WIRD HIER NEU GELEGT, nicht verschoben (0.114.1).
        -- Gemeldet mit Video: mit der Lupe wanderte die verankerte
        -- Vorschau vom Fenster weg (über 2,0) oder über es (unter
        -- 2,0). 0.114.0 hatte diesen Zweig für "verankert" nur
        -- übersprungen -- dann stand der alte Versatz unter der neuen
        -- Skala, und Versatz mal Lupe ist der Ort auf dem Schirm.
        -- D.Dock.Lage teilt durch die Lupe, die JETZT gilt.
        if D.Dock.an then
            AnkerStellen()
        elseif ankerX then
            local x, y = AnkerLegen(ankerX - dl, ankerY + dob)
            if (dl ~= 0 or dob ~= 0) and x then
                local t = AnkerSpeicher()
                if type(t) == "table" and type(t["position"]) == "table" then
                    t["position"] = {"TOPLEFT", "TOPLEFT", x, y}
                end
            end
        end
    end
    MarkierungStellen()
    -- Das Raster zuletzt: es braucht die endgültige Größe und die
    -- Lupe von oben, und seine Linien sind einen BILDPUNKT stark --
    -- das rechnet mit der wirksamen Skala.
    D.Ra.Zeichnen()
    return nr
end
-- Nach außen wie D.Auffrischen: der Trockenlauf braucht genau DIESEN
-- Weg, weil er der einzige ist, auf dem die Größe sich ändert, ohne
-- dass AnkerStellen läuft (so stellt der Massregler der Kopfzeile).
D.VorschauBauen = VorschauBauen
-- Nur für die Prüfung: ohne sie wäre von außen nicht zu messen, dass
-- auf der Vorschaufläche NICHTS liegt, was nicht zu einem Indikator
-- gehört (0.55.5).
D.Flaeche = function() return flaeche end
-- Die Einfaerbung des Knopfes (0.65.1), fuer den Trockenlauf: sie
-- WANDERT seit 0.65.2 auf die Ebene ihres Indikators und ist darum
-- nicht mehr ueber D.Flaeche() zu finden. Genau diese Wanderung ist
-- das, was geprueft werden muss -- ohne sie lag sie unter dem
-- Hintergrund.
D.Flutflaeche = function() return flutFlaeche end

local function VorschauFachBauen()
    -- DER ANKER IST EIN KIND DES SEITENINHALTS, und das ist der ganze
    -- Grund, warum die Vorschau nicht nach dem Schließen über dem
    -- Spiel stehenbleibt: Sichtbarkeit ist hierarchisch. F.Verstecken
    -- versteckt das Fenster, ein Seitenwechsel versteckt inhalt
    -- (Fenster.Waehlen: s.inhalt:Show() bzw. :Hide()) -- und beides
    -- nimmt den Anker mit, ohne dass irgendwo ein zweites Verstecken
    -- stehen muss. Ein eigener Rahmen an UIParent hätte dafür einen
    -- OnHide-Haken gebraucht, und ein vergessener Haken ist genau der
    -- Fehler, den man im Trockenlauf nie sieht und im Kampf verflucht.
    --
    -- VERANKERT ist er trotzdem an UIParent, nicht am Fenster: er soll
    -- stehen bleiben, wenn das Fenster verschoben wird. Elternschaft
    -- und Verankerung sind zwei verschiedene Dinge, und hier braucht
    -- man sie verschieden.
    vorschauAnker = F.roh.Ohne("Frame", seiteninhalt)
    P.Groesse(vorschauAnker, 100 + 2 * VORSCHAU_RAND,
        40 + 2 * VORSCHAU_RAND + ANKER_BAND)

    -- UEBER DAS FENSTER, obwohl er darin hängt.
    --
    -- Die Lage SEINER Ebene ist dieselbe Frage wie beim Verschiebegriff
    -- des Fensters (Oberflaeche/Fenster.lua, GRIFF_UEBER): das
    -- NineSlice der Vorlage trägt frameLevel 500 und setAllPoints, der
    -- Griff liegt darüber, der Schliessknopf noch einmal 10 höher.
    -- Der Anker muss über alles davon -- sonst stiehlt ihm das
    -- Titelband die Maus, sobald er darüber liegt. Die Zahl wird NICHT
    -- abgeschrieben, sondern von dort geholt.
    local strata = (type(F) == "table" and type(F.STRATA) == "string")
        and F.STRATA or "DIALOG"
    W.Gelingt(vorschauAnker.SetFrameStrata, vorschauAnker, strata)
    -- SetToplevel ist der RUECKWEG und kein Schmuck: das Fenster ist
    -- selbst toplevel, und ein Klick darauf hebt es in seiner Schicht
    -- nach oben -- unter Umständen über den Anker. Ohne toplevel
    -- bliebe die Vorschau dann begraben; mit ihm holt ein Klick sie
    -- zurück.
    W.Gelingt(vorschauAnker.SetToplevel, vorschauAnker, true)
    local fensterEbene = 0
    local fr = (type(F) == "table") and F.rahmen or nil
    if type(fr) == "table" then
        fensterEbene = math.max(0,
            Zahl(W.Zahl(W.Ruf(fr.GetFrameLevel, fr)), 0))
    end
    W.Gelingt(vorschauAnker.SetFrameLevel, vorschauAnker,
        fensterEbene + Zahl((type(F) == "table") and F.GRIFF_UEBER or nil, 600)
        + 100)
    W.Gelingt(vorschauAnker.SetMovable, vorschauAnker, true)
    W.Gelingt(vorschauAnker.SetClampedToScreen, vorschauAnker, true)

    -------------------------------------------------
    -- Das Greifband
    --
    -- Ein eigenes Band und nicht der ganze Kasten: im Kasten wird
    -- GEZOGEN (die Indikatoren), und ein Zug am Kasten würde die
    -- Vorschau mitnehmen, statt den angefassten Indikator zu legen.
    -- Dasselbe Verhältnis wie beim Fenster, das nur am Kopf
    -- verschiebbar ist.
    -------------------------------------------------
    ankerBand = F.roh.Ohne("Frame", vorschauAnker)
    P.Punkt(ankerBand, "TOPLEFT", vorschauAnker, "TOPLEFT", 0, 0)
    P.Punkt(ankerBand, "TOPRIGHT", vorschauAnker, "TOPRIGHT", 0, 0)
    P.Hoehe(ankerBand, ANKER_BAND)
    ankerBand:EnableMouse(true)
    W.Gelingt(ankerBand.SetFrameLevel, ankerBand,
        Zahl(W.Zahl(W.Ruf(vorschauAnker.GetFrameLevel, vorschauAnker)), 1) + 5)

    local bandGrund = ankerBand:CreateTexture(nil, "BACKGROUND")
    bandGrund:SetAllPoints(ankerBand)
    -- Dieselbe Farbe wie der Verschiebegriff in Kern/Verschieben.lua:
    -- "hier kannst du anfassen" soll in Sana überall gleich aussehen.
    bandGrund:SetColorTexture(0.1, 0.5, 0.9, 0.55)

    ankerText = F.roh.Text(ankerBand, "GameFontHighlightSmall")
    ankerText:SetPoint("LEFT", ankerBand, "LEFT", 4, 0)
    ankerText:SetPoint("RIGHT", ankerBand, "RIGHT", -4, 0)
    ankerText:SetJustifyH("LEFT")
    ankerText:SetWordWrap(false)

    ankerBand:RegisterForDrag("LeftButton")
    -- W.Gelingt und nicht roh: StartMoving ist IsProtectedFunction
    -- (SimpleFrameAPIDocumentation.lua:1548), und ein Lua-Fehler im
    -- OnDragStart nimmt die ganze Seite mit.
    ankerBand:SetScript("OnDragStart", function()
        -- Der Zug LOEST die Vorschau vom Fenster (0.114.0).
        D.Dock.Stellen(false)
        W.Gelingt(vorschauAnker.StartMoving, vorschauAnker)
    end)
    -- Rechtsklick verankert wieder.
    ankerBand:SetScript("OnMouseUp", function(_, knopf)
        if knopf == "RightButton" then D.Dock.Stellen(true) end
    end)
    -- Dem Fenster folgen, solange verankert. Ein eigener kleiner
    -- Rahmen: sein OnUpdate läuft nur, wenn die Vorschau zu sehen ist.
    D.Dock.waechter = F.roh.Ohne("Frame", vorschauAnker)
    D.Dock.waechter:SetScript("OnUpdate", function() D.Dock.Folgen() end)
    ankerBand:SetScript("OnDragStop", function()
        W.Gelingt(vorschauAnker.StopMovingOrSizing, vorschauAnker)
        AnkerMerken()
    end)

    -- EIN PUNKT UND EINE GRÖSSE, nicht zwei Punkte. Zwei gegenüber
    -- liegende Punkte würden den Kasten im Spiel genauso bemessen --
    -- aber dann wäre seine Größe nur noch im Spiel zu sehen, und die
    -- Frage "ist der Kasten der Anker ohne das Band?" liesse sich im
    -- Trockenlauf nicht stellen. Die Größe setzt VorschauBauen, an
    -- derselben Stelle wie die des Ankers.
    vorschauFach = F.roh.Ohne("Frame", vorschauAnker)
    P.Punkt(vorschauFach, "TOPLEFT", vorschauAnker, "TOPLEFT", 0, -ANKER_BAND)
    P.Groesse(vorschauFach, 100 + 2 * VORSCHAU_RAND, 40 + 2 * VORSCHAU_RAND)
    -- DIE MAUS WIRD ABGEFANGEN. Der Kasten liegt jetzt über dem Spiel
    -- und nicht mehr im Fenster: ein Klick auf eine freie Stelle ginge
    -- sonst durch und traefe die Welt. Ein Frame nimmt die Maus von
    -- sich aus NICHT an (ein Button schon) -- darum steht es hier.
    vorschauFach:EnableMouse(true)

    local grund = vorschauFach:CreateTexture(nil, "BACKGROUND")
    grund:SetAllPoints(vorschauFach)
    grund:SetColorTexture(0, 0, 0, 0.3)

    -- Die Attrappe. Ein ungeschützter Rahmen, Kind des Fensters --
    -- niemals Kind eines Unit-Knopfes, und niemals mit einer Charakter
    -- bekannt gemacht.
    vorschau = F.roh.Ohne("Frame", vorschauFach)
    -- UNTEN LINKS und nicht mehr in der Mitte (0.79.0): VorschauBauen
    -- rueckt den Knopf um den Freiraum ein, den die Indikatoren
    -- brauchen. Ohne Freiraum ist das dieselbe Stelle wie die Mitte.
    P.Punkt(vorschau, "BOTTOMLEFT", vorschauFach, "BOTTOMLEFT",
        VORSCHAU_RAND, VORSCHAU_RAND)
    vorschau.sanaFreiLinks, vorschau.sanaFreiUnten = 0, 0
    P.Groesse(vorschau, 100, 40)

    -- FUENF EBENEN LUFT NACH OBEN, und das ist der Grund, warum die
    -- Vorschau in 0.5.0 ein schwarzer Kasten war: A.Rundrahmen hängt
    -- seinen Hintergrund eine Ebene UNTER das Ziel. Ein Kind nimmt die
    -- Ebene seines Elternteils plus eins -- minus eins ist also genau
    -- die Ebene des Faches, und dort liegt schon dessen eigene dunkle
    -- Fläche. Was dann oben liegt, entscheidet nichts Verlässliches
    -- mehr. Mit dem Abstand liegt der Rundrahmen sicher darüber.
    local fachEbene = W.Zahl(W.Ruf(vorschauFach.GetFrameLevel, vorschauFach)) or 1
    W.Gelingt(vorschau.SetFrameLevel, vorschau, fachEbene + 5)

    -- KEIN EIGENER GRUND MEHR UNTER DER VORSCHAU, und das ist der
    -- Zweck des Katalogeintrags "Hintergrund". Bis zum Rückbau des
    -- Knopfgrundes stand hier ein A.Rundrahmen aus
    -- rahmen[<r>].aussehen -- plus ein hartcodierter Rückfall
    -- SetColorTexture(0.08, 0.08, 0.08, 0.9) für Clients ohne
    -- Neun-Teile-Grafik. Das waren zwei weitere Stellen, an denen
    -- Hintergrundwerte eines Knopfes standen; genau die zweite
    -- Wahrheit, die der Eintrag vermeidet.
    --
    -- Der echte Knopf ist jetzt durchsichtig, solange niemand einen
    -- Hintergrund angelegt hat -- also ist es die Vorschau auch. Legt
    -- man ihn an, baut sie ihn als Indikator mit, wie jeden anderen,
    -- und zeigt damit wieder genau, was man bekommt. Dass man die
    -- Attrappe trotzdem sieht, leistet die dunkle Fläche des
    -- vorschauFach darunter (oben, 30 % Schwarz).

    -- DIE DREI BAENDER, und die Zahlen kommen aus Rahmen/Indikator
    -- (I.EbeneBasis) -- seit 0.56.0 sind es 1, 301 und 601, und sie
    -- standen bis 0.55.5 hier UND in Rahmen/Knopf.lua geschrieben.
    -- Zwei Tabellen über dieselbe Ordnung laufen auseinander (Regel
    -- 11), und die Vorschau darf nicht anders schichten als der
    -- Knopf: das ist ihr ganzer Zweck.
    --
    -- WELCHER Indikator innerhalb eines Bandes vorn liegt, sagt sein
    -- Listenplatz -- VorschauBauen holt dafür I.Schicht.
    local vorschauEbene = W.Zahl(W.Ruf(vorschau.GetFrameLevel, vorschau)) or 1

    flaeche = F.roh.Ohne("Frame", vorschau)
    flaeche:SetAllPoints(vorschau)
    flaeche:SetFrameLevel(vorschauEbene + I.EbeneBasis("flaeche"))

    -- DIE EINFAERBUNG IN DER VORSCHAU (0.65.1)
    --
    -- Gemeldet: "Die Einfaerbung sehe ich nicht". Und sie war auch
    -- nicht zu sehen -- auch nicht mit gesetztem Haken.
    --
    -- WARUM SIE FEHLTE. Am echten Knopf baut Module/Auren die Flut
    -- ueber AddDispelTypeTexture: die Flaeche geht an Blizzards
    -- Aurenbehaelter, der sie faerbt und zeigt. In der Vorschau gibt
    -- es keinen Behaelter -- also auch keine Flut. 0.65.0 hat das
    -- Dispelbild auf das Template gebracht und die Flaeche vergessen,
    -- obwohl beides zu derselben gemeldeten Sache gehoerte.
    --
    -- HIER DARF SANA SELBST FAERBEN, und das ist kein Rueckfall in
    -- alte Fehler: der Grund fuer den Umweg ueber Blizzard ist, dass
    -- die Entfernart am echten Knopf ein GEHEIMWERT ist. In der
    -- Vorschau gibt es keine Aura und keinen Geheimwert -- die Art
    -- kommt aus dem Durchschalter (Module/Dispelprobe.VorschauArt).
    -- Es wird also nichts gelesen, was nicht gelesen werden darf.
    --
    -- AUF knopf.flaeche, wie am echten Knopf: unter allem anderen.
    flutFlaeche = flaeche:CreateTexture(nil, "BACKGROUND")
    flutFlaeche:SetAllPoints(flaeche)
    flutFlaeche:Hide()

    -- Die mittlere Ebene (0.28.0): eine Kopfleiste muss UEBER dem
    -- Balkenabbild und UNTER den Texten liegen.
    mitte = F.roh.Ohne("Frame", vorschau)
    mitte:SetAllPoints(vorschau)
    mitte:SetFrameLevel(vorschauEbene + I.EbeneBasis("mitte"))

    ueber = F.roh.Ohne("Frame", vorschau)
    ueber:SetAllPoints(vorschau)
    ueber:SetFrameLevel(vorschauEbene + I.EbeneBasis("ueber"))

    -- HIER LAG BIS 0.55.5 EIN FESTES BALKENABBILD -- eine grüne
    -- Fläche über die halbe Knopfbreite, "damit die Vorschau nicht
    -- leer aussieht".
    --
    -- Sie ist mit 0.54.0 doppelt falsch geworden und erst jetzt
    -- aufgefallen, gemeldet als "eigentlich müsste der Rahmen ohne
    -- Indikatoren komplett leer sein, er sieht aber so aus, das
    -- verwirrt":
    --
    --   * Der Lebensbalken IST seit 0.54.0 ein Indikator und bringt
    --     sein eigenes Abbild mit. Ein zweites, festes zeigte einen
    --     Balken, den es in der Vorlage gar nicht gibt -- und wer ihn
    --     dort sieht, sucht ihn in der Liste links vergeblich.
    --   * Gefaerbt hat sie sich aus aussehen.eigen -- einem
    --     Schlüssel, den Kern/Speicher mit 0.54.0 geraeumt hat (die
    --     Farbe steht jetzt im Eintrag). Es griff also immer der
    --     Rückfall, und das war das Grün.
    --
    -- Eine leere Vorlage sieht jetzt leer aus, und das ist die
    -- Wahrheit: am echten Knopf stuende dort auch nichts.

    -- Umriss und Markierung: zwei Ringe. Der Umriss zeigt, wie weit die
    -- Vorlage reicht -- ohne ihn sieht man bei dunklem Hintergrund
    -- nicht, wo der Knopf endet und wo ein Indikator schon draußen
    -- liegt.
    -- UEBER ALLEN DREI BAENDERN, nicht mehr bei +25 und +30: ein
    -- Indikator auf "ueber" liegt seit 0.56.0 bis 891 hoch. I.EbeneFrei
    -- ist die erste Ebene, die kein Band mehr belegt -- die Zahl wird
    -- hier nicht abgeschrieben.
    local frei = vorschauEbene + I.EbeneFrei()
    umriss = RingBauen(vorschau, frei + 5, UMRISS)
    umriss:SetAllPoints(vorschau)
    umriss:Show()

    markierung = RingBauen(vorschau, frei + 10, MARKE)
    markierung:Hide()

    D.vorschau = vorschau
    D.markierung = markierung
    D.umriss = umriss
    D.anker = vorschauAnker
    D.ankerBand = ankerBand
    D.ankerText = ankerText
    D.vorschauFach = vorschauFach
end

-------------------------------------------------
-- Liste der Indikatoren
--
-- Eine Zeile, zwei Schriften: oben die Kennung, unten die Art in
-- Worten. "1 name (text / name)" war die Zeile aus 0.5.0 -- richtig und
-- unlesbar.
-------------------------------------------------
local function ZeileHolen(nr)
    local z = zeilen[nr]
    if z then return z end
    -- Kein UIPanelButtonTemplate: dessen Schrift sitzt in der Mitte,
    -- und eine Liste liest man linksbündig.
    z = F.roh.Ohne("Button", listeFach)
    P.Groesse(z, LINKS_INHALT, LISTE_ZEILE - 2)
    P.Punkt(z, "TOPLEFT", listeFach, "TOPLEFT", 0, -(nr - 1) * LISTE_ZEILE)

    z.hinter = z:CreateTexture(nil, "BACKGROUND")
    z.hinter:SetAllPoints(z)
    z.hinter:SetColorTexture(MARKE[1], MARKE[2], MARKE[3], 0.22)
    z.hinter:Hide()

    -- DAS SYMBOL DER ART, rechts. Erst anlegen, dann den Text -- der
    -- Text bekommt seine Breite aus dem, was daneben uebrig bleibt.
    -- 16 x 16 und RIGHT -2 wie im eigenen Vorgänger
    -- (Indicators.lua:2398-2399).
    -- DER AUGENSCHALTER, ganz rechts (0.70.0). Ein eigener Knopf und
    -- keine Textur: er muss den Klick NEHMEN, sonst waehlt ein Klick
    -- darauf die Zeile aus, statt sie auszublenden.
    --
    -- KEIN BILD UND KEIN ATLAS: eine flache Flaeche mit Rand ist
    -- Sanas eigener Baustein (Oberflaeche/Stil.St.Flaeche), gibt es
    -- auf jedem Client, und der Unterschied "gefuellt / nur Rand" ist
    -- auf 12 Bildpunkten besser zu sehen als jedes Symbol. Eine neue
    -- Datei im Paket waere dafuer zu viel.
    z.auge = F.roh.Ohne("Button", z)
    P.Groesse(z.auge, AUGE_MASS, AUGE_MASS)
    z.auge:SetPoint("RIGHT", z, "RIGHT", -3, 0)
    St.Flaeche(z.auge, {radius = 2})
    z.auge:SetScript("OnClick", function(self)
        local k = self:GetParent() and self:GetParent().kennung
        if not k then return end
        local satz = VerborgenSatz()
        satz[k] = (satz[k] ~= true) and true or nil
        -- BEIDES AUFFRISCHEN -- die Vorschau traegt die Aenderung, die
        -- Liste ihre Anzeige. Hier stand kurz "und in dieser
        -- Reihenfolge"; das war falsch, und eine Gegenprobe hat es
        -- gezeigt: beide lesen den Satz, der schon gesetzt ist, also
        -- ist die Reihenfolge folgenlos.
        if VorschauBauen then VorschauBauen() end
        if ListeFuellen then ListeFuellen() end
    end)

    -- DAS SYMBOL DER ART sitzt jetzt VOR dem Auge.
    -- Unter der Maus sagt das Kästchen, was es tut (0.104.2).
    z.auge:SetScript("OnEnter", function(self)
        local tip = GameTooltip
        if type(tip) ~= "table" then return end
        local L = S.kern.sprache
        local text = "In der Vorschau verstecken"
        if type(L) == "table" and type(L.T) == "function" then text = L.T(text) end
        W.Gelingt(tip.SetOwner, tip, self, "ANCHOR_RIGHT")
        W.Gelingt(tip.SetText, tip, text)
        W.Gelingt(tip.Show, tip)
    end)
    z.auge:SetScript("OnLeave", function()
        if type(GameTooltip) == "table" then W.Gelingt(GameTooltip.Hide, GameTooltip) end
    end)

    z.symbol = z:CreateTexture(nil, "ARTWORK")
    z.symbol:SetPoint("RIGHT", z.auge, "LEFT", -4, 0)
    P.Groesse(z.symbol, ART_SYMBOL_MASS, ART_SYMBOL_MASS)
    z.symbol:Hide()

    -- EINE Zeile, linksbündig, senkrecht mittig. GameFontNormal und
    -- nicht ...Small: die Zeile hat jetzt 20 statt 26 und trägt nur
    -- noch einen Text, da ist Platz für die gewöhnliche Größe --
    -- und Blizzards eigene Kategorienzeile nimmt in derselben Höhe
    -- auch GameFontNormal (Blizzard_CategoryList.lua:46-69).
    z.text = F.roh.Text(z, "GameFontNormal")
    z.text:SetPoint("LEFT", z, "LEFT", 5, 0)
    z.text:SetPoint("RIGHT", z.symbol, "LEFT", -4, 0)
    z.text:SetJustifyH("LEFT")
    z.text:SetWordWrap(false)

    z:SetScript("OnClick", function(self)
        if self.kennung then Waehlen(self.kennung) end
    end)
    zeilen[nr] = z
    return z
end

local function ListeMarkieren()
    for nr = 1, zeilenZahl do
        local z = zeilen[nr]
        if z then
            if gewaehlt and z.kennung == gewaehlt then
                z.hinter:Show()
            else
                z.hinter:Hide()
            end
        end
    end
end

ListeFuellen = function()
    if not listeFach then return 0 end
    local eintraege = Liste()
    local anzahl = #eintraege

    -- KEIN DECKEL MEHR: die Liste rollt seit 0.24.0 (F.Rollfach), und
    -- damit ist "... n weitere" weg. Wer dreissig Indikatoren legt,
    -- erreicht auch den dreissigsten.
    local nr = 0
    for i = 1, anzahl do
        local e = eintraege[i]
        if type(e) == "table" then
            nr = nr + 1
            local z = ZeileHolen(nr)
            z.kennung = e.kennung
            z.an = (e.an ~= false)
            z.text:SetText(Anzeigename(e))

            -- DIE ART ALS SYMBOL. Fehlt die Datei auf diesem Client,
            -- bleibt die Fläche leer -- für einen Dateipfad gibt es
            -- keine Existenzpruefung, und SetTexture wirft nicht. Der
            -- NAME steht trotzdem da, die Zeile ist also nie leer;
            -- dass die Dateien im Repo liegen, prüft
            -- Pruefung/designer_dry.lua.
            local pfad = ArtSymbolPfad(e.art)
            if pfad and W.Gelingt(z.symbol.SetTexture, z.symbol, pfad) then
                z.symbol:Show()
            else
                z.symbol:Hide()
            end

            -- ABGESCHALTET HEISST GRAU, und zwar Text UND Symbol --
            -- so macht es der Vorgänger (Indicators.lua:2470-2476:
            -- SetTextColor(0.466...) und typeIcon-Alpha von 0,55 auf
            -- 0,15). Das "(aus)" hinter dem Namen fällt damit weg:
            -- zwei Zeichen für dieselbe Aussage sind eines zu viel.
            if z.an then
                z.text:SetTextColor(1, 0.82, 0)
                z.symbol:SetVertexColor(1, 1, 1, 0.75)
            else
                z.text:SetTextColor(0.47, 0.47, 0.47)
                z.symbol:SetVertexColor(1, 1, 1, 0.22)
            end

            -- DER AUGENSCHALTER: gefuellt heisst sichtbar, leer heisst
            -- verborgen (0.70.0).
            --
            -- ZWEI ZUSTAENDE, DIE NICHT DIESELBEN SIND: "aus" faerbt
            -- den NAMEN grau und steht in der Vorlage; "verborgen"
            -- leert den PUNKT und ist nur eine Ansichtshilfe. Zwei
            -- Orte, zwei Aussagen -- waere beides dieselbe Farbe, sähe
            -- ein ausgeblendeter Indikator aus wie ein abgeschalteter,
            -- und man suchte im Spiel nach etwas, das dort laengst da
            -- ist.
            local weg = IstVerborgen(e.kennung)
            z.auge._verborgen = weg
            St.Grund(z.auge, weg and AUGE_LEER or AUGE_VOLL)
            z:Show()
        end
    end

    for weiter = nr + 1, #zeilen do
        zeilen[weiter].kennung = nil
        zeilen[weiter]:Hide()
    end
    zeilenZahl = nr

    -- DEM ROLLFACH SAGEN, WIE HOCH DIE LISTE GEWORDEN IST -- dieselbe
    -- Rechnung wie in Umlegen für die rechte Spalte: die Zeilen
    -- werden selbst gesetzt, führen dabei aber den nach unten
    -- laufenden Versatz, den F.Rollfach erwartet.
    if listeFach then listeFach._sanaY = -(nr * LISTE_ZEILE) end
    if listeHalter and listeHalter.Nachmessen then
        listeHalter.Nachmessen()
    end

    -- Die gewählte Kennung kann weg sein (Entfernen, Vorlagenwechsel).
    if gewaehlt then
        local noch = false
        for _, e in ipairs(eintraege) do
            if e.kennung == gewaehlt then noch = true end
        end
        if not noch then gewaehlt = nil end
    end

    ListeMarkieren()
    return nr
end

-------------------------------------------------
-- Die Reihen der rechten Spalte
--
-- Jede Reihe trägt bis zu zwei Bedienelemente und je eines eine Frage
-- "gilt das jetzt?". Umlegen beantwortet sie, versteckt was nicht
-- passt UND schiebt den Rest zusammen. Nur Verstecken genügt nicht:
-- ein Loch von 46 Einheiten mitten in den Eigenschaften sieht aus wie
-- ein Fehler, und der Platz fehlt unten.
-------------------------------------------------
-- JEDE REIHE HAT EINEN NAMEN, seit 0.20.0.
--
-- Bis 0.19.0 war eine Reihe nur ihre Nummer, und Pruefung/designer_dry
-- .lua schlug sie so nach (D.reihen[11] war "Farbe"). Mit der fuenften
-- Art kamen zwoelf Reihen dazu, und eine EINGEFUEGTE Reihe verschiebt
-- jede Nummer dahinter -- die Prüfung prüft dann eine andere Zeile
-- als die gemeinte und bleibt doch grün. Ein Name ist dagegen fest.
local reiheNachName = {}

local function Reihe(name, angabe)
    angabe.name = name
    -- Eine Abschnittsueberschrift: "wo", "aussehen" und alles, was auf
    -- "Kopf" endet (0.129.0, fuer die Luft darueber in Umlegen).
    angabe.kopf = (name == "wo" or name == "aussehen"
        or name:find("Kopf$") ~= nil)
    reihen[#reihen + 1] = angabe
    reiheNachName[name] = angabe
    return angabe
end

-- Nach außen, damit der Trockenlauf eine Reihe nachschlagen kann,
-- ohne zu zählen.
function D.ReiheMit(name)
    return reiheNachName[name]
end

local function Gilt(fn)
    if type(fn) ~= "function" then return true end
    return fn() and true or false
end

Umlegen = function()
    if not rechtsFach then return 0 end
    local y = -D.OBEN_LUFT
    local frei = nil
    for _, r in ipairs(reihen) do
        local l = (r.links ~= nil) and Gilt(r.linksGilt)
        local re = (r.rechts ~= nil) and Gilt(r.rechtsGilt)

        if r.links then
            if l then r.links:Show() else r.links:Hide() end
        end
        if r.rechts then
            if re then r.rechts:Show() else r.rechts:Hide() end
        end

        -- KEIN LOCH IN DER LINKEN SPALTE (0.108.1). Gemeldet mit Bild:
        -- an der Ressourcenleiste standen "Senkrecht füllen" und
        -- "Klassenfarbe" rechts neben nichts, die "Reaktionsfarbe"
        -- eine Reihe tiefer links. Zwei Regeln, beide hier und nicht
        -- an den Reihen, damit sie für jede Art gelten:
        --
        --   1. Steht in einer Reihe NUR das rechte Element, rückt es
        --      nach links.
        --   2. Eine Reihe mit "anVorige" (der Name einer anderen
        --      Reihe) setzt ihr linkes Element in den freien rechten
        --      Platz jener Reihe, wenn die unmittelbar davor liegt und
        --      dort nur EIN Element steht. Sie kostet dann keine Höhe.
        --      Ausdrücklich benannt und kein allgemeines Auffüllen:
        --      was nebeneinander steht, soll zusammengehören.
        local an = r.anVorige and frei and frei.name == r.anVorige
            and l and not re and frei.hoehe == Zahl(r.hoehe, 24)
        if an then
            r.links:ClearAllPoints()
            P.Punkt(r.links, "TOPLEFT", rechtsFach, "TOPLEFT", HalbX(), frei.y)
            frei = nil
        elseif l or re then
            -- Ein Abschnitt faengt an: Luft darueber, ausser ganz oben.
            if r.kopf and y < -D.OBEN_LUFT then y = y - D.KOPF_LUFT end
            if l then
                r.links:ClearAllPoints()
                P.Punkt(r.links, "TOPLEFT", rechtsFach, "TOPLEFT", 0, y)
            end
            if re then
                r.rechts:ClearAllPoints()
                P.Punkt(r.rechts, "TOPLEFT", rechtsFach, "TOPLEFT",
                    l and HalbX() or 0, y)
            end
            frei = (l ~= re) and {name = r.name, y = y,
                hoehe = Zahl(r.hoehe, 24)} or nil
            y = y - Zahl(r.hoehe, 24) - REIHE_LUFT
        end
    end
    reihenHoehe = -y

    -- DEM ROLLFACH SAGEN, WIE HOCH ES GEWORDEN IST. y ist genau der
    -- Stapelmerker, den F.Rollfach erwartet -- diese Spalte setzt ihre
    -- Reihen selbst (sie stehen in zwei Spalten nebeneinander, dafür
    -- gibt es keinen Baustein), führt dabei aber denselben nach unten
    -- laufenden Versatz. Ohne diese zwei Zeilen rollt das Fach nie,
    -- weil sein Inhalt 1 hoch bliebe.
    if rechtsFach then rechtsFach._sanaY = y end
    if rechtsHalter and rechtsHalter.Nachmessen then
        rechtsHalter.Nachmessen()
    end

    return reihenHoehe
end

-------------------------------------------------
-- Wählen und Auffrischen
-------------------------------------------------
Waehlen = function(kennung)
    if type(kennung) ~= "string" then kennung = nil end
    gewaehlt = kennung
    D.Tafel.Benennen()
    ListeMarkieren()
    MarkierungStellen()
    -- EIN Aufruf für alle Bedienelemente. Genau dafür trägt jeder
    -- Baustein sein halter.Auffrischen -- in 0.5.0 stand hier eine
    -- eigene Liste von Auffrischhelfern, die in Fenster.lua
    -- hineingriff.
    F.Alles(rechtsFach)
    Umlegen()
    return gewaehlt
end
D.Waehlen = Waehlen

-- Den ersten Indikator wählen. Nach einem Vorlagenwechsel und beim
-- ersten Aufbau: eine Seite voller Eigenschaften, die zu nichts
-- gehören, ist kein guter Anfang.
local function ErstenWaehlen()
    local erster = Liste()[1]
    gewaehlt = (type(erster) == "table") and erster.kennung or nil
    return gewaehlt
end

Auffrischen = function()
    if not gebaut then return false end
    ListeFuellen()
    D.Tafel.Benennen()
    D.Rand.Stellen()
    -- VOR VorschauBauen: der Anker hängt an der VORLAGE, und ein
    -- Vorlagenwechsel läuft über Auffrischen. VorschauBauen lässt
    -- den Riegel danach noch einmal auf die neue Größe laufen.
    AnkerStellen()
    VorschauBauen()
    F.Alles(rechtsFach)
    F.Alles(linksFach)
    -- UND DIE KOPFREIHE, seit 0.16.0: dort stehen die beiden
    -- Massregler, und die Sperre läuft im Auffrischen mit. Ohne
    -- diese Zeile blieben sie bedienbar, nachdem die Auswahl auf eine
    -- GEERBTE Vorlage gewechselt hat -- die Sperre hängt am
    -- Auffrischen, nicht am Bauen.
    if seiteninhalt then F.Alles(seiteninhalt) end
    Umlegen()
    return true
end
D.Auffrischen = Auffrischen

-------------------------------------------------
-- Aufbau: die Kopfzeile
-------------------------------------------------
-------------------------------------------------
-- DREI BEREICHE, SICHTBAR GETRENNT (0.104.0)
--
-- Gemeldet: "im Designer müssen wir den Indikatorbereich deutlicher
-- vom oberen allgemeinen Bereich abgrenzen" -- und der Entwurf dazu
-- abgenommen ("das sieht gut aus, so bauen").
--
--   1. Oben "Unitframe": Template, Maße, Lupe, Eckradius. Eine
--      Überschrift mit Linie sagt, dass das fürs Ganze gilt.
--   2. Die Werkzeuge (Raster, Fangweite, Einrasten, Ausrichten) in
--      einem leisen Kasten: sie stellen das Arbeiten ein, nicht das
--      Unitframe.
--   3. Der INDIKATOR in einer eigenen Tafel mit Rand in der
--      Akzentfarbe und einer Titelzeile, die den gewählten Indikator
--      beim Namen nennt. Liste und Eigenschaften liegen gemeinsam
--      darin, mit einer Linie dazwischen.
--
-- DER PREIS IST HÖHE: Überschrift und Titelzeile nehmen den beiden
-- Spalten zusammen rund 60 Einheiten. Sie rollen; im kleinsten Fenster
-- sieht man entsprechend weniger auf einmal.
--
-- An D.Tafel und nicht als lokale Namen -- siehe D.Ra.
-------------------------------------------------
-- ABSTAND (0.104.1): "den Indikator-Frame noch etwas tiefer" -- so viel
-- Luft liegt zusätzlich zwischen dem Werkzeugkasten und der Tafel.
D.Tafel = {KOPF = 26, RAUS = 6, ABSTAND = 10, LISTENKOPF = 14, UNTEN = 8}

-------------------------------------------------
-- DER ROTE RAND AM ECHTEN UNITFRAME (0.105.0)
--
-- Gefragt: "ist es möglich, um den Unitframe, der gerade im Designer
-- ausgewählt wurde, an dem echten Unitframe einen roten Rahmen zu
-- setzen -- als Verdeutlichung, welcher gerade bearbeitet wird?"
--
-- Solange die Designer-Seite OFFEN ist, tragen alle Knöpfe der
-- gewählten Vorlagenart einen roten Rand -- bei "Gruppe" also jeder
-- Gruppenknopf, denn die Vorlage gilt für alle.
--
--   * VIER TEXTUREN auf knopf.ueber, knapp AUSSERHALB des Knopfes: sie
--     verdecken nichts, und Texturen auf einem ungeschützten Kind sind
--     auch im Kampf zu zeigen und zu verstecken (dasselbe Muster wie
--     Module/Dispelprobe).
--   * OFFEN heißt: der Vorschau-Anker ist zu sehen. Er hängt am
--     Seiteninhalt und verschwindet mit Seitenwechsel und Fenster von
--     selbst (siehe VorschauFachBauen); sein OnShow und OnHide sind
--     darum genau das Signal. Kein zweiter Haken am Fenster.
--   * Ein Knopf, der gerade nicht zu sehen ist (kein Ziel), zeigt auch
--     keinen Rand -- er hängt an ihm.
-------------------------------------------------
-- SEIT 0.105.1 ZEICHNET Oberflaeche/Fenster.lua (F.Rand): der Rand gilt
-- jetzt auch auf den Seiten mit einer Unitframe-Auswahl, etwa
-- Klickzauber. Der Designer meldet dort nur noch, welche Art er meint.
D.Rand = {DICKE = F.Rand.DICKE, FARBE = F.Rand.FARBE, offen = false}

function D.Rand.Stellen()
    -- Die Stufe der Gruppe geht denselben Weg wie der Rand: beide
    -- gelten, solange der Designer offen ist (D.Stufe weiter unten).
    if D.Stufe then D.Stufe.Anwenden() end
    return F.Rand.Zeigen("designer", D.Rand.offen and vorlagenart or nil)
end

function D.Rand.Oeffnen(offen)
    D.Rand.offen = offen and true or false
    return D.Rand.Stellen()
end

-------------------------------------------------
-- DIE PROFILE DER GRUPPENGROESSEN IN DER LISTE "Template" (0.113.2)
--
-- Gemeldet mit Bild dieser Liste: "hier steht es schonmal nicht".
-- 0.113.1 hatte die Einträge in die Liste "Unitframe" der Seiten
-- gesetzt (F.Rahmenauswahl) -- der Designer hat aber SEINE EIGENE
-- Liste, und gemeint war diese.
--
-- Der Wert ist "gruppe@25": die Vorlagenart bleibt "gruppe", dazu die
-- Stufe, die Rahmen/Gruppe.lua bearbeiten lässt. Der einfache Eintrag
-- "Gruppe" ist die Grundeinstellung bis 5. An D gehängt: der
-- Hauptteil dieser Datei steht an der Grenze von 200 Lokalen.
-------------------------------------------------
D.Stufe = {jetzt = nil}

-- Die eingeschalteten Profile, aufsteigend.
function D.Stufe.Eigene()
    if type(F.RahmenStufen) == "function" then return F.RahmenStufen() end
    return {}
end

-- Die Stufe zur jetzigen Wahl, oder nil (kein Eingriff).
function D.Stufe.Wirksam()
    if vorlagenart ~= "gruppe" then return nil end
    local eigene = D.Stufe.Eigene()
    if #eigene == 0 then return nil end
    for _, n in ipairs(eigene) do
        if n == D.Stufe.jetzt then return n end
    end
    return 5
end

function D.Stufe.Anwenden()
    local G = S.rahmen and S.rahmen.gruppe
    if type(G) ~= "table" or type(G.BearbeitenStellen) ~= "function" then
        return false
    end
    return G.BearbeitenStellen(D.Rand.offen and D.Stufe.Wirksam() or nil)
end

function D.Stufe.Wert()
    local n = D.Stufe.Wirksam()
    if n and n > 5 then return "gruppe@" .. n end
    return vorlagenart
end

function D.Stufe.Eintraege()
    local liste = {}
    if not (V and type(V.ARTEN) == "table") then return liste end
    local L = S.kern.sprache
    local function T(t)
        if type(L) == "table" and type(L.T) == "function" then return L.T(t) end
        return t
    end
    local eigene = D.Stufe.Eigene()
    for _, art in ipairs(V.ARTEN) do
        liste[#liste + 1] = {wert = art, text = VorlagenName(art)}
        if art == "gruppe" then
            -- "Gruppe (bis 5)", SOBALD es andere Grössen gibt (0.113.3,
            -- gewünscht): neben "(bis 25)" sagt ein blosses "Gruppe"
            -- nicht, für welche Grösse es gilt.
            if #eigene > 0 then
                liste[#liste].text = T(VorlagenName("gruppe")) .. " ("
                    .. T("bis") .. " 5)"
            end
            for _, n in ipairs(eigene) do
                liste[#liste + 1] = {wert = "gruppe@" .. n,
                    text = T(VorlagenName("gruppe")) .. " (" .. T("bis")
                        .. " " .. n .. ")"}
            end
        end
    end
    return liste
end

function D.Tafel.Benennen()
    local t = D.Tafel.name
    if not t then return end
    local e = (V and gewaehlt) and V.Finden(vorlagenart, gewaehlt) or nil
    t:SetText(e and Anzeigename(e) or "")
end

function D.Tafel.Bauen(inhalt, haupt, linksFach)
    local T = D.Tafel
    local tafel = F.roh.Ohne("Frame", inhalt)
    P.Punkt(tafel, "TOPLEFT", haupt, "TOPLEFT", -T.RAUS, T.KOPF + 4)
    P.Punkt(tafel, "BOTTOMRIGHT", haupt, "BOTTOMRIGHT", T.RAUS, -T.RAUS)
    -- UNTER den Spalten: die Tafel ist Grund, kein Deckel.
    W.Gelingt(tafel.SetFrameLevel, tafel,
        W.Zahl(W.Ruf(inhalt.GetFrameLevel, inhalt)) or 1)
    W.Gelingt(tafel.EnableMouse, tafel, false)
    St.Flaeche(tafel, {radius = 6, flaeche = St.FARBE.tafel,
        rand = St.AkzentFarbe(0.4)})

    local r, g, b = St.Akzent()
    local band = tafel:CreateTexture(nil, "ARTWORK")
    band:SetPoint("TOPLEFT", tafel, "TOPLEFT", 1, -1)
    band:SetPoint("TOPRIGHT", tafel, "TOPRIGHT", -1, -1)
    band:SetHeight(T.KOPF)
    band:SetColorTexture(r, g, b, 0.14)
    local strich = tafel:CreateTexture(nil, "ARTWORK")
    strich:SetPoint("TOPLEFT", band, "BOTTOMLEFT", 0, 0)
    strich:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT", 0, 0)
    strich:SetHeight(1)
    strich:SetColorTexture(r, g, b, 0.4)

    local wort = F.roh.Text(tafel, "GameFontHighlightLarge")
    wort:SetPoint("LEFT", band, "LEFT", 12, 0)
    wort:SetText("Indikator")
    local name = F.roh.Text(tafel, "GameFontNormalLarge")
    name:SetPoint("LEFT", wort, "RIGHT", 10, 0)

    -- Die Linie zwischen Liste und Eigenschaften.
    local rf = St.FARBE.rand
    local naht = tafel:CreateTexture(nil, "ARTWORK")
    naht:SetPoint("TOPLEFT", linksFach, "TOPRIGHT", SPALTE_LUFT / 2, 0)
    naht:SetPoint("BOTTOMLEFT", linksFach, "BOTTOMRIGHT", SPALTE_LUFT / 2, 0)
    naht:SetWidth(1)
    naht:SetColorTexture(rf[1], rf[2], rf[3], 1)

    -- THEMENWECHSEL (0.117.2): Rand, Band und Strich tragen den Akzent
    -- als Zahlen vom Bau, die Naht den Rand. Die Fläche selbst färbt
    -- St.Umfaerben (sie liest St.FARBE.tafel).
    St.BeiWechsel(function()
        local ar, ag, ab = St.Akzent()
        St.RandFarbe(tafel, St.AkzentFarbe(0.4))
        band:SetColorTexture(ar, ag, ab, 0.14)
        strich:SetColorTexture(ar, ag, ab, 0.4)
        naht:SetColorTexture(rf[1], rf[2], rf[3], 1)
    end)

    T.rahmen, T.name, T.band, T.naht = tafel, name, band, naht
    D.tafel = tafel
    return tafel
end

local function KopfBauen(inhalt)
    -- "UNITFRAME" (0.104.0): die Überschrift des allgemeinen Teils,
    -- mit einer Linie bis an den rechten Rand.
    do
        local h = F.Ueberschrift(inhalt, "Unitframe")
        -- GEFÄRBT WIE DIE TITELZEILE DER TAFEL (0.104.1): "den
        -- Unitframe-Header auch so färben wie den Indikator-Frame".
        -- Dasselbe Band in der Akzentfarbe, derselbe Rand, dieselbe
        -- Rundung -- die beiden Überschriften sollen als Paar lesen.
        -- Ein eigener Rahmen UNTER der Schrift; die graue Linie, die
        -- hier bis 0.104.0 lief, ist damit überflüssig.
        local r, g, b = St.Akzent()
        local band = F.roh.Ohne("Frame", h)
        -- DAS BAND IST DIE TITELZEILE EINES KASTENS (0.129.1), nicht mehr
        -- ein Kasten fuer sich. Gemeldet mit Bild: "der Bereich
        -- Indikator ist als geschlossener Kasten angelegt, der
        -- Unitframe-Bereich aber nicht". Der Kasten selbst entsteht
        -- unten (D.Tafel.kopfKasten), wenn die letzte Reihe steht; das
        -- Band liegt einen Bildpunkt innen wie bei der Indikatortafel
        -- und traegt darum keinen eigenen Rand mehr.
        band:SetPoint("TOPLEFT", h, "TOPLEFT", -D.Tafel.RAUS + 1, 4)
        band:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", D.Tafel.RAUS - 1, -3)
        W.Gelingt(band.SetFrameLevel, band,
            (W.Zahl(W.Ruf(inhalt.GetFrameLevel, inhalt)) or 1) + 1)
        W.Gelingt(band.EnableMouse, band, false)
        local farbe = band:CreateTexture(nil, "ARTWORK")
        farbe:SetAllPoints(band)
        farbe:SetColorTexture(r, g, b, 0.14)
        local strich = band:CreateTexture(nil, "ARTWORK")
        strich:SetPoint("TOPLEFT", band, "BOTTOMLEFT", 0, 0)
        strich:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT", 0, 0)
        strich:SetHeight(1)
        strich:SetColorTexture(r, g, b, 0.4)
        St.BeiWechsel(function()
            local ar, ag, ab = St.Akzent()
            farbe:SetColorTexture(ar, ag, ab, 0.14)
            strich:SetColorTexture(ar, ag, ab, 0.4)
        end)
        -- DIESELBE SCHRIFT AN DERSELBEN STELLE wie "Indikator" -- und
        -- AM BAND, nicht an der Ueberschrift: Band und Ueberschrift
        -- liegen auf derselben Ebene, und welcher von zwei gleich hohen
        -- Rahmen oben liegt, ist nicht zugesagt. Im selben Rahmen
        -- entscheidet die Lage (ARTWORK unter OVERLAY).
        local titel = F.roh.Text(band, "GameFontHighlightLarge")
        titel:SetPoint("LEFT", band, "LEFT", 12, 0)
        titel:SetText("Unitframe")
        if type(h.text) == "table" then W.Gelingt(h.text.Hide, h.text) end
        D.Tafel.kopfTitel = titel
        D.Tafel.kopf, D.Tafel.kopfBand = h, band
        D.Tafel.kopfFarbe, D.Tafel.kopfStrich = farbe, strich
    end

    -- Die Liste links, die beiden Maße rechts daneben. F.Spalten legt
    -- die Reihe als EIN Element in den Stapel; in das rechte Fach
    -- kommen noch einmal zwei Fächer, damit Breite und Höhe
    -- nebeneinander stehen.
    local oben = F.Spalten(inhalt, 2)

    -- NICHT SPERREN: auf einer geerbten Vorlage muss die Auswahl
    -- weiter bedienbar sein, sonst käme man von ihr nicht mehr weg.
    -- Sie ändert nur, WELCHE Vorlage gezeigt wird.
    -- NACH AUSSEN GEGEBEN, nicht gesetzt (0.70.0): ein Trockenlauf
    -- wechselt die Vorlage ueber DIESE Auswahl und damit auf dem Weg
    -- des Nutzers. Ein D.VorlagenartSetzen waere der Griff in einen
    -- inneren Wert, vor dem der Kommentar bei D.Vorlagenart warnt.
    D.vorlagenwahl = F.KeineSperre(F.Liste(oben[1], "Template",
        D.Stufe.Eintraege,
        D.Stufe.Wert,
        function(wert)
            if type(wert) ~= "string" then return end
            -- "gruppe@25": die Art "gruppe" und die Stufe 25 (0.113.2).
            local stufe = tonumber(wert:match("^gruppe@(%d+)$"))
            if stufe then wert = "gruppe" end
            vorlagenart = wert
            D.Stufe.jetzt = stufe
            -- Auch die Seiten merken es sich: die Seite "Gruppe" stellt
            -- das Raster des Profils, das hier zuletzt gewählt war.
            if type(F.RahmenMerken) == "function" then
                F.RahmenMerken(wert, stufe)
            end
            D.Stufe.Anwenden()
            ErstenWaehlen()
            Auffrischen()
        end))

    local masse = F.Spalten(oben[2], 2)
    -- Die Grenzen aus Kern/Vorlage.MASSE_GRENZEN, nicht abgeschrieben:
    -- dort prüft V.MassSetzen gegen dieselben Zahlen, und zwei
    -- Stände liefen auseinander.
    local bMin, bMax = Grenzen("breite")
    local hMin, hMax = Grenzen("hoehe")
    F.Regler(masse[1], "Breite", bMin, bMax, SCHRITT,
        function() return MassLesen("breite", 100) end,
        function(wert) MassSetzen("breite", wert) end)
    F.Regler(masse[2], "Höhe", hMin, hMax, SCHRITT,
        function() return MassLesen("hoehe", 40) end,
        function(wert) MassSetzen("hoehe", wert) end)

    -------------------------------------------------
    -- Die zweite Reihe: die Lupe (0.23.0)
    --
    -- EINE EIGENE REIHE und nicht ein dritter Regler neben Breite und
    -- Höhe: die beiden stellen, wie groß der Knopf IM SPIEL ist, die
    -- Lupe nur, wie groß er HIER zu sehen ist. Das sind zwei
    -- verschiedene Fragen, und drei Regler in der halben Reihe wären
    -- je 68 Einheiten breit -- ein Schieber, der nicht zu treffen ist.
    --
    -- PLATZ IST DA, gemessen: die Designer-Seite stand bei 64 von 440
    -- nutzbaren Einheiten (der Trockenlauf gibt die Höhen aus), weil
    -- die Vorschau seit 0.21.0 schwebt und die beiden Spalten ihre
    -- Höhe selbst tragen. Eine Reihe mit einem Regler kostet 46 + 8.
    --
    -- LINKS, unter "Vorlage": die Lupe gehört zu der Vorlage, die
    -- oben gewählt ist -- sie liegt je Vorlagenart (siehe LupeLesen),
    -- und untereinander ist das zu sehen. Die rechte Spalte trägt
    -- seit 0.78.0 den Eckradius (siehe unten).
    --
    -- NICHT GESPERRT, aus demselben Grund wie die Vorlagenauswahl: auf
    -- einer GEERBTEN Vorlage ändert die Lupe nichts an der Vorlage,
    -- sondern nur daran, wie groß man sie ansieht -- und ansehen muss
    -- man eine geerbte Vorlage können. Sie schreibt nach
    -- SanaDB["designer"], nicht nach V, und V.Gesperrt gilt dort
    -- nicht.
    -------------------------------------------------
    local unten = F.Spalten(inhalt, 2)
    -- Der Halter wird nach außen gegeben, damit ein Trockenlauf den
    -- Regler SELBST ziehen kann. Ohne das war der Schreibweg der Seite
    -- ungedeckt: eine Gegenprobe, die dem Regler das Schreiben nimmt,
    -- lief grün durch (L20) -- genau der Fund aus 0.20.1 an den
    -- Designer-Haken, nur an einem anderen Baustein.
    D.lupeHalter = F.KeineSperre(F.Regler(unten[1], "Lupe",
        LUPE_MIN, LUPE_MAX, LUPE_SCHRITT,
        function() return LupeLesen() end,
        function(wert) LupeSetzen(wert) end))

    -------------------------------------------------
    -- DER ECKRADIUS DES KNOPFES (0.78.0), rechts neben der Lupe und
    -- damit unter Breite und Hoehe. Verlangt: "Der Navigationspunkt
    -- Aussehen enthaelt nur noch ein Objekt, wo passt das am besten
    -- hin?" -- hierher: der Eckradius ist die FORM des Knopfes, und
    -- seine Masse stehen eine Reihe darueber. Die Seite "Aussehen"
    -- gibt es nicht mehr.
    --
    -- ER GEHOERT WEITER DEM RAHMEN, NICHT DER VORLAGE:
    -- rahmen[<r>].aussehen.radius, geschrieben ueber Sp.Setzen wie auf
    -- der alten Seite. Kein Feld ist gewandert -- gespeicherte Werte
    -- und Vererbungen gelten unveraendert.
    --
    -- DARUM AUCH EINE EIGENE SPERRE: F.SperrenAlle unten sperrt, wenn
    -- die VORLAGE geerbt ist. Der Eckradius erbt ueber "aussehen",
    -- und das ist eine andere Frage -- ein Rahmen kann seine Vorlage
    -- erben und den Radius selbst stellen, und umgekehrt. Also
    -- F.KeineSperre gegen die fremde Frage und F.Sperren mit der
    -- eigenen.
    --
    -- DIE VORSCHAU ZEIGT IHN NICHT: sie baut Indikatoren, nicht den
    -- Knopf mit seiner Maske. Zu sehen ist er an den echten Knoepfen
    -- -- die werden bei jedem Zug aufgefrischt.
    -------------------------------------------------
    local function RadiusLesen()
        local t = Sp and type(Sp.Rahmenteil) == "function"
            and Sp.Rahmenteil(VorschauRahmen(), "aussehen")
        local r = type(t) == "table" and tonumber(t.radius)
        return r or RADIUS_VORGABE
    end
    local function RadiusSetzen(wert)
        if not (Sp and type(Sp.Setzen) == "function"
            and Sp.Setzen(VorschauRahmen(), "aussehen", "radius", wert)) then
            -- Abgewiesen (geerbt): der Regler zeigt wieder, was gilt.
            if seiteninhalt then F.Alles(seiteninhalt) end
            return false
        end
        -- Alle Knoepfe, nicht nur die dieses Rahmens: ein Erbe
        -- dieses Rahmens hat denselben Radius bekommen.
        local K = S.rahmen and S.rahmen.knopf
        if K and type(K.AlleAuffrischen) == "function" then
            K.AlleAuffrischen("aussehen")
        end
        return true
    end
    local function RadiusGeerbt()
        return (Sp and type(Sp.Erbt) == "function"
            and Sp.Erbt(VorschauRahmen(), "aussehen")) and true or false
    end
    -- DIE BESCHRIFTUNG SAGT, WARUM ER GRAU IST. Auf der alten Seite
    -- stand das in der Ueberschrift ("geerbt von Spieler"); ein
    -- grauer Regler ohne Grund saehe aus wie ein Fehler. Kurz, weil
    -- die halbe Reihe schmal ist -- von WEM, steht auf "Vererbung".
    D.radiusHalter = F.KeineSperre(F.Regler(unten[2], function()
            return RadiusGeerbt() and "Eckradius |cffffd100(geerbt)|r"
                or "Eckradius"
        end,
        RADIUS_MIN, RADIUS_MAX, 1, RadiusLesen, RadiusSetzen))
    F.Sperren(D.radiusHalter, RadiusGeerbt)

    -------------------------------------------------
    -- RASTER UND AUSRICHTEN (0.100.0, 0.101.0) IN EINER REIHE unter der
    -- Lupe: Rasterweite (0 = aus), Fangweite, der Schalter zum
    -- Einrasten, und rechts die beiden Knöpfe ÜBEREINANDER.
    --
    -- EINE REIHE, NICHT ZWEI: jede Reihe hier oben kostet die beiden
    -- Spalten darunter 54 Einheiten. Mit zwei Reihen blieben ihnen 174
    -- von einst 282 -- Pruefung/designer_dry.lua hat das gemeldet.
    -- Zwei Knöpfe übereinander sind so hoch wie ein Regler.
    --
    -- Raster, Fangweite und Einrasten sind WERKZEUGE wie die Lupe: sie
    -- schreiben nach SanaDB["designer"], nicht in die Vorlage, und
    -- bleiben auf einer geerbten Vorlage stellbar. Die beiden Knöpfe
    -- SCHREIBEN in die Vorlage und sind dort gesperrt wie jeder Regler
    -- darunter.
    -------------------------------------------------
    local werkzeug = F.Spalten(inhalt, 4)
    D.rasterHalter = F.KeineSperre(F.Regler(werkzeug[1], "Raster (0 = aus)",
        0, D.Ra.MAX, 1,
        function() return D.Ra.Lesen() end,
        function(wert) D.Ra.Setzen(wert) end))
    D.fangHalter = F.KeineSperre(F.Regler(werkzeug[2], "Fangweite",
        1, D.Ord.FANG_MAX, 1,
        function() return D.Ord.FangLesen() end,
        function(wert) D.Ord.FangSetzen(wert) end))
    D.einrastenHalter = F.KeineSperre(F.Haken(werkzeug[3], "Einrasten",
        function() return D.Ra.EinrastenLesen() end,
        function(wert) D.Ra.EinrastenSetzen(wert) end))
    -- Darunter, wie die zwei Knöpfe rechts übereinander (0.158.0).
    D.dunkelHalter = F.KeineSperre(F.Haken(werkzeug[3], "Raster dunkel",
        function() return D.Ra.DunkelLesen() end,
        function(wert) D.Ra.DunkelSetzen(wert) end))
    D.ordnenHalter = F.Knopf(werkzeug[4], "Bündig ausrichten", function()
        D.Ord.Ausrichten()
        F.Alles(inhalt)
    end)
    D.zurueckHalter = F.Knopf(werkzeug[4], "Zurücknehmen", function()
        D.Ord.Zurueck()
        F.Alles(inhalt)
    end)

    -- DER LEISE KASTEN um die Werkzeuge (0.104.0). Er hängt an der
    -- Reihe und liegt unter ihren Fächern.
    do
        local reihe = werkzeug[1]:GetParent()
        local kasten = F.roh.Ohne("Frame", reihe)
        -- INNERHALB des Unitframe-Kastens (0.129.1): zwei Einheiten
        -- Abstand zu dessen Rand, wo er vorher selbst bis an die
        -- Kante reichte.
        kasten:SetPoint("TOPLEFT", reihe, "TOPLEFT", -D.Tafel.RAUS + 3, 4)
        kasten:SetPoint("BOTTOMRIGHT", reihe, "BOTTOMRIGHT",
            D.Tafel.RAUS - 3, -4)
        W.Gelingt(kasten.SetFrameLevel, kasten,
            W.Zahl(W.Ruf(reihe.GetFrameLevel, reihe)) or 1)
        W.Gelingt(kasten.EnableMouse, kasten, false)
        St.Flaeche(kasten, {radius = 4, flaeche = St.FARBE.tafelLeise})
        -- DAS WORT IM KASTEN IST WEG (0.158.1). Es stand unten im
        -- dritten Fach -- genau dort, wo seit 0.158.0 der Haken
        -- "Raster dunkel" steht. Gemeldet mit Bild: hinter dem Haken
        -- schimmerte "Werkzeuge zum Anordnen". Die Reihe hat keinen
        -- freien Platz mehr dafür; der Kasten gruppiert auch ohne Wort,
        -- und jedes Werkzeug trägt seine eigene Beschriftung.
        D.Tafel.werkzeug = kasten

        -- DER KASTEN UM DEN GANZEN UNITFRAME-BEREICH (0.129.1): von der
        -- Titelzeile bis unter die Werkzeuge, gebaut wie die Tafel des
        -- Indikators -- dieselbe Flaeche, derselbe Rand, dieselbe
        -- Rundung, derselbe Ueberstand.
        local um = F.roh.Ohne("Frame", inhalt)
        P.Punkt(um, "TOPLEFT", D.Tafel.kopf, "TOPLEFT", -D.Tafel.RAUS, 5)
        P.Punkt(um, "BOTTOMRIGHT", reihe, "BOTTOMRIGHT", D.Tafel.RAUS,
            -D.Tafel.UNTEN)
        W.Gelingt(um.SetFrameLevel, um,
            W.Zahl(W.Ruf(inhalt.GetFrameLevel, inhalt)) or 1)
        W.Gelingt(um.EnableMouse, um, false)
        St.Flaeche(um, {radius = 6, flaeche = St.FARBE.tafel,
            rand = St.AkzentFarbe(0.4)})
        St.BeiWechsel(function()
            St.RandFarbe(um, St.AkzentFarbe(0.4))
        end)
        D.Tafel.kopfKasten = um
    end

    -- Die Reihe selbst, damit der Hauptteil darunter hängen kann --
    -- die UNTERSTE, seit es drei sind. GetParent und nicht ein Griff in
    -- die Struktur von Fenster.lua: ein Fach ist ein Kind seiner Reihe.
    return werkzeug[1]:GetParent()
end

-------------------------------------------------
-- Aufbau: die linke Spalte
-------------------------------------------------
local function LinksBauen()
    -- OBEN STEHT JETZT DIE LISTE, seit 0.21.0: die Vorschau ist aus
    -- dem Fach ausgezogen (VorschauFachBauen hängt sie an den Anker,
    -- gerufen wird es in Aufbauen). Ihre 104 Einheiten und die 8 Luft
    -- darunter gehen an die Liste -- siehe LISTE_MAX.
    -- DIE KNOPFREIHEN STEHEN FEST AM UNTEREN RAND, die Liste nimmt,
    -- was darüber uebrig bleibt (0.24.0). Bis 0.23.0 war es
    -- umgekehrt: das Listenfach trug eine gerechnete Höhe
    -- (LISTE_MAX * LISTE_ZEILE) und die Knöpfe hingen darunter --
    -- also hing die Lage der Knöpfe daran, wie viele Zeilen in die
    -- Liste passen SOLLTEN. Jetzt rollt die Liste, und die Frage
    -- stellt sich nicht mehr.

    -- ZWEI REIHEN, und in der ersten steht der KATALOG statt des
    -- Knopfes "Neu".
    --
    -- Warum er den Knopf ERSETZT und nicht neben ihm steht: bis 0.20.1
    -- war die linke Spalte 372 Einheiten hoch nutzbar und brauchte 354
    -- (Vorschau 104, Luft 8, Liste 182, zwei Knopfreihen 60). Für eine
    -- dritte Reihe fehlten 10, und die rechte Spalte hat im Fall
    -- "Symbol" nur noch 8 übrig -- dort ist auch kein Platz. Seit die
    -- Vorschau schwebt, ist der Platz da (Liste 286, zwei Knopfreihen
    -- 60, zusammen 346) -- der Grund, es NICHT zu ändern, ist jetzt
    -- ein anderer: der Katalog kann alles, was "Neu" konnte, und zwei
    -- Wege zu derselben Sache sind einer zu viel. Der
    -- Katalog kann aber alles, was "Neu" konnte: sein erster Eintrag
    -- "Leerer Text" legt genau das an, was "Neu" angelegt hat. Die
    -- Höhe bleibt damit auf den Charakter genau dieselbe, und
    -- Pruefung/designer_dry.lua misst beide Spalten.
    --
    -- DREI REIHEN SEIT 0.59.0, vorher zwei.
    --
    -- Bis dahin teilten sich "Entfernen", "Hoch" und "Runter" EINE
    -- Reihe, und die Rechnung ging genau auf: 98 + 8 + 48 + 4 + 48
    -- ist die Spaltenbreite. Genau auf heisst aber auch: kein Wort
    -- darf laenger werden. "Ebene +" und "Ebene -" brauchen rund 57
    -- statt 48, und damit war die Reihe voll.
    --
    -- "ENTFERNEN NACH GANZ UNTEN" hat der Nutzer gewaehlt, und es ist
    -- mehr als Platzgewinn: der Knopf, der etwas wegwirft, steht jetzt
    -- fuer sich und nicht mehr neben zwei, die man oft hintereinander
    -- drueckt. Beide Ebenenknoepfe bekommen die halbe Spalte, also
    -- doppelt so viel wie vorher.
    --
    -- VON UNTEN NACH OBEN: Reihe 2 steht am Boden, 1 darueber, 0
    -- darueber.
    local REIHEN = 3
    local function Setzen(halter, x, reihe)
        halter:ClearAllPoints()
        P.Punkt(halter, "BOTTOMLEFT", linksFach, "BOTTOMLEFT", x,
            (REIHEN - 1 - reihe) * (KNOPF_HOEHE + 4))
    end

    -- DIE LISTE SCHREIBT NICHT EINE EINSTELLUNG, SIE LEGT AN. Darum
    -- liest sie nichts aus der Vorlage zurück: lesen() gibt immer
    -- denselben Satz, und der zeigt sich selbst (TextZu in
    -- Oberflaeche/Fenster.lua gibt einen Wert, der in keiner Liste
    -- steht, wörtlich aus). Ohne das stünde dort "--".
    --
    -- Auf dem kargen Client (keine Blizzard-Vorlage) wird daraus ein
    -- Knopf, der durch die Einträge weiterschaltet -- und weil lesen()
    -- auf keinen Eintrag passt, bleibt er beim ersten: jeder Klick
    -- legt einen "Leeren Text" an. Das ist genau der alte Knopf "Neu",
    -- und damit ist auch der Rückfall brauchbar.
    --
    -- OHNE BESCHRIFTUNG SEIT 0.59.0, und der Satz sagt sie selbst:
    -- "Anlegen: aus Katalog". Gemeldet war "den Button aus Kata... so
    -- gestalten das man das komplette Wort lesen kann" -- und der
    -- Grund fuer das Abschneiden war nicht die Spalte, sondern die
    -- Teilung darin: F.Liste gibt einer Beschriftung die halbe Breite
    -- (MarkenVersatz), von 180 blieben also 90 fuer den Text. Jetzt
    -- hat die Liste alle 180.
    --
    -- DIE BESCHRIFTUNG FEHLT NICHT, sie ist in den Wert gewandert.
    -- Eine Liste, die nichts liest, sondern etwas ANLEGT, beschreibt
    -- sich ohnehin besser durch das, was sie tun wird, als durch ein
    -- Wort daneben.
    --
    -- LINKS_BREITE UND NICHT LINKS_INHALT (0.59.1). LINKS_INHALT ist
    -- die Breite INNERHALB eines Rollfachs, also um Balken und Spalt
    -- schmaler -- diese Liste sitzt aber direkt im linksFach und hat
    -- keinen Balken neben sich. Sie war damit 180 statt 200 breit und
    -- endete 20 Einheiten vor den Knoepfen darunter.
    -- KatalogMenue seit 0.168.29: nach Gruppen, in Untermenüs.
    local katalogHalter = F.Liste(linksFach, nil, D.KatalogMenue,
        function() return "Anlegen: aus Katalog" end,
        function(wert) AusKatalog(wert) end,
        LINKS_BREITE)
    Setzen(katalogHalter, 0, 0)

    -- GANZ UNTEN UND UEBER DIE VOLLE BREITE.
    Setzen(F.Knopf(linksFach, "Entfernen", function()
        if not (V and gewaehlt) then return end
        -- Den Nachbarn wählen, nicht nichts: wer drei Indikatoren
        -- hintereinander wegwirft, soll nicht dreimal in die Liste
        -- greifen müssen.
        local _, index = V.Finden(vorlagenart, gewaehlt)
        V.Entfernen(vorlagenart, gewaehlt)
        gewaehlt = nil
        local liste = Liste()
        if index and #liste > 0 then
            local nachbar = liste[math.min(index, #liste)]
            gewaehlt = nachbar and nachbar.kennung or nil
        end
        Auffrischen()
    end, LINKS_BREITE), 0, 2)

    -- "EBENE +" UND "EBENE -" STATT "HOCH" UND "RUNTER" (0.59.0).
    -- Gemeldet vom Nutzer, und die Woerter sind genauer: die Knoepfe
    -- verschieben den Eintrag in der Liste, und seit 0.56.0 IST die
    -- Liste die Schichtung -- oben liegt vorn. "Hoch" sagte, wohin
    -- der Eintrag rutscht, "Ebene +" sagt, was dabei geschieht.
    --
    -- PLUS SCHIEBT NACH OBEN, also mit -1 in der Liste: hoehere Ebene
    -- heisst weiter vorn heisst weiter oben. Wer das vertauscht,
    -- bekommt zwei Knoepfe, die das Gegenteil ihrer Beschriftung tun.
    local EBENE_BREITE = math.floor((LINKS_BREITE - 4) / 2)

    Setzen(F.Knopf(linksFach, "Ebene +", function()
        if not (V and gewaehlt) then return end
        V.Verschieben(vorlagenart, gewaehlt, -1)
        Auffrischen()
    end, EBENE_BREITE), 0, 1)

    Setzen(F.Knopf(linksFach, "Ebene -", function()
        if not (V and gewaehlt) then return end
        V.Verschieben(vorlagenart, gewaehlt, 1)
        Auffrischen()
    end, EBENE_BREITE), EBENE_BREITE + 4, 1)

    -- DIE LISTE ROLLT, und sie nimmt den Platz zwischen Oberkante und
    -- der obersten Knopfreihe -- ZULETZT gebaut, weil sie sich an
    -- katalogHalter hängt und der erst jetzt steht.
    --
    -- Damit ist "keine Seitenblaetterung" erledigt (offene Schuld seit
    -- 0.5.0, in 0.21.0 auf elf Zeilen entschaerft): es gibt keinen
    -- Deckel mehr und kein "... n weitere".
    -------------------------------------------------
    -- DER KOPF DER LISTE (0.104.2). Gemeldet: "die Tabelle mit den
    -- geladenen Indikatoren braucht einen kleinen Header, aus dem
    -- hervorgeht, dass der viereckige Button zum Verstecken ist."
    -- Zwei leise Wörter über den Spalten: links "Name", rechts --
    -- bündig über dem Kästchen -- "Verstecken". Das Kästchen selbst
    -- sagt es unter der Maus noch einmal genauer (siehe ZeileHolen).
    -------------------------------------------------
    do
        local kopf = F.roh.Ohne("Frame", linksFach)
        P.Punkt(kopf, "TOPLEFT", linksFach, "TOPLEFT", 0, 0)
        P.Groesse(kopf, LINKS_INHALT, D.Tafel.LISTENKOPF)
        local links = F.roh.Text(kopf, "GameFontDisableSmall")
        links:SetPoint("LEFT", kopf, "LEFT", 6, 0)
        links:SetText("Name")
        local rechts = F.roh.Text(kopf, "GameFontDisableSmall")
        rechts:SetPoint("RIGHT", kopf, "RIGHT", -3, 0)
        rechts:SetText("Verstecken")
        local rf = St.FARBE.rand
        local linie = kopf:CreateTexture(nil, "ARTWORK")
        linie:SetPoint("BOTTOMLEFT", kopf, "BOTTOMLEFT", 0, 0)
        linie:SetPoint("BOTTOMRIGHT", kopf, "BOTTOMRIGHT", 0, 0)
        linie:SetHeight(1)
        linie:SetColorTexture(rf[1], rf[2], rf[3], 1)
        St.BeiWechsel(function()
            linie:SetColorTexture(rf[1], rf[2], rf[3], 1)
        end)
        D.Tafel.listenkopf, D.Tafel.listenkopfRechts = kopf, rechts
    end

    listeFach, listeHalter = F.Rollfach(linksFach, nil, LINKS_BREITE)
    P.Punkt(listeHalter, "TOPLEFT", linksFach, "TOPLEFT", 0,
        -(D.Tafel.LISTENKOPF + 2))
    P.Punkt(listeHalter, "BOTTOMRIGHT", katalogHalter, "TOPRIGHT", 0, LUFT)
end

-------------------------------------------------
-- Aufbau: die rechte Spalte
-------------------------------------------------
-- Die Fragen, nach denen Umlegen entscheidet.
local function IstGewaehlt() return Eintrag() ~= nil end
local function NichtsGewaehlt() return Eintrag() == nil end

local function IstArt(wunsch)
    return function()
        local e = Eintrag()
        return e ~= nil and e.art == wunsch
    end
end

-- EINE DER VIER ALTEN ARTEN. Jede Reihe, die es bis 0.19.0 gab, fragt
-- das jetzt statt IstGewaehlt -- sonst stünden bei einem
-- Aurenindikator die alten Bedienelemente UND die neuen da, und die
-- rechte Spalte wäre sofort über ihren 372 Einheiten. Für die vier
-- alten Arten ist die Antwort dieselbe wie bei IstGewaehlt, und darum
-- bleiben ihre gemessenen Höhen gleich.
-- GEFRAGT WIRD I.NurVorschau UND NICHT EIN ARTNAME. Bis 0.42.0 stand
-- hier `e.art ~= "auren"` -- dieselbe Abschrift ein zweites Mal, neben
-- der in Rahmen/Indikator.QuelleTraegt. Mit der sechsten Art wären
-- beide zu ändern gewesen, und genau so eine wird vergessen. Das
-- Kriterium ist ohnehin dasselbe: eine Art, die am Knopf ein Modul
-- baut, trägt keinen Text, keine Schriftwahl und keine Ausrichtung.
local function IstAlteArt()
    local e = Eintrag()
    if e == nil then return false end
    local I = S.rahmen and S.rahmen.indikator
    if type(I) == "table" and type(I.NurVorschau) == "function" then
        return not I.NurVorschau(e.art)
    end
    return e.art ~= "auren"
end

local IstAuren = IstArt("auren")
local IstFaehigkeiten = IstArt("faehigkeiten")
local IstHeilvorschau = IstArt("heilvorschau")
local IstRessourcen = IstArt("ressourcen")
local IstPunkte = IstArt("punkte")
-- DIE ZWEI RESSOURCENARTEN ZUSAMMEN (0.53.0). Sie teilen alles, was
-- die Lage angeht -- Punkt, Ebene, Versatz, Breite und Höhe --, und
-- unterscheiden sich nur darin, dass die Punkte einen Abstand haben.
-- Von Hand und nicht mit Oder(): das steht erst weiter unten, und
-- ein Prädikat, das seinen Verknuepfer sucht, wäre die Art Fehler,
-- die man erst im Spiel sieht.
local function IstRessourcenart()
    return IstRessourcen() or IstPunkte()
end
local IstLebensbalken = IstArt("lebensbalken")
-- DIE FLAECHE, seit 0.63.0. Sie ist eine der vier ALTEN Arten und
-- trägt darum alles, was IstAlteArt zeigt -- dazu sechs Felder, die
-- nur sie liest (Eckradius, Rand, Schatten; siehe Kern/Vorlage).
-- Eine eigene Frage und nicht IstAlteArt: ein Text mit einem
-- Randdickenregler wäre ein Regler, der nichts tut.
local IstKasten = IstArt("kasten")

-- EIN SYMBOL IST QUADRATISCH, seit 0.48.0 auch in der Oberfläche.
-- Gefragt wird nach der ART und nicht nach der Quelle: ein
-- Klassensymbol, ein Dispelbild und ein Portrait sind alle dasselbe
-- Bild in einem Quadrat. Siehe GroessenRegler.
local IstSymbol = IstArt("symbol")

-- NIMMT DIESER EINTRAG DIE KLASSEN- ODER DIE REAKTIONSFARBE AN?
-- (0.49.1)
--
-- GEFRAGT WIRD DAS MODELL, nicht die Art. Rahmen/Indikator weiß es,
-- weil die Weiche dort steht: I.Fuellen reicht einen Eintrag mit
-- angemeldeter Quelle sofort an sein Modul weiter und steigt davor
-- aus -- der Block mit klassenfarbe und reaktionsfarbe kommt danach.
-- Beim Portrait standen die beiden Haken darum da, ohne etwas zu tun
-- (gemeldet mit Bildschirmfoto). Hier ein zweites Mal "ausser
-- portrait" hinzuschreiben wäre genau die zweite Liste, die beim
-- nächsten Umbau stehenbleibt (Regel 8).
--
-- Ohne die Auskunft -- ein Client, der Rahmen/Indikator nicht geladen
-- hat -- gilt die alte Antwort: dann steht der Haken da wie bisher.
-- Eine Oberfläche, die bei fehlender Auskunft Bedienelemente
-- WEGLAESST, wäre der unangenehmere der beiden Fälle.
local function NimmtEinheitenfarbe()
    local e = Eintrag()
    if e == nil then return false end
    local I = S.rahmen and S.rahmen.indikator
    if type(I) ~= "table"
        or type(I.NimmtEinheitenfarbe) ~= "function" then
        return true
    end
    return I.NimmtEinheitenfarbe(e.art, e.quelle) and true or false
end

-- UND NIMMT ER SIE ALS BALKENFARBE AN? (0.55.0)
--
-- EINE ZWEITE FRAGE UND NICHT DIESELBE. NimmtEinheitenfarbe fragt, ob
-- I.Fuellen seinen eigenen Farbblock überhaupt erreicht -- für eine
-- Art, die am Knopf ein Modul baut, tut es das nie (I.NurVorschau),
-- und I.NimmtEinheitenfarbe antwortet dort darum false. Richtig für
-- Auren, Heilvorschau und Portrait; für die drei Balkenarten seit
-- 0.55.0 nicht mehr: sie holen die beiden Felder SELBST, über die
-- eine Weiche I.BalkenFarbe in Rahmen/Indikator.lua (Klasse zuerst,
-- Reaktion als Rückfall). Bei ihnen tut der Haken also sehr wohl
-- etwas.
--
-- UND GENAU DAS WAR DER FEHLERBERICHT "bei den Gruppenzielen
-- funktioniert die Klassenfarbe nicht". Das war keiner: ein
-- Gruppenziel ist meistens ein NPC, und ein NPC hat keine Klasse.
-- Gefehlt hat die Reaktionsfarbe -- und im Designer die Möglichkeit,
-- sie überhaupt anzuhaken.
--
-- GEFRAGT WIRD RAHMEN/INDIKATOR, nicht hier aufgezählt. Beim Umbau
-- stand die Antwort kurz zweimal im Baum: hier eine Liste der drei
-- Balkenprädikate, dort I.NimmtEinheitenfarbe mit der falschen
-- Auskunft. Zwei Wahrheiten über dieselbe Frage laufen beim nächsten
-- Modul auseinander (Regel 8 und 11) -- also ist die Liste nach
-- Rahmen/Indikator gewandert (I.NimmtBalkenfarbe, eine Tabelle
-- BALKENFARBE), und diese Datei fragt wieder genau eine Stelle. Wer
-- eine fünfte Balkenart baut, trägt sie DORT ein und nicht hier.
local function NimmtBalkenfarbe()
    local e = Eintrag()
    if e == nil then return false end
    local I = S.rahmen and S.rahmen.indikator
    if type(I) ~= "table"
        or type(I.NimmtBalkenfarbe) ~= "function" then
        return false
    end
    return I.NimmtBalkenfarbe(e.art) and true or false
end

-- IST DAS EIN PORTRAIT? Gefragt wird nach der QUELLE, nicht nach der
-- Art: das Portrait ist eine Quelle der Art "symbol" (zwei davon).
-- Die Liste der Quellennamen kommt aus dem Modul und steht hier NICHT
-- ein zweites Mal -- mit einer dritten Quelle wären sonst beide zu
-- ändern, und genau so eine wird vergessen (Regel 8). Gefragt wird
-- zur LAUFZEIT: welche Datei zuerst lädt, soll hier nichts
-- entscheiden.
local function PortraitQuellen()
    local P = S.module and S.module.portrait or nil
    if type(P) ~= "table" or type(P.ORDNUNG) ~= "table" then return nil end
    return P.ORDNUNG
end

local function IstPortrait()
    local e = Eintrag()
    if e == nil or e.art ~= "symbol" then return false end
    local liste = PortraitQuellen()
    if not liste then return false end
    for _, name in ipairs(liste) do
        if e.quelle == name then return true end
    end
    return false
end

-- DAS 3D-PORTRAIT (0.156.0). Es ist bewusst KEIN "Portrait" im Sinn
-- von IstPortrait: Form, Rundung und Zoom gelten für ein Modell nicht.
-- Die zwei Grau-Haken aber schon -- dafür diese eigene Frage. Am Modul
-- statt als "local": die Datei steht an Luas Grenze von 200 lokalen
-- Namen je Hauptblock.
function D.IstPortrait3D()
    local e = Eintrag()
    if e == nil or e.art ~= "symbol" then return false end
    local P3 = S.module and S.module.portrait3d or nil
    return type(P3) == "table" and e.quelle == P3.QUELLE
end

-- Wer die zwei Grau-Haken zeigt: beide Portraitarten.
function D.MitGrau()
    return IstPortrait() or D.IstPortrait3D()
end

-- NUR DAS EINHEITENBILD. Der Zoomregler gilt für das Klassensymbol
-- nicht (Begründung in Module/Portrait.ZoomSetzen), und ein Regler,
-- der nichts tut, ist schlimmer als keiner.
local function IstPortraitBild()
    local e = Eintrag()
    if e == nil or e.art ~= "symbol" then return false end
    local P = S.module and S.module.portrait or nil
    if type(P) ~= "table" then return false end
    return e.quelle == P.EINHEIT
end

-- Eine Reihe der Aurenlaschen. Sie gilt, wenn ein Aurenindikator
-- gewählt ist, DIESE Lasche offen ist und -- falls Quellen genannt
-- sind -- der Eintrag eine davon hat. Die Quellenbedingung ist der
-- Grund, warum die Zauberkennungen nur dort stehen, wo sie erlaubt
-- sind (siehe Module/Auren.lua, Kopfkommentar).
local function AurenReihe(wunsch, ...)
    local quellen = {...}
    return function()
        local e = Eintrag()
        if e == nil or e.art ~= "auren" then return false end
        if lasche ~= wunsch then return false end
        if #quellen == 0 then return true end
        for i = 1, #quellen do
            if e.quelle == quellen[i] then return true end
        end
        return false
    end
end

-- Zwei Fragen, eine Antwort. Gebraucht für die Reihen, die BEIDE
-- Welten teilen: "Wo" bedeutet bei einem Aurenbehälter dasselbe wie
-- bei einem Text, und zwei Reglerpaare für dieselben Felder wären
-- zwei Stände derselben Sache.
local function Oder(a, b)
    return function()
        return (a() or b()) and true or false
    end
end

-- a gilt, b nicht. Das Gegenstueck zu Oder und aus demselben Grund
-- da: zwei Reihen bieten DASSELBE Feld verschieden an -- "Breite" und
-- "Höhe" für alles, was zwei Achsen hat, "Größe" für das Quadrat.
-- Ohne diese Weiche stünden bei einem Symbol alle drei Regler.
-- Beide müssen gelten. Das dritte Stück neben Oder und Ohne, und
-- aus demselben Grund da: eine Reihe hängt an zwei Fragen, und zwei
-- ineinandergeschachtelte Funktionen an der Aufrufstelle liessen sich
-- nicht benennen.
local function Und(a, b)
    return function()
        return (a() and b()) and true or false
    end
end

local function Ohne(a, b)
    return function()
        return (a() and not b()) and true or false
    end
end

-- Zwei Arten tragen gar keinen Inhalt: Fläche und Rahmen zeigen nur
-- Farbe. Für sie ist "wert" bedeutungslos -- siehe I.Stellen.
-- NUR WO DER TEXT GELESEN WIRD, seit 0.168.3: Rahmen/Indikator nimmt
-- "wert" allein bei den Quellen "fest" und "klasse". Bei Name, Leben
-- und allen anderen stand das Feld da und tat nichts.
local function TraegtText()
    local e = Eintrag()
    return e ~= nil and e.art == "text"
        and (e.quelle == "fest" or e.quelle == "klasse")
end

-- einträge (freiwillig) ersetzt die Werteliste aus V.FELDER. Genau
-- EINE Aufrufstelle braucht das: die Quelle, deren Liste nach der Art
-- gefiltert wird. Ein eigener Baustein dafür wäre dieselben zehn
-- Zeilen ein zweites Mal.
local function Auswahl(eltern, beschriftung, name, namen, breite, eintraege)
    local feld = Beschreibung(name)
    if not feld then
        fehlende[#fehlende + 1] = name
        return nil
    end
    local ersatz = feld.werte and feld.werte[1] or nil
    local halter = F.Liste(eltern, beschriftung,
        eintraege or WerteListe(name, namen),
        function() return Lesen(name, ersatz) end,
        function(wert) Schreiben(name, wert) end,
        breite)
    -- D.Vg entsteht weiter unten; gerufen wird Auswahl erst beim Bau.
    return D.Vg.Anbringen(halter, name)
end

-- Ein SCHIEBEREGLER für ein Zahlenfeld. Die Grenzen kommen aus
-- V.FELDER (min/max) und werden hier NICHT abgeschrieben: sie sind
-- dieselben, gegen die V.Setzen prüft und auf die ZugEnde klemmt, und
-- zweimal dastehen heißt auseinanderlaufen.
--
-- DIE SCHRITTWEITE IST 1, UND ZWAR GEMESSEN UND NICHT AUS BEQUEMLICHKEIT.
--
-- F.Regler rechnet daraus die STUFENZAHL für
-- MinimalSliderWithSteppersMixin:Init -- das vierte Argument ist die
-- Zahl der Stufen, nicht die Schrittweite (die Falle, an der schon
-- einmal ein 0.2 als "Dauer in Sekunden" gelandet wäre). Bei -600 bis
-- 600 sind das 1200 Stufen, und das ist viel. Eine gröbere
-- Schrittweite wäre aber FALSCH, nicht nur gröber:
--
--   * Der Versatz kommt nicht nur vom Regler. Das ZIEHEN auf der
--     Vorschau schreibt über V.Setzen eine GANZE Zahl (ZugEnde rundet
--     mit math.floor(... + 0.5)), und zwar jede -- auch 37. Bei
--     Schrittweite 2 zeigte der Regler danach 38, während in der
--     Vorlage 37 steht: der Regler rundet beim Anzeigen (Runden() in
--     F.Regler klemmt und rastet). Die Anzeige löge um eine Einheit.
--   * Und beim nächsten Anfassen würde sie die Lüge wahr machen: der
--     erste Schritt schreibt den gerasteten Wert zurück, der gezogene
--     Platz wäre weg. "Die Regler schreiben dieselben Werte wie die
--     Zahlenfelder vorher" gilt damit nicht mehr.
--   * Die 1200 Stufen kosten dabei nichts, was man vermisst: fein
--     platziert wird mit der MAUS AUF DER VORSCHAU, und die Stepper
--     des Reglers gehen um genau eine Einheit -- das ist ihre
--     Aufgabe, nachjustieren. Nur das Ziehen AM REGLER ist grob, und
--     dafür gibt es die Vorschau.
--
-- Pruefung/designer_dry.lua hält beides fest: die Stufenzahl, die bei
-- Init ankommt, und dass ein ungerader Wert aus dem Ziehen unverändert
-- in der Vorlage steht.
-- danach: wie bei HakenFeld, für die Dispelprobe. Sie ist kein
-- Indikator und wird darum nicht vom Vorlagensystem mitgezogen.
-- WAS BEI 0 WIRKLICH GILT (0.62.0).
--
-- Verlangt: "ich moechte links immer die Werte sehen die im Template
-- zur Anwendung kommen". Gemeldet war es als "einige Slider
-- korrelieren nicht mit den Einstellungen im Template" -- der
-- Gesundheitstext stand im Spiel in Schriftgroesse 10 da, und der
-- Regler zeigte 0.
--
-- ER ZEIGTE NICHT FALSCH: bei vier Feldern heisst 0 "nimm die
-- Vorgabe" -- die Schriftgroesse kommt dann aus dem Schriftobjekt,
-- Breite und Hoehe aus dem Text selbst. Die 0 war die Wahrheit ueber
-- die DATENBANK und sagte nichts ueber den SCHIRM.
--
-- GEMESSEN UND NICHT NACHGERECHNET: der gewaehlte Indikator steht in
-- der Vorschau als echter FontString. Ihn zu fragen ist billiger als
-- die Rechnung aus Rahmen/Indikator hier noch einmal hinzuschreiben,
-- und vor allem bleibt es richtig, wenn sich die Rechnung dort
-- aendert -- eine zweite Wahrheit waere genau das nicht.
--
-- GetFont gibt Datei, HOEHE und Flaggen zurueck; die Hoehe ist die
-- eigene, wenn eine gesetzt wurde, sonst die des Schriftobjekts.
local function GewaehltesTeil()
    if not gewaehlt then return nil end
    for nr = 1, #teile do
        local g = griffe[nr]
        if g and g.kennung == gewaehlt then return teile[nr] end
    end
    return nil
end
D.GewaehltesTeil = GewaehltesTeil

local MESSUNG = {
    schriftGroesse = function(r)
        return W.Zahl(select(2, W.Ruf(r.GetFont, r)))
    end,
    breite = function(r) return W.Zahl(W.Ruf(r.GetWidth, r)) end,
    hoehe = function(r) return W.Zahl(W.Ruf(r.GetHeight, r)) end,
}

local function Wirksam(name)
    local messen = MESSUNG[name]
    if not messen then return nil end
    local teil = GewaehltesTeil()
    local r = teil and teil.region
    if type(r) ~= "table" then return nil end
    local w = messen(r)
    -- NUR EINE LESBARE, ENDLICHE ZAHL: ein Geheimwert oder ein nil
    -- aus einem noch nicht gelegten Teil darf nicht als Wert in den
    -- Regler wandern.
    if type(w) ~= "number" or w ~= w or w <= 0 then return nil end
    return math.floor(w + 0.5)
end
D.Wirksam = Wirksam

local function ZahlRegler(eltern, beschriftung, name, breite, ersatz, danach)
    local feld = Beschreibung(name)
    if not feld then
        fehlende[#fehlende + 1] = name
        return nil
    end
    local min = Zahl(feld.min, 0)
    local max = Zahl(feld.max, 100)

    -- Der GESPEICHERTE Wert -- die Wahrheit der Datenbank.
    local function Gespeichert()
        return Zahl(Lesen(name, ersatz or 0), min)
    end

    -- Was der Regler ZEIGT. Bei 0 und nur dort tritt die Messung an
    -- die Stelle der Null; alles andere ist der gespeicherte Wert.
    local function Jetzt()
        local w = Gespeichert()
        if w == 0 and MESSUNG[name] then
            local gemessen = Wirksam(name)
            if gemessen and gemessen >= min and gemessen <= max then
                return gemessen
            end
        end
        return w
    end

    -- UND DIE BESCHRIFTUNG SAGT, WELCHE VON BEIDEN ZAHLEN DASTEHT.
    -- Ohne das waere nicht zu sehen, ob "10" fest eingestellt oder
    -- gerade nur das ist, was die Schrift mitbringt -- und der Weg
    -- zurueck zur Vorgabe (eine 0 tippen) waere nicht zu erraten.
    local function Marke()
        local text = beschriftung
        if type(text) == "function" then text = text() end
        text = type(text) == "string" and text or ""
        if MESSUNG[name] and Gespeichert() == 0 then
            return text .. " |cff808080(Vorgabe)|r"
        end
        return text
    end

    local halter = F.Regler(eltern, Marke, min, max, SCHRITT, Jetzt,
        function(wert)
            Schreiben(name, wert)
            if type(danach) == "function" then danach() end
        end,
        breite)
    -- F.Regler bekommt hier eine FUNKTION als Beschriftung (sie hängt
    -- "(Vorgabe)" an) und kann F.Info darum keinen Schlüssel reichen.
    -- Der Schlüssel ist die blanke Beschriftung.
    if type(beschriftung) == "string" then F.Info(halter, beschriftung) end
    return D.Vg.Anbringen(halter, name, danach)
end

-- EIN REGLER FUER BEIDE ACHSEN (0.48.0). Ein Symbol ist quadratisch
-- -- eine Portraittextur, ein Klassensymbol, ein Dispelbild -- und
-- zwei Regler können dort nur verzerren. Gemeldet mit Bildschirmfoto:
-- „für die Vergroesserung sind Breiten- und Hoehenregler nicht
-- sinnvoll, da gehört ein Vergroessern-Regler hin“.
--
-- SO MACHT ES AUCH DER EIGENE VORGÄNGER, und das ist der Beleg, nicht
-- die Vermutung: "size-square"
-- ist dort EIN Regler, dessen Rückruf {wert, wert} schreibt, und das
-- Portrait nimmt dort genau diesen (
-- ["portrait"] = {... "size-square" ...}). Sein SetDBValue zeigt
-- sizeTable[1] -- die Breite.
--
-- DIE VORLAGE BEHAELT breite UND höhe, es gibt kein neues Feld.
-- Gründe: Rahmen/Indikator rechnet weiter mit zwei Achsen (ein
-- Faehigkeitenbalken braucht sie), das Ziehen auf der Vorschau setzt
-- weiter beide, und ein Eintrag, der schon 26 x 20 steht, soll beim
-- Öffnen der Seite nicht anders aussehen als vorher. Der Regler ZEIGT
-- die Breite und zieht die Höhe nach -- wie SetDBValue des Vorbilds. Ein
-- Symbol mit altem Seitenverhaeltnis wird darum erst beim ersten
-- Schieben quadratisch; stillschweigend etwas umzuschreiben, was der
-- Nutzer eingestellt hat, wäre schlimmer.
local function GroessenRegler(eltern, breite)
    return ZahlRegler(eltern, "Größe", "breite", breite, nil,
        function()
            local b = Zahl(Lesen("breite", 0), 0)
            if Zahl(Lesen("hoehe", 0), 0) ~= b then
                Schreiben("hoehe", b)
            end
        end)
end

-- DIE VORGABE EINES FELDES, AUS V.NeuerEintrag.
--
-- Gebraucht für die Felder der fünften Art: ein Eintrag, den jemand
-- von "Text" auf "Auren" umstellt, hat sie nicht, und dann muss hier
-- dasselbe herauskommen wie in Module/Auren.lua. Geholt wird sie
-- darum dort, wo sie steht, und nicht von Hand abgeschrieben -- sonst
-- zeigt der Haken "aus", während das Modul "an" rechnet.
local feldVorgabe = nil

local function Vorgabe(name)
    if not (V and type(V.NeuerEintrag) == "function") then return nil end
    if type(feldVorgabe) ~= "table" then
        feldVorgabe = W.Ruf(V.NeuerEintrag, "vorgabe")
    end
    if type(feldVorgabe) ~= "table" then return nil end
    return feldVorgabe[name]
end

-------------------------------------------------
-- AUF VORGABE ZURUECK, JE EINSTELLUNG (0.127.0)
--
-- WAS "DIE VORGABE" EINES FELDES IST, in dieser Reihenfolge:
--
--   1. der Wert aus dem KATALOGEINTRAG, aus dem der Indikator stammt
--      -- ein Statustext faengt rot und mittig an, nicht weiss und
--      links oben. Der Katalogeintrag steht nicht im Indikator; er
--      wird ueber die Kennung gefunden (V.Hinzufuegen haengt bei
--      Doppelten nur eine Zahl an) und muss in Art und Quelle
--      uebereinstimmen, sonst gilt er nicht.
--   2. sonst der Wert aus V.NeuerEintrag.
--   3. sonst gibt es keine -- dann gibt es auch keinen Punkt.
--
-- ART UND QUELLE sind ausgenommen: sie sagen, WAS der Indikator ist,
-- und nicht, wie er aussieht. HAKEN ebenfalls (0.128.1): sie haben
-- nur zwei Zustaende.
-------------------------------------------------
D.Vg = {knoepfe = {}, OHNE = {art = true, quelle = true, kennung = true}}

function D.Vg.Katalog(e)
    if type(e) ~= "table" or type(e.kennung) ~= "string" then return nil end
    local stamm = e.kennung:gsub("%d+$", "")
    for _, k in ipairs(KATALOG) do
        local v = k.vorgabe
        if type(v) == "table" and (v.kennung == e.kennung or v.kennung == stamm)
            and v.art == e.art
            and (v.quelle or "fest") == (e.quelle or "fest") then
            return v
        end
    end
    return nil
end

function D.Vg.Von(name)
    if type(name) ~= "string" or D.Vg.OHNE[name] then return nil end
    local e = Eintrag()
    if not e then return nil end
    local k = D.Vg.Katalog(e)
    if k and k[name] ~= nil then return k[name] end
    return Vorgabe(name)
end

function D.Vg.Gleich(a, b)
    if type(a) == "table" and type(b) == "table" then
        for i = 1, 4 do
            local x = Zahl(a[i], 1)
            local y = Zahl(b[i], 1)
            if math.abs(x - y) > 0.004 then return false end
        end
        return true
    end
    return a == b
end

function D.Vg.Geaendert(name)
    local e = Eintrag()
    if not e or e[name] == nil then return false end
    local v = D.Vg.Von(name)
    if v == nil then return false end
    return not D.Vg.Gleich(e[name], v)
end

function D.Vg.Zurueck(name, danach)
    local v = D.Vg.Von(name)
    if v == nil then return false end
    -- Keine Kopie noetig: V.Setzen kopiert eine Farbe selbst.
    local ok = Schreiben(name, v)
    if type(danach) == "function" then danach() end
    -- Der Baustein selbst zeigt noch den alten Wert, und ein Feld kann
    -- entscheiden, welche Reihen es ueberhaupt gibt.
    F.Alles(rechtsFach)
    Umlegen()
    return ok
end

function D.Vg.Anbringen(halter, name, danach)
    if type(halter) ~= "table" or D.Vg.OHNE[name] then return halter end
    local k = F.Geaendert(halter,
        function() return D.Vg.Geaendert(name) end,
        function() D.Vg.Zurueck(name, danach) end)
    if k then
        k.sanaFeld = name
        D.Vg.knoepfe[#D.Vg.knoepfe + 1] = k
    end
    return halter
end

-- Fuer den Trockenlauf: der Weg, den jedes Bedienelement schreibt.
D.Vg.Schreiben = function(name, wert) return Schreiben(name, wert) end

function D.Vg.Marken()
    local n = 0
    for _, k in ipairs(D.Vg.knoepfe) do
        if k.Stellen() then n = n + 1 end
    end
    return n
end

-- EIN HAKEN auf einem Wahrheitsfeld. F.Haken gibt seinem Rückruf
-- immer einen Wahrheitswert (Fenster.lua), Regel 9 hält also an einer
-- Stelle -- hier wird sie nicht wiederholt.
-- danach: läuft NACH dem Schreiben. Dafür da, dass eine laufende
-- Dispelprobe der Änderung folgt -- sie ist kein Indikator, also
-- frischt sie das Vorlagensystem nicht mit auf. Ein zweites
-- HakenFeld daneben wäre dieselbe Funktion ein zweites Mal.
-- Ein Farbwaehler zu einem Feld. Dasselbe Muster wie HakenFeld
-- daneben, und aus demselben Grund: dieselben acht Zeilen standen
-- schon zweimal abgeschrieben da (Farbe, Randfarbe), und der
-- Faehigkeitenbalken braucht vier weitere. Der Rückfall kommt aus
-- V.NeuerEintrag und nicht aus einem festen Weiß -- "farbeKanal"
-- fängt grün an, und ein Wähler, der Weiß zeigt, bis man ihn
-- anfasst, luegt über den Zustand.
local function FarbFeld(eltern, beschriftung, name, breite)
    local feld = Beschreibung(name)
    if not feld then
        fehlende[#fehlende + 1] = name
        return nil
    end
    return D.Vg.Anbringen(F.Farbe(eltern, beschriftung,
        function()
            local f = Lesen(name, nil)
            if type(f) ~= "table" then f = Vorgabe(name) end
            if type(f) ~= "table" then return 1, 1, 1, 1 end
            return Zahl(f[1], 1), Zahl(f[2], 1), Zahl(f[3], 1), Zahl(f[4], 1)
        end,
        function(r, g, b, a) Schreiben(name, {r, g, b, a}) end,
        breite), name)
end

local function HakenFeld(eltern, beschriftung, name, breite, danach)
    local feld = Beschreibung(name)
    if not feld then
        fehlende[#fehlende + 1] = name
        return nil
    end
    -- KEIN PFEIL "auf Vorgabe zurueck" (0.128.1). Gemeldet: "Checkboxen
    -- brauchen keinen Zurueckbutton, da sie nur zwei Zustaende kennen"
    -- -- der Klick auf den Haken IST der Weg zurueck.
    return F.Haken(eltern, beschriftung,
        function() return Lesen(name, Vorgabe(name)) == true end,
        function(an)
            Schreiben(name, an and true or false)
            if type(danach) == "function" then danach() end
        end,
        breite)
end

-------------------------------------------------
-- Die Dispelprobe, bei Bedarf geholt (0.39.0)
--
-- ZUR AUFRUFZEIT: Module/Dispelprobe.lua lädt nach dieser Datei nicht
-- unbedingt, und ein Trockenlauf lädt oft nur einen Teil der Liste.
-- Fehlt das Modul, fehlen Knopf und Legende -- nicht die Seite.
-------------------------------------------------
local function Probe()
    local p = S.module and S.module.dispelprobe
    return (type(p) == "table") and p or nil
end

local function ProbeNachziehen()
    local p = Probe()
    if p and type(p.Nachziehen) == "function" then W.Gelingt(p.Nachziehen) end
end

-------------------------------------------------
-- Ein Entfernart-Haken MIT seinem Bild (0.39.0)
--
-- WARUM DAS BILD DANEBENSTEHT: "Magie", "Fluch", "Krankheit" sagen
-- nicht, welche Silhouette und welche Farbe im Kampf erscheint --
-- sechs Haken ohne Bild waren einer der vier gemeldeten Gründe,
-- warum die Dispels unklar sind. Das Bild ist DASSELBE, das der
-- Aurenbehälter bekommt (Module/Dispelbilder.Datei) in DERSELBEN
-- Farbe (D.FarbeVon) -- keine zweite Quelle, kein Nachgezeichnetes.
--
-- IMMER IN VOLLER FARBE, auch wenn der Haken aus ist: ob die Art
-- gezeigt wird, sagt der Haken. Das Bild sagt, WIE sie aussieht --
-- eine blasse Legende beantwortete beide Fragen halb.
--
-- RECHTS in der Zeile, weil die Beschriftung links steht und
-- linksbündig ist. Als TEXTUR auf dem Halter: eine Textur nimmt
-- keine Klicks, das gedehnte Klickfeld des Hakens bleibt also ganz.
-------------------------------------------------
local LEGENDE = 16

local function EntfernHaken(eltern, beschriftung, name, art, breite)
    local halter = HakenFeld(eltern, beschriftung, name, breite,
        ProbeNachziehen)
    if type(halter) ~= "table" then return nil end
    local D = S.module and S.module.dispelbilder
    if type(D) ~= "table" or type(D.Datei) ~= "function" then return halter end
    local pfad = D.Datei(art, LEGENDE)
    if not pfad then return halter end
    local tex = W.Ruf(halter.CreateTexture, halter, nil, "OVERLAY")
    if type(tex) ~= "table" then return halter end
    if not W.Gelingt(tex.SetTexture, tex, pfad) then return halter end
    local r, g, b = 1, 1, 1
    if type(D.FarbeVon) == "function" then r, g, b = D.FarbeVon(art) end
    W.Gelingt(tex.SetVertexColor, tex, r, g, b, 1)
    P.Groesse(tex, LEGENDE, LEGENDE)
    P.Punkt(tex, "RIGHT", halter, "RIGHT", -2, 0)
    halter.sanaLegende = tex
    return halter
end

-- Die sechs Entfernarten als Paare {feld, deutscher Name}. Gebaut aus
-- Kern/Vorlage.ENTFERNARTEN und nicht abgeschrieben: dort steht, welche
-- es gibt und wie das Feld heißt, und Module/Auren.lua liest dieselbe
-- Liste. Zwei Listen liefen auseinander.
local function Entfernliste()
    local liste = {}
    local quelle = (V and type(V.ENTFERNARTEN) == "table")
        and V.ENTFERNARTEN or nil
    if not quelle then return liste end
    for i, paar in ipairs(quelle) do
        -- art dazu, seit 0.39.0: die Legende braucht den
        -- API-Schlüssel, um Grafik und Farbe zu holen. Er stand schon
        -- in V.ENTFERNARTEN -- nur weitergegeben wurde er nicht.
        liste[i] = {feld = paar.feld, art = paar.art,
                    text = Wort(ENTFERN_NAME, paar.art)}
    end
    return liste
end

D.Unter = {ziel = 0, fuer = nil,
    NAMEN = {symbol = "Zaubersymbol", flaeche = "Farbfläche",
        verlauf = "Farbverlauf", quadrat = "Quadrat",
        kreis = "Kreis", raute = "Raute", dreieck = "Dreieck",
        stern = "Stern"},
    -- Die Farbe eines NEUEN Zaubers: der Reihe nach, damit zwei
    -- nacheinander angelegte nicht gleich aussehen.
    PALETTE = {{0.30, 0.90, 0.40}, {0.25, 0.60, 1.00}, {1.00, 0.85, 0.20},
        {1.00, 0.35, 0.30}, {0.75, 0.45, 1.00}, {0.25, 0.90, 0.90},
        {1.00, 0.60, 0.20}, {1.00, 1.00, 1.00}}}
function D.Unter.Liste()
    return I.AurenUnter(Eintrag())
end
-- Wessen Einstellung die Felder zeigen: 0 = die übrigen Buffs.
-- Wechselt der Indikator, gilt wieder 0; ist die Liste kürzer
-- geworden, auch.
function D.Unter.Ziel()
    if D.Unter.fuer ~= gewaehlt then
        D.Unter.fuer, D.Unter.ziel = gewaehlt, 0
    end
    if D.Unter.ziel > #D.Unter.Liste() then D.Unter.ziel = 0 end
    return D.Unter.ziel
end
function D.Unter.Ablegen(liste)
    Schreiben("unterBuffs", I.AurenUnterText(liste))
    F.Alles(rechtsFach)
end
function D.Unter.Lesen(name)
    local u = D.Unter.Liste()[D.Unter.Ziel()]
    if u then return u[name] end
    return Lesen(name, Vorgabe(name))
end
function D.Unter.Schreiben(name, wert)
    local liste = D.Unter.Liste()
    local u = liste[D.Unter.Ziel()]
    if not u then return Schreiben(name, wert) end
    u[name] = wert
    D.Unter.Ablegen(liste)
end
function D.Unter.Dazu(name)
    if type(name) ~= "string" or name == ""
        or name:find("[;=]") then return end
    local liste = D.Unter.Liste()
    if #liste >= I.UNTER_MAX then return end
    for _, u in ipairs(liste) do if u.name == name then return end end
    local f = D.Unter.PALETTE[#liste % #D.Unter.PALETTE + 1]
    liste[#liste + 1] = {name = name, darstellung = "quadrat",
        farbe = {f[1], f[2], f[3], 1}}
    D.Unter.fuer, D.Unter.ziel = gewaehlt, #liste
    D.Unter.Ablegen(liste)
end
function D.Unter.Weg(name)
    local alt, liste = D.Unter.Liste(), {}
    for _, u in ipairs(alt) do
        if u.name ~= name then liste[#liste + 1] = u end
    end
    if #liste == #alt then return end
    D.Unter.ziel = 0
    D.Unter.Ablegen(liste)
end

function D.Unter.Werte()
    local liste = {}
    local feld = Beschreibung("darstellung")
    for i, wert in ipairs(feld and feld.werte or {}) do
        liste[i] = {wert = wert, text = Wort(D.Unter.NAMEN, wert)}
    end
    return liste
end
function D.Unter.Farbe()
    local f = D.Unter.Lesen("farbe")
    if type(f) ~= "table" then return 1, 1, 1, 1 end
    return Zahl(f[1], 1), Zahl(f[2], 1), Zahl(f[3], 1), Zahl(f[4], 1)
end
function D.Unter.Ziele()
    local liste = {{wert = 0, text = "Übrige Buffs"}}
    for i, u in ipairs(D.Unter.Liste()) do
        liste[#liste + 1] = {wert = i, text = u.name}
    end
    return liste
end
function D.Unter.Waehlen(wert)
    D.Unter.fuer = gewaehlt
    D.Unter.ziel = tonumber(wert) or 0
    F.Alles(rechtsFach)
end
-------------------------------------------------
-- DIE LANGE LISTE KURZ MACHEN (0.116.1). Gemeldet: "die Liste der
-- filterbaren Buffs ist sehr lang ... auf die eigene Klasse beschränken
-- ... ein kleines Suchfeld". Beides ist ANSICHT, nicht Vorlage: es
-- steht hier und in keinem Feld, gilt für alle drei Buff-Listen
-- (eigene Zauber, ausblenden, auch von anderen zeigen) und fängt nach
-- jedem Neuladen bei "nur meine Klasse, keine Suche" an.
--
-- Die Suche vergleicht in Kleinbuchstaben und OHNE Muster (find mit
-- plain): ein "(" oder "-" im Suchwort ist ein Zeichen, kein Befehl.
-------------------------------------------------
D.Unter.nurKlasse = true
D.Unter.suche = ""
function D.Unter.Namen(nurDauer)
    local A = S.module and S.module.auren
    local alle = A and A.BuffNamen
        and A.BuffNamen(nurDauer, D.Unter.nurKlasse) or {}
    local wort = type(D.Unter.suche) == "string"
        and D.Unter.suche:match("^%s*(.-)%s*$"):lower() or ""
    if wort == "" then return alle end
    local liste = {}
    for _, name in ipairs(alle) do
        if name:lower():find(wort, 1, true) then liste[#liste + 1] = name end
    end
    return liste
end
function D.Unter.SucheSetzen(wert)
    D.Unter.suche = type(wert) == "string" and wert or ""
    F.Alles(rechtsFach)
end
function D.Unter.KlasseSetzen(an)
    D.Unter.nurKlasse = an and true or false
    F.Alles(rechtsFach)
end
function D.Unter.SucheLesen() return D.Unter.suche end
function D.Unter.KlasseLesen() return D.Unter.nurKlasse == true end

-- Die gelernten Buffs, die noch keinen eigenen Eintrag haben.
function D.Unter.Frei()
    local drin, liste = {}, {}
    for _, u in ipairs(D.Unter.Liste()) do drin[u.name] = true end
    local nurDauer = Lesen("dauerbuffs", false) == true
    for _, name in ipairs(D.Unter.Namen(nurDauer)) do
        if not drin[name] then liste[#liste + 1] = {wert = name, text = name} end
    end
    return liste
end
function D.Unter.Belegt()
    local liste = {}
    for _, u in ipairs(D.Unter.Liste()) do
        liste[#liste + 1] = {wert = u.name, text = u.name}
    end
    return liste
end

-------------------------------------------------
-- EIGENE SCHRIFTFARBE JE KLASSE (0.168.0)
--
-- Rahmen/Indikator, I.KlassenFarben. Hier nur die Bedienung: EINE
-- Liste mit den Klassen, daneben der Farbwähler der gewählten. Eine
-- Klasse, die schon eine eigene Farbe hat, trägt ein GROSSES Farbfeld
-- in der Liste, die anderen ein kleines in der Farbe des Indikators
-- -- so sieht man den Stand, ohne eine Zeile dafür.
--
-- Die Wahl der Klasse ist ein Stand des DESIGNERS, nicht der Vorlage:
-- sie sagt nur, welche Klasse der Farbwähler gerade meint. Am Anfang
-- die eigene -- wer den Priester spielt, sieht das Problem am
-- eigenen Balken zuerst.
--
-- An D gehängt (D.Kf) und nicht lokal: die 200 Namen.
-------------------------------------------------
D.Kf = {ziel = nil}
function D.Kf.Tabelle()
    local e = Eintrag()
    return (e and I.KlassenFarben(e)) or {}
end
function D.Kf.Alle()
    local t = CLASS_SORT_ORDER
    if type(t) == "table" and #t > 0 then return t end
    -- Ohne die Liste des Clients: was RAID_CLASS_COLORS kennt, sortiert.
    local liste = {}
    for klasse in pairs(type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS or {}) do
        if type(klasse) == "string" then liste[#liste + 1] = klasse end
    end
    table.sort(liste)
    return liste
end
function D.Kf.Name(klasse)
    local t = LOCALIZED_CLASS_NAMES_MALE
    local n = type(t) == "table" and t[klasse]
    if type(n) == "string" and n ~= "" then return n end
    return klasse
end
function D.Kf.Ziel()
    local alle = D.Kf.Alle()
    for _, k in ipairs(alle) do
        if k == D.Kf.ziel then return k end
    end
    local eigene = S.kern.werte.Ruf(UnitClassBase, "player")
    if S.kern.werte.Lesbar(eigene) then
        for _, k in ipairs(alle) do
            if k == eigene then return k end
        end
    end
    return alle[1]
end
function D.Kf.Waehlen(klasse)
    D.Kf.ziel = klasse
    F.Alles(rechtsFach)
end
function D.Kf.Klassen()
    -- JEDE KLASSE TRÄGT EIN FARBFELD: ein grosses in ihrer EIGENEN
    -- Farbe, sonst ein kleines in der Farbe des Indikators -- die
    -- Liste zeigt, in welcher Farbe der Text jeder Klasse steht.
    --
    -- Und es hat einen zweiten Grund: der Klassenname kommt vom Client
    -- und steht in keiner Sprachdatei. Ein nackter Name liefe durch
    -- L.T und gälte dort als fehlende Übersetzung; mit dem Farbfeld
    -- davor trifft ihn das Muster "ein Farbfeld vor einem Namen"
    -- (Werkzeug-sprache.py) und er bleibt, wie er ist.
    local hat = D.Kf.Tabelle()
    local e = Eintrag()
    local g = e and e.farbe
    if type(g) ~= "table" then g = {1, 1, 1} end
    local liste = {}
    for _, k in ipairs(D.Kf.Alle()) do
        local f = hat[k]
        local kante = f and 10 or 6
        f = f or g
        liste[#liste + 1] = {wert = k, text = string.format(
            "|T%s:%d:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t %s",
            S.kern.aussehen.WEISS, kante, kante,
            math.floor(Zahl(f[1], 1) * 255 + 0.5),
            math.floor(Zahl(f[2], 1) * 255 + 0.5),
            math.floor(Zahl(f[3], 1) * 255 + 0.5), D.Kf.Name(k))}
    end
    return liste
end
function D.Kf.Hat()
    local k = D.Kf.Ziel()
    return k ~= nil and D.Kf.Tabelle()[k] ~= nil
end
-- Ohne eigene Farbe zeigt der Wähler die Farbe des Indikators: von
-- ihr aus wird man die eigene wählen.
function D.Kf.Farbe()
    local f = D.Kf.Tabelle()[D.Kf.Ziel() or ""]
    if f then return f[1], f[2], f[3], 1 end
    local e = Eintrag()
    local g = e and e.farbe
    if type(g) ~= "table" then return 1, 1, 1, 1 end
    return Zahl(g[1], 1), Zahl(g[2], 1), Zahl(g[3], 1), 1
end
function D.Kf.Schreiben(tabelle)
    local ok = Schreiben("klassenFarben", I.KlassenFarbenText(tabelle))
    -- Die Liste trägt die Farbfelder und der Knopf hängt am Stand.
    F.Alles(rechtsFach)
    return ok
end
function D.Kf.Setzen(r, g, b)
    local k = D.Kf.Ziel()
    if not k then return false end
    local t = D.Kf.Tabelle()
    t[k] = {Zahl(r, 1), Zahl(g, 1), Zahl(b, 1)}
    return D.Kf.Schreiben(t)
end
function D.Kf.Weg()
    local k = D.Kf.Ziel()
    if not k then return false end
    local t = D.Kf.Tabelle()
    if not t[k] then return false end
    t[k] = nil
    return D.Kf.Schreiben(t)
end

-------------------------------------------------
-- DER ABLAUF (0.167.0)
--
-- Gemeldet mit Bild: unter "Einstellen für" stand nur "Übrige Buffs"
-- -- das Hinzufügen lag zwei Zeilen tiefer in einer zweiten Liste.
-- Verlangt: "das sollten wir überarbeiten und eine Art Workflow
-- abbilden, der das Ganze nachvollziehbar macht".
--
-- EINE LISTE STATT ZWEI: oben "Übrige Buffs", dann die eingerichteten
-- Zauber, dann alle, die noch frei sind. Ein freier wird beim Wählen
-- aufgenommen UND ist das Ziel (D.Unter.Dazu tat das schon). Die Werte
-- sagen, was gemeint ist: eine ZAHL ist ein Ziel (0 = die übrigen),
-- ein TEXT ist ein Name zum Aufnehmen.
--
-- Entfernt wird der GEWÄHLTE, mit einem Knopf neben seinem Namen --
-- keine zweite Liste, die fragt "welchen?".
-------------------------------------------------
function D.Unter.Auswahl()
    local liste = {{wert = 0, text = "Übrige Buffs"}}
    local eigene = D.Unter.Liste()
    if #eigene > 0 then
        liste[#liste + 1] = {kopf = "Eingerichtet"}
        for i, u in ipairs(eigene) do
            liste[#liste + 1] = {wert = i, text = u.name}
        end
    end
    -- Voll ist voll: dann stünden hier Einträge, die nichts tun.
    if #eigene < I.UNTER_MAX then
        local frei = D.Unter.Frei()
        if #frei > 0 then
            liste[#liste + 1] = {kopf = "Neu einrichten"}
            for _, e in ipairs(frei) do liste[#liste + 1] = e end
        end
    end
    return liste
end
function D.Unter.Nehmen(wert)
    if type(wert) == "string" then return D.Unter.Dazu(wert) end
    D.Unter.Waehlen(wert)
end
function D.Unter.Gewaehlt()
    return D.Unter.Liste()[D.Unter.Ziel()]
end
function D.Unter.ZielWeg()
    local u = D.Unter.Gewaehlt()
    if u then D.Unter.Weg(u.name) end
end
-- "2  Aussehen für: Mal der Wildnis". DEUTSCH ZUSAMMENGESETZT, wie
-- jeder Text hier: übersetzt wird er beim Setzen, über ein MUSTER
-- (Werkzeug-sprache.py, "^2  Aussehen für: "). Hier schon übersetzen
-- hieße, dass der fertige Satz noch einmal durch L.T liefe und dort
-- als fehlend gälte.
function D.Unter.FuerText()
    local u = D.Unter.Gewaehlt()
    return "2  Aussehen für: " .. (u and u.name or "Übrige Buffs")
end
-- "Eingerichtet:  [Farbe] Name   [Farbe] Name". Das Farbfeld ist eine
-- Textur im Text (|T...|t mit Farbwerten 0-255), kein Schriftzeichen:
-- ein Kästchen-Zeichen fehlt in den Schriften des Clients. Der Pfad
-- kommt aus Kern/Aussehen (A.WEISS) und wird nicht abgeschrieben.
function D.Unter.StandText()
    local teile = {}
    local weiss = S.kern.aussehen.WEISS
    for _, u in ipairs(D.Unter.Liste()) do
        local f = type(u.farbe) == "table" and u.farbe or {1, 1, 1}
        teile[#teile + 1] = string.format(
            "|T%s:10:10:0:0:8:8:0:8:0:8:%d:%d:%d|t %s", weiss,
            math.floor(Zahl(f[1], 1) * 255 + 0.5),
            math.floor(Zahl(f[2], 1) * 255 + 0.5),
            math.floor(Zahl(f[3], 1) * 255 + 0.5), u.name)
    end
    if #teile == 0 then return "Noch kein Zauber eingerichtet." end
    return "Eingerichtet:  " .. table.concat(teile, "   ")
end

D.INFO_OHNE_MARKE = {
    aurenBlocken = {links = "Buff ausblenden"},
    aurenFreigeben = {links = "Ausgeblendeten Buff wieder zeigen"},
    aurenFremdDazu = {links = "Buff auch von anderen zeigen"},
    aurenFremdWeg = {links = "Buff wieder nur von mir zeigen"},
}

local function RechtsBauen()
    local ENTFERN_ARTEN = Entfernliste()
    -- Ohne Auswahl keine Eigenschaften, sondern ein Satz. Vierzehn
    -- Bedienelemente, die alle nichts tun, sind schlimmer als eine
    -- leere Spalte.
    Reihe("hinweis", {hoehe = 40, links = Hinweis(rechtsFach,
        "Links einen Indikator waehlen -- oder einen in der Vorschau"
        .. " anklicken.", RechtsInhalt), linksGilt = NichtsGewaehlt})

    -------------------------------------------------
    -- "wert" heißt bei einem Text der Text und bei einem Symbol der
    -- Pfad. Zwei Bedienelemente auf demselben Feld, und nie beide zu
    -- sehen: F.Feld kann seine Beschriftung nicht wechseln, und ein
    -- Pfad will mit Vorschau eingegeben werden.
    local wertFeld = F.Feld(rechtsFach, "Text",
        function() return Lesen("wert", "") end,
        function(wert) Schreiben("wert", wert) end,
        VORSCHLAEGE_TEXT, Halb)

    -- DER TEXT STEHT NEBEN DER UEBERSCHRIFT, und das ist eine
    -- Platzentscheidung, keine Laune: der Schriftgrößenregler braucht
    -- 46 Einheiten (F.Regler ist immer 46 hoch), und die passten
    -- nirgends sonst hin, ohne die 372 zu sprengen -- siehe
    -- HOEHENRECHNUNG im Dateikopf. F.Feld trägt seine Beschriftung
    -- INNEN links, die Reihe liest sich also als
    -- "Was wird gezeigt | Text [....]" -- und der feste Text IST das,
    -- was gezeigt wird. Die Überschrift ist 20 hoch, das Feld 24; die
    -- Reihe nimmt die 24.
    --
    -- SEIT 0.77.0 STEHT NEBEN DER UEBERSCHRIFT "INDIKATOR AN", und der
    -- Text ist in eine eigene Reihe gewandert. Verlangt: "die
    -- einzelnen Indikatoreinstellseiten harmonisieren, so dass die
    -- ueblichen Regler und Checkboxen durchgaengig gleich platziert
    -- werden".
    --
    -- DIE REGEL DER SPALTE, an einer Stelle gesagt: OBEN STEHT, WAS
    -- (FAST) JEDE ART HAT, in immer derselben Folge --
    --
    --     Was wird gezeigt            [x] Indikator an
    --     Art                         Inhalt
    --     Wo:  Punkt | Ebene,  Versatz X | Y,  Breite | Hoehe
    --     Aussehen:  Farbe | Klassenfarbe,  Reaktionsfarbe,
    --                Textur,  Schrift | Groesse
    --
    -- und DARUNTER, was nur eine Art oder eine Quelle hat. Umlegen
    -- schiebt zusammen, was nicht gilt -- eine Reihe, die nur manche
    -- Arten haben, verschiebt also alles unter sich. Darum steht
    -- nichts Besonderes mehr ZWISCHEN den gemeinsamen Reihen: bis
    -- 0.76.2 lagen Schrift und Textur vor "Wo", und der Haken
    -- "Indikator an" hing je nach Art an sieben verschiedenen Hoehen.
    --
    -- DER HAKEN GILT JEDER ART UND, BEI DEN AUREN, AUF JEDER LASCHE.
    -- Bis 0.76.2 stand er dort nur auf "Anzeige" -- er lag ja unter
    -- den Laschen. Jetzt liegt er darueber, und ein Haken ueber den
    -- Laschen, der beim Umschalten verschwindet, saehe aus wie ein
    -- Fehler.
    Reihe("inhalt", {hoehe = 24, links = F.Ueberschrift(rechtsFach, "Was wird gezeigt"),
        linksGilt = IstGewaehlt,
        rechts = F.Haken(rechtsFach, "Indikator an",
            function() return Lesen("an", true) and true or false end,
            function(an) Schreiben("an", an and true or false) end,
            Halb),
        rechtsGilt = IstGewaehlt})

    Reihe("art", {hoehe = 24,
        links = Auswahl(rechtsFach, "Art", "art", ART_NAME, Halb),
        linksGilt = IstGewaehlt,
        rechts = Auswahl(rechtsFach, "Inhalt", "quelle", QUELLE_NAME, Halb,
            QuellenListe()),
        rechtsGilt = IstGewaehlt})

    -------------------------------------------------
    -- DIE LASCHEN, seit 0.20.0, und NUR für die fuenfte Art.
    --
    -- Ein Aurenindikator trägt mehr Bedienelemente, als in die 372
    -- Einheiten der rechten Spalte passen: Lage, Größe, Richtung,
    -- Entfernarten, Zauberkennungen, Laufzeit, Stapel, Wischer. Ein
    -- Rollrahmen wäre der naheliegende Weg und ist der verbotene --
    -- siehe die Begründung ganz oben in dieser Datei. Also wechselt
    -- der INHALT, und die Spalte bleibt so hoch wie heute.
    --
    -- SIE STEHT DIREKT UNTER "Art | Inhalt", und das ist kein Zufall:
    -- die Laschen regieren alles, was unter ihnen steht, und die
    -- beiden Auswahlen darüber regieren die Laschen.
    --
    -- FUER DIE VIER ALTEN ARTEN IST SIE WEG, nicht leer -- Umlegen
    -- schiebt zusammen, ihre gemessenen Höhen bleiben also auf den
    -- Punkt gleich (text 358, symbol 364, kasten/rahmen 306).
    -- SEIT 0.63.0 SIND KASTEN UND RAHMEN NICHT MEHR GLEICH HOCH: die
    -- Fläche hat vier eigene Reihen dazubekommen (Eckradius, Rand,
    -- Schatten), der Rahmen nicht.
    Reihe("laschen", {hoehe = 32,
        links = F.Laschen(rechtsFach, LASCHEN,
            function() return lasche end,
            function(wert)
                if type(wert) ~= "string" then return end
                lasche = wert
                F.Alles(rechtsFach)
                Umlegen()
            end,
            RechtsInhalt),
        linksGilt = IstAuren})

    -------------------------------------------------
    -- "WO" TEILEN SICH ALLE FUENF ARTEN. Punkt, Versatz und Ebene
    -- bedeuten bei einem Aurenbehälter dasselbe wie bei einem Text --
    -- zwei Reglerpaare für dieselben Felder wären zwei Stände
    -- derselben Sache, und der eine würde beim nächsten Nachdenken
    -- vergessen. Für die Auren gilt der Block auf der Lasche
    -- "Anzeige".
    -- Der Faehigkeitenbalken teilt "Wo" mit: Punkt, Versatz und Ebene
    -- bedeuten bei ihm dasselbe.
    -- UND DIE ZWEI RESSOURCENARTEN (0.53.0), aus demselben Grund --
    -- genau dafür sind sie Indikatoren geworden.
    -- UND DER LEBENSBALKEN (0.54.0): er ist der Grund, warum es die
    -- Art überhaupt gibt -- bis 0.53.0 lag er fest auf der ganzen
    -- Fläche.
    local WoGilt = Oder(Oder(IstAlteArt, AurenReihe("anzeige")),
        Oder(Oder(IstFaehigkeiten, IstRessourcenart), IstLebensbalken))

    Reihe("wo", {hoehe = 20, links = F.Ueberschrift(rechtsFach, "Wo"),
        linksGilt = WoGilt})

    Reihe("punkt", {hoehe = 24,
        links = Auswahl(rechtsFach, "Punkt", "anker", ANKER_NAME, Halb),
        linksGilt = WoGilt,
        rechts = Auswahl(rechtsFach, "Ebene", "ebene", EBENE_NAME, Halb),
        rechtsGilt = WoGilt})

    Reihe("versatz", {hoehe = 46,
        links = ZahlRegler(rechtsFach, "Versatz waagerecht", "x", Halb),
        linksGilt = WoGilt,
        rechts = ZahlRegler(rechtsFach, "Versatz senkrecht", "y", Halb),
        rechtsGilt = WoGilt})

    -- Breite und Höhe NICHT: ein Aurenbehälter bemisst sich selbst
    -- (SetSize darauf wirft), und der Platz nimmt die Symbolgroesse.
    -- Zwei Regler, die nichts tun, sind schlimmer als keine.
    -- DER BALKEN BEKOMMT BEIDE REGLER. Bei ihm heißt Breite 0 "so
    -- breit wie der Knopf" und Höhe 0 "die Vorgabehoehe eines
    -- Balkens" -- NICHT "so hoch wie der Knopf". Die beiden Achsen
    -- bedeuten also Verschiedenes, und das steht in
    -- Rahmen/Indikator.BalkenMasse, wo es gerechnet wird.
    --
    -- EIN SYMBOL BEKOMMT STATTDESSEN EINEN REGLER (0.48.0). Die beiden
    -- Reihen schließen sich aus: Ohne(...) nimmt der Massreihe genau
    -- die Arten weg, die die Groessenreihe bekommt. Stuenden beide da,
    -- wären es drei Regler auf dasselbe Feldpaar.
    -- DIE ZWEI RESSOURCENARTEN BEKOMMEN BEIDE REGLER, und zwar mit
    -- derselben Bedeutung: I.BalkenMasse rechnet für sie dasselbe
    -- wie für den Faehigkeitenbalken.
    -- DER LEBENSBALKEN BEKOMMT BEIDE REGLER, aber mit der ANDEREN
    -- Bedeutung von 0: bei ihm heißt 0 in beiden Achsen "das Maß des
    -- Knopfes" (I.FlaechenMasse), beim Faehigkeitenbalken heißt
    -- Höhe 0 die Vorgabehöhe 14 (I.BalkenMasse). Welche gilt, sagt
    -- die Art; gerechnet wird beides in Rahmen/Indikator.
    local MasseGilt = Ohne(
        Oder(Oder(Oder(IstAlteArt, IstFaehigkeiten), IstRessourcenart),
            IstLebensbalken),
        IstSymbol)
    Reihe("masse", {hoehe = 46,
        links = ZahlRegler(rechtsFach, "Breite", "breite", Halb),
        linksGilt = MasseGilt,
        rechts = ZahlRegler(rechtsFach, "Höhe", "hoehe", Halb),
        rechtsGilt = MasseGilt})

    Reihe("groesse", {hoehe = 46,
        links = GroessenRegler(rechtsFach, Halb),
        linksGilt = IstSymbol})

    -------------------------------------------------
    -- FUER JEDE ART, DIE DARUNTER ETWAS HAT (0.77.0) -- auch die
    -- Balkenarten: ihr Klassenfarbhaken und ihre Textur hingen bis
    -- 0.76.2 ohne Ueberschrift da. Nur die Auren haben keine; ihr
    -- Aussehen steht auf den Laschen.
    Reihe("aussehen", {hoehe = 20, links = F.Ueberschrift(rechtsFach, "Aussehen"),
        -- Auch bei den Auren, auf der Lasche "Anzeige" (0.129.0): dort
        -- folgte auf "Wo" ohne Absatz, was zum Aussehen gehoert.
        linksGilt = Oder(Oder(IstAlteArt, IstLebensbalken),
            Oder(Oder(IstRessourcenart, AurenReihe("anzeige")),
                Oder(IstFaehigkeiten, IstHeilvorschau)))})

    -- Der Klassenfarbschalter hängt an einem EIGENEN Feld, nicht an
    -- der Quelle. Das war anders geplant und ist beim Zusammenführen
    -- geändert worden: über die Quelle "klasse" könnte ein
    -- Textindikator nicht gleichzeitig den Namen der Charakter zeigen und
    -- klassenfarben sein -- und genau das will ein Heiler.
    -- SENKRECHT (0.94.0), EIN FELD UND EINE REIHE für alle Arten, die
    -- es tragen -- verlangt: "die gleiche Möglichkeit bei allen
    -- Indikatoren, wo es sinnvoll sein könnte". Zwei Beschriftungen,
    -- weil es zwei Wirkungen sind: was aus MEHREREN Teilen besteht
    -- (Punkte, Auren), steht übereinander; ein BALKEN füllt von unten.
    -- Nie beide zugleich: die Prädikate schließen sich aus.
    --
    -- NICHT beim einzelnen Platz der bannbaren Debuffs: ein Symbol
    -- lässt sich nicht stapeln.
    local function IstAurenGruppe()
        local e = Eintrag()
        -- NUR IN DER LASCHE "ANZEIGE", seit 0.168.3: der Haken stand
        -- auch über "Filter" und "Zeit" -- als einzige Aurenreihe,
        -- die nicht nach der Lasche fragte.
        return e ~= nil and e.art == "auren"
            and e.quelle ~= "aurenEntfernbar" and lasche == "anzeige"
    end
    Reihe("senkrecht", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Senkrecht stapeln", "senkrecht",
            Halb),
        linksGilt = Oder(IstPunkte, IstAurenGruppe),
        rechts = HakenFeld(rechtsFach, "Senkrecht füllen", "senkrecht",
            Halb),
        rechtsGilt = Oder(Oder(IstRessourcen, IstFaehigkeiten),
            IstLebensbalken)})

    local farbe = FarbFeld(rechtsFach, "Farbe", "farbe", Halb)

    local klassenhaken = F.Haken(rechtsFach, "Klassenfarbe",
        function()
            -- Die alte Quelle "klasse" gilt weiter als angeschaltet,
            -- damit eine in 0.5.0 gelegte Vorlage nicht anders aussieht.
            return Lesen("klassenfarbe", false) == true
                or Lesen("quelle", "fest") == KLASSE
        end,
        function(an) Schreiben("klassenfarbe", an and true or false) end,
        Halb)

    -- DIE FARBE BLEIBT, DER HAKEN NICHT (0.49.1). eintrag.farbe liest
    -- auch ein Eintrag mit eigenem Modul -- Module/Zustand.lua:216,
    -- Module/Auren.lua:437, und beim Portrait färbt sie das
    -- Rueckfallbild. Die Klassenfarbe dagegen kommt bei so einem
    -- Eintrag nie an.
    --
    -- UND SEIT 0.55.0 DAZU DIE DREI BALKENARTEN. Sie gehen alle durch
    -- I.NurVorschau, NimmtEinheitenfarbe sagt für sie also false --
    -- sie lesen die zwei Felder aber über I.BalkenFarbe selbst, und
    -- ein Haken, der das Feld NICHT anbietet, das die Art liest, ist
    -- genauso falsch wie einer, der nichts tut. Siehe
    -- NimmtBalkenfarbe.
    --
    -- DIE LINKE HAELFTE DIESER REIHE BLEIBT BEI IstAlteArt: beim
    -- Lebensbalken heißt das Feld "farbe" in seinem eigenen Block
    -- "Eigene Farbe", beim Faehigkeitenbalken "Wirken" -- ein
    -- zweiter Wähler darauf wären zwei Stände derselben Sache. Bei
    -- einer Balkenart steht hier also nur der Haken rechts; eine
    -- halb belegte Reihe gibt es ohnehin schon bei jeder Art außer
    -- Text (die Reihe "ausrichtung").
    local KlassenhakenGilt = Oder(Und(IstAlteArt, NimmtEinheitenfarbe),
        NimmtBalkenfarbe)
    Reihe("farbe", {hoehe = 24,
        links = farbe, linksGilt = IstAlteArt,
        rechts = klassenhaken, rechtsGilt = KlassenhakenGilt})

    -- DIE REAKTIONSFARBE steht in einer eigenen Reihe unter den
    -- beiden, weil die drei zusammen gelesen werden: fest, Klasse,
    -- Gesinnung -- in genau der Reihenfolge, in der I.Fuellen und
    -- I.BalkenFarbe sie prüfen. Sie gilt für GENAU DIESELBEN Arten
    -- wie die Klassenfarbe (ein KlassenhakenGilt, nicht zwei): wo die
    -- Klasse greift, muss auch die Gesinnung zu haben sein -- sie ist
    -- deren Rückfall und allein darum da. Die Heilvorschau hat ihren
    -- eigenen Haken und bleibt außen vor.
    --
    -- "(NPC)" steht in der Beschriftung, weil ein Spieler mit beiden
    -- Haken klassenfarben bleibt -- ohne den Zusatz sähe der Haken
    -- nach einem Fehler aus.
    -- WOFUER DIE FARBE BEIM PORTRAIT GILT (0.49.1). Sie bleibt dort
    -- stehen, weil Module/Portrait sie liest -- aber nur für das
    -- RUECKFALLBILD, wenn kein Einheitenbild zu holen ist. Ohne
    -- diesen Satz sieht es aus wie ein Regler, der das Portrait
    -- einfaerbt, und der nächste Griff ist, ihn auch noch
    -- wegzunehmen.
    --
    -- Einzeilig gehalten: ein Hinweis bricht jenseits von sechzig
    -- Zeichen um, und eine zweite Zeile kostet zwoelf Einheiten.
    -- DER ZIERRAHMEN (0.109.0), nur an einem Rahmen ohne eigenes
    -- Modul -- Aggro und Hervorheben färben ihre Linien selbst, dort
    -- täte die Auswahl nichts (Rahmen/Indikator.ZierStellen).
    -- DIE RAHMENDICKE (0.123.1) daneben, an JEDEM Rahmen -- auch an
    -- Bedrohung, Mouseover, Mein Ziel und Gesundheitswarnung.
    Reihe("zier", {hoehe = 46,
        links = Auswahl(rechtsFach, "Zierrahmen", "zierrahmen",
            {[""] = "Keiner"}, Halb),
        linksGilt = Und(IstArt("rahmen"), NimmtEinheitenfarbe),
        rechts = ZahlRegler(rechtsFach, "Rahmendicke", "randDicke", Halb, 1),
        rechtsGilt = IstArt("rahmen")})

    Reihe("pFarbhinweis", {hoehe = 20,
        links = Hinweis(rechtsFach,
            "Farbe und Texturpfad gelten dem Rückfallbild.",
            RechtsInhalt),
        linksGilt = IstPortrait})

    Reihe("reaktion", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Reaktionsfarbe (NPC)",
            "reaktionsfarbe", Halb),
        linksGilt = KlassenhakenGilt, anVorige = "farbe"})

    -- EIGENE SCHRIFTFARBE JE KLASSE (0.168.0), nur am Text, und nur,
    -- wo I.Fuellen seinen eigenen Farbblock erreicht (ein Text mit
    -- eigenem Modul färbt selbst). Siehe D.Kf.
    Reihe("klassenFarben", {hoehe = 24,
        links = F.Liste(rechtsFach, "Schriftfarbe je Klasse", D.Kf.Klassen,
            D.Kf.Ziel, D.Kf.Waehlen, Halb),
        linksGilt = Und(IstArt("text"), NimmtEinheitenfarbe),
        rechts = F.Farbe(rechtsFach, "Farbe dieser Klasse",
            D.Kf.Farbe, function(r, g, b) D.Kf.Setzen(r, g, b) end, Halb),
        rechtsGilt = Und(IstArt("text"), NimmtEinheitenfarbe)})

    -- Der Knopf steht unter dem Farbwähler und nur, wenn die gewählte
    -- Klasse eine eigene Farbe HAT.
    Reihe("klassenFarbenWeg", {hoehe = 24,
        rechts = F.Knopf(rechtsFach, "Eigene Farbe dieser Klasse entfernen",
            D.Kf.Weg, Halb),
        rechtsGilt = function()
            return IstArt("text")() and NimmtEinheitenfarbe() and D.Kf.Hat()
        end})

    -- WOFUER DIESER HAKEN GUT IST (0.55.0). Gemeldet war "bei den
    -- Gruppenzielen funktioniert die Klassenfarbe nicht" -- und das
    -- ist kein Fehler, sondern genau der Satz, der hier fehlte: ein
    -- Gruppenziel ist meistens ein NPC, und ein NPC hat keine
    -- Klasse. Der Satz steht HIER und nicht im Changelog, weil hier
    -- die Hand liegt, die ihn braucht (wie bei
    -- aurenKennungenHinweis).
    --
    -- Zwei Zeilen und darum 32 hoch: ein Hinweis bricht jenseits von
    -- sechzig Zeichen um, und beides gehört dazu -- WARUM man ihn
    -- setzt (keine Klasse) und WAS man dann sieht (die drei
    -- Gesinnungsfarben). Er gilt für dieselben Arten wie die zwei
    -- Haken darüber; ein Satz, der ohne sein Bedienelement
    -- stehenbleibt, erklärt nichts.
    -- Die Hinweiszeile "reaktionHinweis" ist seit 0.120.0 weg: was sie sagte,
    -- steht im Info-Symbol des Feldes daneben (Oberflaeche/Hilfetexte).

    -- F.Textur bringt die Vorschau der Textur mit. Ein falscher Pfad
    -- ist aus Lua nicht zu erkennen -- wer hier eine leere Fläche
    -- sieht, hat sich vertippt. Das Auge ist das einzige Prüfwerkzeug.
    --
    -- DIESELBE REIHE TRAEGT SEIT 0.54.0 DIE BALKENTEXTUR (Feld
    -- "wert", wie beim Symbol -- Regel 11). Die Vorschlagsliste
    -- bleibt dieselbe: F.Textur fällt ohne eigene Liste auf
    -- F.Texturen zurück, also auf die geprueften Kandidaten, die
    -- bis 0.53.0 auf der Seite "Aussehen" standen. Für den Balken
    -- ist das genau richtig, und für ein Symbol war es schon immer
    -- so -- der Pfad lässt sich daneben frei eintippen.
    -- DIE EIGENE FARBE DES BALKENS (0.108.0), dieselben zwei Felder
    -- wie bei den Punkten. Sie steht BEI DEN ANDEREN FARBEN
    -- (0.108.1) und nicht mehr unter "Ressourcen". Eine eigene Reihe und nicht die
    -- der Punkte mitbenutzt: dort steht links "Runde Punkte", und ein
    -- Balken ist nicht rund.
    Reihe("ressFarbe", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Eigene Balkenfarbe", "eigenfarbe",
            Halb),
        linksGilt = IstRessourcen,
        rechts = FarbFeld(rechtsFach, "Balkenfarbe", "farbe", Halb),
        rechtsGilt = IstRessourcen})

    -- DER AKZENTRAND (0.110.0) um Leisten, und das feine Band auch um
    -- Flächen. Die Felder sind die der Fläche (randAn, randDicke,
    -- randFarbe); die Beschriftungen nennen den AKZENT, weil "Rand",
    -- "Dicke des Randes" und "Farbe des Randes" schon an der Fläche stehen
    -- und zwei Reihen mit demselben Text einander in der Prüfung
    -- verdecken.
    --
    -- DICKE UND FARBE NUR BEI DER LINIE: das Band bringt beides mit
    -- (Rahmen/Indikator.Akzent tönt es nicht).
    Reihe("akzent", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Akzentrand", "randAn", Halb),
        linksGilt = Oder(Oder(IstRessourcenart, IstFaehigkeiten),
            IstLebensbalken),
        rechts = Auswahl(rechtsFach, "Art des Akzentrands", "randZier",
            {[""] = "Linie"}, Halb),
        -- OHNE DIE FLAECHE (0.124.1): dort stand die Auswahl allein
        -- unter "Aussehen", ihr Haken "Rand" aber vier Reihen tiefer
        -- unter "Fläche" -- "etwas unlogisch, der Akzentrahmen scheint
        -- vererbt". Die Fläche hat sie jetzt neben ihrem Haken (Reihe
        -- flaecheArt).
        rechtsGilt = Oder(Oder(IstRessourcenart, IstFaehigkeiten),
            IstLebensbalken)})

    Reihe("akzentLinie", {hoehe = 46,
        links = ZahlRegler(rechtsFach, "Dicke des Akzentrands",
            "randDicke", Halb),
        linksGilt = Und(Oder(Oder(IstRessourcenart, IstFaehigkeiten),
            IstLebensbalken), function() return Lesen("randZier", "") == "" end),
        rechts = FarbFeld(rechtsFach, "Farbe des Akzentrands",
            "randFarbe", Halb),
        rechtsGilt = Und(Oder(Oder(IstRessourcenart, IstFaehigkeiten),
            IstLebensbalken), function() return Lesen("randZier", "") == "" end)})

    -- "kontrolle" seit 0.168.26: das Bild ist das Symbol des Zaubers.
    D.OHNE_PFAD = {status = true, rolle = true, bereit = true, pvp = true,
        kontrolle = true, privat = true, privat2 = true,
        totem1 = true, totem2 = true, totem3 = true, totem4 = true}
    function D.SymbolMitPfad()
        local e = Eintrag()
        return e ~= nil and e.art == "symbol" and not D.OHNE_PFAD[e.quelle]
    end
    Reihe("textur", {hoehe = 52,
        links = F.Textur(rechtsFach, "Texturpfad",
            function() return Lesen("wert", "") end,
            function(pfad) Schreiben("wert", pfad) end,
            nil, RechtsInhalt),
        -- UND SEIT 0.76.0 ALLE BALKENARTEN: Ressourcen, Punkte,
        -- Faehigkeiten, Heilvorschau. Verlangt: "fuege bei den
        -- Indikatoren noch dort wo es sinnvoll ist eine Texturauswahl
        -- hinzu". Leer heisst bei ihnen "wie bisher" -- glatt bei den
        -- Ressourcen, die Textur des Lebensbalkens bei den anderen
        -- beiden.
        -- NICHT BEI VIER SYMBOLQUELLEN, seit 0.168.3 (D.OHNE_PFAD):
        -- Rolle, Bereitschaft, PvP und Status setzen immer das Bild
        -- des Clients -- ein eingetragener Pfad änderte dort nichts.
        linksGilt = Oder(Oder(D.SymbolMitPfad, IstLebensbalken),
            Oder(IstRessourcenart, Oder(IstFaehigkeiten, IstHeilvorschau)))})

    -- Kein Textfeld mehr: die Schrift wird gewählt, und im
    -- Auswahlfenster steht jede Zeile in ihrer eigenen Schrift. Der
    -- Halter ist zweizeilig (Name oben, Probetext unten), darum 40 --
    -- die Reihe ist 46, weil der Regler daneben so hoch ist.
    local schriftFeld = F.Schriftwahl(rechtsFach, "Schrift",
        function() return Lesen("schrift", "") end,
        function(wert) Schreiben("schrift", wert) end,
        Halb)
    -- Die Größe gehört in DIESE Reihe: sie ändert nichts anderes als
    -- die Schrift daneben. 0 heißt "Größe des Schriftobjekts" --
    -- darum steht es in der Beschriftung, denn ein Regler, der auf 0
    -- steht, sagt sonst "nichts" und nicht "wie die Schrift".
    -- AUCH FUER DEN BALKEN: er trägt zwei Texte, den Namen des
    -- Zaubers und die Laufzeit. 0 heißt bei ihm nicht "Größe des
    -- Schriftobjekts", sondern "zwei Drittel der Balkenhoehe" -- ein
    -- Schriftobjekt bringt seine eigene Größe mit, und die passt in
    -- einen 14 Bildpunkte hohen Balken fast nie.
    local SchriftGilt = Oder(IstArt("text"), IstFaehigkeiten)
    Reihe("schrift", {hoehe = 46,
        links = schriftFeld, linksGilt = SchriftGilt,
        -- "(0 = Vorgabe)" STAND BIS 0.61.0 IM NAMEN. Jetzt sagt es
        -- der Regler selbst, und zwar nur dann, wenn es gerade gilt --
        -- und er zeigt dabei die Zahl, die wirkt. Beides zugleich
        -- hiesse zweimal dasselbe, einmal davon ungenau.
        rechts = ZahlRegler(rechtsFach, "Größe",
            "schriftGroesse", Halb),
        rechtsGilt = SchriftGilt})

    -- WAS NUR EIN TEXT HAT (0.77.0): der feste Text und die
    -- Ausrichtung, in einer Reihe -- die erste unter den gemeinsamen.
    -- Der Text stand bis 0.76.2 neben der Ueberschrift, die
    -- Ausrichtung neben "Indikator an"; beide Plaetze gehoeren jetzt
    -- dem, was jede Art hat.
    Reihe("text", {hoehe = 24,
        links = wertFeld, linksGilt = TraegtText,
        rechts = Auswahl(rechtsFach, "Ausrichtung", "ausrichtung",
            AUSRICHTUNG_NAME, Halb),
        rechtsGilt = IstArt("text")})

    -- EINKUERZEN (0.72.0), nur fuer Text. Gemeldet war: "die Namen
    -- von NPC sind teilweise sehr lang und werden nicht
    -- abgeschnitten".
    --
    -- Der Haken macht aus Breite 0 "bis zum Knopfrand"; eine
    -- eingetragene Breite gewinnt weiterhin. Darum steht er NEBEN der
    -- Breite und nicht statt ihr -- und darum heisst er "Einkuerzen"
    -- und nicht "Breite automatisch": was man sieht, ist das
    -- abgeschnittene Ende mit drei Punkten.
    Reihe("einkuerzen", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Einkürzen", "einkuerzen", Halb),
        linksGilt = IstArt("text")})

    -- DIE AGGROANIMATION (0.66.0)
    --
    -- Verlangt: "fuer den Aggroindikator moechte ich Animationen in
    -- der Flaeche einstellen koennen zum einen ein blinken und zum
    -- anderen der pulsierende Effekt den wir im Vorgänger eingebaut mit
    -- der Moeglichkeit Animationen auch zu drehen damit sie auch
    -- vertikal laufen koennen".
    --
    -- HIER UND NICHT AUF DER AGGROSEITE -- das war die Wahl des
    -- Nutzers. Stufe und Farbe stehen weiter unter "Aggro" (je
    -- Rahmen), die Animation gehoert zum EINTRAG und damit hierher:
    -- so laesst sich ein Rand anders blinken als ein Balken, auch auf
    -- demselben Knopf.
    --
    -- NUR BEI DER QUELLE "aggro": eine Animation an einem
    -- Namenstext waere eine Einstellung, die nichts tut. Gefragt wird
    -- die QUELLE und nicht die Art -- Module/Aggro meldet sich fuer
    -- Rahmen und Kasten an, und wenn eine dritte Art dazukommt, gilt
    -- diese Reihe ohne Zutun auch dort.
    local IstAggro = function(auchWarnung)
        local e = Eintrag()
        if e == nil then return false end
        -- Die Animation gilt auch für die Gesundheitswarnung
        -- (0.123.0); Stufe und Statusfarbe nicht.
        if auchWarnung == true and e.quelle == "warnung" then return true end
        return e.quelle == "aggro"
    end
    D.IstBlinkbar = function() return IstAggro(true) end

    Reihe("aggroEffekt", {hoehe = 46,
        links = Auswahl(rechtsFach, "Animation", "aggroEffekt",
            {aus = "Aus", blinken = "Blinken", pulsieren = "Pulsieren",
             lauflicht = "Lauflicht", lauflichtSenkrecht = "Lauflicht ⇅"},
            Halb),
        linksGilt = D.IstBlinkbar,
        -- TEMPO IN PROZENT, wie im Vorgänger: 100 ist die Grunddauer der
        -- jeweiligen Art. Nicht in Sekunden -- jede Art hat ihre
        -- eigene, und eine Sekundenzahl hiesse dann je Art etwas
        -- anderes.
        rechts = ZahlRegler(rechtsFach, "Tempo (%)", "aggroTempo", Halb,
            100),
        rechtsGilt = D.IstBlinkbar})

    -- DER GLEICHTAKT (0.66.0): laufen alle Rahmen phasengleich?
    --
    -- Ueber Blizzards PlaySynced (Blizzard_SharedXML/
    -- AnimationTemplates.lua:36-68). Ohne ihn startet jeder Knopf bei
    -- seinem eigenen Aggro, und vierzig Rahmen pulsen gegeneinander --
    -- das ist der Zustand, den der Vorgänger heute hat. Als Haken, weil
    -- beides seinen Sinn hat: im Gleichtakt ist es ruhiger, einzeln
    -- sieht man, wann genau welcher ausgeloest hat.
    Reihe("aggroGleichtakt", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Im Gleichtakt",
            "aggroGleichtakt", Halb),
        linksGilt = D.IstBlinkbar})

    -- DIE SCHWELLE DER GESUNDHEITSWARNUNG (0.123.0).
    Reihe("warnSchwelle", {hoehe = 46,
        links = ZahlRegler(rechtsFach, "Warnt unter (%)", "warnSchwelle",
            Halb, 35),
        linksGilt = function()
            local e = Eintrag()
            return e ~= nil and e.quelle == "warnung"
        end})

    -- DIE GRENZEN DER MANAAMPEL (0.143.1).
    -- GELB BLEIBT UNTER GRUEN, UND MAN SIEHT ES (0.168.3). Das Modul
    -- zog Gelb schon immer still unter Grün (M.Grenzen) -- der Regler
    -- zeigte aber weiter den eingetippten Wert, etwa 50 bei wirksamen
    -- 39. Jetzt wird der wirksame Wert geschrieben.
    function D.AmpelNachziehen()
        local g = Zahl(Lesen("ampelGruen", 80), 80)
        local y = Zahl(Lesen("ampelGelb", 30), 30)
        if y < g then return false end
        Schreiben("ampelGelb", math.max(1, g - 1))
        F.Alles(rechtsFach)
        return true
    end
    Reihe("ampelGruen", {hoehe = 46,
        links = ZahlRegler(rechtsFach, "Grün ab (% Mana)", "ampelGruen",
            Halb, 80, D.AmpelNachziehen),
        linksGilt = function()
            local e = Eintrag()
            return e ~= nil and e.quelle == "manaampel"
        end})
    Reihe("ampelGelb", {hoehe = 46,
        links = ZahlRegler(rechtsFach, "Gelb ab (% Mana)", "ampelGelb",
            Halb, 30, D.AmpelNachziehen),
        linksGilt = function()
            local e = Eintrag()
            return e ~= nil and e.quelle == "manaampel"
        end})

    -- DIE BEDROHUNGSSTUFE (0.67.0)
    --
    -- Gefragt war: "werden auch einzelnen Stufen der Aggroübernahme
    -- mitgenommen also wenn jemand ein hohes Aggropotential das es
    -- dann zum Beispiel gelbes Lauflicht kommt". Die Stufenfarben gab
    -- es schon -- aber nur je Rahmen, auf der Aggroseite. Hier sind
    -- sie je EINTRAG, und das ist der Gewinn: ein Rand kann ab Stufe 1
    -- gelb laufen, waehrend ein Balken auf demselben Knopf erst ab
    -- Stufe 2 rot wird.
    --
    -- DER HINWEIS SAGT, WAS DIE STUFE BEDEUTET -- wie auf der
    -- Aggroseite. "Ab Stufe 1" ist die Einstellung fuer die Frage des
    -- Nutzers: darunter sieht man die gelbe Stufe gar nicht erst.
    Reihe("aggroStufe", {hoehe = 46,
        links = ZahlRegler(rechtsFach, "Färbt ab Stufe", "aggroAbStufe",
            Halb, 2),
        linksGilt = IstAggro,
        rechts = HakenFeld(rechtsFach, "Statusfarbe",
            "aggroStatusFarbe", Halb),
        rechtsGilt = IstAggro})

    Reihe("aggroStufeHinweis", {hoehe = 32,
        links = F.Hinweis(rechtsFach, function()
                return "1 hohe Bedrohung |cff999999(gelb)|r,"
                    .. " 2 tankend |cff999999(orange)|r,"
                    .. " 3 sicher tankend |cff999999(rot)|r."
                    .. " Die Farben in Klammern gelten mit"
                    .. " \"Statusfarbe\"; ohne sie gilt die \"Farbe\""
                    .. " dieses Indikators."
            end, RechtsInhalt),
        linksGilt = IstAggro})

    -- DAS ZZZ: BEWEGT ODER STEHEND (0.75.1). Verlangt: "bitte noch
    -- Option zur statischen Anzeige verfügbar machen". Nur bei der
    -- Quelle "erholt" als SYMBOL -- Text, Kasten und Rahmen haben
    -- kein Zzz, und ein Haken, der nichts tut, gehört nicht hin.
    local IstErholtSymbol = function()
        local e = Eintrag()
        return e ~= nil and e.quelle == "erholt" and e.art == "symbol"
    end
    Reihe("erholtBewegt", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Zzz animiert",
            "erholtBewegt", Halb),
        linksGilt = IstErholtSymbol})

    -- Die Dauer am Statustext (0.120.0): "Tot 1:23". Nur als Text --
    -- ein Symbol hat keinen Platz für eine Uhr.
    Reihe("zustandDauer", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Dauer zeigen", "zustandDauer", Halb),
        linksGilt = function()
            local e = Eintrag()
            return e ~= nil and e.quelle == "status" and e.art == "text"
        end})

    -------------------------------------------------
    -- DIE REIHEN DES PORTRAITS (0.47.0)
    --
    -- Sie hängen an der QUELLE, nicht an der Art -- darum stehen sie
    -- hinter den Reihen der vier alten Arten und nicht bei einer der
    -- drei neuen. Ein Symbol mit der Quelle "fest" zeigt sie nicht.
    -------------------------------------------------
    -- 0.156.0: Überschrift und Grau-Haken gelten AUCH für das
    -- 3D-Porträt (D.MitGrau); Form, Rundung und Zoom nicht.
    Reihe("pKopf", {hoehe = 20,
        links = F.Ueberschrift(rechtsFach, "Portrait"),
        linksGilt = D.MitGrau})

    Reihe("pForm", {hoehe = 46,
        links = Auswahl(rechtsFach, "Form", "portraitForm",
            PFORM_NAME, Halb),
        linksGilt = IstPortrait,
        rechts = ZahlRegler(rechtsFach, "Rundung", "portraitRadius",
            Halb),
        rechtsGilt = IstPortrait})

    Reihe("pZoom", {hoehe = 46,
        links = ZahlRegler(rechtsFach, "Zoom", "portraitZoom", Halb),
        linksGilt = IstPortraitBild})

    Reihe("pGrau", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Grau wenn tot",
            "portraitGrauTot", Halb),
        linksGilt = D.MitGrau,
        rechts = HakenFeld(rechtsFach, "Grau wenn offline",
            "portraitGrauOffline", Halb),
        rechtsGilt = D.MitGrau})

    -------------------------------------------------
    -- DIE REIHEN DER FLAECHE (0.63.0)
    --
    -- Verlangt war "den Hintergrund ebenfalls als Indikator anlegen",
    -- und gewählt hat der Nutzer dafür die vorhandene Art: keine
    -- elfte Art, sondern die Fläche lernt, was ihr fehlte. Diese vier
    -- Reihen sind das, was sie dazugelernt hat.
    --
    -- SIE STEHEN HINTER "Indikator an" und nicht zwischen den
    -- gemeinsamen Reihen: Umlegen schiebt zusammen, die Reihenfolge im
    -- Quelltext ist also die auf dem Bildschirm, und jede Art hat
    -- ihren eigenen Block hinter den gemeinsamen -- wie Lebensbalken,
    -- Ressourcen, Heilvorschau und Balken darunter.
    --
    -- DAMIT IST DIE FLAECHE DER HOECHSTE FALL der rechten Spalte
    -- (siehe HOEHENRECHNUNG im Dateikopf). Das ist seit 0.24.0 kein
    -- Riegel mehr: die Spalte liegt in einem Rollfach und meldet ihre
    -- Höhe selbst.
    --
    -- DER ECKRADIUS DES KNOPFES STEHT NICHT HIER. Er bleibt am Rahmen
    -- (rahmen[<r>].aussehen.radius) -- er beschneidet die MASKE des
    -- Knopfes und damit Lebensbalken und Auren, nicht eine Fläche
    -- darin. So entschieden vom Nutzer; zwei Radien an einer Stelle
    -- wären zwei Stände derselben Sache. Sein Regler steht seit
    -- 0.78.0 oben neben der Lupe (KopfBauen).
    -------------------------------------------------
    Reihe("flaecheKopf", {hoehe = 20,
        links = F.Ueberschrift(rechtsFach, "Fläche"),
        linksGilt = IstKasten})

    -- DER RAND DER FLAECHE, BEISAMMEN (0.124.1). Gemeldet: "die
    -- Einstellungen für die Kopfleiste sind etwas unlogisch, der
    -- Akzentrahmen scheint vererbt und die Schatteneinstellung ist zu
    -- weit weg vom Akzentrahmen". Bis dahin: die Auswahl des Bands
    -- unter "Aussehen", ihr Haken neben dem Eckradius, Dicke und Farbe
    -- der Linie auch dann, wenn ein Band gewählt war, und der Schatten
    -- ganz unten. Jetzt in der Reihenfolge, in der man es einstellt:
    --     Rand an  |  Art des Randes (Linie oder ein Band)
    --     Randdicke | Farbe des Randes      -- nur bei der Linie
    --     Schatten  | Stärke des Schattens
    --     Eckradius
    -- "Art des Randes" und nicht "Art des Akzentrands": so heißt schon die
    -- Auswahl an den Leisten, und zwei Reihen mit demselben Text
    -- verdecken einander in der Prüfung.
    Reihe("flaecheArt", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Rand", "randAn", Halb),
        linksGilt = IstKasten,
        rechts = Auswahl(rechtsFach, "Art des Randes", "randZier",
            {[""] = "Linie"}, Halb),
        rechtsGilt = IstKasten})

    -- "Farbe des Randes" UND NICHT "Randfarbe": diese Beschriftung
    -- trägt schon der Farbwähler der Entfernarten (Reihe
    -- aurenRandfarbe, auf dem Feld "farbe"). Zwei Reihen mit
    -- demselben sichtbaren Text verdecken einander in jeder Prüfung,
    -- die nach Beschriftung nachschlägt -- genau die Falle, die bis
    -- 0.54.1 eine Hilfsbeschriftung nötig machte.
    Reihe("flaecheRand", {hoehe = 46,
        links = ZahlRegler(rechtsFach, "Dicke des Randes", "randDicke", Halb),
        linksGilt = Und(IstKasten, function() return Lesen("randZier", "") == "" end),
        rechts = FarbFeld(rechtsFach, "Farbe des Randes", "randFarbe",
            Halb),
        rechtsGilt = Und(IstKasten, function() return Lesen("randZier", "") == "" end)})

    Reihe("flaecheSchatten", {hoehe = 46,
        links = HakenFeld(rechtsFach, "Schatten", "schatten", Halb),
        linksGilt = IstKasten,
        rechts = ZahlRegler(rechtsFach, "Stärke des Schattens",
            "schattenStaerke", Halb),
        rechtsGilt = IstKasten})

    -- Der Eckradius zuletzt und allein: er gilt für Fläche, Rand und
    -- Schatten zugleich.
    Reihe("flaecheRadius", {hoehe = 46,
        links = ZahlRegler(rechtsFach, "Eckradius", "kastenRadius", Halb),
        linksGilt = IstKasten})

    -------------------------------------------------
    -- DIE REIHEN DER SIEBTEN ART
    --
    -- KEINE LAGE UND KEINE MASSE. Die Balken hängen an der
    -- Fuellkante des Lebensbalkens; "Wo", "Breite" und "Hoehe" liest
    -- Module/Heilvorschau nicht. Darum steht diese Art NICHT in
    -- WoGilt und MasseGilt -- Regler, die nichts tun, sind schlimmer
    -- als keine. Was bleibt, ist "Indikator an" (eine Zeile darüber)
    -- und das, was hier steht.
    -------------------------------------------------
    -------------------------------------------------
    -- DIE REIHEN DER ACHTEN UND NEUNTEN ART (0.53.0)
    --
    -- WENIGE, und das ist die Aussage: was der Ressourcenbalken
    -- hergibt, ist seine LAGE -- und die steht schon oben unter "Wo"
    -- und "Breite/Hoehe". Eine Farbe hat er nicht: im Spiel färbt
    -- der Ressourcentyp (PowerBarColor), und ein Farbwaehler daneben
    -- taete nichts.
    --
    -- Der Abstand gilt NUR den Punkten -- er verteilt sie auf der
    -- Leiste. Dasselbe Feld, das die Auren benutzen, und mit
    -- derselben Bedeutung (Regel 11).
    -------------------------------------------------
    -------------------------------------------------
    -- DIE REIHEN DER ZEHNTEN ART (0.54.0)
    --
    -- Acht Einstellungen, die bis 0.53.0 auf der Seite "Aussehen"
    -- standen -- in der Lasche "Fläche und Rand" und in "Schatten und
    -- Glanz". Drei davon brauchten kein neues Feld: der Texturpfad
    -- ist "wert" (Reihe oben), die eigene Farbe ist "farbe", der
    -- Haken ist "klassenfarbe".
    --
    -- UND DIESER HAKEN STEHT SEIT 0.55.0 NICHT MEHR HIER, sondern
    -- oben in der geteilten Reihe "farbe", zusammen mit der
    -- Reaktionsfarbe -- siehe den Kommentar an lebenHaken. Das Feld
    -- ist dasselbe geblieben.
    --
    -- DIE REIHENFOLGE IST DIE DER ALTEN LASCHE: erst was färbt, dann
    -- der Verlauf mit seiner Skala, zuletzt die Glanzkante. Wer die
    -- Seite kannte, findet sich wieder.
    -------------------------------------------------
    Reihe("lebenKopf", {hoehe = 20,
        links = F.Ueberschrift(rechtsFach, "Gesundheitsleiste"),
        linksGilt = IstLebensbalken})

    Reihe("lebenFarben", {hoehe = 24,
        links = FarbFeld(rechtsFach, "Eigene Farbe", "farbe", Halb),
        linksGilt = IstLebensbalken,
        rechts = FarbFeld(rechtsFach, "Verlust", "farbeVerlust", Halb),
        rechtsGilt = IstLebensbalken})

    -- HIER STAND BIS 0.55.0 EIN ZWEITER KLASSENFARBHAKEN, und seit
    -- die Reihe "farbe" auch für die Balkenarten gilt, wäre er eine
    -- DOPPELUNG: zweimal die Beschriftung "Klassenfarbe" auf
    -- derselben Lasche, auf demselben Feld "klassenfarbe", in zwei
    -- Reihen -- genau der Fehler, der beim Umbau auf die zehnte Art
    -- schon einmal gefunden wurde. Zwei Haken auf einem Feld sind
    -- zwei Stände derselben Sache (Regel 11): wer den einen setzt,
    -- sieht den anderen nicht mitgehen, bis die Seite neu umlegt.
    --
    -- ZUSAMMENGEFUEHRT UND NICHT NEBENEINANDERGESTELLT, und zwar
    -- nach oben in die geteilte Reihe und nicht hierher: dort steht
    -- die Reaktionsfarbe, die ohne die Klassenfarbe über sich
    -- sinnlos ist (sie ist deren Rückfall), und dort steht sie für
    -- ALLE Arten, die die zwei Felder lesen -- ein Haken je Feld,
    -- eine Stelle, die ihn erklärt.
    --
    -- Was bleibt, ist der Farbverlauf. Er bleibt in der RECHTEN
    -- Hälfte: die Reihenfolge der Beschriftungen in dieser Spalte
    -- ist gemessen (Pruefung/designer_dry.lua führt sie je Reihe
    -- nach Platz), und ein Umzug nach links hieße, dass die Prüfung
    -- über ihn still etwas anderes behauptet als über ihn.
    Reihe("lebenHaken", {hoehe = 24,
        rechts = HakenFeld(rechtsFach, "Farbverlauf", "verlauf", Halb),
        rechtsGilt = IstLebensbalken})

    -- ZWEI WERTE, NICHT EIN REGLER. "prozentSkala" ist ein Zahlenfeld
    -- (V.Pruefen lässt in einer Auswahl keine Zahlen zu), aber nur 1
    -- und 100 haben einen Sinn -- welchen Bereich UnitHealthPercent
    -- liefert, ist nicht belegt. Eine Liste mit genau diesen zwei
    -- Einträgen sagt das; ein Schieberegler von 1 bis 100 lüde ein,
    -- 50 einzustellen.
    Reihe("lebenSkala", {hoehe = 24,
        links = Auswahl(rechtsFach, "Bereich von UnitHealthPercent",
            "prozentSkala", nil, RechtsInhalt,
            -- EINE FUNKTION, keine Tabelle: F.Liste ruft sie bei
            -- jedem Öffnen (siehe eintraegeFn dort).
            function()
                return {{wert = 1, text = "0 bis 1"},
                        {wert = 100, text = "0 bis 100"}}
            end),
        linksGilt = IstLebensbalken})

    Reihe("lebenGlanz", {hoehe = 46,
        links = HakenFeld(rechtsFach, "Glanzkante", "glanz", Halb),
        linksGilt = IstLebensbalken,
        rechts = ZahlRegler(rechtsFach, "Stärke der Glanzkante",
            "glanzStaerke", Halb),
        rechtsGilt = IstLebensbalken})

    -- Die Hinweiszeile "lebenHinweis" ist seit 0.120.0 weg: was sie sagte,
    -- steht im Info-Symbol des Feldes daneben (Oberflaeche/Hilfetexte).

    Reihe("ressKopf", {hoehe = 20,
        links = F.Ueberschrift(rechtsFach, "Ressourcen"),
        linksGilt = IstRessourcenart})

    Reihe("ressHinweis", {hoehe = 32,
        links = Hinweis(rechtsFach,
            "Ohne eigene Farbe färbt der Ressourcentyp."
            .. " Punkte zeigt nur der eigene Charakter."),
        linksGilt = IstRessourcenart})

    Reihe("punkteAbstand", {hoehe = 46,
        links = ZahlRegler(rechtsFach, "Abstand der Punkte",
            "abstand", Halb),
        linksGilt = IstPunkte})

    -- RUND UND EIGENE FARBE (0.92.0). Die Farbe steht im Feld "farbe"
    -- wie bei jeder Art (Regel 11), der Haken daneben schaltet sie
    -- ein -- ohne ihn färbt weiter der Ressourcentyp. Die
    -- Beschriftungen nennen die PUNKTE, damit sie mit "Eigene Farbe"
    -- des Lebensbalkens und "Farbe" der alten Arten nicht
    -- zusammenfallen.
    -- HAKEN UND FARBE NEBENEINANDER (0.108.1), wie beim Balken: bis
    -- dahin stand die Farbe allein rechts unter ihrem Haken.
    Reihe("punkteForm", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Runde Punkte", "punkteRund", Halb),
        linksGilt = IstPunkte})

    Reihe("punkteFarbe", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Eigene Punktfarbe", "eigenfarbe",
            Halb),
        linksGilt = IstPunkte,
        rechts = FarbFeld(rechtsFach, "Punktfarbe", "farbe", Halb),
        rechtsGilt = IstPunkte})

    -- DAS MASS EINES PUNKTES (0.93.1), für alle gemeinsam. 0 heißt:
    -- die Punkte teilen sich Breite und Höhe des Indikators.
    Reihe("punktMasse", {hoehe = 46,
        links = ZahlRegler(rechtsFach, "Breite eines Punktes",
            "punktBreite", Halb),
        linksGilt = IstPunkte,
        rechts = ZahlRegler(rechtsFach, "Höhe eines Punktes",
            "punktHoehe", Halb),
        rechtsGilt = IstPunkte})

    -- Was sonst niemand errät: was 0 heißt und woher der Kreis sein
    -- Maß nimmt.
    Reihe("punkteHinweis", {hoehe = 32,
        links = Hinweis(rechtsFach,
            "Punktmaß 0: die Punkte teilen sich Breite und Höhe."
            .. " Rund: Durchmesser ist die kleinere Kante.",
            RechtsInhalt),
        linksGilt = IstPunkte})

    Reihe("heilKopf", {hoehe = 20,
        links = F.Ueberschrift(rechtsFach, "Eintreffende Heilung"),
        linksGilt = IstHeilvorschau})

    -- WELCHER LEBENSBALKEN (0.54.0). Die Liste kommt aus der VORLAGE
    -- und nicht aus einer festen Werteliste -- es sind die Kennungen
    -- der Lebensbalken desselben Rahmens, und die kennt erst die
    -- Vorlage. Darum ein Textfeld mit eigenen Einträgen und kein
    -- "auswahl"-Feld: V.Pruefen misst eine Auswahl gegen eine feste
    -- Liste, und diese hier ändert sich mit jedem angelegten Balken.
    --
    -- Der erste Eintrag ist leer und heißt "der erste, den es gibt" --
    -- so braucht der Normalfall (genau ein Balken) keine Wahl.
    Reihe("heilBalken", {hoehe = 24,
        links = Auswahl(rechtsFach, "Auf welcher Leiste", "balken", nil,
            RechtsInhalt, BalkenListe),
        linksGilt = IstHeilvorschau})

    -- Die Hinweiszeile "heilHinweis" ist seit 0.120.0 weg: was sie sagte,
    -- steht im Info-Symbol des Feldes daneben (Oberflaeche/Hilfetexte).

    -- "Eigene Heilung" IST das Feld "farbe" -- derselbe Grund wie
    -- beim Faehigkeitenbalken.
    Reihe("heilFarben1", {hoehe = 24,
        links = FarbFeld(rechtsFach, "Eigene Heilung", "farbe", Halb),
        linksGilt = IstHeilvorschau,
        rechts = FarbFeld(rechtsFach, "Fremde Heilung", "farbeFremd",
            Halb),
        rechtsGilt = IstHeilvorschau})

    Reihe("heilFarben2", {hoehe = 24,
        links = FarbFeld(rechtsFach, "Schild", "farbeSchild", Halb),
        linksGilt = IstHeilvorschau,
        rechts = FarbFeld(rechtsFach, "Heilabsorption",
            "farbeHeilabsorb", Halb),
        rechtsGilt = IstHeilvorschau})

    Reihe("heilHaken1", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Eigene getrennt färben",
            "eigenTrennen", Halb),
        linksGilt = IstHeilvorschau,
        rechts = HakenFeld(rechtsFach, "Schild zeigen", "schild", Halb),
        rechtsGilt = IstHeilvorschau})

    -- "Klassenfarbe" IST DAS FELD, das die alten Arten schon haben --
    -- kein zweites "heilKlassenfarbe" daneben. Es gilt hier nur für
    -- die beiden Heilungen; das steht in der Beschriftung, weil ein
    -- Haken, der nur die Hälfte färbt, sonst nach einem Fehler
    -- aussieht.
    Reihe("heilHaken2", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Heilabsorption zeigen",
            "heilabsorb", Halb),
        linksGilt = IstHeilvorschau,
        rechts = HakenFeld(rechtsFach, "Klassenfarbe (nur Heilung)",
            "klassenfarbe", Halb),
        rechtsGilt = IstHeilvorschau})

    -- EIN Regler für alle vier Lagen. Er multipliziert das Alpha der
    -- Farbwaehler, siehe Kern/Vorlage.
    Reihe("heilDeckkraft", {hoehe = 46,
        links = ZahlRegler(rechtsFach, "Deckkraft (alle vier)",
            "deckkraft", Halb),
        linksGilt = IstHeilvorschau})

    -------------------------------------------------
    -- DIE REIHEN DER SECHSTEN ART
    --
    -- Vier Farben und zwei Haken. Sie stehen VOR den Aurenreihen und
    -- nicht dazwischen: Umlegen schiebt zusammen, die Reihenfolge im
    -- Quelltext ist also die Reihenfolge auf dem Bildschirm, und eine
    -- Art soll ihre Felder beieinander haben.
    --
    -- KEINE LASCHEN. Sechs Reihen passen ohne; die Auren haben ihre
    -- drei Laschen, weil dort siebzehn Felder zusammenkommen.
    -------------------------------------------------
    Reihe("balkenKopf", {hoehe = 20,
        links = F.Ueberschrift(rechtsFach, "Leiste"),
        linksGilt = IstFaehigkeiten})

    -- "Wirken" IST das Feld "farbe". Ein eigenes "farbeWirken" neben
    -- einem ungenutzten "farbe" wären zwei Namen für dieselbe Sache
    -- -- und der Nutzer sähe im Designer zwei Wähler, von denen
    -- einer nichts tut.
    Reihe("balkenFarben1", {hoehe = 24,
        links = FarbFeld(rechtsFach, "Wirken", "farbe", Halb),
        linksGilt = IstFaehigkeiten,
        rechts = FarbFeld(rechtsFach, "Kanalisieren", "farbeKanal", Halb),
        rechtsGilt = IstFaehigkeiten})

    Reihe("balkenFarben2", {hoehe = 24,
        links = FarbFeld(rechtsFach, "Nicht unterbrechbar", "farbeFest",
            Halb),
        linksGilt = IstFaehigkeiten,
        rechts = FarbFeld(rechtsFach, "Schriftfarbe", "farbeText", Halb),
        rechtsGilt = IstFaehigkeiten})

    -- "Laufzeit anzeigen" ist DASSELBE FELD, das die Auren benutzen.
    -- Es heißt dort dasselbe; zwei Felder wären zwei Haken, von
    -- denen je nach gewaehlter Art mal der eine, mal der andere wirkt.
    Reihe("balkenHaken", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Laufzeit zeigen", "laufzeit", Halb),
        linksGilt = IstFaehigkeiten,
        rechts = HakenFeld(rechtsFach, "Unterbrechbarkeit zeigen",
            "unterbrechbar", Halb),
        rechtsGilt = IstFaehigkeiten})

    -------------------------------------------------
    -- DIE REIHEN DER FUENFTEN ART
    --
    -- Sie stehen ALLE am Ende, und zwar in Laschenreihenfolge. Umlegen
    -- läuft die Reihen in Deklarationsreihenfolge durch und schiebt
    -- zusammen, was gilt -- für einen Aurenindikator sind die alten
    -- Reihen weg, also ruecken diese hoch, direkt unter die Laschen.
    -------------------------------------------------
    -- Lasche "Anzeige": was der Behälter nicht selbst bemisst.
    Reihe("aurenMasse", {hoehe = 46,
        links = ZahlRegler(rechtsFach, "Symbolgröße", "symbolGroesse",
            Halb, 18),
        linksGilt = AurenReihe("anzeige"),
        -- Abstand nur bei einer GRUPPE: ein Platz trägt genau eine
        -- Aura, zwischen nichts und nichts ist kein Abstand.
        rechts = ZahlRegler(rechtsFach, "Abstand", "abstand", Halb, 2),
        rechtsGilt = AurenReihe("anzeige", "aurenBuffs", "aurenDebuffs",
            "aurenDefensiv", "aurenExtern", "aurenBoss")})

    -- FUELLRICHTUNG UND UMBRUCH (0.166.0), nur bei einer GRUPPE --
    -- ein einzelner Platz hat weder eine Richtung noch eine Reihe.
    Reihe("aurenFluss", {hoehe = 46,
        links = Auswahl(rechtsFach, "Füllrichtung", "wachstum",
            D.WACHSTUM_NAME, Halb),
        linksGilt = AurenReihe("anzeige", "aurenBuffs", "aurenDebuffs",
            "aurenDefensiv", "aurenExtern", "aurenBoss"),
        rechts = ZahlRegler(rechtsFach, "Umbruch nach (0 = Rand)",
            "jeLinie", Halb, 0),
        rechtsGilt = AurenReihe("anzeige", "aurenBuffs", "aurenDebuffs",
            "aurenDefensiv", "aurenExtern", "aurenBoss")})

    -- WIE EIN BUFF AUSSIEHT (0.115.0), nur am Buff-Indikator: das
    -- Zaubersymbol, eine Farbfläche, ein Farbverlauf oder eine Form.
    -- Die Farbe daneben ist das Feld "farbe" (Regel 11) und gilt auch
    -- für den Restzeit-Balken auf der Lasche "Zeit".
    --
    -- UND JE ZAUBER EINE EIGENE (0.116.0). Verlangt: "einzelne
    -- Indikatoren, die sozusagen als Subindikatoren in Buffs oder
    -- Dauerbuffs liegen". Die Liste "Einstellen für" sagt, WESSEN
    -- Darstellung und Farbe die zwei Felder darüber gerade zeigen und
    -- schreiben: die der übrigen Buffs (Felder "darstellung" und
    -- "farbe") oder die eines eigenen Zaubers (Feld "unterBuffs").
    -- Zwei Felder für alle statt zwei je Zauber -- acht Zauber wären
    -- sonst sechzehn Bedienelemente.
    --
    -- An D.Unter und nicht als Lokale: diese Datei steht an der
    -- 200-Lokale-Grenze.
    -- JE ZAUBER EIN EIGENES AUSSEHEN, ALS ABLAUF (0.167.0) -- siehe
    -- D.Unter.Auswahl. Von oben nach unten: 1 wählen, 2 gestalten,
    -- darunter der Stand. Die Reihen heißen wie vorher, wo sie
    -- dasselbe tragen ("aurenUnterZiel", "aurenUnterSuche",
    -- "aurenBild"); "aurenUnterDazu" mit den zwei Listen ist weg.
    Reihe("aurenUnterKopf", {hoehe = 20,
        links = F.Ueberschrift(rechtsFach, "Aussehen je Zauber"),
        linksGilt = AurenReihe("anzeige", "aurenBuffs")})

    Reihe("aurenUnterZiel", {hoehe = 24,
        links = F.Liste(rechtsFach, "1  Zauber wählen", D.Unter.Auswahl,
            D.Unter.Ziel, D.Unter.Nehmen, Halb),
        linksGilt = AurenReihe("anzeige", "aurenBuffs"),
        rechts = F.Haken(rechtsFach, "Nur Zauber meiner Klasse",
            D.Unter.KlasseLesen, D.Unter.KlasseSetzen, Halb),
        rechtsGilt = AurenReihe("anzeige", "aurenBuffs")})

    -- Suche und Klassenfilter kürzen die Liste darüber (0.116.1). Auf
    -- der Lasche "Filter" stehen dieselben zwei noch einmal -- EIN
    -- Stand, zwei Stellen, weil eine Reihe nur auf einer Lasche steht.
    Reihe("aurenUnterSuche", {hoehe = 24,
        links = F.Feld(rechtsFach, "Buff suchen", D.Unter.SucheLesen,
            D.Unter.SucheSetzen, nil, Halb),
        linksGilt = AurenReihe("anzeige", "aurenBuffs"),
        rechts = HakenFeld(rechtsFach, "Übrige Buffs zeigen", "restBuffs",
            Halb),
        rechtsGilt = AurenReihe("anzeige", "aurenBuffs")})

    -- WOFÜR SCHRITT 2 GILT, steht da -- und daneben der Knopf, der
    -- genau diesen Zauber wieder herausnimmt (nur, wenn einer gewählt
    -- ist: die übrigen Buffs lassen sich nicht entfernen).
    Reihe("aurenBildFuer", {hoehe = 24,
        links = F.Ueberschrift(rechtsFach, D.Unter.FuerText, "GameFontNormal"),
        linksGilt = AurenReihe("anzeige", "aurenBuffs"),
        rechts = F.Knopf(rechtsFach, "Diesen Zauber entfernen",
            D.Unter.ZielWeg, Halb),
        rechtsGilt = function()
            return AurenReihe("anzeige", "aurenBuffs")()
                and D.Unter.Gewaehlt() ~= nil
        end})

    Reihe("aurenBild", {hoehe = 24,
        links = F.Liste(rechtsFach, "Darstellung", D.Unter.Werte,
            function() return D.Unter.Lesen("darstellung") end,
            function(wert) D.Unter.Schreiben("darstellung", wert) end,
            Halb),
        linksGilt = AurenReihe("anzeige", "aurenBuffs"),
        rechts = F.Farbe(rechtsFach, "Farbe der Darstellung",
            D.Unter.Farbe,
            function(r, g, b, a) D.Unter.Schreiben("farbe", {r, g, b, a}) end,
            Halb),
        rechtsGilt = AurenReihe("anzeige", "aurenBuffs")})

    -- DER STAND: was schon eingerichtet ist, mit Farbfeld.
    Reihe("aurenUnterStand", {hoehe = 34,
        links = F.Hinweis(rechtsFach, D.Unter.StandText),
        linksGilt = AurenReihe("anzeige", "aurenBuffs")})

    -- Die Hinweiszeile "aurenBildHinweis" ist seit 0.120.0 weg: was sie sagte,
    -- steht im Info-Symbol des Feldes daneben (Oberflaeche/Hilfetexte).

    -- Lasche "Filter". Die Überschrift ist für alle drei Quellen
    -- dieselbe; WAS darunter steht, hängt an der Quelle.
    Reihe("aurenFilterKopf", {hoehe = 20,
        links = F.Ueberschrift(rechtsFach, "Filter"),
        linksGilt = AurenReihe("filter")})

    Reihe("aurenGrenzen", {hoehe = 46,
        links = HakenFeld(rechtsFach, "Nur eigene", "nurEigene", Halb),
        linksGilt = AurenReihe("filter", "aurenBuffs"),
        -- 0 heißt unbegrenzt -- darum steht es in der Beschriftung.
        rechts = ZahlRegler(rechtsFach, "Höchstzahl (0 = alle)",
            "maxZahl", Halb, 0),
        rechtsGilt = AurenReihe("filter", "aurenBuffs", "aurenDebuffs",
            "aurenDefensiv", "aurenExtern", "aurenBoss")})

    -- NUR DAUERBUFFS (0.95.0): gelernt, nicht getippt -- siehe
    -- Module/Auren. Die Zahl steht in der Beschriftung, weil sie die
    -- ganze Regel ist.
    Reihe("aurenDauer", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Nur Dauerbuffs (ab 5 Minuten)",
            "dauerbuffs", RechtsInhalt),
        linksGilt = AurenReihe("filter", "aurenBuffs")})

    -- ZWEI FELDER UND NICHT EINES, jedes dort, wo seine Karte erlaubt
    -- ist: includeSpellIDs taugt nur auf hilfreichen Auren,
    -- excludeSpellIDs auch auf Schwaechungen (aber nur für
    -- NeverSecret-Lärm). Die Begründung steht in Module/Auren.lua.
    Reihe("aurenKennungen", {hoehe = 24,
        links = F.Feld(rechtsFach, "Nur diese Kennungen",
            function() return Lesen("kennungen", "") end,
            function(wert) Schreiben("kennungen", wert) end,
            VORSCHLAEGE_KENNUNG, RechtsInhalt),
        linksGilt = AurenReihe("filter", "aurenBuffs")})

    -- WOFUER MAN DIESES FELD BRAUCHT (0.51.0). Gemeldet: „im Kampf
    -- werden die Buffs (Ausdauer usw.) ausgeblendet“. Der Grund ist
    -- Blizzards Sortierung -- „Permanent auras sort after timed
    -- auras“ (AuraUtil.lua:211) --, und die Antwort ist ein zweiter,
    -- kleiner Indikator mit Kennungen. Der Satz steht HIER und nicht
    -- im Changelog, weil hier die Hand liegt, die ihn braucht.
    --
    -- Einzeilig: ein Hinweis bricht jenseits von sechzig Zeichen um.
    -- Die Hinweiszeile "aurenKennungenHinweis" ist seit 0.120.0 weg: was sie sagte,
    -- steht im Info-Symbol des Feldes daneben (Oberflaeche/Hilfetexte).

    -------------------------------------------------
    -- DIE BLOCKLISTE (0.102.0), für Buff- und Dauerbuff-Indikator.
    -- Zwei Listen statt eines Textfelds: die Namen LERNT Sana, niemand
    -- soll sie tippen. Die obere blendet einen gelernten Buff aus, die
    -- untere holt einen ausgeblendeten zurück -- und zeigt damit auch,
    -- was gerade geblockt ist. Ein Dauerbuff-Indikator bietet nur die
    -- langen Buffs an; kurze zeigt er ohnehin nicht.
    --
    -- Die Listen fragen ihre Einträge bei jedem Öffnen (F.Liste), also
    -- steht ein eben gelernter Buff ohne Neuaufbau darin.
    -------------------------------------------------
    -- EIN BAUSTEIN FÜR BEIDE NAMENSLISTEN (0.103.0): die Blockliste
    -- ("ausNamen") und die Ausnahmen von "nur eigene" ("auchFremde")
    -- sind dasselbe Bedienmuster über ein anderes Feld.
    local function NamenListen(feld, reiheDazu, textDazu, reiheWeg, textWeg)
        local function Gewaehlt()
            local A = S.module and S.module.auren
            local menge = A and A.Namensmenge and A.Namensmenge(Lesen(feld, "")) or nil
            local liste = {}
            for name in pairs(menge or {}) do liste[#liste + 1] = name end
            table.sort(liste)
            return liste, menge or {}
        end
        local function Ablegen(liste)
            table.sort(liste)
            Schreiben(feld, table.concat(liste, ";"))
        end
        Reihe(reiheDazu, {hoehe = 24,
            links = F.Liste(rechtsFach, nil,
                function()
                    local _, menge = Gewaehlt()
                    local liste = {}
                    local nurDauer = Lesen("dauerbuffs", false) == true
                    for _, name in ipairs(D.Unter.Namen(nurDauer)) do
                        if not menge[name] then
                            liste[#liste + 1] = {wert = name, text = name}
                        end
                    end
                    return liste
                end,
                function() return textDazu end,
                function(wert)
                    if type(wert) ~= "string" or wert == "" or wert:find(";", 1, true) then return end
                    local liste, menge = Gewaehlt()
                    if menge[wert] then return end
                    liste[#liste + 1] = wert
                    Ablegen(liste)
                end,
                RechtsInhalt),
            linksGilt = AurenReihe("filter", "aurenBuffs")})

        Reihe(reiheWeg, {hoehe = 24,
            links = F.Liste(rechtsFach, nil,
                function()
                    local liste = {}
                    for _, name in ipairs((Gewaehlt())) do
                        liste[#liste + 1] = {wert = name, text = name}
                    end
                    return liste
                end,
                function() return textWeg end,
                function(wert)
                    local alt = Gewaehlt()
                    local liste = {}
                    for _, name in ipairs(alt) do
                        if name ~= wert then liste[#liste + 1] = name end
                    end
                    if #liste ~= #alt then Ablegen(liste) end
                end,
                RechtsInhalt),
            linksGilt = AurenReihe("filter", "aurenBuffs")})
    end

    Reihe("aurenNamenSuche", {hoehe = 24,
        links = F.Feld(rechtsFach, "Buff suchen", D.Unter.SucheLesen,
            D.Unter.SucheSetzen, nil, Halb),
        linksGilt = AurenReihe("filter", "aurenBuffs"),
        rechts = F.Haken(rechtsFach, "Nur Zauber meiner Klasse",
            D.Unter.KlasseLesen, D.Unter.KlasseSetzen, Halb),
        rechtsGilt = AurenReihe("filter", "aurenBuffs")})

    NamenListen("ausNamen", "aurenBlocken", "Buff ausblenden",
        "aurenFreigeben", "Ausgeblendeten Buff wieder zeigen")

    -- AUSNAHMEN VON "NUR EIGENE" (0.103.0): diese Buffs zeigt der
    -- Indikator auch, wenn ein anderer sie gewirkt hat. Ohne den Haken
    -- "Nur eigene" zeigt er ohnehin alles; die Listen stehen trotzdem
    -- da -- eine Reihe, die mit einem Haken kommt und geht, sucht man.
    NamenListen("auchFremde", "aurenFremdDazu", "Buff auch von anderen zeigen",
        "aurenFremdWeg", "Buff wieder nur von mir zeigen")

    Reihe("aurenAusKennungen", {hoehe = 24,
        links = F.Feld(rechtsFach, "Diese Kennungen aus",
            function() return Lesen("ausKennungen", "") end,
            function(wert) Schreiben("ausKennungen", wert) end,
            VORSCHLAEGE_KENNUNG, RechtsInhalt),
        linksGilt = AurenReihe("filter", "aurenDebuffs")})

    -- Die sechs Entfernarten, zwei je Reihe. Nur auf "Entfernbar":
    -- dort gehen sie als includeDispelTypes in den Platz.
    local nurEntfernbar = AurenReihe("filter", "aurenEntfernbar")
    for i = 1, #ENTFERN_ARTEN, 2 do
        local eins, zwei = ENTFERN_ARTEN[i], ENTFERN_ARTEN[i + 1]
        Reihe("aurenEntfern" .. math.floor((i + 1) / 2), {hoehe = 24,
            links = EntfernHaken(rechtsFach, eins.text, eins.feld,
                eins.art, Halb),
            linksGilt = nurEntfernbar,
            rechts = zwei and EntfernHaken(rechtsFach, zwei.text, zwei.feld,
                zwei.art, Halb) or nil,
            rechtsGilt = nurEntfernbar})
    end

    -- DIE FLUT (0.40.0): "für dispell noch eine Einfaerbung des
    -- Rahmens, am besten ein Gradient". Haken und Stärke in EINER
    -- Reihe, weil es zwei Teile einer Frage sind -- und direkt unter
    -- den Arten, deren Farbe sie trägt.
    --
    -- HÖHE 46 und nicht 24: in der Reihe steht ein Regler, und der
    -- ist höher als ein Haken (dieselbe Zahl wie bei "aurenMasse").
    -- Verrechnet man sich hier, fängt es der Hoehenlauf.
    Reihe("aurenFlut", {hoehe = 46,
        links = HakenFeld(rechtsFach, "Unitframe einfärben", "flut", Halb,
            ProbeNachziehen),
        linksGilt = nurEntfernbar,
        rechts = ZahlRegler(rechtsFach, "Stärke", "flutStaerke", Halb, 70,
            ProbeNachziehen),
        rechtsGilt = nurEntfernbar})

    -- DAS SYMBOL BLINKT (0.168.23): "bei den bannbaren Debuffs noch
    -- eine Blinkoption einbauen fürs Icon". Eine eigene Reihe unter
    -- der Einfärbung; gespielt wird die Animation von Blizzard
    -- (Module/Auren.lua, BlinkGruppe).
    Reihe("aurenBlinken", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Symbol blinkt", "blinken", Halb,
            ProbeNachziehen),
        linksGilt = nurEntfernbar})

    -- TEMPO UND TIEFE DES BLINKENS (0.168.25: "das einstellbar
    -- machen"). Zwei Regler nebeneinander unter dem Haken.
    Reihe("aurenBlinkMasse", {hoehe = 46,
        links = ZahlRegler(rechtsFach, "Blinkdauer", "blinkDauer", Halb, 9,
            ProbeNachziehen),
        linksGilt = nurEntfernbar,
        rechts = ZahlRegler(rechtsFach, "Blinktiefe", "blinkTiefe", Halb, 85,
            ProbeNachziehen),
        rechtsGilt = nurEntfernbar})

    -- DIE SPIELART DER EINFAERBUNG (0.65.0). Verlangt war "den ganzen
    -- Frame mit einer Farbe und eingestellter Opazitaet ODER ein
    -- Gradient aehnlich der Glanzkante" -- also beides zur Wahl.
    --
    -- EINE AUSWAHL UND KEIN ZWEITER HAKEN: es sind zwei Spielarten
    -- EINER Einfaerbung, nicht zwei Einfaerbungen. Zwei Haken liessen
    -- sich beide setzen, und dann muesste irgendwo stehen, welcher
    -- gewinnt -- eine Frage, die niemand stellen sollte.
    --
    -- DIE STAERKE DARUEBER IST BEI BEIDEN DIE OPAZITAET. Beim Verlauf
    -- multipliziert sie die Rampe, bei der Flaeche steht sie allein.
    -- Darum braucht die flache Spielart keinen eigenen Regler.
    -- HOEHE 46 UND NICHT 24, seit 0.65.2: rechts steht jetzt ein
    -- Regler, und der ist hoeher als eine Auswahlliste (dieselbe Zahl
    -- wie bei "aurenFlut" darueber). Verrechnet man sich hier, faengt
    -- es der Hoehenlauf.
    Reihe("aurenFlutArt", {hoehe = 46,
        links = Auswahl(rechtsFach, "Einfärbung", "flutArt",
            {verlauf = "Verlauf", flach = "Fläche"}, Halb),
        linksGilt = nurEntfernbar,
        -- DIE REICHWEITE (0.65.2): "der Gradient sollte intensiver
        -- und groesser sein, schoen waere wenn der Regler mehr
        -- Intensitaet moeglich macht". Die Staerke daneben konnte das
        -- nicht leisten -- sie deckt bei 100 unten schon voll, und
        -- oben bleibt die Rampe trotzdem bei null. Dieser Regler sagt,
        -- WIE WEIT die Rampe nach oben reicht.
        --
        -- NEBEN DER AUSWAHL UND NICHT NEBEN DER STAERKE: er gehoert
        -- zur Spielart "Verlauf" -- bei einer flachen Einfaerbung gibt
        -- es nichts zu reichen, dort deckt ohnehin alles gleich.
        rechts = ZahlRegler(rechtsFach, "Reichweite", "flutHoehe", Halb,
            0, ProbeNachziehen),
        rechtsGilt = nurEntfernbar})

    -- DIE ART AUF DEM TEMPLATE DURCHSCHALTEN (0.65.0)
    --
    -- Gemeldet: "hier moechte ich einen Testmodus der anzeigt wie
    -- Magie, Krankheit, Fluch usw. auf dem Template aussehen wenn ein
    -- Debuff anliegt."
    --
    -- AUF DEM TEMPLATE, also in der Vorschau links -- nicht auf den
    -- Gruppenknoepfen, das ist der Knopf darunter. Bis 0.64.0 stand
    -- dort ein graues Kaestchen; jetzt steht dort das echte Bild in
    -- der echten Artfarbe, und dieser Knopf schaltet weiter.
    --
    -- DIE BESCHRIFTUNG IST EINE FUNKTION und nennt die Art, die
    -- GERADE zu sehen ist -- wie beim Probeknopf darunter. Ein Knopf,
    -- der immer "weiter" hiesse, liesse offen, was man ansieht.
    Reihe("aurenVorschauArt", {hoehe = 24,
        links = F.Knopf(rechtsFach, function()
                local p = Probe()
                local teil = GewaehltesTeil()
                local art = nil
                if p and type(p.VorschauArt) == "function" then
                    art = W.Ruf(p.VorschauArt, teil)
                end
                return "Zeigt: " .. tostring(art or "?")
            end,
            function()
                local p = Probe()
                if p and type(p.VorschauWeiter) == "function" then
                    W.Gelingt(p.VorschauWeiter, GewaehltesTeil())
                end
                -- Beides: die Vorschau neu bauen (sie liest die Art
                -- beim Fuellen) und die Beschriftung umspringen
                -- lassen. VorschauBauen und nicht Auffrischen: die
                -- Art steckt im Fuellen, nicht in der Geometrie.
                VorschauBauen()
                F.Alles(rechtsFach)
            end, Halb),
        linksGilt = nurEntfernbar})

    -- DIE PROBE AUF DEM RAHMEN (0.39.0). Der zweite gemeldete Grund:
    -- die Wirkung ist unsichtbar, bis im Schlachtzug jemand einen
    -- entfernbaren Debuff hat. Der Knopf legt Sanas eigene Grafiken an
    -- die Stelle des Platzes, in der eingestellten Größe -- was man
    -- sieht, ist das, was im Kampf erscheint.
    --
    -- DIE BESCHRIFTUNG IST EINE FUNKTION: F.Knopf frischt sie auf
    -- (Oberflaeche/Fenster.lua, Jetzt()), der Knopf sagt also selbst,
    -- in welchem Zustand er ist. Ein Knopf, der immer "Probe" heißt,
    -- liesse offen, ob sie läuft.
    Reihe("aurenDispelProbe", {hoehe = 24,
        links = F.Knopf(rechtsFach, function()
                local p = Probe()
                if p and type(p.Laeuft) == "function" and p.Laeuft() then
                    return "Probe beenden"
                end
                return "Probe auf dem Unitframe"
            end,
            function()
                local p = Probe()
                if p and type(p.Umschalten) == "function" then
                    W.Gelingt(p.Umschalten)
                end
                -- Die Seite neu holen, damit die Beschriftung umspringt.
                F.Alles(rechtsFach)
            end, Halb),
        linksGilt = nurEntfernbar})

    -- DIE REIHE "Randfarbe" IST SEIT 0.168.3 WEG. Sie stand bei Debuffs
    -- und beim Platz "Entfernbar" auf dem Feld "farbe" -- und wirkte
    -- nie: Module/Auren nimmt die Farben des Dispelbilder-Moduls
    -- (eine je Art), und das ist immer geladen. Eine Aura ohne
    -- Entfernart bekommt gar keinen Rand. Der Rückfall auf "farbe" in
    -- Module/Auren bleibt für einen Client ohne das Modul.

    -- WELCHE FARBE GEWINNT (0.39.0). Der vierte gemeldete Grund: das
    -- Zusammenspiel von Haken, Randfarbe und Grafik war unklar. KURZ
    -- hier -- ein Hinweis bricht jenseits von 60 Zeichen um --, ganz
    -- in /sana dispel.
    Reihe("aurenDispelFarbhinweis", {hoehe = 32,
        links = Hinweis(rechtsFach,
            "Artfarbe gewinnt. |cff66ccff/" .. tostring(S.BEFEHL)
            .. " dispel|r", RechtsInhalt),
        linksGilt = AurenReihe("filter", "aurenEntfernbar")})

    -- Lasche "Zeit": die drei Teile, die ein Aurenknopf zeigen kann.
    -- Jeder einzeln abschaltbar -- wirksam für NEU gebaute
    -- Aurenknoepfe, siehe AusstattenJe in Module/Auren.lua.
    Reihe("aurenZeitKopf", {hoehe = 20,
        links = F.Ueberschrift(rechtsFach, "Zeit und Stapel"),
        linksGilt = AurenReihe("zeit")})

    Reihe("aurenZeit", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Laufzeit", "laufzeit", Halb),
        linksGilt = AurenReihe("zeit"),
        rechts = HakenFeld(rechtsFach, "Stapelzahl", "stapel", Halb),
        rechtsGilt = AurenReihe("zeit")})

    Reihe("aurenWischer", {hoehe = 24,
        links = HakenFeld(rechtsFach, "Cooldownwischer", "wischer", Halb),
        linksGilt = AurenReihe("zeit"),
        -- Der schrumpfende Balken am unteren Rand (0.115.0); Farbe
        -- von der Lasche "Anzeige".
        rechts = HakenFeld(rechtsFach, "Laufzeit-Balken", "restBalken",
            Halb),
        rechtsGilt = AurenReihe("zeit", "aurenBuffs")})
end

-------------------------------------------------
-- Aufbau
--
-- F.Seite ruft das genau einmal, beim ersten Öffnen der Seite.
-------------------------------------------------
local function Aufbauen(inhalt)
    V = S.kern.vorlage
    I = S.rahmen.indikator
    A = S.kern.aussehen

    -- Lieber ein Hinweis als ein Fehler: fehlt eine der beiden Dateien
    -- in der Ladereihenfolge, ist das ein Fehler in der .toc und
    -- nirgends sonst.
    if not (V and type(V.FELDER) == "table" and type(V.Holen) == "function") then
        Hinweis(inhalt, "|cffff4040Kern/Vorlage.lua ist nicht geladen.|r")
        return
    end
    if not (I and type(I.Vorschau) == "function") then
        Hinweis(inhalt, "|cffff4040Rahmen/Indikator.lua ist nicht geladen.|r")
        return
    end

    if type(V.ARTEN) == "table" and type(V.ARTEN[1]) == "string" then
        vorlagenart = V.ARTEN[1]
    end

    seiteninhalt = inhalt
    local kopfReihe = KopfBauen(inhalt)
    -- WAS DIE KOPFREIHEN GEKOSTET HABEN, am Stapelmerker abgelesen und
    -- nicht gerechnet. Daraus und aus F.NutzHoehe() folgt, wie hoch
    -- die beiden Spalten sein dürfen -- siehe D.NutzHoehe.
    -- Die Titelzeile der Indikator-Tafel (0.104.0) steht zwischen den
    -- Kopfreihen und den Spalten und zählt zur Höhe darüber.
    kopfreihenHoehe = -(inhalt._sanaY or 0) + D.Tafel.KOPF + 4
        + D.Tafel.ABSTAND

    -- Der Hauptteil hängt unter der Kopfreihe und reicht bis an den
    -- unteren Rand. Zwei Punkte statt Größe: dann stimmt die Höhe
    -- auch, wenn das Fenster einmal anders bemessen wird.
    haupt = F.roh.Ohne("Frame", inhalt)
    P.Punkt(haupt, "TOPLEFT", kopfReihe, "BOTTOMLEFT", 0,
        -(LUFT + D.Tafel.KOPF + 4 + D.Tafel.ABSTAND))
    -- RECHTS DERSELBE EINZUG WIE LINKS (0.129.2). Gemeldet mit Bild:
    -- "die Breite der Kaesten ist nicht einheitlich". Bis hierher
    -- endete der Hauptteil bei -F.RAND und die Kopfreihen -- gerechnet
    -- aus der Seitenbreite -- zehn Einheiten weiter links; der Kasten
    -- um den Indikator war darum breiter als der um das Unitframe, und
    -- beide standen links naeher am Fensterrand als rechts. Jetzt
    -- rechnet die Seite mit der ganzen Fachbreite (seite.breiteDazu
    -- unten), und beide Kaesten haben links und rechts denselben
    -- Abstand.
    P.Punkt(haupt, "BOTTOMRIGHT", inhalt, "BOTTOMRIGHT", -EINZUG, LUFT)

    linksFach = F.roh.Ohne("Frame", haupt)
    -- Auch die linke Spalte setzt ihre Knoepfe selbst (von unten nach
    -- oben, siehe Setzen in LinksBauen).
    if F.LegtSelbst then F.LegtSelbst(linksFach) end
    P.Punkt(linksFach, "TOPLEFT", haupt, "TOPLEFT", 0, 0)
    P.Punkt(linksFach, "BOTTOMLEFT", haupt, "BOTTOMLEFT", 0, 0)
    P.Breite(linksFach, LINKS_BREITE)

    -- DIE RECHTE SPALTE ROLLT (0.24.0).
    --
    -- Der Grund steht im Fehlerbericht des Nutzers: "die letzte Zeile
    -- geht über das Fenster hinaus". Die Spalte braucht für die Art
    -- "Symbol" 364 Einheiten, und was uebrig bleibt, hängt an allem,
    -- was darüber liegt -- der Kopfreihe, der Lupenreihe, der
    -- Beschreibung der Seite. Bis 0.23.0 stand dagegen eine
    -- ABGESCHRIEBENE Zahl in Pruefung/designer_dry.lua (NUTZBAR =
    -- 372), die beim Wachsen der Kopfreihe still falsch wurde: der
    -- Lauf blieb grün, das Fenster lief über.
    --
    -- Mit einem Rollfach ist die Frage nicht mehr zu stellen. So
    -- löst es Blizzard in der eigenen Optionsliste
    -- (Blizzard_SettingsList.lua, WowScrollBox + MinimalScrollBar) und
    -- so löst es der eigene Vorgänger für dieselbe Seite
    -- (dort,
    -- CreateScrollFrame(settingsFrame)).
    --
    -- DER HALTER WIRD SELBST VERANKERT, darum ohne höhe: er spannt
    -- sich wie die alte Spalte zwischen Ober- und Unterkante von
    -- haupt, und Nachmessen() holt die Sichthoehe von dort.
    --
    -- DIE BREITE IST EINE FUNKTION, seit 0.57.0: F.Rollfach gibt sie
    -- an F.Nutzbreite weiter, und das fragt sie bei jedem Nachziehen
    -- neu -- die Spalte waechst damit mit dem Fenster.
    rechtsFach, rechtsHalter = F.Rollfach(haupt, nil, RechtsBreite)
    -- DIESE SPALTE LEGT IHRE REIHEN SELBST (Umlegen): der Stapel der
    -- Bausteine darf sie beim Ziehen am Fenster nicht neu legen
    -- (F.Neustapeln, 0.90.1) -- sonst stuenden die Bedienelemente
    -- wieder untereinander, wie sie beim Bauen vorlaeufig hingen.
    if F.LegtSelbst then F.LegtSelbst(rechtsFach) end
    P.Punkt(rechtsHalter, "TOPLEFT", linksFach, "TOPRIGHT", SPALTE_LUFT, 0)
    P.Punkt(rechtsHalter, "BOTTOMLEFT", linksFach, "BOTTOMRIGHT", SPALTE_LUFT, 0)

    -- DIE BREITE SETZT DAS FACH SELBST, seit 0.47.1. Hier standen
    -- zwei Zeilen, die ihm die SPALTENbreite gaben -- also zwanzig
    -- Einheiten mehr, als sein Sichtfenster hat. F.Rollfach
    -- schreibt sie jetzt beim Anlegen, und zwar als einzige Stelle.
    --
    -- UND SEIT 0.57.0 AUCH DIE DES HALTERS. Hier stand noch ein
    -- P.Breite(rechtsHalter, RECHTS_BREITE) -- dieselbe Zahl, die
    -- F.Rollfach seinem Halter in derselben Bemessung schon gibt
    -- (P.Breite(halter, b)). Als Zahl fiel das nicht auf; als
    -- Rechnung waere es die zweite Wahrheit gewesen, die beim Ziehen
    -- stehen bleibt.

    -- DIE SCHWEBENDE VORSCHAU, vor den beiden Spalten: VorschauBauen
    -- (im Auffrischen am Ende) braucht den Anker schon. Sie hängt
    -- NICHT in linksFach -- siehe DIE VORSCHAU SCHWEBT.
    D.Tafel.Bauen(inhalt, haupt, linksFach)

    VorschauFachBauen()
    -- Der rote Rand an den echten Unitframes folgt der Sichtbarkeit
    -- des Ankers (siehe D.Rand). Beim Bauen ist die Seite offen.
    if vorschauAnker then
        vorschauAnker:SetScript("OnShow", function() D.Rand.Oeffnen(true) end)
        vorschauAnker:SetScript("OnHide", function() D.Rand.Oeffnen(false) end)
    end
    D.Rand.offen = true

    LinksBauen()
    -- DIE INFO-SYMBOLE (0.117.0): die Bausteine fragen F.Info nach
    -- einem Text zu ihrer Beschriftung, und F.hilfeSeite sagt, in
    -- welcher Tabelle von Oberflaeche/Hilfetexte.lua gesucht wird.
    -- Danach wieder nil -- eine andere Seite, die später gebaut wird,
    -- soll nicht die Texte des Designers bekommen.
    F.hilfeSeite = "designer"
    RechtsBauen()
    -- Sechs Listen tragen ihren Text IN sich und haben keine
    -- Beschriftung; ihnen wird der Schlüssel hier gereicht.
    for reihe, seiten in pairs(D.INFO_OHNE_MARKE) do
        local r = reiheNachName[reihe]
        if r then
            if seiten.links then F.Info(r.links, seiten.links) end
            if seiten.rechts then F.Info(r.rechts, seiten.rechts) end
        end
    end
    F.hilfeSeite = nil

    -- NACH EINER BREITENAENDERUNG MUSS UMLEGEN NOCH EINMAL LAUFEN.
    -- F.BreitenNachziehen macht jeden Baustein neu breit, aber es
    -- schiebt keinen: der x-Versatz der rechten Haelfte ist HalbX(),
    -- und den hat Umlegen beim Legen verbraucht. Ohne diese Anmeldung
    -- waere die rechte Haelfte nach dem Ziehen breiter, stuende aber
    -- noch an der Stelle von gestern -- und ueberdeckte die linke.
    --
    -- ERST HIER, NACH RechtsBauen: F.BreitenNachziehen laeuft in der
    -- Reihenfolge der Anmeldungen, und Umlegen will die neuen Breiten
    -- schon vorfinden.
    F.Bemessung(nil, nil, nil, Umlegen)

    -- EINE GEERBTE VORLAGE WIRD GEZEIGT, ABER NICHT BEARBEITET,
    -- seit 0.16.0.
    --
    -- V.Hinzufuegen, V.Entfernen, V.Setzen, V.Verschieben und
    -- V.MassSetzen verweigern dort schon (Kern/Vorlage.lua) -- die
    -- Sperre hier ist das, was der Nutzer SIEHT: vier Knöpfe und
    -- zwei Regler, die grau sind, statt Knöpfe, die nichts tun.
    --
    -- DREI FAECHER, weil die Bausteine in drei Staepeln hängen: die
    -- Kopfreihe im Seiteninhalt, die vier Knöpfe in linksFach, die
    -- Eigenschaften in rechtsFach. Die Vorlagenauswahl und die
    -- Indikatorenliste bleiben bedienbar (F.KeineSperre bzw. rohe
    -- Knöpfe, die nur auswaehlen) -- ansehen muss man eine geerbte
    -- Vorlage können.
    --
    -- Das ZIEHEN auf der Vorschau braucht keine eigene Sperre: es
    -- endet in V.Setzen, und Ablegen baut danach neu auf, "komme was
    -- wolle" -- der Griff springt also an seinen Platz zurück.
    local function Erbgesperrt()
        if type(V) ~= "table" or type(V.Geerbt) ~= "function" then
            return false
        end
        return V.Geerbt(vorlagenart) and true or false
    end
    F.SperrenAlle(inhalt, Erbgesperrt)
    F.SperrenAlle(linksFach, Erbgesperrt)
    F.SperrenAlle(rechtsFach, Erbgesperrt)

    gebaut = true
    D.haupt = haupt
    D.linksFach = linksFach
    D.rechtsFach = rechtsFach
    -- Die beiden Rollfachhalter nach außen: Pruefung/designer_dry.lua
    -- misst daran, dass die Spalte ihre Höhe wirklich meldet und dass
    -- der Balken an der GRENZE erscheint -- nicht, dass sie "passt".
    D.rechtsHalter = rechtsHalter
    D.listeHalter = listeHalter

    ErstenWaehlen()
    Auffrischen()
end

-- Erst in die Liste der Seiten, gebaut wird beim ersten Öffnen. Hier
-- entsteht noch kein einziges Rahmenobjekt.
-- KURZ GEHALTEN, und das ist gemessen: die Kopfzeile der Seite misst
-- seit 0.24.0 ihre Beschreibung (Oberflaeche/Fenster.KopfNachmessen),
-- und was sie mehr nimmt, fehlt den beiden Spalten. Der obige Text
-- stand in 0.23.0 auf vier Zeilen -- das waren 8 Einheiten weniger
-- für alles darunter, und die Seite erklärt sich ohnehin selbst:
-- das Greifband ist blau, die Lupe heißt Lupe.
-- DER SATZ ZUR RICHTUNG STEHT HIER, weil er immer sichtbar sein muss:
-- die Hinweisreihe der rechten Spalte zeigt sich nur ohne Auswahl, und
-- gefragt ist die Richtung gerade dann, wenn einer gewählt ist und man
-- "Hoch"/"Runter" drückt. Seit 0.56.0 schichtet die Liste: oben liegt
-- vorn, und ohne diesen Satz muss man es ausprobieren.
D.seite = F.Seite(SCHLUESSEL, "Designer",
    "Jedes Unitframe hat sein eigenes Template. Links die Indikatoren,"
    .. " rechts deren Eigenschaften; in der schwebenden Vorschau"
    .. " lässt sich jeder mit der Maus an seinen Platz ziehen."
    .. " Oben in der Liste liegt vorn -- \"Runter\" schiebt einen"
    .. " Indikator hinter die anderen, etwa die Gesundheitsleiste.",
    Aufbauen)
-- Die Seite nutzt die ganze Fachbreite (siehe Aufbauen, 0.129.2).
if type(D.seite) == "table" then
    D.seite.breiteDazu = F.FACH_LUFT or 0
    if type(D.seite.inhalt) == "table" then
        D.seite.inhalt._sanaBreite = F.InhaltBreite() + D.seite.breiteDazu
    end
end

-------------------------------------------------
-- Hörer auf Vorlagenänderungen
--
-- Damit die Seite auch dann stimmt, wenn jemand anderes die Vorlage
-- ändert (ein eingelesenes Profil, /sana vorlagen richten). Eigene
-- Änderungen gehen hier NICHT durch: ein volles Auffrischen mitten im
-- Ziehen eines Reglers würde ihn neu setzen.
-------------------------------------------------
local function Vorlagenwechsel(art)
    if eigeneAenderung then return end
    if not gebaut then return end
    if art ~= nil and art ~= vorlagenart then return end
    Auffrischen()
end

if S.kern.vorlage and type(S.kern.vorlage.Horchen) == "function" then
    S.kern.vorlage.Horchen(Vorlagenwechsel)
end

-------------------------------------------------
-- Nach außen
-------------------------------------------------
function D.Gewaehlt()
    return gewaehlt
end

-- EIN TEMPLATE GIBT ES NICHT MEHR (0.130.0): ein eigenes Fenster wurde
-- geloescht. Steht der Designer gerade darauf, wechselt er auf das
-- erste Template -- sonst zeigte er eine Vorlage, die V.Holen nicht
-- mehr herausgibt.
function D.Vergessen(art)
    if vorlagenart ~= art then return false end
    vorlagenart = (V and type(V.ARTEN) == "table" and V.ARTEN[1]) or "spieler"
    D.Stufe.jetzt = nil
    gewaehlt = nil
    if rechtsFach then
        ErstenWaehlen()
        Auffrischen()
    end
    return true
end

function D.Vorlagenart()
    return vorlagenart
end

-- DAS PROFIL HAT GEWECHSELT (0.147.0). Das Template, auf dem der
-- Designer steht, gibt es im neuen Profil vielleicht nicht (ein eigenes
-- Fenster), die Stufe vielleicht nicht (kein eigenes Profil bis 25),
-- den gewaehlten Indikator vielleicht nicht. Dann auf das Erste --
-- sonst zeigte er etwas, das V.Holen nicht mehr herausgibt.
function D.ProfilGewechselt()
    local da = false
    for _, art in ipairs((V and type(V.ARTEN) == "table") and V.ARTEN or {}) do
        if art == vorlagenart then da = true end
    end
    if not da then
        D.Vergessen(vorlagenart)
        return true
    end
    if D.Stufe.jetzt ~= nil and not (type(V.StufeEigen) == "function"
        and V.StufeEigen(D.Stufe.jetzt)) then
        D.Stufe.jetzt = nil
    end
    if not rechtsFach then return false end
    if gewaehlt ~= nil and not V.Finden(vorlagenart, gewaehlt) then
        gewaehlt = nil
        ErstenWaehlen()
    end
    Auffrischen()
    return true
end

-- Wo der Anker steht und ob er geklemmt werden konnte. Nur zum Lesen,
-- wie D.Gewaehlt -- der Trockenlauf rechnet damit nach, ob der Riegel
-- getragen hat.
-- Nach außen, damit ein Trockenlauf die Lupe von Hand stellen und
-- lesen kann -- der Regler allein wäre nur über die Oberfläche zu
-- treffen, und dann maesse man die Oberfläche und nicht die Rechnung.
D.LUPE_MIN = LUPE_MIN
D.LUPE_MAX = LUPE_MAX
D.LUPE_SCHRITT = LUPE_SCHRITT
D.LupeLesen = LupeLesen
D.LupeSetzen = LupeSetzen
D.RASTER_MAX = D.Ra.MAX
D.RasterLesen = D.Ra.Lesen
D.RasterSetzen = D.Ra.Setzen
D.EinrastenLesen = D.Ra.EinrastenLesen
D.EinrastenSetzen = D.Ra.EinrastenSetzen
D.Einrasten = D.Ra.Einrasten
D.RasterZeichnen = D.Ra.Zeichnen
function D.RasterLinien() return D.Ra.rahmen and D.Ra.rahmen.sanaLinien or 0 end

function D.Anker()
    return ankerX, ankerY, ankerPasst
end

-- Wie hoch die LINKE Spalte wirklich baut: von der Oberkante des
-- Faches bis zur Unterkante des tiefsten Stücks darin.
--
-- GEMESSEN UND NICHT GERECHNET, und das ist dieselbe Lehre, die
-- F.Hinweis erzwungen hat: eine Rechnung im Kommentar verschiebt sich
-- bei der nächsten Zeile, eine Messung nicht. Bis 0.17.0 wurde nur
-- die RECHTE Spalte gemessen -- die linke war die ganze Zeit
-- ungeprüft, und genau in sie kommt jetzt der Katalog.
-- DIE NUTZBARE HÖHE DER BEIDEN SPALTEN -- gemessen an beiden Enden
-- und nirgends abgeschrieben.
--
-- Bis 0.23.0 stand dafür NUTZBAR = 372 in Pruefung/designer_dry.lua,
-- eine Zahl aus 0.17.0. Als die Lupenreihe in 0.23.0 dazukam, nahm sie
-- 54 Einheiten weg -- die 372 blieben, der Lauf blieb grün, und im
-- Spiel lief die letzte Zeile aus dem Fenster. Genau diesen
-- Fehlerbericht hat der Nutzer geschickt.
--
-- Beide Summanden sind Messungen: F.NutzHoehe() kennt die Kopfzeile
-- der Seite samt ihrer Beschreibung (Oberflaeche/Fenster.KopfNachmessen),
-- und kopfreihenHoehe ist der Stapelmerker nach KopfBauen.
function D.NutzHoehe()
    local seite = (type(F.NutzHoehe) == "function") and F.NutzHoehe() or 440
    return seite - kopfreihenHoehe - LUFT
end

function D.LinksHoehe()
    if not linksFach then return 0 end
    local oben = W.Zahl(W.Ruf(linksFach.GetTop, linksFach))
    if not oben then return 0 end
    local tiefste = oben
    local function Messen(f)
        if not f then return end
        local u = W.Zahl(W.Ruf(f.GetBottom, f))
        if u and u < tiefste then tiefste = u end
    end
    -- vorschauFach steht hier NICHT mehr: es hängt seit 0.21.0 am
    -- Anker und nicht in linksFach. Stuende es noch da, maesse
    -- D.LinksHoehe eine Spalte, die es nicht gibt -- und zwar eine,
    -- deren Höhe vom Ort der schwebenden Vorschau abhängt.
    -- DEN HALTER und nicht listeFach: seit 0.24.0 liegt die Liste in
    -- einem Rollfach, und ihr INHALT darf höher sein als die Spalte
    -- -- genau dafür ist er da. Wer ihn misst, misst die Zahl der
    -- Indikatoren und nicht die Höhe der Spalte.
    Messen(listeHalter)
    -- Die vom Baukasten angemeldeten Halter: die Katalogliste und die
    -- drei Knöpfe. Über die angemeldete Liste und nicht über
    -- GetChildren -- genau das Hineingreifen in die Struktur, das
    -- Oberflaeche/Fenster.lua abgeschafft hat.
    for _, h in ipairs(linksFach._sanaBausteine or {}) do Messen(h) end
    return oben - tiefste
end

function D.Bericht()
    local z = {}
    if not gebaut then
        z[#z + 1] = "noch nicht gebaut (die Seite baut beim ersten Öffnen)"
    end
    z[#z + 1] = string.format("Vorlage: %s, %s x %s",
        tostring(vorlagenart), tostring(MassLesen("breite", nil)),
        tostring(MassLesen("hoehe", nil)))
    z[#z + 1] = "gewählt: " .. tostring(gewaehlt)

    local e = Eintrag()
    z[#z + 1] = "Art des Gewählten: "
        .. (e and Wort(ART_NAME, e.art) or "--")
        .. ", Inhalt: " .. (e and Wort(QUELLE_NAME, e.quelle) or "--")

    z[#z + 1] = string.format(
        "Vorschau: %d Teile, %d Griffe, Lupe %.2f (1 ist Originalgroesse)",
        #teile, #griffe, LupeLesen())
    z[#z + 1] = string.format("Raster: %s, Einrasten %s, %d Linien",
        D.Ra.Lesen() > 0 and tostring(D.Ra.Lesen()) or "aus",
        D.Ra.EinrastenLesen() and "an" or "aus", D.RasterLinien())
    -- WO DER ANKER STEHT, und ob er geklemmt ist. Wer "ich sehe die
    -- Vorschau nicht" meldet, hat sie vielleicht in eine Ecke gezogen
    -- -- und wer einen 600 x 600 großen Knopf legt, soll hier lesen,
    -- warum sie aus dem Bild ragt.
    z[#z + 1] = string.format("Anker (%s): %s / %s%s",
        tostring(vorlagenart),
        ankerX and tostring(math.floor(ankerX + 0.5)) or "--",
        ankerY and tostring(math.floor(ankerY + 0.5)) or "--",
        ankerPasst and ""
            or " -- groesser als der Bildschirm: nicht geklemmt, nur das"
               .. " Greifband bleibt im Bild")
    z[#z + 1] = string.format("Liste: %d von %d Zeilen (%d Indikatoren)",
        zeilenZahl, #Liste(), #Liste())

    -- Die Höhe, die Umlegen zuletzt gebraucht hat. Sie MUSS unter die
    -- nutzbare Höhe passen -- es gibt keinen Rollbalken.
    z[#z + 1] = string.format("Eigenschaften: %d Einheiten hoch", reihenHoehe)
    -- WELCHE LASCHE offen ist. Nur für die fünfte Art von Belang, und
    -- genau darum steht sie hier: wer "die Seite zeigt nichts" meldet,
    -- hat vielleicht die Lasche "Zeit" offen.
    z[#z + 1] = "Lasche: " .. tostring(lasche)
        .. (IstAuren() and "" or " (gilt nur für Aurenindikatoren)")
    z[#z + 1] = string.format("linke Spalte: %d Einheiten hoch",
        D.LinksHoehe())

    local taugt = 0
    for _, e in ipairs(KATALOG) do
        if KatalogTaugt(e) then taugt = taugt + 1 end
    end
    z[#z + 1] = string.format("Katalog: %d von %d Einträgen anlegbar",
        taugt, #KATALOG)
    if taugt < #KATALOG then
        local weg = {}
        for _, e in ipairs(KATALOG) do
            if not KatalogTaugt(e) then weg[#weg + 1] = e.name end
        end
        z[#z + 1] = "  nicht anlegbar (Quelle fehlt): "
            .. table.concat(weg, ", ")
    end

    local aus = {}
    for _, r in ipairs(reihen) do
        if r.links and not Gilt(r.linksGilt) then aus[#aus + 1] = "l" end
        if r.rechts and not Gilt(r.rechtsGilt) then aus[#aus + 1] = "r" end
    end
    z[#z + 1] = "ausgeblendete Bedienelemente: " .. #aus
    if #fehlende > 0 then
        z[#z + 1] = "Felder, die V.FELDER nicht hat: "
            .. table.concat(fehlende, ", ")
    end
    return z
end
