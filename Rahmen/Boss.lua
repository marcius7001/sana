--[[
Die BOSSRAHMEN (0.137.0): der zehnte Rahmen.

Verlangt: "dann jetzt erstmal die BossRahmen".

WAS DER CLIENT GIBT (nachgelesen, nicht gemessen)
=================================================
  * Die Einheiten "boss1" bis "boss5": MAX_BOSS_FRAMES = 5
    (Blizzard_UnitFrame/Mainline/TargetFrame.lua:2), und
    SecureTemplates.lua:282 kennt den Einheitentyp "boss". Die Datei
    Mainline/TargetFrame.xml laedt auch auf Forever
    ("[Family]\TargetFrame.xml" ohne Einschraenkung in der TOC).
  * INSTANCE_ENCOUNTER_ENGAGE_UNIT, ohne Nutzlast: die Besetzung der
    Bossplaetze hat sich geaendert. Blizzard frischt darauf ALLE fuenf
    auf (TargetFrame.lua:188) -- dasselbe hier.
  * UNIT_TARGETABLE_CHANGED mit der Einheit: Blizzard frischt den einen
    auf (TargetFrame.lua:196).
  * Blizzards eigene Rahmen: Boss1TargetFrame .. Boss5TargetFrame in
    BossTargetFrameContainer (TargetFrame.xml:614-655).

FUENF FESTE PLAETZE. Ein Boss erscheint IM KAMPF, und dort darf niemand
einen geschuetzten Knopf anlegen, zuweisen oder verschieben. Darum
entstehen alle fuenf Knoepfe vorher, jeder mit seinem Token und an
seinem Platz; sichtbar macht sie allein RegisterUnitWatch (in
K.Charakter). Fehlt boss2 und boss3 ist da, bleibt der zweite Platz
leer -- umordnen hiesse verschieben.

EIGENES TEMPLATE "boss". Beim ersten Einschalten erbt es Aussehen,
Vorlage und Klickbelegung vom ZIEL (ein Boss ist ein Gegner, kein
Gruppenmitglied) -- einmal, mit Merker, wie das Tankfenster.

DIE VORSCHAU IST EINE EIGENE (0.159.0). Bis dahin hing sie an der der
Gruppe (G.Vorschau). Gemeldet mit Bild: "die Gruppenvorschau zeigt
jetzt auch den Zielframe an als Gruppe, das ist falsch" -- das waren
die fuenf Bossplaetze, die wie das Ziel aussehen (sie erben von ihm)
und als einzige keinen Reiter trugen. Entschieden: "Variante 2 ist mir
lieber, aber wenn der Frame in die Vorschau aktiviert, dann mit
Reiter". Also: ein eigener Schalter auf der Lasche "Bosse"
(B.VorschauStellen), nicht gespeichert wie jede Vorschau, mit dem
Kampf zu Ende -- und solange sie laeuft, traegt der Stapel den Reiter
"Bosse". Dann stehen alle fuenf Plaetze mit "player" da, zum
Einrichten und Verschieben.

IM SPIEL ZU MESSEN und hier nicht: ob Forever die Bossplaetze besetzt
und die beiden Ereignisse feuert. /sana boss druckt, was dieser Rahmen
sieht.
]]
local _, S = ...

local B = {}
S.rahmen.boss = B

local K = S.rahmen.knopf
local P = S.kern.pixel
local Sp = S.kern.speicher
local V = S.kern.verschieben
local Kampf = S.kern.kampf
local W = S.kern.werte
local Kann = S.kern.kann

local RAHMEN = "boss"
B.RAHMEN = RAHMEN
local ZAHL = 5
B.ZAHL = ZAHL
-- Von wem das Template anfangs erbt.
B.ERBE_VON = "ziel"

local halter, knoepfe = nil, {}
B.knoepfe = knoepfe

local LEER = {}
local function Einstellung()
    local t = (type(Sp) == "table" and type(Sp.Teil) == "function")
        and Sp.Teil(RAHMEN) or nil
    return (type(t) == "table") and t or LEER
end
B.Einstellung = Einstellung

function B.An()
    return Einstellung()["an"] and true or false
end

-- Nur im Speicher: eine Vorschau ueberlebt kein Neuladen.
local vorschauAn = false
local function Vorschau()
    return B.An() and vorschauAn
end
B.Vorschau = Vorschau
function B.VorschauGewollt() return vorschauAn end

-- Der Token des Platzes i -- in der Vorschau der eine, den es immer gibt.
function B.Einheit(i)
    if Vorschau() then return "player" end
    return "boss" .. i
end

local MASS_RUECKFALL = {breite = 140, hoehe = 36}
local function Masse()
    local Vorl = S.kern.vorlage
    local v = (type(Vorl) == "table" and type(Vorl.Holen) == "function")
        and Vorl.Holen(RAHMEN) or nil
    if type(v) == "table" and type(v.breite) == "number"
        and type(v.hoehe) == "number"
    then
        return v.breite, v.hoehe
    end
    return MASS_RUECKFALL.breite, MASS_RUECKFALL.hoehe
end
B.Masse = Masse

local function Halter()
    if halter then return halter end
    local e = Einstellung()
    halter = CreateFrame("Frame", S.PRAEFIX .. "Boss", UIParent)
    P.Groesse(halter, Masse())
    -- Rechts der Mitte, wo auch Blizzard die Bosse zeigt.
    P.Punkt(halter, "CENTER", UIParent, "CENTER", 420, 60)
    V.Stellen(halter, e)
    V.Griff(halter, "Bosse", Einstellung)
    return halter
end
B.Halter = Halter

local function AuslegenJetzt()
    local e = Einstellung()
    local h = Halter()
    local abstand = W.Zahl(e["abstand"]) or 6
    local senkrecht = e["senkrecht"] ~= false
    local breite, hoehe = Masse()
    for i, knopf in ipairs(knoepfe) do
        local x, y = 0, 0
        if senkrecht then
            y = -(i - 1) * (hoehe + abstand)
        else
            x = (i - 1) * (breite + abstand)
        end
        knopf:ClearAllPoints()
        P.Punkt(knopf, "TOPLEFT", h, "TOPLEFT", x, y)
        P.Groesse(knopf, breite, hoehe)
        K.Auffrischen(knopf, "groesse")
    end
    -- Der Reiter NUR in der Vorschau: dort sagt er, was der Stapel
    -- ist. Im Ernstfall stehen Bosse da, die keinen Titel brauchen.
    V.Reiter(h, Vorschau(), "Bosse")
    -- Der Halter (und mit ihm der Griff) umschliesst ALLE fuenf Plaetze:
    -- wo ein Boss stehen wird, soll man vorher sehen.
    if senkrecht then
        P.Groesse(h, breite, ZAHL * hoehe + (ZAHL - 1) * abstand)
    else
        P.Groesse(h, ZAHL * breite + (ZAHL - 1) * abstand, hoehe)
    end
end
B.AuslegenJetzt = AuslegenJetzt

local function ErbeLegen()
    local t = (type(Sp) == "table" and type(Sp.Teil) == "function")
        and Sp.Teil(RAHMEN) or nil
    if type(t) ~= "table" or t["erbeGelegt"] == true then return false end
    t["erbeGelegt"] = true
    if type(Sp.Erben) ~= "function" then return false end
    local gelegt = 0
    for _, was in ipairs({"aussehen", "vorlage", "klick"}) do
        if W.Gelingt(Sp.Erben, RAHMEN, was, B.ERBE_VON) then
            gelegt = gelegt + 1
        end
    end
    return gelegt > 0
end
B.ErbeLegen = ErbeLegen

-- Blizzards Bossrahmen: der Behaelter, wenn es ihn gibt -- er nimmt die
-- fuenf mit. Sonst die fuenf einzeln. Ausgeblendet nur, solange Sanas
-- Bossrahmen AN sind: sonst staende gar keiner da.
local function BlizzNamen()
    if _G["BossTargetFrameContainer"] then
        return {"BossTargetFrameContainer"}
    end
    local namen = {}
    for i = 1, ZAHL do namen[i] = "Boss" .. i .. "TargetFrame" end
    return namen
end
B.BlizzNamen = BlizzNamen

local function BlizzStellen()
    local C = S.rahmen.charakter
    if type(C) ~= "table" or type(C.BlizzSchalten) ~= "function" then
        return false
    end
    local e = Einstellung()
    local aus = (e["an"] and e["blizzAus"] ~= false) and true or false
    for _, name in ipairs(BlizzNamen()) do
        W.Gelingt(C.BlizzSchalten, name, aus)
    end
    return aus
end
B.BlizzStellen = BlizzStellen

local function AufbauenJetzt()
    local an = B.An()
    if an then ErbeLegen() end
    if not an and #knoepfe == 0 then return end
    local h = Halter()
    for i = 1, ZAHL do
        if not knoepfe[i] then
            knoepfe[i] = K.Anlegen(h, RAHMEN)
            -- Wie die Einzelrahmen (Rahmen/Charakter.lua, Anlegen):
            -- UIParent gehoert Sana nicht.
            W.Gelingt(knoepfe[i].SetIgnoreParentAlpha, knoepfe[i], true)
        end
        local soll = an and B.Einheit(i) or nil
        if knoepfe[i].zustand.charakter ~= soll then
            K.Charakter(knoepfe[i], soll)
        end
    end
    AuslegenJetzt()
end
B.AufbauenJetzt = AufbauenJetzt

-- GANZ durch Kern/Kampf: anlegen, zuweisen und verschieben sind auf
-- geschuetzten Knoepfen im Kampf verboten.
local function Aufbauen()
    BlizzStellen()
    return Kampf.Aufschieben("boss:aufbauen", AufbauenJetzt)
end
B.Aufbauen = Aufbauen

function B.Anwenden()
    return Aufbauen()
end

-- Die Vorschau schalten. Wirkt nur, wenn die Bossrahmen AN sind; der
-- Wunsch bleibt aber stehen und greift, sobald sie es werden.
function B.VorschauStellen(an)
    vorschauAn = an and true or false
    Aufbauen()
    return Vorschau()
end

local ERLAUBT = {
    ["an"] = "boolean", ["blizzAus"] = "boolean",
    ["senkrecht"] = "boolean", ["abstand"] = "number",
}
B.ERLAUBT = ERLAUBT
local GRENZEN = {["abstand"] = {0, 60}}
B.GRENZEN = GRENZEN

function B.Stellen(schluessel, wert)
    if ERLAUBT[schluessel] ~= type(wert) then return false end
    local g = GRENZEN[schluessel]
    if g and (wert < g[1] or wert > g[2]) then return false end
    local t = (type(Sp) == "table" and type(Sp.Teil) == "function")
        and Sp.Teil(RAHMEN) or nil
    if type(t) ~= "table" then return false end
    t[schluessel] = wert
    Aufbauen()
    return true
end

-- Die Besetzung hat sich geaendert: neu LESEN, nichts umbauen -- das
-- geht auch im Kampf.
local function Frischen(einheit)
    for _, knopf in ipairs(knoepfe) do
        if not einheit or knopf.zustand.charakter == einheit then
            K.Auffrischen(knopf)
        end
    end
end
B.Frischen = Frischen

local lauscher = CreateFrame("Frame")
B.lauscher = lauscher
local angemeldet = {}
B.angemeldet = angemeldet
local function Anmelden(name)
    if type(Kann) == "table" and type(Kann.EreignisGilt) == "function"
        and not Kann.EreignisGilt(name)
    then
        return false
    end
    lauscher:RegisterEvent(name)
    angemeldet[name] = true
    return true
end
Anmelden("PLAYER_ENTERING_WORLD")
Anmelden("PLAYER_REGEN_DISABLED")
Anmelden("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
Anmelden("UNIT_TARGETABLE_CHANGED")
lauscher:SetScript("OnEvent", function(_, ereignis, einheit)
    if ereignis == "PLAYER_ENTERING_WORLD" then
        Aufbauen()
    elseif ereignis == "PLAYER_REGEN_DISABLED" then
        -- MIT DEM KAMPF IST DIE VORSCHAU AUS: sonst staenden fuenfmal
        -- der eigene Charakter dort, wo gleich Bosse erscheinen. Das
        -- Ereignis kommt, BEVOR die Sperre greift -- darum direkt und
        -- nicht ueber Aufschieben.
        if vorschauAn then
            vorschauAn = false
            pcall(AufbauenJetzt)
        end
    elseif ereignis == "INSTANCE_ENCOUNTER_ENGAGE_UNIT" then
        Frischen(nil)
    elseif W.Lesbar(einheit) and type(einheit) == "string" then
        -- Der Token kommt aus einer Nutzlast und darf geheim sein.
        Frischen(einheit)
    end
end)

if S.kern.vorlage and S.kern.vorlage.Horchen then
    S.kern.vorlage.Horchen(function(art)
        if art == RAHMEN then Aufbauen() end
    end)
end

-- Was dieser Rahmen sieht -- fuer /sana boss.
function B.Bericht()
    local e = Einstellung()
    local breite, hoehe = Masse()
    local z = {}
    z[#z + 1] = "an: " .. tostring(B.An())
        .. "   Blizzards aus: " .. tostring(e["blizzAus"] ~= false)
        .. "   Vorschau: " .. tostring(Vorschau())
    z[#z + 1] = "Masse aus der Vorlage \"" .. RAHMEN .. "\": "
        .. tostring(breite) .. "x" .. tostring(hoehe)
        .. "   Abstand: " .. tostring(e["abstand"])
        .. ((e["senkrecht"] ~= false) and "   senkrecht" or "   waagerecht")
    local ereignisse = {}
    for _, name in ipairs({"INSTANCE_ENCOUNTER_ENGAGE_UNIT",
        "UNIT_TARGETABLE_CHANGED"}) do
        ereignisse[#ereignisse + 1] = name .. "="
            .. (angemeldet[name] and "ja" or "FEHLT")
    end
    z[#z + 1] = "Ereignisse: " .. table.concat(ereignisse, "  ")
    local blizz = {}
    for _, name in ipairs(BlizzNamen()) do
        blizz[#blizz + 1] = name .. "=" .. (_G[name] and "da" or "FEHLT")
    end
    z[#z + 1] = "Blizzard: " .. table.concat(blizz, "  ")
    z[#z + 1] = "Knöpfe: " .. #knoepfe
    for i = 1, ZAHL do
        local da = W.Ruf(UnitExists, "boss" .. i)
        local knopf = knoepfe[i]
        z[#z + 1] = "  boss" .. i .. ": "
            .. (W.Lesbar(da) and (da and "vorhanden" or "leer") or "GEHEIM")
            .. (knopf and ("   Knopf: " .. tostring(knopf.zustand.charakter)
                .. (knopf:IsShown() and " (sichtbar)" or " (versteckt)")) or "")
    end
    return z
end
