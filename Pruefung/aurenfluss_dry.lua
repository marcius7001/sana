--[[
aurenfluss_dry: Füllrichtung und Umbruch der Aurenindikatoren (0.166.0).

Gemeldet mit Bild: "bei den Dauerbuffs kann ich die Größe der Box nicht
verändern, und ich hätte gern, dass, wenn mehrere Reihen/Spalten
aufgehen, von rechts nach links gefüllt wird".

  1. Die Rechnung: I.AurenFluss und I.AurenFlussVersatz.
  2. Die Vorgabe ändert nichts: Punkt an Punkt, nach rechts unten.
  3. Nach links: Richtung, Ankerpunkt der Auslegung, die Ecke am
     Behälter, und DAS ERSTE SYMBOL BLEIBT, WO ES STAND.
  4. Zurück auf die Vorgabe stellt alles zurück.
  5. Umbruch nach n: die Zeilenbreite; 0 ist wieder das Maß des Knopfes.
  6. Ein Client ohne die Richtungsfunktionen: wie bisher, nichts wirft.
  7. Das Abbild im Designer: Ursprung, Reihe, das Kästchen der
     nächsten Reihe auf der richtigen Seite.
  8. Felder, Designer-Reihe, Hilfetexte, Sprachen.

WAS DIE ATTRAPPE NICHT KANN: auslegen. Geprüft ist, was Sana dem
Behälter des Clients sagt, nicht, wo der die Symbole dann hinlegt.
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
-- Masse gehen durch Kern/Pixel und rasten auf Bildpunkte: Zahlen
-- gelten auf einen halben Punkt genau. Alles andere muss gleich sein.
do
    local genau = pruefe
    pruefe = function(t, ist, soll)
        if type(ist) == "number" and type(soll) == "number" then
            if math.abs(ist - soll) > 0.5 then genau(t, ist, soll) end
            return
        end
        genau(t, ist, soll)
    end
end

local welt = {print = function() end, gruppe = 3, leben = 70, lebenMax = 100,
    name = "Alda", klasse = "DRUID", kraftTyp = 0, kraftToken = "MANA",
    zeiger = {0, 0}, keineVorlagen = KARG, verbunden = true, rolle = "HEALER"}
local S, u = Stube.Laden(WURZEL, DATEIEN, welt)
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
Feuern("PLAYER_ENTERING_WORLD", true, false)

local A = S.module.auren
local V = S.kern.vorlage
local I = S.rahmen.indikator

-- 1. Die Rechnung -- gilt auch ohne Behälter.
do
    local sx, sy, ecke, je, anders = I.AurenFluss({})
    pruefe("1 Vorgabe sx", sx, 1) pruefe("1 Vorgabe sy", sy, -1)
    pruefe("1 Vorgabe Ecke", ecke, "TOPLEFT") pruefe("1 Vorgabe je", je, 0)
    pruefe("1 Vorgabe gilt als anders", anders, false)
    sx, sy, ecke, je, anders = I.AurenFluss({wachstum = "linksunten", jeLinie = 3})
    pruefe("1 links sx", sx, -1) pruefe("1 links sy", sy, -1)
    pruefe("1 links Ecke", ecke, "TOPRIGHT") pruefe("1 links je", je, 3)
    pruefe("1 links gilt nicht als anders", anders, true)
    sx, sy, ecke = I.AurenFluss({wachstum = "rechtsoben"})
    pruefe("1 oben Ecke", ecke, "BOTTOMLEFT") pruefe("1 oben sy", sy, 1)
    sx, sy, ecke = I.AurenFluss({wachstum = "linksoben"})
    pruefe("1 links oben Ecke", ecke, "BOTTOMRIGHT")
    sx, sy, ecke, je, anders = I.AurenFluss({wachstum = "quatsch", jeLinie = 99})
    pruefe("1 Unsinn ist nicht die Vorgabe", ecke, "TOPLEFT")
    pruefe("1 je nicht geklemmt", je, 20)
    pruefe("1 nil wirft oder ist anders", select(5, I.AurenFluss(nil)), false)
    -- Der Versatz: das Feld eines EINZELNEN Symbols (g = 24) bleibt.
    -- Punkt oben links, Symbol liegt bei x..x+24: nach links hängt der
    -- Behälter mit der RECHTEN Kante daran, also 24 weiter rechts.
    local dx, dy = I.AurenFlussVersatz("TOPLEFT", -1, -1, 24)
    pruefe("1 TOPLEFT links dx", dx, 24) pruefe("1 TOPLEFT links dy", dy, 0)
    dx, dy = I.AurenFlussVersatz("TOPRIGHT", -1, -1, 24)
    pruefe("1 TOPRIGHT links dx", dx, 0) pruefe("1 TOPRIGHT links dy", dy, 0)
    dx, dy = I.AurenFlussVersatz("TOPLEFT", 1, 1, 24)
    pruefe("1 TOPLEFT oben dx", dx, 0) pruefe("1 TOPLEFT oben dy", dy, -24)
    dx, dy = I.AurenFlussVersatz("BOTTOMRIGHT", 1, 1, 24)
    pruefe("1 BOTTOMRIGHT rechts oben dx", dx, -24) pruefe("1 BOTTOMRIGHT oben dy", dy, 0)
    dx, dy = I.AurenFlussVersatz("CENTER", -1, 1, 24)
    pruefe("1 CENTER links oben dx", dx, 12) pruefe("1 CENTER links oben dy", dy, -12)
end

-- 8. Felder, Seite, Texte -- auch ohne Behälter.
do
    local feld = {}
    for _, f in ipairs(V.FELDER) do feld[f.name] = f end
    wahr("8 kein Feld wachstum", feld.wachstum and feld.wachstum.art == "auswahl")
    pruefe("8 die Vorgabe steht nicht vorn", feld.wachstum and feld.wachstum.werte[1], "rechtsunten")
    pruefe("8 nicht vier Richtungen", feld.wachstum and #feld.wachstum.werte, 4)
    wahr("8 kein Feld jeLinie", feld.jeLinie and feld.jeLinie.min == 0 and feld.jeLinie.max == 20)
    local function Lies(p)
        local f = assert(io.open(WURZEL .. "/" .. p, "rb"))
        local t = f:read("*a") f:close() return t
    end
    local d = Lies("Oberflaeche/Designer.lua")
    wahr("8 keine Reihe aurenFluss", d:find('Reihe("aurenFluss"', 1, true) ~= nil)
    for _, w in ipairs(feld.wachstum and feld.wachstum.werte or {}) do
        wahr("8 kein Name für " .. w, d:find('["' .. w .. '"] = "', 1, true) ~= nil)
    end
    local h = Lies("Oberflaeche/Hilfetexte.lua")
    for _, k in ipairs({"Füllrichtung", "Umbruch nach (0 = Rand)"}) do
        local text = h:match('%["' .. k:gsub("[%(%)%.]", "%%%0") .. '"%] =%s*"([^"]+)"')
        wahr("8 kein Hilfetext zu " .. k, text ~= nil)
        wahr("8 Hilfetext zu " .. k .. " über 260 Bytes oder ohne Punkt",
            text and #text <= 260 and text:sub(-1) == ".")
        for _, datei in ipairs({"Englisch", "Franzoesisch", "Spanisch", "Russisch"}) do
            wahr("8 '" .. k .. "' fehlt in " .. datei,
                Lies("Sprache/" .. datei .. ".lua"):find('["' .. k .. '"] = ', 1, true) ~= nil)
        end
    end
end

-- 7. Das Abbild.
do
    local eltern = u.CreateFrame("Frame")
    local function Abbild(zusatz)
        local e = {art = "auren", quelle = "aurenBuffs", anker = "TOPLEFT",
            x = 0, y = 0, symbolGroesse = 24, abstand = 2}
        for k, v in pairs(zusatz or {}) do e[k] = v end
        local teil = I.Anlegen(eltern, e)
        I.Stellen(teil, e, eltern)
        return teil, e
    end
    local function Sichtbar(teil)
        local n = 0
        for _, k in ipairs(teil.kaestchen or {}) do if k:IsShown() then n = n + 1 end end
        return n
    end
    local function Punkt(k) local p = k._punkte[#k._punkte] return p[1], p[4], p[5] end
    local t = Abbild()
    wahr("7 INSTRUMENT: kein Abbild", type(t) == "table" and type(t.kaestchen) == "table")
    if type(t) == "table" and type(t.kaestchen) == "table" then
        pruefe("7 Vorgabe: nicht drei Kästchen", Sichtbar(t), 3)
        pruefe("7 Vorgabe: Breite", t.region:GetWidth(), 3 * 24 + 2 * 2)
        local p, x, y = Punkt(t.kaestchen[2])
        pruefe("7 Vorgabe: Ecke", p, "TOPLEFT") pruefe("7 Vorgabe: x", x, 26) pruefe("7 Vorgabe: y", y, 0)
        -- Umbruch nach 2, senkrecht, Vorgaberichtung: Spalte aus zwei,
        -- das dritte beginnt die nächste Spalte RECHTS.
        t = Abbild({senkrecht = true, jeLinie = 2})
        pruefe("7 je 2: nicht drei Kästchen", Sichtbar(t), 3)
        pruefe("7 je 2: Höhe", t.region:GetHeight(), 2 * 24 + 2)
        pruefe("7 je 2: Breite", t.region:GetWidth(), 24)
        p, x, y = Punkt(t.kaestchen[2])
        pruefe("7 je 2: das zweite liegt nicht darunter", y, -26)
        p, x, y = Punkt(t.kaestchen[3])
        pruefe("7 je 2: das dritte nicht rechts", x, 26) pruefe("7 je 2: das dritte nicht oben", y, 0)
        -- Dasselbe nach links: der Ursprung ist EIN Feld, die nächste
        -- Spalte liegt LINKS davon.
        t = Abbild({senkrecht = true, jeLinie = 2, wachstum = "linksunten"})
        pruefe("7 links: der Ursprung ist nicht ein Feld breit", t.region:GetWidth(), 24)
        pruefe("7 links: der Ursprung ist nicht ein Feld hoch", t.region:GetHeight(), 24)
        p, x, y = Punkt(t.kaestchen[1])
        pruefe("7 links: Ecke", p, "TOPRIGHT") pruefe("7 links: das erste nicht auf dem Ursprung", x, 0)
        p, x, y = Punkt(t.kaestchen[2])
        pruefe("7 links: das zweite nicht darunter", y, -26)
        p, x, y = Punkt(t.kaestchen[3])
        pruefe("7 links: das dritte nicht LINKS", x, -26) pruefe("7 links: das dritte nicht oben", y, 0)
        -- Waagerecht nach links oben.
        t = Abbild({jeLinie = 2, wachstum = "linksoben"})
        p, x, y = Punkt(t.kaestchen[2])
        pruefe("7 links oben: Ecke", p, "BOTTOMRIGHT") pruefe("7 links oben: das zweite nicht links", x, -26)
        p, x, y = Punkt(t.kaestchen[3])
        pruefe("7 links oben: das dritte nicht OBEN", y, 26) pruefe("7 links oben: x", x, 0)
        -- Der einzelne Platz kennt beides nicht.
        t = Abbild({quelle = "aurenEntfernbar", jeLinie = 4, wachstum = "linksoben"})
        pruefe("7 Platz: mehr als ein Kästchen", Sichtbar(t), 1)
        pruefe("7 Platz: Ecke", (Punkt(t.kaestchen[1])), "TOPLEFT")
    end
end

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
if not (type(A) == "table" and A.Kann and A.Kann()) then
    print("---- aurenfluss_dry" .. (KARG and " (karg)" or "") .. ": "
        .. (fehler == 0 and "alles gut (keine Behälter)" or (fehler .. " Fehler")))
    os.exit(fehler > 0 and 1 or 0)
end

local spieler
for knopf in pairs(A.behaelter) do
    if knopf.rahmen == "spieler" then spieler = knopf end
end
local b = spieler and A.behaelter[spieler].aurenbuffs
wahr("0 INSTRUMENT: kein Behälter aurenbuffs am Spieler", b ~= nil)
if b then
    -- DER BEHAELTER WIRD BEIM ANWENDEN ERSETZT: nie merken, immer holen.
    local r
    local function Anwenden()
        A.Anwenden()
        r = A.behaelter[spieler].aurenbuffs.rahmen
    end
    local function Setze(feld, wert)
        pruefe("0 " .. feld .. " lässt sich nicht setzen",
            V.Setzen("spieler", "aurenbuffs", feld, wert), true)
    end
    local function Punkt() local p = r._punkte[#r._punkte] return p[1], p[3], p[4], p[5] end
    Setze("anker", "TOPLEFT") Setze("x", -59) Setze("y", 6)
    Setze("symbolGroesse", 24) Setze("abstand", 2) Setze("senkrecht", true)
    Anwenden()
    -- 2.
    do
        local p, bp, x, y = Punkt()
        pruefe("2 Punkt", p, "TOPLEFT") pruefe("2 Bezugspunkt", bp, "TOPLEFT")
        pruefe("2 x", x, -59) pruefe("2 y", y, 6)
        local ri = rawget(r, "_richtung")
        pruefe("2 Richtung waagerecht", ri and ri[1], 1) pruefe("2 Richtung senkrecht", ri and ri[2], -1)
        pruefe("2 Ankerpunkt der Auslegung", rawget(r, "_flussanker"), "TOPLEFT")
        pruefe("2 Zeilenbreite nicht die Höhe", rawget(r, "_zeilenbreite"), spieler:GetHeight())
    end
    -- 3.
    Setze("wachstum", "linksunten")
    Anwenden()
    do
        local p, bp, x, y = Punkt()
        pruefe("3 der Behälter hängt nicht mit der rechten Ecke", p, "TOPRIGHT")
        pruefe("3 der Punkt am Unitframe hat sich geändert", bp, "TOPLEFT")
        -- Das erste Symbol lag bei -59..-35; die rechte Kante also -35.
        pruefe("3 DAS ERSTE SYMBOL IST GEWANDERT (x)", x, -59 + 24)
        pruefe("3 DAS ERSTE SYMBOL IST GEWANDERT (y)", y, 6)
        local ri = rawget(r, "_richtung")
        pruefe("3 Richtung nicht links", ri and ri[1], -1) pruefe("3 Richtung nicht unten", ri and ri[2], -1)
        pruefe("3 Ankerpunkt der Auslegung", rawget(r, "_flussanker"), "TOPRIGHT")
        pruefe("3 nicht genau ein Punkt", #r._punkte, 1)
    end
    Setze("wachstum", "linksoben")
    Anwenden()
    do
        local p, _, x, y = Punkt()
        pruefe("3b Ecke", p, "BOTTOMRIGHT") pruefe("3b x", x, -35) pruefe("3b y", y, 6 - 24)
        local ri = rawget(r, "_richtung")
        pruefe("3b Richtung nicht oben", ri and ri[2], 1)
    end
    -- 5.
    Setze("jeLinie", 3)
    Anwenden()
    pruefe("5 Zeilenbreite für drei", rawget(r, "_zeilenbreite"), 3 * 24 + 2 * 2 + 0.5)
    Setze("jeLinie", 1)
    Anwenden()
    pruefe("5 Zeilenbreite für eines", rawget(r, "_zeilenbreite"), 24.5)
    pruefe("5 je 21 lässt sich setzen", V.Setzen("spieler", "aurenbuffs", "jeLinie", 21), false)
    Setze("jeLinie", 0)
    Anwenden()
    pruefe("5 0 ist nicht wieder die Höhe", rawget(r, "_zeilenbreite"), spieler:GetHeight())
    -- 4.
    Setze("wachstum", "rechtsunten")
    Anwenden()
    do
        local p, bp, x, y = Punkt()
        pruefe("4 Punkt nicht zurück", p, "TOPLEFT") pruefe("4 x nicht zurück", x, -59)
        pruefe("4 y nicht zurück", y, 6)
        local ri = rawget(r, "_richtung")
        pruefe("4 Richtung nicht zurück", ri and ri[1], 1)
        pruefe("4 Ankerpunkt nicht zurück", rawget(r, "_flussanker"), "TOPLEFT")
    end
    pruefe("4 Unsinn lässt sich setzen", V.Setzen("spieler", "aurenbuffs", "wachstum", "quer"), false)
    -- 6. Ohne die Richtungen des Clients (AnchorUtil.FlowDirection fehlt).
    do
        local merk = u.AnchorUtil.FlowDirection
        u.AnchorUtil.FlowDirection = nil
        Setze("wachstum", "linksunten")
        local ok, err = pcall(Anwenden)
        wahr("6 ohne die Richtungen wirft es: " .. tostring(err), ok)
        local p, _, x = Punkt()
        pruefe("6 ohne die Richtungen nicht wie bisher (Punkt)", p, "TOPLEFT")
        pruefe("6 ohne die Richtungen nicht wie bisher (x)", x, -59)
        u.AnchorUtil.FlowDirection = merk
        Setze("wachstum", "rechtsunten")
        Anwenden()
    end
end

print("---- aurenfluss_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
