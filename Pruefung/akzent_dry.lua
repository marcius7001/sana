--[==[
Trockenlauf 0.110.0: der Akzentrand (Rahmen/Indikator.Akzent) und die
feinen Rahmen (Media/Fein, Feld "randZier").

  1. Vier Dateien, 32 x 32, Mitte durchsichtig, Band deckend.
  2. Am ECHTEN Ressourcenbalken: ohne randAn nichts; mit randAn vier
     Linien in Dicke und Farbe des Eintrags; mit randZier EIN Bild in
     neun Teilen und keine Linie; und wieder zurück.
  3. An der Fläche kommt nur das Bild dazu, nie eine zweite Linie.
  4. Jedes Leistenmodul und die Vorschau rufen den Helfer.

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
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e)
        end
    end
end
local A, V, K, I = S.kern.aussehen, S.kern.vorlage, S.rahmen.knopf, S.rahmen.indikator

-------------------------------------------------
-- 1. Die Dateien
-------------------------------------------------
local ORDNER = WURZEL .. "/Media/Fein/"
pruefe("1 Zahl der feinen Rahmen", #(A.FEINRAHMEN or {}), 4)
do
    local inListe = {}
    for _, n in ipairs(A.FEINRAHMEN or {}) do inListe[n .. ".tga"] = true end
    local p = io.popen('ls "' .. ORDNER .. '" 2>/dev/null')
    local n = 0
    for name in p:lines() do
        n = n + 1
        wahr("1 " .. name .. " liegt im Ordner, steht aber nicht in der Liste",
            inListe[name])
    end
    p:close()
    pruefe("1 Zahl der Dateien im Ordner", n, 4)
end
local function Wort(d, i) return d:byte(i) + d:byte(i + 1) * 256 end
for _, n in ipairs(A.FEINRAHMEN or {}) do
    local f = io.open(ORDNER .. n .. ".tga", "rb")
    wahr("1 " .. n .. ".tga fehlt", f ~= nil)
    if f then
        local d = f:read("*a"); f:close()
        pruefe("1 " .. n .. ": Breite", Wort(d, 13), 32)
        pruefe("1 " .. n .. ": Höhe", Wort(d, 15), 32)
        pruefe("1 " .. n .. ": Bit je Texel", d:byte(17), 32)
        pruefe("1 " .. n .. ": Länge", #d, 18 + 32 * 32 * 4)
        local function Alpha(x, y) return d:byte(22 + (y * 32 + x) * 4) end
        pruefe("1 " .. n .. ": die Mitte ist nicht durchsichtig", Alpha(16, 16), 0)
        pruefe("1 " .. n .. ": innen am Schnittrand nicht durchsichtig",
            Alpha(A.FEIN_RAND, A.FEIN_RAND), 0)
        wahr("1 " .. n .. ": das Band ist nicht deckend",
            Alpha(1, 16) >= 240 and Alpha(16, 1) >= 240
            and Alpha(30, 16) >= 240 and Alpha(16, 30) >= 240)
    end
end
wahr("1 kein Pfad für Gold", type(A.FeinPfad("Gold")) == "string")
pruefe("1 ein Pfad für den leeren Namen", A.FeinPfad(""), nil)
pruefe("1 ein Pfad für einen fremden Namen", A.FeinPfad("Bronze"), nil)

-------------------------------------------------
-- 2. Am echten Ressourcenbalken
-------------------------------------------------
local BALKEN = "ressourcen"
wahr("2 kein Eintrag", V.Hinzufuegen("gruppe", {art = BALKEN,
    kennung = "akzentprobe", quelle = BALKEN, anker = "BOTTOMLEFT",
    x = 0, y = 0, breite = 0, hoehe = 8, ebene = "flaeche"}) ~= nil)
local function Frisch()
    K.AlleAuffrischen("indikatoren")
    S.kern.kampf.Nachholen()
    local satz = S.rahmen.gruppe.knoepfe[1].teile[BALKEN]
    return type(satz) == "table" and satz["akzentprobe"] or nil
end
local b = Frisch()
wahr("2 kein Balken am Knopf", b ~= nil)
if b then
    wahr("2 ohne randAn steht schon ein Akzentrand",
        not (b.sanaAkzent and b.sanaAkzent:IsShown()))
    V.Setzen("gruppe", "akzentprobe", "randAn", true)
    V.Setzen("gruppe", "akzentprobe", "randDicke", 2)
    V.Setzen("gruppe", "akzentprobe", "randFarbe", {1, 0.8, 0.2, 1})
    b = Frisch()
    local a = b.sanaAkzent
    wahr("2 DER AKZENTRAND STEHT NICHT", a ~= nil and a:IsShown())
    if a then
        wahr("2 der Rand liegt nicht über dem Balken",
            (a._ebene or 0) > (b._ebene or 1))
        for i = 1, 4 do
            local k = a.kanten[i]
            wahr("2 Linie " .. i .. " fehlt", k:IsShown())
            local f = k._farbe or {}
            wahr("2 Linie " .. i .. " hat nicht die Randfarbe",
                f[1] == 1 and f[2] == 0.8 and f[3] == 0.2)
        end
        -- Ungefähr: P rastet auf ganze Bildpunkte, 2 wird 2,13.
        wahr("2 die obere Linie ist nicht 2 dick (" .. tostring(a.kanten[1]._hoehe) .. ")",
            math.abs((a.kanten[1]._hoehe or 0) - 2) < 0.3)
        wahr("2 die linke Linie ist nicht 2 dick (" .. tostring(a.kanten[3]._breite) .. ")",
            math.abs((a.kanten[3]._breite or 0) - 2) < 0.3)
        wahr("2 mit der Linie steht auch das Bild", not a.bild:IsShown())
        -- BIS 8, seit 0.168.3: der Regler lief schon immer bis 8,
        -- gezeichnet wurde höchstens 4 (Revision, Fund 5.7).
        V.Setzen("gruppe", "akzentprobe", "randDicke", 8)
        b = Frisch()
        a = b.sanaAkzent
        wahr("2 die obere Linie ist nicht 8 dick (" .. tostring(a.kanten[1]._hoehe) .. ")",
            math.abs((a.kanten[1]._hoehe or 0) - 8) < 0.6)
        V.Setzen("gruppe", "akzentprobe", "randDicke", 2)
        b = Frisch()
        a = b.sanaAkzent

        -- DAS BAND.
        pruefe("2 randZier lässt sich nicht setzen",
            V.Setzen("gruppe", "akzentprobe", "randZier", "Gold"), true)
        b = Frisch(); a = b.sanaAkzent
        wahr("2 DAS BAND STEHT NICHT", a.bild:IsShown())
        pruefe("2 die falsche Datei", a.bild._textur, A.FeinPfad("Gold"))
        pruefe("2 der Schnittrand", (a.bild._slice or {})[1], A.FEIN_RAND)
        for i = 1, 4 do
            wahr("2 Linie " .. i .. " steht noch neben dem Band",
                not a.kanten[i]:IsShown())
        end
        -- Zurück zur Linie, dann ganz aus.
        V.Setzen("gruppe", "akzentprobe", "randZier", "")
        b = Frisch(); a = b.sanaAkzent
        wahr("2 zurück zur Linie: das Bild steht noch", not a.bild:IsShown())
        wahr("2 zurück zur Linie: die Linie fehlt", a.kanten[1]:IsShown())
        V.Setzen("gruppe", "akzentprobe", "randAn", false)
        b = Frisch()
        wahr("2 der Akzentrand lässt sich nicht abschalten",
            not b.sanaAkzent:IsShown())
    end
end
V.Entfernen("gruppe", "akzentprobe")

-------------------------------------------------
-- 3. Die Fläche: nur das Bild
-------------------------------------------------
do
    local traeger = u.CreateFrame and u.CreateFrame("Frame") or nil
    if traeger then
        pruefe("3 die Linie kommt an der Fläche doppelt",
            I.Akzent(traeger, {randAn = true, randZier = ""}, true), false)
        pruefe("3 das Band kommt an der Fläche nicht",
            I.Akzent(traeger, {randAn = true, randZier = "Stahl"}, true), true)
        wahr("3 das Band ist nicht das Bild",
            traeger.sanaAkzent and traeger.sanaAkzent.bild:IsShown())
        pruefe("3 ohne randAn bleibt das Band stehen",
            I.Akzent(traeger, {randAn = false, randZier = "Stahl"}, true), false)
        wahr("3 der Rahmen ist danach nicht versteckt",
            not traeger.sanaAkzent:IsShown())
    else
        melde("3 kein Rahmen zum Prüfen zu bekommen")
    end
end

-------------------------------------------------
-- 4. Wer ruft
-------------------------------------------------
local function Lies(p) local f = io.open(WURZEL .. "/" .. p) local t = f:read("*a") f:close() return t end
for datei, zahl in pairs({["Module/Lebensbalken.lua"] = 1,
    ["Module/Ressourcenbalken.lua"] = 2, ["Module/Faehigkeitenbalken.lua"] = 1}) do
    local _, n = Lies(datei):gsub("I%.Akzent%(", "")
    pruefe("4 " .. datei .. " ruft I.Akzent nicht so oft wie gedacht", n, zahl)
end
do
    local q = Lies("Rahmen/Indikator.lua")
    local _, n = q:gsub("\n        Akzent%(teil%.region, eintrag%)", "")
    pruefe("4 die Vorschau ruft Akzent nicht für alle vier Leistenarten", n, 4)
    wahr("4 die Fläche ruft Akzent nicht mit nurBild",
        q:find("Akzent(region, eintrag, true)", 1, true) ~= nil)
end

print("---- akzent_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
