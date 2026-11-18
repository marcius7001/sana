--[[
Trockenlauf: DIE VERERBUNG (0.16.0).

Verlangt war: "dann hätte ich noch gern eine Verbungsfunktion, zum
Beispiel Zielframe gleiches Design wie Player die Klickzauber aber
nicht vererben".

Entschieden war dazu:

  1. LEBENDIG, nicht abschreiben -- ändert sich die Quelle, ändert
     sich der Erbe mit. Der Erbe hat in dem Bereich keine eigenen
     Werte; seine Seite zeigt sie und lässt sie NICHT ändern.
  2. JE BEREICH EINZELN -- die fünf -- UND zusätzlich die Vorlage
     (Knopfmasse und Indikatorenliste). Also sechs vererbbare Dinge
     je Rahmen.

Das Datenmodell prüft Pruefung/kern_dry.lua (Abschnitt E): Vorgabe,
Tabellengleichheit, Ketten, Kreise, unbekannte Quellen, Sp.Setzen.
HIER steht, was darüber liegt:

  * die VORLAGE erbt mit, und ihre schreibenden Wege verweigern;
  * eine Änderung an der Quelle kommt AM KNOPF an, nicht nur in der
    Datenbank;
  * die Seite "Vererbung" baut, bietet den eigenen Rahmen nicht an,
    bietet eine Kreisquelle nicht an, und das Wählen wirkt;
  * eine geerbte Seite ist GESPERRT und zeigt trotzdem die Werte der
    Quelle;
  * UND DER RIEGEL IM DATENMODELL: der Rückruf eines gesperrten
    Reglers wird unmittelbar gerufen (die Attrappe lässt das zu, im
    Spiel genügt ein Tastendruck), und der Abschnitt der Quelle
    ändert sich trotzdem nicht. Eine gesperrte Oberfläche ist eine
    Zusage, kein Beweis.
  * jede Seite bleibt unter 440 -- auch mit Vererbung an.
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
-- Lesbare Zahlen und nicht GEHEIM: gemessen wird der Eckradius AM
-- KNOPF, und der Lebensbalken muss dafür durchlaufen.
local welt = {print = function() end, gruppe = 5, leben = 70,
              lebenMax = 100, name = "Nolaf", klasse = "PRIEST",
              kraftTyp = 0, kraftToken = "MANA", zeiger = {0, 0},
              keineVorlagen = KARG}
local S, u = Stube.Laden(WURZEL, AusToc(TOC), welt)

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

local Sp = S.kern.speicher
local V = S.kern.vorlage
local F = S.oberflaeche.fenster
local K = S.rahmen.knopf
local Zk = S.klick
-- SEIT 0.57.0 IST 440 NUR NOCH DIE UNTERGRENZE. F.NutzHoehe() haengt
-- an der Kopfhoehe und die am umgebrochenen Beschreibungstext, also am
-- FENSTER -- mit der breiteren Vorgabe braucht dieselbe Beschreibung
-- eine Zeile weniger und unten ist mehr Platz. Gefragt statt
-- abgeschrieben; was die Prüfung meint, ist "keine Seite laeuft unten
-- hinaus".
local NUTZBAR = 440

-- Alles eigen, komme was wolle: ein Lauf, der auf einer geerbten
-- Datenbank anfängt, prüft nicht das, was er zu prüfen behauptet.
local function AllesEigen()
    for _, r in ipairs(Sp.RAHMEN) do
        for _, was in ipairs(Sp.ERBBAR) do Sp.Erben(r, was, nil) end
    end
end
AllesEigen()

-- Jeden Baustein unter eltern einsammeln, durch Spaltenfächer
-- hindurch -- derselbe Weg wie F.Alles und F.SperrenAlle.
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

local function MitFeld(eltern, feld)
    local treffer = {}
    for _, b in ipairs(Sammeln(eltern)) do
        if b[feld] then treffer[#treffer + 1] = b end
    end
    return treffer
end

-- FLACH, ohne in die Fächer zu steigen. Seit 0.34.0 ist "Aussehen"
-- eine Laschenseite: die Rahmenauswahl steht auf der SEITE, die
-- Einstellungen im FACH der jeweiligen Lasche. Wer die Auswahl mit
-- MitFeld suchte, fand auch die Auswahllisten der Laschen (Randart,
-- Schattenart) und drehte danach an der falschen Schraube.
local function FlachMitFeld(eltern, feld)
    local treffer = {}
    for _, b in ipairs((eltern and eltern._sanaBausteine) or {}) do
        if b[feld] then treffer[#treffer + 1] = b end
    end
    return treffer
end

-- Einen Rahmen über die Rahmenauswahl der SEITE wählen. Eine
-- Prüfung, die die Oberfläche umgeht, prüft die Oberfläche nicht.
local function RahmenStellen(baustein, wert)
    local w = baustein and baustein.liste
    if not w then return false end
    if type(w.Klicken) == "function" and (w._erzeuger or w.sanaMenue) then
        w:Klicken(wert)
        return F.Rahmen() == wert
    end
    if w._skripte and w._skripte.OnClick then
        for _ = 1, 12 do
            if F.Rahmen() == wert then return true end
            w._skripte.OnClick(w)
        end
    end
    return F.Rahmen() == wert
end

-------------------------------------------------
-- 1. DIE VORLAGE ERBT MIT
-------------------------------------------------
wahr("1 V.Quelle fehlt", type(V.Quelle) == "function")
wahr("1 V.Geerbt fehlt", type(V.Geerbt) == "function")
pruefe("1 Vorgabe: die Vorlage ist geerbt", V.Geerbt("ziel"), false)

local eigenZiel = V.Holen("ziel")
wahr("1 keine eigene Vorlage für ziel", type(eigenZiel) == "table")

pruefe("1 Sp.Erben nimmt die Vorlage nicht an",
    Sp.Erben("ziel", "vorlage", "spieler"), true)
pruefe("1 V.Geerbt sagt nein", V.Geerbt("ziel"), true)
pruefe("1 V.Quelle nennt die falsche Vorlage", V.Quelle("ziel"), "spieler")

-- TABELLENGLEICHHEIT, nicht Wertegleichheit: sonst ist "lebendig"
-- nicht geprüft.
wahr("1 V.Holen gibt nicht die Vorlage der Quelle",
    V.Holen("ziel") == V.Holen("spieler"))
wahr("1 V.Indikatoren gibt nicht die Liste der Quelle",
    V.Indikatoren("ziel") == V.Indikatoren("spieler"))
wahr("1 V.Holen gibt noch die eigene Vorlage",
    V.Holen("ziel") ~= eigenZiel)

-- Die Maße kommen mit.
V.MassSetzen("spieler", "breite", 155)
pruefe("1 die Breite der Quelle kommt beim Erben nicht an",
    V.Holen("ziel")["breite"], 155)

-------------------------------------------------
-- 2. DIE SCHREIBENDEN WEGE VERWEIGERN
--
-- Schrieben sie durch, aenderte der Nutzer beim Bearbeiten DES ERBEN
-- still die QUELLE -- und damit jeden anderen Erben derselben Quelle
-- gleich mit. Das ist der Fehler, den "lebendig" am ehesten erzeugt,
-- und er ist nicht zurückzunehmen.
--
-- Gemessen wird an der LISTE DER QUELLE und über Sp.Abdruck, nicht
-- am Rückgabewert allein: "hat false gesagt" und "hat nichts
-- geändert" sind zwei Behauptungen.
-------------------------------------------------
local quelleListe = V.Indikatoren("spieler")
local vorZahl = #quelleListe
local ersteKennung = quelleListe[1] and quelleListe[1].kennung
wahr("2 die Quellvorlage hat keinen Indikator", ersteKennung ~= nil)

local function Unveraendert(was)
    pruefe("2 " .. was .. ": die Liste der Quelle ist länger geworden",
        #V.Indikatoren("spieler"), vorZahl)
end

local ok2, grund2 = V.Hinzufuegen("ziel", {art = "text"})
pruefe("2 V.Hinzufuegen schreibt auf einer geerbten Vorlage", ok2, false)
wahr("2 V.Hinzufuegen nennt keinen Grund", type(grund2) == "string")
Unveraendert("Hinzufuegen")

local vorherArt = ersteKennung and V.Finden("spieler", ersteKennung).art
local ok3, grund3 = V.Setzen("ziel", ersteKennung, "art", "kasten")
pruefe("2 V.Setzen schreibt auf einer geerbten Vorlage", ok3, false)
wahr("2 V.Setzen nennt keinen Grund", type(grund3) == "string")
pruefe("2 V.Setzen hat die Quelle doch geändert",
    V.Finden("spieler", ersteKennung).art, vorherArt)

local ok4 = V.Entfernen("ziel", ersteKennung)
pruefe("2 V.Entfernen entfernt auf einer geerbten Vorlage", ok4, false)
Unveraendert("Entfernen")
wahr("2 V.Entfernen hat den Eintrag doch weggenommen",
    V.Finden("spieler", ersteKennung) ~= nil)

local ok5 = V.Verschieben("ziel", ersteKennung, 1)
pruefe("2 V.Verschieben verschiebt auf einer geerbten Vorlage", ok5, false)
pruefe("2 V.Verschieben hat die Reihenfolge geändert",
    V.Indikatoren("spieler")[1].kennung, ersteKennung)

local ok6 = V.MassSetzen("ziel", "breite", 99)
pruefe("2 V.MassSetzen schreibt auf einer geerbten Vorlage", ok6, false)
pruefe("2 V.MassSetzen hat die Breite der Quelle geändert",
    V.Holen("spieler")["breite"], 155)

-- GEGENPROBE: auf einer EIGENEN Vorlage gehen alle fünf Wege. Ohne
-- sie wäre ein Riegel, der immer verweigert, auch grün.
do
    pruefe("2 fokus erbt die Vorlage schon", V.Geerbt("fokus"), false)
    local vorher = #V.Indikatoren("fokus")
    local neu = V.Hinzufuegen("fokus", {art = "text", kennung = "probe"})
    wahr("2 V.Hinzufuegen geht auf der eigenen Vorlage nicht",
        type(neu) == "table")
    pruefe("2 die eigene Liste ist nicht länger geworden",
        #V.Indikatoren("fokus"), vorher + 1)
    pruefe("2 V.Setzen geht auf der eigenen Vorlage nicht",
        V.Setzen("fokus", "probe", "art", "kasten"), true)
    pruefe("2 V.MassSetzen geht auf der eigenen Vorlage nicht",
        V.MassSetzen("fokus", "breite", 111), true)
    pruefe("2 V.Verschieben geht auf der eigenen Vorlage nicht",
        V.Verschieben("fokus", "probe", -1), true)
    pruefe("2 V.Entfernen geht auf der eigenen Vorlage nicht",
        V.Entfernen("fokus", "probe"), true)
    pruefe("2 die eigene Liste ist nicht wieder kurz",
        #V.Indikatoren("fokus"), vorher)
end

Sp.Erben("ziel", "vorlage", nil)
wahr("2 nach eigen gibt V.Holen noch die Quelle",
    V.Holen("ziel") ~= V.Holen("spieler"))

-------------------------------------------------
-- 3. DIE AENDERUNG DER QUELLE KOMMT AM KNOPF AN
--
-- Bis hierher ist nur geprüft, dass die Tabellen dieselben sind.
-- Dass der Wert von dort bis an den KNOPF kommt -- an die Maske der
-- Balken --, ist eine zweite Behauptung, und es ist die, die der
-- Nutzer sieht.
-------------------------------------------------
do
    AllesEigen()
    local G = S.rahmen.gruppe
    local knopf = G and G.knoepfe and G.knoepfe[1]
    wahr("3 kein Gruppenknopf zum Messen", knopf ~= nil)

    -- Ein anderer Rahmen, der NICHT erbt: die Gegenprobe am
    -- sichtbaren Ergebnis.
    local E = S.rahmen.charakter
    local anderer = E and E.rahmen and E.rahmen["fokus"]
        and E.rahmen["fokus"].knopf

    if knopf and knopf.flaeche then
        Sp.Setzen("spieler", "aussehen", "radius", 7)
        Sp.Setzen("gruppe", "aussehen", "radius", 2)
        if anderer then Sp.Setzen("fokus", "aussehen", "radius", 2) end
        K.AlleAuffrischen("aussehen")
        pruefe("3 der eigene Radius kommt nicht am Knopf an",
            knopf.flaeche._sanaMaske and knopf.flaeche._sanaMaske.radius, 2)

        -- Jetzt erbt der Gruppenrahmen von spieler.
        pruefe("3 Sp.Erben nimmt aussehen nicht an",
            Sp.Erben("gruppe", "aussehen", "spieler"), true)
        K.AlleAuffrischen("aussehen")
        pruefe("3 DER GEERBTE RADIUS KOMMT NICHT AM KNOPF AN",
            knopf.flaeche._sanaMaske and knopf.flaeche._sanaMaske.radius, 7)

        -- Und jetzt die eigentliche Behauptung: die QUELLE ändern,
        -- auffrischen, am Knopf des ERBEN messen.
        Sp.Setzen("spieler", "aussehen", "radius", 12)
        K.AlleAuffrischen("aussehen")
        pruefe("3 DIE AENDERUNG AN DER QUELLE KOMMT NICHT AM KNOPF"
            .. " DES ERBEN AN",
            knopf.flaeche._sanaMaske and knopf.flaeche._sanaMaske.radius, 12)
        -- HIER STAND BIS 0.62.0 EINE ZWEITE MESSUNG DESSELBEN WERTES:
        -- knopf.teile.grund.radius -- der Eckradius am Rundrahmen des
        -- Knopfgrundes. Den Rundrahmen hat Module/Grund mit 0.63.0
        -- abgegeben (er gehört jetzt dem Kasten-Indikator), und was
        -- bleibt, ist die eine MASKE -- die ist drei Zeilen darüber
        -- gemessen. Die Zeile hing zudem in einem "if form then" und
        -- war damit seit dem Rückbau still grün: eine Behauptung, die
        -- nie gestellt wird, ist keine (Regel 13).

        -- GEGENPROBE: ein Rahmen, der NICHT erbt, bleibt stehen.
        if anderer and anderer.flaeche and anderer.flaeche._sanaMaske then
            pruefe("3 ein Rahmen, der nicht erbt, hat sich mitgeaendert",
                anderer.flaeche._sanaMaske.radius, 2)
        end

        -- Und zurück auf eigen: der Knopf nimmt wieder seinen Wert.
        Sp.Erben("gruppe", "aussehen", nil)
        K.AlleAuffrischen("aussehen")
        pruefe("3 nach eigen hängt der Knopf noch an der Quelle",
            knopf.flaeche._sanaMaske.radius, 2)
    end
end

-------------------------------------------------
-- 4. DIE SEITE "VERERBUNG"
-------------------------------------------------
AllesEigen()
laeuft("4 Fenster öffnen", F.Umschalten, true)
pruefe("4 die Seite vererbung ist nicht angemeldet",
    F.seiten["vererbung"] ~= nil, true)

-- Hinter "Klickzauber": das ist die Stelle, an der sie verlangt war.
do
    local nrKlick, nrVererbung
    for i, schluessel in ipairs(F.Seiten()) do
        if schluessel == "klick" then nrKlick = i end
        if schluessel == "vererbung" then nrVererbung = i end
    end
    wahr("4 die Seite vererbung steht nicht hinter klick",
        nrKlick and nrVererbung and nrVererbung == nrKlick + 1)
end

pruefe("4 vererbung öffnet nicht", F.Oeffnen("vererbung"), true)
local vSeite = F.seiten["vererbung"]
wahr("4 vererbung nicht gebaut", vSeite and vSeite.gebaut)

if vSeite and vSeite.inhalt then
    local hoch = -(vSeite.inhalt._sanaY or 0)
    print(string.format("   Seite %-11s Höhe %3d von %d", "vererbung",
        hoch, math.max(NUTZBAR, math.floor(F.NutzHoehe() + 0.5))))
    if hoch > math.max(NUTZBAR, math.floor(F.NutzHoehe() + 0.5)) then
        melde("4 die Seite vererbung ist zu hoch: " .. hoch)
    end

    local listen = MitFeld(vSeite.inhalt, "liste")
    -- Eine Rahmenauswahl und VIER vererbbare Dinge. Zweimal ist eins
    -- aus Sp.ERBBAR gefallen, und beide Male aus demselben Grund:
    -- "auren" 0.20.0 und "ressourcen" 0.53.0 -- ihre Einstellungen
    -- sind Indikatoren und erben über "vorlage".
    -- UND EIN DRITTES MAL, 0.80.0: "aggro" -- seine Farbe ist zum
    -- Indikator gewandert. Eine Rahmenauswahl und DREI vererbbare
    -- Dinge.
    pruefe("4 nicht vier Auswahlen auf der Seite", #listen, 4)

    local rahmenwahl = listen[1]
    wahr("4 die Rahmenauswahl ist gesperrt -- dann kommt man von der"
        .. " geerbten Seite nicht mehr weg",
        rahmenwahl._sanaKeineSperre == true)

    pruefe("4 Wechsel auf ziel", RahmenStellen(rahmenwahl, "ziel"), true)

    -- WAS ANGEBOTEN WIRD und WAS DAS WAEHLEN TUT. Beides muss durch
    -- die Oberfläche gehen, und beide Wege der Auswahl müssen
    -- gefahren werden: mit Blizzards Vorlage ein Menü (Angebot,
    -- Klicken), ohne sie (KARG=1) ein Knopf, der weiterschaltet.
    -- Der Knopf schaltet GENAU durch die waehlbaren Einträge --
    -- also ist die Menge, die er erreicht, dieselbe Liste.
    local function Ist() return Sp.ErbtVon(F.Rahmen(), "aussehen") or "eigen" end

    local function AngebotVon(baustein)
        local w = baustein.liste
        if type(w.Angebot) == "function" and (w._erzeuger or w.sanaMenue) then
            local karte = {}
            for _, e in ipairs(w:Angebot()) do karte[tostring(e.wert)] = true end
            return karte
        end
        if w._skripte and w._skripte.OnClick then
            local karte = {}
            -- Mehr Durchläufe als Einträge, damit der Kreis einmal
            -- ganz herum kommt. Das SCHREIBT dabei in die Datenbank;
            -- aufgeraeumt wird unten.
            for _ = 1, 20 do
                karte[tostring(Ist())] = true
                w._skripte.OnClick(w)
            end
            return karte
        end
        return nil
    end

    local function Stellen(baustein, wert)
        local w = baustein.liste
        if type(w.Klicken) == "function" and (w._erzeuger or w.sanaMenue) then
            w:Klicken(wert)
            return Ist() == wert
        end
        if w._skripte and w._skripte.OnClick then
            for _ = 1, 20 do
                if Ist() == wert then return true end
                w._skripte.OnClick(w)
            end
        end
        return Ist() == wert
    end

    local erste = listen[2]           -- "aussehen"
    local a = AngebotVon(erste)
    wahr("4 die Auswahl gibt ihr Angebot nicht her -- die Probe"
        .. " trifft den gemeinten Gegenstand nicht", a ~= nil)
    if a then
        wahr("4 \"eigen\" wird nicht angeboten", a["eigen"])
        wahr("4 der Spielerrahmen wird nicht angeboten", a["spieler"])
        wahr("4 DER RAHMEN SELBST STEHT IN SEINER EIGENEN LISTE",
            not a["ziel"])
    end

    -- Das Wählen wirkt.
    pruefe("4 das Wählen wirkt nicht", Stellen(erste, "spieler"), true)
    pruefe("4 die Quelle steht nicht in der Datenbank",
        Sp.ErbtVon("ziel", "aussehen"), "spieler")

    -- EINE KREISQUELLE WIRD NICHT ANGEBOTEN. ziel erbt jetzt von
    -- spieler -- auf der Seite des SPIELERRAHMENS darf "ziel" also
    -- nicht in der Liste stehen.
    pruefe("4 Wechsel auf spieler", RahmenStellen(rahmenwahl, "spieler"), true)
    F.Alles(vSeite.inhalt)
    local a2 = AngebotVon(erste)
    if a2 then
        wahr("4 EINE KREISQUELLE WIRD ANGEBOTEN -- besser gar nicht"
            .. " anbieten als anbieten und verweigern",
            not a2["ziel"])
        wahr("4 eine erlaubte Quelle fehlt in der Liste", a2["fokus"])
    end
    -- Beim Durchschalten hat der Rückfallknopf gesetzt, was er
    -- erreicht hat: wieder auf eigen.
    Sp.Erben("spieler", "aussehen", nil)
    -- Und verweigern muss Sp.Erben trotzdem: eine Datenbank wird
    -- auch von Hand bearbeitet.
    pruefe("4 Sp.Erben nimmt die Kreisquelle an",
        (Sp.Erben("spieler", "aussehen", "ziel")), false)

    -- Zurück auf eigen, über die Seite.
    pruefe("4 Wechsel zurück auf ziel",
        RahmenStellen(rahmenwahl, "ziel"), true)
    F.Alles(vSeite.inhalt)
    pruefe("4 \"eigen\" laesst sich nicht waehlen",
        Stellen(erste, "eigen"), true)
    pruefe("4 \"eigen\" raeumt die Quelle nicht weg",
        Sp.ErbtVon("ziel", "aussehen"), nil)
end

-------------------------------------------------
-- 5. EINE GEERBTE SEITE IST GESPERRT -- UND ZEIGT DIE WERTE DER
--    QUELLE
--
-- Dazu der RIEGEL IM DATENMODELL: der Rückruf des gesperrten
-- Reglers wird unmittelbar gerufen. Die Attrappe lässt das zu
-- (SetValue feuert den registrierten Rückruf, gleich ob die Maus an
-- ist), im Spiel genügt ein Tastendruck oder ein zweites Addon.
-- Danach darf sich der Abschnitt der QUELLE nicht geändert haben.
--
-- SEIT 0.78.0 STEHT DAS IN Pruefung/designer_dry.lua, Abschnitt 17.
-- Gemessen wurde es an der Seite "Aussehen" und ihrem einen Regler,
-- dem Eckradius; der steht jetzt im Designer, und die Seite gibt es
-- nicht mehr. Die fünf Fragen (gesperrt, zeigt die Quelle, frischt
-- weiter auf, der Riegel hält, die Beschriftung sagt es) sind mit
-- ihm gezogen. Dass eine GANZE Seite sperrt und die Rahmenauswahl
-- frei bleibt, misst weiter 5g an "Aggro" und Abschnitt 6 an der
-- Klickseite.
-------------------------------------------------
AllesEigen()
pruefe("5 die Seite aussehen ist wieder da", F.seiten["aussehen"], nil)
-- DER BEREICH BLEIBT ERBBAR: nur der Ort des Reglers hat gewechselt.
do
    local erbbar = false
    for _, was in ipairs(Sp.ERBBAR) do
        if was == "aussehen" then erbbar = true end
    end
    pruefe("5 aussehen ist nicht mehr erbbar", erbbar, true)
end

-------------------------------------------------
-- 5g. EINE SEITE, DIE SCHON GEERBT GEBAUT WIRD, IST SOFORT GESPERRT
--
-- Die Sperre hängt am Auffrischen -- sie muss darum beim BAUEN
-- einmal gestellt werden. Ohne das wäre eine frisch geoeffnete
-- Seite bedienbar, bis irgendetwas sie auffrischt, und der erste
-- Klick ginge an der Zusage vorbei. Gemessen OHNE F.Alles.
--
-- SEIT 0.80.0 IST ES DIE KLICKSEITE: "Aggro" gibt es nicht mehr.
-- Sie stellt einen eigenen Abschnitt ("klick"), sperrt am Ende ihres
-- Aufbaus und ist bis hierher nicht gebaut -- Abschnitt 6 oeffnet sie
-- erst danach.
--
-- Bis 0.79.1: DIE SEITE "Aggro" IST DAFUER DIE RICHTIGE, seit 0.34.0: bis
-- dahin war es "Schatten und Glanz", und die ist jetzt eine Lasche
-- von "Aussehen" -- also beim ersten Öffnen der Seite MIT gebaut
-- und hier nicht mehr frisch. "Aggro" stellt einen eigenen
-- Abschnitt, sperrt am Ende ihres Aufbaus (Oberfläche/
-- Modulseiten.lua) und wurde bis hierher nicht gebaut; dass sie das
-- nicht wurde, behauptet die erste Zeile im Block.
-------------------------------------------------
do
    local vorher = F.seiten["klick"]
    wahr("5g die Seite klick ist schon gebaut -- die Probe trifft"
        .. " den gemeinten Gegenstand nicht",
        vorher ~= nil and vorher.gebaut == false)
    if vorher and vorher.gebaut == false then
        pruefe("5g Sp.Erben nimmt klick nicht an",
            Sp.Erben(F.Rahmen(), "klick", "zielziel"), true)
        pruefe("5g klick öffnet nicht", F.Oeffnen("klick"), true)
        local bedienbar, gesperrt = 0, 0
        for _, b in ipairs(Sammeln(vorher.inhalt)) do
            if #F.Bedienteile(b) > 0 and not b._sanaKeineSperre then
                bedienbar = bedienbar + 1
                if b._gesperrt then gesperrt = gesperrt + 1 end
            end
        end
        wahr("5g keine bedienbaren Bausteine auf klick", bedienbar > 0)
        pruefe("5g EINE FRISCH GEBAUTE GEERBTE SEITE IST NICHT"
            .. " GESPERRT", gesperrt, bedienbar)
        Sp.Erben(F.Rahmen(), "klick", nil)
    end
end

-------------------------------------------------
-- 6. DIE KLICKSEITE: GEERBT HEISST GESPERRT, UND DIE DREI
--    SCHREIBENDEN WEGE VERWEIGERN
-------------------------------------------------
AllesEigen()
if Zk then
    pruefe("6 Sp.Erben nimmt klick nicht an",
        Sp.Erben("ziel", "klick", "spieler"), true)

    local vorZeilen = #Zk.Liste("spieler")
    pruefe("6 Z.Hinzufuegen schreibt auf einem geerbten klick",
        (Zk.Hinzufuegen("ziel", {["taste"] = 3, ["vorsatz"] = "",
                                 ["art"] = "ziel"})), nil)
    pruefe("6 die Liste der Quelle ist länger geworden",
        #Zk.Liste("spieler"), vorZeilen)
    pruefe("6 Z.Entfernen entfernt auf einem geerbten klick",
        (Zk.Entfernen("ziel", 1)), false)
    pruefe("6 Z.Entfernen hat die Liste der Quelle gekuerzt",
        #Zk.Liste("spieler"), vorZeilen)
    pruefe("6 Z.Uebernehmen schreibt in einen geerbten klick",
        (Zk.Uebernehmen("fokus", "ziel")), false)
    pruefe("6 Z.Uebernehmen hat die Liste der Quelle ersetzt",
        #Zk.Liste("spieler"), vorZeilen)

    -- GEGENPROBE: auf einem EIGENEN klick gehen alle drei.
    pruefe("6 Z.Hinzufuegen geht auf dem eigenen klick nicht",
        type(Zk.Hinzufuegen("fokus", {["taste"] = 3, ["vorsatz"] = "",
                                      ["art"] = "ziel"})), "table")
    pruefe("6 Z.Entfernen geht auf dem eigenen klick nicht",
        Zk.Entfernen("fokus", 1), true)
    pruefe("6 Z.Uebernehmen geht auf dem eigenen klick nicht",
        Zk.Uebernehmen("spieler", "fokus"), true)

    pruefe("6 klick öffnet nicht", F.Oeffnen("klick"), true)
    local kSeite = F.seiten["klick"]
    wahr("6 klick nicht gebaut", kSeite and kSeite.gebaut)
    if kSeite and kSeite.inhalt then
        local listen = MitFeld(kSeite.inhalt, "liste")
        wahr("6 keine Auswahl auf der Klickseite", #listen >= 1)
        pruefe("6 Wechsel auf ziel", RahmenStellen(listen[1], "ziel"), true)
        F.Alles(kSeite.inhalt)

        local bedienbar, gesperrt, ausgenommen = 0, 0, 0
        for _, b in ipairs(Sammeln(kSeite.inhalt)) do
            if #F.Bedienteile(b) > 0 then
                if b._sanaKeineSperre then
                    ausgenommen = ausgenommen + 1
                else
                    bedienbar = bedienbar + 1
                    if b._gesperrt then gesperrt = gesperrt + 1 end
                end
            end
        end
        wahr("6 keine bedienbaren Bausteine auf der Klickseite",
            bedienbar > 0)
        pruefe("6 ein bedienbarer Baustein der Klickseite ist nicht"
            .. " gesperrt", gesperrt, bedienbar)
        -- NUR NOCH DIE RAHMENAUSWAHL. Der Blaetterknopf war der
        -- zweite ausgenommene Baustein; er ist in 0.35.0 weggefallen,
        -- weil die Seite rollt.
        -- Zwei seit 0.106.0: die Unitframe-Auswahl und die Zeile für
        -- das Mausrad -- beide gelten für alle und sind nie gesperrt.
        -- Drei seit 0.152.0: daneben der Haken "Rang an die Stufe des
        -- Ziels anpassen" -- auch er gilt für alle.
        pruefe("6 nicht genau drei Bausteine ausgenommen", ausgenommen, 3)

        -- UND DIE MAUS IST WIRKLICH AUS, gemessen AN EINEM BUTTON.
        --
        -- DIESE FRAGE STAND BIS 0.62.0 IN ABSCHNITT 5, auf der Lasche
        -- "Fläche und Rand"; dort gibt es seit dem Rückbau des
        -- Knopfgrundes keinen Button mehr (die Begründung steht
        -- ausführlich an jener Stelle). Sie gehört hierher, weil sie
        -- einen Button BRAUCHT: _gesperrt ist ein Merker,
        -- IsMouseEnabled ist das, was im Spiel zählt -- und ein
        -- BUTTON nimmt von sich aus Maus an, ein Frame nicht. Am
        -- Regler -- einem Frame -- wäre "nimmt keine Maus an" auch
        -- ohne jede Sperre wahr.
        --
        -- Jede Zeile der Klickseite trägt einen Knopf "entfernen";
        -- gesucht wird einer, der NICHT von der Sperre ausgenommen
        -- ist (das ist die Rahmenauswahl).
        local btn = nil
        for _, b in ipairs(Sammeln(kSeite.inhalt)) do
            if b.knopf and b.knopf._art == "Button"
                and not b._sanaKeineSperre then
                btn = b
            end
        end
        wahr("6 kein Button zum Messen -- die Probe trifft den"
            .. " gemeinten Gegenstand nicht", btn ~= nil)
        if btn then
            pruefe("6 DER GESPERRTE BUTTON NIMMT WEITER MAUS AN",
                btn.knopf:IsMouseEnabled(), false)
        end

        -- Die Zeilenfelder schreiben über Sp.Setzen -- an der Sperre
        -- vorbei gerufen darf sich die Quelle nicht ändern.
        local vorher = Sp.Abdruck("spieler", "klick")
        local hakenB = MitFeld(kSeite.inhalt, "haken")
        for _, b in ipairs(hakenB) do
            if b.haken and b.haken._skripte and b.haken._skripte.OnClick then
                b.haken:SetChecked(not b.haken:GetChecked())
                laeuft("6 der Haken der Klickseite wirft",
                    b.haken._skripte.OnClick, b.haken)
            end
        end
        pruefe("6 DER ABSCHNITT klick DER QUELLE HAT SICH GEAENDERT,"
            .. " OBWOHL DIE SEITE GESPERRT WAR",
            Sp.Abdruck("spieler", "klick"), vorher)

        -- DIE GEGENPROBE ZUR MAUS: auf einem Rahmen, der NICHT erbt,
        -- nimmt ein Button wieder Maus an. Ohne sie wäre
        -- "IsMouseEnabled ist aus" oben auch wahr, wenn die Maus NIE
        -- angeschaltet würde -- und genau das ist der Fehler, den die
        -- erste Fassung dieser Probe (am Regler) nicht sehen konnte.
        --
        -- Gemessen wird am Rahmen "spieler": der ist die QUELLE und
        -- erbt selbst nicht. Neu gesammelt, weil F.Alles die Zeilen
        -- der Seite neu stellt.
        pruefe("6 Wechsel auf spieler",
            RahmenStellen(listen[1], "spieler"), true)
        F.Alles(kSeite.inhalt)
        local btn2 = nil
        for _, b in ipairs(Sammeln(kSeite.inhalt)) do
            if b.knopf and b.knopf._art == "Button"
                and not b._sanaKeineSperre then
                btn2 = b
            end
        end
        wahr("6 auf dem eigenen Rahmen kein Button -- dann sagt die"
            .. " Gegenprobe nichts", btn2 ~= nil)
        if btn2 then
            pruefe("6 der Button bleibt auf einem EIGENEN Abschnitt"
                .. " maustaub", btn2.knopf:IsMouseEnabled(), true)
        end
    end
end

-------------------------------------------------
-- 6c. GEBLAETTERT UND DANN BEARBEITET
--
-- Die Klickseite hat fünf feste Plätze und blaettert. Platz i
-- zeigt die Zeile Versatz + i -- und seit die Felder über Sp.Setzen
-- gehen, steht dieser Versatz im PFAD. Ein Pfad ohne ihn traefe nach
-- dem Blaettern die falsche Zeile, und zwar still: auf der ersten
-- Seite sind beide gleich.
-------------------------------------------------
if Zk then
    AllesEigen()
    pruefe("6c klick öffnet nicht", F.Oeffnen("klick"), true)
    local kSeite = F.seiten["klick"]
    if kSeite and kSeite.inhalt then
        local listen = MitFeld(kSeite.inhalt, "liste")
        pruefe("6c Wechsel auf begleiter",
            RahmenStellen(listen[1], "begleiter"), true)
        -- ZEHN ZEILEN. Bis 0.34.0 waren das zwei Blaetterseiten, und
        -- diese Probe prueffte, dass ein Klick auf Platz 1 nach dem
        -- Blaettern die SECHSTE Zeile trifft und nicht die erste.
        --
        -- Seit 0.35.0 rollt die Seite und jede Zeile hat ihren
        -- eigenen Platz. Die Frage dahinter bleibt dieselbe und ist
        -- genauso wichtig: trifft der Platz die Zeile, auf die er
        -- zeigt? Gemessen wird sie jetzt am ZEHNTEN Platz -- der
        -- musste nachgelegt werden, und ein nachgelegter Platz, der
        -- auf die falsche Zeile zeigt, wäre der schlimmere Fehler.
        while #Zk.Liste("begleiter") < 10 do
            Zk.Hinzufuegen("begleiter", {["taste"] = 1, ["vorsatz"] = "",
                                         ["art"] = "ziel"})
        end
        F.Alles(kSeite.inhalt)

        do
            local liste = Zk.Liste("begleiter")
            local vorher1 = liste[1]["art"]

            -- DER ZEHNTE PLATZ WIRD GESUCHT, NICHT GERECHNET.
            --
            -- Bis 0.68.0 stand hier tasten[1 + 9*4 + 1]: eine Zahl aus
            -- der Annahme, dass die Rahmenauswahl vorn steht und jeder
            -- Platz vier Auswahllisten hat. Beides stimmte nicht mehr
            -- -- seit 0.69.0 hat ein Platz ZWEI (Taste und Zusatztaste
            -- sind ein Erfassungsknopf), und die Rahmenauswahl kommt in
            -- der Sammelreihenfolge ZULETZT. Dass das bis dahin
            -- niemandem auffiel, lag daran, dass der ganze innere Block
            -- in einem if stand, das nie wahr war: ein gerechneter
            -- Index zeigte auf eine Zauberliste ohne Menue, und die
            -- zwei schaerfsten Behauptungen liefen STILL durch.
            --
            -- Jetzt wird die zehnte ART-Auswahl gesucht -- je Platz
            -- gibt es genau eine --, und ob der innere Block laeuft,
            -- ist eine eigene Behauptung. Ein stiller Riegel soll
            -- auffallen.
            local arten = {}
            for _, b in ipairs(MitFeld(kSeite.inhalt, "liste")) do
                local e = b.liste
                local angebot = e and e.Angebot and e:Angebot()
                -- NACH DEM INHALT UND NICHT NACH DER ANZAHL: die
                -- Rahmenauswahl bietet SIEBEN Rahmen an und damit
                -- genauso viele Eintraege wie ARTEN -- eine Zaehlung
                -- fand elf statt zehn. "zauber" steht nur in ARTEN.
                local istArt = false
                for _, x in ipairs(angebot or {}) do
                    if x.wert == "zauber" then istArt = true break end
                end
                if istArt then arten[#arten + 1] = e end
            end
            pruefe("6c nicht zehn Artauswahlen -- Plaetze nicht nachgelegt",
                #arten, 10)
            local wahl = arten[10]
            wahr("6c der zehnte Platz wurde nicht nachgelegt",
                wahl ~= nil)
            local gefahren = false
            if wahl and type(wahl.Klicken) == "function" then
                -- Klicken nimmt den WERT, nicht den Index
                -- (Pruefung/stube.lua: daten == wert or text == wert).
                -- Die Zeilen stehen alle auf "ziel", der Unterschied
                -- ist also zu sehen.
                wahl:Klicken("fokus")
                gefahren = Zk.Liste("begleiter")[10]["art"] == "fokus"
                pruefe("6c DIE ERSTE ZEILE HAT SICH GEAENDERT --"
                    .. " der Platz zeigt auf die falsche Zeile",
                    Zk.Liste("begleiter")[1]["art"], vorher1)
                pruefe("6c die zehnte Zeile hat sich nicht geändert",
                    Zk.Liste("begleiter")[10]["art"], "fokus")
            end
            -- DER INSTRUMENTBELEG: hat das Klicken ueberhaupt gewirkt?
            -- Ohne ihn waere ein Menue, das die Attrappe nicht baut,
            -- von einem richtigen Platz nicht zu unterscheiden.
            wahr("6c das Klicken auf den zehnten Platz wirkte nicht --"
                .. " die zwei Behauptungen darueber sind still",
                gefahren)
        end
        -- Aufraeumen: die Zeilen wieder weg, damit die Hoehenmessung
        -- unten dieselbe Lage sieht.
        while #Zk.Liste("begleiter") > 2 do
            Zk.Entfernen("begleiter", #Zk.Liste("begleiter"))
        end
    end
end

-------------------------------------------------
-- 6b. DIE MODULSEITEN
--
-- Sie liegen in Oberflaeche/Modulseiten.lua und haben ihren eigenen
-- Weg an den Abschnitt (Abschnitt() fragt erst das Modul). Ein
-- Riegel, der nur in Fenster.lua sitzt, liesse sie offen.
-------------------------------------------------
-- KEINE MEHR SEIT 0.80.0. Die letzte Modulseite mit einem erbbaren
-- Abschnitt war "Aggro"; ihre Farbe steht jetzt am Aggroindikator und
-- erbt ueber "vorlage". Die fuenf Fragen, die hier an sie gestellt
-- wurden (eigen offen, geerbt gesperrt, die Ueberschrift sagt es,
-- der Riegel im Datenmodell haelt), bleiben gestellt an der
-- Klickseite (6) und am Eckradius im Designer
-- (Pruefung/designer_dry.lua, 17); dass eine geerbte VORLAGE den
-- Designer sperrt, misst Abschnitt 7 gleich darunter.
pruefe("6b die Seite aggro ist wieder da", F.seiten["aggro"], nil)
pruefe("6b aggro ist wieder erbbar", Sp.IstErbbar("aggro"), false)
AllesEigen()

-------------------------------------------------
-- 7. DER DESIGNER ZEIGT EINE GEERBTE VORLAGE, LAESST SIE ABER NICHT
--    BEARBEITEN
-------------------------------------------------
AllesEigen()
do
    local D = S.oberflaeche.designer
    pruefe("7 designer öffnet nicht", F.Oeffnen("designer"), true)
    wahr("7 Designer nicht gebaut", D and D.rechtsFach ~= nil)

    if D and D.rechtsFach then
        -- Der Designer führt seine eigene Vorlagenwahl (eine
        -- bekannte Schuld). Gestellt wird sie darum über D.Waehlen
        -- und die Auswahl der Kopfreihe -- hier genügt es, die
        -- Vererbung für die GERADE gewählte Art zu setzen.
        local art = D.Vorlagenart()
        wahr("7 keine Vorlagenart", type(art) == "string")
        local andere = nil
        for _, a in ipairs(V.ARTEN) do
            if a ~= art then andere = a end
        end

        pruefe("7 nichts ist gesperrt, bevor geerbt wird", (function()
            local n = 0
            for _, b in ipairs(Sammeln(D.rechtsFach)) do
                if b._gesperrt then n = n + 1 end
            end
            return n
        end)(), 0)

        pruefe("7 Sp.Erben nimmt die Vorlage nicht an",
            Sp.Erben(art, "vorlage", andere), true)
        D.Auffrischen()

        local bedienbar, gesperrt = 0, 0
        -- MIT DER KOPFREIHE (dem Seiteninhalt): dort stehen die
        -- beiden Massregler. Ohne sie wäre die Sperre an der
        -- einzigen Stelle ungeprueft, an der der Designer SELBST
        -- Maße schreibt.
        for _, fach in ipairs({D.rechtsFach, D.linksFach,
                               F.seiten["designer"].inhalt}) do
            for _, b in ipairs(Sammeln(fach)) do
                if #F.Bedienteile(b) > 0 and not b._sanaKeineSperre then
                    bedienbar = bedienbar + 1
                    if b._gesperrt then gesperrt = gesperrt + 1 end
                end
            end
        end
        wahr("7 keine bedienbaren Bausteine im Designer", bedienbar > 0)
        pruefe("7 ein bedienbarer Baustein des Designers ist nicht"
            .. " gesperrt", gesperrt, bedienbar)

        -- UND DIE VORLAGE WIRD TROTZDEM GEZEIGT: die Vorschau hat
        -- genau so viele Teile wie die Liste der QUELLE.
        pruefe("7 die Vorschau zeigt nicht die Vorlage der Quelle",
            #D.teile, #V.Indikatoren(andere))

        -- DER RIEGEL IM DATENMODELL, auch hier: der Massregler der
        -- Kopfreihe wird an der Sperre vorbei gefahren. Bis 0.16.0
        -- schrieb der Designer die Maße UNMITTELBAR in die Vorlage,
        -- an V.MassSetzen vorbei -- dann wäre die Sperre alles, was
        -- die Quelle schützt.
        local vorherBreite = V.Holen(andere)["breite"]
        for _, b in ipairs(Sammeln(F.seiten["designer"].inhalt)) do
            if b.regler and type(b.regler.SetValue) == "function"
                and b.regler._rueckrufe then
                laeuft("7 der Massregler wirft", b.regler.SetValue,
                    b.regler, 77)
            end
        end
        pruefe("7 DIE MASSE DER QUELLE HABEN SICH GEAENDERT, OBWOHL"
            .. " DER DESIGNER GESPERRT WAR",
            V.Holen(andere)["breite"], vorherBreite)

        -- Und die Vorlagenauswahl selbst bleibt bedienbar.
        local kopf = 0
        for _, b in ipairs(Sammeln(F.seiten["designer"].inhalt)) do
            if b._sanaKeineSperre then kopf = kopf + 1 end
        end
        wahr("7 die Vorlagenauswahl ist gesperrt -- dann kommt man"
            .. " von der geerbten Vorlage nicht mehr weg", kopf >= 1)

        Sp.Erben(art, "vorlage", nil)
        D.Auffrischen()
    end
end

-------------------------------------------------
-- 9. BLIZZARDS EIGENE OPTIONSSEITE -- ERSATZLOS GESTRICHEN (0.63.0)
--
-- HIER STAND EINE BEHAUPTUNG, DIE ES NICHT MEHR GEBEN KANN. Gemessen
-- hat sie: Blizzards Tafel ist der EINE Weg, der an jedem Riegel von
-- Sana vorbeikommt -- Settings.RegisterAddOnSetting bekommt die
-- TABELLE und schreibt selbst hinein. Erbt der Rahmen den Abschnitt,
-- wäre das die Tabelle der QUELLE, und Blizzards Haken änderte sie
-- samt jedem anderen Erben; darum wird ein je-Rahmen-Haken dann
-- WEGGELASSEN. Gefahren wurde das am einzigen solchen Haken, "Rand
-- zeigen (Gruppenrahmen)" (aussehen/randAn): erst anmelden und ihn in
-- Stube.einstellungen finden, dann "gruppe" von "spieler" erben
-- lassen, neu anmelden und messen, dass er FEHLT -- mit der
-- Gegenprobe, dass die nicht je Rahmen liegenden Haken bleiben.
--
-- DEN HAKEN GIBT ES NICHT MEHR, und keinen anderen je-Rahmen-Haken:
-- mit dem Rückbau des Knopfgrundes ist "randAn" aus dem Abschnitt
-- "aussehen" verschwunden. ERSETZT WIRD ER NICHT -- ein Haken in
-- Blizzards Tafel kann nur EINEN Schlüssel je Rahmen stellen, und von
-- Hintergründen kann es jetzt mehrere je Knopf geben; welchen sollte
-- er meinen? Die Begründung steht ausführlich in
-- Oberflaeche/Einstellungen.lua an der Stelle, an der der Haken
-- stand, und der Gedanke selbst (geerbt heisst kein Haken) steht dort
-- im Kopf von Schalter() und wartet auf den nächsten je-Rahmen-
-- Schalter.
--
-- EIN UMZUG WAR NICHT ZU HABEN: E.Anmelden meldet nur noch
-- "gruppe"."senkrecht" an, und das ist ein GLOBALER Abschnitt
-- (Schalter ohne Rahmenangabe, über Sp.Teil) -- der ist nicht
-- erbbar, die Weiche läuft dort gar nicht hinein. Dass der geerbte
-- Zweig in Schalter() damit ungerufen dasteht, ist ein BEFUND über
-- den Produktionscode (Regel 13 und 18) und kein Prüfgegenstand;
-- was damit geschieht, entscheidet der Nutzer.
-------------------------------------------------

-------------------------------------------------
-- 8. JEDE SEITE BLEIBT UNTER 440 -- AUCH MIT VERERBUNG AN
--
-- Die Höhe wird GEMESSEN und nicht gerechnet (F.Hinweis bestimmt
-- seine Höhe über GetStringHeight). Der Zusatz "geerbt von X"
-- steht in einer UEBERSCHRIFT, und die hat feste Höhe -- aber
-- behauptet ist das erst, wenn es gemessen wurde.
-------------------------------------------------
do
    AllesEigen()
    -- Alles, was geerbt werden kann, auf eine Quelle stellen: der
    -- laengste Zusatz in jeder Überschrift.
    for _, was in ipairs(Sp.ERBBAR) do
        Sp.Erben("zielziel", was, "spieler")
    end

    for _, schluessel in ipairs(F.Seiten()) do
        laeuft("8 Seite " .. schluessel .. " öffnen", F.Oeffnen, schluessel)
        local seite = F.seiten[schluessel]
        if seite and seite.inhalt then
            -- Auf den Rahmen stellen, der alles erbt, und neu
            -- auffrischen: erst dann steht der Zusatz wirklich da.
            local listen = MitFeld(seite.inhalt, "liste")
            if #listen >= 1 then RahmenStellen(listen[1], "zielziel") end
            F.Alles(seite.inhalt)
            local hoch = -(seite.inhalt._sanaY or 0)
            local platz = math.max(NUTZBAR, math.floor(F.NutzHoehe() + 0.5))
            print(string.format("   Seite %-11s Höhe %3d von %d (geerbt)",
                schluessel, hoch, platz))
            if hoch > platz then
                melde("8 Seite " .. schluessel .. " ist mit Vererbung zu"
                    .. " hoch: " .. hoch .. " von " .. platz)
            end
        end
    end
    AllesEigen()
end

print(fehler == 0 and "vererbung_dry: alles gut"
    or ("vererbung_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
