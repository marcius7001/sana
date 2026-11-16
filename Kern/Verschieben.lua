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
local anmeldungen = {}
V.anmeldungen = anmeldungen

function V.BeiAnmeldung(fn)
    if type(fn) ~= "function" then return false end
    anmeldungen[#anmeldungen + 1] = fn
    -- Wer sich spät anmeldet, bekommt die schon angemeldeten Griffe
    -- nachgereicht. Ohne das hinge es an der Ladereihenfolge, ob ein
    -- Halter die Skala bekommt -- und genau das soll es nicht.
    for _, eintrag in ipairs(griffe) do fn(eintrag) end
    return true
end

function V.Griff(ziel, beschriftung, gespeichert)
    local griff = CreateFrame("Frame", nil, ziel)
    griff:SetAllPoints(ziel)
    griff:SetFrameStrata("HIGH")
    griff:SetFrameLevel(ziel:GetFrameLevel() + 20)
    griff:EnableMouse(false)
    griff:Hide()

    local flaeche = griff:CreateTexture(nil, "BACKGROUND")
    flaeche:SetAllPoints(griff)
    flaeche:SetColorTexture(0.1, 0.5, 0.9, 0.35)

    local text = griff:CreateFontString(nil, "OVERLAY")
    text:SetFontObject("GameFontHighlight")
    text:SetPoint("CENTER", griff, "CENTER", 0, 0)
    text:SetText(beschriftung or "")
    -- Rueckverweis (0.130.0): ein eigenes Fenster laesst sich
    -- umbenennen, und dann muss sein Griff den neuen Namen zeigen.
    griff.sanaText = text

    ziel:SetMovable(true)
    ziel:SetClampedToScreen(true)

    griff:RegisterForDrag("LeftButton")
    griff:SetScript("OnDragStart", function()
        ziel:StartMoving()
    end)
    griff:SetScript("OnDragStop", function()
        ziel:StopMovingOrSizing()
        if type(gespeichert) == "table" then
            -- Den ganzen Anker merken, nicht nur den eigenen Punkt: bei
            -- einem Rahmen, der nicht CENTER an CENTER hängt, wäre
            -- die Position sonst beim nächsten Laden verschoben.
            local punkt, _, bezugPunkt, x, y = ziel:GetPoint(1)
            gespeichert["position"] = {punkt, bezugPunkt or punkt, x, y}
        end
    end)

    -- name (0.125.0): unter diesem Namen merkt Kern/Skala die EIGENE
    -- Skala des Rahmens. Es ist die Beschriftung des Griffs -- ein
    -- fester Name aus dem Code, kein übersetzter Text.
    local eintrag = {griff = griff, ziel = ziel, speicher = gespeichert,
        name = beschriftung}
    griffe[#griffe + 1] = eintrag
    for _, fn in ipairs(anmeldungen) do fn(eintrag) end
    return griff
end

-- Stellt eine gespeicherte Position wieder her. Ohne gespeicherte
-- Position bleibt der Rahmen, wo er ist.
function V.Stellen(ziel, gespeichert)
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

function V.Umschalten(an)
    if an == nil then an = not V.offen end
    V.offen = an and true or false

    for _, eintrag in ipairs(griffe) do
        if V.offen then
            eintrag.griff:EnableMouse(true)
            eintrag.griff:Show()
        else
            eintrag.griff:EnableMouse(false)
            eintrag.griff:Hide()
        end
    end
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

function V.Zuruecksetzen()
    for _, eintrag in ipairs(griffe) do
        if type(eintrag.speicher) == "table" then
            eintrag.speicher["position"] = nil
        end
        eintrag.ziel:ClearAllPoints()
        P.Punkt(eintrag.ziel, "CENTER", UIParent, "CENTER", 0, 0)
    end
    for _, fn in ipairs(nachher) do fn() end
end
