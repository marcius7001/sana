--[==[
klickziel_dry: "/target [@mouseover]" vor einem Klickzauber, je
Zuweisung (0.168.11).

Verlangt: "bei Klickzauber noch eine Checkbox, dass man auch gleich
damit das Target setzt".

  1. Der Makrotext: die Zeile steht VOR /cast und NACH /stopcasting;
     zusammen mit "Tote", "Max. Rang" und "Stopp"; höchstens 255 Zeichen.
  2. Nur bei Zaubern: ein eigener Makrotext und "Charakter wählen"
     bleiben, wie sie sind.
  3. Gespeichert, am Knopf, umschaltbar; der Bericht nennt es.
  4. Die Seite: acht Spalten, Haken in Spalte 7, Hilfetext, Sprachen.

WAS DIE ATTRAPPE NICHT KANN: wirken. Dass "/target [@mouseover]" aus
einem Makrotext am Unitframe das Ziel setzt, ist im Spiel belegt --
"Charakter wählen" auf einer anderen Taste als Links arbeitet seit
0.90.3 genau damit (Klick/Klickzauber, ZIEL_MAKRO).
]==]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll)) end
end
local function wahr(t, ist) if not ist then melde(t) end end

local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", klasse = "PRIEST", kraftTyp = 0, kraftToken = "MANA",
    zeiger = {0, 0}, keineVorlagen = KARG, verbunden = true, rolle = "HEALER",
    zauber = {[2060] = "Große Heilung", [2061] = "Blitzheilung"},
    untertitel = {[2060] = "Rang 7", [2061] = "Rang 5"},
    zauberBekannt = {[2060] = true, [2061] = true},
    zauberImBuch = {[2060] = true, [2061] = true}}
local S = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e)
        end
    end
end
local Z = S.klick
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
    pruefe("1 ohne Haken gilt er als gesetzt", ohne and ohne.zielen, false)
    local aus = Z.Deuten(Zeile({zielen = false}))
    pruefe("1 false gilt als gesetzt", aus and aus.makrotext, ohne and ohne.makrotext)
    local mit = Z.Deuten(Zeile({zielen = true}))
    pruefe("1 mit Haken: der Makrotext", mit and mit.makrotext,
        "/target [@mouseover]\n/cast [@mouseover,nodead] Große Heilung(Rang 7)\n/stopspelltarget")
    pruefe("1 mit Haken nicht gesetzt", mit and mit.zielen, true)
    pruefe("1 es ist nicht das Makro von \"Charakter wählen\"",
        mit and mit.makrotext:sub(1, #Z.ZIEL_MAKRO), Z.ZIEL_MAKRO)
    local alle = Z.Deuten(Zeile({zielen = true, stopp = true, tot = true, hoechsterRang = true}))
    pruefe("1 mit Stopp, Tote und Max. Rang", alle and alle.makrotext,
        "/stopcasting\n/target [@mouseover]\n/cast [@mouseover,dead] Große Heilung\n/stopspelltarget")
    wahr("1 der Makrotext ist länger als 255", alle and #alle.makrotext <= 255)
end

-- 2.
do
    local t = Z.Deuten({taste = 1, vorsatz = "", art = "text",
        text = "/cast Große Heilung", zielen = true})
    pruefe("2 ein eigener Makrotext wird umgeschrieben", t and t.makrotext, "/cast Große Heilung")
    local z = Z.Deuten({taste = 2, vorsatz = "shift-", art = "ziel", zielen = true})
    pruefe("2 'Charakter wählen' wird verdoppelt", z and z.makrotext, Z.ZIEL_MAKRO)
end

-- 3.
local RAHMEN = "gruppe"
do
    local liste = Z.Liste(RAHMEN)
    for i = #liste, 1, -1 do Z.Entfernen(RAHMEN, i) end
    wahr("3 Zeile 1 nicht angelegt", Z.Hinzufuegen(RAHMEN, Zeile({taste = 1})) ~= nil)
    wahr("3 Zeile 2 nicht angelegt",
        Z.Hinzufuegen(RAHMEN, Zeile({taste = 2, zauber = 2061, zielen = true})) ~= nil)
    liste = Z.Liste(RAHMEN)
    pruefe("3 das Feld ist nicht gespeichert", liste[2] and liste[2].zielen, true)
    Z.AlleAnwenden()
    local knopf = S.rahmen.gruppe.knoepfe[1]
    local mit, ohne = 0, 0
    for _, wert in pairs(knopf._attribute or {}) do
        if type(wert) == "string" and wert:find("/cast", 1, true) then
            if wert:find("^/target %[@mouseover%]\n/cast %[@mouseover,nodead%] Blitzheilung") then
                mit = mit + 1
            elseif wert:find("^/cast %[@mouseover,nodead%] Große Heilung") then
                ohne = ohne + 1
            else
                melde("3 unerwarteter Makrotext: " .. wert)
            end
        end
    end
    wahr("3 Zeile 2 trägt am Knopf kein /target", mit >= 1)
    wahr("3 Zeile 1 fehlt am Knopf oder trägt /target", ohne >= 1)
    S.kern.speicher.Setzen(RAHMEN, "klick", {"liste", 2, "zielen"}, false)
    Z.AlleAnwenden()
    for _, wert in pairs(knopf._attribute or {}) do
        if type(wert) == "string" and wert:find("/target", 1, true) then
            melde("3 abgewählt und doch am Knopf: " .. wert)
        end
    end
    S.kern.speicher.Setzen(RAHMEN, "klick", {"liste", 2, "zielen"}, true)
    Z.AlleAnwenden()
    local ok, z = pcall(Z.Bericht, RAHMEN)
    wahr("3 der Bericht wirft", ok)
    local text = ok and table.concat(z, "\n") or ""
    local _, wieoft = text:gsub("%(wählt das Ziel an%)", "")
    pruefe("3 der Bericht nennt es nicht genau einmal", wieoft, 1)
end

-- 4.
do
    local function Lies(p)
        local f = assert(io.open(WURZEL .. "/" .. p, "rb"))
        local t = f:read("*a") f:close() return t
    end
    local q = Lies("Oberflaeche/Fenster.lua")
    local sp = q:match("local KLICK_SPALTEN = (%b{})")
    local n, summe = 0, 0
    for zahl in tostring(sp):gmatch("%d+") do n = n + 1 summe = summe + tonumber(zahl) end
    pruefe("4 nicht acht Spalten", n, 8)
    -- Die Kopfzeile darüber teilt 14 : Rest -- der Rest muss stimmen,
    -- sonst steht "Rang an die Stufe ..." nicht bündig über "Tote".
    wahr("4 die Kopfzeile teilt nicht 14 : " .. (summe - 14),
        q:find("F.Spalten(inhalt, {14, " .. (summe - 14) .. "})", 1, true) ~= nil)
    wahr("4 kein Haken Ziel in Spalte 7", q:find('F.Haken(f[7], "Ziel"', 1, true) ~= nil)
    wahr("4 der Haken wird nicht mit der Art gezeigt",
        q:find('zielH:SetShown(da and z["art"] == "zauber")', 1, true) ~= nil)
    local h = Lies("Oberflaeche/Hilfetexte.lua")
    local hilfe = h:match('%["Ziel"%] =%s*"([^"]+)"')
    wahr("4 kein Hilfetext", hilfe ~= nil)
    wahr("4 Hilfetext über 260 Bytes", hilfe and #hilfe <= 260)
    wahr("4 Hilfetext ohne Punkt", hilfe and hilfe:sub(-1) == ".")
    for _, datei in ipairs({"Englisch", "Franzoesisch", "Spanisch", "Russisch"}) do
        local t = Lies("Sprache/" .. datei .. ".lua")
        wahr("4 'Ziel' fehlt in " .. datei, t:find('["Ziel"] = ', 1, true) ~= nil)
        wahr("4 der Hilfetext fehlt in " .. datei,
            hilfe and t:find('["' .. hilfe .. '"] = ', 1, true) ~= nil)
    end
end

print("---- klickziel_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
