--[==[
Trockenlauf 0.168.3: Einstellungen, die nichts taten (Revision, Block 5).

  1. Das Feld "Text" steht nur bei den Quellen, die es lesen.
  2. "Texturpfad" steht nicht bei Symbolen, die immer das Bild des
     Clients setzen -- und die Liste stimmt mit den Füllern überein.
  3. "Senkrecht stapeln" steht bei Auren nur in der Lasche "Anzeige".
  4. Manaampel: Gelb wird sichtbar unter Grün gezogen.
  5. Die Reihe "Randfarbe" ist weg, ihr Hilfetext auch.
  6. Reglergrenzen: je Reihe bis 40, Versatz bis zur Grenze des Moduls.
  7. Das Rollensymbol färbt auch im Spiel.
  8. Der Hilfetext der Heilvorschau nennt die Farbe, die gilt.
]==]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local fehler = 0
local function pruefe(t, ist, soll)
    if ist ~= soll then
        print("FEHLER: " .. t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
        fehler = fehler + 1
    end
end
local function wahr(t, ist) pruefe(t, ist and true or false, true) end
local function Lies(pfad)
    local f = assert(io.open(WURZEL .. "/" .. pfad, "rb"))
    local s = f:read("*a"):gsub("\r\n", "\n")
    f:close()
    return s
end

local welt = {
    print = function() end, gruppe = 5, leben = 70, lebenMax = 100, kraft = 40,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
local function Feuern(e, ...)
    local liste = {}
    for i, f in ipairs(welt.rahmen or {}) do liste[i] = f end
    for _, f in ipairs(liste) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            local ok, wie = pcall(f._skripte.OnEvent, f, e, ...)
            if not ok then
                print("FEHLER: " .. e .. " wirft: " .. tostring(wie))
                fehler = fehler + 1
            end
        end
    end
end
Feuern("ADDON_LOADED", "Sana")
Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")
Feuern("GROUP_ROSTER_UPDATE")
S.kern.kampf.Nachholen()

local V, I = S.kern.vorlage, S.rahmen.indikator
local D, F = S.oberflaeche.designer, S.oberflaeche.fenster
pruefe("0 Designer öffnen", F.Oeffnen("designer"), true)
local art = D.Vorlagenart()

local nr = 0
local function Neu(felder)
    nr = nr + 1
    local e = {kennung = "probe" .. nr, anker = "CENTER", x = 0, y = 0,
        breite = 20, hoehe = 20, an = true, wert = ""}
    for k, v in pairs(felder) do e[k] = v end
    local neu = V.Hinzufuegen(art, e)
    wahr("0 Eintrag " .. tostring(felder.art) .. "/" .. tostring(felder.quelle), neu ~= nil)
    if not neu then return nil end
    D.Auffrischen()
    D.Waehlen(neu.kennung)
    return neu.kennung
end
local function Zeigt(reihe, seite)
    local r = D.ReiheMit(reihe)
    if not r then return nil end
    local teil = r[seite or "links"]
    return teil and teil:IsShown() and true or false
end

-------------------------------------------------
-- 1. Das Feld "Text"
-------------------------------------------------
for quelle, soll in pairs({fest = true, klasse = true, name = false,
    leben = false, kraft = false, status = false}) do
    Neu({art = "text", quelle = quelle})
    pruefe("1 Text bei text/" .. quelle, Zeigt("text"), soll)
    -- Die Ausrichtung daneben gilt für jeden Text.
    pruefe("1 Ausrichtung bei text/" .. quelle, Zeigt("text", "rechts"), true)
end
-- ... und Rahmen/Indikator liest "wert" wirklich nur dort.
do
    local q = Lies("Rahmen/Indikator.lua")
    wahr("1 Indikator liest den festen Text anders",
        q:find('if quelle == "fest" or quelle == "klasse" then\n        fest = FesterText(eintrag)', 1, true))
end

-------------------------------------------------
-- 2. Der Texturpfad
-------------------------------------------------
for quelle, soll in pairs({fest = true, anfuehrer = true, kampf = true,
    marker = true, phase = true, status = false, rolle = false,
    bereit = false, pvp = false}) do
    Neu({art = "symbol", quelle = quelle})
    pruefe("2 Texturpfad bei symbol/" .. quelle, Zeigt("textur"), soll)
end
-- An einer Leiste bleibt er.
Neu({art = "lebensbalken", quelle = "lebensbalken", breite = 0, hoehe = 10})
pruefe("2 Texturpfad am Lebensbalken", Zeigt("textur"), true)
-- Die Liste gegen die Füller: wer in D.OHNE_PFAD steht, liest "wert"
-- nicht -- und wer nicht drinsteht, liest ihn.
do
    local q = Lies("Module/Zustand.lua")
    local function Rumpf(name)
        local a = q:find("\nlocal function " .. name .. "(", 1, true)
        if not a then return nil end
        local b = q:find("\nend\n", a, true)
        return q:sub(a, b)
    end
    local function Liest(name)
        local r = Rumpf(name)
        if not r then return nil end
        return (r:find("eintrag.wert", 1, true) or r:find("Bild(teil", 1, true)) and true or false
    end
    for quelle, fn in pairs({status = "StatusFuellen", rolle = "RolleFuellen",
        bereit = "BereitFuellen", pvp = "PvPFuellen"}) do
        pruefe("2 D.OHNE_PFAD nennt " .. quelle, D.OHNE_PFAD[quelle], true)
        pruefe("2 " .. fn .. " liest den Pfad", Liest(fn), false)
    end
    for quelle, fn in pairs({anfuehrer = "AnfuehrerFuellen", kampf = "KampfFuellen",
        marker = "MarkerFuellen", phase = "PhaseFuellen",
        belebung = "BelebungFuellen", beschwoerung = "BeschwoerungFuellen",
        erholt = "ErholtFuellen"}) do
        pruefe("2 D.OHNE_PFAD nennt " .. quelle, D.OHNE_PFAD[quelle], nil)
        pruefe("2 " .. fn .. " liest den Pfad nicht", Liest(fn), true)
    end
end

-------------------------------------------------
-- 3. Senkrecht stapeln nur in "Anzeige"
-------------------------------------------------
if I.QuelleTraegt("aurenBuffs", "auren") then
    Neu({art = "auren", quelle = "aurenBuffs", breite = 0, hoehe = 0})
    local laschen = D.ReiheMit("laschen")
    local halter = laschen and laschen.links
    local function Lasche(wert)
        for _, k in ipairs((halter and halter.knoepfe) or {}) do
            if k.sanaWert == wert and k._skripte and k._skripte.OnClick then
                k._skripte.OnClick(k)
                return true
            end
        end
        return false
    end
    wahr("3 Lasche Anzeige", Lasche("anzeige"))
    pruefe("3 Anzeige: Senkrecht stapeln", Zeigt("senkrecht"), true)
    wahr("3 Lasche Filter", Lasche("filter"))
    pruefe("3 Filter: Senkrecht stapeln", Zeigt("senkrecht"), false)
    wahr("3 Lasche Zeit", Lasche("zeit"))
    pruefe("3 Zeit: Senkrecht stapeln", Zeigt("senkrecht"), false)
    Lasche("anzeige")
elseif not KARG and os.getenv("KEINEAUREN") ~= "1" then
    wahr("3 INSTRUMENT: keine Aurenquelle in der vollen Welt", false)
end
-- Die Punkteleiste hat keine Laschen und behält den Haken.
if I.QuelleTraegt("punkte", "punkte") then
    Neu({art = "punkte", quelle = "punkte", breite = 0, hoehe = 8})
    pruefe("3 Punkte: Senkrecht stapeln", Zeigt("senkrecht"), true)
end

-------------------------------------------------
-- 4. Die Manaampel
-------------------------------------------------
do
    local k = Neu({art = "kasten", quelle = "manaampel"})
    if k then
        pruefe("4 Gelb ab ist da", Zeigt("ampelGelb"), true)
        V.Setzen(art, k, "ampelGruen", 40)
        V.Setzen(art, k, "ampelGelb", 50)
        pruefe("4 zieht nach", D.AmpelNachziehen(), true)
        pruefe("4 Gelb steht unter Grün", V.Finden(art, k).ampelGelb, 39)
        pruefe("4 Grün bleibt", V.Finden(art, k).ampelGruen, 40)
        pruefe("4 nichts mehr zu tun", D.AmpelNachziehen(), false)
        V.Setzen(art, k, "ampelGelb", 20)
        pruefe("4 ein gültiger Wert bleibt", D.AmpelNachziehen(), false)
        pruefe("4 ein gültiger Wert bleibt stehen", V.Finden(art, k).ampelGelb, 20)
        -- Grün unter Gelb gezogen: Gelb folgt.
        V.Setzen(art, k, "ampelGruen", 10)
        pruefe("4 Grün gesenkt", D.AmpelNachziehen(), true)
        pruefe("4 Gelb folgt Grün", V.Finden(art, k).ampelGelb, 9)
        -- Was das Modul rechnet, ist jetzt, was dasteht.
        local g, y = S.module.manaampel.Grenzen(V.Finden(art, k))
        pruefe("4 Modul: grün", g, 10)
        pruefe("4 Modul: gelb", y, 9)
    end
    -- Beide Regler rufen den Nachzug.
    local q = Lies("Oberflaeche/Designer.lua")
    wahr("4 der Regler Grün ruft nicht nach",
        q:find('"ampelGruen",\n            Halb, 80, D.AmpelNachziehen)', 1, true))
    wahr("4 der Regler Gelb ruft nicht nach",
        q:find('"ampelGelb",\n            Halb, 30, D.AmpelNachziehen)', 1, true))
end

-------------------------------------------------
-- 5. Die Randfarbe
-------------------------------------------------
pruefe("5 die Reihe aurenRandfarbe", D.ReiheMit("aurenRandfarbe"), nil)
do
    local h = S.oberflaeche.hilfetexte
    local q = Lies("Oberflaeche/Hilfetexte.lua")
    wahr("5 der Hilfetext Randfarbe steht noch da", not q:find('["Randfarbe"]', 1, true))
    -- Der Grund, im Code: das Dispelbilder-Modul geht vor.
    local a = Lies("Module/Auren.lua")
    wahr("5 Auren nimmt die eigene Farbe jetzt doch zuerst",
        a:find("optionen.customDispelColorMap = Dispelfarben() or EigeneFarben(eintrag)", 1, true))
end

-------------------------------------------------
-- 6. Reglergrenzen
-------------------------------------------------
do
    local m = Lies("Oberflaeche/Modulseiten.lua")
    wahr("6 Begleiter je Reihe bis 40", m:find('"Begleiter je Reihe", 1, 40, 1,', 1, true))
    wahr("6 Tanks je Reihe bis 40", m:find('"Tanks je Reihe", 1, 40, 1,', 1, true))
    wahr("6 Mitglieder je Reihe bis 40", m:find('"Mitglieder je Reihe", 1, 40, 1,', 1, true))
    local f = Lies("Oberflaeche/Fenster.lua")
    wahr("6 Versatz waagerecht aus dem Modul",
        f:find('"Versatz waagerecht", -(Zg.VERSATZ_MAX or 200), Zg.VERSATZ_MAX or 200, 1,', 1, true))
    wahr("6 Versatz senkrecht aus dem Modul",
        f:find('"Versatz senkrecht", -(Zg.VERSATZ_MAX or 200), Zg.VERSATZ_MAX or 200, 1,', 1, true))
    pruefe("6 die Grenze des Moduls", S.rahmen.gruppenziel.VERSATZ_MAX, 200)
end

-------------------------------------------------
-- 7. Das Rollensymbol färbt auch im Spiel
-------------------------------------------------
do
    local gefaerbt = nil
    local roh = I.Faerben
    I.Faerben = function(teil, r, g, b, a)
        if teil and teil.sanaProbe then gefaerbt = {r, g, b, a} end
        return roh(teil, r, g, b, a)
    end
    local fuellen = I.quellen["rolle"] and I.quellen["rolle"].fuellen
    wahr("7 INSTRUMENT: keine Quelle rolle", type(fuellen) == "function")
    if type(fuellen) == "function" then
        local tex = u.CreateFrame("Frame"):CreateTexture()
        local teil = {art = "symbol", region = tex, sanaProbe = true}
        local eintrag = {art = "symbol", quelle = "rolle", farbe = {0.2, 0.4, 0.6, 1}}
        pcall(fuellen, teil, eintrag, "party1")
        wahr("7 im Spiel nicht gefärbt", gefaerbt ~= nil)
        if gefaerbt then
            pruefe("7 rot", gefaerbt[1], 0.2)
            pruefe("7 blau", gefaerbt[3], 0.6)
        end
        gefaerbt = nil
        pcall(fuellen, teil, eintrag, nil)
        wahr("7 in der Vorschau nicht gefärbt", gefaerbt ~= nil)
    end
    I.Faerben = roh
end

-------------------------------------------------
-- 8. Der Hilfetext der Heilvorschau
-------------------------------------------------
do
    local q = Lies("Oberflaeche/Hilfetexte.lua")
    wahr("8 der Hilfetext nennt die falsche Farbe",
        q:find("Ohne Haken haben beide die Farbe „Eigene Heilung“.", 1, true))
    -- ... und der Code färbt ohne Haken wirklich die Lage "eigen".
    local h = Lies("Module/Heilvorschau.lua")
    wahr("8 ohne Haken geht nicht alles in die Lage eigen",
        h:find('Setzen("eigen", alles, true)\n        Setzen("fremd", nil, false)', 1, true))
end

print("---- einstellungen_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " FEHLER")))
os.exit(fehler > 0 and 1 or 0)
