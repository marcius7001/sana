--[==[
Trockenlauf 0.117.1: Farbthemen des Hauptfensters.

  1. Sechs Themen, jedes mit allen Tönen in 0..1; alle dunkel genug
     für weiße Schrift.
  2. "standard" ist Wert für Wert der Stand bis 0.117.0.
  3. Wählen speichert kontoweit, ein unbekannter Name wird abgelehnt,
     die Vorgabe wird NICHT gespeichert.
  4. Anwenden schreibt in die BESTEHENDEN Tabellen, setzt den Grund und
     den Akzent; zurück auf Standard stellt alles wieder her.
  5. Das Fenster wendet das Thema an, bevor es baut.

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

local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER"}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e)
        end
    end
end
local St, F = S.oberflaeche.stil, S.oberflaeche.fenster
u.SanaProfile = u.SanaProfile or {}

local TOENE = {"flaeche", "hover", "rand", "kasten", "spur", "pfeil", "textLeise", "marke",
    "tafel", "tafelLeise"}
-------------------------------------------------
-- 1.
-------------------------------------------------
pruefe("1 Zahl der Themen", #St.THEMEN, 6)
local namen = {}
for _, t in ipairs(St.THEMEN) do
    wahr("1 Name doppelt: " .. tostring(t.name), not namen[t.name])
    namen[t.name] = true
    wahr("1 kein Titel: " .. tostring(t.name), type(t.titel) == "string" and t.titel ~= "")
    for _, ton in ipairs(TOENE) do
        local f = t[ton]
        wahr("1 " .. t.name .. "." .. ton .. " fehlt", type(f) == "table")
        for i = 1, 3 do
            local v = type(f) == "table" and f[i]
            wahr("1 " .. t.name .. "." .. ton .. "[" .. i .. "] nicht in 0..1",
                type(v) == "number" and v >= 0 and v <= 1)
        end
    end
    -- Weiße Schrift muss lesbar bleiben: der Grund der Bedienelemente
    -- bleibt unter einem Viertel Helligkeit.
    local f = t.flaeche
    wahr("1 " .. t.name .. " ist zu hell für weiße Schrift",
        0.299 * f[1] + 0.587 * f[2] + 0.114 * f[3] < 0.25)
    for _, ton in ipairs({"grund", "akzent"}) do
        local g = t[ton]
        if g ~= nil then
            for i = 1, 3 do
                wahr("1 " .. t.name .. "." .. ton .. "[" .. i .. "]",
                    type(g[i]) == "number" and g[i] >= 0 and g[i] <= 1)
            end
        end
    end
end

-------------------------------------------------
-- 2.
-------------------------------------------------
do
    local s = St.ThemaFinden("standard")
    local ALT = {flaeche = {0.133, 0.149, 0.180}, hover = {0.180, 0.200, 0.239},
        rand = {0.204, 0.224, 0.267}, kasten = {0.275, 0.298, 0.353},
        spur = {0.173, 0.192, 0.227}, pfeil = {0.627, 0.655, 0.706},
        textLeise = {0.63, 0.65, 0.71}, marke = {0.20, 0.40, 0.65},
        tafel = {0.094, 0.114, 0.169}, tafelLeise = {0.07, 0.086, 0.13}}
    for ton, f in pairs(ALT) do
        for i = 1, 3 do pruefe("2 standard." .. ton .. "[" .. i .. "]", s[ton][i], f[i]) end
    end
    pruefe("2 standard hat einen eigenen Grund", s.grund, nil)
    pruefe("2 standard hat einen eigenen Akzent", s.akzent, nil)
    pruefe("2 Vorgabe", St.THEMA_VORGABE, "standard")
end

-------------------------------------------------
-- 3.
-------------------------------------------------
pruefe("3 am Anfang", St.ThemaName(), "standard")
pruefe("3 unbekannter Name", St.ThemaSetzen("neon"), false)
pruefe("3 bleibt", St.ThemaName(), "standard")
pruefe("3 Wald wählen", St.ThemaSetzen("wald"), true)
pruefe("3 gespeichert", u.SanaProfile["thema"], "wald")
pruefe("3 gewählt", St.ThemaName(), "wald")
u.SanaProfile["thema"] = "kaputt"
pruefe("3 Unsinn im Speicher", St.ThemaName(), "standard")

-------------------------------------------------
-- 4.
-------------------------------------------------
do
    local rand = St.FARBE.rand          -- gemerkt wie eine Aufrufstelle
    local r0, g0, b0 = St.GrundFarbe(0.04)
    pruefe("4 Grund im Standard", r0 == 0.04 and g0 == 0.04 and b0 == 0.04, true)

    St.ThemaSetzen("glut")
    pruefe("4 Wählen allein ändert die Palette", rand[1], 0.204)
    pruefe("4 Anwenden", St.ThemaAnwenden(), "glut")
    pruefe("4 das Fenster steht in", St.ThemaJetzt(), "glut")
    pruefe("4 dieselbe Tabelle", St.FARBE.rand, rand)
    pruefe("4 neuer Wert in der gemerkten Tabelle", rand[1], 0.300)
    pruefe("4 Deckkraft bleibt", rand[4], 1)
    pruefe("4 Marke behält ihre Deckkraft", St.FARBE.marke[4], 0.85)
    local r1 = St.GrundFarbe(0.04)
    pruefe("4 Grund vom Thema", r1, 0.090)
    local ar, ag = St.Akzent(1)
    pruefe("4 Akzent vom Thema (rot)", ar, 1.00)
    pruefe("4 Akzent vom Thema (grün)", ag, 0.55)
    -- Was kein Thema anfasst, bleibt.
    pruefe("4 Schrift bleibt weiß", St.FARBE.text[1], 1)

    St.ThemaSetzen("standard")
    pruefe("4 Vorgabe wird nicht gespeichert", u.SanaProfile["thema"], nil)
    St.ThemaAnwenden()
    pruefe("4 zurück: Rand", rand[1], 0.204)
    pruefe("4 zurück: Grund", (St.GrundFarbe(0.04)), 0.04)
end

-------------------------------------------------
-- 5.
-------------------------------------------------
do
    St.ThemaSetzen("nachtblau")
    pruefe("5 vor dem Bau noch Standard", St.ThemaJetzt(), "standard")
    pruefe("5 Fenster öffnet", F.Oeffnen("optionen"), true)
    pruefe("5 das Fenster hat das Thema angewendet", St.ThemaJetzt(), "nachtblau")
    pruefe("5 Palette", St.FARBE.flaeche[3], 0.200)
    -- Die Liste der Seite nennt alle sechs.
    local f = assert(io.open(WURZEL .. "/Oberflaeche/Fenster.lua"))
    local quelle = f:read("*a")
    f:close()
    local a = quelle:find("\nBauen = function()", 1, true)
    local b = a and quelle:find("St.ThemaAnwenden()", a, true)
    local c = a and quelle:find("CreateFrame", a, true)
    wahr("5 ThemaAnwenden steht nicht vor dem ersten CreateFrame", b and c and b < c)
    wahr("5 die Marke ist nicht die Tabelle der Palette",
        quelle:find("local MARKE = St.FARBE.marke", 1, true) ~= nil)
end

-------------------------------------------------
-- 6. WECHSEL OHNE NEULADEN (0.117.2). Gefragt: "der Themewechsel geht
--    nicht ohne Neuladen?" -- am gebauten Fenster, mit dem Designer.
-------------------------------------------------
do
    local D = S.oberflaeche.designer
    St.ThemaWechseln("standard")
    pruefe("6 Designer öffnet", F.Oeffnen("designer"), true)
    F.hilfeSeite = "designer"
    local eltern = S.oberflaeche.fenster.rahmen
    local an, aus = true, false
    local hAn = F.Haken(eltern, "Indikator an", function() return an end, function() end, 200)
    local hAus = F.Haken(eltern, "Indikator an", function() return aus end, function() end, 200)
    local regler = F.Regler(eltern, "Zoom", 0, 30, 1, function() return 5 end, function() end, 200)
    local akzentKnopf = F.roh and F.roh.KnopfRoh and F.roh.KnopfRoh(eltern, "x", nil, 80, 20, "akzent")
    F.hilfeSeite = nil

    local function Grund(ziel) local f = St.Form(ziel) return f and f.hintergrund end
    local function Rand(ziel) local f = St.Form(ziel) return f and (f.randFarbe or f.rand) end
    local function gleich(t, ist, soll)
        for i = 1, 3 do
            if not (type(ist) == "table" and math.abs((ist[i] or -9) - soll[i]) < 1e-6) then
                melde(t .. " [" .. i .. "] -> " .. tostring(type(ist) == "table" and ist[i])
                    .. ", erwartet " .. tostring(soll[i]))
                return
            end
        end
    end
    local glut = St.ThemaFinden("glut")

    gleich("6 vorher: leerer Haken", Grund(hAus.haken), {0.133, 0.149, 0.180})
    local flaechen, rueckrufe
    pruefe("6 Wechseln", St.ThemaWechseln("glut"), true)
    flaechen, rueckrufe = St.Umfaerben()
    wahr("6 verdächtig wenige Flächen: " .. tostring(flaechen), (flaechen or 0) > 100)
    wahr("6 verdächtig wenige Rückrufe: " .. tostring(rueckrufe), (rueckrufe or 0) > 100)

    gleich("6 leerer Haken: Grund", Grund(hAus.haken), glut.flaeche)
    gleich("6 gesetzter Haken: Akzent", Grund(hAn.haken), glut.akzent)
    gleich("6 Info-Symbol: Grund", Grund(hAus.info), glut.flaeche)
    gleich("6 Regler: Spur", regler.spur._vertex, glut.spur)
    gleich("6 Regler: Anteil im Akzent", regler.anteil._vertex, glut.akzent)
    if akzentKnopf then
        gleich("6 Akzentknopf", Grund(akzentKnopf), glut.akzent)
    end
    gleich("6 Tafel des Designers", Grund(D.tafel), glut.tafel)
    local fach = eltern.sanaInhaltsFach
    local ff = fach and fach._sanaRundrahmen
    gleich("6 Inhaltsfläche", ff and ff.hintergrund, glut.grund)

    -- Und wieder zurück: nichts bleibt in Glut stehen.
    St.ThemaWechseln("standard")
    gleich("6 zurück: leerer Haken", Grund(hAus.haken), {0.133, 0.149, 0.180})
    gleich("6 zurück: Tafel", Grund(D.tafel), {0.094, 0.114, 0.169})
    gleich("6 zurück: Inhaltsfläche", ff and ff.hintergrund, {0.04, 0.04, 0.04})
    gleich("6 zurück: Regler", regler.spur._vertex, {0.173, 0.192, 0.227})

    -- Ein Rückruf, der wirft, hält die anderen nicht auf.
    St.BeiWechsel(function() error("mit Absicht") end)
    local spaet = false
    St.BeiWechsel(function() spaet = true end)
    pruefe("6 Wechsel trotz eines werfenden Rückrufs", St.ThemaWechseln("wald"), true)
    pruefe("6 der Rückruf dahinter lief", spaet, true)
    St.ThemaWechseln("standard")

    -- Keine Farbzahl der alten Tafel mehr im Designer.
    local f = assert(io.open(WURZEL .. "/Oberflaeche/Designer.lua"))
    local quelle = f:read("*a")
    f:close()
    pruefe("6 feste Tafelfarbe im Designer", quelle:find("0.094, 0.114, 0.169", 1, true), nil)
    pruefe("6 feste Kastenfarbe im Designer", quelle:find("0.07, 0.086, 0.13", 1, true), nil)
    -- Die Seite wechselt sofort und hat keinen Neulade-Knopf mehr.
    f = assert(io.open(WURZEL .. "/Oberflaeche/Modulseiten.lua"))
    quelle = f:read("*a")
    f:close()
    wahr("6 die Seite ruft ThemaWechseln nicht", quelle:find("St.ThemaWechseln(wert)", 1, true) ~= nil)
    pruefe("6 ReloadUI auf der Seite", quelle:find("ReloadUI", 1, true), nil)
end

if fehler == 0 then print("alles gut") else print(fehler .. " Fehler") os.exit(1) end
