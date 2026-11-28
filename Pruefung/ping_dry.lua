--[==[
Trockenlauf 0.168.32: Pings auf Sanas Unitframes.

  1. Mit Blizzards Vorlagen: der Knopf ist Ping-Ziel (Attribut
     "ping-receiver") und BLEIBT ein geschützter Knopf.
  2. Das Ping-Zeichen sagt ja zur GUID seiner Einheit und nein zu
     jeder anderen; eine geheime GUID passt nie; ein leerer Knopf
     passt nie.
  3. Ein Client ohne die Vorlagen: Knöpfe wie bisher, kein Fehler.
  4. Das Mixin ist da, die Vorlage wirft: Knöpfe wie bisher.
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
        verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
        guid = {player = "Player-1-A", party1 = "Player-1-B", party2 = "Player-1-C"}}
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
    local function Knopf(einheit)
        for _, k in ipairs(S.rahmen.gruppe.knoepfe) do
            if k.zustand.charakter == einheit then return k end
        end
    end
    return S, u, welt, Feuern, Knopf
end

-- 1. und 2. Mit den Vorlagen.
do
    local S, u, welt, Feuern, Knopf = Welt({ping = true})
    local k = Knopf("party1")
    wahr("0 kein Knopf für party1 -- nichts geprüft", k ~= nil)
    if k then
        pruefe("1 der Knopf ist kein Ping-Ziel", k:GetAttribute("ping-receiver"), true)
        pruefe("1 der Knopf ist nicht mehr geschützt", k._geschuetzt, true)
        pruefe("1 der Knopf verlor seine Einheit", k:GetAttribute("unit"), "party1")
        local n = 0
        for knopf in pairs(S.rahmen.knopf.alle) do
            n = n + 1
            wahr("1 ein Knopf ohne Ping-Vorlage: " .. tostring(knopf.rahmen), knopf._pingbar == true)
            -- In der kargen Welt wirft jede fremde Vorlage -- dann
            -- gibt es das Zeichen nicht, und das ist richtig.
            if not KARG then
                wahr("1 ein Knopf ohne Ping-Zeichen: " .. tostring(knopf.rahmen), type(knopf.ping) == "table")
            end
        end
        wahr("1 keine Knöpfe", n > 0)

        local p = k.ping
        if type(p) == "table" then
            pruefe("2 die eigene GUID passt nicht", p:IsGUIDMatch("Player-1-B"), true)
            pruefe("2 eine fremde GUID passt", p:IsGUIDMatch("Player-1-C"), false)
            pruefe("2 keine GUID passt", p:IsGUIDMatch(nil), false)
            local ok, wie = pcall(p.IsGUIDMatch, p, Stube.GEHEIMZAHL)
            wahr("2 ein Geheimwert wirft: " .. tostring(wie), ok)
            pruefe("2 ein Geheimwert passt", ok and wie, false)
            -- Die GUID der Einheit ist geheim.
            welt.identitaetGeheim = true
            ok, wie = pcall(p.IsGUIDMatch, p, "Player-1-B")
            wahr("2 mit geheimer Identität wirft es: " .. tostring(wie), ok)
            pruefe("2 mit geheimer Identität passt etwas", ok and wie, false)
            welt.identitaetGeheim = false
            -- Der Knopf ist leer.
            local alt = k.zustand.charakter
            k.zustand.charakter = nil
            pruefe("2 ein leerer Knopf passt", p:IsGUIDMatch("Player-1-B"), false)
            k.zustand.charakter = alt
        end
        pruefe("1 es wurde geworfen", S.kern.kampf.geworfen or 0, 0)
    end
end

-- 3. Ohne die Vorlagen.
do
    local S, u, welt, Feuern, Knopf = Welt()
    local k = Knopf("party1")
    wahr("3 kein Knopf", k ~= nil)
    if k then
        pruefe("3 ohne die Vorlage ein Ping-Ziel", k:GetAttribute("ping-receiver"), nil)
        pruefe("3 ohne die Vorlage ein Ping-Zeichen", k.ping, nil)
        pruefe("3 der Knopf ist nicht geschützt", k._geschuetzt, true)
    end
    pruefe("3 es wurde geworfen", S.kern.kampf.geworfen or 0, 0)
    -- Ohne das Mixin wird die Vorlage gar nicht erst versucht: ein
    -- Bau, der wirft, kann im Spiel einen halben Rahmen hinterlassen.
    pruefe("3 ohne das Mixin wurde die Vorlage versucht", welt.pingAbgelehnt, nil)
end

-- 4. Das Mixin ist da, die Vorlage wirft: Knöpfe wie bisher.
do
    local S, u, welt, Feuern, Knopf = Welt({ping = true, pingVorlageFehlt = true})
    local k = Knopf("party1")
    wahr("4 ohne die Vorlage gibt es keinen Knopf mehr", k ~= nil)
    if k then
        pruefe("4 der Knopf ist nicht geschützt", k._geschuetzt, true)
        pruefe("4 der Knopf ist trotzdem Ping-Ziel", k:GetAttribute("ping-receiver"), nil)
        pruefe("4 der Knopf verlor seine Einheit", k:GetAttribute("unit"), "party1")
    end
    pruefe("4 es wurde geworfen", S.kern.kampf.geworfen or 0, 0)
end

print("---- ping_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
