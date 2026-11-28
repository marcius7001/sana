--[[
Indikator: das Gerüst für EINEN Indikator aus einer Vorlage.

Diese Datei weiß nichts von Knöpfen, Vorlagen oder Ereignissen. Sie
nimmt einen Eintrag (die Tabelle aus Kern/Vorlage.lua) und baut, stellt,
füllt und löst die dazu passende Region. Wer das wann ruft, entscheidet
Module/Indikatoren.lua -- und im Designer der Oberflächencode.

Vier Arten, und jede hat einen Grund:

  text    FontString. Der einzige Inhalt, der sich ändert.
  symbol  Texture mit Pfad. Für Rollen-, Führer- und Zustandssymbole.
  kasten  einfarbige Fläche. Der billigste sichtbare Zustand.
  rahmen  ein 1-Pixel-Rand als Ring. Hebt den ganzen Knopf hervor,
          ohne Inhalt zu verdecken.

DREI DINGE, DIE HIER DEN AUFBAU BESTIMMEN

1. GEHEIMWERTE. Seit 12.0 können UnitName, UnitHealth und UnitPower im
   Kampf geheime Werte liefern. Ein Vergleich, ein "not", ein "or", ein
   Rechnen damit wirft. Darum geht hier nichts davon in einen Test --
   SetText, SetFormattedText, SetVertexColor und SetColorTexture nehmen
   Geheimwerte an, und genau dorthin reichen wir sie durch.

   Was NICHT geht: ein Ein- oder Ausblenden anhand eines geheimen Wertes.
   SetShown nimmt keinen Geheimwert. Hier ist das kein Verlust: ob ein
   Indikator da ist, entscheidet eintrag.an -- eine Nutzereinstellung,
   nie geheim. Show und Hide danach sind völlig in Ordnung.

2. GEHEIME ANKER. Ein SetText mit einem geheimen Wert macht die Anker
   dieser Region UND aller daran hängenden geheim, die Ankerkette
   abwärts. Darum hängt hier JEDER Indikator am Bezugsrahmen (dem
   Knopf oder der Vorschau), nie an einem anderen Indikator. Und darum
   fasst der Vorschauweg (I.Vorschau, I.Fuellen ohne charakter) keine
   Charakterdaten an: der Designer muss hinterher Positionen auslesen
   können.

3. WIEDERVERWENDUNG. WoW kann FontStrings und Texturen nicht löschen.
   Wer im Designer zehnmal einen Indikator umstellt, hätte sonst zehn
   verwaiste Regionen je Knopf. Darum ein Vorrat je Elternrahmen und
   Art: I.Loesen gibt zurück, I.Anlegen nimmt heraus.
]]
local _, S = ...
local I = {}
S.rahmen.indikator = I

local P = S.kern.pixel
local W = S.kern.werte

I.ARTEN = {"text", "symbol", "kasten", "rahmen", "auren",
           "faehigkeiten", "heilvorschau", "ressourcen", "punkte",
           "lebensbalken"}

-------------------------------------------------
-- Die Ebenen (0.28.0)
--
-- DREI, und die mittlere ist neu. Begründung in Rahmen/Knopf.lua: ein
-- Hintergrundstreifen, auf dem Texte stehen sollen, braucht einen Platz
-- zwischen den Balken und den Texten.
--
-- I.EbeneZu IST DIE EINE STELLE, die aus dem Schlüssel einen Rahmen
-- macht. Bis 0.27.0 stand dieselbe Zeile zweimal -- in
-- Module/Indikatoren.lua und in Oberflaeche/Designer.lua --, und mit
-- einem dritten Wert wäre das die dritte Gelegenheit gewesen, sie
-- auseinanderlaufen zu lassen (Regel 8). Der Designer gibt seine
-- eigenen drei Unterrahmen mit; welcher genommen wird, entscheidet
-- hier.
--
-- Die VORGABE ist "ueber" und nicht "mitte": was ohne Angabe
-- gespeichert ist, lag bisher oben, und eine neue Ebene darf
-- bestehende Vorlagen nicht umsortieren.
I.EBENEN = {"flaeche", "mitte", "ueber"}

function I.EbeneZu(schluessel, flaeche, mitte, ueber)
    if schluessel == "flaeche" then return flaeche end
    if schluessel == "mitte" then return mitte or ueber end
    return ueber
end

-------------------------------------------------
-- DIE EBENE IST SEIT 0.56.0 NUR NOCH DIE GROBE EINTEILUNG
--
-- GEMELDET: "die ebenen Einteilung beim Bau der einzelnen Frames muss
-- überarbeitet werden, da wir jetzt fast alles über Indikatoren machen
-- muss die Möglichkeit bestehen den Lebensbalken zum Beispiel immer
-- auf die unterste Schicht zu bringen, aktuell überlagert er immer
-- alles da ich keine Möglichkeit habe ihn an die unterste Stelle zu
-- bringen".
--
-- WARUM ES NICHT GING: alle Indikatoren EINER Ebene hingen am SELBEN
-- Rahmen. Innerhalb einer Ebene gab es damit gar keine Reihenfolge --
-- und ein StatusBar ist ein eigener RAHMEN, der über ALLEN Regionen
-- seines Elternteils liegt, egal in welchem Zeichenlayer sie stehen
-- (der Grund steht ausführlich in Rahmen/Knopf.lua). Der Lebensbalken
-- deckte also jeden Kasten und jeden Text seiner Ebene zu, und es gab
-- keinen Hebel dagegen.
--
-- DIE ENTSCHEIDUNG DES NUTZERS, wörtlich: "Beides: Ebene grob, Liste
-- fein" und "Oben in der Liste = oben". Also wie die Ebenen eines
-- Bildbearbeitungsprogramms -- der oberste Eintrag der Indikatorliste
-- liegt vorn, der unterste hinten. Den Lebensbalken schiebt man mit
-- "Runter" ans Ende der Liste.
--
-- DER WEG: je Indikator ein eigener ZWISCHENRAHMEN (I.Schicht), Kind
-- des Ebenenrahmens, mit eigener Rahmenebene. Eine Region kann das
-- nicht -- sie hat keine eigene Rahmenebene, sie erbt die ihres
-- Elternteils. Nur ein eigener Rahmen je Indikator kann einen Balken
-- UNTER einen Text legen.
--
-- DIE SCHLUESSEL BLEIBEN. In SanaDB steht nur "flaeche"/"mitte"/
-- "ueber" (Kern/Vorlage.FELDER, Feld "ebene"); keine der Zahlen
-- darunter ist jemals gespeichert worden -- nachgesehen in
-- Kern/Speicher.lua und Kern/Vorlage.lua, bevor sie geändert wurden.
-- Jede bestehende Vorlage behält damit ihre grobe Ordnung; dass die
-- FEINordnung neu ist, ist gewollt.
-------------------------------------------------

-- STUFE: der Abstand zweier Listenplätze, VORGERECHNET und nicht
-- geraten. Ein Indikator braucht Platz INNERHALB seiner Stufe, weil
-- einige Module eigene Ebenen relativ zu ihrem Elternteil setzen:
--
--   Module/Ressourcenbalken   Balken +5, Punkteleiste +6
--   Module/Auren              der obere Behälter +1
--   Module/Heilvorschau       +1 über dem Lebensbalken
--   Kern/Aussehen             Rundrahmen und Schatten EINE Ebene
--                             UNTER ihr Ziel (also -1)
--
-- Gebraucht werden -1 bis +6, das sind acht Ebenen. ZEHN sind
-- gewählt: eine runde Zahl, zwei Ebenen Luft -- und es ist dieselbe
-- Schrittweite, mit der Blizzard selbst Reihen staffelt
-- (Blizzard_SharedTalentUI/Blizzard_AutoCommitTraitFrame.lua:
-- FrameLevelPerRow = 10, TotalFrameLevelSpread = 500).
local STUFE = 10

-- PLAETZE: für so viele Listenplätze hat EINE Ebene Raum. Dreißig
-- Indikatoren auf einem Knopf sind schon viel. Wer mehr legt, bekommt
-- alle weiteren auf dem untersten Platz seiner Ebene -- GEKLEMMT und
-- nicht umsortiert, damit sich die drei Bänder nie überlappen.
local PLAETZE = 30
local BAND = STUFE * PLAETZE

-- WARUM NICHT MEHR 1 / 5 / 10. Der alte Abstand fünf reichte für je
-- EINEN Rahmen je Ebene, nicht für dreißig. Der alte Kommentar nannte
-- die fünf Absicht, "damit eine vierte Ebene keine gespeicherten
-- Werte anfassen muss" -- gemeint waren die SCHLUESSEL, und die sind
-- unberührt (siehe oben).
--
-- "flaeche" beginnt weiter bei +1 und nicht bei 0: auf der Ebene des
-- Knopfes selbst liegen Schatten und Rundrahmen (Kern/Aussehen hängt
-- sie eine Ebene unter ihr Ziel), und Pruefung/voll_dry misst, dass
-- der Schatten unter knopf.flaeche bleibt.
local BASIS = {
    ["flaeche"] = 1,
    ["mitte"]   = 1 + BAND,
    ["ueber"]   = 1 + 2 * BAND,
}

I.STUFE = STUFE
I.PLAETZE = PLAETZE

-- Welcher Ebene welche Basis gehört -- dieselbe Weiche wie I.EbeneZu,
-- nur in Zahlen: ohne Angabe und bei einem erfundenen Schlüssel gilt
-- "ueber". Rahmen/Knopf.lua und Oberflaeche/Designer.lua legen ihre
-- drei Ebenenrahmen DAMIT; bis 0.55.5 stand 1/5/10 in beiden Dateien
-- geschrieben, also zweimal über dieselbe Ordnung (Regel 11).
function I.EbeneBasis(schluessel)
    return BASIS[schluessel] or BASIS["ueber"]
end

-- Die erste Ebene ÜBER allen drei Bändern. Der Designer hängt Griffe,
-- Umriss und Markierung daran: sie müssen über JEDEM Indikator liegen,
-- und die Zahl soll dort nicht abgeschrieben stehen.
function I.EbeneFrei()
    return 1 + 3 * BAND
end

-- DIE EINE RECHNUNG: aus Ebene (grob) und Listenplatz (fein) wird die
-- Rahmenebene, gemessen VOM KNOPF aus (bzw. von der Vorschauattrappe).
--
-- "Oben in der Liste = oben": Platz 1 bekommt die höchste Stufe seines
-- Bandes, der letzte Platz die niedrigste.
--
-- GERECHNET AUS anzahl - position und nicht aus PLAETZE - position:
-- so bleiben die Zahlen klein und ein Bericht lesbar. Die Bänder
-- halten trotzdem, weil anzahl auf PLAETZE geklemmt wird.
--
-- SIE STEHT HIER UND NICHT ZWEIMAL. Module/Indikatoren geht die Liste
-- der Vorlage durch, Oberflaeche/Designer.VorschauBauen geht SEINE
-- Liste durch -- zwei Rechnungen über dieselbe Ordnung laufen
-- auseinander (Regel 11), und in diesem Baum ist das mehrfach teuer
-- geworden.
--
-- DIE POSITION IST DER PLATZ IN DER VORLAGENLISTE, übersprungene
-- Einträge EINGESCHLOSSEN. Module/Indikatoren baut Arten mit
-- I.NurVorschau und abgeschaltete Einträge (an == false) am echten
-- Knopf gar nicht. Mit einem eigenen Zähler statt des Listenindex
-- würden die übrigen bei jedem Abschalten umsortiert -- und der
-- Designer, der ALLE Einträge zeigt, zeigte dann eine Reihenfolge,
-- die der Schichtung nicht entspricht. Ein Haken "aus" darf die
-- Reihenfolge nicht ändern.
function I.EbeneFuer(ebene, position, anzahl)
    local basis = I.EbeneBasis(ebene)
    local n = W.Zahl(anzahl) or 1
    local p = W.Zahl(position) or 1
    if n > PLAETZE then n = PLAETZE end
    if n < 1 then n = 1 end
    if p < 1 then p = 1 end
    if p > n then p = n end
    return basis + (n - p) * STUFE
end

-------------------------------------------------
-- I.Schicht: der Zwischenrahmen eines Listenplatzes
--
-- Kind des Ebenenrahmens, deckungsgleich mit ihm, mit EIGENER
-- Rahmenebene. Erst damit bedeutet ein Listenplatz überhaupt etwas:
-- zwei Rahmen DERSELBEN Ebene haben keine festgelegte Zeichenfolge.
--
-- EINER JE EBENENRAHMEN UND STUFE, gemerkt und wiederverwendet. Die
-- beiden Gründe stehen schon beim Vorrat weiter unten: WoW kann
-- Rahmen nicht löschen, und der Vorrat der Teile ist nach ELTERN
-- geschlüsselt -- ein frischer Zwischenrahmen bei jedem Aufbau hätte
-- jedem Indikator im Designer bei jedem Klick eine neue Region
-- verschafft. Die Schlüssel sind schwach wie dort: ein Vorschaurahmen,
-- den niemand mehr hält, nimmt seine Schichten mit.
-------------------------------------------------
local schichten = setmetatable({}, {__mode = "k"})
I.schichten = schichten

function I.Schicht(ebenenrahmen, bezug, stufe)
    if type(ebenenrahmen) ~= "table" then return nil end
    stufe = W.Zahl(stufe) or 0

    local nachEbene = schichten[ebenenrahmen]
    if not nachEbene then
        nachEbene = {}
        schichten[ebenenrahmen] = nachEbene
    end
    local rahmen = nachEbene[stufe]
    if not rahmen then
        rahmen = CreateFrame("Frame", nil, ebenenrahmen)
        -- Deckungsgleich und ohne Beschneidung: die Indikatoren
        -- verankern sich am BEZUG (I.Stellen), nicht am Elternteil --
        -- der Zwischenrahmen soll nur eine Ebene tragen. Ein Rahmen
        -- beschneidet seine Kinder von sich aus nicht; das muss er
        -- hier auch nicht, ein Indikator darf über den Knopf
        -- hinausragen.
        rahmen:SetAllPoints(ebenenrahmen)
        nachEbene[stufe] = rahmen
    end

    -- JEDES MAL GESETZT und nicht nur beim Anlegen: derselbe
    -- Zwischenrahmen trägt bei einer anderen Listenlänge eine andere
    -- Stufe, und der Knopf kann seine eigene Ebene gewechselt haben.
    --
    -- VOM BEZUG AUS GERECHNET und nicht vom Ebenenrahmen: in der Stufe
    -- steckt die Basis der Ebene schon drin. Zweimal addiert läge
    -- "ueber" bei 1202 statt bei 601 -- und das fiele erst auf, wenn
    -- ein Nachbaraddon dort schon etwas hat.
    --
    -- W.Zahl um GetFrameLevel, weil die Doku ihm
    -- SecretReturnsForAspect = { Enum.SecretAspect.FrameLevel } gibt
    -- (Blizzard_APIDocumentationGenerated/SimpleFrameAPIDocumentation
    -- .lua:421-433). Ein Geheimwert ist vom Typ "number" -- ein
    -- "+ stufe" darauf würde werfen, und type(x) == "number" schützt
    -- davor NICHT.
    --
    -- W.Gelingt um SetFrameLevel, weil es IsProtectedFunction trägt
    -- (ebenda, Zeile 1279f.). Im Kampf ist es auf einem Kind eines
    -- geschützten Knopfes gesperrt und geschieht dann einfach nicht --
    -- darum ruft Module/Indikatoren diese Funktion ausschliesslich
    -- aus einem Kern/Kampf.Aufschieben-Block heraus.
    local grund = bezug or ebenenrahmen
    local ebene = W.Zahl(W.Ruf(grund.GetFrameLevel, grund)) or 1
    W.Gelingt(rahmen.SetFrameLevel, rahmen, ebene + stufe)
    return rahmen
end

-- DIE ARTEN, DIE AM ECHTEN KNOPF NICHT HIER ENTSTEHEN.
--
-- Ein Aurenindikator ist am Knopf ein AuraContainer, und den baut
-- Module/Auren.lua -- diese Datei könnte es gar nicht: ein Behälter
-- bemisst sich selbst, wirft bei SetSize und darf im Kampf nicht
-- entstehen. Was hier gebaut wird, ist nur das Abbild für die
-- VORSCHAU des Designers: ein Raster aus Kästchen in Symbolgroesse,
-- an dem man Lage und Größe mit der Maus stellt.
--
-- SEIT 0.43.0 GILT DASSELBE FUER DEN FAEHIGKEITENBALKEN. Er lebt von
-- Ereignissen, einem Wächter und einer Uhr; das ist Arbeit eines
-- Moduls (Module/Faehigkeitenbalken.lua) und nicht die einer Datei,
-- die Regionen stellt und füllt. Hier entsteht nur sein Abbild.
--
-- UND SEIT 0.53.0 FUER DIE ZWEI RESSOURCENARTEN. Der Primärbalken
-- ("ressourcen") trägt die Rundung des Knopfes mit, hängt an einer
-- gemeinsamen Maske und reicht Geheimwerte durch SetValue; die
-- Punkteleiste ("punkte") entsteht in der Zahl, die Klasse und
-- Spielweise gerade hergeben, und die Runen brauchen eine Uhr. Beides
-- ist Arbeit von Module/Ressourcenbalken.lua. Hier entsteht nur das
-- Abbild.
--
-- Module/Indikatoren.lua fragt diese Frage, bevor es anlegt. Eine
-- benannte Frage und keine Liste in jener Datei: sonst steht zweimal
-- da, welche Art wo gebaut wird.
-- UND SEIT 0.54.0 FUER DEN LEBENSBALKEN. Er reicht Geheimwerte durch
-- SetValue, trägt die Rundung des Knopfes mit, hängt die Heilvorschau
-- an seine Fuellkante und färbt sich nach Klasse oder Lebensanteil --
-- das ist Arbeit von Module/Lebensbalken.lua. Hier entsteht nur das
-- Abbild.
local NUR_VORSCHAU = {["auren"] = true, ["faehigkeiten"] = true,
                      ["heilvorschau"] = true, ["ressourcen"] = true,
                      ["punkte"] = true, ["lebensbalken"] = true}

function I.NurVorschau(art)
    return NUR_VORSCHAU[art] == true
end

-- Wie viele Kästchen das Abbild zeigt. Ein Platz (entfernbar) trägt
-- genau EINE Aura -- der Behälter kennt dort keine Auslegung --, eine
-- Gruppe beliebig viele; drei sind genug, um Richtung und Abstand zu
-- sehen, und wenig genug, dass sie auf einen 60 x 20 großen Knopf
-- passen.
local VORSCHAU_KAESTCHEN = 3

-- Die Farbe des Abbilds. ABSICHTLICH NICHT eintrag.farbe: dort steht
-- die Tonung des Entfernrandes, und ein Kästchen in dieser Farbe sahe
-- aus wie ein Symbol, das es nicht gibt. Ein neutrales Grau sagt
-- "hier liegt etwas, das im Spiel ein Symbol ist".
local AUREN_GRAU = {0.45, 0.45, 0.5, 0.85}
I.QUELLEN = {"fest", "name", "leben", "kraft", "klasse"}

-- Als Mengen, damit die Prüfungen ohne Durchlauf gehen. Die Vorlage
-- prüft ihre Werte schon; hier wird trotzdem geprüft, weil SanaDB
-- nach einem Absturz alles enthalten kann.
local IST_ART = {["text"] = true, ["symbol"] = true, ["kasten"] = true,
    ["rahmen"] = true, ["auren"] = true, ["faehigkeiten"] = true,
    ["heilvorschau"] = true, ["ressourcen"] = true, ["punkte"] = true,
    ["lebensbalken"] = true}
local IST_QUELLE = {["fest"] = true, ["name"] = true, ["leben"] = true,
    ["kraft"] = true, ["klasse"] = true}
local IST_ANKER = {
    ["TOPLEFT"] = true, ["TOP"] = true, ["TOPRIGHT"] = true,
    ["LEFT"] = true, ["CENTER"] = true, ["RIGHT"] = true,
    ["BOTTOMLEFT"] = true, ["BOTTOM"] = true, ["BOTTOMRIGHT"] = true,
}
local IST_AUSRICHTUNG = {["LEFT"] = true, ["CENTER"] = true, ["RIGHT"] = true}

-- Diese Schrift gibt es auf beiden Clients. Sie ist der Rückfall, wenn
-- die eingestellte fehlt: auf Forever fehlen Schriftobjekte, die es auf
-- Midnight gibt, und ein FontString ohne Schrift zeigt gar nichts.
local SCHRIFT_RUECKFALL = "GameFontHighlightSmall"

-- Das Mindestmass eines eingekuerzten Textes (0.72.0): weniger
-- als das zeigt nicht einmal die drei Punkte.
local MIN_TEXTPLATZ = 16

-------------------------------------------------
-- Die Schriftgröße eines Indikators
--
-- WELCHER WEG, UND WARUM GENAU DIESER. Vier kamen in Frage:
--
--   SetFontObject   wechselt die ganze Schrift. Die Größe gehört dem
--                   Objekt, nicht dem FontString -- damit ist sie
--                   gerade NICHT einstellbar. Das ist der Stand bis
--                   0.9.3.
--   SetFont         setzt Datei, Größe UND Flaggen zusammen. Dafür
--                   müsste erst GetFont gelesen und alles wieder
--                   mitgegeben werden -- drei Werte durchschleifen,
--                   um einen zu ändern.
--   SetTextScale    ein FAKTOR, keine Größe. Der Nutzer will eine
--                   Größe; aus "Faktor 1.4 auf eine unbekannte
--                   Grundgröße" wird kein Regler, der etwas sagt.
--   SetFontHeight   setzt NUR die Höhe. Blizzards eigene Doku dazu:
--                   "Preserves all flags, does correct height
--                   conversion due to fixedHeight"
--                   (Blizzard_APIDocumentationGenerated/
--                   SimpleFontAPIDocumentation.lua, SetFontHeight) --
--                   und am FontString nimmt sie uiUnit, dieselbe
--                   Einheit, die FontString:GetFont als Höhe liefert
--                   (SimpleFontStringAPIDocumentation.lua).
--
-- Und so macht es Blizzard selbst an seinen Schlachtzugsrahmen:
--
--   local fontSize = select(2, fontString:GetFont())
--   ...
--   fontString:SetFontHeight(newSize)
--
-- (Blizzard_UnitFrame/Shared/CompactUnitFrameUtil.lua, ScaleFontString
-- -- auf beiden Clients Zeichen für Zeichen dieselbe Datei.)
--
-- DAS SCHRIFTOBJEKT WIRD DABEI NICHT ANGEFASST, und das ist der Punkt:
-- SetFontHeight AM FONTSTRING gilt nur für diesen einen FontString.
-- Blizzards TextSizeManager ruft dieselbe Funktion AM OBJEKT
-- (Blizzard_AccessibilityTemplates/TextSizeManager.lua:
-- fontData.object:SetFontHeight(...)) und ändert damit absichtlich
-- jeden Text im Spiel, der dieses Objekt benutzt. Genau das darf hier
-- nicht passieren -- also nie am Objekt, immer am FontString.
--
-- DIE GRUNDGROESSE wird an einem EIGENEN, versteckten FontString
-- gemessen, nicht am Indikator. Grund: 0 heißt "Größe des
-- Schriftobjekts", und dafür muss eine zuvor gesetzte eigene Höhe
-- wieder weg. Ob SetFontObject eine eigene Höhe abräumt, steht in
-- KEINER der beiden Dokus -- auf einem FontString, auf dem nie
-- SetFontHeight lief, stellt sich die Frage nicht. Gemessen wird am
-- FontString und nicht am Objekt, weil FontString:GetFont die Höhe in
-- uiUnit liefert und SimpleFont:GetFont in uiFontHeight; dass die
-- beiden gleich sind, ist nicht belegt.
local grundGroesse = {}         -- Name des Schriftobjekts -> Höhe
local messer                    -- der versteckte FontString

local function GrundGroesse(name)
    if type(name) ~= "string" or name == "" then return nil end
    local gemerkt = grundGroesse[name]
    if gemerkt ~= nil then
        return (gemerkt ~= false) and gemerkt or nil
    end

    if not messer then
        -- Ein versteckter Halter, damit nichts davon zu sehen ist.
        -- CreateFontString ist auch im Kampf erlaubt.
        local halter = CreateFrame("Frame", nil, UIParent)
        halter:Hide()
        messer = halter:CreateFontString(nil, "OVERLAY")
    end

    local hoehe = nil
    if W.Gelingt(messer.SetFontObject, messer, name) then
        local _, gemessen = W.Ruf(messer.GetFont, messer)
        hoehe = W.Zahl(gemessen)
    end
    -- false und nicht nil: "schon gemessen, nichts zu holen". Mit nil
    -- würde bei jedem Stellen neu gemessen.
    grundGroesse[name] = hoehe or false
    return hoehe
end
I.GrundGroesse = GrundGroesse

-- Ein FontString bemisst sich selbst, eine Texture nicht: eine Texture
-- ohne Größe ist unsichtbar. Darum bekommen Symbol, Kasten und Rahmen
-- ein Mindestmass, wenn die Vorlage 0 sagt ("selbst bemessen").
local MASS_RUECKFALL = 12
I.MASS_RUECKFALL = MASS_RUECKFALL
local RAND_DICKE = 1

-- Radius für den abgerundeten Kasten. Ein Eintrag kennt kein
-- Radiusfeld, und das soll so bleiben -- zwei UI-Einheiten runden einen
-- kleinen Kasten sichtbar ab, ohne aus 12 Einheiten Höhe ein Oval zu
-- machen.
local KASTEN_RADIUS = 2

local FARBE_RUECKFALL = {1, 1, 1, 1}

-- Feste Beispielwerte für den Designer. Sie müssen in der Breite
-- ungefähr dem echten Inhalt entsprechen, sonst schätzt man im
-- Designer die Größe falsch ein -- darum steht bei "leben" eine
-- Lebenszahl und kein Prozentwert: angezeigt wird der rohe Wert von
-- UnitHealth. Einen Prozentsatz könnten wir aus einem Geheimwert gar
-- nicht errechnen.
local BEISPIEL = {
    ["fest"] = "Text",
    ["name"] = "Nolaf",
    ["leben"] = "248500",
    ["kraft"] = "9200",
    ["klasse"] = "Priester",
}

-- AUF EINEM CLIENT MIT NACHNAMEN ist der echte Inhalt länger, und
-- damit wäre "Nolaf" ein Beispiel, das die Regel vier Zeilen höher
-- bricht ("sie müssen in der Breite ungefähr dem echten Inhalt
-- entsprechen"). Wer im Designer eine Namensbreite nach "Nolaf"
-- einstellt, sieht im Spiel "Nolaf Sturmklinge" abgeschnitten.
--
-- GEFUEGT WIRD VOM CLIENT, nicht hier: den Trenner kennt nur er
-- (siehe Kern/Werte.lua). Darum W.NameFuegen und kein Leerzeichen im
-- Quelltext.
if S.kern.kann and S.kern.kann.nachnamen then
    BEISPIEL["name"] = S.kern.werte.NameFuegen("Nolaf", "Sturmklinge")
end

-------------------------------------------------
-- Quellen, die Module nachtragen
--
-- Ohne das wäre jede neue Quelle eine Änderung an DIESER Datei, und
-- ein Modul wie Module/Aggro.lua müsste sich hier hineinschreiben.
-- Stattdessen meldet es sich an:
--
--   I.QuelleAnmelden("aggro", {
--       beispiel = "Aggro",                  -- für die Designer-Vorschau
--       füllen = function(teil, eintrag, charakter) ... end,
--       ereignisse = {"UNIT_THREAT_SITUATION_UPDATE"},
--       arten = {rahmen = true, kasten = true},
--       lösen = function(teil) ... end,      -- freiwillig
--       vorher = function() ... end,         -- freiwillig, siehe unten
--       alle = true,                         -- freiwillig, siehe unten
--   })
--
-- DREI DER FELDER SIND FREIWILLIG und beantworten je eine Frage, die
-- nur die Quelle beantworten kann:
--
--   arten   WELCHE Arten tragen diese Quelle. Der Designer bietet
--           dann nur die Quellen an, die zur gewählten Art passen --
--           sonst stellt jemand "Fläche" mit "Stufe" ein und wundert
--           sich, dass still nichts erscheint. Fehlt das Feld, gilt
--           die Quelle für jede Art.
--   vorher  Ein Haken, den Module/Indikatoren.lua EINMAL je Ereignis
--           ruft, bevor die Knöpfe aufgefrischt werden. Dafür gibt es
--           genau einen Grund: eine Quelle, die über die GANZE Gruppe
--           rechnet (Module/Zustand.lua zählt, wie viele auf einen
--           Charakter zielen), rechnete sonst je Knopf neu -- im
--           Schlachtzug vierzigmal dasselbe. Mit dem Haken erklärt
--           sie ihre Rechnung für veraltet und baut sie beim ersten
--           Nachschlagen neu: O(n) je Ereignis statt O(n*n).
--   alle    (true, oder {EREIGNIS = true} für einzelne Ereignisse)
--           Dieses Ereignis betrifft JEDEN Knopf, nicht nur den des
--           Charaktertokens aus der Nutzlast. UNIT_TARGET trägt den
--           Token dessen, der sein Ziel gewechselt hat -- geändert hat
--           sich aber die Zahl an dem, der ANGEZIELT wird, und der
--           steht in der Nutzlast nicht.
--
-- Angemeldet wird in DREI Tabellen zugleich: I.QUELLEN (die Liste, die
-- der Designer anzeigt), IST_QUELLE (die Prüfung) und quellen (das
-- Verhalten). Fällt eine davon weg, bildet Quelle() den Namen still
-- auf "fest" ab und die Quelle käme nie zum Zug.
local quellen = {}
I.quellen = quellen

function I.QuelleAnmelden(name, beschreibung)
    if type(name) ~= "string" or name == "" then return false end
    if type(beschreibung) ~= "table" then return false end
    if type(beschreibung.fuellen) ~= "function" then return false end
    if not IST_QUELLE[name] then
        IST_QUELLE[name] = true
        I.QUELLEN[#I.QUELLEN + 1] = name
    end
    quellen[name] = beschreibung
    return true
end

-- Welche Ereignisse eine angemeldete Quelle braucht. Module/Indikatoren
-- meldet sie nur an, solange die Quelle wirklich benutzt wird.
function I.QuellenEreignisse(name)
    local b = quellen[name]
    if type(b) ~= "table" or type(b.ereignisse) ~= "table" then return nil end
    return b.ereignisse
end

-- Welche Arten diese Quelle trägt, oder nil für "jede". nil und nicht
-- eine volle Tabelle: die vier eingebauten Quellen melden sich gar
-- nicht an, und "keine Angabe" muss von "genau diese vier" zu
-- unterscheiden sein.
function I.QuellenArten(name)
    local b = quellen[name]
    if type(b) ~= "table" or type(b.arten) ~= "table" then return nil end
    return b.arten
end

-- Trägt diese Quelle diese Art? Ohne Angabe ja -- eine Quelle, die
-- sich nicht äussert, soll nicht verschwinden.
--
-- MIT EINER AUSNAHME, SEIT 0.20.0: die Arten, die am Knopf ein Modul
-- baut. Dort entsteht ein AuraContainer oder ein Balken, und ein Name
-- oder ein Lebenswert hat darin nichts anzuzeigen. Ohne diese Antwort
-- boete der Designer für einen Aurenindikator die Quelle "Name der
-- Charakter" an -- und der Indikator zeigte still nichts, genau der
-- Fehler, den diese Frage verhindern soll. Wer eine Quelle für eine
-- solche Art anbietet, sagt es über "arten"; das tun die drei aus
-- Module/Auren.lua und die eine aus Module/Faehigkeitenbalken.lua.
--
-- GEFRAGT WIRD I.NurVorschau UND NICHT EIN ARTNAME. Bis 0.42.0 stand
-- hier `art ~= "auren"`, und dieselbe Abschrift ein zweites Mal im
-- Designer (IstAlteArt). Mit der sechsten Art wären beide Stellen zu
-- ändern gewesen -- und genau so eine wird vergessen. Das Kriterium
-- ist ohnehin dasselbe: eine Art, die hier nur ein Abbild bekommt,
-- trägt am Knopf keinen Text.
function I.QuelleTraegt(name, art)
    local arten = I.QuellenArten(name)
    if not arten then return not I.NurVorschau(art) end
    return arten[art] and true or false
end

-- Der Haken, den Module/Indikatoren.lua einmal je Ereignis ruft, und
-- die Frage, ob ein Ereignis alle Knöpfe betrifft. Beides freiwillig;
-- siehe die Begründung im Dateikopf.
function I.QuelleVorher(name)
    local b = quellen[name]
    if type(b) ~= "table" or type(b.vorher) ~= "function" then return nil end
    return b.vorher
end

-- JE EREIGNIS, SEIT 0.168.2. "alle" darf eine Tabelle sein
-- ({EREIGNIS = true}): dann gilt es nur für die genannten Ereignisse.
-- Der Grund ist die Prozentanzeige der Bedrohung: bei
-- UNIT_THREAT_LIST_UPDATE steht der GEGNER in der Nutzlast, bei
-- UNIT_THREAT_SITUATION_UPDATE der Betroffene selbst -- nur das erste
-- muss an jeden Knopf.
function I.QuelleAlle(name, ereignis)
    local b = quellen[name]
    if type(b) ~= "table" then return false end
    if type(b.alle) == "table" then
        return (ereignis ~= nil and b.alle[ereignis]) and true or false
    end
    return b.alle and true or false
end

function I.Beispiel(quelle)
    if type(quelle) ~= "string" then return BEISPIEL.fest end
    if BEISPIEL[quelle] then return BEISPIEL[quelle] end
    local b = quellen[quelle]
    if type(b) == "table" and type(b.beispiel) == "string" then
        return b.beispiel
    end
    return BEISPIEL.fest
end

-------------------------------------------------
-- Einträge lesen
--
-- Jedes Feld einmal durch eine dieser Funktionen. Ein fehlendes oder
-- unsinniges Feld ergibt einen brauchbaren Wert, nie einen Fehler.
-------------------------------------------------
local function Art(wert)
    if type(wert) == "string" and IST_ART[wert] then return wert end
    return nil                  -- unbekannte Art: nichts bauen
end

local function Quelle(wert)
    if type(wert) == "string" and IST_QUELLE[wert] then return wert end
    return "fest"
end

local function Anker(wert)
    if type(wert) == "string" and IST_ANKER[wert] then return wert end
    return "TOPLEFT"
end

local function Ausrichtung(wert)
    if type(wert) == "string" and IST_AUSRICHTUNG[wert] then return wert end
    return "LEFT"
end

-- NIMMT EIN EINTRAG DIESER ART UND DIESER QUELLE DIE KLASSEN- ODER DIE
-- REAKTIONSFARBE AN? (0.49.1)
--
-- Die Antwort steht HIER, weil die Weiche hier steht -- I.Fuellen
-- reicht einen Eintrag mit angemeldeter Quelle sofort an sein Modul
-- weiter und STEIGT DAVOR AUS; der Block, der klassenfarbe und
-- reaktionsfarbe auswertet, kommt danach und wird für so einen
-- Eintrag nie erreicht. Wer das im Designer ein zweites Mal
-- hinschriebe, hätte eine zweite Liste, die beim nächsten Umbau
-- hier stehenbleibt.
--
-- GEMELDET MIT BILDSCHIRMFOTO: beim Portrait standen „Klassenfarbe“
-- und „Reaktionsfarbe (NPC)“ in den Eigenschaften -- zwei Haken, die
-- nachweislich nichts taten. Ein Bedienelement, das nichts tut, ist
-- schlimmer als keines.
--
-- ZWEI BEDINGUNGEN, und beide sind schon da:
--   * I.NurVorschau(art) -- Auren, Faehigkeitenbalken und
--     Heilvorschau bauen am Knopf ein Modul; Faerben() kennt diese
--     drei Arten gar nicht. Dieselbe Frage, die der Designer schon
--     für alle alten Reihen stellt.
--   * eine angemeldete Quelle -- siehe oben.
-- eintrag.farbe ist davon NICHT betroffen: Module/Zustand.lua:216 und
-- Module/Auren.lua:437 lesen sie, und beim Portrait färbt sie das
-- Rueckfallbild (Module/Portrait.RueckfallSetzen).
-- WELCHE ARTEN I.BalkenFarbe SELBST LESEN (0.55.0)
--
-- Die vier Balkenarten stehen alle in NUR_VORSCHAU -- sie entstehen
-- nicht hier, sondern in ihrem Modul. Die Frage darunter hätte für
-- sie darum "nein" gesagt, und der Designer hätte die beiden Haken
-- stumm weggelassen. Sie lesen die Felder aber sehr wohl, jedes in
-- seinem Modul über I.BalkenFarbe.
--
-- DIESE LISTE IST DIE EINE WAHRHEIT DARUEBER. Beim Umbau stand die
-- Antwort kurz zweimal im Baum (der Designer hatte sich ein eigenes
-- NimmtBalkenfarbe gebaut, weil die Auskunft von hier falsch war) --
-- und zwei Wahrheiten über dieselbe Frage sind genau die Sorte
-- Doppelung, die beim nächsten Modul auseinanderlaeuft (Regel 11).
-- Wer eine fuenfte Balkenart baut, trägt sie HIER ein.
local BALKENFARBE = {
    ["lebensbalken"] = true,
    ["faehigkeiten"] = true,
    ["ressourcen"]   = true,
    ["punkte"]       = true,
}
function I.NimmtBalkenfarbe(art)
    return BALKENFARBE[art] == true
end

function I.NimmtEinheitenfarbe(art, quelle)
    -- Die Balkenarten zuerst: sie stehen in NUR_VORSCHAU und würden
    -- unten herausfallen, lesen die Felder aber selbst.
    if BALKENFARBE[art] then return true end
    if NUR_VORSCHAU[art] then return false end
    return quellen[Quelle(quelle)] == nil
end

local function Versatz(wert)
    if type(wert) ~= "number" then return 0 end
    return wert
end

-- 0 heißt in der Vorlage "selbst bemessen". Hier wird daraus 0, und
-- jede Art entscheidet selbst, was sie damit macht.
local function Mass(wert)
    if type(wert) ~= "number" then return 0 end
    if wert <= 0 then return 0 end
    return wert
end

local function Farbe(wert)
    if type(wert) ~= "table" then return FARBE_RUECKFALL end
    local r, g, b, a = wert[1], wert[2], wert[3], wert[4]
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
        return FARBE_RUECKFALL
    end
    return {r, g, b, type(a) == "number" and a or 1}
end

-- Der feste Text eines Eintrags, oder nil. Leer ist wie nicht gesetzt:
-- ein Textindikator ohne Text ist im Designer nicht zu finden.
local function FesterText(eintrag)
    local wert = eintrag.wert
    if type(wert) ~= "string" then return nil end
    if wert == "" then return nil end
    return wert
end

-- Klassenfarbe. UnitClassBase kann geheim sein, sobald die Identität
-- der Charakter geheim ist -- und ein Geheimwert als Tabellenschlüssel
-- wirft. Also erst durch W.Lesbar, dann nachschlagen.
--
-- Dieselben Zeilen stehen in Module/Lebensbalken.lua. Geteilt werden sie
-- absichtlich nicht: Rahmen/ lädt vor Module/ und darf nicht davon
-- abhängen. Wenn es eine dritte Stelle gibt, gehört das nach
-- Kern/Werte.lua.
local function Klassenfarbe(charakter)
    local klasse = W.Ruf(UnitClassBase, charakter)
    if not W.Lesbar(klasse) then return nil end
    if type(klasse) ~= "string" then return nil end
    local tabelle = _G.RAID_CLASS_COLORS
    if type(tabelle) ~= "table" then return nil end
    local farbe = tabelle[klasse]
    if type(farbe) ~= "table" then return nil end
    return farbe.r, farbe.g, farbe.b
end
I.Klassenfarbe = Klassenfarbe

-------------------------------------------------
-- EIGENE SCHRIFTFARBE JE KLASSE (0.168.0)
--
-- Verlangt: "wir hatten [im Vorgänger] eine klassenbezogene Schriftfarbe, da
-- heller Namenstext bei einem Priester, wo der Lebensbalken in
-- Klassenfarbe ist, ungünstig ist -- das bitte in unseren Indikator
-- für den Namen einbauen".
--
-- Je Klasse EINE eigene Schriftfarbe, und sie geht VOR allem anderen
-- (Farbe, Klassenfarbe, Reaktionsfarbe) -- sie ist die Ausnahme, die
-- jemand von Hand gesetzt hat. NUR FÜR SPIELER: ein NPC hat zwar
-- eine Klasse (ein Mob ist "WARRIOR" oder "PALADIN"), aber die sagt
-- nichts, und sein Name soll nicht dunkel werden, weil er zufällig
-- "PRIEST" ist.
--
-- Gespeichert als Text im Feld klassenFarben:
-- "PRIEST=0.10,0.10,0.10;MAGE=1.00,1.00,1.00" -- nach der Klasse
-- sortiert, damit derselbe Stand derselbe Text ist.
-------------------------------------------------
function I.KlassenFarben(eintrag)
    local t = {}
    local text = type(eintrag) == "table" and eintrag.klassenFarben
    if type(text) ~= "string" or text == "" then return t end
    for klasse, r, g, b in text:gmatch("(%u+)=([%d%.]+),([%d%.]+),([%d%.]+)") do
        r, g, b = tonumber(r), tonumber(g), tonumber(b)
        if r and g and b then
            t[klasse] = {math.min(r, 1), math.min(g, 1), math.min(b, 1)}
        end
    end
    return t
end

function I.KlassenFarbenText(tabelle)
    local namen = {}
    for klasse, f in pairs(type(tabelle) == "table" and tabelle or {}) do
        if type(klasse) == "string" and klasse:find("^%u+$") and type(f) == "table" then
            namen[#namen + 1] = klasse
        end
    end
    table.sort(namen)
    local teile = {}
    for _, klasse in ipairs(namen) do
        local f = tabelle[klasse]
        teile[#teile + 1] = string.format("%s=%.2f,%.2f,%.2f", klasse,
            tonumber(f[1]) or 1, tonumber(f[2]) or 1, tonumber(f[3]) or 1)
    end
    return table.concat(teile, ";")
end

-- Die eigene Farbe für DIESEN Charakter, oder nil. Unlesbares (eine
-- geheime Klasse, ein geheimes "ist Spieler") heißt nil -- dann gilt,
-- was sonst gälte.
function I.EigeneKlassenfarbe(eintrag, charakter)
    if type(eintrag) ~= "table" or type(eintrag.klassenFarben) ~= "string"
        or eintrag.klassenFarben == "" or not charakter then
        return nil
    end
    local spieler = W.Ruf(UnitIsPlayer, charakter)
    if not W.Lesbar(spieler) or spieler ~= true then return nil end
    local klasse = W.Ruf(UnitClassBase, charakter)
    if not W.Lesbar(klasse) or type(klasse) ~= "string" then return nil end
    local f = I.KlassenFarben(eintrag)[klasse]
    if not f then return nil end
    return f[1], f[2], f[3]
end

-- REAKTIONSFARBE, seit 0.46.0: die Gesinnung einer Einheit als Farbe.
--
-- NICHTS DAVON IST NACHGEBAUT. UnitSelectionColor ist das, was
-- Blizzard in den eigenen Gruppenrahmen und auf den Namensplaketten
-- benutzt (Blizzard_UnitFrame/Shared/CompactUnitFrame.lua, Funktion
-- CompactUnitFrame_UpdateName, und Blizzard_NamePlateUnitFrame):
-- freundlicher NPC grün, neutral gelb, feindlich rot. Die Farbtabelle
-- samt ihren Spielmodus-Sonderfaellen gehört dem Client.
--
-- Vier GEWOEHNLICHE Zahlen, kein Geheimwert: in der API-Doku steht
-- kein SecretReturns und kein SecretWhen..., nur SecretArguments =
-- "AllowedWhenUntainted" -- ein Addon darf also keinen geheimen
-- Einheitentoken hineingeben, und Sana gibt immer einen gewöhnlichen.

-- Blizzards Zusatzregel aus derselben Funktion: ein Mob, der jemanden
-- im Kampf hat und nicht freundlich ist, wird rot -- auch ein
-- neutraler. Drueben heißt das IsOnThreatList(status), und das ist
-- nichts weiter als status ~= nil.
--
-- HIER STEHT DIESER VERGLEICH HINTER W.Lesbar, und nur darum ist er
-- erlaubt: UnitDetailedThreatSituation ist
-- SecretWhenUnitThreatValuesRestricted, und ein Vergleich auf einem
-- Geheimwert ist genau das, was Kern/Werte verbietet. Ist der Status
-- geheim, gilt "nicht auf der Liste" -- dann bleibt es bei der
-- Gesinnung. Das ist die vorsichtige Antwort: sie färbt nichts rot,
-- was vielleicht gar nicht kaempft.
local function AufBedrohungsliste(charakter)
    local _, status = W.Ruf(UnitDetailedThreatSituation, "player", charakter)
    if not W.Lesbar(status) then return false end
    return status ~= nil
end

-- ANGETIPPT (0.168.30): ein Gegner, den ein anderer zuerst getroffen
-- hat und der mir nichts mehr gibt, ist GRAU. So macht es Blizzard,
-- und zwar VOR der Gesinnung (CompactUnitFrame.lua:561-563 und :675,
-- TargetFrame.lua:326-327 -- dort das Grau 0.5, das hier steht):
--   not UnitPlayerControlled(unit) and UnitIsTapDenied(unit)
-- Beide geben einen gewöhnlichen Wahrheitswert (UnitDocumentation.lua
-- :2365-2378 und :2667-2680, keine Geheimmarke an der Rückgabe).
-- Kein eigener Haken: wer die Reaktionsfarbe will, will diese Regel.
local GRAU = 0.5
local function Angetippt(charakter)
    if W.Bool(W.Ruf(_G.UnitPlayerControlled, charakter), true) then return false end
    return W.Bool(W.Ruf(_G.UnitIsTapDenied, charakter), false)
end
I.Angetippt = Angetippt

local function Reaktionsfarbe(charakter)
    if not charakter then return nil end
    if Angetippt(charakter) then return GRAU, GRAU, GRAU end

    -- DIE BEDROHUNGSREGEL ZUERST. Andernfalls gewinnt bei einem
    -- neutralen Mob, der gerade kaempft, das Gelb der Gesinnung.
    --
    -- Der W.Ruf steht in seiner EIGENEN Zeile: hätte er direkt in
    -- W.Bool(...) gestanden, hätte seine zweite Rückgabe die
    -- Vorgabe von W.Bool gefüllt. Dieselbe Falle wie bei W.Ruf und
    -- UnitCastingInfo in 0.43.0, nur anders herum.
    local freund = W.Ruf(UnitIsFriend, "player", charakter)
    if not W.Bool(freund, false) and AufBedrohungsliste(charakter) then
        return 1, 0, 0
    end

    -- Das vierte Rueckgabefeld (Alpha) bleibt liegen: die Deckkraft
    -- eines Indikators steht in eintrag.farbe[4], und zwei Stellen,
    -- die Alpha setzen, wären eine zu viel.
    local r, g, b = W.Ruf(UnitSelectionColor, charakter)
    r, g, b = W.Zahl(r), W.Zahl(g), W.Zahl(b)
    if r and g and b then return r, g, b end
    return nil
end
I.Reaktionsfarbe = Reaktionsfarbe

-------------------------------------------------
-- I.BalkenFarbe: DIE EINE WEICHE, seit 0.55.0
--
-- Bis 0.54.1 stand sie an einer Stelle (I.Fuellen, für die vier
-- alten Arten), und Module/Lebensbalken hatte seine halbe Abschrift
-- davon -- nur Klassenfarbe, keine Reaktionsfarbe. Der Fehlerbericht
-- lautete "bei den Gruppenzielen funktioniert die Klassenfarbe
-- nicht", und das war kein Fehler: ein Gruppenziel ist meistens ein
-- NPC, und ein NPC hat keine Klasse. Was fehlte, war die
-- Reaktionsfarbe -- die gab es, aber nur für Text, Symbol, Kasten
-- und Rahmen.
--
-- DIE REIHENFOLGE IST DIE VON I.Fuellen und bleibt es: Klasse
-- zuerst, Reaktion als RUECKFALL, dann die eingestellte Farbe. EINE
-- Weiche und nicht zwei Blöcke -- zwei hätten die Gesinnung über
-- die Klassenfarbe geschrieben, weil der zweite gewinnt, und ein
-- Heiler sähe seine Gruppe in Blau, sobald beide Haken sitzen.
-- Dieselbe Falle wurde in 0.46.0 schon einmal gestellt.
--
-- WARUM HIER UND NICHT IN Kern/Werte: der Kommentar an Klassenfarbe
-- oben sagt, bei einer dritten Stelle gehoere das nach Kern. Eine
-- dritte Stelle entsteht aber nur, wenn jemand abschreibt. Module/
-- lädt NACH Rahmen/ und darf von hier holen (Module/Lebensbalken
-- tut es längst) -- also gibt es weiter genau eine Stelle, und sie
-- steht dort, wo die Farbquellen schon stehen.
--
-- Gibt nil zurück, wenn keine Quelle greift. Der Aufrufer weiß
-- selbst, was dann gilt: beim Lebensbalken die eigene Farbe, beim
-- Ressourcenbalken die der Kraftart. Diese Funktion raet nicht.
-------------------------------------------------
function I.BalkenFarbe(eintrag, charakter)
    if type(eintrag) ~= "table" or not charakter then return nil end
    -- HIER STAND EIN ZWEITER RIEGEL: "wenn weder klassenfarbe noch
    -- reaktionsfarbe gesetzt ist, gleich nil". Er war toter Code --
    -- die beiden if darunter fragen dieselben Felder noch einmal, und
    -- eine Gegenprobe, die ihn entfernte, aenderte nichts
    -- Beobachtbares. Ein zweiter Riegel vor demselben Tor ist kein
    -- Schutz, sondern eine Stelle mehr, die beim nächsten Feld
    -- vergessen wird (Regel 13).
    local r, g, b
    if eintrag.klassenfarbe then r, g, b = Klassenfarbe(charakter) end
    if not r and eintrag.reaktionsfarbe then
        r, g, b = Reaktionsfarbe(charakter)
    end
    if not r then return nil end
    return r, g, b
end

-------------------------------------------------
-- Vorrat
--
-- vorrat[eltern][art] ist ein Stapel freier Teile. Die Schlüssel sind
-- schwach: ein Elternrahmen, den niemand mehr hält, nimmt seinen
-- Stapel mit. Knöpfe leben in Sana ohnehin bis zum Neuladen -- der
-- Designer legt aber Vorschaurahmen an und wirft sie weg.
-------------------------------------------------
local vorrat = setmetatable({}, {__mode = "k"})
I.vorrat = vorrat

local function VorratNehmen(eltern, art)
    local nachEltern = vorrat[eltern]
    if not nachEltern then return nil end
    local stapel = nachEltern[art]
    if not stapel then return nil end
    local n = #stapel
    if n == 0 then return nil end
    local teil = stapel[n]
    stapel[n] = nil
    return teil
end

local function VorratZurueck(teil)
    local eltern = teil.eltern
    if not eltern then return end
    local nachEltern = vorrat[eltern]
    if not nachEltern then
        nachEltern = {}
        vorrat[eltern] = nachEltern
    end
    local stapel = nachEltern[teil.art]
    if not stapel then
        stapel = {}
        nachEltern[teil.art] = stapel
    end
    stapel[#stapel + 1] = teil
end

-------------------------------------------------
-- Bauen
--
-- Kasten und Rahmen bekommen eine eigene Hülle (einen Rahmen), die
-- anderen beiden nicht. Grund beim Kasten: S.kern.aussehen.Maske legt
-- ihre Maske immer auf den GANZEN Elternrahmen. Auf knopf.ueber gelegt
-- würde sie den ganzen Knopf abrunden statt den Kasten. Grund beim
-- Rahmen: die vier Kanten brauchen eine gemeinsame Fläche, auf die sie
-- sich beziehen können.
--
-- CreateFrame, CreateTexture und CreateFontString sind auch im Kampf
-- erlaubt. Die GEOMETRIE darauf ist es nicht -- siehe I.Stellen.
-------------------------------------------------
local function BauText(eltern)
    local text = eltern:CreateFontString(nil, "OVERLAY")
    W.Gelingt(text.SetFontObject, text, SCHRIFT_RUECKFALL)
    text:SetWordWrap(false)
    return {region = text}
end

local function BauSymbol(eltern)
    return {region = eltern:CreateTexture(nil, "OVERLAY")}
end

local function BauKasten(eltern)
    local huelle = CreateFrame("Frame", nil, eltern)
    local flaeche = huelle:CreateTexture(nil, "ARTWORK")
    flaeche:SetAllPoints(huelle)
    return {region = huelle, flaeche = flaeche}
end

local function BauRahmen(eltern)
    local huelle = CreateFrame("Frame", nil, eltern)
    local kanten = {}
    for i = 1, 4 do
        kanten[i] = huelle:CreateTexture(nil, "ARTWORK")
    end
    return {region = huelle, kanten = kanten}
end

-- Das Abbild eines Aurenindikators: eine Hülle und ein Vorrat an
-- Kästchen. Die Kästchen entstehen erst in I.Stellen -- wie viele es
-- sind, hängt an der Quelle (ein Platz trägt eines, eine Gruppe
-- mehrere), und die kennt diese Funktion nicht.
local function BauAuren(eltern)
    local huelle = CreateFrame("Frame", nil, eltern)
    return {region = huelle, kaestchen = {}}
end

-- Das Abbild eines Faehigkeitenbalkens: Hülle, Symbolplatz links, der
-- Balken daneben. Gefüllt wird er in I.Stellen mit einem festen Anteil
-- -- eine Vorschau, die mitlaufen würde, wäre eine Uhr im Designer.
local function BauFaehigkeiten(eltern)
    local huelle = CreateFrame("Frame", nil, eltern)
    local grund = huelle:CreateTexture(nil, "BACKGROUND")
    local symbol = huelle:CreateTexture(nil, "ARTWORK")
    local fuellung = huelle:CreateTexture(nil, "ARTWORK")
    return {region = huelle, grund = grund, symbol = symbol,
            fuellung = fuellung}
end

-- Das Abbild eines Ressourcenbalkens: Hülle, Grund, Füllung. Wie
-- beim Faehigkeitenbalken, nur OHNE Symbolplatz -- eine Ressource hat
-- kein Zaubersymbol. Dieselben Feldnamen wie dort, und das ist kein
-- Zufall: I.Loesen räumt "grund", "symbol" und "fuellung" an einer
-- Stelle auf, und eine neue Art mit eigenen Namen bräuchte dort eine
-- zweite Liste.
local function BauRessourcen(eltern)
    local huelle = CreateFrame("Frame", nil, eltern)
    local grund = huelle:CreateTexture(nil, "BACKGROUND")
    local fuellung = huelle:CreateTexture(nil, "ARTWORK")
    return {region = huelle, grund = grund, fuellung = fuellung}
end

-- Das Abbild der Punkteleiste: eine Hülle und ein Vorrat an
-- Kästchen -- genau wie das Aurenabbild, und mit DEMSELBEN Feldnamen
-- "kaestchen", damit I.Loesen sie ohne zweite Liste wegräumt.
local function BauPunkte(eltern)
    local huelle = CreateFrame("Frame", nil, eltern)
    return {region = huelle, kaestchen = {}}
end

-- Das Abbild eines Lebensbalkens: dieselben drei Felder wie beim
-- Ressourcenbalken, und das ist kein Zufall -- I.Loesen räumt
-- "grund", "symbol" und "fuellung" an einer Stelle.
local function BauLebensbalken(eltern)
    local huelle = CreateFrame("Frame", nil, eltern)
    local grund = huelle:CreateTexture(nil, "BACKGROUND")
    local fuellung = huelle:CreateTexture(nil, "ARTWORK")
    return {region = huelle, grund = grund, fuellung = fuellung}
end

local BAU = {
    ["text"] = BauText,
    ["symbol"] = BauSymbol,
    ["kasten"] = BauKasten,
    ["rahmen"] = BauRahmen,
    ["auren"] = BauAuren,
    ["faehigkeiten"] = BauFaehigkeiten,
    ["ressourcen"] = BauRessourcen,
    ["punkte"] = BauPunkte,
    ["lebensbalken"] = BauLebensbalken,
    -- "heilvorschau" STEHT HIER ABSICHTLICH NICHT (0.44.0).
    --
    -- I.Anlegen gibt ohne BAU-Eintrag nil, und damit entsteht für
    -- diese Art WEDER am Knopf NOCH in der Designer-Vorschau ein
    -- Teil. Das ist gewollt: ihre Lage ist nicht frei. Die Balken
    -- hängen an der Fuellkante des Lebensbalkens -- eine Vorschau,
    -- die man daneben legen könnte, zeigte nichts, und ein Griff,
    -- der x und y schreibt, schriebe in Felder, die niemand liest
    -- (zwei Regler, die nichts tun, sind schlimmer als keine).
    --
    -- Sichtbar ist die Art trotzdem: sie steht in der
    -- Indikatorenliste des Designers und trägt dort ihre Farben und
    -- Schalter. Gebaut wird sie von Module/Heilvorschau.lua.
}

-------------------------------------------------
-- I.Anlegen
-------------------------------------------------
function I.Anlegen(eltern, eintrag)
    if not eltern then return nil end
    if type(eintrag) ~= "table" then return nil end
    local art = Art(eintrag.art)
    if not art then return nil end

    local teil = VorratNehmen(eltern, art)
    if not teil then
        local bauen = BAU[art]
        if not bauen then return nil end
        teil = bauen(eltern)
        if not teil or not teil.region then return nil end
        teil.art = art
        teil.eltern = eltern
    end

    teil.frei = false
    -- Die Kennung ist die Identität des Eintrags innerhalb der Vorlage.
    -- Ein Nutzerstring, nie geheim -- darum als Tabellenschlüssel
    -- brauchbar.
    teil.kennung = type(eintrag.kennung) == "string" and eintrag.kennung or nil
    teil.region:Show()
    return teil
end

-------------------------------------------------
-- I.Stellen
--
-- Punkte und Größen sind GEOMETRIE. Auf einem Kind eines geschützten
-- Knopfes sind SetPoint, ClearAllPoints, SetSize, SetWidth und SetHeight
-- im Kampf gesperrt -- und ein gesperrter Aufruf wirft nicht, er
-- geschieht einfach nicht. Ein pcall hilft dagegen also nichts.
--
-- I.Stellen schiebt trotzdem NICHT selbst auf: im Designer liegt die
-- Vorschau auf einem ungeschützten Rahmen, dort ist alles frei, und ein
-- Aufschieben wäre dort nur eine Verzögerung ohne Grund. Der Aufrufer
-- entscheidet. Module/Indikatoren.lua legt den ganzen Aufbau in
-- S.kern.kampf.Aufschieben.
-------------------------------------------------
-- DIE DICKE (0.123.1): gemeldet "es fehlt die Rahmendicke". Bis dahin
-- war jede Linie eines Rahmens einen Bildpunkt stark. Das Feld ist
-- randDicke -- dasselbe wie am Rand einer Fläche, es bedeutet dasselbe.
local function KantenStellen(teil, farbe, dicke)
    local RAND_DICKE = W.Zahl(dicke) or RAND_DICKE
    if RAND_DICKE < 1 then RAND_DICKE = 1 elseif RAND_DICKE > 8 then RAND_DICKE = 8 end
    local huelle = teil.region
    local k = teil.kanten
    if not k then return end

    local oben, unten, links, rechts = k[1], k[2], k[3], k[4]

    oben:ClearAllPoints()
    P.Punkt(oben, "TOPLEFT", huelle, "TOPLEFT", 0, 0)
    P.Punkt(oben, "TOPRIGHT", huelle, "TOPRIGHT", 0, 0)
    P.Hoehe(oben, RAND_DICKE)

    unten:ClearAllPoints()
    P.Punkt(unten, "BOTTOMLEFT", huelle, "BOTTOMLEFT", 0, 0)
    P.Punkt(unten, "BOTTOMRIGHT", huelle, "BOTTOMRIGHT", 0, 0)
    P.Hoehe(unten, RAND_DICKE)

    -- Links und rechts gehen über die ganze Höhe und überdecken die
    -- Ecken von oben und unten. Bei einer deckenden Farbe sieht man das
    -- nicht; bei Alpha unter 1 wären die Ecken sonst heller.
    links:ClearAllPoints()
    P.Punkt(links, "TOPLEFT", huelle, "TOPLEFT", 0, 0)
    P.Punkt(links, "BOTTOMLEFT", huelle, "BOTTOMLEFT", 0, 0)
    P.Breite(links, RAND_DICKE)

    rechts:ClearAllPoints()
    P.Punkt(rechts, "TOPRIGHT", huelle, "TOPRIGHT", 0, 0)
    P.Punkt(rechts, "BOTTOMRIGHT", huelle, "BOTTOMRIGHT", 0, 0)
    P.Breite(rechts, RAND_DICKE)

    for i = 1, 4 do
        k[i]:SetColorTexture(farbe[1], farbe[2], farbe[3], farbe[4])
    end
end

-- DER AKZENTRAND (0.110.0): ein feiner Rand um eine Leiste oder
-- Fläche. Verlangt: "um Leisten oder andere Flächen innerhalb des
-- Unitframes noch feine Akzentrahmen setzen".
--
-- EIN HELFER FUER ALLE: die Leistenmodule rufen ihn an ihrem echten
-- Balken, I.Stellen an der Vorschau -- dieselbe Funktion, also
-- dasselbe Bild. Er hängt einen eigenen Rahmen ÜBER den Träger
-- (zwei Ebenen höher, sonst läge die Füllung eines StatusBar darüber)
-- und merkt ihn am Träger (sanaAkzent).
--
-- DIE FELDER SIND DIE DER FLAECHE (Regel 11): randAn, randDicke,
-- randFarbe. Neu ist nur randZier -- ein gerendertes Metallband aus
-- Media/Fein statt der Linie. Das Band wird NICHT getönt: sein
-- Material ist das Bild, und die Vorgabe von randFarbe ist Schwarz.
--
-- nurBild (für die Fläche): die Linie zeichnet dort schon die Form
-- mit ihrem Eckradius; hier kommt nur das Band dazu.
local function Akzent(traeger, eintrag, nurBild)
    if type(traeger) ~= "table" then return false end
    local A = S.kern.aussehen
    local an = type(eintrag) == "table" and eintrag.randAn == true
    local pfad = an and type(A) == "table" and type(A.FeinPfad) == "function"
        and A.FeinPfad(eintrag.randZier) or nil
    if nurBild and not pfad then an = false end
    local a = traeger.sanaAkzent
    if not an then
        if a then a:Hide() end
        return false
    end
    if not a then
        a = CreateFrame("Frame", nil, traeger)
        a:SetAllPoints(traeger)
        a.kanten = {}
        for i = 1, 4 do a.kanten[i] = a:CreateTexture(nil, "OVERLAY") end
        a.bild = a:CreateTexture(nil, "OVERLAY")
        a.bild:SetAllPoints(a)
        traeger.sanaAkzent = a
    end
    a:SetFrameLevel((W.Zahl(W.Ruf(traeger.GetFrameLevel, traeger)) or 0) + 2)

    local rand = (type(A) == "table" and W.Zahl(A.FEIN_RAND)) or 6
    local bild = false
    if pfad and type(a.bild.SetTextureSliceMargins) == "function" then
        a.bild:SetTexture(pfad)
        bild = W.Gelingt(a.bild.SetTextureSliceMargins, a.bild,
            rand, rand, rand, rand) and true or false
    end
    if bild then a.bild:Show() else a.bild:Hide() end

    local k = a.kanten
    if bild then
        for i = 1, 4 do k[i]:Hide() end
    else
        local d = W.Zahl(eintrag.randDicke) or 1
        -- BIS 8, seit 0.168.3 -- wie das Feld (Kern/Vorlage) und wie
        -- bei der Art "rahmen". Bis dahin 4: der Regler lief bis 8,
        -- und zwischen 5 und 8 änderte sich an einer Leiste nichts.
        if d < 1 then d = 1 elseif d > 8 then d = 8 end
        local f = Farbe(eintrag.randFarbe)
        k[1]:ClearAllPoints()
        P.Punkt(k[1], "TOPLEFT", a, "TOPLEFT", 0, 0)
        P.Punkt(k[1], "TOPRIGHT", a, "TOPRIGHT", 0, 0)
        P.Hoehe(k[1], d)
        k[2]:ClearAllPoints()
        P.Punkt(k[2], "BOTTOMLEFT", a, "BOTTOMLEFT", 0, 0)
        P.Punkt(k[2], "BOTTOMRIGHT", a, "BOTTOMRIGHT", 0, 0)
        P.Hoehe(k[2], d)
        -- Links und rechts ZWISCHEN oben und unten: bei einer
        -- durchscheinenden Randfarbe wären die Ecken sonst doppelt.
        k[3]:ClearAllPoints()
        P.Punkt(k[3], "TOPLEFT", a, "TOPLEFT", 0, -d)
        P.Punkt(k[3], "BOTTOMLEFT", a, "BOTTOMLEFT", 0, d)
        P.Breite(k[3], d)
        k[4]:ClearAllPoints()
        P.Punkt(k[4], "TOPRIGHT", a, "TOPRIGHT", 0, -d)
        P.Punkt(k[4], "BOTTOMRIGHT", a, "BOTTOMRIGHT", 0, d)
        P.Breite(k[4], d)
        for i = 1, 4 do
            k[i]:SetColorTexture(f[1], f[2], f[3], f[4])
            k[i]:Show()
        end
    end
    a.sanaBild = bild or nil
    a:Show()
    return true
end
I.Akzent = Akzent

-- DER ZIERRAHMEN (0.109.0): EINE Textur in neun Teilen statt der vier
-- Linien. Angelegt erst, wenn ein Eintrag ihn verlangt -- die meisten
-- Rahmen sind Aggro- und Zielränder und brauchen ihn nie.
--
-- NUR OHNE EIGENES MODUL (dieselbe Frage wie I.NimmtEinheitenfarbe):
-- Aggro und Hervorheben färben die vier Kanten selbst, zum Teil über
-- die Maschine; ein Bild darunter bliebe stehen, während die Linien
-- blinken. Der Designer bietet die Auswahl dort gar nicht an.
--
-- Rückgabe true, wenn der Zierrahmen steht. teil.zierAn merkt es für
-- Faerben und Loesen.
local ZIER_RAND = 20
I.ZIER_RAND = ZIER_RAND
local function ZierStellen(teil, eintrag)
    local A = S.kern.aussehen
    local pfad = nil
    if type(A) == "table" and type(A.ZierPfad) == "function"
        and type(eintrag) == "table"
        and quellen[Quelle(eintrag.quelle)] == nil then
        pfad = A.ZierPfad(eintrag.zierrahmen)
    end
    -- FEIN GERENDERTE RAHMEN (0.120.1) haben mehr als ein Texel je
    -- Einheit. Der Schnittrand zählt in Texeln und lässt sich nicht
    -- skalieren; also bekommt ein solcher Rahmen eine EIGENE Textur
    -- auf einem Unterrahmen mit Skala 1/fein: dort sind 40 Texel
    -- wieder 20 Einheiten. Zwei Texturen statt einer umgehängten --
    -- teil.zier ist immer die, die gerade gilt.
    local fein = 1
    if pfad and type(A.ZIER_FEIN) == "table" then
        fein = tonumber(A.ZIER_FEIN[eintrag.zierrahmen]) or 1
    end
    local alt = teil.zier
    local z = nil
    if pfad and fein > 1 then
        if not teil.zierHalter then
            local h = CreateFrame("Frame", nil, teil.region)
            h:SetAllPoints(teil.region)
            -- Dieselbe Ebene wie der Indikator: der Unterrahmen soll
            -- nichts verdecken, was bisher darüber lag.
            W.Gelingt(h.SetFrameLevel, h, W.Zahl(W.Ruf(teil.region.GetFrameLevel,
                teil.region)) or 1)
            teil.zierHalter = h
        end
        teil.zierHalter:SetScale(1 / fein)
        z = teil.zierFein
        if not z then
            z = teil.zierHalter:CreateTexture(nil, "ARTWORK")
            teil.zierFein = z
        end
    elseif pfad then
        z = teil.zierGrob
        if not z then
            z = teil.region:CreateTexture(nil, "ARTWORK")
            teil.zierGrob = z
        end
    end
    if z and type(z.SetTextureSliceMargins) ~= "function" then
        -- Ein Client ohne die Neunteilung zeigt lieber die Linien als
        -- ein auf die Knopfgrösse gezerrtes Bild.
        z:Hide()
        teil.zierFehlt = true
    end
    if alt and alt ~= z then alt:Hide() end
    if z then teil.zier = z else z = alt end
    local an = pfad ~= nil and z ~= nil and not teil.zierFehlt
    if an then
        z:ClearAllPoints()
        local basis = fein > 1 and teil.zierHalter or teil.region
        -- Überstand (0.122.0, Holzleisten): ringsum größer als der
        -- Indikator. Gezählt in Einheiten -- auf dem Unterrahmen also
        -- mal fein, denn dort ist eine Einheit fein Schritte lang.
        local ueber = 0
        if type(A.ZIER_UEBERSTAND) == "table" then
            ueber = (tonumber(A.ZIER_UEBERSTAND[eintrag.zierrahmen]) or 0) * fein
        end
        if ueber > 0 then
            z:SetPoint("TOPLEFT", basis, "TOPLEFT", -ueber, ueber)
            z:SetPoint("BOTTOMRIGHT", basis, "BOTTOMRIGHT", ueber, -ueber)
        else
            z:SetAllPoints(basis)
        end
        z:SetTexture(pfad)
        local rand = ZIER_RAND * fein
        an = W.Gelingt(z.SetTextureSliceMargins, z,
            rand, rand, rand, rand) and true or false
        -- Kacheln oder strecken (0.120.0). JEDES MAL gesetzt: dieselbe
        -- Textur trägt nach einem Wechsel des Rahmens sonst die
        -- Betriebsart des vorigen.
        local Modus = type(Enum) == "table" and Enum.UITextureSliceMode or nil
        if an and type(Modus) == "table"
            and type(z.SetTextureSliceMode) == "function" then
            local kacheln = type(A.ZIER_GEKACHELT) == "table"
                and A.ZIER_GEKACHELT[eintrag.zierrahmen] == true
            W.Gelingt(z.SetTextureSliceMode, z,
                kacheln and Modus.Tiled or Modus.Stretched)
        end
    end
    if z then if an then z:Show() else z:Hide() end end
    for i = 1, 4 do
        local k = teil.kanten and teil.kanten[i]
        if k then if an then k:Hide() else k:Show() end end
    end
    teil.zierAn = an or nil
    return an
end

-- Die Maske nur dann, wenn der Client sie kann UND der Kasten ein
-- bemessenes Rechteck ist. Die Neun-Teile-Maske schneidet eine Textur
-- nach ihrer Größe zu; ohne Breite und Höhe gibt es nichts
-- zuzuschneiden.
-- DIE FLAECHE ALS HINTERGRUND (0.63.0).
--
-- Verlangt war "den Hintergrund ebenfalls als Indikator anlegen", und
-- die Messung hat gezeigt, dass Sana das fast schon konnte: eine
-- Flaeche mit Breite 0 und Hoehe 0 fuellt den ganzen Knopf. Was
-- fehlte, war Radius, Rand und Schatten -- also hat die vorhandene
-- Art sie bekommen, statt dass eine elfte danebengestellt wurde.
--
-- DER RUNDRAHMEN ENTSTEHT ERST, WENN ER GEBRAUCHT WIRD. Die
-- allermeisten Flaechen sind scharfkantig und randlos; fuer die waere
-- ein zweiter Rahmen samt zwei Texturen reine Kosten. A.Rundrahmen
-- merkt sich sein Werk am Ziel (ziel._sanaRundrahmen), ein zweiter
-- Ruf gibt also dasselbe zurueck.
--
-- UND EINMAL DA, BLEIBT ER DA -- auch wenn der Nutzer Radius auf 0
-- und den Rand wieder aus stellt. Das ist Absicht und kein Versehen:
-- ein Rundrahmen mit Radius 0 und ohne Rand zeichnet genau dasselbe
-- Rechteck wie die einfache Textur, und ihn abzuraeumen hiesse, die
-- Farbe zurueck auf teil.flaeche zu holen und die Form zu
-- zerstoeren -- zwei Wege fuer einen Zustand, den man im selben
-- Augenblick wieder verlassen kann. Was hier gespart wird, ist der
-- Rahmen fuer die vielen Flaechen, die NIE einen Radius bekommen.
local function KastenForm(teil, eintrag)
    local A = S.kern.aussehen
    if not A or type(A.Rundrahmen) ~= "function" then return nil end
    local radius = W.Zahl(eintrag.kastenRadius) or 0
    local randAn = eintrag.randAn == true
    if teil.form then return teil.form end
    if radius <= 0 and not randAn then return nil end
    if type(A.KannRunden) == "function" and not A.KannRunden() then
        return nil
    end
    local form = W.Ruf(A.Rundrahmen, teil.region, {rand = false})
    if not form then return nil end
    teil.form = form
    -- DIE EINFACHE TEXTUR TRITT AB, sobald die Form da ist: zwei
    -- Flaechen uebereinander waeren zwei Wahrheiten ueber die Farbe,
    -- und die untere schiene an den runden Ecken hervor.
    if teil.flaeche then teil.flaeche:SetAlpha(0) end
    return form
end

-- DER SCHATTEN liegt unter der Flaeche und folgt ihrem Radius --
-- dieselbe Technik, die Module/Grund bis 0.62.0 fuer den ganzen Knopf
-- benutzt hat.
local function KastenSchatten(teil, eintrag)
    local A = S.kern.aussehen
    if not A or type(A.Schatten) ~= "function" then return end
    local an = eintrag.schatten == true
    if not teil.schatten then
        if not an then return end
        local neu = W.Ruf(A.Schatten, teil.region, {
            radius = W.Zahl(eintrag.kastenRadius) or 0,
            staerke = W.Zahl(eintrag.schattenStaerke) or 100,
            an = true,
        })
        -- nil heisst: dieser Client traegt keine Neun-Teile-Grafik.
        -- Dann bleibt die Flaeche ohne Schatten -- eine gedehnte
        -- Schattengrafik waere ein verwaschener Fleck.
        if not neu then return end
        teil.schatten = neu
        return
    end
    W.Gelingt(teil.schatten.Radius, teil.schatten,
        W.Zahl(eintrag.kastenRadius) or 0)
    W.Gelingt(teil.schatten.Staerke, teil.schatten,
        W.Zahl(eintrag.schattenStaerke) or 100)
    W.Gelingt(teil.schatten.An, teil.schatten, an)
end

local function KastenMaske(teil, breite, hoehe)
    local A = S.kern.aussehen
    if not A or type(A.Maske) ~= "function" then return end
    if type(A.KannRunden) ~= "function" or not A.KannRunden() then return end
    if breite <= 0 or hoehe <= 0 then return end
    if not teil.flaeche then return end

    local maske = teil.maske
    if not maske then
        maske = A.Maske(teil.region, KASTEN_RADIUS)
        if not maske then return end
        teil.maske = maske
        maske:An(teil.flaeche)
    end
    maske:Radius(KASTEN_RADIUS)
end

-------------------------------------------------
-- DIE DARSTELLUNG EINES BUFFS (0.115.0)
--
-- Verlangt: "eine optionale Einstellung unter Buffs ... dass anstelle
-- von Icons selbst gewählte Symbole oder auch Fläche bzw. Verläufe
-- kommen". EINE Stelle malt, drei rufen sie: der echte Aurenknopf
-- (Module/Auren), das Abbild im Designer (hier) und die Probegruppe.
-- Malte jeder selbst, zeigte der Designer bald etwas anderes als das
-- Spiel.
--
-- Liefert true, wenn gemalt wurde -- false heißt "Zaubersymbol", und
-- der Rufer tut, was er bisher tat. NUR FÜR DIE QUELLE "aurenBuffs":
-- ein Debuff, der sein Symbol verliert, sagt nicht mehr, welcher er
-- ist.
--
-- DER VERLAUF läuft von voller Farbe (oben) zu fast durchsichtig
-- (unten), über SetGradient -- derselbe Weg wie der Schimmer in
-- Module/Lebensbalken (dort belegt). SetGradient und SetVertexColor
-- schreiben denselben Kanal; darum steht die Scheitelfarbe am Anfang
-- auf Weiß, sonst erbte eine wiederverwendete Textur den alten Verlauf.
-------------------------------------------------
local VERLAUF_FUSS = 0.15
function I.AurenDarstellung(eintrag)
    if type(eintrag) ~= "table" or eintrag.quelle ~= "aurenBuffs" then
        return "symbol"
    end
    local d = eintrag.darstellung
    if d == "flaeche" or d == "verlauf" then return d end
    local A = S.kern.aussehen
    if type(d) == "string" and type(A) == "table"
        and type(A.FormPfad) == "function" and A.FormPfad(d) then
        return d
    end
    return "symbol"
end

function I.AurenFarbe(eintrag)
    local f = type(eintrag) == "table" and eintrag.farbe or nil
    if type(f) ~= "table" then return 1, 1, 1, 1 end
    local function z(v)
        if type(v) ~= "number" then return 1 end
        if v < 0 then return 0 elseif v > 1 then return 1 end
        return v
    end
    return z(f[1]), z(f[2]), z(f[3]), z(f[4])
end

function I.AurenBild(tex, eintrag)
    local d = I.AurenDarstellung(eintrag)
    if d == "symbol" or type(tex) ~= "table" then return false end
    local r, g, b, a = I.AurenFarbe(eintrag)
    W.Gelingt(tex.SetTexCoord, tex, 0, 1, 0, 1)
    W.Gelingt(tex.SetVertexColor, tex, 1, 1, 1, 1)
    if d == "flaeche" then
        return W.Gelingt(tex.SetColorTexture, tex, r, g, b, a) and true or false
    elseif d == "verlauf" then
        if not W.Gelingt(tex.SetColorTexture, tex, 1, 1, 1, 1) then return false end
        local unten = type(CreateColor) == "function"
            and W.Ruf(CreateColor, r, g, b, a * VERLAUF_FUSS) or nil
        local oben = unten and W.Ruf(CreateColor, r, g, b, a) or nil
        if not (oben and type(tex.SetGradient) == "function"
            and W.Gelingt(tex.SetGradient, tex, "VERTICAL", unten, oben)) then
            -- Kein Verlauf zu haben: die Fläche ist der ehrliche Rest.
            W.Gelingt(tex.SetColorTexture, tex, r, g, b, a)
        end
        return true
    end
    local pfad = S.kern.aussehen.FormPfad(d)
    if not W.Gelingt(tex.SetTexture, tex, pfad) then return false end
    W.Gelingt(tex.SetVertexColor, tex, r, g, b, a)
    return true
end

-------------------------------------------------
-- DIE EIGENEN ZAUBER (0.116.0)
--
-- Verlangt: "wie bekommen wir jetzt verschiedenfarbige Symbole hin ...
-- einzelne Indikatoren, die sozusagen als Subindikatoren in Buffs oder
-- Dauerbuffs liegen". Je Zauber Name, Darstellung, Farbe -- gespeichert
-- als Text im Feld "unterBuffs" ("Name=darstellung=rrggbb;...").
--
-- HÖCHSTENS ACHT: jeder ist im Spiel eine eigene Aurengruppe mit einem
-- eigenen Vorrat an Knöpfen (Module/Auren), und mehr als acht Farben
-- hält auf einem Unitframe niemand auseinander.
--
-- I.AurenUnterEintrag legt den Zauber ÜBER den Eintrag des Indikators:
-- Darstellung und Farbe vom Zauber, alles andere (Größe, Laufzeit,
-- Restzeit-Balken) geerbt. So brauchen die Malfunktion und der
-- Ausstatter keinen zweiten Weg.
-------------------------------------------------
I.UNTER_MAX = 8
local UNTER_ART = {symbol = true, flaeche = true, verlauf = true,
    quadrat = true, kreis = true, raute = true, dreieck = true, stern = true}

function I.AurenUnter(eintrag)
    local liste = {}
    if type(eintrag) ~= "table" or eintrag.quelle ~= "aurenBuffs" then return liste end
    local text = eintrag.unterBuffs
    if type(text) ~= "string" or text == "" then return liste end
    local drin = {}
    for stueck in text:gmatch("[^;]+") do
        local name, art, hex = stueck:match("^%s*([^=]-)%s*=%s*(%a+)%s*=%s*(%x%x%x%x%x%x)%s*$")
        if name and name ~= "" and UNTER_ART[art] and not drin[name]
            and #liste < I.UNTER_MAX then
            drin[name] = true
            liste[#liste + 1] = {name = name, darstellung = art,
                farbe = {tonumber(hex:sub(1, 2), 16) / 255,
                         tonumber(hex:sub(3, 4), 16) / 255,
                         tonumber(hex:sub(5, 6), 16) / 255, 1}}
        end
    end
    return liste
end

function I.AurenUnterText(liste)
    local teile = {}
    for _, u in ipairs(liste or {}) do
        local f = type(u.farbe) == "table" and u.farbe or {1, 1, 1}
        local function h(v)
            v = tonumber(v) or 1
            if v < 0 then v = 0 elseif v > 1 then v = 1 end
            return math.floor(v * 255 + 0.5)
        end
        teile[#teile + 1] = string.format("%s=%s=%02x%02x%02x", tostring(u.name),
            UNTER_ART[u.darstellung] and u.darstellung or "quadrat",
            h(f[1]), h(f[2]), h(f[3]))
    end
    return table.concat(teile, ";")
end

function I.AurenUnterEintrag(eintrag, nummer)
    local u = I.AurenUnter(eintrag)[nummer]
    if not u then return nil end
    return setmetatable({darstellung = u.darstellung, farbe = u.farbe,
        unterName = u.name}, {__index = eintrag})
end

-- Die Höhe des Restzeit-Balkens zu einer Symbolgröße: ein Sechstel,
-- mindestens zwei Bildpunkte. Öffentlich, weil der echte Knopf und das
-- Abbild dieselbe Zahl brauchen.
function I.RestBalkenHoehe(groesse)
    local h = math.floor((tonumber(groesse) or 18) / 6 + 0.5)
    if h < 2 then h = 2 end
    return h
end

-------------------------------------------------
-- FUELLRICHTUNG UND UMBRUCH (0.166.0)
--
-- Gemeldet mit Bild: "bei den Dauerbuffs kann ich die Größe der Box
-- nicht verändern, und ich hätte gern, dass, wenn mehrere
-- Reihen/Spalten aufgehen, von rechts nach links gefüllt wird und
-- nicht wie jetzt von links nach rechts".
--
-- EINE RECHNUNG FUER DEN ECHTEN BEHAELTER UND DAS ABBILD, darum hier
-- und öffentlich. Zurück: sx (1 rechts, -1 links), sy (-1 unten,
-- 1 oben -- Blizzards Vorzeichen, AnchorUtil.FlowDirection), die Ecke,
-- von der aus gefüllt wird, und wie viele in eine Reihe gehen (0: bis
-- zum Rand des Unitframes).
--
-- UND DER VERSATZ dx, dy fuer den Fall, dass nicht nach rechts unten
-- gefüllt wird. Die Regel: DAS ERSTE SYMBOL BLEIBT, WO ES STAND. Der
-- Behälter hing bisher mit seinem Punkt "anker" am selben Punkt des
-- Unitframes; mit einem einzelnen Symbol ist er g x g gross. Genau
-- dieses Feld ist der Ursprung, und der Behälter hängt dann mit der
-- ECKE daran, von der aus er wächst -- sonst schöbe jede neue Spalte
-- die erste weiter. Der Punkt am Unitframe bleibt "anker": das
-- Ziehen im Designer wählt ihn selbst (BesterAnker), die Richtung
-- darf nicht an ihm hängen.
-------------------------------------------------
local WACHSTUM = {
    rechtsunten = {1, -1}, linksunten = {-1, -1},
    rechtsoben = {1, 1}, linksoben = {-1, 1},
}
function I.AurenFluss(eintrag)
    local w = WACHSTUM[type(eintrag) == "table" and eintrag.wachstum or ""]
        or WACHSTUM.rechtsunten
    local sx, sy = w[1], w[2]
    local je = math.floor((tonumber(type(eintrag) == "table" and eintrag.jeLinie) or 0) + 0.5)
    if je < 0 then je = 0 elseif je > 20 then je = 20 end
    local ecke = (sy == 1 and "BOTTOM" or "TOP") .. (sx == -1 and "RIGHT" or "LEFT")
    return sx, sy, ecke, je, not (sx == 1 and sy == -1)
end

-- Um wie viel der Behälter (Punkt "ecke") gegen den Punkt "anker" des
-- Unitframes versetzt wird, damit das erste Symbol auf dem Ursprung
-- liegt. g ist die Symbolgröße.
function I.AurenFlussVersatz(anker, sx, sy, g)
    anker = type(anker) == "string" and anker or "TOPLEFT"
    local hf = anker:find("LEFT", 1, true) and 0
        or (anker:find("RIGHT", 1, true) and 1 or 0.5)
    local vf = anker:find("TOP", 1, true) and 0
        or (anker:find("BOTTOM", 1, true) and 1 or 0.5)
    local dx = (sx == -1) and (1 - hf) * g or -hf * g
    local dy = (sy == 1) and (vf - 1) * g or vf * g
    return dx, dy
end

-- Das Abbild eines Aurenindikators stellen.
--
-- Breite und Höhe werden GERECHNET und nicht gelesen: am echten Knopf
-- bemisst sich der Behälter selbst, hier muss dasselbe Maß
-- herauskommen, damit der Griff des Designers über dem liegt, was im
-- Spiel zu sehen ist. Ein Platz trägt EIN Symbol, eine Gruppe
-- mehrere mit Abstand dazwischen.
local function AurenStellen(teil, eintrag)
    local region = teil.region
    local g = Mass(eintrag.symbolGroesse)
    if g < 8 then g = 18 end
    local abstand = Mass(eintrag.abstand)
    local zahl = VORSCHAU_KAESTCHEN
    if eintrag.quelle == "aurenEntfernbar" then zahl = 1 abstand = 0 end
    -- Selten mehr als zwei zugleich (0.88.0) -- die Vorschau soll
    -- nicht breiter aussehen, als es im Spiel je wird.
    if eintrag.quelle == "aurenDefensiv" or eintrag.quelle == "aurenExtern"
        or eintrag.quelle == "aurenBoss" then
        zahl = 2
    end

    -- SENKRECHT (0.94.0): dieselben Kästchen als Spalte, von oben
    -- nach unten -- so legt der Client eine Gruppe mit senkrechter
    -- Achse aus (Module/Auren, SetFlowLayoutAxis).
    -- MIT EIGENEN ZAUBERN (0.116.0): je Zauber ein Kästchen in seiner
    -- Darstellung, dahinter eines für die übrigen Buffs, wenn sie
    -- erscheinen sollen.
    local unter = I.AurenUnter(eintrag)
    if #unter > 0 then
        zahl = #unter + ((eintrag.restBuffs ~= false) and 1 or 0)
    end

    -- UMBRUCH UND RICHTUNG (0.166.0), nur bei einer Gruppe. Mit
    -- "Umbruch nach" n zeigt das Abbild eine volle Reihe und EIN
    -- Kästchen der nächsten -- so sieht man, wohin sie aufgeht.
    local sx, sy, ecke, je, anders = 1, -1, "TOPLEFT", 0, false
    if eintrag.quelle ~= "aurenEntfernbar" then
        sx, sy, ecke, je, anders = I.AurenFluss(eintrag)
    end
    local reihe = zahl
    if je > 0 then reihe = je zahl = je + 1 end

    local hoch = eintrag.senkrecht == true and zahl > 1
    local lang = reihe * g + (reihe - 1) * abstand
    if anders then
        -- Der URSPRUNG: das Feld des ersten Symbols. Alles Weitere
        -- liegt in Füllrichtung daneben, auch ausserhalb der Region --
        -- siehe I.AurenFluss.
        P.Groesse(region, g, g)
    elseif hoch then P.Groesse(region, g, lang) else P.Groesse(region, lang, g) end

    local vorrat = teil.kaestchen
    if type(vorrat) ~= "table" then vorrat = {} teil.kaestchen = vorrat end
    for i = 1, zahl do
        local k = vorrat[i]
        if not k then
            k = region:CreateTexture(nil, "ARTWORK")
            vorrat[i] = k
        end
        -- Erst das Grau, dann die Darstellung: SetColorTexture räumt
        -- eine Formdatei weg, die Scheitelfarbe einen alten Verlauf.
        W.Gelingt(k.SetVertexColor, k, 1, 1, 1, 1)
        k:SetColorTexture(AUREN_GRAU[1], AUREN_GRAU[2], AUREN_GRAU[3],
            AUREN_GRAU[4])
        I.AurenBild(k, I.AurenUnterEintrag(eintrag, i) or eintrag)
        k:ClearAllPoints()
        local stelle = (i - 1) % reihe
        local zeile = math.floor((i - 1) / reihe)
        local schritt = g + abstand
        if hoch then
            P.Punkt(k, ecke, region, ecke, zeile * schritt * sx, stelle * schritt * sy)
        else
            P.Punkt(k, ecke, region, ecke, stelle * schritt * sx, zeile * schritt * sy)
        end
        P.Groesse(k, g, g)
        k:Show()
    end
    -- Was von einem größeren Raster uebrig ist, verschwindet. Nicht
    -- wegwerfen: eine Textur lässt sich in WoW nicht löschen, und
    -- der Vorrat hängt am Teil, das selbst wiederverwendet wird.
    for i = zahl + 1, #vorrat do vorrat[i]:Hide() end

    -- DER RESTZEIT-BALKEN IM ABBILD (0.115.0): je Kästchen ein Strich
    -- am unteren Rand, jeder etwas kürzer als der vorige -- so sieht
    -- man, dass er schrumpft, ohne dass im Designer etwas läuft.
    local striche = teil.reststriche
    local mitBalken = eintrag.quelle == "aurenBuffs" and eintrag.restBalken == true
    if mitBalken and type(striche) ~= "table" then
        striche = {}
        teil.reststriche = striche
    end
    if type(striche) == "table" then
        local r, gr, b, a = I.AurenFarbe(eintrag)
        local h = I.RestBalkenHoehe(g)
        for i = 1, math.max(zahl, #striche) do
            local s = striche[i]
            if mitBalken and i <= zahl then
                if not s then
                    s = region:CreateTexture(nil, "OVERLAY")
                    striche[i] = s
                end
                s:SetColorTexture(r, gr, b, a)
                s:ClearAllPoints()
                P.Punkt(s, "BOTTOMLEFT", vorrat[i], "BOTTOMLEFT", 0, 0)
                P.Groesse(s, math.max(2, g * (1 - (i - 1) * 0.25)), h)
                s:Show()
            elseif s then
                s:Hide()
            end
        end
    end
end

-- DIE RUECKFALLHOEHE EINES BALKENS.
--
-- Nicht MASS_RUECKFALL: das sind 12 Bildpunkte für ein Kästchen. Ein
-- Balken ohne eigene Höhe soll so hoch sein, dass Symbol und Schrift
-- darin Platz haben -- 14 ist die Höhe, mit der der Balken im Vorgänger
-- ausgeliefert wurde, und sie hat sich dort bewährt.
local BALKEN_HOEHE = 14
I.BALKEN_HOEHE = BALKEN_HOEHE

-- Wie voll das Abbild steht. Ein Balken bei null sähe aus wie ein
-- leerer Kasten, einer bei voll wie eine Fläche; bei knapp zwei
-- Dritteln sieht man, dass es ein Balken ist und wo die Kante läuft.
-- DIE VORSCHAU ZEIGT VOLLE BALKEN (0.64.0), vorher 60 Prozent.
--
-- Verlangt: "das Template bitte immer mit vollem Lebensbalken und den
-- Einstellungen die dafuer gesetzt wurden". Die 0,6 waren ein Bild
-- davon, dass ein Balken ueberhaupt fuellt -- im Designer geht es
-- aber um Lage, Groesse und Farbe, und dafuer ist der volle Balken
-- die ehrlichere Vorlage: so gross wird er im Spiel, so viel Platz
-- nimmt er den Nachbarn weg.
--
-- DER NAME BLEIBT, obwohl die Zahl jetzt 1 ist: die Stelle heisst
-- weiter "wie voll ist ein Balken in der Vorschau", und wer sie
-- wieder herabsetzen will, findet sie unter diesem Namen.
local VORSCHAU_ANTEIL = 1

-- Das Abbild eines Faehigkeitenbalkens stellen.
--
-- BREITE 0 HEISST WIE BEIM KASTEN: die Breite des Knopfes. Das ist der
-- häufigste Wunsch -- ein Balken über die ganze Knopfbreite -- und
-- dieselbe Regel, die der Kasten schon trägt.
--
-- HÖHE 0 HEISST DAGEGEN NICHT "Höhe des Knopfes". Ein Balken, der so
-- hoch ist wie der Knopf, ist kein Balken mehr, sondern eine Fläche;
-- wer das will, nimmt einen Kasten. Ohne Angabe gilt darum
-- BALKEN_HOEHE. Die beiden Achsen sind hier also NICHT gleich --
-- absichtlich, und das ist der Grund, warum es dasteht.
--
-- GERECHNET WIRD AN EINER STELLE, und das ist der Grund, warum diese
-- Funktion oeffentlich ist: Module/Faehigkeitenbalken.lua bemisst den
-- echten Balken und braucht GENAU dieselben zwei Zahlen. Liefen sie
-- auseinander, laege der Griff des Designers neben dem, was im Spiel
-- zu sehen ist -- derselbe Grund, aus dem das Aurenabbild seine Maße
-- rechnet statt sie zu lesen.
function I.BalkenMasse(eintrag, bezug)
    local breite = Mass(eintrag and eintrag.breite)
    local hoehe = Mass(eintrag and eintrag.hoehe)
    local b = breite
    if b <= 0 then
        b = bezug and W.Zahl(bezug:GetWidth()) or nil
        if type(b) ~= "number" or b <= 0 then b = MASS_RUECKFALL end
    end
    return b, hoehe > 0 and hoehe or BALKEN_HOEHE
end

local function FaehigkeitenStellen(teil, eintrag, bezug)
    local region = teil.region
    local b, h = I.BalkenMasse(eintrag, bezug)
    P.Groesse(region, b, h)

    local f = Farbe(eintrag.farbe)

    if teil.grund then
        teil.grund:ClearAllPoints()
        teil.grund:SetAllPoints(region)
        teil.grund:SetColorTexture(0, 0, 0, 0.6)
    end

    -- Das Symbol ist quadratisch und so hoch wie der Balken. Ein
    -- Bildchen gibt es in der Vorschau nicht -- welches es wäre, weiß
    -- erst der laufende Zauber --, darum eine graue Fläche. Dieselbe
    -- Überlegung wie beim Aurenabbild: sie sagt "hier liegt etwas, das
    -- im Spiel ein Symbol ist", ohne eines vorzutäuschen.
    if teil.symbol then
        teil.symbol:ClearAllPoints()
        P.Punkt(teil.symbol, "TOPLEFT", region, "TOPLEFT", 0, 0)
        P.Groesse(teil.symbol, h, h)
        teil.symbol:SetColorTexture(AUREN_GRAU[1], AUREN_GRAU[2],
            AUREN_GRAU[3], AUREN_GRAU[4])
        teil.symbol:Show()
    end

    if teil.fuellung then
        local rest = b - h - 1
        if rest < 1 then rest = 1 end
        teil.fuellung:ClearAllPoints()
        P.Punkt(teil.fuellung, "TOPLEFT", region, "TOPLEFT", h + 1, 0)
        P.Groesse(teil.fuellung, math.max(1, rest * VORSCHAU_ANTEIL), h)
        teil.fuellung:SetColorTexture(f[1], f[2], f[3], f[4])
        teil.fuellung:Show()
    end
end

-- WIE VIELE PUNKTE DAS ABBILD ZEIGT (0.53.0). Fünf, weil fünf die
-- häufigste Zahl ist (Combopunkte, Heilige Kraft, Chi); Runen sind
-- sechs, Seelensplitter drei bis fünf. Im Spiel entscheidet das die
-- Klasse, hier geht es nur darum, Abstand und Richtung zu sehen.
local VORSCHAU_PUNKTE = 5
I.VORSCHAU_PUNKTE = VORSCHAU_PUNKTE

-- DIE BREITE EINES EINZELNEN PUNKTES -- an EINER Stelle gerechnet,
-- aus demselben Grund, aus dem I.BalkenMasse oeffentlich ist:
-- Module/Ressourcenbalken.lua bemisst die echte Leiste und braucht
-- genau diese Zahl. Liefen sie auseinander, läge der Griff des
-- Designers neben dem, was im Spiel steht.
--
-- Die Rechnung ist die des Moduls seit 0.5.0: die Leiste wird auf die
-- Punkte verteilt, die Abstände liegen DAZWISCHEN (also n-1 Stück).
-- Mindestens eine Einheit, damit eine schmale Leiste mit vielen
-- Punkten nicht in Nullbreiten fällt.
function I.PunkteMasse(eintrag, bezug, anzahl)
    local b, h = I.BalkenMasse(eintrag, bezug)
    local n = (type(anzahl) == "number" and anzahl >= 1)
        and math.floor(anzahl) or 1
    local abstand = Mass(eintrag and eintrag.abstand)
    local einzeln = (b - abstand * (n - 1)) / n
    if einzeln < 1 then einzeln = 1 end
    return einzeln, h, b, abstand
end

-- DIE FÜLLRICHTUNG EINES BALKENS (0.94.0), für alle Balkenarten an
-- einer Stelle: "senkrecht" füllt von unten nach oben.
-- SetOrientation steht in SimpleStatusBarAPIDocumentation, in beiden
-- Bäumen.
function I.Fuellrichtung(eintrag)
    if type(eintrag) == "table" and eintrag.senkrecht == true then
        return "VERTICAL"
    end
    return "HORIZONTAL"
end

function I.BalkenRichten(balken, eintrag)
    if not balken then return end
    W.Gelingt(balken.SetOrientation, balken, I.Fuellrichtung(eintrag))
end

-- DIE LAGE EINER PUNKTELEISTE (0.93.0): alles, was Modul und Abbild
-- zum Legen brauchen, an EINER Stelle gerechnet.
--
--   breite, hoehe   die Leiste
--   pb, ph          ein Punkt
--   sx, sy          der Schritt von Punkt zu Punkt (ab BOTTOMLEFT)
--   senkrecht       die Punkte stehen übereinander
--   fuellt          "HORIZONTAL" oder "VERTICAL"
--
-- OHNE EIGENE PUNKTMASSE teilen sich die Punkte die Leiste, wie seit
-- 0.5.0 (I.PunkteMasse). SENKRECHT ist dieselbe Leiste um 90 Grad
-- gedreht, der erste Punkt unten: "Breite" ist dann die LÄNGE des
-- Stapels, "Höhe" seine Dicke, und Breite 0 heißt die Höhe des
-- Knopfes, so wie sie waagerecht seine Breite heißt.
--
-- MIT EIGENEN PUNKTMASSEN (0.93.1, punktBreite/punktHoehe > 0) hat
-- jeder Punkt genau dieses Maß, in BEIDEN Lagen -- so wird aus fünf
-- breiten, flachen Balken ein Stapel, statt aus fünf schmalen, hohen
-- eine Säule. Gemeldet am Bild: senkrecht standen die Balken hochkant
-- übereinander. Die Leiste ist dann so groß wie ihre Punkte samt
-- Abständen; Breite und Höhe des Indikators gelten für die Achse
-- nicht mehr, deren Punktmaß gesetzt ist.
--
-- RUND: ein Kreis, Durchmesser die kleinere Kante des Punktes; die
-- Kreise stehen im ABSTAND (verlangt: "enger zusammenrückbar").
--
-- GEFÜLLT WIRD ENTLANG DER LÄNGEREN KANTE des Punktes -- ein breiter
-- Balken lädt von links, ein hoher von unten. Bei gleichen Kanten
-- entscheidet die Lage der Leiste.
function I.PunkteLage(eintrag, bezug, anzahl)
    local e = type(eintrag) == "table" and eintrag or {}
    local senkrecht = e.senkrecht == true
    local rund = e.punkteRund == true
    local einzeln, dicke, laenge, abstand =
        I.PunkteMasse(eintrag, bezug, anzahl)
    local n = (type(anzahl) == "number" and anzahl >= 1)
        and math.floor(anzahl) or 1
    if senkrecht and Mass(e.breite) <= 0 then
        local h = bezug and W.Zahl(bezug:GetHeight()) or nil
        if type(h) ~= "number" or h <= 0 then h = MASS_RUECKFALL end
        laenge = h
        einzeln = math.max(1, (laenge - abstand * (n - 1)) / n)
    end

    -- Ein Punkt in Bildschirmachsen, erst geteilt, dann das eigene Maß.
    local pb, ph = einzeln, dicke
    if senkrecht then pb, ph = dicke, einzeln end
    local eb, eh = Mass(e.punktBreite), Mass(e.punktHoehe)
    local eigen = eb > 0 or eh > 0
    if eb > 0 then pb = eb end
    if eh > 0 then ph = eh end
    if rund then
        local d = math.min(pb, ph)
        pb, ph = d, d
    end

    local fuellt = "HORIZONTAL"
    if ph > pb or (ph == pb and senkrecht) then fuellt = "VERTICAL" end

    if senkrecht then
        local hoehe = laenge
        if eigen or rund then hoehe = n * ph + (n - 1) * abstand end
        return {breite = pb, hoehe = hoehe, pb = pb, ph = ph,
                sx = 0, sy = ph + abstand, senkrecht = true,
                fuellt = fuellt}
    end
    local breite = laenge
    if eigen or rund then breite = n * pb + (n - 1) * abstand end
    return {breite = breite, hoehe = ph, pb = pb, ph = ph,
            sx = pb + abstand, sy = 0, senkrecht = false, fuellt = fuellt}
end

-- Die Farbe des Ressourcenabbilds. ABSICHTLICH NICHT eintrag.farbe:
-- im Spiel färbt der RESSOURCENTYP (PowerBarColor), und es gibt
-- darum gar kein Farbfeld für diese Arten. Genommen ist Blizzards
-- Manablau -- die Ressource, die die meisten Heiler tragen --, damit
-- das Abbild aussieht wie das, was im Spiel an der Stelle steht.
-- EIN GRUNDTON, DEN NIEMAND SIEHT -- die Begruendung ganz steht bei
-- LEBEN_GRUEN weiter unten. Bis 0.63.0 war dies die Farbe JEDES
-- Ressourcenbalkens in der Vorschau: ein Wut-Balken stand im
-- Designer blau, weil die Kraftart hier nicht ankam.
local RESSOURCEN_BLAU = {0.0, 0.0, 1.0, 1}

-- Das Abbild eines Ressourcenbalkens stellen. Dieselben zwei Regeln
-- wie beim Faehigkeitenbalken (Breite 0 = Knopfbreite, Höhe 0 =
-- BALKEN_HOEHE), weil es dieselbe Rechnung ist -- I.BalkenMasse.
local function RessourcenStellen(teil, eintrag, bezug)
    local region = teil.region
    local b, h = I.BalkenMasse(eintrag, bezug)
    P.Groesse(region, b, h)

    if teil.grund then
        teil.grund:ClearAllPoints()
        teil.grund:SetAllPoints(region)
        teil.grund:SetColorTexture(0, 0, 0, 0.6)
    end

    if teil.fuellung then
        teil.fuellung:ClearAllPoints()
        P.Punkt(teil.fuellung, "TOPLEFT", region, "TOPLEFT", 0, 0)
        P.Groesse(teil.fuellung, math.max(1, b * VORSCHAU_ANTEIL), h)
        teil.fuellung:SetColorTexture(RESSOURCEN_BLAU[1], RESSOURCEN_BLAU[2],
            RESSOURCEN_BLAU[3], RESSOURCEN_BLAU[4])
        teil.fuellung:Show()
    end
end

-- Das Abbild der Punkteleiste stellen. Die Kästchen sind TEILGEFÜLLT
-- und nicht grau wie beim Aurenabbild: ein Punkt ist im Spiel ein
-- kleiner Balken, und wer fünf graue Quadrate sähe, hälte sie für
-- Aurensymbole.
local function PunkteStellen(teil, eintrag, bezug)
    local region = teil.region
    local lage = I.PunkteLage(eintrag, bezug, VORSCHAU_PUNKTE)
    P.Groesse(region, lage.breite, lage.hoehe)

    local rund = eintrag and eintrag.punkteRund == true
    local vorrat = teil.kaestchen
    if type(vorrat) ~= "table" then vorrat = {} teil.kaestchen = vorrat end
    for i = 1, VORSCHAU_PUNKTE do
        local k = vorrat[i]
        if not k then
            k = region:CreateTexture(nil, "ARTWORK")
            vorrat[i] = k
        end
        k:SetColorTexture(RESSOURCEN_BLAU[1], RESSOURCEN_BLAU[2],
            RESSOURCEN_BLAU[3], RESSOURCEN_BLAU[4])
        -- DIESELBE RECHNUNG WIE IM MODUL (I.PunkteLage), ab BOTTOMLEFT
        -- wie dort: der erste Punkt eines Stapels steht unten. Die
        -- Maske ist Blizzards Kreis (A.Teilmaske "rund").
        k:ClearAllPoints()
        P.Punkt(k, "BOTTOMLEFT", region, "BOTTOMLEFT",
            (i - 1) * lage.sx, (i - 1) * lage.sy)
        P.Groesse(k, lage.pb, lage.ph)
        local Au = S.kern.aussehen
        if rund then
            local m = Au and Au.Teilmaske and Au.Teilmaske(k, "rund", 0)
            if m then m:An() end
        elseif k._sanaTeilmaske then
            k._sanaTeilmaske:Ab()
        end
        k:Show()
    end
    for i = VORSCHAU_PUNKTE + 1, #vorrat do vorrat[i]:Hide() end
end

-- DIE MASSE EINES LEBENSBALKENS (0.54.0).
--
-- HIER HEISST 0 BEI BEIDEN ACHSEN "das Maß des Knopfes" -- anders als
-- beim Faehigkeitenbalken, wo Höhe 0 die Vorgabehoehe 14 gibt.
--
-- Der Grund ist der Gegenstand: ein Lebensbalken IST die Fläche des
-- Knopfes. Bis 0.53.0 stand im Code schlicht
-- SetAllPoints(knopf.flaeche), und der Katalogeintrag mit 0/0 soll
-- genau das wieder ergeben -- wer ihn anlegt, bekommt den Balken, den
-- er vorher hatte. Ein Balken mit Vorgabehoehe 14 auf einem 20 hohen
-- Knopf wäre eine stille Änderung an etwas, das niemand bestellt
-- hat.
--
-- DIESELBE REGEL TRAEGT SCHON DIE ART "rahmen" (I.Stellen: "Breite UND
-- Höhe 0 heißt bei einem Rahmen: den ganzen Knopf umranden"). Es ist
-- also keine dritte Lesart, sondern die zweite von zweien -- und
-- welche gilt, sagt die Art.
--
-- OEFFENTLICH, weil Module/Lebensbalken.lua denselben Balken bemisst.
-- Zwei Rechnungen liessen den Griff des Designers neben dem liegen,
-- was im Spiel steht.
function I.FlaechenMasse(eintrag, bezug)
    local breite = Mass(eintrag and eintrag.breite)
    local hoehe = Mass(eintrag and eintrag.hoehe)
    local b, h = breite, hoehe
    if b <= 0 then
        b = bezug and W.Zahl(bezug:GetWidth()) or nil
        if type(b) ~= "number" or b <= 0 then b = MASS_RUECKFALL end
    end
    if h <= 0 then
        h = bezug and W.Zahl(bezug:GetHeight()) or nil
        if type(h) ~= "number" or h <= 0 then h = MASS_RUECKFALL end
    end
    return b, h
end

-- Die Farbe des Lebensbalkenabbilds. ABSICHTLICH NICHT eintrag.farbe:
-- die gilt im Spiel nur, wenn WEDER Klassenfarbe NOCH Verlauf an sind,
-- und ein Abbild, das die eine von drei Lagen zeigt, sähe im Designer
-- anders aus als auf dem Knopf. Genommen ist Sanas eigene Vorgabe für
-- "eigene Farbe" -- das Grün, mit dem der Balken ausgeliefert wird.
-- SEIT 0.64.0 SIEHT DIESE FARBE NIEMAND. I.Vorschau ruft I.Stellen
-- und gleich darauf I.Fuellen, und dort faerbt jetzt das jeweilige
-- Modul die Fuellung aus seinen Einstellungen. Zwei Gegenproben, die
-- diese Zahlen auf Schwarz setzten, liefen darum STUMM.
--
-- SIE BLEIBT TROTZDEM STEHEN, und das ist kein Nachsehen: I.Loesen
-- setzt die SCHEITELfarbe zurueck (SetVertexColor), nicht die
-- Grundfarbe (SetColorTexture) -- ein Teil aus dem Vorrat bringt also
-- die Farbe seines Vorgaengers mit. Ohne einen Grundwert hier traege
-- ein Lebensbalken kurz das Blau des Ressourcenbalkens, der das Teil
-- vorher hatte.
--
-- WAS DIE ZAHLEN NICHT SIND: eine Vorgabefarbe. Bis 0.63.0 stand
-- hier Zeichen fuer Zeichen das R_EIGEN aus Module/Lebensbalken --
-- zwei Wahrheiten ueber eine Vorgabe (Regel 11), und weil die Farbe
-- fest war, kam keine Einstellung in der Vorschau an. Die Vorgabe
-- gehoert dem Modul; das hier ist nur ein Grundton, den niemand
-- sieht, und er darf vom R_EIGEN des Moduls abweichen.
local LEBEN_GRUEN = {0.2, 0.7, 0.3, 1}

-- Das Abbild eines Lebensbalkens stellen.
local function LebensbalkenStellen(teil, eintrag, bezug)
    local region = teil.region
    local b, h = I.FlaechenMasse(eintrag, bezug)
    P.Groesse(region, b, h)

    if teil.grund then
        teil.grund:ClearAllPoints()
        teil.grund:SetAllPoints(region)
        teil.grund:SetColorTexture(0, 0, 0, 0.6)
    end

    if teil.fuellung then
        teil.fuellung:ClearAllPoints()
        P.Punkt(teil.fuellung, "TOPLEFT", region, "TOPLEFT", 0, 0)
        P.Groesse(teil.fuellung, math.max(1, b * VORSCHAU_ANTEIL), h)
        teil.fuellung:SetColorTexture(LEBEN_GRUEN[1], LEBEN_GRUEN[2],
            LEBEN_GRUEN[3], LEBEN_GRUEN[4])
        teil.fuellung:Show()
    end
end

-- WIEVIEL PLATZ EIN TEXT BIS ZUM KNOPFRAND HAT (0.72.0).
--
-- Der FontString kuerzt selbst, sobald er eine Breite hat und nicht
-- umbricht -- I.Stellen setzt SetWordWrap(false) ohnehin schon, und
-- Blizzard macht es am eigenen Einheitenrahmen genauso
-- (CompactUnitFrame.xml:31 wordwrap="false", dazu zwei Anker LEFT und
-- RIGHT in CompactUnitFrame.lua:2007-2008, was dasselbe bewirkt wie
-- eine Breite). Dass daraus ein "..." wird und kein harter Schnitt,
-- belegt Blizzards eigenes IsTruncated() an denselben FontStrings.
--
-- ZWEI ANKER GEHEN IN SANA NICHT: der Designer rechnet mit genau
-- einem Ankerpunkt, und ein zweiter Anker schluege jedes P.Punkt
-- danach aus (dieselbe Ueberlegung wie beim Kasten in 0.28.0). Also
-- eine gerechnete Breite.
--
-- UND HIER WIRD KEIN NAME ANGESEHEN. Die Rechnung kennt nur die
-- Knopfbreite und den Versatz; der Text selbst bleibt unberuehrt --
-- ein string.sub auf einem geheimen Namen waere genau der Griff, den
-- Kern/Werte ueberall verhindert.
local function TextPlatz(anker, bezug, x)
    if type(bezug) ~= "table" then return nil end
    local w = W.Zahl(W.Ruf(bezug.GetWidth, bezug))
    if not w or w <= 0 then return nil end
    x = W.Zahl(x) or 0

    -- Haengt der Text links, frisst der Versatz nach rechts vom Platz;
    -- haengt er rechts, frisst der (negative) Versatz nach links. In
    -- der Mitte frisst er auf BEIDEN Seiten, sonst stuende der Text
    -- mittig und waere trotzdem auf einer Seite zu lang.
    local platz
    if anker == "TOPLEFT" or anker == "LEFT" or anker == "BOTTOMLEFT" then
        platz = w - x
    elseif anker == "TOPRIGHT" or anker == "RIGHT"
        or anker == "BOTTOMRIGHT" then
        platz = w + x
    else
        platz = w - 2 * (x < 0 and -x or x)
    end

    -- EIN MINDESTMASS, sonst verschwindet der Text ganz: ein
    -- FontString mit Breite 1 zeigt nicht einmal das "...". Wer den
    -- Text so weit hinausschiebt, soll ihn noch anfassen koennen.
    if platz < MIN_TEXTPLATZ then platz = MIN_TEXTPLATZ end
    return platz
end

function I.Stellen(teil, eintrag, bezug)
    if type(teil) ~= "table" or not teil.region then return end
    if type(eintrag) ~= "table" then return end
    local region = teil.region
    local art = teil.art
    local anker = Anker(eintrag.anker)
    local breite = Mass(eintrag.breite)
    local hoehe = Mass(eintrag.hoehe)
    local f = Farbe(eintrag.farbe)

    -- DER KNOPF AM TEIL, seit 0.71.0.
    --
    -- Gebraucht von Quellen, die nicht am CHARAKTER haengen, sondern
    -- am Knopf selbst -- die erste ist "mouseover" in
    -- Module/Hervorheben.lua: ob die Maus auf DIESEM Knopf steht, sagt
    -- kein Einheiten-Token.
    --
    -- HIER UND NICHT IN I.Fuellen: Stellen bekommt den Knopf als
    -- bezug, Fuellen nicht -- und Stellen laeuft bei jedem Auffrischen
    -- davor (Module/Indikatoren.lua:146 und :295). Fuellen um einen
    -- fuenften Parameter zu erweitern hiesse, jede angemeldete Quelle
    -- anzufassen.
    --
    -- NUR WENN DER BEZUG EIN KNOPF IST: in der Designer-Vorschau ist
    -- es der Vorschaurahmen, und der hat keinen zustand. Die Weiche
    -- fragt nach dem Feld, nicht nach dem Typ -- ein Rahmen mit
    -- zustand IST hier ein Knopf.
    if type(bezug) == "table" and type(bezug.zustand) == "table" then
        teil.knopf = bezug
    end

    -- Immer am Bezugsrahmen, nie an einem anderen Indikator: ein
    -- Textindikator kann geheime Anker bekommen, und die wandern die
    -- Ankerkette abwärts weiter.
    bezug = bezug or region:GetParent()
    region:ClearAllPoints()
    P.Punkt(region, anker, bezug, anker, Versatz(eintrag.x), Versatz(eintrag.y))

    if art == "text" then
        -- Breite 0 heißt: nicht bemassen, der FontString misst sich
        -- selbst. Das ist der Normalfall.
        --
        -- MIT "einkuerzen" HEISST 0 STATTDESSEN "bis zum Knopfrand"
        -- (0.72.0). Gerechnet, nicht geraten: der Platz haengt davon
        -- ab, an welcher Seite der Text haengt und wie weit er von
        -- dort weggerueckt ist.
        --
        -- EINE EINGESTELLTE BREITE GEWINNT. Wer eine Zahl eintraegt,
        -- meint sie auch -- der Haken ist fuer den Fall, dass man
        -- KEINE Zahl pflegen will.
        local platz = (breite <= 0 and eintrag.einkuerzen == true)
            and TextPlatz(anker, bezug, Versatz(eintrag.x)) or nil
        if breite > 0 then P.Breite(region, breite)
        elseif platz then P.Breite(region, platz)
        else
            -- ZURUECKNEHMEN, wenn der Haken wieder ausgeht: ein
            -- FontString behaelt seine Breite, und ein Teil aus dem
            -- Vorrat brachte sonst die des vorigen Eintrags mit.
            W.Gelingt(region.SetWidth, region, 0)
        end
        if hoehe > 0 then P.Hoehe(region, hoehe)
        else
            -- ZURUECKNEHMEN wie die Breite darüber (0.168.8, Revision
            -- Fund 3.10): ein Teil aus dem Vorrat behielt sonst die
            -- Höhe des vorigen Eintrags, und "automatisch" galt nicht.
            W.Gelingt(region.SetHeight, region, 0)
        end

        -- Erst nachsehen, ob es das Schriftobjekt auf diesem Client
        -- überhaupt gibt, dann setzen. SetFontObject mit einem
        -- unbekannten Namen lässt den FontString ohne Schrift zurück,
        -- und der zeigt dann gar nichts -- ein Fehler, der nach
        -- "Indikator kaputt" aussieht und keiner ist.
        local schrift = eintrag.schrift
        local gesetzt = false
        if type(schrift) == "string" and _G[schrift] then
            gesetzt = W.Gelingt(region.SetFontObject, region, schrift)
        end
        if not gesetzt then
            W.Gelingt(region.SetFontObject, region, SCHRIFT_RUECKFALL)
        end

        -- Die Größe, NACH dem Schriftobjekt: das Objekt bringt seine
        -- eigene mit, und was danach kommt, gilt.
        --
        -- Gesetzt wird AUCH bei 0, und zwar die gemessene Grundgröße
        -- des Objekts. Zwei Gründe: ein FontString aus dem Vorrat
        -- könnte die eigene Höhe des vorigen Eintrags tragen, und ein
        -- Nutzer, der die Größe wieder auf 0 stellt, will sofort die
        -- Schriftgröße sehen und nicht erst nach dem Neuladen.
        local objekt = gesetzt and schrift or SCHRIFT_RUECKFALL
        local groesse = Mass(eintrag.schriftGroesse)
        if groesse <= 0 then groesse = GrundGroesse(objekt) or 0 end
        if groesse > 0 then
            -- W.Gelingt und nicht W.Ruf: SetFontHeight gibt laut Doku
            -- nichts zurück, "nichts geliefert" wäre von "geworfen"
            -- nicht zu unterscheiden.
            W.Gelingt(region.SetFontHeight, region, groesse)
        end

        W.Gelingt(region.SetJustifyH, region, Ausrichtung(eintrag.ausrichtung))
        region:SetWordWrap(false)
        region:SetTextColor(f[1], f[2], f[3], f[4])

    elseif art == "symbol" then
        P.Groesse(region, breite > 0 and breite or MASS_RUECKFALL,
            hoehe > 0 and hoehe or MASS_RUECKFALL)

        -- Rückfall auf eine einfarbige Fläche, damit im Designer zu
        -- sehen ist, DASS hier etwas liegt. Erkannt wird damit nur ein
        -- fehlender oder abgewiesener Pfad -- einen Pfad, den der Client
        -- annimmt und dann nicht findet, sieht Lua nicht.
        -- DER GANZE AUSSCHNITT (0.168.8, Revision Fund 3.9): ein Teil
        -- aus dem Vorrat trug sonst noch das Sechzehntel einer
        -- Zielmarkierung oder die Koordinaten eines Atlas -- das
        -- eigene Bild erschien als Ausschnitt. Wer einen Ausschnitt
        -- braucht (Marker, Portrait), setzt ihn beim Füllen neu.
        W.Gelingt(region.SetTexCoord, region, 0, 1, 0, 1)
        local pfad = eintrag.wert
        local gesetzt = false
        if type(pfad) == "string" and pfad ~= "" then
            gesetzt = W.Gelingt(region.SetTexture, region, pfad)
        end
        if gesetzt then
            region:SetVertexColor(f[1], f[2], f[3], f[4])
        else
            region:SetColorTexture(f[1], f[2], f[3], f[4])
        end

    elseif art == "kasten" then
        -- 0 HEISST: DAS MASS DES KNOPFES, und zwar JE ACHSE (0.28.0).
        -- Damit ist eine Kopfleiste zu bauen: Breite 0, Höhe 14,
        -- Anker TOP -- ein Streifen, der der Knopfbreite FOLGT.
        --
        -- Vorher gab 0 das Rueckfallmass 12. Genau diese Falle stand
        -- bei "rahmen" schon einmal da und ist dort mit demselben Satz
        -- behoben: "aus 0/0 wurde ein 12x12-Kästchen oben links, was
        -- nach einem kaputten Indikator aussieht und keiner war".
        --
        -- JE ACHSE und nicht beide zugleich wie bei "rahmen": ein
        -- Rahmen, der nur in einer Achse dem Knopf folgt, ist kein
        -- sinnvoller Zustand -- ein Streifen in voller Breite mit
        -- eigener Höhe ist der häufigste Fall, den es gibt.
        --
        -- KEIN zweiter Anker für die Breite: dann könnte der Nutzer
        -- den Kasten nicht mehr mit der Maus setzen (der Designer
        -- rechnet mit genau einem Ankerpunkt), und ein Anker links und
        -- rechts zugleich schlägt jedes P.Punkt danach aus. Gesetzt
        -- wird darum die BREITE -- und Rahmen/Knopf gibt bei jeder
        -- Groessenaenderung R.AlleAuffrischen("groesse"), was
        -- Module/Indikatoren zum Neustellen bringt.
        local kb = breite > 0 and breite or (bezug and W.Zahl(bezug:GetWidth()))
        local kh = hoehe > 0 and hoehe or (bezug and W.Zahl(bezug:GetHeight()))
        P.Groesse(region,
            (type(kb) == "number" and kb > 0) and kb or MASS_RUECKFALL,
            (type(kh) == "number" and kh > 0) and kh or MASS_RUECKFALL)
        -- DIE FORM ZUERST: sie entscheidet, wer die Farbe traegt.
        local form = KastenForm(teil, eintrag)
        if form then
            W.Gelingt(form.Radius, form, W.Zahl(eintrag.kastenRadius) or 0)
            W.Gelingt(form.Hintergrund, form, f[1], f[2], f[3], f[4])
            -- MIT EINEM BAND KEINE LINIE DARUNTER (0.124.1): Dicke und
            -- Farbe der Linie stehen im Designer dann nicht mehr da,
            -- also dürfen sie auch nicht mehr wirken.
            local band = type(eintrag.randZier) == "string" and eintrag.randZier ~= ""
            if eintrag.randAn == true and not band then
                local rf = Farbe(eintrag.randFarbe)
                W.Gelingt(form.Dicke, form, W.Zahl(eintrag.randDicke) or 1)
                W.Gelingt(form.Rand, form, rf[1], rf[2], rf[3], rf[4])
            else
                W.Gelingt(form.Rand, form, false)
            end
        elseif teil.flaeche then
            teil.flaeche:SetColorTexture(f[1], f[2], f[3], f[4])
        end
        KastenSchatten(teil, eintrag)
        -- Das feine Band über dem Rand der Fläche, wenn eines gewählt ist.
        Akzent(region, eintrag, true)
        -- DIE EIGENE MASKE NUR OHNE FORM: der Rundrahmen rundet sich
        -- selbst, eine Maske darueber schnitte ein zweites Mal.
        if not form then KastenMaske(teil, breite, hoehe) end

    elseif art == "rahmen" then
        -- Breite UND Höhe 0 heißt bei einem Rahmen: den ganzen Knopf
        -- umranden. Das ist der häufigste Fall (Aggro, Ziel,
        -- Hervorhebung) und war vorher nicht zu haben -- aus 0/0 wurde
        -- ein 12x12-Kästchen oben links, was nach einem kaputten
        -- Indikator aussieht und keiner war.
        if breite <= 0 and hoehe <= 0 then
            region:ClearAllPoints()
            region:SetAllPoints(bezug)
        else
            P.Groesse(region, breite > 0 and breite or MASS_RUECKFALL,
                hoehe > 0 and hoehe or MASS_RUECKFALL)
        end
        KantenStellen(teil, f, eintrag.randDicke)
        -- Die "Farbe" TOENT den Zierrahmen: Weiss lässt das Material,
        -- wie es gerendert ist.
        if ZierStellen(teil, eintrag) then
            teil.zier:SetVertexColor(f[1], f[2], f[3], f[4])
        end

    elseif art == "auren" then
        AurenStellen(teil, eintrag)

    elseif art == "faehigkeiten" then
        FaehigkeitenStellen(teil, eintrag, bezug)
        Akzent(teil.region, eintrag)

    elseif art == "ressourcen" then
        RessourcenStellen(teil, eintrag, bezug)
        Akzent(teil.region, eintrag)

    elseif art == "punkte" then
        PunkteStellen(teil, eintrag, bezug)
        Akzent(teil.region, eintrag)

    elseif art == "lebensbalken" then
        LebensbalkenStellen(teil, eintrag, bezug)
        Akzent(teil.region, eintrag)
    end
end

-------------------------------------------------
-- I.Fuellen
--
-- Der Inhalt. Hier liegen die Geheimwerte, und hier wird keiner
-- angesehen: kein Vergleich, kein "or", kein Rechnen. SetText und
-- SetFormattedText nehmen sie an, string.format auch -- das Ergebnis
-- ist dann selbst ein geheimer String und geht genauso durch.
--
-- Ohne charakter (Designer) kommen ausschliesslich die festen
-- Beispielwerte. Das ist keine Bequemlichkeit: ein SetText mit einem
-- geheimen Wert auf einer Vorschau macht deren Anker geheim, und danach
-- kann der Designer keine Position mehr auslesen.
-------------------------------------------------
local function Faerben(teil, r, g, b, a)
    local art = teil.art
    local region = teil.region
    if art == "text" then
        region:SetTextColor(r, g, b, a)
    elseif art == "symbol" then
        region:SetVertexColor(r, g, b, a)
    elseif art == "kasten" then
        -- DIE FORM ZUERST, wie in I.Stellen: traegt sie die Flaeche,
        -- ist die einfache Textur unsichtbar gestellt und ein
        -- SetColorTexture darauf bliebe folgenlos.
        if teil.form then
            W.Gelingt(teil.form.Hintergrund, teil.form, r, g, b, a)
        elseif teil.flaeche then
            teil.flaeche:SetColorTexture(r, g, b, a)
        end
    elseif art == "rahmen" then
        local k = teil.kanten
        if teil.zierAn and teil.zier then
            teil.zier:SetVertexColor(r, g, b, a)
        elseif k then
            for i = 1, 4 do k[i]:SetColorTexture(r, g, b, a) end
        end
    end
end
I.Faerben = Faerben

-- rahmen (vierter Wert) ist der SCHLUESSEL eines der sechs Rahmen, kein
-- Rahmenobjekt. Eine angemeldete Quelle bekommt ihn weitergereicht:
-- Module/Aggro.lua liest seine Farbe und seine Schwelle seit 0.7.1 je
-- Rahmen, und dieses Modul hängt an keinem Knopf -- ohne diesen Wert
-- käme es gar nicht an seine Einstellung. Weitergereicht wird der
-- Schlüssel und nicht der Knopf: die Vorschau des Designers hat keinen
-- Knopf, aber einen Rahmen.
function I.Fuellen(teil, eintrag, charakter, rahmen)
    if type(teil) ~= "table" or not teil.region then return end
    if type(eintrag) ~= "table" then return end
    teil.quelle = Quelle(eintrag.quelle)
    local quelle = Quelle(eintrag.quelle)
    local f = Farbe(eintrag.farbe)

    -- Eine angemeldete Quelle macht alles selbst -- auch die Vorschau
    -- (charakter == nil). Die Weiche steht VOR allem anderen: sonst
    -- käme ein Rahmen- oder Kastenindikator nie an ihr vorbei, weil
    -- für die weiter unten abgebrochen wird.
    local eigen = quellen[quelle]
    if eigen then
        W.Gelingt(eigen.fuellen, teil, eintrag, charakter, rahmen)
        return
    end

    -- Klassenfarbe als EIGENES Feld, unabhängig von der Quelle. Erst
    -- damit kann ein Textindikator den Namen der Charakter zeigen UND
    -- klassenfarben sein -- genau das, was ein Heiler will. Die Quelle
    -- "klasse" bleibt daneben bestehen.
    --
    -- UND DIE REAKTIONSFARBE IN DERSELBEN WEICHE, seit 0.46.0, in
    -- Blizzards Reihenfolge: die Klasse zuerst, die Gesinnung nur,
    -- wenn die Klasse nichts hergab -- bei einem NPC also immer.
    -- Genau so steht es in CompactUnitFrame_UpdateName, wo
    -- colorNameWithClassColor der erste und colorNameBySelection der
    -- zweite Zweig ist.
    --
    -- EINE Weiche und nicht zwei Blöcke: zwei hätten die Gesinnung
    -- über die Klassenfarbe geschrieben, weil der zweite gewinnt --
    -- ein Heiler hätte seine Gruppe in Blau gesehen, sobald beide
    -- Haken sitzen.
    if eintrag.klassenfarbe or eintrag.reaktionsfarbe then
        -- SEIT 0.55.0 UEBER I.BalkenFarbe. Die Weiche stand hier und
        -- halb noch einmal in Module/Lebensbalken; jetzt gibt es sie
        -- einmal, und die drei Balkenarten rufen dieselbe.
        local r, g, b = I.BalkenFarbe(eintrag, charakter)
        if r then
            Faerben(teil, r, g, b, f[4])
        else
            Faerben(teil, f[1], f[2], f[3], f[4])
        end
    end

    -- Quelle "klasse" färbt, statt zu beschriften. Ein Textindikator
    -- mit dieser Quelle zeigt also seinen FESTEN Text (eintrag.wert) und
    -- bekommt die Klassenfarbe; ein Kasten oder Rahmen bekommt nur die
    -- Farbe. Ist die Klasse unlesbar -- weil die Identität der Charakter
    -- geheim ist --, bleibt es bei eintrag.farbe.
    if quelle == "klasse" then
        local r, g, b
        if charakter then r, g, b = Klassenfarbe(charakter) end
        if r then
            Faerben(teil, r, g, b, f[4])
        else
            Faerben(teil, f[1], f[2], f[3], f[4])
        end
    end

    -- DIE EIGENE SCHRIFTFARBE JE KLASSE GEHT VOR (0.168.0) und steht
    -- darum HINTER den zwei Blöcken darüber: wer zuletzt färbt,
    -- gewinnt. Und sie muss auch ZURÜCK: derselbe Knopf zeigt nach
    -- einem Gruppenwechsel einen anderen Charakter, und ohne die
    -- Haken darüber färbt sonst niemand -- der Krieger behielte das
    -- Dunkel des Priesters, der vor ihm dort stand.
    if teil.art == "text" and type(eintrag.klassenFarben) == "string"
        and eintrag.klassenFarben ~= "" then
        local r, g, b = I.EigeneKlassenfarbe(eintrag, charakter)
        if r then
            Faerben(teil, r, g, b, f[4])
        elseif not (eintrag.klassenfarbe or eintrag.reaktionsfarbe
            or quelle == "klasse") then
            Faerben(teil, f[1], f[2], f[3], f[4])
        end
    end

    -- Symbol, Kasten und Rahmen haben keinen Inhalt. Für sie ist die
    -- Quelle ausser "klasse" bedeutungslos -- ihr Aussehen steht schon
    -- in I.Stellen.
    --
    -- HIER HAENGT AUCH DIE FUENFTE ART, "auren", und sie braucht keine
    -- eigene Wache. Erstens steigt jeder richtige Aurenindikator schon
    -- oben aus -- seine Quelle ist angemeldet und macht alles selbst.
    -- Zweitens trifft ein von Hand verbogener Eintrag (art "auren",
    -- Quelle "fest") nichts: Faerben() kennt die Art nicht und tut
    -- nichts, und spätestens diese Zeile steigt aus. Eine zusätzliche
    -- Wache davor stand hier und ist wieder weg -- eine Gegenprobe
    -- darauf schlug nicht an, weil sie unerreichbar war.
    if teil.art ~= "text" then return end
    local region = teil.region

    local fest = nil
    if quelle == "fest" or quelle == "klasse" then
        fest = FesterText(eintrag)
    end

    if not charakter then
        region:SetText(fest or I.Beispiel(quelle))
        return
    end

    if fest then
        region:SetText(fest)
    elseif quelle == "fest" or quelle == "klasse" then
        region:SetText("")
    elseif quelle == "name" then
        -- UEBER W.Name, seit 0.41.0: auf Forever haben Spieler einen
        -- Vor- UND einen Nachnamen, und UnitName gibt sie als ZWEI
        -- Werte -- hier stand nur der erste, also nur der Vorname.
        -- Zusammengefuegt wird von Blizzards eigenem Namensbauer, nicht
        -- von Sana; die Begründung ganz steht in Kern/Werte.lua.
        --
        -- DIE HAUSREGEL VON VORHER GILT WEITER: W.Name reicht im
        -- Zweifel den ERSTEN WERT ROH durch -- auch einen Geheimwert.
        -- "name == nil" wäre ein Vergleich, "name or ''" ein
        -- Wahrheitstest; beides wirft auf einem Geheimwert, und SetText
        -- nimmt Geheimwert und nil gleichermassen.
        region:SetText(W.Name(charakter))
    elseif quelle == "leben" then
        -- SetFormattedText darf Geheimwerte bekommen. "%s" statt "%d",
        -- damit die Umwandlung keine Annahme über Ganzzahligkeit
        -- trifft. Was angezeigt wird, ist der rohe Wert -- einen
        -- Prozentsatz könnten wir aus einem Geheimwert nicht errechnen.
        -- Tot oder Geist: 0 (0.157.1), wie die Balken.
        if W.Tot(charakter) then
            region:SetText("0")
        else
            region:SetFormattedText("%s", UnitHealth(charakter))
        end
    elseif quelle == "kraft" then
        if W.Tot(charakter) then
            region:SetText("0")
        else
            region:SetFormattedText("%s", UnitPower(charakter))
        end
    end
end

-------------------------------------------------
-- I.Loesen
--
-- Verstecken und zurück in den Vorrat. Nicht löschen -- das kann WoW
-- nicht, und ein Wegwerfen wäre ein Leck.
--
-- Hide auf der Hülle von Kasten und Rahmen ist ein Rahmenaufruf und
-- damit im Kampf gesperrt, wenn der Knopf geschützt ist. Ein gesperrter
-- Aufruf wirft nicht, er geschieht nur nicht -- deshalb gehört auch
-- I.Loesen beim Knopf in S.kern.kampf.Aufschieben.
-------------------------------------------------
function I.Loesen(teil)
    if type(teil) ~= "table" or not teil.region then return end
    if teil.frei then return end
    local region = teil.region

    if teil.art == "text" then
        -- Leerer Text: ein wiederverwendeter FontString soll nicht den
        -- Namen der vorigen Charakter zeigen. Eine gewöhnliche
        -- Zeichenkette, kein Geheimwert.
        region:SetText("")
    end

    -- Die Scheitelfarbe zurück auf deckendes Weiß. Sie MULTIPLIZIERT
    -- die Grundfarbe; eine Quelle, die sie auf Alpha 0 gesetzt hat (so
    -- macht es Module/Aggro.lua auf dem Maschinenweg), würde das Teil
    -- sonst im Vorrat behalten und bei der nächsten Verwendung
    -- unsichtbar lassen. Das ist ein Fehler, der wie "Indikator fehlt"
    -- aussieht und sich nur im Vorrat erklären lässt.
    local b = quellen[teil.quelle or ""]
    if b and type(b.loesen) == "function" then W.Gelingt(b.loesen, teil) end
    W.Gelingt(region.SetVertexColor, region, 1, 1, 1, 1)
    if teil.flaeche then W.Gelingt(teil.flaeche.SetVertexColor, teil.flaeche, 1, 1, 1, 1) end
    if teil.kanten then
        for i = 1, 4 do
            if teil.kanten[i] then
                W.Gelingt(teil.kanten[i].SetVertexColor, teil.kanten[i], 1, 1, 1, 1)
            end
        end
    end
    teil.maschine = nil
    teil.quelle = nil

    -- Die Kästchen des Aurenabbilds. region:Hide() auf der Hülle
    -- genügt im Spiel; verstecken werden sie trotzdem, denn ein Teil
    -- aus dem Vorrat bekommt beim nächsten Mal vielleicht weniger
    -- Kästchen, und ein stehengebliebenes sahe aus wie ein Symbol zu
    -- viel.
    if teil.kaestchen then
        for i = 1, #teil.kaestchen do
            W.Gelingt(teil.kaestchen[i].Hide, teil.kaestchen[i])
        end
    end

    -- Dasselbe für das Abbild des Faehigkeitenbalkens. Seine drei
    -- Flächen hängen an der Hülle und wären beim nächsten Mieter noch
    -- da, wenn er eine andere Art ist -- ein Symbolplatz unter einem
    -- Textindikator sieht aus wie ein Fehler und ist einer.
    for _, name in ipairs({"grund", "symbol", "fuellung"}) do
        local flaeche = teil[name]
        if flaeche then
            W.Gelingt(flaeche.SetVertexColor, flaeche, 1, 1, 1, 1)
            W.Gelingt(flaeche.Hide, flaeche)
        end
    end

    region:Hide()

    teil.kennung = nil
    teil.frei = true
    VorratZurueck(teil)
end

-------------------------------------------------
-- I.Vorschau
--
-- Anlegen, Stellen, Füllen -- ohne Charakter. Der ganze Weg des
-- Designers in einem Aufruf, damit es dort keine Gelegenheit gibt,
-- versehentlich eine Charakter mitzugeben.
-------------------------------------------------
-- WELCHE EINHEIT DIE VORSCHAU ZEIGT (0.42.0).
--
-- GEMELDET WAR: "das Template vom Designer aktualisiert nicht den
-- Namen des aktuellen Charakters." Bis dahin fuellte die Vorschau mit
-- charakter == nil und bekam damit die BEISPIEL-Werte oben -- einen
-- Priester namens Nolaf Sturmklinge, der mit dem Spieler vor dem
-- Bildschirm nichts zu tun hat.
--
-- DIE ZUORDNUNG STEHT NICHT HIER. Rahmen/Charakter.RAHMEN trägt sie
-- schon (spieler -> player, ziel -> target, zielziel -> targettarget,
-- fokus -> focus, begleiter -> pet); eine zweite Liste daneben wäre
-- die uebliche Gelegenheit, sie auseinanderlaufen zu lassen. Geholt
-- wird sie erst bei Bedarf und nicht beim Laden: sonst hängt diese
-- Datei an der Ladereihenfolge.
--
-- GRUPPE UND GRUPPENZIEL haben gar keinen festen Token -- im Spiel
-- zeigen sie wechselnde Einheiten. Sie bekommen den Spieler, und
-- dasselbe gilt für jede Einheit, die es gerade nicht gibt: wer die
-- Zielvorlage ohne Ziel aufmacht, soll etwas sehen und nicht eine
-- leere Zeile.
--
-- UnitExists gibt einen einfachen Wahrheitswert und trägt keine
-- Geheimmarke -- anders als UnitName, UnitClassBase und UnitGUID.
-- W.Ruf und W.Bool stehen trotzdem davor: das kostet nichts und ist
-- im ganzen Addon die Form.
--
-- DER BEISPIELSATZ BLEIBT, auch wenn ihn jetzt nichts mehr ruft, was
-- der Nutzer sieht: I.Fuellen braucht ihn weiterhin für jeden Teil,
-- der ohne Charakter gefüllt wird.
function I.VorschauCharakter(art)
    if type(art) ~= "string" then return "player" end
    local E = S.rahmen and S.rahmen.charakter
    local token = nil
    if type(E) == "table" and type(E.RAHMEN) == "table" then
        for _, e in ipairs(E.RAHMEN) do
            if e.schluessel == art and type(e.charakter) == "string" then
                token = e.charakter
                break
            end
        end
    end
    if not token or token == "player" then return "player" end
    if not W.Bool(W.Ruf(UnitExists, token), false) then return "player" end
    return token
end

function I.Vorschau(eltern, eintrag, bezug, rahmen)
    local teil = I.Anlegen(eltern, eintrag)
    if not teil then return nil end
    I.Stellen(teil, eintrag, bezug or eltern)
    I.Fuellen(teil, eintrag, I.VorschauCharakter(rahmen), rahmen)

    -- WAS DER ECHTE CHARAKTER NICHT HERGIBT, ZEIGT DAS BEISPIEL.
    --
    -- Die neun Zustandsquellen (Offline, Tot, Bereit, Rolle, Kampf,
    -- Zielzahl, Marker ...) sind an einem lebenden Spieler, der allein
    -- herumsteht, fast alle leer -- und ein leerer FontString ist im
    -- Designer nicht anzufassen: sein Griff bekommt die Kanten der
    -- Region mit (SetAllPoints), und die sind dann null breit. Wer
    -- einen Offline-Indikator legen will, hätte ihn nach dem Ablegen
    -- nie wieder gefunden.
    --
    -- NUR FUER DIE VORSCHAU, nie für einen echten Knopf: dort ist
    -- leer die richtige Antwort.
    --
    -- W.Lesbar davor, weil GetText den Wert zurückgibt, den SetText
    -- bekommen hat -- und der kann geheim sein. Ein Vergleich darauf
    -- würde werfen; ein geheimer Wert ist ohnehin kein leerer.
    if teil.art == "text" and teil.region then
        local text = W.Ruf(teil.region.GetText, teil.region)
        -- EIN GEHEIMER TEXT BLEIBT STEHEN, und das ist die
        -- Entscheidung aus 0.42.0: die Vorschau zeigt den ECHTEN
        -- Charakter. Der Client stellt einen Geheimwert dar, Lua
        -- liest ihn nicht -- das ist kein Fehler, sondern der Zweck.
        --
        -- WAS ES KOSTET, steht seit 0.55.2 fest: ein SetText mit
        -- einem geheimen Wert macht die Ankerkette abwärts geheim,
        -- und der Designer kann die Region danach nicht mehr
        -- ausmessen. Das Ziehen auf einer solchen Vorlage fängt
        -- darum gar nicht erst an (Oberflaeche/Designer.ZugStart).
        -- Wer das ändern will, ändert die Entscheidung von 0.42.0
        -- und nicht diese Zeile.
        if W.Lesbar(text) and (text == nil or text == "") then
            teil.region:SetText(I.Beispiel(teil.quelle))
        end
    end

    return teil
end
