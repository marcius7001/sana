--[==[
Trockenlauf 0.111.0: die Begleiter der Gruppe im eigenen Fenster
(Rahmen/Gruppenbegleiter.lua).

  1. Eingetragen: Sp.RAHMEN, Sp.MEHRFACH, V.ARTEN, Vorgaben, eigene
     Vorlage mit eigenen Massen, Zauberliste "freundlich".
  2. Der Token: player -> pet, partyN -> partypetN, raidN -> raidpetN.
  3. Aus: kein Knopf. An in der 5er-Gruppe: ein Knopf je Mitglied, die
     VORHANDENEN Begleiter vorn; der Halter umschliesst nur sie.
  4. Die Haken "5er" und "Schlachtzug" schalten je ihre Gruppenart.
  5. Im Schlachtzug raidpetN; je Reihe und senkrecht legen das Raster.
  6. Im Kampf entsteht nichts; danach wird nachgeholt.
  7. Die Klickbelegung erbt EINMAL von der Gruppe.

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

local welt = {
    print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER",
    -- Wen es gibt: alle Mitglieder, und ZWEI Begleiter -- der des
    -- zweiten und der des vierten Gruppenmitglieds.
    vorhanden = {player = true, party1 = true, party2 = true, party3 = true,
        party4 = true, partypet2 = true, partypet4 = true},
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

local Sp, V, B = S.kern.speicher, S.kern.vorlage, S.rahmen.gruppenbegleiter
local Kampf = S.kern.kampf
wahr("0 kein Modul", type(B) == "table")
if type(B) ~= "table" then print("---- gruppenbegleiter_dry: 1 Fehler") os.exit(1) end

-------------------------------------------------
-- 1. Eingetragen
-------------------------------------------------
wahr("1 kein Rahmen in Sp.RAHMEN", Sp.IstRahmen("gruppenbegleiter"))
pruefe("1 gilt als Einzelrahmen", Sp.IstEinzel("gruppenbegleiter"), false)
do
    local da = false
    for _, a in ipairs(V.ARTEN) do if a == "gruppenbegleiter" then da = true end end
    wahr("1 keine Vorlagenart", da)
    local v = V.Holen("gruppenbegleiter")
    wahr("1 keine Vorlage", type(v) == "table")
    if type(v) == "table" then
        wahr("1 die Vorlage hat keine Masse",
            type(v.breite) == "number" and type(v.hoehe) == "number")
    end
    pruefe("1 die Vorlage ist die der Gruppe", v == V.Holen("gruppe"), false)
    local e = Sp.Teil("gruppenbegleiter")
    pruefe("1 Vorgabe an", e["an"], false)
    pruefe("1 Vorgabe 5er", e["inGruppe"], true)
    pruefe("1 Vorgabe Schlachtzug", e["imRaid"], true)
    pruefe("1 Zauberliste", S.klick and S.klick.zauber and S.klick.zauber.ZAUBERLISTE
        and S.klick.zauber.ZAUBERLISTE["gruppenbegleiter"] or "freundlich", "freundlich")
end

-------------------------------------------------
-- 2. Der Token
-------------------------------------------------
pruefe("2 player", B.BegleiterEinheit("player"), "pet")
pruefe("2 party3", B.BegleiterEinheit("party3"), "partypet3")
pruefe("2 raid17", B.BegleiterEinheit("raid17"), "raidpet17")
pruefe("2 target", B.BegleiterEinheit("target"), nil)
pruefe("2 nil", B.BegleiterEinheit(nil), nil)

-------------------------------------------------
-- 3. Aus und an
-------------------------------------------------
B.AufbauenJetzt()
pruefe("3 aus: es gibt schon Knöpfe", #B.knoepfe, 0)
pruefe("3 aus: gilt", B.Gilt(), false)

pruefe("3 an lässt sich nicht stellen", B.Stellen("an", true), true)
Kampf.Nachholen()
pruefe("3 an: gilt nicht", B.Gilt(), true)
pruefe("3 nicht ein Knopf je Mitglied", #B.knoepfe, 5)
local function Token(i) return B.knoepfe[i] and B.knoepfe[i].zustand.charakter end
-- Die zwei vorhandenen vorn, in ihrer Reihenfolge.
pruefe("3 Platz 1 ist nicht der erste vorhandene", Token(1), "partypet2")
pruefe("3 Platz 2 ist nicht der zweite vorhandene", Token(2), "partypet4")
do
    local rest = {}
    for i = 3, 5 do rest[#rest + 1] = tostring(Token(i)) end
    pruefe("3 die übrigen stehen nicht dahinter",
        table.concat(rest, ","), "pet,partypet1,partypet3")
end
wahr("3 der vorhandene Begleiter ist nicht sichtbar", B.knoepfe[1]:IsShown())
wahr("3 ein Knopf ohne Begleiter ist sichtbar", not B.knoepfe[3]:IsShown())
do
    -- Der Halter umschliesst ZWEI, nicht fünf.
    local b, h = B.Masse()
    local hw = B.Halter():GetWidth()
    wahr("3 der Halter ist nicht zwei Knöpfe breit (" .. tostring(hw) .. ")",
        math.abs(hw - (2 * b + 3)) < 1.5)
    -- Platz 2 steht rechts neben Platz 1 (waagerecht ist die Vorgabe).
    local _, _, _, x2, y2 = B.knoepfe[2]:GetPoint(1)
    wahr("3 Platz 2 steht nicht rechts von Platz 1",
        math.abs(x2 - (b + 3)) < 1.5 and math.abs(y2) < 0.5)
end

-- Ein Begleiter kommt dazu: nach UNIT_PET rückt er nach vorn.
welt.vorhanden.partypet1 = true
Feuern("UNIT_PET", "party1")
Kampf.Nachholen()
pruefe("3 der neue Begleiter rückt nicht auf", Token(1), "partypet1")
pruefe("3 der alte erste rückt nicht nach", Token(2), "partypet2")

-------------------------------------------------
-- 4. Die Haken
-------------------------------------------------
B.Stellen("inGruppe", false); Kampf.Nachholen()
pruefe("4 ohne 5er-Haken gilt es in der Gruppe", B.Gilt(), false)
do
    local belegt = 0
    for i = 1, #B.knoepfe do if Token(i) then belegt = belegt + 1 end end
    pruefe("4 ohne 5er-Haken tragen Knöpfe noch einen Begleiter", belegt, 0)
end
B.Stellen("inGruppe", true); Kampf.Nachholen()
pruefe("4 der 5er-Haken kommt nicht zurück", Token(1), "partypet1")

-------------------------------------------------
-- 5. Schlachtzug und Raster
-------------------------------------------------
welt.schlachtzug = true; welt.gruppe = 12
welt.vorhanden = {}
for i = 1, 12 do welt.vorhanden["raid" .. i] = true end
for _, i in ipairs({2, 5, 7, 8, 9, 11, 12}) do welt.vorhanden["raidpet" .. i] = true end
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("5 nicht zwölf Knöpfe", #B.knoepfe, 12)
pruefe("5 Platz 1", Token(1), "raidpet2")
pruefe("5 Platz 7", Token(7), "raidpet12")
pruefe("5 Platz 8 ist kein fehlender", Token(8), "raidpet1")
do
    local b, h = B.Masse()
    -- Je Reihe 5: Platz 6 beginnt die zweite Reihe.
    local _, _, _, x6, y6 = B.knoepfe[6]:GetPoint(1)
    wahr("5 Platz 6 beginnt keine neue Reihe (" .. tostring(x6) .. "," .. tostring(y6) .. ")",
        math.abs(x6) < 0.5 and math.abs(y6 + (h + 3)) < 1.5)
    B.Stellen("jeBlock", 4); B.Stellen("senkrecht", true); Kampf.Nachholen()
    local _, _, _, x5, y5 = B.knoepfe[5]:GetPoint(1)
    wahr("5 senkrecht je 4: Platz 5 beginnt keine neue Spalte",
        math.abs(x5 - (b + 3)) < 1.5 and math.abs(y5) < 0.5)
    pruefe("5 je Reihe 0 wird angenommen", B.Stellen("jeBlock", 0), false)
    pruefe("5 ein Text als Zahl wird angenommen", B.Stellen("jeBlock", "4"), false)
end
B.Stellen("imRaid", false); Kampf.Nachholen()
pruefe("5 ohne Schlachtzug-Haken gilt es im Schlachtzug", B.Gilt(), false)
B.Stellen("imRaid", true); Kampf.Nachholen()

-------------------------------------------------
-- 6. Im Kampf entsteht nichts
-------------------------------------------------
welt.kampf = true
welt.gruppe = 14
welt.vorhanden.raid13 = true; welt.vorhanden.raid14 = true
Feuern("GROUP_ROSTER_UPDATE")
pruefe("6 im Kampf sind Knöpfe entstanden", #B.knoepfe, 12)
welt.kampf = false
Feuern("PLAYER_REGEN_ENABLED"); Kampf.Nachholen()
pruefe("6 nach dem Kampf wurde nicht nachgeholt", #B.knoepfe, 14)

-------------------------------------------------
-- 7. Das Erbe der Klickbelegung, einmal
-------------------------------------------------
pruefe("7 die Klickbelegung erbt nicht von der Gruppe",
    Sp.ErbtVon("gruppenbegleiter", "klick"), "gruppe")
wahr("7 kein Merker", Sp.Teil("gruppenbegleiter")["klickGelegt"] == true)
do
    -- Gelöst bleibt gelöst.
    local db = Sp.db["rahmen"]["gruppenbegleiter"]
    db[Sp.ERBT]["klick"] = nil
    B.AufbauenJetzt()
    pruefe("7 ein gelöstes Erbe kommt zurück",
        Sp.ErbtVon("gruppenbegleiter", "klick"), nil)
end

-------------------------------------------------
-- 9. Die Vorschau (0.111.1)
-------------------------------------------------
do
    local G = S.rahmen.gruppe
    -- Allein, ohne Gruppe: nichts Echtes.
    welt.schlachtzug = false; welt.gruppe = 0
    welt.vorhanden = {player = true}
    Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
    pruefe("9 allein gilt das Fenster", B.Gilt(), false)
    local belegt = 0
    for i = 1, #B.knoepfe do if Token(i) then belegt = belegt + 1 end end
    pruefe("9 allein ohne Vorschau sind Plätze belegt", belegt, 0)

    pruefe("9 Vorschauzahl bei 5", (function() G.VorschauStellen(5) return B.VorschauZahl() end)(), 2)
    Kampf.Nachholen()
    pruefe("9 die Vorschau zeigt nicht zwei", (function()
        local n = 0
        for i = 1, #B.knoepfe do if Token(i) == "player" then n = n + 1 end end
        return n end)(), 2)
    wahr("9 ein Vorschauknopf ist nicht sichtbar", B.knoepfe[1]:IsShown())
    G.VorschauStellen(25); Kampf.Nachholen()
    pruefe("9 Vorschauzahl bei 25", B.VorschauZahl(), 10)
    do
        local n = 0
        for i = 1, #B.knoepfe do if Token(i) == "player" then n = n + 1 end end
        pruefe("9 bei 25 stehen nicht zehn", n, 10)
        local b = B.Masse()
        local hw = B.Halter():GetWidth()
        wahr("9 der Halter umschliesst die Vorschau nicht (" .. tostring(hw) .. ")", hw > 3 * b)
    end
    -- Ausgeschaltetes Fenster: keine Vorschau.
    B.Stellen("an", false); Kampf.Nachholen()
    do
        local n = 0
        for i = 1, #B.knoepfe do if Token(i) then n = n + 1 end end
        pruefe("9 ausgeschaltet zeigt die Vorschau trotzdem", n, 0)
    end
    B.Stellen("an", true); Kampf.Nachholen()
    -- Vorschau aus: wieder leer.
    G.VorschauStellen(0); Kampf.Nachholen()
    do
        local n = 0
        for i = 1, #B.knoepfe do if Token(i) then n = n + 1 end end
        pruefe("9 nach der Vorschau bleiben Plätze belegt", n, 0)
    end
    -- Echte Begleiter stehen VOR der Vorschau.
    welt.gruppe = 5
    welt.vorhanden = {player = true, party1 = true, party2 = true,
        party3 = true, party4 = true, partypet3 = true}
    G.VorschauStellen(10); Kampf.Nachholen()
    pruefe("9 der echte Begleiter steht nicht vorn", Token(1), "partypet3")
    pruefe("9 dahinter steht keine Vorschau", Token(2), "player")
    pruefe("9 nicht vier gezeigte bei 10", Token(4), "player")
    wahr("9 Platz 5 ist kein fehlender echter", Token(5) ~= "player" and Token(5) ~= nil)
    G.VorschauStellen(0); Kampf.Nachholen()
    -- Für Abschnitt 8: wieder ein Schlachtzug.
    welt.schlachtzug = true; welt.gruppe = 3
    welt.vorhanden = {raid1 = true, raid2 = true, raid3 = true, raidpet2 = true}
    Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
end

-- Der Bericht bricht nicht und nennt die Token.
do
    local ok, z = pcall(B.Bericht)
    wahr("8 der Bericht bricht: " .. tostring(z), ok and type(z) == "table")
    if ok then
        wahr("8 der Bericht nennt keinen Token",
            table.concat(z, "\n"):find("raidpet2", 1, true) ~= nil)
    end
end

print("---- gruppenbegleiter_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
