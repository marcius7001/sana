--[[
Trockenlauf 0.22.0: das Portrait des Charakters (Module/Portrait.lua).

Geprüft wird der Weg, den das Spiel nimmt -- vom Ereignis bis zur
Textur auf dem Knopf:

  1. Beide Quellen sind angemeldet: in I.QUELLEN, im Register, mit
     Beispielwert, und in V.FELDER (sonst weist V.Setzen sie ab).
     Und sie tragen GENAU "symbol".
  2. Die zwei Katalogeintraege legen einen Eintrag an, der V.Pruefen
     in JEDEM Feld besteht.
  3. Das Bild kommt am Knopf an -- und zwar mit disableMasking = true.
  4. Der Rückfall greift: ohne die Funktion, wenn sie wirft, und
     wenn der Client die Einheit nicht kennt. Der Nutzerpfad gewinnt
     über Sanas eigenen.
  5. Das Klassensymbol: Datei UND Ausschnitt, und der Ausschnitt ist
     der von CLASS_ICON_TCOORDS.
  6. Eine UNLESBARE Klassenmarke wirft nicht und führt nicht zu
     einem falschen Symbol -- sie fällt auf das Einheitenbild.
     Dasselbe für eine Marke, die die Tabelle nicht kennt, und für
     einen Client ohne die Tabelle.
  7. Die Ereignisse kommen an: UNIT_PORTRAIT_UPDATE (mit Token) und
     PORTRAITS_UPDATED (OHNE Token -> JEDER Knopf).
  8. Die Vorschau zeigt das Bild des echten Charakters (seit 0.42.0)
     anzufassen.
  9. Der Vorrat: der Ausschnitt geht beim Lösen UND beim Wechsel der
     Quelle zurück auf die ganze Datei.

Umgebungsvariablen: TOC, KARG, LAUT.
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")

local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local LAUT = os.getenv("LAUT") == "1"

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

-- Stube.Ladeliste und nicht Stube.AusToc: steht die Datei schon in
-- der TOC (so ist es seit 0.22.0), bleibt sie an ihrem Platz; fehlt
-- sie dort, hängt die Liste sie ein. Damit läuft diese Prüfung
-- auch gegen einen Baum, in dem die TOC-Zeile verlorengegangen ist --
-- und sagt dann, woher die Datei kam.
local NEU = "Module/Portrait.lua"
local DAVOR = "Module/Ressourcenbalken.lua"
local DATEIEN, WOHER = Stube.Ladeliste(WURZEL, TOC, NEU, DAVOR)
if LAUT then print("   | " .. NEU .. ": " .. WOHER) end
pruefe("0 Module/Portrait.lua steht nicht in " .. TOC, WOHER, "in der TOC")

-- PRIEST aus CLASS_ICON_TCOORDS -- die Zahlen stehen in
-- Blizzard_SharedXML/SharedConstants.lua:27, in beiden Quellbaeumen
-- zeichengleich, und in Pruefung/stube.lua als Auszug.
local PRIEST = {0.49609375, 0.7421875, 0.25, 0.5}

local welt = {
    print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", klasse = "PRIEST", kraftTyp = 0, kraftToken = "MANA",
    zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER",
}

local S, u = Stube.Laden(WURZEL, DATEIEN, welt)

-- Feuern IN EINER BELIEBIGEN WELT. Die Nebenwelten (ein Client ohne
-- SetPortraitTexture, einer ohne CLASS_ICON_TCOORDS, einer ohne
-- PORTRAITS_UPDATED) brauchen ihr PLAYER_LOGIN genauso wie die
-- Hauptwelt -- ohne es stehen die Vorlagen nicht und es gibt keine
-- Knöpfe. Das war der erste Fehlschlag dieses Laufs.
local function FeuernIn(w, ereignis, ...)
    local n = 0
    for _, f in ipairs(w.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            local ok, err = pcall(f._skripte.OnEvent, f, ereignis, ...)
            if not ok then melde(ereignis .. " wirft: " .. tostring(err)) end
            n = n + 1
        end
    end
    return n
end

local function Feuern(ereignis, ...)
    return FeuernIn(welt, ereignis, ...)
end

-- Eine Nebenwelt laden und anmelden. Danach ist Stube.welt wieder die
-- Hauptwelt -- sonst liest die nächste Messung die falsche.
local function Nebenwelt(zusatz)
    local w = {print = function() end, gruppe = 5, leben = 70,
        lebenMax = 100, name = "Nolaf", klasse = "PRIEST",
        kraftTyp = 0, kraftToken = "MANA", zeiger = {0, 0},
        keineVorlagen = KARG, verbunden = true}
    for k, v in pairs(zusatz or {}) do w[k] = v end
    local SN, uN = Stube.Laden(WURZEL, DATEIEN, w)
    FeuernIn(w, "PLAYER_LOGIN")
    FeuernIn(w, "PLAYER_ENTERING_WORLD")
    return SN, w, uN
end

Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")

local I = S.rahmen.indikator
local V = S.kern.vorlage
local K = S.rahmen.knopf
local P = S.module.portrait
local MI = S.module.indikatoren
local D = S.oberflaeche and S.oberflaeche.designer

wahr("0 Module/Portrait.lua nicht geladen", type(P) == "table")
if type(P) ~= "table" then
    print("---- portrait_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

local ZWEI = {P.EINHEIT, P.KLASSE}
pruefe("0 die Quelle heißt nicht portrait", P.EINHEIT, "portrait")
pruefe("0 die Quelle heißt nicht portraitKlasse", P.KLASSE, "portraitKlasse")

-------------------------------------------------
-- 1. Angemeldet, und zwar in ALLEN Tabellen
--
-- "Angemeldet wird in DREI Tabellen zugleich" (Rahmen/Indikator.lua):
-- I.QUELLEN, die Pruefmenge und das Register. Dazu V.FELDER -- fehlt
-- die Quelle dort, weist V.Setzen sie ab und der Designer kann sie
-- nicht speichern.
-------------------------------------------------
local inListe = {}
for _, q in ipairs(I.QUELLEN) do inListe[q] = true end

local feldwerte = nil
for _, f in ipairs(V.FELDER) do if f.name == "quelle" then feldwerte = f.werte end end
local inFeldern = {}
for _, w in ipairs(feldwerte or {}) do inFeldern[w] = true end

for _, name in ipairs(ZWEI) do
    wahr("1 " .. name .. " nicht in I.QUELLEN", inListe[name] == true)
    wahr("1 " .. name .. " nicht im Register", I.quellen[name] ~= nil)
    pruefe("1 " .. name .. ": Beispielwert fehlt",
        type(I.Beispiel(name)), "string")
    wahr("1 " .. name .. " nicht in V.FELDER -- V.Setzen wuerde sie abweisen",
        inFeldern[name] == true)
    local probe = V.Hinzufuegen("gruppe", {kennung = "probe" .. name,
        art = "symbol"})
    if probe then
        pruefe("1 " .. name .. " lässt sich nicht setzen",
            V.Setzen("gruppe", probe.kennung, "quelle", name), true)
        V.Entfernen("gruppe", probe.kennung)
    end
    -- GENAU "symbol" und keine der vier anderen Arten. Ohne die
    -- Gegenrichtung wäre die Zeile auch wahr, wenn die Quelle für
    -- JEDE Art gelten würde (I.QuelleTraegt gibt ohne "arten" für
    -- alles ausser "auren" wahr).
    for _, art in ipairs(I.ARTEN) do
        pruefe("1 " .. name .. "/" .. art, I.QuelleTraegt(name, art),
            art == "symbol")
    end
end

-- Die Beispielwerte müssen VERSCHIEDEN sein -- zwei Quellen mit
-- demselben Wort sagen im Designer nichts über die Breite.
wahr("1 beide Beispielwerte sind gleich",
    I.Beispiel(P.EINHEIT) ~= I.Beispiel(P.KLASSE))

-- Die Ereignisse, die die Quellen anmelden. BEIDE und in beiden
-- Quellen -- das Klassensymbol fällt auf das Einheitenbild zurück.
for _, name in ipairs(ZWEI) do
    local e = I.QuellenEreignisse(name) or {}
    local karte = {}
    for _, n in ipairs(e) do karte[n] = true end
    wahr("1 " .. name .. ": UNIT_PORTRAIT_UPDATE fehlt",
        karte["UNIT_PORTRAIT_UPDATE"] == true)
    wahr("1 " .. name .. ": PORTRAITS_UPDATED fehlt",
        karte["PORTRAITS_UPDATED"] == true)
    pruefe("1 " .. name .. ": mehr Ereignisse als zwei", #e, 2)
    -- KEIN "alle" und KEIN "vorher": PORTRAITS_UPDATED trägt gar
    -- keine Nutzlast, und Module/Indikatoren.lua frischt dann von
    -- selbst jeden Knopf auf. Ein Merker, der nie den Unterschied
    -- macht, ist einer, den keine Gegenprobe trifft.
    pruefe("1 " .. name .. ": traegt \"alle\"", I.QuelleAlle(name), false)
    pruefe("1 " .. name .. ": traegt \"vorher\"", I.QuelleVorher(name), nil)
end

-- UND DER CLIENT ENTSCHEIDET. Ein Client, der ein Ereignis nicht
-- kennt, bekommt es nicht angemeldet -- gefragt wird
-- Kern/Faehigkeiten.EreignisGilt und nicht die Version.
do
    local SO, weltOhne = Nebenwelt({
        ungueltig = {["PORTRAITS_UPDATED"] = true}})
    local PO = SO.module.portrait
    wahr("1 ohne PORTRAITS_UPDATED: Modul nicht geladen", type(PO) == "table")
    if type(PO) == "table" then
        local e = PO.GueltigeEreignisse()
        pruefe("1 ohne PORTRAITS_UPDATED: Zahl der Ereignisse", #e, 1)
        pruefe("1 ohne PORTRAITS_UPDATED: das falsche bleibt uebrig", e[1],
            "UNIT_PORTRAIT_UPDATE")
    end
    Stube.welt = welt
end

-------------------------------------------------
-- 2. Die zwei Katalogeintraege
--
-- Dieselbe Behauptung wie in Pruefung/designer_dry.lua, Abschnitt 12,
-- und hier noch einmal für genau diese zwei: jeder Schlüssel ist
-- ein Feldname aus V.FELDER, und der angelegte Eintrag besteht
-- V.Pruefen in JEDEM Feld. Das ist die Behauptung, die 0.17.0 das
-- fehlende Feld "klassenfarbe" gefunden hat.
-------------------------------------------------
if type(D) ~= "table" or type(D.KATALOG) ~= "table" then
    melde("2 kein Katalog")
else
    local nachName = {}
    for _, feld in ipairs(V.FELDER) do nachName[feld.name] = feld end

    local gesucht = {[P.EINHEIT] = "Port" .. "r\195\164t (Charakter)",
                     [P.KLASSE] = "Port" .. "r\195\164t (Klasse)"}
    local gefunden = {}
    for _, e in ipairs(D.KATALOG) do
        local q = type(e.vorgabe) == "table" and e.vorgabe.quelle or nil
        if type(q) == "string" and gesucht[q] then
            gefunden[q] = true
            pruefe("2 " .. e.name .. ": falscher Anzeigename", e.name,
                gesucht[q])
            pruefe("2 " .. e.name .. ": falsche Art", e.vorgabe.art, "symbol")
            for schluessel in pairs(e.vorgabe) do
                if schluessel ~= "kennung" then
                    wahr("2 " .. e.name .. ": \"" .. tostring(schluessel)
                        .. "\" ist kein Feld aus V.FELDER",
                        nachName[schluessel] ~= nil)
                end
            end
            -- Angelegt wird über V.Hinzufuegen, genau wie
            -- D.AusKatalog es tut -- und dann besteht JEDES Feld.
            local neu = V.Hinzufuegen("fokus", e.vorgabe)
            wahr("2 " .. e.name .. ": nichts angelegt", type(neu) == "table")
            if type(neu) == "table" then
                for _, feld in ipairs(V.FELDER) do
                    wahr("2 " .. e.name .. ": Feld " .. feld.name
                        .. " besteht V.Pruefen nicht",
                        V.Pruefen(feld, neu[feld.name]))
                end
                for schluessel, wert in pairs(e.vorgabe) do
                    if schluessel ~= "kennung" and schluessel ~= "farbe" then
                        pruefe("2 " .. e.name .. ": " .. schluessel
                            .. " nicht übernommen", neu[schluessel], wert)
                    end
                end
                V.Entfernen("fokus", neu.kennung)
            end
        end
    end
    for quelle, name in pairs(gesucht) do
        wahr("2 der Katalog kennt \"" .. name .. "\" nicht",
            gefunden[quelle] == true)
    end
end

-------------------------------------------------
-- 3. Die Indikatoren am Knopf
-------------------------------------------------
-- Zwei Indikatoren in die Gruppenvorlage, einer je Quelle.
local KENNUNG = {}
for _, name in ipairs(ZWEI) do
    local neu = V.Hinzufuegen("gruppe", {
        kennung = "p_" .. name, art = "symbol", quelle = name,
        anker = "TOPLEFT", x = 2, y = -2, breite = 26, hoehe = 26,
        farbe = {1, 1, 1, 1}, an = true, wert = "",
    })
    wahr("3 " .. name .. ": Indikator nicht angelegt", type(neu) == "table")
    if type(neu) == "table" then
        KENNUNG[name] = neu.kennung
        pruefe("3 " .. name .. ": Quelle auf fest zurueckgefallen",
            neu.quelle, name)
    end
end

laeuft("3 LauscherStellen", MI.LauscherStellen)

local function Angemeldet(ereignis)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] then return true end
    end
    return false
end

wahr("3 UNIT_PORTRAIT_UPDATE ist nicht angemeldet",
    Angemeldet("UNIT_PORTRAIT_UPDATE"))
wahr("3 PORTRAITS_UPDATED ist nicht angemeldet",
    Angemeldet("PORTRAITS_UPDATED"))

-- UND DIE RUECKRICHTUNG: ein Ereignis, das BEIDE Quellen tragen, muss
-- BEIDE nennen. Solange dort EIN Name stand, gewann der, der zuletzt
-- eingetragen wurde -- und pairs ist ungeordnet.
do
    local function Quellen(ereignis)
        local karte = {}
        for _, q in ipairs(MI.QUELLEN_VON[ereignis] or {}) do karte[q] = true end
        return karte
    end
    for _, ereignis in ipairs({"UNIT_PORTRAIT_UPDATE", "PORTRAITS_UPDATED"}) do
        local q = Quellen(ereignis)
        wahr("3 " .. ereignis .. " nennt portrait nicht",
            q[P.EINHEIT] == true)
        wahr("3 " .. ereignis .. " nennt portraitKlasse nicht",
            q[P.KLASSE] == true)
    end
end

-- UND EIN LAUSCHER, HINTER DEM NICHTS STEHT, WIRD ABGEMELDET.
do
    for _, name in ipairs(ZWEI) do
        pruefe("3 " .. name .. " abschalten",
            V.Setzen("gruppe", KENNUNG[name], "an", false), true)
    end
    laeuft("3 LauscherStellen ohne Portrait", MI.LauscherStellen)
    wahr("3 UNIT_PORTRAIT_UPDATE bleibt angemeldet, obwohl niemand"
        .. " es braucht", not Angemeldet("UNIT_PORTRAIT_UPDATE"))
    wahr("3 PORTRAITS_UPDATED bleibt angemeldet, obwohl niemand es"
        .. " braucht", not Angemeldet("PORTRAITS_UPDATED"))
    for _, name in ipairs(ZWEI) do
        pruefe("3 " .. name .. " wieder an",
            V.Setzen("gruppe", KENNUNG[name], "an", true), true)
    end
    laeuft("3 LauscherStellen mit Portrait", MI.LauscherStellen)
    wahr("3 UNIT_PORTRAIT_UPDATE kommt nicht zurück",
        Angemeldet("UNIT_PORTRAIT_UPDATE"))
end

local knopf = S.rahmen.gruppe.knoepfe[1]
wahr("3 kein Knopf", knopf ~= nil)

local function TeilVon(k, kennung)
    for _, e in ipairs((k and k.teile.indikatoren) or {}) do
        if e.eintrag and e.eintrag.kennung == kennung then
            return e.teil, e.eintrag
        end
    end
    return nil
end

local TEIL, EINTRAG = {}, {}
for _, name in ipairs(ZWEI) do
    local teil, eintrag = TeilVon(knopf, KENNUNG[name])
    wahr("3 " .. name .. ": kein Teil am Knopf", teil ~= nil)
    TEIL[name] = teil
    EINTRAG[name] = eintrag
    if teil then
        pruefe("3 " .. name .. ": die Region ist keine Textur",
            teil.region._art, "Texture")
    end
end

if not (TEIL[P.EINHEIT] and TEIL[P.KLASSE] and knopf) then
    print("---- portrait_dry: " .. fehler .. " Fehler")
    os.exit(fehler > 0 and 1 or 0)
end

local function Bild(name)
    local r = TEIL[name].region
    return r._portrait and r._portrait[1] or nil
end
local function MaskeAus(name)
    local r = TEIL[name].region
    if r._portrait == nil then return nil end
    return r._portrait[2]
end
local function Textur(name) return TEIL[name].region._textur end
local function Coord(name) return TEIL[name].region._coord end
local function Leeren(name)
    local r = TEIL[name].region
    r._portrait, r._textur, r._coord = nil, nil, nil
end

-------------------------------------------------
-- 4. Das Bild kommt an -- und das Ereignis bringt es
--
-- Gemessen wird AN DER REGION und nach einem Feuern, nicht nach
-- einem eigenen Aufruf der Füllfunktion. Sonst wäre geprüft, dass
-- Module/Portrait.lua rechnet, und nicht, dass das Ereignis dort
-- ankommt.
-------------------------------------------------
Leeren(P.EINHEIT)
pruefe("4 UNIT_PORTRAIT_UPDATE erreicht niemanden",
    Feuern("UNIT_PORTRAIT_UPDATE", "player") > 0, true)
pruefe("4 das Bild der Einheit kommt nicht an", Bild(P.EINHEIT), "player")
-- disableMasking = true. Begründung in Module/Portrait.lua.
pruefe("4 die Maske ist nicht abgeschaltet", MaskeAus(P.EINHEIT), true)
-- UND DER RUECKFALL IST WEG: die Fläche trägt das Bild der Einheit
-- und nicht mehr den Pfad von vorhin. Ohne diese Zeile wäre "das
-- Bild kommt an" auch wahr, wenn der Rückfall darüber laege.
pruefe("4 der Rueckfallpfad steht noch da", Textur(P.EINHEIT), nil)

-- UND DIE AUSKUNFT, DIE DER SETZER GIBT, ist true und nicht nil.
--
-- Das ist der Unterschied zwischen W.Gelingt und W.Ruf, und ohne
-- diese zwei Zeilen ist er NICHT MESSBAR: SetPortraitTexture hat
-- keinen Returns-Block, gibt also nichts zurück, und ein
-- W.Ruf(...) ~= nil wäre auf einem GELUNGENEN Aufruf falsch. Genau
-- der Fund aus 0.4.0 (LuaCurveObject:SetType), nur an einer neuen
-- Funktion -- und die Gegenprobe darauf (M09) schlug zuerst NICHT
-- an, weil niemand die Auskunft las.
pruefe("4 der Setzer meldet keinen Erfolg",
    P.EinheitenbildSetzen(TEIL[P.EINHEIT], "player"), true)
welt.portraitWirft = true
pruefe("4 der Setzer meldet Erfolg, obwohl der Aufruf wirft",
    P.EinheitenbildSetzen(TEIL[P.EINHEIT], "player"), false)
welt.portraitWirft = nil
-- UND EIN GEHEIMER TOKEN REISST NICHTS MIT. Sana gibt dort heute
-- immer seine eigene Zeichenkette aus Rahmen/Knopf.lua hinein, nie
-- einen Spielwert -- aber SetPortraitTexture trägt
-- SecretArguments = "AllowedWhenUntainted", und ein verfaelschter
-- Aufrufer, der einen Geheimwert abliefert, bekommt einen Lua-Fehler.
-- W.Gelingt muss ihn fangen und der Rückfall stehenbleiben. Ohne
-- diese Zeile wäre das Werfen der Attrappe unbelegt (Gegenprobe
-- M40).
pruefe("4 der Setzer meldet Erfolg auf einem geheimen Token",
    P.EinheitenbildSetzen(TEIL[P.EINHEIT], "GEHEIM"), false)
-- Und dasselbe für das Klassensymbol -- auch SetTexCoord hat keinen
-- Returns-Block.
pruefe("6 der Klassensetzer meldet keinen Erfolg",
    P.KlassensymbolSetzen(TEIL[P.KLASSE], "PRIEST"), true)
pruefe("6 der Klassensetzer meldet Erfolg auf einer geheimen Marke",
    P.KlassensymbolSetzen(TEIL[P.KLASSE], "GEHEIM"), false)
pruefe("6 der Klassensetzer meldet Erfolg auf einer unbekannten Klasse",
    P.KlassensymbolSetzen(TEIL[P.KLASSE], "DRUID"), false)

-- PORTRAITS_UPDATED TRAEGT KEINEN TOKEN und muss trotzdem ankommen.
-- Das ist der Fund aus 0.18.0: bis dahin endete so ein Ereignis in
-- einer leeren Liste und es geschah schlicht nichts.
Leeren(P.EINHEIT)
pruefe("4 PORTRAITS_UPDATED erreicht niemanden",
    Feuern("PORTRAITS_UPDATED") > 0, true)
pruefe("4 PORTRAITS_UPDATED bringt das Bild nicht", Bild(P.EINHEIT), "player")

-- UND ZWAR AN JEDEN KNOPF, nicht nur an den ersten.
do
    local knoepfe = S.rahmen.gruppe.knoepfe
    wahr("4 weniger als zwei Gruppenknoepfe", #knoepfe >= 2)
    local zweiter = knoepfe[2]
    local teil2 = zweiter and TeilVon(zweiter, KENNUNG[P.EINHEIT])
    wahr("4 kein Teil am zweiten Knopf", teil2 ~= nil)
    if teil2 then
        teil2.region._portrait = nil
        Feuern("PORTRAITS_UPDATED")
        wahr("4 der zweite Knopf bekommt kein Bild",
            teil2.region._portrait ~= nil)
    end
end

-------------------------------------------------
-- 5. Der Rückfall
--
-- DREI LAGEN, und jede ist eine andere: die Funktion FEHLT, die
-- Funktion WIRFT, und der Client KENNT DIE EINHEIT NICHT. In allen
-- drei muss ein Bild dastehen -- "erst die Rueckfalltextur, dann der
-- Versuch".
-------------------------------------------------
pruefe("5 die Rueckfalldatei ist nicht Blizzards Fragezeichen",
    P.RUECKFALL_DATEI, "Interface\\Icons\\INV_Misc_QuestionMark")

-- a) die Funktion wirft
welt.portraitWirft = true
Leeren(P.EINHEIT)
Feuern("UNIT_PORTRAIT_UPDATE", "player")
pruefe("5 wirft: kein Bild der Einheit erwartet", Bild(P.EINHEIT), nil)
pruefe("5 wirft: der Rückfall steht nicht", Textur(P.EINHEIT),
    P.RUECKFALL_DATEI)
welt.portraitWirft = nil

-- b) der Nutzerpfad gewinnt über Sanas eigenen
welt.portraitWirft = true
pruefe("5 eigenen Pfad setzen",
    V.Setzen("gruppe", KENNUNG[P.EINHEIT], "wert",
        "Interface\\Icons\\INV_Misc_Bomb_01"), true)
Leeren(P.EINHEIT)
-- Die Vorlage hat sich geändert: die Teile sind neu gebaut.
TEIL[P.EINHEIT] = TeilVon(knopf, KENNUNG[P.EINHEIT])
Leeren(P.EINHEIT)
Feuern("UNIT_PORTRAIT_UPDATE", "player")
pruefe("5 der eigene Pfad gilt nicht", Textur(P.EINHEIT),
    "Interface\\Icons\\INV_Misc_Bomb_01")
pruefe("5 Pfad zurück",
    V.Setzen("gruppe", KENNUNG[P.EINHEIT], "wert", ""), true)
TEIL[P.EINHEIT] = TeilVon(knopf, KENNUNG[P.EINHEIT])
welt.portraitWirft = nil

-- c) der Client kennt die Einheit nicht
welt.vorhanden = {["player"] = false}
Leeren(P.EINHEIT)
Feuern("UNIT_PORTRAIT_UPDATE", "player")
pruefe("5 unbekannte Einheit: doch ein Bild", Bild(P.EINHEIT), nil)
pruefe("5 unbekannte Einheit: der Rückfall steht nicht",
    Textur(P.EINHEIT), P.RUECKFALL_DATEI)
welt.vorhanden = nil

-- d) die Funktion FEHLT ganz -- eigene Welt, denn das entscheidet
--    sich beim Laden.
do
    local SO = Nebenwelt({ohnePortrait = true})
    local VO = SO.kern.vorlage
    local PO = SO.module.portrait
    wahr("5 ohne SetPortraitTexture: Modul nicht geladen",
        type(PO) == "table")
    if type(PO) == "table" then
        local neu = VO.Hinzufuegen("gruppe", {kennung = "p_ohne",
            art = "symbol", quelle = PO.EINHEIT, anker = "TOPLEFT",
            x = 0, y = 0, breite = 26, hoehe = 26, farbe = {1, 1, 1, 1},
            an = true, wert = ""})
        wahr("5 ohne SetPortraitTexture: Indikator nicht angelegt",
            type(neu) == "table")
        local k2 = SO.rahmen.gruppe.knoepfe[1]
        local t2 = k2 and TeilVon(k2, neu and neu.kennung)
        wahr("5 ohne SetPortraitTexture: kein Teil", t2 ~= nil)
        if t2 then
            pruefe("5 ohne SetPortraitTexture: doch ein Bild",
                t2.region._portrait, nil)
            pruefe("5 ohne SetPortraitTexture: der Rückfall steht nicht",
                t2.region._textur, PO.RUECKFALL_DATEI)
        end
    end
    Stube.welt = welt
end

-------------------------------------------------
-- 6. Das Klassensymbol
-------------------------------------------------
pruefe("6 die Klassendatei ist nicht UI-Classes-Circles",
    P.KLASSEN_DATEI, "Interface\\TargetingFrame\\UI-Classes-Circles")

welt.klasse = "PRIEST"
Leeren(P.KLASSE)
Feuern("UNIT_PORTRAIT_UPDATE", "player")
pruefe("6 die Klassendatei steht nicht da", Textur(P.KLASSE),
    P.KLASSEN_DATEI)
pruefe("6 das Einheitenbild liegt darüber", Bild(P.KLASSE), nil)
do
    local c = Coord(P.KLASSE) or {}
    for i = 1, 4 do
        pruefe("6 Ausschnitt " .. i .. " ist nicht der von PRIEST",
            c[i], PRIEST[i])
    end
end

-- GEGENPROBE: eine ANDERE Klasse gibt einen ANDEREN Ausschnitt.
-- Ohne sie wäre die Zeile oben auch wahr, wenn der Ausschnitt fest
-- verdrahtet wäre.
welt.klasse = "MAGE"
Leeren(P.KLASSE)
Feuern("UNIT_PORTRAIT_UPDATE", "player")
do
    local c = Coord(P.KLASSE) or {}
    pruefe("6 MAGE bekommt den Ausschnitt von PRIEST", c[1] == PRIEST[1],
        false)
    pruefe("6 MAGE: linker Rand", c[1], 0.25)
    pruefe("6 MAGE: rechter Rand", c[2], 0.49609375)
end

-- UND KLEINSCHREIBUNG TRAEGT AUCH -- string.upper wie Blizzard selbst
-- (PortraitFrame.lua:69). Ein Client, der die Marke klein liefert,
-- soll das Symbol trotzdem bekommen und nicht in den Rückfall.
welt.klasse = "priest"
Leeren(P.KLASSE)
Feuern("UNIT_PORTRAIT_UPDATE", "player")
pruefe("6 eine kleingeschriebene Marke fällt durch", Textur(P.KLASSE),
    P.KLASSEN_DATEI)
pruefe("6 kleingeschrieben: falscher Ausschnitt",
    (Coord(P.KLASSE) or {})[1], PRIEST[1])
welt.klasse = "PRIEST"

-------------------------------------------------
-- 7. Eine UNLESBARE Klassenmarke
--
-- Sie darf NICHT werfen (ein Geheimwert als Tabellenschlüssel tut
-- das) und NICHT zu einem falschen Symbol führen. Gemessen werden
-- beide Haelften getrennt:
--
--   a) der Lauf wirft nicht             -> Feuern meldet keinen Wurf
--   b) kein Ausschnitt ist gesetzt      -> Coord bleibt auf 0/1/0/1
--   c) die Klassendatei steht NICHT da  -> kein falsches Symbol
--   d) das Einheitenbild ist da         -> der Rückfall hat gegriffen
--   e) W.Lesbar WURDE GEFRAGT           -> issecretvalue hat den Wert
--                                          gesehen. Ohne diese Zeile
--                                          wäre b) bis d) auch wahr,
--                                          wenn der Riegel ein
--                                          type()-Vergleich wäre --
--                                          und der wirft im Spiel
--                                          nicht, schlägt aber auch
--                                          nicht fehl.
-------------------------------------------------
welt.klasse = "GEHEIM"
welt.gefragt = {}
Leeren(P.KLASSE)
Feuern("UNIT_PORTRAIT_UPDATE", "player")
pruefe("7 geheime Marke: die Klassendatei steht doch da",
    Textur(P.KLASSE) == P.KLASSEN_DATEI, false)
pruefe("7 geheime Marke: kein Einheitenbild", Bild(P.KLASSE), "player")
do
    local c = Coord(P.KLASSE) or {}
    pruefe("7 geheime Marke: Ausschnitt links", c[1], 0)
    pruefe("7 geheime Marke: Ausschnitt rechts", c[2], 1)
    pruefe("7 geheime Marke: Ausschnitt unten", c[3], 0)
    pruefe("7 geheime Marke: Ausschnitt oben", c[4], 1)
end
wahr("7 die geheime Marke ist nicht durch W.Lesbar gegangen",
    (welt.gefragt["GEHEIM"] or 0) > 0)
welt.klasse = "PRIEST"
welt.gefragt = nil

-- UND EINE MARKE, DIE DIE TABELLE NICHT KENNT. Das ist nicht
-- derselbe Fall: hier ist der Wert LESBAR, nur eben nicht in
-- CLASS_ICON_TCOORDS -- eine neue Klasse auf einem Client, dessen
-- Tabelle noch alt ist. Pruefung/stube.lua lässt "DRUID" eigens
-- weg, damit diese Lage herstellbar ist.
welt.klasse = "DRUID"
Leeren(P.KLASSE)
Feuern("UNIT_PORTRAIT_UPDATE", "player")
pruefe("7 unbekannte Klasse: die Klassendatei steht doch da",
    Textur(P.KLASSE) == P.KLASSEN_DATEI, false)
pruefe("7 unbekannte Klasse: kein Einheitenbild", Bild(P.KLASSE), "player")
pruefe("7 unbekannte Klasse: Ausschnitt gesetzt",
    (Coord(P.KLASSE) or {})[1], 0)
welt.klasse = "PRIEST"

-- UND EIN EINTRAG IN DER TABELLE, DEM EINE ZAHL FEHLT. Das ist
-- wieder eine andere Lage: der Schlüssel IST da, nur sein Inhalt
-- taugt nicht. Geprüft wird sie, weil Module/Portrait.lua dafür
-- KEINEN eigenen Riegel hat -- SetTexCoord wirft (alle vier
-- Argumente Nilable = false), Ausschnitt() fängt das, und der
-- Rückfall greift. Ohne diese Zeilen wäre jener weggenommene
-- Riegel unbelegt.
do
    local echt = u.CLASS_ICON_TCOORDS["PALADIN"]
    u.CLASS_ICON_TCOORDS["PALADIN"] = {0, 0.25, 0.5}
    welt.klasse = "PALADIN"
    Leeren(P.KLASSE)
    pruefe("7 kaputter Tabelleneintrag: der Setzer meldet Erfolg",
        P.KlassensymbolSetzen(TEIL[P.KLASSE], "PALADIN"), false)
    Leeren(P.KLASSE)
    Feuern("UNIT_PORTRAIT_UPDATE", "player")
    pruefe("7 kaputter Eintrag: kein Einheitenbild", Bild(P.KLASSE),
        "player")
    u.CLASS_ICON_TCOORDS["PALADIN"] = echt
    welt.klasse = "PRIEST"
end

-- UND DER DRITTE FALL: die Klassendatei LAESST SICH setzen, der
-- AUSSCHNITT aber nicht. Dann stuende die Streifengrafik aller
-- vierzehn Klassensymbole ohne Ausschnitt im Indikator -- also
-- vierzehn Gesichter in einem 26 x 26 großen Kästchen. Der
-- Rückfall muss auch das abfangen.
welt.texCoordWirft = true
Leeren(P.KLASSE)
Feuern("UNIT_PORTRAIT_UPDATE", "player")
pruefe("7 Ausschnitt gesperrt: die Streifengrafik steht da",
    Textur(P.KLASSE) == P.KLASSEN_DATEI, false)
pruefe("7 Ausschnitt gesperrt: kein Einheitenbild", Bild(P.KLASSE),
    "player")
-- UND WAS DASTEHT, WENN AUCH DAS EINHEITENBILD NICHT ZU HABEN IST:
-- das Rueckfallbild. Ohne diese Hälfte wäre die Zeile oben auch
-- wahr, wenn der Rückfall nach dem gescheiterten Ausschnitt gar
-- nicht neu gesetzt würde -- SetPortraitTexture ueberschreibt die
-- Fläche ja ohnehin.
welt.portraitWirft = true
Leeren(P.KLASSE)
Feuern("UNIT_PORTRAIT_UPDATE", "player")
pruefe("7 Ausschnitt gesperrt und kein Bild: die Streifengrafik steht da",
    Textur(P.KLASSE) == P.KLASSEN_DATEI, false)
pruefe("7 Ausschnitt gesperrt und kein Bild: der Rückfall steht nicht",
    Textur(P.KLASSE), P.RUECKFALL_DATEI)
welt.portraitWirft = nil
welt.texCoordWirft = nil

-- UND EIN CLIENT GANZ OHNE DIE TABELLE.
do
    local SO, _, uO = Nebenwelt({ohneKlassenCoords = true})
    local VO = SO.kern.vorlage
    local PO = SO.module.portrait
    if type(PO) == "table" then
        local neu = VO.Hinzufuegen("gruppe", {kennung = "p_ohnetab",
            art = "symbol", quelle = PO.KLASSE, anker = "TOPLEFT",
            x = 0, y = 0, breite = 26, hoehe = 26, farbe = {1, 1, 1, 1},
            an = true, wert = ""})
        local k2 = SO.rahmen.gruppe.knoepfe[1]
        local t2 = k2 and TeilVon(k2, neu and neu.kennung)
        wahr("7 ohne CLASS_ICON_TCOORDS: kein Teil", t2 ~= nil)
        if t2 then
            pruefe("7 ohne CLASS_ICON_TCOORDS: die Klassendatei steht da",
                t2.region._textur == PO.KLASSEN_DATEI, false)
            pruefe("7 ohne CLASS_ICON_TCOORDS: kein Einheitenbild",
                t2.region._portrait and t2.region._portrait[1] or nil,
                "player")
        end
        -- UND DIE VORSCHAU. SEIT 0.42.0 HAT SIE EINEN CHARAKTER:
        -- I.VorschauCharakter bildet die Vorlagenart auf eine Einheit
        -- ab ("gruppe" -> "player"), damit der Designer den Spieler
        -- vor dem Bildschirm zeigt und nicht Nolaf Sturmklinge.
        --
        -- HIER STAND BIS DAHIN DAS GEGENTEIL ("die Vorschau hat einen
        -- Charakter angefasst" war der Fehler). Die Prüfung ist
        -- geblieben und hat ihr Vorzeichen gewechselt -- die
        -- Anforderung hat sich geändert, nicht die Frage: es muss
        -- ein Bild dastehen, sonst zeigt der Designer eine leere
        -- Fläche, und das sieht aus wie ein kaputter Indikator.
        local halterO = uO.CreateFrame("Frame", nil, uO.UIParent)
        local vorschau = SO.rahmen.indikator.Vorschau(halterO,
            {kennung = "v_ohnetab", art = "symbol", quelle = PO.KLASSE,
             anker = "TOPLEFT", x = 0, y = 0, breite = 26, hoehe = 26,
             farbe = {1, 1, 1, 1}, an = true, wert = "",
             ebene = "ueber"}, halterO, "gruppe")
        wahr("7 ohne CLASS_ICON_TCOORDS: keine Vorschau", vorschau ~= nil)
        if vorschau then
            pruefe("7 ohne CLASS_ICON_TCOORDS: die Vorschau holt kein"
                .. " Einheitenbild",
                vorschau.region._portrait and vorschau.region._portrait[1]
                    or nil, "player")
            wahr("7 ohne CLASS_ICON_TCOORDS: die Vorschau ist leer"
                .. " -- weder Einheitenbild noch Rueckfall",
                vorschau.region._portrait ~= nil
                or vorschau.region._textur ~= nil)
        end
    end
    Stube.welt = welt
end

-- UND DAS ALPHA MUSS AUF 1 STEHEN. Ein Teil aus dem Vorrat kann von
-- seinem Vormieter eine 0 tragen -- Module/Zustand.lua setzt bei
-- "nichts zu zeigen" das Alpha auf 0, und Rahmen/Indikator.lua kann
-- eine Texture nicht löschen. Ein Portrait, das unsichtbar bleibt,
-- sieht aus wie "Indikator fehlt" und lässt sich nur im Vorrat
-- erklären. Über Alpha und nie über Show: ein Show auf einem Kind
-- des geschützten Knopfes ist im Kampf gesperrt.
for _, name in ipairs(ZWEI) do
    TEIL[name].region._alpha = 0
    Feuern("UNIT_PORTRAIT_UPDATE", "player")
    pruefe("7 " .. name .. ": das Alpha bleibt auf 0",
        TEIL[name].region._alpha, 1)
end

-------------------------------------------------
-- 8. Die Vorschau des Designers
--
-- SEIT 0.42.0 FASST SIE EINEN CHARAKTER AN, und zwar den, den die
-- Vorlagenart meint ("gruppe" -> "player"). Gemeldet war: "das
-- Template vom Designer aktualisiert nicht den Namen des aktuellen
-- Charakters" -- und was für den Namen gilt, gilt für das Portrait
-- genauso.
--
-- DIE ZAEHLUNG BLEIBT und wechselt nur ihr Vorzeichen: UnitClassBase
-- und SetPortraitTexture bekommen eine Hülle, die mitschreibt. Sie
-- war früher der Beleg, dass die Vorschau NICHT liest; sie ist
-- jetzt der Beleg, dass sie es TUT. Ohne sie wäre "die Vorschau
-- zeigt ein Bild" auch wahr, wenn das Bild aus dem Beispielsatz
-- käme.
-------------------------------------------------
do
    local rufe = {klasse = 0, portrait = 0}
    local echtKlasse = u.UnitClassBase
    local echtPortrait = u.SetPortraitTexture
    u.UnitClassBase = function(...)
        rufe.klasse = rufe.klasse + 1
        return echtKlasse(...)
    end
    u.SetPortraitTexture = function(...)
        rufe.portrait = rufe.portrait + 1
        return echtPortrait(...)
    end

    local halter = u.CreateFrame("Frame", nil, u.UIParent)
    for _, name in ipairs(ZWEI) do
        local eintrag = {kennung = "v_" .. name, art = "symbol",
            quelle = name, anker = "TOPLEFT", x = 0, y = 0,
            breite = 26, hoehe = 26, farbe = {1, 1, 1, 1}, an = true,
            wert = "", ebene = "ueber"}
        local teil = I.Vorschau(halter, eintrag, halter, "gruppe")
        wahr("8 " .. name .. ": keine Vorschau", teil ~= nil)
        if teil then
            if name == P.EINHEIT then
                pruefe("8 " .. name .. ": die Vorschau holt kein Bild"
                    .. " der echten Einheit",
                    teil.region._portrait and teil.region._portrait[1]
                        or nil, "player")
            else
                pruefe("8 " .. name .. ": nicht die Klassendatei",
                    teil.region._textur, P.KLASSEN_DATEI)
                -- DIE ECHTE KLASSE DER WELT, nicht mehr die der
                -- Beispielklasse -- welt.klasse ist hier PRIEST, die
                -- Zahlen sind also dieselben. Dass sie aus dem
                -- Charakter kommen und nicht aus dem Beispiel, hält
                -- die Zaehlung unten fest.
                local c = teil.region._coord or {}
                for i = 1, 4 do
                    pruefe("8 " .. name .. ": Ausschnitt " .. i
                        .. " ist nicht der der gelesenen Klasse",
                        c[i], PRIEST[i])
                end
            end
            I.Loesen(teil)
        end
    end
    wahr("8 die Vorschau hat UnitClassBase NICHT gerufen"
        .. " -- dann kommt der Ausschnitt oben aus dem Beispiel",
        rufe.klasse > 0)
    wahr("8 die Vorschau hat SetPortraitTexture NICHT gerufen"
        .. " -- dann steht kein Bild der echten Einheit da",
        rufe.portrait > 0)
    pruefe("8 die Beispielklasse ist nicht PRIEST", P.BEISPIEL_KLASSE,
        "PRIEST")

    u.UnitClassBase = echtKlasse
    u.SetPortraitTexture = echtPortrait
end

-------------------------------------------------
-- 9. Der Vorrat: der Ausschnitt muss zurück
--
-- Rahmen/Indikator.lua kann eine Texture nicht löschen und hält
-- einen Vorrat. Ein Teil, auf dem ein Klassenausschnitt stehengeblieben
-- ist, zeigte beim nächsten Mal ein Viertel irgendeiner anderen
-- Grafik -- derselbe Fehler wie die Scheitelfarbe bei
-- Module/Aggro.lua, und er sieht aus wie "Indikator fehlt".
--
-- ZWEI WEGE, und beide werden gebraucht:
--   a) I.Loesen (der Indikator wird weggenommen)
--   b) der Wechsel der QUELLE auf demselben Teil
-------------------------------------------------
do
    local halter = u.CreateFrame("Frame", nil, u.UIParent)
    local eintrag = {kennung = "vorrat1", art = "symbol",
        quelle = P.KLASSE, anker = "TOPLEFT", x = 0, y = 0,
        breite = 26, hoehe = 26, farbe = {1, 1, 1, 1}, an = true,
        wert = "", ebene = "ueber"}
    local teil = I.Vorschau(halter, eintrag, halter, "gruppe")
    wahr("9 keine Vorschau", teil ~= nil)
    if teil then
        pruefe("9 kein Ausschnitt gesetzt", (teil.region._coord or {})[1],
            PRIEST[1])
        -- a) Lösen
        I.Loesen(teil)
        do
            local c = teil.region._coord or {}
            pruefe("9 nach dem Lösen: Ausschnitt links", c[1], 0)
            pruefe("9 nach dem Lösen: Ausschnitt rechts", c[2], 1)
            pruefe("9 nach dem Lösen: Ausschnitt unten", c[3], 0)
            pruefe("9 nach dem Lösen: Ausschnitt oben", c[4], 1)
        end

        -- b) Dasselbe Teil aus dem Vorrat, jetzt mit der ANDEREN
        --    Quelle. Es MUSS dasselbe Teil sein -- sonst prüft diese
        --    Hälfte nichts.
        teil.region._coord = {PRIEST[1], PRIEST[2], PRIEST[3], PRIEST[4]}
        local zwei = {kennung = "vorrat2", art = "symbol",
            quelle = P.EINHEIT, anker = "TOPLEFT", x = 0, y = 0,
            breite = 26, hoehe = 26, farbe = {1, 1, 1, 1}, an = true,
            wert = "", ebene = "ueber"}
        local teil2 = I.Vorschau(halter, zwei, halter, "gruppe")
        pruefe("9 der Vorrat gibt ein anderes Teil heraus", teil2, teil)
        if teil2 then
            local c = teil2.region._coord or {}
            pruefe("9 nach dem Quellenwechsel: Ausschnitt links", c[1], 0)
            pruefe("9 nach dem Quellenwechsel: Ausschnitt rechts", c[2], 1)
            pruefe("9 nach dem Quellenwechsel: Ausschnitt unten", c[3], 0)
            pruefe("9 nach dem Quellenwechsel: Ausschnitt oben", c[4], 1)
            I.Loesen(teil2)
        end
    end
end

-------------------------------------------------
-- 10. Die unsinnigen Kombinationen tun NICHTS und werfen NICHT
--
-- Der Designer lässt sie nicht wählen (Abschnitt 1), aber SanaDB
-- kann nach einem Absturz alles enthalten -- und ein von Hand
-- verbogener Eintrag darf keinen Lua-Fehler geben.
-------------------------------------------------
do
    local halter = u.CreateFrame("Frame", nil, u.UIParent)
    for _, art in ipairs({"text", "kasten", "rahmen"}) do
        for _, name in ipairs(ZWEI) do
            local eintrag = {kennung = "krumm", art = art, quelle = name,
                anker = "TOPLEFT", x = 0, y = 0, breite = 26, hoehe = 26,
                farbe = {1, 1, 1, 1}, an = true, wert = "",
                ebene = "ueber"}
            local teil = I.Anlegen(halter, eintrag)
            wahr("10 " .. art .. "/" .. name .. ": nichts angelegt",
                teil ~= nil)
            if teil then
                -- FRISCH MESSEN. Das Teil kommt aus dem Vorrat, und
                -- I.Loesen hat dort im vorigen Durchlauf den
                -- Ausschnitt auf 0/1/0/1 gesetzt -- eine Spur, die
                -- nicht von diesem Durchlauf stammt.
                teil.region._textur, teil.region._coord = nil, nil
                teil.region._portrait = nil
                laeuft("10 " .. art .. "/" .. name .. " mit Charakter",
                    I.Fuellen, teil, eintrag, "player", "gruppe")
                laeuft("10 " .. art .. "/" .. name .. " ohne Charakter",
                    I.Fuellen, teil, eintrag, nil, "gruppe")
                -- UND ES IST WIRKLICH NICHTS GESCHEHEN.
                --
                -- DREI MESSUNGEN UND NICHT EINE, und die erste allein
                -- genügt NICHT: ein Frame oder ein FontString in
                -- SetPortraitTexture wirft, und W.Gelingt fängt das
                -- -- "kein Bild" wäre also auch wahr, wenn die
                -- Weiche auf die Art fehlte. Genau das hat die
                -- Gegenprobe M22 zuerst gezeigt. Messbar ist, dass
                -- auf der falschen Region AUCH KEINE Rueckfalltextur
                -- und KEIN Ausschnitt landet: der Mitschreiber nimmt
                -- SetTexture auf jedem Objekt an, im Spiel ist es auf
                -- einem FontString ein Fehler.
                pruefe("10 " .. art .. "/" .. name .. ": doch ein Bild",
                    teil.region._portrait, nil)
                pruefe("10 " .. art .. "/" .. name .. ": doch eine Textur",
                    teil.region._textur, nil)
                pruefe("10 " .. art .. "/" .. name .. ": doch ein Ausschnitt",
                    teil.region._coord, nil)
                I.Loesen(teil)
            end
        end
    end
end

-------------------------------------------------
-- 11. Der Bericht füllt sich
-------------------------------------------------
do
    local ok, zeilen = pcall(P.Bericht)
    wahr("11 der Bericht wirft", ok)
    if ok then
        wahr("11 der Bericht ist leer", type(zeilen) == "table"
            and #zeilen > 0)
        local text = table.concat(zeilen or {}, "\n")
        wahr("11 der Bericht nennt SetPortraitTexture nicht",
            text:find("SetPortraitTexture", 1, true) ~= nil)
        wahr("11 der Bericht nennt die Klassenmarke nicht",
            text:find("Klassenmarke", 1, true) ~= nil)
        pruefe("11 der Bericht meldet nicht beide Quellen angemeldet",
            text:find("angemeldet: 2 von 2", 1, true) ~= nil, true)
        if LAUT then for _, z in ipairs(zeilen) do print("   | " .. z) end end
    end

    -- UND BEI GEHEIMER MARKE SAGT ER ES. Ohne diese Zeile wäre der
    -- Bericht auch grün, wenn er die Marke gar nicht lesen würde.
    welt.klasse = "GEHEIM"
    local ok2, zeilen2 = pcall(P.Bericht)
    wahr("11 der Bericht wirft auf geheimer Marke", ok2)
    if ok2 then
        wahr("11 der Bericht nennt die geheime Marke nicht",
            table.concat(zeilen2, "\n"):find("GEHEIM", 1, true) ~= nil)
    end
    welt.klasse = "PRIEST"
end

-------------------------------------------------
-- 12. DIE FUENF FELDER AUS 0.47.0, und ihre Vorgaben
--
-- Regel 9: eine Vorgabe, die "wie bisher" heißt, MUSS dastehen. Ein
-- Eintrag ohne den Schlüssel ist nicht derselbe wie einer mit
-- "eckig" -- der Designer liest Lesen(..., ersatz) und bekäme sonst
-- den ersten Auswahlwert, aber V.Pruefen besteht nil nicht.
-------------------------------------------------
local PFELDER = {
    ["portraitForm"] = "auswahl", ["portraitRadius"] = "zahl",
    ["portraitZoom"] = "zahl", ["portraitGrauTot"] = "auswahl",
    ["portraitGrauOffline"] = "auswahl",
}
do
    local gefunden = {}
    for _, f in ipairs(V.FELDER) do
        if PFELDER[f.name] then gefunden[f.name] = f end
    end
    local e = V.NeuerEintrag("pq")
    for name, art in pairs(PFELDER) do
        local f = gefunden[name]
        wahr("12 " .. name .. " fehlt in V.FELDER", f ~= nil)
        if f then pruefe("12 " .. name .. ": falsche Feldart", f.art, art) end
        -- rawget UND ~= nil: ein fehlender Schlüssel liest sich als
        -- nil, und false ist nicht nil.
        wahr("12 NeuerEintrag setzt " .. name .. " nicht",
            rawget(e, name) ~= nil)
        wahr("12 " .. name .. " besteht V.Pruefen nicht",
            V.Pruefen(e, name) ~= false)
    end
    pruefe("12 Form fängt nicht eckig an", e.portraitForm, "eckig")
    pruefe("12 Zoom fängt nicht bei 0 an", e.portraitZoom, 0)
    pruefe("12 Grau-tot ist nicht aus", e.portraitGrauTot, false)
    pruefe("12 Grau-offline ist nicht aus", e.portraitGrauOffline, false)
    -- Der Radius fängt NICHT bei 0 an: er ist der Wert, mit dem
    -- "weich" anfängt, nicht "aus". Das ist eine Aussage und keine
    -- Beliebigkeit -- ohne sie wäre eine Vorgabe 0 unbemerkt.
    pruefe("12 Radius-Vorgabe ist nicht 4", e.portraitRadius, 4)
end

-------------------------------------------------
-- 13. ZOOM: nur das Einheitenbild, und er rechnet richtig
-------------------------------------------------
local PHALTER = u.CreateFrame("Frame", nil, u.UIParent)

local function PEintrag(quelle, zusatz)
    local e = V.NeuerEintrag("pz")
    e.art = "symbol"
    e.quelle = quelle
    e.wert = ""
    e.anker = "TOPLEFT"
    e.x, e.y, e.breite, e.hoehe = 0, 0, 26, 26
    for k, v in pairs(zusatz or {}) do e[k] = v end
    return e
end

-- Stellen und dann Füllen -- so macht es Module/Indikatoren, und nur
-- so ist der Weg der echte.
local function PFuellen(eintrag, charakter)
    local teil = I.Anlegen(PHALTER, eintrag)
    if not teil then melde("13 kein Teil angelegt") return nil end
    I.Stellen(teil, eintrag, PHALTER)
    local ok, err = pcall(I.Fuellen, teil, eintrag, charakter, "gruppe")
    if not ok then melde("13 I.Fuellen wirft: " .. tostring(err)) end
    return teil
end

local function Nah(a, b) return a and b and math.abs(a - b) < 0.0001 end

do
    local teil = PFuellen(PEintrag(P.EINHEIT, {portraitZoom = 10}), "player")
    if teil then
        local c = teil.region._coord
        wahr("13 Zoom 10 setzt keinen Ausschnitt", type(c) == "table")
        if type(c) == "table" then
            wahr("13 Zoom 10 rechnet falsch", Nah(c[1], 0.1)
                and Nah(c[2], 0.9) and Nah(c[3], 0.1) and Nah(c[4], 0.9))
        end
        I.Loesen(teil)
    end

    -- UND DIE GEGENRICHTUNG: Zoom 0 lässt die ganze Datei stehen.
    -- Ohne sie wäre die Behauptung oben auch wahr, wenn immer
    -- derselbe Ausschnitt gesetzt würde.
    local t0 = PFuellen(PEintrag(P.EINHEIT, {portraitZoom = 0}), "player")
    if t0 then
        local c = t0.region._coord
        if type(c) == "table" then
            wahr("13 Zoom 0 schneidet trotzdem", Nah(c[1], 0)
                and Nah(c[2], 1) and Nah(c[3], 0) and Nah(c[4], 1))
        end
        I.Loesen(t0)
    end

    -- DAS KLASSENSYMBOL BEKOMMT KEINEN ZOOM. Sein Ausschnitt ist der
    -- von CLASS_ICON_TCOORDS -- würde der Zoom darauf laufen,
    -- schnitte er die Nachbarklassen der Streifengrafik an.
    local tk = PFuellen(PEintrag(P.KLASSE, {portraitZoom = 20}), "player")
    if tk then
        local c = tk.region._coord
        wahr("13 Klassensymbol ohne Ausschnitt", type(c) == "table")
        if type(c) == "table" then
            wahr("13 der Zoom hat das Klassensymbol beschnitten",
                Nah(c[1], PRIEST[1]) and Nah(c[2], PRIEST[2])
                and Nah(c[3], PRIEST[3]) and Nah(c[4], PRIEST[4]))
        end
        I.Loesen(tk)
    end
end

-------------------------------------------------
-- 14. FORM: welche Maske, und dass sie wieder abgeht
-------------------------------------------------
do
    local A = S.kern.aussehen
    wahr("14 A.Teilmaske fehlt", type(A.Teilmaske) == "function")

    -- "rund" nimmt Blizzards Kreismaske, und zwar mit den Wrap-Modi,
    -- mit denen Blizzard sie selbst setzt.
    local tr = PFuellen(PEintrag(P.EINHEIT, {portraitForm = "rund"}), "player")
    if tr then
        local m = tr.region._sanaTeilmaske
        wahr("14 rund: keine Maske angelegt", m ~= nil)
        if m then
            pruefe("14 rund: falsche Maskendatei", m.maske._textur,
                A.KREIS_DATEI)
            pruefe("14 rund: falscher Wrap-Modus waagerecht",
                m.maske._wrapH, "CLAMPTOBLACKADDITIVE")
            pruefe("14 rund: falscher Wrap-Modus senkrecht",
                m.maske._wrapV, "CLAMPTOBLACKADDITIVE")
            pruefe("14 rund: Maske nicht angehängt", m.an, true)
            local drin = false
            for _, v in ipairs(tr.region._masken or {}) do
                if v == m.maske then drin = true end
            end
            wahr("14 rund: Maske nicht an der Region", drin)
        end

        -- "weich" nimmt Sanas RundNN mit dem Radius. DASSELBE TEIL,
        -- umgestellt: so wechselt der Nutzer im Designer, und so
        -- kommt es aus dem Vorrat zurück.
        local ew = PEintrag(P.EINHEIT,
            {portraitForm = "weich", portraitRadius = 7})
        I.Fuellen(tr, ew, "player", "gruppe")
        if m then
            pruefe("14 weich: falsche Maskendatei", m.maske._textur,
                A.RundDatei(7))
            pruefe("14 weich: Maske abgefallen", m.an, true)
        end

        -- UND ZURUECK AUF ECKIG: die Maske muss AB. Ohne das trägt
        -- der nächste Mieter des Teils ein rundes Loch -- derselbe
        -- Fehler wie ein liegengebliebener Ausschnitt.
        I.Fuellen(tr, PEintrag(P.EINHEIT, {portraitForm = "eckig"}),
            "player", "gruppe")
        if m then pruefe("14 eckig: Maske bleibt hängen", m.an, false) end
        I.Loesen(tr)
    end

    -- EIN CLIENT OHNE MASKEN bleibt eckig und wirft nicht. Nicht
    -- erfunden: A.KannRunden fragt nach SetTextureSliceMargins, und
    -- Sana läuft auf zwei Clients.
    do
        local SN, wN = Nebenwelt({ohneMethode = {SetTextureSliceMargins = true}})
        local AN = SN.kern.aussehen
        pruefe("14 ohne Slice-Margins gilt KannRunden trotzdem",
            AN.KannRunden(), false)
        local IN = SN.rahmen.indikator
        local VN = SN.kern.vorlage
        local hN = wN.rahmen and wN.rahmen[1] or nil
        if hN then
            local eN = VN.NeuerEintrag("pm")
            eN.art, eN.quelle = "symbol", SN.module.portrait.EINHEIT
            eN.breite, eN.hoehe, eN.wert = 26, 26, ""
            eN.portraitForm = "rund"
            local tN = IN.Anlegen(hN, eN)
            if tN then
                local ok = pcall(IN.Fuellen, tN, eN, "player", "gruppe")
                wahr("14 ohne Masken wirft es", ok)
                pruefe("14 ohne Masken doch eine Maske",
                    tN.region._sanaTeilmaske, nil)
                IN.Loesen(tN)
            end
        end
    end
end

-------------------------------------------------
-- 15. ENTFAERBEN bei tot oder offline
-------------------------------------------------
do
    welt.tot, welt.geist, welt.verbunden = false, false, true

    -- Beide Haken aus: nie entfaerbt, auch nicht auf einer Leiche.
    welt.tot = true
    local ta = PFuellen(PEintrag(P.EINHEIT), "player")
    if ta then
        pruefe("15 ohne Haken trotzdem entfaerbt",
            ta.region._entfaerbt, false)
        I.Loesen(ta)
    end

    -- Haken "tot": jetzt grau.
    local tb = PFuellen(PEintrag(P.EINHEIT, {portraitGrauTot = true}),
        "player")
    if tb then
        pruefe("15 tot wird nicht grau", tb.region._entfaerbt, true)
        -- UND LEBENDIG WIEDER FARBIG. Ohne diese Zeile wäre oben
        -- auch grün, wenn immer entfaerbt würde.
        welt.tot = false
        I.Fuellen(tb, PEintrag(P.EINHEIT, {portraitGrauTot = true}),
            "player", "gruppe")
        pruefe("15 lebendig bleibt grau", tb.region._entfaerbt, false)
        I.Loesen(tb)
    end

    -- Haken "offline". UnitIsConnected gibt true, SOLANGE verbunden --
    -- entfaerbt wird das Gegenteil.
    welt.verbunden = false
    local tc = PFuellen(PEintrag(P.EINHEIT, {portraitGrauOffline = true}),
        "player")
    if tc then
        pruefe("15 offline wird nicht grau", tc.region._entfaerbt, true)
        -- Und der Haken "tot" allein färbt einen Offline-Spieler
        -- NICHT: zwei Haken, zwei Fragen.
        I.Fuellen(tc, PEintrag(P.EINHEIT, {portraitGrauTot = true}),
            "player", "gruppe")
        pruefe("15 der Tot-Haken färbt offline", tc.region._entfaerbt,
            false)
        I.Loesen(tc)
    end
    welt.verbunden = true

    -- DIE VORSCHAU DES DESIGNERS bleibt farbig: ohne Charakter gibt es
    -- nichts zu fragen, und ein graues Beispiel sähe aus wie ein
    -- Fehler.
    welt.tot = true
    local td = PFuellen(PEintrag(P.EINHEIT, {portraitGrauTot = true}), nil)
    if td then
        pruefe("15 die Vorschau ist grau", td.region._entfaerbt, false)
        I.Loesen(td)
    end
    welt.tot = false
end

-------------------------------------------------
-- 16. LOESEN räumt die drei Spuren aus 0.47.0
--
-- Dasselbe Argument wie beim Ausschnitt (Abschnitt 9): das Teil geht
-- in den Vorrat von Rahmen/Indikator, und was dort liegenbleibt,
-- trägt der nächste Mieter.
-------------------------------------------------
do
    welt.tot = true
    local teil = PFuellen(PEintrag(P.EINHEIT,
        {portraitForm = "rund", portraitZoom = 20,
         portraitGrauTot = true}), "player")
    if teil then
        -- Erst belegen, dass die Spuren wirklich da sind -- sonst
        -- prüft "danach weg" nichts.
        local m = teil.region._sanaTeilmaske
        wahr("16 keine Maske vor dem Lösen", m ~= nil and m.an == true)
        pruefe("16 nicht entfaerbt vor dem Lösen",
            teil.region._entfaerbt, true)

        I.Loesen(teil)

        if m then pruefe("16 Maske nach dem Lösen noch an", m.an, false) end
        pruefe("16 nach dem Lösen noch entfaerbt",
            teil.region._entfaerbt, false)
        local c = teil.region._coord
        if type(c) == "table" then
            wahr("16 Ausschnitt nach dem Lösen nicht zurück",
                Nah(c[1], 0) and Nah(c[2], 1) and Nah(c[3], 0)
                and Nah(c[4], 1))
        end
    end
    welt.tot = false
end

print("---- portrait_dry: " .. (fehler == 0 and "alles gut"
    or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
