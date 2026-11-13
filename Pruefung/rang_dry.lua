--[[
rang_dry: "immer der höchste Rang", je Zuweisung (0.90.0).

Verlangt: "eine Option, dass automatisch immer der höchste Rang
verwendet wird -- das soll aber an jeder Zuweisung einstellbar sein".

Der Weg ist der des Spiels: "/cast Heilung" nimmt den höchsten Rang,
"/cast Heilung(Rang 4)" genau den vierten. Ohne den Haken bleibt alles
wie seit 0.49.0 -- der gewählte Rang steht im Makrotext.

  1. Deuten: ohne Haken der Rang, mit Haken der blosse Name.
  2. JE ZEILE: zwei Zuweisungen desselben Zaubers, eine mit, eine ohne.
  3. Mit "Tote" zusammen; ein Zauber ohne Rang; andere Arten.
  4. Am Knopf: was wirklich als Makrotext steht.
  5. Die Seite: ein Haken je Platz, er schreibt das Feld, und er steht
     nur da, wo der gewählte Zauber einen Rang hat.
  6. Der Bericht nennt es.

WAS DIE ATTRAPPE NICHT KANN: wirken. Dass das Spiel bei blossem Namen
den höchsten Rang nimmt, ist das Verhalten von /cast -- gemessen wird
hier, dass der richtige Text am Knopf steht.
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
pruefe("0 die Welt hat keinen Rang für 2060", Z.Untertitel(2060), "Rang 7")
pruefe("0 die Welt hat einen Rang für 61295", Z.Untertitel(61295), nil)

local function Zeile(zusatz)
    local z = {taste = 1, vorsatz = "", art = "zauber", zauber = 2060}
    for k, v in pairs(zusatz or {}) do z[k] = v end
    return z
end

-------------------------------------------------
-- 1. Deuten
-------------------------------------------------
do
    local ohne = Z.Deuten(Zeile())
    wahr("1 ohne Haken: nicht gedeutet", type(ohne) == "table")
    pruefe("1 ohne Haken fehlt der Rang im Namen", ohne and ohne.name, "Große Heilung(Rang 7)")
    pruefe("1 ohne Haken: der Makrotext",
        ohne and ohne.makrotext, "/cast [@mouseover,nodead] Große Heilung(Rang 7)\n/stopspelltarget")
    pruefe("1 ohne Haken gilt er als gesetzt", ohne and ohne.hoechsterRang, false)

    local mit = Z.Deuten(Zeile({hoechsterRang = true}))
    wahr("1 mit Haken: nicht gedeutet", type(mit) == "table")
    pruefe("1 mit Haken steht der Rang noch im Namen", mit and mit.name, "Große Heilung")
    pruefe("1 mit Haken: der Makrotext",
        mit and mit.makrotext, "/cast [@mouseover,nodead] Große Heilung\n/stopspelltarget")
    wahr("1 mit Haken steht eine Klammer im Makrotext",
        mit and not mit.makrotext:find("(", 1, true))
    pruefe("1 mit Haken gilt er nicht als gesetzt", mit and mit.hoechsterRang, true)

    -- false ist NICHT gesetzt (F.Haken schreibt false, nie nil).
    local aus = Z.Deuten(Zeile({hoechsterRang = false}))
    pruefe("1 false gilt als gesetzt", aus and aus.name, "Große Heilung(Rang 7)")
end

-------------------------------------------------
-- 3. Mit "Tote", ohne Rang, andere Arten
-------------------------------------------------
do
    local d = Z.Deuten(Zeile({hoechsterRang = true, tot = true}))
    pruefe("3 mit Tote: der Makrotext",
        d and d.makrotext, "/cast [@mouseover,dead] Große Heilung\n/stopspelltarget")
    -- Ein Zauber OHNE Rang: mit und ohne Haken dasselbe.
    local a = Z.Deuten(Zeile({zauber = 61295}))
    local b = Z.Deuten(Zeile({zauber = 61295, hoechsterRang = true}))
    pruefe("3 ohne Rang: der Haken ändert den Makrotext", b and b.makrotext, a and a.makrotext)
    pruefe("3 ohne Rang: der Name", b and b.name, "Flutwelle")
    -- Ein Makrotext des Nutzers bleibt, wie er ist.
    local t = Z.Deuten({taste = 1, vorsatz = "", art = "text",
        text = "/cast Große Heilung(Rang 2)", hoechsterRang = true})
    pruefe("3 ein eigener Makrotext wird umgeschrieben",
        t and t.makrotext, "/cast Große Heilung(Rang 2)")
end

-------------------------------------------------
-- 2. und 4. Je Zeile, am Knopf
-------------------------------------------------
local RAHMEN = "gruppe"
local function Makrotexte(knopf)
    local t = {}
    for name, wert in pairs(knopf._attribute or {}) do
        if type(wert) == "string" and wert:find("/cast", 1, true) then t[#t + 1] = wert end
    end
    table.sort(t)
    return table.concat(t, " || ")
end
do
    local liste = Z.Liste(RAHMEN)
    for i = #liste, 1, -1 do Z.Entfernen(RAHMEN, i) end
    -- DERSELBE ZAUBER ZWEIMAL: links mit dem gewählten Rang, rechts
    -- immer der höchste. Und ein zweiter Zauber mit Rang, ohne Haken.
    wahr("2 Zeile 1 nicht angelegt", Z.Hinzufuegen(RAHMEN, Zeile({taste = 1})) ~= nil)
    wahr("2 Zeile 2 nicht angelegt",
        Z.Hinzufuegen(RAHMEN, Zeile({taste = 2, hoechsterRang = true})) ~= nil)
    wahr("2 Zeile 3 nicht angelegt",
        Z.Hinzufuegen(RAHMEN, Zeile({taste = 3, zauber = 2061})) ~= nil)
    liste = Z.Liste(RAHMEN)
    pruefe("2 drei Zeilen", #liste, 3)
    pruefe("2 das Feld ist nicht gespeichert", liste[2] and liste[2].hoechsterRang, true)
    wahr("2 das Feld steht auch an Zeile 1", not (liste[1] and liste[1].hoechsterRang))
    Z.AlleAnwenden()
    local knopf = S.rahmen.gruppe.knoepfe[1]
    local text = Makrotexte(knopf)
    wahr("4 am Knopf steht kein Makrotext", text ~= "")
    wahr("4 Zeile 1: der gewählte Rang fehlt am Knopf",
        text:find("] Große Heilung(Rang 7)\n", 1, true) ~= nil)
    wahr("4 Zeile 2: der blosse Name fehlt am Knopf",
        text:find("] Große Heilung\n", 1, true) ~= nil)
    wahr("4 Zeile 3: ohne Haken fehlt der Rang",
        text:find("] Blitzheilung(Rang 5)\n", 1, true) ~= nil)
    -- UMSCHALTEN wirkt am Knopf: Zeile 3 bekommt den Haken.
    S.kern.speicher.Setzen(RAHMEN, "klick", {"liste", 3, "hoechsterRang"}, true)
    Z.AlleAnwenden()
    text = Makrotexte(knopf)
    wahr("4 nach dem Setzen steht der Rang noch am Knopf",
        text:find("Blitzheilung(Rang 5)", 1, true) == nil
        and text:find("] Blitzheilung\n", 1, true) ~= nil)
    -- und Zeile 1 ist dabei geblieben, was sie war.
    wahr("4 das Setzen an Zeile 3 hat Zeile 1 verändert",
        text:find("] Große Heilung(Rang 7)\n", 1, true) ~= nil)
    S.kern.speicher.Setzen(RAHMEN, "klick", {"liste", 3, "hoechsterRang"}, false)
    Z.AlleAnwenden()
    wahr("4 nach dem Zurücknehmen fehlt der Rang",
        Makrotexte(knopf):find("Blitzheilung(Rang 5)", 1, true) ~= nil)
end

-------------------------------------------------
-- 6. Der Bericht
-------------------------------------------------
do
    local ok, z = pcall(Z.Bericht, RAHMEN)
    wahr("6 der Bericht wirft: " .. tostring(z), ok)
    if ok then
        local n = 0
        for _, zeile in ipairs(z) do
            if zeile:find("höchster Rang", 1, true) then n = n + 1 end
        end
        pruefe("6 der Bericht nennt den höchsten Rang nicht genau einmal", n, 1)
    end
end

-------------------------------------------------
-- 5. Die Seite
-------------------------------------------------
do
    pruefe("5 die Seite klick öffnet nicht", F.Oeffnen("klick"), true)
    local seite = F.seiten["klick"]
    local inh = seite and seite.inhalt
    wahr("5 klick nicht gebaut", inh ~= nil)
    if inh then
        if F.RahmenStellen then pcall(F.RahmenStellen, RAHMEN) end
        F.Alles(inh)
        local haken = Stube.Bausteine(inh, "haken", "Max. Rang")
        wahr("5 kein Haken \"Max. Rang\" auf der Seite (" .. #haken .. ")", #haken >= 3)
        -- DIE KOPFZEILE: ein Text OHNE Haken daran. Der Haken trägt
        -- dieselben Wörter -- ohne diese Unterscheidung fände die
        -- Suche ihn und meldete die Kopfzeile als vorhanden.
        do
            local kopf = 0
            for _, bs in ipairs(Stube.Bausteine(inh, "text", "Max. Rang")) do
                if not bs.haken then kopf = kopf + 1 end
            end
            pruefe("5 die Kopfzeile nennt \"Max. Rang\" nicht genau einmal", kopf, 1)
        end
        -- Sichtbar, wo der Zauber einen Rang hat -- alle drei Zeilen.
        local function Gezeigt(b)
            local h = b.haken or b
            return h._gezeigt ~= false and (b._gezeigt ~= false)
        end
        if #haken >= 3 and F.Rahmen() == RAHMEN then
            for i = 1, 3 do
                wahr("5 Zeile " .. i .. ": der Haken ist versteckt", Gezeigt(haken[i]))
            end
            -- Der gesetzte Haken an Zeile 2 ist gesetzt, die anderen nicht.
            local function Wert(b)
                local h = b.haken
                return h and h.GetChecked and h:GetChecked()
            end
            pruefe("5 Zeile 2 zeigt den Haken nicht gesetzt", Wert(haken[2]) and true or false, true)
            pruefe("5 Zeile 1 zeigt den Haken gesetzt", Wert(haken[1]) and true or false, false)
            -- KLICKEN schreibt das Feld dieser Zeile, und nur dieser.
            local h1 = haken[1].haken
            h1:SetChecked(true)
            local klick = h1._skripte and h1._skripte.OnClick
            wahr("5 der Haken hat kein OnClick", type(klick) == "function")
            if klick then
                pcall(klick, h1)
                local liste = Z.Liste(RAHMEN)
                pruefe("5 der Klick schreibt das Feld nicht", liste[1].hoechsterRang, true)
                wahr("5 der Klick hat Zeile 3 mitgeschrieben", not liste[3].hoechsterRang)
                wahr("5 der Klick wirkt nicht am Knopf",
                    Makrotexte(S.rahmen.gruppe.knoepfe[1]):find("Große Heilung(Rang 7)", 1, true) == nil)
            end
            -- EIN ZAUBER OHNE RANG: der Haken verschwindet.
            S.kern.speicher.Setzen(RAHMEN, "klick", {"liste", 3, "zauber"}, 61295)
            F.Alles(inh)
            wahr("5 ohne Rang steht der Haken noch da", not Gezeigt(haken[3]))
            wahr("5 dabei ist auch der von Zeile 2 verschwunden", Gezeigt(haken[2]))
            -- EINE ANDERE ART: ebenfalls weg.
            S.kern.speicher.Setzen(RAHMEN, "klick", {"liste", 2, "art"}, "ziel")
            F.Alles(inh)
            wahr("5 bei der Art \"ziel\" steht der Haken noch da", not Gezeigt(haken[2]))
        else
            melde("5 die Seite steht nicht auf dem Rahmen " .. RAHMEN
                .. " (" .. tostring(F.Rahmen()) .. ") -- nichts geprüft")
        end
    end
    -- DIE LISTE ZEIGT, WAS GEWIRKT WIRD (0.107.1).
    pruefe("6 mit Haken zeigt die Liste den gespeicherten Rang",
        Z.Anzeigename(Zeile({hoechsterRang = true})), "Große Heilung (höchster Rang)")
    pruefe("6 ohne Haken greift der Anzeigename ein",
        Z.Anzeigename(Zeile()), nil)
    pruefe("6 ein Zauber ohne Rang bekommt den Zusatz",
        Z.Anzeigename(Zeile({zauber = 61295, hoechsterRang = true})), nil)
    pruefe("6 eine andere Art bekommt einen Anzeigenamen",
        Z.Anzeigename({art = "ziel", hoechsterRang = true}), nil)
    do
        local q = io.open(WURZEL .. "/Oberflaeche/Fenster.lua"):read("*a")
        wahr("6 die Klickseite fragt Z.Anzeigename nicht",
            q:find("local zeigt = jetzt and Z.Anzeigename(z)", 1, true) ~= nil)
        wahr("6 die Klickseite setzt den Text nicht am gewählten Eintrag",
            q:find("if eintrag.wert == jetzt then eintrag.text = zeigt end", 1, true) ~= nil)
    end
    -- Englisch.
    local L = S.kern.sprache
    wahr("5 kein Englisch für \"Max. Rang\"", L and L.Jetzt() == "de")
end

print("---- rang_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
