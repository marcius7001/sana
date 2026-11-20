--[[
Der Knopf an der Minimap.

EIGENER KNOPF, KEINE FREMDE BIBLIOTHEK. Kein LibDBIcon, kein LibStub,
kein CallbackHandler -- das Addon bringt bis heute keine fremde Zeile
mit, und das bleibt so. Was eine solche Bibliothek wirklich leistet,
sind drei Dinge: einen Knopf an den Kartenrand legen, ihn am Kreis
entlang ziehen lassen und den Winkel merken. Das sind die drei
Abschnitte unten.

Belegt, nicht geraten (beide Quellbäume, Fundstellen in Klammern):

1. DER RAHMEN HEISST AUF BEIDEN CLIENTS "Minimap".
   <Minimap name="Minimap" parentKey="Minimap" mixin="MinimapMixin">
     Blizzard_Minimap/Mainline/Minimap.xml:195  (Forever/Camelot)
     Blizzard_Minimap/Mainline/Minimap.xml:178  (Midnight/Mainline)
   Beide Clients laden dieselbe Datei: in der Camelot-TOC steht
   [Family]\Minimap.xml ohne Einschränkung, und [Family] ist dort
   Mainline (Blizzard_Minimap.toc). Der Rahmen hängt unter
   MinimapCluster.MinimapContainer, ist aber zusätzlich GLOBAL benannt.

   WANN ES IHN GIBT: Blizzard_Minimap trägt in keiner der beiden TOC
   ein LoadOnDemand, wird also beim Start geladen. Trotzdem wird der
   Rahmen hier bei JEDEM Zugriff neu aus _G geholt und nicht beim Laden
   gemerkt -- ein beim Laden gemerktes nil bliebe für immer nil. Gebaut
   wird erst in PLAYER_LOGIN; danach sind alle Addons geladen.

2. DIE KARTE IST RUND, und nur darum rechnet unten ein Kreis.
   GetMinimapShape (oder etwas Ähnliches) gibt es auf KEINEM der beiden
   Clients -- null Treffer in beiden Bäumen. Es ist eine Verabredung
   unter Addons, keine Spiel-API. Was belegt ist, ist die Form selbst:
     MinimapCompassTexture atlas="ui-hud-minimap-frame"
       Minimap.xml:258 (Forever) / :230 (Midnight)
     minimap:SetMaskTexture("ui-hud-minimap-frame-generic-mask")
       Blizzard_Minimap/Camelot/Skin.lua:34
   Eine eckige Karte kann nur ein anderes Addon machen; dann liegt der
   Knopf an den Ecken etwas zu nah an der Karte, und mehr geschieht
   nicht.

3. DIE PLATTE IST DIE, DIE BLIZZARD SELBST AN DEN KARTENRAND LEGT
   (0.52.1). Gemeldet: der Sanaknopf solle ähnlich gestaltet werden
   wie die anderen Knöpfe in der Box von MinimapButtonButton -- die
   tragen alle den goldenen Ring, Sanas Platte bis 0.52.0 nicht.

   NACHGESEHEN, NICHT GERATEN, an zwei Stellen, die sich decken:

   a) Blizzards eigener Knopf am Kartenrand, in BEIDEN Quellbäumen
      zeichengleich -- WorldMapTrackingPinButtonTemplate,
      Blizzard_WorldMap/Blizzard_WorldMapTemplates.xml:6-60 (Forever)
      und :88-142 (Midnight):
        <Size x="32" y="32"/>
        BACKGROUND Interface\Minimap\UI-Minimap-Background
                                               25x25  TOPLEFT  3,-4
        ARTWORK    <Icon>                      20x20  TOPLEFT  7,-6
        OVERLAY    Interface\Minimap\MiniMap-TrackingBorder
                                               54x54  TOPLEFT  0, 0
        <HighlightTexture alphaMode="ADD"
          file="Interface\Minimap\UI-Minimap-ZoomButton-Highlight"/>
   b) LibDBIcon-1.0, die Bibliothek, aus der die Nachbarknöpfe in
      jener Box kommen (createButton, Zeilen 250-279 der Fassung in
      AtlasLootContinued/Libs): DIESELBEN ZWEI DATEIEN, als FileID
      136430 und 136467 geschrieben, in derselben Schichtfolge, nur
      ein bis drei Einheiten anders bemessen (Knopf 31, Ring 53 bzw.
      50, Grund 20 bzw. 24).

   Genommen sind Blizzards Maße: sie stehen in beiden Bäumen
   zeichengleich, während LibDBIcon zwei Maßsätze führt und an
   WOW_PROJECT_ID entscheidet -- eine Verzweigung, die hier nichts
   trägt, weil beide Sätze auf denselben zwei Dateien liegen.

   DER RING SITZT IN SEINER DATEI NICHT MITTIG, und darum stehen Grund
   und Symbol nicht auf CENTER, sondern auf Blizzards Versatz. Belegt
   an einer dritten Stelle: Blizzard_HelpPlate.xml:255 legt dieselbe
   Ringdatei 64x64 auf CENTER 12,-13 -- die Ringmitte liegt also bei
   (32-12)/64 und (32-13)/64 der Dateikante, auf 54 gerechnet bei
   (16.9, 16.0) vom oberen linken Eck. Die Knopfmitte liegt bei 16,
   Blizzards Symbolmitte (7+10, 6+10) ebenfalls bei (17, 16). Das
   deckt sich; auf CENTER gesetzt stände alles eine Einheit daneben.

   WARUM DER ATLAS WEG IST: bis 0.52.0 lag hier ui-hud-minimap-button
   (Blizzard_Minimap/Mainline/AddonCompartment.xml:21-23), die graue
   Platte von Blizzards Addonknopf. Die ist nicht falsch -- sie ist
   nur nicht die, die die Nachbarn tragen. Beide Wege nebeneinander
   wären zwei Optiken für eine Sache.

   DATEIEN LASSEN SICH NICHT ABFRAGEN: SetTexture wirft bei einer
   fehlenden Datei nicht, und ein Gegenstück zu A.Atlas gibt es für
   Dateipfade nicht. Nötig ist es hier auch nicht -- beide Dateien
   werden in beiden Bäumen von Blizzards eigener Oberfläche benutzt
   (Fundstellen oben). Und einen Rückfall gibt es für die Platte
   nicht mehr: er bräuchte selbst Flächen mit SetTexture (A.Rundrahmen
   legt genau solche) und fänge damit nichts auf -- die Begründung
   steht bei PlatteLegen. Kommen die Flächen nicht, steht der Knopf
   ohne Platte: anklickbar, mit Symbol, nur schmucklos.

   DAS SYMBOL IST SANAS EIGENES (0.91.4): Media/Logo/Knopf.tga, die
   Scheibe des Logos ohne ihren Goldrand -- den Rand stellt hier
   Blizzards Ring. Bis 0.91.3 lag an der Stelle Blizzards
   Heilersymbol aus dem Atlas; das tragen viele, und ein Knopf soll
   sagen, WELCHES Addon er öffnet. Die Datei liegt im Addon selbst,
   also gibt es weder eine Atlasfrage noch einen Rückfall darauf.

4. DIE BREITE GIBT ES ZUR LADEZEIT. <Size x="198" y="198"/> steht in
   der XML am Rahmen selbst (Minimap.xml:199 Forever / :179 Midnight),
   wird also beim Anlegen gesetzt und nicht erst beim Anmelden. Eine
   Breite von 0 legte den Knopf in die Kartenmitte -- darum wird
   trotzdem gefragt und auf dieselben 198 zurückgefallen.

Geschützte Geometrie: der Minimaprahmen trägt in keiner der beiden XML
ein protected="true". Ein eigenes Kind davon ist damit gewöhnlich, und
SetPoint darauf ist auch im Kampf erlaubt. Verlassen wird sich darauf
nicht: gefragt wird IsProtected, und nur wenn die Antwort ja lautet,
geht die Geometrie durch Kern/Kampf.
]]
local _, S = ...

S.oberflaeche = S.oberflaeche or {}
local M = {}
S.oberflaeche.minimapknopf = M

local A = S.kern.aussehen
local P = S.kern.pixel
local W = S.kern.werte
local function Lz(text)
    local L = S.kern.sprache
    if L and L.T then return L.T(text) end
    return text
end
local Sp = S.kern.speicher
local Kampf = S.kern.kampf

-------------------------------------------------
-- Maße und Namen
-------------------------------------------------
local ABSCHNITT = "minimap"

-- Notvorgabe, wie in Module/Aggro.lua: sie gilt, solange
-- Kern/Speicher.lua den Abschnitt nicht mitbringt. Die Datei läuft
-- damit auch allein.
local VORGABE = {
    ["an"] = true,
    ["winkel"] = 200,
}

local GROESSE = 32          -- Kantenlänge des Knopfs (Blizzards Maß)
local ABSTAND = 6           -- so weit liegt der Mittelpunkt über dem Kartenrand
local BREITE_ERSATZ = 198   -- die Breite aus der XML, falls GetWidth nichts gibt

-- Die Platte: zwei Dateien, drei Maße, ein Versatz -- alles aus
-- WorldMapTrackingPinButtonTemplate, siehe Kopf, Punkt 3. Die Zahlen
-- stehen hier EINZELN und nicht als Faktor von GRÖSSE: sie sind
-- gemessen und nicht gerechnet, und ein Faktor machte aus einer
-- belegten Zahl eine zweite Wahrheit.
local RING = "Interface\\Minimap\\MiniMap-TrackingBorder"
local RING_GROESSE = 54
local GRUND = "Interface\\Minimap\\UI-Minimap-Background"
local GRUND_GROESSE, GRUND_X, GRUND_Y = 25, 3, -4
local LEUCHTEN = "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight"
local SYMBOL = "Interface\\AddOns\\Sana\\Media\\Logo\\Knopf"
M.SYMBOL = SYMBOL
local SYMBOL_GROESSE, SYMBOL_X, SYMBOL_Y = 20, 7, -6

local knopf = nil           -- der Knopf selbst, sobald er steht
local zustand = {}          -- woraus er gebaut wurde; für den Bericht
M.zustand = zustand

-------------------------------------------------
-- Einstellung
--
-- NIE GEMERKT: läuft der erste Aufruf vor SanaDB, hinge die
-- Einstellung für immer an der modullokalen Tabelle, und alles
-- Gestellte landete dort, wo niemand speichert.
--
-- Fehlt der Abschnitt in den Vorgaben von Kern/Speicher.lua, wird er
-- hier angelegt. Sonst wäre ein gezogener Winkel beim nächsten
-- Anmelden wieder weg -- Sp.Teil legt, anders als Sp.Rahmenteil,
-- nichts an.
-------------------------------------------------
local function Einstellung()
    if type(Sp) ~= "table" or type(Sp.Teil) ~= "function" then return VORGABE end
    local t = W.Ruf(Sp.Teil, ABSCHNITT)
    if type(t) ~= "table" then
        local db = Sp.db
        if type(db) ~= "table" then return VORGABE end
        db[ABSCHNITT] = {}
        t = db[ABSCHNITT]
    end
    if type(Sp.Auffuellen) == "function" then Sp.Auffuellen(t, VORGABE) end
    return t
end
M.Einstellung = Einstellung

-- Der Winkel in Grad, gegen den Uhrzeiger, 0 ist rechts.
--
-- Der Rest ist in Lua immer positiv (-10 % 360 ergibt 350), damit ist
-- der Winkel geklemmt, ohne an den Enden hängenzubleiben: beim Ziehen
-- über die Senkrechte läuft er von 359 auf 0 weiter.
local function Winkel(n)
    n = W.Zahl(n)
    if not n then return VORGABE["winkel"] end
    return n % 360
end
M.Winkel = Winkel

function M.An()
    return W.Bool(Einstellung()["an"], VORGABE["an"])
end

-------------------------------------------------
-- Die Karte
-------------------------------------------------
local function Karte()
    local m = _G and _G["Minimap"]
    if type(m) ~= "table" then return nil end
    if type(m.GetWidth) ~= "function" then return nil end
    return m
end
M.Karte = Karte

-- Der Abstand des Knopfmittelpunkts von der Kartenmitte.
local function Halbmesser()
    local karte = Karte()
    local breite = karte and W.Zahl(W.Ruf(karte.GetWidth, karte)) or nil
    if not breite or breite < 1 then breite = BREITE_ERSATZ end
    return breite / 2 + ABSTAND
end
M.Halbmesser = Halbmesser

-------------------------------------------------
-- Stellen
--
-- Erst fragen, ob der Knopf geschützt ist: ist er es (weil der
-- Minimaprahmen es eines Tages wäre), ist SetPoint im Kampf gesperrt
-- und die Arbeit gehört in Kern/Kampf. Ist er es nicht -- der belegte
-- Fall --, geht es sofort.
-------------------------------------------------
local function Geschuetzt()
    if not knopf or type(knopf.IsProtected) ~= "function" then return false end
    return W.Bool(W.Ruf(knopf.IsProtected, knopf), false)
end
M.Geschuetzt = Geschuetzt

-- IST DER KNOPF EINGESAMMELT? Gemessen am Elternteil und nicht an
-- einem Addonnamen: wer ihn sich genommen hat, hat ihn umgehaengt --
-- MinimapButtonButton tut genau das (collectButton: SetParent auf den
-- eigenen Behälter). Welches Addon es war, ist dafür gleichgueltig,
-- und eine Liste von Sammlern wäre eine zweite Liste, die veraltet.
local function Eingesammelt()
    if not knopf or type(knopf.GetParent) ~= "function" then return false end
    local karte = Karte()
    if not karte then return false end
    local eltern = W.Ruf(knopf.GetParent, knopf)
    return (eltern ~= nil) and (eltern ~= karte)
end
M.Eingesammelt = Eingesammelt

local function Stellen()
    if not knopf then return false end
    local karte = Karte()
    if not karte then return false end

    -- WER IHN EINGESAMMELT HAT, BESTIMMT SEINEN PLATZ (0.52.0). Ein
    -- Knopf in einer fremden Leiste gehört dorthin; ihn auf den
    -- Kreis zurueckzuziehen hiesse, gegen den Sammler zu arbeiten.
    --
    -- MinimapButtonButton selbst nimmt uns das ab -- es setzt
    -- ClearAllPoints, SetPoint, SetParent und SetScale des Knopfes auf
    -- eine leere Funktion (Logic/Main.lua, collectButton: „we try to
    -- block moving the frame“). Dieser Riegel gilt aber nicht nur
    -- MinimapButtonButton: ein Sammler, der das NICHT tut, bekäme
    -- sonst beim nächsten Winkel einen Knopf aus seiner Leiste
    -- gerissen.
    if Eingesammelt() then return false end

    if Geschuetzt() and type(Kampf) == "table"
        and type(Kampf.Frei) == "function" and not Kampf.Frei() then
        Kampf.Aufschieben("minimapknopf.stellen", Stellen)
        return false
    end

    local bogen = math.rad(Winkel(Einstellung()["winkel"]))
    local r = Halbmesser()
    knopf:ClearAllPoints()
    P.Punkt(knopf, "CENTER", karte, "CENTER",
        r * math.cos(bogen), r * math.sin(bogen))
    return true
end
M.Stellen = Stellen

-- Einen Winkel setzen: speichern und stellen, in dieser Reihenfolge.
-- EIN Weg für beides, damit der gezeigte und der gespeicherte Winkel
-- nicht auseinanderlaufen können.
local function WinkelSetzen(n)
    local e = Einstellung()
    e["winkel"] = Winkel(n)
    Stellen()
    return e["winkel"]
end
M.WinkelSetzen = WinkelSetzen

-------------------------------------------------
-- Ziehen
--
-- Gerechnet wird selbst, wie im Designer: GetCursorPosition liefert
-- Bildpunkte, GetCenter die Maße des Rahmens -- der Unterschied ist
-- GetEffectiveScale. StartMoving wäre hier auch falsch, denn der Knopf
-- soll nicht irgendwohin, sondern auf den Kreis.
-------------------------------------------------
local function Mitfuehren()
    local karte = Karte()
    if not karte then return end
    local mx, my = W.Ruf(karte.GetCenter, karte)
    mx, my = W.Zahl(mx), W.Zahl(my)
    local s = W.Zahl(W.Ruf(karte.GetEffectiveScale, karte)) or 1
    if not mx or not my or s == 0 then return end

    local zx, zy = W.Ruf(GetCursorPosition)
    zx, zy = W.Zahl(zx), W.Zahl(zy)
    if not zx or not zy then return end
    zx, zy = zx / s, zy / s

    -- Genau auf der Mitte gibt atan2(0, 0) null zurück und der Knopf
    -- sprang nach rechts. Dann bleibt er lieber, wo er ist.
    if zx == mx and zy == my then return end
    WinkelSetzen(math.deg(math.atan2(zy - my, zx - mx)))
end
M.Mitfuehren = Mitfuehren

-------------------------------------------------
-- Das Hinweisfenster
--
-- GameTooltip kann fehlen (ein Client ohne Blizzard_GameTooltip); dann
-- bleibt der Knopf, nur ohne Hinweis.
-------------------------------------------------
local function Tipp(selbst)
    local t = _G and _G["GameTooltip"]
    if type(t) ~= "table" then return false end
    if not W.Gelingt(t.SetOwner, t, selbst, "ANCHOR_LEFT") then return false end
    W.Gelingt(t.ClearLines, t)
    -- Die erste Zeile über SetText, wie Blizzard es selbst macht --
    -- AddLine ohne Kopfzeile ginge auch, aber die Schriftgröße der
    -- Kopfzeile kommt nur über SetText.
    W.Gelingt(t.SetText, t, S.NAME, 0.4, 0.8, 1)
    W.Gelingt(t.AddLine, t, Lz("Links: Einstellungen auf und zu"), 1, 1, 1)
    W.Gelingt(t.AddLine, t, Lz("Rechts: Schnellschalter"), 1, 1, 1)
    W.Gelingt(t.AddLine, t, Lz("Ziehen: am Kartenrand entlang"), 0.7, 0.7, 0.7)
    W.Gelingt(t.Show, t)
    return true
end

local function TippWeg()
    local t = _G and _G["GameTooltip"]
    if type(t) ~= "table" then return false end
    return W.Gelingt(t.Hide, t)
end

-------------------------------------------------
-- Was die Klicks tun
--
-- LINKS: das Einstellungsfenster auf und zu. Das ist der Auftrag.
--
-- RECHTS: die Rahmen freigeben (Kern/Verschieben). Begründung: das
-- Fenster liegt genau dort, wo die Rahmen stehen -- wer sie anordnen
-- will, braucht den Schalter OHNE das Fenster davor. Alles andere, was
-- in Frage kam, ist eine Seite IM Fenster und damit schon einen
-- Linksklick entfernt; der Designer zum Beispiel. Umschalten passt
-- außerdem zum Linksklick: zwei Schalter, kein Menü.
-------------------------------------------------
local function Fenster()
    local f = S.oberflaeche and S.oberflaeche.fenster
    if type(f) == "table" and type(f.Umschalten) == "function" then return f end
    return nil
end

local function Links()
    local f = Fenster()
    if f then return W.Gelingt(f.Umschalten) end
    print("|cff66ccff" .. S.NAME .. "|r Fenster steht nicht bereit")
    return false
end
M.Links = Links

local function Verschieben(an)
    local V = S.kern.verschieben
    if type(V) ~= "table" or type(V.Umschalten) ~= "function" then
        print("|cff66ccff" .. S.NAME .. "|r Verschieben nicht geladen")
        return false
    end
    an = V.Umschalten(an)
    print("|cff66ccff" .. S.NAME .. "|r Verschieben "
        .. (an and "an -- blaue Flächen ziehen" or "aus"))
    return true
end

-------------------------------------------------
-- SCHNELLSCHALTER (0.165.0): Rechtsklick öffnet ein Menü
--
-- Verlangt: "wir benötigen noch ein paar Schnelltasten, die man ohne
-- die Oberfläche von Sana erreicht, zuerst der Button für
-- Gruppenziele" -- gewählt: am Minimapknopf, "es soll noch was dazu
-- kommen"; und: "das Aktionsfenster auch gleich mit einbinden".
--
-- EINE LISTE, und das Menü zeichnet sie. Ein neuer Schalter ist ein
-- Eintrag hier: text (Schlüssel der Übersetzung), lesen() -> an?,
-- setzen(an). Was beim Stellen sonst zu tun ist -- Kampf, Ereignisse
-- --, weiß das Modul hinter setzen, nicht diese Datei.
--
-- DAS MENUE IST BLIZZARDS (MenuUtil.CreateContextMenu, wie die
-- Auswahllisten in Oberflaeche/Fenster.lua): CreateCheckbox(text,
-- isSelected, setSelected) zeichnet den Haken und fragt ihn bei jedem
-- Öffnen neu (Blizzard_Menu/MenuUtil.lua:216). "Verschieben" war bis
-- 0.164.0 der Rechtsklick selbst und ist jetzt der erste Eintrag.
--
-- IM KAMPF: das Ziel des Mitglieds hängt an geschützten Knöpfen.
-- Z.Stellen schreibt sofort und zieht über Kern/Kampf nach dem Kampf
-- nach -- hier steht nur die Meldung dazu.
-------------------------------------------------
M.SCHALTER = {
    {schluessel = "verschieben", text = "Unitframes verschieben",
     lesen = function()
         local V = S.kern.verschieben
         return type(V) == "table" and V.offen == true
     end,
     setzen = function(an) return Verschieben(an) end},
    {schluessel = "gruppenziel", text = "Ziel des Mitglieds",
     lesen = function()
         local Z = S.rahmen and S.rahmen.gruppenziel
         return type(Z) == "table" and W.Bool(W.Ruf(Z.An), false)
     end,
     setzen = function(an)
         local Z = S.rahmen and S.rahmen.gruppenziel
         if type(Z) ~= "table" or type(Z.Stellen) ~= "function" then return false end
         local ok = W.Ruf(Z.Stellen, "an", an) == true
         if ok and W.Bool(W.Ruf(InCombatLockdown), false) then
             print("|cff66ccff" .. S.NAME .. "|r "
                 .. Lz("Wirkt nach dem Kampf."))
         end
         return ok
     end},
    -- DAS TANKFENSTER (0.165.1). Verlangt: "Tankfenster auch auf die
    -- Schnellknopfliste". Derselbe Schalter wie "Tanks in eigenem
    -- Fenster zeigen"; für welche Gruppenart es gilt, bleibt auf der
    -- Seite.
    {schluessel = "gruppentanks", text = "Tankfenster",
     lesen = function()
         local B = S.rahmen and S.rahmen.gruppentanks
         return type(B) == "table" and W.Bool(W.Ruf(B.An), false)
     end,
     setzen = function(an)
         local B = S.rahmen and S.rahmen.gruppentanks
         if type(B) ~= "table" or type(B.Stellen) ~= "function" then return false end
         local ok = W.Ruf(B.Stellen, "an", an) == true
         if ok and W.Bool(W.Ruf(InCombatLockdown), false) then
             print("|cff66ccff" .. S.NAME .. "|r "
                 .. Lz("Wirkt nach dem Kampf."))
         end
         return ok
     end},
    {schluessel = "aktionen", text = "Aktionsliste",
     lesen = function()
         local A = S.module and S.module.aktionen
         return type(A) == "table" and W.Bool(W.Ruf(A.An), false)
     end,
     setzen = function(an)
         local A = S.module and S.module.aktionen
         if type(A) ~= "table" or type(A.Umschalten) ~= "function" then return false end
         W.Ruf(A.Umschalten, an)
         return true
     end},
}

local function SchalterVon(schluessel)
    for _, e in ipairs(M.SCHALTER) do
        if e.schluessel == schluessel then return e end
    end
end

function M.SchalterAn(schluessel)
    local e = SchalterVon(schluessel)
    return e ~= nil and e.lesen() and true or false
end

-- an == nil schaltet um.
function M.Schalten(schluessel, an)
    local e = SchalterVon(schluessel)
    if not e then return false end
    if an == nil then an = not e.lesen() end
    return e.setzen(an and true or false) and true or false
end

local function Erzeuger(_, wurzel)
    W.Gelingt(wurzel.CreateTitle, wurzel, S.NAME)
    for _, e in ipairs(M.SCHALTER) do
        local schluessel = e.schluessel
        W.Gelingt(wurzel.CreateCheckbox, wurzel, Lz(e.text),
            function() return M.SchalterAn(schluessel) end,
            function() M.Schalten(schluessel) end)
    end
end
M.Erzeuger = Erzeuger

local menue
local function Rechts(selbst)
    if menue then
        W.Gelingt(menue.Close, menue)
        menue = nil
        return true
    end
    -- OHNE MENUESYSTEM BLEIBT ES BEIM ALTEN: Rechts schaltet das
    -- Verschieben um. Blizzard_Menu lädt auf beiden Clients
    -- bedingungslos; ein Rechtsklick, der NICHTS tut, wäre trotzdem
    -- das Schlimmste.
    if type(MenuUtil) ~= "table"
        or type(MenuUtil.CreateContextMenu) ~= "function"
        or type(selbst) ~= "table" then
        return Verschieben()
    end
    menue = W.Ruf(MenuUtil.CreateContextMenu, selbst, Erzeuger)
    if type(menue) ~= "table" then
        menue = nil
        return Verschieben()
    end
    W.Gelingt(menue.SetClosedCallback, menue, function() menue = nil end)
    return true
end
M.Rechts = Rechts

-------------------------------------------------
-- Aufbauen
-------------------------------------------------
local function PlatteLegen(k)
    -- Zwei Flächen in Blizzards Schichtfolge: der Grund ganz hinten,
    -- der Ring ganz vorn. Das Symbol kommt in SymbolLegen dazwischen
    -- (ARTWORK) -- und weil die SCHICHT und nicht die Reihenfolge der
    -- Aufrufe entscheidet, darf es danach gelegt werden.
    local grund = W.Ruf(k.CreateTexture, k, nil, "BACKGROUND")
    local ring = W.Ruf(k.CreateTexture, k, nil, "OVERLAY")
    if grund and ring
        and W.Gelingt(grund.SetTexture, grund, GRUND)
        and W.Gelingt(ring.SetTexture, ring, RING) then
        P.Groesse(grund, GRUND_GROESSE, GRUND_GROESSE)
        P.Punkt(grund, "TOPLEFT", k, "TOPLEFT", GRUND_X, GRUND_Y)
        P.Groesse(ring, RING_GROESSE, RING_GROESSE)
        P.Punkt(ring, "TOPLEFT", k, "TOPLEFT", 0, 0)
        zustand.grund, zustand.ring = grund, ring
        -- Das Leuchten hängt am KNOPF und nicht an einer eigenen
        -- Fläche: so zeigt es der Client beim Überfahren selbst, ohne
        -- dass OnEnter und OnLeave es mitführen müssten -- die beiden
        -- Skripte unten tun schon etwas anderes.
        W.Gelingt(k.SetHighlightTexture, k, LEUCHTEN, "ADD")
        return "ring"
    end

    -- UND KEIN ZWEITER WEG (0.52.1). Bis 0.52.0 fiel die Platte hier
    -- auf A.Rundrahmen zurück, weil der Hauptweg an einem ATLAS hing
    -- und ein Atlas auf einem Client fehlen kann. Jetzt hängt er an
    -- zwei Flächen mit SetTexture -- und A.Rundrahmen legt seine
    -- eigenen Flächen mit demselben SetTexture (Kern/Aussehen.lua).
    -- Ein Rückfall, der dieselbe Fähigkeit braucht wie der Hauptweg,
    -- fängt nichts auf; er wäre nur ein zweiter Weg, den kein Lauf
    -- betritt. Darum bleibt hier der Riegel und sonst nichts: kommen
    -- die Flächen nicht, steht der Knopf ohne Platte -- anklickbar
    -- und mit Symbol, nur schmucklos.
    --
    -- Die zwei leeren Rechtecke werden weggenommen, falls sie kamen
    -- und nur SetTexture fehlte; sonst lägen zwei weisse Flächen auf
    -- dem Knopf.
    if grund then W.Gelingt(grund.Hide, grund) end
    if ring then W.Gelingt(ring.Hide, ring) end
    zustand.grund, zustand.ring = nil, nil
    return "nichts"
end

-- Gibt zurück, WORAUS das Symbol wurde, und merkt die Fläche selbst in
-- zustand.flaeche. Ohne diesen Merker wäre von außen nicht zu sehen, ob
-- der Buchstabe wirklich auf einer Schriftfläche gelandet ist -- der
-- Name allein sagt nur, welchen Weg der Code gegangen ist.
local function SymbolLegen(k)
    zustand.flaeche = nil
    local tex = W.Ruf(k.CreateTexture, k, nil, "ARTWORK")
    if not tex then return "nichts" end
    zustand.flaeche = tex
    -- BLIZZARDS VERSATZ, NICHT DIE MITTE: der Ring sitzt in seiner
    -- Datei nicht mittig (Kopf, Punkt 3). Gesetzt wird darum Größe
    -- plus EIN Anker und nicht zwei gegenüberliegende -- zwei Anker
    -- rechneten die Größe aus dem Knopf und höben den Versatz auf.
    P.Groesse(tex, SYMBOL_GROESSE, SYMBOL_GROESSE)
    P.Punkt(tex, "TOPLEFT", k, "TOPLEFT", SYMBOL_X, SYMBOL_Y)

    if W.Gelingt(tex.SetTexture, tex, SYMBOL) then return "logo" end

    -- Derselbe Riegel wie bei der Platte und aus demselben Grund kein
    -- zweiter Weg: trägt die Fläche kein SetTexture, steht der Knopf
    -- ohne Symbol -- anklickbar, nur leer.
    W.Gelingt(tex.Hide, tex)
    zustand.flaeche = nil
    return "nichts"
end

local function Aufbauen()
    if knopf then return knopf end
    local karte = Karte()
    if not karte then
        zustand.karte = false
        return nil
    end
    zustand.karte = true

    -- DER NAME IST EINE SCHNITTSTELLE, KEINE BESCHRIFTUNG (0.52.0).
    --
    -- Gemeldet: „ich verwende das Addon MinimapButtonButton, das
    -- sammelt alle Icons von Addons in einer eigenen Box -- das von
    -- Sana leider nicht“.
    --
    -- NACHGESEHEN, NICHT GERATEN. MinimapButtonButton geht die Kinder
    -- des Minimaprahmens durch und entscheidet am NAMEN
    -- (Logic/Main.lua, nameMatchesButtonPattern):
    --
    --     '^LibDBIcon10_', 'MinimapButton', 'MinimapFrame',
    --     'MinimapIcon', '[-_]Minimap[-_]', 'Minimap$'
    --
    -- dazu zwei Ausschluesse: ein Name, der auf eine ZIFFER endet,
    -- fällt durch (nameEndsWithNumber), und Kartennadeln ebenso
    -- (^HandyNotes, ^TomTom, ^Questie …).
    --
    -- „SanaMinimapknopf“ traf keines der sechs Muster -- das deutsche
    -- Wort „knopf“ steht dort, wo „Button“ stehen müsste. Darum
    -- heißt der Knopf hier als EINZIGER Rahmen des Addons englisch:
    -- dieser Name gehört nicht uns, sondern den Sammlern, die ihn
    -- lesen. Kern/Kennung.lua setzt weiter das Präfix.
    --
    -- Die Wahl trifft alle sechs Muster über „MinimapButton“, endet
    -- nicht auf einer Ziffer und ist keine Kartennadel -- und sie ist
    -- die uebliche Form, auf die auch andere Sammler sehen.
    local k = W.Ruf(CreateFrame, "Button",
        S.PRAEFIX .. "MinimapButton", karte)
    if not k then return nil end
    knopf = k
    M.knopf = k

    P.Groesse(k, GROESSE, GROESSE)
    -- Die Karte liegt in der Schicht LOW (MinimapCluster
    -- frameStrata="LOW", Minimap.xml:3); der Knopf gehört darüber.
    W.Gelingt(k.SetFrameStrata, k, "MEDIUM")
    local ebene = W.Zahl(W.Ruf(karte.GetFrameLevel, karte)) or 1
    W.Gelingt(k.SetFrameLevel, k, ebene + 8)
    W.Gelingt(k.EnableMouse, k, true)

    zustand.platte = PlatteLegen(k)
    zustand.symbol = SymbolLegen(k)
    zustand.geschuetzt = Geschuetzt()

    -- GENAU EIN Klickzustand. AnyUp und AnyDown zusammen lassen jeden
    -- Klick zweimal auslösen -- ein Rechtsklick gäbe das Verschieben
    -- beim Drücken frei und nähme es beim Loslassen zurück.
    W.Gelingt(k.RegisterForClicks, k, "AnyUp")
    k:SetScript("OnClick", function(selbst, taste)
        if taste == "RightButton" then Rechts(selbst) else Links() end
    end)

    k:SetScript("OnEnter", function(selbst) Tipp(selbst) end)
    k:SetScript("OnLeave", function() TippWeg() end)

    W.Gelingt(k.RegisterForDrag, k, "LeftButton")
    k:SetScript("OnDragStart", function(selbst)
        zustand.zieht = true
        selbst:SetScript("OnUpdate", Mitfuehren)
        TippWeg()
    end)
    k:SetScript("OnDragStop", function(selbst)
        zustand.zieht = false
        selbst:SetScript("OnUpdate", nil)
    end)

    Stellen()
    return k
end
M.Aufbauen = Aufbauen

-------------------------------------------------
-- Anwenden: der Haken im Fenster und alles sonst gehen hier durch
-------------------------------------------------
function M.Anwenden()
    local an = M.An()
    if not an then
        -- Nichts aufbauen, was niemand will. Steht der Knopf schon,
        -- wird er versteckt und nicht abgerissen: ein Rahmen lässt
        -- sich nicht löschen, und beim nächsten Einschalten wäre es
        -- sonst ein zweiter.
        if knopf then
            if Geschuetzt() and type(Kampf) == "table"
                and type(Kampf.Frei) == "function" and not Kampf.Frei() then
                Kampf.Aufschieben("minimapknopf.anwenden", M.Anwenden)
                return false
            end
            W.Gelingt(knopf.Hide, knopf)
        end
        return true
    end

    if not Aufbauen() then return false end
    if Geschuetzt() and type(Kampf) == "table"
        and type(Kampf.Frei) == "function" and not Kampf.Frei() then
        Kampf.Aufschieben("minimapknopf.anwenden", M.Anwenden)
        return false
    end
    W.Gelingt(knopf.Show, knopf)
    Stellen()
    return true
end

function M.Umschalten(an)
    local e = Einstellung()
    if an == nil then an = not M.An() end
    -- Beim Abschalten false, nie nil: Auffüllen zieht einen FEHLENDEN
    -- Schlüssel nach, einen auf false nicht. Ein nil käme beim
    -- nächsten Anmelden als "an" zurück.
    e["an"] = an and true or false
    M.Anwenden()
    return e["an"]
end

-------------------------------------------------
-- Bericht: /sana minimap
-------------------------------------------------
function M.Bericht()
    local z = {}
    local e = Einstellung()
    -- Der Name der Datenbank wird aus S.NAME zusammengesetzt und nicht
    -- hart geschrieben: Pruefung/gerippe_dry.lua hält fest, dass der
    -- Name nur in Kern/Kennung.lua steht.
    local datenbank = S.NAME .. "DB"
    z[#z + 1] = "Abschnitt: " .. (e == VORGABE
        and ("eigene Vorgabe (nicht in " .. datenbank .. ")")
        or (datenbank .. "." .. ABSCHNITT))
    z[#z + 1] = "an: " .. tostring(M.An())
        .. "   Winkel: " .. string.format("%.1f", Winkel(e["winkel"]))
    z[#z + 1] = "Minimaprahmen: " .. (Karte() and "da" or "FEHLT")
        .. "   Halbmesser: " .. string.format("%.1f", Halbmesser())
    z[#z + 1] = "Knopf: " .. (knopf and "gebaut" or "nicht gebaut")
        .. (Eingesammelt() and "   EINGESAMMELT (ein anderes Addon"
            .. " haelt ihn -- Winkel wirkt nicht)" or "")
        .. (knopf and ("   gezeigt: " .. tostring(W.Bool(W.Ruf(knopf.IsShown, knopf), false))) or "")
    z[#z + 1] = "Platte: " .. tostring(zustand.platte)
        .. "   Symbol: " .. tostring(zustand.symbol)
    z[#z + 1] = "geschützt: " .. tostring(zustand.geschuetzt)
    z[#z + 1] = "  Bild:  " .. SYMBOL
    -- Die Dateien stehen OHNE ja/nein da: abfragen lässt sich
    -- eine Datei nicht (Kopf, Punkt 3). Genannt werden sie trotzdem,
    -- damit im Bericht steht, woraus die Platte besteht.
    z[#z + 1] = "  Ring:  " .. RING
    z[#z + 1] = "  Grund: " .. GRUND
    return z
end

-------------------------------------------------
-- Eigener Lauscher, damit Sana.lua nichts davon wissen muss.
-- PLAYER_LOGIN liegt nach den gespeicherten Variablen UND nach allen
-- Addons -- erst dann ist der Minimaprahmen sicher da.
-------------------------------------------------
local lauscher = CreateFrame("Frame")
lauscher:RegisterEvent("PLAYER_LOGIN")
lauscher:SetScript("OnEvent", function() M.Anwenden() end)
