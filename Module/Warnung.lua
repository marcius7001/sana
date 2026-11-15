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

DIE SKALA IST NICHT LESBAR, ALSO TRAEGT DIE KURVE BEIDE (0.123.2).
Gemeldet: "die Gesundheitswarnung blinkt dauerhaft, unabhängig vom
eingestellten Wert" -- und /sana warnung zeigte: der Kurvenweg trägt,
aber UnitHealthPercent ist auch außerhalb des Kampfes GEHEIM. Ob der
Client 0 bis 1 oder 0 bis 100 liefert, lässt sich hier also gar nicht
messen, und die Einstellung am Lebensbalken war eine, die niemand
prüfen kann. Die Kurve deckt darum beide Bereiche in einem:

    0 .. s        -> 1      (Bereich 0..1, unter der Schwelle)
    s .. 1        -> 0      (Bereich 0..1, darüber)
    1 .. 100 s    -> 1      (Bereich 0..100, unter der Schwelle)
    100 s .. 100  -> 0      (Bereich 0..100, darüber)

Der einzige Preis: liefert der Client 0 bis 100, warnt sie zwischen s
und 1 PROZENT Gesundheit nicht (das läse sich wie "s bis 100 %" im
anderen Bereich). Bei einem Prozent ist die Warnung nicht mehr die
Frage.

DIE STUFE GEHT IN DIE SCHEITELFARBE, NICHT IN SetAlpha (0.123.2).
SetVertexColor(1, 1, 1, wert) multipliziert die Farbe der Linie -- das
ist der Kanal, über den Module/Aggro im Kampf ein- und ausblendet
(SetVertexColorFromBoolean) und Module/Lebensbalken den Verlauf färbt.
Ob SetAlpha mit einem Geheimwert auf diesem Client wirkt, ist nicht
belegt; /sana warnung zählt jetzt, ob der Setter annimmt.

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
M.tot, M.abwesend, M.geworfen, M.unlesbar = 0, 0, 0, 0
M.setzerGut, M.setzerSchlecht = 0, 0
M.letzterFehler = nil
local grund = "noch nicht versucht"

local function Schwelle(eintrag)
    local n = W.Zahl(type(eintrag) == "table" and eintrag.warnSchwelle or nil)
    if not n then return SCHWELLE_VORGABE end
    if n < 5 then return 5 end
    if n > 95 then return 95 end
    return n
end
M.Schwelle = Schwelle

-- Eine Kurve je Schwelle, für BEIDE Bereiche (siehe oben). false:
-- schon gescheitert.
local kurven = {}

-- Eine lineare Zahlkurve aus Punkten, oder nil und der Grund.
local function Bauen(punkte)
    local erzeuger = C_CurveUtil and C_CurveUtil.CreateCurve
    if type(erzeuger) ~= "function" then return nil, "C_CurveUtil.CreateCurve fehlt" end
    if not (Enum and Enum.LuaCurveType and Enum.LuaCurveType.Linear) then
        return nil, "Enum.LuaCurveType fehlt"
    end
    local kurve = W.Ruf(erzeuger)
    if not kurve then return nil, "CreateCurve liefert nichts" end
    if not W.Gelingt(kurve.SetType, kurve, Enum.LuaCurveType.Linear) then
        return nil, "SetType wirft"
    end
    for i = 1, #punkte do
        if not W.Gelingt(kurve.AddPoint, kurve, punkte[i][1], punkte[i][2]) then
            return nil, "AddPoint wirft"
        end
    end
    return kurve
end
M.Bauen = Bauen

local function Punkte(schwelle)
    local s = schwelle / 100
    return {{0, 1}, {s * 0.999, 1}, {s, 0}, {1, 0},
            {1.001, 1}, {100 * s * 0.999, 1}, {100 * s, 0}, {100, 0}}
end
M.Punkte = Punkte

local function Kurve(schwelle)
    local kurve = kurven[schwelle]
    if kurve == false then return nil end
    if kurve ~= nil then return kurve end
    kurven[schwelle] = false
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
    local PUNKTE = Punkte(schwelle)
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
    kurven[schwelle] = kurve
    return kurve
end
M.Kurve = Kurve

-- Warnt dieser LESBARE Wert? Dieselbe Regel wie die Kurve.
local function Warnt(p, schwelle)
    local s = schwelle / 100
    if p <= 1 then return p < s end
    return p < 100 * s
end
M.Warnt = Warnt

-- Die Stufe auf alles, was Farbe trägt: Kanten, Fläche und die zwei
-- Hälften eines Lauflichts (Module/Aggro kennt sie). wert darf geheim
-- sein und wird nur durchgereicht -- als Alpha der Scheitelfarbe.
local function Deckkraft(teil, wert)
    local Ag = S.module.aggro
    if type(Ag) ~= "table" or type(Ag.Region) ~= "function" then return false end
    local gut = true
    for i = 1, 6 do
        local region = Ag.Region(teil, i)
        if region then
            local ok, err = pcall(region.SetVertexColor, region, 1, 1, 1, wert)
            if ok then
                M.setzerGut = M.setzerGut + 1
            else
                gut = false
                M.setzerSchlecht = M.setzerSchlecht + 1
                M.letzterFehler = tostring(err)
            end
        end
    end
    return gut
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

-- Welche Teile gerade an einem Charakter hängen, und welchen Weg das
-- letzte Füllen je Charakter nahm -- für /sana warnung und die Probe.
M.teile = setmetatable({}, {__mode = "k"})
M.letzter = {}
M.probeLaeuft = false

local function Fuellen(teil, eintrag, charakter, rahmen)
    if type(teil) ~= "table" then return end
    if charakter ~= nil then
        M.teile[teil] = {eintrag, charakter, rahmen}
        -- Während der Probe gehört die Anzeige der Probe.
        if M.probeLaeuft then return end
    end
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
    if W.Lesbar(tot) and tot then
        M.tot = M.tot + 1
        M.letzter[charakter] = "tot"
        Deckkraft(teil, 0)
        return
    end
    local da = W.Ruf(UnitIsConnected, charakter)
    if W.Lesbar(da) and da == false then
        M.abwesend = M.abwesend + 1
        M.letzter[charakter] = "abwesend"
        Deckkraft(teil, 0)
        return
    end

    local schwelle = Schwelle(eintrag)
    local kurve = Kurve(schwelle)
    if kurve then
        -- Eine geheime Zahl, direkt in den Setter. Kein Lesen.
        local gut, wert = pcall(UnitHealthPercent, charakter, false, kurve)
        if gut then
            local nahm = Deckkraft(teil, wert)
            M.perKurve = M.perKurve + 1
            M.letzter[charakter] = nahm and "Kurve" or "Kurve, Setter lehnte ab"
            return
        end
        M.geworfen = M.geworfen + 1
        M.letzter[charakter] = "Abfrage warf"
        M.letzterFehler = tostring(wert)
    end

    -- OHNE KURVE: nur, solange der Wert lesbar ist (außerhalb des
    -- Kampfes). Sonst bleibt stehen, was zuletzt galt -- die Hausregel
    -- aus Kern/Werte.
    if type(UnitHealthPercent) ~= "function" then return end
    local p = W.Ruf(UnitHealthPercent, charakter, false)
    if not W.Lesbar(p) then
        M.unlesbar = M.unlesbar + 1
        M.letzter[charakter] = "unlesbar, nichts gesetzt"
        return
    end
    p = W.Zahl(p)
    if not p then
        M.unlesbar = M.unlesbar + 1
        M.letzter[charakter] = "unlesbar, nichts gesetzt"
        return
    end
    Deckkraft(teil, Warnt(p, schwelle) and 1 or 0)
    M.perVergleich = M.perVergleich + 1
    M.letzter[charakter] = "Vergleich"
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

-------------------------------------------------
-- DIE PROBE (0.123.3): /sana warnung probe
--
-- Gemeldet, mit Video: bei voller Gesundheit pulsiert die Warnung
-- weiter, auch nach 0.123.2. Der Wert ist geheim, das Addon kann also
-- nicht nachsehen, was die Kurve liefert -- aber der SPIELER kann es
-- sehen. Die Probe stellt nacheinander sechs Lagen her, je drei
-- Sekunden, und sagt im Chat, was zu sehen sein müsste. Was davon
-- abweicht, ist die Antwort.
-------------------------------------------------
local SCHRITTE = {
    {"1/6  fester Wert 0 -- der Rand muss WEG sein", function(teil) Deckkraft(teil, 0) end},
    {"2/6  fester Wert 1 -- der Rand muss DA sein", function(teil) Deckkraft(teil, 1) end},
    {"3/6  Kurve, die immer 0 liefert -- WEG", {{0, 0}, {1, 0}, {100, 0}}},
    {"4/6  Kurve, die immer 1 liefert -- DA", {{0, 1}, {1, 1}, {100, 1}}},
    {"5/6  Kurve \"unter 50 %\" im Bereich 0 bis 1 -- bei voller Gesundheit WEG",
        {{0, 1}, {0.499, 1}, {0.5, 0}, {1, 0}}},
    {"6/6  Kurve \"unter 50\" im Bereich 0 bis 100 -- bei voller Gesundheit WEG,"
        .. " wenn der Client 0 bis 100 liefert; DA, wenn 0 bis 1",
        {{0, 1}, {49.9, 1}, {50, 0}, {100, 0}}},
}
M.SCHRITTE = SCHRITTE

local function Sagen(text)
    print("|cff66ccff" .. tostring(S.NAME) .. "|r " .. text)
end

function M.Schritt(i)
    local s = SCHRITTE[i]
    if not s then return false end
    Sagen(s[1])
    local kurve, warum
    if type(s[2]) == "table" then
        kurve, warum = Bauen(s[2])
        if not kurve then Sagen("   Kurve nicht zu bauen: " .. tostring(warum)) return false end
    end
    for teil, satz in pairs(M.teile) do
        if type(s[2]) == "function" then
            s[2](teil)
        else
            local gut, wert = pcall(UnitHealthPercent, satz[2], false, kurve)
            if gut then
                if not Deckkraft(teil, wert) then
                    Sagen("   der Setter lehnte ab: " .. tostring(M.letzterFehler))
                end
            else
                Sagen("   die Abfrage warf: " .. tostring(wert))
            end
        end
    end
    return true
end

function M.ProbeEnde()
    M.probeLaeuft = false
    for teil, satz in pairs(M.teile) do
        Fuellen(teil, satz[1], satz[2], satz[3])
    end
    Sagen("Probe zu Ende. Welche Schritte sahen anders aus als angesagt?")
end

function M.Probe()
    local n = 0
    for _ in pairs(M.teile) do n = n + 1 end
    if n == 0 then
        Sagen("Kein Warnindikator an einem Unitframe -- erst einen hinzufügen.")
        return false
    end
    if M.probeLaeuft then return false end
    if not (C_Timer and type(C_Timer.After) == "function") then
        Sagen("C_Timer.After fehlt -- keine Probe.")
        return false
    end
    M.probeLaeuft = true
    Sagen("Probe an " .. n .. " Indikator(en), sechs Schritte zu je drei Sekunden."
        .. " Bitte bei voller Gesundheit zusehen.")
    for i = 1, #SCHRITTE do
        C_Timer.After((i - 1) * 3 + 1, function() M.Schritt(i) end)
    end
    C_Timer.After(#SCHRITTE * 3 + 1, M.ProbeEnde)
    return true
end

-- Was dieses Modul weiß -- für /sana warnung.
function M.Bericht()
    local z = {}
    z[#z + 1] = "Quelle \"" .. NAME .. "\": "
        .. (angemeldet and "angemeldet" or "NICHT angemeldet")
    z[#z + 1] = "Kurvenweg: " .. grund
    z[#z + 1] = "gefüllt: " .. M.gefuellt .. "   über die Kurve: " .. M.perKurve
        .. "   über den Vergleich: " .. M.perVergleich
    z[#z + 1] = "tot: " .. M.tot .. "   abwesend: " .. M.abwesend
        .. "   Abfrage warf: " .. M.geworfen .. "   unlesbar: " .. M.unlesbar
    z[#z + 1] = "Setter nahm an: " .. M.setzerGut .. "   lehnte ab: " .. M.setzerSchlecht
    z[#z + 1] = "letzter Fehler: " .. tostring(M.letzterFehler or "keiner")
    local namen = {}
    for c in pairs(M.letzter) do namen[#namen + 1] = c end
    table.sort(namen)
    for i = 1, #namen do
        z[#z + 1] = "  " .. namen[i] .. ": " .. M.letzter[namen[i]]
    end
    local n = 0
    for _ in pairs(M.teile) do n = n + 1 end
    z[#z + 1] = "Indikatoren an Charakteren: " .. n
    local p = (type(UnitHealthPercent) == "function")
        and W.Ruf(UnitHealthPercent, "player", false) or nil
    z[#z + 1] = "eigene Gesundheit (UnitHealthPercent): "
        .. (W.Lesbar(p) and tostring(p) or "GEHEIM")
    return z
end

return M
