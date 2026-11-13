--[[
Trockenlauf 0.53.0: die zwei Ressourcenarten.

Bis 0.52.1 war der Ressourcenbalken eine EIGENSCHAFT DES RAHMENS --
ein Abschnitt "ressourcen" mit fünf Feldern, eine Lasche unter
"Aussehen" und eine Lage, die festlag. Gewünscht war, ihn "als
Indikator anzulegen und aus der Kategorie Aussehen herauszulösen".

Seitdem sind es ZWEI Arten, und was hier geprüft wird, ist genau das,
was beim Umbau teuer war:

  1. Beide Arten und beide Quellen sind angemeldet, und jede Quelle
     gilt GENAU ihrer Art -- sonst bietet der Designer "Name der
     Charakter" an und der Balken zeigt still nichts.
  2. Ein Indikator am Knopf wird zu genau einem Balken, und zwei
     Einträge zu zwei Balken. Der Satz hängt in knopf.teile.
  3. DIE MASSE SIND DIESELBEN wie im Vorschauabbild. Zwei Rechnungen
     liessen den Griff des Designers neben dem Balken liegen --
     darum I.BalkenMasse und I.PunkteMasse, beide öffentlich.
  4. DIE PUNKTELEISTE NUR AUF EINZELRAHMEN. Derselbe Eintrag in zwei
     Vorlagen, und nur Sp.IstEinzel unterscheidet sie.
  5. Das Abbild in der Designer-Vorschau -- für BEIDE Arten.
  6. Verschwindet der Eintrag, wird der Balken stillgelegt. Ein
     Rahmen lässt sich in WoW nicht löschen; wer ihn wegwirft, hat
     ihn beim nächsten Mal doppelt.
  7. KEINE WERKSVORGABE. Eine frische Vorlage bringt keinen der
     beiden Einträge mit -- sie stehen nur im Katalog.

Was dieser Lauf NICHT kann: Geheimwerte nachstellen, die wirklich
werfen. Geprüft wird, dass die Zweige nicht abbrechen.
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
local function laeuft(t, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then melde(t .. " wirft: " .. tostring(err)) end
    return ok
end
local function nahe(t, ist, soll, luft)
    if type(ist) ~= "number" or type(soll) ~= "number" then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
        return
    end
    if math.abs(ist - soll) > (luft or 1) then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end

local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.AusToc(WURZEL, TOC)

local function NeueWelt(zusatz)
    local w = {print = function() end, gruppe = 5, leben = 70,
        lebenMax = 100, name = "Nolaf", klasse = "PRIEST",
        kraftTyp = 0, kraftToken = "MANA", zeiger = {0, 0},
        keineVorlagen = KARG}
    for k, v in pairs(zusatz or {}) do w[k] = v end
    local SN, uN = Stube.Laden(WURZEL, DATEIEN, w)
    for _, f in ipairs(w.rahmen or {}) do
        if f._ereignisse and f._skripte and f._skripte.OnEvent then
            for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
                if f._ereignisse[e] then
                    pcall(f._skripte.OnEvent, f, e)
                end
            end
        end
    end
    return SN, w, uN
end

local S, welt, u = NeueWelt()

local I = S.rahmen.indikator
local V = S.kern.vorlage
local K = S.rahmen.knopf
local Sp = S.kern.speicher
local M = S.module.ressourcen

local BALKEN, PUNKTE = "ressourcen", "punkte"

-------------------------------------------------
-- 1. Angemeldet -- und zwar überall
--
-- VIER LISTEN müssen sich decken, und keine davon wird hier
-- abgeschrieben: I.ARTEN, V.FELDER.art.werte, die Quellenliste und
-- NUR_VORSCHAU. Eine Art, die nur in einer davon steht, fällt im
-- Spiel still durch -- der Designer zeigt sie und nichts entsteht,
-- oder sie entsteht und der Designer kennt sie nicht.
-------------------------------------------------
do
    local da = {}
    for _, a in ipairs(I.ARTEN) do da[a] = true end
    wahr("1 " .. BALKEN .. " fehlt in I.ARTEN", da[BALKEN])
    wahr("1 " .. PUNKTE .. " fehlt in I.ARTEN", da[PUNKTE])

    local feld
    for _, f in ipairs(V.FELDER) do
        if f.name == "art" then feld = f end
    end
    wahr("1 kein Feld art in V.FELDER", feld ~= nil)
    if feld then
        local dav = {}
        for _, a in ipairs(feld.werte) do dav[a] = true end
        wahr("1 " .. BALKEN .. " fehlt in V.FELDER.art", dav[BALKEN])
        wahr("1 " .. PUNKTE .. " fehlt in V.FELDER.art", dav[PUNKTE])
        -- BEIDE LISTEN GLEICH LANG UND ELEMENTWEISE GLEICH. Ohne
        -- diese Zeile wäre eine Art, die in der einen fehlt und in
        -- der anderen doppelt steht, nicht zu sehen.
        pruefe("1 I.ARTEN und V.FELDER.art sind nicht gleich lang",
            #I.ARTEN, #feld.werte)
        for i = 1, math.min(#I.ARTEN, #feld.werte) do
            pruefe("1 Art " .. i .. " weicht ab", I.ARTEN[i], feld.werte[i])
        end
    end

    -- Die zwei Quellen, und jede trägt GENAU ihre Art.
    for _, name in ipairs({BALKEN, PUNKTE}) do
        wahr("1 Quelle " .. name .. " ist nicht angemeldet",
            type(I.quellen) == "table" and I.quellen[name] ~= nil)
        wahr("1 Quelle " .. name .. " hat kein Beispiel",
            type(I.Beispiel(name)) == "string")
        for _, art in ipairs(I.ARTEN) do
            pruefe("1 " .. name .. " trägt " .. art,
                I.QuelleTraegt(name, art), art == name)
        end
    end
    -- GEGENRICHTUNG: eine alte Quelle trägt die neuen Arten NICHT.
    -- Ohne sie wäre die Schleife oben auch wahr, wenn jede Quelle
    -- alles truege.
    pruefe("1 fest trägt " .. BALKEN, I.QuelleTraegt("fest", BALKEN), false)
    pruefe("1 fest trägt " .. PUNKTE, I.QuelleTraegt("fest", PUNKTE), false)

    -- Beide bauen ihr Echtes im MODUL, nicht in Rahmen/Indikator.
    pruefe("1 " .. BALKEN .. " ist nicht NurVorschau",
        I.NurVorschau(BALKEN), true)
    pruefe("1 " .. PUNKTE .. " ist nicht NurVorschau",
        I.NurVorschau(PUNKTE), true)

    local modulDa = false
    for _, m in ipairs(K.module or {}) do
        if m.name == "ressourcenbalken" then modulDa = true end
    end
    wahr("1 das Modul ist bei Rahmen/Knopf nicht angemeldet", modulDa)

    -- UND DER ABSCHNITT IST WEG. Die Einstellung IST der Eintrag.
    pruefe("1 ressourcen ist wieder ein Bereich je Rahmen",
        Sp.Rahmenteil("gruppe", "ressourcen"), nil)
    wahr("1 das Modul hat wieder ein M.Einstellung",
        type(M.Einstellung) ~= "function")
    wahr("1 M.Eintraege fehlt", type(M.Eintraege) == "function")
end

-------------------------------------------------
-- 7. KEINE WERKSVORGABE (hier, weil die Vorlage gleich bestueckt
-- wird und die Frage danach nicht mehr zu stellen wäre)
-------------------------------------------------
for _, art in ipairs({BALKEN, PUNKTE}) do
    pruefe("7 " .. art .. " steht in der Werksvorgabe der Gruppe",
        #M.Eintraege("gruppe", art), 0)
    pruefe("7 " .. art .. " steht in der Werksvorgabe des Spielers",
        #M.Eintraege("spieler", art), 0)
end

-------------------------------------------------
-- 2. Ein Indikator wird zu einem Balken
-------------------------------------------------
local eintrag = V.Hinzufuegen("gruppe", {art = BALKEN,
    kennung = "probebalken", quelle = BALKEN,
    anker = "BOTTOMLEFT", x = 0, y = 0, breite = 0, hoehe = 4,
    ebene = "flaeche"})
wahr("2 der Probebalken kam nicht in die Vorlage",
    type(eintrag) == "table")
K.AlleAuffrischen("indikatoren")
S.kern.kampf.Nachholen()

local knopf = S.rahmen.gruppe.knoepfe[1]
wahr("2 kein Gruppenknopf", knopf ~= nil)

local function Balken(k, kennung)
    local satz = k and k.teile[BALKEN]
    if type(satz) ~= "table" then return nil end
    return satz[kennung]
end

local b = Balken(knopf, "probebalken")
wahr("2 kein Balken am Knopf", b ~= nil)
pruefe("2 der Balken ist kein StatusBar",
    b and b:GetObjectType(), "StatusBar")
pruefe("2 das Modul meldet nicht genau einen Eintrag",
    #M.Eintraege("gruppe", BALKEN), 1)

-- DIE TEXTUR KOMMT AUS DEM EINTRAG (0.76.0, Feld "wert"). Leer heisst
-- glatt, wie bisher; eine kachelnde wird gekachelt, und der Wechsel
-- zurueck nimmt die Kachelung wieder weg.
local KACHEL
for _, e in ipairs(S.kern.aussehen.BALKEN_EIGENE or {}) do
    if e.kachelt and not KACHEL then KACHEL = e.wert end
end
wahr("2 keine kachelnde eigene Textur", type(KACHEL) == "string")
if b then
    pruefe("2 ohne eigene Textur ist der Balken nicht glatt",
        b._balkenPfad, S.kern.aussehen.BALKEN_VORGABE)
    pruefe("2 die Textur ist nicht zu setzen",
        V.Setzen("gruppe", "probebalken", "wert", KACHEL), true)
    K.AlleAuffrischen("indikatoren")
    S.kern.kampf.Nachholen()
    pruefe("2 der Balken trägt die eingestellte Textur nicht",
        b._balkenPfad, KACHEL)
    pruefe("2 die kachelnde Textur wird gestreckt",
        b:GetStatusBarTexture()._horizTile, true)
    V.Setzen("gruppe", "probebalken", "wert", "")
    K.AlleAuffrischen("indikatoren")
    S.kern.kampf.Nachholen()
    pruefe("2 leer gibt nicht wieder die glatte Fläche",
        b._balkenPfad, S.kern.aussehen.BALKEN_VORGABE)
    pruefe("2 die Kachelung bleibt nach dem Wechsel stehen",
        b:GetStatusBarTexture()._horizTile, false)
end

-- EIN ZWEITER EINTRAG GIBT EINEN ZWEITEN BALKEN. Ohne diese Zeile
-- wäre "ein Satz je Kennung" nur behauptet: eine Tabelle mit genau
-- einem Platz sieht aus wie ein einzelner Rahmen.
do
    V.Hinzufuegen("gruppe", {art = BALKEN, kennung = "zweiter",
        quelle = BALKEN, anker = "TOPLEFT", x = 0, y = 0,
        breite = 0, hoehe = 6, ebene = "flaeche"})
    K.AlleAuffrischen("indikatoren")
    S.kern.kampf.Nachholen()
    local z = Balken(knopf, "zweiter")
    wahr("2 der zweite Eintrag gibt keinen zweiten Balken", z ~= nil)
    wahr("2 beide Einträge zeigen auf denselben Balken", z ~= b)
    nahe("2 der zweite Balken hat nicht seine eigene Höhe",
        z and z:GetHeight() or 0, 6)
end

-------------------------------------------------
-- 3. Die Maße kommen aus I.BalkenMasse
--
-- UND ZWAR DIESELBEN wie im Vorschauabbild. Geprüft wird nicht, dass
-- beide 100 breit sind -- das wäre auch wahr, wenn beide dieselbe
-- falsche Zahl hätten --, sondern dass der Balken am Knopf GENAU
-- das misst, was I.BalkenMasse für denselben Eintrag sagt.
-------------------------------------------------
if b and eintrag then
    local sollB, sollH = I.BalkenMasse(eintrag, knopf)
    nahe("3 die Breite des Balkens folgt nicht I.BalkenMasse",
        b:GetWidth(), sollB)
    nahe("3 die Höhe des Balkens folgt nicht I.BalkenMasse",
        b:GetHeight(), sollH)

    -- INSTRUMENTBELEG: Breite 0 heißt "so breit wie der Knopf".
    -- Ohne ihn sagt der Vergleich oben nichts -- zwei Nullen sind
    -- auch gleich.
    nahe("3 Breite 0 gibt nicht die Knopfbreite", sollB, knopf:GetWidth())
    pruefe("3 Höhe 4 wurde nicht übernommen", sollH, 4)

    -- UND HÖHE 0 IST NICHT DIE KNOPFHOEHE -- dieselbe Regel wie beim
    -- Faehigkeitenbalken, weil es dieselbe Funktion ist.
    local _, ohneHoehe = I.BalkenMasse({breite = 0, hoehe = 0}, knopf)
    pruefe("3 Höhe 0 gibt die Vorgabehoehe eines Balkens nicht",
        ohneHoehe, I.BALKEN_HOEHE)

    -- DER ANKER KOMMT AUS DEM EINTRAG, und der Bezug ist der KNOPF
    -- und nicht das Elternteil: die Ebene sagt, worauf der Balken
    -- liegt, nicht wogegen er gemessen wird.
    local punkt, bezug = b:GetPoint(1)
    pruefe("3 der Balken hängt nicht am Anker des Eintrags",
        punkt, "BOTTOMLEFT")
    pruefe("3 der Balken misst nicht gegen den Knopf", bezug, knopf)

    -- UND EINE GEAENDERTE HÖHE KOMMT AN. Dazwischen liegt
    -- Aufbauen/BalkenGeometrie, und ein vergessener Aufruf dort
    -- wäre oben nicht zu sehen.
    V.Setzen("gruppe", "probebalken", "hoehe", 9)
    K.AlleAuffrischen("indikatoren")
    S.kern.kampf.Nachholen()
    nahe("3 eine geaenderte Höhe kommt nicht am Balken an",
        b:GetHeight(), 9)
    V.Setzen("gruppe", "probebalken", "hoehe", 4)
    K.AlleAuffrischen("indikatoren")
    S.kern.kampf.Nachholen()

    -- 3b (0.94.0) SENKRECHT: der Primärbalken füllt von unten.
    pruefe("3b INSTRUMENT: der Balken füllt schon senkrecht",
        b:GetOrientation(), "HORIZONTAL")
    pruefe("3b senkrecht lässt sich nicht setzen",
        V.Setzen("gruppe", "probebalken", "senkrecht", true), true)
    K.AlleAuffrischen("indikatoren")
    S.kern.kampf.Nachholen()
    pruefe("3b der Balken füllt nicht senkrecht", b:GetOrientation(), "VERTICAL")
    V.Setzen("gruppe", "probebalken", "senkrecht", false)
    K.AlleAuffrischen("indikatoren")
    S.kern.kampf.Nachholen()
    pruefe("3b zurück füllt der Balken nicht waagerecht",
        b:GetOrientation(), "HORIZONTAL")

    -- 3c (0.94.0) DER UMZUG: "punkteSenkrecht" heißt "senkrecht". Der
    -- alte Schlüssel verschwindet, ein false legt nichts an.
    do
        local liste = {{kennung = "a", punkteSenkrecht = true},
                       {kennung = "b", punkteSenkrecht = false},
                       {kennung = "c", senkrecht = true}}
        V.Richten(liste)
        pruefe("3c der alte Haken ist nicht umgezogen", liste[1].senkrecht, true)
        pruefe("3c der alte Schlüssel steht noch da",
            liste[1].punkteSenkrecht, nil)
        pruefe("3c ein altes false hat etwas angelegt", liste[2].senkrecht, nil)
        pruefe("3c ein altes false steht noch da", liste[2].punkteSenkrecht, nil)
        pruefe("3c ein neuer Eintrag hat sich geändert", liste[3].senkrecht, true)
    end
end

-------------------------------------------------
-- 4. Die Punkteleiste -- nur auf Einzelrahmen
--
-- DERSELBE EINTRAG IN ZWEI VORLAGEN, und nur Sp.IstEinzel
-- unterscheidet sie. Bis 0.52.1 kam die Leiste aus einer
-- Werksvorgabe; "keine am Gruppenknopf" konnte also auch heissen
-- "gar keine angelegt".
-------------------------------------------------
do
    local felder = {art = PUNKTE, kennung = "probepunkte",
        quelle = PUNKTE, anker = "BOTTOMLEFT", x = 0, y = 4,
        breite = 0, hoehe = 6, abstand = 2, ebene = "flaeche"}
    local eP = {}
    for k2, v2 in pairs(felder) do eP[k2] = v2 end
    V.Hinzufuegen("gruppe", eP)
    local eS = {}
    for k2, v2 in pairs(felder) do eS[k2] = v2 end
    V.Hinzufuegen("spieler", eS)

    -- Kombopunkte (Typ 4): erst damit legt LeisteEinrichten Punkte an.
    welt.kraftMax = {[0] = 100, [4] = 5}
    -- Combopunkte zeigt nur, wer sie braucht (0.94.3): ein Schurke.
    local klasseVorCombo = welt.klasse
    welt.klasse = "ROGUE"
    K.AlleAuffrischen("indikatoren")
    S.kern.kampf.Nachholen()

    local function Leiste(k)
        local satz = k and k.teile[PUNKTE]
        if type(satz) ~= "table" then return nil end
        return satz["probepunkte"]
    end

    local E = S.rahmen.charakter
    local kS = E and E.rahmen["spieler"] and E.rahmen["spieler"].knopf
    wahr("4 kein Spielerknopf", kS ~= nil)
    if kS then
        laeuft("4 Punkte einrichten", K.Auffrischen, kS, "ressource")
        laeuft("4 Punkte nach den Indikatoren", K.Auffrischen,
            kS, "indikatoren")
    end

    local lS = Leiste(kS)
    wahr("4 keine Punkteleiste am Spielerknopf", lS ~= nil)
    pruefe("4 die Punkteleiste zählt nicht fünf Punkte",
        lS and lS.anzahl, 5)

    -- UND DER GRUPPENKNOPF HAT KEINE, obwohl der Eintrag da ist.
    -- knopf.teile.punkte ist ein SATZ und wird für jeden Knopf
    -- angelegt -- gefragt wird, ob etwas DARIN steht.
    pruefe("4 der Gruppenknopf hat doch eine Punkteleiste",
        next(knopf.teile[PUNKTE] or {}), nil)
    -- GEGENPROBE: der Eintrag steht wirklich auch in der
    -- Gruppenvorlage. Ohne sie wäre die Zeile oben auch grün,
    -- wenn gar kein Eintrag da wäre.
    pruefe("4 der Gruppe fehlt der Punkteeintrag",
        #M.Eintraege("gruppe", PUNKTE), 1)

    -- DIE VERTEILUNG KOMMT AUS I.PunkteMasse, und zwar für DIESE
    -- Punktzahl. Dieselbe Funktion verteilt die Kästchen des
    -- Abbilds; zwei Rechnungen liessen den Griff danebenliegen.
    if lS and lS.anzahl == 5 and kS then
        local e4 = M.Eintraege("spieler", PUNKTE)[1]
        local einzeln, hoehe, breite = I.PunkteMasse(e4, kS, lS.anzahl)
        nahe("4 die Leiste folgt nicht I.PunkteMasse (Breite)",
            lS:GetWidth(), breite)
        nahe("4 die Leiste folgt nicht I.PunkteMasse (Höhe)",
            lS:GetHeight(), hoehe)
        -- JEDER PUNKT TRAEGT DIE TEXTUR DES EINTRAGS (0.76.0).
        if KACHEL and type(e4) == "table" then
            V.Setzen("spieler", e4.kennung, "wert", KACHEL)
            K.AlleAuffrischen("indikatoren")
            S.kern.kampf.Nachholen()
            for i = 1, lS.anzahl do
                pruefe("4 Punkt " .. i .. " trägt die Textur nicht",
                    lS.punkte[i] and lS.punkte[i]._balkenPfad, KACHEL)
            end
            V.Setzen("spieler", e4.kennung, "wert", "")
            K.AlleAuffrischen("indikatoren")
            S.kern.kampf.Nachholen()
            pruefe("4 leer gibt den Punkten nicht die glatte Fläche",
                lS.punkte[1] and lS.punkte[1]._balkenPfad,
                S.kern.aussehen.BALKEN_VORGABE)
        end
        local p1 = lS.punkte[1]
        nahe("4 ein Punkt folgt nicht I.PunkteMasse",
            p1 and p1:GetWidth() or 0, einzeln)
        -- INSTRUMENTBELEG: fünf Punkte und vier Abstaende von 2
        -- füllen die Knopfbreite. Ohne ihn sagt der Vergleich
        -- nichts -- zwei falsche Zahlen sind auch gleich.
        nahe("4 fünf Punkte und vier Abstaende füllen die Breite nicht",
            5 * einzeln + 4 * 2, breite)

        -- UND EIN GROESSERER ABSTAND MACHT DIE PUNKTE SCHMALER.
        -- Das ist die einzige Zeile, die den Regler der neunten Art
        -- wirklich misst.
        V.Setzen("spieler", "probepunkte", "abstand", 6)
        K.AlleAuffrischen("indikatoren")
        S.kern.kampf.Nachholen()
        laeuft("4 Punkte nach dem Abstand", K.Auffrischen, kS, "ressource")
        local p1b = lS.punkte[1]
        wahr("4 ein groesserer Abstand macht die Punkte nicht schmaler",
            p1b and p1b:GetWidth() < einzeln)
        V.Setzen("spieler", "probepunkte", "abstand", 2)
        K.AlleAuffrischen("indikatoren")
        S.kern.kampf.Nachholen()

        -- UND DER EINTRAG WIRD WIRKLICH NACHGEZOGEN, nicht nur
        -- derselbe weitergereicht. V.Setzen ändert die Tabelle an
        -- Ort und Stelle -- eine Leiste, die den Eintrag von gestern
        -- hält, sähe oben genauso aus. Darum hier eine NEUE
        -- Tabelle unter derselben Kennung, wie sie ein eingespieltes
        -- Profil mitbraechte.
        V.Entfernen("spieler", "probepunkte")
        V.Hinzufuegen("spieler", {art = PUNKTE, kennung = "probepunkte",
            quelle = PUNKTE, anker = "BOTTOMLEFT", x = 0, y = 4,
            breite = 0, hoehe = 6, abstand = 9, ebene = "flaeche"})
        K.AlleAuffrischen("indikatoren")
        S.kern.kampf.Nachholen()
        laeuft("4 Punkte nach dem neuen Eintrag", K.Auffrischen,
            kS, "ressource")
        local p1c = lS.punkte[1]
        wahr("4 ein neuer Eintrag kommt an der Leiste nicht an",
            p1c and p1c:GetWidth() < einzeln)
    end

    welt.kraftMax = nil

    welt.klasse = klasseVorCombo or welt.klasse
end

-------------------------------------------------
-- 5. Das Abbild in der Designer-Vorschau
--
-- Für BEIDE Arten, und gemessen gegen DIESELBEN Funktionen wie der
-- echte Balken. Was hier auseinanderliefe, liefe im Designer
-- auseinander.
-------------------------------------------------
do
    local halter = u.CreateFrame("Frame", nil, u.UIParent)
    S.kern.pixel.Groesse(halter, 60, 20)

    local e5 = {art = BALKEN, kennung = "vorschau", quelle = BALKEN,
        anker = "BOTTOMLEFT", x = 0, y = 0, breite = 0, hoehe = 4,
        ebene = "flaeche", an = true}
    local teil = I.Vorschau(halter, e5, halter, "gruppe")
    wahr("5 kein Abbild für " .. BALKEN, teil ~= nil)
    if teil then
        local sollB, sollH = I.BalkenMasse(e5, halter)
        nahe("5 das Abbild folgt nicht I.BalkenMasse (Breite)",
            teil.region:GetWidth(), sollB)
        nahe("5 das Abbild folgt nicht I.BalkenMasse (Höhe)",
            teil.region:GetHeight(), sollH)
        wahr("5 dem Abbild fehlt der Grund", teil.grund ~= nil)
        wahr("5 dem Abbild fehlt die Füllung", teil.fuellung ~= nil)
        -- KEIN SYMBOLPLATZ: eine Ressource hat kein Zaubersymbol.
        -- Das ist der Unterschied zum Faehigkeitenbalken, und er
        -- steht nur hier.
        pruefe("5 das Abbild hat einen Symbolplatz", teil.symbol, nil)
        if teil.fuellung then
            wahr("5 die Füllung wird nicht gezeigt",
                teil.fuellung:IsShown())
            -- SEIT 0.64.0 VOLL, vorher "schmaler als der Balken" --
            -- die Begründung steht bei 4 in lebensbalken_dry.
            nahe("5 die Füllung füllt den Balken nicht ganz",
                teil.fuellung:GetWidth(), sollB)
        end
        I.Loesen(teil)
        if teil.fuellung then
            wahr("5 die Füllung bleibt nach dem Lösen stehen",
                not teil.fuellung:IsShown())
        end
    end

    local e5p = {art = PUNKTE, kennung = "vorschaup", quelle = PUNKTE,
        anker = "BOTTOMLEFT", x = 0, y = 4, breite = 0, hoehe = 6,
        abstand = 2, ebene = "flaeche", an = true}
    local teilP = I.Vorschau(halter, e5p, halter, "gruppe")
    wahr("5 kein Abbild für " .. PUNKTE, teilP ~= nil)
    if teilP then
        local einzeln, hoehe, breite =
            I.PunkteMasse(e5p, halter, I.VORSCHAU_PUNKTE)
        nahe("5 das Punkteabbild folgt nicht I.PunkteMasse (Breite)",
            teilP.region:GetWidth(), breite)
        nahe("5 das Punkteabbild folgt nicht I.PunkteMasse (Höhe)",
            teilP.region:GetHeight(), hoehe)
        -- DIE ZAHL STEHT HIER EINZELN und wird nicht aus dem
        -- Pruefling geholt: eine Prüfung, die ihre Erwartung aus
        -- dem misst, was sie prüft, ist immer grün. Fünf, weil
        -- fünf die häufigste Zahl ist (Combopunkte, Heilige Kraft,
        -- Chi) -- die Begründung steht in Rahmen/Indikator.lua.
        pruefe("5 VORSCHAU_PUNKTE ist nicht fünf", I.VORSCHAU_PUNKTE, 5)
        local vorrat = teilP.kaestchen or {}
        pruefe("5 das Punkteabbild zeigt nicht fünf Kästchen",
            #vorrat, 5)
        if vorrat[1] then
            nahe("5 ein Kästchen folgt nicht I.PunkteMasse",
                vorrat[1]:GetWidth(), einzeln)
            wahr("5 ein Kästchen wird nicht gezeigt", vorrat[1]:IsShown())
        end
        I.Loesen(teilP)
        if vorrat[1] then
            wahr("5 ein Kästchen bleibt nach dem Lösen stehen",
                not vorrat[1]:IsShown())
        end
    end
end

-------------------------------------------------
-- 9. DIE EINHEITENFARBE -- JE BALKEN UND FUER DIE GANZE LEISTE
--    (0.55.0)
--
-- Seit 0.55.0 lesen beide Ressourcenarten klassenfarbe und
-- reaktionsfarbe, über dieselbe Weiche I.BalkenFarbe wie Lebens- und
-- Faehigkeitenbalken. Was sie hergibt, ERSETZT die Kraftartfarbe;
-- gibt sie nichts, bleibt es bei ihr. Ein Balken hat genau EINEN
-- Farbton, es gibt also keinen zweiten Zustand, den er noch
-- unterscheiden müsste -- verloren geht allein "welche Kraftart",
-- und genau die gibt der Nutzer mit dem Haken her.
--
-- DREI BEHAUPTUNGEN, und jede für sich:
--
--   a) JE BALKEN GEFRAGT UND NICHT EINMAL JE KNOPF. Ein Knopf kann
--      mehrere Einträge dieser Art tragen (ein Satz je Kennung), und
--      die Haken stehen im EINTRAG. Einmal vor der Schleife gefragt,
--      hätte der erste Eintrag die Farbe ALLER Balken des Knopfes
--      bestimmt -- und das fiele im Spiel erst auf, wenn jemand zwei
--      Balken anlegt. Gemessen wird darum mit zwei Einträgen am
--      SELBEN Knopf, von denen genau einer den Haken trägt.
--   b) DIE PUNKTELEISTE ALS GANZES. Sie fragt EINMAL und gibt die
--      Farbe allen Punkten -- sie ist ein Bedienelement und nicht
--      fünf. Und sie fragt mit "player" fest, weil es sie nur auf
--      Einzelrahmen gibt.
--   c) OHNE HAKEN BLEIBT DIE KRAFTARTFARBE. Die Gegenrichtung zu
--      beiden -- ohne sie wäre jede Zeile oben auch grün, wenn
--      immer eingefärbt würde.
--
-- DIE KRAFTARTFARBE WIRD GEMESSEN UND NICHT HINGESCHRIEBEN: welchen
-- Ton PowerBarColor für diesen Token hält, ist eine Auskunft des
-- Clients. Abgeschrieben wäre sie eine zweite Wahrheit, die beim
-- nächsten Attrappenwechsel still falsch wird.
--
-- DIE DREI GESINNUNGS-APIS UND DER ENGERE UnitClassBase STEHEN HIER
-- wie in reaktion_dry: die Stube kennt UnitSelectionColor nicht, und
-- sie gibt welt.klasse für JEDE Einheit heraus -- ohne den Riegel
-- wäre "ein NPC hat keine Klasse" nicht herstellbar.
-------------------------------------------------
do
    local knopf2 = S.rahmen.gruppe.knoepfe[2]
    local tok1 = knopf.zustand and knopf.zustand.charakter
    local tok2 = knopf2 and knopf2.zustand and knopf2.zustand.charakter
    wahr("9 die zwei Gruppenknöpfe zeigen dieselbe Einheit",
        type(tok1) == "string" and type(tok2) == "string" and tok1 ~= tok2)

    local NPC = {}
    if tok2 then NPC[tok2] = true end
    local echteKlasse = u.UnitClassBase
    u.UnitClassBase = function(einheit)
        if NPC[einheit] then return nil end      -- ein NPC hat keine Klasse
        return echteKlasse(einheit)
    end
    local rufe = 0
    u.UnitSelectionColor = function()
        rufe = rufe + 1
        local f = welt.auswahlfarbe or {0.9, 0.9, 0.1, 1}
        return f[1], f[2], f[3], f[4]
    end
    u.UnitIsFriend = function() return welt.freund and true or false end
    u.UnitDetailedThreatSituation = function()
        if welt.keineBedrohung then return end
        return welt.tankt, welt.status, 100, 100, 1000
    end
    welt.freund = true
    welt.keineBedrohung = true
    local GRUEN = {0.10, 0.80, 0.20, 1}
    welt.auswahlfarbe = GRUEN

    local merkKlasse = welt.klasse
    welt.klasse = "SHAMAN"
    local kf = u.RAID_CLASS_COLORS and u.RAID_CLASS_COLORS["SHAMAN"]
    wahr("9 die Stube kennt die Klassenfarbe des Schamanen nicht",
        type(kf) == "table")

    local function Frisch()
        K.AlleAuffrischen("indikatoren")
        S.kern.kampf.Nachholen()
    end

    -- Vor jedem Durchgang geleert: ohne das misst der nächste
    -- Vergleich die Farbe des vorigen, sobald ein Zweig nicht mehr
    -- färbt.
    local function Leeren()
        for _, k in ipairs({knopf, knopf2}) do
            for _, kn in ipairs({"probebalken", "zweiter"}) do
                local bal = Balken(k, kn)
                if bal then bal._balkenFarbe = nil end
            end
        end
    end
    local function Ton(k, kennung)
        local bal = Balken(k, kennung)
        return bal and bal._balkenFarbe
    end
    local function Ist(t, k, kennung, r, g, b3)
        local f = Ton(k, kennung)
        if type(f) ~= "table" then
            melde(t .. ": am Balken steht keine Farbe")
            return
        end
        if math.abs(f[1] - r) > 0.001 or math.abs(f[2] - g) > 0.001
            or math.abs(f[3] - b3) > 0.001 then
            melde(string.format("%s -> %.3f/%.3f/%.3f,"
                .. " erwartet %.3f/%.3f/%.3f", t,
                f[1], f[2], f[3], r, g, b3))
        end
    end

    local function Aus(kennung)
        V.Setzen("gruppe", kennung, "klassenfarbe", false)
        V.Setzen("gruppe", kennung, "reaktionsfarbe", false)
    end
    pruefe("9 klassenfarbe lässt sich am Ressourcenbalken nicht setzen",
        V.Setzen("gruppe", "probebalken", "klassenfarbe", false), true)
    pruefe("9 reaktionsfarbe lässt sich am Ressourcenbalken nicht setzen",
        V.Setzen("gruppe", "probebalken", "reaktionsfarbe", false), true)
    Aus("probebalken")
    Aus("zweiter")

    -- c) ZUERST DIE KRAFTARTFARBE, und zwar gemessen. Sie ist der
    -- Maßstab für alles darunter.
    Leeren()
    rufe = 0
    Frisch()
    local kraft = Ton(knopf, "probebalken")
    wahr("9c ohne Haken bekommt der Balken gar keine Farbe",
        type(kraft) == "table")
    pruefe("9c UnitSelectionColor wird ohne Haken trotzdem gerufen",
        rufe, 0)
    if type(kraft) ~= "table" or type(kf) ~= "table" then
        melde("9 ohne Kraftartfarbe oder Klassenfarbe sagt dieser"
            .. " Abschnitt nichts")
    else
        -- INSTRUMENTBELEG: Kraftartfarbe, Klassenfarbe und
        -- Gesinnungsfarbe sind wirklich drei. Ohne ihn misst kein
        -- Vergleich darunter etwas.
        wahr("9 Kraftartfarbe und Klassenfarbe sind nicht zu"
            .. " unterscheiden",
            math.abs(kraft[1] - kf.r) > 0.05
            or math.abs(kraft[2] - kf.g) > 0.05
            or math.abs(kraft[3] - kf.b) > 0.05)
        wahr("9 Kraftartfarbe und Gesinnungsfarbe sind nicht zu"
            .. " unterscheiden",
            math.abs(kraft[1] - GRUEN[1]) > 0.05
            or math.abs(kraft[2] - GRUEN[2]) > 0.05
            or math.abs(kraft[3] - GRUEN[3]) > 0.05)

        -- UND DER ZWEITE BALKEN TRAEGT SIE AUCH. Ohne diese Zeile
        -- wäre a) unten auch grün, wenn der zweite Balken gar keine
        -- Farbe bekäme.
        Ist("9c der zweite Balken bekommt nicht die Kraftartfarbe",
            knopf, "zweiter", kraft[1], kraft[2], kraft[3])

        -- a) JE BALKEN: der Haken NUR am ersten Eintrag.
        V.Setzen("gruppe", "probebalken", "klassenfarbe", true)
        Leeren()
        Frisch()
        Ist("9a die Klassenfarbe kommt am Balken mit Haken nicht an",
            knopf, "probebalken", kf.r, kf.g, kf.b)
        Ist("9a DER HAKEN DES EINEN EINTRAGS FAERBT AUCH DEN ANDEREN"
            .. " -- dann wird einmal je KNOPF gefragt",
            knopf, "zweiter", kraft[1], kraft[2], kraft[3])

        -- UND UMGEKEHRT, damit nicht "der erste gewinnt immer"
        -- gemessen wird: der Haken wandert auf den ZWEITEN Eintrag.
        Aus("probebalken")
        V.Setzen("gruppe", "zweiter", "klassenfarbe", true)
        Leeren()
        Frisch()
        Ist("9a der Haken am zweiten Eintrag wirkt nicht",
            knopf, "zweiter", kf.r, kf.g, kf.b)
        Ist("9a der Haken am zweiten Eintrag färbt den ersten mit",
            knopf, "probebalken", kraft[1], kraft[2], kraft[3])
        Aus("zweiter")

        -- OHNE KLASSE GREIFT DIE REAKTIONSFARBE, und der Haken
        -- "Klassenfarbe" allein tut dort nichts.
        V.Setzen("gruppe", "probebalken", "klassenfarbe", true)
        Leeren()
        Frisch()
        Ist("9 ohne Klasse wird trotzdem klassenfarben gemalt",
            knopf2, "probebalken", kraft[1], kraft[2], kraft[3])
        V.Setzen("gruppe", "probebalken", "reaktionsfarbe", true)
        Leeren()
        Frisch()
        Ist("9 OHNE KLASSE GREIFT DIE REAKTIONSFARBE NICHT",
            knopf2, "probebalken", GRUEN[1], GRUEN[2], GRUEN[3])
        -- UND MIT BEIDEN HAKEN GEWINNT DIE KLASSE -- derselbe
        -- Eintrag, ein Durchgang, zwei Einheiten.
        Ist("9 MIT BEIDEN HAKEN GEWINNT DIE GESINNUNG",
            knopf, "probebalken", kf.r, kf.g, kf.b)
        Aus("probebalken")

        -- UND ZURUECK: ohne Haken wieder die Kraftartfarbe.
        Leeren()
        Frisch()
        Ist("9c die Haken lassen sich nicht mehr abschalten",
            knopf, "probebalken", kraft[1], kraft[2], kraft[3])

        -- UND DER WEG GEHT UEBER I.BalkenFarbe: die Weiche wird
        -- weggenommen, und dann bleibt es bei der Kraftartfarbe.
        local echt = I.BalkenFarbe
        I.BalkenFarbe = function() return nil end
        V.Setzen("gruppe", "probebalken", "klassenfarbe", true)
        Leeren()
        Frisch()
        Ist("9 DER BALKEN FAERBT AN I.BalkenFarbe VORBEI",
            knopf, "probebalken", kraft[1], kraft[2], kraft[3])
        I.BalkenFarbe = echt
        Aus("probebalken")
        Frisch()
    end

    -- b) DIE PUNKTELEISTE ALS GANZES.
    --
    -- Sie fragt EINMAL und gibt die Farbe allen Punkten. Gemessen
    -- wird an JEDEM Punkt, nicht am ersten: eine Schleife, die nur
    -- den ersten einfaerbte, wäre an einer Behauptung über punkte[1]
    -- vorbeigelaufen.
    do
        local E = S.rahmen.charakter
        local kS = E and E.rahmen["spieler"] and E.rahmen["spieler"].knopf
        wahr("9b kein Spielerknopf", kS ~= nil)
        welt.kraftMax = {[0] = 100, [4] = 5}
        -- Combopunkte zeigt nur, wer sie braucht (0.94.3): hier ein
        -- Druide mit Energie. NICHT der Schurke -- seine Klassenfarbe
        -- ist die Farbe der Combopunkte, und 9b muss beide
        -- unterscheiden können. Die Klassenfarbe, gegen die unten
        -- gemessen wird, ist damit die des Druiden.
        local klasseVorCombo = welt.klasse
        welt.klasse = "DRUID"
        welt.kraftTyp = 3
        local kf = u.RAID_CLASS_COLORS and u.RAID_CLASS_COLORS["DRUID"]
        local function FrischP()
            K.AlleAuffrischen("indikatoren")
            S.kern.kampf.Nachholen()
            if kS then
                laeuft("9b Punkte einrichten", K.Auffrischen, kS, "ressource")
            end
        end
        FrischP()
        local satzP = kS and kS.teile[PUNKTE]
        local lS = type(satzP) == "table" and satzP["probepunkte"] or nil
        wahr("9b keine Punkteleiste am Spielerknopf", lS ~= nil)
        pruefe("9b die Punkteleiste zählt nicht fünf Punkte",
            lS and lS.anzahl, 5)

        if lS and lS.anzahl == 5 then
            local function Punkte()
                local t = {}
                for i = 1, lS.anzahl do
                    local p = lS.punkte[i]
                    if p then p._balkenFarbe = nil end
                    t[i] = p
                end
                return t
            end
            local function AllePunkte(t, r, g, b3)
                for i = 1, lS.anzahl do
                    local p = lS.punkte[i]
                    local f = p and p._balkenFarbe
                    if type(f) ~= "table" then
                        melde(t .. ": Punkt " .. i .. " ohne Farbe")
                    elseif math.abs(f[1] - r) > 0.001
                        or math.abs(f[2] - g) > 0.001
                        or math.abs(f[3] - b3) > 0.001 then
                        melde(string.format("%s: Punkt %d ->"
                            .. " %.3f/%.3f/%.3f, erwartet %.3f/%.3f/%.3f",
                            t, i, f[1], f[2], f[3], r, g, b3))
                    end
                end
            end

            V.Setzen("spieler", "probepunkte", "klassenfarbe", false)
            V.Setzen("spieler", "probepunkte", "reaktionsfarbe", false)
            Punkte()
            FrischP()
            local pk = lS.punkte[1] and lS.punkte[1]._balkenFarbe
            wahr("9b ohne Haken bekommen die Punkte keine Farbe",
                type(pk) == "table")
            if type(pk) == "table" and type(kf) == "table" then
                -- INSTRUMENTBELEG: die Punktfarbe ist nicht die
                -- Klassenfarbe. Sonst sagt die Zeile darunter nichts.
                wahr("9b Punktfarbe und Klassenfarbe sind nicht zu"
                    .. " unterscheiden",
                    math.abs(pk[1] - kf.r) > 0.05
                    or math.abs(pk[2] - kf.g) > 0.05
                    or math.abs(pk[3] - kf.b) > 0.05)
                AllePunkte("9b ohne Haken nicht die Punktfarbe",
                    pk[1], pk[2], pk[3])

                pruefe("9b klassenfarbe lässt sich an den Punkten"
                    .. " nicht setzen",
                    V.Setzen("spieler", "probepunkte", "klassenfarbe",
                        true), true)
                Punkte()
                FrischP()
                AllePunkte("9b DIE KLASSENFARBE ERREICHT DIE PUNKTE"
                    .. " NICHT", kf.r, kf.g, kf.b)

                -- UND ZURUECK. Ohne diese Zeilen wäre "der Haken
                -- wirkt" auch grün, wenn immer klassenfarben gemalt
                -- würde.
                V.Setzen("spieler", "probepunkte", "klassenfarbe", false)
                Punkte()
                FrischP()
                AllePunkte("9b der Haken lässt sich nicht abschalten",
                    pk[1], pk[2], pk[3])

                -- 9c (0.92.0) DIE EIGENE FARBE. Erst der Haken schaltet
                -- sie ein; die Klassenfarbe geht ihr vor; und ohne
                -- Haken färbt wieder der Ressourcentyp.
                V.Setzen("spieler", "probepunkte", "farbe", {0.9, 0.2, 0.7, 1})
                Punkte()
                FrischP()
                AllePunkte("9c die Farbe wirkt OHNE den Haken",
                    pk[1], pk[2], pk[3])
                pruefe("9c eigenfarbe lässt sich nicht setzen",
                    V.Setzen("spieler", "probepunkte", "eigenfarbe", true), true)
                Punkte()
                FrischP()
                AllePunkte("9c DIE EIGENE FARBE ERREICHT DIE PUNKTE NICHT",
                    0.9, 0.2, 0.7)
                V.Setzen("spieler", "probepunkte", "klassenfarbe", true)
                Punkte()
                FrischP()
                AllePunkte("9c die Klassenfarbe geht der eigenen nicht vor",
                    kf.r, kf.g, kf.b)
                V.Setzen("spieler", "probepunkte", "klassenfarbe", false)
                V.Setzen("spieler", "probepunkte", "eigenfarbe", false)
                Punkte()
                FrischP()
                AllePunkte("9c die eigene Farbe lässt sich nicht abschalten",
                    pk[1], pk[2], pk[3])

                -- 9d (0.92.0) RUNDE PUNKTE: ein Kreis mit der kleineren
                -- Kante als Durchmesser, EINE Maske an Grund und
                -- Füllung, und nach dem Abschalten ist beides wieder weg.
                local A9 = S.kern.aussehen
                local p1 = lS.punkte[1]
                local bVor, hVor = p1:GetWidth(), p1:GetHeight()
                wahr("9d INSTRUMENT: der Punkt ist schon quadratisch",
                    math.abs(bVor - hVor) > 0.5)
                pruefe("9d punkteRund lässt sich nicht setzen",
                    V.Setzen("spieler", "probepunkte", "punkteRund", true), true)
                Punkte()
                FrischP()
                Punkte()
                FrischP()
                if A9.KannRunden() then
                    for i = 1, lS.anzahl do
                        local p = lS.punkte[i]
                        local d = math.min(bVor, hVor)
                        if math.abs(p:GetWidth() - d) > 0.5
                            or math.abs(p:GetHeight() - d) > 0.5 then
                            melde("9d Punkt " .. i .. " ist kein Kreis: "
                                .. p:GetWidth() .. " x " .. p:GetHeight())
                        end
                        -- Am Punkt hängt schon die Maske des KNOPFES
                        -- (seine runden Ecken); der Kreis kommt dazu.
                        local function Kreis(tex)
                            local n, m = 0, nil
                            for _, v in ipairs(tex._masken or {}) do
                                if v:GetTexture() == A9.KREIS_DATEI then
                                    n, m = n + 1, v
                                end
                            end
                            return n, m
                        end
                        local gn, gm = Kreis(p.sanaGrund)
                        local fn, fm = Kreis(p:GetStatusBarTexture())
                        pruefe("9d Punkt " .. i .. ": Kreismasken am Grund", gn, 1)
                        pruefe("9d Punkt " .. i .. ": Kreismasken an der Füllung", fn, 1)
                        pruefe("9d Punkt " .. i .. ": zwei verschiedene Masken",
                            gm, fm)
                        pruefe("9d Punkt " .. i .. ": Maske doppelt angehängt",
                            (p.sanaGrund._doppelt or 0)
                            + (p:GetStatusBarTexture()._doppelt or 0), 0)
                    end
                    -- Die Plätze bleiben, wo sie waren: der zweite
                    -- Punkt sitzt einen Platz weiter, nicht einen
                    -- Durchmesser.
                    V.Setzen("spieler", "probepunkte", "punkteRund", false)
                    Punkte()
                    FrischP()
                    local function Kreise(tex)
                        local n = 0
                        for _, v in ipairs(tex._masken or {}) do
                            if v:GetTexture() == A9.KREIS_DATEI then n = n + 1 end
                        end
                        return n
                    end
                    pruefe("9d nach dem Abschalten noch ein Kreis am Grund",
                        Kreise(p1.sanaGrund), 0)
                    pruefe("9d nach dem Abschalten noch ein Kreis an der Füllung",
                        Kreise(p1:GetStatusBarTexture()), 0)
                    wahr("9d nach dem Abschalten nicht wieder so breit",
                        math.abs(p1:GetWidth() - bVor) < 0.5)
                else
                    V.Setzen("spieler", "probepunkte", "punkteRund", false)
                    Punkte()
                    FrischP()
                end

                -- 9f (0.93.0) RUNDE PUNKTE RÜCKEN MIT DEM ABSTAND
                -- ZUSAMMEN: der Schritt ist Durchmesser plus Abstand,
                -- und die Leiste ist so breit wie ihre Kreise.
                local function Links(p) return p._punkte[1][4] end
                local function Unten(p) return p._punkte[1][5] end
                V.Setzen("spieler", "probepunkte", "punkteRund", true)
                V.Setzen("spieler", "probepunkte", "abstand", 1)
                Punkte()
                FrischP()
                local d9 = lS.punkte[1]:GetWidth()
                nahe("9f der Schritt runder Punkte ist nicht d + Abstand",
                    Links(lS.punkte[2]) - Links(lS.punkte[1]), d9 + 1)
                nahe("9f die Leiste ist nicht so breit wie ihre Kreise",
                    lS:GetWidth(), lS.anzahl * d9 + (lS.anzahl - 1) * 1)
                V.Setzen("spieler", "probepunkte", "abstand", 0)
                Punkte()
                FrischP()
                nahe("9f mit Abstand 0 berühren sich die Kreise nicht",
                    Links(lS.punkte[2]) - Links(lS.punkte[1]), d9)
                V.Setzen("spieler", "probepunkte", "punkteRund", false)
                V.Setzen("spieler", "probepunkte", "abstand", 2)
                Punkte()
                FrischP()

                -- 9g (0.93.0) SENKRECHT: ein Stapel. Die Leiste ist so
                -- breit wie vorher hoch, die Punkte stehen
                -- übereinander, der erste unten, und füllen senkrecht.
                local bW, hW = lS:GetWidth(), lS:GetHeight()
                local pW = lS.punkte[1]:GetWidth()
                pruefe("9g INSTRUMENT: waagerecht füllt nicht waagerecht",
                    lS.punkte[1]:GetOrientation(), "HORIZONTAL")
                pruefe("9g senkrecht lässt sich nicht setzen",
                    V.Setzen("spieler", "probepunkte", "senkrecht", true), true)
                -- Mit fester Länge, damit beide Lagen dieselbe Leiste sind.
                V.Setzen("spieler", "probepunkte", "breite", 60)
                Punkte()
                FrischP()
                nahe("9g der Stapel ist nicht so breit wie die Leiste hoch war",
                    lS:GetWidth(), hW)
                nahe("9g der Stapel ist nicht 60 lang", lS:GetHeight(), 60)
                nahe("9g die Punkte stehen nicht übereinander",
                    Links(lS.punkte[2]) - Links(lS.punkte[1]), 0)
                wahr("9g der zweite Punkt steht nicht über dem ersten",
                    Unten(lS.punkte[2]) > Unten(lS.punkte[1]))
                nahe("9g der Schritt im Stapel ist nicht Punkt + Abstand",
                    Unten(lS.punkte[2]) - Unten(lS.punkte[1]),
                    lS.punkte[1]:GetHeight() + 2)
                for i = 1, lS.anzahl do
                    pruefe("9g Punkt " .. i .. " füllt nicht senkrecht",
                        lS.punkte[i]:GetOrientation(), "VERTICAL")
                end
                -- Breite 0 heißt im Stapel die HÖHE des Knopfes.
                V.Setzen("spieler", "probepunkte", "breite", 0)
                Punkte()
                FrischP()
                nahe("9g Breite 0 ist im Stapel nicht die Knopfhöhe",
                    lS:GetHeight(), kS:GetHeight())
                -- Rund und senkrecht zusammen.
                V.Setzen("spieler", "probepunkte", "punkteRund", true)
                Punkte()
                FrischP()
                nahe("9g runder Stapel: der Schritt ist nicht d + Abstand",
                    Unten(lS.punkte[2]) - Unten(lS.punkte[1]),
                    lS.punkte[1]:GetHeight() + 2)
                nahe("9g runder Stapel: kein Kreis",
                    lS.punkte[1]:GetWidth(), lS.punkte[1]:GetHeight())
                V.Setzen("spieler", "probepunkte", "punkteRund", false)
                V.Setzen("spieler", "probepunkte", "senkrecht", false)
                Punkte()
                FrischP()
                pruefe("9g zurück füllt nicht wieder waagerecht",
                    lS.punkte[1]:GetOrientation(), "HORIZONTAL")
                nahe("9g zurück ist die Leiste nicht wieder so breit",
                    lS:GetWidth(), bW)
                nahe("9g zurück ist der Punkt nicht wieder so breit",
                    lS.punkte[1]:GetWidth(), pW)

                -- 9h (0.93.1) DAS EIGENE MASS EINES PUNKTES, für alle
                -- gemeinsam. Gemeldet am Bild: senkrecht standen die
                -- Balken hochkant übereinander -- gewollt ist ein Stapel
                -- BREITER Balken.
                do
                    local bW0, hW0 = lS:GetWidth(), lS:GetHeight()
                    local nP = lS.anzahl
                    V.Setzen("spieler", "probepunkte", "senkrecht", true)
                    pruefe("9h punktBreite lässt sich nicht setzen",
                        V.Setzen("spieler", "probepunkte", "punktBreite", 30), true)
                    pruefe("9h punktHoehe lässt sich nicht setzen",
                        V.Setzen("spieler", "probepunkte", "punktHoehe", 8), true)
                    Punkte()
                    FrischP()
                    for i = 1, nP do
                        nahe("9h Punkt " .. i .. " ist nicht 30 breit",
                            lS.punkte[i]:GetWidth(), 30, 1)
                        nahe("9h Punkt " .. i .. " ist nicht 8 hoch",
                            lS.punkte[i]:GetHeight(), 8, 1)
                        -- Ein BREITER Balken lädt von links, auch im Stapel.
                        pruefe("9h Punkt " .. i .. " füllt nicht waagerecht",
                            lS.punkte[i]:GetOrientation(), "HORIZONTAL")
                    end
                    nahe("9h der Schritt im Stapel ist nicht 8 + 2",
                        Unten(lS.punkte[2]) - Unten(lS.punkte[1]), 10, 1)
                    nahe("9h die Punkte stehen nicht übereinander",
                        Links(lS.punkte[2]) - Links(lS.punkte[1]), 0)
                    nahe("9h der Stapel ist nicht so breit wie ein Punkt",
                        lS:GetWidth(), 30, 1)
                    nahe("9h der Stapel ist nicht so hoch wie seine Punkte",
                        lS:GetHeight(), nP * 8 + (nP - 1) * 2, 2)

                    -- Dieselben Maße waagerecht: eine Reihe.
                    V.Setzen("spieler", "probepunkte", "senkrecht", false)
                    Punkte()
                    FrischP()
                    nahe("9h waagerecht ist der Punkt nicht 30 breit",
                        lS.punkte[1]:GetWidth(), 30, 1)
                    nahe("9h waagerecht ist der Schritt nicht 30 + 2",
                        Links(lS.punkte[2]) - Links(lS.punkte[1]), 32, 1)
                    nahe("9h waagerecht ist die Leiste nicht so breit wie"
                        .. " ihre Punkte", lS:GetWidth(), nP * 30 + (nP - 1) * 2, 2)
                    nahe("9h waagerecht ist die Leiste nicht 8 hoch",
                        lS:GetHeight(), 8, 1)

                    -- Ein hoher Punkt lädt von unten.
                    V.Setzen("spieler", "probepunkte", "punktBreite", 8)
                    V.Setzen("spieler", "probepunkte", "punktHoehe", 30)
                    Punkte()
                    FrischP()
                    pruefe("9h ein hoher Punkt füllt nicht senkrecht",
                        lS.punkte[1]:GetOrientation(), "VERTICAL")

                    -- Und 0 heißt wieder "teilen".
                    V.Setzen("spieler", "probepunkte", "punktBreite", 0)
                    V.Setzen("spieler", "probepunkte", "punktHoehe", 0)
                    Punkte()
                    FrischP()
                    nahe("9h mit 0 ist die Leiste nicht wieder so breit",
                        lS:GetWidth(), bW0)
                    nahe("9h mit 0 ist die Leiste nicht wieder so hoch",
                        lS:GetHeight(), hW0)
                end

                -- 9i (0.94.3) NUR WER SIE BRAUCHT. Combopunkte meldet
                -- der Client auch dort, wo niemand sie benutzt; gezeigt
                -- werden sie nach Blizzards zwei Leisten: Schurke immer,
                -- Druide nur mit Energie (Katzengestalt), sonst niemand.
                do
                    local Rb = S.module.ressourcen
                    local function Zahl()
                        Punkte()
                        FrischP()
                        return lS.anzahl, lS:IsShown()
                    end
                    local n0, an0 = Zahl()
                    pruefe("9i INSTRUMENT: die Katze hat keine fünf Punkte", n0, 5)
                    pruefe("9i INSTRUMENT: die Leiste der Katze ist versteckt",
                        an0, true)

                    welt.klasse = "PRIEST"
                    local n1, an1 = Zahl()
                    pruefe("9i EIN PRIESTER BEKOMMT COMBOPUNKTE", n1, 0)
                    pruefe("9i die Leiste des Priesters ist zu sehen", an1, false)

                    welt.klasse = "DRUID"
                    welt.kraftTyp = 0
                    local n2, an2 = Zahl()
                    pruefe("9i ein Druide mit Mana bekommt Combopunkte", n2, 0)
                    pruefe("9i die Leiste des Druiden mit Mana ist zu sehen",
                        an2, false)
                    welt.kraftTyp = 3
                    local n3, an3 = Zahl()
                    pruefe("9i ein Druide mit Energie bekommt keine", n3, 5)
                    pruefe("9i die Leiste der Katze ist versteckt", an3, true)
                    welt.kraftTyp = 1
                    local n4 = Zahl()
                    pruefe("9i ein Druide mit Wut bekommt Combopunkte", n4, 0)

                    -- Andere Punkttypen fragt die Klasse nicht: wer
                    -- Heilige Kraft hat, hat sie.
                    pruefe("9i ein anderer Typ wird nach der Klasse gefragt",
                        Rb.Gebraucht(9), true)
                    -- Unlesbare Klasse: zeigen.
                    welt.identitaetGeheim = true
                    pruefe("9i mit unlesbarer Klasse wird versteckt",
                        Rb.Gebraucht(4), true)
                    welt.identitaetGeheim = nil

                    -- Der Schurke hat sie in jeder Lage.
                    welt.klasse = "ROGUE"
                    welt.kraftTyp = 0
                    local n5 = Zahl()
                    pruefe("9i der Schurke hat keine fünf", n5, 5)
                    welt.klasse = "DRUID"
                    welt.kraftTyp = 3
                    local n6 = Zahl()
                    pruefe("9i zurück hat die Katze nicht wieder fünf", n6, 5)
                end

                -- 9e (0.92.0) DAS ABBILD IM DESIGNER ZEIGT DASSELBE:
                -- runde Kästchen mit Kreismaske, und eckig wieder ohne.
                if A9.KannRunden() then
                    local Ind = S.rahmen.indikator
                    local ev = {art = PUNKTE, kennung = "abbild", quelle = PUNKTE,
                        anker = "BOTTOMLEFT", x = 0, y = 0, breite = 100,
                        hoehe = 8, abstand = 2, ebene = "flaeche",
                        punkteRund = true}
                    local tv = Ind.Anlegen(kS.flaeche, ev)
                    wahr("9e kein Abbild der Punkte", type(tv) == "table"
                        and type(tv.kaestchen) == "table")
                    if type(tv) == "table" and type(tv.kaestchen) == "table" then
                        Ind.Stellen(tv, ev, kS.flaeche)
                        local k1 = tv.kaestchen[1]
                        wahr("9e das runde Abbild ist kein Kreis", k1
                            and math.abs(k1:GetWidth() - k1:GetHeight()) < 0.5)
                        local n = 0
                        for _, v in ipairs(k1 and k1._masken or {}) do
                            if v:GetTexture() == A9.KREIS_DATEI then n = n + 1 end
                        end
                        pruefe("9e Kreismasken am Abbild", n, 1)
                        ev.punkteRund = false
                        Ind.Stellen(tv, ev, kS.flaeche)
                        Ind.Stellen(tv, ev, kS.flaeche)
                        pruefe("9e das eckige Abbild trägt noch eine Maske",
                            #(k1._masken or {}), 0)
                        wahr("9e das eckige Abbild ist noch ein Kreis",
                            math.abs(k1:GetWidth() - k1:GetHeight()) > 0.5)
                        ev.punkteRund = true
                        Ind.Stellen(tv, ev, kS.flaeche)
                        pruefe("9e Maske am Abbild doppelt angehängt",
                            k1._doppelt or 0, 0)
                    end
                end
            end
        end
        welt.kraftMax = nil
        welt.klasse = klasseVorCombo or welt.klasse
        welt.kraftTyp = nil
    end

    -- d) UND DIESELBE WEICHE IN DER VORSCHAU DES DESIGNERS (0.64.0)
    --
    -- Gemeldet: "das Template bitte immer mit vollem Lebensbalken und
    -- den Einstellungen die dafür gesetzt wurden wie zum Beispiel
    -- Klassenfarbe usw." -- und ausdrücklich am echten Charakter: "es
    -- soll ja gerade der aktuelle Charakter gezeigt werden".
    --
    -- BIS 0.63.0 STAND IN DER VORSCHAU EIN FESTES BLAU. Kein Haken
    -- und keine Kraftart kam an: ein Wut-Balken war im Designer blau,
    -- und mit angehaktem Haken ebenfalls. Der Grund war nicht die
    -- Farbe selbst, sondern dass I.Fuellen bei einer angemeldeten
    -- Quelle abgibt und zurückkehrt -- und angemeldet war ein leeres
    -- "function() end". Die Farbweiche wurde also NIE erreicht.
    --
    -- DREI SCHRITTE, WEIL ZWEI NICHT REICHEN: mit Haken die
    -- Klassenfarbe, ohne Haken die KRAFTARTFARBE -- und dann, mit
    -- gewechselter Kraftart, eine ANDERE Kraftartfarbe. Ohne den
    -- dritten wäre ein fest eingebautes Blau beim Mana-Token immer
    -- noch grün, und genau das war der Fehler.
    do
        local hal = u.CreateFrame("Frame", nil, u.UIParent)
        S.kern.pixel.Groesse(hal, 60, 20)

        local function Farbe(art, haken, hoehe)
            local e = {art = art, kennung = "vd", quelle = art,
                anker = "TOPLEFT", x = 0, y = 0, breite = 0,
                hoehe = hoehe, abstand = 2, ebene = "flaeche",
                an = true, klassenfarbe = haken}
            local t = I.Vorschau(hal, e, hal, "spieler")
            if not t then return nil end
            if t.fuellung then return t.fuellung._farbe end
            local v = t.kaestchen
            return v and v[1] and v[1]._farbe or nil
        end

        local function Ton(titel, c, r, g, b)
            if type(c) ~= "table" then melde(titel .. " -> keine Farbe")
                return end
            nahe(titel .. " (r)", c[1], r, 0.01)
            nahe(titel .. " (g)", c[2], g, 0.01)
            nahe(titel .. " (b)", c[3], b, 0.01)
        end

        -- DIE KRAFTARTFARBE WIRD GEMESSEN, nicht hingeschrieben --
        -- dieselbe Hausregel wie oben in diesem Abschnitt.
        local pbc = u.PowerBarColor or {}
        local tMana = pbc[welt.kraftToken]
        wahr("9d die Stube kennt die Farbe von " ..
            tostring(welt.kraftToken) .. " nicht", type(tMana) == "table")

        if tMana then
            Ton("9d DIE VORSCHAU NIMMT OHNE HAKEN NICHT DIE KRAFTARTFARBE",
                Farbe(BALKEN, false, 4), tMana.r, tMana.g, tMana.b)
            Ton("9d DIE PUNKTEVORSCHAU NIMMT OHNE HAKEN NICHT DIE"
                .. " KRAFTARTFARBE",
                Farbe(PUNKTE, false, 6), tMana.r, tMana.g, tMana.b)
        end

        Ton("9d DIE VORSCHAU NIMMT MIT HAKEN NICHT DIE KLASSENFARBE",
            Farbe(BALKEN, true, 4), kf.r, kf.g, kf.b)
        Ton("9d DIE PUNKTEVORSCHAU NIMMT MIT HAKEN NICHT DIE"
            .. " KLASSENFARBE",
            Farbe(PUNKTE, true, 6), kf.r, kf.g, kf.b)

        -- UND DIE KRAFTART WIRKT WIRKLICH: ein anderer Token muss
        -- einen anderen Ton geben. Das ist die Zeile, die ein festes
        -- Blau in der Vorschau nicht überlebt.
        local merkTok, merkTyp = welt.kraftToken, welt.kraftTyp
        welt.kraftToken, welt.kraftTyp = "RAGE", 1
        local tWut = pbc.RAGE
        wahr("9d die Stube kennt die Farbe von RAGE nicht",
            type(tWut) == "table")
        if tWut and tMana then
            wahr("9d Wut und Mana haben in der Stube denselben Ton"
                .. " -- der Vergleich beweist nichts",
                math.abs(tWut.r - tMana.r) + math.abs(tWut.g - tMana.g)
                + math.abs(tWut.b - tMana.b) > 0.1)
            Ton("9d DIE VORSCHAU FOLGT DER KRAFTART NICHT",
                Farbe(BALKEN, false, 4), tWut.r, tWut.g, tWut.b)
        end
        welt.kraftToken, welt.kraftTyp = merkTok, merkTyp
    end

    u.UnitClassBase = echteKlasse
    u.UnitSelectionColor = nil
    u.UnitIsFriend = nil
    u.UnitDetailedThreatSituation = nil
    welt.klasse = merkKlasse
    welt.auswahlfarbe = nil
    K.AlleAuffrischen("indikatoren")
    S.kern.kampf.Nachholen()
end

-------------------------------------------------
-- 6. Verschwindet der Eintrag, wird der Balken stillgelegt
-------------------------------------------------
do
    local z = Balken(knopf, "zweiter")
    wahr("6 kein zweiter Balken zum Stilllegen", z ~= nil)
    V.Entfernen("gruppe", "zweiter")
    K.AlleAuffrischen("indikatoren")
    S.kern.kampf.Nachholen()
    if z then
        wahr("6 der Balken steht noch, obwohl der Eintrag weg ist",
            not z:IsShown())
    end
    -- UND DER ANDERE BLEIBT. Ohne diese Zeile wäre "alles
    -- stillgelegt" genauso grün.
    wahr("6 der erste Balken wurde mit stillgelegt",
        b ~= nil and b:IsShown())

    -- EIN ABGESCHALTETER EINTRAG zählt wie keiner.
    V.Setzen("gruppe", "probebalken", "an", false)
    K.AlleAuffrischen("indikatoren")
    S.kern.kampf.Nachholen()
    pruefe("6 ein abgeschalteter Eintrag zählt noch",
        #M.Eintraege("gruppe", BALKEN), 0)
    wahr("6 ein abgeschalteter Balken steht noch", not b:IsShown())
    V.Setzen("gruppe", "probebalken", "an", true)
    K.AlleAuffrischen("indikatoren")
    S.kern.kampf.Nachholen()
    wahr("6 nach dem Wiedereinschalten steht der Balken nicht",
        b:IsShown())
end

-------------------------------------------------
-- 8. Der Bericht
-------------------------------------------------
do
    local zeilen = M.Bericht("gruppe")
    wahr("8 der Bericht ist keine Liste", type(zeilen) == "table")
    wahr("8 der Bericht ist leer", #zeilen > 0)
    -- Die erste Zeile nennt die ZAHL der Einträge -- das ist das
    -- einzige, was das Modul über seine Einstellung sagen kann,
    -- seit sie in der Vorlage steht.
    wahr("8 die erste Zeile nennt den Rahmen nicht",
        type(zeilen[1]) == "string" and zeilen[1]:find("gruppe") ~= nil)
end

-------------------------------------------------
-- DIE SPIELERLISTE UEBERLEBT EINEN ROSTERWECHSEL (0.72.3)
--
-- Gefunden in BugSack, nicht in einem Lauf: "Module/
-- Ressourcenbalken.lua: attempt to index local 'k' (a nil value)".
--
-- LeisteNeu lief VORWAERTS ueber spielerKnoepfe und entfernte dabei
-- aus derselben Liste. #liste wird genau EINMAL ausgewertet, im
-- Schleifenkopf -- nach dem ersten table.remove ist die Liste
-- kuerzer als die Grenze, und der letzte Griff holt nil. Dazu
-- uebersprang die Schleife jeden zweiten Knopf, weil der
-- nachrueckende denselben Platz bekommt.
--
-- DIE LISTE WIRD VON HAND GEFUELLT, und das ist Absicht: in sie
-- kommt nur, wer eine Klassenressourcenleiste hat, und der Priester
-- dieser Welt hat keine. Die erste Fassung dieses Abschnitts ging
-- ueber den normalen Weg, die Liste blieb leer -- und der Lauf war
-- GRUEN, auch mit dem alten Code darunter. Die Gegenprobe hat es
-- gezeigt.
-------------------------------------------------
do
    -- DAS MODUL HEISST "ressourcen", NICHT "ressourcenbalken". Die
    -- erste Fassung griff daneben, R war nil, der ganze Block lief
    -- NIE -- und der Lauf meldete "alles gut", auch mit dem alten
    -- Code darunter. Darum stehen die drei Griffe jetzt EINZELN als
    -- Behauptung da und nicht als stille Bedingung.
    local R = S.module and S.module.ressourcen
    local G = S.rahmen and S.rahmen.gruppe
    wahr("Rosterwechsel: Module/Ressourcenbalken nicht gefunden",
        type(R) == "table")
    wahr("Rosterwechsel: R.spielerKnoepfe fehlt"
        .. " -- ohne die Liste ist der Fall nicht herzustellen",
        type(R) == "table" and type(R.spielerKnoepfe) == "table")
    wahr("Rosterwechsel: Rahmen/Gruppe nicht gefunden",
        type(G) == "table")
    if type(R) == "table" and type(R.spielerKnoepfe) == "table"
        and type(G) == "table" then
        G.Aufbauen()
        local liste = R.spielerKnoepfe
        for i = #liste, 1, -1 do liste[i] = nil end

        -- DREI KNOEPFE, UND DER ERSTE GEHOERT NICHT MEHR DAZU. Genau
        -- diese Lage bringt die Vorwaertsschleife zu Fall: sie
        -- entfernt an Platz 1, die Liste wird kuerzer, und der
        -- letzte Durchgang greift ins Leere.
        local knoepfe = G.knoepfe or {}
        local n = 0
        for i = 1, #knoepfe do
            local k = knoepfe[i]
            if type(k) == "table" and type(k.zustand) == "table"
                and n < 3 then
                n = n + 1
                k.zustand.charakter = (n == 1) and "raid9" or "player"
                liste[#liste + 1] = k
            end
        end
        -- INSTRUMENTBELEG, und diesmal der richtige: nicht "es gibt
        -- Knoepfe", sondern "die LISTE hat drei Eintraege". Der erste
        -- Beleg fragte das Falsche und liess die Mutation durch.
        pruefe("Rosterwechsel: die Liste ist nicht gefuellt", #liste, 3)

        local geworfen = nil
        for _, f in ipairs(welt.rahmen or {}) do
            if f._ereignisse and f._ereignisse.PLAYER_TALENT_UPDATE
                and f._skripte and f._skripte.OnEvent then
                local ok, err = pcall(f._skripte.OnEvent, f,
                    "PLAYER_TALENT_UPDATE")
                if not ok then geworfen = tostring(err) end
            end
        end
        wahr("ROSTERWECHSEL WIRFT: " .. tostring(geworfen),
            geworfen == nil)

        -- UND DER FREMDE IST AUSGETRAGEN, die beiden anderen stehen
        -- noch. Ohne diese Zeile waere der Abschnitt auch gruen, wenn
        -- LeisteNeu gar nichts taete.
        pruefe("Rosterwechsel: der fremde Knopf ist nicht ausgetragen",
            #liste, 2)
    end
end

-------------------------------------------------
-- DIE EIGENE FARBE DES PRIMAERBALKENS (0.108.0)
-------------------------------------------------
do
    local e2 = V.Hinzufuegen("gruppe", {art = BALKEN,
        kennung = "farbbalken", quelle = BALKEN})
    wahr("F kein Eintrag für den Farbbalken", e2 ~= nil)
    K.AlleAuffrischen("indikatoren")
    local fb = Balken(knopf, "farbbalken")
    wahr("F kein Farbbalken am Knopf", fb ~= nil)
    if fb then
        local function Farbe() local f = fb._balkenFarbe or {} return f[1], f[2], f[3] end
        local t1, t2, t3 = Farbe()
        V.Setzen("gruppe", "farbbalken", "farbe", {0.2, 0.9, 0.4, 1})
        K.AlleAuffrischen("indikatoren")
        local a1, a2, a3 = Farbe()
        wahr("F die Farbe wirkt OHNE den Haken",
            a1 == t1 and a2 == t2 and a3 == t3)
        pruefe("F eigenfarbe lässt sich nicht setzen",
            V.Setzen("gruppe", "farbbalken", "eigenfarbe", true), true)
        K.AlleAuffrischen("indikatoren")
        a1, a2, a3 = Farbe()
        wahr("F DIE EIGENE FARBE ERREICHT DEN BALKEN NICHT ("
            .. tostring(a1) .. " " .. tostring(a2) .. " " .. tostring(a3) .. ")",
            a1 == 0.2 and a2 == 0.9 and a3 == 0.4)
        local r, g, b3 = M.Eigenfarbe({eigenfarbe = true, farbe = {0.1, 0.2, 0.3, 1}})
        wahr("F M.Eigenfarbe gibt die Farbe nicht", r == 0.1 and g == 0.2 and b3 == 0.3)
        pruefe("F M.Eigenfarbe ohne Haken", M.Eigenfarbe({farbe = {1, 1, 1, 1}}), nil)
        V.Setzen("gruppe", "farbbalken", "eigenfarbe", false)
        K.AlleAuffrischen("indikatoren")
        a1, a2, a3 = Farbe()
        wahr("F die eigene Farbe lässt sich nicht abschalten",
            a1 == t1 and a2 == t2 and a3 == t3)
    end
    V.Entfernen("gruppe", "farbbalken")
    K.AlleAuffrischen("indikatoren")
end

print(fehler == 0 and "ressourcen_dry: alles gut"
    or ("ressourcen_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
