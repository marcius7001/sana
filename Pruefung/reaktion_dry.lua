--[[
Trockenlauf 0.46.0: die Reaktionsfarbe.

Geprüft wird die EINE Weiche in Rahmen/Indikator.I.Fuellen, die zwei
Felder liest -- klassenfarbe und reaktionsfarbe -- und daraus drei
Fälle macht: Klassenfarbe, Gesinnungsfarbe, eintrag.farbe. Dazu
Blizzards Zusatzregel (ein Mob auf einer Bedrohungsliste wird rot) und
der Rückfall auf einem Client ohne UnitSelectionColor.

WARUM EIN EIGENER LAUF. "Klasse geht vor" ist eine Aussage über die
REIHENFOLGE zweier Zweige, und eine Reihenfolge, die man nicht
herstellt, ist nicht geprüft: beide Haken müssen zugleich sitzen und
der Charakter muss einmal eine Klasse haben und einmal keine. Keiner
der bestehenden Laeufe stellt das her -- designer_dry prüft, ob der
Haken DA ist, nicht was er TUT.

DIE DREI APIS STEHEN HIER UND NICHT IN DER STUBE. Kein anderer Lauf
ruft sie: reaktionsfarbe ist ab Werk aus, und eine Änderung an der
Attrappe, die keine Behauptung fordert, wird zurückgenommen. So steht
es auch bei der Bedrohung in aggro_dry.
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end

local function AusToc(name)
    local f = assert(io.open(WURZEL .. "/" .. name), name .. " fehlt")
    local t = f:read("*a"); f:close()
    local liste = {}
    for zeile in t:gmatch("[^\r\n]+") do
        if not zeile:match("^##") and zeile:match("%.lua%s*$") then
            liste[#liste + 1] = (zeile:gsub("\\", "/"):gsub("%s+$", ""))
        end
    end
    return liste
end

local welt = {print = function() end, gruppe = 5, leben = 70,
              lebenMax = 100, name = "Nolaf", klasse = "PRIEST",
              zeiger = {0, 0}}
local S, u = Stube.Laden(WURZEL, AusToc("Sana.toc"), welt)

-------------------------------------------------
-- DIE DREI APIS, nachgestellt wie Blizzards Doku sie beschreibt
-------------------------------------------------
-- Welche Einheiten in diesem Lauf NPCs sind. Das braucht es, weil die
-- Stube welt.klasse für JEDE Einheit herausgibt: ohne diese Liste
-- wäre "die Klasse geht vor" nicht von "es gibt keine Klasse" zu
-- unterscheiden, und Abschnitt 4 wäre auch grün, wenn die Weiche die
-- Klasse nie fragte.
local NPC = {["target"] = true, ["party1target"] = true}

local zaehler = {auswahl = 0, bedrohung = 0, freund = 0}

local echteKlasse = u.UnitClassBase
u.UnitClassBase = function(einheit)
    if NPC[einheit] then return nil end      -- ein NPC hat keine Klasse
    return echteKlasse(einheit)
end

-- UnitSelectionColor(unit, useExtendedColors) -- UnitDocumentation.lua
-- :3034-3051 (forever): SecretArguments = "AllowedWhenUntainted", KEIN
-- SecretReturns und KEIN SecretWhen..., vier Rückgaben resultR/G/B/A,
-- alle "number" und Nilable = false. Also vier gewöhnliche Zahlen.
u.UnitSelectionColor = function(einheit, erweitert)
    zaehler.auswahl = zaehler.auswahl + 1
    local f = welt.auswahlfarbe or {0.9, 0.9, 0.1, 1}    -- gelb: neutral
    if welt.auswahlGeheim then return "GEHEIM", "GEHEIM", "GEHEIM", 1 end
    return f[1], f[2], f[3], f[4]
end

-- UnitIsFriend(unit, target) -- :1977-1991, ein bool, nicht geheim.
u.UnitIsFriend = function(a, b)
    zaehler.freund = zaehler.freund + 1
    return welt.freund and true or false
end

-- UnitDetailedThreatSituation(unit, mobGUID) -- :1086-1105:
-- MayReturnNothing = true, SecretWhenUnitThreatValuesRestricted = true,
-- fünf Rückgaben isTanking/status/scaledPercentage/rawPercentage/
-- rawThreat. MayReturnNothing heißt: sie gibt auch NICHTS zurück.
u.UnitDetailedThreatSituation = function(a, b)
    zaehler.bedrohung = zaehler.bedrohung + 1
    if welt.keineBedrohung then return end
    if welt.statusGeheim then return welt.tankt, "GEHEIM", 100, 100, 1000 end
    return welt.tankt, welt.status, 100, 100, 1000
end

local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            local ok, err = pcall(f._skripte.OnEvent, f, ereignis, ...)
            if not ok then melde(ereignis .. " wirft: " .. tostring(err)) end
        end
    end
end
Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")

local I = S.rahmen.indikator
local V = S.kern.vorlage

-------------------------------------------------
-- Ein Textindikator, dessen Farbe ablesbar ist
-------------------------------------------------
local FEST = {0.2, 0.3, 0.4, 0.8}        -- eintrag.farbe, unverwechselbar

local function Eintrag(klassenfarbe, reaktionsfarbe)
    local e = V.NeuerEintrag("p")
    e.art = "text"
    e.quelle = "fest"
    e.wert = "X"
    e.farbe = {FEST[1], FEST[2], FEST[3], FEST[4]}
    e.klassenfarbe = klassenfarbe
    e.reaktionsfarbe = reaktionsfarbe
    return e
end

local eltern = u.CreateFrame("Frame", nil, u.UIParent)

-- Gibt r, g, b, a der Schriftfarbe nach einem Füllen zurück.
--
-- STELLEN UND DANN FUELLEN, in dieser Reihenfolge -- so macht es
-- Module/Indikatoren, und nur so ist der Weg der echte. I.Stellen
-- setzt die Grundfarbe aus eintrag.farbe, I.Fuellen schreibt sie
-- nur in den Fällen darüber. Ein Lauf, der allein füllt, misst beim
-- zweiten Durchgang die Farbe des VORIGEN Teils: I.Loesen legt es in
-- den Vorrat, I.Anlegen nimmt dasselbe wieder heraus. Genau daran ist
-- dieser Lauf beim ersten Versuch gescheitert, und der Fehler lag in
-- der Prüfung, nicht im Code.
local function Fuellen(eintrag, charakter)
    local teil = I.Anlegen(eltern, eintrag)
    if not teil then melde("kein Teil angelegt") return nil end
    I.Stellen(teil, eintrag, eltern)
    local ok, err = pcall(I.Fuellen, teil, eintrag, charakter, "gruppe")
    if not ok then
        melde("I.Fuellen wirft: " .. tostring(err))
        I.Loesen(teil)
        return nil
    end
    local f = teil.region and teil.region._textFarbe
    I.Loesen(teil)
    if type(f) ~= "table" then return nil end
    return f[1], f[2], f[3], f[4]
end

-- Vergleicht auf drei Stellen: die Attrappe gibt runde Zahlen, aber
-- RAID_CLASS_COLORS nicht, und ein Gleichheitszeichen auf
-- Fliesskommazahlen ist in diesem Projekt schon einmal teuer gewesen.
local function Nah(a, b) return a and b and math.abs(a - b) < 0.001 end
local function Farbe(t, charakter, eintrag, sr, sg, sb)
    local r, g, b = Fuellen(eintrag, charakter)
    if not Nah(r, sr) or not Nah(g, sg) or not Nah(b, sb) then
        melde(string.format("%s -> %s/%s/%s, erwartet %s/%s/%s",
            t, tostring(r), tostring(g), tostring(b),
            tostring(sr), tostring(sg), tostring(sb)))
        return false
    end
    return true
end

-------------------------------------------------
-- 1. Das Feld steht in der Vorlage, und seine Vorgabe ist AUS
--
-- Regel 9: eine Vorgabe, die "aus" heißt, MUSS dastehen. Genau dieses
-- Loch hatte klassenfarbe von 0.6.0 bis 0.17.0 -- unsichtbar, weil der
-- Designer Lesen(..., false) liest und nil genauso falsch ist wie
-- false. Ein Eintrag OHNE den Schlüssel ist nicht derselbe wie einer
-- mit false.
-------------------------------------------------
do
    local gefunden = nil
    for _, f in ipairs(V.FELDER) do
        if f.name == "reaktionsfarbe" then gefunden = f end
    end
    wahr("1 reaktionsfarbe fehlt in V.FELDER", gefunden ~= nil)
    if gefunden then
        pruefe("1 falsche Feldart", gefunden.art, "auswahl")
        local werte = {}
        for _, w in ipairs(gefunden.werte or {}) do werte[tostring(w)] = true end
        wahr("1 true fehlt in den Werten", werte["true"])
        wahr("1 false fehlt in den Werten", werte["false"])
    end

    local e = V.NeuerEintrag("q")
    -- rawget UND ~= nil: ein fehlender Schlüssel liest sich als nil,
    -- und false ist nicht nil. Nur so ist das Loch aus 0.6.0 messbar.
    wahr("1 NeuerEintrag setzt reaktionsfarbe nicht",
        rawget(e, "reaktionsfarbe") ~= nil)
    pruefe("1 Vorgabe ist nicht aus", e.reaktionsfarbe, false)
    wahr("1 Eintrag besteht V.Pruefen nicht",
        V.Pruefen(e, "reaktionsfarbe") ~= false)
end

-------------------------------------------------
-- 2. I.Reaktionsfarbe gibt die Gesinnungsfarbe heraus
-------------------------------------------------
wahr("2 I.Reaktionsfarbe fehlt", type(I.Reaktionsfarbe) == "function")
do
    welt.freund = true
    welt.keineBedrohung = true
    welt.auswahlfarbe = {0.1, 0.8, 0.2, 1}          -- grün
    local r, g, b = I.Reaktionsfarbe("target")
    wahr("2 gibt keine Gesinnungsfarbe", Nah(r, 0.1) and Nah(g, 0.8)
        and Nah(b, 0.2))
    -- Ohne Charakter gibt es nichts zu färben, und es darf nicht
    -- werfen: die Designer-Vorschau füllt ohne Charakter.
    pruefe("2 ohne Charakter nicht nil", I.Reaktionsfarbe(nil), nil)
end

-------------------------------------------------
-- 3. NPC mit dem Haken bekommt die Gesinnungsfarbe
-------------------------------------------------
welt.freund = true
welt.keineBedrohung = true
welt.auswahlfarbe = {0.1, 0.8, 0.2, 1}              -- grün
Farbe("3 NPC grün", "target", Eintrag(false, true), 0.1, 0.8, 0.2)

welt.auswahlfarbe = {0.9, 0.9, 0.1, 1}              -- gelb
Farbe("3 NPC gelb", "target", Eintrag(false, true), 0.9, 0.9, 0.1)

-- UND DIE GEGENRICHTUNG: ohne den Haken bleibt es bei eintrag.farbe.
-- Ohne diese Zeile wären die beiden oben auch grün, wenn die Weiche
-- das Feld gar nicht laese.
Farbe("3 ohne Haken nicht fest", "target", Eintrag(false, false),
    FEST[1], FEST[2], FEST[3])

-------------------------------------------------
-- 4. DIE KERNBEHAUPTUNG: die Klasse geht vor
--
-- Beide Haken sitzen. Ein Spieler bekommt die Klassenfarbe, ein NPC
-- die Gesinnungsfarbe -- und zwar aus EINER Weiche. Zwei getrennte
-- Blöcke hätten die Gesinnung über die Klassenfarbe geschrieben,
-- weil der zweite gewinnt; ein Heiler hätte seine Gruppe gelb
-- gesehen, sobald beide Haken sitzen.
-------------------------------------------------
do
    local tabelle = u.RAID_CLASS_COLORS or _G.RAID_CLASS_COLORS
    local kf = type(tabelle) == "table" and tabelle[welt.klasse] or nil
    wahr("4 Klassenfarbe des Priesters fehlt in der Attrappe",
        type(kf) == "table")
    if type(kf) == "table" then
        welt.auswahlfarbe = {0.9, 0.9, 0.1, 1}      -- gelb, deutlich anders
        Farbe("4 Spieler nicht klassenfarben", "player",
            Eintrag(true, true), kf.r, kf.g, kf.b)
        -- Derselbe Eintrag, andere Einheit: jetzt gilt die Gesinnung.
        Farbe("4 NPC nicht nach Gesinnung", "target",
            Eintrag(true, true), 0.9, 0.9, 0.1)
        -- UND DIE GEGENPROBE ZUR GEGENPROBE: der Spieler bekommt die
        -- Gesinnungsfarbe, wenn NUR der Reaktionshaken sitzt. Ohne
        -- diese Zeile wäre "Klasse geht vor" auch wahr, wenn die
        -- Reaktionsfarbe für Spieler überhaupt nicht gefragt würde
        -- -- und dann wäre es keine Reihenfolge, sondern ein Riegel.
        Farbe("4 Spieler ohne Klassenhaken nicht nach Gesinnung",
            "player", Eintrag(false, true), 0.9, 0.9, 0.1)
        -- UND DER ALTE FALL, unverändert: NUR der Klassenhaken. Diese
        -- Zeile prüft nichts Neues und steht trotzdem hier -- ohne
        -- sie wäre eine Weiche grün, die das Feld klassenfarbe gar
        -- nicht mehr allein liest, sondern nur noch zusammen mit
        -- reaktionsfarbe. Das wäre eine Regression der Funktion aus
        -- 0.6.0, und keiner der anderen Laeufe faehrt sie an dieser
        -- Weiche vorbei.
        Farbe("4 nur Klassenhaken nicht klassenfarben", "player",
            Eintrag(true, false), kf.r, kf.g, kf.b)
    end
end

-------------------------------------------------
-- 5. Blizzards Zusatzregel: auf der Bedrohungsliste und nicht
--    freundlich -> rot
-------------------------------------------------
welt.auswahlfarbe = {0.9, 0.9, 0.1, 1}              -- gelb: neutral
welt.keineBedrohung = false
welt.statusGeheim = false
welt.status = 1
welt.freund = false
Farbe("5 neutraler Mob im Kampf nicht rot", "target",
    Eintrag(false, true), 1, 0, 0)

-- Freundlich, obwohl auf der Liste: KEIN Rot. Ohne diese Zeile wäre
-- oben auch grün, wenn die Weiche UnitIsFriend nie fragte -- und
-- dann würde ein geheilter Tank rot.
welt.freund = true
Farbe("5 Freund auf der Liste wird rot", "target",
    Eintrag(false, true), 0.9, 0.9, 0.1)

-- Nicht freundlich, aber NICHT auf der Liste (MayReturnNothing: die
-- API gibt nichts zurück): die Gesinnung gilt.
welt.freund = false
welt.keineBedrohung = true
Farbe("5 ohne Bedrohung trotzdem rot", "target",
    Eintrag(false, true), 0.9, 0.9, 0.1)

-- Status GEHEIM: dann gilt "nicht auf der Liste". Die vorsichtige
-- Antwort -- sie färbt nichts rot, was vielleicht gar nicht kaempft.
-- Und sie darf nicht werfen: ein Vergleich auf einem Geheimwert tut
-- genau das, und ohne diesen Abschnitt fällt der Riegel W.Lesbar aus
-- Rahmen/Indikator.AufBedrohungsliste niemandem auf.
welt.keineBedrohung = false
welt.statusGeheim = true
Farbe("5 geheimer Status wird rot", "target",
    Eintrag(false, true), 0.9, 0.9, 0.1)
welt.statusGeheim = false

-------------------------------------------------
-- 6. Ein Client, der UnitSelectionColor nicht hat
--
-- Nicht erfunden: Sana läuft auf zwei Clients, und Kern/Faehigkeiten
-- fragt grundsätzlich den Client statt aus der Version zu schließen.
-- Der Rückfall ist eintrag.farbe, und er darf nicht werfen.
-------------------------------------------------
do
    local echt = u.UnitSelectionColor
    u.UnitSelectionColor = nil
    welt.keineBedrohung = true
    welt.freund = true
    Farbe("6 ohne UnitSelectionColor nicht fest", "target",
        Eintrag(false, true), FEST[1], FEST[2], FEST[3])
    u.UnitSelectionColor = echt
end

-- UND DER ZWEITE WEG IN DENSELBEN RUECKFALL: die API ist da, gibt aber
-- Geheimwerte heraus. W.Zahl macht daraus nil, und dann gilt
-- eintrag.farbe. Der Unterschied zum Abschnitt darüber: dort fehlt
-- die Funktion, hier der Wert -- zwei Riegel, zwei Wege.
do
    welt.auswahlGeheim = true
    Farbe("6 geheime Auswahlfarbe nicht fest", "target",
        Eintrag(false, true), FEST[1], FEST[2], FEST[3])
    welt.auswahlGeheim = false
end

-------------------------------------------------
-- 7. Ohne die Haken wird die API GAR NICHT gerufen
--
-- Vierzig Knöpfe mal drei Aufrufe je Auffrischen sind messbar. Ein
-- Zähler statt einer Farbbehauptung: die Farbe wäre auch richtig,
-- wenn die Weiche erst rechnete und das Ergebnis dann wegwuerfe.
-------------------------------------------------
do
    welt.keineBedrohung = true
    welt.freund = true
    zaehler.auswahl, zaehler.bedrohung, zaehler.freund = 0, 0, 0
    Fuellen(Eintrag(false, false), "target")
    pruefe("7 UnitSelectionColor trotzdem gerufen", zaehler.auswahl, 0)
    pruefe("7 Bedrohung trotzdem gefragt", zaehler.bedrohung, 0)
    pruefe("7 UnitIsFriend trotzdem gefragt", zaehler.freund, 0)

    -- Und mit dem Haken wird sie gerufen -- sonst wäre der Zähler
    -- oben auch null, wenn die Attrappe nie zaehlte.
    zaehler.auswahl = 0
    Fuellen(Eintrag(false, true), "target")
    wahr("7 mit Haken nicht gerufen", zaehler.auswahl > 0)
end

-------------------------------------------------
-- 8. Ohne Charakter fällt es auf eintrag.farbe zurück
--
-- Das ist der Weg der Designer-Vorschau, bevor ein Charakter
-- dahintersteht. Dreimal dieselbe Falle in 0.41.x: "mit Charakter" ist
-- ein anderer Weg als "ohne".
-------------------------------------------------
do
    zaehler.auswahl = 0
    Farbe("8 ohne Charakter nicht fest", nil, Eintrag(true, true),
        FEST[1], FEST[2], FEST[3])
    pruefe("8 ohne Charakter trotzdem gerufen", zaehler.auswahl, 0)
end

-------------------------------------------------
-- 9. ANGETIPPT (0.168.30): ein Gegner, den ein anderer zuerst
-- getroffen hat, ist grau -- vor Gesinnung UND Bedrohungsregel
-- (CompactUnitFrame.lua:561-563, TargetFrame.lua:326-327).
-------------------------------------------------
do
    local lage = {gesteuert = false, angetippt = true}
    u.UnitPlayerControlled = function() return lage.gesteuert end
    u.UnitIsTapDenied = function() return lage.angetippt end
    welt.auswahlfarbe = {1, 0, 0, 1}
    welt.freund, welt.status, welt.keineBedrohung = false, 3, false
    Farbe("9 angetippt ist nicht grau", "target", Eintrag(false, true), 0.5, 0.5, 0.5)
    -- Ohne den Haken bleibt es bei der eigenen Farbe.
    Farbe("9 angetippt färbt ohne den Haken", "target", Eintrag(false, false),
        FEST[1], FEST[2], FEST[3])
    -- Nicht angetippt: die Bedrohungsregel gilt wieder.
    lage.angetippt = false
    Farbe("9 nicht angetippt und doch grau", "target", Eintrag(false, true), 1, 0, 0)
    -- Von einem Spieler gesteuert (ein Begleiter): nie grau.
    lage.angetippt, lage.gesteuert = true, true
    Farbe("9 ein gesteuerter Begleiter wird grau", "target", Eintrag(false, true), 1, 0, 0)
    -- Die Klasse geht weiter vor.
    lage.gesteuert = false
    local kr, kg, kb = Fuellen(Eintrag(true, true), "party1")
    wahr("9 ein angetippter Spieler verliert die Klassenfarbe",
        not (Nah(kr, 0.5) and Nah(kg, 0.5) and Nah(kb, 0.5)))
    -- Ein Client ohne die beiden Abfragen: nie grau, kein Fehler.
    u.UnitPlayerControlled, u.UnitIsTapDenied = nil, nil
    Farbe("9 ohne die Abfragen grau", "target", Eintrag(false, true), 1, 0, 0)
    -- Nur eine fehlt: ebenfalls nie grau.
    u.UnitIsTapDenied = function() return true end
    Farbe("9 ohne UnitPlayerControlled grau", "target", Eintrag(false, true), 1, 0, 0)
    -- Und umgekehrt: UnitIsTapDenied fehlt.
    u.UnitPlayerControlled = function() return false end
    u.UnitIsTapDenied = nil
    Farbe("9 ohne UnitIsTapDenied grau", "target", Eintrag(false, true), 1, 0, 0)
    u.UnitPlayerControlled = nil
end

print("---- reaktion_dry: " .. (fehler == 0 and "alles gut"
    or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
