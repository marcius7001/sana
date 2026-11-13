--[[
blockliste_dry: die Blockliste der Buff-Indikatoren (0.102.0).

  1. Gelernt wird JEDER Buff, nicht nur der lange; die Dauerbuffs
     bleiben, was sie waren.
  2. Die Namensliste: geteilt an ";", ohne Leeres, ohne Doppeltes.
  3. Buff-Indikator: ein geblockter Name landet mit ALLEN gelernten
     Rängen in excludeSpellIDs -- neben den Nachbarn.
  4. Dauerbuff-Indikator: der geblockte Name fehlt in includeSpellIDs.
  5. Ein später gelernter Rang eines geblockten Namens kommt von selbst
     dazu.
  6. Leeren hebt den Block auf.
  7. Der Designer hat beide Listen, und sie schreiben "ausNamen".

WAS DIE ATTRAPPE NICHT KANN: zeigen, dass der Client den Filter
befolgt. Geprüft ist die Karte, die er bekommt.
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

local MAL1, MAL2, HOT, SEELE = 1126, 5232, 774, 1243
local welt = {print = function() end, gruppe = 0, leben = 70, lebenMax = 100,
    name = "Alda", klasse = "DRUID", kraftTyp = 0, kraftToken = "MANA",
    zeiger = {0, 0}, keineVorlagen = KARG, verbunden = true, rolle = "HEALER",
    zauberName = {[MAL1] = "Mal der Wildnis", [MAL2] = "Mal der Wildnis",
                  [HOT] = "Verjüngung", [SEELE] = "Machtwort: Seelenstärke"},
    buffs = {player = {
        {spellId = MAL1, duration = 1800, name = "Mal der Wildnis"},
        {spellId = HOT, duration = 12, name = "Verjüngung"},
    }}}
local S, u = Stube.Laden(WURZEL, DATEIEN, welt)
local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            local ok, err = pcall(f._skripte.OnEvent, f, ereignis, ...)
            if not ok then melde("OnEvent " .. ereignis .. " wirft: " .. tostring(err)) end
        end
    end
end
Feuern("ADDON_LOADED", "Sana")
Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD", true, false)


local A = S.module.auren
local V = S.kern.vorlage
local G = S.rahmen.gruppe

if not (type(A) == "table" and A.Kann and A.Kann()) then
    print("---- blockliste_dry" .. (KARG and " (karg)" or "") .. ": alles gut (keine Behälter)")
    os.exit(0)
end

-------------------------------------------------
-- 1. Gelernt wird jeder Buff
-------------------------------------------------
Feuern("UNIT_AURA", "player")
do
    local alle, dauer = A.BuffKarte(), A.DauerKarte()
    pruefe("1 DER KURZE BUFF IST NICHT GELERNT", alle[HOT], true)
    pruefe("1 der lange Buff fehlt in der Gesamtliste", alle[MAL1], true)
    pruefe("1 der kurze Buff gilt als Dauerbuff", dauer[HOT], nil)
    pruefe("1 der lange Buff ist kein Dauerbuff mehr", dauer[MAL1], true)
    pruefe("1 die Namen aller Buffs", table.concat(A.BuffNamen(false), "|"),
        "Mal der Wildnis|Verjüngung")
    pruefe("1 die Namen der Dauerbuffs", table.concat(A.BuffNamen(true), "|"),
        "Mal der Wildnis")
end

-------------------------------------------------
-- 2. Die Namensliste
-------------------------------------------------
do
    pruefe("2 leer ist nicht nil", A.Namensmenge(""), nil)
    pruefe("2 nur Trenner ist nicht nil", A.Namensmenge(" ; ;"), nil)
    local m = A.Namensmenge("Mal der Wildnis; Verjüngung ;;Mal der Wildnis")
    local n = 0
    for _ in pairs(m) do n = n + 1 end
    pruefe("2 nicht zwei Namen", n, 2)
    pruefe("2 der Rand ist nicht abgeschnitten", m["Verjüngung"], true)
    -- Ein Name mit Doppelpunkt bleibt ganz.
    pruefe("2 ein Doppelpunkt trennt", A.Namensmenge("Machtwort: Seelenstärke")
        ["Machtwort: Seelenstärke"], true)
end

-- Die Vorlage "gruppe": ein Buff- und ein Dauerbuff-Indikator.
local KB, KD = "aurenbuffs", "aurendauer"
wahr("INSTRUMENT: kein Buff-Indikator in der Vorlage", V.Finden("gruppe", KB) ~= nil)
if not V.Finden("gruppe", KD) then
    V.Hinzufuegen("gruppe", {kennung = KD, art = "auren", quelle = "aurenBuffs",
        dauerbuffs = true, an = true, ebene = "ueber"})
end
V.Setzen("gruppe", KB, "dauerbuffs", false)
V.Setzen("gruppe", KB, "kennungen", "")
A.Anwenden()
local knopf = G.knoepfe[1]
local function Filter(kennung)
    local b = A.behaelter[knopf] and A.behaelter[knopf][kennung]
    if not b then return nil end
    local g = b.rahmen._gruppen and b.rahmen._gruppen[b.gruppe]
    return g and g.optionen and g.optionen.candidateFilters or nil
end
wahr("INSTRUMENT: kein Filter am Buff-Indikator", type(Filter(KB)) == "table")
wahr("INSTRUMENT: kein Filter am Dauerbuff-Indikator", type(Filter(KD)) == "table")

-------------------------------------------------
-- 3. Buff-Indikator
-------------------------------------------------
do
    -- Vorher: der Nachbar (Dauerbuffs) ist ausgeschlossen, der HoT nicht.
    local aus = Filter(KB).excludeSpellIDs or {}
    pruefe("3 INSTRUMENT: der HoT ist schon ausgeschlossen", aus[HOT], nil)
    pruefe("3 INSTRUMENT: der Nachbar ist nicht ausgeschlossen", aus[MAL1], true)
    V.Setzen("gruppe", KB, "ausNamen", "Verjüngung")
    A.Anwenden()
    aus = Filter(KB).excludeSpellIDs or {}
    pruefe("3 DER GEBLOCKTE BUFF IST NICHT AUSGESCHLOSSEN", aus[HOT], true)
    pruefe("3 der Nachbar ist nicht mehr ausgeschlossen", aus[MAL1], true)
    pruefe("3 der Buff-Indikator bekommt eine Einschlussliste",
        Filter(KB).includeSpellIDs, nil)
end

-------------------------------------------------
-- 4. Dauerbuff-Indikator
-------------------------------------------------
do
    local ein = Filter(KD).includeSpellIDs or {}
    pruefe("4 INSTRUMENT: der Dauerbuff ist nicht eingeschlossen", ein[MAL1], true)
    V.Setzen("gruppe", KD, "ausNamen", "Mal der Wildnis")
    A.Anwenden()
    ein = Filter(KD).includeSpellIDs
    wahr("4 die Einschlussliste ist weg -- dann zeigte er ALLES", type(ein) == "table")
    pruefe("4 DER GEBLOCKTE DAUERBUFF IST NOCH EINGESCHLOSSEN", (ein or {})[MAL1], nil)
end

-------------------------------------------------
-- 5. Ein später gelernter Rang
-------------------------------------------------
do
    -- Rang 2 kommt dazu, und ein zweiter langer Buff.
    welt.buffs.player = {
        {spellId = MAL2, duration = 1800, name = "Mal der Wildnis"},
        {spellId = SEELE, duration = 1800, name = "Machtwort: Seelenstärke"},
    }
    welt.zeit = 2000
    Feuern("UNIT_AURA", "player")
    pruefe("5 INSTRUMENT: Rang 2 ist nicht gelernt", A.DauerKarte()[MAL2], true)
    local ein = Filter(KD).includeSpellIDs or {}
    pruefe("5 DER NEUE RANG DES GEBLOCKTEN NAMENS IST EINGESCHLOSSEN", ein[MAL2], nil)
    pruefe("5 ein anderer Dauerbuff fehlt", ein[SEELE], true)
    local n = 0
    for _ in pairs(A.GeblockteKennungen({ausNamen = "Mal der Wildnis"})) do n = n + 1 end
    pruefe("5 nicht beide Ränge geblockt", n, 2)
    -- Dasselbe für einen KURZEN Buff: dort stößt nur die Blockliste
    -- den Neubau an (ein Dauerbuff täte es ohnehin).
    welt.zauberName[1058] = "Verjüngung"
    welt.buffs.player = {{spellId = 1058, duration = 12, name = "Verjüngung"}}
    welt.zeit = 3000
    Feuern("UNIT_AURA", "player")
    pruefe("5 INSTRUMENT: der neue kurze Rang ist nicht gelernt", A.BuffKarte()[1058], true)
    pruefe("5 DER NEUE KURZE RANG IST NICHT AUSGESCHLOSSEN",
        (Filter(KB).excludeSpellIDs or {})[1058], true)
end

-------------------------------------------------
-- 6. Leeren
-------------------------------------------------
do
    V.Setzen("gruppe", KD, "ausNamen", "")
    V.Setzen("gruppe", KB, "ausNamen", "")
    A.Anwenden()
    pruefe("6 nach dem Leeren fehlt der Dauerbuff weiter",
        (Filter(KD).includeSpellIDs or {})[MAL1], true)
    pruefe("6 nach dem Leeren ist der HoT weiter ausgeschlossen",
        (Filter(KB).excludeSpellIDs or {})[HOT], nil)
end

-------------------------------------------------
-- 7. Der Designer
-------------------------------------------------
do
    local q = io.open(WURZEL .. "/Oberflaeche/Designer.lua", "rb")
    local text = q:read("*a") q:close()
    wahr("7 keine Reihe zum Ausblenden", text:find('Reihe("aurenBlocken"', 1, true) ~= nil)
    wahr("7 keine Reihe zum Zurückholen", text:find('Reihe("aurenFreigeben"', 1, true) ~= nil)
    wahr("7 die Listen schreiben nicht ausNamen",
        text:find('Schreiben("ausNamen"', 1, true) ~= nil)
    -- Das Feld gehört zur Vorlage, mit leerer Vorgabe.
    local gefunden = false
    for _, f in ipairs(V.FELDER) do
        if f.name == "ausNamen" and f.art == "text" then gefunden = true end
    end
    wahr("7 ausNamen ist kein Feld der Vorlage", gefunden)
    pruefe("7 die Vorgabe ist nicht leer", V.Finden("gruppe", KB).ausNamen, "")
end

print("---- blockliste_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
