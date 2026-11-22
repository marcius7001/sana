--[[
aurenmass_dry: die Zeile eines Aurenbehälters bricht am ENDGÜLTIGEN
Maß des Knopfes (0.97.2).

Gemeldet: "der Longterm-Buff-Indikator merkt sich nach reload nicht,
dass vertikal eingestellt wurde". Gespeichert war es; nach dem
Anmelden brach die Spalte aber an 40 -- der Höhe, die der Knopf beim
Anlegen hat, bevor er seine Maße bekommt. Die Größenmeldung kam bei
den Auren nicht an, solange der Knopf noch keinen Charakter trug
(Rahmen/Knopf.lua, R.Auffrischen).

  1. Nach dem Anmelden: jede Gruppe bricht am Maß, das der Knopf HAT.
  2. Senkrecht: an der Höhe.
  3. Ein Knopf OHNE Charakter, der wächst, zieht seine Behälter mit.

WAS DIE ATTRAPPE NICHT KANN: zeigen, wie der Client die Symbole dann
auslegt. Geprüft ist das Maß, das Sana ihm gibt.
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

local welt = {print = function() end, gruppe = 3, leben = 70, lebenMax = 100,
    name = "Alda", klasse = "DRUID", kraftTyp = 0, kraftToken = "MANA",
    zeiger = {0, 0}, keineVorlagen = KARG, verbunden = true, rolle = "HEALER"}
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
local K = S.rahmen.knopf

-- OHNE BEHAELTER IST DER LAUF ROT (0.168.10, Revision 7.3). Der
-- Ausstieg darunter war für eine Welt ohne AuraContainer gedacht --
-- gemessen stellt dieser Lauf eine solche Welt nie her (weder KARG
-- noch KEINEAUREN nehmen ihm die Behälter). "Keine Behälter" heißt
-- hier also immer: die Auren sind kaputt, und das meldete er grün.
if not (type(S.module.auren) == "table" and S.module.auren.Kann
    and S.module.auren.Kann())
then
    print("FEHLER: 0 keine Aurenbehälter -- der Lauf prüfte nichts")
    os.exit(1)
end
if not (type(A) == "table" and A.Kann and A.Kann()) then
    -- Eine Welt ohne Aurenbehälter: nichts zu bemessen.
    print("---- aurenmass_dry" .. (KARG and " (karg)" or "") .. ": alles gut (keine Behälter)")
    os.exit(0)
end

-- Alle Gruppenbehälter gegen das Maß ihres Knopfes.
local function Nachmessen(marke)
    local gezaehlt, einzel = 0, 0
    for knopf, satz in pairs(A.behaelter) do
        for kennung, b in pairs(satz) do
            if b.gruppe and b.an then
                local e = V.Finden(knopf.rahmen, kennung)
                local soll = (e and e.senkrecht == true) and knopf:GetHeight()
                    or knopf:GetWidth()
                pruefe(marke .. " " .. tostring(knopf.rahmen) .. "/" .. kennung
                    .. " BRICHT NICHT AM MASS DES KNOPFES",
                    rawget(b.rahmen, "_zeilenbreite"), soll)
                gezaehlt = gezaehlt + 1
                if knopf.rahmen == "spieler" then einzel = einzel + 1 end
            end
        end
    end
    return gezaehlt, einzel
end

-------------------------------------------------
-- 1. Nach dem Anmelden
-------------------------------------------------
local spieler
for knopf in pairs(A.behaelter) do
    if knopf.rahmen == "spieler" then spieler = knopf end
end
do
    local n, einzel = Nachmessen("1")
    if n == 0 then melde("1 INSTRUMENT: kein Behälter gemessen") end
    if einzel == 0 then melde("1 INSTRUMENT: kein Behälter am Spielerknopf") end
    if spieler then
        -- Das Instrument: der Knopf ist NICHT mehr so groß wie beim
        -- Anlegen -- sonst bewiese die Gleichheit oben nichts.
        if spieler:GetWidth() == 100 and spieler:GetHeight() == 40 then
            melde("1 INSTRUMENT: der Spielerknopf hat noch sein Anlegemaß")
        end
    end
end

-------------------------------------------------
-- 2. Senkrecht: an der Höhe
-------------------------------------------------
do
    pruefe("2 senkrecht lässt sich nicht setzen",
        V.Setzen("spieler", "aurenbuffs", "senkrecht", true), true)
    A.Anwenden()
    local b = spieler and A.behaelter[spieler].aurenbuffs
    pruefe("2 senkrecht bricht nicht an der Höhe",
        b and rawget(b.rahmen, "_zeilenbreite"), spieler and spieler:GetHeight())
    pruefe("2 die Achse steht nicht senkrecht", b and rawget(b.rahmen, "_achse"), 1)
end

-------------------------------------------------
-- 3. Ohne Charakter gewachsen
-------------------------------------------------
do
    local war = spieler.zustand.charakter
    spieler.zustand.charakter = nil
    K.Groesse(spieler, 222, 77)
    local b = A.behaelter[spieler].aurenbuffs
    pruefe("3 OHNE CHARAKTER GEWACHSEN UND DIE SPALTE BRICHT AM ALTEN MASS",
        rawget(b.rahmen, "_zeilenbreite"), spieler:GetHeight())
    V.Setzen("spieler", "aurenbuffs", "senkrecht", false)
    A.Anwenden()
    K.Groesse(spieler, 180, 60)
    pruefe("3 ohne Charakter gewachsen und die Reihe bricht am alten Maß",
        rawget(b.rahmen, "_zeilenbreite"), spieler:GetWidth())
    spieler.zustand.charakter = war
end

print("---- aurenmass_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
