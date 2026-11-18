--[[
sechs_dry: die sechs Zustandsquellen und die zwei defensiven
Aurengruppen aus 0.88.0.

Verlangt: Zielhervorhebung; Defensiv-Cooldowns als eigene Aurengruppe;
Phasen-, Wiederbelebungs- und Beschwörungs-Symbol; Gruppennummer und
PvP-Symbol.

  1. Angemeldet, speicherbar, mit den richtigen Arten; im Katalog.
  2. meinziel       -- über die Maschine, auch wenn die Antwort geheim ist
  3. phase          -- nur an einem lesbaren Wert, nur für Verbundene
  4. belebung
  5. beschwoerung   -- drei Stände, drei Bilder
  6. pvp            -- Blizzards Auskunft, sonst selbst gefragt
  7. gruppennummer  -- aus dem Token, sonst über UnitInRaid
  8. Die Vorschau des Designers (kein Charakter) zeigt jede.
  9. Der Vorrat: nach dem Lösen ist die Fläche wieder da.
 10. Die zwei defensiven Aurengruppen: eigener Filter, KEINE Arten der
     Entfernbaren.

WAS DIE ATTRAPPE NICHT KANN: wissen, welche Zauber der Client unter
BIG_DEFENSIVE und EXTERNAL_DEFENSIVE führt, und ob die Atlasnamen auf
diesem Client ein Bild tragen.
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.AusToc(WURZEL, TOC)

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end

local SECHS = {"meinziel", "phase", "belebung", "beschwoerung", "pvp",
               "gruppennummer"}
-- Die Art, mit der jede am Knopf geprüft wird.
local ART = {meinziel = "kasten", phase = "symbol", belebung = "symbol",
             beschwoerung = "symbol", pvp = "symbol", gruppennummer = "text"}

local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", klasse = "PRIEST", kraftTyp = 0, kraftToken = "MANA",
    zeiger = {0, 0}, keineVorlagen = KARG, verbunden = true, rolle = "HEALER"}
local S, u = Stube.Laden(WURZEL, DATEIEN, welt)

-- WAS DIE STUBE NICHT HAT, hier nachgestellt -- jede mit der Lage, die
-- der Lauf stellt.
local lage = {belebt = {}, ruf = {}, pvp = {}, ffa = {}, fraktion = {},
              raid = {}, gruppe = {}}
u.Enum = u.Enum or {}
u.Enum.SummonStatus = {None = 0, Pending = 1, Accepted = 2, Declined = 3}
u.UnitHasIncomingResurrection = function(e) return lage.belebt[e] and true or false end
u.C_IncomingSummon = {
    IncomingSummonStatus = function(e) return lage.ruf[e] or 0 end,
    HasIncomingSummon = function(e) return (lage.ruf[e] or 0) ~= 0 end,
}
u.UnitIsPVPFreeForAll = function(e) return lage.ffa[e] and true or false end
u.UnitIsPVP = function(e)
    if welt.IdentGeheim(e) then return "GEHEIM" end
    return lage.pvp[e] and true or false
end
u.UnitFactionGroup = function(e) return lage.fraktion[e] or "Alliance", "Allianz" end
u.UnitInRaid = function(e)
    if welt.IdentGeheim(e) then return "GEHEIM" end
    return lage.raid[e]
end
local rosterRufe = {}
u.GetRaidRosterInfo = function(i)
    -- ERST MITSCHREIBEN, DANN WERFEN: sonst waere "wurde mit dem
    -- Geheimwert gerufen" nicht zu messen -- W.Ruf faengt den Wurf.
    rosterRufe[#rosterRufe + 1] = i
    if i == "GEHEIM" then error("secret argument is not allowed") end
    return "Name", 0, lage.gruppe[i]
end

local function Feuern(ereignis, ...)
    local n = 0
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            local ok, err = pcall(f._skripte.OnEvent, f, ereignis, ...)
            if not ok then melde(ereignis .. " wirft: " .. tostring(err)) end
            n = n + 1
        end
    end
    return n
end
Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")

local I, V, MI = S.rahmen.indikator, S.kern.vorlage, S.module.indikatoren
local Z = S.module.zustand
local D = S.oberflaeche and S.oberflaeche.designer

-------------------------------------------------
-- 1. Angemeldet
-------------------------------------------------
do
    local inListe = {}
    for _, q in ipairs(I.QUELLEN) do inListe[q] = true end
    local ERLAUBT = {
        meinziel = {kasten = true, rahmen = true},
        phase = {text = true, symbol = true, kasten = true, rahmen = true},
        belebung = {text = true, symbol = true, kasten = true, rahmen = true},
        beschwoerung = {text = true, symbol = true},
        pvp = {text = true, symbol = true},
        gruppennummer = {text = true},
    }
    for _, name in ipairs(SECHS) do
        wahr("1 " .. name .. " nicht in I.QUELLEN", inListe[name] == true)
        wahr("1 " .. name .. " nicht im Register", I.quellen[name] ~= nil)
        pruefe("1 " .. name .. ": kein Beispielwert", type(I.Beispiel(name)), "string")
        local arten = I.QuellenArten(name) or {}
        for _, art in ipairs({"text", "symbol", "kasten", "rahmen", "auren"}) do
            pruefe("1 " .. name .. ": Art " .. art, arten[art] and true or false,
                ERLAUBT[name][art] and true or false)
        end
    end
    -- Der Katalog: jede Quelle hat mindestens einen Eintrag, und jeder
    -- besteht V.Pruefen in jedem Feld.
    local nachQuelle = {}
    for _, e in ipairs((D and D.KATALOG) or {}) do
        local q = type(e.vorgabe) == "table" and e.vorgabe.quelle or nil
        if q then nachQuelle[q] = (nachQuelle[q] or 0) + 1 end
        if q and (ERLAUBT[q] or q == "aurenDefensiv" or q == "aurenExtern") then
            local erlaubt = ERLAUBT[q] or {auren = true}
            wahr("1 Katalog " .. e.name .. ": die Art " .. tostring(e.vorgabe.art)
                .. " trägt die Quelle nicht", erlaubt[e.vorgabe.art] == true)
            local neu = V.Hinzufuegen("fokus", e.vorgabe)
            wahr("1 Katalog " .. e.name .. ": nichts angelegt", type(neu) == "table")
            if type(neu) == "table" then
                pruefe("1 Katalog " .. e.name .. ": Quelle auf fest zurückgefallen",
                    neu.quelle, q)
                for _, feld in ipairs(V.FELDER) do
                    wahr("1 Katalog " .. e.name .. ": Feld " .. feld.name
                        .. " besteht V.Pruefen nicht", V.Pruefen(feld, neu[feld.name]))
                end
                V.Entfernen("fokus", neu.kennung)
            end
        end
    end
    for _, name in ipairs(SECHS) do
        wahr("1 kein Katalogeintrag für " .. name, (nachQuelle[name] or 0) >= 1)
    end
    pruefe("1 meinziel: Rand UND Fläche", nachQuelle.meinziel, 2)
    pruefe("1 kein Katalogeintrag für aurenDefensiv", nachQuelle.aurenDefensiv, 1)
    pruefe("1 kein Katalogeintrag für aurenExtern", nachQuelle.aurenExtern, 1)
end

-------------------------------------------------
-- Die sechs an den Gruppenknopf
-------------------------------------------------
local KENNUNG = {}
for _, name in ipairs(SECHS) do
    local neu = V.Hinzufuegen("gruppe", {
        kennung = "s_" .. name, art = ART[name], quelle = name,
        anker = "CENTER", x = 0, y = 0, breite = 18, hoehe = 18,
        farbe = {1, 1, 1, 1}, an = true, wert = "",
    })
    wahr("0 " .. name .. ": nicht angelegt", type(neu) == "table")
    KENNUNG[name] = type(neu) == "table" and neu.kennung or nil
    pruefe("0 " .. name .. ": Quelle auf fest zurückgefallen",
        type(neu) == "table" and neu.quelle, name)
end
pcall(MI.LauscherStellen)
Feuern("GROUP_ROSTER_UPDATE")

local function Teil(nr, name)
    local k = S.rahmen.gruppe.knoepfe[nr]
    for _, e in ipairs((k and k.teile.indikatoren) or {}) do
        if e.eintrag and e.eintrag.kennung == KENNUNG[name] then return e.teil, k end
    end
    return nil, k
end
-- Der Token des Knopfes: daran hängt jede Lage.
local function Token(nr)
    local k = S.rahmen.gruppe.knoepfe[nr]
    return k and (k.charakter or k.einheit or (k.GetAttribute and k:GetAttribute("unit")))
end
local T1, T2 = Token(1), Token(2)
wahr("0 kein Token am ersten Knopf", type(T1) == "string")
wahr("0 der zweite Knopf hat denselben Token", T1 ~= T2 and type(T2) == "string")
for _, name in ipairs(SECHS) do
    wahr("0 " .. name .. ": kein Teil am Knopf", Teil(1, name) ~= nil)
end
local function Angemeldet(ereignis)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] then return true end
    end
    return false
end
for _, e in ipairs({"PLAYER_TARGET_CHANGED", "UNIT_PHASE", "INCOMING_RESURRECT_CHANGED",
                    "INCOMING_SUMMON_CHANGED", "UNIT_FACTION", "GROUP_ROSTER_UPDATE"}) do
    wahr("0 " .. e .. " ist nicht angemeldet", Angemeldet(e))
end

-------------------------------------------------
-- 2. meinziel
-------------------------------------------------
do
    local t1, t2 = Teil(1, "meinziel"), Teil(2, "meinziel")
    if t1 and t2 then
        -- DIE ATTRAPPE RECHNET SetAlphaFromBoolean NICHT AUS (sie
        -- schreibt den Wahrheitswert mit und setzt das Alpha fuer
        -- "wahr"). Gemessen wird darum, WAS an die Maschine ging.
        local function Leuchtet(t)
            return t.region._alphaBool and t.region._alphaBool[1]
        end
        -- Niemand im Ziel.
        welt.identitaet = {target = "niemand"}
        Feuern("PLAYER_TARGET_CHANGED")
        pruefe("2 ohne Ziel leuchtet der erste", Leuchtet(t1), false)
        pruefe("2 ohne Ziel leuchtet der zweite", Leuchtet(t2), false)
        -- Der zweite wird mein Ziel: BEIDE Knöpfe müssen es erfahren,
        -- und das Ereignis trägt keinen Token.
        welt.identitaet = {target = T2}
        Feuern("PLAYER_TARGET_CHANGED")
        pruefe("2 mein Ziel leuchtet nicht", Leuchtet(t2), true)
        pruefe("2 der andere leuchtet mit", Leuchtet(t1), false)
        welt.identitaet = {target = T1}
        Feuern("PLAYER_TARGET_CHANGED")
        pruefe("2 das neue Ziel leuchtet nicht", Leuchtet(t1), true)
        pruefe("2 das alte Ziel leuchtet weiter", Leuchtet(t2), false)
        -- ÜBER DIE MASCHINE: der Wert wird weitergereicht, nicht gelesen.
        wahr("2 nicht über SetAlphaFromBoolean", type(t1.region._alphaBool) == "table")
        -- GEHEIM: kein Fehler, und der Geheimwert geht an die Maschine.
        welt.identitaetGeheim = true
        Feuern("PLAYER_TARGET_CHANGED")
        pruefe("2 geheim: der Wert geht nicht an die Maschine",
            t1.region._alphaBool and t1.region._alphaBool[1], "GEHEIM")
        welt.identitaetGeheim = nil
        welt.identitaet = nil
    end
end

-------------------------------------------------
-- 3. phase
-------------------------------------------------
do
    local t = Teil(1, "phase")
    if t then
        welt.phase = nil
        Feuern("UNIT_PHASE", T1)
        pruefe("3 gleiche Phase: das Symbol steht da", t.region._alpha, 0)
        pruefe("3 nicht Blizzards Bild", t.region._atlas, "RaidFrame-Icon-Phasing")
        welt.phase = {[T1] = 2}
        Feuern("UNIT_PHASE", T1)
        pruefe("3 andere Phase: kein Symbol", t.region._alpha, 1)
        pruefe("3 andere Phase laut Modul", Z.InAndererPhase(T1), true)
        -- Der Nachbar bleibt, wie er ist.
        local t2 = Teil(2, "phase")
        pruefe("3 der Nachbar zeigt es auch", t2 and t2.region._alpha, 0)
        -- OFFLINE: kein Phasenzeichen (so fragt auch Blizzard).
        welt.verbunden = false
        Feuern("UNIT_CONNECTION", T1)
        pruefe("3 offline: das Phasenzeichen bleibt", t.region._alpha, 0)
        welt.verbunden = true
        -- GEHEIM: die Anzeige schweigt, kein Fehler.
        welt.identitaetGeheim = true
        Feuern("UNIT_PHASE", T1)
        pruefe("3 geheim: das Symbol steht da", t.region._alpha, 0)
        pruefe("3 geheim laut Modul", Z.InAndererPhase(T1), false)
        welt.identitaetGeheim = nil
        welt.phase = nil
        Feuern("UNIT_PHASE", T1)
    end
end

-------------------------------------------------
-- 4. belebung
-------------------------------------------------
do
    local t = Teil(1, "belebung")
    if t then
        Feuern("INCOMING_RESURRECT_CHANGED", T1)
        pruefe("4 ohne Belebung steht das Symbol da", t.region._alpha, 0)
        lage.belebt[T1] = true
        Feuern("INCOMING_RESURRECT_CHANGED", T1)
        pruefe("4 Belebung: kein Symbol", t.region._alpha, 1)
        pruefe("4 nicht Blizzards Bild", t.region._atlas, "RaidFrame-Icon-Rez")
        lage.belebt[T1] = nil
        Feuern("INCOMING_RESURRECT_CHANGED", T1)
        pruefe("4 Belebung vorbei: das Symbol bleibt", t.region._alpha, 0)
    end
end

-------------------------------------------------
-- 5. beschwoerung
-------------------------------------------------
do
    local t = Teil(1, "beschwoerung")
    if t then
        Feuern("INCOMING_SUMMON_CHANGED", T1)
        pruefe("5 ohne Beschwörung steht das Symbol da", t.region._alpha, 0)
        for stand, atlas in pairs({[1] = "RaidFrame-Icon-SummonPending",
                                   [2] = "RaidFrame-Icon-SummonAccepted",
                                   [3] = "RaidFrame-Icon-SummonDeclined"}) do
            lage.ruf[T1] = stand
            Feuern("INCOMING_SUMMON_CHANGED", T1)
            pruefe("5 Stand " .. stand .. ": kein Symbol", t.region._alpha, 1)
            pruefe("5 Stand " .. stand .. ": falsches Bild", t.region._atlas, atlas)
        end
        lage.ruf[T1] = nil
        Feuern("INCOMING_SUMMON_CHANGED", T1)
        pruefe("5 Beschwörung vorbei: das Symbol bleibt", t.region._alpha, 0)
    end
end

-------------------------------------------------
-- 6. pvp
-------------------------------------------------
do
    local t = Teil(1, "pvp")
    if t then
        -- a) OHNE Blizzards Auskunft (so ist es auf Classic-Clients).
        Feuern("UNIT_FACTION", T1)
        pruefe("6a nicht markiert: das Symbol steht da", t.region._alpha, 0)
        lage.pvp[T1], lage.fraktion[T1] = true, "Horde"
        Feuern("UNIT_FACTION", T1)
        pruefe("6a Horde: kein Symbol", t.region._alpha, 1)
        pruefe("6a Horde: falsches Bild", t.region._atlas, Z.PVP_ATLAS.Horde)
        lage.fraktion[T1] = "Alliance"
        Feuern("UNIT_FACTION", T1)
        pruefe("6a Allianz: falsches Bild", t.region._atlas, Z.PVP_ATLAS.Alliance)
        lage.fraktion[T1] = "Neutral"
        Feuern("UNIT_FACTION", T1)
        pruefe("6a neutral: ein Symbol", t.region._alpha, 0)
        lage.pvp[T1], lage.fraktion[T1] = nil, nil
        lage.ffa[T1] = true
        Feuern("UNIT_FACTION", T1)
        pruefe("6a jeder gegen jeden: kein Symbol", t.region._alpha, 1)
        pruefe("6a jeder gegen jeden: falsches Bild", t.region._atlas, Z.PVP_ATLAS.FFA)
        lage.ffa[T1] = nil
        -- GEHEIM: schweigt.
        lage.pvp[T1] = true
        welt.identitaetGeheim = true
        Feuern("UNIT_FACTION", T1)
        pruefe("6a geheim: ein Symbol", t.region._alpha, 0)
        welt.identitaetGeheim = nil
        lage.pvp[T1] = nil

        -- b) MIT Blizzards Auskunft: Bild und Wahrheitswert gehen
        --    UNGELESEN durch, auch geheim.
        local alt = u.UnitFrameUtil
        u.UnitFrameUtil = setmetatable({
            GetUnitPvPIndicatorDisplayInfo = function(e)
                return {pvpIconAtlas = "GEHEIMER-ATLAS", showPvPIcon = "GEHEIM"}
            end}, {__index = alt})
        t.region._alphaBool = nil
        Feuern("UNIT_FACTION", T1)
        pruefe("6b Blizzards Bild kommt nicht an", t.region._atlas, "GEHEIMER-ATLAS")
        pruefe("6b der Wahrheitswert geht nicht an die Maschine",
            t.region._alphaBool and t.region._alphaBool[1], "GEHEIM")
        u.UnitFrameUtil = alt
        Feuern("UNIT_FACTION", T1)
    end
end

-------------------------------------------------
-- 7. gruppennummer
-------------------------------------------------
do
    local t = Teil(1, "gruppennummer")
    if t then
        -- Kein Schlachtzug: leer.
        Feuern("GROUP_ROSTER_UPDATE")
        pruefe("7 ohne Schlachtzug steht eine Nummer da", t.region._text, "")
        -- Über UnitInRaid.
        lage.raid[T1] = 7
        lage.gruppe[7] = 2
        Feuern("GROUP_ROSTER_UPDATE")
        pruefe("7 die Gruppe kommt nicht an", t.region._text, "2")
        -- GEHEIM: GetRaidRosterInfo wird NICHT mit dem Geheimwert gerufen.
        welt.identitaetGeheim = true
        rosterRufe = {}
        Feuern("GROUP_ROSTER_UPDATE")
        pruefe("7 geheim: eine Nummer steht da", t.region._text, "")
        pruefe("7 geheim: GetRaidRosterInfo wird gerufen", #rosterRufe, 0)
        welt.identitaetGeheim = nil
        lage.raid[T1], lage.gruppe[7] = nil, nil
        -- AUS DEM TOKEN, ohne UnitInRaid zu fragen.
        pruefe("7 raid17 ist nicht der siebzehnte", Z.Raidplatz("raid17"), 17)
        pruefe("7 raid17pet gilt als Platz", Z.Raidplatz("raid17pet"), nil)
        pruefe("7 party2 gilt als Platz", Z.Raidplatz("party2"), nil)
        welt.identitaetGeheim = true
        pruefe("7 der Token braucht UnitInRaid", Z.Raidplatz("raid3"), 3)
        welt.identitaetGeheim = nil
        Feuern("GROUP_ROSTER_UPDATE")
    end
end

-------------------------------------------------
-- 8. Die Vorschau ohne Charakter, 9. der Vorrat
-------------------------------------------------
do
    local halter = u.CreateFrame("Frame", nil, u.UIParent)
    for _, name in ipairs(SECHS) do
        local e = {kennung = "v_" .. name, art = ART[name], quelle = name,
            anker = "CENTER", x = 0, y = 0, breite = 18, hoehe = 18,
            farbe = {1, 1, 1, 1}, an = true, wert = "", ebene = "ueber"}
        local fuellen = I.quellen[name].fuellen
        local t = I.Vorschau(halter, e, halter, "gruppe")
        wahr("8 " .. name .. ": keine Vorschau", t ~= nil)
        if t then
            -- Auf 0 gestellt, dann OHNE Charakter gefüllt: sichtbar.
            t.region._alpha = 0
            local ok, err = pcall(fuellen, t, e, nil)
            wahr("8 " .. name .. ": ohne Charakter wirft es: " .. tostring(err), ok)
            pruefe("8 " .. name .. ": die Vorschau ist unsichtbar", t.region._alpha, 1)
            if ART[name] == "text" then
                wahr("8 " .. name .. ": die Vorschau zeigt kein Wort",
                    type(t.region._text) == "string" and t.region._text ~= "")
            elseif ART[name] == "symbol" then
                wahr("8 " .. name .. ": die Vorschau zeigt kein Bild",
                    type(t.region._atlas) == "string")
            end
            -- 9. Der Vorrat.
            t.region._alpha = 0
            I.Loesen(t)
            pruefe("9 " .. name .. ": nach dem Lösen bleibt die Fläche unsichtbar",
                t.region._alpha, 1)
        end
    end
    -- Jede Art jeder Quelle füllt sich ohne Fehler -- mit und ohne
    -- Charakter. Die Kombinationen, die der Katalog nicht anlegt.
    for _, name in ipairs(SECHS) do
        for art in pairs(I.QuellenArten(name) or {}) do
            local e = {kennung = "a_" .. name .. art, art = art, quelle = name,
                anker = "CENTER", x = 0, y = 0, breite = 18, hoehe = 18,
                farbe = {1, 1, 1, 1}, an = true, wert = "", ebene = "ueber"}
            local t = I.Vorschau(halter, e, halter, "gruppe")
            if t then
                for _, c in ipairs({T1, "player", "target"}) do
                    local ok, err = pcall(I.quellen[name].fuellen, t, e, c)
                    wahr("8 " .. name .. "/" .. art .. " wirft auf " .. c .. ": "
                        .. tostring(err), ok)
                end
                I.Loesen(t)
            end
        end
    end
end

-------------------------------------------------
-- 10. Die zwei defensiven Aurengruppen
-------------------------------------------------
do
    local A = S.module.auren
    local FILTER = {aurenDefensiv = "HELPFUL|BIG_DEFENSIVE",
                    aurenExtern = "HELPFUL|EXTERNAL_DEFENSIVE"}
    local GRUPPE = {aurenDefensiv = "defensiv", aurenExtern = "extern"}
    local inListe = {}
    for _, q in ipairs(I.QUELLEN) do inListe[q] = true end
    for quelle, filter in pairs(FILTER) do
        wahr("10 " .. quelle .. " nicht in I.QUELLEN", inListe[quelle] == true)
        local arten = I.QuellenArten(quelle) or {}
        pruefe("10 " .. quelle .. ": trägt auren nicht", arten.auren, true)
        pruefe("10 " .. quelle .. ": trägt symbol", arten.symbol, nil)
        pruefe("10 " .. quelle .. ": Gruppe", A.SORTE[quelle] and A.SORTE[quelle].gruppe,
            GRUPPE[quelle])
        local neu = V.Hinzufuegen("gruppe", {kennung = "x_" .. quelle, art = "auren",
            quelle = quelle, anker = "RIGHT", x = -2, y = 0, symbolGroesse = 24,
            abstand = 2, an = true})
        wahr("10 " .. quelle .. ": nicht angelegt", type(neu) == "table")
        pruefe("10 " .. quelle .. ": Quelle zurückgefallen",
            type(neu) == "table" and neu.quelle, quelle)
    end
    Feuern("GROUP_ROSTER_UPDATE")
    pcall(A.AlleAnwenden or function() end)
    pcall(S.rahmen.knopf.AlleAuffrischen)
    -- Die Behälter: je Quelle eine Gruppe mit GENAU diesem Filter und
    -- OHNE die Karte der Entfernbaren.
    local gefunden = {}
    for _, f in ipairs(welt.rahmen or {}) do
        if f._art == "AuraContainer" and type(f._gruppen) == "table" then
            for quelle, name in pairs(GRUPPE) do
                local g = f._gruppen[name]
                if g then
                    gefunden[quelle] = (gefunden[quelle] or 0) + 1
                    pruefe("10 " .. quelle .. ": Filter", g.filter, FILTER[quelle])
                    local karte = type(g.optionen) == "table" and g.optionen.candidateFilters or nil
                    pruefe("10 " .. quelle .. ": trägt Entfernarten",
                        type(karte) == "table" and karte.includeDispelTypes or nil, nil)
                    pruefe("10 " .. quelle .. ": trägt die Dispel-Richtlinie",
                        type(karte) == "table" and karte.processedAuraType or nil, nil)
                end
            end
        end
    end
    for quelle in pairs(FILTER) do
        wahr("10 " .. quelle .. ": kein Behälter am Knopf (" .. tostring(gefunden[quelle]) .. ")",
            (gefunden[quelle] or 0) >= 5)
    end
    -- Der Bericht nennt sie mit ihrem Filter und wirft nicht.
    local ok, z = pcall(A.Bericht)
    wahr("10 der Bericht wirft: " .. tostring(z), ok)
    if ok and type(z) == "table" then
        local text = table.concat(z, "\n")
        wahr("10 der Bericht nennt BIG_DEFENSIVE nicht", text:find("BIG_DEFENSIVE", 1, true) ~= nil)
        wahr("10 der Bericht nennt EXTERNAL_DEFENSIVE nicht",
            text:find("EXTERNAL_DEFENSIVE", 1, true) ~= nil)
    end
end

-------------------------------------------------
-- 11. BOSS-DEBUFFS (0.145.0): eine Gruppe mit isBossAura = true, und
--     der Debuff-Indikator daneben laesst sie aus.
-------------------------------------------------
do
    local A = S.module.auren
    local inListe = {}
    for _, q in ipairs(I.QUELLEN) do inListe[q] = true end
    wahr("11 aurenBoss nicht in I.QUELLEN", inListe["aurenBoss"] == true)
    pruefe("11 trägt auren nicht", (I.QuellenArten("aurenBoss") or {}).auren, true)
    pruefe("11 Gruppe", A.SORTE["aurenBoss"] and A.SORTE["aurenBoss"].gruppe, "boss")
    local zahl = 0
    for _, e in ipairs(D.KATALOG) do
        if type(e.vorgabe) == "table" and e.vorgabe.quelle == "aurenBoss" then
            zahl = zahl + 1
            pruefe("11 Katalogname", e.name, "Boss-Debuffs")
        end
    end
    pruefe("11 ein Katalogeintrag", zahl, 1)
    -- Ohne Boss-Indikator filtert der Debuff-Indikator NICHT nach dem
    -- Kennzeichen.
    -- NUR DIE KNOEPFE DER GRUPPE: andere Rahmen haben ihre eigenen
    -- Debuff-Indikatoren und keinen Boss-Nachbarn.
    local function Karten()
        local boss, debuff = {}, {}
        for knopf, satz in pairs(A.behaelter) do
            if knopf.rahmen == "gruppe" then
                local b = satz["x_boss"]
                if b and b.rahmen._gruppen["boss"] then
                    boss[#boss + 1] = b.rahmen._gruppen["boss"]
                end
                b = satz["x_debuffs"]
                if b and b.rahmen._gruppen["debuffs"] then
                    debuff[#debuff + 1] = b.rahmen._gruppen["debuffs"]
                end
            end
        end
        return boss, debuff
    end
    local d0 = V.Hinzufuegen("gruppe", {kennung = "x_debuffs", art = "auren",
        quelle = "aurenDebuffs", anker = "TOPLEFT", x = 2, y = -2,
        symbolGroesse = 18, abstand = 2, an = true})
    wahr("11 Debuff-Indikator nicht angelegt", type(d0) == "table")
    Feuern("GROUP_ROSTER_UPDATE")
    A.Anwenden(); S.kern.kampf.Nachholen()
    pcall(S.rahmen.knopf.AlleAuffrischen)
    pruefe("11 ohne Boss-Indikator", A.HatBossIndikator("gruppe"), false)
    local _, deb = Karten()
    wahr("11 keine Debuff-Gruppe", #deb >= 5)
    for _, g in ipairs(deb) do
        local k = g.optionen.candidateFilters or {}
        pruefe("11 Debuffs ohne Boss-Nachbar: isBossAura", k.isBossAura, nil)
    end
    local neu = V.Hinzufuegen("gruppe", {kennung = "x_boss", art = "auren",
        quelle = "aurenBoss", anker = "BOTTOM", x = 0, y = 2, symbolGroesse = 26,
        abstand = 2, an = true})
    wahr("11 nicht angelegt", type(neu) == "table")
    pruefe("11 Quelle zurückgefallen", type(neu) == "table" and neu.quelle, "aurenBoss")
    Feuern("GROUP_ROSTER_UPDATE")
    A.Anwenden(); S.kern.kampf.Nachholen()
    pcall(S.rahmen.knopf.AlleAuffrischen)
    pruefe("11 mit Boss-Indikator", A.HatBossIndikator("gruppe"), true)
    local boss, deb2 = Karten()
    wahr("11 kein Boss-Behälter am Knopf (" .. #boss .. ")", #boss >= 5)
    for _, g in ipairs(boss) do
        pruefe("11 Boss: Filter", g.filter, "HARMFUL")
        local k = g.optionen.candidateFilters or {}
        pruefe("11 Boss: isBossAura", k.isBossAura, true)
        pruefe("11 Boss: Kennungsliste", k.includeSpellIDs, nil)
        pruefe("11 Boss: Entfernarten", k.includeDispelTypes, nil)
        pruefe("11 Boss: isBossOrRoleAura", k.isBossOrRoleAura, nil)
    end
    for _, g in ipairs(deb2) do
        local k = g.optionen.candidateFilters or {}
        pruefe("11 Debuffs neben Boss: isBossAura", k.isBossAura, false)
    end
    -- Ausgeschaltet zählt er nicht.
    V.Setzen("gruppe", "x_boss", "an", false)
    pruefe("11 ausgeschaltet", A.HatBossIndikator("gruppe"), false)
    local ok, z = pcall(A.Bericht)
    wahr("11 der Bericht wirft: " .. tostring(z), ok)
    if ok and type(z) == "table" then
        wahr("11 der Bericht nennt isBossAura nicht",
            table.concat(z, "\n"):find("isBossAura", 1, true) ~= nil)
    end
end

print("---- sechs_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
