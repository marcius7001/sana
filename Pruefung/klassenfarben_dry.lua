--[[
klassenfarben_dry: eigene Schriftfarbe je Klasse (0.168.0).

Verlangt: "wir hatten [im Vorgänger] eine klassenbezogene Schriftfarbe, da
heller Namenstext bei einem Priester, wo der Lebensbalken in
Klassenfarbe ist, ungünstig ist -- das bitte in unseren Indikator für
den Namen einbauen".

  1. Der Text im Feld: lesen, schreiben, Unsinn.
  2. I.EigeneKlassenfarbe: nur Spieler, nur die Klasse, Geheimes nicht.
  3. I.Fuellen: die eigene Farbe GEHT VOR -- vor der Farbe, vor der
     Klassenfarbe -- und sie GEHT ZURÜCK, wenn derselbe Knopf einen
     anderen Charakter zeigt.
  4. Der Designer (D.Kf): die eigene Klasse zuerst, setzen, die Liste
     trägt das Farbfeld, entfernen; der Knopf nur, wenn es etwas zu
     entfernen gibt; nur am Text.
  5. Feld, Hilfetexte, Sprachen.
]]
local WURZEL = os.getenv("SANA") or ".."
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

local welt = {print = function() end, gruppe = 5, leben = 70,
              lebenMax = 100, name = "Nolaf", klasse = "PRIEST",
              zeiger = {0, 0}}
local S, u = Stube.Laden(WURZEL, AusToc("Sana.toc"), welt)

welt.klassenVon = {}
local SPIELER = {}
u.UnitClassBase = function(einheit)
    local k = welt.klassenVon[einheit]
    if k ~= nil then return k end
    return welt.klasse
end
u.UnitIsPlayer = function(einheit)
    if SPIELER[einheit] ~= nil then return SPIELER[einheit] end
    return true
end
u.RAID_CLASS_COLORS = u.RAID_CLASS_COLORS or {}
u.RAID_CLASS_COLORS.PRIEST = u.RAID_CLASS_COLORS.PRIEST or {r = 1, g = 1, b = 1}
u.RAID_CLASS_COLORS.WARRIOR = u.RAID_CLASS_COLORS.WARRIOR or {r = 0.78, g = 0.61, b = 0.43}

local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, ereignis, ...)
        end
    end
end
Feuern("ADDON_LOADED", "Sana")
Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")

local I = S.rahmen.indikator
local V = S.kern.vorlage
local function nah(t, ist, soll)
    if type(ist) ~= "number" or math.abs(ist - soll) > 0.006 then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end

-- 1.
do
    local t = I.KlassenFarben({klassenFarben = "PRIEST=0.10,0.20,0.30;MAGE=1,0,0.5"})
    nah("1 PRIEST r", t.PRIEST and t.PRIEST[1], 0.10)
    nah("1 PRIEST g", t.PRIEST and t.PRIEST[2], 0.20)
    nah("1 PRIEST b", t.PRIEST and t.PRIEST[3], 0.30)
    nah("1 MAGE b", t.MAGE and t.MAGE[3], 0.5)
    pruefe("1 leer", next(I.KlassenFarben({klassenFarben = ""})), nil)
    pruefe("1 fehlt", next(I.KlassenFarben({})), nil)
    pruefe("1 nil", next(I.KlassenFarben(nil)), nil)
    pruefe("1 Unsinn", next(I.KlassenFarben({klassenFarben = "quatsch;PRIEST=a,b,c;=1,1,1"})), nil)
    nah("1 über 1 wird geklemmt", I.KlassenFarben({klassenFarben = "PRIEST=7,1,1"}).PRIEST[1], 1)
    -- Schreiben: sortiert, zwei Stellen; hin und zurück derselbe Stand.
    local text = I.KlassenFarbenText({WARRIOR = {1, 0.5, 0}, PRIEST = {0.1, 0.1, 0.1}})
    pruefe("1 der Text", text, "PRIEST=0.10,0.10,0.10;WARRIOR=1.00,0.50,0.00")
    pruefe("1 hin und zurück", I.KlassenFarbenText(I.KlassenFarben({klassenFarben = text})), text)
    pruefe("1 leere Tabelle", I.KlassenFarbenText({}), "")
    pruefe("1 keine Tabelle", I.KlassenFarbenText(nil), "")
    pruefe("1 ein fremder Schlüssel fällt weg",
        I.KlassenFarbenText({PRIEST = {0, 0, 0}, ["nix da"] = {1, 1, 1}, [3] = {1, 1, 1}}),
        "PRIEST=0.00,0.00,0.00")
end

-- 2.
local DUNKEL = "PRIEST=0.10,0.10,0.10"
do
    local e = {klassenFarben = DUNKEL}
    welt.klassenVon = {party1 = "PRIEST", party2 = "WARRIOR", target = "PRIEST", party3 = "GEHEIM"}
    SPIELER.target = false
    nah("2 der Priester", (I.EigeneKlassenfarbe(e, "party1")), 0.10)
    pruefe("2 der Krieger hat eine", I.EigeneKlassenfarbe(e, "party2"), nil)
    pruefe("2 EIN NPC MIT DER KLASSE PRIEST WIRD GEFÄRBT", I.EigeneKlassenfarbe(e, "target"), nil)
    pruefe("2 eine geheime Klasse", I.EigeneKlassenfarbe(e, "party3"), nil)
    pruefe("2 ohne Charakter", I.EigeneKlassenfarbe(e, nil), nil)
    pruefe("2 ohne Feld", I.EigeneKlassenfarbe({}, "party1"), nil)
    pruefe("2 leeres Feld", I.EigeneKlassenfarbe({klassenFarben = ""}, "party1"), nil)
    SPIELER.party1 = "GEHEIM"
    pruefe("2 geheimes 'ist Spieler'", I.EigeneKlassenfarbe(e, "party1"), nil)
    SPIELER.party1 = nil
end

-- 3.
local FEST = {0.2, 0.3, 0.4, 0.8}
local eltern = u.CreateFrame("Frame", nil, u.UIParent)
local function Eintrag(zusatz)
    local e = V.NeuerEintrag("p")
    e.art = "text" e.quelle = "name"
    e.farbe = {FEST[1], FEST[2], FEST[3], FEST[4]}
    for k, v in pairs(zusatz or {}) do e[k] = v end
    return e
end
do
    pruefe("3 ein neuer Eintrag hat schon Farben", V.NeuerEintrag("p").klassenFarben, "")
    local e = Eintrag({klassenFarben = DUNKEL})
    local teil = I.Anlegen(eltern, e)
    I.Stellen(teil, e, eltern)
    local function Farbe(charakter)
        local ok, err = pcall(I.Fuellen, teil, e, charakter, "gruppe")
        if not ok then melde("3 I.Fuellen wirft: " .. tostring(err)) end
        return teil.region._textFarbe or {}
    end
    local f = Farbe("party1")
    nah("3 DER PRIESTER IST NICHT DUNKEL (r)", f[1], 0.10)
    nah("3 der Priester (g)", f[2], 0.10)
    nah("3 die Deckkraft ist nicht die der Farbe", f[4], FEST[4])
    -- DERSELBE KNOPF, ein anderer Charakter: zurück auf die Farbe.
    f = Farbe("party2")
    nah("3 DER KRIEGER BEHÄLT DAS DUNKEL DES PRIESTERS (r)", f[1], FEST[1])
    nah("3 der Krieger (b)", f[3], FEST[3])
    f = Farbe("party1")
    nah("3 der Priester wieder", f[1], 0.10)
    -- Der NPC mit der Klasse PRIEST: die Farbe.
    f = Farbe("target")
    nah("3 der NPC ist dunkel", f[1], FEST[1])
    -- MIT KLASSENFARBE: die eigene geht vor, sonst die Klassenfarbe.
    e.klassenfarbe = true
    f = Farbe("party1")
    nah("3 die Klassenfarbe gewinnt gegen die eigene", f[1], 0.10)
    f = Farbe("party2")
    nah("3 der Krieger nicht in Klassenfarbe", f[1], 0.78)
    e.klassenfarbe = false
    -- Ohne Feld tut der Block nichts (kein Zurückfärben, wie vorher).
    local e2 = Eintrag()
    local teil2 = I.Anlegen(eltern, e2)
    I.Stellen(teil2, e2, eltern)
    teil2.region._textFarbe = {0.5, 0.5, 0.5, 1}
    pcall(I.Fuellen, teil2, e2, "party2", "gruppe")
    nah("3 ohne Feld wird gefärbt", teil2.region._textFarbe[1], 0.5)
    -- Ein Kasten bekommt sie nicht.
    local e3 = V.NeuerEintrag("k")
    e3.art = "kasten" e3.klassenFarben = DUNKEL
    local teil3 = I.Anlegen(eltern, e3)
    I.Stellen(teil3, e3, eltern)
    wahr("3 am Kasten wirft es", (pcall(I.Fuellen, teil3, e3, "party1", "gruppe")))
end

-- 5.
do
    local feld = {}
    for _, f in ipairs(V.FELDER) do feld[f.name] = f end
    wahr("5 kein Feld klassenFarben", feld.klassenFarben and feld.klassenFarben.art == "text")
    local function Lies(p)
        local f = assert(io.open(WURZEL .. "/" .. p, "rb"))
        local t = f:read("*a") f:close() return t
    end
    local h = Lies("Oberflaeche/Hilfetexte.lua")
    for _, k in ipairs({"Schriftfarbe je Klasse", "Farbe dieser Klasse"}) do
        local text = h:match('%["' .. k .. '"%] =%s*"([^"]+)"')
        wahr("5 kein Hilfetext zu " .. k, text ~= nil)
        wahr("5 Hilfetext zu " .. k .. " über 260 Bytes oder ohne Punkt",
            text and #text <= 260 and text:sub(-1) == ".")
    end
    for _, datei in ipairs({"Englisch", "Franzoesisch", "Spanisch", "Russisch"}) do
        local s = Lies("Sprache/" .. datei .. ".lua")
        for _, k in ipairs({"Schriftfarbe je Klasse", "Farbe dieser Klasse",
            "Eigene Farbe dieser Klasse entfernen"}) do
            wahr("5 '" .. k .. "' fehlt in " .. datei, s:find('["' .. k .. '"] = ', 1, true) ~= nil)
        end
    end
end

-- 4. Der Designer.
do
    local D = S.oberflaeche and S.oberflaeche.designer
    local F = S.oberflaeche and S.oberflaeche.fenster
    wahr("4 INSTRUMENT: kein Designer", type(D) == "table" and type(D.Kf) == "table")
    if type(D) == "table" and type(D.Kf) == "table" then
        u.CLASS_SORT_ORDER = {"WARRIOR", "PRIEST", "MAGE"}
        u.LOCALIZED_CLASS_NAMES_MALE = {WARRIOR = "Krieger", PRIEST = "Priester", MAGE = "Magier"}
        welt.klassenVon = {}
        welt.klasse = "PRIEST"
        pruefe("4 Designer öffnen", F.Oeffnen("designer"), true)
        -- Der Namenstext der Vorlage, sonst einer aus dem Katalog.
        local art = D.Vorlagenart()
        local e
        for _, x in ipairs(V.Indikatoren(art) or {}) do
            if x.art == "text" and x.quelle == "name" then e = x end
        end
        if not e then
            local neu = D.AusKatalog("Namenstext")
            if type(neu) == "table" then e = V.Finden(art, neu.kennung) end
        end
        wahr("4 INSTRUMENT: kein Namenstext in der Vorlage", e ~= nil)
        if e then
            D.Waehlen(e.kennung)
            local function E() return V.Finden(art, e.kennung) end
            pruefe("4 am Anfang nicht die eigene Klasse", D.Kf.Ziel(), "PRIEST")
            pruefe("4 am Anfang schon eine Farbe", D.Kf.Hat(), false)
            local liste = D.Kf.Klassen()
            pruefe("4 nicht drei Klassen", #liste, 3)
            pruefe("4 die Reihenfolge des Clients", liste[1].wert, "WARRIOR")
            -- Ohne eigene Farbe ein KLEINES Feld (6) in der Farbe des
            -- Indikators, kein nackter Name -- siehe D.Kf.Klassen.
            wahr("4 ohne eigene Farbe kein kleines Farbfeld: " .. tostring(liste[2].text),
                tostring(liste[2].text):find(":6:6:0:0:", 1, true) ~= nil
                and tostring(liste[2].text):find("|t Priester", 1, true) ~= nil)
            for _, x in ipairs(liste) do
                wahr("4 EIN NACKTER KLASSENNAME IN DER LISTE: " .. tostring(x.text),
                    tostring(x.text):find("^|T[^|]+|t .+$") ~= nil)
            end
            -- Ohne eigene Farbe zeigt der Wähler die des Indikators.
            local r0 = D.Kf.Farbe()
            nah("4 der Wähler zeigt nicht die Farbe des Indikators", r0,
                type(E().farbe) == "table" and E().farbe[1] or 1)
            D.Kf.Setzen(0.1, 0.2, 0.3)
            pruefe("4 nicht gespeichert", E().klassenFarben, "PRIEST=0.10,0.20,0.30")
            pruefe("4 Hat nach dem Setzen", D.Kf.Hat(), true)
            nah("4 der Wähler zeigt nicht die eigene", (D.Kf.Farbe()), 0.1)
            liste = D.Kf.Klassen()
            wahr("4 DIE LISTE TRÄGT KEIN GROSSES FARBFELD: " .. tostring(liste[2].text),
                tostring(liste[2].text):find(":10:10:0:0:8:8:0:8:0:8:26:51:77|t Priester", 1, true) ~= nil)
            wahr("4 der Krieger trägt ein grosses: " .. tostring(liste[1].text),
                tostring(liste[1].text):find(":6:6:0:0:", 1, true) ~= nil)
            -- Eine zweite Klasse, die erste bleibt.
            D.Kf.Waehlen("MAGE")
            pruefe("4 Waehlen wählt nicht", D.Kf.Ziel(), "MAGE")
            pruefe("4 der Magier hat schon eine", D.Kf.Hat(), false)
            D.Kf.Setzen(1, 0, 0)
            pruefe("4 zwei Klassen", E().klassenFarben, "MAGE=1.00,0.00,0.00;PRIEST=0.10,0.20,0.30")
            -- Entfernen nimmt NUR die gewählte.
            pruefe("4 Weg meldet nicht", D.Kf.Weg(), true)
            pruefe("4 Weg nahm die falsche", E().klassenFarben, "PRIEST=0.10,0.20,0.30")
            pruefe("4 Weg ohne Farbe", D.Kf.Weg(), false)
            -- Eine Klasse, die es nicht gibt, ist kein Ziel.
            D.Kf.Waehlen("QUATSCH")
            pruefe("4 eine unbekannte Klasse bleibt Ziel", D.Kf.Ziel(), "PRIEST")
            -- Die Reihen.
            local r1, r2 = D.ReiheMit("klassenFarben"), D.ReiheMit("klassenFarbenWeg")
            wahr("4 keine Reihe klassenFarben", type(r1) == "table" and r1.linksGilt ~= nil)
            wahr("4 keine Reihe klassenFarbenWeg", type(r2) == "table" and r2.rechtsGilt ~= nil)
            if type(r1) == "table" and type(r2) == "table" then
                pruefe("4 am Namenstext fehlt die Reihe", r1.linksGilt() and true or false, true)
                pruefe("4 der Knopf fehlt, obwohl es eine Farbe gibt", r2.rechtsGilt() and true or false, true)
                D.Kf.Weg()
                pruefe("4 nach dem Entfernen noch im Feld", E().klassenFarben, "")
                pruefe("4 der Knopf steht da, ohne Farbe", r2.rechtsGilt() and true or false, false)
                -- NICHT AN EINEM KASTEN -- und zwar an einem, der die
                -- Einheitenfarbe nimmt: nur dort entscheidet die ART.
                -- Im Katalog steht kein nackter Kasten: ein leerer
                -- Text, dessen Art umgestellt wird.
                local kasten = D.AusKatalog("Leerer Text")
                wahr("4 INSTRUMENT: kein leerer Text im Katalog", type(kasten) == "table")
                if type(kasten) == "table" then
                    D.Waehlen(kasten.kennung)
                    pruefe("4 am leeren Text fehlt die Reihe", r1.linksGilt() and true or false, true)
                    pruefe("4 INSTRUMENT: die Art lässt sich nicht stellen",
                        V.Setzen(art, kasten.kennung, "art", "kasten"), true)
                    local x = V.Finden(art, kasten.kennung)
                    wahr("4 INSTRUMENT: der Kasten nimmt keine Einheitenfarbe",
                        I.NimmtEinheitenfarbe(x.art, x.quelle) and true or false)
                    pruefe("4 DIE REIHE STEHT AM KASTEN", r1.linksGilt() and true or false, false)
                    pruefe("4 der Farbwähler steht am Kasten", r1.rechtsGilt() and true or false, false)
                end
            end
            -- Ohne die Liste des Clients: aus RAID_CLASS_COLORS, sortiert.
            u.CLASS_SORT_ORDER = nil
            local alle = D.Kf.Alle()
            wahr("4 ohne CLASS_SORT_ORDER keine Klassen", #alle >= 2)
            local sortiert = true
            for i = 2, #alle do if alle[i - 1] > alle[i] then sortiert = false end end
            wahr("4 ohne CLASS_SORT_ORDER nicht sortiert", sortiert)
        end
    end
end

print("---- klassenfarben_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
