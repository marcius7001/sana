--[[
raster_dry: das Raster der Designer-Vorschau und das Einrasten (0.100.0).

  1. Vorgabe: aus, nicht eingerastet, nichts in der Datenbank, keine Linie.
  2. Die Weite: gespeichert, geklemmt, Linien von OBEN LINKS, je einen
     Bildpunkt stark; bei 0 sind alle weg.
  3. Die Rechnung: die obere linke Ecke springt auf den Rasterpunkt;
     ohne Schalter oder ohne Raster bleibt die Lage, wie sie ist.
  4. Beim Ziehen: mit Einrasten liegt der Indikator auf dem Raster,
     ohne nicht.
  5. Die Linien überleben den Neuaufbau und folgen der Lupe.
  6. Regler und Haken stehen auf der Seite; der Bericht nennt das Raster.
  7. Die Datei bleibt unter Luas Grenze von 200 lokalen Namen.

WAS DIE ATTRAPPE NICHT KANN: zeigen, wie die Linien aussehen.
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")

local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local LAUT = os.getenv("LAUT") == "1"

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end
local function nah(t, ist, soll, luft)
    if type(ist) ~= "number" or math.abs(ist - soll) > (luft or 1e-6) then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function laeuft(t, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then melde(t .. " wirft: " .. tostring(err)) end
    return ok
end

local DATEIEN = Stube.AusToc(WURZEL, TOC)

local welt = {print = function() end, gruppe = 5, leben = 70,
    lebenMax = 100, name = "Nolaf", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER"}

local S, u = Stube.Laden(WURZEL, DATEIEN, welt)

local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            local ok, err = pcall(f._skripte.OnEvent, f, ereignis, ...)
            if not ok then melde(ereignis .. " wirft: " .. tostring(err)) end
        end
    end
end

Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")

local V  = S.kern.vorlage
local Px = S.kern.pixel
local Sp = S.kern.speicher
local I  = S.rahmen.indikator
local D  = S.oberflaeche.designer
local F  = S.oberflaeche.fenster

wahr("0 Designer nicht geladen", type(D) == "table")
wahr("0 RasterSetzen nicht nach außen gegeben",
    type(D) == "table" and type(D.RasterSetzen) == "function")
if not (type(D) == "table" and type(D.RasterSetzen) == "function") then
    print("---- raster_dry: " .. fehler .. " Fehler")
    os.exit(1)
end


pruefe("0 F.Oeffnen meldet keinen Erfolg", F.Oeffnen("designer"), true)
wahr("0 Vorschau nicht gebaut", D.vorschau ~= nil)
local v = D.vorschau
local function Teil() return Sp.Teil("designer") end

-------------------------------------------------
-- 1. Vorgabe
-------------------------------------------------
pruefe("1 das Raster ist nicht aus", D.RasterLesen(), 0)
pruefe("1 Einrasten ist an", D.EinrastenLesen(), false)
pruefe("1 die Vorgabe steht in der Datenbank", Teil()["raster"], nil)
D.RasterZeichnen()
pruefe("1 ohne Raster Linien", D.RasterLinien(), 0)

-------------------------------------------------
-- 2. Die Weite
-------------------------------------------------
do
    v._breite, v._hoehe = 100, 40
    D.RasterSetzen(10)
    pruefe("2 nicht gespeichert", Teil()["raster"], 10)
    -- 100 breit: Linien bei 10..90 = 9; 40 hoch: bei 10..30 = 3.
    pruefe("2 nicht 12 Linien bei 100 x 40 und Weite 10", D.RasterLinien(), 12)
    local ra = D.Ra.rahmen
    wahr("2 kein Rasterrahmen", type(ra) == "table")
    local erste = D.Ra.linien[1]
    local stark = Px.Faktor() / Px.Skala(ra)
    nah("2 die Linie ist nicht einen Bildpunkt stark", erste:GetWidth(), stark)
    -- Von OBEN LINKS: die erste senkrechte hängt bei x = 10 an TOPLEFT.
    local p = erste._punkte and erste._punkte[1]
    if p then
        pruefe("2 die Linie hängt nicht oben links", p[1], "TOPLEFT")
        pruefe("2 die erste Linie liegt nicht bei 10", p[4], 10)
    end
    D.RasterSetzen(99)
    pruefe("2 nach oben nicht geklemmt", D.RasterLesen(), D.RASTER_MAX)
    D.RasterSetzen(-3)
    pruefe("2 nach unten nicht geklemmt", D.RasterLesen(), 0)
    pruefe("2 bei 0 stehen noch Linien", D.RasterLinien(), 0)
    pruefe("2 bei 0 ist die alte Linie noch zu sehen", erste:IsShown(), false)
    D.RasterSetzen(7.6)
    pruefe("2 keine ganze Zahl", D.RasterLesen(), 8)
end

-------------------------------------------------
-- 3. Die Rechnung
-------------------------------------------------
do
    v._breite, v._hoehe = 100, 40
    local region = {GetHeight = function() return 12 end}
    D.RasterSetzen(10)
    D.EinrastenSetzen(true)
    pruefe("3 nicht gespeichert", Teil()["einrasten"], true)
    -- Oberkante 11 unter dem Rand (40 - (17 + 12)) -> 10; links 23 -> 20.
    local x, y = D.Einrasten(23, 17, region)
    pruefe("3 links rastet nicht", x, 20)
    pruefe("3 DIE OBERKANTE RASTET NICHT VON OBEN", 40 - (y + 12), 10)
    -- Schon auf dem Raster: bleibt.
    x, y = D.Einrasten(30, 8, region)          -- oben = 40 - 20 = 20
    pruefe("3 auf dem Raster und doch verschoben (x)", x, 30)
    pruefe("3 auf dem Raster und doch verschoben (y)", y, 8)
    -- Außerhalb des Knopfes: rastet weiter.
    x, y = D.Einrasten(-14, 45, region)        -- oben = 40 - 57 = -17 -> -20
    pruefe("3 links außerhalb rastet nicht", x, -10)
    pruefe("3 oben außerhalb rastet nicht", 40 - (y + 12), -20)
    -- Schalter aus: nichts.
    D.EinrastenSetzen(false)
    x, y = D.Einrasten(23, 17, region)
    pruefe("3 OHNE SCHALTER GERASTET (x)", x, 23)
    pruefe("3 ohne Schalter gerastet (y)", y, 17)
    -- Schalter an, Raster aus: nichts.
    D.EinrastenSetzen(true)
    D.RasterSetzen(0)
    x, y = D.Einrasten(23, 17, region)
    pruefe("3 OHNE RASTER GERASTET (x)", x, 23)
    pruefe("3 ohne Raster gerastet (y)", y, 17)
end

-------------------------------------------------
-- 4. Beim Ziehen
-------------------------------------------------
do
    local griff = nil
    for _, g in ipairs(D.griffe or {}) do
        if g and g._skripte and g._skripte.OnDragStart then griff = g break end
    end
    wahr("4 INSTRUMENT: kein Griff in der Vorschau", griff ~= nil)
    if griff then
        local function Ziehen(zx, zy)
            D.Auffrischen()
            v._links, v._unten = 0, 0
            v._breite, v._hoehe = 100, 40
            welt.zeiger = {0, 0}
            pcall(griff._skripte.OnDragStart, griff)
            welt.zeiger = {zx, zy}
            if griff._skripte.OnUpdate then pcall(griff._skripte.OnUpdate, griff, 0.1) end
            local ox, oy = griff.ox, griff.oy
            local h = griff.teil and griff.teil.region and griff.teil.region:GetHeight() or 0
            pcall(griff._skripte.OnDragStop, griff)
            return ox, oy, h
        end
        D.RasterSetzen(10)
        D.EinrastenSetzen(false)
        local fx, fy, fh = Ziehen(13, 7)
        wahr("4 INSTRUMENT: der Zug liefert keine Lage", type(fx) == "number")
        if type(fx) == "number" then
            wahr("4 INSTRUMENT: der freie Zug liegt zufällig auf dem Raster",
                fx % 10 ~= 0 or (40 - (fy + fh)) % 10 ~= 0)
        end
        D.EinrastenSetzen(true)
        local ox, oy, h = Ziehen(13, 7)
        if type(ox) == "number" then
            nah("4 BEIM ZIEHEN NICHT AUF DEM RASTER (links)", ox % 10, 0)
            nah("4 beim Ziehen nicht auf dem Raster (oben)", (40 - (oy + h)) % 10, 0)
        else
            melde("4 der Zug mit Einrasten liefert keine Lage")
        end
        D.EinrastenSetzen(false)
    end
end

-------------------------------------------------
-- 5. Neuaufbau und Lupe
-------------------------------------------------
do
    D.RasterSetzen(10)
    D.Auffrischen()
    wahr("5 nach dem Neuaufbau keine Linien", D.RasterLinien() > 0)
    local ra = D.Ra.rahmen
    local vorher = D.Ra.linien[1]:GetWidth()
    D.LupeSetzen(2)
    D.Auffrischen()
    local nachher = D.Ra.linien[1]:GetWidth()
    nah("5 DIE LINIE WIRD MIT DER LUPE DICKER", nachher, Px.Faktor() / Px.Skala(ra))
    wahr("5 INSTRUMENT: die Lupe ändert die Skalierung nicht", nachher < vorher)
    D.LupeSetzen(1)
    D.Auffrischen()
end

-------------------------------------------------
-- 6. Seite und Bericht
-------------------------------------------------
wahr("6 kein Regler für das Raster", D.rasterHalter ~= nil)
wahr("6 kein Haken zum Einrasten", D.einrastenHalter ~= nil)
do
    local gefunden = false
    for _, z in ipairs(D.Bericht()) do
        if tostring(z):find("Raster: 10", 1, true) then gefunden = true end
    end
    wahr("6 der Bericht nennt das Raster nicht", gefunden)
    D.RasterSetzen(0)
end

-------------------------------------------------
-- 7. Unter 200 lokalen Namen
-------------------------------------------------
do
    local q = io.open(WURZEL .. "/Oberflaeche/Designer.lua", "rb")
    local text = q:read("*a") q:close()
    local fn, err = loadstring(text, "Designer.lua")
    wahr("7 DESIGNER.LUA LÄDT NICHT: " .. tostring(err), fn ~= nil)
    wahr("7 das Raster steht als lokaler Name da",
        text:find("\nlocal function Raster", 1, true) == nil
        and text:find("\nlocal Ra ", 1, true) == nil)
end

print("---- raster_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
