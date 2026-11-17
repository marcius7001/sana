--[[
Das Begrüßungsfenster und das Fenster "Was ist neu" (0.138.0).

Verlangt: "ein Begrüßungsfenster für den Start und bei Updates ein
Hinweisfenster das kurz beschreibt was geändert wurde."

EIN FENSTER, ZWEI INHALTE. Welcher fällig ist, entscheidet
Kern/Neuigkeiten.lua (N.Faellig); hier wird nur gebaut und gezeigt.

  * Gezeigt beim ersten Betreten der Welt nach dem Anmelden, EINMAL je
    Version und Konto -- gemerkt wird beim Zeigen, nicht beim
    Schließen: wer das Fenster mit /reload loswird, soll es nicht
    wiedersehen.
  * NIE IM KAMPF: dann nach dem Kampf (PLAYER_REGEN_ENABLED).
  * Schließt mit Escape (UISpecialFrames) und mit beiden Knöpfen.
  * Das Fenster nach einem Update ist abschaltbar (Seite
    "Einstellungen"); die Begrüßung kommt genau einmal.

SYMMETRISCH: Logo und Titel mittig, der Text in einem Block mit
gleichem Rand links und rechts, zwei gleich breite Knöpfe um die
Mitte.

Die Texte sind deutsch und werden beim Zeigen übersetzt (F.Text).
/sana neuigkeiten und /sana willkommen zeigen die Fenster jederzeit.
]]
local _, S = ...

local Wk = {}
S.oberflaeche.willkommen = Wk

local F = S.oberflaeche.fenster
local P = S.kern.pixel
local W = S.kern.werte
local N = S.kern.neuigkeiten

Wk.BREITE = 440
Wk.RAND = 22
Wk.LOGO = 44
Wk.KNOPF_BREITE = 150
Wk.KNOPF_HOEHE = 24
Wk.LUECKE = 12          -- zwischen den beiden Knöpfen
Wk.ABSATZ = 8           -- zwischen zwei Textzeilen
Wk.EINZUG = 12          -- der Text einer Zeile hinter ihrem Punkt

-- Die Begrüßung: ein Satz, dann die ersten Handgriffe.
Wk.WILLKOMMEN = {
    einleitung = "Schön, dass du da bist. Deine Unitframes stehen schon; das Wichtigste für den Anfang:",
    zeilen = {
        "Einstellungen öffnen: /sana oder ein Linksklick auf den Knopf an der Minimap.",
        "Unitframes verschieben: ein Rechtsklick auf den Knopf an der Minimap schaltet das Verschieben ein und aus.",
        "Aussehen und Indikatoren: im Designer, je Unitframe ein Template.",
        "Die Seite „Erste Schritte“ führt durch die häufigsten Handgriffe.",
    },
}

local fenster = nil
Wk.zeilen = {}          -- die gebauten Textzeilen, zum Wiederverwenden

local function Fenster()
    if fenster then return fenster end
    local f = CreateFrame("Frame", S.PRAEFIX .. "Willkommen", UIParent)
    fenster = f
    Wk.rahmen = f
    P.Groesse(f, Wk.BREITE, 200)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    f:SetFrameStrata(F.STRATA or "DIALOG")
    W.Gelingt(f.SetToplevel, f, true)
    W.Gelingt(f.SetClampedToScreen, f, true)
    f:EnableMouse(true)
    f:Hide()

    -- Derselbe Grund wie der Rückfall des Einstellungsfensters.
    local A = S.kern.aussehen
    if not (A and type(A.Rundrahmen) == "function"
        and A.Rundrahmen(f, {radius = 6, hintergrund = {0.05, 0.05, 0.06, 0.96}})) then
        local flaeche = f:CreateTexture(nil, "BACKGROUND")
        flaeche:SetAllPoints(f)
        flaeche:SetColorTexture(0.05, 0.05, 0.06, 0.96)
    end

    local logo = f:CreateTexture(nil, "ARTWORK")
    if W.Gelingt(logo.SetTexture, logo, F.LOGO) then
        P.Groesse(logo, Wk.LOGO, Wk.LOGO)
        logo:SetPoint("TOP", f, "TOP", 0, -Wk.RAND)
    end
    f.sanaLogo = logo

    local titel = F.Text(f, "GameFontNormalLarge")
    titel:SetPoint("TOP", f, "TOP", 0, -(Wk.RAND + Wk.LOGO + 8))
    titel:SetWidth(Wk.BREITE - 2 * Wk.RAND)
    titel:SetJustifyH("CENTER")
    f.sanaTitel = titel

    -- Die Version unter dem Titel: eine Zahl, keine Beschriftung.
    local unter = f:CreateFontString(nil, "OVERLAY")
    W.Gelingt(unter.SetFontObject, unter, "GameFontDisableSmall")
    unter:SetPoint("TOP", titel, "BOTTOM", 0, -4)
    unter:SetJustifyH("CENTER")
    f.sanaUnter = unter

    local einleitung = F.Text(f, "GameFontHighlight")
    einleitung:SetWidth(Wk.BREITE - 2 * Wk.RAND)
    einleitung:SetJustifyH("LEFT")
    f.sanaEinleitung = einleitung

    local halb = (Wk.LUECKE / 2)
    local links = F.KnopfRoh(f, "Erste Schritte", function()
        f:Hide()
        if type(F.Oeffnen) == "function" then W.Gelingt(F.Oeffnen, "start") end
    end, Wk.KNOPF_BREITE, Wk.KNOPF_HOEHE)
    links:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -halb, Wk.RAND)
    local rechts = F.KnopfRoh(f, "Schließen", function() f:Hide() end,
        Wk.KNOPF_BREITE, Wk.KNOPF_HOEHE, "akzent")
    rechts:SetPoint("BOTTOMLEFT", f, "BOTTOM", halb, Wk.RAND)
    f.sanaLinks, f.sanaRechts = links, rechts

    -- Escape schließt.
    local name = f:GetName()
    if type(UISpecialFrames) == "table" and type(name) == "string" then
        local drin = false
        for _, n in ipairs(UISpecialFrames) do
            if n == name then drin = true end
        end
        if not drin then UISpecialFrames[#UISpecialFrames + 1] = name end
    end
    return f
end

-- Eine Zeile holen oder bauen. art: "kopf" (eine Versionsnummer, über
-- die ganze Breite) oder "punkt" (ein Punkt, dahinter der Text).
local function Zeile(f, i)
    local z = Wk.zeilen[i]
    if z then return z end
    z = {}
    z.punkt = f:CreateFontString(nil, "OVERLAY")
    W.Gelingt(z.punkt.SetFontObject, z.punkt, "GameFontHighlight")
    z.punkt:SetText("-")
    z.text = F.Text(f, "GameFontHighlight")
    z.text:SetJustifyH("LEFT")
    -- Eine Versionsnummer ist keine Beschriftung: ohne Übersetzung.
    z.kopf = f:CreateFontString(nil, "OVERLAY")
    W.Gelingt(z.kopf.SetFontObject, z.kopf, "GameFontNormal")
    z.kopf:SetJustifyH("LEFT")
    Wk.zeilen[i] = z
    return z
end

local function Hoehe(schrift, sonst)
    local h = W.Zahl(W.Ruf(schrift.GetStringHeight, schrift))
    if not h or h < 8 then h = sonst end
    return math.ceil(h)
end

-- Legt den Inhalt aus und bemisst das Fenster danach.
-- inhalt = {titel, unter, einleitung, zeilen = {{kopf=} | {text=}}, schluss}
local function Fuellen(inhalt)
    local f = Fenster()
    f.sanaTitel:SetText(inhalt.titel or "")
    f.sanaUnter:SetText(inhalt.unter or "")
    local breit = Wk.BREITE - 2 * Wk.RAND
    local y = Wk.RAND + Wk.LOGO + 8 + Hoehe(f.sanaTitel, 16) + 4
        + Hoehe(f.sanaUnter, 10) + 14

    f.sanaEinleitung:ClearAllPoints()
    if type(inhalt.einleitung) == "string" then
        f.sanaEinleitung:SetText(inhalt.einleitung)
        f.sanaEinleitung:SetPoint("TOPLEFT", f, "TOPLEFT", Wk.RAND, -y)
        f.sanaEinleitung:Show()
        y = y + Hoehe(f.sanaEinleitung, 28) + Wk.ABSATZ + 2
    else
        f.sanaEinleitung:Hide()
    end

    local n = 0
    for _, eintrag in ipairs(inhalt.zeilen or {}) do
        n = n + 1
        local z = Zeile(f, n)
        z.punkt:ClearAllPoints(); z.text:ClearAllPoints(); z.kopf:ClearAllPoints()
        if eintrag.kopf then
            z.punkt:Hide(); z.text:Hide()
            z.kopf:SetText(eintrag.kopf)
            z.kopf:SetWidth(breit)
            z.kopf:SetPoint("TOPLEFT", f, "TOPLEFT", Wk.RAND, -(y + 4))
            z.kopf:Show()
            y = y + 4 + Hoehe(z.kopf, 12) + 4
        else
            z.kopf:Hide()
            z.punkt:SetPoint("TOPLEFT", f, "TOPLEFT", Wk.RAND, -y)
            z.punkt:Show()
            z.text:SetWidth(breit - Wk.EINZUG)
            z.text:SetText(eintrag.text or "")
            z.text:SetPoint("TOPLEFT", f, "TOPLEFT", Wk.RAND + Wk.EINZUG, -y)
            z.text:Show()
            y = y + Hoehe(z.text, 14) + Wk.ABSATZ
        end
        z.art = eintrag.kopf and "kopf" or "punkt"
    end
    for i = n + 1, #Wk.zeilen do
        local z = Wk.zeilen[i]
        z.punkt:Hide(); z.text:Hide(); z.kopf:Hide()
        z.art = nil
    end
    Wk.gezeigt = n

    y = y + 10 + Wk.KNOPF_HOEHE + Wk.RAND
    P.Groesse(f, Wk.BREITE, y)
    return f
end

function Wk.WillkommenZeigen()
    local zeilen = {}
    for _, t in ipairs(Wk.WILLKOMMEN.zeilen) do zeilen[#zeilen + 1] = {text = t} end
    local f = Fuellen({
        titel = "Willkommen",
        unter = tostring(S.NAME) .. " " .. tostring(S.VERSION),
        einleitung = Wk.WILLKOMMEN.einleitung,
        zeilen = zeilen,
    })
    Wk.art = "willkommen"
    f:Show()
    return f
end

-- liste: Einträge aus N.Seit; nil: die neuesten, gleich was schon
-- gesehen wurde (für den Befehl und den Knopf auf der Seite).
function Wk.NeuZeigen(liste, mehr)
    if type(liste) ~= "table" then
        liste, mehr = N.Seit(nil, S.VERSION)
    end
    local zeilen = {}
    for _, e in ipairs(liste) do
        zeilen[#zeilen + 1] = {kopf = "Version " .. tostring(e.version)}
        for _, t in ipairs(e.zeilen or {}) do zeilen[#zeilen + 1] = {text = t} end
    end
    if (mehr or 0) > 0 or #liste == 0 then
        zeilen[#zeilen + 1] = {text = (#liste == 0)
            and "Zu dieser Version gibt es nichts zu berichten."
            or "Ältere Änderungen stehen im Changelog."}
    end
    local f = Fuellen({
        titel = "Was ist neu",
        unter = tostring(S.NAME) .. " " .. tostring(S.VERSION),
        zeilen = zeilen,
    })
    Wk.art = "neu"
    f:Show()
    return f
end

function Wk.Schliessen()
    if fenster then fenster:Hide() end
end

-- Beim Start: zeigen, was fällig ist, und es merken. Liefert die Art
-- oder nil. Im Kampf: nichts, und "wartet".
function Wk.Start()
    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        return nil, "wartet"
    end
    local art, liste, mehr = N.Faellig()
    -- Gemerkt wird IMMER -- auch wenn nichts zu zeigen war oder das
    -- Fenster abgeschaltet ist: sonst zeigte das spätere Einschalten
    -- alles seit damals auf einmal.
    N.Merken()
    N.frisch = false
    if art == "willkommen" then
        Wk.WillkommenZeigen()
    elseif art == "neu" then
        Wk.NeuZeigen(liste, mehr)
    end
    return art
end

local lauscher = CreateFrame("Frame")
Wk.lauscher = lauscher
local erledigt = false
lauscher:RegisterEvent("PLAYER_ENTERING_WORLD")
lauscher:SetScript("OnEvent", function(selbst, ereignis)
    if erledigt then return end
    local _, grund = Wk.Start()
    if grund == "wartet" then
        selbst:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    erledigt = true
    selbst:UnregisterEvent("PLAYER_ENTERING_WORLD")
    selbst:UnregisterEvent("PLAYER_REGEN_ENABLED")
end)
