-- Trockenlauf: Knopf, Gruppe, Lebensbalken, Name, Klick-Zaubern.
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function wahr(t, ist) if not ist then melde(t) end end
local function pruefe(t, ist, soll)
    if ist ~= soll then melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll)) end
end
-- Maße rasten auf das Bildpunktgitter: ein genauer Vergleich wäre
-- rot, obwohl nichts falsch ist.
local function nahe(t, ist, soll, luft)
    if type(ist) ~= "number" or type(soll) ~= "number" then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
        return
    end
    if math.abs(ist - soll) > (luft or 1) then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function laeuft(t, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then melde(t .. " wirft: " .. tostring(err)) end
    return ok
end

local DATEIEN = {
    "Kern/Kennung.lua", "Kern/Faehigkeiten.lua", "Kern/Werte.lua",
    "Kern/Pixel.lua", "Kern/Aussehen.lua", "Kern/Deckkraft.lua", "Kern/Speicher.lua",
    "Kern/Verschieben.lua", "Kern/Kampf.lua",
    "Rahmen/Knopf.lua", "Rahmen/Gruppe.lua",
    "Kern/Vorlage.lua", "Rahmen/Indikator.lua",
    "Module/Lebensbalken.lua", "Module/Indikatoren.lua",
    "Klick/Klickzauber.lua",
}

local welt = {print = function() end, gruppe = 0, leben = 70, lebenMax = 100,
              name = "Nolaf"}
local S, u = Stube.Laden(WURZEL, DATEIEN, welt)

-------------------------------------------------
-- 1. Charakterliste
-------------------------------------------------
local G = S.rahmen.gruppe
local function Namen(t) return table.concat(t, ",") end

welt.gruppe, welt.schlachtzug = 0, false
pruefe("1 allein", Namen(G.Charaktere()), "player")

welt.gruppe = 5
pruefe("1 Gruppe zu fuenft", Namen(G.Charaktere()), "player,party1,party2,party3,party4")

welt.gruppe, welt.schlachtzug = 3, true
pruefe("1 Schlachtzug zu dritt", Namen(G.Charaktere()), "raid1,raid2,raid3")

-------------------------------------------------
-- 2. Aufbauen und Zuweisen
-------------------------------------------------
welt.gruppe, welt.schlachtzug = 5, false
G.Aufbauen()
pruefe("2 fünf Knöpfe", #G.knoepfe, 5)
-- Vorgabe: jeBlock = 5 und senkrecht -- die Gruppe steht als EINE
-- Spalte untereinander, nicht als Streifen nebeneinander.
do
    local _, _, _, x1, y1 = G.knoepfe[1]:GetPoint(1)
    local _, _, _, x2, y2 = G.knoepfe[2]:GetPoint(1)
    if not (x1 and x2 and y1 and y2) then
        melde("2 Knöpfe ohne Ankerpunkt")
    else
        if x1 ~= x2 then melde("2 zweiter Knopf steht daneben statt darunter") end
        if not (y2 < y1) then melde("2 zweiter Knopf steht nicht unter dem ersten") end
    end
end
pruefe("2 erster Knopf trägt player", G.knoepfe[1]:GetAttribute("unit"), "player")
pruefe("2 fuenfter Knopf trägt party4", G.knoepfe[5]:GetAttribute("unit"), "party4")
pruefe("2 Einheitenwache an", G.knoepfe[1]._wache, true)

-- Kleiner werden: Knöpfe bleiben, Charakter wird geleert. Einen
-- geschützten Knopf kann man nicht wegwerfen.
welt.gruppe = 2
G.Aufbauen()
pruefe("2 Knöpfe bleiben bestehen", #G.knoepfe, 5)
pruefe("2 ueberzaehlige geleert", G.knoepfe[3]:GetAttribute("unit"), nil)
pruefe("2 geleerter Knopf ohne Wache", G.knoepfe[3]._wache, false)
pruefe("2 geleerter Knopf versteckt", G.knoepfe[3]._gezeigt, false)

-------------------------------------------------
-- 3. Im Kampf wird nichts zugewiesen
--
-- SetAttribute auf einem geschützten Knopf ist im Kampf verboten. Die
-- Zuweisung muss vorgemerkt und danach nachgeholt werden.
-------------------------------------------------
welt.kampf = true
welt.gruppe = 5
local vorher = G.knoepfe[4]:GetAttribute("unit")
G.Aufbauen()
pruefe("3 im Kampf unverändert", G.knoepfe[4]:GetAttribute("unit"), vorher)
local offene = 0
for _ in pairs(S.kern.kampf.offen) do offene = offene + 1 end
if offene == 0 then melde("3 im Kampf nichts vorgemerkt -- es ginge verloren") end

-- Kampfende: der Lauscher holt nach
welt.kampf = false
local nachgeholt = false
for _, f in ipairs(welt.rahmen) do
    if f._ereignisse["PLAYER_REGEN_ENABLED"] and f._skripte["OnEvent"] then
        f._skripte["OnEvent"](f, "PLAYER_REGEN_ENABLED")
        nachgeholt = true
    end
end
if not nachgeholt then melde("3 niemand hoert auf PLAYER_REGEN_ENABLED") end
pruefe("3 nach dem Kampf zugewiesen", G.knoepfe[4]:GetAttribute("unit"), "party3")

-------------------------------------------------
-- 4. Lebensbalken: geheime Werte durchreichen, nicht lesen
-------------------------------------------------
local knopf = G.knoepfe[1]

-- SEIT 0.54.0 IST DER LEBENSBALKEN EIN INDIKATOR -- und einer OHNE
-- Werksvorgabe: er steht nur im Katalog des Designers. Ein frischer
-- Knopf hat also keinen, und das ist kein Fehler, sondern das
-- Verlangte ("nur über den Katalog"). Wer einen prüfen will, legt
-- ihn an.
--
-- Die drei Zeilen danach sind das Muster für JEDE Art seit 0.53.0:
-- Eintrag in die Vorlage, Indikatoren auffrischen, Kampfaufschiebung
-- nachholen. Ohne das Nachholen entsteht nichts -- BalkenAnlegen
-- hängt einen Rahmen an einen geschützten Knopf.
local L = S.module.leben
local Vl = S.kern.vorlage
local LEBEN_EINTRAG = Vl.Hinzufuegen("gruppe", {art = "lebensbalken",
    kennung = "lebensbalken", quelle = "lebensbalken",
    anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
    ebene = "flaeche"})
wahr("4 der Lebensbalken kam nicht in die Vorlage",
    type(LEBEN_EINTRAG) == "table")
S.rahmen.knopf.AlleAuffrischen("indikatoren")
S.kern.kampf.Nachholen()

-- UND DER ZUGRIFF GEHT UEBER DAS MODUL, nicht über knopf.teile:
-- knopf.teile.lebensbalken ist ein SATZ je Kennung, und "der erste"
-- muss zweimal dasselbe heissen -- eine Tabelle hat keine
-- Reihenfolge. Genau dafür gibt es L.Balken.
local balken = L.Balken(knopf)
if not balken then melde("4 kein Lebensbalken angelegt") else
    pruefe("4 Höchstwert gesetzt", balken._max, 100)
    pruefe("4 Wert gesetzt", balken._wert, 70)
    -- Genau der Enumwert, nicht blosses "nicht nil": hier stand
    -- vorher eine 0.2, die als Sekunden gemeint war. Das zweite
    -- Argument von SetValue ist Enum.StatusBarInterpolation -- 0.2 ist
    -- kein gültiger Wert, der Balken lief also hart.
    pruefe("4 Interpolation ist der Enumwert", balken._interpolation,
        u.Enum.StatusBarInterpolation.ExponentialEaseOut)

    -- Jetzt geheim: es darf NICHT geworfen werden, und der Balken
    -- bekommt den Geheimwert unverändert.
    welt.leben, welt.lebenMax = "GEHEIM", "GEHEIM"
    local ok = pcall(S.rahmen.knopf.Auffrischen, knopf, "leben")
    pruefe("4 geheime Werte werfen nicht", ok, true)
    pruefe("4 Geheimwert wird durchgereicht", balken._wert, "GEHEIM")
    welt.leben, welt.lebenMax = 70, 100
end

-------------------------------------------------
-- 5. Der Name ist jetzt ein INDIKATOR
--
-- Module/Namenstext.lua ist mit 0.6.0 entfallen. Grund: es zeichnete
-- den Namen UND der Namensindikator aus der Vorlage zeichnete ihn
-- auch -- auf dem Rahmen stand "Nolaf" zweimal. Der Indikator kann
-- alles, was das Modul konnte, und lässt sich im Designer verschieben.
-------------------------------------------------
local satz = knopf.teile.indikatoren
wahr("5 keine Indikatoren am Knopf", type(satz) == "table")
local namensteil = nil
if satz then
    for _, eintrag in ipairs(satz) do
        if eintrag.eintrag and eintrag.eintrag.quelle == "name" then
            namensteil = eintrag.teil
        end
    end
end
wahr("5 kein Namensindikator", namensteil ~= nil)
if namensteil and namensteil.region then
    pruefe("5 Name nicht gesetzt", namensteil.region._text, "Nolaf")
end

-------------------------------------------------
if namensteil and namensteil.region then
    local text = namensteil.region
    S.rahmen.knopf.Auffrischen(knopf, "name")
    pruefe("5 Name gesetzt", text._text, "Nolaf")
    -- Ohne Namen wird nil durchgereicht, nicht "" gesetzt: jede
    -- Absicherung wäre ein Test auf einem Wert, der geheim sein darf.
    welt.name = nil
    local ok5 = pcall(S.rahmen.knopf.Auffrischen, knopf, "name")
    pruefe("5 ohne Namen kein Fehler", ok5, true)
    pruefe("5 ohne Namen nichts gesetzt", text._text, nil)
    welt.name = "Nolaf"
end

-------------------------------------------------
-- 6. Klick-Zaubern: je Rahmen eine eigene Liste
--
-- Gemessen wird am KNOPF, nicht an der Liste: dass eine Zeile in
-- SanaDB steht, ist nicht, was der Spieler klickt.
-------------------------------------------------
local Z = S.klick
local Sp6 = S.kern.speicher

-- Die Zauberwelt. Was hier nicht steht, gibt es auf diesem Client
-- nicht -- C_Spell.GetSpellInfo gibt dann NICHTS, und genau das ist
-- die einzige Existenzpruefung, die es für eine Zauberkennung gibt.
welt.zauber = {[61295] = "Flutwelle", [2061] = "Blitzheilung",
               [20484] = "Wiedergeburt", [2062] = "Große Heilung"}
welt.ersatz = {[2061] = 2062}
-- EIN ZAUBER MIT RANG und einer ohne (0.49.0). Auf Forever trägt
-- jeder Rang eines Zaubers eine eigene Kennung und einen Untertitel
-- ("Rang 3"); auf Midnight gibt es keinen. Beide Fälle stehen hier,
-- denn ein Lauf mit nur einem von beiden liesse die halbe Weiche
-- ungemessen.
welt.untertitel = {[20484] = "Rang 3"}

-- 6a. Die Vorgabezeilen stehen nach dem Laden da.
pruefe("6a Linksklick wählt", knopf:GetAttribute("type1"), "target")
pruefe("6a Rechtsklick öffnet das Menü", knopf:GetAttribute("type2"),
    "togglemenu")
do
    local e = Sp6.Rahmenteil("gruppe", "klick")
    wahr("6a Abschnitt klick fehlt", type(e) == "table")
    pruefe("6a Merker gefüllt nicht gesetzt", e["gefuellt"], true)
    pruefe("6a nicht zwei Vorgabezeilen", #Z.Liste("gruppe"), 2)
end

-- 6b. Jede Art setzt die richtigen Attribute.
do
    local liste = Z.Liste("gruppe")
    for i = #liste, 1, -1 do liste[i] = nil end
    liste[1] = {taste = 1, vorsatz = "", art = "ziel"}
    liste[2] = {taste = 2, vorsatz = "", art = "menue"}
    liste[3] = {taste = 3, vorsatz = "", art = "fokus"}
    liste[4] = {taste = 4, vorsatz = "", art = "helfen"}
    liste[5] = {taste = 1, vorsatz = "shift-", art = "zauber",
                zauber = 61295, tot = false}
    liste[6] = {taste = 1, vorsatz = "ctrl-", art = "makro",
                makro = "MeinMakro"}
    liste[7] = {taste = 1, vorsatz = "alt-", art = "text",
                text = "/cast [@mouseover] Erneuerung"}
    liste[8] = {taste = 2, vorsatz = "alt-ctrl-shift-", art = "zauber",
                zauber = 20484, tot = true}
    Z.AlleAnwenden()

    pruefe("6b ziel", knopf:GetAttribute("type1"), "target")
    pruefe("6b menue", knopf:GetAttribute("type2"), "togglemenu")
    pruefe("6b fokus", knopf:GetAttribute("type3"), "focus")
    pruefe("6b helfen", knopf:GetAttribute("type4"), "assist")

    pruefe("6b zauber ist kein Makro", knopf:GetAttribute("shift-type1"),
        "macro")
    pruefe("6b Makrotext des Zaubers",
        knopf:GetAttribute("shift-macrotext1"),
        "/cast [@mouseover,nodead] Flutwelle\n/stopspelltarget")
    -- macro<N> UND macrotext<N> zusammen wären still folgenlos:
    -- SECURE_ACTIONS.macro nimmt macro<N>, wenn es da ist
    -- (SecureTemplates.lua:450-468).
    pruefe("6b zauber setzt auch macro1", knopf:GetAttribute("shift-macro1"),
        nil)

    pruefe("6b makro", knopf:GetAttribute("ctrl-type1"), "macro")
    pruefe("6b makro-Name", knopf:GetAttribute("ctrl-macro1"), "MeinMakro")
    pruefe("6b makro setzt auch macrotext1",
        knopf:GetAttribute("ctrl-macrotext1"), nil)

    pruefe("6b text", knopf:GetAttribute("alt-type1"), "macro")
    pruefe("6b text-Inhalt", knopf:GetAttribute("alt-macrotext1"),
        "/cast [@mouseover] Erneuerung")

    -- Die laengste Vorsatzfolge, und zwar in der EINZIGEN Reihenfolge,
    -- die SecureButton_GetModifierPrefix bauen kann
    -- (SecureTemplates.lua:70-93).
    pruefe("6b alt-ctrl-shift- trägt nicht",
        knopf:GetAttribute("alt-ctrl-shift-type2"), "macro")
    -- DER RANG STEHT IM MAKROTEXT (0.49.0), in der Form, die
    -- Blizzard selbst für einen Makrotext baut
    -- (Blizzard_SpellBookItem.lua:628 forever / :618 retail,
    -- spellName.."("..subName..")"). Ohne ihn wirkte "/cast
    -- Wiedergeburt" immer den HOECHSTEN Rang -- die Liste zeigte
    -- einen Rang und der Klick wirkte einen anderen.
    pruefe("6b auf Tote gibt nicht dead, oder der Rang fehlt",
        knopf:GetAttribute("alt-ctrl-shift-macrotext2"),
        "/cast [@mouseover,dead] Wiedergeburt(Rang 3)\n/stopspelltarget")
    -- UND DIE GEGENRICHTUNG, eine Zeile tiefer schon gemessen:
    -- Flutwelle hat keinen Untertitel und bekommt auch keine
    -- Klammer (6b Makrotext des Zaubers, oben). Ohne diese zwei
    -- Fälle nebeneinander wäre "immer eine Klammer anhängen"
    -- genauso grün.

    -- NIE spell<N>: gewirkt wird über Makrotext.
    for _, v in ipairs({"", "shift-", "ctrl-", "alt-", "alt-ctrl-shift-"}) do
        for t = 1, 5 do
            if knopf:GetAttribute(v .. "spell" .. t) ~= nil then
                melde("6b spell-Attribut gesetzt: " .. v .. "spell" .. t)
            end
        end
    end
end

-- 6b2. EIN CLIENT OHNE C_Spell.GetSpellSubtext (0.49.0). Dann gibt es
-- keinen Rang -- und der Makrotext muss der blanke Name sein, nicht
-- ein halber Bezeichner mit leerer Klammer. Gemessen am GLEICHEN
-- Knopf und derselben Zeile wie oben, nur mit weggenommener
-- Funktion; danach wird sie wieder angeschraubt.
do
    local vorher = u.C_Spell.GetSpellSubtext
    wahr("6b2 die Attrappe hat kein GetSpellSubtext"
        .. " -- dann sagt dieser Abschnitt nichts", vorher ~= nil)
    u.C_Spell.GetSpellSubtext = nil
    Z.AlleAnwenden()
    pruefe("6b2 ohne Untertitelfunktion steht doch ein Rang im Makro",
        knopf:GetAttribute("alt-ctrl-shift-macrotext2"),
        "/cast [@mouseover,dead] Wiedergeburt\n/stopspelltarget")
    u.C_Spell.GetSpellSubtext = vorher
    Z.AlleAnwenden()
    pruefe("6b2 der Rang kommt nicht zurück",
        knopf:GetAttribute("alt-ctrl-shift-macrotext2"),
        "/cast [@mouseover,dead] Wiedergeburt(Rang 3)\n/stopspelltarget")
end

-- 6c. Eine gelöschte Zeile hinterlaesst KEINE Altlast.
do
    wahr("6c Entfernen misslingt", Z.Entfernen("gruppe", 5))
    pruefe("6c der Zauber hängt noch am Knopf",
        knopf:GetAttribute("shift-type1"), nil)
    pruefe("6c der Makrotext hängt noch am Knopf",
        knopf:GetAttribute("shift-macrotext1"), nil)
    -- Und die anderen Zeilen stehen weiter.
    pruefe("6c ziel verloren", knopf:GetAttribute("type1"), "target")
    pruefe("6c makro verloren", knopf:GetAttribute("ctrl-macro1"), "MeinMakro")
end

-- 6d. Zwei Rahmen, zwei Belegungen.
local kFokus = S.rahmen.knopf.Anlegen(u.UIParent, "fokus")
do
    pruefe("6d der Fokusknopf kennt seinen Rahmen", kFokus.rahmen, "fokus")
    pruefe("6d der Fokusknopf hat keine Vorgabe",
        kFokus:GetAttribute("type1"), "target")
    local lf = Z.Liste("fokus")
    for i = #lf, 1, -1 do lf[i] = nil end
    lf[1] = {taste = 1, vorsatz = "", art = "zauber", zauber = 2061}
    Z.AlleAnwenden()
    pruefe("6d der Fokusknopf nimmt seine eigene Zeile nicht",
        kFokus:GetAttribute("macrotext1"),
        "/cast [@mouseover,nodead] Blitzheilung\n/stopspelltarget")
    -- Und der Gruppenknopf bleibt unberuehrt -- das war der ganze
    -- Punkt dieser Runde.
    pruefe("6d der Gruppenknopf hat die Zeile des Fokusrahmens",
        knopf:GetAttribute("macrotext1"), nil)
    pruefe("6d der Gruppenknopf hat sein ziel verloren",
        knopf:GetAttribute("type1"), "target")
end

-- 6e. Übernehmen kopiert, und die beiden Listen sind DANACH
-- unabhängig. Eine Zuweisung gäbe zwei Rahmen, die sich eine
-- Tabelle teilen.
do
    wahr("6e Übernehmen misslingt", Z.Uebernehmen("fokus", "ziel"))
    local lz = Z.Liste("ziel")
    pruefe("6e nicht eine Zeile übernommen", #lz, 1)
    pruefe("6e Kennung nicht übernommen", lz[1] and lz[1].zauber, 2061)
    wahr("6e dieselbe Zeilentabelle in beiden Rahmen",
        lz[1] ~= Z.Liste("fokus")[1])
    wahr("6e dieselbe Liste in beiden Rahmen", lz ~= Z.Liste("fokus"))
    pruefe("6e Merker gefüllt am Ziel nicht gesetzt",
        Z.Einstellung("ziel")["gefuellt"], true)

    -- Die scharfe Frage: ändert sich die eine, bleibt die andere?
    lz[1].zauber = 20484
    lz[2] = {taste = 3, vorsatz = "", art = "menue"}
    pruefe("6e die Änderung schlägt auf den Quellrahmen durch",
        Z.Liste("fokus")[1].zauber, 2061)
    pruefe("6e die neue Zeile erscheint auch im Quellrahmen",
        #Z.Liste("fokus"), 1)

    -- Gleicher Rahmen und ein erfundener Rahmen werden abgewiesen.
    pruefe("6e Übernehmen auf sich selbst", Z.Uebernehmen("ziel", "ziel"),
        false)
    pruefe("6e Übernehmen aus einem erfundenen Rahmen",
        Z.Uebernehmen("gibtsnicht", "ziel"), false)
end

-- 6f. Eine ungueltige Zauberkennung wird UEBERSPRUNGEN, nicht halb
-- gesetzt. Ein type1 = "macro" ohne macrotext1 wäre ein Klick, der
-- nichts tut.
do
    local lf = Z.Liste("fokus")
    for i = #lf, 1, -1 do lf[i] = nil end
    lf[1] = {taste = 1, vorsatz = "", art = "zauber", zauber = 999999}
    lf[2] = {taste = 2, vorsatz = "", art = "zauber", zauber = "61295"}
    lf[3] = {taste = 3, vorsatz = "", art = "makro", makro = ""}
    lf[4] = {taste = 4, vorsatz = "", art = "text"}
    lf[5] = {taste = 9, vorsatz = "", art = "ziel"}
    lf[6] = {taste = 1, vorsatz = "ctrl-alt-", art = "ziel"}
    lf[7] = {taste = 2, vorsatz = "shift-", art = "gibtsnicht"}
    Z.AlleAnwenden()
    for i, name in ipairs({"type1", "type2", "type3", "type4", "type9",
                           "ctrl-alt-type1", "shift-type2"}) do
        pruefe("6f Zeile " .. i .. " nicht übersprungen",
            kFokus:GetAttribute(name), nil)
    end
    pruefe("6f halb gesetzt: macrotext1", kFokus:GetAttribute("macrotext1"), nil)
end

-- 6g. Zwei Zeilen auf derselben Taste+Zusatztaste: die ERSTE gilt.
do
    local lf = Z.Liste("fokus")
    for i = #lf, 1, -1 do lf[i] = nil end
    lf[1] = {taste = 1, vorsatz = "shift-", art = "zauber", zauber = 61295}
    lf[2] = {taste = 1, vorsatz = "shift-", art = "makro", makro = "Zweites"}
    Z.AlleAnwenden()
    pruefe("6g nicht die erste Zeile gilt",
        kFokus:GetAttribute("shift-macrotext1"),
        "/cast [@mouseover,nodead] Flutwelle\n/stopspelltarget")
    pruefe("6g die zweite Zeile hat auch gesetzt",
        kFokus:GetAttribute("shift-macro1"), nil)
    -- Und sie steht im Bericht.
    local gefunden = false
    for _, zeile in ipairs(Z.Bericht("fokus")) do
        if zeile:find("schon in Zeile 1 belegt", 1, true) then gefunden = true end
    end
    wahr("6g die doppelte Taste steht nicht im Bericht", gefunden)
end

-- 6h. Im Kampf wird aufgeschoben und danach nachgeholt.
do
    local lf = Z.Liste("fokus")
    for i = #lf, 1, -1 do lf[i] = nil end
    lf[1] = {taste = 3, vorsatz = "", art = "zauber", zauber = 20484}
    welt.kampf = true
    pruefe("6h im Kampf nicht aufgeschoben", Z.AlleAnwenden(), false)
    pruefe("6h im Kampf doch gesetzt", kFokus:GetAttribute("type3"), nil)
    -- Auch ein einzelner Knopf.
    pruefe("6h Anwenden im Kampf nicht aufgeschoben", Z.Anwenden(kFokus), false)
    welt.kampf = false
    for _, f in ipairs(welt.rahmen) do
        if f._ereignisse["PLAYER_REGEN_ENABLED"] and f._skripte["OnEvent"] then
            f._skripte["OnEvent"](f, "PLAYER_REGEN_ENABLED")
        end
    end
    pruefe("6h nach dem Kampf nicht nachgeholt",
        kFokus:GetAttribute("type3"), "macro")
end

-- 6i. Die Vorgabezeilen kommen nach dem Löschen NICHT zurück.
do
    local lf = Z.Liste("fokus")
    for i = #lf, 1, -1 do lf[i] = nil end
    Z.Entfernen("fokus", 1)              -- leere Liste, misslingt
    pruefe("6i Liste nicht leer", #Z.Liste("fokus"), 0)
    Sp6.Laden()
    pruefe("6i die Vorgabezeilen sind zurueckgekommen",
        #Z.Liste("fokus"), 0)
    pruefe("6i Merker gefüllt verloren",
        Z.Einstellung("fokus")["gefuellt"], true)
end

-- 6j. Der Bericht trägt Blizzards eigene Klickbindungen UND den
-- Satz, dass sie gewinnen.
do
    welt.klickbindungen = {
        {type = 1, actionID = 2061, button = "LeftButton", modifiers = 5},
        {type = 3, actionID = 1, button = "RightButton", modifiers = 0},
    }
    welt.modifizierterKlick = {SELFCAST = "ALT"}
    local z = Z.Bericht("gruppe")
    local text = table.concat(z, "\n")
    wahr("6j Blizzards Bindungen fehlen im Bericht",
        text:find("Blizzards eigene Klickbindungen: 2", 1, true) ~= nil)
    wahr("6j der Zaubername der Bindung fehlt",
        text:find("Blitzheilung", 1, true) ~= nil)
    wahr("6j der Zusatztasten-Text fehlt",
        text:find("MOD5", 1, true) ~= nil)
    wahr("6j Interaction fehlt", text:find("Interaction", 1, true) ~= nil)
    wahr("6j der Satz \"gewinnt\" fehlt",
        text:find("GEWINNT", 1, true) ~= nil)
    wahr("6j der Hinweis auf die Interaction-Bindung fehlt",
        text:find("brauchen eine Interaction%-Bindung") ~= nil)
    wahr("6j SELFCAST fehlt", text:find("SELFCAST", 1, true) ~= nil)
    welt.modifizierterKlick = nil
    wahr("6j SELFCAST auf NONE steht trotzdem im Bericht",
        table.concat(Z.Bericht("gruppe"), "\n"):find("SELFCAST", 1, true)
        == nil)
    welt.klickbindungen = nil
end

-- 6k. Der Ersatzzauber -- nur Anzeige, nie Makrotext.
do
    local lz = Z.Liste("ziel")
    for i = #lz, 1, -1 do lz[i] = nil end
    lz[1] = {taste = 1, vorsatz = "", art = "zauber", zauber = 2061}
    local text = table.concat(Z.Bericht("ziel"), "\n")
    wahr("6k der Ersatzname fehlt im Bericht",
        text:find("Blitzheilung -> Große Heilung", 1, true) ~= nil)
    Z.AlleAnwenden()
    -- Der MAKROTEXT trägt den Grundzauber: /cast nach NAMEN löst die
    -- Ersetzung selbst auf (SpellDocumentation.lua:406).
    local kz = S.rahmen.knopf.Anlegen(u.UIParent, "ziel")
    pruefe("6k der Makrotext trägt den Ersatzzauber",
        kz:GetAttribute("macrotext1"),
        "/cast [@mouseover,nodead] Blitzheilung\n/stopspelltarget")
end

-- Kein sicherer Schnipsel im ganzen Addon -- MIT ZWEI AUSNAHMEN SEIT
-- 0.68.0, und die stehen namentlich da.
--
-- Der Attributweg war und bleibt Sanas Weg: ein Klick auf einen
-- Knopf loest ueber type-/spell-Attribute aus, und nichts davon
-- braucht ein Schnipsel. Mausrad und Tastatur sind aber KEINE
-- Klicktasten -- RegisterForClicks nimmt sie nicht, im ganzen
-- Blizzard-Quellbaum kommt keine Mausradmarke dort vor. Fuer sie
-- braucht es eine BINDUNG auf einen Klick, und die darf im Kampf nur
-- aus einem sicheren Schnipsel gesetzt werden
-- (RestrictedFrames.lua:545-562).
--
-- DIE AUSNAHME IST ENG UND NAMENTLICH: zwei Dateien, nicht "ueberall
-- wo es passt". Wer eine dritte eintraegt, soll das hier begruenden
-- muessen. Ueberall sonst gilt der Riegel unveraendert -- gerade
-- weil Schnipsel auf Forever moeglicherweise gar nicht wirken
-- (Kern/Faehigkeiten.K.schnipsel misst es), waere ein Addon, das sie
-- breit benutzt, dort halb tot.
local SCHNIPSEL_ERLAUBT = {
    -- Die Messung selbst: sie MUSS ein Schnipsel ausfuehren, sonst
    -- misst sie nichts.
    ["Kern/Faehigkeiten.lua"] = true,
    -- Die Bindungen fuer Rad und Tastatur.
    ["Klick/Klickzauber.lua"] = true,
}
-- Kommentarzeilen zählen nicht: wir erklären ja gerade, warum wir
-- diesen Weg NICHT gehen.
-- Zusammengesetzt, damit diese Datei nicht selbst anschlägt.
local SH = "Secure" .. "Handler"
local schnipsel = {"initial" .. "ConfigFunction", SH .. "WrapScript",
                   SH .. "SetFrameRef", SH .. "Execute", "_on" .. "click"}

-- Blockkommentare --[[ ]] ebenso ausblenden wie Zeilenkommentare: in den
-- Kopfkommentaren steht, warum wir diesen Weg gerade NICHT gehen.
local function OhneKommentare(inhalt)
    inhalt = inhalt:gsub("%-%-%[%[.-%]%]", function(block)
        return (block:gsub("[^\n]", " "))
    end)
    return inhalt
end
-- UND DIE AUSNAHMELISTE WIRD SELBST GEZAEHLT. Eine Liste, die ohne
-- Widerstand waechst, ist kein Riegel mehr -- wer eine dritte Datei
-- eintraegt, muss diese Zahl mit aendern und begruendet sie damit.
do
    local n = 0
    for _ in pairs(SCHNIPSEL_ERLAUBT) do n = n + 1 end
    pruefe("6 die Ausnahmeliste fuer Schnipsel ist gewachsen", n, 2)
end

-- OHNE Pruefung/: dort steht die Stube, und die muss die
-- Schnipsel-Engine nachbilden duerfen (0.68.0). Was in Pruefung/ liegt,
-- geht nicht ins Spielpaket -- Werkzeug-verteilen.sh laesst den Ordner
-- aus --, der Riegel bewacht also genau das, was er bewachen soll: den
-- Code, der auf dem Client laeuft. Die namentliche Ausnahmeliste
-- daneben bleibt noetig, weil Kern/ und Klick/ sehr wohl ausgeliefert
-- werden.
local p = io.popen('find "' .. WURZEL .. '" -name "*.lua"'
    .. ' -not -path "*/.git/*" -not -path "*/Pruefung/*"')
for pfad in p:lines() do
    local f = io.open(pfad, "rb")
    local inhalt = OhneKommentare(f:read("*a")); f:close()
    local nr = 0
    for zeile in inhalt:gmatch("[^\n]*") do
        nr = nr + 1
        if not zeile:match("^%s*%-%-") then
            for _, muster in ipairs(schnipsel) do
                if zeile:find(muster, 1, true)
                    and not SCHNIPSEL_ERLAUBT[pfad:sub(#WURZEL + 2)] then
                    melde("6 sicherer Schnipsel in " .. pfad:sub(#WURZEL + 2)
                        .. ":" .. nr .. " -- " .. muster)
                end
            end
        end
    end
end
p:close()

-------------------------------------------------
-- 6b. KEIN _onshow UND KEIN _onhide AN EINEM GESCHUETZTEN KNOPF
--     (0.70.1)
--
-- DER RIEGEL GEGEN EINEN FEHLER, DER SCHON EINMAL DA WAR.
--
-- Gemeldet war: "sobald ein Gruppenmitglied aufgenommen wird
-- funktionieren die Klickzauber nicht mehr, ein reload behebt den
-- Fehler". Von 0.68.0 bis 0.70.0 trug der Einheitenknopf ein
-- _onhide-Attribut, und Rahmen/Gruppe.G.Aufbauen gibt ueberzaehligen
-- Knoepfen K.Charakter(knopf, nil) -- das ruft knopf:Hide() aus
-- gewoehnlichem Addon-Lua. Der Schnipsel lief damit aus einem
-- UNSICHEREN Aufrufstapel in CallRestrictedClosure, und dort steht
-- "Cannot call restricted closure from insecure code"
-- (RestrictedExecution.lua:469-472). Dauerhaft wurde es durch die
-- Forbidden-Propagierung (:393-404).
--
-- WARUM GERADE DIESE ZWEI UND NICHT ALLE _on*: _onenter und _onleave
-- loest die ENGINE aus, wenn die Maus sich bewegt -- aus sicherem
-- Kontext. _onshow und _onhide dagegen loest JEDES Show() und Hide()
-- aus, auch eines aus Addon-Lua. Und Sana ruft Hide() auf seinen
-- Knoepfen (Rahmen/Knopf.Zuweisen).
--
-- GEMESSEN AM QUELLTEXT und nicht an einem Knopf: ein Lauf trifft nur
-- die Knoepfe, die er baut; dieser Riegel trifft jede Zeile, die
-- jemand kuenftig schreibt.
do
    local verboten = {"_on" .. "show", "_on" .. "hide"}
    local q = io.popen('find "' .. WURZEL .. '" -name "*.lua"'
        .. ' -not -path "*/.git/*" -not -path "*/Pruefung/*"')
    local gefunden, dateien, belegTreffer = 0, 0, 0
    for pfad in q:lines() do
        dateien = dateien + 1
        local f = io.open(pfad, "rb")
        local inhalt = OhneKommentare(f:read("*a")); f:close()
        local nr = 0
        for zeile in inhalt:gmatch("[^\n]*") do
            nr = nr + 1
            if not zeile:match("^%s*%-%-") then
                if zeile:find("_on" .. "enter", 1, true) then
                    belegTreffer = belegTreffer + 1
                end
                for _, muster in ipairs(verboten) do
                    if zeile:find(muster, 1, true) then
                        gefunden = gefunden + 1
                        melde("6b " .. muster .. " an einem geschuetzten"
                            .. " Knopf in " .. pfad:sub(#WURZEL + 2)
                            .. ":" .. nr .. " -- ein Hide() aus Lua macht"
                            .. " die Klickzauber bis zum /reload tot")
                    end
                end
            end
        end
    end
    q:close()
    -- DER INSTRUMENTBELEG, und er wird in DERSELBEN Schleife erhoben:
    -- "null Treffer" und "die Schleife lief nie" waeren sonst
    -- dasselbe Ergebnis -- und genau so sieht ein Riegel aus, der
    -- nichts bewacht. Gezaehlt wird _onenter, das es geben MUSS
    -- (Klick/Klickzauber setzt es), und die Zahl der Dateien.
    pruefe("6b der Riegel hat gar keine Datei angesehen",
        dateien > 0, true)
    wahr("6b der Riegel findet nicht einmal _onenter --"
        .. " er sucht ins Leere", belegTreffer > 0)
end

-------------------------------------------------
-- 7. Verschieben
--
-- Der Fehler, der das nötig machte: die Knöpfe füllen den Halter
-- aus und nehmen die Maus entgegen. EnableMouse auf dem Halter
-- erreicht den Zeiger nie -- es braucht eine eigene Fläche darüber.
-------------------------------------------------
local V = S.kern.verschieben
local halter = G.Halter()

pruefe("7 ein Griff angemeldet", #V.griffe, 1)
local eintrag = V.griffe[1]
if not eintrag then melde("7 kein Griff") else
    local griff = eintrag.griff
    pruefe("7 Griff anfangs versteckt", griff._gezeigt, false)
    pruefe("7 Griff anfangs ohne Maus", griff:IsMouseEnabled(), false)

    -- Der Griff muss UEBER den Knöpfen liegen, sonst nützt er nichts.
    local knopfEbene = G.knoepfe[1]:GetFrameLevel()
    if not (griff:GetFrameLevel() > knopfEbene) then
        melde("7 Griff liegt nicht über den Knöpfen")
    end
    pruefe("7 Griff nimmt die linke Maustaste", griff._ziehtaste, nil)

    pruefe("7 einschalten", V.Umschalten(true), true)
    pruefe("7 jetzt sichtbar", griff._gezeigt, true)
    pruefe("7 jetzt mit Maus", griff:IsMouseEnabled(), true)

    -- Ziehen und loslassen: die Position landet in der Datenbank
    local e = G.Einstellung()
    e["position"] = nil
    griff._skripte["OnDragStart"]()
    halter:ClearAllPoints()
    halter:SetPoint("CENTER", u.UIParent, "CENTER", 120, -80)
    griff._skripte["OnDragStop"]()
    if type(e["position"]) ~= "table" then
        melde("7 Position nicht gespeichert")
    else
        -- Form: {punkt, bezugPunkt, x, y} -- der Bezugspunkt gehört
        -- dazu, sonst steht ein Rahmen, der nicht CENTER an CENTER
        -- hängt, beim nächsten Laden woanders.
        pruefe("7 Punkt gespeichert", e["position"][1], "CENTER")
        pruefe("7 Bezugspunkt gespeichert", e["position"][2], "CENTER")
        pruefe("7 x gespeichert", e["position"][3], 120)
        pruefe("7 y gespeichert", e["position"][4], -80)
    end

    pruefe("7 ausschalten", V.Umschalten(false), false)
    pruefe("7 wieder versteckt", griff._gezeigt, false)
    pruefe("7 wieder ohne Maus", griff:IsMouseEnabled(), false)

    -- Zurücksetzen räumt die gespeicherte Position weg
    V.Zuruecksetzen()
    pruefe("7 Position zurückgesetzt", e["position"], nil)
end

-- Gespeicherte Position wird beim nächsten Laden wieder gestellt
do
    local welt2 = {print = function() end, gruppe = 0}
    local S2 = Stube.Laden(WURZEL, DATEIEN, welt2)
    S2.kern.speicher.Laden()
    -- Absichtlich die ALTE dreiteilige Form: sie muss weiter gelesen
    -- werden können, sonst verliert jeder seine Position.
    S2.kern.speicher.Teil("gruppe")["position"] = {"TOPLEFT", 40, -60}
    local h2 = S2.rahmen.gruppe.Halter()
    local punkt, _, _, x, y = h2:GetPoint(1)
    pruefe("7 gespeicherter Punkt gestellt", punkt, "TOPLEFT")
    -- Nicht auf den Punkt genau vergleichen: die Position rastet auf
    -- das Bildpunktgitter ein, bei 1440p sind das 0,53 UI-Einheiten.
    local toleranz = S2.kern.pixel.Faktor()
    if not x or math.abs(x - 40) > toleranz then
        melde("7 gespeichertes x gestellt -> " .. tostring(x) .. ", erwartet ~40")
    end
    if not y or math.abs(y - (-60)) > toleranz then
        melde("7 gespeichertes y gestellt -> " .. tostring(y) .. ", erwartet ~-60")
    end
    -- Das Vorzeichen muss aber stimmen -- genau das war der Fehler.
    if y and y > 0 then
        melde("7 negativer Versatz wurde positiv -- Pixelrundung klemmt")
    end
end

-------------------------------------------------
-- 8. Was der unabhängige Durchgang gefunden hat
--
-- Jeder Punkt hier steht für einen Fehler, der wirklich drin war.
-------------------------------------------------

-- 8a. Geheimer Name darf nicht verglichen werden (war: if name == nil)
do
    local knopf8 = G.knoepfe[1]
    welt.name = "GEHEIM"
    local ok = pcall(S.rahmen.knopf.Auffrischen, knopf8, "name")
    pruefe("8a geheimer Name wirft nicht", ok, true)
    -- Der Name sitzt jetzt im Indikator, nicht mehr in knopf.teile.name.
    local nt = nil
    for _, e in ipairs(knopf8.teile.indikatoren or {}) do
        if e.eintrag and e.eintrag.quelle == "name" then nt = e.teil end
    end
    if nt and nt.region then
        pruefe("8a Geheimwert wird durchgereicht", nt.region._text, "GEHEIM")
    else
        melde("8a kein Namensindikator zum Prüfen")
    end
    welt.name = nil
    local ok2 = pcall(S.rahmen.knopf.Auffrischen, knopf8, "name")
    pruefe("8a fehlender Name wirft nicht", ok2, true)
    welt.name = "Nolaf"
end
-- und im Quelltext darf der Vergleich nicht zurückkehren
do
    local quelle = io.open(WURZEL .. "/Rahmen/Indikator.lua", "rb")
    local inhalt = quelle:read("*a"); quelle:close()
    inhalt = inhalt:gsub("%-%-%[%[.-%]%]", "")
    -- SEIT 0.41.0 STEHT DORT W.Name, nicht mehr UnitName: auf Forever
    -- haben Spieler einen Nachnamen, und der steckt im ZWEITEN
    -- Rückgabewert. Der Zweck dieser Behauptung ist derselbe
    -- geblieben -- an den Namen darf vor dem SetText kein Vergleich --,
    -- nur ist er mit der Zeile gewandert.
    local zeile = inhalt:match("[^\n]*SetText%(W%.Name[^\n]*")
    if not zeile then
        melde("8a SetText(W.Name(...)) ist verschwunden")
    elseif zeile:match("==") or zeile:match("%sor%s") then
        melde("8a der Name wird wieder getestet -- das wirft bei Geheimwerten")
    end
end

-- 8a2. UND IN W.Name SELBST steht die Lesbarkeitsfrage VOR jedem
-- Vergleich.
--
-- Mit 0.41.0 sind die Vergleiche aus Rahmen/Indikator.lua nach
-- Kern/Werte.lua gewandert -- dort MUESSEN sie sein, denn ohne
-- Vergleich lässt sich kein Nachname anhängen. Damit wäre die
-- Behauptung oben allein wertlos: sie bewacht jetzt eine Zeile, hinter
-- der die Gefahr liegt.
--
-- Gemessen wird darum am Rumpf von W.Name: die ERSTE Stelle, die den
-- Namen anfasst, muss W.Lesbar sein. Ein type() oder ein == davor
-- wäre genau der Fehler, den 8a seit 0.6.0 verhindert -- nur eine
-- Datei weiter.
do
    local quelle = io.open(WURZEL .. "/Kern/Werte.lua", "rb")
    local inhalt = quelle:read("*a"); quelle:close()
    local rumpf = inhalt:match("function W%.Name%(charakter%)(.-)\nend")
    if not rumpf then
        melde("8a2 W.Name ist nicht zu finden")
    else
        rumpf = rumpf:gsub("%-%-[^\n]*", "")      -- Kommentare weg
        local lesbar = rumpf:find("W.Lesbar", 1, true)
        local vergleich = rumpf:find("type(", 1, true)
        local gleich = rumpf:find("==", 1, true)
        if not lesbar then
            melde("8a2 W.Name fragt nicht nach W.Lesbar")
        else
            if vergleich and vergleich < lesbar then
                melde("8a2 W.Name prüft den Typ VOR der Lesbarkeit"
                    .. " -- das wirft bei Geheimwerten")
            end
            if gleich and gleich < lesbar then
                melde("8a2 W.Name vergleicht VOR der Lesbarkeit"
                    .. " -- das wirft bei Geheimwerten")
            end
        end
    end
end

-- 8a3. EIN KASTEN MIT BREITE 0 FOLGT DEM KNOPF -- AUCH OHNE CHARAKTER
--
-- AUS DEM SPIEL GEMELDET: "wenn ich das Spiel starte wird die
-- Kopfleiste nur zu einem Drittel angezeigt, sobald ich im Designer
-- aber kurz die Rahmengröße aendere springt es wieder auf die ganze
-- Laenge". Nachgemessen: Knopf 269,17 breit, Kopfleiste 100,00 -- und
-- 100 war die Breite des Knopfes beim ERSTEN Stellen.
--
-- DIE REIHENFOLGE IST DER FEHLER, und sie wird hier nachgestellt:
-- ein Knopf wird bemessen, SOLANGE er noch keinen Charakter hat. Bis
-- 0.41.1 meldete R.Auffrischen genau das ab ("if not charakter then
-- return"), und das spätere Zuweisen frischt ausdrücklich OHNE
-- Geometrie auf. Der Kasten blieb also auf der Breite von vorhin.
--
-- GEMESSEN AM KASTEN, nicht am Aufruf: dass ein Modul gerufen wird,
-- ist Buchfuehrung; dass die Leiste so breit ist wie der Knopf, ist
-- die Frage.
do
    local V8 = S.kern.vorlage
    local ART = "spieler"
    laeuft("8a3 Kasten nicht anzulegen", V8.Hinzufuegen, ART, {
        kennung = "probeleiste", art = "kasten", quelle = "fest",
        breite = 0, hoehe = 14, anker = "TOP", ebene = "mitte",
        x = 0, y = 0, an = true, wert = "", farbe = {0, 0, 0, 0.8}})

    local k8 = S.rahmen.knopf.Anlegen(nil, ART)
    local function Leiste()
        for _, st in ipairs(k8.teile.indikatoren or {}) do
            if st.eintrag and st.eintrag.kennung == "probeleiste" then
                return st.teil and st.teil.region
                    and st.teil.region:GetWidth()
            end
        end
    end

    -- Klein gebaut, ohne Charakter -- der Instrumentbeleg: die Leiste
    -- folgt dem KLEINEN Knopf, sonst sagt der Vergleich danach nichts.
    S.kern.pixel.Groesse(k8, 100, 40)
    S.rahmen.knopf.Auffrischen(k8, "groesse")
    S.kern.kampf.Nachholen()
    local klein = Leiste()
    if type(klein) ~= "number" then
        melde("8a3 kein Kasten am Knopf")
    else
        nahe("8a3 die Leiste folgt dem kleinen Knopf nicht", klein,
            k8:GetWidth(), 1.5)

        -- JETZT DIE ENDGUELTIGE GRÖSSE, IMMER NOCH OHNE CHARAKTER.
        S.kern.pixel.Groesse(k8, 269, 69)
        S.rahmen.knopf.Auffrischen(k8, "groesse")
        S.kern.kampf.Nachholen()
        nahe("8a3 die Leiste folgt dem gewachsenen Knopf nicht --"
            .. " genau der gemeldete Fehler", Leiste(), k8:GetWidth(), 1.5)

        -- Und das Zuweisen danach darf sie nicht wieder verkleinern.
        S.rahmen.knopf.Charakter(k8, "player")
        S.kern.kampf.Nachholen()
        nahe("8a3 das Zuweisen verstellt die Leiste", Leiste(),
            k8:GetWidth(), 1.5)
    end
    laeuft("8a3 Kasten nicht zu entfernen", V8.Entfernen, ART, "probeleiste")
end

-- 8a4. OHNE CHARAKTER WIRD NUR DAS INDIKATORMODUL GERUFEN
--
-- AUS DEM SPIEL GEMELDET, als Folge von 0.41.1: "der Gruppenzielframe
-- zeigt jetzt alles grün". 0.41.1 liess "groesse" für ALLE Module
-- durch, auch ohne Charakter -- und Lebens- und Ressourcenbalken
-- stellen dabei Farbe und Textur. Ein Knopf, auf dem niemand steht,
-- malte sich damit an.
--
-- ZWEI ANLAEUFE DAVOR HABEN NICHTS GEPRUEFT: erst wurde balken._farbe
-- gefragt (das ist SetColorTexture, nicht SetStatusBarColor -- ein
-- Feld, das ein Balken nie bekommt), dann _balkenFarbe und _balkenPfad
-- (die stehen nach dem Anlegen schon richtig, ändern sich also
-- nicht). Beide Male war die Behauptung wahr, ohne etwas zu wissen.
--
-- GEMESSEN WIRD DARUM DIE EIGENSCHAFT SELBST: welche Module überhaupt
-- gerufen werden. Das ist die Regel, um die es geht -- "ohne Charakter
-- nur die Geometrie der Indikatoren" --, und sie ist nicht über einen
-- Nebeneffekt zu erfragen.
do
    local k9 = S.rahmen.knopf.Anlegen(nil, "spieler")
    local gerufen = {}
    local echt = {}
    for _, m in ipairs(S.rahmen.knopf.module) do
        if m.auffrischen then
            echt[m] = m.auffrischen
            m.auffrischen = function(knopf, charakter, was)
                gerufen[m.name] = (gerufen[m.name] or 0) + 1
                return echt[m](knopf, charakter, was)
            end
        end
    end

    S.kern.pixel.Groesse(k9, 269, 69)
    S.rahmen.knopf.Auffrischen(k9, "groesse")
    S.kern.kampf.Nachholen()

    for m, fn in pairs(echt) do m.auffrischen = fn end

    wahr("8a4 das Indikatormodul wird ohne Charakter gar nicht gerufen"
        .. " -- dann folgt kein Kasten dem Knopf",
        (gerufen["indikatoren"] or 0) > 0)
    -- Der Lebensbalken ist der geladene Vertreter der Module, die sich
    -- nach dem Charakter färben; Ressourcenbalken und Auren lädt
    -- rahmen_dry nicht, eine Behauptung über sie wäre stumm. Darum
    -- erst belegen, dass der Vertreter da ist, dann pauschal fragen.
    local angemeldet, zuviel = {}, {}
    for _, m in ipairs(S.rahmen.knopf.module) do
        angemeldet[m.name] = true
        if m.name ~= "indikatoren" and (gerufen[m.name] or 0) > 0 then
            zuviel[#zuviel + 1] = m.name
        end
    end
    wahr("8a4 der Lebensbalken ist nicht angemeldet"
        .. " -- dann weiss diese Pruefung nichts ueber die Faerbung",
        angemeldet["lebensbalken"] == true)
    pruefe("8a4 ohne Charakter gerufen, obwohl nur Geometrie ansteht: "
        .. table.concat(zuviel, " ") .. " -- die gemeldete gruene Flaeche",
        #zuviel, 0)
end

-- 8b. Geometrie ist im Kampf gesperrt und muss aufgeschoben werden
do
    local Kampf = S.kern.kampf
    welt.kampf = true
    local vorher = G.knoepfe[1]._punkte
    G.knoepfe[1]._punkte = {}
    G.Auslegen()
    pruefe("8b im Kampf nicht ausgelegt", #G.knoepfe[1]._punkte, 0)
    if not Kampf.offen["gruppe:auslegen"] then
        melde("8b Auslegen im Kampf nicht vorgemerkt -- der Knopf bliebe ohne Anker")
    end
    welt.kampf = false
    Kampf.Nachholen()
    if #G.knoepfe[1]._punkte == 0 then
        melde("8b nach dem Kampf nicht nachgeholt")
    end
end

-- 8c. Ein im Kampf entstandener Knopf bekommt danach seine Belegung
do
    local Kampf = S.kern.kampf
    welt.kampf = true
    welt.gruppe = 10
    G.Aufbauen()
    local neu = G.knoepfe[8]
    if not neu then melde("8c kein achter Knopf angelegt") else
        pruefe("8c im Kampf ohne Belegung", neu:GetAttribute("type1"), nil)
        welt.kampf = false
        Kampf.Nachholen()
        pruefe("8c nach dem Kampf belegt", neu:GetAttribute("type1"), "target")
        pruefe("8c und mit Charakter", neu:GetAttribute("unit"), "party7")
    end
end

-- 8d. Der Halter schrumpft wieder, wenn die Gruppe kleiner wird
do
    welt.gruppe, welt.schlachtzug = 25, true
    G.Aufbauen()
    local grossH = G.Halter()._hoehe
    welt.gruppe, welt.schlachtzug = 0, false
    G.Aufbauen()
    local kleinH = G.Halter()._hoehe
    if not (kleinH < grossH) then
        melde("8d Halter bleibt auf Schlachtzugsgroesse -> " .. tostring(kleinH)
            .. " statt kleiner als " .. tostring(grossH))
    end
    pruefe("8d belegte Knöpfe gezählt", G.Belegte(), 1)
end

-- 8e. Nachschlagetabelle Charakter -> LISTE von Knöpfen
--
-- Die Liste ist die Behebung eines gemeldeten Fehlers: "wieso
-- registriert der gruppenframe nicht meinen Lebens bzw. Manaverlust".
-- In einer Gruppe steht der Spieler mit dem Token "player" in der
-- Gruppenliste UND trägt den Spielerrahmen -- zwei Knöpfe auf einem
-- Token. Solange hier ein einzelner Knopf stand, verdrängte der zweite
-- den ersten.
do
    local K8 = S.rahmen.knopf
    welt.gruppe, welt.schlachtzug = 5, false
    G.Aufbauen()
    local l = K8.AlleZuEinheit("party2")
    pruefe("8e party2 nicht genau einmal in der Zuordnung", #l, 1)
    if l[1] and l[1]:GetAttribute("unit") ~= "party2" then
        melde("8e falscher Knopf für party2")
    end
    -- geleerte Knöpfe müssen wieder heraus
    welt.gruppe = 2
    G.Aufbauen()
    pruefe("8e geleerter Knopf bleibt in der Zuordnung",
        #K8.AlleZuEinheit("party3"), 0)

    -- NIE NIL, auch für einen Token, den es nie gab.
    pruefe("8e ein unbekannter Token gibt keine Liste",
        type(K8.AlleZuEinheit("raid40")), "table")
    pruefe("8e ein unbekannter Token gibt keine leere Liste",
        #K8.AlleZuEinheit("raid40"), 0)
    pruefe("8e ohne Token keine Liste", #K8.AlleZuEinheit(nil), 0)

    -- ZWEI KNÖPFE AUF EINEM TOKEN. Hier von Hand gestellt, damit der
    -- Fall auch ohne Einzelrahmen in diesem Lauf steht; voll_dry misst
    -- ihn an der echten Gruppe samt Spielerrahmen.
    do
        -- GEMESSEN AM ZUWACHS, nicht an der absoluten Zahl: die Gruppe
        -- oben steht auf zwei, und in einer Gruppe trägt schon der
        -- erste Gruppenknopf den Token "player" (Rahmen/Gruppe.lua).
        -- Eine feste Erwartung wäre hier eine Probe, die beim
        -- nächsten Umbau der Gruppengröße reisst, ohne dass etwas
        -- kaputt ist.
        local vorher = #K8.AlleZuEinheit("player")
        local a = K8.Anlegen(UIParent, "gruppe")
        local b = K8.Anlegen(UIParent, "spieler")
        K8.Charakter(a, "player")
        K8.Charakter(b, "player")
        pruefe("8e zwei Knöpfe auf \"player\" sind nicht beide da",
            #K8.AlleZuEinheit("player"), vorher + 2)
        -- Und EinheitAuffrischen trifft JEDEN davon.
        pruefe("8e EinheitAuffrischen trifft nicht alle",
            K8.EinheitAuffrischen("player", "leben"), vorher + 2)
        -- Einen davon umsetzen nimmt NUR ihn heraus.
        local zielVorher = #K8.AlleZuEinheit("target")
        K8.Charakter(b, "target")
        pruefe("8e das Umsetzen hat zu viel ausgetragen",
            #K8.AlleZuEinheit("player"), vorher + 1)
        pruefe("8e der umgesetzte Knopf steht nicht beim neuen Token",
            #K8.AlleZuEinheit("target"), zielVorher + 1)
        local nochDa = false
        for _, k in ipairs(K8.AlleZuEinheit("player")) do
            if k == a then nochDa = true end
        end
        wahr("8e der verbliebene Knopf ist der falsche", nochDa)
        -- Zweimal derselbe Token darf nicht doppelt eintragen.
        K8.Charakter(a, "player")
        pruefe("8e derselbe Token zweimal trägt doppelt ein",
            #K8.AlleZuEinheit("player"), vorher + 1)
        K8.Charakter(a, nil)
        K8.Charakter(b, nil)
        pruefe("8e die geleerten Knöpfe bleiben in der Zuordnung",
            #K8.AlleZuEinheit("player"), vorher)
    end
end

-- 8f. Nur ein Klickzustand, sonst löst jeder Klick zweimal aus
do
    local x = io.open(WURZEL .. "/Rahmen/Knopf.xml", "rb")
    local inhalt = x:read("*a"); x:close()
    local ruf = inhalt:match("RegisterForClicks%(([^%)]*)%)")
    if not ruf then melde("8f RegisterForClicks nicht gefunden")
    elseif ruf:find("AnyUp") and ruf:find("AnyDown") then
        melde("8f AnyUp und AnyDown zusammen -- jeder Klick loest zweimal aus")
    end
end

-- 8g. Die neue vierteilige Form wird ebenso gestellt
do
    local welt3 = {print = function() end, gruppe = 0}
    local S3 = Stube.Laden(WURZEL, DATEIEN, welt3)
    S3.kern.speicher.Laden()
    S3.kern.speicher.Teil("gruppe")["position"] = {"TOPRIGHT", "BOTTOMLEFT", 10, 20}
    local h3 = S3.rahmen.gruppe.Halter()
    local punkt, _, bezug, x, y = h3:GetPoint(1)
    pruefe("8g eigener Punkt", punkt, "TOPRIGHT")
    pruefe("8g Bezugspunkt", bezug, "BOTTOMLEFT")
    local tol = S3.kern.pixel.Faktor()
    if not x or math.abs(x - 10) > tol then melde("8g x falsch: " .. tostring(x)) end
    if not y or math.abs(y - 20) > tol then melde("8g y falsch: " .. tostring(y)) end
end

-- 8h. Texte müssen über den Balken liegen
--
-- Ein StatusBar ist ein eigener Rahmen, kein Zeichenlayer -- er deckt
-- alles zu, was auf derselben Fläche liegt. Der Name war deshalb
-- unsichtbar, obwohl er gesetzt war.
do
    local k8 = G.knoepfe[1]
    if not k8.ueber then melde("8h keine obere Ebene am Knopf") else
        if not (k8.ueber:GetFrameLevel() > k8.flaeche:GetFrameLevel()) then
            melde("8h obere Ebene liegt nicht über der Balkenfläche")
        end
        -- 0.54.0: der Balken kommt aus dem Modul. Vorher stand hier
        -- "if balken and ..." gegen knopf.teile.leben -- der Schlüssel
        -- gibt es nicht mehr, die Zeile war also stumm geworden und
        -- hätte den Fehler von 0.3.1 nicht mehr gefunden. Jetzt wird
        -- das Fehlen GEMELDET; den Eintrag legt Abschnitt 4 an.
        -- UND DER BALKEN HAENGT AN DER FLAECHE, nicht an der oberen
        -- Ebene. Das ist die Kette, auf die es ankommt: über liegt
        -- über fläche (die Zeile darüber), und der Balken hängt an
        -- fläche -- also liegt der Name über dem Balken.
        --
        -- VORHER STAND HIER EIN VERGLEICH DER RAHMENEBENEN. Der war
        -- in dieser Stube nicht zu stellen: ein frischer Rahmen erbt
        -- dort die Ebene seines Elternteils NICHT, GetFrameLevel gibt
        -- ohne SetFrameLevel immer 1. Der Vergleich 11 > 1 war wahr,
        -- ganz gleich, woran der Balken hing -- eine Gegenprobe, die
        -- ihn an knopf.ueber haengte, blieb grün. Eine Behauptung,
        -- die ihr Gegenteil nicht bemerkt, prüft nichts.
        --
        -- 0.54.0 macht die Frage außerdem erst interessant: der
        -- Balken ist ein Indikator und seine Ebene steht IM EINTRAG.
        -- Wer "ueber" wählt, legt ihn über den Namen -- das darf er,
        -- aber die Vorgabe des Katalogs ist "flaeche", und genau die
        -- wird hier gemessen.
        local balken = S.module.leben.Balken(k8)
        if not balken then
            melde("8h kein Lebensbalken -- der Vergleich sagt nichts")
        else
            pruefe("8h der Lebensbalken hängt nicht an der Fläche",
                balken:GetParent(), k8.flaeche)
        end
        -- und der Namensindikator muss wirklich dort hängen. Die
        -- Vorlage sagt ebene = "über"; wird das nicht abgebildet,
        -- verschwindet der Name wieder hinter dem Lebensbalken -- genau
        -- der Fehler, der 0.3.1 ausgelöst hat.
        for _, e in ipairs(k8.teile.indikatoren or {}) do
            if e.eintrag and e.eintrag.quelle == "name" and e.teil then
                -- UEBER DEN ZWISCHENRAHMEN (0.56.0): jeder
                -- Indikator hängt an einem eigenen Rahmen, dessen
                -- Rahmenebene seinen Platz in der Liste trägt. Das
                -- Elternteil ist damit der Zwischenrahmen, SEIN
                -- Elternteil der Ebenenrahmen.
                local band = e.teil.eltern
                    and e.teil.eltern.GetParent
                    and e.teil.eltern:GetParent()
                if band ~= k8.ueber then
                    melde("8h der Name hängt nicht an der oberen Ebene")
                end
            end
        end
    end
end

-------------------------------------------------
-- 9. Die SCHRIFTGROESSE eines Textindikators (0.9.4)
--
-- Bis 0.9.3 brachte das Schriftobjekt seine Größe mit und damit war
-- sie fest. Jetzt trägt der Eintrag ein zweites Feld, und 0 heißt
-- "Größe des Schriftobjekts".
--
-- Gemessen wird am FontString über GetFont (zweiter Rückgabewert, in
-- uiUnit), und das Schriftobjekt selbst muss dabei UNANGETASTET
-- bleiben: Blizzards TextSizeManager ruft SetFontHeight am OBJEKT und
-- ändert damit absichtlich jeden Text im Spiel. Genau das darf hier
-- nicht geschehen.
-------------------------------------------------
do
    local I9 = S.rahmen.indikator
    local V9 = S.kern.vorlage

    -- Zwei Schriftobjekte mit VERSCHIEDENER Größe. Ohne das zweite
    -- wäre "0 heißt Größe des Schriftobjekts" nicht von "0 heißt 12"
    -- zu unterscheiden -- und 12 ist die Größe, die die Attrappe
    -- überall vergibt.
    u["Game13Font"]._groesse = 18

    local halter = Stube.Attrappe("Frame", "SchriftProbe")
    local function Hoehe(teil)
        return (select(2, teil.region:GetFont()))
    end

    local e = V9.NeuerEintrag("probe")
    e.art = "text"
    pruefe("9 schriftGroesse fehlt im neuen Eintrag", e.schriftGroesse, 0)

    local teil = I9.Vorschau(halter, e, halter)
    wahr("9 kein Textteil", teil ~= nil and teil.region ~= nil)
    pruefe("9 bei 0 nicht die Größe des Schriftobjekts", Hoehe(teil), 12)

    -- Ein anderes Schriftobjekt, weiter 0: die GEMESSENE Größe folgt.
    e.schrift = "Game13Font"
    I9.Stellen(teil, e, halter)
    pruefe("9 bei 0 nicht die Größe des ZWEITEN Schriftobjekts",
        Hoehe(teil), 18)

    -- Eine eigene Größe gilt.
    e.schriftGroesse = 30
    I9.Stellen(teil, e, halter)
    pruefe("9 eigene Größe nicht angekommen", Hoehe(teil), 30)

    -- Und sie landet über SetFontHeight -- nicht über SetFont, das
    -- Datei und Flaggen mitnehmen müsste, und nicht über SetTextScale,
    -- das ein Faktor wäre.
    local gerufen = nil
    for _, ruf in ipairs(teil.region._rufe or {}) do
        if ruf.name == "SetFontHeight" then gerufen = ruf[1] end
        if ruf.name == "SetFont" or ruf.name == "SetTextScale" then
            melde("9 die Größe läuft über " .. ruf.name)
        end
    end
    pruefe("9 SetFontHeight nicht mit der eigenen Größe gerufen", gerufen, 30)

    -- DAS SCHRIFTOBJEKT BLEIBT, WIE ES WAR.
    pruefe("9 das Schriftobjekt wurde mitgeaendert",
        u["Game13Font"]._groesse, 18)
    pruefe("9 das andere Schriftobjekt wurde mitgeaendert",
        u["GameFontHighlightSmall"]._groesse, 12)

    -- Zurück auf 0: sofort wieder die Größe des Objekts. Das ist der
    -- Fall, der NICHT von selbst stimmt -- ob SetFontObject eine
    -- eigene Höhe abräumt, ist in keiner der beiden Dokus belegt.
    e.schriftGroesse = 0
    I9.Stellen(teil, e, halter)
    pruefe("9 zurück auf 0 bleibt die eigene Größe stehen",
        Hoehe(teil), 18)

    -- DER VORRAT: ein wiederverwendeter FontString darf die Größe des
    -- vorigen Eintrags nicht mitbringen.
    e.schriftGroesse = 44
    I9.Stellen(teil, e, halter)
    pruefe("9 Vorbereitung: 44 nicht gesetzt", Hoehe(teil), 44)
    I9.Loesen(teil)
    local e2 = V9.NeuerEintrag("zweiter")
    e2.art = "text"
    local teil2 = I9.Vorschau(halter, e2, halter)
    wahr("9 kein Teil aus dem Vorrat", teil2 == teil)
    pruefe("9 der Vorrat bringt die alte Größe mit", Hoehe(teil2), 12)

    -- GEGENPROBE 1: die Attrappe muss werfen, wo das Spiel wirft. Eine,
    -- die jede Höhe annimmt, liesse ein nil aus der Datenbank still
    -- durchlaufen -- und die Zeilen oben wären trotzdem grün.
    local reg = teil2.region
    pruefe("9 Gegenprobe: SetFontHeight nimmt nil an",
        pcall(reg.SetFontHeight, reg, nil), false)
    pruefe("9 Gegenprobe: SetFontHeight nimmt einen Text an",
        pcall(reg.SetFontHeight, reg, "gross"), false)

    -- GEGENPROBE 2: ein unsinniger Wert in der Datenbank darf nicht
    -- durchkommen. I.Stellen liest ihn über dieselbe Massfunktion wie
    -- Breite und Höhe -- also wird aus allem Unsinnigen eine 0 und
    -- damit die Größe des Schriftobjekts.
    e2.schriftGroesse = "sehr groß"
    local ok9 = pcall(I9.Stellen, teil2, e2, halter)
    pruefe("9 Gegenprobe: ein Text als Größe wirft", ok9, true)
    pruefe("9 Gegenprobe: ein Text als Größe kommt durch",
        Hoehe(teil2), 12)
    e2.schriftGroesse = -8
    I9.Stellen(teil2, e2, halter)
    pruefe("9 Gegenprobe: eine negative Größe kommt durch",
        Hoehe(teil2), 12)

    -- GEGENPROBE 3: und die Vorlage weist Unsinniges schon vorher ab --
    -- sonst stünde er überhaupt in SanaDB.
    local liste = V9.Indikatoren("spieler")
    local kennung = liste[1] and liste[1].kennung
    if not kennung then
        melde("9 keine Indikatoren in der Vorlage spieler")
    else
        pruefe("9 Vorlage nimmt eine Größe über dem Höchstwert",
            V9.Setzen("spieler", kennung, "schriftGroesse", 999), false)
        pruefe("9 Vorlage nimmt eine negative Größe",
            V9.Setzen("spieler", kennung, "schriftGroesse", -1), false)
        pruefe("9 Vorlage nimmt einen Text als Größe",
            V9.Setzen("spieler", kennung, "schriftGroesse", "gross"), false)
        pruefe("9 Vorlage weist eine gültige Größe ab",
            V9.Setzen("spieler", kennung, "schriftGroesse", 16), true)
        pruefe("9 Vorlage weist die 0 ab",
            V9.Setzen("spieler", kennung, "schriftGroesse", 0), true)
    end
end

-------------------------------------------------
-- 10. SIEBEN Vorlagen, eine je Rahmen (0.9.4, sieben seit 0.16.0)
--
-- Der Mangel, der das ausgelöst hat: "ich kann im Designer nur
-- Charakterrahmen und Gruppe auswählen, kein Ziel, ZielDesZiels und
-- Pet". Die Liste der Vorlagen MUSS also die Liste der Rahmen sein,
-- und zwar ohne Abschrift -- eine zweite Liste von Hand ist die
-- nächste, die beim Hinzufügen eines Rahmens vergessen wird.
-------------------------------------------------
do
    local V10 = S.kern.vorlage
    local Sp10 = S.kern.speicher

    pruefe("10 nicht sieben Vorlagenarten", #V10.ARTEN, 10)  -- 10 seit 0.137.0: boss
    pruefe("10 nicht so viele Arten wie Rahmen", #V10.ARTEN, #Sp10.RAHMEN)
    for i, rahmen in ipairs(Sp10.RAHMEN) do
        pruefe("10 Art " .. i .. " heißt nicht wie der Rahmen",
            V10.ARTEN[i], rahmen)
    end
    -- Eine KOPIE und nicht dieselbe Tabelle: wer an V.ARTEN etwas
    -- anhängt, soll nicht still Sp.RAHMEN verändern.
    pruefe("10 V.ARTEN ist dieselbe Tabelle wie Sp.RAHMEN",
        V10.ARTEN == Sp10.RAHMEN, false)

    -- Jede der sieben muss es wirklich geben, und jede muss eine
    -- EIGENE Liste haben.
    local gesehen = {}
    for _, art in ipairs(V10.ARTEN) do
        local v = V10.Holen(art)
        wahr("10 Vorlage " .. art .. " fehlt", type(v) == "table")
        if type(v) == "table" then
            local liste = v["indikatoren"]
            wahr("10 Vorlage " .. art .. " ohne Indikatorenliste",
                type(liste) == "table")
            if gesehen[liste] then
                melde("10 " .. art .. " teilt die Liste mit "
                    .. tostring(gesehen[liste]))
            end
            gesehen[liste] = art
        end
    end

    -- Die alte Art "charakter" darf es NICHT mehr geben: ein Aufrufer,
    -- der sie noch nennt, soll nichts finden statt eine siebte Vorlage
    -- anzulegen, die niemand anzeigt.
    pruefe("10 die alte Art charakter gibt es noch",
        V10.Holen("charakter"), nil)
    pruefe("10 eine erfundene Art wird angelegt", V10.Holen("erfunden"), nil)

    -- Die Vorgaben: ein Einzelrahmen bekommt Name UND Leben, ein
    -- Rahmen, den es vielfach gibt, nur den Namen -- wie bis 0.9.3,
    -- nur jetzt fünfmal gegen zweimal.
    local function Quellen(art)
        local satz = {}
        for _, e in ipairs(V10.Indikatoren(art)) do satz[e.quelle] = true end
        return satz
    end
    for _, art in ipairs(V10.ARTEN) do
        local q = Quellen(art)
        wahr("10 " .. art .. " ohne Namensindikator", q["name"] == true)
        if Sp10.IstEinzel(art) then
            wahr("10 " .. art .. " ohne Lebensindikator", q["leben"] == true)
        else
            pruefe("10 " .. art .. " hat einen Lebensindikator",
                q["leben"], nil)
        end
    end

    -- Und die Maße: Ziel des Ziels, Fokus und Begleiter sind kleiner
    -- als Spieler und Ziel -- derselbe Zuschnitt wie der Faktor 0.78
    -- bis 0.9.3, nur ohne zweite Quelle.
    pruefe("10 Spielervorlage nicht 140 breit", V10.Holen("spieler").breite, 140)
    pruefe("10 zielziel nicht kleiner", V10.Holen("zielziel").breite, 109)

    -- Und der Knopf nimmt SEINE Vorlage. Gegenprobe zur Trennung: ein
    -- Indikator nur in der Zielvorlage darf am Gruppenknopf nicht
    -- erscheinen.
    local k10 = G.knoepfe[1]
    if not k10 then
        melde("10 kein Gruppenknopf -- nicht gemessen")
    else
        pruefe("10 Gruppenknopf kennt seinen Rahmen nicht", k10.rahmen, "gruppe")
        pruefe("10 Gruppenknopf nimmt die falsche Vorlage",
            V10.ArtVon(k10), "gruppe")
        pruefe("10 knopf.art ist wieder da", k10.art, nil)

        wahr("10 Indikator in der Zielvorlage nicht angelegt",
            V10.Hinzufuegen("ziel", {kennung = "nurziel", art = "kasten",
                quelle = "fest", breite = 8, hoehe = 8}) ~= nil)
        S.module.indikatoren.Neu(k10)
        local gefunden = false
        for _, e in ipairs(k10.teile.indikatoren or {}) do
            if e.eintrag and e.eintrag.kennung == "nurziel" then gefunden = true end
        end
        pruefe("10 der Gruppenknopf nimmt die Zielvorlage mit",
            gefunden, false)
        -- Gegenprobe: in SEINER Vorlage kommt derselbe Indikator an.
        -- Ohne sie wäre die Zeile oben auch dann grün, wenn gar keine
        -- Indikatoren mehr gebaut würden.
        wahr("10 Indikator in der Gruppenvorlage nicht angelegt",
            V10.Hinzufuegen("gruppe", {kennung = "nurgruppe", art = "kasten",
                quelle = "fest", breite = 8, hoehe = 8}) ~= nil)
        S.module.indikatoren.Neu(k10)
        local eigen = false
        for _, e in ipairs(k10.teile.indikatoren or {}) do
            if e.eintrag and e.eintrag.kennung == "nurgruppe" then eigen = true end
        end
        wahr("10 der Gruppenknopf baut seine eigenen Indikatoren nicht",
            eigen)
        V10.Entfernen("ziel", "nurziel")
        V10.Entfernen("gruppe", "nurgruppe")
        S.module.indikatoren.Neu(k10)
    end
end

print(fehler == 0 and "rahmen_dry: alles gut" or ("rahmen_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
