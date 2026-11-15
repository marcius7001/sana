--[==[
Trockenlauf 0.117.0: die Info-Symbole und ihre Texte.

  1. Die Datei steht in beiden Ladedateien, VOR Fenster.lua.
  2. Jede Beschriftung des Designers, die einen Baustein mit F.Info
     hat, hat einen Text -- F.infoOhne["designer"] ist leer.
  3. Kein Text verwaist: jeder Schlüssel wurde beim Bauen gefragt.
  4. Jeder Text hat eine englische Fassung, endet mit einem Punkt und
     ist kurz genug für ein Hinweisfenster.
  5. Das Symbol: steht hinter der Beschriftung, zeigt beim Überfahren
     Titel und Text (umbrechend) und räumt beim Verlassen ab.
  6. Ohne Seite kein Symbol, und der Text einer Seite gilt nicht für
     eine andere.
  7. Ein Element ohne Beschriftung bekommt das Fenster an sich selbst.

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

-------------------------------------------------
-- 1. Ladedateien
-------------------------------------------------
for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
    local f = assert(io.open(WURZEL .. "/" .. toc))
    local text = f:read("*a"):gsub("\r\n", "\n")
    f:close()
    local hilfe = text:find("Oberflaeche\\Hilfetexte.lua", 1, true)
    local fenster = text:find("Oberflaeche\\Fenster.lua", 1, true)
    wahr("1 " .. toc .. ": Hilfetexte.lua fehlt", hilfe ~= nil)
    wahr("1 " .. toc .. ": Hilfetexte.lua steht nicht vor Fenster.lua",
        hilfe and fenster and hilfe < fenster)
end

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
local F, D, L = S.oberflaeche.fenster, S.oberflaeche.designer, S.kern.sprache
local H = S.oberflaeche.hilfe
wahr("1 keine Hilfetexte geladen", type(H) == "table" and type(H.designer) == "table")

-------------------------------------------------
-- 2. und 3. Der Designer: alles erklärt, nichts verwaist
-------------------------------------------------
local gefragt = {}
local roh = F.Info
F.Info = function(halter, schluessel, marke)
    if type(schluessel) == "string" and F.hilfeSeite == "designer" then
        gefragt[schluessel] = true
    end
    return roh(halter, schluessel, marke)
end
pruefe("2 Designer öffnen", F.Oeffnen("designer"), true)
pruefe("2 die Seite bleibt gesetzt", F.hilfeSeite, nil)
do
    local ohne = {}
    for k in pairs(F.infoOhne["designer"] or {}) do ohne[#ohne + 1] = k end
    table.sort(ohne)
    pruefe("2 Beschriftungen ohne Hilfetext: " .. table.concat(ohne, " | "), #ohne, 0)

    local waise, zahl = {}, 0
    for k in pairs(H.designer) do
        zahl = zahl + 1
        if not gefragt[k] then waise[#waise + 1] = k end
    end
    table.sort(waise)
    pruefe("3 Texte ohne Bedienelement: " .. table.concat(waise, " | "), #waise, 0)
    wahr("3 verdächtig wenige Texte: " .. zahl, zahl >= 90)
end

-------------------------------------------------
-- 4. Die Texte selbst
-------------------------------------------------
do
    _G = u
    u.SanaProfile = u.SanaProfile or {}
    wahr("4 Sprache setzen", L.Setzen(L.EN))
    L.Festlegen()
    for k, text in pairs(H.designer) do
        wahr("4 kein Punkt am Ende: " .. k, text:sub(-1) == ".")
        wahr("4 zu lang (" .. #text .. "): " .. k, #text <= 260)
        local en = L.T(text)
        wahr("4 keine englische Fassung: " .. k, en ~= text)
        wahr("4 englische Fassung ohne Punkt: " .. k,
            type(en) == "string" and en:sub(-1) == ".")
    end
    L.Setzen(L.DE)
    L.Festlegen()
end

-------------------------------------------------
-- 5. Das Symbol
-------------------------------------------------
local tipp = welt.tooltip
do
    local eltern = Stube.Attrappe("Frame")
    F.hilfeSeite = "designer"
    local h = F.Haken(eltern, "Indikator an", function() return true end, function() end, 200)
    F.hilfeSeite = nil
    local k = h.info
    wahr("5 kein Symbol", type(k) == "table")
    pruefe("5 Text am Halter", h.infoText, H.designer["Indikator an"])
    if type(k) == "table" then
        pruefe("5 Symbol hängt am Halter", k._eltern, h)
        local p = k._punkte and k._punkte[1]
        pruefe("5 verankert an der Beschriftung", p and p[2], h.text)
        wahr("5 steht nicht HINTER dem Text", p and (p[4] or 0) > 20)
        wahr("5 kein OnEnter", k._skripte and k._skripte.OnEnter ~= nil)
        if tipp and k._skripte and k._skripte.OnEnter then
            k._skripte.OnEnter(k)
            pruefe("5 Fenster gezeigt", tipp._gezeigt, true)
            pruefe("5 Besitzer", tipp._besitzer, k)
            pruefe("5 Titel", tipp._zeilen[1], "Indikator an")
            pruefe("5 Text", tipp._zeilen[2], H.designer["Indikator an"])
            k._skripte.OnLeave(k)
            pruefe("5 Fenster wieder weg", tipp._gezeigt, false)
        end
    end
    -- Umbruch: AddLine bekommt als fünftes Argument true.
    local f = assert(io.open(WURZEL .. "/Oberflaeche/Fenster.lua"))
    local quelle = f:read("*a")
    f:close()
    wahr("5 der Text bricht nicht um",
        quelle:find("t%.AddLine, t, Lz%(text%), [%d%.]+, [%d%.]+, [%d%.]+, true%)") ~= nil)
    for _, baustein in ipairs({"Regler", "Haken", "Farbe", "Liste", "Feld", "Textur"}) do
        local a = quelle:find("\nfunction F%." .. baustein .. "%(")
        local e = a and quelle:find("\nend\n", a, true)
        wahr("5 F." .. baustein .. " fragt F.Info nicht",
            a and e and quelle:sub(a, e):find("F%.Info%(halter, beschriftung") ~= nil)
    end
end

-------------------------------------------------
-- 6. Ohne Seite, andere Seite
-------------------------------------------------
do
    local eltern = Stube.Attrappe("Frame")
    local h = F.Haken(eltern, "Indikator an", function() return true end, function() end, 200)
    pruefe("6 ohne Seite ein Symbol", h.info, nil)
    F.hilfeSeite = "gibtesnicht"
    local h2 = F.Haken(eltern, "Indikator an", function() return true end, function() end, 200)
    F.hilfeSeite = nil
    pruefe("6 fremde Seite bekommt den Text des Designers", h2.info, nil)
    pruefe("6 und es ist vermerkt", (F.infoOhne["gibtesnicht"] or {})["Indikator an"], true)
    pruefe("6 InfoText je Seite", F.InfoText("Abstand", "designer"), H.designer["Abstand"])
    pruefe("6 InfoText fremde Seite", F.InfoText("Abstand", "gibtesnicht"), nil)
end

-------------------------------------------------
-- 7. Ohne Beschriftung
-------------------------------------------------
do
    local r = D.ReiheMit("aurenBlocken")
    local h = r and r.links
    wahr("7 Reihe fehlt", type(h) == "table")
    if type(h) == "table" then
        pruefe("7 kein Symbol ohne Beschriftung", h.info, nil)
        pruefe("7 Text", h.infoText, H.designer["Buff ausblenden"])
        wahr("7 das Fenster hängt nirgends", type(h.infoAn) == "table")
        local ziel = h.infoAn
        local fn = ziel and ziel._skripte and ziel._skripte["OnEnter_haken"]
        wahr("7 kein Haken am Element", type(fn) == "function")
        if tipp and type(fn) == "function" then
            fn(ziel)
            pruefe("7 Titel", tipp._zeilen[1], "Buff ausblenden")
        end
    end
    for reihe, seiten in pairs(D.INFO_OHNE_MARKE) do
        wahr("7 Reihe gibt es nicht: " .. reihe, D.ReiheMit(reihe) ~= nil)
        for _, schluessel in pairs(seiten) do
            wahr("7 kein Text: " .. schluessel, H.designer[schluessel] ~= nil)
        end
    end
end

if fehler == 0 then print("alles gut") else print(fehler .. " Fehler") os.exit(1) end
