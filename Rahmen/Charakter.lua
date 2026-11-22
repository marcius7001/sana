--[[
Die Einzelrahmen: Spieler, Ziel, Ziel des Ziels, Fokus, Begleiter.

Derselbe Bau wie Rahmen/Gruppe.lua, nur einer je Charakter: ein Halter an
UIParent, darin EIN Knopf. Der Halter trägt den Griff und die
gespeicherte Position, der Knopf trägt die Charakter.

Warum der Halter an UIParent hängt und nie umgekehrt: ein einziges
SetText(UnitName(...)) -- genau das tut Module/Namenstext.lua -- macht
die Anker des Rahmens geheim, der die FontString hält, und die
Ausbreitung läuft die Ankerkette ABWAERTS. Hängte der Halter am Knopf,
lieferte sein GetPoint() im Kampf einen Geheimwert, und der Griff
könnte die Position nicht mehr merken.

Sichtbarkeit macht ausschliesslich RegisterUnitWatch (in K.Charakter).
Eigenes Show/Hide auf dem Knopf wäre im Kampf verboten -- und für
Ziel, Ziel des Ziels, Fokus und Begleiter auch unnötig.
]]
local _, S = ...
local E = {}
S.rahmen.charakter = E

local K = S.rahmen.knopf
local P = S.kern.pixel
local Sp = S.kern.speicher
local V = S.kern.verschieben
local Kampf = S.kern.kampf
local W = S.kern.werte
local Kann = S.kern.kann

-- Reihenfolge ist die Reihenfolge im Bericht und im Einstellungsfenster.
-- x/y: die Anfangsanordnung um die Bildmitte, siehe E.Zuruecksetzen.
-- blizz: ein SATZ von Rahmennamen, keine Folge -- die Namen werden mit
-- pairs durchlaufen, weil auf Forever einzelne fehlen und ipairs an der
-- ersten Lücke abbrechen würde.
local RAHMEN = {
    {schluessel = "spieler",   charakter = "player",       name = "Spieler",
     x = -260, y = -150, blizz = {["PlayerFrame"] = true}},
    {schluessel = "ziel",      charakter = "target",       name = "Ziel",
     x = 260, y = -150, blizz = {["TargetFrame"] = true}},
    {schluessel = "zielziel",  charakter = "targettarget",  name = "ZielDesZiels",
     x = 420, y = -150,
     -- Beide Namen sind im Umlauf; welcher gilt, sagt nur _G.
     blizz = {["TargetFrameToT"] = true, ["TargetofTargetFrame"] = true}},
    {schluessel = "fokus",     charakter = "focus",        name = "Fokus",
     x = 260, y = -90,
     blizz = {["FocusFrame"] = true, ["FocusFrameToT"] = true}},
    {schluessel = "begleiter", charakter = "pet",          name = "Begleiter",
     x = -260, y = -210, blizz = {["PetFrame"] = true}},
}
E.RAHMEN = RAHMEN

local gebaut = {}            -- schlüssel -> {halter =, knopf =, form =}
E.rahmen = gebaut
local ausgeblendet = {}      -- Blizzard-Rahmenname -> true
local fehlend = {}           -- Blizzard-Rahmenname -> true, nicht vorhanden
local gehakt = {}            -- Blizzard-Rahmenname -> true, Haken sitzt
local umparken = {}          -- Marke gegen den eigenen Haken

-- Vorgaben gehören nach Kern/Speicher.lua. Fehlt der Abschnitt dort
-- noch, legen wir ihn an -- sonst wäre diese Datei allein nicht
-- lauffähig. "position" steht absichtlich nicht drin: ein nil im
-- Tabellenkonstruktor legt keinen Schlüssel an.
-- Maße stehen hier NICHT: sie kommen aus der Vorlage DIESES Rahmens.
-- Der Faktor "mass" ist weggefallen (bis 0.9.3): er war nötig, solange
-- alle fünf EINE Vorlage teilten -- "eine Vorlage, fünf Zuschnitte".
-- Seit jeder Rahmen seine eigene Vorlage hat, steht der Zuschnitt in
-- der Vorlage, und ein Faktor daneben wäre eine zweite Quelle für
-- dieselbe Zahl. Kern/Speicher.lua rechnet ihn beim Wandern einmal in
-- die Maße ein.
local VORGABE = {["an"] = true, ["blizzAus"] = true}

local MASS_RUECKFALL = {breite = 140, hoehe = 46}

local function Masse(schluessel)
    local Vorl = S.kern.vorlage
    local v = Vorl and Vorl.Holen(schluessel)
    local breite = (v and type(v.breite) == "number") and v.breite
        or MASS_RUECKFALL.breite
    local hoehe = (v and type(v.hoehe) == "number") and v.hoehe
        or MASS_RUECKFALL.hoehe
    return breite, hoehe
end
E.Masse = Masse

local function Einstellung(schluessel)
    local alle = Sp.Teil("charaktere")
    if type(alle) ~= "table" then
        Sp.db["charaktere"] = {}
        alle = Sp.db["charaktere"]
    end
    if type(alle[schluessel]) ~= "table" then alle[schluessel] = {} end
    Sp.Auffuellen(alle[schluessel], VORGABE)
    return alle[schluessel]
end
E.Einstellung = Einstellung

-------------------------------------------------
-- Ist ein geschützter Zug auf DIESEM Objekt gerade erlaubt?
--
-- InCombatLockdown kennt nur den Kampf. CheckAllowProtectedFunctions
-- kennt auch Schlachtzug, Karte und Schlüsselstein -- und es rechnet
-- das Objekt mit.
-------------------------------------------------
local function Erlaubt(objekt)
    local C = C_RestrictedActions
    if C and type(C.CheckAllowProtectedFunctions) == "function" then
        local ok, erlaubt = pcall(C.CheckAllowProtectedFunctions, objekt, true)
        if ok then return erlaubt and true or false end
    end
    return Kampf.Frei()
end
E.Erlaubt = Erlaubt

-------------------------------------------------
-- Blizzards Standardrahmen
-------------------------------------------------
local versteck
local function Versteck()
    if not versteck then
        versteck = CreateFrame("Frame", S.PRAEFIX .. "Versteck", UIParent)
        versteck:Hide()
    end
    return versteck
end

local function Parken(name, f)
    if umparken[name] then return end
    umparken[name] = true
    f:SetParent(Versteck())
    umparken[name] = nil
end

local function Haken(name, f)
    if gehakt[name] or type(hooksecurefunc) ~= "function" then return end
    gehakt[name] = true
    -- Blizzard setzt den Elternrahmen bei Gelegenheit zurück; ohne das
    -- Nachfassen taucht der Rahmen dann wieder auf.
    hooksecurefunc(f, "SetParent", function(selbst)
        if ausgeblendet[name] and Erlaubt(selbst) then Parken(name, selbst) end
    end)
end

-- Kein Hide(): auf einem geschützten Rahmen im Kampf verboten, und es
-- löst Blizzards eigene Logik aus. Der Zustandstreiber schaltet
-- sichtbar, das Umparken hält ihn aus dem Weg.
--
-- Die Marke ausgeblendet[] wird VOR dem Umparenten gesetzt bzw.
-- gelöscht: der eigene Haken liest sie und würde den Rückweg sonst
-- gleich wieder zudrehen.
local function BlizzJetzt(name, f, aus)
    if not Erlaubt(f) then return false end
    ausgeblendet[name] = aus and true or nil
    if aus then
        if type(RegisterStateDriver) == "function" then
            RegisterStateDriver(f, "visibility", "hide")
        end
        Parken(name, f)
        Haken(name, f)
    else
        if type(UnregisterStateDriver) == "function" then
            UnregisterStateDriver(f, "visibility")
        end
        f:SetParent(UIParent)
        f:Show()
    end
    return true
end

-- Ein nicht vorhandener Rahmen darf nichts werfen: auf Forever fehlen
-- Rahmen, die es auf Midnight gibt, und umgekehrt.
local function BlizzSchalten(name, aus)
    local f = _G[name]
    if not f then
        fehlend[name] = true
        return false
    end
    fehlend[name] = nil
    if (ausgeblendet[name] and true or false) == (aus and true or false) then
        -- UND WAS NOCH VORGEMERKT IST, GILT NICHT MEHR (0.168.6,
        -- Revision Fund 2.6): wer den Haken im Kampf setzt und wieder
        -- nimmt, hatte nach dem Kampf sonst die erste Wahl stehen.
        if type(Kampf.Verwerfen) == "function" then
            Kampf.Verwerfen("charakter:blizz:" .. name)
        end
        return true
    end
    -- Verweigert Erlaubt() den Zug trotz freiem Kampf (Karte,
    -- Schlachtzug), bleibt die Marke ungesetzt und der nächste
    -- Aufbauen-Lauf holt es nach.
    return Kampf.Aufschieben("charakter:blizz:" .. name, function()
        BlizzJetzt(name, f, aus)
    end)
end

-- Auch fuer Rahmen/Boss.lua (0.137.0): derselbe Weg fuer Blizzards
-- Bossrahmen, statt eines zweiten.
E.BlizzSchalten = BlizzSchalten

-------------------------------------------------
-- Halter und Knopf
-------------------------------------------------
local function Anlegen(eintrag, e)
    local halter = CreateFrame("Frame", S.PRAEFIX .. "Charakter" .. eintrag.name,
        UIParent)
    P.Groesse(halter, Masse(eintrag.schluessel))
    P.Punkt(halter, "CENTER", UIParent, "CENTER", eintrag.x, eintrag.y)
    V.Stellen(halter, e)
    -- Der Griff muss sein: der Knopf füllt den Halter aus und nimmt die
    -- Maus entgegen. Kein zweiter Griff -- Kern/Verschieben hat einen.
    -- ALS FUNKTION (0.147.0): nach einem Profilwechsel liegt die
    -- Einstellung in einer anderen Tabelle.
    V.Griff(halter, eintrag.name,
        function() return Einstellung(eintrag.schluessel) end)

    local knopf = K.Anlegen(halter, eintrag.schluessel)

    -- EXAKT WIE BEIM ZIEL DES GRUPPENMITGLIEDS (Rahmen/Gruppenziel.lua,
    -- dieselbe Zeile an derselben Stelle: direkt nach K.Anlegen).
    --
    -- Gemeldet war, dass der Zielrahmen beim Abblenden anders aussieht
    -- als die Zielrahmen der Gruppenmitglieder. Die beiden gehen
    -- denselben Weg -- Module/Reichweite meldet einen Zahlwunsch an,
    -- Kern/Deckkraft setzt SetAlpha auf dem Knopf (Regel 1, ein
    -- zweites SetAlpha auf einem Knopf gibt es im ganzen Addon nicht)
    -- -- mit genau dieser einen Ausnahme: der Zielknopf des Mitglieds
    -- ignoriert das Alpha seines Elternrahmens, dieser hier tat es
    -- nicht.
    --
    -- Der Elternrahmen ist hier der Halter unter UIParent. Sana setzt
    -- auf keinem von beiden ein Alpha -- aber UIParent gehört Sana
    -- nicht: Blizzard dimmt es in Zwischensequenzen, und viele Addons
    -- tun es ebenso. Was dort steht, multipliziert sich sonst auf den
    -- Wert, den Kern/Deckkraft gesetzt hat, und der Knopf steht auf
    -- einem anderen Alpha als der Wunsch sagt.
    --
    -- SetIgnoreParentAlpha ist NICHT IsProtectedFunction
    -- (SimpleFrameAPIDocumentation.lua:1361-1369, in beiden Baeumen
    -- zeichengleich, SecretArguments = "AllowedWhenUntainted", kein
    -- Returns-Block) -- anders als das direkt daneben stehende
    -- SetIgnoreParentScale (:1371, IsProtectedFunction = true). Kein
    -- Returns-Block heißt W.Gelingt und nicht W.Ruf.
    W.Gelingt(knopf.SetIgnoreParentAlpha, knopf, true)

    local r = {halter = halter, knopf = knopf}

    -- Der Rundrahmen darf fehlen: Kern/Aussehen entsteht zeitgleich.
    -- Ohne Optionen, damit die Zahlen für das Aussehen an genau EINER
    -- Stelle stehen -- in Kern/Aussehen, nicht hier. W.Ruf fängt ab,
    -- falls sich die Schnittstelle noch ändert.
    local A = S.kern.aussehen
    if A and type(A.Rundrahmen) == "function" then
        r.form = W.Ruf(A.Rundrahmen, knopf)
    end

    gebaut[eintrag.schluessel] = r
    return r
end

-- Stellt EINEN Rahmen nach seiner Einstellung her. Mehrfach aufrufbar:
-- Halter und Knopf entstehen nur beim ersten Mal. Ein abgeschalteter
-- Rahmen wird nicht gelöscht, nur geleert und versteckt -- einen
-- geschützten Knopf kann man nicht wegwerfen.
local function Herstellen(eintrag)
    local e = Einstellung(eintrag.schluessel)
    local an = e.an and true or false
    local r = gebaut[eintrag.schluessel]
    if not r then
        if not an then return nil end
        r = Anlegen(eintrag, e)
    end

    -- Geometrie ist im Kampf gesperrt, auch auf dem Knopf. Ohne das
    -- Aufschieben hätte ein im Kampf angelegter Knopf keinen Anker.
    Kampf.Aufschieben("charakter:stellen:" .. eintrag.schluessel, function()
        if an then
            local breite, hoehe = Masse(eintrag.schluessel)
            P.Groesse(r.halter, breite, hoehe)
            r.knopf:ClearAllPoints()
            P.Punkt(r.knopf, "TOPLEFT", r.halter, "TOPLEFT", 0, 0)
            P.Groesse(r.knopf, breite, hoehe)

            -- UND DAS AUCH MELDEN. EXAKT WIE Rahmen/Gruppe
            -- (AuslegenJetzt) und Rahmen/Gruppenziel
            -- (AusrichtenJetzt): dort stehen diese beiden Zeilen
            -- seit je als Paar, hier fehlte die zweite.
            --
            -- GEMELDET WAR: "wenn ich das Spiel starte wird die
            -- Kopfleiste nur zu einem Drittel angezeigt, sobald ich
            -- im Designer aber kurz die Rahmengröße aendere
            -- springt es wieder auf die ganze Laenge." Der Grund ist
            -- diese Reihenfolge: K.Anlegen macht den Knopf 100x40,
            -- Module/Indikatoren stellt die Kaesten darauf -- und
            -- erst dann kommt die Zeile darüber. Ein Kasten mit
            -- Breite 0 folgt dem Knopf, erfuhr davon aber nichts und
            -- blieb auf 100.
            --
            -- Im Designer wirkte es, weil eine Masseingabe
            -- V.Geaendert auslöst: dort laufen beide Hörer, erst
            -- dieser (bemisst) und dann Module/Indikatoren (baut auf
            -- der NEUEN Breite neu auf).
            --
            -- NICHT über K.Groesse, aus demselben Grund wie an den
            -- beiden anderen Stellen: das schiebt selbst auf, und
            -- hier ist schon aufgeschoben.
            K.Auffrischen(r.knopf, "groesse")

            r.halter:Show()
        else
            -- Der Halter ist ungeschützt; ihn zu verstecken nimmt den
            -- Knopf mit, ohne ihn selbst anzufassen.
            r.halter:Hide()
        end
    end)

    K.Charakter(r.knopf, an and eintrag.charakter or nil)
    return r
end

function E.Aufbauen()
    for _, eintrag in ipairs(RAHMEN) do
        Herstellen(eintrag)
        local aus = Einstellung(eintrag.schluessel).blizzAus and true or false
        for name in pairs(eintrag.blizz) do
            BlizzSchalten(name, aus)
        end
    end
end

-------------------------------------------------
-- Die Schaltwege (0.31.0)
--
-- EIN MODUL WEISS, WIE SEINE EINSTELLUNG WIRKSAM WIRD -- nicht die
-- Oberfläche (Regel 6). Bis 0.30.1 standen "an" und "blizzAus" in den
-- Vorgaben, wurden von Herstellen und Aufbauen gelesen -- und von
-- NIEMANDEM geschrieben. Eine Einstellung, die alles kann ausser
-- bedient werden, ist dieselbe Sorte Fehler wie die Schnittstelle, die
-- etwas annimmt und es nie ruft (Regel 18).
--
-- Hier steht, was dazugehoert: der Schlüssel wird geprüft, der Wert
-- wird AUSDRUECKLICH als false geschrieben und nie als nil (Regel 9 --
-- Auffüllen zieht nur fehlende Schlüssel nach, ein abgeschalteter
-- Rahmen käme sonst beim nächsten Anmelden zurück), und die
-- Änderung wird sofort wirksam. Die Oberfläche ruft nur noch.
-------------------------------------------------
local function EintragVon(schluessel)
    for _, eintrag in ipairs(RAHMEN) do
        if eintrag.schluessel == schluessel then return eintrag end
    end
    return nil
end
E.EintragVon = EintragVon

function E.An(schluessel)
    if not EintragVon(schluessel) then return nil end
    return Einstellung(schluessel).an and true or false
end

function E.Umschalten(schluessel, an)
    local eintrag = EintragVon(schluessel)
    if not eintrag then return nil end
    Einstellung(schluessel)["an"] = an and true or false
    -- Herstellen macht beides: anlegen, wenn es den Rahmen noch nicht
    -- gibt und er an ist -- und den Halter verstecken, wenn er aus ist.
    -- Ein geschützter Knopf lässt sich nicht wegwerfen, und er wird
    -- es hier auch nicht.
    Herstellen(eintrag)
    return E.An(schluessel)
end

function E.BlizzAus(schluessel)
    if not EintragVon(schluessel) then return nil end
    return Einstellung(schluessel).blizzAus and true or false
end

function E.BlizzUmschalten(schluessel, aus)
    local eintrag = EintragVon(schluessel)
    if not eintrag then return nil end
    Einstellung(schluessel)["blizzAus"] = aus and true or false
    -- BEIDE RICHTUNGEN: BlizzJetzt nimmt den Zustandstreiber wieder weg,
    -- hängt den Rahmen zurück an UIParent und zeigt ihn. Im Kampf
    -- schiebt BlizzSchalten auf -- geschützte Rahmen sind dort tabu.
    for name in pairs(eintrag.blizz) do
        BlizzSchalten(name, aus and true or false)
    end
    return E.BlizzAus(schluessel)
end

-- Alle fünf in die Bildmitte wäre nutzlos: man zieht fünf
-- übereinanderliegende Rahmen auseinander, bevor man etwas sieht.
--
-- IM KAMPF NACH DEM KAMPF (0.168.4), wie V.Zuruecksetzen in
-- Kern/Verschieben. Rückgabe: true sofort, false vorgemerkt.
function E.Zuruecksetzen()
    local Kampf = S.kern.kampf
    if type(Kampf) == "table" and type(Kampf.Frei) == "function"
        and not Kampf.Frei() then
        Kampf.Aufschieben("charakter:zurueck", function() E.Zuruecksetzen() end)
        return false
    end
    for _, eintrag in ipairs(RAHMEN) do
        Einstellung(eintrag.schluessel)["position"] = nil
        local r = gebaut[eintrag.schluessel]
        if r then
            r.halter:ClearAllPoints()
            P.Punkt(r.halter, "CENTER", UIParent, "CENTER", eintrag.x, eintrag.y)
        end
    end
    return true
end

function E.Bericht()
    local zeilen = {"fokus möglich: " .. tostring(Kann.fokus and true or false)}
    for _, eintrag in ipairs(RAHMEN) do
        local e = Einstellung(eintrag.schluessel)
        zeilen[#zeilen + 1] = eintrag.schluessel .. ": "
            .. (e.an and "an" or "aus")
            .. (gebaut[eintrag.schluessel] and ", gebaut" or ", nicht gebaut")
            .. ", " .. tostring(select(1, Masse(eintrag.schluessel)))
            .. "x" .. tostring(select(2, Masse(eintrag.schluessel)))
            .. " (aus der Vorlage " .. eintrag.schluessel .. ")"
        for name in pairs(eintrag.blizz) do
            zeilen[#zeilen + 1] = "  " .. name .. ": "
                .. (ausgeblendet[name] and "ausgeblendet"
                    or (fehlend[name] and "nicht vorhanden" or "unberuehrt"))
        end
    end
    return zeilen
end

-------------------------------------------------
-- Ereignisse
--
-- Nachschlagen statt über alle Knöpfe laufen: UNIT_TARGET feuert für
-- jede Charakter in Sichtweite.
-------------------------------------------------
local function Frischen(schluessel)
    local r = gebaut[schluessel]
    if r then K.Auffrischen(r.knopf) end
end

local lauscher = CreateFrame("Frame")

local function Anmelden(name)
    if not Kann.EreignisGilt(name) then return false end
    lauscher:RegisterEvent(name)
    return true
end

Anmelden("PLAYER_ENTERING_WORLD")
Anmelden("PLAYER_TARGET_CHANGED")
Anmelden("UNIT_TARGET")
Anmelden("UNIT_PET")
-- PLAYER_FOCUS_CHANGED gibt es nicht auf jedem Client; anmelden würde
-- werfen. S.kern.kann.fokus hat schon nachgesehen.
if Kann.fokus then Anmelden("PLAYER_FOCUS_CHANGED") end

lauscher:SetScript("OnEvent", function(_, ereignis, charakter)
    if ereignis == "PLAYER_ENTERING_WORLD" then
        E.Aufbauen()
    elseif ereignis == "PLAYER_TARGET_CHANGED" then
        Frischen("ziel")
        Frischen("zielziel")
    elseif ereignis == "PLAYER_FOCUS_CHANGED" then
        Frischen("fokus")
    -- Der Charaktertoken kommt aus einer Ereignisnutzlast und darf
    -- geheim sein. Ein Vergleich damit wirft, also erst Lesbar fragen.
    elseif not W.Lesbar(charakter) then
        return
    elseif ereignis == "UNIT_TARGET" then
        if charakter == "player" then
            Frischen("ziel")
            Frischen("zielziel")
        elseif charakter == "target" then
            -- Ziel des Ziels hat kein eigenes Ereignis; das ist es.
            Frischen("zielziel")
        elseif charakter == "focus" then
            Frischen("fokus")
        end
    elseif ereignis == "UNIT_PET" then
        if charakter == "player" then Frischen("begleiter") end
    end
end)

-- Ändert der Designer die Vorlage EINES dieser fünf Rahmen, müssen sie
-- neu bemessen werden. Gefragt wird gegen die eigene Liste und nicht
-- gegen Sp.IstEinzel: hier sollen genau die Rahmen antworten, die
-- diese Datei auch gebaut hat.
--
-- E.Aufbauen stellt alle fünf her und nicht nur den gemeldeten. Das
-- ist Absicht: es ist mehrfach aufrufbar, schiebt die Geometrie selbst
-- auf, und ein vierter Weg "nur diesen einen" wäre eine zweite
-- Herstellungsreihenfolge neben Anlegen, Herstellen und Aufbauen.
local EIGENE = {}
for _, eintrag in ipairs(RAHMEN) do EIGENE[eintrag.schluessel] = true end

if S.kern.vorlage and S.kern.vorlage.Horchen then
    S.kern.vorlage.Horchen(function(art)
        if type(art) == "string" and EIGENE[art] then E.Aufbauen() end
    end)
end
