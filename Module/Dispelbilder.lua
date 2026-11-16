--[[
Dispelbilder: Sanas eigene Grafiken für die sechs Entfernarten.

Dieses Modul hängt sich an KEINEN Knopf und meldet KEIN Ereignis an. Es
liefert nur drei Tabellen, genau in der Form, die ein Aurenbehälter für
seine Entfernungsart-Fläche erwartet:

    ak:AddDispelTypeTexture(fläche, {
        style = Enum.CustomAuraButtonDispelTypeTextureStyle.CustomAsset,
        customDispelAssetMap = S.module.dispelbilder.Karte(größe),
        customDispelColorMap = S.module.dispelbilder.Farben(),
        customDispelColorCurve = S.module.dispelbilder.Kurve(),
    })

Die Belege, in beiden Quellbäumen zeichengleich:

  AuraContainerSharedDocumentation.lua:18-30
      Enum.CustomAuraButtonDispelTypeTextureStyle,
      CustomAsset = 4: "Uses a custom texture asset selected from the
      configured dispel type asset map."
  AuraContainerUtilDocumentation.lua:279-285
      CustomAuraButtonDispelTypeTextureAsset = {asset (TextureAssetDisk,
      Nilable = false), useAtlasSize (bool, Default false),
      texCoords (Nilable = true)}
  AuraContainerUtilDocumentation.lua:299-301
      customDispelAssetMap / customDispelColorMap /
      customDispelColorCurve -- alle drei Nilable = true
  AuraContainerUtilDocumentation.lua:303-312
      CustomAuraButtonDispelTypeTextureTexCoords = left/right/top/bottom,
      Nilable = false, Vorgabe 0/1/0/1
  Blizzard_AuraContainer/Blizzard_CustomAuraButton.lua:480-547
      wie Blizzard die drei benutzt

Weil alle drei Nilable sind, ist ein nil hier kein Fehler, sondern eine
gültige Antwort: der Behälter nimmt dann den eingebauten Weg. Darum
wirft hier nichts, auch auf einem Client, dem Teile fehlen.


WARUM EINE EIGENE GRAFIK UND KEIN ATLAS
---------------------------------------
Blizzards eingebaute Wege (Border, BorderWithIcon, Icon) nehmen Atlanten
aus dem Spiel. Sie sind brauchbar, aber sie sehen aus wie Blizzards
Rahmen, nicht wie Sanas, und sie gibt es nur in der Auflösung, die das
Spiel mitbringt. Media/Dispel/Grafiken_erzeugen.py erzeugt die Grafiken
darum selbst -- wie die runden Ecken in Media/Rund.


DER GRADIENT STECKT IN DER DATEI, NICHT IM CODE
-----------------------------------------------
Das ist die Entscheidung dieser Runde, und sie hat einen harten Grund:
die Fläche gehört Blizzard. Sana gibt sie bei AddDispelTypeTexture ab
und bekommt sie nie wieder in die Hand. Blizzard ruft darauf bei jeder
Auffrischung SetVertexColor -- zweimal sogar
(Blizzard_CustomAuraButton.lua:536 und 545). SetVertexColor und
SetGradient schreiben denselben Kanal, der spätere Aufruf gewinnt. Ein
Verlauf, den Sana setzte, wäre beim nächsten Aurenwechsel weg, und
zwar still. Genau diese Art Fehler ist in Sana von 0.11.0 bis 0.16.0
unentdeckt geblieben.

Und customDispelColorCurve ist kein Verlauf über die Fläche, sondern
eine Zuordnung Entfernart -> EINE flache Farbe. Sie könnte gar keinen
Gradienten machen.

Also: Form und Verlauf in der TGA, Farbe in der Karte. Die TGA ist
dafür GRAUSTUFIG (R = G = B in jedem Texel) -- SetVertexColor
multipliziert, und was grau ist, nimmt jeden Farbton an. Zwei Farben,
eine in der Datei und eine in der Karte, ergäben eine dritte, dunklere,
und zwei Wahrheiten über die Farbe.


DIE ART STECKT IN DER FORM, NICHT NUR IN DER FARBE
--------------------------------------------------
Jede Art hat ihre eigene Silhouette (Funke, Sechseck, drei Blasen,
Tropfen, Krallenstriche, Winkel). Wer Rot und Grün schlecht
unterscheidet, liest die Art trotzdem ab. Blizzards eigener Weg
(style = Icon) macht es genauso.
]]
local _, S = ...
local D = {}
S.module.dispelbilder = D

local W = S.kern.werte

-- Der Pfad wird genau hier gebaut, aus S.ORDNER und dem Artnamen. Eine
-- zweite Tabelle "Art -> Dateiname" wäre eine zweite Wahrheit: die
-- Dateien HEISSEN wie die Arten, und Grafiken_erzeugen.py baut ihre
-- Namen aus derselben Liste.
local ORDNER = "Media\\Dispel\\"

-- DIE SECHS ARTEN, in der Reihenfolge, in der sie auch in
-- Kern/Speicher.lua unter "entfernArten" stehen. Es sind Blizzards
-- Schlüssel für auraData.dispelName -- GetDispelTypeMapKey in
-- Blizzard_CustomAuraButton.lua:480-482 schlägt genau damit in der
-- Karte nach.
--
-- Die ersten fünf sind Entfernen, Enrage ist Besänftigen.
local ARTEN = {"Magic", "Curse", "Disease", "Poison", "Bleed", "Enrage"}
D.ARTEN = ARTEN

-- "None" steht ABSICHTLICH nicht in der Liste, obwohl die Doku den
-- Schlüssel kennt ("The \"None\" key represents auras without a dispel
-- type"). Eine Aura ohne Entfernungsart wird nur gezeigt, wenn
-- showWithoutDispelType gesetzt ist, und dessen Vorgabe ist false
-- (AuraContainerUtilDocumentation.lua:296). Fehlt der Schlüssel, setzt
-- Blizzard SetTexture(nil) und die Fläche bleibt leer -- kein Fehler.

-- Die Auflösungen, die es gibt. Grafiken_erzeugen.py erzeugt beide.
local GROESSEN = {32, 64}
D.GROESSEN = GROESSEN
-- Bis hierher reicht die 32er Datei, darüber lohnt die 64er. Ein
-- Aurenplatz ist in Sanas Vorgabe 22 Einheiten groß; eine 32er Datei
-- ist dafür schon überabgetastet. Erst jenseits von 32 Einheiten wird
-- sie weichgezeichnet.
local UMSCHLAG = 32

-- Die texCoords. Die ganze Datei, kein Ausschnitt: jede Art hat ihre
-- EIGENE Datei, es ist also nichts zu schneiden. Sie stehen trotzdem
-- ausdrücklich da und nicht als nil, damit eine Prüfung sie gegen das
-- erzeugte Bild halten kann -- Pruefung/dispel_dry.lua misst nach, dass
-- die Farbe der Grafik wirklich innerhalb dieses Rechtecks liegt.
local LINKS, RECHTS, OBEN, UNTEN = 0, 1, 0, 1

-------------------------------------------------
-- Die Farben
--
-- WOHER SIE KOMMEN, und was im Quellbaum NICHT steht:
--
-- Weder "DebuffTypeColor" noch "DispelTypeColor" gibt es in einem der
-- beiden Quellbäume -- null Treffer. Was es gibt, ist
-- DEBUFF_DISPLAY_INFO (Blizzard_FrameXMLUtil/AuraUtil.lua:4-11) mit
-- den fünf Einträgen Magic, Curse, Disease, Poison, Bleed und einem
-- "None". Deren Farbwerte stehen dort aber NICHT als Zahlen, sondern
-- als globale Namen (DEBUFF_TYPE_MAGIC_COLOR und so fort), die kein
-- Lua im Baum je setzt -- sie kommen vom Client selbst.
--
-- Also wird gefragt, nicht abgeschrieben: AuraUtil.GetAuraBorderColor
-- (AuraUtil.lua:609-612) gibt genau diese Farbe als ColorMixin heraus.
-- Das ist die Quelle, und es ist dieselbe, aus der Blizzards eigener
-- Rand seine Farbe nimmt.
--
-- ZWEI STELLEN, AN DENEN DAS NICHT REICHT:
--
-- 1. ENRAGE STEHT NICHT IN DEBUFF_DISPLAY_INFO. GetAuraBorderColor
--    fällt für einen unbekannten Schlüssel auf den "None"-Eintrag
--    zurück -- Raserei bekäme also die Farbe von "gar keine Art". Das
--    wäre falsch und auch noch unauffällig. Darum hat Enrage hier
--    IMMER Sanas eigene Farbe, egal was der Client kann.
-- 2. Hat der Client die Funktion nicht, gilt der Rückfall unten.
--
-- DIE RÜCKFALLWERTE SIND SANAS EIGENE. Sie sind an die hergebrachten
-- Werte angelehnt, aber sie sind in keinem der beiden Quellbäume zu
-- belegen -- wer sie nachprüfen will, muss im Spiel
-- DEBUFF_TYPE_MAGIC_COLOR und seine Geschwister ausgeben.
-------------------------------------------------
local EIGEN = {
    ["Magic"]   = {0.20, 0.60, 1.00},
    ["Curse"]   = {0.60, 0.00, 1.00},
    -- 0.65.3: HELLER UND GELBLICHER als Blizzards Braun
    -- (0.60/0.40/0.00). Gemeldet: "Krankheit ist auf der Klassenfarbe
    -- des Druiden kaum zusehen".
    --
    -- DER GRUND STEHT NICHT IM KONTRAST. Gerechnet ueber alle sechs
    -- Farben gegen alle dreizehn Klassenfarben liegt Krankheit auf
    -- Druide bei 1,92 und ist damit nicht einmal das schlechteste
    -- Paar (Raserei auf Krieger 1,01, Fluch auf Daemonenjaeger 1,01,
    -- Blutung auf Todesritter 1,01, Krankheit auf Schamane 1,03).
    -- Braun ist DUNKLES ORANGE: es teilt den Farbton mit der
    -- Druidenfarbe, und dann trennt nur noch die Helligkeit -- das
    -- verschwimmt staerker, als eine Kontrastzahl es ausdrueckt.
    ["Disease"] = {0.85, 0.65, 0.10},
    ["Poison"]  = {0.00, 0.60, 0.00},
    -- 0.65.3: REINES ROT statt 0.80/0.10/0.10. Der Nutzer hat die
    -- Farbliste vorgegeben und darin "Physisch / Sonstige: Rot"
    -- genannt -- das ist der hergebrachte Wert fuer einen Debuff OHNE
    -- Entfernart (DEBUFF_TYPE_NONE_COLOR, 0.80/0/0), und Blutung ist
    -- Sanas physische Art. Belegt ist er nicht im Quellbaum von 12.0
    -- (dort werden die Globals nur gelesen), sondern in zwei
    -- unabhaengigen Sekundaerquellen: der API-Doku eines
    -- Classic-Projekts und dem DebuffTypeColorFallback im
    -- eigenen Vorgänger.
    ["Bleed"]   = {0.80, 0.00, 0.00},
    -- Raserei: orange, und nur hier. Besänftigen ist kein Entfernen,
    -- und Blizzard hat dafür keine Farbe.
    ["Enrage"]  = {1.00, 0.50, 0.10},
}

-- Nur Enrage hat keine Blizzard-Farbe. Als eigene Tabelle und nicht als
-- Abfrage auf den Namen, damit die Liste wächst, wenn Blizzard eine
-- Art dazunimmt, und nicht ein if irgendwo im Code.
-- 0.65.3: DISEASE STEHT JETZT AUCH HIER, und zwar notwendig. Die
-- hellere Krankheitsfarbe oben waere sonst wirkungslos: D.Farben
-- fragt ERST Blizzard, und der liefert fuer Disease sein Braun. Wer
-- eine eigene Farbe will, muss die Art hier eintragen -- genau
-- dafuer ist diese Liste da ("damit die Liste waechst, und nicht ein
-- if irgendwo im Code").
--
-- DAS IST EINE ABWEICHUNG VON BLIZZARD UND SOLL ES SEIN. Bei den
-- anderen vier Arten bleibt die Regel, dass gefragt und nicht
-- abgeschrieben wird; hier gibt der Nutzer die Farbe vor, weil
-- Blizzards Braun auf hellen Klassenfarben untergeht.
local OHNE_BLIZZARD = {["Enrage"] = true, ["Disease"] = true}

-------------------------------------------------
-- DIE FARBENBLIND-PALETTE (0.126.0)
--
-- Rot und Gruen (Blutung, Gift) und Lila und Blau (Fluch, Magie) sind
-- genau die Paare, die bei Rot-Gruen-Schwaeche zusammenfallen. Die
-- sechs Werte hier sind die Palette von Okabe und Ito (2008), die fuer
-- alle drei Formen der Farbfehlsichtigkeit unterscheidbar gebaut ist.
--
-- MIT DEM SCHALTER GILT SIE FUER ALLE ARTEN, auch dort, wo sonst
-- Blizzard gefragt wird: eine halbe Palette waere keine -- Blizzards
-- Gruen neben Okabes Zinnober ist wieder das alte Paar.
--
-- DER SCHALTER STEHT IN SanaProfile (wie das Farbthema): er haengt am
-- Menschen vor dem Bildschirm, nicht am Profil eines Charakters.
-------------------------------------------------
local FARBENBLIND = {
    ["Magic"]   = {0.00, 0.45, 0.70},   -- Blau
    ["Curse"]   = {0.80, 0.47, 0.65},   -- Rotviolett
    ["Disease"] = {0.94, 0.89, 0.26},   -- Gelb
    ["Poison"]  = {0.00, 0.62, 0.45},   -- Blaugruen
    ["Bleed"]   = {0.84, 0.37, 0.00},   -- Zinnober
    ["Enrage"]  = {0.90, 0.62, 0.00},   -- Orange
}
D.FARBENBLIND = FARBENBLIND

function D.Farbenblind()
    local p = _G.SanaProfile
    return type(p) == "table" and p["farbenblind"] == true
end

local function Palette()
    if D.Farbenblind() then return FARBENBLIND end
    return EIGEN
end

-------------------------------------------------
-- Karte: Entfernart -> Grafik
--
-- größe ist die Kantenlänge des Aurenplatzes in UI-Einheiten und
-- WÄHLT DIE DATEI (32 oder 64). Keine Zahl, zu klein oder zu groß:
-- dann die 32er. Eine falsche Zahl darf nichts kaputtmachen, sie darf
-- nur eine etwas zu weiche Grafik geben.
--
-- Jeder Aufruf baut eine FRISCHE Tabelle. Wer sie weitergibt, gibt sie
-- an Blizzard, und Blizzard darf sie behalten -- eine gemerkte Tabelle,
-- die zwei Behälter teilen, ist derselbe Fehler wie sechs Rahmen auf
-- einer Einstellungstabelle (Kern/Speicher.lua).
-------------------------------------------------
local function Aufloesung(groesse)
    if type(groesse) ~= "number" then return GROESSEN[1] end
    if groesse ~= groesse then return GROESSEN[1] end   -- NaN
    if groesse > UMSCHLAG then return GROESSEN[2] end
    return GROESSEN[1]
end
D.Aufloesung = Aufloesung

-- Der Pfad einer einzelnen Datei. Auch das Werkzeug zum Nachsehen:
-- Pruefung/dispel_dry.lua holt sich hier die Pfade und schlägt sie im
-- Repo nach. Es gibt KEINE Existenzprüfung für Dateipfade im Spiel --
-- SetTexture auf einen Pfad, den es nicht gibt, wirft nicht, die Fläche
-- bleibt einfach leer. Der Trockenlauf ist der einzige Schutz.
local function Datei(art, groesse)
    if type(art) ~= "string" or art == "" then return nil end
    if type(S.ORDNER) ~= "string" or S.ORDNER == "" then return nil end
    return "Interface\\AddOns\\" .. S.ORDNER .. "\\" .. ORDNER
        .. art .. tostring(Aufloesung(groesse)) .. ".tga"
end
D.Datei = Datei

-------------------------------------------------
-- DER PFAD FUER EINE BILDKARTE: OHNE DATEIENDUNG (0.72.4)
--
-- DAS WAR DER FEHLER. Gemeldet war "die Dispel Texturen funktionieren
-- nicht, weder Symbol noch overlay, nichts erscheint im echten
-- Kampf", und die Messung im Spiel sagte: 147 Aurenknoepfe gebaut,
-- Rand angenommen, Kartenform "nur asset, wie belegt" -- alles
-- richtig, und trotzdem nichts zu sehen.
--
-- Der eigene Vorgänger zeigt den Unterschied an einer einzigen
-- Stelle. Dort liegt Media/Debuffs/Magic.tga, und im Code steht:
--
--     local DEBUFF_PFAD = "Interface\\AddOns\\<Addon>\\Media\\Debuffs\\"
--     karte[n] = { asset = DEBUFF_PFAD .. n }
--
-- also "...\Debuffs\Magic" OHNE .tga -- und das zeichnet.
--
-- SetTexture nimmt beide Schreibweisen, der asset-Wert einer
-- Bildkarte offenbar nicht: Blizzard loest ihn erst als Atlasnamen
-- auf und dann als Dateipfad, und ein Pfad MIT Endung faellt durch
-- beide Raster. Er wird angenommen und zeichnet nichts -- genau das
-- Verhalten, das der Vorgänger fuer falsch geformte Karten beschreibt.
--
-- NUR FUER KARTEN. Wer eine Textur selbst setzt (die Dispelprobe tut
-- das), nimmt weiter Datei() mit Endung: dort ist sie richtig und
-- eindeutig. Im Vorbild gab es von alldem nichts.
local function KartenPfad(art, groesse)
    local pfad = Datei(art, groesse)
    if type(pfad) ~= "string" then return nil end
    return (pfad:gsub("%.tga$", ""))
end
D.KartenPfad = KartenPfad

-- DIE KARTE TRAEGT NUR "asset" -- und das ist eine Korrektur aus
-- 0.72.1. Gemeldet war: "die Dispel Texturen funktionieren nicht,
-- weder Symbol noch overlay, nichts erscheint im echten Kampf".
--
-- Bis dahin standen hier zusaetzlich useAtlasSize = false und
-- texCoords = {0, 1, 0, 1}. BEIDE WAREN WIRKUNGSLOS: kein Atlas, also
-- hat "Atlasgroesse uebernehmen" ohnehin keinen Sinn (die Doku sagt
-- "Ignored when asset does not name an atlas"), und 0/1/0/1 ist genau
-- der volle Bereich, also der Standard.
--
-- WIRKUNGSLOS, ABER NICHT FOLGENLOS. Die Form der Karte entscheidet,
-- ob Blizzard ueberhaupt zeichnet, und sie ist eng: der eigene
-- Vorgänger hat das teuer herausgemessen und sich das Ergebnis als
-- Kommentar hinter SymbolKarte() geschrieben:
--
--   * geschluesselt nach den NAMEN der Entzauberarten
--   * jeder Wert eine TABELLE { asset = <Atlasname oder Texturpfad> },
--     keine nackte Zeichenkette
--   * "Nach den Zahlenwerten der Aufzaehlung geschluesselt oder mit
--      nackten Pfaden wird die Karte ANGENOMMEN, ZEICHNET ABER
--      NICHTS."
--
-- Das letzte ist der Satz, auf den es ankommt: eine Karte in falscher
-- Form wirft nicht, sie schweigt. Darum half auch kein pcall, und
-- darum stand Sanas Anzeige leer da, ohne eine einzige Fehlermeldung.
-- Der Vorgänger hat die Form von BetterBlizzFrames
-- (forever/modules/auras.lua, UniformDispelMap) belegt; im
-- Vorbild gab es davon nichts.
--
-- Sanas Namen und das asset-Feld stimmten also schon -- die zwei
-- Zusatzfelder waren der Unterschied zwischen der belegten Form und
-- einer, die nur so aussieht.
function D.Karte(groesse)
    local karte = {}
    for _, art in ipairs(ARTEN) do
        -- OHNE ENDUNG, siehe KartenPfad.
        local pfad = KartenPfad(art, groesse)
        if pfad then
            karte[art] = {asset = pfad}
        end
    end
    return karte
end

-------------------------------------------------
-- DIE FLUT: eine Rampe über den ganzen Charakterknopf (0.40.0)
--
-- Verlangt war "für dispell noch eine Einfaerbung des Rahmens, am
-- besten ein Gradient". Die Grafik ist EINE Datei für alle sechs
-- Arten -- eine Rampe von unten nach oben, graustufig wie die anderen,
-- mit dem Verlauf im ALPHA. Media/Dispel/Grafiken_erzeugen.py erzeugt
-- sie und begründet die Form dort.
--
-- EINE DATEI UND SECHS EINTRAEGE: Blizzard schlägt die Karte mit dem
-- Artnamen nach (GetDispelTypeMapKey). Die FORM unterscheidet die
-- Arten hier nicht -- das tut die Farbe, und die Silhouette steht
-- ohnehin am Aurensymbol daneben. Sechs verschiedene Rampen wären
-- sechs Dateien für dieselbe Information.
--
-- KEIN GROESSENPAAR. Die Datei hat keine Kante, die beim Skalieren
-- verschmiert (siehe Grafiken_erzeugen.py) -- darum nimmt FlutDatei
-- keine Größe an. Wer hier eine erwartet, sucht etwas, das es mit
-- Absicht nicht gibt.
-------------------------------------------------
local FLUT = "Flut.tga"
-- DIE FLACHE SPIELART (0.65.0). Verlangt war "den ganzen Frame mit
-- einer Farbe und eingestellter Opazitaet ODER ein Gradient aehnlich
-- der Glanzkante" -- beides zur Wahl.
--
-- ZWEI DATEIEN UND NICHT ZWEI WEGE. Die Flut geht als
-- customDispelAssetMap in AddDispelTypeTexture hinein; danach gehoert
-- die Flaeche Blizzard (Alpha, VertexColor, TexCoords, Shown sind
-- Geheimaspekte) und wird von ihm gefaerbt. Der Gewinn ist, dass Sana
-- die Entfernart nicht lesen muss -- sie ist im Kampf ein Geheimwert.
-- Eine flache Einfaerbung daneben zu bauen hiesse, diesen Gewinn fuer
-- die halbe Sache wieder herzugeben. Sie ist darum dieselbe Karte mit
-- einer anderen Datei: gleichmaessiges Alpha statt einer Rampe.
--
-- DIE OPAZITAET IST DIE VORHANDENE STAERKE (D.FlutFarben, im Alpha
-- der Farbe). Sie wirkt bei beiden Spielarten gleich -- bei der
-- Rampe als Rampe mal Staerke, bei der Flaeche als Staerke allein.
local FLAECHE = "Flaeche.tga"

-- VERLAUF IST DIE VORGABE und bleibt es: wer "flut" anhakt, ohne die
-- Spielart anzufassen, bekommt genau das, was 0.40.0 gebaut hat.
local function DateiFuer(spielart)
    if type(S.ORDNER) ~= "string" or S.ORDNER == "" then return nil end
    local name = FLUT
    if spielart == "flach" then name = FLAECHE end
    return "Interface\\AddOns\\" .. S.ORDNER .. "\\" .. ORDNER .. name
end

local function FlutDatei(spielart)
    return DateiFuer(spielart)
end
D.FlutDatei = FlutDatei

-- DIE REICHWEITE DER RAMPE (0.65.2)
--
-- Gemeldet: "der Gradient sollte intensiver und groesser sein, schoen
-- waere wenn der Regler mehr Intensitaet moeglich macht".
--
-- DIE STAERKE KONNTE DAS NICHT LEISTEN. Sie ist das Alpha der Farbe
-- und multipliziert die Rampe gleichmaessig; bei 100 ist unten schon
-- voll gedeckt, und oben bleibt die Rampe trotzdem bei null. Was
-- begrenzt, ist die RAMPE: sie ist mit Gamma 2.0 bewusst steil,
-- damit der Name im Klaren bleibt -- bei voller Staerke ist die
-- Mitte des Knopfes nur zu 25 Prozent gedeckt.
--
-- GESTEUERT WIRD UEBER DIE TEXTURKANTEN UND NICHT UEBER EINE ZWEITE
-- DATEI. "top" sagt, ab welcher Stelle der Datei gezeigt wird, und
-- der Rest wird auf die ganze Hoehe gestreckt: bei top = 0.5 sieht
-- man nur die untere Haelfte der Rampe, also den kraeftigen Teil,
-- ueber den ganzen Knopf. Fuenf Dateien mit fuenf Gammawerten waeren
-- dieselbe Auskunft fuenfmal (Regel 11).
--
-- UND SIE GEHT DENSELBEN WEG WIE ALLES ANDERE: texCoords sind an der
-- fertigen Flaeche ein GEHEIMASPEKT (Blizzard_CustomAuraButton.lua:
-- 117-120), aber in der KARTE nimmt Blizzard sie entgegen und setzt
-- sie selbst. Sana faellt also nicht aus dem Verfahren heraus.
--
-- 0 IST DIE GANZE RAMPE und die Vorgabe: wer nichts einstellt,
-- bekommt genau das Bild von 0.40.0.
local function OberkanteFuer(hoehe)
    local h = W.Zahl(hoehe)
    if not h then return OBEN end
    if h < 0 then h = 0 elseif h > 100 then h = 100 end
    -- Nicht bis 1 hinauf: bei top = 1 waere die Textur zu einer Zeile
    -- zusammengefallen. 0.9 laesst noch ein Zehntel der Rampe stehen.
    return OBEN + (h / 100) * 0.9
end
D.OberkanteFuer = OberkanteFuer

function D.FlutKarte(spielart, hoehe)
    -- AUCH HIER OHNE ENDUNG (0.72.4) -- es ist dieselbe Art Karte.
    local pfad = FlutDatei(spielart)
    if type(pfad) == "string" then pfad = (pfad:gsub("%.tga$", "")) end
    if not pfad then return nil end
    local oben = OberkanteFuer(hoehe)
    local karte = {}
    for _, art in ipairs(ARTEN) do
        local eintrag = {asset = pfad}
        -- texCoords NUR, WENN SIE ETWAS TUN (0.72.1). Die Hoehe sitzt
        -- in "top"; steht sie auf der Vorgabe, ist das Rechteck genau
        -- der volle Bereich und das Feld reiner Ballast. Und Ballast
        -- ist hier nicht harmlos: siehe D.Karte darueber -- eine
        -- Karte, die von der belegten Form abweicht, wird angenommen
        -- und zeichnet nichts.
        --
        -- Wer die Hoehe verstellt, nimmt den Zusatz bewusst in Kauf;
        -- ohne ihn gaebe es die Einstellung nicht. Die Vorgabe ist 0,
        -- also geht der haeufigste Fall ueber die schmale Form.
        if oben > OBEN then
            eintrag.texCoords = {left = LINKS, right = RECHTS,
                                 top = oben, bottom = UNTEN}
        end
        karte[art] = eintrag
    end
    return karte
end

-------------------------------------------------
-- Die Farben der Flut: dieselben Toene, aber mit Stärke im Alpha
--
-- WARUM DIE STAERKE HIER UND NICHT AN DER FLAECHE: das Alpha der
-- Fläche ist ein GEHEIMASPEKT, sobald sie an AddDispelTypeTexture
-- gegangen ist (Blizzard_CustomAuraButton.lua:118). Sana kann es
-- danach nicht mehr setzen. Was Sana setzen kann, ist das Alpha der
-- FARBE in der Karte -- und Blizzard reicht es mit
-- SetVertexColor(color:GetRGBA()) an die Fläche weiter (ebd.:545),
-- wo es das Alpha der Datei multipliziert. Endalpha = Rampe x Stärke.
--
-- stärke ist 0..100 wie glanzStaerke und schattenStaerke -- dieselbe
-- Einheit wie überall in Sana, damit niemand zweimal nachdenkt.
--
-- OHNE CreateColor GIBT ES nil, und das ist eine gültige Antwort:
-- customDispelColorMap ist Nilable. Dann färbt Blizzard die Rampe
-- nicht, sie bleibt weiß -- sichtbar, aber ohne Artfarbe. Besser als
-- keine Flut.
-------------------------------------------------
function D.FlutFarben(staerke)
    if type(CreateColor) ~= "function" then return nil end
    local a = W.Zahl(staerke)
    if not a then a = 100 end
    if a < 0 then a = 0 elseif a > 100 then a = 100 end
    a = a / 100
    local karte, n = {}, 0
    for _, art in ipairs(ARTEN) do
        local r, g, b = D.FarbeVon(art)
        local c = W.Ruf(CreateColor, r, g, b, a)
        if type(c) == "table" and type(c.GetRGBA) == "function" then
            karte[art] = c
            n = n + 1
        end
    end
    if n == 0 then return nil end
    return karte
end

-------------------------------------------------
-- Farben: Entfernart -> ColorMixin
--
-- ColorMixin und nicht r, g, b: Blizzard ruft auf dem Wert
-- color:GetRGBA() (Blizzard_CustomAuraButton.lua:545). Vier Zahlen
-- hätten dort keine Methode.
--
-- Kommt für KEINE Art eine Farbe zustande, gibt es nil -- das Feld ist
-- Nilable, der Behälter kommt ohne aus, und die Grafik ist immer noch
-- da (sie wird dann in Weiß gezeigt, was auf der grauen Grafik heißt:
-- so, wie sie gezeichnet ist).
--
-- NICHT vorn auf CreateColor prüfen und gleich aussteigen: Blizzards
-- Farben kommen vom Client und brauchen CreateColor gar nicht. Ein
-- Client ohne CreateColor verliert damit nur Enrage, nicht alles. Ein
-- Riegel ganz vorn hätte fünf richtige Farben mit weggeworfen.
-------------------------------------------------
function D.Farben()
    local vonBlizzard = nil
    if type(AuraUtil) == "table"
        and type(AuraUtil.GetAuraBorderColor) == "function" then
        vonBlizzard = AuraUtil.GetAuraBorderColor
    end

    local karte, n = {}, 0
    for _, art in ipairs(ARTEN) do
        local farbe = nil
        if vonBlizzard and not OHNE_BLIZZARD[art]
            and not D.Farbenblind() then
            -- W.Ruf und nicht der nackte Aufruf: die Funktion schlägt
            -- in einer Tabelle nach, die ein anderes Addon ersetzt
            -- haben kann.
            local c = W.Ruf(vonBlizzard, art)
            if type(c) == "table" and type(c.GetRGBA) == "function" then
                farbe = c
            end
        end
        if not farbe and type(CreateColor) == "function" then
            local e = Palette()[art]
            local c = W.Ruf(CreateColor, e[1], e[2], e[3], 1)
            if type(c) == "table" and type(c.GetRGBA) == "function" then
                farbe = c
            end
        end
        if farbe then
            karte[art] = farbe
            n = n + 1
        end
    end
    if n == 0 then return nil end
    return karte
end

-- Die Farbe EINER Art, als drei Zahlen (0..1).
--
-- WARUM ES DAS GIBT, seit 0.39.0: die Legende im Designer und die
-- Rahmenprobe brauchen dieselbe Farbe wie der Aurenbehälter -- und
-- zwar als Zahlen, denn SetVertexColor nimmt Zahlen, nicht ColorMixin.
-- Ohne diese Funktion hätte jede der beiden Stellen die Kette
-- "Blizzard fragen, sonst EIGEN, Enrage immer EIGEN" nachgebaut, und
-- das wären zwei weitere Wahrheiten über dieselbe Farbe (Regel 11).
--
-- UEBER D.Farben() und nicht neben ihm: dort steht die Kette EINMAL.
-- Die Tabelle wird je Aufruf frisch gebaut (siehe Karte), das ist hier
-- hinnehmbar -- die Legende fragt sechsmal beim Aufbau der Seite, nicht
-- in einer Schleife je Bild.
--
-- OHNE JEDE FARBE: weiß. Auf der grauen Grafik heißt das "so, wie
-- sie gezeichnet ist" -- dieselbe Antwort, die der Behälter ohne
-- Farbkarte gibt.
function D.FarbeVon(art)
    if type(art) ~= "string" then return 1, 1, 1 end
    local karte = D.Farben()
    local c = (type(karte) == "table") and karte[art] or nil
    if type(c) == "table" and type(c.GetRGBA) == "function" then
        local r, g, b = W.Ruf(c.GetRGBA, c)
        r, g, b = W.Zahl(r), W.Zahl(g), W.Zahl(b)
        if r and g and b then return r, g, b end
    end
    -- Kein ColorMixin zu haben (ein Client ohne CreateColor): dann
    -- stehen Sanas eigene Werte immer noch hier.
    local e = Palette()[art]
    if type(e) == "table" then return e[1], e[2], e[3] end
    return 1, 1, 1
end

-------------------------------------------------
-- Kurve: die Farbkurve -- und warum sie heute nil gibt
--
-- customDispelColorCurve ist nicht einfach "noch eine Art, Farbe zu
-- geben". Blizzard wertet sie so aus
-- (Blizzard_CustomAuraButton.lua:489-498):
--
--     local color = colorMap and colorMap[key];
--     if options.customDispelColorCurve then
--         color = C_UnitAuras.GetAuraDispelTypeColor(..., curve);
--     end
--
-- Eine gesetzte Kurve ÜBERSCHREIBT die Farbkarte vollständig. Eine
-- Kurve mit falschen Stützstellen ist also nicht "etwas weniger gut",
-- sondern macht die richtigen Farben kaputt.
--
-- Und die Stützstellen sind nicht zu belegen. Die Doku zu
-- GetAuraDispelTypeColor (UnitAuraDocumentation.lua:264-284) sagt:
-- "remaps it to a color via a curve, with the dispel type ID used as
-- the 'x' value". DIESE KENNUNGEN STEHEN IN KEINEM DER BEIDEN
-- QUELLBÄUME -- es gibt kein Enum, keine Tabelle, keinen Treffer. Sie
-- zu raten hieße, die Farbkarte gegen geratene Werte zu tauschen.
--
-- Darum: ARTKENNUNG ist leer, und Kurve() gibt nil. Wer die Kennungen
-- im Spiel nachgemessen hat, trägt sie HIER ein -- an einer Stelle,
-- ohne sonst etwas zu ändern -- und bekommt die Kurve.
--
-- Der zweite Grund für nil ist der, den die Schnittstelle nennt: ein
-- Client ohne Farbkurven. Beide Gründe führen auf denselben Weg.
-------------------------------------------------
local ARTKENNUNG = {}
D.ARTKENNUNG = ARTKENNUNG

-- Gemerkt, weil ein Kurvenobjekt kein Wert, sondern ein Gegenstand ist
-- und es je Lauf nur eines geben soll. false heißt "schon geprüft,
-- gibt es nicht" -- sonst würde bei jedem Aufruf neu gefragt.
local kurve = nil
-- Fuer welche Palette sie gebaut ist (0.126.0): wechselt der Schalter,
-- entsteht eine neue. Die alte haengt noch an den stehenden Behaeltern
-- und geht mit ihnen.
local kurveBlind = nil

function D.Kurve()
    local blind = D.Farbenblind()
    if kurveBlind ~= blind then
        kurve = nil
        kurveBlind = blind
    end
    if kurve ~= nil then
        if kurve == false then return nil end
        return kurve
    end

    -- Hat die Liste überhaupt etwas? Ohne Stützstellen wäre die Kurve
    -- leer, und eine leere Kurve ist laut Doku zu AddPoint/ClearPoints
    -- überall null -- also jede Aura schwarz und durchsichtig.
    local leer = true
    for _ in pairs(ARTKENNUNG) do leer = false break end
    if leer then kurve = false return nil end

    if type(C_CurveUtil) ~= "table"
        or type(C_CurveUtil.CreateColorCurve) ~= "function"
        or type(CreateColor) ~= "function"
        or type(Enum) ~= "table" or type(Enum.LuaCurveType) ~= "table" then
        kurve = false
        return nil
    end

    local k = W.Ruf(C_CurveUtil.CreateColorCurve)
    if type(k) ~= "table" and type(k) ~= "userdata" then
        kurve = false
        return nil
    end

    -- Step und nicht Linear: zwischen zwei Entfernungsarten gibt es
    -- nichts zu mischen. Eine Zwischenfarbe hieße, eine Art, die wir
    -- nicht kennen, bekommt eine gemischte Farbe statt gar keiner.
    --
    -- W.Gelingt und nicht W.Ruf: SetType und AddPoint haben in
    -- Blizzards Doku keinen Returns-Block
    -- (LuaCurveObjectBaseAPIDocumentation.lua:38-50,
    -- LuaColorCurveObjectAPIDocumentation.lua:9-21). Wer ihr Gelingen
    -- am Rückgabewert misst, steigt nach dem ersten gelungenen Aufruf
    -- aus.
    if not W.Gelingt(k.SetType, k, Enum.LuaCurveType.Step) then
        kurve = false
        return nil
    end
    local gesetzt = 0
    for _, art in ipairs(ARTEN) do
        local x = ARTKENNUNG[art]
        local e = Palette()[art]
        if type(x) == "number" and e then
            local c = W.Ruf(CreateColor, e[1], e[2], e[3], 1)
            if c and W.Gelingt(k.AddPoint, k, x, c) then
                gesetzt = gesetzt + 1
            end
        end
    end
    if gesetzt == 0 then
        kurve = false
        return nil
    end
    kurve = k
    return k
end

-- DEN SCHALTER STELLEN (0.126.0). Die Farben stehen in den Optionen
-- der Aurenbehaelter und werden beim BAU uebergeben -- darum steht der
-- Schalter im Abdruck (Module/Auren), und das Auffrischen baut jeden
-- Behaelter neu, dessen Abdruck sich damit geaendert hat.
function D.FarbenblindSetzen(an)
    if type(_G.SanaProfile) ~= "table" then return false end
    _G.SanaProfile["farbenblind"] = (an == true) and true or nil
    local K = S.rahmen and S.rahmen.knopf
    if type(K) == "table" and type(K.AlleAuffrischen) == "function" then
        W.Gelingt(K.AlleAuffrischen, "indikatoren")
    end
    return true
end

-------------------------------------------------
-- Der Stil, auf den das alles nur wirkt
--
-- customDispelAssetMap gilt laut Doku NUR bei CustomAsset ("Only
-- applies when using the CustomAsset style"). Ein Client ohne diesen
-- Wert im Enum kann die eigenen Grafiken nicht zeigen -- dann muss der
-- Aufrufer bei Blizzards eingebautem Rand bleiben.
-------------------------------------------------
function D.Stil()
    if type(Enum) ~= "table"
        or type(Enum.CustomAuraButtonDispelTypeTextureStyle) ~= "table" then
        return nil
    end
    local s = Enum.CustomAuraButtonDispelTypeTextureStyle.CustomAsset
    if type(s) ~= "number" then return nil end
    return s
end

-------------------------------------------------
-- Bericht
-------------------------------------------------
function D.Bericht()
    local zeilen = {}
    local stil = D.Stil()
    zeilen[#zeilen + 1] = "eigene Grafiken: "
        .. (stil and ("ja (Stil " .. stil .. ")")
            or "nein -- dieser Client kennt CustomAsset nicht")
    local farben = D.Farben()
    local n = 0
    if farben then for _ in pairs(farben) do n = n + 1 end end
    zeilen[#zeilen + 1] = "Farben: " .. n .. " von " .. #ARTEN
    zeilen[#zeilen + 1] = "Farbkurve: "
        .. (D.Kurve() and "ja" or "nein -- die Entfernart-Kennungen sind"
            .. " nicht belegt, die Farbkarte trägt die Farbe")
    for _, art in ipairs(ARTEN) do
        zeilen[#zeilen + 1] = "  " .. art .. ": "
            .. tostring(Datei(art, 22))
    end
    return zeilen
end
