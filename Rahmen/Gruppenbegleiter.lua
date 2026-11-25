--[[
Die Begleiter der Gruppe in einem EIGENEN FENSTER (0.111.0).

Verlangt: "ein eigenes Begleiterfenster -- in grösseren Gruppen macht
sich das besser, als wenn die Begleiter am Frame hängen", und dazu
"einschaltbar für 5er und Raid".

DER ACHTE RAHMEN. "gruppenbegleiter" ist eine Vorlagenart wie
"gruppe" und "gruppenziel": eigene Masse, eigene Indikatoren, eigene
Klickbelegung. Es gibt ihn VIELFACH (Sp.MEHRFACH).

DER TOKEN
=========
    player  -> pet
    partyN  -> partypetN
    raidN   -> raidpetN
Fuer diese Einheiten FEUERN die Ereignisse (UNIT_HEALTH,
UNIT_POWER_UPDATE ...) -- anders als fuer "raid3target". Darum braucht
dieser Rahmen KEINEN Takt wie Rahmen/Gruppenziel.lua.

SICHTBARKEIT UEBER RegisterUnitWatch
====================================
Jedes Mitglied bekommt einen Knopf mit dem Token seines Begleiters, ob
es gerade einen hat oder nicht. K.Charakter haengt die Wache an; der
Knopf erscheint, sobald es den Begleiter gibt, und verschwindet mit
ihm -- AUCH IM KAMPF, denn das tut der sichere Zustandstreiber und
nicht wir.

LUECKENLOS AUSSERHALB DES KAMPFES
=================================
Vierzig feste Plaetze, von denen fuenf belegt sind, waeren in einem
Schlachtzug genau das, was das Fenster vermeiden soll. Darum stehen die
Knoepfe, deren Begleiter es GIBT, vorn und die uebrigen dahinter.
Geordnet wird, wenn sich etwas aendert (UNIT_PET, GROUP_ROSTER_UPDATE),
und wie alles an geschuetzten Knoepfen nur ausserhalb des Kampfes
(Kern/Kampf, Regel 2). Ruft jemand IM KAMPF einen Begleiter, erscheint
er trotzdem -- auf einem der hinteren Plaetze -- und rueckt nach dem
Kampf auf. Das ist derselbe Entwurf wie beim Umsortieren der Gruppe.

OHNE GRUPPE NICHTS. Den eigenen Begleiter zeigt allein der
Einzelrahmen "begleiter"; in der Gruppe steht er zusaetzlich hier.

IM SPIEL ZU MESSEN und hier nicht: ob Forever "raidpetN" im
Schlachtzug zuverlaessig meldet, und welche Geschoepfe der Client als
Begleiter fuehrt. /sana gruppenbegleiter druckt, was dieser Rahmen
sieht.
]]
local _, S = ...

local B = {}
S.rahmen.gruppenbegleiter = B

local K = S.rahmen.knopf
local P = S.kern.pixel
local Sp = S.kern.speicher
local V = S.kern.verschieben
local Kampf = S.kern.kampf
local W = S.kern.werte
local Kann = S.kern.kann

local RAHMEN = "gruppenbegleiter"
B.RAHMEN = RAHMEN

local halter, knoepfe = nil, {}
B.knoepfe = knoepfe
-- Wie viele Begleiter es beim letzten Ordnen GAB (die vorderen Plaetze).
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

-- Der Token des Begleiters zu dem eines Mitglieds, oder nil.
local function BegleiterEinheit(einheit)
    if type(einheit) ~= "string" then return nil end
    if einheit == "player" then return "pet" end
    local n = einheit:match("^party(%d+)$")
    if n then return "partypet" .. n end
    n = einheit:match("^raid(%d+)$")
    if n then return "raidpet" .. n end
    return nil
end
B.BegleiterEinheit = BegleiterEinheit

-- Gilt das Fenster JETZT -- eingeschaltet, und fuer diese Art von
-- Gruppe gewuenscht? Die beiden Haken sind Vorgabe AN: wer das Fenster
-- einschaltet und nichts weiter stellt, sieht es ueberall.
function B.Gilt()
    local e = Einstellung()
    if not e["an"] then return false end
    if IsInRaid() then return e["imRaid"] ~= false end
    if (GetNumGroupMembers() or 0) > 0 then return e["inGruppe"] ~= false end
    -- Allein (0.131.0): Vorgabe aus.
    return e["allein"] == true
end

-- DIE VORSCHAU (0.111.1). Verlangt: "wir brauchen dafuer auch eine
-- Gruppenvorschau". Sie haengt an der der Gruppe (G.Vorschau, die Liste
-- auf der Seite "Bearbeitungsmodus"): wer dort 25 waehlt, will das
-- ganze Bild sehen, nicht zwei Schalter bedienen.
--
-- ZWEI BEGLEITER JE FUENF MITGLIEDER, aufgerundet -- 5 -> 2, 10 -> 4,
-- 25 -> 10, 40 -> 16. Genug, um Raster und Groesse einzurichten, und
-- nah an dem, was eine Gruppe wirklich mitbringt.
--
-- AUFGEFUELLT WIRD MIT "player", wie in Rahmen/Gruppe.lua: es ist der
-- eine Token, den es immer gibt -- die Wache zeigt den Knopf also. Die
-- Vorschau gilt auch ALLEIN und in jeder Gruppenart; die beiden Haken
-- entscheiden ueber echte Begleiter, nicht ueber das Einrichten.
local function VorschauZahl()
    local G = S.rahmen.gruppe
    local v = (type(G) == "table" and type(G.Vorschau) == "function")
        and W.Zahl(G.Vorschau()) or 0
    if not v or v < 1 then return 0 end
    return math.ceil(v * 2 / 5)
end
B.VorschauZahl = VorschauZahl

-- Die Token aller Mitglieder, die vorhandenen Begleiter zuerst. Zweite
-- Rueckgabe: wie viele es gibt (in der Vorschau: wie viele gezeigt
-- werden).
function B.Einheiten()
    local alle = {}
    local probe = B.An() and VorschauZahl() or 0
    if not B.Gilt() and probe == 0 then return alle, 0 end
    local n = B.Gilt() and (GetNumGroupMembers() or 0) or 0
    if not B.Gilt() then
        -- nichts Echtes: nur die Vorschau unten
    elseif n == 0 then
        -- Allein: der eigene Begleiter.
        alle[#alle + 1] = "pet"
    elseif IsInRaid() then
        for i = 1, n do alle[#alle + 1] = "raidpet" .. i end
    else
        alle[#alle + 1] = "pet"
        for i = 1, n - 1 do alle[#alle + 1] = "partypet" .. i end
    end
    local da, fehlt = {}, {}
    for i = 1, #alle do
        local gibt = W.Ruf(UnitExists, alle[i])
        if W.Lesbar(gibt) and gibt then
            da[#da + 1] = alle[i]
        else
            fehlt[#fehlt + 1] = alle[i]
        end
    end
    -- Die Vorschau fuellt HINTER den echten auf, vor den fehlenden.
    for _ = #da + 1, probe do da[#da + 1] = "player" end
    local zahl = #da
    for i = 1, #fehlt do da[#da + 1] = fehlt[i] end
    return da, zahl
end

local MASS_RUECKFALL = {breite = 80, hoehe = 24}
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
    halter = CreateFrame("Frame", S.PRAEFIX .. "Gruppenbegleiter", UIParent)
    P.Groesse(halter, Masse())
    -- Unter der Mitte: dort steht nichts von Sana, und der Griff ist
    -- beim ersten Einschalten sofort zu finden.
    P.Punkt(halter, "CENTER", UIParent, "CENTER", 0, -200)
    V.Stellen(halter, e)
    V.Griff(halter, "Gruppenbegleiter", Einstellung)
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
    local senkrecht = e["senkrecht"] and true or false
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
    -- Der Halter (und mit ihm der Griff) umschliesst die VORHANDENEN:
    -- die Plaetze dahinter sind leer, bis im Kampf einer dazukommt.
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
    V.Reiter(h, e["titel"] == true and vorhanden > 0, "Begleiter")
end
B.AuslegenJetzt = AuslegenJetzt

-- DIE KLICKBELEGUNG ERBT EINMAL VON DER GRUPPE. Ein frischer Rahmen
-- hat keine Belegung; wer das Fenster einschaltet, will die Begleiter
-- so heilen wie die Mitglieder und nicht erst acht Zeilen abschreiben.
-- EINMAL, mit Merker: wer das Erbe danach loest, bekommt es nicht bei
-- jedem Laden zurueck.
local function ErbeLegen()
    local t = (type(Sp) == "table" and type(Sp.Teil) == "function")
        and Sp.Teil(RAHMEN) or nil
    if type(t) ~= "table" or t["klickGelegt"] == true then return false end
    t["klickGelegt"] = true
    if type(Sp.Erben) ~= "function" then return false end
    return W.Gelingt(Sp.Erben, RAHMEN, "klick", "gruppe") and true or false
end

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
    return Kampf.Aufschieben("gruppenbegleiter:aufbauen", AufbauenJetzt)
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
Anmelden("UNIT_PET")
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

-- Was dieser Rahmen sieht -- fuer /sana gruppenbegleiter.
function B.Bericht()
    local e = Einstellung()
    local breite, hoehe = Masse()
    local z = {}
    z[#z + 1] = "an: " .. tostring(e["an"] and true or false)
        .. "   5er: " .. tostring(e["inGruppe"] ~= false)
        .. "   Schlachtzug: " .. tostring(e["imRaid"] ~= false)
        .. "   gilt jetzt: " .. tostring(B.Gilt())
        .. "   Vorschau: " .. tostring(VorschauZahl())
    z[#z + 1] = "Masse aus der Vorlage \"" .. RAHMEN .. "\": "
        .. tostring(breite) .. "x" .. tostring(hoehe)
        .. "   je Reihe: " .. tostring(e["jeBlock"])
        .. (e["senkrecht"] and "   senkrecht" or "   waagerecht")
    z[#z + 1] = "Knöpfe: " .. #knoepfe .. "   vorhandene Begleiter: " .. vorhanden
    for i = 1, #knoepfe do
        local knopf = knoepfe[i]
        local u = knopf.zustand.charakter
        if u then
            local gibt = W.Ruf(UnitExists, u)
            z[#z + 1] = "  " .. i .. ": " .. tostring(u)
                .. (knopf:IsShown() and " (sichtbar)" or " (versteckt)")
                .. "   UnitExists: " .. (W.Lesbar(gibt) and tostring(gibt) or "GEHEIM")
        end
    end
    return z
end
