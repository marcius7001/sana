--[[
Trockenlauf 0.76.0: Sanas eigene Balkentexturen (Media/Balken).

  1. Die Liste und die Dateien decken sich -- in BEIDEN Richtungen.
     Für einen Dateipfad gibt es im Spiel keine Existenzprüfung: eine
     fehlende Datei ist eine leere Fläche und kein Fehler. Dieser Lauf
     ist der einzige Schutz.
  2. Jede Datei hat das Format, das der Client ohne Umweg liest, und
     hält, was ihre Gruppe verspricht: die neun glatten ändern sich
     NUR von oben nach unten, die drei kachelnden schließen nahtlos.
  3. Die Auswahl im Fenster trägt alle zwölf.
  4. A.BalkenKachelt, A.KachelStellen, A.BalkenStellen.
  5. Das Muster neben dem Namen in der Texturauswahl (0.77.0).

Die Balkenmodule selbst (Ressourcen, Punkte, Fähigkeiten, Heilvorschau)
prüfen in IHREN Läufen, dass die Textur aus dem Eintrag ankommt.

Umgebungsvariablen: TOC, KARG.
]]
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

local DATEIEN = Stube.AusToc(WURZEL, TOC)
local welt = {print = function() end, gruppe = 5, leben = 70,
    lebenMax = 100, name = "Nolaf", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG}
local S, u = Stube.Laden(WURZEL, DATEIEN, welt)
local A = S.kern.aussehen
local F = S.oberflaeche and S.oberflaeche.fenster

-- Die zwölf, EINZELN hingeschrieben und nicht aus dem Modul gelesen:
-- Dateiname, Name in der Auswahl, Periode des Musters (0 = glatt).
local SOLL = {
    {"Sanft.tga", "Sanft", 0}, {"Matt.tga", "Matt", 0},
    {"Glas.tga", "Glas", 0}, {"Woelbung.tga", "Wölbung", 0},
    {"Kante.tga", "Kante", 0}, {"Tal.tga", "Tal", 0},
    {"Glut.tga", "Glut", 0}, {"Stahl.tga", "Stahl", 0},
    {"Band.tga", "Band", 0}, {"Streifen.tga", "Streifen", 32},
    {"Rippen.tga", "Rippen", 8}, {"Korn.tga", "Korn", 64},
    -- Die sechs gerenderten (0.109.0).
    {"Rohr.tga", "Rohr", 0}, {"Rillen.tga", "Rillen", 0},
    {"Segmente.tga", "Segmente", 32}, {"Schuppen.tga", "Schuppen", 16},
    {"Diamant.tga", "Diamant", 8}, {"Sand.tga", "Sand", 256},
    -- Holz (0.124.0).
    {"Holz.tga", "Holz", 256},
}
local BREITE, HOEHE = 256, 32
local ORDNER = WURZEL .. "/Media/Balken/"
local VORSATZ = "Interface\\AddOns\\" .. tostring(S.ORDNER)
    .. "\\Media\\Balken\\"

-------------------------------------------------
-- 1. Liste und Dateien
-------------------------------------------------
local eigene = A.BALKEN_EIGENE
wahr("1 A.BALKEN_EIGENE fehlt", type(eigene) == "table")
eigene = type(eigene) == "table" and eigene or {}
pruefe("1 Zahl der eigenen Texturen", #eigene, #SOLL)

local nachDatei = {}
for i, soll in ipairs(SOLL) do
    local e = eigene[i] or {}
    pruefe("1 Platz " .. i .. ": Datei", e.datei, soll[1])
    pruefe("1 Platz " .. i .. ": Name", e.text, soll[2])
    pruefe("1 Platz " .. i .. ": Pfad", e.wert, VORSATZ .. soll[1])
    pruefe("1 " .. soll[1] .. ": kachelt", e.kachelt, soll[3] > 0)
    nachDatei[soll[1]] = true
end

-- GEGENRICHTUNG: keine Datei im Ordner, die niemand anbietet. Eine
-- dreizehnte Textur, die nur auf der Platte liegt, wäre totes Gewicht
-- im Paket -- und eine umbenannte fiele sonst nur halb auf.
do
    local p = io.popen('ls "' .. ORDNER .. '" 2>/dev/null')
    local n = 0
    if p then
        for name in p:lines() do
            if name:match("%.tga$") then
                n = n + 1
                wahr("1 " .. name .. " liegt im Ordner, steht aber in"
                    .. " keiner Liste", nachDatei[name])
            end
        end
        p:close()
    end
    pruefe("1 Zahl der TGA im Ordner", n, #SOLL)
end

-------------------------------------------------
-- 2. Das Format und die Form
-------------------------------------------------
local function Lies(name)
    local f = io.open(ORDNER .. name, "rb")
    if not f then return nil end
    local d = f:read("*a")
    f:close()
    return d
end
local function Wort(d, i) return d:byte(i) + d:byte(i + 1) * 256 end

for _, soll in ipairs(SOLL) do
    local name, periode = soll[1], soll[3]
    local d = Lies(name)
    wahr("2 " .. name .. " fehlt", d ~= nil)
    if d then
        pruefe("2 " .. name .. ": Bildtyp", d:byte(3), 2)
        pruefe("2 " .. name .. ": Breite", Wort(d, 13), BREITE)
        pruefe("2 " .. name .. ": Höhe", Wort(d, 15), HOEHE)
        pruefe("2 " .. name .. ": Bit je Texel", d:byte(17), 32)
        pruefe("2 " .. name .. ": Beschreibung", d:byte(18), 8)
        pruefe("2 " .. name .. ": Länge", #d, 18 + BREITE * HOEHE * 4)
        if #d == 18 + BREITE * HOEHE * 4 then
            local function Grau(x, y) return d:byte(19 + (y * BREITE + x) * 4) end
            local function Alpha(x, y) return d:byte(22 + (y * BREITE + x) * 4) end
            local hell, glatt, naht, deckend, grau = 0, true, true, true, true
            for y = 0, HOEHE - 1 do
                for x = 0, BREITE - 1 do
                    local g = Grau(x, y)
                    if g > hell then hell = g end
                    if Alpha(x, y) ~= 255 then deckend = false end
                    local o = 19 + (y * BREITE + x) * 4
                    if d:byte(o + 1) ~= g or d:byte(o + 2) ~= g then grau = false end
                    if g ~= Grau(0, y) then glatt = false end
                    if periode > 0 and g ~= Grau(x % periode, y) then
                        naht = false
                    end
                end
            end
            wahr("2 " .. name .. " ist nicht überall deckend", deckend)
            wahr("2 " .. name .. " ist nicht graustufig", grau)
            -- NICHT DUNKLER ALS "GLATT": der hellste Wert liegt nahe
            -- bei Weiss, sonst wäre der ganze Balken abgedunkelt.
            wahr("2 " .. name .. " ist insgesamt zu dunkel -> " .. hell,
                hell >= 240)
            if periode == 0 then
                wahr("2 " .. name .. " ändert sich in der Breite -- sie"
                    .. " würde beim Strecken verzerrt", glatt)
            else
                wahr("2 " .. name .. " hat gar kein Muster in der Breite",
                    not glatt)
                wahr("2 " .. name .. " schließt nicht nahtlos (Periode "
                    .. periode .. ")", naht)
            end
        end
    end
end

-------------------------------------------------
-- 3. Die Auswahl trägt alle zwölf
-------------------------------------------------
wahr("3 Oberflaeche/Fenster fehlt", type(F) == "table")
if type(F) == "table" then
    local inKandidaten, inAuswahl = {}, {}
    for _, k in ipairs(F.KANDIDATEN or {}) do inKandidaten[k.wert] = k.text end
    for _, k in ipairs(F.Texturen()) do inAuswahl[k.wert] = k.text end
    for _, soll in ipairs(SOLL) do
        local pfad = VORSATZ .. soll[1]
        pruefe("3 " .. soll[2] .. " fehlt bei den Kandidaten",
            inKandidaten[pfad], soll[2])
        pruefe("3 " .. soll[2] .. " fehlt in der geprüften Auswahl",
            inAuswahl[pfad], soll[2])
    end
    -- "Glatt" BLEIBT VORN: die Vorgabe ist der erste Eintrag.
    pruefe("3 der erste Kandidat ist nicht mehr Glatt",
        (F.KANDIDATEN[1] or {}).text, "Glatt")
end

-------------------------------------------------
-- 4. Kacheln und Stellen
-------------------------------------------------
local GLATT, KACHEL = VORSATZ .. "Sanft.tga", VORSATZ .. "Streifen.tga"
pruefe("4 Sanft kachelt", A.BalkenKachelt(GLATT), false)
pruefe("4 Streifen kachelt nicht", A.BalkenKachelt(KACHEL), true)
pruefe("4 die glatte Vorgabe kachelt", A.BalkenKachelt(A.BALKEN_VORGABE), false)
pruefe("4 ein fremder Pfad kachelt",
    A.BalkenKachelt("Interface\\Fremd\\Irgendwas"), false)

do
    local b = u.CreateFrame("StatusBar")
    local tex = A.BalkenStellen(b, KACHEL)
    wahr("4 BalkenStellen gibt die Fülltextur nicht zurück",
        tex == b:GetStatusBarTexture())
    pruefe("4 die Textur kam nicht am Balken an", b._balkenPfad, KACHEL)
    pruefe("4 die kachelnde Textur ist nicht gekachelt",
        tex and tex._horizTile, true)
    -- DER WIEDERHOLUNGSMODUS: ohne ihn zieht der Client die Randspalte
    -- in die Breite, statt das Muster zu wiederholen.
    pruefe("4 kein Wiederholungsmodus (waagerecht)",
        tex and tex._wrapH, "REPEAT")
    pruefe("4 der Wiederholungsmodus gilt einer anderen Datei",
        tex and tex._textur, KACHEL)

    -- ZURUECK AUF GLATT: die Kachelung muss wieder weg.
    A.BalkenStellen(b, GLATT)
    pruefe("4 der Wechsel kam nicht an", b._balkenPfad, GLATT)
    pruefe("4 die Kachelung bleibt nach dem Wechsel stehen",
        tex and tex._horizTile, false)

    -- EINE GLATTE BEKOMMT KEINEN WIEDERHOLUNGSMODUS -- SetTexture auf
    -- der Fülltextur ist ein Eingriff, den nur die drei brauchen.
    local b2 = u.CreateFrame("StatusBar")
    local t2 = A.BalkenStellen(b2, GLATT)
    pruefe("4 eine glatte Textur wird über SetTexture gesetzt",
        t2 and t2._textur, nil)

    -- OHNE PFAD GESCHIEHT NICHTS, und es wirft nicht.
    local b3 = u.CreateFrame("StatusBar")
    pruefe("4 ein leerer Pfad gibt etwas zurück", A.BalkenStellen(b3, ""), nil)
    pruefe("4 ein leerer Pfad setzt etwas", b3._balkenPfad, nil)
    pruefe("4 kein Balken wirft", (pcall(A.BalkenStellen, nil, GLATT)), true)

    -- KachelStellen an einer gewöhnlichen Textur (die Verlustspur).
    local t4 = u.CreateFrame("Frame"):CreateTexture()
    pruefe("4 KachelStellen meldet die Kachelung nicht",
        A.KachelStellen(t4, KACHEL), true)
    pruefe("4 KachelStellen kachelt nicht", t4._horizTile, true)
    pruefe("4 KachelStellen meldet glatt als kachelnd",
        A.KachelStellen(t4, GLATT), false)
    pruefe("4 KachelStellen nimmt die Kachelung nicht zurück",
        t4._horizTile, false)
end

-------------------------------------------------
-- 5. Das Muster neben dem Namen (0.77.0)
-------------------------------------------------
-- Verlangt: "bei der Texturauswahl noch ein sample neben den Text".
-- Jeder Eintrag der Texturauswahl zeigt rechts in seiner Zeile einen
-- Streifen SEINER Textur.
--
-- GEMESSEN AM MENUE, nicht an der Liste: dass F.Texturen() ein Feld
-- "muster" traegt, sagt nichts darueber, ob es im Menue ankommt.
local function Musterlauf(marke, weltZusatz)
    local w5 = {print = function() end, gruppe = 5, leben = 70,
        lebenMax = 100, name = "Nolaf", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG}
    for k, v in pairs(weltZusatz or {}) do w5[k] = v end
    local S5 = Stube.Laden(WURZEL, DATEIEN, w5)
    local F5, A5 = S5.oberflaeche.fenster, S5.kern.aussehen
    local e = F5.roh.Ohne("Frame", nil)
    e._sanaBreite, e._sanaY = F5.INHALT_BREITE, -10
    local wert = F5.Texturen()[1].wert
    local h = F5.Textur(e, "Textur", function() return wert end,
        function(x) wert = x end)
    local liste = h.wahl
    wahr(marke .. " keine Auswahl", type(liste) == "table")
    if type(liste) ~= "table" or type(liste.sanaMenue) ~= "function" then
        return nil, F5, A5, liste, function() return wert end
    end
    return liste:Aufbau(), F5, A5, liste, function() return wert end
end

do
    local aufbau, F5, A5, liste, Wert = Musterlauf("5")
    if aufbau then
        local soll = {}
        for _, k in ipairs(F5.Texturen()) do soll[k.wert] = k end
        local eintraege = 0
        for _, el in ipairs(aufbau) do
            if el.art == "eintrag" and soll[el.wert] then
                eintraege = eintraege + 1
                local k = soll[el.wert]
                local name = "5 " .. tostring(k.text)
                -- GENAU EINES je Zeile.
                pruefe(name .. ": nicht genau ein Muster", #el.angehaengt, 1)
                local tx = el.angehaengt[1]
                if tx then
                    -- DIE EIGENE TEXTUR, nicht irgendeine: Atlas als
                    -- Atlas, Datei als Datei.
                    if k.art == "atlas" then
                        pruefe(name .. ": falscher Atlas", tx._atlas, k.wert)
                        pruefe(name .. ": Atlas als Datei gesetzt", tx._textur, nil)
                    else
                        pruefe(name .. ": falsche Datei", tx._textur, k.wert)
                        pruefe(name .. ": Datei als Atlas gesetzt", tx._atlas, nil)
                    end
                    pruefe(name .. ": Breite", tx._breite, F5.MUSTER_BREITE)
                    pruefe(name .. ": Höhe", tx._hoehe, F5.MUSTER_HOEHE)
                    -- DER VORRAT GEHOERT ALLEN MENUES: keine Faerbung
                    -- und kein Kacheln an der geliehenen Textur.
                    pruefe(name .. ": geliehene Textur gefärbt", tx._vertex, nil)
                    pruefe(name .. ": geliehene Textur gekachelt",
                        tx._horizTile or false, false)
                    -- Eine kachelnde eigene Datei zeigt ihren
                    -- Ausschnitt in Originalbreite, jede andere ganz.
                    if A5.EigenKachelt(k.wert) then
                        wahr(name .. ": kein Ausschnitt", tx._coord ~= nil)
                        if tx._coord then
                            pruefe(name .. ": Ausschnitt links", tx._coord[1], 0)
                            pruefe(name .. ": Ausschnitt rechts", tx._coord[2],
                                F5.MUSTER_BREITE / BREITE)
                        end
                    else
                        pruefe(name .. ": Ausschnitt an einer glatten",
                            tx._coord, nil)
                    end
                end
                -- DIE ZEILE MELDET IHRE BREITE: Text UND Muster haben
                -- nebeneinander Platz. Ohne Rueckgabe bemisst das
                -- Menue nur den Text, und das Muster laege darauf.
                wahr(name .. ": Zeile meldet keine Breite",
                    type(el.breite) == "number")
                if type(el.breite) == "number" then
                    wahr(name .. ": Zeile zu schmal für Text und Muster",
                        el.breite >= el.textbreite + F5.MUSTER_BREITE)
                end
                pruefe(name .. ": Zeilenhöhe", el.hoehe, 20)
            end
        end
        pruefe("5 nicht jede Textur steht im Menü", eintraege, #F5.Texturen())
        -- Mindestens eine kachelnde und eine glatte waren dabei --
        -- sonst haette der Ausschnitt-Zweig oben nichts gemessen.
        wahr("5 A.EIGEN_BREITE weicht von den Dateien ab", A5.EIGEN_BREITE == BREITE)
        pruefe("5 Streifen gilt nicht als eigene kachelnde",
            A5.EigenKachelt(VORSATZ .. "Streifen.tga"), true)
        pruefe("5 Sanft gilt als kachelnd",
            A5.EigenKachelt(VORSATZ .. "Sanft.tga"), false)
        -- UND DIE AUSWAHL WAEHLT WEITER.
        local ziel = VORSATZ .. "Glas.tga"
        pruefe("5 der Eintrag nimmt den Klick nicht an", liste:Klicken(ziel), true)
        pruefe("5 der Klick hat nicht geschrieben", Wert(), ziel)
    end
end

-- EINE ANDERE AUSWAHL BEKOMMT KEIN MUSTER: nur wer "muster" traegt.
if type(F) == "table" then
    local e = F.roh.Ohne("Frame", nil)
    e._sanaBreite, e._sanaY = F.INHALT_BREITE, -10
    local hl = F.Liste(e, "Was", function()
        return {{wert = "a", text = "Alpha"}, {wert = "b", text = "Beta"}}
    end, function() return "a" end, function() end)
    if type(hl.liste.sanaMenue) == "function" then
        for _, el in ipairs(hl.liste:Aufbau()) do
            if el.art == "eintrag" then
                pruefe("5 gewöhnlicher Eintrag " .. el.wert .. " hat ein Muster",
                    #el.angehaengt, 0)
            end
        end
    end
end

-- EIN CLIENT OHNE AddInitializer ODER OHNE AttachTexture: kein Muster,
-- aber dieselbe Auswahl -- alle Eintraege da, der Klick schreibt.
for _, fehlt in ipairs({"AddInitializer", "AttachTexture"}) do
    local marke = "5 ohne " .. fehlt
    local aufbau, F5, _, liste, Wert = Musterlauf(marke,
        {ohneMethode = {[fehlt] = true}})
    if aufbau then
        local n, muster = 0, 0
        for _, el in ipairs(aufbau) do
            if el.art == "eintrag" then
                n = n + 1
                muster = muster + #el.angehaengt
            end
        end
        wahr(marke .. ": Einträge fehlen", n >= #F5.Texturen())
        pruefe(marke .. ": trotzdem ein Muster", muster, 0)
        local ziel = VORSATZ .. "Glas.tga"
        pruefe(marke .. ": der Klick wird nicht angenommen",
            liste:Klicken(ziel), true)
        pruefe(marke .. ": der Klick hat nicht geschrieben", Wert(), ziel)
    end
end

print(fehler == 0 and "---- balken_dry: alles gut"
    or ("---- balken_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
