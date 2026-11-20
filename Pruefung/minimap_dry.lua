--[[
Trockenlauf: der Knopf an der Minimap.

WARUM DIESER LAUF EXTRA EXISTIERT: Oberflaeche/Minimapknopf.lua steht
(noch) in keiner der beiden TOC. Alle anderen Laeufe nehmen ihre
Dateiliste AUS der TOC -- die neue Datei würde dort also gar nicht
geladen und wäre auf keinem Lauf geprüft. Hier wird die TOC-Liste
genommen und die Datei an der Stelle EINGESETZT, an der sie später in
der TOC stehen soll: hinter Oberflaeche/Einstellungen.lua, vor Sana.lua.
Fällt dieser Lauf durch, nachdem der TOC-Eintrag von Hand kam, ist es
derselbe Code an derselben Stelle.

Geprüft wird nicht die Rechnung im Kommentar, sondern der Weg:

  1  Vorgaben und Einstellung (nicht gemerkt, Abschnitt wird angelegt)
  2  Winkel klemmen: Rest immer positiv, kein Haengen an den Enden
  3  Halbmesser: eine Breite von 0 legt den Knopf NICHT in die Mitte
  4  Aufbau: Platte (Ring und Grund), Symbol, Klickzustand
  5  Stellen: der Knopf liegt auf dem gespeicherten Winkel
  6  ZIEHEN: nach dem Zug liegt er auf dem GESPEICHERTEN Winkel
  7  Ohne Atlas und ohne Flächen wird er trotzdem gebaut
  8  Ohne Minimaprahmen wirft nichts
  9  Hinweisfenster, mit und ohne GameTooltip
 10  Die Klicks
 11  Abschaltbar -- und beim Wiedereinschalten kein zweiter Knopf
 12  Geschuetzte Geometrie: im Kampf aufgeschoben, danach nachgeholt
 13  Der Haken auf der Seite "anordnen"
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")

-- Dieselben Umgebungsvariablen wie die anderen Laeufe. TOC wählt, aus
-- welcher der beiden Dateilisten geladen wird; KARG nimmt JEDE
-- Blizzard-Vorlage weg (dann ist der Haken auf der Seite ein Knopf,
-- der seinen Zustand im Text trägt, und der Weg gehört genauso
-- geprüft).
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local KEINEAUREN = os.getenv("KEINEAUREN") == "1"

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll)) end
end
local function wahr(t, ist) if not ist then melde(t) end end
local function nahe(t, ist, soll, luft)
    luft = luft or 0.6
    if type(ist) ~= "number" then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet eine Zahl um " .. tostring(soll))
        return
    end
    if math.abs(ist - soll) > luft then
        melde(t .. " -> " .. string.format("%.4f", ist)
            .. ", erwartet " .. string.format("%.4f", soll)
            .. " (Luft " .. tostring(luft) .. ")")
    end
end
local function laeuft(t, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then melde(t .. " wirft: " .. tostring(err)) end
    return ok
end

-------------------------------------------------
-- Die Dateiliste: TOC plus die neue Datei an ihrem Platz
-------------------------------------------------
local NEU = "Oberflaeche/Minimapknopf.lua"
local DAVOR = "Oberflaeche/Einstellungen.lua"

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

-- Die TOC-Liste OHNE die neue Datei. Sie ist der Ausgangspunkt für
-- beide Listen unten, und das ist kein Umweg: kommt der TOC-Eintrag
-- von Hand dazu, lädt die Datei sonst ZWEIMAL und ihr Lauscher feuert
-- doppelt -- der Lauf hätte dann zwei Knöpfe und wäre rot, obwohl
-- am Code nichts falsch ist.
local function OhneNeue(tocName)
    local liste = {}
    for _, rel in ipairs(AusToc(tocName)) do
        if rel ~= NEU then liste[#liste + 1] = rel end
    end
    return liste
end

local function MitNeuer(tocName)
    local liste, gesetzt = {}, false
    for _, rel in ipairs(OhneNeue(tocName)) do
        liste[#liste + 1] = rel
        if rel == DAVOR then liste[#liste + 1] = NEU; gesetzt = true end
    end
    -- Steht DAVOR nicht mehr in der TOC, hängt die Datei hinten an --
    -- aber gesagt wird es, sonst wäre der Platz stillschweigend ein
    -- anderer als der vorgeschlagene.
    if not gesetzt then
        melde("0 " .. DAVOR .. " steht nicht in " .. tocName
            .. " -- die neue Datei haengt hinten an")
        liste[#liste + 1] = NEU
    end
    local gezaehlt = 0
    for _, rel in ipairs(liste) do if rel == NEU then gezaehlt = gezaehlt + 1 end end
    pruefe("0 " .. NEU .. " genau einmal in der Ladeliste", gezaehlt, 1)
    return liste
end

local DATEIEN = MitNeuer(TOC)

-- Beide TOC müssen dieselbe Liste tragen; sonst wäre dieser Lauf nur
-- für einen der beiden Clients eine Aussage.
do
    local a, b = AusToc("Sana.toc"), AusToc("Sana_Camelot.toc")
    pruefe("0 beide TOC gleich lang", #a, #b)
    for i = 1, math.min(#a, #b) do
        if a[i] ~= b[i] then melde("0 TOC-Zeile " .. i .. " weicht ab") end
    end
end

local function Welt(zusatz)
    local w = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
               name = "Nolaf", klasse = "PRIEST", zeiger = {0, 0},
               keineVorlagen = KARG, keineAuren = KEINEAUREN}
    for k, v in pairs(zusatz or {}) do w[k] = v end
    return w
end

local function Laden(zusatz)
    local welt = Welt(zusatz)
    local S, u = Stube.Laden(WURZEL, DATEIEN, welt)
    local function Feuern(ereignis, ...)
        for _, f in ipairs(welt.rahmen or {}) do
            if f._ereignisse and f._ereignisse[ereignis] and f._skripte
                and f._skripte.OnEvent then
                local ok, err = pcall(f._skripte.OnEvent, f, ereignis, ...)
                if not ok then melde(ereignis .. " wirft: " .. tostring(err)) end
            end
        end
    end
    return S, u, welt, Feuern
end

-- Die Maße, gegen die gerechnet wird. Sie stehen hier EINZELN und
-- nicht aus dem Modul geholt: eine Prüfung, die ihre Erwartung aus
-- dem Prueflingen zieht, ist immer grün.
local BREITE = 198          -- Minimap.xml, <Size x="198" y="198"/>
local ABSTAND = 6           -- der Abstand aus Minimapknopf.lua

-- Die Maße der Platte, einzeln und mit ihrer Fundstelle (0.52.1).
-- WorldMapTrackingPinButtonTemplate, Blizzard_WorldMap/
-- Blizzard_WorldMapTemplates.xml:6-60 (Forever) und :88-142
-- (Midnight), in beiden Bäumen zeichengleich.
local KNOPF = 32
local RING = 54
local GRUND = 25
local SYMBOL = 20
local RING_DATEI = "Interface\\Minimap\\MiniMap-TrackingBorder"
local GRUND_DATEI = "Interface\\Minimap\\UI-Minimap-Background"
local HALB = BREITE / 2 + ABSTAND       -- 105
local MITTE_X, MITTE_Y = 1200 + 99, 700 + 99    -- Lage der Attrappe

local function PunktVon(winkel)
    local b = math.rad(winkel)
    return HALB * math.cos(b), HALB * math.sin(b)
end

-- Wo liegt der Knopf? Gelesen wird der GESETZTE Anker, nicht die
-- gerechnete Lage: P.Punkt rundet auf ganze Bildpunkte, und genau das
-- soll mitgeprüft werden.
local function Anker(k)
    local punkt, bezug, bezugPunkt, x, y = k:GetPoint(1)
    return punkt, bezug, bezugPunkt, x, y
end

-------------------------------------------------
-- 1. Vorgaben und Einstellung
-------------------------------------------------
local S, u, welt, Feuern = Laden()
local M = S.oberflaeche and S.oberflaeche.minimapknopf
if not M then
    melde("1 S.oberflaeche.minimapknopf fehlt -- Datei nicht geladen")
    print("minimap_dry: " .. fehler .. " Fehler")
    os.exit(1)
end
local Sp = S.kern.speicher

-- VOR dem Laden der Datenbank: die Einstellung darf sich ihr Ergebnis
-- NICHT merken. Sonst hängt sie für immer an der modullokalen
-- Vorgabentabelle, und alles Gestellte landet dort, wo niemand
-- speichert.
local e0 = M.Einstellung()
wahr("1 Einstellung liefert keine Tabelle", type(e0) == "table")

Sp.Laden()
local e1 = M.Einstellung()
wahr("1 Abschnitt liegt nicht in der Datenbank", e1 == Sp.db["minimap"])
pruefe("1 Vorgabe an", e1["an"], true)
pruefe("1 Vorgabe winkel", e1["winkel"], 200)

-- Und sie merkt sich auch eine ZWEITE Datenbank nicht weg.
u.SanaDB = nil
Sp.db = nil
Sp.Laden()
local e2 = M.Einstellung()
wahr("1 Einstellung hängt an der alten Datenbank", e2 == Sp.db["minimap"])
wahr("1 Einstellung gemerkt -- dieselbe Tabelle nach neuem Laden", e2 ~= e1)

-- Der Abschnitt wird angelegt, auch wenn Kern/Speicher.lua ihn nicht
-- mitbringt. Gegenprobe dazu: ihn wegnehmen und neu fragen.
Sp.db["minimap"] = nil
local e3 = M.Einstellung()
wahr("1 fehlender Abschnitt nicht angelegt", type(Sp.db["minimap"]) == "table")
wahr("1 angelegter Abschnitt ist nicht der zurueckgegebene",
    e3 == Sp.db["minimap"])
pruefe("1 angelegter Abschnitt ohne Vorgabe", e3["winkel"], 200)

-------------------------------------------------
-- 2. Winkel klemmen
-------------------------------------------------
pruefe("2 negativer Winkel", M.Winkel(-10), 350)
pruefe("2 Winkel über 360", M.Winkel(370), 10)
pruefe("2 genau 360", M.Winkel(360), 0)
pruefe("2 keine Zahl", M.Winkel("oben"), 200)
pruefe("2 nil", M.Winkel(nil), 200)
-- Ein Geheimwert darf nicht verglichen werden; W.Zahl fängt ihn.
pruefe("2 Geheimwert", M.Winkel("GEHEIM"), 200)

-------------------------------------------------
-- 3. Halbmesser
-------------------------------------------------
nahe("3 Halbmesser bei 198 Breite", M.Halbmesser(), HALB, 0.001)
do
    -- Eine Breite von 0 legte den Knopf in die Kartenmitte. Genau das
    -- ist der Fall, gegen den der Rückfall steht.
    local karte = u.Minimap
    local vorher = karte._breite
    karte._breite = 0
    nahe("3 Breite 0 fällt nicht auf 198 zurück", M.Halbmesser(), HALB, 0.001)
    karte._breite = nil
    nahe("3 keine Breite fällt nicht auf 198 zurück", M.Halbmesser(), HALB, 0.001)
    karte._breite = vorher
end

-------------------------------------------------
-- 4. Aufbau
-------------------------------------------------
Feuern("PLAYER_LOGIN")
local k = M.knopf
wahr("4 kein Knopf gebaut", k ~= nil)
if k then
    -- DER NAME IST EINE SCHNITTSTELLE (0.52.0), und darum wird er
    -- hier nicht nur gegen das Präfix gemessen, sondern gegen das,
    -- WOFUER er da ist: Sammler wie MinimapButtonButton gehen die
    -- Kinder des Minimaprahmens durch und entscheiden am Namen
    -- (Logic/Main.lua, nameMatchesButtonPattern). Die sechs Muster und
    -- die zwei Ausschluesse stehen hier ausgeschrieben -- eine
    -- Behauptung auf "SanaMinimapButton" allein sähe nicht, WARUM
    -- der Name so aussieht, und der nächste Umbau nenne ihn wieder
    -- deutsch.
    pruefe("4 Name", k:GetName(), S.PRAEFIX .. "MinimapButton")
    do
        local name = k:GetName() or ""
        local MUSTER = {"^LibDBIcon10_", "MinimapButton", "MinimapFrame",
                        "MinimapIcon", "[-_]Minimap[-_]", "Minimap$"}
        local trifft = false
        for _, m in ipairs(MUSTER) do
            if name:match(m) then trifft = true end
        end
        wahr("4 der Name trifft kein Sammlermuster -> " .. name, trifft)
        -- Ein Name, der auf eine Ziffer endet, fällt bei den
        -- Sammlern durch (nameEndsWithNumber).
        wahr("4 der Name endet auf einer Ziffer -> " .. name,
            name:match("%d$") == nil)
        -- Und er darf keine Kartennadel sein (nameMatchesPinPattern).
        for _, m in ipairs({"^HandyNotes", "^TomTom", "^HereBeDragons",
                            "^Questie", "^GatherMate", "^pin", "^Pin"}) do
            wahr("4 der Name sieht aus wie eine Kartennadel (" .. m .. ")",
                name:match(m) == nil)
        end
    end
    pruefe("4 Art", k:GetObjectType(), "Button")
    -- P.Groesse rundet auf ganze Bildpunkte; darum nicht genau 32.
    nahe("4 Breite", k:GetWidth(), KNOPF)
    nahe("4 Höhe", k:GetHeight(), KNOPF)
    wahr("4 Maus nicht eingeschaltet", k:IsMouseEnabled())
    wahr("4 nicht gezeigt", k:IsShown())
    -- DAS SYMBOL IST SANAS LOGO (0.91.4), eine Datei im Addon selbst.
    pruefe("4 Symbol nicht das Logo", M.zustand.symbol, "logo")
    wahr("4 keine Symbolflaeche", M.zustand.flaeche ~= nil)
    pruefe("4 die Symbolflaeche trägt nicht die Logodatei",
        M.zustand.flaeche and M.zustand.flaeche:GetTexture(), M.SYMBOL)
    wahr("4 die Logodatei liegt nicht in Sanas Media",
        tostring(M.SYMBOL):find("AddOns\\Sana\\Media\\Logo\\Knopf", 1, true) ~= nil)
    do
        local f = io.open((os.getenv("SANA") or "..") .. "/Media/Logo/Knopf.tga", "rb")
        wahr("4 Media/Logo/Knopf.tga fehlt im Paket", f ~= nil)
        if f then f:close() end
    end
    if M.zustand.flaeche then
        pruefe("4 Symbol auf der falschen Art Fläche",
            M.zustand.flaeche:GetObjectType(), "Texture")
    end

    -- DIE PLATTE (0.52.1): Blizzards zwei Dateien, in Blizzards
    -- Schichten, auf Blizzards Versatz. Gemessen wird an den FLÄCHEN
    -- und nicht nur am Namen des Weges -- "ring" sagt allein, welcher
    -- Zweig gegangen wurde, nicht was darauf liegt.
    pruefe("4 Platte", M.zustand.platte, "ring")
    local function Flaeche(nr, tex, datei, schicht, groesse, sx, sy)
        wahr(nr .. " Fläche fehlt", tex ~= nil)
        if not tex then return end
        pruefe(nr .. " Art", tex:GetObjectType(), "Texture")
        -- Das Symbol kommt aus dem ATLAS und trägt darum keine Datei;
        -- für es wird datei = nil übergeben und die Frage entfällt.
        if datei then pruefe(nr .. " Datei", tex:GetTexture(), datei) end
        -- Die Schicht schreibt die Stube bei CreateTexture mit; das
        -- Spiel gibt sie nicht zurück. Ohne sie wäre "der Ring liegt
        -- über dem Symbol" im Trockenlauf nicht zu stellen.
        pruefe(nr .. " Schicht", tex._layer and tex._layer[1], schicht)
        nahe(nr .. " Breite", tex:GetWidth(), groesse)
        nahe(nr .. " Höhe", tex:GetHeight(), groesse)
        local punkt, bezug, _, x, y = tex:GetPoint(1)
        pruefe(nr .. " Anker", punkt, "TOPLEFT")
        pruefe(nr .. " Bezug", bezug, k)
        -- Genau EIN Anker: zwei gegenüberliegende rechneten die
        -- Größe aus dem Knopf und höben Blizzards Versatz auf.
        wahr(nr .. " hängt an mehr als einem Anker",
            tex:GetNumPoints() == 1)
        -- Für das Symbol wird die Lage NICHT hier gemessen, sondern
        -- unten gegen die Ringmitte -- sonst stünde die Zahl 7,-6
        -- zweimal da und die Herleitung wäre nie geprüft.
        if sx then nahe(nr .. " x", x, sx) end
        if sy then nahe(nr .. " y", y, sy) end
    end
    Flaeche("4 Ring", M.zustand.ring, RING_DATEI, "OVERLAY", RING, 0, 0)
    Flaeche("4 Grund", M.zustand.grund, GRUND_DATEI, "BACKGROUND", GRUND, 3, -4)
    Flaeche("4 Symbol", M.zustand.flaeche, nil, "ARTWORK", SYMBOL, nil, nil)

    -- DAS LEUCHTEN hängt am Knopf und nicht an einer eigenen Fläche.
    -- Gelesen wird der Mitschreiber: SetHighlightTexture gibt nichts
    -- zurück, und eine Fläche zum Nachmessen entsteht nicht.
    do
        local gesetzt = nil
        for _, ruf in ipairs(k._rufe or {}) do
            if ruf.name == "SetHighlightTexture" then gesetzt = ruf[1] end
        end
        pruefe("4 Leuchten", gesetzt,
            "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    end

    -- DIE SCHARFE PROBE AN DEN MAÜEN: liegt das Symbol auf der
    -- RINGMITTE? Der Ring sitzt in seiner Datei nicht mittig --
    -- Blizzard_HelpPlate.xml:255 legt dieselbe Datei 64x64 auf
    -- CENTER 12,-13, die Ringmitte liegt also bei (32-12)/64 und
    -- (32-13)/64 der Kante. Auf RING gerechnet ist das der Punkt
    -- unten. Ein Symbol auf CENTER des Knopfs läge bei KNOPF/2 = 16
    -- und damit knapp eine Einheit daneben; genau das soll hier
    -- auffallen, und darum ist die Luft hier kleiner als sonst.
    if M.zustand.flaeche and M.zustand.ring then
        local _, _, _, sx, sy = M.zustand.flaeche:GetPoint(1)
        local _, _, _, rx, ry = M.zustand.ring:GetPoint(1)
        if type(sx) == "number" and type(rx) == "number" then
            nahe("4 Symbolmitte nicht auf der Ringmitte (x)",
                sx + SYMBOL / 2, rx + RING * (32 - 12) / 64, 0.3)
            nahe("4 Symbolmitte nicht auf der Ringmitte (y)",
                sy - SYMBOL / 2, ry - RING * (32 - 13) / 64, 0.3)
        end
    end
    pruefe("4 Karte nicht gefunden", M.zustand.karte, true)
    pruefe("4 Knopf gilt als geschützt", M.zustand.geschuetzt, false)
    -- Die Ebene muss UEBER der Karte liegen, sonst liegt der Knopf
    -- darunter und ist nicht anklickbar.
    wahr("4 Knopf liegt nicht über der Karte",
        k:GetFrameLevel() > u.Minimap:GetFrameLevel())
end

-- Genau EIN Klickzustand. AnyUp und AnyDown zusammen lassen jeden
-- Klick zweimal auslaufen. Gelesen wird die QUELLE: der Aufruf selbst
-- landet beim Mitschreiber und wäre dort nur muehsam zu finden.
do
    local f = assert(io.open(WURZEL .. "/" .. NEU, "rb"))
    local inhalt = f:read("*a"); f:close()
    local ruf = inhalt:match("RegisterForClicks[^\n]-\"([^\"]+)\"")
    wahr("4 RegisterForClicks nicht gefunden", ruf ~= nil)
    if ruf then
        wahr("4 AnyUp und AnyDown zusammen",
            not (inhalt:match("RegisterForClicks[^\n]-AnyUp[^\n]-AnyDown")
                 or inhalt:match("RegisterForClicks[^\n]-AnyDown[^\n]-AnyUp")))
    end
end

-------------------------------------------------
-- 5. Stellen
-------------------------------------------------
if k then
    local punkt, bezug, bezugPunkt, x, y = Anker(k)
    pruefe("5 Anker", punkt, "CENTER")
    pruefe("5 Bezug ist nicht die Karte", bezug, u.Minimap)
    pruefe("5 Bezugspunkt", bezugPunkt, "CENTER")
    local sx, sy = PunktVon(200)
    nahe("5 x bei 200 Grad", x, sx)
    nahe("5 y bei 200 Grad", y, sy)
    -- Gegenprobe zur Rechnung selbst: bei 200 Grad muss der Knopf
    -- LINKS UNTEN liegen. Ein vertauschtes sin/cos oder ein falsches
    -- Vorzeichen fällt sonst nicht auf, weil beide Werte ähnlich
    -- groß sind.
    wahr("5 bei 200 Grad nicht links", x < 0)
    wahr("5 bei 200 Grad nicht unten", y < 0)

    -- Und ein anderer Winkel landet anderswo: 0 Grad ist rechts, 90
    -- Grad ist oben.
    M.WinkelSetzen(0)
    local _, _, _, x0, y0 = Anker(k)
    nahe("5 x bei 0 Grad", x0, HALB)
    nahe("5 y bei 0 Grad", y0, 0)
    M.WinkelSetzen(90)
    local _, _, _, x9, y9 = Anker(k)
    nahe("5 x bei 90 Grad", x9, 0)
    nahe("5 y bei 90 Grad", y9, HALB)
end

-------------------------------------------------
-- 5b. EINGESAMMELT: wer den Knopf genommen hat, bestimmt den Platz
--
-- Gemeldet: „MinimapButtonButton sammelt alle Icons in einer eigenen
-- Box -- das von Sana leider nicht“. Der Name ist seit 0.52.0 so, dass
-- die Sammler ihn finden (Abschnitt 4); hier geht es um das, was DANACH
-- passiert.
--
-- Ein Sammler hängt den Knopf unter seinen eigenen Rahmen
-- (MinimapButtonButton, Logic/Main.lua, collectButton: SetParent).
-- Sana darf ihn dann nicht auf den Kreis zurueckziehen -- gemessen am
-- ELTERNTEIL und nicht an einem Addonnamen: eine Liste von Sammlern
-- wäre eine zweite Liste, die veraltet.
--
-- DREI BEHAUPTUNGEN: dass Sana es merkt, dass Stellen nichts mehr
-- anfasst, und -- die Gegenrichtung -- dass alles wieder wie vorher
-- läuft, sobald der Knopf zurück an der Karte hängt. Ohne die
-- letzte wäre „nie stellen“ genauso grün.
-------------------------------------------------
if k then
    M.WinkelSetzen(0)
    local _, _, _, xVorher = Anker(k)

    local fremd = u.CreateFrame("Frame", nil, u.UIParent)
    k:SetParent(fremd)
    wahr("5b Sana merkt nicht, dass der Knopf eingesammelt wurde",
        M.Eingesammelt())
    pruefe("5b Stellen arbeitet gegen den Sammler", M.Stellen(), false)
    -- Der Winkel wird weiter GESPEICHERT -- nur gestellt wird nicht.
    -- Sonst verloere der Nutzer seine Einstellung, sobald er den
    -- Sammler einmal abschaltet.
    pruefe("5b der Winkel wird nicht mehr gespeichert",
        M.WinkelSetzen(123), 123)
    local _, _, _, xDrin = Anker(k)
    nahe("5b der Knopf wurde aus der Leiste gerissen", xDrin, xVorher)

    -- Und der Bericht sagt es, statt dass der Nutzer raetselt, warum
    -- der Winkelregler nichts tut.
    do
        local text = table.concat(M.Bericht(), "\n")
        wahr("5b der Bericht verschweigt, dass der Knopf eingesammelt ist",
            text:find("EINGESAMMELT", 1, true) ~= nil)
    end

    -- ZURUECK AN DIE KARTE: alles läuft wieder.
    k:SetParent(u.Minimap)
    pruefe("5b Sana hält ihn weiter für eingesammelt",
        M.Eingesammelt(), false)
    pruefe("5b Stellen läuft nach der Rückgabe nicht wieder",
        M.Stellen(), true)
    M.WinkelSetzen(0)
    local _, _, _, xZurueck = Anker(k)
    nahe("5b der Knopf findet seinen Platz nicht wieder", xZurueck, xVorher)
    do
        local text = table.concat(M.Bericht(), "\n")
        pruefe("5b der Bericht nennt ihn weiter eingesammelt",
            text:find("EINGESAMMELT", 1, true), nil)
    end
end

-------------------------------------------------
-- 6. Ziehen -- die scharfe Probe
--
-- Behauptung: nach dem Zug liegt der Knopf auf dem GESPEICHERTEN
-- Winkel. Also beides nachsehen, nicht nur eines: hängt der Knopf an
-- einer Rechnung und die Datenbank an einer anderen, fällt es nur
-- hier auf.
-------------------------------------------------
if k then
    M.WinkelSetzen(200)
    local start = k._skripte.OnDragStart
    local stop = k._skripte.OnDragStop
    wahr("6 kein OnDragStart", type(start) == "function")
    wahr("6 kein OnDragStop", type(stop) == "function")

    if type(start) == "function" then
        welt.zeiger = {MITTE_X + 40, MITTE_Y + 40}      -- 45 Grad
        laeuft("6 OnDragStart", start, k)
        wahr("6 OnUpdate nicht gesetzt", type(k._skripte.OnUpdate) == "function")
        wahr("6 zustand.zieht nicht gesetzt", M.zustand.zieht == true)

        laeuft("6 OnUpdate", k._skripte.OnUpdate, k)
        local gespeichert = Sp.db["minimap"]["winkel"]
        nahe("6 gespeicherter Winkel nach dem Zug", gespeichert, 45, 0.001)

        local _, _, _, x, y = Anker(k)
        local sx, sy = PunktVon(45)
        nahe("6 x nach dem Zug", x, sx)
        nahe("6 y nach dem Zug", y, sy)

        -- Und zwar auf dem GESPEICHERTEN, nicht auf einem zweiten:
        -- noch einmal aus der Datenbank rechnen.
        local gx, gy = PunktVon(gespeichert)
        nahe("6 Knopf liegt nicht auf dem gespeicherten Winkel (x)", x, gx)
        nahe("6 Knopf liegt nicht auf dem gespeicherten Winkel (y)", y, gy)

        -- Weiterziehen: nach links oben, 135 Grad.
        welt.zeiger = {MITTE_X - 40, MITTE_Y + 40}
        laeuft("6 OnUpdate zum zweiten Mal", k._skripte.OnUpdate, k)
        nahe("6 zweiter Winkel", Sp.db["minimap"]["winkel"], 135, 0.001)
        local _, _, _, x2, y2 = Anker(k)
        wahr("6 zweiter Zug nicht nach links", x2 < 0)
        wahr("6 zweiter Zug nicht nach oben", y2 > 0)

        -- Genau auf der Mitte: der Knopf darf NICHT nach rechts
        -- springen. atan2(0, 0) ist null, und null Grad ist rechts.
        welt.zeiger = {MITTE_X, MITTE_Y}
        laeuft("6 OnUpdate auf der Mitte", k._skripte.OnUpdate, k)
        nahe("6 Sprung nach rechts auf der Kartenmitte",
            Sp.db["minimap"]["winkel"], 135, 0.001)

        -- DIE SKALA. Der Mauszeiger kommt in Bildpunkten, GetCenter
        -- in Rahmenmassen -- der Unterschied ist GetEffectiveScale.
        -- Mit einer Skala von 1 wäre die Division unsichtbar, darum
        -- hier ausdrücklich eine andere.
        welt.minimapSkala = 0.8
        welt.zeiger = {(MITTE_X + 40) * 0.8, (MITTE_Y + 40) * 0.8}
        laeuft("6 OnUpdate mit Skalierung 0.8", k._skripte.OnUpdate, k)
        nahe("6 Skalierung nicht herausgerechnet",
            Sp.db["minimap"]["winkel"], 45, 0.001)

        -- Eine Skala von 0 wäre eine Division durch null. Dann bleibt
        -- der Knopf, wo er ist.
        M.WinkelSetzen(200)
        welt.minimapSkala = 0
        laeuft("6 OnUpdate mit Skalierung 0", k._skripte.OnUpdate, k)
        nahe("6 Skalierung 0 nicht abgefangen",
            Sp.db["minimap"]["winkel"], 200, 0.001)
        welt.minimapSkala = 1
        M.WinkelSetzen(135)

        laeuft("6 OnDragStop", stop, k)
        pruefe("6 OnUpdate nach dem Zug nicht geloest", k._skripte.OnUpdate, nil)
        pruefe("6 zustand.zieht bleibt an", M.zustand.zieht, false)

        -- Der Zug ueberlebt das Abmelden: der Winkel steht in der
        -- Datenbank, und ein neuer Lauf stellt ihn wieder her.
        local gemerkt = Sp.db["minimap"]["winkel"]
        local S2, u2, welt2, Feuern2 = Laden()
        S2.kern.speicher.Laden()
        S2.kern.speicher.db["minimap"] = {["an"] = true, ["winkel"] = gemerkt}
        Feuern2("PLAYER_LOGIN")
        local k2 = S2.oberflaeche.minimapknopf.knopf
        wahr("6 kein Knopf im zweiten Lauf", k2 ~= nil)
        if k2 then
            local _, _, _, xx, yy = Anker(k2)
            local ex, ey = PunktVon(gemerkt)
            nahe("6 gespeicherter Winkel nicht wiederhergestellt (x)", xx, ex)
            nahe("6 gespeicherter Winkel nicht wiederhergestellt (y)", yy, ey)
        end
    end
end

-------------------------------------------------
-- 7. Ohne Atlas und ohne Flächen wird er trotzdem gebaut
--
-- WAS SICH MIT 0.52.1 VERSCHOB: die Platte hängt nicht mehr am
-- Atlas, sondern an zwei DATEIEN auf zwei Flächen. "Kein Atlas"
-- trifft sie darum gar nicht mehr -- der Ring steht, nur das Symbol
-- fällt auf den Buchstaben. Dass das hier so DASTEHT und nicht
-- stillschweigend grün ist, ist der halbe Zweck dieses Abschnitts.
-------------------------------------------------
do
    local S7, u7, welt7, Feuern7 = Laden({keinAtlas = true})
    local M7 = S7.oberflaeche.minimapknopf
    Feuern7("PLAYER_LOGIN")
    local k7 = M7.knopf
    wahr("7 ohne Atlas kein Knopf", k7 ~= nil)
    if k7 then
        wahr("7 ohne Atlas nicht gezeigt", k7:IsShown())
        pruefe("7 Platte ohne Atlas", M7.zustand.platte, "ring")
        pruefe("7 Ringdatei ohne Atlas",
            M7.zustand.ring and M7.zustand.ring:GetTexture(), RING_DATEI)
        -- Seit 0.91.4 hängt auch das Symbol nicht mehr am Atlas.
        pruefe("7 Symbol ohne Atlas", M7.zustand.symbol, "logo")
        -- Er liegt trotzdem richtig.
        local punkt, bezug, _, x, y = Anker(k7)
        pruefe("7 Anker ohne Atlas", punkt, "CENTER")
        pruefe("7 Bezug ohne Atlas", bezug, u7.Minimap)
        local sx, sy = PunktVon(200)
        nahe("7 x ohne Atlas", x, sx)
        nahe("7 y ohne Atlas", y, sy)
    end
end

-- UND WARUM HIER KEIN DRITTER FALL STEHT (0.52.1). Bis 0.52.0 fiel
-- die Platte auf A.Rundrahmen zurück, und der Fall war über einen
-- fehlenden Atlas zu erreichen. Jetzt hängt sie an zwei Flächen mit
-- SetTexture -- und A.Rundrahmen legt seine eigenen Flächen mit
-- demselben SetTexture. Der Rückfall ist darum gestrichen (siehe
-- PlatteLegen), und ein Lauf, der ihn nachstellen wollte, müsste
-- einen Client bauen, dessen Flächen kein SetTexture tragen: so
-- einen gibt es nicht, und an Kern/Aussehen.lua:314 würde er beim
-- Laden werfen, lange bevor dieser Knopf gebaut wird. Was bleibt --
-- der Riegel selbst, der statt eines Wegs "nichts" zurückgibt -- ist
-- kein Pfad, sondern ein Schutz vor einem Aufruf auf nil.

-------------------------------------------------
-- 8. Ohne Minimaprahmen wirft nichts
-------------------------------------------------
do
    local S8, u8, welt8, Feuern8 = Laden({ohneMinimap = true})
    local M8 = S8.oberflaeche.minimapknopf
    pruefe("8 Minimap in der Stube doch vorhanden", u8.Minimap, nil)
    laeuft("8 PLAYER_LOGIN ohne Minimap", Feuern8, "PLAYER_LOGIN")
    pruefe("8 Karte gemeldet, obwohl keine da ist", M8.zustand.karte, false)
    pruefe("8 Knopf gebaut, obwohl keine Karte da ist", M8.knopf, nil)
    pruefe("8 Aufbauen liefert einen Knopf", M8.Aufbauen(), nil)
    pruefe("8 Stellen gelingt ohne Karte", M8.Stellen(), false)
    laeuft("8 Mitführen ohne Karte", M8.Mitfuehren)
    laeuft("8 Bericht ohne Karte", M8.Bericht)
    local zeilen = M8.Bericht()
    local sagtEs = false
    for _, z in ipairs(zeilen) do if z:match("FEHLT") then sagtEs = true end end
    wahr("8 der Bericht sagt nicht, dass der Rahmen fehlt", sagtEs)
end

-------------------------------------------------
-- 9. Das Hinweisfenster
-------------------------------------------------
if k then
    local tipp = u.GameTooltip
    wahr("9 kein GameTooltip in der Stube", tipp ~= nil)
    laeuft("9 OnEnter", k._skripte.OnEnter, k)
    if tipp then
        pruefe("9 Besitzer nicht der Knopf", tipp._besitzer, k)
        wahr("9 Hinweis nicht gezeigt", tipp:IsShown())
        local zeilen = tipp._zeilen or {}
        pruefe("9 erste Zeile ist nicht der Name", zeilen[1], S.NAME)
        local links, rechts, ziehen = false, false, false
        for _, z in ipairs(zeilen) do
            if type(z) == "string" then
                if z:match("Links") then links = true end
                if z:match("Rechts") then rechts = true end
                if z:match("Ziehen") then ziehen = true end
            end
        end
        wahr("9 keine Zeile zum Linksklick", links)
        wahr("9 keine Zeile zum Rechtsklick", rechts)
        wahr("9 keine Zeile zum Ziehen", ziehen)
        laeuft("9 OnLeave", k._skripte.OnLeave, k)
        pruefe("9 Hinweis bleibt stehen", tipp:IsShown(), false)
    end
end

-- Ohne GameTooltip darf nichts werfen.
do
    local S9, u9, welt9, Feuern9 = Laden({ohneTooltip = true})
    pruefe("9 GameTooltip doch vorhanden", u9.GameTooltip, nil)
    Feuern9("PLAYER_LOGIN")
    local k9 = S9.oberflaeche.minimapknopf.knopf
    wahr("9 ohne Tooltip kein Knopf", k9 ~= nil)
    if k9 then
        laeuft("9 OnEnter ohne Tooltip", k9._skripte.OnEnter, k9)
        laeuft("9 OnLeave ohne Tooltip", k9._skripte.OnLeave, k9)
    end
end

-------------------------------------------------
-- 10. Die Klicks
-------------------------------------------------
if k then
    local F = S.oberflaeche.fenster
    local V = S.kern.verschieben

    -- Links: Fenster auf, noch ein Klick: zu.
    local klick = k._skripte.OnClick
    wahr("10 kein OnClick", type(klick) == "function")
    if type(klick) == "function" then
        -- Gemessen wird der ZUSTAND des Fensterrahmens, nicht der
        -- Aufruf: F.Zeigen gibt den Rahmen heraus, und ob er steht,
        -- sagt IsShown. Ein Linksklick, der ins Leere greift, wäre
        -- über den Aufruf allein nicht zu sehen.
        local fr = F.Zeigen()
        wahr("10 Fenster nicht zu bauen", fr ~= nil)
        if fr then
            wahr("10 Fenster nicht offen", fr:IsShown())
            laeuft("10 Linksklick", klick, k, "LeftButton")
            pruefe("10 Linksklick schließt das Fenster nicht", fr:IsShown(), false)
            laeuft("10 Linksklick zum zweiten Mal", klick, k, "LeftButton")
            pruefe("10 Linksklick öffnet das Fenster nicht", fr:IsShown(), true)
            F.Verstecken()
        end

        -- Rechts: Verschieben umschalten. Gemessen wird der ZUSTAND,
        -- nicht der Aufruf -- ein Rückruf, der ins Leere greift,
        -- wäre sonst grün.
        --
        -- SEIT 0.165.0 OEFFNET RECHTS EIN MENUE mit Schnellschaltern;
        -- "Verschieben" ist der erste. Der zweite Klick schließt es.
        local vorher = V.offen and true or false
        k._erzeuger, k._offen = nil, nil
        laeuft("10 Rechtsklick", klick, k, "RightButton")
        pruefe("10 Rechtsklick schaltet das Verschieben schon um",
            V.offen and true or false, vorher)
        wahr("10 Rechtsklick öffnet kein Menü",
            k._offen == true and type(k._erzeuger) == "function")
        -- Das Menü zeichnen lassen: eine Wurzel, die mitschreibt.
        local titel, haken = nil, {}
        local wurzel = {
            CreateTitle = function(_, text) titel = text end,
            CreateCheckbox = function(_, text, lesen, setzen)
                haken[#haken + 1] = {text = text, lesen = lesen, setzen = setzen}
            end,
        }
        if type(k._erzeuger) == "function" then
            laeuft("10 Erzeuger", k._erzeuger, k, wurzel)
        end
        pruefe("10 der Titel ist nicht der Name", titel, S.NAME)
        pruefe("10 nicht vier Schalter", #haken, 4)
        pruefe("10 nicht so viele wie M.SCHALTER", #haken, #M.SCHALTER)
        local Zg, Ak = S.rahmen.gruppenziel, S.module.aktionen
        local MESSEN = {
            function() return V.offen and true or false end,
            function() return Zg.An() end,
            function() return S.rahmen.gruppentanks.An() end,
            function() return Ak.An() end,
        }
        local TEXT = {"Unitframes verschieben", "Ziel des Mitglieds", "Tankfenster", "Aktionsliste"}
        for i, h in ipairs(haken) do
            pruefe("10 Schalter " .. i .. " heißt anders", h.text, TEXT[i])
            local war = MESSEN[i]()
            pruefe("10 Schalter " .. i .. ": der Haken sagt etwas anderes", h.lesen(), war)
            laeuft("10 Schalter " .. i .. " klicken", h.setzen)
            pruefe("10 Schalter " .. i .. " schaltet nicht um", MESSEN[i](), not war)
            pruefe("10 Schalter " .. i .. ": der Haken zieht nicht mit", h.lesen(), not war)
            -- NUR DIESER: die anderen bleiben, wo sie waren.
            for j = 1, #haken do
                if j ~= i and MESSEN[j]() ~= haken[j].lesen() then
                    melde("10 Schalter " .. i .. " verstellt Haken " .. j)
                end
            end
            laeuft("10 Schalter " .. i .. " zurück", h.setzen)
            pruefe("10 Schalter " .. i .. " schaltet nicht zurück", MESSEN[i](), war)
        end
        laeuft("10 Rechtsklick zum zweiten Mal", klick, k, "RightButton")
        pruefe("10 der zweite Rechtsklick schließt das Menü nicht", k._offen, false)
        pruefe("10 das Schließen schaltet das Verschieben um",
            V.offen and true or false, vorher)
        -- M.Schalten von außen, mit festem Wert und unbekanntem Schlüssel.
        pruefe("10 M.Schalten(aktionen, true)", M.Schalten("aktionen", true), true)
        pruefe("10 M.SchalterAn(aktionen)", M.SchalterAn("aktionen"), true)
        M.Schalten("aktionen", false)
        pruefe("10 M.SchalterAn(aktionen) nach aus", M.SchalterAn("aktionen"), false)
        pruefe("10 unbekannter Schalter lässt sich stellen", M.Schalten("gibtesnicht"), false)
        -- OHNE MENUESYSTEM bleibt es beim alten Rechtsklick.
        local merk = u.MenuUtil
        u.MenuUtil = nil
        laeuft("10 Rechtsklick ohne MenuUtil", klick, k, "RightButton")
        pruefe("10 ohne MenuUtil schaltet Rechts das Verschieben nicht um",
            V.offen and true or false, not vorher)
        laeuft("10 Rechtsklick ohne MenuUtil, zweiter", klick, k, "RightButton")
        u.MenuUtil = merk
    end
end

-------------------------------------------------
-- 11. Abschaltbar
-------------------------------------------------
do
    local S11, u11, welt11, Feuern11 = Laden()
    local M11 = S11.oberflaeche.minimapknopf
    Feuern11("PLAYER_LOGIN")
    local k11 = M11.knopf
    wahr("11 kein Knopf", k11 ~= nil)
    if k11 then
        pruefe("11 Umschalten gibt nicht aus", M11.Umschalten(false), false)
        pruefe("11 Knopf nach dem Abschalten noch gezeigt", k11:IsShown(), false)
        -- false, NICHT nil: Auffüllen zieht einen fehlenden Schlüssel
        -- nach, einen auf false nicht. Ein nil käme beim nächsten
        -- Anmelden als "an" zurück.
        pruefe("11 abgeschaltet als nil gespeichert",
            S11.kern.speicher.db["minimap"]["an"], false)
        pruefe("11 An() nach dem Abschalten", M11.An(), false)

        -- Das Abschalten ueberlebt das Anmelden.
        S11.kern.speicher.Auffuellen(S11.kern.speicher.db["minimap"],
            {["an"] = true, ["winkel"] = 200})
        pruefe("11 Auffüllen holt den abgeschalteten Knopf zurück",
            S11.kern.speicher.db["minimap"]["an"], false)

        -- Wieder an: derselbe Knopf, kein zweiter -- und er wird dabei
        -- auch NEU GESTELLT. Der Fall: der Winkel hat sich geändert,
        -- während der Knopf aus war (eine Hand in SanaDB, ein anderes
        -- Profil). Ohne das Stellen im Anwenden hängt er am alten
        -- Punkt, und nichts stößt eine Verbesserung mehr an.
        S11.kern.speicher.db["minimap"]["winkel"] = 300
        pruefe("11 Umschalten zurück", M11.Umschalten(true), true)
        do
            local _, _, _, x11, y11 = Anker(k11)
            local sx, sy = PunktVon(300)
            nahe("11 nach dem Einschalten nicht neu gestellt (x)", x11, sx)
            nahe("11 nach dem Einschalten nicht neu gestellt (y)", y11, sy)
        end
        wahr("11 Knopf nach dem Einschalten nicht gezeigt", k11:IsShown())
        wahr("11 ein ZWEITER Knopf entstanden", M11.knopf == k11)
        local wieviele = 0
        for _, f in ipairs(welt11.rahmen or {}) do
            if f._name == S11.PRAEFIX .. "MinimapButton" then
                wieviele = wieviele + 1
            end
        end
        pruefe("11 Anzahl der Minimapknoepfe", wieviele, 1)
    end

    -- Ein Stand, der von Anfang an "aus" sagt, baut gar keinen Knopf.
    local S11b, u11b, welt11b, Feuern11b = Laden()
    S11b.kern.speicher.Laden()
    S11b.kern.speicher.db["minimap"] = {["an"] = false, ["winkel"] = 200}
    Feuern11b("PLAYER_LOGIN")
    pruefe("11 abgeschaltet und doch gebaut",
        S11b.oberflaeche.minimapknopf.knopf, nil)
    local wieviele = 0
    for _, f in ipairs(welt11b.rahmen or {}) do
        if f._name == S11b.PRAEFIX .. "MinimapButton" then wieviele = wieviele + 1 end
    end
    pruefe("11 abgeschaltet: Anzahl der Knöpfe", wieviele, 0)
end

-------------------------------------------------
-- 12. Geschuetzte Geometrie
--
-- Der belegte Fall ist: der Minimaprahmen ist NICHT geschützt, also
-- geht die Geometrie sofort. Beide Wege gehören geprüft, und zwar
-- getrennt -- sonst misst die Prüfung nur den Rückfall.
-------------------------------------------------
do
    local S12, u12, welt12, Feuern12 = Laden()
    local M12 = S12.oberflaeche.minimapknopf
    local Kampf = S12.kern.kampf
    Feuern12("PLAYER_LOGIN")
    local k12 = M12.knopf
    wahr("12 kein Knopf", k12 ~= nil)
    if k12 then
        -- a) nicht geschützt, im Kampf: NICHTS wird aufgeschoben.
        welt12.kampf = true
        M12.WinkelSetzen(10)
        pruefe("12a im Kampf aufgeschoben, obwohl nicht geschützt",
            Kampf.offen["minimapknopf.stellen"], nil)
        local _, _, _, xa = Anker(k12)
        nahe("12a Knopf im Kampf nicht gestellt", xa, (PunktVon(10)))

        -- b) geschützt, im Kampf: aufgeschoben, Lage bleibt.
        k12._geschuetzt = true
        pruefe("12b Geschützt() sagt nein", M12.Geschuetzt(), true)
        M12.WinkelSetzen(90)
        wahr("12b nicht aufgeschoben",
            type(Kampf.offen["minimapknopf.stellen"]) == "function")
        local _, _, _, xb, yb = Anker(k12)
        nahe("12b Lage im Kampf doch geändert", xb, (PunktVon(10)))
        pruefe("12b gespeichert wurde trotzdem",
            S12.kern.speicher.db["minimap"]["winkel"], 90)

        -- c) Kampf vorbei: nachgeholt.
        welt12.kampf = false
        Feuern12("PLAYER_REGEN_ENABLED")
        pruefe("12c nicht abgeraeumt", Kampf.offen["minimapknopf.stellen"], nil)
        local _, _, _, xc, yc = Anker(k12)
        local sx, sy = PunktVon(90)
        nahe("12c x nach dem Kampf", xc, sx)
        nahe("12c y nach dem Kampf", yc, sy)

        -- d) Dasselbe für das Zeigen und Verstecken.
        welt12.kampf = true
        M12.Umschalten(false)
        wahr("12d Anwenden nicht aufgeschoben",
            type(Kampf.offen["minimapknopf.anwenden"]) == "function")
        wahr("12d im Kampf doch versteckt", k12:IsShown())
        welt12.kampf = false
        Feuern12("PLAYER_REGEN_ENABLED")
        pruefe("12d nach dem Kampf nicht versteckt", k12:IsShown(), false)
    end
end

-------------------------------------------------
-- Den Minimaphaken auf einer Seite finden und bedienen
--
-- BEIDE WEGE: mit Blizzards SettingsCheckboxTemplate ist es ein
-- CheckButton (halter.haken, _gehakt), ohne sie (KARG=1) ein Knopf,
-- der seinen Zustand im Text trägt ("[x] " / "[  ] "). Eine Prüfung,
-- die nur den einen Weg kennt, prüft den kargen Client nicht.
--
-- GEFUNDEN WIRD UEBER DIE BESCHRIFTUNG, nicht über die Reihenfolge:
-- sonst zeigt die Prüfung auf einen anderen Haken, sobald die Seite
-- umgestellt wird.
local function Beschriftung(b)
    if b.text and type(b.text._text) == "string" then return b.text._text end
    local k = b.knopf
    if k and type(k._text) == "string" then return k._text end
    if k and k.sanaText and type(k.sanaText._text) == "string" then
        return k.sanaText._text
    end
    return nil
end

local function HakenFinden(w)
    for _, f in ipairs(w.rahmen or {}) do
        if f.haken or f.knopf then
            local t = Beschriftung(f)
            if type(t) == "string" and t:match("Minimap") then return f end
        end
    end
    return nil
end

local function HakenZeigt(b)
    if b.haken then return b.haken._gehakt and true or false end
    local t = Beschriftung(b)
    if type(t) ~= "string" then return nil end
    return t:find("[x]", 1, true) ~= nil
end

local function HakenKlicken(b, wert)
    if b.haken then
        local h = b.haken
        -- Blizzard setzt den neuen Zustand VOR OnClick; also hier auch.
        h._gehakt = wert and true or false
        h._skripte.OnClick(h)
        return true
    end
    local k = b.knopf
    if not (k and k._skripte and k._skripte.OnClick) then return false end
    if HakenZeigt(b) ~= (wert and true or false) then k._skripte.OnClick(k) end
    return true
end

-------------------------------------------------
-- 13. Der Haken auf der Seite "anordnen"
-------------------------------------------------
do
    local S13, u13, welt13, Feuern13 = Laden()
    local M13 = S13.oberflaeche.minimapknopf
    local F = S13.oberflaeche.fenster
    Feuern13("PLAYER_LOGIN")
    wahr("13 Seite anordnen nicht zu öffnen", F.Oeffnen("anordnen"))
    local seite = F.seiten["anordnen"]
    wahr("13 keine Seite anordnen", seite ~= nil)
    if seite and seite.inhalt then
        local hoch = -(seite.inhalt._sanaY or 0)
        print(string.format("   Seite anordnen  Höhe %3d von 440", hoch))
        if hoch > 440 then
            melde("13 Seite anordnen ist " .. hoch .. " hoch, nutzbar sind 440")
        end
    end

    local haken = HakenFinden(welt13)
    wahr("13 kein Haken mit Minimap in der Beschriftung", haken ~= nil)
    if haken then
        -- SEIT 0.35.0 GIBT ES NUR NOCH EINEN WEG, und das ist die
        -- Behauptung: auch der karge Client bekommt denselben
        -- CheckButton, nicht mehr einen Knopf mit "[x]" im Text.
        -- Vorher stand hier eine Verzweigung nach KARG -- sie ist das
        -- Beste am Umbau, und darum steht jetzt in BEIDEN Welten
        -- dieselbe Zeile.
        wahr("13 der Haken ist kein CheckButton mehr", haken.haken ~= nil)
        pruefe("13 DER HAKEN NIMMT WIEDER EINE BLIZZARD-VORLAGE",
            haken.haken._vorlage, nil)
        pruefe("13 Haken zeigt nicht an", HakenZeigt(haken), true)
        -- Klicken: der Haken muss den Knopf wirklich abschalten.
        wahr("13 Haken nicht zu klicken", HakenKlicken(haken, false))
        pruefe("13 Haken schaltet den Knopf nicht ab", M13.An(), false)
        wahr("13 Knopf nach dem Haken noch gezeigt",
            not (M13.knopf and M13.knopf:IsShown()))
        -- Und was er danach ANZEIGT, muss auch stimmen.
        if type(haken.Auffrischen) == "function" then haken.Auffrischen() end
        pruefe("13 Haken zeigt nach dem Abschalten weiter an",
            HakenZeigt(haken), false)
        wahr("13 Haken nicht zurück zu klicken", HakenKlicken(haken, true))
        pruefe("13 Haken schaltet nicht wieder an", M13.An(), true)
        wahr("13 Knopf nach dem Wiedereinschalten nicht gezeigt",
            M13.knopf and M13.knopf:IsShown())
    end
end

-- Und ohne die Datei muss die Seite trotzdem aufgehen: das ist der
-- Stand, solange der TOC-Eintrag fehlt.
do
    local nurToc = OhneNeue(TOC)
    local welt14 = Welt()
    local ok, S14 = pcall(Stube.Laden, WURZEL, nurToc, welt14)
    wahr("14 Laden ohne die neue Datei wirft", ok)
    if ok and S14 then
        pruefe("14 Minimapknopf doch geladen",
            S14.oberflaeche.minimapknopf, nil)
        for _, f in ipairs(welt14.rahmen or {}) do
            if f._ereignisse and f._ereignisse["PLAYER_LOGIN"] and f._skripte
                and f._skripte.OnEvent then
                pcall(f._skripte.OnEvent, f, "PLAYER_LOGIN")
            end
        end
        local F14 = S14.oberflaeche.fenster
        wahr("14 Seite anordnen ohne die Datei nicht zu öffnen",
            F14.Oeffnen("anordnen"))
        local haken = HakenFinden(welt14)
        wahr("14 kein Minimaphaken ohne die Datei", haken ~= nil)
        if haken then
            pruefe("14 Haken steht auf an, obwohl es den Knopf nicht gibt",
                HakenZeigt(haken), false)
            -- Und ein Klick darauf darf nicht werfen.
            wahr("14 Klick ohne die Datei", HakenKlicken(haken, true))
        end
    end
end

-------------------------------------------------
-- 15. Der Bericht
-------------------------------------------------
do
    local zeilen = M.Bericht()
    wahr("15 Bericht ist keine Liste", type(zeilen) == "table")
    wahr("15 Bericht ist leer", #zeilen > 0)
    for i, z in ipairs(zeilen) do
        if type(z) ~= "string" then melde("15 Berichtszeile " .. i .. " ist kein Text") end
    end
end

print(fehler == 0 and "minimap_dry: alles gut" or ("minimap_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
