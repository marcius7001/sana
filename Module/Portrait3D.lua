--[[
Portrait3D: der Kopf des Charakters als bewegtes 3D-Modell.

Verlangt (0.87.0): "einen Portraitindikator bitte noch mit dem 3D
animierten Bild des Charakters (Kopf)".

Eine DRITTE Quelle neben den zwei aus Module/Portrait.lua, wieder für
die Art "symbol" und frei legbar wie jeder Indikator:

  portrait3d   ein PlayerModel über der Fläche des Symbols, die Kamera
               auf dem Kopf


WARUM EINE EIGENE DATEI
-----------------------
Module/Portrait.lua begründet in seinem Kopf, warum es eine TEXTUR
nimmt und kein Modell ("ein eigener Rahmentyp mit eigenem Takt"). Das
Urteil galt den zwei flachen Bildern und bleibt für sie richtig. Das
Modell ist jetzt ausdrücklich verlangt -- und weil es genau das ist,
was jene Datei ausschliesst, steht es nicht in ihr. Die flachen
Quellen bleiben unberührt.


DIE BELEGSTELLEN (Blizzard_APIDocumentationGenerated, Forever-Baum)
-------------------------------------------------------------------
FrameAPICharacterModelBaseDocumentation.lua -- der Rahmentyp
"PlayerModel":
  SetUnit(unit, blend, useNativeForm)   :240   AllowedWhenUntainted
  SetPortraitZoom(zoom)                 :219   AllowedWhenUntainted
  SetCamDistanceScale(scale)            :143
  SetKeepModelOnHide(keep)              :209
SimpleModelAPIDocumentation.lua:
  ClearModel()                          :26
  GetModelFileID()                      :220
  SetPosition(x, y, z)                  :645
UnitDocumentation.lua:
  UnitIsVisible(unit)                   :2428  Rückgabe NICHT geheim
  UNIT_MODEL_CHANGED                    :4404
  UNIT_PORTRAIT_UPDATE, PORTRAITS_UPDATED (wie Module/Portrait)

"AllowedWhenUntainted" heißt: ein Addon darf keinen GEHEIMWERT
hineingeben. Der Charaktertoken ist eine gewöhnliche Zeichenkette aus
Rahmen/Knopf.lua, und die Kamerazahlen sind Literale -- der Weg trägt,
auch im Kampf. In keiner dieser Zeilen steht IsProtectedFunction.

Blizzards eigene Unitframes haben in diesem Client KEIN 3D-Portrait
(SetPortraitZoom kommt im ganzen Interface-Baum nicht vor). Die Folge
der Aufrufe -- ClearModel, SetUnit, dann Kamera -- ist die, die
nachweislich laufende Unitframe-Addons (oUF und was darauf baut) seit
Jahren fahren; übernommen ist der Gedanke, kein Code.


DAS FLACHE BILD BLEIBT DARUNTER, UND DAS IST DER RÜCKFALL
---------------------------------------------------------
Ein Modell gibt es nur für eine Einheit, die der Client gerade
DARSTELLT. Ein Gruppenmitglied am anderen Ende der Zone hat keines --
SetUnit gelingt, und der Rahmen bleibt leer. Darum wird ZUERST das
flache Portrait gefüllt (Module/Portrait, dieselbe Funktion wie für
die Quelle "portrait") und das Modell nur darübergelegt, wenn

  * es einen Charakter gibt (die Vorschau des Designers hat keinen),
  * UnitIsVisible nicht ausdrücklich "nein" sagt, und
  * nach SetUnit wirklich eine Modelldatei geladen ist
    (GetModelFileID) -- "kein Fehler" ist nicht "gewirkt".

Sonst steht das flache Bild da. Niemand sieht ein Loch.


WAS DAS MODELL NICHT KANN
-------------------------
  * KEINE FORM. Rund und abgerundet gehen über eine Maske, und eine
    Maske schneidet Texturen, kein Modell. Das 3D-Portrait ist eckig.
  * KEIN GRAU bei tot oder offline, kein Zoomregler: die Kamera sitzt
    fest auf dem Kopf.
  Der Designer zeigt die Portraitreihen darum für diese Quelle nicht
  -- sie hängen an Module/Portrait.ORDNUNG, und dort steht sie nicht.
  * ES LIEGT ÜBER DEN FLACHEN INDIKATOREN. Ein Modell ist ein eigener
    Rahmen, Texturen und Texte des Knopfes liegen darunter. Ein Text
    AUF dem 3D-Portrait wird verdeckt.
  * ES KOSTET. Ein bewegtes Modell je Knopf ist für Spieler, Ziel und
    Fokus nichts; in einem Schlachtzug mit vierzig Knöpfen ist es
    spürbar.
]]
local _, S = ...
local M = {}
S.module.portrait3d = M

local W = S.kern.werte

local QUELLE = "portrait3d"
M.QUELLE = QUELLE

local EREIGNISSE = {"UNIT_MODEL_CHANGED", "UNIT_PORTRAIT_UPDATE",
                    "PORTRAITS_UPDATED"}
M.EREIGNISSE = EREIGNISSE

local ARTEN = {["symbol"] = true}

-- Was die Designer-Liste als Beispiel zeigt.
M.BEISPIEL = "Portrait 3D"

-- Die Kamera: ganz auf dem Kopf. Literale, keine Spielwerte.
local function Kamera(modell)
    W.Gelingt(modell.SetPortraitZoom, modell, 1)
    W.Gelingt(modell.SetCamDistanceScale, modell, 1)
    W.Gelingt(modell.SetPosition, modell, 0, 0, 0)
end

-------------------------------------------------
-- Die Deckkraft des Modells folgt dem Knopf (0.159.1)
--
-- Gemeldet: "wenn ein Ziel außerhalb meiner Reichweite ist, greift der
-- Reichweitencheck; das 3D-Portrait verliert nicht an Deckkraft, das
-- wirkt dann etwas unstimmig."
--
-- Ein Modell erbt die Deckkraft seines Elternrahmens NICHT -- es hat
-- eine eigene: SetModelAlpha(alpha) / GetModelAlpha()
-- (SimpleModelAPIDocumentation.lua:585 und :193). SetModelAlpha trägt
-- SecretArguments = "AllowedWhenUntainted": hinein geht nur die
-- gewöhnliche Zahl, die Kern/Deckkraft selbst gerechnet hat (Wunsch
-- mal Grunddeckkraft), nie ein gelesener Wert des Clients.
--
-- Kern/Deckkraft blendet den Knopf über eine Dauer; das Modell geht im
-- selben Takt mit, über einen OnUpdate, der sich am Ende selbst
-- wieder abmeldet.
-------------------------------------------------
local modelle = setmetatable({}, {__mode = "k"})
M.modelle = modelle

-- Der Knopf, an dem dieses Modell hängt. Nicht gemerkt: ein Teil
-- kommt aus einem Vorrat und kann den Knopf wechseln.
local function KnopfVon(m)
    local f = m
    for _ = 1, 6 do
        f = W.Ruf(f.GetParent, f)
        if type(f) ~= "table" then return nil end
        if type(f.zustand) == "table" and type(f.teile) == "table" then return f end
    end
    return nil
end
M.KnopfVon = KnopfVon

local function AlphaSchritt(m, vergangen)
    local dauer = m._sanaAlphaDauer or 0
    m._sanaAlphaZeit = (m._sanaAlphaZeit or 0) + (W.Zahl(vergangen) or 0)
    local t = (dauer > 0) and (m._sanaAlphaZeit / dauer) or 1
    if t >= 1 then
        W.Gelingt(m.SetModelAlpha, m, m._sanaAlphaZu)
        W.Gelingt(m.SetScript, m, "OnUpdate", nil)
        m._sanaAlphaLaeuft = false
        return
    end
    W.Gelingt(m.SetModelAlpha, m,
        m._sanaAlphaVon + (m._sanaAlphaZu - m._sanaAlphaVon) * t)
end

local function AlphaFahren(m, wert, dauer)
    if type(m.SetModelAlpha) ~= "function" or type(wert) ~= "number" then return false end
    local jetzt = W.Ruf(m.GetModelAlpha, m)
    if type(dauer) ~= "number" or dauer <= 0
        or not W.Lesbar(jetzt) or type(jetzt) ~= "number" or jetzt == wert then
        if m._sanaAlphaLaeuft then
            W.Gelingt(m.SetScript, m, "OnUpdate", nil)
            m._sanaAlphaLaeuft = false
        end
        W.Gelingt(m.SetModelAlpha, m, wert)
        return true
    end
    m._sanaAlphaVon, m._sanaAlphaZu = jetzt, wert
    m._sanaAlphaZeit, m._sanaAlphaDauer = 0, dauer
    if not m._sanaAlphaLaeuft then
        m._sanaAlphaLaeuft = true
        if not W.Gelingt(m.SetScript, m, "OnUpdate", AlphaSchritt) then
            m._sanaAlphaLaeuft = false
            W.Gelingt(m.SetModelAlpha, m, wert)
        end
    end
    return true
end
M.AlphaFahren = AlphaFahren

-- Auf das stellen, was am Knopf gerade gilt -- hart. Nach dem Füllen:
-- ein frisch gezeigtes Modell an einem Knopf außer Reichweite.
local function AlphaVomKnopf(m)
    local knopf = KnopfVon(m)
    local wert = knopf and W.Zahl(knopf._deckkraftGesetzt) or 1
    return AlphaFahren(m, wert, 0)
end

do
    local Dk = S.kern.deckkraft
    if type(Dk) == "table" and type(Dk.BeiFahren) == "function" then
        Dk.BeiFahren(function(knopf, wert, dauer)
            for m in pairs(modelle) do
                if KnopfVon(m) == knopf then AlphaFahren(m, wert, dauer) end
            end
        end)
    end
end

-- Das Modell eines Teils: einmal anlegen, danach wiederverwenden.
-- Gibt nil, wenn dieser Client den Rahmentyp nicht (ganz) hat -- dann
-- bleibt das flache Bild.
local function Modell(teil)
    if teil._sanaModell ~= nil then return teil._sanaModell or nil end
    teil._sanaModell = false       -- einmal versucht, nicht wieder

    local eltern = teil.eltern
    if type(eltern) ~= "table" or type(CreateFrame) ~= "function" then return nil end
    local m = W.Ruf(CreateFrame, "PlayerModel", nil, eltern)
    if type(m) ~= "table"
        or type(m.SetUnit) ~= "function"
        or type(m.ClearModel) ~= "function"
        or type(m.SetPortraitZoom) ~= "function" then
        if type(m) == "table" then W.Gelingt(m.Hide, m) end
        return nil
    end
    -- AN DER FLÄCHE DES SYMBOLS: Lage und Größe stellt
    -- Rahmen/Indikator an teil.region, das Modell folgt.
    W.Gelingt(m.SetAllPoints, m, teil.region)
    -- Sonst verliert der Rahmen sein Modell, wenn der Knopf einmal
    -- versteckt war.
    if type(m.SetKeepModelOnHide) == "function" then
        W.Gelingt(m.SetKeepModelOnHide, m, true)
    end
    -- DIE KAMERA SPRINGT ZURÜCK, wenn der Rahmen neu erscheint oder
    -- seine Größe wechselt -- dann zeigte er die ganze Figur von
    -- weitem. Also dort noch einmal stellen.
    W.Gelingt(m.SetScript, m, "OnShow", Kamera)
    W.Gelingt(m.SetScript, m, "OnSizeChanged", Kamera)
    W.Gelingt(m.Hide, m)

    teil._sanaModell = m
    modelle[m] = true
    return m
end
M.Modell = Modell

-- Hat der Client für diese Einheit überhaupt ein Modell? Nur ein
-- LESBARES Nein zählt: ist die Antwort nicht zu lesen, wird es
-- versucht, und GetModelFileID entscheidet danach.
local function Darstellbar(charakter)
    local sichtbar = W.Ruf(UnitIsVisible, charakter)
    if W.Lesbar(sichtbar) and sichtbar == false then return false end
    return true
end

local function Geladen(modell)
    if type(modell.GetModelFileID) ~= "function" then return true end
    local datei = W.Ruf(modell.GetModelFileID, modell)
    if not W.Lesbar(datei) then return true end
    return datei ~= nil and datei ~= 0
end

-------------------------------------------------
-- Schwarzweiß bei tot oder offline (0.156.0)
--
-- Verlangt: "kann man den Indikator Portrait 3D auch auf schwarz weiss
-- umfärben wenn der Charakter tot ist, deaktivierbar in den
-- Indikatoreinstellungen".
--
-- WOMIT: Model:SetDesaturation(strength)
-- (SimpleModelAPIDocumentation.lua:487-495). Sie trägt
-- SecretArguments = "AllowedWhenUntainted" -- ein Addon darf ihr also
-- KEINEN Geheimwert reichen. Hinein geht darum nur das Literal 0
-- oder 1; die Frage tot/offline beantwortet Module/Portrait.Grau, und
-- die liest mit Vorgabe "nein".
--
-- WANN: Füllen kommt nur mit den Portraitereignissen, und die feuern
-- beim Sterben nicht verlässlich. Darum ein eigener, leichter Weg:
-- Modelle mit gesetztem Haken stehen in "wach", und UNIT_HEALTH,
-- UNIT_FLAGS und UNIT_CONNECTION stellen NUR die Farbe -- das Modell
-- wird dafür nicht neu geladen. Angemeldet werden die drei erst, wenn
-- das erste Modell wach ist: wer den Haken nicht setzt, zahlt nichts.
--
-- UNGEMESSEN: ob der Client die Entsättigung beim Neuladen des Modells
-- (ClearModel/SetUnit) behält. Darum setzt jedes Füllen sie hart.
-------------------------------------------------
local wach = setmetatable({}, {__mode = "k"})
M.wach = wach
local GRAU_EREIGNISSE = {"UNIT_HEALTH", "UNIT_FLAGS", "UNIT_CONNECTION"}
M.GRAU_EREIGNISSE = GRAU_EREIGNISSE
local grauLauscher = CreateFrame("Frame")
local grauAngemeldet = false

local function GrauStellen(m, eintrag, charakter, hart)
    if type(m.SetDesaturation) ~= "function" then return false end
    local P = S.module.portrait
    local grau = type(P) == "table" and type(P.Grau) == "function"
        and P.Grau(eintrag, charakter) or false
    if hart or m._sanaGrau ~= grau then
        W.Gelingt(m.SetDesaturation, m, grau and 1 or 0)
        m._sanaGrau = grau
    end
    return grau
end
M.GrauStellen = GrauStellen

local function Wecken(m, eintrag, charakter)
    local will = type(eintrag) == "table" and charakter ~= nil
        and (eintrag.portraitGrauTot == true or eintrag.portraitGrauOffline == true)
    if not will then
        wach[m] = nil
        return
    end
    wach[m] = {eintrag = eintrag, charakter = charakter}
    if grauAngemeldet then return end
    grauAngemeldet = true
    local kann = S.kern.kann
    for _, ereignis in ipairs(GRAU_EREIGNISSE) do
        local gilt = true
        if type(kann) == "table" and type(kann.EreignisGilt) == "function" then
            gilt = W.Bool(W.Ruf(kann.EreignisGilt, ereignis), false)
        end
        if gilt then W.Gelingt(grauLauscher.RegisterEvent, grauLauscher, ereignis) end
    end
end

grauLauscher:SetScript("OnEvent", function(_, _, einheit)
    local klar = W.Lesbar(einheit) and type(einheit) == "string"
    for m, w in pairs(wach) do
        -- Eine unlesbare Einheit wird nicht verglichen: dann alle.
        if not klar or w.charakter == einheit then
            GrauStellen(m, w.eintrag, w.charakter)
        end
    end
end)

local function Schlafen(m)
    wach[m] = nil
    if type(m.SetDesaturation) == "function" then
        W.Gelingt(m.SetDesaturation, m, 0)
    end
    m._sanaGrau = false
end

local function Flach(teil, eintrag, charakter)
    local P = S.module.portrait
    local fuellen = type(P) == "table" and type(P.FUELLEN) == "table"
        and P.FUELLEN[P.EINHEIT] or nil
    if type(fuellen) == "function" then fuellen(teil, eintrag, charakter) end
end

local function Fuellen(teil, eintrag, charakter)
    if teil.art ~= "symbol" then return end
    -- ZUERST DAS FLACHE BILD: es ist der Rückfall und stellt das
    -- Alpha der Fläche zurück auf 1.
    Flach(teil, eintrag, charakter)

    local m = Modell(teil)
    if not m then return end
    if charakter == nil or not Darstellbar(charakter) then
        Schlafen(m)
        W.Gelingt(m.Hide, m)
        return
    end

    W.Gelingt(m.ClearModel, m)
    if not W.Gelingt(m.SetUnit, m, charakter) or not Geladen(m) then
        Schlafen(m)
        W.Gelingt(m.Hide, m)
        return
    end
    Kamera(m)
    GrauStellen(m, eintrag, charakter, true)
    Wecken(m, eintrag, charakter)
    AlphaVomKnopf(m)
    W.Gelingt(m.Show, m)
    -- Das flache Bild darunter weg: an den Rändern des Modells
    -- schiene es sonst durch. Rahmen/Indikator setzt beim Lösen und
    -- Module/Portrait bei jedem Füllen wieder 1.
    W.Gelingt(teil.region.SetAlpha, teil.region, 0)
end
M.Fuellen = Fuellen

-- Lösen: das Teil geht in den Vorrat und wird vielleicht ein
-- Rollensymbol. Das Modell verschwindet, die Fläche ist wieder da.
local function Loesen(teil)
    if type(teil) ~= "table" then return end
    local m = teil._sanaModell
    if m then
        Schlafen(m)
        -- Voll deckend zurück in den Vorrat (0.159.1).
        AlphaFahren(m, 1, 0)
        W.Gelingt(m.ClearModel, m)
        W.Gelingt(m.Hide, m)
    end
    if teil.region then W.Gelingt(teil.region.SetAlpha, teil.region, 1) end
    local P = S.module.portrait
    if type(P) == "table" and type(P.Loesen) == "function" then P.Loesen(teil) end
end
M.Loesen = Loesen

-------------------------------------------------
-- Anmelden -- dasselbe Muster wie Module/Portrait.lua.
-------------------------------------------------
local function GueltigeEreignisse()
    local liste = {}
    local kann = S.kern.kann
    for _, ereignis in ipairs(EREIGNISSE) do
        local gilt = true
        if type(kann) == "table" and type(kann.EreignisGilt) == "function" then
            gilt = W.Bool(W.Ruf(kann.EreignisGilt, ereignis), false)
        end
        if gilt then liste[#liste + 1] = ereignis end
    end
    return liste
end

local angemeldet = false
local function Anmelden()
    if angemeldet then return end
    local I = S.rahmen.indikator
    if type(I) ~= "table" or type(I.QuelleAnmelden) ~= "function" then return end
    angemeldet = W.Gelingt(I.QuelleAnmelden, QUELLE, {
        beispiel = M.BEISPIEL,
        fuellen = Fuellen,
        ereignisse = GueltigeEreignisse(),
        arten = ARTEN,
        loesen = Loesen,
    }) and true or false
end
M.Anmelden = Anmelden

Anmelden()
local lauscher = CreateFrame("Frame")
lauscher:RegisterEvent("PLAYER_LOGIN")
lauscher:SetScript("OnEvent", function() Anmelden() end)

-------------------------------------------------
-- Bericht: /sana portrait nennt es mit.
-------------------------------------------------
function M.Bericht()
    local z = {}
    local K = S.rahmen and S.rahmen.knopf
    local modelle, gezeigt = 0, 0
    local wache, graue = 0, 0
    for m in pairs(wach) do
        wache = wache + 1
        if m._sanaGrau then graue = graue + 1 end
    end
    for knopf in pairs((K and K.alle) or {}) do
        local satz = type(knopf.teile) == "table" and knopf.teile.indikatoren or {}
        for _, stueck in ipairs(satz) do
            local teil = type(stueck) == "table" and stueck.teil or nil
            local m = type(teil) == "table" and teil._sanaModell or nil
            if m then
                modelle = modelle + 1
                if W.Bool(W.Ruf(m.IsShown, m), false) then gezeigt = gezeigt + 1 end
            end
        end
    end
    z[#z + 1] = "3D-Portrait: " .. (angemeldet and "angemeldet" or "NICHT angemeldet")
        .. ", Modelle " .. modelle .. ", davon gezeigt " .. gezeigt
    z[#z + 1] = "  schwarzweiss: " .. wache .. " mit Haken, davon grau " .. graue
        .. ", Ereignisse " .. (grauAngemeldet and "angemeldet" or "nicht angemeldet")
    return z
end

return M
