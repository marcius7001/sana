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
local gefragtJe = {}
local roh = F.Info
F.Info = function(halter, schluessel, marke, titel)
    if type(schluessel) == "string" and type(F.hilfeSeite) == "string" then
        if F.hilfeSeite == "designer" then gefragt[schluessel] = true end
        gefragtJe[F.hilfeSeite] = gefragtJe[F.hilfeSeite] or {}
        gefragtJe[F.hilfeSeite][schluessel] = true
    end
    return roh(halter, schluessel, marke, titel)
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
-- 2b. ALLE SEITEN UND LASCHEN (0.119.1). Verlangt: "jetzt die
--     restlichen Hilfetooltips fertigstellen". Jede Seite öffnen; was
--     dann noch ohne Text ist, oder ein Text ohne Bedienelement, fällt
--     hier auf -- auch bei einer Seite, die es heute noch nicht gibt.
-------------------------------------------------
do
    local namen = {}
    for k in pairs(F.seiten) do namen[#namen + 1] = k end
    table.sort(namen)
    for _, k in ipairs(namen) do
        pruefe("2b Seite " .. k .. " öffnet", F.Oeffnen(k), true)
    end
    local kaputt = {}
    for k, v in pairs(F.laschenFehler or {}) do kaputt[#kaputt + 1] = k .. ": " .. v end
    pruefe("2b Laschen mit Fehler: " .. table.concat(kaputt, " | "), #kaputt, 0)

    local teile = {}
    for k in pairs(F.infoOhne) do teile[#teile + 1] = k end
    table.sort(teile)
    for _, k in ipairs(teile) do
        local ohne = {}
        for b in pairs(F.infoOhne[k]) do ohne[#ohne + 1] = b end
        table.sort(ohne)
        pruefe("2b " .. k .. ": ohne Hilfetext: " .. table.concat(ohne, " | "), #ohne, 0)
    end

    local tafeln, texte = 0, 0
    for seite, tafel in pairs(H) do
        tafeln = tafeln + 1
        local waise = {}
        for k in pairs(tafel) do
            texte = texte + 1
            if not (gefragtJe[seite] and gefragtJe[seite][k]) then waise[#waise + 1] = k end
        end
        table.sort(waise)
        pruefe("2b " .. seite .. ": Texte ohne Bedienelement: "
            .. table.concat(waise, " | "), #waise, 0)
    end
    wahr("2b verdächtig wenige Tafeln: " .. tafeln, tafeln >= 14)
    wahr("2b verdächtig wenige Texte: " .. texte, texte >= 165)
    -- Die fünf Einzelrahmen: Name vom Client, Schlüssel fest.
    -- Seit 0.135.0 auf der Lasche "Anzeigen" der Seite.
    F.Oeffnen("zeigen")
    local fach = F.seiten["rahmen"].inhalt._sanaLaschenFaecher["zeigen"].inhalt
    local mitTitel = 0
    for _, b in ipairs(fach._sanaBausteine or {}) do
        for _, f2 in ipairs(b._sanaFaecher or {}) do
            for _, h in ipairs(f2._sanaBausteine or {}) do
                if h.infoText == H["rahmen.zeigen"]["Unitframe zeigen"] then
                    mitTitel = mitTitel + 1
                    wahr("2b der Titel ist der Schlüssel statt des Namens",
                        h.infoTitel ~= "Unitframe zeigen")
                end
            end
        end
    end
    pruefe("2b Einzelrahmen mit Hilfetext", mitTitel, 5)
end

-------------------------------------------------
-- 4. Die Texte selbst
-------------------------------------------------
do
    _G = u
    u.SanaProfile = u.SanaProfile or {}
    wahr("4 Sprache setzen", L.Setzen(L.EN))
    L.Festlegen()
    for seite, tafel in pairs(H) do
        for k, text in pairs(tafel) do
            local wo = seite .. " / " .. k
            wahr("4 kein Punkt am Ende: " .. wo, text:sub(-1) == ".")
            wahr("4 zu lang (" .. #text .. "): " .. wo, #text <= 260)
            local en = L.T(text)
            wahr("4 keine englische Fassung: " .. wo, en ~= text)
            wahr("4 englische Fassung ohne Punkt: " .. wo,
                type(en) == "string" and en:sub(-1) == ".")
        end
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

-------------------------------------------------
-- 8. ALLE Symbole des Designers (0.117.1). Gemeldet: "einige
--    Info-Knöpfe sind ohne Text, bitte prüfe alle".
-------------------------------------------------
do
    wahr("8 verdächtig wenige Symbole: " .. #F.infoKnoepfe, #F.infoKnoepfe >= 90)
    local ohneText, zuTief, stumm = 0, {}, 0
    local function Durch(eltern)
        for _, kind in ipairs(eltern._kinder or {}) do
            if type(kind) == "table" then
                if type(kind.info) == "table" then
                    local k, h = kind.info, kind
                    if type(h.infoText) ~= "string" or h.infoText == "" then
                        ohneText = ohneText + 1
                    end
                    -- Über JEDEM Geschwister: sonst kann der Haken
                    -- (Trefferfläche über die ganze Zeile) die Maus
                    -- bekommen, und das Symbol bleibt stumm.
                    for _, g in ipairs(h._kinder or {}) do
                        if g ~= k and type(g) == "table" and g.GetFrameLevel
                            and (g:GetFrameLevel() or 0) >= (k:GetFrameLevel() or 0) then
                            zuTief[#zuTief + 1] = tostring(h.infoTitel)
                        end
                    end
                    if tipp then
                        tipp._zeilen = {}
                        k._skripte.OnEnter(k)
                        if not (type(tipp._zeilen[2]) == "string" and #tipp._zeilen[2] > 10) then
                            stumm = stumm + 1
                        end
                        k._skripte.OnLeave(k)
                    end
                end
                Durch(kind)
            end
        end
    end
    Durch(F.rahmen)
    pruefe("8 Symbole ohne Text", ohneText, 0)
    pruefe("8 Symbole, die beim Überfahren nichts zeigen", stumm, 0)
    pruefe("8 Symbole nicht über ihren Geschwistern: "
        .. table.concat(zuTief, " | "), #zuTief, 0)
end

-------------------------------------------------
-- 9. Abschaltbar
-------------------------------------------------
do
    pruefe("9 am Anfang an", F.HilfeAn(), true)
    local k = F.infoKnoepfe[1]
    wahr("9 Abschalten", F.HilfeSetzen(false))
    pruefe("9 gespeichert", u.SanaProfile["hilfeAus"], true)
    pruefe("9 aus", F.HilfeAn(), false)
    local sichtbar = 0
    for _, x in ipairs(F.infoKnoepfe) do if x:IsShown() then sichtbar = sichtbar + 1 end end
    pruefe("9 Symbole noch sichtbar", sichtbar, 0)
    -- Auch das Fenster an einer Liste ohne Beschriftung schweigt.
    local r = D.ReiheMit("aurenBlocken")
    local ziel = r and r.links and r.links.infoAn
    local fn = ziel and ziel._skripte and ziel._skripte["OnEnter_haken"]
    if tipp and type(fn) == "function" then
        tipp._gezeigt = false
        fn(ziel)
        pruefe("9 Liste zeigt das Fenster trotzdem", tipp._gezeigt, false)
    end
    -- Ein NEU gebautes Element bleibt aus.
    F.hilfeSeite = "designer"
    local h = F.Haken(Stube.Attrappe("Frame"), "Indikator an",
        function() return true end, function() end, 200)
    F.hilfeSeite = nil
    wahr("9 neues Symbol ist sichtbar", h.info and not h.info:IsShown())

    wahr("9 Einschalten", F.HilfeSetzen(true))
    pruefe("9 nichts gespeichert", u.SanaProfile["hilfeAus"], nil)
    wahr("9 Symbol wieder da", k and k:IsShown())
end

-------------------------------------------------
-- 10. Die Seite "Einstellungen"
-------------------------------------------------
do
    pruefe("10 unten in der Leiste", F.UNTEN["optionen"], true)
    pruefe("10 öffnet", F.Oeffnen("optionen"), true)
    local ohne = {}
    for k2 in pairs(F.infoOhne["optionen"] or {}) do ohne[#ohne + 1] = k2 end
    pruefe("10 Beschriftungen ohne Hilfetext: " .. table.concat(ohne, " | "), #ohne, 0)
    for k2, text in pairs(H.optionen) do
        wahr("10 kein Punkt am Ende: " .. k2, text:sub(-1) == ".")
    end
    pruefe("10 englisches Befehlswort", S.WORT_EN and S.WORT_EN["settings"], "optionen")
    -- 0.118.0: die Seite "Tanks" kommt gleich mit ihren Texten.
    pruefe("10 Tanks öffnet", F.Oeffnen("gruppentanks"), true)
    local ohneT = {}
    for k2 in pairs(F.infoOhne["allgemein.gruppentanks"] or {}) do ohneT[#ohneT + 1] = k2 end
    wahr("10 Tanks: die Lasche hat keine Symbole bekommen",
        (function()
            local fach = F.LascheInhalt("allgemein", "gruppentanks")
            for _, b in ipairs(fach and fach._sanaBausteine or {}) do
                for _, f2 in ipairs(b._sanaFaecher or {}) do
                    for _, h in ipairs(f2._sanaBausteine or {}) do
                        if type(h.info) == "table" then return true end
                    end
                end
            end
            return false
        end)())
    pruefe("10 Tanks: Beschriftungen ohne Hilfetext: " .. table.concat(ohneT, " | "), #ohneT, 0)
    local zahlT = 0
    for _ in pairs(H["allgemein.gruppentanks"] or {}) do zahlT = zahlT + 1 end
    pruefe("10 Tanks: Zahl der Texte", zahlT, 8)  -- 8 seit 0.135.0: Eigene Skalierung steht auf der Seite Unitframes;  -- 9 seit 0.132.0: Titel als Reiter;  -- 8 seit 0.131.0: Tanks allein;  -- 7 seit 0.125.0: Eigene Skala
end

if fehler == 0 then print("alles gut") else print(fehler .. " Fehler") os.exit(1) end
