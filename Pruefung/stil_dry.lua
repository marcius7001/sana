-- Trockenlauf für Oberflaeche/Stil.lua -- die Farbtafel, die
-- Akzentfarbe und die flache Fläche.
--
-- ERST DAS INSTRUMENT BELEGEN, DANN DAMIT MESSEN: die Läufe der
-- Bedienelemente messen gegen St.FARBE und St.Akzent. Stimmte die
-- Quelle nicht, wären sie alle gleichzeitig grün und gleichzeitig
-- falsch.
--
-- Umgebungsvariablen: SANA, TOC, KARG=1, KLASSE=<Klassenkürzel>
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
local function nahe(t, ist, soll, toleranz)
    if type(ist) ~= "number" then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet etwa "
            .. tostring(soll))
        return
    end
    if math.abs(ist - soll) > (toleranz or 0.001) then
        melde(t .. " -> " .. ist .. ", erwartet etwa " .. soll)
    end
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
local DATEIEN = AusToc(TOC)

local function Laden(zusatz)
    local welt = {print = function() end, gruppe = 5, leben = "GEHEIM",
        lebenMax = "GEHEIM", name = "GEHEIM", klasse = "PRIEST",
        kraftTyp = 0, kraftToken = "MANA", zeiger = {0, 0},
        keineVorlagen = os.getenv("KARG") == "1"}
    for k, v in pairs(zusatz or {}) do welt[k] = v end
    local S, u = Stube.Laden(WURZEL, DATEIEN, welt)
    return S, welt, u
end

local S, _welt, u = Laden()
-- CreateFrame lebt in der Attrappe, nicht hier: die Stube setzt sie
-- den Addon-Dateien als Umgebung, der Lauf selbst sieht sie nicht.
local CreateFrame, UIParent = u.CreateFrame, u.UIParent
local St = S.oberflaeche and S.oberflaeche.stil
wahr("0 Oberflaeche/Stil.lua ist nicht angemeldet", St ~= nil)
if not St then
    print("stil_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

-------------------------------------------------
-- 1. DIE FARBTAFEL IST VOLLSTÄNDIG
--
-- Gezählt und benannt: ein fehlender Eintrag fällt sonst erst im
-- Spiel auf, und zwar als unsichtbares Element -- St.FARBE.rand ist
-- nil, SetVertexColor(nil, ...) wirft, W.Gelingt fängt es, und der
-- Rand ist einfach nicht da.
-------------------------------------------------
local TOENE = {"flaeche", "hover", "rand", "kasten", "spur", "pfeil",
               "text", "textAus", "textLeise", "marke",
               "tafel", "tafelLeise"}
wahr("1 St.FARBE fehlt", type(St.FARBE) == "table")
for _, name in ipairs(TOENE) do
    local f = St.FARBE[name]
    if type(f) ~= "table" then
        melde("1 St.FARBE." .. name .. " fehlt")
    else
        pruefe("1 St.FARBE." .. name .. " hat nicht vier Werte", #f, 4)
        for i = 1, 4 do
            local v = f[i]
            if type(v) ~= "number" or v < 0 or v > 1 then
                melde("1 St.FARBE." .. name .. "[" .. i .. "] = "
                    .. tostring(v) .. " liegt nicht in 0..1")
            end
        end
    end
end
-- GEGENPROBE: die Tafel hat nicht MEHR, als hier steht. Ein Ton, den
-- niemand nennt, ist ein Ton, den niemand pflegt.
local wieviele = 0
for _ in pairs(St.FARBE) do wieviele = wieviele + 1 end
pruefe("1 die Farbtafel hat unbenannte Einträge", wieviele, #TOENE)

-- Die Maße. Sie stehen auch in Media/Rund (Radien) und in
-- Kern/Aussehen.lua (RADIUS_MAX = 16).
pruefe("1 St.RAND ist nicht 1", St.RAND, 1)
wahr("1 St.RADIUS liegt nicht in 0..16",
    type(St.RADIUS) == "number" and St.RADIUS >= 0 and St.RADIUS <= 16)
wahr("1 St.RADIUS_KLEIN ist nicht kleiner als St.RADIUS",
    St.RADIUS_KLEIN < St.RADIUS)
wahr("1 St.ZEICHEN ist keine brauchbare Größe",
    type(St.ZEICHEN) == "number" and St.ZEICHEN >= 6)

-- Die beiden Zeichen zeigen in den Medienordner UND tragen den
-- Addon-Ordner aus Kern/Kennung.lua -- abgeschrieben wäre der Pfad
-- beim Umbenennen still falsch.
for _, paar in ipairs({{"HAKEN", "Haken.tga"}, {"PFEIL", "Pfeil.tga"},
    {"KEHRE", "Kehre.tga"}}) do
    local pfad = St[paar[1]]
    wahr("1 St." .. paar[1] .. " ist kein Pfad", type(pfad) == "string")
    if type(pfad) == "string" then
        wahr("1 St." .. paar[1] .. " endet nicht auf " .. paar[2],
            pfad:sub(-#paar[2]) == paar[2])
        wahr("1 St." .. paar[1] .. " nennt den Addon-Ordner nicht",
            pfad:find(S.ORDNER, 1, true) ~= nil)
        -- UND DIE DATEI LIEGT WIRKLICH DA. Ein falscher Pfad ist im
        -- Spiel still: SetTexture wirft nicht, die Fläche bleibt leer.
        local rel = pfad:gsub("\\", "/"):gsub(".*/Media/", "Media/")
        local f = io.open(WURZEL .. "/" .. rel, "rb")
        if not f then
            melde("1 St." .. paar[1] .. " zeigt auf eine Datei, die es"
                .. " nicht gibt: " .. rel)
        else
            f:close()
        end
    end
end

-------------------------------------------------
-- 2. DIE AKZENTFARBE IST DIE KLASSENFARBE
-------------------------------------------------
local function Klassenfarbe(klasse, zusatz)
    local welt = {klasse = klasse}
    for k, v in pairs(zusatz or {}) do welt[k] = v end
    local S2 = Laden(welt)
    return S2.oberflaeche.stil, S2
end

do
    -- DRUID ist FF7C0A, Helligkeit etwa 0,589 -- unter der
    -- Dämpfungsschwelle, kommt also unverändert durch. Das ist der
    -- Normalfall.
    --
    -- GETEILT UND NICHT GERUNDET (0.48.1): der Client hält die Farbe
    -- als 0-255-Wert, C_ClassColor.GetClassColor gibt sie genau so
    -- geteilt heraus. 0,49 war eine Abschrift auf zwei Stellen und
    -- lag 0,004 daneben -- hier steht die Zahl selbst, in derselben
    -- Form wie in Pruefung/stube.lua, aber aus dem Hexwert daneben
    -- gelesen und nicht von dort übernommen.
    local St2 = Klassenfarbe("DRUID")
    local r, g, b, a = St2.Akzent(1)
    nahe("2 Akzent DRUID r", r, 255/255)
    nahe("2 Akzent DRUID g", g, 124/255)
    nahe("2 Akzent DRUID b", b, 10/255)
    pruefe("2 DRUID wird gedämpft, obwohl die Farbe dunkel genug ist",
        a, 1)

    -- Die Deckkraft geht durch: eine Fläche will wenig davon.
    local _, _, _, a3 = St2.Akzent(0.3)
    nahe("2 die Deckkraft kommt nicht an", a3, 0.3)
end

do
    -- PRIESTER IST WEISS, und weiß als Fläche unter Text ist grell.
    -- Gemessen wird die Dämpfung, nicht der Klassenname: die Regel
    -- soll auch für eine helle Klasse gelten, die es noch nicht gibt.
    local St2 = Klassenfarbe("PRIEST")
    local r, g, b, a = St2.Akzent(1)
    nahe("2 Akzent PRIEST r", r, 1)
    nahe("2 Akzent PRIEST g", g, 1)
    nahe("2 Akzent PRIEST b", b, 1)
    wahr("2 WEISS WIRD NICHT GEDÄMPFT -> " .. tostring(a), a < 1)
    -- Und zwar genau auf die Schwelle: Helligkeit 1, Schwelle 0,72.
    nahe("2 die Dämpfung trifft nicht die Schwelle", a, 0.72, 0.01)
end

-- DAS INSTRUMENT ZUERST: DIE DREIZEHN KLASSENFARBEN (0.48.1)
--
-- Jeder Lauf, der eine Klassenfarbe prüft, messt gegen die Tabelle
-- der Attrappe. Stimmte die nicht, wären sie alle gleichzeitig grün
-- und gleichzeitig falsch -- dieselbe Begründung wie für St.FARBE
-- oben.
--
-- HIER STEHT DIE LISTE EIN ZWEITES MAL, und das ist der einzige Ort,
-- an dem das richtig ist. Sonst gilt "messen, nicht abschreiben" --
-- aber ein Instrument kann sich nicht selbst belegen: eine Prüfung,
-- die die Zahlen aus derselben Tabelle holt, die sie prüft, ist mit
-- sich einig und weiß nichts. Zwei unabhängige Abschriften derselben
-- Doku (warcraft.wiki.gg/wiki/Class_colors, 0-255-Werte) fangen
-- dagegen genau den Fall, der 0.48.1 ausgelöst hat: in der Attrappe
-- stand der Moench auf 0,59 -- 00FF96, die Farbe VOR Dragonflight.
-- Seit Patch 10.0.0 ist er 00FF98.
--
-- Blizzards eigene Datei trägt keine Zahlen (Blizzard_SharedXML/
-- ClassColors.lua fragt C_ClassColor.GetClassColor, in beiden
-- Baeumen zeichengleich) -- es gibt also keinen Quellbaum, aus dem
-- sich diese Liste holen liesse; sie liegt in ChrClasses.db2.
do
    local HEX = {
        DEATHKNIGHT = {196,  30,  58},  -- C41E3A
        DEMONHUNTER = {163,  48, 201},  -- A330C9
        DRUID       = {255, 124,  10},  -- FF7C0A
        EVOKER      = { 51, 147, 127},  -- 33937F
        HUNTER      = {170, 211, 114},  -- AAD372
        MAGE        = { 63, 199, 235},  -- 3FC7EB
        MONK        = {  0, 255, 152},  -- 00FF98
        PALADIN     = {244, 140, 186},  -- F48CBA
        PRIEST      = {255, 255, 255},  -- FFFFFF
        ROGUE       = {255, 244, 104},  -- FFF468
        SHAMAN      = {  0, 112, 221},  -- 0070DD
        WARLOCK     = {135, 136, 238},  -- 8788EE
        WARRIOR     = {198, 155, 109},  -- C69B6D
    }
    local _, _, u3 = Laden()
    local tabelle = u3.RAID_CLASS_COLORS
    wahr("2 die Attrappe hat keine Klassenfarbtabelle",
        type(tabelle) == "table")
    local gemessen = 0
    for klasse, soll in pairs(HEX) do
        local ist = (type(tabelle) == "table") and tabelle[klasse] or nil
        if type(ist) ~= "table" then
            melde("2 " .. klasse .. " fehlt in der Attrappe")
        else
            gemessen = gemessen + 1
            -- Toleranz ein Viertel Stufe: geteilt werden muss es,
            -- gerundet darf es nicht sein (0,49 statt 124/255 liegt
            -- eine ganze Stufe daneben und fällt hier durch).
            nahe("2 " .. klasse .. " r", ist.r, soll[1] / 255, 1 / 1020)
            nahe("2 " .. klasse .. " g", ist.g, soll[2] / 255, 1 / 1020)
            nahe("2 " .. klasse .. " b", ist.b, soll[3] / 255, 1 / 1020)
        end
    end
    -- Ohne diese Zeile sagte die Schleife nichts, wenn HEX leer wäre.
    pruefe("2 Zahl der belegten Klassenfarben", gemessen, 13)
end

-- WEN DIE DAEMPFUNG WIRKLICH TRIFFT -- NAMENTLICH (0.48.1)
--
-- Die Schwelle allein nachzurechnen wäre tautologisch: dieselbe
-- Formel zweimal, und beide Seiten wären gleichzeitig falsch. Hier
-- stehen darum die NAMEN. Das ist eine Behauptung über die Welt und
-- nicht über den Code: bei Schwelle 0,72 und den Klassenfarben des
-- Clients sind genau drei Klassen hell genug -- Priester (1,000),
-- Schurke (0,907) und knapp der Jaeger (0,736).
--
-- Die Zeile wird rot, wenn Blizzard eine Klassenfarbe ändert, wenn
-- die Schwelle verschoben wird, wenn die Gewichte der Helligkeit
-- getauscht werden oder wenn eine neue Klasse dazukommt. Genau das
-- ist gemeint; der Kommentar in Oberflaeche/Stil.lua nannte bis
-- 0.48.1 den Magier, und der kommt auf 0,637.
--
-- Gefahren wird mit EINEM Laden und St.AkzentNeu() dazwischen, nicht
-- mit dreizehn: das Lesen beim ersten Zugriff und das Wegwerfen des
-- Gemerkten sind dieselben Wege, die Sana.lua bei PLAYER_LOGIN geht.
do
    local S2, welt2, u2 = Laden({klasse = "PRIEST"})
    local St2 = S2.oberflaeche.stil
    local tabelle = u2.RAID_CLASS_COLORS
    local GEDAEMPFT = {PRIEST = true, ROGUE = true, HUNTER = true}

    wahr("2 die Attrappe hat keine Klassenfarbtabelle",
        type(tabelle) == "table")
    local namen = {}
    for klasse in pairs(tabelle or {}) do namen[#namen + 1] = klasse end
    table.sort(namen)
    -- Ohne diese Zeile sagte die Schleife nichts: eine leere Tabelle
    -- liefe durch und bliebe grün.
    pruefe("2 Zahl der Klassen in der Attrappe", #namen, 13)

    local wieviele = 0
    for _, klasse in ipairs(namen) do
        welt2.klasse = klasse
        St2.AkzentNeu()
        local _, _, _, a = St2.Akzent(1)
        local istGedaempft = type(a) == "number" and a < 0.999
        if istGedaempft then wieviele = wieviele + 1 end
        pruefe("2 " .. klasse .. ": gedaempft?", istGedaempft,
            GEDAEMPFT[klasse] == true)
    end
    pruefe("2 Zahl der gedaempften Klassen", wieviele, 3)

    welt2.klasse = "PRIEST"
    St2.AkzentNeu()
end

do
    -- EINE KLASSE, DIE DIE TABELLE NICHT KENNT, muss die Vorgabe
    -- geben und nicht nil: eine Farbe, die nil ist, wirft in
    -- SetVertexColor.
    local St2 = Klassenfarbe("GIBTSNICHT")
    local r, g, b, a = St2.Akzent(1)
    nahe("2 unbekannte Klasse r", r, 0.7)
    nahe("2 unbekannte Klasse g", g, 0.7)
    nahe("2 unbekannte Klasse b", b, 0.7)
    pruefe("2 die Vorgabe wird gedämpft", a, 1)
end

do
    -- GEHEIME IDENTITÄT: UnitClassBase trägt
    -- SecretWhenUnitIdentityRestricted, gibt also einen GEHEIMWERT --
    -- und ein Geheimwert als Tabellenschlüssel WIRFT. Hier muss die
    -- Vorgabe herauskommen und kein Fehler; das ist der Weg durch
    -- W.Lesbar in Lesen().
    local St2 = Klassenfarbe("DRUID", {identitaetGeheim = true})
    local ok, r = pcall(St2.Akzent, 1)
    wahr("2 EINE GEHEIME KLASSE WIRFT: " .. tostring(r), ok)
    if ok then
        nahe("2 geheime Klasse gibt nicht die Vorgabe", r, 0.7)
    end
end

do
    -- St.AkzentNeu() wirft das Gemerkte weg. Gemessen wird, dass
    -- DANACH neu gelesen wird -- sonst stünde die Oberfläche nach dem
    -- Anmelden still auf Grau.
    local S2, welt = Laden({klasse = "DRUID"})
    local St2 = S2.oberflaeche.stil
    local vorher = select(1, St2.Akzent(1))
    nahe("2 vor dem Wechsel", vorher, 1)
    welt.klasse = "SHAMAN"              -- 0070DD
    local ohneNeu = select(1, St2.Akzent(1))
    nahe("2 die Farbe wird nicht gemerkt -- jeder Zugriff liest neu",
        ohneNeu, 1)
    pruefe("2 St.AkzentNeu gibt nicht wahr", St2.AkzentNeu(), true)
    local nachher = select(1, St2.Akzent(1))
    nahe("2 NACH AkzentNeu WIRD NICHT NEU GELESEN", nachher, 0)
end

-- St.AkzentFarbe gibt dieselbe Farbe als Tabelle.
do
    local r, g, b, a = St.Akzent(0.5)
    local t = St.AkzentFarbe(0.5)
    wahr("2 St.AkzentFarbe gibt keine Tabelle mit vier Werten",
        type(t) == "table" and #t == 4)
    if type(t) == "table" then
        nahe("2 AkzentFarbe r", t[1], r)
        nahe("2 AkzentFarbe g", t[2], g)
        nahe("2 AkzentFarbe b", t[3], b)
        nahe("2 AkzentFarbe a", t[4], a)
    end
end

-------------------------------------------------
-- 3. DIE FLACHE FLÄCHE
--
-- St.Flaeche geht über A.Rundrahmen. Gemessen wird, dass sie das
-- WIRKLICH tut (ein zweiter Rundungsapparat wäre die Sache ein
-- zweites Mal) und dass die Farben aus der Tafel kommen.
-------------------------------------------------
do
    local rahmen = CreateFrame("Frame", nil, UIParent)
    local form = St.Flaeche(rahmen)
    wahr("3 St.Flaeche gibt keine Form", type(form) == "table")
    if type(form) == "table" then
        pruefe("3 die Form hängt nicht am Rahmen",
            rahmen._sanaRundrahmen, form)
        pruefe("3 der Radius ist nicht St.RADIUS", form.radius, St.RADIUS)
        pruefe("3 die Randdicke ist nicht St.RAND", form.dicke, St.RAND)
        for i = 1, 4 do
            nahe("3 Grundfarbe [" .. i .. "]",
                form.hintergrund[i], St.FARBE.flaeche[i])
            nahe("3 Randfarbe [" .. i .. "]", form.rand[i], St.FARBE.rand[i])
        end
        -- ZWEIMAL KLEIDEN LEGT NICHT ZWEI FORMEN AN. Täte es das,
        -- stapelten sich bei jedem Auffrischen Texturen.
        pruefe("3 zweimal kleiden gibt eine zweite Form",
            St.Flaeche(rahmen), form)
    end

    -- Ohne Rand, mit eigenem Radius.
    local r2 = CreateFrame("Frame", nil, UIParent)
    local f2 = St.Flaeche(r2, {rand = false, radius = St.RADIUS_KLEIN})
    wahr("3 St.Flaeche ohne Rand gibt keine Form", type(f2) == "table")
    if type(f2) == "table" then
        pruefe("3 der eigene Radius kommt nicht an",
            f2.radius, St.RADIUS_KLEIN)
        pruefe("3 rand = false legt trotzdem einen Rand an", f2.rand, false)
    end

    -- Umfärben ohne die Form herumzureichen.
    pruefe("3 St.Form findet die Form nicht", St.Form(rahmen), form)
    pruefe("3 St.Form auf einem nackten Rahmen gibt etwas",
        St.Form(CreateFrame("Frame", nil, UIParent)), nil)
    wahr("3 St.Grund schreibt nicht", St.Grund(rahmen, St.FARBE.hover))
    nahe("3 St.Grund hat nicht umgefärbt",
        form.hintergrund[1], St.FARBE.hover[1])
    wahr("3 St.RandFarbe schreibt nicht",
        St.RandFarbe(rahmen, St.AkzentFarbe(1)))
    nahe("3 St.RandFarbe hat nicht umgefärbt",
        form.rand[1], select(1, St.Akzent(1)))
    wahr("3 St.RandFarbe(nil) nimmt den Rand nicht weg",
        St.RandFarbe(rahmen, nil) and form.rand == false)
    -- GEGENPROBE: auf einem ungekleideten Rahmen schreiben die beiden
    -- NICHT und sagen das auch.
    local nackt = CreateFrame("Frame", nil, UIParent)
    pruefe("3 St.Grund schreibt auf einem ungekleideten Rahmen",
        St.Grund(nackt, St.FARBE.hover), false)
    pruefe("3 St.RandFarbe schreibt auf einem ungekleideten Rahmen",
        St.RandFarbe(nackt, St.FARBE.rand), false)
end

-------------------------------------------------
-- 4. DIE ZEICHEN
-------------------------------------------------
do
    local rahmen = CreateFrame("Frame", nil, UIParent)
    local haken = St.Zeichen(rahmen, "haken")
    wahr("4 St.Zeichen gibt keine Textur", type(haken) == "table")
    if type(haken) == "table" then
        pruefe("4 der Haken zeigt auf die falsche Datei",
            haken._textur, St.HAKEN)
        -- nahe UND NICHT pruefe: P.Groesse rundet auf ganze
        -- Bildpunkte, heraus kommt eine Fließkommazahl.
        nahe("4 die Vorgabegröße ist nicht St.ZEICHEN",
            haken:GetWidth(), St.ZEICHEN, 0.5)
    end
    local pfeil = St.Zeichen(rahmen, "pfeil", 14)
    if type(pfeil) == "table" then
        pruefe("4 der Pfeil zeigt auf die falsche Datei",
            pfeil._textur, St.PFEIL)
        nahe("4 die eigene Größe kommt nicht an", pfeil:GetWidth(), 14, 0.5)
    end
    -- Ein unbekannter Name gibt den Pfeil und nicht nil: eine Textur,
    -- die nil ist, bricht den Aufbau des ganzen Bausteins ab.
    local wasAuchImmer = St.Zeichen(rahmen, "gibtsnicht")
    wahr("4 ein unbekannter Name gibt keine Textur",
        type(wasAuchImmer) == "table")
end

-------------------------------------------------
-- 5. DER BERICHT
-------------------------------------------------
do
    local z = St.Bericht()
    wahr("5 der Bericht ist leer", type(z) == "table" and #z > 0)
    if os.getenv("LAUT") == "1" then
        for _, zeile in ipairs(z) do print("   | " .. zeile) end
    end
end

print(fehler == 0 and "stil_dry: alles gut"
    or ("stil_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
