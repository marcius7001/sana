--[==[
Profil nach Ort, und Fenster anderer Addons ausblenden (0.149.0).

Verlangt: "Wäre es möglich (dadurch dass wir jetzt ja viel on the fly
umschalten können), Bedingungen zu setzen, dass beim Betreten ein
bestimmtes Profil geladen wird und ausgewählte Addons ausgeblendet
werden, um die Oberfläche von Dingen zu befreien, die man in einer
Instanz nicht benötigt?" -- und auf die Rückfrage: "beides gern, mit
dem Hinweis, dass die Rahmenliste experimentell ist".

=====================================================================
1. PROFIL NACH ORT
=====================================================================
Der Client sagt, wo man ist: IsInInstance() gibt (inInstanz, Art) mit
Art "none", "party", "raid", "pvp", "arena", "scenario" (so liest es
auch Blizzard, Blizzard_UnitPopupShared/UnitPopupSharedButtonMixins.lua
:545). Je Ort kann ein Profil stehen; betritt man ihn, wechselt
Kern/Profil dorthin -- seit 0.147.0 ohne /reload, im Kampf nach dem
Kampf.

OHNE REGEL BLEIBT, WAS IST -- mit einer Ausnahme: wer durch eine Regel
in ein Profil kam und an einen Ort OHNE Regel geht, bekommt das Profil
zurück, das er vorher hatte ("zurueck"). Sonst stünde man nach dem
Dungeon für immer im Dungeonprofil. Eine Regel für die offene Welt
braucht es dafür nicht.

GEWECHSELT WIRD NUR, WENN DER ORT WECHSELT (und beim Anmelden). Wer im
Dungeon von Hand ein anderes Profil wählt, behält es, bis er den Ort
verlässt -- die Regel fasst nicht alle paar Sekunden nach.

JE CHARAKTER, wie die Profile selbst: SanaProfile.orte[Charakter] =
{an =, regeln = {ort = Profilname}, zurueck =, rahmen =, rahmenWo =}.
Kontoweit abgelegt, weil es ÜBER den Profilen steht -- eine Regel, die
im Profil läge, verschwände mit dem Wechsel, den sie auslöst.

=====================================================================
2. FENSTER AUSBLENDEN -- EXPERIMENTELL
=====================================================================
EIN ADDON KANN EIN ANDERES ZUR LAUFZEIT NICHT ABSCHALTEN:
C_AddOns.DisableAddOn wirkt erst nach /reload. Was geht, ist einzelne
RAHMEN zu verstecken -- über ihren globalen Namen (den zeigt /fstack).

Was daran unsicher ist, und warum "experimentell" auf der Seite steht:
  * Das Addon läuft weiter; nur sein Fenster ist nicht zu sehen.
  * Viele Addons zeigen ihr Fenster von selbst wieder. Darum hängt an
    jedem genannten Rahmen EIN Haken hinter Show (hooksecurefunc -- er
    ersetzt nichts): solange der Rahmen versteckt sein soll, versteckt
    er ihn wieder.
  * Ein GESCHÜTZTER Rahmen lässt sich im Kampf nicht verstecken. Dann
    wird aufgeschoben (Kern/Kampf), und der Haken fasst im Kampf nicht
    an.
  * Wieder gezeigt wird nur, was DIESES Modul versteckt hat und was
    vorher zu sehen war.
  * UIParent und WorldFrame werden abgewiesen, ebenso Sanas eigene
    Rahmen -- die haben ihre Schalter.

/sana ort druckt, was dieses Modul sieht.
]==]
local _, S = ...
local O = {}
S.kern.ortsprofil = O

local W = S.kern.werte

-- Die Orte in der Reihenfolge der Seite. "welt" ist alles ausserhalb
-- einer Instanz.
O.ORTE = {"welt", "dungeon", "schlachtzug", "schlachtfeld", "arena", "szenario"}
local ORT_VON = {["none"] = "welt", ["party"] = "dungeon", ["raid"] = "schlachtzug",
    ["pvp"] = "schlachtfeld", ["arena"] = "arena", ["scenario"] = "szenario"}
O.ORT_VON = ORT_VON
local ORT_DA = {}
for _, o in ipairs(O.ORTE) do ORT_DA[o] = true end

-- Wo Fenster ausgeblendet werden. Die Liste ist die Reihenfolge der
-- Auswahl.
O.WO = {"instanzen", "pve", "schlachtzug"}
local WO_ORTE = {
    ["instanzen"] = {dungeon = true, schlachtzug = true, schlachtfeld = true,
        arena = true, szenario = true},
    ["pve"] = {dungeon = true, schlachtzug = true},
    ["schlachtzug"] = {schlachtzug = true},
}
O.WO_ORTE = WO_ORTE

local function Profil() return S.kern.profil end

-------------------------------------------------
-- Die Ablage, je Charakter
-------------------------------------------------
local function Ablage()
    local P = Profil()
    if type(P) ~= "table" or type(P.DB) ~= "function"
        or type(P.Charakter) ~= "function" then
        return nil
    end
    local ich = P.Charakter()
    if type(ich) ~= "string" or ich == "" then return nil end
    local db = P.DB()
    if type(db.orte) ~= "table" then db.orte = {} end
    if type(db.orte[ich]) ~= "table" then db.orte[ich] = {} end
    local a = db.orte[ich]
    if type(a.regeln) ~= "table" then a.regeln = {} end
    return a
end
O.Ablage = Ablage

function O.An()
    local a = Ablage()
    return a ~= nil and a.an == true
end

-------------------------------------------------
-- Wo bin ich
-------------------------------------------------
function O.Ort()
    if type(IsInInstance) ~= "function" then return "welt" end
    local drin, art = W.Ruf(IsInInstance)
    if not W.Lesbar(art) or type(art) ~= "string" then return "welt" end
    -- Eine Art, die dieser Stand nicht kennt, ist IN einer Instanz
    -- trotzdem nicht "Welt": dann lieber keine Regel als die falsche.
    local ort = ORT_VON[art]
    if ort then return ort end
    if W.Lesbar(drin) and drin then return nil end
    return "welt"
end

function O.Regel(ort)
    local a = Ablage()
    if not a or not ORT_DA[ort] then return nil end
    local name = a.regeln[ort]
    return (type(name) == "string" and name ~= "") and name or nil
end

-------------------------------------------------
-- Fenster ausblenden (experimentell)
-------------------------------------------------
-- name -> true: dieser Rahmen SOLL gerade versteckt sein.
local soll = {}
-- name -> true: von uns versteckt, und er war vorher zu sehen.
local versteckt = {}
-- rahmen -> true: der Haken hinter Show haengt schon.
local gehakt = setmetatable({}, {__mode = "k"})
O.soll, O.versteckt = soll, versteckt

-- Die Namen aus dem Feld: durch Komma, Strichpunkt oder Leerraum
-- getrennt, jeder einmal, in der Reihenfolge der Eingabe.
function O.Namen(text)
    local liste, da = {}, {}
    if type(text) ~= "string" then return liste end
    for name in text:gmatch("[^,;%s]+") do
        if not da[name] then
            da[name] = true
            liste[#liste + 1] = name
        end
    end
    return liste
end

-- Der Rahmen zu einem Namen, oder nil und der Grund.
local function Rahmen(name)
    if type(name) ~= "string" or name == "" then return nil, "kein Name" end
    if name == "UIParent" or name == "WorldFrame" then
        return nil, "wird nicht versteckt"
    end
    if type(S.PRAEFIX) == "string" and S.PRAEFIX ~= ""
        and name:sub(1, #S.PRAEFIX) == S.PRAEFIX then
        return nil, "eigener Rahmen"
    end
    local f = _G[name]
    if type(f) ~= "table" or type(f.Hide) ~= "function"
        or type(f.Show) ~= "function" or type(f.IsShown) ~= "function" then
        return nil, "nicht gefunden"
    end
    return f
end
O.Rahmen = Rahmen

local function Geschuetzt(f)
    if type(f.IsProtected) ~= "function" then return false end
    local g = W.Ruf(f.IsProtected, f)
    return W.Lesbar(g) and g and true or false
end

local function ImKampf()
    local Kampf = S.kern.kampf
    return type(Kampf) == "table" and type(Kampf.Frei) == "function"
        and not Kampf.Frei()
end

local function Haken(name, f)
    if gehakt[f] or type(hooksecurefunc) ~= "function" then return end
    gehakt[f] = true
    pcall(hooksecurefunc, f, "Show", function(selbst)
        if not soll[name] then return end
        -- Im Kampf nicht an einen geschuetzten Rahmen: das waere ein
        -- gesperrter Zug mitten in fremdem Code.
        --
        -- ABER NACH DEM KAMPF (0.168.6, Revision Fund 2.7): bis dahin
        -- kehrte der Haken hier einfach um, und das Fenster blieb bis
        -- zum nächsten Ortswechsel stehen.
        if Geschuetzt(selbst) and ImKampf() then
            local Kampf = S.kern.kampf
            if type(Kampf) == "table" and type(Kampf.Aufschieben) == "function" then
                Kampf.Aufschieben("ortsprofil:fenster", function()
                    O.FensterStellen(O.Ort())
                end)
            end
            return
        end
        versteckt[name] = true
        pcall(selbst.Hide, selbst)
    end)
end

local function EinenVerstecken(name)
    local f = Rahmen(name)
    if not f then return false end
    soll[name] = true
    Haken(name, f)
    local sichtbar = W.Ruf(f.IsShown, f)
    if not (W.Lesbar(sichtbar) and sichtbar) then return true end
    if Geschuetzt(f) and ImKampf() then return false end
    versteckt[name] = true
    return (pcall(f.Hide, f))
end

local function EinenZeigen(name)
    soll[name] = nil
    if not versteckt[name] then return true end
    local f = Rahmen(name)
    if not f then versteckt[name] = nil return false end
    if Geschuetzt(f) and ImKampf() then return false end
    versteckt[name] = nil
    return (pcall(f.Show, f))
end

-- Soll an diesem Ort ausgeblendet werden?
function O.BlendetAus(ort)
    local a = Ablage()
    if not a or a.rahmenAn ~= true then return false end
    local wo = WO_ORTE[a.rahmenWo] or WO_ORTE["instanzen"]
    return wo[ort] == true
end

-- Die Fenster auf den Stand des Ortes bringen. Mehrfach rufbar.
function O.FensterStellen(ort)
    local a = Ablage()
    local namen = a and O.Namen(a.rahmen) or {}
    local will = {}
    if O.BlendetAus(ort) then
        for _, name in ipairs(namen) do will[name] = true end
    end
    local offen = false
    -- Erst zeigen, was nicht mehr versteckt sein soll -- auch Namen,
    -- die inzwischen aus dem Feld gestrichen sind.
    local weg = {}
    for name in pairs(soll) do if not will[name] then weg[#weg + 1] = name end end
    for name in pairs(versteckt) do
        if not will[name] and not soll[name] then weg[#weg + 1] = name end
    end
    for _, name in ipairs(weg) do
        if not EinenZeigen(name) and versteckt[name] then offen = true end
    end
    for _, name in ipairs(namen) do
        if will[name] and not EinenVerstecken(name) and Rahmen(name) then
            offen = true
        end
    end
    -- Was im Kampf nicht ging, nach dem Kampf.
    local Kampf = S.kern.kampf
    if offen and type(Kampf) == "table" and type(Kampf.Aufschieben) == "function"
        and ImKampf() then
        Kampf.Aufschieben("ortsprofil:fenster", function() O.FensterStellen(O.Ort()) end)
    end
    return not offen
end

-------------------------------------------------
-- Pruefen: der Ort hat gewechselt (oder es wurde etwas gestellt)
-------------------------------------------------
local letzterOrt = nil
function O.LetzterOrt() return letzterOrt end

-- hart: auch ohne Ortswechsel (beim Stellen einer Regel).
function O.Pruefen(hart)
    local ort = O.Ort()
    local gewechselt = (ort ~= letzterOrt)
    letzterOrt = ort
    if ort == nil then return false, "unbekannter Ort" end
    -- Die Fenster bei jedem Aufruf: sie haengen nicht am Profil.
    O.FensterStellen(ort)
    if not (gewechselt or hart) then return false, "gleicher Ort" end

    local a = Ablage()
    local P = Profil()
    if not a or a.an ~= true or type(P) ~= "table" then return false, "aus" end
    local aktiv = P.Aktiv()
    local ziel = O.Regel(ort)
    if ziel then
        if not P.Vorhanden(ziel) then return false, "das Profil gibt es nicht" end
        if ziel == aktiv then return false, "schon aktiv" end
        -- Wohin es zurueckgeht, steht fest, sobald die ERSTE Regel
        -- greift -- von Regel zu Regel bleibt es dasselbe.
        if a.zurueck == nil then a.zurueck = aktiv end
        return P.Wechseln(ziel)
    end
    -- Kein Ziel: zurueck auf das, was vor den Regeln galt.
    local zurueck = a.zurueck
    a.zurueck = nil
    if type(zurueck) == "string" and zurueck ~= aktiv and P.Vorhanden(zurueck) then
        return P.Wechseln(zurueck)
    end
    return false, "keine Regel"
end

-------------------------------------------------
-- Stellen
-------------------------------------------------
function O.AnStellen(an)
    local a = Ablage()
    if not a then return false end
    a.an = an and true or nil
    -- Abgeschaltet: was eine Regel geladen hat, bleibt -- der Nutzer
    -- hat die Automatik abgestellt, nicht das Profil.
    if not a.an then a.zurueck = nil end
    O.Pruefen(true)
    return true
end

-- name == nil nimmt die Regel weg.
function O.RegelStellen(ort, name)
    local a = Ablage()
    if not a or not ORT_DA[ort] then return false end
    local P = Profil()
    if name ~= nil and not (type(name) == "string" and type(P) == "table"
        and P.Vorhanden(name)) then
        return false
    end
    a.regeln[ort] = name
    if ort == O.Ort() then O.Pruefen(true) end
    return true
end

function O.RahmenAnStellen(an)
    local a = Ablage()
    if not a then return false end
    a.rahmenAn = an and true or nil
    O.FensterStellen(O.Ort())
    return true
end

function O.RahmenStellen(text)
    local a = Ablage()
    if not a then return false end
    local namen = O.Namen(text)
    a.rahmen = (#namen > 0) and table.concat(namen, ", ") or nil
    O.FensterStellen(O.Ort())
    return true
end

function O.WoStellen(wo)
    local a = Ablage()
    if not a or not WO_ORTE[wo] then return false end
    a.rahmenWo = wo
    O.FensterStellen(O.Ort())
    return true
end

-- Ein geloeschtes Profil steht in keiner Regel mehr. Gerufen von der
-- Seite beim Auffrischen und vom Bericht.
function O.Aufraeumen()
    local a = Ablage()
    local P = Profil()
    if not a or type(P) ~= "table" then return 0 end
    local n = 0
    for ort, name in pairs(a.regeln) do
        if not P.Vorhanden(name) then
            a.regeln[ort] = nil
            n = n + 1
        end
    end
    if a.zurueck ~= nil and not P.Vorhanden(a.zurueck) then a.zurueck = nil end
    return n
end

-------------------------------------------------
-- Ereignisse
-------------------------------------------------
local lauscher = CreateFrame("Frame")
O.lauscher = lauscher
for _, name in ipairs({"PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA"}) do
    local Kann = S.kern.kann
    if type(Kann) ~= "table" or type(Kann.EreignisGilt) ~= "function"
        or Kann.EreignisGilt(name) then
        pcall(lauscher.RegisterEvent, lauscher, name)
    end
end
lauscher:SetScript("OnEvent", function() pcall(O.Pruefen) end)

-------------------------------------------------
-- Bericht: /sana ort
-------------------------------------------------
function O.Bericht()
    local z = {}
    local a = Ablage()
    if not a then
        z[#z + 1] = "Der eigene Name ist nicht lesbar -- keine Regeln."
        return z
    end
    local P = Profil()
    local roh = "?"
    if type(IsInInstance) == "function" then
        local drin, art = W.Ruf(IsInInstance)
        roh = W.Lesbar(art) and tostring(art) or "GEHEIM"
        roh = roh .. " (in Instanz: " .. (W.Lesbar(drin) and tostring(drin) or "GEHEIM") .. ")"
    end
    z[#z + 1] = "Ort: " .. tostring(O.Ort()) .. "   IsInInstance: " .. roh
    z[#z + 1] = "Profil nach Ort: " .. (a.an == true and "an" or "aus")
        .. "   aktiv: " .. tostring(type(P) == "table" and P.Aktiv() or "?")
        .. "   zurück auf: " .. tostring(a.zurueck or "--")
    for _, ort in ipairs(O.ORTE) do
        local name = a.regeln[ort]
        z[#z + 1] = "  " .. ort .. ": " .. tostring(name or "--")
            .. ((name and type(P) == "table" and not P.Vorhanden(name))
                and "  (GIBT ES NICHT)" or "")
    end
    z[#z + 1] = "Fenster ausblenden (experimentell): "
        .. (a.rahmenAn == true and "an" or "aus") .. "   wo: "
        .. tostring(a.rahmenWo or "instanzen") .. "   hier: "
        .. tostring(O.BlendetAus(O.Ort()))
    for _, name in ipairs(O.Namen(a.rahmen)) do
        local f, grund = Rahmen(name)
        local text = "  " .. name .. ": "
        if not f then
            text = text .. tostring(grund)
        else
            local sichtbar = W.Ruf(f.IsShown, f)
            text = text .. (soll[name] and "soll versteckt sein" or "frei")
                .. ", " .. ((W.Lesbar(sichtbar) and sichtbar) and "zu sehen" or "nicht zu sehen")
                .. (versteckt[name] and ", von hier versteckt" or "")
                .. (Geschuetzt(f) and ", GESCHÜTZT (im Kampf nicht zu stellen)" or "")
        end
        z[#z + 1] = text
    end
    return z
end

return O
