--[[
Trockenlauf: DIE GLOBALE SKALA DER SANA-RAHMEN (0.22.0).

Verlangt war ein Regler, der alle Sana-Rahmen skaliert, mit einem aus
der Bildschirmauflösung abgeleiteten Vorschlag -- die Technik aus dem
EIGENEN Vorgänger (Libs/PixelPerfect.lua:37-59), in Sanas
Begriffen neu gebaut.

Was HIER steht:

  * der gerechnete Vorschlag für 1080p, 1440p und 2160p, und die
    Schwellen dazwischen auf den Punkt;
  * die Grenzen klemmen an BEIDEN Enden, und beide Enden sind
    erreichbar;
  * die Skala von UIParent geht in den Vorschlag ein (sonst wäre er
    bei einer abweichenden Benutzeroberflächen-Skala um genau diesen
    Faktor falsch);
  * ein Client OHNE GetPhysicalScreenSize bekommt einen brauchbaren
    Rückfall, und zwar ohne zu werfen;
  * die Vorgabe ist 1, gemessen gegen Sp.Laden auf einer LEEREN
    Datenbank (Regel 11), und sie steht ausdrücklich da (Regel 9);
  * die Skala kommt an allen SIEBEN Rahmen an -- an den sechs Haltern
    selbst und am Ziel des Mitglieds über die Elternkette;
  * das Einstellungsfenster bleibt bei 1;
  * im Kampf wird aufgeschoben, je Rahmen mit EIGENEM Schlüssel, und
    danach nachgeholt;
  * eine gespeicherte Position ÜBERLEBT einen Skalenwechsel: der
    Versatz wird mit alt/neu umgerechnet, und das Produkt aus Versatz
    und wirksamer Skala -- also der Ort auf dem Schirm -- bleibt
    gleich;
  * Kern/Pixel rastet unter einer Skala ungleich 1 auf das RICHTIGE
    Gitter (Blizzards eigene Rechnung aus PixelUtil), und mit Skala 1
    rechnet es Zeile für Zeile wie vorher;
  * der Regler und der Knopf "Empfohlen" auf der Seite "Anordnen"
    schreiben wirklich.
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
local function nah(t, ist, soll, toleranz)
    if type(ist) ~= "number" or math.abs(ist - soll) > (toleranz or 1e-9) then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet etwa " .. tostring(soll))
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
local KARG = os.getenv("KARG") == "1"
local DATEIEN = AusToc(TOC)

local function Vorhanden()
    return {
        ["player"] = true, ["target"] = true, ["targettarget"] = true,
        ["focus"] = true, ["pet"] = true,
        ["party1"] = true, ["party2"] = true, ["party3"] = true,
        ["party4"] = true,
        ["target"] = true, ["party1target"] = true,
        ["party2target"] = true, ["party3target"] = true,
        ["party4target"] = true,
    }
end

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
    print("skala_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

Feuern(welt, "PLAYER_LOGIN")
Feuern(welt, "PLAYER_ENTERING_WORLD")

local Sk = S.kern.skala
local Sp = S.kern.speicher
local P = S.kern.pixel
local V = S.kern.verschieben
local Kampf = S.kern.kampf
local F = S.oberflaeche.fenster

if type(Sk) ~= "table" then
    melde("0 Kern/Skala.lua hat sich nicht angemeldet")
    print("skala_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

-------------------------------------------------
-- 1. Der Rechenweg
--
-- EINE STELLE: die Formel steht in Kern/Skala.lua, der Quotient
-- 768/vRes in Kern/Pixel.Faktor. Hier wird sie gemessen und NICHT
-- nachgerechnet -- eine Prüfung, die die Formel abschreibt, prüft nur
-- die Abschrift.
-------------------------------------------------
pruefe("1 Schirmmass abfragbar", S.kern.kann.schirmmass, true)
nah("1 Faktor bei 1440p", P.Faktor(), 768 / 1440)

-- Die drei Auflösungen, nach denen gefragt war. Die ERWARTETEN ZAHLEN
-- stehen als Literale da und nicht als Rechnung: so schlägt es an,
-- wenn sich die Formel ändert.
local FAELLE = {
    {{1920, 1080}, 0.71},   -- 768/1080 = 0,7111 >= 0,71 -> Aufschlag 1
    {{2560, 1440}, 0.64},   -- 768/1440 = 0,5333 >= 0,53 -> Aufschlag 1,2
    {{3840, 2160}, 0.60},   -- 768/2160 = 0,3556          -> Aufschlag 1,7
}
for _, fall in ipairs(FAELLE) do
    welt.schirmPhysisch = fall[1]
    pruefe("1 Vorschlag bei " .. fall[1][2] .. "p", Sk.Vorschlag(), fall[2])
end

-- DIE SCHWELLEN AUF DEN PUNKT. Ohne das wäre "p >= 0,71" von
-- "p > 0,71" nicht zu unterscheiden, und eine Auflösung genau auf der
-- Kante bekäme den falschen Aufschlag.
pruefe("1 Aufschlag genau auf 0,71", Sk.Aufschlag(0.71), 1)
pruefe("1 Aufschlag knapp darunter", Sk.Aufschlag(0.70), 1.2)
pruefe("1 Aufschlag genau auf 0,53", Sk.Aufschlag(0.53), 1.2)
pruefe("1 Aufschlag knapp darunter", Sk.Aufschlag(0.52), 1.7)
-- Kein Wahrheitstest auf einem Wert, der geheim sein darf.
pruefe("1 Aufschlag ohne Zahl", Sk.Aufschlag(nil), Sk.STUFE_REST)
pruefe("1 Aufschlag mit Geheimwert", Sk.Aufschlag("GEHEIM"), Sk.STUFE_REST)

-- 1b. DIE GRENZEN KLEMMEN, und beide Enden sind ERREICHBAR. Eine
-- Grenze, die auf keinem Lauf greift, ist unbelegt.
welt.schirmPhysisch = {400, 300}       -- 768/300 = 2,56
pruefe("1 obere Grenze klemmt nicht", Sk.Vorschlag(), Sk.MAX)
welt.schirmPhysisch = {17760, 10000}   -- 768/10000 = 0,0768, mal 1,7
pruefe("1 untere Grenze klemmt nicht", Sk.Vorschlag(), Sk.MIN)

-- 1c. DIE SKALA VON UIParent GEHT EIN. SetScale setzt eine ORTLICHE
-- Skala; wirksam wird eigen * eltern. Gegenprobe gegen 0,64: ohne die
-- Division käme bei 1440p dieselbe Zahl heraus wie mit Eltern-Skala 1.
welt.schirmPhysisch = {2560, 1440}
u.UIParent._skala = 0.5
pruefe("1 Eltern-Skalierung geht nicht in den Vorschlag ein",
    Sk.Vorschlag(), 1.28)
wahr("1 der Vorschlag ist derselbe wie mit Eltern-Skalierung 1",
    Sk.Vorschlag() ~= 0.64)
u.UIParent._skala = nil
pruefe("1 Vorschlag wieder bei Eltern-Skalierung 1", Sk.Vorschlag(), 0.64)

-- 1d. Das Gitter des Reglers und das des Vorschlags sind DASSELBE.
pruefe("1 Klemmen rastet nicht auf Hundertstel", Sk.Klemmen(0.7123), 0.71)
pruefe("1 Klemmen rundet nicht auf", Sk.Klemmen(0.716), 0.72)
pruefe("1 Klemmen klemmt oben nicht", Sk.Klemmen(99), Sk.MAX)
pruefe("1 Klemmen klemmt unten nicht", Sk.Klemmen(-5), Sk.MIN)
-- Ein unlesbarer Wert darf NICHT auf Sk.MIN fallen: das halbierte
-- alles. 1 heißt "lass es, wie es ist".
pruefe("1 Klemmen mit Geheimwert", Sk.Klemmen("GEHEIM"), Sk.RETTUNG)
pruefe("1 Klemmen ohne Wert", Sk.Klemmen(nil), Sk.RETTUNG)
wahr("1 die Rettung ist Sk.MIN -- ein unlesbarer Wert halbiert alles",
    Sk.RETTUNG ~= Sk.MIN)
nah("1 der Schritt passt nicht zum Gitter", Sk.SCHRITT, 0.01)

-------------------------------------------------
-- 2. Die Vorgabe
--
-- GEMESSEN GEGEN Sp.Laden AUF EINER LEEREN DATENBANK und nicht gegen
-- Sk.Jetzt: Kern/Skala hat einen eigenen Rückfall (Sk.RETTUNG), und
-- der deckte die Lücke zu, fiele die Vorgabe in Kern/Speicher.lua weg
-- (Regel 11).
-------------------------------------------------
do
    local welt2 = Welt()
    local S2, u2 = Stube.Laden(WURZEL, DATEIEN, welt2)
    u2._G.SanaDB = nil
    S2.kern.speicher.Laden()
    local t = u2._G.SanaDB and u2._G.SanaDB["skala"]
    wahr("2 kein Abschnitt skala nach dem Laden", type(t) == "table")
    if type(t) == "table" then
        -- AUSDRUECKLICH DA (Regel 9), nicht bloss "nicht nil".
        wahr("2 der Schlüssel wert fehlt in den Vorgaben", t["wert"] ~= nil)
        pruefe("2 die Vorgabe ist nicht 1", t["wert"], 1)
    end

    -- Ein gespeicherter Wert wird vom Auffüllen NICHT überschrieben.
    t["wert"] = 1.5
    S2.kern.speicher.Laden()
    pruefe("2 Auffüllen ueberschreibt den gespeicherten Wert",
        u2._G.SanaDB["skala"]["wert"], 1.5)

    -- UND KEINE WANDERUNG: eine Datenbank aus 0.21.0 kennt den
    -- Abschnitt gar nicht, bekommt ihn mit 1 und ist damit
    -- unverändert -- eine Positionsangabe aus 0.21.0 bedeutet
    -- dasselbe wie vorher. Sp.Wandern darf daran nichts tun.
    local alt = {["gruppe"] = {["position"] = {"CENTER", "CENTER", 120, -80}}}
    S2.kern.speicher.Wandern(alt)
    pruefe("2 die Wanderung fasst eine Position an",
        alt["gruppe"]["position"][3], 120)
    pruefe("2 die Wanderung legt einen Skalenabschnitt an",
        alt["skala"], nil)
end

-------------------------------------------------
-- 3. Die Skala kommt an allen SIEBEN Rahmen an
--
-- SECHS HALTER hängen einzeln an UIParent (Rahmen/Gruppe.Halter und
-- die fünf aus Rahmen/Charakter). Der siebte, das Ziel des Mitglieds,
-- ist KIND seines Gruppenknopfes und erbt -- und genau DAS ist nur
-- messbar, weil die Attrappe GetEffectiveScale seit 0.22.0 die
-- Elternkette hochläuft.
-------------------------------------------------
pruefe("3 nicht sechs Griffe angemeldet", #V.griffe, 6)

local function Halter()
    local t = {}
    for _, eintrag in ipairs(V.griffe) do t[#t + 1] = eintrag.ziel end
    return t
end

pruefe("3 Skalierung vor dem Stellen", Sk.Jetzt(), 1)
pruefe("3 Stellen gibt den geklemmten Wert nicht", Sk.Stellen(1.5), 1.5)
pruefe("3 Skalierung nach dem Stellen", Sk.Jetzt(), 1.5)

for _, h in ipairs(Halter()) do
    pruefe("3 Skalierung nicht an " .. tostring(h:GetName()), h:GetScale(), 1.5)
end

-- DER SIEBTE RAHMEN. Der Gruppenknopf ist Kind des Halters, der
-- Zielknopf Kind des Gruppenknopfes -- beide tragen die wirksame
-- Skala, ohne dass sie einen eigenen Aufruf bekommen.
local G = S.rahmen.gruppe
local Zg = S.rahmen.gruppenziel
local knopf = G.knoepfe and G.knoepfe[1]
wahr("3 kein Gruppenknopf zum Messen", knopf ~= nil)
if knopf then
    pruefe("3 der Gruppenknopf hat eine EIGENE Skalierung bekommen",
        knopf:GetScale(), 1)
    nah("3 die Skalierung kommt nicht am Gruppenknopf an",
        knopf:GetEffectiveScale(), 1.5)
end

if type(Zg) == "table" and type(Zg.Stellen) == "function" then
    Zg.Stellen("an", true)
    Zg.Nachziehen()
    local zk = knopf and Zg.knoepfe and Zg.knoepfe[knopf]
    wahr("3 kein Zielknopf zum Messen", zk ~= nil)
    if zk then
        pruefe("3 der Zielknopf hat eine EIGENE Skalierung bekommen",
            zk:GetScale(), 1)
        nah("3 die Skalierung kommt nicht am Ziel des Mitglieds an",
            zk:GetEffectiveScale(), 1.5)
    end
end

-- JE RAHMENSCHLUESSEL AUS Sp.RAHMEN EINE MESSUNG, und zwar an einem
-- WIRKLICHEN Rahmen. Über Sp.RAHMEN und nicht über eine Abschrift:
-- kommt ein achter Rahmen dazu, fällt hier auf, dass niemand ihn
-- skaliert.
do
    local E = S.rahmen.charakter
    local gemessen = {}
    for _, schluessel in ipairs(Sp.RAHMEN) do
        local ziel
        if schluessel == "gruppe" then
            ziel = G.Halter()
        elseif schluessel == "gruppenziel" then
            ziel = knopf and Zg and Zg.knoepfe and Zg.knoepfe[knopf]
        elseif schluessel == "gruppentanks" then
            ziel = S.rahmen.gruppentanks
                and S.rahmen.gruppentanks.Halter()
        elseif schluessel == "boss" then
            -- Die Bossrahmen (0.137.0): ein Halter mit Griff "Bosse".
            ziel = S.rahmen.boss and S.rahmen.boss.Halter()
        elseif schluessel == "gruppenbegleiter" then
            -- Der Halter des Begleiterfensters (0.111.0): er meldet
            -- sich über V.Griff an wie der der Gruppe.
            ziel = S.rahmen.gruppenbegleiter
                and S.rahmen.gruppenbegleiter.Halter()
        else
            local r = E and E.rahmen and E.rahmen[schluessel]
            ziel = r and r.halter
        end
        if type(ziel) ~= "table" then
            melde("3 kein Rahmen zum Messen für " .. schluessel)
        else
            gemessen[#gemessen + 1] = schluessel
            nah("3 die Skalierung kommt nicht bei " .. schluessel .. " an",
                ziel:GetEffectiveScale(), 1.5)
        end
    end
    pruefe("3 nicht alle sieben Rahmen gemessen", #gemessen, #Sp.RAHMEN)
end

-- EIN RAHMEN, DEN ES BEIM STELLEN NOCH NICHT GAB, bekommt die Skala
-- beim Anlegen. Sonst haengte es an der Reihenfolge, ob ein Halter
-- skaliert ist -- und der Begleiterrahmen entsteht erst, wenn der
-- Nutzer ihn einschaltet.
do
    local E = S.rahmen.charakter
    local vorher = #V.griffe
    local probe = Stube.Attrappe("Frame", "ProbeSpaet")
    probe:SetParent(u.UIParent)
    probe:SetPoint("CENTER", u.UIParent, "CENTER", 10, -10)
    V.Griff(probe, "Probe", {})
    pruefe("3 der spaete Griff ist nicht angemeldet", #V.griffe, vorher + 1)
    pruefe("3 ein spaet angelegter Rahmen bekommt die Skalierung nicht",
        probe:GetScale(), 1.5)
    -- und wieder aus der Liste nehmen, damit die folgenden
    -- Abschnitte weiter mit sechs rechnen.
    table.remove(V.griffe)
end

-- EIN RAHMEN OHNE LESBAREN ANKER. Die Skala muss trotzdem ankommen,
-- der Aufruf darf nicht werfen, und es muss im BERICHT stehen -- ein
-- Rahmen, der danach verschoben sitzt, soll nicht STILL verschoben
-- sitzen. Ohne diese Probe wäre der ganze Zweig ungefahren.
do
    local ohne = Stube.Attrappe("Frame", nil)   -- und ohne Namen
    ohne:SetParent(u.UIParent)
    local vorher = Sk.ungelesen
    local ok = pcall(Sk.Anwenden, ohne, 1)
    wahr("3 Anwenden wirft auf einem Rahmen ohne Anker", ok)
    pruefe("3 die Skalierung kommt nicht an einem Rahmen ohne Anker an",
        ohne:GetScale(), 1.5)
    pruefe("3 ein unlesbarer Anker wird nicht gezählt",
        Sk.ungelesen, vorher + 1)
    -- Ein namenloser Rahmen bekommt trotzdem einen EIGENEN Schlüssel.
    local ohne2 = Stube.Attrappe("Frame", nil)
    wahr("3 zwei namenlose Rahmen teilen einen Schlüssel",
        Sk.Schluessel(ohne) ~= Sk.Schluessel(ohne2))
    wahr("3 der Schlüssel eines namenlosen Rahmens heißt nicht skala:",
        Sk.Schluessel(ohne):sub(1, 6) == "skala:")
end

-- WER SICH SPAET ANMELDET, bekommt die schon angemeldeten Griffe
-- nachgereicht. Ohne das haengte es an der Ladereihenfolge, ob ein
-- Halter überhaupt eine Skala sieht -- und eine Reihenfolge-
-- abhaengigkeit nimmt man weg, statt sie richtigzustellen (Regel 5).
do
    local gesehen = {}
    pruefe("3 BeiAnmeldung nimmt die Funktion nicht an",
        V.BeiAnmeldung(function(eintrag) gesehen[#gesehen + 1] = eintrag end),
        true)
    pruefe("3 eine spaete Anmeldung bekommt die alten Griffe nicht",
        #gesehen, #V.griffe)
    pruefe("3 BeiAnmeldung nimmt etwas an, das keine Funktion ist",
        V.BeiAnmeldung("nein"), false)
    table.remove(V.anmeldungen)
end

-- GEGENPROBE: DAS EINSTELLUNGSFENSTER BLEIBT BEI 1. Entschieden und
-- begründet in Kern/Skala.lua: der Regler steht IM Fenster, und der
-- Designer skaliert seine Vorschau selbst.
F.Umschalten(true)
wahr("3 Fenster nicht gebaut", F.rahmen ~= nil)
if F.rahmen then
    pruefe("3 das Fenster ist mitskaliert", F.rahmen:GetScale(), 1)
    nah("3 das Fenster ist wirksam mitskaliert",
        F.rahmen:GetEffectiveScale(), 1)
end

-- GEGENPROBE AUF DIE ATTRAPPE SELBST: läuft GetEffectiveScale die
-- Elternkette WIRKLICH hoch? Ohne diese Zeile wäre "die Skala kommt
-- an" auch mit einer Attrappe wahr, die glatt 1 zurückgibt -- genau
-- der Fehler, der in 0.20.1 bei IsVisible drin war.
do
    local a = Stube.Attrappe("Frame", "ProbeOben")
    local b = Stube.Attrappe("Frame", "ProbeUnten")
    b:SetParent(a)
    a:SetScale(2)
    b:SetScale(3)
    pruefe("3 die Attrappe rechnet die Elternkette nicht",
        b:GetEffectiveScale(), 6)
    pruefe("3 die Attrappe gibt die eigene Skalierung falsch", b:GetScale(), 3)
end

-------------------------------------------------
-- 4. Im Kampf wird aufgeschoben
--
-- SetScale ist IsProtectedFunction (SimpleFrameAPIDocumentation.lua
-- :1470-1474). Die Halter sind ungeschützt, es wäre also frei --
-- aufgeschoben wird trotzdem, weil unbelegt ist, ob ein Rahmen, der
-- einen geschützten Knopf TRAEGT, dafür als geschützt zählt. Die
-- Begründung steht in Kern/Skala.lua.
-------------------------------------------------
welt.kampf = true
pruefe("4 Stellen schreibt im Kampf nicht in SanaDB", Sk.Stellen(1.8), 1.8)
pruefe("4 der gestellte Wert ist im Kampf nicht zu lesen", Sk.Jetzt(), 1.8)
for _, h in ipairs(Halter()) do
    pruefe("4 die Skalierung kam im Kampf doch an " .. tostring(h:GetName()),
        h:GetScale(), 1.5)
end
do
    local n, stellen = 0, 0
    for schluessel in pairs(Kampf.offen) do
        if schluessel == Sk.SCHLUESSEL_STELLEN then
            stellen = stellen + 1
        elseif type(schluessel) == "string"
            and schluessel:sub(1, 6) == "skala:" then
            n = n + 1
        end
    end
    -- JE RAHMEN EIN EIGENER SCHLUESSEL: mit einem gemeinsamen bliebe
    -- genau EIN Rahmen übrig, und fünf behielten ihre alte Skala.
    pruefe("4 nicht sieben eigene Rahmenschluessel vorgemerkt", n, 9)  -- 9 seit 0.137.0: der Halter der Bosse;  -- 8 seit 0.118.0: der Halter des Tankfensters
    -- DAZU GENAU EINER für das Auffrischen der Teile am Knopf, und
    -- EINER und nicht sechs: es geht an ALLE Knöpfe, nicht an einen
    -- Halter. Die Folge selbst misst Pruefung/naht_dry.lua.
    pruefe("4 das Auffrischen der Teile ist nicht vorgemerkt", stellen, 1)
end
welt.kampf = false
Kampf.Nachholen()
for _, h in ipairs(Halter()) do
    pruefe("4 die Skalierung wurde nach dem Kampf nicht nachgeholt an "
        .. tostring(h:GetName()), h:GetScale(), 1.8)
end

-- GEGENPROBE: die Attrappe WIRFT, wenn SetScale im Kampf einen
-- geschützten Rahmen trifft. Ohne das wäre "Sana skaliert die Halter
-- und nicht die Knöpfe" nicht messbar.
do
    local g = Stube.Attrappe("Frame", "ProbeGeschuetzt")
    g._geschuetzt = true
    -- Stube.welt UND NICHT welt: Stube.Attrappe liegt außerhalb von
    -- Stube.Umgebung und kennt nur die EINE Welt, die zuletzt geladen
    -- wurde. Abschnitt 2 hat einen zweiten Stand geladen, also ist
    -- welt.kampf hier nicht mehr die Welt der Attrappe. (Der Code des
    -- Addons merkt davon nichts: InCombatLockdown schließt über die
    -- richtige Welt.)
    Stube.welt.kampf = true
    Stube.verbotErwartet = true         -- bestellt: die Wache selbst
    local ok = pcall(g.SetScale, g, 1.5)
    Stube.verbotErwartet = nil
    Stube.welt.kampf = nil
    wahr("4 die Attrappe lässt SetScale im Kampf auf einem"
        .. " geschützten Rahmen durch", ok == false)
    local ok2 = pcall(g.SetScale, g, 1.5)
    wahr("4 die Attrappe wirft auch außerhalb des Kampfes", ok2)
    -- scale ist Nilable = false -- das Spiel wirft, die Attrappe auch.
    wahr("4 die Attrappe nimmt SetScale(nil) an",
        pcall(g.SetScale, g, nil) == false)
end

-------------------------------------------------
-- 5. Eine gespeicherte Position ueberlebt den Skalenwechsel
--
-- DIE HEIKELSTE STELLE DER RUNDE. SetPoint rechnet den Versatz in den
-- EINHEITEN DES VERANKERTEN RAHMENS: derselbe Versatz bedeutet unter
-- Skala 1,8 also 1,8 mal so weit. Ohne Gegenrechnung fände jeder, der
-- seine Rahmen gelegt hat, sie nach einem Skalenwechsel verschoben.
--
-- GEMESSEN WIRD AN BEIDEN ENDEN: am gespeicherten Versatz in SanaDB
-- (der muss den nächsten Anmeldevorgang überleben) UND am lebenden
-- Anker des Rahmens.
--
-- Der ORT AUF DEM SCHIRM ist das Produkt aus Versatz und wirksamer
-- Skala. Das Produkt wird hier gerechnet und nicht gemessen: die
-- Attrappe rechnet in SetPoint OHNE Skala (ihr _links ist eine Zahl
-- in Rahmeneinheiten, keine Bildschirmkoordinate), und das ist die
-- eine Stelle, an der sie weniger kann als das Spiel. Die Regel, aus
-- der das Produkt folgt, ist belegt (PixelUtil.SetPoint gibt
-- GetNearestPixelSize ausdrücklich region:GetEffectiveScale() mit,
-- PixelUtil.lua:56-61) -- dass sie hier gerechnet wird, steht dafür
-- ausdrücklich da.
-------------------------------------------------
do
    local halter = G.Halter()
    local e = G.Einstellung()
    -- Erst auf eine saubere Skala, dann legen: so ist der Ausgangswert
    -- bekannt.
    Sk.Stellen(1)
    e["position"] = nil
    halter:ClearAllPoints()
    halter:SetPoint("CENTER", u.UIParent, "CENTER", 120, -80)
    -- Über den Griff legen, nicht von Hand in die Datenbank: so
    -- läuft die Probe durch den Weg, den der Nutzer nimmt.
    V.Umschalten(true)
    local griff = V.griffe[1].griff
    griff._skripte["OnDragStart"]()
    griff._skripte["OnDragStop"]()
    V.Umschalten(false)
    pruefe("5 Position nicht über den Griff gespeichert",
        e["position"] and e["position"][3], 120)

    local vorherSkala = Sk.Jetzt()
    local ortX = 120 * vorherSkala
    local ortY = -80 * vorherSkala

    pruefe("5 Stellen auf 2 gibt nicht 2", Sk.Stellen(2), 2)

    -- a) der GESPEICHERTE Versatz ist mit alt/neu umgerechnet
    nah("5 der gespeicherte Versatz x wurde nicht umgerechnet",
        e["position"][3], 120 * vorherSkala / 2, 1e-9)
    nah("5 der gespeicherte Versatz y wurde nicht umgerechnet",
        e["position"][4], -80 * vorherSkala / 2, 1e-9)

    -- b) der LEBENDE Anker ebenso -- bis auf die Pixelrundung, die
    -- Kern/Pixel unter der NEUEN Skala vornimmt.
    local punkt, _, bezugPunkt, x, y = halter:GetPoint(1)
    pruefe("5 der Punkt hat sich geändert", punkt, "CENTER")
    pruefe("5 der Bezugspunkt hat sich geändert", bezugPunkt, "CENTER")
    local gitter = P.Faktor() / 2
    nah("5 der lebende Anker x wurde nicht umgerechnet",
        x, 120 * vorherSkala / 2, gitter)
    nah("5 der lebende Anker y wurde nicht umgerechnet",
        y, -80 * vorherSkala / 2, gitter)
    -- Das Vorzeichen muss bleiben -- genau dort steckte in 0.3.0 ein
    -- Fehler in der Pixelrundung.
    wahr("5 der negative Versatz wurde positiv", y < 0)

    -- c) DER ORT AUF DEM SCHIRM IST DERSELBE.
    nah("5 der Rahmen ist auf dem Schirm gewandert (x)",
        x * halter:GetEffectiveScale(), ortX, P.Faktor())
    nah("5 der Rahmen ist auf dem Schirm gewandert (y)",
        y * halter:GetEffectiveScale(), ortY, P.Faktor())

    -- d) UND ZURUECK. Zweimal wechseln darf nichts verlieren.
    Sk.Stellen(vorherSkala)
    nah("5 der Rückweg kommt nicht beim alten Versatz heraus",
        e["position"][3], 120, 1e-9)
    nah("5 der Rückweg kommt nicht beim alten Versatz heraus (y)",
        e["position"][4], -80, 1e-9)

    -- e) DIE ALTE DREITEILIGE FORM {punkt, x, y} muss auch umgerechnet
    -- werden -- V.Stellen liest sie weiter, und wer nur die neue
    -- kennt, rechnet am Punktnamen herum.
    local alt = {["position"] = {"TOPLEFT", 40, -60}}
    Sk.PositionUmrechnen(alt, 0.5)
    pruefe("5 die alte Form: der Punktname wurde angefasst",
        alt["position"][1], "TOPLEFT")
    nah("5 die alte Form: x nicht umgerechnet", alt["position"][2], 20)
    nah("5 die alte Form: y nicht umgerechnet", alt["position"][3], -30)

    -- f) GEGENPROBE: ohne gespeicherte Position darf nichts
    -- geschrieben werden -- und der Aufruf darf nicht werfen.
    local leer = {}
    pruefe("5 ohne Position wird doch umgerechnet",
        Sk.PositionUmrechnen(leer, 0.5), false)
    pruefe("5 ohne Position entsteht ein Schlüssel", leer["position"], nil)
    pruefe("5 eine kaputte Position wird angefasst",
        Sk.PositionUmrechnen({["position"] = {"CENTER"}}, 0.5), false)
end

-------------------------------------------------
-- 6. Ein Client OHNE GetPhysicalScreenSize
--
-- Dieselbe Sorgfalt wie bei GetMinimapShape, das es gar nicht gibt:
-- GetPhysicalScreenSize steht zwar in beiden Quellbäumen, aber ein
-- roher Aufruf einer Funktion, die es nicht gibt, bricht das Addon in
-- der VIERTEN geladenen Datei ab -- also vor allem anderen.
-------------------------------------------------
do
    local welt6 = Welt({ohneSchirmmass = true})
    local ok6, S6 = pcall(Stube.Laden, WURZEL, DATEIEN, welt6)
    wahr("6 ein Client ohne GetPhysicalScreenSize lädt nicht: "
        .. tostring(S6), ok6)
    if ok6 then
        Feuern(welt6, "PLAYER_LOGIN")
        Feuern(welt6, "PLAYER_ENTERING_WORLD")
        pruefe("6 Kann.schirmmass meldet die Funktion trotzdem",
            S6.kern.kann.schirmmass, false)
        pruefe("6 Faktor ohne Schirmmass", S6.kern.pixel.Faktor(), 1)
        -- 1 >= 0,71 -> Aufschlag 1, geteilt durch die Eltern-Skala 1.
        -- Brauchbar heißt hier: "lass es, wie es ist".
        pruefe("6 Vorschlag ohne Schirmmass", S6.kern.skala.Vorschlag(), 1)
        -- Und die Pixelrundung muss weiter rechnen, nicht bloss nicht
        -- werfen: ohne Schirmmass ist ein Bildpunkt eine Einheit.
        pruefe("6 Runde ohne Schirmmass", S6.kern.pixel.Runde(-60), -60)
        pruefe("6 RundeGroesse ohne Schirmmass",
            S6.kern.pixel.RundeGroesse(0), 1)
        -- Der Regler muss trotzdem stellen.
        pruefe("6 Stellen ohne Schirmmass", S6.kern.skala.Stellen(1.3), 1.3)
        local n = 0
        for _, eintrag in ipairs(S6.kern.verschieben.griffe) do
            if eintrag.ziel:GetScale() == 1.3 then n = n + 1 end
        end
        pruefe("6 die Skalierung kommt ohne Schirmmass nicht an", n, 6)
    end
end

-------------------------------------------------
-- 7. Das Bildpunktgitter unter einer Skala ungleich 1
--
-- Eine Skala ungleich 1 ändert, WAS EIN BILDPUNKT IST. Blizzards
-- eigene Rechnung nimmt die Skala darum mit
-- (PixelUtil.GetNearestPixelSize(uiUnitSize, layoutScale, minPixels),
-- PixelUtil.lua:8-27), und PixelUtil.SetPoint/SetWidth/SetHeight
-- geben IMMER region:GetEffectiveScale() mit (:38-61). Bis 0.21.0
-- rechneten P.Runde und P.RundeGroesse mit 1 -- das war richtig,
-- solange nichts skaliert war, und ist es seit 0.22.0 nicht mehr.
--
-- DIE BEHAUPTUNG, auf die es ankommt: das Ergebnis liegt auf einem
-- GANZEN BILDPUNKT, gemessen unter der mitgegebenen Skala.
-------------------------------------------------
do
    local f = P.Faktor()
    local function Bildpunkte(wert, skala) return wert * skala / f end
    local function Ganz(x) return math.abs(x - math.floor(x + 0.5)) < 1e-9 end

    -- Mit Skala 1 rechnet alles wie vorher. Ohne diese Zeile wäre der
    -- ganze Bestand von 0.21.0 nicht mehr gedeckt.
    for _, n in ipairs({-200, -60, -1, 0, 1, 7, 10, 60, 200}) do
        pruefe("7 Runde(n) und Runde(n, 1) laufen auseinander bei " .. n,
            P.Runde(n), P.Runde(n, 1))
        pruefe("7 RundeGroesse(n) und (n, 1) laufen auseinander bei " .. n,
            P.RundeGroesse(n), P.RundeGroesse(n, 1))
    end

    -- Und unter 1,5 liegt das Ergebnis auf einem ganzen Bildpunkt.
    -- 7 und 10 sind ABSICHTLICH gewählt: dort gibt die alte Rechnung
    -- 19,5 bzw. 28,5 Bildpunkte, also einen halben daneben.
    -- 13 steht hier NICHT: dort gibt die alte Rechnung zufällig
    -- auch 36 ganze Bildpunkte, und die Gegenprobe unten schluege
    -- nicht an. Ein Wert, bei dem beide Rechnungen dasselbe tun,
    -- belegt nichts.
    for _, n in ipairs({7, 10, -7, -10}) do
        local neu = P.Runde(n, 1.5)
        wahr("7 Runde(" .. n .. ", 1,5) liegt nicht auf einem ganzen"
            .. " Bildpunkt: " .. Bildpunkte(neu, 1.5),
            Ganz(Bildpunkte(neu, 1.5)))
        -- GEGENPROBE: die alte Rechnung (Skala weggelassen) liegt
        -- gerade NICHT darauf. Ohne diese Zeile wäre die Behauptung
        -- oben auch wahr, wenn die Skala gar nicht ankäme.
        wahr("7 die Rechnung OHNE Skalierung liegt bei " .. n
            .. " auch schon auf einem ganzen Bildpunkt -- dann prueft"
            .. " die Zeile darüber nichts",
            not Ganz(Bildpunkte(P.Runde(n), 1.5)))
    end

    -- Größen: nie null, und ebenfalls auf einem GANZEN Bildpunkt.
    --
    -- DIE ERSTE FASSUNG DIESER PROBE HAT NICHTS GEPRUEFT, und das war
    -- eine eigene Gegenprobe (M17): sie fragte nur "größer als
    -- null" und "mindestens ein Bildpunkt". Beides ist auch wahr,
    -- wenn die Skala gar nicht ankommt -- die Rechnung mit Skala 1
    -- liefert unter 1,5 dann eben 1,5 Bildpunkte statt 1. Eine
    -- Behauptung, die auch ohne die Ursache wahr ist, beweist nichts.
    for _, n in ipairs({7, 10, 40}) do
        local r = P.RundeGroesse(n, 1.5)
        wahr("7 RundeGroesse(" .. n .. ", 1,5) verschwindet", r > 0)
        wahr("7 RundeGroesse(" .. n .. ", 1,5) liegt nicht auf einem"
            .. " ganzen Bildpunkt: " .. Bildpunkte(r, 1.5),
            Ganz(Bildpunkte(r, 1.5)))
    end
    -- Und das MINDESTMASS ist GENAU EIN Bildpunkt unter der gegebenen
    -- Skala -- nicht einer unter Skala 1. Das ist die Zeile, die M17
    -- fehlte.
    for _, n in ipairs({0, 0.01, 0.1}) do
        local r = P.RundeGroesse(n, 1.5)
        nah("7 RundeGroesse(" .. n .. ", 1,5) ist nicht genau ein"
            .. " Bildpunkt", Bildpunkte(r, 1.5), 1, 1e-9)
    end
    -- Und die beiden Rundungen dürfen auch mit Skala nicht dasselbe
    -- tun: das Mindestmass gehört nicht auf die Versätze.
    wahr("7 Runde und RundeGroesse verhalten sich unter Skalierung gleich",
        P.Runde(-60, 1.5) ~= P.RundeGroesse(-60, 1.5))

    -- UND DER RUECKFALLWEG VON P.Punkt GIBT DIE SKALA WIRKLICH MIT.
    -- Im Trockenlauf ist PixelUtil nicht da (Pruefung/stube.lua), es
    -- läuft also immer der Rückfall -- im Spiel rechnet PixelUtil
    -- mit genau derselben Zahl (region:GetEffectiveScale()).
    do
        local eltern = Stube.Attrappe("Frame", "ProbeGitterOben")
        local kind = Stube.Attrappe("Frame", "ProbeGitterUnten")
        kind:SetParent(eltern)
        eltern:SetScale(1.5)
        P.Punkt(kind, "CENTER", eltern, "CENTER", 10, -10)
        local _, _, _, x, y = kind:GetPoint(1)
        pruefe("7 P.Punkt rechnet ohne die wirksame Skalierung (x)",
            x, P.Runde(10, 1.5))
        pruefe("7 P.Punkt rechnet ohne die wirksame Skalierung (y)",
            y, P.Runde(-10, 1.5))
        wahr("7 P.Punkt rechnet wie mit Skalierung 1 -- dann kommt die"
            .. " Skalierung nicht an", x ~= P.Runde(10, 1))
        P.Groesse(kind, 10, 10)
        pruefe("7 P.Groesse rechnet ohne die wirksame Skalierung",
            kind:GetWidth(), P.RundeGroesse(10, 1.5))
    end

    -- Eine unbrauchbare Skala fällt auf 1 zurück, statt durch null
    -- zu teilen.
    pruefe("7 Skalierung 0 teilt durch null", P.Runde(60, 0), P.Runde(60, 1))
    pruefe("7 Skalierung als Geheimwert", P.Runde(60, "GEHEIM"), P.Runde(60, 1))
end

-------------------------------------------------
-- 8. Die Seite "Anordnen"
--
-- Gemessen wird UEBER DIE SEITE und nicht über Sk.Stellen: eine
-- Prüfung, die die Oberfläche umgeht, prüft die Oberfläche nicht.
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

-- DIE SKALIERUNG STEHT SEIT 0.135.0 AUF DER SEITE "Unitframes",
-- Lasche "Skalierung" -- mit allen anderen. Auf "anordnen" darf sie
-- NICHT mehr stehen: zwei Regler für denselben Wert wären zwei
-- Wahrheiten.
pruefe("8 anordnen öffnet nicht", F.Oeffnen("anordnen"), true)
do
    local alt = F.seiten["anordnen"]
    for _, r in ipairs(Sammeln(alt.inhalt, "regler", {})) do
        local text = r.marke and r.marke:GetText()
        wahr("8 auf anordnen steht noch ein Skalenregler: " .. tostring(text),
            not (type(text) == "string" and text:find("Skalierung", 1, true)))
    end
    -- Dafür ein Knopf dorthin.
    local hin = false
    for _, b in ipairs(Sammeln(alt.inhalt, "knopf", {})) do
        local text = b.knopf and (b.knopf._text or b.knopf.sanaText
            and b.knopf.sanaText._text)
        if text == "Zur Skalierung" then
            hin = true
            b.knopf._skripte.OnClick(b.knopf)
        end
    end
    wahr("8 kein Knopf zur Skalierung auf anordnen", hin)
    pruefe("8 der Knopf öffnet die Seite nicht", F.Jetzt(), "rahmen")
    pruefe("8 der Knopf öffnet die Lasche nicht", F.LascheJetzt("rahmen"),
        "skalierung")
end
pruefe("8 die Lasche öffnet nicht", F.Oeffnen("skalierung"), true)
local seite = {gebaut = F.seiten["rahmen"].gebaut,
    inhalt = F.seiten["rahmen"].inhalt._sanaLaschenFaecher["skalierung"].inhalt}
wahr("8 die Lasche ist nicht gebaut", seite.gebaut and seite.inhalt)
if seite and seite.inhalt then
    Sk.Stellen(1)
    local regler = Sammeln(seite.inhalt, "regler", {})
    local anzeigen = Sammeln(seite.inhalt, "anzeige", {})
    -- Je nach Client trägt die Seite den Weg mit Blizzard-Vorlage
    -- oder den Rückfall -- geprüft wird der, der da ist.
    if #regler >= 1 then
        regler[1].regler:SetValue(1.5)
        pruefe("8 der Regler schreibt die Skalierung nicht", Sk.Jetzt(), 1.5)
    elseif #anzeigen >= 1 then
        anzeigen[1].plus._skripte.OnClick()
        wahr("8 der Rueckfallregler schreibt die Skalierung nicht",
            Sk.Jetzt() > 1)
    else
        melde("8 kein Skalenregler auf der Seite")
    end

    -- Der Knopf "Empfohlen" setzt den gerechneten Wert.
    welt.schirmPhysisch = {3840, 2160}
    local knoepfe = Sammeln(seite.inhalt, "knopf", {})
    local gefunden = false
    for _, b in ipairs(knoepfe) do
        local text = b.knopf and (b.knopf._text or b.knopf.sanaText
            and b.knopf.sanaText._text)
        if type(text) == "string" and text:find("Empfohlen", 1, true) then
            gefunden = true
            b.knopf._skripte.OnClick(b.knopf)
        end
    end
    wahr("8 kein Knopf \"Empfohlen\" auf der Seite", gefunden)
    pruefe("8 Empfohlen setzt nicht den gerechneten Wert",
        Sk.Jetzt(), 0.60)
    -- Und er muss den VORSCHLAG zeigen, nicht nur setzen: sonst
    -- klickt der Nutzer ins Dunkle.
    local mitZahl = false
    for _, b in ipairs(knoepfe) do
        local text = b.knopf and (b.knopf._text or b.knopf.sanaText
            and b.knopf.sanaText._text)
        if type(text) == "string" and text:find("0.60", 1, true) then
            mitZahl = true
        end
    end
    wahr("8 der Knopf nennt den Vorschlag nicht", mitZahl)

    -- UND DER REGLER MUSS DEN GESPEICHERTEN WERT HALTEN KOENNEN.
    --
    -- DIESE ZEILE FEHLTE und war eine eigene Gegenprobe (M32 der
    -- Runde): rastet der Regler auf ein GROEBERES Gitter als der
    -- Vorschlag (0,5 statt 0,01), nimmt er den eben gesetzten Wert
    -- 0,60 an und zeigt 0,50 -- die Seite zeigt also etwas anderes
    -- als das, was in SanaDB steht, und der nächste Zug am Schieber
    -- schreibt den falschen Wert. Ohne diese Messung war der Schritt
    -- des Reglers nur abgeschrieben und nicht belegt.
    if #regler >= 1 then
        F.Alles(seite.inhalt)
        nah("8 der Regler zeigt nicht den gespeicherten Wert",
            regler[1].regler._wert, Sk.Jetzt(), 1e-9)
    end
    welt.schirmPhysisch = {2560, 1440}
end

-------------------------------------------------
-- 9. Der Bericht
--
-- /sana skala. Er MUSS die Zwischenwerte nennen: ob der Vorschlag auf
-- dem Schirm DIESES Nutzers richtig aussieht, ist nur im Spiel zu
-- beantworten, und ohne 768/vRes, Aufschlag und Eltern-Skala ist
-- nicht zu sagen, welche der drei Zahlen daneben liegt.
-------------------------------------------------
do
    local z = Sk.Bericht()
    wahr("9 kein Bericht", type(z) == "table" and #z > 0)
    local ganz = table.concat(z or {}, "\n")
    for _, wort in ipairs({"Skalierung", "Vorschlag", "768/vRes", "Aufschlag",
                           "UIParent", "skalierte Rahmen",
                           "Schirmmass abfragbar",
                           "Anker nicht lesbar gewesen",
                           "im Kampf aufgeschoben"}) do
        if not ganz:find(wort, 1, true) then
            melde("9 der Bericht nennt \"" .. wort .. "\" nicht")
        end
    end
    -- Je skaliertem Rahmen eine Zeile, mit Namen.
    if not ganz:find("SanaGruppe", 1, true) then
        melde("9 der Bericht nennt den Gruppenhalter nicht")
    end
end

-------------------------------------------------
-- 10. Die eigene Skala je Unitframe (0.125.0)
--
-- Verlangt: "ich möchte einzelne Skalierungsoptionen in den Frames,
-- aktuell gibt es ja nur eine für alle".
-------------------------------------------------
do
    Sk.Stellen(1)
    local t = Sk.Abschnitt()
    wahr("10 der Abschnitt hat keine Tabelle je", type(t["je"]) == "table")
    pruefe("10 die Vorgabe speichert schon etwas", next(t["je"]), nil)

    -- Jeder Griff trägt seinen Namen, und alle sind verschieden.
    local namen = Sk.Namen()
    pruefe("10 nicht so viele Namen wie Griffe", #namen, #V.griffe)
    local gesehen = {}
    for i, n in ipairs(namen) do
        wahr("10 Griff " .. i .. " ohne Namen", type(n) == "string" and n ~= "")
        wahr("10 der Name " .. tostring(n) .. " kommt doppelt vor", not gesehen[n])
        gesehen[n] = true
        pruefe("10 NameVon(" .. tostring(n) .. ")", Sk.NameVon(V.griffe[i].ziel), n)
        pruefe("10 Eigen ohne Angabe: " .. tostring(n), Sk.Eigen(n), 1)
    end
    for _, n in ipairs({"Spieler", "Ziel", "ZielDesZiels", "Fokus", "Begleiter", "Gruppe"}) do
        wahr("10 der Griff " .. n .. " fehlt", gesehen[n])
    end
    pruefe("10 Eigen eines unbekannten Namens", Sk.Eigen("Gibtesnicht"), 1)
    pruefe("10 Eigen ohne Namen", Sk.Eigen(nil), 1)
    pruefe("10 NameVon eines fremden Rahmens", Sk.NameVon(u.CreateFrame("Frame")), nil)

    -- Die Gruppe legen und merken.
    local halter = G.Halter()
    local e = G.Einstellung()
    halter:ClearAllPoints()
    halter:SetPoint("CENTER", u.UIParent, "CENTER", 120, -80)
    e["position"] = {"CENTER", "CENTER", 120, -80}
    local spieler
    for _, g in ipairs(V.griffe) do if g.name == "Spieler" then spieler = g end end
    spieler.ziel:ClearAllPoints()
    spieler.ziel:SetPoint("CENTER", u.UIParent, "CENTER", 50, 40)
    if type(spieler.speicher) == "table" then
        spieler.speicher["position"] = {"CENTER", "CENTER", 50, 40}
    end

    -- NUR DIE GRUPPE auf 1,5.
    pruefe("10 EigenStellen gibt den Wert nicht", Sk.EigenStellen("Gruppe", 1.5), 1.5)
    pruefe("10 Eigen der Gruppe", Sk.Eigen("Gruppe"), 1.5)
    pruefe("10 gespeichert", t["je"]["Gruppe"], 1.5)
    pruefe("10 die Gruppe hat die Skalierung nicht", halter:GetScale(), 1.5)
    for _, g in ipairs(V.griffe) do
        if g.name ~= "Gruppe" then
            pruefe("10 " .. g.name .. " WURDE MITSKALIERT", g.ziel:GetScale(), 1)
        end
    end
    -- Der Ort auf dem Schirm bleibt: Versatz mal Skala.
    nah("10 der gespeicherte Versatz x der Gruppe", e["position"][3], 120 / 1.5, 1e-9)
    nah("10 der gespeicherte Versatz y der Gruppe", e["position"][4], -80 / 1.5, 1e-9)
    local _, _, _, x, y = halter:GetPoint(1)
    nah("10 der lebende Versatz x der Gruppe", x * 1.5, 120, 1.5)
    nah("10 der lebende Versatz y der Gruppe", y * 1.5, -80, 1.5)
    if type(spieler.speicher) == "table" then
        pruefe("10 DIE POSITION DES SPIELERS WURDE UMGERECHNET",
            spieler.speicher["position"][3], 50)
    end
    local _, _, _, sx = spieler.ziel:GetPoint(1)
    nah("10 der Spieler wurde verschoben", sx, 50, 1)

    -- Die gemeinsame Skala nimmt mal: Verhältnisse bleiben.
    Sk.Stellen(1.2)
    nah("10 Gruppe unter gemeinsamer Skalierung 1,2", halter:GetScale(), 1.8, 1e-9)
    nah("10 Spieler unter gemeinsamer Skalierung 1,2", spieler.ziel:GetScale(), 1.2, 1e-9)
    nah("10 Wirksam der Gruppe", Sk.Wirksam("Gruppe"), 1.8, 1e-9)
    nah("10 der gespeicherte Versatz nach dem gemeinsamen Wechsel",
        e["position"][3], 120 / 1.8, 1e-9)
    pruefe("10 die eigene Skalierung wurde vom gemeinsamen Regler verändert",
        Sk.Eigen("Gruppe"), 1.5)
    Sk.Stellen(1)

    -- Klemmen, und 1 wird nicht gespeichert.
    pruefe("10 nach oben geklemmt", Sk.EigenStellen("Gruppe", 9), Sk.MAX)
    pruefe("10 nach unten geklemmt", Sk.EigenStellen("Gruppe", 0.01), Sk.MIN)
    pruefe("10 zurück auf 1", Sk.EigenStellen("Gruppe", 1), 1)
    pruefe("10 eine 1 bleibt gespeichert", t["je"]["Gruppe"], nil)
    pruefe("10 die Gruppe ist nicht zurück", halter:GetScale(), 1)
    nah("10 der Versatz ist nicht zurück", e["position"][3], 120, 1e-6)
    pruefe("10 EigenStellen ohne Namen", Sk.EigenStellen(nil, 1.5), nil)

    -- Ein gespeicherter Wert gilt beim Anmelden: Anwenden liest ihn.
    t["je"]["Spieler"] = 0.8
    Sk.Alle()
    nah("10 ein gespeicherter Wert kommt beim Anwenden nicht an",
        spieler.ziel:GetScale(), 0.8, 1e-9)
    t["je"]["Spieler"] = nil
    Sk.Alle()
    pruefe("10 Spieler nicht zurück", spieler.ziel:GetScale(), 1)
    -- Unsinn in der Datenbank wirft nicht und gilt als 1.
    t["je"]["Ziel"] = "gross"
    pruefe("10 Unsinn als eigene Skalierung", Sk.Eigen("Ziel"), 1)
    t["je"]["Ziel"] = nil
    t["je"] = nil
    pruefe("10 ohne Tabelle", Sk.Eigen("Ziel"), 1)
    pruefe("10 EigenStellen legt die Tabelle nicht neu an", Sk.EigenStellen("Ziel", 1.1), 1.1)
    Sk.EigenStellen("Ziel", 1)

    -- Der Regler steht bei jedem Unitframe.
    local function Regler(inhalt, treffer)
        for _, b in ipairs(inhalt._sanaBausteine or {}) do
            if b.infoSchluessel == "Eigene Skalierung" or (b.beschriftung == "Eigene Skalierung") then
                treffer[#treffer + 1] = b
            end
            for _, f2 in ipairs(b._sanaFaecher or {}) do Regler(f2, treffer) end
        end
        return treffer
    end
    local Fe = S.oberflaeche.fenster
    Fe.Oeffnen("rahmen")
    local quelle = {}
    for _, d in ipairs({"Oberflaeche/Fenster.lua", "Oberflaeche/Modulseiten.lua"}) do
        local f = assert(io.open(WURZEL .. "/" .. d, "rb"))
        quelle[d] = f:read("*a"); f:close()
    end
    local function Zahl(text, muster)
        local n, ab = 0, 1
        while true do
            local a2 = text:find(muster, ab, true)
            if not a2 then return n end
            n = n + 1; ab = a2 + 1
        end
    end
    -- ALLE AN EINEM ORT (0.135.0): die Lasche "Skalierung". An den
    -- alten Stellen steht keiner mehr.
    pruefe("10 noch ein Regler an einer alten Stelle (Fenster)",
        Zahl(quelle["Oberflaeche/Fenster.lua"], "F.EigeneSkala(zeile"), 0)
    pruefe("10 noch ein Regler an der Gruppe",
        Zahl(quelle["Oberflaeche/Fenster.lua"], 'F.EigeneSkala(s[1], "Gruppe")'), 0)
    pruefe("10 noch ein Regler an Tanks oder Begleitern",
        Zahl(quelle["Oberflaeche/Modulseiten.lua"], "F.EigeneSkala("), 0)
    do
        Fe.Oeffnen("skalierung")
        local lasche = Fe.seiten["rahmen"].inhalt._sanaLaschenFaecher["skalierung"].inhalt
        local namen, je = {}, {}
        for _, r in ipairs(Sammeln(lasche, "regler", {})) do
            if r.sanaSkalaName then
                namen[#namen + 1] = r.sanaSkalaName
                je[r.sanaSkalaName] = r
            end
        end
        table.sort(namen)
        -- Jeder Griff, den es gibt, hat hier seinen Regler -- und
        -- keiner zwei.
        pruefe("10 die Regler der Lasche", table.concat(namen, ","),
            "Begleiter,Bosse,Fokus,Gruppe,Gruppenbegleiter,Spieler,Tanks,Ziel,ZielDesZiels")
        for _, name in ipairs(namen) do
            local griff
            for _, g in ipairs(V.griffe) do if g.name == name then griff = g end end
            if name ~= "Tanks" and name ~= "Gruppenbegleiter" then
                wahr("10 kein Griff namens " .. name, griff ~= nil)
            end
            je[name].regler:SetValue(1.2)
            nah("10 " .. name .. ": der Regler schreibt nicht",
                Sk.Eigen(name), 1.2, 1e-9)
            if griff then
                nah("10 " .. name .. ": das Unitframe folgt nicht",
                    griff.ziel:GetScale(), Sk.Jetzt() * 1.2, 1e-9)
            end
            Sk.EigenStellen(name, 1)
        end
        -- Jeder trägt den gemeinsamen Hinweistext mit seinem Namen als Titel.
        for _, name in ipairs(namen) do
            wahr("10 " .. name .. ": kein Hinweistext",
                type(je[name].infoText) == "string" and #je[name].infoText > 20)
        end
        -- EIGENE FENSTER: Auswahl und ein Regler; ohne Fenster gesperrt.
        local Eg = S.rahmen.eigen
        local fensterRegler
        for _, r in ipairs(Sammeln(lasche, "regler", {})) do
            if r.marke and r.marke:GetText() == "Skalierung des Fensters" then
                fensterRegler = r
            end
        end
        wahr("10 kein Regler für eigene Fenster", fensterRegler ~= nil)
        if fensterRegler and Eg then
            local k = Eg.Neu("Skalenprobe", "leer")
            S.kern.kampf.Nachholen()
            welt.gruppe = 0
            Fe.Alles(lasche)
            fensterRegler.regler:SetValue(1.4)
            nah("10 eigenes Fenster: der Regler schreibt nicht unter der Kennung",
                Sk.Eigen(k), 1.4, 1e-9)
            -- Der Griff führt die KENNUNG, die Beschriftung den Namen.
            local griff
            for _, g in ipairs(V.griffe) do if g.name == k then griff = g end end
            wahr("10 eigenes Fenster: kein Griff unter der Kennung", griff ~= nil)
            if griff then
                nah("10 eigenes Fenster: der Halter folgt nicht",
                    griff.ziel:GetScale(), Sk.Jetzt() * 1.4, 1e-9)
            end
            -- Umbenennen ändert daran nichts.
            Eg.Stellen(k, "name", "Anders")
            nah("10 nach dem Umbenennen ist die Skalierung weg", Sk.Eigen(k), 1.4, 1e-9)
            -- Löschen nimmt sie mit.
            Eg.Loeschen(k)
            nah("10 nach dem Löschen bleibt die Skalierung", Sk.Eigen(k), 1, 1e-9)
            local je2 = Sp.Teil("skala")["je"]
            pruefe("10 nach dem Löschen bleibt der Eintrag",
                type(je2) == "table" and je2[k] or nil, nil)
        end
    end
    -- Die Namen in der Oberfläche sind die der Griffe.
    local Tk, Bg = "Tanks", "Gruppenbegleiter"
    for _, d in ipairs({"Rahmen/Gruppentanks.lua", "Rahmen/Gruppenbegleiter.lua"}) do
        local f = assert(io.open(WURZEL .. "/" .. d, "rb"))
        local q = f:read("*a"); f:close()
        wahr("10 der Griffname in " .. d .. " passt nicht zum Regler",
            q:find('V.Griff(halter, "' .. (d:find("tanks") and Tk or Bg) .. '"', 1, true) ~= nil)
    end
    -- Der Regler schreibt wirklich: über F.EigeneSkala gebaut.
    local fach = u.CreateFrame("Frame")
    fach:SetSize(200, 60)
    local r = Fe.EigeneSkala(fach, "Fokus")
    wahr("10 F.EigeneSkala baut nichts", r ~= nil)
    local fokus
    for _, g in ipairs(V.griffe) do if g.name == "Fokus" then fokus = g end end
    Sk.EigenStellen("Fokus", 1.3)
    nah("10 der Fokus hat die Skalierung nicht", fokus.ziel:GetScale(), 1.3, 1e-9)
    Sk.EigenStellen("Fokus", 1)
end

print(fehler == 0 and "skala_dry: alles gut"
    or ("skala_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
