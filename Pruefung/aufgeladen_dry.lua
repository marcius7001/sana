--[==[
Trockenlauf 0.168.33: aufgeladene Zauber am Zauberbalken.

Ein Rufer hält die Taste, der Balken FUELLT sich (ein Kanal leert
sich), und wo die nächste Stufe beginnt, sitzt eine Marke.

  1. Die drei Ereignisse sind angemeldet.
  2. UNIT_SPELLCAST_EMPOWER_START: der Balken läuft, mit dem
     Dauerobjekt für aufgeladene Zauber (samt Haltezeit).
  3. Die Marken: so viele wie Stufen, an den Grenzen der Stufen --
     als Wert eines Lineals, dessen Maximum die Summe ist.
  4. Ein gewöhnlicher Kanal danach: keine Marke, das Kanal-Objekt.
  5. UNIT_SPELLCAST_EMPOWER_STOP: der Balken endet, die Marken sind aus.
  6. Die Anteile sind nicht zu rechnen: der Balken läuft, ohne Marken.
  7. Ein Client ohne die Funktionen: der Balken läuft wie ein Kanal
     -- aber gefüllt, nicht geleert.
  8. Ohne Dauerobjekte (der alte Weg): gefüllt, nicht geleert.
]==]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.AusToc(WURZEL, TOC)
local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll)) end
end
local function wahr(t, ist) if not ist then melde(t) end end

-- UnitChannelInfo: 1 Name, 3 Symbol, 4 Anfang, 5 Ende, 7 nicht
-- unterbrechbar, 8 Kennung, 9 aufgeladen, 10 Zahl der Stufen
-- (UnitDocumentation.lua:882-891).
local function Kanal(name, stufen)
    return {name, name, "Interface\\Icons\\Probe", 100000, 103000,
        false, false, 12345, stufen > 0, stufen}
end

local function Welt(zusatz)
    local w = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        name = "Rufer", klasse = "EVOKER", kraftTyp = 0, kraftToken = "MANA",
        zeiger = {0, 0}, keineVorlagen = KARG, zeit = 100}
    for k, v in pairs(zusatz or {}) do w[k] = v end
    local S = Stube.Laden(WURZEL, DATEIEN, w)
    for _, f in ipairs(w.rahmen or {}) do
        if f._ereignisse and f._skripte and f._skripte.OnEvent then
            for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
                if f._ereignisse[e] then pcall(f._skripte.OnEvent, f, e) end
            end
        end
    end
    local M = S.module.faehigkeiten
    S.kern.vorlage.Hinzufuegen("gruppe", {art = "faehigkeiten",
        kennung = "probebalken", quelle = "faehigkeiten",
        anker = "BOTTOMLEFT", x = 0, y = 0, breite = 0, hoehe = 14, ebene = "ueber"})
    S.kern.kampf.Nachholen()
    local knopf = S.rahmen.gruppe.knoepfe[1]
    local b = knopf and M.balken[knopf] and M.balken[knopf]["probebalken"]
    local einheit = knopf and knopf.zustand.charakter
    -- Einmal ticken: der Balken meldet sich für seine Einheit an.
    if b and b._skripte.OnUpdate then b._skripte.OnUpdate(b, 0.016) end
    local function Feuern(e)
        local ok, wie = pcall(b._skripte.OnEvent, b, e, einheit)
        if not ok then melde(e .. " wirft: " .. tostring(wie)) end
    end
    return S, w, M, b, einheit, Feuern
end

local function Gezeigt(b)
    local n = 0
    for _, m in ipairs(b.marken or {}) do
        if m.strich._alpha == 1 then n = n + 1 end
    end
    return n
end

local S, welt, M, b, einheit, Feuern = Welt()
wahr("0 kein Balken -- der Lauf prüfte nichts", b ~= nil and type(einheit) == "string")

if b then
    -- 1. Angemeldet.
    for _, e in ipairs({"UNIT_SPELLCAST_EMPOWER_START", "UNIT_SPELLCAST_EMPOWER_UPDATE",
        "UNIT_SPELLCAST_EMPOWER_STOP"}) do
        local da = false
        for _, x in ipairs(M.Gueltige()) do if x == e then da = true end end
        wahr("1 " .. e .. " fehlt in der Ereignisliste", da)
        wahr("1 der Balken hört nicht auf " .. e, b._ereignisse and b._ereignisse[e])
    end

    -- 2. Der aufgeladene Zauber beginnt.
    welt.kanalisiert = {[einheit] = Kanal("Feueratem", 3)}
    -- Drei Stufen zu je 1 und 1 Haltezeit: Grenzen bei 1, 2, 3 von 4.
    welt.aufgeladen = {[einheit] = {1, 1, 1, 1}}
    Feuern("UNIT_SPELLCAST_EMPOWER_START")
    wahr("2 kein Lauf", b.lauf ~= nil)
    if b.lauf then
        pruefe("2 nicht als aufgeladen erkannt", b.lauf.aufgeladen, true)
        pruefe("2 nicht das Dauerobjekt für aufgeladene Zauber", b.lauf.dauer, welt.aufDauer)
        pruefe("2 die Haltezeit wurde nicht mitverlangt", welt.aufMitHalten, true)
        pruefe("2 der Balken bekam ein anderes Objekt", b.leiste._timer, welt.aufDauer)
        pruefe("2 der Balken leert sich", b.leiste:GetReverseFill(), false)
        pruefe("2 der Name", b.name._text, "Feueratem")
    end

    -- 3. Die Marken.
    pruefe("3 Zahl der Marken", Gezeigt(b), 3)
    for i = 1, 3 do
        local m = b.marken and b.marken[i]
        wahr("3 Marke " .. i .. " fehlt", m ~= nil)
        if m then
            pruefe("3 Marke " .. i .. ": Wert des Lineals", m.lineal._wert, i)
            pruefe("3 Marke " .. i .. ": Maximum des Lineals", m.lineal._max, 4)
            pruefe("3 Marke " .. i .. " hängt nicht am Lineal",
                m.strich._punkte and m.strich._punkte[1] and m.strich._punkte[1][2],
                m.lineal:GetStatusBarTexture())
        end
    end
    -- Ein anderer Massstab (0..100) gibt dieselbe Lage.
    welt.aufgeladen = {[einheit] = {20, 30, 50}}
    welt.kanalisiert = {[einheit] = Kanal("Geistblüte", 2)}
    Feuern("UNIT_SPELLCAST_EMPOWER_UPDATE")
    pruefe("3 nach dem Update: Zahl der Marken", Gezeigt(b), 2)
    if b.marken and b.marken[2] then
        pruefe("3 zweite Grenze", b.marken[2].lineal._wert, 50)
        pruefe("3 Maximum", b.marken[2].lineal._max, 100)
        pruefe("3 die dritte Marke steht noch", b.marken[3] and b.marken[3].strich._alpha, 0)
    end

    -- 5. Er endet.
    welt.kanalisiert, welt.aufgeladen = nil, nil
    Feuern("UNIT_SPELLCAST_EMPOWER_STOP")
    pruefe("5 der Lauf steht noch", b.lauf, nil)
    pruefe("5 es stehen noch Marken", Gezeigt(b), 0)

    -- 4. Ein gewöhnlicher Kanal.
    welt.kanalisiert = {[einheit] = Kanal("Gedankenschinden", 0)}
    Feuern("UNIT_SPELLCAST_CHANNEL_START")
    wahr("4 kein Lauf", b.lauf ~= nil)
    if b.lauf then
        pruefe("4 ein Kanal gilt als aufgeladen", b.lauf.aufgeladen, false)
        wahr("4 ein Kanal bekam das Objekt für aufgeladene Zauber", b.lauf.dauer ~= welt.aufDauer)
    end
    pruefe("4 ein Kanal trägt Marken", Gezeigt(b), 0)
    welt.kanalisiert = nil
    Feuern("UNIT_SPELLCAST_CHANNEL_STOP")

    -- 6. Die Anteile sind nicht zu rechnen.
    welt.kanalisiert = {[einheit] = Kanal("Feueratem", 3)}
    welt.aufgeladen = {[einheit] = {1, 1, 1, 1}}
    welt.anteileGeheim = true
    Feuern("UNIT_SPELLCAST_EMPOWER_START")
    wahr("6 mit geheimen Anteilen läuft der Balken nicht", b.lauf ~= nil and b.lauf.aufgeladen == true)
    pruefe("6 mit geheimen Anteilen stehen Marken", Gezeigt(b), 0)
    welt.anteileGeheim = nil
    welt.kanalisiert, welt.aufgeladen = nil, nil
    Feuern("UNIT_SPELLCAST_EMPOWER_STOP")
    pruefe("0 es wurde geworfen", S.kern.kampf.geworfen or 0, 0)
end

-- 7. Ein Client ohne die Funktionen.
do
    local S7, w7, M7, b7, e7, Feuern7 = Welt({ohneAufgeladen = true})
    if b7 then
        w7.kanalisiert = {[e7] = Kanal("Feueratem", 3)}
        Feuern7("UNIT_SPELLCAST_EMPOWER_START")
        wahr("7 ohne die Funktionen läuft der Balken nicht", b7.lauf ~= nil)
        pruefe("7 ohne die Funktionen stehen Marken", Gezeigt(b7), 0)
        pruefe("7 es wurde geworfen", S7.kern.kampf.geworfen or 0, 0)
    end
end

-- 8. Der alte Weg, ohne Dauerobjekte.
do
    local S8, w8, M8, b8, e8, Feuern8 = Welt({timerWirft = true, ohneAufgeladen = true})
    if b8 then
        w8.kanalisiert = {[e8] = Kanal("Feueratem", 3)}
        Feuern8("UNIT_SPELLCAST_EMPOWER_START")
        wahr("8 kein Lauf", b8.lauf ~= nil)
        if b8.lauf then
            pruefe("8 der Client führt den Balken doch selbst", b8.lauf.engine, false)
            pruefe("8 der aufgeladene Zauber leert sich", b8.leiste:GetReverseFill(), false)
        end
        w8.kanalisiert = {[e8] = Kanal("Gedankenschinden", 0)}
        Feuern8("UNIT_SPELLCAST_CHANNEL_START")
        if b8.lauf then
            pruefe("8 ein gewöhnlicher Kanal füllt sich", b8.leiste:GetReverseFill(), true)
        end
    end
end

print("---- aufgeladen_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
