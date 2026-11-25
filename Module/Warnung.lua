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

-- hoch: was die Kurve unter der Schwelle liefert -- das Alpha der
-- eingestellten Farbe (0.123.5), sonst 1.
local function Punkte(schwelle, hoch)
    local s = schwelle / 100
    local h = W.Zahl(hoch) or 1
    return {{0, h}, {s * 0.999, h}, {s, 0}, {1, 0},
            {1.001, h}, {100 * s * 0.999, h}, {100 * s, 0}, {100, 0}}
end
M.Punkte = Punkte

local function Kurve(schwelle, hoch)
    local h = W.Zahl(hoch) or 1
    local schluessel = schwelle * 1000 + math.floor(h * 100 + 0.5)
    local kurve = kurven[schluessel]
    if kurve == false then return nil end
    if kurve ~= nil then return kurve end
    kurven[schluessel] = false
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
    local PUNKTE = Punkte(schwelle, h)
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
    kurven[schluessel] = kurve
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

-- DIE STUFE GEHT IN DAS ALPHA DER FARBE (0.123.5).
--
-- Gemessen mit der Sichtprobe (Video vom 15.11., sechs Schritte):
--     Hide auf dem Indikator                 -> weg
--     SetAlpha(0) auf den Linien             -> PULSIERT WEITER
--     SetColorTexture(r, g, b, 0)            -> weg
--     SetVertexColor(1, 1, 1, 0)             -> PULSIERT WEITER
--     Animation angehalten                   -> steht, voll sichtbar
-- Solange die Alpha-Animation auf dem Rahmen spielt, gilt auf Forever
-- also weder die Deckkraft noch die Scheitelfarbe einer Linie darunter
-- -- nur das Alpha der FARBE selbst. Das war der Fehler von 0.123.0 bis
-- 0.123.2, nicht die Kurve und nicht der Wertebereich.
--
-- SetColorTexture nimmt Geheimwerte an (SecretArguments =
-- "AllowedWhenTainted", SimpleTextureBaseAPIDocumentation.lua:403).
-- Multiplizieren lässt sich ein Geheimwert nicht; die Deckkraft der
-- eingestellten Farbe steckt darum schon in der KURVE (sie liefert
-- unter der Schwelle das Alpha der Farbe statt 1).
local function Farbwerte(teil)
    local f = teil.sanaWarnFarbe
    if type(f) ~= "table" then f = FARBE_VORGABE end
    return f[1], f[2], f[3], f[4] or 1
end

local function Deckkraft(teil, wert)
    local r, g, b = Farbwerte(teil)
    local gut, eine = true, false
    local function Zaehlen(ok, err)
        eine = true
        if ok then
            M.setzerGut = M.setzerGut + 1
        else
            gut = false
            M.setzerSchlecht = M.setzerSchlecht + 1
            M.letzterFehler = tostring(err)
        end
    end
    if teil.art == "rahmen" and type(teil.kanten) == "table" then
        for i = 1, 4 do
            local k = teil.kanten[i]
            if k then Zaehlen(pcall(k.SetColorTexture, k, r, g, b, wert)) end
        end
    else
        -- Kasten: die Fläche oder ihre Form, wie Rahmen/Indikator sie färbt.
        local I = S.rahmen.indikator
        if type(I) == "table" and type(I.Faerben) == "function" then
            Zaehlen(pcall(I.Faerben, teil, r, g, b, wert))
        end
    end
    return gut and eine
end
M.Deckkraft = Deckkraft

-- Die Farbe wird nur GEMERKT; gesetzt wird sie mit der Stufe zusammen.
-- Ein Setzen mit vollem Alpha davor ließe den Rand stehen, wenn danach
-- nichts mehr kommt.
local function Faerben(teil, eintrag)
    local f = type(eintrag) == "table" and eintrag.farbe or nil
    if type(f) ~= "table" then f = FARBE_VORGABE end
    local r, g, b, a = W.Zahl(f[1]), W.Zahl(f[2]), W.Zahl(f[3]), W.Zahl(f[4])
    if not r or not g or not b then
        r, g, b, a = FARBE_VORGABE[1], FARBE_VORGABE[2], FARBE_VORGABE[3], 1
    end
    a = a or 1
    if a < 0 then a = 0 elseif a > 1 then a = 1 end
    local alt = teil.sanaWarnFarbe
    if type(alt) ~= "table" then alt = {} teil.sanaWarnFarbe = alt end
    alt[1], alt[2], alt[3], alt[4] = r, g, b, a
    return a
end

-- DIE ANIMATION. Ein Lauflicht hat eigene Flächen mit Verlauf, die sich
-- so nicht ausblenden lassen -- an der Warnung pulsiert es stattdessen.
local function Animieren(teil, eintrag)
    local Ag = S.module.aggro
    if type(Ag) ~= "table" or type(Ag.AnimationStellen) ~= "function" then return end
    local e = eintrag
    local name = type(eintrag) == "table" and eintrag.aggroEffekt or nil
    if name == "lauflicht" or name == "lauflichtSenkrecht" then
        e = teil.sanaWarnErsatz
        if type(e) ~= "table" then e = {} teil.sanaWarnErsatz = e end
        e.aggroEffekt = "pulsieren"
        e.aggroTempo = eintrag.aggroTempo
        e.aggroGleichtakt = eintrag.aggroGleichtakt
    end
    Ag.AnimationStellen(teil, e)
end

-- Zurück in den Vorrat: Animation aus, Deckkraft voll.
local function Loesen(teil)
    if type(teil) ~= "table" then return end
    local Ag = S.module.aggro
    if type(Ag) == "table" and type(Ag.AnimationLoesen) == "function" then
        Ag.AnimationLoesen(teil)
    end
    -- Die Farbe setzt der nächste Benutzer des Teils neu (I.Stellen).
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
    Animieren(teil, eintrag)
    local voll = Faerben(teil, eintrag)

    if charakter == nil then
        -- Designer-Vorschau: zeigen, wie es aussehen wird.
        Deckkraft(teil, voll)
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
    local kurve = Kurve(schwelle, voll)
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
    Deckkraft(teil, Warnt(p, schwelle) and voll or 0)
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
local function Sagen(text)
    print("|cff66ccff" .. tostring(S.NAME) .. "|r " .. text)
end

-- ZWEITE FASSUNG (0.123.4). Die erste ergab: "bei allen 6 Schritten hat
-- der Rahmen pulsiert" -- auch bei Schritt 1, einem FESTEN Alpha 0 in
-- der Scheitelfarbe. Damit ist die Kurve entlastet, und es bleiben zwei
-- Fragen: blendet die Scheitelfarbe eine Farbfläche auf diesem Client
-- überhaupt aus -- und ist der Rand, den man sieht, überhaupt dieser
-- Indikator? Schritt 1 versteckt darum den ganzen Rahmen des
-- Indikators; pulsiert danach noch etwas, ist es ein anderes Ding.
local function Kanten(teil, fn)
    local Ag = S.module.aggro
    if type(Ag) ~= "table" or type(Ag.Region) ~= "function" then return end
    for i = 1, 6 do
        local region = Ag.Region(teil, i)
        if region then
            local ok, err = pcall(fn, region)
            if not ok then M.letzterFehler = tostring(err) end
        end
    end
end

-- Alles zurück auf den Grundzustand: sichtbar, gefärbt, animiert.
local function Zurueck(teil, satz)
    local region = teil.region
    if region then
        W.Gelingt(region.Show, region)
        W.Gelingt(region.SetAlpha, region, 1)
    end
    Kanten(teil, function(k) k:SetAlpha(1) k:SetVertexColor(1, 1, 1, 1) end)
    Deckkraft(teil, Faerben(teil, satz[1]))
    teil.sanaAggroStand = nil
    Animieren(teil, satz[1])
end
M.Zurueck = Zurueck

local SCHRITTE = {
    {"1/6  der ganze Indikator versteckt (Hide) -- der Rand muss WEG sein."
        .. " Pulsiert trotzdem etwas, ist es NICHT dieser Indikator.",
        function(teil) W.Gelingt(teil.region.Hide, teil.region) end},
    {"2/6  SetAlpha(0) auf den vier Linien -- WEG",
        function(teil) Kanten(teil, function(k) k:SetAlpha(0) end) end},
    {"3/6  Farbe mit Alpha 0 (SetColorTexture) -- WEG",
        function(teil) Kanten(teil, function(k) k:SetColorTexture(1, 0, 0, 0) end) end},
    {"4/6  Scheitelfarbe mit Alpha 0 (SetVertexColor) -- WEG",
        function(teil) Kanten(teil, function(k) k:SetVertexColor(1, 1, 1, 0) end) end},
    {"5/6  Animation angehalten, Rand voll sichtbar -- DA, ohne zu pulsieren",
        function(teil)
            local Ag = S.module.aggro
            if type(Ag) == "table" and type(Ag.AnimationLoesen) == "function" then
                Ag.AnimationLoesen(teil)
            end
        end},
    {"6/6  Kurve, die immer 0 liefert, in das Alpha der Farbe -- WEG",
        function(teil, satz)
            local kurve, warum = Bauen({{0, 0}, {1, 0}, {100, 0}})
            if not kurve then Sagen("   Kurve nicht zu bauen: " .. tostring(warum)) return end
            local gut, wert = pcall(UnitHealthPercent, satz[2], false, kurve)
            if not gut then Sagen("   die Abfrage warf: " .. tostring(wert)) return end
            if not Deckkraft(teil, wert) then
                Sagen("   der Setter lehnte ab: " .. tostring(M.letzterFehler))
            end
        end},
}
M.SCHRITTE = SCHRITTE

function M.Schritt(i)
    local s = SCHRITTE[i]
    if not s then return false end
    Sagen(s[1])
    M.letzterFehler = nil
    for teil, satz in pairs(M.teile) do
        Zurueck(teil, satz)
        local ok, err = pcall(s[2], teil, satz)
        if not ok then M.letzterFehler = tostring(err) end
    end
    if M.letzterFehler then Sagen("   Fehler: " .. M.letzterFehler) end
    return true
end

function M.ProbeEnde()
    M.probeLaeuft = false
    for teil, satz in pairs(M.teile) do
        Zurueck(teil, satz)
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
    -- Je Indikator, was am Rahmen wirklich steht (0.123.4): ist er zu
    -- sehen, wie groß ist er, an welchem Knopf hängt er.
    for teil, satz in pairs(M.teile) do
        local r = teil.region
        local knopf = teil.knopf
        local name = (type(knopf) == "table" and type(knopf.GetName) == "function")
            and W.Ruf(knopf.GetName, knopf) or nil
        local k1 = type(teil.kanten) == "table" and teil.kanten[1] or nil
        z[#z + 1] = "  " .. tostring(satz[2]) .. " an " .. tostring(name or "?")
            .. ": sichtbar " .. tostring(r and W.Ruf(r.IsVisible, r))
            .. ", " .. tostring(r and math.floor((W.Zahl(W.Ruf(r.GetWidth, r)) or 0) + 0.5))
            .. " x " .. tostring(r and math.floor((W.Zahl(W.Ruf(r.GetHeight, r)) or 0) + 0.5))
            .. ", Linie " .. tostring(k1 and W.Zahl(W.Ruf(k1.GetHeight, k1)))
            .. ", Animation " .. tostring(teil.sanaAggroAnim
                and W.Ruf(teil.sanaAggroAnim.IsPlaying, teil.sanaAggroAnim) or false)
    end
    -- KEIN "and ... or nil" (0.168.22): das ist ein Wahrheitstest auf
    -- dem Prozentwert, und der ist im Kampf geheim. Gefunden vom
    -- ersten Lauf mit einer geheimen ZAHL (Pruefung/geheimtyp_dry.lua).
    local p = nil
    if type(UnitHealthPercent) == "function" then
        p = W.Ruf(UnitHealthPercent, "player", false)
    end
    z[#z + 1] = "eigene Gesundheit (UnitHealthPercent): "
        .. (W.Lesbar(p) and tostring(p) or "GEHEIM")
    return z
end

return M
