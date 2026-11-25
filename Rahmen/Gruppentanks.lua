--[[
Die Tanks der Gruppe in einem EIGENEN FENSTER (0.118.0).

Verlangt: "für Tanks wäre ein eigenes Fenster gut, in dem alle Spieler
mit der Tankrolle nochmal extra geführt werden (optional aktivierbar)".

DER NEUNTE RAHMEN. "gruppentanks" ist eine Vorlagenart wie "gruppe" und
"gruppenbegleiter": eigene Masse, eigene Indikatoren, eigene
Klickbelegung -- beim ersten Einschalten ERBT er alle drei von der
Gruppe (Seite "Vererbung"), damit ein Tank hier aussieht und sich
heilen laesst wie in der Gruppe. Wer ihn groesser will, loest das Erbe.

WER EIN TANK IST
================
  * UnitGroupRolesAssigned(einheit) == "TANK" -- die Rolle aus der
    Gruppensuche oder vom Anfuehrer gesetzt. Dieselbe Abfrage wie beim
    Ordnen nach Rollen in Rahmen/Gruppe.lua (dort belegt).
  * im Schlachtzug zusaetzlich die Schlachtzugsrolle "MAINTANK" aus
    GetRaidRosterInfo (zehnte Rueckgabe). Auf einem Client, auf dem
    niemand eine Rolle waehlt, ist das der einzige Weg, einen Tank zu
    benennen.

DER TOKEN ist der des Mitglieds selbst ("raid7"): das Fenster zeigt
dieselbe Einheit ein zweites Mal. Ereignisse feuern dafuer wie fuer die
Gruppe.

GEORDNET WIRD AUSSERHALB DES KAMPFES (Kern/Kampf, Regel 2). Wechselt
jemand im Kampf die Rolle, steht er nach dem Kampf im Fenster.

OHNE GRUPPE NICHTS.

IM SPIEL ZU MESSEN und hier nicht: ob Forever PLAYER_ROLES_ASSIGNED
und ROLE_CHANGED_INFORM feuert (angemeldet wird nur, was der Client
kennt), und ob UnitGroupRolesAssigned dort Rollen liefert.
/sana gruppentanks druckt, was dieser Rahmen sieht.
]]
local _, S = ...

local B = {}
S.rahmen.gruppentanks = B

local K = S.rahmen.knopf
local P = S.kern.pixel
local Sp = S.kern.speicher
local V = S.kern.verschieben
local Kampf = S.kern.kampf
local W = S.kern.werte
local Kann = S.kern.kann

local RAHMEN = "gruppentanks"
B.RAHMEN = RAHMEN

local halter, knoepfe = nil, {}
B.knoepfe = knoepfe
-- Wie viele Tanks es beim letzten Ordnen GAB.
local vorhanden = 0

local LEER = {}
local function Einstellung()
    local t = (type(Sp) == "table" and type(Sp.Teil) == "function")
        and Sp.Teil(RAHMEN) or nil
    return (type(t) == "table") and t or LEER
end
B.Einstellung = Einstellung

function B.An()
    return Einstellung()["an"] and true or false
end

-- Ist dieses Mitglied ein Tank? "nummer" ist im Schlachtzug die Zahl
-- aus dem Token ("raid7" -> 7) und zugleich der Index fuer
-- GetRaidRosterInfo.
local function IstTank(einheit, nummer)
    local rolle = W.Ruf(UnitGroupRolesAssigned, einheit)
    -- Erst lesbar, dann vergleichen: ein Geheimwert laesst sich nicht
    -- vergleichen.
    if W.Lesbar(rolle) and rolle == "TANK" then return true end
    if nummer and type(GetRaidRosterInfo) == "function" then
        local ok, _, _, _, _, _, _, _, _, _, raidRolle =
            pcall(GetRaidRosterInfo, nummer)
        if ok and W.Lesbar(raidRolle) and raidRolle == "MAINTANK" then
            return true
        end
    end
    return false
end
B.IstTank = IstTank

-- Gilt das Fenster JETZT -- eingeschaltet, und fuer diese Art von
-- Gruppe gewuenscht? Die beiden Haken sind Vorgabe AN: wer das Fenster
-- einschaltet und nichts weiter stellt, sieht es ueberall.
function B.Gilt()
    local e = Einstellung()
    if not e["an"] then return false end
    if IsInRaid() then return e["imRaid"] ~= false end
    -- In der 5er-Gruppe gibt es EINEN Tank; das Fenster dort ist die
    -- Ausnahme und darum Vorgabe aus.
    if (GetNumGroupMembers() or 0) > 0 then return e["inGruppe"] == true end
    -- Allein (0.131.0): Vorgabe aus.
    return e["allein"] == true
end

-- DIE VORSCHAU haengt an der der Gruppe (G.Vorschau): EIN Tank je zehn
-- Mitglieder, aufgerundet -- 5 -> 1, 10 -> 1, 25 -> 3, 40 -> 4.
-- Aufgefuellt wird mit "player", dem einen Token, den es immer gibt.
local function VorschauZahl()
    local G = S.rahmen.gruppe
    local v = (type(G) == "table" and type(G.Vorschau) == "function")
        and W.Zahl(G.Vorschau()) or 0
    if not v or v < 1 then return 0 end
    return math.ceil(v / 10)
end
B.VorschauZahl = VorschauZahl

-- Die Token aller Tanks, in der Reihenfolge der Gruppe. Zweite
-- Rueckgabe: wie viele es sind.
function B.Einheiten()
    local da = {}
    local probe = B.An() and VorschauZahl() or 0
    if not B.Gilt() and probe == 0 then return da, 0 end
    local n = B.Gilt() and (GetNumGroupMembers() or 0) or 0
    if not B.Gilt() then
        -- nichts Echtes: nur die Vorschau unten
    elseif n == 0 then
        -- Allein: der Spieler, wenn er ein Tank ist.
        if IstTank("player") then da[#da + 1] = "player" end
    elseif IsInRaid() then
        for i = 1, n do
            if IstTank("raid" .. i, i) then da[#da + 1] = "raid" .. i end
        end
    else
        if IstTank("player") then da[#da + 1] = "player" end
        for i = 1, n - 1 do
            if IstTank("party" .. i) then da[#da + 1] = "party" .. i end
        end
    end
    for _ = #da + 1, probe do da[#da + 1] = "player" end
    return da, #da
end

local MASS_RUECKFALL = {breite = 100, hoehe = 40}
local function Masse()
    local Vorl = S.kern.vorlage
    local v = (type(Vorl) == "table" and type(Vorl.Holen) == "function")
        and Vorl.Holen(RAHMEN) or nil
    if type(v) == "table" and type(v.breite) == "number"
        and type(v.hoehe) == "number"
    then
        return v.breite, v.hoehe
    end
    return MASS_RUECKFALL.breite, MASS_RUECKFALL.hoehe
end
B.Masse = Masse

local function Halter()
    if halter then return halter end
    local e = Einstellung()
    halter = CreateFrame("Frame", S.PRAEFIX .. "Gruppentanks", UIParent)
    P.Groesse(halter, Masse())
    -- Links der Mitte: dort steht nichts von Sana, und der Griff ist
    -- beim ersten Einschalten sofort zu finden.
    P.Punkt(halter, "CENTER", UIParent, "CENTER", -300, 0)
    V.Stellen(halter, e)
    V.Griff(halter, "Tanks", Einstellung)
    return halter
end
B.Halter = Halter

-- Gespart wird nur auf dem Weg der Gruppenereignisse (0.168.22;
-- K.GroesseMelden): der Lauscher unten setzt den Merker für die Dauer
-- seines Aufrufs. Im Kampf vorgemerkt läuft das Aufbauen später OHNE
-- ihn, also voll.
local sparsam = false
local function AuslegenJetzt()
    local e = Einstellung()
    local h = Halter()
    local jeBlock = math.max(1, W.Zahl(e["jeBlock"]) or 5)
    local ax = W.Zahl(e["abstandX"]) or 3
    local ay = W.Zahl(e["abstandY"]) or 3
    local senkrecht = e["senkrecht"] ~= false
    local breite, hoehe = Masse()
    for i, knopf in ipairs(knoepfe) do
        local innen = (i - 1) % jeBlock
        local block = math.floor((i - 1) / jeBlock)
        local x, y
        if senkrecht then
            x = block * (breite + ax)
            y = -innen * (hoehe + ay)
        else
            x = innen * (breite + ax)
            y = -block * (hoehe + ay)
        end
        knopf:ClearAllPoints()
        P.Punkt(knopf, "TOPLEFT", h, "TOPLEFT", x, y)
        P.Groesse(knopf, breite, hoehe)
        K.GroesseMelden(knopf, breite, hoehe, sparsam)
    end
    -- Der Halter (und mit ihm der Griff) umschliesst die Tanks.
    local gezaehlt = math.max(1, vorhanden)
    local imBlock = math.min(jeBlock, gezaehlt)
    local bloecke = math.ceil(gezaehlt / jeBlock)
    if senkrecht then
        P.Groesse(h, bloecke * breite + (bloecke - 1) * ax,
            imBlock * hoehe + (imBlock - 1) * ay)
    else
        P.Groesse(h, imBlock * breite + (imBlock - 1) * ax,
            bloecke * hoehe + (bloecke - 1) * ay)
    end
    -- Der Titel als Reiter (0.132.0), nur ueber einem besetzten Fenster.
    V.Reiter(h, e["titel"] == true and vorhanden > 0, "Tanks")
end
B.AuslegenJetzt = AuslegenJetzt

-- AUSSEHEN, VORLAGE UND KLICKBELEGUNG ERBEN EINMAL VON DER GRUPPE. Ein
-- frischer Rahmen hat nichts davon; wer das Fenster einschaltet, will
-- die Tanks sehen und heilen wie in der Gruppe und nicht erst alles
-- abschreiben. EINMAL, mit Merker: wer ein Erbe danach loest, bekommt
-- es nicht bei jedem Laden zurueck.
local function ErbeLegen()
    local t = (type(Sp) == "table" and type(Sp.Teil) == "function")
        and Sp.Teil(RAHMEN) or nil
    if type(t) ~= "table" or t["erbeGelegt"] == true then return false end
    t["erbeGelegt"] = true
    if type(Sp.Erben) ~= "function" then return false end
    local gelegt = 0
    for _, was in ipairs({"aussehen", "vorlage", "klick"}) do
        if W.Gelingt(Sp.Erben, RAHMEN, was, "gruppe") then gelegt = gelegt + 1 end
    end
    return gelegt > 0
end
B.ErbeLegen = ErbeLegen

local function AufbauenJetzt()
    if B.An() then ErbeLegen() end
    local einheiten, zahl = B.Einheiten()
    vorhanden = zahl
    if #einheiten == 0 and #knoepfe == 0 then return end
    local h = Halter()
    for i = 1, #einheiten do
        if not knoepfe[i] then
            knoepfe[i] = K.Anlegen(h, RAHMEN)
        end
        if knoepfe[i].zustand.charakter ~= einheiten[i] then
            K.Charakter(knoepfe[i], einheiten[i])
        else
            -- Derselbe Token: steht noch derselbe dahinter? Bis
            -- 0.168.21 deckte das "groesse" des Auslegens einen
            -- Personenwechsel mit ab -- das wird jetzt gespart.
            K.Nachsehen(knoepfe[i])
        end
    end
    for i = #einheiten + 1, #knoepfe do
        if knoepfe[i].zustand.charakter ~= nil then
            K.Charakter(knoepfe[i], nil)
        end
    end
    AuslegenJetzt()
end
B.AufbauenJetzt = AufbauenJetzt

-- GANZ durch Kern/Kampf: anlegen, zuweisen und verschieben sind auf
-- geschuetzten Knoepfen im Kampf verboten.
local function Aufbauen()
    -- IM KAMPF WENIGSTENS ZEIGEN, WER DA STEHT (0.168.21): das Aufbauen
    -- wartet bis nach dem Kampf, die Knöpfe behalten ihren Token --
    -- aber hinter dem kann jetzt ein anderer stehen (K.Nachsehen).
    if not Kampf.Frei() then
        for _, knopf in ipairs(knoepfe) do K.Nachsehen(knopf) end
    end
    return Kampf.Aufschieben("gruppentanks:aufbauen", AufbauenJetzt)
end
B.Aufbauen = Aufbauen

local ERLAUBT = {
    ["an"] = "boolean", ["inGruppe"] = "boolean", ["imRaid"] = "boolean",
    ["allein"] = "boolean", ["titel"] = "boolean",
    ["senkrecht"] = "boolean",
    ["jeBlock"] = "number", ["abstandX"] = "number", ["abstandY"] = "number",
}
B.ERLAUBT = ERLAUBT
local GRENZEN = {["jeBlock"] = {1, 40}, ["abstandX"] = {0, 60},
    ["abstandY"] = {0, 60}}
B.GRENZEN = GRENZEN

function B.Stellen(schluessel, wert)
    if ERLAUBT[schluessel] ~= type(wert) then return false end
    local g = GRENZEN[schluessel]
    if g and (wert < g[1] or wert > g[2]) then return false end
    local t = (type(Sp) == "table" and type(Sp.Teil) == "function")
        and Sp.Teil(RAHMEN) or nil
    if type(t) ~= "table" then return false end
    t[schluessel] = wert
    Aufbauen()
    return true
end

local lauscher = CreateFrame("Frame")
B.lauscher = lauscher
local function Anmelden(name)
    if type(Kann) == "table" and type(Kann.EreignisGilt) == "function"
        and not Kann.EreignisGilt(name)
    then
        return false
    end
    lauscher:RegisterEvent(name)
    return true
end
Anmelden("PLAYER_ENTERING_WORLD")
Anmelden("GROUP_ROSTER_UPDATE")
Anmelden("PLAYER_ROLES_ASSIGNED")
Anmelden("ROLE_CHANGED_INFORM")
lauscher:SetScript("OnEvent", function(_, ereignis)
    -- Nach einem Ladebildschirm voll (wie die Gruppe, 0.168.18).
    sparsam = (ereignis ~= "PLAYER_ENTERING_WORLD")
    Aufbauen()
    sparsam = false
end)

if S.kern.vorlage and S.kern.vorlage.Horchen then
    S.kern.vorlage.Horchen(function(art)
        if art == RAHMEN then Aufbauen() end
    end)
end

-- Was dieser Rahmen sieht -- fuer /sana gruppentanks.
function B.Bericht()
    local e = Einstellung()
    local breite, hoehe = Masse()
    local z = {}
    z[#z + 1] = "an: " .. tostring(e["an"] and true or false)
        .. "   5er: " .. tostring(e["inGruppe"] == true)
        .. "   Schlachtzug: " .. tostring(e["imRaid"] ~= false)
        .. "   gilt jetzt: " .. tostring(B.Gilt())
        .. "   Vorschau: " .. tostring(VorschauZahl())
    z[#z + 1] = "Masse aus der Vorlage \"" .. RAHMEN .. "\": "
        .. tostring(breite) .. "x" .. tostring(hoehe)
        .. "   je Reihe: " .. tostring(e["jeBlock"])
        .. ((e["senkrecht"] ~= false) and "   senkrecht" or "   waagerecht")
    z[#z + 1] = "Knöpfe: " .. #knoepfe .. "   Tanks: " .. vorhanden
    for i = 1, #knoepfe do
        local knopf = knoepfe[i]
        local u = knopf.zustand.charakter
        if u then
            local rolle = W.Ruf(UnitGroupRolesAssigned, u)
            z[#z + 1] = "  " .. i .. ": " .. tostring(u)
                .. (knopf:IsShown() and " (sichtbar)" or " (versteckt)")
                .. "   Rolle: " .. (W.Lesbar(rolle) and tostring(rolle) or "GEHEIM")
        end
    end
    return z
end
