--[[
Faehigkeitenbalken.

Zeigt auf dem Knopf, was die Einheit gerade wirkt -- Zauber ebenso wie
Faehigkeiten von Gegnern (der Wolf beisst, der Baer bruellt). Für den
Client ist beides dasselbe: UnitCastingInfo und UnitChannelInfo liefern
es gleich.

HERKUNFT. Die Zeitfuehrung dieser Datei stammt aus dem eigenen
Vorgänger (dort über f1.24.0 bis
f1.36.0 gewachsen). Uebernommen ist, was dort TEUER ERARBEITET wurde --
die Ereignisliste, der Waechter, der Engine-Weg, die Falle mit dem
geheimen Wahrheitswert. Nicht übernommen ist alles, was am Gerüst des Vorbilds hängt: der Vorgänger legt den Balken an JEDEM Unit-Knopf an und
schaltet ihn über "enabled", Sana legt ihn an, wenn ein Indikator ihn
verlangt.

NICHT UEBERNOMMEN: DIE MARKE "ENTZAUBERBARES".
Im Vorgänger sitzt oben rechts im Balken ein Zeichen, wenn die Einheit etwas
trägt, das man wegnehmen kann. Es liest knopf._debuffs_dispel -- die
eigene Rechnung des Vorbilds -- und für Gegner ledger, eine Aurenbuchfuehrung,
die über den Kampf hinweg mitzaehlt, weil die API dort wirft. Sana hat
beides bewusst nicht: die Frage "kann ich das wegnehmen?" beantwortet
hier Blizzards Filter im AuraContainer, und als Lua-Wert ist sie nicht
zu haben. Eine Marke, die raet, wäre schlimmer als keine.

================================================================
GEHEIME WERTE
================================================================
Name, Symbol, Anfang, Ende und "nicht unterbrechbar" können geheim
sein. Sie werden nur an Widgets weitergereicht: der Balken bekommt
Anfang und Ende als Bereich, sein Wert ist die Uhr -- gerechnet wird
nichts. Ob überhaupt gewirkt wird, fragt type(), nie eine
Wahrheitspruefung. Die Farbe für "nicht unterbrechbar" setzt
SetVertexColorFromBoolean, ohne den Wert zu lesen.

================================================================
ZEITFUEHRUNG
================================================================
Der Balken läuft über die Ereignisse UNIT_SPELLCAST_*, nicht über
eine Abfrage je Bild. Beim Einheitenwechsel werden sie einmal neu
angemeldet (RegisterUnitEvent); das ist ein Aufruf je Wechsel statt
zehn Abfragen je Sekunde und Knopf -- im Schlachtzug der Unterschied
zwischen 40 und 400 Aufrufen in der Sekunde.

Gefuellt wird er, wenn der Client es kann, vom Client selbst:
UnitCastingDuration/UnitChannelDuration liefern ein Dauer-Objekt, und
StatusBar:SetTimerDuration nimmt es entgegen -- auch wenn es geheim
ist. Die Engine zeichnet dann Bild für Bild, ohne Lua. Fehlt die
Funktion, greift der alte Weg: Anfang und Ende als Bereich, die Uhr als
Wert. Der bringt ein Problem mit, das der Engine-Weg nicht hat -- ein
StatusBar rechnet in einfacher Genauigkeit, und bei Zeitstempeln um
eine Milliarde Millisekunden ist die kleinste Stufe rund 60 ms. Der
Balken springt also.

Ein Waechter sieht einmal je Sekunde nach, ob überhaupt noch etwas
läuft. Er fängt verlorene Ereignisse ab, startet aber nie neu,
solange ein Lauf steht -- sonst setzte er den Engine-Balken jedesmal
zurück.

================================================================
KEIN SHOW, KEIN HIDE
================================================================
Der Balken hängt an knopf.flaeche/mitte/ueber und erbt damit den
Schutz des Knopfes: Show und Hide darauf sind im Kampf gesperrt, und
gesperrt heißt nicht "wirft", sondern "geschieht nicht". "Nichts zu
zeigen" ist darum Alpha 0 -- dieselbe Regel, nach der Module/Zustand
und Module/Aggro arbeiten. Der Rahmen selbst bleibt stehen, damit sein
OnUpdate weiterläuft; sonst käme der Balken nie wieder.

Die GEOMETRIE ist im Kampf ebenso gesperrt. Anlegen und Bemessen gehen
darum durch S.kern.kampf.Aufschieben, als EIN Block je Knopf.
]]
local _, S = ...
local M = {}
S.module.faehigkeiten = M

local K = S.rahmen.knopf
local I = S.rahmen.indikator
local W = S.kern.werte
local P = S.kern.pixel
local Kampf = S.kern.kampf

local NAME = "faehigkeiten"
M.NAME = NAME

-- Wie oft der Waechter nachsieht, und wie oft die Knöpfe abfragen,
-- die keine Ereignisse bekommen können.
local WAECHTER = 1.0
local ABFRAGE = 0.1

-- Welche Ereignisse einen Lauf BEGINNEN, und ob es ein Kanalzauber
-- ist. Alles andere aus der Liste heißt nur: nachsehen, ob noch etwas
-- läuft.
local BEGINNT = {
    ["UNIT_SPELLCAST_START"] = false,
    ["UNIT_SPELLCAST_DELAYED"] = false,
    ["UNIT_SPELLCAST_CHANNEL_START"] = true,
    ["UNIT_SPELLCAST_CHANNEL_UPDATE"] = true,
    -- AUFGELADENE ZAUBER (0.168.33) kommen wie ein Kanal: Blizzard
    -- liest sie über UnitChannelInfo (CastingBarFrame.lua:365-366).
    -- Dass es einer ist, sagt dort numEmpowerStages -- siehe Starten.
    ["UNIT_SPELLCAST_EMPOWER_START"] = true,
    ["UNIT_SPELLCAST_EMPOWER_UPDATE"] = true,
}

local EREIGNISSE = {
    "UNIT_SPELLCAST_START",
    "UNIT_SPELLCAST_DELAYED",
    "UNIT_SPELLCAST_CHANNEL_START",
    "UNIT_SPELLCAST_CHANNEL_UPDATE",
    "UNIT_SPELLCAST_STOP",
    "UNIT_SPELLCAST_CHANNEL_STOP",
    "UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_EMPOWER_START",
    "UNIT_SPELLCAST_EMPOWER_UPDATE",
    "UNIT_SPELLCAST_EMPOWER_STOP",
}

-- Nicht jeder Client kennt jedes Ereignis, und RegisterUnitEvent wirft
-- bei einem unbekannten. Einmal aussieben statt raten -- gefragt wird
-- Kern/Faehigkeiten, die eine Stelle, die den Client befragt.
local gueltige
local function Gueltige()
    if gueltige then return gueltige end
    gueltige = {}
    local Kann = S.kern.kann
    for _, e in ipairs(EREIGNISSE) do
        local gilt = true
        if type(Kann) == "table" and type(Kann.EreignisGilt) == "function" then
            gilt = Kann.EreignisGilt(e) and true or false
        end
        if gilt then gueltige[#gueltige + 1] = e end
    end
    return gueltige
end
M.Gueltige = Gueltige

-- Die Schriftgröße eines Balkens, wenn der Eintrag keine nennt. Der
-- Balken ist schmal; die Grundgroesse eines Schriftobjekts passt oft
-- nicht hinein, und ein Text, der oben und unten anstößt, sieht aus
-- wie ein Fehler. Zwei Drittel der Balkenhoehe, nach unten begrenzt.
local function Schriftmass(eintrag, hoehe)
    local eigen = W.Zahl(eintrag and eintrag.schriftGroesse) or 0
    if eigen > 0 then return eigen end
    local m = math.floor(hoehe * 0.66)
    if m < 6 then m = 6 end
    return m
end

local SCHRIFT_RUECKFALL = "GameFontHighlightSmall"

local function Farbe(eintrag, feld, vorgabe)
    local f = eintrag and eintrag[feld]
    if type(f) ~= "table" then return vorgabe end
    local r, g, b = f[1], f[2], f[3]
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
        return vorgabe
    end
    return {r, g, b, type(f[4]) == "number" and f[4] or 1}
end

local VORGABE_WIRKEN = {1, 0.7, 0, 1}
local VORGABE_KANAL = {0.3, 0.8, 0.3, 1}
local VORGABE_FEST = {0.6, 0.6, 0.65, 1}
local VORGABE_TEXT = {1, 1, 1, 1}

local function Jetzt() return GetTime() * 1000 end

-- DIE BALKENTEXTUR KOMMT VOM LEBENSBALKEN DESSELBEN RAHMENS.
--
-- Zwei Gründe. Erstens das Aussehen: zwei Balken auf einem Knopf,
-- der eine glatt und der andere gestreift, sehen nach Versehen aus --
-- die Textur gehört zum Aussehen des Rahmens und wird dort gestellt.
-- Zweitens die eine Wahrheit: seit 0.44.0 gibt Module/Leben sie als
-- M.Textur(rahmen) heraus, und das ist die einzige Stelle, die den
-- Vorgabepfad aus Kern/Aussehen mit der Einstellung des Rahmens
-- zusammenbringt. Vorher stand die Zeile viermal im Baum, und
-- Pruefung/gerippe_dry 5b hat bei jeder neuen Abschrift sofort
-- angeschlagen.
--
-- Geholt wird erst bei Bedarf, nicht beim Laden: sonst hängt diese
-- Datei an der Ladereihenfolge.
local function Balkentextur(rahmen)
    local L = S.module and S.module.leben
    if type(L) == "table" and type(L.Textur) == "function" then
        local pfad = W.Ruf(L.Textur, rahmen)
        if type(pfad) == "string" and pfad ~= "" then return pfad end
    end
    local A = S.kern.aussehen
    if type(A) == "table" and type(A.BALKEN_VORGABE) == "string" then
        return A.BALKEN_VORGABE
    end
    return nil
end
M.Balkentextur = Balkentextur

-------------------------------------------------
-- Die Einträge, die uns angehen
-------------------------------------------------
local function Vorlage()
    return S.kern.vorlage
end

local LEER = {}

local function Eintraege(rahmen)
    local V = Vorlage()
    if type(V) ~= "table" or type(V.Indikatoren) ~= "function" then
        return LEER
    end
    local liste = W.Ruf(V.Indikatoren, rahmen)
    if type(liste) ~= "table" then return LEER end
    local meine = {}
    for i = 1, #liste do
        local e = liste[i]
        if type(e) == "table" and e.art == NAME and e.an ~= false then
            meine[#meine + 1] = e
        end
    end
    return meine
end

local function Finden(rahmen, kennung)
    for _, e in ipairs(Eintraege(rahmen)) do
        if e.kennung == kennung then return e end
    end
    return nil
end

-------------------------------------------------
-- Anlegen
-------------------------------------------------
local balken = {}           -- knopf -> {kennung -> b}
M.balken = balken

local function Sichtbar(b, an)
    -- Alpha statt Show/Hide, siehe Dateikopf. Der Koerper trägt alles
    -- Sichtbare; der äußere Rahmen bleibt stehen und läuft weiter.
    W.Gelingt(b.koerper.SetAlpha, b.koerper, an and 1 or 0)
    b.sichtbar = an and true or false
end

-------------------------------------------------
-- AUFGELADENE ZAUBER: DIE STUFENMARKEN (0.168.33)
--
-- Verlangt: die Stufen aufgeladener Zauber ("wir deployen ja auch für
-- Midnight"). Ein Rufer hält die Taste, der Balken füllt sich, und an
-- festen Stellen beginnt die nächste Stufe -- dort sitzt bei Blizzard
-- ein Strich (CastingBarMixin:AddStages, CastingBarFrame.lua:1129-1187).
--
-- OHNE BREITENRECHNUNG. Blizzard rechnet Bildpunkte aus Stufendauer
-- und Balkenbreite; hier trägt je Marke ein unsichtbarer StatusBar
-- ("Lineal") den Anteil, und der Strich hängt am rechten Rand seiner
-- Fülltextur. So stimmt die Lage bei jeder Breite, und der Anteil
-- geht als Wert in ein Widget.
--
--   UnitEmpoweredStagePercentages(unit, includeHoldAtMaxTime)
--       -> Liste der Anteile, die Haltezeit als letzter Eintrag
--       (UnitDocumentation.lua:1174-1190)
--
-- Der Massstab steht nicht in der Doku (0..1 oder 0..100) -- darum
-- ist das Maximum des Lineals die SUMME aller Anteile. Summiert wird
-- nur, was lesbar ist: ist ein Anteil geheim, gibt es keine Marken,
-- und der Balken läuft trotzdem.
--
-- NICHT IM CLIENT GEPRUEFT.
-------------------------------------------------
local MARKEN_MAX = 6

local function MarkenAus(b)
    for _, m in ipairs(b.marken or {}) do
        W.Gelingt(m.strich.SetAlpha, m.strich, 0)
    end
end

local function Marke(b, i)
    b.marken = b.marken or {}
    if b.marken[i] then return b.marken[i] end
    local lineal = W.Ruf(CreateFrame, "StatusBar", nil, b.leiste)
    if type(lineal) ~= "table" then return nil end
    W.Gelingt(lineal.SetAllPoints, lineal, b.leiste)
    -- Eine Fülltextur braucht es, damit es einen rechten Rand gibt --
    -- zu sehen ist sie nicht.
    -- Der Pfad steht EINMAL, in Kern/Aussehen.lua.
    W.Gelingt(lineal.SetStatusBarTexture, lineal, S.kern.aussehen.WEISS)
    local fuell = W.Ruf(lineal.GetStatusBarTexture, lineal)
    if type(fuell) ~= "table" then return nil end
    W.Gelingt(fuell.SetAlpha, fuell, 0)
    local strich = W.Ruf(b.leiste.CreateTexture, b.leiste, nil, "OVERLAY")
    if type(strich) ~= "table" then return nil end
    W.Gelingt(strich.SetColorTexture, strich, 1, 1, 1, 0.85)
    W.Gelingt(strich.SetWidth, strich, 2)
    W.Gelingt(strich.SetPoint, strich, "TOP", fuell, "TOPRIGHT", 0, 0)
    W.Gelingt(strich.SetPoint, strich, "BOTTOM", fuell, "BOTTOMRIGHT", 0, 0)
    W.Gelingt(strich.SetAlpha, strich, 0)
    b.marken[i] = {lineal = lineal, strich = strich}
    return b.marken[i]
end

-- Die Marken für "stufen" Stufen stellen. Gibt die Zahl der gezeigten
-- zurück.
local function MarkenStellen(b, charakter, stufen)
    MarkenAus(b)
    if type(stufen) ~= "number" or stufen < 1 then return 0 end
    if type(_G.UnitEmpoweredStagePercentages) ~= "function" then return 0 end
    local ok, anteile = pcall(_G.UnitEmpoweredStagePercentages, charakter, true)
    if not ok or type(anteile) ~= "table" then return 0 end
    -- Die Grenzen: nach Stufe 1, nach Stufe 2 ... Die letzte Grenze
    -- ist der Beginn der Haltezeit.
    --
    -- ERST FRAGEN, DANN RECHNEN: ein pcall um die Summe finge den Wurf,
    -- aber angefasst wäre der Geheimwert trotzdem. Ist auch nur ein
    -- Anteil nicht lesbar, gibt es keine Marken.
    local grenzen, summe = {}, 0
    for i = 1, #anteile do
        local a = anteile[i]
        if not W.Lesbar(a) or type(a) ~= "number" then return 0 end
        summe = summe + a
        grenzen[i] = summe
    end
    if summe <= 0 then return 0 end
    local n = 0
    for i = 1, math.min(stufen, #grenzen - 1, MARKEN_MAX) do
        local m = Marke(b, i)
        if m then
            W.Gelingt(m.lineal.SetMinMaxValues, m.lineal, 0, summe)
            W.Gelingt(m.lineal.SetValue, m.lineal, grenzen[i])
            W.Gelingt(m.strich.SetAlpha, m.strich, 1)
            n = n + 1
        end
    end
    return n
end
M.MarkenStellen = MarkenStellen

local function Beenden(b)
    b.lauf = nil
    MarkenAus(b)
    Sichtbar(b, false)
end

local function BalkenAnlegen(knopf, eintrag)
    local eltern = I.EbeneZu(eintrag.ebene, knopf.flaeche, knopf.mitte,
        knopf.ueber)
    if not eltern then return nil end

    local b = CreateFrame("Frame", nil, eltern)
    b.knopf = knopf
    b.kennung = eintrag.kennung

    b.koerper = CreateFrame("Frame", nil, b)
    b.koerper:SetAllPoints(b)

    b.grund = b.koerper:CreateTexture(nil, "BACKGROUND")
    b.grund:SetAllPoints(b.koerper)
    b.grund:SetColorTexture(0, 0, 0, 0.6)

    b.symbol = b.koerper:CreateTexture(nil, "ARTWORK")
    -- Der uebliche Beschnitt gegen den Rand, den Blizzards Symbole
    -- mitbringen. Dieselben Zahlen wie im Vorgänger.
    b.symbol:SetTexCoord(0.12, 0.88, 0.12, 0.88)

    b.leiste = CreateFrame("StatusBar", nil, b.koerper)

    b.name = b.leiste:CreateFontString(nil, "OVERLAY")
    W.Gelingt(b.name.SetFontObject, b.name, SCHRIFT_RUECKFALL)
    b.name:SetJustifyH("LEFT")
    b.name:SetWordWrap(false)

    b.zeit = b.leiste:CreateFontString(nil, "OVERLAY")
    W.Gelingt(b.zeit.SetFontObject, b.zeit, SCHRIFT_RUECKFALL)
    b.zeit:SetJustifyH("RIGHT")
    b.zeit:SetWordWrap(false)

    Sichtbar(b, false)
    return b
end

-------------------------------------------------
-- Geometrie und Aussehen
--
-- Beides zusammen, weil beides von denselben zwei Zahlen abhängt: die
-- Höhe bestimmt das Symbolquadrat und die Schriftgröße.
--
-- DIE MASSE KOMMEN AUS I.BalkenMasse und werden hier nicht gerechnet.
-- Dieselbe Funktion bemisst das Abbild in der Designer-Vorschau; zwei
-- Rechnungen liefen auseinander, und der Griff laege neben dem Balken.
-------------------------------------------------
local function Geometrie(b, eintrag)
    local knopf = b.knopf
    local breite, hoehe = I.BalkenMasse(eintrag, knopf)

    -- DIE EIGENE TEXTUR GEHT VOR (0.76.0, Feld "wert" -- dasselbe
    -- Feld wie beim Lebensbalken und beim Symbol, Regel 11). Leer
    -- heisst wie bisher: die des Lebensbalkens desselben Rahmens.
    local pfad = eintrag and eintrag.wert
    if type(pfad) ~= "string" or pfad == "" then
        pfad = Balkentextur(knopf.rahmen)
    end
    if pfad then S.kern.aussehen.BalkenStellen(b.leiste, pfad) end

    b:ClearAllPoints()
    local anker = eintrag.anker
    if type(anker) ~= "string" then anker = "TOPLEFT" end
    P.Punkt(b, anker, knopf, anker, W.Zahl(eintrag.x) or 0,
        W.Zahl(eintrag.y) or 0)
    P.Groesse(b, breite, hoehe)

    b.leiste:ClearAllPoints()
    b.symbol:ClearAllPoints()
    if eintrag.senkrecht == true then
        -- SENKRECHT (0.94.0): das Symbol unten, so breit wie der
        -- Balken, die Leiste darüber, und sie füllt von unten.
        P.Punkt(b.symbol, "BOTTOMLEFT", b.koerper, "BOTTOMLEFT", 0, 0)
        P.Groesse(b.symbol, breite, breite)
        P.Punkt(b.leiste, "BOTTOMLEFT", b.symbol, "TOPLEFT", 0, 1)
        P.Punkt(b.leiste, "TOPRIGHT", b.koerper, "TOPRIGHT", 0, 0)
    else
        P.Punkt(b.symbol, "TOPLEFT", b.koerper, "TOPLEFT", 0, 0)
        P.Groesse(b.symbol, hoehe, hoehe)
        P.Punkt(b.leiste, "TOPLEFT", b.symbol, "TOPRIGHT", 1, 0)
        P.Punkt(b.leiste, "BOTTOMRIGHT", b.koerper, "BOTTOMRIGHT", 0, 0)
    end
    I.BalkenRichten(b.leiste, eintrag)
    -- Der Akzentrand (0.110.0) um das Ganze, Symbol eingeschlossen.
    I.Akzent(b, eintrag)

    local mass = Schriftmass(eintrag, hoehe)
    local schrift = eintrag.schrift
    for _, fs in ipairs({b.name, b.zeit}) do
        local gesetzt = false
        if type(schrift) == "string" and _G[schrift] then
            gesetzt = W.Gelingt(fs.SetFontObject, fs, schrift)
        end
        if not gesetzt then
            W.Gelingt(fs.SetFontObject, fs, SCHRIFT_RUECKFALL)
        end
        W.Gelingt(fs.SetFontHeight, fs, mass)
    end

    local t = Farbe(eintrag, "farbeText", VORGABE_TEXT)
    b.name:SetTextColor(t[1], t[2], t[3], t[4])
    b.zeit:SetTextColor(t[1], t[2], t[3], t[4])

    -- Die Laufzeit rechts, der Name daneben. Steht die Zeit nicht da,
    -- bekommt der Name den ganzen Platz.
    local zeitAn = eintrag.laufzeit ~= false
    b.zeitAn = zeitAn
    b.zeit:ClearAllPoints()
    b.name:ClearAllPoints()
    P.Punkt(b.zeit, "RIGHT", b.leiste, "RIGHT", -2, 0)
    P.Punkt(b.name, "LEFT", b.leiste, "LEFT", 2, 0)
    if zeitAn then
        P.Punkt(b.name, "RIGHT", b.zeit, "LEFT", -2, 0)
        W.Gelingt(b.zeit.SetAlpha, b.zeit, 1)
    else
        P.Punkt(b.name, "RIGHT", b.leiste, "RIGHT", -2, 0)
        -- Alpha und nicht Hide, siehe Dateikopf.
        W.Gelingt(b.zeit.SetAlpha, b.zeit, 0)
        b.zeit:SetText("")
    end

    b.eintrag = eintrag
    b.farbeWirken = Farbe(eintrag, "farbe", VORGABE_WIRKEN)
    b.farbeKanal = Farbe(eintrag, "farbeKanal", VORGABE_KANAL)
    b.farbeFest = Farbe(eintrag, "farbeFest", VORGABE_FEST)
    b.festAn = eintrag.unterbrechbar ~= false
end

-- Die Farbe des laufenden Zaubers setzen. Getrennt von Geometrie, weil
-- sie sich bei JEDEM Lauf ändert (Wirken oder Kanalisieren), die
-- Geometrie aber nur bei einer Einstellung.
--
-- KLASSEN- UND REAKTIONSFARBE, seit 0.55.0 -- UND NUR AUF "WIRKEN".
--
-- Dieser Balken hat DREI Farben, und sie sind keine Verzierung,
-- sondern eine ZUSTANDSANZEIGE: wirken, kanalisieren, nicht
-- unterbrechbar. Der Nutzer liest sie im Kampf ab, ohne den Namen zu
-- lesen. Eine Gesinnungs- oder Klassenfarbe über alle drei gelegt
-- machte aus drei Zuständen EINEN Farbton -- der Balken sähe beim
-- Kanalisieren aus wie beim Wirken und beim nicht unterbrechbaren
-- Zauber wie bei jedem anderen. Genau die Information, für die es die
-- drei Felder gibt, wäre weg. Darum trifft die Weiche nur die
-- GRUNDFARBE; farbeKanal und farbeFest bleiben, was der Nutzer
-- eingestellt hat. Er ist darüber unterrichtet.
local function Einfaerben(b, charakter)
    local kanal = b.lauf and b.lauf.kanal
    local grund = kanal and b.farbeKanal or b.farbeWirken

    -- GEHOLT, NICHT ABGESCHRIEBEN: I.BalkenFarbe ist dieselbe Weiche,
    -- die der Lebensbalken und I.Fuellen nehmen -- Klasse zuerst,
    -- Gesinnung als Rückfall. Sie gibt nil, wenn kein Haken sitzt oder
    -- keine Quelle greift; dann bleibt es bei der eingestellten Farbe.
    -- Module dürfen auf Rahmen/ zugreifen, umgekehrt nicht.
    --
    -- b.eintrag darf fehlen: Stellen läuft über Kern/Kampf.Aufschieben
    -- und kann im Kampf noch anstehen, während schon ein Zauber
    -- beginnt. Die Weiche prüft den Eintrag selbst und gibt dann nil.
    if not kanal then
        local fr, fg, fb = I.BalkenFarbe(b.eintrag, charakter)
        -- DAS ALPHA BLEIBT DAS DER EINGESTELLTEN FARBE. Die Weiche
        -- gibt bewusst nur drei Werte (Begründung in
        -- Rahmen/Indikator.lua bei Reaktionsfarbe: die Deckkraft steht
        -- im Eintrag, und zwei Stellen, die sie setzen, wären eine zu
        -- viel). Ohne grund[4] wäre ein halbdurchsichtiger Balken mit
        -- Haken plötzlich deckend.
        if fr then grund = {fr, fg, fb, grund[4]} end
    end

    local fest = b.lauf and b.lauf.fest
    local tex = b.leiste:GetStatusBarTexture()

    if b.festAn and not W.Nichts(fest) and tex and tex.SetVertexColorFromBoolean then
        -- "nicht unterbrechbar" kann geheim sein: der Client
        -- entscheidet über die Farbe, ohne dass der Wert gelesen wird.
        -- Die Grundfarbe muss dafür auf Weiß stehen -- die
        -- Scheitelfarbe MULTIPLIZIERT sie.
        b.leiste:SetStatusBarColor(1, 1, 1, 1)
        W.Gelingt(tex.SetVertexColorFromBoolean, tex, fest,
            CreateColor(b.farbeFest[1], b.farbeFest[2], b.farbeFest[3],
                b.farbeFest[4]),
            CreateColor(grund[1], grund[2], grund[3], grund[4]))
        return
    end

    if tex then W.Gelingt(tex.SetVertexColor, tex, 1, 1, 1, 1) end
    b.leiste:SetStatusBarColor(grund[1], grund[2], grund[3], grund[4])
end

-------------------------------------------------
-- Lesen und starten
-------------------------------------------------
-- NICHT W.Ruf: DAS GIBT NUR VIER WERTE ZURUECK (Kern/Werte.lua), und
-- gebraucht werden zehn -- das Ende steht an 5, "nicht unterbrechbar"
-- an 7 oder 8. Mit W.Ruf kam hier ein Zauber ohne Ende und ohne
-- Unterbrechbarkeit an, der Balken bekam SetMinMaxValues(1000, nil)
-- und stand still. Gefunden hat es faehigkeiten_dry, nicht das Auge.
--
-- Das pcall bleibt trotzdem: die Funktion kann auf einem Client
-- fehlen, und ein Aufruf auf nil wirft.
local function Lesen(charakter, kanal)
    local fn = kanal and UnitChannelInfo or UnitCastingInfo
    if type(fn) ~= "function" then return LEER end
    local ok, a, b2, c, d, e, f, g, h, i, j = pcall(fn, charakter)
    if not ok then return LEER end
    return {a, b2, c, d, e, f, g, h, i, j}
end

local function DauerObjekt(charakter, kanal, aufgeladen)
    local fn = kanal and UnitChannelDuration or UnitCastingDuration
    -- Aufgeladen: das Dauerobjekt MIT der Haltezeit am Ende -- wie
    -- Blizzards Balken, der sie auf das Ende aufschlägt
    -- (CastingBarFrame.lua:378-381). UnitEmpoweredChannelDuration,
    -- UnitDocumentation.lua:1139-1155.
    if aufgeladen and type(_G.UnitEmpoweredChannelDuration) == "function" then
        local ok, dauer = pcall(_G.UnitEmpoweredChannelDuration, charakter, true)
        if ok and type(dauer) ~= "nil" then return dauer end
    end
    if type(fn) ~= "function" then return nil end
    local ok, dauer = pcall(fn, charakter)
    if ok then return dauer end
    return nil
end

local function ZeitZeigen(b, jetzt)
    if not (b.lauf and b.zeitAn) then return end
    if W.Lesbar(b.lauf.ende) and type(b.lauf.ende) == "number" then
        b.zeit:SetFormattedText("%.1f",
            math.max(0, (b.lauf.ende - (jetzt or Jetzt())) / 1000))
        return
    end
    if type(b.lauf.dauer) ~= "nil" then
        local ok = pcall(function()
            b.zeit:SetFormattedText("%.1f",
                b.lauf.dauer:GetRemainingDuration())
        end)
        if ok then return end
        b.lauf.dauer = nil
    end
    b.zeit:SetText("")
end

-- "erzwingen" kommt von den Ereignissen: dort ist der Neubeginn
-- belegt. Die Abfrage dagegen sieht denselben Zauber immer wieder und
-- darf ihn nicht jedesmal neu aufsetzen -- ein zweiter
-- SetTimerDuration-Aufruf liesse den Balken von vorn anfangen.
local function Starten(b, charakter, kanal, erzwingen)
    local info = Lesen(charakter, kanal)
    if type(info[1]) == "nil" then return false end

    if not erzwingen and b.lauf and b.lauf.kanal == kanal
        and W.Lesbar(info[5]) and W.Lesbar(b.lauf.ende)
        and info[5] == b.lauf.ende then
        return true
    end

    -- "nicht unterbrechbar" steht beim Wirken an achter, beim
    -- Kanalisieren an siebter Stelle. Das Kurzschreiben
    -- "kanal and info[7] or info[8]" wertet info[7] als Wahrheitswert
    -- aus -- und der kann geheim sein, dann wirft es. Getroffen hat das
    -- im Vorgänger nur das Kanalisieren: beim Wirken ist kanal falsch, da
    -- wird info[7] gar nicht angefasst. So blieb der Balken bei
    -- Kanalzaubern leer (gemessen im Fehlerspeicher, 65 Mal in einer
    -- Sitzung). Hier wird nur zugewiesen, nicht geprüft.
    local fest
    if kanal then fest = info[7] else fest = info[8] end

    -- AUFGELADEN (0.168.33): die Zahl der Stufen steht beim Kanal an
    -- zehnter Stelle und ist NeverSecret (UnitDocumentation.lua:891);
    -- Blizzard fragt genau so (CastingBarFrame.lua:378). Trotzdem über
    -- W.Lesbar -- eine Doku ist kein Client.
    local stufen = 0
    if kanal and W.Lesbar(info[10]) and type(info[10]) == "number" then
        stufen = info[10]
    end
    local aufgeladen = stufen > 0

    b.lauf = {
        kanal = kanal,
        aufgeladen = aufgeladen,
        ende = info[5],
        dauer = DauerObjekt(charakter, kanal, aufgeladen),
        fest = fest,
        engine = false,
    }

    -- Kann der Client den Balken selbst führen, bekommt er das
    -- Dauer-Objekt und macht den Rest ohne uns. Es trägt seine
    -- Richtung in sich: UnitCastingDuration läuft vorwärts,
    -- UnitChannelDuration rueckwaerts -- deshalb hier kein
    -- SetReverseFill (so hält es auch Platynator, dessen Castbar auf
    -- diesem Weg läuft).
    if not W.Nichts(b.lauf.dauer) and b.leiste.SetTimerDuration then
        b.leiste:SetReverseFill(false)
        if pcall(b.leiste.SetTimerDuration, b.leiste, b.lauf.dauer) then
            b.lauf.engine = true
        end
    end
    if not b.lauf.engine then
        b.leiste:SetMinMaxValues(info[4], info[5])
        b.leiste:SetValue(Jetzt())
        -- Ein aufgeladener Zauber FUELLT sich, anders als ein Kanal
        -- (Blizzard: reverseChanneling, CastingBarFrame.lua:411-414).
        b.leiste:SetReverseFill((kanal and not aufgeladen) and true or false)
    end
    if aufgeladen then
        MarkenStellen(b, charakter, stufen)
    else
        MarkenAus(b)
    end

    b.name:SetText(info[1])
    b.symbol:SetTexture(info[3])
    -- DER CHARAKTER GEHT MIT: Einfaerben braucht ihn für die Weiche,
    -- und Starten ist die einzige Stelle, die einfärbt. Ihn stattdessen
    -- aus b.angemeldet zu holen wäre eine zweite Wahrheit -- bei den
    -- Zielrahmen ("targettarget") kommt der Aufruf aus der Abfrage und
    -- nicht aus einem Ereignis, und nur der Parameter ist dort
    -- sicher derselbe, den der Knopf gerade zeigt.
    Einfaerben(b, charakter)
    ZeitZeigen(b)
    Sichtbar(b, true)
    return true
end

local function Nachsehen(b, charakter, erzwingen)
    if not charakter then Beenden(b) return end
    if not Starten(b, charakter, false, erzwingen)
        and not Starten(b, charakter, true, erzwingen) then
        Beenden(b)
    end
end

-- Läuft überhaupt etwas? Billiger als Starten, und vor allem ohne
-- Nebenwirkung: der Waechter darf einen stehenden Lauf nicht neu
-- setzen.
local function LaeuftNoch(charakter)
    if type(Lesen(charakter, false)[1]) ~= "nil" then return true end
    return type(Lesen(charakter, true)[1]) ~= "nil"
end

-- Zusammengesetzte Einheiten -- "party1target", "targettarget" --
-- lassen sich nicht als Ereignisfilter verwenden; RegisterUnitEvent
-- nimmt sie zwar an, aber es kommt nichts an. Solche Knöpfe (die
-- Zielrahmen) fragen weiter zehnmal je Sekunde nach. "target" und
-- "focus" selbst sind echte Einheiten und bekommen ihre Ereignisse.
local function BrauchtAbfrage(charakter)
    if not charakter or charakter == "target" or charakter == "focus" then
        return false
    end
    return string.find(charakter, "target$") ~= nil
        or string.find(charakter, "focus$") ~= nil
end
M.BrauchtAbfrage = BrauchtAbfrage

-- Die Ereignisse hängen an einer Einheit. Wechselt sie --
-- Gruppenwechsel, Fahrzeug, ein Zielrahmen bekommt ein neues Ziel --,
-- werden sie einmal neu angemeldet und der laufende Zauber
-- nachgetragen; für den hat es kein Ereignis mehr gegeben.
local function Anmelden(b, charakter)
    if b.angemeldet == charakter then return end
    b.angemeldet = charakter
    b.abfrage = BrauchtAbfrage(charakter)
    b:UnregisterAllEvents()
    if not charakter then Beenden(b) return end
    if not b.abfrage then
        for _, e in ipairs(Gueltige()) do
            pcall(b.RegisterUnitEvent, b, e, charakter)
        end
    end
    Nachsehen(b, charakter)
end

local function Skripte(b)
    b:SetScript("OnEvent", function(_, ereignis, einheit)
        if einheit ~= b.angemeldet then return end
        local kanal = BEGINNT[ereignis]
        if kanal ~= nil then
            if not Starten(b, einheit, kanal, true) then
                Nachsehen(b, einheit)
            end
        else
            -- Ende, Unterbrechung, Fehlschlag: nachsehen statt blind
            -- beenden. Ein Fehlschlag kann den vorigen Zauber meinen,
            -- während schon der nächste läuft.
            Nachsehen(b, einheit)
        end
    end)

    b.seit = 0
    b:SetScript("OnUpdate", function(_, verstrichen)
        local knopf = b.knopf
        local charakter = knopf.zustand and knopf.zustand.charakter
        if not W.Lesbar(charakter) or type(charakter) ~= "string" then
            charakter = nil
        end
        if charakter ~= b.angemeldet then Anmelden(b, charakter) end
        if not charakter then return end

        if b.lauf then
            local jetzt = Jetzt()
            -- Führt der Client den Balken selbst, bleibt hier nur die
            -- Zahl.
            if not b.lauf.engine then
                b.leiste:SetValue(jetzt)
                if W.Lesbar(b.lauf.ende) and type(b.lauf.ende) == "number"
                    and jetzt >= b.lauf.ende then
                    -- Das Ende ist lesbar und erreicht -- Beleg genug.
                    Beenden(b)
                    return
                end
            end
            ZeitZeigen(b, jetzt)
        end

        b.seit = b.seit + verstrichen
        if b.seit < (b.abfrage and ABFRAGE or WAECHTER) then return end
        b.seit = 0

        -- Knöpfe mit Ereignissen brauchen hier nur einen Waechter für
        -- den seltenen verlorenen Fall; die Zielrahmen leben von dieser
        -- Abfrage. Beides läuft gleich: beenden, wenn nichts mehr
        -- läuft, sonst nachsehen -- ohne einen stehenden Lauf neu
        -- aufzusetzen.
        if not LaeuftNoch(charakter) then
            if b.lauf then Beenden(b) end
        else
            Nachsehen(b, charakter)
        end
    end)
end

-------------------------------------------------
-- Aufbauen: je Indikator ein Balken
--
-- Mehrfach ausfuehrbar. Ein Balken, der schon zur Kennung passt,
-- bleibt; ein Indikator, der verschwunden ist, wird stillgelegt.
-------------------------------------------------
local function Stilllegen(b)
    b:UnregisterAllEvents()
    b:SetScript("OnUpdate", nil)
    b.angemeldet = nil
    Beenden(b)
end

local function Aufbauen(knopf)
    local satz = balken[knopf]
    if not satz then
        satz = {}
        balken[knopf] = satz
        knopf.teile.faehigkeiten = satz
    end

    local liste = Eintraege(knopf.rahmen)
    local gewuenscht = {}
    for _, e in ipairs(liste) do gewuenscht[e.kennung] = true end

    for kennung, b in pairs(satz) do
        if not gewuenscht[kennung] then
            Stilllegen(b)
            satz[kennung] = nil
        end
    end

    local zahl = 0
    for _, e in ipairs(liste) do
        local b = satz[e.kennung]
        if not b then
            b = BalkenAnlegen(knopf, e)
            if b then
                satz[e.kennung] = b
                Skripte(b)
            end
        end
        if b then
            zahl = zahl + 1
            Geometrie(b, e)
            -- Die Einheit nachziehen: ein Balken, der nach dem Kampf
            -- entsteht, hat sie noch nicht gesehen.
            local charakter = knopf.zustand and knopf.zustand.charakter
            if W.Lesbar(charakter) and type(charakter) == "string" then
                Anmelden(b, charakter)
            end
        end
    end
    return zahl
end
M.Aufbauen = Aufbauen

-------------------------------------------------
-- Modulhaken
-------------------------------------------------
local function Schluessel(knopf)
    return "faehigkeiten:" .. tostring(knopf:GetName())
end

local function Anlegen(knopf)
    Kampf.Aufschieben(Schluessel(knopf), function()
        Aufbauen(knopf)
    end)
end

local function Auffrischen(knopf, charakter, was)
    -- Zuerst das Sieb: UNIT_HEALTH frischt alle Module auf, und zwar
    -- für jede Charakter in Sichtweite. Was uns nicht angeht, kostet
    -- hier nichts.
    if was ~= nil and was ~= NAME and was ~= "groesse"
        and was ~= "indikatoren" then
        return
    end

    local satz = balken[knopf]
    if not satz or not next(satz) then
        if #Eintraege(knopf.rahmen) == 0 then return end
        Anlegen(knopf)
        satz = balken[knopf]
        if not satz then return end
    end

    if was == "groesse" or was == "indikatoren" or was == NAME then
        Anlegen(knopf)
        return
    end

    if not W.Lesbar(charakter) or type(charakter) ~= "string" then return end
    for _, b in pairs(satz) do
        if b.angemeldet == charakter then
            -- DERSELBE TOKEN, VIELLEICHT EIN ANDERER DAHINTER (0.168.8,
            -- Revision Fund 3.7): ein Zielwechsel frischt voll auf, der
            -- Token bleibt "target". Anmelden kehrte dann sofort um,
            -- und der Zauber des alten Ziels stand bis zu einer
            -- Sekunde am neuen. Nachsehen fragt den Client.
            Nachsehen(b, charakter)
        else
            Anmelden(b, charakter)
        end
    end
end

K.ModulAnmelden(NAME, Anlegen, Auffrischen)

-------------------------------------------------
-- Die Quelle anmelden
--
-- Damit steht sie in I.QUELLEN, in V.FELDER (Kern/Vorlage.lua zieht
-- sie nach) und im Katalog des Designers. "arten" nennt genau EINE
-- Art: so bietet der Designer sie nur für "faehigkeiten" an, und
-- umgekehrt für "faehigkeiten" nur sie.
--
-- "fuellen" tut NICHTS, und das ist richtig: den Inhalt füllt der
-- Balken selbst aus seinen Ereignissen, und in der Vorschau des
-- Designers ist er ein Abbild (Rahmen/Indikator.lua).
--
-- KEINE "ereignisse": jeder Balken meldet seine acht selbst an, und
-- zwar GEFILTERT auf seine Einheit (RegisterUnitEvent). Ein
-- gemeinsamer Lauscher bekäme UNIT_SPELLCAST_START für jede Einheit
-- in Sichtweite und müsste ihn verteilen -- in einer Stadt ist das
-- der Unterschied zwischen 40 und einigen hundert Aufrufen je Sekunde.
-------------------------------------------------
-- DIE VORSCHAU DES DESIGNERS, seit 0.64.0 -- dieselbe Runde wie bei
-- Module/Lebensbalken, die Begruendung ganz steht dort.
--
-- HIER WAR DER SCHADEN KLEINER als beim Lebensbalken: I.Stellen setzt
-- der Fuellung schon eintrag.farbe, die EIGENE Farbe kam also an. Was
-- fehlte, war nur die Stufe darueber -- Klassen- und Gesinnungsfarbe.
-- Eine Sonde zeigte vor diesem Umbau 1/0/1 (die eingestellte Farbe)
-- statt der Klassenfarbe eines Priesters, obwohl der Haken sass.
--
-- DAS ALPHA BLEIBT DAS DER EINGESTELLTEN FARBE. Diese Datei hat das an
-- ihrer eigenen Weiche (Z. 373) schon so gehalten und Lebensbalken
-- deswegen einmal korrigiert; zwei Module an EINER Weiche duerfen
-- nicht zwei Antworten geben.
local function VorschauFuellen(teil, e, charakter)
    if type(teil) ~= "table" or not teil.fuellung then return end
    if type(e) ~= "table" then return end
    local r, g, b = I.BalkenFarbe(e, charakter)
    if not r then return end
    local f = type(e.farbe) == "table" and e.farbe or nil
    teil.fuellung:SetColorTexture(r, g, b, (f and f[4]) or 1)
end

local function AnmeldenQuelle()
    if type(I) ~= "table" or type(I.QuelleAnmelden) ~= "function" then
        return false
    end
    return I.QuelleAnmelden(NAME, {
        beispiel = "Wirken",
        arten = {[NAME] = true},
        fuellen = VorschauFuellen,
    }) and true or false
end
AnmeldenQuelle()

-------------------------------------------------
-- Bericht
-------------------------------------------------
function M.Bericht(rahmen)
    local zeilen = {}
    local function zeile(t) zeilen[#zeilen + 1] = t end

    local r = rahmen
    if type(r) ~= "string" or r == "" then
        local Sp = S.kern.speicher
        r = (type(Sp) == "table" and Sp.RAHMEN_VORGABE) or "gruppe"
    end

    local g = Gueltige()
    zeile("Gueltige Ereignisse: " .. #g .. " von " .. #EREIGNISSE)
    if #g < #EREIGNISSE then
        local fehlt = {}
        for _, e in ipairs(EREIGNISSE) do
            local da = false
            for _, h in ipairs(g) do if h == e then da = true end end
            if not da then fehlt[#fehlt + 1] = e end
        end
        zeile("  dieser Client kennt nicht: " .. table.concat(fehlt, ", "))
    end
    zeile("SetTimerDuration: "
        .. ((type(UnitCastingDuration) == "function") and "ja" or "nein")
        .. " -- nein heisst, der Balken rechnet selbst und springt")

    zeile("Rahmen: " .. tostring(r))
    local liste = Eintraege(r)
    zeile("Balken in der Vorlage: " .. #liste)
    for _, e in ipairs(liste) do
        local breite, hoehe = I.BalkenMasse(e, nil)
        zeile(string.format("  %s %s %s,%s  %sx%s%s",
            tostring(e.kennung), tostring(e.anker), tostring(e.x),
            tostring(e.y), tostring(breite), tostring(hoehe),
            (e.laufzeit == false) and "  [ohne Laufzeit]" or ""))
    end

    -- UND DIE GEBAUTEN. Die Zahl in der Vorlage sagt nur, was gewollt
    -- ist; ob ein Balken im Kampf nicht entstehen konnte, sieht man
    -- erst hier.
    local knoepfe, gesamt, laufend, stumm = 0, 0, 0, 0
    for _, satz in pairs(balken) do
        knoepfe = knoepfe + 1
        for _, b in pairs(satz) do
            gesamt = gesamt + 1
            if b.lauf then laufend = laufend + 1 end
            if b.abfrage then stumm = stumm + 1 end
        end
    end
    zeile("Gebaut: " .. gesamt .. " an " .. knoepfe .. " Knöpfen, "
        .. laufend .. " laufen gerade")
    zeile("  davon ohne Ereignisse (zusammengesetzte Einheit): " .. stumm)
    return zeilen
end
