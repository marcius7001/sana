--[[
klickweder_dry: die kurze Zauberliste und Zauber, die "weder noch" sind
(0.168.1).

Gemeldet mit Bild: "wieso wird Magiebannung nicht in der Liste
angezeigt?" -- gemessen im Spiel: C_Spell.IsSpellHelpful(527) = false
UND C_Spell.IsSpellHarmful(527) = false.

  1. Z.Freundlich: hilfreich ja; weder noch JA; schädlich nein.
  2. Unlesbares und ein Client ohne IsSpellHarmful: die alte Antwort.
  3. Ohne IsSpellHelpful weiter nichts.
  4. Die Liste selbst: der Zauber "weder noch" steht in der kurzen
     Liste, der schädliche nicht, und in der vollen stehen alle.
]]
local WURZEL = os.getenv("SANA") or ".."
local TOC = os.getenv("TOC") or "Sana.toc"
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local fehler = 0
local function pruefe(t, ist, soll)
    if ist ~= soll then
        print("FEHLER: " .. t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
        fehler = fehler + 1
    end
end

local HEILEN, BANNEN, PEIN = 2050, 527, 585
local function Welt(zusatz)
    local w = {
        print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        name = "Nolaf", klasse = "PRIEST", kraftTyp = 0, kraftToken = "MANA",
        zeiger = {0, 0}, keineVorlagen = os.getenv("KARG") == "1",
        verbunden = true, rolle = "HEALER",
        zauberbuch = {
            {name = "Heilig", eintraege = {
                {kennung = HEILEN, name = "Geringes Heilen"},
                {kennung = PEIN, name = "Göttliche Pein"}}},
            {name = "Disziplin", eintraege = {
                {kennung = BANNEN, name = "Magiebannung"}}}},
        zauber = {[HEILEN] = "Geringes Heilen", [BANNEN] = "Magiebannung",
                  [PEIN] = "Göttliche Pein"},
        freundlich = {[HEILEN] = true},
        weder = {[BANNEN] = true},
    }
    for k, v in pairs(zusatz or {}) do w[k] = v end
    return w
end
local function Laden(zusatz)
    local welt = Welt(zusatz)
    local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
    for _, e in ipairs({"ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
        local liste = {}
        for i, f in ipairs(welt.rahmen or {}) do liste[i] = f end
        for _, f in ipairs(liste) do
            if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
                pcall(f._skripte.OnEvent, f, e, "Sana")
            end
        end
    end
    return S, u, welt
end

-- 1.
do
    local S = Laden()
    local Z = S.klick
    pruefe("1 hilfreich", Z.Freundlich(HEILEN), true)
    pruefe("1 WEDER NOCH FEHLT (Magiebannung)", Z.Freundlich(BANNEN), true)
    pruefe("1 schädlich steht drin", Z.Freundlich(PEIN), false)
    -- 4. Die Liste.
    local function Hat(rahmen, kennung)
        for _, e in ipairs(S.klick.Zauberliste(rahmen) or {}) do
            if e.kennung == kennung or e.wert == kennung then return true end
        end
        return false
    end
    if #(S.klick.Zauberliste("gruppe") or {}) > 0 then
        pruefe("4 gruppe: Heilen", Hat("gruppe", HEILEN), true)
        pruefe("4 gruppe: MAGIEBANNUNG FEHLT", Hat("gruppe", BANNEN), true)
        pruefe("4 gruppe: Göttliche Pein steht drin", Hat("gruppe", PEIN), false)
        pruefe("4 ziel: Göttliche Pein fehlt", Hat("ziel", PEIN), true)
        pruefe("4 ziel: Magiebannung fehlt", Hat("ziel", BANNEN), true)
    else
        print("FEHLER: 4 INSTRUMENT: die Liste der Gruppe ist leer")
        fehler = fehler + 1
    end
end
-- 2.
do
    local S = Laden({schaedlichGeheim = true})
    pruefe("2 unlesbar: weder noch gilt als freundlich", S.klick.Freundlich(BANNEN), false)
    pruefe("2 unlesbar: hilfreich bleibt", S.klick.Freundlich(HEILEN), true)
    S = Laden({ohneHarmful = true})
    pruefe("2 ohne IsSpellHarmful: weder noch gilt als freundlich", S.klick.Freundlich(BANNEN), false)
    pruefe("2 ohne IsSpellHarmful: hilfreich bleibt", S.klick.Freundlich(HEILEN), true)
end
-- 3.
do
    local S = Laden({ohneHelpful = true})
    pruefe("3 ohne IsSpellHelpful: hilfreich", S.klick.Freundlich(HEILEN), false)
    pruefe("3 ohne IsSpellHelpful: weder noch", S.klick.Freundlich(BANNEN), false)
end

print(fehler == 0 and "---- klickweder_dry: alles gut" or ("---- klickweder_dry: " .. fehler .. " FEHLER"))
os.exit(fehler == 0 and 0 or 1)
