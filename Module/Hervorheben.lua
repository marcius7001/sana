--[[
Hervorheben: die Quelle "mouseover" fuer Indikatoren -- ein Rand, ein
Kasten oder eine Flaeche, die erscheint, solange die Maus auf dem Knopf
steht.

Verlangt war: "ich fahre mit der Maus ueber einen und dieser wird
hervorgehoben".

DIESE DATEI BAUT KEINEN INDIKATOR. Sie meldet bei Rahmen/Indikator.lua
eine QUELLE an und liefert eine Fuellfunktion; wo die Hervorhebung
sitzt, wie gross sie ist, welche Farbe und welche Art sie hat, steht in
der Vorlage -- also beim Nutzer. Der eigene Vorgänger hat dafuer eine feste
Textur mit einer festen Groesse (highlightSize);
in Sana ist es ein Indikator wie jeder andere und darf auf jeder Ebene
liegen.

HookScript UND NICHT SetScript, und das ist der Kern dieser Datei

Der Einheitenknopf erbt SecureHandlerEnterLeaveTemplate, und dessen
OnEnter ist ein XML-Skript (SecureHandlerTemplates.xml:92-97). Ein
SetScript("OnEnter", ...) ERSETZT es -- und damit faellt der
_onenter-Schnipsel aus, also die Bindungen fuer Mausrad und Tastatur
als Klickzauber. Der eigene Vorgänger schreibt sich genau das als Kommentar
hinter die Zeile: button:HookScript("OnEnter", UnitButton_OnEnter)
-- SecureHandlerEnterLeaveTemplate.

KEIN Show/Hide AUF DEM GESCHUETZTEN KNOPF, auch nicht auf seinen
Teilen: gezeigt und versteckt wird ueber die Deckkraft. Das ist
derselbe Weg wie in Module/Aggro.lua ("kein Aggro ist dieselbe Farbe
mit Alpha 0") und haelt diese Datei aus dem Fehler heraus, der in
0.70.1 behoben wurde -- ein Hide() aus Addon-Lua auf einem Knopf mit
_on*-Attributen.

UND KEIN EREIGNIS. UPDATE_MOUSEOVER_UNIT waere der naheliegende Weg
und der schlechtere: es feuert auch fuer Weltobjekte, und das Verlassen
meldet es nicht zuverlaessig. Der Knopf selbst weiss am besten, wann
die Maus auf ihm steht.
]]
local ordner, S = ...

local M = {}
S.module = S.module or {}
S.module.hervorheben = M

local K = S.rahmen.knopf
local W = S.kern.werte

local NAME = "mouseover"

-- WELCHE ARTEN DIESE QUELLE TRAEGT. Kein Text und kein Symbol: eine
-- Hervorhebung ist eine Flaeche, kein Wort. Wer sie als Text haette,
-- bekaeme einen Indikator, der nichts anzeigen kann -- und der Katalog
-- fragt I.QuelleTraegt, bevor er einen Eintrag anbietet.
--
-- KEIN "flaeche": das ist keine ART (I.ARTEN kennt sie nicht), sondern
-- eine EBENE und ein Satz Felder an einem Kasten (0.63.0). Wer den
-- ganzen Knopf aufhellen will, legt einen Kasten auf die Ebene
-- "flaeche" -- so macht es der Katalogeintrag "Hervorheben (Fläche)".
local ARTEN = {rahmen = true, kasten = true}

local angemeldet = false

-- ZURUECK AUF SICHTBAR. Ein Teil geht nach I.Loesen in den Vorrat und
-- kommt mit allem wieder, was einmal gesetzt wurde -- die Vorratsfalle,
-- die in dieser Reihe dreimal zugeschlagen hat. Wer die Deckkraft auf
-- 0 stellt, muss sie hier zuruecknehmen.
local function Loesen(teil)
    if type(teil) ~= "table" or not teil.region then return end
    W.Gelingt(teil.region.SetAlpha, teil.region, 1)
end

local function Faerben(teil, farbe)
    local I = S.rahmen.indikator
    if type(I) ~= "table" or type(I.Faerben) ~= "function" then return end
    local f = (type(farbe) == "table") and farbe or {1, 1, 1, 0.6}
    W.Gelingt(I.Faerben, teil, f[1], f[2], f[3], f[4] == nil and 1 or f[4])
end

-- STEHT DIE MAUS AUF DEM KNOPF DIESES TEILS?
--
-- Ueber teil.knopf und nicht ueber den CHARAKTER: welcher Knopf unter
-- der Maus steht, sagt kein Einheiten-Token. Zwei Knoepfe koennen
-- denselben Charakter zeigen (ein Gruppenknopf und ein Zielknopf), und
-- hervorgehoben gehoert nur der eine, auf dem die Maus wirklich steht.
--
-- teil.knopf setzt I.Stellen, und Stellen laeuft bei jedem Auffrischen
-- vor Fuellen (Module/Indikatoren.lua:146 und :295).
local function UnterDerMaus(teil)
    local knopf = teil.knopf
    if type(knopf) ~= "table" then return false end
    local z = knopf.zustand
    return (type(z) == "table" and z.mouseover) and true or false
end

local function Fuellen(teil, eintrag, charakter, rahmen)
    if type(teil) ~= "table" or not teil.region then return end
    Faerben(teil, type(eintrag) == "table" and eintrag.farbe or nil)

    -- IN DER DESIGNER-VORSCHAU IMMER SICHTBAR: ein Indikator, den man
    -- nicht sieht, ist nicht einzustellen. Dieselbe Regel wie bei
    -- jeder anderen Quelle.
    --
    -- UND DIE FRAGE DANACH IST "GIBT ES EINEN KNOPF", NICHT "GIBT ES
    -- EINEN CHARAKTER" (0.71.2). Bis dahin stand hier
    -- charakter == nil, und das war schlicht falsch: I.Vorschau ruft
    -- I.Fuellen mit I.VorschauCharakter(rahmen) -- also mit "player"
    -- und nie mit nil (Rahmen/Indikator.lua:1934). Die Hervorhebung
    -- stand im Designer damit dauerhaft auf Deckkraft 0, und mit ihr
    -- jede Einstellung daran. Gemeldet wurde es als "der Slider
    -- Eckradius hat bei Hervorheben (flaeche) keine Wirkung" -- der
    -- Radius kam an, nur war nichts davon zu sehen.
    --
    -- teil.knopf ist die ehrliche Frage: I.Stellen setzt es nur, wenn
    -- der Bezug ein Knopf mit zustand-Tabelle ist (also am echten
    -- Knopf) und laesst es in der Vorschau leer, wo der Bezug der
    -- Vorschaurahmen ist. Kein Knopf heisst: hier kann keine Maus
    -- stehen, also zeigen.
    --
    -- DIE SORGE VON 0.71.0 WAR, dass "kein Knopf" am echten Knopf
    -- vorkommt und dann jeder Rahmen dauerhaft leuchtet. Sie traegt
    -- nicht: I.Stellen laeuft bei jedem Auffrischen VOR Fuellen
    -- (Module/Indikatoren.lua:146 und :295), und am echten Knopf ist
    -- der Bezug der Knopf. Abschnitt 4 des Trockenlaufs misst genau
    -- das -- zwei Knoepfe mit demselben Charakter, und nur der unter
    -- der Maus leuchtet.
    local an = (teil.knopf == nil) or UnterDerMaus(teil)
    W.Gelingt(teil.region.SetAlpha, teil.region, an and 1 or 0)
end

-------------------------------------------------
-- Der Haken am Knopf
-------------------------------------------------
-- EINMAL JE KNOPF, beim Anlegen. HookScript haengt an, es ersetzt
-- nicht -- zweimal angehaengt hiesse zwei Rufe je Mausbewegung.
local function Anlegen(knopf)
    if type(knopf) ~= "table" or knopf._sanaMouseover then return false end
    knopf._sanaMouseover = true

    local function Stellen(self, an)
        if type(self.zustand) ~= "table" then return end
        if self.zustand.mouseover == an then return end
        self.zustand.mouseover = an
        -- NUR DIESEN KNOPF. R.Auffrischen laeuft ueber die Module
        -- dieses einen Knopfes; bei einer Mausbewegung sind das zwei
        -- Rufe (verlassen, betreten) und nicht vierzig.
        --
        -- UND NUR DIESE QUELLE (0.94.1). Bis 0.94.0 stand hier ein
        -- Auffrischen ohne "was", also ALLES -- und jedes Überfahren
        -- füllte auch das 3D-Portrait neu: SetUnit, die Animation
        -- begann von vorn. Gemeldet: "wenn ich über das 3D-Portrait
        -- hovere, resettet sich die Animation". Die Maus ändert genau
        -- einen Zustand, und den liest genau diese Quelle.
        W.Gelingt(K.Auffrischen, self, NAME)
    end

    W.Gelingt(knopf.HookScript, knopf, "OnEnter",
        function(self) Stellen(self, true) end)
    W.Gelingt(knopf.HookScript, knopf, "OnLeave",
        function(self) Stellen(self, false) end)
    return true
end

-- ABSCHALTEN, wenn ein Knopf seinen Charakter verliert: sonst bliebe
-- der Merker stehen, und der Knopf kaeme beim naechsten Beitritt
-- hervorgehoben zurueck, ohne dass eine Maus darauf steht.
local function Abschalten(knopf)
    if type(knopf) ~= "table" or type(knopf.zustand) ~= "table" then
        return false
    end
    knopf.zustand.mouseover = false
    return true
end

if type(K) == "table" and type(K.ModulAnmelden) == "function" then
    K.ModulAnmelden("hervorheben", Anlegen, nil, Abschalten)
end

-------------------------------------------------
-- Anmelden
-------------------------------------------------
-- Fehlt QuelleAnmelden (eine aeltere Fassung von
-- Rahmen/Indikator.lua), laeuft diese Datei still durch -- wie
-- Module/Aggro.lua. Kein Fehler: dann gibt es die Quelle eben nicht.
local function Anmelden()
    local I = S.rahmen.indikator
    if type(I) ~= "table" or type(I.QuelleAnmelden) ~= "function" then
        return false
    end
    if angemeldet then return true end
    angemeldet = W.Gelingt(I.QuelleAnmelden, NAME, {
        beispiel = "",
        fuellen = Fuellen,
        -- KEINE EREIGNISSE: der Haken am Knopf frischt auf, wenn sich
        -- etwas aendert. Eine leere Liste und nicht nil -- so steht
        -- hier, dass es Absicht ist.
        ereignisse = {},
        arten = ARTEN,
        loesen = Loesen,
    })
    return angemeldet
end
M.Anmelden = Anmelden
M.NAME = NAME
M.ARTEN = ARTEN

Anmelden()

local lauscher = CreateFrame("Frame")
lauscher:RegisterEvent("PLAYER_LOGIN")
lauscher:SetScript("OnEvent", function() Anmelden() end)

-------------------------------------------------
-- Bericht: /sana hervorheben
-------------------------------------------------
function M.Bericht()
    local z = {}
    z[#z + 1] = "Quelle \"" .. NAME .. "\": "
        .. (angemeldet and "angemeldet" or "NICHT angemeldet")
    local arten = {}
    for art in pairs(ARTEN) do arten[#arten + 1] = art end
    table.sort(arten)
    z[#z + 1] = "  Arten: " .. table.concat(arten, "/")

    local n, drauf = 0, 0
    for knopf in pairs(K.alle or {}) do
        n = n + 1
        if type(knopf.zustand) == "table" and knopf.zustand.mouseover then
            drauf = drauf + 1
        end
    end
    z[#z + 1] = "  Knoepfe mit Haken: " .. n
        .. " | gerade unter der Maus: " .. drauf
    return z
end

return M
