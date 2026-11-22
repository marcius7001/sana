--[[
gruppenprobe_dry: die lebendige Gruppenvorschau aus 0.98.0.

  1. Geladen, in beiden TOC als LETZTES Modul; aus als Vorgabe.
  2. Einschalten füllt die Vorschau auf; nur die AUFGEFÜLLTEN Knöpfe
     tragen einen Schein, der echte bleibt echt.
  3. Der Lebensbalken trägt den erfundenen Wert; Farbe nach Klasse.
  4. Der Name ist der erfundene.
  5. Tot: Balken leer, Status sichtbar, keine Buffs; später wiederbelebt.
  6. Fluch und Gift: der Platz "entfernbar" trägt Sanas Dispelbild.
  7. Die Aurenbehälter eines belebten Knopfes sind AUS -- und bleiben
     es über einen Neuaufbau.
  8. Ein Auffrischen des Knopfes überschreibt den Schein nicht.
  9. Ausschalten räumt alles: Schein, Raster, Behälter wieder an,
     Balken wieder echt.
 10. Im Kampf nicht einzuschalten; Kampfbeginn schaltet aus.
 11. Die Verlaufsfarbe: rot bei 0, grün bei 1, dazwischen dazwischen.
 12. Befehl und Bericht.
 13. 400 Takte mit echtem Zufall: nichts wirft, alles bleibt im Rahmen,
     und es stirbt wirklich jemand.

WAS DIE ATTRAPPE NICHT KANN: zeigen, wie es aussieht. Geprüft ist, was
an den Balken, Texten und Kästchen gesetzt wird.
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

local welt = {print = function() end, gruppe = 0, leben = 70, lebenMax = 100,
    name = "Alda", klasse = "DRUID", kraftTyp = 0, kraftToken = "MANA",
    zeiger = {0, 0}, keineVorlagen = KARG, verbunden = true, rolle = "HEALER",
    zauberName = {[774] = "Verjüngung", [139] = "Erneuerung", [8936] = "Nachwachsen",
                  [1126] = "Mal der Wildnis", [1243] = "Seelenstärke",
                  [1459] = "Arkane Intelligenz", [702] = "Fluch", [2818] = "Gift"}}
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

local Gp = S.module.gruppenprobe
local G = S.rahmen.gruppe
local K = S.rahmen.knopf
local V = S.kern.vorlage
local A = S.module.auren
local L = S.module.leben

-- Der Zufall: eine feste Folge. Ohne Argumente 0,99 (kein Wurf
-- gelingt), mit Argumenten die untere Grenze -- nichts geschieht von
-- selbst, und jeder Abschnitt stellt den Zustand, den er braucht.
Gp.Zufall = function(a, b) if a then return a end return 0.99 end

-------------------------------------------------
-- 1. Geladen
-------------------------------------------------
wahr("1 kein Modul", type(Gp) == "table")
for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
    local f = io.open(WURZEL .. "/" .. toc, "rb")
    local t = f and f:read("*a") or ""
    if f then f:close() end
    local wo = t:find("Module\\Gruppenprobe.lua", 1, true)
    wahr("1 Module\\Gruppenprobe.lua steht nicht in " .. toc, wo ~= nil)
    -- Als LETZTES Modul: nach ihm kommt keine Module\-Zeile mehr.
    wahr("1 in " .. toc .. " steht noch ein Modul dahinter",
        wo and t:find("\nModule\\", wo, true) == nil)
end
pruefe("1 läuft schon nach dem Laden", Gp.Laeuft(), false)
pruefe("1 INSTRUMENT: die Vorschau steht schon", G.Vorschau(), 0)

-- Die Vorlage "gruppe" so, dass alles vorkommt.
local function Legen(e)
    if not V.Finden("gruppe", e.kennung) then V.Hinzufuegen("gruppe", e) end
end
Legen({kennung = "lebensbalken", art = "lebensbalken", quelle = "lebensbalken",
       an = true, klassenfarbe = true})
Legen({kennung = "statustext", art = "text", quelle = "status", an = true})
Legen({kennung = "statusbild", art = "symbol", quelle = "status", an = true})
Legen({kennung = "aurendauer", art = "auren", quelle = "aurenBuffs",
       dauerbuffs = true, an = true, ebene = "ueber"})
V.Setzen("gruppe", "lebensbalken", "klassenfarbe", true)
V.Setzen("gruppe", "lebensbalken", "verlauf", false)

-------------------------------------------------
-- 2. Einschalten
-------------------------------------------------
pruefe("2 lässt sich nicht einschalten", Gp.Schalten(true), true)
pruefe("2 die Vorschau ist nicht aufgefüllt", G.Vorschau(), 5)
pruefe("2 INSTRUMENT: nicht genau ein echtes Mitglied", G.Echte(), 1)
pruefe("2 DER ECHTE KNOPF TRÄGT EINEN SCHEIN", Gp.Schein(G.knoepfe[1]), nil)
local k2 = G.knoepfe[2]
local s2 = Gp.Schein(k2)
wahr("2 der aufgefüllte Knopf trägt keinen Schein", type(s2) == "table")
do
    local n = 0
    for i = 1, 5 do if Gp.Schein(G.knoepfe[i]) then n = n + 1 end end
    pruefe("2 nicht vier belebte Knöpfe", n, 4)
end
pruefe("2 der Knopf weiß nichts von seinem Schein", k2.schein, s2)
wahr("2 kein erfundener Name", type(s2.name) == "string" and s2.name ~= "")

local function Balken() return L.Balken(k2, "lebensbalken") end
local function Teil(kennung)
    for _, st in ipairs(k2.teile.indikatoren or {}) do
        if st.eintrag.kennung == kennung then return st.teil end
    end
end

-------------------------------------------------
-- 3. Lebensbalken
-------------------------------------------------
do
    local b = Balken()
    wahr("3 INSTRUMENT: kein Lebensbalken am Knopf", type(b) == "table")
    s2.leben = 37
    Gp.Takt(0)
    pruefe("3 der Balken trägt nicht das erfundene Leben", b and b:GetValue(), 37)
    local _, max = b:GetMinMaxValues()
    pruefe("3 der Balken läuft nicht bis 100", max, 100)
    -- Klassenfarbe: die der ERFUNDENEN Klasse, nicht die des Spielers.
    local tex = b:GetStatusBarTexture()
    local soll = u.RAID_CLASS_COLORS[s2.klasse]
    wahr("3 INSTRUMENT: die erfundene Klasse ist die des Spielers",
        s2.klasse ~= welt.klasse)
    local function Farbe() local v = tex._vertex or {} return v[1], v[2], v[3] end
    local r, g, bl = Farbe()
    pruefe("3 NICHT DIE FARBE DER ERFUNDENEN KLASSE (r)", r, soll.r)
    pruefe("3 nicht die Farbe der erfundenen Klasse (g)", g, soll.g)
    pruefe("3 nicht die Farbe der erfundenen Klasse (b)", bl, soll.b)
    -- Verlauf: die Farbe des erfundenen Lebens.
    V.Setzen("gruppe", "lebensbalken", "verlauf", true)
    s2.leben = 0
    Gp.Takt(0)
    local vr, vg, vb = L.VerlaufFarbe(0)
    r, g, bl = Farbe()
    pruefe("3 Verlauf: nicht die Farbe des erfundenen Lebens (r)", r, vr)
    pruefe("3 Verlauf: nicht die Farbe des erfundenen Lebens (g)", g, vg)
    V.Setzen("gruppe", "lebensbalken", "verlauf", false)
    s2.leben = 80
    s2.tot = false
end

-------------------------------------------------
-- 4. Der Name
-------------------------------------------------
do
    Gp.Takt(0)
    local t = Teil("name")
    wahr("4 INSTRUMENT: kein Namenstext in der Vorlage", t ~= nil)
    pruefe("4 NICHT DER ERFUNDENE NAME", t and t.region:GetText(), s2.name)
    wahr("4 der erfundene Name ist der des Spielers", s2.name ~= welt.name or s2.nr ~= 1)
end

-------------------------------------------------
-- 5. Tot und wiederbelebt
-------------------------------------------------
do
    -- Ein Treffer, der reicht: der Hieb ist fällig, der erste Wurf
    -- gelingt (ein grosser, untere Grenze 14), das Leben steht auf 5.
    s2.leben, s2.hots = 5, 2
    s2.hiebAb = 0
    local wuerfe = 0
    Gp.Zufall = function(a, b)
        if a then return a end
        wuerfe = wuerfe + 1
        return wuerfe == 1 and 0 or 0.99
    end
    Gp.Schritt(s2, 0.5)
    Gp.Zufall = function(a, b) if a then return a end return 0.99 end
    Gp.Takt(0)
    pruefe("5 nicht tot", s2.tot, true)
    pruefe("5 tot und doch Leben", s2.leben, 0)
    pruefe("5 der Balken ist nicht leer", Balken():GetValue(), 0)
    local text, bild = Teil("statustext"), Teil("statusbild")
    wahr("5 INSTRUMENT: Statusindikatoren fehlen", text and bild)
    pruefe("5 der Statustext sagt nicht tot", text and text.region:GetText(), "Tot")
    pruefe("5 das Statusbild ist nicht zu sehen", bild and bild.region:GetAlpha(), 1)
    local st = s2.teile.aurendauer
    wahr("5 INSTRUMENT: kein Raster für die Dauerbuffs", st ~= nil)
    if st then
        pruefe("5 EIN TOTER TRÄGT DAUERBUFFS", st.teil.kaestchen[1]:IsShown(), false)
    end
    -- Die Zeit läuft ab: wiederbelebt, mit 40.
    Gp.Takt(20)
    pruefe("5 nicht wiederbelebt", s2.tot, false)
    pruefe("5 wiederbelebt nicht mit 40", s2.leben, 40)
    Gp.Takt(0)
    pruefe("5 lebend sagt der Statustext noch tot", text and text.region:GetText(), "")
    pruefe("5 lebend ist das Statusbild noch zu sehen", bild and bild.region:GetAlpha(), 0)
    if st then
        pruefe("5 lebend fehlen die Dauerbuffs", st.teil.kaestchen[1]:IsShown(), true)
        pruefe("5 das Dauerbuff-Symbol ist nicht das erste bekannte",
            st.teil.kaestchen[1]:GetTexture(), 900000 + 1126)
    end
end

-------------------------------------------------
-- 6. Fluch und Gift
-------------------------------------------------
do
    local st = s2.teile.aurenentfernbar
    wahr("6 INSTRUMENT: kein Platz entfernbar in der Vorlage", st ~= nil)
    if st then
        local k = st.teil.kaestchen[1]
        pruefe("6 ohne Fluch ist der Platz zu sehen", k:IsShown(), false)
        local D = S.module.dispelbilder
        for _, art in ipairs({"Curse", "Poison", "Disease", "Magic"}) do
            s2.art, s2.artBis = art, s2.uhr + 5
            Gp.Takt(0)
            pruefe("6 " .. art .. ": der Platz ist nicht zu sehen", k:IsShown(), true)
            local g = st.eintrag.symbolGroesse or 22
            pruefe("6 " .. art .. ": NICHT SANAS DISPELBILD", k:GetTexture(),
                D.Datei(art, g))
        end
        -- Nach Ablauf "entfernt".
        Gp.Takt(6)
        pruefe("6 nach Ablauf steht die Art noch", s2.art, nil)
        pruefe("6 nach Ablauf ist der Platz noch zu sehen", k:IsShown(), false)
    end
end

-------------------------------------------------
-- 6b. Die Flut: Fläche oder Verlauf in der Farbe der Art (0.111.3)
-------------------------------------------------
do
    local D = S.module.dispelbilder
    local V6 = S.kern.vorlage
    local function Flut() return k2._sanaProbeFlut end
    -- Ohne das Feld: keine.
    s2.tot = false
    s2.art, s2.artBis = "Curse", s2.uhr + 50
    V6.Setzen("gruppe", "aurenentfernbar", "flut", false)
    Gp.Takt(0)
    wahr("6b ohne das Feld steht eine Flut", not (Flut() and Flut():IsShown()))
    pruefe("6b flut lässt sich nicht setzen",
        V6.Setzen("gruppe", "aurenentfernbar", "flut", true), true)
    V6.Setzen("gruppe", "aurenentfernbar", "flutStaerke", 60)
    for _, art in ipairs({"Curse", "Poison", "Disease", "Magic"}) do
        s2.art, s2.artBis = art, s2.uhr + 50
        Gp.Takt(0)
        local f = Flut()
        wahr("6b " .. art .. ": DIE FLUT STEHT NICHT", f ~= nil and f:IsShown())
        if f then
            pruefe("6b " .. art .. ": die falsche Datei", f.bild._textur,
                D.FlutDatei("verlauf"))
            local r, g, b = D.FarbeVon(art)
            local vf = f.bild._vertex or {}
            wahr("6b " .. art .. ": nicht die Farbe der Art",
                vf[1] == r and vf[2] == g and vf[3] == b)
            pruefe("6b " .. art .. ": nicht die Stärke", vf[4], 0.6)
        end
    end
    -- Flach: die andere Datei.
    V6.Setzen("gruppe", "aurenentfernbar", "flutArt", "flach")
    Gp.Takt(0)
    pruefe("6b flach: die falsche Datei", Flut() and Flut().bild._textur,
        D.FlutDatei("flach"))
    wahr("6b INSTRUMENT: flach und verlauf sind dieselbe Datei",
        D.FlutDatei("flach") ~= D.FlutDatei("verlauf"))
    V6.Setzen("gruppe", "aurenentfernbar", "flutArt", "verlauf")
    -- Ein Toter trägt keine.
    s2.tot, s2.totBis, s2.leben = true, s2.uhr + 50, 0
    Gp.Takt(0)
    wahr("6b ein Toter trägt eine Flut", not Flut():IsShown())
    s2.tot, s2.leben = false, 60
    Gp.Takt(0)
    wahr("6b lebend kommt die Flut nicht wieder", Flut():IsShown())
    -- Entfernt: weg.
    s2.art = nil
    Gp.Takt(0)
    wahr("6b ohne Debuff steht die Flut noch", not Flut():IsShown())
    -- Für die Abschnitte danach wie vorgefunden.
    V6.Setzen("gruppe", "aurenentfernbar", "flut", false)
end

-------------------------------------------------
-- 7. Die Aurenbehälter sind aus
-------------------------------------------------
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
if A.Kann and A.Kann() then
    local satz = A.behaelter[k2]
    wahr("7 INSTRUMENT: keine Behälter am Knopf", satz and next(satz) ~= nil)
    for kennung, b in pairs(satz or {}) do
        pruefe("7 Behälter " .. kennung .. " IST NOCH AN", b.an, false)
    end
    -- Der echte Knopf behält seine.
    for kennung, b in pairs(A.behaelter[G.knoepfe[1]] or {}) do
        pruefe("7 der echte Knopf verliert Behälter " .. kennung, b.an, true)
    end
    -- Ein Neuaufbau schaltet sie nicht wieder ein.
    A.Anwenden()
    for kennung, b in pairs(A.behaelter[k2] or {}) do
        pruefe("7 nach dem Neuaufbau ist " .. kennung .. " wieder an", b.an, false)
    end
end

-------------------------------------------------
-- 8. Ein Auffrischen überschreibt den Schein nicht
-------------------------------------------------
do
    s2.leben, s2.tot = 61, false
    -- Die Probe steht still: seit 0.111.2 hat jedes Mitglied eigene
    -- Zeiten, und ein fälliger Hieb verschöbe die 61.
    s2.hiebAb, s2.tickAb, s2.heilAb = 1e9, 1e9, 1e9
    Gp.Takt(0)
    K.Auffrischen(k2, "leben")
    pruefe("8 NACH DEM AUFFRISCHEN ZEIGT DER BALKEN DEN SPIELER",
        Balken():GetValue(), 61)
    K.Auffrischen(k2)
    pruefe("8 nach dem vollen Auffrischen zeigt der Balken den Spieler",
        Balken():GetValue(), 61)
    local t = Teil("name")
    pruefe("8 nach dem Auffrischen steht der Name des Spielers",
        t and t.region:GetText(), s2.name)
    -- Die Vorlage ändert sich: das Raster steht danach wieder.
    K.AlleAuffrischen("indikatoren")
    wahr("8 nach der Vorlagenänderung fehlt das Raster",
        s2.teile.aurendauer ~= nil)
end

-------------------------------------------------
-- 9. Ausschalten räumt alles
-------------------------------------------------
do
    local raster = s2.teile.aurendauer and s2.teile.aurendauer.teil
    pruefe("9 lässt sich nicht ausschalten", Gp.Schalten(false), false)
    pruefe("9 der Schein steht noch", Gp.Schein(k2), nil)
    wahr("9 die Flut steht noch", not (k2._sanaProbeFlut and k2._sanaProbeFlut:IsShown()))
    pruefe("9 der Knopf trägt ihn noch", k2.schein, nil)
    if raster then
        pruefe("9 DAS RASTER STEHT NOCH", raster.kaestchen[1]:IsShown(), false)
    end
    pruefe("9 der Balken zeigt nicht wieder den Spieler",
        Balken():GetValue(), welt.leben)
    if A.Kann and A.Kann() then
        for kennung, b in pairs(A.behaelter[k2] or {}) do
            pruefe("9 Behälter " .. kennung .. " BLEIBT AUS", b.an, true)
        end
    end
    -- Die Vorschau selbst bleibt -- sie ist eine eigene Einstellung.
    pruefe("9 die Vorschau ist mit weg", G.Vorschau(), 5)
    pruefe("9 ein Takt nach dem Ausschalten tut etwas", Gp.Takt(0.5), 0)
end

-------------------------------------------------
-- 10. Kampf
-------------------------------------------------
do
    welt.kampf = true
    local an, grund = Gp.Schalten(true)
    pruefe("10 IM KAMPF EINGESCHALTET", an, false)
    pruefe("10 kein Grund genannt", grund, "kampf")
    welt.kampf = false
    pruefe("10 nach dem Kampf nicht einzuschalten", Gp.Schalten(true), true)
    wahr("10 kein Schein nach dem Einschalten", Gp.Schein(k2) ~= nil)
    Feuern("PLAYER_REGEN_DISABLED")
    pruefe("10 KAMPFBEGINN SCHALTET NICHT AUS", Gp.Laeuft(), false)
    pruefe("10 nach Kampfbeginn steht der Schein noch", Gp.Schein(k2), nil)
end

-------------------------------------------------
-- 11. Die Verlaufsfarbe
-------------------------------------------------
do
    local r0, g0 = L.VerlaufFarbe(0)
    local r1, g1 = L.VerlaufFarbe(1)
    wahr("11 bei 0 nicht rot", r0 > g0)
    wahr("11 bei 1 nicht grün", g1 > r1)
    local rm = L.VerlaufFarbe(0.175)
    wahr("11 dazwischen liegt nicht dazwischen", rm >= math.min(r0, 0.95) and rm <= 0.95)
    pruefe("11 unter 0 nicht wie 0", (L.VerlaufFarbe(-3)), r0)
    pruefe("11 über 1 nicht wie 1", (L.VerlaufFarbe(7)), r1)
end

-------------------------------------------------
-- 12. Befehl und Bericht
-------------------------------------------------
for _, befehl in ipairs({"gruppenprobe", "simulate", "gruppenprobe an",
    "simulate off", "gruppenprobe 10", "gruppenprobe aus"}) do
    local ok, err = pcall(u.SlashCmdList["SANA"], befehl)
    wahr("12 /sana " .. befehl .. " wirft: " .. tostring(err), ok)
end
pruefe("12 nach 'aus' läuft sie noch", Gp.Laeuft(), false)
pruefe("12 die Zahl hat die Vorschau nicht gestellt", G.Vorschau(), 10)
do
    Gp.Schalten(true)
    local z = Gp.Bericht()
    wahr("12 der Bericht nennt keinen belebten Knopf", #z >= 2)
    Gp.Schalten(false)
    G.VorschauStellen(0)
end

-------------------------------------------------
-- 12b. Sanft statt ruckartig (0.111.2)
-------------------------------------------------
do
    math.randomseed(7)
    Gp.Zufall = math.random
    G.VorschauStellen(10)
    Gp.Schalten(true)
    Gp.Takt(0)
    -- a) NICHT ALLE ZUGLEICH: in einem Zehntel bewegt sich höchstens
    --    ein Teil der Gruppe. Früher sprang jeder zweite im selben Takt.
    -- b) KLEINE SCHRITTE: die allermeisten Änderungen bleiben unter 10.
    local takte, zugleich, schritte, grosse = 0, 0, 0, 0
    for _ = 1, 600 do
        local vor = {}
        for i = 2, 10 do vor[i] = Gp.Schein(G.knoepfe[i]).leben end
        Gp.Takt(0.1, true)
        local bewegt = 0
        for i = 2, 10 do
            local s = Gp.Schein(G.knoepfe[i])
            local d = math.abs(s.leben - vor[i])
            if d > 0 and not s.tot and vor[i] > 0 then
                bewegt = bewegt + 1
                schritte = schritte + 1
                if d > 10 then grosse = grosse + 1 end
            end
        end
        takte = takte + 1
        if bewegt >= 5 then zugleich = zugleich + 1 end
    end
    wahr("12b zu oft bewegen sich fünf oder mehr im selben Zehntel ("
        .. zugleich .. " von " .. takte .. ")", zugleich < takte * 0.06)
    -- Die Schwelle: bei neun Mitgliedern mit eigenen Zeiten trifft es
    -- zufällig rund 2 von 100 Zehnteln; im Gleichtakt (alle 0,5 s)
    -- wären es 20 von 100. Sechs trennt beides in jeder Welt.
    wahr("12b es bewegt sich gar nichts", schritte > 200)
    wahr("12b zu viele grosse Sprünge (" .. grosse .. " von " .. schritte .. ")",
        grosse < schritte * 0.35)
    -- c) DER LEICHTE STRICH SETZT DIE GRENZEN NICHT NEU.
    local Lm = S.module.leben
    local k3 = G.knoepfe[3]
    local b3
    for _, e in ipairs(S.kern.vorlage.Holen("gruppe").indikatoren or {}) do
        if e.art == "lebensbalken" and not b3 then b3 = Lm.Balken(k3, e.kennung) end
    end
    wahr("12b INSTRUMENT: kein Balken an Knopf 3", b3 ~= nil)
    if b3 then
        local s3 = Gp.Schein(k3)
        -- 100 und nicht 50: der seltene grosse Hieb nimmt bis zu 80.
        -- Mit 50 starb das Mitglied in einer von sechs Welten, der
        -- Zustand wechselte -- und der volle Strich war dann richtig,
        -- die Prüfung aber rot (so gesehen in 0.113.0 und 0.114.0).
        s3.tot = false; s3.leben = 100
        s3.hiebAb, s3.tickAb, s3.heilAb = 1e9, 1e9, 1e9
        -- Auch die Art steht still: ein gewürfelter Fluch änderte den
        -- Zustand, und dann ist der volle Strich richtig.
        s3.art, s3.artBis = "Curse", 1e9
        -- ... und kein HoT läuft ab (auch das ändert den Zustand).
        s3.hots, s3.hotBis = 0, 1e9
        Gp.Takt(0)
        local gerufen = 0
        local alt = b3.SetMinMaxValues
        b3.SetMinMaxValues = function(...) gerufen = gerufen + 1 return alt(...) end
        s3.hiebAb = 0
        -- DER WUERFEL STEHT FUER DIESEN EINEN TAKT (0.168.10). Der Samen
        -- oben reicht nicht: wie oft bis hierher gewürfelt wurde, hängt
        -- an der Reihenfolge von pairs über Rahmen, und die an
        -- Speicheradressen. In einer von einigen hundert Welten fiel
        -- der Hieb darum tödlich aus -- so gesehen in 0.168.10
        -- (Camelot, karg), sechzig Wiederholungen danach grün.
        local wuerfel = Gp.Zufall
        Gp.Zufall = function(a, b)
            if a and b then return math.floor((a + b) / 2) end
            if a then return math.ceil(a / 2) end
            return 0.5
        end
        Gp.Takt(0.1, true)
        Gp.Zufall = wuerfel
        wahr("12b INSTRUMENT: der Hieb hat das Leben nicht bewegt", s3.leben ~= 100)
        wahr("12b INSTRUMENT: der Hieb hat getötet", not s3.tot)
        pruefe("12b DER LEICHTE STRICH SETZT DIE GRENZEN NEU", gerufen, 0)
        pruefe("12b der leichte Strich setzt den Wert nicht", b3:GetValue(), s3.leben)
        b3.SetMinMaxValues = alt
    end
    Gp.Schalten(false)
    G.VorschauStellen(0)
end

-------------------------------------------------
-- 13. Mit echtem Zufall: 400 Takte, und alles bleibt im Rahmen
-------------------------------------------------
do
    math.randomseed(98)
    Gp.Zufall = math.random
    G.VorschauStellen(10)
    Gp.Schalten(true)
    local tote, arten = 0, 0
    for _ = 1, 400 do
        local ok, err = pcall(Gp.Takt, 0.5)
        if not ok then melde("13 ein Takt wirft: " .. tostring(err)) break end
        for i = 2, 10 do
            local s = Gp.Schein(G.knoepfe[i])
            if not s then melde("13 Knopf " .. i .. " verliert seinen Schein") break end
            if s.leben < 0 or s.leben > 100 then
                melde("13 Leben außerhalb 0..100: " .. tostring(s.leben))
            end
            if s.tot and (s.leben ~= 0 or s.art or s.hots ~= 0) then
                melde("13 ein Toter mit Leben, Fluch oder Buffs")
            end
            if s.tot then tote = tote + 1 end
            if s.art then arten = arten + 1 end
        end
    end
    -- Eine Gruppe, in der nie jemand stirbt und nie ein Fluch liegt,
    -- ist nicht die verlangte.
    wahr("13 in 400 Takten stirbt niemand", tote > 0)
    wahr("13 in 400 Takten kein Fluch und kein Gift", arten > 0)
    -- ALLE VIER ARTEN kommen vor (0.111.2) -- gezählt in einem
    -- eigenen Lauf über die Schritte, damit keine übersehen wird.
    do
        local gesehen = {}
        for _ = 1, 3000 do
            Gp.Takt(0.1, true)
            for i = 2, 10 do
                local s = Gp.Schein(G.knoepfe[i])
                if s and s.art then gesehen[s.art] = true end
            end
        end
        for _, art in ipairs({"Curse", "Poison", "Disease", "Magic"}) do
            wahr("13 die Art " .. art .. " kommt nie vor", gesehen[art])
        end
        pruefe("13 nicht vier Arten in M.ARTEN", #Gp.ARTEN, 4)
    end
    Gp.Schalten(false)
    G.VorschauStellen(0)
    pruefe("13 nach dem Ende steht noch ein Schein", next({Gp.Schein(G.knoepfe[2])}), nil)
end

print("---- gruppenprobe_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
