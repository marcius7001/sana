-- Trockenlauf: Kern -- Werte-Schale, Deckkraft, Faehigkeiten.
local WURZEL = os.getenv("SANA") or ".."
package.path = (os.getenv("SANA") or "..") .. "/Pruefung/?.lua;" .. package.path
local Stube = dofile((os.getenv("SANA") or "..") .. "/Pruefung/stube.lua")

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function wahr(t, ist) if not ist then melde(t) end end
local function pruefe(t, ist, soll)
    if ist ~= soll then melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll)) end
end

local welt = {print = function() end}
-- Kern/Aussehen.lua steht hier NICHT zur Zier: seit die
-- Vorgabe-Balkentextur einen Besitzer hat, liest Kern/Speicher.lua
-- sie von dort. Dieselbe Reihenfolge wie in der TOC.
local S = Stube.Laden(WURZEL, {
    "Kern/Kennung.lua", "Kern/Faehigkeiten.lua", "Kern/Werte.lua",
    "Kern/Pixel.lua", "Kern/Aussehen.lua", "Kern/Deckkraft.lua",
    -- Kern/Vorlage.lua steht hier seit 0.20.0: die Vorgaben der
    -- Entfernarten liegen in V.NeuerEintrag, nicht mehr in einem
    -- Abschnitt von Kern/Speicher.lua. Dieselbe Reihenfolge wie in der
    -- TOC.
    "Kern/Speicher.lua", "Kern/Vorlage.lua", "Kern/Kampf.lua",
}, welt)

-------------------------------------------------
-- 1. Kennung
-------------------------------------------------
pruefe("1 Name", S.NAME, "Sana")
pruefe("1 Präfix", S.PRAEFIX, "Sana")
pruefe("1 Befehl", S.BEFEHL, "sana")

-------------------------------------------------
-- 2. Die Werte-Schale
--
-- Der teuerste Fehler aus dem Vorgänger war: ein geheimer Wert geht roh
-- in einen Wahrheitstest und wirft mitten im Kampf. Hier darf das
-- gar nicht erst passieren können.
-------------------------------------------------
local W = S.kern.werte
pruefe("2 nil ist lesbar", W.Lesbar(nil), true)
pruefe("2 Zahl ist lesbar", W.Lesbar(42), true)
pruefe("2 geheim ist nicht lesbar", W.Lesbar("GEHEIM"), false)

pruefe("2 Bool(true)", W.Bool(true, false), true)
pruefe("2 Bool(false)", W.Bool(false, true), false)
pruefe("2 Bool(nil) -> Vorgabe", W.Bool(nil, true), true)
pruefe("2 Bool(nil) -> Vorgabe falsch", W.Bool(nil, false), false)
pruefe("2 Bool(geheim) -> Vorgabe", W.Bool("GEHEIM", true), true)
-- Entscheidend: der Rückgabewert ist IMMER ein echter Wahrheitswert,
-- nie der Geheimwert selbst.
-- Jeder Fall in einer eigenen Tabelle: {true, false, nil, ...} hätte
-- ein Loch, und ipairs bricht dort ab -- die Hälfte der Fälle wäre
-- nie geprüft worden.
for _, huelle in ipairs({{true}, {false}, {}, {"GEHEIM"}, {0}, {"x"}, {""}}) do
    local fall = huelle[1]
    local r = W.Bool(fall, false)
    if r ~= true and r ~= false then
        melde("2 Bool liefert keinen Wahrheitswert für " .. tostring(fall))
    end
    local r2 = W.Bool(fall, true)
    if r2 ~= true and r2 ~= false then
        melde("2 Bool (Vorgabe wahr) liefert keinen Wahrheitswert für " .. tostring(fall))
    end
end

pruefe("2 Zahl(7)", W.Zahl(7), 7)
pruefe("2 Zahl(geheim) -> nil", W.Zahl("GEHEIM"), nil)
pruefe("2 Zahl('acht') -> nil", W.Zahl("acht"), nil)
-- Nie 0 als Ersatz: 0 Leben ist eine Aussage, kein Platzhalter.
if W.Zahl("GEHEIM") == 0 then melde("2 Zahl macht aus geheim eine Null") end

pruefe("2 Ruf gibt durch", W.Ruf(function(a) return a * 2 end, 21), 42)
pruefe("2 Ruf fängt Fehler", W.Ruf(function() error("peng") end), nil)
pruefe("2 Ruf ohne Funktion", W.Ruf(nil), nil)

-------------------------------------------------
-- 2b. Pixelrundung
--
-- Hier steckte ein echter Fehler: das Mindestmass für Größen lag
-- auch auf Versätzen und klemmte jedes negative y nach oben. Im Spiel
-- fällt das nicht auf, weil dort PixelUtil greift -- auf einem Client
-- ohne wären alle Rahmen verrutscht.
-------------------------------------------------
local Px = S.kern.pixel
local f = Px.Faktor()

if not (f > 0 and f <= 1) then melde("2b Faktor unplausibel: " .. tostring(f)) end

-- Versätze behalten ihr Vorzeichen
for _, n in ipairs({-200, -60, -1, 0, 1, 60, 200}) do
    local r = Px.Runde(n)
    if n < 0 and r >= 0 then
        melde("2b Runde(" .. n .. ") = " .. r .. " -- Vorzeichen verloren")
    end
    if math.abs(r - n) > f then
        melde("2b Runde(" .. n .. ") = " .. r .. " -- zu weit weg")
    end
end

-- Größen werden nie null
for _, n in ipairs({0, 0.1, 1, 40, 100}) do
    local r = Px.RundeGroesse(n)
    if r <= 0 then melde("2b RundeGroesse(" .. n .. ") = " .. r .. " -- verschwindet") end
end
if Px.RundeGroesse(0.01) < f then
    melde("2b ein dünner Rand wird kleiner als ein Bildpunkt")
end
-- und die beiden Rundungen dürfen nicht dasselbe tun
if Px.Runde(-60) == Px.RundeGroesse(-60) then
    melde("2b Runde und RundeGroesse verhalten sich gleich -- dann ist das "
        .. "Mindestmass wieder auf den Versätzen")
end

-------------------------------------------------
-- 3. Deckkraft: eine Stelle entscheidet
-------------------------------------------------
local D = S.kern.deckkraft
local knopf = Stube.Attrappe("Button", "Probe")

D.Wunsch(knopf, "reichweite", 0.45)
pruefe("3 ein Wunsch gilt", knopf._alpha, 0.45)

D.Wunsch(knopf, "ausblender", 0.8)
pruefe("3 der niedrigste gewinnt", knopf._alpha, 0.45)

D.Wunsch(knopf, "reichweite", nil)
pruefe("3 Wunsch zurück -> nächster gilt", knopf._alpha, 0.8)

D.Wunsch(knopf, "ausblender", nil)
pruefe("3 kein Wunsch -> voll", knopf._alpha, 1)

-- Zweimal derselbe Wert setzt nichts neu (sonst flackert es bei jedem
-- Durchlauf).
knopf._alpha = 0.5
D.Wunsch(knopf, "a", 1)
pruefe("3 kein Setzen ohne Änderung", knopf._alpha, 0.5)

D.Zuruecksetzen(knopf)
pruefe("3 Zurücksetzen", knopf._alpha, 1)

-------------------------------------------------
-- 3b. Kampf: eine Stelle schiebt auf
--
-- Vorher hatte jedes Stück seinen eigenen Nachhol-Lauscher, und die
-- Anordnung hatte gar keinen -- daraus entstanden drei Fehler auf
-- einmal.
-------------------------------------------------
local Kampf = S.kern.kampf
local getan = 0

welt.kampf = false
pruefe("3b ohne Kampf sofort", Kampf.Aufschieben("a", function() getan = getan + 1 end), true)
pruefe("3b und wirklich getan", getan, 1)

welt.kampf = true
pruefe("3b im Kampf aufgeschoben", Kampf.Aufschieben("b", function() getan = getan + 1 end), false)
pruefe("3b im Kampf nicht getan", getan, 1)
if not Kampf.offen["b"] then melde("3b nichts vorgemerkt") end

-- Derselbe Schlüssel zweimal: nur einmal nachholen
Kampf.Aufschieben("b", function() getan = getan + 100 end)
welt.kampf = false
Kampf.Nachholen()
pruefe("3b nach dem Kampf einmal nachgeholt", getan, 101)
pruefe("3b Vormerkung geleert", Kampf.offen["b"], nil)

-- Nachholen während des Kampfes tut nichts
welt.kampf = true
Kampf.Aufschieben("c", function() getan = getan + 1000 end)
pruefe("3b Nachholen im Kampf verweigert", Kampf.Nachholen(), false)
pruefe("3b und nichts getan", getan, 101)
welt.kampf = false
Kampf.Nachholen()
pruefe("3b danach doch", getan, 1101)

-------------------------------------------------
-- 4. Faehigkeiten: fragen, nicht raten
-------------------------------------------------
local kann = S.kern.kann
pruefe("4 Fokus erkannt", kann.fokus, true)
pruefe("4 Klickbindungen erkannt", kann.klickbindungen, true)

-- Derselbe Kern auf einem Client ohne Fokus
local S2 = Stube.Laden(WURZEL, {
    "Kern/Kennung.lua", "Kern/Faehigkeiten.lua",
}, {print = function() end, ungueltig = {["PLAYER_FOCUS_CHANGED"] = true}})
pruefe("4 ohne Fokusereignis -> kein Fokus", S2.kern.kann.fokus, false)

-------------------------------------------------
-- Wanderung: eine Umbenennung darf keine Einstellung verlieren
-------------------------------------------------
do
    local db = {
        ["einheiten"] = {["spieler"] = {["an"] = false}},
        ["vorlagen"] = {["einheit"] = {["breite"] = 222}},
    }
    S.kern.speicher.Wandern(db)
    pruefe("Wanderung: alter Schlüssel noch da", db["einheiten"], nil)
    wahr("Wanderung: Einstellung verloren",
        db["charaktere"] and db["charaktere"]["spieler"]
        and db["charaktere"]["spieler"]["an"] == false)
    -- "einheit" -> "charakter" -> die fünf Einzelrahmen, in EINEM
    -- Lauf: die Vorlagenwanderung von 0.9.4 setzt hinter der
    -- Umbenennung an. Lief sie davor, stünde "einheit" noch da und
    -- die Maße wären verloren.
    pruefe("Wanderung: alte Vorlagenart noch da", db["vorlagen"]["einheit"], nil)
    pruefe("Wanderung: Zwischenschritt charakter noch da",
        db["vorlagen"]["charakter"], nil)
    wahr("Wanderung: Vorlage verloren",
        db["vorlagen"]["spieler"] and db["vorlagen"]["spieler"]["breite"] == 222)

    -- Zweimal wandern darf nichts kaputtmachen, und eine schon neue
    -- Datenbank darf nicht überschrieben werden.
    local db2 = {["charaktere"] = {["spieler"] = {["an"] = true}},
                 ["einheiten"] = {["spieler"] = {["an"] = false}}}
    S.kern.speicher.Wandern(db2)
    wahr("Wanderung: neue Daten überschrieben",
        db2["charaktere"]["spieler"]["an"] == true)
end

-------------------------------------------------
-- Wanderung JE RAHMEN: die vier Bereiche, die bis 0.7.0 global galten
--
-- "ressourcen", "auren", "aussehen" und "aggro" standen je genau
-- einmal unter SanaDB. Jetzt liegen sie unter
-- SanaDB["rahmen"][<rahmen>]. Der Nutzer HAT eingestellt -- nach dem
-- Laden darf sich sichtbar nichts ändern, also müssen die alten Werte
-- in ALLE sechs Rahmen.
--
-- Eine Wanderung, die Eingestelltes verliert, ist ein Fehler. Darum
-- vier Fragen und nicht eine.
-------------------------------------------------
local Sp = S.kern.speicher
-- SIEBEN seit 0.16.0: dazugekommen ist "gruppenziel", das Ziel eines
-- Gruppenmitglieds (Rahmen/Gruppenziel.lua). Die feste Zahl steht mit
-- Absicht hier -- ein Rahmen, der aus der Liste fällt, verliert seine
-- Einstellungen still.
wahr("W Sp.RAHMEN fehlt", type(Sp.RAHMEN) == "table" and #Sp.RAHMEN == 10)
-- DREI SEIT 0.53.0 (vier seit 0.20.0, davor fünf): "auren" fiel
-- 0.20.0, "ressourcen" 0.53.0 -- beide Male, weil aus der Einstellung
-- Indikatoren wurden, die in der Vorlage liegen. Die feste Zahl steht
-- hier, damit ein versehentlich wieder hinzugefuegter oder
-- weggefallener Bereich auffaellt.
wahr("W Sp.BEREICHE fehlt", type(Sp.BEREICHE) == "table" and #Sp.BEREICHE == 3)
do
    local da = {}
    for _, b in ipairs(Sp.BEREICHE) do da[b] = true end
    pruefe("W \"auren\" steht wieder in Sp.BEREICHE", da["auren"], nil)
    pruefe("W \"ressourcen\" steht wieder in Sp.BEREICHE",
        da["ressourcen"], nil)
    local erbbar = {}
    for _, b in ipairs(Sp.ERBBAR) do erbbar[b] = true end
    pruefe("W \"auren\" steht wieder in Sp.ERBBAR", erbbar["auren"], nil)
    pruefe("W \"ressourcen\" steht wieder in Sp.ERBBAR",
        erbbar["ressourcen"], nil)
    -- GEGENPROBE: die anderen stehen beide drin -- sonst wäre die
    -- Zeile oben auch mit einer leeren Liste grün.
    pruefe("W \"aggro\" fehlt in Sp.BEREICHE", da["aggro"], true)
    pruefe("W \"vorlage\" fehlt in Sp.ERBBAR", erbbar["vorlage"], true)
end

do
    -- 1. Alte globale Werte landen in ALLEN sechs Rahmen.
    local db = {
        ["ressourcen"] = {["hoehe"] = 11, ["anzeigen"] = false},
        ["auren"] = {["groesse"] = 29,
                     ["entfernArten"] = {["Magic"] = false}},
        -- "hintergrund" STEHT HIER ABSICHTLICH NOCH DRIN, obwohl es
        -- den Schlüssel seit 0.63.0 nicht mehr gibt: so sah eine
        -- Datenbank aus 0.6 aus, und genau sie soll wandern. Gemessen
        -- wird unten, dass er dabei WEGGERAEUMT wird -- bis 0.62.0
        -- stand dort die umgekehrte Behauptung.
        ["aussehen"] = {["radius"] = 13, ["hintergrund"] = {1, 0, 0, 1}},
        -- "farbe" IST DIE LISTE, an der die TIEFE der Kopie gemessen
        -- wird (bis 0.62.0 war das "aussehen"."hintergrund"). Sie
        -- steht in den Vorgaben von "aggro" und fällt unter keinen
        -- Räumweg -- eine Liste, die beim nächsten Rückbau wegfällt,
        -- nähme die Frage mit.
        ["aggro"] = {["abStufe"] = 3, ["gelegt"] = true,
                     ["farbe"] = {1, 0, 0, 1}},
    }
    Sp.Wandern(db)

    for _, b in ipairs(Sp.BEREICHE) do
        pruefe("W alter Abschnitt " .. b .. " nicht weggeraeumt", db[b], nil)
    end
    wahr("W kein Abschnitt rahmen angelegt", type(db["rahmen"]) == "table")

    -- UND DER ALTE GLOBALE "auren" BLEIBT LIEGEN. Das ist die
    -- Entscheidung aus 0.20.0 und keine Nachlaessigkeit: eine
    -- Wanderung war ausdrücklich nicht verlangt, und ein Löschen
    -- wäre der einzige unumkehrbare Schritt von allen. Steht die
    -- Zeile hier nicht, fällt ein späteres Löschen nicht auf.
    wahr("W der alte globale Abschnitt auren wurde angefasst",
        type(db["auren"]) == "table" and db["auren"]["groesse"] == 29)

    -- "ressourcen" WIRD DAGEGEN GERÄUMT (0.53.0), und zwar beide
    -- Lagen: der alte globale Schlüssel und der je Rahmen. Der
    -- Unterschied zu "auren" ist Kern/Profil.lua -- ein Profil aus
    -- 0.52 brächte den Abschnitt sonst wieder mit, und dann stünde
    -- er in einer Datenbank, die ihn nie hatte.
    pruefe("W der alte globale Abschnitt ressourcen liegt noch da",
        db["ressourcen"], nil)

    for _, r in ipairs(Sp.RAHMEN) do
        local je = db["rahmen"] and db["rahmen"][r]
        wahr("W Rahmen " .. r .. " fehlt ganz", type(je) == "table")
        if type(je) == "table" then
            -- "auren" WANDERT NICHT MEHR, und das ist Absicht: den
            -- Bereich gibt es seit 0.20.0 nicht. Ein Abschnitt, den
            -- niemand liest, wird auch nicht angelegt.
            pruefe("W " .. r .. ": auren wurde doch angelegt", je.auren, nil)
            -- "ressourcen" EBENSO SEIT 0.53.0 -- und hier ist es
            -- schärfer als bei "auren": der Abschnitt stand in der
            -- EINGABE oben, die Wanderung muss ihn also aktiv
            -- wegräumen und nicht bloss nicht anlegen.
            pruefe("W " .. r .. ": ressourcen wurde doch angelegt",
                je.ressourcen, nil)
            pruefe("W " .. r .. ": radius verloren", je.aussehen.radius, 13)
            -- UND DER ENTFALLENE SCHLUESSEL IST NICHT MITGEKOMMEN.
            -- Bis 0.62.0 stand hier "Hintergrundrot verloren" und maß
            -- das Gegenteil: damals gehörte "hintergrund" zum
            -- Abschnitt. Seit der Knopfgrund ein Indikator ist, steht
            -- er in ENTFALLEN_JE_SCHLUESSEL, und die Wanderung muss
            -- ihn AKTIV wegräumen -- Auffüllen zieht ihn sonst aus
            -- dem alten globalen Abschnitt in alle sechs Rahmen. Das
            -- ist genau die Reihenfolge, die Kern/Speicher.lua dort
            -- beschreibt ("ZULETZT, NACH RahmenWandern"), und sie war
            -- bisher von keiner Behauptung gedeckt.
            pruefe("W " .. r .. ": hintergrund wurde doch mitgewandert",
                je.aussehen.hintergrund, nil)
            pruefe("W " .. r .. ": abStufe verloren", je.aggro.abStufe, 3)
            -- DIE AGGROFARBE IST SEIT 0.80.0 NICHT MEHR HIER: sie
            -- wandert in die Indikatoren (Abschnitt W3 weiter unten)
            -- und wird im Abschnitt geraeumt. Bis 0.79.1 stand hier
            -- "Aggrofarbe verloren" und mass das Gegenteil.
            pruefe("W " .. r .. ": die Aggrofarbe liegt noch im Abschnitt",
                je.aggro.farbe, nil)
            pruefe("W " .. r .. ": Merker gelegt verloren",
                je.aggro.gelegt, true)
        end
    end

    -- 2. Und KEINE geteilten Tabellen: genau das war der Fehler, der
    -- hier behoben wird. Zwei Rahmen, die sich eine Tabelle teilen,
    -- sehen nach einer gelungenen Wanderung aus und sind keine.
    local a = db["rahmen"]["spieler"]
    local b = db["rahmen"]["gruppe"]
    -- GEMESSEN AN "aussehen" (bis 0.52.1 an "ressourcen"): der
    -- Bereich ist weg, die Frage ist dieselbe geblieben.
    pruefe("W zwei Rahmen teilen den Abschnitt aussehen",
        a.aussehen == b.aussehen, false)
    -- DIE TIEFE WIRD AN "aggro"."farbe" GEMESSEN, bis 0.62.0 war es
    -- "aussehen"."hintergrund". Es muss eine LISTE sein und keine
    -- Zahl: zwei Rahmen mit getrennten Abschnitten, die sich eine
    -- Farbliste teilen, sehen nach einer gelungenen Wanderung aus und
    -- sind keine -- der Fehler fällt erst auf, wenn eine Änderung am
    -- einen Rahmen am anderen erscheint. Genau das ist die Zeile
    -- darunter.
    pruefe("W zwei Rahmen teilen den Abschnitt aggro",
        a.aggro == b.aggro, false)
    -- DIE FARBLISTE GIBT ES HIER SEIT 0.80.0 NICHT MEHR; die Frage
    -- "teilen sich zwei eine Liste" steht jetzt dort, wo die Farbe
    -- hingewandert ist: an den Indikatoren, Abschnitt W3.
    a.aussehen.radius = 2
    pruefe("W Radius schlägt auf den anderen Rahmen durch",
        b.aussehen.radius, 13)

    -- 3. Zweimal wandern schadet nicht.
    Sp.Wandern(db)
    pruefe("W zweites Wandern ändert den ersten Rahmen",
        db["rahmen"]["spieler"].aussehen.radius, 2)
    pruefe("W zweites Wandern ändert den Gruppenrahmen",
        db["rahmen"]["gruppe"].aussehen.radius, 13)
end

do
    -- 4. Eine schon neue Datenbank wird nicht überschrieben. Der Fall,
    -- der im Feld vorkommt: ein Absturz zwischen Wanderung und
    -- Speichern, und beim nächsten Start steht beides da.
    local db = {
        ["aussehen"] = {["radius"] = 11},
        ["rahmen"] = {["gruppe"] = {["aussehen"] = {["radius"] = 3}}},
    }
    Sp.Wandern(db)
    pruefe("W neuer Wert vom alten überschrieben",
        db["rahmen"]["gruppe"].aussehen.radius, 3)
    pruefe("W anderer Rahmen nicht aus dem alten gefüllt",
        db["rahmen"]["spieler"].aussehen.radius, 11)
    pruefe("W alter Abschnitt nicht weggeraeumt", db["aussehen"], nil)
end

-------------------------------------------------
-- W3. DIE AGGROFARBE WANDERT ZUM INDIKATOR (0.80.0)
--
-- Verlangt: "der Navigationspunkt Aggroanzeige kann auch aufgelöst
-- werden und in den Indikator integriert werden". Was der Nutzer auf
-- der Seite "Aggro" eingestellt hatte, muss nach dem Laden an seinen
-- Aggroindikatoren stehen -- sichtbar darf sich NICHTS ändern.
-------------------------------------------------
do
    local function Db()
        return {
            ["rahmen"] = {
                ["gruppe"] = {["aggro"] = {["farbe"] = {0, 0, 1, 1},
                    ["abStufe"] = 3, ["gelegt"] = true}},
                ["spieler"] = {["aggro"] = {["farbe"] = {0, 1, 0, 0.5}}},
                -- "ziel" ERBT aggro vom Spieler: es zeigt heute
                -- dessen Grün, nicht das eigene Rot.
                ["ziel"] = {["aggro"] = {["farbe"] = {1, 0, 0, 1}},
                    ["erbt"] = {["aggro"] = "spieler", ["klick"] = "gruppe"}},
                -- "fokus" erbt in einer Kette: fokus -> ziel -> spieler.
                ["fokus"] = {["aggro"] = {["farbe"] = {1, 1, 1, 1}},
                    ["erbt"] = {["aggro"] = "ziel"}},
            },
            ["vorlagen"] = {
                ["gruppe"] = {["indikatoren"] = {
                    {kennung = "aggro", art = "rahmen", quelle = "aggro",
                     farbe = {1, 0.1, 0.1, 1}},
                    {kennung = "name", art = "text", quelle = "name",
                     farbe = {0.5, 0.5, 0.5, 1}},
                    {kennung = "aggro9", art = "kasten", quelle = "aggro"},
                }},
                ["spieler"] = {["indikatoren"] = {
                    {kennung = "a", art = "rahmen", quelle = "aggro",
                     farbe = {1, 0.1, 0.1, 1}}}},
                ["ziel"] = {["indikatoren"] = {
                    {kennung = "a", art = "rahmen", quelle = "aggro",
                     farbe = {1, 0.1, 0.1, 1}}}},
                ["fokus"] = {["indikatoren"] = {
                    {kennung = "a", art = "rahmen", quelle = "aggro"}}},
            },
        }
    end
    -- Die Umgebung, in der Kern/Speicher laeuft -- dort liegt die
    -- Datenbank, nicht in der dieses Laufs.
    local G = getfenv(Sp.Laden)._G
    local function laeuft(t, fn, ...)
        local ok, err = pcall(fn, ...)
        if not ok then melde(t .. " wirft: " .. tostring(err)) end
    end
    local function Gleich(t, f, soll)
        if type(f) ~= "table" then melde(t .. ": keine Farbe") return end
        for i = 1, 4 do
            if f[i] ~= soll[i] then
                melde(t .. " -> " .. table.concat(f, " ") .. ", erwartet "
                    .. table.concat(soll, " "))
                return
            end
        end
    end
    local db = Db()
    Sp.Wandern(db)
    local v = db["vorlagen"]
    local g = v["gruppe"]["indikatoren"]
    Gleich("W3 Gruppe: der Aggroindikator trägt nicht die alte Farbe",
        g[1].farbe, {0, 0, 1, 1})
    -- JEDER Aggroindikator, auch einer ohne eigenes Farbfeld.
    Gleich("W3 Gruppe: der zweite Aggroindikator blieb liegen",
        g[3].farbe, {0, 0, 1, 1})
    -- UND KEINER SONST.
    Gleich("W3 Gruppe: ein Indikator anderer Quelle wurde umgefärbt",
        g[2].farbe, {0.5, 0.5, 0.5, 1})
    Gleich("W3 Spieler: Farbe samt Alpha", v["spieler"]["indikatoren"][1].farbe,
        {0, 1, 0, 0.5})
    -- DER ERBE BEKOMMT, WAS ER HEUTE ZEIGT: die Farbe der Quelle.
    Gleich("W3 Ziel (erbte vom Spieler): nicht die Farbe der Quelle",
        v["ziel"]["indikatoren"][1].farbe, {0, 1, 0, 0.5})
    Gleich("W3 Fokus (Kette über Ziel zum Spieler): nicht die Farbe der Quelle",
        v["fokus"]["indikatoren"][1].farbe, {0, 1, 0, 0.5})
    -- KEINE GETEILTEN TABELLEN: sonst färbte ein Farbwähler mehrere
    -- Indikatoren zugleich um.
    pruefe("W3 zwei Indikatoren teilen eine Farbliste",
        g[1].farbe == g[3].farbe, false)
    pruefe("W3 Spieler und Ziel teilen eine Farbliste",
        v["spieler"]["indikatoren"][1].farbe == v["ziel"]["indikatoren"][1].farbe,
        false)
    pruefe("W3 der Indikator teilt die Liste mit dem alten Abschnitt",
        g[1].farbe == db["rahmen"]["gruppe"]["aggro"]["farbe"], false)
    -- GERAEUMT: die Farbe im Abschnitt und die Vererbung von aggro.
    for _, r in ipairs({"gruppe", "spieler", "ziel", "fokus"}) do
        pruefe("W3 " .. r .. ": die Farbe liegt noch im Abschnitt",
            db["rahmen"][r]["aggro"]["farbe"], nil)
    end
    pruefe("W3 Ziel erbt aggro noch", db["rahmen"]["ziel"]["erbt"]["aggro"], nil)
    -- ... UND NUR DIE: eine andere Vererbung und der Rest des
    -- Abschnitts bleiben.
    pruefe("W3 die Vererbung von klick ist mit geräumt",
        db["rahmen"]["ziel"]["erbt"]["klick"], "gruppe")
    pruefe("W3 abStufe ist mit geräumt",
        db["rahmen"]["gruppe"]["aggro"]["abStufe"], 3)
    pruefe("W3 der Merker gelegt ist mit geräumt",
        db["rahmen"]["gruppe"]["aggro"]["gelegt"], true)

    -- EINMALIG. Der Nutzer wählt danach im Designer eine andere
    -- Farbe; das nächste Laden darf sie nicht zurückdrehen.
    g[1].farbe = {1, 1, 0, 1}
    Sp.Wandern(db)
    Gleich("W3 das zweite Wandern überschreibt die neue Farbe",
        g[1].farbe, {1, 1, 0, 1})
    -- UND DIE VORGABEN LEGEN DEN SCHLUESSEL NICHT WIEDER AN -- sonst
    -- liefe die Wanderung bei jedem Laden. Der ganze Weg von
    -- Sp.Laden, nicht nur Wandern.
    do
        local vorher = G.SanaDB
        G.SanaDB = Db()
        Sp.db = nil
        Sp.Laden()
        local frisch = G.SanaDB
        for _, r in ipairs(Sp.RAHMEN) do
            pruefe("W3 nach Sp.Laden liegt bei " .. r .. " wieder eine"
                .. " Aggrofarbe im Abschnitt",
                frisch["rahmen"][r]["aggro"]["farbe"], nil)
        end
        frisch["vorlagen"]["gruppe"]["indikatoren"][1].farbe = {1, 1, 0, 1}
        Sp.db = nil
        Sp.Laden()
        Gleich("W3 das zweite Laden überschreibt die neue Farbe",
            G.SanaDB["vorlagen"]["gruppe"]["indikatoren"][1].farbe,
            {1, 1, 0, 1})
        G.SanaDB = vorher
        Sp.db = nil
        Sp.Laden()
    end

    -- EIN GANZ ALTER STAND: "aggro" noch global. RahmenWandern legt
    -- es je Rahmen, und von dort muss es weiter in die Indikatoren.
    local alt = {
        ["aggro"] = {["farbe"] = {0.2, 0.4, 0.6, 1}},
        ["vorlagen"] = {["gruppe"] = {["indikatoren"] = {
            {kennung = "aggro", art = "rahmen", quelle = "aggro"}}}},
    }
    Sp.Wandern(alt)
    Gleich("W3 alter globaler Stand: die Farbe kommt nicht am Indikator an",
        alt["vorlagen"]["gruppe"]["indikatoren"][1].farbe, {0.2, 0.4, 0.6, 1})
    pruefe("W3 alter globaler Stand: die Farbe liegt noch im Abschnitt",
        alt["rahmen"]["gruppe"]["aggro"]["farbe"], nil)

    -- UND EINE DATENBANK OHNE ALLES wirft nicht.
    laeuft("W3 leere Datenbank", Sp.Wandern, {})
    laeuft("W3 Rahmen ohne Vorlagen", Sp.Wandern,
        {["rahmen"] = {["gruppe"] = {["aggro"] = {["farbe"] = {1, 0, 0, 1}}}}})

    -- "aggro" IST NICHT MEHR ERBBAR, bleibt aber ein Bereich (der
    -- Merker "gelegt" wohnt dort).
    pruefe("W3 aggro ist noch erbbar", Sp.IstErbbar("aggro"), false)
    pruefe("W3 Sp.Erben nimmt aggro noch an",
        (Sp.Erben("ziel", "aggro", "spieler")) and true or false, false)
    local bereich = false
    for _, name in ipairs(Sp.BEREICHE) do
        if name == "aggro" then bereich = true end
    end
    pruefe("W3 aggro ist kein Bereich mehr", bereich, true)
end

-------------------------------------------------
-- Wanderung DER VORLAGEN: eine Vorlage je Rahmen (0.9.4)
--
-- Bis 0.9.3 gab es zwei Vorlagen: "charakter" für alle fünf
-- Einzelrahmen gemeinsam und "gruppe". Jetzt sechs, eine je Rahmen.
--
-- Der Nutzer HAT seine Indikatoren von Hand gelegt. Nach dem Laden
-- darf sich sichtbar NICHTS ändern -- also muss die alte Vorlage in
-- alle fünf, und zwar jede als EIGENE Tabelle. Fünf Vorlagen, die auf
-- dieselbe Liste zeigen, sehen nach einer gelungenen Wanderung aus und
-- sind keine: der Fehler fällt erst auf, wenn eine Änderung am
-- Zielrahmen auch am Spielerrahmen erscheint.
-------------------------------------------------
local EINZEL = {"spieler", "ziel", "zielziel", "fokus", "begleiter"}

-- Eine Datenbank, wie sie 0.9.3 geschrieben hat. Als Funktion, weil
-- jede Prüfung eine FRISCHE braucht -- die Wanderung schreibt hinein.
local function AlteDB()
    return {
        ["vorlagen"] = {
            ["charakter"] = {
                ["breite"] = 150, ["hoehe"] = 50, ["eingerichtet"] = true,
                ["indikatoren"] = {
                    {kennung = "name", art = "text", quelle = "name",
                     anker = "TOPLEFT", x = 3, y = -2,
                     farbe = {1, 1, 1, 1}, an = true},
                    {kennung = "leben", art = "text", quelle = "leben",
                     anker = "BOTTOMRIGHT", x = -3, y = 2,
                     farbe = {0.8, 0.9, 1, 1}, an = true},
                },
            },
            ["gruppe"] = {["breite"] = 90, ["hoehe"] = 30,
                          ["eingerichtet"] = true, ["indikatoren"] = {}},
        },
        -- Der Faktor, der bis 0.9.3 auf die EINE Charaktervorlage lief.
        ["charaktere"] = {
            ["spieler"]  = {["an"] = true, ["mass"] = 1},
            ["zielziel"] = {["an"] = true, ["mass"] = 0.78},
        },
    }
end

do
    local db = AlteDB()
    Sp.Wandern(db)
    -- Jeder Zugriff geht durch diese beiden: fehlt die Wanderung ganz,
    -- soll die Prüfung MELDEN und nicht abstürzen -- eine Gegenprobe,
    -- die den Durchlauf mitreisst, sagt nur "irgendwo kaputt".
    local v = db["vorlagen"]
    local LEER = {}
    local function Vorl(r)
        local z = v[r]
        return (type(z) == "table") and z or LEER
    end

    pruefe("V alte Vorlage charakter nicht weggeraeumt", v["charakter"], nil)

    -- 1. In ALLEN fünf, mit allem, was der Nutzer gelegt hat.
    for _, r in ipairs(EINZEL) do
        local z = v[r]
        wahr("V Vorlage " .. r .. " fehlt ganz", type(z) == "table")
        if type(z) == "table" then
            pruefe("V " .. r .. ": Merker eingerichtet verloren",
                z["eingerichtet"], true)
            local liste = z["indikatoren"]
            wahr("V " .. r .. ": Indikatoren fehlen", type(liste) == "table")
            if type(liste) == "table" then
                pruefe("V " .. r .. ": Zahl der Indikatoren", #liste, 2)
                pruefe("V " .. r .. ": erste Kennung",
                    liste[1] and liste[1].kennung, "name")
                pruefe("V " .. r .. ": zweite Quelle",
                    liste[2] and liste[2].quelle, "leben")
                pruefe("V " .. r .. ": Versatz des ersten",
                    liste[1] and liste[1].x, 3)
                -- Bis in die Farbliste hinein: Auffüllen steigt in
                -- jede Tabelle ab, auch in eine Liste von Zahlen.
                pruefe("V " .. r .. ": Farbe des zweiten",
                    liste[2] and liste[2].farbe and liste[2].farbe[1], 0.8)
            end
        end
    end

    -- Die Maße: vier bekommen die der alten Vorlage, Ziel des Ziels
    -- den eingerechneten Faktor 0.78 (150 x 50 -> 117 x 39).
    for _, r in ipairs({"spieler", "ziel", "fokus", "begleiter"}) do
        pruefe("V " .. r .. ": Breite verloren", Vorl(r)["breite"], 150)
        pruefe("V " .. r .. ": Höhe verloren", Vorl(r)["hoehe"], 50)
    end
    pruefe("V zielziel: Faktor nicht eingerechnet", Vorl("zielziel")["breite"], 117)
    pruefe("V zielziel: Faktor nicht in die Höhe", Vorl("zielziel")["hoehe"], 39)
    pruefe("V Faktor maß nicht weggeraeumt (spieler)",
        db["charaktere"]["spieler"]["mass"], nil)
    pruefe("V Faktor maß nicht weggeraeumt (zielziel)",
        db["charaktere"]["zielziel"]["mass"], nil)
    pruefe("V Einstellung an angetastet", db["charaktere"]["spieler"]["an"], true)

    -- Die Gruppenvorlage bleibt, wie sie war.
    pruefe("V Gruppenvorlage angetastet", Vorl("gruppe")["breite"], 90)
    pruefe("V Gruppenvorlage hat Indikatoren bekommen",
        #(Vorl("gruppe")["indikatoren"] or LEER), 0)

    -- 2. KEINE geteilten Tabellen. Erst die Gleichheit, dann die
    -- scharfe Probe: EINE ändern und die anderen vier nachsehen.
    local function Liste(r)
        local l = Vorl(r)["indikatoren"]
        return (type(l) == "table") and l or LEER
    end
    local function Eintrag(r, i)
        local e = Liste(r)[i]
        return (type(e) == "table") and e or LEER
    end

    pruefe("V spieler und ziel sind dieselbe Vorlage",
        Vorl("spieler") == Vorl("ziel"), false)
    pruefe("V spieler und ziel teilen die Indikatorenliste",
        Liste("spieler") == Liste("ziel"), false)
    pruefe("V spieler und ziel teilen den ersten Eintrag",
        Eintrag("spieler", 1) == Eintrag("ziel", 1), false)
    pruefe("V spieler und ziel teilen die Farbliste",
        Eintrag("spieler", 2)["farbe"] == Eintrag("ziel", 2)["farbe"], false)

    Eintrag("spieler", 1).x = 99
    local fs = Eintrag("spieler", 2)["farbe"]
    if type(fs) == "table" then fs[1] = 0 end
    table.remove(Liste("spieler"))
    Vorl("spieler")["breite"] = 42
    for _, r in ipairs({"ziel", "zielziel", "fokus", "begleiter"}) do
        pruefe("V Versatz schlägt auf " .. r .. " durch",
            Eintrag(r, 1).x, 3)
        pruefe("V Farbe schlägt auf " .. r .. " durch",
            (Eintrag(r, 2)["farbe"] or LEER)[1], 0.8)
        pruefe("V Löschen schlägt auf " .. r .. " durch", #Liste(r), 2)
    end
    pruefe("V Breite schlägt auf ziel durch", Vorl("ziel")["breite"], 150)

    -- 3. Zweimal wandern schadet nicht: die alte Vorlage ist weg, der
    -- zweite Lauf findet nichts und darf nichts anfassen -- auch den
    -- Faktor nicht ein zweites Mal einrechnen.
    Sp.Wandern(db)
    pruefe("V zweites Wandern setzt den Versatz zurück",
        Eintrag("spieler", 1).x, 99)
    pruefe("V zweites Wandern holt den geloeschten Eintrag zurück",
        #Liste("spieler"), 1)
    pruefe("V zweites Wandern ändert die Breite",
        Vorl("spieler")["breite"], 42)
    pruefe("V zweites Wandern rechnet den Faktor nochmal ein",
        Vorl("zielziel")["breite"], 117)
end

do
    -- 4. Eine schon neue Datenbank wird nicht überschrieben: der
    -- Absturz zwischen Wanderung und Speichern.
    local db = AlteDB()
    db["vorlagen"]["zielziel"] = {["breite"] = 200,
        ["indikatoren"] = {{kennung = "eigen", art = "kasten"}}}
    Sp.Wandern(db)
    local v = db["vorlagen"]
    local LEER2 = {}
    local function Vorl2(r)
        local z = v[r]
        return (type(z) == "table") and z or LEER2
    end
    pruefe("V neue Breite vom alten überschrieben", Vorl2("zielziel")["breite"], 200)
    -- Und der Faktor darf NICHT auf eine Breite laufen, die schon neu
    -- ist: 200 * 0.78 wäre 156.
    pruefe("V Faktor auf eine schon neue Breite gerechnet",
        Vorl2("zielziel")["breite"], 200)
    -- Die Höhe fehlte, also kommt sie aus der alten Vorlage -- MIT
    -- Faktor, denn sie ist genau das, was gewandert ist.
    pruefe("V fehlende Höhe nicht gewandert", Vorl2("zielziel")["hoehe"], 39)
    pruefe("V anderer Rahmen nicht aus dem alten gefüllt",
        Vorl2("spieler")["breite"], 150)
end

-------------------------------------------------
-- GEGENPROBEN zur Vorlagenwanderung
--
-- Jede davon stellt den Weg ab, den die Prüfungen oben messen, und
-- besteht darauf, dass dann das Gegenteil herauskommt. Ohne das wären
-- die Zeilen oben auch dann grün, wenn die Werte aus einer Vorgabe
-- kämen statt aus der alten Datenbank.
-------------------------------------------------
do
    -- A. OHNE Wandern: auffüllen allein darf die fünf Vorlagen nicht
    -- füllen. Trifft die DATEN, nicht einen Berichtstext.
    local db = AlteDB()
    Sp.Auffuellen(db, {})
    Sp.RahmenAuffuellen(db)
    local v = db["vorlagen"]
    pruefe("Gegenprobe A: spieler entsteht ohne Wandern", v["spieler"], nil)
    wahr("Gegenprobe A: die alte Vorlage verschwindet ohne Wandern",
        type(v["charakter"]) == "table")
    wahr("Gegenprobe A: der Faktor verschwindet ohne Wandern",
        db["charaktere"]["zielziel"]["mass"] == 0.78)
    -- Und das ist die Klammer um alles oben: die Werte der fünf
    -- Vorlagen kommen AUS DER ALTEN DATENBANK und nicht aus einer
    -- Vorgabe. Ohne Wandern ist dort nichts.
    pruefe("Gegenprobe A: ziel entsteht ohne Wandern", v["ziel"], nil)

    -- B. Mit ZUWEISUNG statt Auffüllen -- der Fehler, den die Prüfung
    -- oben finden soll. Wird sie hier nicht fündig, prüft sie nichts.
    local db2 = AlteDB()
    local v2 = db2["vorlagen"]
    local alt = v2["charakter"]
    for _, r in ipairs(EINZEL) do v2[r] = alt end
    pruefe("Gegenprobe B: Zuweisung gibt doch eigene Vorlagen",
        v2["spieler"] == v2["ziel"], true)
    pruefe("Gegenprobe B: Zuweisung gibt doch eigene Listen",
        v2["spieler"]["indikatoren"] == v2["ziel"]["indikatoren"], true)
    v2["spieler"]["indikatoren"][1].x = 99
    pruefe("Gegenprobe B: der Versatz schlägt NICHT durch",
        v2["ziel"]["indikatoren"][1].x, 99)
    pruefe("Gegenprobe B: Löschen schlägt NICHT durch",
        (function()
            table.remove(v2["spieler"]["indikatoren"])
            return #v2["ziel"]["indikatoren"]
        end)(), 1)

    -- C. OHNE den Faktor: dann ist Ziel des Ziels 150 breit und nicht
    -- 117. Damit steht fest, dass die 117 aus "mass" kommen und nicht
    -- aus einer Vorgabe.
    local db3 = AlteDB()
    db3["charaktere"]["zielziel"]["mass"] = nil
    Sp.Wandern(db3)
    pruefe("Gegenprobe C: 117 kommen nicht aus dem Faktor",
        db3["vorlagen"]["zielziel"] and db3["vorlagen"]["zielziel"]["breite"], 150)
end

-------------------------------------------------
-- Sp.IstEinzel: ZWEI Rahmen sind keine Einzelrahmen (seit 0.16.0)
--
-- Daran hing bis 0.9.3 das Feld knopf.art. Die Frage steht jetzt hier,
-- also muss sie hier auch stimmen.
--
-- "gruppenziel" ist der zweite: einen Zielknopf gibt es je
-- Gruppenknopf, also bis zu vierzig. Daran hängt die Punkteleiste im
-- Ressourcenbalken (sie entsteht nur auf Einzelrahmen) und die
-- Vorgabe-Indikatorenliste einer frischen Vorlage.
-------------------------------------------------
do
    for _, r in ipairs(EINZEL) do
        pruefe("E " .. r .. " gilt nicht als Einzelrahmen",
            Sp.IstEinzel(r), true)
    end
    pruefe("E der Gruppenrahmen gilt als Einzelrahmen",
        Sp.IstEinzel("gruppe"), false)
    pruefe("E das Ziel des Mitglieds gilt als Einzelrahmen",
        Sp.IstEinzel("gruppenziel"), false)
    pruefe("E ein erfundener Rahmen gilt als Einzelrahmen",
        Sp.IstEinzel("siebter"), false)
    pruefe("E nil gilt als Einzelrahmen", Sp.IstEinzel(nil), false)
    -- Und die Liste darf nicht auseinanderlaufen: genau fünf von
    -- SIEBEN. Die 5 und die 7 stehen beide da: wächst die Liste um
    -- einen Mehrfachrahmen und fällt dabei die Karte MEHRFACH
    -- auseinander, zählt die 5 anders.
    local gezaehlt = 0
    for _, r in ipairs(Sp.RAHMEN) do
        if Sp.IstEinzel(r) then gezaehlt = gezaehlt + 1 end
    end
    pruefe("E nicht fünf Einzelrahmen in Sp.RAHMEN", gezaehlt, 5)
    pruefe("E nicht fünf Mehrfachrahmen in Sp.RAHMEN",
        #Sp.RAHMEN - gezaehlt, 5)  -- 5 seit 0.137.0: boss
    -- Die Karte selbst: ein Schlüssel darin, der kein Rahmen ist,
    -- wäre eine Ausnahme, die nie greift.
    for r in pairs(Sp.MEHRFACH or {}) do
        wahr("E MEHRFACH kennt \"" .. tostring(r) .. "\", das kein Rahmen ist",
            Sp.IstRahmen(r))
    end
end

-- Sp.RahmenZuArt ist weggefallen: mit einer Vorlage je Rahmen wäre es
-- die Identität. Ein Name, der nur noch durchreicht, wird irgendwann
-- wieder mit Bedeutung gefüllt.
pruefe("E Sp.RahmenZuArt ist wieder da", Sp.RahmenZuArt, nil)

-------------------------------------------------
-- Sp.Rahmenteil: anlegen, auffüllen, getrennt halten
-------------------------------------------------
do
    -- GEMESSEN AN "aussehen" (bis 0.52.1 an "ressourcen"): den
    -- Bereich gibt es nicht mehr, und ein Lauf, der ihn weiter
    -- abfragt, prüft nur noch, dass Sp.Rahmenteil bei einem
    -- unbekannten Bereich nil gibt -- das steht unten schon.
    local t1 = Sp.Rahmenteil("spieler", "aussehen")
    local t2 = Sp.Rahmenteil("gruppe", "aussehen")
    wahr("R Rahmenteil liefert keine Tabelle",
        type(t1) == "table" and type(t2) == "table")
    pruefe("R zwei Rahmen bekommen dieselbe Tabelle", t1 == t2, false)

    -- DIE SCHARFE PRUEFUNG: zwei Rahmen verschieden einstellen und
    -- nachsehen, dass keiner den anderen mitzieht.
    t1.radius = 9
    t2.radius = 2
    pruefe("R Spielerrahmen mitgezogen", Sp.Rahmenteil("spieler", "aussehen").radius, 9)
    pruefe("R Gruppenrahmen mitgezogen", Sp.Rahmenteil("gruppe", "aussehen").radius, 2)

    -- Ein fehlender Schlüssel kommt aus den Vorgaben nach, und zwar je
    -- Rahmen -- nicht aus dem Nachbarrahmen.
    t1.radius = nil
    pruefe("R fehlender Schlüssel nicht aufgefüllt",
        type(Sp.Rahmenteil("spieler", "aussehen").radius), "number")
    pruefe("R Auffüllen hat den Nachbarn angefasst",
        Sp.Rahmenteil("gruppe", "aussehen").radius, 2)

    -- UND DER WEGGEFALLENE BEREICH GIBT NICHTS (0.53.0). Dieselbe
    -- Frage wie "erfundener Bereich" unten, aber mit dem Namen, den
    -- es WIRKLICH einmal gab -- ein Leser, der ihn noch im Kopf hat,
    -- findet hier die Antwort.
    pruefe("R ressourcen ist wieder ein Bereich",
        Sp.Rahmenteil("gruppe", "ressourcen"), nil)

    -- Ein Rahmen, den es noch nicht gibt, muss entstehen können.
    local neu = Sp.Rahmenteil("siebter", "aggro")
    wahr("R neuer Rahmen entsteht nicht", type(neu) == "table")
    -- AM ECKRADIUS GEMESSEN, seit 0.168.2: bis dahin an
    -- aggro.abStufe, und den Schlüssel gibt es in den Vorgaben nicht
    -- mehr (er gehört seit 0.67.0 dem Indikator).
    pruefe("R neuer Rahmen ohne Vorgabe",
        Sp.Rahmenteil("siebter", "aussehen").radius, 4)
    pruefe("R aggro.abStufe steht wieder in den Vorgaben", neu.abStufe, nil)
    pruefe("R aggro.statusFarbe steht wieder in den Vorgaben", neu.statusFarbe, nil)

    -- Ein Bereich, den es nicht gibt, gibt nil -- kein stilles Anlegen.
    pruefe("R erfundener Bereich angelegt", Sp.Rahmenteil("gruppe", "gibtsnicht"), nil)
end

-------------------------------------------------
-- Vorgaben, die FALSE sein müssen
--
-- Auffüllen zieht jeden FEHLENDEN Schlüssel aus den Vorgaben nach --
-- einen, der auf false steht, nicht. Darum ist "steht gar nicht da"
-- und "steht auf false" NICHT dasselbe: ein Haken, dessen Schlüssel
-- in den Vorgaben fehlt, kommt beim nächsten Anmelden zurück, auch
-- wenn der Nutzer ihn abgeschaltet hat.
--
-- "Enrage" ist der Fall, an dem das auffiel: Raserei ist Besänftigen,
-- kein Entfernen, die Vorgabe gehört also auf aus -- aber sie muss
-- DASTEHEN.
-------------------------------------------------
do
    local db = {}
    S.kern.speicher.Auffuellen(db, {})      -- nur zum Prüfen des Weges

    -- SEIT 0.20.0 UMGEDREHT. Bis 0.19.0 stand hier, dass der
    -- Abschnitt "auren" eine Vorgabe für "entfernArten" mitbringen
    -- MUSS und dass darin "Enrage" ausdrücklich auf false steht. Es
    -- gibt den Abschnitt nicht mehr -- die Entfernarten sind
    -- Indikatorfelder (Kern/Vorlage.ENTFERNARTEN), und Regel 9 gilt
    -- dort: V.NeuerEintrag setzt jeden der sechs Schlüssel, und
    -- "entfernEnrage" steht ausdrücklich auf false.
    --
    -- Gemessen wird gegen RahmenAuffuellen auf einer LEEREN Datenbank
    -- (Regel 11) -- nicht gegen den Wert, den ein Knopf gerade liest.
    pruefe("Vorgaben: der Abschnitt auren ist wieder da",
        S.kern.speicher.Rahmenteil("gruppe", "auren"), nil)

    local V = S.kern.vorlage
    wahr("Vorgaben: Kern/Vorlage.lua ist nicht geladen", type(V) == "table")
    local e = V.NeuerEintrag("probe")
    wahr("Vorgaben: Kern/Vorlage.ENTFERNARTEN fehlt",
        type(V.ENTFERNARTEN) == "table" and #V.ENTFERNARTEN == 6)
    for _, paar in ipairs(V.ENTFERNARTEN or {}) do
        -- ~= nil, nicht == false: ob Raserei an oder aus ist, ist eine
        -- Spielentscheidung. Dass der Schlüssel da ist, ist keine.
        wahr("Vorgaben: " .. paar.feld .. " fehlt in V.NeuerEintrag -- ein"
            .. " abgeschalteter Haken käme zurück", e[paar.feld] ~= nil)
    end
    -- Und Raserei steht ausdrücklich auf AUS. Besänftigen ist kein
    -- Entfernen.
    pruefe("Vorgaben: entfernEnrage ist nicht aus", e.entfernEnrage, false)
    pruefe("Vorgaben: entfernMagic ist nicht an", e.entfernMagic, true)
end

-------------------------------------------------
-- Balkentexturen: die Probe in Kern/Aussehen.lua
--
-- EIN PFAD, DEN ES NICHT GIBT, WIRFT NICHT -- die Fläche bleibt
-- leer. Darum wird gefragt, und darum wird HIER geprüft, dass das
-- Fragen etwas aussortiert. Jede Welt stellt genau einen Fall her.
--
-- Kern/Aussehen.lua braucht Pixel und Werte, also die ganze Reihe bis
-- dorthin -- die Ladereihenfolge der TOC.
-------------------------------------------------
local AUSSEHEN_REIHE = {
    "Kern/Kennung.lua", "Kern/Faehigkeiten.lua", "Kern/Werte.lua",
    "Kern/Pixel.lua", "Kern/Aussehen.lua",
}
local function AussehenWelt(zusatz)
    local w = {print = function() end}
    for k, v in pairs(zusatz or {}) do w[k] = v end
    return Stube.Laden(WURZEL, AUSSEHEN_REIHE, w).kern.aussehen
end

local ATLAS_KACHELT = "RaidFrame-Hp-Fill"
local ATLAS_GLATT = "UI-HUD-CoolDownManager-Bar"
local ATLAS_SCHEIBE = "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Health"
local ATLAS_FREMD = "Gibt-Es-Auf-Keinem-Client-Atlas"
local DATEI = "Interface\\TargetingFrame\\UI-StatusBar"

do
    local A = AussehenWelt()
    pruefe("Textur: Vorgabe", A.BALKEN_VORGABE, "Interface\\Buttons\\WHITE8x8")

    -- Ein Atlas, den dieser Client hat, und eine Datei: beide tragen.
    pruefe("Textur: Atlas trägt nicht", A.BalkenTraegt(ATLAS_KACHELT, "atlas"), true)
    pruefe("Textur: Datei trägt nicht", A.BalkenTraegt(DATEI, "datei"), true)
    pruefe("Textur: Vorgabe trägt nicht",
        A.BalkenTraegt(A.BALKEN_VORGABE, "datei"), true)

    -- EIN ATLAS, DEN KEIN CLIENT KENNT, DARF NICHT DURCHKOMMEN.
    -- SetStatusBarTexture winkt ihn als Dateipfad durch -- nur
    -- GetAtlasInfo erkennt ihn, und nur, weil hier "atlas" steht.
    pruefe("Textur: unbekannter Atlas kommt durch",
        A.BalkenTraegt(ATLAS_FREMD, "atlas"), false)

    -- Eine SCHEIBENGRAFIK ist keine Füllung: feste Endkappen über
    -- beliebige Breite wären falsch.
    pruefe("Textur: Scheibengrafik kommt durch",
        A.BalkenTraegt(ATLAS_SCHEIBE, "atlas"), false)
    pruefe("Textur: Scheibengrafik kachelt",
        A.BalkenKachelt(ATLAS_SCHEIBE), false)

    -- Leeres und Falsches.
    pruefe("Textur: leerer Pfad trägt", A.BalkenTraegt("", "datei"), false)
    pruefe("Textur: nil trägt", A.BalkenTraegt(nil, "datei"), false)
    pruefe("Textur: Zahl trägt", A.BalkenTraegt(7, "datei"), false)

    -- DIE KACHELFRAGE. Sie kommt aus AtlasInfo.tilesHorizontally,
    -- nicht aus einer Liste im Code -- sonst stünde hier eine
    -- Behauptung über den Client statt einer Frage an ihn.
    pruefe("Textur: kachelnder Atlas kachelt nicht",
        A.BalkenKachelt(ATLAS_KACHELT), true)
    pruefe("Textur: glatter Atlas kachelt",
        A.BalkenKachelt(ATLAS_GLATT), false)
    -- Eine DATEI kachelt über diesen Weg nie: die Wiederholungsmodi
    -- einer Datei stehen in SetTexture, und das ist durch
    -- SetStatusBarTexture nicht zu erreichen.
    pruefe("Textur: Datei kachelt", A.BalkenKachelt(DATEI), false)
    pruefe("Textur: unbekannter Atlas kachelt",
        A.BalkenKachelt(ATLAS_FREMD), false)
end

-- DIE SCHARFE PROBE, Teil 1: ein Client, dem GENAU EIN Atlas fehlt.
-- Nicht "keinAtlas" -- das träfe alle und bewiese nichts über das
-- Aussortieren einzelner Einträge.
do
    local A = AussehenWelt({ohneAtlas = {[ATLAS_GLATT] = true}})
    pruefe("Textur: fehlender Atlas kommt durch",
        A.BalkenTraegt(ATLAS_GLATT, "atlas"), false)
    -- Und die anderen bleiben: ein Filter, der alles wegwirft, ist
    -- kein Filter.
    pruefe("Textur: Nachbaratlas mit aussortiert",
        A.BalkenTraegt(ATLAS_KACHELT, "atlas"), true)
    pruefe("Textur: Datei mit aussortiert", A.BalkenTraegt(DATEI, "datei"), true)
end

-- DIE SCHARFE PROBE, Teil 2: ein Client, der eine DATEI abweist.
-- Hier hängt alles am RÜCKGABEWERT von SetStatusBarTexture. Mit
-- W.Gelingt statt W.Ruf wäre dieser Fall grün -- der Aufruf läuft
-- ja durch, er sagt nur "nein". Genau das misst diese Zeile.
do
    local A = AussehenWelt({balkenNein = {[DATEI] = true}})
    pruefe("Textur: abgewiesene Datei kommt durch",
        A.BalkenTraegt(DATEI, "datei"), false)
    pruefe("Textur: Vorgabe mit aussortiert",
        A.BalkenTraegt(A.BALKEN_VORGABE, "datei"), true)
end

-- Ein Client ohne Atlanten überhaupt: alle Atlanten fallen, die
-- Dateien bleiben.
do
    local A = AussehenWelt({keinAtlas = true})
    pruefe("Textur: ohne Atlanten trägt ein Atlas",
        A.BalkenTraegt(ATLAS_KACHELT, "atlas"), false)
    pruefe("Textur: ohne Atlanten kachelt etwas",
        A.BalkenKachelt(ATLAS_KACHELT), false)
    pruefe("Textur: ohne Atlanten fällt die Datei",
        A.BalkenTraegt(DATEI, "datei"), true)
end

-------------------------------------------------
-- Der fuenfte Bereich "klick" (0.12.0)
--
-- GEMESSEN WIRD GEGEN RahmenAuffuellen AUF EINER LEEREN DATENBANK und
-- nicht gegen den Wert, den ein Knopf gerade liest: Klick/Klickzauber
-- füllt aus den EIGENEN Vorgaben auf (Regel 6), und eine Vorgabe, die
-- in zwei Tabellen steht, macht die Prüfung blind -- fällt
-- "gefuellt" hier weg, deckt die Modulvorgabe die Lücke zu und jeder
-- Lauf bleibt grün.
-------------------------------------------------
do
    local db = {}
    Sp.RahmenAuffuellen(db)
    for _, r in ipairs(Sp.RAHMEN) do
        local k = db["rahmen"][r] and db["rahmen"][r]["klick"]
        wahr("K Abschnitt klick fehlt in " .. r, type(k) == "table")
        if type(k) == "table" then
            pruefe("K " .. r .. ": Merker gefüllt nicht gesetzt",
                k["gefuellt"], true)
            wahr("K " .. r .. ": keine Liste", type(k["liste"]) == "table")
            pruefe("K " .. r .. ": nicht zwei Vorgabezeilen", #k["liste"], 2)
            local z1, z2 = k["liste"][1], k["liste"][2]
            pruefe("K " .. r .. ": Linksklick wählt nicht",
                z1 and z1["art"], "ziel")
            pruefe("K " .. r .. ": Linksklick nicht auf Taste 1",
                z1 and z1["taste"], 1)
            pruefe("K " .. r .. ": Linksklick mit Zusatztaste",
                z1 and z1["vorsatz"], "")
            pruefe("K " .. r .. ": Rechtsklick öffnet kein Menü",
                z2 and z2["art"], "menue")
            pruefe("K " .. r .. ": Rechtsklick nicht auf Taste 2",
                z2 and z2["taste"], 2)
        end
    end

    -- KEINE GETEILTEN TABELLEN -- dieselbe Frage wie bei der
    -- Wanderung, nur für die Vorgabezeilen. Sechs Rahmen, die sich
    -- eine Zeile teilen, sehen richtig aus und sind es nicht.
    local a = db["rahmen"]["spieler"]["klick"]
    local b = db["rahmen"]["gruppe"]["klick"]
    pruefe("K zwei Rahmen teilen den Abschnitt klick", a == b, false)
    pruefe("K zwei Rahmen teilen die Liste", a["liste"] == b["liste"], false)
    pruefe("K zwei Rahmen teilen die erste Zeile",
        a["liste"][1] == b["liste"][1], false)
    a["liste"][1]["taste"] = 3
    pruefe("K die Taste schlägt auf den anderen Rahmen durch",
        b["liste"][1]["taste"], 1)

    -- DIE VORGABEZEILEN KOMMEN NACH DEM LOESCHEN NICHT ZURUECK.
    -- Ein MERKER, nicht ein Auffüllen, drueckt "nur beim ersten Mal"
    -- aus -- in einer Liste ist der Unterschied sichtbar.
    local g = db["rahmen"]["gruppe"]["klick"]
    g["liste"] = {}
    Sp.RahmenAuffuellen(db)
    pruefe("K die Vorgabezeilen sind nach dem Löschen zurueckgekommen",
        #db["rahmen"]["gruppe"]["klick"]["liste"], 0)
    pruefe("K der Merker ist verloren",
        db["rahmen"]["gruppe"]["klick"]["gefuellt"], true)
    -- Und die anderen Rahmen bleiben unberuehrt.
    pruefe("K der Spielerrahmen hat seine Zeilen verloren",
        #db["rahmen"]["spieler"]["klick"]["liste"], 2)

    -- Eine Datenbank MIT Zeilen, aber OHNE Merker (von Hand bearbeitet
    -- oder aus einem Absturz): es wird nichts angehängt, sonst stuende
    -- die Vorgabezeile zweimal da.
    local db2 = {["rahmen"] = {["gruppe"] = {["klick"] = {
        ["liste"] = {{["taste"] = 4, ["vorsatz"] = "", ["art"] = "ziel"}},
    }}}}
    Sp.RahmenAuffuellen(db2)
    local l2 = db2["rahmen"]["gruppe"]["klick"]["liste"]
    pruefe("K eine schon gefuellte Liste wurde ergänzt", #l2, 1)
    pruefe("K die eigene Zeile ist weg", l2[1]["taste"], 4)
    pruefe("K der Merker wurde nicht gesetzt",
        db2["rahmen"]["gruppe"]["klick"]["gefuellt"], true)

    -- Und es gibt KEINE Wanderung: "klick" stand nie oben in SanaDB.
    -- Haette Sp.Wandern eine, raeumte sie hier etwas weg.
    local db3 = {["klick"] = {["fremd"] = true}}
    Sp.Wandern(db3)
    wahr("K Sp.Wandern fasst einen alten Abschnitt klick an",
        type(db3["klick"]) == "table" and db3["klick"]["fremd"] == true)
end

-------------------------------------------------
-- E. VERERBUNG (0.16.0)
--
-- Verlangt: "Zielframe gleiches Design wie Player, die Klickzauber
-- aber nicht vererben". LEBENDIG, nicht abgeschrieben -- darum wird
-- hier TABELLENGLEICHHEIT geprüft und nicht Wertegleichheit. Zwei
-- Tabellen mit denselben Zahlen wären eine Kopie, und eine Kopie
-- ändert sich nicht mit, wenn die Quelle sich ändert.
-------------------------------------------------
do
    local ERBT = Sp.ERBT
    pruefe("E Sp.ERBT heißt nicht erbt", ERBT, "erbt")
    -- DREI UND VIER SEIT 0.53.0 (vier und fünf seit 0.20.0, davor
    -- fünf und sechs): erst "auren", dann "ressourcen" ist aus
    -- beiden Listen gefallen -- beide Einstellungen sind Indikatoren
    -- und erben über "vorlage".
    pruefe("E Sp.BEREICHE ist nicht mehr drei", #Sp.BEREICHE, 3)
    -- DREI UND DREI SEIT 0.80.0: "aggro" ist noch ein Bereich (der
    -- Merker "gelegt" wohnt dort), aber nicht mehr erbbar -- seine
    -- letzte Einstellung, die Farbe, ist zum Indikator gewandert.
    pruefe("E Sp.ERBBAR ist nicht drei", #Sp.ERBBAR, 3)

    -- "erbt" IST KEIN BEREICH. Beides zusammen: die Liste und die
    -- Vorgaben müssen sich deckeln, und "erbt" darf in keiner stehen
    -- -- sonst bekäme er eine Vorgabentabelle und wäre ein
    -- sechster Bereich.
    local stimmt, warum = Sp.BereicheStimmen()
    wahr("E Bereiche und Vorgaben deckeln sich nicht: " .. tostring(warum),
        stimmt)
    for _, b in ipairs(Sp.BEREICHE) do
        wahr("E " .. ERBT .. " steht in Sp.BEREICHE", b ~= ERBT)
    end

    -- VORGABE: ALLES EIGEN. Gemessen gegen RahmenAuffuellen auf einer
    -- LEEREN Datenbank (Regel 11) -- nicht gegen Sp.ErbtVon, das auf
    -- der laufenden Datenbank fragt.
    do
        local db = {}
        Sp.RahmenAuffuellen(db)
        for _, r in ipairs(Sp.RAHMEN) do
            pruefe("E " .. r .. " hat einen Abschnitt " .. ERBT
                .. " bekommen -- nicht geerbt IST der fehlende Schluessel",
                db["rahmen"][r][ERBT], nil)
        end

        -- Und ein von Hand eingetragenes "erbt" ueberlebt
        -- RahmenAuffuellen UND wird nicht zu einem Bereich: es
        -- bekommt keine Vorgaben hineingefuellt.
        local db2 = {["rahmen"] = {["ziel"] = {[ERBT] = {["aussehen"] = "spieler"}}}}
        Sp.RahmenAuffuellen(db2)
        local e2 = db2["rahmen"]["ziel"][ERBT]
        wahr("E RahmenAuffuellen hat " .. ERBT .. " weggeraeumt",
            type(e2) == "table")
        pruefe("E RahmenAuffuellen hat die Einstellung verloren",
            e2 and e2["aussehen"], "spieler")
        pruefe("E RahmenAuffuellen hat " .. ERBT
            .. " als Bereich behandelt (radius hineingefuellt)",
            e2 and e2["radius"], nil)
    end

    Sp.Laden()
    for _, r in ipairs(Sp.RAHMEN) do
        for _, was in ipairs(Sp.ERBBAR) do
            pruefe("E Vorgabe: " .. r .. " erbt " .. was,
                Sp.ErbtVon(r, was), nil)
            pruefe("E Vorgabe: Quelle von " .. r .. "/" .. was
                .. " ist nicht er selbst", Sp.Quelle(r, was), r)
            pruefe("E Vorgabe: " .. r .. " erbt " .. was .. " wirksam",
                Sp.Erbt(r, was), false)
        end
    end

    -- Eine Kette darf nie an der Bremse haengenbleiben, bevor sie zu
    -- Ende ist: mehr Rahmen als KETTE_MAX wäre genau das.
    wahr("E KETTE_MAX ist kleiner als die Zahl der Rahmen",
        Sp.KETTE_MAX >= #Sp.RAHMEN)

    -------------------------------------------------
    -- E1. Erben, und zwar LEBENDIG
    -------------------------------------------------
    pruefe("E1 Sp.Erben nimmt die Quelle nicht an",
        Sp.Erben("ziel", "aussehen", "spieler"), true)
    pruefe("E1 ErbtVon sagt die falsche Quelle",
        Sp.ErbtVon("ziel", "aussehen"), "spieler")
    pruefe("E1 Quelle ist nicht der Spielerrahmen",
        Sp.Quelle("ziel", "aussehen"), "spieler")
    pruefe("E1 Erbt sagt nein", Sp.Erbt("ziel", "aussehen"), true)

    -- DIE BEHAUPTUNG, AN DER ALLES HAENGT: dieselbe TABELLE, nicht
    -- dieselben Werte.
    wahr("E1 Erbe und Quelle teilen NICHT dieselbe Tabelle"
        .. " -- das waere eine Kopie und nicht lebendig",
        Sp.Rahmenteil("ziel", "aussehen")
            == Sp.Rahmenteil("spieler", "aussehen"))

    -- Lebendig heißt: die Änderung an der Quelle kommt an.
    Sp.Rahmenteil("spieler", "aussehen")["radius"] = 13
    pruefe("E1 die Änderung an der Quelle kommt beim Erben nicht an",
        Sp.Rahmenteil("ziel", "aussehen")["radius"], 13)
    pruefe("E1 der Abdruck von Erbe und Quelle ist verschieden",
        Sp.Abdruck("ziel", "aussehen"), Sp.Abdruck("spieler", "aussehen"))

    -- DAS BEISPIEL DES NUTZERS: "klick" NICHT geerbt, während
    -- "aussehen" geerbt ist.
    pruefe("E1 klick ist mitgeerbt worden",
        Sp.ErbtVon("ziel", "klick"), nil)
    wahr("E1 klick teilt die Tabelle mit der Quelle -- je Bereich"
        .. " einzeln trägt nicht",
        Sp.Rahmenteil("ziel", "klick")
            ~= Sp.Rahmenteil("spieler", "klick"))

    -- GEGENPROBE zur Trennung: ein anderer Rahmen bleibt eigen.
    wahr("E1 ein unbeteiligter Rahmen erbt mit",
        Sp.Rahmenteil("fokus", "aussehen")
            ~= Sp.Rahmenteil("spieler", "aussehen"))

    -------------------------------------------------
    -- E2. Eine Kette über DREI Rahmen
    -------------------------------------------------
    pruefe("E2 zielziel erbt nicht von ziel",
        Sp.Erben("zielziel", "aussehen", "ziel"), true)
    pruefe("E2 die Kette endet nicht beim Spielerrahmen",
        Sp.Quelle("zielziel", "aussehen"), "spieler")
    wahr("E2 das Ende der Kette teilt die Tabelle nicht",
        Sp.Rahmenteil("zielziel", "aussehen")
            == Sp.Rahmenteil("spieler", "aussehen"))
    -- Und die UNMITTELBARE Einstellung bleibt, was sie ist: der
    -- Bericht soll "ziel" sagen und nicht "spieler".
    pruefe("E2 ErbtVon nennt das Ende der Kette statt der Einstellung",
        Sp.ErbtVon("zielziel", "aussehen"), "ziel")

    -------------------------------------------------
    -- E3. KREISE
    --
    -- Zwei Dinge, und beide sind nötig: Sp.Erben verweigert eine
    -- Einstellung, die einen Kreis ergaebe -- und die Auflistung
    -- selbst trägt einen Kreis, der schon in der Datenbank steht.
    -- Eine Datenbank kann nach einem Absturz oder nach einem /run
    -- alles enthalten, und Sp.Rahmenteil läuft bei JEDEM
    -- Auffrischen.
    -------------------------------------------------
    local ok3, grund3 = Sp.Erben("spieler", "aussehen", "zielziel")
    pruefe("E3 Sp.Erben nimmt einen Kreis an", ok3, false)
    wahr("E3 Sp.Erben nennt keinen Grund", type(grund3) == "string")
    pruefe("E3 der Kreis ist trotzdem in der Datenbank gelandet",
        Sp.ErbtVon("spieler", "aussehen"), nil)

    local ok3b, grund3b = Sp.Erben("spieler", "aussehen", "spieler")
    pruefe("E3 Sp.Erben nimmt den Selbstbezug an", ok3b, false)
    wahr("E3 Selbstbezug ohne Grund", type(grund3b) == "string")

    -- GEGENPROBE: eine Quelle, die KEINEN Kreis ergibt, geht weiter.
    pruefe("E3 eine erlaubte Quelle wird abgewiesen",
        Sp.Erben("fokus", "aussehen", "spieler"), true)
    pruefe("E3 Sp.Erben(nil) räumt nicht weg",
        Sp.Erben("fokus", "aussehen", nil), true)
    pruefe("E3 nach eigen steht noch eine Quelle da",
        Sp.ErbtVon("fokus", "aussehen"), nil)
    -- UND DER SCHLUESSEL IST WIRKLICH WEG, nicht auf false. "Nicht
    -- geerbt" IST der fehlende Schlüssel -- ein false daeche nur so
    -- aus wie eigen, stuende aber in der gespeicherten Datei und
    -- müsste von jeder späteren Wanderung mitgeschleppt werden.
    -- Regel 9 ("beim Abschalten false") gilt hier NICHT: sie gilt für
    -- einen Haken mit zwei Zustaenden, den Auffüllen sonst
    -- zurückholt -- und für "erbt" gibt es gar keine Vorgabe.
    do
        local e = Sp.db["rahmen"]["fokus"][ERBT]
        wahr("E3 nach eigen steht ein Schlüssel aussehen in " .. ERBT,
            e == nil or e["aussehen"] == nil)
        if type(e) == "table" then
            local zahl = 0
            for _ in pairs(e) do zahl = zahl + 1 end
            pruefe("E3 " .. ERBT .. " ist nach eigen nicht leer", zahl, 0)
        end
    end

    -------------------------------------------------
    -- E4. EINE VON HAND VERBOGENE DATENBANK
    --
    -- Der Kreis wird unmittelbar in SanaDB geschrieben, also an
    -- Sp.Erben vorbei. Sp.Rahmenteil darf dann nicht hängen und
    -- nicht werfen, und es muss auf den EIGENEN Abschnitt
    -- zurueckfallen. STILL zurueckfallen wäre falsch -- der Bericht
    -- muss es nennen können, darum der zweite Rückgabewert.
    -------------------------------------------------
    do
        local alle = Sp.db["rahmen"]
        alle["begleiter"][ERBT] = {["aussehen"] = "fokus"}
        alle["fokus"][ERBT] = {["aussehen"] = "begleiter"}

        local okQ, quelle, grund = pcall(Sp.Quelle, "begleiter", "aussehen")
        wahr("E4 Sp.Quelle wirft auf einem Kreis", okQ)
        pruefe("E4 Sp.Quelle fällt nicht auf den eigenen Abschnitt zurück",
            quelle, "begleiter")
        wahr("E4 Sp.Quelle nennt den Kreis nicht",
            type(grund) == "string" and grund:find("Kreis") ~= nil)

        local okT, teil = pcall(Sp.Rahmenteil, "begleiter", "aussehen")
        wahr("E4 Sp.Rahmenteil wirft auf einem Kreis", okT)
        wahr("E4 Sp.Rahmenteil liefert keinen Abschnitt",
            type(teil) == "table")
        -- Zurück auf den EIGENEN: der Kreis darf nicht dazu führen,
        -- dass zwei Rahmen sich eine Tabelle teilen.
        wahr("E4 der Kreis teilt die Tabelle doch",
            teil ~= Sp.Rahmenteil("fokus", "aussehen"))
        -- Und der Bericht muss es sagen.
        local bericht = table.concat(Sp.Bericht(), "\n")
        wahr("E4 der Bericht nennt den Abbruch nicht",
            bericht:find("ABBRUCH") ~= nil)

        alle["begleiter"][ERBT] = nil
        alle["fokus"][ERBT] = nil

        -- UND DER SELBSTBEZUG VON HAND: A erbt von A. Der Kreiswaechter
        -- fängt ihn auch, aber mit dem Wort "Kreis" -- und das ist
        -- im Bericht irreführend, wenn nur ein Rahmen beteiligt ist.
        -- Darum eine eigene Zeile, und darum hier eine eigene
        -- Behauptung über den GRUND.
        alle["begleiter"][ERBT] = {["aussehen"] = "begleiter"}
        local quelle2, grund2 = Sp.Quelle("begleiter", "aussehen")
        pruefe("E4 der Selbstbezug fällt nicht auf den eigenen"
            .. " Abschnitt zurück", quelle2, "begleiter")
        wahr("E4 der Selbstbezug wird als Kreis gemeldet statt als"
            .. " Selbstbezug: " .. tostring(grund2),
            type(grund2) == "string" and grund2:find("Selbstbezug") ~= nil)
        alle["begleiter"][ERBT] = nil
    end

    -------------------------------------------------
    -- E5. EINE QUELLE, DIE ES NICHT GIBT, ZAEHLT WIE EIGEN
    -------------------------------------------------
    do
        local alle = Sp.db["rahmen"]
        -- GEMESSEN AN "aussehen" (bis 0.52.1 an "ressourcen"): den
        -- Bereich gibt es nicht mehr, und Sp.ErbtVon gäbe für ihn
        -- gar nichts erst zurück -- die Frage wäre eine andere.
        alle["begleiter"][ERBT] = {["aussehen"] = "gibtsnicht"}
        pruefe("E5 eine unbekannte Quelle wird nicht gemeldet",
            Sp.ErbtVon("begleiter", "aussehen"), "gibtsnicht")
        local quelle, grund = Sp.Quelle("begleiter", "aussehen")
        pruefe("E5 eine unbekannte Quelle zählt nicht wie eigen",
            quelle, "begleiter")
        wahr("E5 der Grund nennt die unbekannte Quelle nicht",
            type(grund) == "string" and grund:find("unbekannte") ~= nil)
        pruefe("E5 eine unbekannte Quelle sperrt den Bereich",
            Sp.Erbt("begleiter", "aussehen"), false)
        -- GEGENPROBE: schreiben darf man dann WEITER -- es ist der
        -- eigene Abschnitt.
        pruefe("E5 Sp.Setzen verweigert auf einer unbekannten Quelle",
            Sp.Setzen("begleiter", "aussehen", "radius", 15), true)
        pruefe("E5 der Wert ist nicht angekommen",
            Sp.Rahmenteil("begleiter", "aussehen")["radius"], 15)
        alle["begleiter"][ERBT] = nil
    end

    -------------------------------------------------
    -- E6. Sp.Setzen: DER RIEGEL IM DATENMODELL
    --
    -- Eine gesperrte Oberfläche ist eine Zusage, keine Garantie.
    -- Hier wird am Datenmodell gemessen: der Abdruck der QUELLE darf
    -- sich nicht ändern, wenn der Erbe schreibt.
    -------------------------------------------------
    do
        local vorher = Sp.Abdruck("spieler", "aussehen")
        local ok6, grund6 = Sp.Setzen("ziel", "aussehen", "radius", 3)
        pruefe("E6 Sp.Setzen schreibt auf einem geerbten Bereich", ok6, false)
        wahr("E6 Sp.Setzen nennt keinen Grund", type(grund6) == "string")
        pruefe("E6 DER ABDRUCK DER QUELLE HAT SICH GEAENDERT",
            Sp.Abdruck("spieler", "aussehen"), vorher)

        -- GEGENPROBE: auf dem EIGENEN Bereich schreibt es.
        pruefe("E6 Sp.Setzen schreibt nicht auf dem eigenen Bereich",
            Sp.Setzen("spieler", "aussehen", "radius", 9), true)
        pruefe("E6 der eigene Wert ist nicht angekommen",
            Sp.Rahmenteil("spieler", "aussehen")["radius"], 9)
        wahr("E6 der Abdruck hat sich NICHT geaendert -- dann prueft er nichts",
            Sp.Abdruck("spieler", "aussehen") ~= vorher)

        -- Ein PFAD, eine Stufe tiefer -- so schreibt die Klickseite
        -- ihre Zeilenfelder. (Bis 0.19.0 stand hier die Seite
        -- "Auren-Arten" mit {"entfernArten", "Enrage"}; den Abschnitt
        -- gibt es nicht mehr, den Weg schon.)
        Sp.Setzen("spieler", "klick", "gefuellt", false)
        local liste = Sp.Rahmenteil("spieler", "klick")["liste"]
        liste[1] = {["taste"] = "1"}
        pruefe("E6 ein Pfad eine Stufe tiefer wird abgewiesen",
            Sp.Setzen("spieler", "klick", {"liste", 1, "taste"}, "2"), true)
        pruefe("E6 der tiefe Wert ist nicht angekommen",
            Sp.Rahmenteil("spieler", "klick")["liste"][1]["taste"], "2")
        -- Eine Zwischenstufe, die es nicht gibt, wird NICHT angelegt.
        pruefe("E6 ein Pfad ins Leere legt etwas an",
            Sp.Setzen("spieler", "klick", {"gibtsnicht", "x"}, 1), false)
        pruefe("E6 der Pfad ins Leere hat eine Tabelle angelegt",
            Sp.Rahmenteil("spieler", "klick")["gibtsnicht"], nil)
    end

    -------------------------------------------------
    -- E7. Der Bericht
    -------------------------------------------------
    do
        local z = Sp.Bericht()
        wahr("E7 der Bericht ist keine Liste", type(z) == "table")
        local ganz = table.concat(z, "\n")
        for _, r in ipairs(Sp.RAHMEN) do
            wahr("E7 der Bericht nennt " .. r .. " nicht",
                ganz:find(r, 1, true) ~= nil)
        end
        wahr("E7 der Bericht sagt nicht, woher geerbt wird",
            ganz:find("aussehen <- spieler", 1, true) ~= nil)
        wahr("E7 der Bericht nennt die Kette nicht",
            ganz:find("Kette endet bei spieler", 1, true) ~= nil)
        wahr("E7 der Bericht sagt nicht, dass die Tabelle geteilt wird",
            ganz:find("lebendig", 1, true) ~= nil)
    end

    -- Aufraeumen: die folgenden Laeufe sollen eine eigene Datenbank
    -- sehen. (Es folgt nichts mehr -- aber der nächste, der hier
    -- etwas anhängt, soll nicht über geerbte Rahmen stolpern.)
    for _, r in ipairs(Sp.RAHMEN) do
        for _, was in ipairs(Sp.ERBBAR) do
            Sp.Erben(r, was, nil)
        end
    end
    for _, r in ipairs(Sp.RAHMEN) do
        for _, was in ipairs(Sp.ERBBAR) do
            pruefe("E Aufraeumen: " .. r .. "/" .. was .. " erbt noch",
                Sp.ErbtVon(r, was), nil)
        end
    end
end

print(fehler == 0 and "kern_dry: alles gut" or ("kern_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
