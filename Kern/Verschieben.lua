--[[
Verschiebegriff.

Der Grund, warum es den gibt: die Unit-Knöpfe füllen ihren Halter
vollständig aus und nehmen die Maus entgegen. Ein RegisterForDrag auf
dem Halter erreicht den Zeiger nie -- man klickt immer auf einen Knopf.

Also liegt im Verschiebemodus ein eigener Griff darüber: eine eigene
Fläche, höhere Ebene, mit Beschriftung, damit man auch sieht, was man
anfasst. Außerhalb des Modus ist er versteckt und nimmt keine Maus.

Angemeldete Griffe schaltet S.kern.verschieben.Umschalten() gemeinsam.
]]
local _, S = ...
local V = {}
S.kern.verschieben = V

local P = S.kern.pixel

local griffe = {}
V.griffe = griffe
V.offen = false

-------------------------------------------------
-- Wer dazukommt, wird gemeldet
--
-- griffe IST die Liste der Sana-Rahmen, die der Nutzer selbst legt --
-- die sechs Halter und nichts sonst. Kern/Skala.lua braucht genau
-- diese Liste zweimal: einmal zum Skalieren und einmal, um die
-- gespeicherten Versätze umzurechnen. Eine zweite Liste daneben wäre
-- die vertraute Falle: ein Rahmen, der skaliert wird, dessen Position
-- aber nicht mitgerechnet wird (oder umgekehrt).
--
-- Die MELDUNG und nicht ein Griff von hier nach dort: Kern/Skala.lua
-- lädt NACH dieser Datei (es braucht Kern/Kampf.lua), und eine
-- Reihenfolgeabhängigkeit behebt man nicht, indem man die Reihenfolge
-- richtigstellt, sondern indem man sie wegnimmt (Regel 5). Dieselbe
-- Bauart wie V.Nachtragen gleich unten.
--
-- Lückenlose Liste, ipairs bricht am ersten nil ab.
-------------------------------------------------
-- DARF JETZT GEZOGEN WERDEN? (0.167.1)
--
-- Im Kampf nicht: StartMoving an einem geschützten Fenster meldet der
-- Client als gesperrte Handlung. EINE Stelle für Griff und Reiter.
-- melden: einmal sagen, warum nichts geschieht -- höchstens alle fünf
-- Sekunden, ein Ziehen feuert sonst je Versuch.
-------------------------------------------------
-------------------------------------------------
-- EIN LAUFENDER ZUG ENDET, WENN DER KAMPF BEGINNT (0.168.6)
--
-- Revision, Fund 2.2: V.ZiehenFrei fragte nur beim ANFANG. Wer vor dem
-- Kampf zu ziehen begann und im Kampf losließ, rief
-- StopMovingOrSizing auf einem geschützten Halter -- gesperrt, und der
-- Halter konnte am Zeiger hängen bleiben.
--
-- PLAYER_REGEN_DISABLED feuert, BEVOR die Sperre greift: der letzte
-- Moment, in dem der Zug sauber zu beenden und die Lage zu merken ist.
-- Das spätere OnDragStop findet den Merker dann gelöscht und tut
-- nichts.
-------------------------------------------------
local zieht = nil       -- {halter = Griff oder Reiter, ziel = der Rahmen}
function V.ZugBeenden()
    local z = zieht
    if not z then return false end
    zieht = nil
    z.halter.sanaZieht = nil
    pcall(z.ziel.StopMovingOrSizing, z.ziel)
    pcall(V.LageMerken, z.ziel)
    return true
end
function V.Zieht() return zieht ~= nil end

-------------------------------------------------
-- IM KAMPF SIND DIE GRIFFE WEG (0.168.20, Revision 2, Prüfer 1,
-- Nebenbefund zu Abschnitt 2, Beleg 08)
--
-- Wer "Verschieben" anließ und in den Kampf geriet, konnte nicht
-- heilen: die Griffe liegen mausempfindlich in der Schicht HIGH über
-- den Unitframes und nahmen jeden Klick -- und ziehen lässt sich im
-- Kampf ohnehin nichts (V.ZiehenFrei). Darum verschwinden sie bei
-- Kampfbeginn und stehen nach dem Kampf wieder da; V.offen bleibt,
-- was der Nutzer gestellt hat. Die Griffe sind eigene, ungeschützte
-- Flächen -- Zeigen und Verstecken ist im Kampf erlaubt.
--
-- EIN EIGENER MERKER UND InCombatLockdown: während
-- PLAYER_REGEN_DISABLED sagt InCombatLockdown noch nein, und nach
-- einem /reload im Kampf kommt das Ereignis gar nicht.
-------------------------------------------------
local imKampf = false
local function Kampfzeit()
    if imKampf then return true end
    return type(InCombatLockdown) == "function" and InCombatLockdown() and true or false
end
V.Kampfzeit = Kampfzeit
do
    local horcher = CreateFrame("Frame")
    horcher:RegisterEvent("PLAYER_REGEN_DISABLED")
    horcher:RegisterEvent("PLAYER_REGEN_ENABLED")
    horcher:SetScript("OnEvent", function(_, ereignis)
        if ereignis == "PLAYER_REGEN_ENABLED" then
            imKampf = false
            if V.offen and type(V.Aussehen) == "function" then
                V.Aussehen(V.ImModus() and "spiel" or "sana")
            end
            return
        end
        imKampf = true
        V.ZugBeenden()
        -- Nichts mehr gewählt (der Dialog schließt), alle Griffe weg.
        if type(V.AuswahlLoesen) == "function" then V.AuswahlLoesen() end
        for _, eintrag in ipairs(V.griffe or {}) do
            eintrag.griff:EnableMouse(false)
            eintrag.griff:Hide()
        end
    end)
end

local zuletztGemeldet = nil
function V.ZiehenFrei(melden)
    local Kampf = S.kern.kampf
    local frei = true
    if type(Kampf) == "table" and type(Kampf.Frei) == "function" then
        frei = Kampf.Frei() and true or false
    elseif type(InCombatLockdown) == "function" then
        frei = not InCombatLockdown()
    end
    if frei or not melden then return frei end
    local jetzt = type(GetTime) == "function" and GetTime() or 0
    if not zuletztGemeldet or jetzt - zuletztGemeldet >= 5 then
        zuletztGemeldet = jetzt
        local L = S.kern.sprache
        local text = "Im Kampf lassen sich Unitframes nicht verschieben."
        if L and L.T then text = L.T(text) end
        print("|cff66ccff" .. S.NAME .. "|r " .. text)
    end
    return false
end

local anmeldungen = {}
V.anmeldungen = anmeldungen

-- DER STAND IM BEARBEITUNGSMODUS DES SPIELS (unten, ab 0.168.12). Hier
-- oben, weil V.Griff und V.Umschalten ihn lesen (0.168.19):
--   imModus    der Bearbeitungsmodus des Spiels ist an
--   vomModus   ER hat das Verschieben eingeschaltet, nicht der Nutzer
--   ruht       an, aber sein Fenster ist gerade zu (Sperrzustand)
local imModus, vomModus, ruht = false, false, false

function V.BeiAnmeldung(fn)
    if type(fn) ~= "function" then return false end
    anmeldungen[#anmeldungen + 1] = fn
    -- Wer sich spät anmeldet, bekommt die schon angemeldeten Griffe
    -- nachgereicht. Ohne das hinge es an der Ladereihenfolge, ob ein
    -- Halter die Skala bekommt -- und genau das soll es nicht.
    for _, eintrag in ipairs(griffe) do fn(eintrag) end
    return true
end

-- schluessel (0.135.0, vierter Wert, darf fehlen): unter DIESEM Namen
-- merkt Kern/Skala die eigene Skalierung. Ohne ihn gilt die
-- Beschriftung, wie seit 0.125.0. Ein eigenes Fenster gibt seine
-- Kennung -- seine Beschriftung ist sein Name, und den kann man
-- aendern.
-- DIE BESCHRIFTUNG EINES GRIFFS, uebersetzt beim Zeigen (0.140.0). Bis
-- dahin stand sie auch auf einem englischen Client deutsch da. Der
-- deutsche Text bleibt gemerkt (griff.sanaRoh): wechselt die Sprache,
-- zeigt V.GriffeBeschriften ihn neu. Der Name eines eigenen Fensters
-- steht in keiner Tabelle und kommt unveraendert durch.
function V.GriffText(griff, text)
    if type(griff) ~= "table" or type(griff.sanaText) ~= "table" then
        return false
    end
    if text ~= nil then griff.sanaRoh = text end
    local zeigen = type(griff.sanaRoh) == "string" and griff.sanaRoh or ""
    -- Ein Name, den der Nutzer vergeben hat (griff.sanaEigenname), ist
    -- kein Text von Sana: ein eigenes Fenster namens "Gruppe" heisst
    -- auch englisch so.
    local L = S.kern.sprache
    if not griff.sanaEigenname and type(L) == "table"
        and type(L.T) == "function" then
        zeigen = L.T(zeigen)
    end
    griff.sanaText:SetText(zeigen)
    return true
end

function V.GriffeBeschriften()
    local n = 0
    for _, eintrag in ipairs(V.griffe or {}) do
        if V.GriffText(eintrag.griff) then n = n + 1 end
    end
    return n
end

-- Die Lage eines Halters in das GELADENE Profil schreiben. EINE Stelle
-- für den Griff des Bearbeitungsmodus und für den Titelreiter
-- (0.151.0) -- zwei Schreiber wären zwei Formate.
function V.LageMerken(ziel)
    for _, eintrag in ipairs(griffe) do
        if eintrag.ziel == ziel then
            local ablage = eintrag.speicher
            if type(ablage) ~= "table" then return false end
            -- Den ganzen Anker merken, nicht nur den eigenen Punkt: bei
            -- einem Rahmen, der nicht CENTER an CENTER hängt, wäre
            -- die Position sonst beim nächsten Laden verschoben.
            local punkt, _, bezugPunkt, x, y = ziel:GetPoint(1)
            if type(punkt) ~= "string" then return false end
            ablage["position"] = {punkt, bezugPunkt or punkt, x, y}
            return true
        end
    end
    return false
end

function V.Griff(ziel, beschriftung, gespeichert, schluessel)
    local griff = CreateFrame("Frame", nil, ziel)
    griff:SetAllPoints(ziel)
    griff:SetFrameStrata("HIGH")
    griff:SetFrameLevel(ziel:GetFrameLevel() + 20)
    griff:EnableMouse(false)
    griff:Hide()

    local flaeche = griff:CreateTexture(nil, "BACKGROUND")
    flaeche:SetAllPoints(griff)
    flaeche:SetColorTexture(0.1, 0.5, 0.9, 0.35)
    griff.sanaFlaeche = flaeche     -- für den Auswahlrahmen (0.168.13)

    local text = griff:CreateFontString(nil, "OVERLAY")
    text:SetFontObject("GameFontHighlight")
    text:SetPoint("CENTER", griff, "CENTER", 0, 0)
    -- Rueckverweis (0.130.0): ein eigenes Fenster laesst sich
    -- umbenennen, und dann muss sein Griff den neuen Namen zeigen.
    griff.sanaText = text
    V.GriffText(griff, beschriftung or "")

    ziel:SetMovable(true)
    ziel:SetClampedToScreen(true)

    -- IM KAMPF WIRD NICHT GEZOGEN (0.167.1). Aufgezeichnet von der
    -- eigenen Diagnose (/sana riegel): ADDON_ACTION_BLOCKED
    -- SanaGruppentanks:StartMoving(), kampf=true -- ein geschütztes
    -- Fenster darf im Kampf nicht bewegt werden, und der Griff fragte
    -- nicht. Der Reiter weiter unten fragte schon; jetzt dieselbe
    -- Frage an EINER Stelle (V.ZiehenFrei) für beide.
    griff:RegisterForDrag("LeftButton")
    -- griff und nicht das Argument: der Merker hängt an DIESEM Griff,
    -- gleich, wer das Skript ruft.
    -- Beide Zugfunktionen hängen am Griff (0.168.13): der
    -- Auswahlrahmen des Bearbeitungsmodus zieht mit DENSELBEN.
    griff.sanaZugAn = function()
        if not V.ZiehenFrei(true) then return end
        griff.sanaZieht = true
        zieht = {halter = griff, ziel = ziel}
        ziel:StartMoving()
    end
    griff:SetScript("OnDragStart", griff.sanaZugAn)
    -- DER SPEICHER KANN WECHSELN (0.147.0, Profilwechsel ohne /reload).
    -- Bis dahin hielt dieser Griff die Tabelle fest, die beim Bau in
    -- der Datenbank stand -- nach einem Profilwechsel schriebe das
    -- Ziehen also ins ALTE Profil. Darum darf "gespeichert" eine
    -- FUNKTION sein, die die Tabelle liefert; V.NeuBinden fragt sie
    -- nach jedem Wechsel neu. Gelesen wird immer eintrag.speicher.
    local eintrag = {griff = griff, ziel = ziel}
    if type(gespeichert) == "function" then
        eintrag.quelle = gespeichert
        local ok, t = pcall(gespeichert)
        eintrag.speicher = (ok and type(t) == "table") and t or nil
    else
        eintrag.speicher = gespeichert
    end
    griff.sanaZugAus = function()
        -- Nur beenden, was hier begonnen hat: im Kampf begann nichts.
        if not griff.sanaZieht then return end
        griff.sanaZieht = nil
        zieht = nil
        ziel:StopMovingOrSizing()
        V.LageMerken(ziel)
    end
    griff:SetScript("OnDragStop", griff.sanaZugAus)

    -- name (0.125.0): unter diesem Namen merkt Kern/Skala die EIGENE
    -- Skala des Rahmens. Es ist die Beschriftung des Griffs -- ein
    -- fester Name aus dem Code, kein übersetzter Text.
    eintrag.name = (type(schluessel) == "string" and schluessel ~= "")
        and schluessel or beschriftung
    griffe[#griffe + 1] = eintrag
    for _, fn in ipairs(anmeldungen) do fn(eintrag) end
    -- BEI OFFENEM BEARBEITUNGSMODUS ANGEMELDET (0.168.19, Revision 2,
    -- G1): ein eigenes Fenster angelegt, Tanks oder Bosse eingeschaltet.
    -- Bis dahin stand der neue Griff als blaue Fläche zwischen den
    -- Auswahlrahmen des Spiels, bis zum nächsten Öffnen.
    if imModus and not ruht then V.Aussehen("spiel") end
    return griff
end

-- Stellt eine gespeicherte Position wieder her. Ohne gespeicherte
-- Position bleibt der Rahmen, wo er ist.
-------------------------------------------------
-- DER REITER: der Titel eines Fensters, wie ein Karteireiter (0.132.0)
--
-- Verlangt: "dann noch die Fenstertitel einblendbar machen wie ein
-- Karteireiter". Ein kleines Schild UEBER der linken oberen Ecke des
-- Fensters, mit dessen Namen -- im Spiel zu sehen, nicht nur im
-- Bearbeitungsmodus (dort steht der Griff).
--
-- AUSSERHALB des Fensters: die Groesse des Halters bleibt, wie sie ist,
-- und kein Mitglied rueckt.
--
-- AM REITER ZIEHBAR (0.151.0). Verlangt: "noch eine Komfortfunktion:
-- Fenster an den Titelleisten ziehbar machen". Bis dahin war der
-- Reiter nur Anzeige, verschoben wurde am Griff des Bearbeitungsmodus.
--   * NUR AUSSERHALB DES KAMPFES: der Halter trägt geschützte Knöpfe,
--     und ihn im Kampf zu bewegen ist ein gesperrter Zug. Im Kampf
--     fängt der Zug gar nicht erst an.
--   * Gemerkt wird über V.LageMerken -- dieselbe Stelle wie der Griff,
--     also im geladenen Profil.
--   * Der Reiter nimmt dafür die Maus. Er liegt AUSSERHALB des
--     Fensters über dessen Ecke und verdeckt keinen Knopf.
--
-- V.Reiter(ziel, an, text) legt ihn beim ersten "an" an und stellt ihn
-- danach nur noch; zurueck kommt der Rahmen oder nil.
-------------------------------------------------
V.REITER_HOEHE = 16
V.REITER_LUFT = 2

function V.Reiter(ziel, an, text)
    if type(ziel) ~= "table" then return nil end
    local r = ziel.sanaReiter
    if not an then
        if r then r:Hide() end
        return r
    end
    if not r then
        r = CreateFrame("Frame", nil, ziel)
        r:SetHeight(V.REITER_HOEHE)
        r:SetPoint("BOTTOMLEFT", ziel, "TOPLEFT", 0, V.REITER_LUFT)
        local grund = r:CreateTexture(nil, "BACKGROUND")
        grund:SetAllPoints(r)
        grund:SetColorTexture(0.094, 0.114, 0.169, 0.9)
        -- Ein Strich in der Akzentfarbe am unteren Rand: die Kante, an
        -- der der Reiter am Fenster sitzt.
        local strich = r:CreateTexture(nil, "BORDER")
        strich:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
        strich:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 0)
        strich:SetHeight(1)
        local wort = r:CreateFontString(nil, "OVERLAY")
        wort:SetFontObject("GameFontNormalSmall")
        wort:SetPoint("LEFT", r, "LEFT", 6, 0)
        r.sanaGrund, r.sanaStrich, r.sanaText = grund, strich, wort
        ziel.sanaReiter = r
        -- Ziehen am Reiter. SetMovable hier noch einmal: ein Fenster
        -- könnte einen Reiter haben, bevor sein Griff entsteht.
        pcall(ziel.SetMovable, ziel, true)
        r:EnableMouse(true)
        r:RegisterForDrag("LeftButton")
        r:SetScript("OnDragStart", function(selbst)
            if not V.ZiehenFrei(true) then return end
            selbst.sanaZieht = true
            zieht = {halter = selbst, ziel = ziel}
            ziel:StartMoving()
        end)
        r:SetScript("OnDragStop", function(selbst)
            -- Nur beenden, was hier begonnen hat: im Kampf begann nichts.
            if not selbst.sanaZieht then return end
            selbst.sanaZieht = nil
            zieht = nil
            ziel:StopMovingOrSizing()
            V.LageMerken(ziel)
        end)
    end
    -- Die Akzentfarbe von JETZT: das Farbthema kann gewechselt haben.
    local St = S.oberflaeche and S.oberflaeche.stil
    local ar, ag, ab = 1, 0.82, 0
    if type(St) == "table" and type(St.Akzent) == "function" then
        local ok, x, y, z = pcall(St.Akzent)
        if ok and type(x) == "number" then ar, ag, ab = x, y, z end
    end
    r.sanaStrich:SetColorTexture(ar, ag, ab, 0.9)
    local L = S.kern.sprache
    local zeigen = type(text) == "string" and text or ""
    if type(L) == "table" and type(L.T) == "function" then
        zeigen = L.T(zeigen)
    end
    r.sanaText:SetText(zeigen)
    local breit = r.sanaText:GetStringWidth()
    if type(breit) ~= "number" or breit <= 0 then breit = #zeigen * 6 end
    r:SetWidth(breit + 12)
    r:Show()
    return r
end

-- WO EIN RAHMEN OHNE GESPEICHERTE LAGE STEHT (0.147.0). Jeder Aufrufer
-- setzt erst seinen Anfangspunkt und ruft dann V.Stellen -- der Punkt,
-- den V.Stellen beim ERSTEN Mal vorfindet, ist also der Anfangspunkt.
-- Gebraucht nach einem Profilwechsel: hat das neue Profil keine Lage,
-- gehoert der Rahmen dorthin zurueck und nicht an die Stelle, die das
-- alte Profil ihm gab. Schwach gehalten: die Liste haelt keinen Rahmen.
local grund = setmetatable({}, {__mode = "k"})
V.grund = grund

function V.Stellen(ziel, gespeichert)
    if type(ziel) == "table" and grund[ziel] == nil
        and type(ziel.GetPoint) == "function" then
        local punkt, _, bezugPunkt, x, y = ziel:GetPoint(1)
        grund[ziel] = (type(punkt) == "string")
            and {punkt, bezugPunkt or punkt, x or 0, y or 0} or false
    end
    if type(gespeichert) ~= "table" then return false end
    local pos = gespeichert["position"]
    if type(pos) ~= "table" then return false end
    -- Alte Form {punkt, x, y} verträgt sich mit der neuen
    -- {punkt, bezugPunkt, x, y}.
    local punkt, bezugPunkt, x, y
    if #pos >= 4 then
        punkt, bezugPunkt, x, y = pos[1], pos[2], pos[3], pos[4]
    elseif #pos == 3 then
        punkt, bezugPunkt, x, y = pos[1], pos[1], pos[2], pos[3]
    else
        return false
    end
    ziel:ClearAllPoints()
    P.Punkt(ziel, punkt, UIParent, bezugPunkt, x, y)
    return true
end

-- Jeden Griff an die Tabelle des JETZT geladenen Profils binden.
function V.NeuBinden()
    local n = 0
    for _, eintrag in ipairs(griffe) do
        if type(eintrag.quelle) == "function" then
            local ok, t = pcall(eintrag.quelle)
            eintrag.speicher = (ok and type(t) == "table") and t or nil
            n = n + 1
        end
    end
    return n
end

-- Nach einem Profilwechsel: neu binden und jeden Rahmen dorthin
-- stellen, wo das neue Profil ihn hat -- oder auf seinen Anfangspunkt.
-- NUR AUSSERHALB DES KAMPFES zu rufen: die Halter tragen geschuetzte
-- Knoepfe.
--
-- UND SEIT 0.168.4 HAELT DIE FUNKTION DAS SELBST: im Kampf wird sie
-- vorgemerkt und danach nachgeholt. Bis dahin stand die Bedingung nur
-- in diesem Kommentar -- gefunden vom ersten Lauf, der im Kampf alles
-- anstößt (Pruefung/kampfschutz_dry.lua).
function V.AlleStellen()
    local Kampf = S.kern.kampf
    if type(Kampf) == "table" and type(Kampf.Frei) == "function"
        and not Kampf.Frei() then
        Kampf.Aufschieben("verschieben:allestellen", function() V.AlleStellen() end)
        return 0
    end
    V.NeuBinden()
    local n = 0
    for _, eintrag in ipairs(griffe) do
        local ziel = eintrag.ziel
        local g = grund[ziel]
        if type(g) == "table" then
            ziel:ClearAllPoints()
            P.Punkt(ziel, g[1], UIParent, g[2], g[3], g[4])
        end
        V.Stellen(ziel, eintrag.speicher)
        n = n + 1
    end
    return n
end

function V.Umschalten(an)
    if an == nil then an = not V.offen end
    V.offen = an and true or false
    -- WER VON HAND SCHALTET, HAT ENTSCHIEDEN (0.168.19, Revision 2, M4).
    -- Bis dahin: Bearbeitungsmodus auf, von Hand aus, von Hand wieder
    -- an -- und das Schließen schaltete aus, was der Nutzer gerade
    -- eingeschaltet hatte. V.ModusBetreten und V.ModusRuhen setzen den
    -- Merker NACH ihrem eigenen Aufruf wieder.
    vomModus = false

    -- Im Kampf eingeschaltet: gemerkt, zu sehen erst danach (oben,
    -- "IM KAMPF SIND DIE GRIFFE WEG").
    local zeigen = V.offen and not Kampfzeit()
    for _, eintrag in ipairs(griffe) do
        eintrag.griff:EnableMouse(zeigen)
        eintrag.griff:SetShown(zeigen)
    end
    -- Im Bearbeitungsmodus tragen die Griffe den Rahmen des Spiels;
    -- ein An- und Ausschalten von Hand ändert daran nichts.
    if V.offen and imModus and not ruht then
        V.Aussehen("spiel")
    end
    -- AUS HEISST AUCH: NICHTS GEWAEHLT (0.168.19, M4). Sonst blieb der
    -- Dialog zu einem Unitframe stehen, dessen Griff weg ist, und der
    -- nächste Klick darauf tat nichts ("ist schon gewählt").
    if not V.offen and type(V.AuswahlLoesen) == "function" then V.AuswahlLoesen() end
    return V.offen
end

-- Was nach einem Zurücksetzen noch zu tun ist. Grund: V.Zuruecksetzen
-- stellt jeden angemeldeten Griff auf die Bildmitte -- bei fünf
-- Charakterrahmen liegen die dann übereinander. Wer eine eigene
-- Anfangsanordnung hat, trägt sie hier nach. Umgekehrt (dass Kern die
-- Rahmenmodule kennt) wäre die falsche Richtung.
local nachher = {}
V.nachher = nachher

function V.Nachtragen(fn)
    if type(fn) == "function" then nachher[#nachher + 1] = fn end
end

-- EINEN Rahmen in die Bildmitte (0.168.15, für den Dialog des
-- Bearbeitungsmodus). Wie V.Zuruecksetzen, nur für einen -- und ohne
-- die Nachträge: die legen die Anfangsanordnung ALLER Rahmen.
-- Im Kampf nach dem Kampf, aus demselben Grund wie dort.
function V.EinenZuruecksetzen(eintrag)
    if type(eintrag) ~= "table" or type(eintrag.ziel) ~= "table" then return nil end
    local Kampf = S.kern.kampf
    if type(Kampf) == "table" and type(Kampf.Frei) == "function"
        and not Kampf.Frei() then
        Kampf.Aufschieben("verschieben:zurueck:" .. tostring(eintrag.name),
            function() V.EinenZuruecksetzen(eintrag) end)
        return false
    end
    if type(eintrag.speicher) == "table" then eintrag.speicher["position"] = nil end
    eintrag.ziel:ClearAllPoints()
    P.Punkt(eintrag.ziel, "CENTER", UIParent, "CENTER", 0, 0)
    return true
end

-- IM KAMPF NACH DEM KAMPF (0.168.4, Revision Fund 2.3): die Halter
-- tragen geschützte Knöpfe, ClearAllPoints und SetPoint unterbleiben
-- dort im Kampf -- die gespeicherte Lage wäre dann gelöscht gewesen,
-- der Rahmen aber stehengeblieben. Rückgabe: true, wenn es sofort
-- geschah; false, wenn es vorgemerkt ist.
function V.Zuruecksetzen()
    local Kampf = S.kern.kampf
    if type(Kampf) == "table" and type(Kampf.Frei) == "function"
        and not Kampf.Frei() then
        Kampf.Aufschieben("verschieben:zurueck", function() V.Zuruecksetzen() end)
        return false
    end
    for _, eintrag in ipairs(griffe) do
        if type(eintrag.speicher) == "table" then
            eintrag.speicher["position"] = nil
        end
        eintrag.ziel:ClearAllPoints()
        P.Punkt(eintrag.ziel, "CENTER", UIParent, "CENTER", 0, 0)
    end
    for _, fn in ipairs(nachher) do fn() end
    return true
end

-------------------------------------------------
-- AUCH IN BLIZZARDS BEARBEITUNGSMODUS (0.168.12)
--
-- Verlangt: "können wir die Verschiebefunktion auch noch zusätzlich im
-- Bearbeitungsmodus mit anbieten". Öffnet der Nutzer den
-- Bearbeitungsmodus des Spiels (Esc -> Bearbeitungsmodus), stehen
-- Sanas Griffe da wie nach /sana frei; schließt er ihn, gehen sie
-- wieder.
--
-- WOHER: EditModeManagerFrameMixin:EnterEditMode und :ExitEditMode
-- melden "EditMode.Enter" und "EditMode.Exit" über EventRegistry
-- (Blizzard_EditMode/Shared/EditModeManager.lua:107 und :126, forever).
-- Blizzards eigene Rahmen hören genau so zu (TargetFrame.lua:117).
-- TriggerEvent ruft jeden Hörer hinter securecallfunction
-- (Blizzard_SharedXMLBase/CallbackRegistry.lua:201) -- ein Hörer aus einem Addon färbt den
-- Bearbeitungsmodus also nicht ein.
--
-- WER VORHER SCHON VERSCHIEBT, BEHAELT ES: nur was der
-- Bearbeitungsmodus selbst eingeschaltet hat, schaltet sein Ende
-- wieder aus. Wer mittendrin von Hand ausschaltet, bekommt beim
-- Schließen nichts wieder angeschaltet.
--
-- IM KAMPF: der Bearbeitungsmodus BLEIBT OFFEN -- das Spiel schließt
-- ihn bei Kampfbeginn nicht (bis 0.168.18 stand hier das Gegenteil;
-- CheckHideAndLockEditMode rufen nur die Schnelltasten, die
-- Einstellungen und einzelne Dialoge, siehe "DER SPERRZUSTAND" unten).
-- Die Griffe sind eigene, ungeschützte Flächen -- sie zu verstecken
-- ist dort erlaubt; ein laufender Zug endet über V.ZugBeenden (oben);
-- angeklickt wird im Kampf nichts (siehe OnMouseDown unten).
-------------------------------------------------

-------------------------------------------------
-- DER AUSWAHLRAHMEN DES SPIELS (0.168.13)
--
-- Gemeldet mit Bild: "das Addon WIM kann das aber besser" -- dessen
-- Fenster trägt im Bearbeitungsmodus denselben Rahmen wie Blizzards
-- eigene Elemente (blau beim Überfahren, gelb nach dem Anklicken, mit
-- Namen), Sana legte seine blaue Fläche darüber.
--
-- WOHER: EditModeSystemSelectionTemplate
-- (Blizzard_EditMode/Shared/EditModeSystemTemplates.xml:35, forever).
-- Eine Anmeldung für fremde Systeme bietet das Spiel nicht -- die
-- Systeme sind über ein Enum festgelegt --, die VORLAGE aber darf
-- jeder anlegen. Ihre drei Skripte rufen den Elternrahmen als
-- Blizzard-System (self.parent:OnDragStart, SelectSystem(self.parent),
-- EditModeSystemTemplates.lua:3283-3293) und werden darum ersetzt;
-- der Name kommt über sel.system:GetSystemName() (ebd.:3334).
--
-- DER RAHMEN HAENGT AM GRIFF, nicht am Halter: der Griff ist eine
-- eigene, ungeschützte Fläche. Gezogen wird mit den Funktionen des
-- Griffs -- eine Stelle, die den Kampf fragt und die Lage merkt.
--
-- FEHLT DIE VORLAGE (ein anderer Client), bleibt es bei der blauen
-- Fläche: V.AuswahlBauen liefert nil, und nichts sonst ändert sich.
-------------------------------------------------
local gewaehlt = nil        -- der Eintrag, dessen Rahmen gelb ist

-- EINE Stelle, an der die Auswahl wechselt (0.168.15): wer zuhört
-- (V.beiAuswahl, gesetzt von Oberflaeche/Bearbeitungsmodus.lua für den
-- Dialog), erfährt jeden Wechsel -- auch den auf "nichts".
local function Waehlen(eintrag)
    if gewaehlt == eintrag then return end
    gewaehlt = eintrag
    if type(V.beiAuswahl) == "function" then pcall(V.beiAuswahl, eintrag) end
end

local function AuswahlLoesen()
    local e = gewaehlt
    Waehlen(nil)
    if e and e.auswahl and e.auswahl:IsShown() then
        pcall(e.auswahl.ShowHighlighted, e.auswahl)
    end
end
V.AuswahlLoesen = AuswahlLoesen
function V.Gewaehlt() return gewaehlt end

function V.AuswahlBauen(eintrag)
    if eintrag.auswahl ~= nil then return eintrag.auswahl or nil end
    eintrag.auswahl = false     -- einmal versucht, auch wenn es misslingt
    local ok, sel = pcall(CreateFrame, "Frame", nil, eintrag.griff,
        "EditModeSystemSelectionTemplate")
    if not ok or type(sel) ~= "table"
        or type(sel.ShowHighlighted) ~= "function"
        or type(sel.ShowSelected) ~= "function" then
        return nil
    end
    sel:SetAllPoints(eintrag.griff)
    -- Die Vorlage bringt MEDIUM/1000 mit; der Griff liegt auf HIGH.
    -- Der Rahmen gehört ÜBER ihn, sonst läge er unter fremden Fenstern
    -- derselben Schicht, die der Griff überdeckt.
    sel:SetFrameStrata("HIGH")
    sel:SetFrameLevel(eintrag.griff:GetFrameLevel() + 1)
    sel.system = {GetSystemName = function()
        local t = eintrag.griff.sanaText
        return (t and t:GetText()) or ""
    end}
    sel:RegisterForDrag("LeftButton")
    sel:SetScript("OnMouseDown", function()
        if gewaehlt == eintrag then return end
        -- IM KAMPF WIRD NICHT GEWAEHLT (0.168.19, Revision 2, M3).
        -- ClearSelectedSystem läuft außerhalb des Kampfes über einen
        -- sicheren Stellvertreter, im Kampf aber aus Addon-Code
        -- ungeschirmt (EditModeManager.lua:766-772: "if issecure() or
        -- not InCombatLockdown()") -- es schriebe dann von Sana aus in
        -- Blizzards Elemente und färbte sie ein. Der Dialog hätte im
        -- Kampf ohnehin nichts zu stellen: Skala und Lage der Halter
        -- sind dort gesperrt.
        if type(InCombatLockdown) == "function" and InCombatLockdown() then return end
        -- Blizzards eigene Auswahl lösen, sonst wären zwei Elemente
        -- zugleich gelb.
        local M = _G.EditModeManagerFrame
        if type(M) == "table" and type(M.ClearSelectedSystem) == "function" then
            pcall(M.ClearSelectedSystem, M)
        end
        AuswahlLoesen()
        Waehlen(eintrag)
        pcall(sel.ShowSelected, sel)
    end)
    sel:SetScript("OnDragStart", function() eintrag.griff.sanaZugAn() end)
    sel:SetScript("OnDragStop", function() eintrag.griff.sanaZugAus() end)
    sel:Hide()
    eintrag.auswahl = sel
    return sel
end

-- "spiel": der Auswahlrahmen, die blaue Fläche und ihr Text weg.
-- Sonst: wie immer. Rückgabe: wie viele Griffe den Rahmen des Spiels
-- tragen.
function V.Aussehen(art)
    local n = 0
    local kampf = Kampfzeit()       -- im Kampf steht kein Griff
    for _, eintrag in ipairs(griffe) do
        local griff = eintrag.griff
        local sel = (art == "spiel") and V.AuswahlBauen(eintrag) or nil
        -- AUSGEBLENDET IM BEARBEITUNGSMODUS (0.168.14): der Nutzer hat
        -- den Haken dieses Unitframes herausgenommen
        -- (Oberflaeche/Bearbeitungsmodus.lua setzt V.verborgen). Dann
        -- steht dort gar kein Griff -- auch keine blaue Fläche.
        local weg = (art == "spiel") and type(V.verborgen) == "function"
            and V.verborgen(eintrag.name) and true or false
        griff:SetShown(V.offen and not weg and not kampf)
        if weg and gewaehlt == eintrag then Waehlen(nil) end
        if sel then
            n = n + 1
            if griff.sanaFlaeche then griff.sanaFlaeche:Hide() end
            if griff.sanaText then griff.sanaText:Hide() end
            -- Der Rahmen nimmt die Maus, nicht der Griff darunter.
            griff:EnableMouse(false)
            -- DER GEWAEHLTE BLEIBT GELB (0.168.19, Revision 2, M4).
            -- Jeder Haken im Feld ruft diese Funktion; bis dahin wurde
            -- dabei auch der gewählte blau -- gewählt war er weiter,
            -- und ein Klick auf ihn tat darum nichts.
            if gewaehlt == eintrag then
                pcall(sel.ShowSelected, sel)
            else
                pcall(sel.ShowHighlighted, sel)
            end
        else
            if eintrag.auswahl then eintrag.auswahl:Hide() end
            if griff.sanaFlaeche then griff.sanaFlaeche:Show() end
            if griff.sanaText then griff.sanaText:Show() end
            griff:EnableMouse(V.offen and not kampf)
        end
    end
    if art ~= "spiel" then Waehlen(nil) end
    return n
end

-- "Im Modus" heißt: an UND sein Fenster zu sehen. Im Sperrzustand
-- (V.ModusRuhen) sieht Sana aus wie außerhalb.
function V.ImModus() return imModus and not ruht end
function V.Ruht() return ruht end

function V.ModusBetreten()
    imModus, ruht = true, false
    local war = V.offen
    if war then V.Aussehen("spiel") else V.Umschalten(true) end
    vomModus = not war          -- NACH V.Umschalten, das ihn löscht
    return vomModus
end

function V.ModusVerlassen()
    if not imModus then return false end
    imModus, ruht = false, false
    -- Wer beim Schließen noch einen Griff hält: erst die Lage merken.
    V.ZugBeenden()
    V.Aussehen("sana")
    local war = vomModus
    vomModus = false
    if not war then return false end
    if V.offen then V.Umschalten(false) end
    return true
end

-------------------------------------------------
-- DER SPERRZUSTAND (0.168.19, Revision 2, M2)
--
-- Öffnet der Nutzer aus dem Bearbeitungsmodus heraus die Schnelltasten,
-- die Einstellungen des Spiels oder die Abklingzeit-Einstellungen,
-- versteckt das Spiel sein Fenster und seine Auswahlrahmen, BEENDET den
-- Modus aber nicht (EditModeManagerFrameMixin:CheckHideAndLockEditMode,
-- EditModeManager.lua:155-161; OnHide/OnShow ebd.:130-149). Dann kommt
-- kein "EditMode.Exit" -- und Sanas Rahmen, Feld und Dialog standen
-- über dem anderen Fenster weiter.
--
-- Darum hängen zwei Haken am Fenster selbst (HookScript läuft NACH dem
-- Skript des Spiels und färbt es nicht ein):
--   OnHide, und der Modus ist noch an  -> ruhen
--   OnShow, und Sana ruht              -> fortsetzen
-- Beim gewöhnlichen Schließen hat "EditMode.Exit" den Modus schon
-- beendet, wenn der Haken läuft; beim gewöhnlichen Öffnen ruht nichts.
--
-- RUHEN sieht aus wie außerhalb des Modus: nichts gewählt, und die
-- Griffe weg, wenn der Modus sie eingeschaltet hat. Wer vorher schon
-- verschob, behält seine blauen Flächen -- wie nach dem Schließen.
-- V.beiRuhe (gesetzt von Oberflaeche/Bearbeitungsmodus.lua) schließt
-- und öffnet das Feld.
-------------------------------------------------
function V.ModusRuhen()
    if not imModus or ruht then return false end
    ruht = true
    V.ZugBeenden()
    V.Aussehen("sana")          -- löst auch die Auswahl
    if vomModus then
        if V.offen then V.Umschalten(false) end
        vomModus = true         -- V.Umschalten hat ihn gelöscht
    end
    if type(V.beiRuhe) == "function" then pcall(V.beiRuhe, true) end
    return true
end

function V.ModusFortsetzen()
    if not imModus or not ruht then return false end
    ruht = false
    if vomModus then
        if not V.offen then V.Umschalten(true) end
        vomModus = true
    end
    V.Aussehen("spiel")
    if type(V.beiRuhe) == "function" then pcall(V.beiRuhe, false) end
    return true
end

do
    local R = _G.EventRegistry
    if type(R) == "table" and type(R.RegisterCallback) == "function" then
        -- Der Besitzer ist V: je Besitzer und Ereignis genau ein Hörer,
        -- ein zweites Laden dieser Datei verdoppelt also nichts.
        pcall(R.RegisterCallback, R, "EditMode.Enter", function() V.ModusBetreten() end, V)
        pcall(R.RegisterCallback, R, "EditMode.Exit", function() V.ModusVerlassen() end, V)
    end
    -- Wählt der Nutzer ein Element des Spiels an, ist Sanas nicht mehr
    -- gewählt (hooksecurefunc färbt die Methode nicht ein).
    local M = _G.EditModeManagerFrame
    if type(M) == "table" and type(M.SelectSystem) == "function"
        and type(hooksecurefunc) == "function" then
        pcall(hooksecurefunc, M, "SelectSystem", function() AuswahlLoesen() end)
    end
    -- Der Sperrzustand (oben).
    if type(M) == "table" and type(M.HookScript) == "function" then
        pcall(M.HookScript, M, "OnHide", function() V.ModusRuhen() end)
        pcall(M.HookScript, M, "OnShow", function() V.ModusFortsetzen() end)
    end
end
