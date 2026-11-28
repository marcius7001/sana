--[[
Fenster: die Werkstatt.

Warum ein eigenes Fenster neben Blizzards Panel: das Settings-System
kennt drei Werttypen, kein Textfeld, keine Seiten, kein Ziehen und
Ablegen und keine Vorschau. Alles, was über einen Haken hinausgeht,
muss also hierher.

AUFBAU: links eine Seitenleiste, rechts der Inhalt. KEINE SEITE ROLLT.
Der Grund ist nicht Geschmack, sondern Messung am Vorbild: in einer
Rolle weiß niemand, wie viel noch kommt, und ein Bedienelement, das
halb unter dem Rand hängt, ist nicht zu treffen. Statt zu rollen wird
das Fenster groß genug und die Seiten werden mit F.Spalten
nebeneinander gelegt.

Seit dieser Fassung gibt es trotzdem EINEN Rollrahmen, und zwar als
BAUSTEIN: F.Rollfach(eltern, höhe). Das ist kein Widerruf des Satzes
oben -- der Inhalt einer Seite rollt weiter nicht, eine Seite, die über
die 440 nutzbaren Einheiten hinausläuft, bleibt ein Fehler. Gedacht ist
das Fach für den einen Platz, an dem eine Liste beliebig lang werden
kann (die Indikatorenliste des Designers), und dafür, dass die nächste
Seite, die es braucht, das Rollsystem nicht abschreiben muss.

SEIT 0.128.0 ROLLT EINE SEITE, DIE NICHT PASST (F.Roll). Auch das ist
kein Widerruf: in der Vorgabegroesse passt jede Seite, und die Messung
bleibt. Gerollt wird nur, wo sie nicht reicht -- im schmal gezogenen
Fenster, in dem die Texte in mehr Zeilen umbrechen.

    +==========================================================+
    |                        Sana 0.8.0                     [X] |
    +----------------------------------------------------------+
    |               |  Aussehen                                |
    |  Gruppe       |  <Beschreibung der offenen Seite>        |
    | [Aussehen  ]  | -----------------------------------------|
    |  Anordnen     |                                          |
    |  Designer     |   Inhalt der offenen Seite               |
    +==========================================================+

DIE OPTIK IST BLIZZARDS EINSTELLUNGSFENSTER, nicht das alte
Goldrahmenfenster. Belegt, nicht geraten -- die Quellen beider Clients
liegen nebeneinander und sagen dasselbe:

  * Der Rahmen ist SettingsFrameTemplate
    (Blizzard_Settings_Shared/[Family]/Blizzard_SettingsPanelTemplates.xml:4).
    Die Datei ist auf Forever und auf Midnight BYTE-GLEICH, und die
    Vorlage hat keine eigene <Size> -- sie trägt also jede Größe, die
    hier gesetzt wird. Sie bringt Bg (FlatPanelBackgroundTemplate),
    NineSlice (Layout ButtonFrameTemplateNoPortrait) und einen
    ClosePanelButton mit. Forever lädt [Family] als Mainline: in
    Blizzard_Settings_Shared.toc:35/36 wird [Family]\LanguagesOverrides
    für camelot AUSgeschlossen und [Game]\LanguagesOverrides
    EINgeschlossen, und im Ordner liegen nur Mainline/ und Camelot/ --
    Blizzard_SettingsPanelTemplates.xml liegt in Mainline/.

  * Die Seitenleiste ist NACHGEBAUT, nicht geerbt. Blizzards
    SettingsCategoryListTemplate ist zwar virtual, aber unbrauchbar:
    Blizzard_CategoryList.lua:4 hält ein Datei-Singleton
    "local g_selectionBehavior", und Zeile 260 im OnLoad weist es neu
    zu. Eine zweite Instanz würde Blizzards EIGENE Seitenleiste
    beschädigen. Genommen werden darum nur die Maße und die Atlanten
    aus Blizzard_CategoryList.xml:49-78 und .lua:48-63.
    (Aus demselben Grund fällt SettingsListTemplate weg:
    Blizzard_SettingsList.lua:25 ruft hart SettingsPanel:SelectCategory.)

  * Die Kopfzeile über dem Inhalt ist Blizzards SettingsListTemplate
    nachgemessen (Blizzard_SettingsList.xml:4-25): Titel
    GameFontHighlightHuge bei 7,-22, darunter der Atlas
    Options_HorizontalDivider.

  * Options_InnerFrame wird NICHT genommen. Blizzard setzt es mit
    useAtlasSize an einen festen Punkt (Blizzard_SettingsPanel.xml:11-15)
    -- es passt nur zu 920x724.

JEDE VORLAGE HAT EINEN RÜCKFALL, und jeder Atlas auch. Der Trockenlauf
fährt mit KARG=1 ganz ohne Blizzard-Vorlagen und mit keinAtlas ganz
ohne Atlanten; beides muss aufgehen. Ein Atlas, den es nicht gibt,
lässt SetAtlas die Fläche LEER und wirft nicht -- darum wird VORHER
gefragt (C_Texture.GetAtlasInfo), nicht hinterher geprüft.

Eltern ist UIParent, und zwar immer. In einen Rahmen, in den Spielwerte
geflossen sind, darf nichts von hier gehängt werden -- ein geheimer
Anker breitet sich die Ankerkette abwärts aus, und dann wirft schon ein
Vergleich. Was hier gerechnet wird, sind ausschliesslich eigene
Einstellungen und eigene Ausdehnungen.

Der Rahmen ist ungeschützt. StartMoving und StopMovingOrSizing sind
hier also auch im Kampf unbedenklich, anders als auf den Unit-Knöpfen;
der Umweg über Kern/Verschieben.lua ist nur für die gespeicherte
Position nötig.

TRAEGE in zwei Stufen. Beim Laden entsteht nur diese Tabelle und die
Seitenregistrierung -- kein einziges Rahmenobjekt. Der Rahmen entsteht
beim ersten Öffnen, der Inhalt einer Seite beim ersten Öffnen genau
dieser Seite.

JEDER BAUSTEIN KANN SICH AUFFRISCHEN. Das war die Lücke bis 0.5.0: die
Bausteine lasen ihren Wert einmal beim Bauen, und wer sie später neu
stellen wollte (der Designer bei jedem Wechsel des gewählten
Indikators), musste über GetChildren() in die Struktur dieser Datei
hineingreifen. Jetzt trägt jeder Halter sein halter.Auffrischen(), das
den Wert aus seinem eigenen lesen() neu holt.

Seiten trägt man mit F.Seite(schlüssel, titel, beschreibung, aufbauen)
nach. Designer, Auren- und Ressourcenmodul bringen eigene; sie müssen
diese Datei dafür nicht anfassen.
]]
local _, S = ...

S.oberflaeche = S.oberflaeche or {}
local F = {}
S.oberflaeche.fenster = F

local St = S.oberflaeche.stil
local A = S.kern.aussehen
local P = S.kern.pixel
local Sp = S.kern.speicher
local V = S.kern.verschieben
local W = S.kern.werte
-- Uebersetzen beim Zeigen (Kern/Sprache.lua). Als Funktion und nicht
-- als Verweis auf L.T: fehlt das Modul, bleibt alles deutsch.
local function Lz(text)
    local L = S.kern.sprache
    if L and L.T then return L.T(text) end
    return text
end

-------------------------------------------------
-- Maße. Konstanten, damit eine Seite, die selbst rechnen muss, nicht
-- raten muss -- der Designer legt eine Vorschau an und braucht die
-- nutzbare Breite.
-------------------------------------------------
local RAND = 12             -- Innenabstand
local ZEILE = 24            -- Höhe eines einzeiligen Bedienelements
local LUFT = 10             -- Luft zwischen zwei Spalten
local STUFE = 8             -- Luft zwischen zwei Elementen im Stapel
local EINZUG = 10           -- Einzug im Stapel, links

-------------------------------------------------
-- BLIZZARDS RASTER: was übernommen ist und was nicht
--
-- Belegt in BEIDEN Quellbäumen, je mit der Stelle. Die Zeilennummern
-- sind die von forever; auf retail stehen dieselben Werte, teils eine
-- Zeile früher (Blizzard_SettingControls.lua hat dort eine
-- <Script>-Zeile weniger).
--
-- ÜBERNOMMEN -- alles davon kostet KEINE senkrechte Höhe und ist
-- darum auf allen neun Seiten umsonst zu haben:
--
--   * Die Breite eines Knopfes: 200.
--     Blizzard_SettingControls.lua:924 (retail :834),
--     self.Button:SetWidth(200, 26). Sana deckelte bei 240.
--   * Die Breite eines Reglers: 250.
--     Blizzard_SettingControls.lua:695 (retail :656),
--     self.SliderWithSteppers:SetWidth(250).
--   * Die Breite einer Auswahlliste: 220.
--     Blizzard_SettingControls.lua:818 (retail :741),
--     self.Control.Dropdown:SetWidth(220).
--   * Die Schrift einer Gruppenüberschrift: GameFontHighlightLarge.
--     SettingsListSectionHeaderTemplate, Blizzard_SettingControls.xml:12
--     (retail :16), FontString parentKey="Title". Sana nahm
--     GameFontNormalLarge -- dieselbe Größe, nur gelb statt weiß.
--
-- NICHT ÜBERNOMMEN, und zwar GEMESSEN und nicht nach Gefühl. Sanas
-- Seiten rollen nicht (siehe den Kopf dieser Datei), und
-- Pruefung/voll_dry.lua misst jede gegen 440 nutzbare Einheiten:
--
--   * Zeilenhöhe 26 (Blizzard_SettingControls.xml:106-163, neunmal
--     <Size x="280" y="26"/>). Mit ZEILE = 26 statt 24 steigt die
--     Seite "Klickzauber" von 430 auf 444 von 440. Dazu hängt die 24
--     an einer Behauptung außerhalb dieser Datei:
--     Pruefung/voll_dry.lua:3800-3802 misst, dass die Hakenvorlage
--     auf 24/29 skaliert wird und die Hakenzeile 24 hoch bleibt.
--   * Abstand 9 zwischen zwei Einträgen (Blizzard_SettingsList.lua:52-55,
--     retail :44-47: verticalPad 10, padLeft 25, padRight 0,
--     spacing 9). Mit STUFE = 9 steigt "Klickzauber" auf 445.
--     Mit BEIDEN (26 und 9) auf 459. (Die zweite Seite, die das
--     damals sprengte, war "Ressourcen" mit 446; sie ist seit
--     0.53.0 weg.)
--     Die meisten Seiten tragen Blizzards Raster; diese
--     nicht. Was damit geschieht, entscheidet der Nutzer -- ein
--     Rollfach gibt es seit dieser Fassung (F.Rollfach weiter unten).
--   * Höhe einer Gruppenüberschrift 45 (Blizzard_SettingControls.xml:12,
--     <Size y="45"/>) samt Titel bei TOPLEFT 7,-16. Gemessen: statt
--     20 kostet das je Überschrift 25, und die meisten Seiten
--     gehen darüber (gruppe 470, aussehen 464, anordnen 467,
--     aggro 441, klick 455 von 440; "ressourcen" lag bei 504 und
--     ist seit 0.53.0 weg). Übernommen ist
--     darum nur die SCHRIFT, nicht die Höhe und nicht der Versatz --
--     7,-16 setzt eine 45 hohe Zeile voraus und schöbe den Text in
--     einer 20 hohen aus dem Halter.
--   * Die WAAGERECHTEN Festversätze: Beschriftung bis self,"CENTER",-85
--     und Bedienelemente links an self,"CENTER" mit -80 (Haken :593,
--     Regler :696), -48 (Liste :807) und -73 (Farbfeld :1101);
--     Einzug einer Unteroption 15 (Blizzard_SettingControls.lua:1,
--     local indentSize = 15) und Blizzards linke Listenpolsterung 25.
--     BLIZZARDS ZAHLEN GELTEN FUER BLIZZARDS BREITE: ihre Zeile ist
--     die Liste eines 920 breiten Fensters, Sanas Inhalt ist 596 --
--     und dieselben Bausteine stehen bei Sana in Spaltenfächern von
--     280 und (Oberflaeche/Designer.lua) bis zu 87 Einheiten. Dort
--     ist "CENTER" minus 80 ein negativer Rand, und die Beschriftung
--     hätte überhaupt keine Breite mehr. Sana bleibt darum bei seiner
--     anteiligen Regel (45 % der Zeilenbreite für die Beschriftung)
--     und nimmt von Blizzard nur die DECKEL oben -- die wirken auf
--     einer breiten Zeile und binden in einem schmalen Fach nicht.
-------------------------------------------------
local BLIZZ_KNOPF = 200
local BLIZZ_REGLER = 250
local BLIZZ_LISTE = 220
local BLIZZ_KOPFSCHRIFT = "GameFontHighlightLarge"

-- Die Seitenleiste, abgemessen an Blizzards
-- SettingsCategoryListButtonTemplate
-- (Blizzard_Settings_Shared/Blizzard_CategoryList.xml:50 Size 175x20,
-- :71-75 Beschriftung GameFontNormal bei TOPLEFT 36,1). Der Abstand 2
-- ist der Rest, der eine 20er Zeile von der nächsten trennt; Blizzard
-- stapelt sie über einen WowScrollBoxList, also ohne eigene Zahl.
local LEISTE = 175
local LEISTE_ZEILE = 20
local LEISTE_LUFT = 2
local LEISTE_EINZUG = 36
local LEISTE_SPALT = 10     -- Luft zwischen Leiste und Inhalt

-- Höhe des Titelbandes. SettingsFrameTemplate hängt sein Bg bei
-- TOPLEFT 7,-18 auf (Blizzard_SettingsPanelTemplates.xml:8) -- darüber
-- liegt der Zierrand mit dem Titel, und dort darf nichts anderes hin.
-- Um so viel liegt der Ziehgriff über der Fensterebene. Grösser als
-- die 500 von NineSlicePanelTemplate (setAllPoints, deckt also das
-- ganze Fenster ab) -- siehe die Begründung am Griff weiter unten.
local GRIFF_UEBER = 600

local TITELBAND = 18
-- Das Logo an der linken oberen Ecke (siehe beim Fenstertitel).
local LOGO = "Interface\\AddOns\\Sana\\Media\\Logo\\Sana"
local LOGO_GROESSE, LOGO_X, LOGO_Y = 36, -8, 10
F.LOGO = LOGO

-- Kopfzeile über dem Inhalt. Blizzards SettingsListTemplate.Header ist
-- 50 hoch (Blizzard_SettingsList.xml:7) und trägt nur den Titel; Sana
-- trägt eine Zeile mehr, die Beschreibung der Seite. Darum 70, und der
-- Strich sitzt am unteren Rand statt bei -50.
-- MINDESTMASS, NICHT FESTMASS -- und das ist ein Fehler aus 0.23.0.
-- Die 70 reichen für eine Beschreibungszeile. Die Designer-Seite hat
-- vier, und weil kopfSeite seine Höhe FEST trug und inhaltsFach an
-- einem festen -KOPF hing, lief die Beschreibung über den Inhalt:
-- der Nutzer sah den Text quer durch die Vorlagenauswahl laufen.
--
-- Derselbe Fehlertyp wie F.Hinweis vor 0.9.0 ("wer die Höhe RECHNET,
-- muss sie danach MESSEN") und wie das NUTZBAR = 372 in
-- Pruefung/designer_dry.lua: eine Höhe, die angenommen und nicht
-- gemessen wird. Seit 0.24.0 misst die Kopfzeile ihre Beschreibung
-- (KopfNachmessen, beim Seitenwechsel) und inhaltsFach hängt an
-- IHREM unteren Rand.
local KOPF_SEITE = 70
local KOPF = TITELBAND + KOPF_SEITE

-- DIE NUTZBARE HÖHE bleibt, wie sie ist: Pruefung/voll_dry.lua misst
-- jede Seite gegen 440, und das ist der Riegel, der jede Seite ehrlich
-- hält (Regel 15).
--
-- DIE BREITE IST MIT 0.34.0 GEWACHSEN, von 596 auf 760. "das Fenster
-- kann ruhig breiter werden" -- und es bringt mehr als Luft: eine
-- breitere Spalte trägt Beschriftung und Regler nebeneinander, wo
-- vorher zwei Reihen nötig waren. Oberflaeche/Designer.lua rechnet
-- mit F.INHALT_BREITE und wächst damit mit; seine rechte Spalte war
-- die engste Stelle im ganzen Fenster.
--
-- 680 UND NICHT MEHR, und die Grenze ist GEMESSEN und nicht gewählt:
-- neben dem Fenster muss die schwebende Vorschau des Designers noch
-- Platz haben. Auf einem Schirm von 2560 x 1440 (virtuell
-- 1365,33 x 768) bleibt links und rechts je (1365,33 - BREITE) / 2,
-- und der Vorschaukasten braucht bei Lupe 2 rund 224 Einheiten. Daraus
-- folgt BREITE <= 917, und mit BREITE = INHALT_BREITE + 221 also
-- INHALT_BREITE <= 696. 680 lässt etwas Luft.
--
-- Bei 760 lag die Vorschau bei Lupe 2 MITTEN AUF dem Fenster -- also
-- genau dort, wo man sie nicht gebrauchen kann. Gefunden hat das
-- Pruefung/lupe_dry.lua, das die Vorgabe unter zwei Lupen gegen
-- einander misst, ohne eine einzige Konstante abzuschreiben.
--
-- UND SEIT 0.57.0 IST SIE NUR NOCH DIE VORGABE. Das Fenster lässt
-- sich auch in der BREITE ziehen; was dabei herauskommt, steht in
-- inhaltBreite und in SanaDB. Die 680 oben sind damit nicht mehr die
-- Obergrenze, sondern der Startwert -- die Obergrenze misst
-- MaxInhaltBreite() am Schirm.
--
-- 880 UND NICHT 680 ALS START (0.57.0): verlangt war "das
-- Hauptfenster vergroessern". Die alte Rechnung oben galt für einen
-- Schirm von 2560 x 1440; wer einen kleineren hat, bekommt die 880
-- gar nicht erst, weil V.Stellen und MaxInhaltBreite() sie klemmen.
local INHALT_BREITE = 880
-- 596 IST GEMESSEN, NICHT GESCHAETZT. Oberflaeche/Designer.lua hält
-- seine rechte Spalte bei mindestens 360 fest (darunter passt in eine
-- halbe Spalte keine Auswahlliste mehr), links liegen feste 206, dazu
-- Einzug und Spalt: 206 + 10 + 360 + 20 = 596. Darunter hängt die
-- rechte Spalte aus dem Fenster -- gemessen bei 580 um 16 Einheiten,
-- bei 560 um 36.
local INHALT_MIN = 596
local inhaltBreite = INHALT_BREITE
local INHALT_FACH = INHALT_BREITE + 12
-- Die 12 daneben: um so viel ist das Fach breiter als die Breite, mit
-- der eine Seite rechnet. Rechts bleibt damit mehr Rand als links. Eine
-- Seite, die Kaesten ueber ihre ganze Breite legt, darf sie mitnehmen
-- (seite.breiteDazu, 0.129.2) -- sonst steht der Kasten schief im
-- Fenster.
F.FACH_LUFT = 12
-- DIE HÖHE IST DIE VORGABE, NICHT MEHR DAS MASS (0.50.0). Das
-- Fenster lässt sich unten am Griff ziehen; was dabei herauskommt,
-- steht in inhaltHoehe und in SanaDB. Die Breite bleibt fest --
-- Begründung bei GriffBauen().
local INHALT_HOEHE = 452                 -- Vorgabe, wie bisher
-- 452 SEIT 0.90.1, vorher 240. Die Seiten sind auf die Vorgabehoehe
-- GEMESSEN (440 nutzbare Einheiten, Pruefung/voll_dry.lua) und rollen
-- nicht: unter der Vorgabe hing ihr unterer Teil aus dem Fenster
-- heraus -- auf "Gruppe" und "Bearbeitungsmodus" um ueber 100
-- Einheiten (Pruefung/ziehen_dry.lua). Das Fenster laesst sich darum
-- groesser ziehen, aber nicht kleiner als die Vorgabe.
local MIN_INHALT = 452
local inhaltHoehe = INHALT_HOEHE

local BREITE = RAND + LEISTE + LEISTE_SPALT + INHALT_FACH + RAND
local HOEHE = KOPF + INHALT_HOEHE + RAND
local SEITE = RAND + LEISTE + LEISTE_SPALT   -- linker Rand des Inhalts

F.BREITE = BREITE
F.HOEHE = HOEHE
F.SEITE = SEITE
F.KOPF = KOPF
F.RAND = RAND
-- DIE VORGABE. Wer die Breite von JETZT braucht, nimmt
-- F.InhaltBreite() -- zwei verschiedene Fragen, genau wie F.HOEHE
-- und F.InhaltHoehe() seit 0.50.0.
F.INHALT_BREITE = INHALT_BREITE
F.INHALT_MIN = INHALT_MIN

function F.InhaltBreite()
    return inhaltBreite
end
function F.FensterBreite()
    return RAND + LEISTE + LEISTE_SPALT + inhaltBreite + 12 + RAND
end

-- Die Atlanten der Seitenleiste. Beide liegen auf BEIDEN Clients:
-- Blizzard_CategoryList.lua:49 und :63, in forever und in retail an
-- denselben Zeilen.
local ATLAS_GEWAEHLT = "Options_List_Active"
local ATLAS_MAUS = "Options_List_Hover"
local ATLAS_STRICH = "Options_HorizontalDivider"

-- Rückfallfarben, wenn es die Atlanten auf diesem Client nicht gibt.
-- KEIN SetEnabled als Hervorhebung: ein abgeblendeter Knopf sieht aus
-- wie ein kaputter.
-- Seit 0.117.1 die Tabelle der Palette selbst (St.FARBE.marke): ein
-- Farbthema schreibt in sie hinein, und diese Stelle liest mit.
local MARKE = St.FARBE.marke
local MARKE_MAUS = {0.30, 0.30, 0.34, 0.70}

-- Die Vorgabe steht in Kern/Aussehen.lua -- EINE Stelle besitzt sie,
-- sonst gibt es zwei Wahrheiten darüber, was "Glatt" ist.
local TEXTUR_VORGABE = S.kern.aussehen.BALKEN_VORGABE

-- Die KANDIDATEN für die Balkenfüllung, nicht die Auswahl: was dieser
-- Client wirklich trägt, entscheidet F.Texturen() weiter unten.
--
-- Jeder Eintrag ist in BEIDEN Quellbäumen durch Shared/- oder
-- ungeflavorten Code belegt, als BarTexture oder SetStatusBarTexture.
-- Die Reihenfolge ist nicht alphabetisch, sondern nach Erscheinung:
-- erst die glatten Flächen (für einen Heilerrahmen das Brauchbarste --
-- eine ruhige Fläche zeigt den Füllstand am klarsten), dann die
-- Verläufe, zuletzt die Muster, die nur als Schild- oder
-- Absorptionsgrafik gedacht sind.
--
-- art = "atlas" ist keine Zier: ein Atlasname, den dieser Client
-- nicht kennt, kommt durch SetStatusBarTexture durch und zeigt dann
-- NICHTS. Nur C_Texture.GetAtlasInfo erkennt das, und nur, wenn hier
-- steht, dass der Name ein Atlas ist.
--
-- Die drei Rund-TGA von früher stehen NICHT mehr hier: das sind
-- Masken (Media/Rund/Grafiken_erzeugen.py), als Balkenfüllung waren
-- sie nie gedacht. Abgerundet wird über A.Maske, nicht über die
-- Füllung. Ein gespeicherter Rund-Pfad läuft weiter -- das Pfadfeld
-- nimmt ihn, und die Auswahl zeigt einen freien Wert als sich selbst.
local KANDIDATEN = {
    {wert = TEXTUR_VORGABE, text = "Glatt"},
    {wert = "RaidFrame-Hp-Fill", text = "Schlachtzug", art = "atlas"},
    {wert = "Interface\\TargetingFrame\\UI-StatusBar", text = "Statusbalken"},
    {wert = "Interface\\TargetingFrame\\UI-TargetingFrame-BarFill",
     text = "Zielfenster"},
    {wert = "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar",
     text = "Fähigkeiten"},
    {wert = "_RaidFrame-Resource-Fill", text = "Ressource", art = "atlas"},
    {wert = "ui-castingbar-filling-standard", text = "Zauberbalken", art = "atlas"},
    {wert = "UI-HUD-CoolDownManager-Bar", text = "Abklingleiste", art = "atlas"},
    {wert = "Interface\\Spellbook\\Professions-Progress-Fill", text = "Beruf"},
    {wert = "Interface\\Archeology\\Arch-Progress-Fill", text = "Fortschritt"},
    {wert = "Interface\\RaidFrame\\Shield-Fill", text = "Schild"},
    {wert = "Interface\\RaidFrame\\Absorb-Fill", text = "Absorption"},
    {wert = "Interface\\RaidFrame\\Shield-Overlay", text = "Schildgitter"},
}
-- SANAS EIGENE (0.76.0) HINTEN AN: zwoelf erzeugte Texturen aus
-- Media/Balken. Die Liste selbst steht in Kern/Aussehen
-- (A.BALKEN_EIGENE) -- dort fragen die Balkenmodule, ob eine kachelt.
-- Hier wird nur angehaengt, nicht abgeschrieben.
do
    local eigene = S.kern.aussehen and S.kern.aussehen.BALKEN_EIGENE
    if type(eigene) == "table" then
        for _, e in ipairs(eigene) do
            KANDIDATEN[#KANDIDATEN + 1] = {wert = e.wert, text = e.text}
        end
    end
end
F.KANDIDATEN = KANDIDATEN

-- Die geprüfte Auswahl. Einmal gemessen, dann gemerkt: ein pcall je
-- Aufklappen wäre Verschwendung, und der Atlasvorrat eines Clients
-- ändert sich im Lauf nicht.
--
-- Was durchfällt, erscheint GAR NICHT -- kein ausgegrauter Eintrag.
-- Ein Eintrag, der nichts zeigt, schickt den Nutzer auf die Suche
-- nach einem Fehler, den er nicht hat.
--
-- "Glatt" steht IMMER drin, ohne Prüfung. Es ist der Rückfall von
-- Module/Lebensbalken.lua; eine leere Auswahl wäre schlimmer als ein
-- ungeprüfter Eintrag, und ohne ihn hätte die Seite nichts zu zeigen,
-- falls ein Client gar keine Probe zulässt.
local gepruefte = nil
-- Wie viele geteilte Texturen beim letzten Bau da waren (0.134.0):
-- andere Addons melden ihre Medien an, wann sie wollen. Hat sich die
-- Zahl geaendert, wird neu gebaut.
local geteiltZahl = -1
F.MEDIEN_VORSATZ = "SM: "

function F.Texturen()
    local A = S.kern.aussehen
    local geteilt = (type(A.Medien) == "function") and A.Medien("statusbar")
        or {}
    if gepruefte and geteiltZahl == #geteilt then return gepruefte end
    geteiltZahl = #geteilt
    gepruefte = {}
    for _, k in ipairs(KANDIDATEN) do
        local nimm = (k.wert == TEXTUR_VORGABE)
            or (type(A.BalkenTraegt) == "function" and A.BalkenTraegt(k.wert, k.art))
        if nimm then
            -- "muster" IST DER WERT SELBST (0.77.0): die Textur, die
            -- man waehlt, ist die, die neben ihrem Namen steht.
            gepruefte[#gepruefte + 1] = {wert = k.wert, text = k.text,
                art = k.art, muster = k.wert}
        end
    end
    -- DIE GETEILTEN TEXTUREN ANDERER ADDONS, HINTEN AN (0.134.0). Mit
    -- Vorsatz, damit ein "Glas" von dort nicht wie Sanas "Glas"
    -- aussieht. Was Sana oder Blizzard schon fuehrt (derselbe Pfad),
    -- kommt nicht doppelt. Geprueft wie jede andere: was der Client
    -- nicht laedt, erscheint nicht.
    local da = {}
    for _, e in ipairs(gepruefte) do
        if type(e.wert) == "string" then da[e.wert:lower()] = true end
    end
    F.geteilteTexturen = 0
    for _, m in ipairs(geteilt) do
        local schluessel = m.pfad:lower():gsub("%.tga$", ""):gsub("%.blp$", "")
        if not da[m.pfad:lower()] and not da[schluessel]
            and type(A.BalkenTraegt) == "function" and A.BalkenTraegt(m.pfad)
        then
            da[m.pfad:lower()] = true
            gepruefte[#gepruefte + 1] = {wert = m.pfad,
                text = F.MEDIEN_VORSATZ .. m.name, muster = m.pfad,
                geteilt = true}
            F.geteilteTexturen = F.geteilteTexturen + 1
        end
    end
    return gepruefte
end

-- Für die Fehlersuche: was hat die Probe durchgelassen, was nicht.
function F.TexturBericht()
    local A = S.kern.aussehen
    local da = {}
    for _, e in ipairs(F.Texturen()) do da[e.wert] = true end
    local z = {}
    for _, k in ipairs(KANDIDATEN) do
        z[#z + 1] = (da[k.wert] and "ja   " or "nein ") .. k.text
            .. (k.art == "atlas" and " (Atlas" or " (Datei")
            .. ((type(A.BalkenKachelt) == "function" and A.BalkenKachelt(k.wert))
                and ", kachelt)" or ")")
    end
    return z
end

-------------------------------------------------
-- Zustand
-------------------------------------------------
local fenster, kopf, leiste, inhaltsFach, beschreibungText
local kopfSeite, titelSeite
local seiten = {}           -- schlüssel -> seite
local reihenfolge = {}      -- lückenlose Liste der Schlüssel
local knoepfe = {}          -- schlüssel -> Zeile in der Leiste
local jetzt = nil           -- welche Seite offen ist

F.seiten = seiten
F.rahmen = nil

local Bauen, SeiteAnlegen, Waehlen, ReiheNachziehen
local LeistenZeile, ZeileStellen
-- VORWAERTSDEKLARIERT (Regel 23): F.Spalten gibt seine Bemessung ab,
-- steht aber vor ihr. Ohne diese Zeile zeigte der Name dort auf eine
-- GLOBALE gleichen Namens, und die Spaltenbreiten zogen still nicht
-- mit.
local Bemessung
-- DASSELBE FUER FeldBauen (0.58.0): F.Regler baut sein Zahlfeld
-- damit, steht aber dreihundert Zeilen davor. Die Reihenfolge der
-- Datei ist nach Bausteinen sortiert und nicht nach Abhaengigkeiten;
-- F.Regler nach hinten zu schieben waere die groessere Aenderung.
local FeldBauen

-------------------------------------------------
-- Kleinkram
-------------------------------------------------
local zaehler = 0
local function Name()
    zaehler = zaehler + 1
    return S.PRAEFIX .. "Steuer" .. zaehler
end

-- Jedes Bedienelement bekommt einen Namen. Mehrere Blizzard-Vorlagen
-- benennen ihre Teile mit $parentText -- ohne Namen am Eltern wäre das
-- auf einem der beiden Clients ein Fehler statt eines leeren Namens.
local function MitVorlage(art, eltern, vorlage)
    if not vorlage then return nil end
    local ok, f = pcall(CreateFrame, art, Name(), eltern, vorlage)
    if ok and f then return f end
    return nil
end

local function Ohne(art, eltern)
    return CreateFrame(art, Name(), eltern)
end

-- DIE EINE STELLE, AN DER TEXT SICHTBAR WIRD (0.83.0). Jede Schrift
-- dieses Fensters entsteht hier, und hier bekommt sie ein SetText,
-- das uebersetzt (Kern/Sprache.lua erklaert, warum beim Zeigen und
-- nicht beim Schreiben). Was keine Beschriftung von Sana ist -- ein
-- Profilname, eine Zahl --, steht nicht in der Tabelle und kommt
-- unveraendert durch.
--
-- UND SIE MERKT SICH DEN DEUTSCHEN TEXT (0.140.0): wechselt die
-- Sprache, wird er neu gezeigt (F.SpracheGewechselt). Schwach
-- gehalten -- eine Schrift, die niemand mehr haelt, soll hier nicht
-- weiterleben.
local texte = setmetatable({}, {__mode = "k"})
local knopftexte = setmetatable({}, {__mode = "k"})
local function Text(eltern, schrift)
    local t = eltern:CreateFontString(nil, "OVERLAY")
    local roh = t.SetText
    t.SetText = function(self, text, ...)
        self._sanaRoh = text
        return roh(self, Lz(text), ...)
    end
    t._sanaSetzen = roh
    texte[t] = true
    -- Eine Schriftvorlage kann auf einem Client fehlen. GameFontHighlight
    -- gibt es überall; alles Größere wird darum nur versucht.
    if not W.Gelingt(t.SetFontObject, t, schrift or "GameFontHighlight") then
        W.Gelingt(t.SetFontObject, t, "GameFontHighlight")
    end
    return t
end

-------------------------------------------------
-- Atlanten
--
-- Gefragt wird nach der Sache, nicht nach der Version -- dasselbe
-- Muster wie A.KannRunden in Kern/Aussehen.lua.
--
-- WARUM VORHER FRAGEN: SetAtlas mit einem Namen, den dieser Client
-- nicht kennt, WIRFT NICHT. Die Fläche bleibt schlicht leer. Ein
-- Rückfall, der auf einen Fehler wartet, würde also nie anspringen,
-- und auf einem Client ohne diese Atlanten wäre nicht zu sehen,
-- welche Seite offen ist. C_Texture.GetAtlasInfo gibt für einen
-- unbekannten Namen nil -- das ist die Frage, die sich stellen lässt.
-------------------------------------------------
local atlasMerker = {}

local function AtlasDa(name)
    if type(name) ~= "string" or name == "" then return false end
    local merker = atlasMerker[name]
    if merker ~= nil then return merker end
    local da = false
    if type(C_Texture) == "table" and type(C_Texture.GetAtlasInfo) == "function" then
        da = W.Ruf(C_Texture.GetAtlasInfo, name) and true or false
    end
    atlasMerker[name] = da
    return da
end
F.AtlasDa = AtlasDa

-- Die Höhe, die ein Atlas von sich aus hat. Für den Trennstrich: er
-- soll sich in die BREITE strecken, aber seine eigene Dicke behalten.
local function AtlasHoehe(name)
    if not AtlasDa(name) then return nil end
    local info = W.Ruf(C_Texture.GetAtlasInfo, name)
    if type(info) ~= "table" then return nil end
    return W.Zahl(info.height)
end

-- true, wenn der Atlas wirklich auf der Textur liegt.
-- mitGroesse reicht TextureKitConstants.UseAtlasSize durch (das ist
-- true, Blizzard_SharedXMLBase/TextureUtil.lua:325/329, beide
-- Clients). Ohne mitGroesse behält die Textur ihre eigenen Anker --
-- so streckt Blizzard den Trennstrich selbst, etwa in
-- Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.xml:104.
local function AtlasLegen(tex, name, mitGroesse)
    if not tex then return false end
    if not AtlasDa(name) then return false end
    if not mitGroesse then
        return W.Gelingt(tex.SetAtlas, tex, name)
    end
    local eigen = true
    if type(TextureKitConstants) == "table"
        and TextureKitConstants.UseAtlasSize ~= nil then
        eigen = TextureKitConstants.UseAtlasSize
    end
    return W.Gelingt(tex.SetAtlas, tex, name, eigen)
end

-- Senkrechter Stapel. Jedes Element hängt unter dem vorigen; der Merker
-- sitzt am Eltern, damit die Bausteine ohne Layout-Argument auskommen.
--
-- Der Anhang unten ist neu: ein Fach von F.Spalten bestimmt die Höhe
-- seiner Reihe mit. Wächst es, muss die Reihe nachgezogen werden, und
-- zwar hier -- sonst müsste jeder Baustein daran denken.
-- WIEVIEL RAND EIN BEHAELTER LINKS UND RECHTS LAESST.
--
-- EINZUG für eine Seite, 0 für ein SPALTENFACH. Bis 0.35.0 galt
-- EINZUG überall, und ein Fach verlor damit 20 Einheiten -- bei den
-- sechs Spalten der Klickseite also 120, ein Fuenftel der Breite.
-- Sichtbar war das als abgeschnittene Beschriftungen ("entfernen"
-- passte nicht in seine Spalte), und der Nutzer hat es gemeldet.
--
-- EIN FACH BRAUCHT KEINEN EIGENEN RAND: es liegt in einer Reihe, und
-- die hat ihren Rand schon vom Elternteil. Was zwischen zwei Fächern
-- steht, ist LUFT und wird von F.Spalten gesetzt.
local function Einzug(eltern)
    local e = eltern and eltern._sanaEinzug
    return (type(e) == "number") and e or EINZUG
end

-- DER STAPEL WIRD MITGESCHRIEBEN UND LAESST SICH NEU LEGEN (0.90.1).
--
-- Gemeldet mit Film: beim Vergroessern und Verkleinern des Fensters
-- blieben auf der Seite "Klickzauber" die Knopfreihe und der Hinweis
-- unter der Liste STEHEN -- kleiner gezogen hingen sie unter dem
-- Fenster heraus, groesser gezogen lief die Liste ueber sie hinweg.
-- Verlangt: "bitte komplett pruefen, nicht dass an anderer Stelle ein
-- aehnliches Verhalten auftritt".
--
-- DER GRUND IST EINER, und er gilt fuer jede Seite: jeder Baustein
-- haengt an einem festen Punkt unter der Oberkante, gerechnet EINMAL
-- beim Bauen. Aendert spaeter ein Baustein seine Hoehe, weiss alles
-- darunter nichts davon. Drei Bausteine tun das:
--
--   * ein Rollfach, dessen Hoehe am Fenster haengt (Klickseite);
--   * ein Hinweis -- ein schmaleres Fenster bricht seinen Text auf
--     eine Zeile mehr um (das fand erst Pruefung/ziehen_dry.lua, auf
--     "Bearbeitungsmodus" und "Reichweite");
--   * eine Reihe, in deren Fach so ein Hinweis steht.
--
-- Darum schreibt Einhaengen mit, WAS es WOHIN gehaengt hat, und
-- F.Neustapeln legt den Stapel aus diesen Aufzeichnungen noch einmal
-- -- mit den Hoehen von JETZT. Ein Weg fuer alle drei, und fuer jeden
-- vierten, der dazukommt.
--
-- WORAN EIN TEIL HAENGT, wird beim Einhaengen ERKANNT, nicht
-- angesagt -- drei Faelle:
--
--   "nach"    es steht unter dem Teil davor (der Normalfall). Wird
--             der hoeher, rueckt es.
--   "gleich"  es steht an DERSELBEN Stelle wie ein frueheres: die
--             Klickseite legt Auswahl und Feld uebereinander, und die
--             Laschenfaecher liegen alle an einer Stelle -- beide
--             drehen dafuer _sanaY von Hand zurueck.
--   fest      keines von beiden -- dann bleibt es, wo es ist.
--
-- Ein blosser "Abstand zum Vorgaenger" scheitert an den
-- Laschenfaechern: waechst das erste, wanderte das zweite um
-- dieselbe Strecke nach unten weg. "gleich" haengt es an die Stelle
-- des ersten -- und das steht seinerseits "nach" der Laschenreihe.
local stapelListe = {}

local function SlotHoehe(e)
    if e.hoeheJetzt then
        local h = W.Zahl(W.Ruf(e.hoeheJetzt))
        if h then return h end
    end
    return e.hoehe
end

local function Einhaengen(eltern, element, hoehe)
    local y = eltern._sanaY or -EINZUG
    P.Punkt(element, "TOPLEFT", eltern, "TOPLEFT", Einzug(eltern), y)

    local stapel = eltern._sanaStapel
    if not stapel then
        stapel = {}
        eltern._sanaStapel = stapel
        stapelListe[#stapelListe + 1] = eltern
    end
    local eintrag = {element = element, hoehe = hoehe or ZEILE, y = y}
    local davor = stapel[#stapel]
    if davor and math.abs((davor.y - SlotHoehe(davor) - STUFE) - y) < 0.01 then
        eintrag.nach = davor
    end
    if not eintrag.nach then
        for i = #stapel, 1, -1 do
            if math.abs(stapel[i].y - y) < 0.01 then
                eintrag.gleich = stapel[i]
                break
            end
        end
    end
    stapel[#stapel + 1] = eintrag
    -- Wer seine Hoehe spaeter aendern kann, haengt hier seine Frage an
    -- (F.Hinweis, F.Rollfach, F.Spalten).
    element._sanaSlot = eintrag

    eltern._sanaY = y - (hoehe or ZEILE) - STUFE
    if eltern._sanaReihe then ReiheNachziehen(eltern._sanaReihe) end
    return element
end

local function Beschriften(k, text)
    -- k ist ein Button, kein Text() -- darum hier uebersetzt. Die
    -- eigene Schrift (sanaText) uebersetzt selbst und bekommt das
    -- Deutsche; zweimal uebersetzt faende der zweite Lauf nichts.
    k._sanaRoh = text or ""
    knopftexte[k] = true
    k:SetText(Lz(text or ""))
    if k.sanaText then k.sanaText:SetText(text or "") end
end

-------------------------------------------------
-- DIE SPRACHE HAT GEWECHSELT (0.140.0, Kern/Sprache: L.Wechseln)
--
--   1. Jede Schrift und jeder Knopf zeigt seinen gemerkten deutschen
--      Text neu -- uebersetzt in die Sprache, die jetzt gilt.
--   2. Jede GEBAUTE Seite frischt auf: was eine Seite beim Auffrischen
--      selbst zusammensetzt (Listen, Hinweise mit Werten), kommt so
--      frisch und nicht aus dem Gemerkten.
--   3. Neu stapeln und bemessen: ein englischer Text ist anders lang
--      als ein deutscher.
-- Tooltips und Menues entstehen bei jedem Zeigen neu und brauchen
-- nichts.
-------------------------------------------------
function F.SpracheGewechselt()
    local n = 0
    for t in pairs(texte) do
        if type(t._sanaRoh) == "string" then
            W.Gelingt(t._sanaSetzen, t, Lz(t._sanaRoh))
            n = n + 1
        end
    end
    for k in pairs(knopftexte) do
        if type(k._sanaRoh) == "string" then
            W.Gelingt(k.SetText, k, Lz(k._sanaRoh))
            n = n + 1
        end
    end
    for _, seite in pairs(F.seiten or {}) do
        if type(seite) == "table" and seite.gebaut
            and type(seite.inhalt) == "table" then
            W.Gelingt(F.Alles, seite.inhalt)
        end
    end
    if type(F.BreiteGesetzt) == "function" and F.rahmen then
        W.Gelingt(F.BreiteGesetzt)
    elseif type(F.HoehenNachziehen) == "function" then
        W.Gelingt(F.HoehenNachziehen)
    end
    return n
end
do
    local Lg = S.kern.sprache
    if type(Lg) == "table" and type(Lg.BeiWechsel) == "function" then
        Lg.BeiWechsel(function() F.SpracheGewechselt() end)
    end
end

-- DAS PROFIL HAT GEWECHSELT (0.147.0): jede gebaute Seite zeigt Werte
-- des alten. Die Bausteine holen ihre Werte beim Auffrischen neu --
-- also einmal alles auffrischen. Gerufen aus Sana.lua, NACH dem
-- Neuaufbau der Rahmen.
function F.ProfilGewechselt()
    local n = 0
    for _, seite in pairs(F.seiten or {}) do
        if type(seite) == "table" and seite.gebaut
            and type(seite.inhalt) == "table" then
            W.Gelingt(F.Alles, seite.inhalt)
            n = n + 1
        end
    end
    if type(F.HoehenNachziehen) == "function" then
        W.Gelingt(F.HoehenNachziehen)
    end
    return n
end

-- Ein Knopf ohne eigenen Platz; F.Knopf setzt ihn in den Stapel, die
-- Leiste und die Regler setzen ihn selbst.
--
-- SEIT 0.35.0 OHNE BLIZZARD-VORLAGE. Bis dahin war es
-- UIPanelButtonTemplate mit einem Rückfall dahinter -- ein
-- goldgerahmter Knopf neben den flachen grauen Auswahllisten der
-- neuen Einstellungsoberflaeche. Der Nutzer hat genau das benannt
-- ("der Mischmasch aus roten und grünen Buttons muss weg") und auf
-- das Aussehen des eigenen Vorgängers verwiesen.
--
-- WAS DAMIT WEGFAELLT: der zweite Weg. Ein Knopf, der keine Vorlage
-- braucht, braucht auch keinen Rückfall -- der karge Client bekommt
-- genau denselben Knopf wie jeder andere. Eine Formensprache, ein
-- Pfad, eine Stelle zum Pflegen.
--
-- farbe ist freiwillig: nil ist der neutrale Knopf, "akzent" färbt
-- die Fläche mit der Klassenfarbe (die Lasche, die offen ist), "rot"
-- warnt (Entfernen). MEHR GIBT ES NICHT -- drei Bedeutungen sind
-- drei, und eine vierte Farbe hiesse, dass keine mehr auffaellt.
local KNOPF_ROT = {0.6, 0.1, 0.1, 0.6}
local KNOPF_ROT_HOVER = {0.6, 0.1, 0.1, 1}

-- Auch fuer Oberflaeche/Willkommen.lua (0.138.0): dieselbe Schrift mit
-- Uebersetzung und derselbe Knopf, statt eines zweiten Stils.
F.Text = Text

local function KnopfFarben(farbe)
    if farbe == "rot" then return KNOPF_ROT, KNOPF_ROT_HOVER end
    if farbe == "akzent" then
        return St.AkzentFarbe(0.3), St.AkzentFarbe(0.6)
    end
    return St.FARBE.flaeche, St.FARBE.hover
end

local function KnopfRoh(eltern, beschriftung, tun, breite, hoehe, farbe)
    local k = Ohne("Button", eltern)
    P.Groesse(k, breite or 160, hoehe or ZEILE)
    St.Flaeche(k, {radius = St.RADIUS})

    -- Der Text hängt am Knopf selbst (ARTWORK liegt über der
    -- Fläche, die eine Ebene darunter sitzt). k.sanaText ist der
    -- Name, unter dem Beschriften ihn schon immer gefunden hat.
    local t = Text(k, "GameFontNormal")
    t:SetPoint("LEFT", k, "LEFT", 4, 0)
    t:SetPoint("RIGHT", k, "RIGHT", -4, 0)
    t:SetJustifyH("CENTER")
    W.Gelingt(t.SetWordWrap, t, false)
    k.sanaText = t
    W.Gelingt(k.SetFontString, k, t)

    -- Die Maus färbt die FLAECHE um, nicht den Text: ein Knopf, der
    -- unter der Maus seine Schrift wechselt, flackert beim
    -- Darueberfahren.
    local grund, hover = KnopfFarben(farbe)
    k.sanaGrund, k.sanaHover = grund, hover
    k.sanaFarbe = farbe
    St.Grund(k, grund)
    -- Themenwechsel: die Farben neu holen -- ein Akzentknopf hat sich
    -- eine eigene Tabelle gemerkt, und die kennt das neue Thema nicht.
    St.BeiWechsel(function()
        local g, h = KnopfFarben(k.sanaFarbe)
        k.sanaGrund, k.sanaHover = g, h
        St.Grund(k, g)
    end)
    k:SetScript("OnEnter", function(self) St.Grund(self, self.sanaHover) end)
    k:SetScript("OnLeave", function(self) St.Grund(self, self.sanaGrund) end)
    -- Der Text rueckt beim Drücken einen Punkt nach unten. Das ist
    -- die einzige Rueckmeldung, die ein flacher Knopf hat.
    W.Gelingt(k.SetPushedTextOffset, k, 0, -1)

    Beschriften(k, beschriftung)
    if tun then
        k:SetScript("OnClick", function() tun() end)
    end
    return k
end
F.KnopfRoh = KnopfRoh

-------------------------------------------------
-- GEDRUECKT HALTEN LAEUFT WEITER (0.139.0)
--
-- Verlangt: "wenn man + oder minus bei den Slidern drueckt moechte ich
-- bei gedrueckter Maustaste ein automatisches Weiterlaufen der Werte".
--
-- EIN KURZER KLICK BLEIBT EIN SCHRITT, ueber OnClick wie bisher. Wer
-- haelt, bekommt nach F.DAUER.VERZUG den ersten Schritt und dann alle
-- F.DAUER.TAKT einen -- und beim Loslassen KEINEN weiteren: OnClick
-- feuert auch dann, und ohne den Merker "gelaufen" spraenge der Wert
-- noch einmal.
--
-- Die Reihenfolge des Clients ist OnMouseDown, OnMouseUp, OnClick. Ein
-- gesperrter Knopf bekommt kein OnClick; darum wird der Merker bei
-- JEDEM Druecken neu angelegt und nicht erst im OnClick geloescht.
--
-- Am Anschlag sperrt der Regler den Knopf (SteppernStellen): dann
-- haelt der Lauf an.
-------------------------------------------------
F.DAUER = {VERZUG = 0.4, TAKT = 0.07}

-------------------------------------------------
-- EIN KLICK DANEBEN VERLAESST DAS FELD (0.139.0)
--
-- Ein Eingabefeld behaelt im Client den Fokus, bis ein anderes Feld
-- ihn nimmt oder jemand ClearFocus ruft -- ein Klick auf einen Knopf
-- oder in die Welt nimmt ihn NICHT. "Verlassen uebernimmt" braucht
-- darum jemanden, der das Verlassen feststellt.
--
-- GLOBAL_MOUSE_DOWN feuert bei jedem Mausdruck, gleich worauf (im
-- Forever-Quelltext benutzt von Blizzard_SharedTalentSelectionTemplates
-- und Blizzard_ItemUpgradeUI, genau dafuer). Angemeldet NUR, solange
-- ein Feld von Sana den Fokus hat; liegt die Maus dann nicht ueber
-- dem Feld, gibt es den Fokus ab -- und OnEditFocusLost uebernimmt.
-- Der Mausdruck kommt VOR dem OnClick des getroffenen Knopfes: wer
-- einen Namen tippt und gleich "Fenster anlegen" drueckt, hat den
-- Namen schon uebernommen.
--
-- Kennt der Client das Ereignis nicht, bleibt es bei Enter, Tab und
-- dem Wechsel in ein anderes Feld.
-------------------------------------------------
local fokusLauscher = CreateFrame("Frame")
F.fokusLauscher = fokusLauscher
local fokusFeld = nil
local FOKUS_EREIGNIS = "GLOBAL_MOUSE_DOWN"
local function FokusEreignisGilt()
    local Kann = S.kern.kann
    if type(Kann) == "table" and type(Kann.EreignisGilt) == "function" then
        return Kann.EreignisGilt(FOKUS_EREIGNIS) and true or false
    end
    return false
end

function F.FokusFeld(kasten, hat)
    if hat then
        fokusFeld = kasten
        if FokusEreignisGilt() then
            fokusLauscher:RegisterEvent(FOKUS_EREIGNIS)
        end
    elseif fokusFeld == kasten then
        fokusFeld = nil
        W.Gelingt(fokusLauscher.UnregisterEvent, fokusLauscher, FOKUS_EREIGNIS)
    end
    return fokusFeld
end

fokusLauscher:SetScript("OnEvent", function()
    local k = fokusFeld
    if not k then return end
    local ok, drueber = pcall(k.IsMouseOver, k)
    -- Nicht feststellbar heisst: nichts tun. Ein Feld, das bei jedem
    -- Klick HINEIN den Fokus verliert, waere schlimmer als eines, das
    -- ihn behaelt.
    if ok and drueber == false then W.Gelingt(k.ClearFocus, k) end
end)

function F.Dauerdruck(k, tun)
    if type(k) ~= "table" or type(tun) ~= "function" then return nil end
    local lauf = nil
    local function Halt()
        k:SetScript("OnUpdate", nil)
    end
    local function Frei()
        local ok, an = pcall(k.IsEnabled, k)
        return not ok or an ~= false
    end
    k:SetScript("OnMouseDown", function(_, taste)
        if taste ~= nil and taste ~= "LeftButton" then return end
        if not Frei() then return end
        lauf = {seit = 0, naechst = F.DAUER.VERZUG, gelaufen = false}
        k:SetScript("OnUpdate", function(_, vergangen)
            if not lauf then return Halt() end
            lauf.seit = lauf.seit + (tonumber(vergangen) or 0)
            -- Ein langer Bildwechsel holt nicht alles nach: hoechstens
            -- ein Schritt je Bild, sonst spraenge der Wert nach einem
            -- Ruckler um zehn.
            if lauf.seit >= lauf.naechst then
                lauf.naechst = lauf.seit + F.DAUER.TAKT
                lauf.gelaufen = true
                tun()
                if not Frei() then Halt() end
            end
        end)
    end)
    k:SetScript("OnMouseUp", Halt)
    k:SetScript("OnHide", Halt)
    k:SetScript("OnClick", function()
        local war = lauf and lauf.gelaufen
        lauf = nil
        Halt()
        if not war then tun() end
    end)
    return k
end

-- Die Farbe eines fertigen Knopfes ändern -- für die Laschenleiste,
-- die ihre offene Lasche hervorhebt.
local function KnopfFaerben(k, farbe)
    if type(k) ~= "table" then return false end
    local grund, hover = KnopfFarben(farbe)
    k.sanaGrund, k.sanaHover = grund, hover
    k.sanaFarbe = farbe
    St.Grund(k, grund)
    return true
end

-- Die Helfer herausgeben statt sie kopieren zu lassen.
-- Oberflaeche/Designer.lua hatte sie bis 0.5.0 Zeile für Zeile
-- doppelt -- zwei
-- Stände derselben Sache, von denen einer still veraltet.
-- DIE SCHICHT DES FENSTERS UND DIE EBENE SEINES GRIFFES, nach außen.
--
-- Oberflaeche/Designer.lua hängt seit 0.21.0 eine SCHWEBENDE Vorschau
-- an den Seiteninhalt, und die muss über dem Fenster liegen -- also
-- über genau der Schicht und über genau der Ebene, die hier gesetzt
-- werden. Abgeschrieben wäre das die nächste Zahl, die in zwei
-- Dateien auseinanderlaeuft: steigt das Fenster einmal auf
-- FULLSCREEN_DIALOG, laege die Vorschau still darunter und der Nutzer
-- meldete "die Vorschau ist weg".
F.STRATA = "DIALOG"
F.GRIFF_UEBER = GRIFF_UEBER

-- Fuer die anderen Dateien der Oberflaeche: dieselbe Uebersetzung.
F.Lz = Lz

F.roh = {
    Name = Name,
    MitVorlage = MitVorlage,
    Ohne = Ohne,
    Text = Text,
    Einhaengen = Einhaengen,
    Beschriften = Beschriften,
    KnopfRoh = KnopfRoh,
    KnopfFaerben = KnopfFaerben,
}

-- Nutzbare Breite eines Bausteins. nil heißt: volle Breite des
-- Elternteils, und die kennt der Eltern selbst (ein Spaltenfach ist
-- schmaler als eine ganze Seite).
--
-- BREITE DARF EINE FUNKTION SEIN (0.57.0), genau wie die Höhe eines
-- Rollfachs seit 0.50.0. Eine Zahl heißt "so breit und nicht
-- anders", eine Funktion heißt "frag mich jedes Mal neu" -- das ist
-- der Weg, auf dem eine abgeleitete Breite (die halbe Spalte im
-- Designer) mitwaechst, ohne dass der Aufrufer sich anmelden muss.
--
-- DER RUECKFALL IST inhaltBreite UND NICHT INHALT_BREITE: die
-- Konstante ist die Vorgabe und war gestern richtig.
local function Nutzbreite(eltern, breite)
    if type(breite) == "function" then
        local w = W.Zahl(W.Ruf(breite))
        if w and w > 0 then return w end
    elseif type(breite) == "number" and breite > 0 then
        return breite
    end
    local b = eltern and eltern._sanaBreite
    if type(b) ~= "number" then b = inhaltBreite end
    return math.max(60, b - 2 * Einzug(eltern))
end
F.Nutzbreite = Nutzbreite

-- Je Eltern eine Liste der Bausteine, damit F.Alles sie findet, ohne
-- über GetChildren() zu gehen -- genau das Hineingreifen in die
-- Struktur, das hier abgeschafft wird.
local function Anmelden(eltern, halter)
    local liste = eltern._sanaBausteine
    if type(liste) ~= "table" then
        liste = {}
        eltern._sanaBausteine = liste
    end
    liste[#liste + 1] = halter
    return halter
end

-------------------------------------------------
-- Der Riegel gegen die Rückkopplung
--
-- regler:Init(...) ist der einzige Weg, einen
-- MinimalSliderWithSteppers neu zu stellen -- und Init löst den
-- Rückruf OnValueChanged aus. Der Rückruf ruft schreiben(), schreiben
-- frischt auf, das Auffrischen ruft Init: endlos.
--
-- Darum ein Riegel JE BAUSTEIN, nicht je Seite. Je Seite wäre falsch:
-- ein Auffrischen der ganzen Seite (F.Alles) frischt jeden Baustein
-- auf, und jeder darf dabei seinen eigenen Rückruf werfen, ohne dass
-- die anderen stummgeschaltet werden müssen.
-------------------------------------------------
local function Riegel(halter, schreiben)
    return function(...)
        if halter._stellt then return end
        if type(schreiben) ~= "function" then return end
        return schreiben(...)
    end
end

local function Auffrischer(halter, Stellen)
    return function()
        if halter._stellt then return false end
        halter._stellt = true
        -- Der Riegel MUSS auch nach einem Fehler fallen: bleibt er
        -- stehen, nimmt der Baustein nie wieder eine Eingabe an.
        local ok = pcall(Stellen)
        halter._stellt = false
        return ok
    end
end

-- Nachtrag an F.roh. Die drei stehen nicht oben in der Tabelle, weil
-- sie erst hier entstehen -- herausgegeben werden sie trotzdem, und
-- zwar aus einem gemessenen Grund: Oberflaeche/Schriftwahl.lua und
-- Oberflaeche/Modulseiten.lua bauen eigene Bausteine, und ohne diese
-- drei haben beide das Riegelmuster abgeschrieben. Ein abgeschriebener
-- Riegel ist einer, der beim nächsten Nachdenken nur in einer der
-- Kopien fallen lernt.
F.roh.Anmelden = Anmelden
F.roh.Riegel = Riegel
F.roh.Auffrischer = Auffrischer

-------------------------------------------------
-- DER SPERRRIEGEL: ein Baustein, der sichtbar bleibt, aber nicht
-- bedienbar ist
--
-- Gebraucht seit 0.16.0: ein Rahmen, der einen Bereich ERBT, hat dort
-- keine eigenen Werte. Seine Seite soll die Werte der Quelle ZEIGEN
-- und sie nicht ändern lassen.
--
-- ALLGEMEIN UND NICHT JE BAUSTEIN. Jeder Baustein gibt einen Halter
-- mit halter.Auffrischen() heraus -- das ist die eine Stelle, an der
-- alle gleich sind, also gehört es dorthin. Ein Sperrmittel je
-- Baustein wäre die nächste Sache, die beim achten Baustein
-- vergessen wird (dieselbe Begründung wie bei F.roh.Riegel).
--
-- ZWEI DINGE, DIE LEICHT SCHIEFGEHEN:
--
--   * EIN GESPERRTER BAUSTEIN FRISCHT WEITER AUF. Er soll ja die
--     Werte der Quelle zeigen, und die ändern sich, ohne dass er
--     etwas davon merkt. Darum liegt die Sperre AUSSEN um das
--     bestehende Auffrischen und nicht an seiner Stelle.
--   * DIE SPERRE LAEUFT BEI F.Alles MIT. Die Quelle kann sich
--     jederzeit ändern -- auf der Seite "Vererbung", mit /run, durch
--     einen Kreis, der wegfaellt. Ein Baustein, der nur beim Bauen
--     gesperrt wird, bleibt gesperrt, wenn der Nutzer "eigen" wieder
--     einstellt.
--
-- WIE GESPERRT WIRD: EnableMouse(false) auf dem bedienbaren Teil, und
-- SetEnabled(false), wo es das gibt. Belegt, in beiden Quellbaeumen
-- zeichengleich: EnableMouse steht in
-- SimpleScriptRegionAPIDocumentation.lua:73 und gilt damit für JEDEN
-- Rahmen; SetEnabled gibt es nur auf Button
-- (SimpleButtonAPIDocumentation.lua:336), EditBox und Slider -- auf
-- einem Frame NICHT, und der Regler aus
-- MinimalSliderWithSteppersTemplate ist einer. Darum ist EnableMouse
-- das tragende Mittel und SetEnabled die Zugabe, die das Graue macht.
-- Beide sind IsProtectedFunction; dieses Fenster ist ungeschützt
-- (siehe den Kopf), und W.Gelingt hält den Rest.
--
-- Dazu halbe Deckkraft auf dem HALTER: so wird die Beschriftung mit
-- grau, ohne dass jeder Baustein seine Texte einzeln kennen muss.
-------------------------------------------------
local GESPERRT_ALPHA = 0.55

-- Unter diesen Feldern legen die Bausteine ihr bedienbares Teil ab.
-- Eine Liste und nicht "alles, was eine Methode EnableMouse hat":
-- halter.text ist ein FontString, halter.strich eine Textur -- beide
-- sind sichtbar und nicht zu bedienen, und an ihnen ist nichts zu
-- sperren.
local BEDIENTEILE = {"regler", "haken", "knopf", "liste", "wahl",
                     "kasten", "feld", "minus", "plus"}

local function Bedienteile(halter)
    local liste = {}
    if type(halter) ~= "table" then return liste end
    for _, name in ipairs(BEDIENTEILE) do
        local teil = halter[name]
        if type(teil) == "table" then liste[#liste + 1] = teil end
    end
    return liste
end
F.Bedienteile = Bedienteile

local function SperreStellen(halter)
    local fn = halter._sanaSperre
    -- KEINE FRAGE MEHR HEISST KEINE SPERRE, und das ist ein Fund aus
    -- 0.19.0: bis dahin stieg diese Funktion hier mit false aus und
    -- nahm die Sperre NICHT zurück. Ein Baustein, dem
    -- F.Sperren(halter, nil) die Frage wegnahm, blieb für immer
    -- gesperrt -- Maus aus, halbe Deckkraft, _gesperrt auf dem alten
    -- Stand. Kein Aufrufer traf das, weil die Rahmenseiten eine
    -- FRAGE geben und sie false beantworten lassen; der Kommentar an
    -- F.Sperren versprach es aber ("fn == nil nimmt die Sperre
    -- zurück"), und ein Versprechen, das nicht gilt, ist die
    -- nächste Stelle, an der jemand eine Stunde sucht.
    local aus = (type(fn) == "function") and (fn() and true or false) or false
    halter._gesperrt = aus
    for _, teil in ipairs(Bedienteile(halter)) do
        W.Gelingt(teil.EnableMouse, teil, not aus)
        W.Gelingt(teil.SetEnabled, teil, not aus)
    end
    W.Gelingt(halter.SetAlpha, halter, aus and GESPERRT_ALPHA or 1)
    return true
end

-- fn() liefert true, wenn der Baustein gesperrt sein soll. fn == nil
-- nimmt die Sperre zurück.
function F.Sperren(halter, fn)
    if type(halter) ~= "table" then return nil end
    halter._sanaSperre = (type(fn) == "function") and fn or nil
    -- Die Hülle genau EINMAL: ein zweiter Aufruf von F.Sperren am
    -- selben Halter soll nur die Frage austauschen, nicht eine zweite
    -- Lage um das Auffrischen legen.
    if not halter._sanaSperrhuelle then
        halter._sanaSperrhuelle = true
        local vorher = halter.Auffrischen
        halter.Auffrischen = function(...)
            local ok = true
            if type(vorher) == "function" then ok = vorher(...) end
            W.Gelingt(SperreStellen, halter)
            return ok
        end
    end
    W.Gelingt(SperreStellen, halter)
    return halter
end

-- Dieser Baustein wird von F.SperrenAlle uebergangen. Das braucht die
-- Rahmenauswahl (sonst liesse eine geerbte Seite den Rahmen nicht
-- mehr wechseln) und der Blaetterknopf der Klickseite (blaettern
-- zeigt nur, es ändert nichts).
function F.KeineSperre(halter)
    if type(halter) == "table" then halter._sanaKeineSperre = true end
    return halter
end

-- Alles unter eltern sperren, was BEDIENBAR ist -- durch
-- Spaltenfächer hindurch, wie F.Alles.
--
-- Am ENDE des Seitenaufbaus gerufen: dann sind alle Bausteine da.
-- Ein Baustein, der später dazukommt, braucht sein eigenes
-- F.Sperren -- Pruefung/vererbung_dry.lua zählt darum nach, dass auf
-- einer geerbten Seite KEIN bedienbarer Baustein ungesperrt ist.
function F.SperrenAlle(eltern, fn)
    if type(eltern) ~= "table" then return 0 end
    local anzahl = 0
    local liste = eltern._sanaBausteine
    if type(liste) == "table" then
        for _, baustein in ipairs(liste) do
            if not baustein._sanaKeineSperre
                and #Bedienteile(baustein) > 0 then
                F.Sperren(baustein, fn)
                anzahl = anzahl + 1
            end
            if type(baustein._sanaFaecher) == "table" then
                for _, fach in ipairs(baustein._sanaFaecher) do
                    anzahl = anzahl + F.SperrenAlle(fach, fn)
                end
            end
        end
    end
    return anzahl
end

-- Alle Bausteine unter eltern auffrischen, durch Spaltenfächer
-- hindurch. W.Gelingt und nicht ein roher Aufruf: ein Baustein, dessen
-- lesen() stolpert, darf die anderen nicht mitnehmen.
function F.Alles(eltern)
    if type(eltern) ~= "table" then return 0 end
    local anzahl = 0
    local liste = eltern._sanaBausteine
    if type(liste) == "table" then
        for _, baustein in ipairs(liste) do
            if type(baustein.Auffrischen) == "function" then
                if W.Gelingt(baustein.Auffrischen) then anzahl = anzahl + 1 end
            end
            if type(baustein._sanaFaecher) == "table" then
                for _, fach in ipairs(baustein._sanaFaecher) do
                    anzahl = anzahl + F.Alles(fach)
                end
            end
        end
    end
    return anzahl
end

-------------------------------------------------
-- F.Spalten: Fächer nebeneinander
--
-- Das Mittel gegen die Enge, an der 0.5.0 gescheitert ist: zwei Regler
-- nebeneinander statt untereinander. Die Reihe ist EIN Element im
-- senkrechten Stapel von eltern; in jedes Fach stapelt man danach wie
-- gewohnt.
--
-- WIE DIE HÖHE NACHGEZOGEN WIRD: beim Anlegen ist noch nichts in den
-- Fächern, die Reihe ist also 1 hoch und eltern._sanaY steht schon
-- darunter. Jedes Einhängen in ein Fach ruft ReiheNachziehen: die
-- Reihe nimmt die Höhe ihres höchsten Faches an, und eltern._sanaY
-- wird auf den neuen Unterrand gesetzt -- aber nur, wenn es noch genau
-- dort steht, wo die Reihe es zuletzt hingeschrieben hat. Steht es
-- anderswo, hängt unter der Reihe bereits etwas anderes im Stapel, und
-- dann darf hier nichts mehr verrückt werden. Eine Reihe will also
-- gefüllt werden, bevor das nächste Element in den Eltern kommt.
-------------------------------------------------
ReiheNachziehen = function(reihe, nurHoehe)
    local faecher = reihe._sanaFaecher
    if type(faecher) ~= "table" then return 0 end

    local hoch = 1
    for _, fach in ipairs(faecher) do
        local h = -(fach._sanaY or 0)
        -- Der letzte Abstand im Fach gehört nicht in die Höhe --
        -- sonst steht unter jeder Reihe doppelte Luft.
        if h > 0 then h = h - STUFE end
        if h > hoch then hoch = h end
    end

    P.Hoehe(reihe, hoch)
    for _, fach in ipairs(faecher) do P.Hoehe(fach, hoch) end
    -- Fuer F.Neustapeln: wie hoch der Platz der Reihe im Stapel ihres
    -- Elternteils JETZT ist.
    reihe._sanaHoch = hoch
    -- Beim Neulegen rechnet der Stapel des Elternteils selbst weiter
    -- (F.Neustapeln, von innen nach aussen) -- der Merker dort wird
    -- NICHT hier fortgeschrieben, sonst zaehlte dieselbe Hoehe doppelt.
    if nurHoehe then return hoch end

    local eltern = reihe._sanaEltern
    if eltern and eltern._sanaY == reihe._sanaUnten then
        reihe._sanaUnten = (reihe._sanaOben or -EINZUG) - hoch - STUFE
        eltern._sanaY = reihe._sanaUnten
        -- UND DER PLATZ IM STAPEL WEISS ES (0.94.2). Der Merker oben
        -- steht jetzt für die NEUE Höhe; trüge der Platz weiter die 1
        -- vom Anlegen, rechnete das erste F.Neustapeln den Zuwachs als
        -- Unterschied aus und schriebe ihn ein ZWEITES Mal auf den
        -- Merker. Zu sehen am Kopf des Designers: die Reihe mit Vorlage,
        -- Breite und Höhe war 91 statt 46 hoch, weil Breite und Höhe in
        -- einer Reihe IM Fach stehen -- darunter klaffte eine Lücke.
        if reihe._sanaSlot then reihe._sanaSlot.hoehe = hoch end
        -- Eine Reihe darf in einem Fach liegen. Dann wächst auch die
        -- äußere Reihe mit.
        if eltern._sanaReihe then ReiheNachziehen(eltern._sanaReihe) end
    end
    return hoch
end

-- anzahl ist eine ZAHL (gleich breite Fächer) oder eine LISTE VON
-- GEWICHTEN (ungleich breite). {1, 1, 3} gibt drei Fächer, von denen
-- das letzte dreimal so breit ist wie die beiden ersten.
--
-- WARUM GEWICHTE UND NICHT BREITEN: eine Breite in Einheiten müsste
-- jeder Aufrufer gegen die Breite seines Elternteils rechnen, und
-- genau solche nachgerechneten Zahlen sind beim Fensterwechsel von
-- 596 auf 680 aus dem Ruder gelaufen (Oberflaeche/Designer.lua). Ein
-- Gewicht gilt immer.
--
-- Gebraucht seit 0.35.0 von der Klickseite: dort stehen sechs
-- Spalten nebeneinander, und die mit dem Zaubernamen braucht mehr als
-- ein Sechstel -- bei gleichen Fächern stand dort "Blit...".
function F.Spalten(eltern, anzahl)
    local gewichte = nil
    if type(anzahl) == "table" and #anzahl >= 1 then
        gewichte = {}
        local summe = 0
        for i, g in ipairs(anzahl) do
            local w = (type(g) == "number" and g > 0) and g or 1
            gewichte[i] = w
            summe = summe + w
        end
        gewichte.summe = summe
        anzahl = #gewichte
    else
        anzahl = (type(anzahl) == "number" and anzahl >= 1)
            and math.floor(anzahl) or 2
    end

    local reihe = Ohne("Frame", eltern)
    -- Nur die Höhe hier: die Breite kommt aus der Bemessung unten,
    -- und die Höhe gehört ReiheNachziehen -- ein P.Groesse in der
    -- Bemessung setzte sie bei jedem Zug am Fenster auf 1 zurück.
    P.Hoehe(reihe, 1)
    reihe._sanaEltern = eltern
    reihe._sanaOben = eltern._sanaY or -EINZUG
    Einhaengen(eltern, reihe, 1)
    -- Die Reihe waechst mit dem, was in ihre Faecher kommt -- beim
    -- Bauen und spaeter (ein Hinweis im Fach, der umbricht).
    reihe._sanaSlot.hoeheJetzt = function() return reihe._sanaHoch end
    reihe._sanaUnten = eltern._sanaY
    Anmelden(eltern, reihe)

    local faecher = {}
    reihe._sanaFaecher = faecher
    for i = 1, anzahl do
        local fach = Ohne("Frame", reihe)
        P.Hoehe(fach, 1)
        -- Ein Fach hat keinen eigenen Kopfabstand: sein erstes Element
        -- soll am oberen Rand der Reihe stehen. Und keinen seitlichen
        -- Rand: den hat die Reihe schon (siehe Einzug).
        fach._sanaY = 0
        fach._sanaEinzug = 0
        fach._sanaReihe = reihe
        faecher[i] = fach
    end

    -- Je Fach seine Breite, sein Versatz UND seine Nutzbreite. Bei
    -- gleichen Fächern ist das dieselbe Rechnung wie bisher, nur
    -- ausgeschrieben.
    --
    -- DREI DINGE, UND KEINES DARF FEHLEN: die Breite, weil das Fach
    -- sonst über seinen Nachbarn liegt; der PUNKT, weil der Versatz
    -- des zweiten Faches an der Breite des ersten hängt; und
    -- _sanaBreite, weil jeder Baustein IM Fach seine Breite dort
    -- erfragt -- bleibt die stehen, rechnen die Bausteine nach einem
    -- Zug am Fenster mit der Breite von gestern weiter.
    Bemessung(reihe, eltern, nil, function(gesamt)
        P.Breite(reihe, gesamt)
        local frei = gesamt - LUFT * (anzahl - 1)
        local breite = math.floor(frei / anzahl)
        if breite < 40 then breite = 40 end
        local x = 0
        for i = 1, anzahl do
            local b
            if gewichte then
                b = math.max(40,
                    math.floor(frei * gewichte[i] / gewichte.summe))
            else
                b = breite
            end
            local fach = faecher[i]
            P.Breite(fach, b)
            fach:ClearAllPoints()
            P.Punkt(fach, "TOPLEFT", reihe, "TOPLEFT", x, 0)
            fach._sanaBreite = b
            x = x + b + LUFT
        end
    end)

    return faecher
end

-- WO EIN BESCHRIFTETES FELD ANFAENGT -- und zwar an DERSELBEN Stelle
-- wie das zweite Fach einer Zweierreihe.
--
-- Bis 0.35.0 stand hier 45 % der Breite, und das stimmte mit nichts
-- ueberein: auf der Seite "Anordnen" begannen die beiden Knöpfe bei
-- x = 355 (das zweite Spaltenfach) und die Auswahl darunter bei 307.
-- Der Nutzer hat es gesehen -- "drei Buttons sind nicht in einer
-- senkrechten Flucht". GEMESSEN und nicht geschätzt: die 48
-- Unterschied sind genau (680 + 10) / 2 - 0,45 * 680.
--
-- Die Untergrenze von 80 bleibt: in einem schmalen Spaltenfach ist
-- die halbe Breite weniger, als eine Beschriftung braucht.
local function MarkenVersatz(b)
    return math.max(80, math.floor((b + LUFT) / 2))
end

-------------------------------------------------
-- F.Rollfach: ein Rollrahmen als Baustein
--
--     local inhalt, halter = F.Rollfach(eltern, höhe)
--
-- inhalt ist ein gewöhnlicher Stapelbehälter: er trägt _sanaY und
-- _sanaBreite, F.Regler/F.Haken/F.Liste und alles andere hängen sich
-- dort ein wie in eine Seite oder in ein Spaltenfach, und F.Alles
-- (inhalt) frischt sie auf. halter ist der äussere Rahmen. höhe ist
-- freiwillig: steht sie da, hängt der Halter mit dieser Höhe in den
-- Stapel des Elternteils; fehlt sie, verankert ihn der Aufrufer selbst
-- und spannt ihn zwischen seine Anker.
--
-- NACH DEM FUELLEN RUFT DER AUFRUFER halter.Nachmessen(). Das setzt die
-- Höhe des Inhaltsrahmens aus inhalt._sanaY und frischt das
-- Rollsystem auf; zurück kommt die gemessene Höhe. EINE Stelle und
-- kein zweites F.RollfachNachmessen(halter) daneben: die Funktion
-- schließt über inhalt und über die ScrollBox, eine freie Fassung
-- müsste beide am Halter wiederfinden -- dasselbe zweimal, und beim
-- nächsten Umbau lernt nur eine davon.
--
-- WARUM HIER UND NICHT IN DER SEITE, DIE ES BRAUCHT: Sanas Seiten
-- stapeln, bis die 440 nutzbaren Einheiten voll sind, und die nächste
-- Seite, die überläuft, schriebe das Rollsystem sonst ab. Eine Stelle,
-- die es kennt (dieselbe Begründung wie bei F.roh.Riegel).
--
-- DER GANZE UNTERBAU IST FRAMEXML-LUA UND STEHT IN KEINER API-DOKU:
-- "ScrollBox" hat in Blizzard_APIDocumentationGenerated null Treffer
-- (ausser einem unverwandten CatalogShopRebuildScrollBox). Also weder
-- IsProtectedFunction noch SecretArguments -- aber auch kein
-- Returns-Block, an dem sich W.Ruf gegen W.Gelingt entscheiden liesse.
-- Gelesen wird darum Blizzards eigener Code.
--
-- DIE TEILE, in beiden Quellbäumen an denselben Zeilen belegt:
--
--   * WowScrollBox -- ein Frame mit ScrollBoxMixin,
--     ScrollTemplates.xml:12, ausdrücklich "intended for static scroll
--     boxes", also der Weg OHNE Liste und ohne Datenanbieter. Genau
--     das Richtige für einen Stapel verschiedener Bedienelemente.
--     Er erbt ScrollBoxBaseTemplate, und das trägt clipChildren="true"
--     (ScrollBox.xml:20) -- das Abschneiden kommt also mit.
--   * MinimalScrollBar -- ein EVENTFRAME, kein Frame
--     (MinimalScrollBar.xml:15), 8 breit. Der Rahmentyp ist nicht
--     Zier: Blizzard legt ihn selbst mit
--     CreateFrame("EventFrame", nil, self, "MinimalScrollBar") an
--     (Blizzard_Menu/Menu.lua:1752, retail :1750), und die ScrollBox
--     eine Zeile darüber mit CreateFrame("Frame", ...).
--   * CreateScrollBoxLinearView(top, bottom, left, right, spacing) --
--     ScrollBoxLinearView.lua:302. OHNE Argumente, wie Blizzard es im
--     einzigen vollständigen Beispiel für diesen Weg selbst tut
--     (SocialContract.lua:34-38 mit SocialContract.xml:60-72).
--     Blizzards Polsterung aus der Optionsliste (10, 10, 25, 0, 9 --
--     Blizzard_SettingsList.lua:52-55) gehört NICHT hierher: sie
--     polstert eine LISTE mit vielen Einträgen, und in dieser Sicht
--     liegt genau EIN Rahmen. Der Abstand zwischen Einträgen wird mit
--     math.max(#frames - 1, 0) multipliziert (:298) und ist bei einem
--     Rahmen immer null; der linke Rand und der obere wären ein
--     zweiter Einzug neben dem, den Einhängen schon legt.
--   * ScrollUtil.InitScrollBoxWithScrollBar(box, balken, sicht) --
--     ScrollUtil.lua:144.
--   * ScrollUtil.AddManagedScrollBarVisibilityBehavior(box, balken) --
--     ScrollUtil.lua:350. Blendet den Balken aus, solange nichts zu
--     rollen ist (EvaluateVisibility :319-325 fragt
--     HasScrollableExtent). OHNE die beiden Ankerlisten, und das ist
--     eine Entscheidung: mit ihnen ruft EvaluateVisibility
--     box:ClearAllPoints() und setzt die Anker neu (:334-344) -- die
--     ScrollBox wäre also mit Balken schmaler als ohne. Sanas
--     Bedienelemente lesen ihre Breite beim BAUEN aus
--     inhalt._sanaBreite; eine Breite, die sich hinterher ändert,
--     erreicht sie nicht mehr. Darum bleiben die 20 rechts immer
--     reserviert -- so hält es Blizzard in seiner eigenen Optionsliste
--     auch, dort steht DIESELBE Ankerliste zweimal
--     (Blizzard_SettingsList.lua:79-84, BOTTOMRIGHT -20 in beiden
--     Fällen), also "Balken weg, Kasten bleibt".
--
-- DIE REIHENFOLGE IST NICHT BELIEBIG. ScrollBoxMixin:SetView ruft
-- view:ReparentScrollChildren(self:GetChildren()) (ScrollBox.lua:914,
-- die Datei ist zwischen den Bäumen byteidentisch), und
-- ReparentScrollChildren nimmt jedes Kind, bei dem child.scrollable
-- wahr ist (ScrollBoxLinearView.lua:262). Das ist ein SCHLICHTES
-- LUA-FELD und kein XML-KeyValue -- der Inhaltsrahmen lässt sich also
-- ganz in Lua bauen. Daraus die Folge: erst die ScrollBox, dann der
-- Inhalt ALS KIND der ScrollBox mit .scrollable = true, und ERST
-- DANACH InitScrollBoxWithScrollBar. Wer den Inhalt nachträglich
-- anlegt, hat einen Rahmen, den die Sicht nie zu sehen bekommt: er
-- bleibt am Platz stehen und rollt nicht.
--
-- DER RUECKFALL IST PFLICHT. Fehlt dem Client das Rollsystem oder eine
-- der beiden Vorlagen, bekommt der Aufrufer trotzdem einen brauchbaren
-- inhalt: einen gewöhnlichen Rahmen am Halter, und der Halter
-- schneidet ab (SetClipsChildren). Dann ist der untere Teil des
-- Inhalts nicht zu erreichen -- aber er läuft auch nicht über das
-- Fenster hinaus, und das ist der schwächere der beiden Fehlschläge.
-- SetClipsChildren hat in BEIDEN Dokus
-- (SimpleFrameAPIDocumentation.lua:1217, gleiche Zeile)
-- SecretArguments = "AllowedWhenUntainted", KEINEN Returns-Block und
-- KEIN IsProtectedFunction -- also W.Gelingt.
--
-- WELCHER WEG LIEF, sagt K.rollfach (/sana kann) für den Client und
-- halter.rollt für dieses eine Fach; F.RollfachBericht() zählt beides
-- zusammen.
-------------------------------------------------

-- Die Breite des Balkens: MinimalScrollBar.xml:15, <Size x="8" y="560"/>.
-- Das Fach rechts daneben: Blizzard reserviert 20
-- (Blizzard_SettingsList.lua:82 BOTTOMRIGHT -20, und
-- Blizzard_DamageMeter/DamageMeterSourceWindow.lua:96
-- withBarXOffset = 20) -- 8 für den Balken, der Rest ist Luft.
local ROLL_BALKEN = 8
local ROLL_FACH = 20
local ROLL_LUFT = 6    -- Spalt zwischen Inhalt und Balken

-- WIE BREIT DER INHALT EINES ROLLFACHS WIRKLICH IST.
--
-- Das Sichtfenster ist um den Balken schmaler als die Spalte. Wer
-- seine Bausteine auf die SPALTENbreite rechnet, schiebt sie unter den
-- Balken und darüber hinaus -- genau das war in 0.47.0 in der rechten
-- Designerspalte zu sehen: der zweite Regler lag unter dem Balken, und
-- die Zahl dahinter war abgeschnitten.
--
-- IMMER abgezogen, auch auf einem Client ohne Rollsystem. Dort bleiben
-- rechts zwanzig Einheiten Luft -- das ist sichtbar und harmlos. Die
-- Gegenrechnung wäre ein Layout, das je Client anders aussieht, und
-- eine Prüfung, die in zwei Welten zwei Zahlen messen müsste.
--
-- UND EIN SPALT DAZU (0.49.1). Bis dahin war der Abzug genau die
-- Balkenspur, der Inhalt also GENAU so breit wie das Sichtfenster --
-- und F.Regler setzt seine Zahl rechtsbündig an den rechten Rand
-- (TOPRIGHT, SetJustifyH("RIGHT")). Die Zahl endete damit auf der
-- Schnittkante der ScrollBox und klebte am Balken; gemeldet wurde es
-- als „rechts werden immer noch Werte abgeschnitten“, mit
-- Bildschirmfoto. Sechs Einheiten sind die Luft, die jeder andere
-- Baustein zu seinem Nachbarn auch hat.
function F.RollfachBreite(breite)
    local b = type(breite) == "number" and breite or inhaltBreite
    return math.max(60, b - ROLL_FACH - ROLL_LUFT)
end

local rollGebaut, rollRollend = 0, 0

-- breite ist freiwillig und geht an Nutzbreite weiter -- genau wie bei
-- jedem anderen Baustein. Oberflaeche/Designer.lua braucht sie: seine
-- rechte Spalte hängt in haupt, und haupt trägt keine Nutzbreite,
-- weil darin ZWEI Spalten verschiedener Breite liegen.
-- Fächer, deren Höhe aus F.NutzHoehe() kommt. Sie melden sich hier
-- an, und F.HoehenNachziehen() rechnet sie neu -- gerufen wird das
-- beim Ziehen am Fenster (0.50.0).
--
-- EINE LISTE UND KEIN DURCHLAUF DURCH DIE RAHMEN: wer die Fächer
-- über GetChildren() suchte, fande auch die, die ihre Höhe fest
-- gesetzt haben, und zoege sie mit.
local hoehenNachzieher = {}

-- EINEN STAPEL NEU LEGEN: dieselbe Rechnung wie beim Bauen, mit den
-- Hoehen von jetzt. Gibt zurueck, um wie viel sein Ende gewandert ist.
local function StapelLegen(eltern)
    local stapel = eltern._sanaStapel
    if not stapel or #stapel == 0 then return 0 end
    -- WER SEINE TEILE SELBST LEGT, WIRD IN RUHE GELASSEN. Die rechte
    -- Spalte des Designers haengt ihre Bedienelemente zwar ueber die
    -- Bausteine ein, legt sie danach aber selbst (zwei nebeneinander,
    -- nur die geltenden -- Designer.Umlegen). Ein Neulegen hier
    -- risse sie an die Stellen zurueck, an denen sie beim Bauen
    -- vorlaeufig hingen. Gefunden von Pruefung/ziehen_dry.lua in der
    -- kargen Welt.
    if eltern._sanaLegtSelbst then return 0 end
    -- Das Ende des Stapels ist das TIEFSTE Teil, nicht das letzte:
    -- uebereinanderliegende Faecher enden an verschiedenen Stellen.
    local function Ende()
        local tief = nil
        for i = 1, #stapel do
            local u = stapel[i].y - (stapel[i].gelegt or stapel[i].hoehe)
            if not tief or u < tief then tief = u end
        end
        return tief
    end
    local altEnde = Ende()
    for i = 1, #stapel do
        local e = stapel[i]
        local y = e.y
        if e.nach then
            y = e.nach.y - e.nach.gelegt - STUFE
        elseif e.gleich then
            y = e.gleich.y
        end
        e.gelegt = SlotHoehe(e)
        if math.abs(y - e.y) > 0.001 then
            e.y = y
            P.Punkt(e.element, "TOPLEFT", eltern, "TOPLEFT", Einzug(eltern), y)
        end
    end
    local delta = Ende() - altEnde
    if delta ~= 0 then
        eltern._sanaY = (eltern._sanaY or 0) + delta
    end
    -- Ein Fach in einer Reihe: die Reihe ist so hoch wie ihr hoechstes
    -- Fach. Ihr eigener Platz im Stapel DARUEBER kommt gleich dran --
    -- die Liste laeuft von innen nach aussen.
    if eltern._sanaReihe then ReiheNachziehen(eltern._sanaReihe, true) end
    return delta
end

-- ALLE STAPEL, VON INNEN NACH AUSSEN. stapelListe steht in der
-- Reihenfolge des Entstehens, und ein Elternteil bekommt seinen
-- Stapel, bevor in eines seiner Faecher etwas gehaengt wird -- rueck-
-- waerts gelesen kommen also die Kinder zuerst.
-- Fuer einen Behaelter, der seine Teile selbst legt (siehe StapelLegen).
function F.LegtSelbst(eltern)
    if type(eltern) == "table" then eltern._sanaLegtSelbst = true end
    return eltern
end

function F.Neustapeln()
    local bewegt = 0
    for i = #stapelListe, 1, -1 do
        if StapelLegen(stapelListe[i]) ~= 0 then bewegt = bewegt + 1 end
    end
    return bewegt
end

-- DREI SCHRITTE, IN DIESER REIHENFOLGE:
--   1. neu stapeln -- ein Hinweis kann durch die Breite hoeher
--      geworden sein, und der Inhalt eines Rollfachs damit laenger;
--   2. die Faecher, deren Hoehe am Fenster haengt, rechnen nach und
--      messen ihren Inhalt;
--   3. noch einmal stapeln -- was UNTER so einem Fach steht, rueckt
--      mit seiner neuen Hoehe.
function F.HoehenNachziehen()
    F.Neustapeln()
    for i = 1, #hoehenNachzieher do
        W.Gelingt(hoehenNachzieher[i])
    end
    F.Neustapeln()
    return #hoehenNachzieher
end

-- DASSELBE FUER DIE BREITE (0.57.0). Verlangt war, das Hauptfenster
-- "variabel" zu machen; bis 0.56.0 ging nur die Höhe, und der Grund
-- stand im Kommentar bei GriffBauen(): jeder Baustein hängt oben
-- links und bekommt seine Breite EINMAL beim Bauen.
--
-- DER UNTERSCHIED ZUR HÖHE, und er ist der ganze Aufwand: ein
-- Baustein behält seine Höhe, wenn das Fenster wächst -- er rutscht
-- nur. Seine BREITE aber ist eine Rechnung aus der Spaltenbreite
-- (Marke, Schiene, Kasten, zwei Haelften), und die muss noch einmal
-- laufen. Darum legt jeder Baustein seine Rechnung hier ab, statt sie
-- im Rumpf zu verbrauchen.
local breitenNachzieher = {}

-- Die EINE Stelle, an der ein Baustein seine Bemessung abgibt. Sie
-- läuft SOFORT -- damit der Weg beim Bauen genau derselbe ist wie
-- später beim Ziehen. Zwei Wege wären zwei Wahrheiten darüber,
-- wie breit eine Marke ist (Regel 11).
Bemessung = function(halter, eltern, breite, fn)
    local function Lauf()
        fn(Nutzbreite(eltern, breite))
    end
    Lauf()
    breitenNachzieher[#breitenNachzieher + 1] = Lauf
    if halter then halter.Bemessen = Lauf end
    return halter
end
F.Bemessung = Bemessung

function F.BreitenNachziehen()
    for i = 1, #breitenNachzieher do
        W.Gelingt(breitenNachzieher[i])
    end
    return #breitenNachzieher
end

-- höhe darf eine ZAHL oder eine FUNKTION sein (0.50.0). Eine
-- Funktion heißt: "diese Höhe hängt am Fenster" -- das Fach rechnet
-- sie beim Anlegen und noch einmal, sooft sich das Fenster ändert.
-- Eine Zahl bleibt eine Zahl; ein Fach, dessen Höhe aus zwei
-- gegenueberliegenden Ankern kommt (die Designerspalten), bekommt gar
-- keine und misst sich ohnehin selbst.
function F.Rollfach(eltern, hoehe, breite)
    local function HoeheJetzt()
        if type(hoehe) == "function" then
            local w = W.Zahl(W.Ruf(hoehe))
            return (w and w > 0) and w or nil
        end
        return (type(hoehe) == "number" and hoehe > 0) and hoehe or nil
    end
    local h = HoeheJetzt()

    local halter = Ohne("Frame", eltern)
    if h then
        P.Hoehe(halter, h)
        Einhaengen(eltern, halter, h)
        -- EIN FACH, DAS MIT DEM FENSTER WAECHST, sagt dem Stapel,
        -- wie hoch es JETZT ist (siehe Einhaengen/F.Neustapeln). Eine
        -- feste Hoehe aendert sich nie.
        if type(hoehe) == "function" then
            -- DIE GERECHNETE Hoehe, nicht die gemessene: P.Hoehe
            -- rastet auf Bildpunkte, der Stapel rechnet mit der
            -- ungerasteten Zahl -- wer hier GetHeight fragte, laege
            -- um Bruchteile daneben, und das Teil darunter faende
            -- seinen Vorgaenger nicht.
            halter._sanaHoeheRoh = h
            halter._sanaSlot.hoeheJetzt = function()
                return halter._sanaHoeheRoh
            end
        end
    end
    Anmelden(eltern, halter)

    -- GEFRAGT WIRD ZUR LAUFZEIT, und zwar an zwei getrennten Stellen,
    -- weil es zwei getrennte Fragen sind: ob der Client das Rollsystem
    -- überhaupt hat (Kern/Faehigkeiten, K.rollfach -- dort gehört
    -- "kann dieser Client das?" hin), und ob er die beiden Vorlagen
    -- trägt (das sieht erst der Versuch, und MitVorlage macht ihn).
    local rollbox, balken, inhalt
    local rollt = S.kern.kann.rollfach and true or false
    if rollt then
        rollbox = MitVorlage("Frame", halter, "WowScrollBox")
        balken = MitVorlage("EventFrame", halter, "MinimalScrollBar")
        rollt = (rollbox ~= nil) and (balken ~= nil)
    end

    if rollt then
        P.Hoehe(rollbox, h or 1)
        P.Punkt(rollbox, "TOPLEFT", halter, "TOPLEFT", 0, 0)
        -- Der Balken rechts an der ScrollBox, über die ganze Höhe --
        -- so hängt Blizzard ihn selbst (Blizzard_SettingsList.xml:54-55:
        -- TOPLEFT an ScrollBox TOPRIGHT, BOTTOMLEFT an BOTTOMRIGHT).
        -- Die Breite bringt die Vorlage mit (ROLL_BALKEN, 8); zwei
        -- gegenüberliegende Anker geben ihm die Höhe.
        P.Punkt(balken, "TOPLEFT", rollbox, "TOPRIGHT", 0, 0)
        P.Punkt(balken, "BOTTOMLEFT", rollbox, "BOTTOMRIGHT", 0, 0)

        inhalt = Ohne("Frame", rollbox)
        -- DIESES FELD ist der ganze Vertrag mit der Sicht, siehe oben.
        inhalt.scrollable = true
        P.Hoehe(inhalt, 1)

        -- KEIN eigener Riegel auf sicht ~= nil: SetView wirft bei
        -- einer fehlenden oder untauglichen Sicht von sich aus
        -- (ScrollBox.lua:56-65, "requires a valid view"), und
        -- W.Gelingt fängt genau das. Ein Riegel davor wäre ein
        -- zweiter vor demselben Tor und von keinem Lauf zu erreichen.
        local sicht = W.Ruf(CreateScrollBoxLinearView)
        rollt = W.Gelingt(ScrollUtil.InitScrollBoxWithScrollBar,
                          rollbox, balken, sicht)
        if rollt then
            W.Gelingt(ScrollUtil.AddManagedScrollBarVisibilityBehavior,
                      rollbox, balken)
        else
            -- Halb aufgebaut ist schlimmer als gar nicht: der
            -- Inhaltsrahmen hing an einer ScrollBox ohne Sicht und
            -- wäre nie wieder zu sehen. Also alles wegräumen und den
            -- Rückfall unten nehmen.
            rollbox:Hide()
            balken:Hide()
            inhalt:Hide()
            rollbox, balken, inhalt = nil, nil, nil
        end
    else
        if rollbox then rollbox:Hide() end
        if balken then balken:Hide() end
        rollbox, balken = nil, nil
    end

    if not inhalt then
        inhalt = Ohne("Frame", halter)
        P.Hoehe(inhalt, 1)
        P.Punkt(inhalt, "TOPLEFT", halter, "TOPLEFT", 0, 0)
        W.Gelingt(halter.SetClipsChildren, halter, true)
    end

    -- Ein Stapelbehälter wie ein Spaltenfach: der erste Baustein sitzt
    -- oben am Rand (F.Spalten setzt seinen Fächern aus demselben Grund
    -- 0 und nicht -EINZUG), und die Breite sagt Nutzbreite weiter.
    inhalt._sanaY = 0

    local function Nachmessen()
        -- Die Höhe des Inhalts steht im Stapelmerker. Der LETZTE
        -- Abstand gehört nicht dazu -- sonst hängt unter dem letzten
        -- Bedienelement eine Stufe Luft, die mitrollt (dieselbe
        -- Rechnung wie in ReiheNachziehen).
        local hoch = -(inhalt._sanaY or 0)
        if hoch > STUFE then hoch = hoch - STUFE end
        -- MINDESTENS 1, auch wenn gar nichts drin ist. Blizzard sagt
        -- den Grund in seiner eigenen XML: das Rollziel bekommt
        -- <Size x="1" y="1"/> mit dem Kommentar "For reliability
        -- reasons, always ensure this has a valid rect"
        -- (ScrollBox.xml:34), und ScrollBoxBaseMixin:Layout setzt aus
        -- demselben Grund einen nonZeroExtent (ScrollBox.lua:196-207).
        if hoch < 1 then hoch = 1 end
        P.Hoehe(inhalt, hoch)

        if rollbox then
            -- Die SICHTHOEHE kommt vom Halter und nicht aus höhe: der
            -- Aufrufer darf ihn selbst verankert haben, und dann ist
            -- seine gemessene Höhe die einzige Wahrheit darüber.
            local sicht = W.Zahl(W.Ruf(halter.GetHeight, halter))
            if sicht then P.Hoehe(rollbox, sicht) end
            -- MIT immediately. Ohne das Argument hängt FullUpdate die
            -- Rechnung an ein OnUpdate-Skript (ScrollBox.lua:133-145)
            -- und die Sicht kennt die neue Höhe erst im nächsten Bild
            -- -- der Aufrufer messe aber JETZT.
            W.Gelingt(rollbox.FullUpdate, rollbox, true)
        end
        return hoch
    end

    -- DIE REIHENFOLGE IST HIER DIE GANZE SACHE: erst setzen, dann
    -- messen, und zwar in dieser Bemessung und nicht im Rumpf -- sonst
    -- stuende _sanaBreite nach einem Zug am Fenster auf der Breite von
    -- gestern, und jeder Baustein IM Fach rechnete damit weiter.
    --
    -- GEMESSEN, NICHT GERECHNET -- und darum auch in beiden Fällen
    -- richtig: rollt das Fach, ist der Inhalt um den Balken schmaler
    -- als die Spalte; rollt es nicht, ist er die Spalte selbst.
    --
    -- WER SIE VON AUSSEN ÜBERSCHREIBT, nimmt sich genau diesen Riegel
    -- weg. Der Designer tat das bis 0.47.1 mit der SPALTENbreite, und
    -- damit stand jeder zweite Regler seiner rechten Spalte unter dem
    -- Rollbalken -- gemeldet als „das Interface ist rechts
    -- abgeschnitten“.
    --
    -- Nachmessen() zuletzt: die Rollweite hängt an der Breite des
    -- Inhalts, und erst hier steht sie.
    Bemessung(halter, eltern, breite, function(b)
        P.Breite(halter, b)
        if rollbox then
            P.Breite(rollbox, b - ROLL_FACH)
            P.Breite(inhalt, b - ROLL_FACH)
        else
            P.Breite(inhalt, b)
        end
        inhalt._sanaBreite = inhalt:GetWidth()
        Nachmessen()
    end)

    rollGebaut = rollGebaut + 1
    if rollbox then rollRollend = rollRollend + 1 end

    halter.inhalt = inhalt
    halter.rollbox = rollbox
    halter.balken = balken
    halter.rollt = rollbox ~= nil
    halter.Nachmessen = Nachmessen
    -- An den Auffrischer der Seite anhängen, über denselben Weg, den
    -- F.Spalten für seine Fächer nimmt: dann greifen F.Alles und
    -- F.SperrenAlle vom ELTERNTEIL aus durch das Rollfach hindurch und
    -- müssen es nicht kennen.
    halter._sanaFaecher = {inhalt}
    halter.Auffrischen = function() return true end

    -- WER BEIM ZIEHEN AM FENSTER NACHRECHNET -- und wer nicht.
    -- Drei Fälle, und die Unterscheidung ist genau die, mit der das
    -- Fach gebaut wurde:
    --
    --   Funktion  "meine Höhe hängt am Fenster": neu rechnen und
    --             setzen (die Laschenfaecher, das Fach der
    --             Klickseite).
    --   nichts    "ich hänge an zwei Ankern und messe mich selbst"
    --             (die beiden Designerspalten): die Höhe kommt vom
    --             Rahmen, aber die ROLLWEITE muss nachgerechnet
    --             werden -- sonst rollt eine Spalte nach dem Ziehen
    --             weiter über die alte Sichthoehe.
    --   Zahl      "so hoch und nicht anders": in Ruhe lassen.
    if type(hoehe) == "function" then
        hoehenNachzieher[#hoehenNachzieher + 1] = function()
            local neu = HoeheJetzt()
            if not neu then return end
            halter._sanaHoeheRoh = neu
            P.Hoehe(halter, neu)
            -- Nachmessen holt die Sichthoehe vom HALTER (siehe dort)
            -- -- die eine Zeile darüber ist also alles, was das Fach
            -- von der neuen Fensterhoehe wissen muss.
            Nachmessen()
        end
    elseif hoehe == nil then
        hoehenNachzieher[#hoehenNachzieher + 1] = Nachmessen
    end
    return inhalt, halter
end

-- Für die Fehlersuche: welcher Weg auf diesem Client lief.
function F.RollfachBericht()
    return {
        "Rollsystem: " .. (S.kern.kann.rollfach and "ja" or "nein"),
        "Rollfaecher: " .. rollGebaut .. ", mit Rollbalken: " .. rollRollend,
    }
end

-------------------------------------------------
-- Baukasten
--
-- Jeder Baustein liefert einen Halter mit halter.Auffrischen(). Jede
-- Blizzard-Vorlage hat einen Rückfall: auf dem anderen Client fehlt
-- immer etwas, und das Fenster muss trotzdem aufgehen.
-------------------------------------------------

-- Überschrift. text darf eine Funktion sein; dann liest Auffrischen
-- den Text neu.
function F.Ueberschrift(eltern, text, schrift)
    local halter = Ohne("Frame", eltern)
    Einhaengen(eltern, halter, 20)
    Anmelden(eltern, halter)

    -- BLIZZ_KOPFSCHRIFT und nicht GameFontNormalLarge: so beschriftet
    -- Blizzard seine eigene Gruppenüberschrift
    -- (SettingsListSectionHeaderTemplate, Blizzard_SettingControls.xml:12).
    -- Dieselbe Größe, nur weiß statt gelb -- die HÖHE der Vorlage
    -- (45) ist NICHT übernommen, siehe den Masseblock oben.
    local t = Text(halter, schrift or BLIZZ_KOPFSCHRIFT)
    t:SetPoint("TOPLEFT", halter, "TOPLEFT", 0, 0)
    t:SetJustifyH("LEFT")

    local function Stellen()
        local wert = text
        if type(wert) == "function" then wert = wert() end
        t:SetText(type(wert) == "string" and wert or "")
    end
    Stellen()

    -- Eine Überschrift nimmt KEINE eigene Breite entgegen -- darum
    -- geht nil an Bemessung, und Nutzbreite fragt den Eltern.
    Bemessung(halter, eltern, nil, function(b)
        P.Groesse(halter, b, 20)
        t:SetWidth(b)
    end)

    halter.text = t
    halter.Auffrischen = Auffrischer(halter, Stellen)
    return halter
end

-- Ein mehrzeiliger Hinweis. Kein Teil des Vertrags, aber die
-- Anordnen-Seite braucht ihn und eine eigene Fassung dort wäre eine
-- Kopie von F.Ueberschrift.
-------------------------------------------------
-- F.Tabellenzeile: Titel | Erklaerung | Knopf (0.133.0)
--
-- Gemeldet mit Bild der Seite "Erste Schritte": "die Texte sind
-- schlecht zu lesen, die Zeilenabstaende etwas eng, ich schlage einen
-- tabellarischen Aufbau vor". Bis hierher stand der Titel als
-- Ueberschrift neben einem Knopf ueber die halbe Breite, und der Text
-- lief darunter ueber das ganze Fenster.
--
-- DREI SPALTEN: links der Titel (TITEL_ANTEIL der Breite), in der Mitte
-- die Erklaerung, rechts ein schmaler Knopf -- in jeder Zeile an
-- derselben Stelle. Jede zweite Zeile ist leicht hinterlegt ("hell"),
-- damit das Auge in der Zeile bleibt.
--
-- DER DURCHSCHUSS kommt aus FontString:SetSpacing
-- (SimpleFontStringAPIDocumentation). Die Mittelspalte ist zudem
-- schmaler als das Fenster: kuerzere Zeilen lesen sich leichter.
--
-- DIE HOEHE WIRD GEMESSEN, wie bei F.Hinweis: die hoehere der beiden
-- Textspalten, mindestens der Knopf, dazu der Rand oben und unten.
-------------------------------------------------
F.TABELLE = {TITEL_ANTEIL = 0.27, KNOPF = 92, LUFT = 14, RAND = 7,
    DURCHSCHUSS = 3}

function F.Tabellenzeile(eltern, titel, text, knopfText, tun, hell)
    local T = F.TABELLE
    local halter = Ohne("Frame", eltern)

    local grund = halter:CreateTexture(nil, "BACKGROUND")
    grund:SetAllPoints(halter)
    W.Gelingt(grund.SetColorTexture, grund, 1, 1, 1, hell and 0.045 or 0.015)
    halter.grund = grund
    halter.hell = hell and true or false

    local kopf = Text(halter, "GameFontNormal")
    kopf:SetPoint("TOPLEFT", halter, "TOPLEFT", T.RAND, -T.RAND)
    kopf:SetJustifyH("LEFT")
    W.Gelingt(kopf.SetJustifyV, kopf, "TOP")
    W.Gelingt(kopf.SetSpacing, kopf, T.DURCHSCHUSS)
    kopf:SetText(type(titel) == "string" and titel or "")

    local t = Text(halter, "GameFontHighlight")
    t:SetJustifyH("LEFT")
    W.Gelingt(t.SetJustifyV, t, "TOP")
    W.Gelingt(t.SetSpacing, t, T.DURCHSCHUSS)
    t:SetText(type(text) == "string" and text or "")

    local knopf = nil
    if type(tun) == "function" then
        knopf = KnopfRoh(halter, knopfText, tun, T.KNOPF, ZEILE)
        P.Punkt(knopf, "TOPRIGHT", halter, "TOPRIGHT", -T.RAND, -T.RAND + 3)
    end

    local hoehe = 40
    Bemessung(halter, eltern, nil, function(b)
        local kopfBreite = math.floor(b * T.TITEL_ANTEIL)
        local rechts = knopf and (T.KNOPF + T.LUFT) or 0
        local textBreite = math.max(80,
            b - 2 * T.RAND - kopfBreite - T.LUFT - rechts)
        kopf:SetWidth(kopfBreite)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", halter, "TOPLEFT",
            T.RAND + kopfBreite + T.LUFT, -T.RAND)
        t:SetWidth(textBreite)
        local h1 = W.Zahl(W.Ruf(kopf.GetStringHeight, kopf)) or 12
        local h2 = W.Zahl(W.Ruf(t.GetStringHeight, t)) or 12
        local h = math.max(h1, h2, knopf and (ZEILE - 6) or 0)
        hoehe = math.ceil(h) + 2 * T.RAND
        P.Groesse(halter, b, hoehe)
    end)
    Einhaengen(eltern, halter, hoehe)
    halter._sanaSlot.hoeheJetzt = function() return hoehe end
    Anmelden(eltern, halter)

    halter.kopf, halter.text, halter.knopf = kopf, t, knopf
    halter.tabellenzeile = true
    halter.Auffrischen = function() return true end
    return halter
end

function F.Hinweis(eltern, text, breite)
    local halter = Ohne("Frame", eltern)

    local t = Text(halter, "GameFontHighlight")
    t:SetPoint("TOPLEFT", halter, "TOPLEFT", 0, 0)
    t:SetJustifyH("LEFT")

    local function Stellen()
        local wert = text
        if type(wert) == "function" then wert = wert() end
        t:SetText(type(wert) == "string" and wert or "")
    end
    Stellen()

    -- Höhe MESSEN, nicht raten: ein langer Hinweis bricht auf drei
    -- Zeilen um, und was darunter im Stapel hängt, muss entsprechend
    -- weiterrücken.
    --
    -- UND DIE HÖHE GEHOERT MIT IN DIE BEMESSUNG (0.57.0): sie FOLGT
    -- der Breite. Ein schmaleres Fenster bricht denselben Text auf
    -- eine Zeile mehr um -- ein Halter, der seine alte Höhe behielte,
    -- schnitte die letzte Zeile ab.
    local hoehe = 40
    Bemessung(halter, eltern, breite, function(b)
        t:SetWidth(b)
        local h = W.Zahl(W.Ruf(t.GetStringHeight, t))
        if not h or h < 12 then h = 40 end
        hoehe = math.max(16, math.ceil(h) + 4)
        P.Groesse(halter, b, hoehe)
    end)
    -- Eingehaengt wird mit der GEMESSENEN Höhe -- die Bemessung
    -- läuft sofort und hat sie hier schon hinterlegt.
    Einhaengen(eltern, halter, hoehe)
    -- DIE HOEHE FOLGT DER BREITE -- und der Stapel darunter muss es
    -- erfahren (F.Neustapeln).
    halter._sanaSlot.hoeheJetzt = function() return hoehe end
    Anmelden(eltern, halter)

    halter.text = t
    halter.Auffrischen = Auffrischer(halter, Stellen)
    return halter
end

-- Trenner. Eine Farbfläche, keine Vorlage -- SetColorTexture braucht
-- keine Datei und kann darum auf keinem Client fehlen.
-------------------------------------------------
-- DAS INFO-SYMBOL (0.117.0)
--
-- Verlangt: "kleine Info-Symbole an Funktionen ... dann waere das
-- immer zur Hand". Die Texte stehen in Oberflaeche/Hilfetexte.lua, je
-- Seite nach Beschriftung. Jeder Baustein unten ruft F.Info mit seiner
-- Beschriftung; steht fuer die Seite, die gerade gebaut wird
-- (F.hilfeSeite), ein Text da, haengt hinter der Beschriftung ein
-- kleines "i", und beim Ueberfahren erscheint das Hinweisfenster.
--
-- OHNE TEXT KEIN SYMBOL -- ein "i", das nichts sagt, waere schlimmer
-- als keines. Was auf einer Seite OHNE Text blieb, steht in
-- F.infoOhne[seite]; der Trockenlauf liest es.
--
-- DAS SYMBOL STEHT HINTER DEM TEXT, nicht am Ende der Spalte: dort
-- stuende es neben dem naechsten Bedienelement und saehe aus, als
-- gehoere es zu dem. Die Textbreite kommt aus GetStringWidth; ist die
-- Beschriftung laenger als ihre Spalte, rueckt das Symbol an deren
-- Ende.
--
-- EIN ELEMENT OHNE BESCHRIFTUNG (eine Liste, deren Text in ihr selbst
-- steht) bekommt kein Symbol; das Hinweisfenster haengt dann am
-- Element selbst (HookScript -- das eigene OnEnter bleibt).
--
-- GameTooltip kann fehlen (Blizzard_GameTooltip ist ein eigenes
-- Addon): dann gibt es das Symbol, aber kein Fenster. Das ist der Fall
-- einer Pruefwelt, nicht der eines Spielers.
-------------------------------------------------
F.hilfeSeite = nil
F.infoOhne = {}
F.infoKnoepfe = {}
local INFO_KANTE = 11
local INFO_UEBER = 6

-- ABSCHALTBAR (0.117.1), kontoweit wie die Sprache: wer das Addon
-- kennt, braucht die Symbole nicht mehr. Gespeichert wird nur das
-- "aus" -- ein fehlender Wert heisst an.
function F.HilfeAn()
    local p = _G.SanaProfile
    return not (type(p) == "table" and p["hilfeAus"] == true)
end
function F.HilfeSetzen(an)
    if type(_G.SanaProfile) ~= "table" then return false end
    _G.SanaProfile["hilfeAus"] = (not an) and true or nil
    for _, k in ipairs(F.infoKnoepfe) do
        if an then W.Gelingt(k.Show, k) else W.Gelingt(k.Hide, k) end
    end
    return true
end

local function InfoZeigen(anker, titel, text)
    if not F.HilfeAn() then return false end
    local t = _G and _G["GameTooltip"]
    if type(t) ~= "table" then return false end
    if not W.Gelingt(t.SetOwner, t, anker, "ANCHOR_RIGHT") then return false end
    W.Gelingt(t.ClearLines, t)
    W.Gelingt(t.SetText, t, Lz(titel), 1, 1, 1)
    -- true am Ende: umbrechen. Ohne das waere ein Satz eine Zeile ueber
    -- den halben Bildschirm.
    W.Gelingt(t.AddLine, t, Lz(text), 0.82, 0.82, 0.82, true)
    W.Gelingt(t.Show, t)
    return true
end
local function InfoWeg()
    local t = _G and _G["GameTooltip"]
    if type(t) == "table" then W.Gelingt(t.Hide, t) end
end

function F.InfoText(schluessel, seite)
    local H = S.oberflaeche.hilfe
    seite = seite or F.hilfeSeite
    if type(H) ~= "table" or type(seite) ~= "string"
        or type(H[seite]) ~= "table" or type(schluessel) ~= "string" then
        return nil
    end
    local text = H[seite][schluessel]
    return (type(text) == "string" and text ~= "") and text or nil
end

-- "titel" (0.119.1): die Ueberschrift des Hinweisfensters, wenn sie
-- NICHT der Schluessel ist. Gebraucht, wo die Beschriftung vom Client
-- kommt ("Ziel" heisst im englischen Client "Target") und darum kein
-- Schluessel sein kann: die Seite reicht dann einen festen Schluessel
-- und die Beschriftung als Titel. Der Baustein hat mit der Beschriftung
-- schon selbst gefragt und nichts gefunden; dieser Vermerk faellt weg.
function F.Info(halter, schluessel, marke, titel)
    if type(halter) ~= "table" or type(schluessel) ~= "string"
        or schluessel == "" then return nil end
    local seite = F.hilfeSeite
    if type(seite) ~= "string" then return nil end
    if type(titel) == "string" and F.infoOhne[seite] then
        F.infoOhne[seite][titel] = nil
    end
    local text = F.InfoText(schluessel, seite)
    if not text then
        F.infoOhne[seite] = F.infoOhne[seite] or {}
        F.infoOhne[seite][schluessel] = true
        return nil
    end
    local kopf = (type(titel) == "string" and titel ~= "") and titel or schluessel
    halter.infoText, halter.infoTitel = text, kopf

    marke = marke or halter.marke or halter.text
    if type(marke) ~= "table" then
        local ziel = halter.liste or halter.knopf or halter.kasten
        if type(ziel) == "table" and type(ziel.HookScript) == "function" then
            W.Gelingt(ziel.HookScript, ziel, "OnEnter", function(selbst)
                InfoZeigen(selbst, kopf, text)
            end)
            W.Gelingt(ziel.HookScript, ziel, "OnLeave", InfoWeg)
            halter.infoAn = ziel
        end
        return nil
    end

    local k = Ohne("Frame", halter)
    P.Groesse(k, INFO_KANTE, INFO_KANTE)
    -- Der Rand als OPTION und nicht nachgesetzt: so kennt ihn der
    -- Themenwechsel (St.Umfaerben faerbt mit den Optionen des Baus).
    St.Flaeche(k, {radius = INFO_KANTE / 2, rand = St.FARBE.kasten})
    local i = k:CreateFontString(nil, "OVERLAY")
    if not W.Gelingt(i.SetFontObject, i, "GameFontDisableSmall") then
        W.Gelingt(i.SetFontObject, i, "GameFontHighlight")
    end
    i:SetPoint("CENTER", k, "CENTER", 0, 0)
    W.Gelingt(i.SetText, i, "i")
    k.sanaZeichen = i

    local function Legen()
        local w = W.Zahl(W.Ruf(marke.GetStringWidth, marke))
        if not w or w <= 0 then
            -- Kein Mass zu haben: sechs Einheiten je Zeichen.
            local roh = W.Ruf(marke.GetText, marke)
            w = (type(roh) == "string" and #roh or #schluessel) * 6
        end
        local grenze = W.Zahl(W.Ruf(marke.GetWidth, marke)) or 0
        if grenze > INFO_KANTE + 8 and w > grenze - INFO_KANTE - 4 then
            w = grenze - INFO_KANTE - 4
        end
        k:ClearAllPoints()
        P.Punkt(k, "LEFT", marke, "LEFT", w + 4, 0)
    end
    Legen()
    k:SetScript("OnShow", Legen)
    k.Legen = Legen

    -- UEBER DEN GESCHWISTERN (0.117.1). Gemeldet: "einige Info-Knoepfe
    -- sind ohne Text". Der Haken dehnt seine Trefferflaeche ueber die
    -- ganze Zeile (SetHitRectInsets in F.Haken), und er ist ein
    -- Geschwister dieses Symbols auf DERSELBEN Ebene -- wer von zwei
    -- gleich hohen Rahmen die Maus bekommt, ist nicht zugesagt. Bekam
    -- sie der Haken, blieb das Symbol stumm. Eine eigene, hoehere Ebene
    -- entscheidet es.
    local unten = W.Zahl(W.Ruf(halter.GetFrameLevel, halter)) or 1
    W.Gelingt(k.SetFrameLevel, k, unten + INFO_UEBER)
    -- Und ein paar Bildpunkte Rand: elf sind zum Zeigen wenig.
    W.Gelingt(k.SetHitRectInsets, k, -3, -3, -4, -4)

    F.infoKnoepfe[#F.infoKnoepfe + 1] = k
    if not F.HilfeAn() then W.Gelingt(k.Hide, k) end

    W.Gelingt(k.EnableMouse, k, true)
    k:SetScript("OnEnter", function(selbst)
        St.RandFarbe(selbst, St.AkzentFarbe(1))
        InfoZeigen(selbst, kopf, text)
    end)
    k:SetScript("OnLeave", function(selbst)
        St.RandFarbe(selbst, St.FARBE.kasten)
        InfoWeg()
    end)
    halter.info = k
    return k
end

-------------------------------------------------
-- F.Geaendert: "dieser Wert weicht von der Vorgabe ab" (0.127.0)
--
-- Ein kleiner Kehrtpfeil in der Akzentfarbe hinter der Beschriftung
-- (und hinter dem Info-Symbol, wenn es eines gibt). Seit 0.127.1 der
-- Pfeil und kein Punkt mehr -- gemeldet: "anstatt des Vierecks haette
-- ich gern einen U-Turn-Pfeil". Er steht NUR da, wenn
-- pruefen() wahr sagt; ein Klick ruft zurueck().
--
-- ZWEI AUFGABEN IN EINEM ZEICHEN, mit Absicht: er zeigt, WAS vom
-- Werkszustand abweicht, und er ist zugleich der Weg dorthin zurueck.
-- Ein eigener Knopf je Zeile, der immer dasteht, waere bei neunzig
-- Zeilen neunzigmal Laerm.
--
-- Wann neu gefragt wird: bei jedem Auffrischen des Bausteins (F.Alles)
-- und wenn die Seite k.Stellen() ruft -- nach dem EIGENEN Schreiben
-- frischt sich ein Baustein nicht auf, das muss die Seite tun.
-------------------------------------------------
F.GEAENDERT_KANTE = 14
F.GEAENDERT_TITEL = "Geändert"
F.GEAENDERT_TEXT = "Dieser Wert weicht von der Vorgabe ab. Ein Klick"
    .. " auf den Pfeil stellt die Vorgabe wieder her."

function F.Geaendert(halter, pruefen, zurueck)
    if type(halter) ~= "table" or type(pruefen) ~= "function"
        or type(zurueck) ~= "function" then return nil end
    local marke = halter.marke or halter.text or halter.sanaMarke
    if type(marke) ~= "table" then return nil end

    local k = Ohne("Button", halter)
    P.Groesse(k, F.GEAENDERT_KANTE, F.GEAENDERT_KANTE)
    local zeichen = St.Zeichen(k, "kehre", F.GEAENDERT_KANTE)
    if zeichen then zeichen:SetPoint("CENTER", k, "CENTER", 0, 0) end
    k.sanaZeichen = zeichen
    local function Faerben(hell)
        if not zeichen then return end
        if hell == true then
            W.Gelingt(zeichen.SetVertexColor, zeichen, 1, 1, 1, 1)
        else
            local f = St.AkzentFarbe(1)
            W.Gelingt(zeichen.SetVertexColor, zeichen, f[1], f[2], f[3], 1)
        end
    end
    Faerben()
    St.BeiWechsel(function() Faerben() end)

    local function Legen()
        k:ClearAllPoints()
        local info = halter.info
        if type(info) == "table" and W.Ruf(info.IsShown, info) then
            P.Punkt(k, "LEFT", info, "RIGHT", 4, 0)
            return
        end
        local w = W.Zahl(W.Ruf(marke.GetStringWidth, marke))
        if not w or w <= 0 then
            local roh = W.Ruf(marke.GetText, marke)
            w = (type(roh) == "string" and #roh or 8) * 6
        end
        P.Punkt(k, "LEFT", marke, "LEFT", w + 4, 0)
    end

    local function Stellen()
        local ok, an = pcall(pruefen)
        an = ok and an == true
        if an then
            Legen()
            W.Gelingt(k.Show, k)
        else
            W.Gelingt(k.Hide, k)
        end
        return an
    end
    k.Stellen = Stellen
    k.Legen = Legen

    local unten = W.Zahl(W.Ruf(halter.GetFrameLevel, halter)) or 1
    -- Eine Ebene UNTER dem Info-Symbol und ueber allem anderen: die
    -- beiden liegen nebeneinander, aber das Symbol soll ueber JEDEM
    -- Geschwister stehen (Pruefung/hilfe_dry, Abschnitt 8).
    W.Gelingt(k.SetFrameLevel, k, unten + INFO_UEBER - 1)
    W.Gelingt(k.SetHitRectInsets, k, -2, -2, -2, -2)

    k:SetScript("OnEnter", function(selbst)
        Faerben(true)
        local t = _G and _G["GameTooltip"]
        if type(t) ~= "table" then return end
        if not W.Gelingt(t.SetOwner, t, selbst, "ANCHOR_RIGHT") then return end
        W.Gelingt(t.ClearLines, t)
        W.Gelingt(t.SetText, t, Lz(F.GEAENDERT_TITEL), 1, 1, 1)
        W.Gelingt(t.AddLine, t, Lz(F.GEAENDERT_TEXT), 0.82, 0.82, 0.82, true)
        W.Gelingt(t.Show, t)
    end)
    k:SetScript("OnLeave", function()
        Faerben()
        InfoWeg()
    end)
    k:SetScript("OnClick", function()
        zurueck()
        Stellen()
    end)

    -- Mit dem Baustein auffrischen.
    local alt = halter.Auffrischen
    halter.Auffrischen = function(...)
        local a, b
        if type(alt) == "function" then a, b = alt(...) end
        Stellen()
        if type(alt) ~= "function" then return true end
        return a, b
    end

    Stellen()
    halter.geaendert = k
    return k
end

function F.Trenner(eltern)
    local halter = Ohne("Frame", eltern)
    Einhaengen(eltern, halter, 8)
    Anmelden(eltern, halter)

    local strich = halter:CreateTexture(nil, "ARTWORK")
    strich:SetPoint("LEFT", halter, "LEFT", 0, 0)
    strich:SetPoint("RIGHT", halter, "RIGHT", 0, 0)
    strich:SetHeight(1)
    strich:SetColorTexture(1, 1, 1, 0.15)

    -- Der Strich selbst hängt an zwei gegenueberliegenden Ankern und
    -- zieht von sich aus mit; nur der Halter braucht die neue Breite.
    Bemessung(halter, eltern, nil, function(b)
        P.Groesse(halter, b, 8)
    end)

    halter.strich = strich
    halter.Auffrischen = function() return true end
    return halter
end

-- Regler.
--
-- SEIT 0.35.0 OHNE VORLAGE. Bis dahin war es
-- MinimalSliderWithSteppersTemplate -- ein Regler mit zwei
-- Stepperknoepfen, zwei Randmarken und einer eigenen
-- Ereignisregistratur -- und dahinter ein Rückfall aus "-", Zahl,
-- "+". Zwei Wege, zwei Aussehen, und der zweite war der, den der
-- karge Client bekam.
--
-- Jetzt ist es ein Slider ohne Vorlage: eine Spur, ein gefuellter
-- Teil in der Akzentfarbe und ein runder Griff. DIE FUELLUNG IST DER
-- GANZE WITZ -- an ihr sieht man den Wert, ohne die Zahl zu lesen.
--
-- DIE ZAHL STEHT RECHTS IN DER BESCHRIFTUNGSZEILE und nicht unter
-- dem Regler: der Halter ist 46 hoch (jede Höhenrechnung einer
-- Seite hängt daran), und drei Zeilen passen da nicht hinein.
local SPUR = 4              -- Dicke der Spur
local GRIFF = 12            -- Durchmesser des Griffes
local GRIFF_FARBE = {0.9, 0.91, 0.93, 1}
local SCHIENE = 14          -- Höhe des Sliders, Griff plus Luft

F.REGLER_KOPFMITTE = 12

function F.Regler(eltern, beschriftung, min, max, schritt, lesen, schreiben, breite)
    min = type(min) == "number" and min or 0
    max = type(max) == "number" and max or 100
    if max <= min then max = min + 1 end
    schritt = (type(schritt) == "number" and schritt > 0) and schritt or 1

    local halter = Ohne("Frame", eltern)
    Einhaengen(eltern, halter, 46)
    Anmelden(eltern, halter)

    local Schreiben = Riegel(halter, schreiben)

    local function Runden(w)
        if type(w) ~= "number" then return min end
        w = math.floor(w / schritt + 0.5) * schritt
        return math.min(max, math.max(min, w))
    end

    local function Zahltext(w)
        if type(w) ~= "number" then return "" end
        if schritt < 1 then return string.format("%.2f", w) end
        return tostring(math.floor(w + 0.5))
    end

    local function Jetzt()
        return Runden(lesen and lesen())
    end

    -- Beschriftung links, dann -- Zahl + in derselben Zeile.
    --
    -- OBEN UND NICHT NEBEN DER SCHIENE (0.58.0). Verlangt waren
    -- "direkte Zahleneingaben und Einzelschritt mit + und - pro
    -- Slider"; wo die zwei Knoepfe sitzen, hat der Nutzer gewaehlt.
    -- Neben der Schiene waere der naheliegende Platz gewesen -- auf
    -- einer ganzen Seite ist dort frei, weil die Schiene auf
    -- BLIZZ_REGLER gedeckelt ist. In der halben Designerspalte aber
    -- IST die Schiene der ganze Baustein, und die Knoepfe haetten sie
    -- jedes Mal gekuerzt. Oben kostet es nur Beschriftung, und davon
    -- ist mehr da als Schiene.
    local ZAHL = 48
    local STEPPER = 18          -- Kantenlaenge der beiden Knoepfe
    local STEPPER_HOCH = 18
    local marke = Text(halter, "GameFontNormal")
    -- AUF DER MITTE DER KOPFZEILE (0.129.0), nicht oben buendig. Die
    -- Zahl daneben sitzt bei -2 und ist 18 hoch -- ihre Mitte liegt
    -- bei -11. Oben buendig stand die Beschriftung sechs Bildpunkte
    -- hoeher als ihre Zahl UND hoeher als die Beschriftung einer Liste
    -- oder eines Hakens in derselben Reihe (die sitzen mittig in 24).
    -- Gemeldet mit vier Bildern: "damit alles einheitlicher wirkt".
    marke:SetPoint("LEFT", halter, "TOPLEFT", 0, -F.REGLER_KOPFMITTE)
    marke:SetJustifyH("LEFT")

    -- DIE BESCHRIFTUNG DARF EINE FUNKTION SEIN (0.62.0), wie bei
    -- F.Knopf seit jeher. Der Grund steht im Designer: ein Regler, der
    -- 0 zeigt, waehrend im Spiel 10 wirkt, sieht aus wie ein Fehler --
    -- und 0 heisst bei vier Feldern "nimm die Vorgabe". Die
    -- Beschriftung kann das sagen, und zwar mit der Zahl, die
    -- wirklich gilt.
    local function MarkeText()
        local w = beschriftung
        if type(w) == "function" then w = W.Ruf(w) end
        return type(w) == "string" and w or ""
    end
    local function MarkeStellen() marke:SetText(MarkeText()) end
    MarkeStellen()

    local wert = Jetzt()
    -- Vorwaerts erklaert: das Zahlfeld und die Stepper schreiben in
    -- den Regler, der Regler steht ein Stueck weiter unten.
    local regler = Ohne("Slider", halter)

    -- WAS DER STEPPER TUT, steht bei Blizzard:
    -- MinimalSlider.lua:94-104 rechnet SetValue(wert +/- GetValueStep)
    -- und ueberlaesst dem OnValueChanged alles Weitere. Genau so hier
    -- -- der Rueckruf des Reglers rundet, klemmt und schreibt schon,
    -- ein zweiter Weg dorthin waere die zweite Wahrheit.
    --
    -- DIE VORLAGE dazu (MinimalSliderWithSteppersTemplate) ist NICHT
    -- uebernommen: sie bringt Blizzards Knoepfe samt Atlas mit, und
    -- Sana baut seine Formen seit 0.35.0 selbst. Uebernommen ist die
    -- Technik, nicht die Datei -- dieselbe Regel wie beim Vorgänger.
    local Schritt, SteppernStellen

    local minus = KnopfRoh(halter, "-", function() Schritt(-1) end,
        STEPPER, STEPPER_HOCH)
    local plus = KnopfRoh(halter, "+", function() Schritt(1) end,
        STEPPER, STEPPER_HOCH)
    -- GEDRUECKT HALTEN LAEUFT WEITER (0.139.0, F.Dauerdruck).
    F.Dauerdruck(minus, function() Schritt(-1) end)
    F.Dauerdruck(plus, function() Schritt(1) end)

    -- DAS ZAHLFELD. F.Feld baut dasselbe (FeldBauen) -- Fokusrand,
    -- Escape verwirft, kein AutoFocus. Ein eigenes Feld hier waere
    -- eine zweite Stelle, an der all das stehen muesste.
    --
    -- IMMER EIN FELD und nicht erst auf Klick: so gewaehlt, damit man
    -- SIEHT, dass man tippen darf. Der Preis ist ein Rand mehr je
    -- Regler.
    local feld, FeldZeigen = FeldBauen(halter, ZAHL,
        function() return Zahltext(wert) end,
        function(text)
            -- UNSINN VERWIRFT. Runden() gibt bei allem, was keine
            -- Zahl ist, das Minimum zurueck -- wer es ungeprueft
            -- fuettert, macht aus einem Vertipper eine 0.
            --
            -- GEKLEMMT WIRD NICHT HIER, obwohl es die Entscheidung
            -- des Nutzers ist ("auf die Grenze klemmen"): das
            -- OnValueChanged des Reglers rundet und klemmt jeden
            -- Wert, der hereinkommt, und tat es schon vor dieser
            -- Runde. Ein Runden(z) an dieser Stelle waere dieselbe
            -- Rechnung ein zweites Mal -- aufgefallen ist es, weil
            -- die Gegenprobe dazu STUMM blieb: man konnte das
            -- Klemmen hier herausnehmen, ohne dass ein Lauf es
            -- merkte. Genau das ist das Kennzeichen einer Zeile, die
            -- nichts tut.
            local z = tonumber(text)
            if not z then return end
            W.Gelingt(regler.SetValue, regler, z)
        end)
    W.Gelingt(feld.SetJustifyH, feld, "RIGHT")
    W.Gelingt(feld.SetNumeric, feld, false)   -- Komma und Minus zulassen

    -- Gedeckelt auf Blizzards Reglerbreite (BLIZZ_REGLER, 250):
    -- Blizzard_SettingControls.lua:695 setzt SetWidth(250). Auf einer
    -- ganzen Seite wäre der Regler sonst über 600 breit, und ein
    -- Griff, den man über 600 Einheiten schieben muss, trifft keine
    -- einzelne Stufe mehr.
    local sb = BLIZZ_REGLER
    P.Punkt(regler, "TOPLEFT", halter, "TOPLEFT", 0, -24)
    W.Gelingt(regler.SetOrientation, regler, "HORIZONTAL")
    W.Gelingt(regler.SetMinMaxValues, regler, min, max)
    W.Gelingt(regler.SetValueStep, regler, schritt)
    -- OHNE DAS springt der Griff beim Ziehen auf Zwischenwerte und
    -- der Rückruf feuert für jeden davon -- bei einem Regler, der
    -- in SanaDB schreibt, sind das Dutzende Schreibvorgaenge je Zug.
    W.Gelingt(regler.SetObeyStepOnDrag, regler, true)

    -- Die Spur: der ungefuellte Teil, volle Breite, duenn und mittig.
    local spur = regler:CreateTexture(nil, "BACKGROUND")
    spur:SetTexture(A.WEISS)
    spur:SetVertexColor(unpack(St.FARBE.spur))
    spur:SetHeight(SPUR)
    spur:SetPoint("LEFT", regler, "LEFT", 0, 0)
    spur:SetPoint("RIGHT", regler, "RIGHT", 0, 0)

    -- Der gefuellte Teil: von links bis zum Griff, in der
    -- Akzentfarbe.
    local anteil = regler:CreateTexture(nil, "BORDER")
    anteil:SetTexture(A.WEISS)
    anteil:SetVertexColor(St.Akzent(1))
    St.BeiWechsel(function()
        spur:SetVertexColor(unpack(St.FARBE.spur))
        anteil:SetVertexColor(St.Akzent(1))
    end)
    anteil:SetHeight(SPUR)
    anteil:SetPoint("LEFT", regler, "LEFT", 0, 0)

    -- Der Griff. Rund16.tga ist auf 32 Texeln ein Kreis -- dieselbe
    -- Datei, die auch die runden Ecken macht, nur mit dem größten
    -- Radius.
    local griff = regler:CreateTexture(nil, "ARTWORK")
    griff:SetTexture(A.RundDatei(16))
    P.Groesse(griff, GRIFF, GRIFF)
    griff:SetVertexColor(unpack(GRIFF_FARBE))
    W.Gelingt(regler.SetThumbTexture, regler, griff)

    -- Breite des gefüllten Teils. Der Griff steht mit seiner MITTE
    -- auf dem Wert, also läuft die Füllung bis dorthin: eine halbe
    -- Griffbreite plus der Anteil der restlichen Strecke.
    local function AnteilStellen()
        local p = (wert - min) / (max - min)
        if p ~= p or p < 0 then p = 0 end       -- p ~= p fängt NaN
        if p > 1 then p = 1 end
        local breiteJetzt = W.Zahl(W.Ruf(regler.GetWidth, regler)) or sb
        P.Breite(anteil, math.max(1, GRIFF / 2 + p * (breiteJetzt - GRIFF)))
    end

    -- WIE WEIT EIN SCHRITT GEHT: genau ein schritt, das ist die
    -- Zusage. Bei einem Regler mit schritt = 0,05 sind es 0,05 und
    -- nicht ein Hundertstel des Bereichs -- die Stufe, die der
    -- Aufrufer gewaehlt hat, ist auch die, die der Knopf macht.
    Schritt = function(richtung)
        W.Gelingt(regler.SetValue, regler,
            Runden(wert + richtung * schritt))
    end

    -- AM ANSCHLAG GEHT DER KNOPF AUS. Ohne das klickt man ins Leere
    -- und sieht nicht, warum nichts geschieht.
    --
    -- DIE TOLERANZ IST schritt * 0,5 und kein Gleichheitsvergleich --
    -- so macht es Blizzard (MinimalSlider.lua:118-120), und der Grund
    -- ist Gleitkomma: ein Regler mit schritt 0,05 trifft sein Maximum
    -- als Summe von Zwanzigsteln oft nur auf zwoelf Stellen genau.
    SteppernStellen = function()
        local amMin = wert <= min + schritt * 0.5
        local amMax = wert >= max - schritt * 0.5
        W.Gelingt(minus.SetEnabled, minus, not amMin)
        W.Gelingt(plus.SetEnabled, plus, not amMax)
        minus:SetAlpha(amMin and 0.35 or 1)
        plus:SetAlpha(amMax and 0.35 or 1)
    end

    local function Zeigen()
        FeldZeigen()
        SteppernStellen()
        AnteilStellen()
        -- WENN DIE BESCHRIFTUNG DEN WIRKSAMEN WERT NENNT, muss sie
        -- bei JEDER Wertaenderung nachziehen -- sonst steht dort die
        -- Vorgabe von vorhin, waehrend das Feld schon die neue Zahl
        -- zeigt.
        if type(beschriftung) == "function" then marke:SetText(
            (function()
                local w = W.Ruf(beschriftung)
                return type(w) == "string" and w or ""
            end)()) end
    end

    regler:SetScript("OnValueChanged", function(_, neu)
        local gerundet = Runden(neu)
        if gerundet == wert then
            -- NICHTS GEAENDERT, ALSO NICHTS GESCHRIEBEN -- nur die
            -- Anzeige nachziehen.
            --
            -- Der Fall, den das wirklich fängt, ist das BAUEN: ein
            -- paar Zeilen tiefer bekommt der Regler seinen
            -- Anfangswert mit SetValue, und das löst OnValueChanged
            -- aus. Der Riegel von Auffrischer greift dort NICHT (er
            -- steht nur während eines Auffrischens), also schriebe
            -- jeder Seitenaufbau jeden Reglerwert einmal zurück. Auf
            -- einem GEERBTEN Rahmen wäre das ein Schreibvorgang in
            -- den eigenen Abschnitt -- und damit wäre die Vererbung
            -- allein durch das Öffnen der Seite gebrochen.
            Zeigen()
            return
        end
        wert = gerundet
        Zeigen()
        Schreiben(wert)
    end)
    -- Die Breite steht erst, wenn der Rahmen seine Größe hat.
    regler:SetScript("OnSizeChanged", AnteilStellen)

    W.Gelingt(regler.SetValue, regler, wert)
    Zeigen()

    -- Unter der Maus wird der Griff weiß: die einzige Rueckmeldung,
    -- die ein Regler ohne Rahmen hat.
    regler:SetScript("OnEnter", function()
        W.Gelingt(griff.SetVertexColor, griff, 1, 1, 1, 1)
    end)
    regler:SetScript("OnLeave", function()
        W.Gelingt(griff.SetVertexColor, griff, unpack(GRIFF_FARBE))
    end)

    -- DIE DREI BREITEN AN EINER STELLE (0.57.0), und sie laufen
    -- SOFORT -- bis hierher hat der Halter noch gar keine Größe.
    -- Die Fuellbreite steht nicht dabei: AnteilStellen misst den
    -- Regler ohnehin selbst und hängt an dessen OnSizeChanged.
    -- DIE OBERE ZEILE VON RECHTS NACH LINKS: +, Zahl, -, und was
    -- uebrig bleibt, ist die Beschriftung. Sie ist der einzige Teil,
    -- der nachgeben kann -- die drei anderen haben feste Maße, und
    -- ein Zahlfeld, das mit der Spalte schrumpft, zeigt irgendwann
    -- keine dreistellige Zahl mehr.
    local OBEN_LUFT = 4
    local OBEN_FEST = STEPPER + OBEN_LUFT + ZAHL + OBEN_LUFT + STEPPER
    Bemessung(halter, eltern, breite, function(b)
        P.Groesse(halter, b, 46)
        marke:SetWidth(math.max(20, b - OBEN_FEST - 6))
        sb = math.min(math.max(120, b), BLIZZ_REGLER)
        P.Groesse(regler, sb, SCHIENE)
    end)

    -- DIE PUNKTE HAENGEN AM RECHTEN RAND und brauchen darum keine
    -- Bemessung: wer rechts verankert ist, wandert mit, wenn der
    -- Halter breiter wird.
    P.Punkt(plus, "TOPRIGHT", halter, "TOPRIGHT", 0, -2)
    P.Punkt(feld, "TOPRIGHT", plus, "TOPLEFT", -OBEN_LUFT, 0)
    P.Punkt(minus, "TOPRIGHT", feld, "TOPLEFT", -OBEN_LUFT, 0)

    halter.regler = regler
    -- halter.anzeige BLEIBT DER NAME. Bis 0.57.0 war es ein
    -- FontString, jetzt ist es das Eingabefeld -- die Frage "was
    -- steht neben der Beschriftung" ist dieselbe geblieben, und eine
    -- Pruefung, die sie stellt, soll sie weiter stellen koennen.
    halter.anzeige = feld
    halter.marke = marke
    halter.feld = feld
    halter.minus = minus
    halter.plus = plus
    halter.spur = spur
    halter.anteil = anteil
    halter.griff = griff
    halter.Beschriften = MarkeStellen
    halter.Auffrischen = Auffrischer(halter, function()
        wert = Jetzt()
        -- SetValue löst OnValueChanged aus; der Riegel oben hält
        -- den Rückruf an, und der Vergleich darin fängt den Fall,
        -- dass sich nichts geändert hat.
        W.Gelingt(regler.SetValue, regler, wert)
        -- Zeigen() zieht die Beschriftung mit nach; ein eigener Ruf
        -- stand hier und tat nichts -- die Gegenprobe dazu blieb
        -- stumm, und das ist das Kennzeichen.
        Zeigen()
    end)
    F.Info(halter, beschriftung)
    return halter
end

-- Haken.
--
-- SEIT 0.35.0 OHNE VORLAGE, und das ersetzt DREI Wege durch einen:
-- SettingsCheckboxTemplate (der flache Minimalhaken), dahinter der
-- goldene UICheckButtonTemplate, und dahinter ein Knopf, der "[x]"
-- in seinen Text schrieb. Der dritte Weg war der schlechteste und
-- zugleich der, den der karge Client bekam.
--
-- Jetzt ist es ein CheckButton ohne Vorlage: ein Kästchen aus
-- Oberflaeche/Stil.lua und darin das Häkchen aus Media/Rund. Die
-- Skalierungsrechnung von damals (die Vorlage war 30 x 29 und trug
-- useAtlasSize, musste also als Ganzes kleingezogen werden) fällt
-- ersatzlos weg -- das Kästchen ist so groß, wie es sein soll.
--
-- ANGEHAKT FAERBT DEN KASTEN, nicht nur das Häkchen: ein
-- Akzentkasten ist auf einen Blick zu sehen, ein graues Kästchen mit
-- weissem Haken erst auf den zweiten.
local KASTEN = 14           -- Kantenlaenge des Kaestchens
local KASTEN_ZEICHEN = 10   -- das Häkchen darin

function F.Haken(eltern, beschriftung, lesen, schreiben, breite)
    local halter = Ohne("Frame", eltern)
    Einhaengen(eltern, halter, ZEILE)
    Anmelden(eltern, halter)

    local Schreiben = Riegel(halter, schreiben)
    local function Jetzt()
        return (lesen and lesen()) and true or false
    end

    local haken = Ohne("CheckButton", halter)
    P.Groesse(haken, KASTEN, KASTEN)
    -- LINKS und mittig in der Zeile, nicht oben: das Kästchen ist
    -- kleiner als die Zeile, und oben buendig saesse es über der
    -- Beschriftung statt daneben.
    P.Punkt(haken, "LEFT", halter, "LEFT", 0, 0)
    St.Flaeche(haken, {radius = St.RADIUS_KLEIN})

    local zeichen = St.Zeichen(haken, "haken", KASTEN_ZEICHEN)
    if zeichen then
        zeichen:SetPoint("CENTER", haken, "CENTER", 0, 0)
    end
    -- Rueckverweis wie haken.sanaText: von außen muss an das
    -- Häkchen heranzukommen sein, sonst ist "steht da ein Haken?"
    -- nicht zu beantworten -- weder im Trockenlauf noch später.
    haken.sanaZeichen = zeichen

    local t = Text(halter, "GameFontNormal")
    t:SetPoint("LEFT", halter, "LEFT", KASTEN + 6, 0)
    t:SetJustifyH("LEFT")
    W.Gelingt(t.SetText, t, beschriftung or "")
    -- Rueckverweis vom Haken auf seine Beschriftung: von einem Haken
    -- aus muss zu sagen sein, wie er heißt -- das braucht
    -- Pruefung/modulseiten_dry.lua, um einen Haken zu finden.
    haken.sanaText = t
    halter.text = t

    local function Stellen()
        local an = haken:GetChecked() and true or false
        if an then
            St.Grund(haken, St.AkzentFarbe(1))
            St.RandFarbe(haken, St.AkzentFarbe(1))
        else
            St.Grund(haken, St.FARBE.flaeche)
            St.RandFarbe(haken, St.FARBE.kasten)
        end
        if zeichen then
            W.Gelingt(zeichen.SetShown, zeichen, an)
            -- Weiß auf der Akzentflaeche. Nicht die Akzentfarbe: ein
            -- Haken in der Farbe seines Untergrunds ist keiner.
            W.Gelingt(zeichen.SetVertexColor, zeichen, 1, 1, 1, 1)
        end
    end

    haken:SetChecked(Jetzt())
    Stellen()
    St.BeiWechsel(Stellen)
    haken:SetScript("OnClick", function(self)
        Schreiben(self:GetChecked() and true or false)
        Stellen()
    end)

    -- DAS KLICKFELD MUSS MIT (0.57.0), nicht nur die Textbreite.
    -- DIE BESCHRIFTUNG IST MITKLICKBAR: ein 14 Einheiten großes
    -- Kästchen ist ein kleines Ziel; der Text daneben gehört dazu.
    -- Negative Einzuege DEHNEN das Klickfeld (SimpleFrameAPI,
    -- SetHitRectInsets), hier nach rechts über die ganze Zeile -- und
    -- "die ganze Zeile" ist nach einem Zug am Fenster eine andere.
    -- Bleibt die Dehnung stehen, klickt ein breiteres Fenster rechts
    -- ins Leere und ein schmaleres nimmt den Klick des Nachbarn.
    Bemessung(halter, eltern, breite, function(b)
        P.Groesse(halter, b, ZEILE)
        t:SetWidth(math.max(40, b - KASTEN - 8))
        W.Gelingt(haken.SetHitRectInsets, haken, 0, -(b - KASTEN), 0, 0)
    end)

    halter.haken = haken
    halter.Auffrischen = Auffrischer(halter, function()
        haken:SetChecked(Jetzt())
        Stellen()
    end)
    F.Info(halter, beschriftung)
    return halter
end

-- Farbfeld: ein Knopf, der den Klick nimmt, und darin die Farbe --
-- samt Alpha, das Blizzards ColorSwatchTemplate nie zeigen konnte.
-- Der Wähler selbst ist weiter Blizzards (ColorPickerFrame).
function F.Farbe(eltern, beschriftung, lesen, schreiben, breite)
    local halter = Ohne("Frame", eltern)
    Einhaengen(eltern, halter, 22)
    Anmelden(eltern, halter)

    local Schreiben = Riegel(halter, schreiben)
    local function Jetzt()
        if type(lesen) ~= "function" then return 0, 0, 0, 1 end
        local r, g, b2, a = lesen()
        return r or 0, g or 0, b2 or 0, a == nil and 1 or a
    end

    local knopf = Ohne("Button", halter)
    P.Groesse(knopf, 20, 20)
    P.Punkt(knopf, "LEFT", halter, "LEFT", 0, 0)

    local marke = Text(halter, "GameFontNormal")
    marke:SetPoint("LEFT", halter, "LEFT", 28, 0)
    marke:SetJustifyH("LEFT")
    marke:SetText(beschriftung or "")
    -- Fuer F.Geaendert (0.127.0). NICHT halter.marke: daran haengt
    -- F.Info sein Symbol, und das Farbfeld zeigt seinen Hinweis am
    -- Knopf.
    halter.sanaMarke = marke

    -- SEIT 0.35.0 OHNE ColorSwatchTemplate. Die Vorlage war ein
    -- Frame mit goldenem Rand, und sie konnte das ALPHA nicht zeigen
    -- -- eine halbdurchsichtige Farbe sah dort aus wie eine volle.
    -- Der frühere Rückfall war in dieser Hinsicht der bessere Weg,
    -- und jetzt ist er der einzige: eine Farbfläche mit demselben
    -- Rand wie jedes andere Bedienelement.
    --
    -- Die Fläche liegt UEBER der Stil-Fläche (ARTWORK gegen
    -- BACKGROUND) und lässt ringsum einen Bildpunkt frei, damit der
    -- Rand sichtbar bleibt -- ohne ihn verschwaende eine dunkle Farbe
    -- im Hintergrund der Seite.
    St.Flaeche(knopf, {radius = St.RADIUS_KLEIN})
    local eigen = knopf:CreateTexture(nil, "ARTWORK")
    P.Punkt(eigen, "TOPLEFT", knopf, "TOPLEFT", St.RAND, -St.RAND)
    P.Punkt(eigen, "BOTTOMRIGHT", knopf, "BOTTOMRIGHT", -St.RAND, St.RAND)

    local function Zeigen()
        local r, g, b2, a = Jetzt()
        eigen:SetColorTexture(r, g, b2, a)
    end
    Zeigen()

    -- Unter der Maus leuchtet der Rand, wie beim Auswahlfeld.
    knopf:SetScript("OnEnter", function(self)
        St.RandFarbe(self, St.AkzentFarbe(1))
    end)
    knopf:SetScript("OnLeave", function(self)
        St.RandFarbe(self, St.FARBE.rand)
    end)

    knopf:SetScript("OnClick", function()
        if not (ColorPickerFrame and ColorPickerFrame.SetupColorPickerAndShow) then
            print("|cff66ccff" .. S.NAME .. "|r kein Farbwaehler auf diesem Client")
            return
        end
        local r, g, b2, a = Jetzt()
        local info = {}
        info.r, info.g, info.b = r, g, b2
        info.hasOpacity, info.opacity = true, a

        local function Uebernehmen()
            local nr, ng, nb = ColorPickerFrame:GetColorRGB()
            local na = info.opacity
            if ColorPickerFrame.GetColorAlpha then
                na = ColorPickerFrame:GetColorAlpha()
            end
            Schreiben(nr, ng, nb, na)
            Zeigen()
        end
        info.swatchFunc = Uebernehmen
        info.opacityFunc = Uebernehmen
        info.cancelFunc = function()
            local pr, pg, pb, pa = ColorPickerFrame:GetPreviousValues()
            Schreiben(pr or info.r, pg or info.g, pb or info.b, pa or info.opacity)
            Zeigen()
        end
        ColorPickerFrame:SetupColorPickerAndShow(info)
    end)

    -- Der Farbknopf bleibt 20 x 20; nur die Marke daneben teilt sich
    -- den Rest der Zeile.
    Bemessung(halter, eltern, breite, function(b)
        P.Groesse(halter, b, 22)
        marke:SetWidth(math.max(40, b - 32))
    end)

    halter.knopf = knopf
    -- halter.feld gab es für das Farbfeld der Vorlage; die ist weg,
    -- und ein Feld, das immer nil ist, lädt nur zum Abfragen ein.
    halter.flaeche = eigen
    halter.Auffrischen = Auffrischer(halter, Zeigen)
    F.Info(halter, beschriftung, marke)
    return halter
end

-- Knopf. beschriftung darf eine Funktion sein: dann holt Auffrischen
-- die Beschriftung neu. Die Anordnen-Seite braucht genau das, weil der
-- Knopf "Verschieben an" und "Verschieben aus" derselbe ist.
function F.Knopf(eltern, beschriftung, tun, breite)
    local halter = Ohne("Frame", eltern)
    Einhaengen(eltern, halter, ZEILE)
    Anmelden(eltern, halter)

    local function Jetzt()
        local wert = beschriftung
        if type(wert) == "function" then wert = wert() end
        return type(wert) == "string" and wert or ""
    end

    -- Ohne Breite gebaut: die setzt die Bemessung gleich darauf, und
    -- zwar als einzige Stelle.
    local k = KnopfRoh(halter, Jetzt(), tun, nil, ZEILE)
    P.Punkt(k, "TOPLEFT", halter, "TOPLEFT", 0, 0)

    -- Der Deckel ist Blizzards Knopfbreite (BLIZZ_KNOPF, 200) und
    -- nicht mehr 240: Blizzard_SettingControls.lua:924 setzt jedem
    -- Knopf seiner Optionsliste SetWidth(200, 26). In einem schmalen
    -- Fach bindet die Zeilenbreite b weiter zuerst.
    Bemessung(halter, eltern, breite, function(b)
        P.Groesse(halter, b, ZEILE)
        P.Breite(k, math.min(b, BLIZZ_KNOPF))
    end)

    halter.knopf = k
    halter.Beschriften = function(text) Beschriften(k, text) end
    halter.Auffrischen = Auffrischer(halter, function() Beschriften(k, Jetzt()) end)
    return halter
end

-------------------------------------------------
-- F.Tastenfang: eine Taste aufnehmen, statt sie zu wählen (0.69.0)
--
-- GEBRAUCHT, WEIL "jede beliebige Taste" keine Liste sein kann. Eine
-- Auswahl mit allen Tasten des Clients waere unbedienbar, und die acht
-- Zusatztasten mal hundert Tasten erst recht. Verlangt war es so:
-- "am besten über die Funktion das man bei Neuanlage eine Taste (Maus
-- oder Keyboard) bindet".
--
-- ER ERSETZT ZWEI AUSWAHLLISTEN -- Taste und Zusatztaste -- und setzt
-- beide zusammen. Das ist der Grund, dass er sie ersetzt und nicht
-- neben ihnen steht: ein Tastendruck sagt beides auf einmal, und zwei
-- Wege zum selben Wert waeren zwei Wahrheiten.
--
-- "AnyUp", DURCHGEHEND -- und das ist eine Korrektur (0.69.1).
--
-- 0.69.0 stellte im Fangmodus auf "AnyDown" um, aus der Sorge, der
-- Klick zum Starten werde gleich als Belegung genommen. Die Sorge war
-- unbegruendet -- ein Klick gibt EIN Up, und beim Starten steht der
-- Fang noch auf aus --, und die Umstellung erzeugte den Fehler, den
-- sie verhindern sollte: der OnClick des Down nimmt die Belegung an
-- und stellt auf "AnyUp" zurueck, und das Up DESSELBEN Klicks trifft
-- diese neue Registrierung und startet den naechsten Fang. Der Knopf
-- sprang nach jeder Maus-Belegung sofort wieder auf "Taste druecken",
-- und man kam nie heraus.
--
-- BEIM RAD FIEL ES NICHT AUF: ein Radschub hat kein Up. Der Nutzer hat
-- genau das gefilmt -- "Rad runter" blieb stehen, "Umsch + Links"
-- sprang zurueck.
--
-- Mit einer einzigen Registrierung gibt es die zweite Phase nicht, und
-- damit auch den Zyklus nicht. Ein Zustand weniger (siehe "Code soll
-- nicht unnoetig verkompliziert werden").
--
-- WAS ER NICHT ANNIMMT:
--
--   * eine reine Zusatztaste (Shift allein) -- das ist kein Zauber,
--     sondern ein halber Griff. Gemessen mit Blizzards eigener Liste
--     (IsKeyPressIgnoredForBinding, BindingUtil.lua:86-88), nicht mit
--     einer eigenen -- metaKeys dort kennt auch LALT und RSHIFT.
--   * ESCAPE -- das bricht ab, wie bei Blizzard
--     (Blizzard_Keybindings.lua:89-92).
--   * eine Maustaste jenseits der fuenften. TASTEN bietet fuenf an,
--     und Z.MausNummer gibt fuer alles andere nichts.
--
-- KEIN EIGENER HORCHRAHMEN wie bei Blizzard (KeybindListener ist ein
-- Button fuer die ganze Oberflaeche). Jede Zeile hat ihren eigenen
-- Knopf, und genau einer fangt zur Zeit: FANGT haelt ihn, und der
-- naechste An() loest den vorigen. Ein gemeinsamer Horcher muesste
-- sich merken, fuer WEN er horcht -- das ist dieselbe Buchfuehrung,
-- nur an einer Stelle mehr.
-------------------------------------------------

-- Wer gerade fangt. Modulweit und absichtlich: zwei Knoepfe, die
-- gleichzeitig horchen, wuerden denselben Tastendruck zweimal nehmen.
local FANGT = nil

-------------------------------------------------
-- DER TASTENHORCHER (0.69.2)
--
-- WARUM NICHT DER KNOPF SELBST: in 0.69.1 hingen OnKeyDown und
-- OnMouseWheel am Erfassungsknopf, und der sitzt im Rollfach der
-- Klickseite. Maustasten und Rad kamen an, TASTATURTASTEN NIE. Dass
-- EnableKeyboard geschuetzt ist, ist nicht die Ursache --
-- EnableMouseWheel traegt dasselbe Flag
-- (SimpleScriptRegionAPIDocumentation.lua:95-99) und funktionierte.
--
-- BLIZZARD NIMMT TASTEN NIE AUF EINEM ROLLFACH-KNOPF AUF. Es gibt dort
-- genau zwei Wege, und beide heben den Horcher heraus:
--
--   a) den Knopf fuer die Dauer der Erfassung per SetParent in einen
--      DIALOG-Riegel NEBEN der ScrollBox haengen
--      (Blizzard_Keybindings.lua:481-493, der Riegel in
--      Blizzard_SettingsList.xml:49, auf DIALOG gehoben in
--      Blizzard_SettingsList.lua:91);
--   b) einen EIGENEN Rahmen horchen lassen, der toplevel ist und auf
--      DIALOG liegt (QuickKeybind.xml:20 und :89), und die Taste an
--      eine Logikeinheit weiterreichen
--      (QuickKeybind.lua:195-213 -> KeybindListener).
--
-- Sana nimmt (b): ein Rollfach recycelt seine Zeilen, und ein Knopf,
-- der dabei den Eltern wechselt, ist eine Fehlerquelle mehr.
--
-- DASS strata UND toplevel darueber ENTSCHEIDEN, welcher Rahmen den
-- Druck bekommt, steht nirgends in Blizzards Quellbaum -- das ist
-- unbelegt. Belegt ist nur, dass Blizzard beides in der ueberwiegenden
-- Mehrheit zusammen mit enableKeyboard setzt (38 von 64 Vorkommen mit
-- toplevel, 25 mit DIALOG oder hoeher) und den horchenden Rahmen im
-- Belegungsmoment aktiv dorthin hebt.
--
-- KEIN SetPropagateKeyboardInput: der Vorgabewert ist schon false
-- (UI.xsd:844), die Doku nennt die Funktion HasRestrictions ohne zu
-- sagen welche (SimpleFrameAPIDocumentation.lua:1426), und Blizzard
-- ruft sie im ganzen UI NIE auf. Nutzen null, Risiko unbekannt.
--
-- ERST BEI BEDARF GEBAUT: wer nie einen Klickzauber belegt, bekommt
-- auch keinen Rahmen.
local HORCHER = nil

local function Horcher()
    if HORCHER then return HORCHER end
    local h = Ohne("Button", UIParent)
    W.Gelingt(h.SetToplevel, h, true)
    W.Gelingt(h.SetFrameStrata, h, "DIALOG")
    h:SetAllPoints(UIParent)
    -- OHNE MAUS. Die Maustasten fangt der Erfassungsknopf selbst, und
    -- die kommen nachweislich an; ein Faenger ueber dem ganzen Schirm
    -- wuerde jeden Klick schlucken, auch den auf "Abbrechen".
    W.Gelingt(h.EnableMouse, h, false)
    W.Gelingt(h.EnableKeyboard, h, true)
    -- Das Rad wandert mit: es haengt am selben Zyklus, und wer den
    -- Horcher ohnehin hat, braucht am Knopf keinen zweiten Weg.
    W.Gelingt(h.EnableMouseWheel, h, true)

    -- DIE SKRIPTE ZEIGEN AUF DEN AKTIVEN FANG, nicht auf einen
    -- bestimmten Knopf. Es fangt immer genau einer (FANGT), und der
    -- Horcher ist nur der Zubringer -- dieselbe Trennung wie zwischen
    -- QuickKeybindFrame und KeybindListener.
    h:SetScript("OnKeyDown", function(_, taste)
        if FANGT and FANGT._sanaTaste then FANGT._sanaTaste(taste) end
    end)
    h:SetScript("OnMouseWheel", function(_, delta)
        if FANGT and FANGT._sanaRad then FANGT._sanaRad(delta) end
    end)
    h:Hide()
    HORCHER = h
    return h
end

-- Nach aussen, damit ein Trockenlauf ihn messen kann: ein Horcher, den
-- nur der Baustein kennt, ist nicht zu pruefen.
function F.Tastenhorcher() return HORCHER end

-- ZUR LAUFZEIT GEHOLT, nicht beim Laden: S.klick entsteht in
-- Klick/Klickzauber.lua, und ein lokales "local Z = S.klick" hier oben
-- waere nil, solange die Ladereihenfolge diese Datei zuerst nimmt.
-- Dieselbe Regel wie ueberall im Haus: die Ladereihenfolge steht in
-- der TOC und nicht in einer Annahme.
local function Klick()
    local Z = S.klick
    return (type(Z) == "table") and Z or nil
end

function F.Tastenfang(eltern, lesen, schreiben, breite)
    local halter = Ohne("Frame", eltern)
    Einhaengen(eltern, halter, ZEILE)
    Anmelden(eltern, halter)

    local k = KnopfRoh(halter, "", nil, nil, ZEILE)
    P.Punkt(k, "TOPLEFT", halter, "TOPLEFT", 0, 0)
    -- EINMAL UND NIE WIEDER, siehe oben. Alle fuenf Maustasten, damit
    -- auch Rechts, Mitte und Taste 4/5 belegbar sind -- die Vorgabe
    -- waere "LeftButtonUp" (SimpleButtonAPIDocumentation.lua:271-280).
    W.Gelingt(k.RegisterForClicks, k, "AnyUp")

    local function Lesen()
        if type(lesen) ~= "function" then return nil, nil end
        local vorsatz, taste = lesen()
        return vorsatz, taste
    end

    local function Schreiben(vorsatz, taste)
        if type(schreiben) == "function" then schreiben(vorsatz, taste) end
    end

    -- Vorwaertsdeklariert: Aus() ruft Stellen(), und Stellen() liest
    -- den Fangzustand, den Aus() setzt.
    local Stellen

    local function Aus()
        if FANGT == k then FANGT = nil end
        k._sanaFangt = false
        -- VERSTECKEN, ohne auf FANGT zu sehen. Beim Wechsel von einem
        -- Knopf zum naechsten loest An() den vorigen und ruft danach
        -- Show() -- das Hide dazwischen ist also folgenlos. Eine
        -- Bedingung "nur wenn niemand mehr fangt" stand hier kurz und
        -- war tote Vorsicht; eine Gegenprobe hat sie stumm gefunden.
        if HORCHER then HORCHER:Hide() end
        Stellen()
    end

    local function An()
        -- Erst den vorigen loesen. Ohne das horchen zwei.
        if FANGT and FANGT ~= k and FANGT._sanaAus then FANGT._sanaAus() end
        FANGT = k
        k._sanaFangt = true
        Horcher():Show()
        Stellen()
    end
    k._sanaAus = Aus

    local function Nehmen(vorsatz, taste)
        Aus()
        Schreiben(vorsatz, taste)
    end

    Stellen = function()
        if k._sanaFangt then
            Beschriften(k, "|cff66ccffTaste drücken|r")
        else
            local vorsatz, taste = Lesen()
            local Z = Klick()
            Beschriften(k, Z and Z.Belegungstext(vorsatz, taste)
                or "nicht belegt")
        end
    end

    k:SetScript("OnClick", function(self, knopfname)
        if not self._sanaFangt then
            An()
            return
        end
        local Z = Klick()
        local n = Z and Z.MausNummer(knopfname)
        -- Eine sechste Maustaste oder ein Name, den es nicht gibt:
        -- NICHT abbrechen, sondern weiterhorchen. Abbrechen sahe aus
        -- wie "angenommen" und waere es nicht.
        if n then Nehmen(Z.VorsatzJetzt(), n) end
    end)

    -- WAS DER HORCHER MELDET. Die zwei Funktionen haengen am Knopf,
    -- damit der Horcher sie ueber FANGT findet -- und damit ein
    -- Trockenlauf sie unmittelbar rufen kann, ohne den Horcher zu
    -- bauen.
    k._sanaTaste = function(taste)
        if not k._sanaFangt then return end
        if taste == "ESCAPE" then Aus() return end
        -- Blizzards Liste, nicht eine eigene: metaKeys dort kennt auch
        -- LALT und RSHIFT (BindingUtil.lua:5-25, :86-88).
        if type(IsKeyPressIgnoredForBinding) == "function"
            and W.Ruf(IsKeyPressIgnoredForBinding, taste) then
            return
        end
        local Z = Klick()
        if Z then Nehmen(Z.VorsatzJetzt(), taste) end
    end

    k._sanaRad = function(delta)
        if not k._sanaFangt then return end
        local Z = Klick()
        if not Z then return end
        Nehmen(Z.VorsatzJetzt(),
            (type(delta) == "number" and delta > 0) and "SCROLLUP"
                or "SCROLLDOWN")
    end

    -- VERSCHWINDET DER KNOPF, HOERT ER AUF ZU HORCHEN. Sonst bleibt
    -- der Horcher ueber dem ganzen Schirm stehen und schluckt jede
    -- Taste, obwohl die Seite zu ist.
    k:SetScript("OnHide", function(self)
        if self._sanaFangt then Aus() end
    end)

    Bemessung(halter, eltern, breite, function(b)
        P.Groesse(halter, b, ZEILE)
        P.Breite(k, math.min(b, BLIZZ_KNOPF))
    end)

    halter.knopf = k
    -- NACH AUSSEN SICHTBAR, damit ein Trockenlauf den Fang messen kann
    -- und nicht nur, dass ein Knopf dasteht.
    halter.Fangen = An
    halter.Abbrechen = Aus
    halter.Fangt = function() return k._sanaFangt and true or false end
    -- Die zwei Eingaenge nach aussen, fuer den Trockenlauf: er prueft
    -- damit die Logik, und ueber F.Tastenhorcher() zusaetzlich, dass
    -- der Horcher sie wirklich ruft.
    halter.Taste = function(taste) return k._sanaTaste(taste) end
    halter.Rad = function(delta) return k._sanaRad(delta) end
    halter.Auffrischen = Auffrischer(halter, Stellen)
    Stellen()
    return halter
end

-------------------------------------------------
-- F.Laschen: Fächer umschalten, statt zu rollen
--
-- GEBRAUCHT SEIT 0.20.0 und seit 0.34.0 an zwei Stellen: die rechte
-- Spalte des Designers trägt für einen Aurenindikator mehr
-- Bedienelemente, als in ihre 372 Einheiten passen, und die Seite
-- "Aussehen" hat Laschen (drei bis 0.52.1, seit 0.53.0 zwei). Ein Rollrahmen wäre der naheliegende
-- Weg und ist der verbotene -- Oberflaeche/Designer.lua:15 hält fest,
-- dass er in 0.5.0 bewusst entfernt wurde.
--
-- SEIT 0.35.0 OHNE TabSystemTemplate. Die Vorlage war erbbar und
-- lief, aber sie brachte Blizzards Reiteroptik mit -- und zwischen
-- den Quellbäumen zwei Unterschiede, die beide umgangen werden
-- mussten (RemoveAllTabs gibt es nur auf Forever, AddTab nimmt dort
-- ein Symbol und ruft damit SetSquareMode, das ein dateiweites
-- TabSideExtraSpacing umstellt). Dazu der Rückfall, ein
-- Durchschaltknopf -- wieder zwei Wege und zwei Aussehen.
--
-- JETZT SIND ES KNÖPFE NEBENEINANDER, einer je Lasche, mit einem
-- Bildpunkt Fuge dazwischen -- genau wie die Satzleiste des eigenen
-- Vorgängers. Die offene Lasche trägt die Akzentfarbe, die anderen
-- den neutralen Grund; mehr Unterschied braucht es nicht, und er ist
-- auf einen Blick zu sehen.
--
-- DIE BREITE TEILEN SICH DIE LASCHEN GLEICHMÄSSIG. Eine Breite je
-- Textlänge sähe besser aus und wäre die nächste Stelle, an der eine
-- lange Beschriftung die Reihe über den Rand schiebt.
local LASCHE_HOEHE = 24
local LASCHE_FUGE = 2

function F.Laschen(eltern, eintraege, lesen, schreiben, breite)
    local halter = Ohne("Frame", eltern)
    Einhaengen(eltern, halter, LASCHE_HOEHE)
    Anmelden(eltern, halter)

    -- EIN MERKER, DER DIE REIHE ERKENNBAR MACHT. Von außen sieht
    -- eine Reihe aus Knöpfen wie jeder andere Knopf aus; wer sie
    -- erkennen will (eine Prüfung, oder später /sana), braucht ein
    -- Feld dafür.
    halter.laschenreihe = true

    local Schreiben = Riegel(halter, schreiben)
    local function Liste()
        local l = (type(eintraege) == "function") and eintraege() or eintraege
        return (type(l) == "table") and l or {}
    end
    local function Jetzt()
        if type(lesen) ~= "function" then return nil end
        return lesen()
    end

    local liste = Liste()
    local knoepfe = {}

    -- Die Knöpfe entstehen EINMAL, aus der Liste beim Bauen. Eine
    -- Laschenreihe, deren Einträge sich später ändern, gibt es
    -- nicht: F.Lasche meldet alle an, bevor die Seite gebaut wird.
    local n = #liste
    for i, e in ipairs(liste) do
        local k = F.roh.KnopfRoh(halter, e.text or tostring(e.wert),
            nil, nil, LASCHE_HOEHE)
        k:SetScript("OnClick", function() Schreiben(e.wert) end)
        k.sanaWert = e.wert
        knoepfe[i] = k
    end

    -- HIER WANDERN AUCH DIE PUNKTE, nicht nur die Breiten: die
    -- Laschen liegen NEBENEINANDER, und der Versatz der zweiten
    -- hängt an der Breite der ersten. Wer nur die Breiten nachzieht,
    -- bekommt eine Reihe, die sich ueberlappt oder Lücken lässt.
    Bemessung(halter, eltern, breite, function(b)
        P.Groesse(halter, b, LASCHE_HOEHE)
        if n == 0 then return end
        local breiteJe = (b - (n - 1) * LASCHE_FUGE) / n
        for i = 1, n do
            local k = knoepfe[i]
            P.Breite(k, breiteJe)
            k:ClearAllPoints()
            P.Punkt(k, "TOPLEFT", halter, "TOPLEFT",
                (i - 1) * (breiteJe + LASCHE_FUGE), 0)
        end
    end)

    -- Welche Lasche offen ist, sagt die FARBE -- und nur sie. Ein
    -- zweites Zeichen (ein Strich darunter, eine andere Schrift)
    -- wäre eine zweite Stelle, die dasselbe sagt und beim nächsten
    -- Umbau auseinanderlaeuft.
    local function Zeigen()
        local wert = Jetzt()
        for _, k in ipairs(knoepfe) do
            F.roh.KnopfFaerben(k, (k.sanaWert == wert) and "akzent" or nil)
        end
    end
    Zeigen()

    halter.knoepfe = knoepfe
    halter.Auffrischen = Auffrischer(halter, Zeigen)
    -- Eine Lasche ZEIGT, sie ändert keine Einstellung. Darum nimmt
    -- F.SperrenAlle sie nicht mit -- dieselbe Begründung wie bei der
    -- Rahmenauswahl.
    return F.KeineSperre(halter)
end

-------------------------------------------------
-- Auswahl und Textfeld: einmal gebaut, zweimal gebraucht
--
-- F.Liste und F.Textur brauchen dieselbe Aufklappliste, F.Feld und
-- F.Textur dasselbe Eingabefeld. Darum stehen die beiden Stücke hier
-- ohne Beschriftung und ohne Platz im Stapel -- der Aufrufer setzt sie.
-------------------------------------------------

-- DIE AUSWAHLLISTE BAUT SANA SEIT 0.35.0 SELBST -- den KNOPF.
--
-- Bis dahin war es WowStyle2DropdownTemplate mit
-- WowStyle1DropdownTemplate als Rückfall und einem
-- durchschaltenden Knopf dahinter: drei Wege, drei Aussehen. Der
-- Knopf im geschlossenen Zustand ist das, was man im Fenster sieht,
-- und er sah neben den übrigen Bedienelementen fremd aus.
--
-- DAS MENUE SELBST BLEIBT BLIZZARDS, und das mit Absicht: dort
-- stecken Auswahlpunkte, Überschriften, Trenner, Symbole, gesperrte
-- Einträge, Tastatur- und Gamepadbedienung. Das nachzubauen hiesse,
-- all das noch einmal zu schreiben -- für ein Aussehen, das man nur
-- sieht, solange das Menü offen ist.
--
-- GEOEFFNET WIRD UEBER MenuUtil.CreateContextMenu(besitzer, erzeuger)
-- (Blizzard_Menu/MenuUtil.lua:151, in beiden Quellbaeumen
-- zeichengleich). Der Erzeuger hat DIESELBE Signatur wie der von
-- SetupMenu -- (besitzer, wurzel) --, es ist also genau dieselbe
-- Funktion wie vorher.
--
-- WAS DAMIT WEGFAELLT: SetDefaultText, Update() und GenerateMenu().
-- Der Knopf zeigt jetzt einfach TextZu(Lesen()); der ganze Tanz
-- darum, Blizzards Knopftext aus der Auswahl des Menüs nachzuziehen
-- (und der Fehler, den der Nutzer damit im Spiel gesehen hat), ist
-- gegenstandslos.
--
-- WAS ES KOSTET: das Menü erscheint am Mauszeiger und nicht
-- angeheftet unter dem Feld. Da man zum Aufklappen ohnehin auf dem
-- Feld steht, ist das derselbe Ort -- und die Alternative wäre
-- Menu.GetManager():OpenMenu mit einem selbst gebauten Anker, also
-- zwei Schichten tiefer in Blizzards Innereien.
local AUSWAHL_PFEIL = 10        -- Größe des Pfeils rechts im Feld
local AUSWAHL_LUFT = 6          -- Abstand zu den Raendern
-- Ab dieser Höhe rollt ein Untermenü. 20 Zeilen zu etwa 20 --
-- auch auf einem Bildschirm mit 768 Einheiten Höhe bleibt Luft.
local ROLLHOEHE = 400
F.ROLLHOEHE = ROLLHOEHE

-- ÜBERSCHRIFTEN IM MENÜ (0.13.0). Ein Eintrag mit dem Feld "kopf" ist
-- kein Wert, sondern eine Gliederung: Trennstrich und darüber ein
-- Titel. So macht es Blizzards eigene Anleitung vor --
-- Blizzard_Menu/11_0_0_MenuImplementationGuide.lua:411-412 zeigt
-- genau die Folge CreateDivider(), dann CreateTitle("..."). Beide
-- stehen in MenuUtilPrivate.Inserters und liegen damit auf der
-- Wurzelbeschreibung jeder Auswahl (MenuUtil.lua:278 und :284 im
-- Forever-Baum, :268 und :273 in retail; MenuTemplates.CreateTitle
-- ist dort eine reine Textzeile, es bringt KEINEN Strich mit --
-- darum beides).
--
-- kopf == nil  -> gewöhnlicher Eintrag
-- kopf == ""   -> nur der Trennstrich
-- kopf == Text -> Trennstrich und Titel
-- "steht gar nicht da" und "ist leer" sind also wieder nicht
-- dasselbe -- dieselbe Unterscheidung wie bei F.Liste(beschriftung)
-- und bei Sp.Auffuellen.
--
-- Vor dem ERSTEN Element kein Strich: ein Menü, das mit einem
-- Trennstrich anfängt, trennt nichts.
-- Ein Bild mitten im Text: |T...|t. Gebaut wird es von Blizzards
-- eigenem CreateTextureMarkup (Blizzard_SharedXMLBase/TextureUtil.lua,
-- Zeile 263 in BEIDEN Quellbäumen, zeichengleich) -- die Folge hat elf
-- Zahlen und HÖHE VOR BREITE, und das tippt man einmal falsch ab.
-- Darum die Funktion des Spiels und keine eigene Zeichenkette.
--
-- 64 x 64 ist die Größe der Zauberbuchsymbole, 0,1,0,1 nimmt die ganze
-- Datei: genau die Zahlen, mit denen Blizzard es selbst aufruft
-- (Blizzard_GarrisonBase/GarrisonBaseUtils.lua:576,
-- Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua:940).
--
-- Fehlt die Funktion, bleibt der Text ohne Bild. Ein Eintrag ohne
-- Symbol ist unschön, ein Menü, das beim Aufklappen wirft, ist kaputt.
local SYMBOL = 16

local function SymbolText(symbol)
    if symbol == nil then return "" end
    if type(CreateTextureMarkup) ~= "function" then return "" end
    local m = W.Ruf(CreateTextureMarkup, symbol, 64, 64, SYMBOL, SYMBOL,
        0, 1, 0, 1, 0, 0)
    if type(m) ~= "string" or m == "" then return "" end
    return m .. " "
end
F.SymbolText = SymbolText

-- Einen Menueintrag sperren. e.aus = true heißt "steht da, ist aber
-- nicht zu wählen".
--
-- EINFAERBEN MUSS SANA NICHT, nur sperren: das Menü tut es selbst.
-- MenuTemplates.lua:110-115 (beide Bäume) liest description:IsEnabled()
-- und gibt es an button:SetEnabled UND an
-- MenuTemplates.SetHierarchyEnabled weiter; das setzt jedem FontString
-- seine autoEnableTextColors (also DISABLED_FONT_COLOR) und jeder
-- Textur SetDesaturation(1) (:256-281), und der Hover-Streifen geht
-- auf MenuVariants.DisabledHighlightOpacity = .4 (:144 und
-- MenuVariants.lua:13). Ein gesperrter Knopf nimmt dadurch auch keinen
-- Klick mehr an -- genau das ist "nicht mehr wählbar".
--
-- W.Gelingt und kein roher Aufruf: fehlt einem Client SetEnabled
-- (Blizzard_Menu/Menu.lua:830, in beiden Bäumen dieselbe Zeile), soll
-- das Menü seine Einträge trotzdem zeigen.
--
-- UND ZWAR UM DEN GANZEN ZUGRIFF HERUM, nicht als W.Gelingt(
-- beschreibung.SetEnabled, ...) mit einem type()-Riegel davor. Dass
-- CreateButton die Elementbeschreibung zurückgibt, ist belegt
-- (Blizzards Leitfaden 11_0_0_MenuImplementationGuide.lua:317, die
-- Datei ist zwischen den Bäumen byteidentisch) -- ein Riegel gegen
-- "gibt nichts zurück" wäre also ein Riegel vor einem Tor, das es
-- nicht gibt, und von keinem Lauf zu erreichen. So deckt dasselbe
-- pcall beide Fälle: keine Beschreibung und kein SetEnabled.
local function Sperren(beschreibung)
    return W.Gelingt(function() beschreibung:SetEnabled(false) end)
end

-- Das Muster eines Auswahleintrags (0.77.0) -- siehe den Aufruf im
-- Erzeuger. Breite und Hoehe des Streifens stehen hier EINMAL.
--
-- DIE TEXTUR GEHOERT BLIZZARD, NICHT UNS. AttachTexture holt sie aus
-- einem Vorrat, den sich ALLE Menues des Spiels teilen
-- (Blizzard_Menu/Compositor.lua:31, zurueckgestellt ueber
-- SetToDefaults in :4-14). Darum bekommt sie hier nur, was Blizzards
-- eigener Code ihr auch gibt und was der Vorrat nachweislich
-- zuruecknimmt: Groesse, Anker, Textur oder Atlas, Texturausschnitt
-- (MenuTemplates.AttachTexture mischt SetAtlas und SetTexture auf
-- demselben Vorrat -- das ginge ohne Zuruecksetzen des Ausschnitts
-- nicht). KEINE Faerbung und KEIN Kacheln: ob SetToDefaults die
-- zuruecknimmt, steht nirgends, und bliebe eines haengen, waeren
-- danach die Symbole in Blizzards eigenen Menues gefaerbt oder
-- zerschnitten.
--
-- EINE KACHELNDE EIGENE DATEI zeigt darum ihren linken AUSSCHNITT in
-- Originalbreite (72 von 256) -- dasselbe Bild, das das Kacheln auf
-- einem Balken dieser Breite ergibt. Gestreckt waeren aus den
-- Streifen breite Baender geworden, also ein anderes Muster als das
-- gewaehlte.
--
-- ALLES UEBER W.Gelingt/W.Ruf: der Initialisierer laeuft in Blizzards
-- Menuecode. Wirft er, bleibt die Zeile halb gebaut. Fehlt einem
-- Client AddInitializer oder AttachTexture, gibt es das Muster nicht
-- -- die Auswahl selbst bleibt, wie sie war.
local MUSTER_BREITE, MUSTER_HOEHE, MUSTER_LUFT = 72, 12, 10
F.MUSTER_BREITE, F.MUSTER_HOEHE = MUSTER_BREITE, MUSTER_HOEHE

local function MusterStellen(knopf, e)
    if type(knopf) ~= "table" then return nil end
    local tex = W.Ruf(knopf.AttachTexture, knopf)
    if type(tex) ~= "table" then return nil end
    W.Gelingt(tex.SetSize, tex, MUSTER_BREITE, MUSTER_HOEHE)
    W.Gelingt(tex.SetPoint, tex, "RIGHT", knopf, "RIGHT", -4, 0)
    local A = S.kern.aussehen
    if e.art == "atlas" then
        W.Gelingt(tex.SetAtlas, tex, e.muster)
    else
        W.Gelingt(tex.SetTexture, tex, e.muster)
    end
    if type(A) == "table" and type(A.EigenKachelt) == "function"
        and A.EigenKachelt(e.muster) then
        W.Gelingt(tex.SetTexCoord, tex, 0, MUSTER_BREITE / A.EIGEN_BREITE, 0, 1)
    end
    -- Die Zeile so breit wie Text + Luft + Muster. Der Text ist ein
    -- gewoehnlicher Name aus unserer Liste und nie geheim.
    local breite = 0
    local fs = knopf.fontString
    if type(fs) == "table" then
        breite = W.Zahl(W.Ruf(fs.GetUnboundedStringWidth, fs)) or 0
    end
    return breite + 2 * MUSTER_LUFT + MUSTER_BREITE + 24, 20
end
F.roh = F.roh or {}
F.roh.MusterStellen = MusterStellen

local function Muster(beschreibung, e)
    return W.Gelingt(function()
        beschreibung:AddInitializer(function(knopf)
            return MusterStellen(knopf, e)
        end)
    end)
end

local function AuswahlBauen(halter, breite, Eintraege, Lesen, Schreiben)
    -- Nur die wählbaren Einträge. Ohne diese Trennung fände TextZu
    -- eine Überschrift als "Wert" -- ihr wert ist nil, und ein
    -- ungesetzter Wert ist auch nil --, und der Rückfallknopf
    -- schaltete durch die Überschriften mit.
    --
    -- mitGesperrten trennt die ZWEI Fragen, die bisher eine waren:
    -- "welchen Text zeigt dieser Wert?" muss auch einen gesperrten
    -- Eintrag finden (sonst zeigte eine Liste, deren gespeicherter
    -- Wert gerade gesperrt ist, ein nacktes "--"), "wohin schaltet der
    -- Rückfallknopf weiter?" darf ihn nicht finden.
    local function Waehlbare(mitGesperrten)
        local alle, nur = Eintraege(), {}
        for _, e in ipairs(alle) do
            if type(e.unter) == "table" then
                -- Ein Untermenü (0.168.29) ist selbst kein Wert --
                -- wählbar ist, was darin steht.
                for _, u in ipairs(e.unter) do
                    if mitGesperrten or not u.aus then nur[#nur + 1] = u end
                end
            elseif e.kopf == nil and (mitGesperrten or not e.aus) then
                nur[#nur + 1] = e
            end
        end
        return nur
    end

    local function TextZu(wert)
        for _, e in ipairs(Waehlbare(true)) do
            -- Mit Symbol, wenn der Eintrag eines trägt: der
            -- geschlossene Knopf soll dasselbe zeigen wie die Zeile im
            -- Menü, aus der er stammt.
            -- Lz HIER: mit einem Symbol davor ist der ganze Text kein
            -- Schluessel der Uebersetzung mehr.
            if e.wert == wert then return SymbolText(e.symbol) .. Lz(e.text) end
        end
        -- Ein freier Wert, der in keiner Liste steht, zeigt sich selbst.
        if type(wert) == "string" and wert ~= "" then return wert end
        return "--"
    end

    -- VORWAERTSDEKLARIERT (Regel 23): der Erzeuger unten ruft Zeigen,
    -- und Zeigen entsteht erst nach ihm -- der Knopf, den es stellt,
    -- gibt es vorher nicht. Ohne diese Zeile zeigte der Name dort auf
    -- eine GLOBALE gleichen Namens, und nach einer Auswahl bliebe der
    -- alte Text stehen. Dieselbe Falle wie bei D.VorschauEbenen
    -- (0.28.0), D.ArtStellen (0.29.0) und Zeigen in F.Laschenseite
    -- (0.34.0) -- viermal gereicht, und seit 0.35.0 fängt
    -- Pruefung/gerippe_dry.lua sie an den Globalen ab.
    local Zeigen

    -- DER ERZEUGER. Dieselbe Funktion wie vorher bei SetupMenu --
    -- Blizzards Menü ruft sie mit (besitzer, wurzel).
    local function Erzeuger(_, wurzel)
        local etwas = false
        for _, e in ipairs(Eintraege()) do
            if e.kopf ~= nil then
                -- W.Gelingt und nicht ein roher Aufruf: fehlt einem
                -- Client eine der beiden, soll das Menü seine
                -- Einträge trotzdem zeigen. Eine Auswahl ohne
                -- Gliederung ist unschön, eine Auswahl, die beim
                -- Aufklappen wirft, ist kaputt.
                if etwas then W.Gelingt(wurzel.CreateDivider, wurzel) end
                if e.kopf ~= "" then
                    W.Gelingt(wurzel.CreateTitle, wurzel, Lz(e.kopf))
                end
            elseif type(e.unter) == "table" then
                -- EIN UNTERMENUE (0.168.29). Ein Eintrag mit dem Feld
                -- "unter" (eine Liste gewöhnlicher Einträge) ist kein
                -- Wert, sondern eine Gruppe, die zur Seite aufklappt.
                -- Blizzards Leitfaden
                -- (11_0_0_MenuImplementationGuide.lua:27-32): eine
                -- Elementbeschreibung, der man Elemente gibt, WIRD ein
                -- Untermenü -- CreateButton ohne Rückruf, darauf
                -- CreateRadio.
                --
                -- MIT ROLLGRENZE (ebd.:345-351; SetScrollMode liegt
                -- auf BaseMenuDescriptionMixin, Menu.lua:227, und
                -- davon erben Wurzel UND Element, :469 und :503):
                -- gerollt wird erst, wenn der Inhalt höher ist
                -- (Menu.lua:1449-1456). Ein Untermenü wird nie in den
                -- Bildschirm geschoben (Leitfaden :360) -- die Grenze
                -- ist also die Sicherung für eine Gruppe, die wächst.
                local gruppe = wurzel:CreateButton(Lz(e.text))
                W.Gelingt(gruppe.SetScrollMode, gruppe, ROLLHOEHE)
                for _, u in ipairs(e.unter) do
                    local eintrag = gruppe:CreateRadio(Lz(u.text),
                        function(wert) return wert == Lesen() end,
                        function(wert) Schreiben(wert) Zeigen() end,
                        u.wert)
                    if u.aus then Sperren(eintrag) end
                end
            elseif e.symbol ~= nil then
                -- EIN EINTRAG MIT SYMBOL IST EIN KNOPF, KEIN
                -- AUSWAHLPUNKT. Der Punkt und das Symbol säßen an
                -- derselben Stelle, und zwei Zeichen links vom Namen
                -- sind eines zu viel -- der Nutzer hat "Icons STATT
                -- der Punkte" verlangt.
                --
                -- Was gewählt ist, sagt dann die Farbe: ohne
                -- Auswahlpunkt gäbe es sonst im offenen Menü kein
                -- Zeichen dafür. Der geschlossene Knopf zeigt es
                -- ohnehin (TextZu).
                --
                -- CreateButton reicht die DATEN an den Rückruf durch,
                -- genau wie CreateRadio: Menu.lua:892 ruft
                -- responder(descriptionProxy:GetData(), ...).
                local text = SymbolText(e.symbol) .. Lz(e.text)
                if e.wert == Lesen() then
                    text = "|cffffd100" .. text .. "|r"
                end
                local eintrag = wurzel:CreateButton(text,
                    function(wert) Schreiben(wert) Zeigen() end,
                    e.wert)
                if e.aus then Sperren(eintrag) end
            else
                local eintrag = wurzel:CreateRadio(Lz(e.text),
                    function(wert) return wert == Lesen() end,
                    function(wert) Schreiben(wert) Zeigen() end,
                    e.wert)
                if e.aus then Sperren(eintrag) end
                -- EIN MUSTER NEBEN DEM NAMEN (0.77.0). Verlangt: "bei
                -- der Texturauswahl noch ein sample neben den Text".
                -- Ein Eintrag mit dem Feld "muster" (ein Texturpfad
                -- oder Atlasname) zeigt rechts in seiner Zeile einen
                -- Streifen dieser Textur.
                --
                -- Blizzards eigener Weg, aus dem Leitfaden des Menues
                -- (Blizzard_Menu/11_0_0_MenuImplementationGuide.lua:
                -- 272-294): AddInitializer, darin button:AttachTexture(),
                -- und die Zeile meldet ihre Breite selbst zurueck --
                -- sonst bemisst das Menue nur den Text, und das Muster
                -- laege darauf.
                if type(e.muster) == "string" and e.muster ~= "" then
                    Muster(eintrag, e)
                end
            end
            etwas = true
        end
    end

    -- Der Knopf: Text links, Pfeil rechts, flache Fläche darunter.
    --
    -- OHNE BREITE GEBAUT IST ERLAUBT (0.57.0): der Aufrufer stellt sie
    -- in seiner Bemessung, und bis die läuft, genügt dieselbe
    -- Vorgabe, die auch KnopfRoh nimmt.
    local k = Ohne("Button", halter)
    P.Groesse(k, breite or 160, ZEILE)
    St.Flaeche(k, {radius = St.RADIUS})

    local t = Text(k, "GameFontNormal")
    t:SetPoint("LEFT", k, "LEFT", AUSWAHL_LUFT, 0)
    t:SetPoint("RIGHT", k, "RIGHT",
        -(AUSWAHL_PFEIL + 2 * AUSWAHL_LUFT), 0)
    t:SetJustifyH("LEFT")
    W.Gelingt(t.SetWordWrap, t, false)
    k.sanaText = t
    W.Gelingt(k.SetFontString, k, t)

    local pfeil = St.Zeichen(k, "pfeil", AUSWAHL_PFEIL)
    if pfeil then
        pfeil:SetPoint("RIGHT", k, "RIGHT", -AUSWAHL_LUFT, 0)
        W.Gelingt(pfeil.SetVertexColor, pfeil, unpack(St.FARBE.pfeil))
        St.BeiWechsel(function()
            W.Gelingt(pfeil.SetVertexColor, pfeil, unpack(St.FARBE.pfeil))
        end)
    end
    k.sanaPfeil = pfeil
    -- DER ERZEUGER HAENGT AM KNOPF, wie sanaText und sanaPfeil. Bis
    -- 0.35.0 lag er in Blizzards DropdownButton (SetupMenu), und von
    -- außen war er über diesen zu finden. Jetzt gäbe ihn sonst nur
    -- noch der Klick her -- und damit wäre von einem Auswahlfeld aus
    -- nicht mehr zu sagen, WAS es anbietet, ohne es zu öffnen.
    k.sanaMenue = Erzeuger

    Zeigen = function() Beschriften(k, TextZu(Lesen())) end

    -- DER RAND LEUCHTET UNTER DER MAUS, nicht die Fläche: ein
    -- Auswahlfeld ist breit, und eine ganze helle Fläche zoege mehr
    -- Aufmerksamkeit auf sich als der Knopf daneben. So macht es auch
    -- der eigene Vorgänger.
    k:SetScript("OnEnter", function(self)
        St.RandFarbe(self, St.AkzentFarbe(1))
        if pfeil then W.Gelingt(pfeil.SetVertexColor, pfeil, St.Akzent(1)) end
    end)
    k:SetScript("OnLeave", function(self)
        St.RandFarbe(self, St.FARBE.rand)
        if pfeil then
            W.Gelingt(pfeil.SetVertexColor, pfeil, unpack(St.FARBE.pfeil))
        end
    end)

    -- Das offene Menü merken, damit der ZWEITE Klick schließt.
    -- Ohne das oeffnete er es neu -- CreateContextMenu schließt
    -- zuerst alle Menüs (Menu.lua:2555) und baute es dann sofort
    -- wieder auf, der Knopf wäre also nicht zuzuklappen.
    local menue = nil
    k:SetScript("OnClick", function(self)
        if menue then
            W.Gelingt(menue.Close, menue)
            menue = nil
            return
        end
        if type(MenuUtil) ~= "table"
            or type(MenuUtil.CreateContextMenu) ~= "function" then
            -- OHNE MENUESYSTEM WIRD DER KNOPF ZUM DURCHSCHALTER.
            -- Blizzard_Menu lädt auf beiden Clients bedingungslos,
            -- dieser Fall ist also keiner, den jemand erleben wird --
            -- aber ein Auswahlfeld, das beim Klick NICHTS tut, wäre
            -- das Schlimmste von allem: der Nutzer suchte den Fehler
            -- bei sich.
            --
            -- WAEHLBARE, nicht Einträge: durch eine Überschrift
            -- kann man nicht weiterschalten, und ein Klick, der auf
            -- einer Überschrift stehenbliebe, schriebe nil in die
            -- Einstellung. Ohne mitGesperrten, also ohne die
            -- Einträge mit e.aus: ein gesperrter Eintrag ist auf
            -- diesem Weg genauso unwaehlbar wie im Menü.
            local liste = Waehlbare()
            if #liste == 0 then return end
            local jetzt, naechster = Lesen(), 1
            for i, eintrag in ipairs(liste) do
                if eintrag.wert == jetzt then naechster = (i % #liste) + 1 end
            end
            Schreiben(liste[naechster].wert)
            Zeigen()
            return
        end
        menue = W.Ruf(MenuUtil.CreateContextMenu, self, Erzeuger)
        if type(menue) ~= "table" then
            -- Kein Rahmen zurück: dann gibt es auch nichts zu
            -- merken, und der nächste Klick öffnet wieder.
            menue = nil
            return
        end
        -- Schliesst das Menü von sich aus (Klick daneben, Escape,
        -- eine Auswahl), muss der Merker mit.
        W.Gelingt(menue.SetClosedCallback, menue, function() menue = nil end)
    end)

    Zeigen()
    return k, Zeigen, true
end

-- Eingabefeld.
--
-- SEIT 0.35.0 OHNE InputBoxTemplate. Die Vorlage brachte einen
-- goldenen Rahmen mit; dahinter stand ein Rückfall, der gar nichts
-- tippen liess, sondern nur durch Vorschläge schaltete. Jetzt ist es
-- eine EditBox ohne Vorlage mit der flachen Fläche aus
-- Oberflaeche/Stil.lua -- und damit gibt es den Rückfall nicht mehr:
-- eine EditBox kann jeder Client, sie ist ein Rahmentyp und keine
-- Vorlage.
FeldBauen = function(halter, breite, Lesen, Schreiben, vorschlaege)
    local function Jetzt()
        local w = Lesen()
        return type(w) == "string" and w or ""
    end

    -- Ohne Breite gebaut wie bei AuswahlBauen: sie kommt aus der
    -- Bemessung des Aufrufers.
    local kasten = Ohne("EditBox", halter)
    P.Groesse(kasten, breite or 160, 20)
    St.Flaeche(kasten, {radius = St.RADIUS_KLEIN})
    -- Ohne das greift das Feld beim Bauen den Tastendruck ab, und die
    -- Seite fängt an, Buchstaben zu fressen.
    W.Gelingt(kasten.SetAutoFocus, kasten, false)
    W.Gelingt(kasten.SetMaxLetters, kasten, 250)
    -- Die Vorlage brachte Schrift und Einzug mit; ohne sie beides
    -- selbst setzen, sonst steht der Text am Rand und in der
    -- Vorgabeschrift des Clients.
    W.Gelingt(kasten.SetFontObject, kasten, "GameFontHighlight")
    W.Gelingt(kasten.SetTextInsets, kasten, 5, 5, 0, 0)
    W.Gelingt(kasten.SetJustifyH, kasten, "LEFT")
    W.Gelingt(kasten.SetJustifyV, kasten, "MIDDLE")
    kasten:SetText(Jetzt())

    local function Zeigen() kasten:SetText(Jetzt()) end
    -- VERLASSEN UEBERNIMMT (0.139.0). Verlangt: "bei Eingabefenstern
    -- wie zum Beispiel Custom-Windows-Titel sollte auch ein leave box
    -- ausreichen um den Text zu uebernehmen und nicht unbedingt Enter
    -- notwendig sein". Bis 0.138.1 verwarf der Fokusverlust.
    --
    -- ESCAPE VERWIRFT WEITER. Enter und Escape nehmen dem Feld selbst
    -- den Fokus (ClearFocus) -- das loest OnEditFocusLost aus. Der
    -- Merker "entschieden" sagt dem bei Enter, dass schon entschieden
    -- ist: sonst wuerde eine abgelehnte Eingabe zweimal vorgelegt (und
    -- zweimal im Chat gemeldet).
    --
    -- NUR WAS SICH GEAENDERT HAT: ein Feld, in das man nur hineingeklickt
    -- hat, schreibt beim Verlassen nichts.
    local entschieden = false
    kasten:SetScript("OnEnterPressed", function(self)
        entschieden = true
        Schreiben(self:GetText() or "")
        self:ClearFocus()
        entschieden = false
        Zeigen()
    end)
    -- Ohne das OnEscapePressed schluckt das Feld die Taste und das
    -- Fenster bleibt offen.
    -- ERST ZURUECKSTELLEN, DANN DEN FOKUS ABGEBEN: so steht beim
    -- Fokusverlust wieder der alte Text im Feld, und der schreibt
    -- nichts. Ein Merker waere hier eine Zeile, die nichts tut (die
    -- Gegenprobe dazu blieb gruen).
    kasten:SetScript("OnEscapePressed", function(self)
        Zeigen()
        self:ClearFocus()
    end)
    kasten:SetScript("OnEditFocusLost", function(self)
        St.RandFarbe(self, St.FARBE.rand)
        F.FokusFeld(self, false)
        if not entschieden then
            local text = self:GetText() or ""
            if text ~= Jetzt() then Schreiben(text) end
        end
        Zeigen()
    end)
    -- DER RAND LEUCHTET, SOLANGE DAS FELD DEN FOKUS HAT. Ohne das
    -- sieht man einem flachen Feld nicht an, ob die Tastatur gerade
    -- hineinschreibt -- bei der Vorlage tat das der goldene Rahmen.
    kasten:SetScript("OnEditFocusGained", function(self)
        St.RandFarbe(self, St.AkzentFarbe(1))
        F.FokusFeld(self, true)
    end)
    return kasten, Zeigen, true
end

-- EIN FELD FUER EINE LANGE KETTE (0.32.0).
--
-- F.Feld taugt dafür NICHT: es setzt SetMaxLetters(250), und eine
-- Export-Kette ist ein Vielfaches davon. Das Feld schnitte sie
-- stillschweigend ab -- der Nutzer bekäme eine Kette, die aussieht
-- wie eine und beim Einfuegen nichts ergibt.
--
--   SetMaxLetters(0) hebt die Grenze auf
--   ("0 for no limit", wowprogramming.com/docs/widgets/EditBox)
--   HighlightText() ohne Argumente markiert den ganzen Inhalt
--   (warcraft.wiki.gg, API:EditBox_HighlightText)
--
-- MARKIEREN STATT KOPIEREN: ein Addon kann die Zwischenablage nicht
-- beschreiben. Es kann nur den Text hinlegen und markieren -- Strg+C
-- drueckt der Nutzer. Genau so macht es auch der eigene Vorgänger.
--
-- EINZEILIG, WENN NICHTS ANDERES GESAGT IST: eine EditBox rollt
-- waagerecht von selbst, eine mehrzeilige braucht einen ScrollFrame
-- darum.
--
-- MEHRZEILIG MIT "zeilen" (0.148.1). Verlangt: "den Profilexport/
-- -Import kann doch sicherlich eine größere Textbox sein". Zu lesen
-- ist die Kette nicht -- aber in einer Zeile sah man auch nicht, OB
-- etwas darin steht und wie viel. Mit zeilen > 1 ist das Feld so
-- viele Zeilen hoch: ein ScrollFrame (er schneidet ab), darin die
-- EditBox als Rollkind, mehrzeilig. Ohne Vorlage, wie alles hier.
--   * Das Mausrad rollt; der Rollstand folgt dem Cursor
--     (OnCursorChanged), wie in Blizzards ScrollingEdit.
--   * Ein Klick in die leere Fläche darunter setzt den Cursor ins Feld
--     -- die EditBox selbst ist nur so hoch wie ihr Text.
--   * Ein Zeilenumbruch in der Kette schadet nicht: P.Einfuegen nimmt
--     alle Leerzeichen und Umbrüche heraus.
-- UND ES IST AUCH DAS FELD FUER EINEN FREIEN NAMEN. Bis 0.34.0 fiel
-- F.Feld ohne InputBoxTemplate auf einen Knopf zurück, der durch
-- VORSCHLAEGE schaltete -- für einen Profilnamen, den es noch nicht
-- gibt, war das kein Rückfall, sondern eine Sackgasse. Seit 0.35.0
-- braucht F.Feld keine Vorlage mehr und hat darum auch diesen
-- Rückfall nicht mehr; F.Kette bleibt trotzdem eigenstaendig, denn
-- die Laengengrenze und das Markieren unterscheiden sie.
--
-- beschriftung == nil heißt KEINE Marke (die Kette nimmt die ganze
-- Breite), sonst steht sie links wie bei F.Feld.
F.KETTE_ZEILENHOEHE = 12
function F.Kette(eltern, beschriftung, lesen, schreiben, breite, zeilen)
    zeilen = (type(zeilen) == "number" and zeilen > 1) and math.floor(zeilen) or 1
    local mehr = zeilen > 1
    -- Einzeilig 20 hoch in einer Zeile von ZEILE; mehrzeilig der Text
    -- und oben wie unten vier Luft.
    local feldHoehe = mehr and (zeilen * F.KETTE_ZEILENHOEHE + 8) or 20
    local hoehe = mehr and (feldHoehe + 4) or ZEILE
    local halter = Ohne("Frame", eltern)
    Einhaengen(eltern, halter, hoehe)
    Anmelden(eltern, halter)

    local Schreiben = Riegel(halter, schreiben)
    local function Jetzt()
        local w = (type(lesen) == "function") and lesen() or ""
        return type(w) == "string" and w or ""
    end

    local marke = nil
    if beschriftung ~= nil then
        marke = Text(halter, "GameFontNormal")
        marke:SetPoint("LEFT", halter, "LEFT", 0, 0)
        marke:SetText(beschriftung)
        marke:SetJustifyH("LEFT")
    end

    -- Ohne Vorlage, wie jedes Bedienelement seit 0.35.0.
    local kasten, rollfeld
    if mehr then
        -- Die FLÄCHE trägt der Rollrahmen: die EditBox ist nur so hoch
        -- wie ihr Text, und ein leeres Feld wäre sonst nicht zu sehen.
        rollfeld = Ohne("ScrollFrame", halter)
        St.Flaeche(rollfeld, {radius = St.RADIUS_KLEIN})
        kasten = Ohne("EditBox", rollfeld)
        W.Gelingt(kasten.SetMultiLine, kasten, true)
        W.Gelingt(rollfeld.SetScrollChild, rollfeld, kasten)
        W.Gelingt(kasten.SetFontObject, kasten, "GameFontHighlightSmall")
        W.Gelingt(kasten.SetTextInsets, kasten, 5, 5, 4, 4)
        W.Gelingt(kasten.SetJustifyH, kasten, "LEFT")
        W.Gelingt(kasten.SetJustifyV, kasten, "TOP")
        local function Rollen(auf)
            local jetzt = W.Zahl(W.Ruf(rollfeld.GetVerticalScroll, rollfeld)) or 0
            local weit = W.Zahl(W.Ruf(rollfeld.GetVerticalScrollRange, rollfeld)) or 0
            local ziel = math.max(0, math.min(weit, auf))
            if ziel ~= jetzt then
                W.Gelingt(rollfeld.SetVerticalScroll, rollfeld, ziel)
            end
            return ziel
        end
        halter.Rollen = Rollen
        W.Gelingt(rollfeld.EnableMouseWheel, rollfeld, true)
        rollfeld:SetScript("OnMouseWheel", function(_, richtung)
            local jetzt = W.Zahl(W.Ruf(rollfeld.GetVerticalScroll, rollfeld)) or 0
            Rollen(jetzt - (W.Zahl(richtung) or 0) * 2 * F.KETTE_ZEILENHOEHE)
        end)
        -- Der Cursor bleibt im Bild. y ist der Abstand der Cursorzeile
        -- von der Oberkante der EditBox, nach unten NEGATIV.
        kasten:SetScript("OnCursorChanged", function(_, _, y, _, zeilenhoehe)
            y, zeilenhoehe = W.Zahl(y), W.Zahl(zeilenhoehe)
            if not y or not zeilenhoehe then return end
            local oben, unten = -y, -y + zeilenhoehe
            local jetzt = W.Zahl(W.Ruf(rollfeld.GetVerticalScroll, rollfeld)) or 0
            if oben < jetzt then
                Rollen(oben)
            elseif unten > jetzt + feldHoehe then
                Rollen(unten - feldHoehe)
            end
        end)
        rollfeld:SetScript("OnMouseDown", function()
            W.Gelingt(kasten.SetFocus, kasten)
        end)
    else
        kasten = Ohne("EditBox", halter)
        St.Flaeche(kasten, {radius = St.RADIUS_KLEIN})
        W.Gelingt(kasten.SetFontObject, kasten, "GameFontHighlightSmall")
        W.Gelingt(kasten.SetTextInsets, kasten, 5, 5, 0, 0)
        W.Gelingt(kasten.SetJustifyH, kasten, "LEFT")
        W.Gelingt(kasten.SetJustifyV, kasten, "MIDDLE")
    end

    W.Gelingt(kasten.SetAutoFocus, kasten, false)
    -- 0 HEISST OHNE GRENZE. Ohne diese Zeile greift die Vorgabe des
    -- Templates, und die ist kürzer als jede Kette.
    W.Gelingt(kasten.SetMaxLetters, kasten, 0)
    W.Gelingt(kasten.SetText, kasten, Jetzt())

    local function Zeigen()
        W.Gelingt(kasten.SetText, kasten, Jetzt())
    end

    kasten:SetScript("OnEnterPressed", function(self)
        Schreiben(self:GetText() or "")
        self:ClearFocus()
    end)
    kasten:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)

    -- BEI JEDEM HINEINKLICKEN NEU MARKIEREN, nicht nur einmal nach
    -- dem Ausgeben. Genau das macht der eigene Vorgänger:
    --OnEditFocusGained
    -- UND OnMouseUp rufen HighlightText, und zwar NUR beim Export --
    -- beim Import wäre es im Weg, denn dort will man einfuegen und
    -- nicht kopieren.
    --
    -- Ein Addon kann die Zwischenablage nicht beschreiben. Alles, was
    -- es tun kann, ist den Text markiert hinzulegen -- und wer einmal
    -- woanders hinklickt, verliert die Markierung. Ohne diese zwei
    -- Zeilen müsste er sie von Hand ziehen.
    halter._markierbar = false
    local function Markieren()
        if not halter._markierbar then return end
        W.Gelingt(kasten.HighlightText, kasten)
    end
    kasten:SetScript("OnEditFocusGained", Markieren)
    kasten:SetScript("OnMouseUp", Markieren)
    -- SOBALD DER NUTZER TIPPT ODER EINFUEGT, ist es seine Kette und
    -- nicht mehr unsere: ab da nicht mehr markieren. userInput ist
    -- genau dafür da und unterscheidet das von einem SetText aus dem
    -- Code.
    kasten:SetScript("OnTextChanged", function(_, userInput)
        if userInput then halter._markierbar = false end
    end)
    -- KEIN Zeigen() beim Fokusverlust, anders als bei F.Feld: was der
    -- Nutzer gerade eingefuegt hat, soll stehenbleiben, bis er
    -- "Uebernehmen" drueckt. Ein Feld, das die eingefuegte Kette beim
    -- Wegklicken wieder leert, wäre unbedienbar.

    Bemessung(halter, eltern, breite, function(b)
        P.Groesse(halter, b, hoehe)
        local x = marke and MarkenVersatz(b) or 0
        if marke then marke:SetWidth(x - 4) end
        local feldBreite = math.max(40, b - x)
        if mehr then
            P.Groesse(rollfeld, feldBreite, feldHoehe)
            rollfeld:ClearAllPoints()
            P.Punkt(rollfeld, "TOPLEFT", halter, "TOPLEFT", x, 0)
            -- NUR DIE BREITE: mehrzeilig bemisst die EditBox ihre Höhe
            -- am Text, und an der Breite bricht sie um.
            W.Gelingt(kasten.SetWidth, kasten, feldBreite)
        else
            P.Groesse(kasten, feldBreite, 20)
            kasten:ClearAllPoints()
            P.Punkt(kasten, "LEFT", halter, "LEFT", x, 0)
        end
    end)

    halter.kasten = kasten
    halter.rollfeld = rollfeld
    halter.zeilen = zeilen
    halter.marke = marke
    halter.Markieren = function()
        halter._markierbar = true
        W.Gelingt(kasten.SetFocus, kasten)
        W.Gelingt(kasten.HighlightText, kasten)
    end
    halter.Text = function() return kasten:GetText() or "" end
    halter.Setzen = function(text)
        -- Ein SetText aus dem Code nimmt die Markierbarkeit zurück;
        -- wer sie will, ruft Markieren() danach. So bleibt "ausgeben"
        -- der einzige Weg, der sie setzt.
        halter._markierbar = false
        W.Gelingt(kasten.SetText, kasten, type(text) == "string" and text or "")
        -- Ein neuer Text fängt oben an.
        if rollfeld then W.Gelingt(rollfeld.SetVerticalScroll, rollfeld, 0) end
    end
    halter.Auffrischen = Auffrischer(halter, Zeigen)
    return halter
end

-- Auswahlliste. eintraegeFn liefert eine Liste von {wert=, text=};
-- ein Eintrag {kopf = "..."} ist statt dessen eine Überschrift im
-- aufgeklappten Menü (siehe AuswahlBauen oben). Das braucht die Seite
-- "Klickzauber" für die Zauberliste, die nach Fähigkeitsgruppen
-- geteilt ist.
--
-- beschriftung == nil heißt KEINE MARKE: die Auswahl nimmt die ganze
-- Breite. Das braucht die Seite "Klickzauber", wo drei Auswahlen
-- nebeneinander in schmalen Spalten stehen und der Spaltenkopf schon
-- sagt, was sie bedeuten -- eine leere Marke nähme dort 45 % der
-- Spaltenbreite für einen Text, der nicht da ist.
--
-- EIN EINTRAG MIT e.aus = true IST GESPERRT: er steht im Menü, ist aber
-- nicht zu wählen -- und der Rückfallknopf schaltet nicht auf ihn
-- weiter. Eingefärbt wird er vom Menü selbst, nicht von hier (siehe
-- Sperren() oben bei AuswahlBauen). Sein Text ist weiter zu sehen,
-- wenn er der GESPEICHERTE Wert ist; sonst stünde dort "--", obwohl
-- die Einstellung etwas anderes sagt.
--
-- beschriftung == "" gibt WEITER eine leere Marke und damit dieselbe
-- Geometrie wie bisher. "steht gar nicht da" und "ist leer" sind also
-- nicht dasselbe -- dieselbe Unterscheidung wie bei Sp.Auffuellen.
-- Die vier bestehenden Aufrufstellen (F.Rahmenauswahl, die Seite
-- "Aussehen", zwei im Designer) geben alle eine Zeichenkette mit und
-- ändern ihr Verhalten damit nicht.
function F.Liste(eltern, beschriftung, eintraegeFn, lesen, schreiben, breite)
    local halter = Ohne("Frame", eltern)
    Einhaengen(eltern, halter, ZEILE)
    Anmelden(eltern, halter)

    local Schreiben = Riegel(halter, schreiben)
    local function Eintraege()
        local l = eintraegeFn and eintraegeFn() or nil
        return type(l) == "table" and l or {}
    end
    local function Lesen()
        if type(lesen) ~= "function" then return nil end
        return lesen()
    end

    local marke = nil
    if beschriftung ~= nil then
        marke = Text(halter, "GameFontNormal")
        marke:SetPoint("LEFT", halter, "LEFT", 0, 0)
        marke:SetText(beschriftung)
        marke:SetJustifyH("LEFT")
    end

    local wahl, Zeigen = AuswahlBauen(halter, nil, Eintraege, Lesen, Schreiben)

    -- Die Beschriftung nimmt die linke Hälfte, die Auswahl die rechte.
    -- Feste 150 waren der Fehler von 0.5.0: in einem Spaltenfach von
    -- 280 blieb danach kein Platz mehr für die Liste.
    --
    -- Gedeckelt auf Blizzards Listenbreite (BLIZZ_LISTE, 220):
    -- Blizzard_SettingControls.lua:818 setzt
    -- self.Control.Dropdown:SetWidth(220). Was dadurch frei wird,
    -- behält die Beschriftung -- Blizzards Festversatz
    -- (CENTER minus 48) ist NICHT übernommen, er setzt Blizzards
    -- Zeilenbreite voraus (siehe Masseblock oben). In einem Fach
    -- von 280 bindet b - x mit 143 weiter zuerst.
    Bemessung(halter, eltern, breite, function(b)
        P.Groesse(halter, b, ZEILE)
        local x, listeBreite = 0, b
        if marke then
            x = MarkenVersatz(b)
            listeBreite = math.max(90, math.min(BLIZZ_LISTE, b - x))
            marke:SetWidth(x - 4)
        end
        P.Breite(wahl, listeBreite)
        wahl:ClearAllPoints()
        P.Punkt(wahl, "LEFT", halter, "LEFT", x, 0)
    end)
    halter.marke = marke

    halter.liste = wahl
    halter.Auffrischen = Auffrischer(halter, Zeigen)
    F.Info(halter, beschriftung)
    return halter
end

-- Textfeld. vorschlaege (freiwillig) ist eine Liste von Zeichenketten
-- für den Rückfall ohne InputBoxTemplate.
--
-- beschriftung == nil heißt KEINE MARKE, genau wie bei F.Liste -- und
-- aus demselben gemessenen Grund: in einem Spaltenfach von 87 nimmt
-- die Marke 80 Einheiten, und das Feld stünde mit seinen
-- Mindestbreite 90 über den Rand des Faches hinaus. Die einzige
-- bestehende Aufrufstelle (Oberflaeche/Designer.lua:1118) gibt "Text"
-- mit und ändert ihr Verhalten damit nicht.
function F.Feld(eltern, beschriftung, lesen, schreiben, vorschlaege, breite)
    local halter = Ohne("Frame", eltern)
    Einhaengen(eltern, halter, ZEILE)
    Anmelden(eltern, halter)

    local Schreiben = Riegel(halter, schreiben)
    local function Lesen()
        if type(lesen) ~= "function" then return "" end
        return lesen()
    end

    local marke = nil
    if beschriftung ~= nil then
        marke = Text(halter, "GameFontNormal")
        marke:SetPoint("LEFT", halter, "LEFT", 0, 0)
        marke:SetText(beschriftung)
        marke:SetJustifyH("LEFT")
    end

    local kasten, Zeigen, echt = FeldBauen(halter, nil, Lesen, Schreiben, vorschlaege)

    -- Die 8 sind Luft zum rechten Rand. Bis 0.34.0 waren es die
    -- Ränder, die InputBoxTemplate links NEBEN das Feld legte; die
    -- Vorlage ist weg, der Abstand bleibt -- ein Feld, das bis an die
    -- Kante stößt, sieht aus wie abgeschnitten.
    --
    -- BUENDIG MIT DEM SPALTENRASTER, ohne Zugabe: bis 0.35.0 standen
    -- hier 6 Einheiten mehr -- die Ränder, die InputBoxTemplate links
    -- NEBEN das Feld legte. Die Vorlage ist weg, die Zugabe damit
    -- auch, und das Feld fluchtet mit allem anderen.
    Bemessung(halter, eltern, breite, function(b)
        P.Groesse(halter, b, ZEILE)
        local x, feldBreite = 0, math.max(40, b - 8)
        if marke then
            x = MarkenVersatz(b)
            feldBreite = math.max(90, b - x)
            marke:SetWidth(x - 4)
        end
        P.Breite(kasten, feldBreite)
        kasten:ClearAllPoints()
        P.Punkt(kasten, "LEFT", halter, "LEFT", x, 0)
    end)

    halter.kasten = echt and kasten or nil
    halter.knopf = (not echt) and kasten or nil
    halter.marke = marke
    halter.vorlage = echt
    halter.Auffrischen = Auffrischer(halter, Zeigen)
    F.Info(halter, beschriftung)
    return halter
end

-- Texturauswahl MIT Vorschau. Ausdrücklich verlangt: eine Liste der
-- mitgelieferten Pfade, daneben zu sehen, wie die Textur aussieht, und
-- ein freier Pfad muss eingebbar sein.
--
-- EIN FALSCHER PFAD IST AUS LUA NICHT ZU ERKENNEN. SetTexture gibt
-- zwar einen Erfolgswert zurück, aber nur ein grob falsches Argument
-- fällt dort durch; ein formal gültiger Tippfehler
-- ("Interface\\Buttons\\WHITE8x9") zeigt schlicht nichts. Darum die
-- Vorschau: wer hier eine leere Fläche sieht, hat sich vertippt. Das
-- Auge ist hier das einzige Prüfwerkzeug.
function F.Textur(eltern, beschriftung, lesen, schreiben, liste, breite)
    local halter = Ohne("Frame", eltern)
    Einhaengen(eltern, halter, 52)
    Anmelden(eltern, halter)

    local Schreiben = Riegel(halter, schreiben)

    local function Eintraege()
        local l = liste
        if type(l) == "function" then l = l() end
        if type(l) ~= "table" then l = F.Texturen() end
        return l
    end
    local function Lesen()
        local w = lesen and lesen()
        if type(w) == "string" and w ~= "" then return w end
        return TEXTUR_VORGABE
    end
    -- Schreiben und danach die ganze Zeile neu stellen: die Auswahl, das
    -- Feld und die Vorschau zeigen alle denselben Wert.
    local function SchreibenUndZeigen(wert)
        Schreiben(wert)
        if type(halter.Auffrischen) == "function" then halter.Auffrischen() end
    end

    local marke = Text(halter, "GameFontNormal")
    marke:SetPoint("TOPLEFT", halter, "TOPLEFT", 0, -4)
    marke:SetText(beschriftung or "Textur")

    local wahl, AuswahlZeigen = AuswahlBauen(halter, nil, Eintraege,
        Lesen, SchreibenUndZeigen)
    marke:SetJustifyH("LEFT")

    -- Vorschau rechts. Dunkler Grund darunter, damit eine weisse
    -- Füllung überhaupt zu sehen ist.
    local grund = halter:CreateTexture(nil, "BACKGROUND")
    grund:SetPoint("TOPRIGHT", halter, "TOPRIGHT", 0, -2)
    grund:SetColorTexture(0, 0, 0, 0.8)

    local vorschau = halter:CreateTexture(nil, "ARTWORK")
    vorschau:SetPoint("TOPRIGHT", halter, "TOPRIGHT", -1, -3)

    -- Zweite Zeile: der freie Pfad.
    local pfadMarke = Text(halter, "GameFontDisableSmall")
    pfadMarke:SetPoint("TOPLEFT", halter, "TOPLEFT", 0, -30)
    pfadMarke:SetJustifyH("LEFT")
    pfadMarke:SetText("Pfad")

    local vorrat = {}
    for i, e in ipairs(Eintraege()) do vorrat[i] = e.wert end
    local kasten, FeldZeigen, echt = FeldBauen(halter, nil, Lesen,
        SchreibenUndZeigen, vorrat)

    -- DREI SPALTEN UND ZWEI ZEILEN an einer Stelle. Die beiden
    -- Vorschauflaechen hängen rechts und behalten ihren Punkt, aber
    -- NICHT ihre Größe: der Grund ist so breit wie die Vorschau,
    -- und die ist ein Fuenftel der Zeile.
    Bemessung(halter, eltern, breite, function(b)
        P.Groesse(halter, b, 52)
        local x = math.max(80, math.floor(b * 0.35))
        local vorschauBreite = math.min(110, math.max(60, math.floor(b * 0.2)))
        local wahlBreite = math.max(90, b - x - vorschauBreite - LUFT)

        marke:SetWidth(x - 4)
        pfadMarke:SetWidth(x - 4)

        P.Breite(wahl, wahlBreite)
        wahl:ClearAllPoints()
        P.Punkt(wahl, "TOPLEFT", halter, "TOPLEFT", x, 0)

        grund:SetSize(vorschauBreite, 20)
        vorschau:SetSize(vorschauBreite - 2, 18)

        P.Breite(kasten, math.max(120, b - x - 8))
        kasten:ClearAllPoints()
        P.Punkt(kasten, "TOPLEFT", halter, "TOPLEFT",
            x + (echt and 6 or 0), -30)
    end)

    local function Zeigen()
        AuswahlZeigen()
        FeldZeigen()
        local pfad = Lesen()
        if not W.Gelingt(vorschau.SetTexture, vorschau, pfad) then
            -- Nur der grobe Fehlschlag ist hier zu fassen. Dann fällt
            -- die Vorschau auf rot, damit wenigstens DAS zu sehen ist.
            vorschau:SetColorTexture(0.6, 0.1, 0.1, 0.8)
        end
    end
    Zeigen()

    halter.wahl = wahl
    halter.kasten = echt and kasten or nil
    halter.vorschau = vorschau
    halter.Auffrischen = Auffrischer(halter, Zeigen)
    F.Info(halter, beschriftung, marke)
    return halter
end

-------------------------------------------------
-- F.Zeilen: ein Textblock mit FESTER Zeilenzahl
--
-- Für Berichte. Eine Seite hat 440 nutzbare Einheiten, und ein Block,
-- der mit seinem Inhalt wächst, schiebt alles unter sich aus der
-- Seite hinaus -- darum feste Zahl, feste Höhe. Ist mehr da, sagt die
-- letzte Zeile wie viel fehlt und über welchen /sana-Befehl der ganze
-- Bericht zu haben ist.
--
-- holen() liefert eine lückenlose Liste von Zeichenketten; befehl ist
-- der Unterbefehl ohne Schrägstrich ("auren").
--
-- SetWordWrap(false) ist das Entscheidende: der Block hat feste Höhe,
-- ein Umbruch würde in die nächste Zeile hineinschreiben und zwei
-- Berichtszeilen übereinander legen. Lieber rechts abgeschnitten --
-- ganz steht der Bericht im Chat.
-------------------------------------------------
local ZEILE_HOEHE = 13          -- GameFontHighlightSmall mit etwas Luft

function F.Zeilen(eltern, anzahl, holen, befehl)
    anzahl = (type(anzahl) == "number" and anzahl > 0) and math.floor(anzahl) or 8
    local hoehe = anzahl * ZEILE_HOEHE

    local halter = Ohne("Frame", eltern)
    Einhaengen(eltern, halter, hoehe)

    local texte = {}
    for i = 1, anzahl do
        local t = Text(halter, "GameFontHighlightSmall")
        t:SetPoint("TOPLEFT", halter, "TOPLEFT", 0, -(i - 1) * ZEILE_HOEHE)
        t:SetJustifyH("LEFT")
        W.Gelingt(t.SetWordWrap, t, false)
        texte[i] = t
    end

    local function Stellen()
        local zeilen = nil
        if type(holen) == "function" then zeilen = W.Ruf(holen) end
        if type(zeilen) ~= "table" then
            zeilen = {"|cffff4040Bericht nicht zu haben.|r"}
        end

        local da = #zeilen
        local mehr = da > anzahl
        local zeigen = mehr and (anzahl - 1) or da

        for i = 1, anzahl do
            local t = texte[i]
            if i <= zeigen then
                -- Durchgereicht über W.Gelingt: eine Zeile, die doch
                -- einen Geheimwert trägt, darf den Block nicht
                -- leerräumen.
                if not W.Gelingt(t.SetText, t, zeilen[i]) then
                    W.Gelingt(t.SetText, t, "?")
                end
            elseif mehr and i == anzahl then
                t:SetText("|cffffd100... " .. (da - zeigen)
                    .. " weitere Zeilen -- ganz in |r|cff66ccff/"
                    .. S.BEFEHL .. " " .. (befehl or "") .. "|r")
            else
                t:SetText("")
            end
        end
    end
    Stellen()

    -- Jede Zeile nimmt die volle Breite; die Höhe ist die Zeilenzahl
    -- und bleibt, wie sie ist.
    Bemessung(halter, eltern, nil, function(b)
        P.Groesse(halter, b, hoehe)
        for i = 1, anzahl do texte[i]:SetWidth(b) end
    end)

    -- Kein Riegel: hier schreibt nichts zurück, es kann also keine
    -- Rückkopplung geben.
    halter.texte = texte
    halter.Auffrischen = function() return W.Gelingt(Stellen) end
    Anmelden(eltern, halter)
    return halter
end

-------------------------------------------------
-- F.Rollenfolge: drei Rollensymbole, per Linksziehen umzuordnen
--
-- DIE BEDIENUNG IST DIE DES EIGENEN VORGÄNGERS: ein Haken
-- daneben schaltet die Sortierung, und die Reihenfolge wird durch
-- LINKSZIEHEN der drei Symbole gestellt -- keine Auswahlliste mit
-- sechs Zeilen "Tank, Heiler, Schaden" / "Tank, Schaden, Heiler" ...
-- Uebernommen ist die TECHNIK (Haken + Rollenliste + Linksziehen),
-- keine Zeile Code: die Werte, die hier geschrieben werden, sind
-- Sanas (G.FolgeStellen heilt sie), und das Ziehen rechnet diese
-- Datei selbst.
--
-- GEZOGEN WIRD SELBST, NICHT MIT StartMoving. Dieses Fenster ist
-- ungeschützt, StartMoving wäre also erlaubt -- aber es ist
-- IsProtectedFunction, der Schutz erbt sich rekursiv über
-- Verankerung UND Elternschaft, und Oberflaeche/Designer.lua hat das
-- Rechnen längst erprobt: GetCursorPosition() geteilt durch
-- GetEffectiveScale(). Dasselbe Muster hier umgeht die Frage ganz.
--
-- EIN GREIFRAHMEN FUER ALLE DREI SYMBOLE, nicht drei. Welches Symbol
-- angefasst wurde, sagt die Zeigerstelle -- die Rechnung dafür
-- braucht es beim Ablegen ohnehin, und so gibt es sie nur einmal.
-- Dazu kommt, dass der Streifen damit EIN bedienbares Teil ist: er
-- liegt unter halter.knopf, und F.Sperren greift ohne eine neue
-- Zeile in BEDIENTEILE.
--
-- DIE SYMBOLE SIND TEXTUREN, KEINE KNOEPFE. Eine Textur fängt keine
-- Maus -- genau der Grund, aus dem es den Greifrahmen gibt (derselbe
-- Gedanke wie beim Griff in Kern/Verschieben.lua und bei den Griffen
-- im Designer).
--
-- KEINE BLIZZARD-VORLAGE, also auch kein Rückfall für KARG=1: ein
-- Button und drei Texturen gibt es auf jedem Client. Was fehlen KANN,
-- sind die Atlanten -- dafür gibt es den Buchstabenrueckfall unten.
--
-- DIE DREI ROLLEN STEHEN FEST. Hier ist nichts geheim: die Folge
-- kommt aus SanaDB, nicht aus der Spiel-API, und sie als
-- Tabellenschlüssel zu benutzen ist darum unbedenklich. Die ROLLE
-- EINES CHARAKTERS wird hier nirgends gelesen.
-------------------------------------------------
-- Deutsche Beschriftung je Rolle. Die SCHLUESSEL bleiben, wie sie in
-- der Datenbank stehen -- uebersetzt wird nur, was der Nutzer liest.
-- Dasselbe Muster wie F.RAHMEN_NAME.
-- AUS DEM CLIENT seit 0.82.0 (W.Clienttext), mit dem bisherigen Wort
-- als Ersatz. DAMAGER ist im Forever-Client "Schaden" (gemessen).
F.ROLLE_NAME = {
    TANK    = W.Clienttext("TANK", "Tank"),
    HEALER  = W.Clienttext("HEALER", "Heiler"),
    DAMAGER = W.Clienttext("DAMAGER", "Schaden"),
}

-- Der Rückfall, wenn es die Atlanten auf diesem Client nicht gibt:
-- ein Buchstabe auf einer farbigen Fläche. Ein leeres Viereck wäre
-- nicht zu unterscheiden, und drei nicht zu unterscheidende Symbole
-- sind nicht umzuordnen.
F.ROLLE_MARKE = {
    TANK    = {"T", 0.35, 0.50, 0.85},
    HEALER  = {"H", 0.30, 0.70, 0.35},
    DAMAGER = {"S", 0.80, 0.30, 0.30},
}

-- Die Atlanten sind Blizzards eigene: MicroLFGRoleIcons in
-- Blizzard_SharedXMLBase/TextureUtil.lua:185-191, herausgegeben von
-- GetMicroIconForRole (:193) -- in BEIDEN Quellbaeumen an denselben
-- Zeilen. Gefragt wird die FUNKTION und nicht eine
-- Abschrift der Tabelle -- sonst stehen die Namen zweimal im Baum.
-- GetMicroIconForRole WIRFT bei einer unbekannten Rolle (TextureUtil
-- .lua:194-197, ein error() mit "Unknown role"), darum W.Ruf.
local function RollenAtlas(rolle)
    local fn = _G and _G["GetMicroIconForRole"]
    if type(fn) ~= "function" then return nil end
    local name = W.Ruf(fn, rolle)
    if type(name) ~= "string" or name == "" then return nil end
    return name
end
F.RollenAtlas = RollenAtlas

local PLAETZE_BERICHT = 3   -- so viele Rollen, für F.StreifenBericht
local SYMBOL = 20           -- Kantenlaenge eines Rollensymbols
local SYMBOL_LUFT = 4       -- Luft zwischen zwei Symbolen
local SYMBOL_SCHRITT = SYMBOL + SYMBOL_LUFT
F.SYMBOL = SYMBOL
F.SYMBOL_SCHRITT = SYMBOL_SCHRITT

-- lesen() liefert die Folge (eine Liste von Rollenschluesseln),
-- schreiben(liste) nimmt die neue entgegen.
function F.Rollenfolge(eltern, beschriftung, lesen, schreiben, breite)
    local halter = Ohne("Frame", eltern)
    Einhaengen(eltern, halter, ZEILE)
    Anmelden(eltern, halter)

    local Schreiben = Riegel(halter, schreiben)

    local function Jetzt()
        local t = (type(lesen) == "function") and lesen() or nil
        return type(t) == "table" and t or {}
    end

    -- Wie viele Symbole der Streifen trägt. Fest drei, und das ist
    -- die Zahl der Rollen -- nicht die Länge der gelesenen Liste:
    -- wäre die verdorben, wäre der Streifen auf einmal schmaler
    -- und das Ziehen rechnete mit einer anderen Schrittweite als das
    -- Legen. Die Folge ist geheilt, wenn sie hier ankommt (das tut
    -- G.Rollenfolge); dies ist der Riegel dagegen, dass es einmal
    -- nicht so ist.
    local PLAETZE = 3

    local streifen = Ohne("Button", halter)
    -- DER GREIFRAHMEN IST SO HOCH WIE DIE ZEILE, nicht so hoch wie
    -- ein Symbol.
    --
    -- Vorher war er SYMBOL (20) hoch bei einem Halter von ZEILE (24):
    -- zwei Einheiten oben und zwei unten waren sichtbare Fläche ohne
    -- Griff. Wer dort fasste, griff ins Leere -- und ein Zug, der gar
    -- nicht anfängt, sieht aus wie einer, der nicht geht.
    --
    -- EHRLICH DAZU: dass GENAU DAS der gemeldete Fehler war, ist
    -- nicht belegt. Belegt ist nur, dass GetMouseFoci unter dem
    -- Zeiger nicht diesen Streifen lieferte. Zwei Einheiten Rand an
    -- einem Greifrahmen sind aber für sich ein Fehler, ganz gleich,
    -- was die Meldung ausgelöst hat.
    --
    -- DIE BREITE BLEIBT, WIE SIE IST, und das ist Absicht: jede
    -- Rechnung hier (PlatzUnter, Mitführen, ZugStart) misst gegen
    -- streifen:GetLeft(). Ein Rand nach links veraenderte die
    -- Nullstelle, und die drei Stellen müssten ihn alle mitfuehren.
    -- Waagerecht ist der Streifen ohnehin durchgehend -- die Lücken
    -- zwischen den Symbolen liegen AUF ihm.
    P.Groesse(streifen, PLAETZE * SYMBOL_SCHRITT - SYMBOL_LUFT, ZEILE)
    P.Punkt(streifen, "LEFT", halter, "LEFT", 0, 0)

    streifen:RegisterForDrag("LeftButton")

    local marke = Text(halter, "GameFontNormal")
    marke:SetPoint("LEFT", halter, "LEFT",
        PLAETZE * SYMBOL_SCHRITT + 4, 0)
    marke:SetJustifyH("LEFT")
    marke:SetText(beschriftung or "")

    -- Je Platz EINE Textur und EIN Buchstabe. Sie wandern nicht, sie
    -- werden nur neu belegt -- so ist die Zahl der Regionen fest, und
    -- WoW kann Texturen nicht löschen.
    local symbole = {}
    for i = 1, PLAETZE do
        local s = {}
        s.tex = streifen:CreateTexture(nil, "ARTWORK")
        P.Groesse(s.tex, SYMBOL, SYMBOL)
        s.schrift = Text(streifen, "GameFontNormalSmall")
        symbole[i] = s
    end

    -- Welchen Platz hat dieses Symbol gerade?
    local function PlatzLegen(i, platz)
        local s = symbole[i]
        local x = (platz - 1) * SYMBOL_SCHRITT
        s.tex:ClearAllPoints()
        P.Punkt(s.tex, "LEFT", streifen, "LEFT", x, 0)
        s.schrift:ClearAllPoints()
        s.schrift:SetPoint("CENTER", streifen, "LEFT", x + SYMBOL / 2, 0)
    end

    local function Stellen()
        local folge = Jetzt()
        for i = 1, PLAETZE do
            local s = symbole[i]
            local rolle = folge[i]
            PlatzLegen(i, i)
            local atlas = (type(rolle) == "string") and RollenAtlas(rolle) or nil
            local gelegt = atlas and AtlasLegen(s.tex, atlas, false) or false
            if gelegt then
                -- Der Atlas bringt seine eigene Farbe mit; eine
                -- Scheitelfarbe von vorhin würde sie färben.
                W.Gelingt(s.tex.SetVertexColor, s.tex, 1, 1, 1, 1)
                W.Gelingt(s.schrift.SetText, s.schrift, "")
            else
                local m = F.ROLLE_MARKE[rolle]
                if m then
                    W.Gelingt(s.tex.SetColorTexture, s.tex, m[2], m[3], m[4], 1)
                    W.Gelingt(s.schrift.SetText, s.schrift, m[1])
                else
                    W.Gelingt(s.tex.SetColorTexture, s.tex, 0.3, 0.3, 0.3, 1)
                    W.Gelingt(s.schrift.SetText, s.schrift, "?")
                end
            end
            s.rolle = rolle
        end
    end

    -------------------------------------------------
    -- Ziehen
    --
    -- Die Rechnung ist die des Designers: GetCursorPosition liefert
    -- Bildschirmpunkte, GetLeft die eigenen Maße des Rahmens -- wer
    -- beides mischt, muss durch die wirksame Skalierung teilen. Der
    -- Streifen und die Symbole hängen in derselben Kette und haben
    -- darum dieselbe; eine genügt.
    -------------------------------------------------
    local function MausX()
        local x = GetCursorPosition()
        local s = streifen:GetEffectiveScale()
        if type(s) ~= "number" or s == 0 then s = 1 end
        if type(x) ~= "number" then x = 0 end
        return x / s
    end

    -- Welcher Platz liegt unter dieser Stelle? Gerechnet wird aus
    -- GetLeft und der Schrittweite, geklemmt auf 1..PLAETZE: ein Zug,
    -- der weit aus dem Streifen herausfuehrt, legt am Rand ab und tut
    -- nicht still nichts.
    local function PlatzUnter(x)
        local links = streifen:GetLeft()
        if type(links) ~= "number" then return nil end
        local nr = math.floor((x - links) / SYMBOL_SCHRITT) + 1
        if nr < 1 then nr = 1 end
        if nr > PLAETZE then nr = PLAETZE end
        return nr
    end

    local zug = nil

    local function Mitfuehren()
        if not zug then return end
        local links = streifen:GetLeft()
        if type(links) ~= "number" then return end
        local s = symbole[zug.platz]
        local x = MausX() + zug.dx - links
        -- Im Streifen bleiben: ein Symbol, das über die halbe Seite
        -- wandert, sieht nach einem Fehler aus.
        if x < 0 then x = 0 end
        local max = (PLAETZE - 1) * SYMBOL_SCHRITT
        if x > max then x = max end
        s.tex:ClearAllPoints()
        P.Punkt(s.tex, "LEFT", streifen, "LEFT", x, 0)
        s.schrift:ClearAllPoints()
        s.schrift:SetPoint("CENTER", streifen, "LEFT", x + SYMBOL / 2, 0)
    end

    local function ZugStart()
        if halter._gesperrt then return end
        local x = MausX()
        local platz = PlatzUnter(x)
        if not platz then return end
        local links = streifen:GetLeft() or 0
        zug = {
            platz = platz,
            -- Der Abstand vom Zeiger zur linken Kante des Symbols.
            -- Ohne ihn springt das Symbol beim Anfassen mit seiner
            -- Kante unter den Zeiger.
            dx = links + (platz - 1) * SYMBOL_SCHRITT - x,
        }
        streifen:SetScript("OnUpdate", Mitfuehren)
    end

    local function ZugEnde()
        streifen:SetScript("OnUpdate", nil)
        local z = zug
        zug = nil
        -- Komme was wolle neu stellen: hat der Zug nichts geändert
        -- oder hat das Schreiben abgewiesen, springt das Symbol damit
        -- auf seinen Platz zurück.
        if not z then return W.Gelingt(Stellen) end

        -- Gemessen wird die MITTE des gezogenen Symbols, nicht der
        -- Zeiger: wer ein Symbol halb über seinen Nachbarn zieht, hat
        -- den Nachbarn gemeint, auch wenn der Zeiger noch links davon
        -- steht.
        local ziel = PlatzUnter(MausX() + z.dx + SYMBOL / 2)
        if ziel and ziel ~= z.platz then
            local folge = Jetzt()
            local neu = {}
            for i = 1, PLAETZE do neu[i] = folge[i] end
            local nahm = table.remove(neu, z.platz)
            if nahm ~= nil then
                table.insert(neu, ziel, nahm)
                Schreiben(neu)
            end
        end
        return W.Gelingt(Stellen)
    end

    streifen:SetScript("OnDragStart", ZugStart)
    streifen:SetScript("OnDragStop", ZugEnde)

    -------------------------------------------------
    -- Das Hinweisfenster
    --
    -- Der Hinweis gehört HIERHER und nicht in einen F.Hinweis auf der
    -- Seite: F.Hinweis MISST seine Höhe (GetStringHeight), die Seite
    -- "Gruppe" stand vor dieser Runde bei 388 von 440 nutzbaren
    -- Einheiten, und zwei Zeilen Prosa kosten mehr als der ganze
    -- Baustein. GameTooltip kann fehlen (Blizzard_GameTooltip ist ein
    -- eigenes Addon) -- dann bleibt das Ziehen, nur ohne Hinweis.
    -------------------------------------------------
    streifen:SetScript("OnEnter", function(selbst)
        local t = _G and _G["GameTooltip"]
        if type(t) ~= "table" then return end
        if not W.Gelingt(t.SetOwner, t, selbst, "ANCHOR_RIGHT") then return end
        W.Gelingt(t.ClearLines, t)
        W.Gelingt(t.SetText, t, beschriftung or "Reihenfolge", 1, 1, 1)
        local folge = Jetzt()
        local namen = {}
        for i = 1, PLAETZE do
            local r = folge[i]
            namen[i] = (type(r) == "string" and F.ROLLE_NAME[r]) or "?"
        end
        W.Gelingt(t.AddLine, t, table.concat(namen, " - "), 0.8, 0.8, 0.8)
        W.Gelingt(t.AddLine, t, Lz("Linksziehen: Reihenfolge ändern"), 1, 1, 1)
        W.Gelingt(t.Show, t)
    end)
    streifen:SetScript("OnLeave", function()
        local t = _G and _G["GameTooltip"]
        if type(t) == "table" then W.Gelingt(t.Hide, t) end
    end)

    Stellen()

    -- NUR DIE MARKE WANDERT. Der Greifstreifen bleibt fest -- warum,
    -- steht oben bei seiner Größe: jede Zugrechnung misst gegen
    -- streifen:GetLeft().
    Bemessung(halter, eltern, breite, function(b)
        P.Groesse(halter, b, ZEILE)
        marke:SetWidth(math.max(40, b - PLAETZE * SYMBOL_SCHRITT - 8))
    end)

    halter.knopf = streifen
    halter.streifen = streifen
    halter.symbole = symbole
    halter.text = marke
    halter.Auffrischen = Auffrischer(halter, Stellen)
    -- Nur für die Prüfung: ohne sie wäre von außen nicht zu
    -- messen, dass ein Zug wirklich die neue Folge schreibt.
    halter.ZugStart = ZugStart
    halter.ZugEnde = ZugEnde
    return halter
end

-------------------------------------------------
-- F.StreifenBericht: was mit dem Rollenstreifen los ist
--
-- GEBAUT, WEIL EINE MESSUNG GEFEHLT HAT. Gemeldet war "die Knöpfe
-- zur Gruppenreihenfolge lassen sich nicht mehr verschieben", und von
-- hier aus war die Ursache nicht zu finden: rollen_dry prüft das
-- Ziehen und ist grün, die Geometrie stimmt, gesperrt ist nichts.
-- Was fehlte, war die Antwort auf "nimmt der Streifen im SPIEL
-- überhaupt die Maus an" -- und die ist in einer Attrappe nicht zu
-- haben, weil die Attrappe den Vorgabewert der Engine nachspielt.
--
-- Drei Schnipsel zum Abtippen später steht sie jetzt hier. Eine
-- Diagnose, die man einmal braucht, braucht man wieder.
-------------------------------------------------
function F.StreifenBericht()
    local z = {}
    -- Seit 0.119.0 ist "Gruppe" eine Lasche der Seite "Allgemein";
    -- gemessen wird ihr Fach.
    local ganze = F.seiten and F.seiten["allgemein"]
    if type(ganze) ~= "table" then
        z[#z + 1] = "Die Seite \"Allgemein\" gibt es nicht."
        return z
    end
    local seite = {gebaut = ganze.gebaut,
        inhalt = F.LascheInhalt("allgemein", "gruppe")}
    if not seite.gebaut or type(seite.inhalt) ~= "table" then
        z[#z + 1] = "Die Seite \"Gruppe\" ist noch nicht gebaut --"
            .. " einmal öffnen, dann noch einmal fragen."
        return z
    end

    -- Dieselbe Suche wie in Pruefung/rollen_dry.lua: über die
    -- Bausteine und ihre Fächer, nicht über einen gemerkten Zeiger.
    -- Ein zweiter Zeiger wäre die zweite Wahrheit (Regel 11).
    local function Suchen(eltern)
        for _, b in ipairs(eltern._sanaBausteine or {}) do
            if b.streifen and type(b.symbole) == "table" then return b end
            for _, fach in ipairs(b._sanaFaecher or {}) do
                local t = Suchen(fach)
                if t then return t end
            end
        end
        return nil
    end
    local halter = Suchen(seite.inhalt)
    if not halter then
        z[#z + 1] = "|cffff4040Kein Rollenstreifen auf der Seite.|r"
        return z
    end

    local st = halter.streifen
    local function Ja(w) return w and "ja" or "|cffff4040nein|r" end
    z[#z + 1] = "Art: " .. tostring(W.Ruf(st.GetObjectType, st))
    z[#z + 1] = "nimmt die Maus an: "
        .. Ja(W.Ruf(st.IsMouseEnabled, st))
        .. "  -- ist das nein, kommt kein Zug zustande"
    z[#z + 1] = "sichtbar: " .. Ja(W.Ruf(st.IsShown, st))
    z[#z + 1] = "Maße: " .. tostring(W.Ruf(st.GetWidth, st))
        .. " x " .. tostring(W.Ruf(st.GetHeight, st))
        .. "  (soll: " .. tostring(PLAETZE_BERICHT * SYMBOL_SCHRITT
            - SYMBOL_LUFT) .. " x " .. tostring(ZEILE) .. ")"
    z[#z + 1] = "linke Kante: " .. tostring(W.Ruf(st.GetLeft, st))
        .. "  -- jede Zugrechnung misst dagegen"
    z[#z + 1] = "Rahmenebene: " .. tostring(W.Ruf(st.GetFrameLevel, st))
        .. ", Fenster: " .. tostring(F.rahmen
            and W.Ruf(F.rahmen.GetFrameLevel, F.rahmen) or "--")
    z[#z + 1] = "Linksziehen angemeldet: "
        .. Ja(type(W.Ruf(st.GetScript, st, "OnDragStart")) == "function")
    z[#z + 1] = "gesperrt: " .. tostring(halter._gesperrt)
    z[#z + 1] = "Symbole: " .. tostring(#halter.symbole)
    return z
end

-------------------------------------------------
-- Welcher Rahmen gerade gestellt wird
--
-- Seit 0.8.0 liegen "aussehen" und "aggro" JE RAHMEN in SanaDB
-- (Kern/Speicher.lua) -- "auren" bis 0.19.0 auch und "ressourcen" bis
-- 0.52.1, beide sind heute Indikatoren in der Vorlage. Mehrere
-- Seiten stellen solche Abschnitte, und sie teilen sich EINE Wahl:
-- wer auf der Seite "Aussehen" den Fokusrahmen eingestellt hat, will
-- auf "Aggro" nicht wieder umschalten.
--
-- Die Wahl ist Zustand der Oberfläche, KEINE Einstellung. Sie gehört
-- darum nicht in SanaDB -- ein gespeicherter Oberflächenzustand ist ein
-- Schlüssel, den jede spätere Wanderung mitschleppen muss, und beim
-- nächsten Anmelden stünde die Seite auf einem Rahmen, an den sich
-- niemand erinnert.
--
-- Sie steht HIER und nicht in Oberflaeche/Modulseiten.lua, weil
-- Fenster.lua zuerst lädt: so kann jede Seite sie beim Bauen holen,
-- gleich aus welcher Datei sie kommt.
-------------------------------------------------
local rahmenJetzt = nil

-- Deutsche Beschriftung je Rahmen. Die SCHLÜSSEL bleiben, wie sie in
-- der Datenbank stehen -- übersetzt wird nur, was der Nutzer liest.
-- Griffname (Kern/Verschieben) -> Anzeigename; gefüllt gleich unter
-- der Tabelle (0.125.0).
F.SKALA_NAME = {}

-- DER REGLER "Eigene Skala" (0.125.0), derselbe auf jeder Seite eines
-- Unitframes: Seite "Unitframes" je Einzelrahmen, Laschen Gruppe, Tanks
-- und Begleiter. Auf der Seite "Bearbeitungsmodus" war für acht Regler
-- kein Platz (die Seite scrollt nicht, gemessen: 600 von 440) -- und
-- beim Unitframe selbst sucht man seine Größe auch eher.
function F.EigeneSkala(fach, name)
    local Sk = S.kern.skala
    if type(Sk) ~= "table" or type(Sk.EigenStellen) ~= "function" then return nil end
    return F.Regler(fach, "Eigene Skalierung", Sk.MIN, Sk.MAX, Sk.SCHRITT,
        function() return Sk.Eigen(name) end,
        function(wert) Sk.EigenStellen(name, wert) end)
end
F.RAHMEN_NAME = {
    spieler   = "Spieler",
    -- Ziel, Fokus und Begleiter aus dem Client (0.82.0); die uebrigen
    -- hat er nicht als einzelnes Wort.
    ziel      = W.Clienttext("TARGET", "Ziel"),
    zielziel  = "Ziel des Ziels",
    fokus     = W.Clienttext("FOCUS", "Fokus"),
    begleiter = W.Clienttext("PET", "Begleiter"),
    gruppe    = "Gruppe",
    -- Kurz genug für die Auswahl oben auf jeder Seite (175 breit)
    -- und für die Vorlagenliste im Designer. "Ziel eines
    -- Gruppenmitglieds" wäre richtig und zu lang.
    gruppenziel = "Ziel des Mitglieds",
    gruppenbegleiter = "Gruppenbegleiter",
    gruppentanks = "Tanks",
    boss = "Bosse",
}
for griff, schluessel in pairs({Spieler = "spieler", Ziel = "ziel",
    ZielDesZiels = "zielziel", Fokus = "fokus", Begleiter = "begleiter",
    Tanks = "gruppentanks", Gruppenbegleiter = "gruppenbegleiter",
    Bosse = "boss"}) do
    F.SKALA_NAME[griff] = F.RAHMEN_NAME[schluessel]
end
F.SKALA_NAME["Gruppe"] = F.RAHMEN_NAME["gruppe"]

-- Deutsche Beschriftung je Seite, an der das Ziel eines Mitglieds
-- hängen kann. Die SCHLUESSEL bleiben, wie sie in der Datenbank
-- stehen (Z.SEITEN in Rahmen/Gruppenziel.lua) -- uebersetzt wird nur,
-- was der Nutzer liest. Dieselbe Trennung wie bei F.RAHMEN_NAME.
local SEITE_NAME = {
    rechts = "rechts daneben",
    links  = "links daneben",
    oben   = "darueber",
    unten  = "darunter",
}
F.SEITE_NAME = SEITE_NAME

-- Die Liste kommt aus Kern/Speicher.lua und nicht aus einer Abschrift:
-- dort stehen die Rahmen, für die die Datenbank Abschnitte hat. Eine
-- zweite Liste hier wäre die nächste, die beim Hinzufügen eines
-- Rahmens vergessen wird.
local function RahmenListe()
    local Sp = S.kern.speicher
    local l = (type(Sp) == "table" and type(Sp.RAHMEN) == "table")
        and Sp.RAHMEN or nil
    if not l then return {"gruppe"} end
    return l
end
F.RahmenListe = RahmenListe

function F.Rahmen()
    local liste = RahmenListe()
    for i = 1, #liste do
        if liste[i] == rahmenJetzt then return rahmenJetzt end
    end
    -- Noch nichts gewählt, oder der gewählte Rahmen ist weggefallen:
    -- derselbe Rückfall, den Kern/Speicher nennt (der Gruppenrahmen),
    -- und sonst der erste der Liste. Nicht einfach rahmenJetzt
    -- zurückgeben -- ein Schlüssel, den es nicht mehr gibt, bekäme von
    -- Sp.Rahmenteil einen eigenen Abschnitt, den niemand mehr sieht.
    local Sp = S.kern.speicher
    local wunsch = type(Sp) == "table" and Sp.RAHMEN_VORGABE or nil
    rahmenJetzt = liste[1]
    for i = 1, #liste do
        if liste[i] == wunsch then rahmenJetzt = wunsch end
    end
    return rahmenJetzt
end

-- Die Auswahl oben auf jeder Seite, die einen Rahmenabschnitt stellt.
-- Der Wechsel stellt die OFFENE Seite neu; die anderen holen beim
-- Öffnen ohnehin frisch, weil Wählen am Ende F.Alles ruft. Ein
-- F.Alles über ALLE Seiten wäre falsch: es würde auch die
-- Berichtsblöcke der versteckten Seiten neu holen, und die fragen
-- C_Secrets.
-------------------------------------------------
-- DER ROTE RAND AM ECHTEN UNITFRAME (0.105.0 im Designer, 0.105.1
-- hier). Gemeldet: "bei Klickzauber auch den roten Rahmen."
--
-- Wer eine Seite offen hat, auf der EIN Unitframe gewählt ist, soll am
-- echten Unitframe sehen, welches. Das gilt für den Designer (er wählt
-- ein Template) und für jede Seite mit F.Rahmenauswahl -- Klickzauber,
-- Vererbung, Reichweite.
--
--   * QUELLEN STATT EINES SCHALTERS: jede Seite meldet unter ihrem
--     eigenen Schlüssel, welche Art sie meint, oder nil. Beim
--     Seitenwechsel kommt das Zeigen der neuen Seite nicht zwingend
--     nach dem Verstecken der alten; mit einem einzigen Schalter
--     löschte die alte Seite den Rand der neuen.
--   * VIER TEXTUREN auf knopf.ueber, knapp AUSSERHALB des Knopfes: sie
--     verdecken nichts, und Texturen auf einem ungeschützten Kind sind
--     auch im Kampf zu zeigen und zu verstecken.
--   * Ein Knopf, der gerade nicht zu sehen ist (kein Ziel), zeigt auch
--     keinen Rand -- er hängt an ihm.
-------------------------------------------------
F.Rand = {DICKE = 2, FARBE = {1, 0.12, 0.12, 1}, quellen = {}}

function F.Rand.Bauen(knopf)
    local eltern = knopf.ueber or knopf
    if type(eltern) ~= "table" or type(eltern.CreateTexture) ~= "function" then
        return nil
    end
    local d, f = F.Rand.DICKE, F.Rand.FARBE
    local t = {}
    for i = 1, 4 do
        local x = eltern:CreateTexture(nil, "OVERLAY", nil, 7)
        x:SetColorTexture(f[1], f[2], f[3], f[4])
        x:Hide()
        t[i] = x
    end
    -- oben, unten: über die volle Breite samt Ecken; links, rechts dazwischen.
    t[1]:SetPoint("BOTTOMLEFT", knopf, "TOPLEFT", -d, 0)
    t[1]:SetPoint("BOTTOMRIGHT", knopf, "TOPRIGHT", d, 0)
    t[1]:SetHeight(d)
    t[2]:SetPoint("TOPLEFT", knopf, "BOTTOMLEFT", -d, 0)
    t[2]:SetPoint("TOPRIGHT", knopf, "BOTTOMRIGHT", d, 0)
    t[2]:SetHeight(d)
    t[3]:SetPoint("TOPRIGHT", knopf, "TOPLEFT", 0, 0)
    t[3]:SetPoint("BOTTOMRIGHT", knopf, "BOTTOMLEFT", 0, 0)
    t[3]:SetWidth(d)
    t[4]:SetPoint("TOPLEFT", knopf, "TOPRIGHT", 0, 0)
    t[4]:SetPoint("BOTTOMLEFT", knopf, "BOTTOMRIGHT", 0, 0)
    t[4]:SetWidth(d)
    knopf._sanaDesignerRand = t
    return t
end

-- quelle meldet: ich meine diese Art (oder nil: keine mehr). Ohne
-- Quelle wird nur neu gestellt. Zurück: wie viele Knöpfe ihn tragen.
function F.Rand.Zeigen(quelle, art)
    if quelle ~= nil then
        F.Rand.quellen[quelle] = (type(art) == "string") and art or nil
    end
    local gemeint = {}
    for _, a in pairs(F.Rand.quellen) do gemeint[a] = true end
    local K = S.rahmen and S.rahmen.knopf
    if type(K) ~= "table" or type(K.alle) ~= "table" then return 0 end
    local zahl = 0
    for knopf in pairs(K.alle) do
        local an = gemeint[knopf.rahmen] == true
        local t = knopf._sanaDesignerRand
        if an and not t then t = F.Rand.Bauen(knopf) end
        if t then
            for i = 1, 4 do
                if an then t[i]:Show() else t[i]:Hide() end
            end
            if an then zahl = zahl + 1 end
        end
    end
    F.Rand.zahl = zahl
    return zahl
end

-- Der Wächter einer Seite mit Unitframe-Auswahl: ein Kind des
-- Seiteninhalts. Es wird mit der Seite gezeigt und versteckt
-- (Seitenwechsel, Fenster zu) -- sein OnShow und OnHide sind das
-- Signal. Gebaut wird eine Seite beim ersten Öffnen, also ist sie
-- dabei zu sehen.
function F.Rand.Waechter(inhalt)
    local w = Ohne("Frame", inhalt)
    w:SetSize(1, 1)
    w:SetPoint("TOPLEFT", inhalt, "TOPLEFT", 0, 0)
    w._sanaRandOffen = true
    w:SetScript("OnShow", function(self)
        self._sanaRandOffen = true
        F.Rand.Zeigen(self, F.Rahmen())
    end)
    w:SetScript("OnHide", function(self)
        self._sanaRandOffen = false
        F.Rand.Zeigen(self, nil)
    end)
    inhalt._sanaRandWaechter = w
    F.Rand.Zeigen(w, F.Rahmen())
    return w
end

-------------------------------------------------
-- DIE PROFILE DER GRUPPENGROESSEN IN DER AUSWAHL (0.113.1)
--
-- Gewünscht: "die Profile für die Schlachtzüge sollen ganz normal in
-- der Liste auftauchen, wo auch die anderen Frames im Designer
-- ausgewählt werden". Unter "Gruppe" stehen darum "Gruppe (bis 10)",
-- "(bis 25)", "(bis 40)" -- je eines für jedes eingeschaltete Profil.
--
-- ES BLEIBT DER RAHMEN "gruppe". Der Wert der Liste ist "gruppe@25";
-- gewählt wird damit der Rahmen "gruppe" UND die Stufe, die
-- Rahmen/Gruppe.lua dann bearbeiten lässt (G.BearbeitenStellen). Der
-- einfache Eintrag "Gruppe" ist die Grundeinstellung bis 5.
--
-- NUR SOLANGE EINE SEITE MIT WAECHTER OFFEN IST: er nimmt die Stufe
-- beim Schliessen weg, und die Gruppe richtet sich wieder nach ihrer
-- Grösse. Alles an F, keine neuen Lokalen: die Datei hat davon genug.
-------------------------------------------------
function F.RahmenStufen()
    local G = S.rahmen and S.rahmen.gruppe
    local t = {}
    if type(G) == "table" and type(G.StufeEigen) == "function" then
        for _, n in ipairs({10, 25, 40}) do
            if G.StufeEigen(n) then t[#t + 1] = n end
        end
    end
    return t
end

-- Die Stufe, die zur jetzigen Wahl gehört -- oder nil (kein Eingriff).
function F.RahmenStufe()
    if rahmenJetzt ~= "gruppe" then return nil end
    local eigene = F.RahmenStufen()
    if #eigene == 0 then return nil end
    for _, n in ipairs(eigene) do
        if n == F.stufeJetzt then return n end
    end
    return 5
end

function F.RahmenStufeAnwenden(offen)
    local G = S.rahmen and S.rahmen.gruppe
    if type(G) ~= "table" or type(G.BearbeitenStellen) ~= "function" then
        return false
    end
    return G.BearbeitenStellen(offen and F.RahmenStufe() or nil)
end

-- Ein Wächter für die Stufe: setzt sie, solange sein Inhalt zu sehen
-- ist. Die Seite "Gruppe" hat keine Rahmenauswahl, stellt aber das
-- Raster des Profils -- sie bekommt ihn allein.
function F.StufenWaechter(inhalt)
    local w = Ohne("Frame", inhalt)
    w:SetSize(1, 1)
    w:SetPoint("TOPLEFT", inhalt, "TOPLEFT", 0, 0)
    w:SetScript("OnShow", function() F.RahmenStufeAnwenden(true) end)
    w:SetScript("OnHide", function() F.RahmenStufeAnwenden(false) end)
    inhalt._sanaStufenWaechter = w
    F.RahmenStufeAnwenden(true)
    return w
end

-- Der Designer hat seine eigene Liste ("Template") und reicht seine
-- Wahl herein (0.113.2): die Seite "Gruppe" stellt das Raster des
-- Profils, das DORT zuletzt gewählt war. Nur die Stufe -- welcher
-- Rahmen auf den Seiten gewählt ist, bleibt deren Sache, ausser es
-- ist die Gruppe selbst.
function F.RahmenMerken(rahmen, stufe)
    if rahmen ~= "gruppe" then return false end
    rahmenJetzt = "gruppe"
    F.stufeJetzt = stufe
    return true
end

function F.RahmenEintraege()
    local liste, e = RahmenListe(), {}
    local function T(t)
        local L = S.kern.sprache
        if type(L) == "table" and type(L.T) == "function" then return L.T(t) end
        return t
    end
    local eigene = F.RahmenStufen()
    for i = 1, #liste do
        e[#e + 1] = {wert = liste[i],
                     text = F.RAHMEN_NAME[liste[i]] or liste[i]}
        if liste[i] == "gruppe" then
            -- "Gruppe (bis 5)", sobald es andere Grössen gibt (0.113.3).
            if #eigene > 0 then
                e[#e].text = T(F.RAHMEN_NAME["gruppe"] or "Gruppe")
                    .. " (" .. T("bis") .. " 5)"
            end
            for _, n in ipairs(eigene) do
                e[#e + 1] = {wert = "gruppe@" .. n,
                    text = T(F.RAHMEN_NAME["gruppe"] or "Gruppe")
                        .. " (" .. T("bis") .. " " .. n .. ")"}
            end
        end
    end
    return e
end

function F.RahmenWert()
    local r = F.Rahmen()
    local n = F.RahmenStufe()
    if r == "gruppe" and n and n > 5 then return "gruppe@" .. n end
    return r
end

function F.Rahmenauswahl(inhalt)
    F.Rand.Waechter(inhalt)
    F.StufenWaechter(inhalt)
    -- NICHT SPERREN: auf einer geerbten Seite muss der Rahmen
    -- weiterhin zu wechseln sein, sonst ist die Seite eine Falle.
    -- Die Wahl ist Zustand der Oberfläche und keine Einstellung --
    -- sie ändert nichts, was geerbt werden könnte.
    return F.KeineSperre(F.Liste(inhalt, "Unitframe",
        F.RahmenEintraege,
        F.RahmenWert,
        function(wert)
            if type(wert) ~= "string" then return end
            local stufe = tonumber(wert:match("^gruppe@(%d+)$"))
            if stufe then wert = "gruppe" end
            if wert == rahmenJetzt and stufe == F.stufeJetzt then return end
            local liste = RahmenListe()
            local gilt = false
            for i = 1, #liste do if liste[i] == wert then gilt = true end end
            if not gilt then return end
            rahmenJetzt = wert
            F.stufeJetzt = stufe
            F.RahmenStufeAnwenden(true)
            -- Der rote Rand wandert mit der Auswahl -- für jede Seite,
            -- die gerade offen ist (die Wahl gilt für alle gemeinsam).
            for quelle in pairs(F.Rand.quellen) do
                if type(quelle) == "table" and quelle._sanaRandOffen then
                    F.Rand.quellen[quelle] = wert
                end
            end
            F.Rand.Zeigen()
            local offen = F.Jetzt()
            local seite = offen and seiten[offen] or nil
            if seite and seite.gebaut and seite.inhalt then
                F.Alles(seite.inhalt)
            end
        end))
end

-------------------------------------------------
-- WAS EINE GEERBTE SEITE ZEIGT, SEIT 0.16.0
--
-- NUR DIE UEBERSCHRIFT, und das ist GEMESSEN und nicht Geschmack:
-- "Aussehen" steht bei 414 von 440 nutzbaren Einheiten und
-- "Klickzauber" bei 430 (Pruefung/voll_dry.lua). Eine eigene Zeile
-- kostet 28, ein F.Hinweis mindestens 24 -- das passt auf keiner von
-- beiden. Ein Zusatz an einer Überschrift, die es schon gibt, kostet
-- NICHTS.
--
-- Darum bekommt die Vererbung auch eine EIGENE SEITE: eine Auswahl
-- kostet 32, fünf Auswahlen 160 -- sie wären auf keiner
-- Rahmenseite unterzubringen, und jede Rahmenseite um eine Auswahl
-- zu erweitern hiesse, die Wahl mehrfach zu treffen. Eine volle Seite
-- ist ein Grund für eine neue Seite, nicht für einen Umbau.
-------------------------------------------------

-- Der Zusatz an der ERSTEN Überschrift einer Rahmenseite. Leer,
-- wenn nichts geerbt ist -- dann sieht die Seite aus wie immer.
function F.Erbzusatz(rahmen, was)
    local Sp2 = S.kern.speicher
    if type(Sp2) ~= "table" or type(Sp2.ErbtVon) ~= "function" then return "" end
    local von = Sp2.ErbtVon(rahmen, was)
    if von == nil then return "" end
    local quelle, grund = Sp2.Quelle(rahmen, was)
    -- Ein ABGEBROCHENE Kette gehört genannt, nicht verschwiegen: die
    -- Seite ist dann NICHT gesperrt und zeigt die eigenen Werte, und
    -- ohne diesen Satz suchte der Nutzer eine Einstellung, die
    -- scheinbar nicht wirkt. Ganz steht es in /sana vererbung.
    if grund then
        return "   |cffff4040(" .. tostring(grund) .. ")|r"
    end
    return "   |cffffd100(geerbt von "
        .. (F.RAHMEN_NAME[quelle] or tostring(quelle)) .. ")|r"
end

-- Erbt der GERADE GEWAEHLTE Rahmen diesen Bereich wirksam? Die Frage,
-- mit der jede Rahmenseite ihre Bausteine sperrt. Bei JEDEM Aufruf
-- neu gefragt, nie gemerkt -- dieselbe Begründung wie bei F.Rahmen().
function F.Erbgesperrt(was)
    return function()
        local Sp2 = S.kern.speicher
        if type(Sp2) ~= "table" or type(Sp2.Erbt) ~= "function" then
            return false
        end
        return Sp2.Erbt(F.Rahmen(), was) and true or false
    end
end

-------------------------------------------------
-- Seiten
-------------------------------------------------

-------------------------------------------------
-- LASCHEN EINER SEITE (0.34.0)
--
-- "der Menuepunkt Glanz und Schatten gehört als Kategorie in
-- Aussehen, ebenfalls ressourcen" -- die Seitenleiste war auf zwoelf
-- Zeilen gewachsen, und drei davon stellen dasselbe: wie ein Knopf
-- aussieht.
--
-- SIE MELDEN SICH AN, sie werden nicht aufgezaehlt. Bis 0.52.1
-- meldete Oberfläche/Modulseiten.lua seine Ressourcen-Lasche selbst
-- an, und Fenster.lua wusste nichts von ihr; die Profilseite geht
-- denselben Weg -- sonst hätten wir wieder eine
-- Reihenfolgeabhängigkeit zwischen zwei Dateien (Regel 5). Die
-- Reihenfolge in der Laschenleiste ist die Anmeldereihenfolge, und
-- die ist die Ladereihenfolge der TOC: verlaesslich und an einer
-- Stelle nachzulesen.
--
-- DIE GEWAEHLTE LASCHE IST EIN ZUSTAND, keine Einstellung -- wie die
-- Gruppenvorschau und der Verschiebegriff. Wer das Fenster öffnet,
-- sieht die erste.
-------------------------------------------------
local laschen = {}          -- seitenschluessel -> Liste
local lascheJetzt = {}      -- seitenschluessel -> gewaehlter Schlüssel
local laschenInhalt = {}    -- seitenschluessel -> Inhaltsrahmen

-- Vorwaertsdeklariert: F.Laschenseite ruft Zeigen, und Zeigen steht
-- weiter unten. Ohne diese Zeile zeigte der Name dort auf eine
-- GLOBALE gleichen Namens -- also auf nil, und das Umschalten taete
-- still nichts. Dieselbe Falle wie bei D.VorschauEbenen (0.28.0) und
-- D.ArtStellen (0.29.0); zweimal gereicht.
local Zeigen

local lascheVon = {}
function F.Lasche(seite, schluessel, text, aufbauen)
    if type(seite) ~= "string" or type(schluessel) ~= "string" then
        return nil
    end
    if type(aufbauen) ~= "function" then return nil end
    local liste = laschen[seite]
    if not liste then
        liste = {}
        laschen[seite] = liste
    end
    for _, e in ipairs(liste) do
        if e.schluessel == schluessel then return e end
    end
    local e = {schluessel = schluessel, text = text or schluessel,
        aufbauen = aufbauen}
    liste[#liste + 1] = e
    -- Zu welcher Seite die Lasche gehört -- für F.Oeffnen. Die ERSTE
    -- Anmeldung gilt, falls zwei Seiten denselben Laschennamen führen.
    if lascheVon[schluessel] == nil then lascheVon[schluessel] = seite end
    return e
end

function F.LascheVon(schluessel) return lascheVon[schluessel] end

-- Eine Seite ODER eine Lasche als {gebaut, inhalt} -- für alle, die
-- "den Teil mit diesem Namen" brauchen und nicht wissen müssen, ob er
-- gerade eine Seite oder eine Lasche ist (Trockenläufe, Berichte).
-- Seit 0.119.0 ist "gruppe" eine Lasche; wer F.seiten["gruppe"] las,
-- liest jetzt F.Teil("gruppe").
function F.Teil(schluessel)
    local s = F.seiten and F.seiten[schluessel]
    if s then return s end
    local seite = lascheVon[schluessel]
    local ganze = seite and F.seiten and F.seiten[seite]
    if not ganze then return nil end
    return {schluessel = schluessel, lasche = seite,
        gebaut = ganze.gebaut and F.LascheInhalt(seite, schluessel) ~= nil,
        inhalt = F.LascheInhalt(seite, schluessel)}
end

-- Ist dieser Teil gerade zu sehen -- als Seite, oder als gewählte
-- Lasche der offenen Seite?
function F.IstOffen(schluessel)
    if F.seiten and F.seiten[schluessel] then return F.Jetzt() == schluessel end
    local seite = lascheVon[schluessel]
    return seite ~= nil and F.Jetzt() == seite
        and F.LascheJetzt(seite) == schluessel
end

-- Eine Lasche von außen wählen -- für /sana und für die Prüfung.
function F.LascheWaehlen(seite, schluessel)
    local liste = laschen[seite] or {}
    for _, e in ipairs(liste) do
        if e.schluessel == schluessel then
            lascheJetzt[seite] = schluessel
            Zeigen(seite)
            F.VerlaufMerken()
            return true
        end
    end
    return false
end

function F.Laschenliste(seite)
    return laschen[seite] or {}
end

-- Der INHALTSRAHMEN einer Lasche, oder nil, solange die Seite nie
-- offen war. Das ist der Weg, auf dem Oberflaeche/Modulseiten.lua
-- seine Lasche auffrischt -- und der Weg, auf dem ein Trockenlauf an
-- deren Bausteine kommt, ohne die der anderen Laschen mitzuzaehlen.
function F.LascheInhalt(seite, schluessel)
    local inhalt = laschenInhalt[seite]
    local faecher = (type(inhalt) == "table") and inhalt._sanaLaschenFaecher
    local e = (type(faecher) == "table") and faecher[schluessel] or nil
    return (type(e) == "table") and e.inhalt or nil
end

function F.LascheJetzt(seite)
    local liste = laschen[seite] or {}
    local jetzt = lascheJetzt[seite]
    for _, e in ipairs(liste) do
        if e.schluessel == jetzt then return jetzt end
    end
    return liste[1] and liste[1].schluessel or nil
end

-- Nur das Fach der gewählten Lasche zeigen.
Zeigen = function(seite, inhalt)
    inhalt = inhalt or laschenInhalt[seite]
    if type(inhalt) ~= "table" then return false end
    laschenInhalt[seite] = inhalt
    local faecher = inhalt._sanaLaschenFaecher
    if type(faecher) ~= "table" then return false end
    local jetzt = F.LascheJetzt(seite)
    for schluessel, fach in pairs(faecher) do
        local halter = (type(fach) == "table") and fach.halter or nil
        if type(halter) == "table" then
            W.Gelingt(halter.SetShown, halter, schluessel == jetzt)
        end
    end
    -- UND DIE LEISTE ZEIGT, WAS OFFEN IST (0.132.1). Gemeldet mit Bild:
    -- "Gruppe ist geoeffnet, aber der Fokus liegt noch auf Eigene
    -- Fenster". Das Fach wechselte hier, die Markierung der Knoepfe
    -- aber nur beim Auffrischen der ganzen Seite -- wer eine Lasche
    -- anklickte oder ueber einen Befehl oeffnete, sah den Inhalt der
    -- neuen unter der Markierung der alten.
    local reihe = inhalt._sanaLaschenReihe
    if type(reihe) == "table" and type(reihe.Auffrischen) == "function" then
        W.Gelingt(reihe.Auffrischen)
    end
    return true
end

-- Die Leiste und darunter der Inhalt der gewählten Lasche.
--
-- DER INHALT STEHT IN EINEM ROLLFACH, und zwar immer. Die Laschenreihe
-- kostet 32 der 440; "Aussehen" stand bei 414 und die engste
-- Laschenseite bei 429, beide wären damit über die Kante gelaufen. Ein Rollfach
-- darunter nimmt der Frage jede Schaerfe -- auch für jede Lasche, die
-- später dazukommt.
function F.Laschenseite(inhalt, seite)
    local liste = laschen[seite] or {}
    if #liste == 0 then return nil end

    -- In die gewünschte Folge bringen (0.119.0). Was die Folge nicht
    -- nennt, bleibt dahinter in der Reihenfolge seiner Anmeldung.
    local folge = F.LASCHENFOLGE and F.LASCHENFOLGE[seite]
    if type(folge) == "table" then
        local platz = {}
        for i, name in ipairs(folge) do platz[name] = i end
        local mit = {}
        for i, l in ipairs(liste) do
            mit[i] = {l = l, rang = platz[l.schluessel] or (1000 + i)}
        end
        table.sort(mit, function(a, b) return a.rang < b.rang end)
        for i, m in ipairs(mit) do liste[i] = m.l end
    end

    inhalt._sanaLaschenReihe = F.Laschen(inhalt, function()
            local e = {}
            for i, l in ipairs(liste) do
                e[i] = {wert = l.schluessel, text = l.text}
            end
            return e
        end,
        function() return F.LascheJetzt(seite) end,
        function(wert)
            if type(wert) ~= "string" then return end
            lascheJetzt[seite] = wert
            Zeigen(seite)
            F.VerlaufMerken()
        end)

    -- JEDE LASCHE BEKOMMT IHR EIGENES FACH, UND SIE LIEGEN UEBEREINANDER.
    --
    -- Der Inhalt wird NICHT getauscht, denn das ginge nicht: ein Rahmen
    -- lässt sich in WoW nicht wegwerfen, ein Neubau haeufte also bei
    -- jedem Umschalten Rahmen an. Darum werden alle Laschen EINMAL
    -- gebaut und danach nur noch gezeigt und versteckt -- dasselbe
    -- Verfahren, das der Designer mit seinen Reihen faehrt.
    --
    -- UEBEREINANDER statt untereinander: Einhängen schreibt die
    -- Y-Marke des Stapels fort, also wird sie vor jedem Fach auf
    -- denselben Wert zurückgesetzt. Drei Zeilen, und sie brauchen
    -- keinen neuen Baustein.
    -- DIE HÖHE AUS DEM STAPELSTAND, nicht gerechnet. _sanaY ist die
    -- nächste freie Zeile von oben (negativ), also ist das, was noch
    -- bleibt, NutzHoehe + _sanaY. Eine Rechnung "NutzHoehe minus
    -- Laschenreihe" uebersaehe alles, was eine Seite VOR der Leiste
    -- noch hinstellt -- bei "Aussehen" die Rahmenauswahl, und die
    -- Seite stand damit auf 482 von 440 (Regel 15: messen, nicht
    -- abschreiben).
    local y = inhalt._sanaY or -EINZUG
    -- ALS FUNKTION und nicht als Zahl (0.50.0): dann rechnet das Fach
    -- beim Ziehen am Fenster dieselbe Zeile noch einmal. y steht da
    -- fest -- was VOR der Laschenreihe steht, ändert sich nicht.
    local function Fachhoehe()
        return math.max(60, F.NutzHoehe() + y - STUFE)
    end
    local faecher = {}
    for _, l in ipairs(liste) do
        inhalt._sanaY = y
        local fach, halter = F.Rollfach(inhalt, Fachhoehe)
        -- BEIDES merken: der Halter wird gezeigt und versteckt, im
        -- Inhalt stehen die Bausteine. Wer nur den Halter behält,
        -- kommt an die Bausteine der Lasche nicht mehr heran -- und
        -- ein Trockenlauf, der sie auf der ganzen SEITE sucht, zählt
        -- die der anderen Laschen mit.
        faecher[l.schluessel] = {halter = halter, inhalt = fach}
        if fach then
            -- Die Info-Symbole einer Lasche fragen nach IHREN Texten:
            -- "seite.lasche" in Oberflaeche/Hilfetexte.lua.
            local vorher = F.hilfeSeite
            F.hilfeSeite = seite .. "." .. l.schluessel
            local ok, fehler = pcall(l.aufbauen, fach)
            F.hilfeSeite = vorher
            if not ok then
                F.laschenFehler = F.laschenFehler or {}
                F.laschenFehler[seite .. "." .. l.schluessel] = tostring(fehler)
                F.Hinweis(fach, "|cffff4040Diese Lasche ließ sich nicht"
                    .. " aufbauen.|r")
            end
        end
    end
    -- Die Y-Marke steht jetzt hinter EINEM Fach, nicht hinter dreien --
    -- die Seite ist also so hoch, wie eine Lasche hoch ist.
    inhalt._sanaLaschenFaecher = faecher
    Zeigen(seite, inhalt)
    return faecher
end

-- Trägt eine Seite nach. Vor dem ersten Öffnen landet sie nur in der
-- Liste, danach entsteht ihr Knopf sofort. Der Inhalt entsteht erst,
-- wenn jemand die Seite auch öffnet.
function F.Seite(schluessel, titel, beschreibung, aufbauen)
    if type(schluessel) ~= "string" or schluessel == "" then return nil end
    local vorhanden = seiten[schluessel]
    if vorhanden then return vorhanden end

    local seite = {
        schluessel = schluessel,
        titel = titel or schluessel,
        beschreibung = beschreibung or "",
        aufbauen = aufbauen,
        inhalt = nil,
        gebaut = false,
    }
    seiten[schluessel] = seite
    reihenfolge[#reihenfolge + 1] = schluessel
    if fenster then SeiteAnlegen(seite) end
    return seite
end

-- Eine lückenlose Liste; ipairs bricht am ersten nil ab, eine Karte
-- wäre hier also wertlos.
-- Welche Seiten ihre Zeile UNTEN in der Leiste haben (0.81.0).
F.UNTEN = {profile = true, optionen = true, start = true}

function F.Seiten()
    local liste = {}
    for i, schluessel in ipairs(reihenfolge) do liste[i] = schluessel end
    return liste
end

function F.Jetzt()
    return jetzt
end

SeiteAnlegen = function(seite)
    if not fenster then return end

    if not seite.inhalt then
        local inhalt = Ohne("Frame", inhaltsFach)
        inhalt:SetAllPoints(inhaltsFach)
        inhalt:Hide()
        inhalt._sanaBreite = inhaltBreite + (seite.breiteDazu or 0)
        inhalt._sanaY = -EINZUG
        seite.inhalt = inhalt
    end

    if leiste and not knoepfe[seite.schluessel] then
        -- "PROFILE" HAENGT UNTEN LINKS (0.81.0). Verlangt: "ich hätte
        -- gern den Punkt Profile ganz unten links verankert". Die
        -- Zeile zaehlt darum nicht mit den anderen von oben, sondern
        -- fuer sich von unten -- und die oberen ruecken zusammen, als
        -- gaebe es sie dort nicht.
        local unten = F.UNTEN[seite.schluessel] == true
        local nr = 0
        local zaehler = 0
        for _, schluessel in ipairs(reihenfolge) do
            if (F.UNTEN[schluessel] == true) == unten then
                zaehler = zaehler + 1
                if schluessel == seite.schluessel then nr = zaehler end
            end
        end
        knoepfe[seite.schluessel] = LeistenZeile(seite, nr, unten)
    end
end

-- Eine Zeile der Seitenleiste.
--
-- NACHGEBAUT, NICHT GEERBT. Blizzards SettingsCategoryListButtonTemplate
-- wäre zu haben, aber sein Mixin hängt am Datei-Singleton
-- g_selectionBehavior (Blizzard_CategoryList.lua:4, neu zugewiesen im
-- OnLoad bei :260) -- eine zweite Instanz nimmt Blizzards eigener
-- Seitenleiste die Auswahl weg. Übernommen werden also nur die Maße
-- und die Atlanten.
--
-- EINE Textur für die Markierung, die ihren Atlas je Zustand wechselt
-- -- genau wie SettingsCategoryListButtonMixin
-- (Blizzard_CategoryList.lua:49 Options_List_Active, :63
-- Options_List_Hover, beide mit UseAtlasSize).
LeistenZeile = function(seite, nr, unten)
    local k = Ohne("Button", leiste)
    P.Groesse(k, LEISTE, LEISTE_ZEILE)
    if unten then
        -- AM UNTEREN RAND DER LEISTE, und die reicht bis an den
        -- unteren Fensterrand: wird das Fenster hoeher gezogen,
        -- wandert die Zeile mit.
        P.Punkt(k, "BOTTOMLEFT", leiste, "BOTTOMLEFT", 0,
            (nr - 1) * (LEISTE_ZEILE + LEISTE_LUFT))
    else
        P.Punkt(k, "TOPLEFT", leiste, "TOPLEFT", 0,
            -(nr - 1) * (LEISTE_ZEILE + LEISTE_LUFT))
    end
    k.sanaUnten = unten and true or false

    local marke = k:CreateTexture(nil, "BACKGROUND")
    P.Punkt(marke, "CENTER", k, "CENTER", 0, 0)
    marke:Hide()

    -- Blizzards Beschriftung: GameFontNormal, linksbündig, TOPLEFT
    -- 36,1 bis BOTTOMRIGHT 0,1 (Blizzard_CategoryList.xml:71-75). Die
    -- 36 sind bei Blizzard der Platz des Aufklappknopfes; Sana hat
    -- keinen, der Einzug bleibt aber -- sonst sitzt die Zeile anders
    -- als im Spiel.
    local t = Text(k, "GameFontNormal")
    t:SetPoint("TOPLEFT", k, "TOPLEFT", LEISTE_EINZUG, 1)
    t:SetPoint("BOTTOMRIGHT", k, "BOTTOMRIGHT", 0, 1)
    t:SetJustifyH("LEFT")
    t:SetText(seite.titel or "")

    k.sanaMarke = marke
    k.sanaText = t
    k.sanaTitel = seite.titel
    k.sanaSchluessel = seite.schluessel

    k:SetScript("OnClick", function() Waehlen(seite.schluessel) end)
    k:SetScript("OnEnter", function(self)
        self.sanaMaus = true
        ZeileStellen(self)
    end)
    k:SetScript("OnLeave", function(self)
        self.sanaMaus = false
        ZeileStellen(self)
    end)
    ZeileStellen(k)
    return k
end

-- Die Markierung einer Zeile stellen. Gibt zurück, ob der ATLAS lag --
-- der Trockenlauf fragt danach.
local function MarkeLegen(k, atlas)
    local m = k and k.sanaMarke
    if not m then return false end
    if not atlas then
        m:Hide()
        return false
    end
    if AtlasLegen(m, atlas, true) then
        m:Show()
        return true
    end
    -- Rückfall ohne Atlas: eine Farbfläche in Zeilengröße. Der Atlas
    -- trägt seine Größe selbst, eine Farbfläche nicht.
    P.Groesse(m, LEISTE, LEISTE_ZEILE)
    local f = (atlas == ATLAS_GEWAEHLT) and MARKE or MARKE_MAUS
    W.Gelingt(m.SetColorTexture, m, f[1], f[2], f[3], f[4])
    m:Show()
    return false
end

-- Zeile 1:1 nach SettingsCategoryListButtonMixin:UpdateStateInternal
-- (Blizzard_CategoryList.lua:46-69): gewählt -> GameFontHighlight und
-- Options_List_Active, sonst GameFontNormal und, NUR unter der Maus,
-- Options_List_Hover; ohne beides versteckt. Blizzards Zweig für eine
-- Unterkategorie (:55-59) fällt weg -- Sanas Seiten sind flach.
ZeileStellen = function(k)
    if not k then return end
    local gewaehlt = (k.sanaSchluessel == jetzt)
    if gewaehlt then
        MarkeLegen(k, ATLAS_GEWAEHLT)
    elseif k.sanaMaus then
        MarkeLegen(k, ATLAS_MAUS)
    else
        MarkeLegen(k, nil)
    end
    local t = k.sanaText
    if t then
        local wunsch = gewaehlt and "GameFontHighlight" or "GameFontNormal"
        if not W.Gelingt(t.SetFontObject, t, wunsch) then
            W.Gelingt(t.SetFontObject, t, "GameFontHighlight")
        end
    end
end

local function MarkeStellen()
    for _, knopf in pairs(knoepfe) do ZeileStellen(knopf) end
    if titelSeite then
        local seite = jetzt and seiten[jetzt]
        titelSeite:SetText(seite and seite.titel or "")
    end
end

-- DIE NUTZBARE HÖHE EINER SEITE, gemessen statt abgeschrieben.
--
-- NUTZBAR ist 440: INHALT_HOEHE (452) minus die 12, die der Stapel
-- oben und unten für sich nimmt. Diese 440 stand bis 0.23.0 als
-- Zahl in Pruefung/voll_dry.lua und als 372 in
-- Pruefung/designer_dry.lua -- beide abgeschrieben, und die 372 ist
-- in 0.23.0 still falsch geworden, als die Kopfreihe des Designers um
-- 54 Einheiten wuchs. Der Lauf blieb grün, das Fenster lief über.
-- Darum gibt es die Zahl jetzt HIER, an einer Stelle, und die
-- Trockenläufe holen sie.
local NUTZ_ABZUG = 12

-- DIE KOPFZEILE MISST IHRE BESCHREIBUNG.
--
-- GameFontDisable bricht bei INHALT_FACH - 18 um; wie viele Zeilen das
-- werden, weiß nur GetStringHeight -- genau wie bei F.Hinweis. Die
-- Kopfzeile wächst dann, inhaltsFach hängt an ihrem unteren Rand und
-- rueckt mit, und die nutzbare Höhe des Inhalts wird kleiner.
--
-- SIE SCHRUMPFT NIE UNTER KOPF_SEITE. Eine Seite mit kurzer
-- Beschreibung behält genau so viel Platz wie bisher -- sonst
-- verschoebe dieser Umbau alle neun Seitenhoehen auf einmal, und
-- gemessen werden soll die Änderung und nicht ein Nebeneffekt.
local kopfHoehe = KOPF_SEITE

-- DER TEXT WIRD GEMERKT (0.57.0). Bis dahin kam er immer vom
-- Aufrufer, und das ging gut, solange nur der Seitenwechsel ihn rief.
-- Eine Breitenaenderung muss ihn aber AUCH nachmessen -- derselbe
-- Satz braucht in einem schmaleren Fenster mehr Zeilen -- und sie
-- weiß nicht, welche Seite offen ist. Ein Ruf ohne Argument heißt
-- darum "derselbe Text, neu gemessen" und nicht "leeren".
local kopfText = ""

local function KopfNachmessen(beschreibung)
    if beschreibung ~= nil then kopfText = beschreibung end
    if not beschreibungText then return kopfHoehe end
    beschreibungText:SetText(kopfText or "")

    -- Der Text sitzt bei -48; darunter braucht er seine eigene Höhe
    -- und etwas Luft bis zum Strich am unteren Rand.
    local textHoehe = W.Zahl(W.Ruf(beschreibungText.GetStringHeight,
        beschreibungText))
    local gebraucht = KOPF_SEITE
    if type(textHoehe) == "number" and textHoehe > 0 then
        gebraucht = math.max(KOPF_SEITE, 48 + textHoehe + 6)
    end

    if gebraucht ~= kopfHoehe then
        kopfHoehe = gebraucht
        if kopfSeite then P.Hoehe(kopfSeite, kopfHoehe) end
    end
    return kopfHoehe
end

-- WIE HOCH DARF DAS FENSTER WERDEN? Gemessen am Bildschirm und nicht
-- geraten: ein Fenster, das unten hinauslaeuft, lässt sich nicht
-- mehr zuziehen. UIParent trägt die virtuelle Höhe (bei 2560x1440
-- sind das 768), und davon bleibt der Rand des Spiels ab.
local function MaxInhalt()
    local h = W.Zahl(W.Ruf(UIParent.GetHeight, UIParent))
    if not h or h < 200 then h = 768 end
    return math.max(MIN_INHALT, h - 40 - KOPF - RAND)
end

local function InhaltGeklemmt(wert)
    local h = W.Zahl(wert)
    if not h then return INHALT_HOEHE end
    return math.min(MaxInhalt(), math.max(MIN_INHALT, math.floor(h + 0.5)))
end
F.InhaltGeklemmt = InhaltGeklemmt

-- DASSELBE FUER DIE BREITE (0.57.0). Der Abzug ist hier größer als
-- die 40 bei der Höhe: neben dem Fenster soll die schwebende
-- Vorschau des Designers noch Platz haben, und die braucht bei
-- Lupe 2 rund 224 Einheiten (die Rechnung steht oben bei
-- INHALT_BREITE). 240 lässt etwas Luft.
--
-- GEMESSEN AN UIParent und nicht an einer Zahl: wer zwei Schirme
-- verschiedener Größe hat, bekommt auf jedem die Grenze, die dort
-- gilt.
local VORSCHAU_PLATZ = 240

-- GANZZAHLIG, und das ist keine Kosmetik: UIParent misst auf diesem
-- Schirm 1365,33, die Obergrenze wäre also 904,33 -- und
-- BreiteGeklemmt rundet jede Eingabe auf 904. Eine Obergrenze, die
-- selbst nie erreicht werden kann, ist eine, gegen die keine Prüfung
-- messen kann. Gefunden hat das die neue Behauptung 7c3, beim ersten
-- Lauf.
local function MaxInhaltBreite()
    local b = W.Zahl(W.Ruf(UIParent.GetWidth, UIParent))
    if not b or b < 400 then b = 1365 end
    return math.floor(math.max(INHALT_MIN,
        b - VORSCHAU_PLATZ - (RAND + LEISTE + LEISTE_SPALT + 12 + RAND)))
end

local function BreiteGeklemmt(wert)
    local b = W.Zahl(wert)
    if not b then return math.min(MaxInhaltBreite(), INHALT_BREITE) end
    return math.min(MaxInhaltBreite(),
        math.max(INHALT_MIN, math.floor(b + 0.5)))
end
F.BreiteGeklemmt = BreiteGeklemmt
F.MaxInhaltBreite = MaxInhaltBreite

-- Die nutzbare Höhe des Seiteninhalts AUF DER GERADE GEZEIGTEN
-- SEITE. Was die Kopfzeile mehr nimmt, fehlt hier -- und seit 0.50.0
-- wächst sie mit dem Fenster: inhaltHoehe ist die GEZOGENE Höhe,
-- nicht mehr die Vorgabe.
function F.NutzHoehe()
    return inhaltHoehe - NUTZ_ABZUG - (kopfHoehe - KOPF_SEITE)
end

-- Die Höhe, die das Fenster JETZT hat. F.HOEHE bleibt daneben
-- stehen und ist die VORGABE -- zwei verschiedene Fragen, und wer
-- die eine mit der anderen beantwortet, misst das Fenster von
-- gestern.
function F.FensterHoehe()
    return KOPF + inhaltHoehe + RAND
end
function F.InhaltHoehe()
    return inhaltHoehe
end

-- DAS FENSTER HAT EINE NEUE HÖHE -- gemessen am Rahmen und nicht
-- gerechnet: beim Ziehen steht die Wahrheit im Rahmen, nicht in
-- unserer Zahl. Danach rechnen die Fächer nach, die ihre Höhe aus
-- F.NutzHoehe() nehmen.
--
-- Gibt die neue Inhaltshoehe zurück, damit ein Lauf sie messen kann,
-- ohne an inhaltHoehe heranzumuessen.
function F.HoeheGesetzt()
    if not fenster then return inhaltHoehe end
    local h = W.Zahl(W.Ruf(fenster.GetHeight, fenster))
    if h then inhaltHoehe = InhaltGeklemmt(h - KOPF - RAND) end
    F.HoehenNachziehen()
    F.Roll.Stellen()
    return inhaltHoehe
end

-- DAS FENSTER HAT EINE NEUE BREITE. Dieselbe Form wie oben, aber mit
-- einem Nachsatz, der nicht wegzulassen ist:
--
-- NACH DER BREITE KOMMT DIE HÖHE, IN DIESER REIHENFOLGE. Zwei
-- Bausteine leiten ihre HÖHE aus ihrer Breite ab -- F.Hinweis misst
-- GetStringHeight seines umgebrochenen Textes, und die Kopfzeile
-- jeder Seite tut dasselbe mit ihrer Beschreibung. Wird das Fenster
-- schmaler, braucht derselbe Satz mehr Zeilen, und der Stapel
-- darunter rutscht. Wer nur die Breite nachzieht, bekommt ein Fenster
-- mit abgeschnittenem Text.
function F.BreiteGesetzt()
    if not fenster then return inhaltBreite end
    local b = W.Zahl(W.Ruf(fenster.GetWidth, fenster))
    if b then
        inhaltBreite = BreiteGeklemmt(b - (RAND + LEISTE + LEISTE_SPALT
            + 12 + RAND))
    end
    for _, seite in pairs(seiten) do
        if seite.inhalt then
            seite.inhalt._sanaBreite = inhaltBreite + (seite.breiteDazu or 0)
        end
    end
    F.BreitenNachziehen()
    KopfNachmessen()
    F.HoehenNachziehen()
    F.Roll.Stellen()
    return inhaltBreite
end
F.KopfHoehe = function() return kopfHoehe end

-------------------------------------------------
-- F.Roll: eine Seite, die NICHT PASST, rollt (0.128.0)
--
-- DER SATZ IM DATEIKOPF BLEIBT STEHEN: in der Vorgabegroesse rollt
-- keine Seite, und Pruefung/voll_dry.lua misst weiter jede gegen die
-- nutzbare Hoehe. Das hier ist das Netz darunter, fuer den Fall, den
-- die Messung nicht deckt: ein SCHMAL gezogenes Fenster. Dort bricht
-- jeder Hinweis und die Beschreibung im Kopf in mehr Zeilen um, die
-- Seite wird hoeher und die nutzbare Hoehe kleiner -- und was unten
-- uebersteht, hing bis hierher ueber den Fensterrand hinaus.
--
-- KEIN ScrollFrame UND KEIN F.Rollfach. Die Seite bleibt, wie sie ist:
-- derselbe Rahmen an denselben zwei Ankern, nur dass beide um die
-- Rollweite nach oben ruecken, und das Inhaltsfach schneidet ab
-- (SetClipsChildren, SimpleFrameAPIDocumentation). Damit aendert sich
-- an einer Seite, die passt, NICHTS -- keine schmalere Spalte fuer
-- einen Balken, kein Umhaengen, kein Abschneiden.
--
-- "WIE VIEL KOMMT NOCH" -- der Einwand gegen das Rollen -- beantwortet
-- der Zeiger am rechten Rand: so lang wie der sichtbare Anteil, an der
-- Stelle, an der man steht. Gerollt wird mit dem Mausrad.
-------------------------------------------------
F.Roll = {weite = 0, SCHRITT = 40, ZEIGER = 4}

function F.Roll.Max()
    local seite = jetzt and seiten[jetzt]
    local inh = seite and seite.inhalt
    if type(inh) ~= "table" then return 0 end
    local zuviel = -(inh._sanaY or 0) - F.NutzHoehe()
    if zuviel < 1 then return 0 end
    return math.ceil(zuviel)
end

function F.Roll.Stellen(weite)
    local seite = jetzt and seiten[jetzt]
    local inh = seite and seite.inhalt
    if type(inh) ~= "table" or not inhaltsFach then return 0 end
    local max = F.Roll.Max()
    local w = W.Zahl(weite) or F.Roll.weite
    if w > max then w = max end
    if w < 0 then w = 0 end
    F.Roll.weite = w

    inh:ClearAllPoints()
    P.Punkt(inh, "TOPLEFT", inhaltsFach, "TOPLEFT", 0, w)
    P.Punkt(inh, "BOTTOMRIGHT", inhaltsFach, "BOTTOMRIGHT", 0, w)
    -- NUR WENN ETWAS UEBERSTEHT. Eine Seite, die passt, wird nicht
    -- beschnitten -- sie soll sich genau so verhalten wie vor 0.128.0.
    F.Roll.schneidet = W.Gelingt(inhaltsFach.SetClipsChildren,
        inhaltsFach, max > 0) and max > 0
    -- DAS RAD NUR, WENN ES ETWAS ZU ROLLEN GIBT: ein Rahmen, der das
    -- Mausrad nimmt, nimmt es der Kamera -- ueber einer Seite, die
    -- passt, soll es weiter zoomen wie bisher.
    F.Roll.rad = W.Gelingt(inhaltsFach.EnableMouseWheel, inhaltsFach,
        max > 0) and max > 0

    local z = F.Roll.zeiger
    if max > 0 and not z then
        z = inhaltsFach:CreateTexture(nil, "OVERLAY")
        F.Roll.zeiger = z
    end
    if z then
        if max > 0 then
            local sicht = W.Zahl(W.Ruf(inhaltsFach.GetHeight, inhaltsFach))
            if not sicht or sicht <= 0 then sicht = F.NutzHoehe() end
            local lang = math.max(24, sicht * sicht / (sicht + max))
            local weg = (sicht - lang) * (w / max)
            local f = St.AkzentFarbe(0.8)
            W.Gelingt(z.SetColorTexture, z, f[1], f[2], f[3], f[4])
            P.Groesse(z, F.Roll.ZEIGER, lang)
            z:ClearAllPoints()
            P.Punkt(z, "TOPRIGHT", inhaltsFach, "TOPRIGHT", -2, -weg)
            z:Show()
        else
            z:Hide()
        end
    end
    return w
end

function F.Roll.Rad(richtung)
    if F.Roll.Max() <= 0 then return F.Roll.weite end
    local r = W.Zahl(richtung) or 0
    return F.Roll.Stellen(F.Roll.weite - r * F.Roll.SCHRITT)
end

Waehlen = function(schluessel)
    local seite = seiten[schluessel]
    if not seite then return false end
    if not fenster then Bauen() end
    if not seite.inhalt then SeiteAnlegen(seite) end
    if not seite.inhalt then return false end

    jetzt = schluessel

    for _, anderer in ipairs(reihenfolge) do
        local s = seiten[anderer]
        if s and s.inhalt then
            if anderer == schluessel then
                -- Zweite Stufe der Trägheit: wer nie hineinsieht,
                -- kostet kein Rahmenobjekt.
                if not s.gebaut then
                    s.gebaut = true
                    if type(s.aufbauen) == "function" then
                        -- Ein Aufbau, der wirft, darf das Fenster nicht
                        -- mitnehmen -- sonst bleibt auch die
                        -- Seitenleiste unbedienbar.
                        -- Die Info-Symbole fragen nach Texten DIESER
                        -- Seite (Oberflaeche/Hilfetexte.lua).
                        F.hilfeSeite = anderer
                        local ok, fehler = pcall(s.aufbauen, s.inhalt)
                        F.hilfeSeite = nil
                        if not ok then
                            print("|cff66ccff" .. S.NAME .. "|r Seite \""
                                .. tostring(anderer) .. "\": " .. tostring(fehler))
                        end
                    end
                end
                s.inhalt:Show()
            else
                s.inhalt:Hide()
            end
        end
    end

    KopfNachmessen(seite.beschreibung)
    -- DIE KOPFZEILE IST JE SEITE VERSCHIEDEN HOCH (ihr Text bricht
    -- um), und F.NutzHoehe rechnet mit der Kopfzeile der GEZEIGTEN
    -- Seite. Ein Fach, das seine Hoehe daraus nimmt, wurde aber
    -- gebaut, BEVOR diese Zeile lief -- mit der Kopfzeile der Seite
    -- davor -- und beim Ziehen mit der Kopfzeile der Seite, die
    -- gerade offen war. Gefunden von Pruefung/ziehen_dry.lua: die
    -- Liste der Klickseite war je nach Vorgeschichte 8 Einheiten zu
    -- hoch. Darum hier, bei JEDEM Seitenwechsel, noch einmal.
    F.HoehenNachziehen()
    MarkeStellen()

    -- Werte können sich außerhalb geändert haben -- über /sana,
    -- über Blizzards Panel oder über eine andere Seite. Darum beim
    -- Zeigen alles neu holen, nicht nur beim Bauen.
    F.Alles(seite.inhalt)
    -- Jede Seite faengt oben an (0.128.0).
    F.Roll.Stellen(0)
    F.VerlaufMerken()
    return true
end
F.Waehlen = Waehlen

-------------------------------------------------
-- ZURUECK (0.146.0)
--
-- Verlangt: "ein Zurueck-Button auf der Hauptnavigation ... rechts
-- oben -- wenn ich bei Erste Schritte etwas auswaehle und direkt dort
-- lande, waere es gut, wenn ich wieder zum vorherigen kann".
--
-- EIN ORT IST SEITE UND LASCHE. Gemerkt wird NACH jedem Wechsel, an
-- den drei Stellen, an denen einer geschieht (Waehlen, F.LascheWaehlen,
-- der Klick auf eine Lasche): hat sich der Ort geaendert, kommt der
-- ALTE auf den Stapel. Wer sich nicht bewegt, legt nichts ab -- ein
-- Klick auf die Seite, die schon offen ist, ist kein Schritt.
--
-- F.Oeffnen auf eine Lasche sind ZWEI Wechsel (erst die Seite, dann
-- die Lasche) und EIN Schritt: der Verlauf ruht dazwischen.
--
-- KEIN "VORWAERTS": ein Einstellungsfenster ist kein Browser.
-------------------------------------------------
F.VERLAUF_MAX = 10
local verlauf = {}
local ort = nil
local verlaufRuht = false
F.verlauf = verlauf

local function OrtJetzt()
    if not jetzt then return nil end
    return {seite = jetzt, lasche = F.LascheJetzt(jetzt)}
end

function F.ZurueckStellen()
    local k = fenster and fenster.sanaZurueck
    if type(k) ~= "table" then return false end
    local geht = #verlauf > 0
    W.Gelingt(k.EnableMouse, k, geht)
    W.Gelingt(k.SetEnabled, k, geht)
    W.Gelingt(k.SetAlpha, k, geht and 1 or GESPERRT_ALPHA)
    k._gesperrt = not geht
    return true
end

function F.VerlaufRuhen(an)
    verlaufRuht = an and true or false
end

function F.VerlaufMerken()
    if verlaufRuht then return false end
    local neu = OrtJetzt()
    if not neu then return false end
    local gemerkt = false
    if ort and (ort.seite ~= neu.seite or ort.lasche ~= neu.lasche) then
        verlauf[#verlauf + 1] = ort
        while #verlauf > F.VERLAUF_MAX do table.remove(verlauf, 1) end
        gemerkt = true
    end
    ort = neu
    F.ZurueckStellen()
    return gemerkt
end

function F.Zurueck()
    local ziel = table.remove(verlauf)
    if not ziel then return false end
    verlaufRuht = true
    -- Eine Seite, die wirft, darf den Verlauf nicht ruhend zuruecklassen.
    local ok = pcall(function()
        Waehlen(ziel.seite)
        if ziel.lasche then F.LascheWaehlen(ziel.seite, ziel.lasche) end
    end)
    verlaufRuht = false
    ort = OrtJetzt()
    F.ZurueckStellen()
    return ok
end

-------------------------------------------------
-- Das Fenster selbst
-------------------------------------------------

local function Platz()
    local t = Sp.Teil("fenster")
    if type(t) ~= "table" then
        -- Solange "fenster" nicht in den Vorgaben steht: ein leerer
        -- Abschnitt genügt. Beschrieben wird er erst, wenn der Nutzer
        -- das Fenster verschiebt.
        if not Sp.db then Sp.Laden() end
        Sp.db["fenster"] = {}
        t = Sp.db["fenster"]
    end
    return t
end

-- Hintergrund für das Inhaltsfach -- die eingesenkte Fläche, für die
-- Blizzard den unbrauchbaren Atlas Options_InnerFrame nimmt. Runde
-- Ecken, wenn Kern/Aussehen.lua sie auf diesem Client hinbekommt,
-- sonst eckig -- daran scheitert nichts.
local function Grund(ziel, helligkeit)
    local A = S.kern.aussehen
    -- Der Ton kommt vom Farbthema (0.117.1); im Standard ist es der
    -- Grauwert von der Aufrufstelle.
    local gr, gg, gb = St.GrundFarbe(helligkeit)
    if A and type(A.Rundrahmen) == "function" then
        local form = A.Rundrahmen(ziel, {
            radius = 5,
            randDicke = 1,
            hintergrund = {gr, gg, gb, 0.55},
            rand = {0, 0, 0, 0.8},
        })
        if form then
            St.BeiWechsel(function()
                local r, g, b = St.GrundFarbe(helligkeit)
                form:Hintergrund(r, g, b, 0.55)
            end)
            return form
        end
    end
    local flaeche = ziel:CreateTexture(nil, "BACKGROUND")
    flaeche:SetAllPoints(ziel)
    flaeche:SetColorTexture(gr, gg, gb, 0.55)
    return nil
end

Bauen = function()
    if fenster then return fenster end

    -- DAS FARBTHEMA (0.117.1), bevor irgendetwas gebaut wird: jedes
    -- Bedienelement nimmt seine Farben beim Bau.
    St.ThemaAnwenden()
    -- Und bei einem Wechsel die Leiste neu markieren (ohne Blizzards
    -- Atlas ist die Marke eine Farbe der Palette).
    St.BeiWechsel(function()
        for _, knopf in pairs(knoepfe) do ZeileStellen(knopf) end
    end)

    local name = S.PRAEFIX .. "Fenster"
    -- SettingsFrameTemplate: Blizzards eigener Rahmen für das
    -- Einstellungsfenster
    -- (Blizzard_Settings_Shared/[Family]/Blizzard_SettingsPanelTemplates.xml:4,
    -- in beiden Quellbäumen byte-gleich). virtual, nicht protected,
    -- und OHNE eigene <Size> -- es trägt die Größe, die hier gesetzt
    -- wird. Es bringt f.Bg, f.NineSlice (mit .Text für den Titel) und
    -- f.ClosePanelButton mit.
    --
    -- BasicFrameTemplate ist WEG. Es war der Goldrahmen mit
    -- Holzmaserung, und genau der passt weder zu Forever noch zu
    -- Midnight.
    local ok, f = pcall(CreateFrame, "Frame", name, UIParent, "SettingsFrameTemplate")
    if not (ok and f) then
        f = CreateFrame("Frame", name, UIParent)
        -- Rückfall ohne Vorlage: ein Fenster ohne Hintergrund wäre
        -- unbenutzbar. Rundrahmen, wenn das Aussehen-Modul schon liegt,
        -- sonst eine schlichte Farbfläche. Ausdrücklich NICHT der
        -- Goldrahmen als Zwischenstufe: eine flache dunkle Fläche ist
        -- dem Ziel näher als das alte Zierwerk.
        local A = S.kern.aussehen
        if not (A and type(A.Rundrahmen) == "function"
            and A.Rundrahmen(f, {radius = 6, hintergrund = {0.05, 0.05, 0.06, 0.96}})) then
            local flaeche = f:CreateTexture(nil, "BACKGROUND")
            flaeche:SetAllPoints(f)
            flaeche:SetColorTexture(0.05, 0.05, 0.06, 0.96)
        end
    end
    fenster = f
    F.rahmen = f

    -- DIE GESPEICHERTE HÖHE, nicht die Vorgabe (0.50.0). Geklemmt
    -- wird dabei: eine Datenbank kann eine Zahl tragen, die nie durch
    -- den Griff ging (alte Fassung, anderer Bildschirm, /run des
    -- Nutzers) -- dieselbe Begründung wie bei jedem anderen Wert aus
    -- SanaDB.
    inhaltHoehe = InhaltGeklemmt(Platz()["hoehe"])
    inhaltBreite = BreiteGeklemmt(Platz()["breite"])
    P.Groesse(f, F.FensterBreite(), F.FensterHoehe())
    -- F.STRATA und nicht "DIALOG": dieselbe Zahl steht sonst zweimal
    -- da, hier und in Oberflaeche/Designer.lua (siehe F.STRATA oben).
    f:SetFrameStrata(F.STRATA)
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:Hide()

    -------------------------------------------------
    -- Titelband und Griff
    -------------------------------------------------
    kopf = Ohne("Frame", f)
    P.Punkt(kopf, "TOPLEFT", f, "TOPLEFT", 0, 0)
    P.Punkt(kopf, "TOPRIGHT", f, "TOPRIGHT", 0, 0)
    P.Hoehe(kopf, KOPF)
    kopf:EnableMouse(true)

    -- DER GRIFF MUSS ÜBER ALLES, WAS DIE VORLAGE MITBRINGT.
    --
    -- Das ist der Fehler aus 0.9.0: dort stand hier die Ebene des
    -- FENSTERS, damit die Seitenleiste darüber liegt. Damit lag der
    -- Griff aber auch unter allem, was SettingsFrameTemplate selbst
    -- anlegt -- und davon deckt eines die ganze Fläche ab:
    -- NineSlicePanelTemplate trägt frameLevel="500" UND
    -- setAllPoints="true" (Blizzard_SharedXML/Mainline/
    -- SharedUIPanelTemplates.xml:381). Das Fenster liess sich nicht
    -- mehr verschieben.
    --
    -- Nötig war die Herabsetzung ohnehin nicht: die Leiste setzt ihre
    -- Ebene selbst und lag schon vorher darüber. Richtig ist also
    -- herum: der Griff ÜBER die Vorlagenkinder, die Leiste über den
    -- Griff.
    --
    -- GRIFF_UEBER ist mit Absicht grösser als jenes 500. Ob
    -- useParentLevel in SettingsFrameTemplate (Zeile 12 dort) das
    -- geerbte 500 wirklich überschreibt, ist aus der XML nicht zu
    -- entscheiden -- und eine Ebene, die in beiden Fällen trägt, ist
    -- billiger als die Antwort.
    local ebene = math.max(0, W.Zahl(W.Ruf(f.GetFrameLevel, f)) or 1)
        + GRIFF_UEBER
    W.Gelingt(kopf.SetFrameLevel, kopf, ebene)
    f.sanaGriff = kopf
    -- Verschoben wird am Kopf, nicht am ganzen Leib: ein Klick im
    -- Inhaltsbereich soll Bedienelemente treffen, nicht das Fenster
    -- ziehen. Der Rahmen ist ungeschützt, StartMoving ist hier also
    -- auch im Kampf erlaubt.
    kopf:RegisterForDrag("LeftButton")
    kopf:SetScript("OnDragStart", function() f:StartMoving() end)
    kopf:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        -- Den ganzen Anker merken, nicht nur den eigenen Punkt -- genau
        -- wie Kern/Verschieben.lua, damit V.Stellen ihn wieder lesen kann.
        local punkt, _, bezugPunkt, x, y = f:GetPoint(1)
        Platz()["position"] = {punkt, bezugPunkt or punkt, x, y}
    end)

    -- Der Fenstertitel sitzt in der Vorlage: NineSlice.Text, mittig
    -- bei TOP 0,-5 (Blizzard_SettingsPanelTemplates.xml:18-24). Fehlt
    -- die Vorlage, wird dieselbe Stelle selbst beschriftet.
    local nineSlice = f.NineSlice
    local titel = type(nineSlice) == "table" and nineSlice.Text or nil
    if type(titel) ~= "table" then
        titel = Text(f, "GameFontNormal")
        titel:SetPoint("TOP", f, "TOP", 0, -5)
    end
    titel:SetText(S.NAME .. " " .. (S.VERSION or ""))
    f.sanaTitel = titel

    -- DAS LOGO OBEN LINKS (0.91.5), über die Ecke hinaus wie die
    -- Portraits an Blizzards Fenstern. Eine Fläche des GRIFFS und kein
    -- eigener Rahmen: so liegt sie über den Kindern der Vorlage, nimmt
    -- aber keine Maus -- gezogen wird das Fenster auch am Logo. Unten
    -- endet sie 26 unter der Oberkante; der Seitentitel beginnt erst
    -- bei 40 (TITELBAND + 22).
    local logo = W.Ruf(kopf.CreateTexture, kopf, nil, "OVERLAY")
    if logo and W.Gelingt(logo.SetTexture, logo, LOGO) then
        P.Groesse(logo, LOGO_GROESSE, LOGO_GROESSE)
        P.Punkt(logo, "TOPLEFT", f, "TOPLEFT", LOGO_X, LOGO_Y)
        f.sanaLogo = logo
    end

    -- Der Schliessknopf der Vorlage ist ein UIPanelCloseButton und ruft
    -- von sich aus UIPanelCloseButton_OnClick -> HideUIPanel(parent)
    -- (Blizzard_SharedXML/[Family]/SharedUIPanelTemplates.xml:150,
    -- .lua:150). Was HideUIPanel mit einem Rahmen macht, der in
    -- UIPanelWindows NICHT steht, ist hier nicht belegbar -- darum wird
    -- der Rückruf überschrieben statt darauf gehofft.
    -- type(...) == "table" und nicht bloss "zu ~= nil": ein Rahmen aus
    -- der Vorlage ist eine Tabelle. Ohne diese Frage hält schon ein
    -- Feld, das nach einer Methode AUSSIEHT, den Rückfall auf.
    local zu = f.ClosePanelButton
    if type(zu) == "table" and type(zu.SetScript) == "function" then
        zu:SetScript("OnClick", function() F.Verstecken() end)
    else
        zu = KnopfRoh(f, "X", function() F.Verstecken() end, 24, 22)
        P.Punkt(zu, "TOPRIGHT", f, "TOPRIGHT", -6, -4)
    end
    -- ÜBER DEN GRIFF, und zwar in BEIDEN Fällen.
    --
    -- Der Griff geht über die volle Breite und ist KOPF hoch -- der
    -- Schliessknopf sitzt mitten darin. Seit der Griff über den
    -- Vorlagenkindern liegt (siehe dort), läge der Knopf aus der
    -- Vorlage darunter und wäre nicht mehr zu klicken: er behält die
    -- Ebene, die ihm SettingsFrameTemplate gibt, und das ist die des
    -- Fensters.
    --
    -- Das war bis 0.9.1 nur im Rückfall gesetzt -- also genau dort,
    -- wo es nicht nötig war, und nicht dort, wo es nötig ist.
    W.Gelingt(zu.SetFrameLevel, zu, ebene + 10)
    f.sanaZu = zu

    -- Escape. Der Rahmen braucht dafür einen Namen, den hat er.
    if type(UISpecialFrames) == "table" then
        local drin = false
        for _, n in ipairs(UISpecialFrames) do
            if n == name then drin = true end
        end
        if not drin then UISpecialFrames[#UISpecialFrames + 1] = name end
    end

    -------------------------------------------------
    -- Kopfzeile über dem Inhalt
    --
    -- Blizzards SettingsListTemplate.Header: 50 hoch, Titel
    -- GameFontHighlightHuge bei TOPLEFT 7,-22, darunter der Atlas
    -- Options_HorizontalDivider (Blizzard_SettingsList.xml:6-23). Sana
    -- trägt eine Zeile mehr -- die Beschreibung der Seite --, darum
    -- KOPF_SEITE statt 50 und der Strich am unteren Rand.
    -------------------------------------------------
    kopfSeite = Ohne("Frame", f)
    P.Punkt(kopfSeite, "TOPLEFT", f, "TOPLEFT", SEITE, -TITELBAND)
    P.Punkt(kopfSeite, "TOPRIGHT", f, "TOPRIGHT", -RAND, -TITELBAND)
    P.Hoehe(kopfSeite, KOPF_SEITE)

    titelSeite = Text(kopfSeite, "GameFontHighlightHuge")
    titelSeite:SetPoint("TOPLEFT", kopfSeite, "TOPLEFT", 7, -22)
    titelSeite:SetJustifyH("LEFT")
    titelSeite:SetText("")

    -- ZURUECK, rechts oben in der Kopfzeile der Seite (0.146.0). Ein
    -- Pfeil aus einem Zeichen, das jede Schrift hat -- keine Grafik.
    -- Immer da und ohne Verlauf gesperrt: die Kopfzeile springt nicht.
    local zurueck = KnopfRoh(kopfSeite, "<", function() F.Zurueck() end, 28, 22)
    P.Punkt(zurueck, "TOPRIGHT", kopfSeite, "TOPRIGHT", -7, -18)
    zurueck:SetScript("OnEnter", function(self)
        St.Grund(self, self.sanaHover)
        InfoZeigen(self, "Zurück",
            "Geht zur zuletzt gezeigten Seite oder Lasche zurück.")
    end)
    zurueck:SetScript("OnLeave", function(self)
        St.Grund(self, self.sanaGrund)
        InfoWeg()
    end)
    -- UEBER DEN GRIFF (0.146.1). Gemeldet: "der Zurückknopf reagiert
    -- nicht". Der Griff ist KOPF hoch -- Titelband UND Kopfzeile der
    -- Seite -- und liegt ueber allem, was die Vorlage mitbringt; der
    -- Knopf lag darunter und bekam keinen Klick. Derselbe Fall wie beim
    -- Schliessknopf, dieselbe Ebene.
    W.Gelingt(zurueck.SetFrameLevel, zurueck, ebene + 10)
    f.sanaZurueck = zurueck

    beschreibungText = Text(kopfSeite, "GameFontDisable")
    beschreibungText:SetPoint("TOPLEFT", kopfSeite, "TOPLEFT", 9, -48)
    -- MITGEZOGEN und nicht eingefroren: aus der Breite dieses
    -- einen Textes folgt über GetStringHeight die Kopfhoehe und
    -- damit F.NutzHoehe() -- also die Höhe JEDER Seite.
    Bemessung(nil, nil, function() return inhaltBreite + 12 - 18 end,
        function(b) beschreibungText:SetWidth(b) end)
    beschreibungText:SetJustifyH("LEFT")
    beschreibungText:SetText("")

    -- Der Strich streckt sich in die BREITE und behält seine eigene
    -- Dicke. Darum OHNE UseAtlasSize und mit der Höhe aus
    -- GetAtlasInfo; so streckt Blizzard ihn selbst, etwa in
    -- Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.xml:104
    -- und Blizzard_HousingHouseSettings.xml:224.
    local strich = kopfSeite:CreateTexture(nil, "ARTWORK")
    strich:SetPoint("BOTTOMLEFT", kopfSeite, "BOTTOMLEFT", 0, 0)
    strich:SetPoint("BOTTOMRIGHT", kopfSeite, "BOTTOMRIGHT", 0, 0)
    if AtlasLegen(strich, ATLAS_STRICH, false) then
        P.Hoehe(strich, AtlasHoehe(ATLAS_STRICH) or 1)
    else
        -- Rückfall ohne Atlas: ein Haarstrich. SetColorTexture braucht
        -- keine Datei und kann auf keinem Client fehlen.
        strich:SetHeight(1)
        strich:SetColorTexture(1, 1, 1, 0.15)
    end
    kopfSeite.sanaStrich = strich
    -- Nach außen für Pruefung/voll_dry.lua: dass das Inhaltsfach an
    -- der KOPFZEILE hängt und nicht an einem festen Versatz, ist nur
    -- am Anker zu messen.
    f.sanaInhaltsFach = nil   -- wird unten gesetzt, sobald es steht
    kopfSeite.sanaTitel = titelSeite
    kopfSeite.sanaBeschreibung = beschreibungText
    -- Die Griffe, an denen Pruefung/voll_dry.lua die Optik nachmisst.
    -- Felder am Rahmen und keine neuen F.*-Funktionen: an F hängen drei
    -- andere Dateien, und der Vertrag soll sich nicht ändern, nur weil
    -- eine Prüfung hineinsehen will.
    f.sanaKopfSeite = kopfSeite

    -------------------------------------------------
    -- Seitenleiste links
    --
    -- KEIN eigener Grund darunter: Blizzards Kategorienliste hat auch
    -- keinen, die Atlanten der Zeilen tragen die ganze Gliederung
    -- (Blizzard_SettingsPanel.xml:58-64 -- die Liste liegt blank auf
    -- dem Flachpanel).
    -------------------------------------------------
    leiste = Ohne("Frame", f)
    -- SIE BEGINNT AUF HÖHE DES INHALTS, seit 0.37.0. Bis dahin hing
    -- sie zehn Einheiten unter dem Titelband und fing damit WEITER
    -- OBEN an als der Inhalt rechts -- der erste Eintrag stand auf
    -- der Höhe der Seitenueberschrift, der zweite neben ihrer
    -- Beschreibung. Der Nutzer hat es gemeldet: "die linke
    -- Navigation ist zu hoch".
    --
    -- VERANKERT AM UNTEREN RAND DER KOPFZEILE und nicht an einem
    -- gerechneten -(TITELBAND + KOPF_SEITE): die Kopfzeile WAECHST
    -- für eine lange Beschreibung (KopfNachmessen), und mit diesem
    -- Anker rueckt die Leiste mit. Dieselbe Loesung wie bei
    -- inhaltsFach, und aus demselben Grund.
    --
    -- Der x-Versatz holt sie von der Kopfzeile (die bei SEITE
    -- anfängt) zurück an den linken Fensterrand.
    P.Punkt(leiste, "TOPLEFT", kopfSeite, "BOTTOMLEFT", RAND - SEITE, 0)
    P.Punkt(leiste, "BOTTOMLEFT", f, "BOTTOMLEFT", RAND, RAND)
    P.Breite(leiste, LEISTE)
    W.Gelingt(leiste.SetFrameLevel, leiste, ebene + 4)
    leiste.sanaZeilen = knoepfe
    f.sanaLeiste = leiste
    f.sanaZeilenMass = {LEISTE, LEISTE_ZEILE, LEISTE_LUFT, LEISTE_EINZUG}

    -------------------------------------------------
    -- Inhaltsbereich rechts
    --
    -- Hier bleibt ein Grund: Blizzard setzt dafür den Atlas
    -- Options_InnerFrame, und der ist nicht zu gebrauchen -- er steht
    -- mit useAtlasSize an einem festen Punkt
    -- (Blizzard_SettingsPanel.xml:11-15) und passt nur zu 920x724.
    -------------------------------------------------
    inhaltsFach = Ohne("Frame", f)
    -- AN DEN UNTEREN RAND DER KOPFZEILE und nicht an ein festes -KOPF:
    -- wächst die Kopfzeile für eine lange Beschreibung, rueckt der
    -- Inhalt mit. Vorher lief der Text darüber (siehe KOPF_SEITE).
    P.Punkt(inhaltsFach, "TOPLEFT", kopfSeite, "BOTTOMLEFT", 0, 0)
    P.Punkt(inhaltsFach, "BOTTOMRIGHT", f, "BOTTOMRIGHT", -RAND, RAND)
    Grund(inhaltsFach, 0.04)
    f.sanaInhaltsFach = inhaltsFach
    -- Das Mausrad rollt eine Seite, die nicht passt (F.Roll schaltet
    -- es ein). Ein Rollfach IN der Seite bekommt das Rad zuerst.
    inhaltsFach:SetScript("OnMouseWheel", function(_, richtung)
        F.Roll.Rad(richtung)
    end)

    -------------------------------------------------
    -- DER ZIEHGRIFF (0.50.0)
    --
    -- Verlangt: „können wir diesen internen Scrollbereich nicht
    -- entfernen und stattdessen das Hauptfenster scrollbar und in
    -- seiner Größe veränderbar [machen]“. Ein hoeheres Fenster
    -- braucht den inneren Balken gar nicht erst -- die Spalte passt
    -- dann hinein.
    --
    -- NUR DIE HÖHE, und das ist keine Faulheit, sondern der Stand der
    -- Bausteine: Einhaengen() hängt jeden Baustein NUR links an
    -- (TOPLEFT), seine Breite bekommt er einmal beim Bauen
    -- (P.Breite(halter, b)). Ein breiteres Fenster wäre also ein
    -- Fenster mit denselben schmalen Bausteinen darin -- wirkungslos
    -- und obendrein haesslich. Damit die Breite mitwaechst, braucht
    -- jeder Baustein ein „neu bemessen“; das ist eine eigene Runde
    -- und steht als offene Schuld im Changelog.
    --
    -- DREI GRIFFE SEIT 0.57.0, und jeder sagt, was er tut: der Strich
    -- unten zieht die HÖHE, der Strich rechts die BREITE, der Winkel
    -- in der Ecke BEIDES. Bis 0.56.0 gab es nur den unteren -- nicht
    -- aus Gestaltung, sondern weil die Breite gar nicht ziehbar war.
    --
    -- GEWAEHLT HAT DAS DER NUTZER ("Ecke plus rechter Rand"). Die
    -- Alternative wäre ein einziger Eckgriff gewesen; drei Griffe
    -- kosten eine Funktion mehr und geben dafür die Moeglichkeit,
    -- eine Richtung einzeln zu ziehen, ohne die andere zu verruecken.
    --
    -- SetResizable, SetResizeBounds, StartSizing und
    -- StopMovingOrSizing stehen in SimpleFrameAPIDocumentation.lua in
    -- BEIDEN Quellbaeumen (forever :1435, :1445, :1557, :1569).
    -- StartSizing und StopMovingOrSizing tragen IsProtectedFunction --
    -- dieser Rahmen ist aber ungeschützt, genau wie beim Verschieben
    -- am Kopf, und darum auch im Kampf erlaubt.
    --
    -- DIE GRENZEN SIND JETZT ECHTE SPANNEN, in beiden Richtungen.
    -- Bis 0.56.0 stand bei der Breite zweimal dieselbe Zahl -- der
    -- Riegel, der sie festhielt.
    W.Gelingt(f.SetResizable, f, true)
    local function GrenzenStellen()
        W.Gelingt(f.SetResizeBounds, f,
            RAND + LEISTE + LEISTE_SPALT + INHALT_MIN + 12 + RAND,
            KOPF + MIN_INHALT + RAND,
            RAND + LEISTE + LEISTE_SPALT + MaxInhaltBreite() + 12 + RAND,
            KOPF + MaxInhalt() + RAND)
    end
    GrenzenStellen()
    f.sanaGrenzenStellen = GrenzenStellen

    -- EIN GRIFF, DREIMAL GEBAUT. Was sich unterscheidet, sind vier
    -- Dinge: wo er sitzt, wie groß er ist, welche Striche er trägt
    -- und welchen Punkt er StartSizing gibt. Alles andere -- Maus an,
    -- Ebene, Einfaerben beim Ueberfahren, Ziehen anmelden -- ist
    -- dreimal dasselbe und steht darum einmal da.
    --
    -- DIE FARBE WECHSELT BEIM UEBERFAHREN, weil ein Griff, den man
    -- nicht sieht, keiner ist. Sie liegt in Oberflaeche/Stil, nicht
    -- hier.
    local function GriffBauen(punkt, breite, hoehe, striche, ziehPunkt,
            danach)
        local griff = Ohne("Frame", f)
        P.Groesse(griff, breite, hoehe)
        P.Punkt(griff, punkt, f, punkt, 0, 0)
        griff:EnableMouse(true)
        W.Gelingt(griff.SetFrameLevel, griff, ebene + 4)

        local teile = {}
        for i = 1, #striche do
            local st = striche[i]
            local tex = griff:CreateTexture(nil, "OVERLAY")
            tex:SetPoint(st[1] or "CENTER", griff, st[1] or "CENTER",
                st[4] or 0, st[5] or 0)
            P.Groesse(tex, st[2], st[3])
            teile[#teile + 1] = tex
        end

        local function Farbe(hell)
            for i = 1, #teile do
                if hell then
                    teile[i]:SetColorTexture(St.Akzent(1))
                else
                    local f2 = St.FARBE.rand
                    teile[i]:SetColorTexture(f2[1], f2[2], f2[3],
                        f2[4] or 1)
                end
            end
        end
        Farbe(false)
        St.BeiWechsel(function() Farbe(false) end)
        griff:SetScript("OnEnter", function() Farbe(true) end)
        griff:SetScript("OnLeave", function() Farbe(false) end)
        griff:RegisterForDrag("LeftButton")
        griff:SetScript("OnDragStart", function()
            W.Gelingt(f.StartSizing, f, ziehPunkt)
        end)
        griff:SetScript("OnDragStop", function()
            W.Gelingt(f.StopMovingOrSizing, f)
            danach()
        end)
        return griff
    end

    -- WAS NACH DEM ZIEHEN GESPEICHERT WIRD, hängt davon ab, was
    -- gezogen wurde -- sonst schriebe der Breitengriff eine Höhe
    -- zurück, die niemand angefasst hat.
    local function HoeheMerken()
        F.HoeheGesetzt()
        Platz()["hoehe"] = inhaltHoehe
    end
    local function BreiteMerken()
        F.BreiteGesetzt()
        Platz()["breite"] = inhaltBreite
    end
    local function BeidesMerken()
        BreiteMerken()
        HoeheMerken()
    end

    f.sanaZiehgriff = GriffBauen("BOTTOM", 80, RAND,
        {{"CENTER", 40, 3}}, "BOTTOM", HoeheMerken)
    f.sanaZiehgriffRechts = GriffBauen("RIGHT", RAND, 80,
        {{"CENTER", 3, 40}}, "RIGHT", BreiteMerken)
    -- DER WINKEL und kein Dreieck: zwei kurze Striche, die sich in
    -- der Ecke treffen, sagen "nach rechts UND nach unten". Ein
    -- Dreieck hätte eine eigene Grafikdatei gebraucht, und Sana baut
    -- seine Formen seit 0.35.0 aus Flächen und Raendern.
    f.sanaZiehgriffEcke = GriffBauen("BOTTOMRIGHT", RAND + 4, RAND + 4,
        {{"BOTTOMRIGHT", 12, 3, -3, 3}, {"BOTTOMRIGHT", 3, 12, -3, 3}},
        "BOTTOMRIGHT", BeidesMerken)

    -- WAEHREND DES ZIEHENS, nicht erst danach: sonst sieht der Nutzer
    -- ein leeres Fenster, bis er loslaesst. OnSizeChanged feuert je
    -- Bild.
    --
    -- BEIDE RICHTUNGEN BEI JEDEM BILD, und zwar Breite zuerst: die
    -- Höhe hängt an der Breite (umgebrochener Text in der
    -- Kopfzeile), die Breite nicht an der Höhe. F.BreiteGesetzt ruft
    -- darum am Ende selbst F.HoehenNachziehen -- der Aufruf hier
    -- daneben ist der für den Fall, dass NUR die Höhe gezogen wurde.
    f:SetScript("OnSizeChanged", function()
        F.BreiteGesetzt()
        F.HoeheGesetzt()
    end)

    P.Punkt(f, "CENTER", UIParent, "CENTER", 0, 0)
    V.Stellen(f, Platz())

    for _, schluessel in ipairs(reihenfolge) do
        SeiteAnlegen(seiten[schluessel])
    end
    Waehlen(jetzt or reihenfolge[1])

    return f
end
F.Bauen = Bauen

function F.Zeigen()
    local f = Bauen()
    if f then f:Show() end
    return f
end

function F.Verstecken()
    if fenster then fenster:Hide() end
end

function F.Umschalten(an)
    if an == nil then an = not (fenster and fenster:IsShown()) end
    if an then F.Zeigen() else F.Verstecken() end
    return an and true or false
end

-- Fenster zeigen UND auf eine bestimmte Seite gehen. Der Weg von
-- außen, etwa für /sana designer.
function F.Oeffnen(schluessel)
    if not seiten[schluessel] then
        -- Keine Seite dieses Namens: vielleicht eine Lasche (0.119.0,
        -- "schlachtzug" ist jetzt eine Lasche von "allgemein").
        local seite = lascheVon[schluessel]
        if not (seite and seiten[seite]) then return false end
        F.Zeigen()
        -- Zwei Wechsel, EIN Schritt im Verlauf.
        F.VerlaufRuhen(true)
        local ok = Waehlen(seite)
        F.VerlaufRuhen(false)
        if not ok then return false end
        if F.LascheWaehlen(seite, schluessel) then return true end
        F.VerlaufMerken()
        return false
    end
    F.Zeigen()
    return Waehlen(schluessel)
end

-------------------------------------------------
-- Seite "Gruppe"
-------------------------------------------------
-- Die Beschreibung steht in der KOPFZEILE der Seite und nicht im
-- Stapel -- sie kostet keine Höhe.
--
-- EINE SEITE "ALLGEMEIN" MIT SECHS LASCHEN (0.119.0). Verlangt:
-- "eigentlich könnten die Navigationsbereiche Tanks, Gruppe,
-- Schlachtzug zusammengefasst werden", dann "Bufftracker und Reichweite
-- auch noch mit rein", Name "Allgemein (engl. General)". Aus sechs
-- Zeilen der Leiste wird eine; was vorher eine Seite war, ist eine
-- Lasche mit DEMSELBEN Schlüssel -- F.Oeffnen("schlachtzug") und
-- "/sana seite schlachtzug" finden sie weiter (F.Oeffnen sieht nach,
-- zu welcher Seite eine Lasche gehört).
--
-- Die Reihenfolge der Laschen steht in F.LASCHENFOLGE und nicht in der
-- Reihenfolge der Anmeldung: fünf der sechs meldet
-- Oberflaeche/Modulseiten.lua an, in der Folge, in der sie entstanden
-- sind.
F.LASCHENFOLGE = {
    allgemein = {"gruppe", "schlachtzug", "gruppentanks", "gruppenbegleiter",
                 "eigen", "bufftracker", "reichweite"},
}
F.Seite("allgemein", "Allgemein", "Gruppe und Schlachtzug, die Fenster für"
    .. " Tanks und Begleiter, Bufftracker und Reichweite.", function(inhalt)
    F.Laschenseite(inhalt, "allgemein")
end)

F.Lasche("allgemein", "gruppe", "Gruppe", function(inhalt)
    local G = S.rahmen.gruppe
    if not (G and type(G.Einstellung) == "function") then
        F.Hinweis(inhalt, "|cffff4040Die Gruppe ist nicht geladen.|r")
        return
    end

    -- DAS RASTER DER STUFE (0.113.0): je Block, Richtung und Abstände
    -- gehören zum Profil der Gruppengrösse. G.Raster gibt die Tabelle,
    -- die gerade gilt -- mit der Vorschau auf 25 stellen diese Regler
    -- also das Profil "bis 25".
    -- Das Profil, das in der Auswahl "Unitframe" zuletzt gewählt war,
    -- gilt auch hier (0.113.1) -- sonst stellte diese Seite ein
    -- anderes Raster als das, was der Designer gerade zeigt.
    if type(F.StufenWaechter) == "function" then F.StufenWaechter(inhalt) end

    local function e()
        local t = (type(G.Raster) == "function") and G.Raster()
            or G.Einstellung()
        return type(t) == "table" and t or {}
    end
    local function Setzen(schluessel, wert)
        e()[schluessel] = wert
        if type(G.Auslegen) == "function" then G.Auslegen() end
    end
    local function Regler(fach, beschriftung, schluessel, min, max, schritt)
        return F.Regler(fach, beschriftung, min, max, schritt,
            function() return e()[schluessel] end,
            function(w) Setzen(schluessel, w) end)
    end

    -- EIN RASTER AUS DREI SPALTEN, DURCH DIE GANZE LASCHE (0.132.1).
    -- Gemeldet mit Bild: "das Fenster hier noch aufraeumen". Bis hierher
    -- wechselten die Reihen zwischen zwei und drei Spalten, und jede
    -- begann ihre zweite Spalte an einer anderen Stelle. Jetzt: erst
    -- die drei Regler, dann die drei kurzen Dinge; was die Gruppe zeigt
    -- und wie gross sie ist, hat einen eigenen Absatz.
    --
    -- breite und höhe stehen hier NICHT: die Knopfmasse trägt die
    -- Vorlage "gruppe", gestellt werden sie im Designer.
    --
    -- GEMESSEN, NICHT GERECHNET (Pruefung/voll_dry.lua gibt die Höhe
    -- aus): die Lasche steht damit bei 438 von 440. Die neue
    -- Überschrift (28) hat den Trennstrich vor "Ziel des Mitglieds"
    -- (16) gekostet -- dort ist die Überschrift der Absatz.
    F.Ueberschrift(inhalt, "Anordnung")

    local a = F.Spalten(inhalt, 3)
    Regler(a[1], "Unitframes je Block", "jeBlock", 1, 10, 1)
    Regler(a[2], "Abstand waagerecht", "abstandX", 0, 60, 1)
    Regler(a[3], "Abstand senkrecht", "abstandY", 0, 60, 1)

    -- Nach Rollen sortieren (0.19.0) steht unter "Anordnung": in
    -- welcher Reihenfolge die Knöpfe stehen, ist dieselbe Frage wie
    -- "wie viele stehen nebeneinander". SCHREIBEN GEHT UEBER DAS MODUL
    -- (G.RollenStellen, G.FolgeStellen rufen G.Aufbauen): die
    -- Sortierung ändert die ZUWEISUNG, nicht nur die Geometrie.
    local c = F.Spalten(inhalt, 3)
    F.Haken(c[1], "Senkrecht anordnen",
        function() return e().senkrecht end,
        function(w) Setzen("senkrecht", w) end)
    if type(G.RollenStellen) == "function"
        and type(G.Rollenfolge) == "function"
    then
        F.Haken(c[2], "Nach Rollen sortieren",
            function() return G.RollenAn() end,
            function(wert) G.RollenStellen(wert) end)
        F.Rollenfolge(c[3], "Reihenfolge",
            function() return G.Rollenfolge() end,
            function(liste) G.FolgeStellen(liste) end)
    end
    F.Hinweis(inhalt, "Bei senkrechter Anordnung ist ein Block eine Spalte:"
        .. " 5 heißt eine Spalte je Gruppe. Die Maße eines einzelnen"
        .. " Unitframes gehören zum Template und stehen auf der Seite"
        .. " \"Designer\".")

    -- WANN DIE GRUPPE ZU SEHEN IST (0.131.0). Wie GROSS sie ist, steht
    -- seit 0.135.0 mit allen anderen Skalierungen auf der Seite
    -- "Unitframes", Lasche "Skalierung".
    F.Ueberschrift(inhalt, "Sichtbarkeit")
    do
        local function Zeigt(schluessel)
            local t = G.Einstellung()
            return type(t) ~= "table" or t[schluessel] ~= false
        end
        local function Stellt(schluessel, an)
            local t = G.Einstellung()
            if type(t) ~= "table" then return end
            t[schluessel] = an and true or false
            if type(G.Aufbauen) == "function" then G.Aufbauen() end
        end
        local z = F.Spalten(inhalt, 3)
        F.Haken(z[1], "Gruppe allein zeigen",
            function() return Zeigt("allein") end,
            function(w) Stellt("allein", w) end)
        F.Haken(z[2], "Gruppe in der 5er-Gruppe",
            function() return Zeigt("inGruppe") end,
            function(w) Stellt("inGruppe", w) end)
        -- Darunter, in der mittleren Spalte (0.153.0): der Reiter.
        if type(G.ReiterStellen) == "function" then
            F.Haken(z[2], "Gruppe mit Reiter",
                function() return G.ReiterAn() end,
                function(w) G.ReiterStellen(w and true or false) end)
        end
        F.Haken(z[3], "Gruppe im Schlachtzug",
            function() return Zeigt("imRaid") end,
            function(w) Stellt("imRaid", w) end)
    end

    -- Das Ziel des Mitglieds (0.16.0). AUF DIESER LASCHE: ob an jedem
    -- Gruppenknopf noch ein kleiner Knopf hängt und an welcher Seite,
    -- ist eine Frage der Anordnung der Gruppe. Wie EIN Zielknopf
    -- aussieht, steht unter dem Unitframe "Ziel des Mitglieds".
    local Zg = S.rahmen.gruppenziel
    if not (type(Zg) == "table" and type(Zg.Stellen) == "function") then
        return
    end

    F.Ueberschrift(inhalt, "Ziel des Mitglieds")

    F.Haken(inhalt, "Ziel jedes Mitglieds zeigen",
        function() return Zg.An() end,
        function(wert) Zg.Stellen("an", wert and true or false) end)

    local z2 = F.Spalten(inhalt, 3)
    F.Liste(z2[1], "Seite",
        function()
            local liste = {}
            for i, s in ipairs(Zg.SEITEN_FOLGE or {}) do
                liste[i] = {wert = s, text = SEITE_NAME[s] or s}
            end
            return liste
        end,
        function() return Zg.Seite() end,
        function(wert) Zg.Stellen("seite", wert) end)
    F.Regler(z2[2], "Versatz waagerecht", -(Zg.VERSATZ_MAX or 200), Zg.VERSATZ_MAX or 200, 1,
        function() return Zg.Einstellung()["versatzX"] or 0 end,
        function(w) Zg.Stellen("versatzX", w) end)
    F.Regler(z2[3], "Versatz senkrecht", -(Zg.VERSATZ_MAX or 200), Zg.VERSATZ_MAX or 200, 1,
        function() return Zg.Einstellung()["versatzY"] or 0 end,
        function(w) Zg.Stellen("versatzY", w) end)

    F.Hinweis(inhalt, "Aussehen, Maße, Indikatoren und Klickbelegung"
        .. " stehen unter dem Unitframe \""
        .. (F.RAHMEN_NAME["gruppenziel"] or "gruppenziel")
        .. "\". Ohne Ziel kein Unitframe; im Kampf entsteht keines.")
end)

-------------------------------------------------
-- Seite "Rahmen" (0.31.0)
--
-- Gefragt war: "gibt es für jeden Frametyp eine Abschaltmoeglichkeit?"
-- Die Antwort war nein, und zwar ungleichmaessig: "an" und "blizzAus"
-- standen je Einzelrahmen in den Vorgaben, wurden von
-- Rahmen/Charakter gelesen -- und von NIEMANDEM geschrieben. Eine
-- Einstellung, die alles kann ausser bedient werden, ist dieselbe
-- Sorte Fehler wie die Schnittstelle, die etwas annimmt und es nie
-- ruft (Regel 18).
--
-- KEINE RAHMENAUSWAHL OBEN. Die Seite gilt für alle fünf auf einmal
-- -- ein Rahmenwaehler, unter dem ein Haken für einen ANDEREN Rahmen
-- steht, wären zwei Wahrheiten über dieselbe Frage (Regel 14).
-- Dasselbe Argument wie bei "Anordnen".
--
-- DAS ZIEL DES MITGLIEDS STEHT HIER NICHT. Sein Haken sitzt auf der
-- Seite "Gruppe", wo auch Seite und Versatz stehen -- ein zweiter
-- Haken für denselben Wert wäre genau das, was Regel 14 verbietet.
-- Der Hinweis unten sagt, wo er zu finden ist.
-------------------------------------------------
-- ZWEI LASCHEN SEIT 0.135.0: "Anzeigen" und "Skalierung". Verlangt, mit
-- Bild dieser Seite: "dann bitte alle Skalierungen hierher legen". An
-- die fuenf Zeilen angehaengt haetten sie nicht gepasst (die Seite
-- stand bei 404 von 440), und Gruppe, Tanks und die eigenen Fenster
-- haben hier keine Zeile. Darum eine eigene Lasche, auf der JEDE
-- Skalierung steht -- und an den alten Stellen keine mehr.
F.LASCHENFOLGE.rahmen = {"zeigen", "boss", "skalierung"}
F.Seite("rahmen", "Unitframes", "Welche Unitframes Sana zeigt, ob Blizzards"
    .. " eigene dabei verschwinden, und wie groß jedes ist.", function(inhalt)
    F.Laschenseite(inhalt, "rahmen")
end)

F.Lasche("rahmen", "zeigen", "Anzeigen", function(inhalt)
    local E = S.rahmen and S.rahmen.charakter
    if type(E) ~= "table" or type(E.Umschalten) ~= "function" then
        F.Hinweis(inhalt, "|cffff4040Die Einzelrahmen sind auf diesem"
            .. " Stand nicht zu haben.|r")
        return
    end

    F.Ueberschrift(inhalt, "Einzelne Unitframes")

    for _, eintrag in ipairs(E.RAHMEN or {}) do
        local schluessel = eintrag.schluessel
        local zeile = F.Spalten(inhalt, 2)
        local name = F.RAHMEN_NAME[schluessel] or schluessel
        local zeigen = F.Haken(zeile[1], name,
            function() return E.An(schluessel) end,
            function(wert) E.Umschalten(schluessel, wert) end)
        F.Info(zeigen, "Unitframe zeigen", nil, name)
        F.Haken(zeile[2], "Blizzards Unitframe aus",
            function() return E.BlizzAus(schluessel) end,
            function(wert) E.BlizzUmschalten(schluessel, wert) end)
    end

    F.Trenner(inhalt)

    local knoepfe = F.Spalten(inhalt, 2)
    F.Knopf(knoepfe[1], "Neu herstellen", function()
        W.Gelingt(E.Aufbauen)
        F.Alles(inhalt)
    end)
    F.Knopf(knoepfe[2], "In die Bildmitte", function()
        W.Gelingt(E.Zuruecksetzen)
        F.Alles(inhalt)
    end)

    F.Hinweis(inhalt, "Das Ziel des Mitglieds steht auf der Seite"
        .. " \"Gruppe\". Blizzards Unitframes gehen über einen"
        .. " Zustandstreiber weg, nicht per Hide -- im Kampf holt "
        .. S.NAME .. " es nach.")
end)

-------------------------------------------------
-- Lasche "Skalierung": JEDE Skalierung an einem Ort (0.135.0)
--
-- Oben die gemeinsame (Kern/Skala, Sk.Stellen), darunter die eigene
-- jedes Unitframes (Sk.EigenStellen) in einem Raster aus drei Spalten:
-- die fuenf Einzelrahmen, die drei Gruppenfenster, und die eigenen
-- Fenster ueber eine Auswahl -- ihre Zahl ist offen, eine Reihe je
-- Fenster liesse sich nicht bemessen.
--
-- WIRKSAM ist das Produkt: gemeinsam mal eigen.
-------------------------------------------------
-- DIE BOSSRAHMEN (0.137.0, Rahmen/Boss.lua).
F.Lasche("rahmen", "boss", "Bosse", function(inhalt)
    local Bo = S.rahmen and S.rahmen.boss
    if type(Bo) ~= "table" or type(Bo.Stellen) ~= "function" then
        F.Hinweis(inhalt, "|cffff4040Die Bossrahmen sind auf diesem"
            .. " Stand nicht zu haben.|r")
        return
    end
    local function Lesen(schluessel, sonst)
        local wert = Bo.Einstellung()[schluessel]
        if wert == nil then return sonst end
        return wert
    end

    F.Ueberschrift(inhalt, "Bossrahmen")
    local a = F.Spalten(inhalt, 2)
    F.Haken(a[1], "Bosse zeigen",
        function() return Lesen("an", false) end,
        function(wert)
            Bo.Stellen("an", wert and true or false)
            -- DIE SPERREN DARUNTER HAENGEN AN DIESEM HAKEN (0.138.1).
            -- Gemeldet mit Bild: "Bosse zeigen" angehakt, die drei
            -- anderen blieben grau. Eine Sperre wird beim Auffrischen
            -- bewertet (F.Sperren), und das loeste hier niemand aus --
            -- erst der Wechsel auf eine andere SEITE und zurueck (ein
            -- Laschenwechsel frischt nicht auf).
            F.Alles(inhalt)
        end)
    local blizz = F.Haken(a[2], "Blizzards Bossrahmen aus",
        function() return Lesen("blizzAus", true) end,
        function(wert) Bo.Stellen("blizzAus", wert and true or false) end)
    local function Aus() return not Lesen("an", false) end
    F.Sperren(blizz, Aus)

    F.Ueberschrift(inhalt, "Anordnung")
    local b = F.Spalten(inhalt, 2)
    local senkrecht = F.Haken(b[1], "Bosse senkrecht anordnen",
        function() return Lesen("senkrecht", true) end,
        function(wert) Bo.Stellen("senkrecht", wert and true or false) end)
    local abstand = F.Regler(b[2], "Abstand der Bosse",
        Bo.GRENZEN["abstand"][1], Bo.GRENZEN["abstand"][2], 1,
        function() return Lesen("abstand", 6) end,
        function(wert) Bo.Stellen("abstand", wert) end)
    F.Sperren(senkrecht, Aus)
    F.Sperren(abstand, Aus)

    -- DIE EIGENE VORSCHAU (0.159.0), nicht gespeichert: nach dem
    -- Neuladen und mit Kampfbeginn ist sie aus.
    F.Ueberschrift(inhalt, "Vorschau")
    local vorschau = F.Haken(inhalt, "Vorschau der Bosse",
        function() return Bo.VorschauGewollt() end,
        function(wert) Bo.VorschauStellen(wert and true or false) end)
    F.Sperren(vorschau, Aus)

    F.Hinweis(inhalt, "Bis zu fünf Bosse, jeder an seinem festen Platz."
        .. " Aussehen, Maße, Indikatoren und Klickbelegung stehen unter"
        .. " dem Unitframe \"" .. (F.RAHMEN_NAME["boss"] or "boss")
        .. "\"; anfangs erbt es alles vom Ziel. Die Vorschau zeigt"
        .. " alle fünf Plätze mit dem Reiter \"Bosse\" zum Einrichten"
        .. " und Verschieben; mit Kampfbeginn endet sie.")
end)

F.Lasche("rahmen", "skalierung", "Skalierung", function(inhalt)
    local Sk = S.kern.skala
    if type(Sk) ~= "table" or type(Sk.EigenStellen) ~= "function"
        or type(Sk.Stellen) ~= "function" then
        F.Hinweis(inhalt, "|cffff4040Die Skalierung ist auf diesem Stand"
            .. " nicht zu haben.|r")
        return
    end
    -- Ein Regler fuer die eigene Skalierung EINES Unitframes, mit dem
    -- Namen des Unitframes als Beschriftung und einem Hinweistext, den
    -- sich alle teilen.
    local function Eigen(fach, text, name)
        local halter = F.Regler(fach, text, Sk.MIN, Sk.MAX, Sk.SCHRITT,
            function() return Sk.Eigen(name) end,
            function(wert) Sk.EigenStellen(name, wert) end)
        F.Info(halter, "Eigene Skalierung", nil, text)
        halter.sanaSkalaName = name
        return halter
    end

    F.Ueberschrift(inhalt, "Alle Unitframes gemeinsam")
    local g = F.Spalten(inhalt, 3)
    F.Regler(g[1], "Skalierung aller Unitframes", Sk.MIN, Sk.MAX, Sk.SCHRITT,
        function() return Sk.Jetzt() end,
        function(wert) Sk.Stellen(wert) end)
    -- Die Beschriftung ist eine FUNKTION, damit der gerechnete
    -- Vorschlag auf dem Knopf steht und nicht erst nach dem Klick.
    F.Knopf(g[2], function()
        return "Empfohlen: " .. string.format("%.2f", Sk.Vorschlag())
    end, function()
        Sk.Empfohlen()
        F.Alles(inhalt)
    end)

    F.Ueberschrift(inhalt, "Einzelne Unitframes")
    local E = S.rahmen and S.rahmen.charakter
    local einzel = (type(E) == "table" and type(E.RAHMEN) == "table")
        and E.RAHMEN or {}
    local zeile = nil
    for i, eintrag in ipairs(einzel) do
        local spalte = (i - 1) % 3 + 1
        if spalte == 1 then zeile = F.Spalten(inhalt, 3) end
        Eigen(zeile[spalte],
            F.RAHMEN_NAME[eintrag.schluessel] or eintrag.schluessel,
            eintrag.name)
    end
    -- Die Bosse (0.137.0) auf dem naechsten freien Platz des Rasters.
    if type(S.rahmen and S.rahmen.boss) == "table" then
        local spalte = #einzel % 3 + 1
        if spalte == 1 or not zeile then zeile = F.Spalten(inhalt, 3) end
        Eigen(zeile[spalte], F.RAHMEN_NAME["boss"], "Bosse")
    end

    F.Ueberschrift(inhalt, "Gruppenfenster")
    local f = F.Spalten(inhalt, 3)
    Eigen(f[1], "Gruppe und Schlachtzug", "Gruppe")
    Eigen(f[2], F.RAHMEN_NAME["gruppentanks"], "Tanks")
    Eigen(f[3], F.RAHMEN_NAME["gruppenbegleiter"], "Gruppenbegleiter")

    -- Die eigenen Fenster: eine Auswahl und EIN Regler.
    local Eg = S.rahmen and S.rahmen.eigen
    if type(Eg) == "table" and type(Eg.Liste) == "function" then
        local wahl = nil
        local function Jetzt()
            local e = wahl and Eg.Finden(wahl) or nil
            if not e then
                e = Eg.Liste()[1]
                wahl = e and e["kennung"] or nil
            end
            return e
        end
        F.Ueberschrift(inhalt, "Eigene Fenster")
        local w = F.Spalten(inhalt, 3)
        local liste = F.Liste(w[1], "Eigenes Fenster",
            function()
                local t = {}
                for _, e in ipairs(Eg.Liste()) do
                    t[#t + 1] = {wert = e["kennung"], text = tostring(e["name"])}
                end
                return t
            end,
            function() local e = Jetzt() return e and e["kennung"] or nil end,
            function(wert) wahl = wert F.Alles(inhalt) end)
        local regler = F.Regler(w[2], "Skalierung des Fensters",
            Sk.MIN, Sk.MAX, Sk.SCHRITT,
            function() local e = Jetzt() return e and Sk.Eigen(e["kennung"]) or 1 end,
            function(wert)
                local e = Jetzt()
                if e then Sk.EigenStellen(e["kennung"], wert) end
            end)
        local function Keines() return Jetzt() == nil end
        F.Sperren(liste, Keines)
        F.Sperren(regler, Keines)
    end

    F.Hinweis(inhalt, "Die Größe eines Unitframes ist die gemeinsame"
        .. " Skalierung mal seine eigene; 1.00 heißt: wie alle anderen."
        .. " Gelegte Unitframes bleiben liegen. Im Kampf wirkt eine"
        .. " Änderung erst danach.")
end)

-------------------------------------------------
-- Seite "Profile" (0.32.0), ZWEI LASCHEN SEIT 0.38.0
--
-- KEINE RAHMENAUSWAHL: ein Profil umfasst ALLE Rahmen. Ein
-- Rahmenwaehler darüber wäre eine zweite Wahrheit über dieselbe
-- Frage (Regel 14), genau wie bei "Anordnen" und "Rahmen".
--
-- WARUM ZWEI LASCHEN UND KEINE ELFTE SEITE: es gibt seit 0.38.0 zwei
-- Arten Profil -- den Einstellungssatz und die Klickbelegung --, und
-- beide beantworten dieselbe Frage ("welcher Satz gilt für diesen
-- Charakter") für zwei verschiedene Dinge. Eine eigene Seite in der
-- Leiste wäre der Weg zurück zu den zwölf Seiten, die 0.34.0 gerade
-- auf zehn gebracht hat; untereinander auf EINER Seite gingen sie
-- nicht, denn 440 Einheiten tragen die beiden Abschnitte nicht. Die
-- Laschen sind dieselbe Antwort wie bei "Aussehen".
--
-- BEIDE WECHSEL WIRKEN SOFORT (das Einstellungsprofil seit 0.147.0),
-- im Kampf nach dem Kampf. Beide Laschen sagen es.
-------------------------------------------------
F.Seite("profile", "Profile", "Einstellungssätze und Klickbelegungen --"
    .. " je Charakter einer, und der Weg nach draußen.", function(inhalt)
    F.Laschenseite(inhalt, "profile")
end)

F.Lasche("profile", "einstellungen", "Einstellungen", function(inhalt)
    local P = S.kern.profil
    if type(P) ~= "table" or type(P.Namen) ~= "function" then
        F.Hinweis(inhalt, "|cffff4040Die Profile sind auf diesem Stand"
            .. " nicht zu haben.|r")
        return
    end

    -- Was zuletzt getippt oder geholt wurde. Lokal und nicht in
    -- SanaDB: ein halb getippter Name und eine Kette im Feld sind
    -- nichts, was ein Profil ueberdauern soll.
    local name = ""
    local kette = ""
    local meldung = ""
    local kettenfeld

    -------------------------------------------------
    -- DAS PRESET, GANZ OBEN (0.81.0). Verlangt: "innerhalb der
    -- Profile einen Preset-Schalter ... damit können sich neue
    -- Anwender erstmal das Preset laden, um etwas Brauchbares an der
    -- Hand zu haben". Oben, weil es das Erste ist, was ein neuer
    -- Anwender hier sucht.
    --
    -- NUR, WENN EINES MITGELIEFERT IST: ein Knopf, der "kein Preset"
    -- meldet, waere eine Zeile, die nichts kann.
    -------------------------------------------------
    if type(P.Preset) == "function" and P.Preset() then
        F.Ueberschrift(inhalt, "Preset")
        local pr = F.Spalten(inhalt, 2)
        F.Knopf(pr[1], "Preset laden", function()
            local neu, grund = P.PresetLaden()
            if neu and not grund then
                meldung = "Preset geladen als Profil \"" .. tostring(neu)
                    .. "\". Das bisherige Profil bleibt erhalten."
            elseif neu then
                meldung = "Preset angelegt als \"" .. tostring(neu)
                    .. "\", aber nicht gewählt: " .. tostring(grund)
            else
                meldung = "Kein Preset: " .. tostring(grund)
            end
            F.Alles(inhalt)
        end)
        F.Hinweis(pr[2], function()
            local i = P.Preset()
            return ((i and i.eigen) and "Das eigene Preset" or "Das mitgelieferte Anfangsprofil")
                .. ((i and i.stand) and (" (Stand " .. i.stand .. ")") or "")
                .. ". Wird als neues Profil angelegt."
        end)
        F.Trenner(inhalt)
    end

    -- DIE SPRACHE STAND BIS 0.153 HIER. Sie gilt fürs Konto und nicht
    -- für ein Profil und steht seit 0.154.0 auf der Seite
    -- "Einstellungen" (Oberflaeche/Modulseiten.lua).

    F.Ueberschrift(inhalt, "Profil wählen")

    F.Liste(inhalt, "Aktiv",
        function()
            local e = {}
            for i, n in ipairs(P.Namen()) do
                local nutzer = P.Nutzer(n)
                e[i] = {wert = n, text = n
                    .. (#nutzer > 0 and (" (" .. #nutzer .. ")") or "")}
            end
            return e
        end,
        function() return P.Aktiv() end,
        function(wert)
            local ok, grund = P.Wechseln(wert)
            meldung = ok and ("Profil \"" .. tostring(wert) .. "\": "
                    .. tostring(grund))
                or ("Geht nicht: " .. tostring(grund))
            F.Alles(inhalt)
        end)

    -- F.Kette und nicht F.Feld: ein Profilname ist frei zu tippen,
    -- und F.Feld fällt ohne Blizzard-Vorlage auf einen Knopf zurück,
    -- der durch Vorschläge schaltet. In der kargen Welt war damit
    -- kein Profil anzulegen -- gemessen, nicht vermutet.
    local namensfeld
    namensfeld = F.Kette(inhalt, "Name", function() return name end,
        function(wert) name = tostring(wert or "") end)

    local reihe = F.Spalten(inhalt, 2)
    -- DEN NAMEN AUS DEM FELD HOLEN, nicht aus der Merkvariablen: wer
    -- tippt und dann gleich den Knopf drueckt, hat kein Enter
    -- gedrückt -- und ohne Enter hat die Variable den alten Wert.
    local function Name()
        if namensfeld then
            local w = namensfeld.Text()
            if type(w) == "string" and w ~= "" then return w end
        end
        return name
    end
    local function NamenLeeren()
        name = ""
        if namensfeld then namensfeld.Setzen("") end
    end

    F.Knopf(reihe[1], "Neu", function()
        local ok, grund = P.Neu(Name())
        meldung = ok and ("Angelegt: " .. tostring(grund))
            or ("Geht nicht: " .. tostring(grund))
        if ok then NamenLeeren() end
        F.Alles(inhalt)
    end)
    F.Knopf(reihe[2], "Kopie des aktiven", function()
        local ok, grund = P.Neu(Name(), P.Aktiv())
        meldung = ok and ("Kopiert nach: " .. tostring(grund))
            or ("Geht nicht: " .. tostring(grund))
        if ok then NamenLeeren() end
        F.Alles(inhalt)
    end)
    F.Trenner(inhalt)
    -- LÖSCHEN, EXPORT UND IMPORT MIT EINER AUSWAHL (0.148.0). Verlangt:
    -- "dann bitte diese Liste auch als Auswahlliste für die Auswahl der
    -- zu löschenden oder exportierenden Profile". Bis dahin löschte der
    -- Knopf, was im Namensfeld stand, und exportiert wurde immer das
    -- aktive. Das Namensfeld gehört jetzt nur noch "Neu" und "Kopie".
    --
    -- DIE AUSWAHL IST NICHT DAS AKTIVE PROFIL: sie wechselt nichts. Sie
    -- steht am Anfang auf dem aktiven (das ist, was man am ehesten
    -- exportiert) und fällt dorthin zurück, wenn es das Gewählte nicht
    -- mehr gibt.
    F.Ueberschrift(inhalt, "Löschen, Export und Import")

    -- Die Meldungszeile ganz unten, vorwärts genannt: der Export
    -- frischt NUR sie auf -- ein F.Alles nähme der Kette die Markierung.
    local meldezeile
    local auswahl = nil
    local function Auswahl()
        if type(auswahl) == "string" and P.Vorhanden(auswahl) then return auswahl end
        auswahl = nil
        return P.Aktiv()
    end
    F.Liste(inhalt, "Profil für Löschen und Export",
        function()
            local e = {}
            for i, n in ipairs(P.Namen()) do
                local nutzer = P.Nutzer(n)
                e[i] = {wert = n, text = n
                    .. (#nutzer > 0 and (" (" .. #nutzer .. ")") or "")}
            end
            return e
        end,
        function() return Auswahl() end,
        function(wert)
            auswahl = wert
            meldung = ""
            F.Alles(inhalt)
        end)

    local reihe2 = F.Spalten(inhalt, 3)
    F.Knopf(reihe2[1], W.Clienttext("DELETE", "Löschen"), function()
        local wunsch = Auswahl()
        local ok, grund = P.Loeschen(wunsch)
        if not ok and grund == "das aktive Profil bleibt" then
            grund = "das aktive Profil bleibt -- erst oben ein anderes wählen"
        end
        meldung = ok and ("Gelöscht: " .. tostring(grund))
            or ("Geht nicht: " .. tostring(grund))
        if ok then auswahl = nil end
        F.Alles(inhalt)
    end)
    F.Knopf(reihe2[2], "Exportieren", function()
        local wunsch = Auswahl()
        local k, grund = P.Exportieren(wunsch)
        if type(k) == "string" then
            kette = k
            meldung = "Profil \"" .. tostring(wunsch)
                .. "\": Kette steht unten -- Strg+C kopiert sie."
            if kettenfeld then
                kettenfeld.Setzen(kette)
                kettenfeld.Markieren()
            end
        else
            kette = ""
            meldung = "Kein Export: " .. tostring(grund)
            if kettenfeld then kettenfeld.Setzen("") end
        end
        if type(meldezeile) == "table" and type(meldezeile.Auffrischen) == "function" then
            W.Gelingt(meldezeile.Auffrischen)
        end
    end)
    F.Knopf(reihe2[3], "Importieren", function()
        local roh = kettenfeld and kettenfeld.Text() or kette
        local neu, grund = P.Einfuegen(roh)
        if neu then
            meldung = "Eingefügt als Profil \"" .. tostring(neu)
                .. "\" -- oben wählen."
            kette = ""
            if kettenfeld then kettenfeld.Setzen("") end
        else
            meldung = "Kein Import: " .. tostring(grund)
        end
        F.Alles(inhalt)
    end)

    -- SECHS ZEILEN (0.148.1): man sieht, dass eine Kette darin steht.
    kettenfeld = F.Kette(inhalt, nil,
        function() return kette end,
        function(wert) kette = tostring(wert or "") end, nil, 6)

    meldezeile = F.Hinweis(inhalt, function()
        if meldung ~= "" then return "|cff66ff66" .. meldung .. "|r" end
        if not P.Kann() then
            return "|cffff4040Dieser Client kann Import und Export nicht"
                .. " (C_EncodingUtil fehlt).|r"
        end
        -- DASS DIE KLICKBELEGUNG NICHT MITWANDERT, gehört hierher
        -- und nicht nur in die andere Lasche: wer ein fremdes Profil
        -- einfügt und seine Tasten behält, soll den Satz GELESEN
        -- haben, bevor er ihn sucht.
        return "Ein Profil umfasst alle Einstellungen -- NICHT die"
            .. " Klickbelegung, die steht in der Lasche daneben. Der"
            .. " Wechsel wirkt sofort, im Kampf nach dem Kampf."
            .. " Eingefügt wird immer als NEUES Profil."
    end)
end)

-------------------------------------------------
-- Lasche "Klickzauber": die Klickprofile (0.38.0)
--
-- DASSELBE BILD WIE NEBENAN, und das ist Absicht: Liste oben, Name,
-- drei Knöpfe. Wer die Einstellungsprofile bedienen kann, kann auch
-- diese -- eine zweite Bedienart für dieselbe Sache wäre eine zweite
-- Sache zu lernen.
--
-- OHNE IMPORT UND EXPORT. Die Ketten der Einstellungsprofile tragen
-- die Klickbelegung ohnehin mit (es ist dieselbe Datenbank), und
-- zwischen den eigenen Charakteren braucht es sie nicht: die
-- Klickprofile liegen accountweit, jeder Charakter wählt aus
-- denselben. Ein zweites Kettenpaar hier wäre Arbeit für einen Fall,
-- den niemand genannt hat.
-------------------------------------------------
F.Lasche("profile", "klick", "Klickzauber", function(inhalt)
    local Kp = S.kern.klickprofil
    if type(Kp) ~= "table" or type(Kp.Namen) ~= "function" then
        F.Hinweis(inhalt, "|cffff4040Die Klickprofile sind auf diesem"
            .. " Stand nicht zu haben.|r")
        return
    end

    local name = ""
    local meldung = ""

    F.Ueberschrift(inhalt, "Klickprofil wählen")

    F.Liste(inhalt, "Aktiv",
        function()
            local e = {}
            for i, n in ipairs(Kp.Namen()) do
                local nutzer = Kp.Nutzer(n)
                e[i] = {wert = n, text = n
                    .. (#nutzer > 0 and (" (" .. #nutzer .. ")") or "")}
            end
            return e
        end,
        function() return Kp.Aktiv() end,
        function(wert)
            local ok, grund = Kp.Wechseln(wert)
            meldung = ok and ("Klickprofil \"" .. tostring(wert) .. "\": "
                    .. tostring(grund))
                or ("Geht nicht: " .. tostring(grund))
            F.Alles(inhalt)
        end)

    -- F.Kette und nicht F.Feld, aus demselben Grund wie nebenan: ein
    -- Name ist frei zu tippen, und F.Feld fällt ohne Blizzard-Vorlage
    -- auf einen Knopf zurück, der durch Vorschläge schaltet.
    local namensfeld
    namensfeld = F.Kette(inhalt, "Name", function() return name end,
        function(wert) name = tostring(wert or "") end)

    local function Name()
        -- AUS DEM FELD und nicht aus der Merkvariablen: wer tippt und
        -- gleich den Knopf drückt, hat kein Enter gedrückt.
        if namensfeld then
            local w = namensfeld.Text()
            if type(w) == "string" and w ~= "" then return w end
        end
        return name
    end
    local function NamenLeeren()
        name = ""
        if namensfeld then namensfeld.Setzen("") end
    end

    local reihe = F.Spalten(inhalt, 3)
    F.Knopf(reihe[1], "Neu", function()
        local ok, grund = Kp.Neu(Name())
        -- "mit den zwei Vorgabezeilen" steht dabei, weil "Neu" sonst
        -- "leer" verspricht -- und eine leere Belegung wählt nicht
        -- einmal den Charakter aus.
        meldung = ok and ("Angelegt: " .. tostring(grund)
                .. " (Auswählen und Menü wie beim Standard)")
            or ("Geht nicht: " .. tostring(grund))
        if ok then NamenLeeren() end
        F.Alles(inhalt)
    end)
    F.Knopf(reihe[2], "Kopie des aktiven", function()
        local ok, grund = Kp.Neu(Name(), Kp.Aktiv())
        meldung = ok and ("Kopiert nach: " .. tostring(grund))
            or ("Geht nicht: " .. tostring(grund))
        if ok then NamenLeeren() end
        F.Alles(inhalt)
    end)
    F.Knopf(reihe[3], W.Clienttext("DELETE", "Löschen"), function()
        -- GELOESCHT WIRD, WAS IM NAMENSFELD STEHT -- dieselbe
        -- Vorsicht wie nebenan: die Liste zeigt das AKTIVE, und einen
        -- Knopf, der das Gewählte löscht, trifft man versehentlich.
        local ok, grund = Kp.Loeschen(Name())
        meldung = ok and ("Gelöscht: " .. tostring(grund))
            or ("Geht nicht: " .. tostring(grund))
        if ok then NamenLeeren() end
        F.Alles(inhalt)
    end)

    F.Hinweis(inhalt, function()
        if meldung ~= "" then return "|cff66ff66" .. meldung .. "|r" end
        return "Ein Klickprofil ist die Belegung ALLER sechs Unitframes."
            .. " Der Wechsel wirkt sofort (im Kampf nach dem Kampf) --"
            .. " belegt wird auf der Seite |cff66ccffKlickzauber|r."
    end)
end)

-------------------------------------------------
-- Lasche "Nach Ort" (0.149.0): je Ort ein Profil, und -- experimentell
-- -- Fenster anderer Addons ausblenden. Die Sache selbst steht in
-- Kern/Ortsprofil.lua; hier nur die Bedienung.
--
-- ZWEI SPALTEN ZU DREI: sechs Orte, links Welt/Dungeon/Schlachtzug,
-- rechts Schlachtfeld/Arena/Szenario.
-------------------------------------------------
F.ORT_NAME = {["welt"] = "Offene Welt", ["dungeon"] = "Dungeon",
    ["schlachtzug"] = "Schlachtzug", ["schlachtfeld"] = "Schlachtfeld",
    ["arena"] = "Arena", ["szenario"] = "Szenario"}
F.ORT_WO = {["instanzen"] = "In allen Instanzen",
    ["pve"] = "In Dungeons und Schlachtzügen",
    ["schlachtzug"] = "Nur in Schlachtzügen"}
F.ORT_KEINS = "(nicht wechseln)"

F.Lasche("profile", "orte", "Nach Ort", function(inhalt)
    local O = S.kern.ortsprofil
    local P = S.kern.profil
    if type(O) ~= "table" or type(P) ~= "table" or type(O.Ablage) ~= "function" then
        F.Hinweis(inhalt, "|cffff4040Das Profil nach Ort ist auf diesem"
            .. " Stand nicht zu haben.|r")
        return
    end
    local function Ablage() return O.Ablage() or {} end
    local function Aus() return not O.An() end

    F.Ueberschrift(inhalt, "Profil nach Ort")
    F.Haken(inhalt, "Profil nach Ort wechseln",
        function() return O.An() end,
        function(wert)
            O.AnStellen(wert and true or false)
            F.Alles(inhalt)
        end)

    local KEINS = "\1keins"
    local function OrtListe(fach, ort)
        local l = F.Liste(fach, F.ORT_NAME[ort],
            function()
                local e = {{wert = KEINS, text = F.ORT_KEINS}}
                for _, n in ipairs(P.Namen()) do e[#e + 1] = {wert = n, text = n} end
                return e
            end,
            function() return O.Regel(ort) or KEINS end,
            function(wert)
                O.RegelStellen(ort, (wert ~= KEINS) and wert or nil)
                F.Alles(inhalt)
            end)
        F.Sperren(l, Aus)
        return l
    end
    for zeile = 1, 3 do
        local sp = F.Spalten(inhalt, 2)
        OrtListe(sp[1], O.ORTE[zeile])
        OrtListe(sp[2], O.ORTE[zeile + 3])
    end

    -- ZWEI ZEILEN: die erste wechselt mit dem Ort (und wird nach
    -- Muster übersetzt), die zweite steht fest.
    F.Hinweis(inhalt, function()
        O.Aufraeumen()
        local ort = O.Ort()
        local text = "Du bist hier: " .. Lz(ort and F.ORT_NAME[ort] or "?") .. "."
        local zurueck = Ablage().zurueck
        if zurueck then
            text = text .. " Beim Verlassen zurück auf: " .. tostring(zurueck) .. "."
        end
        return text
    end)
    F.Hinweis(inhalt, "Gewechselt wird beim Betreten eines Ortes, im Kampf nach dem Kampf. Ein Ort ohne Regel ändert nichts -- wer durch eine Regel gewechselt hat, bekommt dort sein vorheriges Profil zurück.")

    F.Trenner(inhalt)
    F.Ueberschrift(inhalt, "Fenster ausblenden (experimentell)")
    local function RahmenAus() return Ablage().rahmenAn ~= true end
    local sp = F.Spalten(inhalt, 2)
    F.Haken(sp[1], "Fenster ausblenden",
        function() return Ablage().rahmenAn == true end,
        function(wert)
            O.RahmenAnStellen(wert and true or false)
            F.Alles(inhalt)
        end)
    local wo = F.Liste(sp[2], "Ausblenden",
        function()
            local e = {}
            for _, w in ipairs(O.WO) do e[#e + 1] = {wert = w, text = F.ORT_WO[w]} end
            return e
        end,
        function() return Ablage().rahmenWo or O.WO[1] end,
        function(wert) O.WoStellen(wert) F.Alles(inhalt) end)
    F.Sperren(wo, RahmenAus)
    local namen = F.Kette(inhalt, "Rahmennamen",
        function() return Ablage().rahmen or "" end,
        function(wert) O.RahmenStellen(tostring(wert or "")) F.Alles(inhalt) end)
    F.Sperren(namen, RahmenAus)

    -- Was mit den eingetragenen Namen ist -- immer eine Auskunft, nie
    -- eine leere Zeile.
    F.Hinweis(inhalt, function()
        local namen = O.Namen(Ablage().rahmen)
        if #namen == 0 then return "Noch kein Fenster eingetragen." end
        local teile = {}
        for _, name in ipairs(namen) do
            local f, grund = O.Rahmen(name)
            if not f then teile[#teile + 1] = name .. " (" .. Lz(tostring(grund)) .. ")" end
        end
        if #teile == 0 then return "Alle eingetragenen Fenster gefunden." end
        return "|cffff8040Nicht zu verstecken: " .. table.concat(teile, ", ") .. "|r"
    end)
    F.Hinweis(inhalt, "|cffffd100Experimentell.|r Die Namen der Fenster zeigt /fstack; mehrere durch Komma trennen. Ein anderes Addon lässt sich nicht abschalten -- nur sein Fenster wird versteckt, es läuft weiter. Manche Addons zeigen ihr Fenster von selbst wieder; geschützte Fenster lassen sich im Kampf nicht stellen.")
end)

-------------------------------------------------
-- DIE SEITE "Aussehen" GIBT ES SEIT 0.78.0 NICHT MEHR.
--
-- Sie trug zuletzt EINEN Regler: den Eckradius. Alles andere war
-- ueber die Fassungen in den Designer gewandert (Lebensbalken 0.54.0,
-- Knopfgrund, Rand und Schatten mit dem Kasten-Indikator). Verlangt:
-- "Der Navigationspunkt Aussehen enthaelt nur noch ein Objekt, wo
-- passt das am besten hin?" -- der Eckradius steht jetzt im Designer
-- neben der Lupe, unter Breite und Hoehe (Oberflaeche/Designer.lua).
--
-- DER ABSCHNITT "aussehen" BLEIBT (Kern/Speicher.lua), und er bleibt
-- erbbar: nur der Ort des Reglers hat sich geaendert.
--
-- F.Laschenseite und F.Lasche bleiben ebenfalls -- die Profilseite
-- nutzt sie.
-------------------------------------------------

-------------------------------------------------
-- Seite "Klickzauber"
--
-- JE RAHMEN, wie "Aussehen": derselbe Abschnitt, dieselbe GETEILTE
-- Rahmenwahl (F.Rahmen). Bei jedem
-- Zugriff wird sie neu gefragt und nie gemerkt -- die Auswahl oben
-- kann dazwischen gewechselt haben.
--
-- WARUM FESTE ZEILENPLÄTZE UND KEIN NEUBAU
-- ========================================
-- Die Liste ändert ihre Länge, die Seite aber kennt kein Abräumen:
-- F.Spalten und Einhängen hängen an und rücken inhalt._sanaY weiter,
-- es gibt kein Gegenstück. Ein Neubau müsste bei jedem Zeilenwechsel
-- neue Rahmen anlegen -- Rahmen lassen sich in WoW nicht löschen, das
-- wären bei zwanzig Bearbeitungen sechshundert tote Rahmen.
--
-- Darum feste Plätze. Jeder Platz zeigt die Zeile i, wenn es sie
-- gibt, und blendet sich sonst aus.
--
-- SEIT 0.35.0 STEHEN SIE IN EINEM ROLLFACH, UND ES WERDEN SO VIELE,
-- WIE GEBRAUCHT WERDEN
-- ======================================================
-- Bis dahin waren es FÜNF, und wer mehr Zeilen hatte, musste
-- blättern: "weiter (2/3)". Der Nutzer hat beides benannt -- "der
-- Bereich Klickzauber verschwendet massiv viel Platz" und
-- "Scrolldown und Scrollup fehlen".
--
-- Beides hing an derselben Ursache: die SEITE rollte nicht, also
-- musste die Zahl der Plätze fest sein, damit die Höhe gegen die 440
-- messbar blieb. In einem Rollfach ist diese Frage gegenstandslos.
-- Die Plätze werden nachgelegt, wenn die Liste wächst (PlaetzeFuer),
-- und sie bleiben danach stehen -- gebaut wird jeder genau einmal,
-- tote Rahmen entstehen keine. Der Blätterknopf ist ersatzlos weg,
-- und mit ihm der Versatz, das Klemmen und die Falle, dass eine
-- angelegte Zeile unerreichbar war.
--
-- UND DIE SPALTEN SIND UNGLEICH BREIT (F.Spalten mit Gewichten). Bei
-- sechs gleichen Fächern blieben je 105 Einheiten, und in der
-- Spalte mit dem Zaubernamen stand "Blit...". Jetzt hat sie fast das
-- Doppelte, und darüber steht eine Kopfzeile -- bis 0.34.0 sagte
-- nichts, was die drei Auswahlen bedeuten.
-------------------------------------------------
--
-- DIE WERTSPALTE: AUSWAHL ODER FELD, NIE BEIDE (0.13.0)
-- =====================================================
-- Bei art == "zauber" steht in der Wertspalte eine Auswahl mit der
-- Zauberliste des gewählten Rahmens (Z.Zauberliste), nach
-- Fähigkeitsgruppen geteilt. Der LETZTE Eintrag heißt "Kennung
-- eintippen"; wird er gewählt, zeigt DIESE Zeile wieder das Textfeld
-- -- damit eine Kennung belegbar bleibt, die nicht im Zauberbuch
-- steht (Volksfähigkeit, Gegenstandszauber, ein Zauber, den der
-- Client gerade nicht hergibt).
--
-- ZURÜCK ZUR LISTE: in der Art-Spalte "Zauber" ERNEUT wählen. Das
-- setzt den Merker dieser Zeile zurück. Es braucht dafür keinen
-- eigenen Knopf -- die Spalte steht direkt daneben, und ein Knopf
-- mehr wäre eine siebte Spalte in einer Zeile, die bei sechs schon
-- 87 Einheiten je Spalte hat.
--
-- DER MERKER IST ZUSTAND DER OBERFLÄCHE UND GEHÖRT NICHT IN SanaDB --
-- dieselbe Begründung, die 0.12.0 schon für den Blätterversatz und
-- für die Quellwahl hat. Er hängt an der ZEILENTABELLE, nicht an der
-- Zeilennummer: die Nummer verschiebt sich beim Entfernen, die
-- Tabelle behält ihre Identität über das Blättern hinweg. Schwache
-- Schlüssel, damit eine entfernte Zeile den Eintrag mitnimmt.
--
-- Auswahl und Feld liegen in DERSELBEN Spalte ÜBEREINANDER und werden
-- abwechselnd gezeigt. Die Höhe der Reihe ist damit unverändert ZEILE
-- -- zwei Bausteine untereinander hätten die Seite um 32 je Platz
-- wachsen lassen, also auf 590 von 440.
-------------------------------------------------
-- SO VIELE PLAETZE BEIM ERSTEN AUFBAU. Mehr kommen dazu, wenn die
-- Liste länger wird; weniger werden es nie. Acht sind so viele, wie
-- in das Rollfach sichtbar hineinpassen -- wer weniger Zeilen hat,
-- sieht keinen Rollbalken und merkt vom Rollfach nichts.
local KLICK_ZEILEN = 8
local KLICK_HINWEIS = 16    -- Hoehe der Zeile unter einer Belegung, wenn sie steht

-- Die Gewichte der sechs Spalten: Taste, Zusatz, Art, Wert, Tote,
-- Entfernen. Der WERT bekommt mehr als das Doppelte -- dort steht
-- ein Zaubername, in den anderen ein Wort.
-- FUENF SPALTEN SEIT 0.69.0, vorher sechs: Taste und Zusatztaste sind
-- zu EINER geworden, weil der Erfassungsknopf beide zusammen setzt
-- (F.Tastenfang). Die Summe bleibt 22, also aendert sich an der Breite
-- der uebrigen Spalten nichts.
-- SECHS SEIT 0.90.0: der Haken "Max. Rang" je Zeile. Die Summe bleibt
-- 22; Taste und Wert geben je eine Einheit ab, "Tote" ebenfalls.
-- SIEBEN SEIT 0.164.0: der Haken "Stopp" je Zeile. Die Gewichte sind
-- Anteile (F.Spalten teilt durch die Summe); die Summe ist jetzt 24,
-- jede alte Spalte gibt also ein Zwölftel ab.
-- ACHT SEIT 0.168.11: der Haken "Ziel" je Zeile. Die Summe ist 26.
local KLICK_SPALTEN = {5, 3, 6, 2, 3, 2, 2, 3}

-- Was UNTER dem Rollfach noch steht: die Knopfreihe (32 + 8 Stufe)
-- und der Seitenhinweis (24 + 8). Das Rollfach bekommt den Rest.
-- Verrechnet man sich hier, fängt es der Hoehenlauf in
-- Pruefung/voll_dry.lua -- die Seite wäre dann über 440.
-- 76 und nicht 72: vier Einheiten Luft. Mit der genauen Rechnung
-- stand die Seite auf 440 von 440 -- richtig, aber ohne jede
-- Reserve, und die nächste Rundung kippte sie.
--
-- 84 SEIT 0.57.0, UND ZWAR GEMESSEN. Die 24 für den Seitenhinweis
-- galten stillschweigend für EINE Zeile. Er bricht aber um, sobald
-- sein Fach schmal genug ist -- und dann läuft die Seite unten
-- hinaus. Dass das bis 0.56.0 niemandem auffiel, lag an der
-- Attrappe: ihr GetStringHeight hing an der TEXTLAENGE und nicht an
-- der gesetzten Breite, der Umbruch war also gar nicht zu messen.
-- Mit der breitenabhaengigen Fassung meldete der Hoehenlauf die
-- Klickseite sofort mit 460 von 440.
--
-- 84 IST DER WERT AUS DER MESSUNG (Stapelmerker vor und nach den
-- unteren Teilen, in der vollen Welt), nicht aus einer neuen
-- Handrechnung. Richtig wäre, die unteren Teile an den UNTEREN Rand
-- zu hängen statt in den Stapel -- dann braeuchte diese Zahl gar
-- nicht mehr zu stimmen. Das steht als offene Schuld im Changelog;
-- ein nachtraegliches Messen wirkt nicht (siehe RollHoehe unten).
-- 60 SEIT 0.90.1, GEMESSEN: der Hinweis stand doppelt da, und
-- der eine ist weg -- die Liste bekommt seinen Platz. Knopfreihe
-- 24 + 8, Hinweis 16 + 8, dazu vier Einheiten Luft: die Seite steht
-- damit bei 436 von 440.
local KLICK_UNTEN = 114   -- 114 seit 0.106.0: dazu der Regler für das Mausrad (46 + 8)

-- Der Wert des letzten Menüeintrags. EINE ZEICHENKETTE, damit er mit
-- keiner Zauberkennung zusammenfallen kann -- eine Kennung ist immer
-- eine Zahl.
local KLICK_TIPPEN = "tippen"

F.Seite("klick", "Klickzauber", "Welcher Klick auf ein Unitframe"
    .. " was tut -- je Unitframe getrennt.", function(inhalt)
    local Z = S.klick
    if type(Z) ~= "table" or type(Z.Liste) ~= "function" then
        F.Hinweis(inhalt, "|cffff4040Klick/Klickzauber.lua ist nicht"
            .. " geladen.|r")
        return
    end

    -- Welche Zeilen ihre Kennung getippt bekommen. Seitenlokal und an
    -- der Zeilentabelle; schwache Schlüssel (siehe Kopf).
    local tippen = setmetatable({}, {__mode = "k"})

    -- Bei JEDEM Zugriff neu fragen, nie merken.
    local function Liste() return Z.Liste(F.Rahmen()) end

    -- Platz i zeigt Zeile i. Seit 0.35.0 ohne Versatz: es gibt so
    -- viele Plätze, wie die Liste lang ist.
    local function Nummer(i) return i end
    local function Zeile(i)
        local z = Liste()[i]
        return type(z) == "table" and z or nil
    end

    -- Nach jeder Änderung: die Attribute neu setzen UND die ganze
    -- Seite auffrischen. Die Seite, weil eine Änderung an der Art die
    -- Nachbarfelder betrifft -- ein Zauberfeld wird zu einem
    -- Makrofeld, der Haken "Tote" kommt und geht.
    local function Frisch()
        Z.AlleAnwenden()
        F.Alles(inhalt)
    end

    -- EIN FELD EINER ZEILE, UEBER Sp.Setzen -- seit 0.16.0.
    --
    -- Z.Liste liefert die Liste der QUELLE, wenn dieser Rahmen
    -- "klick" erbt. Ein rohes z[feld] = wert aenderte sie damit, und
    -- der Nutzer bearbeitete beim Belegen des Zielrahmens die
    -- Belegung des Spielerrahmens. Sp.Setzen verweigert auf einem
    -- geerbten Bereich und läuft sonst den Pfad
    -- {"liste", <nummer>, <feld>} hinab; gibt es die Zeile nicht,
    -- weist es ebenfalls ab -- das ersetzt die Frage "if z then".
    local function ZeileSetzen(i, feld, wert)
        if Sp.Setzen(F.Rahmen(), "klick", {"liste", Nummer(i), feld}, wert) then
            Frisch()
            return true
        end
        F.Alles(inhalt)
        return false
    end

    -- Der Wert einer Zeile als Text. Welches FELD gemeint ist, hängt
    -- an der Art -- ein Feld für drei Arten, weil der Platz in der
    -- Spalte für drei Felder nicht reicht und zwei davon immer leer
    -- wären.
    local function WertLesen(i)
        local z = Zeile(i)
        if not z then return "" end
        if z["art"] == "zauber" then
            return (type(z["zauber"]) == "number") and tostring(z["zauber"])
                or ""
        elseif z["art"] == "makro" then
            return type(z["makro"]) == "string" and z["makro"] or ""
        elseif z["art"] == "text" then
            return type(z["text"]) == "string" and z["text"] or ""
        end
        return ""
    end

    local function WertSchreiben(i, eingabe)
        local z = Zeile(i)
        if not z then return end
        if z["art"] == "zauber" then
            -- Eine Kennung ist eine ganze Zahl. Unsinn gibt nil, und
            -- die Zeile wird dann übersprungen statt halb gesetzt --
            -- der Wertehinweis darunter sagt es. Sp.Setzen nimmt das
            -- nil an und löscht den Schlüssel; Regel 9 ("beim
            -- Abschalten false") gilt für HAKEN und nicht für eine
            -- Kennung, die es nicht gibt.
            local n = tonumber(eingabe)
            ZeileSetzen(i, "zauber", n and math.floor(n) or nil)
        elseif z["art"] == "makro" then
            ZeileSetzen(i, "makro", eingabe)
        elseif z["art"] == "text" then
            ZeileSetzen(i, "text", eingabe)
        end
    end

    -- Lang genug für eine Zeile, nicht länger: F.Hinweis bestimmt
    -- seine Höhe beim BAUEN. Ein später hineingeschriebener
    -- Makrotext von 300 Zeichen würde umbrechen und über den
    -- Hinweis hinauslaufen.
    local function Kurz(s)
        if type(s) ~= "string" then return "" end
        s = s:gsub("\n", " | ")
        if #s > 70 then s = s:sub(1, 67) .. "..." end
        return s
    end

    -- Sagt die Zeile unter einer Belegung etwas, das die Belegung
    -- selbst nicht schon zeigt? Eine Warnung, eine ungueltige Angabe,
    -- der Text eines Makros, der Name zu einer getippten Kennung, ein
    -- Ersatzzauber. NICHT: der Name eines Zaubers, der in der Liste
    -- darueber gewaehlt ist.
    local function HinweisNoetig(i)
        local z = Zeile(i)
        if not z then return false end
        if Z.Zeilenwarnung and Z.Zeilenwarnung(z) then return true end
        if not Z.WERTFELD[z["art"]] then return false end
        if z["art"] ~= "zauber" then return true end
        if tippen[z] then return true end
        if not Z.Deuten(z) then return true end
        if Z.Ersatz(z["zauber"]) then return true end
        return false
    end

    local function WertText(i)
        local z = Zeile(i)
        if not z then return "" end
        -- EINE ZEILE, DIE NICHTS TUN WIRD, SAGT ES (0.90.3) -- hier und
        -- nicht erst im Chatbericht.
        local warnung = Z.Zeilenwarnung and Z.Zeilenwarnung(z) or nil
        if warnung then return "|cffff4040" .. warnung .. "|r" end
        if not Z.WERTFELD[z["art"]] then return "" end
        local d, grund = Z.Deuten(z)
        if not d then
            return "|cffff4040ungültig|r -- " .. tostring(grund)
        end
        if z["art"] == "zauber" then
            local t = d.name
            local ersatzName = Z.Ersatz(z["zauber"])
            if ersatzName then t = t .. " -> " .. ersatzName end
            -- Der Weg zurück zur Liste steht HIER und nicht im
            -- Seitenhinweis unten: der hat gemessen zwei Zeichen Luft
            -- (eine zweite Zeile kostet 12 von 10 übrigen), dieser
            -- Hinweis dagegen nichts -- seine Höhe steht beim Bauen
            -- fest und hängt nicht am später gesetzten Text.
            if tippen[z] then t = t .. " -- \"Zauber\" erneut gibt die Liste" end
            return t
        end
        return Kurz(d.makro or d.makrotext)
    end

    -- Die Einträge des Zaubermenüs einer Zeile.
    --
    -- Bei JEDEM Aufklappen neu gelesen, nie gemerkt (Begründung im
    -- Kopf von Klick/Klickzauber.lua: ein Zwischenspeicher müsste bei
    -- SPELLS_CHANGED und beim Wechsel der Spezialisierung geleert
    -- werden, und eine veraltete Liste ist schlimmer als ein paar
    -- Schleifendurchläufe).
    --
    -- Gelesen wird auch beim AUFFRISCHEN, weil die zugeklappte
    -- Auswahl ihren Text braucht -- also fünfmal je F.Alles. Das ist
    -- nachgesehen und in Ordnung: F.Alles läuft auf dieser Seite nur
    -- nach einer Handlung des Nutzers (Seite öffnen, Rahmen wechseln,
    -- Zeile ändern), nicht an einem Ticker und nicht je Bild.
    local function ZauberEintraege(i)
        local e, gruppe, gesehen = {}, nil, {}
        for _, eintrag in ipairs(Z.Zauberliste(F.Rahmen())) do
            if eintrag.gruppe ~= gruppe then
                gruppe = eintrag.gruppe
                e[#e + 1] = {kopf = gruppe}
            end
            e[#e + 1] = {wert = eintrag.kennung, text = eintrag.name,
                         symbol = eintrag.symbol}
            gesehen[eintrag.kennung] = true
        end

        -- EINE KENNUNG, DIE DIE LISTE NICHT ENTHÄLT, MUSS TROTZDEM ZU
        -- SEHEN SEIN. Sonst stünde da eine Zeile, die der Nutzer nicht
        -- mehr erkennt und also auch nicht mehr richtigstellen kann --
        -- und genau das ist ein Fehler, nicht eine Kleinigkeit. Den
        -- Namen gibt C_Spell.GetSpellInfo, wenn es ihn kennt; sonst
        -- steht die Kennung da, in Rot.
        local z = Zeile(i)
        local jetzt = (z and type(z["zauber"]) == "number") and z["zauber"]
            or nil
        -- MIT "MAX. RANG" ZEIGT DER GEWÄHLTE EINTRAG, WAS GEWIRKT WIRD
        -- (0.107.1): den blossen Namen, nicht den gespeicherten Rang.
        local zeigt = jetzt and Z.Anzeigename(z)
        if zeigt then
            for _, eintrag in ipairs(e) do
                if eintrag.wert == jetzt then eintrag.text = zeigt end
            end
        end
        if jetzt and not gesehen[jetzt] then
            e[#e + 1] = {kopf = "Nicht im Zauberbuch"}
            local name = Z.ZauberName(jetzt)
            e[#e + 1] = {wert = jetzt,
                text = name or ("|cffff4040" .. jetzt .. "|r"),
                -- Auch diese Zeile bekommt ihr Symbol, wenn das Spiel
                -- den Zauber kennt -- sie steht nur nicht im Buch.
                symbol = Z.ZauberSymbol(jetzt)}
        end

        -- Der letzte Eintrag, hinter einem Trennstrich.
        e[#e + 1] = {kopf = ""}
        e[#e + 1] = {wert = KLICK_TIPPEN, text = "Kennung eintippen"}
        return e
    end

    -------------------------------------------------
    F.Rahmenauswahl(inhalt)
    -- DAS AKTIVE KLICKPROFIL STEHT IN DER UEBERSCHRIFT (0.38.0).
    -- Ohne diesen Zusatz bearbeitete der Nutzer eine Tabelle, ohne zu
    -- sehen, WELCHE -- und das ist genau die Verwechslung, die eine
    -- zweite Profilart mitbringt.
    --
    -- RECHTS DANEBEN DER RANG NACH DER STUFE DES ZIELS (0.167.2).
    -- Gemeldet mit Bild: "die Checkbox für die automatische
    -- Ranganpassung ist etwas unglücklich platziert" -- sie stand ganz
    -- unten rechts neben dem Regler für das Mausrad, weit weg von der
    -- Spalte "Max. Rang", zu der sie gehört. Jetzt in der Zeile der
    -- Überschrift, und zwar ab der Spalte "Tote": 14 von 26 Anteilen
    -- sind Taste + Art + Zauber (KLICK_SPALTEN 5 + 3 + 6), der Haken
    -- beginnt also bündig über den Haken der Zeilen.
    local kopfzeile = F.Spalten(inhalt, {14, 12})
    if type(Z.RangNachStufe) == "function" then
        F.KeineSperre(F.Haken(kopfzeile[2], "Rang an die Stufe des Ziels anpassen",
            function() return Z.RangNachStufe() end,
            function(wert) W.Ruf(Z.RangNachStufeSetzen, wert and true or false) end))
    end
    F.Ueberschrift(kopfzeile[1], function()
        local Kp = S.kern.klickprofil
        local profil = ""
        if type(Kp) == "table" and type(Kp.Aktiv) == "function" then
            local n = Kp.Aktiv()
            if type(n) == "string" and n ~= "" then
                profil = "  |cff66ccff[" .. n .. "]|r"
            end
        end
        return "Belegung -- " .. #Liste() .. " Zeilen"
            .. F.Erbzusatz(F.Rahmen(), "klick") .. profil
    end)

    -- DIE KOPFZEILE. Bis 0.34.0 gab es sie nicht, und was die drei
    -- Auswahlen bedeuten, musste man aus dem Wertehinweis darunter
    -- erschliessen. Sie steht AUSSERHALB des Rollfachs: eine
    -- Kopfzeile, die mitrollt, ist keine.
    do
        local k = F.Spalten(inhalt, KLICK_SPALTEN)
        local NAMEN = {"Taste", "Art", "Zauber oder Makro", "Tote",
                       "Max. Rang", "Stopp", "Ziel", ""}
        for n, text in ipairs(NAMEN) do
            if text ~= "" then
                -- UEBER F.Ueberschrift und nicht mit einem nackten
                -- FontString: so ist die Zeile ein BAUSTEIN, hängt
                -- im Stapel (die Reihe bekommt ihre Höhe) und ist
                -- von außen zu finden -- ein nackter Text wäre in
                -- keinem Trockenlauf zu sehen.
                F.Ueberschrift(k[n], text, "GameFontHighlightSmall")
            end
        end
    end

    -- VORWAERTSDEKLARIERT (Regel 23): der Baustein gleich darunter
    -- ruft PlaetzeFuer, und die Funktion entsteht erst nach den
    -- Plätzen, die sie baut.
    local PlaetzeFuer

    -- NACHLEGEN, BEVOR DIE PLAETZE SICH STELLEN. Der Baustein hängt
    -- hier und nicht im Rollfach, weil F.Alles die Bausteine der
    -- Reihe nach durchgeht: so läuft er VOR dem Rollfach und damit
    -- vor den Plätzen. Eine Zeile, für die es noch keinen Platz
    -- gibt, wäre sonst bis zum nächsten Auffrischen unsichtbar.
    F.roh.Anmelden(inhalt, {Auffrischen = function()
        if PlaetzeFuer then PlaetzeFuer(#Liste()) end
        return true
    end})

    -- DAS ROLLFACH. Seine Höhe ist der Rest der Seite: was oben
    -- schon steht, sagt der Stapelstand (_sanaY), und was unten noch
    -- kommt, steht in KLICK_UNTEN.
    local y0 = inhalt._sanaY or -10
    -- ALS FUNKTION, siehe F.Rollfach: die Seite wächst mit dem
    -- Fenster (0.50.0).
    --
    -- UND y0 WIRD GEFRAGT, SOBALD DAS FACH STEHT (0.90.1): was ueber
    -- der Liste steht, kann hoeher werden (ein schmales Fenster bricht
    -- Text um) -- dann sitzt die Liste tiefer und muss kuerzer sein.
    local rollHalter
    local function RollHoehe()
        local oben = y0
        local slot = rollHalter and rollHalter._sanaSlot
        if slot then oben = slot.y end
        return math.max(80, F.NutzHoehe() + oben - 8 - KLICK_UNTEN)
    end
    local fach
    fach, rollHalter = F.Rollfach(inhalt, RollHoehe)
    fach = fach or inhalt

    -- Die Plätze. Gebaut wird jeder genau EINMAL; was die Liste
    -- später mehr braucht, legt PlaetzeFuer nach.
    local plaetze = {}
    local function PlatzBauen(i)
        local f = F.Spalten(fach, KLICK_SPALTEN)
        -- Die Reihe selbst gibt F.Spalten nicht heraus; sie hängt an
        -- jedem Fach. Sie wird gebraucht, um den ganzen Platz
        -- auszublenden.
        local reihe = f[1]._sanaReihe

        -- DER ERFASSUNGSKNOPF, seit 0.69.0, an jeder Zeile -- neuen
        -- und bestehenden, wie entschieden. Er traegt Taste UND
        -- Zusatztaste; die zwei Auswahllisten, die bis 0.68.0 hier
        -- standen, sind weg.
        --
        -- ZWEI ZeileSetzen und nicht eines: es schreibt ein Feld. Der
        -- Fang liefert beide zusammen, also nacheinander -- und der
        -- Vorsatz ZUERST, damit zwischendurch nie die neue Taste mit
        -- dem alten Vorsatz angewendet wird (jedes ZeileSetzen ruft
        -- Z.AlleAnwenden).
        --
        -- DIE REIHENFOLGE IST NICHT ZU PRUEFEN, und das soll hier
        -- stehen statt eines Riegels, den es nicht gibt: der
        -- Zwischenstand besteht einen Aufruf lang und ist von aussen
        -- nicht zu sehen. Eine Gegenprobe, die beide Zeilen tauschte,
        -- lief darum erwartungsgemaess still durch. Sie kostet nichts
        -- und ist die richtige -- mehr ist darueber nicht zu sagen.
        local fangH = F.Tastenfang(f[1],
            function()
                local z = Zeile(i)
                if not z then return nil, nil end
                return z["vorsatz"], z["taste"]
            end,
            function(vorsatz, taste)
                ZeileSetzen(i, "vorsatz", vorsatz)
                ZeileSetzen(i, "taste", taste)
            end)
        local artH = F.Liste(f[2], nil,
            function() return Z.ARTEN end,
            function() local z = Zeile(i) return z and z["art"] end,
            function(w)
                local z = Zeile(i)
                if z then
                    -- "Zauber" ERNEUT gewählt holt die Liste zurück:
                    -- der Merker dieser Zeile fällt. Das ist der Weg
                    -- aus dem Tippfeld heraus (siehe Kopf). Der Merker
                    -- ist Zustand der Oberfläche und gehört nicht in
                    -- SanaDB -- er geht darum NICHT durch Sp.Setzen.
                    if w == "zauber" then tippen[z] = nil end
                    ZeileSetzen(i, "art", w)
                end
            end)

        -- AUSWAHL UND FELD IN DERSELBEN SPALTE, ÜBEREINANDER. Der
        -- Merker des Faches wird nach dem ersten Baustein
        -- zurückgedreht, damit der zweite an dieselbe Stelle kommt --
        -- sonst stapelt Einhängen sie untereinander, das Fach wird
        -- doppelt hoch, und die ganze Reihe wächst mit
        -- (ReiheNachziehen). Gezeigt wird immer nur einer von beiden,
        -- also überdeckt sich auch nichts.
        local y4 = f[3]._sanaY
        local zauberH = F.Liste(f[3], nil,
            function() return ZauberEintraege(i) end,
            function() local z = Zeile(i) return z and z["zauber"] end,
            function(w)
                local z = Zeile(i)
                if not z then return end
                if w == KLICK_TIPPEN then
                    tippen[z] = true
                    Frisch()
                else
                    ZeileSetzen(i, "zauber", w)
                end
            end)
        f[3]._sanaY = y4
        local wertH = F.Feld(f[3], nil,
            function() return WertLesen(i) end,
            function(t) WertSchreiben(i, t) end)
        local toteH = F.Haken(f[4], "Tote",
            function() local z = Zeile(i) return z and z["tot"] end,
            function(w)
                -- F.Haken gibt immer einen Wahrheitswert, nie nil --
                -- ein nil wäre ein fehlender Schlüssel, und
                -- Sp.Auffuellen zöge ihn aus der Vorgabe zurück.
                ZeileSetzen(i, "tot", w)
            end)
        -- IMMER DER HOECHSTE RANG (0.90.0), je Zuweisung. Was er tut,
        -- steht in Klick/Klickzauber.Deuten: der Makrotext bekommt
        -- den blossen Namen, und das Spiel nimmt den hoechsten Rang.
        local rangH = F.Haken(f[5], "Max. Rang",
            function() local z = Zeile(i) return z and z["hoechsterRang"] end,
            function(w) ZeileSetzen(i, "hoechsterRang", w) end)
        -- /stopcasting DAVOR (0.164.0), je Zuweisung -- siehe
        -- Klick/Klickzauber, Zaubertext.
        local stoppH = F.Haken(f[6], "Stopp",
            function() local z = Zeile(i) return z and z["stopp"] end,
            function(w) ZeileSetzen(i, "stopp", w) end)
        -- DAS ZIEL MIT ANWAEHLEN (0.168.11), je Zuweisung -- siehe
        -- Klick/Klickzauber, Zaubertext.
        local zielH = F.Haken(f[7], "Ziel",
            function() local z = Zeile(i) return z and z["zielen"] end,
            function(w) ZeileSetzen(i, "zielen", w) end)
        local wegH = F.Knopf(f[8], "entfernen", function()
            Z.Entfernen(F.Rahmen(), Nummer(i))
            F.Alles(inhalt)
        end)

        local hinweisB = F.Hinweis(fach, function() return WertText(i) end)
        -- KOMPAKT (0.139.1). Gemeldet mit Bild: "das Click-Casting-
        -- Fenster verschwendet viel Platz". Unter JEDER Zeile stand der
        -- Name des Zaubers noch einmal -- derselbe, den die Liste
        -- darueber schon zeigt --, und die Zeile dafuer war im Spiel
        -- 44 hoch statt 18 (F.Hinweis nimmt 40 an, solange der Text
        -- noch nicht gemessen ist). Zusammen 84 je Belegung.
        --
        -- Die Zeile steht jetzt nur noch, wo sie etwas SAGT
        -- (HinweisNoetig), und dann einzeilig. Sonst nimmt sie keinen
        -- Platz: -STUFE hebt die Luft auf, die der Stapel nach jedem
        -- Element laesst. 32 je Belegung statt 84.
        hinweisB._sanaSlot.hoeheJetzt = function()
            return HinweisNoetig(i) and KLICK_HINWEIS or -STUFE
        end
        W.Gelingt(hinweisB.text.SetWordWrap, hinweisB.text, false)
        -- DER NAECHSTE HAENGT DARUNTER, wie hoch die Zeile JETZT ist:
        -- F.Hinweis hat den Stapel um seine gemessene Hoehe
        -- weitergerueckt. Ohne diese Zeile haengt die naechste Belegung
        -- nicht "nach" dieser (die Pruefung in Einhaengen rechnet mit
        -- hoeheJetzt) und rueckt beim Neustapeln nie mit.
        do
            local slot = hinweisB._sanaSlot
            fach._sanaY = slot.y - slot.hoeheJetzt() - STUFE
        end

        -- Ein eigener Baustein nur fürs Ein- und Ausblenden. Er muss
        -- in F.Alles mitlaufen: die Art einer Zeile kann sich ändern,
        -- und dann kommen und gehen Feld und Haken.
        local function Sichten()
            local z = Zeile(i)
            local da = z ~= nil
            reihe:SetShown(da)
            fangH:SetShown(da)
            artH:SetShown(da)
            wegH:SetShown(da)
            local mitWert = da and Z.WERTFELD[z["art"]] ~= nil
            -- Die Auswahl nur bei "zauber" und nur, solange diese
            -- Zeile nicht auf "Kennung eintippen" steht. Dann
            -- übernimmt das Feld -- immer genau einer von beiden, nie
            -- beide, nie keiner.
            local mitListe = (mitWert and z["art"] == "zauber"
                and not tippen[z]) and true or false
            zauberH:SetShown(mitListe)
            wertH:SetShown((mitWert and not mitListe) and true or false)
            local warnung = da and Z.Zeilenwarnung and Z.Zeilenwarnung(z) or nil
            hinweisB:SetShown(HinweisNoetig(i))
            toteH:SetShown(da and z["art"] == "zauber")
            stoppH:SetShown(da and z["art"] == "zauber")
            zielH:SetShown(da and z["art"] == "zauber")
            -- NUR, WO ES RAENGE GIBT: gefragt wird der Untertitel des
            -- gewaehlten Zaubers ("Rang 4"). Ein Zauber ohne Rang --
            -- und auf einem Client ohne Raenge jeder -- zeigt den
            -- Haken nicht: er taete dort nichts.
            rangH:SetShown((da and z["art"] == "zauber"
                and Z.Untertitel(z["zauber"]) ~= nil) and true or false)
        end
        Sichten()
        F.roh.Anmelden(fach, {Auffrischen = function()
            Sichten()
            return true
        end})
        plaetze[i] = true
    end

    -- So viele Plätze, wie die Liste braucht -- mindestens
    -- KLICK_ZEILEN, damit das Rollfach beim ersten Öffnen nicht
    -- halb leer steht.
    --
    -- NEUE PLAETZE MUESSEN GESPERRT WERDEN, wenn der Rahmen erbt:
    -- F.SperrenAlle läuft am ENDE des Seitenaufbaus und kennt das,
    -- was später dazukommt, nicht. Darum hier noch einmal -- und
    -- das ist nicht doppelt gemoppelt: F.Sperren tauscht an einem
    -- Baustein, den es schon kennt, nur die Frage aus.
    PlaetzeFuer = function(wieviele)
        local soll = math.max(KLICK_ZEILEN, wieviele or 0)
        local neue = false
        for i = 1, soll do
            if not plaetze[i] then
                PlatzBauen(i)
                neue = true
            end
        end
        if neue then
            F.SperrenAlle(fach, F.Erbgesperrt("klick"))
            if rollHalter and rollHalter.Nachmessen then
                rollHalter.Nachmessen()
            end
        end
        return soll
    end
    PlaetzeFuer(#Liste())
    -- NACH DEN ZEILEN NEU STAPELN (0.139.1): ob unter einer Belegung
    -- eine Hinweiszeile steht, haengt an der Belegung -- aendert sie
    -- sich, ruecken die Zeilen darunter. Dieser Eintrag steht in der
    -- Liste HINTER dem Rollfach, laeuft beim Auffrischen also nach
    -- dessen Zeilen; F.HoehenNachziehen stapelt und misst das Fach.
    F.roh.Anmelden(inhalt, {Auffrischen = function()
        F.HoehenNachziehen()
        return true
    end})

    -- Der Seitenhinweis. Bis 0.34.0 stand hier, welcher Ausschnitt
    -- gerade zu sehen ist ("Zeile 6 bis 10 von 12, ... und 2 weitere")
    -- -- die Buchfuehrung der Blaetterung. Sie ist weg; das Rollfach
    -- zeigt alle. Uebrig bleibt, was wirklich hilft.
    -- KURZ BLEIBEN, GEMESSEN. Der Hinweis stand bei 57 Zeichen und
    -- damit auf EINER Zeile; der Satz "welches Profil gilt und wo man
    -- es wählt" machte drei daraus und die Seite 460 hoch von 440 --
    -- der Hoehenlauf hat es gefangen. Er steht darum da, wo in diesem
    -- Projekt der Rest immer steht: in /sana klick. Auf der Seite
    -- selbst nennt die Überschrift das Profil in Klammern, und das
    -- kostet keine Zeile.
    --
    -- ER STAND ZWEIMAL DA (bis 0.90.0): hier und noch einmal unter
    -- der Knopfreihe, wortgleich -- im Film zu sehen. Dieser hier ist
    -- weg; KLICK_UNTEN war ohnehin nur fuer einen gerechnet.

    -------------------------------------------------
    -- Hinzufügen und von einem Rahmen übernehmen
    -------------------------------------------------
    -- Woher übernommen wird. Zustand der Oberfläche, keine
    -- Einstellung -- gehört also nicht in SanaDB.
    local quelle = nil
    local function Quelle()
        local jetzt, l = F.Rahmen(), F.RahmenListe()
        for i = 1, #l do
            if l[i] == quelle and l[i] ~= jetzt then return quelle end
        end
        for i = 1, #l do
            if l[i] ~= jetzt then return l[i] end
        end
        return nil
    end

    -- DREI STATT VIER SPALTEN: der Blaetterknopf ist in 0.35.0
    -- weggefallen, die Seite rollt.
    local reihe2 = F.Spalten(inhalt, 3)
    F.Knopf(reihe2[1], "Zeile hinzufügen", function()
        Z.Hinzufuegen(F.Rahmen(), {["taste"] = 1, ["vorsatz"] = "",
                                   ["art"] = "ziel"})
        -- Ein Platz mehr, und zwar SOFORT: F.Alles legt ihn zwar
        -- ohnehin nach (der Baustein über dem Rollfach), aber die
        -- Reihenfolge soll hier nicht raten müssen.
        PlaetzeFuer(#Liste())
        F.Alles(inhalt)
    end)
    F.Liste(reihe2[2], nil, function()
        local jetzt, l, e = F.Rahmen(), F.RahmenListe(), {}
        for i = 1, #l do
            if l[i] ~= jetzt then
                e[#e + 1] = {wert = l[i],
                             text = F.RAHMEN_NAME[l[i]] or l[i]}
            end
        end
        return e
    end, Quelle, function(w)
        quelle = w
        F.Alles(inhalt)
    end)
    F.Knopf(reihe2[3], "übernehmen von", function()
        local von = Quelle()
        if not von then return end
        Z.Uebernehmen(von, F.Rahmen())
        F.Alles(inhalt)
    end)

    -- KURZ, und der Rest steht in /sana klick: die Seite hat 440
    -- nutzbare Einheiten, und fünf Zeilenplätze kosten 280 davon.
    -- Der ganze Befund steht im Kopf von Klick/Klickzauber.lua und in
    -- /sana klick; hier nur der Satz, den man beim Belegen braucht.
    --
    -- GEMESSEN, NICHT GESCHÄTZT: die Seite steht bei 430 von 440, und
    -- ein Hinweis, der im Trockenlauf auf zwei Zeilen umbricht (ab 60
    -- Zeichen, Pruefung/stube.lua rechnet mit 60 je Zeile), kostet 12
    -- statt der übrigen 10. Dieser Text hat 58 Zeichen -- es passt
    -- genau einer der beiden Sätze hierher. Gewählt ist der über die
    -- Wertspalte, weil sie neu ist; Blizzards Vorrang steht in
    -- /sana klick, und zwar mit Begründung statt in vier Wörtern.
    -- Dass "Zauber" erneut zu wählen die Liste zurückholt, sagt der
    -- Wertehinweis der betroffenen Zeile (WertText) -- der kostet
    -- keine Höhe.
    F.Hinweis(inhalt, "Zauber: Liste oder Kennung tippen. |cff66ccff/"
        .. S.BEFEHL .. " klick|r")

    -- DAS MAUSRAD (0.106.0): nach wie vielen Rasten ein Klickzauber auf
    -- dem Rad auslöst. Eine Einstellung für alle Unitframes, darum
    -- nicht gesperrt und nicht je Unitframe. GANZ UNTEN, unter dem
    -- Hinweis: was unter dem Rollfach steht, zählt in KLICK_UNTEN, und
    -- oben verschöbe sie jede Auswahl der Seite um einen Platz.
    if type(Z.Rasten) == "function" then
        -- EIN REGLER, KEINE LISTE: die Trockenläufe der Seite zählen
        -- ihre Listen der Reihe nach ab (Unitframe, je Zeile zwei,
        -- zuletzt die Quelle). Eine weitere Liste verschöbe sie alle.
        -- IN DER LINKEN HAELFTE. Von 0.152.0 bis 0.167.1 stand rechts
        -- daneben der Rang nach der Stufe des Ziels; der steht jetzt
        -- oben in der Zeile der Überschrift. Dieselbe Höhe wie vorher
        -- -- was unter dem Rollfach steht, zählt in KLICK_UNTEN.
        local unten = F.Spalten(inhalt, 2)
        F.KeineSperre(F.Regler(unten[1], "Mausrad: Rasten bis zum Auslösen (1 = sofort)",
            1, Z.RASTEN_MAX, 1,
            function() return Z.Rasten() end,
            function(wert) W.Ruf(Z.RastenSetzen, wert) end))
    end

    -- DIE OFFENE SCHULD IST BEGLICHEN (0.90.1): was unter dem
    -- Rollfach steht, haengt an dessen Unterkante und zieht mit --
    -- siehe Einhaengen.
    -- Wer "klick" erbt, sieht die Belegung der Quelle und ändert sie
    -- nicht. Die Auswahl "woher übernehmen" wird mitgesperrt: ein
    -- Übernehmen schriebe die Liste der Quelle um.
    F.SperrenAlle(inhalt, F.Erbgesperrt("klick"))
end)

-------------------------------------------------
-- Seite "Vererbung" (0.16.0)
--
-- WARUM EINE EIGENE SEITE. Gemessen, nicht gerechnet
-- (Pruefung/voll_dry.lua): "Aussehen" steht bei 414 von 440
-- nutzbaren Einheiten und "Klickzauber" bei 430 -- und eine Auswahl
-- kostet 32 (ZEILE 24 + STUFE 8). Auf mehreren Rahmenseiten passt
-- sie also nicht, und auf den übrigen wäre sie mehrere
-- verschiedene Stellen für dieselbe Frage. Hier stehen alle
-- beieinander, und die Rahmenseiten sagen in ihrer UEBERSCHRIFT,
-- dass sie gerade erben -- das kostet keine Höhe.
--
-- JE VERERBBAREM DING EINE AUSWAHL, seit 0.53.0 fünf Stück: die
-- vier Bereiche und die Vorlage. Verlangt war genau das -- "Zielframe gleiches
-- Design wie Player, die Klickzauber aber nicht vererben".
--
-- WAS IN DER LISTE STEHT: "eigen" und jeder ANDERE Rahmen -- aber
-- nur, wenn Sp.KannErben ihn zulaesst. Der Rahmen selbst steht nicht
-- in seiner eigenen Liste, und eine Quelle, die einen Kreis ergaebe,
-- steht auch nicht darin: es ist besser, sie gar nicht anzubieten,
-- als sie anzubieten und dann zu verweigern. VERWEIGERN MUSS
-- Sp.Erben trotzdem -- eine Datenbank wird auch von Hand bearbeitet.
--
-- HOEHENRECHNUNG, 430 nutzbar (10 Einzug von 440):
--
--     Rahmenauswahl (F.Liste)                          24 + 8 =  32
--     Überschrift                                     20 + 8 =  28
--     fünf Auswahlen je 24 + 8                                  160
--     Trenner                                           8 + 8 =  16
--     Hinweis (misst seine Höhe selbst)                    etwa 44
--     ----------------------------------------------------------------
--                                                              312
--
-- Gemessen wird im Trockenlauf; die Rechnung steht hier nur, damit
-- der nächste sieht, wo die Luft ist.
-------------------------------------------------

-- Deutsche Beschriftung je vererbbarem Ding. Die SCHLUESSEL bleiben,
-- wie sie in der Datenbank stehen (Sp.ERBBAR) -- uebersetzt wird nur,
-- was der Nutzer liest. Dieselbe Trennung wie bei F.RAHMEN_NAME.
F.ERB_NAME = {
    -- SEIT 0.54.0 OHNE DEN LEBENSBALKEN im Namen: er ist ein
    -- Indikator und erbt über "vorlage". Seit dem Rückbau des
    -- Knopfgrundes gilt das auch für Fläche, Rand und Schatten --
    -- hier liegt nur noch der Eckradius, also die FORM des Knopfes.
    -- Der Name bleibt trotzdem "Aussehen des Knopfes": der Schlüssel
    -- ist "aussehen" (Sp.ERBBAR), und eine Auswahl umzubenennen,
    -- deren Abschnitt so heißt, verschöbe die Frage nur.
    --
    -- SEIT 0.78.0 HEISST ER, WAS ER IST. Die Seite "Aussehen" ist
    -- weg, und "Aussehen des Knopfes" haette auf der Vererbungsseite
    -- nach einem Bereich geklungen, den man nirgends mehr findet.
    aussehen   = "Eckradius des Unitframes",
    -- "auren" steht hier seit 0.20.0 NICHT mehr, "ressourcen" seit
    -- 0.53.0: beide Einstellungen sind Indikatoren und liegen in der
    -- Vorlage -- sie erben also über "vorlage". Ein Eintrag hier
    -- wäre eine Auswahl, die nichts tut (siehe
    -- Kern/Speicher.Sp.BEREICHE).
    -- "aggro" steht hier seit 0.80.0 NICHT mehr: die Aggrofarbe ist
    -- zum Indikator gewandert und erbt ueber "vorlage" (siehe
    -- Kern/Speicher, ERBBAR).
    klick      = "Klickzauber",
    -- Knopfmasse UND Indikatorenliste, als EIN Ding: beides steht in
    -- derselben Vorlage (Kern/Vorlage.lua), und eine Indikatorenliste
    -- in einem Knopf anderer Größe liegt an anderen Stellen.
    vorlage    = "Template (Maße und Indikatoren)",
}

-- Der Wert, der "nicht erben" bedeutet. EINE ZEICHENKETTE, weil
-- F.Liste Werte vergleicht und nil in einer Auswahl kein Wert ist --
-- ein Eintrag mit wert = nil traefe jeden anderen ungesetzten Wert
-- mit. Kein Rahmen heißt so; Sp.IstRahmen("eigen") ist falsch, und
-- darum wird daraus unten das nil für Sp.Erben.
local ERB_EIGEN = "eigen"

F.Seite("vererbung", "Vererbung", "Welche Bereiche dieses Unitframe von"
    .. " einem anderen uebernimmt -- lebendig, nicht abgeschrieben.",
    function(inhalt)
    if type(Sp) ~= "table" or type(Sp.ERBBAR) ~= "table"
        or type(Sp.Erben) ~= "function" then
        F.Hinweis(inhalt, "|cffff4040Die Vererbung ist auf diesem Stand"
            .. " nicht zu haben.|r")
        return
    end

    -- Nach einem Wechsel der Quelle kann sich an einem Knopf ALLES
    -- geändert haben -- es ist nicht ein Wert, es ist ein anderer
    -- Abschnitt. Darum jedes Modul anstossen und nicht nur eines.
    local function Anwenden(was)
        local K = S.rahmen.knopf
        -- Ohne Argument: das Sieb in Rahmen/Knopf.lua kennt nur das
        -- "was", und hier ist alles gemeint.
        if K and type(K.AlleAuffrischen) == "function" then
            W.Gelingt(K.AlleAuffrischen)
        end
        -- "auren" und "ressourcen" bleiben dabei, obwohl es die
        -- Bereiche nicht mehr gibt: ein Wechsel der VORLAGE-Quelle
        -- ändert auch ihre Indikatoren, und M.Anwenden baut sie neu.
        -- Genau dafür haben beide Module ihr Anwenden behalten.
        for _, name in ipairs({"auren", "ressourcen", "aggro"}) do
            local m = S.module[name]
            if type(m) == "table" and type(m.Anwenden) == "function" then
                W.Gelingt(m.Anwenden)
            end
        end
        if type(S.klick) == "table" and type(S.klick.AlleAnwenden) == "function" then
            W.Gelingt(S.klick.AlleAnwenden)
        end
        -- Die Vorlage hat EIGENE Hörer (der Designer, die
        -- Indikatorenliste) -- die erreicht K.AlleAuffrischen nicht.
        local Vo = S.kern.vorlage
        if was == "vorlage" and type(Vo) == "table"
            and type(Vo.Geaendert) == "function" then
            for _, art in ipairs(Vo.ARTEN or {}) do
                W.Gelingt(Vo.Geaendert, art)
            end
        end
        F.Alles(inhalt)
    end

    F.Rahmenauswahl(inhalt)
    F.Ueberschrift(inhalt, function()
        return "Was " .. (F.RAHMEN_NAME[F.Rahmen()] or F.Rahmen())
            .. " übernimmt"
    end)

    for _, was in ipairs(Sp.ERBBAR) do
        -- ZWEI SPALTEN (0.142.0): die Auswahl, daneben der Knopf, der
        -- das Geerbte als Eigenes uebernimmt (Sp.Uebernehmen).
        local zeile = F.Spalten(inhalt, {3, 2})
        local knopf = F.Knopf(zeile[2], "Als eigen übernehmen", function()
            local ok, grund = Sp.Uebernehmen(F.Rahmen(), was)
            if not ok then
                print("|cff66ccff" .. S.NAME .. "|r " .. tostring(grund))
            end
            Anwenden(was)
        end)
        -- Nur, solange es etwas zu uebernehmen gibt.
        F.Sperren(knopf, function()
            return Sp.ErbtVon(F.Rahmen(), was) == nil
        end)
        F.Liste(zeile[1], F.ERB_NAME[was] or was,
            function()
                local jetzt = F.Rahmen()
                local e = {{wert = ERB_EIGEN, text = "eigen"}}
                for _, r in ipairs(RahmenListe()) do
                    -- Sp.KannErben weist den Rahmen selbst und jede
                    -- Quelle ab, die einen Kreis ergaebe.
                    if Sp.KannErben(jetzt, was, r) then
                        e[#e + 1] = {wert = r,
                                     text = F.RAHMEN_NAME[r] or r}
                    end
                end
                return e
            end,
            function()
                return Sp.ErbtVon(F.Rahmen(), was) or ERB_EIGEN
            end,
            function(wert)
                local quelle = nil
                if type(wert) == "string" and wert ~= ERB_EIGEN then
                    quelle = wert
                end
                local ok, grund = Sp.Erben(F.Rahmen(), was, quelle)
                if not ok then
                    print("|cff66ccff" .. S.NAME .. "|r "
                        .. tostring(grund))
                end
                Anwenden(was)
            end)
    end

    F.Trenner(inhalt)
    F.Hinweis(inhalt, "„Als eigen übernehmen“ löst die Vererbung und"
        .. " behält die geerbten Werte als eigene: so wird aus einer"
        .. " Grundeinstellung ein Unitframe, das du einzeln"
        .. " weiterbearbeitest. Die bisherigen eigenen Werte gehen dabei"
        .. " verloren. „eigen“ in der Auswahl löst nur.")
    F.Hinweis(inhalt, "Lebendig: der Erbe hat in dem Bereich keine"
        .. " eigenen Werte, er liest die der Quelle. Wer die Quelle"
        .. " ändert, ändert jeden Erben mit. Auf der Seite des Erben"
        .. " steht \"geerbt von\" in der Ueberschrift, und die"
        .. " Bedienelemente sind gesperrt. |cff66ccff/" .. S.BEFEHL
        .. " vererbung|r zeigt alle sechs Unitframes auf einmal.")
end)

-------------------------------------------------
-- Seite "Anordnen"
-------------------------------------------------
F.Seite("anordnen", W.Clienttext("HUD_EDIT_MODE_MENU", "Bearbeitungsmodus"),
    "Unitframes mit der Maus an ihren Platz"
    .. " ziehen, und wie groß sie alle sind.", function(inhalt)
    local Kampf = S.kern.kampf

    F.Ueberschrift(inhalt, "Unitframes verschieben")

    local reihe = F.Spalten(inhalt, 2)
    F.Knopf(reihe[1], function()
        return V.offen and "Verschieben aus" or "Verschieben an"
    end, function()
        V.Umschalten()
        -- Nicht nur dieser Knopf: auf der Seite kann noch mehr an V
        -- hängen, und F.Alles kostet hier nichts.
        F.Alles(inhalt)
    end)
    F.Knopf(reihe[2], "Unitframes in die Bildmitte", function()
        V.Zuruecksetzen()
        F.Alles(inhalt)
    end)

    -- DIE VORSCHAU (0.33.0) STEHT HIER UND NICHT AUF "Gruppe".
    --
    -- Zwei Gründe, und beide sind gemessen: die Seite "Gruppe" steht
    -- bei 420 von 440, eine Auswahl kostet 30 -- sie passt dort nicht
    -- (Regel 15). Und sie gehört hierher: wer Rahmen legt und Maße
    -- stellt, will sehen, wie der Block aussieht, wenn er voll ist.
    do
        local G = S.rahmen and S.rahmen.gruppe
        if G and type(G.VorschauStellen) == "function" then
            F.Liste(inhalt, "Gruppe zur Probe",
                function()
                    local e = {{wert = 0, text = "aus"}}
                    for _, n in ipairs(G.VORSCHAU_STUFEN or {}) do
                        e[#e + 1] = {wert = n, text = n .. " Mitglieder"}
                    end
                    return e
                end,
                function() return G.Vorschau() end,
                function(wert)
                    G.VorschauStellen(wert)
                    F.Alles(inhalt)
                end)
        end
        -- DIE GRUPPENPROBE (0.98.0): die aufgefüllten Knöpfe leben.
        -- Der Haken stellt die Vorschau selbst auf fünf, wenn sie aus
        -- war -- darum danach F.Alles, damit die Liste das zeigt.
        local Gp = S.module and S.module.gruppenprobe
        if type(Gp) == "table" and type(Gp.Schalten) == "function" then
            F.Haken(inhalt, "Probegruppe beleben (Leben, Buffs, Fluch, Gift, Tod)",
                function() return Gp.Laeuft() end,
                function(wert)
                    W.Ruf(Gp.Schalten, wert and true or false)
                    F.Alles(inhalt)
                end)
        end
    end

    -- (Der Trenner, der hier stand, ist dem Haken darüber gewichen:
    -- die Seite steht sonst über der nutzbaren Höhe.)

    local hinweis = F.Hinweis(inhalt, function()
        if not (Kampf and type(Kampf.Frei) == "function") then
            return "Der Kampfzustand ist nicht zu erfragen."
        end
        if Kampf.Frei() then
            return "|cff66ff66Kein Kampf.|r Die Unitframes lassen sich"
                .. " verschieben -- die blauen Flächen ziehen."
        end
        return "|cffff4040Im Kampf.|r Geschützte Unitframes lassen sich"
            .. " jetzt nicht verschieben -- was hier angestossen wird,"
            .. " holt " .. S.NAME .. " nach dem Kampf nach."
    end)

    -- Der Hinweis muss stimmen, solange das Fenster offen ist, nicht nur
    -- im Augenblick des Öffnens. Darum ein eigener Lauscher und keine
    -- einmalige Prüfung im Aufbau.
    local lauscher = Ohne("Frame", inhalt)
    lauscher:RegisterEvent("PLAYER_REGEN_DISABLED")
    lauscher:RegisterEvent("PLAYER_REGEN_ENABLED")
    lauscher:SetScript("OnEvent", function()
        if type(hinweis.Auffrischen) == "function" then hinweis.Auffrischen() end
    end)

    -------------------------------------------------
    -- Die Größe aller Rahmen (0.22.0)
    --
    -- WARUM AUF DIESER SEITE. "Anordnen" ist die einzige GLOBALE
    -- Seite -- sie hat keine Rahmenauswahl, und alles auf ihr gilt
    -- für alle Rahmen zugleich (Verschieben, Zurücksetzen, der Knopf
    -- an der Minimap). Die Skala ist genauso global: sie sagt, wie
    -- viele Bildpunkte eine Rahmeneinheit auf DIESEM Schirm ist, und
    -- das ist eine Eigenschaft des Schirms (die ganze Begründung
    -- steht in Kern/Skala.lua).
    --
    -- NICHT AUF "AUSSEHEN", und das ist nicht Geschmack: "Aussehen"
    -- ist eine RAHMENSEITE mit Rahmenauswahl und Vererbung. Ein
    -- globaler Regler unter einem Rahmenwähler, der für ihn nicht
    -- gilt, wären zwei Wahrheiten über dieselbe Frage -- genau der
    -- Fehlerbericht, aus dem 0.8.0 die Trennung je Rahmen entstanden
    -- ist. Dazu kommt der Platz: GEMESSEN (der Trockenlauf gibt die
    -- Höhen aus) stand "Aussehen" bei 414 von 440 nutzbaren
    -- Einheiten, "Anordnen" bei 246. Auf "Aussehen" passt dieser
    -- Block nicht, hier ist er die Luft, die die Seite hat.
    --
    -- Was er kostet (gerechnet; GEMESSEN wird in
    -- Pruefung/voll_dry.lua):
    --     Trenner                               8 + 8 =  16
    --     Überschrift                          20 + 8 =  28
    --     Regler und Knopf in EINER Reihe      46 + 8 =  54
    --     Hinweis (misst seine Höhe selbst)       etwa  40
    --     ------------------------------------------------
    --                                                  138
    --
    -- DER REGLER SCHREIBT UEBER DAS MODUL (Regel 6): Sk.Stellen weiß,
    -- dass ein Skalenwechsel die gespeicherten Versätze umrechnen
    -- muss, und es weiß, dass SetScale in den Kampfaufschub gehört.
    -- Die Seite rechnet NICHTS -- auch nicht den Vorschlag.
    -------------------------------------------------
    local Sk = S.kern.skala
    if type(Sk) == "table" and type(Sk.Stellen) == "function" then
        F.Trenner(inhalt)
        -- DIE SKALIERUNG STEHT NICHT MEHR HIER (0.135.0): alle
        -- Skalierungen sind auf die Seite "Unitframes", Lasche
        -- "Skalierung" gezogen. Hier bleibt die Deckkraft -- und ein
        -- Knopf dorthin, weil man beim Verschieben oft auch die Groesse
        -- sucht.
        F.Ueberschrift(inhalt, "Deckkraft aller Unitframes")
        local s = F.Spalten(inhalt, 3)
        -- 0.86.0: "einen generellen Opacity-Regler für die
        -- Unitframegruppen". Die Rechnung steht in Kern/Deckkraft.
        local Dk = S.kern.deckkraft
        if type(Dk) == "table" and type(Dk.GrundStellen) == "function" then
            F.Regler(s[1], "Deckkraft", Dk.GRUND_MIN, Dk.GRUND_MAX,
                Dk.GRUND_SCHRITT,
                function() return Dk.Grund() end,
                function(wert) Dk.GrundStellen(wert) end)
        end
        F.Knopf(s[3], "Zur Skalierung", function()
            F.Oeffnen("skalierung")
        end)
    end

    -------------------------------------------------
    -- Der Knopf an der Minimap
    --
    -- Warum auf DIESER Seite: ein Haken ist keine eigene Seite wert,
    -- und "wo liegt was" ist genau das Thema hier. Platz ist auch --
    -- die Anordnen-Seite ist die kürzeste von allen.
    --
    -- Nachgesehen wird bei JEDEM Lesen und nicht beim Aufbau:
    -- Oberflaeche/Minimapknopf.lua lädt nach dieser Datei, und auf
    -- einem Stand ohne sie muss die Seite trotzdem aufgehen.
    -------------------------------------------------
    local function Mk()
        local m = S.oberflaeche and S.oberflaeche.minimapknopf
        if type(m) == "table" and type(m.Umschalten) == "function" then return m end
        return nil
    end

    F.Trenner(inhalt)
    F.Ueberschrift(inhalt, "Knopf an der Minimap")
    F.Haken(inhalt, "Knopf an der Minimap zeigen", function()
        local m = Mk()
        return m and m.An() or false
    end, function(wert)
        local m = Mk()
        if m then m.Umschalten(wert) end
    end)
    F.Hinweis(inhalt, "Linksklick öffnet und schließt dieses Fenster,"
        .. " Rechtsklick gibt die Unitframes frei. Mit der Maus lässt sich"
        .. " der Knopf am Kartenrand entlang ziehen.")
end)
