--[==[
Trockenlauf 0.72.0: der Haken "Einkuerzen" an einem Textindikator.

Gemeldet war: "die Namen von NPC sind teilweise sehr lang und werden
nicht abgeschnitten hier sollt der Indikator Namenstext verbessert das
eine Einkuerzung vorgenommen wird".

DIE SCHAERFSTE BEHAUPTUNG steht in Abschnitt 4: SetWordWrap(false)
bleibt gesetzt. Ein FontString mit Breite UND Umbruch kuerzt nicht --
er bricht in die zweite Zeile um, und dann ist der Name nicht
abgeschnitten, sondern zweizeilig. Blizzard setzt am eigenen
Einheitenrahmen dasselbe (CompactUnitFrame.xml:31 wordwrap="false").

DIE ZWEITSCHAERFSTE steht in Abschnitt 5: der Name wird NICHT
angefasst. Gekuerzt wird ueber die Breite, nicht ueber den String --
ein string.sub auf einem geheimen Namen waere genau der Griff, den
Kern/Werte ueberall verhindert.

Umgebungsvariablen: TOC, KARG, LAUT.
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
-- Die Pixelrundung macht aus 97 ein 97.0666...; verglichen wird auf
-- eine halbe Einheit genau, sonst prueft der Lauf P.Breite mit.
local function nahe(t, ist, soll)
    local z = tonumber(ist)
    if not z or z < soll - 0.5 or z > soll + 0.5 then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end

local DATEIEN = Stube.AusToc(WURZEL, TOC)
local welt = {
    print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER",
}
local S, u = Stube.Laden(WURZEL, DATEIEN, welt)
for _, f in ipairs(welt.rahmen or {}) do
    if f._ereignisse and f._ereignisse.PLAYER_LOGIN and f._skripte
        and f._skripte.OnEvent then
        pcall(f._skripte.OnEvent, f, "PLAYER_LOGIN")
    end
end

local I = S.rahmen.indikator
local V = S.kern.vorlage
wahr("0 Rahmen/Indikator nicht geladen", type(I) == "table")
if type(I) ~= "table" then
    print("---- einkuerzen_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

-- Ein Gruppenknopf ist 100 breit (Kern/Vorlage.MASSE). Die Zahl steht
-- hier EINZELN und wird nicht von dort gelesen: eine Pruefung, die
-- ihre Erwartung aus dem Prueflling liest, ist immer gruen.
local BREITE = 100
local bezug = u.CreateFrame("Frame")
bezug:SetSize(BREITE, 40)
local halter = u.CreateFrame("Frame", nil, bezug)

local function Stellen(e)
    local teil = I.Anlegen(halter, e)
    I.Stellen(teil, e, bezug)
    return teil
end

-------------------------------------------------
-- 1. OHNE HAKEN BLEIBT ALLES, WIE ES WAR
--
-- Die Feldvorgabe ist AUS, und das ist Absicht: ein Text, der bisher
-- ueber den Knopf hinausragen durfte, soll das nach einem Spielstart
-- nicht ploetzlich nicht mehr duerfen.
-------------------------------------------------
do
    local t = Stellen({art = "text", quelle = "name",
        anker = "TOPLEFT", x = 3, y = -2})
    pruefe("1 OHNE HAKEN WIRD BEMASSEN", t.region._breite, 0)

    local e = V.NeuerEintrag("probe")
    pruefe("1 DIE FELDVORGABE IST AN", e and e.einkuerzen, false)

    -- UND DER HAKEN MUSS AUCH ZU SETZEN SEIN. V.Setzen prueft gegen
    -- V.FELDER und weist alles ab, was dort nicht steht -- ein Feld,
    -- das nur in der Vorgabetabelle haengt, ist im Designer tot.
    --
    -- Die Luecke fiel in der Gegenprobe auf: "das Feld faellt aus
    -- V.FELDER" wurde allein von designer_dry gefangen, und dieser
    -- Lauf -- der des Hakens -- sah nichts.
    local art = (S.speicher and S.speicher.RAHMEN
        and S.speicher.RAHMEN[1]) or "gruppe"
    local eintrag = {kennung = "probeKuerzen", art = "text",
        quelle = "name", anker = "TOPLEFT", x = 0, y = 0}
    if type(V.Hinzufuegen) == "function" then
        V.Hinzufuegen(art, eintrag)
    end
    wahr("1 DER HAKEN LAESST SICH NICHT SETZEN"
        .. " -- dann steht einkuerzen nicht in V.FELDER",
        V.Setzen(art, "probeKuerzen", "einkuerzen", true) == true)
    local zurueck = V.Lesen and V.Lesen(art, "probeKuerzen", "einkuerzen")
    if zurueck ~= nil then
        pruefe("1 der gesetzte Haken kommt nicht zurueck", zurueck, true)
    end
end

-------------------------------------------------
-- 2. MIT HAKEN REICHT DER TEXT BIS ZUM KNOPFRAND
--
-- Je Ankerseite gerechnet. Haengt der Text links, frisst der Versatz
-- nach rechts vom Platz; haengt er rechts, frisst der negative
-- Versatz nach links; in der Mitte frisst er auf BEIDEN Seiten.
-------------------------------------------------
do
    local function Platz(anker, x)
        return Stellen({art = "text", quelle = "name", anker = anker,
            x = x, y = 0, einkuerzen = true}).region._breite
    end
    nahe("2 TOPLEFT x=3",    Platz("TOPLEFT", 3),    BREITE - 3)
    nahe("2 LEFT x=0",       Platz("LEFT", 0),       BREITE)
    nahe("2 TOPRIGHT x=-6",  Platz("TOPRIGHT", -6),  BREITE - 6)
    nahe("2 BOTTOMRIGHT x=-2", Platz("BOTTOMRIGHT", -2), BREITE - 2)
    -- IN DER MITTE AUF BEIDEN SEITEN: sonst stuende der Text mittig
    -- und waere trotzdem auf einer Seite zu lang.
    nahe("2 CENTER x=0",     Platz("CENTER", 0),     BREITE)
    nahe("2 CENTER x=10 ZIEHT NUR EINMAL AB",
        Platz("CENTER", 10), BREITE - 20)
    nahe("2 CENTER x=-10 ZIEHT NUR EINMAL AB",
        Platz("CENTER", -10), BREITE - 20)
end

-------------------------------------------------
-- 3. EINE EINGETRAGENE BREITE GEWINNT -- UND DER HAKEN GEHT ZURUECK
-------------------------------------------------
do
    local t = Stellen({art = "text", quelle = "name", anker = "TOPLEFT",
        x = 3, breite = 50, einkuerzen = true})
    nahe("3 DIE EIGENE BREITE WIRD UEBERGANGEN", t.region._breite, 50)

    -- EIN MINDESTMASS: ein FontString mit Breite 1 zeigt nicht einmal
    -- die drei Punkte.
    local w = Stellen({art = "text", quelle = "name", anker = "TOPLEFT",
        x = 300, einkuerzen = true}).region._breite
    wahr("3 KEIN MINDESTMASS -- der Text verschwindet ganz",
        tonumber(w) and tonumber(w) >= 8)

    -- UND DAS ZURUECKNEHMEN. Ein FontString behaelt seine Breite; ein
    -- Teil aus dem Vorrat braechte sonst die des vorigen Eintrags mit,
    -- und dann kuerzte ein Text, an dem der Haken gar nicht steht.
    local e = {art = "text", quelle = "name", anker = "TOPLEFT",
        x = 3, einkuerzen = true}
    local teil = I.Anlegen(halter, e)
    I.Stellen(teil, e, bezug)
    nahe("3 der Haken wirkt nicht", teil.region._breite, BREITE - 3)
    e.einkuerzen = false
    I.Stellen(teil, e, bezug)
    pruefe("3 DER HAKEN GEHT NICHT ZURUECK", teil.region._breite, 0)
end

-------------------------------------------------
-- 4. OHNE SetWordWrap(false) KUERZT NICHTS
--
-- Das ist die schaerfste Behauptung des Laufs. Ein FontString mit
-- Breite UND Umbruch bricht in die zweite Zeile um statt zu kuerzen --
-- dann ist der Name nicht abgeschnitten, sondern zweizeilig, und der
-- Knopf sieht schlimmer aus als vorher. Blizzard setzt am eigenen
-- Einheitenrahmen dasselbe (CompactUnitFrame.xml:31).
-------------------------------------------------
do
    local gesehen = nil
    local e = {art = "text", quelle = "name", anker = "TOPLEFT",
        x = 3, einkuerzen = true}
    local teil = I.Anlegen(halter, e)
    teil.region.SetWordWrap = function(_, an) gesehen = an end
    I.Stellen(teil, e, bezug)
    pruefe("4 DER TEXT DARF UMBRECHEN -- dann kuerzt er nicht,"
        .. " sondern wird zweizeilig", gesehen, false)
end

-------------------------------------------------
-- 5. DER NAME WIRD NICHT ANGEFASST
--
-- Gekuerzt wird ueber die BREITE, nicht ueber den String. Ein
-- string.sub auf einem geheimen Namen waere genau der Griff, den
-- Kern/Werte ueberall verhindert -- und er zerschnitte obendrein
-- UTF-8 mitten im Zeichen.
--
-- Am Quelltext und nicht am Verhalten: dass hier nichts geschnitten
-- WIRD, ist eine Aussage ueber den Code und nicht ueber einen Lauf.
-------------------------------------------------
do
    local h = io.open(WURZEL .. "/Rahmen/Indikator.lua", "r")
    wahr("5 Rahmen/Indikator.lua nicht lesbar", h ~= nil)
    if h then
        local text = h:read("*a")
        h:close()
        local von = text:find("local function TextPlatz", 1, true)
        wahr("5 TextPlatz ist nicht zu finden", von ~= nil)
        if von then
            local bis = text:find("\nend", von, true) or #text
            local block = text:sub(von, bis)
            wahr("5 TextPlatz SCHNEIDET AM STRING (string.sub)",
                block:find("sub", 1, true) == nil)
            wahr("5 TextPlatz MISST DEN TEXT (GetStringWidth)",
                block:find("GetStringWidth", 1, true) == nil)
            -- INSTRUMENTBELEG: der Block ist wirklich die Funktion
            -- und nicht ein leerer Schnitt. Ohne ihn waeren die zwei
            -- Behauptungen darueber auch an einem leeren String wahr.
            wahr("5 der Schnitt traf nicht die Funktion",
                block:find("GetWidth", 1, true) ~= nil)
        end
    end
end

-------------------------------------------------
-- 6. DER KATALOGEINTRAG "NAMENSTEXT" BRINGT DEN HAKEN MIT
--
-- Die FELDvorgabe bleibt aus (Abschnitt 1); hier steht sie an, weil
-- ein Name der Fall IST, fuer den der Haken gebaut wurde.
-------------------------------------------------
do
    local h = io.open(WURZEL .. "/Oberflaeche/Designer.lua", "r")
    wahr("6 Oberflaeche/Designer.lua nicht lesbar", h ~= nil)
    if h then
        local text = h:read("*a")
        h:close()
        local von = text:find('kennung = "name"', 1, true)
        wahr("6 der Eintrag Namenstext ist nicht zu finden", von ~= nil)
        if von then
            local bis = text:find("}},", von, true) or #text
            local block = text:sub(von, bis)
            wahr("6 DER NAMENSTEXT KUERZT AB WERK NICHT EIN",
                block:find("einkuerzen = true", 1, true) ~= nil)
            wahr("6 der Schnitt traf nicht den Eintrag",
                block:find('art = "text"', 1, true) ~= nil)
        end
    end
end

if fehler == 0 then print("---- einkuerzen_dry: alles gut")
else print("---- einkuerzen_dry: " .. fehler .. " Fehler") end
os.exit(fehler > 0 and 1 or 0)
