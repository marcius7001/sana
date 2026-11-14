--[==[
Trockenlauf 0.112.0: Titelleisten und echte Schlachtzugsgruppen
(Rahmen/Gruppe.lua, NachGruppen und AuslegenMitTiteln).

  1. Aus: alles wie bisher -- Reihenfolge der Nummern, keine Blöcke,
     kein Titel.
  2. An im Schlachtzug: nach der ECHTEN Gruppe geordnet, ein Block je
     Gruppe, leere übersprungen, Titel "Gruppe N" mit der echten Nummer.
  3. Das Raster: senkrecht Spalten nebeneinander, waagerecht Zeilen
     untereinander, der Titel jeweils darüber; der Halter umschliesst es.
  4. Ein Gruppenwechsel ordnet neu -- im Kampf erst danach.
  5. Die Vorschau ohne Schlachtzug: Blöcke zu fünf ab sechs Plätzen.
  6. Wieder aus: Titel weg, altes Raster.

Umgebungsvariablen: SANA, TOC, KARG.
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

local welt = {
    print = function() end, gruppe = 12, schlachtzug = true,
    leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER",
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
-- Wer in welcher Gruppe steht: 1,2 -> Gruppe 3; 3..7 -> Gruppe 1;
-- 8,9 -> Gruppe 5; 10,11,12 -> Gruppe 3. Gruppe 2 und 4 sind leer.
local GRUPPE = {3, 3, 1, 1, 1, 1, 1, 5, 5, 3, 3, 3}
u.GetRaidRosterInfo = function(i) return "N" .. i, 0, GRUPPE[i] end
local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, ereignis, ...)
        end
    end
end
Feuern("PLAYER_LOGIN"); Feuern("PLAYER_ENTERING_WORLD")
local G, Kampf, Sp = S.rahmen.gruppe, S.kern.kampf, S.kern.speicher
Kampf.Nachholen()

local function Token(i) return G.knoepfe[i] and G.knoepfe[i].zustand.charakter end
local function Folge()
    local t = {}
    for i = 1, #G.knoepfe do if Token(i) then t[#t + 1] = (Token(i):gsub("raid", "")) end end
    return table.concat(t, " ")
end
local function Lage(i)
    local _, _, _, x, y = G.knoepfe[i]:GetPoint(1)
    return x, y
end
local function Nah(a, b) return math.abs((a or 1e9) - b) < 1.5 end

-------------------------------------------------
-- 1. Aus
-------------------------------------------------
pruefe("1 Vorgabe", G.TitelAn(), false)
pruefe("1 aus: nicht die Reihenfolge der Nummern", Folge(),
    "1 2 3 4 5 6 7 8 9 10 11 12")
pruefe("1 aus: es gibt Blöcke", G.Bloecke(), nil)
pruefe("1 aus: es gibt Titel", #G.titel, 0)

-------------------------------------------------
-- 2. An
-------------------------------------------------
pruefe("2 lässt sich nicht stellen", G.TitelStellen(true), true)
Kampf.Nachholen()
pruefe("2 NICHT NACH DER ECHTEN GRUPPE GEORDNET", Folge(),
    "3 4 5 6 7 1 2 10 11 12 8 9")
local b = G.Bloecke()
wahr("2 keine Blöcke", type(b) == "table")
if type(b) == "table" then
    pruefe("2 nicht drei Blöcke (leere Gruppen übersprungen)", #b, 3)
    local soll = {{1, 1, 5}, {3, 6, 10}, {5, 11, 12}}
    for i, s in ipairs(soll) do
        local e = b[i] or {}
        pruefe("2 Block " .. i .. ": Nummer", e.nr, s[1])
        pruefe("2 Block " .. i .. ": von", e.von, s[2])
        pruefe("2 Block " .. i .. ": bis", e.bis, s[3])
    end
    for i, nr in ipairs({1, 3, 5}) do
        local t = G.titel[i]
        wahr("2 Titel " .. i .. " fehlt", t ~= nil and t:IsShown())
        pruefe("2 Titel " .. i .. ": Text", t and t:GetText(), "Gruppe " .. nr)
    end
end

-------------------------------------------------
-- 3. Das Raster
-------------------------------------------------
do
    local e = G.Einstellung()
    local breite, hoehe = G.Masse()
    local ax, ay, TH = e.abstandX, e.abstandY, G.TITEL_HOEHE
    -- Waagerecht (Vorgabe): Zeilen untereinander, Titel darüber.
    e.senkrecht = false
    G.AuslegenJetzt()
    local x, y = Lage(1)
    wahr("3 waagerecht: Platz 1 steht nicht unter dem ersten Titel",
        Nah(x, 0) and Nah(y, -TH))
    x, y = Lage(2)
    wahr("3 waagerecht: Platz 2 steht nicht rechts daneben",
        Nah(x, breite + ax) and Nah(y, -TH))
    x, y = Lage(6)
    wahr("3 waagerecht: Block 2 beginnt keine neue Zeile ("
        .. tostring(x) .. "," .. tostring(y) .. ")",
        Nah(x, 0) and Nah(y, -(hoehe + ay + TH) - TH))
    local _, _, _, tx, ty = G.titel[2]:GetPoint(1)
    wahr("3 waagerecht: Titel 2 steht nicht über Block 2",
        Nah(tx, 0) and Nah(ty, -(hoehe + ay + TH)))
    wahr("3 waagerecht: der Halter ist nicht fünf breit",
        Nah(G.Halter():GetWidth(), 5 * breite + 4 * ax))
    wahr("3 waagerecht: der Halter ist nicht drei Zeilen mit Titel hoch",
        Nah(G.Halter():GetHeight(), 3 * (hoehe + TH) + 2 * ay))
    -- Senkrecht: Spalten nebeneinander.
    e.senkrecht = true
    G.AuslegenJetzt()
    x, y = Lage(2)
    wahr("3 senkrecht: Platz 2 steht nicht unter Platz 1",
        Nah(x, 0) and Nah(y, -(TH + hoehe + ay)))
    x, y = Lage(6)
    wahr("3 senkrecht: Block 2 beginnt keine neue Spalte",
        Nah(x, breite + ax) and Nah(y, -TH))
    wahr("3 senkrecht: der Halter ist nicht drei Spalten breit",
        Nah(G.Halter():GetWidth(), 3 * breite + 2 * ax))
    wahr("3 senkrecht: der Halter ist nicht fünf mit Titel hoch",
        Nah(G.Halter():GetHeight(), TH + 5 * hoehe + 4 * ay))
    e.senkrecht = false
end

-------------------------------------------------
-- 4. Ein Wechsel der Gruppe
-------------------------------------------------
welt.kampf = true
GRUPPE[8] = 2                       -- raid8 wechselt von 5 nach 2
Feuern("GROUP_ROSTER_UPDATE")
pruefe("4 IM KAMPF WURDE UMGEORDNET", Folge(), "3 4 5 6 7 1 2 10 11 12 8 9")
welt.kampf = false
Feuern("PLAYER_REGEN_ENABLED"); Kampf.Nachholen()
pruefe("4 nach dem Kampf wurde nicht umgeordnet", Folge(),
    "3 4 5 6 7 8 1 2 10 11 12 9")
do
    local bb = G.Bloecke()
    pruefe("4 nicht vier Blöcke", #bb, 4)
    pruefe("4 der neue Block trägt nicht die 2", bb[2].nr, 2)
    pruefe("4 Titel 2 sagt nicht Gruppe 2", G.titel[2]:GetText(), "Gruppe 2")
end
-- Eine Gruppe, die sich nicht lesen lässt, steht am Ende.
GRUPPE[3] = nil
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("4 ohne lesbare Gruppe nicht am Ende", Token(12), "raid3")
GRUPPE[3] = 1
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()

-------------------------------------------------
-- 5. Die Vorschau ohne Schlachtzug
-------------------------------------------------
welt.schlachtzug = false; welt.gruppe = 0
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("5 allein gibt es Blöcke", G.Bloecke(), nil)
G.VorschauStellen(5); Kampf.Nachholen()
pruefe("5 fünf Plätze bekommen Titel", G.Bloecke(), nil)
wahr("5 bei fünf steht noch ein Titel", not (G.titel[1] and G.titel[1]:IsShown()))
G.VorschauStellen(12); Kampf.Nachholen()
do
    local bb = G.Bloecke()
    wahr("5 zwölf Plätze bekommen keine Blöcke", type(bb) == "table")
    if type(bb) == "table" then
        pruefe("5 nicht drei Blöcke", #bb, 3)
        pruefe("5 Block 3 hat nicht die Nummer 3", bb[3].nr, 3)
        pruefe("5 Block 3 beginnt nicht bei 11", bb[3].von, 11)
        pruefe("5 Block 3 endet nicht bei 12", bb[3].bis, 12)
    end
    pruefe("5 Titel 3", G.titel[3] and G.titel[3]:GetText(), "Gruppe 3")
end

-------------------------------------------------
-- 6. Wieder aus
-------------------------------------------------
G.TitelStellen(false); Kampf.Nachholen()
pruefe("6 aus: Blöcke bleiben", G.Bloecke(), nil)
for i = 1, #G.titel do
    wahr("6 Titel " .. i .. " steht noch", not G.titel[i]:IsShown())
end
do
    local e = G.Einstellung()
    local breite = G.Masse()
    local x, y = Lage(6)
    wahr("6 das alte Raster ist nicht zurück (je Block " .. tostring(e.jeBlock) .. ")",
        Nah(y, -(select(2, G.Masse()) + e.abstandY)) and Nah(x, 0))
end
G.VorschauStellen(0)

-- Englisch.
do
    local L = S.kern.sprache
    if type(L) == "table" and type(L.T) == "function" and L.Stellen then
        pcall(L.Stellen, "en")
    end
end

print("---- titel_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
