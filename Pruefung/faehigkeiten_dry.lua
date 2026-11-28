--[[
Trockenlauf 0.43.0: der Faehigkeitenbalken.

Die sechste Indikatorart, übernommen aus dem eigenen Vorgänger. Was
hier geprüft wird, ist genau das, was dort TEUER war:

  1. Die Art und die Quelle sind angemeldet, und die Quelle gilt GENAU
     für sie -- sonst bietet der Designer "Name der Charakter" an und
     der Balken zeigt still nichts.
  2. Ein Indikator am Knopf wird zu genau einem Balken.
  3. DIE MASSE SIND DIESELBEN wie im Vorschauabbild. Zwei Rechnungen
     liesen den Griff des Designers neben dem Balken liegen.
  4. Der Engine-Weg (SetTimerDuration) und seine ZWEI Rückfälle:
     ein Client ohne die Funktion, und einer, der sie hat und wirft.
  5. DIE FALLE MIT DEM GEHEIMEN WAHRHEITSWERT. Im Vorgänger hat
     "notInterruptible" einen Lua-Fehler ausgelöst, 65 Mal in einer
     Sitzung, und zwar NUR beim Kanalisieren -- beim Wirken wird
     info[7] gar nicht angefasst. Darum hier beide Wege.
  6. Ein laufender Zauber wird nicht neu aufgesetzt, solange er
     nachweislich derselbe ist -- sonst finge der Engine-Balken bei
     jeder Abfrage von vorn an.
  7. Welche Einheiten Ereignisse bekommen und welche abfragen müssen.
  8. Kein Show und kein Hide: der Balken hängt an einem geschützten
     Knopf, und dort ist beides im Kampf gesperrt.

Was dieser Lauf NICHT kann: Geheimwerte nachstellen, die wirklich
werfen. Die Stube macht issecretvalue(v) = (v == "GEHEIM"), und ein
Vergleich damit wirft in Lua 5.1 nicht. Geprüft wird also, dass die
Zweige nicht abbrechen und dass W.Lesbar davorsteht -- dass der Wert im
Spiel wirklich geheim ist, bleibt Sichtprüfung.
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
local function laeuft(t, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then melde(t .. " wirft: " .. tostring(err)) end
    return ok
end
local function nahe(t, ist, soll, luft)
    if type(ist) ~= "number" or type(soll) ~= "number" then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
        return
    end
    if math.abs(ist - soll) > (luft or 1) then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end

local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.AusToc(WURZEL, TOC)

-- Die zehn Werte von UnitCastingInfo. Platz 7 und 8 sind der Grund,
-- warum es diese Hilfe gibt: beim Wirken steht "nicht unterbrechbar"
-- an 8, beim Kanalisieren an 7 -- und der jeweils andere Platz trägt
-- etwas anderes.
local function Zug(name, anfang, ende, fest, kanal)
    local z = {name, name, "Interface\\Icons\\Probe", anfang, ende,
               false, nil, nil, 12345, false}
    if kanal then z[7] = fest else z[8] = fest end
    if kanal then z[8] = false else z[7] = "wurfID" end
    return z
end

local function NeueWelt(zusatz)
    local w = {print = function() end, gruppe = 5, leben = 70,
        lebenMax = 100, name = "Nolaf", klasse = "PRIEST",
        kraftTyp = 0, kraftToken = "MANA", zeiger = {0, 0},
        keineVorlagen = KARG}
    for k, v in pairs(zusatz or {}) do w[k] = v end
    local SN, uN = Stube.Laden(WURZEL, DATEIEN, w)
    for _, f in ipairs(w.rahmen or {}) do
        if f._ereignisse and f._skripte and f._skripte.OnEvent then
            for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
                if f._ereignisse[e] then
                    pcall(f._skripte.OnEvent, f, e)
                end
            end
        end
    end
    return SN, w, uN
end

local S, welt, u = NeueWelt()

local I = S.rahmen.indikator
local V = S.kern.vorlage
local K = S.rahmen.knopf
local M = S.module.faehigkeiten

-------------------------------------------------
-- 1. Angemeldet -- und zwar überall
-------------------------------------------------
wahr("1 Module/Faehigkeitenbalken.lua ist nicht geladen", M ~= nil)
if not M then
    print("---- faehigkeiten_dry: " .. (fehler + 1) .. " Fehler")
    os.exit(1)
end

local inArten = false
for _, a in ipairs(I.ARTEN) do if a == "faehigkeiten" then inArten = true end end
wahr("1 faehigkeiten nicht in I.ARTEN", inArten)

local artWerte
for _, f in ipairs(V.FELDER) do if f.name == "art" then artWerte = f.werte end end
local inFeldern = false
for _, w in ipairs(artWerte or {}) do
    if w == "faehigkeiten" then inFeldern = true end
end
wahr("1 faehigkeiten nicht in V.FELDER.art -- V.Setzen wiese sie ab",
    inFeldern)

-- I.ARTEN UND V.FELDER.art MUESSEN DASSELBE SAGEN. Zwei Listen, und
-- die eine wird beim Hinzufügen vergessen -- dann kennt der Designer
-- die Art, aber V.Setzen weist sie ab, und der Nutzer sieht einen
-- Auswahleintrag, der nichts tut.
pruefe("1 I.ARTEN und V.FELDER.art sind verschieden lang",
    #I.ARTEN, #(artWerte or {}))
for i, a in ipairs(I.ARTEN) do
    pruefe("1 Art " .. i .. " steht in den beiden Listen verschieden",
        (artWerte or {})[i], a)
end

wahr("1 die Quelle faehigkeiten ist nicht angemeldet",
    I.quellen and I.quellen["faehigkeiten"] ~= nil)
pruefe("1 Beispielwert fehlt", type(I.Beispiel("faehigkeiten")), "string")

-- GENAU DIESE ART und keine andere. Ohne die Gegenrichtung wäre die
-- Zeile auch wahr, wenn die Quelle für alles gaelte.
for _, art in ipairs(I.ARTEN) do
    pruefe("1 faehigkeiten/" .. art,
        I.QuelleTraegt("faehigkeiten", art), art == "faehigkeiten")
end
-- Und umgekehrt: ein fester Text hat in einem Balken nichts zu suchen.
pruefe("1 fest trägt den Balken", I.QuelleTraegt("fest", "faehigkeiten"),
    false)
pruefe("1 der Balken entsteht nicht in Rahmen/Indikator",
    I.NurVorschau("faehigkeiten"), true)

-- DAS MODUL IST ANGEMELDET. Ohne diese Zeile könnte alles Weitere
-- grün sein, während am echten Knopf nie etwas entsteht.
local modulDa = false
for _, m in ipairs(K.module) do
    if m.name == "faehigkeiten" then modulDa = true end
end
wahr("1 das Modul ist bei Rahmen/Knopf nicht angemeldet", modulDa)

-------------------------------------------------
-- 2. Ein Indikator wird zu einem Balken
-------------------------------------------------
local eintrag = V.Hinzufuegen("gruppe", {art = "faehigkeiten",
    kennung = "probebalken", quelle = "faehigkeiten",
    anker = "BOTTOMLEFT", x = 0, y = 0, breite = 0, hoehe = 14,
    ebene = "ueber"})
wahr("2 der Probebalken kam nicht in die Vorlage",
    type(eintrag) == "table")
S.kern.kampf.Nachholen()

local knopf = S.rahmen.gruppe.knoepfe[1]
wahr("2 kein Gruppenknopf", knopf ~= nil)

local function Balken()
    local satz = M.balken[knopf]
    if type(satz) ~= "table" then return nil end
    return satz["probebalken"]
end

wahr("2 kein Balken am Knopf", Balken() ~= nil)
pruefe("2 der Balken hängt nicht in knopf.teile",
    knopf.teile.faehigkeiten, M.balken[knopf])

local b = Balken()

-------------------------------------------------
-- 3. Die Maße kommen aus I.BalkenMasse
--
-- UND ZWAR DIESELBEN wie im Vorschauabbild. Geprüft wird nicht, dass
-- beide 100 breit sind -- das wäre auch wahr, wenn beide dieselbe
-- falsche Zahl hätten --, sondern dass der Balken am Knopf GENAU das
-- misst, was I.BalkenMasse für denselben Eintrag sagt.
-------------------------------------------------
if b and eintrag then
    local sollB, sollH = I.BalkenMasse(eintrag, knopf)
    nahe("3 die Breite des Balkens folgt nicht I.BalkenMasse",
        b:GetWidth(), sollB)
    nahe("3 die Höhe des Balkens folgt nicht I.BalkenMasse",
        b:GetHeight(), sollH)

    -- INSTRUMENTBELEG: Breite 0 heißt "so breit wie der Knopf".
    -- Ohne ihn sagt der Vergleich oben nichts -- zwei Nullen sind
    -- auch gleich.
    nahe("3 Breite 0 gibt nicht die Knopfbreite", sollB, knopf:GetWidth())
    pruefe("3 Höhe 14 wurde nicht übernommen", sollH, 14)

    -- UND HÖHE 0 IST NICHT DIE KNOPFHOEHE. Das ist der Unterschied
    -- zum Kasten, und er steht nur hier und in Rahmen/Indikator.
    local _, ohneHoehe = I.BalkenMasse({breite = 0, hoehe = 0}, knopf)
    pruefe("3 Höhe 0 gibt die Vorgabehoehe eines Balkens nicht",
        ohneHoehe, I.BALKEN_HOEHE)
    wahr("3 Hoehe 0 gibt die Knopfhoehe -- dann ist es kein Balken mehr",
        ohneHoehe ~= knopf:GetHeight())

    -- Das Symbol ist quadratisch und so hoch wie der Balken.
    nahe("3 das Symbol ist nicht quadratisch",
        b.symbol:GetWidth(), b.symbol:GetHeight())
    nahe("3 das Symbol ist nicht so hoch wie der Balken",
        b.symbol:GetHeight(), sollH)
end

-- DIE BALKENTEXTUR FOLGT DEM LEBENSBALKEN DES RAHMENS.
--
-- Der erste Versuch hat hier nur verglichen, ob M.Balkentextur
-- dasselbe liefert wie A.BALKEN_VORGABE -- und war damit GRUEN, auch
-- als der Rückfall durch einen festen Pfad ersetzt wurde: der Weg
-- über die Einstellung liefert in der Vorgabewelt genau denselben
-- Wert. Eine Behauptung, die zwei Wege nicht unterscheiden kann,
-- prüft keinen von beiden.
--
-- SEIT 0.54.0 LIEGT DIE TEXTUR EINE EBENE TIEFER: sie steht im
-- INDIKATOREINTRAG des Lebensbalkens, im Feld "wert". Den Schlüssel
-- aussehen.textur gibt es nicht mehr -- Kern/Speicher räumt ihn mit
-- ENTFALLEN_JE_SCHLUESSEL weg. Wer ihn hier weiter setzte, setzte ins
-- Leere; die Prüfung war darum nicht nur rot, sie hätte nach einer
-- bequemen Anpassung einen Wert verglichen, den niemand mehr liest.
--
-- Die Regel selbst ist unverändert: der Faehigkeitenbalken hat die
-- Textur nie besessen, er holt sie vom Lebensbalken desselben
-- Rahmens. Neu ist nur, dass es den gar nicht geben muss.
--
-- GEPRUEFT WIRD DARUM DREIERLEI EINZELN: dass die Textur aus dem
-- Eintrag gilt; dass ohne Eintrag die eine Vorgabe aus Kern/Aussehen
-- einspringt; und dass sie auch einspringt, wenn es Module/Leben
-- überhaupt nicht gibt.
do
    local EIGEN = "Interface\\Probe\\Streifen"

    -- UND DER ALTE SCHLUESSEL IST WIRKLICH WEG. Ohne diese Zeile
    -- wäre nicht zu sehen, ob die Textur aus dem Eintrag kommt oder
    -- nur zufällig dasselbe ist wie ein noch vorhandener Abschnitt.
    local aussehen = S.kern.speicher.Rahmenteil("gruppe", "aussehen")
    wahr("3 der Abschnitt aussehen fehlt", type(aussehen) == "table")
    pruefe("3 aussehen.textur steht noch im Abschnitt",
        aussehen and aussehen.textur, nil)

    local L = S.module.leben
    wahr("3 Module/Leben fehlt", type(L) == "table")

    local lebenEintrag = V.Hinzufuegen("gruppe", {art = "lebensbalken",
        kennung = "lebensbalken", quelle = "lebensbalken",
        anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
        ebene = "flaeche", wert = EIGEN})
    wahr("3 der Lebensbalken kam nicht in die Vorlage",
        type(lebenEintrag) == "table")
    S.kern.kampf.Nachholen()
    pruefe("3 die Balkentextur folgt nicht dem Lebensbalken des Rahmens",
        M.Balkentextur("gruppe"), EIGEN)

    -- UND SIE KOMMT WIRKLICH AM BALKEN AN, nicht nur aus der
    -- Funktion. Dazwischen liegt Geometrie, und ein vergessener
    -- Aufruf dort wäre oben nicht zu sehen.
    V.Setzen("gruppe", "probebalken", "hoehe", 15)
    S.kern.kampf.Nachholen()
    pruefe("3 der Balken trägt die eingestellte Textur nicht",
        b and b.leiste._balkenPfad, EIGEN)
    V.Setzen("gruppe", "probebalken", "hoehe", 14)
    S.kern.kampf.Nachholen()

    -- 3b (0.94.0) SENKRECHT: die Leiste füllt von unten, das Symbol
    -- sitzt unten und ist so breit wie der Balken.
    if b then
        pruefe("3b INSTRUMENT: die Leiste füllt schon senkrecht",
            b.leiste:GetOrientation(), "HORIZONTAL")
        pruefe("3b senkrecht lässt sich nicht setzen",
            V.Setzen("gruppe", "probebalken", "senkrecht", true), true)
        S.kern.kampf.Nachholen()
        pruefe("3b die Leiste füllt nicht senkrecht",
            b.leiste:GetOrientation(), "VERTICAL")
        local ps = b.symbol._punkte and b.symbol._punkte[1]
        pruefe("3b das Symbol sitzt nicht unten", ps and ps[1], "BOTTOMLEFT")
        wahr("3b das Symbol ist nicht so breit wie der Balken",
            math.abs(b.symbol:GetWidth() - b:GetWidth()) < 1)
        local pl = b.leiste._punkte and b.leiste._punkte[1]
        pruefe("3b die Leiste beginnt nicht über dem Symbol",
            pl and (pl[1] .. ">" .. tostring(pl[3])), "BOTTOMLEFT>TOPLEFT")
        V.Setzen("gruppe", "probebalken", "senkrecht", false)
        S.kern.kampf.Nachholen()
        pruefe("3b zurück füllt die Leiste nicht waagerecht",
            b.leiste:GetOrientation(), "HORIZONTAL")
        local ps2 = b.symbol._punkte and b.symbol._punkte[1]
        pruefe("3b zurück sitzt das Symbol nicht wieder oben links",
            ps2 and ps2[1], "TOPLEFT")
    end

    -- DIE EIGENE TEXTUR GEHT VOR (0.76.0, Feld "wert"), und sie geht
    -- durch A.BalkenStellen: eine kachelnde wird gekachelt. Genommen
    -- wird die erste kachelnde aus Sanas eigener Liste -- nicht
    -- abgeschrieben.
    do
        local kachel
        for _, e in ipairs(S.kern.aussehen.BALKEN_EIGENE or {}) do
            if e.kachelt and not kachel then kachel = e.wert end
        end
        wahr("3 keine kachelnde eigene Textur", type(kachel) == "string")
        pruefe("3 die eigene Textur ist nicht zu setzen",
            V.Setzen("gruppe", "probebalken", "wert", kachel), true)
        S.kern.kampf.Nachholen()
        pruefe("3 die eigene Textur des Balkens geht nicht vor",
            b and b.leiste._balkenPfad, kachel)
        local tex = b and b.leiste:GetStatusBarTexture()
        pruefe("3 die kachelnde Textur wird gestreckt",
            tex and tex._horizTile, true)
        -- LEER HEISST WIEDER: die des Lebensbalkens -- und glatt.
        V.Setzen("gruppe", "probebalken", "wert", "")
        S.kern.kampf.Nachholen()
        pruefe("3 ohne eigene Textur nicht die des Lebensbalkens",
            b and b.leiste._balkenPfad, EIGEN)
        pruefe("3 die Kachelung bleibt nach dem Wechsel stehen",
            tex and tex._horizTile, false)
    end

    -- OHNE EINTRAG DIE VORGABE. Dieser Zweig ist mit 0.54.0 neu: bis
    -- 0.53.0 war der Lebensbalken auf jedem Knopf, es gab also keinen
    -- Rahmen ohne ihn. Jetzt steht er nur im Katalog, und ein Spieler,
    -- der keinen legt, hat einen Faehigkeitenbalken ohne Vorbild.
    V.Entfernen("gruppe", "lebensbalken")
    S.kern.kampf.Nachholen()
    pruefe("3 ohne Lebensbalken gilt nicht die Vorgabe aus Kern/Aussehen",
        M.Balkentextur("gruppe"), S.kern.aussehen.BALKEN_VORGABE)
    -- Gegenrichtung: die beiden Pfade sind wirklich verschieden --
    -- sonst sagte der Vergleich oben nichts.
    wahr("3 EIGEN und die Vorgabe sind derselbe Pfad",
        EIGEN ~= S.kern.aussehen.BALKEN_VORGABE)

    -- UND DER RUECKFALL EINE EBENE HOEHER. Er greift NUR, wenn
    -- Module/Leben ganz fehlt.
    --
    -- GENAU DARAN IST DIE ERSTE FASSUNG DIESER PRUEFUNG GESCHEITERT:
    -- sie setzte die Einstellung auf nil und verglich -- und blieb
    -- grün, als der Rückfall durch einen festen Pfad ersetzt wurde.
    -- Der Zweig war nie betreten. Ein Rückfall, den kein Lauf
    -- erreicht, ist kein Rückfall, sondern toter Code.
    local merk = S.module.leben
    S.module.leben = nil
    pruefe("3 ohne Module/Leben gilt nicht die Vorgabe aus Kern/Aussehen",
        M.Balkentextur("gruppe"), S.kern.aussehen.BALKEN_VORGABE)
    S.module.leben = merk
end

-------------------------------------------------
-- 4. Ohne Zauber ist der Balken unsichtbar -- über Alpha
-------------------------------------------------
local function Alpha()
    return b and b.koerper and b.koerper._alpha
end

local function Tick(sekunden)
    if b and b._skripte and b._skripte.OnUpdate then
        b._skripte.OnUpdate(b, sekunden or 0.016)
    end
end

-- DER NORMALE WEG IST DAS EREIGNIS, nicht die Abfrage. Ein Tick mit
-- 0,016 Sekunden fängt gar nichts an: der Waechter sieht erst nach
-- einer Sekunde nach, und das ist Absicht -- er ist der Rückfall für
-- ein verlorenes Ereignis, nicht der Antrieb.
local function Ereignis(name, einheit, ziel)
    local b2 = ziel or b
    if b2 and b2._skripte and b2._skripte.OnEvent then
        return b2._skripte.OnEvent(b2, name, einheit or "player")
    end
end

Tick(0)
pruefe("4 ohne Zauber ist der Balken nicht ausgeblendet", Alpha(), 0)

-- KEIN HIDE. Der Balken hängt an einem geschützten Knopf; Hide
-- wäre im Kampf gesperrt, und gesperrt heißt nicht "wirft", sondern
-- "geschieht nicht". Ein pcall sieht davon nichts -- darum wird hier
-- gezählt statt gehofft.
if b and b.koerper then
    wahr("4 der Koerper wurde versteckt statt abgeblendet"
        .. " -- Hide ist im Kampf gesperrt und wirft dabei nicht",
        b.koerper._gezeigt ~= false)
end

-------------------------------------------------
-- 5. Ein laufender Zauber
-------------------------------------------------
welt.wirkt = {alle = Zug("Blitzheilung", 1000, 3500, false, false)}

-- ERST DER BELEG, DASS DER TICK ALLEIN NICHTS TUT. Ohne ihn sähe man
-- nicht, dass das Ereignis den Balken startet -- er könnte genauso
-- gut aus der Abfrage kommen, und dann wäre die ganze
-- Ereignisfuehrung ungeprueft.
Tick(0.016)
pruefe("5 ein kurzer Tick startet den Balken -- dann laeuft er doch"
    .. " über die Abfrage", Alpha(), 0)

Ereignis("UNIT_SPELLCAST_START", "player")

pruefe("5 der Balken wurde bei einem Zauber nicht eingeblendet",
    Alpha(), 1)
pruefe("5 der Name des Zaubers steht nicht da", b.name._text,
    "Blitzheilung")
pruefe("5 das Symbol wurde nicht gesetzt", b.symbol._textur,
    "Interface\\Icons\\Probe")

-- DER ENGINE-WEG. Die Welt gibt ein Dauer-Objekt, also muss der
-- Client den Balken führen -- und Lua darf dann KEINEN Wert setzen.
pruefe("5 SetTimerDuration wurde nicht gerufen", b.leiste._timerRufe, 1)
wahr("5 das Dauer-Objekt kam nicht an", b.leiste._timer ~= nil)

-- UND NICHT NEU AUFSETZEN, solange es derselbe Zauber ist. Ohne diese
-- Zeile fängt der Engine-Balken bei jeder Abfrage von vorn an -- der
-- Fehler, den f1.36.0 im Vorgänger gefunden hat.
Tick(2.0)
Tick(2.0)
pruefe("5 der laufende Zauber wurde neu aufgesetzt",
    b.leiste._timerRufe, 1)

-- Das Ende ist lesbar: die Laufzeit steht da.
wahr("5 die Laufzeit steht nicht da",
    type(b.zeit._text) == "string" and b.zeit._text ~= "")

-- UND DER WAECHTER. Er ist der Rückfall für ein verlorenes
-- Ereignis: nach einer Sekunde sieht er nach und beendet, was nicht
-- mehr läuft. Hier wird KEIN Ereignis gefeuert -- genau das ist der
-- Fall, den er abfangen soll.
welt.wirkt = nil
Tick(2.0)
pruefe("5 der Waechter beendet den Balken nicht", Alpha(), 0)

-------------------------------------------------
-- 6. DIE FALLE MIT DEM GEHEIMEN WAHRHEITSWERT
--
-- "nicht unterbrechbar" steht beim Wirken an 8, beim Kanalisieren an
-- 7. Das Kurzschreiben "kanal and info[7] or info[8]" wertet info[7]
-- als Wahrheitswert aus -- und der kann geheim sein, dann wirft es.
-- Getroffen hat das im Vorgänger NUR das Kanalisieren.
--
-- BEIDE WEGE, und zwar ausdrücklich: ein Lauf, der nur das Wirken
-- prüft, war im Vorgänger grün, während im Spiel 65 Fehler je Sitzung
-- im Speicher standen.
-------------------------------------------------
pruefe("6 die Kurzschreibweise steht noch im Code",
    (function()
        local f = io.open(WURZEL .. "/Module/Faehigkeitenbalken.lua")
        local t = f:read("*a") f:close()
        -- Ohne die Kommentare: dort steht sie als Warnung.
        local ohne = t:gsub("%-%-[^\n]*", "")
        return ohne:find("kanal and info%[7%] or info%[8%]") ~= nil
    end)(), false)

welt.kanalisiert = {alle = Zug("Kanal", 1000, 3500, "GEHEIM", true)}
laeuft("6 ein Kanalzauber mit geheimem 'nicht unterbrechbar'",
    Ereignis, "UNIT_SPELLCAST_CHANNEL_START", "player")
pruefe("6 der Kanalzauber wird nicht gezeigt", Alpha(), 1)
welt.kanalisiert = nil
Tick(2.0)

welt.wirkt = {alle = Zug("Wirken", 1000, 3500, "GEHEIM", false)}
laeuft("6 ein Zauber mit geheimem 'nicht unterbrechbar'",
    Ereignis, "UNIT_SPELLCAST_START", "player")
pruefe("6 der Zauber wird nicht gezeigt", Alpha(), 1)
welt.wirkt = nil
Tick(2.0)

-- UND EIN GEHEIMES ENDE. Dann ist die Laufzeit nur über das
-- Dauer-Objekt zu haben.
welt.wirkt = {alle = Zug("Geheim", 1000, "GEHEIM", false, false)}
laeuft("6 ein Zauber mit geheimem Ende",
    Ereignis, "UNIT_SPELLCAST_START", "player")
pruefe("6 der Zauber mit geheimem Ende wird nicht gezeigt", Alpha(), 1)
welt.wirkt = nil
Tick(2.0)

-------------------------------------------------
-- 7. Welche Einheiten Ereignisse bekommen
-------------------------------------------------
pruefe("7 target fragt ab, statt zu lauschen",
    M.BrauchtAbfrage("target"), false)
pruefe("7 focus fragt ab, statt zu lauschen",
    M.BrauchtAbfrage("focus"), false)
pruefe("7 player fragt ab, statt zu lauschen",
    M.BrauchtAbfrage("player"), false)
pruefe("7 raid3 fragt ab, statt zu lauschen",
    M.BrauchtAbfrage("raid3"), false)
-- Zusammengesetzte Einheiten taugen nicht als Ereignisfilter:
-- RegisterUnitEvent nimmt sie an, aber es kommt nichts an.
pruefe("7 targettarget lauscht, statt abzufragen",
    M.BrauchtAbfrage("targettarget"), true)
pruefe("7 party1target lauscht, statt abzufragen",
    M.BrauchtAbfrage("party1target"), true)
pruefe("7 focustarget lauscht, statt abzufragen",
    M.BrauchtAbfrage("focustarget"), true)
pruefe("7 ohne Einheit", M.BrauchtAbfrage(nil), false)

-- Die acht Ereignisse sind angemeldet -- am BALKEN, gefiltert auf
-- seine Einheit. Ein gemeinsamer Lauscher bekäme sie für jede
-- Einheit in Sichtweite.
local angemeldet = 0
for _, e in ipairs(M.Gueltige()) do
    if b._ereignisse and b._ereignisse[e] then angemeldet = angemeldet + 1 end
end
pruefe("7 nicht alle gültigen Ereignisse sind angemeldet",
    angemeldet, #M.Gueltige())
wahr("7 gar keine Ereignisse", #M.Gueltige() > 0)

-------------------------------------------------
-- 8. Ein Client, der ein Ereignis nicht kennt
--
-- RegisterUnitEvent wirft bei einem unbekannten Ereignis. Gefragt
-- wird darum vorher -- und zwar Kern/Faehigkeiten, die eine Stelle,
-- die den Client befragt.
-------------------------------------------------
do
    local SN = NeueWelt({ungueltig = {
        ["UNIT_SPELLCAST_CHANNEL_UPDATE"] = true,
        ["UNIT_SPELLCAST_FAILED"] = true}})
    local MN = SN.module.faehigkeiten
    wahr("8 das Modul fehlt in der Nebenwelt", MN ~= nil)
    if MN then
        -- 11 Ereignisse seit 0.168.33 (drei für aufgeladene Zauber), zwei
        -- davon unbekannt.
        pruefe("8 die unbekannten Ereignisse wurden nicht ausgesiebt",
            #MN.Gueltige(), 9)
        for _, e in ipairs(MN.Gueltige()) do
            wahr("8 ein unbekanntes Ereignis blieb in der Liste: " .. e,
                e ~= "UNIT_SPELLCAST_CHANNEL_UPDATE"
                and e ~= "UNIT_SPELLCAST_FAILED")
        end
    end
end

-------------------------------------------------
-- 9. DIE ZWEI RUECKFAELLE OHNE ENGINE
--
-- Ein Client ohne SetTimerDuration, und einer, der sie hat und wirft.
-- Beide müssen auf die eigene Uhr zurueckfallen: Anfang und Ende als
-- Bereich, die Zeit als Wert.
-------------------------------------------------
local function BalkenIn(SN, wN)
    local VN = SN.kern.vorlage
    local e = VN.Hinzufuegen("gruppe", {art = "faehigkeiten",
        kennung = "probebalken", quelle = "faehigkeiten",
        anker = "BOTTOMLEFT", x = 0, y = 0, breite = 0, hoehe = 14})
    SN.kern.kampf.Nachholen()
    local kN = SN.rahmen.gruppe.knoepfe[1]
    local satz = SN.module.faehigkeiten.balken[kN]
    return satz and satz["probebalken"], e
end

do
    local SN, wN = NeueWelt({ohneMethode = {["SetTimerDuration"] = true}})
    local bN = BalkenIn(SN, wN)
    wahr("9 kein Balken in der Welt ohne SetTimerDuration", bN ~= nil)
    if bN then
        wN.wirkt = {alle = Zug("Ohne Engine", 1000, 3500, false, false)}
        -- Stube.welt muss auf diese Welt zeigen, sonst sieht
        -- ohneMethode die falsche.
        local vorher = Stube.welt
        Stube.welt = wN
        laeuft("9 der Rückfall wirft", Ereignis,
            "UNIT_SPELLCAST_START", "player", bN)
        Stube.welt = vorher
        pruefe("9 ohne SetTimerDuration wurde kein Bereich gesetzt",
            bN.leiste._min, 1000)
        pruefe("9 ohne SetTimerDuration wurde kein Ende gesetzt",
            bN.leiste._max, 3500)
        wahr("9 ohne SetTimerDuration wurde kein Wert gesetzt",
            type(bN.leiste._wert) == "number")
        -- RUECKWAERTS BEIM KANALISIEREN, vorwärts beim Wirken. Nur
        -- auf diesem Weg -- das Dauer-Objekt trägt seine Richtung
        -- selbst.
        pruefe("9 ein Wirken läuft rueckwaerts",
            bN.leiste._rueckwaerts, false)
        wN.wirkt = nil
        wN.kanalisiert = {alle = Zug("Kanal", 1000, 3500, false, true)}
        Stube.welt = wN
        Ereignis("UNIT_SPELLCAST_CHANNEL_START", "player", bN)
        Stube.welt = vorher
        pruefe("9 ein Kanalzauber läuft nicht rueckwaerts",
            bN.leiste._rueckwaerts, true)
    end
end

do
    local SN, wN = NeueWelt({timerWirft = true})
    local bN = BalkenIn(SN, wN)
    wahr("9b kein Balken in der Welt mit werfendem SetTimerDuration",
        bN ~= nil)
    if bN then
        wN.wirkt = {alle = Zug("Wirft", 1000, 3500, false, false)}
        local vorher = Stube.welt
        Stube.welt = wN
        laeuft("9b ein werfendes SetTimerDuration reisst den Balken mit",
            Ereignis, "UNIT_SPELLCAST_START", "player", bN)
        Stube.welt = vorher
        pruefe("9b nach dem Wurf wurde kein Bereich gesetzt",
            bN.leiste._min, 1000)
        pruefe("9b der Balken blieb unsichtbar",
            bN.koerper._alpha, 1)
    end
end

-------------------------------------------------
-- 10. Die Einstellungen wirken
-------------------------------------------------
do
    -- Laufzeit aus: die Zahl verschwindet, und zwar über Alpha.
    V.Setzen("gruppe", "probebalken", "laufzeit", false)
    S.kern.kampf.Nachholen()
    pruefe("10 'Laufzeit zeigen' aus lässt die Zahl stehen",
        b.zeit._alpha, 0)
    V.Setzen("gruppe", "probebalken", "laufzeit", true)
    S.kern.kampf.Nachholen()
    pruefe("10 'Laufzeit zeigen' an blendet die Zahl nicht ein",
        b.zeit._alpha, 1)

    -- Die vier Farben kommen aus den vier Feldern.
    V.Setzen("gruppe", "probebalken", "farbeText", {0.1, 0.2, 0.3, 1})
    S.kern.kampf.Nachholen()
    local f = b.name._textFarbe
    wahr("10 die Schriftfarbe kam nicht an", type(f) == "table")
    if type(f) == "table" then
        nahe("10 Schriftfarbe rot", f[1], 0.1, 0.01)
        nahe("10 Schriftfarbe grün", f[2], 0.2, 0.01)
        nahe("10 Schriftfarbe blau", f[3], 0.3, 0.01)
    end

    -- UNTERBRECHBARKEIT: ist sie an und trägt der Zug einen Wert,
    -- entscheidet der CLIENT über die Farbe
    -- (SetVertexColorFromBoolean) -- gelesen wird der Wert nie.
    V.Setzen("gruppe", "probebalken", "unterbrechbar", true)
    S.kern.kampf.Nachholen()
    local tex = b.leiste:GetStatusBarTexture()
    tex._vertexBool = nil
    welt.wirkt = {alle = Zug("Fest", 1000, 3500, "GEHEIM", false)}
    Ereignis("UNIT_SPELLCAST_START", "player")
    wahr("10 SetVertexColorFromBoolean wurde nicht gerufen"
        .. " -- dann liest irgendwer den geheimen Wert",
        tex._vertexBool ~= nil)

    -- AUS: dann wird einfach gefärbt.
    V.Setzen("gruppe", "probebalken", "unterbrechbar", false)
    S.kern.kampf.Nachholen()
    tex._vertexBool = nil
    welt.wirkt = nil
    Tick(2.0)
    welt.wirkt = {alle = Zug("Fest", 1000, 3500, "GEHEIM", false)}
    Ereignis("UNIT_SPELLCAST_START", "player")
    pruefe("10 'Unterbrechbarkeit' aus färbt trotzdem über den Wert",
        tex._vertexBool, nil)
    welt.wirkt = nil
    Tick(2.0)
    V.Setzen("gruppe", "probebalken", "unterbrechbar", true)
    S.kern.kampf.Nachholen()
end

-------------------------------------------------
-- 10b. DIE EINHEITENFARBE -- UND NUR AUF "WIRKEN" (0.55.0)
--
-- Seit 0.55.0 liest dieser Balken klassenfarbe und reaktionsfarbe,
-- über dieselbe Weiche I.BalkenFarbe wie Lebens- und
-- Ressourcenbalken. Bis 0.54.1 war das ausdrücklich AUSGESCHLOSSEN,
-- und die Begründung stand in designer_dry: ein Balken, der sich
-- nach der Klasse färbt, könnte nicht zugleich Wirken von
-- Kanalisieren unterscheiden.
--
-- DER EINWAND GILT WEITER, und genau darum ist dieser Abschnitt die
-- ZUSAGE, die den Umbau vertretbar macht: die Weiche trifft NUR die
-- Grundfarbe "Wirken". farbeKanal und farbeFest bleiben, was der
-- Nutzer eingestellt hat -- die drei Farben sind eine
-- Zustandsanzeige, die er im Kampf abliest, ohne den Namen zu
-- lesen. Faerbte die Einheitenfarbe alle drei, wäre aus drei
-- Zustaenden EIN Farbton geworden, und die Information, für die es
-- die drei Felder gibt, wäre weg.
--
-- UND DAS ALPHA BLEIBT DAS DER EINGESTELLTEN FARBE. I.BalkenFarbe
-- gibt bewusst nur drei Werte zurück (die Deckkraft steht im
-- Eintrag); ohne grund[4] wäre ein halbdurchsichtiger Balken mit
-- Haken plötzlich deckend. Gemessen wird darum mit einem Alpha, das
-- NICHT 1 ist -- sonst sagte die Zeile nichts.
--
-- ZWEI KNOEPFE: der erste zeigt eine Einheit MIT Klasse, der zweite
-- eine OHNE (ein NPC hat keine). Die Stube gibt welt.klasse für jede
-- Einheit heraus, darum wird UnitClassBase hier enger gestellt --
-- ohne das ist "ohne Klasse greift die Gesinnung" nicht
-- herstellbar. Die drei Gesinnungs-APIs stehen aus demselben Grund
-- hier wie in reaktion_dry und nicht in der Stube.
-------------------------------------------------
do
    local knopf2 = S.rahmen.gruppe.knoepfe[2]
    local tok1 = knopf.zustand and knopf.zustand.charakter
    local tok2 = knopf2 and knopf2.zustand and knopf2.zustand.charakter
    wahr("10b die zwei Knöpfe zeigen dieselbe Einheit -- dann sagt"
        .. " dieser Abschnitt nichts",
        type(tok1) == "string" and type(tok2) == "string" and tok1 ~= tok2)
    local b2 = (M.balken[knopf2] or {})["probebalken"]
    wahr("10b kein Balken am zweiten Knopf", b2 ~= nil)

    local NPC = {}
    if tok2 then NPC[tok2] = true end
    local echteKlasse = u.UnitClassBase
    u.UnitClassBase = function(einheit)
        if NPC[einheit] then return nil end      -- ein NPC hat keine Klasse
        return echteKlasse(einheit)
    end
    u.UnitSelectionColor = function()
        local f = welt.auswahlfarbe or {0.9, 0.9, 0.1, 1}
        return f[1], f[2], f[3], f[4]
    end
    u.UnitIsFriend = function() return welt.freund and true or false end
    u.UnitDetailedThreatSituation = function()
        if welt.keineBedrohung then return end
        return welt.tankt, welt.status, 100, 100, 1000
    end
    welt.freund = true
    welt.keineBedrohung = true
    welt.auswahlfarbe = {0.10, 0.80, 0.20, 1}        -- grün: freundlich

    local merkKlasse = welt.klasse
    welt.klasse = "SHAMAN"
    local kf = u.RAID_CLASS_COLORS and u.RAID_CLASS_COLORS["SHAMAN"]
    wahr("10b die Stube kennt die Klassenfarbe des Schamanen nicht",
        type(kf) == "table")

    -- DREI FARBEN MIT DREI VERSCHIEDENEN ALPHAS. Gleiche Alphas
    -- machten die Zeile "das Alpha bleibt" stumm.
    local WIRKEN = {0.10, 0.20, 0.80, 0.55}
    local KANAL  = {0.95, 0.25, 0.05, 0.40}
    local FEST   = {0.15, 0.95, 0.90, 0.30}

    local function Tick2(bb, s)
        if bb and bb._skripte and bb._skripte.OnUpdate then
            bb._skripte.OnUpdate(bb, s or 0.016)
        end
    end
    local function Ereignis2(bb, name, einheit)
        if bb and bb._skripte and bb._skripte.OnEvent then
            return bb._skripte.OnEvent(bb, name, einheit)
        end
    end
    -- Der Balken muss seine Einheit kennen, bevor sein OnEvent etwas
    -- annimmt (er filtert auf b.angemeldet). Ein Tick holt das nach.
    Tick2(b, 0.016)
    Tick2(b2, 0.016)
    pruefe("10b der erste Balken ist auf die falsche Einheit angemeldet",
        b.angemeldet, tok1)
    pruefe("10b der zweite Balken ist auf die falsche Einheit angemeldet",
        b2 and b2.angemeldet, tok2)

    local function Stellen()
        V.Setzen("gruppe", "probebalken", "farbe", WIRKEN)
        V.Setzen("gruppe", "probebalken", "farbeKanal", KANAL)
        V.Setzen("gruppe", "probebalken", "farbeFest", FEST)
        S.kern.kampf.Nachholen()
    end

    -- Jeden Zug frisch anfangen UND die Senke vorher leeren: ohne
    -- das Leeren misst der nächste Vergleich die Farbe des vorigen
    -- Zuges, sobald ein Zweig gar nicht mehr färbt.
    local function Zug2(bb, einheit, kanal, fest)
        welt.wirkt, welt.kanalisiert = nil, nil
        Tick2(bb, 2.0)
        local tex = bb and bb.leiste and bb.leiste:GetStatusBarTexture()
        if bb and bb.leiste then bb.leiste._balkenFarbe = nil end
        if tex then tex._vertexBool = nil end
        if kanal then
            welt.kanalisiert = {alle = Zug("Kanal", 1000, 3500, fest, true)}
            Ereignis2(bb, "UNIT_SPELLCAST_CHANNEL_START", einheit)
        else
            welt.wirkt = {alle = Zug("Wirken", 1000, 3500, fest, false)}
            Ereignis2(bb, "UNIT_SPELLCAST_START", einheit)
        end
    end

    local function Ist(t, bb, r, g, b3, a)
        local f = bb and bb.leiste and bb.leiste._balkenFarbe
        if type(f) ~= "table" then
            melde(t .. ": am Balken steht keine Farbe")
            return
        end
        if math.abs(f[1] - r) > 0.001 or math.abs(f[2] - g) > 0.001
            or math.abs(f[3] - b3) > 0.001
            or math.abs((f[4] or 1) - a) > 0.001 then
            melde(string.format("%s -> %.3f/%.3f/%.3f/%.3f,"
                .. " erwartet %.3f/%.3f/%.3f/%.3f", t,
                f[1], f[2], f[3], f[4] or 1, r, g, b3, a))
        end
    end

    -- DIE UNTERBRECHBARKEIT ERST AUS. Dann geht die Grundfarbe über
    -- SetStatusBarColor und ist als ganze Farbe samt Alpha
    -- ablesbar; der Weg über SetVertexColorFromBoolean kommt unten
    -- in e) dran, weil die Grundfarbe dort nur ein Argument ist.
    V.Setzen("gruppe", "probebalken", "unterbrechbar", false)
    V.Setzen("gruppe", "probebalken", "klassenfarbe", false)
    V.Setzen("gruppe", "probebalken", "reaktionsfarbe", false)
    Stellen()

    -- a) OHNE HAKEN: Wirken ist Wirken, Kanal ist Kanal.
    Zug2(b, tok1, false, false)
    Ist("10b a ohne Haken nicht die eingestellte Wirkfarbe", b,
        WIRKEN[1], WIRKEN[2], WIRKEN[3], WIRKEN[4])
    Zug2(b, tok1, true, false)
    Ist("10b a ohne Haken nicht die eingestellte Kanalfarbe", b,
        KANAL[1], KANAL[2], KANAL[3], KANAL[4])
    -- INSTRUMENTBELEG: die drei Farben und die Klassenfarbe sind
    -- wirklich vier. Ohne ihn sagt kein Vergleich unten etwas.
    if type(kf) == "table" then
        wahr("10b Wirkfarbe und Klassenfarbe sind nicht zu unterscheiden",
            math.abs(kf.r - WIRKEN[1]) > 0.05
            or math.abs(kf.g - WIRKEN[2]) > 0.05)
        wahr("10b Kanalfarbe und Klassenfarbe sind nicht zu unterscheiden",
            math.abs(kf.r - KANAL[1]) > 0.05
            or math.abs(kf.g - KANAL[2]) > 0.05)
    end

    -- b) KLASSENHAKEN, EINHEIT MIT KLASSE, WIRKEN: die Klassenfarbe
    -- kommt an -- UND DAS ALPHA IST DAS DER WIRKFARBE.
    V.Setzen("gruppe", "probebalken", "klassenfarbe", true)
    Stellen()
    Zug2(b, tok1, false, false)
    if type(kf) == "table" then
        Ist("10b b die Klassenfarbe kommt beim Wirken nicht an", b,
            kf.r, kf.g, kf.b, WIRKEN[4])
    end

    -- c) DIESELBE EINSTELLUNG, KANALISIEREN: farbeKanal BLEIBT.
    --
    -- DAS IST DIE ZUSAGE. Ein Balken, der hier die Klassenfarbe
    -- träge, machte aus Wirken und Kanalisieren einen Farbton --
    -- und designer_dry hätte mit seiner alten Begründung recht
    -- behalten.
    Zug2(b, tok1, true, false)
    Ist("10b c DIE KLASSENFARBE FAERBT AUCH DEN KANAL", b,
        KANAL[1], KANAL[2], KANAL[3], KANAL[4])

    -- d) KEINE KLASSE: der Klassenhaken allein tut nichts, der
    -- Reaktionshaken schon -- und auch er nur auf "Wirken".
    Zug2(b2, tok2, false, false)
    Ist("10b d ohne Klasse wird trotzdem klassenfarben gemalt", b2,
        WIRKEN[1], WIRKEN[2], WIRKEN[3], WIRKEN[4])

    V.Setzen("gruppe", "probebalken", "reaktionsfarbe", true)
    Stellen()
    Zug2(b2, tok2, false, false)
    Ist("10b d OHNE KLASSE GREIFT DIE REAKTIONSFARBE NICHT", b2,
        0.10, 0.80, 0.20, WIRKEN[4])
    Zug2(b2, tok2, true, false)
    Ist("10b d DIE REAKTIONSFARBE FAERBT AUCH DEN KANAL", b2,
        KANAL[1], KANAL[2], KANAL[3], KANAL[4])

    -- UND DIE KLASSE GEHT VOR: derselbe Eintrag, beide Haken, der
    -- Knopf MIT Klasse bleibt klassenfarben. Ein Durchgang, zwei
    -- Einheiten -- eine Reihenfolge, die man nicht herstellt, ist
    -- nicht geprüft.
    if type(kf) == "table" then
        Zug2(b, tok1, false, false)
        Ist("10b d MIT BEIDEN HAKEN GEWINNT DIE GESINNUNG", b,
            kf.r, kf.g, kf.b, WIRKEN[4])
    end

    -- e) DER WEG UEBER SetVertexColorFromBoolean. "Nicht
    -- unterbrechbar" kann geheim sein; dann entscheidet der Client,
    -- und die zwei Farben gehen als ColorMixin hinein -- farbeFest
    -- als WAHR-Farbe, die Grundfarbe als FALSCH-Farbe. Geprüft wird
    -- beides: dass die Grundfarbe eingefärbt ankommt UND dass
    -- farbeFest unberuehrt bleibt.
    V.Setzen("gruppe", "probebalken", "unterbrechbar", true)
    V.Setzen("gruppe", "probebalken", "reaktionsfarbe", false)
    Stellen()
    do
        Zug2(b, tok1, false, "GEHEIM")
        local tex = b.leiste:GetStatusBarTexture()
        local vb = tex and tex._vertexBool
        wahr("10b e SetVertexColorFromBoolean wurde nicht gerufen"
            .. " -- dann liest irgendwer den geheimen Wert", vb ~= nil)
        if vb then
            local fest, grund = vb[2], vb[3]
            wahr("10b e die zwei Farben kamen nicht als ColorMixin",
                type(fest) == "table" and type(grund) == "table")
            if type(fest) == "table" then
                nahe("10b e DIE EINHEITENFARBE FAERBT AUCH farbeFest (Rot)",
                    fest.r, FEST[1], 0.001)
                nahe("10b e DIE EINHEITENFARBE FAERBT AUCH farbeFest (Grün)",
                    fest.g, FEST[2], 0.001)
                nahe("10b e farbeFest verliert ihr Alpha",
                    fest.a, FEST[4], 0.001)
            end
            if type(grund) == "table" and type(kf) == "table" then
                nahe("10b e die Klassenfarbe erreicht die Grundfarbe"
                    .. " nicht (Rot)", grund.r, kf.r, 0.001)
                nahe("10b e die Klassenfarbe erreicht die Grundfarbe"
                    .. " nicht (Grün)", grund.g, kf.g, 0.001)
                nahe("10b e die Grundfarbe verliert ihr Alpha",
                    grund.a, WIRKEN[4], 0.001)
            end
            -- UND DIE GRUNDFARBE MUSS WEISS SEIN, damit die
            -- Scheitelfarbe des Clients multiplizieren kann.
            local w = b.leiste._balkenFarbe
            if type(w) == "table" then
                nahe("10b e die Leiste steht nicht auf Weiß", w[1], 1, 0.001)
            end
        end

        -- GEGENRICHTUNG: ohne Haken steht dort die eingestellte
        -- Wirkfarbe. Ohne diese Zeilen wäre oben auch grün, wenn
        -- die Grundfarbe aus irgendeiner festen Quelle käme.
        V.Setzen("gruppe", "probebalken", "klassenfarbe", false)
        Stellen()
        Zug2(b, tok1, false, "GEHEIM")
        local vb2 = b.leiste:GetStatusBarTexture()._vertexBool
        if vb2 and type(vb2[3]) == "table" then
            nahe("10b e ohne Haken ist die Grundfarbe nicht die"
                .. " eingestellte", vb2[3].r, WIRKEN[1], 0.001)
        else
            melde("10b e ohne Haken kam keine Grundfarbe an")
        end
    end

    -- UND DER WEG GEHT UEBER I.BalkenFarbe UND NICHT UEBER EINE
    -- ZWEITE ABSCHRIFT: die Weiche wird weggenommen, und dann steht
    -- die eingestellte Farbe da. Ohne diesen Riegel wäre jede Zeile
    -- oben auch grün, wenn diese Datei sich ihre eigene halbe
    -- Abschrift baute -- genau die hatte Module/Lebensbalken bis
    -- 0.54.1.
    do
        local echt = I.BalkenFarbe
        I.BalkenFarbe = function() return nil end
        V.Setzen("gruppe", "probebalken", "klassenfarbe", true)
        V.Setzen("gruppe", "probebalken", "unterbrechbar", false)
        Stellen()
        Zug2(b, tok1, false, false)
        Ist("10b DER BALKEN FAERBT AN I.BalkenFarbe VORBEI", b,
            WIRKEN[1], WIRKEN[2], WIRKEN[3], WIRKEN[4])
        I.BalkenFarbe = echt
    end

    -- Aufräumen: der Eintrag geht so weiter, wie Abschnitt 11 ihn
    -- erwartet (Unterbrechbarkeit an, keine Haken, kein Zauber).
    V.Setzen("gruppe", "probebalken", "klassenfarbe", false)
    V.Setzen("gruppe", "probebalken", "reaktionsfarbe", false)
    V.Setzen("gruppe", "probebalken", "unterbrechbar", true)
    S.kern.kampf.Nachholen()
    welt.wirkt, welt.kanalisiert = nil, nil
    Tick2(b, 2.0)
    Tick2(b2, 2.0)
    u.UnitClassBase = echteKlasse
    u.UnitSelectionColor = nil
    u.UnitIsFriend = nil
    u.UnitDetailedThreatSituation = nil
    welt.klasse = merkKlasse
    welt.auswahlfarbe = nil
end

-------------------------------------------------
-- 11. Der Indikator verschwindet
-------------------------------------------------
do
    V.Entfernen("gruppe", "probebalken")
    S.kern.kampf.Nachholen()
    K.Auffrischen(knopf, "indikatoren")
    S.kern.kampf.Nachholen()
    local satz = M.balken[knopf]
    pruefe("11 der Balken wurde nicht stillgelegt",
        satz and satz["probebalken"], nil)
    -- Stillgelegt, nicht gelöscht: WoW kann einen Rahmen nicht
    -- wegwerfen. Er darf aber nichts mehr tun.
    pruefe("11 der stillgelegte Balken läuft weiter",
        b._skripte.OnUpdate, nil)
    pruefe("11 der stillgelegte Balken bleibt sichtbar",
        b.koerper._alpha, 0)
end

-------------------------------------------------
-- 12. Das Abbild in der Designer-Vorschau
--
-- Am echten Knopf baut das Modul, in der Vorschau Rahmen/Indikator --
-- und die beiden müssen DIESELBEN Maße ergeben, sonst liegt der
-- Griff des Designers neben dem Balken.
-------------------------------------------------
do
    local halter = u.CreateFrame("Frame", nil, u.UIParent)
    S.kern.pixel.Groesse(halter, 120, 40)
    local e12 = {art = "faehigkeiten", kennung = "v_balken",
        quelle = "faehigkeiten", anker = "TOPLEFT", x = 0, y = 0,
        breite = 0, hoehe = 14, farbe = {1, 0.7, 0, 1}, an = true,
        ebene = "ueber"}
    local teil = I.Vorschau(halter, e12, halter, "gruppe")
    wahr("12 kein Abbild in der Vorschau", teil ~= nil)
    if teil then
        local sollB, sollH = I.BalkenMasse(e12, halter)
        nahe("12 das Abbild ist nicht so breit wie I.BalkenMasse sagt",
            teil.region:GetWidth(), sollB)
        nahe("12 das Abbild ist nicht so hoch wie I.BalkenMasse sagt",
            teil.region:GetHeight(), sollH)
        -- Symbolplatz und Füllung stehen da: ohne sie sähe das
        -- Abbild aus wie eine Fläche, und man könnte im Designer
        -- einen Balken nicht von einem Kasten unterscheiden.
        wahr("12 das Abbild hat keinen Symbolplatz", teil.symbol ~= nil)
        wahr("12 das Abbild hat keine Füllung", teil.fuellung ~= nil)
        if teil.symbol then
            nahe("12 der Symbolplatz ist nicht quadratisch",
                teil.symbol:GetWidth(), teil.symbol:GetHeight())
            -- UND ER WIRD GEZEIGT. "ist da" genügt nicht: ein Teil
            -- aus dem Vorrat bringt seine Flächen mit, und ein
            -- versteckter Symbolplatz wäre oben genauso wahr.
            pruefe("12 der Symbolplatz wird nicht gezeigt",
                teil.symbol._gezeigt, true)
        end
        -- Die Füllung trägt die Farbe des Eintrags -- das ist die
        -- Wirkfarbe, und im Designer soll man sie sehen.
        if teil.fuellung then
            local f = teil.fuellung._farbe
            wahr("12 die Füllung hat keine Farbe", type(f) == "table")
            if type(f) == "table" then
                nahe("12 die Füllung trägt nicht die Wirkfarbe",
                    f[2], 0.7, 0.01)
            end
            -- HIER BLEIBT "SCHMALER", anders als beim Lebens- und
            -- beim Ressourcenbalken, die 0.64.0 auf volle Füllung
            -- umgestellt hat: diese Art hat einen SYMBOLPLATZ links,
            -- und die Füllung fängt dahinter an. Voll heißt hier also
            -- "der ganze Rest", und der ist schmaler als der Balken.
            wahr("12 die Füllung ist breiter als der Balken",
                teil.fuellung:GetWidth() < sollB)
            pruefe("12 die Füllung wird nicht gezeigt",
                teil.fuellung._gezeigt, true)
        end

        -- 12b UND DIE KLASSENFARBE ERREICHT DIE VORSCHAU (0.64.0)
        --
        -- Gemeldet war es für den Lebensbalken ("mit den
        -- Einstellungen die dafür gesetzt wurden wie zum Beispiel
        -- Klassenfarbe usw."), aber diese Art hatte denselben
        -- Mangel: die eigene Farbe kam an -- die Zeilen darüber
        -- messen sie --, die Klassenfarbe nicht. Der Grund war, dass
        -- I.Fuellen bei einer angemeldeten Quelle abgibt und
        -- zurückkehrt, und angemeldet war hier ein leeres
        -- "function() end".
        --
        -- DER UNTERSCHIED MUSS ERST BEWIESEN WERDEN: wäre die
        -- Klassenfarbe zufällig die Wirkfarbe, wäre der Vergleich
        -- auch grün, wenn gar nichts geschähe.
        local kf = u.RAID_CLASS_COLORS
            and u.RAID_CLASS_COLORS[welt.klasse]
        wahr("12b die Stube kennt die Klassenfarbe von "
            .. tostring(welt.klasse) .. " nicht", type(kf) == "table")
        if type(kf) == "table" then
            wahr("12b Klassenfarbe und Wirkfarbe sind gleich"
                .. " -- der Vergleich beweist nichts",
                math.abs(kf.r - 1) + math.abs(kf.g - 0.7)
                + math.abs(kf.b - 0) > 0.1)
            local e12b = {art = "faehigkeiten", kennung = "v_klasse",
                quelle = "faehigkeiten", anker = "TOPLEFT", x = 0,
                y = 0, breite = 0, hoehe = 14, farbe = {1, 0.7, 0, 1},
                an = true, ebene = "ueber", klassenfarbe = true}
            local t12b = I.Vorschau(halter, e12b, halter, "gruppe")
            wahr("12b kein Abbild mit Haken", t12b ~= nil)
            if t12b and t12b.fuellung then
                local f = t12b.fuellung._farbe or {}
                nahe("12b DIE VORSCHAU NIMMT MIT HAKEN NICHT DIE"
                    .. " KLASSENFARBE (r)", f[1], kf.r, 0.01)
                nahe("12b DIE VORSCHAU NIMMT MIT HAKEN NICHT DIE"
                    .. " KLASSENFARBE (g)", f[2], kf.g, 0.01)
                nahe("12b DIE VORSCHAU NIMMT MIT HAKEN NICHT DIE"
                    .. " KLASSENFARBE (b)", f[3], kf.b, 0.01)
                I.Loesen(t12b)
            end
        end

        -- UND SIE GEHT IN DEN VORRAT ZURUECK. Ein Teil, das mit
        -- einem Symbolplatz unter einem Textindikator wieder
        -- auftaucht, sieht aus wie ein Fehler und ist einer.
        I.Loesen(teil)
        if teil.symbol then
            pruefe("12 der Symbolplatz bleibt nach dem Lösen stehen",
                teil.symbol._gezeigt, false)
        end
    end
end

-------------------------------------------------
-- 13. Der Bericht
-------------------------------------------------
do
    local z = M.Bericht("gruppe")
    wahr("13 der Bericht liefert keine Zeilen", type(z) == "table")
    wahr("13 der Bericht ist leer", type(z) == "table" and #z > 0)
end

print("---- faehigkeiten_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
