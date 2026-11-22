--[[
Trockenlauf: DAS ZIEL DES MITGLIEDS (0.16.0).

Verlangt war: "was noch fehlt ist der Targetframe an der Gruppe, das
haben wir im Vorgänger auch selber gebaut können es also komplett
übernehmen". Entschieden war: ein EIGENER, SIEBTER RAHMEN mit allen
Einstellungen -- eigene Vorlage, eigene fünf Bereiche, eigene Seite,
eigene Klickzauberliste, und damit auch als Quelle und Ziel der
Vererbung verwendbar. Dazu Seite und Versatz wie im Vorgänger. OHNE die
Ziele der Begleiter.

Was HIER steht:

  * der siebte Rahmen steht überall dort, wo die sechs stehen:
    Bereiche, Vorlage, Vererbung, Klickliste, Rahmenwahl;
  * die siebte VORLAGE fällt von selbst an -- eine Datenbank mit
    genau den sechs alten bekommt sie, ohne Wanderung;
  * die Vorgabe ist AUS, gemessen gegen Auffüllen auf einer LEEREN
    Datenbank (Regel 11);
  * je Gruppenknopf GENAU EIN Zielknopf, keiner doppelt, jeder KIND
    seines Gruppenknopfes und mit SetIgnoreParentAlpha;
  * der Token stimmt -- besonders der Spielerfall "player" ->
    "target";
  * die Anker für alle vier Seiten, mit Versatz;
  * im Kampf entsteht nichts und wird nichts verschoben, nach dem
    Kampf schon;
  * ein Zielknopf mit falschem Token wird repariert;
  * der Takt frischt NUR SICHTBARE auf und steht still, wenn die
    Sache aus ist;
  * UNIT_TARGET frischt nur den EINEN Knopf ganz auf;
  * der Halter der Gruppe und sein Verschiebegriff ändern sich durch
    die neuen Kinder NICHT;
  * die Seite "Gruppe" bleibt unter 440.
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

local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local DATEIEN = AusToc(TOC)

-- WELCHE EINHEITEN ES GIBT. Das ist der Schalter, mit dem sich
-- "nur sichtbare auffrischen" überhaupt prüfen lässt:
-- RegisterUnitWatch stellt die Sichtbarkeit nach UnitExists (siehe
-- Pruefung/stube.lua), und party2 hat hier ABSICHTLICH kein Ziel.
-- Ohne diesen Unterschied wäre jeder Knopf sichtbar und die Frage
-- nicht zu stellen.
local function Vorhanden()
    return {
        ["player"] = true, ["target"] = true, ["targettarget"] = true,
        ["focus"] = true, ["pet"] = true,
        ["party1"] = true, ["party2"] = true, ["party3"] = true,
        ["party4"] = true,
        ["party1target"] = true,
        ["party2target"] = false,      -- dieses Mitglied zielt auf nichts
        ["party3target"] = true, ["party4target"] = true,
    }
end

-- Dieselben Schalter, die die anderen Trockenläufe kennen: ein
-- Zielknopf bekommt beim Anlegen einen Aurenbehälter, und ohne
-- KEINEAUREN wäre der Weg "Client ohne AuraContainer" auf diesem
-- Lauf nicht gefahren. OHNEFONT und LEERFONT treffen die
-- Indikatorentexte, die der Zielknopf aus seiner Vorlage baut.
local function Welt(zusatz)
    local w = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
               name = "Nolaf", klasse = "PRIEST", kraftTyp = 0,
               kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
               keineAuren = os.getenv("KEINEAUREN") == "1",
               keinCreateFont = os.getenv("OHNEFONT") == "1",
               schriftLeer = os.getenv("LEERFONT") == "1",
               vorhanden = Vorhanden()}
    for k, v in pairs(zusatz or {}) do w[k] = v end
    return w
end

local function Feuern(welt, ereignis, ...)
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
-- 0. Laden
-------------------------------------------------
local welt = Welt()
local okLaden, S, u = pcall(Stube.Laden, WURZEL, DATEIEN, welt)
if not okLaden then
    melde("0 Laden wirft: " .. tostring(S))
    print("gruppenziel_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

Feuern(welt, "PLAYER_LOGIN")
Feuern(welt, "PLAYER_ENTERING_WORLD")

local Sp = S.kern.speicher
local V = S.kern.vorlage
local P = S.kern.pixel
local K = S.rahmen.knopf
local G = S.rahmen.gruppe
local Zg = S.rahmen.gruppenziel
local F = S.oberflaeche.fenster
local Zk = S.klick

if type(Zg) ~= "table" then
    melde("0 Rahmen/Gruppenziel.lua hat sich nicht angemeldet")
    print("gruppenziel_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

local RAHMEN = "gruppenziel"

local function Anzahl()
    local n = 0
    for _ in pairs(Zg.knoepfe) do n = n + 1 end
    return n
end

-------------------------------------------------
-- 1. Der siebte Rahmen steht überall dort, wo die sechs stehen
-------------------------------------------------
do
    local inListe = false
    for _, r in ipairs(Sp.RAHMEN) do if r == RAHMEN then inListe = true end end
    wahr("1 " .. RAHMEN .. " fehlt in Sp.RAHMEN", inListe)
    pruefe("1 Sp.RAHMEN ist nicht sieben lang", #Sp.RAHMEN, 10)  -- 10 seit 0.137.0: boss
    pruefe("1 " .. RAHMEN .. " ist kein Rahmen", Sp.IstRahmen(RAHMEN), true)
    -- KEIN Einzelrahmen: es gibt ihn je Gruppenknopf, also vielfach.
    pruefe("1 " .. RAHMEN .. " gilt als Einzelrahmen",
        Sp.IstEinzel(RAHMEN), false)

    -- a) Die fünf Bereiche. GEGEN RahmenAuffuellen AUF EINER LEEREN
    --    DATENBANK (Regel 11) und nicht gegen den Wert, den ein Knopf
    --    gerade liest -- eine Modulvorgabe könnte die Lücke zudecken.
    local leer = {}
    Sp.RahmenAuffuellen(leer)
    for _, b in ipairs(Sp.BEREICHE) do
        wahr("1a Bereich " .. b .. " fehlt in " .. RAHMEN,
            type(leer["rahmen"][RAHMEN]) == "table"
            and type(leer["rahmen"][RAHMEN][b]) == "table")
    end
    -- Und keine geteilten Tabellen mit einem anderen Rahmen: genau
    -- der Fehler, den die Trennung je Rahmen überhaupt behebt.
    for _, b in ipairs(Sp.BEREICHE) do
        pruefe("1a " .. RAHMEN .. " teilt " .. b .. " mit gruppe",
            leer["rahmen"][RAHMEN][b] == leer["rahmen"]["gruppe"][b], false)
    end
    -- Die Klickvorgabezeilen sind auch hier eingetragen.
    wahr("1a " .. RAHMEN .. " ohne Klickvorgabezeilen",
        #(leer["rahmen"][RAHMEN]["klick"]["liste"] or {}) > 0)

    -- b) Die Vorlage
    local inArten = false
    for _, a in ipairs(V.ARTEN) do if a == RAHMEN then inArten = true end end
    wahr("1b " .. RAHMEN .. " fehlt in V.ARTEN", inArten)
    pruefe("1b V.ARTEN ist nicht sieben lang", #V.ARTEN, 10)
    local v = V.Holen(RAHMEN)
    wahr("1b Vorlage " .. RAHMEN .. " fehlt", type(v) == "table")
    pruefe("1b Vorlage nicht 60 breit", v and v["breite"], 60)
    pruefe("1b Vorlage nicht 20 hoch", v and v["hoehe"], 20)
    -- Eine EIGENE Indikatorenliste, nicht die der Gruppe.
    pruefe("1b " .. RAHMEN .. " teilt die Indikatorenliste mit gruppe",
        V.Indikatoren(RAHMEN) == V.Indikatoren("gruppe"), false)
    -- Und die Vorgaben eines MEHRFACH-Rahmens: Name, kein Leben --
    -- zwei Textzeilen lägen in 20 Einheiten Höhe übereinander.
    local quellen = {}
    for _, e in ipairs(V.Indikatoren(RAHMEN)) do quellen[e.quelle] = true end
    wahr("1b " .. RAHMEN .. " ohne Namensindikator", quellen["name"] == true)
    pruefe("1b " .. RAHMEN .. " hat einen Lebensindikator",
        quellen["leben"], nil)

    -- c) Die Vererbung, in BEIDE Richtungen
    for _, was in ipairs(Sp.ERBBAR) do
        wahr("1c " .. RAHMEN .. " kann " .. was .. " nicht erben",
            Sp.KannErben(RAHMEN, was, "spieler") == true)
        wahr("1c " .. RAHMEN .. " taugt nicht als Quelle für " .. was,
            Sp.KannErben("ziel", was, RAHMEN) == true)
    end
    -- LEBENDIG, also DIESELBE Tabelle -- nicht dieselben Werte.
    wahr("1c Erben schlägt fehl", Sp.Erben(RAHMEN, "aussehen", "spieler"))
    wahr("1c geerbt, aber nicht dieselbe Tabelle",
        Sp.Rahmenteil(RAHMEN, "aussehen") == Sp.Rahmenteil("spieler", "aussehen"))
    -- Und als QUELLE: die Vorlage eines anderen Rahmens.
    wahr("1c " .. RAHMEN .. " wird nicht als Quelle angenommen",
        Sp.Erben("ziel", "vorlage", RAHMEN))
    wahr("1c Vorlage geerbt, aber nicht dieselbe Tabelle",
        V.Holen("ziel") == V.Holen(RAHMEN))
    -- Und der schreibende Weg verweigert auf dem Erben.
    pruefe("1c V.MassSetzen schreibt auf einer geerbten Vorlage durch",
        V.MassSetzen("ziel", "breite", 123), false)
    -- Aufraeumen: der Rest des Laufs messe nichts Geerbtes.
    Sp.Erben(RAHMEN, "aussehen", nil)
    Sp.Erben("ziel", "vorlage", nil)

    -- d) Die Klickzauberliste
    wahr("1d keine eigene Klickliste", type(Zk.Liste(RAHMEN)) == "table")
    pruefe("1d " .. RAHMEN .. " teilt die Klickliste mit gruppe",
        Zk.Liste(RAHMEN) == Zk.Liste("gruppe"), false)
    wahr("1d " .. RAHMEN .. " fehlt in der Aufteilung der Zauberliste",
        Zk.ZAUBERLISTE[RAHMEN] ~= nil)

    -- e) Die Rahmenwahl und der deutsche Name
    wahr("1e kein deutscher Name für " .. RAHMEN,
        type(F.RAHMEN_NAME[RAHMEN]) == "string"
        and F.RAHMEN_NAME[RAHMEN] ~= "")
    local inWahl = false
    for _, r in ipairs(F.RahmenListe()) do if r == RAHMEN then inWahl = true end end
    wahr("1e die Rahmenwahl kennt " .. RAHMEN .. " nicht", inWahl)
end

-------------------------------------------------
-- 2. DIE SIEBTE VORLAGE FAELLT VON SELBST AN -- keine Wanderung
--
-- Eine Datenbank aus 0.15.0 hat genau sechs Vorlagen. Die siebte
-- entsteht in V.Holen, und V.Laden ruft es zu PLAYER_LOGIN für jede
-- Art aus V.ARTEN. Geprüft wird beides: sie kommt, und die sechs
-- alten werden dabei NICHT angetastet.
-------------------------------------------------
do
    local function AlteDB()
        local v = {}
        for _, art in ipairs({"spieler", "ziel", "zielziel", "fokus",
                              "begleiter", "gruppe"}) do
            v[art] = {["breite"] = 111, ["hoehe"] = 33,
                      ["eingerichtet"] = true,
                      ["indikatoren"] = {
                          {kennung = "eigen", art = "kasten",
                           quelle = "fest", anker = "CENTER",
                           x = 0, y = 0, breite = 8, hoehe = 8,
                           farbe = {1, 1, 1, 1}, an = true},
                      }}
        end
        return {["vorlagen"] = v}
    end

    local welt2 = Welt()
    local ok2, S2, u2 = pcall(Stube.Laden, WURZEL, DATEIEN, welt2)
    if not ok2 then
        melde("2 zweites Laden wirft: " .. tostring(S2))
    else
        u2.SanaDB = AlteDB()
        Feuern(welt2, "PLAYER_LOGIN")

        local v2 = u2.SanaDB["vorlagen"]
        wahr("2 die siebte Vorlage ist nicht angefallen",
            type(v2[RAHMEN]) == "table")
        if type(v2[RAHMEN]) == "table" then
            pruefe("2 die siebte Vorlage hat die Vorgabemasse nicht",
                v2[RAHMEN]["breite"], 60)
            pruefe("2 die siebte Vorlage ist nicht eingerichtet",
                v2[RAHMEN]["eingerichtet"], true)
            pruefe("2 die siebte Vorlage hat keinen Indikator",
                #(v2[RAHMEN]["indikatoren"] or {}), 1)
        end
        -- Die sechs alten UNANGETASTET: eine Wanderung, die
        -- Eingestelltes ueberschreibt, ist ein Datenverlust mit
        -- freundlichem Namen.
        for _, art in ipairs({"spieler", "ziel", "zielziel", "fokus",
                              "begleiter", "gruppe"}) do
            pruefe("2 " .. art .. ": Breite verloren", v2[art]["breite"], 111)
            pruefe("2 " .. art .. ": der eigene Indikator ist weg",
                v2[art]["indikatoren"][1]
                and v2[art]["indikatoren"][1].kennung, "eigen")
            -- "gruppe" bekommt beim ersten Anmelden EINMAL den
            -- Aggro-Indikator dazu (Module/Aggro.lua, eigener Merker
            -- "gelegt") -- das ist dort geprüft und hier kein
            -- Verlust.
            --
            -- SEIT 0.20.0 KOMMEN DREI DAZU: Module/Auren.lua legt
            -- seine drei Aurenindikatoren EINMAL je Vorlage (eigener
            -- Merker "aurenGelegt" in der Vorlage). Das ist der
            -- Ersatz für den weggefallenen Abschnitt
            -- SanaDB["rahmen"][<r>]["auren"] -- eine Wanderung war
            -- ausdrücklich nicht verlangt. Also 1 + 3 statt 1.
            if art ~= "gruppe" then
                pruefe("2 " .. art .. ": Indikator verloren oder dazugekommen",
                    #(v2[art]["indikatoren"] or {}), 4)
                local sorten = {}
                for _, e in ipairs(v2[art]["indikatoren"]) do
                    if e.art == "auren" then sorten[e.quelle] = true end
                end
                for _, q in ipairs({"aurenBuffs", "aurenDebuffs",
                                    "aurenEntfernbar"}) do
                    pruefe("2 " .. art .. ": " .. q .. " fehlt",
                        sorten[q], true)
                end
            end
        end
        -- UND IN DER SIEBTEN KEINE EINZIGE: 60 x 20 trägt keine drei
        -- Aurenanzeigen. Die Zeile oben (genau ein Indikator) sagt das
        -- schon; hier steht es noch einmal ausdrücklich, denn sie
        -- sagt es nur, solange die Vorgabe des Zielknopfes bei einem
        -- Indikator bleibt.
        for _, e in ipairs(v2[RAHMEN]["indikatoren"] or {}) do
            pruefe("2 die siebte Vorlage hat einen Aurenindikator",
                e.art ~= "auren", true)
        end
        -- Und sie teilt mit keiner der sechs eine Liste.
        for _, art in ipairs({"spieler", "gruppe"}) do
            pruefe("2 die siebte teilt die Liste mit " .. art,
                v2[RAHMEN]["indikatoren"] == v2[art]["indikatoren"], false)
        end
    end
end

-------------------------------------------------
-- 3. DIE VORGABE IST AUS
--
-- Regel 9 verlangt, dass "aus" ausdrücklich DASTEHT: Auffüllen
-- zieht nur FEHLENDE Schlüssel nach, einen auf false nicht. Gemessen
-- auf einer LEEREN Datenbank (Regel 11) und nicht an Zg.An().
-------------------------------------------------
do
    -- Die Vorgabentabelle selbst ist nicht herausgegeben (und das ist
    -- richtig -- es gibt nur einen Weg hinein). Gemessen wird darum
    -- über Sp.Laden auf einer FRISCHEN Datenbank: genau der Weg, den
    -- ein Spieler beim ersten Start geht.
    local gemerkt = u.SanaDB
    u.SanaDB = {}
    Sp.db = nil
    local frisch = Sp.Laden()
    local g = frisch[RAHMEN]
    wahr("3 kein Abschnitt " .. RAHMEN .. " in den Vorgaben",
        type(g) == "table")
    if type(g) == "table" then
        -- NICHT nil, sondern false: ein fehlender Schlüssel käme
        -- bei jedem Anmelden zurück.
        pruefe("3 \"an\" steht nicht ausdruecklich auf false", g["an"], false)
        pruefe("3 Vorgabeseite ist nicht rechts", g["seite"], "rechts")
        pruefe("3 Versatz X ist nicht 0", g["versatzX"], 0)
        pruefe("3 Versatz Y ist nicht 0", g["versatzY"], 0)
    end
    -- Und ein abgeschaltetes "an" ueberlebt ein zweites Auffüllen.
    g["an"] = false
    Sp.Auffuellen(frisch, {[RAHMEN] = {["an"] = true}})
    pruefe("3 ein abgeschaltetes \"an\" kommt beim Auffuellen zurueck",
        frisch[RAHMEN]["an"], false)

    u.SanaDB = gemerkt
    Sp.db = gemerkt
end

-------------------------------------------------
-- 4. ANSCHALTEN: je Gruppenknopf GENAU EIN Zielknopf
-------------------------------------------------
pruefe("4 vor dem Anschalten gibt es schon Zielknoepfe", Anzahl(), 0)
pruefe("4 der Takt läuft, obwohl die Sache aus ist", Zg.TaktLaeuft(), false)
pruefe("4 ein OnUpdate hängt, obwohl die Sache aus ist",
    Zg.taktRahmen._skripte.OnUpdate, nil)

-- Die Maße des Halters und der Griff VORHER. Sana rechnet die Maße
-- des Halters (AuslegenJetzt) und misst keine Kinder -- die Messfalle
-- des Vorgängers trifft es also nicht. Das wird hier nachgemessen und
-- nicht geglaubt.
local halter = G.Halter()
local halterVorher = {halter:GetWidth(), halter:GetHeight()}
local griff = nil
for _, e in ipairs(S.kern.verschieben.griffe) do
    if e.ziel == halter then griff = e.griff end
end
wahr("4 kein Verschiebegriff am Gruppenhalter", griff ~= nil)

-- DIE PUNKTELEISTE IST SEIT 0.53.0 EIN INDIKATOR und steht in keiner
-- Werksvorgabe mehr. Damit die Frage weiter unten ("hat der
-- Zielknopf eine?") überhaupt etwas misst, wird sie hier in BEIDE
-- Vorlagen gelegt -- in die des Zielknopfes und in die des
-- Spielerrahmens. Was sie danach unterscheidet, ist allein der
-- Riegel Sp.IstEinzel in Module/Ressourcenbalken.lua.
local function Punkteleiste(rahmen)
    local e = V.Hinzufuegen(rahmen, {
        kennung = "punkteprobe", art = "punkte", quelle = "punkte",
        anker = "BOTTOMLEFT", x = 0, y = 4, breite = 0, hoehe = 6,
        abstand = 2, ebene = "flaeche",
    })
    wahr("4 Punkteleiste in " .. rahmen .. " nicht angelegt", e ~= nil)
end
Punkteleiste(RAHMEN)
Punkteleiste("spieler")
K.AlleAuffrischen("indikatoren")
S.kern.kampf.Nachholen()

wahr("4 Anschalten schlägt fehl", Zg.Stellen("an", true))
pruefe("4 nicht je Gruppenknopf ein Zielknopf", Anzahl(), #G.knoepfe)
pruefe("4 nicht fünf Gruppenknoepfe", #G.knoepfe, 5)

do
    -- KEINER DOPPELT, und keiner zugleich ein Gruppenknopf.
    local gesehen = {}
    local gruppenknopf = {}
    for _, k in ipairs(G.knoepfe) do gruppenknopf[k] = true end
    for gk, zk in pairs(Zg.knoepfe) do
        if gesehen[zk] then
            melde("4 zwei Gruppenknoepfe teilen einen Zielknopf")
        end
        gesehen[zk] = true
        wahr("4 ein Zielknopf hängt an keinem Gruppenknopf", gruppenknopf[gk])
        pruefe("4 ein Zielknopf steht in G.knoepfe", gruppenknopf[zk], nil)
        -- KIND seines Gruppenknopfes, nicht des Halters.
        pruefe("4 der Zielknopf ist kein Kind seines Gruppenknopfes",
            zk._eltern, gk)
        -- SEIN Rahmen und SEINE Vorlage.
        pruefe("4 der Zielknopf kennt seinen Rahmen nicht", zk.rahmen, RAHMEN)
        pruefe("4 der Zielknopf nimmt die falsche Vorlage",
            V.ArtVon(zk), RAHMEN)
        -- SetIgnoreParentAlpha: die Deckkraft des Besitzers geht uns
        -- nichts an.
        pruefe("4 der Zielknopf erbt die Deckkraft seines Besitzers",
            zk._elternAlphaAus, true)
        -- DIE FOLGE von Sp.IstEinzel(gruppenziel) == false, gemessen
        -- und nicht erschlossen: KEINE Punkteleiste. Sie zeigt die
        -- Ressource DES SPIELERS (Module/Ressourcenbalken.lua) -- an
        -- vierzig Zielknoepfen wäre sie vierzigmal dasselbe und
        -- kostete vierzig Rahmen.
        --
        -- SEIT 0.53.0 IST DIE LEISTE EIN INDIKATOR, und darum legt
        -- dieser Lauf vorher einen an (Punkteleiste(), weiter oben).
        -- Das ist SCHAERFER als vorher: bis 0.52.1 kam die Leiste aus
        -- einer Werksvorgabe, "keine am Zielknopf" konnte also auch
        -- heissen "gar keine angelegt". Jetzt steht in BEIDEN
        -- Vorlagen derselbe Eintrag, und nur der Riegel Sp.IstEinzel
        -- unterscheidet sie.
        --
        -- knopf.teile.punkte ist ein SATZ je Kennung und keine
        -- Leiste: Module/Ressourcenbalken.lua legt ihn für jeden
        -- Knopf an, auch für den ohne Leiste. Gefragt wird darum,
        -- ob etwas DARIN steht.
        pruefe("4 der Zielknopf hat eine Punkteleiste bekommen",
            next(zk.teile.punkte or {}), nil)
        -- Gegenprobe im Lauf selbst: der Spielerrahmen hat eine. Ohne
        -- sie wäre die Zeile oben auch grün, wenn es die Leiste
        -- überhaupt nicht mehr gäbe.
        local sp = S.rahmen.charakter.rahmen["spieler"]
        wahr("4 der Spielerrahmen hat keine Punkteleiste -- dann prueft"
            .. " die Zeile darüber nichts",
            sp and sp.knopf and next(sp.knopf.teile.punkte or {}) ~= nil)
        -- DIESELBE ZEILE AUF DEN EINZELRAHMEN (0.30.1). Gemeldet war,
        -- dass der Zielrahmen des Spielers beim Abblenden anders
        -- aussieht als die Zielrahmen der Gruppenmitglieder. Der
        -- Abblendweg ist derselbe -- bis auf diese eine Zeile, die den
        -- Einzelrahmen fehlte. Gemessen wird sie an ALLEN sechs, weil
        -- "der Zielrahmen hat sie" auch wahr wäre, wenn sie nur dort
        -- stuende und beim nächsten Rahmen wieder fehlte.
        local gezaehlt, zielGesehen = 0, false
        for _, eintrag in ipairs(S.rahmen.charakter.RAHMEN or {}) do
            local r = S.rahmen.charakter.rahmen[eintrag.schluessel]
            if r and r.knopf then
                gezaehlt = gezaehlt + 1
                if eintrag.schluessel == "ziel" then zielGesehen = true end
                pruefe("4 der Einzelrahmen \"" .. eintrag.schluessel
                    .. "\" erbt die Deckkraft seines Halters",
                    r.knopf._elternAlphaAus, true)
            end
        end
        -- OHNE DAS PRUEFT DIE SCHLEIFE NICHTS. Steht kein Einzelrahmen,
        -- läuft sie leer und der Abschnitt ist stumm grün -- genau die
        -- Falle aus 0.25.0. Und der Zielrahmen ist der, um den es geht.
        wahr("4 kein einziger Einzelrahmen gebaut -- die Schleife darueber"
            .. " prüft nichts", gezaehlt > 0)
        wahr("4 der Zielrahmen war nicht dabei -- die Schleife darueber"
            .. " prüft nicht den gemeldeten Fall", zielGesehen)

        -- Und die Maße aus SEINER Vorlage.
        pruefe("4 der Zielknopf hat nicht die Breite seiner Vorlage",
            zk:GetWidth(), P.RundeGroesse(60))
        pruefe("4 der Zielknopf hat nicht die Höhe seiner Vorlage",
            zk:GetHeight(), P.RundeGroesse(20))
    end
end

-- Zweimal nachziehen legt keinen zweiten an und tauscht keinen aus.
do
    local vorher = {}
    for gk, zk in pairs(Zg.knoepfe) do vorher[gk] = zk end
    Zg.Nachziehen()
    Zg.Nachziehen()
    pruefe("4 ein zweites Nachziehen legt neue Knöpfe an", Anzahl(), 5)
    for gk, zk in pairs(Zg.knoepfe) do
        pruefe("4 ein Zielknopf wurde ausgetauscht", zk, vorher[gk])
    end
end

-- Der Halter und der Griff sind UNBERUEHRT.
pruefe("4 der Gruppenhalter ist breiter geworden",
    halter:GetWidth(), halterVorher[1])
pruefe("4 der Gruppenhalter ist höher geworden",
    halter:GetHeight(), halterVorher[2])
laeuft("4 Auslegen wirft", G.AuslegenJetzt)
pruefe("4 der Gruppenhalter wird nach dem Auslegen breiter",
    halter:GetWidth(), halterVorher[1])
pruefe("4 der Gruppenhalter wird nach dem Auslegen höher",
    halter:GetHeight(), halterVorher[2])
if griff then
    -- Der Griff hängt mit SetAllPoints am Halter -- nicht an einem
    -- Kind, und er wächst darum nicht mit den neuen Kindern.
    pruefe("4 der Griff hängt nicht am Halter", griff._alle, halter)
    pruefe("4 der Griff ist breiter als der Halter",
        griff:GetWidth(), halterVorher[1])
end
-- Und die Zahl der BELEGTEN Gruppenknoepfe, aus der der Halter seine
-- Maße rechnet, zählt die Zielknoepfe nicht mit.
pruefe("4 die Zielknoepfe zählen als belegte Gruppenknoepfe",
    G.Belegte(), 5)

-------------------------------------------------
-- 5. DER TOKEN -- besonders der Spielerfall
-------------------------------------------------
pruefe("5 player wird nicht auf target abgebildet",
    Zg.ZielEinheit("player"), "target")
pruefe("5 raid3 falsch", Zg.ZielEinheit("raid3"), "raid3target")
pruefe("5 party1 falsch", Zg.ZielEinheit("party1"), "party1target")
pruefe("5 nil gibt einen Token", Zg.ZielEinheit(nil), nil)
pruefe("5 der leere Name gibt einen Token", Zg.ZielEinheit(""), nil)
pruefe("5 eine Zahl gibt einen Token", Zg.ZielEinheit(3), nil)

do
    -- AM KNOPF, nicht nur in der Funktion: je Gruppenknopf muss das
    -- Attribut "unit" wirklich dastehen -- und zwar GENAU das, nicht
    -- useparent-unit plus unitsuffix.
    local spielerGesehen = false
    for gk, zk in pairs(Zg.knoepfe) do
        local soll = Zg.ZielEinheit(gk.zustand.charakter)
        pruefe("5 falscher Zustand am Zielknopf von "
            .. tostring(gk.zustand.charakter), zk.zustand.charakter, soll)
        pruefe("5 falsches Attribut unit am Zielknopf von "
            .. tostring(gk.zustand.charakter), zk:GetAttribute("unit"), soll)
        pruefe("5 der Zielknopf trägt ein unitsuffix",
            zk:GetAttribute("unitsuffix"), nil)
        pruefe("5 der Zielknopf trägt useparent-unit",
            zk:GetAttribute("useparent-unit"), nil)
        -- Die Wache sitzt: Sichtbarkeit macht ausschliesslich
        -- RegisterUnitWatch.
        pruefe("5 keine Einheitenwache am Zielknopf", zk._wache, true)
        if gk.zustand.charakter == "player" then
            spielerGesehen = true
            pruefe("5 der Spielerknopf traegt nicht \"target\"",
                zk.zustand.charakter, "target")
        end
    end
    wahr("5 der Spielerfall kam gar nicht vor -- dann ist er ungeprueft",
        spielerGesehen)
    -- Und das Verzeichnis nachEinheit kennt den neuen Token: ohne das
    -- findet K.EinheitAuffrischen den Knopf nie.
    wahr("5 \"target\" steht nicht im Verzeichnis nachEinheit",
        #K.AlleZuEinheit("target") > 0)
end

-------------------------------------------------
-- 6. DIE ANKER -- alle vier Seiten, mit Versatz
--
-- Verglichen wird gegen P.Runde(soll): die Pixelrundung ist Sache von
-- Kern/Pixel.lua und dort geprüft, hier geht es um die Anker und den
-- Grundabstand 4.
-------------------------------------------------
do
    local SOLL = {
        ["rechts"] = {"TOPLEFT",    "TOPRIGHT",    4,  0},
        ["links"]  = {"TOPRIGHT",   "TOPLEFT",    -4,  0},
        ["oben"]   = {"BOTTOMLEFT", "TOPLEFT",     0,  0},
        ["unten"]  = {"TOPLEFT",    "BOTTOMLEFT",  0,  0},
    }
    local gk1 = G.knoepfe[1]
    local zk1 = Zg.knoepfe[gk1]

    for _, seite in ipairs(Zg.SEITEN_FOLGE) do
        wahr("6 Seite " .. seite .. " lässt sich nicht stellen",
            Zg.Stellen("seite", seite))
        pruefe("6 Seite " .. seite .. " nicht angekommen", Zg.Seite(), seite)
        -- GENAU EIN Punkt: ClearAllPoints davor, sonst sammeln sich
        -- Anker und der erste gewinnt.
        pruefe("6 " .. seite .. ": nicht genau ein Ankerpunkt",
            #zk1._punkte, 1)
        local pt = zk1._punkte[1]
        local s = SOLL[seite]
        pruefe("6 " .. seite .. ": eigener Punkt", pt[1], s[1])
        pruefe("6 " .. seite .. ": Bezug ist nicht der Gruppenknopf",
            pt[2], gk1)
        pruefe("6 " .. seite .. ": Punkt am Gruppenknopf", pt[3], s[2])
        pruefe("6 " .. seite .. ": x", pt[4], P.Runde(s[3]))
        pruefe("6 " .. seite .. ": y", pt[5], P.Runde(s[4]))
    end

    -- Der Versatz kommt ZUM Grundabstand, er ersetzt ihn nicht.
    wahr("6 Versatz X lässt sich nicht stellen", Zg.Stellen("versatzX", 7))
    wahr("6 Versatz Y lässt sich nicht stellen", Zg.Stellen("versatzY", -3))
    wahr("6 zurück auf rechts", Zg.Stellen("seite", "rechts"))
    local pt = zk1._punkte[1]
    pruefe("6 Versatz X kommt nicht zum Grundabstand", pt[4], P.Runde(4 + 7))
    pruefe("6 Versatz Y kommt nicht an", pt[5], P.Runde(-3))
    -- Und oben/unten haben KEINEN Grundabstand -- so steht es im
    -- Vorgänger, und der Versatz ist der Weg zu Luft.
    wahr("6 auf oben", Zg.Stellen("seite", "oben"))
    pruefe("6 oben hat einen Grundabstand bekommen",
        zk1._punkte[1][4], P.Runde(0 + 7))

    -- Unsinn wird abgewiesen, und zwar OHNE etwas zu ändern.
    pruefe("6 eine erfundene Seite wird angenommen",
        Zg.Stellen("seite", "schraeg"), false)
    pruefe("6 die erfundene Seite ist angekommen", Zg.Seite(), "oben")
    pruefe("6 ein Text als Versatz wird angenommen",
        Zg.Stellen("versatzX", "viel"), false)
    pruefe("6 ein Versatz jenseits der Grenze wird angenommen",
        Zg.Stellen("versatzX", 5000), false)
    pruefe("6 \"an\" nimmt eine Zeichenkette an",
        Zg.Stellen("an", "ja"), false)

    Zg.Stellen("versatzX", 0)
    Zg.Stellen("versatzY", 0)
    Zg.Stellen("seite", "rechts")
end

-------------------------------------------------
-- 7. DER TAKT
--
-- Diese Einheiten bekommen KEINE eigenen Ereignisse -- jedes
-- Auffrischen in Sana geht über das Verzeichnis nachEinheit, und
-- für "party1target" feuert nichts. Also ein Takt, 0,25 s, NUR für
-- sichtbare Knöpfe.
-------------------------------------------------
local gerufen = {}
do
    local echt = K.Auffrischen
    K.Auffrischen = function(knopf, was)
        gerufen[#gerufen + 1] = {knopf = knopf, was = was}
        return echt(knopf, was)
    end
end

local function Zaehlen(knopf, was)
    local n = 0
    for _, e in ipairs(gerufen) do
        if e.knopf == knopf and (was == nil or e.was == was) then n = n + 1 end
    end
    return n
end

do
    wahr("7 der Takt läuft nicht, obwohl die Sache an ist", Zg.TaktLaeuft())
    wahr("7 kein OnUpdate am Taktrahmen",
        type(Zg.taktRahmen._skripte.OnUpdate) == "function")
    pruefe("7 der Takt ist nicht 0,25 s", Zg.TAKT_ZEIT, 0.25)

    -- WAS er auffrischt: die Unterteile, die ohne Ereignis veralten.
    local teile = {}
    for _, w in ipairs(Zg.TaktTeile()) do teile[w] = true end
    for _, w in ipairs({"leben", "ressource", "kraft"}) do
        wahr("7 der Takt frischt \"" .. w .. "\" nicht auf", teile[w])
    end
    -- UND die Quellen, die Module angemeldet haben -- abgeleitet und
    -- nicht abgeschrieben. Module/Aggro.lua meldet "aggro" mit einem
    -- Ereignis an, das einen Zielknopf nie findet.
    -- SEIT 0.168.9 NUR, WENN DIE VORLAGE SIE BENUTZT (Revision Fund
    -- 4.3): vorher lief jede der rund dreißig Quellen je Zielknopf
    -- viermal je Sekunde durch alle Module.
    do
        local Vl = S.kern.vorlage
        local liste = Vl.Indikatoren("gruppenziel")
        local hat = false
        for _, e in ipairs(liste) do
            if e.quelle == "aggro" and e.an ~= false then hat = true end
        end
        pruefe("7 der Takt und die Vorlage sind sich über \"aggro\" uneins",
            teile["aggro"] == true, hat)
        -- Eine Quelle, die keiner benutzt, läuft nicht mit ...
        local fremd = nil
        local benutzt = {}
        for _, e in ipairs(liste) do
            if type(e.quelle) == "string" and e.an ~= false then benutzt[e.quelle] = true end
        end
        for name, b in pairs(S.rahmen.indikator.quellen) do
            if not benutzt[name] and type(b.ereignisse) == "table"
                and #b.ereignisse > 0 and not teile[name] then fremd = name end
        end
        wahr("7 keine unbenutzte Quelle mit Ereignis gefunden -- der Fall prüft nichts",
            fremd ~= nil)
        -- ... bis ein Indikator sie bekommt und die Vorlage das meldet.
        if fremd then
            liste[#liste + 1] = {kennung = "takt_probe", art = "text",
                quelle = fremd, an = true}
            Vl.Geaendert("gruppenziel")
            local nach = {}
            for _, w in ipairs(Zg.TaktTeile()) do nach[w] = true end
            wahr("7 die neu benutzte Quelle \"" .. fremd .. "\" fehlt im Takt",
                nach[fremd])
            liste[#liste] = nil
            Vl.Geaendert("gruppenziel")
            nach = {}
            for _, w in ipairs(Zg.TaktTeile()) do nach[w] = true end
            pruefe("7 die wieder entfernte Quelle läuft weiter mit",
                nach[fremd], nil)
        end
    end
    -- Und NICHT, was sich nur mit dem Ziel selbst ändert oder was
    -- Geometrie ist: das käme von der Oberfläche.
    for _, w in ipairs({"groesse", "aussehen", "indikatoren", "auren"}) do
        pruefe("7 der Takt frischt \"" .. w .. "\" auf -- das veraltet nicht",
            teile[w], nil)
    end

    -- NUR SICHTBARE. party2 hat kein Ziel (welt.vorhanden), sein
    -- Zielknopf ist darum von RegisterUnitWatch versteckt worden.
    local sichtbar, versteckt = nil, nil
    for gk, zk in pairs(Zg.knoepfe) do
        if gk.zustand.charakter == "party2" then versteckt = zk end
        if gk.zustand.charakter == "party1" then sichtbar = zk end
    end
    wahr("7 kein Zielknopf für party1 gefunden", sichtbar ~= nil)
    wahr("7 kein Zielknopf für party2 gefunden", versteckt ~= nil)
    if versteckt then
        pruefe("7 der Zielknopf eines Mitglieds ohne Ziel ist sichtbar",
            versteckt:IsShown(), false)
    end
    if sichtbar then
        pruefe("7 der Zielknopf eines Mitglieds MIT Ziel ist versteckt",
            sichtbar:IsShown(), true)
    end

    gerufen = {}
    Zg.taktRahmen._skripte.OnUpdate(Zg.taktRahmen, 0.25)
    if sichtbar and versteckt then
        pruefe("7 der sichtbare Knopf wird nicht aufgefrischt",
            Zaehlen(sichtbar, "leben") > 0, true)
        pruefe("7 der sichtbare Knopf bekommt \"ressource\" nicht",
            Zaehlen(sichtbar, "ressource") > 0, true)
        pruefe("7 der VERSTECKTE Knopf wird aufgefrischt",
            Zaehlen(versteckt), 0)
    end

    -- Und er läuft NICHT bei jedem OnUpdate durch: unter 0,25 s
    -- geschieht nichts.
    gerufen = {}
    Zg.taktRahmen._skripte.OnUpdate(Zg.taktRahmen, 0.05)
    pruefe("7 der Takt frischt schon nach 0,05 s auf",
        sichtbar and Zaehlen(sichtbar) or 0, 0)
    Zg.taktRahmen._skripte.OnUpdate(Zg.taktRahmen, 0.21)
    wahr("7 der Takt frischt nach 0,26 s nicht auf",
        sichtbar and Zaehlen(sichtbar) > 0)

    -- EIN OnUpdate, DER NICHTS TUT, LAEUFT TROTZDEM SECHZIGMAL JE
    -- SEKUNDE. Also muss das Skript beim Abschalten WEG sein.
    wahr("7 Abschalten schlägt fehl", Zg.Stellen("an", false))
    pruefe("7 der Takt läuft nach dem Abschalten weiter",
        Zg.TaktLaeuft(), false)
    pruefe("7 das OnUpdate hängt nach dem Abschalten noch",
        Zg.taktRahmen._skripte.OnUpdate, nil)

    -- EINMAL ERZEUGT, NIE ZERSTOERT: die Knöpfe bleiben, aber leer
    -- und versteckt.
    pruefe("7 ein Zielknopf wurde weggeworfen", Anzahl(), 5)
    for _, zk in pairs(Zg.knoepfe) do
        pruefe("7 ein abgeschalteter Zielknopf trägt noch eine Einheit",
            zk.zustand.charakter, nil)
        pruefe("7 ein abgeschalteter Zielknopf hat noch die Wache",
            zk._wache, false)
        pruefe("7 ein abgeschalteter Zielknopf ist noch sichtbar",
            zk:IsShown(), false)
    end
    -- Und wieder an: dieselben Knöpfe, wieder mit Einheit.
    local vorher = {}
    for gk, zk in pairs(Zg.knoepfe) do vorher[gk] = zk end
    wahr("7 wieder anschalten schlägt fehl", Zg.Stellen("an", true))
    pruefe("7 nach dem Wiederanschalten gibt es neue Knöpfe", Anzahl(), 5)
    for gk, zk in pairs(Zg.knoepfe) do
        pruefe("7 ein Zielknopf wurde neu angelegt", zk, vorher[gk])
        pruefe("7 ein Zielknopf hat seine Einheit nicht zurück",
            zk.zustand.charakter, Zg.ZielEinheit(gk.zustand.charakter))
    end
    wahr("7 der Takt läuft nach dem Wiederanschalten nicht",
        Zg.TaktLaeuft())
end

-------------------------------------------------
-- 8. DIE REPARATUR
--
-- Im Vorgänger trug der eigene Knopf nach einem Umsortieren
-- "party4target" statt "target" -- er zeigte das Ziel eines anderen.
-- In Sana ist die Lücke dieselbe, nur an anderer Stelle:
-- Kampf.Nachholen läuft mit pairs, und ob
-- "knopf:charakter:..." oder "gruppenziel:nachziehen" zuerst
-- nachgeholt wird, steht nicht fest.
-------------------------------------------------
do
    local gk = G.knoepfe[1]
    local zk = Zg.knoepfe[gk]
    local richtig = zk.zustand.charakter

    -- Einen falschen Token aufzwingen -- genau der Zustand nach einem
    -- Umsortieren in falscher Reihenfolge.
    K.Charakter(zk, "party4target")
    pruefe("8 der falsche Token sitzt gar nicht",
        zk.zustand.charakter, "party4target")

    -- Unter zwei Sekunden passiert NICHTS: eine Reparatur bei jedem
    -- Takt wäre eine Schleife über alle Knöpfe viermal je Sekunde.
    Zg.taktRahmen._skripte.OnUpdate(Zg.taktRahmen, 0.25)
    pruefe("8 die Reparatur läuft schon nach 0,25 s",
        zk.zustand.charakter, "party4target")
    pruefe("8 die Reparaturzeit ist nicht 2 s", Zg.REPARATUR_ZEIT, 2)

    Zg.taktRahmen._skripte.OnUpdate(Zg.taktRahmen, 2)
    pruefe("8 der falsche Token wurde nicht repariert",
        zk.zustand.charakter, richtig)
    pruefe("8 das Attribut unit wurde nicht mitrepariert",
        zk:GetAttribute("unit"), richtig)

    -- Steht alles richtig, tut die Reparatur NICHTS -- sonst würde
    -- sie alle zwei Sekunden jeden Knopf neu zuweisen.
    pruefe("8 die Reparatur weist zu, obwohl alles stimmt",
        Zg.Reparieren(), 0)

    -- Und ein Zielknopf, dessen Besitzer leer ist, wird geleert.
    local gk5 = G.knoepfe[5]
    local zk5 = Zg.knoepfe[gk5]
    local charakter5 = gk5.zustand.charakter
    K.Charakter(gk5, nil)
    pruefe("8 der Zielknopf eines leeren Besitzers wird nicht geleert",
        Zg.Reparieren() > 0, true)
    pruefe("8 der Zielknopf eines leeren Besitzers trägt noch etwas",
        zk5.zustand.charakter, nil)
    K.Charakter(gk5, charakter5)
    Zg.Nachziehen()
end

-------------------------------------------------
-- 9. UNIT_TARGET frischt NUR DEN EINEN Knopf ganz auf
-------------------------------------------------
do
    local zielVonParty1, zielVonParty3 = nil, nil
    for gk, zk in pairs(Zg.knoepfe) do
        if gk.zustand.charakter == "party1" then zielVonParty1 = zk end
        if gk.zustand.charakter == "party3" then zielVonParty3 = zk end
    end

    gerufen = {}
    pruefe("9 niemand hoert auf UNIT_TARGET",
        Feuern(welt, "UNIT_TARGET", "party1") > 0, true)
    if zielVonParty1 and zielVonParty3 then
        -- GANZ auffrischen: der Token bleibt, aber dahinter steht ein
        -- anderer Charakter -- Name, Klassenfarbe, Leben, alles.
        wahr("9 der betroffene Zielknopf wird nicht ganz aufgefrischt",
            Zaehlen(zielVonParty1, nil) > 0)
        local ganz = false
        for _, e in ipairs(gerufen) do
            if e.knopf == zielVonParty1 and e.was == nil then ganz = true end
        end
        wahr("9 der betroffene Zielknopf wird nur teilweise aufgefrischt",
            ganz)
        pruefe("9 ein FREMDER Zielknopf wird mitaufgefrischt",
            Zaehlen(zielVonParty3), 0)
    end

    -- Ein Token, auf dem kein Zielknopf hängt, kostet nichts.
    pruefe("9 ein fremder Token trifft einen Zielknopf",
        Zg.ZielGewechselt("raid17"), 0)
    -- Ein GEHEIMER Token darf nicht durchreichen: ein Vergleich damit
    -- wirft, und ein Geheimwert als Tabellenschlüssel auch.
    laeuft("9 ein geheimer Token wirft",
        Feuern, welt, "UNIT_TARGET", "GEHEIM")
end

-------------------------------------------------
-- 10. IM KAMPF ENTSTEHT NICHTS UND WIRD NICHTS VERSCHOBEN
--
-- Anlegen, Ausrichten, Ein- und Ausblenden sind auf einem
-- geschützten Knopf im Kampf verboten -- und der Aurenbehälter an
-- einem neuen Knopf darf im Kampf gar nicht entstehen (die Attrappe
-- wirft dort, wie das Spiel). Darum läuft NachziehenJetzt GANZ durch
-- Kern/Kampf.
--
-- In einer EIGENEN Welt, und zwar so, dass die Gruppenknoepfe ihre
-- Einheiten schon haben, wenn der Kampf beginnt: sonst entstuende
-- auch ohne das Aufschieben nichts, und die Probe bewiese nichts.
-------------------------------------------------
do
    local welt3 = Welt()
    local ok3, S3, u3 = pcall(Stube.Laden, WURZEL, DATEIEN, welt3)
    if not ok3 then
        melde("10 drittes Laden wirft: " .. tostring(S3))
    else
        Feuern(welt3, "PLAYER_LOGIN")
        Feuern(welt3, "PLAYER_ENTERING_WORLD")
        local Zg3 = S3.rahmen.gruppenziel
        local G3 = S3.rahmen.gruppe
        local function Anzahl3()
            local n = 0
            for _ in pairs(Zg3.knoepfe) do n = n + 1 end
            return n
        end

        pruefe("10 ohne Kampf schon Zielknoepfe", Anzahl3(), 0)
        wahr("10 die Gruppenknoepfe haben keine Einheiten",
            #G3.knoepfe > 0 and G3.knoepfe[1].zustand.charakter ~= nil)

        welt3.kampf = true
        wahr("10 Anschalten im Kampf schlägt fehl", Zg3.Stellen("an", true))
        pruefe("10 im KAMPF ist ein Zielknopf entstanden", Anzahl3(), 0)
        -- Vorgemerkt, nicht verworfen.
        wahr("10 nichts vorgemerkt",
            S3.kern.kampf.offen["gruppenziel:nachziehen"] ~= nil)
        -- Auch ein Rosterwechsel im Kampf legt nichts an.
        Feuern(welt3, "GROUP_ROSTER_UPDATE")
        pruefe("10 ein Rosterwechsel im Kampf legt Zielknoepfe an",
            Anzahl3(), 0)

        welt3.kampf = false
        Feuern(welt3, "PLAYER_REGEN_ENABLED")
        pruefe("10 nach dem Kampf ist nichts nachgeholt worden",
            Anzahl3(), #G3.knoepfe)

        -- UND DIE GEOMETRIE: im Kampf wird nicht verschoben.
        local gk3 = G3.knoepfe[1]
        local zk3 = Zg3.knoepfe[gk3]
        pruefe("10 der Zielknopf steht nicht rechts", zk3._punkte[1][1],
            "TOPLEFT")
        welt3.kampf = true
        wahr("10 die Seite lässt sich im Kampf nicht stellen",
            Zg3.Stellen("seite", "links"))
        pruefe("10 im KAMPF verschoben", zk3._punkte[1][1], "TOPLEFT")
        welt3.kampf = false
        Feuern(welt3, "PLAYER_REGEN_ENABLED")
        pruefe("10 nach dem Kampf nicht verschoben", zk3._punkte[1][1],
            "TOPRIGHT")

        -- Und ein Beitritt im Kampf: der neue Gruppenknopf bekommt
        -- seinen Zielknopf nach dem Kampf, nicht nie.
        welt3.kampf = true
        welt3.gruppe = 5
        welt3.schlachtzug = true
        welt3.vorhanden = nil        -- im Schlachtzug gibt es alles
        Feuern(welt3, "GROUP_ROSTER_UPDATE")
        welt3.kampf = false
        Feuern(welt3, "PLAYER_REGEN_ENABLED")
        pruefe("10 nach einem Beitritt im Kampf fehlen Zielknoepfe",
            Anzahl3(), #G3.knoepfe)
        for gk, zk in pairs(Zg3.knoepfe) do
            pruefe("10 ein Zielknopf trägt nach dem Beitritt den falschen Token",
                zk.zustand.charakter, Zg3.ZielEinheit(gk.zustand.charakter))
        end
    end
end

-------------------------------------------------
-- 11. DIE KLICKBELEGUNG WIRKT AUF DEM ZIELKNOPF
--
-- Je Rahmen eine eigene Liste, seit 0.12.0 -- also muss eine Zeile,
-- die NUR in der Liste des Zielrahmens steht, am Zielknopf ankommen
-- und am Gruppenknopf NICHT.
-------------------------------------------------
do
    local gk = G.knoepfe[1]
    local zk = Zg.knoepfe[gk]
    -- Taste 4 steht in keiner Vorgabezeile.
    local neu = Zk.Hinzufuegen(RAHMEN, {["taste"] = 4, ["vorsatz"] = "",
                                        ["art"] = "ziel"})
    wahr("11 die Zeile liess sich nicht anhängen", neu ~= nil)
    Zk.Anwenden(zk)
    Zk.Anwenden(gk)
    wahr("11 die Zeile des Zielrahmens kommt am Zielknopf nicht an",
        zk:GetAttribute("type4") ~= nil)
    pruefe("11 die Zeile des Zielrahmens kommt am GRUPPENKNOPF an",
        gk:GetAttribute("type4"), nil)
    -- Und die Vorgabezeilen sind auch da.
    wahr("11 der Zielknopf hat keine Belegung für den Linksklick",
        zk:GetAttribute("type1") ~= nil)
    Zk.Entfernen(RAHMEN, #Zk.Liste(RAHMEN))
end

-------------------------------------------------
-- 12. DIE SEITE "GRUPPE" BLEIBT UNTER 440
--
-- GEMESSEN und nicht gerechnet: F.Hinweis bestimmt seine Höhe über
-- GetStringHeight. Die Seite stand vor dieser Runde bei 210.
-------------------------------------------------
local NUTZBAR = 440
do
    pruefe("12 die Seite gruppe öffnet nicht", F.Oeffnen("gruppe"), true)
    local seite = F.Teil("gruppe")
    wahr("12 die Seite gruppe ist nicht gebaut", seite and seite.gebaut)
    if seite and seite.inhalt then
        local hoch = -(seite.inhalt._sanaY or 0)
        print(string.format("   Seite %-11s Höhe %3d von %d", "gruppe",
            hoch, NUTZBAR))
        if hoch > NUTZBAR then
            melde("12 die Seite gruppe ist zu hoch: " .. hoch)
        end
        -- Und die Bedienelemente sind wirklich da: eine Seite, die
        -- unter 440 bleibt, weil sie nichts baut, wäre auch grün.
        local function Sammeln(eltern, treffer)
            treffer = treffer or {}
            for _, b in ipairs(eltern._sanaBausteine or {}) do
                treffer[#treffer + 1] = b
                for _, fach in ipairs(b._sanaFaecher or {}) do
                    Sammeln(fach, treffer)
                end
            end
            return treffer
        end
        local bausteine = Sammeln(seite.inhalt)
        print(string.format("   Seite gruppe: %d Bausteine", #bausteine))
        -- Die Zahl der BAUSTEINE gilt auf beiden Wegen, auch ohne
        -- Blizzards Vorlagen: zwei Überschriften, zwei Trenner, zwei
        -- Hinweise, VIER Spaltenreihen mit je zwei Fächern und deren
        -- NEUN Bedienelemente.
        --
        -- 18 WAREN ES BIS 0.18.0. Seit 0.19.0 kommt die Reihe "nach
        -- Rollen sortieren" dazu: die Reihe selbst, ihr Haken und der
        -- Rollenstreifen -- drei Bausteine mehr.
        pruefe("12 nicht so viele Bausteine wie erwartet", #bausteine, 23)  -- 23 seit 0.153.0: "Gruppe mit Reiter"; 22 seit 0.135.0: die Skalierung steht auf der Seite Unitframes;  -- 24 seit 0.132.1: aufgeräumt, Dreispaltenraster;  -- 25 seit 0.131.0: drei Haken allein/5er/Schlachtzug, der Trenner ist weg;  -- 22 seit 0.125.0: Eigene Skala
        if not KARG then
            -- MIT Blizzards Vorlagen tragen die Bausteine ihre Art:
            -- DREI Haken (senkrecht anordnen, nach Rollen sortieren,
            -- Ziel zeigen), eine Liste (Seite), fünf Regler
            -- (jeBlock, zwei Abstaende, zwei Versätze). Ohne
            -- Vorlagen fallen alle drei auf Knöpfe zurück und
            -- heissen anders -- dann trägt nur die Zahl oben.
            --
            -- DER ROLLENSTREIFEN STEHT IN KEINER DIESER ZAHLEN, und
            -- das ist richtig: er baut KEINE Blizzard-Vorlage ein
            -- (ein Button und drei Texturen gibt es auf jedem
            -- Client), trägt also auf beiden Wegen dasselbe. Er
            -- liegt unter halter.knopf und wird unten eigens
            -- gezählt.
            local haken, listen, regler = 0, 0, 0
            for _, b in ipairs(bausteine) do
                if b.haken then haken = haken + 1 end
                if b.liste then listen = listen + 1 end
                if b.regler then regler = regler + 1 end
            end
            pruefe("12 nicht sieben Haken auf der Seite", haken, 7)  -- 0.153.0: "Gruppe mit Reiter"; 0.131.0: drei dazu
            pruefe("12 nicht eine Auswahl auf der Seite", listen, 1)
            pruefe("12 nicht fünf Regler auf der Seite", regler, 5)  -- 0.135.0: ohne Eigene Skalierung;  -- 6 seit 0.125.0: Eigene Skala
        end

        -- DER ROLLENSTREIFEN IST DA, auf BEIDEN Wegen -- auch mit
        -- KARG=1. Ohne diese Probe wäre die Baustein-Zahl oben auch
        -- erreicht, wenn der Streifen ein leerer Rahmen wäre.
        do
            local streifen = 0
            for _, b in ipairs(bausteine) do
                if type(b.symbole) == "table" and b.streifen then
                    streifen = streifen + 1
                    pruefe("12 der Streifen trägt nicht drei Symbole",
                        #b.symbole, 3)
                    pruefe("12 der Streifen ist kein bedienbares Teil",
                        b.knopf, b.streifen)
                end
            end
            pruefe("12 nicht genau ein Rollenstreifen auf der Seite",
                streifen, 1)
        end
    end
end

-------------------------------------------------
-- 12b. DER BERICHT
--
-- Ein Bericht, den niemand faehrt, wirft im Spiel beim ersten
-- /sana gruppenziel -- und er ist hier mehr als Zierde: ob
-- RegisterUnitWatch den Knopf wirklich zeigt und ob jeder den Token
-- seines Besitzers trägt, ist NUR im Spiel zu sehen.
-------------------------------------------------
do
    local ok, zeilen = pcall(Zg.Bericht)
    wahr("12b der Bericht wirft", ok)
    if ok then
        wahr("12b der Bericht ist leer", type(zeilen) == "table" and #zeilen > 0)
        -- Er muss je Knopf eine Zeile tragen, sonst sagt er nichts
        -- über den Zustand, den nur das Spiel zeigt.
        wahr("12b der Bericht nennt nicht jeden Knopf", #zeilen >= 5 + 3)
    end
    laeuft("12b /sana gruppenziel wirft", u.SlashCmdList["SANA"], "gruppenziel")
    laeuft("12b /sana gruppenziel neu wirft",
        u.SlashCmdList["SANA"], "gruppenziel neu")
end

-------------------------------------------------
-- 13. OHNE DIE ZIELE DER BEGLEITER
--
-- Das hat der Nutzer NICHT gewählt. Ein "pettarget" irgendwo wäre
-- also ein Rahmen, den niemand verlangt hat -- und er kostet jeden
-- Knopf.
-------------------------------------------------
do
    for _, zk in pairs(Zg.knoepfe) do
        local einheit = zk.zustand.charakter
        if type(einheit) == "string" and einheit:match("pet") then
            melde("13 ein Zielknopf traegt \"" .. einheit .. "\"")
        end
    end
    local p = io.popen('grep -c "pettarget" "' .. WURZEL
        .. '/Rahmen/Gruppenziel.lua" 2>/dev/null || true')
    local n = tonumber((p:read("*l") or "0")) or 0
    p:close()
    -- Genau EINE Nennung, und die steht im Kommentar am Dateiende
    -- ("wer danach sucht, sucht umsonst").
    if n > 1 then
        melde("13 \"pettarget\" steht " .. n .. " Mal in Gruppenziel.lua")
    end
end

print(fehler == 0 and "gruppenziel_dry: alles gut"
    or ("gruppenziel_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
