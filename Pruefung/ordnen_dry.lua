--[[
ordnen_dry: "Bündig ausrichten" im Designer (0.101.0).

  1. Die Rechnung an einer Achse: Rand geht vor, die größte Fläche
     bleibt stehen, ein dünner Balken fällt nicht zusammen, was weiter
     weg ist als die Fangweite, bleibt -- und alles sind ganze Zahlen.
  2. Das Beispiel des Nutzers in klein: Portrait, Lebensbalken,
     Ressourcenbalken, Kopfleiste -- danach lückenlos und im Rahmen.
  3. Geschrieben wird in die Vorlage; der Anker bleibt; ein zweiter
     Druck ändert nichts mehr.
  4. Zurücknehmen stellt genau den alten Stand her, einmal.
  5. Wer mitmacht: Flächen ja, Texte, Auren und kleine Symbole nicht.
  6. Eine geerbte (gesperrte) Vorlage bleibt unberührt.
  7. Die Fangweite: gespeichert, geklemmt, und sie wirkt.
  8. Die drei Bedienelemente stehen auf der Seite; die Datei lädt.

WAS DIE ATTRAPPE NICHT KANN: zeigen, ob es im Spiel bündig AUSSIEHT.
Geprüft sind die Zahlen, die in der Vorlage landen.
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
    type(D) == "table" and type(D.Ord) == "table")
if not (type(D) == "table" and type(D.Ord) == "table") then
    print("---- ordnen_dry: " .. fehler .. " Fehler")
    os.exit(1)
end


pruefe("0 F.Oeffnen meldet keinen Erfolg", F.Oeffnen("designer"), true)
wahr("0 Vorschau nicht gebaut", D.vorschau ~= nil)

local ART = D.Vorlagenart()
local O = D.Ord

-------------------------------------------------
-- 1. Eine Achse
-------------------------------------------------
do
    -- Unitframe 96 hoch: Ressource 1,5..19,5 / Leben 21..78 / Kopf 79,4..94,6.
    local n = O.Achse({
        {lo = 1.5, hi = 19.5, flaeche = 202 * 18},
        {lo = 21, hi = 78, flaeche = 202 * 57},
        {lo = 79.4, hi = 94.6, flaeche = 203 * 15.2},
    }, 96, 6)
    pruefe("1 der untere Rand zieht nicht an", n[1].lo, 0)
    pruefe("1 die Lücke unter dem Lebensbalken bleibt", n[1].hi, 21)
    pruefe("1 DER GRÖSSTE BLEIBT NICHT STEHEN (unten)", n[2].lo, 21)
    pruefe("1 der Größte bleibt nicht stehen (oben)", n[2].hi, 78)
    pruefe("1 die Lücke über dem Lebensbalken bleibt", n[3].lo, 78)
    pruefe("1 der obere Rand zieht nicht an", n[3].hi, 96)
    -- Ein dünner Balken: beide Kanten liegen in der Fangweite
    -- beieinander und dürfen NICHT in einen Haufen.
    n = O.Achse({{lo = 16, hi = 80, flaeche = 9000}, {lo = 11, hi = 15, flaeche = 400}}, 96, 6)
    pruefe("1 der dünne Balken rückt nicht heran", n[2].hi, 16)
    wahr("1 DER DÜNNE BALKEN FÄLLT ZUSAMMEN: " .. tostring(n[2].hi - n[2].lo),
        n[2].hi - n[2].lo >= 1)
    -- Weiter weg als die Fangweite: bleibt, aber ganzzahlig.
    n = O.Achse({{lo = 30.4, hi = 50.4, flaeche = 100}}, 96, 6)
    pruefe("1 fern vom Rand und doch gezogen", n[1].lo, 30)
    pruefe("1 fern vom Rand und doch gezogen (oben)", n[1].hi, 50)
    -- Knapp außerhalb des Unitframes: zurück auf den Rand.
    n = O.Achse({{lo = -3, hi = 99, flaeche = 100}}, 96, 6)
    pruefe("1 unter dem Rand nicht auf 0", n[1].lo, 0)
    pruefe("1 über dem Rand nicht auf 96", n[1].hi, 96)
    -- Der Rand geht vor der größten Fläche.
    n = O.Achse({{lo = 2, hi = 60, flaeche = 99999}, {lo = 1, hi = 20, flaeche = 5}}, 96, 6)
    pruefe("1 DIE GROSSE FLÄCHE SCHLÄGT DEN RAND", n[2].lo, 0)
    pruefe("1 die große Fläche geht nicht mit auf den Rand", n[1].lo, 0)
end

-------------------------------------------------
-- 2. und 3. Das Beispiel, in der Vorlage
-------------------------------------------------
local function Legen(e) V.Hinzufuegen(ART, e) end
Legen({kennung = "portrait", art = "symbol", quelle = "portrait",
       anker = "BOTTOMLEFT", x = 1, y = -1, breite = 44, hoehe = 48, an = true})
Legen({kennung = "lebensbalken", art = "lebensbalken", quelle = "lebensbalken",
       anker = "BOTTOMLEFT", x = 47, y = 13, breite = 92, hoehe = 20, an = true})
Legen({kennung = "kopf", art = "kasten", quelle = "fest",
       anker = "TOPLEFT", x = 46, y = -1, breite = 93, hoehe = 11, an = true})
Legen({kennung = "ressourcen", art = "ressourcen", quelle = "ressourcen",
       anker = "BOTTOMRIGHT", x = -1, y = 1, breite = 92, hoehe = 10, an = true})
D.Auffrischen()
local B = math.floor(D.vorschau:GetWidth() + 0.5)
local H = math.floor(D.vorschau:GetHeight() + 0.5)
pruefe("2 INSTRUMENT: die Vorschau ist nicht 140 breit", B, 140)
pruefe("2 INSTRUMENT: die Vorschau ist nicht 46 hoch", H, 46)

local FELDER = {"anker", "x", "y", "breite", "hoehe"}
local KENNUNGEN = {"portrait", "lebensbalken", "kopf", "ressourcen", "name", "leben"}
local function Stand()
    local t = {}
    for _, k in ipairs(KENNUNGEN) do
        local e = V.Finden(ART, k)
        for _, f in ipairs(FELDER) do t[#t + 1] = k .. "." .. f .. "=" .. tostring(e and e[f]) end
    end
    return table.concat(t, " ")
end
local vorher = Stand()

pruefe("2 nicht vier Flächen geändert", O.Ausrichten(), 4)
local function Soll(k, anker, x, y, b, h)
    local e = V.Finden(ART, k)
    pruefe("3 " .. k .. ": der Anker bleibt nicht", e.anker, anker)
    pruefe("3 " .. k .. ": x", e.x, x)
    pruefe("3 " .. k .. ": y", e.y, y)
    pruefe("3 " .. k .. ": Breite", e.breite, b)
    pruefe("3 " .. k .. ": Höhe", e.hoehe, h)
end
Soll("portrait", "BOTTOMLEFT", 0, 0, 45, 46)
Soll("lebensbalken", "BOTTOMLEFT", 45, 13, 95, 20)
Soll("kopf", "TOPLEFT", 45, 0, 95, 13)
Soll("ressourcen", "BOTTOMRIGHT", 0, 0, 95, 13)

-- LÜCKENLOS UND IM RAHMEN, an den Flächen selbst nachgerechnet.
do
    local liste = O.Sammeln()
    local summe = 0
    for _, r in ipairs(liste) do
        summe = summe + r.b * r.h
        wahr("2 " .. r.eintrag.kennung .. " ragt aus dem Unitframe",
            r.l >= 0 and r.u >= 0 and r.l + r.b <= B and r.u + r.h <= H)
    end
    pruefe("2 DIE FLÄCHEN FÜLLEN DAS UNITFRAME NICHT GENAU", summe, B * H)
end
-- Ein zweiter Druck findet nichts mehr.
local danach = Stand()
pruefe("3 EIN ZWEITER DRUCK ÄNDERT NOCH ETWAS", O.Ausrichten(), 0)
pruefe("3 der Stand hat sich beim zweiten Druck bewegt", Stand(), danach)

-------------------------------------------------
-- 5. Wer mitmacht
-------------------------------------------------
do
    local e = V.Finden(ART, "name")
    wahr("5 INSTRUMENT: kein Namenstext in der Vorlage", e ~= nil)
    pruefe("5 ein Text macht mit", O.Nimmt(e), false)
    pruefe("5 Auren machen mit", O.Nimmt({art = "auren", quelle = "aurenBuffs"}), false)
    pruefe("5 ein Rollensymbol macht mit", O.Nimmt({art = "symbol", quelle = "rolle"}), false)
    pruefe("5 das Portrait macht nicht mit", O.Nimmt({art = "symbol", quelle = "portrait"}), true)
    pruefe("5 das Klassenportrait macht nicht mit",
        O.Nimmt({art = "symbol", quelle = "portraitKlasse"}), true)
    pruefe("5 ein Kasten macht nicht mit", O.Nimmt({art = "kasten"}), true)
    pruefe("5 der Zauberbalken macht nicht mit", O.Nimmt({art = "faehigkeiten"}), true)
end

-------------------------------------------------
-- 4. Zurücknehmen
-------------------------------------------------
do
    -- Der zweite Druck oben hat nichts geändert und darf den Schritt
    -- NICHT überschrieben haben.
    pruefe("4 nach dem leeren Druck ist nichts zurückzunehmen", O.Kann(), true)
    wahr("4 nichts zurückgenommen", O.Zurueck() > 0)
    pruefe("4 ZURÜCKNEHMEN STELLT DEN ALTEN STAND NICHT HER", Stand(), vorher)
    pruefe("4 ein zweites Zurücknehmen tut etwas", O.Zurueck(), 0)
    pruefe("4 danach noch etwas zurückzunehmen", O.Kann(), false)
end

-------------------------------------------------
-- 6. Gesperrt
-------------------------------------------------
do
    local echt = V.Gesperrt
    V.Gesperrt = function() return true end
    pruefe("6 EINE GESPERRTE VORLAGE WIRD GEÄNDERT", O.Ausrichten(), 0)
    pruefe("6 der Stand einer gesperrten Vorlage bewegt sich", Stand(), vorher)
    V.Gesperrt = echt
end

-------------------------------------------------
-- 7. Die Fangweite
-------------------------------------------------
do
    pruefe("7 die Vorgabe ist nicht 6", O.FangLesen(), 6)
    O.FangSetzen(99)
    pruefe("7 nach oben nicht geklemmt", O.FangLesen(), O.FANG_MAX)
    O.FangSetzen(0)
    pruefe("7 nach unten nicht geklemmt", O.FangLesen(), 1)
    pruefe("7 nicht gespeichert", Sp.Teil("designer")["fang"], 1)
    -- Mit Fangweite 1 bleibt die Lücke von zwei Einheiten zwischen
    -- Ressource (oben 11) und Leben (unten 13) stehen.
    O.Ausrichten()
    local r, l = V.Finden(ART, "ressourcen"), V.Finden(ART, "lebensbalken")
    pruefe("7 DIE FANGWEITE WIRKT NICHT: die Lücke ist zu", l.y - (r.y + r.hoehe), 2)
    O.Zurueck()
    O.FangSetzen(6)
end

-------------------------------------------------
-- 8. Seite und Datei
-------------------------------------------------
wahr("8 kein Regler für die Fangweite", D.fangHalter ~= nil)
wahr("8 kein Knopf zum Ausrichten", D.ordnenHalter ~= nil)
wahr("8 kein Knopf zum Zurücknehmen", D.zurueckHalter ~= nil)
do
    local q = io.open(WURZEL .. "/Oberflaeche/Designer.lua", "rb")
    local text = q:read("*a") q:close()
    local fn, err = loadstring(text, "Designer.lua")
    wahr("8 DESIGNER.LUA LÄDT NICHT: " .. tostring(err), fn ~= nil)
end

print("---- ordnen_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
