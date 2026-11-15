--[==[
Trockenlauf 0.116.1: die Buff-Listen des Designers kurz machen.

  1. AU.EigeneNamen liest die Namen aus dem Zauberbuch; ohne Buch nil.
  2. AU.BuffNamen(nurDauer, true) lässt nur Buffs, deren Name im Buch
     steht -- alle Ränge, auch wenn nur EIN Rang im Buch steht.
  3. Designer: der Klassenhaken ist am Anfang gesetzt, die Suche leer;
     die Suche findet Teilwörter ohne Rücksicht auf Groß und Klein und
     behandelt Sonderzeichen als Zeichen; alle drei Listen folgen.

Umgebungsvariablen: SANA, TOC, KARG, OHNEBUCH.
]==]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end

local VJ1, VJ2, NW, MAL, SEELE, GEIST = 774, 1058, 8936, 1126, 1243, 14752
local function Welt(mitBuch)
    return {print = function() end, gruppe = 0, leben = 70, lebenMax = 100,
        name = "Alda", klasse = "DRUID", kraftTyp = 0, kraftToken = "MANA",
        zeiger = {0, 0}, keineVorlagen = KARG, verbunden = true, rolle = "HEALER",
        zauberName = {[VJ1] = "Verjüngung", [VJ2] = "Verjüngung",
            [NW] = "Nachwachsen", [MAL] = "Mal der Wildnis",
            [SEELE] = "Machtwort: Seelenstärke", [GEIST] = "Göttlicher Willen (Rang 1)"},
        -- Im Buch steht von der Verjüngung NUR Rang 2.
        zauberbuch = mitBuch and {{name = "Wiederherstellung", eintraege = {
            {kennung = VJ2, name = "Verjüngung"},
            {kennung = NW, name = "Nachwachsen"},
            {kennung = MAL, name = "Mal der Wildnis"},
        }}} or nil,
        buffs = {player = {
            {spellId = VJ1, duration = 12, name = "Verjüngung"},
            {spellId = NW, duration = 21, name = "Nachwachsen"},
            {spellId = MAL, duration = 1800, name = "Mal der Wildnis"},
            {spellId = SEELE, duration = 1800, name = "Machtwort: Seelenstärke"},
            {spellId = GEIST, duration = 1800, name = "Göttlicher Willen (Rang 1)"},
        }}}
end
local function Laden(mitBuch)
    local welt = Welt(mitBuch)
    local S = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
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
    Feuern("UNIT_AURA", "player")
    return S
end
local function Text(l)
    local t = {}
    for i, x in ipairs(l) do t[i] = type(x) == "table" and x.wert or x end
    return table.concat(t, "|")
end

-- OHNE BUCH: nicht zu sagen, also nicht filtern.
do
    local S = Laden(false)
    local AU = S.module.auren
    if AU.Kann and AU.Kann() then
        pruefe("1 ohne Buch", AU.EigeneNamen(), nil)
        pruefe("2 ohne Buch bleibt die Liste ganz", #AU.BuffNamen(false, true), 5)
    end
end

local S = Laden(true)
local AU, V, I = S.module.auren, S.kern.vorlage, S.rahmen.indikator
if not (AU.Kann and AU.Kann()) then
    print("alles gut (keine Behälter)")
    os.exit(0)
end

do
    local m = AU.EigeneNamen()
    wahr("1 keine Namen aus dem Buch", type(m) == "table")
    if type(m) == "table" then
        pruefe("1 Verjüngung", m["Verjüngung"], true)
        pruefe("1 Seelenstärke ist fremd", m["Machtwort: Seelenstärke"], nil)
    end
    pruefe("2 alle", #AU.BuffNamen(false), 5)
    pruefe("2 nur die Klasse", Text(AU.BuffNamen(false, true)),
        "Mal der Wildnis|Nachwachsen|Verjüngung")
    pruefe("2 nur die Klasse, nur Dauerbuffs", Text(AU.BuffNamen(true, true)),
        "Mal der Wildnis")
end

do
    local F, D = S.oberflaeche.fenster, S.oberflaeche.designer
    pruefe("3 Designer öffnen", F.Oeffnen("designer"), true)
    local neu = D.AusKatalog("Buffs")
    wahr("3 Katalog legt nichts an", type(neu) == "table")
    if type(neu) == "table" then
        D.Waehlen(neu.kennung)
        pruefe("3 der Haken am Anfang", D.Unter.KlasseLesen(), true)
        pruefe("3 die Suche am Anfang", D.Unter.SucheLesen(), "")
        pruefe("3 Liste mit Haken", Text(D.Unter.Frei()),
            "Mal der Wildnis|Nachwachsen|Verjüngung")

        D.Unter.KlasseSetzen(false)
        pruefe("3 Liste ohne Haken", #D.Unter.Frei(), 5)

        D.Unter.SucheSetzen("  WILD ")
        pruefe("3 Teilwort, groß geschrieben", Text(D.Unter.Frei()), "Mal der Wildnis")
        D.Unter.SucheSetzen("(rang")
        pruefe("3 eine Klammer ist ein Zeichen", Text(D.Unter.Frei()),
            "Göttlicher Willen (Rang 1)")
        D.Unter.SucheSetzen("wort:")
        pruefe("3 ein Doppelpunkt auch", Text(D.Unter.Frei()), "Machtwort: Seelenstärke")
        D.Unter.SucheSetzen("gibtesnicht")
        pruefe("3 kein Treffer", #D.Unter.Frei(), 0)

        -- Beide zusammen, und ein schon belegter fällt weiter heraus.
        D.Unter.KlasseSetzen(true)
        D.Unter.SucheSetzen("n")
        pruefe("3 Haken und Suche", Text(D.Unter.Frei()),
            "Mal der Wildnis|Nachwachsen|Verjüngung")
        D.Unter.Dazu("Nachwachsen")
        pruefe("3 belegt fällt heraus", Text(D.Unter.Frei()),
            "Mal der Wildnis|Verjüngung")

        -- Die Blockliste und die Ausnahmen von "nur eigene" holen
        -- ihre Namen an DERSELBEN Stelle: im Quelltext nachgesehen,
        -- weil ihre Listen nur über das Bedienelement zu erreichen sind.
        local f = io.open(WURZEL .. "/Oberflaeche/Designer.lua")
        local quelle = f:read("*a")
        f:close()
        local _, mal = quelle:gsub("D%.Unter%.Namen%(nurDauer%)", "")
        -- Drei: die Erklärung der Funktion und ihre zwei Rufer.
        pruefe("3 zwei Stellen holen die gefilterten Namen", mal, 3)
        local _, roh = quelle:gsub("BuffNamen%(nurDauer%)", "")
        pruefe("3 eine Liste holt die Namen noch ungefiltert", roh, 0)
        D.Unter.SucheSetzen("")
    end
end

if fehler == 0 then print("alles gut") else print(fehler .. " Fehler") os.exit(1) end
