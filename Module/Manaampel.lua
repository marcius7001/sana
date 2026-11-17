--[[
Manaampel: die Quelle "manaampel" für Indikatoren -- eine Fläche oder
ein Rand, grün, gelb oder rot nach dem Mana eines Heilers (0.143.0).

Verlangt: "wir brauchen noch eine Tank-Ampel, mit der das Heilermana
überwacht werden kann: 100-80 % grün, 80-30 % gelb, 30-0 % rot" -- und
auf Nachfrage: "Role Healer, Mana überwachen, als Indikator".

DAS MANA ANDERER IST IM KAMPF GEHEIM. "Unter 30 %?" darf ein Addon
nicht fragen. Der Client fragt es für uns, wie bei der
Gesundheitswarnung (Module/Warnung.lua, dort steht der Weg lang):

    UnitPowerPercent(einheit, typ, unmodified, kurve)
        (UnitDocumentation.lua:2838, forever; SecretWhenCurveSecret)
        wertet eine vorher gebaute Kurve mit dem Manaanteil aus.
    C_CurveUtil.CreateColorCurve()
        eine Kurve, deren Ergebnis eine FARBE ist -- derselbe Baustein,
        mit dem Module/Auren die Restzeit färbt (Zeitkurve, linear).

Das Ergebnis geht UNGELESEN in die Farbe des Indikators
(color:GetRGBA() -> I.Faerben). Kein Vergleich, kein Auspacken.

DREI STUFEN ALS LINEARE KURVE MIT STEILEN KANTEN, nicht
Enum.LuaCurveType.Step: ob Step auf den Punkt davor oder danach
rastet, sagt die Doku nicht (Module/Warnung.lua).

DIE SKALA IST NICHT LESBAR, ALSO TRAEGT DIE KURVE BEIDE. Ob der Client
0 bis 1 oder 0 bis 100 liefert, lässt sich nicht messen (der Wert ist
auch außerhalb des Kampfes geheim, /sana warnung hat es gezeigt).
Blizzards CurveConstants.ScaleTo100 (Blizzard_SharedXMLBase/
CurveConstants.lua:9-12: 0 -> 0, 1.0 -> 100) spricht für 0 bis 1; die
Kurve deckt trotzdem beide Bereiche:

    0 .. 0,30  rot    0,30 .. 0,80  gelb    0,80 .. 1  grün
    1 .. 30    rot    30 .. 80      gelb    80 .. 100  grün

Der Preis, falls der Client doch 0 bis 100 liefert: zwischen 0,3 und
1 PROZENT Mana zeigte die Ampel gelb oder grün statt rot. Genau 0 ist
in beiden Bereichen rot.

NUR HEILER. Gezeigt wird, wessen Rolle HEALER ist
(UnitGroupRolesAssigned). Ist die Rolle NICHT LESBAR, wird gezeigt
statt versteckt -- eine Ampel zu viel ist besser als eine, die im
Kampf verschwindet. Tote und Abwesende zeigen nichts.

DIE GRENZEN STEHEN AM EINTRAG (0.143.1): "wir sollten die Stufen
variabel machen in der Manaampel". ampelGruen und ampelGelb, in
Prozent; ohne Angabe 80 und 30. Gelb liegt immer UNTER grün -- wer
sie verkehrt stellt, bekommt gelb eins unter grün. Je Paar von
Grenzen (und je Palette) wird EINE Kurve gebaut und gemerkt.
Die Farben folgen der Farbenblind-Palette (Module/Dispelbilder), wenn
sie an ist.

WAS NICHT GEHT: ein Ton, eine Meldung, "der Heiler mit dem wenigsten
Mana". Dafür müsste das Addon den Wert lesen.

IM SPIEL ZU MESSEN: ob es im Kampf trägt, und ob Forever Rollen
liefert. /sana mana sagt, welcher Weg gilt.
]]
local _, S = ...
local M = {}
S.module.manaampel = M

local W = S.kern.werte

local NAME = "manaampel"
M.NAME = NAME
-- Die Grenzen in Prozent: ab GRUEN grün, ab GELB gelb, darunter rot.
M.GRUEN, M.GELB = 80, 30
local MANA = 0      -- Enum.PowerType.Mana
local FARBEN = {
    gruen = {0.20, 0.85, 0.25}, gelb = {1.00, 0.82, 0.10},
    rot = {0.95, 0.15, 0.15},
}
-- Okabe-Ito, wie Module/Dispelbilder: blaugrün, gelb, zinnober.
local FARBEN_BLIND = {
    gruen = {0.00, 0.62, 0.45}, gelb = {0.94, 0.89, 0.26},
    rot = {0.84, 0.37, 0.00},
}
M.FARBEN, M.FARBEN_BLIND = FARBEN, FARBEN_BLIND
local EREIGNISSE = {"UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER",
    "UNIT_CONNECTION", "UNIT_FLAGS", "PLAYER_ROLES_ASSIGNED",
    "GROUP_ROSTER_UPDATE"}

M.gefuellt, M.perKurve, M.perVergleich = 0, 0, 0
M.keinHeiler, M.rolleUnlesbar, M.tot, M.abwesend = 0, 0, 0, 0
M.geworfen, M.unlesbar, M.setzerSchlecht = 0, 0, 0
M.letzterFehler = nil
M.letzter = {}
local grund = "noch nicht versucht"

local function Blind()
    local D = S.module.dispelbilder
    return type(D) == "table" and type(D.Farbenblind) == "function"
        and D.Farbenblind() and true or false
end

local function Palette()
    return Blind() and FARBEN_BLIND or FARBEN
end
M.Palette = Palette

-- Die Grenzen eines Eintrags, ganze Prozent: grün 2..99, gelb 1..98
-- und immer unter grün.
local function Grenzen(eintrag)
    local g = W.Zahl(type(eintrag) == "table" and eintrag.ampelGruen or nil)
    local y = W.Zahl(type(eintrag) == "table" and eintrag.ampelGelb or nil)
    g = math.floor((g or M.GRUEN) + 0.5)
    y = math.floor((y or M.GELB) + 0.5)
    if g < 2 then g = 2 elseif g > 99 then g = 99 end
    if y < 1 then y = 1 end
    if y >= g then y = g - 1 end
    return g, y
end
M.Grenzen = Grenzen

-- Welche Stufe ein LESBARER Anteil hat -- derselbe Schnitt wie die
-- Kurve, für beide Bereiche. Für den Vergleichsweg und für die Tests.
local function Stufe(p, gruen, gelb)
    gruen, gelb = gruen or M.GRUEN, gelb or M.GELB
    if p > 1 then p = p / 100 end
    if p >= gruen / 100 then return "gruen" end
    if p >= gelb / 100 then return "gelb" end
    return "rot"
end
M.Stufe = Stufe

-- Die Punkte der Kurve: {x, Stufe}. Offen, damit die Tests sie gegen
-- Stufe() halten können.
local function Punkte(gruen, gelb)
    local g, y = (gruen or M.GRUEN) / 100, (gelb or M.GELB) / 100
    local e = 0.0005
    return {
        {0, "rot"}, {y - e, "rot"}, {y, "gelb"}, {g - e, "gelb"},
        {g, "gruen"}, {1, "gruen"},
        {1.001, "rot"}, {100 * y - 0.05, "rot"}, {100 * y, "gelb"},
        {100 * g - 0.05, "gelb"}, {100 * g, "gruen"}, {100, "gruen"},
    }
end
M.Punkte = Punkte

-- Eine Kurve je Palette und Grenzpaar; false heißt "versucht und
-- gescheitert".
local kurven = {}
M.kurvenGebaut = 0
local function Kurve(gruen, gelb)
    gruen, gelb = gruen or M.GRUEN, gelb or M.GELB
    local blind = Blind()
    local schluessel = (blind and "b" or "n") .. gruen .. ":" .. gelb
    local k = kurven[schluessel]
    if k == false then return nil end
    if k ~= nil then return k end
    kurven[schluessel] = false
    if type(C_CurveUtil) ~= "table"
        or type(C_CurveUtil.CreateColorCurve) ~= "function" then
        grund = "C_CurveUtil.CreateColorCurve fehlt"
        return nil
    end
    if type(CreateColor) ~= "function" then
        grund = "CreateColor fehlt"
        return nil
    end
    if not (Enum and Enum.LuaCurveType and Enum.LuaCurveType.Linear) then
        grund = "Enum.LuaCurveType fehlt"
        return nil
    end
    if type(UnitPowerPercent) ~= "function" then
        grund = "UnitPowerPercent fehlt"
        return nil
    end
    k = W.Ruf(C_CurveUtil.CreateColorCurve)
    if type(k) ~= "table" and type(k) ~= "userdata" then
        grund = "CreateColorCurve liefert nichts"
        return nil
    end
    if not W.Gelingt(k.SetType, k, Enum.LuaCurveType.Linear) then
        grund = "SetType wirft"
        return nil
    end
    local palette = blind and FARBEN_BLIND or FARBEN
    for _, p in ipairs(Punkte(gruen, gelb)) do
        local f = palette[p[2]]
        local c = W.Ruf(CreateColor, f[1], f[2], f[3], 1)
        if not c or not W.Gelingt(k.AddPoint, k, p[1], c) then
            grund = "AddPoint wirft"
            return nil
        end
    end
    -- Trägt der Weg überhaupt? Am eigenen Charakter gefragt.
    if not W.Gelingt(UnitPowerPercent, "player", MANA, false, k) then
        grund = "UnitPowerPercent wirft mit Kurve"
        return nil
    end
    grund = "traegt"
    kurven[schluessel] = k
    M.kurvenGebaut = M.kurvenGebaut + 1
    return k
end
M.Kurve = Kurve

local function Setzen(teil, r, g, b, a)
    local I = S.rahmen.indikator
    if type(I) ~= "table" or type(I.Faerben) ~= "function" then return false end
    local ok, err = pcall(I.Faerben, teil, r, g, b, a)
    if not ok then
        M.setzerSchlecht = M.setzerSchlecht + 1
        M.letzterFehler = tostring(err)
    end
    return ok
end

local function Aus(teil)
    return Setzen(teil, 0, 0, 0, 0)
end

-- Die Deckkraft kommt aus der Farbe des Eintrags: ihre drei
-- Farbanteile gelten hier nicht (die Ampel färbt selbst).
local function Voll(eintrag)
    local f = type(eintrag) == "table" and eintrag.farbe or nil
    local a = type(f) == "table" and W.Zahl(f[4]) or nil
    if not a then return 1 end
    if a < 0 then return 0 elseif a > 1 then return 1 end
    return a
end

M.teile = setmetatable({}, {__mode = "k"})

local function Fuellen(teil, eintrag, charakter)
    if type(teil) ~= "table" then return end
    local voll = Voll(eintrag)

    -- Die Vorschau des Designers: grün, damit man sieht, wo sie sitzt.
    if charakter == nil then
        local f = Palette().gruen
        Setzen(teil, f[1], f[2], f[3], voll)
        return
    end
    M.teile[teil] = true
    M.gefuellt = M.gefuellt + 1

    -- NUR HEILER. Unlesbar heißt: zeigen.
    local rolle = W.Ruf(UnitGroupRolesAssigned, charakter)
    if W.Lesbar(rolle) then
        if rolle ~= "HEALER" then
            M.keinHeiler = M.keinHeiler + 1
            M.letzter[charakter] = "kein Heiler (" .. tostring(rolle) .. ")"
            return Aus(teil)
        end
    else
        M.rolleUnlesbar = M.rolleUnlesbar + 1
    end
    local tot = W.Ruf(UnitIsDeadOrGhost, charakter)
    if W.Lesbar(tot) and tot then
        M.tot = M.tot + 1
        M.letzter[charakter] = "tot"
        return Aus(teil)
    end
    local da = W.Ruf(UnitIsConnected, charakter)
    if W.Lesbar(da) and da == false then
        M.abwesend = M.abwesend + 1
        M.letzter[charakter] = "abwesend"
        return Aus(teil)
    end

    local gruen, gelb = Grenzen(eintrag)
    local kurve = Kurve(gruen, gelb)
    if kurve then
        local gut, farbe = pcall(UnitPowerPercent, charakter, MANA, false, kurve)
        if gut and type(farbe) == "table" and type(farbe.GetRGBA) == "function" then
            local ok, r, g, b = pcall(farbe.GetRGBA, farbe)
            if ok then
                local nahm = Setzen(teil, r, g, b, voll)
                M.perKurve = M.perKurve + 1
                M.letzter[charakter] = nahm and "Kurve" or "Kurve, Setter lehnte ab"
                return
            end
            farbe = r
        end
        M.geworfen = M.geworfen + 1
        M.letzter[charakter] = "Abfrage warf"
        M.letzterFehler = tostring(farbe)
    end

    -- Ohne Kurve: nur wenn der Wert lesbar ist.
    if type(UnitPowerPercent) ~= "function" then return Aus(teil) end
    local p = W.Ruf(UnitPowerPercent, charakter, MANA, false)
    if not W.Lesbar(p) or not W.Zahl(p) then
        M.unlesbar = M.unlesbar + 1
        M.letzter[charakter] = "unlesbar, nichts gezeigt"
        return Aus(teil)
    end
    local f = Palette()[Stufe(W.Zahl(p), gruen, gelb)]
    Setzen(teil, f[1], f[2], f[3], voll)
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
M.GueltigeEreignisse = GueltigeEreignisse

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
        ereignisse = GueltigeEreignisse(),
        arten = {rahmen = true, kasten = true},
    })
    return angemeldet
end
M.Anmelden = Anmelden
Anmelden()

function M.Bericht()
    local z = {}
    z[#z + 1] = "Quelle \"" .. NAME .. "\": "
        .. (angemeldet and "angemeldet" or "NICHT angemeldet")
        .. "   Vorgabe: grün ab " .. M.GRUEN .. " %, gelb ab " .. M.GELB
        .. " %   Kurven gebaut: " .. M.kurvenGebaut
        .. (Blind() and "   Farbenblind-Palette" or "")
    z[#z + 1] = "Kurvenweg: " .. grund
    z[#z + 1] = "gefüllt: " .. M.gefuellt .. "   über die Kurve: " .. M.perKurve
        .. "   über den Vergleich: " .. M.perVergleich
    z[#z + 1] = "kein Heiler: " .. M.keinHeiler .. "   Rolle unlesbar: "
        .. M.rolleUnlesbar .. "   tot: " .. M.tot .. "   abwesend: " .. M.abwesend
    z[#z + 1] = "Abfrage warf: " .. M.geworfen .. "   unlesbar: " .. M.unlesbar
        .. "   Setter lehnte ab: " .. M.setzerSchlecht
    if M.letzterFehler then z[#z + 1] = "letzter Fehler: " .. M.letzterFehler end
    z[#z + 1] = "Ereignisse: " .. table.concat(GueltigeEreignisse(), ", ")
    local eigene = W.Ruf(UnitGroupRolesAssigned, "player")
    z[#z + 1] = "eigene Rolle: " .. (W.Lesbar(eigene) and tostring(eigene) or "GEHEIM")
    local n = 0
    for einheit, wie in pairs(M.letzter) do
        if n < 12 then z[#z + 1] = "  " .. tostring(einheit) .. ": " .. tostring(wie) end
        n = n + 1
    end
    return z
end
