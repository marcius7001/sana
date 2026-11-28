--[[
Ressourcenbalken: die Primärressource je Knopf, dazu eine
Klassenressourcenleiste nur für den Spieler.

Die Lage ist hier umgekehrt zum Lebensbalken, und das ist der ganze
Witz dieser Datei: Blizzard hat die Sekundärressourcen (Combopunkte,
Runen, Seelensplitter, Heilige Kraft, Chi, Arkane Ladungen, Essenz)
ausdrücklich aus den Geheimwerten herausgenommen, die
Primärressourcen aber NICHT. Ein Mana- oder Energiewert ist also
geheim, ein Combopunkt nicht.

Nur: darauf baut hier nichts. Eine Lockerung kann zurückgenommen
werden, und auf zwei Clients gleichzeitig will man nicht zweimal raten.
Darum läuft jeder Wert, den wir wirklich LESEN, durch
S.kern.werte -- und jeder Wert, den wir nur anzeigen, wird
durchgereicht: SetMinMaxValues und SetValue nehmen Geheimwerte an und
die Maschine rechnet die Füllung. Dann gibt es nichts zu lockern und
nichts zurückzunehmen.

Zwei Dinge, die daraus folgen und nicht offensichtlich sind:

  * Der Balkenwert ist nach SetValue nicht mehr rückzulesen
    (GetValue liefert einen Geheimwert). Es gibt hier also KEINEN
    Schattenvergleich "hat sich was geändert" -- wir setzen immer.
  * Diskrete Punkte brauchen keinen Vergleich. Jeder Punkt bekommt
    EINMAL seine Grenzen (i-1 .. i) und danach denselben rohen Wert;
    die Maschine klemmt jeden Balken auf leer oder voll. Lua erfährt
    nie, wie viele Punkte stehen.

ZWEI INDIKATORARTEN SEIT 0.53.0
---------------------------------------------------------------------
Bis 0.52.1 war der Balken eine EIGENSCHAFT DES RAHMENS: ein Abschnitt
"ressourcen" unter SanaDB["rahmen"][<rahmen>] mit fünf Feldern, eine
Lasche unter "Aussehen", und eine Lage, die festlag (unten, volle
Breite). Gewünscht war, ihn "als Indikator anzulegen und aus der
Kategorie Aussehen herauszulösen".

Jetzt sind es zwei Arten, und sie sind GETRENNT:

  ressourcen  der Primärbalken, einer je Knopf und Kennung
  punkte      die Klassenressourcenleiste, nur auf Einzelrahmen

Getrennt und nicht eine Art mit einem Haken: die Punkteleiste gehört
nicht unter den Balken, sie gehört dorthin, wo der Nutzer sie haben
will -- und wer zwei Dinge an zwei Stellen legen können soll, braucht
zwei Einträge mit je eigener Lage. Ein Haken hätte die eine an die
andere geheftet.

WAS DAS HEISST:

  * Lage, Ebene, Breite und Höhe kommen aus dem Indikatoreintrag.
    Gerechnet wird mit I.BalkenMasse und I.PunkteMasse -- denselben
    Funktionen, mit denen Rahmen/Indikator.lua das Abbild im Designer
    bemisst. Zwei Rechnungen wären zwei Wahrheiten, und der Griff
    läge neben dem, was im Spiel steht.
  * Es kann MEHRERE geben. Darum trägt knopf.teile.ressourcen (und
    .punkte) keinen Rahmen mehr, sondern einen Satz je Kennung --
    dasselbe, was Module/Faehigkeitenbalken.lua seit 0.43.0 tut.
  * KEINE WERKSVORGABE. Beide Arten stehen nur im Katalog des
    Designers; nach einem Neuladen steht nicht plötzlich auf jedem
    Knopf ein Balken, den niemand bestellt hat -- derselbe Grund wie
    beim Faehigkeitenbalken und bei der Kopfleiste.
  * Der Abschnitt "ressourcen" in SanaDB ist WEG, samt Lasche. Was
    davon bleibt, ist der Messbericht: /sana ressourcen.

Platz: der Lebensbalken füllt knopf.flaeche ganz aus. Ein Balken auf
derselben Fläche liegt fünf Ebenen darüber und deckt ihn dort zu, wo
er liegt -- statt Lebensbalken.lua anzufassen. Welche der drei Ebenen
es ist, sagt der Eintrag (I.EbeneZu).
]]
local _, S = ...

local K = S.rahmen.knopf
local I = S.rahmen.indikator
local P = S.kern.pixel
local W = S.kern.werte

local M = {}
S.module.ressourcen = M

-- Interpolation ist ein Enum, keine Dauer in Sekunden. Zur Laufzeit
-- fragen, nicht aus der Version schließen -- mit den belegten
-- Zahlenwerten als Rückfall.
local SOFORT = (Enum and Enum.StatusBarInterpolation
    and Enum.StatusBarInterpolation.Immediate) or 0
local GLATT = (Enum and Enum.StatusBarInterpolation
    and Enum.StatusBarInterpolation.ExponentialEaseOut) or 1

-- Die glatte Fläche. Der Pfad steht an EINER Stelle,
-- in Kern/Aussehen.lua.
local FUELLUNG = S.kern.aussehen.BALKEN_VORGABE

-- DIE TEXTUR AUS DEM EINTRAG (0.76.0, Feld "wert" -- dasselbe Feld
-- wie beim Lebensbalken, Regel 11). Leer heisst wie bisher: glatt.
local function Fuellung(eintrag)
    local pfad = eintrag and eintrag.wert
    if type(pfad) == "string" and pfad ~= "" then return pfad end
    return FUELLUNG
end
local TAKT = 0.1          -- Runentakt: zehnmal je Sekunde reicht
local MAX_PUNKTE = 12     -- Schutz: wer mehr meldet, kriegt keine Punkte

-- Nur die Typen, die als diskrete Punkte Sinn haben. Runen (5) fehlen
-- absichtlich -- die haben ihren eigenen Weg.
local PUNKTETYPEN = {
    { typ = 4,  token = "COMBO_POINTS" },
    { typ = 9,  token = "HOLY_POWER" },
    { typ = 12, token = "CHI" },
    { typ = 7,  token = "SOUL_SHARDS" },
    { typ = 16, token = "ARCANE_CHARGES" },
    { typ = 19, token = "ESSENCE" },
}

-- Für den Bericht: alles, was ein Spieler haben kann.
local ALLE_TYPEN = {
    { typ = 0,  token = "MANA" },
    { typ = 1,  token = "RAGE" },
    { typ = 2,  token = "FOCUS" },
    { typ = 3,  token = "ENERGY" },
    { typ = 4,  token = "COMBO_POINTS" },
    { typ = 5,  token = "RUNES" },
    { typ = 6,  token = "RUNIC_POWER" },
    { typ = 7,  token = "SOUL_SHARDS" },
    { typ = 8,  token = "LUNAR_POWER" },
    { typ = 9,  token = "HOLY_POWER" },
    { typ = 11, token = "MAELSTROM" },
    { typ = 12, token = "CHI" },
    { typ = 13, token = "INSANITY" },
    { typ = 16, token = "ARCANE_CHARGES" },
    { typ = 17, token = "FURY" },
    { typ = 18, token = "PAIN" },
    { typ = 19, token = "ESSENCE" },
}

-- Rückfall, wenn PowerBarColor fehlt -- und für ESSENCE, das dort
-- gar keinen Eintrag hat (Blizzard zeichnet Essenz mit Atlanten statt
-- mit einer flachen Farbe). Der Essenzton ist eigene Wahl.
local EIGENE_FARBEN = {
    MANA         = { r = 0.00, g = 0.35, b = 1.00 },
    RAGE         = { r = 1.00, g = 0.00, b = 0.00 },
    FOCUS        = { r = 1.00, g = 0.50, b = 0.25 },
    ENERGY       = { r = 1.00, g = 1.00, b = 0.00 },
    RUNIC_POWER  = { r = 0.00, g = 0.82, b = 1.00 },
    COMBO_POINTS = { r = 1.00, g = 0.96, b = 0.41 },
    RUNES        = { r = 0.50, g = 0.50, b = 0.50 },
    ESSENCE      = { r = 0.26, g = 0.72, b = 0.68 },
}

-- ALLE Knöpfe mit charakter == "player", nicht einer: in einer
-- Gruppe zeigen der Gruppenrahmen und der Spielerrahmen denselben
-- Token. Solange hier ein einzelner Knopf stand, bekam nur der
-- zuletzt gestellte die Punkteleiste (Kombopunkte, Runen) -- und der
-- andere behielt eine, die niemand mehr auffrischte. Die Begründung
-- für das Ganze steht in Rahmen/Knopf.lua.
local spielerKnoepfe = {}
-- OEFFENTLICH FUER DIE PRUEFUNG (0.72.3). Der Fehler, der in BugSack
-- stand, braucht eine Liste mit mehreren Eintraegen, von denen einer
-- den Charakter gewechselt hat -- und in die Liste kommt nur, wer
-- eine Klassenressourcenleiste hat. Ein Priester hat keine, also ist
-- der Fall ueber den normalen Weg gar nicht herzustellen.
--
-- Die Liste herauszugeben ist das kleinere Uebel gegenueber einer
-- Behauptung, die gruen bleibt, weil sie nie an den Fall kommt --
-- und genau so eine stand hier zuerst.
M.spielerKnoepfe = spielerKnoepfe

-------------------------------------------------
-- Die Einträge
--
-- Das Modul liest die VORLAGE des Rahmens und siebt auf seine zwei
-- Arten -- genau wie Module/Faehigkeitenbalken.lua. Es gibt keinen
-- eigenen Einstellungsabschnitt mehr und keine Vorgabentabelle: was
-- ein Balken ist, steht im Eintrag, und was ein Eintrag mitbringt,
-- wenn der Nutzer nichts sagt, steht an EINER Stelle -- in
-- V.NeuerEintrag.
--
-- SPÄT GEHOLT, nicht beim Laden: Kern/Vorlage.lua steht in der TOC
-- vor diesem Modul, aber auf diese Reihenfolge soll sich hier nichts
-- verlassen (Regel 5).
-------------------------------------------------
local NAME = "ressourcen"
local NAME_PUNKTE = "punkte"
local LEER = {}

local function Vorlage()
    return S.kern and S.kern.vorlage
end

local function Eintraege(rahmen, art)
    local V = Vorlage()
    if type(V) ~= "table" or type(V.Indikatoren) ~= "function" then
        return LEER
    end
    local liste = W.Ruf(V.Indikatoren, rahmen)
    if type(liste) ~= "table" then return LEER end
    local meine = {}
    for i = 1, #liste do
        local e = liste[i]
        if type(e) == "table" and e.art == art and e.an ~= false then
            meine[#meine + 1] = e
        end
    end
    return meine
end
M.Eintraege = Eintraege

-- Der Satz eines Knopfes, nach Kennung. Angelegt beim ersten Zugriff:
-- ein Knopf ohne Eintrag soll keine leere Tabelle mitschleppen, und
-- ein Knopf mit Eintrag soll nicht erst anderswo eine bekommen.
local function Satz(knopf, feld)
    local teile = knopf.teile
    local s = teile[feld]
    if type(s) ~= "table" then s = {} teile[feld] = s end
    return s
end

-- Die Kennung als Tabellenschlüssel. Ein Nutzerstring, nie geheim --
-- aber er kann fehlen, und nil als Schlüssel würde werfen.
local function Kennung(eintrag)
    local k = eintrag and eintrag.kennung
    return (type(k) == "string" and k ~= "") and k or nil
end

-------------------------------------------------
-- Farbe
--
-- Die Farbe hängt am TYP, nicht am Wert. UnitPowerType hat kein
-- Geheimprädikat, also ist hier nichts abzusichern ausser dem
-- MayReturnNothing -- und PowerBarColor sind gewöhnliche Zahlen.
-- Darum braucht es hier auch keine ColorCurve.
-------------------------------------------------
local function FarbeZu(token, typ)
    local tabelle = _G.PowerBarColor
    local info
    if type(tabelle) == "table" then
        -- Token zuerst: die Zahlenfächer von PowerBarColor sind
        -- Blizzards eigener Rückfall und stellenweise falsch
        -- (Fach 4 zeigt auf CHI, nicht auf COMBO_POINTS).
        if token then info = tabelle[token] end
        if not info and typ then info = tabelle[typ] end
    end
    -- STAGGER und SOUL_FRAGMENTS sind verschachtelt und haben kein .r
    if type(info) ~= "table" or type(info.r) ~= "number" then info = nil end
    if not info and token then info = EIGENE_FARBEN[token] end
    if not info then info = EIGENE_FARBEN.MANA end
    return info.r, info.g, info.b
end

-- Typ und Token der aktuell angezeigten Ressource, beides lesbar oder
-- nil. UnitPowerType darf nichts zurückgeben (MayReturnNothing).
local function TypVon(charakter)
    local typ, token = W.Ruf(UnitPowerType, charakter)
    if not W.Lesbar(token) or type(token) ~= "string" then token = nil end
    return W.Zahl(typ), token
end

-------------------------------------------------
-- Primärbalken
-------------------------------------------------
local function BalkenAnlegen(knopf, eintrag)
    -- Welche der drei Ebenen, sagt der Eintrag. I.EbeneZu ist die EINE
    -- Stelle, die aus dem Schlüssel einen Rahmen macht.
    local eltern = I.EbeneZu(eintrag and eintrag.ebene,
        knopf.flaeche, knopf.mitte, knopf.ueber)
    if not eltern then eltern = knopf.flaeche end

    local balken = CreateFrame("StatusBar", nil, eltern)
    balken:SetStatusBarTexture(FUELLUNG)
    balken:SetMinMaxValues(0, 1)
    balken:SetValue(0, SOFORT)
    -- Fünf Ebenen über dem Elternteil: liegt der Balken auf
    -- knopf.flaeche, ist der Lebensbalken ein Kind derselben Fläche
    -- und schon eine Ebene darüber. Wer ihn zudecken will, muss
    -- höher liegen.
    balken:SetFrameLevel(eltern:GetFrameLevel() + 5)

    local grund = balken:CreateTexture(nil, "BACKGROUND")
    grund:SetTexture(FUELLUNG)
    grund:SetAllPoints(balken)
    grund:SetVertexColor(0, 0, 0, 0.6)
    -- Gemerkt, damit MaskeStellen ihn findet: eine lokale Variable
    -- wäre für die Maske nicht erreichbar, und ein ungerundeter
    -- Grund schaut unter dem gerundeten Balken hervor.
    balken.sanaGrund = grund
    balken.knopf = knopf
    return balken
end

-- Lage und Maße aus dem Eintrag. GERECHNET WIRD IN I.BalkenMasse und
-- nicht hier: dieselbe Funktion bemisst das Abbild im Designer.
--
-- Verankert am KNOPF und nicht am Elternteil: die Ebene sagt, WORAUF
-- der Balken liegt, nicht WOGEGEN er gemessen wird -- sonst spränge
-- derselbe Eintrag beim Ebenenwechsel an eine andere Stelle.
local function BalkenGeometrie(balken, eintrag, knopf)
    local breite, hoehe = I.BalkenMasse(eintrag, knopf)
    local anker = eintrag and eintrag.anker
    if type(anker) ~= "string" then anker = "BOTTOMLEFT" end
    balken:ClearAllPoints()
    P.Punkt(balken, anker, knopf, anker,
        W.Zahl(eintrag and eintrag.x) or 0,
        W.Zahl(eintrag and eintrag.y) or 0)
    P.Groesse(balken, breite, hoehe)
    I.BalkenRichten(balken, eintrag)
    -- Hier und nicht beim Anlegen: die Geometrie laeuft bei jedem
    -- Stellen, das Anlegen einmal -- eine geaenderte Textur kaeme
    -- sonst erst nach dem Neuladen an.
    S.kern.aussehen.BalkenStellen(balken, Fuellung(eintrag))
    -- Der Akzentrand (0.110.0), siehe Rahmen/Indikator.Akzent.
    I.Akzent(balken, eintrag)
    balken.eintrag = eintrag
    balken:Show()
end

-- KLASSEN- UND REAKTIONSFARBE UEBERSCHREIBEN DIE KRAFTART, seit 0.55.0.
--
-- Ohne Haken bleibt alles, wie es war: die Farbe hängt am Typ. Sitzt
-- einer der beiden Haken, gewinnt die Einheitenfarbe -- hier ist das
-- ein TAUSCH und kein Verlust wie beim Faehigkeitenbalken: dieser
-- Balken hat genau EINE Farbe, es gibt also keinen zweiten Zustand,
-- den sie noch von einem ersten unterscheiden müsste. Verloren geht
-- allein "welche Kraftart" -- und das ist genau die Auskunft, die der
-- Nutzer mit dem Haken hergibt.
--
-- JE BALKEN GEFRAGT UND NICHT EINMAL FUER DEN KNOPF: ein Knopf kann
-- mehrere Einträge dieser Art tragen (ein Satz je Kennung, siehe
-- Dateikopf), und die Haken stehen im EINTRAG. Einmal vor der
-- Schleife gefragt, hätte der erste Eintrag die Farbe aller Balken
-- bestimmt.
--
-- Die Typfarbe wird trotzdem immer geholt: sie ist der Rückfall für
-- jeden Balken, dessen Weiche nil gibt, und TypVon/FarbeZu kosten
-- einen Aufruf ohne Nebenwirkung.
-- DIE EIGENE FARBE DES PRIMAERBALKENS (0.108.0). Verlangt: "für die
-- Ressourcenleiste eine freie Farbwahl". Dieselben zwei Felder wie
-- bei der Punkteleiste seit 0.92.0 (Regel 11): "eigenfarbe" schaltet,
-- "farbe" trägt sie. Ohne den Schalter färbt weiter der Ressourcentyp
-- -- jeder Eintrag trägt eine Farbe, die Vorgabe ist Weiß, und ohne
-- Schalter wäre jeder bestehende Balken nach dem Update weiß.
-- Rückgabe r, g, b, a oder nil.
function M.Eigenfarbe(e)
    if type(e) ~= "table" or e.eigenfarbe ~= true
        or type(e.farbe) ~= "table" then return nil end
    local f = e.farbe
    return W.Zahl(f[1]) or 1, W.Zahl(f[2]) or 1, W.Zahl(f[3]) or 1,
        W.Zahl(f[4]) or 1
end

-- DIE ALTERNATIVE KRAFT (0.168.30): die Sonderleiste mancher
-- Bosskämpfe. Blizzards Gruppenrahmen zeigt sie AN DER STELLE der
-- gewöhnlichen Ressource, und genau die Regel steht hier
-- (CompactUnitFrame.lua:741-748, CompactUnitFrame_GetDisplayedPowerID):
--   barInfo and barInfo.showOnRaid and (UnitInParty or UnitInRaid)
-- GetUnitPowerBarInfo darf nichts zurückgeben (UnitDocumentation.lua
-- :213-215, MayReturnNothing) -- das ist der gewöhnliche Fall. Der
-- Typ ist ALTERNATE_POWER_INDEX = 10 (UnitPowerBarAlt.lua:1), die
-- Farbe Blizzards 0.7/0.7/0.6 (CompactUnitFrame.lua:773-775). Sie
-- geht VOR Klassen- und Eigenfarbe: der Balken zeigt dann etwas
-- anderes als sonst, und das soll man sehen.
-- NICHT IM CLIENT GEMESSEN.
local ALTERNATIV = 10
local ALT_FARBE = {0.7, 0.7, 0.6}
local function Alternativ(charakter)
    local info = W.Ruf(_G.GetUnitPowerBarInfo, charakter)
    if type(info) ~= "table" then return false end
    if not W.Bool(info.showOnRaid, false) then return false end
    return W.Bool(W.Ruf(_G.UnitInParty, charakter), false)
        or W.Bool(W.Ruf(_G.UnitInRaid, charakter), false)
end
M.Alternativ = Alternativ

local function BalkenFarbe(knopf, charakter)
    local satz = knopf.teile[NAME]
    if type(satz) ~= "table" then return end
    if Alternativ(charakter) then
        for _, balken in pairs(satz) do
            balken:SetStatusBarColor(ALT_FARBE[1], ALT_FARBE[2], ALT_FARBE[3])
        end
        return
    end
    local typ, token = TypVon(charakter)
    local r, g, b = FarbeZu(token, typ)
    for _, balken in pairs(satz) do
        -- GEHOLT, NICHT ABGESCHRIEBEN: I.BalkenFarbe ist dieselbe
        -- Weiche, die Lebens- und Faehigkeitenbalken nehmen -- Klasse
        -- zuerst, Gesinnung als Rückfall. Module dürfen auf Rahmen/
        -- zugreifen, umgekehrt nicht.
        local er, eg, eb = I.BalkenFarbe(balken.eintrag, charakter)
        -- Reihenfolge wie bei den Punkten (M.PunktFarbe): Klasse und
        -- Gesinnung, dann die eigene Farbe, dann der Ressourcentyp.
        local fr, fg, fb, fa = M.Eigenfarbe(balken.eintrag)
        if er then
            balken:SetStatusBarColor(er, eg, eb)
        elseif fr then
            balken:SetStatusBarColor(fr, fg, fb, fa)
        else
            balken:SetStatusBarColor(r, g, b)
        end
    end
end

local function BalkenWert(knopf, charakter)
    local satz = knopf.teile[NAME]
    if type(satz) ~= "table" then return end
    -- Ohne powerType nimmt die API die gerade angezeigte Ressource.
    -- Beide Werte dürfen geheim sein: nicht vergleichen, nicht
    -- rechnen, nur weiterreichen -- und darum EINMAL fragen und an
    -- alle Balken desselben Knopfes geben.
    -- Mit alternativer Kraft deren Typ (0.168.30), sonst weiter nil.
    local typ = Alternativ(charakter) and ALTERNATIV or nil
    local max = UnitPowerMax(charakter, typ)
    local wert = UnitPower(charakter, typ)
    -- Tot oder Geist: leer (0.157.1). Angestoßen vom Lebenslauscher.
    if W.Tot(charakter) then wert = 0 end
    for _, balken in pairs(satz) do
        balken:SetMinMaxValues(0, max)
        balken:SetValue(wert, GLATT)
    end
end

-------------------------------------------------
-- Klassenressourcenleiste -- nur für "player"
-------------------------------------------------
local function LeisteAnlegen(knopf, eintrag)
    -- Für Gruppenrahmen ist eine Punkteleiste sinnlos und teuer: in
    -- einem 25er-Schlachtzug wären das 25 Leisten, von denen höchstens
    -- eine je etwas zeigt.
    --
    -- Gefragt wird der RAHMEN und nicht mehr knopf.art (das gab es bis
    -- 0.9.3): seit die Vorlagen je Rahmen liegen, nennt "charakter"
    -- keine Vorlage mehr, und ein zweites Feld, das nur diese eine
    -- Frage beantwortet, ist eins zu viel. Sp.IstEinzel steht dort, wo
    -- die Liste der Rahmen steht.
    --
    -- Fehlt Kern/Speicher.lua, wird NICHTS angelegt: eine Leiste an
    -- jedem Schlachtzugsknopf wäre der teurere der beiden Fehler.
    local Sp = S.kern.speicher
    if type(Sp) ~= "table" or type(Sp.IstEinzel) ~= "function" then return nil end
    if not Sp.IstEinzel(knopf.rahmen) then return nil end

    local eltern = I.EbeneZu(eintrag and eintrag.ebene,
        knopf.flaeche, knopf.mitte, knopf.ueber)
    if not eltern then eltern = knopf.flaeche end

    local leiste = CreateFrame("Frame", nil, eltern)
    leiste:SetFrameLevel(eltern:GetFrameLevel() + 6)
    leiste:EnableMouse(false)
    leiste.punkte = {}
    leiste.anzahl = 0
    leiste.knopf = knopf
    return leiste
end

-- Hat der Spieler diesen Typ? UnitPowerMax ist für "player" nicht
-- geheim und liefert bei einem unbenutzten Typ eine nicht-geheime 0.
-- Werte trotzdem durch W.Zahl: fällt die Lockerung, kommt nil statt
-- eines Fehlers, und die Leiste bleibt einfach leer.
local function MaxVon(typ)
    return W.Zahl(W.Ruf(UnitPowerMax, "player", typ))
end

-- BRAUCHT DIE KLASSE DIESE PUNKTE GERADE? (0.94.3)
--
-- Verlangt: "die Klassenressource soll nur am Unitframe sichtbar sein,
-- wenn die Klasse das benötigt". Für alle Typen außer den Combopunkten
-- sagt das schon UnitPowerMax -- wer den Typ nicht hat, bekommt 0.
--
-- COMBOPUNKTE SIND DIE AUSNAHME: der Client meldet sie auch dort mit
-- einem Höchstwert, wo niemand sie benutzt. Blizzard zeigt sie darum
-- nach der KLASSE, und Sana hält sich an dieselben zwei Leisten:
--
--   Schurke   immer            (RogueComboPointBar.lua)
--   Druide    nur mit Energie  (DruidComboPointBar.lua:3-11:
--                               showBar = powerType == Energy) --
--                               also in Katzengestalt
--
-- Jede andere Klasse hat bei Blizzard keine Combopunktleiste.
--
-- IM ZWEIFEL ZEIGEN: ist die Klasse nicht lesbar, gilt die alte Regel
-- (UnitPowerMax allein) -- eine fehlende Leiste beim Schurken wäre der
-- teurere Fehler.
local COMBO, ENERGIE = 4, 3
local function Gebraucht(typ)
    if typ ~= COMBO then return true end
    local klasse = W.Ruf(UnitClassBase, "player")
    if not W.Lesbar(klasse) or type(klasse) ~= "string" then return true end
    if klasse == "ROGUE" then return true end
    if klasse == "DRUID" then
        local kraft = W.Zahl(W.Ruf(UnitPowerType, "player"))
        if kraft == nil then return true end
        return kraft == ENERGIE
    end
    return false
end
M.Gebraucht = Gebraucht

local function WelchePunkte()
    for i = 1, #PUNKTETYPEN do
        local eintrag = PUNKTETYPEN[i]
        local max = MaxVon(eintrag.typ)
        if max and max > 0 and max <= MAX_PUNKTE
            and Gebraucht(eintrag.typ) then
            return eintrag.typ, eintrag.token, max
        end
    end
    return nil, nil, 0
end

local function LeisteEinrichten(leiste)
    if not leiste then return end

    local max5 = S.kern.kann.runen and MaxVon(5) or nil
    local runen = (max5 and max5 > 0) and true or false

    local typ, token, anzahl, teiler
    if runen then
        typ, token, anzahl, teiler = 5, "RUNES", 6, 1
    else
        typ, token, anzahl = WelchePunkte()
        -- Teilressource (Zerstörungs-Splitter): UnitPowerDisplayMod
        -- hat kein Geheimprädikat, ist also eine gewöhnliche Zahl.
        -- Mit ihr spannen wir die Grenzen auf den unmodifizierten
        -- Bereich -- dann rechnet die Maschine das Bruchstück aus und
        -- wir teilen nichts.
        teiler = typ and (W.Zahl(W.Ruf(UnitPowerDisplayMod, typ)) or 1) or 1
        if teiler < 1 then teiler = 1 end
    end

    leiste.typ, leiste.token, leiste.anzahl = typ, token, anzahl
    leiste.teiler, leiste.runen = teiler, runen

    local r, g, b = FarbeZu(token, typ)
    -- Die Farbe des Ressourcentyps, gemerkt: LeisteStellen färbt nach
    -- einer Änderung am Eintrag neu und braucht sie als Rückfall.
    leiste.farbeGrund = {r, g, b}

    -- DIESELBE WEICHE WIE BEIM PRIMAERBALKEN, und zwar aus demselben
    -- Grund: eine Punkteleiste hat EINEN Farbton für alle Punkte, und
    -- der unterscheidet keine zwei Zustände -- ihn gegen die
    -- Einheitenfarbe zu tauschen nimmt nichts weg. Es gibt immer nur
    -- EINE Punktart auf einmal (Runen ODER Combopunkte ODER Chi, siehe
    -- LeisteEinrichten oben), die Typfarbe sagt also auch nicht, welche
    -- von mehreren man ansieht. Zwei Arten mit zwei Regeln wären
    -- außerdem ein Haken, der an einer Stelle wirkt und an der
    -- Nachbarstelle nicht -- der teuerste Fehler, den ein Bedienelement
    -- machen kann.
    --
    -- "player" FEST UND NICHT DURCHGEREICHT: diese Leiste gibt es nur
    -- auf Einzelrahmen (LeisteAnlegen) und LeistenDurch legt sie
    -- schlafen, sobald der Knopf jemand anderen zeigt. Die ganze
    -- Funktion fragt schon so (MaxVon, UnitPowerDisplayMod), und ein
    -- zweiter Weg zum selben Token wäre eine zweite Wahrheit.
    --
    -- DAMIT TUT HIER DER HAKEN "REAKTIONSFARBE" ALLEIN FAST NICHTS:
    -- die Gesinnung des Spielers zu sich selbst ist immer dieselbe.
    -- Das ist kein Grund, ihn für diese Art zu sperren -- die Weiche
    -- nimmt die Klasse zuerst und gibt sonst nil, die Reihenfolge
    -- regelt es also von selbst, und ein Haken, der bei einer Art
    -- fehlt, kostet mehr Erklärung als er spart.
    local alpha
    r, g, b, alpha = M.PunktFarbe(leiste.eintrag, "player", r, g, b)

    for i = 1, anzahl do
        local punkt = leiste.punkte[i]
        if not punkt then
            punkt = CreateFrame("StatusBar", nil, leiste)
            punkt:SetStatusBarTexture(FUELLUNG)
            local grund = punkt:CreateTexture(nil, "BACKGROUND")
            grund:SetTexture(FUELLUNG)
            grund:SetAllPoints(punkt)
            grund:SetVertexColor(0, 0, 0, 0.6)
            punkt.sanaGrund = grund
            leiste.punkte[i] = punkt
        end
        -- Die Grenzen stehen hier EINMAL. Danach bekommt jeder Punkt
        -- denselben rohen Wert und die Maschine klemmt ihn auf leer
        -- oder voll -- genau darum kommt in LeisteWert kein Vergleich
        -- vor. Runen füllen sich einzeln, die brauchen 0..1.
        if runen then
            punkt:SetMinMaxValues(0, 1)
        else
            punkt:SetMinMaxValues((i - 1) * teiler, i * teiler)
        end
        punkt:SetStatusBarColor(r, g, b, alpha)
        punkt:Show()
    end
    -- ipairs bricht am ersten nil ab, # ist hier richtig: die Tabelle
    -- hat keine Lücken, sie ist nur manchmal länger als anzahl.
    for i = anzahl + 1, #leiste.punkte do
        leiste.punkte[i]:Hide()
    end

    leiste:SetScript("OnUpdate", runen and leiste._takt or nil)
end

-- DIE KREISMASKE EINES PUNKTES (0.92.0).
--
-- EINE Maske je Punkt, an seinem GRUND: der liegt über den ganzen
-- Punkt (SetAllPoints), die Füllung dagegen wächst bei Runen mit dem
-- Wert -- eine Maske an der Füllung wäre ein Kreis, der mitwächst.
-- Dieselbe Maske hängt darum zusätzlich an der Füllung; dann schneidet
-- ein fester Kreis beide, und eine halb gefüllte Rune ist ein halb
-- gefüllter Kreis.
--
-- Blizzards Kreismaske über A.Teilmaske("rund") -- bei jeder Größe ein
-- Kreis (Begründung dort). Kann der Client nicht runden, gibt
-- A.Teilmaske nil und der Punkt bleibt eckig.
local function PunktRunden(punkt, rund)
    local grund = punkt.sanaGrund
    if not grund then return end
    local A = S.kern.aussehen
    if not rund then
        local m = grund._sanaTeilmaske
        if not m then return end
        m:Ab()
        local f = punkt._sanaRundFuellung
        if f then
            W.Gelingt(f.RemoveMaskTexture, f, m.maske)
            punkt._sanaRundFuellung = nil
        end
        return
    end
    local m = A.Teilmaske(grund, "rund", 0)
    if not m then return end
    m:An()
    local f = W.Ruf(punkt.GetStatusBarTexture, punkt)
    if f and punkt._sanaRundFuellung ~= f then
        if W.Gelingt(f.AddMaskTexture, f, m.maske) then
            punkt._sanaRundFuellung = f
        end
    end
end

-- DIE FARBE EINER PUNKTELEISTE, an EINER Stelle für Spiel und
-- Vorschau. Reihenfolge wie überall: Klasse, Gesinnung -- dann die
-- eigene Farbe (0.92.0), und erst wenn nichts davon gilt, die Farbe
-- des Ressourcentyps (r, g, b, hereingereicht).
function M.PunktFarbe(e, charakter, r, g, b)
    local kr, kg, kb = I.BalkenFarbe(e, charakter)
    if kr then return kr, kg, kb, 1 end
    if type(e) == "table" and e.eigenfarbe == true
        and type(e.farbe) == "table" then
        local f = e.farbe
        return W.Zahl(f[1]) or 1, W.Zahl(f[2]) or 1, W.Zahl(f[3]) or 1,
            W.Zahl(f[4]) or 1
    end
    return r, g, b, 1
end

-- Lage, Maße und Verteilung aus dem Eintrag.
--
-- GERECHNET WIRD IN I.PunkteMasse und nicht hier -- dieselbe Funktion
-- verteilt die fünf Kästchen des Abbilds im Designer. Sie bekommt
-- die ECHTE Punktzahl mit: wie viele es sind, weiß erst
-- LeisteEinrichten, und fünf Combopunkte verteilen sich anders als
-- sechs Runen.
--
-- Hat die Klasse gar keine Punkte (leiste.anzahl == 0), bleibt die
-- Leiste versteckt. Das ist KEINE Einstellung mehr, sondern eine
-- Tatsache über die Klasse -- wer keine Punkte hat, soll keinen
-- leeren Streifen sehen.
local function LeisteStellen(leiste, eintrag, knopf)
    if not leiste then return end
    if leiste.anzahl == 0 then
        leiste:Hide()
        return
    end

    local n = leiste.anzahl
    local lage = I.PunkteLage(eintrag, knopf, n)

    local anker = eintrag and eintrag.anker
    if type(anker) ~= "string" then anker = "BOTTOMLEFT" end
    leiste:ClearAllPoints()
    P.Punkt(leiste, anker, knopf, anker,
        W.Zahl(eintrag and eintrag.x) or 0,
        W.Zahl(eintrag and eintrag.y) or 0)
    P.Groesse(leiste, lage.breite, lage.hoehe)

    -- Rund, senkrecht, Schritt und Füllrichtung kommen aus
    -- I.PunkteLage (dort die Begründung).
    local rund = eintrag and eintrag.punkteRund == true
    local richtung = lage.fuellt
    for i = 1, n do
        local punkt = leiste.punkte[i]
        punkt:ClearAllPoints()
        P.Punkt(punkt, "BOTTOMLEFT", leiste, "BOTTOMLEFT",
            (i - 1) * lage.sx, (i - 1) * lage.sy)
        P.Groesse(punkt, lage.pb, lage.ph)
        W.Gelingt(punkt.SetOrientation, punkt, richtung)
        S.kern.aussehen.BalkenStellen(punkt, Fuellung(eintrag))
        PunktRunden(punkt, rund)
    end
    -- Die Farbe hängt am Eintrag, und der kann sich geändert haben
    -- (eigene Farbe an oder aus): neu färben, was schon steht.
    leiste.eintrag = eintrag
    if leiste.farbeGrund then
        local g = leiste.farbeGrund
        local r, gg, b, a = M.PunktFarbe(eintrag, "player", g[1], g[2], g[3])
        for i = 1, n do
            leiste.punkte[i]:SetStatusBarColor(r, gg, b, a)
        end
    end
    -- Der Akzentrand (0.110.0) um die ganze Punkteleiste.
    I.Akzent(leiste, eintrag)
    leiste:Show()
end

local function LeisteWert(leiste)
    if not leiste then return end
    local n = leiste.anzahl
    if n == 0 then return end

    if leiste.runen then
        -- Die Nutzlast von RUNE_POWER_UPDATE und RUNE_TYPE_UPDATE ist
        -- geheim (SecretPayloads). Darum wird sie nicht angesehen,
        -- sondern hier neu gefragt: GetRuneCooldown hat kein
        -- Geheimprädikat. MayReturnNothing hat es aber, also durch
        -- W.Zahl und W.Bool.
        local jetzt = GetTime()
        for i = 1, n do
            local start, dauer, fertig = W.Ruf(GetRuneCooldown, i)
            local punkt = leiste.punkte[i]
            if W.Bool(fertig, false) then
                punkt:SetValue(1, SOFORT)
            else
                start, dauer = W.Zahl(start), W.Zahl(dauer)
                if start and dauer and dauer > 0 then
                    punkt:SetValue((jetzt - start) / dauer, SOFORT)
                else
                    punkt:SetValue(0, SOFORT)
                end
            end
        end
        return
    end

    -- Ein Wert für alle Punkte, roh durchgereicht. "unmodified"
    -- passt zu den Grenzen aus LeisteEinrichten.
    local wert = UnitPower("player", leiste.typ, true)
    for i = 1, n do
        leiste.punkte[i]:SetValue(wert, SOFORT)
    end
end

-------------------------------------------------
-- Aufbauen: aus Einträgen werden Balken und Leisten
--
-- MEHRFACH AUSFÜHRBAR. Gerufen wird es beim Anlegen des Knopfes und
-- nach jeder Änderung an der Vorlage; was schon steht, bleibt stehen,
-- was verschwunden ist, wird stillgelegt. Ein Rahmen lässt sich in
-- WoW nicht löschen -- wer ihn wegwirft, hat ihn beim nächsten Mal
-- doppelt.
-------------------------------------------------
local function Stilllegen(teil)
    if not teil then return end
    W.Gelingt(teil.SetScript, teil, "OnUpdate", nil)
    W.Gelingt(teil.Hide, teil)
end

local function Aufbauen(knopf)
    local satzB = Satz(knopf, NAME)
    local satzP = Satz(knopf, NAME_PUNKTE)

    local eintraegeB = Eintraege(knopf.rahmen, NAME)
    local eintraegeP = Eintraege(knopf.rahmen, NAME_PUNKTE)

    -- Was nicht mehr in der Vorlage steht, verschwindet. Erst
    -- sammeln, dann stilllegen: pairs während des Schreibens ist in
    -- Lua nicht verlassen.
    local daB, daP = {}, {}
    for _, e in ipairs(eintraegeB) do
        local k = Kennung(e)
        if k then daB[k] = true end
    end
    for _, e in ipairs(eintraegeP) do
        local k = Kennung(e)
        if k then daP[k] = true end
    end
    for kennung, balken in pairs(satzB) do
        if not daB[kennung] then Stilllegen(balken) end
    end
    for kennung, leiste in pairs(satzP) do
        if not daP[kennung] then Stilllegen(leiste) end
    end

    for _, e in ipairs(eintraegeB) do
        local kennung = Kennung(e)
        if kennung then
            local balken = satzB[kennung]
            if not balken then
                balken = BalkenAnlegen(knopf, e)
                satzB[kennung] = balken
            end
            BalkenGeometrie(balken, e, knopf)
        end
    end

    for _, e in ipairs(eintraegeP) do
        local kennung = Kennung(e)
        if kennung and satzP[kennung] then
            -- DEN EINTRAG IMMER NACHZIEHEN, auch wenn die Leiste
            -- schon steht: er trägt Lage, Maße und Abstand, und
            -- LeisteStellen bekommt ihn von hier. Eine Leiste mit dem
            -- Eintrag von gestern spränge beim nächsten Punktwechsel
            -- an die alte Stelle zurück.
            satzP[kennung].eintrag = e
        elseif kennung then
            local leiste = LeisteAnlegen(knopf, e)
            if leiste then
                leiste.eintrag = e
                -- Eigener Takt nur für Runen: deren Aufladung läuft
                -- fortlaufend und kein Ereignis sagt uns, wie weit
                -- sie ist.
                leiste._takt = function(selbst, abgelaufen)
                    selbst._seit = (selbst._seit or 0) + abgelaufen
                    if selbst._seit < TAKT then return end
                    selbst._seit = 0
                    LeisteWert(selbst)
                end
                satzP[kennung] = leiste
            end
        end
    end
end
M.Aufbauen = Aufbauen

local function Anlegen(knopf)
    Aufbauen(knopf)
end

-------------------------------------------------
-- Die Rundung mitmachen
--
-- DER FEHLER WAR: der Balken sass rechteckig in der unteren Ecke und
-- ragte über die Rundung des Knopfes hinaus. Der Lebensbalken macht
-- sie seit jeher mit, der Ressourcenbalken nicht -- er holte die
-- Maske schlicht nicht ab.
--
-- DER WEG KOMMT AUS DEM EIGENEN VORGÄNGER (dort,
-- eingefuehrt mit "r277-beta-f1.2.0: abgerundete Ecken und
-- Schlagschatten" -- eigener Code, im Vorbild gibt es das
-- nicht). Dort steht die Regel, auf die es ankommt:
--
--   EINE Maske je Knopf, und ALLES, was sie treffen kann, hängt sich
--   daran. Nicht je Balken eine eigene.
--
-- Dort ist das eine Liste INHALTE mit healthBar, powerBar und allem
-- Weiteren; hier holt jedes Modul dieselbe Maske ab, weil A.Maske sie
-- am Elternteil merkt (knopf.flaeche._sanaMaske). Der Lebensbalken
-- ruft dasselbe -- beide bekommen also dieselbe Maskeninstanz, und
-- maske:An hängt nie doppelt an.
--
-- Und die zweite Lehre von dort: bei einem StatusBar wird die
-- FUELLTEXTUR maskiert, nicht der Rahmen. Ein Rahmen trägt keine
-- Maske; wer ihn übergibt, bekommt lautlos nichts.
local function MaskeStellen(knopf)
    local A = S.kern.aussehen
    if not A or type(A.Maske) ~= "function" then return end
    local satzB = knopf.teile[NAME]
    local satzP = knopf.teile[NAME_PUNKTE]
    if type(satzB) ~= "table" and type(satzP) ~= "table" then return end

    -- DER RADIUS GEHOERT NICHT HIERHER -- ER WIRD GAR NICHT MEHR
    -- MITGEGEBEN (0.54.0).
    --
    -- Das war der Fehler in 0.9.2: hier stand die Einstellung dieses
    -- Moduls -- also der RESSOURCEN-Abschnitt. Einen "radius" gab es
    -- dort nicht, der Rückfall griff, und der Ressourcenbalken setzte
    -- die gemeinsame Knopfmaske stur auf 4 zurück, nachdem der
    -- Lebensbalken sie eben auf den eingestellten Wert gebracht hatte.
    -- Der Regler "Eckradius" wirkte damit scheinbar gar nicht mehr.
    --
    -- Bis 0.53.0 stand hier darum der RICHTIGE Radius, aus dem
    -- Abschnitt "aussehen" -- mit dem Kommentar, er sei "nur noch ein
    -- Anfangswert, falls diese Datei die Maske als erste anlegt". Das
    -- war nicht wahr: A.Maske stellt auch an einer VORHANDENEN Maske
    -- nach, sobald ein Radius mitkommt (Kern/Aussehen.lua bei A.Maske,
    -- "if radius ~= nil then vorhanden:Radius(radius) end"). Dieses
    -- Modul war damit ein zweiter Besitzer.
    --
    -- Teuer war das nicht am Bild, sondern an der PRUEFBARKEIT: wer
    -- den Besitz über ein Auffrischen ALLER Module messen wollte,
    -- bekam immer den richtigen Radius zu sehen -- auch dann, wenn der
    -- eigentliche Besitzer ihn gar nicht mehr setzte. Drei Behauptungen
    -- in voll_dry und zwei in lebensbalken_dry waren dadurch still
    -- wertlos; beide Trockenläufe haben es beim Nachziehen auf 0.54.0
    -- unabhängig voneinander gefunden.
    --
    -- EINE Maske je Knopf heißt auch EIN Radius, und seit 0.54.0 ist
    -- sein Besitzer Module/Grund -- das Modul, das es auf JEDEM Knopf
    -- gibt. Hier wird nur noch angehängt.
    local maske = A.Maske(knopf.flaeche)
    if not maske then return end

    for _, balken in pairs(satzB or {}) do
        maske:An(balken:GetStatusBarTexture())
        maske:An(balken.sanaGrund)
    end

    -- Die Punkte entstehen erst, wenn die Klasse welche hat, und ihre
    -- Zahl ändert sich mit der Spielweise -- darum bei JEDEM Stellen
    -- durchgehen und nicht einmal beim Anlegen.
    for _, leiste in pairs(satzP or {}) do
        for _, punkt in ipairs(leiste.punkte or {}) do
            maske:An(punkt:GetStatusBarTexture())
            maske:An(punkt.sanaGrund)
        end
    end
end

-- Alle Leisten eines Knopfes, in einer Schleife -- die drei Schritte
-- gehören zusammen und standen sonst dreimal da.
local function LeistenDurch(knopf, charakter, neu)
    local satzP = knopf.teile[NAME_PUNKTE]
    if type(satzP) ~= "table" then return false end

    -- charakter ist unsere eigene Zeichenkette aus knopf.zustand, kein
    -- API-Wert -- der Vergleich ist unbedenklich.
    if charakter ~= "player" then
        for _, leiste in pairs(satzP) do
            leiste.anzahl = 0
            leiste:SetScript("OnUpdate", nil)
            leiste:Hide()
        end
        return false
    end

    for _, leiste in pairs(satzP) do
        if neu then
            LeisteEinrichten(leiste)
            LeisteStellen(leiste, leiste.eintrag, knopf)
        end
        LeisteWert(leiste)
    end
    return true
end

local function Auffrischen(knopf, charakter, was)
    -- "indikatoren" KOMMT DAZU (0.53.0): seit die Lage aus der Vorlage
    -- kommt, ist eine Änderung an den Indikatoren genau das, was
    -- dieses Modul angeht. Ohne diese Zeile stünde ein frisch
    -- angelegter Balken erst nach dem nächsten Größenwechsel da.
    local neu = (was == nil or was == "groesse" or was == "aussehen"
        or was == "indikatoren")
    if not (neu or was == "ressource") then return end

    if neu then
        Aufbauen(knopf)
        BalkenFarbe(knopf, charakter)
        MaskeStellen(knopf)
    end
    BalkenWert(knopf, charakter)

    if not LeistenDurch(knopf, charakter, neu) then return end

    do
        local da = false
        for i = 1, #spielerKnoepfe do
            if spielerKnoepfe[i] == knopf then da = true end
        end
        if not da then spielerKnoepfe[#spielerKnoepfe + 1] = knopf end
    end
    if neu then
        -- Noch einmal: LeisteEinrichten legt die Punkte erst an, und
        -- ihre Zahl hängt an Klasse und Spielweise. maske:An hängt
        -- nie doppelt an, der zweite Gang kostet also nichts.
        MaskeStellen(knopf)
    end
end

K.ModulAnmelden("ressourcenbalken", Anlegen, Auffrischen)

-- Nach einer Änderung an der Vorlage: alles neu stellen. "indikatoren"
-- und nicht mehr "aussehen" -- dort liegt jetzt, was dieses Modul
-- liest.
function M.Anwenden()
    K.AlleAuffrischen("indikatoren")
end

-------------------------------------------------
-- Die zwei Quellen
--
-- Je Art genau EINE, und sie trägt nur diese Art: so bietet der
-- Designer sie nirgends sonst an, und umgekehrt bleibt bei dieser Art
-- keine fremde Quelle stehen.
--
-- KEINE "ereignisse": dieses Modul hat seinen eigenen Lauscher (ganz
-- unten) und meldet dort an, was es braucht -- auch die beiden
-- Runenereignisse, die kein Indikator kennt. Eine zweite Liste in der
-- Quelle wäre dieselbe Liste an einer zweiten Stelle.
--
-- "fuellen" tut nichts, und das ist Absicht: gefüllt wird der echte
-- Balken über BalkenWert, nicht über den Indikatorweg. I.Fuellen
-- steigt bei einer angemeldeten Quelle ohnehin vorher aus.
-------------------------------------------------
-- DIE VORSCHAU DES DESIGNERS, seit 0.64.0 -- dieselbe Runde wie bei
-- Module/Lebensbalken, die Begruendung ganz steht dort. Hier zwei
-- Funktionen, weil es zwei Quellen sind.
--
-- DER GRUNDWERT IST DIE TYPFARBE UND NICHT eintrag.farbe. Das ist der
-- Unterschied zu den anderen beiden Balkenarten, und er ist genau der
-- des echten Balkens (BalkenFarbe weiter oben): wie ein
-- Ressourcenbalken grundsaetzlich aussieht, sagt die Ressource --
-- Mana blau, Wut rot --, nicht eine Einstellung. In Rahmen/Indikator
-- stand dafuer ein festes Blau; wer einen Wut-Balken legte, sah ihn
-- im Designer trotzdem blau, und mit angehaktem Haken ebenfalls.
--
-- DIE TYPFARBE KOMMT AUS FarbeZu/TypVon DIESER DATEI -- dieselben
-- zwei Funktionen, die der echte Balken nimmt. Ein zweiter Weg zur
-- Typfarbe waere eine zweite Wahrheit (Regel 11), und die
-- PowerBarColor-Falle mit dem falschen Fach 4 waere dort gleich
-- wieder zu loesen.
local function TypfarbeFuer(charakter)
    local typ, token = TypVon(charakter)
    return FarbeZu(token, typ)
end

local function BalkenVorschauFuellen(teil, e, charakter)
    if type(teil) ~= "table" or not teil.fuellung then return end
    if type(e) ~= "table" then return end
    local r, g, b = TypfarbeFuer(charakter)
    local kr, kg, kb = I.BalkenFarbe(e, charakter)
    local fr, fg, fb = M.Eigenfarbe(e)
    if kr then r, g, b = kr, kg, kb
    elseif fr then r, g, b = fr, fg, fb end
    local f = type(e.farbe) == "table" and e.farbe or nil
    teil.fuellung:SetColorTexture(r, g, b, (f and f[4]) or 1)
end

-- DIE PUNKTE SIND KAESTCHEN UND KEINE FUELLUNG: teil.kaestchen ist
-- der Satz, den PunkteStellen anlegt. Gefaerbt werden alle, auch die
-- hinteren -- in der Vorschau geht es um Lage, Groesse und Farbe, und
-- ein halb gefuellter Satz wuerde die Farbe der leeren Haelfte
-- verschweigen.
local function PunkteVorschauFuellen(teil, e, charakter)
    if type(teil) ~= "table" or type(teil.kaestchen) ~= "table" then
        return
    end
    if type(e) ~= "table" then return end
    local r, g, b = TypfarbeFuer(charakter)
    local alpha
    r, g, b, alpha = M.PunktFarbe(e, charakter, r, g, b)
    for i = 1, #teil.kaestchen do
        teil.kaestchen[i]:SetColorTexture(r, g, b, alpha)
    end
end

local function AnmeldenQuellen()
    if type(I) ~= "table" or type(I.QuelleAnmelden) ~= "function" then
        return false
    end
    local a = I.QuelleAnmelden(NAME, {
        beispiel = "Mana",
        arten = {[NAME] = true},
        fuellen = BalkenVorschauFuellen,
    })
    local b = I.QuelleAnmelden(NAME_PUNKTE, {
        beispiel = "Punkte",
        arten = {[NAME_PUNKTE] = true},
        fuellen = PunkteVorschauFuellen,
    })
    return (a and b) and true or false
end
AnmeldenQuellen()

-------------------------------------------------
-- Bericht: /sana ressourcen
--
-- Der Zweck ist, die Lage auf DIESEM Client zu messen statt einer
-- Beta-Notiz zu glauben. C_Secrets ist dafür selbst nicht geheim --
-- "How is it a secret if we can C it?" steht in Blizzards Doku.
-------------------------------------------------
local SICHT = {
    [0] = "nie geheim",
    [1] = "immer geheim",
    [2] = "je nach Lage",
}

local function Text(wert)
    if not W.Lesbar(wert) then return "geheim" end
    if wert == nil then return "?" end
    return tostring(wert)
end

local function Praedikat(name, ...)
    local c = _G.C_Secrets
    local fn = c and c[name]
    if type(fn) ~= "function" then return "API fehlt" end
    local wert = W.Ruf(fn, ...)
    if not W.Lesbar(wert) then return "geheim" end
    if wert == nil then return "?" end
    return wert and "ja" or "nein"
end

local function Stufe(typ)
    local c = _G.C_Secrets
    local fn = c and c.GetPowerTypeSecrecy
    if type(fn) ~= "function" then return "API fehlt" end
    local wert = W.Zahl(W.Ruf(fn, typ))
    if not wert then return "?" end
    return SICHT[wert] or ("Stufe " .. wert)
end

function M.Bericht(rahmen)
    local zeilen = {}
    rahmen = rahmen or (S.kern.speicher and S.kern.speicher.RAHMEN_VORGABE)

    -- SEIT 0.53.0 STEHT HIER EINE ZAHL UND KEINE EINSTELLUNG MEHR:
    -- was der Balken ist, steht in der Vorlage, und wie viele es
    -- sind, ist die einzige Frage, die dieses Modul dazu beantworten
    -- kann, ohne die Vorlage zweimal auszulegen.
    zeilen[#zeilen + 1] = "Rahmen: " .. tostring(rahmen)
        .. " | Balken: " .. #Eintraege(rahmen, NAME)
        .. " | Punkteleisten: " .. #Eintraege(rahmen, NAME_PUNKTE)
        .. " (im Designer unter \"Ressourcen\")"
    zeilen[#zeilen + 1] = "Geheimwerte aktiv: "
        .. Praedikat("HasSecretRestrictions")
    local typ, token = TypVon("player")
    zeilen[#zeilen + 1] = "Primärressource: " .. Text(token)
        .. " (" .. Text(typ) .. ")"
    zeilen[#zeilen + 1] = "Spezialisierung: " .. Text(
        C_SpecializationInfo
        and W.Zahl(W.Ruf(C_SpecializationInfo.GetSpecialization)))

    for i = 1, #ALLE_TYPEN do
        local e = ALLE_TYPEN[i]
        local max = MaxVon(e.typ)
        if max == nil then
            zeilen[#zeilen + 1] = e.token .. " (" .. e.typ
                .. "): Maximum nicht lesbar"
        elseif max > 0 then
            zeilen[#zeilen + 1] = e.token .. " (" .. e.typ .. "): Max "
                .. max
                .. " | Typ " .. Stufe(e.typ)
                .. " | Wert geheim: "
                .. Praedikat("ShouldUnitPowerBeSecret", "player", e.typ)
                .. " | Max geheim: "
                .. Praedikat("ShouldUnitPowerMaxBeSecret", "player", e.typ)
        end
    end

    local stagger = W.Zahl(W.Ruf(UnitStagger, "player"))
    if stagger then
        zeilen[#zeilen + 1] = "UnitStagger: lesbar (" .. stagger .. ")"
    end

    return zeilen
end

-------------------------------------------------
-- Eigener Lauscher
-------------------------------------------------
local lauscher = CreateFrame("Frame")

-- Fragen statt aus der Version schließen: auf Forever fehlen
-- Ereignisse, die Midnight hat.
local function Anmelden(name)
    if S.kern.kann.EreignisGilt(name) then lauscher:RegisterEvent(name) end
end

Anmelden("UNIT_POWER_UPDATE")
Anmelden("UNIT_POWER_FREQUENT")
Anmelden("UNIT_MAXPOWER")
Anmelden("UNIT_DISPLAYPOWER")
Anmelden("UNIT_POWER_BAR_SHOW")
Anmelden("UNIT_POWER_BAR_HIDE")
Anmelden("RUNE_POWER_UPDATE")
Anmelden("RUNE_TYPE_UPDATE")
Anmelden("PLAYER_SPECIALIZATION_CHANGED")
Anmelden("PLAYER_TALENT_UPDATE")
Anmelden("PLAYER_ENTERING_WORLD")
Anmelden("PLAYER_LEVEL_UP")

local function LeisteNeu()
    -- RUECKWAERTS, UND DAS IST EINE KORREKTUR AUS 0.72.3.
    --
    -- Gefunden in BugSack (Sitzung 103): "Module/Ressourcenbalken.lua:
    -- attempt to index local 'k' (a nil value)". Die Schleife lief
    -- vorwaerts und entfernte dabei aus DERSELBEN Liste -- #liste wird
    -- aber genau EINMAL ausgewertet, beim Schleifenkopf. Nach dem
    -- ersten table.remove ist die Liste kuerzer als die Grenze, und
    -- spielerKnoepfe[i] greift am Ende ins Leere: k ist nil, und
    -- k.zustand wirft.
    --
    -- Zusaetzlich uebersprang die Vorwaertsschleife jedes Mal einen
    -- Knopf: nach dem Entfernen an Platz i rueckt der naechste auf i
    -- nach, und i geht trotzdem weiter. Beides verschwindet, wenn man
    -- von hinten laeuft -- dann aendert ein Entfernen nur Plaetze,
    -- die schon abgearbeitet sind.
    --
    -- Der Fehler stand seit 0.53.0 da und ist nie aufgefallen, weil er
    -- genau einen Rosterwechsel braucht, bei dem ein gemerkter Knopf
    -- den Charakter gewechselt hat.
    for i = #spielerKnoepfe, 1, -1 do
        local k = spielerKnoepfe[i]
        -- Ein Knopf, der inzwischen jemand anderen zeigt, gehört nicht
        -- mehr dazu. Austragen statt überspringen: sonst wüchse die
        -- Liste bei jedem Rosterwechsel.
        --
        -- DER KNOPF SELBST KANN FEHLEN: die Liste haelt sie ueber die
        -- Zeit, und was dazwischen geschah, weiss sie nicht. Ein
        -- nil-Platz wird ausgetragen wie ein fremder.
        if type(k) == "table" and type(k.zustand) == "table"
            and k.zustand.charakter == "player" then
            LeistenDurch(k, "player", true)
        else
            table.remove(spielerKnoepfe, i)
        end
    end
end

lauscher:SetScript("OnEvent", function(_, ereignis, charakter)
    if ereignis == "RUNE_POWER_UPDATE" or ereignis == "RUNE_TYPE_UPDATE" then
        -- Beide tragen GEHEIME Nutzlast. "charakter" ist hier in
        -- Wahrheit runeIndex und wird nicht angesehen -- schon ein
        -- Vergleich damit würde werfen. Das Ereignis ist nur der
        -- Anstoss; gefragt wird in LeisteWert über GetRuneCooldown.
        for i = 1, #spielerKnoepfe do
            LeistenDurch(spielerKnoepfe[i], "player", false)
        end
        return
    end

    if ereignis == "UNIT_POWER_UPDATE" or ereignis == "UNIT_MAXPOWER"
        or ereignis == "UNIT_DISPLAYPOWER" or ereignis == "UNIT_POWER_FREQUENT"
        or ereignis == "UNIT_POWER_BAR_SHOW" or ereignis == "UNIT_POWER_BAR_HIDE"
    then
        -- Ob ein Charaktertoken in einer Nutzlast geheim sein kann,
        -- ist nicht belegt. Darum erst fragen: ein Geheimwert als
        -- Tabellenschlüssel würde werfen.
        if not W.Lesbar(charakter) then return end

        if ereignis == "UNIT_POWER_FREQUENT" then
            -- Nur die Knöpfe des Spielers: dieses Ereignis feuert für
            -- jede Charakter in Sichtweite mehrmals je Sekunde.
            -- JEDER davon, nicht einer -- in einer Gruppe zeigen
            -- Gruppenrahmen und Spielerrahmen denselben Token
            -- "player" (Begründung in Rahmen/Knopf.lua). Genau hier
            -- fehlte die eigene Zeile im Gruppenrahmen.
            if charakter == "player" then
                K.EinheitAuffrischen(charakter, "ressource")
            end
            return
        end

        local liste = K.AlleZuEinheit(charakter)
        if #liste == 0 then return end
        if ereignis == "UNIT_DISPLAYPOWER" then
            -- Gedankenkontrolle, Fahrzeuge: der Typ hat gewechselt,
            -- also auch die Farbe.
            for i = 1, #liste do BalkenFarbe(liste[i], charakter) end
            if charakter == "player" then LeisteNeu() end
        elseif ereignis == "UNIT_POWER_BAR_SHOW" or ereignis == "UNIT_POWER_BAR_HIDE" then
            -- Die alternative Kraft kommt oder geht (0.168.30;
            -- CompactUnitFrame.lua:121 behandelt beide wie
            -- UNIT_DISPLAYPOWER).
            for i = 1, #liste do BalkenFarbe(liste[i], charakter) end
        end
        K.EinheitAuffrischen(charakter, "ressource")
        return
    end

    -- Spezialisierung, Talente, Weltwechsel, Stufe: die Leiste kann
    -- eine andere Ressource bekommen.
    LeisteNeu()
end)
