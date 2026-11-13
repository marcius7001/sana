--[[
rad_dry: das Mausrad löst erst nach N Rasten aus (0.106.0).

  1. Die Einstellung: Vorgabe 1, gespeichert, geklemmt.
  2. Am Knopf: das Soll als Attribut, die Radtasten markiert, der
     Schnipsel EINMAL vor den Klick gelegt.
  3. Der Schnipsel selbst, als Lua ausgeführt: bei Soll 1 geht alles
     durch; bei Soll 2 erst die zweite Raste; Richtungswechsel, ein
     anderer Klick und Betreten/Verlassen setzen zurück.
  4. Eine Raste, die als ZWEI Aufrufe kommt (gedrückt, losgelassen),
     zählt als eine -- und beide bekommen dieselbe Antwort.
  5. Der Regler steht auf der Klickseite.

WAS DIE ATTRAPPE NICHT KANN: die eingeschränkte Umgebung des Clients.
Der Schnipsel läuft hier als gewöhnliches Lua mit einem nachgebauten
self -- geprüft ist seine Logik, nicht, dass der Client ihn annimmt.
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.AusToc(WURZEL, TOC)

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end

local welt = {print = function() end, gruppe = 0, leben = 70, lebenMax = 100,
    name = "Alda", klasse = "DRUID", kraftTyp = 0, kraftToken = "MANA",
    zeiger = {0, 0}, keineVorlagen = KARG, verbunden = true, rolle = "HEALER"}
local wraps = {}
welt.globale = {SecureHandlerWrapScript = function(frame, skript, kopf, vor)
    wraps[#wraps + 1] = {frame = frame, skript = skript, kopf = kopf, vor = vor}
end}
local S, u = Stube.Laden(WURZEL, DATEIEN, welt)
local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, ereignis, ...)
        end
    end
end
Feuern("ADDON_LOADED", "Sana")
Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD", true, false)

local Z = S.klick
local Sp = S.kern.speicher
local K = S.rahmen.knopf

-------------------------------------------------
-- 1. Die Einstellung
-------------------------------------------------
pruefe("1 die Vorgabe ist nicht 1", Z.Rasten(), 1)
pruefe("1 lässt sich nicht stellen", Z.RastenSetzen(2), true)
pruefe("1 nicht gespeichert", Sp.Teil("klickrad")["rasten"], 2)
Z.RastenSetzen(99)
pruefe("1 nach oben nicht geklemmt", Z.Rasten(), Z.RASTEN_MAX)
Z.RastenSetzen(0)
pruefe("1 nach unten nicht geklemmt", Z.Rasten(), 1)
pruefe("1 Unsinn lässt sich stellen", Z.RastenSetzen("x"), false)
-- Ein Profil ohne den Abschnitt: 1, kein Fehler.
do
    local t = Sp.Teil("klickrad")
    t["rasten"] = nil
    pruefe("1 ohne gespeicherten Wert nicht 1", Z.Rasten(), 1)
end

-------------------------------------------------
-- 2. Am Knopf
-------------------------------------------------
local knopf
for k in pairs(K.alle) do if k.rahmen == "spieler" then knopf = k end end
wahr("2 INSTRUMENT: kein Spielerknopf", knopf ~= nil)
local kannSchnipsel = S.kern.kann.schnipsel
if knopf and kannSchnipsel then
    -- Eine Zeile aufs Rad legen, mit und ohne Zusatztaste.
    local liste = Z.Liste("spieler")
    wahr("2 INSTRUMENT: keine Klickliste", type(liste) == "table")
    Z.RastenSetzen(3)
    Z.Anwenden(knopf)
    pruefe("2 das Soll steht nicht am Knopf", knopf:GetAttribute("radsoll"), 3)
    local n = 0
    for _, w in ipairs(wraps) do
        if w.frame == knopf then
            n = n + 1
            pruefe("2 nicht vor OnClick gelegt", w.skript, "OnClick")
            pruefe("2 der Knopf ist nicht sein eigener Kopf", w.kopf, knopf)
            pruefe("2 nicht der Rastenschnipsel", w.vor, Z.RAD_VOR)
        end
    end
    pruefe("2 DER SCHNIPSEL LIEGT NICHT GENAU EINMAL VOR DEM KLICK", n, 1)
    -- Noch einmal anwenden: kein zweites Mal.
    Z.Anwenden(knopf)
    n = 0
    for _, w in ipairs(wraps) do if w.frame == knopf then n = n + 1 end end
    pruefe("2 nach dem zweiten Anwenden liegt er doppelt davor", n, 1)
    Z.RastenSetzen(1)
    pruefe("2 das neue Soll kommt nicht am Knopf an", knopf:GetAttribute("radsoll"), 1)
end
-- Die Radtasten werden in Setzen markiert.
do
    local q = io.open(WURZEL .. "/Klick/Klickzauber.lua", "rb")
    local text = q:read("*a") q:close()
    wahr("2 die Radtasten werden nicht markiert",
        text:find('"rad-" .. VirtuellerName(d.vorsatz, d.taste)', 1, true) ~= nil)
    wahr("2 Betreten setzt den Zähler nicht zurück",
        select(2, text:gsub('self:SetAttribute%("radzahl", 0%)', "")) >= 3)
end

-------------------------------------------------
-- 3. und 4. Der Schnipsel
-------------------------------------------------
local lauf = assert(loadstring("local self, button, down = ...\n" .. Z.RAD_VOR))
local function Knopf(soll)
    local a = {radsoll = soll, ["rad-SCROLLUP"] = "auf", ["rad-SCROLLDOWN"] = "ab",
               ["rad-shiftSCROLLUP"] = "auf"}
    return {
        GetAttribute = function(_, k) return a[k] end,
        SetAttribute = function(_, k, v) a[k] = v end,
        a = a,
    }
end
-- true: der Klick geht durch. false: verworfen.
local function Klick(k, taste, unten)
    return lauf(k, taste, unten) ~= false
end
local function Folge(k, ...)
    local t = {}
    for _, schritt in ipairs({...}) do
        t[#t + 1] = Klick(k, schritt[1], schritt[2]) and "J" or "-"
    end
    return table.concat(t)
end
local AUF, AB, MITTE = {"SCROLLUP", false}, {"SCROLLDOWN", false}, {"3", false}

-- Soll 1: alles geht durch, wie bisher.
pruefe("3 bei Soll 1 geht nicht jede Raste durch", Folge(Knopf(1), AUF, AUF, AB, AUF), "JJJJ")
pruefe("3 ohne Soll geht nicht jede Raste durch", Folge(Knopf(nil), AUF, AB), "JJ")
-- Soll 2: jede zweite.
pruefe("3 BEI SOLL 2 LÖST DIE ERSTE RASTE AUS", Folge(Knopf(2), AUF), "-")
pruefe("3 bei Soll 2 löst die zweite Raste nicht aus", Folge(Knopf(2), AUF, AUF), "-J")
pruefe("3 nach dem Auslösen beginnt die Zählung nicht neu",
    Folge(Knopf(2), AUF, AUF, AUF, AUF), "-J-J")
-- Soll 3.
pruefe("3 bei Soll 3 nicht erst die dritte", Folge(Knopf(3), AUF, AUF, AUF, AUF), "--J-")
-- Richtungswechsel setzt zurück.
pruefe("3 EIN RICHTUNGSWECHSEL ZÄHLT WEITER", Folge(Knopf(2), AUF, AB, AUF, AUF), "---J")
-- Ein anderer Klick (der Mittelklick selbst) geht durch UND setzt zurück.
pruefe("3 EIN ANDERER KLICK SETZT NICHT ZURÜCK", Folge(Knopf(2), AUF, MITTE, AUF, AUF), "-J-J")
-- Rad mit Zusatztaste ist eine eigene Taste, dieselbe Richtung.
pruefe("3 das Rad mit Zusatztaste zählt nicht mit",
    Folge(Knopf(2), AUF, {"shiftSCROLLUP", false}), "-J")
-- Verlassen setzt zurück (der Horcher schreibt radzahl = 0).
do
    local k = Knopf(2)
    Klick(k, "SCROLLUP", false)
    k.a.radzahl, k.a.radunten = 0, nil       -- was ONLEAVE tut
    pruefe("3 NACH DEM VERLASSEN GILT DIE ALTE RASTE NOCH", Folge(k, AUF, AUF), "-J")
end

-- 4. Eine Raste als ZWEI Aufrufe: gedrückt, dann losgelassen.
do
    local U, L = {"SCROLLUP", true}, {"SCROLLUP", false}
    pruefe("4 EINE RASTE AUS ZWEI AUFRUFEN ZÄHLT DOPPELT",
        Folge(Knopf(2), U, L), "--")
    pruefe("4 die zweite Raste geht nicht mit BEIDEN Aufrufen durch",
        Folge(Knopf(2), U, L, U, L), "--JJ")
    pruefe("4 nur 'gedrückt' je Raste", Folge(Knopf(2), U, U, U, U), "-J-J")
    pruefe("4 bei Soll 3 mit Paaren", Folge(Knopf(3), U, L, U, L, U, L, U, L), "----JJ--")
end

-------------------------------------------------
-- 5. Die Seite
-------------------------------------------------
do
    local q = io.open(WURZEL .. "/Oberflaeche/Fenster.lua", "rb")
    local text = q:read("*a") q:close()
    wahr("5 kein Regler für das Mausrad auf der Klickseite",
        text:find('"Mausrad: Rasten bis zum Auslösen (1 = sofort)"', 1, true) ~= nil
        and text:find("Z.RastenSetzen", 1, true) ~= nil)
    local F = S.oberflaeche.fenster
    pruefe("5 die Klickseite öffnet nicht", F.Oeffnen("klick"), true)
end

print("---- rad_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
