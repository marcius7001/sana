--[[
Trockenlauf 0.6.0: Quellenregister, Aggroanzeige, Klassenfarbe.

Dieser Lauf prüft, was beim ZUSAMMENFUEHREN entstanden ist -- und das
ist der Teil, den keiner der Bauagenten prüfen konnte, weil er quer
über drei Dateien liegt:

  Rahmen/Indikator.lua   I.QuelleAnmelden, Rahmen über den ganzen
                         Knopf, Klassenfarbe als eigenes Feld,
                         I.Loesen räumt die Scheitelfarbe auf
  Kern/Vorlage.lua       V.QuellenNachziehen, und zwar VON SELBST
  Module/Aggro.lua       die Quelle "aggro"

Die erste Fassung dieses Laufs gab es nicht, und genau das ist
aufgefallen: fünf von sechs Mutationen an der Zusammenführung blieben
unentdeckt. Ein Teilsystem ohne eigene Prüfung ist ein Teilsystem auf
Verdacht.
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll)) end
end
local function wahr(t, ist) if not ist then melde(t) end end
local function laeuft(t, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then melde(t .. " wirft: " .. tostring(err)) end
    return ok
end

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

local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
              name = "Nolaf", klasse = "PRIEST", zeiger = {0, 0}, bedrohung = 3}
local S, u = Stube.Laden(WURZEL, AusToc("Sana.toc"), welt)

-- Die Bedrohungs-API gibt es in der Stube noch nicht; hier wird sie
-- genau so nachgestellt, wie Blizzards Doku sie beschreibt.
u.UnitThreatSituation = function(charakter, mob)
    if welt.bedrohungGeheim then return "GEHEIM" end
    return welt.bedrohung
end
u.UnitDetailedThreatSituation = function(charakter, mob)
    if welt.keineDetails then return end
    return welt.tankt, welt.bedrohung, 100, 100, 1000
end
u.GetThreatStatusColor = function(stufe) return 1, 0.5, 0, 1 end
u.C_Secrets.ShouldUnitThreatStateBeSecret = function()
    return welt.bedrohungGeheim and true or false
end
u.C_Secrets.ShouldUnitThreatValuesBeSecret = function()
    return welt.bedrohungGeheim and true or false
end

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

local I = S.rahmen.indikator
local V = S.kern.vorlage
local K = S.rahmen.knopf
local A = S.module.aggro

-------------------------------------------------
-- 1. Das Quellenregister
-------------------------------------------------
wahr("1 I.QuelleAnmelden fehlt", type(I.QuelleAnmelden) == "function")
local inListe = false
for _, q in ipairs(I.QUELLEN) do if q == "aggro" then inListe = true end end
wahr("1 aggro nicht in I.QUELLEN", inListe)
wahr("1 aggro nicht im Register", I.quellen and I.quellen["aggro"] ~= nil)
pruefe("1 Beispielwert fehlt", type(I.Beispiel("aggro")), "string")

-- Und in V.FELDER, sonst weist V.Setzen die Quelle ab.
local werte = nil
for _, f in ipairs(V.FELDER) do if f.name == "quelle" then werte = f.werte end end
local inFeldern = false
for _, w in ipairs(werte or {}) do if w == "aggro" then inFeldern = true end end
wahr("1 aggro nicht in V.FELDER -- V.Setzen wuerde sie abweisen", inFeldern)

-- Das muss OHNE Zutun von Sana.lua gehen: Module/Aggro.lua legt seinen
-- Vorgabe-Indikator in seinem EIGENEN PLAYER_LOGIN, und Lauscher feuern
-- in Anmeldereihenfolge -- also vor Sana.lua. Hängt der Abgleich an
-- Sana.lua, landet der Indikator mit quelle = "fest" in SanaDB.
local aggroE = V.Finden("gruppe", "aggro")
wahr("1 kein Aggro-Indikator in der Gruppenvorlage", aggroE ~= nil)
if aggroE then
    pruefe("1 Quelle des Vorgabe-Indikators", aggroE.quelle, "aggro")
    pruefe("1 Art des Vorgabe-Indikators", aggroE.art, "rahmen")
    pruefe("1 Breite soll 0 sein (ganzer Knopf)", aggroE.breite, 0)
end

-- Eine Quelle, die NICHT angemeldet ist, darf V.Setzen nicht annehmen.
local probe = V.Hinzufuegen("gruppe", {kennung = "probe", art = "text"})
if probe then
    pruefe("1 erfundene Quelle angenommen",
        V.Setzen("gruppe", probe.kennung, "quelle", "gibtsnicht"), false)
    pruefe("1 angemeldete Quelle abgewiesen",
        V.Setzen("gruppe", probe.kennung, "quelle", "aggro"), true)
    V.Entfernen("gruppe", probe.kennung)
end

-------------------------------------------------
-- 2. Der Rahmen umrandet den ganzen Knopf
--
-- Breite und Höhe 0 heißt bei einem Rahmen: um alles herum. Vorher
-- wurde daraus ein 12x12-Kästchen oben links -- das sieht nach einem
-- kaputten Indikator aus und war keiner.
-------------------------------------------------
local knopf = S.rahmen.gruppe.knoepfe[1]
wahr("2 kein Knopf", knopf ~= nil)
local aggroTeil = nil
for _, e in ipairs((knopf and knopf.teile.indikatoren) or {}) do
    if e.eintrag and e.eintrag.quelle == "aggro" then aggroTeil = e.teil end
end
wahr("2 kein Aggroteil am Knopf", aggroTeil ~= nil)
if aggroTeil and aggroTeil.region then
    -- Welcher Rahmen der Bezug ist, entscheidet Module/Indikatoren --
    -- gefordert ist nur, dass SetAllPoints gerufen und NICHT bemessen
    -- wurde.
    wahr("2 Rahmen umrandet nicht den ganzen Knopf",
        aggroTeil.region._alle ~= nil)
    wahr("2 Rahmen hat keine Kanten",
        type(aggroTeil.kanten) == "table" and aggroTeil.kanten[4] ~= nil)
end

-------------------------------------------------
-- 3. Die Quelle wird wirklich bedient
-------------------------------------------------
if aggroTeil and aggroTeil.kanten and aggroTeil.kanten[1] then
    local kante = aggroTeil.kanten[1]

    -- Lesbare Stufe 3, Vorgabe färbt ab 2 -> rot und sichtbar.
    welt.bedrohung, welt.bedrohungGeheim = 3, false
    kante._farbe = nil
    laeuft("3 Aggro auffrischen", K.Auffrischen, knopf, "aggro")
    wahr("3 Kante nicht gefärbt", type(kante._farbe) == "table")
    if type(kante._farbe) == "table" then
        pruefe("3 nicht rot", kante._farbe[1], 1)
        pruefe("3 nicht sichtbar", kante._farbe[4], 1)
    end

    -- Stufe 0 -> dieselbe Farbe, aber Alpha 0. KEIN Hide: SetShown
    -- nimmt von Addons keinen Geheimwert, zwei Wege wären doppelt.
    welt.bedrohung = 0
    laeuft("3 ohne Aggro auffrischen", K.Auffrischen, knopf, "aggro")
    if type(kante._farbe) == "table" then
        pruefe("3 ohne Aggro nicht durchsichtig", kante._farbe[4], 0)
    end

    -- Geheime Stufe -> der Maschinenweg. Darf nicht werfen, und die
    -- Scheitelfarbe muss gesetzt werden (die Maschine entscheidet).
    welt.bedrohungGeheim, welt.tankt = true, "GEHEIM"
    kante._vertex = nil
    laeuft("3 geheime Bedrohung auffrischen", K.Auffrischen, knopf, "aggro")
    wahr("3 Maschinenweg setzt keine Scheitelfarbe", kante._vertex ~= nil)
    welt.bedrohungGeheim, welt.bedrohung = false, 3
end

-------------------------------------------------
-- 3b. JE RAHMEN: Farbe und Schwelle gelten nur für IHREN Rahmen
--
-- Module/Aggro.lua hängt an keinem Knopf. Es liefert
-- Rahmen/Indikator.lua eine Füllfunktion, und die bekommt seit 0.7.1
-- den Rahmenschlüssel als VIERTEN Wert gereicht. Ohne diesen Weg
-- käme das Modul gar nicht an die Einstellung des richtigen Rahmens
-- -- und dann färbte der Spielerrahmen in der Farbe des
-- Gruppenrahmens, ohne dass es irgendwo auffällt.
--
-- Gemessen wird am gefüllten Teil, nicht an der Datenbank.
-------------------------------------------------
if aggroTeil and aggroTeil.kanten and aggroTeil.kanten[1] then
    local kante = aggroTeil.kanten[1]
    local Sp = S.kern.speicher
    local eA = Sp.Rahmenteil("gruppe", "aggro")
    local eB = Sp.Rahmenteil("spieler", "aggro")
    pruefe("3b zwei Rahmen teilen den Abschnitt aggro", eA == eB, false)

    -- DIE FARBE KOMMT SEIT 0.80.0 AUS DEM EINTRAG, nicht mehr aus dem
    -- Rahmenabschnitt. Verlangt: "der Navigationspunkt Aggroanzeige
    -- kann auch aufgelöst werden und in den Indikator integriert
    -- werden". Zwei Eintraege auf DEMSELBEN Rahmen, rot und blau --
    -- und im Abschnitt steht GRUEN, das niemand mehr lesen darf. Ohne
    -- das Gruen waere "kommt aus dem Eintrag" auch wahr, wenn der
    -- Abschnitt zufaellig dieselbe Farbe truege.
    -- ERST: DAS MODUL LEGT DIE FARBE NICHT WIEDER IN DEN ABSCHNITT.
    -- A.Einstellung fuellt ihn mit den Vorgaben des Moduls auf;
    -- stuende "farbe" noch darin, laege sie nach jedem Laden wieder
    -- da -- und Kern/Speicher truege sie beim naechsten Laden erneut
    -- in die Indikatoren (die Wanderung haengt am Schluessel). Die im
    -- Designer gewaehlte Farbe waere jedes Mal ueberschrieben.
    A.Einstellung("gruppe")
    A.Einstellung("spieler")
    pruefe("3b das Modul legt die Farbe wieder in den Abschnitt (Gruppe)",
        eA.farbe, nil)
    pruefe("3b das Modul legt die Farbe wieder in den Abschnitt (Spieler)",
        eB.farbe, nil)

    eA.farbe = {0, 1, 0, 1}
    eB.farbe = {0, 1, 0, 1}
    local rotE = {art = "rahmen", kennung = "a3b_rot", quelle = "aggro",
        aggroAbStufe = 2, farbe = {1, 0, 0, 1}}
    local blauE = {art = "rahmen", kennung = "a3b_blau", quelle = "aggro",
        aggroAbStufe = 2, farbe = {0, 0, 1, 1}}
    welt.bedrohung, welt.bedrohungGeheim = 3, false

    kante._farbe = nil
    laeuft("3b roten Eintrag füllen", A.Fuellen, aggroTeil, rotE, "player", "gruppe")
    if type(kante._farbe) == "table" then
        pruefe("3b der rote Eintrag ist nicht rot", kante._farbe[1], 1)
        pruefe("3b der rote Eintrag hat Blau", kante._farbe[3], 0)
        pruefe("3b DIE FARBE DES RAHMENABSCHNITTS WIRKT NOCH (Grün)",
            kante._farbe[2], 0)
    else
        melde("3b roter Eintrag nicht gefärbt")
    end

    kante._farbe = nil
    laeuft("3b blauen Eintrag füllen", A.Fuellen, aggroTeil, blauE, "player", "gruppe")
    if type(kante._farbe) == "table" then
        pruefe("3b der blaue Eintrag hat Rot -- Farbe des ersten",
            kante._farbe[1], 0)
        pruefe("3b der blaue Eintrag ist nicht blau", kante._farbe[3], 1)
    else
        melde("3b blauer Eintrag nicht gefärbt")
    end

    -- DER RAHMEN AENDERT NICHTS MEHR: derselbe Eintrag, anderer
    -- Rahmenschluessel, dieselbe Farbe.
    kante._farbe = nil
    laeuft("3b roten Eintrag am Spieler füllen", A.Fuellen, aggroTeil,
        rotE, "player", "spieler")
    if type(kante._farbe) == "table" then
        pruefe("3b derselbe Eintrag färbt am anderen Rahmen anders",
            kante._farbe[1], 1)
    end

    -- IN DER VORSCHAU (kein Charakter) dieselbe Farbe: der Designer
    -- zeigt, was das Feld "Farbe" sagt.
    kante._farbe = nil
    laeuft("3b Vorschau füllen", A.Fuellen, aggroTeil, blauE, nil, "gruppe")
    if type(kante._farbe) == "table" then
        pruefe("3b die Vorschau zeigt nicht die Farbe des Eintrags",
            kante._farbe[3], 1)
        pruefe("3b die Vorschau zeigt die Farbe des Abschnitts",
            kante._farbe[2], 0)
    else
        melde("3b Vorschau nicht gefärbt")
    end

    -- EIN EINTRAG OHNE FARBE bekommt das Rot der Vorgabe, nicht nichts.
    kante._farbe = nil
    laeuft("3b Eintrag ohne Farbe", A.Fuellen, aggroTeil,
        {art = "rahmen", kennung = "a3b_ohne", quelle = "aggro"}, "player", "gruppe")
    if type(kante._farbe) == "table" then
        pruefe("3b ohne Farbe nicht das Rot der Vorgabe", kante._farbe[1], 1)
        pruefe("3b ohne Farbe unsichtbar", kante._farbe[4], 1)
    else
        melde("3b Eintrag ohne Farbe nicht gefärbt")
    end

    -- UND DIE SCHWELLE -- SEIT 0.67.0 JE EINTRAG, NICHT JE RAHMEN.
    --
    -- Gefragt war: "werden auch einzelnen Stufen der Aggroübernahme
    -- mitgenommen". Die Stufen gab es, aber nur je Rahmen auf der
    -- Aggroseite; der Nutzer wollte sie im Designer. Damit gehoert
    -- die Schwelle in den EINTRAG, und zwei Einträge auf DEMSELBEN
    -- Rahmen muessen sich unterscheiden koennen -- das ist der ganze
    -- Gewinn: ein Rand ab Stufe 1 neben einem Balken ab Stufe 2.
    --
    -- GEMESSEN MIT ZWEI EINTRAEGEN UND EINEM RAHMEN, genau
    -- umgekehrt zu vorher. Die FARBE kommt seit 0.80.0 ebenfalls
    -- aus dem Eintrag -- das steht darüber.
    local hochE = {art = "rahmen", kennung = "a3b_hoch", quelle = "aggro",
        aggroAbStufe = 3}
    local niedrigE = {art = "rahmen", kennung = "a3b_tief", quelle = "aggro",
        aggroAbStufe = 2}
    welt.bedrohung = 2

    kante._farbe = nil
    laeuft("3b Eintrag mit hoher Schwelle", A.Fuellen, aggroTeil, hochE,
        "player", "gruppe")
    if type(kante._farbe) == "table" then
        pruefe("3b der Eintrag färbt trotz zu hoher Schwelle",
            kante._farbe[4], 0)
    end
    kante._farbe = nil
    laeuft("3b Eintrag mit passender Schwelle", A.Fuellen, aggroTeil,
        niedrigE, "player", "gruppe")
    if type(kante._farbe) == "table" then
        pruefe("3b der Eintrag färbt nicht, obwohl die Schwelle passt",
            kante._farbe[4], 1)
    end

    -- UND DIE STATUSFARBE EBENSO JE EINTRAG (0.67.0).
    --
    -- Sie ist die Antwort auf "wenn jemand ein hohes Aggropotential
    -- das es dann zum Beispiel gelbes Lauflicht kommt": Stufe 1 gelb,
    -- 2 orange, 3 rot. Ohne Haken bleibt es bei der eingestellten
    -- Aggrofarbe -- und DAS ist die Gegenrichtung, ohne die "gelb bei
    -- Stufe 1" auch wahr waere, wenn immer die Statusfarbe kaeme.
    do
        local echteStatus = u.GetThreatStatusColor
        u.GetThreatStatusColor = function(st)
            local f = {[1] = {1, 1, 0.47}, [2] = {1, 0.6, 0},
                       [3] = {1, 0, 0}}
            local c = f[st]
            if not c then return nil end
            return c[1], c[2], c[3]
        end

        local mitE = {art = "rahmen", kennung = "a3b_st", quelle = "aggro",
            aggroAbStufe = 1, aggroStatusFarbe = true}
        local ohneE = {art = "rahmen", kennung = "a3b_os", quelle = "aggro",
            aggroAbStufe = 1, aggroStatusFarbe = false}

        welt.bedrohung = 1
        kante._farbe = nil
        laeuft("3b Statusfarbe an", A.Fuellen, aggroTeil, mitE, "player",
            "gruppe")
        if type(kante._farbe) == "table" then
            pruefe("3b STUFE 1 IST NICHT GELB (rot)", kante._farbe[1], 1)
            pruefe("3b STUFE 1 IST NICHT GELB (gruen)", kante._farbe[2], 1)
        end

        welt.bedrohung = 3
        kante._farbe = nil
        laeuft("3b Statusfarbe Stufe 3", A.Fuellen, aggroTeil, mitE,
            "player", "gruppe")
        if type(kante._farbe) == "table" then
            pruefe("3b Stufe 3 ist nicht rot (gruen)", kante._farbe[2], 0)
        end

        -- OHNE HAKEN: die eingestellte Farbe, nicht die der Stufe.
        welt.bedrohung = 1
        kante._farbe = nil
        laeuft("3b Statusfarbe aus", A.Fuellen, aggroTeil, ohneE, "player",
            "gruppe")
        if type(kante._farbe) == "table" then
            wahr("3b ohne Haken kommt doch die Stufenfarbe",
                math.abs((kante._farbe[2] or 0) - 1) > 0.1)
        end

        u.GetThreatStatusColor = echteStatus
    end

    -- DIE GRENZEN DER STUFE UND IHRE VORGABE (0.67.0)
    --
    -- Beides war ungedeckt: Gegenproben auf die Klemmung und auf die
    -- Vorgabe 2 liefen STUMM.
    --
    -- DIE VORGABE IST DIE ALTE: eine bestehende Vorlage soll sich
    -- durch den Umzug der Einstellung nicht veraendern (Regel 9).
    -- Steht hier eine andere Zahl, faerben alte Vorlagen ploetzlich
    -- frueher oder spaeter.
    do
        local V3 = S.kern.vorlage
        local vorgabe = V3 and V3.NeuerEintrag and V3.NeuerEintrag("vorgabe")
        if type(vorgabe) == "table" then
            pruefe("3b die Vorgabe der Aggrostufe ist nicht 2",
                vorgabe.aggroAbStufe, 2)
            pruefe("3b die Statusfarbe ist nicht ab Werk aus",
                vorgabe.aggroStatusFarbe, false)
        end

        -- UND DIE GRENZEN HALTEN. Eine Stufe 0 oder 9 kommt aus einer
        -- alten Datei oder einem Tippfehler; geklemmt wird auf 1..3,
        -- weil UnitThreatSituation nichts anderes liefert.
        welt.bedrohung = 1
        local tief = {art = "rahmen", kennung = "a3b_g0", quelle = "aggro",
            aggroAbStufe = 0}
        kante._farbe = nil
        laeuft("3b Stufe 0", A.Fuellen, aggroTeil, tief, "player", "gruppe")
        if type(kante._farbe) == "table" then
            pruefe("3b Stufe 0 wird nicht auf 1 geklemmt",
                kante._farbe[4], 1)
        end

        welt.bedrohung = 3
        local hoch = {art = "rahmen", kennung = "a3b_g9", quelle = "aggro",
            aggroAbStufe = 9}
        kante._farbe = nil
        laeuft("3b Stufe 9", A.Fuellen, aggroTeil, hoch, "player", "gruppe")
        if type(kante._farbe) == "table" then
            pruefe("3b Stufe 9 wird nicht auf 3 geklemmt",
                kante._farbe[4], 1)
        end
    end

    -- Zurück auf die Vorgaben.
    eA.farbe, eB.farbe = nil, nil
    welt.bedrohung = 3
end

-------------------------------------------------
-- 3c. DERSELBE WEG, ABER GANZ: über K.Auffrischen
--
-- 3b ruft A.Fuellen selbst und prüft damit nur Module/Aggro.lua. Hier
-- läuft der Weg, den das Spiel nimmt:
--
--   K.Auffrischen(knopf, "aggro")
--     -> Module/Indikatoren.lua, Sieb auf die angemeldete Quelle
--     -> I.Fuellen(teil, eintrag, charakter, knopf.rahmen)
--     -> Module/Aggro.lua, Füllfunktion
--
-- Fällt irgendwo in dieser Kette der Rahmenschlüssel weg, färbt der
-- Spielerrahmen in der Farbe des Gruppenrahmens. Genau das war der
-- gemeldete Fehler, nur an einem anderen Modul.
--
-- Der Vorgabe-Indikator steht nur in der Gruppenvorlage; für diesen
-- Teil kommt einer in die Vorlage "spieler" dazu (seit 0.9.4 hat jeder
-- Rahmen seine eigene).
-------------------------------------------------
do
    local E = S.rahmen.charakter
    local spielerKnopf = E and E.rahmen and E.rahmen["spieler"]
        and E.rahmen["spieler"].knopf or nil
    if not spielerKnopf then
        melde("3c kein Spielerknopf -- nicht gemessen")
    else
        pruefe("3c Spielerknopf kennt seinen Rahmen", spielerKnopf.rahmen,
            "spieler")

        if not V.Finden("spieler", "aggro2") then
            wahr("3c Indikator nicht hinzuzufuegen",
                V.Hinzufuegen("spieler", {
                    kennung = "aggro2", art = "rahmen", quelle = "aggro",
                    anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
                    farbe = {1, 0.1, 0.1, 1}, ebene = "ueber", an = true,
                }) ~= nil)
        end
        laeuft("3c Indikatoren neu", S.module.indikatoren.Neu, spielerKnopf)

        local teilS, eintragS
        for _, e in ipairs(spielerKnopf.teile.indikatoren or {}) do
            if e.eintrag and e.eintrag.quelle == "aggro" then
                teilS, eintragS = e.teil, e.eintrag
            end
        end
        local teilG, eintragG
        for _, e in ipairs(knopf.teile.indikatoren or {}) do
            if e.eintrag and e.eintrag.quelle == "aggro" then
                teilG, eintragG = e.teil, e.eintrag
            end
        end

        if not (teilS and teilS.kanten and teilS.kanten[1]
            and teilG and teilG.kanten and teilG.kanten[1]) then
            melde("3c kein Aggroteil an beiden Knoepfen -- nicht gemessen")
        else
            -- UEBER V.Setzen, den Weg des Farbwaehlers im Designer
            -- (0.80.0): rot am Gruppenindikator, blau am Spieler.
            local farbeG, farbeS = eintragG.farbe, eintragS.farbe
            wahr("3c V.Setzen nimmt die Farbe der Gruppe nicht",
                V.Setzen("gruppe", eintragG.kennung, "farbe", {1, 0, 0, 1}))
            wahr("3c V.Setzen nimmt die Farbe des Spielers nicht",
                V.Setzen("spieler", eintragS.kennung, "farbe", {0, 0, 1, 1}))
            welt.bedrohung, welt.bedrohungGeheim = 3, false

            local kS, kG = teilS.kanten[1], teilG.kanten[1]
            kS._farbe, kG._farbe = nil, nil
            laeuft("3c Gruppenknopf auffrischen", K.Auffrischen, knopf, "aggro")
            laeuft("3c Spielerknopf auffrischen", K.Auffrischen, spielerKnopf,
                "aggro")

            if type(kG._farbe) == "table" then
                pruefe("3c Gruppenknopf nicht rot", kG._farbe[1], 1)
                pruefe("3c Gruppenknopf hat Blau", kG._farbe[3], 0)
            else
                melde("3c Gruppenknopf nicht gefärbt")
            end
            if type(kS._farbe) == "table" then
                pruefe("3c Spielerknopf trägt die Farbe des Gruppenindikators",
                    kS._farbe[1], 0)
                pruefe("3c Spielerknopf nicht blau", kS._farbe[3], 1)
            else
                melde("3c Spielerknopf nicht gefärbt")
            end

            V.Setzen("gruppe", eintragG.kennung, "farbe", farbeG)
            V.Setzen("spieler", eintragS.kennung, "farbe", farbeS)
        end
        V.Entfernen("spieler", "aggro2")
    end
end

-- Das Ereignis muss angemeldet sein, solange die Quelle benutzt wird.
local gemeldet = false
for _, f in ipairs(welt.rahmen or {}) do
    if f._ereignisse and f._ereignisse["UNIT_THREAT_SITUATION_UPDATE"] then
        gemeldet = true
    end
end
wahr("3 Bedrohungsereignis nicht angemeldet", gemeldet)
laeuft("3 Aggrobericht", A.Bericht)

-------------------------------------------------
-- 4. Klassenfarbe als eigenes Feld
--
-- Über die Quelle "klasse" könnte ein Textindikator nicht zugleich
-- den Namen zeigen und klassenfarben sein -- und genau das will ein
-- Heiler.
-------------------------------------------------
local namensE = V.Finden("gruppe", "name")
wahr("4 kein Namensindikator", namensE ~= nil)
if namensE then
    pruefe("4 klassenfarbe ist kein Feld",
        V.Setzen("gruppe", "name", "klassenfarbe", true), true)
    laeuft("4 mit Klassenfarbe auffrischen", K.Auffrischen, knopf, "indikatoren")
    local nt = nil
    for _, e in ipairs(knopf.teile.indikatoren or {}) do
        if e.eintrag and e.eintrag.quelle == "name" then nt = e.teil end
    end
    if nt and nt.region then
        -- Der NAME muss dastehen UND die Farbe muss die der Klasse
        -- sein. Druide ist deutlich orange -- an Weiß wäre nicht zu
        -- erkennen, ob überhaupt gefärbt wurde.
        pruefe("4 Name verloren", nt.region._text, "Nolaf")
        local f = nt.region._textFarbe
        wahr("4 keine Textfarbe gesetzt", type(f) == "table")
        if type(f) == "table" then
            pruefe("4 nicht in Klassenfarbe (Priester weiß)", f[2], 1)
        end
    end

    -- Jetzt mit einer Klasse, deren Farbe sich von Weiß unterscheidet.
    welt.klasse = "DRUID"
    laeuft("4 Klasse wechseln", K.Auffrischen, knopf, "indikatoren")
    for _, e in ipairs(knopf.teile.indikatoren or {}) do
        if e.eintrag and e.eintrag.quelle == "name" then nt = e.teil end
    end
    if nt and nt.region and type(nt.region._textFarbe) == "table" then
        -- 124/255 und nicht 0,49: der Client hält die Klassenfarbe
        -- als 0-255-Wert, und eine Abschrift auf zwei Stellen lag
        -- 0,004 daneben (0.48.1). FF7C0A ist das Orange des Druiden.
        pruefe("4 Klassenfarbe wirkt nicht", nt.region._textFarbe[2],
            124/255)
        pruefe("4 Name trotz Klassenfarbe verloren", nt.region._text, "Nolaf")
    else
        melde("4 keine Textfarbe nach dem Klassenwechsel")
    end
    welt.klasse = "PRIEST"
    V.Setzen("gruppe", "name", "klassenfarbe", false)
end

-------------------------------------------------
-- 5. I.Loesen räumt die Scheitelfarbe auf
--
-- Ein Teil, das der Maschinenweg auf Alpha 0 gesetzt hat, geht sonst so
-- in den Vorrat -- und bleibt bei der nächsten Verwendung unsichtbar.
-- Ein Fehler, der wie "Indikator fehlt" aussieht und sich nur im
-- Vorrat erklären lässt.
-------------------------------------------------
do
    local eltern = u.CreateFrame("Frame", nil, u.UIParent)
    -- Ein SYMBOL, nicht ein Kasten: dort trägt teil.region die Farbe
    -- selbst. Beim Kasten tut es teil.flaeche, und dann bliebe
    -- unbemerkt, wenn I.Loesen die Region vergisst.
    local eintrag = {kennung = "p", art = "symbol", quelle = "fest",
                     anker = "CENTER", x = 0, y = 0, breite = 10, hoehe = 10,
                     farbe = {1, 1, 1, 1}, ebene = "ueber", an = true}
    local teil = I.Anlegen(eltern, eintrag)
    wahr("5 kein Teil angelegt", teil ~= nil)
    if teil then
        local ziel = teil.region
        wahr("5 kein Ziel", ziel ~= nil)
        ziel:SetVertexColor(1, 1, 1, 0)      -- wie der Maschinenweg
        I.Loesen(teil)
        wahr("5 Scheitelfarbe nicht zurückgesetzt",
            type(ziel._vertex) == "table" and ziel._vertex[4] == 1)
        pruefe("5 Maschinenmerker nicht gelöscht", teil.maschine, nil)
    end
end

-------------------------------------------------
-- 6. Ein gelöschter Vorgabe-Indikator bleibt gelöscht
--
-- Dieselbe Regel wie bei den Vorlagenvorgaben: "nur beim ersten Mal"
-- lässt sich mit einem Auffüllen nicht ausdrücken, nur mit einem
-- Merker. Ohne ihn bekäme der Nutzer den Aggrorahmen bei jedem
-- Anmelden zurück, und zwar für immer.
-------------------------------------------------
pruefe("6 Vorgabe-Indikator fehlt", V.Finden("gruppe", "aggro") ~= nil, true)
V.Entfernen("gruppe", "aggro")
pruefe("6 nicht entfernt", V.Finden("gruppe", "aggro"), nil)
laeuft("6 VorgabeLegen erneut", A.VorgabeLegen)
pruefe("6 gelöschter Indikator ist zurueckgekommen",
    V.Finden("gruppe", "aggro"), nil)

-------------------------------------------------
-- 7. M.Anwenden: der Weg zur Wirksamkeit gehört zum Modul
--
-- Bis 0.7.0 stand er in Oberflaeche/Modulseiten.lua -- drei Zeilen,
-- die K.AlleAuffrischen("aggro") rufen. Dann steht der Weg, auf dem
-- die Aggrofarbe wirksam wird, in der Oberfläche, und wer hier etwas
-- ändert, muss davon wissen.
--
-- Gemessen wird am Sieb: K.Auffrischen muss mit genau "aggro" laufen.
-- Ein anderer Name käme durch das "was"-Sieb von
-- Module/Indikatoren.lua nicht hindurch, und der Fehlschlag wäre
-- stumm -- der Haken liesse sich setzen und nichts geschähe.
-------------------------------------------------
wahr("7 M.Anwenden fehlt", type(A.Anwenden) == "function")

local echtAuffrischen = K.Auffrischen
local gesehen = {}
K.Auffrischen = function(knopf2, was)
    gesehen[#gesehen + 1] = was
    return echtAuffrischen(knopf2, was)
end
local ok7 = A.Anwenden()
K.Auffrischen = echtAuffrischen

pruefe("7 Anwenden meldet keinen Erfolg", ok7, true)
wahr("7 kein Auffrischen ausgelöst", #gesehen > 0)
for _, was in ipairs(gesehen) do
    pruefe("7 falscher Siebname", was, "aggro")
end

-- Ohne K.AlleAuffrischen muss es false melden, nicht werfen: auf einem
-- Client, auf dem Rahmen/Knopf.lua nicht geladen ist, soll die Seite
-- es sagen können.
local echtAlle = K.AlleAuffrischen
K.AlleAuffrischen = nil
pruefe("7 ohne AlleAuffrischen nicht false", A.Anwenden(), false)
K.AlleAuffrischen = echtAlle

-------------------------------------------------
-- 8. DIE ANIMATION (0.66.0)
--
-- Verlangt: "fuer den Aggroindikator moechte ich Animationen in der
-- Flaeche einstellen koennen zum einen ein blinken und zum anderen
-- der pulsierende Effekt den wir im Vorgänger eingebaut mit der
-- Moeglichkeit Animationen auch zu drehen damit sie auch vertikal
-- laufen koennen".
--
-- DIE KENNZAHLEN SIND DIE DES VORGÄNGERS (Indicators/Built-in.lua,
-- "aggro blink"), und sie stehen HIER NOCH EINMAL -- das ist kein
-- Abschreiben, sondern der Zweck: eine Pruefung, die ihre Erwartung
-- aus dem Prueflung holt, ist immer gruen. Wer die Tabelle in
-- Module/Aggro verstellt, soll hier anschlagen.
--
--     blinken:    bis 0    . REPEAT . NONE   . 0,5 s
--     pulsieren:  bis 0,15 . BOUNCE . IN_OUT . 0,6 s
--
-- DER UNTERSCHIED ZWISCHEN BEIDEN IST DER GANZE WITZ: es ist
-- DIESELBE Animation mit drei anderen Werten. Darum wird er auch so
-- geprueft -- Feld fuer Feld gegeneinander, nicht jede fuer sich.
-------------------------------------------------
do
    -- "nahe" gibt es in dieser Datei nicht; gerechnet wird hier.
    local function nahe(titel, ist, soll, luft)
        if type(ist) ~= "number" or type(soll) ~= "number" then
            melde(titel .. " -> " .. tostring(ist))
            return
        end
        if math.abs(ist - soll) > (luft or 0.001) then
            melde(titel .. " -> " .. tostring(ist)
                .. ", erwartet " .. tostring(soll))
        end
    end

    local I8 = S.rahmen.indikator
    local A8 = S.module.aggro
    wahr("8 kein Indikatormodul", type(I8) == "table")
    wahr("8 kein Aggromodul", type(A8) == "table")

    local hal = u.CreateFrame("Frame", nil, u.UIParent)
    S.kern.pixel.Groesse(hal, 198, 79)

    local function Teil(effekt, tempo, gleich, b, h)
        local e = {art = "kasten", kennung = "a8", quelle = "aggro",
            anker = "TOPLEFT", x = 0, y = 0, breite = b or 60,
            hoehe = h or 20, ebene = "flaeche", an = true,
            aggroEffekt = effekt, aggroTempo = tempo,
            aggroGleichtakt = gleich}
        return I8.Vorschau(hal, e, hal, "gruppe"), e
    end

    -- a) AUS HEISST AUS, und ein unbekannter Name auch. Wer sich
    -- vertippt, soll nichts sehen und nicht etwas Falsches.
    for _, name in ipairs({"aus", "quatsch", nil}) do
        local t = Teil(name, 100, true)
        local g = t and t.sanaAggroAnim
        local l = t and t.sanaAggroLauf
        wahr("8a '" .. tostring(name) .. "' laesst etwas laufen",
            not ((g and g._laeuft) or (l and l._laeuft)))
        if t then I8.Loesen(t) end
    end

    -- b) BLINKEN UND PULSIEREN: dieselbe Animation, drei Werte anders.
    -- DIE WERTE WERDEN GEMERKT, NICHT DIE OBJEKTE. Beim ersten
    -- Versuch stand hier "local aB = tB.sanaAggroAlpha", und die drei
    -- Vergleiche unten schlugen an: nach I.Loesen geht das Teil in
    -- den Vorrat, der naechste Vorschau-Ruf holt DASSELBE zurueck,
    -- und aB zeigte dann auf dieselbe Animation mit den neuen
    -- Werten. Ein Beleg mehr dafuer, dass 8f recht hat -- die Gruppe
    -- wird wiederverwendet.
    local function Merken(name)
        local t = Teil(name, 100, true)
        local a = t and t.sanaAggroAlpha
        local g = t and t.sanaAggroAnim
        local raus = nil
        if type(a) == "table" then
            raus = {nach = a._nach, von = a._von, dauer = a._dauer,
                    glatt = a._glatt, schleife = g and g._schleife}
        end
        if t then I8.Loesen(t) end
        return raus, t
    end

    local tB = Teil("blinken", 100, true)
    local aB = tB and tB.sanaAggroAlpha
    local gB = tB and tB.sanaAggroAnim
    wahr("8b Blinken legt keine Alphaanimation an", type(aB) == "table")
    if type(aB) == "table" then
        nahe("8b Blinken geht nicht bis 0", aB._nach, 0, 0.001)
        pruefe("8b Blinken laeuft nicht REPEAT", gB._schleife, "REPEAT")
        pruefe("8b Blinken ist nicht hart", aB._glatt, "NONE")
        nahe("8b Blinken dauert nicht 0,5 s", aB._dauer, 0.5, 0.001)
        nahe("8b Blinken faengt nicht bei voller Deckung an",
            aB._von, 1, 0.001)
    end
    if tB then I8.Loesen(tB) end

    local tP = Teil("pulsieren", 100, true)
    local aP = tP and tP.sanaAggroAlpha
    local gP = tP and tP.sanaAggroAnim
    wahr("8b Pulsieren legt keine Alphaanimation an", type(aP) == "table")
    if type(aP) == "table" then
        nahe("8b Pulsieren geht nicht bis 0,15", aP._nach, 0.15, 0.001)
        pruefe("8b Pulsieren laeuft nicht BOUNCE", gP._schleife, "BOUNCE")
        pruefe("8b Pulsieren ist nicht weich", aP._glatt, "IN_OUT")
        nahe("8b Pulsieren dauert nicht 0,6 s", aP._dauer, 0.6, 0.001)
    end
    if tP then I8.Loesen(tP) end

    -- UND SIE UNTERSCHEIDEN SICH WIRKLICH. Ohne diese drei Zeilen
    -- waeren beide Bloecke oben auch gruen, wenn die Tabelle zweimal
    -- dasselbe enthielte -- und dann waere "pulsieren" nur ein
    -- zweiter Name fuer "blinken".
    local mB, mP = Merken("blinken"), Merken("pulsieren")
    wahr("8b die Werte lassen sich nicht merken",
        type(mB) == "table" and type(mP) == "table")
    if type(mB) == "table" and type(mP) == "table" then
        wahr("8b Blinken und Pulsieren enden gleich",
            math.abs((mB.nach or 0) - (mP.nach or 0)) > 0.01)
        wahr("8b Blinken und Pulsieren schleifen gleich",
            mB.schleife ~= mP.schleife)
        wahr("8b Blinken und Pulsieren glaetten gleich",
            mB.glatt ~= mP.glatt)
    end

    -- c) DAS LAUFLICHT, waagerecht und senkrecht.
    --
    -- GEMESSEN WIRD DER WEG und nicht nur "es laeuft etwas": die
    -- erste Fassung legte auf einem flachen Kasten ein senkrechtes
    -- Licht an, das so dick war wie die ganze Strecke -- dy war 0,
    -- die Animation bewegte sich nicht, und "laeuft" war trotzdem
    -- wahr.
    local tW = Teil("lauflicht", 100, true, 60, 20)
    local wW = tW and tW.sanaAggroWeg
    wahr("8c Lauflicht legt keine Translation an", type(wW) == "table")
    if type(wW) == "table" then
        wahr("8c das waagerechte Licht hat keinen Weg",
            type(wW._dx) == "number" and wW._dx > 1)
        nahe("8c das waagerechte Licht laeuft auch senkrecht",
            wW._dy, 0, 0.001)
        -- "ist sichtbar" ALLEIN SAGT NICHTS: eine frisch erzeugte
        -- Textur ist in WoW wie in der Stube schon sichtbar. Eine
        -- Gegenprobe, die das Show() wegnahm, lief darum STUMM.
        -- Gemessen wird deshalb der WECHSEL -- und zwar an DEMSELBEN
        -- Teil, ohne zu loesen.
        local eW = {art = "kasten", kennung = "a8c", quelle = "aggro",
            anker = "TOPLEFT", x = 0, y = 0, breite = 60, hoehe = 20,
            ebene = "flaeche", an = true, aggroTempo = 100}
        eW.aggroEffekt = "blinken"
        A8.Fuellen(tW, eW, nil, "gruppe")
        wahr("8c beim Blinken bleibt das Auge stehen",
            not (tW.sanaAggroAuge and tW.sanaAggroAuge._gezeigt))
        eW.aggroEffekt = "lauflicht"
        A8.Fuellen(tW, eW, nil, "gruppe")
        wahr("8c das Auge kommt beim Lauflicht nicht zurueck",
            tW.sanaAggroAuge and tW.sanaAggroAuge._gezeigt)
    end
    if tW then I8.Loesen(tW) end

    local tS = Teil("lauflichtSenkrecht", 100, true, 60, 20)
    local wS = tS and tS.sanaAggroWeg
    wahr("8c Lauflicht senkrecht legt keine Translation an",
        type(wS) == "table")
    if type(wS) == "table" then
        wahr("8c DAS SENKRECHTE LICHT HAT KEINEN WEG",
            type(wS._dy) == "number" and math.abs(wS._dy) > 1)
        nahe("8c das senkrechte Licht laeuft auch waagerecht",
            wS._dx, 0, 0.001)
    end
    if tS then I8.Loesen(tS) end

    -- UND AUCH AUF EINEM HOHEN SCHMALEN KASTEN, wo es umgekehrt
    -- liegt. Ein Seitenverhaeltnis beweist nichts.
    local tH = Teil("lauflicht", 100, true, 20, 60)
    local wH = tH and tH.sanaAggroWeg
    if type(wH) == "table" then
        wahr("8c das waagerechte Licht hat auf einem schmalen Kasten"
            .. " keinen Weg",
            type(wH._dx) == "number" and wH._dx > 1)
    end
    if tH then I8.Loesen(tH) end

    -- d) DAS TEMPO TEILT DIE DAUER, und es wird geklemmt.
    local function Dauer(tempo)
        local t = Teil("pulsieren", tempo, true)
        local d = t and t.sanaAggroAlpha and t.sanaAggroAlpha._dauer
        if t then I8.Loesen(t) end
        return d
    end
    nahe("8d 200 Prozent halbiert die Dauer nicht", Dauer(200), 0.3, 0.001)
    nahe("8d 50 Prozent verdoppelt die Dauer nicht", Dauer(50), 1.2, 0.001)
    nahe("8d ein Tempo unter 25 wird nicht geklemmt", Dauer(5),
        Dauer(25), 0.001)
    nahe("8d ein Tempo ueber 300 wird nicht geklemmt", Dauer(999),
        Dauer(300), 0.001)

    -- e) UND NACH DEM LOESEN LAEUFT NICHTS WEITER.
    --
    -- DAS IST DIE VORRATSFALLE. Ein Teil geht nach I.Loesen zurueck in
    -- den Vorrat; eine laufende Animation liefe dort WEITER, und beim
    -- naechsten Gebrauch blinkte ein Textindikator. Darum meldet
    -- Module/Aggro ein "loesen" an.
    for _, name in ipairs({"blinken", "pulsieren", "lauflicht",
                           "lauflichtSenkrecht"}) do
        local t = Teil(name, 100, true)
        I8.Loesen(t)
        local g = t.sanaAggroAnim
        local l = t.sanaAggroLauf
        wahr("8e " .. name .. " laeuft nach dem Loesen weiter",
            not ((g and g._laeuft) or (l and l._laeuft)))
        -- UND DIE DECKKRAFT IST ZURUECK. Eine bei 0,15 angehaltene
        -- Animation liesse das Teil sonst blass im Vorrat liegen.
        nahe("8e " .. name .. " laesst das Teil blass zurueck",
            t.region._alpha or 1, 1, 0.001)
        if name:match("^lauflicht") then
            wahr("8e " .. name .. " laesst das Auge stehen",
                not (t.sanaAggroAuge and t.sanaAggroAuge._gezeigt))
        end
    end

    -- f) DIE GRUPPE WIRD NEU GESTELLT, NICHT NEU GEBAUT.
    --
    -- In WoW laesst sich eine Animationsgruppe nicht loeschen. Wer
    -- bei jedem Fuellen eine neue anlegt, haeuft sie an -- und das
    -- sieht man erst nach Stunden im Kampf. Gemessen an der
    -- IDENTITAET, nicht an der Zahl.
    do
        local e = {art = "kasten", kennung = "a8f", quelle = "aggro",
            anker = "TOPLEFT", x = 0, y = 0, breite = 60, hoehe = 20,
            ebene = "flaeche", an = true, aggroEffekt = "blinken",
            aggroTempo = 100}
        local t = I8.Vorschau(hal, e, hal, "gruppe")
        local erste = t and t.sanaAggroAnim
        wahr("8f keine Gruppe beim ersten Mal", erste ~= nil)
        -- Noch einmal fuellen, ohne zu loesen.
        A8.Fuellen(t, e, nil, "gruppe")
        wahr("8f die Gruppe wird bei jedem Fuellen neu gebaut",
            t.sanaAggroAnim == erste)
        -- Und auch beim Wechsel der Art.
        e.aggroEffekt = "pulsieren"
        A8.Fuellen(t, e, nil, "gruppe")
        wahr("8f der Artwechsel baut eine neue Gruppe",
            t.sanaAggroAnim == erste)
        if t then I8.Loesen(t) end
    end
end

-------------------------------------------------
-- 9. ZWEI FEHLER, DIE ERST IM SPIEL AUFFIELEN (0.66.1)
--
-- Gemeldet: "die Aggroanimation scheint nicht ordentlich zu laufen,
-- im kampf keine Animation ausserhalb des Kampf laeuft die Animation
-- zwar aber da sollte ich gar nichts sehen..."
--
-- Zwei verschiedene Fehler, die zusammen genau dieses Bild ergaben.
-------------------------------------------------
do
    local function nahe(titel, ist, soll, luft)
        if type(ist) ~= "number" or type(soll) ~= "number" then
            melde(titel .. " -> " .. tostring(ist))
            return
        end
        if math.abs(ist - soll) > (luft or 0.001) then
            melde(titel .. " -> " .. tostring(ist))
        end
    end

    local I9 = S.rahmen.indikator
    local A9 = S.module.aggro
    local hal = u.CreateFrame("Frame", nil, u.UIParent)
    S.kern.pixel.Groesse(hal, 198, 79)

    local function Neu(effekt)
        local e = {art = "kasten", kennung = "a9", quelle = "aggro",
            anker = "TOPLEFT", x = 0, y = 0, breite = 60, hoehe = 20,
            ebene = "flaeche", an = true, aggroEffekt = effekt,
            aggroTempo = 100, aggroGleichtakt = true}
        return I9.Vorschau(hal, e, hal, "gruppe"), e
    end

    -- a) IM KAMPF LIEF SIE NICHT, WEIL SIE STAENDIG NEU STARTETE.
    --
    -- Fuellen laeuft bei JEDEM Bedrohungsereignis. AnimationStellen
    -- hielt die Animation jedes Mal an und startete sie neu -- im
    -- Kampf feuern die Ereignisse laufend, also sprang sie staendig
    -- auf ihren Anfang zurueck und stand praktisch still. Ausserhalb
    -- des Kampfes kommt kaum ein Ereignis, darum sah es aus, als
    -- liefe sie nur dort.
    --
    -- GEMESSEN AN DER ZAHL DER STARTS, nicht daran, ob sie laeuft:
    -- "laeuft" war die ganze Zeit wahr.
    do
        local t, e = Neu("pulsieren")
        local g = t and t.sanaAggroAnim
        wahr("9a keine Gruppe", type(g) == "table")
        if type(g) == "table" then
            local vorher = g._gespielt
            for _ = 1, 5 do A9.Fuellen(t, e, "player", "gruppe") end
            pruefe("9a DIE ANIMATION STARTET BEI JEDEM FUELLEN NEU",
                g._gespielt, vorher)
            pruefe("9a die Animation wird bei jedem Fuellen angehalten",
                g._angehalten, 0)
            -- UND SIE LAEUFT DANACH NOCH. Ohne diese Zeile waere
            -- "startet nicht neu" auch wahr, wenn sie gar nicht liefe.
            wahr("9a die Animation laeuft nach dem Fuellen nicht mehr",
                g._laeuft)
        end

        -- ABER EINE ECHTE AENDERUNG GREIFT WEITER. Ohne das waere der
        -- Merker eine Sperre statt einer Ersparnis.
        if type(g) == "table" then
            local vorher = g._gespielt
            e.aggroEffekt = "blinken"
            A9.Fuellen(t, e, "player", "gruppe")
            wahr("9a ein Artwechsel stellt die Animation nicht um",
                g._gespielt > vorher)
            vorher = g._gespielt
            e.aggroTempo = 250
            A9.Fuellen(t, e, "player", "gruppe")
            wahr("9a ein Tempowechsel stellt die Animation nicht um",
                g._gespielt > vorher)
            vorher = g._gespielt
            e.aggroGleichtakt = false
            A9.Fuellen(t, e, "player", "gruppe")
            wahr("9a ein Gleichtaktwechsel stellt die Animation nicht um",
                g._gespielt > vorher)
        end
        if t then I9.Loesen(t) end
    end

    -- UND NACH DEM LOESEN FAENGT SIE WIEDER AN. Der Merker muss
    -- zurueckgesetzt werden, sonst haelt AnimationStellen das Teil
    -- beim naechsten Mal fuer "laeuft schon" und startet nie wieder.
    do
        local t, e = Neu("pulsieren")
        local g = t and t.sanaAggroAnim
        local vorher = g and g._gespielt or 0
        I9.Loesen(t)
        local t2 = I9.Vorschau(hal, e, hal, "gruppe")
        local g2 = t2 and t2.sanaAggroAnim
        wahr("9a NACH DEM LOESEN STARTET DIE ANIMATION NICHT WIEDER",
            type(g2) == "table" and g2._laeuft
            and g2._gespielt > vorher)
        if t2 then I9.Loesen(t2) end
    end

    -- UND DER MERKER IST DANACH WIRKLICH LEER.
    --
    -- Das ist eine eigene Behauptung, weil es eine eigene Zusage ist:
    -- die Zeile darueber faengt den Fall heute auch OHNE sie, denn
    -- AnimationLoesen haelt die Gruppe an und IsPlaying ist dann
    -- falsch. Eine Gegenprobe auf das Zuruecksetzen lief darum STUMM.
    -- Gemessen wird deshalb direkt am Merker: zwei Riegel vor
    -- demselben Tor sind erlaubt, solange beide gedeckt sind -- ein
    -- ungedeckter waere toter Code.
    do
        local t = Neu("pulsieren")
        wahr("9a der Merker steht nach dem Stellen nicht",
            t.sanaAggroStand ~= nil)
        I9.Loesen(t)
        pruefe("9a der Merker bleibt nach dem Loesen stehen",
            t.sanaAggroStand, nil)
    end

    -- UND JedeRegion NIMMT DAS AUGE WIRKLICH MIT.
    --
    -- Region gibt es auf Platz 5 heraus -- aber die Schleife in
    -- JedeRegion muss auch bis 5 laufen. Eine Gegenprobe, die sie auf
    -- 4 zurueckdrehte, lief STUMM: gemessen war nur Region, nicht die
    -- Schleife. Gefahren wird sie hier ueber einen Ruf, den jede
    -- Region beantwortet.
    do
        local t = Neu("lauflicht")
        local auge = t and t.sanaAggroAuge
        if type(auge) == "table" and type(A9.JedeRegion) == "function" then
            -- AM ERGEBNIS GEMESSEN, nicht am Mitschreiber: die
            -- Attrappe fuehrt nicht jede Methode in _rufe, und eine
            -- Behauptung ueber eine Liste, die es nicht gibt, ist
            -- immer falsch. SetAlpha hinterlaesst _alpha -- das ist
            -- das, was im Spiel zaehlt.
            -- GEMESSEN AN DEN ZWEI HAELFTEN, seit 0.66.2: das Auge
            -- ist jetzt ein FRAME (so macht es der Vorgänger, und nur so
            -- bewegt es sich), die Farbe tragen seine zwei Texturen.
            local links = t.sanaAggroLinks
            local rechts = t.sanaAggroRechts
            wahr("9b dem Auge fehlen die zwei Haelften",
                type(links) == "table" and type(rechts) == "table")
            if type(links) == "table" and type(rechts) == "table" then
                links._alpha, rechts._alpha = nil, nil
                A9.JedeRegion(t, "SetAlpha", 0.5)
                nahe("9b JedeRegion laesst die linke Haelfte aus",
                    links._alpha, 0.5)
                nahe("9b JedeRegion laesst die rechte Haelfte aus",
                    rechts._alpha, 0.5)
            end
        end
        if t then I9.Loesen(t) end
    end

    -- UND DIE MASSE WERDEN OHNE NEUSTART NACHGEZOGEN.
    --
    -- Aendert sich die Groesse des Knopfes, muss der Weg des
    -- Lauflichts mitwachsen -- die Animation soll dabei aber
    -- WEITERLAUFEN. Eine Gegenprobe auf das Nachmessen lief STUMM,
    -- weil kein Lauf die Groesse aenderte, waehrend sie lief.
    do
        local t, e = Neu("lauflicht")
        local weg = t and t.sanaAggroWeg
        local g = t and t.sanaAggroLauf
        if type(weg) == "table" and type(g) == "table" then
            -- EINMAL LEER FUELLEN, damit alles eingeschwungen ist:
            -- das Teil kommt aus dem Vorrat und bringt den Stand des
            -- vorigen Abschnitts mit. Ohne diese Zeile misst der
            -- Vergleich unten den Start, der zu DIESEM Abschnitt
            -- gehoert, und nicht den, der nicht kommen soll.
            A9.Fuellen(t, e, "player", "gruppe")
            local vorher = weg._dx
            local gespielt = g._gespielt
            S.kern.pixel.Groesse(t.region, 120, 20)
            A9.Fuellen(t, e, "player", "gruppe")
            wahr("9b DER WEG WAECHST NICHT MIT DEM KNOPF",
                type(weg._dx) == "number" and type(vorher) == "number"
                and weg._dx > vorher + 1)
            -- UND SIE LAEUFT DURCH: ein Neustart waere genau der
            -- Fehler, den 9a behoben hat.
            pruefe("9b das Nachmessen startet die Animation neu",
                g._gespielt, gespielt)
        end
        if t then I9.Loesen(t) end
    end

    -- c) DAS LAUFLICHT IST GEBAUT WIE IM VORGÄNGER (0.66.2)
    --
    -- Gemeldet: "Pulsieren geht das Lauflicht leider noch nicht, das
    -- ist einfach nur ein Balken ohne Animation, muesstest du doch
    -- aus dem Vorgänger eins zu eins uebernehmen koennen".
    --
    -- Beides stimmte, und beides hat eine eigene Ursache. Die zwei
    -- Behauptungen hier sind genau diese zwei Ursachen -- ohne sie
    -- liefen die Gegenproben darauf STUMM.
    do
        local t, e = Neu("lauflicht")
        local auge = t and t.sanaAggroAuge
        local g = t and t.sanaAggroLauf
        local weg = t and t.sanaAggroWeg

        -- ES BEWEGTE SICH NICHT, weil die Gruppe an der REGION hing
        -- und ueber SetTarget auf eine Textur zielte. Der Vorgänger haengt
        -- sie an das AUGE und setzt gar kein Ziel -- eine Translation
        -- ohne Target bewegt ihren Besitzer
        -- (Indicators/Built-in.lua:2273-2276).
        wahr("9c DIE LAUFGRUPPE GEHOERT NICHT DEM AUGE",
            type(g) == "table" and type(auge) == "table"
            and g._besitzer == auge)
        -- UND SIE GEHOERT NICHT DER REGION. Der Instrumentbeleg: ohne
        -- ihn waere die Zeile darueber auch wahr, wenn _besitzer gar
        -- nicht gefuehrt wuerde.
        wahr("9c die Laufgruppe gehoert der Region",
            type(g) == "table" and g._besitzer ~= t.region)
        wahr("9c das Auge ist keine eigene Flaeche",
            type(auge) == "table" and type(auge.CreateTexture) == "function")

        -- DER GRUND WIRD ABGEDUNKELT, wie im Vorgänger: ein helles Licht
        -- auf einer ebenso hellen Flaeche waere nicht zu sehen.
        local fl = t.flaeche and t.flaeche._farbe
        wahr("9c der Grund hat keine Farbe", type(fl) == "table")
        if type(fl) == "table" then
            local hell = fl[1] + fl[2] + fl[3]
            wahr("9c DER GRUND UNTER DEM LAUFLICHT IST NICHT"
                .. " ABGEDUNKELT (" .. string.format("%.2f", hell) .. ")",
                hell < 0.5)
        end
        if t then I9.Loesen(t) end

        -- UND BEIM BLINKEN BLEIBT ER HELL. Ohne diese Zeile waere
        -- "abgedunkelt" auch wahr, wenn immer abgedunkelt wuerde --
        -- und dann saehe ein blinkender Rahmen stumpf aus.
        local tB, eB = Neu("blinken")
        local flB = tB.flaeche and tB.flaeche._farbe
        if type(flB) == "table" then
            wahr("9c der Grund wird auch beim Blinken abgedunkelt",
                (flB[1] + flB[2] + flB[3]) > 0.5)
        end
        if tB then I9.Loesen(tB) end

        -- UND SENKRECHT LAEUFT DER VERLAUF SENKRECHT. Die waagerechte
        -- Achse wird in 9b geprueft; ohne diese Zeile waere eine
        -- Fassung gruen, die immer HORIZONTAL nimmt -- man saehe dann
        -- eine Kante statt eines Gleitens.
        local tV, eV = Neu("lauflichtSenkrecht")
        local gv = tV.sanaAggroLinks and tV.sanaAggroLinks._gradient
        wahr("9c das senkrechte Auge hat keinen Verlauf",
            type(gv) == "table")
        if type(gv) == "table" then
            pruefe("9c DER SENKRECHTE VERLAUF LAEUFT WAAGERECHT",
                gv[1], "VERTICAL")
        end
        if tV then I9.Loesen(tV) end
    end

    -- b) AUSSERHALB DES KAMPFES LIEF SIE, OBWOHL NICHTS ANLAG.
    --
    -- Das Auge des Lauflichts ist eine eigene Textur, die dieses
    -- Modul anlegt -- I.Faerben kennt sie nicht. Sie war darum immer
    -- sichtbar und lief, auch wenn gar kein Aggro vorlag. Jetzt
    -- faerbt Faerben sie mit, und Region gibt sie auf Platz 5 heraus,
    -- damit auch der MASCHINENWEG sie erfasst -- der muss im Kampf
    -- ohne Lesen auskommen, eine eigene Weiche "zeige das Auge, wenn
    -- Aggro" waere dort gar nicht zu haben.
    do
        local t, e = Neu("lauflicht")
        local auge = t and t.sanaAggroAuge
        wahr("9b kein Auge", type(auge) == "table")
        if type(auge) == "table" then
            -- DAS ALPHA STECKT IM VERLAUF, seit 0.66.2. Das Auge ist
            -- zwei Haelften mit SetGradient: von durchsichtig nach
            -- voll und zurueck -- erst das macht aus dem Balken ein
            -- gleitendes Licht. Gemessen wird die VOLLE Seite; die
            -- andere ist immer durchsichtig.
            local function Deckung()
                local gr = t.sanaAggroLinks
                    and t.sanaAggroLinks._gradient
                if type(gr) ~= "table" then return nil end
                -- Waagerecht ist die linke Haelfte leer -> voll, die
                -- volle Farbe steht also hinten.
                local f = gr[3]
                if type(f) ~= "table" or type(f.GetRGBA) ~= "function" then
                    return nil
                end
                local _, _, _, al = f:GetRGBA()
                return al
            end

            welt.bedrohung = 3
            A9.Fuellen(t, e, "player", "gruppe")
            nahe("9b mit Aggro ist das Auge unsichtbar", Deckung(), 1)

            welt.bedrohung = nil
            A9.Fuellen(t, e, "player", "gruppe")
            nahe("9b OHNE AGGRO IST DAS AUGE SICHTBAR", Deckung(), 0)

            -- UND ZURUECK: ohne diese Zeile waere "ohne Aggro
            -- unsichtbar" auch wahr, wenn es nie sichtbar wuerde.
            welt.bedrohung = 3
            A9.Fuellen(t, e, "player", "gruppe")
            nahe("9b das Auge kommt nicht zurueck", Deckung(), 1)

            -- UND DIE ZWEITE HAELFTE LAEUFT GEGENLAEUFIG. Zwei
            -- gleiche Haelften waeren ein Balken mit einer Kante in
            -- der Mitte, kein Auge.
            local gl = t.sanaAggroLinks and t.sanaAggroLinks._gradient
            local gr2 = t.sanaAggroRechts and t.sanaAggroRechts._gradient
            wahr("9b eine der beiden Haelften hat keinen Verlauf",
                type(gl) == "table" and type(gr2) == "table")
            if type(gl) == "table" and type(gr2) == "table" then
                local _, _, _, la = gl[3]:GetRGBA()
                local _, _, _, ra = gr2[3]:GetRGBA()
                wahr("9b DIE ZWEI HAELFTEN LAUFEN NICHT GEGENEINANDER",
                    math.abs(la - ra) > 0.5)
                pruefe("9b der Verlauf laeuft nicht waagerecht",
                    gl[1], "HORIZONTAL")
            end

            -- UND BEIDE HAELFTEN STEHEN IN Region, teilen also JEDEN
            -- Weg -- auch den Maschinenweg, der im Kampf greift.
            local gezaehlt = 0
            for i = 1, 7 do
                local r = A9.Region and A9.Region(t, i)
                if r == t.sanaAggroLinks or r == t.sanaAggroRechts then
                    gezaehlt = gezaehlt + 1
                end
            end
            if A9.Region then
                pruefe("9b die zwei Haelften stehen nicht in Region",
                    gezaehlt, 2)
            end
        end
        if t then I9.Loesen(t) end
        welt.bedrohung = 3
    end
end

print("---- aggro_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
