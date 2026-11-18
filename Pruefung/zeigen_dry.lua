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

-------------------------------------------------
-- 6. ABSTAENDE BIS 60 (0.131.2). Verlangt: "die Abstände zwischen
-- Mitgliedern bitte auf 60 erweitern, 20 ist zu wenig".
-------------------------------------------------
do
    pruefe("6 Tanks nehmen 60 nicht", T.Stellen("abstandX", 60), true)
    pruefe("6 Tanks nehmen 61", T.Stellen("abstandX", 61), false)
    pruefe("6 Begleiter nehmen 60 nicht", B.Stellen("abstandY", 60), true)
    pruefe("6 Begleiter nehmen 61", B.Stellen("abstandY", 61), false)
    T.Stellen("abstandX", 3); B.Stellen("abstandY", 3)
    local Eg = S.rahmen.eigen
    local k = Eg.Neu("Abstand", "leer")
    pruefe("6 ein eigenes Fenster nimmt 60 nicht", Eg.Stellen(k, "abstandX", 60), true)
    pruefe("6 ein eigenes Fenster nimmt 61", Eg.Stellen(k, "abstandX", 61), false)
    Eg.Loeschen(k)
    local function Lies(rel)
        local f = assert(io.open(WURZEL .. "/" .. rel, "rb"))
        local s = f:read("*a"); f:close(); return s
    end
    local fenster, seiten = Lies("Oberflaeche/Fenster.lua"),
        Lies("Oberflaeche/Modulseiten.lua")
    for _, z in ipairs({'"Abstand waagerecht", "abstandX", 0, 60, 1',
        '"Abstand senkrecht", "abstandY", 0, 60, 1'}) do
        wahr("6 Regler der Gruppe: " .. z, fenster:find(z, 1, true))
    end
    for _, z in ipairs({'"Abstand der Begleiter", 0, 60, 1',
        '"Abstand der Tanks", 0, 60, 1', '"Abstand der Mitglieder", 0, 60, 1'}) do
        wahr("6 Regler: " .. z, seiten:find(z, 1, true))
    end
    wahr("6 irgendwo steht noch ein Abstandsregler bis 20",
        not seiten:find('"Abstand[^"]*", 0, 20, 1'))
end

-------------------------------------------------
-- 7. DER TITEL ALS REITER (0.132.0)
-------------------------------------------------
do
    local Vs = S.kern.verschieben
    local Eg = S.rahmen.eigen
    Lage("gruppe")
    local k = Eg.Neu("Entfluchen", "leer"); Kampf.Nachholen()
    local halter = Eg.bau[k].halter
    pruefe("7 Vorgabe: ein Reiter ohne Auftrag", halter.sanaReiter, nil)
    wahr("7 stellen", Eg.Stellen(k, "titel", true)); Kampf.Nachholen()
    local r = halter.sanaReiter
    wahr("7 kein Reiter", type(r) == "table" and r:IsShown())
    if type(r) == "table" then
        pruefe("7 Text", r.sanaText:GetText(), "Entfluchen")
        pruefe("7 hängt nicht am Fenster", r._eltern, halter)
        local p = r._punkte[1]
        pruefe("7 Ankerpunkt", p[1], "BOTTOMLEFT")
        pruefe("7 Bezugspunkt", p[3], "TOPLEFT")
        pruefe("7 Abstand", p[5], Vs.REITER_LUFT)
        -- SEIT 0.151.0 NIMMT ER DIE MAUS: am Reiter lässt sich das
        -- Fenster ziehen (eigen_dry.lua, Abschnitt 18). Bis dahin stand
        -- hier das Gegenteil.
        pruefe("7 der Reiter nimmt die Maus nicht", r._maus == true, true)
        -- Umbenennen zieht den Reiter nach.
        Eg.Stellen(k, "name", "Decurse"); Kampf.Nachholen()
        pruefe("7 Text nach dem Umbenennen", r.sanaText:GetText(), "Decurse")
        -- Die Größe des Fensters ist dieselbe wie ohne Reiter.
        local b, h = halter:GetWidth(), halter:GetHeight()
        Eg.Stellen(k, "titel", false); Kampf.Nachholen()
        pruefe("7 aus: der Reiter steht noch", r:IsShown() and true or false,
            false)
        pruefe("7 der Reiter ändert die Breite", halter:GetWidth(), b)
        pruefe("7 der Reiter ändert die Höhe", halter:GetHeight(), h)
        -- Über einem leeren Fenster steht keiner.
        Eg.Stellen(k, "titel", true); Kampf.Nachholen()
        Eg.Stellen(k, "inGruppe", false); Kampf.Nachholen()
        pruefe("7 Reiter über einem leeren Fenster",
            r:IsShown() and true or false, false)
    end
    Eg.Loeschen(k)
    -- Tanks und Begleiter.
    pruefe("7 Vorgabe Tanks", T.Einstellung()["titel"], false)
    pruefe("7 Vorgabe Begleiter", B.Einstellung()["titel"], false)
    welt.rollen = {player = "TANK"}
    T.Stellen("inGruppe", true); T.Stellen("titel", true); Kampf.Nachholen()
    local rt = T.Halter().sanaReiter
    wahr("7 Tanks: kein Reiter", type(rt) == "table" and rt:IsShown())
    if rt then pruefe("7 Tanks: Text", rt.sanaText:GetText(), "Tanks") end
    T.Stellen("titel", false); Kampf.Nachholen()
    wahr("7 Tanks: aus", rt and not rt:IsShown())
    B.Stellen("titel", true); Kampf.Nachholen()
    local rb = B.Halter().sanaReiter
    wahr("7 Begleiter: kein Reiter", type(rb) == "table" and rb:IsShown())
    if rb then pruefe("7 Begleiter: Text", rb.sanaText:GetText(), "Begleiter") end
    B.Stellen("titel", false); Kampf.Nachholen()
    welt.rollen = nil
    -- Ohne Auftrag legt V.Reiter nichts an.
    local leer = u.CreateFrame("Frame")
    pruefe("7 aus legt einen Reiter an", Vs.Reiter(leer, false, "x"), nil)
end

-------------------------------------------------
-- 9. DER REITER DER GRUPPE (0.153.0): "der Reiter für die Gruppe bitte"
-------------------------------------------------
do
    local G9 = S.rahmen.gruppe
    local Kampf9 = S.kern.kampf
    welt.schlachtzug = false; welt.gruppe = 5
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse["GROUP_ROSTER_UPDATE"] and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, "GROUP_ROSTER_UPDATE")
        end
    end
    Kampf9.Nachholen()
    local h = G9.Halter()
    pruefe("9 Vorgabe: kein Reiter", G9.ReiterAn(), false)
    wahr("9 ohne Haken steht ein Reiter da", not (h.sanaReiter and h.sanaReiter:IsShown()))
    pruefe("9 stellen", G9.ReiterStellen(true), true)
    local r = h.sanaReiter
    wahr("9 kein Reiter", type(r) == "table" and r:IsShown())
    if type(r) == "table" then
        pruefe("9 Text", r.sanaText:GetText(), "Gruppe")
        pruefe("9 er nimmt die Maus", r._maus == true, true)
        -- Ziehen merkt die Lage in der Einstellung der GRUPPE.
        h.StartMoving = function() end
        h.StopMovingOrSizing = function() end
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", u.UIParent, "TOPLEFT", 44, -55)
        r._skripte.OnDragStart(r); r._skripte.OnDragStop(r)
        local pos = G9.Einstellung()["position"]
        wahr("9 die Lage wurde nicht gemerkt", type(pos) == "table" and pos[3] == 44)
        -- Die Titelleisten der Schlachtzugsgruppen sind etwas anderes
        -- und bleiben, wie sie sind.
        pruefe("9 der Reiter hat die Titelleisten gestellt", G9.TitelAn(), false)
        -- Neu auslegen lässt ihn stehen; abschalten nimmt ihn weg.
        G9.Aufbauen(); Kampf9.Nachholen()
        pruefe("9 nach dem Aufbauen noch da", r:IsShown(), true)
        G9.ReiterStellen(false)
        pruefe("9 abgeschaltet versteckt", r:IsShown(), false)
    end
end

print("---- zeigen_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
