--[[
Trockenlauf 0.4.0: Aussehen, Ressourcen, Auren, Einzelrahmen,
Oberfläche -- und der Kampf quer durch alles.

Die Dateiliste kommt aus Sana.toc, nicht aus einer Abschrift. Damit
prüft dieser Lauf zugleich, dass die Ladereihenfolge in der TOC
wirklich trägt: eine Datei, die zu frühe steht, wirft hier.

Was dieser Lauf NICHT kann: Geheimwerte nachstellen. Die Stube macht
issecretvalue(v) = (v == "GEHEIM"), und ein Vergleich damit wirft in
Lua 5.1 nicht. Geprüft wird also, dass die Zweige nicht abbrechen --
dass W.Lesbar davorsteht, bleibt Sichtprüfung. Dieselbe Grenze hat
rahmen_dry.lua schon.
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

-- Dateiliste aus der TOC lesen.
local function AusToc(name)
    local f = assert(io.open(WURZEL .. "/" .. name), name .. " fehlt")
    local t = f:read("*a"); f:close()
    local liste = {}
    for zeile in t:gmatch("[^\r\n]+") do
        if not zeile:match("^##") and zeile:match("%S") and zeile:match("%.lua%s*$") then
            liste[#liste + 1] = (zeile:gsub("\\", "/"):gsub("%s+$", ""))
        end
    end
    return liste
end

local DATEIEN = AusToc("Sana.toc")

local function Welt(zusatz)
    local w = {print = function() end, gruppe = 0, leben = 70, lebenMax = 100,
               name = "Nolaf", klasse = "PRIEST", kraftTyp = 0, kraftToken = "MANA"}
    for k, v in pairs(zusatz or {}) do w[k] = v end
    return w
end

local function Feuern(u, welt, ereignis, ...)
    local n = 0
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            local ok, err = pcall(f._skripte.OnEvent, f, ereignis, ...)
            if not ok then melde(ereignis .. " wirft: " .. tostring(err)) end
            n = n + 1
        end
    end
    return n
end

-------------------------------------------------
-- 0. Laden nach TOC
-------------------------------------------------
local welt = Welt()
local okLaden, S, u = pcall(Stube.Laden, WURZEL, DATEIEN, welt)
if not okLaden then
    melde("0 Laden nach Sana.toc wirft: " .. tostring(S))
    print("---- voll_dry: " .. fehler .. " Fehler")
    os.exit(1)
end
-- Feste Zahl mit Absicht: beim Vorgänger ist einmal eine Dateizeile
-- bei einem Merge aus der TOC gefallen, und nichts hat es gemerkt.
-- 38 seit 0.39.0 (Module/Dispelprobe.lua), 37 seit 0.38.0
-- (Kern/Klickprofil.lua), 36 seit 0.35.0 (Oberflaeche/Stil.lua);
-- Stube.AusToc nimmt nur .lua-Zeilen, die XML zählt also nicht mit.
-- 0.41.0 hat KEINE Datei dazugelegt: Vor- und Nachname sind zwei
-- Funktionen in Kern/Werte.lua.
-- 42 seit 0.81.0: Kern/Preset.lua, das mitgelieferte Anfangsprofil.
-- 44 seit 0.83.0: Kern/Sprache.lua und Sprache/Englisch.lua.
-- 45 seit 0.87.0: Module/Portrait3D.lua.
pruefe("0 Dateizahl aus der TOC", #DATEIEN, 63)  -- 63 seit 0.168.14: Oberflaeche/Bearbeitungsmodus.lua; 62 seit 0.154.0: Module/Aktionsliste.lua; 61 seit 0.149.0: Kern/Ortsprofil.lua; 60 seit 0.143.0: Module/Manaampel.lua;  -- 59 seit 0.141.0: Sprache/Franzoesisch.lua, Spanisch.lua, Russisch.lua;  -- 56 seit 0.138.0: Kern/Neuigkeiten.lua, Oberflaeche/Willkommen.lua;  -- 54 seit 0.137.0: Rahmen/Boss.lua;  -- 53 seit 0.130.0: Rahmen/Eigen.lua;  -- 52 seit 0.123.0: Module/Warnung.lua;  -- 49 seit 0.117.0: Oberflaeche/Hilfetexte.lua
wahr("0 S.kern.aussehen fehlt", S.kern.aussehen ~= nil)
wahr("0 S.oberflaeche.stil fehlt", S.oberflaeche.stil ~= nil)
wahr("0 S.module.leben fehlt", S.module.leben ~= nil)
wahr("0 S.module.grund fehlt", S.module.grund ~= nil)
wahr("0 S.kern.vorlage fehlt", S.kern.vorlage ~= nil)
wahr("0 S.rahmen.indikator fehlt", S.rahmen.indikator ~= nil)
wahr("0 S.module.indikatoren fehlt", S.module.indikatoren ~= nil)
wahr("0 S.oberflaeche.designer fehlt",
    S.oberflaeche and S.oberflaeche.designer ~= nil)
wahr("0 S.module.ressourcen fehlt", S.module.ressourcen ~= nil)
wahr("0 S.module.auren fehlt", S.module.auren ~= nil)
wahr("0 S.rahmen.charakter fehlt", S.rahmen.charakter ~= nil)
wahr("0 S.oberflaeche.fenster fehlt", S.oberflaeche and S.oberflaeche.fenster ~= nil)
wahr("0 S.oberflaeche.einstellungen fehlt",
    S.oberflaeche and S.oberflaeche.einstellungen ~= nil)

-- Die Oberfläche darf beim LADEN nichts bauen.
pruefe("0 Fenster träge", S.oberflaeche.fenster.rahmen, nil)

Feuern(u, welt, "PLAYER_LOGIN")
wahr("0 Speicher geladen", type(u._G.SanaDB) == "table")
wahr("0 Abschnitt charaktere", type(u._G.SanaDB["charaktere"]) == "table")

-- Je Rahmen seit 0.7.1: "aussehen", "aggro" und "klick" liegen unter
-- SanaDB["rahmen"][<rahmen>] und NICHT mehr oben. Beides wird geprüft
-- -- ein alter Abschnitt, der stehenbliebe, wäre eine zweite
-- Wahrheit, und die sieht man nicht.
--
-- "ressourcen" IST SEIT 0.53.0 KEIN ABSCHNITT MEHR (Balken und
-- Punkteleiste sind Indikatorarten), "auren" seit 0.20.0 nicht.
-- Gezählt werden darum nur noch drei -- und die feste Zahl steht hier,
-- weil ein Abschnitt, der nach dem Herauslösen stehenbliebe, von
-- niemandem mehr gelesen und von der Oberfläche doch beschrieben
-- würde.
wahr("0 Abschnitt rahmen", type(u._G.SanaDB["rahmen"]) == "table")
pruefe("0 Zahl der Bereiche je Rahmen", #S.kern.speicher.BEREICHE, 3)
do
    local istBereich = {}
    for _, b in ipairs(S.kern.speicher.BEREICHE) do istBereich[b] = true end
    for _, b in ipairs({"aussehen", "aggro", "klick"}) do
        wahr("0 der Bereich " .. b .. " fehlt", istBereich[b] == true)
    end
    for _, b in ipairs({"ressourcen", "auren"}) do
        pruefe("0 " .. b .. " ist noch ein Bereich", istBereich[b], nil)
        -- Und kein Weg führt mehr an einen solchen Abschnitt: wer ihn
        -- läse, bekäme eine Tabelle, die niemand mehr füllt.
        pruefe("0 Sp.Rahmenteil liefert den Abschnitt " .. b .. " noch",
            S.kern.speicher.Rahmenteil("spieler", b), nil)
    end
    -- "vorlage" ist erbbar, aber kein Bereich -- sonst legte Sp eine
    -- Tabelle an, wo eine Vorlagenart stehen soll.
    local istErbbar = {}
    for _, b in ipairs(S.kern.speicher.ERBBAR) do istErbbar[b] = true end
    -- DREI SEIT 0.80.0: "aggro" ist nicht mehr erbbar (seine Farbe
    -- steht am Indikator), bleibt aber ein Bereich.
    pruefe("0 Zahl der erbbaren Bereiche", #S.kern.speicher.ERBBAR, 3)
    pruefe("0 aggro ist noch erbbar", istErbbar["aggro"], nil)
    wahr("0 vorlage ist nicht erbbar", istErbbar["vorlage"] == true)
    pruefe("0 ressourcen ist noch erbbar", istErbbar["ressourcen"], nil)
end
for _, r in ipairs(S.kern.speicher.RAHMEN) do
    local je = u._G.SanaDB["rahmen"][r]
    wahr("0 Rahmen " .. r .. " fehlt", type(je) == "table")
    for _, b in ipairs(S.kern.speicher.BEREICHE) do
        wahr("0 " .. r .. "/" .. b .. " fehlt",
            type(je) == "table" and type(je[b]) == "table")
    end
end
for _, b in ipairs(S.kern.speicher.BEREICHE) do
    pruefe("0 alter globaler Abschnitt " .. b .. " ist noch da",
        u._G.SanaDB[b], nil)
    pruefe("0 Sp.Teil liefert den alten Abschnitt noch",
        S.kern.speicher.Teil(b), nil)
end
pruefe("0 rundeEcken im Bericht", type(S.kern.kann.rundeEcken), "boolean")

-------------------------------------------------
-- 1. Aussehen: Rundrahmen und Ecken
-------------------------------------------------
local A = S.kern.aussehen
pruefe("1 KannRunden", A.KannRunden(), true)

local ziel = u.CreateFrame("Frame", "Probeziel", u.UIParent)
local form = A.Rundrahmen(ziel, {radius = 5, randDicke = 1})
wahr("1 Rundrahmen liefert nichts", form ~= nil)
pruefe("1 zweiter Aufruf gibt dieselbe Form", A.Rundrahmen(ziel), form)
laeuft("1 form:Hintergrund", form.Hintergrund, form, 0.2, 0.2, 0.2, 1)
laeuft("1 form:Rand", form.Rand, form, 0, 0, 0, 1)
laeuft("1 form:Radius", form.Radius, form, 8)
laeuft("1 form:Rand(nil) blendet aus", form.Rand, form, nil)
laeuft("1 form:Verstecken", form.Verstecken, form)
laeuft("1 form:Zeigen", form.Zeigen, form)
-- Die Form darf das Ziel nicht bemassen: auf einem geschützten Rahmen
-- wäre das im Kampf verboten.
pruefe("1 Ziel unbemasst (Breite)", ziel._breite, 100)
pruefe("1 Ziel ohne eigene Punkte", #ziel._punkte, 0)

-- Die Maske: Neun-Teile-Grafik, an Texturen gehängt.
local traeger = u.CreateFrame("Frame", nil, ziel)
local balkenProbe = u.CreateFrame("StatusBar", nil, traeger)
local maske = A.Maske(traeger, 4)
wahr("1 Maske liefert nichts", maske ~= nil)
pruefe("1 Maske zweiter Aufruf", A.Maske(traeger, 4), maske)
if maske then
    -- Die Randbreite MUSS dem Radius entsprechen, sonst zeichnet der
    -- Client die Ecke in der falschen Größe -- das ist der Kern des
    -- Verfahrens.
    pruefe("1 Slice-Rand gleich Radius", maske.maske._slice and maske.maske._slice[1], 4)
    pruefe("1 Slice-Modus gedehnt", maske.maske._sliceModus,
        u.Enum.UITextureSliceMode.Stretched)
    wahr("1 Maskendatei passt nicht zum Radius",
        (maske.maske._textur or ""):match("Rund04%.tga") ~= nil)
    local bt = balkenProbe:GetStatusBarTexture()
    laeuft("1 Maske anhängen", maske.An, maske, bt)
    -- Zweimal anhängen muss der Client-Attrappe nach werfen; A.Maske
    -- muss das abfangen.
    laeuft("1 Maske zweimal anhängen fängt ab", maske.An, maske, bt)
    pruefe("1 Maske nur einmal angehängt", #(bt._masken or {}), 1)
    -- Nicht nur das Ergebnis, auch der VERSUCH muss ausbleiben: ohne
    -- die Wache im Addon fängt zwar der pcall den Wurf ab, aber die
    -- Prüfung sähe nichts davon.
    pruefe("1 kein zweiter Anhängeversuch", bt._doppelt or 0, 0)
    laeuft("1 Maske abhängen", maske.Ab, maske, bt)
    pruefe("1 Maske abgehaengt", #(bt._masken or {}), 0)
    laeuft("1 maske:Radius", maske.Radius, maske, 9)
    wahr("1 Datei folgt dem Radius nicht",
        (maske.maske._textur or ""):match("Rund09%.tga") ~= nil)
    -- Bei einem ANDEREN Radius als dem ersten: sonst fällt eine fest
    -- verdrahtete 4 nicht auf.
    pruefe("1 Slice-Rand folgt dem Radius",
        maske.maske._slice and maske.maske._slice[1], 9)
    pruefe("1 Radius über dem Höchstwert wird geklemmt",
        A.Radius(99), 16)
    pruefe("1 negativer Radius wird geklemmt", A.Radius(-3), 0)
end

-- Der Rand ist ein Ring: zwei Masken auf derselben Textur, ihr Schnitt.
if form and form.ring then
    pruefe("1 Ring trägt zwei Masken", #(form.ring._masken or {}), 2)
    pruefe("1 Fläche trägt eine Maske", #(form.flaeche._masken or {}), 1)
end

-------------------------------------------------
-- 2. Gruppe und Lebensbalken
--
-- SEIT 0.54.0 IST DER LEBENSBALKEN DIE ZEHNTE INDIKATORART
-- ("lebensbalken") UND HAT KEINE WERKSVORGABE -- er steht nur im
-- Katalog des Designers. Bis 0.53.0 war er eine Eigenschaft des
-- Rahmens: ein Balken je Knopf, immer da, mit acht Schlüsseln im
-- Abschnitt "aussehen".
--
-- Daraus folgt die Reihenfolge dieses Abschnitts: ZUERST der frische
-- Knopf OHNE Eintrag (2a) -- danach ist die Frage nicht mehr zu
-- stellen, weil die Vorlage bestückt ist --, dann der Eintrag und
-- alles, was daran hängt.
-------------------------------------------------
welt.gruppe, welt.schlachtzug = 5, false
Feuern(u, welt, "PLAYER_ENTERING_WORLD")
local G = S.rahmen.gruppe
pruefe("2 fünf Knöpfe", #G.knoepfe, 5)

local knopf = G.knoepfe[1]
local L = S.module.leben
-- V stand bis 0.53.0 erst in Abschnitt 3. Seit der Lebensbalken aus
-- der Vorlage kommt, braucht ihn schon dieser Abschnitt.
local V = S.kern.vorlage
local KLEB = "lebensprobe"

-- EINEN LEBENSBALKEN ANLEGEN -- das Muster, und zwar an EINER Stelle.
--
-- Fünf Abschnitte dieses Laufs brauchen es (2b und je eine eigene Welt
-- in 2d, 2e, 9), und eine Abschrift je Welt wäre die fünfte
-- Gelegenheit, sie auseinanderlaufen zu lassen (Regel 8). Die Felder
-- sind die des Katalogeintrags "Lebensbalken" aus
-- Oberflaeche/Designer.lua: Breite 0 UND Höhe 0, also "so groß wie
-- der Knopf", und Ebene "flaeche", wo bis 0.53.0 der feste Balken lag
-- und wo die Knopfmaske hängt.
local function LebensbalkenLegen(SX, kX, felder)
    local f = {art = "lebensbalken", kennung = KLEB,
        quelle = "lebensbalken", anker = "TOPLEFT", x = 0, y = 0,
        breite = 0, hoehe = 0, ebene = "flaeche"}
    for name, wert in pairs(felder or {}) do f[name] = wert end
    local e = SX.kern.vorlage.Hinzufuegen(kX.rahmen, f)
    SX.rahmen.knopf.AlleAuffrischen("indikatoren")
    SX.kern.kampf.Nachholen()
    return e, SX.module.leben.Balken(kX)
end

-- EINE FLAECHE MIT SCHATTEN ANLEGEN -- dasselbe Muster, an EINER
-- Stelle (Regel 8).
--
-- Seit 0.63.0 ist der Hintergrund eines Knopfes ein INDIKATOR der Art
-- "kasten"; Eckradius, Rand und Schatten sind Felder seines Eintrags.
-- Zwei Abschnitte dieses Laufs brauchen so eine Fläche (2c und der
-- Kampflauf in 10), und eine Abschrift je Welt wäre die zweite
-- Gelegenheit, sie auseinanderlaufen zu lassen.
--
-- Die Felder sind die des Katalogeintrags "Hintergrund" aus
-- Oberflaeche/Designer.lua: Breite 0 UND Höhe 0, also "so groß wie
-- der Knopf", Ebene "flaeche" -- da liegt der Grund unter allem
-- anderen. Der Schatten steht hier AN, weil genau er gemessen werden
-- soll; wer ihn aus braucht, gibt {schatten = false} mit.
local KFLA = "flaechenprobe"
local function FlaecheLegen(SX, kX, felder)
    local f = {art = "kasten", kennung = KFLA, quelle = "fest",
        anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
        ebene = "flaeche", farbe = {0.08, 0.08, 0.08, 0.9},
        kastenRadius = 7, randAn = false,
        schatten = true, schattenStaerke = 100}
    for name, wert in pairs(felder or {}) do f[name] = wert end
    local e = SX.kern.vorlage.Hinzufuegen(kX.rahmen, f)
    SX.rahmen.knopf.AlleAuffrischen("indikatoren")
    SX.kern.kampf.Nachholen()
    return e
end

-- Das TEIL einer Fläche am Knopf -- gesucht über die KENNUNG im Satz
-- der Indikatoren, derselbe Weg, den Abschnitt 14 für die Kopfleiste
-- geht. JEDES MAL NEU GEFRAGT und nicht gemerkt: I.Loesen legt ein
-- Teil in den Vorrat, und nach einem Neuaufbau kann es ein anderes
-- sein.
local function FlaechenTeil(kX)
    local satz = kX.teile and kX.teile.indikatoren
    if type(satz) ~= "table" then return nil end
    for i = 1, #satz do
        local st = satz[i]
        if st and type(st.eintrag) == "table"
            and st.eintrag.kennung == KFLA then
            return st.teil
        end
    end
    return nil
end

-------------------------------------------------
-- 2a. EIN FRISCHER KNOPF HAT KEINEN LEBENSBALKEN
--
-- Das ist die Behauptung, die es bis 0.53.0 gar nicht geben konnte,
-- und sie ist die unbequeme Folge von "nur über den Katalog": nichts
-- entsteht ungefragt. Gemessen wird dreifach, weil drei verschiedene
-- Fehler dasselbe Bild gäben:
--
--   * #L.Eintraege ist 0 -- die VORLAGE bringt keinen mit. Stünde
--     hier wieder eine Werksvorgabe, entstünde auf jedem Knopf ein
--     Balken, den niemand bestellt hat.
--   * L.Balken(knopf) ist nil -- und das ist der ÖFFENTLICHE Weg,
--     den auch Module/Heilvorschau und Module/Faehigkeitenbalken
--     nehmen. Gäbe er statt nil einen leeren Rückfall heraus, hinge
--     die Heilvorschau an einem Balken, den es nicht gibt.
--   * der Satz knopf.teile.lebensbalken ist leer. Satz() legt ihn
--     für jeden Knopf an (wie bei "ressourcen" seit 0.53.0), gefragt
--     wird darum mit next() und nicht auf nil.
--
-- UND ES WIRFT NICHTS. Das ist der Teil, der im Spiel wehtäte: der
-- Lauscher auf UNIT_HEALTH feuert für jede Einheit in Sichtweite und
-- läuft über einen Satz, der leer ist.
-------------------------------------------------
-- DIE ZEHNTE ART, und sie muss in jeder Liste stehen, die es gibt.
-- Eine Art, die nur in einer davon steht, fällt im Spiel still durch:
-- der Designer zeigt sie und nichts entsteht, oder sie entsteht und
-- der Designer kennt sie nicht.
do
    local In = S.rahmen.indikator
    pruefe("2a nicht zehn Indikatorarten", #In.ARTEN, 10)
    local da = {}
    for _, a in ipairs(In.ARTEN) do da[a] = true end
    wahr("2a lebensbalken fehlt in I.ARTEN", da["lebensbalken"])
    -- I.NurVorschau IST DAS EINE KRITERIUM für "am echten Knopf baut
    -- das ein Modul". Stünde der Lebensbalken nicht darin, legte
    -- Rahmen/Indikator.lua sein Vorschauabbild auch auf den echten
    -- Knopf -- ein graues Rechteck über dem Balken, und zwar auf
    -- jedem Knopf, der einen hat.
    pruefe("2a lebensbalken ist nicht NurVorschau",
        In.NurVorschau("lebensbalken"), true)
    local n = 0
    for _, a in ipairs(In.ARTEN) do
        if In.NurVorschau(a) then n = n + 1 end
    end
    pruefe("2a nicht sechs Arten sind NurVorschau", n, 6)
    -- Die Quelle, und zwar GENAU für ihre Art. Trüge sie mehr, böte
    -- der Designer sie für einen Textindikator an; trüge sie weniger,
    -- liesse sich der Balken nicht anlegen.
    wahr("2a Quelle lebensbalken ist nicht angemeldet",
        type(In.quellen) == "table" and In.quellen["lebensbalken"] ~= nil)
    for _, art in ipairs(In.ARTEN) do
        pruefe("2a lebensbalken trägt " .. art,
            In.QuelleTraegt("lebensbalken", art), art == "lebensbalken")
    end
    -- GEGENRICHTUNG: eine alte Quelle trägt die neue Art NICHT.
    pruefe("2a fest trägt lebensbalken",
        In.QuelleTraegt("fest", "lebensbalken"), false)
end

pruefe("2a lebensbalken steht in der Werksvorgabe der Gruppe",
    #L.Eintraege("gruppe"), 0)
pruefe("2a lebensbalken steht in der Werksvorgabe des Spielers",
    #L.Eintraege("spieler"), 0)
pruefe("2a ein Lebensbalken ohne Eintrag", L.Balken(knopf), nil)
pruefe("2a der Satz trägt etwas ohne Eintrag",
    next(knopf.teile.lebensbalken or {}), nil)
-- Und der alte Weg ist WEG. Ein stehengebliebenes knopf.teile.leben
-- wäre die zweite Wahrheit über denselben Balken (Regel 11) -- und
-- weil der alte Name in vier Dateien stand, ist das kein
-- Gedankenspiel.
pruefe("2a knopf.teile.leben gibt es wieder", knopf.teile.leben, nil)
-- lebenMaske und lebenVerlust werden erst in 2b gefragt, wenn es
-- wirklich einen Balken gibt: HIER wäre die Frage wertlos (Regel 13).
-- Nachgemessen -- eine Mutation, die beide Namen am Knopf wieder
-- anlegt, lief an dieser Stelle still durch, weil ohne Eintrag
-- weder BalkenAnlegen noch MaskeStellen überhaupt läuft.
laeuft("2a Leben auffrischen ohne Balken",
    S.rahmen.knopf.Auffrischen, knopf, "leben")
laeuft("2a UNIT_HEALTH ohne Balken", Feuern, u, welt, "UNIT_HEALTH", "player")
laeuft("2a Lebensbericht ohne Eintrag", L.Bericht, "gruppe")
-- DIE KNOPFMASKE IST TROTZDEM DA, und das ist die Kehrseite derselben
-- Änderung: den Radius besitzt seit 0.54.0 Module/Grund.lua, weil es
-- auf JEDEM Knopf läuft. Ein Besitzer, den es nicht immer gibt, ist
-- keiner -- ohne diese Zeile wäre ein Knopf ohne Lebensbalken ein
-- Knopf ohne Maske, und jeder spätere Anhänger bekäme sie mit dem
-- Rückfallradius 4.
wahr("2a ohne Lebensbalken keine Knopfmaske",
    knopf.teile.grundMaske ~= nil)

-------------------------------------------------
-- 2b. Mit Eintrag entsteht einer
-------------------------------------------------
local lebenE, balken = LebensbalkenLegen(S, knopf)
-- type() und nicht ~= nil: V.Hinzufuegen gibt bei einer gesperrten
-- Vorlage FALSE zurück, und false ist ungleich nil.
wahr("2 der Lebensbalken kam nicht in die Vorlage",
    type(lebenE) == "table")
wahr("2 kein Lebensbalken", balken ~= nil)
pruefe("2 der Lebensbalken ist kein StatusBar",
    balken and balken:GetObjectType(), "StatusBar")
-- UND DIE ZWEI ALTEN NAMEN BLEIBEN WEG, auch jetzt, wo es einen
-- Balken gibt. Maske und Verlustfläche hängen an IHREM Balken
-- (balken.maskeDa, balken.verlust) und nicht am Knopf -- bei zwei
-- Balken wären knopf.teile.lebenMaske und .lebenVerlust die des
-- letzten, und niemand wüsste welcher das ist.
pruefe("2 knopf.teile.lebenMaske gibt es wieder",
    knopf.teile.lebenMaske, nil)
pruefe("2 knopf.teile.lebenVerlust gibt es wieder",
    knopf.teile.lebenVerlust, nil)
-- L.Balken OHNE Kennung muss denselben geben wie MIT: der eine Weg
-- ist der der Heilvorschau, der andere der des Designers.
pruefe("2 L.Balken mit Kennung gibt einen anderen Balken",
    L.Balken(knopf, KLEB), balken)
-- BREITE 0 UND HÖHE 0 HEISSEN BEIM LEBENSBALKEN "so groß wie der
-- Knopf" -- anders als beim Faehigkeitenbalken, wo Höhe 0 die
-- Vorgabehöhe 14 gibt. Gemessen wird gegen I.FlaechenMasse und nicht
-- gegen zwei abgeschriebene Zahlen: dieselbe Funktion bemisst das
-- Abbild im Designer, und liefen sie auseinander, läge der Griff
-- neben dem Balken.
if balken and lebenE then
    local sollB, sollH = S.rahmen.indikator.FlaechenMasse(lebenE, knopf)
    local function nahB(t, ist, soll)
        if type(ist) ~= "number" or math.abs(ist - soll) > 1 then
            melde(t .. " -> " .. tostring(ist) .. ", erwartet etwa "
                .. tostring(soll))
        end
    end
    nahB("2 die Breite folgt nicht I.FlaechenMasse", balken:GetWidth(), sollB)
    nahB("2 die Höhe folgt nicht I.FlaechenMasse", balken:GetHeight(), sollH)
    -- INSTRUMENTBELEG: ohne ihn sagt der Vergleich nichts -- zwei
    -- gleiche falsche Zahlen sind auch gleich.
    nahB("2 Breite 0 gibt nicht die Knopfbreite", sollB, knopf:GetWidth())
    nahB("2 Höhe 0 gibt nicht die Knopfhöhe", sollH, knopf:GetHeight())
    -- UND DAS IST DER UNTERSCHIED ZU I.BalkenMasse. Wer die eine
    -- Maßfunktion gegen die andere tauscht, bekommt einen 14 hohen
    -- Balken auf einem höheren Knopf -- eine stille Änderung an
    -- etwas, das bis 0.53.0 SetAllPoints war.
    local _, balkenH = S.rahmen.indikator.BalkenMasse(lebenE, knopf)
    wahr("2 I.FlaechenMasse und I.BalkenMasse geben dieselbe Höhe"
        .. " -- der Unterschied ist nicht gemessen",
        math.abs(sollH - balkenH) > 1)
end
pruefe("2 Interpolation ist der Enumwert", balken._interpolation,
    u.Enum.StatusBarInterpolation.ExponentialEaseOut)
pruefe("2 Höchstwert", balken._max, 100)
pruefe("2 Wert", balken._wert, 70)

-- DIE ACHT SCHLUESSEL SIND AUS "aussehen" VERSCHWUNDEN (0.54.0).
--
-- Kern/Speicher.lua räumt sie über ENTFALLEN_JE_SCHLUESSEL weg, und
-- das ist nicht Kosmetik: wer "aussehen"."textur" setzt, setzt seit
-- 0.54.0 INS LEERE -- die Oberfläche hätte einen Regler, der eine
-- Tabelle beschreibt, die niemand mehr liest. Genau dieser Fehler
-- steht als offene Schuld im Changelog ("Regler, die nichts
-- bewirken"), und hier ist er messbar.
--
-- Gemessen am geladenen Abschnitt UND auf einer frischen leeren
-- Datenbank: das erste fängt eine liegengebliebene Wanderung, das
-- zweite eine stehengebliebene Vorgabe. Ein Schlüssel, der nur in
-- einer der beiden steht, wäre von der anderen nicht zu sehen.
pruefe("2 Knopf kennt seinen Rahmen", knopf.rahmen, "gruppe")
local aus2 = u._G.SanaDB["rahmen"]["gruppe"]["aussehen"]
wahr("2 Abschnitt aussehen je Rahmen fehlt", type(aus2) == "table")
pruefe("2 alter globaler Abschnitt aussehen ist noch da",
    u._G.SanaDB["aussehen"], nil)
local ENTFALLEN_AUSSEHEN = {"textur", "klassenfarbe", "verlauf",
    "prozentSkala", "verlust", "eigen", "glanz", "glanzStaerke"}
do
    -- "glanz" und "glanzStaerke" stehen MIT in der Liste: die
    -- Glanzkante hängt seit 0.54.0 am Balken, nicht am Knopf. Der
    -- Schatten dagegen bleibt beim Knopf -- er liegt darunter und
    -- folgt dessen Eckradius. Darum ist er unten die Gegenrichtung.
    local frisch = {}
    laeuft("2 RahmenAuffuellen für die entfallenen Schlüssel",
        S.kern.speicher.RahmenAuffuellen, frisch)
    local fv = ((frisch["rahmen"] or {})["gruppe"] or {})["aussehen"]
    wahr("2 RahmenAuffuellen legt keinen Abschnitt aussehen an",
        type(fv) == "table")
    for _, schluessel in ipairs(ENTFALLEN_AUSSEHEN) do
        pruefe("2 \"" .. schluessel .. "\" steht noch im geladenen"
            .. " Abschnitt aussehen", aus2[schluessel], nil)
        if type(fv) == "table" then
            pruefe("2 \"" .. schluessel .. "\" steht noch in den"
                .. " Vorgaben von Kern/Speicher.lua", fv[schluessel], nil)
        end
    end
    -- GEGENRICHTUNG: was dem KNOPF gehört, steht sehr wohl noch da.
    -- Ohne diese Zeile wäre die Schleife oben auch grün, wenn der
    -- ganze Abschnitt leer wäre.
    -- EINER SEIT 0.63.0: Hintergrund, Rand und Schatten sind in den
    -- Indikatoreintrag gewandert, der Eckradius ist geblieben -- er
    -- besitzt die Maske des Knopfes, und die kann nur EINEM gehoeren.
    for _, schluessel in ipairs({"radius"}) do
        wahr("2 \"" .. schluessel .. "\" fehlt im Abschnitt aussehen",
            aus2[schluessel] ~= nil)
    end
end

-- KLASSENFARBE: Priester ist weiß -- und der Haken steht im EINTRAG.
--
-- Die eigene Farbe wird dafür auf Schwarz gestellt. Ohne das wäre die
-- Probe stumm: die Vorgabe von "farbe" ist {1,1,1,1}, also genau das
-- Weiß des Priesters -- ein Lebensbalken, der die Klassenfarbe gar
-- nicht liest, sähe gleich aus.
local tex = balken:GetStatusBarTexture()
do
    wahr("2 Klassenfarbe ist nicht Vorgabe aus", lebenE.klassenfarbe == false)
    wahr("2 eigene Farbe lässt sich nicht stellen",
        V.Setzen("gruppe", KLEB, "farbe", {0, 0, 0, 1}))
    laeuft("2 eigene Farbe anwenden",
        S.rahmen.knopf.Auffrischen, knopf, "indikatoren")
    wahr("2 keine Farbe auf der Balkentextur", tex._vertex ~= nil)
    if tex._vertex then
        pruefe("2 eigene Farbe kommt nicht am Balken an", tex._vertex[1], 0)
    end
    wahr("2 Klassenfarbe lässt sich nicht anhaken",
        V.Setzen("gruppe", KLEB, "klassenfarbe", true))
    laeuft("2 Klassenfarbe anwenden",
        S.rahmen.knopf.Auffrischen, knopf, "indikatoren")
    if tex._vertex then
        pruefe("2 Klassenfarbe Rot", tex._vertex[1], 1)
        pruefe("2 Klassenfarbe Grün", tex._vertex[2], 1)
    end
end
-- Unlesbare Klasse: Rückfall, kein Wurf.
welt.klasse = "GEHEIM"
laeuft("2 unlesbare Klasse", S.rahmen.knopf.Auffrischen, knopf, "indikatoren")
welt.klasse = "PRIEST"

-- Der Farbverlauf ist aus und muss aus bleiben, solange er ungemessen
-- ist. Angeschaltet darf er trotzdem nicht werfen.
--
-- SEIT 0.54.0 STEHT ER IM EINTRAG und nicht mehr in
-- SanaDB["rahmen"]["gruppe"]["aussehen"] -- gestellt wird darum über
-- V.Setzen.
pruefe("2 Farbverlauf ist Vorgabe aus", lebenE["verlauf"], false)
wahr("2 Farbverlauf lässt sich nicht anschalten",
    V.Setzen("gruppe", KLEB, "verlauf", true))
laeuft("2 Farbverlauf angeschaltet",
    S.rahmen.knopf.Auffrischen, knopf, "indikatoren")
pruefe("2 Kurvenweg trägt in der Stube", S.module.leben.VerlaufProbe(), true)
wahr("2 Farbverlauf lässt sich nicht abschalten",
    V.Setzen("gruppe", KLEB, "verlauf", false))

-- Runde Ecken am Balken
--
-- DER BALKEN MERKT SICH SEINE MASKE SELBST (balken.maskeDa), weil es
-- mehrere je Knopf geben kann -- knopf.teile.lebenMaske wäre bei zwei
-- Balken die Maske des letzten.
wahr("2 keine Maske am Lebensbalken", balken.maskeDa ~= nil)
if balken.maskeDa then
    local bt = balken:GetStatusBarTexture()
    pruefe("2 Fülltextur maskiert", #(bt._masken or {}), 1)
    pruefe("2 Verlustfläche maskiert",
        #((balken.verlust or {})._masken or {}), 1)
    -- UND ES IST DIE KNOPFMASKE, die Module/Grund.lua gelegt hat --
    -- keine eigene. Zwei Masken wären zwei Radien, die auseinander
    -- laufen können, und das sieht man erst im Spiel.
    pruefe("2 der Lebensbalken hat eine EIGENE Maske statt der"
        .. " Knopfmaske", balken.maskeDa, knopf.teile.grundMaske)
    pruefe("2 die Knopfmaske hängt nicht an der Knopffläche",
        balken.maskeDa, knopf.flaeche._sanaMaske)
end
laeuft("2 Lebensbericht", S.module.leben.Bericht)

-- Der Bericht muss die Textur NENNEN. Ein Pfad, den es nicht gibt,
-- wirft nicht; /sana leben ist das einzige Werkzeug, mit dem der
-- Nutzer im Spiel nachsehen kann, was sein Client dazu sagt.
--
-- Hier ist der Berichtstext ausdrücklich die geprüfte Sache, nicht
-- ein Umweg auf die Logik: der Text IST, was der Nutzer sieht.
do
    local function Berichtzeile(rahmen, anfang)
        for _, zeile in ipairs(S.module.leben.Bericht(rahmen) or {}) do
            if zeile:sub(1, #anfang) == anfang then return zeile end
        end
        return nil
    end
    -- DER PFAD STEHT IM FELD "wert" DES EINTRAGS (0.54.0, wie beim
    -- Symbol -- Regel 11), nicht mehr in "aussehen"."textur".
    wahr("2 Texturpfad lässt sich nicht stellen",
        V.Setzen("gruppe", KLEB, "wert", "RaidFrame-Hp-Fill"))
    pruefe("2 Bericht nennt die Textur nicht",
        Berichtzeile("gruppe", "Balkentextur: "),
        "Balkentextur: RaidFrame-Hp-Fill")
    pruefe("2 Bericht nennt den Atlas nicht",
        Berichtzeile("gruppe", "  Atlas: "), "  Atlas: ja")
    pruefe("2 Bericht sagt die Kachelung falsch",
        Berichtzeile("gruppe", "  kachelt waagerecht: "),
        "  kachelt waagerecht: ja")
    -- UND DIE EINE STELLE SAGT DASSELBE. M.Textur ist der Besitzer
    -- des Pfades; ein Bericht, der ihn selbst aus dem Eintrag liest,
    -- wäre die zweite Wahrheit.
    pruefe("2 M.Textur weicht vom Bericht ab",
        S.module.leben.Textur("gruppe"), "RaidFrame-Hp-Fill")

    wahr("2 Texturpfad lässt sich nicht leeren",
        V.Setzen("gruppe", KLEB, "wert", ""))
    pruefe("2 Bericht hält die Vorgabe für einen Atlas",
        Berichtzeile("gruppe", "  Atlas: "),
        "  Atlas: nein, Dateipfad oder unbekannt")
    pruefe("2 Bericht sagt die Kachelung der Vorgabe falsch",
        Berichtzeile("gruppe", "  kachelt waagerecht: "),
        "  kachelt waagerecht: nein")

    -- EIN LEERES FELD "wert" HEISST "die Vorgabe des Kerns".
    --
    -- Bis 0.53.0 stand dieselbe Frage anders da: der Abschnitt
    -- "aussehen" trug einen Vorgabepfad, und der musste dem des
    -- Kerns gleichen -- sonst zeigte die Auswahl bei frischer
    -- Datenbank den rohen Pfad statt "Glatt". Jetzt trägt der
    -- Katalogeintrag GAR KEINEN Pfad (V.NeuerEintrag: wert = ""),
    -- und die Vorgabe kommt aus Kern/Aussehen -- ein frisch gelegter
    -- Lebensbalken muss also auf BALKEN_VORGABE landen.
    --
    -- Dass es dafür nur EINE Abschrift gibt, hält
    -- Pruefung/gerippe_dry.lua Abschnitt 5b fest.
    pruefe("2 ein leeres Feld wert gibt nicht die Vorgabe des Kerns",
        S.module.leben.Textur("gruppe"), S.kern.aussehen.BALKEN_VORGABE)
    -- Und eine Kennung, die es nicht gibt, fällt auf den ERSTEN
    -- Eintrag zurück und nicht auf nil: eine gelöschte Kennung soll
    -- den Balken nicht pfadlos lassen.
    pruefe("2 eine unbekannte Kennung gibt keinen Pfad",
        S.module.leben.Textur("gruppe", "gibtesnicht"),
        S.kern.aussehen.BALKEN_VORGABE)
    -- Und ein Rahmen OHNE Eintrag auch nicht. Das ist der Weg, den
    -- /sana leben auf einem Knopf ohne Lebensbalken nimmt.
    pruefe("2 ein Rahmen ohne Eintrag gibt keinen Pfad",
        S.module.leben.Textur("ziel"), S.kern.aussehen.BALKEN_VORGABE)
end

-- DIE KACHELUNG kommt am Balken an, nicht nur in der Einstellung.
--
-- Ohne SetHorizTile wird ein kachelbarer Atlas über die ganze Breite
-- gestreckt. Blizzard setzt denselben Schalter an derselben Stelle
-- (Blizzard_UIWidgetTemplateBase.lua, UpdateBarFill).
--
-- Gemessen wird an der FUELLTEXTUR, nicht am Balken: SetHorizTile ist
-- eine Texturmethode, und wer sie auf den Balken setzt, bekommt
-- lautlos nichts.
do
    local bt = balken:GetStatusBarTexture()
    -- Ein Atlas, der laut diesem Client kachelt.
    wahr("2 kachelnden Atlas stellen misslingt",
        V.Setzen("gruppe", KLEB, "wert", "RaidFrame-Hp-Fill"))
    laeuft("2 kachelnder Atlas",
        S.rahmen.knopf.Auffrischen, knopf, "indikatoren")
    pruefe("2 Balkenpfad nicht gesetzt", bt._eltern._balkenPfad, "RaidFrame-Hp-Fill")
    pruefe("2 kachelnder Atlas kachelt nicht", bt._horizTile, true)
    pruefe("2 Verlustfläche kachelt nicht",
        balken.verlust._horizTile, true)

    -- Und zurück: der Schalter muss wieder fallen. Ein Schalter, der
    -- nur in eine Richtung geht, lässt eine glatte Füllung gekachelt.
    wahr("2 Texturpfad zurückstellen misslingt",
        V.Setzen("gruppe", KLEB, "wert", ""))
    laeuft("2 glatte Füllung",
        S.rahmen.knopf.Auffrischen, knopf, "indikatoren")
    pruefe("2 glatte Füllung kachelt", bt._horizTile, false)
    pruefe("2 Verlustfläche kachelt weiter",
        balken.verlust._horizTile, false)
end

-- Geheime Werte durchreichen
welt.leben, welt.lebenMax = "GEHEIM", "GEHEIM"
laeuft("2 geheimes Leben", S.rahmen.knopf.Auffrischen, knopf, "leben")
pruefe("2 Geheimwert durchgereicht", balken._wert, "GEHEIM")
welt.leben, welt.lebenMax = 70, 100

-- DER GRUND IST SEIT 0.63.0 NUR NOCH DIE MASKE.
--
-- Bis dahin malte Module/Grund eine runde Flaeche mit Rand eine Ebene
-- unter dem Knopf, und dieser Abschnitt mass sie: Ebene, zwei
-- Maskierungen, Radius, Rand an und aus. Der Hintergrund ist jetzt
-- ein Indikator (die Art "kasten"); geblieben ist der Eckradius, und
-- der ist da, weil er die MASKE der Flaechen-Ebene besitzt -- die,
-- die Lebensbalken und Auren an den Ecken beschneidet.
--
-- WAS BLEIBT, WIRD WEITER GEMESSEN, nur an der Maske statt am
-- Rundrahmen. Den Block ersatzlos zu streichen hiesse, mit dem alten
-- Zustand auch die Frage zu verlieren.
local grundMaske = knopf.teile.grundMaske
wahr("2 keine Knopfmaske", grundMaske ~= nil)
if grundMaske then
    local ke = u._G.SanaDB["rahmen"][knopf.rahmen]["aussehen"]
    pruefe("2 die Maske haengt nicht an der Flaechen-Ebene",
        knopf.flaeche and knopf.flaeche._sanaMaske, grundMaske)
    -- Einstellung ändern und auffrischen: der Radius muss folgen.
    ke["radius"] = 7
    laeuft("2 Maske auffrischen", S.rahmen.knopf.Auffrischen, knopf, "aussehen")
    pruefe("2 Radius folgt der Einstellung", grundMaske.radius, 7)
    ke["radius"] = 4
    laeuft("2 Radius zurueck", S.rahmen.knopf.Auffrischen, knopf, "aussehen")
    pruefe("2 Radius kommt nicht zurueck", grundMaske.radius, 4)
    -- UND ES IST GENAU EINE: zwei Masken auf derselben Ebene waeren
    -- zwei Besitzer derselben Form -- genau der Fehler, den 0.55.x
    -- einmal gekostet hat.
    pruefe("2 die Flaechen-Ebene traegt mehr als eine Maske",
        #(knopf.flaeche._masken or {}), 0)
end
laeuft("2 Grundbericht", S.module.grund.Bericht)

-------------------------------------------------
-- 2c. Schlagschatten und Glanzkante (0.11.0)
--
-- Drei Behauptungen sind hier die scharfen, und jede hat eine
-- Gegenprobe weiter unten (Abschnitt 2d):
--
--   1. Der Schatten liegt UNTER seiner Fläche, nicht darüber.
--   2. Die Glanzkante trägt DIE KNOPFMASKE -- dieselbe wie der
--      Lebensbalken -- und setzt deren Radius NICHT.
--   3. Abgeschaltet wird FALSE geschrieben, nie nil.
--
-- SEIT 0.63.0 GEHOEREN BEIDE EINEM INDIKATOREINTRAG. Die Glanzkante
-- gehört seit 0.54.0 dem BALKEN -- sie liegt oben auf seiner
-- Füllung, und bei zwei Balken je Knopf wäre "die" Glanzkante keine
-- Angabe mehr; ihre zwei Schlüssel ("glanz", "glanzStaerke") stehen
-- im Eintrag, und die Texturen hängen an balken.glanzLinie statt an
-- knopf.teile.glanzLinie.
--
-- DER SCHATTEN IST IHR GEFOLGT. Bis 0.62.0 gehörte er dem KNOPF
-- ("aussehen"."schatten"): Module/Grund malte ihn unter den ganzen
-- Knopf und liess ihn dessen Eckradius folgen. Seit dem Rückbau
-- gehört er der FLAECHE, die den Hintergrund macht (Art "kasten",
-- Katalogeintrag "Hintergrund") -- "schatten" und "schattenStaerke"
-- stehen im Eintrag, der Radius heisst dort "kastenRadius", und die
-- zwei Lagen hängen an teil.schatten statt an knopf.teile.schatten.
-- Dieselbe Begründung wie bei der Glanzkante: es kann mehrere
-- Flächen je Knopf geben, "der" Schatten des Knopfes wäre keine
-- Angabe mehr.
--
-- GEMESSEN WIRD WEITER ALLES, was 0.11.0 hier gemessen hat -- Lage,
-- Ebene, Mausdurchlässigkeit, die zwei Lagen bei 50/100/160 Prozent,
-- die Grafik zu Radius 7 und zu Radius 0, Ab- und Wiedereinschalten.
-- Umgezogen ist der Gegenstand, nicht die Frage.
-------------------------------------------------
local Pix = S.kern.pixel
local ke2 = u._G.SanaDB["rahmen"][knopf.rahmen]["aussehen"]

-- VORGABE: beides aus, und es ist NICHTS angelegt. Ein Schlachtzug hat
-- 40 Knöpfe; was aus ist, soll nichts kosten.
pruefe("2c Glanz aus der Vorgabe des Eintrags", lebenE["glanz"], false)
pruefe("2c Glanzstärke aus der Vorgabe des Eintrags",
    lebenE["glanzStaerke"], 100)

-- DIE VORGABEN STEHEN AN EINER STELLE: V.NeuerEintrag. Ein frischer
-- Eintrag muss alle vier Schlüssel tragen, "glanz" und "schatten"
-- ausdrücklich mit false.
--
-- Warum die Schlüssel DASTEHEN müssen (Regel 9): Auffüllen zieht
-- nur FEHLENDE Schlüssel nach. Solange die Vorgabe false ist, täte ein
-- fehlender Schlüssel nichts Schlimmes -- aber wer die Vorgabe eines
-- Tages auf true dreht, holte damit jeden abgeschalteten Schalter
-- zurück, und zwar still. Die 100 ist bei beiden der Wert, mit dem
-- "an" anfängt, nicht "aus".
--
-- "schatten" UND "schattenStaerke" STEHEN SEIT 0.63.0 HIER. Bis
-- 0.62.0 standen sie in den Vorgaben von Kern/Speicher.lua, und zwei
-- Zeilen weiter unten hielten sie dort fest; mit dem Rückbau des
-- Knopfgrundes sind sie dem Eintrag gefolgt -- derselbe Weg, den
-- glanz und glanzStaerke in 0.54.0 gegangen sind.
do
    local frischE = V.NeuerEintrag("glanzprobe")
    pruefe("2c V.NeuerEintrag trägt glanz nicht", frischE.glanz, false)
    pruefe("2c V.NeuerEintrag trägt glanzStaerke nicht",
        frischE.glanzStaerke, 100)
    pruefe("2c V.NeuerEintrag trägt schatten nicht", frischE.schatten, false)
    pruefe("2c V.NeuerEintrag trägt schattenStaerke nicht",
        frischE.schattenStaerke, 100)
end

-- UND IM ABSCHNITT "aussehen" STEHEN SIE NICHT MEHR, gemessen auf
-- einer frischen leeren Datenbank.
--
-- DIE GEGENRICHTUNG DERSELBEN FRAGE, und sie ist die, die hier jetzt
-- nötig ist: eine liegengebliebene Vorgabe in Kern/Speicher.lua wäre
-- von der Eintragsprobe darüber nicht zu sehen und zöge bei jedem
-- Anmelden einen Schlüssel nach, den niemand mehr liest.
--
-- NICHT über ke2 gefragt: dort füllt Module/Grund.Einstellung seine
-- EIGENEN Vorgaben auf, und eine Probe über ke2 sagte nichts über
-- Kern/Speicher.lua -- zwei Quellen, von denen eine die andere
-- zudeckt (Regel 11).
local probeDb = {}
laeuft("2c RahmenAuffuellen auf leerer Datenbank",
    S.kern.speicher.RahmenAuffuellen, probeDb)
local pv = ((probeDb["rahmen"] or {})["gruppe"] or {})["aussehen"]
wahr("2c RahmenAuffuellen legt keinen Abschnitt aussehen an", type(pv) == "table")
if type(pv) == "table" then
    pruefe("2c schatten steht noch in den Vorgaben von Kern/Speicher.lua",
        pv["schatten"], nil)
    pruefe("2c schattenStaerke steht noch in den Vorgaben",
        pv["schattenStaerke"], nil)
    -- GEGENPROBE: der Abschnitt ist nicht leer. Ohne sie wären die
    -- zwei Zeilen darüber auch grün, wenn RahmenAuffuellen gar
    -- nichts mehr anlegte -- und dann fehlte auch der Eckradius.
    pruefe("2c der Abschnitt aussehen trägt keinen Eckradius mehr --"
        .. " dann sagen die zwei Zeilen darüber nichts", pv["radius"], 4)
end
pruefe("2c Glanzkante trotz abgeschalteter Glanzkante",
    balken.glanzLinie, nil)
-- Und am KNOPF darf sie gar nicht mehr liegen: bei zwei Balken wäre
-- knopf.teile.glanzLinie die Kante des letzten.
pruefe("2c Glanzkante hängt wieder am Knopf", knopf.teile.glanzLinie, nil)
-- DASSELBE FUER DEN SCHATTEN, seit 0.63.0: Module/Grund legt keinen
-- mehr an. Diese Zeile hielt bis 0.62.0 fest, dass ein abgeschalteter
-- Schatten nichts kostet; sie hält jetzt fest, dass das Modul die
-- Frage gar nicht mehr stellt -- ein zurückgebautes Modul, das sein
-- altes Teil doch noch anlegte, fiele nur hier auf.
pruefe("2c Module/Grund legt wieder einen Schatten am Knopf an",
    knopf.teile.schatten, nil)

-------------------------------------------------
-- Der Schatten -- AN DER FLAECHE, seit 0.63.0
-------------------------------------------------
-- Angelegt wird eine Fläche mit den Werten des Katalogeintrags
-- "Hintergrund": so groß wie der Knopf, Eckradius 7, Schatten an mit
-- Stärke 100. Bis 0.62.0 standen hier drei Zuweisungen in ke2 --
-- derselbe Schalter, nur gehörte er dem Knopf.
local flaecheE = FlaecheLegen(S, knopf)
wahr("2c die Fläche kam nicht in die Vorlage", type(flaecheE) == "table")
local flTeil = FlaechenTeil(knopf)
wahr("2c kein Teil zur Fläche am Knopf", flTeil ~= nil)
local sch = flTeil and flTeil.schatten
wahr("2c kein Schatten nach dem Einschalten", sch ~= nil)

-- DIE STAERKE ODER DEN RADIUS STELLEN und neu stellen lassen.
--
-- "groesse" ist das Signal, das Module/Indikatoren zum NEUSTELLEN
-- bringt -- derselbe Weg, den Rahmen/Knopf nach jeder Massänderung
-- geht. Kein "indikatoren": das baute ganz neu, und I.Anlegen gäbe
-- vielleicht ein anderes Teil aus dem Vorrat heraus; das in sch
-- gemerkte Schattenobjekt wäre dann nicht mehr das, das am Knopf
-- hängt.
local function FlaecheStellen(schluessel, wert)
    wahr("2c " .. schluessel .. " lässt sich nicht stellen",
        V.Setzen(knopf.rahmen, KFLA, schluessel, wert))
    laeuft("2c Fläche neu stellen",
        S.rahmen.knopf.Auffrischen, knopf, "groesse")
    S.kern.kampf.Nachholen()
end

if sch and flTeil then
    -- (1) DIE EBENE. Gefragt wird GetFrameLevel nach dem Anlegen, nicht
    -- "ist SetFrameLevel gerufen worden": ein Kind bekommt vom Spiel
    -- die Ebene des Elternteils PLUS EINS, der Fehler wäre also ein
    -- Schatten, der seine eigene Fläche zudeckt -- und der sieht im
    -- Spiel aus wie ein defekter Knopf, nicht wie ein falscher
    -- Schatten.
    --
    -- GEMESSEN GEGEN DIE HUELLE DER FLAECHE und nicht mehr gegen den
    -- Knopf: der Schatten ist jetzt ein Kind dieser Hülle (A.Schatten
    -- bekommt teil.region), und sie ist es, unter der er liegen muss.
    pruefe("2c Schatten liegt NICHT unter seiner Fläche",
        sch.rahmen:GetFrameLevel() < flTeil.region:GetFrameLevel(), true)
    -- Und unter der Fläche mit den Balken erst recht: der Hintergrund
    -- liegt auf dem untersten Band ("flaeche"), sein Schatten muss
    -- also unter allem liegen, was der Knopf zeigt.
    pruefe("2c Schatten liegt nicht unter der Knopffläche",
        sch.rahmen:GetFrameLevel() < knopf.flaeche:GetFrameLevel(), true)
    -- KEINE MAUS: der Schatten ragt sieben Einheiten über seine
    -- Fläche und liegt damit über den Nachbarknöpfen.
    pruefe("2c Schattenrahmen fängt Mausereignisse ab",
        sch.rahmen:IsMouseEnabled(), false)

    -- Geometrie: die Fläche wird um SCHATTEN überragt, der ganze
    -- Rahmen um VERSATZ nach unten gerückt. Verglichen wird gegen
    -- Pixel.Runde -- P.Punkt rundet auf ganze Bildpunkte, und eine
    -- feste -7 wäre hier schlicht falsch.
    local pkt = {}
    for i = 1, sch.rahmen:GetNumPoints() do
        local p1, _, p2, x, y = sch.rahmen:GetPoint(i)
        pkt[p1] = {p2, x, y}
    end
    local A0 = S.kern.aussehen
    wahr("2c Schatten ohne TOPLEFT", pkt.TOPLEFT ~= nil)
    wahr("2c Schatten ohne BOTTOMRIGHT", pkt.BOTTOMRIGHT ~= nil)
    if pkt.TOPLEFT and pkt.BOTTOMRIGHT then
        pruefe("2c Schatten links nicht um SCHATTEN hinaus",
            pkt.TOPLEFT[2], Pix.Runde(-A0.SCHATTEN))
        pruefe("2c Schatten oben falsch versetzt",
            pkt.TOPLEFT[3], Pix.Runde(A0.SCHATTEN - A0.VERSATZ))
        pruefe("2c Schatten rechts nicht um SCHATTEN hinaus",
            pkt.BOTTOMRIGHT[2], Pix.Runde(A0.SCHATTEN))
        pruefe("2c Schatten unten falsch versetzt",
            pkt.BOTTOMRIGHT[3], Pix.Runde(-(A0.SCHATTEN + A0.VERSATZ)))
    end

    -- Die Grafik folgt dem Eckradius DER FLAECHE ("kastenRadius"),
    -- und der Neun-Teile-Rand ist SCHATTEN + VERSATZ + Radius. Stimmt
    -- der Rand nicht, wird die Ecke gedehnt -- der Fehler, den die
    -- Neun-Teile-Technik gerade verhindern soll.
    local rand7 = A0.SCHATTEN + A0.VERSATZ + 7
    for i, tex in ipairs(sch.lagen) do
        pruefe("2c Schattenlage " .. i .. " nicht im Hintergrund",
            (tex._layer or {})[1], "BACKGROUND")
        wahr("2c Schattenlage " .. i .. " ohne Grafik zu Radius 7",
            type(tex._textur) == "string"
            and tex._textur:find("SchattenRund07.tga", 1, true) ~= nil)
        pruefe("2c Schattenlage " .. i .. " ohne Neun-Teile-Rand",
            (tex._slice or {})[1], rand7)
        pruefe("2c Schattenlage " .. i .. " nicht gedehnt",
            tex._sliceModus, u.Enum.UITextureSliceMode.Stretched)
    end

    -- ZWEI LAGEN: bis 100 % trägt die erste allein.
    pruefe("2c erste Lage bei 100 % nicht voll", sch.lagen[1]:GetAlpha(), 1)
    pruefe("2c zweite Lage bei 100 % nicht leer", sch.lagen[2]:GetAlpha(), 0)
    FlaecheStellen("schattenStaerke", 50)
    pruefe("2c erste Lage bei 50 %", sch.lagen[1]:GetAlpha(), 0.5)
    pruefe("2c zweite Lage bei 50 % nicht leer", sch.lagen[2]:GetAlpha(), 0)
    FlaecheStellen("schattenStaerke", 160)
    pruefe("2c erste Lage bei 160 % nicht voll", sch.lagen[1]:GetAlpha(), 1)
    wahr("2c zweite Lage bei 160 % nimmt den Überhang nicht",
        math.abs(sch.lagen[2]:GetAlpha() - 0.6) < 1e-9)
    FlaecheStellen("schattenStaerke", 100)

    -- Radius 0 ist SchattenEckig.tga; eine Datei SchattenRund00.tga
    -- gibt es nicht.
    FlaecheStellen("kastenRadius", 0)
    wahr("2c Radius 0 nimmt nicht SchattenEckig",
        type(sch.lagen[1]._textur) == "string"
        and sch.lagen[1]._textur:find("SchattenEckig.tga", 1, true) ~= nil)
    pruefe("2c Rand bei Radius 0", (sch.lagen[1]._slice or {})[1],
        A0.SCHATTEN + A0.VERSATZ)
    local nameRund00 = A0.SchattenDatei(0)
    pruefe("2c SchattenDatei(0) nennt doch eine Rund-Datei",
        nameRund00, "SchattenEckig.tga")
    FlaecheStellen("kastenRadius", 7)

    -- ABSCHALTEN: beide Lagen unsichtbar, und der Rahmen bleibt
    -- stehen -- ein Show/Hide darauf wäre im Kampf gesperrt.
    FlaecheStellen("schatten", false)
    pruefe("2c erste Lage nach dem Abschalten", sch.lagen[1]:GetAlpha(), 0)
    pruefe("2c zweite Lage nach dem Abschalten", sch.lagen[2]:GetAlpha(), 0)
    FlaecheStellen("schatten", true)
    pruefe("2c erste Lage nach dem Wiedereinschalten",
        sch.lagen[1]:GetAlpha(), 1)
end

-- DIE PROBEFLAECHE WIEDER WEG. Die Abschnitte danach zählen
-- Indikatoren und messen Höhen; eine liegengebliebene Fläche wäre
-- genau die stille Verfälschung, die ein Lauf nicht mehr erklären
-- kann.
if type(flaecheE) == "table" then
    wahr("2c die Probefläche lässt sich nicht entfernen",
        V.Entfernen(knopf.rahmen, KFLA))
    laeuft("2c nach dem Entfernen neu aufbauen",
        S.rahmen.knopf.AlleAuffrischen, "indikatoren")
    S.kern.kampf.Nachholen()
    pruefe("2c die Probefläche steht noch in der Vorlage",
        V.Finden(knopf.rahmen, KFLA), nil)
end

-------------------------------------------------
-- Die Glanzkante
-------------------------------------------------
-- DER MASKENRADIUS UND SEIN NEUER BESITZER (0.54.0)
--
-- Bis 0.53.0 besass ihn Module/Lebensbalken.lua: es rief A.Maske MIT
-- dem Radius, alle anderen hingen sich nur an. Seit der Balken ein
-- Indikator ist, kann er FEHLEN -- ein Besitzer, den es nicht immer
-- gibt, ist keiner. Besitzer ist jetzt Module/Grund.lua, und der
-- Lebensbalken ist selbst nur noch Anhänger, an ZWEI Stellen:
-- MaskeStellen (Fülltextur und Verlustfläche) und GlanzStellen
-- (Linie und Schimmer). Beide rufen A.Maske(knopf.flaeche) OHNE
-- Radius. Gäbe eine von beiden ihn mit, zöge sie den eben gestellten
-- Wert auf den Rückfall 4 zurück -- genau der Fehler aus 0.9.2, und
-- der Regler "Eckradius" wirkte danach scheinbar nicht mehr.
--
-- GEMESSEN WIRD ZWISCHEN DEN MODULEN. Beim Schreiben dieser Zeilen
-- war das der einzige Weg, auf dem die Frage überhaupt eine war:
-- Module/Ressourcenbalken.lua gab A.Maske den Radius weiter mit --
-- mit dem Kommentar, das sei "nur noch ein Anfangswert, falls diese
-- Datei die Maske als erste anlegt". Das war nicht wahr, A.Maske
-- stellt auch an einer vorhandenen Maske nach. Es stellte den Radius
-- damit am Ende JEDES vollen Durchgangs wieder richtig, und hinter
-- ihm war ein falsch setzender Anhänger nicht zu sehen --
-- nachgemessen, und es war genau so: drei Behauptungen hier und zwei
-- in lebensbalken_dry waren still wertlos.
--
-- DER ZWEITE BESITZER IST IN DERSELBEN RUNDE WEG (Module/Ressourcen-
-- balken hängt sich nur noch an). Gemessen wird trotzdem weiter je
-- Modul: eine Messung, die auf die Reihenfolge der Modulhaken
-- angewiesen ist, wäre beim nächsten neuen Modul wieder stumm, und
-- "wer setzt ihn" ist eine Frage über EIN Modul.
--
-- HERGESTELLT WIRD DER FALL IM KAMPF. MaskeStellen läuft je Balken
-- genau EINMAL (balken.maskeDa), und dieses eine Mal liegt sonst
-- mitten in einem vollen Auffrischen: V.Hinzufuegen stösst die Hörer
-- der Vorlage an, und Rahmen/Gruppe.lua legt daraufhin neu aus. Im
-- Kampf schiebt Kern/Kampf das auf -- der Balken entsteht also erst
-- dann, wenn dieser Lauf das eine Modul selbst anstösst. Das ist
-- zugleich der echte Weg des Nutzers: einen Lebensbalken im Designer
-- anlegen, während gekämpft wird.
local lebenModul, grundModul = nil, nil
for _, m in ipairs(S.rahmen.knopf.module) do
    if m.name == "lebensbalken" then lebenModul = m end
    if m.name == "grund" then grundModul = m end
end
wahr("2c Modul lebensbalken nicht in der Anmeldeliste", lebenModul ~= nil)
wahr("2c Modul grund nicht in der Anmeldeliste", grundModul ~= nil)

local KLEB2 = "lebensprobe2"
if lebenModul and grundModul then
    ke2["radius"] = 11
    welt.kampf = true
    local e2b = V.Hinzufuegen("gruppe", {art = "lebensbalken",
        kennung = KLEB2, quelle = "lebensbalken", anker = "TOPLEFT",
        x = 0, y = 0, breite = 0, hoehe = 0, ebene = "flaeche"})
    wahr("2c der zweite Lebensbalken kam nicht in die Vorlage",
        type(e2b) == "table")
    -- GEFRAGT WIRD DER SATZ UND NICHT L.Balken: L.Balken fällt bei
    -- einer Kennung, die es (noch) nicht gibt, auf den ERSTEN Balken
    -- zurück -- Absicht, damit eine gelöschte Kennung die
    -- Heilvorschau nicht verschwinden lässt. Für "gibt es diesen
    -- einen schon?" ist der Rückfall aber genau die falsche Antwort.
    local function Balken2()
        return (knopf.teile.lebensbalken or {})[KLEB2]
    end
    -- DIE PROBE MUSS ERST STEHEN: entstünde der zweite Balken schon
    -- hier, wäre MaskeStellen längst gelaufen und alles darunter
    -- still grün.
    pruefe("2c der zweite Balken entstand schon im Kampf -- die Probe"
        .. " greift nicht", Balken2(), nil)

    -- (1) DER BESITZER SETZT. Nur Module/Grund, nichts sonst.
    laeuft("2c nur den Grund auffrischen", grundModul.auffrischen,
        knopf, knopf.zustand.charakter, "aussehen")
    pruefe("2c Module/Grund hat den Radius nicht gesetzt",
        knopf.flaeche._sanaMaske and knopf.flaeche._sanaMaske.radius, 11)

    -- (2) DER ANHAENGER SETZT NICHT. Jetzt entsteht der zweite Balken,
    -- und MaskeStellen hängt sich zum ersten Mal an.
    laeuft("2c nur den Lebensbalken auffrischen (zweiter Balken)",
        lebenModul.auffrischen, knopf, knopf.zustand.charakter,
        "indikatoren")
    local b2 = Balken2()
    wahr("2c der zweite Balken entstand nicht", b2 ~= nil)
    wahr("2c der zweite Balken hat keine Maske", b2 and b2.maskeDa ~= nil)
    pruefe("2c MaskeStellen hat den Maskenradius mitgesetzt",
        knopf.flaeche._sanaMaske and knopf.flaeche._sanaMaske.radius, 11)
    pruefe("2c der zweite Balken hat eine eigene Maske",
        b2 and b2.maskeDa, knopf.teile.grundMaske)

    -- Und wieder weg: die folgenden Abschnitte sollen einen Balken
    -- vorfinden und nicht zwei.
    welt.kampf = false
    laeuft("2c nach dem Kampf nachholen", S.kern.kampf.Nachholen)
    wahr("2c der zweite Balken lässt sich nicht entfernen",
        V.Entfernen("gruppe", KLEB2))
    laeuft("2c zweiten Balken stilllegen",
        S.rahmen.knopf.AlleAuffrischen, "indikatoren")
    pruefe("2c der zweite Balken steht noch in der Vorlage",
        V.Finden("gruppe", KLEB2), nil)
end

-- (3) DIE GLANZKANTE HAENGT SICH GENAUSO NUR AN.
--
-- Dieselbe Frage, zweite Stelle: GlanzStellen holt A.Maske beim
-- ANLEGEN der beiden Texturen, also beim ersten Einschalten. Darum
-- muss es der ERSTE Glanzaufruf sein.
--
-- ANGEHAKT WIRD DIREKT AM EINTRAG und nicht über V.Setzen: V.Setzen
-- stösst die Hörer der Vorlage an, Rahmen/Gruppe.lua legt neu aus,
-- und dabei liefe der ganze Modulsatz -- der Ressourcenbalken
-- stellte den Radius wieder richtig, und die Frage wäre keine mehr.
-- Dass der SETZER den Haken annimmt, messen die Zeilen weiter unten
-- (glanzStaerke und das Abschalten gehen über V.Setzen).
pruefe("2c die Glanzkante bestand schon -- die Probe greift nicht",
    balken.glanzLinie, nil)
lebenE.glanz = true
if lebenModul then
    laeuft("2c nur den Lebensbalken auffrischen", lebenModul.auffrischen,
        knopf, knopf.zustand.charakter, "aussehen")
    wahr("2c keine Glanzmaske nach dem Einzelauffrischen",
        balken.glanzMaske ~= nil)
    -- DIE SCHARFE FRAGE, zum zweiten Mal. Genau das hat in 0.9.2 der
    -- Ressourcenbalken falsch gemacht: er holte A.Maske MIT seinem
    -- eigenen Rückfallradius 4 und zog den eben gestellten Wert
    -- zurück. Wer sich nur anhängt, bestimmt den Radius nicht -- und
    -- seit 0.54.0 ist der Lebensbalken selbst nur noch Anhänger.
    pruefe("2c GlanzStellen hat den Maskenradius mitgesetzt",
        knopf.flaeche._sanaMaske and knopf.flaeche._sanaMaske.radius, 11)
    -- UND ES IST DIE MASKE VON Module/Grund. Eine eigene zweite
    -- Maske hätte denselben Radius und fiele oben nicht auf -- hier
    -- fällt sie auf.
    pruefe("2c die Glanzkante hat eine zweite Maske angelegt",
        balken.glanzMaske, knopf.teile.grundMaske)
end

laeuft("2c Glanz einschalten", S.rahmen.knopf.Auffrischen, knopf, "aussehen")
local gl, gs = balken.glanzLinie, balken.glanzSchimmer
wahr("2c keine Glanzlinie nach dem Einschalten", gl ~= nil)
wahr("2c kein Glanzschimmer nach dem Einschalten", gs ~= nil)
if gl and gs then
    -- (2) DIE KNOPFMASKE, und zwar DIESELBE wie beim Lebensbalken.
    -- Seit 0.9.2 gibt es EINE Maske je Knopf. Ohne Maske stünden Linie
    -- und Schimmer über die runden Ecken hinaus -- eine weiße Linie
    -- quer über die abgeschnittene Ecke.
    --
    -- Der Balken merkt sie sich seit 0.54.0 als balken.glanzMaske,
    -- und das muss DIESELBE sein wie balken.maskeDa: beide holen
    -- A.Maske(knopf.flaeche), und die gibt es je Knopf nur einmal.
    local lm = balken.glanzMaske
    wahr("2c keine Lebensmaske -- Vergleich nicht möglich", lm ~= nil)
    pruefe("2c Glanzmaske und Balkenmaske sind zwei verschiedene",
        balken.glanzMaske, balken.maskeDa)
    if lm then
        pruefe("2c Glanzlinie ohne Maske", #(gl._masken or {}), 1)
        pruefe("2c Glanzschimmer ohne Maske", #(gs._masken or {}), 1)
        pruefe("2c Glanzlinie an einer ANDEREN Maske als der Lebensbalken",
            (gl._masken or {})[1], lm.maske)
        pruefe("2c Glanzschimmer an einer ANDEREN Maske als der Lebensbalken",
            (gs._masken or {})[1], lm.maske)
        -- Der Radius steht weiter oben unter der Lupe -- dort, wo
        -- der Ressourcenbalken ihn noch nicht wieder richtiggestellt
        -- hat. Hier genügt: er ist nicht auf den Rückfall gefallen.
        pruefe("2c Maskenradius nach dem vollen Auffrischen", lm.radius, 11)
    end
    -- Keine Maske doppelt -- die Stube wirft dabei, zählt aber vorher.
    pruefe("2c Maske doppelt angehängt (Linie)", gl._doppelt, nil)
    pruefe("2c Maske doppelt angehängt (Schimmer)", gs._doppelt, nil)

    -- Die Kante liegt ÜBER der Füllung: ein StatusBar zeichnet seine
    -- Fülltextur, und OVERLAY ist die oberste Ebene darauf.
    pruefe("2c Glanzlinie nicht auf OVERLAY", (gl._layer or {})[1], "OVERLAY")
    pruefe("2c Glanzschimmer nicht auf OVERLAY", (gs._layer or {})[1], "OVERLAY")
    wahr("2c Glanzlinie liegt nicht über dem Schimmer",
        (gl._layer or {})[2] > (gs._layer or {})[2])

    -- Ein Bildpunkt hoch, nicht null und kein Band.
    local hoch = gl:GetHeight()
    wahr("2c Glanzlinie nicht etwa einen Bildpunkt hoch: " .. tostring(hoch),
        type(hoch) == "number" and hoch > 0.4 and hoch < 2.1)

    -- Deckkraft: 0,7 bei 100 %, voll bei 200 % -- die Zahlen des Vorgängers.
    wahr("2c Glanzlinie ohne Farbe", type(gl._vertex) == "table")
    if type(gl._vertex) == "table" then
        wahr("2c Glanzlinie nicht weiß",
            gl._vertex[1] == 1 and gl._vertex[2] == 1 and gl._vertex[3] == 1)
        wahr("2c Glanzlinie bei 100 % nicht 0,7 deckend",
            math.abs(gl._vertex[4] - 0.7) < 1e-9)
    end

    -- DER VERLAUF. Die Stube WIRFT, wenn die Farben keine
    -- ColonMixin-Objekte sind -- dass hier etwas steht, heißt also
    -- schon, dass CreateColor benutzt wurde und nicht r, g, b, a.
    local gr = gs._gradient
    wahr("2c kein Verlauf auf dem Schimmer", type(gr) == "table")
    if type(gr) == "table" then
        pruefe("2c Verlauf nicht senkrecht", gr[1], "VERTICAL")
        -- minColor ist UNTEN (Blizzard_NamePlates.lua SetUnderlineColor),
        -- also dort durchsichtig und oben voll. Die STAERKE steht
        -- nicht hier, sondern in der Scheitelfarbe -- Begründung bei
        -- SchimmerStellen in Module/Lebensbalken.lua. Der Verlauf
        -- selbst läuft immer von 0 auf 1.
        pruefe("2c Verlauf unten nicht durchsichtig", gr[2].a, 0)
        -- DIE STAERKE STEHT IM VERLAUF. In 0.11.0 stand sie in der
        -- Scheitelfarbe und der Verlauf lief auf 1 -- der spätere
        -- SetGradient hat die Scheitelfarbe aber überschrieben
        -- (derselbe Kanal), und der Regler war im Spiel wirkungslos.
        wahr("2c Verlauf oben bei 100 % nicht 0,24 deckend: "
            .. tostring(gr[3].a),
            math.abs(gr[3].a - 0.24) < 1e-9)
    end
    -- UND DER SCHIMMER TRAEGT KEINE SCHEITELFARBE MEHR. Nicht bloss
    -- "sie steht nicht da" -- die Attrappe löscht sie beim
    -- SetGradient, wie das Spiel. Eine Zeile, die sie trotzdem setzte,
    -- wäre entweder folgenlos (nach dem Verlauf) oder sie loeschte
    -- den Verlauf (davor). Beides fällt hier auf.
    pruefe("2c der Schimmer trägt doch eine Scheitelfarbe",
        gs._vertex, nil)
    -- Die LINIE dagegen hat ihre: sie hat keinen Verlauf.
    wahr("2c die Glanzlinie hat keine Scheitelfarbe mehr",
        type(gl._vertex) == "table")
    pruefe("2c Glanzlinie nach dem Einschalten unsichtbar", gl:GetAlpha(), 1)
    pruefe("2c Glanzschimmer nach dem Einschalten unsichtbar", gs:GetAlpha(), 1)

    wahr("2c Glanzstärke 200 lässt sich nicht stellen",
        V.Setzen("gruppe", KLEB, "glanzStaerke", 200))
    laeuft("2c Glanz auf 200 %", S.rahmen.knopf.Auffrischen, knopf, "aussehen")
    wahr("2c Glanzlinie bei 200 % nicht voll deckend",
        math.abs(gl._vertex[4] - 1) < 1e-9)
    wahr("2c Schimmer bei 200 % nicht doppelt so stark: "
        .. tostring(gs._gradient[3].a),
        math.abs(gs._gradient[3].a - 0.48) < 1e-9)
    -- Und unten bleibt er bei JEDER Stärke durchsichtig.
    pruefe("2c Verlauf bei 200 % unten nicht durchsichtig",
        gs._gradient[2].a, 0)
    wahr("2c Glanzstärke zurückstellen misslingt",
        V.Setzen("gruppe", KLEB, "glanzStaerke", 100))

    wahr("2c Glanz abhaken misslingt", V.Setzen("gruppe", KLEB, "glanz", false))
    laeuft("2c Glanz abschalten", S.rahmen.knopf.Auffrischen, knopf, "aussehen")
    pruefe("2c Glanzlinie nach dem Abschalten", gl:GetAlpha(), 0)
    pruefe("2c Glanzschimmer nach dem Abschalten", gs:GetAlpha(), 0)
end
-- HIER STAND ke2["schatten"] = false. Der Schlüssel gehört seit
-- 0.63.0 nicht mehr in den Abschnitt "aussehen", und die Probefläche,
-- die ihn jetzt trägt, ist oben schon aus der Vorlage entfernt.
wahr("2c Glanz zurückstellen misslingt", V.Setzen("gruppe", KLEB, "glanz", false))
ke2["radius"] = 4
laeuft("2c zurückstellen", S.rahmen.knopf.Auffrischen, knopf, "aussehen")

-------------------------------------------------
-- 2d. Gegenproben zur Glanzkante
--
-- Ein Client OHNE SetGradient und einer OHNE CreateColor. Ohne diese
-- Runde wäre der Rückfall auf keinem Lauf geprüft -- und ein Rückfall,
-- der nie läuft, ist einer, der beim ersten Bedarf wirft.
--
-- Gemessen wird am ERGEBNIS: der Schimmer muss unsichtbar bleiben.
-- Eine deckende weiße Fläche über der halben Balkenhöhe wäre kein
-- Schimmer, sondern ein Fehler, der im Spiel sofort auffällt.
-------------------------------------------------
for _, fall in ipairs({
    {"2d ohne SetGradient", {ohneMethode = {SetGradient = true}}},
    {"2d ohne CreateColor", {ohneFarbe = true}},
}) do
    local marke, zusatz = fall[1], fall[2]
    local weltG = Welt(zusatz)
    local okG, SG, uG = pcall(Stube.Laden, WURZEL, DATEIEN, weltG)
    if not okG then
        melde(marke .. ": Laden wirft: " .. tostring(SG))
    else
        -- Erst festhalten, dass der Client WIRKLICH karg ist. Eine
        -- Gegenprobe, die denselben Weg nimmt wie der Hauptlauf,
        -- beweist nichts.
        local probe = uG.CreateFrame("Frame"):CreateTexture()
        if zusatz.ohneFarbe then
            pruefe(marke .. ": CreateColor ist doch da",
                type(uG.CreateColor), "nil")
        else
            pruefe(marke .. ": SetGradient ist doch da",
                type(probe.SetGradient), "nil")
        end

        Feuern(uG, weltG, "PLAYER_LOGIN")
        Feuern(uG, weltG, "PLAYER_ENTERING_WORLD")
        local kG = nil
        for k in pairs(SG.rahmen.knopf.alle) do kG = kG or k end
        wahr(marke .. ": kein Knopf", kG ~= nil)
        if kG then
            -- SEIT 0.54.0 BRAUCHT ES EINEN EINTRAG: ohne ihn gibt es
            -- gar keinen Balken und damit auch keine Glanzkante --
            -- die ganze Gegenprobe wäre still grün.
            local eG, bG = LebensbalkenLegen(SG, kG, {glanz = true})
            wahr(marke .. ": der Lebensbalken kam nicht in die Vorlage",
                type(eG) == "table")
            wahr(marke .. ": kein Lebensbalken", bG ~= nil)
            laeuft(marke .. ": Glanz einschalten",
                SG.rahmen.knopf.Auffrischen, kG, "aussehen")
            local lG = bG and bG.glanzLinie
            local sG = bG and bG.glanzSchimmer
            wahr(marke .. ": keine Glanzlinie", lG ~= nil)
            if lG and sG then
                -- Die LINIE trägt auch ohne Verlauf -- sie ist die
                -- Glanzkante, der Schimmer nur die Zugabe.
                pruefe(marke .. ": Linie bleibt unsichtbar",
                    lG:GetAlpha(), 1)
                pruefe(marke .. ": Schimmer trotz fehlendem Verlauf sichtbar",
                    sG:GetAlpha(), 0)
                pruefe(marke .. ": ein Verlauf ist doch gesetzt",
                    sG._gradient, nil)
            end
            -- Und der Bericht muss den Grund nennen, nicht schweigen.
            local gefunden = false
            for _, zeile in ipairs(SG.module.leben.Bericht(kG.rahmen) or {}) do
                if zeile:find("trägt NICHT", 1, true) then gefunden = true end
            end
            wahr(marke .. ": der Bericht nennt den Rückfall nicht", gefunden)
        end
    end
end

-------------------------------------------------
-- 2e. Ein Client OHNE Neun-Teile-Grafiken
--
-- A.KannRunden() ist in jeder anderen Welt dieses Laufs WAHR -- der
-- Rückfall war damit auf keinem Lauf geprüft. welt.ohneMethode nimmt
-- der MaskTexture SetTextureSliceMargins weg, also genau das, was
-- A.KannRunden abfragt.
--
-- Erwartet wird:
--   * GAR KEIN Schatten. Ohne Neun-Teile-Rand würde die Grafik
--     gedehnt, und das ist ein verwaschener Fleck um einen eckigen
--     Knopf -- schlechter als kein Schatten.
--   * Die Glanzkante schon, aber OHNE Maske: die Ecken sind hier
--     ohnehin eckig, es gibt also nichts abzuschneiden.
-------------------------------------------------
do
    local weltR = Welt({ohneMethode = {SetTextureSliceMargins = true}})
    local okR, SR, uR = pcall(Stube.Laden, WURZEL, DATEIEN, weltR)
    if not okR then
        melde("2e Laden ohne Neun-Teile-Grafik wirft: " .. tostring(SR))
    else
        -- Erst festhalten, dass dieser Client WIRKLICH karg ist.
        pruefe("2e KannRunden sagt doch ja", SR.kern.aussehen.KannRunden(), false)
        pruefe("2e A.Maske liefert doch eine Maske",
            SR.kern.aussehen.Maske(uR.CreateFrame("Frame")), nil)

        Feuern(uR, weltR, "PLAYER_LOGIN")
        Feuern(uR, weltR, "PLAYER_ENTERING_WORLD")
        local kR = nil
        for k in pairs(SR.rahmen.knopf.alle) do kR = kR or k end
        wahr("2e kein Knopf", kR ~= nil)
        if kR then
            -- Glanz UND Schatten stehen seit 0.63.0 beide im EINTRAG --
            -- der Glanz in dem des Lebensbalkens, der Schatten in dem
            -- der Fläche. Genau die Trennung, die Abschnitt 2c
            -- beschreibt, und hier wird sie zum zweiten Mal gefahren,
            -- auf einem Client ohne Maskentechnik.
            local _, bR = LebensbalkenLegen(SR, kR, {glanz = true})
            wahr("2e kein Lebensbalken ohne Maskentechnik", bR ~= nil)
            local flR = FlaecheLegen(SR, kR)
            wahr("2e die Fläche kam nicht in die Vorlage",
                type(flR) == "table")
            laeuft("2e Schatten und Glanz einschalten",
                SR.rahmen.knopf.Auffrischen, kR, "aussehen")
            -- GAR KEIN SCHATTEN AN DER FLAECHE. Bis 0.62.0 stand hier
            -- kR.teile.schatten -- derselbe Rückfall, nur am Knopf;
            -- A.Schatten gibt ohne SetTextureSliceMargins nichts
            -- heraus, und Rahmen/Indikator.KastenSchatten lässt es
            -- dann bei nil statt eine gedehnte Grafik hinzulegen.
            do
                local tR = FlaechenTeil(kR)
                wahr("2e kein Teil zur Fläche -- dann sagt die Zeile"
                    .. " darunter nichts", tR ~= nil)
                pruefe("2e ein Schatten auf einem Client ohne"
                    .. " Neun-Teile-Grafik", tR and tR.schatten, nil)
            end
            pruefe("2e A.Schatten liefert doch etwas",
                SR.kern.aussehen.Schatten(kR), nil)
            -- UND AUCH KEINE KNOPFMASKE: Module/Grund.lua ist ihr
            -- Besitzer, aber A.Maske gibt auf diesem Client nichts
            -- heraus. Ohne diese Zeile wäre nicht gemessen, dass der
            -- Besitzer den Rückfall verträgt -- und ein Rückfall, der
            -- nie läuft, wirft beim ersten Bedarf.
            pruefe("2e eine Knopfmaske ohne Maskentechnik",
                kR.teile.grundMaske, nil)
            -- Die Glanzkante bleibt -- nur ungeschnitten.
            wahr("2e keine Glanzlinie ohne Maskentechnik",
                bR and bR.glanzLinie ~= nil)
            if bR and bR.glanzLinie then
                pruefe("2e Glanzlinie unsichtbar", bR.glanzLinie:GetAlpha(), 1)
                pruefe("2e Glanzlinie trägt doch eine Maske",
                    #(bR.glanzLinie._masken or {}), 0)
                pruefe("2e doch eine Glanzmaske gemerkt", bR.glanzMaske, nil)
                pruefe("2e doch eine Balkenmaske gemerkt", bR.maskeDa, nil)
            end
            -- Und der Bericht muss es sagen, nicht schweigen.
            local gesagt = false
            for _, zeile in ipairs(SR.module.grund.Bericht(kR.rahmen) or {}) do
                if zeile:find("runde Ecken möglich: false", 1, true) then
                    gesagt = true
                end
            end
            wahr("2e der Grundbericht nennt den Rückfall nicht", gesagt)
        end
    end
end

-------------------------------------------------
-- 3. Ressourcenbalken
--
-- SEIT 0.53.0 SIND BALKEN UND PUNKTELEISTE ZWEI INDIKATORARTEN
-- ("ressourcen" und "punkte"), und es gibt KEINE Werksvorgabe mehr:
-- beide stehen nur im Katalog des Designers. Ohne Indikatoreintrag
-- entsteht am Knopf also nichts -- darum legt dieser Lauf vorher
-- einen Eintrag je Art in die Gruppenvorlage.
--
-- DIE PUNKTELEISTE WIRD MITGELEGT und nicht weggelassen. Nur so hat
-- die Zeile "keine Punkteleiste auf einem Gruppenknopf" noch Zähne:
-- ohne Eintrag wäre sie auch grün, wenn es die Leiste überhaupt nicht
-- mehr gäbe. Was den Gruppenknopf vom Spielerknopf unterscheidet, ist
-- allein der Riegel Sp.IstEinzel in Module/Ressourcenbalken.lua.
--
-- EBENE "flaeche" MIT ABSICHT: nur dort liegt der Balken auf
-- derselben Fläche wie der Lebensbalken, und nur dann ist "hat er
-- DIESELBE Maske" überhaupt eine Frage.
-------------------------------------------------
-- V steht seit 0.54.0 schon in Abschnitt 2: der Lebensbalken kommt
-- dort aus derselben Vorlage.
local KRES, KPKT = "ressourcenprobe", "punkteprobe"
do
    local eR = V.Hinzufuegen("gruppe", {
        kennung = KRES, art = "ressourcen", quelle = "ressourcen",
        anker = "BOTTOMLEFT", x = 0, y = 0, breite = 0, hoehe = 4,
        ebene = "flaeche",
    })
    -- type() und nicht ~= nil: V.Hinzufuegen gibt bei einer
    -- gesperrten Vorlage FALSE zurück, und false ist ungleich nil.
    wahr("3 Ressourcenindikator nicht angelegt", type(eR) == "table")
    local eP = V.Hinzufuegen("gruppe", {
        kennung = KPKT, art = "punkte", quelle = "punkte",
        anker = "BOTTOMLEFT", x = 0, y = 4, breite = 0, hoehe = 6,
        abstand = 2, ebene = "flaeche",
    })
    wahr("3 Punkteindikator nicht angelegt", type(eP) == "table")
end
S.rahmen.knopf.AlleAuffrischen("indikatoren")
S.kern.kampf.Nachholen()

-- knopf.teile.ressourcen IST EIN SATZ je Kennung und kein einzelner
-- Balken mehr (bis 0.52.1: knopf.teile.ressource). Das Modul legt den
-- Satz für JEDEN Knopf an, auch für einen ohne Eintrag -- gefragt wird
-- darum nach dem Eintrag DARIN und nicht auf nil.
local res = (knopf.teile.ressourcen or {})[KRES]
wahr("3 kein Ressourcenbalken am Gruppenknopf", res ~= nil)
-- Gruppenknopf: KEINE Klassenressourcenleiste -- obwohl der Eintrag
-- dafür oben in derselben Vorlage steht.
pruefe("3 keine Punkteleiste auf einem Gruppenknopf",
    next(knopf.teile.punkte or {}), nil)
if res then
    pruefe("3 Wert durchgereicht", res._wert, 50)
    local rt = res:GetStatusBarTexture()
    wahr("3 keine Ressourcenfarbe", rt._vertex ~= nil or res._balkenFarbe ~= nil)

    -- DIE RUNDUNG. Der Balken sass rechteckig in der unteren Ecke und
    -- ragte über die Rundung hinaus -- er holte die Maske nicht ab.
    --
    -- Gemessen wird nicht "hat irgendeine Maske", sondern "hat
    -- DIESELBE wie der Lebensbalken". Das ist die Regel aus dem
    -- eigenen Vorgänger: EINE Maske je Knopf,
    -- und alles hängt sich daran. Zwei eigene Masken wären zwei
    -- Radien, die auseinanderlaufen können -- und das sieht man erst
    -- im Spiel.
    --
    -- SEIT 0.54.0 wird der Balken über S.module.leben.Balken geholt:
    -- knopf.teile.lebensbalken ist ein SATZ je Kennung. Die Frage
    -- bleibt wörtlich dieselbe -- nur ist die Maske inzwischen
    -- Eigentum von Module/Grund.lua, und darum wird gleich auch
    -- gegen DIE verglichen.
    local leben = S.module.leben.Balken(knopf)
    local lebenTex = leben and leben:GetStatusBarTexture()
    local lebenMaske = lebenTex and (lebenTex._masken or {})[1]
    wahr("3 Lebensbalken ohne Maske -- Vergleich nicht moeglich",
        lebenMaske ~= nil)
    -- UND SIE IST DIE MASKE DES GRUNDES. Das ist der Riegel, der
    -- 0.54.0 gebraucht hat: wären es zwei Masken mit demselben
    -- Radius, bliebe der Vergleich unten grün und im Spiel liefen
    -- die Radien bei der nächsten Änderung auseinander.
    pruefe("3 die Maske des Lebensbalkens ist nicht die des Grundes",
        lebenMaske, knopf.teile.grundMaske and knopf.teile.grundMaske.maske)

    local resMaske = (rt._masken or {})[1]
    wahr("3 Ressourcenbalken ohne Maske -- er ragt ueber die Rundung",
        resMaske ~= nil)
    if lebenMaske and resMaske then
        pruefe("3 Ressourcenbalken an einer ANDEREN Maske als der"
            .. " Lebensbalken", resMaske, lebenMaske)
    end
    -- Der Grund dahinter genauso: ein ungerundeter Grund schaut unter
    -- dem gerundeten Balken hervor.
    local grundMaske = res.sanaGrund and (res.sanaGrund._masken or {})[1]
    pruefe("3 Grund des Ressourcenbalkens ohne Maske", grundMaske, lebenMaske)
    -- Und nichts darf doppelt angehängt sein; die Stube wirft dabei,
    -- zählt es aber vorher mit.
    pruefe("3 Maske doppelt angehängt", rt._doppelt, nil)
end
-- Gedankenkontrolle: der Typ wechselt, die Farbe muss nachziehen.
welt.kraftTyp, welt.kraftToken = 3, "ENERGY"
laeuft("3 UNIT_DISPLAYPOWER", Feuern, u, welt, "UNIT_DISPLAYPOWER", "player")
welt.kraftTyp, welt.kraftToken = 0, "MANA"
laeuft("3 Ressourcenbericht", S.module.ressourcen.Bericht)
laeuft("3 Ressourcen anwenden", S.module.ressourcen.Anwenden)

-- M.Eintraege(rahmen, art) STEHT AN DER STELLE VON M.Einstellung
-- (0.7.0 bis 0.52.1). Der Sinn ist derselbe: das Modul sagt selbst,
-- was seine Einstellung ist, damit die Oberfläche nicht in SanaDB
-- greifen muss. Nur IST die Einstellung jetzt die Indikatorenliste
-- der Vorlage -- den Abschnitt SanaDB["rahmen"][<r>]["ressourcen"]
-- gibt es nicht mehr, und Sp.BEREICHE führt ihn nicht.
--
-- WEGGEFALLEN IST DIE ZEILE "Einstellung füllt nicht auf": eine
-- eigene Vorgabentabelle hat dieses Modul nicht mehr und soll keine
-- haben. Was ein Eintrag ohne Zutun mitbringt, steht an EINER Stelle
-- (V.NeuerEintrag) und wird dort gemessen. Eine zweite
-- Vorgabenquelle wäre genau die zweite Wahrheit, gegen die der alte
-- Block anging.
wahr("3 M.Eintraege fehlt", type(S.module.ressourcen.Eintraege) == "function")
local resE = S.module.ressourcen.Eintraege("gruppe", "ressourcen")
pruefe("3 Einträge liefert nicht genau den einen Balken", #resE, 1)

-- UND ZWEI RAHMEN TEILEN IHRE EINSTELLUNG NICHT. Das war die
-- schärfste Zeile des alten Blocks ("zwei Rahmen teilen eine
-- Tabelle"), und sie bleibt es -- nur heißt "Einstellung" jetzt
-- "Eintrag": zwei Vorlagen, dieselbe Kennung, zwei verschiedene
-- Höhen. Gemessen am BALKEN wird dieselbe Frage noch einmal in
-- Abschnitt 5; hier geht es um die Einstellung selbst.
do
    local eS = V.Hinzufuegen("spieler", {
        kennung = KRES, art = "ressourcen", quelle = "ressourcen",
        anker = "BOTTOMLEFT", x = 0, y = 0, breite = 0, hoehe = 7,
        ebene = "flaeche",
    })
    wahr("3 Ressourcenindikator in der Spielervorlage nicht angelegt",
        type(eS) == "table")
    local spielerE = S.module.ressourcen.Eintraege("spieler", "ressourcen")
    pruefe("3 Einträge liefert für spieler nicht genau einen",
        #spielerE, 1)
    if resE[1] and spielerE[1] then
        pruefe("3 zwei Rahmen teilen eine Tabelle",
            spielerE[1] == resE[1], false)
        pruefe("3 die Gruppenvorlage trägt nicht ihre eigene Höhe",
            resE[1].hoehe, 4)
        pruefe("3 die Spielervorlage wurde von der Gruppenvorlage"
            .. " mitgezogen", spielerE[1].hoehe, 7)
    end
end

-- UND EIN ABGESCHALTETER EINTRAG ZAEHLT NICHT MEHR. Seit es keinen
-- Haken "Balken an" gibt, ist "an = false" die eine Stelle, an der
-- ein Balken aus ist -- das Sieb des Moduls muss ihn also auslassen.
-- Täte es das nicht, stünde ein abgeschalteter Balken weiter am
-- Knopf, und niemand fände den Schalter, der ihn wegnimmt.
do
    local function Zahl()
        return #S.module.ressourcen.Eintraege("gruppe", "ressourcen")
    end
    wahr("3 Balken abschalten misslingt",
        V.Setzen("gruppe", KRES, "an", false))
    pruefe("3 ein abgeschalteter Balken zählt noch", Zahl(), 0)
    wahr("3 Balken wieder anschalten misslingt",
        V.Setzen("gruppe", KRES, "an", true))
    pruefe("3 nach dem Anschalten fehlt der Balken", Zahl(), 1)
end

-------------------------------------------------
-- 4. Auren: DREI BEHAELTER JE KNOPF, seit 0.20.0
--
-- Bis 0.19.0 war es EINER mit drei Teilen darin, und die Einstellungen
-- standen in SanaDB["rahmen"][<r>]["auren"]. Drei frei positionierbare
-- Anzeigen heissen drei Behälter: alle Gruppen EINES Behälters
-- teilen seine Position, und er bemisst sich selbst (SetSize darauf
-- wirft -- die Stube wirft auch).
--
-- Die Einstellung IST jetzt die Indikatorenliste der Vorlage. Darum
-- wird hier über V.Setzen gestellt und nicht über Sp.Rahmenteil.
-------------------------------------------------
local AU = S.module.auren
-- V steht seit 0.53.0 schon in Abschnitt 3: die zwei Ressourcenarten
-- werden dort über die Vorlage gelegt.
pruefe("4 Aurenbehälter gehen", AU.Kann(), true)

local KB, KD, KE = "aurenbuffs", "aurendebuffs", "aurenentfernbar"

-- Kern/Pixel rastet jeden Versatz auf das Bildpunktgitter (bei 2560 x
-- 1440 ist eine Einheit 0,9333 Bildpunkte). Ein Vergleich auf den
-- Punkt wäre darum eine Prüfung der Rasterung und nicht der
-- Weitergabe -- eine Einheit Toleranz, so wie es designer_dry schon
-- für die Reihen tut.
local function nahP(t, ist, soll)
    if type(ist) ~= "number" or math.abs(ist - soll) > 1 then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet etwa " .. soll)
    end
end
local satz = AU.behaelter and AU.behaelter[knopf]
wahr("4 kein Behältersatz am Knopf", type(satz) == "table")

-- a) DREI VORGABE-INDIKATOREN IN DER VORLAGE, und jeder besteht
-- V.Pruefen in JEDEM Feld. Das ist die Behauptung aus 0.18.0
-- ("klassenfarbe"), angewandt auf die Vorgaben dieses Moduls: ein
-- Eintrag, dessen Feld fehlt, ist nicht derselbe wie einer, dessen
-- Feld auf false steht.
do
    local liste = AU.Eintraege("gruppe")
    pruefe("4 nicht drei Aurenindikatoren in der Gruppenvorlage",
        #liste, 3)
    local nach = {}
    for _, e in ipairs(liste) do nach[e.kennung] = e end
    for _, k in ipairs({KB, KD, KE}) do
        wahr("4 Vorgabe-Indikator " .. k .. " fehlt", nach[k] ~= nil)
        if nach[k] then
            for _, feld in ipairs(V.FELDER) do
                wahr("4 " .. k .. ": Feld " .. feld.name
                    .. " besteht V.Pruefen nicht",
                    V.Pruefen(feld, nach[k][feld.name]))
            end
        end
    end
    -- Regel 9 woertlich: jede Entfernart steht da, auch die
    -- ausgeschaltete.
    if nach[KE] then
        for _, paar in ipairs(V.ENTFERNARTEN) do
            wahr("4 " .. paar.feld .. " fehlt im Vorgabe-Indikator",
                nach[KE][paar.feld] ~= nil)
        end
        pruefe("4 entfernEnrage ist nicht aus", nach[KE].entfernEnrage, false)
    end
end

-- a2) AM ECHTEN KNOPF BAUT Rahmen/Indikator.lua NICHTS DAVON. Das
-- Raster aus Kästchen ist das Abbild für die VORSCHAU des Designers;
-- am Knopf entsteht ein AuraContainer, und beides nebeneinander hiesse
-- ein graues Kästchen über den Symbolen. Gemessen am Knopf, nicht an
-- der Absicht: Module/Indikatoren.lua fragt I.NurVorschau.
do
    local satzI = knopf.teile.indikatoren or {}
    local gefunden = 0
    for i = 1, #satzI do
        local st = satzI[i]
        if st and st.teil and st.teil.art == "auren" then
            gefunden = gefunden + 1
        end
        if st and st.eintrag and st.eintrag.art == "auren" then
            gefunden = gefunden + 1
        end
    end
    pruefe("4 am echten Knopf steht ein Vorschauabbild der Auren",
        gefunden, 0)

    -- UND DASSELBE FUER JEDE ANDERE ART, DIE AM KNOPF EIN MODUL BAUT
    -- (seit 0.43.0 ist das der Faehigkeitenbalken). Gefragt wird
    -- I.NurVorschau und kein Artname: die Zeile oben nennt "auren"
    -- noch beim Namen, weil sie älter ist -- diese hier wächst von
    -- selbst mit, wenn eine siebte Art dazukommt.
    local vorschauArten = 0
    local amKnopf = 0
    for _, art in ipairs(S.rahmen.indikator.ARTEN) do
        if S.rahmen.indikator.NurVorschau(art) then
            vorschauArten = vorschauArten + 1
            for i = 1, #satzI do
                local st = satzI[i]
                if st and st.teil and st.teil.art == art then
                    amKnopf = amKnopf + 1
                end
            end
        end
    end
    wahr("4 keine einzige Art baut am Knopf ein Modul"
        .. " -- dann weiss die Zeile darunter nichts", vorschauArten > 0)
    pruefe("4 am echten Knopf steht ein Vorschauabbild einer Art,"
        .. " die dort ein Modul baut", amKnopf, 0)
    -- GEGENPROBE: die anderen Indikatoren sind sehr wohl da -- sonst
    -- wäre die Zeile oben auch grün, wenn gar nichts gebaut würde.
    wahr("4 am echten Knopf steht gar kein Indikator", #satzI > 0)
end

-- b) DREI GETRENNTE BEHAELTER, und jeder trägt GENAU EINEN Teil.
if type(satz) == "table" then
    local zahl = 0
    for _ in pairs(satz) do zahl = zahl + 1 end
    pruefe("4 nicht drei Behälter am Knopf", zahl, 3)

    local rahmen = {}
    for _, k in ipairs({KB, KD, KE}) do
        local b = satz[k]
        wahr("4 kein Behälter für " .. k, type(b) == "table")
        if type(b) == "table" then
            rahmen[k] = b.rahmen
            wahr("4 " .. k .. ": Behälter hat keine Charakter",
                b.rahmen._einheit ~= nil)
        end
    end
    -- DREI VERSCHIEDENE Rahmenobjekte. Ohne diese Zeile wäre "drei
    -- Behälter" auch wahr, wenn dreimal derselbe eingetragen wäre --
    -- und genau das ist der Fehler, den der Umbau behebt.
    wahr("4 zwei Einträge teilen einen Behälter",
        rahmen[KB] ~= rahmen[KD] and rahmen[KD] ~= rahmen[KE]
        and rahmen[KB] ~= rahmen[KE])

    -- JEDES MAL FRISCH GEHOLT, nicht einmal gemerkt.
    --
    -- Seit 0.20.1 erzwingt eine Änderung an quelle, laufzeit, stapel
    -- oder wischer einen NEUBAU des Behälters (Module/Auren.BAUFELDER)
    -- -- eine gemerkte Gruppentabelle zeigt danach auf den
    -- stillgelegten alten, und jede Behauptung darüber misst einen
    -- Rahmen, den im Spiel niemand mehr sieht. Genau daran sind beim
    -- Einbau vier Behauptungen aufgelaufen, und sie hatten recht.
    local function Satz() return AU.behaelter[knopf] or {} end
    local function Gr(kennung)
        local b = Satz()[kennung]
        return (b and b.rahmen and b.rahmen._gruppen) or {}
    end
    local function Pl(kennung)
        local b = Satz()[kennung]
        return (b and b.rahmen and b.rahmen._plaetze) or {}
    end
    local gB = setmetatable({}, {__index = function(_, k) return Gr(KB)[k] end})
    local gD = setmetatable({}, {__index = function(_, k) return Gr(KD)[k] end})
    local pE = setmetatable({}, {__index = function(_, k) return Pl(KE)[k] end})
    wahr("4 Gruppe buffs fehlt", gB["buffs"] ~= nil)
    wahr("4 Gruppe debuffs fehlt", gD["debuffs"] ~= nil)
    wahr("4 Platz entfernbar fehlt", pE["entfernbar"] ~= nil)
    -- UND JEDER BEHAELTER NUR SEINEN Teil: ein Behälter mit zwei
    -- Teilen wäre der alte Zustand unter neuem Namen.
    pruefe("4 der Buffbehälter hat auch debuffs", gB["debuffs"], nil)
    pruefe("4 der Debuffbehälter hat auch buffs", gD["buffs"], nil)
    pruefe("4 der Entfernbehälter hat eine Gruppe",
        next(rahmen[KE] and rahmen[KE]._gruppen or {}), nil)

    -- JEDER FILTERTEXT NENNT SEINE ART (0.73.1). RAID_PLAYER_DISPELLABLE
    -- ist ein ZUSATZ zu HELPFUL oder HARMFUL und keine Art; allein
    -- gesetzt findet der Platz im Spiel keinen Schwaechungszauber --
    -- gemeldet als "weder Symbol noch overlay, nichts erscheint im
    -- echten Kampf". Die Stube bildet Blizzards Aurensuche nicht nach;
    -- pruefbar ist nur, dass das Wort dasteht. Gemessen wird am
    -- GANZEN WORT: eine Teilsuche faende HARMFUL nie falsch, aber
    -- HELPFUL auch in einem Wort, das es nur enthaelt.
    do
        local function Worte(text)
            local w = {}
            if type(text) == "string" then
                for wort in text:gmatch("[^|]+") do w[wort] = true end
            end
            return w
        end
        local faelle = {
            {"buffs", gB["buffs"], "HELPFUL"},
            {"debuffs", gD["debuffs"], "HARMFUL"},
            {"entfernbar", pE["entfernbar"], "HARMFUL"},
        }
        for _, fall in ipairs(faelle) do
            local w = Worte(fall[2] and fall[2].filter)
            wahr("4 der Filtertext von " .. fall[1] .. " nennt "
                .. fall[3] .. " nicht: "
                .. tostring(fall[2] and fall[2].filter), w[fall[3]] == true)
        end
        local wE = Worte(pE["entfernbar"] and pE["entfernbar"].filter)
        wahr("4 entfernbar fragt nicht mehr nach Entfernbarem",
            wE["RAID_PLAYER_DISPELLABLE"] == true)
    end

    -- Der teuerste Befund: includeSpellIDs darf bei schädlichen Auren
    -- auf Verbündeten NIE gesetzt werden -- die Gruppe bliebe leer.
    -- UND ZWAR AUCH DANN NICHT, WENN DAS FELD BELEGT IST: entschieden
    -- wird nach der QUELLE, nicht danach, ob etwas dasteht.
    laeuft("4 Kennungen auf einen Debuff schreiben",
        V.Setzen, "gruppe", KD, "kennungen", "774 8936")
    laeuft("4 anwenden", AU.Anwenden, knopf)
    do
        local o = gD["debuffs"] and gD["debuffs"].optionen or {}
        local cf = o.candidateFilters or {}
        pruefe("4 debuffs mit includeSpellIDs", cf.includeSpellIDs, nil)
    end
    laeuft("4 Kennungen wieder weg", V.Setzen, "gruppe", KD, "kennungen", "")

    -- DIE KENNUNGEN AUF DEM BUFFEINTRAG, wo sie erlaubt sind -- und
    -- LEER HEISST "NICHT FILTERN", nicht "nichts zeigen". Eine LEERE
    -- includeSpellIDs-Karte wiese jede Aura ab
    -- (DoesAuraPassCandidateFilters fragt "not includeSpellIDs[id]"),
    -- die Gruppe bliebe also leer. Darum wird sie nur gesetzt, wenn
    -- etwas darin steht.
    do
        local function Karte()
            local o = gB["buffs"] and gB["buffs"].optionen or {}
            return (o.candidateFilters or {}).includeSpellIDs
        end
        laeuft("4 Kennungen leer", V.Setzen, "gruppe", KB, "kennungen", "")
        laeuft("4 anwenden", AU.Anwenden, knopf)
        pruefe("4 eine leere Kennungsliste setzt includeSpellIDs",
            Karte(), nil)
        -- Eine Zeile ohne eine einzige Zahl ist genauso leer.
        laeuft("4 Kennungen ohne Zahl", V.Setzen, "gruppe", KB, "kennungen",
            "keine Ahnung")
        laeuft("4 anwenden", AU.Anwenden, knopf)
        pruefe("4 eine Zeile ohne Zahl setzt includeSpellIDs", Karte(), nil)
        -- GEGENPROBE: mit Zahlen wird sie gesetzt, und zwar genau mit
        -- ihnen. Ohne diese Zeilen wäre "leer setzt nichts" auch
        -- wahr, wenn nie etwas gesetzt würde.
        laeuft("4 Kennungen gefüllt", V.Setzen, "gruppe", KB, "kennungen",
            "774, 8936 774")
        laeuft("4 anwenden", AU.Anwenden, knopf)
        local k = Karte()
        wahr("4 gefüllte Kennungen setzen includeSpellIDs nicht",
            type(k) == "table")
        if type(k) == "table" then
            pruefe("4 Kennung 774 fehlt", k[774], true)
            pruefe("4 Kennung 8936 fehlt", k[8936], true)
            pruefe("4 eine Kennung zu viel", k[1], nil)
            local zahl = 0
            for _ in pairs(k) do zahl = zahl + 1 end
            pruefe("4 eine doppelt genannte Kennung zählt zweimal", zahl, 2)
        end
        laeuft("4 Kennungen zurück", V.Setzen, "gruppe", KB, "kennungen", "")
        laeuft("4 anwenden", AU.Anwenden, knopf)
    end

    -- c) JEDER SITZT AN SEINER EIGENEN POSITION. Gemessen am
    -- Ankerpunkt, den Kern/Pixel gesetzt hat -- nicht am Merkzettel
    -- des Moduls.
    laeuft("4 Buffs nach TOP legen", V.Setzen, "gruppe", KB, "anker", "TOP")
    laeuft("4 Buffs x", V.Setzen, "gruppe", KB, "x", 7)
    laeuft("4 Buffs y", V.Setzen, "gruppe", KB, "y", -9)
    laeuft("4 Debuffs nach BOTTOM legen", V.Setzen, "gruppe", KD, "anker",
        "BOTTOM")
    laeuft("4 Debuffs x", V.Setzen, "gruppe", KD, "x", -5)
    laeuft("4 anwenden", AU.Anwenden, knopf)
    local function Punkt(b)
        local pk = b and b.rahmen and b.rahmen._punkte or nil
        return pk and pk[#pk] or nil
    end
    local pB, pD = Punkt(satz[KB]), Punkt(satz[KD])
    wahr("4 kein Punkt am Buffbehälter", type(pB) == "table")
    if type(pB) == "table" and type(pD) == "table" then
        pruefe("4 Buffanker nicht gesetzt", pB[1], "TOP")
        nahP("4 Buff-x nicht gesetzt", pB[4], 7)
        nahP("4 Buff-y nicht gesetzt", pB[5], -9)
        -- Und der ANDERE hat seinen eigenen: ohne diese Zeile wäre
        -- die Probe auch grün, wenn alle drei an derselben Stelle
        -- hängen.
        pruefe("4 Debuffanker vom Buff mitgezogen", pD[1], "BOTTOM")
        nahP("4 Debuff-x vom Buff mitgezogen", pD[4], -5)
    end
    -- Der PLATZ trägt seine Geometrie selbst (er darf bemasst
    -- werden); der Behälter darunter bleibt, wo er entstanden ist.
    laeuft("4 Entfernbares nach LEFT", V.Setzen, "gruppe", KE, "anker", "LEFT")
    laeuft("4 Entfernbares x", V.Setzen, "gruppe", KE, "x", 3)
    laeuft("4 anwenden", AU.Anwenden, knopf)
    local platz = satz[KE] and satz[KE].platz
    wahr("4 Platzrahmen nicht gemerkt", type(platz) == "table")
    if type(platz) == "table" then
        local pk = platz._punkte and platz._punkte[#platz._punkte]
        wahr("4 kein Punkt am Platz", type(pk) == "table")
        if type(pk) == "table" then
            pruefe("4 Platzanker nicht gesetzt", pk[1], "LEFT")
            nahP("4 Platz-x nicht gesetzt", pk[4], 3)
        end
    end

    -- d) DIE GRÖSSE WIRKT, und zwar an zwei Stellen: in der Auslegung
    -- der Gruppe (elementWidth) und in initializeFrame (SetSize am
    -- Aurenknopf). Beide müssen dieselbe Zahl sehen.
    laeuft("4 Symbolgröße stellen", V.Setzen, "gruppe", KB,
        "symbolGroesse", 29)
    laeuft("4 Abstand stellen", V.Setzen, "gruppe", KB, "abstand", 6)
    laeuft("4 Platzgröße stellen", V.Setzen, "gruppe", KE,
        "symbolGroesse", 33)
    laeuft("4 anwenden", AU.Anwenden, knopf)
    do
        local l = gB["buffs"] and gB["buffs"].optionen
            and gB["buffs"].optionen.layout or {}
        pruefe("4 Größe nicht in der Auslegung", l.elementWidth, 29)
        pruefe("4 Abstand nicht in der Auslegung", l.elementSpacing, 6)
        if type(platz) == "table" then
            pruefe("4 Platzgröße nicht nachgezogen", platz._breite, 33)
        end
        -- initializeFrame: die Funktion, die Blizzard mit dem fertigen
        -- Aurenknopf ruft. Sie bekommt NUR diesen Knopf -- die Schale
        -- je Rahmen und Kennung weiß, für wen sie ausstattet.
        local fn = gB["buffs"] and gB["buffs"].optionen
            and gB["buffs"].optionen.initializeFrame or nil
        wahr("4 kein initializeFrame an der Buffgruppe",
            type(fn) == "function")
        if type(fn) == "function" then
            local ak = Stube.Attrappe("AuraButton")
            laeuft("4 initializeFrame wirft", fn, ak)
            pruefe("4 Symbolgröße kommt nicht am Aurenknopf an",
                ak._breite, 29)
        end
    end

    -- e) LAUFZEIT, STAPELZAHL UND WISCHER EINZELN ABSCHALTBAR.
    -- Gemessen daran, WELCHE Setzer initializeFrame am Aurenknopf
    -- ruft -- mehr ist nicht zu haben: an die schon gebauten
    -- Aurenknoepfe kommt niemand heran.
    -- Taugt für Gruppen UND für Plätze: beide merken ihre Optionen
    -- unter demselben Feld.
    local function Ausstattung(kennung, karte, name)
        local o = karte[name] and karte[name].optionen or nil
        local fn = o and o.initializeFrame or nil
        if type(fn) ~= "function" then return nil end
        local ak = Stube.Attrappe("AuraButton")
        if not laeuft("4 initializeFrame wirft", fn, ak) then return nil end
        local gerufen = {}
        for _, r in ipairs(ak._rufe or {}) do gerufen[r.name] = true end
        return gerufen
    end
    local alles = Ausstattung(KB, gB, "buffs")
    wahr("4 Ausstattung nicht zu messen", type(alles) == "table")
    if type(alles) == "table" then
        wahr("4 Laufzeit fehlt in der Vorgabe", alles.SetDurationText)
        wahr("4 Stapelzahl fehlt in der Vorgabe", alles.SetApplicationCount)
        wahr("4 Wischer fehlt in der Vorgabe", alles.SetDurationCooldown)
    end
    for _, paar in ipairs({{"laufzeit", "SetDurationText"},
                           {"stapel", "SetApplicationCount"},
                           {"wischer", "SetDurationCooldown"}}) do
        local feld, setzer = paar[1], paar[2]
        laeuft("4 " .. feld .. " aus", V.Setzen, "gruppe", KB, feld, false)
        local g2 = Ausstattung(KB, gB, "buffs")
        if type(g2) == "table" then
            pruefe("4 " .. feld .. " abgeschaltet und doch gesetzt",
                g2[setzer], nil)
            -- UND DIE ANDEREN ZWEI SIND NOCH DA: einzeln heißt
            -- einzeln. Ohne diese Zeile wäre die Probe auch grün,
            -- wenn initializeFrame gar nichts mehr baut.
            for _, anderes in ipairs({"SetDurationText",
                "SetApplicationCount", "SetDurationCooldown"}) do
                if anderes ~= setzer then
                    wahr("4 " .. feld .. " aus nimmt auch " .. anderes
                        .. " mit", g2[anderes])
                end
            end
        end
        laeuft("4 " .. feld .. " wieder an", V.Setzen, "gruppe", KB, feld, true)
    end

    -- f) DIE ENTFERNARTEN KOMMEN IN includeDispelTypes AN -- und eine
    -- abgeschaltete ist wirklich aus (Regel 9).
    laeuft("4 anwenden", AU.Anwenden, knopf)
    local function Arten()
        local o = pE["entfernbar"] and pE["entfernbar"].optionen or {}
        local cf = o.candidateFilters or {}
        return cf.includeDispelTypes
    end
    do
        local k = Arten()
        wahr("4 keine includeDispelTypes am Platz", type(k) == "table")
        if type(k) == "table" then
            pruefe("4 Magic fehlt", k["Magic"], true)
            -- Raserei ist die Vorgabe "aus": sie darf NICHT dastehen.
            pruefe("4 Enrage ist doch dabei", k["Enrage"], nil)
        end
        -- Und die Verarbeitungsrichtlinie steht DANEBEN, nicht
        -- stattdessen: in DoesAuraPassCandidateFilters sind beides
        -- unabhängige UND-Bedingungen.
        local o = pE["entfernbar"] and pE["entfernbar"].optionen or {}
        local cf = o.candidateFilters or {}
        wahr("4 processedAuraType fehlt neben den Arten",
            cf.processedAuraType ~= nil)
    end
    laeuft("4 Magie abschalten", V.Setzen, "gruppe", KE, "entfernMagic", false)
    laeuft("4 Raserei anschalten", V.Setzen, "gruppe", KE, "entfernEnrage", true)
    laeuft("4 anwenden", AU.Anwenden, knopf)
    do
        local k = Arten()
        if type(k) == "table" then
            pruefe("4 Magie abgeschaltet und doch dabei", k["Magic"], nil)
            pruefe("4 Raserei angeschaltet und nicht dabei", k["Enrage"], true)
        end
        -- UND IN DER VORLAGE STEHT false, NICHT nil. Das ist Regel 9:
        -- Auffüllen zieht einen fehlenden Schlüssel nach, einen auf
        -- false nicht.
        local e = V.Finden("gruppe", KE)
        pruefe("4 abgeschaltete Art steht als nil in der Vorlage",
            e and e.entfernMagic, false)
    end
    laeuft("4 Magie zurück", V.Setzen, "gruppe", KE, "entfernMagic", true)
    laeuft("4 Raserei zurück", V.Setzen, "gruppe", KE, "entfernEnrage", false)

    -- UND EIN FELD, DAS GAR NICHT DASTEHT, ergibt dasselbe wie die
    -- Vorgabe aus V.NeuerEintrag. Das ist der Fall, den eine von Hand
    -- bearbeitete Datenbank herstellt -- und der Fall, in dem eine
    -- eigene Zahl in Module/Auren.lua und die Vorgabe im Designer
    -- auseinanderlaufen würden: der Haken zeigte "an", das Modul
    -- rechnete "aus", und beide Seiten hätten eine Vorgabe. Die
    -- Prüfung bliebe grün.
    do
        local e = V.Finden("gruppe", KE)
        local vorgabe = V.NeuerEintrag("probe")
        -- Alle sechs Felder weg -- genau so, wie es eine Datenbank
        -- aus 0.19.0 hergibt, deren Eintrag jemand auf "auren"
        -- umgestellt hat.
        for _, paar in ipairs(V.ENTFERNARTEN) do e[paar.feld] = nil end
        e.laufzeit, e.stapel, e.wischer = nil, nil, nil
        e.symbolGroesse, e.abstand, e.maxZahl = nil, nil, nil
        laeuft("4 anwenden ohne Felder", AU.Anwenden, knopf)
        local k = Arten()
        wahr("4 ohne Felder keine includeDispelTypes", type(k) == "table")
        if type(k) == "table" then
            for _, paar in ipairs(V.ENTFERNARTEN) do
                pruefe("4 ohne Feld weicht " .. paar.art .. " von der"
                    .. " Vorgabe ab", k[paar.art] or false,
                    vorgabe[paar.feld] or false)
            end
        end
        -- Und die Symbolgroesse: der Platz nimmt die Vorgabe, nicht 0.
        if type(platz) == "table" then
            pruefe("4 ohne Feld nicht die Vorgabegröße",
                platz._breite, vorgabe.symbolGroesse)
        end
        -- Die drei Teile des Aurenknopfes stehen ohne Feld auf der
        -- Vorgabe -- und die ist "an".
        local gE2 = Ausstattung(KE, pE, "entfernbar")
        if type(gE2) == "table" then
            pruefe("4 ohne Feld keine Laufzeit", gE2.SetDurationText,
                vorgabe.laufzeit or nil)
            pruefe("4 ohne Feld keine Stapelzahl", gE2.SetApplicationCount,
                vorgabe.stapel or nil)
            pruefe("4 ohne Feld kein Wischer", gE2.SetDurationCooldown,
                vorgabe.wischer or nil)
        end
        -- Zurück auf die Vorgaben, damit die folgenden Abschnitte
        -- einen gewöhnlichen Eintrag sehen.
        for _, paar in ipairs(V.ENTFERNARTEN) do
            e[paar.feld] = vorgabe[paar.feld]
        end
        e.laufzeit, e.stapel, e.wischer = true, true, true
        e.symbolGroesse, e.abstand, e.maxZahl = 22, 2, 0
        laeuft("4 anwenden", AU.Anwenden, knopf)
    end

    -- f2) AUS DEM SPIEL GEMELDET: "das Kästchen setzt sich, aber die
    -- Auren ändern sich nicht."
    --
    -- Laufzeit, Stapelzahl und Wischer werden in AusstattenJe gesetzt,
    -- und das läuft NUR, wenn Blizzard einen Aurenknopf baut. An einen
    -- stehenden kommt niemand heran. Die Behauptung ist darum nicht
    -- "die Einstellung steht in der Vorlage" -- das war sie, und der
    -- Nutzer sah trotzdem nichts --, sondern: DER BEHAELTER IST EIN
    -- ANDERER, und ein frisch gebauter Aurenknopf trägt den neuen
    -- Stand.
    do
        local vorher = Satz()[KB]
        local eintrag = V.Finden("gruppe", KB)
        local war = eintrag and eintrag.laufzeit
        laeuft("4 Laufzeit umschalten", V.Setzen, "gruppe", KB,
            "laufzeit", not (war == true))
        laeuft("4 anwenden", AU.Anwenden, knopf)
        local nachher = Satz()[KB]
        wahr("4 kein Behälter nach dem Umschalten", type(nachher) == "table")
        wahr("4 der Behälter wurde NICHT neu gebaut -- die Schalter"
            .. " wirken dann nur für neu gebaute Aurenknöpfe",
            type(nachher) == "table" and nachher ~= vorher)
        wahr("4 der alte Behälter ist noch an",
            vorher == nil or vorher.rahmen == nil
            or vorher.rahmen._gruppen == nil
            or vorher.rahmen._gruppen["buffs"] == nil
            or vorher.rahmen._gruppen["buffs"].an == false)

        -- UND DER NEUE KNOPF TRAEGT DEN NEUEN STAND.
        local g = Ausstattung(KB, gB, "buffs")
        wahr("4 Ausstattung nach dem Umschalten nicht zu messen",
            type(g) == "table")
        if type(g) == "table" then
            pruefe("4 der neue Aurenknopf trägt den alten Stand",
                g.SetDurationText, (not (war == true)) and true or nil)
        end

        -- Zurück.
        laeuft("4 Laufzeit zurück", V.Setzen, "gruppe", KB, "laufzeit", war)
        laeuft("4 anwenden", AU.Anwenden, knopf)
    end

    -- f3) UND EIN FELD, DAS NICHT BAUGEBUNDEN IST, BAUT NICHT NEU.
    -- Jeder Neubau kostet einen Rahmen, den WoW nicht mehr löschen
    -- kann. Wäre die Liste zu grosszuegig, sammelten sich bei jedem
    -- Reglerzug Leichen an.
    do
        local vorher = Satz()[KB]
        laeuft("4 Höchstzahl stellen", V.Setzen, "gruppe", KB, "maxZahl", 7)
        laeuft("4 anwenden", AU.Anwenden, knopf)
        wahr("4 die Höchstzahl hat einen Neubau ausgelöst",
            Satz()[KB] == vorher)
        local o = gB["buffs"] and gB["buffs"].optionen
        pruefe("4 die Höchstzahl kam nicht an",
            o and o.maxFrameCount, 7)
        laeuft("4 Höchstzahl zurück", V.Setzen, "gruppe", KB, "maxZahl", 0)
        laeuft("4 anwenden", AU.Anwenden, knopf)
    end

    -- g) DER FILTERTEXT: "nur eigene" schaltet HELPFUL|PLAYER auf
    -- HELPFUL um, und zwar nachziehbar (SetAuraGroupFilterString).
    do
        local vorher = gB["buffs"] and gB["buffs"].filter
        laeuft("4 nur eigene aus", V.Setzen, "gruppe", KB, "nurEigene", false)
        laeuft("4 anwenden", AU.Anwenden, knopf)
        local nachher = gB["buffs"] and gB["buffs"].filter
        wahr("4 der Filtertext hat sich nicht geändert", vorher ~= nachher)
        pruefe("4 der Filtertext nennt noch PLAYER",
            type(nachher) == "string" and nachher:find("PLAYER") ~= nil, false)
        laeuft("4 nur eigene zurück", V.Setzen, "gruppe", KB, "nurEigene", true)
        laeuft("4 anwenden", AU.Anwenden, knopf)
    end

    -- h) DIE HOECHSTZAHL: 0 heißt unbegrenzt und muss als nil
    -- ankommen -- eine 0 wäre "zeige keinen einzigen".
    do
        laeuft("4 Höchstzahl 4", V.Setzen, "gruppe", KB, "maxZahl", 4)
        laeuft("4 anwenden", AU.Anwenden, knopf)
        local o = gB["buffs"] and gB["buffs"].optionen or {}
        pruefe("4 Höchstzahl nicht nachgezogen", o.maxFrameCount, 4)
        laeuft("4 Höchstzahl 0", V.Setzen, "gruppe", KB, "maxZahl", 0)
        laeuft("4 anwenden", AU.Anwenden, knopf)
        pruefe("4 die 0 kommt als 0 an statt als nil", o.maxFrameCount, nil)
    end

    -- h2) DER STAND MUSS GEMERKT SEIN, sonst kann /sana auren nicht
    -- sagen, welcher Teil sich gesperrt hat. Der Behälter trägt nach
    -- dem ersten AddAuraGroup einen verbotenen Aspekt; laut Doku
    -- sperrt er nur Auslegungsskripte, gemessen ist das nur in der
    -- Attrappe. Steht hier ein "nein", sperrt er mehr -- und dann
    -- wirken die Maße wieder erst nach /reload.
    laeuft("4 anwenden", AU.Anwenden, knopf)
    do
        local stand = satz[KB] and satz[KB].nachgezogen
        wahr("4 der Stand ist nicht gemerkt", type(stand) == "table")
        if type(stand) == "table" then
            for _, name in ipairs({"versatz", "zeilenbreite", "lage",
                "filtertext", "filter"}) do
                pruefe("4 nicht nachgezogen: " .. name, stand[name], true)
            end
        end
        local standE = satz[KE] and satz[KE].nachgezogen
        if type(standE) == "table" then
            pruefe("4 nicht nachgezogen: platzMass", standE.platzMass, true)
            pruefe("4 nicht nachgezogen: filter (Platz)", standE.filter, true)
            -- Ein PLATZ hat keine Auslegung und keine Zeilenbreite --
            -- dort darf gar nichts stehen, sonst wäre der Bericht
            -- irreführend.
            pruefe("4 der Platz hat doch eine Auslegung", standE.lage, nil)
            pruefe("4 der Platz hat doch eine Zeilenbreite",
                standE.zeilenbreite, nil)
        end
    end

    -- h3) (0.94.0) SENKRECHT: die Gruppe wird als SPALTE ausgelegt,
    -- über die Achse des Clients, und bricht an der HÖHE des Knopfes.
    -- Zurück holt die Reihe wieder -- beide Werte werden gesetzt.
    do
        local rB = satz[KB] and satz[KB].rahmen
        wahr("4h3 kein Behälter der Buffs", rB ~= nil)
        if rB then
            pruefe("4h3 INSTRUMENT: die Achse steht schon senkrecht",
                rB._achse, 0)
            pruefe("4h3 waagerecht bricht nicht an der Knopfbreite",
                rB._zeilenbreite, knopf:GetWidth())
            pruefe("4h3 senkrecht lässt sich nicht setzen",
                V.Setzen("gruppe", KB, "senkrecht", true), true)
            laeuft("4h3 anwenden", AU.Anwenden, knopf)
            pruefe("4h3 DIE ACHSE STEHT NICHT SENKRECHT", rB._achse, 1)
            pruefe("4h3 senkrecht bricht nicht an der Knopfhöhe",
                rB._zeilenbreite, knopf:GetHeight())
            pruefe("4h3 nicht nachgezogen: achse",
                satz[KB].nachgezogen and satz[KB].nachgezogen.achse, true)
            V.Setzen("gruppe", KB, "senkrecht", false)
            laeuft("4h3 anwenden", AU.Anwenden, knopf)
            pruefe("4h3 zurück steht die Achse nicht waagerecht",
                rB._achse, 0)
            pruefe("4h3 zurück bricht nicht wieder an der Breite",
                rB._zeilenbreite, knopf:GetWidth())
        end
    end

    -- h4) (0.94.5) WAS EIN NACHBAR AUSDRÜCKLICH ZEIGT, LÄSST DER
    -- ALLGEMEINE WEG. Gemeldet: ein Dauerbuff stand in "Buffs" UND in
    -- "Dauerbuffs". Ein Buff-Indikator ohne eigene Kennungen schließt
    -- die Kennungen der anderen eingeschalteten Buff-Indikatoren aus.
    do
        local function Filter(k)
            local o = Gr(k)["buffs"] and Gr(k)["buffs"].optionen or {}
            return o.candidateFilters or {}
        end
        pruefe("4h4 INSTRUMENT: die Buffs schließen schon etwas aus",
            Filter(KB).excludeSpellIDs, nil)
        local KDAUER = "dauerprobe"
        local neu = V.Hinzufuegen("gruppe", {kennung = KDAUER, art = "auren",
            quelle = "aurenBuffs", anker = "BOTTOMLEFT", x = 2, y = 2,
            symbolGroesse = 14, abstand = 2, nurEigene = false,
            laufzeit = false, kennungen = "1126, 5232"})
        wahr("4h4 der Dauerbuff-Indikator lässt sich nicht anlegen", neu ~= nil)
        laeuft("4h4 anwenden", AU.Anwenden, knopf)
        local aus = Filter(KB).excludeSpellIDs
        wahr("4h4 DIE BUFFS SCHLIESSEN DIE KENNUNGEN DES NACHBARN NICHT AUS",
            type(aus) == "table" and aus[1126] == true and aus[5232] == true)
        pruefe("4h4 die Buffs haben plötzlich eine Einschlussliste",
            Filter(KB).includeSpellIDs, nil)
        -- Der Nachbar selbst bleibt bei seiner Liste und schließt nichts aus.
        local ein = Filter(KDAUER).includeSpellIDs
        wahr("4h4 der Nachbar hat seine Einschlussliste verloren",
            type(ein) == "table" and ein[1126] == true)
        pruefe("4h4 der Nachbar schließt etwas aus",
            Filter(KDAUER).excludeSpellIDs, nil)
        -- Die Debuffs geht das nichts an.
        local ausD = (Gr(KD)["debuffs"] and Gr(KD)["debuffs"].optionen
            and Gr(KD)["debuffs"].optionen.candidateFilters or {}).excludeSpellIDs
        wahr("4h4 die Debuffs schließen die Buffkennungen aus",
            type(ausD) ~= "table" or ausD[1126] == nil)

        -- Ausgeschaltet zählt der Nachbar nicht: sonst zeigte niemand
        -- den Buff.
        V.Setzen("gruppe", KDAUER, "an", false)
        laeuft("4h4 anwenden", AU.Anwenden, knopf)
        pruefe("4h4 ein ausgeschalteter Nachbar schließt weiter aus",
            Filter(KB).excludeSpellIDs, nil)
        V.Setzen("gruppe", KDAUER, "an", true)
        laeuft("4h4 anwenden", AU.Anwenden, knopf)
        wahr("4h4 wieder eingeschaltet schließt er nicht wieder aus",
            type(Filter(KB).excludeSpellIDs) == "table")

        -- Und entfernt ist die Ausnahme wieder weg.
        V.Entfernen("gruppe", KDAUER)
        laeuft("4h4 anwenden", AU.Anwenden, knopf)
        pruefe("4h4 nach dem Entfernen schließen die Buffs noch aus",
            Filter(KB).excludeSpellIDs, nil)
    end

    -- h5) (0.95.0) DAUERBUFFS WERDEN GELERNT, NICHT GETIPPT. Gemeldet:
    -- mit getippten Kennungen "erscheint immer noch" -- niemand pflegt
    -- eine Liste je Rang. Außerhalb des Kampfes liest das Modul die
    -- Gesamtdauer; was ab fünf Minuten läuft, ist ein Dauerbuff.
    do
        local function Filter(k)
            local o = Gr(k)["buffs"] and Gr(k)["buffs"].optionen or {}
            return o.candidateFilters or {}
        end
        local function Zahl(t2) local n = 0 for _ in pairs(t2 or {}) do n = n + 1 end return n end
        local MAL, HOT, FORM, KURZ = 5232, 774, 768, 6346
        u.SanaProfile = u.SanaProfile or {}
        u.SanaProfile.dauerbuffs = nil
        local KDAUER = "aurendauerbuffs"
        -- WIE EIN ALTER EINTRAG AUS 0.94.5: ohne das Feld "dauerbuffs",
        -- ohne Kennungen. V.Richten macht daraus "nur Dauerbuffs".
        local alt = {{kennung = KDAUER, art = "auren", quelle = "aurenBuffs"},
                     {kennung = "aurenbuffs", art = "auren", quelle = "aurenBuffs"},
                     {kennung = "aurendauerbuffs2", art = "auren",
                      quelle = "aurenBuffs", kennungen = "17"}}
        V.Richten(alt)
        pruefe("4h5 der alte Dauerbuff-Eintrag ist nicht umgezogen",
            alt[1].dauerbuffs, true)
        pruefe("4h5 ein gewöhnlicher Buff-Eintrag wurde umgezogen",
            alt[2].dauerbuffs, nil)
        pruefe("4h5 ein Eintrag mit eigenen Kennungen wurde umgezogen",
            alt[3].dauerbuffs, nil)

        local neu = V.Hinzufuegen("gruppe", {kennung = KDAUER, art = "auren",
            quelle = "aurenBuffs", anker = "BOTTOMLEFT", x = 2, y = 2,
            symbolGroesse = 14, abstand = 2, nurEigene = false,
            laufzeit = false, dauerbuffs = true})
        wahr("4h5 der Dauerbuff-Indikator lässt sich nicht anlegen", neu ~= nil)
        laeuft("4h5 anwenden", AU.Anwenden, knopf)

        -- (0.95.2) KEINE VERARBEITUNGSRICHTLINIE AM DAUERBUFF-BEHÄLTER.
        -- Gemeldet: "im Kampf werden die Long Buffs ausgeblendet" --
        -- mit der Richtlinie gilt Blizzards Regel für Schlachtzugsrahmen,
        -- und die zeigt Klassenbuffs im Kampf nicht. Der allgemeine
        -- Buff-Indikator behält sie.
        pruefe("4h5 DER DAUERBUFF-BEHÄLTER TRÄGT DIE RICHTLINIE",
            satz[KDAUER] and satz[KDAUER].richtlinie, false)
        pruefe("4h5 der Buff-Behälter hat die Richtlinie verloren",
            satz[KB] and satz[KB].richtlinie, true)
        pruefe("4h5 der Debuff-Behälter hat die Richtlinie verloren",
            satz[KD] and satz[KD].richtlinie, true)
        do
            -- Getippte Kennungen sind auch eine eigene Liste -- und der
            -- Wechsel baut den Behälter neu, die Richtlinie steht beim Bau.
            local vorher = satz[KB].rahmen
            V.Setzen("gruppe", KB, "kennungen", "774")
            laeuft("4h5 anwenden", AU.Anwenden, knopf)
            pruefe("4h5 ein Buff-Indikator mit Kennungen trägt die Richtlinie",
                satz[KB] and satz[KB].richtlinie, false)
            wahr("4h5 der Wechsel hat den Behälter nicht neu gebaut",
                satz[KB] and satz[KB].rahmen ~= vorher)
            V.Setzen("gruppe", KB, "kennungen", "")
            laeuft("4h5 anwenden", AU.Anwenden, knopf)
            pruefe("4h5 ohne Kennungen ist die Richtlinie nicht zurück",
                satz[KB] and satz[KB].richtlinie, true)
        end

        -- NICHTS GELERNT: der Dauerbuff-Indikator zeigt NICHTS (leere
        -- Einschlussliste), nicht alles -- das war der gemeldete Fehler.
        local ein0 = Filter(KDAUER).includeSpellIDs
        wahr("4h5 OHNE GELERNTES ZEIGT DER DAUERBUFF-INDIKATOR ALLES",
            type(ein0) == "table" and Zahl(ein0) == 0)
        pruefe("4h5 ohne Gelerntes schließen die Buffs schon aus",
            Filter(KB).excludeSpellIDs, nil)

        -- IM KAMPF WIRD NICHT GELERNT: die Felder sind geheim.
        welt.buffs = {["player"] = {
            {spellId = MAL, duration = 1800}, {spellId = HOT, duration = 12},
            {spellId = FORM, duration = 0}, {spellId = KURZ, duration = 299}}}
        welt.kampf = true
        pruefe("4h5 im Kampf wurde gelernt", AU.Lernen("player"), 0)
        welt.kampf = false

        -- AUSSERHALB: genau der eine mit dreißig Minuten.
        pruefe("4h5 außerhalb des Kampfes wurde nicht genau einer gelernt",
            AU.Lernen("player"), 1)
        local karte = AU.DauerKarte()
        pruefe("4h5 Mal der Wildnis ist nicht gelernt", karte[MAL], true)
        pruefe("4h5 ein HoT gilt als Dauerbuff", karte[HOT], nil)
        pruefe("4h5 eine Aura ohne Laufzeit gilt als Dauerbuff", karte[FORM], nil)
        pruefe("4h5 knapp unter fünf Minuten gilt als Dauerbuff", karte[KURZ], nil)
        pruefe("4h5 ein zweiter Lauf lernt dasselbe noch einmal",
            AU.Lernen("player"), 0)
        pruefe("4h5 die Liste steht nicht kontoweit in SanaProfile",
            u.SanaProfile.dauerbuffs, karte)

        laeuft("4h5 anwenden", AU.Anwenden, knopf)
        local ein = Filter(KDAUER).includeSpellIDs
        wahr("4h5 DER DAUERBUFF-INDIKATOR ZEIGT DAS GELERNTE NICHT",
            type(ein) == "table" and ein[MAL] == true and Zahl(ein) == 1)
        local aus = Filter(KB).excludeSpellIDs
        wahr("4h5 DIE BUFFS LASSEN DAS GELERNTE NICHT AUS",
            type(aus) == "table" and aus[MAL] == true and Zahl(aus) == 1)

        -- DER WEG ÜBER DAS EREIGNIS: UNIT_AURA lernt und zieht nach.
        welt.buffs["player"][5] = {spellId = 1243, duration = 1800}
        welt.zeit = (welt.zeit or 1000) + 5
        Feuern(u, welt, "UNIT_AURA", "player")
        pruefe("4h5 UNIT_AURA hat den neuen Dauerbuff nicht gelernt",
            karte[1243], true)
        local ein2 = Filter(KDAUER).includeSpellIDs
        wahr("4h5 nach UNIT_AURA sind die Filter nicht nachgezogen",
            type(ein2) == "table" and ein2[1243] == true)

        -- VON HAND DAZU geht weiter: getippte Kennungen kommen obendrauf.
        V.Setzen("gruppe", KDAUER, "kennungen", "17")
        laeuft("4h5 anwenden", AU.Anwenden, knopf)
        local ein3 = Filter(KDAUER).includeSpellIDs
        wahr("4h5 getippte Kennungen fehlen im Dauerbuff-Indikator",
            type(ein3) == "table" and ein3[17] == true and ein3[MAL] == true)
        V.Setzen("gruppe", KDAUER, "kennungen", "")

        -- OHNE DEN INDIKATOR IST ALLES WIE VORHER: die gelernte Liste
        -- geht nur in die Filter, wenn jemand "nur Dauerbuffs" zeigt.
        V.Setzen("gruppe", KDAUER, "an", false)
        laeuft("4h5 anwenden", AU.Anwenden, knopf)
        pruefe("4h5 ohne Dauerbuff-Indikator lassen die Buffs noch aus",
            Filter(KB).excludeSpellIDs, nil)
        V.Entfernen("gruppe", KDAUER)
        laeuft("4h5 anwenden", AU.Anwenden, knopf)
        welt.buffs = nil
        u.SanaProfile.dauerbuffs = nil
    end

    -- i) EIN AUSGESCHALTETER INDIKATOR schaltet seinen Teil ab -- und
    -- nur seinen.
    laeuft("4 Buffs aus", V.Setzen, "gruppe", KB, "an", false)
    laeuft("4 anwenden", AU.Anwenden, knopf)
    pruefe("4 Buffgruppe nicht abgeschaltet", gB["buffs"].an, false)
    pruefe("4 Debuffgruppe mitgenommen", gD["debuffs"].an, true)
    laeuft("4 Buffs wieder an", V.Setzen, "gruppe", KB, "an", true)
    laeuft("4 anwenden", AU.Anwenden, knopf)
    pruefe("4 Buffgruppe nicht wieder an", gB["buffs"].an, true)

    -- j) EIN ENTFERNTER INDIKATOR legt seinen Behälter still, und ein
    -- NEUER bekommt einen eigenen. Löschen kann WoW nicht -- mehr als
    -- abschalten ist nicht zu haben, und genau das muss geschehen.
    do
        local alterRahmen = satz[KD] and satz[KD].rahmen
        laeuft("4 Debuffs entfernen", V.Entfernen, "gruppe", KD)
        laeuft("4 anwenden", AU.Anwenden, knopf)
        pruefe("4 der Behälter des entfernten Eintrags ist noch gemerkt",
            satz[KD], nil)
        pruefe("4 der stillgelegte Behälter ist noch an",
            alterRahmen and alterRahmen._gruppen["debuffs"].an, false)
        local neu = V.Hinzufuegen("gruppe", {kennung = KD, art = "auren",
            quelle = "aurenDebuffs", anker = "TOPLEFT", x = 1, y = -1})
        wahr("4 der neue Debuffeintrag ist nicht entstanden",
            type(neu) == "table")
        laeuft("4 anwenden", AU.Anwenden, knopf)
        if type(neu) == "table" then
            local b = satz[neu.kennung]
            wahr("4 kein Behälter für den neuen Eintrag", type(b) == "table")
            if type(b) == "table" then
                wahr("4 der neue Eintrag hat den alten Behälter bekommen",
                    b.rahmen ~= alterRahmen)
            end
        end
    end

    -- k) EINE KENNUNG, DEREN QUELLE WECHSELT, bekommt einen neuen
    -- Behälter: ein Teil lässt sich nicht umwidmen (AddAuraGroup
    -- kennt kein Entfernen).
    do
        local vorher = satz[KB] and satz[KB].rahmen
        laeuft("4 Quelle wechseln", V.Setzen, "gruppe", KB, "quelle",
            "aurenEntfernbar")
        laeuft("4 anwenden", AU.Anwenden, knopf)
        local b = satz[KB]
        wahr("4 kein Behälter nach dem Quellenwechsel", type(b) == "table")
        if type(b) == "table" then
            wahr("4 der alte Behälter wurde umgewidmet", b.rahmen ~= vorher)
            wahr("4 der neue Behälter hat keinen Platz", b.platz ~= nil)
        end
        pruefe("4 der alte Behälter ist noch an",
            vorher and vorher._gruppen["buffs"].an, false)
        laeuft("4 Quelle zurück", V.Setzen, "gruppe", KB, "quelle",
            "aurenBuffs")
        laeuft("4 anwenden", AU.Anwenden, knopf)
    end
end

-- Die Dispelbilder-Schnittstelle: ohne Module/Dispelbilder.lua bleibt
-- es bei Blizzards eingebautem Rand (Stil "Border"), und die eigene
-- Tonung aus dem Feld "farbe" geht als customDispelColorMap mit.
--
-- SEIT 0.20.0 STEHT DIE DATEI IN DER TOC, also ist der Rückfall nicht
-- mehr der Normalfall -- aber er muss weiter laufen: ein Client, auf
-- dem das Modul nichts hergibt, darf nicht ohne Entfernrand enden.
-- Darum wird das Modul hier ZEITWEISE WEGGENOMMEN und danach wieder
-- hingelegt. Es wegzunehmen und liegen zu lassen wäre der Fehler, an
-- dem diese Probe beim Zusammenführen der beiden Baustaende zuerst
-- aufgelaufen ist: alles dahinter hätte den Rückfall geprüft und
-- ihn das Ergebnis genannt.
do
    local echtesModul = S.module.dispelbilder
    S.module.dispelbilder = nil
    local neuR = V.Hinzufuegen("gruppe", {kennung = "aurenrueck",
        art = "auren", quelle = "aurenDebuffs", anker = "LEFT",
        x = 0, y = 0, symbolGroesse = 18})
    wahr("4 der Rückfall-Pruefeintrag ist nicht entstanden",
        type(neuR) == "table")
    laeuft("4 anwenden ohne Dispelbilder", AU.Anwenden, knopf)
    local b = neuR and satz[neuR.kennung]
    local o = b and b.rahmen and b.rahmen._gruppen
        and b.rahmen._gruppen["debuffs"]
        and b.rahmen._gruppen["debuffs"].optionen
    local fn = o and o.initializeFrame or nil
    wahr("4 kein initializeFrame im Rückfall", type(fn) == "function")
    if type(fn) == "function" then
        local ak = Stube.Attrappe("AuraButton")
        laeuft("4 initializeFrame wirft", fn, ak)
        local optionen = nil
        for _, r in ipairs(ak._rufe or {}) do
            if r.name == "AddDispelTypeTexture" then optionen = r[2] end
        end
        wahr("4 kein AddDispelTypeTexture", type(optionen) == "table")
        if type(optionen) == "table" then
            pruefe("4 ohne Dispelbilder doch eine Bilderkarte",
                optionen.customDispelAssetMap, nil)
            pruefe("4 der Stil ist nicht Border", optionen.style,
                u.Enum.CustomAuraButtonDispelTypeTextureStyle.Border)
            wahr("4 keine eigene Farbkarte aus dem Feld farbe",
                type(optionen.customDispelColorMap) == "table")
        end
    end
    -- UND WIEDER HIN. Ohne diese Zeile prüft jede Behauptung dahinter
    -- einen Client ohne Dispelbilder.
    if type(neuR) == "table" then V.Entfernen("gruppe", neuR.kennung) end
    S.module.dispelbilder = echtesModul
    laeuft("4 anwenden mit Dispelbildern zurück", AU.Anwenden, knopf)
    wahr("4 das echte Modul ist nicht zurück",
        S.module.dispelbilder == echtesModul)
end

-- k2) DAS ARTZEICHEN GEHOERT DEM PLATZ "ENTFERNBAR" ALLEIN (0.76.1).
--
-- Gemeldet mit Bild: der Tropfen für Gift lag LINKS auf dem Debuff
-- statt rechts am Platz. Jeder Aurenknopf bekam die Bildkarte -- und
-- kein Lauf fragte je, WELCHER Knopf welchen Stil trägt (die Behebung
-- lief durch 37 grüne Durchläufe, ohne dass sich eine Zeile rührte).
--
-- Gemessen an einem frischen Aurenknopf je Teil, über dasselbe
-- initializeFrame, das Blizzard ruft.
do
    local E = u.Enum.CustomAuraButtonDispelTypeTextureStyle
    local function Rufe(optionen, ebene)
        local fn = optionen and optionen.initializeFrame
        if type(fn) ~= "function" then return nil end
        local ak = Stube.Attrappe("AuraButton")
        ak._ebene = ebene
        laeuft("4 k2 initializeFrame wirft", fn, ak)
        local raus = {}
        for _, r in ipairs(ak._rufe or {}) do
            if r.name == "AddDispelTypeTexture" then
                raus[#raus + 1] = {flaeche = r[1], optionen = r[2]}
            elseif r.name == "SetIcon" then
                raus.symbol = r[1]
            end
        end
        return raus
    end

    -- DIE GRUPPEN: Blizzards Rand, keine Bildkarte.
    local function Teil(kennung, feld, name)
        local b = satz and satz[kennung]
        local t = b and b.rahmen and b.rahmen[feld]
        return t and t[name] or nil
    end
    for _, fall in ipairs({{"debuffs", KD}, {"buffs", KB}}) do
        local g = Teil(fall[2], "_gruppen", fall[1])
        local rufe = Rufe(g and g.optionen, 7)
        wahr("4 k2 " .. fall[1] .. ": kein AddDispelTypeTexture",
            type(rufe) == "table" and #rufe == 1)
        local o = rufe and rufe[1] and rufe[1].optionen or {}
        pruefe("4 k2 " .. fall[1] .. " trägt das Artzeichen über dem Symbol",
            o.customDispelAssetMap, nil)
        pruefe("4 k2 " .. fall[1] .. ": der Stil ist nicht Border",
            o.style, E.Border)
        -- UND IHR ZAUBERSYMBOL BLEIBT SICHTBAR (0.76.2).
        wahr("4 k2 " .. fall[1] .. ": kein SetIcon",
            rufe and type(rufe.symbol) == "table")
        wahr("4 k2 " .. fall[1] .. ": das Zaubersymbol ist unsichtbar",
            rufe and rufe.symbol and rufe.symbol._alpha ~= 0)
    end

    -- DER PLATZ: das Artzeichen, und mit Flut ZWEI Flächen.
    laeuft("4 k2 Flut an", V.Setzen, "gruppe", KE, "flut", true)
    laeuft("4 k2 anwenden", AU.Anwenden, knopf)
    -- NACH dem Anwenden geholt: die Flut ist ein Baufeld, der
    -- Behälter ist also ein neuer.
    local platz = Teil(KE, "_plaetze", "entfernbar")
    local rufe = Rufe(platz and platz.optionen, 7)
    wahr("4 k2 der Platz meldet nicht Zeichen UND Flut an",
        type(rufe) == "table" and #rufe == 2)
    if type(rufe) == "table" and #rufe == 2 then
        pruefe("4 k2 der Platz hat sein Artzeichen verloren",
            rufe[1].optionen.style, E.CustomAsset)
        wahr("4 k2 der Platz hat keine Bildkarte",
            type(rufe[1].optionen.customDispelAssetMap) == "table")
        -- HINTER DEM ARTZEICHEN STEHT NICHTS (0.76.2): das
        -- Zaubersymbol ist da (SetIcon muss gerufen sein), aber
        -- durchsichtig.
        wahr("4 k2 der Platz ruft SetIcon nicht mehr",
            type(rufe.symbol) == "table")
        pruefe("4 k2 hinter dem Artzeichen steht das Zaubersymbol",
            rufe.symbol and rufe.symbol._alpha, 0)

        -- DIE FLUT LIEGT UNTER DEM AURENKNOPF. Ihr Träger ist das
        -- Elternteil der Flutfläche; der Knopf stand auf Ebene 7.
        -- Buchführung -- die Stube hat keine Zeichenreihenfolge, ob
        -- der Tropfen dann wirklich zu sehen ist, sieht nur das Auge.
        local traeger = rufe[2].flaeche and rufe[2].flaeche._eltern
        pruefe("4 k2 die Flut liegt nicht unter dem Aurenknopf",
            traeger and traeger._ebene, 6)
        local zeichen = rufe[1].flaeche and rufe[1].flaeche._eltern
        wahr("4 k2 Zeichen und Flut teilen sich einen Träger",
            zeichen ~= nil and zeichen ~= traeger)
    end

    -- IST DIE EBENE GEHEIM, BLEIBT SIE STEHEN -- kein Rechnen mit
    -- einem Geheimwert.
    welt.geheimzahlen = {[9] = true}
    local geheim = Rufe(platz and platz.optionen, 9)
    welt.geheimzahlen = nil
    local tg = geheim and geheim[2] and geheim[2].flaeche
        and geheim[2].flaeche._eltern
    wahr("4 k2 bei geheimer Ebene kein Träger", tg ~= nil)
    pruefe("4 k2 mit geheimer Ebene wurde gerechnet", tg and tg._ebene, nil)

    -- OHNE DISPELBILDER FAELLT DER PLATZ AUF DEN RAND ZURUECK -- und
    -- dann bleibt das Zaubersymbol, sonst waere es ein Rand um nichts.
    do
        local echt = S.module.dispelbilder
        S.module.dispelbilder = nil
        local ohne = Rufe(platz and platz.optionen, 7)
        S.module.dispelbilder = echt
        pruefe("4 k2 ohne Dispelbilder ist der Stil nicht Border",
            ohne and ohne[1] and ohne[1].optionen.style, E.Border)
        wahr("4 k2 ein Rand um ein unsichtbares Symbol",
            ohne and ohne.symbol and ohne.symbol._alpha ~= 0)
    end

    laeuft("4 k2 Flut zurück", V.Setzen, "gruppe", KE, "flut", false)
    laeuft("4 k2 anwenden zurück", AU.Anwenden, knopf)
end

-- l0) DER WEG DES DESIGNERS: V.Setzen ALLEIN muss durchkommen.
--
-- Alle Proben oben rufen AU.Anwenden ausdrücklich -- das tut der
-- Designer NICHT. Er schreibt über V.Setzen, und das ruft
-- V.Geaendert; dieses Modul hoert darauf (V.Horchen) und baut neu.
-- Hängt der Hörer nicht, wirkte im Spiel kein einziger Regler, und
-- jede Probe oben wäre trotzdem grün.
--
-- FUER DIE GRUPPENVORLAGE IST DIESE PROBE NICHT SCHARF, und das steht
-- hier, damit es niemand für mehr nimmt als es ist: Rahmen/Gruppe.lua
-- hat einen EIGENEN Hörer auf "gruppe" und legt dort neu aus, und das
-- endet in K.Auffrischen(..., "groesse") -- auch darüber baut dieses
-- Modul neu. Scharf wird die Frage erst am ERBEN (l0b), wo es diesen
-- zweiten Weg nicht gibt.
do
    local b = satz and satz[KB]
    if type(b) == "table" then
        -- SEIT 0.95.1 BAUT EINE NEUE SYMBOLGRÖSSE DEN BEHÄLTER NEU --
        -- der Client setzt die Größe eines Aurenknopfes nur beim Bau.
        -- Gelesen wird darum am Behälter, der JETZT gilt.
        local function Opt()
            local bb = satz[KB]
            return bb and bb.rahmen._gruppen["buffs"].optionen or {}
        end
        local alterRahmen = b.rahmen
        laeuft("4 Größe ohne Anwenden stellen", V.Setzen, "gruppe", KB,
            "symbolGroesse", 25)
        pruefe("4 V.Setzen allein kommt nicht am Behälter an",
            Opt().layout and Opt().layout.elementWidth, 25)
        wahr("4 EINE NEUE SYMBOLGRÖSSE BAUT DEN BEHÄLTER NICHT NEU",
            satz[KB] and satz[KB].rahmen ~= alterRahmen)
        pruefe("4 der alte Behälter ist noch an",
            alterRahmen._gruppen["buffs"].an, false)
        -- Und ein Knopf, den der neue Behälter ausstattet, hat die
        -- neue Größe -- das ist, was im Spiel bis zum Reload fehlte.
        do
            local fn = Opt().initializeFrame
            wahr("4 kein initializeFrame am neuen Behälter",
                type(fn) == "function")
            if type(fn) == "function" then
                local ak = Stube.Attrappe("AuraButton")
                laeuft("4 initializeFrame am neuen Behälter wirft", fn, ak)
                pruefe("4 DER NEUE AURENKNOPF HAT DIE ALTE GRÖSSE",
                    ak._breite, 25)
            end
        end
        laeuft("4 Größe zurück", V.Setzen, "gruppe", KB, "symbolGroesse", 18)
        pruefe("4 V.Setzen allein kommt nicht zurück",
            Opt().layout and Opt().layout.elementWidth, 18)
        -- Der Abstand dagegen zieht am STEHENDEN Behälter nach.
        local stehend = satz[KB] and satz[KB].rahmen
        laeuft("4 Abstand stellen", V.Setzen, "gruppe", KB, "abstand", 5)
        pruefe("4 ein neuer Abstand kommt nicht an",
            Opt().layout and Opt().layout.elementSpacing, 5)
        pruefe("4 ein neuer Abstand baut den Behälter neu",
            satz[KB] and satz[KB].rahmen, stehend)
        laeuft("4 Abstand zurück", V.Setzen, "gruppe", KB, "abstand", 2)
    end
end

-- l0b) UND EIN ERBE ZIEHT MIT. V.Geaendert meldet immer die QUELLE
-- (V.Setzen verweigert auf einem Erben), ein Knopf des Erben zeigt
-- aber dieselbe Liste. Bis 0.19.0 war das für die vier alten Arten
-- nicht so -- für die fuenfte ist es gemessen.
do
    local Sp2 = S.kern.speicher
    local kErbe = nil
    for k in pairs(S.rahmen.knopf.alle) do
        if k.rahmen == "fokus" then kErbe = k end
    end
    if not kErbe then
        melde("4 kein Fokusknopf -- Vererbung der Vorlage nicht gemessen")
    else
        local ok4 = Sp2.Erben("fokus", "vorlage", "gruppe")
        wahr("4 fokus erbt die Vorlage nicht von gruppe", ok4)
        laeuft("4 Auren am Erben anwenden", AU.Anwenden, kErbe)
        local satzE = AU.behaelter[kErbe]
        wahr("4 der Erbe hat keine Behälter", type(satzE) == "table"
            and satzE[KB] ~= nil)
        if type(satzE) == "table" and satzE[KB] then
            -- Am Behälter, der JETZT gilt (0.95.1: die Größe baut neu).
            local function OptE()
                local bb = AU.behaelter[kErbe] and AU.behaelter[kErbe][KB]
                return bb and bb.rahmen._gruppen["buffs"].optionen or {}
            end
            -- Geschrieben wird in die QUELLE, und nur dort geht es:
            laeuft("4 Größe an der Quelle stellen", V.Setzen, "gruppe", KB,
                "symbolGroesse", 27)
            pruefe("4 der Erbe zieht nicht mit",
                OptE().layout and OptE().layout.elementWidth, 27)
            laeuft("4 Größe zurück", V.Setzen, "gruppe", KB,
                "symbolGroesse", 18)
        end
        Sp2.Erben("fokus", "vorlage", nil)
    end
end

-- l) REGEL 10: EIN GELOESCHTER VORGABE-INDIKATOR KOMMT NICHT ZURUECK.
--
-- Die drei werden GENAU EINMAL je Vorlage gelegt, und der Merker dafür
-- steht in der Vorlage ("aurenGelegt"), nicht in den Vorgaben -- ein
-- Schlüssel in den Vorgaben würde von Sp.Auffuellen bei jedem Laden
-- angelegt, und ein Merker, der bei jedem Laden neu entsteht, merkt
-- nichts. Gemessen wird auf "zielziel", damit die Abschnitte oben
-- ihren Stand behalten.
do
    local ART4 = "zielziel"
    pruefe("4 die Vorlage " .. ART4 .. " ist nicht gelegt",
        V.Holen(ART4)["aurenGelegt"], true)
    local vorher4 = #AU.Eintraege(ART4)
    pruefe("4 nicht drei Aurenindikatoren in " .. ART4, vorher4, 3)
    laeuft("4 einen Vorgabe-Indikator löschen", V.Entfernen, ART4, KB)
    pruefe("4 der Indikator ist nicht weg", #AU.Eintraege(ART4), 2)
    -- Noch einmal legen -- so, wie es jeder PLAYER_LOGIN tut.
    pruefe("4 VorgabeLegen legt doch wieder", AU.VorgabeLegen(), 0)
    pruefe("4 der gelöschte Indikator ist zurückgekommen",
        #AU.Eintraege(ART4), 2)
    -- GEGENPROBE: ohne den Merker LEGT es. Ohne diese Zeile wäre die
    -- Zeile oben auch wahr, wenn VorgabeLegen nie etwas legte.
    V.Holen(ART4)["aurenGelegt"] = nil
    wahr("4 ohne Merker legt VorgabeLegen nichts", AU.VorgabeLegen() > 0)
    pruefe("4 ohne Merker ist der Indikator nicht zurück",
        #AU.Eintraege(ART4), 3)
end

-- m) EIN EINTRAG OHNE BRAUCHBARE KENNUNG IST KEIN AURENINDIKATOR.
--
-- Die Kennung ist der Schlüssel, unter dem der Behälter gemerkt
-- wird -- ohne sie wäre satz[e.kennung] ein Zugriff mit nil und damit
-- ein Lua-Fehler. V.Richten hält die Liste sauber, aber nur EINMAL je
-- Sitzung (der Merker "gerichtet"): wer danach von Hand in SanaDB
-- schreibt, kommt hier durch. Gemessen an AU.Eintraege, damit kein
-- Behälter dabei stillgelegt wird.
do
    local ART5 = "zielziel"
    local e5 = nil
    for _, x in ipairs(V.Indikatoren(ART5)) do
        if x.art == "auren" then e5 = x break end
    end
    wahr("4 kein Aurenindikator in " .. ART5 .. " zum Verbiegen", e5 ~= nil)
    if e5 then
        local alt5 = e5.kennung
        e5.kennung = 42                 -- eine Zahl, keine Zeichenkette
        pruefe("4 ein Eintrag mit unbrauchbarer Kennung gilt als"
            .. " Aurenindikator", #AU.Eintraege(ART5), 2)
        e5.kennung = ""
        pruefe("4 ein Eintrag mit leerer Kennung gilt als Aurenindikator",
            #AU.Eintraege(ART5), 2)
        e5.kennung = alt5
        pruefe("4 nach dem Zurücksetzen fehlt einer",
            #AU.Eintraege(ART5), 3)
    end
end

-- n) UND DIE SCHNITTSTELLE MIT Module/Dispelbilder.lua.
--
-- Die Datei kommt aus einer parallelen Arbeit und steht in dieser TOC
-- NICHT. Geprüft werden darum BEIDE Seiten: der Rückfall (oben) und
-- der Weg MIT ihr. Nachgestellt wird sie hier -- genau mit der
-- Schnittstelle, die verabredet ist:
--
--   S.module.dispelbilder.Karte(größe) -> Entfernart -> {asset=}
--                                          für customDispelAssetMap
--       NUR asset, seit 0.72.1 -- jedes weitere Feld macht die
--       Anzeige stumm (Module/Dispelbilder.D.Karte begründet es).
--   S.module.dispelbilder.Farben()       -> Entfernart -> ColorMixin
--                                          für customDispelColorMap
--
-- Eine Prüfung, die nur den Rückfall faehrt, prüft den Rückfall und
-- nennt ihn das Ergebnis.
do
    local gerufen = {}
    local echtes = S.module.dispelbilder
    S.module.dispelbilder = {
        Karte = function(groesse)
            gerufen.groesse = groesse
            return {["Magic"] = {asset = "Interface\\Sana\\Magic"}}
        end,
        Farben = function()
            gerufen.farben = true
            return {["Magic"] = u.CreateColor(0.2, 0.6, 1, 1)}
        end,
    }
    -- Ein NEUER Behälter, damit initializeFrame frisch gebaut wird:
    -- die Optionen gehen beim AddAuraGroup hinein.
    local neuK = V.Hinzufuegen("gruppe", {kennung = "aurenbild",
        art = "auren", quelle = "aurenEntfernbar", anker = "RIGHT",
        x = 0, y = 0, symbolGroesse = 26})
    wahr("4 der Prüfeintrag ist nicht entstanden", type(neuK) == "table")
    laeuft("4 anwenden mit Dispelbildern", AU.Anwenden, knopf)
    local b = neuK and satz[neuK.kennung]
    wahr("4 kein Behälter für den Prüfeintrag", type(b) == "table")
    if type(b) == "table" then
        local o = b.rahmen._plaetze["entfernbar"]
            and b.rahmen._plaetze["entfernbar"].optionen or nil
        local fn = o and o.initializeFrame or nil
        wahr("4 kein initializeFrame", type(fn) == "function")
        if type(fn) == "function" then
            local ak = Stube.Attrappe("AuraButton")
            laeuft("4 initializeFrame mit Dispelbildern", fn, ak)
            local optionen = nil
            for _, r in ipairs(ak._rufe or {}) do
                if r.name == "AddDispelTypeTexture" then optionen = r[2] end
            end
            wahr("4 kein AddDispelTypeTexture", type(optionen) == "table")
            if type(optionen) == "table" then
                pruefe("4 der Stil ist nicht CustomAsset", optionen.style,
                    u.Enum.CustomAuraButtonDispelTypeTextureStyle.CustomAsset)
                local karte = optionen.customDispelAssetMap
                wahr("4 keine Bilderkarte", type(karte) == "table")
                if type(karte) == "table" then
                    pruefe("4 der Pfad kommt nicht an",
                        karte["Magic"] and karte["Magic"].asset,
                        "Interface\\Sana\\Magic")
                end
                -- DIE FARBEN DES MODULS GEHEN VOR: es bringt eine je
                -- Art mit, das Feld "farbe" nur eine für alle. Zwei
                -- Quellen für dieselbe Karte wären die zweite
                -- Wahrheit.
                local farben = optionen.customDispelColorMap
                wahr("4 keine Farbkarte", type(farben) == "table")
                if type(farben) == "table" then
                    wahr("4 die Farben des Moduls gehen nicht vor",
                        farben["Magic"] ~= nil and farben["Curse"] == nil)
                end
            end
            -- UND DIE SYMBOLGROESSE GEHT AN Karte(): die Grafik muss
            -- zur Symbolgroesse passen.
            pruefe("4 Karte() bekommt nicht die Symbolgröße",
                gerufen.groesse, 26)
            wahr("4 Farben() wurde nicht gerufen", gerufen.farben == true)
        end
    end
    -- Aufraeumen: DAS ECHTE MODUL ZURUECK, nicht nil -- seit 0.20.0
    -- steht Module/Dispelbilder.lua in der TOC, und ein nil hier
    -- naehme es jedem Abschnitt dahinter weg.
    S.module.dispelbilder = echtes
    if type(neuK) == "table" then V.Entfernen("gruppe", neuK.kennung) end
    laeuft("4 anwenden nach der Nachstellung", AU.Anwenden, knopf)
end

-- n2) UND DAS ECHTE MODUL AM ECHTEN BEHAELTER.
--
-- n) stellt die Schnittstelle NACH -- das prüft, dass Module/Auren.lua
-- sie richtig benutzt, aber nicht, dass Module/Dispelbilder.lua sie
-- richtig erfuellt. Beide Haelften waren aus getrennten Baustaenden,
-- und genau an so einer Naht fallen Fehler durch: jede Seite ist für
-- sich grün. Darum hier der Weg ohne jede Nachstellung.
do
    local D = S.module.dispelbilder
    wahr("4 Module/Dispelbilder.lua ist nicht geladen", type(D) == "table")
    if type(D) == "table" then
        local neuE = V.Hinzufuegen("gruppe", {kennung = "aurenecht",
            art = "auren", quelle = "aurenEntfernbar", anker = "TOP",
            x = 0, y = 0, symbolGroesse = 22})
        wahr("4 der Echt-Pruefeintrag ist nicht entstanden",
            type(neuE) == "table")
        laeuft("4 anwenden mit dem echten Modul", AU.Anwenden, knopf)
        local b = neuE and satz[neuE.kennung]
        wahr("4 kein Behälter für den Echt-Pruefeintrag", type(b) == "table")
        if type(b) == "table" then
            local o = b.rahmen._plaetze["entfernbar"]
                and b.rahmen._plaetze["entfernbar"].optionen or nil
            local fn = o and o.initializeFrame or nil
            wahr("4 kein initializeFrame am echten Modul",
                type(fn) == "function")
            if type(fn) == "function" then
                local ak = Stube.Attrappe("AuraButton")
                laeuft("4 initializeFrame mit dem echten Modul", fn, ak)
                local optionen = nil
                for _, r in ipairs(ak._rufe or {}) do
                    if r.name == "AddDispelTypeTexture" then
                        optionen = r[2]
                    end
                end
                wahr("4 kein AddDispelTypeTexture am echten Modul",
                    type(optionen) == "table")
                if type(optionen) == "table" then
                    pruefe("4 echt: der Stil ist nicht CustomAsset",
                        optionen.style,
                        u.Enum.CustomAuraButtonDispelTypeTextureStyle
                            .CustomAsset)
                    local karte = optionen.customDispelAssetMap
                    wahr("4 echt: keine Bilderkarte", type(karte) == "table")
                    if type(karte) == "table" then
                        -- JEDE Art der Vorlage muss eine Grafik haben,
                        -- und jeder Pfad muss im eigenen Ordner liegen.
                        -- Ein Pfad daneben ist im Spiel eine leere
                        -- Fläche OHNE Fehler (es gibt keine
                        -- Existenzpruefung für Dateipfade).
                        local vorn = "Interface\\AddOns\\" .. S.ORDNER
                            .. "\\Media\\Dispel\\"
                        for _, e in ipairs(S.kern.vorlage.ENTFERNARTEN) do
                            local a = karte[e.art]
                            wahr("4 echt: " .. e.art .. " hat keine Grafik",
                                type(a) == "table"
                                and type(a.asset) == "string")
                            if type(a) == "table"
                                and type(a.asset) == "string" then
                                wahr("4 echt: " .. e.art .. " liegt nicht"
                                    .. " im eigenen Ordner (" .. a.asset
                                    .. ")", a.asset:sub(1, #vorn) == vorn)
                                -- NUR "asset" (0.72.1): jedes weitere
                                -- Feld macht die Anzeige stumm --
                                -- Begruendung in
                                -- Module/Dispelbilder.D.Karte.
                                for feld, _ in pairs(a) do
                                    wahr("4 echt: " .. e.art
                                        .. " FREMDES FELD " .. tostring(feld)
                                        .. " in der Karte", feld == "asset")
                                end
                            end
                        end
                    end
                    local farben = optionen.customDispelColorMap
                    wahr("4 echt: keine Farbkarte", type(farben) == "table")
                end
            end
        end
        if type(neuE) == "table" then
            V.Entfernen("gruppe", neuE.kennung)
        end
        laeuft("4 anwenden nach der Echt-Probe", AU.Anwenden, knopf)
    end
end

laeuft("4 Aurenbericht", AU.Bericht)
-- Pipes in Chatausgaben verdoppeln, sonst frisst |R die Farbe auf.
local okB, zeilen = pcall(AU.Bericht)
if okB and type(zeilen) == "table" then
    for _, z in ipairs(zeilen) do
        if z:match("[^|]|[^|]") then melde("4 einfacher Pipe im Bericht: " .. z) end
    end
end

-- Im Kampf darf kein Behälter entstehen; die Stube wirft dann.
welt.kampf = true
local vorher = #(welt.behaelter or {})
local kampfKnopf = nil
laeuft("4 Knopf im Kampf anlegen", function()
    kampfKnopf = S.rahmen.knopf.Anlegen(G.Halter(), "gruppe")
end)
pruefe("4 im Kampf kein Behälter dazu", #(welt.behaelter or {}), vorher)
welt.kampf = false
laeuft("4 nach dem Kampf nachholen", S.kern.kampf.Nachholen)
wahr("4 Behälter nach dem Kampf nicht nachgeholt",
    #(welt.behaelter or {}) > vorher)
-- UND ES SIND DREI DAZUGEKOMMEN, nicht einer: ein Knopf bekommt je
-- Aurenindikator einen.
pruefe("4 nach dem Kampf nicht drei Behälter dazu",
    #(welt.behaelter or {}) - vorher, 3)

-------------------------------------------------
-- 5. Einzelrahmen
-------------------------------------------------
local E = S.rahmen.charakter
pruefe("5 fünf Rahmen vorgesehen", #E.RAHMEN, 5)
local gebaut = 0
for _, r in pairs(E.rahmen) do if r.knopf then gebaut = gebaut + 1 end end
pruefe("5 fünf Rahmen gebaut", gebaut, 5)

-- NUR DAS AUSSEHEN BESTIMMT DEN ECKRADIUS.
--
-- Die Knopfmaske ist EINE je Knopf, und alle Module hängen sich
-- daran. Wer sich anhängt, hat den Radius nicht zu bestimmen -- sonst
-- setzt ihn der letzte, der läuft, und das ist der Reihenfolge der
-- Module ausgeliefert.
--
-- Genau so ging 0.9.2 schief: der Ressourcenbalken las den Radius aus
-- seinem EIGENEN Abschnitt ("ressourcen"), fand dort keinen, nahm den
-- Rückfall 4 und zog die Maske zurück, die der Lebensbalken eben auf
-- den eingestellten Wert gebracht hatte. Der Regler wirkte scheinbar
-- nicht mehr.
--
-- Diese Prüfung gilt für JEDEN Knopf und fängt damit auch den
-- nächsten Mitschreiber, nicht nur den von damals.
for schluessel, r in pairs(E.rahmen) do
    if r.knopf and r.knopf.flaeche and r.knopf.flaeche._sanaMaske then
        local soll = S.kern.speicher.Rahmenteil(schluessel, "aussehen")
        soll = type(soll) == "table" and soll.radius or nil
        if type(soll) == "number" then
            pruefe("5 " .. schluessel .. ": Maskenradius weicht vom"
                .. " eingestellten Eckradius ab",
                r.knopf.flaeche._sanaMaske.radius, soll)
        end
    end
end

-- DIE PUNKTELEISTE UND DIE RUNDUNG. Die Punkte liegen auf derselben
-- Fläche wie der Lebensbalken und brauchen die Maske genauso. Sie
-- entstehen erst, wenn die Klasse welche hat, also erst beim
-- Einrichten: eine Maske, die nur beim Anlegen gehängt wird,
-- erreicht sie nie.
--
-- SEIT 0.53.0 IST DIE LEISTE EIN INDIKATOR ohne Werksvorgabe. Ohne
-- Eintrag in der Spielervorlage entstünde gar keine, und der ganze
-- Abschnitt wäre still grün -- also wird einer gelegt.
--
-- Die REIHENFOLGE ist die Probe: erst die Leiste anlegen (der
-- Priester dieser Welt hat keine Sekundaerressource, es entstehen
-- also noch keine Punkte), DANN eine Klasse stellen, die welche hat.
-- Genau diese Lücke zwischen Anlegen und Einrichten ist die, in der
-- eine nur beim Anlegen gehängte Maske die Punkte verfehlt.
do
    local spielerR = E.rahmen["spieler"]
    local kS = spielerR and spielerR.knopf
    local eP5 = V.Hinzufuegen("spieler", {
        kennung = KPKT, art = "punkte", quelle = "punkte",
        anker = "BOTTOMLEFT", x = 0, y = 4, breite = 0, hoehe = 6,
        abstand = 2, ebene = "flaeche",
    })
    wahr("5 Punkteindikator in der Spielervorlage nicht angelegt",
        type(eP5) == "table")
    laeuft("5 Punkteleiste anlegen", S.rahmen.knopf.AlleAuffrischen,
        "indikatoren")
    S.kern.kampf.Nachholen()

    -- knopf.teile.punkte ist ein SATZ je Kennung (bis 0.52.1:
    -- knopf.teile.ressourcenpunkte, eine einzelne Leiste).
    local leisteS = kS and (kS.teile.punkte or {})[KPKT]
    wahr("5 keine Punkteleiste am Spielerknopf", leisteS ~= nil)
    -- Noch ohne Punkte: die Klasse hat keine. Ohne diese Zeile wäre
    -- die Lücke, um die es hier geht, nicht hergestellt.
    pruefe("5 der Priester hat doch schon Punkte",
        #((leisteS and leisteS.punkte) or {}), 0)

    -- Jetzt eine Klasse, die welche hat: Kombopunkte (Typ 4). Die
    -- Welt wird danach zurückgestellt, damit die folgenden
    -- Abschnitte dieselbe Lage vorfinden wie vorher.
    welt.kraftMax = {[0] = 100, [4] = 5}
    -- Combopunkte zeigt nur, wer sie braucht (0.94.3): ein Schurke.
    local klasseVorCombo = welt.klasse
    welt.klasse = "ROGUE"
    laeuft("5 Punkte einrichten", S.rahmen.knopf.Auffrischen,
        kS, "ressource")
    laeuft("5 Punkte nach Aussehen", S.rahmen.knopf.Auffrischen,
        kS, "aussehen")
    local n = #((leisteS and leisteS.punkte) or {})
    wahr("5 auch mit Kombopunkten keine Punkte angelegt", n > 0)
    pruefe("5 die Punkteleiste zählt nicht fünf Punkte",
        leisteS and leisteS.anzahl, 5)
    if n > 0 then
        -- DIE KNOPFMASKE, UND ZWAR UEBER IHREN BESITZER.
        --
        -- Bis 0.53.0 stand hier knopf.teile.leben: der Lebensbalken
        -- war der Besitzer des Maskenradius. Seit 0.54.0 ist er eine
        -- Indikatorart und kann FEHLEN -- auf diesem Spielerknopf
        -- gibt es keinen Eintrag, es gibt also keinen Balken, über
        -- den die Maske zu holen wäre. Gefragt wird darum
        -- Module/Grund.lua, und das ist genau die Änderung.
        local maskeS = kS.teile.grundMaske and kS.teile.grundMaske.maske
        wahr("5 Knopfmaske fehlt -- Vergleich nicht moeglich",
            maskeS ~= nil)
        -- UND DER KNOPF HAT WIRKLICH KEINEN LEBENSBALKEN. Ohne diese
        -- Zeile könnte die Maske auch von ihm kommen, und der Satz
        -- darüber wäre eine Behauptung ohne Deckung.
        pruefe("5 der Spielerknopf hat doch einen Lebensbalken",
            S.module.leben.Balken(kS), nil)
        for i, punkt in ipairs(leisteS.punkte) do
            local pt = punkt:GetStatusBarTexture()
            pruefe("5 Punkt " .. i .. " ohne die Knopfmaske",
                (pt._masken or {})[1], maskeS)
            pruefe("5 Grund von Punkt " .. i .. " ohne die Knopfmaske",
                punkt.sanaGrund and (punkt.sanaGrund._masken or {})[1],
                maskeS)
        end
    end
    welt.kraftMax = nil
    welt.klasse = klasseVorCombo or welt.klasse
    laeuft("5 Punkte zurückstellen", S.rahmen.knopf.Auffrischen,
        kS, "ressource")
end
for schluessel, r in pairs(E.rahmen) do
    if r.knopf then
        -- knopf.art ist WEG (bis 0.9.3: "charakter" oder "gruppe").
        -- Seit die Vorlagen je Rahmen liegen, benennt "charakter" keine
        -- Vorlage mehr -- ein Knopf mit art = "charakter" bekäme eine
        -- leere Indikatorenliste. Diese Zeile besteht darauf, dass das
        -- Feld nicht wieder auftaucht: ein zweiter Schlüsselraum neben
        -- knopf.rahmen ist genau die Fehlerquelle, die hier wegfiel.
        pruefe("5 " .. schluessel .. " hat wieder ein Feld art",
            r.knopf.art, nil)
        -- Seit 0.7.1 muss ein Knopf sagen können, WELCHER Rahmen er
        -- ist -- die Einstellungen hängen daran, seit 0.9.4 auch die
        -- Vorlage.
        pruefe("5 " .. schluessel .. " kennt seinen Rahmen nicht",
            r.knopf.rahmen, schluessel)
        -- Und die Vorlage, die daraus folgt, muss die seine sein.
        pruefe("5 " .. schluessel .. " nimmt die falsche Vorlage",
            S.kern.vorlage.ArtVon(r.knopf), schluessel)
        pruefe("5 " .. schluessel .. " Halter an UIParent", r.halter._eltern, u.UIParent)
        pruefe("5 " .. schluessel .. " Knopf am Halter", r.knopf._eltern, r.halter)
    end
end

-- Und die Listen dürfen nicht auseinanderlaufen: Kern/Speicher
-- hält die Abschnitte je Rahmen, Rahmen/Charakter.lua die fünf
-- Einzelrahmen, Rahmen/Gruppe.lua den Gruppenrahmen,
-- Rahmen/Gruppenziel.lua das Ziel des Mitglieds. Ein Schlüssel, der
-- nur in einer der Listen steht, bekäme Einstellungen, die niemand
-- stellt -- oder keine.
--
-- "gruppenziel" gehört AUSDRÜCKLICH NICHT in E.RAHMEN: diese fünf
-- baut Rahmen/Charakter.lua als Halter mit EINEM Knopf an UIParent,
-- der Zielknopf entsteht dagegen an jedem Gruppenknopf. Stünde er
-- dort, gäbe es ihn zweimal -- einmal in der Bildmitte und einmal an
-- der Gruppe.
do
    local inSp = {}
    for _, r in ipairs(S.kern.speicher.RAHMEN) do inSp[r] = true end
    for _, eintrag in ipairs(E.RAHMEN) do
        wahr("5 " .. tostring(eintrag.schluessel)
            .. " fehlt in Sp.RAHMEN", inSp[eintrag.schluessel] == true)
        inSp[eintrag.schluessel] = nil
    end
    wahr("5 \"gruppe\" fehlt in Sp.RAHMEN", inSp["gruppe"] == true)
    inSp["gruppe"] = nil
    -- Das Ziel des Mitglieds: es MUSS in Sp.RAHMEN stehen, es MUSS
    -- ein eigenes Rahmenmodul haben, und es darf NICHT in E.RAHMEN
    -- stehen.
    wahr("5 \"gruppenziel\" fehlt in Sp.RAHMEN", inSp["gruppenziel"] == true)
    inSp["gruppenziel"] = nil
    wahr("5 kein Rahmenmodul für gruppenziel",
        type(S.rahmen.gruppenziel) == "table")
    for _, eintrag in ipairs(E.RAHMEN) do
        pruefe("5 gruppenziel steht in E.RAHMEN -- dann gibt es ihn zweimal",
            eintrag.schluessel == "gruppenziel", false)
    end
    -- Die Begleiter der Gruppe (0.111.0): dasselbe wie beim Ziel.
    wahr("5 \"gruppenbegleiter\" fehlt in Sp.RAHMEN",
        inSp["gruppenbegleiter"] == true)
    inSp["gruppenbegleiter"] = nil
    wahr("5 kein Rahmenmodul für gruppenbegleiter",
        type(S.rahmen.gruppenbegleiter) == "table")
    wahr("5 \"gruppentanks\" fehlt in Sp.RAHMEN",
        inSp["gruppentanks"] == true)
    inSp["gruppentanks"] = nil
    wahr("5 kein Rahmenmodul für gruppentanks",
        type(S.rahmen.gruppentanks) == "table")
    wahr("5 \"boss\" fehlt in Sp.RAHMEN", inSp["boss"] == true)
    inSp["boss"] = nil
    wahr("5 kein Rahmenmodul für boss", type(S.rahmen.boss) == "table")
    for r in pairs(inSp) do
        melde("5 Sp.RAHMEN kennt \"" .. r .. "\", aber kein Rahmenmodul")
    end
end

-- Je Rahmen SEINE EIGENE Einstellung, und zwar wirklich getrennt.
do
    local Sp = S.kern.speicher
    -- DER ABSCHNITT "ressourcen" IST WEG (0.53.0), die Einstellung
    -- des Balkens IST sein Indikatoreintrag. Die Frage bleibt dieselbe
    -- und sie ist die schärfste dieses Abschnitts: zwei Rahmen dürfen
    -- sich nicht ins Gehege kommen ("verändert sein Aussehen auf
    -- beiden Frames"). Gestellt wird sie jetzt an ZWEI Einträgen
    -- derselben Kennung in ZWEI Vorlagen, mit zwei Höhen -- und
    -- gemessen weiter am BALKEN.
    local eB5 = V.Hinzufuegen("zielziel", {
        kennung = KRES, art = "ressourcen", quelle = "ressourcen",
        anker = "BOTTOMLEFT", x = 0, y = 0, breite = 0, hoehe = 3,
        ebene = "flaeche",
    })
    wahr("5 Ressourcenindikator in der Zielzielvorlage nicht angelegt",
        type(eB5) == "table")
    wahr("5 Spielerhöhe lässt sich nicht stellen",
        V.Setzen("spieler", KRES, "hoehe", 12))
    laeuft("5 alles auffrischen", S.rahmen.knopf.AlleAuffrischen,
        "indikatoren")
    S.kern.kampf.Nachholen()
    local kA = E.rahmen["spieler"] and E.rahmen["spieler"].knopf
    local kB = E.rahmen["zielziel"] and E.rahmen["zielziel"].knopf
    local balkenA = kA and (kA.teile.ressourcen or {})[KRES]
    local balkenB = kB and (kB.teile.ressourcen or {})[KRES]
    if balkenA and balkenB then
        -- Gemessen am BALKEN, nicht an der Vorlage: der Weg vom
        -- Eintrag bis zur Höhe des Balkens ist das, was der Nutzer
        -- gemeldet hat.
        --
        -- Mit Spielraum, nicht auf die Stelle: P.Höhe rundet auf
        -- ganze Bildpunkte, und wie groß ein Bildpunkt ist, hängt an
        -- der Auflösung. Ein Vergleich auf Gleichheit würde hier das
        -- Runden prüfen und nicht die Trennung.
        local function nah(t, ist, soll)
            if type(ist) ~= "number" or math.abs(ist - soll) > 1 then
                melde(t .. " -> " .. tostring(ist) .. ", erwartet etwa " .. soll)
            end
        end
        nah("5 Spielerbalken nicht etwa 12 hoch", balkenA._hoehe, 12)
        nah("5 Zielzielbalken vom Spielerrahmen mitgezogen",
            balkenB._hoehe, 3)
        -- UND ES SIND ZWEI VERSCHIEDENE BALKEN. Ohne diese Zeile
        -- wären die beiden darüber auch grün, wenn beide Rahmen
        -- denselben Balken trügen und die Höhen nur zufällig passten.
        pruefe("5 beide Einzelrahmen teilen einen Balken",
            balkenA == balkenB, false)
    else
        melde("5 kein Ressourcenbalken an den Einzelrahmen -- nicht gemessen")
    end
    wahr("5 Spielerhöhe lässt sich nicht zurückstellen",
        V.Setzen("spieler", KRES, "hoehe", 4))
    wahr("5 Zielzielhöhe lässt sich nicht zurückstellen",
        V.Setzen("zielziel", KRES, "hoehe", 4))
    laeuft("5 zurückstellen", S.rahmen.knopf.AlleAuffrischen, "indikatoren")

    -- Und dasselbe für "aussehen": Module/Grund.lua und
    -- Module/Lebensbalken.lua lesen denselben Abschnitt.
    --
    -- GEMESSEN WIRD AN DER KNOPFMASKE und nicht mehr am Rundrahmen des
    -- Knopfgrundes. Bis 0.62.0 stand hier kA.teile.grund.radius; den
    -- Rundrahmen hat Module/Grund mit 0.63.0 abgegeben (er gehört
    -- jetzt dem Kasten-Indikator, Abschnitt 2c). Was das Modul noch
    -- besitzt, ist die eine MASKE je Knopf -- knopf.flaeche._sanaMaske,
    -- gemerkt auch als knopf.teile.grundMaske -- und an der ist
    -- derselbe Wert zu messen. Die FRAGE ist unverändert: kommt die
    -- Vererbung von "aussehen" am EINZELNEN Rahmen an, ohne den
    -- Nachbarn mitzuziehen?
    local ga = Sp.Rahmenteil("spieler", "aussehen")
    local gb = Sp.Rahmenteil("zielziel", "aussehen")
    ga.radius, gb.radius = 9, 2
    laeuft("5 Aussehen auffrischen", S.rahmen.knopf.AlleAuffrischen, "aussehen")
    local mA = kA and kA.flaeche and kA.flaeche._sanaMaske
    local mB = kB and kB.flaeche and kB.flaeche._sanaMaske
    if mA and mB then
        pruefe("5 Spielermaske nicht Radius 9", mA.radius, 9)
        pruefe("5 Zielzielmaske vom Spielerrahmen mitgezogen",
            mB.radius, 2)
        -- UND ES IST DIESELBE MASKE, die das Modul sich gemerkt hat.
        -- Ohne diese Zeile wären die zwei darüber auch grün, wenn
        -- irgendwer sonst eine zweite Maske auf die Fläche legte --
        -- genau der Fehler, den 0.55.x einmal gekostet hat.
        pruefe("5 der Spielerknopf merkt eine andere Maske",
            kA.teile.grundMaske, mA)
    else
        melde("5 keine Knopfmaske an den Einzelrahmen -- nicht gemessen")
    end
    ga.radius, gb.radius = 4, 4
    laeuft("5 Aussehen zurückstellen", S.rahmen.knopf.AlleAuffrischen, "aussehen")

    -- Und "auren" -- SEIT 0.20.0 UEBER DIE VORLAGE UND NICHT UEBER
    -- EINEN ABSCHNITT. Die Frage ist dieselbe und sie ist die
    -- schaerfste der ganzen Datei: zwei Rahmen dürfen sich nicht ins
    -- Gehege kommen. Vorlagen liegen je Rahmen (V.ARTEN leitet sich
    -- aus Sp.RAHMEN ab), also wird die Symbolgroesse in der
    -- SPIELERVORLAGE und in der GRUPPENVORLAGE verschieden gestellt.
    --
    -- Die SYMBOLGROESSE steckt an zwei Stellen: in der Auslegung der
    -- Gruppe und in initializeFrame -- der Funktion, die Blizzard mit
    -- dem fertigen Aurenknopf aufruft. Sie bekommt NUR diesen Knopf,
    -- nicht unseren, kann also weder Rahmen noch Indikator erfragen;
    -- Module/Auren.lua merkt sich darum eine Schale je Rahmen UND
    -- Kennung. Geprüft wird, indem die gespeicherte Funktion mit
    -- einem Aurenknopf gerufen wird -- genau das, was der Behälter
    -- tut.
    local Vo = S.kern.vorlage
    local KBUFF = "aurenbuffs"
    laeuft("5 Spielersymbolgröße", Vo.Setzen, "spieler", KBUFF,
        "symbolGroesse", 31)
    laeuft("5 Gruppensymbolgröße", Vo.Setzen, "gruppe", KBUFF,
        "symbolGroesse", 13)
    laeuft("5 Auren anwenden je Rahmen", S.module.auren.Anwenden)

    local function Behaelter(k)
        local satz5 = S.module.auren.behaelter
            and S.module.auren.behaelter[k] or nil
        return satz5 and satz5[KBUFF] or nil
    end
    local function Auslegung(b)
        local g = b and b.rahmen and b.rahmen._gruppen or nil
        local o = g and g["buffs"] and g["buffs"].optionen or nil
        local l = o and o.layout or nil
        return l and l.elementWidth or nil
    end
    local function Ausstatten(b)
        local g = b and b.rahmen and b.rahmen._gruppen or nil
        local fn = g and g["buffs"] and g["buffs"].optionen
            and g["buffs"].optionen.initializeFrame or nil
        if type(fn) ~= "function" then return nil end
        local ak = Stube.Attrappe("AuraButton")
        if not laeuft("5 initializeFrame wirft", fn, ak) then return nil end
        return ak._breite
    end

    local eS, eG = Behaelter(kA), Behaelter(knopf)
    local lS, lG = Auslegung(eS), Auslegung(eG)
    if lS == nil or lG == nil then
        melde("5 keine Aurenauslegung -- nicht gemessen")
    else
        pruefe("5 Spieler-Aurenauslegung nicht 31", lS, 31)
        pruefe("5 Gruppen-Aurenauslegung vom Spielerrahmen mitgezogen", lG, 13)
    end

    local bS, bG = Ausstatten(eS), Ausstatten(eG)
    if bS == nil or bG == nil then
        melde("5 initializeFrame nicht zu bekommen -- Symbolgroesse nicht gemessen")
    else
        pruefe("5 Spieler-Aurensymbol nicht 31", bS, 31)
        pruefe("5 Gruppen-Aurensymbol vom Spielerrahmen mitgezogen", bG, 13)
    end
    laeuft("5 Symbolgröße zurück (spieler)", Vo.Setzen, "spieler", KBUFF,
        "symbolGroesse", 18)
    laeuft("5 Symbolgröße zurück (gruppe)", Vo.Setzen, "gruppe", KBUFF,
        "symbolGroesse", 18)

    -- Und prozentSkala: die Farbkurven des Lebensbalkens werden daraus
    -- gebaut. Zwei Rahmen dürfen verschieden stehen, also darf es nicht
    -- EINE Kurvenschar geben -- mit einer gewänne der Rahmen, der
    -- zuerst gezeichnet wurde, und die anderen färbten still falsch.
    local function MaxX(kurve)
        local m = nil
        for _, pkt in ipairs((kurve and kurve._punkte) or {}) do
            if m == nil or pkt[1] > m then m = pkt[1] end
        end
        return m
    end
    --
    -- SEIT 0.54.0 STEHEN "verlauf" UND "prozentSkala" IM EINTRAG und
    -- nicht mehr im Abschnitt "aussehen". Die Frage ist wörtlich
    -- dieselbe und sie bleibt die schärfste: zwei Rahmen dürfen sich
    -- nicht ins Gehege kommen. Nur heißt "Einstellung" jetzt
    -- "Eintrag" -- also zwei Vorlagen, dieselbe Kennung, zwei
    -- verschiedene Skalen.
    --
    -- Ohne diese zwei Einträge gäbe es auf keinem der beiden Knöpfe
    -- einen Lebensbalken, UnitHealthPercent bekäme nie eine Kurve,
    -- und der ganze Block wäre still ohne Messung.
    local eLA = V.Hinzufuegen("spieler", {art = "lebensbalken",
        kennung = KLEB, quelle = "lebensbalken", anker = "TOPLEFT",
        x = 0, y = 0, breite = 0, hoehe = 0, ebene = "flaeche",
        verlauf = true, prozentSkala = 1})
    local eLB = V.Hinzufuegen("zielziel", {art = "lebensbalken",
        kennung = KLEB, quelle = "lebensbalken", anker = "TOPLEFT",
        x = 0, y = 0, breite = 0, hoehe = 0, ebene = "flaeche",
        verlauf = true, prozentSkala = 100})
    wahr("5 Lebensbalken in der Spielervorlage nicht angelegt",
        type(eLA) == "table")
    wahr("5 Lebensbalken in der Zielzielvorlage nicht angelegt",
        type(eLB) == "table")
    -- ZWEI VORLAGEN, ZWEI TABELLEN. Ohne diese Zeile wären die
    -- Skalenmessungen unten auch grün, wenn beide Rahmen sich einen
    -- Eintrag teilten und die Werte nur zufällig passten.
    if type(eLA) == "table" and type(eLB) == "table" then
        pruefe("5 zwei Rahmen teilen einen Lebensbalkeneintrag",
            eLA == eLB, false)
        pruefe("5 die Spielervorlage trägt nicht ihre eigene Skalierung",
            eLA.prozentSkala, 1)
        pruefe("5 die Zielzielvorlage wurde mitgezogen",
            eLB.prozentSkala, 100)
    end
    laeuft("5 Lebensbalken anlegen", S.rahmen.knopf.AlleAuffrischen,
        "indikatoren")
    S.kern.kampf.Nachholen()
    laeuft("5 Kurven neu", S.module.leben.VerlaufNeu, 1)

    welt.prozentKurven = {}
    laeuft("5 Spieler mit Verlauf", S.rahmen.knopf.Auffrischen, kA, "aussehen")
    local xS = MaxX((welt.prozentKurven or {})[#(welt.prozentKurven or {})])
    welt.prozentKurven = {}
    laeuft("5 Zielziel mit Verlauf", S.rahmen.knopf.Auffrischen, kB, "aussehen")
    local xB = MaxX((welt.prozentKurven or {})[#(welt.prozentKurven or {})])

    if xS == nil or xB == nil then
        melde("5 keine Kurve an UnitHealthPercent -- Skalierung nicht gemessen")
    else
        pruefe("5 Spielerkurve nicht auf Skalierung 1", xS, 1)
        pruefe("5 Zielzielkurve nicht auf Skalierung 100", xB, 100)
    end
    -- Und VerlaufNeu muss den Satz WIRKLICH leeren. Wer die Skala auf
    -- der Seite "Aussehen" ändert, bekäme sonst die alte Kurve --
    -- der Balken färbt dann still nach dem alten Wertebereich
    -- weiter, und das sieht man an der Farbe nicht.
    --
    -- Gemessen an der Kurve, die wirklich bei UnitHealthPercent
    -- ankommt, nicht am Merkzettel des Moduls: der Weg, den der Balken
    -- im Spiel nimmt, ist dieser.
    wahr("5 Spielerskala lässt sich nicht wechseln",
        V.Setzen("spieler", KLEB, "prozentSkala", 100))
    laeuft("5 Kurven nach Skalenwechsel neu", S.module.leben.VerlaufNeu, 100)
    welt.prozentKurven = {}
    laeuft("5 Spieler nach Skalenwechsel",
        S.rahmen.knopf.Auffrischen, kA, "aussehen")
    local xN = MaxX((welt.prozentKurven or {})[#(welt.prozentKurven or {})])
    if xN == nil then
        melde("5 keine Kurve nach dem Skalenwechsel")
    else
        pruefe("5 VerlaufNeu hat den alten Satz behalten", xN, 100)
    end

    -- Und: nach einem GESCHEITERTEN Versuch muss VerlaufNeu wieder
    -- bauen. Kurven() merkt sich ein false ("für diese Skala schon
    -- gescheitert") und gibt danach nichts mehr zurück -- leert
    -- VerlaufNeu den Satz nicht, bleibt der Balken für immer ohne
    -- Verlauf, auch wenn der Grund längst weg ist.
    --
    -- Das ist der Fall, den eine Messung "kommt Skala 100 an?" NICHT
    -- findet: die Kurve für 100 lag schon gebaut da und war richtig.
    -- Hier wird der Satz darum erst verdorben.
    welt.keineZahlkurve = true
    pruefe("5 Verlauf trotz fehlender Kurve",
        S.module.leben.VerlaufNeu(1), false)
    welt.keineZahlkurve = false
    pruefe("5 VerlaufNeu baut nach einem Fehlschlag nicht neu",
        S.module.leben.VerlaufNeu(1), true)

    for _, r in ipairs({"spieler", "zielziel"}) do
        wahr("5 Verlauf (" .. r .. ") zurückstellen misslingt",
            V.Setzen(r, KLEB, "verlauf", false))
        wahr("5 Skalierung (" .. r .. ") zurückstellen misslingt",
            V.Setzen(r, KLEB, "prozentSkala", 1))
    end
    laeuft("5 Kurven zurück", S.module.leben.VerlaufNeu, 1)
end
-- Der Spielerknopf -- er trägt weiter oben die Punkteleiste, die der
-- Gruppenknopf trotz gleichem Eintrag nicht bekommt (Abschnitt 3).
local spieler = E.rahmen["spieler"] and E.rahmen["spieler"].knopf
wahr("5 kein Spielerknopf", spieler ~= nil)

-- Mehrfachaufruf darf nichts verdoppeln.
local halterVorher = E.rahmen["ziel"].halter
laeuft("5 Aufbauen zweimal", E.Aufbauen)
pruefe("5 kein zweiter Halter", E.rahmen["ziel"].halter, halterVorher)

-- Blizzards Rahmen: Zustandstreiber, NICHT Hide().
u._G.PlayerFrame = Stube.Attrappe("Frame", "PlayerFrame")
u._G.TargetFrame = Stube.Attrappe("Frame", "TargetFrame")
laeuft("5 Blizzard ausblenden", E.Aufbauen)
local pf = u._G.PlayerFrame
wahr("5 kein Zustandstreiber auf PlayerFrame",
    pf._treiber and pf._treiber["visibility"] == "hide")
pruefe("5 PlayerFrame nicht per Hide weggeraeumt", pf._gezeigt, true)
wahr("5 PlayerFrame nicht umgeparkt", pf._eltern ~= nil)

-- Anfangsanordnung: nicht fünf Rahmen auf demselben Punkt.
laeuft("5 Zurücksetzen", E.Zuruecksetzen)
local gesehen, doppelt = {}, 0
for _, r in pairs(E.rahmen) do
    if r.halter then
        local pt = r.halter._punkte[#r.halter._punkte]
        if pt then
            local k = tostring(pt[4]) .. "/" .. tostring(pt[5])
            if gesehen[k] then doppelt = doppelt + 1 end
            gesehen[k] = true
        end
    end
end
pruefe("5 Rahmen liegen übereinander", doppelt, 0)
laeuft("5 Einheitenbericht", E.Bericht)

-- Ereignisse
laeuft("5 PLAYER_TARGET_CHANGED", Feuern, u, welt, "PLAYER_TARGET_CHANGED")
laeuft("5 UNIT_TARGET", Feuern, u, welt, "UNIT_TARGET", "target")
laeuft("5 UNIT_PET", Feuern, u, welt, "UNIT_PET", "player")
-- Geheime Nutzlast darf nicht abbrechen.
laeuft("5 UNIT_TARGET mit geheimem Token", Feuern, u, welt, "UNIT_TARGET", "GEHEIM")

-------------------------------------------------
-- 6. Verschieben: der Nachtrag muss laufen
-------------------------------------------------
local gerufen = false
S.kern.verschieben.Nachtragen(function() gerufen = true end)
laeuft("6 Zurücksetzen", S.kern.verschieben.Zuruecksetzen)
pruefe("6 Nachtrag nicht gerufen", gerufen, true)

-------------------------------------------------
-- 7. Oberfläche
-------------------------------------------------
-- Seiten statt Reiter: 0.6.0 hat die Reiterleiste gegen eine
-- Seitenleiste getauscht, weil der Nutzer das bisherige Fenster im
-- Spiel als unbenutzbar bezeichnet hat.
local F = S.oberflaeche.fenster
-- Dieselbe Grenze, gegen die Pruefung/modulseiten_dry.lua misst.
--
-- SEIT 0.57.0 GEFRAGT UND NICHT ABGESCHRIEBEN. Die 440 waren richtig,
-- solange das Fenster eine feste Breite hatte: F.NutzHoehe() haengt an
-- der Kopfhoehe, die Kopfhoehe am umgebrochenen Beschreibungstext und
-- der am FENSTER. Mit der breiteren Vorgabe braucht dieselbe
-- Beschreibung eine Zeile weniger, die Kopfzeile schrumpft auf ihr
-- Mindestmass, und unten ist mehr Platz -- eine Seite, die 444 hoch
-- ist, passt dann sehr wohl.
--
-- Die abgeschriebene Zahl haette hier vier Laeufe rot gefaerbt und
-- dabei das Gegenteil dessen behauptet, was auf dem Schirm steht. Was
-- die Prüfung MEINT, ist "keine Seite laeuft unten hinaus" -- und das
-- ist genau F.NutzHoehe().
local NUTZBAR = 440
pruefe("7 Fenster träge", F.rahmen, nil)
laeuft("7 Fenster öffnen", F.Umschalten, true)
wahr("7 Fenster nicht gebaut", F.rahmen ~= nil)
local seiten = F.Seiten()
-- ZEHN SEIT 0.34.0: "schatten" und "ressourcen" sind damals Laschen
-- von "Aussehen" geworden und keine Seiten mehr. Davor waren es
-- zwoelf (0.32.0, "profile"), elf (0.31.0, "rahmen") und zehn
-- (0.25.0, "reichweite").
--
-- ZEHN AUCH NACH 0.53.0, und das ist der Grund, warum die Zahl
-- hierbleibt: die Lasche "Ressourcen" ist weggefallen (Balken und
-- Punkteleiste sind Indikatorarten), eine SEITE ist dabei aber weder
-- dazugekommen noch verschwunden. Die Zahl der Laschen auf "Aussehen"
-- misst 7b1 weiter unten, und zwar GEMESSEN statt geschrieben.
--
-- Die feste Zahl steht mit Absicht hier: es waren einmal elf, und die
-- beiden Aurenseiten sind WEGGEFALLEN, nicht leer geworden. Eine
-- Seite, die stehenbliebe und nichts stellte, wäre der schlimmere
-- Zustand -- der Nutzer suchte dort weiter. Ohne diese Zahl fällt
-- auch eine versehentlich doppelt angemeldete Seite nicht auf.
-- NEUN SEIT 0.78.0: die Seite "Aussehen" ist weg. Sie trug zuletzt
-- einen Regler (den Eckradius), und der steht im Designer.
-- ACHT SEIT 0.80.0: auch "aggro" ist in den Designer gezogen.
pruefe("7 Zahl der Seiten", #seiten, 9)  -- 8 seit 0.119.0: sechs Seiten sind Laschen von "Allgemein"  -- 9 seit 0.96.0: bufftracker
do
    local da = {}
    for _, k in ipairs(seiten) do da[k] = true end
    pruefe("7 die Seite auren ist wieder da", da["auren"], nil)
    pruefe("7 die Seite aurenarten ist wieder da", da["aurenarten"], nil)
    -- UND DIE NEUE IST DA. Ohne diese Zeile wäre die Elf oben auch
    -- erreicht, wenn eine ANDERE Seite doppelt angemeldet wäre.
    pruefe("7 die Seite rahmen fehlt", da["rahmen"], true)
    pruefe("7 die Seite profile fehlt", da["profile"], true)
    -- UND DIE BEIDEN SIND WIRKLICH WEG. Ohne diese Zeilen wäre die
    -- Zehn oben auch erreicht, wenn statt ihrer zwei ANDERE Seiten
    -- verschwunden wären.
    pruefe("7 schatten ist noch eine Seite", da["schatten"], nil)
    pruefe("7 ressourcen ist noch eine Seite", da["ressourcen"], nil)
    -- "aussehen" IST SEIT 0.78.0 KEINE SEITE MEHR -- und zwar SIE,
    -- nicht irgendeine: ohne diese Zeile waere die Neun oben auch
    -- erreicht, wenn eine andere verschwunden waere.
    pruefe("7 aussehen ist noch eine Seite", da["aussehen"], nil)
    pruefe("7 aggro ist noch eine Seite", da["aggro"], nil)
    -- GEGENPROBE: der Designer IST da -- dorthin sind die Auren
    -- gewandert, und /sana auren seite öffnet ihn.
    pruefe("7 die Seite designer fehlt", da["designer"], true)
end
for _, schluessel in ipairs(seiten) do
    laeuft("7 Seite " .. schluessel .. " öffnen", F.Oeffnen, schluessel)
    pruefe("7 Seite " .. schluessel .. " nicht offen", F.Jetzt(), schluessel)
    -- Erst beim Öffnen entsteht der Inhalt. Eine Seite, die beim
    -- Laden baut, kostet jeden Spieler Zeit, der sie nie ansieht.
    local seite = F.seiten[schluessel]
    wahr("7 Seite " .. schluessel .. " nicht gebaut", seite and seite.gebaut)

    -- HÖHE, und zwar für JEDE Seite, nicht nur die vier Modulseiten
    -- (die misst Pruefung/modulseiten_dry.lua). Eine Seite rollt
    -- nicht; was über die nutzbare Höhe hinausgeht, hängt unter dem
    -- Rand und ist nicht zu bedienen. Gerechnet wird im Kopf jeder
    -- Seite, GEMESSEN wird hier -- und nur die Messung findet, dass
    -- ein F.Hinweis seine Höhe über GetStringHeight selbst bestimmt
    -- und also mehr kosten kann als die Rechnung sagt.
    --
    -- Aufgefallen ist die Lücke, als "aussehen" je Rahmen wurde: die
    -- Seite bekam eine Rahmenauswahl dazu und war von keiner Messung
    -- gedeckt.
    if seite and seite.inhalt then
        local hoch = -(seite.inhalt._sanaY or 0)
        local platz = math.max(NUTZBAR, math.floor(F.NutzHoehe() + 0.5))
        print(string.format("   Seite %-11s Höhe %3d von %d", schluessel,
            hoch, platz))
        if hoch > platz then
            melde("7 Seite " .. schluessel .. " ist zu hoch: " .. hoch
                .. " von " .. NUTZBAR)
        end
    end
end
-------------------------------------------------
-- 7b. Die Seite "Aussehen" schreibt in den GEWAEHLTEN Rahmen
--
-- Dieselbe scharfe Frage wie in Pruefung/modulseiten_dry.lua, nur für
-- die fuenfte Seite -- die liegt in Fenster.lua und wird dort nicht
-- mitgeprüft. Gemessen wird über die Rahmenauswahl der SEITE, nicht
-- über Sp.Rahmenteil: eine Prüfung, die die Oberfläche umgeht,
-- prüft die Oberfläche nicht.
--
-- Die fünf Seiten teilen sich EINE Wahl (F.Rahmen in Fenster.lua).
-- Darum steht hier auch die Probe, dass eine Wahl, die auf einer
-- Modulseite getroffen wurde, auf "Aussehen" ankommt.
-------------------------------------------------
local function Sammeln(inhalt, feld, treffer)
    for _, b in ipairs(inhalt._sanaBausteine or {}) do
        if b[feld] then treffer[#treffer + 1] = b end
        for _, fach in ipairs(b._sanaFaecher or {}) do
            Sammeln(fach, feld, treffer)
        end
    end
    return treffer
end

-- SEIT 0.78.0 AM DESIGNER GEMESSEN: die Seite "Aussehen" gibt es
-- nicht mehr, ihr Regler "Eckradius" steht neben der Lupe, und die
-- Vorlagenauswahl ist dort die Rahmenauswahl. Die Frage ist dieselbe
-- geblieben -- zwei Rahmen kommen sich nicht ins Gehege, und der Wert
-- kommt bis an die MASKE des Knopfes. (Sperre und Vererbung dieses
-- Reglers: Pruefung/designer_dry.lua, Abschnitt 17.)
pruefe("7b designer öffnet nicht", F.Oeffnen("designer"), true)
-- Der Name bleibt: Abschnitt 9e vergleicht spaeter eine Seitenhoehe
-- und fragt dafuer nach einer gebauten Seite dieser Welt.
-- Einmal oeffnen, damit sie GEBAUT ist (9e misst ihre Hoehe), und
-- zurueck auf den Designer, an dem dieser Abschnitt misst.
F.Oeffnen("vererbung")
local aussehenSeite = F.seiten["vererbung"]
F.Oeffnen("designer")
do
    local D7 = S.oberflaeche.designer
    local halter7 = D7 and D7.radiusHalter
    local wahl7 = D7 and D7.vorlagenwahl and D7.vorlagenwahl.liste
    wahr("7b kein Regler Eckradius im Designer",
        type(halter7) == "table" and type(halter7.regler) == "table")
    wahr("7b keine Vorlagenauswahl im Designer", type(wahl7) == "table")

    local function RahmenStellen(_, wert)
        local w = wahl7
        if not w then return false end
        if type(w.Klicken) == "function" and (w._erzeuger or w.sanaMenue) then
            w:Klicken(wert)
            return D7.Vorlagenart() == wert
        end
        if w._skripte and w._skripte.OnClick then
            for _ = 1, 12 do
                if D7.Vorlagenart() == wert then return true end
                w._skripte.OnClick(w)
            end
        end
        return D7.Vorlagenart() == wert
    end
    local listen = {wahl7}
    local regler = {halter7}

    if wahl7 and type(halter7) == "table" and halter7.regler then
        local Sp = S.kern.speicher
        -- Erst A stellen und schreiben ...
        pruefe("7b Wechsel auf spieler", RahmenStellen(listen[1], "spieler"), true)
        regler[1].regler:SetValue(11)
        local a7 = Sp.Rahmenteil("spieler", "aussehen")
        local b7 = Sp.Rahmenteil("gruppe", "aussehen")
        pruefe("7b spieler hat den Wert nicht", a7.radius, 11)
        wahr("7b gruppe hat den Wert MITBEKOMMEN -- die Rahmen haengen"
            .. " zusammen", b7.radius ~= 11)

        -- ... dann B, und A darf sich nicht mitaendern.
        pruefe("7b Wechsel auf gruppe", RahmenStellen(listen[1], "gruppe"), true)
        regler[1].regler:SetValue(5)
        pruefe("7b gruppe hat den Wert nicht", b7.radius, 5)
        pruefe("7b spieler hat sich mitgeaendert", a7.radius, 11)

        -- Und der Regler muss nach dem Wechsel DESSEN Wert zeigen,
        -- nicht den des vorigen Rahmens.
        pruefe("7b Wechsel zurück auf spieler",
            RahmenStellen(listen[1], "spieler"), true)
        pruefe("7b Regler zeigt den falschen Rahmen",
            regler[1].regler._wert, 11)

        -- DER ECKRADIUS MUSS AM RAHMEN ANKOMMEN.
        --
        -- Bis hierher war nur geprüft, dass der Regler in SanaDB
        -- schreibt. Dass der Wert von dort bis an den KNOPF kommt --
        -- an die Maske der Balken und an die Grundform -- war von
        -- keiner Behauptung gedeckt. Genau das ist aber, was der
        -- Nutzer sieht: er schiebt den Regler und erwartet runde
        -- Ecken.
        --
        -- Gemessen wird an beiden Enden der Kette, und zwar am Knopf
        -- des GEWAEHLTEN Rahmens -- und zugleich daran, dass der
        -- Knopf eines ANDEREN Rahmens sich NICHT mitaendert.
        local E7 = S.rahmen.charakter
        local kSp = E7 and E7.rahmen and E7.rahmen["spieler"]
            and E7.rahmen["spieler"].knopf
        wahr("7b kein Spielerknopf zum Messen", kSp ~= nil)
        if kSp then
            local maske = kSp.flaeche and kSp.flaeche._sanaMaske
            wahr("7b Spielerknopf ohne Maske", maske ~= nil)
            if maske then
                pruefe("7b Eckradius kommt nicht an der Maske an",
                    maske.radius, 11)
            end
            -- HIER STAND BIS 0.62.0 EINE ZWEITE MESSUNG DESSELBEN
            -- WERTES: kSp.teile.grund.radius -- der Eckradius am
            -- Rundrahmen des Knopfgrundes. Den Rundrahmen gibt es
            -- nicht mehr; Module/Grund besitzt nur noch die Maske,
            -- und die ist zwei Zeilen darüber gemessen. Die Zeile war
            -- zudem in ein "if form then" gehängt und damit seit dem
            -- Rückbau still grün -- eine Behauptung, die nie gestellt
            -- wird (Regel 13).
        end

        -- Die Gegenprobe zur Trennung, am sichtbaren Ergebnis: ein
        -- Knopf eines anderen Rahmens behält seinen Radius.
        local kZz = E7 and E7.rahmen and E7.rahmen["zielziel"]
            and E7.rahmen["zielziel"].knopf
        if kZz and kZz.flaeche and kZz.flaeche._sanaMaske then
            local andersRadius = Sp.Rahmenteil("zielziel", "aussehen").radius
            pruefe("7b der Radius eines anderen Rahmens hat sich"
                .. " mitgeaendert",
                kZz.flaeche._sanaMaske.radius, andersRadius)
        end
    end
end

-------------------------------------------------
-- 7b1 UND 7b2 STANDEN HIER BIS 0.77.0 -- gemessen an der Seite
-- "Aussehen" und ihrer einen Lasche "Flaeche und Rand".
--
--   * 7b1 (genau ein Laschenfach sichtbar, ein unbekannter
--     Laschenname wird abgewiesen) steht jetzt ganz in 7b1b auf der
--     Seite "profile" -- die hat zwei Laschen und fragt mehr.
--   * 7b2 (der Regler liegt im Fach, schreibt in den gewaehlten
--     Rahmen) ist mit dem Regler gezogen: 7b darueber und
--     Pruefung/designer_dry.lua, Abschnitt 17.
--
-- Was 7b2 bis 0.62.0 an "Schatten und Glanz" mass, steht seither in
-- designer_dry 5 und 13, lebensbalken_dry 5h und Abschnitt 2c.
-------------------------------------------------
pruefe("7b2 schatten ist noch eine eigene Seite", F.seiten["schatten"], nil)
pruefe("7b2 ressourcen ist noch eine eigene Seite",
    F.seiten["ressourcen"], nil)
pruefe("7b2 an aussehen ist noch eine Lasche angemeldet",
    #F.Laschenliste("aussehen"), 0)

-------------------------------------------------
-- 7b1b. DIE LASCHEN SCHALTEN WIRKLICH UM -- gemessen auf "profile"
--
-- UMGEZOGEN STATT GESTRICHEN. Bis 0.62.0 stand diese Frage in 7b1
-- auf der Seite "Aussehen": die hatte zwei Laschen, und die Schleife
-- schaltete von einer auf die andere. Seit dort nur noch "Fläche und
-- Rand" steht, schaltet sie von der gewählten Lasche auf dieselbe --
-- und wäre auch wahr, wenn F.LascheWaehlen gar nichts täte.
--
-- WARUM DIE FRAGE DIE WERTVOLLSTE DES LASCHENUMBAUS IST: die Fächer
-- liegen UEBEREINANDER -- ein Rahmen lässt sich in WoW nicht
-- wegwerfen, also wird nicht getauscht, sondern gezeigt und
-- versteckt. Die Höhenmessung sieht davon nichts (_sanaY steht
-- gleich, ob ein Rahmen sichtbar ist oder nicht) und Sammeln() auch
-- nicht. Stünden alle Fächer offen, sähe der Nutzer sie
-- übereinandergedruckt, und kein Lauf würde rot.
--
-- "profile" IST DIE SEITE MIT ZWEI LASCHEN ("einstellungen" und
-- "klick"). Gefahren wird in BEIDE Richtungen und einmal zurück: ein
-- Umschalten, das nur hinführt, ist genauso kaputt.
-------------------------------------------------
do
    pruefe("7b1b profile öffnet nicht", F.Oeffnen("profile"), true)
    local pSeite = F.seiten["profile"]
    wahr("7b1b profile nicht gebaut", pSeite and pSeite.gebaut)
    local pFaecher = pSeite and pSeite.inhalt
        and pSeite.inhalt._sanaLaschenFaecher or nil
    wahr("7b1b keine Laschenfaecher auf profile", type(pFaecher) == "table")

    -- ZWEI, und zwar diese zwei -- dieselbe doppelte Zählung wie in
    -- 7b1: die Liste misst, was angemeldet ist, die Fächer messen,
    -- was gebaut wurde.
    local pListe = F.Laschenliste("profile")
    pruefe("7b1b Zahl der Laschen auf profile", #pListe, 3)  -- drei seit 0.149.0: "Nach Ort"
    do
        local namen = {}
        for _, e in ipairs(pListe) do namen[e.schluessel] = true end
        for _, k in ipairs({"einstellungen", "klick"}) do
            wahr("7b1b die Lasche " .. k .. " fehlt auf profile",
                namen[k] == true)
        end
        local gezaehlt = 0
        for _ in pairs(pFaecher or {}) do gezaehlt = gezaehlt + 1 end
        pruefe("7b1b Zahl der gebauten Laschenfaecher auf profile",
            gezaehlt, 3)
    end

    local function SichtbarP()
        local n, welche = 0, nil
        for schluessel, e in pairs(pFaecher or {}) do
            local halter = (type(e) == "table") and e.halter or nil
            if halter and halter:IsShown() then
                n = n + 1
                welche = schluessel
            end
        end
        return n, welche
    end

    if type(pFaecher) == "table" and #pListe == 2 then
        -- a) FRISCH GEBAUT: eines, und zwar die erste Lasche.
        local n, welche = SichtbarP()
        pruefe("7b1b nach dem Bauen ist nicht GENAU EIN Fach sichtbar", n, 1)
        pruefe("7b1b sichtbar ist nicht die gewählte Lasche",
            welche, F.LascheJetzt("profile"))
        pruefe("7b1b gewählt ist nicht die erste Lasche",
            F.LascheJetzt("profile"), pListe[1].schluessel)

        -- b) UND JETZT WIRKLICH UMSCHALTEN: auf die zweite, zurück auf
        --    die erste, und noch einmal auf die zweite.
        for _, k in ipairs({pListe[2].schluessel, pListe[1].schluessel,
                            pListe[2].schluessel}) do
            wahr("7b1b die Lasche " .. k .. " lässt sich nicht wählen",
                F.LascheWaehlen("profile", k))
            local m, wer = SichtbarP()
            pruefe("7b1b nach dem Umschalten auf " .. k
                .. " ist nicht GENAU EIN Fach sichtbar", m, 1)
            pruefe("7b1b sichtbar ist nicht " .. k, wer, k)
            pruefe("7b1b gewählt ist nach dem Umschalten nicht " .. k,
                F.LascheJetzt("profile"), k)
        end

        -- c) UND DAS FACH DER ZWEITEN LASCHE TRAEGT WIRKLICH ETWAS.
        --    Ohne diese Zeilen wäre alles darüber auch wahr, wenn das
        --    zweite Fach leer wäre -- dann hätte der Nutzer eine
        --    Lasche, die eine leere Fläche zeigt, und kein Lauf würde
        --    rot. Gezählt wird IM FACH und nicht auf der Seite.
        local pFach2 = pFaecher[pListe[2].schluessel]
        wahr("7b1b kein Fach für die zweite Lasche",
            type(pFach2) == "table" and type(pFach2.inhalt) == "table")
        if type(pFach2) == "table" and type(pFach2.inhalt) == "table" then
            wahr("7b1b das Fach der zweiten Lasche ist leer",
                #(pFach2.inhalt._sanaBausteine or {}) > 0)
        end

        -- Zurück auf die erste Lasche, damit die Abschnitte danach
        -- die Seite so finden, wie sie sie erwarten.
        wahr("7b1b zurück auf die erste Lasche",
            F.LascheWaehlen("profile", pListe[1].schluessel))

        -- EIN UNBEKANNTER NAME WIRD ABGEWIESEN und aendert nichts
        -- (bis 0.77.0 in 7b1 auf der Seite "Aussehen").
        local vorherP = F.LascheJetzt("profile")
        pruefe("7b1b ein unbekannter Laschenname wird angenommen",
            F.LascheWaehlen("profile", "gibtsnicht"), false)
        pruefe("7b1b die gewählte Lasche hat sich dabei geändert",
            F.LascheJetzt("profile"), vorherP)
        local m2 = SichtbarP()
        pruefe("7b1b nach dem abgelehnten Namen ist nicht GENAU EIN"
            .. " Fach sichtbar", m2, 1)
    end
end

-------------------------------------------------
-- 7b3. Die Seite "Klickzauber" (0.12.0)
--
-- Gemessen wird UEBER DIE OBERFLAECHE und am KNOPF des gewählten
-- Rahmens -- nicht über Z.Liste und nicht über Sp.Rahmenteil. Eine
-- Prüfung, die die Oberfläche umgeht, prüft die Oberfläche nicht;
-- und dass eine Zeile in SanaDB steht, ist nicht, was der Spieler
-- klickt.
--
-- DIE SEITE HAT FESTE ZEILENPLAETZE IN EINEM ROLLFACH (seit 0.35.0).
-- Darum zwei Fragen, die es auf keiner anderen Seite gibt: blendet
-- sich ein leerer Platz aus, und bleibt die gemessene Höhe der SEITE
-- konstant, auch wenn die Liste länger wird als die Zahl der Plätze?
-- Die Plätze werden dann nachgelegt -- aber sie wachsen in das
-- Rollfach hinein, nicht in die Seite.
-------------------------------------------------
local Zk = S.klick
welt.zauber = {[61295] = "Flutwelle", [2061] = "Blitzheilung",
               [2062] = "Große Heilung", [2060] = "Große Heilung",
               [585] = "Heiliger Blitz", [4444] = "Volkszauber"}
welt.ersatz = {[2061] = 2062}
-- 2060 hat einen Rang, aber NICHT im Buch -- siehe dort. 61295 hat
-- gar keinen: ein Zauber ohne Rang darf keine leere Klammer bekommen.
welt.untertitel = {[2060] = "Rang 7"}

-------------------------------------------------
-- Das Zauberbuch der Attrappe (0.13.0)
--
-- Jeder Filter braucht EINEN Eintrag, der ohne ihn durchkäme -- und
-- der muss freundlich sein, sonst wäre er auch in der kurzen Liste
-- durch den ZWEITEN Filter weg und die Probe bewiese nichts.
--
--   Gruppe 1 "Allgemein"
--     Platz ohne Rückgabe (MayReturnNothing) ZUERST -- bricht der Lauf
--       daran ab, fehlt Flutwelle dahinter
--     61295 Flutwelle, spellID ABSICHTLICH 77472: nur so ist zu
--       sehen, welche der beiden gespeichert wird
--     1126 passiv
--     9999 Flyout (itemType 4)
--   Gruppe 2 "Wiederherstellung"
--     2061 und 2060 freundlich, 585 NICHT freundlich (steht in der
--       ganzen Liste, nicht in der kurzen), 8936 isOffSpec,
--       61295 ZUM ZWEITEN MAL
--   Gruppe 3 "Schatten": offSpecID gesetzt -- die ganze Gruppe weg,
--     obwohl 2050 freundlich ist
--   Gruppe 4 "Versteckt": shouldHide -- dasselbe mit 2006
-------------------------------------------------
welt.zauberbuch = {
    {name = "Allgemein", eintraege = {
        {luecke = true},
        {kennung = 61295, ersetzt = 77472, name = "Flutwelle"},
        {kennung = 1126, name = "Mal der Wildnis", passiv = true},
        {kennung = 9999, name = "Faecher", art = 4},
    }},
    {name = "Wiederherstellung", eintraege = {
        -- ZWEI WEGE ZUM RANG (0.49.0): 2061 trägt ihn im BUCH
        -- (subName), 2060 nicht -- dort muss nachgefragt werden
        -- (welt.untertitel). Beide Fälle gibt es im Spiel: der
        -- Buchwert ist leer, solange die Zauberdaten nicht geladen
        -- sind. Ohne beide wäre der Rückfall in Z.Zauberliste in
        -- keinem Lauf erreichbar.
        {kennung = 2061, name = "Blitzheilung", symbol = 135907,
         rang = "Rang 5"},
        {kennung = 2060, name = "Große Heilung", symbol = 135913},
        {kennung = 585, name = "Heiliger Blitz"},
        {kennung = 8936, name = "Nachwachsen", fremd = true},
        {kennung = 61295, ersetzt = 77472, name = "Flutwelle"},
    }},
    {name = "Schatten", offSpecID = 258, eintraege = {
        {kennung = 589, name = "Schattenwort: Schmerz"},
        {kennung = 2050, name = "Heiliges Wort"},
    }},
    {name = "Versteckt", shouldHide = true, eintraege = {
        {kennung = 6603, name = "Automatischer Angriff"},
        {kennung = 2006, name = "Auferstehung"},
    }},
}
-- 1126, 9999, 8936, 2050 und 2006 sind freundlich: nur dann ist jeder
-- Filter einzeln scharf.
welt.freundlich = {[61295] = true, [2061] = true, [2060] = true,
                   [1126] = true, [9999] = true, [8936] = true,
                   [2050] = true, [2006] = true, [4444] = true}

-------------------------------------------------
-- 7b3a. Z.Zauberliste: jeder Filter einzeln
-------------------------------------------------
if Zk then
    local function Karte(rahmen)
        local t = {}
        for _, e in ipairs(Zk.Zauberliste(rahmen)) do t[e.kennung] = e end
        return t
    end
    local ganz, kurz = Karte("ziel"), Karte("spieler")
    local ganzL, kurzL = Zk.Zauberliste("ziel"), Zk.Zauberliste("spieler")

    -- DIE AUFTEILUNG: drei Rahmen kurz, drei ganz. Gefragt wird an
    -- der Funktion UND an der Laenge -- eine Tabelle, die nur
    -- richtig AUSSIEHT, aber nicht benutzt wird, wäre sonst nicht zu
    -- sehen.
    for _, r in ipairs({"gruppe", "spieler", "begleiter"}) do
        wahr("7b3a " .. r .. " bekommt nicht die kurze Liste",
            Zk.NurFreundlich(r))
        pruefe("7b3a " .. r .. " zeigt doch den unfreundlichen Zauber",
            Karte(r)[585], nil)
    end
    for _, r in ipairs({"ziel", "zielziel", "fokus"}) do
        pruefe("7b3a " .. r .. " bekommt doch nur die kurze Liste",
            Zk.NurFreundlich(r), false)
        wahr("7b3a " .. r .. " zeigt den unfreundlichen Zauber nicht",
            Karte(r)[585] ~= nil)
    end
    -- "spieler" IST EIN EINZELRAHMEN und bekommt trotzdem die kurze
    -- Liste. Eine Ableitung aus Sp.IstEinzel wäre also falsch und
    -- sahe richtig aus.
    wahr("7b3a Sp.IstEinzel(spieler) ist nicht mehr wahr",
        S.kern.speicher.IstEinzel("spieler"))
    -- Ein Rahmen, den es nicht gibt, und gar keiner: beide bekommen,
    -- was Sp.RAHMEN_VORGABE bekommt. Ohne diese Normalisierung
    -- bekäme ein Tippfehler in einem Aufruf STILL die ganze Liste --
    -- also den unvorsichtigeren der beiden Fälle.
    wahr("7b3a ein unbekannter Rahmen bekommt nicht die Vorgabe",
        Zk.NurFreundlich("quatsch"))
    wahr("7b3a ein Aufruf ohne Rahmen bekommt nicht die Vorgabe",
        Zk.NurFreundlich(nil))
    pruefe("7b3a ein unbekannter Rahmen bekommt nicht die Liste der Vorgabe",
        #Zk.Zauberliste("quatsch"), #Zk.Zauberliste(S.kern.speicher.RAHMEN_VORGABE))
    -- SIEBEN seit 0.16.0: "gruppenziel" bekommt die GANZE Liste, wie
    -- "ziel" und "zielziel" -- worauf ein Mitglied zielt, ist in der
    -- Regel ein Gegner. Die Zahl steht hier, weil ein Rahmen, der in
    -- dieser Tabelle FEHLT, still die ganze Liste bekäme (der
    -- unvorsichtigere der beiden Fälle).
    pruefe("7b3a die Aufteilung kennt nicht genau sieben Rahmen",
        (function() local n = 0
            for _ in pairs(Zk.ZAUBERLISTE) do n = n + 1 end
            return n end)(), 10)  -- 10 seit 0.137.0: boss;  -- 9 seit 0.118.0: gruppentanks
    for _, r in ipairs(S.kern.speicher.RAHMEN) do
        wahr("7b3a die Aufteilung kennt den Rahmen " .. r .. " nicht",
            Zk.ZAUBERLISTE[r] ~= nil)
    end
    pruefe("7b3a gruppenziel bekommt doch nur die kurze Liste",
        Zk.NurFreundlich("gruppenziel"), false)

    pruefe("7b3a die ganze Liste hat nicht vier Zauber", #ganzL, 4)
    pruefe("7b3a die kurze Liste hat nicht drei Zauber", #kurzL, 3)

    -- GESPEICHERT WIRD actionID, NICHT spellID.
    wahr("7b3a Flutwelle fehlt in der Liste", ganz[61295] ~= nil)
    pruefe("7b3a die ersetzende spellID steht in der Liste", ganz[77472], nil)
    pruefe("7b3a Flutwelle steht unter dem falschen Namen",
        ganz[61295] and ganz[61295].name, "Flutwelle")

    -- Jeder Filter einzeln.
    pruefe("7b3a ein passiver Zauber steht in der Liste", ganz[1126], nil)
    pruefe("7b3a ein Flyout steht in der Liste", ganz[9999], nil)
    pruefe("7b3a ein Zauber einer fremden Spez steht in der Liste",
        ganz[8936], nil)
    pruefe("7b3a eine Gruppe mit offSpecID wurde gelesen", ganz[2050], nil)
    pruefe("7b3a eine versteckte Gruppe wurde gelesen", ganz[2006], nil)

    -- DER RANG STEHT IM NAMEN DER LISTE (0.49.0). Gemeldet: „bei der
    -- Zauberliste der Klickzauber fehlen die Raenge“ -- auf Forever
    -- stand „Heilung“ sechsmal untereinander, und keiner der Einträge
    -- war vom anderen zu unterscheiden.
    --
    -- DIE FORM IST DIE VON BLIZZARD: name(subName), gebaut für einen
    -- MAKROTEXT (Blizzard_SpellBookItem.lua:628 forever / :618
    -- retail). Darum steht hier dieselbe Zeichenkette, die auch in
    -- den Makrotext geht -- gemessen wird sie dort in
    -- Pruefung/rahmen_dry.lua, Abschnitt 6b.
    pruefe("7b3a der Rang aus dem Buch fehlt im Namen",
        ganz[2061] and ganz[2061].name, "Blitzheilung(Rang 5)")
    -- UND DER RUECKFALL: 2060 hat im Buch keinen Untertitel, wohl
    -- aber einer in C_Spell.GetSpellSubtext. Ohne diesen zweiten
    -- Versuch stuende der Zauber ohne Rang da, solange seine Daten
    -- nicht geladen sind -- und das ist genau der Zustand gleich nach
    -- dem Anmelden.
    pruefe("7b3a der nachgefragte Rang fehlt im Namen",
        ganz[2060] and ganz[2060].name, "Große Heilung(Rang 7)")
    -- UND DIE GEGENRICHTUNG, zwei Zeilen höher schon gemessen:
    -- Flutwelle hat keinen Untertitel und heißt blank „Flutwelle“.
    -- Ohne diesen Fall wäre „immer eine Klammer anhängen“ genauso
    -- grün.

    -- EIN CLIENT OHNE C_Spell.GetSpellSubtext: der Buchwert gilt
    -- trotzdem, der nachgefragte fällt weg. Das ist die Weiche
    -- zwischen den zwei Wegen -- ohne sie wäre nicht zu sehen,
    -- welcher der beiden den Rang geliefert hat.
    do
        local vorher = u.C_Spell.GetSpellSubtext
        wahr("7b3a die Attrappe hat kein GetSpellSubtext"
            .. " -- dann sagt der Abschnitt nichts", vorher ~= nil)
        u.C_Spell.GetSpellSubtext = nil
        local ohne = Karte("ziel")
        pruefe("7b3a ohne Untertitelfunktion fällt der Buchrang weg",
            ohne[2061] and ohne[2061].name, "Blitzheilung(Rang 5)")
        pruefe("7b3a ohne Untertitelfunktion steht der nachgefragte Rang da",
            ohne[2060] and ohne[2060].name, "Große Heilung")
        u.C_Spell.GetSpellSubtext = vorher
    end

    -- Z.Untertitel selbst: DREI ANTWORTEN, nicht zwei. Das Spiel gibt
    -- einen Untertitel, eine LEERE Zeichenkette (Zauberdaten noch
    -- nicht geladen -- so steht es in der Doku) oder GAR NICHTS (die
    -- Kennung gibt es nicht). Nach außen müssen die beiden letzten
    -- dasselbe sein: nil, also „kein Rang“. Ohne diese drei Zeilen
    -- wäre der Unterschied zwischen „“ und nil in keinem Lauf zu
    -- sehen, weil Z.VollerName beide ohnehin gleich behandelt -- und
    -- eine Behauptung, die zwei Wege nicht unterscheiden kann, prüft
    -- keinen von beiden.
    pruefe("7b3a Untertitel mit Rang", Zk.Untertitel(2060), "Rang 7")
    pruefe("7b3a ein leerer Untertitel kommt nicht als nil zurück",
        Zk.Untertitel(61295), nil)
    pruefe("7b3a eine unbekannte Kennung gibt einen Untertitel",
        Zk.Untertitel(999999), nil)
    pruefe("7b3a Untertitel ohne Kennung", Zk.Untertitel(nil), nil)

    -- Z.VollerName selbst: ein leerer Untertitel gibt den blanken
    -- Namen und nicht „Name()“.
    pruefe("7b3a VollerName hängt eine leere Klammer an",
        Zk.VollerName("Heilung", ""), "Heilung")
    pruefe("7b3a VollerName ohne Untertitel",
        Zk.VollerName("Heilung", nil), "Heilung")
    pruefe("7b3a VollerName mit Untertitel",
        Zk.VollerName("Heilung", "Rang 2"), "Heilung(Rang 2)")

    -- Doppelte Kennung nur EINMAL -- 61295 steht in zwei Gruppen.
    do
        local n = 0
        for _, e in ipairs(ganzL) do if e.kennung == 61295 then n = n + 1 end end
        pruefe("7b3a Flutwelle steht mehrfach in der Liste", n, 1)
    end

    -- REIHENFOLGE: nach Gruppe, darin nach Buchreihenfolge. Gemessen
    -- an der Folge der Gruppennamen und daran, dass 2061 VOR 2060
    -- steht.
    pruefe("7b3a der erste Zauber steht nicht in der ersten Gruppe",
        ganzL[1] and ganzL[1].gruppe, "Allgemein")
    pruefe("7b3a der zweite Zauber steht nicht in der zweiten Gruppe",
        ganzL[2] and ganzL[2].gruppe, "Wiederherstellung")
    pruefe("7b3a die Buchreihenfolge innerhalb der Gruppe stimmt nicht",
        ganzL[2] and ganzL[2].kennung, 2061)
    pruefe("7b3a der dritte Zauber ist nicht der nächste im Buch",
        ganzL[3] and ganzL[3].kennung, 2060)

    -- EINE GRUPPE, DIE NICHTS HERGIBT (MayReturnNothing), wird
    -- übersprungen -- nicht die ganze Liste verworfen.
    welt.zauberbuchLuecke = 2
    do
        local l = Karte("ziel")
        wahr("7b3a eine Lücke in Gruppe 2 nimmt Gruppe 1 mit",
            l[61295] ~= nil)
        pruefe("7b3a Gruppe 2 kam trotz Lücke durch", l[2061], nil)
    end
    welt.zauberbuchLuecke = nil
    pruefe("7b3a die Liste kommt nach der Lücke nicht zurück",
        #Zk.Zauberliste("ziel"), 4)

    -- Der Bericht nennt Zahl UND welche der beiden Listen.
    do
        local t = table.concat(Zk.Bericht("spieler"), "\n")
        wahr("7b3a der Bericht nennt die kurze Liste nicht",
            t:find("3 Zauber", 1, true) and t:find("Verbündete", 1, true))
        local t2 = table.concat(Zk.Bericht("ziel"), "\n")
        wahr("7b3a der Bericht nennt die ganze Liste nicht",
            t2:find("4 Zauber", 1, true)
            and t2:find("ganze Zauberbuch", 1, true))
    end
end

pruefe("7b3 klick öffnet nicht", F.Oeffnen("klick"), true)
local klickSeite = F.seiten["klick"]
wahr("7b3 klick nicht gebaut", klickSeite and klickSeite.gebaut)

if klickSeite and klickSeite.inhalt and Zk then
    local inh = klickSeite.inhalt
    -- ACHT PLAETZE beim ersten Aufbau (0.35.0, vorher fünf). Mehr
    -- kommen dazu, wenn die Liste wächst -- dieser Abschnitt misst
    -- den Anfangsstand.
    local PLAETZE = 8

    -- Die Reihenfolge ist die Anmeldereihenfolge: Rahmenwahl, dann je
    -- Platz Art/Zauberliste, am Ende die Quellwahl.
    --
    -- ZWEI JE PLATZ SEIT 0.69.0, vorher vier: Taste und Zusatztaste
    -- waren Auswahllisten und sind jetzt EIN Erfassungsknopf
    -- (F.Tastenfang). Die Zauberauswahl liegt weiter im selben
    -- Spaltenfach wie das Wertfeld.
    local listen3 = Sammeln(inh, "liste", {})
    pruefe("7b3 nicht 1 + 2*" .. PLAETZE .. " + 1 Auswahlen",
        #listen3, 2 + 2 * PLAETZE)
    local felder3 = Sammeln(inh, "kasten", {})
    pruefe("7b3 nicht ein Wertfeld je Platz", #felder3, PLAETZE)
    local haken3 = Sammeln(inh, "haken", {})
    -- ZWEI JE PLATZ SEIT 0.90.0: "Tote" und "Max. Rang".
    -- UND EINER UNTEN seit 0.152.0: "Rang an die Stufe des Ziels anpassen".
    -- DREI JE PLATZ SEIT 0.164.0: dazu "Stopp".
    -- VIER JE PLATZ SEIT 0.168.11: dazu "Ziel".
    pruefe("7b3 nicht vier Haken je Platz und einer oben", #haken3, 4 * PLAETZE + 1)
    -- DER EINE STEHT SEIT 0.167.2 OBEN, in der Zeile der Überschrift,
    -- und kommt beim Sammeln darum ZUERST. Die Proben weiter unten
    -- meinen mit haken3[1] den ersten Haken der ersten ZEILE ("Tote"):
    -- den oberen hier herausnehmen, statt jede Stelle umzuzählen.
    pruefe("7b3 der erste Haken ist nicht der Rang nach Stufe",
        haken3[1] and haken3[1].text and haken3[1].text:GetText(),
        "Rang an die Stufe des Ziels anpassen")
    table.remove(haken3, 1)
    local knoepfe3 = Sammeln(inh, "knopf", {})
    -- ZWEI Knöpfe unten statt drei: der Blätterknopf ist weg. Und je
    -- Platz ZWEI statt einem seit 0.69.0: der Erfassungsknopf neben
    -- "entfernen".
    pruefe("7b3 nicht " .. PLAETZE .. " mal entfernen plus Fang"
        .. " plus zwei Knöpfe", #knoepfe3, PLAETZE * 2 + 2)

    -- DIE ERFASSUNGSKNOEPFE, an ihrem eigenen Merkmal erkannt und
    -- nicht an der Position: Fangt() hat nur F.Tastenfang. Eine
    -- Zaehlung ueber Indizes waere beim naechsten Knopf in der Zeile
    -- still falsch.
    local faenge3 = {}
    for _, b in ipairs(knoepfe3) do
        if type(b.Fangt) == "function" then faenge3[#faenge3 + 1] = b end
    end
    pruefe("7b3 nicht ein Erfassungsknopf je Platz", #faenge3, PLAETZE)

    -- DIE "entfernen"-KNOEPFE, ebenso am Merkmal und nicht am Index:
    -- alles, was kein Erfassungsknopf ist. Die zwei unteren
    -- ("hinzufuegen", "uebernehmen") stehen in der
    -- Anmeldereihenfolge dahinter, also sind die ersten PLAETZE davon
    -- die der Plaetze.
    local wegs3 = {}
    for _, b in ipairs(knoepfe3) do
        if type(b.Fangt) ~= "function" then wegs3[#wegs3 + 1] = b end
    end
    pruefe("7b3 nicht PLAETZE mal entfernen plus zwei", #wegs3, PLAETZE + 2)
    local function PlatzWeg(i) return wegs3[i] end

    -- OHNE BESCHRIFTUNG (F.Liste/F.Feld mit beschriftung == nil): die
    -- Auswahl nimmt die ganze Spaltenbreite und sitzt am linken Rand.
    -- Gemessen am ANKERVERSATZ und nicht an der Breite -- eine Marke
    -- schoebe die Auswahl um 80 nach rechts, und eine Behauptung über
    -- die Breite allein wäre auch dann wahr.
    local function PlatzArt(i) return listen3[1 + (i - 1) * 2 + 1] end
    local function PlatzZauber(i) return listen3[1 + (i - 1) * 2 + 2] end
    local function PlatzFang(i) return faenge3[i] end
    local quelleListe = listen3[#listen3]

    -- DIE KOPFZEILE (0.35.0). Bis dahin sagte nichts, was die drei
    -- Auswahlen bedeuten -- man musste es aus dem Wertehinweis
    -- darunter erschliessen. Sie steht AUSSERHALB des Rollfachs: eine
    -- Kopfzeile, die mitrollt, ist keine.
    do
        -- "Zusatz" NICHT MEHR: die Spalte ist weg (0.69.0).
        local gesucht = {["Taste"] = false,
                         ["Art"] = false, ["Zauber oder Makro"] = false,
                         ["Max. Rang"] = false, ["Stopp"] = false}
        for _, b in ipairs(Sammeln(inh, "text", {})) do
            local tx = b.text and b.text._text
            if type(tx) == "string" and gesucht[tx] == false then
                gesucht[tx] = true
            end
        end
        for text, da in pairs(gesucht) do
            wahr("7b3 die Kopfzeile nennt \"" .. text .. "\" nicht", da)
        end
    end

    -- DIE WERTSPALTE IST DIE BREITESTE. Bei sechs gleichen Fächern
    -- stand dort "Blit..."; seit 0.35.0 trägt F.Spalten Gewichte.
    do
        local p1 = PlatzArt(1)
        local f1 = p1 and p1:GetParent()
        local reihe = f1 and f1._sanaReihe
        local faecher = reihe and reihe._sanaFaecher
        -- FUENF SEIT 0.69.0, SECHS SEIT 0.90.0 (der Haken "Max.
        -- Rang"), und die Wertspalte ist die DRITTE.
        -- SIEBEN SEIT 0.164.0 (der Haken "Stopp").
        -- ACHT SEIT 0.168.11 (der Haken "Ziel").
        wahr("7b3 die Platzreihe hat keine Fächer",
            type(faecher) == "table" and #faecher == 8)
        if type(faecher) == "table" and #faecher == 8 then
            local wert = faecher[3]:GetWidth()
            for i, fa in ipairs(faecher) do
                if i ~= 3 and fa:GetWidth() >= wert then
                    melde("7b3 DIE WERTSPALTE IST NICHT DIE BREITESTE:"
                        .. " Spalte " .. i .. " misst " .. fa:GetWidth()
                        .. ", die Wertspalte " .. wert)
                end
            end
            -- Und die schmalen Spalten tragen ihre Beschriftung noch:
            -- "entfernen" ist das laengste Wort darin.
            wahr("7b3 die schmalen Spalten sind zu eng geworden",
                faecher[1]:GetWidth() >= 70)
        end
    end



    local function Waehle(baustein, wert)
        local w = baustein and baustein.liste
        if not w then return false end
        if type(w.Klicken) == "function" and (w._erzeuger or w.sanaMenue) then
            return w:Klicken(wert) and true or false
        end
        return false
    end
    local function Tippe(baustein, text)
        local k = baustein and baustein.kasten
        if not k then return false end
        k:SetText(text)
        if k._skripte and k._skripte.OnEnterPressed then
            k._skripte.OnEnterPressed(k)
            return true
        end
        return false
    end
    local function Druecke(baustein)
        local k = baustein and baustein.knopf
        if not k then return false end
        if k._skripte and k._skripte.OnClick then
            k._skripte.OnClick(k)
            return true
        end
        return false
    end

    -- Auf den Spielerrahmen wechseln. Gemessen wird danach an SEINEM
    -- Knopf.
    wahr("7b3 Wechsel auf spieler misslingt", Waehle(listen3[1], "spieler"))
    pruefe("7b3 Rahmenwahl nicht auf spieler", F.Rahmen(), "spieler")
    local E73 = S.rahmen.charakter
    local kSp = E73 and E73.rahmen and E73.rahmen["spieler"]
        and E73.rahmen["spieler"].knopf
    wahr("7b3 kein Spielerknopf zum Messen", kSp ~= nil)

    -- Die sieben Arten stehen wirklich in der Liste. "steht gar nicht
    -- drin" und "steht drin, tut nichts" sind sonst derselbe
    -- Fehlschlag.
    pruefe("7b3 nicht sieben Arten angeboten",
        #PlatzArt(1).liste:Angebot(), 7)

    -- DER ERFASSUNGSKNOPF, auf der echten Seite (0.69.0).
    --
    -- Bis 0.68.0 standen hier die acht Vorsaetze und die sieben Tasten
    -- als Angebot zweier Auswahllisten. Die Listen sind weg; was sie
    -- anboten, prueft jetzt Pruefung/bindung_dry.lua am Datenmodell.
    -- HIER wird gemessen, was keine Liste mehr leisten kann: dass ein
    -- TASTENDRUCK in der Zeile ankommt.
    do
        local fang = PlatzFang(1)
        wahr("7b3 kein Erfassungsknopf am ersten Platz", fang ~= nil)
        local k = fang and fang.knopf
        wahr("7b3 der Erfassungsknopf hat keinen Knopf", k ~= nil)
        if k then
            -- INSTRUMENTBELEG: er fangt noch nicht. Sonst koennte die
            -- Frage danach nichts unterscheiden.
            pruefe("7b3 der Erfassungsknopf fangt schon vor dem Klick",
                fang.Fangt(), false)
            -- Und er zeigt, was dasteht -- die erste Vorgabezeile ist
            -- Linksklick ohne Zusatztaste.
            local function Zeigt()
                local t = k.sanaText
                return t and t._text or nil
            end
            pruefe("7b3 der Erfassungsknopf zeigt die Belegung nicht",
                Zeigt(), "Links")

            -- JETZT FANGEN. Ueber den Klick und nicht ueber fang.Fangen():
            -- der Weg des Nutzers ist der Klick, und ein Knopf, dessen
            -- OnClick nichts tut, waere sonst nicht zu sehen.
            -- UEBER DEN HORCHER und nicht ueber den Knopf (0.69.2):
            -- die Tastatur haengt seit dieser Fassung an einem eigenen
            -- toplevel/DIALOG-Rahmen, weil sie am Rollfach-Knopf nie
            -- ankam. Der Lauf feuert darum dort, wo der Client feuert
            -- -- so ist zugleich geprueft, dass der Horcher den
            -- aktiven Fang ueberhaupt findet.
            local function HorcherTaste(taste)
                local h = F.Tastenhorcher()
                if not (h and h._skripte and h._skripte.OnKeyDown) then
                    return false
                end
                h._skripte.OnKeyDown(h, taste)
                return true
            end
            local function HorcherRad(delta)
                local h = F.Tastenhorcher()
                if not (h and h._skripte and h._skripte.OnMouseWheel) then
                    return false
                end
                h._skripte.OnMouseWheel(h, delta)
                return true
            end

            -- UEBER Mausklick UND NICHT OnClick DIREKT: ein Klick ist
            -- Down UND Up, und welches den OnClick ausloest, sagt
            -- RegisterForClicks. Ein Lauf, der nur eines schickt,
            -- prueft die halbe Wirklichkeit -- so ist in 0.69.0 ein
            -- Knopf durchgekommen, der nach jeder Belegung sofort
            -- wieder zu fangen anfing.
            wahr("7b3 der Klick kommt nicht an", k:Mausklick("LeftButton"))
            pruefe("7b3 der Klick startet die Erfassung nicht",
                fang.Fangt(), true)
            wahr("7b3 der fangende Knopf sagt es nicht an",
                (Zeigt() or ""):find("Taste", 1, true) ~= nil)

            -- EINE TASTE. Ueber das Skript, wie der Client es ruft.
            local vorher = Zk.Liste("spieler")[1]["taste"]
            -- DER HORCHER IST DA, sobald einer fangt. Ohne diese Zeile
            -- koennte HorcherTaste still "false" geben und jede
            -- Behauptung darunter waere ueber nichts.
            wahr("7b3 kein Tastenhorcher, obwohl gefangen wird",
                F.Tastenhorcher() ~= nil)
            wahr("7b3 der Horcher ist waehrend des Fangs versteckt",
                F.Tastenhorcher() and F.Tastenhorcher():IsShown())

            -- SEINE VIER EIGENSCHAFTEN. Ob ein Rahmen Tastendruecke
            -- BEKOMMT, entscheidet die Engine nach Regeln, die in
            -- Blizzards Quellbaum nirgends stehen -- gemessen werden
            -- kann darum nur, DASS Sana die vier Aufrufe macht. Das
            -- ist Buchfuehrung und hier das einzig Moegliche; ohne sie
            -- waeren vier Zeilen ungedeckt, von denen in 0.69.2 alles
            -- abhaengt. Die Werte sind Blizzards (QuickKeybind.xml:20
            -- und :89).
            do
                local h = F.Tastenhorcher()
                pruefe("7b3 der Horcher hat keine Tastatur",
                    h:IsKeyboardEnabled(), true)
                pruefe("7b3 der Horcher ist nicht toplevel",
                    h:IsToplevel(), true)
                pruefe("7b3 der Horcher liegt nicht auf DIALOG",
                    h:GetFrameStrata(), "DIALOG")
                -- OHNE MAUS: ein Faenger ueber dem ganzen Schirm
                -- schluckte sonst jeden Klick.
                pruefe("7b3 der Horcher faengt die Maus",
                    h._maus, false)
            end
            wahr("7b3 der Tastendruck kommt nicht am Horcher an",
                HorcherTaste("F"))
            pruefe("7b3 der Tastendruck beendet die Erfassung nicht",
                fang.Fangt(), false)
            pruefe("7b3 die Taste kam nicht in der Zeile an",
                Zk.Liste("spieler")[1]["taste"], "F")
            wahr("7b3 der Instrumentbeleg: die Taste war vorher schon F",
                vorher ~= "F")
            pruefe("7b3 der Knopf zeigt die neue Belegung nicht",
                Zeigt(), "F")

            -- DAS RAD ebenso -- und das ist die Haelfte des Auftrags.
            k:Mausklick("LeftButton")
            wahr("7b3 das Rad kommt nicht am Horcher an", HorcherRad(1))
            pruefe("7b3 das Rad kam nicht in der Zeile an",
                Zk.Liste("spieler")[1]["taste"], "SCROLLUP")
            pruefe("7b3 der Knopf zeigt die Radbelegung nicht",
                Zeigt(), "Rad hoch")

            -- UND ESCAPE BRICHT AB, ohne etwas zu setzen.
            k:Mausklick("LeftButton")
            HorcherTaste("ESCAPE")
            pruefe("7b3 ESCAPE beendet die Erfassung nicht",
                fang.Fangt(), false)
            pruefe("7b3 ESCAPE hat die Belegung geaendert",
                Zk.Liste("spieler")[1]["taste"], "SCROLLUP")

            -- Zurueck auf Linksklick, damit die Behauptungen danach
            -- dieselbe Lage sehen wie bisher.
            k:Mausklick("LeftButton")
            k:Mausklick("LeftButton")
            pruefe("7b3 der Mausklick kam nicht in der Zeile an",
                Zk.Liste("spieler")[1]["taste"], 1)

            -- UND DANACH IST DER FANG AUS. Das ist die Behauptung, die
            -- in 0.69.0 fehlte, und sie ist die wichtigste am ganzen
            -- Knopf: ein Mausklick ist Down UND Up. Wer im Fangmodus
            -- auf "AnyDown" umstellt und beim Nehmen auf "AnyUp"
            -- zurueck, laesst das Up DESSELBEN Klicks den naechsten
            -- Fang starten -- der Knopf springt nach jeder Belegung
            -- sofort wieder auf "Taste druecken", und man kommt nie
            -- heraus. Beim Rad faellt es nicht auf, weil es dort kein
            -- Up gibt; gemeldet hat es der Nutzer mit einem Video.
            pruefe("7b3 DER FANG LAEUFT NACH DEM MAUSKLICK WEITER --"
                .. " das Up startet ihn neu", fang.Fangt(), false)

            -- UND EINE ANDERE MAUSTASTE KOMMT AUCH AN. Ohne
            -- RegisterForClicks gilt Blizzards Vorgabe "LeftButtonUp"
            -- (SimpleButtonAPIDocumentation.lua:271-280) -- dann waere
            -- allein die linke Taste belegbar, und das faellt bei
            -- einer Pruefung auf, die nur links klickt, nie auf.
            k:Mausklick("LeftButton")
            k:Mausklick("RightButton")
            pruefe("7b3 die rechte Maustaste kam nicht an",
                Zk.Liste("spieler")[1]["taste"], 2)
            pruefe("7b3 der Fang laeuft nach der rechten Taste weiter",
                fang.Fangt(), false)
            -- Zurueck auf links fuer die Behauptungen danach.
            k:Mausklick("LeftButton")
            k:Mausklick("LeftButton")
            pruefe("7b3 zurueck auf Links misslingt",
                Zk.Liste("spieler")[1]["taste"], 1)

            -- EINE REINE ZUSATZTASTE IST KEINE BELEGUNG. Gemessen mit
            -- Blizzards eigener Liste (IsKeyPressIgnoredForBinding);
            -- ohne diesen Zweig waere "Shift" eine Taste, auf der ein
            -- Zauber liegt und die man nie allein druecken kann.
            k:Mausklick("LeftButton")
            for _, meta in ipairs({"LSHIFT", "RCTRL", "ALT", "UNKNOWN"}) do
                HorcherTaste(meta)
                wahr("7b3 " .. meta .. " beendet die Erfassung",
                    fang.Fangt())
                pruefe("7b3 " .. meta .. " kam als Belegung an",
                    Zk.Liste("spieler")[1]["taste"], 1)
            end

            -- UND EINE SECHSTE MAUSTASTE EBENSO: TASTEN bietet fuenf
            -- an. Abbrechen sahe aus wie "angenommen".
            k:Mausklick("Button6")
            wahr("7b3 Button6 beendet die Erfassung", fang.Fangt())
            pruefe("7b3 Button6 kam als Belegung an",
                Zk.Liste("spieler")[1]["taste"], 1)

            -- VERSCHWINDET DER KNOPF, HOERT ER AUF. Sonst frisst eine
            -- andere Seite die Tastatur -- EnableKeyboard bleibt am
            -- Rahmen, auch wenn niemand ihn sieht.
            if k._skripte and k._skripte.OnHide then
                k._skripte.OnHide(k)
            end
            pruefe("7b3 OnHide beendet die Erfassung nicht",
                fang.Fangt(), false)
            pruefe("7b3 der Horcher steht nach dem OnHide noch",
                F.Tastenhorcher():IsShown(), false)

            -- UND OHNE FANG NIMMT DIE EINGABE NICHTS AN. Der Horcher
            -- steht zwar nur waehrend einer Erfassung, aber die Weiche
            -- im Eingang ist der Riegel -- ohne sie schriebe ein
            -- nachlaufendes Ereignis in eine Zeile, die niemand
            -- belegen wollte.
            do
                local vorher = Zk.Liste("spieler")[1]["taste"]
                fang.Taste("G")
                fang.Rad(1)
                pruefe("7b3 eine Taste ohne Fang kam doch an",
                    Zk.Liste("spieler")[1]["taste"], vorher)
            end

            -- ZWEI FANGKNOEPFE HORCHEN NIE ZUGLEICH. Sonst nimmt ein
            -- Tastendruck zwei Zeilen auf einmal.
            local fang2 = PlatzFang(2)
            local k2 = fang2 and fang2.knopf
            wahr("7b3 kein zweiter Erfassungsknopf", k2 ~= nil)
            if k2 and k._skripte and k2._skripte then
                k:Mausklick("LeftButton")
                pruefe("7b3 der erste fangt nicht", fang.Fangt(), true)
                k2:Mausklick("LeftButton")
                pruefe("7b3 der erste fangt noch, obwohl der zweite dran ist",
                    fang.Fangt(), false)
                pruefe("7b3 der zweite fangt nicht", fang2.Fangt(), true)
                -- UND DER HORCHER STEHT NOCH. An() loest den vorigen
                -- und startet gleich darauf den neuen; ein Hide
                -- dazwischen naehme dem neuen seinen Horcher, und das
                -- faellt sonst erst im Spiel auf.
                wahr("7b3 der Horcher ist nach dem Wechsel versteckt",
                    F.Tastenhorcher() and F.Tastenhorcher():IsShown())
                HorcherTaste("ESCAPE")
                pruefe("7b3 der Horcher steht nach dem Abbruch noch",
                    F.Tastenhorcher():IsShown(), false)
            end
        end
    end

    do
        wahr("7b3 die Rahmenwahl hat ihre Marke verloren",
            listen3[1].marke ~= nil)
        pruefe("7b3 eine Auswahl ohne Beschriftung hat doch eine Marke",
            PlatzArt(1).marke, nil)
        pruefe("7b3 ein Feld ohne Beschriftung hat doch eine Marke",
            felder3[1].marke, nil)
        local _, _, _, x1 = PlatzArt(1).liste:GetPoint(1)
        pruefe("7b3 die Auswahl ohne Marke sitzt nicht am linken Rand", x1, 0)
        local _, _, _, x2 = listen3[1].liste:GetPoint(1)
        wahr("7b3 die Rahmenwahl sitzt am linken Rand -- ihre Marke ist weg",
            type(x2) == "number" and x2 >= 80)
        -- Und die Auswahl passt in ihr Spaltenfach. Mit Marke wäre
        -- sie 90 breit und stuende über den Rand hinaus.
        local breite = PlatzArt(1).liste:GetWidth()
        local fach = PlatzArt(1):GetWidth()
        wahr("7b3 die Auswahl ist breiter als ihr Fach",
            type(breite) == "number" and type(fach) == "number"
            and breite <= fach)
    end

    -- Ein leerer Platz blendet sich aus: zwei Vorgabezeilen, sechs
    -- leere Plätze.
    --
    -- FRISCH GESAMMELT und nicht über die Liste vom Aufbau: seit
    -- 0.35.0 werden Plätze NACHGELEGT, wenn die Belegung wächst --
    -- eine Zählung über die acht vom Anfang sähe die neuen nie und
    -- bliebe bei acht stehen, egal wie lang die Liste ist.
    local function Sichtbar()
        local alle = Sammeln(inh, "liste", {})
        local n = 0
        -- Je Platz ZWEI Auswahllisten (0.69.0); davor steht die
        -- Rahmenwahl, dahinter die Quellwahl. Die erste je Platz ist
        -- die Art.
        for i = 2, #alle - 1, 2 do
            -- GEMESSEN AM HALTER, nicht am Bedienelement darin: Sana
            -- versteckt den Halter, und ein Kind eines versteckten
            -- Rahmens bleibt im Spiel selbst "shown" (es wird nur
            -- nicht gezeichnet). Eine Prüfung auf dem Kind würde
            -- also nie anschlagen.
            if alle[i]:IsShown() then n = n + 1 end
        end
        return n
    end
    pruefe("7b3 nicht zwei sichtbare Plätze", Sichtbar(), 2)
    -- UND ZWEI SICHTBARE ERFASSUNGSKNOEPFE. Sichtbar() zaehlt die
    -- Artauswahlen; der Fang ist ein eigener Baustein mit eigenem
    -- SetShown, und eine Gegenprobe, die es wegnahm, lief ohne diese
    -- Zeile still durch.
    do
        local n = 0
        for _, b in ipairs(faenge3) do
            if b:IsShown() then n = n + 1 end
        end
        pruefe("7b3 nicht zwei sichtbare Erfassungsknöpfe", n, 2)
    end
    -- Und der Wertehinweis eines leeren Platzes ebenso.
    pruefe("7b3 der Haken \"Tote\" steht bei einer ziel-Zeile",
        haken3[1]:IsShown(), false)
    pruefe("7b3 das Wertfeld steht bei einer ziel-Zeile",
        felder3[1]:IsShown(), false)

    -- Eine Zeile auf Zauber stellen -- und am KNOPF nachsehen.
    --
    -- SEIT 0.13.0 STEHT DORT DIE AUSWAHL, NICHT DAS FELD. Beide
    -- liegen im SELBEN Spaltenfach übereinander; genau einer von
    -- beiden ist zu sehen.
    wahr("7b3 Art auf zauber misslingt", Waehle(PlatzArt(1), "zauber"))
    pruefe("7b3 die Zauberauswahl kommt bei zauber nicht",
        PlatzZauber(1):IsShown(), true)
    pruefe("7b3 das Wertfeld steht neben der Zauberauswahl",
        felder3[1]:IsShown(), false)
    pruefe("7b3 der Haken \"Tote\" kommt bei zauber nicht",
        haken3[1]:IsShown(), true)
    -- EINE UEBERSCHRIFT IST KEIN WERT. Die Zeile trägt noch keine
    -- Kennung; angezeigt werden muss der Platzhalter "--" und nicht
    -- der Name der ersten Fähigkeitsgruppe. Zaehlte die Anzeige die
    -- Überschriften mit, fände sie die erste mit wert == nil -- und
    -- ein ungesetzter Wert ist auch nil.
    do
        -- SEIT 0.20.1 am _vorgabetext gemessen und nicht mehr am
        -- WAS DER GESCHLOSSENE KNOPF ZEIGT. Bis 0.34.0 war das
        -- Blizzards Platzhalter (SetDefaultText) und der Text entstand
        -- erst durch Update(); seit 0.35.0 baut Sana den Knopf selbst
        -- und setzt den Text direkt -- eine Frage weniger und ein Weg
        -- weniger, auf dem er veralten kann.
        local function Angezeigt(b)
            local l = b and b.liste
            if type(l) ~= "table" then return nil end
            if type(l._text) == "string" then return l._text end
            return l.sanaText and l.sanaText._text or nil
        end
        pruefe("7b3 die leere Zauberzeile zeigt eine Überschrift als Wert",
            Angezeigt(PlatzZauber(1)), "--")
    end

    -- Die Auswahl liegt an DERSELBEN Stelle wie das Feld -- sonst
    -- wäre die Reihe doppelt hoch und die Seite 32 je Platz höher.
    do
        local _, _, _, xa, ya = PlatzZauber(1):GetPoint(1)
        local _, _, _, xf, yf = felder3[1]:GetPoint(1)
        pruefe("7b3 Auswahl und Feld stehen nicht auf derselben Höhe",
            ya, yf)
        pruefe("7b3 Auswahl und Feld stehen nicht in derselben Spalte",
            xa, xf)
    end

    -- DAS MENUE IST NACH FAEHIGKEITSGRUPPEN GETEILT, und der LETZTE
    -- Eintrag ist "Kennung eintippen". Gemessen am Aufbau, nicht nur
    -- am Angebot: Angebot() lässt die Überschriften weg (richtig --
    -- sie sind keine Werte), und ein Menü ohne jede Gliederung wäre
    -- damit nicht von einem geteilten zu unterscheiden.
    do
        local auf = PlatzZauber(1).liste:Aufbau()
        local titel = {}
        for _, e in ipairs(auf) do
            if e.art == "titel" then titel[#titel + 1] = e.text end
        end
        pruefe("7b3 das Zaubermenue ist nicht nach Gruppen geteilt",
            #titel, 2)
        pruefe("7b3 die erste Gruppe heißt nicht Allgemein",
            titel[1], "Allgemein")
        pruefe("7b3 die zweite Gruppe fehlt",
            titel[2], "Wiederherstellung")
        pruefe("7b3 der erste Titel steht nicht vor dem ersten Zauber",
            auf[1] and auf[1].art, "titel")
        -- Vor dem ERSTEN Element kein Strich.
        local striche = 0
        for _, e in ipairs(auf) do
            if e.art == "strich" then striche = striche + 1 end
        end
        pruefe("7b3 nicht genau zwei Striche (vor Gruppe 2 und vor"
            .. " \"Kennung eintippen\")", striche, 2)
        pruefe("7b3 der letzte Menueeintrag ist nicht \"Kennung eintippen\"",
            auf[#auf] and auf[#auf].text, "Kennung eintippen")
        pruefe("7b3 \"Kennung eintippen\" traegt den falschen Wert",
            auf[#auf] and auf[#auf].wert, "tippen")

        -------------------------------------------------
        -- 0.14.0: SYMBOLE STATT DER AUSWAHLPUNKTE
        --
        -- "bitte die Icons statt der Punkte in der Zauberliste
        -- anzeigen". Beides gehört gemessen: dass das Symbol dasteht
        -- UND dass der Punkt weg ist. Nur das eine zu prüfen liesse
        -- den halben Auftrag offen -- ein Eintrag mit Symbol UND Punkt
        -- wäre grün.
        -------------------------------------------------
        local zEintrag, tippEintrag = nil, nil
        for _, e in ipairs(auf) do
            if e.art == "eintrag" and e.wert == 2061 then zEintrag = e end
            if e.art == "eintrag" and e.wert == "tippen" then
                tippEintrag = e
            end
        end
        wahr("7b3 Blitzheilung fehlt im Menü", zEintrag ~= nil)
        if zEintrag then
            -- KEIN AUSWAHLPUNKT: ein Zauber ist ein Knopf.
            pruefe("7b3 der Zaubereintrag ist noch ein Auswahlpunkt",
                zEintrag.sorte, "knopf")
            -- UND SEIN EIGENES SYMBOL, nicht irgendeines: die Attrappe
            -- gibt Blitzheilung 135907 und Grosser Heilung 135913.
            -- Gemessen an der ganzen Folge, die Blizzards
            -- CreateTextureMarkup baut -- HÖHE VOR BREITE, elf Zahlen
            -- (TextureUtil.lua:263-277). Eine Probe auf "fängt mit |T
            -- an" liesse eine verdrehte Folge durch.
            --
            -- UND DER RANG STEHT DAHINTER (0.49.0). Diese Zeile ist
            -- die Stelle, an der der gemeldete Fehler im MENUE sichtbar
            -- wird -- Abschnitt 7b3a misst dieselbe Zeichenkette an
            -- Z.Zauberliste, hier steht sie im gebauten Eintrag. Beide
            -- gehören gemessen: die Liste könnte den Rang tragen und
            -- das Menü ihn wegwerfen.
            pruefe("7b3 das Symbol der Blitzheilung steht falsch da,"
                .. " oder der Rang fehlt",
                zEintrag.text,
                "|T135907:16:16:0:0:64:64:0:64:0:64|t Blitzheilung(Rang 5)")
            -- Und nicht etwa das Symbol des Nachbarn.
            wahr("7b3 der Zaubereintrag trägt ein fremdes Symbol",
                zEintrag.text:find("135913", 1, true) == nil)
        end
        -- "Kennung eintippen" ist KEIN Zauber und behält seinen
        -- Punkt: es ist eine Handlung, kein Wert mit Symbol.
        wahr("7b3 \"Kennung eintippen\" fehlt", tippEintrag ~= nil)
        if tippEintrag then
            pruefe("7b3 \"Kennung eintippen\" ist kein Auswahlpunkt mehr",
                tippEintrag.sorte, "punkt")
            wahr("7b3 \"Kennung eintippen\" traegt ein Symbol",
                tippEintrag.text:find("|T", 1, true) == nil)
        end
        -- Und die WAHL über einen Knopf schreibt die Kennung. Das
        -- geht nur, weil CreateButton die DATEN durchreicht
        -- (Menu.lua:892) -- vorher gab die Attrappe hier weniger her
        -- als das Spiel und hätte ein nil geschrieben.
        wahr("7b3 Blitzheilung wählen misslingt",
            Waehle(PlatzZauber(1), 2061))
        pruefe("7b3 die Wahl über den Knopf schreibt die Kennung nicht",
            Zk.Liste("spieler")[1]["zauber"], 2061)
        -- Der GESCHLOSSENE Knopf zeigt dasselbe Bild wie die Zeile:
        -- gemessen an seinem Text, so wie weiter oben.
        do
            local l = PlatzZauber(1).liste
            local letzter = (type(l._text) == "string") and l._text
                or (l.sanaText and l.sanaText._text)
            wahr("7b3 der geschlossene Knopf zeigt das Symbol nicht: "
                .. tostring(letzter),
                type(letzter) == "string"
                and letzter:find("|T135907:", 1, true) == 1
                and letzter:find("Blitzheilung", 1, true) ~= nil)
        end
        -- Der gewählte Eintrag ist eingefärbt -- ohne Auswahlpunkt
        -- gäbe es im offenen Menü sonst kein Zeichen dafür.
        do
            local wieder = nil
            for _, e in ipairs(PlatzZauber(1).liste:Aufbau()) do
                if e.art == "eintrag" and e.wert == 2061 then wieder = e end
            end
            wahr("7b3 der gewählte Zauber ist nicht eingefärbt",
                wieder and wieder.text:find("|cffffd100", 1, true) == 1)
            -- und der NICHT gewählte Nachbar eben nicht.
            local nachbar = nil
            for _, e in ipairs(PlatzZauber(1).liste:Aufbau()) do
                if e.art == "eintrag" and e.wert == 2060 then nachbar = e end
            end
            wahr("7b3 ein nicht gewaehlter Zauber ist eingefärbt",
                nachbar and nachbar.text:find("|cffffd100", 1, true) == nil)
        end
        -- Die KURZE Liste: spieler ist gewählt, 585 gehört nicht
        -- hinein.
        local angebot = PlatzZauber(1).liste:Angebot()
        pruefe("7b3 nicht drei Zauber plus \"Kennung eintippen\"",
            #angebot, 4)
        local gesehen = {}
        for _, e in ipairs(angebot) do gesehen[e.wert] = true end
        pruefe("7b3 der unfreundliche Zauber steht in der kurzen Liste",
            gesehen[585], nil)
        -- UND DIE GRUNDKENNUNG STEHT DRIN, nicht die ersetzende.
        wahr("7b3 die Grundkennung 61295 fehlt im Menü", gesehen[61295])
        pruefe("7b3 die ersetzende Kennung 77472 steht im Menü",
            gesehen[77472], nil)
    end

    -- AUSWAHL EINES ZAUBERS schreibt die Kennung in die Zeile UND
    -- setzt die Attribute am Knopf.
    wahr("7b3 einen Zauber wählen misslingt",
        Waehle(PlatzZauber(1), 61295))
    pruefe("7b3 die Kennung steht nicht in der Zeile",
        Zk.Liste("spieler")[1]["zauber"], 61295)
    -- DIE ZUSATZTASTE KOMMT JETZT AUS DEM TASTENZUSTAND (0.69.0):
    -- Shift halten und klicken. Bis 0.68.0 stand hier eine
    -- Auswahlliste.
    do
        local fang = PlatzFang(1)
        local k = fang and fang.knopf
        wahr("7b3 kein Erfassungsknopf fuer die Zusatztaste", k ~= nil)
        if k then
            k:Mausklick("LeftButton")                -- Erfassung an
            welt.zusatz = {shift = true}
            k:Mausklick("LeftButton")                -- Shift+Links
            welt.zusatz = nil
        end
        pruefe("7b3 Zusatztaste auf shift- misslingt",
            Zk.Liste("spieler")[1]["vorsatz"], "shift-")
        pruefe("7b3 die Taste hat sich beim Zusatz mitgeaendert",
            Zk.Liste("spieler")[1]["taste"], 1)
    end
    if kSp then
        pruefe("7b3 der Zauber kommt nicht am Spielerknopf an",
            kSp:GetAttribute("shift-macrotext1"),
            "/cast [@mouseover,nodead] Flutwelle\n/stopspelltarget")
        pruefe("7b3 das alte type1 hängt noch am Knopf",
            kSp:GetAttribute("type1"), nil)
    end
    -- Der Haken "Tote" dreht nodead auf dead.
    do
        local h = haken3[1].haken
        h:SetChecked(true)
        if h._skripte and h._skripte.OnClick then h._skripte.OnClick(h) end
        pruefe("7b3 \"Tote\" kommt nicht am Knopf an",
            kSp and kSp:GetAttribute("shift-macrotext1"),
            "/cast [@mouseover,dead] Flutwelle\n/stopspelltarget")
        h:SetChecked(false)
        if h._skripte and h._skripte.OnClick then h._skripte.OnClick(h) end
        -- EXAKT false, nie nil: ein fehlender Schlüssel würde von
        -- Sp.Auffuellen aus der Vorgabe zurueckgeholt.
        pruefe("7b3 \"Tote\" ist nach dem Abschalten kein Wahrheitswert",
            type(Zk.Liste("spieler")[1]["tot"]), "boolean")
    end
    -------------------------------------------------
    -- "KENNUNG EINTIPPEN" UND DER WEG ZURUECK (0.13.0)
    -------------------------------------------------
    wahr("7b3 \"Kennung eintippen\" waehlen misslingt",
        Waehle(PlatzZauber(1), "tippen"))
    pruefe("7b3 das Feld kommt nach \"Kennung eintippen\" nicht",
        felder3[1]:IsShown(), true)
    pruefe("7b3 die Auswahl bleibt nach \"Kennung eintippen\" stehen",
        PlatzZauber(1):IsShown(), false)
    -- "Kennung eintippen" IST KEIN WERT: die Kennung bleibt stehen.
    -- Schriebe die Auswahl den Merker in das Feld "zauber", wäre die
    -- Zeile leer und der Nutzer müsste von vorn anfangen.
    pruefe("7b3 \"Kennung eintippen\" hat die Kennung weggeworfen",
        Zk.Liste("spieler")[1]["zauber"], 61295)
    -- UND NUR DIESE ZEILE: Platz 2 trägt noch seine ziel-Zeile und
    -- darf gar kein Wertfeld zeigen.
    pruefe("7b3 \"Kennung eintippen\" hat Platz 2 mitgenommen",
        felder3[2]:IsShown(), false)

    -- Eine ungueltige Kennung wird übersprungen, nicht halb gesetzt.
    wahr("7b3 Unsinn tippen misslingt", Tippe(felder3[1], "quatsch"))
    pruefe("7b3 die ungueltige Kennung ist doch gesetzt",
        kSp and kSp:GetAttribute("shift-type1"), nil)

    -- EINE KENNUNG, DIE DAS ZAUBERBUCH NICHT HERGIBT, muss die
    -- Auswahl trotzdem ZEIGEN -- sonst stuende da eine Zeile, die der
    -- Nutzer nicht mehr erkennt und also nicht mehr richtigstellen
    -- kann. 4444 kennt C_Spell.GetSpellInfo, das Buch nicht.
    wahr("7b3 eine freie Kennung tippen misslingt",
        Tippe(felder3[1], "4444"))
    pruefe("7b3 die freie Kennung steht nicht in der Zeile",
        Zk.Liste("spieler")[1]["zauber"], 4444)
    do
        local auf = PlatzZauber(1).liste:Aufbau()
        local gesehen, mitNamen = {}, nil
        for _, e in ipairs(auf) do
            if e.art == "eintrag" then gesehen[e.wert] = e.text end
            if e.art == "titel" and e.text == "Nicht im Zauberbuch" then
                mitNamen = true
            end
        end
        wahr("7b3 die freie Kennung fehlt im Menü", gesehen[4444] ~= nil)
        -- DER NAME STEHT DARIN, nicht ER IST der Text: seit 0.14.0
        -- trägt ein Eintrag mit Symbol die |T...|t-Folge davor, und
        -- der GEWAEHLTE zusätzlich seine Farbe. Gemessen wird darum
        -- auf Enthaltensein -- und gleich daneben, dass beides
        -- wirklich dasteht, damit die Probe nicht zur blossen
        -- "irgendwas mit Volkszauber" verkommt.
        wahr("7b3 die freie Kennung steht nicht mit ihrem Namen da: "
            .. tostring(gesehen[4444]),
            type(gesehen[4444]) == "string"
            and gesehen[4444]:find("Volkszauber", 1, true) ~= nil)
        -- Symbol: C_Spell.GetSpellInfo kennt 4444 und gibt ein iconID
        -- her, also muss die Folge da sein -- auch für eine Kennung,
        -- die NICHT im Zauberbuch steht.
        wahr("7b3 die freie Kennung steht ohne Symbol da",
            gesehen[4444]:find("|T", 1, true) ~= nil)
        -- Und sie ist die gewählte, also eingefärbt.
        wahr("7b3 die gewählte Kennung ist nicht eingefärbt",
            gesehen[4444]:find("|cffffd100", 1, true) == 1)
        wahr("7b3 die freie Kennung steht ohne eigene Überschrift da",
            mitNamen)
    end
    -- Und eine, die auch C_Spell nicht kennt: dann die Kennung in Rot.
    -- Eine Zeile, die gar nicht mehr zu sehen ist, wäre der Fehler.
    wahr("7b3 eine unbekannte Kennung tippen misslingt",
        Tippe(felder3[1], "7777"))
    do
        local gesehen = {}
        for _, e in ipairs(PlatzZauber(1).liste:Aufbau()) do
            if e.art == "eintrag" then gesehen[e.wert] = e.text end
        end
        pruefe("7b3 die unbekannte Kennung steht nicht in Rot im Menü",
            gesehen[7777], "|cffff40407777|r")
    end
    -- Aenderbar bleibt sie: zurück auf 61295.
    wahr("7b3 Kennung zurück misslingt", Tippe(felder3[1], "61295"))

    -- ZURUECK ZUR LISTE: in der Art-Spalte "zauber" ERNEUT wählen.
    wahr("7b3 zauber erneut wählen misslingt",
        Waehle(PlatzArt(1), "zauber"))
    pruefe("7b3 die Liste kommt nach erneutem zauber nicht zurück",
        PlatzZauber(1):IsShown(), true)
    pruefe("7b3 das Feld bleibt nach erneutem zauber stehen",
        felder3[1]:IsShown(), false)

    -- DER MERKER HAENGT AN DER ZEILENTABELLE, NICHT AN DER NUMMER.
    -- Gemessen, indem die Zeile DAVOR entfernt wird: hängt der
    -- Merker an der Nummer, wandert das Tippfeld auf die falsche
    -- Zeile -- und das sieht im Spiel aus wie ein Gespenst.
    do
        local l = Zk.Liste("spieler")
        for i = #l, 1, -1 do l[i] = nil end
        l[1] = {["taste"] = 1, ["vorsatz"] = "", ["art"] = "zauber",
                ["zauber"] = 61295}
        l[2] = {["taste"] = 2, ["vorsatz"] = "", ["art"] = "zauber",
                ["zauber"] = 2061}
        l[3] = {["taste"] = 3, ["vorsatz"] = "", ["art"] = "zauber",
                ["zauber"] = 2060}
        F.Alles(inh)
        wahr("7b3 \"Kennung eintippen\" auf Platz 2 misslingt",
            Waehle(PlatzZauber(2), "tippen"))
        pruefe("7b3 Platz 2 zeigt nach \"Kennung eintippen\" kein Feld",
            felder3[2]:IsShown(), true)
        -- Jetzt die erste Zeile weg. Die getippte rutscht auf Platz 1.
        wahr("7b3 entfernen von Platz 1 misslingt", Druecke(PlatzWeg(1)))
        pruefe("7b3 nach dem Entfernen nicht zwei Zeilen",
            #Zk.Liste("spieler"), 2)
        pruefe("7b3 die getippte Zeile zeigt auf Platz 1 kein Feld",
            felder3[1]:IsShown(), true)
        pruefe("7b3 der Merker ist auf die NUMMER gewandert"
            .. " -- Platz 2 tippt jetzt auch", felder3[2]:IsShown(), false)
        pruefe("7b3 Platz 2 zeigt nach dem Entfernen keine Auswahl",
            PlatzZauber(2):IsShown(), true)

        -- Aufraeumen für die Fälle danach: eine Zeile, Zauber
        -- 61295, Zusatztaste shift-.
        local l2 = Zk.Liste("spieler")
        for i = #l2, 1, -1 do l2[i] = nil end
        l2[1] = {["taste"] = 1, ["vorsatz"] = "shift-", ["art"] = "zauber",
                 ["zauber"] = 61295, ["tot"] = false}
        l2[2] = {["taste"] = 2, ["vorsatz"] = "", ["art"] = "menue"}
        Zk.AlleAnwenden()
        F.Alles(inh)
    end

    -- Ein anderer Rahmen hat das NICHT mitbekommen -- der ganze Punkt
    -- dieser Runde.
    do
        local kGr = nil
        for knopf in pairs(S.rahmen.knopf.alle) do
            if knopf.rahmen == "gruppe" then kGr = knopf end
        end
        wahr("7b3 kein Gruppenknopf zum Messen", kGr ~= nil)
        if kGr then
            pruefe("7b3 der Gruppenknopf hat den Zauber MITBEKOMMEN",
                kGr:GetAttribute("shift-macrotext1"), nil)
            pruefe("7b3 der Gruppenknopf hat sein ziel verloren",
                kGr:GetAttribute("type1"), "target")
        end
    end

    -- Zeile hinzufügen und wieder entfernen.
    local hinzu = wegs3[PLAETZE + 1]
    local uebernehmen = wegs3[PLAETZE + 2]
    wahr("7b3 hinzufügen misslingt", Druecke(hinzu))
    pruefe("7b3 nicht drei Zeilen", #Zk.Liste("spieler"), 3)
    pruefe("7b3 nicht drei sichtbare Plätze", Sichtbar(), 3)
    wahr("7b3 entfernen misslingt", Druecke(PlatzWeg(3)))
    pruefe("7b3 nicht wieder zwei Zeilen", #Zk.Liste("spieler"), 2)
    pruefe("7b3 nicht wieder zwei sichtbare Plätze", Sichtbar(), 2)

    -- HINZUFUEGEN UND ENTFERNEN SETZEN DEN MERKER. Nach dem Laden
    -- steht er für alle sechs Rahmen schon auf true -- die Frage ist
    -- also nur an einem Abschnitt zu stellen, dessen Merker von Hand
    -- zurueckgedreht wurde (und genau so sieht ein Abschnitt aus, den
    -- Sp.Rahmenteil für einen später dazugekommenen Rahmen anlegt).
    do
        Zk.Einstellung("spieler")["gefuellt"] = false
        Druecke(hinzu)
        pruefe("7b3 hinzufügen setzt den Merker nicht",
            Zk.Einstellung("spieler")["gefuellt"], true)
        Zk.Einstellung("spieler")["gefuellt"] = false
        Druecke(PlatzWeg(3))
        pruefe("7b3 entfernen setzt den Merker nicht",
            Zk.Einstellung("spieler")["gefuellt"], true)
        -- Und übernehmen ebenso.
        Zk.Einstellung("ziel")["gefuellt"] = false
        wahr("7b3 übernehmen nach spieler misslingt",
            Zk.Uebernehmen("spieler", "ziel"))
        pruefe("7b3 übernehmen setzt den Merker am Ziel nicht",
            Zk.Einstellung("ziel")["gefuellt"], true)
    end

    -- Von einem Rahmen übernehmen -- und die Listen sind DANACH
    -- unabhängig.
    wahr("7b3 Quelle auf gruppe misslingt", Waehle(quelleListe, "gruppe"))
    -- Der gewählte Rahmen steht NICHT in der Quellenliste: sich
    -- selbst zu übernehmen hat keinen Sinn.
    do
        local gesehen = false
        for _, e in ipairs(quelleListe.liste:Angebot()) do
            if e.wert == "spieler" then gesehen = true end
        end
        pruefe("7b3 der gewählte Rahmen steht in der Quellenliste",
            gesehen, false)
    end
    wahr("7b3 übernehmen misslingt", Druecke(uebernehmen))
    do
        local lSp, lGr = Zk.Liste("spieler"), Zk.Liste("gruppe")
        pruefe("7b3 nicht übernommen", #lSp, #lGr)
        wahr("7b3 beide Rahmen teilen die Liste", lSp ~= lGr)
        wahr("7b3 beide Rahmen teilen die erste Zeile", lSp[1] ~= lGr[1])
        lSp[1]["taste"] = 5
        pruefe("7b3 die Änderung schlägt auf den Quellrahmen durch",
            lGr[1]["taste"], 1)
        lSp[1]["taste"] = 1
    end

    -------------------------------------------------
    -- DIE HÖHE IST KONSTANT, auch bei voller Liste
    --
    -- Das ist die Behauptung, die die festen Zeilenplaetze trägt.
    -- Wächst die Seite mit der Liste, würde sie bei zwoelf Zeilen
    -- weit über die 440 hinauslaufen -- und eine Seite rollt nicht.
    -------------------------------------------------
    local vorher = -(inh._sanaY or 0)
    do
        -- UNTERSCHEIDBARE ZEILEN: zwoelf Makrotexte, jeder mit seiner
        -- Nummer darin. Zwoelf gleiche Zeilen würden die Frage
        -- "welche steht auf Platz 1?" nicht beantworten -- und genau
        -- die entscheidet, ob die Seite wirklich blaettert.
        local l = Zk.Liste("spieler")
        for i = #l, 1, -1 do l[i] = nil end
        for i = 1, 12 do
            l[i] = {["taste"] = ((i - 1) % 5) + 1, ["vorsatz"] = "",
                    ["art"] = "text", ["text"] = "/say Zeile" .. i}
        end
        F.Alles(inh)
        pruefe("7b3 die Höhe hängt an der Zahl der Zeilen",
            -(inh._sanaY or 0), vorher)
        if -(inh._sanaY or 0) > NUTZBAR then
            melde("7b3 die Seite ist bei voller Liste zu hoch: "
                .. -(inh._sanaY or 0) .. " von " .. NUTZBAR)
        end
        -- SEIT 0.35.0 BEKOMMT JEDE ZEILE IHREN EIGENEN PLATZ.
        --
        -- Bis dahin waren es fünf, und alles darüber hinaus war nur
        -- über einen Blätterknopf zu erreichen. Die alte Frage --
        -- "ist jede Zeile erreichbar?" -- gilt weiter, nur lautet die
        -- Antwort jetzt "alle gleichzeitig" statt "nacheinander".
        --
        -- DIE PLÄTZE MÜSSEN NACHGELEGT WORDEN SEIN: beim Aufbau waren
        -- es acht, die Liste hat zwölf. Gesammelt wird darum neu --
        -- die alte Liste kennt die neuen nicht.
        local felderAlle = Sammeln(inh, "kasten", {})
        pruefe("7b3 ES WURDEN KEINE PLÄTZE NACHGELEGT", #felderAlle, 12)
        pruefe("7b3 bei zwoelf Zeilen nicht zwoelf sichtbare Plätze",
            Sichtbar(), 12)
        for i = 1, 12 do
            pruefe("7b3 Platz " .. i .. " zeigt nicht die Zeile " .. i,
                felderAlle[i].kasten._text, "/say Zeile" .. i)
        end

        -- UND DER ENTFERNEN-KNOPF VON PLATZ 1 TRIFFT DIE ERSTE ZEILE.
        -- Ohne diese Zeile wäre nicht zu unterscheiden, ob die Plätze
        -- wirklich auf ihre Zeile zeigen oder nur gleich aussehen.
        -- NICHT knoepfeAlle[1]: seit 0.69.0 ist der ERSTE Knopf einer
        -- Zeile der Erfassungsknopf, und ihn zu druecken startet nur
        -- die Erfassung. Gesucht ist der erste, der keiner ist.
        local wegAlle = {}
        for _, b in ipairs(Sammeln(inh, "knopf", {})) do
            if type(b.Fangt) ~= "function" then wegAlle[#wegAlle + 1] = b end
        end
        wahr("7b3 entfernen auf Platz 1 misslingt",
            Druecke(wegAlle[1]))
        pruefe("7b3 nicht elf Zeilen uebrig", #Zk.Liste("spieler"), 11)
        do
            local ersteDa, zweiteDa = false, false
            for _, z in ipairs(Zk.Liste("spieler")) do
                if z["text"] == "/say Zeile1" then ersteDa = true end
                if z["text"] == "/say Zeile2" then zweiteDa = true end
            end
            pruefe("7b3 Zeile 1 steht nach dem Entfernen noch da",
                ersteDa, false)
            pruefe("7b3 entfernen hat eine andere Zeile getroffen",
                zweiteDa, true)
        end

        -- UND DIE HÖHE DER SEITE STEHT IMMER NOCH. Das ist der Grund,
        -- aus dem die Plätze in einem Rollfach stehen: sie wachsen
        -- hinein, nicht in die Seite.
        pruefe("7b3 die Höhe hat sich durch die Plätze geändert",
            -(inh._sanaY or 0), vorher)

        -- EIN PLATZ, DER KEINE ZEILE MEHR HAT, BLENDET SICH AUS. Nach
        -- dem Entfernen sind es elf Zeilen, aber zwölf Plätze -- der
        -- zwoelfte muss weg sein. Ohne das stuende dort eine leere
        -- Reihe aus Auswahllisten.
        pruefe("7b3 ein Platz ohne Zeile bleibt stehen", Sichtbar(), 11)

        -- DER VERSATZ MUSS BEIM RAHMENWECHSEL GEKLEMMT WERDEN, und
        -- zwar bei jedem Zugriff, nicht nur beim Blaettern. Der
        -- Spielerrahmen steht hier auf Versatz 5; der Fokusrahmen hat
        -- nur seine zwei Vorgabezeilen. Ohne Klemmung zeigte die Seite
        -- die Zeilen 6 bis 10 einer zweizeiligen Liste -- fünf leere
        -- Plätze, und der Nutzer käme an seine beiden Zeilen nicht
        -- mehr heran. Gemessen am ersten Platz: er muss die ERSTE
        -- Zeile des neuen Rahmens zeigen.
        wahr("7b3 Wechsel auf fokus misslingt", Waehle(listen3[1], "fokus"))
        pruefe("7b3 falscher Rahmen nach dem Wechsel", F.Rahmen(), "fokus")
        pruefe("7b3 Fokus hat nicht seine zwei Vorgabezeilen",
            #Zk.Liste("fokus"), 2)
        -- Gemessen an der Zahl SICHTBARER Plätze: mit Klemmung sind
        -- es die zwei Zeilen des Fokusrahmens. Ohne Klemmung stuende
        -- der Versatz noch auf 5, die Plätze zeigten die Zeilen 6 und
        -- 7 einer zweizeiligen Liste -- und KEIN Platz wäre sichtbar.
        pruefe("7b3 Fokus zeigt nach dem Wechsel nicht zwei Plätze",
            Sichtbar(), 2)
        -- Zurück auf den Spielerrahmen, damit die Fälle danach
        -- denselben Stand sehen wie vorher.
        wahr("7b3 Rueckwechsel auf spieler misslingt",
            Waehle(listen3[1], "spieler"))
    end

    -------------------------------------------------
    -- DIE HÖHE BLEIBT KONSTANT, auch wenn ALLE FUENF Plätze einen
    -- Zauber tragen -- und auch, wenn alle fünf auf "Kennung
    -- eintippen" stehen (0.13.0)
    --
    -- Das ist die Behauptung, die "Auswahl und Feld übereinander"
    -- trägt. Lagen sie untereinander, wuechse jedes Fach um 32 und
    -- die Seite auf 590 von 440 -- und der Lauf oben mit zwoelf
    -- TEXT-Zeilen würde das NICHT finden, weil eine Textzeile gar
    -- keine Auswahl zeigt.
    -------------------------------------------------
    do
        local l = Zk.Liste("spieler")
        for i = #l, 1, -1 do l[i] = nil end
        for i = 1, PLAETZE do
            l[i] = {["taste"] = i, ["vorsatz"] = "", ["art"] = "zauber",
                    ["zauber"] = 61295}
        end
        F.Alles(inh)
        pruefe("7b3 bei fünf Zauberzeilen nicht fünf sichtbare Plätze",
            Sichtbar(), PLAETZE)
        pruefe("7b3 fünf Zauberzeilen ändern die Höhe",
            -(inh._sanaY or 0), vorher)
        if -(inh._sanaY or 0) > NUTZBAR then
            melde("7b3 bei fünf Zauberzeilen zu hoch: "
                .. -(inh._sanaY or 0) .. " von " .. NUTZBAR)
        end
        -- Und jetzt alle fünf auf "Kennung eintippen".
        for i = 1, PLAETZE do
            wahr("7b3 \"Kennung eintippen\" auf Platz " .. i .. " misslingt",
                Waehle(PlatzZauber(i), "tippen"))
        end
        for i = 1, PLAETZE do
            pruefe("7b3 Platz " .. i .. " zeigt kein Feld", felder3[i]:IsShown(), true)
            pruefe("7b3 Platz " .. i .. " zeigt noch die Auswahl",
                PlatzZauber(i):IsShown(), false)
        end
        pruefe("7b3 fünf getippte Zeilen ändern die Höhe",
            -(inh._sanaY or 0), vorher)
        if -(inh._sanaY or 0) > NUTZBAR then
            melde("7b3 bei fünf getippten Zeilen zu hoch: "
                .. -(inh._sanaY or 0) .. " von " .. NUTZBAR)
        end
    end

    -- "" IST NICHT nil. Eine leere Beschriftung muss WEITER eine
    -- (leere) Marke geben und damit dieselbe Geometrie wie bisher --
    -- sonst aenderte der Umbau das Verhalten der vier bestehenden
    -- Aufrufstellen mit. Gebaut wird auf der Anordnen-Seite, weil die
    -- Klick-Seite gegen die 440 gemessen wird und zwei Bausteine mehr
    -- sie verschoeben.
    do
        local anders = F.seiten["anordnen"]
        if anders and anders.inhalt then
            local leer = F.Liste(anders.inhalt, "", function() return {} end,
                function() return nil end, function() end)
            wahr("7b3 eine leere Beschriftung gibt keine Marke mehr",
                leer.marke ~= nil)
            local _, _, _, xl = leer.liste:GetPoint(1)
            wahr("7b3 eine leere Beschriftung nimmt keinen Platz mehr",
                type(xl) == "number" and xl >= 80)
            local leerFeld = F.Feld(anders.inhalt, "",
                function() return "" end, function() end)
            wahr("7b3 ein leer beschriftetes Feld gibt keine Marke mehr",
                leerFeld.marke ~= nil)
        end
    end

    -- Aufraeumen: die anderen Abschnitte dieses Laufs messen weiter.
    do
        local l = Zk.Liste("spieler")
        for i = #l, 1, -1 do l[i] = nil end
        l[1] = {["taste"] = 1, ["vorsatz"] = "", ["art"] = "ziel"}
        l[2] = {["taste"] = 2, ["vorsatz"] = "", ["art"] = "menue"}
        F.Alles(inh)
        Waehle(listen3[1], rJetzt)
    end
end

-------------------------------------------------
-- 7c. Die Optik IST Blizzards Einstellungsfenster
--
-- Gemessen wird gegen die Zahlen und Atlasnamen aus den Quellen BEIDER
-- Clients, nicht gegen einen Eindruck:
--   SettingsFrameTemplate
--     Blizzard_Settings_Shared/Mainline/Blizzard_SettingsPanelTemplates.xml:4
--     (in forever und retail byte-gleich, virtual, ohne eigene <Size>)
--   Zeile 175x20, Beschriftung TOPLEFT 36,1
--     Blizzard_CategoryList.xml:50 und :71-75
--   Options_List_Active / Options_List_Hover, je mit UseAtlasSize
--     Blizzard_CategoryList.lua:49 und :63
--   Seitentitel GameFontHighlightHuge bei TOPLEFT 7,-22,
--   darunter Options_HorizontalDivider
--     Blizzard_SettingsList.xml:14-23
--
-- WARUM SO SCHARF: eine Optik ist im Spiel zu sehen und im
-- Trockenlauf nicht. Was hier NICHT steht, prüft niemand -- und beim
-- nächsten Umbau fiele es lautlos auf die alte Vorlage zurück.
-------------------------------------------------
-- P.Größe und P.Höhe runden auf das Pixelraster (Pixel.lua:35/65),
-- darum mit Spielraum. Was NICHT gerundet wird -- rohe SetPoint und
-- die Größe, die ein Atlas selbst mitbringt --, wird auf die Stelle
-- geprüft.
local function nahe(t, ist, soll)
    if type(ist) ~= "number" or math.abs(ist - soll) > 1 then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet etwa " .. soll)
    end
end

local fR = F.rahmen
pruefe("7c Fenster nicht aus SettingsFrameTemplate",
    fR and fR._vorlage, "SettingsFrameTemplate")
-- Zweiter, unabhaengiger Zeuge: BasicFrameTemplate bringt TitleText
-- mit, SettingsFrameTemplate nicht. Ein Rahmen mit TitleText wäre
-- wieder der Goldrahmen.
pruefe("7c der Goldrahmen ist zurück (TitleText vorhanden)",
    fR and fR.TitleText, nil)

-- Die Maße. Der Umbau darf dem Inhalt NICHTS wegnehmen: Designer.lua
-- rechnet mit F.INHALT_BREITE, und der Hoehenlauf oben misst gegen
-- NUTZBAR. Das Fenster ist stattdessen gewachsen.
--
-- DIE ABSICHT IST "NICHT KLEINER", NICHT "GENAU 596". Bis 0.33.0 stand
-- hier die feste Zahl aus dem Umbau auf SettingsFrameTemplate; mit der
-- breiteren Fassung in 0.34.0 ist sie 680. Der Riegel bleibt, nur in
-- der Richtung, die er wirklich meint -- wachsen darf sie, schrumpfen
-- nicht.
wahr("7c nutzbare Breite geschrumpft -- der Inhalt hat verloren",
    type(F.INHALT_BREITE) == "number" and F.INHALT_BREITE >= 596)
-- DIE OBERGRENZE AUS DER VORSCHAU IST IN 0.57.0 GEFALLEN, und zwar
-- als Entscheidung des Nutzers: "880 trotzdem, Vorschau weicht". Bis
-- 0.56.0 stand hier INHALT_BREITE <= 696, gerechnet aus dem Platz, den
-- der schwebende Vorschaukasten des Designers neben dem Fenster
-- braucht. Der Kasten ist frei ziehbar und merkt sich seine Lage je
-- Vorlage -- wer das Fenster breit haben will, zieht ihn einmal weg.
--
-- WAS AN IHRE STELLE TRITT, ist die Frage, die jetzt wirklich zaehlt:
-- ist die Vorgabe auf diesem Schirm ueberhaupt ERREICHBAR? Eine
-- Vorgabe oberhalb der eigenen Obergrenze waere eine Zahl, die beim
-- ersten Oeffnen still auf etwas anderes geklemmt wird -- und dann
-- stuende im Quelltext eine Breite, die das Fenster nie hat.
wahr("7c die Vorgabebreite ist auf diesem Schirm nicht erreichbar",
    type(F.INHALT_BREITE) == "number"
    and F.INHALT_BREITE <= F.MaxInhaltBreite())
wahr("7c die Vorgabebreite liegt unter der Mindestbreite",
    type(F.INHALT_BREITE) == "number"
    and F.INHALT_BREITE >= F.INHALT_MIN)
-- UND DIE KLEMME SELBST, in beide Richtungen -- sonst traegt eine
-- Datenbank aus einer alten Fassung eine Breite, die das Fenster
-- unbedienbar macht.
pruefe("7c BreiteGeklemmt laesst eine Breite unter dem Mindestmass",
    F.BreiteGeklemmt(10), F.INHALT_MIN)
pruefe("7c BreiteGeklemmt laesst eine Breite ueber dem Schirm",
    F.BreiteGeklemmt(99999), F.MaxInhaltBreite())
pruefe("7c BreiteGeklemmt nimmt keine Zahl entgegen",
    F.BreiteGeklemmt("x"),
    math.min(F.MaxInhaltBreite(), F.INHALT_BREITE))
-- F.HOEHE IST DIE VORGABE, nicht das Maß (seit 0.50.0): das Fenster
-- lässt sich ziehen, und was dabei herauskommt, steht in
-- F.InhaltHoehe(). Diese Zeile hält die VORGABE fest.
pruefe("7c Inhaltsfach nicht mehr 452 hoch", F.HOEHE - F.KOPF - F.RAND, 452)

-------------------------------------------------
-- 7c2. DAS FENSTER LAESST SICH IN DER HÖHE ZIEHEN (0.50.0)
--
-- Verlangt: „können wir diesen internen Scrollbereich nicht entfernen
-- und stattdessen das Hauptfenster scrollbar und in seiner Größe
-- veränderbar [machen]“ -- ein hoeheres Fenster braucht den inneren
-- Balken gar nicht erst.
--
-- GEZOGEN WIRD IN DER ATTRAPPE NICHT. Wie beim Verschieben am
-- Titelband setzt der Lauf die Höhe selbst und ruft dann das
-- Skript -- die Attrappe hat keine Bildschleife, in der ein Rahmen
-- der Maus folgen könnte. Gemessen wird also alles AUSSER dem
-- Mausweg: der Griff, die Grenzen, dass die nutzbare Höhe mitwaechst,
-- dass die Fächer nachrechnen und dass die Höhe gespeichert wird.
-------------------------------------------------
do
    local griff = fR and fR.sanaZiehgriff
    wahr("7c2 kein Ziehgriff am Fenster", type(griff) == "table")
    wahr("7c2 das Fenster ist nicht ziehbar", fR and fR._ziehbar == true)

    -- DIE GRENZEN: seit 0.57.0 sind BEIDE Spannen echt. Bis 0.56.0
    -- stand bei der Breite zweimal dieselbe Zahl -- genau der Riegel,
    -- der sie festhielt, und die Behauptung hier hat ihn bewacht.
    -- Jetzt bewacht sie das Gegenteil: eine Breitenspanne, die
    -- wirklich eine ist, vom Mindestmass bis zu dem, was auf den
    -- Schirm passt.
    local g = fR and fR._grenzen
    wahr("7c2 keine Groessengrenzen gesetzt", type(g) == "table")
    if type(g) == "table" then
        wahr("7c2 die Breite ist noch festgenagelt", g[1] < g[3])
        pruefe("7c2 die Mindestbreite ist nicht das Mindestmass",
            g[1], F.BREITE - F.INHALT_BREITE + F.INHALT_MIN)
        pruefe("7c2 die Hoechstbreite passt nicht auf den Schirm",
            g[3], F.BREITE - F.INHALT_BREITE + F.MaxInhaltBreite())
        wahr("7c2 die Höhe ist ebenfalls festgenagelt", g[2] < g[4])
        wahr("7c2 die Mindesthoehe lässt keine Seite mehr uebrig",
            g[2] >= F.KOPF + 200 + F.RAND)
    end

    if type(griff) == "table" and griff._skripte then
        local vorher = F.NutzHoehe()
        -- "profile" seit 0.78.0: die Seite, die noch Laschen hat.
        local laschen = F.seiten["profile"]
        local fach = laschen and laschen.inhalt
            and laschen.inhalt._sanaLaschenFaecher
        local einFach = nil
        for _, v in pairs(fach or {}) do einFach = v.halter break end
        wahr("7c2 kein Laschenfach zum Messen"
            .. " -- dann sagt dieser Abschnitt nichts", einFach ~= nil)
        local fachVorher = einFach and einFach:GetHeight() or nil

        -- ZIEHEN: anfangen, Höhe setzen, loslassen.
        laeuft("7c2 OnDragStart", griff._skripte.OnDragStart, griff)
        wahr("7c2 StartSizing wurde nicht gerufen",
            fR._ziehtGroesse ~= nil)
        fR:SetHeight(F.HOEHE + 120)
        laeuft("7c2 OnDragStop", griff._skripte.OnDragStop, griff)

        local nachher = F.NutzHoehe()
        pruefe("7c2 die nutzbare Höhe wächst nicht mit",
            nachher, vorher + 120)
        pruefe("7c2 F.InhaltHoehe stimmt nicht mit F.FensterHoehe",
            F.FensterHoehe(), F.InhaltHoehe() + F.KOPF + F.RAND)
        -- UND DIE FAECHER RECHNEN NACH. Ohne das wäre das Fenster
        -- höher und die Seite darin genauso hoch wie vorher -- also
        -- ein Fenster mit Loch unten.
        if einFach and fachVorher then
            wahr("7c2 das Laschenfach ist nicht mitgewachsen ("
                .. tostring(fachVorher) .. " -> "
                .. tostring(einFach:GetHeight()) .. ")",
                einFach:GetHeight() > fachVorher + 100)
        end
        -- GESPEICHERT, und zwar die INHALTShoehe und nicht die des
        -- Fensters: beim nächsten Anmelden wird daraus wieder eine
        -- Fensterhoehe gerechnet.
        local t = S.kern.speicher.Teil("fenster")
        pruefe("7c2 die Höhe steht nicht in der Datenbank",
            type(t) == "table" and t["hoehe"], F.InhaltHoehe())

        -- GEKLEMMT: eine Zahl, die nie durch den Griff ging.
        pruefe("7c2 eine viel zu kleine Höhe wird nicht geklemmt",
            F.InhaltGeklemmt(10), F.InhaltGeklemmt(0))
        wahr("7c2 eine viel zu kleine Höhe kommt durch",
            F.InhaltGeklemmt(10) >= 240)
        wahr("7c2 eine viel zu große Höhe kommt durch",
            F.InhaltGeklemmt(99999) < 99999)
        pruefe("7c2 Unsinn gibt nicht die Vorgabe",
            F.InhaltGeklemmt("viel"), F.HOEHE - F.KOPF - F.RAND)

        -- UND ZURUECK auf die Vorgabe, damit die folgenden Abschnitte
        -- dieselbe Seite messen wie bisher.
        fR:SetHeight(F.HOEHE)
        F.HoeheGesetzt()
        pruefe("7c2 die Vorgabehoehe kommt nicht zurück",
            F.NutzHoehe(), vorher)
    end
end
wahr("7c Fenster zu schmal für die 175 der Leiste",
    F.BREITE >= 175 + F.INHALT_BREITE)

-------------------------------------------------
-- 7c3. DAS FENSTER LAESST SICH AUCH IN DER BREITE ZIEHEN (0.57.0)
--
-- Verlangt: "bitte das Hauptfenster vergroessern und variabel machen
-- mit der Zugecke". Bis 0.56.0 ging nur die Hoehe, und der Grund stand
-- im Kommentar bei GriffBauen: jeder Baustein haengt oben links und
-- bekommt seine Breite EINMAL beim Bauen.
--
-- WAS HIER GEMESSEN WIRD, ist genau das, was daran neu ist: die drei
-- Griffe, dass ein Zug die Breite wirklich aendert, dass die
-- Bausteine mitwachsen, und dass die Breite gespeichert wird. Der
-- Mausweg bleibt aussen vor, wie bei der Hoehe -- die Attrappe hat
-- keine Bildschleife.
-------------------------------------------------
do
    local gUnten = fR and fR.sanaZiehgriff
    local gRechts = fR and fR.sanaZiehgriffRechts
    local gEcke = fR and fR.sanaZiehgriffEcke
    wahr("7c3 kein Griff am rechten Rand", type(gRechts) == "table")
    wahr("7c3 kein Griff in der Ecke", type(gEcke) == "table")
    -- DREI VERSCHIEDENE, nicht dreimal derselbe: ein Tippfehler in
    -- GriffBauen haette sonst drei Verweise auf einen Rahmen gegeben.
    wahr("7c3 zwei Griffe sind derselbe Rahmen",
        gUnten ~= gRechts and gRechts ~= gEcke and gUnten ~= gEcke)

    if type(gRechts) == "table" and gRechts._skripte then
        local breiteVorher = F.InhaltBreite()
        -- EIN BAUSTEIN ZUM NACHMESSEN, und zwar einer aus dem
        -- Stapel einer gewoehnlichen Seite -- nicht aus dem
        -- Designer, der seine eigene Spaltenrechnung hat.
        local seite = F.Teil("gruppe")
        local baustein = nil
        for _, k in ipairs((seite and seite.inhalt
            and seite.inhalt._kinder) or {}) do
            if k._breite and k._breite > 100 then baustein = k break end
        end
        wahr("7c3 kein Baustein zum Nachmessen -- dann sagt dieser"
            .. " Abschnitt nichts", baustein ~= nil)
        local bausteinVorher = baustein and baustein._breite

        laeuft("7c3 OnDragStart rechts", gRechts._skripte.OnDragStart,
            gRechts)
        wahr("7c3 StartSizing wurde nicht gerufen",
            fR._ziehtGroesse ~= nil)
        -- NUR SO WEIT, WIE DER SCHIRM ES HERGIBT: MaxInhaltBreite
        -- klemmt, und ein Zug gegen die Klemme maesse nichts.
        local ziel = math.min(F.MaxInhaltBreite(), breiteVorher + 120)
        fR:SetWidth(F.BREITE - F.INHALT_BREITE + ziel)
        laeuft("7c3 OnDragStop rechts", gRechts._skripte.OnDragStop,
            gRechts)

        pruefe("7c3 die Inhaltsbreite waechst nicht mit",
            F.InhaltBreite(), ziel)
        pruefe("7c3 F.InhaltBreite passt nicht zu F.FensterBreite",
            F.FensterBreite(),
            F.BREITE - F.INHALT_BREITE + F.InhaltBreite())
        -- UND DIE BAUSTEINE RECHNEN NACH. Ohne das waere das Fenster
        -- breiter und alles darin so schmal wie vorher -- genau der
        -- Zustand, der 0.50.0 davon abgehalten hat, die Breite
        -- ueberhaupt freizugeben.
        if baustein and bausteinVorher then
            wahr("7c3 der Baustein ist nicht mitgewachsen ("
                .. tostring(bausteinVorher) .. " -> "
                .. tostring(baustein._breite) .. ")",
                baustein._breite > bausteinVorher)
        end
        -- GESPEICHERT wird die INHALTSbreite, wie bei der Hoehe.
        local t = S.kern.speicher.Teil("fenster")
        pruefe("7c3 die Breite steht nicht in der Datenbank",
            type(t) == "table" and t["breite"], F.InhaltBreite())

        -- UND ZURUECK, damit die folgenden Abschnitte dieselbe Seite
        -- messen wie bisher.
        fR:SetWidth(F.BREITE)
        F.BreiteGesetzt()
        pruefe("7c3 die Vorgabebreite kommt nicht zurück",
            F.InhaltBreite(), breiteVorher)
        if baustein and bausteinVorher then
            pruefe("7c3 der Baustein kommt nicht zurück",
                baustein._breite, bausteinVorher)
        end
    end

    -- UND DER FALL, DER DIESE GANZE RUNDE AUSGELOEST HAT: ein
    -- umbrechender Text wird im SCHMALEREN Fenster HOEHER. Zwei
    -- Bausteine haengen daran -- F.Hinweis misst GetStringHeight
    -- seines eigenen Textes, und die Kopfzeile jeder Seite tut
    -- dasselbe mit ihrer Beschreibung. Wer nur die Breite nachzieht
    -- und die Hoehe nicht, bekommt abgeschnittenen Text.
    --
    -- BIS 0.56.0 WAR DAS GAR NICHT ZU FRAGEN: die Attrappe gab
    -- GetStringHeight aus der TEXTLAENGE zurueck, 60 Zeichen je
    -- Zeile, ganz gleich wie breit der Text gesetzt war. Sie hat
    -- nichts Falsches behauptet -- sie war blind, und das faellt
    -- nicht auf, weil blinde Laeufe gruen sind. Dieselbe Lehre wie
    -- bei IsMouseEnabled (0.54.1) und issecretvalue (0.55.1).
    do
        local breiteVorher = F.InhaltBreite()
        local kopfVorher = F.KopfHoehe()
        fR:SetWidth(F.BREITE - F.INHALT_BREITE + F.INHALT_MIN)
        F.BreiteGesetzt()
        wahr("7c3 die Kopfzeile waechst beim schmaleren Fenster nicht"
            .. " (" .. tostring(kopfVorher) .. " -> "
            .. tostring(F.KopfHoehe()) .. ")",
            F.KopfHoehe() > kopfVorher)
        -- UND WAS DARAN HAENGT: die nutzbare Hoehe jeder Seite.
        -- Ohne diese Zeile waere die Kopfzeile hoeher und der Platz
        -- darunter unveraendert -- ein Fenster mit Loch.
        wahr("7c3 die nutzbare Hoehe folgt der Kopfzeile nicht",
            F.NutzHoehe() < 440)
        fR:SetWidth(F.BREITE)
        F.BreiteGesetzt()
        pruefe("7c3 die Kopfzeile kommt nicht zurueck",
            F.KopfHoehe(), kopfVorher)
        pruefe("7c3 die Breite kommt nicht zurueck",
            F.InhaltBreite(), breiteVorher)
    end

    -- DER GRIFF UNTEN SCHREIBT KEINE BREITE, der rechte keine Hoehe.
    -- Sonst traegt ein Zug an der einen Richtung die andere in die
    -- Datenbank ein, ohne dass jemand sie angefasst hat.
    if type(gUnten) == "table" and gUnten._skripte then
        local t = S.kern.speicher.Teil("fenster")
        local breiteGemerkt = type(t) == "table" and t["breite"]
        laeuft("7c3 OnDragStart unten", gUnten._skripte.OnDragStart,
            gUnten)
        fR:SetHeight(F.HOEHE + 40)
        laeuft("7c3 OnDragStop unten", gUnten._skripte.OnDragStop,
            gUnten)
        pruefe("7c3 der Hoehengriff hat die Breite angefasst",
            type(t) == "table" and t["breite"], breiteGemerkt)
        fR:SetHeight(F.HOEHE)
        F.HoeheGesetzt()
    end
end

-- 7c' (0.91.5) DAS LOGO OBEN LINKS: eine Fläche des Griffs, mit Sanas
-- eigener Datei, über die Ecke hinaus und oberhalb des Seitentitels.
do
    local lg = fR and fR.sanaLogo
    wahr("7c kein Logo am Fenster", type(lg) == "table")
    if type(lg) == "table" then
        local Fm = S.oberflaeche.fenster
        pruefe("7c das Logo trägt nicht die Logodatei", lg:GetTexture(), Fm.LOGO)
        pruefe("7c das Logo ist nicht am Griff", lg:GetParent(), fR.sanaGriff)
        pruefe("7c das Logo nimmt die Maus", lg.EnableMouse and lg:IsMouseEnabled() or false, false)
        local pt = lg._punkte and lg._punkte[1]
        pruefe("7c das Logo hängt nicht an der linken oberen Ecke",
            pt and (pt[1] .. ">" .. tostring(pt[3])), "TOPLEFT>TOPLEFT")
        wahr("7c das Logo steht nicht über die Ecke hinaus",
            pt and pt[4] < 0 and pt[5] > 0)
        -- Unterkante über dem Seitentitel (TITELBAND 18 + 22 = 40).
        wahr("7c das Logo reicht in den Seitentitel",
            pt and (lg:GetHeight() - pt[5]) < 40)
        local f = io.open((os.getenv("SANA") or "..") .. "/Media/Logo/Sana.tga", "rb")
        wahr("7c Media/Logo/Sana.tga fehlt", f ~= nil)
        if f then f:close() end
    end
end

local nineSlice = fR and fR.NineSlice
wahr("7c kein NineSlice aus der Vorlage", type(nineSlice) == "table")
if type(nineSlice) == "table" then
    pruefe("7c Fenstertitel nicht im NineSlice.Text der Vorlage",
        fR.sanaTitel, nineSlice.Text)
    wahr("7c Fenstertitel leer", type(nineSlice.Text._text) == "string"
        and nineSlice.Text._text:find("Sana", 1, true) ~= nil)
end

-- Der Schliessknopf der Vorlage, mit EIGENEM Rückruf: was
-- HideUIPanel mit einem Rahmen macht, der nicht in UIPanelWindows
-- steht, ist nicht belegt.
local zuK = fR and fR.ClosePanelButton
wahr("7c kein ClosePanelButton aus der Vorlage", type(zuK) == "table")
pruefe("7c Schliessknopf ist nicht der der Vorlage", fR and fR.sanaZu, zuK)
if type(zuK) == "table" and zuK._skripte and zuK._skripte.OnClick then
    laeuft("7c Fenster zeigen", F.Zeigen)
    zuK._skripte.OnClick(zuK)
    pruefe("7c Schliessknopf schließt das Fenster nicht", fR._gezeigt, false)
    laeuft("7c Fenster wieder zeigen", F.Zeigen)
else
    melde("7c Schliessknopf ohne OnClick")
end

-- Kopfzeile über dem Inhalt
local kopfS = fR and fR.sanaKopfSeite
wahr("7c keine Kopfzeile über dem Inhalt", type(kopfS) == "table")
if type(kopfS) == "table" then
    -- MINDESTENS 70, NICHT GENAU 70 -- seit 0.24.0 misst die Kopfzeile
    -- ihre Beschreibung (Oberflaeche/Fenster.KopfNachmessen). Bis
    -- 0.23.0 trug sie 70 fest, und die vierzeilige Beschreibung der
    -- Designer-Seite lief darüber hinaus quer durch den Inhalt.
    --
    -- Gemessen wird der ZUSAMMENHANG und nicht die Zahl: die Kopfzeile
    -- ist so hoch wie nötig, und was sie mehr nimmt, fehlt dem Inhalt.
    -- Eine Behauptung auf eine feste Zahl wäre genau der Fehler, den
    -- diese Runde behebt.
    -- DER INHALT HAENGT AN DER KOPFZEILE und nicht an einem festen
    -- Versatz vom Fensterrand. Das ist der ganze Grund, warum eine
    -- lange Beschreibung nicht mehr über den Inhalt läuft -- und es
    -- ist am Anker zu messen, nicht an der Höhe: eine Kopfzeile, die
    -- wächst, während der Inhalt stehen bleibt, ueberdeckt ihn.
    do
        local inh = fR and fR.sanaInhaltsFach
        wahr("7c kein Inhaltsfach", type(inh) == "table")
        if type(inh) == "table" then
            local gefunden = false
            for _, pt in ipairs(inh._punkte or {}) do
                if pt[1] == "TOPLEFT" and pt[2] == kopfS then
                    gefunden = true
                end
            end
            wahr("7c das Inhaltsfach haengt nicht an der Kopfzeile --"
                .. " eine lange Beschreibung läuft dann darüber",
                gefunden)
        end
    end

    -- MIT DER RUNDUNG GEMESSEN (0.57.0). P.Hoehe rundet auf ganze
    -- Bildpunkte, und 70 Einheiten sind auf diesem Schirm 69,87. Bis
    -- 0.56.0 fiel das nie auf, weil der Zweig "genau KOPF_SEITE" nie
    -- lief -- KEINE Beschreibung war kurz genug. Mit dem breiteren
    -- Fenster bricht dieselbe Beschreibung eine Zeile frueher um, und
    -- der tote Zweig ist auf einmal der Normalfall.
    wahr("7c Kopfzeile unter dem Mindestmass (" .. tostring(kopfS._hoehe)
        .. ")", type(kopfS._hoehe) == "number" and kopfS._hoehe >= 69)
    nahe("7c nutzbare Höhe und Kopfzeile passen nicht zusammen",
        F.NutzHoehe() + (kopfS._hoehe - 70), 440)
    -- UND DIE GEGENRICHTUNG: eine kurze Beschreibung darf die
    -- Kopfzeile nicht schrumpfen lassen, sonst verschoebe sich jede
    -- Seitenhoehe.
    --
    -- DIE BESCHREIBUNG WIRD HIER GESETZT und keine kurze gesucht:
    -- KEINE der neun Seiten hat eine unter 60 Zeichen, der Zweig lief
    -- also nie -- die Gegenprobe D03 ("eine kurze Beschreibung
    -- schrumpft die Kopfzeile") schlug deshalb nicht an. Ein Loch in
    -- der Prüfung, nicht in der Mutation.
    do
        local jetzt = F.Jetzt()
        local seite = F.seiten[jetzt]
        wahr("7c keine offene Seite", type(seite) == "table")
        if type(seite) == "table" then
            local merk = seite.beschreibung

            seite.beschreibung = "Kurz."
            F.Waehlen(jetzt)
            nahe("7c kurze Beschreibung schrumpft die Kopfzeile unter"
                .. " das Mindestmass", kopfS._hoehe, 70)
            nahe("7c bei kurzer Beschreibung sind es nicht 440",
                F.NutzHoehe(), 440)

            -- UND DIE GEGENRICHTUNG, sonst wäre die Behauptung auch
            -- wahr, wenn die Kopfzeile NIE wächst: ein langer Text
            -- muss sie über das Mindestmass heben und der nutzbaren
            -- Höhe genau so viel nehmen.
            seite.beschreibung = string.rep("Ein ziemlich langer Satz, "
                .. "der über mehrere Zeilen umbricht. ", 4)
            F.Waehlen(jetzt)
            wahr("7c eine lange Beschreibung lässt die Kopfzeile kalt ("
                .. tostring(kopfS._hoehe) .. ")", kopfS._hoehe > 70)
            nahe("7c was die Kopfzeile nimmt, fehlt dem Inhalt nicht",
                F.NutzHoehe() + (kopfS._hoehe - 70), 440)

            seite.beschreibung = merk
            F.Waehlen(jetzt)
        end
    end
    pruefe("7c Seitentitel nicht GameFontHighlightHuge",
        kopfS.sanaTitel and kopfS.sanaTitel._schrift, "GameFontHighlightHuge")
    local pt = kopfS.sanaTitel and kopfS.sanaTitel._punkte[1]
    pruefe("7c Seitentitel nicht bei Blizzards x=7", pt and pt[4], 7)
    pruefe("7c Seitentitel nicht bei Blizzards y=-22", pt and pt[5], -22)
    pruefe("7c Strich ohne Blizzards Atlas",
        kopfS.sanaStrich and kopfS.sanaStrich._atlas, "Options_HorizontalDivider")
    -- OHNE UseAtlasSize: der Strich soll sich in die Breite strecken.
    -- Mit UseAtlasSize behielte er seine 575 und endete mitten im Fach.
    pruefe("7c Strich mit UseAtlasSize -- dann streckt er sich nicht",
        kopfS.sanaStrich and kopfS.sanaStrich._atlasEigen, false)
    nahe("7c Strichdicke nicht aus GetAtlasInfo",
        kopfS.sanaStrich and kopfS.sanaStrich._hoehe,
        Stube.ATLANTEN["Options_HorizontalDivider"].height)

    -- DAS TITELBAND. SettingsFrameTemplate hängt sein Bg bei TOPLEFT
    -- 7,-18 auf (Blizzard_SettingsPanelTemplates.xml:8); darüber liegt
    -- der Zierrand mit dem Fenstertitel. Was dort hineinragt, liegt im
    -- Spiel UNTER dem Zierwerk und ist nicht zu lesen -- und genau das
    -- sieht man im Trockenlauf nicht, weil die Attrappe keine Pixel
    -- malt.
    --
    -- Gemessen wird der VERSATZ des Ankers, nicht die absolute Lage:
    -- das Fenster hängt an UIParent, und dessen Maße sind Sache der
    -- Attrappe. Der Versatz ist die Zahl, die im Spiel zählt.
    --
    -- Aufgefallen als Lücke, weil eine Gegenprobe (TITELBAND = 0)
    -- grün durchlief.
    -- DIE ANKERKETTE WIRD AUFGELOEST, seit 0.37.0. Die Seitenleiste
    -- hängt nicht mehr am Fenster, sondern am unteren Rand der
    -- Kopfzeile (damit sie mitrueckt, wenn die wächst) -- ihr roher
    -- Versatz ist dann 0, und die Messung gegen das Titelband hätte
    -- ohne diese Auflösung Alarm geschlagen, obwohl die Leiste um
    -- die ganze Kopfhoehe tiefer liegt als vorher.
    --
    -- Gerechnet wird gegen das FENSTER: Versatz des Ankers plus das,
    -- was der Bezugsrahmen selbst schon tiefer liegt, minus seine
    -- Höhe, wenn der Anker an dessen UNTERKANTE hängt.
    local function OberVersatz(rahmen, was, tiefe)
        tiefe = (tiefe or 0) + 1
        if tiefe > 4 then
            melde("7c " .. was .. ": die Ankerkette ist zu tief")
            return nil
        end
        for _, pt in ipairs(rahmen._punkte or {}) do
            -- Die Attrappe legt einen Punkt als
            -- {punkt, bezug, bezugPunkt, x, y} ab.
            if pt[1] == "TOPLEFT" or pt[1] == "TOPRIGHT" or pt[1] == "TOP" then
                local bezug, bezugPunkt, y = pt[2], pt[3], pt[5] or 0
                if type(bezug) ~= "table" or bezug == fR then return y end
                local oben = OberVersatz(bezug, was, tiefe)
                if oben == nil then return nil end
                -- Hängt der Anker an der UNTERKANTE des Bezugs, liegt
                -- er um dessen Höhe tiefer.
                if type(bezugPunkt) == "string"
                    and bezugPunkt:find("BOTTOM", 1, true) then
                    local ok, h = pcall(bezug.GetHeight, bezug)
                    if ok and type(h) == "number" then oben = oben - h end
                end
                return oben + y
            end
        end
        melde("7c " .. was .. " hängt an keinem oberen Punkt")
        return nil
    end

    local vK = OberVersatz(kopfS, "Kopfzeile")
    if vK and vK > -18 then
        melde("7c Kopfzeile ragt ins Titelband: Versatz " .. tostring(vK)
            .. ", noetig sind hoechstens -18 -- im Spiel laege sie unter"
            .. " dem Zierrand")
    end
    local leiste = fR.sanaLeiste
    if type(leiste) == "table" then
        local vL = OberVersatz(leiste, "Seitenleiste")
        if vL and vL > -18 then
            melde("7c Seitenleiste ragt ins Titelband: Versatz "
                .. tostring(vL) .. ", nötig sind höchstens -18")
        end

        -- UND SIE FAENGT AUF HÖHE DES INHALTS AN (0.37.0). Vorher
        -- stand der erste Eintrag neben der Seitenueberschrift und
        -- der zweite neben ihrer Beschreibung -- "die linke
        -- Navigation ist zu hoch".
        --
        -- Gemessen gegen das INHALTSFACH und nicht gegen eine Zahl:
        -- die Kopfzeile wächst für eine lange Beschreibung, und
        -- beide müssen mitwachsen.
        local fach = fR.sanaInhaltsFach
        if type(fach) == "table" then
            local vI = OberVersatz(fach, "Inhaltsfach")
            if vL and vI and math.abs(vL - vI) > 1 then
                melde("7c DIE SEITENLEISTE FAENGT NICHT AUF HÖHE DES"
                    .. " INHALTS AN: Leiste " .. tostring(vL)
                    .. ", Inhalt " .. tostring(vI))
            end
        end

        -- UND SIE TRAEGT ALLE SEITEN. Tiefer heißt kürzer; eine
        -- Leiste, aus der die letzte Zeile unten herausfaellt, wäre
        -- schlimmer als eine, die zu hoch anfängt.
        -- GERECHNET AUS DEN VERSAETZEN und nicht aus GetHeight: die
        -- Leiste hängt an ZWEI gegenueberliegenden Punkten (oben an
        -- der Kopfzeile, unten am Fenster), und eine Höhe aus zwei
        -- Ankern rechnet die Attrappe nicht aus. Die Versätze sind
        -- ohnehin die Zahlen, die im Spiel zählen.
        -- ERST DAS INSTRUMENT BELEGEN: die Rechnung unten nimmt an,
        -- dass die Leiste bis zum Fensterboden reicht. Taete sie das
        -- nicht -- weil jemand ihr eine feste Höhe gibt --, wäre
        -- der gerechnete Platz frei erfunden und die Probe stumm.
        local untenAmFenster = false
        for _, pt in ipairs(leiste._punkte or {}) do
            if type(pt[1]) == "string" and pt[1]:find("BOTTOM", 1, true)
                and pt[2] == fR then
                untenAmFenster = true
            end
        end
        wahr("7c DIE SEITENLEISTE HAENGT UNTEN NICHT AM FENSTER --"
            .. " die Platzrechnung darunter prüft dann nichts",
            untenAmFenster)

        local mass = fR.sanaZeilenMass
        if untenAmFenster and type(mass) == "table"
            and type(vL) == "number" then
            -- vL ist negativ (so weit unter der Fensteroberkante).
            local platz = F.HOEHE + vL - F.RAND
            local gebraucht = #F.Seiten() * (mass[2] + mass[3]) - mass[3]
            if gebraucht > platz then
                melde("7c DIE SEITENLEISTE IST ZU KURZ: " .. #F.Seiten()
                    .. " Zeilen brauchen " .. gebraucht
                    .. ", es ist Platz für " .. platz)
            end
        end
    end
end

-------------------------------------------------
-- DAS FENSTER MUSS SICH VERSCHIEBEN LASSEN
--
-- In 0.9.0 liess es sich das nicht mehr, und keine Prüfung hat es
-- gesehen: der Griff lag auf der Ebene des FENSTERS und damit unter
-- allem, was SettingsFrameTemplate selbst anlegt. Davon deckt eines
-- die ganze Fläche ab -- NineSlicePanelTemplate mit frameLevel="500"
-- und setAllPoints="true".
--
-- Dass der Griff ein OnDragStart hat, reichte als Behauptung nicht:
-- das hatte er die ganze Zeit. Gemessen werden muss, dass er über
-- dem liegt, was über ihm liegen könnte.
-------------------------------------------------
local griff = fR and fR.sanaGriff
wahr("7c kein Ziehgriff", type(griff) == "table")
if type(griff) == "table" then
    pruefe("7c Griff nimmt keine Maus an", griff._maus, true)
    pruefe("7c Fenster nicht beweglich", fR._beweglich, true)
    wahr("7c Griff ohne OnDragStart", griff._skripte.OnDragStart ~= nil)
    wahr("7c Griff ohne OnDragStop", griff._skripte.OnDragStop ~= nil)

    -- Ziehen wirklich auslösen: StartMoving muss am FENSTER ankommen.
    local vorher = 0
    for _, r in ipairs(fR._rufe or {}) do
        if r.name == "StartMoving" then vorher = vorher + 1 end
    end
    laeuft("7c OnDragStart wirft", griff._skripte.OnDragStart, griff)
    local nachher = 0
    for _, r in ipairs(fR._rufe or {}) do
        if r.name == "StartMoving" then nachher = nachher + 1 end
    end
    wahr("7c Ziehen löst kein StartMoving aus", nachher > vorher)
    laeuft("7c OnDragStop wirft", griff._skripte.OnDragStop, griff)

    -- UND DIE EBENE. Jedes Kind, das die Vorlage mitbringt, muss unter
    -- dem Griff liegen -- sonst fängt es den Klick ab, und zwar
    -- lautlos.
    -- NUR die flaechendeckenden Kinder. Der ClosePanelButton gehört
    -- ausdrücklich NICHT dazu: er sitzt mitten im Griff und MUSS
    -- darüber liegen -- das wird gleich darunter eigens geprüft.
    local gE = griff._ebene or 0
    for _, name in ipairs({"Bg", "NineSlice"}) do
        local teil = fR[name]
        if type(teil) == "table" and teil._ebene ~= nil then
            if teil._ebene >= gE then
                melde("7c Vorlagenkind " .. name .. " liegt auf Ebene "
                    .. tostring(teil._ebene) .. ", der Ziehgriff nur auf "
                    .. tostring(gE) .. " -- das Fenster laesst sich nicht"
                    .. " verschieben")
            end
        end
    end
    -- Der Schliessknopf sitzt MITTEN im Griff (volle Breite, KOPF
    -- hoch). Liegt er darunter, ist er nicht mehr zu klicken -- der
    -- Fehler, den die Reparatur des Ziehens beinahe erzeugt hätte.
    local zuE = fR.sanaZu and fR.sanaZu._ebene
    if type(zuE) == "number" then
        if zuE <= gE then
            melde("7c Schliessknopf (Ebene " .. tostring(zuE) .. ") liegt"
                .. " unter dem Griff (" .. tostring(gE) .. ") -- er sitzt"
                .. " mitten darin und wäre nicht zu klicken")
        end
    else
        melde("7c Schliessknopf ohne eigene Ebene -- er behaelt die der"
            .. " Vorlage und liegt damit unter dem Griff")
    end

    -- Und die Leiste muss über dem Griff bleiben, sonst zieht ein
    -- Klick auf die obersten Zeilen das Fenster statt zu wählen.
    local lE = fR.sanaLeiste and fR.sanaLeiste._ebene
    if type(lE) == "number" and lE <= gE then
        melde("7c Seitenleiste (Ebene " .. tostring(lE) .. ") liegt nicht"
            .. " über dem Griff (" .. tostring(gE) .. ")")
    end
end

-- Seitenleiste
local leisteR = fR and fR.sanaLeiste
wahr("7c keine Seitenleiste", type(leisteR) == "table")
local zeilen = type(leisteR) == "table" and leisteR.sanaZeilen or {}
if type(leisteR) == "table" then
    nahe("7c Leiste nicht 175 breit", leisteR._breite, 175)
end
-- Der Griff liegt auf der EIGENEN Ebene des Fensters, die Leiste
-- darüber. Die obersten Zeilen der Leiste liegen im Bereich des
-- Griffs; laege die Leiste nicht höher, entschiede die Reihenfolge
-- des Anlegens, wer den Klick bekommt. WAS DIESE PRUEFUNG NICHT KANN:
-- die Attrappe stellt keine Mausprobe an -- geprüft werden die
-- Ebenen, nicht der Treffer.
local griff = fR and fR.sanaGriff
wahr("7c kein Griff", type(griff) == "table")
if type(griff) == "table" and type(leisteR) == "table" then
    wahr("7c Leiste liegt nicht über dem Griff",
        type(leisteR._ebene) == "number" and type(griff._ebene) == "number"
        and leisteR._ebene > griff._ebene)
end

-- "PROFILE" HAENGT UNTEN LINKS (0.81.0). Verlangt: "ich hätte gern den
-- Punkt Profile ganz unten links verankert". Die anderen zaehlen von
-- oben weiter, OHNE LUECKE an der Stelle, an der "profile" in der
-- Anmeldereihenfolge steht.
pruefe("7c F.UNTEN nennt nicht genau profile",
    F.UNTEN and F.UNTEN["profile"], true)
do
    local n = 0
    for _ in pairs(F.UNTEN or {}) do n = n + 1 end
    -- Zwei seit 0.117.1: "optionen" (Einstellungen) über "profile".
    pruefe("7c nicht genau drei Zeilen unten", n, 3)  -- 3 seit 0.120.0: "start"
    pruefe("7c F.UNTEN nennt optionen nicht", F.UNTEN and F.UNTEN["optionen"], true)
end
local obenNr = 0
for _, schluessel in ipairs(seiten) do
    local z = zeilen[schluessel]
    wahr("7c keine Leistenzeile für " .. schluessel, type(z) == "table")
    if type(z) == "table" then
        nahe("7c Zeile " .. schluessel .. " nicht 175 breit", z._breite, 175)
        nahe("7c Zeile " .. schluessel .. " nicht 20 hoch", z._hoehe, 20)
        local p = z._punkte[1]
        if schluessel == "profile" then
            pruefe("7c profile hängt nicht am unteren Rand der Leiste",
                p and p[1], "BOTTOMLEFT")
            pruefe("7c profile hängt nicht an der Leiste", p and p[2], leisteR)
            pruefe("7c profile hängt nicht UNTEN an der Leiste",
                p and p[3], "BOTTOMLEFT")
            nahe("7c profile sitzt nicht ganz unten", p and p[5], 0)
            nahe("7c profile sitzt nicht ganz links", p and p[4], 0)
        elseif schluessel == "start" then
            pruefe("7c start hängt nicht am unteren Rand der Leiste",
                p and p[1], "BOTTOMLEFT")
            -- Zwei Zeilen über "profile".
            nahe("7c start sitzt nicht zwei Zeilen über profile", p and p[5], 44)
        elseif schluessel == "optionen" then
            pruefe("7c optionen hängt nicht am unteren Rand der Leiste",
                p and p[1], "BOTTOMLEFT")
            pruefe("7c optionen hängt nicht an der Leiste", p and p[2], leisteR)
            -- Eine Zeile (20) und ihre Luft (2) über "profile".
            nahe("7c optionen sitzt nicht eine Zeile über profile", p and p[5], 22)
        else
            obenNr = obenNr + 1
            pruefe("7c Zeile " .. schluessel .. " hängt nicht oben",
                p and p[1], "TOPLEFT")
        end
        local nr = obenNr
        if schluessel ~= "profile" and schluessel ~= "optionen"
            and schluessel ~= "start" then
        nahe("7c Zeile " .. schluessel .. " sitzt nicht im Raster 20+2",
            p and p[5], -(nr - 1) * 22)
        end
        local pt = z.sanaText and z.sanaText._punkte[1]
        pruefe("7c Beschriftung " .. schluessel
            .. " nicht bei Blizzards Einzug 36", pt and pt[4], 36)
    end
end

pruefe("7c vererbung öffnet nicht", F.Oeffnen("vererbung"), true)
local aktiv, markiert = 0, nil
for schluessel, z in pairs(zeilen) do
    local m = z.sanaMarke
    if m and m._gezeigt and m._atlas == "Options_List_Active" then
        aktiv = aktiv + 1
        markiert = schluessel
    end
end
pruefe("7c nicht genau EINE Zeile markiert", aktiv, 1)
pruefe("7c die falsche Zeile markiert", markiert, "vererbung")
-- UseAtlasSize heißt: die Markierung nimmt die Größe DES ATLAS an.
-- Genau daran ist zu sehen, dass der zweite Parameter wirklich mitging.
local mA = zeilen["vererbung"] and zeilen["vererbung"].sanaMarke
pruefe("7c Markierung ohne UseAtlasSize", mA and mA._atlasEigen, true)
pruefe("7c Markierung nicht in Atlasbreite", mA and mA._breite,
    Stube.ATLANTEN["Options_List_Active"].width)
pruefe("7c gewählte Zeile nicht hervorgehoben",
    zeilen["vererbung"].sanaText._schrift, "GameFontHighlight")
pruefe("7c ungewaehlte Zeile hervorgehoben",
    zeilen["allgemein"].sanaText._schrift, "GameFontNormal")

-- Maus: Hover auf einer ungewaehlten Zeile, und die GEWAEHLTE darf
-- ihre stärkere Markierung darunter nicht verlieren.
local zg, za = zeilen["allgemein"], zeilen["vererbung"]
-- Erst nachsehen, OB die Zeile die drei Rückrufe hat. Ein roher
-- Aufruf auf nil bricht den ganzen Lauf ab, und dann sagt die Meldung
-- "attempt to call nil" statt "die Leiste reagiert nicht".
local function Skript(z, welches)
    local f2 = z and z._skripte and z._skripte[welches]
    if type(f2) ~= "function" then
        melde("7c Leistenzeile ohne " .. welches)
        return nil
    end
    return f2
end
local zgEnter, zgLeave = Skript(zg, "OnEnter"), Skript(zg, "OnLeave")
local zaEnter, zaLeave = Skript(za, "OnEnter"), Skript(za, "OnLeave")
local zgKlick = Skript(zg, "OnClick")
if zgEnter and zgLeave then
    zgEnter(zg)
    pruefe("7c Maus auf ungewaehlter Zeile ohne Hover-Atlas",
        zg.sanaMarke._atlas, "Options_List_Hover")
    wahr("7c Hovermarke nicht gezeigt", zg.sanaMarke._gezeigt)
    zgLeave(zg)
    wahr("7c Hovermarke bleibt stehen", not zg.sanaMarke._gezeigt)
end
if zaEnter and zaLeave then
    zaEnter(za)
    pruefe("7c offene Zeile verliert unter der Maus ihre Markierung",
        za.sanaMarke._atlas, "Options_List_Active")
    zaLeave(za)
    pruefe("7c offene Zeile verliert nach der Maus ihre Markierung",
        za.sanaMarke._atlas, "Options_List_Active")
end

-- Der Titel der Kopfzeile folgt der Wahl.
pruefe("7c Kopfzeile zeigt nicht den Titel der offenen Seite",
    kopfS and kopfS.sanaTitel._text, F.seiten["vererbung"].titel)
if zgKlick then
    zgKlick(zg)
    pruefe("7c Klick auf die Leistenzeile wechselt die Seite nicht",
        F.Jetzt(), "allgemein")
    pruefe("7c Kopfzeile folgt dem Wechsel nicht",
        kopfS and kopfS.sanaTitel._text, F.seiten["allgemein"].titel)
end

-- Bedienelemente: SEIT 0.35.0 DIE EIGENEN, in jeder Welt dieselben.
-- Bis dahin stand hier SettingsCheckboxTemplate und eine
-- Skalierungsrechnung (die Vorlage war 30 x 29 und trug useAtlasSize,
-- musste also als Ganzes kleingezogen werden). Beides ist weg: das
-- Kästchen ist so groß, wie es sein soll.
local hakenB = Sammeln(F.Teil("gruppe").inhalt, "haken", {})
wahr("7c kein Haken auf gruppe", #hakenB >= 1)
if hakenB[1] then
    pruefe("7c DER HAKEN NIMMT WIEDER EINE BLIZZARD-VORLAGE",
        hakenB[1].haken._vorlage, nil)
    pruefe("7c der Haken wird wieder skaliert",
        hakenB[1].haken._skala, nil)
    nahe("7c Hakenzeile nicht mehr 24 hoch", hakenB[1]._hoehe, 24)
    wahr("7c Haken ohne Beschriftung",
        hakenB[1].haken.sanaText ~= nil
        and type(hakenB[1].haken.sanaText._text) == "string"
        and hakenB[1].haken.sanaText._text ~= "")
end
local listenB = Sammeln(F.seiten["vererbung"].inhalt, "liste", {})
wahr("7c keine Auswahlliste auf vererbung", #listenB >= 1)
if listenB[1] then
    -- SEIT 0.35.0 BAUT SANA DEN KNOPF SELBST. Das Menü dahinter ist
    -- weiter Blizzards -- nur eroeffnet es MenuUtil und nicht ein
    -- DropdownButton aus einer Vorlage.
    pruefe("7c DIE AUSWAHLLISTE NIMMT WIEDER EINE BLIZZARD-VORLAGE",
        listenB[1].liste._vorlage, nil)
    wahr("7c die Auswahlliste hat keinen Menü-Erzeuger",
        type(listenB[1].liste.sanaMenue) == "function")
end

-- Und keine Fläche darf einen Atlas verlangt haben, den es nicht
-- gibt: SetAtlas wirft dafür nicht, die Fläche bliebe schlicht leer.
pruefe("7c unbekannte Atlanten verlangt: "
    .. table.concat(Stube.atlasFehlt or {}, ", "),
    #(Stube.atlasFehlt or {}), 0)

-------------------------------------------------
-- 7d. Die Balkentexturen: was die AUSWAHL anbietet
--
-- Gemessen wird am Aufklappmenü des Bausteins, nicht an
-- F.Texturen(): eine Prüfung, die die Oberfläche umgeht, prüft die
-- Oberfläche nicht. Dass die Liste richtig ist, nützt nichts, wenn
-- der Baustein eine andere nimmt -- genau das war sie vorher, eine
-- feste Tabelle neben der Funktion.
--
-- SEIT 0.54.0 STEHT DER BAUSTEIN IM DESIGNER und nicht mehr auf der
-- Seite "Aussehen": die Balkentextur ist das Feld "wert" des
-- Indikatoreintrags, und sie teilt die Reihe mit dem Texturpfad des
-- Symbols (Oberflaeche/Designer.lua, Reihe "textur"). Die
-- VORSCHLAGSLISTE ist dieselbe geblieben -- F.Textur fällt ohne
-- eigene Liste auf F.Texturen zurück --, und genau darum gilt jede
-- Zeile dieses Abschnitts weiter.
--
-- Dass der Baustein auf der Seite "Aussehen" WEG ist, hält
-- Abschnitt 7b fest: dort wird die ganze Lasche vermessen.
-------------------------------------------------
-- DER BAUSTEIN DER BALKENTEXTUR steht seit 0.54.0 im Designer, in der
-- Reihe "textur" -- derselben, die der Texturpfad des Symbols
-- benutzt (Regel 11: ein Feld "wert", eine Reihe, eine
-- Vorschlagsliste).
--
-- Geholt wird er über D.ReiheMit und nicht über die Bausteinliste der
-- Seite: der Designer baut seine rechte Spalte selbst und gibt die
-- Reihen NAMENTLICH heraus. Genau dafür gibt es D.ReiheMit -- bis
-- 0.19.0 wurde dort nach Nummer gesucht, und eine eingefügte Reihe
-- hat jede Prüfung dahinter auf etwas anderes gerichtet.
local function Texturbaustein(SX)
    local D_ = SX and SX.oberflaeche and SX.oberflaeche.designer
    if not (D_ and type(D_.ReiheMit) == "function") then return nil end
    local reihe = D_.ReiheMit("textur")
    return reihe and reihe.links or nil
end

-- Derselbe Baustein, aber auf einer SEITE gesucht -- für die
-- Gegenrichtung: "er steht nicht mehr auf der Lasche Aussehen".
local function TexturbausteinAufSeite(seite)
    if not (seite and seite.inhalt) then return nil end
    local treffer = Sammeln(seite.inhalt, "vorschau", {})
    return treffer[1]
end

local function AngebotTexte(baustein)
    local texte, liste = {}, {}
    local w = baustein and baustein.wahl
    if not (w and type(w.Angebot) == "function" and (w._erzeuger or w.sanaMenue)) then
        return texte, liste
    end
    for _, e in ipairs(w:Angebot()) do
        texte[e.text] = e.wert
        liste[#liste + 1] = e.text
    end
    return texte, liste
end

pruefe("7d designer öffnet nicht", F.Oeffnen("designer"), true)
local texBaustein = Texturbaustein(S)
wahr("7d kein Texturbaustein im Designer", texBaustein ~= nil)
-- UND AUF "aussehen" IST ER WEG. Ohne diese Zeile wäre nicht
-- gemessen, dass die sechs Bausteine des Lebensbalkens die Lasche
-- WIRKLICH verlassen haben -- ein zurückgebliebener Texturregler
-- würde eine Tabelle beschreiben, die niemand mehr liest.
--
-- SEIT 0.78.0 GIBT ES DIE SEITE NICHT MEHR -- staerker kann "er ist
-- dort weg" nicht werden.
pruefe("7d die Seite aussehen ist wieder da", F.seiten["aussehen"], nil)

local texTexte, texListe = AngebotTexte(texBaustein)
wahr("7d Auswahl bietet nichts an", #texListe > 0)
-- Mehr als vorher: der Auftrag war eine GROESSERE Auswahl. Die alte
-- Liste hatte sechs Einträge, drei davon Masken.
wahr("7d Auswahl nicht gewachsen (" .. #texListe .. " Einträge)",
    #texListe >= 10)
pruefe("7d Glatt ist nicht der erste Eintrag", texListe[1], "Glatt")
pruefe("7d Glatt zeigt auf den falschen Pfad", texTexte["Glatt"],
    S.kern.aussehen.BALKEN_VORGABE)
-- In der Stube trägt dieser Client ALLE Kandidaten.
pruefe("7d Auswahl ist nicht die geprüfte Liste",
    #texListe, #F.Texturen())
pruefe("7d Kandidat aussortiert, obwohl der Client ihn trägt",
    #texListe, #F.KANDIDATEN)
-- Die Masken von früher dürfen NICHT mehr angeboten werden: sie sind
-- keine Füllung.
for _, text in ipairs({"Rund 2", "Rund 4", "Rund 8"}) do
    pruefe("7d Maske " .. text .. " wird noch als Füllung angeboten",
        texTexte[text], nil)
end
laeuft("7d Texturbericht", F.TexturBericht)

local nachher = #seiten
laeuft("7 Seite nachtragen", F.Seite, "probe", "Probe", "Eine Probe", function() end)
pruefe("7 Seite nicht dazugekommen", #F.Seiten(), nachher + 1)
pruefe("7 gleicher Schlüssel gibt dieselbe Seite",
    F.Seite("probe", "Probe", "Eine Probe", function() end), F.seiten["probe"])
-- Jeder Baustein muss sich auffrischen lassen -- das war die Lücke,
-- wegen der der Designer in 0.5.0 über GetChildren() in die Struktur
-- von Fenster.lua greifen musste.
local gruppe = F.Teil("gruppe")
if gruppe and gruppe.inhalt then
    local n = F.Alles(gruppe.inhalt)
    wahr("7 F.Alles frischt nichts auf", type(n) == "number" and n > 0)
end
laeuft("7 Fenster schließen", F.Umschalten, false)

laeuft("7 Einstellungen anmelden", S.oberflaeche.einstellungen.Anmelden)
laeuft("7 Panel öffnen", S.oberflaeche.einstellungen.PanelOeffnen)

-------------------------------------------------
-- 8. Alle Unterbefehle müssen laufen
--
-- "läuft durch" ist das WENIGSTE, was ein Befehl können muss, und für
-- die, die eine Seite öffnen, ist es zu wenig: F.Oeffnen mit einem
-- Schlüssel, den es nicht gibt, tut STILL NICHTS. "ressourcen seite"
-- stand darum von 0.34.0 bis 0.52.1 hier in der Liste und zeigte auf
-- eine Seite, die es nicht mehr gab -- gesehen hat es niemand. Die
-- beiden, die in den Designer führen, werden darum unter der Liste
-- auf ihr ZIEL gemessen.
-------------------------------------------------
local befehle = {"", "hilfe", "kann", "frei", "frei", "zurueck", "blizz",
                 "rund", "leben", "ressourcen", "auren", "charaktere",
                 "charaktere neu", "charaktere zurück", "vorlagen",
                 "vorlagen richten", "indikatoren", "aggro", "seiten",
                 "designer", "designer bericht", "schriften", "modulseiten",
                 "seite", "seite vererbung", "seite gibtesnicht",
                 "ressourcen seite", "auren seite", "aggro seite",
                 "minimap", "minimap an", "minimap aus", "texturen",
                 "ressourcen fokus", "auren spieler", "aggro gruppe",
                 "leben zielziel", "rund begleiter", "ressourcen gibtesnicht",
                 "klick", "klick seite", "klick fokus", "klick gibtesnicht",
                 "gruppenziel", "gruppenziel neu",
                 "deckkraft", "deckkraft 0.4", "deckkraft 0",
                 "deckkraft 0.25", "deckkraft unsinn",
                 "reichweite", "reichweite an", "reichweite aus",
                 "reichweite seite", "reichweite gibtesnicht",
                 "ressourcen gruppenziel", "klick gruppenziel",
                 "rollen", "rollen seite",
                 "unsinn"}
for _, b in ipairs(befehle) do
    laeuft("8 /sana " .. b, u.SlashCmdList["SANA"], b)
end

-- UND "/sana auren seite" OEFFNET DEN DESIGNER. Bis 0.19.0 oeffnete es
-- die Seite "auren"; die gibt es nicht mehr, und F.Oeffnen mit einem
-- Schlüssel, den es nicht gibt, taete STILL NICHTS -- läuft() sähe
-- davon nichts.
--
-- UND SEIT 0.53.0 GILT DASSELBE FUER "/sana ressourcen seite". Bis
-- 0.52.1 stand dort F.Oeffnen("ressourcen") -- und das war schon tot:
-- eine Seite dieses Namens gab es seit 0.34.0 nicht mehr, F.Oeffnen
-- gab still false zurück, der Befehl lief in Abschnitt 8 nur "durch",
-- und der Lauf blieb grün. GENAU DAS soll nicht wieder passieren:
-- gemessen wird darum, WOHIN der Befehl führt, und nicht nur, dass er
-- nicht wirft.
-- UND "/sana rollen" FUEHRT AUF DIE SEITE "GRUPPE" (0.54.1).
--
-- Der Befehl öffnet sie absichtlich selbst, bevor er berichtet: ohne
-- gebaute Seite gibt es keinen Streifen, und der Nutzer will die
-- Antwort und nicht den Hinweis, dass er zuerst woanders hinklicken
-- soll. Geprüft wird WOHIN, nicht nur DASS -- dieselbe Lehre wie bei
-- "auren seite" darunter.
do
    laeuft("8 eine andere Seite öffnen", F.Oeffnen, "designer")
    pruefe("8 die andere Seite ist nicht offen", F.Jetzt(), "designer")
    laeuft("8 /sana rollen", u.SlashCmdList["SANA"], "rollen")
    -- Seit 0.119.0 die Lasche "gruppe" der Seite "Allgemein".
    pruefe("8 /sana rollen öffnet nicht die Lasche gruppe",
        F.IstOffen("gruppe"), true)
end

-- UND SEIT 0.80.0 AUCH "/sana aggro seite".
for _, fall in ipairs({{"auren"}, {"ressourcen"}, {"aggro"}}) do
    local befehl = fall[1]
    -- Erst woanders hin: stuende der Designer schon offen, wäre die
    -- Zeile darunter auch grün, wenn der Befehl nichts täte.
    laeuft("8 eine andere Seite öffnen", F.Oeffnen, "gruppe")
    pruefe("8 die andere Seite ist nicht offen", F.IstOffen("gruppe"), true)
    laeuft("8 /sana " .. befehl .. " seite", u.SlashCmdList["SANA"],
        befehl .. " seite")
    pruefe("8 /sana " .. befehl .. " seite öffnet nicht den Designer",
        F.Jetzt(), "designer")
end

-- läuft() sagt nur, dass nichts geworfen hat. Ein Unterbefehl, den es
-- GAR NICHT GIBT, fällt still auf Hilfe() -- also hier nachsehen, was
-- wirklich ausgegeben wird. Die Attrappe schluckt print über
-- welt.print; u.print wird darum für diese eine Frage abgefangen
-- (und danach zurückgesetzt -- ein verschluckter print hat in diesem
-- Projekt schon einmal eine eigene Diagnose spurlos verschwinden
-- lassen).
do
    local gesagt = {}
    local vorher = u.print
    u.print = function(...)
        local teile = {}
        for i = 1, select("#", ...) do teile[i] = tostring(select(i, ...)) end
        gesagt[#gesagt + 1] = table.concat(teile, " ")
    end
    laeuft("8 /sana klick berichtet", u.SlashCmdList["SANA"], "klick")
    u.print = vorher
    local t = table.concat(gesagt, "\n")
    wahr("8 /sana klick nennt den Bericht nicht",
        t:find("Klickzauber", 1, true) ~= nil)
    wahr("8 /sana klick nennt den Rahmen nicht",
        t:find("Rahmen:", 1, true) ~= nil)
    wahr("8 /sana klick faellt auf die Hilfe",
        t:find("Fenster auf und zu", 1, true) == nil)
end

-------------------------------------------------
-- 9. Zweiter Lauf: Client ohne alles
--
-- Keine Vorlagen, keine Aurenbehälter, kein Settings, kein Atlas.
-- Das Addon muss trotzdem hochkommen -- auf dem anderen Client fehlt
-- immer irgendetwas.
-------------------------------------------------
local welt2 = Welt({keineVorlagen = true, keineAuren = true,
                    ohneSettings = true, keinAtlas = true,
                    keineZahlkurve = true, gruppe = 3})
local ok2, S2, u2 = pcall(Stube.Laden, WURZEL, DATEIEN, welt2)
if not ok2 then
    melde("9 Laden auf dem kargen Client wirft: " .. tostring(S2))
else
    laeuft("9 PLAYER_LOGIN", Feuern, u2, welt2, "PLAYER_LOGIN")
    laeuft("9 PLAYER_ENTERING_WORLD", Feuern, u2, welt2, "PLAYER_ENTERING_WORLD")
    pruefe("9 Auren melden sich ab", S2.module.auren.Kann(), false)

    -- UND DER DESIGNER BIETET DIE DREI TROTZDEM AN. Das ist eine
    -- Entscheidung und keine Nachlaessigkeit: M.Kann() ist auch auf
    -- einem FAEHIGEN Client "nein", solange der Kampf läuft (ein
    -- AuraContainer im Kampf ist ein Lua-Fehler, auch der der Probe).
    -- Haenge der Katalog daran, verschwaenden mitten im Kampf drei
    -- Einträge. Was dieser Client wirklich kann, sagt /sana auren.
    do
        local D2 = S2.oberflaeche.designer
        wahr("9 der Designer fehlt", type(D2) == "table")
        laeuft("9 Designer-Seite öffnen",
            S2.oberflaeche.fenster.Oeffnen, "designer")
        local taugt = 0
        for _, e in ipairs(D2.KATALOG or {}) do
            if D2.KatalogTaugt(e) then taugt = taugt + 1 end
        end
        pruefe("9 ohne Aurenbehälter fällt ein Katalogeintrag weg",
            taugt, #D2.KATALOG)
        -- Und die drei Aureneintraege stehen namentlich darin.
        local namen = {}
        for _, e in ipairs(D2.KATALOG or {}) do namen[e.name] = true end
        for _, n in ipairs({"Buffs", "Debuffs",
                            "Bannbare Debuffs"}) do
            pruefe("9 der Katalog kennt \"" .. n .. "\" nicht",
                namen[n], true)
        end
        -- UND ES ENTSTEHT KEIN BEHAELTER: der Client kann keine. Der
        -- Eintrag lässt sich legen, er zeigt nur nichts -- und genau
        -- das steht im Bericht.
        local vorher2 = #(welt2.behaelter or {})
        local neu2 = D2.AusKatalog("Buffs")
        wahr("9 der Aureneintrag ist nicht entstanden", type(neu2) == "table")
        laeuft("9 Auren anwenden ohne Behälter", S2.module.auren.Anwenden)
        pruefe("9 doch ein Behälter auf einem Client ohne AuraContainer",
            #(welt2.behaelter or {}), vorher2)
        laeuft("9 Aurenbericht ohne Behälter", S2.module.auren.Bericht)
    end
    pruefe("9 KannRunden ohne Atlas", type(S2.kern.aussehen.KannRunden()), "boolean")
    pruefe("9 Farbverlauf trägt nicht", S2.module.leben.VerlaufProbe(), false)
    for _, b in ipairs(befehle) do
        laeuft("9 /sana " .. b, u2.SlashCmdList["SANA"], b)
    end

    -- DER ZWEITE WEG DER TEXTURAUSWAHL. Ohne Blizzard-Vorlage ist sie
    -- kein Aufklappmenü, sondern ein Knopf, der weiterschaltet -- und
    -- ein Weg, den nichts prüft, ist keiner. Das Reglermixin hat in
    -- einer frueheren Fassung genau so dagestanden.
    --
    -- Geschaltet wird über dieselbe Liste; also darf dieser Knopf auf
    -- keinem Atlas landen, den dieser karge Client nicht hat.
    local F2 = S2.oberflaeche.fenster
    if laeuft("9 Fenster öffnen für die Texturauswahl", F2.Umschalten, true)
        and F2.Oeffnen("designer") then
        -- Seit 0.54.0 im Designer: die Balkentextur ist das Feld "wert"
        -- des Indikatoreintrags.
        local b2 = Texturbaustein(S2)
        wahr("9 kein Texturbaustein auf dem kargen Client", b2 ~= nil)
        local w2 = b2 and b2.wahl
        if w2 then
            -- SEIT 0.35.0 BEKOMMT DER KARGE CLIENT DASSELBE MENUE:
            -- die Auswahl hängt nicht mehr an einer Vorlage. Das ist
            -- die Behauptung -- vorher stand hier das Gegenteil, und
            -- dass es sich umgedreht hat, IST der Fortschritt.
            wahr("9 der karge Client hat kein Aufklappmenue",
                type(w2.sanaMenue) == "function")
            local erlaubt = {}
            for _, e in ipairs(F2.Texturen()) do erlaubt[e.wert] = true end
            wahr("9 der karge Client bietet keine Textur an", next(erlaubt) ~= nil)
            -- Die Atlanten müssen weg sein -- keinAtlas gilt hier.
            pruefe("9 ein Atlas hat den kargen Client ueberlebt",
                erlaubt["RaidFrame-Hp-Fill"], nil)
            -- UND JEDE ANGEBOTENE TEXTUR MUSS ES AUF DIESEM CLIENT
            -- GEBEN. Gemessen wird jetzt am ANGEBOT des Menüs statt
            -- am Durchschalten eines Rueckfallknopfes -- dieselbe
            -- Frage, nur dass sie das Menü beantwortet.
            for _, e in ipairs(w2:Angebot()) do
                if e.wert ~= nil and not erlaubt[e.wert] then
                    melde("9 das Menü bietet eine Textur an, die dieser"
                        .. " Client nicht trägt: " .. tostring(e.wert))
                    break
                end
            end
        end
    end
end

-- Jede Seite einer FREMDEN Welt öffnen und messen. Der Hoehenlauf in
-- Abschnitt 7 gilt nur für die volle Welt; eine Vorlage, die fehlt,
-- ändert aber Höhen (ein Rückfallknopf ist nicht so hoch wie die
-- Vorlage). Ohne diese Runde wäre der karge Client nur daraufhin
-- geprüft, dass er nicht wirft.
local function SeitenDurchgehen(marke, Fx)
    if type(Fx) ~= "table" then
        melde(marke .. " keine Oberfläche")
        return
    end
    if not laeuft(marke .. " Fenster öffnen", Fx.Umschalten, true) then return end
    local liste = Fx.Seiten()
    pruefe(marke .. " zu wenige Seiten", #liste >= 8, true)
    for _, k in ipairs(liste) do
        if laeuft(marke .. " Seite " .. k, Fx.Oeffnen, k) then
            pruefe(marke .. " Seite " .. k .. " nicht offen", Fx.Jetzt(), k)
            local seite = Fx.seiten[k]
            wahr(marke .. " Seite " .. k .. " nicht gebaut", seite and seite.gebaut)
            if seite and seite.inhalt then
                local hoch = -(seite.inhalt._sanaY or 0)
                local platz = math.max(NUTZBAR,
                    math.floor(Fx.NutzHoehe() + 0.5))
                if hoch > platz then
                    melde(marke .. " Seite " .. k .. " ist zu hoch: " .. hoch
                        .. " von " .. NUTZBAR)
                end
            end
        end
    end
    -- Die Seitenleiste MUSS bedienbar bleiben. Ein Fenster, dessen
    -- Leiste nicht klickt, ist auf diesem Client unbenutzbar.
    local rahmen = Fx.rahmen
    local zeilenX = rahmen and rahmen.sanaLeiste and rahmen.sanaLeiste.sanaZeilen
    wahr(marke .. " keine Leistenzeilen", type(zeilenX) == "table")
    if type(zeilenX) == "table" then
        local z = zeilenX[liste[1]]
        if z and z._skripte and z._skripte.OnClick then
            z._skripte.OnClick(z)
            pruefe(marke .. " Klick in der Leiste wechselt die Seite nicht",
                Fx.Jetzt(), liste[1])
        else
            melde(marke .. " Leistenzeile ohne OnClick")
        end
    end
    laeuft(marke .. " Fenster schließen", Fx.Umschalten, false)
end

if ok2 then
    -- Der karge Client hat KEINE Blizzard-Vorlage. Alle acht Seiten
    -- müssen trotzdem bauen und die Leiste muss klicken.
    SeitenDurchgehen("9 karg", S2.oberflaeche.fenster)
    local F2 = S2.oberflaeche.fenster
    pruefe("9 Fenster hat auf dem kargen Client doch eine Vorlage",
        F2.rahmen and F2.rahmen._vorlage, nil)
    -- Ohne Vorlage KEIN NineSlice -- der Titel muss selbst gesetzt sein.
    pruefe("9 NineSlice auf dem kargen Client", F2.rahmen.NineSlice, nil)
    wahr("9 kein eigener Fenstertitel ohne Vorlage",
        type(F2.rahmen.sanaTitel) == "table"
        and type(F2.rahmen.sanaTitel._text) == "string"
        and F2.rahmen.sanaTitel._text:find("Sana", 1, true) ~= nil)
    pruefe("9 unbekannte Atlanten auf dem kargen Client: "
        .. table.concat(Stube.atlasFehlt or {}, ", "),
        #(Stube.atlasFehlt or {}), 0)
end

-------------------------------------------------
-- 9b. Ein Client MIT Vorlagen, aber OHNE Atlanten
--
-- Der Fall, den keineVorlagen nicht nachstellt: SetAtlas wirft für
-- einen unbekannten Namen NICHT, es lässt die Fläche leer. Ohne
-- Rückfall wäre hier nicht zu sehen, welche Seite offen ist -- das
-- Fenster liefe, wäre aber nicht zu bedienen.
-------------------------------------------------
local welt4 = Welt({keinAtlas = true, gruppe = 3})
local ok4, S4, u4 = pcall(Stube.Laden, WURZEL, DATEIEN, welt4)
if not ok4 then
    melde("9b Laden ohne Atlanten wirft: " .. tostring(S4))
else
    local F4 = S4.oberflaeche.fenster
    pruefe("9b AtlasDa behauptet einen Atlas, den es nicht gibt",
        F4.AtlasDa("Options_List_Active"), false)
    SeitenDurchgehen("9b ohne Atlas", F4)
    pruefe("9b vererbung öffnet nicht", F4.Oeffnen("vererbung"), true)
    local z4 = F4.rahmen.sanaLeiste.sanaZeilen
    local m4 = z4["vererbung"] and z4["vererbung"].sanaMarke
    wahr("9b Markierung ohne Atlas nicht gezeigt", m4 and m4._gezeigt)
    pruefe("9b Markierung ohne Atlas hat doch einen Atlas", m4 and m4._atlas, nil)
    wahr("9b Markierung ohne Atlas ohne Farbfläche",
        m4 and type(m4._farbe) == "table" and m4._farbe[4] ~= nil)
    -- Die ungewaehlten Zeilen dürfen trotzdem keine Fläche zeigen.
    local andere = 0
    for k4, zz in pairs(z4) do
        if k4 ~= "vererbung" and zz.sanaMarke and zz.sanaMarke._gezeigt then
            andere = andere + 1
        end
    end
    pruefe("9b ohne Atlas sind mehrere Zeilen markiert", andere, 0)
    -- Und der Trennstrich fällt auf den Haarstrich.
    local st4 = F4.rahmen.sanaKopfSeite.sanaStrich
    pruefe("9b Strich ohne Atlas hat doch einen Atlas", st4 and st4._atlas, nil)
    wahr("9b Strich ohne Atlas ohne Farbe",
        st4 and type(st4._farbe) == "table")
end

-------------------------------------------------
-- 9c. EINZELNE Vorlagen fehlen
--
-- keineVorlagen nimmt alles weg, und dann wird immer die LETZTE Stufe
-- jeder Rückfallkette genommen. Die Stufen DAZWISCHEN prüft erst
-- diese Welt: SettingsFrameTemplate weg -> eigener Flachrahmen;
-- SettingsCheckboxTemplate weg -> UICheckButtonTemplate (und nicht
-- gleich der Knopf mit "[x]"); WowStyle2 weg -> WowStyle1.
-------------------------------------------------
local welt5 = Welt({gruppe = 3, ohneVorlage = {
    SettingsFrameTemplate = true,
    SettingsCheckboxTemplate = true,
    WowStyle2DropdownTemplate = true,
}})
local ok5, S5, u5 = pcall(Stube.Laden, WURZEL, DATEIEN, welt5)
if not ok5 then
    melde("9c Laden mit fehlenden Einzelvorlagen wirft: " .. tostring(S5))
else
    local F5 = S5.oberflaeche.fenster
    SeitenDurchgehen("9c Einzelvorlagen", F5)
    pruefe("9c Fenster nahm die fehlende Vorlage doch",
        F5.rahmen and F5.rahmen._vorlage, nil)
    wahr("9c kein eigener Fenstertitel",
        type(F5.rahmen.sanaTitel) == "table"
        and type(F5.rahmen.sanaTitel._text) == "string"
        and F5.rahmen.sanaTitel._text:find("Sana", 1, true) ~= nil)
    -- Der Schliessknopf: ohne ClosePanelButton der eigene.
    wahr("9c kein Schliessknopf ohne Vorlage", F5.rahmen.sanaZu ~= nil)
    pruefe("9c vererbung öffnet nicht", F5.Oeffnen("vererbung"), true)
    pruefe("9c gruppe öffnet nicht", F5.Oeffnen("gruppe"), true)
    local h5 = Sammeln(F5.Teil("gruppe").inhalt, "haken", {})
    wahr("9c kein Haken auf gruppe", #h5 >= 1)
    if h5[1] then
        -- SEIT 0.35.0 GIBT ES HIER NICHTS MEHR ZU FALLEN: der Haken
        -- nahm nie wieder eine Vorlage, es ist in JEDER Welt
        -- derselbe CheckButton. Die Zeile bleibt trotzdem stehen --
        -- sie behauptet jetzt, dass eine fehlende Vorlage nichts
        -- mehr ändert, und genau das war der Zweck des Umbaus.
        pruefe("9c Haken nimmt ohne die Vorlagen etwas anderes",
            h5[1].haken._vorlage, nil)
        pruefe("9c Haken wurde skaliert", h5[1].haken._skala, nil)
    end
    local l5 = Sammeln(F5.seiten["vererbung"].inhalt, "liste", {})
    wahr("9c keine Auswahlliste auf vererbung", #l5 >= 1)
    if l5[1] then
        -- SEIT 0.35.0 GIBT ES HIER NICHTS MEHR ZU FALLEN: der Knopf
        -- hängt an keiner Vorlage, eine fehlende ändert also
        -- nichts. Genau das war der Zweck des Umbaus, und darum
        -- bleibt die Zeile stehen.
        pruefe("9c Auswahlliste nimmt ohne die Vorlagen etwas anderes",
            l5[1].liste._vorlage, nil)
        wahr("9c die Auswahlliste hat ohne die Vorlagen kein Menü",
            type(l5[1].liste.sanaMenue) == "function")
    end
    -- Die Atlanten gibt es in dieser Welt, die Markierung also auch.
    local z5 = F5.rahmen.sanaLeiste.sanaZeilen
    pruefe("9c Markierung ohne Atlas trotz vorhandener Atlanten",
        z5["allgemein"] and z5["allgemein"].sanaMarke._atlas, "Options_List_Active")
end

-------------------------------------------------
-- 9d. Eine Schriftvorlage fehlt
--
-- GameFontHighlightHuge liegt auf beiden Clients -- aber Text() in
-- Fenster.lua hat für den anderen Fall einen Rückfall, und ein
-- Rückfall, den nichts prüft, ist keiner. Im Spiel WIRFT
-- SetFontObject mit einem Namen, den es nicht gibt.
-------------------------------------------------
local welt6 = Welt({gruppe = 3, ohneSchrift = {GameFontHighlightHuge = true}})
local ok6, S6, u6 = pcall(Stube.Laden, WURZEL, DATEIEN, welt6)
if not ok6 then
    melde("9d Laden ohne GameFontHighlightHuge wirft: " .. tostring(S6))
else
    local F6 = S6.oberflaeche.fenster
    SeitenDurchgehen("9d ohne Riesenschrift", F6)
    pruefe("9d Seitentitel nicht auf GameFontHighlight gefallen",
        F6.rahmen.sanaKopfSeite.sanaTitel._schrift, "GameFontHighlight")
    pruefe("9d vererbung öffnet nicht", F6.Oeffnen("vererbung"), true)
    pruefe("9d Seitentitel ohne Riesenschrift leer",
        F6.rahmen.sanaKopfSeite.sanaTitel._text, F6.seiten["vererbung"].titel)
end

-------------------------------------------------
-- 9e. EIN CLIENT, DEM EIN ATLAS FEHLT
--
-- Die scharfe Probe zum ganzen Auftrag: ein Eintrag, den DIESER
-- Client nicht trägt, darf in der Auswahl GAR NICHT ERSCHEINEN.
--
-- Die Attrappenwelt stellt genau das her -- einer der Atlanten fehlt,
-- alle anderen sind da. "keinAtlas" (gar keine) wäre die bequeme
-- Welt und bewiese nichts über das Aussortieren EINZELNER
-- Einträge; sie läuft darum zusätzlich, nicht stattdessen.
--
-- Gemessen wird wieder am Aufklappmenü. Und zwei Fragen, nicht eine:
-- der fehlende ist weg UND die anderen sind noch da. Ein Filter, der
-- alles wegwirft, bestünde die erste Frage auch.
-------------------------------------------------
local FEHLT_ATLAS = "UI-HUD-CoolDownManager-Bar"
local FEHLT_TEXT = "Abklingleiste"
local welt7 = Welt({gruppe = 3, ohneAtlas = {[FEHLT_ATLAS] = true}})
local ok7, S7, u7 = pcall(Stube.Laden, WURZEL, DATEIEN, welt7)
if not ok7 then
    melde("9e Laden ohne " .. FEHLT_ATLAS .. " wirft: " .. tostring(S7))
else
    local F7 = S7.oberflaeche.fenster
    laeuft("9e PLAYER_LOGIN", Feuern, u7, welt7, "PLAYER_LOGIN")
    laeuft("9e Fenster öffnen", F7.Umschalten, true)
    pruefe("9e vererbung öffnet nicht", F7.Oeffnen("vererbung"), true)

    pruefe("9e designer öffnet nicht", F7.Oeffnen("designer"), true)
    local b7 = Texturbaustein(S7)
    wahr("9e kein Texturbaustein", b7 ~= nil)
    local texte7, liste7 = AngebotTexte(b7)
    wahr("9e Auswahl bietet nichts an", #liste7 > 0)

    -- DAS IST DIE BEHAUPTUNG.
    pruefe("9e " .. FEHLT_TEXT .. " wird angeboten, obwohl dieser"
        .. " Client den Atlas nicht hat", texte7[FEHLT_TEXT], nil)
    -- Genau EINER fällt, nicht mehr.
    pruefe("9e es fallen zu viele oder zu wenige Einträge",
        #liste7, #F.KANDIDATEN - 1)
    -- Und die Nachbarn stehen noch: ein kachelnder Atlas, eine Datei,
    -- und der Rückfall.
    for _, text in ipairs({"Glatt", "Schlachtzug", "Statusbalken", "Schild"}) do
        wahr("9e " .. text .. " ist mit aussortiert worden",
            texte7[text] ~= nil)
    end
    pruefe("9e Glatt ist nicht mehr der erste Eintrag", liste7[1], "Glatt")

    -- Die Seite darf durch die kürzere Liste nicht anders hoch sein:
    -- eine Aufklappliste ist so hoch wie ihr Knopf, nicht wie ihr
    -- Inhalt. Dieselbe Frage wie in Abschnitt 7, nur von der anderen
    -- Seite -- wäre die Höhe von der Eintragszahl abhängig, würde
    -- sie hier abweichen.
    local s7 = F7.seiten["vererbung"]
    if s7 and s7.inhalt and aussehenSeite and aussehenSeite.inhalt then
        pruefe("9e Seitenhoehe hängt an der Zahl der Einträge",
            -(s7.inhalt._sanaY or 0), -(aussehenSeite.inhalt._sanaY or 0))
    end
end

-- Und ein Client ohne Atlanten überhaupt: dann bleiben die Dateien
-- und der Rückfall, und die Auswahl ist nicht leer.
local welt8 = Welt({gruppe = 3, keinAtlas = true})
local ok8, S8, u8 = pcall(Stube.Laden, WURZEL, DATEIEN, welt8)
if not ok8 then
    melde("9e Laden ohne Atlanten wirft: " .. tostring(S8))
else
    local F8 = S8.oberflaeche.fenster
    laeuft("9e PLAYER_LOGIN ohne Atlanten", Feuern, u8, welt8, "PLAYER_LOGIN")
    laeuft("9e Fenster öffnen ohne Atlanten", F8.Umschalten, true)
    pruefe("9e vererbung öffnet nicht ohne Atlanten",
        F8.Oeffnen("vererbung"), true)
    pruefe("9e designer öffnet nicht ohne Atlanten",
        F8.Oeffnen("designer"), true)
    local b8 = Texturbaustein(S8)
    local texte8, liste8 = AngebotTexte(b8)
    wahr("9e Auswahl ohne Atlanten ist leer", #liste8 > 0)
    pruefe("9e Glatt fehlt ohne Atlanten", texte8["Glatt"],
        S8.kern.aussehen.BALKEN_VORGABE)
    -- Die vier Atlanten der Liste fallen, die Dateien bleiben.
    for _, text in ipairs({"Schlachtzug", "Ressource", "Zauberbalken",
                           "Abklingleiste"}) do
        pruefe("9e Atlas " .. text .. " ohne Atlanten angeboten",
            texte8[text], nil)
    end
    pruefe("9e ohne Atlanten fällt die falsche Zahl",
        #liste8, #F.KANDIDATEN - 4)
end

-- UND DER AEUSSERSTE FALL: ein Client, der JEDEN Kandidaten abweist,
-- auch den Rückfall. Dann bleibt genau "Glatt" stehen -- ohne
-- Prüfung, weil eine leere Auswahl schlimmer ist als ein
-- ungeprüfter Eintrag. Eine Seite mit einem leeren Aufklappmenü
-- wäre für den Nutzer ein kaputtes Addon; "Glatt" ist zugleich der
-- Rückfall, den Module/Lebensbalken.lua ohnehin nimmt.
do
    local nein = {}
    for _, k in ipairs(F.KANDIDATEN) do nein[k.wert] = true end
    local welt9 = Welt({gruppe = 3, keinAtlas = true, balkenNein = nein})
    local ok9, S9, u9 = pcall(Stube.Laden, WURZEL, DATEIEN, welt9)
    if not ok9 then
        melde("9e Laden mit lauter Abweisungen wirft: " .. tostring(S9))
    else
        local F9 = S9.oberflaeche.fenster
        laeuft("9e PLAYER_LOGIN mit Abweisungen", Feuern, u9, welt9, "PLAYER_LOGIN")
        laeuft("9e Gruppe mit Abweisungen", Feuern, u9, welt9,
            "PLAYER_ENTERING_WORLD")
        laeuft("9e Fenster öffnen mit Abweisungen", F9.Umschalten, true)
        pruefe("9e vererbung öffnet nicht mit Abweisungen",
            F9.Oeffnen("vererbung"), true)
        pruefe("9e designer öffnet nicht mit Abweisungen",
            F9.Oeffnen("designer"), true)
        local b9 = Texturbaustein(S9)
        local texte9, liste9 = AngebotTexte(b9)
        pruefe("9e wenn alles durchfaellt, bleibt nicht genau ein Eintrag",
            #liste9, 1)
        pruefe("9e der letzte Eintrag ist nicht Glatt", liste9[1], "Glatt")
        pruefe("9e Glatt zeigt auf den falschen Pfad", texte9["Glatt"],
            S9.kern.aussehen.BALKEN_VORGABE)
        -- Und der Balken läuft weiter: ein abgewiesener Pfad ist kein
        -- Grund, den Knopf nicht zu bauen.
        local k9 = S9.rahmen.gruppe.knoepfe[1]
        wahr("9e kein Knopf mit Abweisungen", k9 ~= nil)
        if k9 then
            laeuft("9e Auffrischen mit abgewiesener Textur",
                S9.rahmen.knopf.Auffrischen, k9, "aussehen")
        end
    end
end

-------------------------------------------------
-- 10. Dritter Lauf: alles im Kampf
-------------------------------------------------
local welt3 = Welt({kampf = true, gruppe = 5})
local ok3, S3, u3 = pcall(Stube.Laden, WURZEL, DATEIEN, welt3)
if not ok3 then
    melde("10 Laden im Kampf wirft: " .. tostring(S3))
else
    laeuft("10 PLAYER_LOGIN im Kampf", Feuern, u3, welt3, "PLAYER_LOGIN")
    laeuft("10 PLAYER_ENTERING_WORLD im Kampf", Feuern, u3, welt3, "PLAYER_ENTERING_WORLD")
    wahr("10 nichts aufgeschoben", next(S3.kern.kampf.offen) ~= nil)
    welt3.kampf = false
    laeuft("10 nachholen", Feuern, u3, welt3, "PLAYER_REGEN_ENABLED")
    pruefe("10 nach dem Kampf noch offen", next(S3.kern.kampf.offen), nil)
    local k3 = S3.rahmen.gruppe.knoepfe[1]
    wahr("10 Knopf ohne Charakter", k3 and k3:GetAttribute("unit") ~= nil)
    -- DREI, nicht einer: je Aurenindikator ein Behälter. Gezaehlt
    -- und nicht nur auf "nicht nil" geprüft -- ein leerer Satz wäre
    -- eine Tabelle und damit auch "nicht nil".
    do
        local satz10 = S3.module.auren.behaelter[k3]
        wahr("10 Aurenbehälter nicht nachgeholt", type(satz10) == "table")
        local n10 = 0
        for _ in pairs(satz10 or {}) do n10 = n10 + 1 end
        pruefe("10 nicht drei Behälter nach dem Kampf", n10, 3)
    end

    -- DER SCHATTEN IM KAMPF (0.11.0, Gegenstand umgezogen in 0.63.0).
    --
    -- Sein Rahmen ist ein Kind der Flächenhülle und damit ein Enkel
    -- des geschützten Knopfes -- ein Kind erbt den Schutz. Anlegen
    -- heisst SetPoint UND SetFrameLevel (A.Schatten tut beides), und
    -- beides ist im Kampf gesperrt; ein gesperrter Aufruf wirft nicht,
    -- er geschieht einfach nicht, und der Schatten sässe für immer
    -- falsch.
    --
    -- AUFGESCHOBEN WIRD NICHT IN Rahmen/Indikator.lua, sondern EINE
    -- EBENE HOEHER. KastenSchatten ruft A.Schatten geradeheraus; den
    -- ganzen Aufbau samt I.Stellen legt Module/Indikatoren.lua in
    -- S.kern.kampf.Aufschieben, unter dem Schlüssel
    -- "indikatoren:<Knopfname>" (und ":stellen" für eine
    -- Massänderung). Das ist richtig so -- im Designer liegt die
    -- Vorschau auf einem UNGESCHUETZTEN Rahmen, dort wäre ein
    -- Aufschieben nur eine Verzögerung ohne Grund, und darum
    -- entscheidet der Aufrufer (I.Stellen sagt es im Kopf).
    --
    -- GEMESSEN WIRD DARUM AM SCHLUESSEL DES INDIKATORAUFBAUS und nicht
    -- mehr an "schatten:<Knopfname>", den es nicht mehr gibt. Die
    -- Frage ist dieselbe: entsteht im Kampf KEIN Schatten, ist der
    -- Aufbau genau einmal vorgemerkt, und wird er danach nachgeholt?
    --
    -- Die Glanzkante darf dagegen SOFORT entstehen: sie legt keinen
    -- Rahmen an, nur Texturen.
    if k3 then
        -- DER LEBENSBALKEN ZUERST, UND ZWAR VOR DEM SCHATTEN.
        --
        -- Der Glanz steht seit 0.54.0 im Eintrag, und ohne einen
        -- Lebensbalken gäbe es gar keine Glanzkante -- die Zeile
        -- "sie steht im Kampf trotzdem schon" wäre dann still grün.
        -- Angelegt wird er OHNE Glanz: der Balken selbst ist ein
        -- Rahmen (CreateFrame), und darum geht es hier nicht. Die
        -- Frage ist, ob die zwei TEXTUREN der Glanzkante auch im
        -- Kampf noch entstehen -- angehakt wird der Glanz erst
        -- drinnen.
        --
        -- VOR dem Schatten, weil V.Hinzufuegen die Vorlage ändert und
        -- Rahmen/Gruppe.lua darauf horcht: das Auslegen frischt
        -- "groesse" auf, und dabei legte Module/Grund.lua den
        -- Schatten schon vor dem Kampf an. Die Probe darunter messe
        -- dann nichts mehr.
        local _, b3 = LebensbalkenLegen(S3, k3)
        wahr("10 kein Lebensbalken für die Glanzprobe", b3 ~= nil)
        pruefe("10 die Glanzkante bestand schon -- die Probe greift nicht",
            b3 and b3.glanzLinie, nil)

        -- DIE FLAECHE AUSSER KAMPF UND MIT SCHATTEN AUS. Das ist der
        -- INSTRUMENTBELEG: ohne ihn sagt "im Kampf entstand keiner"
        -- nichts -- eine Fläche, die nie einen Schatten bekommt, hat
        -- im Kampf auch keinen. Und es ist der echte Weg des Nutzers:
        -- den Schatten im Designer anhaken, während gekämpft wird.
        local flE3 = FlaecheLegen(S3, k3, {schatten = false})
        wahr("10 die Fläche kam nicht in die Vorlage",
            type(flE3) == "table")
        wahr("10 kein Teil zur Fläche -- dann sagt die Probe nichts",
            FlaechenTeil(k3) ~= nil)
        pruefe("10 der Schatten bestand schon -- die Probe greift nicht",
            FlaechenTeil(k3) and FlaechenTeil(k3).schatten, nil)

        -- Wie viele Vormerkungen zum Indikatoraufbau DIESES Knopfes
        -- offen stehen. Über den Namen gesiebt, denn Abschnitt 10
        -- fährt fünf Knöpfe.
        local function Vorgemerkt()
            local n = 0
            local vorsatz = "indikatoren:" .. tostring(k3:GetName())
            for schl in pairs(S3.kern.kampf.offen) do
                if schl:find(vorsatz, 1, true) == 1 then n = n + 1 end
            end
            return n
        end
        pruefe("10 vor dem Kampf steht schon etwas offen -- dann zählt"
            .. " die Probe das falsche", Vorgemerkt(), 0)

        welt3.kampf = true
        wahr("10 Glanz im Kampf anhaken misslingt",
            S3.kern.vorlage.Setzen(k3.rahmen, KLEB, "glanz", true))
        wahr("10 Schatten im Kampf anhaken misslingt",
            S3.kern.vorlage.Setzen(k3.rahmen, KFLA, "schatten", true))
        laeuft("10 Fläche im Kampf neu stellen",
            S3.rahmen.knopf.Auffrischen, k3, "groesse")
        laeuft("10 Glanz im Kampf einschalten",
            S3.rahmen.knopf.Auffrischen, k3, "aussehen")
        local flT3 = FlaechenTeil(k3)
        wahr("10 das Teil der Fläche ist im Kampf verschwunden -- dann"
            .. " sagt die Zeile darunter nichts", flT3 ~= nil)
        pruefe("10 Schatten im Kampf angelegt -- SetPoint und"
            .. " SetFrameLevel auf einem Enkel des geschützten Knopfes",
            flT3 and flT3.schatten, nil)
        local offen3 = Vorgemerkt()
        wahr("10 der Aufbau der Fläche wurde nicht vorgemerkt",
            offen3 > 0)
        -- Mehrfaches Auffrischen im Kampf merkt nicht mehrfach vor:
        -- der Schlüssel ist derselbe.
        laeuft("10 noch einmal im Kampf",
            S3.rahmen.knopf.Auffrischen, k3, "groesse")
        laeuft("10 und noch einmal im Kampf",
            S3.rahmen.knopf.Auffrischen, k3, "indikatoren")
        pruefe("10 der Aufbau wurde mehrfach vorgemerkt",
            Vorgemerkt(), offen3)
        -- Die Glanzkante steht trotzdem schon.
        wahr("10 Glanzkante im Kampf nicht angelegt -- sie braucht keinen"
            .. " Rahmen", b3 and b3.glanzLinie ~= nil)
        welt3.kampf = false
        laeuft("10 nach dem Kampf nachholen", Feuern, u3, welt3,
            "PLAYER_REGEN_ENABLED")
        local flN3 = FlaechenTeil(k3)
        wahr("10 nach dem Kampf kein Teil zur Fläche", flN3 ~= nil)
        wahr("10 Schatten nach dem Kampf nicht nachgeholt",
            flN3 and flN3.schatten ~= nil)
        if flN3 and flN3.schatten then
            pruefe("10 nachgeholter Schatten nicht unter seiner Fläche",
                flN3.schatten.rahmen:GetFrameLevel()
                    < flN3.region:GetFrameLevel(), true)
            wahr("10 nachgeholter Schatten unsichtbar",
                flN3.schatten.lagen[1]:GetAlpha() > 0)
        end
    end
end

-------------------------------------------------
-- 11. EIN CLIENT OHNE C_ClickBindings UND EIN CLIENT OHNE C_Spell
--
-- Zwei Gegenproberunden zum Klick-Zaubern, und beide sind belegt:
--
--   * SecureUnitButton_OnClick hat für "kein C_ClickBindings" einen
--     eigenen Zweig (SecureTemplates.lua:844 "NOTE: If Classic has
--     ClickBindings someday, remove this", :873-875). Es gibt den
--     Client also wirklich.
--   * C_Spell.GetSpellInfo ist MayReturnNothing
--     (SpellDocumentation.lua:399) und damit die EINZIGE
--     Existenzpruefung für eine Zauberkennung. Fällt sie weg, darf
--     keine Zauberzeile gesetzt werden -- ein Name darf nicht geraten
--     werden.
--
-- Beides muss den Bericht UND die Seite tragen: /sana klick ist genau
-- das Werkzeug, mit dem man nachsieht, was auf diesem Client fehlt.
-- Ein Bericht, der dort wirft, ist wertlos.
-------------------------------------------------
local welt9 = Welt({gruppe = 3, ohneKlickbindungen = true,
                    zauber = {[61295] = "Flutwelle"}})
local ok9, S9, u9 = pcall(Stube.Laden, WURZEL, DATEIEN, welt9)
if not ok9 then
    melde("11 Laden ohne C_ClickBindings wirft: " .. tostring(S9))
else
    laeuft("11 PLAYER_LOGIN ohne C_ClickBindings", Feuern, u9, welt9,
        "PLAYER_LOGIN")
    -- Die Knöpfe entstehen auf PLAYER_ENTERING_WORLD, nicht auf
    -- PLAYER_LOGIN (Rahmen/Gruppe.lua).
    laeuft("11 PLAYER_ENTERING_WORLD ohne C_ClickBindings", Feuern, u9,
        welt9, "PLAYER_ENTERING_WORLD")
    pruefe("11 Faehigkeiten melden Klickbindungen, obwohl es keine gibt",
        S9.kern.kann.klickbindungen, false)
    local z9 = nil
    laeuft("11 Bericht ohne C_ClickBindings wirft", function()
        z9 = S9.klick.Bericht("gruppe")
    end)
    wahr("11 kein Bericht ohne C_ClickBindings", type(z9) == "table")
    if type(z9) == "table" then
        local t = table.concat(z9, "\n")
        wahr("11 der Bericht sagt nicht, dass C_ClickBindings fehlt",
            t:find("C_ClickBindings fehlt", 1, true) ~= nil)
    end
    -- Und eine Zauberzeile wird trotzdem gesetzt: Blizzards Bindungen
    -- sind eine GRENZE, keine Voraussetzung.
    do
        local l = S9.klick.Liste("gruppe")
        for i = #l, 1, -1 do l[i] = nil end
        l[1] = {["taste"] = 1, ["vorsatz"] = "", ["art"] = "zauber",
                ["zauber"] = 61295}
        S9.klick.AlleAnwenden()
        local k9 = nil
        for knopf in pairs(S9.rahmen.knopf.alle) do
            if knopf.rahmen == "gruppe" then k9 = knopf end
        end
        wahr("11 kein Gruppenknopf ohne C_ClickBindings", k9 ~= nil)
        if k9 then
            pruefe("11 der Zauber kommt ohne C_ClickBindings nicht an",
                k9:GetAttribute("macrotext1"),
                "/cast [@mouseover,nodead] Flutwelle\n/stopspelltarget")
        end
    end
    laeuft("11 Fenster ohne C_ClickBindings öffnen", S9.oberflaeche.fenster.Umschalten, true)
    pruefe("11 klick öffnet ohne C_ClickBindings nicht",
        S9.oberflaeche.fenster.Oeffnen("klick"), true)
end

local welt10 = Welt({gruppe = 3, ohneSpell = true,
                     klickbindungen = {
                         {type = 1, actionID = 61295,
                          button = "LeftButton", modifiers = 3},
                     }})
local ok10, S10, u10 = pcall(Stube.Laden, WURZEL, DATEIEN, welt10)
if not ok10 then
    melde("11 Laden ohne C_Spell wirft: " .. tostring(S10))
else
    laeuft("11 PLAYER_LOGIN ohne C_Spell", Feuern, u10, welt10, "PLAYER_LOGIN")
    laeuft("11 PLAYER_ENTERING_WORLD ohne C_Spell", Feuern, u10, welt10,
        "PLAYER_ENTERING_WORLD")
    local l10 = S10.klick.Liste("gruppe")
    for i = #l10, 1, -1 do l10[i] = nil end
    l10[1] = {["taste"] = 1, ["vorsatz"] = "", ["art"] = "zauber",
              ["zauber"] = 61295}
    l10[2] = {["taste"] = 2, ["vorsatz"] = "", ["art"] = "text",
              ["text"] = "/cast [@mouseover] Erneuerung"}
    S10.klick.AlleAnwenden()
    local k10 = nil
    for knopf in pairs(S10.rahmen.knopf.alle) do
        if knopf.rahmen == "gruppe" then k10 = knopf end
    end
    wahr("11 kein Gruppenknopf ohne C_Spell", k10 ~= nil)
    if k10 then
        -- OHNE EXISTENZPRUEFUNG WIRD UEBERSPRUNGEN, nicht geraten.
        pruefe("11 eine Zauberzeile ohne C_Spell wurde gesetzt",
            k10:GetAttribute("type1"), nil)
        pruefe("11 eine Zauberzeile ohne C_Spell hat einen Makrotext",
            k10:GetAttribute("macrotext1"), nil)
        -- Eine Makrotextzeile braucht C_Spell nicht und muss stehen.
        pruefe("11 eine Makrotextzeile fällt ohne C_Spell mit aus",
            k10:GetAttribute("macrotext2"), "/cast [@mouseover] Erneuerung")
    end
    local z10 = nil
    laeuft("11 Bericht ohne C_Spell wirft", function()
        z10 = S10.klick.Bericht("gruppe")
    end)
    wahr("11 kein Bericht ohne C_Spell", type(z10) == "table")
    if type(z10) == "table" then
        local t = table.concat(z10, "\n")
        wahr("11 der Bericht nennt die uebersprungene Zeile nicht",
            t:find("übersprungen", 1, true) ~= nil)
        -- Auch die Bindung des SPIELERS steht ohne Namen da statt
        -- einen zu erfinden.
        wahr("11 die Bindung des Spielers steht nicht mit ihrer Kennung da",
            t:find("Kennung 61295", 1, true) ~= nil)
    end
    laeuft("11 Fenster ohne C_Spell öffnen",
        S10.oberflaeche.fenster.Umschalten, true)
    pruefe("11 klick öffnet ohne C_Spell nicht",
        S10.oberflaeche.fenster.Oeffnen("klick"), true)
    local s10 = S10.oberflaeche.fenster.seiten["klick"]
    if s10 and s10.inhalt then
        local hoch = -(s10.inhalt._sanaY or 0)
        if hoch > NUTZBAR then
            melde("11 klick ohne C_Spell zu hoch: " .. hoch .. " von " .. NUTZBAR)
        end
    end
end

-------------------------------------------------
-- 11b. EIN CLIENT OHNE C_SpellBook UND EINER OHNE
--      C_Spell.IsSpellHelpful (0.13.0)
--
-- Zwei Gegenproberunden zur Zauberliste. Beide Seiten müssen
-- AUFGEHEN, und das Textfeld muss der Weg bleiben -- eine Liste, die
-- nicht zu haben ist, darf niemandem das Belegen verbauen.
--
-- OHNE IsSpellHelpful IST DIE KURZE LISTE LEER, nicht die ganze.
-- Ohne die Frage ist "wirkt dieser Zauber auf einen Verbündeten?"
-- nicht zu beantworten, und geraten wird nicht: eine kurze Liste, die
-- in Wahrheit alles zeigt, wäre genau das Gegenteil des Verlangten.
-- Die lange Liste braucht den Filter gar nicht und steht weiter.
-------------------------------------------------
local BUCH11 = {
    {name = "Allgemein", eintraege = {
        {kennung = 61295, ersetzt = 77472, name = "Flutwelle"},
    }},
    {name = "Wiederherstellung", eintraege = {
        {kennung = 2061, name = "Blitzheilung"},
        {kennung = 2060, name = "Große Heilung"},
        {kennung = 585, name = "Heiliger Blitz"},
    }},
}
local NAMEN11 = {[61295] = "Flutwelle", [2061] = "Blitzheilung",
                 [2060] = "Große Heilung", [585] = "Heiliger Blitz"}

local function KlickSeite11(S11)
    local F11 = S11.oberflaeche.fenster
    laeuft("11b Fenster öffnen", F11.Umschalten, true)
    pruefe("11b klick öffnet nicht", F11.Oeffnen("klick"), true)
    local s = F11.seiten["klick"]
    wahr("11b klick nicht gebaut", s and s.gebaut)
    if not (s and s.inhalt) then return nil end
    local hoch = -(s.inhalt._sanaY or 0)
    if hoch > NUTZBAR then
        melde("11b klick zu hoch: " .. hoch .. " von " .. NUTZBAR)
    end
    return s.inhalt, F11
end

-- Ohne C_SpellBook.
local welt11 = Welt({gruppe = 3, ohneSpellBook = true,
                     zauberbuch = BUCH11, zauber = NAMEN11,
                     freundlich = {[61295] = true, [2061] = true,
                                   [2060] = true}})
local ok11, S11, u11 = pcall(Stube.Laden, WURZEL, DATEIEN, welt11)
if not ok11 then
    melde("11b Laden ohne C_SpellBook wirft: " .. tostring(S11))
else
    laeuft("11b PLAYER_LOGIN ohne C_SpellBook", Feuern, u11, welt11,
        "PLAYER_LOGIN")
    laeuft("11b PLAYER_ENTERING_WORLD ohne C_SpellBook", Feuern, u11,
        welt11, "PLAYER_ENTERING_WORLD")
    pruefe("11b Faehigkeiten melden ein Zauberbuch, das es nicht gibt",
        S11.kern.kann.zauberbuch, false)
    for _, r in ipairs(S11.kern.speicher.RAHMEN) do
        pruefe("11b " .. r .. " hat ohne C_SpellBook doch eine Liste",
            #S11.klick.Zauberliste(r), 0)
    end
    local z11 = nil
    laeuft("11b Bericht ohne C_SpellBook wirft", function()
        z11 = S11.klick.Bericht("spieler")
    end)
    wahr("11b kein Bericht ohne C_SpellBook", type(z11) == "table")
    if type(z11) == "table" then
        wahr("11b der Bericht sagt nicht, dass C_SpellBook fehlt",
            table.concat(z11, "\n"):find("C_SpellBook fehlt", 1, true) ~= nil)
    end

    local inh11, F11 = KlickSeite11(S11)
    if inh11 then
        local listen = Sammeln(inh11, "liste", {})
        local felder = Sammeln(inh11, "kasten", {})
        -- 1 + 1 UND 1 + 2 SEIT 0.69.0: nach der Rahmenwahl kommen je
        -- Platz nur noch ZWEI Auswahllisten (Art, Zauber) -- Taste und
        -- Zusatztaste sind ein Erfassungsknopf.
        local artL = listen[1 + 1]
        local zauberL = listen[1 + 2]
        local function Waehle11(b, w)
            local l = b and b.liste
            return (l and type(l.Klicken) == "function" and (l._erzeuger or l.sanaMenue))
                and (l:Klicken(w) and true or false) or false
        end
        wahr("11b Art auf zauber misslingt", Waehle11(artL, "zauber"))
        -- DIE AUSWAHL ZEIGT NUR "Kennung eintippen" -- und das ist der
        -- Weg, der bleibt.
        do
            local auf = zauberL.liste:Aufbau()
            local eintraege = 0
            for _, e in ipairs(auf) do
                if e.art == "eintrag" then eintraege = eintraege + 1 end
            end
            pruefe("11b die Auswahl bietet ohne Zauberbuch mehr als"
                .. " \"Kennung eintippen\"", eintraege, 1)
            pruefe("11b der eine Eintrag ist nicht \"Kennung eintippen\"",
                auf[#auf] and auf[#auf].text, "Kennung eintippen")
        end
        wahr("11b \"Kennung eintippen\" waehlen misslingt",
            Waehle11(zauberL, "tippen"))
        pruefe("11b das Feld kommt ohne Zauberbuch nicht",
            felder[1]:IsShown(), true)
        -- Und die getippte Kennung kommt wirklich am Knopf an.
        local k11 = felder[1].kasten
        k11:SetText("61295")
        if k11._skripte and k11._skripte.OnEnterPressed then
            k11._skripte.OnEnterPressed(k11)
        end
        local kn11 = nil
        for knopf in pairs(S11.rahmen.knopf.alle) do
            if knopf.rahmen == F11.Rahmen() then kn11 = knopf end
        end
        wahr("11b kein Knopf zum Messen", kn11 ~= nil)
        if kn11 then
            pruefe("11b die getippte Kennung kommt ohne Zauberbuch nicht an",
                kn11:GetAttribute("macrotext1"),
                "/cast [@mouseover,nodead] Flutwelle\n/stopspelltarget")
        end
    end
end

-- EIN CLIENT, DEM NUR EINE DER DREI BUCHFUNKTIONEN FEHLT. Das ist
-- die Probe darauf, dass Kern/Faehigkeiten nach ALLEN DREI fragt --
-- eine halbe Liste wäre schlimmer als keine: der Nutzer sucht den
-- fehlenden Zauber, statt die Kennung zu tippen.
local welt11b = Welt({gruppe = 3, ohneBuchteil = "GetSpellBookItemInfo",
                      zauberbuch = BUCH11, zauber = NAMEN11,
                      freundlich = {[61295] = true}})
local ok11b, S11b = pcall(Stube.Laden, WURZEL, DATEIEN, welt11b)
if not ok11b then
    melde("11b Laden ohne GetSpellBookItemInfo wirft: " .. tostring(S11b))
else
    pruefe("11b ein halbes C_SpellBook gilt als ganzes",
        S11b.kern.kann.zauberbuch, false)
    pruefe("11b ein halbes C_SpellBook gibt doch eine Liste",
        #S11b.klick.Zauberliste("ziel"), 0)
end

-- Ohne C_Spell.IsSpellHelpful, C_Spell sonst vollständig.
local welt12 = Welt({gruppe = 3, ohneHelpful = true,
                     zauberbuch = BUCH11, zauber = NAMEN11,
                     freundlich = {[61295] = true, [2061] = true,
                                   [2060] = true}})
local ok12, S12, u12 = pcall(Stube.Laden, WURZEL, DATEIEN, welt12)
if not ok12 then
    melde("11b Laden ohne IsSpellHelpful wirft: " .. tostring(S12))
else
    laeuft("11b PLAYER_LOGIN ohne IsSpellHelpful", Feuern, u12, welt12,
        "PLAYER_LOGIN")
    laeuft("11b PLAYER_ENTERING_WORLD ohne IsSpellHelpful", Feuern, u12,
        welt12, "PLAYER_ENTERING_WORLD")
    -- Das Zauberbuch ist da -- nur der Filter fehlt.
    pruefe("11b das Zauberbuch gilt ohne IsSpellHelpful als weg",
        S12.kern.kann.zauberbuch, true)
    pruefe("11b die ganze Liste fällt mit dem Filter aus",
        #S12.klick.Zauberliste("ziel"), 4)
    pruefe("11b die kurze Liste raet ohne Filter",
        #S12.klick.Zauberliste("spieler"), 0)
    pruefe("11b begleiter raet ohne Filter",
        #S12.klick.Zauberliste("begleiter"), 0)
    local z12 = nil
    laeuft("11b Bericht ohne IsSpellHelpful wirft", function()
        z12 = S12.klick.Bericht("spieler")
    end)
    wahr("11b kein Bericht ohne IsSpellHelpful", type(z12) == "table")
    if type(z12) == "table" then
        wahr("11b der Bericht nennt die leere kurze Liste nicht",
            table.concat(z12, "\n"):find("0 Zauber", 1, true) ~= nil)
    end
    KlickSeite11(S12)
end

-------------------------------------------------
-- 11c. EIN CLIENT OHNE CreateTextureMarkup (0.14.0)
--
-- Das Symbol kommt über Blizzards CreateTextureMarkup in den Text
-- (TextureUtil.lua:263). Fehlt die Funktion, muss die Liste
-- WEITERLAUFEN -- ohne Bild, aber mit Namen und mit der richtigen
-- Kennung. Ein Menü, das ohne Symbol gar nicht mehr aufgeht, wäre
-- der schlechtere Tausch: der Nutzer hat ein Bild verlangt, keinen
-- Totalausfall.
--
-- UND DER EINTRAG BLEIBT EIN KNOPF. Die Sorte hängt am Symbol der
-- ZEILE, nicht daran, ob die Folge gebaut werden konnte -- sonst
-- hätte ein Client ohne Markup wieder Auswahlpunkte, und zwar still.
-------------------------------------------------
local welt13 = Welt({gruppe = 3, ohneMarkup = true,
                     zauberbuch = BUCH11, zauber = NAMEN11,
                     freundlich = {[61295] = true, [2061] = true,
                                   [2060] = true}})
local ok13, S13, u13 = pcall(Stube.Laden, WURZEL, DATEIEN, welt13)
if not ok13 then
    melde("11c Laden ohne CreateTextureMarkup wirft: " .. tostring(S13))
else
    laeuft("11c PLAYER_LOGIN ohne Markup", Feuern, u13, welt13,
        "PLAYER_LOGIN")
    laeuft("11c PLAYER_ENTERING_WORLD ohne Markup", Feuern, u13, welt13,
        "PLAYER_ENTERING_WORLD")
    pruefe("11c CreateTextureMarkup ist doch da",
        type(u13.CreateTextureMarkup), "nil")
    local inh13, F13 = KlickSeite11(S13)
    if inh13 then
        local listen13 = Sammeln(inh13, "liste", {})
        -- 1 + 1 / 1 + 2 seit 0.69.0, siehe 11b.
        local artL13, zauberL13 = listen13[1 + 1], listen13[1 + 2]
        local function W13(b, w)
            local l = b and b.liste
            return (l and type(l.Klicken) == "function" and (l._erzeuger or l.sanaMenue))
                and (l:Klicken(w) and true or false) or false
        end
        wahr("11c Art auf zauber misslingt", W13(artL13, "zauber"))
        local gef = nil
        for _, e in ipairs(zauberL13.liste:Aufbau()) do
            if e.art == "eintrag" and e.wert == 2061 then gef = e end
        end
        wahr("11c Blitzheilung fehlt ohne Markup", gef ~= nil)
        if gef then
            pruefe("11c der Name fehlt ohne Markup", gef.text, "Blitzheilung")
            wahr("11c ohne CreateTextureMarkup steht doch eine Folge da",
                gef.text:find("|T", 1, true) == nil)
            pruefe("11c ohne Markup ist der Eintrag wieder ein Punkt",
                gef.sorte, "knopf")
        end
        -- Und wählen geht weiter.
        wahr("11c Blitzheilung wählen misslingt ohne Markup",
            W13(zauberL13, 2061))
        pruefe("11c die Wahl schreibt ohne Markup die Kennung nicht",
            S13.klick.Liste(F13.Rahmen())[1]["zauber"], 2061)
    end
end

-------------------------------------------------
-- 12. DER GEMELDETE FEHLER (0.15.0)
--
--   "wieso registriert der gruppenframe nicht meinen Lebens bzw.
--    Manaverlust"
--
-- In einer Gruppe steht der Spieler mit dem Token "player" in der
-- GRUPPENLISTE (Rahmen/Gruppe.lua:63/66 -- die party-Token zählen
-- einen selbst nicht mit) und trägt zugleich den SPIELERRAHMEN
-- (Rahmen/Charakter.lua). Zwei Knöpfe auf einem Token.
--
-- Solange das Verzeichnis einen EINZELNEN Knopf je Token trug, hat der
-- zweite den ersten verdraengt: Rahmen/Charakter.lua weist nach
-- Rahmen/Gruppe.lua zu, und damit fand UNIT_HEALTH nur noch den
-- Spielerrahmen.
--
-- GEMESSEN AM BALKEN, nicht am Verzeichnis: dass zwei Knöpfe
-- eingetragen sind, ist die halbe Antwort -- der Nutzer sieht den
-- Balken. Und UEBER DAS EREIGNIS, nicht über einen Aufruf von Hand:
-- der Weg, der im Spiel nicht lief, ist der Lauscher.
--
-- Dieser Lauf hat UNIT_HEALTH und UNIT_POWER_UPDATE bis 0.14.0 NIE
-- gefeuert. Darum ist der Fehler nie aufgefallen.
-------------------------------------------------
do
    -- kraftMax mit Kombopunkten (Typ 4): nur dann legt der
    -- Ressourcenbalken seine PUNKTELEISTE an -- und auch die gehört
    -- auf JEDEN Knopf des Spielers, nicht auf den zuletzt gestellten.
    local welt12 = Welt({gruppe = 3,
                         kraftMax = {[0] = 100, [4] = 5}, klasse = "ROGUE"})
    local ok12, S12b, u12 = pcall(Stube.Laden, WURZEL, DATEIEN, welt12)
    if not ok12 then
        melde("12 Laden wirft: " .. tostring(S12b))
    else
        laeuft("12 PLAYER_LOGIN", Feuern, u12, welt12, "PLAYER_LOGIN")
        laeuft("12 PLAYER_ENTERING_WORLD", Feuern, u12, welt12,
            "PLAYER_ENTERING_WORLD")

        -- SEIT 0.53.0 SIND BALKEN UND PUNKTELEISTE INDIKATOREN und
        -- stehen in keiner Werksvorgabe. Diese Probe lebt davon, dass
        -- BEIDE Knöpfe des Spielers einen Balken tragen -- also
        -- bekommt jede der zwei Vorlagen einen Eintrag je Art. Die
        -- Punkteleiste gleich mit: was die zwei Rahmen danach
        -- unterscheidet, ist allein der Riegel Sp.IstEinzel im Modul,
        -- und nicht ein fehlender Eintrag.
        --
        -- UND SEIT 0.54.0 GILT DASSELBE FUER DEN LEBENSBALKEN. Ohne
        -- Eintrag trüge KEINER der beiden Knöpfe einen -- der ganze
        -- Block "beide gehen beim Verlust mit" wäre dann grün, ohne
        -- irgendetwas zu messen. Genau die Falle, gegen die dieser
        -- Abschnitt überhaupt geschrieben ist (ein Ereignis je
        -- Charakter, zwei Knöpfe auf demselben Token).
        do
            local V12b = S12b.kern.vorlage
            for _, vorlage in ipairs({"gruppe", "spieler"}) do
                local eL = V12b.Hinzufuegen(vorlage, {
                    kennung = KLEB, art = "lebensbalken",
                    quelle = "lebensbalken", anker = "TOPLEFT",
                    x = 0, y = 0, breite = 0, hoehe = 0,
                    ebene = "flaeche",
                })
                wahr("12 Lebensbalken in " .. vorlage
                    .. " nicht angelegt", type(eL) == "table")
                local eR = V12b.Hinzufuegen(vorlage, {
                    kennung = KRES, art = "ressourcen",
                    quelle = "ressourcen", anker = "BOTTOMLEFT",
                    x = 0, y = 0, breite = 0, hoehe = 4,
                    ebene = "flaeche",
                })
                wahr("12 Ressourcenindikator in " .. vorlage
                    .. " nicht angelegt", type(eR) == "table")
                local eP = V12b.Hinzufuegen(vorlage, {
                    kennung = KPKT, art = "punkte", quelle = "punkte",
                    anker = "BOTTOMLEFT", x = 0, y = 4, breite = 0,
                    hoehe = 6, abstand = 2, ebene = "flaeche",
                })
                wahr("12 Punkteindikator in " .. vorlage
                    .. " nicht angelegt", type(eP) == "table")
            end
            laeuft("12 Indikatoren auffrischen",
                S12b.rahmen.knopf.AlleAuffrischen, "indikatoren")
            S12b.kern.kampf.Nachholen()
        end

        -- Welche Knöpfe zeigen den Spieler? Erwartet: zwei -- die
        -- eigene Zeile im Gruppenrahmen und der Spielerrahmen.
        local aufSpieler = {}
        for k in pairs(S12b.rahmen.knopf.alle) do
            if k.zustand.charakter == "player" then
                aufSpieler[#aufSpieler + 1] = k
            end
        end
        pruefe("12 nicht zwei Knoepfe auf \"player\"", #aufSpieler, 2)
        -- Und aus ZWEI VERSCHIEDENEN Rahmen -- sonst misst die Probe
        -- zweimal denselben Fall.
        do
            local rahmen = {}
            for _, k in ipairs(aufSpieler) do rahmen[k.rahmen] = true end
            wahr("12 die zwei Knöpfe stehen nicht in verschiedenen Rahmen",
                rahmen["gruppe"] and rahmen["spieler"])
        end
        pruefe("12 nicht beide im Verzeichnis",
            #S12b.rahmen.knopf.AlleZuEinheit("player"), 2)

        if #aufSpieler == 2 then
            -- LEBENSVERLUST. Erst voll, dann halb -- und beide Balken
            -- müssen mitgehen.
            welt12.leben = 100
            laeuft("12 UNIT_HEALTH (voll)", Feuern, u12, welt12,
                "UNIT_HEALTH", "player")
            -- SEIT 0.54.0 UEBER S.module.leben.Balken:
            -- knopf.teile.lebensbalken ist ein SATZ je Kennung.
            local function Leben12(k)
                return S12b.module.leben.Balken(k, KLEB)
            end
            -- Erst festhalten, dass BEIDE Knöpfe einen haben. Eine
            -- Probe an einem Teil, das es nicht gibt, ist still grün
            -- -- und ohne Werksvorgabe ist das jetzt der Normalfall.
            do
                local mitLeben = 0
                for _, k in ipairs(aufSpieler) do
                    if Leben12(k) then mitLeben = mitLeben + 1 end
                end
                pruefe("12 nicht beide Knöpfe tragen einen"
                    .. " Lebensbalken", mitLeben, 2)
            end
            local vorher = {}
            for i, k in ipairs(aufSpieler) do
                local b = Leben12(k)
                vorher[i] = b and b._wert
            end
            welt12.leben = 50
            laeuft("12 UNIT_HEALTH (halb)", Feuern, u12, welt12,
                "UNIT_HEALTH", "player")
            for i, k in ipairs(aufSpieler) do
                local b = Leben12(k)
                local jetzt = b and b._wert
                wahr("12 der Lebensbalken von " .. tostring(k.rahmen)
                    .. " geht beim Verlust nicht mit (" .. tostring(vorher[i])
                    .. " -> " .. tostring(jetzt) .. ")",
                    jetzt ~= nil and jetzt ~= vorher[i])
                pruefe("12 der Lebensbalken von " .. tostring(k.rahmen)
                    .. " steht falsch", jetzt, 50)
            end

            -- MANAVERLUST, derselbe Weg über UNIT_POWER_UPDATE.
            --
            -- Der Balken steht seit 0.53.0 im SATZ knopf.teile
            -- .ressourcen unter seiner Kennung. Erst festhalten, dass
            -- beide Knöpfe einen haben: eine Probe an einem Teil, das
            -- es nicht gibt, wäre still grün.
            local function Balken12(k)
                return (k.teile.ressourcen or {})[KRES]
            end
            do
                local mitBalken = 0
                for _, k in ipairs(aufSpieler) do
                    if Balken12(k) then mitBalken = mitBalken + 1 end
                end
                pruefe("12 nicht beide Knöpfe tragen einen"
                    .. " Ressourcenbalken", mitBalken, 2)
            end
            welt12.kraft = 100
            laeuft("12 UNIT_POWER_UPDATE (voll)", Feuern, u12, welt12,
                "UNIT_POWER_UPDATE", "player")
            local kvorher = {}
            for i, k in ipairs(aufSpieler) do
                local b = Balken12(k)
                kvorher[i] = b and b._wert
            end
            welt12.kraft = 30
            laeuft("12 UNIT_POWER_UPDATE (verbraucht)", Feuern, u12, welt12,
                "UNIT_POWER_UPDATE", "player")
            for i, k in ipairs(aufSpieler) do
                local b = Balken12(k)
                local jetzt = b and b._wert
                wahr("12 der Ressourcenbalken von " .. tostring(k.rahmen)
                    .. " geht beim Verbrauch nicht mit ("
                    .. tostring(kvorher[i]) .. " -> " .. tostring(jetzt)
                    .. ")",
                    jetzt ~= nil and jetzt ~= kvorher[i])
            end

            -- Und UNIT_MAXHEALTH ebenso -- derselbe Lauscher, dieselbe
            -- Falle.
            welt12.leben = 25
            laeuft("12 UNIT_MAXHEALTH", Feuern, u12, welt12,
                "UNIT_MAXHEALTH", "player")
            for _, k in ipairs(aufSpieler) do
                local b = Leben12(k)
                pruefe("12 UNIT_MAXHEALTH erreicht " .. tostring(k.rahmen)
                    .. " nicht", b and b._wert, 25)
            end

            -- UNIT_POWER_FREQUENT geht einen EIGENEN Weg im Modul
            -- (nur die Knöpfe des Spielers, weil es mehrmals je
            -- Sekunde feuert). Eigener Weg heißt: eigene Probe --
            -- sonst wäre genau dort wieder ein einzelner Knopf
            -- möglich, und niemand sähe es.
            welt12.kraft = 80
            laeuft("12 UNIT_POWER_FREQUENT", Feuern, u12, welt12,
                "UNIT_POWER_FREQUENT", "player")
            for _, k in ipairs(aufSpieler) do
                local b = Balken12(k)
                wahr("12 UNIT_POWER_FREQUENT erreicht "
                    .. tostring(k.rahmen) .. " nicht",
                    b and b._wert == 80)
            end

            -- UND DIE INDIKATOREN. Sie haben ihren eigenen Lauscher
            -- und ihren eigenen Weg durch das Verzeichnis -- dieselbe
            -- Falle, dieselbe Probe. Gemessen an der Zahl der
            -- Durchläufe, die das Modul meldet: welcher Indikator
            -- gerade in der Vorlage steht, hängt an den Einstellungen
            -- und wäre eine zweite Wahrheit in dieser Probe.
            do
                -- Gemessen am Indikator mit der Quelle "leben": die
                -- Vorgabevorlage trägt einen (Kern/Vorlage.lua:230),
                -- und sein Text ist der Lebenswert. UNIT_HEALTH ist
                -- das Ereignis dieser Quelle -- darum hat es ZWEI
                -- Lauscher, den Balken und die Indikatoren.
                --
                -- Erst festhalten, dass überhaupt ein solcher
                -- Indikator dasteht: eine Probe an einem Teil, das es
                -- nicht gibt, ist still grün.
                -- DER FALL MUSS ERST HERGESTELLT WERDEN: die
                -- Vorgabevorlagen sind verschieden -- "gruppe" trägt
                -- Name und Aggro, "spieler" Name und Leben. Einen
                -- Lebensindikator auf BEIDEN hat erst, wer ihn im
                -- Designer dazulegt; und genau dann fällt auf, dass er
                -- auf einem der beiden Knöpfe stehen bleibt. Also legt
                -- die Probe ihn dazu.
                local V12 = S12b.kern.vorlage
                do
                    local e = V12.NeuerEintrag("leben")
                    e.quelle = "leben"
                    e.art = "text"
                    V12.Hinzufuegen("gruppe", e)
                end
                local function LebensText(k)
                    for _, e in ipairs(k.teile.indikatoren or {}) do
                        if e.eintrag and e.eintrag.quelle == "leben"
                            and e.teil and e.teil.region then
                            return e.teil.region._text
                        end
                    end
                    return nil
                end
                local da = 0
                for _, k in ipairs(aufSpieler) do
                    if LebensText(k) ~= nil then da = da + 1 end
                end
                pruefe("12 nicht beide Knöpfe tragen einen"
                    .. " Lebensindikator", da, 2)
                if da == 2 then
                    welt12.leben = 42
                    laeuft("12 UNIT_HEALTH für den Indikator", Feuern,
                        u12, welt12, "UNIT_HEALTH", "player")
                    for _, k in ipairs(aufSpieler) do
                        wahr("12 der Lebensindikator von "
                            .. tostring(k.rahmen) .. " geht nicht mit: "
                            .. tostring(LebensText(k)),
                            tostring(LebensText(k)):find("42", 1, true)
                                ~= nil)
                    end
                    welt12.leben = 25
                    laeuft("12 UNIT_HEALTH zurück", Feuern, u12, welt12,
                        "UNIT_HEALTH", "player")
                end

                -- UND EINER, DEN NUR DIE INDIKATOREN HOEREN.
                --
                -- Die Probe oben allein genügt nicht: bei
                -- UNIT_HEALTH läuft auch der Lebensbalken, und sein
                -- K.EinheitAuffrischen frischt JEDES Modul des Knopfes
                -- mit auf -- die Indikatoren also gleich mit. Der
                -- eigene Weg der Indikatoren durch das Verzeichnis
                -- wäre damit verdeckt: er duerfte kaputt sein, ohne
                -- dass etwas anschlägt.
                --
                -- UNIT_NAME_UPDATE hat genau EINEN Lauscher, den der
                -- Indikatoren. Und einen Namensindikator tragen beide
                -- Vorgabevorlagen von Haus aus.
                local function NameText(k)
                    for _, e in ipairs(k.teile.indikatoren or {}) do
                        if e.eintrag and e.eintrag.quelle == "name"
                            and e.teil and e.teil.region then
                            return e.teil.region._text
                        end
                    end
                    return nil
                end
                local mitNamen = 0
                for _, k in ipairs(aufSpieler) do
                    if NameText(k) ~= nil then mitNamen = mitNamen + 1 end
                end
                pruefe("12 nicht beide Knöpfe tragen einen"
                    .. " Namensindikator", mitNamen, 2)
                if mitNamen == 2 then
                    welt12.name = "Umbenannt"
                    laeuft("12 UNIT_NAME_UPDATE", Feuern, u12, welt12,
                        "UNIT_NAME_UPDATE", "player")
                    for _, k in ipairs(aufSpieler) do
                        wahr("12 der Namensindikator von "
                            .. tostring(k.rahmen) .. " geht nicht mit: "
                            .. tostring(NameText(k)),
                            tostring(NameText(k)):find("Umbenannt", 1, true)
                                ~= nil)
                    end
                end
            end

            -- DIE PUNKTELEISTE (Kombopunkte, Runen) steht NUR auf
            -- Einzelrahmen, und das ist Absicht: eine Leiste an jedem
            -- der vierzig Schlachtzugsknoepfe wäre der teurere der
            -- beiden Fehler (Module/Ressourcenbalken.lua,
            -- LeisteAnlegen). Die Probe hält genau das fest -- sonst
            -- wäre die Entscheidung beim nächsten Umbau still weg.
            --
            -- SEIT 0.53.0 STEHT DERSELBE EINTRAG IN BEIDEN VORLAGEN
            -- (weiter oben gelegt), und knopf.teile.punkte ist ein
            -- SATZ je Kennung, den das Modul für jeden Knopf anlegt.
            -- Damit ist die Probe SCHAERFER als bis 0.52.1: dort kam
            -- die Leiste aus einer Werksvorgabe, "keine am
            -- Gruppenknopf" hätte also auch "gar keine angelegt"
            -- heissen können. Jetzt unterscheidet die beiden allein
            -- der Riegel Sp.IstEinzel.
            for _, k in ipairs(aufSpieler) do
                local l = (k.teile.punkte or {})[KPKT]
                if k.rahmen == "gruppe" then
                    pruefe("12 der Gruppenknopf hat doch eine"
                        .. " Punkteleiste", l, nil)
                else
                    wahr("12 " .. tostring(k.rahmen)
                        .. " hat keine Punkteleiste", l ~= nil)
                    pruefe("12 die Punkteleiste von " .. tostring(k.rahmen)
                        .. " hat nicht fünf Punkte", l and l.anzahl, 5)
                end
            end

            -- GEGENPROBE: ein Ereignis für einen ANDEREN Charakter
            -- darf die Knöpfe des Spielers NICHT anfassen. Sonst
            -- wäre "beide gehen mit" auch dann wahr, wenn der
            -- Lauscher stumpf über alle Knöpfe liefe -- und genau
            -- das soll das Verzeichnis ja vermeiden.
            welt12.leben = 90
            laeuft("12 UNIT_HEALTH (fremd)", Feuern, u12, welt12,
                "UNIT_HEALTH", "party2")
            for _, k in ipairs(aufSpieler) do
                local b = Leben12(k)
                pruefe("12 ein fremdes UNIT_HEALTH frischt "
                    .. tostring(k.rahmen) .. " mit auf", b and b._wert, 25)
            end
        end
    end
end

-------------------------------------------------
-- 13. DIE ABSCHALTMOEGLICHKEIT JE RAHMEN (0.31.0)
--
-- Gefragt war: "gibt es für jeden Frametyp eine Abschaltmoeglichkeit?"
-- "an" und "blizzAus" standen je Einzelrahmen in den Vorgaben, wurden
-- von Rahmen/Charakter gelesen -- und von NIEMANDEM geschrieben. Das
-- ist Regel 18 von der anderen Seite: eine Einstellung, die alles kann
-- ausser bedient werden.
--
-- GEMESSEN WIRD IN BEIDE RICHTUNGEN UND AUF BEIDEN WEGEN: der
-- Schaltweg im Modul, und der Haken auf der Seite. Ein Lauf, der nur
-- E.Umschalten ruft, prüft die Oberfläche nicht -- und ein Haken,
-- der nur in die Datenbank schreibt, zeigt im Spiel nichts.
-------------------------------------------------
do
    local E13 = S.rahmen.charakter
    wahr("13 Rahmen/Charakter nicht geladen", type(E13) == "table")

    if type(E13) == "table" then
        -- a) DER SCHALTWEG SELBST
        wahr("13a E.Umschalten fehlt", type(E13.Umschalten) == "function")
        wahr("13a E.BlizzUmschalten fehlt",
            type(E13.BlizzUmschalten) == "function")
        wahr("13a E.An fehlt", type(E13.An) == "function")
        wahr("13a E.BlizzAus fehlt", type(E13.BlizzAus) == "function")

        if type(E13.Umschalten) == "function" then
            local r13 = E13.rahmen["ziel"]
            -- Dasselbe hier: ohne gebauten Zielrahmen blieben die
            -- Behauptungen über Halter und Charakter stumm.
            wahr("13a der Zielrahmen ist nicht gebaut", r13 ~= nil)

            pruefe("13a der Zielrahmen ist nicht an", E13.An("ziel"), true)
            pruefe("13a Umschalten gibt den neuen Stand nicht",
                E13.Umschalten("ziel", false), false)
            -- AUSDRUECKLICH false UND NICHT nil (Regel 9): Auffüllen
            -- zieht nur FEHLENDE Schlüssel nach -- stuende hier nil,
            -- käme der Rahmen beim nächsten Anmelden zurück.
            pruefe("13a \"an\" steht als nil statt als false",
                u._G.SanaDB["charaktere"]["ziel"]["an"], false)
            if r13 then
                pruefe("13a der Halter ist nicht versteckt",
                    r13.halter._gezeigt, false)
                pruefe("13a der Knopf trägt noch seinen Charakter",
                    r13.knopf.zustand and r13.knopf.zustand.charakter, nil)
            end

            pruefe("13a Wiedereinschalten gibt den neuen Stand nicht",
                E13.Umschalten("ziel", true), true)
            if r13 then
                pruefe("13a der Halter kam nicht zurück",
                    r13.halter._gezeigt, true)
                pruefe("13a der Knopf bekam seinen Charakter nicht zurück",
                    r13.knopf.zustand and r13.knopf.zustand.charakter,
                    "target")
            end

            -- Ein Schlüssel, den es nicht gibt, legt nichts an.
            pruefe("13a ein unbekannter Rahmen wird geschaltet",
                E13.Umschalten("gibtsnicht", false), nil)
            pruefe("13a ein unbekannter Rahmen hat einen Abschnitt bekommen",
                u._G.SanaDB["charaktere"]["gibtsnicht"], nil)
        end

        -- b) BLIZZARDS RAHMEN, UND ZWAR ZURUECK. Das Ausblenden war
        -- schon in Abschnitt 5 gemessen; neu ist der RUECKWEG, und der
        -- ist der eigentliche Gewinn: eine Einstellung, die man nur in
        -- eine Richtung stellen kann, ist keine.
        -- OHNE DIESE ZEILE PRUEFT b NICHTS. Das TargetFrame der
        -- Attrappe entsteht in Abschnitt 5; fällt es dort weg, liefe
        -- der ganze Block stumm durch und wäre grün (Regel aus
        -- 0.25.0: wer einen Block in ein if hängt, braucht ein else).
        wahr("13b kein TargetFrame in der Welt -- 13b prueft nichts",
            u._G.TargetFrame ~= nil)
        if type(E13.BlizzUmschalten) == "function" and u._G.TargetFrame then
            local tf = u._G.TargetFrame
            pruefe("13b Vorbedingung: TargetFrame ist nicht ausgeblendet",
                tf._treiber and tf._treiber["visibility"], "hide")

            pruefe("13b BlizzUmschalten gibt den neuen Stand nicht",
                E13.BlizzUmschalten("ziel", false), false)
            pruefe("13b der Zustandstreiber ist noch da",
                tf._treiber and tf._treiber["visibility"], nil)
            pruefe("13b TargetFrame wurde nicht wieder gezeigt",
                tf._gezeigt, true)
            pruefe("13b TargetFrame hängt nicht wieder an UIParent",
                tf._eltern, u._G.UIParent)
            pruefe("13b \"blizzAus\" steht als nil statt als false",
                u._G.SanaDB["charaktere"]["ziel"]["blizzAus"], false)

            -- Und wieder hin.
            pruefe("13b zurueckschalten gibt den neuen Stand nicht",
                E13.BlizzUmschalten("ziel", true), true)
            pruefe("13b der Zustandstreiber kam nicht zurück",
                tf._treiber and tf._treiber["visibility"], "hide")
        end

        -- Und der Weg dorthin aus dem Chat, wie bei "vererbung seite".
        do
            local f13 = S.oberflaeche and S.oberflaeche.fenster
            if f13 then pcall(f13.Oeffnen, "vererbung") end
            laeuft("13 /sana charaktere seite", u.SlashCmdList["SANA"],
                "charaktere seite")
            pruefe("13 \"charaktere seite\" oeffnet die Seite nicht",
                f13 and f13.Jetzt(), "rahmen")
        end

        -- c) DIE SEITE. Ohne diesen Teil wäre alles oben auch grün,
        -- wenn es die Seite gar nicht gäbe -- und genau das war der
        -- Zustand bis 0.30.1.
        pruefe("13c die Seite rahmen öffnet nicht", F.Oeffnen("rahmen"), true)
        local seite13 = F.seiten["rahmen"]
        wahr("13c die Seite rahmen ist nicht gebaut",
            seite13 and seite13.gebaut)

        wahr("13c die Seite rahmen hat keinen Inhalt -- 13c prueft nichts",
            seite13 ~= nil and seite13.inhalt ~= nil)
        if seite13 and seite13.inhalt then
            local haken13 = Sammeln(seite13.inhalt, "haken", {})
            -- ZEHN: fünf Rahmen mal zwei Haken. Die feste Zahl fängt
            -- einen sechsten Rahmen ohne Haken genauso wie einen Haken,
            -- der versehentlich zweimal angemeldet wird.
            -- DREIZEHN seit 0.137.0: dazu die drei der Lasche "Bosse".
            pruefe("13c Zahl der Haken auf der Seite", #haken13, 14)  -- 14 seit 0.159.0: "Vorschau der Bosse"

            -- EINEN WIRKLICH DRUECKEN, und zwar den ersten: das ist
            -- "Spieler zeigen". Ein Haken, der nur gezählt wird, ist
            -- kein geprueftet Haken.
            local h13 = haken13[1] and haken13[1].haken
            wahr("13c kein bedienbarer Haken", h13 ~= nil
                and h13._skripte and h13._skripte.OnClick ~= nil)
            if h13 and h13._skripte and h13._skripte.OnClick then
                local vorher = E13.An("spieler")
                h13._gehakt = false
                h13._skripte.OnClick(h13)
                pruefe("13c der Haken schreibt nicht", E13.An("spieler"), false)
                pruefe("13c der Haken schreibt nil statt false",
                    u._G.SanaDB["charaktere"]["spieler"]["an"], false)
                h13._gehakt = true
                h13._skripte.OnClick(h13)
                pruefe("13c der Haken schreibt nicht zurück",
                    E13.An("spieler"), true)
                pruefe("13c Ausgangslage nicht wiederhergestellt",
                    E13.An("spieler"), vorher)
            end
        end
    end
end

-------------------------------------------------
-- 14. DIE KOPFLEISTE FOLGT DEM KNOPF SCHON BEIM SPIELSTART
--
-- GEMELDET: "wenn ich das Spiel starte wird die Kopfleiste nur zu
-- einem Drittel angezeigt, sobald ich im Designer aber kurz die
-- Rahmengröße aendere springt es wieder auf die ganze Laenge."
--
-- GEMESSEN im laufenden Spiel: Knopf 269,17 breit, Kopfleiste 100,00 --
-- bei breite = 0, also "folge dem Knopf". Und 100x40 ist die
-- Vorgabegroesse, mit der Rahmen/Knopf einen frischen Knopf anlegt.
--
-- DIE REIHENFOLGE: K.Anlegen macht den Knopf 100 breit, Module/
-- Indikatoren stellt die Kaesten darauf -- und DANN bemisst
-- Rahmen/Charakter.Herstellen den Knopf auf die Vorlagenmasse. Diese
-- zweite Bemessung wurde NICHT gemeldet: Rahmen/Gruppe (P.Groesse,
-- dann K.Auffrischen "groesse") und Rahmen/Gruppenziel (dieselben
-- zwei Zeilen) tun beides, hier fehlte die zweite.
--
-- IM DESIGNER WIRKT ES, weil eine Masseingabe V.Geaendert auslöst:
-- dort laufen beide Hörer, erst Rahmen/Charakter (bemisst) und dann
-- Module/Indikatoren (baut neu auf der NEUEN Breite).
--
-- Dieser Abschnitt stellt den Spielstart her, nicht den Designerweg.
do
    local E14 = S.rahmen.charakter
    local V14 = S.kern.vorlage
    local K14 = S.rahmen.knopf
    local P14 = S.kern.pixel
    local Kampf14 = S.kern.kampf

    local kasten = V14.Hinzufuegen("spieler",
        {art = "kasten", kennung = "probeleiste", breite = 0, hoehe = 14,
         anker = "TOP", x = 0, y = 0})
    wahr("14 der Probekasten kam nicht in die Vorlage",
        type(kasten) == "table" and type(kasten.kennung) == "string")
    Kampf14.Nachholen()

    local r14 = E14.rahmen["spieler"]
    local k14 = r14 and r14.knopf
    wahr("14 kein Spielerknopf -- dann weiss dieser Abschnitt nichts",
        k14 ~= nil)

    if k14 and type(kasten) == "table" then
        local kennung = kasten.kennung
        local function Leiste()
            local satz = k14.teile and k14.teile.indikatoren
            if type(satz) ~= "table" then return nil end
            for i = 1, #satz do
                local st = satz[i]
                if st and type(st.eintrag) == "table"
                    and st.eintrag.kennung == kennung then
                    return st.teil and st.teil.region
                        and st.teil.region:GetWidth()
                end
            end
            return nil
        end

        local breiteSoll = E14.Masse("spieler")

        -- INSTRUMENTBELEG. Ohne ihn sagt der Vergleich danach nichts:
        -- eine Leiste, die nie dem Knopf folgt, ist auch nicht "zu
        -- klein geblieben".
        K14.Auffrischen(k14, "groesse")
        Kampf14.Nachholen()
        nahe("14 die Leiste folgt dem Knopf nicht einmal auf Zuruf",
            Leiste(), k14:GetWidth())

        -- DER ZUSTAND DIREKT NACH K.Anlegen: 100x40, Kaesten darauf.
        P14.Groesse(k14, 100, 40)
        K14.Auffrischen(k14, "groesse")
        Kampf14.Nachholen()
        nahe("14 die Leiste steht nicht auf dem kleinen Maß"
            .. " -- dann ist der Spielstart nicht nachgestellt",
            Leiste(), 100)

        -- UND JETZT DIE ZWEITE BEMESSUNG, genau wie beim Spielstart.
        --
        -- OHNE CHARAKTER, und das ist der Punkt: Rahmen/Charakter.
        -- Herstellen bemisst im aufgeschobenen Block und ruft
        -- K.Charakter erst DANACH. Beim Spielstart ist der Knopf an
        -- dieser Stelle also leer. Ohne das Abnehmen prüft dieser
        -- Abschnitt den bequemen Fall und nicht den gemeldeten --
        -- mit Charakter wäre er schon vor 0.41.2 grün gewesen.
        K14.Charakter(k14, nil)
        Kampf14.Nachholen()
        wahr("14 der Charakter liess sich nicht abnehmen"
            .. " -- dann ist der Spielstart nicht nachgestellt",
            k14.zustand.charakter == nil)

        E14.Aufbauen()
        Kampf14.Nachholen()
        nahe("14 der Knopf wurde von E.Aufbauen nicht bemessen",
            k14:GetWidth(), breiteSoll)
        nahe("14 DIE KOPFLEISTE FOLGT DEM KNOPF NICHT -- genau der"
            .. " gemeldete Fehler beim Spielstart",
            Leiste(), breiteSoll)
    end

    if type(kasten) == "table" and type(kasten.kennung) == "string" then
        V14.Entfernen("spieler", kasten.kennung)
        Kampf14.Nachholen()
    end
end

-------------------------------------------------
-- 18. DIE BEZEICHNUNGEN (0.82.0)
--
-- Verlangt: "World of Warcraft hat für seine UI übliche Bezeichnungen,
-- Sana weicht hier ab" -- entschieden: was der Client als Text hat,
-- kommt von dort; "Buff" und "Unitframe" bleiben, wie man sie sagt;
-- "wir nehmen Bedrohung".
--
--   a) die festgelegten Namen, an der KENNUNG festgemacht;
--   b) hat der Client einen Text, steht DER da;
--   c) hat er nichts Brauchbares, gilt der Ersatz -- gemessen am
--      Forever-Client: RANGE_INDICATOR ist dort ein Punktzeichen,
--      CLICK_CASTING gibt es nicht;
--   d) /sana texte hat, woraus es berichten kann.
-------------------------------------------------
do
    local function Welt18(globale)
        local w = {print = function() end, gruppe = 5, leben = 70,
            lebenMax = 100, name = "Nolaf", klasse = "PRIEST", kraftTyp = 0,
            kraftToken = "MANA", zeiger = {0, 0}, globale = globale}
        local S18 = Stube.Laden(WURZEL, DATEIEN, w)
        return S18, S18.oberflaeche.fenster, S18.oberflaeche.designer, w
    end
    local function Name(D18, kennung)
        for _, e in ipairs(D18.KATALOG or {}) do
            if e.vorgabe and e.vorgabe.kennung == kennung then return e.name end
        end
        return nil
    end

    -- a) und c) ohne Globale: eine Welt, deren Client keinen der
    --    Schlüssel kennt.
    local S0, F0, D0 = Welt18(nil)
    local FEST = {
        bereit = "Bereitschaft",
        marker = "Zielmarkierungssymbol (Spieler)",
        markerziel = "Zielmarkierungssymbol (Ziel)",
        einstufung = "Elite/Selten",
        aggro = "Bedrohung (Rand)", aggroleiste = "Bedrohung (Leiste)",
        mouseoverrand = "Mouseover (Rand)",
        mouseoverflaeche = "Mouseover (Fläche)",
        aurenbuffs = "Buffs", aurendebuffs = "Debuffs",
        aurenentfernbar = "Bannbare Debuffs", aurendauerbuffs = "Dauerbuffs",
        faehigkeiten = "Zauberleiste", heilvorschau = "Eintreffende Heilung",
        ressourcen = "Ressourcenleiste", lebensbalken = "Gesundheitsleiste",
    }
    for kennung, soll in pairs(FEST) do
        pruefe("18a der Katalogeintrag " .. kennung, Name(D0, kennung), soll)
    end
    -- KEIN ALTER NAME MEHR IM KATALOG.
    for _, e in ipairs(D0.KATALOG or {}) do
        for _, alt in ipairs({"Auren:", "Balken", "balken", "Aggro", "Marker",
                              "Ready", "Hervorheben", "Einstufung"}) do
            wahr("18a im Katalog steht noch \"" .. alt .. "\": " .. tostring(e.name),
                type(e.name) ~= "string" or not e.name:find(alt, 1, true))
        end
    end
    pruefe("18a die Seite rahmen", F0.seiten["rahmen"].titel, "Unitframes")
    pruefe("18c die Seite anordnen ohne Clienttext",
        F0.seiten["anordnen"].titel, "Bearbeitungsmodus")
    pruefe("18c Ziel ohne Clienttext", F0.RAHMEN_NAME["ziel"], "Ziel")
    pruefe("18c Begleiter ohne Clienttext", F0.RAHMEN_NAME["begleiter"], "Begleiter")
    pruefe("18c Schaden ohne Clienttext", F0.ROLLE_NAME["DAMAGER"], "Schaden")
    pruefe("18a der Erbbereich aussehen", F0.ERB_NAME and F0.ERB_NAME["aussehen"],
        "Eckradius des Unitframes")

    -- b) Der Client hat Texte: genau die stehen da.
    -- AUF EINEM CLIENT, DESSEN SPRACHE SANA NICHT SELBST SPRICHT
    -- (0.141.0): nur dort gilt das Wort des Clients. Auf einem
    -- deutschen, englischen, französischen, spanischen oder
    -- russischen übersetzt Sanas eigene Tabelle (Abschnitt 18f).
    local S1, F1, D1 = Welt18({GetLocale = function() return "itIT" end,
        READY_CHECK = "Bereit-X",
        HUD_EDIT_MODE_MENU = "Modus-X", DELETE = "Weg-X", TANK = "Tank-X",
        HEALER = "Heil-X", DAMAGER = "Schaden-X", TARGET = "Ziel-X",
        FOCUS = "Fokus-X", PET = "Tier-X"})
    pruefe("18b Bereitschaft kommt nicht aus dem Client",
        Name(D1, "bereit"), "Bereit-X")
    pruefe("18b der Bearbeitungsmodus kommt nicht aus dem Client",
        F1.seiten["anordnen"].titel, "Modus-X")
    pruefe("18b Ziel kommt nicht aus dem Client", F1.RAHMEN_NAME["ziel"], "Ziel-X")
    pruefe("18b Fokus kommt nicht aus dem Client", F1.RAHMEN_NAME["fokus"], "Fokus-X")
    pruefe("18b Begleiter kommt nicht aus dem Client",
        F1.RAHMEN_NAME["begleiter"], "Tier-X")
    pruefe("18b Tank kommt nicht aus dem Client", F1.ROLLE_NAME["TANK"], "Tank-X")
    pruefe("18b Heiler kommt nicht aus dem Client", F1.ROLLE_NAME["HEALER"], "Heil-X")
    pruefe("18b Schaden kommt nicht aus dem Client",
        F1.ROLLE_NAME["DAMAGER"], "Schaden-X")
    -- UND WAS WIR FESTGELEGT HABEN, BLEIBT: der Client überschreibt
    -- nur, wofür er gefragt wird.
    pruefe("18b Unitframes kommt aus dem Client", F1.seiten["rahmen"].titel,
        "Unitframes")
    pruefe("18b Ziel des Ziels kommt aus dem Client",
        F1.RAHMEN_NAME["zielziel"], "Ziel des Ziels")
    -- Der Knopf "Löschen" auf der Profilseite trägt den Clienttext.
    do
        F1.Umschalten(true)
        F1.Oeffnen("profile")
        local seite = F1.seiten["profile"]
        local t = seite and seite.inhalt
            and Stube.Bausteine(seite.inhalt, "knopf", "Weg-X") or {}
        wahr("18b kein Knopf mit dem Clienttext für Löschen", #t >= 1)
    end

    -- c) UNBRAUCHBARES: ein Zeichen, eine Zahl, leer, ein Buchstabe.
    -- f) Ein französischer Client: TARGET ist dort das Verb "Cibler"
    -- (Blizzards frFR-Liste) -- genommen wird der Ersatz, den die
    -- Tabelle übersetzt. Ebenso ein russischer mit FOCUS.
    do
        local S3, F3 = Welt18({GetLocale = function() return "frFR" end,
            TARGET = "Cibler", FOCUS = "Focalisation"})
        pruefe("18f frFR: Ziel kommt aus dem Client", F3.RAHMEN_NAME["ziel"], "Ziel")
        local S4, F4 = Welt18({GetLocale = function() return "ruRU" end,
            FOCUS = "Koncentracija"})
        pruefe("18f ruRU: Fokus kommt aus dem Client", F4.RAHMEN_NAME["fokus"], "Fokus")
        -- Die Liste in Kern/Werte passt zu L.CLIENT (und Englisch).
        local W3, L3 = S3.kern.werte, S3.kern.sprache
        for loc in pairs(L3.CLIENT) do
            wahr("18f " .. loc .. " fehlt in W.EIGENE_SPRACHE",
                W3.EIGENE_SPRACHE[loc] == true)
        end
        for loc in pairs(W3.EIGENE_SPRACHE) do
            wahr("18f " .. loc .. " steht in W.EIGENE_SPRACHE, aber Sana"
                .. " spricht die Sprache nicht",
                L3.CLIENT[loc] ~= nil or loc == "enUS" or loc == "enGB")
        end
    end

    local S2, F2, D2 = Welt18({GetLocale = function() return "itIT" end,
        READY_CHECK = "●", HUD_EDIT_MODE_MENU = 42,
        DELETE = "", TANK = "x", TARGET = false})
    pruefe("18c ein Punktzeichen wird als Name genommen",
        Name(D2, "bereit"), "Bereitschaft")
    pruefe("18c eine Zahl wird als Titel genommen",
        F2.seiten["anordnen"].titel, "Bearbeitungsmodus")
    pruefe("18c ein einzelner Buchstabe wird genommen",
        F2.ROLLE_NAME["TANK"], "Tank")
    pruefe("18c false wird genommen", F2.RAHMEN_NAME["ziel"], "Ziel")
    do
        F2.Umschalten(true)
        F2.Oeffnen("profile")
        local seite = F2.seiten["profile"]
        local t = seite and seite.inhalt
            and Stube.Bausteine(seite.inhalt, "knopf", "Delete") or {}
        -- "Delete": diese Welt ist ein italienischer Client, und der
        -- sieht Sana englisch -- der Ersatz "Löschen" wird übersetzt.
        wahr("18c ein leerer Clienttext löscht die Beschriftung", #t >= 1)
    end

    -- d) Das Verzeichnis für /sana texte.
    local function Verzeichnis(S18)
        local t = {}
        for _, e in ipairs(S18.kern.werte.clienttexte or {}) do
            t[e.schluessel] = e
        end
        return t
    end
    local v1, v2 = Verzeichnis(S1), Verzeichnis(S2)
    for _, k in ipairs({"READY_CHECK", "HUD_EDIT_MODE_MENU", "TANK", "HEALER",
                        "DAMAGER", "TARGET", "FOCUS", "PET"}) do
        wahr("18d " .. k .. " steht nicht im Verzeichnis", v1[k] ~= nil)
        if v1[k] then
            pruefe("18d " .. k .. " gilt nicht als vom Client",
                v1[k].vomClient, true)
        end
    end
    for _, k in ipairs({"READY_CHECK", "HUD_EDIT_MODE_MENU", "TANK", "TARGET"}) do
        if v2[k] then
            pruefe("18d Unbrauchbares bei " .. k .. " gilt als vom Client",
                v2[k].vomClient, false)
        end
    end
    -- Die Rechnung selbst, ohne Fenster.
    local W18 = S0.kern.werte
    pruefe("18d kein Schlüssel", W18.Clienttext(nil, "E"), "E")
    pruefe("18d ein unbekannter Schlüssel",
        W18.Clienttext("GIBT_ES_NICHT_18", "E"), "E")
end

print("---- voll_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
