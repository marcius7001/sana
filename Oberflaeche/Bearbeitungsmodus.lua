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

-------------------------------------------------
-- DER DIALOG ZUM GEWAEHLTEN UNITFRAME (0.168.15)
--
-- Klickt man im Bearbeitungsmodus ein Unitframe an, erscheint unter
-- dem Feld ein kleiner Dialog, wie beim Spiel und bei dem Addon, das
-- der Anlass war: der Name, die eigene Skalierung als Regler, und zwei
-- Knöpfe.
--
-- KEINE BREITE UND HOEHE: die Maße eines Unitframes stehen in der
-- Vorlage (Designer) und gelten für jeden Knopf darin. Eine zweite
-- Stelle dafür wären zwei Wahrheiten. Der Dialog bietet, was je
-- Unitframe gilt -- die eigene Skalierung (Kern/Skala, Sk.EigenStellen)
-- -- und führt für den Rest in Sanas Fenster.
--
-- DER REGLER ist MinimalSliderWithSteppersTemplate -- derselbe, der in
-- EditModeSettingSliderTemplate steckt (EditModeTemplates.xml:122).
-- Die REIHE des Spiels wird nicht genommen: ihre Rückrufe rufen
-- EditModeSystemSettingsDialog:OnSettingValueChanged
-- (EditModeTemplates.lua:117-129), also den Dialog des Spiels.
--   Init(wert, min, max, stufen, formatierer)
--       Blizzard_SharedXML/Shared/Slider/MinimalSlider.lua:126
--   RegisterCallback("OnValueChanged", fn, besitzer)      ebd.:35
-- INIT KANN DEN RUECKRUF FEUERN (das Skript des vorigen Init hängt
-- noch): darum der Merker "stellt".
-------------------------------------------------
local Sk = S.kern.skala
local L = S.kern.sprache
local function T(text)
    if type(L) == "table" and type(L.T) == "function" then return L.T(text) end
    return text
end

local DIALOG_BREITE = 2 * RAND + SPALTEN * SPALTE     -- so breit wie das Feld
-- EIN HUNDERTSTEL wie auf Sanas eigener Seite (Sk.SCHRITT). Bis
-- 0.168.15 waren es 5 % -- gemeldet: "der Regler und die Animation
-- sind ziemlich ruckelig". Das Unitframe sprang in dreißig Stufen.
local SKALA_STUFE = 0.01
-- Und so lange nach der letzten Bewegung des Reglers werden die Teile
-- der Knöpfe nachgezogen (siehe TeileBald).
local TEILE_NACH = 0.25
local dialog = nil
local dialogKaputt = false
local dialogFuer = nil      -- der Eintrag, den der Dialog zeigt
B.SKALA_STUFE = SKALA_STUFE
function B.Dialog() return dialog end
function B.DialogFuer() return dialogFuer end

-- DIE TEILE ERST, WENN DER REGLER STEHT (0.168.16). Der zweite Grund
-- für das Ruckeln: jeder Schritt frischte jeden Knopf jedes Unitframes
-- auf (Kern/Skala, TeileStellen). Beim Ziehen wird jetzt nur die Skala
-- des einen Rahmens gesetzt; das Auffrischen kommt EINMAL, eine
-- Viertelsekunde nach der letzten Bewegung -- oder sofort, wenn der
-- Dialog wechselt oder schließt.
--
-- DER WECKER IST EIN OnUpdate AM DIALOG, kein C_Timer -- das meidet
-- Sana (Kern/Skala, Module/Reichweite). Der Dialog ist beim Ziehen zu
-- sehen, sein OnUpdate läuft also; schließt er, zieht DialogZeigen
-- sofort nach.
local teileOffen = false
local teileRest = 0

local function TeileJetzt()
    if dialog then dialog:SetScript("OnUpdate", nil) end
    if not teileOffen then return false end
    teileOffen = false
    if type(Sk) == "table" and type(Sk.TeileStellen) == "function" then Sk.TeileStellen() end
    return true
end
B.TeileJetzt = TeileJetzt
function B.TeileOffen() return teileOffen end

local function TeileBald()
    teileOffen = true
    teileRest = TEILE_NACH          -- jede Bewegung stellt die Frist neu
    if not dialog then
        TeileJetzt()
        return
    end
    dialog:SetScript("OnUpdate", function(_, vergangen)
        teileRest = teileRest - (tonumber(vergangen) or 0)
        if teileRest <= 0 then TeileJetzt() end
    end)
end

local function Prozent(wert)
    return string.format("%d%%", math.floor((tonumber(wert) or 1) * 100 + 0.5))
end

local function Knopf(eltern, text, klick)
    local ok, k = pcall(CreateFrame, "Button", nil, eltern, "UIPanelButtonTemplate")
    if not ok or type(k) ~= "table" then return nil end
    k:SetSize(DIALOG_BREITE - 2 * RAND, 24)
    k:SetText(text)
    k:SetScript("OnClick", klick)
    return k
end

local function DialogBauen()
    if dialog or dialogKaputt then return dialog end
    local d = CreateFrame("Frame", nil, UIParent)
    d:SetFrameStrata("DIALOG")
    d:SetFrameLevel(200)
    d:EnableMouse(true)
    d:SetClampedToScreen(true)
    d:Hide()
    if not pcall(CreateFrame, "Frame", nil, d, "DialogBorderTranslucentTemplate") then
        dialogKaputt = true
        return nil
    end

    local titel = d:CreateFontString(nil, "OVERLAY")
    titel:SetFontObject("GameFontHighlightLarge")
    titel:SetPoint("TOP", d, "TOP", 0, -RAND)
    d.sanaTitel = titel

    local zu = select(2, pcall(CreateFrame, "Button", nil, d, "UIPanelCloseButton"))
    if type(zu) == "table" then
        zu:SetPoint("TOPRIGHT", d, "TOPRIGHT", 0, 0)
        zu:SetScript("OnClick", function() V.AuswahlLoesen() end)
    end

    local y = -(RAND + 28)
    -- Die Skalierung: nur, wo es sie gibt und der Regler des Spiels da ist.
    if type(Sk) == "table" and type(Sk.EigenStellen) == "function" then
        local ok, r = pcall(CreateFrame, "Frame", nil, d, "MinimalSliderWithSteppersTemplate")
        if ok and type(r) == "table" and type(r.Init) == "function"
            and type(r.RegisterCallback) == "function" then
            local text = d:CreateFontString(nil, "OVERLAY")
            text:SetFontObject("GameFontHighlightMedium")
            text:SetPoint("TOPLEFT", d, "TOPLEFT", RAND + 4, y - 8)
            text:SetText(T("Skalierung"))
            r:SetSize(200, 32)
            r:SetPoint("TOPLEFT", d, "TOPLEFT", RAND + 130, y)
            r:RegisterCallback("OnValueChanged", function(_, wert)
                if d.sanaStellt or not dialogFuer then return end
                Sk.EigenStellen(dialogFuer.name, wert, true)
                TeileBald()
            end, d)
            d.sanaRegler = r
            y = y - 38
        end
    end

    d.sanaMitte = Knopf(d, T("In die Bildmitte"), function()
        if dialogFuer then V.EinenZuruecksetzen(dialogFuer) end
    end)
    if d.sanaMitte then
        d.sanaMitte:SetPoint("TOP", d, "TOP", 0, y)
        y = y - 28
    end
    d.sanaFenster = Knopf(d, T("Einstellungen"), function()
        local F = S.oberflaeche.fenster
        if type(F) == "table" and type(F.Oeffnen) == "function" then
            F.Oeffnen("anordnen")
        end
    end)
    if d.sanaFenster then
        d.sanaFenster:SetPoint("TOP", d, "TOP", 0, y)
        y = y - 28
    end

    d:SetSize(DIALOG_BREITE, -y + RAND)
    dialog = d
    return d
end

-- Den Dialog für diesen Eintrag zeigen -- oder, mit nil, schließen.
function B.DialogZeigen(eintrag)
    -- Was vom vorigen Unitframe noch offen ist, jetzt.
    TeileJetzt()
    dialogFuer = eintrag
    if not eintrag then
        if dialog then dialog:Hide() end
        return false
    end
    local d = DialogBauen()
    if not d then return false end
    local t = eintrag.griff.sanaText
    d.sanaTitel:SetText((t and t:GetText()) or eintrag.name)
    if d.sanaRegler then
        d.sanaStellt = true
        local formatierer = nil
        local Mx = _G.MinimalSliderWithSteppersMixin
        if type(Mx) == "table" and type(Mx.Label) == "table" and Mx.Label.Right ~= nil then
            formatierer = {[Mx.Label.Right] = Prozent}
        end
        local stufen = math.floor((Sk.MAX - Sk.MIN) / SKALA_STUFE + 0.5)
        pcall(d.sanaRegler.Init, d.sanaRegler, Sk.Eigen(eintrag.name),
            Sk.MIN, Sk.MAX, stufen, formatierer)
        d.sanaStellt = false
    end
    -- Unter dem Feld; ohne Feld in der Bildmitte.
    d:ClearAllPoints()
    if feld and feld:IsShown() then
        d:SetScale(feld:GetScale())
        d:SetPoint("TOP", feld, "BOTTOM", 0, -LUFT)
    else
        d:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    d:Show()
    return true
end

-- Kern/Verschieben meldet jeden Wechsel der Auswahl, auch auf "nichts".
V.beiAuswahl = function(eintrag) B.DialogZeigen(eintrag) end
