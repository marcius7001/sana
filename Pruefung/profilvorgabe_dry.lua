--[==[
Trockenlauf 0.168.7: der Profilblock der Revision von 0.168.1.

  1. Ein neues, leeres Profil bekommt beim Wechsel die Vorgabe-Auren
     (Buffs, Debuffs, Entfernbar) -- in jeder Vorlage, die sie auch im
     ersten Profil hat. Wer eine dort löscht, bekommt sie nicht zurück.
  2. Wer sich mit einem ANDEREN Profil anmeldet, als in SanaDB liegt,
     hat danach dessen Aktionsliste (an/aus, Ereignisse) und dessen
     Vorgabe-Auren -- nicht die des Charakters davor.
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

local function Welt(vorher)
    local welt = {
        print = function() end, gruppe = 5, leben = 70, lebenMax = 100, kraft = 40,
        name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
        verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
    }
    local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
    if vorher then vorher(u) end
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
    return S, u, welt
end

-------------------------------------------------
-- 1. Der Wechsel in ein leeres Profil
-------------------------------------------------
local S, u = Welt()
local V, P, A = S.kern.vorlage, S.kern.profil, S.module.auren
-- Was das erste Profil an Vorgabe-Auren hat, je Vorlage.
local soll, zahl = {}, 0
for _, art in ipairs(V.ARTEN) do
    for _, vorgabe in ipairs(A.VORGABEN) do
        if V.Finden(art, vorgabe.kennung) then
            soll[art .. "/" .. vorgabe.kennung] = true
            zahl = zahl + 1
        end
    end
end
local mitAuren = S.rahmen.indikator.QuelleTraegt("aurenBuffs", "auren")
if mitAuren then
    wahr("1 INSTRUMENT: das erste Profil hat keine Vorgabe-Auren", zahl >= 3)
end
wahr("1 Leer anlegen", (P.Neu("Leer")))
pruefe("1 wechseln", (P.Wechseln("Leer")), true)
S.kern.kampf.Nachholen()
pruefe("1 Leer aktiv", P.Aktiv(), "Leer")
for schluessel in pairs(soll) do
    local art, kennung = schluessel:match("^(.-)/(.+)$")
    wahr("1 dem leeren Profil fehlt " .. schluessel, V.Finden(art, kennung))
end
local gelaufen = false
for _, s in ipairs(S.ProfilSchritte or {}) do
    if s == "auren.vorgabe" then gelaufen = true end
    wahr("1 Schritt mit Fehler: " .. s, not s:find("FEHLER", 1, true))
end
wahr("1 der Schritt auren.vorgabe ist nicht gelaufen", gelaufen)
-- Löschen, weg und zurück.
if soll["gruppe/aurenbuffs"] then
    wahr("1 entfernen", V.Entfernen("gruppe", "aurenbuffs"))
    pruefe("1 zurück", (P.Wechseln("Standard")), true)
    S.kern.kampf.Nachholen()
    wahr("1 Standard hat sie noch", V.Finden("gruppe", "aurenbuffs"))
    pruefe("1 wieder nach Leer", (P.Wechseln("Leer")), true)
    S.kern.kampf.Nachholen()
    pruefe("1 gelöscht bleibt gelöscht", V.Finden("gruppe", "aurenbuffs") and true or false, false)
    wahr("1 die anderen sind noch da", V.Finden("gruppe", "aurendebuffs"))
end

-------------------------------------------------
-- 2. Anmelden mit einem anderen Profil, als in SanaDB liegt
-------------------------------------------------
-- In SanaDB liegt "Standard" (Aktionsliste aus, Vorgabe); der
-- Charakter will "Zwei", und dort ist sie an.
local S2, u2 = Welt(function(u)
    u._G.SanaDB = {}
    u._G.SanaProfile = {
        inDB = "Standard",
        profile = {Zwei = {aktionen = {an = true}}},
        charaktere = {["Nolaf - Thrall"] = "Zwei"},
        eigen = {["Nolaf - Thrall"] = true},
    }
    u.SanaDB, u.SanaProfile = u._G.SanaDB, u._G.SanaProfile
end)
local M2, V2 = S2.module.aktionen, S2.kern.vorlage
pruefe("2 INSTRUMENT: das Profil des Charakters ist nicht eingehängt", S2.kern.profil.Aktiv(), "Zwei")
pruefe("2 INSTRUMENT: die Aktionsliste ist im Profil nicht an", M2.An(), true)
pruefe("2 die Aktionsliste hört nicht zu", M2.Lauscht(), true)
if mitAuren then
    for _, vorgabe in ipairs(S2.module.auren.VORGABEN) do
        wahr("2 dem Profil des Charakters fehlt gruppe/" .. vorgabe.kennung,
            V2.Finden("gruppe", vorgabe.kennung))
    end
    wahr("2 dem Profil fehlt der Aggrorahmen", V2.Finden("gruppe", "aggro"))
end
-- Und umgekehrt: an in SanaDB, aus im Profil des Charakters.
local S3 = Welt(function(u)
    u._G.SanaDB = {aktionen = {an = true}}
    u._G.SanaProfile = {
        inDB = "Standard",
        profile = {Zwei = {}},
        charaktere = {["Nolaf - Thrall"] = "Zwei"},
        eigen = {["Nolaf - Thrall"] = true},
    }
    u.SanaDB, u.SanaProfile = u._G.SanaDB, u._G.SanaProfile
end)
pruefe("2 umgekehrt: das Profil ist eingehängt", S3.kern.profil.Aktiv(), "Zwei")
pruefe("2 umgekehrt: die Aktionsliste ist aus", S3.module.aktionen.An(), false)
pruefe("2 umgekehrt: die Aktionsliste hört noch zu", S3.module.aktionen.Lauscht(), false)

-------------------------------------------------
-- 3. Ein "leer" angelegtes Fenster bleibt leer
-------------------------------------------------
do
    local S4 = Welt()
    local E4, V4, A4 = S4.rahmen.eigen, S4.kern.vorlage, S4.module.auren
    local k = E4.Neu("Leerfenster", "leer")
    S4.kern.kampf.Nachholen()
    wahr("3 INSTRUMENT: kein Fenster", type(k) == "string")
    if type(k) == "string" then
        local function Auren()
            local n = 0
            for _, e in ipairs(V4.Indikatoren(k) or {}) do
                if e.art == "auren" then n = n + 1 end
            end
            return n
        end
        pruefe("3 leer angelegt: Auren", Auren(), 0)
        -- Das nächste Laden und der Profilwechsel rufen genau das:
        A4.VorgabeLegen()
        pruefe("3 nach VorgabeLegen noch leer", Auren(), 0)
        pruefe("3 der Merker steht", V4.Holen(k).aurenGelegt, true)
    end
end

print("---- profilvorgabe_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " FEHLER")))
os.exit(fehler > 0 and 1 or 0)
