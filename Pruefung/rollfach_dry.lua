-- Trockenlauf für F.Rollfach, für gesperrte Menueeintraege und für
-- die uebernommenen Blizzard-Maße in Oberflaeche/Fenster.lua.
--
-- WARUM ES DIESEN LAUF GIBT: das Rollsystem ist der erste Teil von
-- Sana, der in KEINER API-Doku steht -- weder IsProtectedFunction noch
-- SecretArguments noch ein Returns-Block, an dem sich W.Ruf gegen
-- W.Gelingt entscheiden liesse. Belegt ist es nur durch Blizzards
-- eigenen Code, und was dort belegt ist, wird hier gemessen:
--
--   1 Die Schnittstelle: inhalt ist ein Stapelbehaelter wie jeder
--     andere, halter hängt im Stapel des Elternteils (oder eben
--     nicht, wenn der Aufrufer ihn selbst verankert).
--   2 DIE REIHENFOLGE: nur ein Kind mit .scrollable wandert ins
--     Rollziel (ScrollBoxLinearView.lua:262). Gemessen wird, dass
--     GENAU der Inhaltsrahmen darin liegt und die drei Vorlagenkinder
--     der ScrollBox nicht.
--   3 DIE GRENZE des Rollbalkens: nicht "er ist irgendwann da",
--     sondern bei WELCHER Inhaltshoehe er kommt. Gemessen wird die
--     Kante -- ein Fach wird Baustein um Baustein gefüllt, und der
--     Balken muss genau dann erscheinen, wenn die gemessene Höhe die
--     Sichthoehe uebersteigt.
--   4 DER RUECKFALL, und zwar auf JEDEM Weg, der ihn erreicht: kein
--     Rollsystem (welt.ohneRollfach, auch stueckweise), eine fehlende
--     Vorlage (welt.ohneVorlage), ein Client, auf dem der Aufbau wirft
--     (welt.rollfachWirft), und KARG=1.
--   5 Gesperrte Menueeintraege (e.aus) -- im Menü und im Rückfall
--     ohne Vorlage.
--   6 Die uebernommenen Blizzard-Maße, und zwar an ihrer KANTE:
--     breite Zeile -> Blizzards Zahl, schmales Fach -> die Zeile
--     bindet.
--
-- Umgebungsvariablen:
--   SANA        Wurzel des Addons (Vorgabe "..")
--   TOC         welche TOC (Vorgabe Sana.toc)
--   KARG=1      keine einzige Blizzard-Vorlage
local WURZEL = os.getenv("SANA") or ".."
local TOC = os.getenv("TOC") or "Sana.toc"
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end
-- Maße laufen durch Kern/Pixel und liegen auf dem Bildpunktgitter --
-- eine 200 wird dort zu 200,13. Gemessen wird darum mit einer
-- Bildpunktbreite Spiel; die ZAHL bleibt trotzdem die Behauptung, eine
-- Abweichung von 40 fiele weiter auf.
local function nahe(t, ist, soll)
    if type(ist) ~= "number" or math.abs(ist - soll) > 1 then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet etwa " .. tostring(soll))
    end
end

local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.AusToc(WURZEL, TOC)

-- Eine Welt. Die Schalter kommen je Fall dazu.
local function Welt(zusatz)
    local w = {print = function() end, gruppe = 5,
               leben = "GEHEIM", lebenMax = "GEHEIM", name = "GEHEIM",
               klasse = "PRIEST", kraftTyp = 0, kraftToken = "MANA",
               zeiger = {0, 0}, keineVorlagen = KARG}
    for k, v in pairs(zusatz or {}) do w[k] = v end
    return w
end

local function Laden(zusatz)
    local welt = Welt(zusatz)
    local S, u = Stube.Laden(WURZEL, DATEIEN, welt)
    return S, u, welt
end

-- Ein Elternteil, wie eine Seite ihn stellt (SeiteAnlegen setzt
-- _sanaBreite auf F.INHALT_BREITE und _sanaY auf -EINZUG).
local function Seitenfach(F, breite)
    local e = F.roh.Ohne("Frame", nil)
    e._sanaBreite = breite or F.INHALT_BREITE
    e._sanaY = -10
    return e
end

local S, u, welt = Laden()
local F = S.oberflaeche.fenster
local K = S.kern.kann
wahr("0 F fehlt", F ~= nil)
wahr("0 F.Rollfach fehlt", type(F.Rollfach) == "function")
wahr("0 F.RollfachBericht fehlt", type(F.RollfachBericht) == "function")
if fehler > 0 then
    print("rollfach: " .. fehler .. " Fehler")
    os.exit(1)
end

-- K.rollfach fragt nach den GLOBALEN, nicht nach den Vorlagen. Unter
-- KARG=1 fehlen nur die Vorlagen -- also muss es dort WAHR bleiben,
-- und der Rückfall kommt trotzdem. Genau das trennt die beiden
-- Fragen.
pruefe("0 K.rollfach", K.rollfach, true)
local bericht = F.RollfachBericht()
wahr("0 Bericht nennt das Rollsystem nicht",
    (bericht[1] or ""):find("Rollsystem", 1, true) ~= nil)

-------------------------------------------------
-- 1 Die Schnittstelle
-------------------------------------------------
local eltern = Seitenfach(F)
local vorY = eltern._sanaY
local inhalt, halter = F.Rollfach(eltern, 200)
wahr("1 kein inhalt", type(inhalt) == "table")
wahr("1 kein halter", type(halter) == "table")
pruefe("1 halter nicht Kind des Elternteils", halter:GetParent(), eltern)
pruefe("1 inhalt._sanaY nicht 0", inhalt._sanaY, 0)
wahr("1 inhalt._sanaBreite fehlt", type(inhalt._sanaBreite) == "number")
pruefe("1 Nachmessen fehlt", type(halter.Nachmessen), "function")

-- Der Halter hängt im Stapel: die Höhe plus die Stufe (8) rueckt
-- den Merker des Elternteils weiter. Gemessen wird die ZAHL und nicht
-- bloss "es hat sich etwas geändert".
pruefe("1 Halter nicht eingehaengt", eltern._sanaY, vorY - 200 - 8)

-- OHNE höhe darf der Stapel sich NICHT bewegen: dann verankert der
-- Aufrufer selbst.
local eltern2 = Seitenfach(F)
local vorY2 = eltern2._sanaY
local inhalt2, halter2 = F.Rollfach(eltern2)
pruefe("1 Stapel ruecht ohne höhe weiter", eltern2._sanaY, vorY2)
wahr("1 kein inhalt ohne höhe", type(inhalt2) == "table")
-- Der Aufrufer verankert und bemisst ihn selbst.
halter2:SetHeight(150)

-- Die Bausteine landen im INHALT, nicht am Halter.
local r1 = F.Regler(inhalt, "Eins", 0, 10, 1, function() return 3 end, function() end)
local h1 = F.Haken(inhalt, "Zwei", function() return true end, function() end)
pruefe("1 Regler nicht im Inhalt", r1:GetParent(), inhalt)
pruefe("1 Haken nicht im Inhalt", h1:GetParent(), inhalt)
pruefe("1 Bausteine nicht am Inhalt angemeldet", #inhalt._sanaBausteine, 2)
wahr("1 inhalt._sanaY ruecht nicht weiter", inhalt._sanaY < 0)

-- F.Alles(inhalt) frischt sie auf ...
pruefe("1 F.Alles(inhalt) frischt nicht auf", F.Alles(inhalt), 2)
-- ... und F.Alles(ELTERN) greift durch das Rollfach hindurch. Das ist
-- die Behauptung hinter halter._sanaFaecher: eine Seite muss das
-- Rollfach nicht kennen.
pruefe("1 F.Alles(eltern) greift nicht durch", F.Alles(eltern), 3)

-- Nachmessen: die Höhe des Inhalts folgt dem Stapelmerker, und der
-- LETZTE Abstand gehört nicht dazu.
local hoch = halter.Nachmessen()
pruefe("1 Nachmessen gibt keine Zahl", type(hoch), "number")
nahe("1 Inhaltshoehe nicht gesetzt", inhalt:GetHeight(), hoch)
pruefe("1 Nachmessen rechnet die letzte Stufe mit",
    hoch, -inhalt._sanaY - 8)

-------------------------------------------------
-- 2 Die Reihenfolge und .scrollable
-------------------------------------------------
if KARG then
    pruefe("2 karg: Rollfach rollt doch", halter.rollt, false)
else
    pruefe("2 Rollfach rollt nicht", halter.rollt, true)
    local box = halter.rollbox
    local balken = halter.balken
    wahr("2 keine ScrollBox", box ~= nil)
    wahr("2 kein Balken", balken ~= nil)
    -- DIE RAHMENTYPEN. Blizzard legt die ScrollBox als Frame und den
    -- Balken als EventFrame an (Blizzard_Menu/Menu.lua:1750/1752,
    -- retail :1748/1750); MinimalScrollBar.xml:15 ist ein EventFrame.
    pruefe("2 ScrollBox ist kein Frame", box:GetObjectType(), "Frame")
    pruefe("2 Balken ist kein EventFrame", balken:GetObjectType(), "EventFrame")
    pruefe("2 Balken nicht 8 breit", balken:GetWidth(), 8)

    pruefe("2 inhalt.scrollable fehlt", inhalt.scrollable, true)
    -- NACH dem Init hängt der Inhalt im ROLLZIEL und nicht mehr an
    -- der ScrollBox -- das macht ReparentScrollChildren
    -- (ScrollBoxLinearView.lua:262-265).
    pruefe("2 inhalt hängt nicht im Rollziel",
        inhalt:GetParent(), box.ScrollTarget)
    -- UND NICHT MEHR AN DER SCROLLBOX. Ein Umhaengen, das das Kind in
    -- der alten Liste stehen lässt, ist keines: ein zweites SetView
    -- bekäme den Inhalt zweimal zu sehen und rechnete seine Höhe
    -- doppelt. Gemessen wird die ZAHL -- uebrig bleiben genau die drei
    -- Vorlagenkinder DragDelegate, ScrollTarget und Shadows
    -- (ScrollBox.xml:31-43).
    local nochKind = false
    for _, kind in ipairs(box._kinder or {}) do
        if kind == inhalt then nochKind = true end
    end
    wahr("2 inhalt steht noch in den Kindern der ScrollBox", not nochKind)
    pruefe("2 ScrollBox hat nicht nur ihre Vorlagenkinder",
        box:GetNumChildren(), 3)
    -- Und im Rollziel hängt er wirklich.
    local imZiel = false
    for _, kind in ipairs(box.ScrollTarget._kinder or {}) do
        if kind == inhalt then imZiel = true end
    end
    wahr("2 inhalt steht nicht in den Kindern des Rollziels", imZiel)
    local sicht = box:GetView()
    wahr("2 keine Sicht", sicht ~= nil)
    -- GENAU EINER. Die ScrollBox bringt aus ihrer Vorlage drei Kinder
    -- mit (ScrollBox.xml:31-43: DragDelegate, ScrollTarget, Shadows);
    -- keines davon trägt .scrollable, keines darf in die Sicht. Ohne
    -- diese Zahl wäre "der Filter filtert" nicht zu stellen.
    pruefe("2 nicht genau ein Rahmen in der Sicht", #sicht:GetFrames(), 1)
    pruefe("2 falscher Rahmen in der Sicht", sicht:GetFrames()[1], inhalt)
    -- Und die Sicht hat ihn in die Hand genommen: sie verankert ihn
    -- TOPLEFT/TOPRIGHT am Rollziel (ScrollBoxViewUtil.lua:42-45).
    local p1 = select(2, inhalt:GetPoint(1))
    pruefe("2 Sicht verankert den Inhalt nicht am Rollziel",
        p1, box.ScrollTarget)
    -- Die Breite lässt 20 für den Balken frei.
    nahe("2 Inhaltsbreite ohne Balkenfach",
        inhalt._sanaBreite, F.Nutzbreite(eltern) - 20)
end

-------------------------------------------------
-- 3 Die GRENZE: wann kommt der Balken?
--
-- Nicht "irgendwann", sondern an der Kante. Ein Fach von 120, Haken
-- für Haken gefüllt, nach jedem Haken nachgemessen: der Balken muss
-- GENAU dann erscheinen, wenn die Inhaltshoehe die 120 uebersteigt.
-- Gemessen wird also der Umschlagpunkt und nicht die Zugehoerigkeit --
-- "der Balken ist da" wäre auch wahr, wenn er immer da wäre.
-------------------------------------------------
do
    local e = Seitenfach(F)
    local SICHT = 120
    local i, hl = F.Rollfach(e, SICHT)
    -- Ein LEERES Fach misst 1 und nicht 0: ein Rahmen ohne Rechteck
    -- ist genau das, wovor Blizzards eigene XML warnt
    -- (ScrollBox.xml:34).
    pruefe("3 leeres Fach misst nicht 1", hl.Nachmessen(), 1)
    if not KARG then
        pruefe("3 Balken schon im leeren Fach", hl.balken:IsShown(), false)
    end
    local kanteGemessen, kanteBalken
    for n = 1, 8 do
        F.Haken(i, "H" .. n, function() return false end, function() end)
        local h = hl.Nachmessen()
        if not kanteGemessen and h > SICHT then kanteGemessen = n end
        if not KARG and not kanteBalken and hl.balken:IsShown() then
            kanteBalken = n
        end
    end
    wahr("3 Inhalt wird nie höher als die Sicht", kanteGemessen ~= nil)
    if KARG then
        -- Ohne Rollsystem gibt es keinen Balken, aber der Halter MUSS
        -- abschneiden -- sonst läuft der Inhalt über das Fenster.
        local geschnitten = false
        for _, ruf in ipairs(hl._rufe or {}) do
            if ruf.name == "SetClipsChildren" and ruf[1] == true then
                geschnitten = true
            end
        end
        wahr("3 karg: Halter schneidet nicht ab", geschnitten)
    else
        pruefe("3 Balken kommt nicht an der Kante", kanteBalken, kanteGemessen)
        -- Und die Ausdehnung der Sicht ist WIRKLICH gerechnet: ohne
        -- das immediately in FullUpdate bliebe sie auf 0 stehen.
        pruefe("3 Ausdehnung nicht nachgerechnet",
            hl.rollbox:GetDerivedExtent(), i:GetHeight())
        pruefe("3 Sichthoehe nicht vom Halter",
            hl.rollbox:GetVisibleExtent(), SICHT)
    end
end

-------------------------------------------------
-- 3b Dieselbe Grenze, aber OHNE höhe
--
-- Der Aufrufer verankert und bemisst den Halter selbst. Dann kennt
-- F.Rollfach die Sichthoehe beim Bauen NICHT -- sie muss bei jedem
-- Nachmessen vom Halter kommen. Ohne diesen Fall wäre das nicht zu
-- messen: mit höhe trägt die ScrollBox ihre Höhe schon vom Bauen
-- her, und ein Nachmessen, das sie nie stellt, wäre trotzdem grün.
-------------------------------------------------
if not KARG then
    local e = Seitenfach(F)
    local i, hl = F.Rollfach(e)
    local SICHT = 150
    hl:SetHeight(SICHT)
    hl.Nachmessen()
    pruefe("3b Sichthoehe nicht vom Halter übernommen",
        hl.rollbox:GetVisibleExtent(), SICHT)
    pruefe("3b Balken schon im leeren Fach", hl.balken:IsShown(), false)
    local kanteGemessen, kanteBalken
    for n = 1, 8 do
        F.Haken(i, "H" .. n, function() return false end, function() end)
        local h = hl.Nachmessen()
        if not kanteGemessen and h > SICHT then kanteGemessen = n end
        if not kanteBalken and hl.balken:IsShown() then kanteBalken = n end
    end
    wahr("3b Inhalt wird nie höher als die Sicht", kanteGemessen ~= nil)
    pruefe("3b Balken kommt nicht an der Kante", kanteBalken, kanteGemessen)
    -- UND DER HALTER DARF DIE HÖHE SPAETER AENDERN: dann folgt die
    -- ScrollBox beim nächsten Nachmessen.
    hl:SetHeight(1000)
    hl.Nachmessen()
    pruefe("3b Sichthoehe folgt dem Halter nicht",
        hl.rollbox:GetVisibleExtent(), 1000)
    pruefe("3b Balken bleibt im zu großen Fach stehen",
        hl.balken:IsShown(), false)
end

-------------------------------------------------
-- 4 Der Rückfall, auf jedem Weg, der ihn erreicht
-------------------------------------------------
local function Rueckfallfall(marke, zusatz, kannSoll)
    local S2 = Laden(zusatz)
    local F2 = S2.oberflaeche.fenster
    pruefe(marke .. ": K.rollfach", S2.kern.kann.rollfach, kannSoll)
    local e = Seitenfach(F2)
    local i, hl = F2.Rollfach(e, 100)
    wahr(marke .. ": kein inhalt", type(i) == "table")
    pruefe(marke .. ": rollt doch", hl.rollt, false)
    pruefe(marke .. ": inhalt nicht am Halter", i:GetParent(), hl)
    -- Die ganze Breite, weil kein Balken Platz braucht.
    --
    -- nahe UND NICHT pruefe, wie neun Zeilen weiter oben auch: eine
    -- Breite läuft durch P.Breite und damit durch die Rundung auf
    -- ganze Bildpunkte -- heraus kommt eine Fliesskommazahl. Bis
    -- 0.33.0 ging der exakte Vergleich durch, weil die damalige
    -- Inhaltsbreite zufällig glatt aufging; mit der breiteren
    -- Fassung tut sie es nicht mehr. Der Vergleich war die ganze Zeit
    -- zu streng, es ist nur nie aufgefallen.
    nahe(marke .. ": Breite", i._sanaBreite, F2.Nutzbreite(e))
    local geschnitten = false
    for _, ruf in ipairs(hl._rufe or {}) do
        if ruf.name == "SetClipsChildren" and ruf[1] == true then
            geschnitten = true
        end
    end
    wahr(marke .. ": Halter schneidet nicht ab", geschnitten)
    -- Und der Baukasten muss darin genauso arbeiten.
    F2.Haken(i, "A", function() return true end, function() end)
    local h = hl.Nachmessen()
    wahr(marke .. ": Nachmessen gibt keine Höhe", type(h) == "number" and h > 0)
    pruefe(marke .. ": F.Alles greift nicht", F2.Alles(i), 1)
    local b = F2.RollfachBericht()
    wahr(marke .. ": Bericht nennt den Weg nicht",
        (b[2] or ""):find("mit Rollbalken: 0", 1, true) ~= nil)
    -- KEIN HALB GEBAUTES TEIL BLEIBT STEHEN. Fehlt nur EINE der beiden
    -- Vorlagen, ist die andere schon gebaut -- ein sichtbarer
    -- Rollbalken ohne Kasten wäre ein Streifen mitten auf der Seite.
    -- Gezaehlt wird, nicht nur gefragt: "keiner ist sichtbar" ist auch
    -- wahr, wenn gar keiner gebaut wurde.
    local offen = 0
    for _, f in ipairs((Stube.welt or {}).rahmen or {}) do
        if (f._vorlage == "WowScrollBox" or f._vorlage == "MinimalScrollBar")
            and f:IsShown() then
            offen = offen + 1
        end
    end
    pruefe(marke .. ": ein halb gebautes Rollteil bleibt sichtbar", offen, 0)
    return S2
end

-- Gar kein Rollsystem.
Rueckfallfall("4 ohne Rollsystem", {ohneRollfach = true}, false)
-- Die drei Riegel in K.rollfach, jeder für sich.
Rueckfallfall("4a ohne ScrollUtil", {ohneRollfach = {ScrollUtil = true}}, false)
Rueckfallfall("4b ohne Init", {ohneRollfach = {InitScrollBoxWithScrollBar = true}},
    false)
Rueckfallfall("4c ohne Sicht",
    {ohneRollfach = {CreateScrollBoxLinearView = true}}, false)
-- Die Vorlagen fehlen EINZELN. K.rollfach bleibt wahr -- es fragt nach
-- den Globalen --, der Rückfall kommt aus dem Versuch.
if not KARG then
    Rueckfallfall("4d ohne WowScrollBox",
        {ohneVorlage = {WowScrollBox = true}}, true)
    Rueckfallfall("4e ohne MinimalScrollBar",
        {ohneVorlage = {MinimalScrollBar = true}}, true)
    -- Ein Client, auf dem der Aufbau WIRFT. Dann ist schon etwas
    -- gebaut, und es muss wieder weg sein -- ein halb gebautes
    -- Rollfach wäre ein Inhalt, den niemand mehr sieht.
    local S3 = Rueckfallfall("4f Aufbau wirft", {rollfachWirft = true}, true)
    local offen = 0
    for _, f in ipairs((Stube.welt or {}).rahmen or {}) do
        if f._vorlage == "WowScrollBox" and f:IsShown() then offen = offen + 1 end
    end
    pruefe("4f halb gebaute ScrollBox bleibt sichtbar", offen, 0)
end

-------------------------------------------------
-- 5 Gesperrte Menueeintraege (e.aus)
-------------------------------------------------
do
    local e = Seitenfach(F)
    local wert = "a"
    -- MIT UND OHNE SYMBOL. AuswahlBauen hat ZWEI Zweige: ein Eintrag
    -- mit Symbol wird ein CreateButton, einer ohne ein CreateRadio
    -- (ein Punkt und ein Symbol an derselben Stelle wären eines zu
    -- viel). Ein gesperrter Eintrag muss in BEIDEN gesperrt werden --
    -- sonst lernt nur einer der Zweige es.
    local eintraege = {
        {kopf = "Gruppe"},
        {wert = "a", text = "Alpha"},
        {wert = "b", text = "Beta", aus = true},
        {wert = "c", text = "Gamma"},
        {wert = "d", text = "Delta", symbol = 123},
        {wert = "e", text = "Epsilon", symbol = 124, aus = true},
    }
    local hl = F.Liste(e, "Was", function() return eintraege end,
        function() return wert end, function(w) wert = w end)
    local liste = hl.liste
    wahr("5 keine Liste", liste ~= nil)

    -- NICHT "liste.Aufbau ~= nil" fragen: Aufbau liegt im echt-Teil
    -- der Attrappe und gibt es damit auf JEDEM Rahmen, auch auf dem
    -- Rückfallknopf -- dort nur leer. Der Unterscheider ist
    -- sanaMenue, das AuswahlBauen allein am echten Menüknopf setzt.
    --
    -- BIS 0.76.2 STAND HIER "liste.sanaVorlage" -- ein Feld, das seit
    -- dem Umbau auf MenuUtil (0.35.0) niemand mehr setzt. Der ganze
    -- Block darunter lief damit in KEINER Variante und war gruen.
    -- Gefunden beim Bau der Texturmuster (0.77.0).
    if type(liste.sanaMenue) == "function" then
        local aufbau = liste:Aufbau()
        local gefunden, gesperrt, offen = 0, 0, 0
        for _, el in ipairs(aufbau) do
            if el.art == "eintrag" then
                gefunden = gefunden + 1
                if el.gesperrt then gesperrt = gesperrt + 1 else offen = offen + 1 end
            end
        end
        -- ALLE DREI stehen im Menü: ein gesperrter Eintrag wird
        -- gesperrt und nicht weggelassen.
        pruefe("5 nicht alle Einträge im Menü", gefunden, 5)
        pruefe("5 nicht genau zwei gesperrt", gesperrt, 2)
        pruefe("5 die anderen nicht offen", offen, 3)
        -- UND ZWAR DIE RICHTIGEN, je Zweig einer: "b" ist ein
        -- Auswahlpunkt (CreateRadio), "e" ein Knopf (CreateButton).
        local sorten = {}
        for _, el in ipairs(aufbau) do
            if el.art == "eintrag" then
                sorten[el.wert] = el.sorte
                local sollGesperrt = (el.wert == "b" or el.wert == "e")
                pruefe("5 Sperrung falsch bei " .. tostring(el.wert),
                    el.gesperrt and true or false, sollGesperrt)
            end
        end
        pruefe("5 b ist kein Auswahlpunkt", sorten["b"], "punkt")
        pruefe("5 e ist kein Knopf", sorten["e"], "knopf")
        -- Ein Klick auf den gesperrten Eintrag schreibt NICHT.
        local ok, grund = liste:Klicken("b")
        pruefe("5 gesperrter Eintrag nimmt den Klick an", ok, false)
        pruefe("5 Grund fehlt", grund, "gesperrt")
        pruefe("5 gesperrter Eintrag hat geschrieben", wert, "a")
        -- Dasselbe im Knopfzweig.
        local ok2, grund2 = liste:Klicken("e")
        pruefe("5 gesperrter Knopf nimmt den Klick an", ok2, false)
        pruefe("5 Grund fehlt (Knopf)", grund2, "gesperrt")
        pruefe("5 gesperrter Knopf hat geschrieben", wert, "a")
        -- Ein offener Eintrag schreibt weiter, in beiden Zweigen.
        pruefe("5 offener Eintrag nimmt den Klick nicht an",
            liste:Klicken("c"), true)
        pruefe("5 offener Eintrag hat nicht geschrieben", wert, "c")
        pruefe("5 offener Knopf nimmt den Klick nicht an",
            liste:Klicken("d"), true)
        pruefe("5 offener Knopf hat nicht geschrieben", wert, "d")
        -- Und der Text des gesperrten Wertes ist weiter zu sehen,
        -- wenn er der gespeicherte ist: sonst stuende dort "--".
        wert = "b"
        hl.Auffrischen()
        pruefe("5 gesperrter Wert zeigt sich nicht", liste._text, "Beta")
    end
    -- Kein else: den Weg ohne Vorlage prüft 5c weiter unten, und zwar
    -- in JEDER Variante und nicht nur unter KARG=1.
end

-- DER DURCHSCHALTER, wenn das MENUESYSTEM fehlt.
--
-- SEIT 0.35.0 HAENGT ER NICHT MEHR AN DEN VORLAGEN: die Auswahlliste
-- baut ihren Knopf selbst und öffnet Blizzards Menü über
-- MenuUtil.CreateContextMenu. Ein Client ohne Dropdown-Vorlage
-- bekommt also das volle Menü -- der Rückfall greift erst, wenn es
-- MenuUtil gar nicht gibt.
--
-- Die eigene Welt bleibt nötig: ohne sie wäre der Zweig in KEINER
-- Variante zu erreichen, auch nicht unter KARG=1 (das nimmt nur die
-- Vorlagen weg, nicht die Globalen).
do
    local S2, u2 = Laden({ohneGlobal = {MenuUtil = true}})
    local F2 = S2.oberflaeche.fenster
    local e = Seitenfach(F2)
    local wert = "a"
    local eintraege = {
        {wert = "a", text = "Alpha"},
        {wert = "b", text = "Beta", aus = true},
        {wert = "c", text = "Gamma"},
    }
    local hl = F2.Liste(e, "Was", function() return eintraege end,
        function() return wert end, function(w) wert = w end)
    local knopf = hl.liste
    -- ERST DAS INSTRUMENT BELEGEN: gibt es MenuUtil in dieser Welt
    -- doch, schaltet der Knopf nicht durch, sondern öffnet ein
    -- Menü -- und die vier Schritte unten wären allesamt stumm.
    -- ERST DAS INSTRUMENT BELEGEN: gibt es MenuUtil in dieser Welt
    -- doch, schaltet der Knopf nicht durch, sondern öffnet ein
    -- Menü -- und die vier Schritte unten wären allesamt stumm.
    -- Gefragt wird die UMGEBUNG der Attrappe, nicht die des Laufs:
    -- hier oben ist MenuUtil ohnehin nil, die Zeile bewiese nichts.
    pruefe("5c MenuUtil ist in dieser Welt doch da", u2.MenuUtil, nil)
    wahr("5c kein Rückfallknopf", knopf._skripte ~= nil
        and knopf._skripte.OnClick ~= nil)
    -- Drei Einträge, einer gesperrt: der Knopf geht zwischen den
    -- beiden OFFENEN hin und her. Jeder Schritt wird gemessen -- "er
    -- landet nie auf b" allein wäre auch wahr, wenn er gar nicht
    -- weiterschaltete.
    local folge = {}
    for _ = 1, 4 do
        knopf._skripte.OnClick(knopf)
        folge[#folge + 1] = wert
    end
    pruefe("5c Schritt 1", folge[1], "c")
    pruefe("5c Schritt 2", folge[2], "a")
    pruefe("5c Schritt 3", folge[3], "c")
    pruefe("5c Schritt 4", folge[4], "a")
    -- Und der Text eines gesperrten Wertes ist auch hier zu sehen.
    wert = "b"
    hl.Auffrischen()
    pruefe("5c gesperrter Wert zeigt sich nicht", knopf._text, "Beta")
end

-- Ein Client OHNE SetEnabled zeigt seine Einträge trotzdem -- das ist
-- der Grund für W.Gelingt und nicht einen rohen Aufruf.
do
    local S2 = Laden({ohneMethode = {SetEnabled = true}})
    local F2 = S2.oberflaeche.fenster
    local e = Seitenfach(F2)
    local eintraege = {
        {wert = "a", text = "Alpha"},
        {wert = "b", text = "Beta", aus = true},
    }
    local hl = F2.Liste(e, "Was", function() return eintraege end,
        function() return "a" end, function() end)
    local liste = hl.liste
    if type(liste.sanaMenue) == "function" then
        local gefunden, gesperrt = 0, 0
        for _, el in ipairs(liste:Aufbau()) do
            if el.art == "eintrag" then
                gefunden = gefunden + 1
                if el.gesperrt then gesperrt = gesperrt + 1 end
            end
        end
        pruefe("5b ohne SetEnabled fehlen Einträge", gefunden, 2)
        pruefe("5b ohne SetEnabled wird doch gesperrt", gesperrt, 0)
    end
end

-------------------------------------------------
-- 6 Die uebernommenen Blizzard-Maße, an ihrer KANTE
--
-- Je Maß zwei Messungen: auf einer BREITEN Zeile muss Blizzards Zahl
-- binden, in einem SCHMALEN Fach die Zeilenbreite. Eine einzelne
-- Messung wäre auch wahr, wenn der Deckel gar nicht da ist.
-------------------------------------------------
do
    -- GEMESSEN UND NICHT ABGESCHRIEBEN: bis 0.33.0 stand hier die 576
    -- (Inhaltsbreite 596 minus Einzug). Als die Inhaltsbreite in
    -- 0.34.0 wuchs, war die Zahl falsch -- und sie sagt ohnehin
    -- nichts über das, was dieser Abschnitt prüft. Was er prüft,
    -- steht darunter: auf einer BREITEN Zeile bindet Blizzards Maß,
    -- in einem SCHMALEN Fach die Zeilenbreite.
    local breit = Seitenfach(F)
    local schmal = Seitenfach(F, 160)           -- Nutzbreite 140
    nahe("6 Nutzbreite breit", F.Nutzbreite(breit),
        F.INHALT_BREITE - (F.Nutzbreite(schmal) and 20 or 20))
    pruefe("6 Nutzbreite schmal", F.Nutzbreite(schmal), 140)

    -- Knopf: 200 (Blizzard_SettingControls.lua:924)
    local k1 = F.Knopf(breit, "Weit", function() end)
    local k2 = F.Knopf(schmal, "Eng", function() end)
    nahe("6 Knopf nicht auf Blizzards 200", k1.knopf:GetWidth(), 200)
    nahe("6 Knopf im schmalen Fach nicht auf der Zeile",
        k2.knopf:GetWidth(), 140)

    -- Regler: 250 (Blizzard_SettingControls.lua:695). SEIT 0.35.0
    -- nimmt er im schmalen Fach die GANZE Zeile: die Stepperknoepfe
    -- der alten Vorlage, für die 20 Einheiten abgezogen waren, gibt
    -- es nicht mehr.
    local r1 = F.Regler(breit, "Weit", 0, 10, 1, function() return 1 end,
        function() end)
    local r2 = F.Regler(schmal, "Eng", 0, 10, 1, function() return 1 end,
        function() end)
    if r1.regler then
        nahe("6 Regler nicht auf Blizzards 250", r1.regler:GetWidth(), 250)
        nahe("6 Regler im schmalen Fach nicht auf der Zeile",
            r2.regler:GetWidth(), 140)
    end

    -- Auswahlliste: 220 (Blizzard_SettingControls.lua:818)
    local e1 = {{wert = "a", text = "Alpha"}}
    local l1 = F.Liste(breit, "Weit", function() return e1 end,
        function() return "a" end, function() end)
    local l2 = F.Liste(schmal, "Eng", function() return e1 end,
        function() return "a" end, function() end)
    nahe("6 Liste nicht auf Blizzards 220", l1.liste:GetWidth(), 220)
    -- 140 * 0.45 = 63, also der Mindestwert 80 für die Marke; der
    -- Rest ist die Mindestbreite 90 der Liste.
    nahe("6 Liste im schmalen Fach nicht auf der Zeile",
        l2.liste:GetWidth(), 90)

    -- Die Kopfschrift (SettingsListSectionHeaderTemplate,
    -- Blizzard_SettingControls.xml:12).
    local u1 = F.Ueberschrift(breit, "Kopf")
    local gesetzt = nil
    for _, ruf in ipairs(u1.text._rufe or {}) do
        if ruf.name == "SetFontObject" then gesetzt = ruf[1] end
    end
    local name = type(gesetzt) == "table" and gesetzt._name or gesetzt
    pruefe("6 Kopfschrift nicht Blizzards", name, "GameFontHighlightLarge")
end

if fehler > 0 then
    print("rollfach: " .. fehler .. " Fehler")
    os.exit(1)
end
print("rollfach_dry: alles gut")
