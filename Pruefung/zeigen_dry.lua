--[==[
Trockenlauf 0.131.0: jedes Gruppenfenster lässt sich für allein,
5er-Gruppe und Schlachtzug einzeln ein- und ausschalten.

  1. Vorgaben: Gruppe überall an (so war es immer); Tanks und
     Begleiter allein aus.
  2. Gruppe: je Lage zeigt oder verbirgt der Haken das ganze Fenster;
     ein fehlender Eintrag (Datenbank von vorher) heißt an.
  3. Tanks allein: der Spieler, wenn er Tank ist.
  4. Begleiter allein: der eigene Begleiter.
  5. Die Haken stehen auf den drei Laschen.
]==]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end

local welt = {
    print = function() end, gruppe = 0, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "NONE",
    vorhanden = {player = true, pet = true},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, ereignis, ...)
        end
    end
end
Feuern("PLAYER_LOGIN"); Feuern("PLAYER_ENTERING_WORLD")

local Sp, Kampf = S.kern.speicher, S.kern.kampf
local G, T, B = S.rahmen.gruppe, S.rahmen.gruppentanks, S.rahmen.gruppenbegleiter
local function Neu() Feuern("GROUP_ROSTER_UPDATE"); G.Aufbauen(); Kampf.Nachholen() end
local function Belegt(knoepfe)
    local t = {}
    for _, k in ipairs(knoepfe) do
        if k.zustand.charakter then t[#t + 1] = k.zustand.charakter end
    end
    return table.concat(t, ",")
end
local function Lage(art)
    if art == "allein" then
        welt.schlachtzug = false; welt.gruppe = 0
        welt.vorhanden = {player = true, pet = true}
    elseif art == "gruppe" then
        welt.schlachtzug = false; welt.gruppe = 3
        welt.vorhanden = {player = true, pet = true, party1 = true,
            party2 = true}
    else
        welt.schlachtzug = true; welt.gruppe = 4
        welt.vorhanden = {raid1 = true, raid2 = true, raid3 = true,
            raid4 = true}
    end
    Neu()
end
local SOLL = {allein = "player", gruppe = "player,party1,party2",
    raid = "raid1,raid2,raid3,raid4"}
local HAKEN = {allein = "allein", gruppe = "inGruppe", raid = "imRaid"}

-------------------------------------------------
-- 1. Vorgaben
-------------------------------------------------
do
    local g = G.Einstellung()
    pruefe("1 Gruppe allein", g["allein"], true)
    pruefe("1 Gruppe 5er", g["inGruppe"], true)
    pruefe("1 Gruppe Schlachtzug", g["imRaid"], true)
    pruefe("1 Tanks allein", T.Einstellung()["allein"], false)
    pruefe("1 Begleiter allein", B.Einstellung()["allein"], false)
end

-------------------------------------------------
-- 2. Die Gruppe, in jeder Lage
-------------------------------------------------
for _, art in ipairs({"allein", "gruppe", "raid"}) do
    local g = G.Einstellung()
    Lage(art)
    pruefe("2 " .. art .. ": an", Belegt(G.knoepfe), SOLL[art])
    pruefe("2 " .. art .. ": G.Gilt", G.Gilt(), true)
    g[HAKEN[art]] = false; Neu()
    pruefe("2 " .. art .. ": aus", Belegt(G.knoepfe), "")
    pruefe("2 " .. art .. ": G.Gilt aus", G.Gilt(), false)
    -- Die ANDEREN beiden Lagen sind davon unberührt.
    for _, andere in ipairs({"allein", "gruppe", "raid"}) do
        if andere ~= art then
            Lage(andere)
            pruefe("2 " .. art .. " aus trifft " .. andere,
                Belegt(G.knoepfe), SOLL[andere])
        end
    end
    -- Ein fehlender Eintrag heißt an.
    g[HAKEN[art]] = nil
    Lage(art)
    pruefe("2 " .. art .. ": ohne Eintrag", Belegt(G.knoepfe), SOLL[art])
    g[HAKEN[art]] = true
end
-- Die Vorschau füllt auch ein ausgeschaltetes Fenster.
do
    Lage("allein")
    G.Einstellung()["allein"] = false; Neu()
    G.VorschauStellen(5); Kampf.Nachholen()
    local n = 0
    for _, k in ipairs(G.knoepfe) do
        if k.zustand.charakter == "player" then n = n + 1 end
    end
    pruefe("2 Vorschau im ausgeschalteten Fenster", n, 5)
    G.VorschauStellen(0); Kampf.Nachholen()
    pruefe("2 ohne Vorschau wieder leer", Belegt(G.knoepfe), "")
    G.Einstellung()["allein"] = true; Neu()
end

-------------------------------------------------
-- 3. Tanks allein
-------------------------------------------------
Lage("allein")
T.Stellen("an", true); Kampf.Nachholen()
pruefe("3 Vorgabe: allein nichts", Belegt(T.knoepfe), "")
wahr("3 stellen", T.Stellen("allein", true)); Kampf.Nachholen()
pruefe("3 allein, aber kein Tank", Belegt(T.knoepfe), "")
welt.rollen = {player = "TANK"}
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("3 allein und Tank", Belegt(T.knoepfe), "player")
T.Stellen("allein", false); Kampf.Nachholen()
pruefe("3 wieder aus", Belegt(T.knoepfe), "")
welt.rollen = nil

-------------------------------------------------
-- 4. Begleiter allein
-------------------------------------------------
B.Stellen("an", true); Kampf.Nachholen()
pruefe("4 Vorgabe: allein nichts", Belegt(B.knoepfe), "")
wahr("4 stellen", B.Stellen("allein", true)); Kampf.Nachholen()
pruefe("4 allein: der eigene Begleiter", Belegt(B.knoepfe):match("^pet"), "pet")
B.Stellen("allein", false); Kampf.Nachholen()
pruefe("4 wieder aus", Belegt(B.knoepfe), "")
-- In der Gruppe bleibt es wie bisher.
Lage("gruppe")
pruefe("4 5er: Begleiter wie bisher", Belegt(B.knoepfe):match("^pet"), "pet")

-------------------------------------------------
-- 5. Die Haken stehen da
-------------------------------------------------
do
    local function Lies(rel)
        local f = assert(io.open(WURZEL .. "/" .. rel, "rb"))
        local s = f:read("*a"); f:close(); return s
    end
    local fenster, seiten = Lies("Oberflaeche/Fenster.lua"),
        Lies("Oberflaeche/Modulseiten.lua")
    for _, t in ipairs({"Gruppe allein zeigen", "Gruppe in der 5er-Gruppe",
        "Gruppe im Schlachtzug"}) do
        wahr("5 Haken fehlt: " .. t, fenster:find('"' .. t .. '"', 1, true))
    end
    for _, t in ipairs({"Tanks allein", "Begleiter allein",
        "Fenster auch allein"}) do
        wahr("5 Haken fehlt: " .. t, seiten:find('"' .. t .. '"', 1, true))
    end
end

print("---- zeigen_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
