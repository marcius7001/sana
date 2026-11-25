--[==[
Trockenlauf 0.168.23: das Symbol der bannbaren Debuffs blinkt.

Verlangt: "bei den bannbaren Debuffs noch eine Blinkoption einbauen
fürs Icon".

Gespielt wird die Animation von BLIZZARD: der Aurenknopf nimmt eine
Animationsgruppe über AddAuraShownAnimation
(Blizzard_AuraContainer/Blizzard_CustomAuraButton.lua:327) und spielt
sie, solange eine Aura auf ihm liegt (ebd.:694-705). Sana baut sie beim
Ausstatten und startet nichts selbst.

  1. Die Vorgabe ist aus: keine Animation am Knopf.
  2. Angehakt: eine Alpha-Animation, weich, hin und zurück, am Träger
     des Artzeichens -- unter dem Aurenknopf, sonst nähme Blizzard sie
     nicht (die Attrappe wirft dann wie das Spiel).
  3. Sana spielt sie nicht selbst.
  4. Nur am Platz "Entfernbar": Buffs und Debuffs blinken nicht.
  5. Wieder aus: die Animation ist weg (der Knopf wird neu gebaut).
  6. Ein Client ohne die Schnittstelle: kein Fehler, der Knopf ist
     trotzdem fertig ausgestattet.
  7. Das Feld steht in der Vorlage, mit der Vorgabe false; der Haken
     steht im Designer; der Hilfetext passt.
  8. Dauer und Tiefe sind einstellbar (0.168.25) und werden geklemmt.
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

local function Welt(zusatz)
    local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        kraft = 40, name = "Priester", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, zeit = 100,
        keineVorlagen = KARG, keineAuren = os.getenv("KEINEAUREN") == "1",
        verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {}}
    for k, v in pairs(zusatz or {}) do welt[k] = v end
    local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
    for _, e in ipairs({"ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE"}) do
        for _, f in ipairs(welt.rahmen or {}) do
            if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
                pcall(f._skripte.OnEvent, f, e, e == "ADDON_LOADED" and "Sana" or nil)
            end
        end
    end
    S.kern.kampf.Nachholen()
    return S, u, welt
end

local S, u, welt = Welt()
local M, V, G, Kampf = S.module.auren, S.kern.vorlage, S.rahmen.gruppe, S.kern.kampf
local KENNUNG = "aurenentfernbar"

-- 7. Statisch, in jeder Welt.
do
    local feld = nil
    for _, f in ipairs(V.FELDER or {}) do if f.name == "blinken" then feld = f end end
    wahr("7 das Feld blinken steht nicht in V.FELDER", feld ~= nil)
    local e = V.NeuerEintrag("vorgabe")
    pruefe("7 die Vorgabe ist nicht ausdrücklich false (Regel 9)", e and e.blinken, false)
    local f = assert(io.open(WURZEL .. "/Oberflaeche/Designer.lua", "rb"))
    local t = f:read("*a") f:close()
    wahr("7 der Haken steht nicht im Designer",
        t:find('HakenFeld(rechtsFach, "Symbol blinkt", "blinken"', 1, true) ~= nil)
    local H = S.oberflaeche and S.oberflaeche.hilfetexte
    local text = type(H) == "table" and (H.TEXTE or H.texte or H)["Symbol blinkt"] or nil
    if type(text) == "string" then
        wahr("7 der Hilfetext ist länger als 260 Bytes (" .. #text .. ")", #text <= 260)
    end
end

if not (type(M) == "table" and type(M.Kann) == "function" and M.Kann()) then
    -- KARG, KEINEAUREN: ohne Aurenbehälter gibt es keinen Aurenknopf.
    print("---- blinken_dry: " .. (fehler == 0 and "alles gut (ohne Aurenbehälter nur 7)"
        or (fehler .. " Fehler")))
    os.exit(fehler == 0 and 0 or 1)
end

local function Aurenknopf(Sx, kennung, platz)
    local Mx, Gx = Sx.module.auren, Sx.rahmen.gruppe
    local k = Gx.knoepfe and Gx.knoepfe[1]
    local satz = k and Mx.behaelter and Mx.behaelter[k]
    local b = satz and satz[kennung] or nil
    if type(b) ~= "table" or type(b.rahmen) ~= "table" then return nil, "kein Behälter" end
    local ak = b.rahmen:GetAuraSlotFrame(b.platzname or platz)
    if type(ak) ~= "table" then
        -- Eine Gruppe statt eines Platzes.
        local g = b.rahmen._gruppen and next(b.rahmen._gruppen)
        ak = g and b.rahmen._gruppen[g].rahmen or nil
    end
    return ak
end

wahr("0 der Eintrag " .. KENNUNG .. " fehlt in der Vorlage gruppe -- der Lauf prüfte nichts",
    type(V.Finden("gruppe", KENNUNG)) == "table")

-- 1. Die Vorgabe.
do
    local ak, warum = Aurenknopf(S, KENNUNG, "entfernbar")
    wahr("1 kein Aurenknopf am Platz Entfernbar: " .. tostring(warum), type(ak) == "table")
    if ak then
        pruefe("1 initializeFrame lief nicht (" .. tostring(ak._ausstattungsfehler) .. ")",
            ak._ausgestattet, true)
        pruefe("1 ohne Haken hängt eine Animation am Knopf", #(ak._gezeigtAnim or {}), 0)
    end
end

-- 2. und 3. Angehakt.
pruefe("2 der Haken lässt sich nicht setzen", V.Setzen("gruppe", KENNUNG, "blinken", true), true)
Kampf.Nachholen()
do
    local ak = Aurenknopf(S, KENNUNG, "entfernbar")
    wahr("2 kein Aurenknopf nach dem Anhaken", type(ak) == "table")
    if ak then
        pruefe("2 initializeFrame lief nicht (" .. tostring(ak._ausstattungsfehler) .. ")",
            ak._ausgestattet, true)
        local liste = ak._gezeigtAnim or {}
        wahr("2 angehakt und keine Animation am Knopf -- der Knopf wurde nicht neu gebaut "
            .. "oder nichts übergeben", #liste >= 1)
        for i, g in ipairs(liste) do
            pruefe("2 Gruppe " .. i .. ": nicht genau eine Animation", #g._anims, 1)
            local a = g._anims[1] or {}
            pruefe("2 Gruppe " .. i .. ": keine Alpha-Animation", a._art, "Alpha")
            pruefe("2 Gruppe " .. i .. ": beginnt nicht bei 1", a._von, 1)
            pruefe("2 Gruppe " .. i .. ": die Vorgabe geht nicht bis 0,15", a._nach, 0.15)
            wahr("2 Gruppe " .. i .. ": das Symbol verschwindet ganz", (a._nach or 0) > 0)
            pruefe("2 Gruppe " .. i .. ": die Vorgabe dauert nicht 0,45 s je Richtung", a._dauer, 0.45)
            pruefe("2 Gruppe " .. i .. ": nicht hin und zurück", g._schleife, "BOUNCE")
            -- Am TRAEGER, nicht am Knopf selbst: sonst blinkte die Flut mit.
            wahr("2 Gruppe " .. i .. ": hängt am Aurenknopf selbst -- dann blinkt die "
                .. "Einfärbung des Unitframes mit", g._besitzer ~= ak)
            -- 3.
            pruefe("3 Gruppe " .. i .. ": Sana hat sie selbst gespielt", g._gespielt, 0)
        end
    end
end

-- 8. EINSTELLBAR (0.168.25): Blinkdauer in Zehntelsekunden für hin und
-- zurück, Blinktiefe in Prozent.
do
    pruefe("8 die Blinkdauer lässt sich nicht setzen", V.Setzen("gruppe", KENNUNG, "blinkDauer", 20), true)
    pruefe("8 die Blinktiefe lässt sich nicht setzen", V.Setzen("gruppe", KENNUNG, "blinkTiefe", 100), true)
    Kampf.Nachholen()
    local ak = Aurenknopf(S, KENNUNG, "entfernbar")
    local liste = ak and ak._gezeigtAnim or {}
    wahr("8 nach dem Stellen keine Animation am Knopf", #liste >= 1)
    for i, g in ipairs(liste) do
        local a = g._anims[1] or {}
        pruefe("8 Gruppe " .. i .. ": Dauer 20 sind nicht 1,0 s je Richtung -- der Knopf "
            .. "wurde nicht neu gebaut oder das Feld nicht gelesen", a._dauer, 1.0)
        pruefe("8 Gruppe " .. i .. ": Tiefe 100 geht nicht bis 0", a._nach, 0)
    end
    -- Die Grenzen: was außerhalb liegt, wird geklemmt, nicht geglaubt.
    local bis, dauer = M.BlinkMasse({blinkDauer = 999, blinkTiefe = 0})
    pruefe("8 eine Dauer über 30 wird nicht geklemmt", dauer, 1.5)
    pruefe("8 eine Tiefe unter 10 wird nicht geklemmt", bis, 0.9)
    bis, dauer = M.BlinkMasse({blinkDauer = 0, blinkTiefe = 500})
    pruefe("8 eine Dauer unter 2 wird nicht geklemmt", dauer, 0.1)
    pruefe("8 eine Tiefe über 100 wird nicht geklemmt", bis, 0)
    bis, dauer = M.BlinkMasse({})
    pruefe("8 ohne Felder nicht die Vorgabe (Tiefe)", bis, 0.15)
    pruefe("8 ohne Felder nicht die Vorgabe (Dauer)", dauer, 0.45)
    pruefe("8 die Vorgabe im neuen Eintrag (Dauer)", V.NeuerEintrag("v8").blinkDauer, 9)
    pruefe("8 die Vorgabe im neuen Eintrag (Tiefe)", V.NeuerEintrag("v8").blinkTiefe, 85)
    V.Setzen("gruppe", KENNUNG, "blinkDauer", 9)
    V.Setzen("gruppe", KENNUNG, "blinkTiefe", 85)
    Kampf.Nachholen()
    local f = assert(io.open(WURZEL .. "/Oberflaeche/Designer.lua", "rb"))
    local t = f:read("*a") f:close()
    wahr("8 der Regler Blinkdauer steht nicht im Designer",
        t:find('ZahlRegler(rechtsFach, "Blinkdauer", "blinkDauer"', 1, true) ~= nil)
    wahr("8 der Regler Blinktiefe steht nicht im Designer",
        t:find('ZahlRegler(rechtsFach, "Blinktiefe", "blinkTiefe"', 1, true) ~= nil)
end

-- 4. Nur am Platz "Entfernbar".
do
    local e = V.Finden("gruppe", "aurendebuffs")
    if type(e) == "table" then
        V.Setzen("gruppe", "aurendebuffs", "blinken", true)
        Kampf.Nachholen()
        local ak = Aurenknopf(S, "aurendebuffs", "debuffs")
        wahr("4 kein Aurenknopf der Debuffs -- der Abschnitt prüfte nichts", type(ak) == "table")
        if ak then
            pruefe("4 ein Debuff-Knopf blinkt", #(ak._gezeigtAnim or {}), 0)
        end
        V.Setzen("gruppe", "aurendebuffs", "blinken", false)
        Kampf.Nachholen()
    else
        melde("4 kein Eintrag aurendebuffs -- der Abschnitt prüfte nichts")
    end
end

-- 5. Wieder aus.
V.Setzen("gruppe", KENNUNG, "blinken", false)
Kampf.Nachholen()
do
    local ak = Aurenknopf(S, KENNUNG, "entfernbar")
    if ak then pruefe("5 abgehakt und die Animation hängt noch", #(ak._gezeigtAnim or {}), 0) end
end

-- 6. Ein Client ohne die Schnittstelle.
do
    local S6 = Welt({ohneAurenAnimation = true})
    local V6 = S6.kern.vorlage
    V6.Setzen("gruppe", KENNUNG, "blinken", true)
    S6.kern.kampf.Nachholen()
    local ak = Aurenknopf(S6, KENNUNG, "entfernbar")
    wahr("6 kein Aurenknopf", type(ak) == "table")
    if ak then
        pruefe("6 ohne die Schnittstelle bricht die Ausstattung ab ("
            .. tostring(ak._ausstattungsfehler) .. ")", ak._ausgestattet, true)
    end
end

print("---- blinken_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
