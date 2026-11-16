--[[
Trockenlauf 0.127.0: "Auf Vorgabe zurück" je Einstellung im Designer.

  1. Ein FRISCH aus dem Katalog angelegter Indikator trägt KEINEN
     Punkt -- sonst hiesse "geändert" etwas anderes als "anders als
     angelegt".
  2. Ein verstellter Wert bekommt den Punkt, und nur er.
  3. Der Klick auf den Punkt schreibt die Vorgabe -- die des
     Katalogeintrags, wo er eine hat, sonst die des Feldes.
  4. Art und Quelle haben keinen Punkt.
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

local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.Ladeliste(WURZEL, os.getenv("TOC") or "Sana.toc",
    "Module/Zustand.lua", "Module/Ressourcenbalken.lua")
local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
              name = "Nolaf", klasse = "PRIEST", kraftTyp = 0,
              kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
              rolle = "HEALER", anfuehrer = true, bereit = "ready",
              stufe = 80, einstufung = "elite", marker = {["raid1"] = 3}}
local S, u = Stube.Laden(WURZEL, DATEIEN, welt)
for _, f in ipairs(welt.rahmen or {}) do
    for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
        if f._ereignisse and f._ereignisse[e] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e)
        end
    end
end

local V = S.kern.vorlage
local D = S.oberflaeche.designer
local F = S.oberflaeche.fenster
pruefe("0 Designer öffnet nicht", F.Oeffnen("designer"), true)
wahr("0 D.Vg fehlt", type(D.Vg) == "table")
wahr("0 F.Geaendert fehlt", type(F.Geaendert) == "function")
if fehler > 0 then print("---- vorgabe_dry: " .. fehler .. " Fehler") os.exit(1) end

local ART = D.Vorlagenart()
local function Leeren()
    local liste = V.Indikatoren(ART)
    for i = #liste, 1, -1 do V.Entfernen(ART, liste[i].kennung) end
end
local function Punkt(feld)
    for _, k in ipairs(D.Vg.knoepfe) do
        if k.sanaFeld == feld and k:IsVisible() then return k end
    end
    return nil
end
local function Sichtbare()
    local namen = {}
    for _, k in ipairs(D.Vg.knoepfe) do
        if k:IsVisible() then namen[#namen + 1] = k.sanaFeld end
    end
    table.sort(namen)
    return table.concat(namen, ",")
end

wahr("0 keine Punkte gebaut (" .. #D.Vg.knoepfe .. ")", #D.Vg.knoepfe >= 40)

-------------------------------------------------
-- 1. Frisch angelegt: kein Punkt, bei KEINEM Katalogeintrag
-------------------------------------------------
local angelegt = 0
for _, e in ipairs(D.KATALOG) do
    Leeren()
    local neu = D.AusKatalog(e.name)
    if type(neu) == "table" then
        angelegt = angelegt + 1
        pruefe("1 " .. e.name .. ": frisch angelegt und schon geändert ["
            .. Sichtbare() .. "]", D.Vg.Marken(), 0)
        -- und der Katalogeintrag wird wiedergefunden
        wahr("1 " .. e.name .. ": der Katalogeintrag wird nicht gefunden",
            D.Vg.Katalog(neu) == e.vorgabe)
    end
end
wahr("1 zu wenige Katalogeinträge angelegt (" .. angelegt .. ")",
    angelegt >= 30)

-------------------------------------------------
-- 2. und 3. Verstellen, Punkt, zurück -- am Statustext, weil sein
-- Katalogeintrag von der Feldvorgabe ABWEICHT (rot, mittig).
-------------------------------------------------
Leeren()
local st = D.AusKatalog("Statustext")
wahr("2 kein Statustext", type(st) == "table")
if type(st) == "table" then
    local k = st.kennung
    -- a) Zahl
    V.Setzen(ART, k, "x", 17)
    D.Auffrischen()
    pruefe("2a nur x ist geändert", Sichtbare(), "x")
    local px = Punkt("x")
    wahr("2a kein Punkt für x", px ~= nil)
    if px then
        px._skripte.OnClick(px)
        pruefe("3a x steht nicht auf der Katalogvorgabe",
            V.Finden(ART, k).x, 0)
        pruefe("3a der Punkt bleibt stehen", px:IsShown() and true or false,
            false)
    end
    -- b) Farbe: die Vorgabe ist das ROT des Katalogs, nicht Weiss.
    V.Setzen(ART, k, "farbe", {0.2, 0.9, 0.2, 1})
    D.Auffrischen()
    pruefe("2b nur die Farbe ist geändert", Sichtbare(), "farbe")
    local pf = Punkt("farbe")
    wahr("2 kein Punkt für farbe", pf ~= nil)
    if pf then
        pf._skripte.OnClick(pf)
        local f = V.Finden(ART, k).farbe
        pruefe("3b Rot", f[1], 1)
        pruefe("3b Grün", f[2], 0.35)
        pruefe("3b Blau", f[3], 0.35)
        -- eine KOPIE: der Katalog darf nicht an der Vorlage hängen
        local kat = D.Vg.Katalog(V.Finden(ART, k))
        wahr("3b die Vorlage teilt sich die Farbtabelle mit dem Katalog",
            f ~= kat.farbe)
    end
    -- c) Liste: die Ausrichtung des Katalogs ist CENTER, die des
    -- Feldes LEFT. LEFT gilt hier also als geändert.
    V.Setzen(ART, k, "ausrichtung", "LEFT")
    D.Auffrischen()
    pruefe("2c nur die Ausrichtung ist geändert", Sichtbare(), "ausrichtung")
    local pa = Punkt("ausrichtung")
    wahr("2 kein Punkt für ausrichtung", pa ~= nil)
    if pa then
        pa._skripte.OnClick(pa)
        pruefe("3c Ausrichtung", V.Finden(ART, k).ausrichtung, "CENTER")
    end
    -- d) Haken, ohne Katalogwert: die Feldvorgabe gilt.
    V.Setzen(ART, k, "einkuerzen", true)
    D.Auffrischen()
    -- EIN HAKEN TRÄGT KEINEN PFEIL (0.128.1): zwei Zustände, der
    -- Klick auf den Haken ist der Weg zurück.
    pruefe("2d ein Haken trägt einen Pfeil", Sichtbare(), "")
    pruefe("2d Pfeil am Einkürzen", Punkt("einkuerzen"), nil)
    V.Setzen(ART, k, "einkuerzen", false)
    D.Auffrischen()
    pruefe("3 am Ende ist nichts mehr geändert", D.Vg.Marken(), 0)

    -- e) Das EIGENE Schreiben zieht den Punkt nach, ohne Auffrischen.
    -- Darum über die Reihe und nicht über V.Setzen.
    pruefe("2e Geaendert vor dem Schreiben", D.Vg.Geaendert("y"), false)
    pruefe("2e Schreiben", D.Vg.Schreiben("y", 9), true)
    pruefe("2e Geaendert nach dem Schreiben", D.Vg.Geaendert("y"), true)
    pruefe("2e der Punkt folgt dem eigenen Schreiben nicht", Sichtbare(), "y")
    pruefe("2e Zurueck meldet Misserfolg", D.Vg.Zurueck("y"), true)
    pruefe("2e y", V.Finden(ART, k).y, 0)
end

-- DER PFEIL (0.127.1): die Kehre, 14 gross, in der Akzentfarbe und
-- unter der Maus weiss.
do
    local St = S.oberflaeche.stil
    local k = D.Vg.knoepfe[1]
    local z = k and k.sanaZeichen
    wahr("6 der Knopf trägt kein Zeichen", type(z) == "table")
    if type(z) == "table" then
        pruefe("6 falsche Grafik", z._textur, St.KEHRE)
        wahr("6 Breite des Knopfes " .. tostring(k:GetWidth()),
            math.abs(k:GetWidth() - 14) < 0.5)
        local f = St.AkzentFarbe(1)
        pruefe("6 nicht in der Akzentfarbe", z._vertex and z._vertex[1], f[1])
        k._skripte.OnEnter(k)
        pruefe("6 unter der Maus nicht weiss",
            z._vertex[1] + z._vertex[2] + z._vertex[3], 3)
        k._skripte.OnLeave(k)
        pruefe("6 danach nicht wieder Akzent", z._vertex[2], f[2])
    end
    local f = io.open(WURZEL .. "/Media/Rund/Kehre.tga", "rb")
    wahr("6 Media/Rund/Kehre.tga fehlt", f ~= nil)
    if f then f:close() end
end

-- f) Wer die QUELLE umstellt, hat keinen Statustext mehr: dann gilt
-- der Katalogeintrag nicht, und die Vorgabe ist die des Feldes.
if type(st) == "table" then
    V.Setzen(ART, st.kennung, "quelle", "name")
    D.Auffrischen()
    pruefe("3f der Katalogeintrag gilt nach dem Quellenwechsel weiter",
        D.Vg.Katalog(V.Finden(ART, st.kennung)), nil)
    pruefe("3f Vorgabe der Ausrichtung", D.Vg.Von("ausrichtung"), "LEFT")
end

-------------------------------------------------
-- 4. Art und Quelle
-------------------------------------------------
for _, k in ipairs(D.Vg.knoepfe) do
    wahr("4 Punkt an " .. tostring(k.sanaFeld),
        k.sanaFeld ~= "art" and k.sanaFeld ~= "quelle")
end
do
    -- Kein Pfeil hängt an einem Haken, auf keiner Reihe.
    local anHaken = 0
    for _, k in ipairs(D.Vg.knoepfe) do
        local h = k:GetParent()
        if type(h) == "table" and type(h.text) == "table"
            and h.marke == nil and h.sanaMarke == nil then
            for _, kind in ipairs(h._kinder or {}) do
                if kind._art == "CheckButton" then anHaken = anHaken + 1 end
            end
        end
    end
    pruefe("4 Pfeile an Haken", anHaken, 0)
end
pruefe("4 Punkt an der Art", Punkt("art"), nil)
pruefe("4 Punkt an der Quelle", Punkt("quelle"), nil)
pruefe("4 Vorgabe der Art", D.Vg.Von("art"), nil)

-- 5. Nichts gewählt: nichts geändert, nichts wirft.
Leeren()
D.Auffrischen()
pruefe("5 ohne Auswahl ist etwas geändert", D.Vg.Marken(), 0)
pruefe("5 Zurueck ohne Auswahl", D.Vg.Zurueck("x"), false)

print("---- vorgabe_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
