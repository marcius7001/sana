--[[
Sana im Bearbeitungsmodus des Spiels (0.168.14).

Kern/Verschieben.lua schaltet die Griffe und gibt ihnen dort den
Auswahlrahmen des Spiels (0.168.13). Hier steht, was dazu ein FENSTER
braucht: das Feld neben dem Bearbeitungsmodus-Fenster, in dem je
Unitframe ein Haken sagt, ob sein Auswahlrahmen dort zu sehen ist --
wie die Haken "Gruppenrahmen", "Bossfenster" im Fenster des Spiels.

WOHER DIE TEILE KOMMEN (alle forever):
    EditModeManagerSettingCheckButtonTemplate
        Blizzard_EditMode/Shared/EditModeTemplates.xml:36
        SetLabelText, SetCallback(fn(gehakt, vomNutzer)),
        SetControlChecked -- ResizeCheckButtonMixin,
        Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:1131-1172
    DialogBorderTranslucentTemplate
        Blizzard_SharedXML/Shared/Dialog/DialogTemplates.xml:97
Eine Anmeldung für fremde Einträge IM Fenster des Spiels gibt es nicht
(die Haken dort sind fest verdrahtete Kontoeinstellungen); darum ein
eigenes Feld daneben, aus denselben Vorlagen.

WO ES STEHT: LINKS neben dem Fenster des Spiels, oben bündig -- und
rechts, wenn links kein Platz ist. NICHT darunter: dort hängt bei
diesem Nutzer schon das Feld eines anderen Addons.

WAS GEMERKT WIRD: nur die AUSGEBLENDETEN, unter dem Namen des Griffs,
in SanaDB["bearbeitungsmodus"]["aus"]. Ein neues Unitframe ist damit
ohne Zutun zu sehen.

FEHLT EINE VORLAGE, gibt es kein Feld, und sonst ändert sich nichts.
]]
local _, S = ...
S.oberflaeche = S.oberflaeche or {}
local B = {}
S.oberflaeche.bearbeitungsmodus = B

local V = S.kern.verschieben
local Sp = S.kern.speicher

local SPALTEN = 2
local SPALTE = 225          -- fixedWidth der Vorlage
local ZEILE = 32            -- fixedHeight der Vorlage
local RAND = 16
local KOPF = 26
local LUFT = 4
B.SPALTEN, B.SPALTE, B.ZEILE = SPALTEN, SPALTE, ZEILE

-------------------------------------------------
-- Gemerkt
-------------------------------------------------
local function Ablage()
    if type(Sp) ~= "table" or type(Sp.Teil) ~= "function" then return nil end
    local t = Sp.Teil("bearbeitungsmodus")
    if type(t) ~= "table" then return nil end
    if type(t["aus"]) ~= "table" then t["aus"] = {} end
    return t["aus"]
end

function B.Gezeigt(name)
    local aus = Ablage()
    return not (aus and type(name) == "string" and aus[name] == true)
end

function B.Stellen(name, gezeigt)
    local aus = Ablage()
    if not aus or type(name) ~= "string" or name == "" then return false end
    -- nil und nicht false: gemerkt werden nur die ausgeblendeten.
    aus[name] = (not gezeigt) and true or nil
    if type(V.ImModus) == "function" and V.ImModus() then V.Aussehen("spiel") end
    return true
end

-- Kern/Verschieben fragt hier, ohne dieses Modul zu kennen.
V.verborgen = function(name) return not B.Gezeigt(name) end

-------------------------------------------------
-- Das Feld
-------------------------------------------------
local feld = nil
local kaputt = false
local haken = {}            -- je Griffname der Haken
B.haken = haken
function B.Feld() return feld end

local function Bauen()
    if feld or kaputt then return feld end
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(100)
    f:EnableMouse(true)         -- Klicks neben die Haken fallen nicht durch
    f:Hide()
    if not pcall(CreateFrame, "Frame", nil, f, "DialogBorderTranslucentTemplate") then
        kaputt = true
        return nil
    end
    local titel = f:CreateFontString(nil, "OVERLAY")
    titel:SetFontObject("GameFontNormal")
    titel:SetPoint("TOPLEFT", f, "TOPLEFT", RAND + 4, -RAND + 2)
    titel:SetText(S.NAME)
    f.sanaTitel = titel
    feld = f
    return f
end

local function HakenFuer(eintrag)
    local name = eintrag.name
    local h = haken[name]
    if h then return h end
    local ok, cb = pcall(CreateFrame, "Frame", nil, feld,
        "EditModeManagerSettingCheckButtonTemplate")
    if not ok or type(cb) ~= "table" or type(cb.SetCallback) ~= "function"
        or type(cb.SetControlChecked) ~= "function" then
        kaputt = true
        return nil
    end
    cb:SetCallback(function(gehakt, vomNutzer)
        -- Nur der Klick des Nutzers schreibt: SetControlChecked ruft
        -- den Rückruf auch (vomNutzer = false), und das Stellen beim
        -- Öffnen soll nichts merken.
        if vomNutzer then B.Stellen(name, gehakt and true or false) end
    end)
    haken[name] = cb
    return cb
end

-- Neben das Fenster des Spiels. LINKS, wenn dort Platz ist.
local function Andocken()
    local M = _G.EditModeManagerFrame
    if not feld or type(M) ~= "table" or type(M.GetLeft) ~= "function" then return false end
    feld:ClearAllPoints()
    local links = M:GetLeft()
    if type(links) == "number" and links < feld:GetWidth() + LUFT then
        feld:SetPoint("TOPLEFT", M, "TOPRIGHT", LUFT, 0)
        feld.sanaSeite = "rechts"
    else
        feld:SetPoint("TOPRIGHT", M, "TOPLEFT", -LUFT, 0)
        feld.sanaSeite = "links"
    end
    return true
end

-- Die Haken auf den Stand der Griffe bringen: es können Unitframes
-- dazugekommen sein (Tanks, Bosse), und ein eigenes Fenster kann
-- umbenannt worden sein.
function B.Auffrischen()
    if not Bauen() then return 0 end
    for _, cb in pairs(haken) do cb:Hide() end
    local n = 0
    for _, eintrag in ipairs(V.griffe) do
        local cb = HakenFuer(eintrag)
        if not cb then
            feld:Hide()
            return 0
        end
        local t = eintrag.griff.sanaText
        local text = (t and t:GetText()) or eintrag.name
        if type(cb.SetLabelText) == "function" then
            cb:SetLabelText(text)
        elseif cb.Label then
            cb.Label:SetText(text)
        end
        cb:SetControlChecked(B.Gezeigt(eintrag.name))
        cb:ClearAllPoints()
        cb:SetPoint("TOPLEFT", feld, "TOPLEFT",
            RAND + (n % SPALTEN) * SPALTE,
            -(RAND + KOPF + math.floor(n / SPALTEN) * ZEILE))
        cb:Show()
        n = n + 1
    end
    feld:SetSize(2 * RAND + SPALTEN * SPALTE,
        2 * RAND + KOPF + math.ceil(n / SPALTEN) * ZEILE)
    Andocken()
    return n
end

function B.Oeffnen()
    local n = B.Auffrischen()
    if n == 0 or not feld then return false end
    -- Die Skala des Fensters, an dem es hängt -- sonst passt es bei
    -- einer anderen Oberflächenskala nicht daneben.
    local M = _G.EditModeManagerFrame
    if type(M) == "table" and type(M.GetScale) == "function" then
        local s = M:GetScale()
        if type(s) == "number" and s > 0 then feld:SetScale(s) end
    end
    feld:Show()
    return true
end

function B.Schliessen()
    if feld then feld:Hide() end
end

do
    local R = _G.EventRegistry
    if type(R) == "table" and type(R.RegisterCallback) == "function" then
        pcall(R.RegisterCallback, R, "EditMode.Enter", function() B.Oeffnen() end, B)
        pcall(R.RegisterCallback, R, "EditMode.Exit", function() B.Schliessen() end, B)
    end
end
