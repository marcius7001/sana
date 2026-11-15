--[[
Warnung: die Quelle "warnung" für Indikatoren -- ein Rand oder eine
Fläche, die erscheint, solange die Gesundheit unter einer Schwelle
liegt (0.123.0).

Verlangt: "Warnung bei niedriger Gesundheit bitte prüfen" -- und nach
der Prüfung: "Bauen kann man ihn ja erstmal, mal schauen ob es
funktioniert".

DIE GESUNDHEIT IST IM KAMPF GEHEIM. "Unter 35 %?" darf ein Addon dann
nicht fragen. Der Client fragt es für uns:

    UnitHealthPercent(einheit, usePredicted, kurve)
        (UnitDocumentation.lua:1506, forever; SecretWhenCurveSecret,
        SecretReturns) wertet eine vorher gebaute Kurve mit dem
        Gesundheitswert aus und gibt das Ergebnis zurück -- eine
        geheime ZAHL.
    Region:SetAlpha(alpha)
        (SimpleRegionAPIDocumentation.lua:123; SecretArguments =
        "AllowedWhenTainted", Aspekt Alpha) nimmt sie an.

Die Kurve ist eine Stufe: unter der Schwelle 1, darüber 0. Ihr Ergebnis
geht UNGELESEN in die Deckkraft -- kein Vergleich, kein Auspacken.
Module/Lebensbalken geht für den Farbverlauf denselben Weg mit drei
Kurven, und von dort stammt die Bauweise (Linear, AddPoint, W.Gelingt
statt W.Ruf, weil die Setter nichts zurückgeben).

LINEAR MIT STEILER KANTE, NICHT Enum.LuaCurveType.Step. Step gibt es
(LuaCurveObjectConstantsDocumentation.lua:14), aber ob er auf den
Punkt DAVOR oder DANACH rastet, sagt die Doku nicht. Vier Punkte einer
linearen Kurve lassen keine Frage offen:
    0 -> 1,  Schwelle - ein Tausendstel -> 1,  Schwelle -> 0,  voll -> 0

DIE DECKKRAFT LIEGT AUF DEN TEXTUREN, DIE ANIMATION AUF DEM RAHMEN.
Blinken und Pulsieren (Module/Aggro, dieselben Felder aggroEffekt,
aggroTempo, aggroGleichtakt -- sie bedeuten dasselbe) spielen die
Deckkraft von teil.region; die Stufe steht auf den Kanten bzw. der
Fläche darunter. Beides multipliziert sich: über der Schwelle ist
nichts zu sehen, gleich wo die Animation gerade steht.

TOTE UND ABWESENDE WARNEN NICHT. Ein Toter hat 0 % und warnte sonst
dauernd. UnitIsDeadOrGhost und UnitIsConnected werden gefragt und nur
benutzt, wenn sie lesbar sind.

DIE SKALA (liefert UnitHealthPercent 0 bis 1 oder 0 bis 100?) ist nicht
belegt. Sie steht am Lebensbalken desselben Rahmens (prozentSkala) und
wird von dort genommen: wer den Farbverlauf richtig gestellt hat, hat
sie auch hier richtig.

WAS NICHT GEHT: ein Ton, eine Meldung, Zählen. Dafür müsste das Addon
das Ergebnis lesen.

IM SPIEL ZU MESSEN: ob es im Kampf trägt. /sana warnung sagt, welcher
Weg gilt.
]]
local _, S = ...
local M = {}
S.module.warnung = M

local W = S.kern.werte

local NAME = "warnung"
local SCHWELLE_VORGABE = 35
local FARBE_VORGABE = {1, 0.1, 0.1, 1}
local EREIGNISSE = {"UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_CONNECTION", "UNIT_FLAGS"}

M.gefuellt, M.perKurve, M.perVergleich = 0, 0, 0
local grund = "noch nicht versucht"

local function Schwelle(eintrag)
    local n = W.Zahl(type(eintrag) == "table" and eintrag.warnSchwelle or nil)
    if not n then return SCHWELLE_VORGABE end
    if n < 5 then return 5 end
    if n > 95 then return 95 end
    return n
end
M.Schwelle = Schwelle

-- Die Skala steht am Lebensbalken desselben Rahmens.
local function Skala(rahmen)
    local V, L = S.kern.vorlage, S.module.leben
    if type(V) ~= "table" or type(V.Indikatoren) ~= "function"
        or type(L) ~= "table" or type(L.Skala) ~= "function" then
        return 1
    end
    local liste = W.Ruf(V.Indikatoren, rahmen)
    if type(liste) ~= "table" then return 1 end
    for i = 1, #liste do
        local e = liste[i]
        if type(e) == "table" and e.art == "lebensbalken" then
            return L.Skala(e)
        end
    end
    return 1
end
M.Skala = Skala

-- Eine Kurve je (Skala, Schwelle). false: schon gescheitert.
local kurven = {}
local function Kurve(skala, schwelle)
    local k = skala * 1000 + schwelle
    local kurve = kurven[k]
    if kurve == false then return nil end
    if kurve ~= nil then return kurve end
    kurven[k] = false
    local erzeuger = C_CurveUtil and C_CurveUtil.CreateCurve
    if type(erzeuger) ~= "function" then
        grund = "C_CurveUtil.CreateCurve fehlt"
        return nil
    end
    if not (Enum and Enum.LuaCurveType and Enum.LuaCurveType.Linear) then
        grund = "Enum.LuaCurveType fehlt"
        return nil
    end
    if type(UnitHealthPercent) ~= "function" then
        grund = "UnitHealthPercent fehlt"
        return nil
    end
    kurve = W.Ruf(erzeuger)
    if not kurve then grund = "CreateCurve liefert nichts" return nil end
    if not W.Gelingt(kurve.SetType, kurve, Enum.LuaCurveType.Linear) then
        grund = "SetType wirft"
        return nil
    end
    local x = schwelle / 100 * skala
    local PUNKTE = {{0, 1}, {x * 0.999, 1}, {x, 0}, {skala, 0}}
    for i = 1, #PUNKTE do
        if not W.Gelingt(kurve.AddPoint, kurve, PUNKTE[i][1], PUNKTE[i][2]) then
            grund = "AddPoint wirft"
            return nil
        end
    end
    if not W.Gelingt(UnitHealthPercent, "player", false, kurve) then
        grund = "UnitHealthPercent wirft mit Kurve"
        return nil
    end
    grund = "traegt"
    kurven[k] = kurve
    return kurve
end
M.Kurve = Kurve

-- Die Deckkraft auf alles, was Farbe trägt: Kanten, Fläche, die zwei
-- Hälften eines Lauflichts (Module/Aggro kennt sie) und ein
-- Zierrahmen. wert darf geheim sein und wird nur durchgereicht.
local function Deckkraft(teil, wert)
    local Ag = S.module.aggro
    if type(Ag) == "table" and type(Ag.JedeRegion) == "function" then
        Ag.JedeRegion(teil, "SetAlpha", wert)
    end
    local z = teil.zier
    if z then W.Gelingt(z.SetAlpha, z, wert) end
end
M.Deckkraft = Deckkraft

local function Faerben(teil, eintrag)
    local f = type(eintrag) == "table" and eintrag.farbe or nil
    if type(f) ~= "table" then f = FARBE_VORGABE end
    local r, g, b, a = W.Zahl(f[1]), W.Zahl(f[2]), W.Zahl(f[3]), W.Zahl(f[4])
    if not r or not g or not b then
        r, g, b, a = FARBE_VORGABE[1], FARBE_VORGABE[2], FARBE_VORGABE[3], 1
    end
    local Ag = S.module.aggro
    if type(Ag) == "table" and type(Ag.Faerben) == "function" then
        Ag.Faerben(teil, r, g, b, a or 1)
        return
    end
    local I = S.rahmen.indikator
    if type(I) == "table" and type(I.Faerben) == "function" then
        W.Gelingt(I.Faerben, teil, r, g, b, a or 1)
    end
end

-- Zurück in den Vorrat: Animation aus, Deckkraft voll.
local function Loesen(teil)
    if type(teil) ~= "table" then return end
    local Ag = S.module.aggro
    if type(Ag) == "table" and type(Ag.AnimationLoesen) == "function" then
        Ag.AnimationLoesen(teil)
    end
    Deckkraft(teil, 1)
end
M.Loesen = Loesen

local function Fuellen(teil, eintrag, charakter, rahmen)
    if type(teil) ~= "table" then return end
    local Ag = S.module.aggro
    if type(Ag) == "table" and type(Ag.AnimationStellen) == "function" then
        Ag.AnimationStellen(teil, eintrag)
    end
    Faerben(teil, eintrag)

    if charakter == nil then
        -- Designer-Vorschau: zeigen, wie es aussehen wird.
        Deckkraft(teil, 1)
        return
    end
    M.gefuellt = M.gefuellt + 1

    -- Tote und Abwesende warnen nicht -- wenn es lesbar ist.
    local tot = W.Ruf(UnitIsDeadOrGhost, charakter)
    if W.Lesbar(tot) and tot then Deckkraft(teil, 0) return end
    local da = W.Ruf(UnitIsConnected, charakter)
    if W.Lesbar(da) and da == false then Deckkraft(teil, 0) return end

    local schwelle = Schwelle(eintrag)
    local skala = Skala(rahmen)
    local kurve = Kurve(skala, schwelle)
    if kurve then
        -- Eine geheime Zahl, direkt in den Setter. Kein Lesen.
        local gut, wert = pcall(UnitHealthPercent, charakter, false, kurve)
        if gut then
            Deckkraft(teil, wert)
            M.perKurve = M.perKurve + 1
            return
        end
    end

    -- OHNE KURVE: nur, solange der Wert lesbar ist (außerhalb des
    -- Kampfes). Sonst bleibt stehen, was zuletzt galt -- die Hausregel
    -- aus Kern/Werte.
    if type(UnitHealthPercent) ~= "function" then return end
    local p = W.Ruf(UnitHealthPercent, charakter, false)
    if not W.Lesbar(p) then return end
    p = W.Zahl(p)
    if not p then return end
    Deckkraft(teil, (p < schwelle / 100 * skala) and 1 or 0)
    M.perVergleich = M.perVergleich + 1
end
M.Fuellen = Fuellen

local function GueltigeEreignisse()
    local liste = {}
    local kann = S.kern.kann
    for i = 1, #EREIGNISSE do
        local gilt = true
        if type(kann) == "table" and type(kann.EreignisGilt) == "function" then
            gilt = W.Bool(W.Ruf(kann.EreignisGilt, EREIGNISSE[i]), false)
        end
        if gilt then liste[#liste + 1] = EREIGNISSE[i] end
    end
    return liste
end

local angemeldet = false
local function Anmelden()
    if angemeldet then return true end
    local I = S.rahmen.indikator
    if type(I) ~= "table" or type(I.QuelleAnmelden) ~= "function" then
        return false
    end
    angemeldet = W.Gelingt(I.QuelleAnmelden, NAME, {
        beispiel = "",
        fuellen = Fuellen,
        loesen = Loesen,
        ereignisse = GueltigeEreignisse(),
        arten = {rahmen = true, kasten = true},
    })
    return angemeldet
end
M.Anmelden = Anmelden
M.NAME = NAME
Anmelden()

-- Was dieses Modul weiß -- für /sana warnung.
function M.Bericht()
    local z = {}
    z[#z + 1] = "Quelle \"" .. NAME .. "\": "
        .. (angemeldet and "angemeldet" or "NICHT angemeldet")
    z[#z + 1] = "Kurvenweg: " .. grund
    z[#z + 1] = "gefüllt: " .. M.gefuellt .. "   über die Kurve: " .. M.perKurve
        .. "   über den Vergleich: " .. M.perVergleich
    local p = (type(UnitHealthPercent) == "function")
        and W.Ruf(UnitHealthPercent, "player", false) or nil
    z[#z + 1] = "eigene Gesundheit (UnitHealthPercent): "
        .. (W.Lesbar(p) and tostring(p) or "GEHEIM")
    return z
end

return M
