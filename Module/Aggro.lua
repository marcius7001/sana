--[[
Aggro: die Quelle "aggro" für Indikatoren -- ein Rahmen, der rot wird,
sobald die Charakter Aggro hat.

Diese Datei baut nichts und hängt sich an keinen Knopf. Sie meldet bei
Rahmen/Indikator.lua eine QUELLE an und liefert dazu eine Füllfunktion.
Wo der Indikator sitzt, wie groß er ist und welche Art er hat, steht in
der Vorlage -- also beim Nutzer, nicht hier.

ZWEI WEGE, UND WARUM ES ZWEI SEIN MUESSEN

Blizzards Prädikatsdoku sagt zu SecretWhenUnitThreatStateRestricted:
Abfragen mit nur EINEM Charaktertoken sind "generally not secret".
UnitThreatSituation(charakter) -- genau der Aufruf, den eine Aggroanzeige
am Gruppenrahmen braucht -- liefert also im Normalfall eine gewöhnliche
Zahl, und "stufe >= 2" ist erlaubt. "Generally" ist aber keine Zusage.
Darum wird zur Laufzeit gefragt (C_Secrets.ShouldUnitThreatStateBeSecret,
selbst nicht geheim) und es gibt einen zweiten Weg:

  VERGLEICH   Stufe lesen, mit der Einstellung vergleichen, färben.
  MASCHINE    UnitDetailedThreatSituation liefert isTanking als
              Wahrheitswert. Der geht UNGELESEN in
              SetVertexColorFromBoolean -- die Maschine entscheidet,
              welche der beiden Farben gilt. Kein Vergleich, kein
              "not", kein Tabellenschlüssel.

Beides färbt, keines blendet ein oder aus: SetShown nimmt von einem
Addon keinen Geheimwert an. "Kein Aggro" ist darum dieselbe Farbe mit
Alpha 0, nicht ein Hide.

Geht keiner der beiden Wege, bleibt die letzte Farbe stehen -- die
Hausregel aus Kern/Werte.lua: lieber eine Anzeige, die kurz
stehenbleibt, als eine, die im Kampf auf null fällt.

DIE STUFEN von UnitThreatSituation: nil oder 0 keine Bedrohung, 1 hohe
Bedrohung ohne zu tanken, 2 tankend ohne sicheren Vorsprung, 3 sicher
tankend. Ab welcher Stufe gefärbt wird, steht in der Einstellung --
für einen Heiler ist 2 der Punkt, aber das ist eine Meinung und gehört
nicht in den Code.
]]
local _, S = ...
local M = {}
S.module.aggro = M

local W = S.kern.werte
local Sp = S.kern.speicher

local NAME = "aggro"            -- der Wert im Feld "quelle"
local KENNUNG = "aggro"         -- Kennung des Vorgabe-Indikators
local ABSCHNITT = "aggro"       -- SanaDB["rahmen"][<rahmen>]["aggro"]
local BEISPIEL = "Aggro"        -- feste Vorschau, nie aus dem Spiel

-- PLAYER_TARGET_CHANGED SEIT 0.168.2: der Maschinenweg fragt "tankt
-- dieser Charakter MEIN ZIEL?" -- wechselt das Ziel, ist die Antwort
-- eine andere, und kein Bedrohungsereignis muss das begleiten. Das
-- Ereignis trägt keine Nutzlast, geht also von selbst an jeden Knopf.
local EREIGNISSE = {"UNIT_THREAT_SITUATION_UPDATE", "UNIT_THREAT_LIST_UPDATE",
    "PLAYER_TARGET_CHANGED"}

-- Notvorgabe. Sie gilt, solange Kern/Speicher.lua den Abschnitt nicht
-- mitbringt -- wie in Module/Grund.lua, damit die Datei allein
-- lauffähig bleibt.
-- DIE FARBE STEHT HIER NICHT MEHR (0.80.0). Sie gehoert dem
-- INDIKATOR (eintrag.farbe), nicht dem Rahmenabschnitt -- und
-- Einstellung() fuellt den Abschnitt mit dieser Tabelle auf: stuende
-- "farbe" noch darin, legte jedes Laden sie im Abschnitt wieder an,
-- und Kern/Speicher (AggroFarbeWandern) truege sie beim naechsten
-- Laden erneut in die Indikatoren -- die dort gewaehlte Farbe waere
-- jedes Mal ueberschrieben.
-- LEER SEIT 0.168.2: "abStufe" und "statusFarbe" standen hier noch,
-- obwohl beide seit 0.67.0 am Eintrag gelesen werden. Die Tabelle
-- bleibt als Rückfall von Einstellung() -- der Abschnitt trägt noch
-- den Merker "gelegt".
local VORGABE = {}
-- Ab welcher Stufe gefärbt wird, wenn der Eintrag nichts sagt.
-- 2 = tankend.
local AB_STUFE_VORGABE = 2
-- Was gilt, wenn ein Eintrag keine brauchbare Farbe traegt.
local FARBE_VORGABE = {1, 0.1, 0.1, 1}

-------------------------------------------------
-- Einstellung
-------------------------------------------------
-- Der Abschnitt wird angelegt, wenn er fehlt: dann kann der Nutzer die
-- Farbe ändern, auch bevor Kern/Speicher.lua die Vorgaben kennt.
--
-- JE RAHMEN, seit 0.7.1: SanaDB["rahmen"][<rahmen>]["aggro"].
-- Sp.Rahmenteil legt an, was fehlt, und fällt ohne Rahmen auf den
-- Gruppenrahmen zurück.
--
-- WARUM (rahmen) UND NICHT (knopf): dieses Modul sieht nie einen Knopf.
-- Es gibt Rahmen/Indikator.lua eine Füllfunktion, und die bekommt seit
-- 0.7.1 den Rahmenschlüssel als vierten Wert gereicht. Ein Knopf wäre
-- dort ohnehin nicht zu haben -- die Vorschau des Designers hat keinen.
local function Einstellung(rahmen)
    if type(Sp) ~= "table" or type(Sp.Rahmenteil) ~= "function" then
        return VORGABE
    end
    local t = W.Ruf(Sp.Rahmenteil, rahmen, ABSCHNITT)
    if type(t) ~= "table" then return VORGABE end
    if type(Sp.Auffuellen) == "function" then Sp.Auffuellen(t, VORGABE) end
    return t
end
M.Einstellung = Einstellung

-- Welcher Rahmen gilt, wenn die Füllfunktion keinen mitbekommt. Das ist
-- der Vorschauweg des Designers; dort ist der Gruppenrahmen die Wahl,
-- weil der Vorgabe-Indikator in der Gruppenvorlage steht.
local function RahmenOder(rahmen)
    if type(rahmen) == "string" and rahmen ~= "" then return rahmen end
    return (type(Sp) == "table" and Sp.RAHMEN_VORGABE) or "gruppe"
end

-- AB WELCHER STUFE GEFAERBT WIRD -- SEIT 0.67.0 AM EINTRAG.
--
-- Vorher je Rahmen, auf der Aggroseite. Der Nutzer wollte es im
-- Designer haben, und dort gehoert es auch hin: ein Knopf kann
-- mehrere Aggroindikatoren tragen, und sie sollen sich
-- unterscheiden duerfen -- ein Rand, der schon ab Stufe 1 gelb
-- laeuft, neben einem Balken, der erst ab Stufe 2 rot wird.
--
-- DER RAHMENABSCHNITT WIRD NICHT MEHR GEFRAGT. Eine Rangfolge
-- "Eintrag, sonst Rahmen" waere zwei Bedienelemente fuer dieselbe
-- Sache an zwei Orten, und niemand wuesste, welches gilt (Regel 11).
local function AbStufe(eintrag)
    local n = W.Zahl(type(eintrag) == "table" and eintrag.aggroAbStufe or nil)
    if not n then return AB_STUFE_VORGABE end
    if n < 1 then return 1 end
    if n > 3 then return 3 end
    return n
end

-- DIE AGGROFARBE IST DIE FARBE DES INDIKATORS (0.80.0).
--
-- Bis 0.79.1 kam sie aus dem Rahmenabschnitt
-- (rahmen[<r>].aggro.farbe, gestellt auf der Seite "Aggro"), und das
-- Feld "Farbe" am Aggroindikator im Designer wirkte nicht -- zwei
-- Stellen fuer eine Farbe, eine davon tot. Verlangt: "der
-- Navigationspunkt Aggroanzeige kann auch aufgelöst werden und in den
-- Indikator integriert werden". Jetzt gibt es eine Stelle, und sie
-- steht da, wo Stufe und Statusfarbe schon seit 0.66.0 stehen.
-- Die alte Farbe traegt Kern/Speicher einmalig in die Indikatoren.
local function EigeneFarbe(eintrag)
    local f = type(eintrag) == "table" and eintrag.farbe or nil
    if type(f) ~= "table" then f = FARBE_VORGABE end
    local r, g, b, a = W.Zahl(f[1]), W.Zahl(f[2]), W.Zahl(f[3]), W.Zahl(f[4])
    if not r or not g or not b then
        local v = FARBE_VORGABE
        r, g, b, a = v[1], v[2], v[3], v[4]
    end
    return r, g, b, a or 1
end

-------------------------------------------------
-- Färben
-------------------------------------------------
-- Die Grundfarbe über I.Faerben und nicht selbst an den Kanten: die Art
-- "rahmen" sind vier dünne Flächen in teil.kanten, und wie die zu
-- färben sind, weiß Rahmen/Indikator.lua. Hier würde es nur ein
-- zweites Mal stehen.
-- VORWAERTSDEKLARIERT: AugeFaerben steht weiter unten bei der
-- Animation, wird aber schon hier gebraucht. Dieselbe Form wie
-- FeldBauen in Oberflaeche/Fenster -- die Funktion gehoert
-- inhaltlich zum Lauflicht und soll nicht vor die Farbe wandern.
local AugeFaerben
local AUGE_GRUND

local function Faerben(teil, r, g, b, a)
    local I = S.rahmen.indikator
    if type(I) ~= "table" or type(I.Faerben) ~= "function" then return false end
    local gut = W.Gelingt(I.Faerben, teil, r, g, b, a)
    -- DAS AUGE DES LAUFLICHTS MIT (0.66.1). I.Faerben kennt es nicht
    -- -- es ist keine Region einer Indikatorart, sondern etwas, das
    -- dieses Modul selbst angelegt hat. Ohne diese zwei Zeilen lief
    -- es weiter, wenn gar kein Aggro anlag.
    -- DAS LAUFLICHT MIT: seine zwei Haelften bekommen den Verlauf in
    -- derselben Farbe und mit demselben Alpha -- so folgt es der
    -- Sichtbarkeit, ohne dass irgendwo "wenn Aggro" stehen muss.
    -- AN DER RICHTUNG UND NICHT AN DEN TEXTUREN: ein Teil aus dem
    -- Vorrat bringt die zwei Haelften mit, auch wenn jetzt ein
    -- Blinken gewaehlt ist. "if teil.sanaAggroLinks" stand hier und
    -- dunkelte dann auch einen blinkenden Rahmen ab -- gefunden vom
    -- Lauf, nicht im Spiel.
    if teil.sanaAggroRichtung then
        AugeFaerben(teil, r, g, b, a, teil.sanaAggroRichtung)
        -- UND DER GRUND DARUNTER WIRD ABGEDUNKELT, wie im Vorgänger: ein
        -- helles Licht auf einer ebenso hellen Flaeche waere nicht zu
        -- sehen. Nur beim Lauflicht -- bei Blinken und Pulsieren soll
        -- die Flaeche ihre volle Farbe behalten.
        local I2 = S.rahmen.indikator
        if type(I2) == "table" and type(I2.Faerben) == "function" then
            W.Gelingt(I2.Faerben, teil, r * AUGE_GRUND, g * AUGE_GRUND,
                b * AUGE_GRUND, a)
        end
    end
    return gut
end

-- Die Scheitelfarbe dagegen muss hier gesetzt werden: für
-- SetVertexColorFromBoolean gibt es in Rahmen/Indikator.lua nichts.
-- Welche Region die Farbe trägt, hängt an der Art; i läuft bis 4,
-- weil ein "rahmen" vier Kanten hat. Mit Index statt mit einer Tabelle,
-- damit im Schlachtzug je Ereignis kein Müll anfällt.
-- PLATZ 5 IST DAS AUGE DES LAUFLICHTS (0.66.1).
--
-- Es muss dieselbe Farbe und dasselbe Alpha bekommen wie alles
-- andere am Teil, sonst laeuft es weiter, wenn gar kein Aggro
-- anliegt -- genau so gemeldet: "ausserhalb des Kampfes laeuft die
-- Animation zwar aber da sollte ich gar nichts sehen".
--
-- UEBER DIESE EINE STELLE und nicht mit einem eigenen Zweig je Weg:
-- Region ist der gemeinsame Nenner von JedeRegion, und damit faerbt
-- der Maschinenweg es mit, OHNE den Aggrozustand zu lesen. Im Kampf
-- ist der ein Geheimwert -- eine eigene Weiche "zeige das Auge, wenn
-- Aggro" waere dort gar nicht zu haben.
local function Region(teil, i)
    -- PLATZ 5 UND 6 SIND DIE ZWEI HAELFTEN DES LAUFLICHTS (0.66.2).
    --
    -- Nicht das Auge selbst: das ist seit 0.66.2 ein FRAME, und
    -- SetColorTexture oder SetVertexColorFromBoolean gehen darauf
    -- nicht. Die Farbe tragen seine zwei Texturen.
    --
    -- WAS DER MASCHINENWEG DAMIT TUT, steht hier ehrlich: er setzt
    -- die Vertexfarbe, und die ueberschreibt den Verlauf (beide
    -- schreiben denselben Kanal, der spaetere gewinnt -- dieselbe
    -- Falle wie bei der Dispelflut in 0.40.0). Im Kampf ist das
    -- Lauflicht also einfarbig statt verlaufend. Das ist der Preis
    -- dafuer, dass es ueberhaupt der Sichtbarkeit folgt, ohne den
    -- Aggrozustand zu lesen -- und der ist dort ein Geheimwert.
    if i == 5 then return teil.sanaAggroLinks end
    if i == 6 then return teil.sanaAggroRechts end
    if teil.art == "rahmen" then
        local k = teil.kanten
        return type(k) == "table" and k[i] or nil
    end
    if i > 1 then return nil end
    if teil.art == "kasten" then return teil.flaeche end
    return teil.region
end

-- Ruft methode auf jeder farbtragenden Region. Die Argumente gehen
-- unangesehen durch -- einer davon darf ein Geheimwert sein.
M.Region = Region

local function JedeRegion(teil, methode, ...)
    local gut, eine = true, false
    -- BIS 6 SEIT 0.66.2: vier Kanten hat ein Rahmen, dazu die zwei
    -- Haelften des Lauflichts (siehe Region).
    for i = 1, 6 do
        local region = Region(teil, i)
        if region then
            eine = true
            if not W.Gelingt(region[methode], region, ...) then gut = false end
        end
    end
    return gut and eine
end

M.JedeRegion = JedeRegion

-- Kann eine Region eine Farbe aus einem Wahrheitswert nehmen? Einmal an
-- einer Wegwerftextur geprüft -- ob es die Methode auf BEIDEN Clients
-- gibt, ist nicht belegt.
local KANN_MASCHINE = W.Bool(W.Ruf(function()
    local f = CreateFrame("Frame")
    local t = W.Ruf(f.CreateTexture, f, nil, "ARTWORK")
    return t ~= nil and type(t.SetVertexColorFromBoolean) == "function"
end), false)

-- SetVertexColorFromBoolean will zwei ColorMixin, keine vier Zahlen.
-- Weiß und durchsichtiges Weiß: die Scheitelfarbe MULTIPLIZIERT die
-- Grundfarbe. So entscheidet die Maschine nur sichtbar/unsichtbar, und
-- die Farbe bleibt die eingestellte -- auf beiden Wegen dieselbe.
local weissAn, weissAus
local function Weisstoene()
    if weissAn and weissAus then return weissAn, weissAus end
    if type(_G.CreateColor) ~= "function" then return nil end
    weissAn = W.Ruf(CreateColor, 1, 1, 1, 1)
    weissAus = W.Ruf(CreateColor, 1, 1, 1, 0)
    if not weissAn or not weissAus then
        weissAn, weissAus = nil, nil
        return nil
    end
    return weissAn, weissAus
end

-- Nach dem Maschinenweg steht auf den Regionen eine Scheitelfarbe, die
-- jedes spätere SetColorTexture multipliziert -- ein Alpha 0 von vorhin
-- würde die Anzeige stumm halten. Also zurück auf deckendes Weiß,
-- sobald wieder der Vergleichsweg färbt.
local function ScheitelLoesen(teil)
    if not teil.maschine then return end
    JedeRegion(teil, "SetVertexColor", 1, 1, 1, 1)
    teil.maschine = nil
end

-------------------------------------------------
-- Die beiden Wege
-------------------------------------------------
-- Ist die Bedrohungslage dieser Charakter gerade geheim? Das Prädikat
-- selbst ist nicht geheim. Fehlt es, gilt "nein": dann ist der Client
-- älter als die Geheimwerte und der Vergleich war immer erlaubt.
local function GeheimJetzt(charakter)
    local c = _G.C_Secrets
    local fn = type(c) == "table" and c.ShouldUnitThreatStateBeSecret or nil
    if type(fn) ~= "function" then return false end
    local wert = W.Ruf(fn, charakter)
    if not W.Lesbar(wert) then return true end      -- im Zweifel vorsichtig
    if wert == nil then return false end
    return wert and true or false
end
M.GeheimJetzt = GeheimJetzt

-- true, wenn gefärbt wurde. false heißt "Stufe nicht lesbar" -- dann
-- versucht der Aufrufer die Maschine.
local function VergleichsWeg(teil, eintrag, charakter, rahmen)
    local roh = W.Ruf(UnitThreatSituation, charakter)
    -- Erst Lesbar, dann Zahl: W.Zahl würde "geheim" und "keine
    -- Bedrohung" in denselben Topf werfen, und das sind zwei ganz
    -- verschiedene Lagen.
    if not W.Lesbar(roh) then return false end
    local stufe = W.Zahl(roh)                       -- nil: keine Bedrohung
    ScheitelLoesen(teil)

    local r, g, b, a = EigeneFarbe(eintrag)
    if stufe == nil or stufe < AbStufe(eintrag) then
        -- Dieselbe Farbe, nur unsichtbar. Ein Hide wäre hier erlaubt --
        -- die Stufe ist ja lesbar --, wäre aber der einzige Weg, den
        -- der Maschinenweg nicht gehen kann. Zwei verschiedene Arten,
        -- "kein Aggro" zu zeigen, will niemand pflegen.
        Faerben(teil, r, g, b, 0)
        return true
    end

    -- DIE STATUSFARBE, seit 0.67.0 ebenfalls am Eintrag.
    if type(eintrag) == "table" and eintrag.aggroStatusFarbe == true then
        -- GetThreatStatusColor ist "AllowedWhenUntainted": ein Addon
        -- darf ihr KEINEN Geheimwert reichen. stufe ist hier durch
        -- W.Lesbar gegangen, also eine gewöhnliche Zahl.
        local sr, sg, sb = W.Ruf(GetThreatStatusColor, stufe)
        sr, sg, sb = W.Zahl(sr), W.Zahl(sg), W.Zahl(sb)
        if sr and sg and sb then r, g, b = sr, sg, sb end
    end
    Faerben(teil, r, g, b, a)
    return true
end

local function MaschinenWeg(teil, eintrag, charakter)
    if not KANN_MASCHINE then return false end
    local an, aus = Weisstoene()
    if not an then return false end

    -- UnitDetailedThreatSituation(charakter, "target"): tankt DIESE
    -- Charakter mein Ziel? isTanking ist ein Wahrheitswert und darf geheim
    -- sein. Er wird nicht angesehen -- kein Vergleich, kein "not" --,
    -- sondern weitergereicht.
    local wahr = W.Ruf(UnitDetailedThreatSituation, charakter, "target")
    -- MayReturnNothing: nichts geliefert heißt nichts zu färben. Der
    -- Vergleich mit nil ist nur erlaubt, WEIL er hinter W.Lesbar steht.
    --
    -- UND DANN UNSICHTBAR, SEIT 0.168.2 -- nicht "false". Mit false
    -- fiel Fuellen auf "nichts tun", und die letzte Farbe blieb
    -- stehen: wer im Kampf sein Ziel verlor oder wechselte, behielt
    -- den Rahmen des alten Ziels. Lesbar nichts geliefert IST eine
    -- Antwort: kein Ziel oder nicht auf dessen Liste, also kein Aggro.
    -- Dieselbe Art wie im Vergleichsweg: die Farbe mit Alpha 0.
    if W.Lesbar(wahr) and wahr == nil then
        ScheitelLoesen(teil)
        local r, g, b = EigeneFarbe(eintrag)
        Faerben(teil, r, g, b, 0)
        return true
    end

    -- Erst die Grundfarbe, dann die Maschine darüber. statusFarbe
    -- bleibt hier ohne Wirkung: die Stufe ist nicht lesbar.
    local r, g, b, a = EigeneFarbe(eintrag)
    Faerben(teil, r, g, b, a)
    if not JedeRegion(teil, "SetVertexColorFromBoolean", wahr, an, aus) then
        return false
    end
    teil.maschine = true
    return true
end

-------------------------------------------------
-- Die Füllfunktion, die die Quelle anmeldet
-------------------------------------------------
-------------------------------------------------
-- DIE ANIMATION (0.66.0)
--
-- Verlangt: "fuer den Aggroindikator moechte ich Animationen in der
-- Flaeche einstellen koennen zum einen ein blinken und zum anderen
-- der pulsierende Effekt den wir im Vorgänger eingebaut mit der
-- Moeglichkeit Animationen auch zu drehen damit sie auch vertikal
-- laufen koennen".
--
-- DIE TECHNIK KOMMT AUS DEM EIGENEN VORGÄNGER, nicht aus
-- Vorbild: Indicators/Built-in.lua, Abschnitt "aggro blink"
-- (I.CreateAggroBlink), in beiden Zweigen zeichengleich. Geholt ist
-- die ERKENNTNIS, nicht die Datei -- in Sanas Begriffen neu gebaut,
-- mit Sanas Feldnamen und Sanas Wertebereichen.
--
-- DIE WICHTIGSTE ERKENNTNIS VON DORT: Blinken und Pulsieren sind
-- DIESELBE Animation. Der Vorgänger schaltet drei Werte um und hat damit
-- beide (Built-in.lua:2355-2364):
--
--     blink:    REPEAT . bis 0    . NONE   . 0,5 s
--     pulse:    BOUNCE . bis 0,15 . IN_OUT . 0,6 s
--
-- Ein zweiter Apparat waere eine zweite Wahrheit ueber dieselbe
-- Sache (Regel 11). Darum steht hier EINE Tabelle und keine zwei
-- Zweige.
--
-- UND "DREHEN" BRAUCHT KEINE DREHUNG. Das Lauflicht laeuft ueber
-- eine Translation; Richtung und Weg stecken beide in SetOffset. Aus
-- waagerecht wird senkrecht, indem zwei Zahlen und zwei Anker
-- tauschen. Eine echte Rotation waere der schlechtere Weg: sie zieht
-- SecretAspect.Rotation nach sich (SimpleTextureBaseAPI-
-- Documentation.lua:527-537), beschneidet an den Texturgrenzen, und
-- Blizzard haelt fuer sie einen eigenen ForbiddenAspect vor
-- (QueryRotation). Der Vorgänger loest es ebenso (Built-in.lua:2280-2308).
--
-- WAS BLIZZARD SCHON HAT UND WAS NICHT: AnimateWhileShownTemplate und
-- SyncedAnimGroupTemplate (Blizzard_SharedXML/AnimationTemplates.xml:
-- 33-48) sind frei verwendbar und erledigen Start/Stopp und
-- Phasengleichheit. Beides wird genutzt, wo es geht -- fertige Optik
-- gibt es dagegen nicht zum Mitnehmen (alle Glow-Vorlagen haengen an
-- Blizzards eigenen Rahmen und Atlanten).
--
-- EIN GEHEIMWERT GEHT HIER NICHT HINEIN, und das ist kein Zufall:
-- SetFromAlpha und SetToAlpha sind AllowedWhenUntainted
-- (SimpleAnimAlphaAPIDocumentation.lua:38-52) -- ein Addon darf
-- ihnen keinen Geheimwert geben. Die Werte hier sind feste
-- Einstellungen, also unbedenklich. Die FARBE des Aggrorahmens geht
-- weiter ihren eigenen Weg (VergleichsWeg/MaschinenWeg) und wird von
-- der Animation nicht angefasst.
-------------------------------------------------
local ANIM = {
    -- art = {bis, schleife, glaettung, dauer, laeuft}
    ["blinken"]   = {0.00, "REPEAT", "NONE",   0.5},
    ["pulsieren"] = {0.15, "BOUNCE", "IN_OUT", 0.6},
    ["lauflicht"] = {nil,  "BOUNCE", "IN_OUT", 0.8, "waagerecht"},
    ["lauflichtSenkrecht"] = {nil, "BOUNCE", "IN_OUT", 0.8, "senkrecht"},
}
M.ANIM = ANIM

-- Tempo in Prozent -> Teiler. 100 ist die Grunddauer der Art.
-- GEKLEMMT WIE IM VORGÄNGER: unter 10 Prozent stuende die Animation
-- praktisch still, und eine Dauer von 60 Sekunden sieht aus wie
-- "kaputt" und nicht wie "langsam".
local function Tempo(eintrag)
    local p = W.Zahl(type(eintrag) == "table" and eintrag.aggroTempo or nil)
    if not p then p = 100 end
    if p < 25 then p = 25 elseif p > 300 then p = 300 end
    return p / 100
end
M.Tempo = Tempo

-- Welche Art gilt. Ein unbekannter Name ist "aus" und nicht etwa
-- "blinken": wer sich vertippt, soll nichts sehen und nicht etwas
-- Falsches.
local function Effekt(eintrag)
    local name = type(eintrag) == "table" and eintrag.aggroEffekt or nil
    if type(name) ~= "string" then return nil end
    return ANIM[name] and name or nil
end
M.Effekt = Effekt

-- Die Animation anhalten und den Grundzustand wiederherstellen.
--
-- DAS IST DIE VORRATSFALLE, und sie ist hier besonders bissig: ein
-- Teil geht nach I.Loesen in den Vorrat zurueck, und eine laufende
-- Animation liefe dort WEITER -- beim naechsten Gebrauch blinkte
-- dann ein Textindikator. Darum meldet dieses Modul ein "loesen" an
-- (I.QuelleAnmelden), und I.Loesen ruft es.
local function AnimationLoesen(teil)
    if type(teil) ~= "table" then return end
    -- DEN MERKER ZURUECK (0.66.1): sonst haelt AnimationStellen die
    -- Animation beim naechsten Mal fuer "laeuft schon" und startet
    -- sie nie wieder.
    teil.sanaAggroStand = nil
    local g = teil.sanaAggroAnim
    if g then W.Gelingt(g.Stop, g) end
    local l = teil.sanaAggroLauf
    if l then W.Gelingt(l.Stop, l) end
    -- Die Deckkraft zurueck auf voll: eine Animation, die bei 0,15
    -- angehalten wurde, liesse das Teil sonst blass im Vorrat liegen.
    if teil.region then W.Gelingt(teil.region.SetAlpha, teil.region, 1) end
    local auge = teil.sanaAggroAuge
    if auge then W.Gelingt(auge.Hide, auge) end
    teil.sanaAggroRichtung = nil
end
M.AnimationLoesen = AnimationLoesen

-- Die Alpha-Gruppe: EINE Animation fuer Blinken UND Pulsieren.
--
-- Sie wird am Teil gemerkt und beim naechsten Mal NEU GESTELLT, nicht
-- neu gebaut -- in WoW laesst sich eine Animationsgruppe nicht
-- loeschen, und ein Teil aus dem Vorrat haette sonst bei jedem
-- Gebrauch eine Gruppe mehr.
local function AlphaGruppe(teil, satz, tempo)
    local region = teil.region
    if type(region) ~= "table" then return nil end
    local g = teil.sanaAggroAnim
    if not g then
        if type(region.CreateAnimationGroup) ~= "function" then return nil end
        g = W.Ruf(region.CreateAnimationGroup, region)
        if type(g) ~= "table" then return nil end
        local a = W.Ruf(g.CreateAnimation, g, "Alpha")
        if type(a) ~= "table" then return nil end
        teil.sanaAggroAnim, teil.sanaAggroAlpha = g, a
    end
    local a = teil.sanaAggroAlpha
    if type(a) ~= "table" then return nil end
    W.Gelingt(a.SetFromAlpha, a, 1)
    W.Gelingt(a.SetToAlpha, a, satz[1])
    W.Gelingt(a.SetDuration, a, satz[4] / tempo)
    W.Gelingt(a.SetSmoothing, a, satz[3])
    W.Gelingt(g.SetLooping, g, satz[2])
    return g
end

-- Das Lauflicht: eine eigene Flaeche, die ueber den Indikator wandert.
--
-- WARUM EINE EIGENE FLAECHE und nicht die Deckkraft des Teils: ein
-- Lauflicht hat eine LAGE, und die laesst sich an einem Alpha nicht
-- ausdruecken. Der Vorgänger macht es ebenso (ein zweiter Frame "auge" mit
-- zwei Verlaufstexturen, Built-in.lua:2263-2278).
--
-- SENKRECHT IST DIESELBE ANIMATION mit getauschten Zahlen: andere
-- Anker, andere Masse, SetOffset(0, -dy) statt (dx, 0). Keine
-- Drehung, keine zweite Textur, keine zweite Rechnung.
-- DAS LAUFLICHT, nach dem Vorbild des eigenen Vorgängers (0.66.2)
--
-- Gemeldet: "Pulsieren geht das Lauflicht leider noch nicht, das ist
-- einfach nur ein Balken ohne Animation, muesstest du doch aus dem Vorgänger
-- eins zu eins uebernehmen koennen, ist ja auch unser code".
--
-- Beides stimmte, und es waren zwei verschiedene Fehler:
--
-- 1. ES BEWEGTE SICH NICHT. Die Animationsgruppe hing an der REGION
--    und zielte ueber SetTarget auf eine Textur. Der Vorgänger haengt sie
--    an das AUGE SELBST und setzt gar kein Ziel -- eine Translation
--    ohne Target wirkt auf den Besitzer der Gruppe
--    (Indicators/Built-in.lua:2273-2276). Das ist der Weg, der
--    nachweislich laeuft.
--
-- 2. ES WAR NUR EIN BALKEN. Das Auge war EINE einfarbige Flaeche.
--    Im Vorgänger sind es ZWEI Verlaufshaelften (ebd. 2269-2272, 2311-2325):
--    von durchsichtig nach voll und wieder zurueck. Erst das macht
--    aus dem Balken ein Auge, das durch die Leiste gleitet.
--
-- DAZU DER ABGEDUNKELTE GRUND: der Vorgänger setzt die Flaeche auf 15
-- Prozent der Farbe (ebd. 2314), damit sich das Auge abhebt. Ohne
-- das liefe ein helles Licht ueber eine ebenso helle Flaeche.
AUGE_GRUND = 0.15

-- Die Masse des Lauflichts: Anker, Dicke und Weg.
--
-- EIGENE FUNKTION, weil sie auch ohne Neustart gebraucht wird:
-- aendert sich die Groesse des Knopfes, muss der Weg nachgezogen
-- werden -- die Animation soll dabei aber WEITERLAUFEN.
local function LaufMasse(teil, richtung)
    local region = teil.region
    local auge = teil.sanaAggroAuge
    if type(region) ~= "table" or type(auge) ~= "table" then return nil end
    local links, rechts = teil.sanaAggroLinks, teil.sanaAggroRechts
    if type(links) ~= "table" or type(rechts) ~= "table" then return nil end

    local b = W.Zahl(W.Ruf(region.GetWidth, region)) or 0
    local h = W.Zahl(W.Ruf(region.GetHeight, region)) or 0
    if b <= 0 or h <= 0 then return nil end

    -- DIE DICKE: so dick wie die Querseite, mindestens ein Viertel
    -- der Strecke -- und HOECHSTENS die halbe Strecke, sonst bleibt
    -- kein Weg. Der letzte Riegel ist Sanas Zutat: ohne ihn war das
    -- senkrechte Licht auf einem flachen Kasten so dick wie der ganze
    -- Weg (gemessen in 0.66.0, dy war null).
    local dx, dy = 0, 0
    auge:ClearAllPoints()
    links:ClearAllPoints()
    rechts:ClearAllPoints()
    if richtung == "senkrecht" then
        local hoehe = math.min(h * 0.5, math.max(b, h * 0.25))
        W.Gelingt(auge.SetPoint, auge, "TOPLEFT", region, "TOPLEFT", 0, 0)
        W.Gelingt(auge.SetPoint, auge, "TOPRIGHT", region, "TOPRIGHT", 0, 0)
        W.Gelingt(auge.SetHeight, auge, hoehe)
        -- Obere und untere Haelfte des Auges.
        W.Gelingt(links.SetPoint, links, "TOPLEFT")
        W.Gelingt(links.SetPoint, links, "BOTTOMRIGHT", auge, "RIGHT")
        W.Gelingt(rechts.SetPoint, rechts, "TOPLEFT", auge, "LEFT")
        W.Gelingt(rechts.SetPoint, rechts, "BOTTOMRIGHT")
        dy = -(h - hoehe)
    else
        local breite = math.min(b * 0.5, math.max(h, b * 0.25))
        W.Gelingt(auge.SetPoint, auge, "TOPLEFT", region, "TOPLEFT", 0, 0)
        W.Gelingt(auge.SetPoint, auge, "BOTTOMLEFT", region, "BOTTOMLEFT",
            0, 0)
        W.Gelingt(auge.SetWidth, auge, breite)
        -- Linke und rechte Haelfte.
        W.Gelingt(links.SetPoint, links, "TOPLEFT")
        W.Gelingt(links.SetPoint, links, "BOTTOMRIGHT", auge, "BOTTOM")
        W.Gelingt(rechts.SetPoint, rechts, "TOPLEFT", auge, "TOP")
        W.Gelingt(rechts.SetPoint, rechts, "BOTTOMRIGHT")
        dx = b - breite
    end

    local t = teil.sanaAggroWeg
    if type(t) == "table" then W.Gelingt(t.SetOffset, t, dx, dy) end
    return dx, dy
end

-- Die zwei Verlaufshaelften faerben: von durchsichtig nach voll und
-- zurueck. DAS MACHT DAS AUGE.
--
-- WAAGERECHT laeuft der Verlauf waagerecht, senkrecht senkrecht --
-- sonst saehe man eine Kante statt eines Gleitens. Die Reihenfolge
-- der beiden Farben ist je Haelfte umgekehrt, damit die Mitte hell
-- ist und beide Enden auslaufen.
function AugeFaerben(teil, r, g, b, a, richtung)
    local links, rechts = teil.sanaAggroLinks, teil.sanaAggroRechts
    if type(links) ~= "table" or type(rechts) ~= "table" then return end
    if type(CreateColor) ~= "function" then return end
    local voll = W.Ruf(CreateColor, r, g, b, a or 1)
    local leer = W.Ruf(CreateColor, r, g, b, 0)
    if type(voll) ~= "table" or type(leer) ~= "table" then return end
    local achse = (richtung == "senkrecht") and "VERTICAL" or "HORIZONTAL"
    if richtung == "senkrecht" then
        W.Gelingt(links.SetGradient, links, achse, voll, leer)
        W.Gelingt(rechts.SetGradient, rechts, achse, leer, voll)
    else
        W.Gelingt(links.SetGradient, links, achse, leer, voll)
        W.Gelingt(rechts.SetGradient, rechts, achse, voll, leer)
    end
end

local function LaufGruppe(teil, satz, tempo, richtung)
    local region = teil.region
    if type(region) ~= "table" then return nil end
    local auge = teil.sanaAggroAuge
    if not auge then
        if type(CreateFrame) ~= "function" then return nil end
        -- EIN EIGENER FRAME und keine Textur: die Animationsgruppe
        -- gehoert ihm, und eine Translation ohne Ziel bewegt ihren
        -- Besitzer. So macht es der Vorgänger, und so bewegt es sich.
        auge = W.Ruf(CreateFrame, "Frame", nil, region)
        if type(auge) ~= "table" then return nil end
        teil.sanaAggroAuge = auge
        local l = W.Ruf(auge.CreateTexture, auge, nil, "ARTWORK")
        local rr = W.Ruf(auge.CreateTexture, auge, nil, "ARTWORK")
        if type(l) ~= "table" or type(rr) ~= "table" then return nil end
        -- Eine weisse Flaeche als Traeger: die FARBE kommt aus dem
        -- Verlauf, nicht aus der Datei.
        W.Gelingt(l.SetColorTexture, l, 1, 1, 1, 1)
        W.Gelingt(rr.SetColorTexture, rr, 1, 1, 1, 1)
        teil.sanaAggroLinks, teil.sanaAggroRechts = l, rr
    end

    local g = teil.sanaAggroLauf
    if not g then
        if type(auge.CreateAnimationGroup) ~= "function" then return nil end
        -- AM AUGE und nicht an der Region -- siehe oben.
        g = W.Ruf(auge.CreateAnimationGroup, auge)
        if type(g) ~= "table" then return nil end
        local t = W.Ruf(g.CreateAnimation, g, "Translation")
        if type(t) ~= "table" then return nil end
        -- KEIN SetTarget: ohne Ziel wirkt die Animation auf den
        -- Besitzer der Gruppe, also auf das Auge.
        teil.sanaAggroLauf, teil.sanaAggroWeg = g, t
    end
    local t = teil.sanaAggroWeg
    if type(t) ~= "table" then return nil end
    if not LaufMasse(teil, richtung) then return nil end
    W.Gelingt(t.SetDuration, t, satz[4] / tempo)
    W.Gelingt(t.SetSmoothing, t, satz[3])
    W.Gelingt(g.SetLooping, g, satz[2])
    W.Gelingt(auge.Show, auge)
    -- DIE RICHTUNG AM TEIL MERKEN: Faerben laeuft spaeter und muss
    -- wissen, welche Achse der Verlauf nimmt. Ein zweites Lesen des
    -- Eintrags dort waere eine zweite Stelle, die die Weiche kennt.
    teil.sanaAggroRichtung = richtung
    return g
end

-- DIE EINE STELLE, die aus dem Eintrag eine laufende Animation macht.
--
-- IM GLEICHTAKT ODER NICHT: Blizzards PlaySynced
-- (Blizzard_SharedXML/AnimationTemplates.lua:36-68) laesst alle
-- Gruppen mit demselben Schluessel phasengleich laufen. Ohne das
-- startet jeder Knopf bei seinem eigenen Aggro, und vierzig Rahmen
-- pulsen gegeneinander -- genau der Zustand, den der Vorgänger heute hat.
-- Kann der Client es nicht, wird gewoehnlich gespielt; ein Gleichtakt,
-- den es nicht gibt, ist kein Grund, gar nicht zu blinken.
-- DER SCHLUESSEL AUS S.PRAEFIX und nicht hingeschrieben: der Name
-- des Addons steht an EINER Stelle (Kern/Kennung.lua), und ein
-- Trockenlauf wacht darueber. Er muss nur innerhalb Sanas eindeutig
-- sein -- phasengleich laufen sollen Sanas Aggrorahmen, nicht die
-- eines fremden Addons.
local SYNC = (S.PRAEFIX or "") .. "Aggro"

local function AnimationStellen(teil, eintrag)
    if type(teil) ~= "table" or type(teil.region) ~= "table" then return end
    local name = Effekt(eintrag)
    if not name then
        if teil.sanaAggroStand ~= nil then AnimationLoesen(teil) end
        teil.sanaAggroStand = nil
        return
    end
    local satz = ANIM[name]
    local tempo = Tempo(eintrag)

    -- NUR STELLEN, WENN SICH ETWAS GEAENDERT HAT (0.66.1).
    --
    -- Gemeldet: "im kampf keine Animation". Der Grund war hier:
    -- Fuellen laeuft bei JEDEM Bedrohungsereignis, und diese Funktion
    -- hielt die Animation jedes Mal an und startete sie neu. Im Kampf
    -- feuern die Ereignisse laufend -- die Animation sprang also
    -- staendig auf ihren Anfang zurueck und stand praktisch still.
    -- Gemessen: fuenf Fuell-Rufe ergaben sechs Starts und fuenf
    -- Stopps.
    --
    -- AUSSERHALB DES KAMPFES fiel es nicht auf, weil dort kaum ein
    -- Ereignis kommt -- darum sah es aus, als liefe sie nur dort.
    --
    -- DER MERKER TRAEGT ALLES, WAS DIE ANIMATION AUSMACHT: Art,
    -- Tempo und Gleichtakt. Ein vierter Wert, der sie veraendert,
    -- gehoert hier dazu, sonst bleibt er wirkungslos.
    local stand = name .. "/" .. tostring(tempo) .. "/"
        .. tostring(eintrag.aggroGleichtakt ~= false)
    -- DIE GRUPPE DER GEWAEHLTEN ART, nicht "irgendeine". Hier stand
    -- "sanaAggroAnim or sanaAggroLauf", und das war falsch: ein Teil
    -- aus dem Vorrat bringt beide mit, und bei einem Lauflicht wurde
    -- dann die ALPHA-Gruppe gefragt -- die steht still, also galt die
    -- Animation als "nicht laufend" und wurde jedes Mal neu
    -- gestartet. Genau der Fehler, den dieser Merker beheben soll,
    -- nur eine Art spaeter.
    local g = satz[5] and teil.sanaAggroLauf or teil.sanaAggroAnim
    if teil.sanaAggroStand == stand and g and W.Ruf(g.IsPlaying, g) then
        -- Die GROESSE kann sich geaendert haben, ohne dass die
        -- Einstellung es tat. Beim Lauflicht haengt der Weg daran --
        -- also nachmessen, aber nicht neu starten.
        if satz[5] then LaufMasse(teil, satz[5]) end
        return
    end
    teil.sanaAggroStand = stand

    -- IMMER BEIDE ANHALTEN, bevor umgestellt wird: wer von Blinken auf
    -- Lauflicht wechselt, haette sonst zwei laufende Gruppen. Der Vorgänger
    -- macht es an derselben Stelle ebenso (Built-in.lua:2348-2352).
    local alt = teil.sanaAggroAnim
    if alt then W.Gelingt(alt.Stop, alt) end
    local altL = teil.sanaAggroLauf
    if altL then W.Gelingt(altL.Stop, altL) end

    local g
    if satz[5] then
        g = LaufGruppe(teil, satz, tempo, satz[5])
        -- Die Deckkraft des Teils bleibt bei einem Lauflicht voll --
        -- sonst blinkte es zusaetzlich.
        W.Gelingt(teil.region.SetAlpha, teil.region, 1)
    else
        g = AlphaGruppe(teil, satz, tempo)
        local auge = teil.sanaAggroAuge
        if auge then W.Gelingt(auge.Hide, auge) end
        -- DIE RICHTUNG WEG: sie ist der Merker dafuer, dass gerade
        -- ein Lauflicht laeuft -- und Faerben dunkelt danach den
        -- Grund ab oder eben nicht.
        teil.sanaAggroRichtung = nil
    end
    if type(g) ~= "table" then return end

    local gleich = eintrag.aggroGleichtakt
    if gleich ~= false and type(g.PlaySynced) == "function" then
        if W.Gelingt(g.PlaySynced, g, false, SYNC) then return end
    end
    W.Gelingt(g.Play, g)
end
M.AnimationStellen = AnimationStellen
-- Für Module/Warnung (0.123.0): dieselbe Färbung samt Lauflicht.
M.Faerben = Faerben

local function Fuellen(teil, eintrag, charakter, rahmen)
    if type(teil) ~= "table" then return end
    rahmen = RahmenOder(rahmen)

    -- DIE ANIMATION ZUERST (0.66.0), und bei BEIDEN Wegen -- in der
    -- Vorschau wie am echten Knopf. Im Designer ist sie der ganze
    -- Zweck der Einstellung: wer ein Blinken waehlt, soll es sehen,
    -- ohne auf Aggro zu warten.
    --
    -- VOR DEM FAERBEN: die Animation setzt die Deckkraft des Teils,
    -- das Faerben seine Farbe. Beide fassen verschiedene Dinge an,
    -- die Reihenfolge ist also gleichgueltig -- sie steht hier oben,
    -- damit sie nicht in einem der beiden Rueckgabe-Zweige unten
    -- verlorengeht (VergleichsWeg und MaschinenWeg kehren zurueck,
    -- sobald sie greifen).
    AnimationStellen(teil, eintrag)

    if charakter == nil then
        -- Designer-Vorschau: feste Aggrofarbe, damit man sieht, wie es
        -- aussehen wird. Keine Charakter, keine Abfrage, nichts, was einen
        -- Anker geheim machen könnte.
        ScheitelLoesen(teil)
        local r, g, b, a = EigeneFarbe(eintrag)
        Faerben(teil, r, g, b, a)
        return
    end

    if not GeheimJetzt(charakter)
        and VergleichsWeg(teil, eintrag, charakter, rahmen) then return end
    if MaschinenWeg(teil, eintrag, charakter) then return end
    -- Weder lesen noch der Maschine reichen: die letzte Farbe bleibt
    -- stehen. Absichtlich nichts tun.
end
M.Fuellen = Fuellen

-------------------------------------------------
-- Anmelden
-------------------------------------------------
-- Fragen, nicht aus der Version schließen: welches der beiden
-- Ereignisse dieser Client kennt, entscheidet er selbst.
local function GueltigeEreignisse()
    local liste = {}
    local kann = S.kern.kann
    for i = 1, #EREIGNISSE do
        local name = EREIGNISSE[i]
        local gilt = true
        if type(kann) == "table" and type(kann.EreignisGilt) == "function" then
            gilt = W.Bool(W.Ruf(kann.EreignisGilt, name), false)
        end
        if gilt then liste[#liste + 1] = name end
    end
    return liste
end
M.GueltigeEreignisse = GueltigeEreignisse

local angemeldet = false

-- Fehlt QuelleAnmelden (ältere Fassung von Rahmen/Indikator.lua), läuft
-- diese Datei still durch. Kein Fehler: dann gibt es die Quelle eben
-- nicht, und der Rest des Addons merkt davon nichts.
local function Anmelden()
    if angemeldet then return true end
    local I = S.rahmen.indikator
    if type(I) ~= "table" or type(I.QuelleAnmelden) ~= "function" then
        return false
    end
    angemeldet = W.Gelingt(I.QuelleAnmelden, NAME, {
        beispiel = BEISPIEL,
        fuellen = Fuellen,
        -- SEIT 0.66.0: I.Loesen ruft das, bevor ein Teil in den
        -- Vorrat zurueckgeht. Ohne das liefe eine Animation dort
        -- WEITER, und beim naechsten Gebrauch blinkte ein
        -- Textindikator. Dieselbe Vorratsfalle wie bei der Farbe.
        loesen = AnimationLoesen,
        ereignisse = GueltigeEreignisse(),
        arten = {rahmen = true, kasten = true},
    })
    return angemeldet
end
M.Anmelden = Anmelden

Anmelden()

-------------------------------------------------
-- DIE BEDROHUNG IN PROZENT (0.162.0): die Quelle "aggroprozent"
--
-- Verlangt, nach der Auskunft zum Stand der Bedrohungsanzeige: "dann
-- jetzt die Prozentanzeige auch bereitstellen".
--
-- WOHER: UnitDetailedThreatSituation(unit, mob)
-- (UnitDocumentation.lua:1086) liefert als dritten Wert
-- scaledPercentage -- 100 heißt: zieht die Aufmerksamkeit des Gegners.
--
-- GEGEN WEN: die Funktion braucht einen Gegner.
--   * An einem FREUNDLICHEN Unitframe (Gruppe, Schlachtzug, Tanks):
--     die Bedrohung dieses Charakters bei MEINEM ZIEL.
--   * An einem ANGREIFBAREN (Ziel, Fokus, Boss): MEINE Bedrohung bei
--     diesem Gegner.
-- Ohne Ziel, ohne Gegner, ohne Bedrohung liefert sie nichts -- dann
-- steht der Text leer.
--
-- GEHEIM: SecretWhenUnitThreatValuesRestricted. Die Zahl wird darum
-- nie gerechnet, gerundet oder verglichen, sondern geht ungelesen in
-- SetFormattedText("%.0f%%") -- das nimmt Geheimwerte und rundet in
-- der Maschine.
-------------------------------------------------
local NAME_PROZENT = "aggroprozent"
M.NAME_PROZENT = NAME_PROZENT
local EREIGNISSE_PROZENT = {"UNIT_THREAT_SITUATION_UPDATE",
    "UNIT_THREAT_LIST_UPDATE", "PLAYER_TARGET_CHANGED"}

-- Wer gegen wen: (unit, mob).
local function ProzentPaar(charakter)
    if W.Bool(W.Ruf(UnitCanAttack, "player", charakter), false) then
        return "player", charakter
    end
    return charakter, "target"
end
M.ProzentPaar = ProzentPaar

local function ProzentFuellen(teil, eintrag, charakter)
    local region = teil and teil.region
    if type(region) ~= "table" then return end
    local r, g, b, a = EigeneFarbe(eintrag)
    W.Gelingt(region.SetTextColor, region, r, g, b, a)
    if charakter == nil then
        -- Die Vorschau des Designers: ein fester Beispielwert.
        W.Gelingt(region.SetText, region, "87%")
        return
    end
    local unit, mob = ProzentPaar(charakter)
    local ok, _, _, prozent = pcall(UnitDetailedThreatSituation, unit, mob)
    if not ok then
        W.Gelingt(region.SetText, region, "")
        return
    end
    -- "Nichts geliefert" (kein Ziel, keine Bedrohung) braucht keine
    -- eigene Frage: SetFormattedText nimmt für "%.0f" kein nil, der
    -- Aufruf scheitert, und der Text wird leer. Eine Gegenprobe auf
    -- eine eigene nil-Prüfung schlug nicht an -- darum steht sie nicht da.
    if not W.Gelingt(region.SetFormattedText, region, "%.0f%%", prozent) then
        W.Gelingt(region.SetText, region, "")
    end
end
M.ProzentFuellen = ProzentFuellen

do
    local I = S.rahmen.indikator
    -- Angemeldet wird IMMER; fehlt die Funktion des Clients, bleibt
    -- der Text leer (der pcall in ProzentFuellen fängt es).
    if type(I) == "table" and type(I.QuelleAnmelden) == "function" then
        local liste = {}
        local kann = S.kern.kann
        for _, name in ipairs(EREIGNISSE_PROZENT) do
            local gilt = true
            if type(kann) == "table" and type(kann.EreignisGilt) == "function" then
                gilt = W.Bool(W.Ruf(kann.EreignisGilt, name), false)
            end
            if gilt then liste[#liste + 1] = name end
        end
        M.prozentAngemeldet = W.Gelingt(I.QuelleAnmelden, NAME_PROZENT, {
            beispiel = "87%",
            fuellen = ProzentFuellen,
            ereignisse = liste,
            arten = {text = true},
            -- UNIT_THREAT_LIST_UPDATE trägt den Token des GEGNERS; die
            -- Zahl ändert sich aber an jedem, der bei ihm auf der Liste
            -- steht. Darum an alle Knöpfe.
            -- NUR BEI DIESEM EINEN EREIGNIS, seit 0.168.2:
            -- UNIT_THREAT_SITUATION_UPDATE trägt den Betroffenen
            -- selbst, und PLAYER_TARGET_CHANGED trägt nichts und geht
            -- darum ohnehin an jeden.
            alle = {UNIT_THREAT_LIST_UPDATE = true},
        })
    end
end

-------------------------------------------------
-- Der Vorgabe-Indikator in der Gruppenvorlage
--
-- Genau EINMAL. Kern/Vorlage.lua löst dasselbe Problem mit dem Merker
-- "eingerichtet" je Vorlage: wer alles gelöscht hat, soll es beim
-- nächsten Laden nicht zurückbekommen. Hier derselbe Gedanke mit einem
-- eigenen Merker, denn die Gruppenvorlage ist zu dem Zeitpunkt längst
-- eingerichtet.
--
-- UND WEITER NUR IN DIE GRUPPENVORLAGE, auch seit es sechs gibt
-- (0.9.4). Zwei Gründe:
--
--   * Die fünf Charaktervorlagen hatten bis 0.9.3 keinen
--     Aggro-Indikator. Legte er sich jetzt in alle sechs, bekämen
--     Spieler-, Ziel-, Fokus- und Begleiterrahmen nach dem Laden
--     plötzlich einen roten Ring -- und "nach dem Laden darf sich
--     sichtbar nichts ändern" ist die Bedingung der ganzen Wanderung.
--   * Der Merker trägt damit von selbst je Vorlage: er liegt unter
--     SanaDB["rahmen"]["gruppe"]["aggro"], und "gruppe" ist seit 0.9.4
--     Rahmen UND Vorlagenart in einem. Wer den Indikator in der
--     Gruppenvorlage löscht, bekommt ihn nicht zurück; wer ihn sich in
--     der Zielvorlage selbst anlegt, hat ihn dort, ohne dass dieses
--     Modul davon wissen muss. Sechs Merker wären sechs Gelegenheiten,
--     einen gelöschten Indikator doch wieder zu bekommen.
-------------------------------------------------
local function VorgabeLegen()
    local V = S.kern.vorlage
    if type(V) ~= "table" or type(V.Hinzufuegen) ~= "function" then return false end
    -- Der Merker hängt am GRUPPENRAHMEN: der Vorgabe-Indikator geht in
    -- die Gruppenvorlage, also gehört die Notiz "einmal gelegt" zu
    -- demselben Rahmen. Sechs Merker wären sechs Gelegenheiten, den
    -- gelöschten Indikator doch wieder zu bekommen.
    local e = Einstellung("gruppe")
    if e == VORGABE then return false end   -- ohne SanaDB nichts merken
    if e.gelegt == true then return false end

    -- Der Merker fallt, BEVOR hinzugefügt wird: schlägt das Anlegen
    -- fehl, soll es nicht bei jedem Laden erneut versucht werden.
    e.gelegt = true

    if type(V.Finden) == "function" and V.Finden("gruppe", KENNUNG) then
        return false                         -- steht schon drin
    end

    return W.Gelingt(V.Hinzufuegen, "gruppe", {
        kennung = KENNUNG, art = "rahmen", quelle = NAME,
        anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
        farbe = {FARBE_VORGABE[1], FARBE_VORGABE[2], FARBE_VORGABE[3],
                 FARBE_VORGABE[4]},
        ebene = "ueber", an = true,
    })
end
M.VorgabeLegen = VorgabeLegen

-------------------------------------------------
-- M.Anwenden: Einstellung übernehmen
--
-- Dieses Modul hängt an keinem Knopf; es gibt Rahmen/Indikator.lua
-- eine Füllfunktion unter der Quelle NAME. Neu gefüllt wird darum
-- über die Quelle: "aggro" ist in I.QUELLEN angemeldet, und
-- Module/Indikatoren.lua lässt genau die Namen aus I.QUELLEN durch
-- sein "was"-Sieb.
--
-- WARUM ES TROTZDEM HIERHIN GEHOERT. Die Oberfläche hatte diese drei
-- Zeilen selbst. Dann steht der Weg, auf dem die Aggrofarbe wirksam
-- wird, in Oberflaeche/Modulseiten.lua -- und wer hier etwas ändert,
-- muss davon wissen. Jetzt fragt die Oberfläche nur noch
-- M.Anwenden(), wie bei jedem anderen Modul.
function M.Anwenden()
    local K = S.rahmen.knopf
    if type(K) ~= "table" or type(K.AlleAuffrischen) ~= "function" then
        return false
    end
    return W.Gelingt(K.AlleAuffrischen, NAME)
end

-- Erst zu PLAYER_LOGIN: vorher gibt es SanaDB nicht, und Kern/Vorlage.lua
-- richtet seine Listen ebenfalls erst dort.
local lauscher = CreateFrame("Frame")
lauscher:RegisterEvent("PLAYER_LOGIN")
lauscher:SetScript("OnEvent", function()
    Anmelden()
    VorgabeLegen()
end)

-------------------------------------------------
-- Bericht: /sana aggro
--
-- Der Zweck ist, die Lage auf DIESEM Client zu messen statt der Doku zu
-- glauben -- wie bei /sana ressourcen.
-------------------------------------------------
local function Praedikat(name, ...)
    local c = _G.C_Secrets
    local fn = type(c) == "table" and c[name] or nil
    if type(fn) ~= "function" then return "API fehlt" end
    local wert = W.Ruf(fn, ...)
    if not W.Lesbar(wert) then return "geheim" end
    if wert == nil then return "?" end
    return wert and "ja" or "nein"
end

local function Da(wert)
    return type(wert) == "function" and "ja" or "FEHLT"
end

function M.Bericht(rahmen)
    local z = {}
    rahmen = RahmenOder(rahmen)
    local e = Einstellung(rahmen)
    z[#z + 1] = "Rahmen: " .. rahmen

    z[#z + 1] = "Quelle \"" .. NAME .. "\" angemeldet: "
        .. (angemeldet and "ja" or "nein -- QuelleAnmelden fehlt")
    z[#z + 1] = "SetVertexColorFromBoolean: "
        .. (KANN_MASCHINE and "vorhanden" or "FEHLT")
        .. " | CreateColor: " .. (Weisstoene() and "ja" or "FEHLT")
    z[#z + 1] = "UnitThreatSituation: " .. Da(UnitThreatSituation)
        .. " | ...Detailed...: " .. Da(UnitDetailedThreatSituation)
        .. " | GetThreatStatusColor: " .. Da(GetThreatStatusColor)

    z[#z + 1] = "Geheimwerte aktiv: " .. Praedikat("HasSecretRestrictions")
        .. " | Lage geheim (player): "
        .. Praedikat("ShouldUnitThreatStateBeSecret", "player")
        .. " | Werte geheim: "
        .. Praedikat("ShouldUnitThreatValuesBeSecret", "player", "target")
    z[#z + 1] = "Weg jetzt: "
        .. (GeheimJetzt("player") and "Maschine" or "Vergleich")

    local ereignisse = GueltigeEreignisse()
    z[#z + 1] = "gültige Ereignisse: "
        .. (#ereignisse > 0 and table.concat(ereignisse, ", ") or "keine")

    -- JE INDIKATOR, nicht mehr je Rahmen (0.80.0): Stufe, Farbe und
    -- Statusfarbe stehen im Eintrag. Bis 0.79.1 stand hier EINE Zeile
    -- aus dem Rahmenabschnitt -- und ihre Stufe war seit 0.66.0 die
    -- Vorgabe und nicht die eingestellte (AbStufe bekam den
    -- Rahmennamen statt eines Eintrags).
    local roh = W.Ruf(UnitThreatSituation, "player")
    local stufe = W.Lesbar(roh) and W.Zahl(roh) or nil
    z[#z + 1] = "Stufe jetzt (player): " .. (
        (not W.Lesbar(roh)) and "geheim"
        or (not stufe) and "keine Bedrohung" or tostring(stufe))

    local V = S.kern.vorlage
    local gefunden = 0
    if type(V) == "table" and type(V.Indikatoren) == "function" then
        for _, ind in ipairs(V.Indikatoren(rahmen) or {}) do
            if type(ind) == "table" and ind.quelle == NAME then
                gefunden = gefunden + 1
                local r, g, b, a = EigeneFarbe(ind)
                z[#z + 1] = string.format(
                    "Indikator \"%s\": ab Stufe %d von 3 | Farbe %.2f %.2f"
                    .. " %.2f, Alpha %.2f | Statusfarbe %s%s",
                    tostring(ind.kennung), AbStufe(ind), r, g, b, a,
                    (ind.aggroStatusFarbe == true) and "an" or "aus",
                    (stufe and W.Lesbar(roh))
                        and (stufe >= AbStufe(ind) and " | faerbt jetzt"
                            or " | faerbt jetzt nicht") or "")
            end
        end
    end
    if gefunden == 0 then
        z[#z + 1] = "kein Aggroindikator in der Vorlage dieses Rahmens"
    end

    local eintrag = (type(V) == "table" and type(V.Finden) == "function")
        and V.Finden("gruppe", KENNUNG) or nil
    if type(V) ~= "table" then
        z[#z + 1] = "Gruppenvorlage: Vorlagensystem nicht geladen"
    elseif not eintrag then
        z[#z + 1] = "Vorgabe-Indikator in der Gruppenvorlage: nein"
    else
        z[#z + 1] = string.format(
            "Vorgabe-Indikator in der Gruppenvorlage: ja (%s/%s, %s, %s)",
            tostring(eintrag.art), tostring(eintrag.quelle),
            tostring(eintrag.anker), eintrag.an == false and "aus" or "an")
        if eintrag.quelle ~= NAME then
            -- V.Setzen und V.Hinzufuegen prüfen gegen V.FELDER. Steht
            -- "aggro" dort nicht in den Werten von "quelle", wird die
            -- Quelle still auf "fest" zurückgesetzt.
            z[#z + 1] = "  Quelle ist nicht \"" .. NAME
                .. "\" -- fehlt sie in V.FELDER?"
        end
    end
    z[#z + 1] = "Merker gelegt: " .. ((e.gelegt == true) and "ja" or "nein")

    return z
end
