--[[
stopp_dry: "/stopcasting" vor einem Klickzauber, je Zuweisung (0.164.0).

Verlangt: "bei Klickzauber noch eine Stopcasting-Option als Checkbox,
zum Beispiel wenn man schiesst, dass damit abgebrochen wird".

  1. Deuten: ohne Haken der Makrotext wie bisher, mit Haken
     "/stopcasting" als ERSTE Zeile; zusammen mit "Tote" und "Max. Rang".
  2. Nur Zauber: ein eigener Makrotext bleibt, wie er ist.
  3. JE ZEILE am Knopf: zwei Zuweisungen, eine mit, eine ohne.
  4. Der Bericht nennt es.
  5. Die Seite: sieben Spalten, der Haken, der Hilfetext.

WAS DIE ATTRAPPE NICHT KANN: wirken. Ob /stopcasting auf diesem Client
das Schiessen mit dem Zauberstab abbricht, zeigt nur das Spiel.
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

local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", klasse = "PRIEST", kraftTyp = 0, kraftToken = "MANA",
    zeiger = {0, 0}, keineVorlagen = KARG, verbunden = true, rolle = "HEALER",
    zauber = {[2060] = "Große Heilung", [2061] = "Blitzheilung",
              [61295] = "Flutwelle"},
    -- 2060 und 2061 haben einen Rang, 61295 keinen.
    untertitel = {[2060] = "Rang 7", [2061] = "Rang 5"},
    zauberBekannt = {[2060] = true, [2061] = true, [61295] = true},
    zauberImBuch = {[2060] = true, [2061] = true, [61295] = true},
}
local S, u = Stube.Laden(WURZEL, DATEIEN, welt)
for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e)
        end
    end
end
local Z = S.klick
local F = S.oberflaeche.fenster
wahr("0 Klick/Klickzauber.lua nicht geladen", type(Z) == "table" and type(Z.Deuten) == "function")

local function Zeile(zusatz)
    local z = {taste = 1, vorsatz = "", art = "zauber", zauber = 2060}
    for k, v in pairs(zusatz or {}) do z[k] = v end
    return z
end

-- 1.
do
    local ohne = Z.Deuten(Zeile())
    pruefe("1 ohne Haken: der Makrotext", ohne and ohne.makrotext,
        "/cast [@mouseover,nodead] Große Heilung(Rang 7)\n/stopspelltarget")
    pruefe("1 ohne Haken gilt er als gesetzt", ohne and ohne.stopp, false)
    local aus = Z.Deuten(Zeile({stopp = false}))
    pruefe("1 false gilt als gesetzt", aus and aus.makrotext, ohne and ohne.makrotext)
    local mit = Z.Deuten(Zeile({stopp = true}))
    pruefe("1 mit Haken: der Makrotext", mit and mit.makrotext,
        "/stopcasting\n/cast [@mouseover,nodead] Große Heilung(Rang 7)\n/stopspelltarget")
    pruefe("1 mit Haken nicht gesetzt", mit and mit.stopp, true)
    local alle = Z.Deuten(Zeile({stopp = true, tot = true, hoechsterRang = true}))
    pruefe("1 mit Tote und Max. Rang", alle and alle.makrotext,
        "/stopcasting\n/cast [@mouseover,dead] Große Heilung\n/stopspelltarget")
    wahr("1 der Makrotext ist länger als 255", mit and #mit.makrotext <= 255)
end

-- 2.
do
    local t = Z.Deuten({taste = 1, vorsatz = "", art = "text",
        text = "/cast Große Heilung", stopp = true})
    pruefe("2 ein eigener Makrotext wird umgeschrieben", t and t.makrotext, "/cast Große Heilung")
    local z = Z.Deuten({taste = 1, vorsatz = "", art = "ziel", stopp = true})
    wahr("2 'Ziel' bekommt /stopcasting",
        z and not tostring(z.makrotext or ""):find("stopcasting", 1, true))
end

-- 3. und 4.
local RAHMEN = "gruppe"
do
    local liste = Z.Liste(RAHMEN)
    for i = #liste, 1, -1 do Z.Entfernen(RAHMEN, i) end
    wahr("3 Zeile 1 nicht angelegt", Z.Hinzufuegen(RAHMEN, Zeile({taste = 1})) ~= nil)
    wahr("3 Zeile 2 nicht angelegt",
        Z.Hinzufuegen(RAHMEN, Zeile({taste = 2, zauber = 2061, stopp = true})) ~= nil)
    liste = Z.Liste(RAHMEN)
    pruefe("3 das Feld ist nicht gespeichert", liste[2] and liste[2].stopp, true)
    Z.AlleAnwenden()
    local knopf = S.rahmen.gruppe.knoepfe[1]
    local mit, ohne = 0, 0
    for _, wert in pairs(knopf._attribute or {}) do
        if type(wert) == "string" and wert:find("/cast", 1, true) then
            if wert:find("^/stopcasting\n/cast %[@mouseover,nodead%] Blitzheilung") then
                mit = mit + 1
            elseif wert:find("^/cast %[@mouseover,nodead%] Große Heilung") then
                ohne = ohne + 1
            else
                melde("3 unerwarteter Makrotext: " .. wert)
            end
        end
    end
    wahr("3 Zeile 2 trägt am Knopf kein /stopcasting", mit >= 1)
    wahr("3 Zeile 1 fehlt am Knopf oder trägt /stopcasting", ohne >= 1)
    -- Umschalten wirkt am Knopf.
    S.kern.speicher.Setzen(RAHMEN, "klick", {"liste", 2, "stopp"}, false)
    Z.AlleAnwenden()
    for _, wert in pairs(knopf._attribute or {}) do
        if type(wert) == "string" and wert:find("stopcasting", 1, true) then
            melde("3 abgewählt und doch am Knopf: " .. wert)
        end
    end
    S.kern.speicher.Setzen(RAHMEN, "klick", {"liste", 2, "stopp"}, true)
    Z.AlleAnwenden()
    local ok, z = pcall(Z.Bericht, RAHMEN)
    wahr("4 der Bericht wirft", ok)
    local text = ok and table.concat(z, "\n") or ""
    local _, wieoft = text:gsub("%(mit /stopcasting%)", "")
    pruefe("4 der Bericht nennt es nicht genau einmal", wieoft, 1)
end

-- 5.
do
    local function Lies(p)
        local f = assert(io.open(WURZEL .. "/" .. p, "rb"))
        local t = f:read("*a") f:close() return t
    end
    local q = Lies("Oberflaeche/Fenster.lua")
    local sp = q:match("local KLICK_SPALTEN = (%b{})")
    local n = 0
    for _ in tostring(sp):gmatch("%d+") do n = n + 1 end
    pruefe("5 nicht sieben Spalten", n, 7)
    local kopf = q:match('local NAMEN = (%b{})')
    local k = 0
    for _ in tostring(kopf):gmatch('"[^"]*"') do k = k + 1 end
    pruefe("5 die Kopfzeile hat nicht sieben Namen", k, 7)
    wahr("5 kein Haken Stopp", q:find('F.Haken(f[6], "Stopp"', 1, true) ~= nil)
    wahr("5 entfernen nicht in Spalte 7", q:find('F.Knopf(f[7], "entfernen"', 1, true) ~= nil)
    local h = Lies("Oberflaeche/Hilfetexte.lua")
    local hilfe = h:match('%["Stopp"%] =%s*"([^"]+)"')
    wahr("5 kein Hilfetext", hilfe ~= nil)
    wahr("5 Hilfetext über 260 Bytes", hilfe and #hilfe <= 260)
    wahr("5 Hilfetext ohne Punkt", hilfe and hilfe:sub(-1) == ".")
    for _, datei in ipairs({"Englisch", "Franzoesisch", "Spanisch", "Russisch"}) do
        wahr("5 'Stopp' fehlt in " .. datei,
            Lies("Sprache/" .. datei .. ".lua"):find('["Stopp"] = ', 1, true) ~= nil)
    end
end

print("---- stopp_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
