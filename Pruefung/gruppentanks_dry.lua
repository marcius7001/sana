--[==[
Trockenlauf 0.118.0: die Tanks der Gruppe im eigenen Fenster
(Rahmen/Gruppentanks.lua).

  1. Eingetragen: Sp.RAHMEN, Sp.MEHRFACH, V.ARTEN, Vorgaben (aus;
     Schlachtzug an, 5er aus, untereinander), Zauberliste, Ladedateien,
     Seite, Befehlswort.
  2. Aus: kein Knopf.
  3. Schlachtzug: genau die Mitglieder mit der Rolle TANK, mit IHREM
     Token, in der Reihenfolge der Gruppe; dazu, wer als MAINTANK
     eingeteilt ist. Eine geheime Rolle ist kein Tank und wirft nicht.
  4. Die Haken "Schlachtzug" und "5er"; in der 5er-Gruppe Vorgabe aus.
  5. Raster: untereinander, je Reihe.
  6. Im Kampf entsteht nichts; ein Rollenwechsel gilt danach.
  7. Aussehen, Vorlage und Klick erben EINMAL von der Gruppe.
  8. Die Vorschau: ein Tank je zehn Mitglieder.

Umgebungsvariablen: SANA, TOC, KARG.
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
-- P.Punkt rundet auf ganze Bildschirmpunkte; ein halber ist die Grenze.
local function nahe(t, ist, soll)
    if not (type(ist) == "number" and math.abs(ist - soll) < 0.5) then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet etwa " .. tostring(soll))
    end
end

local welt = {
    print = function() end, gruppe = 0, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "DAMAGER",
    vorhanden = {player = true},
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

local Sp, V, T = S.kern.speicher, S.kern.vorlage, S.rahmen.gruppentanks
local Kampf = S.kern.kampf
wahr("0 kein Modul", type(T) == "table")
if type(T) ~= "table" then print("1 Fehler") os.exit(1) end

-- Die Schlachtzugsrolle: zehnte Rückgabe von GetRaidRosterInfo.
local raidrolle = {}
u.GetRaidRosterInfo = function(i)
    return "Name" .. i, 0, math.ceil(i / 5), 60, "Krieger", "WARRIOR", "Ort",
        true, false, raidrolle[i], false, "NONE"
end

local function Belegt()
    local t = {}
    for _, k in ipairs(T.knoepfe) do
        if k.zustand.charakter then t[#t + 1] = k.zustand.charakter end
    end
    return table.concat(t, ",")
end

-------------------------------------------------
-- 1.
-------------------------------------------------
wahr("1 kein Rahmen in Sp.RAHMEN", Sp.IstRahmen("gruppentanks"))
pruefe("1 gilt als Einzelrahmen", Sp.IstEinzel("gruppentanks"), false)
do
    local da = false
    for _, a in ipairs(V.ARTEN) do if a == "gruppentanks" then da = true end end
    wahr("1 keine Vorlagenart", da)
    local e = T.Einstellung()
    pruefe("1 Vorgabe an", e["an"], false)
    pruefe("1 Vorgabe Schlachtzug", e["imRaid"], true)
    pruefe("1 Vorgabe 5er", e["inGruppe"], false)
    pruefe("1 Vorgabe untereinander", e["senkrecht"], true)
    for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
        local f = assert(io.open(WURZEL .. "/" .. toc))
        local text = f:read("*a"):gsub("\r\n", "\n")
        f:close()
        local hier = text:find("Rahmen\\Gruppentanks.lua", 1, true)
        local gruppe = text:find("Rahmen\\Gruppe.lua", 1, true)
        wahr("1 " .. toc .. ": Datei fehlt oder steht vor Gruppe.lua",
            hier and gruppe and hier > gruppe)
    end
    pruefe("1 englisches Befehlswort", S.WORT_EN and S.WORT_EN["grouptanks"], "gruppentanks")
    pruefe("1 Name des Rahmens", S.oberflaeche.fenster.RAHMEN_NAME["gruppentanks"], "Tanks")
end

-------------------------------------------------
-- 2. Aus
-------------------------------------------------
welt.schlachtzug = true; welt.gruppe = 12
welt.vorhanden = {}
for i = 1, 12 do welt.vorhanden["raid" .. i] = true end
welt.rollen = {raid3 = "TANK", raid9 = "TANK", raid5 = "HEALER"}
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("2 aus: Knöpfe", #T.knoepfe, 0)
pruefe("2 aus: gilt", T.Gilt(), false)

-------------------------------------------------
-- 3. Schlachtzug
-------------------------------------------------
wahr("3 einschalten", T.Stellen("an", true)); Kampf.Nachholen()
pruefe("3 gilt", T.Gilt(), true)
pruefe("3 die zwei Tanks, mit ihrem Token", Belegt(), "raid3,raid9")
pruefe("3 IstTank: Heiler", T.IstTank("raid5", 5), false)

raidrolle[7] = "MAINTANK"; raidrolle[2] = "MAINASSIST"
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("3 dazu der Haupttank, in Gruppenfolge", Belegt(), "raid3,raid7,raid9")
pruefe("3 der Assistent ist kein Tank", T.IstTank("raid2", 2), false)

-- ROLE_CHANGED_INFORM (0.168.10, Revision 7.1): die Anmeldung ließ
-- sich streichen, ohne dass ein Lauf es merkte.
welt.rollen.raid5 = "TANK"
Feuern("ROLE_CHANGED_INFORM"); Kampf.Nachholen()
pruefe("3 nach ROLE_CHANGED_INFORM fehlt der neue Tank", Belegt(),
    "raid3,raid5,raid7,raid9")
welt.rollen.raid5 = "HEALER"
Feuern("ROLE_CHANGED_INFORM"); Kampf.Nachholen()
pruefe("3 nach ROLE_CHANGED_INFORM steht der Heiler noch da", Belegt(),
    "raid3,raid7,raid9")

-- Geheime Rolle: kein Tank, kein Fehler.
welt.rollenGeheim = {raid3 = true}
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("3 geheime Rolle", Belegt(), "raid7,raid9")
welt.rollenGeheim = nil
-- Ohne GetRaidRosterInfo: nur die Rollen.
local merk = u.GetRaidRosterInfo
u.GetRaidRosterInfo = nil
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("3 ohne GetRaidRosterInfo", Belegt(), "raid3,raid9")
u.GetRaidRosterInfo = function() error("mit Absicht") end
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("3 GetRaidRosterInfo wirft", Belegt(), "raid3,raid9")
u.GetRaidRosterInfo = merk
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()

-------------------------------------------------
-- 5. Raster (vor den Haken: mit drei Tanks)
-------------------------------------------------
do
    local b, h = T.Masse()
    local function Punkt(i) local p = T.knoepfe[i]._punkte[1] return p[4], p[5] end
    local x2, y2 = Punkt(2)
    nahe("5 untereinander: x", x2, 0)
    nahe("5 untereinander: y", y2, -(h + 3))
    T.Stellen("senkrecht", false); Kampf.Nachholen()
    x2, y2 = Punkt(2)
    nahe("5 nebeneinander: x", x2, b + 3)
    nahe("5 nebeneinander: y", y2, 0)
    T.Stellen("jeBlock", 2); Kampf.Nachholen()
    local x3, y3 = Punkt(3)
    nahe("5 je Reihe 2: der dritte beginnt neu (x)", x3, 0)
    nahe("5 je Reihe 2: der dritte beginnt neu (y)", y3, -(h + 3))
    pruefe("5 unerlaubter Wert", T.Stellen("jeBlock", 0), false)
    pruefe("5 unbekannter Schlüssel", T.Stellen("unsinn", true), false)
    T.Stellen("jeBlock", 5); T.Stellen("senkrecht", true); Kampf.Nachholen()
end

-------------------------------------------------
-- 4. Die Haken
-------------------------------------------------
T.Stellen("imRaid", false); Kampf.Nachholen()
pruefe("4 Schlachtzug aus", Belegt(), "")
T.Stellen("imRaid", true); Kampf.Nachholen()
pruefe("4 Schlachtzug wieder an", Belegt(), "raid3,raid7,raid9")

welt.schlachtzug = false; welt.gruppe = 5
welt.vorhanden = {player = true, party1 = true, party2 = true, party3 = true, party4 = true}
welt.rollen = {party2 = "TANK"}
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("4 5er: Vorgabe aus", Belegt(), "")
T.Stellen("inGruppe", true); Kampf.Nachholen()
pruefe("4 5er an: der eine Tank", Belegt(), "party2")
welt.rollen = {player = "TANK", party2 = "TANK"}
Feuern("PLAYER_ROLES_ASSIGNED"); Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("4 ich selbst als Tank, vorn", Belegt(), "player,party2")

-------------------------------------------------
-- 6. Kampf
-------------------------------------------------
welt.kampf = true
welt.rollen = {party4 = "TANK"}
Feuern("GROUP_ROSTER_UPDATE")
pruefe("6 im Kampf bleibt es stehen", Belegt(), "player,party2")
welt.kampf = false
Feuern("PLAYER_REGEN_ENABLED"); Kampf.Nachholen()
pruefe("6 nach dem Kampf", Belegt(), "party4")

-------------------------------------------------
-- 7. Das Erbe
-------------------------------------------------
for _, was in ipairs({"aussehen", "vorlage", "klick"}) do
    pruefe("7 erbt " .. was, Sp.ErbtVon("gruppentanks", was), "gruppe")
end
do
    local b, h = T.Masse()
    local vg = V.Holen("gruppe")
    pruefe("7 Maß von der Gruppe: Breite", b, vg.breite)
    pruefe("7 Maß von der Gruppe: Höhe", h, vg.hoehe)
    -- Gelöst bleibt gelöst.
    Sp.Erben("gruppentanks", "klick", nil)
    T.Stellen("an", false); T.Stellen("an", true); Kampf.Nachholen()
    pruefe("7 das gelöste Erbe kommt zurück", Sp.ErbtVon("gruppentanks", "klick"), nil)
end

-------------------------------------------------
-- 8. Vorschau
-------------------------------------------------
do
    local G = S.rahmen.gruppe
    welt.gruppe = 0; welt.vorhanden = {player = true}; welt.rollen = nil
    Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
    pruefe("8 allein: nichts", Belegt(), "")
    for _, paar in ipairs({{5, 1}, {10, 1}, {25, 3}, {40, 4}}) do
        G.VorschauStellen(paar[1]); Kampf.Nachholen()
        local n = 0
        for _, k in ipairs(T.knoepfe) do
            if k.zustand.charakter == "player" then n = n + 1 end
        end
        pruefe("8 Vorschau " .. paar[1], n, paar[2])
    end
    G.VorschauStellen(0); Kampf.Nachholen()
    pruefe("8 Vorschau aus", Belegt(), "")
    T.Stellen("an", false); Kampf.Nachholen()
    G.VorschauStellen(25); Kampf.Nachholen()
    pruefe("8 ausgeschaltet zeigt auch die Vorschau nichts", Belegt(), "")
    G.VorschauStellen(0); Kampf.Nachholen()
end

-- Der Bericht wirft nicht.
wahr("9 Bericht", type(T.Bericht()) == "table")

if fehler == 0 then print("alles gut") else print(fehler .. " Fehler") os.exit(1) end
