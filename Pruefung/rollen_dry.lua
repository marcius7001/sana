--[[
Trockenlauf: DIE GRUPPE NACH ROLLEN SORTIEREN (0.19.0).

Verlangt war: die Gruppe nach Rollen ordnen, mit auswaehlbarer
Reihenfolge; die Bedienung drei Rollensymbole, per Linksziehen
umzuordnen (keine Auswahlliste); innerhalb derselben Rolle die
GRUPPENREIHENFOLGE behalten; kein MAINTANK/MAINASSIST; im Schlachtzug
UND in der Gruppe.

Was HIER steht:

  * die Vorgaben, gemessen gegen Auffüllen auf einer LEEREN Datenbank
    (Regel 11) -- "aus" steht ausdrücklich da und ist nicht nil;
  * EIMER statt Vergleichsfunktion: in Rahmen/Gruppe.lua steht kein
    table.sort, und die Reihenfolge innerhalb einer Rolle ist die
    Gruppenreihenfolge -- gemessen an neun Mitgliedern;
  * die gewählte Folge wirkt wirklich: DREI verschiedene Folgen auf
    derselben Gruppe, drei verschiedene Ergebnisse;
  * NONE landet HINTEN, in Gruppenreihenfolge -- und dasselbe gilt,
    wenn die API gar nichts liefert;
  * EIN unlesbarer Wert sortiert GAR NICHT, und die Probe trifft den
    gemeinten Gegenstand: dieselbe Welt OHNE den Geheimwert sortiert;
  * im Fuenfer steht der Spieler nicht mehr zwangsläufig vorn;
  * eine kaputte gespeicherte Folge wird geheilt -- fehlend, doppelt,
    fremd, mit Loch, mit ueberzaehligen Schluesseln -- und es fällt
    KEIN Mitglied aus der Sortierung;
  * PLAYER_ROLES_ASSIGNED kommt an und sortiert um, ohne dass sich die
    Gruppe geändert hat;
  * im Kampf wird NICHT umsortiert, danach schon;
  * das Zieh-Widget schreibt beim Ziehen wirklich die neue Folge --
    mit und ohne Skalierung, mit Atlas und mit Buchstabenrueckfall.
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

local function Welt(zusatz)
    local w = {print = function() end, gruppe = 0, leben = 70, lebenMax = 100,
               name = "Nolaf", klasse = "PRIEST", kraftTyp = 0,
               kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
               keineAuren = os.getenv("KEINEAUREN") == "1",
               keinCreateFont = os.getenv("OHNEFONT") == "1",
               schriftLeer = os.getenv("LEERFONT") == "1"}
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
    print("rollen_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

Feuern(welt, "PLAYER_LOGIN")

local Sp = S.kern.speicher
local G = S.rahmen.gruppe
local F = S.oberflaeche and S.oberflaeche.fenster

wahr("0 S.rahmen.gruppe fehlt", type(G) == "table")
wahr("0 G.Rollenfolge fehlt", type(G.Rollenfolge) == "function")
wahr("0 G.RollenAn fehlt", type(G.RollenAn) == "function")
wahr("0 G.RollenStellen fehlt", type(G.RollenStellen) == "function")
wahr("0 G.FolgeStellen fehlt", type(G.FolgeStellen) == "function")

local function Namen(t) return table.concat(t, ",") end
local function Folge() return Namen(G.Rollenfolge()) end
local function e() return Sp.Teil("gruppe") end

-------------------------------------------------
-- 1. DIE VORGABEN -- GEGEN EINE LEERE DATENBANK
--
-- Regel 11: gemessen wird nicht, was ein Knopf gerade liest, sondern
-- was Auffüllen auf einer LEEREN Datenbank anlegt. Sonst deckte ein
-- Rückfall in Rahmen/Gruppe.lua eine fehlende Vorgabezeile zu und
-- jeder Lauf blieb grün.
--
-- UND DER SCHLUESSEL MUSS DA SEIN, nicht nur falsch sein: Auffüllen
-- zieht nur FEHLENDE Schlüssel nach, einen auf false nicht. Steht
-- "nachRollen" gar nicht in den Vorgaben, kommt eine abgeschaltete
-- Sortierung bei jedem Anmelden zurück (Regel 9) -- und genau das
-- wäre mit einem blossen "ist es false?" nicht zu unterscheiden,
-- weil nil und false sich gleich anfuehlen.
-------------------------------------------------
do
    local leer = {}
    Sp.Auffuellen(leer, {})     -- nur damit der Aufruf belegt ist
    local alt = u._G.SanaDB
    u._G.SanaDB = {}
    Sp.db = nil
    local db = Sp.Laden()
    local gr = db["gruppe"]
    wahr("1 kein Abschnitt gruppe", type(gr) == "table")
    if type(gr) == "table" then
        pruefe("1 nachRollen steht nicht AUSDRUECKLICH da",
            type(gr["nachRollen"]), "boolean")
        pruefe("1 die Vorgabe ist nicht AUS", gr["nachRollen"], false)
        wahr("1 rollenFolge fehlt", type(gr["rollenFolge"]) == "table")
        pruefe("1 die Vorgabefolge ist nicht Tank/Heiler/Schaden",
            Namen(gr["rollenFolge"] or {}), "TANK,HEALER,DAMAGER")
    end
    -- MAINTANK und MAINASSIST stehen NICHT drin. Der Nutzer hat sie
    -- ausdrücklich nicht gewollt; ohne diese Probe käme sie beim
    -- nächsten "wir nehmen Blizzards Wertung" still wieder herein.
    pruefe("1 G.ROLLEN sind nicht genau drei", #G.ROLLEN, 3)
    pruefe("1 G.ROLLEN in der falschen Reihenfolge", Namen(G.ROLLEN),
        "TANK,HEALER,DAMAGER")
    u._G.SanaDB = alt
    Sp.db = alt
end

-------------------------------------------------
-- 2. AUS HEISST UNVERAENDERT
-------------------------------------------------
do
    G.RollenStellen(false)
    welt.rollen = {["raid1"] = "DAMAGER", ["raid2"] = "TANK",
                   ["raid3"] = "HEALER"}
    welt.gruppe, welt.schlachtzug = 3, true
    pruefe("2 aus, trotzdem sortiert", Namen(G.Charaktere()),
        "raid1,raid2,raid3")
    welt.gruppe, welt.schlachtzug = 5, false
    pruefe("2 aus, Fuenfer trotzdem sortiert", Namen(G.Charaktere()),
        "player,party1,party2,party3,party4")
end

-------------------------------------------------
-- 3. EIMER UND STABILITAET
--
-- Neun Mitglieder, Rollen im Muster T,H,D,T,H,D,T,H,D. Bei
-- Tank/Heiler/Schaden muss daraus
--   raid1,raid4,raid7 | raid2,raid5,raid8 | raid3,raid6,raid9
-- werden: die Rollen in der gewählten Folge, INNERHALB jeder Rolle
-- die Gruppenreihenfolge.
--
-- DAS IST DIE PROBE AUF DIE STABILITAET, und sie ist scharf: neun
-- Mitglieder, drei je Eimer, und jede der 3! Vertauschungen innerhalb
-- eines Eimers fällt auf. Eine Sortierung mit table.sort und einer
-- Vergleichsfunktion "Rolle gegen Rolle" wäre hier nicht
-- vorhersagbar -- table.sort ist in Lua nicht stabil, und bei neun
-- Elementen greift der Quicksort-Zweig.
-------------------------------------------------
local MUSTER = {"TANK", "HEALER", "DAMAGER"}
local function NeunStellen()
    welt.rollen = {}
    for i = 1, 9 do
        welt.rollen["raid" .. i] = MUSTER[((i - 1) % 3) + 1]
    end
    welt.gruppe, welt.schlachtzug = 9, true
end

do
    NeunStellen()
    G.RollenStellen(true)
    G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
    pruefe("3 Tank/Heiler/Schaden", Namen(G.Charaktere()),
        "raid1,raid4,raid7,raid2,raid5,raid8,raid3,raid6,raid9")
end

-------------------------------------------------
-- 4. DIE GEWAEHLTE FOLGE WIRKT WIRKLICH
--
-- Drei verschiedene Folgen auf DERSELBEN Gruppe, drei verschiedene
-- Ergebnisse. Mit nur einer Folge wäre die Probe oben auch wahr,
-- wenn die Folge gar nicht gelesen würde und die Reihenfolge fest
-- verdrahtet wäre.
-------------------------------------------------
do
    NeunStellen()
    G.FolgeStellen({"DAMAGER", "TANK", "HEALER"})
    pruefe("4 Schaden/Tank/Heiler", Namen(G.Charaktere()),
        "raid3,raid6,raid9,raid1,raid4,raid7,raid2,raid5,raid8")
    pruefe("4 die Folge steht nicht in der Datenbank", Folge(),
        "DAMAGER,TANK,HEALER")

    G.FolgeStellen({"HEALER", "DAMAGER", "TANK"})
    pruefe("4 Heiler/Schaden/Tank", Namen(G.Charaktere()),
        "raid2,raid5,raid8,raid3,raid6,raid9,raid1,raid4,raid7")

    G.FolgeStellen({"TANK", "DAMAGER", "HEALER"})
    pruefe("4 Tank/Schaden/Heiler", Namen(G.Charaktere()),
        "raid1,raid4,raid7,raid3,raid6,raid9,raid2,raid5,raid8")
end

-------------------------------------------------
-- 5. KEINE ROLLE KOMMT HINTEN, IN GRUPPENREIHENFOLGE
--
-- Zwei Fälle in EINER Gruppe, und sie sind nicht derselbe:
--   raid2 bekommt die Zeichenkette "NONE" -- so antwortet das Spiel
--     einem Mitglied ohne Zuweisung;
--   raid4 bekommt gar nichts (die Attrappe liefert nil) -- so
--     antwortet ein Client, der die Frage nicht beantwortet.
-- Beide gehören in denselben Eimer, und zwar in
-- GRUPPENREIHENFOLGE: raid2 vor raid4.
-------------------------------------------------
do
    welt.gruppe, welt.schlachtzug = 5, true
    welt.rollen = {["raid1"] = "HEALER", ["raid2"] = "NONE",
                   ["raid3"] = "TANK", ["raid4"] = false,
                   ["raid5"] = "HEALER"}
    -- false heißt in der Karte "da, aber kein Wert" -- die Attrappe
    -- gibt ihn durch, und Sana sieht einen Wert, der keine der drei
    -- Rollen ist. nil liesse die Karte auf welt.rolle zurueckfallen.
    G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
    pruefe("5 NONE landet nicht hinten", Namen(G.Charaktere()),
        "raid3,raid1,raid5,raid2,raid4")

    -- UND WENN NIEMAND EINE ROLLE HAT, ist das Ergebnis Zeichen für
    -- Zeichen die Eingangsliste. Es braucht dafür keinen eigenen
    -- Zweig, und genau das soll hier festgehalten sein.
    welt.rollen = {}
    welt.rolle = "NONE"
    pruefe("5 ohne jede Rolle umgestellt", Namen(G.Charaktere()),
        "raid1,raid2,raid3,raid4,raid5")
    welt.rolle = nil
end

-------------------------------------------------
-- 6. EIN UNLESBARER WERT SORTIERT GAR NICHT
--
-- Belegt kommt er bei Gruppenmitgliedern nicht vor
-- (SecretWhenUnitIdentityRestricted gilt NICHT in der Gruppe,
-- SecretPredicatesDocumentation.lua:125-128) -- W.Lesbar steht
-- trotzdem davor, und dann gilt alles oder nichts.
--
-- DIE PROBE TRIFFT DEN GEMEINTEN GEGENSTAND: dieselbe Welt OHNE den
-- Geheimwert sortiert sehr wohl. Ohne diese Gegenrichtung wäre die
-- Behauptung auch wahr, wenn überhaupt nicht sortiert würde.
-------------------------------------------------
do
    welt.gruppe, welt.schlachtzug = 5, true
    welt.rollen = {["raid1"] = "DAMAGER", ["raid2"] = "TANK",
                   ["raid3"] = "HEALER", ["raid4"] = "TANK",
                   ["raid5"] = "DAMAGER"}
    G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
    welt.rollenGeheim = nil
    pruefe("6 die Gegenrichtung sortiert nicht", Namen(G.Charaktere()),
        "raid2,raid4,raid3,raid1,raid5")

    -- EINER von fünf ist unlesbar -- und zwar der DRITTE, also nach
    -- dem ersten gelungenen Nachschlagen. Ein Ausstieg, der erst nach
    -- dem Bauen greift, fällt damit auf.
    welt.rollenGeheim = {["raid3"] = true}
    pruefe("6 ein unlesbarer Wert sortiert trotzdem",
        Namen(G.Charaktere()), "raid1,raid2,raid3,raid4,raid5")

    -- Auch der ERSTE: dann ist noch kein Eimer gefüllt.
    welt.rollenGeheim = {["raid1"] = true}
    pruefe("6 der erste unlesbare Wert sortiert trotzdem",
        Namen(G.Charaktere()), "raid1,raid2,raid3,raid4,raid5")

    -- Und bei GEHEIMER IDENTITAET -- derselbe Weg, anderer Schalter.
    welt.rollenGeheim = nil
    welt.identitaetGeheim = {["raid5"] = true}
    pruefe("6 geheime Identität sortiert trotzdem",
        Namen(G.Charaktere()), "raid1,raid2,raid3,raid4,raid5")
    welt.identitaetGeheim = nil
end

-------------------------------------------------
-- 7. IM FUENFER STEHT DER SPIELER NICHT MEHR VORN
--
-- Das hat der Nutzer ausdrücklich so gewollt ("auch im 5er; dort
-- steht der Spieler dann nicht mehr zwangsläufig vorn").
-------------------------------------------------
do
    welt.gruppe, welt.schlachtzug = 5, false
    welt.rollen = {["player"] = "DAMAGER", ["party1"] = "TANK",
                   ["party2"] = "HEALER", ["party3"] = "DAMAGER",
                   ["party4"] = "HEALER"}
    G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
    pruefe("7 im Fuenfer nicht sortiert", Namen(G.Charaktere()),
        "party1,party2,party4,player,party3")
    local liste = G.Charaktere()
    wahr("7 der Spieler steht noch vorn", liste[1] ~= "player")
end

-------------------------------------------------
-- 8. EINE KAPUTTE GESPEICHERTE FOLGE WIRD GEHEILT
--
-- Jeder Fall in seiner EIGENEN Hülle: ein Loch in einer Liste bricht
-- ipairs ab, und vier von sechs Fällen würden nie geprüft.
--
-- UND DIE EIGENTLICHE SACHE: nach dem Heilen fällt KEIN Mitglied aus
-- der Sortierung. Darum wird zu jedem Fall die LAENGE der sortierten
-- Liste gegen die der Gruppe gemessen -- eine Folge mit doppeltem
-- HEALER und fehlendem TANK liesse jeden Tank in den NONE-Eimer
-- rutschen, und das sieht im Spiel aus wie eine halb sortierte
-- Gruppe.
-------------------------------------------------
do
    welt.gruppe, welt.schlachtzug = 6, true
    welt.rollen = {["raid1"] = "TANK", ["raid2"] = "HEALER",
                   ["raid3"] = "DAMAGER", ["raid4"] = "TANK",
                   ["raid5"] = "HEALER", ["raid6"] = "DAMAGER"}

    local FAELLE = {
        {name = "fehlend", roh = {"HEALER"},
         heil = "HEALER,TANK,DAMAGER"},
        {name = "doppelt", roh = {"TANK", "TANK", "HEALER"},
         heil = "TANK,HEALER,DAMAGER"},
        {name = "fremd (MAINTANK)", roh = {"MAINTANK", "HEALER", "TANK"},
         heil = "HEALER,TANK,DAMAGER"},
        {name = "mit Loch", roh = {nil, "DAMAGER", "TANK"},
         heil = "DAMAGER,TANK,HEALER"},
        {name = "leer", roh = {},
         heil = "TANK,HEALER,DAMAGER"},
        {name = "keine Zeichenketten", roh = {1, {}, "TANK"},
         heil = "TANK,HEALER,DAMAGER"},
        {name = "alles NONE", roh = {"NONE", "NONE", "NONE"},
         heil = "TANK,HEALER,DAMAGER"},
    }

    for _, fall in ipairs(FAELLE) do
        e()["rollenFolge"] = fall.roh
        pruefe("8 " .. fall.name .. " nicht geheilt", Folge(), fall.heil)
        -- IN DER TABELLE SELBST geheilt: ein zweites Lesen findet sie
        -- schon heil vor, und der nächste Start liest die heile
        -- Folge. G.Heilen sagt es: beim zweiten Lauf ändert es
        -- nichts mehr.
        pruefe("8 " .. fall.name .. " ist nach dem Heilen nicht heil",
            G.Heilen(e()["rollenFolge"]), false)
        local liste = G.Charaktere()
        pruefe("8 " .. fall.name .. ": ein Mitglied fällt aus der"
            .. " Sortierung", #liste, 6)
        -- Und jedes Mitglied genau EINMAL.
        local da = {}
        for i = 1, #liste do
            if da[liste[i]] then
                melde("8 " .. fall.name .. ": " .. tostring(liste[i])
                    .. " steht zweimal")
            end
            da[liste[i]] = true
        end
    end

    -- UEBERZAEHLIGE SCHLUESSEL -- Platz 4 und ein benannter.
    do
        local roh = {"DAMAGER", "TANK", "HEALER"}
        roh[4] = "TANK"
        roh["was"] = "auch"
        e()["rollenFolge"] = roh
        pruefe("8 ueberzaehlig nicht geheilt", Folge(), "DAMAGER,TANK,HEALER")
        pruefe("8 Platz 4 steht noch da", e()["rollenFolge"][4], nil)
        pruefe("8 der benannte Schlüssel steht noch da",
            e()["rollenFolge"]["was"], nil)
    end

    -- GAR KEINE TABELLE: dann wird eine angelegt.
    e()["rollenFolge"] = "kaputt"
    pruefe("8 keine Tabelle nicht geheilt", Folge(), "TANK,HEALER,DAMAGER")
    wahr("8 keine Tabelle angelegt", type(e()["rollenFolge"]) == "table")

    G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
end

-------------------------------------------------
-- 9. G.FolgeStellen UND G.RollenStellen
--
-- Beide schreiben, und beide bauen NEU AUF (nicht nur aus): die
-- Sortierung ändert die ZUWEISUNG, nicht die Auslegung.
--
-- Und Regel 9: beim Abschalten false, NIE nil.
-------------------------------------------------
do
    pruefe("9 FolgeStellen nimmt eine Zeichenkette an",
        G.FolgeStellen("TANK"), false)
    pruefe("9 FolgeStellen nimmt nil an", G.FolgeStellen(nil), false)
    pruefe("9 FolgeStellen heilt nicht",
        G.FolgeStellen({"MAINASSIST", "DAMAGER"}) and Folge() or "?",
        "DAMAGER,TANK,HEALER")

    -- Die Tabelle des AUFRUFERS darf nicht in der Datenbank landen:
    -- wer sie danach weiterbenutzt, aenderte sonst die Einstellung,
    -- ohne G.Aufbauen zu rufen.
    local meine = {"TANK", "HEALER", "DAMAGER"}
    G.FolgeStellen(meine)
    wahr("9 die Tabelle des Aufrufers liegt in der Datenbank",
        e()["rollenFolge"] ~= meine)

    G.RollenStellen(false)
    pruefe("9 aus schreibt nicht false", e()["nachRollen"], false)
    pruefe("9 aus ist nicht aus", G.RollenAn(), false)
    G.RollenStellen(nil)
    pruefe("9 nil schreibt nicht false", e()["nachRollen"], false)
    pruefe("9 nil schreibt nil", type(e()["nachRollen"]), "boolean")
    G.RollenStellen(true)
    pruefe("9 an schreibt nicht true", e()["nachRollen"], true)
end

-------------------------------------------------
-- 9b. JEDE DER BEIDEN BAUT NEU AUF -- EINZELN GEMESSEN
--
-- GEFUNDEN IN DER GEGENPROBE: zwei Mutationen (G.Auslegen statt
-- G.Aufbauen, je eine in G.RollenStellen und in G.FolgeStellen)
-- schlugen NICHT an, weil die Probe weiter unten beide Funktionen
-- unmittelbar nacheinander rief -- die jeweils andere baute auf und
-- deckte die Lücke zu. Darum hier EINZELN, mit einer Messung AM
-- KNOPF zwischen den beiden Aufrufen.
--
-- G.Aufbauen und nicht G.Auslegen: die Sortierung ändert die
-- ZUWEISUNG, nicht die Geometrie. Ein Auslegen allein setzte nur die
-- Anker neu, und die Reihenfolge blieb die alte -- im Spiel wäre das
-- ein Haken, der nichts tut, bis sich die Gruppe ändert.
-------------------------------------------------
do
    welt.kampf = false
    welt.gruppe, welt.schlachtzug = 3, true
    welt.rollen = {["raid1"] = "DAMAGER", ["raid2"] = "TANK",
                   ["raid3"] = "HEALER"}
    -- Ausgangslage: aus, also Gruppenreihenfolge am Knopf.
    G.RollenStellen(false)
    G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
    G.Aufbauen()
    pruefe("9b die Ausgangslage am Knopf stimmt nicht",
        G.knoepfe[1]:GetAttribute("unit"), "raid1")

    -- NUR DER HAKEN. Danach muss der Knopf den Tank tragen.
    G.RollenStellen(true)
    pruefe("9b RollenStellen baut nicht neu auf",
        G.knoepfe[1]:GetAttribute("unit"), "raid2")

    -- NUR DIE FOLGE. Danach muss der Knopf den Schaden tragen.
    G.FolgeStellen({"DAMAGER", "TANK", "HEALER"})
    pruefe("9b FolgeStellen baut nicht neu auf",
        G.knoepfe[1]:GetAttribute("unit"), "raid1")
    pruefe("9b der zweite Knopf stimmt nicht",
        G.knoepfe[2]:GetAttribute("unit"), "raid2")
end

-------------------------------------------------
-- 10. PLAYER_ROLES_ASSIGNED KOMMT AN
--
-- Ohne dieses Ereignis sortiert sich bei einem Rollenwechsel OHNE
-- Gruppenaenderung nichts um -- der Tank wird zum Schaden, und die
-- Gruppe steht still falsch da.
--
-- Gemessen wird am KNOPF und nicht an G.Charaktere: die Liste wäre
-- auch ohne jedes Ereignis richtig, sie wird ja bei jedem Aufruf neu
-- gebaut. Die Frage ist, ob die ZUWEISUNG nachkommt.
-------------------------------------------------
do
    welt.kampf = false
    welt.gruppe, welt.schlachtzug = 3, true
    welt.rollen = {["raid1"] = "DAMAGER", ["raid2"] = "TANK",
                   ["raid3"] = "HEALER"}
    G.RollenStellen(true)
    G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
    pruefe("10 erster Knopf trägt nicht raid2",
        G.knoepfe[1]:GetAttribute("unit"), "raid2")

    wahr("10 der Lauscher der Gruppe fehlt", type(G.lauscher) == "table")
    pruefe("10 PLAYER_ROLES_ASSIGNED ist NICHT angemeldet",
        G.lauscher._ereignisse and G.lauscher._ereignisse["PLAYER_ROLES_ASSIGNED"],
        true)

    -- Die Rollen tauschen, OHNE die Gruppe zu ändern, und NUR
    -- PLAYER_ROLES_ASSIGNED feuern.
    welt.rollen = {["raid1"] = "TANK", ["raid2"] = "DAMAGER",
                   ["raid3"] = "HEALER"}
    local n = Feuern(welt, "PLAYER_ROLES_ASSIGNED")
    wahr("10 niemand hoert auf PLAYER_ROLES_ASSIGNED", n > 0)
    pruefe("10 nach dem Rollenwechsel nicht umsortiert",
        G.knoepfe[1]:GetAttribute("unit"), "raid1")
    pruefe("10 der dritte Knopf stimmt nicht",
        G.knoepfe[3]:GetAttribute("unit"), "raid2")

    -- UND DAS EREIGNIS WIRD NUR ANGEMELDET, WENN DER CLIENT ES KENNT.
    -- Ohne diese Probe wäre der Weg über Kern/Faehigkeiten in
    -- keinem Lauf betreten.
    local w2 = Welt({ungueltig = {["PLAYER_ROLES_ASSIGNED"] = true}})
    local ok2, S2 = pcall(Stube.Laden, WURZEL, DATEIEN, w2)
    if not ok2 then
        melde("10 Laden ohne das Ereignis wirft: " .. tostring(S2))
    else
        local l2 = S2.rahmen.gruppe.lauscher
        pruefe("10 ein Client ohne das Ereignis meldet es trotzdem an",
            l2._ereignisse["PLAYER_ROLES_ASSIGNED"], nil)
        pruefe("10 GROUP_ROSTER_UPDATE fehlt dann auch",
            l2._ereignisse["GROUP_ROSTER_UPDATE"], true)
    end
end

-------------------------------------------------
-- 11. IM KAMPF WIRD NICHT UMSORTIERT
--
-- Das ist SANAS ENTWURF und kein Fehler: K.Charakter setzt
-- Attribute, und SetAttribute ist auf einem geschützten Rahmen im
-- Kampf verboten -- Kern/Kampf schiebt es auf. Die Behauptung steht
-- hier, damit niemand es später für einen Fehler nimmt und einen
-- sicheren Schnipsel dagegen baut.
-------------------------------------------------
do
    welt.gruppe, welt.schlachtzug = 3, true
    welt.rollen = {["raid1"] = "TANK", ["raid2"] = "DAMAGER",
                   ["raid3"] = "HEALER"}
    G.RollenStellen(true)
    G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
    pruefe("11 vor dem Kampf steht es falsch",
        G.knoepfe[1]:GetAttribute("unit"), "raid1")

    welt.kampf = true
    welt.rollen = {["raid1"] = "DAMAGER", ["raid2"] = "TANK",
                   ["raid3"] = "HEALER"}
    Feuern(welt, "PLAYER_ROLES_ASSIGNED")
    pruefe("11 im Kampf wurde umsortiert",
        G.knoepfe[1]:GetAttribute("unit"), "raid1")
    local offene = 0
    for _ in pairs(S.kern.kampf.offen) do offene = offene + 1 end
    wahr("11 im Kampf nichts vorgemerkt -- es ginge verloren", offene > 0)

    welt.kampf = false
    Feuern(welt, "PLAYER_REGEN_ENABLED")
    pruefe("11 nach dem Kampf nicht umsortiert",
        G.knoepfe[1]:GetAttribute("unit"), "raid2")
end

-------------------------------------------------
-- 12. EIMER STATT VERGLEICH -- AM QUELLTEXT
--
-- Die Reihenfolge oben ist der Beleg, dass es STABIL ist. Dass es
-- keine Vergleichsfunktion gibt, ist eine Aussage über den Text:
-- table.sort IST IN LUA NICHT STABIL, und eine spätere Fassung, die
-- auf table.sort umstellt, wäre bei neun Mitgliedern mit dem
-- Quicksort-Zweig unvorhersagbar -- ein Lauf könnte zufällig grün
-- bleiben.
--
-- DAS MUSTER STEHT IN TEILEN DA. Eine Suche, die ihren eigenen
-- Mustertext enthält, schlägt über sich selbst an, und dann ist
-- diese Datei von der Prüfung ausgenommen.
-------------------------------------------------
do
    local f = assert(io.open(WURZEL .. "/Rahmen/Gruppe.lua"))
    local text = f:read("*a"); f:close()
    -- Kommentare weg: "table.sort IST IN LUA NICHT STABIL" steht in
    -- Rahmen/Gruppe.lua als BEGRUENDUNG, und eine Probe, die
    -- Begruendungstext trifft, beweist nichts.
    local code = text:gsub("%-%-[^\n]*", "")
    local muster = "table%." .. "sort"
    if code:find(muster) then
        melde("12 Rahmen/Gruppe.lua sortiert mit einer"
            .. " Vergleichsfunktion")
    end
    if code:find("CRF" .. "Sort") then
        melde("12 Rahmen/Gruppe.lua ruft Blizzards Sortierung")
    end
    -- Und die Probe trifft den gemeinten Gegenstand: das Muster findet
    -- sich sehr wohl, wenn es da steht.
    wahr("12 die Suche findet ihr eigenes Muster nicht",
        ("x table." .. "sort(y)"):find(muster) ~= nil)
    -- MAINTANK und MAINASSIST kommen im CODE nicht vor.
    if code:find("MAIN" .. "TANK") or code:find("MAIN" .. "ASSIST") then
        melde("12 Rahmen/Gruppe.lua kennt MAINTANK/MAINASSIST")
    end
end

-------------------------------------------------
-- 13. DAS ZIEH-WIDGET
--
-- Drei Rollensymbole, per Linksziehen umzuordnen. Keine Auswahlliste
-- -- das war die Entscheidung des Nutzers.
--
-- GEZOGEN WIRD GERECHNET, nicht mit StartMoving: GetCursorPosition
-- geteilt durch GetEffectiveScale, wie in Oberflaeche/Designer.lua.
-- Die Attrappe führt beides (welt.zeiger und GetEffectiveScale), die
-- Rechnung ist hier also nachzurechnen.
-------------------------------------------------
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

local function Streifen(inhalt)
    for _, b in ipairs(Sammeln(inhalt)) do
        if type(b.symbole) == "table" and b.streifen then return b end
    end
    return nil
end

if type(F) ~= "table" then
    melde("13 kein Fenster geladen")
else
    welt.gruppe, welt.schlachtzug = 3, true
    welt.rollen = {["raid1"] = "TANK", ["raid2"] = "HEALER",
                   ["raid3"] = "DAMAGER"}
    G.RollenStellen(false)
    G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})

    pruefe("13 die Seite gruppe öffnet nicht", F.Oeffnen("gruppe"), true)
    local seite = F.seiten["gruppe"]
    wahr("13 die Seite gruppe ist nicht gebaut", seite and seite.gebaut)
    local halter = seite and seite.inhalt and Streifen(seite.inhalt)
    wahr("13 kein Rollenstreifen auf der Seite", halter ~= nil)

    -- UND KEINE AUSWAHLLISTE FUER DIE FOLGE. Auf der Seite steht EINE
    -- Liste, und die gehört dem Zielknopf ("Seite"). Wäre die Folge
    -- als Auswahl gebaut, stünden hier zwei -- und die Entscheidung
    -- des Nutzers wäre uebergangen.
    if seite and seite.inhalt then
        local listen = 0
        for _, b in ipairs(Sammeln(seite.inhalt)) do
            if b.liste or b.wahl then listen = listen + 1 end
        end
        wahr("13 mehr als eine Auswahl auf der Seite -- die Folge ist"
            .. " als Liste gebaut", listen <= 1)
    end

    if halter then
        local st = halter.streifen
        pruefe("13 der Streifen ist kein bedienbares Teil",
            halter.knopf, st)
        pruefe("13 der Streifen trägt nicht drei Symbole",
            #halter.symbole, 3)
        pruefe("13 der Streifen nimmt kein Linksziehen",
            st._ziehen and st._ziehen[1], "LeftButton")
        wahr("13 der Streifen hat kein OnDragStart",
            type(st._skripte.OnDragStart) == "function")
        wahr("13 der Streifen hat kein OnDragStop",
            type(st._skripte.OnDragStop) == "function")

        -- DER GREIFRAHMEN IST SO HOCH WIE DIE ZEILE (0.54.1)
        --
        -- Er war SYMBOL (20) hoch bei einem Halter von ZEILE (24).
        -- Zwei Einheiten oben und zwei unten waren sichtbare Fläche
        -- ohne Griff: wer dort fasste, griff ins Leere, und ein Zug,
        -- der gar nicht anfängt, sieht aus wie einer, der nicht
        -- geht. Genau so ist es gemeldet worden.
        --
        -- GEPRUEFT WIRD GEGEN DEN HALTER und nicht gegen die Zahl 24:
        -- eine abgeschriebene Zahl wäre die zweite Wahrheit, und
        -- wer ZEILE ändert, soll diese Zeile nicht nachziehen
        -- müssen. Die Behauptung ist "der Griff ist so hoch wie die
        -- Zeile, in der er steht".
        -- Maße rasten auf das Bildpunktgitter; ein genauer
        -- Vergleich wäre rot, obwohl nichts falsch ist.
        wahr("13 der Greifrahmen ist nicht so hoch wie seine Zeile",
            math.abs((st:GetHeight() or 0)
                - (halter:GetHeight() or 0)) <= 1)
        wahr("13 der Greifrahmen ist nur so hoch wie ein Symbol",
            st:GetHeight() > (halter.symbole[1].tex:GetHeight() or 0))

        -- UND ER NIMMT DIE MAUS AN. Diese Zeile kann in der Stube
        -- nicht viel: IsMouseEnabled gibt dort für einen Button
        -- true, ohne dass je jemand EnableMouse gerufen hat -- die
        -- Attrappe spielt den Vorgabewert der Engine nach. Sie steht
        -- trotzdem hier, weil sie rot wird, sobald IRGENDWER dem
        -- Streifen die Maus abschaltet, und genau danach ist bei der
        -- Meldung lange gesucht worden.
        wahr("13 der Streifen nimmt die Maus nicht an",
            st:IsMouseEnabled())

        -- DIE DIAGNOSE GIBT ES, UND SIE SAGT ETWAS (0.54.1).
        -- Ein Bericht, den niemand faehrt, verrottet.
        if type(F.StreifenBericht) == "function" then
            local zeilen = F.StreifenBericht()
            wahr("13 F.StreifenBericht liefert keine Zeilen",
                type(zeilen) == "table" and #zeilen >= 5)
            local text = table.concat(zeilen or {}, "\n")
            wahr("13 der Bericht sagt nichts über die Maus",
                text:find("Maus") ~= nil)
            wahr("13 der Bericht sagt nichts über das Linksziehen",
                text:find("Linksziehen") ~= nil)
        else
            melde("13 F.StreifenBericht fehlt")
        end

        -- DIE SYMBOLE TRAGEN DIE FOLGE, in der Reihenfolge der Folge.
        local function Atlanten()
            local t = {}
            for i = 1, 3 do t[i] = halter.symbole[i].tex._atlas end
            return table.concat(t, ",")
        end
        local function Buchstaben()
            local t = {}
            for i = 1, 3 do
                t[i] = halter.symbole[i].schrift._text or ""
            end
            return table.concat(t, ",")
        end

        -- UND DER ATLASNAME KOMMT AUS BLIZZARDS FUNKTION, nicht aus
        -- einer Abschrift: GetMicroIconForRole (TextureUtil.lua:193).
        -- SIE WIRFT bei einer unbekannten Rolle, und F.RollenAtlas
        -- muss das abfangen -- sonst reisst eine verdorbene Folge die
        -- ganze Seite mit.
        do
            local ok = pcall(u.GetMicroIconForRole, "MAINTANK")
            pruefe("13 GetMicroIconForRole wirft nicht bei einer"
                .. " unbekannten Rolle", ok, false)
            pruefe("13 F.RollenAtlas fängt das Werfen nicht",
                F.RollenAtlas("MAINTANK"), nil)
            pruefe("13 F.RollenAtlas liefert für TANK nicht Blizzards"
                .. " Atlas", F.RollenAtlas("TANK"),
                "UI-LFG-RoleIcon-Tank-Micro-GroupFinder")
        end

        if not welt.keinAtlas then
            pruefe("13 die Symbole tragen nicht Blizzards Rollenatlanten",
                Atlanten(),
                "UI-LFG-RoleIcon-Tank-Micro-GroupFinder,"
                .. "UI-LFG-RoleIcon-Healer-Micro-GroupFinder,"
                .. "UI-LFG-RoleIcon-DPS-Micro-GroupFinder")
            pruefe("13 mit Atlas steht trotzdem ein Buchstabe da",
                Buchstaben(), ",,")
        end

        -------------------------------------------------
        -- ZIEHEN: Platz 1 nach Platz 3
        --
        -- Die Rechnung: PlatzUnter nimmt (x - streifen:GetLeft())
        -- geteilt durch die Schrittweite. Ein Symbol ist 20 breit, die
        -- Luft 4, der Schritt also 24. Platz 3 beginnt bei 48.
        -------------------------------------------------
        local function Ziehen(von, nach)
            local links = st:GetLeft()
            local schritt = F.SYMBOL_SCHRITT
            welt.zeiger = {links + (von - 1) * schritt + 10, 0}
            halter.ZugStart()
            -- Die Mitte des gezogenen Symbols soll in Platz "nach"
            -- liegen. ZugEnde rechnet mit Zeiger + dx + 10, und dx ist
            -- -10: also genügt der Zeiger auf der Mitte des Zielplatzes.
            welt.zeiger = {links + (nach - 1) * schritt + 10, 0}
            halter.ZugEnde()
        end

        G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
        halter.Auffrischen()
        Ziehen(1, 3)
        pruefe("13 das Ziehen schreibt die Folge nicht", Folge(),
            "HEALER,DAMAGER,TANK")

        -------------------------------------------------
        -- UND DAS WIDGET FASST DIE GELESENE TABELLE NICHT AN.
        --
        -- lesen() ist G.Rollenfolge, und das gibt die Tabelle AUS DER
        -- DATENBANK zurück, keine Kopie. Ordnet das Ziehen sie an
        -- ihrem Platz um, statt in einer eigenen Liste zu rechnen, ist
        -- die Einstellung schon verändert, BEVOR G.FolgeStellen sie
        -- geprüft und geheilt hat -- und bei einem gesperrten
        -- Baustein, der das Schreiben abweist, bleibt die Änderung
        -- trotzdem stehen. Gemessen wird darum an der ALTEN Tabelle:
        -- sie muss hinterher tragen, was sie vorher trug.
        --
        -- Die Behauptung hält den heutigen Weg fest (das Widget
        -- kopiert in "neu"), nicht nur sein Ergebnis -- an der Folge
        -- allein wäre beides nicht zu unterscheiden.
        -------------------------------------------------
        do
            G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
            halter.Auffrischen()
            local alt = G.Rollenfolge()
            local vorher = table.concat(alt, ",")
            Ziehen(1, 3)
            pruefe("13 das Ziehen ordnet die GELESENE Tabelle um",
                table.concat(alt, ","), vorher)
            pruefe("13 die neue Folge steht nicht in der Datenbank",
                Folge(), "HEALER,DAMAGER,TANK")
            wahr("13 die Datenbank trägt noch dieselbe Tabelle wie vorher",
                G.Rollenfolge() ~= alt)

            -- UND GESPERRT: das Schreiben wird abgewiesen, also darf
            -- auch die alte Tabelle nichts abbekommen.
            G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
            halter.Auffrischen()
            local alt2 = G.Rollenfolge()
            F.Sperren(halter, function() return true end)
            Ziehen(1, 3)
            pruefe("13 gesperrt: die Folge wurde doch geschrieben",
                Folge(), "TANK,HEALER,DAMAGER")
            pruefe("13 gesperrt: die gelesene Tabelle wurde umgeordnet",
                table.concat(alt2, ","), "TANK,HEALER,DAMAGER")
            F.Sperren(halter, nil)

            -- Den Stand wiederherstellen, auf dem die folgenden
            -- Behauptungen aufbauen: so, wie ihn das Ziehen weiter
            -- oben hinterlassen hat.
            G.FolgeStellen({"HEALER", "DAMAGER", "TANK"})
            halter.Auffrischen()
        end
        if not welt.keinAtlas then
            pruefe("13 die Symbole folgen der neuen Folge nicht",
                Atlanten(),
                "UI-LFG-RoleIcon-Healer-Micro-GroupFinder,"
                .. "UI-LFG-RoleIcon-DPS-Micro-GroupFinder,"
                .. "UI-LFG-RoleIcon-Tank-Micro-GroupFinder")
        end

        -- UND DIE GRUPPE SORTIERT SICH DANACH. Ohne diese Probe
        -- schriebe das Ziehen in eine Einstellung, die niemand liest.
        G.RollenStellen(true)
        pruefe("13 die Gruppe folgt der gezogenen Folge nicht",
            Namen(G.Charaktere()), "raid2,raid3,raid1")

        -- RUECKWAERTS: Platz 3 nach Platz 1.
        Ziehen(3, 1)
        pruefe("13 rueckwaerts gezogen stimmt die Folge nicht", Folge(),
            "TANK,HEALER,DAMAGER")

        -- EIN ZUG AUF DENSELBEN PLATZ SCHREIBT NICHT. Gemessen wird
        -- nicht die Folge -- die ist hinterher ohnehin dieselbe, weil
        -- ein Herausnehmen und Wiedereinsetzen am gleichen Platz
        -- nichts ändert --, sondern OB GESCHRIEBEN WURDE:
        -- G.FolgeStellen legt eine NEUE Tabelle in die Datenbank, die
        -- alte ist danach eine andere. Genau daran ist zu sehen, dass
        -- ein blosses Anfassen die Einstellung nicht anruehrt (und im
        -- Kampf nichts vormerkt).
        --
        -- GEFUNDEN IN DER GEGENPROBE: die Probe stand hier zuerst als
        -- Vergleich der Folge, und die Mutation "ohne den Riegel
        -- ziel ~= platz" schlug damit nicht an.
        local vorher = Folge()
        local tabelleVorher = e()["rollenFolge"]
        Ziehen(2, 2)
        pruefe("13 ein Zug auf denselben Platz ändert die Folge",
            Folge(), vorher)
        pruefe("13 ein Zug auf denselben Platz SCHREIBT",
            e()["rollenFolge"], tabelleVorher)

        -- UND EIN KLICK OHNE ZUG (ZugEnde ohne ZugStart) wirft nicht
        -- und ändert nichts.
        laeuft("13 ZugEnde ohne ZugStart wirft", halter.ZugEnde)
        pruefe("13 ZugEnde ohne ZugStart ändert die Folge",
            Folge(), vorher)
        pruefe("13 ZugEnde ohne ZugStart SCHREIBT",
            e()["rollenFolge"], tabelleVorher)

        -------------------------------------------------
        -- MIT SKALIERUNG. GetCursorPosition liefert
        -- BILDSCHIRMPUNKTE, GetLeft die eigenen Maße des Rahmens --
        -- wer beides mischt, muss durch die wirksame Skalierung
        -- teilen. Die Attrappe gibt sonst glatt 1, und jede
        -- Skalenstelle wäre folgenlos.
        -------------------------------------------------
        do
            st.GetEffectiveScale = function() return 2 end
            local links = st:GetLeft()
            local schritt = F.SYMBOL_SCHRITT
            G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
            halter.Auffrischen()
            welt.zeiger = {2 * (links + 10), 0}
            halter.ZugStart()
            welt.zeiger = {2 * (links + 2 * schritt + 10), 0}
            halter.ZugEnde()
            pruefe("13 mit Skalierung 2 wird nicht geteilt", Folge(),
                "HEALER,DAMAGER,TANK")
            st.GetEffectiveScale = nil
        end

        -------------------------------------------------
        -- MITFUEHREN: während des Zugs wandert das Symbol mit, und
        -- es bleibt im Streifen.
        -------------------------------------------------
        do
            G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
            halter.Auffrischen()
            local links = st:GetLeft()
            welt.zeiger = {links + 10, 0}
            halter.ZugStart()
            local mit = st._skripte.OnUpdate
            wahr("13 während des Zugs führt nichts mit",
                type(mit) == "function")
            if mit then
                welt.zeiger = {links + 40, 0}
                mit(st)
                local _, _, _, x = halter.symbole[1].tex:GetPoint(1)
                -- P.Punkt RUNDET auf das Pixelraster (Kern/Pixel.lua),
                -- die Erwartung muss also mitrunden -- 30 steht hier
                -- nicht als glatte Zahl.
                pruefe("13 das Symbol wandert nicht mit", x,
                    S.kern.pixel.Runde(30))
                -- Weit heraus: es bleibt am Rand.
                welt.zeiger = {links + 9000, 0}
                mit(st)
                local _, _, _, x2 = halter.symbole[1].tex:GetPoint(1)
                pruefe("13 das Symbol verlaesst den Streifen", x2,
                    S.kern.pixel.Runde(2 * F.SYMBOL_SCHRITT))
                welt.zeiger = {links - 9000, 0}
                mit(st)
                local _, _, _, x3 = halter.symbole[1].tex:GetPoint(1)
                pruefe("13 das Symbol läuft links aus dem Streifen", x3, 0)
            end
            welt.zeiger = {links + 10, 0}
            halter.ZugEnde()
            pruefe("13 nach dem Zug steht das Symbol nicht auf Platz 1",
                select(4, halter.symbole[1].tex:GetPoint(1)), 0)
            pruefe("13 das Mitführen läuft nach dem Zug weiter",
                st._skripte.OnUpdate, nil)
        end

        -------------------------------------------------
        -- DAS HINWEISFENSTER sagt, wie es bedient wird. Das war die
        -- Vorgabe aus dem Vorgänger ("Left-Drag: change the order").
        -------------------------------------------------
        if welt.tooltip then
            st._skripte.OnEnter(st)
            local zeilen = table.concat(welt.tooltip._zeilen or {}, "|")
            wahr("13 der Hinweis sagt nichts vom Ziehen",
                zeilen:find("Linksziehen") ~= nil)
            wahr("13 der Hinweis nennt die Folge nicht",
                zeilen:find("Tank") ~= nil and zeilen:find("Heiler") ~= nil)
            pruefe("13 der Hinweis wird nicht gezeigt",
                welt.tooltip:IsShown(), true)
            st._skripte.OnLeave(st)
            pruefe("13 der Hinweis bleibt stehen",
                welt.tooltip:IsShown(), false)

            -- UND OHNE GameTooltip darf nichts werfen:
            -- Blizzard_GameTooltip ist ein eigenes Addon, es kann
            -- fehlen. Dann bleibt das Ziehen, nur ohne Hinweis.
            local merk = u.GameTooltip
            u.GameTooltip = nil
            laeuft("13 ohne GameTooltip wirft OnEnter", st._skripte.OnEnter, st)
            laeuft("13 ohne GameTooltip wirft OnLeave", st._skripte.OnLeave, st)
            u.GameTooltip = merk
        end

        -------------------------------------------------
        -- GESPERRT heißt: kein Zug. Der Streifen liegt unter
        -- halter.knopf, F.Sperren greift also ohne eine neue Zeile in
        -- BEDIENTEILE -- diese Probe hält das fest.
        -------------------------------------------------
        do
            G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
            F.Sperren(halter, function() return true end)
            pruefe("13 gesperrt und die Maus ist noch an", st._maus, false)
            Ziehen(1, 3)
            pruefe("13 gesperrt und doch gezogen", Folge(),
                "TANK,HEALER,DAMAGER")
            F.Sperren(halter, nil)
            pruefe("13 entsperrt und die Maus ist noch aus", st._maus, true)
            Ziehen(1, 3)
            pruefe("13 entsperrt und doch nicht gezogen", Folge(),
                "HEALER,DAMAGER,TANK")
            G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
            halter.Auffrischen()
        end

        -------------------------------------------------
        -- DER HAKEN auf der Seite schreibt false, nie nil (Regel 9).
        -- F.Haken gibt seinem Rückruf IMMER einen Wahrheitswert; das
        -- hier hält fest, dass die Seite ihn auch so weitergibt.
        -------------------------------------------------
        do
            -- WO DIE BESCHRIFTUNG STEHT, hängt vom Weg ab: mit
            -- Blizzards Vorlage legt F.Haken sie als eigenen
            -- FontString an (halter.text), im Rückfall OHNE Vorlage
            -- trägt der Knopf sie selbst (KnopfRoh ruft SetText) oder
            -- in knopf.sanaText. Alle drei werden gefragt -- sonst
            -- faende diese Probe den Haken mit KARG=1 nicht, und ein
            -- Lauf, der den gemeinten Gegenstand nicht trifft, ist
            -- schlimmer als keiner.
            -- JEDER ORT IN SEINER EIGENEN HUELLE: {b.text, b.knopf,
            -- ...} ist bei fehlendem b.text eine Liste MIT LOCH, und
            -- ipairs bricht am Loch ab -- genau so hat diese Probe im
            -- Bau den Haken unter KARG=1 nicht gefunden, obwohl er
            -- dastand.
            local function Beschriftung(b)
                local orte = {{b.text}, {b.knopf},
                              {b.knopf and b.knopf.sanaText}}
                for _, huelle in ipairs(orte) do
                    local o = huelle[1]
                    if type(o) == "table" and type(o.GetText) == "function" then
                        local t = o:GetText()
                        if type(t) == "string" and t ~= "" then return t end
                    end
                end
                return ""
            end
            local haken = nil
            for _, b in ipairs(Sammeln(seite.inhalt)) do
                if (b.haken or b.knopf) and not b.symbole
                    and Beschriftung(b):find("Rollen")
                then
                    haken = b
                end
            end
            wahr("13 kein Rollenhaken auf der Seite", haken ~= nil)
            if haken then
                G.RollenStellen(true)
                haken.Auffrischen()
                if haken.haken then
                    pruefe("13 der Haken steht nicht an",
                        haken.haken:GetChecked(), true)
                    haken.haken:SetChecked(false)
                    haken.haken._skripte.OnClick(haken.haken)
                else
                    -- Rückfall ohne Blizzards Vorlage: ein Knopf, der
                    -- seinen Zustand im Text trägt.
                    haken.knopf._skripte.OnClick(haken.knopf)
                end
                pruefe("13 der Haken aus schreibt nicht false",
                    e()["nachRollen"], false)
                pruefe("13 der Haken aus schreibt nil",
                    type(e()["nachRollen"]), "boolean")
            end
        end
    end
end

-------------------------------------------------
-- 14. OHNE ATLANTEN UND OHNE GetMicroIconForRole
--
-- Zwei verschiedene Lagen, und beide müssen bedienbar bleiben:
--   welt.keinAtlas         -- die Atlanten fehlen
--   welt.ohneMikroRolle    -- die FUNKTION fehlt
-- Drei nicht zu unterscheidende Vierecke wären nicht umzuordnen,
-- darum tragen sie dann einen Buchstaben.
-------------------------------------------------
for _, fall in ipairs({{"keinAtlas"}, {"ohneMikroRolle"}}) do
    local name = fall[1]
    local w = Welt({[name] = true})
    local ok, S3, u3 = pcall(Stube.Laden, WURZEL, DATEIEN, w)
    if not ok then
        melde("14 " .. name .. ": Laden wirft: " .. tostring(S3))
    else
        Feuern(w, "PLAYER_LOGIN")
        local F3 = S3.oberflaeche.fenster
        local G3 = S3.rahmen.gruppe
        G3.FolgeStellen({"HEALER", "TANK", "DAMAGER"})
        pruefe("14 " .. name .. ": die Seite öffnet nicht",
            F3.Oeffnen("gruppe"), true)
        local s3 = F3.seiten["gruppe"]
        local h3 = s3 and s3.inhalt and Streifen(s3.inhalt)
        wahr("14 " .. name .. ": kein Rollenstreifen", h3 ~= nil)
        if h3 then
            local t = {}
            for i = 1, 3 do t[i] = h3.symbole[i].schrift._text or "" end
            pruefe("14 " .. name .. ": kein Buchstabenrueckfall",
                table.concat(t, ","), "H,T,S")
            for i = 1, 3 do
                wahr("14 " .. name .. ": Symbol " .. i .. " ohne Farbe",
                    type(h3.symbole[i].tex._farbe) == "table")
                pruefe("14 " .. name .. ": Symbol " .. i
                    .. " trägt doch einen Atlas",
                    h3.symbole[i].tex._atlas, nil)
            end
            -- Und es ist weiter zu ziehen.
            local st3 = h3.streifen
            local links = st3:GetLeft()
            w.zeiger = {links + 10, 0}
            h3.ZugStart()
            w.zeiger = {links + 2 * F3.SYMBOL_SCHRITT + 10, 0}
            h3.ZugEnde()
            pruefe("14 " .. name .. ": ohne Atlas nicht zu ziehen",
                table.concat(G3.Rollenfolge(), ","), "TANK,DAMAGER,HEALER")
        end
    end
end

-------------------------------------------------
-- DIE VORSCHAU (0.33.0)
--
-- "wie sieht eine 5er, 10, 15 ... 40 Gruppe aus" -- ohne vierzig
-- Leute. Sie hängt an EINER Stelle, naemlich G.Charaktere(); alles
-- andere (Anordnung, Module, Reichweite) hängt daran.
--
-- DIE SCHAERFSTE BEHAUPTUNG hier: aufgefüllt wird mit "player" und
-- nicht mit "raid7". raid7 gibt es ausser im Schlachtzug nicht --
-- RegisterUnitWatch versteckte so einen Knopf, und man sähe vierzig
-- unsichtbare Vorschauknoepfe. Gemessen wird darum der TOKEN, nicht
-- nur die Laenge der Liste.
-------------------------------------------------
do
    wahr("9 G.VorschauStellen fehlt", type(G.VorschauStellen) == "function")
    wahr("9 G.Vorschau fehlt", type(G.Vorschau) == "function")
    wahr("9 G.VORSCHAU_STUFEN fehlt", type(G.VORSCHAU_STUFEN) == "table")

    if type(G.VorschauStellen) == "function" then
        pruefe("9 frisch ist die Vorschau an", G.Vorschau(), 0)
        local ohne = #G.Charaktere()
        wahr("9 ohne Vorschau ist die Liste leer", ohne >= 1)

        -- DIE ACHT STUFEN, und zwar die verlangten.
        pruefe("9 Zahl der Stufen", #G.VORSCHAU_STUFEN, 8)
        pruefe("9 die Stufen sind andere",
            table.concat(G.VORSCHAU_STUFEN, ","), "5,10,15,20,25,30,35,40")

        for _, n in ipairs(G.VORSCHAU_STUFEN) do
            pruefe("9 VorschauStellen(" .. n .. ") gibt nicht zurück",
                G.VorschauStellen(n), n)
            local liste = G.Charaktere()
            pruefe("9 die Liste ist bei Stufe " .. n .. " nicht so lang",
                #liste, math.max(ohne, n))
            -- JEDER KNOPF IST WIRKLICH BELEGT. Eine längere Liste
            -- allein hiesse nichts, wenn G.Aufbauen sie nicht zuweist.
            pruefe("9 bei Stufe " .. n .. " sind nicht alle belegt",
                G.Belegte(), math.max(ohne, n))
        end

        -- DER TOKEN DER PLATZHALTER. "raid7" wäre unsichtbar.
        G.VorschauStellen(40)
        local liste = G.Charaktere()
        local fremd = 0
        for i = ohne + 1, #liste do
            if liste[i] ~= "player" then fremd = fremd + 1 end
        end
        pruefe("9 aufgefuellt wird nicht mit \"player\"", fremd, 0)
        -- AUS HEISST AUS.
        pruefe("9 Ausschalten gibt nicht 0", G.VorschauStellen(0), 0)
        pruefe("9 nach dem Ausschalten bleibt die Liste lang",
            #G.Charaktere(), ohne)
        pruefe("9 nach dem Ausschalten bleiben Knöpfe belegt",
            G.Belegte(), ohne)

        -- UNSINN. Die Zahl ist eine Anzahl und kein Aufzaehlungswert:
        -- 13 ist erlaubt, "abc" nicht, und über 40 wird geklemmt.
        pruefe("9 eine Zeichenkette schaltet nicht aus",
            G.VorschauStellen("abc"), 0)
        pruefe("9 999 wird nicht auf 40 geklemmt", G.VorschauStellen(999), 40)
        pruefe("9 13 wird abgewiesen", G.VorschauStellen(13), 13)
        pruefe("9 0 schaltet nicht aus", G.VorschauStellen(0), 0)
        pruefe("9 nil schaltet nicht aus", G.VorschauStellen(nil), 0)
        pruefe("9 eine negative Zahl schaltet nicht aus",
            G.VorschauStellen(-5), 0)

        -- SIE WIRD NICHT GESPEICHERT: ein Zustand, keine Einstellung.
        G.VorschauStellen(20)
        local t = Sp.Rahmenteil and Sp.Teil("gruppe") or nil
        if type(t) == "table" then
            pruefe("9 die Vorschau steht in der Datenbank", t["vorschau"], nil)
        end
        local db = u._G.SanaDB
        local gefunden = nil
        local function Suchen(tab, tiefe)
            if tiefe > 4 or type(tab) ~= "table" then return end
            for k, v in pairs(tab) do
                if k == "vorschau" then gefunden = k end
                Suchen(v, tiefe + 1)
            end
        end
        Suchen(db, 1)
        pruefe("9 \"vorschau\" steht irgendwo in SanaDB", gefunden, nil)
        G.VorschauStellen(0)
    end

    -- UND DIE AUSWAHL AUF DER SEITE "Anordnen". Ohne sie wäre alles
    -- oben auch grün, wenn man die Vorschau gar nicht stellen könnte.
    if type(F) == "table" and type(F.Oeffnen) == "function" then
        pruefe("9 die Seite anordnen öffnet nicht", F.Oeffnen("anordnen"), true)
        local seite = F.seiten and F.seiten["anordnen"]
        wahr("9 die Seite anordnen ist nicht gebaut",
            seite ~= nil and seite.inhalt ~= nil)
        if seite and seite.inhalt then
            local listen = Stube.Bausteine(seite.inhalt, "liste", "Probe")
            wahr("9 keine Vorschau-Auswahl auf der Seite", listen[1] ~= nil)
            local b = listen[1]
            if b and b.liste then
                local w = b.liste
                local gestellt = false
                if type(w.Klicken) == "function" and (w._erzeuger or w.sanaMenue) then
                    w:Klicken(25)
                    gestellt = true
                elseif w._skripte and w._skripte.OnClick then
                    -- Rückfallknopf: er schaltet durch die Einträge.
                    w._skripte.OnClick(w)
                    gestellt = true
                end
                wahr("9 die Auswahl liess sich nicht bedienen", gestellt)
                wahr("9 die Auswahl hat die Vorschau nicht gestellt",
                    G.Vorschau() ~= 0)
                G.VorschauStellen(0)
            end
        end
    end

    -- DIE ECHTEN BLEIBEN VORN UND BLEIBEN SIE SELBST.
    --
    -- GEMESSEN MIT EINGESCHALTETER ROLLENSORTIERUNG und mit
    -- VERSCHIEDENEN Rollen: steht sie aus, gibt NachRollen die Liste
    -- unverändert zurück -- und dann ist es einerlei, ob vor oder
    -- nach dem Auffüllen sortiert wird. Die Gegenprobe Y03 blieb
    -- genau deshalb stumm.
    --
    -- Der Platzhalter ist "player", und der hat eine Rolle wie jeder
    -- andere. Wer NACH dem Auffüllen sortiert, wirft
    -- siebenunddreissig Kopien davon in den Korb dieser Rolle --
    -- mitten zwischen die echten Mitglieder.
    --
    -- EIGENER BLOCK AM ENDE, weil er die Welt umstellt: die
    -- Behauptungen darüber hängen an der Gruppengröße, und eine
    -- Welt, die mitten im Abschnitt wechselt, misst die zweite Hälfte
    -- gegen die erste.
    do
        local vorher = {rollen = welt.rollen, rolle = welt.rolle,
            gruppe = welt.gruppe, schlachtzug = welt.schlachtzug}
        local sortVorher = G.RollenAn()

        welt.schlachtzug = true
        welt.gruppe = 3
        welt.rolle = "HEALER"
        welt.rollen = {["raid1"] = "DAMAGER", ["raid2"] = "TANK",
            ["raid3"] = "DAMAGER"}
        G.RollenStellen(true)
        wahr("9 Vorbedingung: die Sortierung ist aus", G.RollenAn())

        G.VorschauStellen(0)
        local ohneListe = G.Charaktere()
        wahr("9 Vorbedingung: zu wenige echte Mitglieder", #ohneListe >= 3)
        G.VorschauStellen(40)
        local mitListe = G.Charaktere()
        for i = 1, #ohneListe do
            pruefe("9 die Vorschau hat das echte Mitglied " .. i
                .. " verdraengt", mitListe[i], ohneListe[i])
        end

        G.VorschauStellen(0)
        G.RollenStellen(sortVorher)
        welt.rollen, welt.rolle = vorher.rollen, vorher.rolle
        welt.gruppe, welt.schlachtzug = vorher.gruppe, vorher.schlachtzug
        G.Aufbauen()
    end
end

print(fehler == 0 and ("rollen_dry" .. (KARG and " (karg)" or "")
        .. ": alles gut")
    or ("rollen_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
