--[[
Trockenlauf 0.128.0: eine Seite, die nicht passt, rollt.

  1. In der Vorgabegröße rollt KEINE Seite: nichts wird beschnitten,
     das Mausrad bleibt aus, die Anker stehen bei 0.
  2. Steht etwas über, rollt die Seite: Anker um die Rollweite nach
     oben, das Inhaltsfach schneidet ab, das Rad ist an, der Zeiger
     steht da.
  3. Die Rollweite ist geklemmt -- oben bei 0, unten bei dem, was
     übersteht.
  4. Ein Seitenwechsel fängt oben an und räumt auf.
  5. Ein schmal gezogenes Fenster: was dort übersteht, ist erreichbar.
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end

local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.Ladeliste(WURZEL, os.getenv("TOC") or "Sana.toc")
local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
              name = "Nolaf", klasse = "PRIEST", kraftTyp = 0,
              kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG}
local S, u = Stube.Laden(WURZEL, DATEIEN, welt)
for _, f in ipairs(welt.rahmen or {}) do
    for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
        if f._ereignisse and f._ereignisse[e] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e)
        end
    end
end

local F = S.oberflaeche.fenster
wahr("0 F.Roll fehlt", type(F.Roll) == "table")
if fehler > 0 then print("---- roll_dry: 1 Fehler") os.exit(1) end

local function Lage(seite)
    local inh = F.seiten[seite].inhalt
    local a = {inh:GetPoint(1)}
    local b = {inh:GetPoint(2)}
    return a[5], b[5], inh:GetNumPoints()
end
local fach

-------------------------------------------------
-- 1. Vorgabegröße: keine Seite rollt
-------------------------------------------------
for _, seite in ipairs(F.Seiten()) do
    pruefe("1 " .. seite .. " öffnet nicht", F.Oeffnen(seite), true)
    pruefe("1 " .. seite .. " steht über", F.Roll.Max(), 0)
    pruefe("1 " .. seite .. " ist gerollt", F.Roll.weite, 0)
    pruefe("1 " .. seite .. " wird beschnitten", F.Roll.schneidet, false)
    pruefe("1 " .. seite .. " nimmt das Mausrad", F.Roll.rad, false)
    local oben, unten, n = Lage(seite)
    pruefe("1 " .. seite .. " Anker oben", oben, 0)
    pruefe("1 " .. seite .. " Anker unten", unten, 0)
    pruefe("1 " .. seite .. " Zahl der Anker", n, 2)
    pruefe("1 " .. seite .. " das Rad rollt trotzdem", F.Roll.Rad(-1), 0)
end
fach = F.rahmen.sanaInhaltsFach
wahr("1 kein Inhaltsfach", type(fach) == "table")
pruefe("1 ein Zeiger ohne Grund", F.Roll.zeiger, nil)

-------------------------------------------------
-- 2. bis 4. Eine Seite, die 100 übersteht
-------------------------------------------------
F.Oeffnen("optionen")
local inh = F.seiten["optionen"].inhalt
local echt = inh._sanaY
inh._sanaY = -(F.NutzHoehe() + 100)
pruefe("2 Max", F.Roll.Max(), 100)
pruefe("2 Stellen ohne Wunsch bleibt oben", F.Roll.Stellen(), 0)
pruefe("2 beschnitten", F.Roll.schneidet, true)
pruefe("2 Mausrad an", F.Roll.rad, true)
wahr("2 kein Zeiger", type(F.Roll.zeiger) == "table"
    and F.Roll.zeiger:IsShown())
wahr("2 das Rad hängt nicht am Inhaltsfach",
    type(fach._skripte.OnMouseWheel) == "function")

-- Das Rad nach unten: 40 je Raste.
fach._skripte.OnMouseWheel(fach, -1)
pruefe("3 eine Raste", F.Roll.weite, 40)
local oben, unten = Lage("optionen")
pruefe("3 Anker oben folgt nicht", oben, 40)
pruefe("3 Anker unten folgt nicht", unten, 40)
-- Der Zeiger wandert mit.
local zy1 = select(5, F.Roll.zeiger:GetPoint(1))
fach._skripte.OnMouseWheel(fach, -1)
fach._skripte.OnMouseWheel(fach, -1)
pruefe("3 unten geklemmt", F.Roll.weite, 100)
local zy2 = select(5, F.Roll.zeiger:GetPoint(1))
wahr("3 der Zeiger wandert nicht nach unten ("
    .. tostring(zy1) .. " -> " .. tostring(zy2) .. ")", zy2 < zy1)
-- Ganz unten liegt der Zeiger am unteren Rand an.
do
    local sicht = fach:GetHeight()
    local lang = F.Roll.zeiger:GetHeight()
    wahr("3 der Zeiger endet nicht am unteren Rand ("
        .. tostring(-zy2 + lang) .. " von " .. tostring(sicht) .. ")",
        math.abs((-zy2 + lang) - sicht) < 1.5)
    wahr("3 der Zeiger ist nicht kürzer als die Sicht", lang < sicht)
end
for _ = 1, 5 do fach._skripte.OnMouseWheel(fach, 1) end
pruefe("3 oben geklemmt", F.Roll.weite, 0)

-- Die Seite wird wieder kürzer, während sie gerollt ist: nachklemmen.
F.Roll.Stellen(100)
inh._sanaY = -(F.NutzHoehe() + 30)
pruefe("3 nachgeklemmt", F.Roll.Stellen(), 30)

-- 4. Seitenwechsel
F.Oeffnen("start")
pruefe("4 die nächste Seite fängt nicht oben an", F.Roll.weite, 0)
pruefe("4 die nächste Seite wird beschnitten", F.Roll.schneidet, false)
pruefe("4 das Rad bleibt an", F.Roll.rad, false)
pruefe("4 der Zeiger bleibt stehen",
    F.Roll.zeiger:IsShown() and true or false, false)
inh._sanaY = echt
F.Oeffnen("optionen")
pruefe("4 zurück: die Seite rollt weiter", F.Roll.Max(), 0)
pruefe("4 zurück: Anker", (Lage("optionen")), 0)

-------------------------------------------------
-- 5. Schmal gezogen
-------------------------------------------------
do
    local fR = F.rahmen
    fR:SetWidth(F.BREITE - F.INHALT_BREITE + F.INHALT_MIN)
    F.BreiteGesetzt()
    local ueber, letzte = 0, nil
    for _, seite in ipairs(F.Seiten()) do
        F.Oeffnen(seite)
        local max = F.Roll.Max()
        if max > 0 then
            ueber = ueber + 1
            print(string.format("   schmal: %-10s steht %d über", seite, max))
            pruefe("5 " .. seite .. " ist unten nicht zu erreichen",
                F.Roll.Stellen(max), max)
            pruefe("5 " .. seite .. " wird nicht beschnitten",
                F.Roll.schneidet, true)
            letzte = seite
        end
    end
    if letzte then
        F.Oeffnen(letzte)
        F.Roll.Stellen(F.Roll.Max())
    end
    print("   schmal: " .. ueber .. " Seiten rollen")
    wahr("5 schmal steht nichts über -- dann misst dieser Abschnitt nichts",
        ueber > 0)
    -- OHNE Seitenwechsel wieder breit: die offene, gerollte Seite muss
    -- von selbst nach oben zurück.
    wahr("5 die letzte Seite ist nicht gerollt", F.Roll.weite > 0)
    fR:SetWidth(F.BREITE)
    F.BreiteGesetzt()
    pruefe("5 breit gezogen bleibt die Seite gerollt", F.Roll.weite, 0)
    pruefe("5 breit gezogen wird weiter beschnitten", F.Roll.schneidet, false)
    -- DASSELBE MIT DER HÖHE.
    F.Oeffnen("optionen")
    local inh5 = F.seiten["optionen"].inhalt
    local echt5 = inh5._sanaY
    inh5._sanaY = -(F.NutzHoehe() + 100)
    pruefe("5 Höhe: gerollt", F.Roll.Stellen(100), 100)
    fR:SetHeight(F.HOEHE + 120)
    F.HoeheGesetzt()
    pruefe("5 höher gezogen bleibt die Seite gerollt", F.Roll.weite, 0)
    fR:SetHeight(F.HOEHE)
    F.HoeheGesetzt()
    pruefe("5 wieder niedrig: es steht nichts über", F.Roll.Max(), 100)
    inh5._sanaY = echt5
    F.Oeffnen("optionen")
    pruefe("5 zurück in der Vorgabe rollt noch etwas", F.Roll.Max(), 0)
    pruefe("5 zurück in der Vorgabe ist noch gerollt", F.Roll.weite, 0)
end

print("---- roll_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
