--[==[
Trockenlauf 0.168.30: die alternative Kraft im Ressourcenbalken.

Blizzards Gruppenrahmen zeigt die Sonderleiste mancher Bosskämpfe an
der Stelle der gewöhnlichen Ressource (CompactUnitFrame.lua:741-748):
  barInfo and barInfo.showOnRaid and (UnitInParty or UnitInRaid)

  1. Gewöhnlich: kein Typ gefragt, die Farbe der Ressource.
  2. Die alternative Kraft kommt (UNIT_POWER_BAR_SHOW): Typ 10, ihr
     Wert und ihr Maximum, Blizzards Farbe.
  3. Der Nachbar bleibt bei seiner Ressource.
  4. Sie ändert sich (UNIT_POWER_UPDATE): der neue Wert.
  5. Sie geht (UNIT_POWER_BAR_HIDE): alles zurück.
  6. showOnRaid ist aus: bleibt bei der Ressource.
  7. Die Einheit gehört nicht zur Gruppe: bleibt bei der Ressource.
  8. Ein Client ohne GetUnitPowerBarInfo: kein Fehler.
]==]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll)) end
end
local function wahr(t, ist) if not ist then melde(t) end end

local function Welt(zusatz)
    local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        kraft = 40, name = "Priester", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, zeit = 100, keineVorlagen = KARG,
        verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {}}
    for k, v in pairs(zusatz or {}) do welt[k] = v end
    local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
    local function Feuern(e, ...)
        local liste = {}
        for i, f in ipairs(welt.rahmen or {}) do liste[i] = f end
        for _, f in ipairs(liste) do
            if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
                local ok, wie = pcall(f._skripte.OnEvent, f, e, ...)
                if not ok then melde(e .. " wirft: " .. tostring(wie)) end
            end
        end
    end
    Feuern("ADDON_LOADED", "Sana")
    Feuern("PLAYER_LOGIN")
    Feuern("PLAYER_ENTERING_WORLD", true, false)
    Feuern("GROUP_ROSTER_UPDATE")
    S.kern.kampf.Nachholen()
    local V = S.kern.vorlage
    -- Ein eigener Balken, falls die Vorlage keinen hat.
    local hat = false
    for _, e in ipairs(V.Indikatoren("gruppe")) do
        if e.art == "ressourcen" and e.an ~= false then hat = true end
    end
    if not hat then
        local e = V.NeuerEintrag("akraft")
        e.art, e.quelle, e.an = "ressourcen", "ressourcen", true
        e.breite, e.hoehe = 60, 4
        V.Hinzufuegen("gruppe", e)
        S.kern.kampf.Nachholen()
    end
    local function Balken(nr)
        local k = S.rahmen.gruppe.knoepfe[nr]
        local satz = k and k.teile["ressourcen"]
        if type(satz) ~= "table" then return nil end
        for _, b in pairs(satz) do return b end
        return nil
    end
    return S, u, welt, Feuern, Balken
end

local function Farbe(b)
    local f = b._balkenFarbe or {}
    return string.format("%.1f/%.1f/%.1f", f[1] or -1, f[2] or -1, f[3] or -1)
end
local ALT = "0.7/0.7/0.6"

local S, u, welt, Feuern, Balken = Welt()
local k1, k2 = S.rahmen.gruppe.knoepfe[1], S.rahmen.gruppe.knoepfe[2]
local T1, T2 = k1 and k1.zustand.charakter, k2 and k2.zustand.charakter
local b1, b2 = Balken(1), Balken(2)
wahr("0 keine zwei Balken -- der Lauf prüfte nichts",
    b1 and b2 and type(T1) == "string" and type(T2) == "string")

if b1 and b2 then
    -- 1. Gewöhnlich.
    Feuern("UNIT_POWER_UPDATE", T1, "MANA")
    pruefe("1 gewöhnlich wird ein Typ gefragt", welt.kraftGefragt[T1], "keiner")
    pruefe("1 der Wert", b1._wert, 40)
    local gewoehnlich = Farbe(b1)
    wahr("1 die gewöhnliche Farbe ist die der alternativen Kraft", gewoehnlich ~= ALT)

    -- 2. Sie kommt.
    welt.altKraft = {[T1] = {30, 120, true}}
    Feuern("UNIT_POWER_BAR_SHOW", T1)
    pruefe("2 der gefragte Typ", welt.kraftGefragt[T1], 10)
    pruefe("2 der Wert", b1._wert, 30)
    pruefe("2 das Maximum", b1._max, 120)
    pruefe("2 die Farbe", Farbe(b1), ALT)

    -- 3. Der Nachbar.
    Feuern("UNIT_POWER_UPDATE", T2, "MANA")
    pruefe("3 der Nachbar wird nach Typ 10 gefragt", welt.kraftGefragt[T2], "keiner")
    pruefe("3 der Nachbar zeigt den fremden Wert", b2._wert, 40)
    wahr("3 der Nachbar trägt die Farbe der alternativen Kraft", Farbe(b2) ~= ALT)

    -- 4. Sie ändert sich.
    welt.altKraft[T1][1] = 77
    Feuern("UNIT_POWER_UPDATE", T1, "ALTERNATE")
    pruefe("4 der neue Wert", b1._wert, 77)
    -- Auch ein voller Neuaufbau bleibt dabei.
    Feuern("GROUP_ROSTER_UPDATE")
    S.kern.kampf.Nachholen()
    local b1neu = Balken(1) or b1
    pruefe("4 nach dem Auffrischen der Gruppe: Farbe", Farbe(b1neu), ALT)
    pruefe("4 nach dem Auffrischen der Gruppe: Wert", b1neu._wert, 77)
    b1 = b1neu

    -- 5. Sie geht.
    welt.altKraft = nil
    Feuern("UNIT_POWER_BAR_HIDE", T1)
    pruefe("5 danach wird weiter Typ 10 gefragt", welt.kraftGefragt[T1], "keiner")
    pruefe("5 der Wert", b1._wert, 40)
    pruefe("5 das Maximum", b1._max, 100)
    pruefe("5 die Farbe ist nicht zurück", Farbe(b1), gewoehnlich)

    -- 6. showOnRaid ist aus.
    welt.altKraft = {[T1] = {30, 120, false}}
    Feuern("UNIT_POWER_BAR_SHOW", T1)
    pruefe("6 ohne showOnRaid: Typ", welt.kraftGefragt[T1], "keiner")
    pruefe("6 ohne showOnRaid: Farbe", Farbe(b1), gewoehnlich)

    -- 7. Nicht in der Gruppe.
    welt.altKraft = {[T1] = {30, 120, true}}
    welt.nichtInGruppe = {[T1] = true}
    Feuern("UNIT_POWER_BAR_SHOW", T1)
    pruefe("7 nicht in der Gruppe: Typ", welt.kraftGefragt[T1], "keiner")
    pruefe("7 nicht in der Gruppe: Farbe", Farbe(b1), gewoehnlich)
    welt.nichtInGruppe = nil
    pruefe("7 es wurde geworfen", S.kern.kampf.geworfen or 0, 0)
end

-- 8. Ein Client ohne die Abfrage.
do
    local S8, u8, w8, Feuern8, Balken8 = Welt({ohneAltKraft = true})
    local b = Balken8(1)
    wahr("8 kein Balken", b ~= nil)
    local k = S8.rahmen.gruppe.knoepfe[1]
    Feuern8("UNIT_POWER_UPDATE", k.zustand.charakter, "MANA")
    pruefe("8 ohne die Abfrage wurde geworfen", S8.kern.kampf.geworfen or 0, 0)
    if b then pruefe("8 der Wert", b._wert, 40) end
end

print("---- altkraft_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
