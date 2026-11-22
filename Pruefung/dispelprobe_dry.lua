--[==[
Trockenlauf 0.39.0: die Dispelprobe (Module/Dispelprobe.lua).

DIE SCHAERFSTE BEHAUPTUNG steht in Abschnitt 3: ein Probebild sitzt an
DEMSELBEN Anker, mit DEMSELBEN Versatz und in DERSELBEN Größe wie der
Aurenplatz "entfernbar". Gemessen wird gegen die Werte, die
Module/Auren.lua in Geometrie an den Platz gibt -- nicht gegen eine
zweite Rechnung hier. Eine Probe, die danebensitzt, zeigt nicht, was im
Kampf erscheint; sie wäre dann schlimmer als keine, weil man ihr
glaubt.

DIE ZWEITSCHAERFSTE steht in Abschnitt 4: nicht angehakte Arten stehen
BLASS mit, angehakte deckend. Daran hängt der Zweck -- "aus" muss von
"gibt es nicht" zu unterscheiden sein. Gemessen an der Scheitelfarbe.

Umgebungsvariablen: TOC, KARG.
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

-- Ein Kartenpfad traegt seit 0.72.4 KEINE Dateiendung (Begruendung in
-- Module/Dispelbilder.KartenPfad: mit Endung wird die Karte
-- angenommen und zeichnet nichts). D.FlutDatei gibt weiter den vollen
-- Namen -- fuer alle, die eine Textur selbst setzen. Wo eine KARTE
-- verglichen wird, gilt der kurze.
local function OhneEndung(p)
    if type(p) ~= "string" then return p end
    return (p:gsub("%.tga$", ""))
end
local function nahe(t, ist, soll, luft)
    if type(ist) ~= "number" then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
        return
    end
    if math.abs(ist - soll) > (luft or 1) then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end

local DATEIEN = Stube.AusToc(WURZEL, TOC)

local welt = {
    print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER",
    zauberBekannt = {}, zauberImBuch = {},
}
local S, u = Stube.Laden(WURZEL, DATEIEN, welt)

local Pr = S.module and S.module.dispelprobe
wahr("0 Module/Dispelprobe.lua nicht geladen", type(Pr) == "table")
if type(Pr) ~= "table" then
    print("---- dispelprobe_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

S.kern.profil.Laden()
S.kern.klickprofil.Laden()
S.kern.speicher.Laden()
if S.kern.vorlage and S.kern.vorlage.QuellenNachziehen then
    S.kern.vorlage.QuellenNachziehen()
end

local V = S.kern.vorlage
local D = S.module.dispelbilder
local G = S.rahmen.gruppe

-------------------------------------------------
-- 0. Der Ruhezustand
-------------------------------------------------
do
    pruefe("0 die Probe läuft beim Laden", Pr.Laeuft(), false)
    -- ABSCHALTEN IM RUHEZUSTAND DARF NICHTS TUN und nicht werfen: der
    -- Knopf im Designer ruft Umschalten, und der erste Klick kann
    -- jederzeit der zweite gewesen sein.
    local laeuft, n = Pr.Schalten(false)
    pruefe("0 Schalten(false) im Ruhezustand ändert etwas", laeuft, false)
    pruefe("0 Schalten(false) stellt Bilder", n, 0)
end

-------------------------------------------------
-- 1. Die Arten kommen aus EINER Liste
--
-- Nicht abgeschrieben: V.ENTFERNARTEN sagt, welche es gibt. Ein
-- zweiter Satz hier liefe beim siebten Eintrag auseinander.
-------------------------------------------------
do
    local arten = Pr.Arten(nil)
    pruefe("1 nicht sechs Arten", #arten, #V.ENTFERNARTEN)
    local namen = {}
    for i, a in ipairs(arten) do namen[i] = a.art end
    pruefe("1 die Reihenfolge weicht von V.ENTFERNARTEN ab",
        table.concat(namen, ","), "Magic,Curse,Disease,Poison,Bleed,Enrage")

    -- DIE VORGABE, und zwar die der Vorlage: Raserei ist aus, die
    -- anderen fünf sind an (Kern/Vorlage.NeuerEintrag). Ohne Eintrag
    -- muss genau das herauskommen -- stuende hier ein hingeschriebenes
    -- true, zeigte die Probe Raserei an, während der Behälter sie
    -- weglaesst.
    local an, aus = 0, 0
    for _, a in ipairs(arten) do
        if a.an then an = an + 1 else aus = aus + 1 end
        if a.art == "Enrage" then
            pruefe("1 Raserei ist in der Vorgabe an", a.an, false)
        end
    end
    pruefe("1 nicht fünf Arten an", an, 5)
    pruefe("1 nicht eine Art aus", aus, 1)

    -- Und ein Eintrag schlägt die Vorgabe.
    local arten2 = Pr.Arten({entfernMagic = false, entfernEnrage = true})
    for _, a in ipairs(arten2) do
        if a.art == "Magic" then
            pruefe("1 Magie aus wird nicht gelesen", a.an, false)
        elseif a.art == "Enrage" then
            pruefe("1 Raserei an wird nicht gelesen", a.an, true)
        end
    end
end

-------------------------------------------------
-- 2. Ein Dispelindikator, und die Probe findet ihn
-------------------------------------------------
local KENNUNG = "probedispel"
do
    local ok = V.Hinzufuegen("gruppe", {
        kennung = KENNUNG, art = "auren", quelle = "aurenEntfernbar",
        anker = "TOPRIGHT", x = -4, y = -6, symbolGroesse = 20,
    })
    wahr("2 Indikator nicht angelegt", ok)
    local e = Pr.Eintrag("gruppe")
    wahr("2 die Probe findet den Dispeleintrag nicht", type(e) == "table")
    if type(e) == "table" then
        pruefe("2 der falsche Eintrag", e.kennung, KENNUNG)
    end
    -- EIN RAHMEN OHNE SOLCHEN INDIKATOR gibt nil, und das ist die
    -- Auskunft, die der Bericht braucht -- nicht ein leerer Eintrag,
    -- den man für eingestellt hält.
    pruefe("2 ein Rahmen ohne Dispelindikator liefert einen Eintrag",
        Pr.Eintrag("zielziel"), nil)
end

-------------------------------------------------
-- 3. DIE LAGE -- Probe und Platz an derselben Stelle
--
-- Gemessen gegen die Werte DES EINTRAGS (Anker, x, y, symbolGroesse),
-- denn genau die gibt Module/Auren.lua in Geometrie an den Platz
-- weiter. Dass die Probe eigene Texturen nimmt, darf an der Stelle
-- nichts ändern.
-------------------------------------------------
local knopf
do
    welt.gruppe = 5
    G.Aufbauen()
    knopf = G.knoepfe and G.knoepfe[1]
    wahr("3 kein Knopf gebaut", type(knopf) == "table")
end

if type(knopf) == "table" then
    -- Die Probe läuft noch nicht: es darf KEIN Bild dastehen. Der
    -- Instrumentbeleg -- ohne ihn könnte die Frage danach nichts
    -- unterscheiden.
    pruefe("3 vor dem Einschalten liegen schon Bilder",
        knopf._sanaDispelprobe, nil)

    local laeuft, n = Pr.Schalten(true)
    pruefe("3 Schalten(true) läuft nicht", laeuft, true)
    wahr("3 kein einziges Bild gestellt", type(n) == "number" and n > 0)

    local fach = knopf._sanaDispelprobe
    wahr("3 kein Probefach am Knopf", type(fach) == "table")
    if type(fach) == "table" then
        pruefe("3 nicht sechs Bilder", #fach, 6)

        local tex = fach[1]
        wahr("3 kein erstes Bild", type(tex) == "table")
        if type(tex) == "table" then
            -- a) DIE GRÖSSE ist die symbolGroesse des Eintrags.
            nahe("3 Breite nicht die Symbolgroesse", tex:GetWidth(), 20)
            nahe("3 Höhe nicht die Symbolgroesse", tex:GetHeight(), 20)

            -- b) DER ANKER ist der des Eintrags, und der Bezug ist
            -- knopf.ueber -- derselbe Elternteil, an dem der Platz
            -- hängt (Module/Auren.lua: eltern = knopf.ueber).
            local punkt = tex._punkte and tex._punkte[#tex._punkte]
            wahr("3 das Bild hat keinen Ankerpunkt", type(punkt) == "table")
            if type(punkt) == "table" then
                pruefe("3 nicht der Anker des Eintrags", punkt[1], "TOPRIGHT")
                pruefe("3 nicht der Bezugspunkt des Eintrags", punkt[3],
                    "TOPRIGHT")
                pruefe("3 nicht an knopf.ueber verankert", punkt[2],
                    knopf.ueber)
                -- c) DER VERSATZ des ERSTEN Bildes ist genau der des
                -- Eintrags, ohne Zuschlag.
                nahe("3 Versatz X nicht der des Eintrags", punkt[4], -4)
                nahe("3 Versatz Y nicht der des Eintrags", punkt[5], -6)
            end
        end

        -- d) DIE REIHE LAEUFT NACH INNEN. Der Anker ist TOPRIGHT, die
        -- Bilder müssen also nach LINKS wandern -- nach rechts wäre
        -- das zweite schon aus dem Knopf heraus.
        local zwei = fach[2]
        if type(zwei) == "table" then
            local p2 = zwei._punkte and zwei._punkte[#zwei._punkte]
            wahr("3 das zweite Bild hat keinen Ankerpunkt",
                type(p2) == "table")
            if type(p2) == "table" then
                wahr("3 das zweite Bild wandert nicht nach innen",
                    type(p2[4]) == "number" and p2[4] < -4)
                nahe("3 das zweite Bild liegt nicht eine Breite daneben",
                    p2[4], -4 - (20 + 2))
                nahe("3 das zweite Bild liegt nicht auf derselben Höhe",
                    p2[5], -6)
            end
        end
    end
end

-------------------------------------------------
-- 4. ANGEHAKT DECKEND, NICHT ANGEHAKT BLASS
--
-- Der Zweck der Probe: "aus" muss sichtbar aus sein und nicht fehlen.
-- Gemessen an der Scheitelfarbe, denn genau die trägt es.
-------------------------------------------------
if type(knopf) == "table" and type(knopf._sanaDispelprobe) == "table" then
    local fach = knopf._sanaDispelprobe
    -- Magie ist an (Vorgabe), Raserei ist aus (Vorgabe). Die
    -- Reihenfolge ist die von V.ENTFERNARTEN, also 1 und 6.
    local anTex, ausTex = fach[1], fach[6]
    if type(anTex) == "table" and type(ausTex) == "table" then
        -- Die Attrappe schreibt die Scheitelfarbe als _vertex mit
        -- (stube.lua:713); ein GetVertexColor gibt es dort nicht.
        local vAn = anTex._vertex or {}
        local vAus = ausTex._vertex or {}
        local aAn, aAus = vAn[4], vAus[4]
        nahe("4 eine angehakte Art ist nicht deckend", aAn, 1, 0.01)
        wahr("4 eine nicht angehakte Art ist nicht blasser",
            type(aAus) == "number" and type(aAn) == "number" and aAus < aAn)
        wahr("4 eine nicht angehakte Art ist ganz unsichtbar",
            type(aAus) == "number" and aAus > 0)
    else
        melde("4 Bilder 1 und 6 fehlen")
    end

    -- UND DIE FARBE IST DIE DES BEHAELTERS. Gemessen gegen
    -- D.FarbeVon -- dieselbe Quelle, die in die customDispelColorMap
    -- geht. Eine eigene Farbe hier wäre die zweite Wahrheit, die der
    -- Nutzer als Abweichung sieht.
    local tex = fach[1]
    if type(tex) == "table" and type(D.FarbeVon) == "function" then
        local r, g, b = D.FarbeVon("Magic")
        local v = tex._vertex or {}
        local tr, tg, tb = v[1], v[2], v[3]
        nahe("4 Rotanteil nicht der des Behälters", tr, r, 0.01)
        nahe("4 Gruenanteil nicht der des Behälters", tg, g, 0.01)
        nahe("4 Blauanteil nicht der des Behälters", tb, b, 0.01)
    end

    -- Und die GRAFIK ist die des Behälters, nicht eine andere Datei.
    if type(tex) == "table" and type(D.Datei) == "function" then
        pruefe("4 nicht die Grafik des Behälters", tex._textur,
            D.Datei("Magic", 20))
    end
end

-------------------------------------------------
-- 5. Eine Änderung wird nachgezogen
-------------------------------------------------
if type(knopf) == "table" then
    -- 40 UND NICHT 32. Zuerst stand hier 32, und die Gegenprobe M08
    -- ("nimm immer die 32er Datei") blieb STUMM: 32 ist die GRENZE
    -- (UMSCHLAG), nicht darüber -- Auflösung(32) gibt noch die 32er.
    -- Die Behauptung verglich damit zwei gleiche Zeichenketten und
    -- konnte nie Nein sagen. Über der Grenze sagt sie etwas.
    wahr("5 Symbolgroesse nicht zu setzen",
        V.Setzen("gruppe", KENNUNG, "symbolGroesse", 40))
    wahr("5 Nachziehen stellt nichts",
        (Pr.Nachziehen() or 0) > 0)
    local tex = knopf._sanaDispelprobe and knopf._sanaDispelprobe[1]
    if type(tex) == "table" then
        nahe("5 die neue Symbolgroesse kommt nicht an", tex:GetWidth(), 40)
        -- UND DIE GRAFIK WECHSELT MIT: über 32 nimmt Dispelbilder die
        -- 64er Datei. Eine Probe, die bei der 32er bliebe, zeigte eine
        -- andere Schaerfe als der Behälter.
        pruefe("5 die Auflösung wechselt nicht mit", tex._textur,
            D.Datei("Magic", 40))
        -- UND DAS IST WIRKLICH DIE ANDERE DATEI -- der Instrumentbeleg
        -- zur Zeile darüber. Ohne ihn stuende dort wieder ein
        -- Vergleich, der immer stimmt.
        wahr("5 die 64er und die 32er Datei heissen gleich",
            D.Datei("Magic", 40) ~= D.Datei("Magic", 20))
    end
    wahr("5 Symbolgroesse nicht zurueckzusetzen",
        V.Setzen("gruppe", KENNUNG, "symbolGroesse", 20))
    Pr.Nachziehen()
end

-------------------------------------------------
-- 6. Nachziehen tut NICHTS, wenn die Probe nicht läuft
--
-- Regel 13: eine Zeile, die auf 0 gesetzt grün bleibt, gehört weg.
-- Hier umgekehrt: Nachziehen darf im Ruhezustand keine Texturen an
-- Knöpfe bauen, die niemand probt.
-------------------------------------------------
do
    Pr.Schalten(false)
    pruefe("6 nach dem Abschalten läuft die Probe noch", Pr.Laeuft(), false)
    pruefe("6 Nachziehen stellt im Ruhezustand doch etwas",
        Pr.Nachziehen(), 0)
    if type(knopf) == "table" and type(knopf._sanaDispelprobe) == "table" then
        local tex = knopf._sanaDispelprobe[1]
        if type(tex) == "table" then
            pruefe("6 ein Bild ist nach dem Abschalten noch gezeigt",
                tex._gezeigt, false)
        end
    end
end

-------------------------------------------------
-- 7. Ein Knopf, der seinen Charakter verliert, räumt auf
--
-- Der dritte Modulhaken. Ohne ihn hängen die Probebilder am nächsten
-- Charakter wieder dran -- derselbe Fund wie bei Module/Reichweite
-- (0.25.0).
-------------------------------------------------
do
    Pr.Schalten(true)
    local k = G.knoepfe and G.knoepfe[2]
    if type(k) == "table" then
        local fach = k._sanaDispelprobe
        wahr("7 der zweite Knopf hat kein Probefach", type(fach) == "table")
        if type(fach) == "table" and type(fach[1]) == "table" then
            pruefe("7 das Bild ist nicht gezeigt", fach[1]._gezeigt, true)
            -- Charakter weg: der Haken "abschalten" läuft.
            S.rahmen.knopf.Charakter(k, nil)
            pruefe("7 das Bild steht nach dem Abschalten noch",
                fach[1]._gezeigt, false)
        end
    end
    Pr.Schalten(false)
end

-------------------------------------------------
-- 8. Der Bericht sagt, welche Farbe gilt
--
-- Das war einer der vier gemeldeten Gründe. Ein Bericht, der die
-- Reihenfolge nicht nennt, lässt den Nutzer weiter raten.
-------------------------------------------------
do
    local z = Pr.Bericht("gruppe")
    wahr("8 der Bericht ist leer", type(z) == "table" and #z > 0)
    local text = table.concat(z, "\n")
    wahr("8 der Bericht nennt die Reihenfolge der Farben nicht",
        text:find("Welche Farbe gilt", 1, true) ~= nil)
    wahr("8 der Bericht nennt die Randfarbe nicht",
        text:find("Randfarbe", 1, true) ~= nil)
    wahr("8 der Bericht sagt nicht, dass die Probe keine Aura ist",
        text:find("keine Aura", 1, true) ~= nil)
    wahr("8 der Bericht nennt den Platz nicht",
        text:find("Anker", 1, true) ~= nil)
    -- Ein Rahmen OHNE Dispelindikator: der Bericht muss das SAGEN und
    -- den Weg nennen, statt eine leere Artenliste zu zeigen.
    local z2 = table.concat(Pr.Bericht("zielziel"), "\n")
    wahr("8 ohne Indikator sagt der Bericht es nicht",
        z2:find("aurenEntfernbar", 1, true) ~= nil)
    wahr("8 ohne Indikator nennt der Bericht den Weg nicht",
        z2:find("Designer", 1, true) ~= nil)
end

-------------------------------------------------
-- 9. DIE FARBE OHNE JEDE HILFE DES CLIENTS
--
-- Die Gegenprobe M13 ("nimm den Rückfall weg") blieb STUMM: in jeder
-- Welt gibt es CreateColor und AuraUtil.GetAuraBorderColor, also lief
-- der Rückfall in D.FarbeVon nie. Eine Zeile, die man wegnehmen kann,
-- ohne dass etwas rot wird, ist nach Regel 13 entweder ueberfluessig
-- oder ungeprueft -- hier das Zweite: ein Client ohne beides ist ein
-- echter Zustand (Dispelbilder.lua sagt es ausdrücklich).
--
-- Gemessen wird darum mit WEGGENOMMENEN Werkzeugen und danach wieder
-- angeschraubt -- die folgenden Abschnitte sollen die Welt vorfinden,
-- wie sie war.
-------------------------------------------------
do
    local EIGEN_MAGIC = {0.20, 0.60, 1.00}

    -- Instrumentbeleg: MIT Werkzeug kommt etwas anderes heraus als
    -- Sanas eigener Wert -- sonst prüft die Frage danach nichts.
    local mr = D.FarbeVon("Magic")
    local U = u._G
    local alteCreate = U.CreateColor
    local alteRand = (type(U.AuraUtil) == "table")
        and U.AuraUtil.GetAuraBorderColor or nil

    U.CreateColor = nil
    if type(U.AuraUtil) == "table" then U.AuraUtil.GetAuraBorderColor = nil end

    local r, g, b = D.FarbeVon("Magic")
    nahe("9 ohne Client-Farbe nicht Sanas eigenes Rot", r, EIGEN_MAGIC[1], 0.01)
    nahe("9 ohne Client-Farbe nicht Sanas eigenes Grün", g, EIGEN_MAGIC[2], 0.01)
    nahe("9 ohne Client-Farbe nicht Sanas eigenes Blau", b, EIGEN_MAGIC[3], 0.01)
    -- UND NICHT WEISS: weiß wäre "so, wie die Grafik gezeichnet ist"
    -- -- also grau. Genau das soll der Rückfall verhindern.
    wahr("9 ohne Client-Farbe kommt Weiß heraus",
        not (r == 1 and g == 1 and b == 1))
    wahr("9 eine unbekannte Art gibt nicht Weiß",
        select(1, D.FarbeVon("GibtsNicht")) == 1)

    U.CreateColor = alteCreate
    if type(U.AuraUtil) == "table" then
        U.AuraUtil.GetAuraBorderColor = alteRand
    end
    -- Und die Welt ist wieder, wie sie war.
    nahe("9 die Welt ist nach dem Versuch nicht wiederhergestellt",
        select(1, D.FarbeVon("Magic")), mr, 0.001)
end

-------------------------------------------------
-- 10. DIE FLUT (0.40.0)
--
-- Sie liegt auf dem GANZEN Charakterknopf, nicht am Aurenplatz --
-- gemessen an den Punkten gegen knopf.flaeche. Und sie hängt am
-- Haken: ohne ihn darf keine Fläche stehen, mit ihm muss eine
-- stehen, und nach dem Abhaken muss sie wieder weg sein. Das Letzte
-- ist die Zeile, die man vergisst.
-------------------------------------------------
do
    Pr.Schalten(false)
    local k = G.knoepfe and G.knoepfe[1]
    wahr("10 kein Knopf", type(k) == "table")
    if type(k) == "table" then
        -- a) VORGABE IST AUS: keine Flut, obwohl die Probe läuft.
        -- Der Instrumentbeleg -- ohne ihn könnte "mit Haken da"
        -- nichts unterscheiden.
        Pr.Schalten(true)
        local fach = k._sanaDispelprobe or {}
        local vorher = fach.flut
        wahr("10 ohne Haken steht schon eine Flut",
            vorher == nil or vorher._gezeigt == false)
        pruefe("10 die Flut steht in der Reihe der Arten", #fach, 6)

        -- b) MIT HAKEN steht sie da, am richtigen Platz.
        wahr("10 flut nicht zu setzen",
            V.Setzen("gruppe", KENNUNG, "flut", true))
        wahr("10 flutStaerke nicht zu setzen",
            V.Setzen("gruppe", KENNUNG, "flutStaerke", 50))
        wahr("10 Nachziehen stellt nichts", (Pr.Nachziehen() or 0) > 0)

        local flut = k._sanaDispelprobe and k._sanaDispelprobe.flut
        wahr("10 mit Haken steht keine Flut", type(flut) == "table")
        if type(flut) == "table" then
            pruefe("10 die Flut ist nicht gezeigt", flut._gezeigt, true)
            -- HIER DER VOLLE NAME: die Probe setzt ihre Textur
            -- SELBST (SetTexture), und dort ist die Endung richtig.
            -- Ohne Endung geht es nur in einer KARTE. Mein erster
            -- Durchgang hat beides ueber einen Kamm geschoren und
            -- genau diese Zeile rot gemacht.
            pruefe("10 nicht die Flutgrafik", flut._textur, D.FlutDatei())
            -- DIE PUNKTE: zwei, und beide auf knopf.flaeche. Eine Flut
            -- mit nur einem Punkt wäre 0 mal 0 groß und unsichtbar.
            local pk = flut._punkte or {}
            pruefe("10 die Flut hat nicht zwei Punkte", #pk, 2)
            local ecken = {}
            for _, pp in ipairs(pk) do
                ecken[tostring(pp[1])] = pp[2]
            end
            pruefe("10 die Flut hängt oben links nicht an der Fläche",
                ecken["TOPLEFT"], k.flaeche)
            pruefe("10 die Flut hängt unten rechts nicht an der Fläche",
                ecken["BOTTOMRIGHT"], k.flaeche)
            -- DIE STAERKE steckt im Scheitelalpha.
            local v = flut._vertex or {}
            nahe("10 die Stärke kommt nicht als Alpha an", v[4], 0.5, 0.01)
            -- UND DIE FARBE ist die der ERSTEN angehakten Art, hier
            -- Magie (Raserei ist aus, die anderen fünf an).
            local r = D.FarbeVon("Magic")
            nahe("10 nicht die Farbe der ersten angehakten Art", v[1], r,
                0.01)
            -- Die Reihe der Arten bleibt sechs: die Flut liegt daneben.
            pruefe("10 die Flut ist in die Reihe geraten",
                #(k._sanaDispelprobe or {}), 6)
        end

        -- c) HAKEN WIEDER AUS: die Fläche muss WEG sein.
        wahr("10 flut nicht zurueckzusetzen",
            V.Setzen("gruppe", KENNUNG, "flut", false))
        Pr.Nachziehen()
        local f2 = k._sanaDispelprobe and k._sanaDispelprobe.flut
        if type(f2) == "table" then
            pruefe("10 nach dem Abhaken steht die Flut noch",
                f2._gezeigt, false)
        end

        -- d) UND ABSCHALTEN VERSTECKT SIE AUCH. Verstecken läuft mit
        -- ipairs über die Reihe; die Flut liegt unter einem NAMEN und
        -- wird dort nicht gesehen -- sie braucht eine eigene Zeile.
        wahr("10 flut nicht wieder zu setzen",
            V.Setzen("gruppe", KENNUNG, "flut", true))
        Pr.Nachziehen()
        local f3 = k._sanaDispelprobe and k._sanaDispelprobe.flut
        wahr("10 keine Flut für den Abschalttest", type(f3) == "table")
        Pr.Schalten(false)
        if type(f3) == "table" then
            pruefe("10 Abschalten versteckt die Flut nicht",
                f3._gezeigt, false)
        end
        V.Setzen("gruppe", KENNUNG, "flut", false)
    end
end

-------------------------------------------------
-- 11. DIE FLUTFELDER ERZWINGEN EINEN NEUBAU
--
-- Beide gehen als OPTIONEN an AddDispelTypeTexture, und dafür gibt es
-- keinen Setzer am stehenden Behälter. Stehen sie nicht in
-- M.BAUFELDER, wirkt der Haken erst beim nächsten Neubau -- genau der
-- Fehler, der in Module/Auren.lua ausführlich kommentiert steht.
-- Gemessen am ABDRUCK, denn der entscheidet es.
-------------------------------------------------
do
    local M = S.module.auren
    wahr("11 Module/Auren nicht geladen", type(M) == "table")
    if type(M) == "table" and type(M.Abdruck) == "function" then
        local dabei = {}
        for _, name in ipairs(M.BAUFELDER or {}) do dabei[name] = true end
        wahr("11 flut steht nicht in BAUFELDER", dabei["flut"] == true)
        wahr("11 flutStaerke steht nicht in BAUFELDER",
            dabei["flutStaerke"] == true)
        -- UND DER ABDRUCK AENDERT SICH WIRKLICH. Eine Liste, die den
        -- Namen trägt, ohne dass er im Abdruck landet, wäre eine
        -- Liste ohne Wirkung.
        local a1 = M.Abdruck({quelle = "aurenEntfernbar", flut = false,
            flutStaerke = 70})
        local a2 = M.Abdruck({quelle = "aurenEntfernbar", flut = true,
            flutStaerke = 70})
        local a3 = M.Abdruck({quelle = "aurenEntfernbar", flut = true,
            flutStaerke = 40})
        wahr("11 der Haken ändert den Abdruck nicht", a1 ~= a2)
        wahr("11 die Stärke ändert den Abdruck nicht", a2 ~= a3)
    end
end

-------------------------------------------------
-- 12. DER ECHTE WEG: die Flut geht an den AURENKNOPF
--
-- Alles bis hierher prüft die PROBE -- Sanas eigene Flächen, die
-- Sana selbst stellt. Im Spiel macht es Blizzard: Sana reicht eine
-- Fläche an AddDispelTypeTexture, und der Behälter färbt und zeigt
-- sie. Dieser Weg lief in KEINEM Lauf, und die Gegenprobe hat es
-- gezeigt: "reiche den Charakterknopf nicht herein" -- womit es im
-- Spiel überhaupt keine Einfaerbung mehr gäbe -- blieb STUMM.
--
-- Der Grund lag in der Attrappe: sie rief initializeFrame nicht.
-- Seit sie es tut (stube.lua, Ausstatten), läuft AusstattenJe hier
-- wirklich, und erst dann sagen diese Zeilen etwas.
--
-- GEMESSEN AN DEN AUFRUFEN AM AURENKNOPF, nicht an Sanas Absicht:
-- zwei Dispelflaechen müssen hinausgehen -- der Rand am Symbol und
-- die Flut am Charakterknopf --, und die zweite muss an der FLAECHE
-- des Knopfes hängen und die Flutkarte tragen.
-------------------------------------------------
do
    local M = S.module.auren
    if type(M) ~= "table" or type(M.Kann) ~= "function" or not M.Kann() then
        -- Eine Welt ohne Aurenbehälter (KARG, KEINEAUREN): hier ist
        -- nichts zu messen, und das ist kein Fehler.
        -- 0.168.10: gemessen stellt dieser Lauf eine solche Welt nie
        -- her; ohne Behälter ist hier also etwas kaputt.
        melde("12 keine Aurenbehälter -- Abschnitt 12 prüfte nichts")
    else
        local k = G.knoepfe and G.knoepfe[1]
        wahr("12 kein Knopf", type(k) == "table")

        local function Dispelflaechen()
            local satz = M.behaelter and M.behaelter[k]
            local b = satz and satz[KENNUNG] or nil
            if type(b) ~= "table" or type(b.rahmen) ~= "table" then
                return nil, "kein Behälter"
            end
            local ak = b.rahmen:GetAuraSlotFrame(b.platzname or "entfernbar")
            if type(ak) ~= "table" then return nil, "kein Aurenknopf" end
            if ak._ausgestattet ~= true then
                return nil, "initializeFrame lief nicht ("
                    .. tostring(ak._ausstattungsfehler) .. ")"
            end
            local raus = {}
            for _, ruf in ipairs(ak._rufe or {}) do
                if ruf.name == "AddDispelTypeTexture" then
                    raus[#raus + 1] = {flaeche = ruf[1], optionen = ruf[2]}
                end
            end
            return raus
        end

        -- DIE FLACHE SPIELART (0.65.0) -- als eigener Durchgang
        -- unten, nachdem 12 den Verlauf gemessen hat.
        local function FlutkarteJetzt()
            local liste = Dispelflaechen()
            if type(liste) ~= "table" or #liste < 2 then return nil end
            local o = liste[2].optionen
            local karte = type(o) == "table" and o.customDispelAssetMap
            return type(karte) == "table" and karte["Magic"]
                and karte["Magic"].asset or nil
        end

        -- a) OHNE HAKEN: genau EINE Dispelflaeche, der Rand.
        wahr("12 flut aus nicht zu setzen",
            V.Setzen("gruppe", KENNUNG, "flut", false))
        G.Aufbauen()
        local ohne, grund = Dispelflaechen()
        wahr("12 " .. tostring(grund), type(ohne) == "table")
        if type(ohne) == "table" then
            pruefe("12 ohne Haken nicht genau eine Dispelflaeche", #ohne, 1)
        end

        -- b) MIT HAKEN: zwei, und die zweite ist die Flut.
        wahr("12 flut an nicht zu setzen",
            V.Setzen("gruppe", KENNUNG, "flut", true))
        wahr("12 Stärke nicht zu setzen",
            V.Setzen("gruppe", KENNUNG, "flutStaerke", 40))
        G.Aufbauen()
        local mit, grund2 = Dispelflaechen()
        wahr("12 " .. tostring(grund2), type(mit) == "table")
        if type(mit) == "table" then
            pruefe("12 mit Haken nicht zwei Dispelflaechen", #mit, 2)
            local f = mit[2]
            if type(f) == "table" then
                -- DIE FLAECHE HAENGT AM CHARAKTERKNOPF, nicht am
                -- Aurensymbol. Daran hängt der ganze Entwurf.
                local pk = (type(f.flaeche) == "table" and f.flaeche._punkte)
                    or {}
                pruefe("12 die Flut hat nicht zwei Punkte", #pk, 2)
                local ecken = {}
                for _, pp in ipairs(pk) do ecken[tostring(pp[1])] = pp[2] end
                pruefe("12 die Flut hängt oben links nicht an knopf.flaeche",
                    ecken["TOPLEFT"], k.flaeche)
                pruefe("12 die Flut hängt unten rechts nicht an knopf.flaeche",
                    ecken["BOTTOMRIGHT"], k.flaeche)

                -- DIE OPTIONEN: CustomAsset, die Flutkarte, und die
                -- Stärke im Alpha der Farbkarte.
                local o = f.optionen
                wahr("12 die Flut hat keine Optionen", type(o) == "table")
                if type(o) == "table" then
                    -- UEBER u._G: die Aufzählungen liegen in der
                    -- Globalentabelle der Attrappe, nicht in der des
                    -- Laufs.
                    local St12 = u._G.Enum
                        and u._G.Enum.CustomAuraButtonDispelTypeTextureStyle
                    pruefe("12 die Flut nimmt nicht CustomAsset", o.style,
                        St12 and St12.CustomAsset)
                    local karte = o.customDispelAssetMap
                    wahr("12 die Flut hat keine Bilderkarte",
                        type(karte) == "table")
                    if type(karte) == "table" then
                        pruefe("12 die Flut zeigt nicht auf Flut.tga",
                            karte["Magic"] and karte["Magic"].asset,
                            OhneEndung(D.FlutDatei()))
                    end
                    -- UND DIE VORGABE IST DER VERLAUF (0.65.0). Ohne
                    -- diese Zeile waere auch eine Fassung gruen, die
                    -- flutArt gar nicht liest -- der Verlauf ist ja
                    -- der Rueckfall. Die Gegenrichtung steht gleich
                    -- darunter in 12c.
                    pruefe("12 ohne Angabe kommt nicht der Verlauf",
                        karte and karte["Magic"]
                        and karte["Magic"].asset, OhneEndung(D.FlutDatei("verlauf")))
                    local farben = o.customDispelColorMap
                    wahr("12 die Flut hat keine Farbkarte",
                        type(farben) == "table")
                    if type(farben) == "table"
                        and type(farben["Magic"]) == "table" then
                        local _, _, _, a = farben["Magic"]:GetRGBA()
                        nahe("12 die Stärke steht nicht im Alpha der Farbe",
                            a, 0.4, 0.01)
                    end
                    -- UND SIE ZEIGT SICH NUR AUF SCHWAECHUNGEN: eine
                    -- Stärkung färbt den Rahmen nicht ein.
                    pruefe("12 die Flut zeigt sich auch auf Stärkungen",
                        o.showWhenHelpful, false)
                    pruefe("12 die Flut zeigt sich nicht auf Schwaechungen",
                        o.showWhenHarmful, true)
                end

                -- UND DIE FLUT IST NICHT DIESELBE FLAECHE WIE DER RAND.
                -- Der Instrumentbeleg: ohne ihn könnte mit[2] in
                -- Wahrheit mit[1] sein.
                wahr("12 Rand und Flut sind dieselbe Fläche",
                    type(mit[1]) == "table"
                    and mit[1].flaeche ~= f.flaeche)
            end
        end

        -- c) DIE FLACHE SPIELART (0.65.0)
        --
        -- Verlangt war "den ganzen Frame mit einer Farbe und
        -- eingestellter Opazitaet ODER ein Gradient aehnlich der
        -- Glanzkante" -- beides zur Wahl.
        --
        -- GEMESSEN WIRD AM KNOPF UND NICHT AN DER KARTE. Dass
        -- D.FlutKarte("flach") die flache Datei nennt, prueft
        -- dispel_dry 6f; dass Module/Auren die eingestellte Spielart
        -- UEBERHAUPT HINEINREICHT, prueft niemand sonst -- eine
        -- Gegenprobe, die den Durchreicher wegnahm, lief STUMM.
        --
        -- HIN UND ZURUECK, weil ein Durchgang nichts beweist: wer
        -- immer die flache Datei lieferte, bestuende die erste
        -- Haelfte.
        do
            wahr("12c flutArt 'flach' nicht zu setzen",
                V.Setzen("gruppe", KENNUNG, "flutArt", "flach"))
            G.Aufbauen()
            pruefe("12c die flache Spielart kommt nicht am Knopf an",
                FlutkarteJetzt(), OhneEndung(D.FlutDatei("flach")))

            wahr("12c flutArt 'verlauf' nicht zu setzen",
                V.Setzen("gruppe", KENNUNG, "flutArt", "verlauf"))
            G.Aufbauen()
            pruefe("12c der Verlauf laesst sich nicht wiederherstellen",
                FlutkarteJetzt(), OhneEndung(D.FlutDatei("verlauf")))

            -- UND DIE BEIDEN DATEIEN SIND WIRKLICH ZWEI. Ohne diesen
            -- Instrumentbeleg waeren beide Vergleiche oben auch dann
            -- wahr, wenn FlutDatei immer dasselbe gaebe.
            wahr("12c flach und verlauf sind dieselbe Datei",
                OhneEndung(D.FlutDatei("flach")) ~= OhneEndung(D.FlutDatei("verlauf")))

            -- UND DIE REICHWEITE AUCH (0.65.2). Dieselbe Luecke wie
            -- bei der Spielart und auf demselben Weg gefunden: eine
            -- Gegenprobe, die den Durchreicher wegnahm, lief STUMM.
            -- Dass D.FlutKarte die Oberkante setzt, prueft dispel_dry
            -- 6f -- dass Module/Auren den EINGESTELLTEN Wert
            -- hineinreicht, prueft niemand sonst.
            local function OberkanteJetzt()
                local liste = Dispelflaechen()
                if type(liste) ~= "table" or #liste < 2 then return nil end
                local o = liste[2].optionen
                local karte = type(o) == "table" and o.customDispelAssetMap
                local e = type(karte) == "table" and karte["Magic"]
                return type(e) == "table" and type(e.texCoords) == "table"
                    and e.texCoords.top or nil
            end

            wahr("12c flutHoehe nicht zu setzen",
                V.Setzen("gruppe", KENNUNG, "flutHoehe", 60))
            G.Aufbauen()
            local o60 = OberkanteJetzt()
            wahr("12c keine Oberkante am Knopf", type(o60) == "number")
            if type(o60) == "number" and type(D.OberkanteFuer) == "function" then
                nahe("12c die Reichweite kommt am Knopf nicht an",
                    o60, D.OberkanteFuer(60), 0.001)
                -- UND ZURUECK: ohne diese Zeilen waere alles oben auch
                -- gruen, wenn der Wert festgenagelt waere.
                V.Setzen("gruppe", KENNUNG, "flutHoehe", 0)
                G.Aufbauen()
                -- ZURUECK AUF 0 HEISST SEIT 0.72.1: GAR KEINE
                -- texCoords. Die Karte traegt dann nur "asset" --
                -- die schmale, belegte Form, bei der Blizzard
                -- ueberhaupt zeichnet (Begruendung in
                -- Module/Dispelbilder.D.Karte). Das Rechteck waere
                -- ohnehin der volle Bereich gewesen; fehlende
                -- texCoords sind also dasselbe Bild, nur ohne das
                -- Feld, das die Anzeige stumm gemacht hat.
                --
                -- Die FRAGE dieses Abschnitts bleibt dieselbe: ist
                -- der Wert festgenagelt? Darum wird sie weiter
                -- gestellt, nur gegen den neuen Zustand.
                local zurueck = OberkanteJetzt()
                wahr("12c DIE REICHWEITE LAESST SICH NICHT"
                    .. " ZURUECKNEHMEN -- bei 0 darf keine texCoords"
                    .. " mehr dastehen (oder hoechstens der volle"
                    .. " Bereich)",
                    zurueck == nil
                        or math.abs(zurueck - D.OberkanteFuer(0)) < 0.001)
                wahr("12c die beiden Oberkanten sind gleich"
                    .. " -- der Vergleich beweist nichts",
                    math.abs(D.OberkanteFuer(60) - D.OberkanteFuer(0))
                    > 0.05)
            end
        end

        -- c) UND AUF EINER ANDEREN QUELLE GIBT ES KEINE FLUT -- die
        -- Artfarbe hat nur der Dispelplatz.
        wahr("12 Quelle nicht zu wechseln",
            V.Setzen("gruppe", KENNUNG, "quelle", "aurenDebuffs"))
        G.Aufbauen()
        do
            local satz = M.behaelter and M.behaelter[k]
            local b = satz and satz[KENNUNG] or nil
            local ak = (type(b) == "table" and type(b.rahmen) == "table")
                and (b.gruppe and b.rahmen._gruppen
                     and b.rahmen._gruppen[b.gruppe]
                     and b.rahmen._gruppen[b.gruppe].rahmen) or nil
            if type(ak) == "table" then
                local n = 0
                for _, ruf in ipairs(ak._rufe or {}) do
                    if ruf.name == "AddDispelTypeTexture" then n = n + 1 end
                end
                pruefe("12 eine Debuffgruppe bekommt eine Flut", n, 1)
            end
        end
        V.Setzen("gruppe", KENNUNG, "quelle", "aurenEntfernbar")
        V.Setzen("gruppe", KENNUNG, "flut", false)
        G.Aufbauen()
    end
end

-------------------------------------------------
-- 13. DER ZAEHLER ZAEHLT WIRKLICH (0.72.2)
--
-- M.gerufen beantwortet im Bericht die Frage, die alles andere
-- entscheidet: hat Blizzard ueberhaupt je einen Aurenknopf gebaut?
-- Eine 0 heisst "nicht an der Textur weitersuchen, sondern am
-- Filter, am Behaelter oder an der Einheit".
--
-- EIN ZAEHLER, DER NICHT ZAEHLT, IST SCHLIMMER ALS KEINER: er
-- behauptete, es kaemen keine Knoepfe an, und schickte die naechste
-- Suche in die falsche Richtung.
--
-- ER STEHT HIER UND NICHT IN dispel_dry: dort laedt nur eine
-- Teilliste ohne Rahmen/Gruppe, und G.Aufbauen() baut nichts. Die
-- erste Fassung stand drueben und ist sofort rot geworden.
-------------------------------------------------
do
    local A = S.module and S.module.auren
    if type(A) == "table" and type(A.Kann) == "function" and A.Kann() then
        G.Aufbauen()
        wahr("13 DER ZAEHLER STEHT AUF NULL"
            .. " -- dann meldet der Bericht, es sei kein Aurenknopf"
            .. " gebaut worden, obwohl welche gebaut wurden",
            (A.gerufen or 0) > 0)

        local h = io.open(WURZEL .. "/Module/Auren.lua", "r")
        wahr("13 Module/Auren.lua nicht lesbar", h ~= nil)
        if h then
            local text = h:read("*a")
            h:close()
            local zaehl = text:find("M.gerufen = (M.gerufen or 0) + 1", 1, true)
            local finde = text:find("local eintrag = Finden(rahmen, kennung)",
                1, true)
            wahr("13 der Zaehler steht nicht in AusstattenJe",
                zaehl ~= nil and finde ~= nil)
            wahr("13 DER ZAEHLER STEHT HINTER DEM ERSTEN AUSSTIEG"
                .. " -- dann fehlen genau die Knoepfe, die Sana"
                .. " selbst verwirft",
                zaehl ~= nil and finde ~= nil and zaehl < finde)
        end
    end
end

print("---- dispelprobe_dry: " .. (fehler == 0 and "alles gut"
    or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
