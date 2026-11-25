--[[
Skala: wie groß die Sana-Rahmen auf DIESEM Schirm sind.

EIN Regler für ALLE Sana-Rahmen, mit einem Vorschlag, der aus der
Bildschirmauflösung folgt.

WOHER DIE TECHNIK KOMMT
=======================
Aus dem EIGENEN Vorgänger, Libs/PixelPerfect.lua:37-59
(GetPixelPerfectScale und GetRecommendedScale). Übernommen ist die
RECHNUNG -- der Quotient 768/vRes, die drei Stufen 1 / 1,2 / 1,7 und
die Klammer 0,5 bis 2 --, nicht die Datei: hier steht sie in Sanas
Begriffen, mit Sanas Speicher, Sanas Grenzen und Sanas
Kampfaufschiebung. Im Vorbild gab es davon nichts.

Der Vorgänger setzt den Wert auf den Elternrahmen -- EINEN Elternrahmen, unter
dem alles hängt. Sana hat den nicht, und bekommt ihn auch nicht; warum,
steht unten.

DER RECHENWEG STEHT EINMAL
==========================
Hier. Der Quotient selbst steht in Kern/Pixel.Faktor -- dort wird er
fürs Bildpunktgitter ohnehin gebraucht, und zwei Stellen mit 768/vRes
wären zwei Stellen, die auseinanderlaufen können. Die Oberfläche
rechnet NICHTS: sie ruft Sk.Vorschlag und Sk.Stellen.

WARUM JEDER HALTER EINZELN UND KEIN GEMEINSAMER ELTERNRAHMEN
============================================================
Sanas sieben Rahmen hängen einzeln an UIParent: der Gruppenhalter
(Rahmen/Gruppe.Halter) und die fünf Charakterhalter
(Rahmen/Charakter.Anlegen). Der siebte, das Ziel des Mitglieds, ist
KIND seines Gruppenknopfes (Rahmen/Gruppenziel) und erbt die Skala
also ohne eigenen Aufruf.

Ein gemeinsamer Elternrahmen wäre der Weg des Vorgängers und machte die
Skalierung zu EINEM Aufruf. Er ändert aber die Elternkette ALLER
Rahmen, und an der hängt dreierlei:

  * SCHUTZ. Rahmen/Charakter.lua begründet im Kopf ausdrücklich,
    warum der Halter an UIParent hängt "und nie umgekehrt" -- ein
    SetText mit einem Geheimwert macht die Anker die Kette ABWAERTS
    geheim. Ein neuer Rahmen oberhalb wäre eine neue Stelle, von der
    aus das geschehen kann.
  * DECKKRAFT. Kern/Deckkraft ist die EINE Stelle, die Alpha besitzt.
    Alpha multipliziert sich über die Elternkette; ein Glied mehr ist
    ein Glied, das niemand besitzt.
  * GESPEICHERTE POSITIONEN. Kern/Verschieben merkt den Anker gegen
    UIParent. Unter einem gemeinsamen Elternrahmen gäbe GetPoint nach
    einem StartMoving den neuen Eltern als Bezug zurück, und die
    gespeicherte Angabe nennt nur Punkt und Versatz.

Dafür eingetauscht würden fünf Funktionsaufrufe, die genau dann
geschehen, wenn der Nutzer den Regler bewegt. Das ist kein Tausch.
Darum: SetScale je Halter, und die Liste der Halter ist die, die
Kern/Verschieben ohnehin führt (V.griffe) -- dieselbe Liste, aus der
auch die gespeicherten Versätze umgerechnet werden. Zwei Listen wären
die vertraute Falle.

EINE SKALA FUER ALLES UND NICHT JE RAHMEN
=========================================
Sana trennt sonst alles je Rahmen (Sp.BEREICHE). Hier nicht, und zwar
aus einem gemessenen Grund: wie groß EIN Rahmen ist, steht schon je
Rahmen -- in seiner Vorlage (breite/hoehe, Kern/Vorlage). Ein zweiter
Faktor daneben wäre eine zweite Quelle für dieselbe Zahl, und genau
den hat 0.9.3 weggeräumt (der Faktor "mass"; die Begründung steht in
Kern/Speicher.lua bei ["charaktere"]: "der Designer zeigte 140 und der
Rahmen wäre 109 breit").

Die Frage, die diese Skala beantwortet, ist eine andere: wie viele
Bildpunkte ist eine Rahmeneinheit auf DIESEM Schirm. Das ist eine
Eigenschaft des Schirms und nicht eines Rahmens -- der Vorschlag wird
aus der Auflösung gerechnet und wäre je Rahmen siebenmal dieselbe
Zahl.

NICHT FUER DAS EINSTELLUNGSFENSTER
==================================
Das Fenster behält Skala 1, wie im Vorgänger (dort gilt die Skala für
den Elternrahmen, nicht für das Optionsfenster). Zwei Gründe, die beide
hier und nicht dort nachzulesen sein sollen:

  * Der Regler steht IM Fenster. Ein Fenster, das sich unter dem
    Zeiger mitskaliert, zieht den Schieber weg, den man gerade hält.
  * Oberflaeche/Designer.lua skaliert seine Vorschau SELBST, damit sie
    in ihren Kasten passt (Designer.lua um 1315). Eine globale Skala
    darüber multiplizierte sich damit, und die Vorschau passte nicht
    mehr.

DIE GRENZEN
===========
0,5 bis 2, wie im Vorgänger. Beide Enden sind durchgerechnet und nicht
übernommen: bei 0,5 ist ein Gruppenknopf von 100 x 40 noch 50 x 20
groß -- darunter steht kein Name mehr drin. Bei 2 ist ein
25er-Schlachtzug mit fünf Knöpfen je Spalte schon 2 x 5 x (100 + 3) =
1030 Einheiten breit, also breiter als UIParent bei 16:9 (1366) --
mehr als 2 ist nichts, was noch auf den Schirm passt.

WAS MIT DEN GESPEICHERTEN POSITIONEN GESCHIEHT
==============================================
Das ist die heikelste Stelle. SetPoint rechnet den Versatz IN DEN
EINHEITEN DES VERANKERTEN RAHMENS -- derselbe Versatz bedeutet unter
Skala 1,7 also 1,7 mal so weit. Wer seine Rahmen gelegt hat und dann
die Skala ändert, fände sie ohne Gegenrechnung verschoben.

Darum rechnet ein Skalenwechsel BEIDES um, mit dem Faktor alt/neu:
den gespeicherten Versatz in SanaDB und den lebenden Anker des
Rahmens. Der Ankerpunkt bleibt damit genau dort, wo er war; der
Rahmen wächst um ihn herum, und das ist der Sinn der Übung.

EINE POSITIONSANGABE AUS 0.21.0 BEDEUTET UNVERAENDERT DASSELBE. Die
Vorgabe ist 1 (Kern/Speicher.lua, ["skala"]["wert"]), umgerechnet wird
nur bei einer ECHTEN Änderung, und nichts wird umgehaengt. Darum
braucht diese Runde KEINE Wanderung (Sp.Wandern) -- eine Wanderung,
die mit Faktor 1 multipliziert, wäre Arbeit, die nichts tut, und beim
zweiten Lauf nicht von einer zu unterscheiden, die etwas tun müsste.

KAMPF
=====
SetScale ist IsProtectedFunction (SimpleFrameAPIDocumentation.lua
:1470-1474, in beiden Quellbäumen zeichengleich; dazu
SecretArgumentsAddAspect = { Enum.SecretAspect.Scale } und
SecretArguments = "AllowedWhenUntainted"). Die Einschränkung hängt am
übergebenen OBJEKT (RestrictedActionsDocumentation.lua:15).

Die Halter sind ungeschützt -- auf ihnen wäre es also frei. Aufgeschoben
wird trotzdem, und das ist eine Wette mit bekanntem Preis: ob ein
Rahmen, der einen geschützten Knopf TRAEGT, für SetScale als geschützt
zählt, ist nur im Spiel zu messen (der Schutz erbt sich belegt die
Kette ABWAERTS, die Gegenrichtung ist unbelegt). Der Preis des
Aufschiebens ist, dass eine Skala, die im Kampf gestellt wird, erst
nach dem Kampf sichtbar wird; der Preis des Nichtaufschiebens wäre ein
Lua-Fehler mitten im Kampf. Je Rahmen ein eigener Schlüssel, damit
derselbe Rahmen nicht zehnmal vorgemerkt wird.

GESCHRIEBEN WIRD SOFORT. In SanaDB zu schreiben ist im Kampf nicht
verboten, und der Regler soll den Wert, den er gerade gestellt hat,
auch im Kampf wieder lesen.
]]
local _, S = ...
local Sk = {}
S.kern.skala = Sk

local P = S.kern.pixel
local W = S.kern.werte
local Sp = S.kern.speicher
local Kampf = S.kern.kampf
local V = S.kern.verschieben

-------------------------------------------------
-- Grenzen und Gitter
--
-- SCHRITT und NACHKOMMA sind EINE Zahl, nicht zwei: 1/100 und 100
-- auseinanderlaufen zu lassen hiesse, dass der Regler auf ein anderes
-- Gitter rastet als der Vorschlag -- und der Nutzer sähe einen
-- Vorschlagswert, den der Regler nicht hält.
--
-- Hundertstel und nicht Zwanzigstel: der Vorschlag ist ein
-- Bildpunktquotient (768/1080 = 0,7111), und auf einem groben Gitter
-- wäre genau die Pixelgenauigkeit weg, um die es geht. Der Vorgänger
-- rundet aus demselben Grund auf zwei Stellen.
-------------------------------------------------
local NACHKOMMA = 100
Sk.MIN = 0.5
Sk.MAX = 2
Sk.SCHRITT = 1 / NACHKOMMA

-- DIE LETZTE RETTUNG, und sie steht EINMAL da.
--
-- Was dieser Wert NICHT ist: eine zweite Vorgabe. Die Vorgabe steht
-- in Kern/Speicher.lua (["skala"]["wert"] = 1), und zwei Vorgaben für
-- dieselbe Zahl machen die Prüfung blind -- fällt die eine weg, deckt
-- die andere die Lücke zu und jeder Lauf bleibt grün (Regel 11).
-- Pruefung/skala_dry.lua misst die Vorgabe darum gegen Sp.Laden auf
-- einer LEEREN Datenbank.
--
-- Was er IST: der Wert, mit dem weitergearbeitet wird, wenn gar
-- nichts Lesbares da ist -- kein Abschnitt, ein Geheimwert, eine
-- Zeichenkette aus einer verdorbenen SanaDB. UND ES IST 1 UND NICHT
-- Sk.MIN: 1 heißt "lass es, wie es ist", 0,5 hiesse "halbiere
-- alles" -- bei einer unlesbaren Zahl ist das der falsche Weg zu
-- irren.
local RETTUNG = 1
Sk.RETTUNG = RETTUNG

-- Auf das Gitter rasten und in die Grenzen klemmen -- in dieser
-- Reihenfolge, wie im Vorgänger (Clamp(Round(x, 2), 0.5, 2)).
--
-- Geteilt und nicht multipliziert: floor(x * 100 + 0,5) * 0,01 kann
-- um ein letztes Bit neben der Zahl 0,71 landen, floor(...) / 100
-- nicht -- eine Division ist korrekt gerundet.
function Sk.Klemmen(wert)
    local w = W.Zahl(wert)
    if w == nil then return RETTUNG end
    w = math.floor(w * NACHKOMMA + 0.5) / NACHKOMMA
    if w < Sk.MIN then return Sk.MIN end
    if w > Sk.MAX then return Sk.MAX end
    return w
end

-------------------------------------------------
-- Der Vorschlag
--
-- pixel: 768/vRes -- die Skala, bei der eine Rahmeneinheit genau ein
-- Bildpunkt ist (Kern/Pixel.Faktor).
--
-- Die drei Stufen sind die des Vorgängers. Sie sind nötig, weil die reine
-- Pixelgenauigkeit auf hohen Auflösungen alles winzig macht: auf 2160
-- wäre der Faktor 0,3556, und ein Knopf von 100 Einheiten läge bei
-- 100 Bildpunkten auf einem 4K-Schirm. Der Aufschlag hält die
-- scheinbare Größe in etwa gleich.
--
-- GETEILT DURCH DIE SKALA VON UIParent, weil SetScale eine ORTLICHE
-- Skala setzt: wirksam wird eigen * eltern. Wer das weglässt, bekommt
-- bei einer von 1 abweichenden Benutzeroberflächen-Skala des Spiels
-- einen Vorschlag, der um genau diesen Faktor falsch ist.
-------------------------------------------------
local STUFEN = {
    {0.71, 1},      -- 1080 und grober: 768/1080 = 0,7111
    {0.53, 1.2},    -- 1440:            768/1440 = 0,5333
}
local STUFE_REST = 1.7   -- 2160:       768/2160 = 0,3556
Sk.STUFEN = STUFEN
Sk.STUFE_REST = STUFE_REST

function Sk.Aufschlag(pixel)
    local p = W.Zahl(pixel)
    if p == nil then return STUFE_REST end
    for _, paar in ipairs(STUFEN) do
        if p >= paar[1] then return paar[2] end
    end
    return STUFE_REST
end

-- Die Skala von UIParent -- oder 1, wenn sie nicht zu lesen ist.
function Sk.ElternSkala()
    local ziel = UIParent
    if type(ziel) ~= "table" or type(ziel.GetScale) ~= "function" then
        return 1
    end
    local s = W.Zahl(W.Ruf(ziel.GetScale, ziel))
    if s == nil or s <= 0 then return 1 end
    return s
end

-- Der gerechnete Vorschlag.
--
-- RUECKFALL OHNE GetPhysicalScreenSize: Kern/Pixel.Faktor ruft durch
-- pcall und gibt dann 1 zurück. 1 heißt "eine Einheit ist ein
-- Bildpunkt", also 1 >= 0,71, also Aufschlag 1 -- der Vorschlag ist
-- 1/ElternSkala. Bei der üblichen Eltern-Skala 1 also genau 1: "lass
-- es, wie es ist, und stell es selbst". Brauchbar und nicht falsch.
function Sk.Vorschlag()
    local pixel = P.Faktor()
    return Sk.Klemmen(pixel / Sk.ElternSkala() * Sk.Aufschlag(pixel))
end

-------------------------------------------------
-- Der gespeicherte Wert
--
-- Die VORGABE steht in Kern/Speicher.lua, nicht hier; ohne lesbaren
-- Wert gilt RETTUNG (siehe oben). Ohne diesen Rückfall gäbe Sk.Jetzt
-- nil zurück, und SetScale(nil) wirft -- scale ist Nilable = false.
-------------------------------------------------
local function Abschnitt()
    if type(Sp) ~= "table" or type(Sp.Teil) ~= "function" then return nil end
    local t = Sp.Teil("skala")
    return (type(t) == "table") and t or nil
end
Sk.Abschnitt = Abschnitt

function Sk.Jetzt()
    local t = Abschnitt()
    local w = t and W.Zahl(t["wert"])
    if w == nil then return RETTUNG end
    return Sk.Klemmen(w)
end

-------------------------------------------------
-- Anwenden
-------------------------------------------------
-- Je Rahmen EIN Schlüssel für die Kampfaufschiebung. Der Name reicht
-- (SanaGruppe, SanaCharakterSpieler ...); ein namenloser Rahmen
-- bekommt eine laufende Nummer, damit zwei namenlose sich nicht
-- gegenseitig aus der Warteschlange drängen.
-------------------------------------------------
-- DIE EIGENE SKALA JE UNITFRAME (0.125.0)
--
-- Verlangt: "ich möchte einzelne Skalierungsoptionen in den Frames,
-- aktuell gibt es ja nur eine für alle".
--
-- EIN FAKTOR JE RAHMEN, MALGENOMMEN MIT DER GEMEINSAMEN SKALA -- nicht
-- eine zweite, unabhängige Skala. So bleibt der Regler "Skala" (und
-- "Empfohlen") das, was er war: er macht alles zusammen größer oder
-- kleiner, und die Verhältnisse der Rahmen untereinander bleiben.
--
-- DER NAME ist der des Griffs (Kern/Verschieben, eintrag.name):
-- "Spieler", "Ziel", "ZielDesZiels", "Fokus", "Begleiter", "Gruppe",
-- "Tanks", "Gruppenbegleiter". Gruppe und Schlachtzug teilen einen
-- Halter und damit eine Skala; das Ziel des Mitglieds ist ein Kind
-- seines Gruppenknopfes und erbt sie.
--
-- Gespeichert wird nur, was von 1 abweicht.
-------------------------------------------------
function Sk.Eigen(name)
    if type(name) ~= "string" then return 1 end
    local t = Abschnitt()
    local je = t and t["je"]
    local w = type(je) == "table" and W.Zahl(je[name]) or nil
    if w == nil then return 1 end
    return Sk.Klemmen(w)
end

-- Der Name des Griffs, an dem dieser Rahmen hängt -- oder nil.
local function NameVon(rahmen)
    if type(V) ~= "table" or type(V.griffe) ~= "table" then return nil end
    for _, eintrag in ipairs(V.griffe) do
        if eintrag.ziel == rahmen then return eintrag.name end
    end
    return nil
end
Sk.NameVon = NameVon

-- Was am Rahmen wirklich gesetzt wird.
function Sk.Wirksam(name)
    return Sk.Jetzt() * Sk.Eigen(name)
end

-- Die Namen aller gelegten Rahmen, in der Reihenfolge ihrer Anmeldung.
function Sk.Namen()
    local liste = {}
    if type(V) ~= "table" or type(V.griffe) ~= "table" then return liste end
    for _, eintrag in ipairs(V.griffe) do
        if type(eintrag.name) == "string" then liste[#liste + 1] = eintrag.name end
    end
    return liste
end

local laufend = 0
local function Schluessel(rahmen)
    local name = W.Ruf(rahmen.GetName, rahmen)
    if type(name) == "string" and name ~= "" then return "skala:" .. name end
    if not rahmen._sanaSkalaNr then
        laufend = laufend + 1
        rahmen._sanaSkalaNr = laufend
    end
    return "skala:#" .. rahmen._sanaSkalaNr
end
Sk.Schluessel = Schluessel

-- Wie oft ein Anker nicht zu lesen war. Steht im Bericht: ein
-- Rahmen, der danach verschoben sitzt, soll nicht still verschoben
-- sitzen.
Sk.ungelesen = 0

-- Setzt die Skala auf EINEN Rahmen und legt seinen Anker neu.
--
-- faktor ist alt/neu. Mit 1 (kein Wechsel, nur ein neuer Rahmen)
-- bleibt der Versatz, wie er ist, und wird bloss neu auf das
-- Bildpunktgitter gerastet -- was nötig ist, weil der Anker beim
-- Anlegen gesetzt wird, BEVOR die Skala steht, und das Gitter von der
-- Skala abhängt (Kern/Pixel).
--
-- IM KAMPF LAUFEN DIE FAKTOREN AUF (0.168.6, Revision Fund 2.4). Die
-- vorgemerkte Arbeit trug den Faktor EINES Aufrufs, und jede weitere
-- Raste des Reglers ersetzte sie: nach 1,0 -> 1,2 -> 1,5 im Kampf
-- wurde der lebende Anker nur um die letzte Raste gerückt, der
-- gespeicherte Versatz aber um beide. Jetzt wird multipliziert, und
-- die Skala selbst wird beim Nachholen gelesen, nicht beim Vormerken.
local faktorOffen = {}
Sk.faktorOffen = faktorOffen
function Sk.Anwenden(rahmen, faktor)
    if type(rahmen) ~= "table" then return false end
    local f = W.Zahl(faktor)
    if f == nil or f <= 0 then f = 1 end
    local schluessel = Schluessel(rahmen)
    if Kampf.Frei() then
        faktorOffen[schluessel] = nil
    else
        f = (faktorOffen[schluessel] or 1) * f
        faktorOffen[schluessel] = f
    end

    return Kampf.Aufschieben(schluessel, function()
        local wert = Sk.Wirksam(NameVon(rahmen))
        f = faktorOffen[schluessel] or f
        faktorOffen[schluessel] = nil
        -- W.Gelingt und nicht W.Ruf: SetScale hat KEINEN
        -- Returns-Block (SimpleFrameAPIDocumentation.lua:1470-1480),
        -- gibt also nichts zurück -- "nichts geliefert" wäre von
        -- "geworfen" nicht zu unterscheiden.
        W.Gelingt(rahmen.SetScale, rahmen, wert)

        -- Fünf Rückgaben, darum roh durch pcall und nicht durch
        -- W.Ruf: das gibt nur vier heraus, und der fünfte ist y.
        local ok, punkt, bezug, bezugPunkt, x, y =
            pcall(rahmen.GetPoint, rahmen, 1)
        local zx, zy = W.Zahl(x), W.Zahl(y)
        if not ok or type(punkt) ~= "string" or zx == nil or zy == nil then
            Sk.ungelesen = Sk.ungelesen + 1
            return
        end
        rahmen:ClearAllPoints()
        P.Punkt(rahmen, punkt, bezug or UIParent, bezugPunkt or punkt,
            zx * f, zy * f)
    end)
end

-- Den gespeicherten Versatz EINES Rahmens umrechnen.
--
-- Beide Formen, die V.Stellen liest: {punkt, x, y} (alt) und
-- {punkt, bezugPunkt, x, y} (neu). Wer nur die neue kennt, rechnet
-- bei einer alten Datenbank am Punktnamen herum.
local function PositionUmrechnen(speicher, faktor)
    if type(speicher) ~= "table" then return false end
    local pos = speicher["position"]
    if type(pos) ~= "table" then return false end
    local ix, iy
    if #pos >= 4 then
        ix, iy = 3, 4
    elseif #pos == 3 then
        ix, iy = 2, 3
    else
        return false
    end
    if type(pos[ix]) ~= "number" or type(pos[iy]) ~= "number" then
        return false
    end
    pos[ix] = pos[ix] * faktor
    pos[iy] = pos[iy] * faktor
    return true
end
Sk.PositionUmrechnen = PositionUmrechnen

local function Griffe()
    if type(V) ~= "table" or type(V.griffe) ~= "table" then return {} end
    return V.griffe
end

-- NACH einem Skalenwechsel: die Teile AM KNOPF neu stellen.
--
-- WARUM DAS SEIN MUSS, und zwar gemessen (Pruefung/naht_dry.lua):
-- SetScale auf dem Halter ändert das Bildpunktgitter aller Kinder
-- (Kern/Pixel rechnet mit Faktor()/Skala), aber niemand stellt sie
-- deswegen neu. Ein Symbol von 26 Einheiten ist unter Skala 1 genau
-- 49 Bildpunkte breit und BLEIBT 26,133 Einheiten -- unter 0,71 sind
-- das 34,80 Bildpunkte statt 35,00. Eine Fuenftelpixelkante an jedem
-- Indikator, an jedem Balken, an jedem Text, bis irgendwann
-- zufällig etwas anderes die Geometrie anfasst. Mit dem Auffrischen
-- steht das Teil auf 26,291 und damit wieder genau auf 35,00.
--
-- "groesse" UND NICHT "indikatoren": das ist genau die Frage, die
-- Sana für diesen Fall schon hat -- Module/Indikatoren.Auffrischen
-- sagt dazu "der Knopf ist jetzt anders groß, die Anker sitzen also
-- woanders", STELLT neu statt neu zu BAUEN, und jedes Modul
-- behandelt sie. Am Ergebnis ist der Unterschied nicht zu sehen (ein
-- Neubau füllt sofort wieder), am Aufwand sehr wohl: ein Neubau
-- reisst jedes Teil jedes Knopfes ab und legt es wieder an, und das
-- bei JEDER Raste des Reglers. naht_dry misst darum die IDENTITAET
-- der Teile (Gegenprobe N03).
--
-- DER PREIS, und er ist kein Versehen: der Regler schreibt auf jede
-- Raste, also wird auf jede Raste gestellt. Blizzards eigener Regler
-- für die Oberflaechenskala tut dasselbe --
-- der hört dort nur auf OnValueChanged, und Blizzard skaliert
-- daraufhin die GANZE Oberfläche neu. (BERICHTIGT 0.168.19: bis dahin
-- stand hier, MinimalSliderWithSteppers kenne keinen Abschluss. Er
-- kennt ihn -- OnInteractStart und OnInteractEnd,
-- Blizzard_SharedXML/Shared/Slider/MinimalSlider.lua:35-41 und
-- :144-158. Sanas eigene Seite benutzt ihren eigenen Regler, der
-- keinen hat; der Dialog des Bearbeitungsmodus zieht die Teile
-- verzögert nach, Oberflaeche/Bearbeitungsmodus.lua, TeileBald.) Ein eigener
-- Entprell-Zeitgeber wäre eine zweite Aufschiebemechanik neben
-- Kern/Kampf; C_Timer kommt im ganzen Addon nicht vor, und so soll
-- es bleiben.
--
-- BEI JEDEM RUF NACHGESEHEN und nicht beim Laden: Rahmen/Knopf.lua
-- lädt NACH dieser Datei (Platz 13 gegen 11).
--
-- EIN EIGENER SCHLUESSEL, und er wird ZULETZT vorgemerkt: im Kampf
-- liegen dann sechs SetScale davor, und Kern/Kampf holt seit 0.22.0
-- in der Folge nach, in der vorgemerkt wurde. Vorher (pairs) wäre
-- jede zweite Reihenfolge die falsche gewesen -- gemessen, nicht
-- vermutet: mit verkehrter Folge steht das Teil nach dem Kampf auf
-- dem alten Gitter (N05).
local SCHLUESSEL_STELLEN = "skala:stellen"

local function TeileStellen()
    local K = S.rahmen and S.rahmen.knopf
    if type(K) ~= "table" or type(K.AlleAuffrischen) ~= "function" then
        return false
    end
    return Kampf.Aufschieben(SCHLUESSEL_STELLEN, function()
        K.AlleAuffrischen("groesse")
    end)
end
Sk.SCHLUESSEL_STELLEN = SCHLUESSEL_STELLEN
Sk.TeileStellen = TeileStellen

-- Alle angemeldeten Rahmen auf den gespeicherten Wert bringen, ohne
-- Umrechnung. Für /sana skala neu und nach einem Zurücksetzen.
function Sk.Alle()
    local n = 0
    for _, eintrag in ipairs(Griffe()) do
        if type(eintrag.ziel) == "table" then
            Sk.Anwenden(eintrag.ziel, 1)
            n = n + 1
        end
    end
    TeileStellen()
    return n
end

-- Die Skala stellen. Gibt den wirklich gespeicherten Wert zurück --
-- also den geklemmten, nicht den gewünschten.
function Sk.Stellen(wert)
    local alt = Sk.Jetzt()
    local neu = Sk.Klemmen(wert)

    local t = Abschnitt()
    if type(t) == "table" then t["wert"] = neu end

    -- Der Faktor ist alt/neu: ein Versatz, der unter alt so viele
    -- Bildpunkte bedeutete, bedeutet unter neu dieselben Bildpunkte
    -- erst, wenn er mit alt/neu multipliziert wird.
    local faktor = 1
    if neu ~= alt and alt > 0 and neu > 0 then faktor = alt / neu end

    if faktor ~= 1 then
        for _, eintrag in ipairs(Griffe()) do
            PositionUmrechnen(eintrag.speicher, faktor)
        end
    end
    for _, eintrag in ipairs(Griffe()) do
        if type(eintrag.ziel) == "table" then
            Sk.Anwenden(eintrag.ziel, faktor)
        end
    end
    TeileStellen()
    return neu
end

-- Die eigene Skala EINES Rahmens stellen. Wie Sk.Stellen, nur für
-- einen: der gespeicherte Versatz und der gesetzte werden mit alt/neu
-- umgerechnet, damit der Rahmen auf dem Schirm bleibt, wo er liegt.
--
-- ohneTeile (0.168.16): die Teile der Knöpfe NICHT nachziehen. Das
-- Nachziehen frischt JEDEN Knopf JEDES Unitframes auf ("groesse" --
-- Ränder, Aurenbehälter, Schriften), und ein Regler, der gezogen wird,
-- ruft hier Dutzende Male je Sekunde. Wer so ruft, zieht selbst nach,
-- wenn der Regler steht (Sk.TeileStellen).
function Sk.EigenStellen(name, wert, ohneTeile)
    if type(name) ~= "string" then return nil end
    local alt = Sk.Eigen(name)
    local neu = Sk.Klemmen(wert)

    local t = Abschnitt()
    if type(t) == "table" then
        if type(t["je"]) ~= "table" then t["je"] = {} end
        t["je"][name] = (neu ~= 1) and neu or nil
    end

    local faktor = 1
    if neu ~= alt and alt > 0 and neu > 0 then faktor = alt / neu end

    for _, eintrag in ipairs(Griffe()) do
        if eintrag.name == name then
            if faktor ~= 1 then PositionUmrechnen(eintrag.speicher, faktor) end
            if type(eintrag.ziel) == "table" then
                Sk.Anwenden(eintrag.ziel, faktor)
            end
        end
    end
    if not ohneTeile then TeileStellen() end
    return neu
end

function Sk.Empfohlen()
    return Sk.Stellen(Sk.Vorschlag())
end

-------------------------------------------------
-- Bericht: /sana skala
--
-- Was hier dastehen MUSS: die gerechneten Zwischenwerte. Ob der
-- Vorschlag auf dem Schirm des Nutzers richtig aussieht, ist nur im
-- Spiel zu beantworten -- und ohne pixel, Aufschlag und Eltern-Skala
-- in einer Zeile ist nicht zu sagen, WELCHE der drei Zahlen daneben
-- liegt.
-------------------------------------------------
function Sk.Bericht()
    local pixel = P.Faktor()
    local z = {}
    z[#z + 1] = "Skalierung: " .. string.format("%.2f", Sk.Jetzt())
        .. "  (Grenzen " .. Sk.MIN .. " bis " .. Sk.MAX
        .. ", Schritt " .. string.format("%.2f", Sk.SCHRITT) .. ")"
    z[#z + 1] = "Vorschlag: " .. string.format("%.2f", Sk.Vorschlag())
    z[#z + 1] = "  Schirmmass abfragbar: "
        .. tostring(S.kern.kann and S.kern.kann.schirmmass or false)
    z[#z + 1] = "  768/vRes: " .. string.format("%.4f", pixel)
        .. "   Aufschlag: " .. tostring(Sk.Aufschlag(pixel))
        .. "   UIParent: " .. string.format("%.4f", Sk.ElternSkala())
    local n = 0
    for _, eintrag in ipairs(Griffe()) do
        local ziel = eintrag.ziel
        if type(ziel) == "table" then
            n = n + 1
            local name = W.Ruf(ziel.GetName, ziel)
            local eigen = W.Zahl(W.Ruf(ziel.GetScale, ziel))
            local wirksam = W.Zahl(W.Ruf(ziel.GetEffectiveScale, ziel))
            z[#z + 1] = "  " .. tostring(name or "ohne Namen")
                .. ": eigen " .. (eigen and string.format("%.2f", eigen) or "?")
                .. ", wirksam "
                .. (wirksam and string.format("%.2f", wirksam) or "?")
        end
    end
    z[#z + 1] = "skalierte Rahmen: " .. n
    -- Die eigene Skala je Unitframe (0.125.0), nur was von 1 abweicht.
    local eigene = {}
    for _, name in ipairs(Sk.Namen()) do
        local w = Sk.Eigen(name)
        if w ~= 1 then eigene[#eigene + 1] = name .. " " .. string.format("%.2f", w) end
    end
    z[#z + 1] = "eigene Skalierung: " .. (#eigene > 0 and table.concat(eigene, ", ") or "überall 1.00")
        .. " (das Ziel des Mitglieds hängt am Gruppenknopf und erbt)"
    z[#z + 1] = "Anker nicht lesbar gewesen: " .. Sk.ungelesen
    local offen = 0
    if type(Kampf) == "table" and type(Kampf.offen) == "table" then
        for schluessel in pairs(Kampf.offen) do
            if type(schluessel) == "string"
                and schluessel:sub(1, 6) == "skala:"
            then
                offen = offen + 1
            end
        end
    end
    z[#z + 1] = "im Kampf aufgeschoben: " .. offen
    return z
end

-------------------------------------------------
-- Anmeldung
--
-- Jeder Halter, der bei Kern/Verschieben einen Griff anmeldet,
-- bekommt die Skala -- also auch ein Rahmen, den es heute noch nicht
-- gibt. Rahmen/Gruppe.lua und Rahmen/Charakter.lua müssen davon
-- nichts wissen, und genau darum steht hier kein Aufruf dorthin.
-------------------------------------------------
if type(V) == "table" and type(V.BeiAnmeldung) == "function" then
    V.BeiAnmeldung(function(eintrag)
        if type(eintrag) == "table" and type(eintrag.ziel) == "table" then
            Sk.Anwenden(eintrag.ziel, 1)
        end
    end)
end
