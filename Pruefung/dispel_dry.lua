--[[
Trockenlauf 0.20.0: die eigenen Dispel-Grafiken.

Zwei Dinge werden geprüft, und sie hängen zusammen:

  A. DIE DATEIEN IM REPO. Es gibt im Spiel KEINE Existenzpruefung für
     Dateipfade. SetTexture auf einen Pfad, den es nicht gibt, wirft
     nicht -- die Fläche bleibt leer. Hier ist die einzige Stelle, an
     der sich nachsehen lässt, dass jede Datei da ist, einen gültigen
     TGA-Kopf hat und wirklich das Bild enthält, das Module und
     texCoords behaupten. Gebaut nach dem Muster von
     Pruefung/gerippe_dry.lua, Abschnitt 5c (die Rundungen).

  B. DAS MODUL Module/Dispelbilder.lua. Dass seine drei Tabellen
     vollständig sind, dass sie auf die Dateien unter A zeigen, und
     dass sie auf einem Client, dem Teile fehlen, nil geben statt zu
     werfen.

Umgebungsvariablen: TOC, KARG, LAUT.
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")

local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local LAUT = os.getenv("LAUT") == "1"

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end
local function nahe(t, ist, soll, schlupf)
    if type(ist) ~= "number" or math.abs(ist - soll) > schlupf then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll)
            .. " +- " .. tostring(schlupf))
    end
end

local MEDIEN = "Media/Dispel/"

local function LiesRoh(rel)
    -- "rb" und keine Ersetzung von \r\n: bei einer Binaerdatei wäre
    -- das eine Verfaelschung. gerippe_dry.lua hat sich genau daran
    -- einmal die Haende verbrannt.
    local f = io.open(WURZEL .. "/" .. rel, "rb")
    if not f then return nil end
    local s = f:read("*a"); f:close(); return s
end

-------------------------------------------------
-- Das Modul laden
--
-- Mehrfach, jedesmal frisch: die Fragen "was macht dieses Modul auf
-- einem Client ohne Farbkurve?" und "... ohne CreateColor?" sind nur
-- zu stellen, wenn die Attrappe vorher umgebaut wird. Und das
-- Kurvenobjekt wird gemerkt -- ein zweiter Lauf in derselben Umgebung
-- bekäme die Antwort des ersten.
-------------------------------------------------
local DATEIEN = Stube.Ladeliste(WURZEL, TOC, "Module/Dispelbilder.lua",
    "Module/Auren.lua")

local function Welt(zusatz)
    local w = {
        print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        name = "Nolaf", klasse = "PRIEST", kraftTyp = 0, kraftToken = "MANA",
        zeiger = {0, 0}, keineVorlagen = KARG,
    }
    for k, v in pairs(zusatz or {}) do w[k] = v end
    return w
end

local function Laden(zusatz)
    local welt = Welt(zusatz)
    local ok, S, u = pcall(Stube.Laden, WURZEL, DATEIEN, welt)
    if not ok then
        melde("Laden wirft: " .. tostring(S))
        return nil, nil, welt
    end
    return S, u, welt
end

local S, u = Laden()
-- OHNE BEHAELTER IST DER LAUF ROT (0.168.10, Revision 7.3).
if not (type(S.module.auren) == "table" and S.module.auren.Kann
    and S.module.auren.Kann())
then
    print("FEHLER: 0 keine Aurenbehälter -- der Lauf prüfte nichts")
    os.exit(1)
end
if not S then
    print("---- dispel_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

local D = S.module and S.module.dispelbilder
wahr("0 S.module.dispelbilder fehlt", D ~= nil)
if not D then
    print("---- dispel_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

pruefe("0 Karte ist keine Funktion", type(D.Karte), "function")
pruefe("0 Farben ist keine Funktion", type(D.Farben), "function")
pruefe("0 Kurve ist keine Funktion", type(D.Kurve), "function")

local ARTEN = D.ARTEN
wahr("0 ARTEN fehlt", type(ARTEN) == "table" and #ARTEN == 6)
local GROESSEN = D.GROESSEN
wahr("0 GROESSEN fehlt", type(GROESSEN) == "table" and #GROESSEN == 2)

-------------------------------------------------
-- 1. Die sechs Arten sind DIESELBEN wie in den Vorgaben
--
-- Eine siebte Entfernungsart in Kern/Speicher.lua wäre ein Haken im
-- Einstellungsfenster, für den es keine Grafik gibt -- und die fehlende
-- Grafik ist im Spiel still (leere Fläche, kein Fehler). Die beiden
-- Listen müssen darum deckungsgleich sein, in beide Richtungen.
-------------------------------------------------
--
-- DIE QUELLE IST SEIT 0.20.0 Kern/Vorlage.V.ENTFERNARTEN und nicht mehr
-- SanaDB[...]["auren"]["entfernArten"]: der Bereich "auren" ist weg,
-- die Arten sind Felder der Vorlage (entfernMagic ... entfernEnrage).
-- Die Behauptung ist dieselbe und gilt weiter in BEIDE Richtungen --
-- nur die Liste, gegen die sie prüft, ist umgezogen. Und sie prüft
-- jetzt mehr als vorher: dass jedes genannte Feld auch wirklich in
-- V.NeuerEintrag eine Vorgabe hat, denn ein Feld ohne Vorgabe ist
-- Regel 9 (nil ist nicht false).
do
    local V = S.kern.vorlage
    local liste = V and V.ENTFERNARTEN
    wahr("1 V.ENTFERNARTEN fehlt", type(liste) == "table")
    if type(liste) == "table" then
        local vorgabeEintrag = V.NeuerEintrag and V.NeuerEintrag() or nil
        local inListe = {}
        for _, art in ipairs(ARTEN) do inListe[art] = true end
        local inVorgabe = {}
        for _, e in ipairs(liste) do
            inVorgabe[e.art] = true
            wahr("1 " .. tostring(e.art) .. " steht in V.ENTFERNARTEN,"
                .. " aber nicht in D.ARTEN -- es gaebe keine Grafik dafuer",
                inListe[e.art] == true)
            -- Regel 9: das Feld muss eine Vorgabe HABEN, und zwar einen
            -- Wahrheitswert. Fehlte sie, wäre "aus" von "steht nicht
            -- da" nicht zu unterscheiden.
            if type(vorgabeEintrag) == "table" then
                local w = vorgabeEintrag[e.feld]
                wahr("1 " .. tostring(e.feld) .. " hat keine Vorgabe in"
                    .. " V.NeuerEintrag", w == true or w == false)
            end
        end
        for _, art in ipairs(ARTEN) do
            wahr("1 " .. art .. " hat eine Grafik, steht aber nicht in"
                .. " V.ENTFERNARTEN", inVorgabe[art] == true)
        end
    end
end

-------------------------------------------------
-- 2. Jede Art steht GENAU EINMAL in der Karte
-------------------------------------------------
local karte = D.Karte(22)
wahr("2 Karte gibt keine Tabelle", type(karte) == "table")
do
    local gezaehlt = {}
    local n = 0
    for art, eintrag in pairs(karte) do
        n = n + 1
        gezaehlt[art] = (gezaehlt[art] or 0) + 1
        wahr("2 " .. tostring(art) .. " ist kein Eintrag",
            type(eintrag) == "table")
        wahr("2 " .. tostring(art) .. ": asset ist keine Zeichenkette",
            type(eintrag) == "table" and type(eintrag.asset) == "string")
        -- DIE KARTE TRAEGT NUR "asset" (0.72.1), und die Behauptung
        -- ist damit umgedreht: bis dahin VERLANGTE dieser Abschnitt
        -- useAtlasSize = false und texCoords -- beide wirkungslos
        -- (kein Atlas; 0/1/0/1 ist der volle Bereich), aber nicht
        -- folgenlos.
        --
        -- Gemeldet war "weder Symbol noch overlay, nichts erscheint
        -- im echten Kampf". Die Form der Karte entscheidet, ob
        -- Blizzard zeichnet, und eine Karte, die von der belegten
        -- Form abweicht, wird ANGENOMMEN UND ZEICHNET NICHTS -- der
        -- eigene Vorgänger hat genau diesen Satz herausgemessen
        -- (dort: Form belegt an
        -- BetterBlizzFrames). Kein Werfen, keine Meldung, nichts.
        --
        -- Die alte Begruendung stand aus der Doku ("Nilable = false,
        -- Default = false") und war nicht falsch -- sie war nur kein
        -- Grund, das Feld MITZUSCHICKEN. Genau das ist der
        -- Unterschied, den diese Zeilen jetzt festhalten.
        for feld, _ in pairs(type(eintrag) == "table" and eintrag or {}) do
            wahr("2 " .. tostring(art) .. ": FREMDES FELD " .. tostring(feld)
                .. " in der Karte -- sie zeichnet dann nicht",
                feld == "asset")
        end
    end
    pruefe("2 Zahl der Einträge", n, #ARTEN)
    for _, art in ipairs(ARTEN) do
        pruefe("2 " .. art .. " kommt nicht genau einmal vor",
            gezaehlt[art], 1)
    end
end

-- Jeder Aufruf eine FRISCHE Tabelle. Blizzard darf sie behalten; zwei
-- Behälter, die sich eine teilen, sind derselbe Fehler wie sechs
-- Rahmen auf einer Einstellungstabelle.
do
    local a, b = D.Karte(22), D.Karte(22)
    wahr("2 Karte gibt zweimal dieselbe Tabelle", a ~= b)
    wahr("2 Karte gibt zweimal denselben Eintrag", a.Magic ~= b.Magic)
    -- Die texCoords sind seit 0.72.1 nicht mehr in D.Karte -- die
    -- Frage "jeder Aufruf eine frische Tabelle" stellt sich dort
    -- weiterhin fuer die EINTRAEGE, und die steht eine Zeile darueber.
    -- Fuer die Flutkarte, die mit eingestellter Hoehe texCoords
    -- traegt, gilt sie genauso:
    local fa, fb = D.FlutKarte(nil, 50), D.FlutKarte(nil, 50)
    if type(fa) == "table" and type(fb) == "table"
        and type(fa.Magic) == "table" and type(fb.Magic) == "table" then
        wahr("2 die Flutkarte gibt zweimal dieselben texCoords",
            fa.Magic.texCoords ~= fb.Magic.texCoords)
    end
end

-------------------------------------------------
-- 3. größe wählt die Datei, und nichts wirft
-------------------------------------------------
do
    -- DER KARTENPFAD TRAEGT SEIT 0.72.4 KEINE ENDUNG MEHR (siehe
    -- Module/Dispelbilder.KartenPfad) -- die Auflösung steht jetzt am
    -- Ende des Namens. Die Frage bleibt dieselbe: welche der beiden
    -- Dateien wird gewaehlt?
    local function Endung(groesse)
        local k = D.Karte(groesse)
        local pfad = k and k.Magic and k.Magic.asset or ""
        return pfad:match("(%d+)$")
    end

    -- UND DIE ENDUNG IST WIRKLICH WEG. Ohne diese Zeile waere der
    -- Abschnitt auch gruen, wenn sie wieder dastuende -- und genau
    -- sie war der Fehler.
    do
        local k = D.Karte(22)
        local pfad = k and k.Magic and k.Magic.asset or ""
        wahr("3 DER KARTENPFAD TRAEGT WIEDER .tga"
            .. " -- dann wird die Karte angenommen und zeichnet nichts"
            .. " (" .. tostring(pfad) .. ")",
            pfad ~= "" and pfad:match("%.tga$") == nil)
    end
    pruefe("3 22 Einheiten -> 32er", Endung(22), "32")
    pruefe("3 32 Einheiten -> 32er (Grenze gehört nach unten)",
        Endung(32), "32")
    pruefe("3 33 Einheiten -> 64er", Endung(33), "64")
    pruefe("3 64 Einheiten -> 64er", Endung(64), "64")
    pruefe("3 ohne Angabe -> 32er", Endung(nil), "32")
    pruefe("3 Unsinn statt Zahl -> 32er", Endung("gross"), "32")
    pruefe("3 Tabelle statt Zahl -> 32er", Endung({}), "32")
    pruefe("3 negativ -> 32er", Endung(-5), "32")
end

-- Ohne S.ORDNER gibt es keinen Pfad. Dann eine LEERE Karte, kein
-- Wurf -- die Schnittstelle sagt ausdrücklich "nil oder leer, nie
-- werfen".
do
    local merk = S.ORDNER
    S.ORDNER = nil
    local ok, leer = pcall(D.Karte, 22)
    S.ORDNER = merk
    wahr("3 Karte wirft ohne S.ORDNER", ok)
    if ok then
        local n = 0
        for _ in pairs(leer or {}) do n = n + 1 end
        pruefe("3 Karte ohne S.ORDNER ist nicht leer", n, 0)
    end
end

-------------------------------------------------
-- 4. Die Dateien LIEGEN DA und sind gültige TGA
--
-- Muster: Pruefung/gerippe_dry.lua, Abschnitt 5c. Gemessen wird gegen
-- das Format, das Media/Dispel/Grafiken_erzeugen.py schreibt:
-- unkomprimiert (Typ 2), 32 Bit, Ursprung unten links (Deskriptor 8),
-- Kantenlaenge 32 bzw. 64.
--
-- Der Pfad kommt aus der KARTE und nicht aus einer zweiten Liste: nur
-- so fällt auf, wenn das Modul auf etwas zeigt, das es nicht gibt.
-------------------------------------------------
-- "Interface\AddOns\Sana\Media\Dispel\Magic32.tga" -> "Media/Dispel/Magic32.tga"
--
-- DER GANZE PFAD WIRD GEPRUEFT, nicht nur der Dateiname. Eine frühere
-- Fassung nahm hier bloß das letzte Stück und setzte den Rest selbst
-- zusammen -- dann hätte ein falscher ORDNER im Modul
-- ("Media\Dispelx\") im Trockenlauf gar nicht gestört, und im Spiel
-- wäre jede Fläche leer geblieben. Eine Gegenprobe hat es gefunden.
local function AusPfad(pfad)
    local soll = "Interface\\AddOns\\" .. tostring(S.ORDNER)
        .. "\\Media\\Dispel\\"
    if pfad:sub(1, #soll) ~= soll then
        return nil, "fängt nicht mit " .. soll .. " an: " .. pfad
    end
    local datei = pfad:sub(#soll + 1)
    if datei == "" or datei:find("\\", 1, true) then
        return nil, "hat einen Ordner zu viel: " .. pfad
    end
    return MEDIEN .. datei
end

-- Ein gelesenes Bild: Breite, Höhe und die Kanaele je Texel, Zeile 0
-- oben (so, wie Grafiken_erzeugen.py denkt).
local function TgaLesen(name, roh, g)
    local function b(i) return roh:byte(i) end
    pruefe("4 " .. name .. " ID-Laenge", b(1), 0)
    pruefe("4 " .. name .. " Farbkartentyp", b(2), 0)
    pruefe("4 " .. name .. " Bildtyp", b(3), 2)
    pruefe("4 " .. name .. " Breite", b(13) + b(14) * 256, g)
    pruefe("4 " .. name .. " Höhe", b(15) + b(16) * 256, g)
    pruefe("4 " .. name .. " Bittiefe", b(17), 32)
    pruefe("4 " .. name .. " Deskriptor (8 = Alpha, unten links)", b(18), 8)

    local bild = {}
    for y = 0, g - 1 do
        bild[y] = {}
        -- Zeile 0 der Datei ist die UNTERSTE; wir zählen von oben.
        local zeile = g - 1 - y
        for x = 0, g - 1 do
            local i = 18 + (zeile * g + x) * 4
            bild[y][x] = {blau = roh:byte(i + 1), gruen = roh:byte(i + 2),
                          rot = roh:byte(i + 3), alpha = roh:byte(i + 4)}
        end
    end
    return bild
end

local bilder = {}       -- [art][größe] = {bild, umriss}

for _, art in ipairs(ARTEN) do
    bilder[art] = {}
    for _, g in ipairs(GROESSEN) do
        local pfad = D.Datei(art, g > 32 and 64 or 22)
        local name = art .. g .. ".tga"
        local rel, warum
        if pfad then rel, warum = AusPfad(pfad) end
        if not pfad then
            melde("4 " .. name .. ": D.Datei gibt keinen Pfad")
        elseif not rel then
            melde("4 " .. name .. ": " .. tostring(warum))
        end
        pruefe("4 " .. name .. ": Datei() nennt den falschen Namen",
            rel, MEDIEN .. name)
        local roh = rel and LiesRoh(rel)
        if not roh then
            melde("4 Grafik fehlt: " .. tostring(rel))
        else
            local soll = 18 + g * g * 4
            if #roh ~= soll then
                melde("4 " .. name .. " ist " .. #roh .. " Byte, erwartet "
                    .. soll)
            else
                bilder[art][g] = TgaLesen(name, roh, g)
            end
        end
    end
end

-------------------------------------------------
-- 5. Was IM Bild steht
--
-- Ein gültiger Kopf sagt nur, dass die Datei ein TGA ist. Die Fragen,
-- auf die es ankommt, stellt erst der Inhalt:
--
--   a) GRAUSTUFIG. Farbe hat genau eine Quelle, und das ist
--      customDispelColorMap. Eine zweite Farbe in der Datei würde sich
--      mit der ersten multiplizieren und eine dritte ergeben.
--   b) LUFT AM RAND. Der Client filtert bilinear; eine Form, die den
--      Dateirand beruehrt, schmiert beim Verkleinern darüber hinaus.
--   c) DER GRADIENT. Das ist die Zusage dieser Runde. Oben hell, unten
--      dunkel -- und zwar messbar, nicht nur behauptet.
--   d) DER DUNKLE SAUM. Er hält die Form lesbar auf einem hellen
--      Zaubersymbol und bleibt dunkel, egal welche Farbe die Karte gibt.
-------------------------------------------------
local DECKEND = 250     -- ab hier zählt ein Texel als voll deckend

for _, art in ipairs(ARTEN) do
    for _, g in ipairs(GROESSEN) do
        local bild = bilder[art][g]
        if bild then
            local name = art .. g .. ".tga"
            local grau, randig = true, false
            local x0, x1, y0, y1 = g, -1, g, -1
            local hellste, dunkelste = -1, 256
            -- Für die Steigung des Verlaufs: Summen einer
            -- Ausgleichsgeraden über ALLE Koerpertexel.
            local n, sy, sl, syy, syl = 0, 0, 0, 0, 0
            for y = 0, g - 1 do
                for x = 0, g - 1 do
                    local t = bild[y][x]
                    if t.rot ~= t.gruen or t.gruen ~= t.blau then
                        grau = false
                    end
                    if t.alpha > 0 then
                        if x < x0 then x0 = x end
                        if x > x1 then x1 = x end
                        if y < y0 then y0 = y end
                        if y > y1 then y1 = y end
                        if x == 0 or y == 0 or x == g - 1 or y == g - 1 then
                            randig = true
                        end
                    end
                    if t.alpha >= DECKEND then
                        if t.rot > hellste then hellste = t.rot end
                        if t.rot < dunkelste then dunkelste = t.rot end
                        -- Für den Verlauf zählt nur der Koerper,
                        -- nicht der Saum: der Saum ist überall gleich
                        -- dunkel und würde den Verlauf verwaessern.
                        if t.rot > 64 then
                            n = n + 1
                            sy = sy + y
                            sl = sl + t.rot
                            syy = syy + y * y
                            syl = syl + y * t.rot
                        end
                    end
                end
            end

            wahr("5a " .. name .. " ist nicht graustufig (R = G = B)", grau)
            wahr("5b " .. name .. " beruehrt den Dateirand -- die Luft"
                .. " ringsum fehlt", not randig)
            wahr("5 " .. name .. " ist leer", x1 >= x0 and y1 >= y0)
            wahr("5d " .. name .. " hat keinen dunklen Saum (dunkelster "
                .. dunkelste .. ")", dunkelste >= 0 and dunkelste <= 51)
            wahr("5d " .. name .. " hat keinen hellen Koerper (hellster "
                .. hellste .. ")", hellste >= 191)

            -- DER GRADIENT, als Steigung einer Ausgleichsgeraden durch
            -- alle Koerpertexel.
            --
            -- NICHT "obere Hälfte heller als untere": bei einem Stern
            -- oder einem Tropfen liegt in der oberen Hälfte fast nur
            -- Saum, und die Messung hätte nichts zu messen. Die
            -- Ausgleichsgerade nimmt jeden Texel mit, wo immer er liegt.
            --
            -- Erwartet wird, was Grafiken_erzeugen.py zusagt: von
            -- LUM_OBEN = 1.00 nach LUM_UNTEN = 0.52 über die Höhe
            -- zwischen den Raendern, also 0.48 * 255 = 122 Stufen auf
            -- g - 2 * rand Texel. Mit g multipliziert ist die Steigung
            -- von der Auflösung unabhängig: rund -125 bei einer Form,
            -- die das erlaubte Rechteck gut ausfuellt.
            --
            -- DER RIEGEL LIEGT BEI -30, SEIT 0.65.0 -- vorher bei -60,
            -- und das war auf den alten, durchweg kompakten Formensatz
            -- kalibriert. Mit Stern und Linse ist er nicht mehr zu
            -- halten, und zwar aus einem Grund, der GEMESSEN ist und
            -- nicht geschaetzt:
            --
            --   Magic32 -121  Magic64 -127   Disease32 -114  Disease64 -125
            --   Enrage32 -123 Enrage64 -122  Poison32   -76  Poison64  -110
            --   Curse32 -114  Curse64   -50  Bleed32    -39  Bleed64   -128
            --
            -- Dieselbe Form springt zwischen den Groessen um das
            -- Dreifache. Das ist kein Verlauf, das ist RAUSCHEN: eine
            -- schlanke Form hat wenig saumfreien Koerper (Curse64: 214
            -- Texel) und der liegt in einem schmalen y-Band -- eine
            -- Ausgleichsgerade darueber ist bedeutungslos. Ein
            -- Haelftenvergleich zeigt es noch deutlicher: beim Stern
            -- bei 64 sind obere und untere Haelfte 176,1 gegen 175,9.
            --
            -- DAS IST HINNEHMBAR UND KEINE FEHLFUNKTION. Der Erzeuger
            -- legt den Verlauf auf das ERLAUBTE RECHTECK, nicht auf
            -- die Form (Grafiken_erzeugen.zeichnen); eine Form mit
            -- wenig saumfreiem Koerper zeigt ihn eben kaum. Im Bild
            -- faellt es nicht auf, weil gerade diese Formen klein und
            -- stark gesaeumt sind.
            --
            -- UND DIE SCHAERFE GEHT NICHT VERLOREN: der Verlauf selbst
            -- ist in Abschnitt 6 an Flut.tga geprueft, wo er REIN
            -- vorliegt -- oben durchsichtig, unten kraeftig, Mitte
            -- gegen das Gamma, waagerecht konstant. Was hier bleibt,
            -- ist die schwaechere Frage "ist ueberhaupt ein Verlauf
            -- auf der Form", und die beantwortet -30 noch.
            if n >= 8 and n * syy - sy * sy > 0 then
                local steigung = (n * syl - sy * sl) / (n * syy - sy * sy)
                wahr("5c " .. name .. " hat keinen Verlauf: Steigung "
                    .. string.format("%.1f", steigung * g)
                    .. " je Bildhoehe", steigung * g <= -30)
            else
                melde("5c " .. name .. " hat nichts zu messen ("
                    .. n .. " Koerpertexel)")
            end

            bilder[art][g .. "umriss"] = {x0 = x0, x1 = x1, y0 = y0, y1 = y1}
        end
    end
end

-------------------------------------------------
-- 6. texCoords PASSEN zur erzeugten Grafik
--
-- Die Karte sagt left/right/top/bottom. Das ist der Ausschnitt, den der
-- Client zeigt. Zeigt er nur einen Teil, ist die Hälfte der Form weg --
-- und zwar still, denn ein falscher Ausschnitt wirft nicht.
--
-- Gemessen wird gegen die Farbe im Bild: jeder Texel, der etwas zeigt,
-- muss INNERHALB des Ausschnitts liegen, und der Ausschnitt darf nicht
-- wesentlich größer sein als nötig. Eine Behauptung "texCoords sind
-- 0/1/0/1" wäre keine Prüfung, sondern eine Abschrift.
-------------------------------------------------
for _, art in ipairs(ARTEN) do
    for _, g in ipairs(GROESSEN) do
        local umriss = bilder[art][g .. "umriss"]
        local eintrag = D.Karte(g > 32 and 64 or 22)[art]
        local tc = eintrag and eintrag.texCoords
        if umriss and type(tc) == "table" then
            local name = art .. g .. ".tga"
            -- Der Ausschnitt in Texeln.
            local links = tc.left * g
            local rechts = tc.right * g
            local oben = tc.top * g
            local unten = tc.bottom * g
            wahr("6 " .. name .. ": Form links außerhalb des Ausschnitts",
                umriss.x0 >= links)
            wahr("6 " .. name .. ": Form rechts außerhalb des Ausschnitts",
                umriss.x1 + 1 <= rechts)
            wahr("6 " .. name .. ": Form oben außerhalb des Ausschnitts",
                umriss.y0 >= oben)
            wahr("6 " .. name .. ": Form unten außerhalb des Ausschnitts",
                umriss.y1 + 1 <= unten)
            -- Und nicht viel größer als nötig: die Form füllt den
            -- Ausschnitt in wenigstens einer Richtung fast ganz aus.
            -- Ein Ausschnitt, der die Form zwar enthält, aber doppelt
            -- so groß ist, zeigt sie halb so groß -- auch das wäre
            -- still.
            local breiteForm = umriss.x1 - umriss.x0 + 1
            local hoeheForm = umriss.y1 - umriss.y0 + 1
            local breiteAus = rechts - links
            local hoeheAus = unten - oben
            -- In WENIGSTENS einer Richtung fast ganz: ein Tropfen ist
            -- schmaler als hoch, ein Sechseck breiter als tief. Beide
            -- Richtungen zu fordern hiesse, nur quadratische Formen
            -- zuzulassen.
            local fuellung = 0
            if breiteAus > 0 then fuellung = breiteForm / breiteAus end
            if hoeheAus > 0 then
                fuellung = math.max(fuellung, hoeheForm / hoeheAus)
            end
            wahr("6 " .. name .. ": Ausschnitt viel größer als die Form ("
                .. breiteForm .. "x" .. hoeheForm .. " von "
                .. breiteAus .. "x" .. hoeheAus .. ")", fuellung >= 0.8)
        end
    end
end

-- Dieselbe Form in beiden Auflösungen: der Umriss der 64er ist der
-- doppelte der 32er. Wäre es nicht so, sähe dieselbe Aura je nach
-- Plattzgroesse anders aus -- und niemand käme auf die Datei.
for _, art in ipairs(ARTEN) do
    local klein = bilder[art]["32umriss"]
    local gross = bilder[art]["64umriss"]
    if klein and gross then
        nahe("7 " .. art .. ": Umriss links", gross.x0, klein.x0 * 2, 2)
        nahe("7 " .. art .. ": Umriss rechts", gross.x1, klein.x1 * 2 + 1, 2)
        nahe("7 " .. art .. ": Umriss oben", gross.y0, klein.y0 * 2, 2)
        nahe("7 " .. art .. ": Umriss unten", gross.y1, klein.y1 * 2 + 1, 2)
    end
end

-------------------------------------------------
-- 8. Im Ordner liegt genau das, was dazugehoert
--
-- Eine Datei zu viel heißt: ein Name hat sich geändert und die alte
-- liegt noch da. Eine zu wenig heißt: sie ist beim Verteilen verloren
-- gegangen. Beides ist im Spiel still.
-------------------------------------------------
do
    local soll = {["Grafiken_erzeugen.py"] = true}
    for _, art in ipairs(ARTEN) do
        for _, g in ipairs(GROESSEN) do
            soll[art .. g .. ".tga"] = true
        end
    end
    -- Ohne Verzeichnisfunktion in Lua 5.1: jeden erwarteten Namen
    -- nachschlagen, und zusätzlich die Namen, die ein Umbenennen
    -- hinterlassen hätte (die andere Auflösung, kein Suffix).
    for name in pairs(soll) do
        wahr("8 fehlt im Ordner: " .. name, LiesRoh(MEDIEN .. name) ~= nil)
    end
    for _, art in ipairs(ARTEN) do
        wahr("8 " .. art .. ".tga liegt ohne Aufloesung da -- ein Rest"
            .. " aus einer frueheren Fassung",
            LiesRoh(MEDIEN .. art .. ".tga") == nil)
        wahr("8 " .. art .. "128.tga liegt da, gehört aber nicht zu"
            .. " D.GROESSEN", LiesRoh(MEDIEN .. art .. "128.tga") == nil)
    end
end

-------------------------------------------------
-- 9. Das Werkzeug ist wiederholbar
--
-- Zweimal gefahren muss Grafiken_erzeugen.py Byte für Byte dieselben
-- Dateien schreiben -- sonst ist jede Änderung im Repo ein Rauschen
-- und niemand sieht mehr, was sich wirklich geändert hat.
--
-- Python läuft hier nicht. Was sich hier prüfen lässt, ist die
-- QUELLE: dass sie keine der Zutaten benutzt, die einen Lauf vom
-- nächsten unterscheiden -- Zufall, Uhrzeit, Umgebung, Adressen --
-- und dass sie ihre Dateinamen aus einer geordneten Liste baut und
-- nicht aus einem dict, dessen Reihenfolge nichts verspricht.
--
-- Die Muster stehen in Teilen da. Ein Muster, das sich selbst enthält,
-- schlägt über dieser Datei an, und dann prüft es nichts mehr.
-------------------------------------------------
do
    local quelle = LiesRoh(MEDIEN .. "Grafiken_erzeugen.py")
    wahr("9 Grafiken_erzeugen.py fehlt", quelle ~= nil)
    if quelle then
        local verboten = {
            {"ran" .. "dom", "Zufall"},
            {"ti" .. "me%.", "Uhrzeit"},
            {"date" .. "time", "Datum"},
            {"ur" .. "andom", "Zufall aus dem System"},
            {"uu" .. "id", "Kennung aus der Umgebung"},
            {"os%.env" .. "iron", "Umgebungsvariable"},
            -- %f[%a] ist die Grenze von Nicht-Buchstabe zu Buchstabe.
            -- Ohne sie schlägt dieses Muster auf "meshgr" .. "id(" an
            -- -- und hätte dem Werkzeug Unzuverlaessigkeit
            -- vorgeworfen, wo nur numpy stand.
            {"%f[%a]i" .. "d%(", "Adresse eines Objekts"},
            {"%f[%a]ha" .. "sh%(", "Streuwert"},
        }
        for _, v in ipairs(verboten) do
            local treffer = quelle:match(v[1])
            wahr("9 Grafiken_erzeugen.py benutzt " .. v[2]
                .. " -- dann ist es nicht wiederholbar", treffer == nil)
        end
        -- Die Arten stehen als geordnete LISTE da, nicht als Menge.
        local liste = quelle:match("AR" .. "TEN = %(([^)]*)%)")
        wahr("9 ARTEN steht in Grafiken_erzeugen.py nicht als Liste da",
            liste ~= nil)
        if liste then
            local i = 0
            for wort in liste:gmatch('"([%a]+)"') do
                i = i + 1
                pruefe("9 ARTEN Platz " .. i .. " weicht vom Modul ab",
                    wort, ARTEN[i])
            end
            pruefe("9 ARTEN im Werkzeug hat eine andere Laenge als im Modul",
                i, #ARTEN)
        end
        -- Und die Größen genauso.
        local gl = quelle:match("GROES" .. "SEN = %(([^)]*)%)")
        wahr("9 GROESSEN steht nicht als Liste da", gl ~= nil)
        if gl then
            local i = 0
            for zahl in gl:gmatch("(%d+)") do
                i = i + 1
                pruefe("9 GROESSEN Platz " .. i .. " weicht vom Modul ab",
                    tonumber(zahl), GROESSEN[i])
            end
            pruefe("9 GROESSEN hat eine andere Laenge als im Modul",
                i, #GROESSEN)
        end
        -- Der Dateiname entsteht aus Art und Größe -- dieselbe Regel
        -- wie D.Datei im Modul. Zwei Regeln wären zwei Wahrheiten.
        wahr("9 Grafiken_erzeugen.py baut seine Dateinamen anders als"
            .. " D.Datei", quelle:find('%%s%%d%.t' .. 'ga', 1, false) ~= nil)
    end
end

-------------------------------------------------
-- 10. Die Farben: woher sie kommen
--
-- Der Weg ist AuraUtil.GetAuraBorderColor (AuraUtil.lua:609-612). Die
-- Attrappe stellt ihn samt Rückfall auf "None" nach.
-------------------------------------------------
do
    local farben = D.Farben()
    wahr("10 Farben gibt keine Tabelle", type(farben) == "table")
    if type(farben) == "table" then
        local n = 0
        for art, c in pairs(farben) do
            n = n + 1
            wahr("10 " .. tostring(art) .. " ist kein ColorMixin",
                type(c) == "table" and type(c.GetRGBA) == "function")
        end
        pruefe("10 Zahl der Farben", n, #ARTEN)
        for _, art in ipairs(ARTEN) do
            wahr("10 " .. art .. " fehlt in der Farbkarte",
                farben[art] ~= nil)
        end

        -- Die Arten, die Blizzard kennt UND die Sana nicht selbst
        -- bestimmt, kommen VON BLIZZARD -- nicht aus Sanas Rückfall.
        -- Gemessen am Client-Globalen selbst, nicht an einer Zahl hier.
        --
        -- DISEASE STEHT SEIT 0.65.3 NICHT MEHR DARIN. Gemeldet war
        -- "Krankheit ist auf der Klassenfarbe des Druiden kaum
        -- zusehen", und Blizzards Braun teilt mit der Druidenfarbe
        -- den Farbton. Sana nimmt dort jetzt seine eigene, hellere
        -- Farbe -- über OHNE_BLIZZARD, dieselbe Liste, in der Enrage
        -- schon stand. Dass sie WIRKLICH nicht von Blizzard kommt,
        -- misst 10b gleich darunter; ohne das wäre das Weglassen
        -- hier nur eine Prüfung weniger.
        local blizzard = {
            Magic = u.DEBUFF_TYPE_MAGIC_COLOR,
            Curse = u.DEBUFF_TYPE_CURSE_COLOR,
            Poison = u.DEBUFF_TYPE_POISON_COLOR,
            Bleed = u.DEBUFF_TYPE_BLEED_COLOR,
        }
        -- 10b UND DIE ZWEI EIGENEN KOMMEN NICHT VON BLIZZARD.
        --
        -- Enrage steht gar nicht in DEBUFF_DISPLAY_INFO und bekäme
        -- sonst die Farbe von "gar keine Art"; Disease hat der Nutzer
        -- vorgegeben. Beide müssen sich von Blizzards Wert
        -- UNTERSCHEIDEN -- sonst sagt "Sana nimmt seine eigene" nichts.
        for _, art in ipairs({"Disease", "Enrage"}) do
            local c = farben[art]
            local bz = u["DEBUFF_TYPE_" .. string.upper(art) .. "_COLOR"]
                or u.DEBUFF_TYPE_NONE_COLOR
            wahr("10b keine Farbe für " .. art, c ~= nil)
            if c and bz then
                local r, g, b = c:GetRGB()
                local br, bg, bb = bz:GetRGB()
                wahr("10b " .. art .. " nimmt doch Blizzards Farbe",
                    math.abs(r - br) + math.abs(g - bg)
                    + math.abs(b - bb) > 0.01)
            end
        end

        for art, soll in pairs(blizzard) do
            local c = farben[art]
            if c and soll then
                local r, g, b = c:GetRGB()
                local sr, sg, sb = soll:GetRGB()
                pruefe("10 " .. art .. ": rot kommt nicht von Blizzard",
                    r, sr)
                pruefe("10 " .. art .. ": grün kommt nicht von Blizzard",
                    g, sg)
                pruefe("10 " .. art .. ": blau kommt nicht von Blizzard",
                    b, sb)
            end
        end

        -- UND DIE FALLE: Enrage steht nicht in DEBUFF_DISPLAY_INFO.
        -- GetAuraBorderColor fällt dafür klaglos auf "None" zurück.
        -- Haette Sana das übernommen, träge Raserei die Farbe von
        -- "gar keine Art" -- falsch und unauffaellig.
        local e = farben["Enrage"]
        if e then
            local r, g, b = e:GetRGB()
            local nr, ng, nb = u.DEBUFF_TYPE_NONE_COLOR:GetRGB()
            wahr("10 Enrage hat die Farbe von \"keine Art\" -- der"
                .. " Rückfall von GetAuraBorderColor ist durchgeschlagen",
                not (r == nr and g == ng and b == nb))
            -- Sanas eigenes Orange.
            nahe("10 Enrage rot", r, 1.00, 0.001)
            nahe("10 Enrage grün", g, 0.50, 0.001)
            nahe("10 Enrage blau", b, 0.10, 0.001)
        end
    end
end

-- Ein Client OHNE GetAuraBorderColor: dann Sanas eigene Werte, für
-- alle sechs, und kein Wurf.
do
    local S2, u2 = Laden({ohneAuraFarbe = true})
    local D2 = S2 and S2.module and S2.module.dispelbilder
    wahr("11 Modul fehlt ohne GetAuraBorderColor", D2 ~= nil)
    if D2 then
        wahr("11 AuraUtil.GetAuraBorderColor ist doch da -- der Schalter"
            .. " greift nicht", u2.AuraUtil.GetAuraBorderColor == nil)
        local ok, farben = pcall(D2.Farben)
        wahr("11 Farben wirft ohne GetAuraBorderColor", ok)
        if ok and type(farben) == "table" then
            local n = 0
            for _ in pairs(farben) do n = n + 1 end
            pruefe("11 Zahl der Farben ohne Blizzard", n, #ARTEN)
            local c = farben["Magic"]
            if c then
                local r, g, b = c:GetRGB()
                nahe("11 Magic rot aus dem Rückfall", r, 0.20, 0.001)
                nahe("11 Magic grün aus dem Rückfall", g, 0.60, 0.001)
                nahe("11 Magic blau aus dem Rückfall", b, 1.00, 0.001)
            end
        end
    end
end

-- Ein Client OHNE CreateColor: die von Blizzard bleiben (sie kommen
-- vom Client, nicht aus CreateColor), Sanas EIGENE fallen weg, und es
-- wirft nicht. Ein Riegel ganz vorn hätte hier alles weggeworfen.
--
-- SEIT 0.65.3 SIND ES ZWEI EIGENE und nicht mehr eine: zu Enrage ist
-- Disease gekommen (OHNE_BLIZZARD). Die Zahl steht darum als
-- "#ARTEN - 2" und nicht als 4 -- sie soll mitwachsen, wenn eine
-- weitere Art eine eigene Farbe bekommt, und nicht beim nächsten Mal
-- wieder von Hand nachgezogen werden.
do
    local S2 = Laden({ohneFarbe = true})
    local D2 = S2 and S2.module and S2.module.dispelbilder
    if D2 then
        local ok, farben = pcall(D2.Farben)
        wahr("12 Farben wirft ohne CreateColor", ok)
        if ok then
            wahr("12 Farben ist ohne CreateColor leer",
                type(farben) == "table")
            if type(farben) == "table" then
                local n = 0
                for _ in pairs(farben) do n = n + 1 end
                pruefe("12 Zahl der Farben ohne CreateColor", n, #ARTEN - 2)
                wahr("12 Enrage ist ohne CreateColor doch da",
                    farben["Enrage"] == nil)
                wahr("12 Magic fehlt ohne CreateColor",
                    farben["Magic"] ~= nil)
            end
        end
    end
end

-- Und ein Client ohne BEIDES: nil, kein Wurf, keine leere Karte mit
-- unbrauchbaren Werten.
do
    local S2 = Laden({ohneFarbe = true, ohneAuraFarbe = true})
    local D2 = S2 and S2.module and S2.module.dispelbilder
    if D2 then
        local ok, farben = pcall(D2.Farben)
        wahr("13 Farben wirft ohne alles", ok)
        if ok then pruefe("13 Farben ohne alles", farben, nil) end
    end
end

-------------------------------------------------
-- 14. Die Farbkurve
--
-- Heute nil, und zwar mit Absicht: die Entfernart-KENNUNGEN, die
-- GetAuraDispelTypeColor als x nimmt, stehen in keinem der beiden
-- Quellbaeume. Eine gesetzte Kurve UEBERSCHREIBT die Farbkarte
-- vollständig (Blizzard_CustomAuraButton.lua:489-498) -- geratene
-- Stuetzstellen wären also nicht "etwas schlechter", sondern falsch.
--
-- Geprüft wird darum beides: dass heute nil kommt, und dass der Weg
-- zur Kurve steht, sobald die Kennungen da sind. Sonst wäre das nil
-- auch dann wahr, wenn gar kein Weg mehr existiert.
-------------------------------------------------
do
    local ok, k = pcall(D.Kurve)
    wahr("14 Kurve wirft", ok)
    if ok then pruefe("14 Kurve ohne Kennungen", k, nil) end
end

do
    local S2, u2 = Laden()
    local D2 = S2 and S2.module and S2.module.dispelbilder
    if D2 then
        wahr("14 C_CurveUtil.CreateColorCurve fehlt in der Attrappe",
            type(u2.C_CurveUtil.CreateColorCurve) == "function")
        for i, art in ipairs(ARTEN) do D2.ARTKENNUNG[art] = i end
        local ok, k = pcall(D2.Kurve)
        wahr("14 Kurve wirft mit Kennungen", ok)
        wahr("14 Kurve gibt nichts, obwohl die Kennungen da sind",
            ok and type(k) == "table")
        if ok and type(k) == "table" then
            pruefe("14 Punkte auf der Kurve", k:GetPointCount(), #ARTEN)
            -- Step und nicht Linear: zwischen zwei Entfernungsarten gibt
            -- es nichts zu mischen.
            pruefe("14 Kurventyp", k._typ, u2.Enum.LuaCurveType.Step)
            -- Die x-Werte sind die Kennungen, nicht die Platznummern.
            local p = k._punkte
            for i = 1, #ARTEN do
                pruefe("14 x auf Punkt " .. i, p[i] and p[i][1], i)
            end
            -- Zweimal gefragt, dasselbe Objekt: ein Kurvenobjekt ist ein
            -- Gegenstand, kein Wert.
            wahr("14 Kurve gibt beim zweiten Mal ein anderes Objekt",
                D2.Kurve() == k)
        end
    end
end

-- Ein Client OHNE Farbkurven: nil, kein Wurf -- auch dann, wenn die
-- Kennungen da sind. Ohne welt.keineFarbkurve wäre das nil von oben
-- auch wahr, wenn dieser Riegel gar nicht existierte.
do
    local S2, u2 = Laden({keineFarbkurve = true})
    local D2 = S2 and S2.module and S2.module.dispelbilder
    if D2 then
        wahr("15 CreateColorCurve ist doch da -- der Schalter greift nicht",
            u2.C_CurveUtil.CreateColorCurve == nil)
        for i, art in ipairs(ARTEN) do D2.ARTKENNUNG[art] = i end
        local ok, k = pcall(D2.Kurve)
        wahr("15 Kurve wirft auf einem Client ohne Farbkurven", ok)
        if ok then pruefe("15 Kurve ohne Farbkurven", k, nil) end
    end
end

-- Und der Fall, der NICHT derselbe ist: CreateColorCurve ist da, gibt
-- aber nichts her. Sana ruft sie durch W.Ruf, und das gibt auch nil,
-- wenn der Aufruf geworfen hat -- der nächste Griff wäre dann ein
-- k.SetType auf nil, also ein Wurf mitten im Aufbau eines Behälters.
--
-- Diese Probe steht hier, weil eine Gegenprobe sie vermisst hat: die
-- Mutation "Riegel hinter CreateColorCurve weg" blieb grün, weil der
-- Riegel in keinem Lauf betreten war.
do
    local S2, u2 = Laden({leereFarbkurve = true})
    local D2 = S2 and S2.module and S2.module.dispelbilder
    if D2 then
        wahr("15b CreateColorCurve gibt doch etwas -- der Schalter"
            .. " greift nicht", u2.C_CurveUtil.CreateColorCurve() == nil)
        for i, art in ipairs(ARTEN) do D2.ARTKENNUNG[art] = i end
        local ok, k = pcall(D2.Kurve)
        wahr("15b Kurve wirft, wenn CreateColorCurve nichts gibt", ok)
        if ok then pruefe("15b Kurve ohne Kurvenobjekt", k, nil) end
    end
end

-------------------------------------------------
-- 16. Der Stil, auf den das alles nur wirkt
--
-- customDispelAssetMap gilt laut Doku NUR bei CustomAsset. Ein Client
-- ohne diesen Wert kann die eigenen Grafiken nicht zeigen -- dann muss
-- der Aufrufer es wissen und bei Blizzards Rand bleiben.
-------------------------------------------------
do
    pruefe("16 Stil", D.Stil(),
        u.Enum.CustomAuraButtonDispelTypeTextureStyle.CustomAsset)
    pruefe("16 CustomAsset ist nicht 4", D.Stil(), 4)
    local merk = u.Enum.CustomAuraButtonDispelTypeTextureStyle
    u.Enum.CustomAuraButtonDispelTypeTextureStyle = nil
    local ok, s = pcall(D.Stil)
    u.Enum.CustomAuraButtonDispelTypeTextureStyle = merk
    wahr("16 Stil wirft ohne das Enum", ok)
    if ok then pruefe("16 Stil ohne das Enum", s, nil) end
end

-------------------------------------------------
-- 17. Der Bericht wirft nicht
-------------------------------------------------
do
    local ok, zeilen = pcall(D.Bericht)
    wahr("17 Bericht wirft", ok)
    wahr("17 Bericht gibt keine Zeilen",
        ok and type(zeilen) == "table" and #zeilen > 0)
    if LAUT and ok then
        for _, z in ipairs(zeilen) do print("   | " .. z) end
    end
end

-------------------------------------------------
-- 17b. DIE ZAHLEN DER ATTRAPPE GEGEN DIE DOKU
--
-- Beim Zusammenführen gefunden: Pruefung/stube.lua fuehrte
-- Enum.LuaCurveType als {Step = 0, Linear = 1, ...} -- VERTAUSCHT
-- gegenüber LuaCurveObjectConstantsDocumentation.lua:13-16, die
-- Linear = 0 und Step = 1 nennt.
--
-- WARUM DAS EINE EIGENE BEHAUPTUNG BRAUCHT: am Verhalten ist es nicht
-- zu erkennen. Jede Stelle in Sana setzt Enum.LuaCurveType.Linear oder
-- .Step und jede Behauptung vergleicht gegen dasselbe Enum -- beide
-- Seiten sind dann gleich falsch und der Lauf grün. Und ein Riegel
-- fängt es auch nicht: in Lua ist 0 WAHR, nur nil und false sind
-- falsch. Gemessen hat es eine Gegenprobe, die nicht anschlug.
--
-- Darum werden hier die ZAHLEN festgeschrieben. Eine Attrappe, die
-- mehr kann oder etwas anderes sagt als das Spiel, prüft nichts --
-- das ist die wiederkehrende Fehlerquelle dieses Projekts, und ein
-- vertauschtes Enum ist ihre stillste Form.
-------------------------------------------------
do
    local e = u.Enum and u.Enum.LuaCurveType
    wahr("17b Enum.LuaCurveType fehlt in der Attrappe", type(e) == "table")
    if type(e) == "table" then
        pruefe("17b Linear ist nicht 0 (Doku: LuaCurveObjectConstants"
            .. "Documentation.lua:13)", e.Linear, 0)
        pruefe("17b Step ist nicht 1 (Doku: :14)", e.Step, 1)
        pruefe("17b Cosine ist nicht 2", e.Cosine, 2)
        pruefe("17b Cubic ist nicht 3", e.Cubic, 3)
    end
end

-------------------------------------------------
-- 18. DIE ZEITKURVE DER AUREN UEBERLEBT EINE LEERE FARBKURVE
--
-- Gefunden beim Zusammenführen der beiden Baustaende, und keiner von
-- beiden hatte es: Module/Auren.Zeitkurve pruefte, ob
-- C_CurveUtil.CreateColorCurve DA ist, aber nicht, was sie hergibt.
-- Sie ist MayReturnNothing. Gab sie nichts, warf das erste SetType auf
-- einem nil -- und weil Zeitkurve() aus dem Aufbau eines Behälters
-- gerufen wird, nahm der Wurf den GANZEN Behälter mit: keine Auren,
-- nicht nur keine Farbe der Restzeit.
--
-- welt.leereFarbkurve stellt genau diesen Client her (die Funktion ist
-- da und gibt nichts). Module/Dispelbilder.lua hatte den Riegel von
-- Anfang an, Module/Auren.lua nicht -- das ist der Grund, aus dem ein
-- Fund an einer Naht zwischen zwei Baustaenden geprüft gehört und
-- nicht nur behoben.
-------------------------------------------------
do
    local S18, _, welt18 = Laden({leereFarbkurve = true, gruppe = 5})
    -- DIE GRUPPE AUFBAUEN (0.168.22). Bis dahin gab es hier keinen
    -- Knopf, und der zweite Teil dieses Abschnitts -- "der Behälter
    -- entsteht trotzdem", die Behauptung, auf die es ankommt -- lief
    -- in keiner der sechs Welten (zweite Revision, Prüfer 3, 5).
    if type(S18) == "table" then
        for _, e in ipairs({"ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD",
            "GROUP_ROSTER_UPDATE"}) do
            for _, f in ipairs(welt18.rahmen or {}) do
                if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
                    pcall(f._skripte.OnEvent, f, e, e == "ADDON_LOADED" and "Sana" or nil)
                end
            end
        end
        if S18.kern and S18.kern.kampf then S18.kern.kampf.Nachholen() end
    end
    wahr("18 der Baum lädt nicht mit leerer Farbkurve", S18 ~= nil)
    if type(S18) == "table" then
        local AU = S18.module and S18.module.auren
        wahr("18 Module/Auren fehlt", type(AU) == "table")
        if type(AU) == "table" and type(AU.Zeitkurve) == "function" then
            local ok2, k = pcall(AU.Zeitkurve)
            wahr("18 Zeitkurve wirft bei leerer Farbkurve", ok2)
            if ok2 then
                pruefe("18 Zeitkurve gibt doch eine Kurve her", k, false)
            end
        end
        -- UND DER BEHAELTER ENTSTEHT TROTZDEM. Das ist die Behauptung,
        -- auf die es ankommt -- "Zeitkurve wirft nicht" wäre auch
        -- wahr, wenn sie gar nicht gerufen würde.
        local G18 = S18.rahmen and S18.rahmen.gruppe
        local knopf18 = G18 and G18.knoepfe and G18.knoepfe[1]
        wahr("18 kein Gruppenknopf -- der Abschnitt prüfte nichts", knopf18 ~= nil)
        if type(AU) == "table" and knopf18 then
            -- ("laeuft" gab es nie -- der Abschnitt lief ja nicht.)
            local okA, wieA = pcall(AU.Anwenden, knopf18)
            wahr("18 Anwenden mit leerer Farbkurve wirft: " .. tostring(wieA), okA)
            local satz18 = AU.behaelter and AU.behaelter[knopf18]
            local n = 0
            for _ in pairs(satz18 or {}) do n = n + 1 end
            wahr("18 kein Behälter bei leerer Farbkurve (" .. n .. ")",
                n > 0)
        end
    end
end

-------------------------------------------------
-- 6. DIE FLUT (0.40.0)
--
-- Eine Datei für alle sechs Arten, eine Rampe von unten nach oben.
-- Geprüft wird dasselbe wie bei den sechs Formen -- die Datei liegt
-- da, ist ein gueltiges TGA, ist GRAUSTUFIG --, und dazu das, was sie
-- von den Formen unterscheidet: der Verlauf steckt im ALPHA, nicht in
-- der Leuchtkraft, und er läuft nach OBEN aus.
--
-- WARUM DAS GEMESSEN WIRD UND NICHT NUR BEHAUPTET: es gibt im Spiel
-- keine Existenzpruefung für Dateipfade, und eine Rampe, die
-- versehentlich umgekehrt liegt, färbt den Namen ein und lässt den
-- unteren Rand frei -- also genau das Gegenteil des bestellten Bildes.
-------------------------------------------------
do
    -- OHNE ENDUNG, wie die Karte sie seit 0.72.4 traegt (siehe
    -- Module/Dispelbilder.KartenPfad). D.FlutDatei gibt weiter den
    -- vollen Dateinamen -- fuer alle, die eine Textur SELBST setzen.
    local function OhneEndung(p2)
        if type(p2) ~= "string" then return p2 end
        return (p2:gsub("%.tga$", ""))
    end
    local pfad = D.FlutDatei()
    wahr("6 D.FlutDatei gibt keinen Pfad", type(pfad) == "string")
    if type(pfad) == "string" then
        local rel, grund = AusPfad(pfad)
        if not rel then
            melde("6 der Flutpfad " .. tostring(grund))
        else
            local roh = LiesRoh(rel)
            wahr("6 " .. rel .. " liegt nicht da", type(roh) == "string")
            if type(roh) == "string" then
                local g = 64
                local bild = TgaLesen("Flut.tga", roh, g)

                -- a) GRAUSTUFIG: eine zweite Farbe in der Datei würde
                -- sich mit der Artfarbe zu einer dritten mischen.
                local bunt = 0
                for y = 0, g - 1 do
                    for x = 0, g - 1 do
                        local t2 = bild[y][x]
                        if t2.rot ~= t2.gruen or t2.gruen ~= t2.blau then
                            bunt = bunt + 1
                        end
                    end
                end
                pruefe("6 die Flut ist nicht graustufig", bunt, 0)

                -- b) DIE LEUCHTKRAFT IST UEBERALL VOLL. Wäre sie die
                -- Rampe, deckte die Flut den Lebensbalken zu statt ihn
                -- zu färben.
                local dunkel = 0
                for y = 0, g - 1 do
                    for x = 0, g - 1 do
                        if bild[y][x].rot ~= 255 then dunkel = dunkel + 1 end
                    end
                end
                pruefe("6 die Leuchtkraft ist nicht überall voll", dunkel, 0)

                -- c) DER VERLAUF IST IM ALPHA, und zwar von oben nach
                -- unten STEIGEND. Gemessen an jeder Zeile, nicht nur an
                -- drei: eine Rampe mit einer Delle wäre ein Streifen.
                local fehlerhaft = 0
                for y = 1, g - 1 do
                    if bild[y][0].alpha < bild[y - 1][0].alpha then
                        fehlerhaft = fehlerhaft + 1
                    end
                end
                pruefe("6 das Alpha steigt nicht durchweg nach unten",
                    fehlerhaft, 0)
                -- Oben fast nichts, unten fast alles -- sonst wäre es
                -- eine Rampe, die nichts tut.
                wahr("6 oben ist die Flut nicht durchsichtig",
                    bild[0][0].alpha <= 2)
                wahr("6 unten ist die Flut nicht kraeftig",
                    bild[g - 1][0].alpha >= 240)
                -- UND DIE MITTE IST DEUTLICH UNTER DER HAELFTE. Das ist
                -- der Zweck des Gammas: der Name oben bleibt lesbar.
                -- Linear stuende hier 128.
                wahr("6 in der Mitte ist die Flut zu kraeftig (Gamma?)",
                    bild[math.floor(g / 2)][0].alpha < 100)

                -- d) WAAGERECHT AENDERT SICH NICHTS: es ist eine
                -- Rampe über die Höhe, keine über die Ecke.
                local quer = 0
                for y = 0, g - 1 do
                    if bild[y][0].alpha ~= bild[y][g - 1].alpha then
                        quer = quer + 1
                    end
                end
                pruefe("6 die Flut ändert sich auch waagerecht", quer, 0)
            end
        end
    end

    -- f) DIE FLACHE SPIELART (0.65.0)
    --
    -- Verlangt war "den ganzen Frame mit einer Farbe und eingestellter
    -- Opazitaet ODER ein Gradient aehnlich der Glanzkante". Die flache
    -- Spielart ist DIESELBE Mechanik mit einer anderen Datei in der
    -- Karte -- die Begruendung steht in Module/Dispelbilder.
    --
    -- GEPRUEFT WIRD DAS GEGENTEIL DER RAMPE, Zeile fuer Zeile: wo
    -- Flut.tga von 0 auf 251 steigt, muss Flaeche.tga ueberall
    -- dasselbe zeigen. Eine zweite Rampe waere hier still -- sie
    -- bestuende jede Pruefung oben, denn "steigt nach unten" ist
    -- erfuellt, sobald sich irgendetwas aendert.
    --
    -- UND DASS ES WIRKLICH ZWEI DATEIEN SIND: ohne diese Zeile waere
    -- eine Weiche, die immer die Rampe liefert, nicht zu bemerken.
    do
        local flach = D.FlutDatei("flach")
        wahr("6f D.FlutDatei('flach') gibt keinen Pfad",
            type(flach) == "string")
        wahr("6f flach und verlauf zeigen auf DIESELBE Datei",
            flach ~= pfad)
        -- Und die Vorgabe bleibt der Verlauf: wer nichts angibt oder
        -- etwas Unbekanntes, bekommt die Rampe wie seit 0.40.0.
        pruefe("6f ohne Angabe kommt nicht der Verlauf",
            D.FlutDatei(), pfad)
        pruefe("6f 'verlauf' gibt nicht die Rampe",
            D.FlutDatei("verlauf"), pfad)
        pruefe("6f eine unbekannte Spielart gibt nicht die Rampe",
            D.FlutDatei("quatsch"), pfad)

        local rel2, grund2 = AusPfad(flach or "")
        local roh2 = rel2 and LiesRoh(rel2) or nil
        if not rel2 then
            melde("6f der flache Pfad " .. tostring(grund2))
        elseif type(roh2) ~= "string" then
            melde("6f " .. rel2 .. " liegt nicht da")
        else
            local g = 64
            local bild = TgaLesen("Flaeche.tga", roh2, g)
            if bild then
                local gleich, bunt = 0, 0
                local erste = bild[0][0].alpha
                for y = 0, g - 1 do
                    for x = 0, g - 1 do
                        local t = bild[y][x]
                        if t.alpha ~= erste then gleich = gleich + 1 end
                        if t.rot ~= t.gruen or t.gruen ~= t.blau then
                            bunt = bunt + 1
                        end
                    end
                end
                pruefe("6f die flache Datei ist nicht graustufig", bunt, 0)
                pruefe("6f die flache Datei ist nicht ueberall gleich"
                    .. " deckend", gleich, 0)
                -- VOLL DECKEND, nicht halb: die Opazitaet kommt aus
                -- flutStaerke (im Alpha der FARBE, siehe
                -- D.FlutFarben). Stuende sie auch hier, waere sie
                -- zweimal drin und der Regler traefe nie 100 Prozent.
                wahr("6f die flache Datei ist nicht voll deckend ("
                    .. erste .. ")", erste >= 254)
                wahr("6f die flache Datei hat keine volle Leuchtkraft",
                    bild[0][0].rot >= 254
                    and bild[g - 1][g - 1].rot >= 254)
            end
        end

        -- UND DAS FELD STEHT IN DER VORLAGE, mit genau diesen zwei
        -- Werten. Ohne diese Zeilen waere eine Fassung gruen, in der
        -- flutArt gar kein Feld ist -- dann liesse es sich nicht
        -- speichern, der Designer haette nichts zu schreiben, und
        -- alles oben ginge trotzdem durch, weil D.FlutDatei die
        -- Spielart als blosses Argument nimmt. Eine Gegenprobe, die
        -- das Feld entfernte, lief STUMM.
        do
            local V6 = S.kern and S.kern.vorlage
            wahr("6f kein Vorlagenmodul", type(V6) == "table")
            local feld = nil
            for _, f in ipairs((V6 and V6.FELDER) or {}) do
                if f.name == "flutArt" then feld = f break end
            end
            wahr("6f flutArt steht nicht in V.FELDER", feld ~= nil)
            if feld then
                pruefe("6f flutArt ist keine Auswahl", feld.art, "auswahl")
                local w = feld.werte or {}
                pruefe("6f flutArt hat nicht zwei Werte", #w, 2)
                -- DIE REIHENFOLGE ZAEHLT: der erste Wert ist das, was
                -- der Designer ohne Einstellung zeigt, und das muss
                -- der Verlauf sein (so war es seit 0.40.0).
                pruefe("6f der erste Wert ist nicht der Verlauf",
                    w[1], "verlauf")
                pruefe("6f der zweite Wert ist nicht die Flaeche",
                    w[2], "flach")
            end
            -- UND EIN FREMDER WERT WIRD ABGEWIESEN. Eine Auswahl, die
            -- alles annimmt, waere keine.
            if V6 and type(V6.Setzen) == "function" then
                -- Gemessen ohne etwas anzulegen: V.Setzen prueft die
                -- Werte gegen V.FELDER, bevor es den Eintrag sucht.
                local ok6 = V6.Setzen("gruppe", "gibtsnicht",
                    "flutArt", "quatsch")
                pruefe("6f V.Setzen nimmt einen fremden Wert an",
                    ok6, false)
            end
        end

        -- DIE REICHWEITE DER RAMPE (0.65.2)
        --
        -- Gemeldet: "der Gradient sollte intensiver und groesser
        -- sein, schoen waere wenn der Regler mehr Intensitaet
        -- moeglich macht". Die Staerke konnte das nicht: sie ist das
        -- Alpha der Farbe und multipliziert die Rampe gleichmaessig.
        -- Dieser Regler schneidet oben von der Rampe ab und streckt
        -- den Rest -- bei 50 sieht man nur noch ihre untere Haelfte,
        -- also den kraeftigen Teil, ueber den ganzen Knopf.
        do
            wahr("6f D.OberkanteFuer fehlt",
                type(D.OberkanteFuer) == "function")
            if type(D.OberkanteFuer) == "function" then
                -- 0 IST DIE GANZE RAMPE und die Vorgabe: wer nichts
                -- einstellt, bekommt das Bild von 0.40.0.
                nahe("6f Reichweite 0 zeigt nicht die ganze Rampe",
                    D.OberkanteFuer(0), 0, 0.001)
                nahe("6f ohne Angabe ist es nicht die ganze Rampe",
                    D.OberkanteFuer(nil), 0, 0.001)
                -- UND SIE WAECHST. Ohne diese Zeile waere eine
                -- Fassung gruen, die immer 0 gibt.
                wahr("6f die Reichweite waechst nicht",
                    D.OberkanteFuer(50) > D.OberkanteFuer(0)
                    and D.OberkanteFuer(100) > D.OberkanteFuer(50))
                -- NICHT BIS GANZ HINAUF: bei top = 1 faellt die
                -- Textur zu einer Zeile zusammen und zeigt nichts.
                wahr("6f die Reichweite laeuft bis an die Oberkante ("
                    .. tostring(D.OberkanteFuer(100)) .. ")",
                    D.OberkanteFuer(100) < 0.95)
                -- DIE GRENZEN: nichts darf durchfallen.
                nahe("6f eine negative Reichweite wird nicht geklemmt",
                    D.OberkanteFuer(-50), 0, 0.001)
                nahe("6f eine Reichweite ueber 100 wird nicht geklemmt",
                    D.OberkanteFuer(999), D.OberkanteFuer(100), 0.001)
            end

            -- UND SIE KOMMT IN DER KARTE AN, als texCoords -- an der
            -- fertigen Flaeche waeren sie ein Geheimaspekt, in der
            -- Karte nimmt Blizzard sie entgegen.
            local kh = D.FlutKarte("verlauf", 50)
            wahr("6f keine Karte mit Reichweite", type(kh) == "table")
            if type(kh) == "table" and type(kh["Magic"]) == "table" then
                local tc = kh["Magic"].texCoords
                wahr("6f die Karte hat keine Texturkanten",
                    type(tc) == "table")
                if type(tc) == "table" then
                    nahe("6f die Reichweite kommt nicht als Oberkante an",
                        tc.top, D.OberkanteFuer(50), 0.001)
                    -- DIE UNTERKANTE BLEIBT: geschnitten wird oben.
                    nahe("6f die Unterkante wandert mit", tc.bottom, 1,
                        0.001)
                end
            end
        end

        -- UND DIE KARTE NIMMT SIE AUF. Ohne das waere die Datei da
        -- und ginge nie an AddDispelTypeTexture.
        local kf = D.FlutKarte("flach")
        wahr("6f D.FlutKarte('flach') gibt keine Karte",
            type(kf) == "table")
        if type(kf) == "table" then
            for _, art in ipairs(ARTEN) do
                local e = kf[art]
                if type(e) ~= "table" then
                    melde("6f die flache Karte kennt " .. art .. " nicht")
                else
                    pruefe("6f " .. art .. ": die flache Karte zeigt"
                        .. " nicht auf die flache Datei", e.asset,
                        OhneEndung(flach))
                end
            end
        end
    end

    -- e) DIE KARTE: alle sechs Arten, alle auf DIESE Datei.
    local karte = D.FlutKarte()
    wahr("6 D.FlutKarte gibt keine Karte", type(karte) == "table")
    if type(karte) == "table" then
        local n = 0
        for _, art in ipairs(ARTEN) do
            local e = karte[art]
            if type(e) ~= "table" then
                melde("6 die Flutkarte kennt " .. art .. " nicht")
            else
                n = n + 1
                pruefe("6 " .. art .. ": die Flutkarte zeigt woandershin",
                    e.asset, OhneEndung(pfad))
                -- OHNE EINGESTELLTE HOEHE TRAEGT AUCH DIE FLUTKARTE
                -- NUR "asset" (0.72.1) -- dieselbe schmale Form wie
                -- D.Karte, aus demselben Grund: eine Karte, die von
                -- der belegten Form abweicht, wird angenommen und
                -- zeichnet nichts. D.FlutKarte() ohne Argument ist
                -- die Vorgabe, also genau dieser Fall.
                pruefe("6 " .. art .. ": useAtlasSize steht wieder da",
                    e.useAtlasSize, nil)
                pruefe("6 " .. art .. ": texCoords ohne eingestellte"
                    .. " Hoehe -- das Rechteck waere der volle Bereich",
                    e.texCoords, nil)
            end
        end
        pruefe("6 nicht alle Arten in der Flutkarte", n, #ARTEN)
    end

    -- e2) UND DIE KEHRSEITE: mit eingestellter Hoehe MUESSEN die
    -- texCoords da sein, sonst gaebe es die Einstellung nicht. Ohne
    -- diese Behauptung waere "keine texCoords" auch dadurch zu
    -- erfuellen, dass die Hoehe gar nicht mehr ankommt.
    local hoch = D.FlutKarte(nil, 50)
    if type(hoch) == "table" and type(hoch["Magic"]) == "table" then
        local tc = hoch["Magic"].texCoords
        wahr("6 MIT eingestellter Hoehe fehlen die texCoords"
            .. " -- dann wirkt der Regler nicht", type(tc) == "table")
        if type(tc) == "table" then
            wahr("6 die eingestellte Hoehe kommt nicht in top an",
                type(tc.top) == "number" and tc.top > 0)
        end
    end

    -- f) DIE FARBEN TRAGEN DIE STAERKE ALS ALPHA. Das ist der ganze
    -- Weg, auf dem der Regler wirkt -- an der Fläche ist das Alpha
    -- ein Geheimaspekt.
    local f70 = D.FlutFarben(70)
    wahr("6 D.FlutFarben gibt keine Karte", type(f70) == "table")
    if type(f70) == "table" and type(f70["Magic"]) == "table" then
        local _, _, _, a = f70["Magic"]:GetRGBA()
        wahr("6 die Stärke 70 kommt nicht als Alpha 0.7 an",
            type(a) == "number" and math.abs(a - 0.7) < 0.01)
        -- UND DIE FARBE IST DIE DER ART, nicht weiß.
        local r, g2, b = f70["Magic"]:GetRGBA()
        local rr, gg, bb = D.FarbeVon("Magic")
        wahr("6 die Flutfarbe ist nicht die der Art",
            math.abs(r - rr) < 0.01 and math.abs(g2 - gg) < 0.01
            and math.abs(b - bb) < 0.01)
    end
    -- Die Grenzen: nichts darf durchfallen.
    local f0 = D.FlutFarben(0)
    if type(f0) == "table" and type(f0["Magic"]) == "table" then
        local _, _, _, a = f0["Magic"]:GetRGBA()
        wahr("6 Stärke 0 gibt kein Alpha 0", type(a) == "number" and a == 0)
    end
    local fx = D.FlutFarben(999)
    if type(fx) == "table" and type(fx["Magic"]) == "table" then
        local _, _, _, a = fx["Magic"]:GetRGBA()
        wahr("6 eine Stärke über 100 wird nicht gedeckelt",
            type(a) == "number" and a == 1)
    end
    local fn = D.FlutFarben(nil)
    wahr("6 ohne Stärke gibt es keine Karte", type(fn) == "table")
end

-------------------------------------------------
-- 19. DIE DESIGNER-VORSCHAU ZEIGT DAS DISPELBILD (0.65.0)
--
-- Gemeldet: "hier moechte ich einen Testmodus der anzeigt wie Magie,
-- Krankheit, Fluch usw. auf dem Template aussehen wenn ein Debuff
-- anliegt."
--
-- BIS 0.64.0 WAR DORT EIN GRAUES KAESTCHEN. Der Grund war nicht die
-- Farbe, sondern dass Module/Auren ein leeres "fuellen" anmeldete --
-- und I.Fuellen gibt bei einer angemeldeten Quelle ab und kehrt
-- zurueck. Dieselbe Falle wie bei den Balken in 0.64.0, und darum
-- wird hier das GEMESSEN, was sie verdeckt hat:
--
--   a) es ist ueberhaupt eine Datei und keine Farbflaeche mehr
--   b) die Datei gehoert zur gezeigten Art
--   c) die Scheitelfarbe ist die Artfarbe
--   d) der Durchschalter geht im Kreis und ueber ALLE Arten
--   e) ohne Wahl kommt die erste ANGEHAKTE Art
--   f) und bei Buffs/Debuffs bleibt das graue Raster
--
-- (f) ist der Riegel gegen die naheliegende Uebertreibung: wer das
-- Bild fuer jede Aurenquelle setzte, bekaeme ein Dispelbild auf
-- einem Buff-Indikator, der gar keine Art hat.
-------------------------------------------------
do
    local S19, u19 = Laden()
    local I19 = S19.rahmen.indikator
    local P19 = S19.module and S19.module.dispelprobe
    local D19 = S19.module and S19.module.dispelbilder
    wahr("19 kein Dispelprobe-Modul", type(P19) == "table")
    wahr("19 Pr.VorschauArt fehlt",
        P19 and type(P19.VorschauArt) == "function")
    wahr("19 Pr.VorschauWeiter fehlt",
        P19 and type(P19.VorschauWeiter) == "function")

    if P19 and D19 and type(P19.VorschauArt) == "function" then
        local hal = u19.CreateFrame("Frame", nil, u19.UIParent)
        S19.kern.pixel.Groesse(hal, 60, 20)
        P19.VorschauSetzen(nil)

        local function Eintrag(quelle)
            return {art = "auren", kennung = "v19", quelle = quelle,
                anker = "TOPLEFT", x = 0, y = 0, symbolGroesse = 18,
                ebene = "ueber", an = true}
        end

        local e19 = Eintrag("aurenEntfernbar")
        local t19 = I19.Vorschau(hal, e19, hal, "gruppe")
        wahr("19 kein Abbild für Entfernbar", t19 ~= nil)
        local k19 = t19 and t19.kaestchen and t19.kaestchen[1] or nil
        wahr("19 dem Abbild fehlt das Kästchen", k19 ~= nil)

        if k19 then
            local art = P19.VorschauArt(e19)
            wahr("19 Pr.VorschauArt gibt keine Art", type(art) == "string")
            -- a) EINE DATEI, keine Farbflaeche. Das ist der eine
            -- Unterschied zu 0.64.0, und ohne diese Zeile waere der
            -- ganze Abschnitt auch gruen, wenn nichts geschaehe.
            wahr("19a das Abbild trägt keine Textur",
                type(k19._textur) == "string")
            -- b) UND ES IST DIE DATEI DER GEZEIGTEN ART. Geholt wird
            -- sie bei D.Datei -- ein zweiter Pfadbau hier waere eine
            -- zweite Wahrheit.
            if type(art) == "string" then
                pruefe("19b das Abbild zeigt die Datei einer anderen Art",
                    k19._textur, D19.Datei(art, 18))
                -- c) DIE SCHEITELFARBE IST DIE ARTFARBE.
                local c = k19._vertex
                wahr("19c das Abbild hat keine Scheitelfarbe",
                    type(c) == "table")
                if type(c) == "table" then
                    local r, g, b = D19.FarbeVon(art)
                    wahr("19c das Abbild trägt nicht die Artfarbe",
                        type(r) == "number"
                        and math.abs(c[1] - r) < 0.01
                        and math.abs(c[2] - g) < 0.01
                        and math.abs(c[3] - b) < 0.01)
                end
            end
            I19.Loesen(t19)
        end

        -- d) DER DURCHSCHALTER GEHT IM KREIS UND UEBER ALLE ARTEN.
        -- Gezaehlt wird, wie viele VERSCHIEDENE Arten in einer Runde
        -- vorkommen -- ein Schalter, der zwischen zweien hin- und
        -- herspringt, haette sonst bestanden.
        do
            P19.VorschauSetzen(nil)
            local gesehen, n = {}, 0
            local arten = P19.Arten(e19)
            local runde = #arten
            wahr("19d keine Arten in der Vorlage", runde >= 4)
            local erste = P19.VorschauArt(e19)
            for _ = 1, runde do
                local a19 = P19.VorschauArt(e19)
                if type(a19) == "string" and not gesehen[a19] then
                    gesehen[a19] = true
                    n = n + 1
                end
                P19.VorschauWeiter(e19)
            end
            pruefe("19d der Durchschalter erreicht nicht alle Arten",
                n, runde)
            pruefe("19d der Durchschalter schliesst den Kreis nicht",
                P19.VorschauArt(e19), erste)
        end

        -- d2) UND DAS BILD GEHT MIT. Das ist die Zeile, auf die es
        -- ankommt, und sie hat gefehlt: 19d oben fragt nur die PROBE,
        -- und eine Vorschau, die stur dasselbe Bild zeigte, waere
        -- dabei gruen geblieben. Eine Gegenprobe, die den Ruf an
        -- P.VorschauArt aus Module/Auren herausnahm, lief STUMM --
        -- weil der Rueckfall dort "Magic" ist und Magic zufaellig die
        -- erste Art.
        --
        -- GEMESSEN WIRD AM ZWEITEN DURCHGANG, nicht am ersten:
        -- erst wenn ein ANDERES Bild kommt, ist bewiesen, dass die
        -- Vorschau die Art ueberhaupt liest.
        do
            P19.VorschauSetzen(nil)
            local t1 = I19.Vorschau(hal, e19, hal, "gruppe")
            local k1 = t1 and t1.kaestchen and t1.kaestchen[1] or nil
            local bild1 = k1 and k1._textur or nil
            local farbe1 = k1 and k1._vertex or nil
            if t1 then I19.Loesen(t1) end

            P19.VorschauWeiter(e19)

            local t2 = I19.Vorschau(hal, e19, hal, "gruppe")
            local k2 = t2 and t2.kaestchen and t2.kaestchen[1] or nil
            local bild2 = k2 and k2._textur or nil
            local farbe2 = k2 and k2._vertex or nil
            if t2 then I19.Loesen(t2) end

            wahr("19d2 die Vorschau zeigt vor dem Schalten kein Bild",
                type(bild1) == "string")
            wahr("19d2 DIE VORSCHAU ZEIGT NACH DEM SCHALTEN DASSELBE"
                .. " BILD", type(bild2) == "string" and bild2 ~= bild1)
            -- UND DIE FARBE GEHT MIT. Ein Bild, das wechselt, aber
            -- die Farbe der vorigen Art behaelt, waere halb falsch --
            -- und am Vorrat ist das genau der Fehler, der passiert.
            if type(farbe1) == "table" and type(farbe2) == "table" then
                wahr("19d2 die Farbe bleibt beim Schalten stehen",
                    math.abs(farbe1[1] - farbe2[1])
                    + math.abs(farbe1[2] - farbe2[2])
                    + math.abs(farbe1[3] - farbe2[3]) > 0.001)
            else
                melde("19d2 eine der beiden Farben fehlt")
            end
        end

        -- e) OHNE WAHL KOMMT DIE ERSTE ANGEHAKTE. Gemessen mit einem
        -- Eintrag, bei dem die erste Art ABGEHAKT ist -- sonst waere
        -- "die erste angehakte" nicht von "die erste ueberhaupt" zu
        -- unterscheiden.
        do
            P19.VorschauSetzen(nil)
            local arten = P19.Arten(e19)
            if #arten >= 2 then
                local eAus = Eintrag("aurenEntfernbar")
                eAus[arten[1].feld] = false
                eAus[arten[2].feld] = true
                for i = 3, #arten do eAus[arten[i].feld] = false end
                pruefe("19e ohne Wahl kommt nicht die erste ANGEHAKTE",
                    P19.VorschauArt(eAus), arten[2].art)
            end
        end

        -- f) UND BUFFS BLEIBEN GRAU. Die Wache auf die Quelle ist
        -- keine Vorsicht: ein Buff-Indikator hat keine Entfernart,
        -- und ein Dispelbild darauf waere eine Auskunft, die es nicht
        -- gibt.
        do
            P19.VorschauSetzen(nil)
            local eB = Eintrag("aurenBuffs")
            local tB = I19.Vorschau(hal, eB, hal, "gruppe")
            local kB = tB and tB.kaestchen and tB.kaestchen[1] or nil
            wahr("19f kein Abbild für Buffs", kB ~= nil)
            if kB then
                wahr("19f ein Buff-Abbild trägt ein Dispelbild",
                    type(kB._textur) ~= "string")
                I19.Loesen(tB)
            end
        end
    end
end

-------------------------------------------------
-- 20. DIE SECHS FARBEN STEHEN FEST (0.65.3)
--
-- Der Nutzer hat sie vorgegeben:
--
--   Fluch Lila . Krankheit Braun . Magie Blau . Gift Gruen .
--   Physisch/Sonstige Rot
--
-- und dazu gebeten, nach konkreten Codes zu suchen. Der Befund:
--
--   IM QUELLBAUM VON 12.0 SIND SIE NICHT ZU BELEGEN. Das Global
--   DebuffTypeColor ist weg; DEBUFF_TYPE_MAGIC_COLOR und seine
--   Geschwister werden in Blizzard_FrameXMLUtil/AuraUtil.lua nur
--   GELESEN, nirgends gesetzt. Ersetzt wurde es durch
--   C_UnitAuras.GetAuraDispelTypeColor, das ueber eine Kurve geht.
--
--   ZWEI UNABHAENGIGE SEKUNDAERQUELLEN nennen dieselben Zahlen: die
--   API-Doku eines Classic-Projekts und der DebuffTypeColorFallback
--   im eigenen Vorgänger. Seine Liste bestaetigt sie ein
--   drittes Mal.
--
-- WARUM DAS HIER STEHT: eine vorgegebene Farbe ist eine Zusage, und
-- bis 0.65.2 war keine einzige von einer Behauptung gedeckt. Wer
-- eine Zahl verstellt -- aus Versehen oder beim Aufraeumen --,
-- merkte es erst im Spiel.
--
-- GEMESSEN WIRD AN D.FarbeVon UND NICHT AN DER TABELLE: das ist die
-- EINE Farbquelle fuer Behaelter, Legende und Probe. Sie fragt aber
-- ERST BLIZZARD (AuraUtil.GetAuraBorderColor) und faellt nur dann
-- auf Sanas eigene Werte zurueck -- in der gewoehnlichen Welt misst
-- man hier also die ATTRAPPE und nicht Sana. Beim ersten Versuch
-- kamen genau deren erfundene Zahlen heraus (0.11/0.21/0.31 fuer
-- Magic), und die Behauptung haette ueber Sanas Farben nichts
-- gesagt.
--
-- DARUM EINE WELT OHNE BLIZZARDS FARBQUELLE (welt.ohneAuraFarbe).
-- Dort greift der Rueckfall, und der ist das, was Sana selbst
-- zusagt.
--
-- UND DAS IST ZUGLEICH DER BEFUND, DER IM SPIEL ZAEHLT: wo Blizzard
-- eine Farbe liefert, GEWINNT SIE. Sanas Liste ist die Zusage fuer
-- den Fall, dass er keine hat -- bei den vier Hauptfarben sind beide
-- ohnehin gleich, bei Bleed ist Blizzards Wert unbekannt.
-------------------------------------------------
do
    local S20, u20 = Laden({ohneAuraFarbe = true})
    local D20 = S20 and S20.module and S20.module.dispelbilder
    wahr("20 keine Welt ohne Blizzards Farbquelle", type(D20) == "table")
    -- INSTRUMENTBELEG: ohne diese Zeile waere nicht zu sehen, dass
    -- die Welt wirklich ohne Blizzards Quelle laeuft -- und dann
    -- maesse alles darunter wieder die Attrappe.
    wahr("20 die Welt hat doch eine Blizzard-Farbquelle",
        not (u20 and u20.AuraUtil and u20.AuraUtil.GetAuraBorderColor))
    local SOLL = {
        ["Magic"]   = {0.20, 0.60, 1.00},   -- Blau
        ["Curse"]   = {0.60, 0.00, 1.00},   -- Lila
        -- Braun, aber heller und gelblicher als Blizzards
        -- 0.60/0.40/0.00: dessen Ton geht auf der Druidenfarbe unter.
        ["Disease"] = {0.85, 0.65, 0.10},   -- Braun
        ["Poison"]  = {0.00, 0.60, 0.00},   -- Gruen
        -- Physisch/Sonstige: der hergebrachte Wert fuer einen Debuff
        -- OHNE Entfernart (DEBUFF_TYPE_NONE_COLOR).
        ["Bleed"]   = {0.80, 0.00, 0.00},   -- Rot
        -- Raserei hat KEINE Blizzard-Farbe und steht nicht in der
        -- Liste des Nutzers: Besaenftigen ist kein Entfernen. Sanas
        -- eigenes Orange, bewusst so gelassen.
        ["Enrage"]  = {1.00, 0.50, 0.10},
    }
    for _, art in ipairs(ARTEN) do
        local soll = SOLL[art]
        if not soll then
            melde("20 die Liste kennt " .. art .. " nicht")
        else
            local r, g, b = D20.FarbeVon(art)
            nahe("20 " .. art .. ": der Rotanteil stimmt nicht", r, soll[1],
                0.001)
            nahe("20 " .. art .. ": der Gruenanteil stimmt nicht", g, soll[2],
                0.001)
            nahe("20 " .. art .. ": der Blauanteil stimmt nicht", b, soll[3],
                0.001)
        end
    end
    -- UND ES SIND SECHS VERSCHIEDENE. Ohne diese Zeile waere alles
    -- oben auch gruen, wenn D.FarbeVon immer dieselbe Farbe gaebe --
    -- die Schleife verglichen dann sechsmal SOLL gegen sich selbst.
    local gesehen, verschieden = {}, 0
    for _, art in ipairs(ARTEN) do
        local r, g, b = D20.FarbeVon(art)
        local schluessel = string.format("%.3f/%.3f/%.3f", r, g, b)
        if not gesehen[schluessel] then
            gesehen[schluessel] = true
            verschieden = verschieden + 1
        end
    end
    pruefe("20 zwei Arten teilen sich eine Farbe", verschieden, #ARTEN)
end

-------------------------------------------------
-- 9. KEIN ROHER AddDispelTypeTexture IM AUSGELIEFERTEN CODE (0.72.1)
--
-- DAS IST DER RIEGEL GEGEN DEN GEMELDETEN FEHLER. Der Ruf laeuft
-- mitten in initializeFrame, also in BLIZZARDS Code. Wirft er, bricht
-- der Aurenknopf unfertig ab -- kein Symbol, kein Rand, keine Flut.
-- Genau so kam die Meldung: "weder Symbol noch overlay, nichts
-- erscheint im echten Kampf".
--
-- Ein geworfener Ruf meldet sich dabei NICHT an der schuldigen
-- Stelle, sondern als leere Anzeige. Die Absicherung ist darum keine
-- Vorsicht, sondern die Bedingung dafuer, dass ein Fehler hier
-- ueberhaupt auffindbar wird.
--
-- Der eigene Vorgänger sichert jeden dieser Rufe mit pcall
-- und merkt sich das
-- Ergebnis fuer seine Diagnose. Im Vorbild gab es davon nichts.
-------------------------------------------------
do
    local gesehen, roh = 0, 0
    local f = io.popen('find "' .. WURZEL .. '" -name "*.lua"'
        .. ' -not -path "*/Pruefung/*" -not -path "*/.git/*"')
    if f then
        for datei in f:lines() do
            local h = io.open(datei, "r")
            if h then
                local text = h:read("*a")
                h:close()
                -- BLOCKKOMMENTARE RAUS, bevor zeilenweise gesucht
                -- wird. Der Kopf von Module/Dispelbilder.lua zeigt die
                -- Schnittstelle als BEISPIEL -- mit einem rohen Ruf,
                -- wie er in der Doku steht. Die erste Fassung dieses
                -- Riegels hat ihn gemeldet, und das war ein
                -- Fehlalarm; ein Beispiel im Kommentar ruft nichts.
                text = text:gsub("%-%-%[%[.-%]%]", "")
                for zeile in text:gmatch("[^\n]+") do
                    if zeile:find("AddDispelTypeTexture", 1, true)
                        and not zeile:find("^%s*%-%-") then
                        gesehen = gesehen + 1
                        if zeile:find(":AddDispelTypeTexture%s*%(") then
                            roh = roh + 1
                            melde("9 ROHER RUF in " .. datei .. ": "
                                .. zeile:gsub("^%s+", ""))
                        end
                    end
                end
            end
        end
        f:close()
    end
    -- INSTRUMENTBELEG: ohne ihn waere der Abschnitt auch gruen, wenn
    -- das Suchen ins Leere greift -- und meldete "alles gut" ueber
    -- einen Code, den er nie gesehen hat.
    wahr("9 KEINE EINZIGE STELLE GEFUNDEN -- der Riegel misst nichts",
        gesehen > 0)
    pruefe("9 rohe Rufe", roh, 0)
end

-------------------------------------------------
-- 10. UND VORHER WIRD GERAEUMT (0.72.1)
--
-- Blizzard gibt Aurenknoepfe aus einem Vorrat wieder aus. Ohne
-- ClearDispelTypeTextures sammeln sich die Anmeldungen an demselben
-- Knopf -- der Vorgänger raeumt an derselben Stelle.
-------------------------------------------------
do
    local h = io.open(WURZEL .. "/Module/Auren.lua", "r")
    wahr("10 Module/Auren.lua nicht lesbar", h ~= nil)
    if h then
        local text = h:read("*a")
        h:close()
        local raeum = text:find("W.Gelingt(ak.ClearDispelTypeTextures",
            1, true)
        wahr("10 ES WIRD NICHT GERAEUMT"
            .. " -- die Anmeldungen sammeln sich am Knopf", raeum ~= nil)
        local fuege = text:find("W.Gelingt(ak.AddDispelTypeTexture", 1, true)
        wahr("10 kein abgesichertes Hinzufuegen zu finden", fuege ~= nil)
        wahr("10 GERAEUMT WIRD NACH DEM HINZUFUEGEN"
            .. " -- dann ist die Anmeldung gleich wieder weg",
            raeum ~= nil and fuege ~= nil and raeum < fuege)
    end
end

-------------------------------------------------
-- 11. DIE DISPEL-TEXTUR HAENGT IN EINEM TRAEGER (0.72.2)
--
-- Technik aus dem eigenen Vorgänger,
--dort von DandersFrames
-- uebernommen (Features/Dispel.lua, dessen "badge"): die Textur
-- gehoert NICHT direkt an den Aurenknopf, sondern in einen eigenen
-- Frame, der bei Alpha 0 startet und erst nach angenommener Bindung
-- auf 1 geht.
--
-- Bis 0.72.1 hing sie direkt am Knopf (ak:CreateTexture), und
-- gemeldet war: "weder Symbol noch overlay, nichts erscheint im
-- echten Kampf -- das Thema haben wir im Vorgänger auch geloest".
--
-- GEPRUEFT WIRD AM QUELLTEXT: ob eine Textur an einem Traeger oder am
-- Knopf haengt, ist eine Aussage ueber den Aufbau. Die Stube bildet
-- Frames nach, aber nicht Blizzards Entscheidung, was sie zeichnet --
-- die Wirkung ist hier nicht zu messen, die Form schon.
-------------------------------------------------
do
    local h = io.open(WURZEL .. "/Module/Auren.lua", "r")
    wahr("11 Module/Auren.lua nicht lesbar", h ~= nil)
    if h then
        local text = h:read("*a")
        h:close()
        text = text:gsub("%-%-%[%[.-%]%]", "")

        -- a) KEINE DISPEL-TEXTUR MEHR DIREKT AM AURENKNOPF.
        for _, name in ipairs({"rand", "flut"}) do
            wahr("11 die Textur \"" .. name .. "\" haengt wieder"
                .. " DIREKT am Aurenknopf -- der Vorgänger haengt sie in"
                .. " einen Traeger",
                text:find("local " .. name
                    .. " = ak:CreateTexture", 1, true) == nil)
        end

        -- b) UND ES GIBT BEIDE TRAEGER, jeden als Kind des
        -- Aurenknopfes. NAMENTLICH und nicht gezaehlt: am Aurenknopf
        -- haengt noch ein dritter Frame (die Stapelzahl), und eine
        -- Zahl haette den mitgezaehlt -- die erste Fassung tat das
        -- und ist sofort rot geworden.
        for _, name in ipairs({"randTraeger", "flutTraeger"}) do
            wahr("11 " .. name .. " ist kein Kind des Aurenknopfes",
                text:find("local " .. name
                    .. ' = CreateFrame("Frame", nil, ak)', 1, true) ~= nil)
        end

        -- c) UND SIE WERDEN ERST NACH DER BINDUNG SICHTBAR. Ohne das
        -- bliebe bei abgewiesener Bindung eine ungefaerbte Flaeche
        -- stehen -- schlimmer als nichts.
        for _, name in ipairs({"randTraeger", "flutTraeger"}) do
            wahr("11 " .. name .. " startet nicht unsichtbar",
                text:find(name .. ":SetAlpha(0)", 1, true) ~= nil)
            wahr("11 " .. name .. " wird nach der Bindung nicht"
                .. " sichtbar gestellt",
                text:find("if %w+Ok then " .. name .. ":SetAlpha%(1%)")
                    ~= nil)
        end
    end
end

-------------------------------------------------
-- 12. DER ZWEITE DISPELWEG (0.73.0)
--
-- Den Ausschlag gab "der Testmodus funktioniert ja": Module/
-- Dispelprobe setzt seine Texturen SELBST (SetTexture) und ist zu
-- sehen; der echte Weg reicht eine customDispelAssetMap herein und
-- ist es nicht -- bei DENSELBEN Dateien und DENSELBEN Pfaden
-- (nachgemessen am Geraet). Also liegt es an der Karte.
--
-- Der Vorgänger haelt dafuer PreserveAsset vor:
--eigene Textur setzen,
-- Blizzard faerbt sie nach Entfernart ein -- eine Form, sechs
-- Farben. Die Entfernart ist ein Geheimwert, Sana kann sie nicht
-- lesen und also auch nicht die passende Gestalt waehlen; fuer
-- einen RAND ist die Farbe ohnehin das Richtige.
--
-- AM QUELLTEXT, UND DAS IST EINE GRENZE, DIE HIER BENANNT GEHOERT:
-- ob Blizzard am Ende zeichnet, bildet die Stube nicht nach. Was
-- pruefbar ist, ist der AUFBAU -- dass der zweite Weg eine Textur
-- setzt und die Karte dann NICHT mehr mitschickt. Waeren beide
-- gleichzeitig gesetzt, wuesste niemand mehr, welcher gilt.
-------------------------------------------------
do
    local h = io.open(WURZEL .. "/Module/Auren.lua", "r")
    wahr("12 Module/Auren.lua nicht lesbar", h ~= nil)
    if h then
        local text = h:read("*a")
        h:close()
        text = text:gsub("%-%-%[%[.-%]%]", "")

        -- a) DEN STIL GIBT ES, und er ist nicht gespeichert: er steht
        -- an M (Laufzeit) und nirgends in SanaDB. Woertlich die
        -- Begruendung des Vorgängers -- "ein gespeicherter Schalter auf
        -- einen stummen Weg wuerde die Anzeige ueber jedes Neuladen
        -- hinweg abwuergen".
        wahr("12 es gibt keinen zweiten Dispelweg",
            text:find('M.dispelStil == "eingefaerbt"', 1, true) ~= nil)

        -- b) ER SETZT EINE EIGENE TEXTUR.
        wahr("12 der zweite Weg setzt keine eigene Textur"
            .. " -- dann ist er derselbe wie der erste",
            text:find("W.Gelingt(rand.SetTexture, rand, flaeche)",
                1, true) ~= nil)

        -- c) UND ER SCHICKT DANN KEINE KARTE. Der Kern der Sache:
        -- die Bildkarte steht im else-Zweig.
        local wo = text:find("customDispelAssetMap = bilder", 1, true)
        local els = text:find("    else\n        local bilder", 1, true)
        wahr("12 DIE BILDKARTE STEHT NICHT IM else-ZWEIG"
            .. " -- dann sind beide Wege zugleich aktiv",
            wo ~= nil and els ~= nil and els < wo)

        -- d) UND showIcon ist aus: die Flaeche IST das Zeichen.
        wahr("12 showIcon bleibt an -- dann liegt das Aurensymbol"
            .. " ueber der eingefaerbten Flaeche",
            text:find("optionen.showIcon = false", 1, true) ~= nil)

        -- e) DIE FARBKARTE BLEIBT IN BEIDEN WEGEN. Ohne sie faerbt
        -- Blizzard nichts, und eine graue Flaeche waere schlimmer
        -- als keine.
        local farbe = text:find("optionen.customDispelColorMap", 1, true)
        wahr("12 ohne Farbkarte faerbt Blizzard nicht", farbe ~= nil)
        wahr("12 DIE FARBKARTE STEHT IN EINEM DER ZWEIGE"
            .. " -- sie gilt fuer beide und gehoert danach",
            farbe ~= nil and wo ~= nil and farbe > wo)
    end
end

-------------------------------------------------
-- 21. DIE FARBENBLIND-PALETTE (0.126.0)
-------------------------------------------------
do
    local S21, u21 = Laden()
    local D21 = S21.module.dispelbilder
    local A21 = S21.module.auren
    u21.SanaProfile = u21.SanaProfile or {}
    local function Satz()
        local s = {}
        for _, art in ipairs(ARTEN) do
            local r, g, b = D21.FarbeVon(art)
            s[art] = string.format("%.2f/%.2f/%.2f", r, g, b)
        end
        return s
    end
    pruefe("21 der Schalter ist ohne Eintrag an", D21.Farbenblind(), false)
    local vorher = Satz()
    local eintrag = {quelle = "aurenDebuffs", kennung = "x"}
    local abVor = A21.Abdruck(eintrag)
    -- Die Kennungen sind heute leer (Abschnitt 14); mit ihnen gefuellt
    -- steht der Weg zur Kurve, und nur dann ist hier etwas zu messen.
    for i, art in ipairs(ARTEN) do D21.ARTKENNUNG[art] = i end
    local kVor = D21.Kurve()
    wahr("21 keine Kurve vor dem Stellen", type(kVor) == "table")

    -- Zaehlen, ob das Stellen die Rahmen auffrischt.
    local K21 = S21.rahmen.knopf
    local echt, gerufen = K21.AlleAuffrischen, nil
    K21.AlleAuffrischen = function(art) gerufen = art end
    pruefe("21 Setzen meldet Misserfolg", D21.FarbenblindSetzen(true), true)
    K21.AlleAuffrischen = echt
    pruefe("21 das Stellen frischt die Rahmen nicht auf", gerufen,
        "indikatoren")
    pruefe("21 der Schalter steht nicht im Speicher",
        u21.SanaProfile["farbenblind"], true)

    -- a) ALLE SECHS kommen aus der Palette, auch die, die sonst
    -- Blizzard liefert.
    for _, art in ipairs(ARTEN) do
        local e = D21.FARBENBLIND[art]
        local r, g, b = D21.FarbeVon(art)
        nahe("21 " .. art .. " rot", r, e[1], 0.001)
        nahe("21 " .. art .. " gruen", g, e[2], 0.001)
        nahe("21 " .. art .. " blau", b, e[3], 0.001)
    end
    -- b) sechs verschiedene, und jede anders als vorher.
    local jetzt, gesehen, n = Satz(), {}, 0
    for _, art in ipairs(ARTEN) do
        if not gesehen[jetzt[art]] then gesehen[jetzt[art]] = true n = n + 1 end
        wahr("21 " .. art .. " hat die Farbe nicht gewechselt",
            jetzt[art] ~= vorher[art])
    end
    pruefe("21 zwei Arten teilen sich eine Farbe", n, #ARTEN)
    -- c) HELLIGKEIT: jede Farbe muss auf dunklem Grund stehen koennen
    -- und sich vom Nachbarn in der Helligkeit ODER im Blauanteil
    -- trennen -- das ist, was bei Rot-Gruen-Schwaeche bleibt.
    for i = 1, #ARTEN do
        for j = i + 1, #ARTEN do
            local a, b = D21.FARBENBLIND[ARTEN[i]], D21.FARBENBLIND[ARTEN[j]]
            local la = 0.2126 * a[1] + 0.7152 * a[2] + 0.0722 * a[3]
            local lb = 0.2126 * b[1] + 0.7152 * b[2] + 0.0722 * b[3]
            wahr("21 " .. ARTEN[i] .. " und " .. ARTEN[j]
                .. " trennt weder Helligkeit noch Blau",
                math.abs(la - lb) >= 0.08 or math.abs(a[3] - b[3]) >= 0.20)
        end
    end
    -- d) Der Abdruck wechselt: sonst blieben die Behaelter stehen.
    wahr("21 der Abdruck kennt den Schalter nicht",
        A21.Abdruck(eintrag) ~= abVor)
    -- e) Die Kurve ist eine neue.
    local kNach = D21.Kurve()
    wahr("21 die Farbkurve ist die alte",
        type(kNach) == "table" and kNach ~= kVor)
    wahr("21 die neue Kurve wird nicht gemerkt", D21.Kurve() == kNach)
    -- f) Und zurueck: alles wie vorher, der Eintrag ist weg.
    D21.FarbenblindSetzen(false)
    pruefe("21 aus hinterlaesst einen Eintrag",
        u21.SanaProfile["farbenblind"], nil)
    local danach = Satz()
    for _, art in ipairs(ARTEN) do
        pruefe("21 " .. art .. " kommt nicht zurueck", danach[art],
            vorher[art])
    end
    pruefe("21 der Abdruck kommt nicht zurueck", A21.Abdruck(eintrag), abVor)
    -- g) Der Haken steht auf der Seite.
    local f = io.open(WURZEL .. "/Oberflaeche/Modulseiten.lua", "rb")
    local text = f:read("*a"); f:close()
    wahr("21 der Haken fehlt auf der Seite Einstellungen",
        text:find('F.Haken(b[2], "Farbenblind-Palette"', 1, true) ~= nil)
end

print(fehler == 0 and "---- dispel_dry: alles gut"
    or ("---- dispel_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
