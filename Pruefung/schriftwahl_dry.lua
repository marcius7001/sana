-- Trockenlauf für Oberflaeche/Schriftwahl.lua
--
-- Was hier geprüft wird und warum: die Schriftwahl hat genau einen
-- Zweck -- man sieht die Schrift, BEVOR man sie nimmt. Also wird
-- geprüft, dass jede Zeile ihr eigenes Schriftobjekt gesetzt bekommt,
-- nicht nur dass das Fenster aufgeht.
--
-- Umgebungsvariablen:
--   SANA        Wurzel des Addons (Vorgabe "..")
--   TOC         welche TOC (Vorgabe Sana.toc)
--   KARG=1      keine einzige Blizzard-Vorlage
--   OHNEFONT=1  CreateFont fehlt -> keine Dateischriften
--   LEERFONT=1  SetFont nimmt nichts an -> auch keine Dateischriften
local WURZEL = os.getenv("SANA") or ".."
local TOC = os.getenv("TOC") or "Sana.toc"
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end

local function AusToc(name)
    local f = assert(io.open(WURZEL .. "/" .. name), name .. " fehlt")
    local t = f:read("*a"); f:close()
    local liste = {}
    for zeile in t:gmatch("[^\r\n]+") do
        if not zeile:match("^##") and zeile:match("%.lua%s*$") then
            liste[#liste + 1] = (zeile:gsub("\\", "/"):gsub("%s+$", ""))
        end
    end
    return liste
end

local OHNE_FONT = os.getenv("OHNEFONT") == "1"
local LEER_FONT = os.getenv("LEERFONT") == "1"
local welt = {print = function() end, gruppe = 5, leben = "GEHEIM",
              lebenMax = "GEHEIM", name = "GEHEIM", klasse = "PRIEST",
              kraftTyp = 0, kraftToken = "MANA", zeiger = {0, 0},
              keineVorlagen = os.getenv("KARG") == "1",
              keinCreateFont = OHNE_FONT, schriftLeer = LEER_FONT}

local S, u = Stube.Laden(WURZEL, AusToc(TOC), welt)

local Sw = S.oberflaeche.schriftwahl
local F = S.oberflaeche.fenster
wahr("0 Sw fehlt", Sw ~= nil)
wahr("0 F.Schriftwahl fehlt", type(F.Schriftwahl) == "function")
if fehler > 0 then
    print("schriftwahl: " .. fehler .. " Fehler")
    os.exit(1)
end

-- PLAYER_LOGIN: Sw.Anmelden muss laufen und darf nicht werfen.
for _, f in ipairs(welt.rahmen or {}) do
    if f._ereignisse and f._ereignisse["PLAYER_LOGIN"] and f._skripte
        and f._skripte.OnEvent then
        local ok, err = pcall(f._skripte.OnEvent, f, "PLAYER_LOGIN")
        if not ok then melde("0 PLAYER_LOGIN wirft: " .. tostring(err)) end
    end
end

-------------------------------------------------
-- 1 Die Liste
-------------------------------------------------
local l = Sw.Schriften()
wahr("1 Liste leer", #l > 0)
local dateien = 0
for _, e in ipairs(l) do
    if type(e.name) ~= "string" or e.name == "" then
        melde("1 Eintrag ohne Namen")
    end
    if type(e.text) ~= "string" or e.text == "" then
        melde("1 Eintrag ohne Beschriftung: " .. tostring(e.name))
    end
    if e.name:match("^SanaSchrift") then dateien = dateien + 1 end
end
if OHNE_FONT or LEER_FONT then
    -- DAS ist der Punkt dieser beiden Fälle: ohne tragenden Weg darf
    -- kein Dateiname in die Liste, sonst speichert der Designer einen
    -- Namen, den _G nicht kennt, und der Indikator fällt still zurück.
    pruefe("1 Dateischrift ohne tragenden Weg", dateien, 0)
else
    -- vier Dateien mal zwei Größen
    pruefe("1 Zahl der Dateischriften", dateien, 8)
end

-- Jeder Name in der Liste MUSS in _G stehen -- das ist die Bedingung,
-- unter der Rahmen/Indikator.lua ihn wiederfindet.
for _, e in ipairs(l) do
    local o = u[e.name]
    wahr("1 nicht in _G: " .. e.name, type(o) == "table"
        and type(o.GetFont) == "function")
end

-------------------------------------------------
-- 2 Das Fenster: jede Zeile in IHRER Schrift
-------------------------------------------------
local genommen = nil
local f = Sw.Oeffnen("GameFontNormal", function(name) genommen = name end)
wahr("2 kein Fenster", f ~= nil)
pruefe("2 Fenster nicht gezeigt", f:IsShown(), true)

local sichtbar, mitSchrift, markiert = 0, 0, 0
for _, z in ipairs(Sw.zeilen) do
    if z:IsShown() and z.sanaName then
        sichtbar = sichtbar + 1
        for _, r in ipairs(z.probeText._rufe) do
            if r.name == "SetFontObject" and type(r[1]) == "table"
                and r[1]._name == z.sanaName then
                mitSchrift = mitSchrift + 1
            end
        end
        if z.marke:IsShown() then markiert = markiert + 1 end
    end
end
wahr("2 keine sichtbare Zeile", sichtbar > 0)
-- Nicht ">= sichtbar - 8" wie im Wegwerflauf: in der Stube steht JEDER
-- Name der Liste in _G, also muss JEDE Zeile ihre Schrift bekommen.
pruefe("2 Zeilen ohne eigene Schrift", mitSchrift, sichtbar)
pruefe("2 genau eine Markierung", markiert, 1)

wahr("2 Probetext ohne Ziffern", Sw.PROBE:match("%d") ~= nil)
wahr("2 Probetext ohne Umlaute", Sw.PROBE:match("\195") ~= nil)
for _, z in ipairs(Sw.zeilen) do
    if z:IsShown() and z.sanaName then
        pruefe("2 Probetext falsch", z.probeText._text, Sw.PROBE)
        break
    end
end

-------------------------------------------------
-- 3 Blaettern
-------------------------------------------------
local vorher = Sw.Blaettern(0)
Sw.Blaettern(12)
wahr("3 Blaettern bewegt nichts", Sw.Blaettern(0) > vorher or #l <= 12)
Sw.Blaettern(-100)
pruefe("3 Blaettern unter 1", Sw.Blaettern(0), 1)

-------------------------------------------------
-- 4 Wählen
-------------------------------------------------
local erste = nil
for _, z in ipairs(Sw.zeilen) do
    if z:IsShown() and z.sanaName then erste = z break end
end
wahr("4 keine Zeile zum Klicken", erste ~= nil)
if erste then
    erste._skripte.OnClick()
    pruefe("4 Rückruf nicht gefeuert", genommen, erste.sanaName)
    pruefe("4 Fenster bleibt offen", f:IsShown(), false)
end

-- Escape: der Rahmen steht in UISpecialFrames
local drin = false
for _, n in ipairs(u.UISpecialFrames) do
    if n == "SanaSchriftwahl" then drin = true end
end
wahr("5 nicht in UISpecialFrames", drin)

-------------------------------------------------
-- 6 Der Baustein F.Schriftwahl
-------------------------------------------------
local eltern = u.CreateFrame("Frame", "Fach")
eltern._sanaBreite = 175
eltern._sanaY = -10
local wert = "GameFontNormal"
local halter = F.Schriftwahl(eltern, "Schrift",
    function() return wert end,
    function(neu) wert = neu end)
wahr("6 kein Halter", halter ~= nil)
wahr("6 kein Auffrischen", type(halter.Auffrischen) == "function")
wahr("6 nicht bei F.Alles angemeldet", F.Alles(eltern) >= 1)
pruefe("6 Probetext", halter.probeText._text, Sw.PROBE)
pruefe("6 Name", halter.nameText._text, "GameFontNormal")

wert = "QuestFont"
halter.Auffrischen()
pruefe("7 Auffrischen holt nicht neu", halter.nameText._text, "QuestFont")

-- Während eines Auffrischens darf schreiben nicht feuern
local geschrieben = 0
local eltern2 = u.CreateFrame("Frame", "Fach2")
eltern2._sanaBreite = 175
eltern2._sanaY = -10
local h2 = F.Schriftwahl(eltern2, "Schrift",
    function() return "GameFontNormal" end,
    function() geschrieben = geschrieben + 1 end)
-- Der Riegel sitzt auf dem SCHREIBEN, nicht auf dem Knopf: ein Klick
-- öffnet nur das Fenster. Geschrieben wird erst, wenn eine Zeile
-- gewählt ist -- also muss der Test bis dahin gehen, sonst prüft er
-- nichts. (Genau daran ist die erste Fassung dieses Tests gescheitert:
-- er war blind gegen ein entferntes R.Riegel.)
local function ErsteZeile()
    for _, z in ipairs(Sw.zeilen) do
        if z:IsShown() and z.sanaName then return z end
    end
end

h2._stellt = true
h2.knopf._skripte.OnClick()
local z2 = ErsteZeile()
wahr("8 keine Zeile zum Wählen", z2 ~= nil)
if z2 then z2._skripte.OnClick() end
h2._stellt = false
pruefe("8 Riegel hält nicht", geschrieben, 0)

-- Gegenprobe: ohne Riegel MUSS es durchkommen. Ohne sie könnte der
-- Test auch dann grün sein, wenn gar nichts mehr schreibt.
h2.knopf._skripte.OnClick()
local z3 = ErsteZeile()
if z3 then z3._skripte.OnClick() end
pruefe("8 ohne Riegel kommt nichts durch", geschrieben, 1)
Sw.Schliessen()

-- Ein Name, den dieser Client nicht kennt: rot gekennzeichnet
local h3 = F.Schriftwahl(eltern2, "Schrift",
    function() return "GibtEsNicht" end, function() end)
wahr("9 unbekannter Name nicht gekennzeichnet",
    h3.nameText._text:match("ff4040") ~= nil)

-- Leerer Wert: kein roter Name, sondern der Hinweis
local h4 = F.Schriftwahl(eltern2, "Schrift",
    function() return "" end, function() end)
wahr("9 leerer Wert rot", h4.nameText._text:match("ff4040") == nil)

-------------------------------------------------
-- 10 Eigener Pfad
-------------------------------------------------
if not (OHNE_FONT or LEER_FONT) then
    genommen = nil
    Sw.Oeffnen("GameFontNormal", function(name) genommen = name end)
    local neu = Sw.Nehmen("Interface\\AddOns\\Sana\\Media\\Meine.ttf")
    wahr("10 eigener Pfad nicht angenommen", type(neu) == "string")
    pruefe("10 eigener Pfad nicht gewählt", genommen, neu)
    local t = S.kern.speicher.Teil("schriften")
    wahr("10 nicht gemerkt", type(t) == "table" and neu and t[neu] ~= nil)
    local drin2 = false
    for _, e in ipairs(Sw.Schriften()) do if e.name == neu then drin2 = true end end
    wahr("10 nicht in der Liste", drin2)

    -- Und er muss ein zweites Anmelden überleben: Sw.Anmelden legt die
    -- gemerkten Pfade neu an. Sonst wäre der Eintrag beim nächsten
    -- Start in SanaDB, aber nicht in _G.
    Sw.Anmelden()
    local nochDrin = false
    for _, e in ipairs(Sw.Schriften()) do if e.name == neu then nochDrin = true end end
    wahr("10 nach zweitem Anmelden verschwunden", nochDrin)
    pruefe("10 Liste verdoppelt sich", #Sw.Schriften(), #Sw.Schriften())
end

-------------------------------------------------
-- 11 Bericht
-------------------------------------------------
local b = Sw.Bericht()
wahr("11 Bericht leer", type(b) == "table" and #b > 0)
if os.getenv("LAUT") == "1" then
    for _, zeile in ipairs(b) do print("     " .. zeile) end
end

print(fehler == 0 and "schriftwahl: alles gut"
    or ("schriftwahl: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
