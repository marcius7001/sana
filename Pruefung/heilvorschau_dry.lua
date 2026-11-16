--[[
Trockenlauf 0.44.0: die Heilvorschau.

Die siebte Indikatorart. Alle drei Werte, die sie zeigt, sind in 12.x
UNBEDINGT geheim (SecretReturns = true an UnitGetIncomingHeals,
UnitGetTotalAbsorbs, UnitGetTotalHealAbsorbs). Was hier geprüft wird,
ist darum vor allem eines: DASS NIRGENDS GERECHNET WIRD.

  1. Die Art und die Quelle sind angemeldet, und zwar genau für sie.
  2. Ein Indikator wird zu vier Balken, und die hängen an der
     FUELLKANTE -- eigen am Leben, fremd an eigen.
  3. Jeder Wert geht geradewegs vom Rechner in SetValue. Gerechnet
     wird nichts; geprüft wird das daran, dass die Attrappe
     "vonAnderen" NICHT selbst ausrechnet -- nimmt das Modul den
     falschen der drei Werte, fällt es auf.
  4. Die Klammer wird gesetzt, und zwar mit dem Enum-Wert. Ohne sie
     läuft die Vorschau aus dem Rahmen, und zwar ohne dass eine
     Lua-Zeile das merken könnte.
  5. Ein Client ohne den Rechner (vor 12.0) bleibt STILL -- kein
     halber Aufbau, kein Wurf.
  6. Die drei Schalter wirken, und "aus" heißt Alpha 0, nicht Hide.

Was dieser Lauf NICHT kann: einen Geheimwert nachstellen, der wirklich
wirft. Die Stube macht issecretvalue(v) = (v == "GEHEIM"), und ein
Vergleich damit wirft in Lua 5.1 nicht. Geprüft wird also, dass die
Werte durchgereicht und nicht angefasst werden.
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

local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.AusToc(WURZEL, TOC)

-- Die Werte der Welt. ABSICHTLICH ALLE VERSCHIEDEN: zwei gleiche
-- Zahlen liessen nicht erkennen, ob das Modul den richtigen Wert
-- nimmt. "vonAnderen" ist im Spiel die Differenz -- die Attrappe
-- rechnet sie NICHT, sondern gibt genau diese Zahl.
local WERTE = {hoechstes = 1000, alles = 300, vomHeiler = 200,
               vonAnderen = 100, schild = 150, absorb = 50}

local function NeueWelt(zusatz)
    local w = {print = function() end, gruppe = 5, leben = 70,
        lebenMax = 100, name = "Nolaf", klasse = "PRIEST",
        kraftTyp = 0, kraftToken = "MANA", zeiger = {0, 0},
        keineVorlagen = KARG, vorschau = {}}
    for k, v in pairs(WERTE) do w.vorschau[k] = v end
    for k, v in pairs(zusatz or {}) do w[k] = v end
    local SN, uN = Stube.Laden(WURZEL, DATEIEN, w)
    for _, f in ipairs(w.rahmen or {}) do
        if f._ereignisse and f._skripte and f._skripte.OnEvent then
            for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
                if f._ereignisse[e] then pcall(f._skripte.OnEvent, f, e) end
            end
        end
    end
    return SN, w, uN
end

-- DER LEBENSBALKEN MUSS GELEGT WERDEN (0.54.0)
--
-- Bis 0.53.0 war er eine Eigenschaft des Rahmens und auf jedem Knopf.
-- Seit 0.54.0 ist er ein INDIKATOR ohne Werksvorgabe -- er steht nur
-- im Katalog des Designers. Und die Heilvorschau hängt ihre vier
-- Lagen an die FUELLKANTE eines Lebensbalkens: ohne ihn entsteht
-- nichts.
--
-- Das ist der Grund, warum dieser Helfer in JEDER Welt gerufen werden
-- muss, auch in denen, die "es entsteht nichts" prüfen. Dort ist er
-- der Instrumentbeleg: ohne ihn wäre "nichts entstanden" auch wahr,
-- weil kein Balken da war -- und die Prüfung, die den fehlenden
-- Rechner meint, hätte still nichts mehr geprüft.
local function LebensbalkenLegen(SN, rahmen, felder)
    local e = {art = "lebensbalken", kennung = "lebensbalken",
        quelle = "lebensbalken", anker = "TOPLEFT", x = 0, y = 0,
        breite = 0, hoehe = 0, ebene = "flaeche"}
    for k, v in pairs(felder or {}) do e[k] = v end
    local eintrag = SN.kern.vorlage.Hinzufuegen(rahmen or "gruppe", e)
    SN.rahmen.knopf.AlleAuffrischen("indikatoren")
    SN.kern.kampf.Nachholen()
    return eintrag
end

local S, welt, u = NeueWelt()

local I = S.rahmen.indikator
local V = S.kern.vorlage
local K = S.rahmen.knopf
local M = S.module.heilvorschau

-------------------------------------------------
-- 1. Angemeldet
-------------------------------------------------
wahr("1 Module/Heilvorschau.lua ist nicht geladen", M ~= nil)
if not M then
    print("---- heilvorschau_dry: " .. (fehler + 1) .. " Fehler")
    os.exit(1)
end

local inArten = false
for _, a in ipairs(I.ARTEN) do
    if a == "heilvorschau" then inArten = true end
end
wahr("1 heilvorschau nicht in I.ARTEN", inArten)

local artWerte
for _, f in ipairs(V.FELDER) do if f.name == "art" then artWerte = f.werte end end
pruefe("1 I.ARTEN und V.FELDER.art sind verschieden lang",
    #I.ARTEN, #(artWerte or {}))
for i, a in ipairs(I.ARTEN) do
    pruefe("1 Art " .. i .. " steht in den beiden Listen verschieden",
        (artWerte or {})[i], a)
end

wahr("1 die Quelle heilvorschau ist nicht angemeldet",
    I.quellen and I.quellen["heilvorschau"] ~= nil)
for _, art in ipairs(I.ARTEN) do
    pruefe("1 heilvorschau/" .. art,
        I.QuelleTraegt("heilvorschau", art), art == "heilvorschau")
end
pruefe("1 der Indikator entsteht nicht in Rahmen/Indikator",
    I.NurVorschau("heilvorschau"), true)

-- UND SIE HAT KEIN TEIL -- weder am Knopf noch in der Vorschau. Das
-- ist der Unterschied zu den beiden anderen Modularten: die haben ein
-- Abbild, diese nicht, weil ihre Lage nicht frei ist.
do
    local halter = u.CreateFrame("Frame", nil, u.UIParent)
    local teil = I.Vorschau(halter, {art = "heilvorschau",
        kennung = "v_heil", quelle = "heilvorschau", an = true},
        halter, "gruppe")
    pruefe("1 die Heilvorschau baut ein Vorschauteil"
        .. " -- dann hat sie einen Griff, der in tote Felder schreibt",
        teil, nil)
end

local modulDa = false
for _, m in ipairs(K.module) do
    if m.name == "heilvorschau" then modulDa = true end
end
wahr("1 das Modul ist bei Rahmen/Knopf nicht angemeldet", modulDa)

-------------------------------------------------
-- 2. Ein Indikator wird zu vier Balken an der Fuellkante
-------------------------------------------------
wahr("2 der Lebensbalken kam nicht in die Vorlage",
    type(LebensbalkenLegen(S, "gruppe")) == "table")

local eintrag = V.Hinzufuegen("gruppe", {art = "heilvorschau",
    kennung = "probeheil", quelle = "heilvorschau"})
wahr("2 der Probeindikator kam nicht in die Vorlage",
    type(eintrag) == "table")
S.kern.kampf.Nachholen()

local knopf = S.rahmen.gruppe.knoepfe[1]
wahr("2 kein Gruppenknopf", knopf ~= nil)

local kr, kg, kb
local eigener = M.satz[knopf]
wahr("2 keine Heilvorschau am Knopf", eigener ~= nil)
pruefe("2 sie hängt nicht in knopf.teile",
    knopf.teile.heilvorschau, eigener)

if eigener then
    pruefe("2 Zahl der Lagen", #M.LAGEN, 4)
    for _, lage in ipairs(M.LAGEN) do
        wahr("2 Lage " .. lage .. " fehlt", eigener.lagen[lage] ~= nil)
    end

    -- DIE FUELLKANTE. "eigen" hängt an der Textur des
    -- Lebensbalkens, "fremd" an der von "eigen" -- nicht beide am
    -- Leben, sonst laegen sie übereinander und die hintere wäre nie
    -- zu sehen.
    -- UND ZWAR UEBER DAS MODUL, nicht über knopf.teile: seit 0.54.0
    -- ist knopf.teile.lebensbalken ein SATZ je Kennung, und "der
    -- erste" muss zweimal dasselbe heissen.
    local leben = S.module.leben.Balken(knopf)
    wahr("2 kein Lebensbalken", leben ~= nil)
    local lebenTex = leben and leben:GetStatusBarTexture()
    local eigenTex = eigener.lagen["eigen"]:GetStatusBarTexture()

    local function AnkerAuf(b)
        local p = b._punkte or {}
        for _, e in ipairs(p) do
            if e[1] == "TOPLEFT" then return e[2], e[3] end
        end
        return nil
    end

    local bezug, punkt = AnkerAuf(eigener.lagen["eigen"])
    pruefe("2 die eigene Heilung hängt nicht an der Fuellkante"
        .. " des Lebensbalkens", bezug, lebenTex)
    pruefe("2 ... und nicht an deren rechter Kante", punkt, "TOPRIGHT")

    -- 2b (0.94.0) FÜLLT DER LEBENSBALKEN SENKRECHT, hängt die Vorschau
    -- an der OBERKANTE seiner Füllung und füllt selbst senkrecht.
    -- Abgelesen wird das am Balken, die Vorschau hat kein eigenes Feld.
    do
        local function AnkerUnten(b)
            for _, e in ipairs(b._punkte or {}) do
                if e[1] == "BOTTOMLEFT" then return e[2], e[3] end
            end
            return nil
        end
        local lebenKen = leben and leben.eintrag and leben.eintrag.kennung
        wahr("2b der Lebensbalken nennt seinen Eintrag nicht",
            type(lebenKen) == "string")
        pruefe("2b INSTRUMENT: die Vorschau füllt schon senkrecht",
            eigener.lagen["eigen"]:GetOrientation(), "HORIZONTAL")
        if type(lebenKen) == "string" then
            pruefe("2b senkrecht lässt sich am Lebensbalken nicht setzen",
                V.Setzen(knopf.rahmen, lebenKen, "senkrecht", true), true)
            S.rahmen.knopf.AlleAuffrischen("indikatoren")
            S.kern.kampf.Nachholen()
            pruefe("2b der Lebensbalken füllt nicht senkrecht",
                leben:GetOrientation(), "VERTICAL")
            for _, lage in ipairs({"eigen", "fremd", "absorb"}) do
                local bl = eigener.lagen[lage]
                if bl then
                    pruefe("2b die Lage " .. lage .. " füllt nicht senkrecht",
                        bl:GetOrientation(), "VERTICAL")
                end
            end
            local bz, pk = AnkerUnten(eigener.lagen["eigen"])
            pruefe("2b die eigene Heilung hängt nicht an der Füllung",
                bz, leben:GetStatusBarTexture())
            pruefe("2b ... und nicht an deren OBERKANTE", pk, "TOPLEFT")
            local bz2, pk2 = AnkerUnten(eigener.lagen["fremd"])
            pruefe("2b die fremde Heilung hängt nicht an der eigenen",
                bz2, eigener.lagen["eigen"]:GetStatusBarTexture())
            pruefe("2b ... und nicht an deren Oberkante", pk2, "TOPLEFT")

            V.Setzen(knopf.rahmen, lebenKen, "senkrecht", false)
            S.rahmen.knopf.AlleAuffrischen("indikatoren")
            S.kern.kampf.Nachholen()
            pruefe("2b zurück füllt der Lebensbalken nicht waagerecht",
                leben:GetOrientation(), "HORIZONTAL")
            pruefe("2b zurück füllt die Vorschau nicht waagerecht",
                eigener.lagen["eigen"]:GetOrientation(), "HORIZONTAL")
        end
    end
    local bezug, punkt = AnkerAuf(eigener.lagen["eigen"])
    pruefe("2b zurück hängt die eigene Heilung nicht wieder rechts",
        punkt, "TOPRIGHT")

    local bezug2, punkt2 = AnkerAuf(eigener.lagen["fremd"])
    pruefe("2 die fremde Heilung hängt nicht an der eigenen",
        bezug2, eigenTex)
    pruefe("2 ... und nicht an deren rechter Kante", punkt2, "TOPRIGHT")
    wahr("2 fremde und eigene Heilung hängen am selben Bezug"
        .. " -- dann liegen sie uebereinander", bezug2 ~= bezug)

    -- Schild und Heilabsorption liegen über dem GANZEN Balken.
    pruefe("2 der Schild hängt nicht über dem ganzen Lebensbalken",
        eigener.lagen["schild"]._alle, leben)
    pruefe("2 die Heilabsorption hängt nicht über dem ganzen Balken",
        eigener.lagen["absorb"]._alle, leben)
    pruefe("2 die Heilabsorption füllt nicht von rechts",
        eigener.lagen["absorb"]._rueckwaerts, true)
end

-------------------------------------------------
-- 3. ES WIRD NICHTS GERECHNET
--
-- Die Attrappe gibt drei VERSCHIEDENE Zahlen: alles 300, vomHeiler
-- 200, vonAnderen 100. Sie rechnet "vonAnderen" ausdrücklich NICHT
-- als Differenz aus -- nimmt das Modul den falschen Wert oder bildet
-- es selbst eine Differenz, steht hier eine andere Zahl.
-------------------------------------------------
if eigener then
    local function Wert(lage)
        return eigener.lagen[lage] and eigener.lagen[lage]._wert
    end
    local function Max(lage)
        return eigener.lagen[lage] and eigener.lagen[lage]._max
    end

    pruefe("3 die eigene Heilung trägt nicht den Wert des Heilers",
        Wert("eigen"), WERTE.vomHeiler)
    pruefe("3 die fremde Heilung trägt nicht den Wert der anderen",
        Wert("fremd"), WERTE.vonAnderen)
    pruefe("3 der Schild trägt nicht den Absorbwert",
        Wert("schild"), WERTE.schild)
    pruefe("3 die Heilabsorption trägt nicht ihren Wert",
        Wert("absorb"), WERTE.absorb)

    -- DIE SKALA IST DIE HOECHSTGESUNDHEIT, und zwar an jeder Lage.
    -- Ohne sie rechnet die C-Seite gegen 0..1 und jeder Balken steht
    -- voll.
    for _, lage in ipairs(M.LAGEN) do
        pruefe("3 " .. lage .. ": die Skalierung ist nicht die"
            .. " Hoechstgesundheit", Max(lage), WERTE.hoechstes)
    end

    -- GEGENPROBE GEGEN DIE DIFFERENZ: wäre "vonAnderen" gerechnet,
    -- stuende hier alles - vomHeiler = 100 -- zufällig dieselbe
    -- Zahl. Darum die Welt einmal so stellen, dass die Differenz eine
    -- ANDERE Zahl wäre.
    welt.vorschau.vonAnderen = 77
    K.Auffrischen(knopf, "leben")
    S.kern.kampf.Nachholen()
    pruefe("3 die fremde Heilung wird gerechnet statt gelesen",
        Wert("fremd"), 77)
    welt.vorschau.vonAnderen = WERTE.vonAnderen
    K.Auffrischen(knopf, "leben")
    S.kern.kampf.Nachholen()
end

-------------------------------------------------
-- 4. Die Klammer wird gesetzt
--
-- Ohne sie läuft die Vorschau über den Knopfrand hinaus, und keine
-- Lua-Zeile kann das merken -- der Wert ist geheim.
-------------------------------------------------
if eigener then
    local moden = eigener.rechner._moden or {}
    pruefe("4 der Klammermodus wurde nicht gesetzt",
        moden["SetIncomingHealClampMode"],
        u.Enum.UnitIncomingHealClampMode.MissingHealth)
    pruefe("4 der Ueberlauf wurde nicht gesetzt",
        moden["ueberlauf"], 1.0)
    -- UND DER RECHNER WURDE GEFUELLT, mit "player" als Heiler --
    -- sonst wären vomHeiler und vonAnderen laut Doku beide null.
    wahr("4 der Rechner wurde nie gefüllt",
        (eigener.rechner._gefuellt or 0) > 0)
    pruefe("4 der Rechner bekam nicht den Spieler als Heiler",
        eigener.rechner._heiler, "player")
    pruefe("4 der Rechner bekam die falsche Einheit",
        eigener.rechner._einheit, knopf.zustand.charakter)
end

-- UND DER ENUM-WERT IST NICHT GERATEN: MissingHealth ist 0, und eine
-- Behauptung, die gegen die eigene Konstante misst, misst nichts.
pruefe("4 MissingHealth ist nicht 0",
    u.Enum.UnitIncomingHealClampMode.MissingHealth, 0)

-------------------------------------------------
-- 5. Die drei Schalter
-------------------------------------------------
if eigener then
    local function Alpha(lage)
        return eigener.lagen[lage] and eigener.lagen[lage]._alpha
    end

    -- "Eigene getrennt" AUS: ein Balken mit der GANZEN Heilung, der
    -- zweite auf Alpha 0 -- nicht Hide.
    V.Setzen("gruppe", "probeheil", "eigenTrennen", false)
    S.kern.kampf.Nachholen()
    pruefe("5 ohne Trennung trägt der erste Balken nicht alles",
        eigener.lagen["eigen"]._wert, WERTE.alles)
    pruefe("5 der zweite Balken wurde nicht abgeblendet",
        Alpha("fremd"), 0)
    wahr("5 der zweite Balken wurde versteckt statt abgeblendet"
        .. " -- Hide ist im Kampf gesperrt und wirft dabei nicht",
        eigener.lagen["fremd"]._gezeigt ~= false)

    V.Setzen("gruppe", "probeheil", "eigenTrennen", true)
    S.kern.kampf.Nachholen()
    pruefe("5 mit Trennung trägt der erste Balken nicht den Heilerwert",
        eigener.lagen["eigen"]._wert, WERTE.vomHeiler)
    pruefe("5 der zweite Balken bleibt abgeblendet", Alpha("fremd"), 1)

    V.Setzen("gruppe", "probeheil", "schild", false)
    S.kern.kampf.Nachholen()
    pruefe("5 'Schild zeigen' aus blendet ihn nicht ab",
        Alpha("schild"), 0)
    V.Setzen("gruppe", "probeheil", "schild", true)
    S.kern.kampf.Nachholen()
    pruefe("5 'Schild zeigen' an blendet ihn nicht ein",
        Alpha("schild"), 1)

    V.Setzen("gruppe", "probeheil", "heilabsorb", false)
    S.kern.kampf.Nachholen()
    pruefe("5 'Heilabsorption zeigen' aus blendet sie nicht ab",
        Alpha("absorb"), 0)
    V.Setzen("gruppe", "probeheil", "heilabsorb", true)
    S.kern.kampf.Nachholen()
    pruefe("5 'Heilabsorption zeigen' an blendet sie nicht ein",
        Alpha("absorb"), 1)
end

-------------------------------------------------
-- 6. Die Farben kommen aus den vier Feldern
-------------------------------------------------
if eigener then
    local FELD = {eigen = "farbe", fremd = "farbeFremd",
        schild = "farbeSchild", absorb = "farbeHeilabsorb"}
    for lage, feld in pairs(FELD) do
        V.Setzen("gruppe", "probeheil", feld, {0.5, 0.25, 0.125, 1})
        S.kern.kampf.Nachholen()
        local tex = eigener.lagen[lage]:GetStatusBarTexture()
        local f = tex and tex._vertex
        wahr("6 " .. lage .. ": die Farbe kam nicht an",
            type(f) == "table")
        if type(f) == "table" then
            pruefe("6 " .. lage .. ": rot", f[1], 0.5)
            pruefe("6 " .. lage .. ": grün", f[2], 0.25)
            pruefe("6 " .. lage .. ": blau", f[3], 0.125)
        end
    end
end

-------------------------------------------------
-- 6b. Klassenfarbe und Deckkraft (0.45.0)
-------------------------------------------------
if eigener then
    local function Vertex(lage)
        local tex = eigener.lagen[lage]:GetStatusBarTexture()
        return tex and tex._vertex
    end

    -- Erst eine Farbe setzen, die GANZ ANDERS ist als die
    -- Klassenfarbe -- sonst sagt der Vergleich danach nichts.
    for _, feld in ipairs({"farbe", "farbeFremd", "farbeSchild",
                           "farbeHeilabsorb"}) do
        V.Setzen("gruppe", "probeheil", feld, {0.5, 0.25, 0.125, 1})
    end
    V.Setzen("gruppe", "probeheil", "klassenfarbe", false)
    V.Setzen("gruppe", "probeheil", "deckkraft", 100)
    S.kern.kampf.Nachholen()

    kr, kg, kb = I.Klassenfarbe(knopf.zustand.charakter)
    wahr("6b die Welt liefert keine Klassenfarbe"
        .. " -- dann weiss dieser Abschnitt nichts", kr ~= nil)
    if kr then
        wahr("6b die Klassenfarbe gleicht der eingestellten Farbe"
            .. " -- dann ist kein Unterschied zu messen",
            math.abs(kr - 0.5) > 0.01 or math.abs(kg - 0.25) > 0.01)
    end

    pruefe("6b ohne Haken steht schon die Klassenfarbe da",
        Vertex("eigen")[1], 0.5)

    V.Setzen("gruppe", "probeheil", "klassenfarbe", true)
    S.kern.kampf.Nachholen()
    if kr then
        pruefe("6b die eigene Heilung nimmt die Klassenfarbe nicht an",
            Vertex("eigen")[1], kr)
        pruefe("6b die fremde Heilung nimmt die Klassenfarbe nicht an",
            Vertex("fremd")[1], kr)
        -- UND GENAU DIE BEIDEN. Schild und Heilabsorption behalten
        -- ihre eigene Farbe -- die rote Warnung soll rot bleiben.
        pruefe("6b der Schild nimmt die Klassenfarbe an",
            Vertex("schild")[1], 0.5)
        pruefe("6b die Heilabsorption nimmt die Klassenfarbe an",
            Vertex("absorb")[1], 0.5)
    end

    -- DAS ALPHA BLEIBT. Die Klassenfarbe ersetzt den Farbton, nicht
    -- die Deckung -- sonst legt sich ein deckender Balken über das
    -- Leben, sobald man den Haken setzt.
    V.Setzen("gruppe", "probeheil", "farbe", {0.5, 0.25, 0.125, 0.4})
    S.kern.kampf.Nachholen()
    pruefe("6b die Klassenfarbe ueberschreibt das Alpha",
        Vertex("eigen")[4], 0.4)

    -- DIE DECKKRAFT MULTIPLIZIERT, und zwar alle vier.
    V.Setzen("gruppe", "probeheil", "deckkraft", 50)
    S.kern.kampf.Nachholen()
    pruefe("6b die Deckkraft wirkt nicht auf die eigene Heilung",
        Vertex("eigen")[4], 0.2)
    pruefe("6b die Deckkraft wirkt nicht auf den Schild",
        Vertex("schild")[4], 0.5)
    pruefe("6b die Deckkraft wirkt nicht auf die Heilabsorption",
        Vertex("absorb")[4], 0.5)
    -- UND SIE SETZT NICHT. Wäre sie ein Setzer, stünden hier
    -- viermal 0,5 -- der Schild hat Alpha 1, die eigene Heilung 0,4.
    wahr("6b die Deckkraft setzt, statt zu multiplizieren"
        .. " -- dann waeren die Verhaeltnisse der Lagen weg",
        Vertex("eigen")[4] ~= Vertex("schild")[4])

    V.Setzen("gruppe", "probeheil", "deckkraft", 0)
    S.kern.kampf.Nachholen()
    pruefe("6b Deckkraft 0 lässt die Farbe stehen",
        Vertex("eigen")[4], 0)

    V.Setzen("gruppe", "probeheil", "deckkraft", 100)
    V.Setzen("gruppe", "probeheil", "klassenfarbe", false)
    V.Setzen("gruppe", "probeheil", "farbe", {0.5, 0.25, 0.125, 1})
    S.kern.kampf.Nachholen()
end

-- UND DIE FARBE ZIEHT BEIM CHARAKTERWECHSEL NACH.
--
-- Die Klassenfarbe hängt am Charakter; stuende sie nur in Stellen,
-- bliebe die Vorschau beim Wechsel in der Farbe des Vorgaengers --
-- die Sorte Fehler, die man erst im Schlachtzug sieht.
if eigener then
    V.Setzen("gruppe", "probeheil", "klassenfarbe", true)
    S.kern.kampf.Nachholen()
    -- DRUIDE, und verglichen wird der GRUENE Kanal: Priester und
    -- Druide haben beide rot = 1 (FFFFFF und FF7C0A), ein Vergleich
    -- darauf sähe also keinen Unterschied. Seit 0.48.1 trägt die
    -- Attrappe alle dreizehn Klassen -- die Wahl hängt damit an der
    -- FARBE und nicht mehr daran, welche Klassen die Tabelle kennt.
    welt.klasse = "DRUID"
    K.Auffrischen(knopf, nil)
    S.kern.kampf.Nachholen()
    local _, wg = I.Klassenfarbe(knopf.zustand.charakter)
    local tex = eigener.lagen["eigen"]:GetStatusBarTexture()
    wahr("6c die Welt gibt für den Druiden keine andere Farbe"
        .. " -- dann sagt der Vergleich nichts",
        wg ~= nil and kg ~= nil and math.abs(wg - kg) > 0.01)
    if wg then
        pruefe("6c die Farbe zieht beim Charakterwechsel nicht nach",
            tex._vertex[2], wg)
    end
    welt.klasse = "PRIEST"
    V.Setzen("gruppe", "probeheil", "klassenfarbe", false)
    K.Auffrischen(knopf, nil)
    S.kern.kampf.Nachholen()
end

-- DIE TEXTUR KOMMT AUS DER EINEN STELLE -- UND DIE IST SEIT 0.54.0
-- DER INDIKATOREINTRAG DES LEBENSBALKENS.
--
-- Vorher stand sie im Abschnitt "aussehen" des Rahmens; den Schlüssel
-- räumt Kern/Speicher inzwischen weg. Wer ihn hier weiter setzte,
-- setzte ins Leere.
--
-- Die Regel ist unverändert: die Heilvorschau besitzt die Textur
-- nicht, sie holt sie vom Lebensbalken desselben Rahmens (M.Textur
-- reicht an L.Textur weiter). Neu ist, dass die KENNUNG mitspricht --
-- die Heilvorschau wählt ihren Balken über das Feld "balken".
do
    local EIGEN = "Interface\\Probe\\Streifen"

    -- Der alte Schlüssel ist wirklich weg. Ohne diese Zeile wäre
    -- nicht zu sehen, ob die Textur aus dem Eintrag kommt oder nur
    -- zufällig dasselbe ist wie ein noch vorhandener Abschnitt.
    local aussehen = S.kern.speicher.Rahmenteil("gruppe", "aussehen")
    pruefe("6 aussehen.textur steht noch im Abschnitt",
        aussehen and aussehen.textur, nil)

    V.Setzen("gruppe", "lebensbalken", "wert", EIGEN)
    K.Auffrischen(knopf, "groesse")
    S.kern.kampf.Nachholen()
    pruefe("6 die Balkentextur folgt nicht dem Lebensbalken des Rahmens",
        M.Textur("gruppe"), EIGEN)
    if eigener then
        pruefe("6 die Lagen tragen die eingestellte Textur nicht",
            eigener.lagen["eigen"]._balkenPfad, EIGEN)
    end

    -- Gegenrichtung: die beiden Pfade sind wirklich verschieden --
    -- sonst sagte der Vergleich nichts.
    wahr("6 EIGEN und die Vorgabe sind derselbe Pfad",
        EIGEN ~= S.kern.aussehen.BALKEN_VORGABE)

    V.Setzen("gruppe", "lebensbalken", "wert", "")
    K.Auffrischen(knopf, "groesse")
    S.kern.kampf.Nachholen()
    pruefe("6 ein leeres Feld gibt nicht die Vorgabe aus Kern/Aussehen",
        M.Textur("gruppe"), S.kern.aussehen.BALKEN_VORGABE)

    -- Und der Rückfall, der nur ohne Module/Leben erreichbar ist.
    local merk = S.module.leben
    S.module.leben = nil
    pruefe("6 ohne Module/Leben gilt nicht die Vorgabe aus Kern/Aussehen",
        M.Textur("gruppe"), S.kern.aussehen.BALKEN_VORGABE)
    S.module.leben = merk
    K.Auffrischen(knopf, "groesse")
    S.kern.kampf.Nachholen()
end

-------------------------------------------------
-- 6d. DER EINTRAG WAEHLT SEINEN BALKEN (0.54.0)
--
-- Das war die Frage, die der Umbau aufgeworfen hat: es kann jetzt
-- MEHRERE Lebensbalken je Knopf geben, und die Heilvorschau liegt auf
-- genau EINEM. Entschieden wurde, dass der Heilvorschau-Eintrag ihn
-- selbst wählt -- Feld "balken", eine Kennung, leer heißt "der
-- erste".
--
-- Geprüft wird nicht, dass das Feld existiert, sondern dass die
-- Wahl ANKOMMT: die Lagen hängen an der Fuellkante des GEWAEHLTEN
-- Balkens und tragen DESSEN Textur. Ohne diesen Abschnitt wäre der
-- ganze Mechanismus nur behauptet -- in der Vorgabewelt gibt es genau
-- einen Balken, und dann liefert jede Wahl dasselbe.
-------------------------------------------------
do
    local ZWEITE = "Interface\\Probe\\Zweiter"
    local erster = S.module.leben.Balken(knopf, "lebensbalken")
    wahr("6d kein erster Lebensbalken", erster ~= nil)
    -- Ohne Vorschau gibt es hier nichts zu messen, und ein Zugriff
    -- auf eigener.lagen wuerfe und riss den ganzen Lauf mit. Ein
    -- abgebrochener Lauf meldet weniger als ein roter.
    wahr("6d keine Heilvorschau am Knopf", eigener ~= nil)

    -- Ein ZWEITER Balken, mit eigener Textur und eigener Höhe. Die
    -- Höhe ist der Instrumentbeleg: zwei Balken, die gleich aussehen,
    -- sind nicht zu unterscheiden.
    LebensbalkenLegen(S, "gruppe", {kennung = "zweiter",
        wert = ZWEITE, hoehe = 7})
    local zweiter = S.module.leben.Balken(knopf, "zweiter")
    wahr("6d der zweite Lebensbalken entstand nicht", zweiter ~= nil)
    wahr("6d beide Kennungen geben denselben Balken", zweiter ~= erster)

    if erster and zweiter and eigener then
        local function Bezug(b)
            for _, e in ipairs(b._punkte or {}) do
                if e[1] == "TOPLEFT" then return e[2] end
            end
        end

        -- Ohne Wahl: der erste. Das ist die Lage von vorher, und sie
        -- darf sich durch den zweiten Balken NICHT geändert haben.
        K.Auffrischen(knopf, "groesse")
        S.kern.kampf.Nachholen()
        pruefe("6d ohne Wahl hängt die Vorschau nicht am ersten Balken",
            Bezug(eigener.lagen["eigen"]), erster:GetStatusBarTexture())
        pruefe("6d ohne Wahl merkt sich das Modul den falschen Balken",
            eigener.leben, erster)

        -- JETZT DIE WAHL. Sie geht über V.Setzen, also denselben Weg,
        -- den der Designer nimmt.
        V.Setzen("gruppe", "probeheil", "balken", "zweiter")
        K.Auffrischen(knopf, "groesse")
        S.kern.kampf.Nachholen()
        pruefe("6d die Wahl kommt beim Modul nicht an",
            eigener.leben, zweiter)
        pruefe("6d die Vorschau hängt nicht an der Fuellkante"
            .. " des gewählten Balkens",
            Bezug(eigener.lagen["eigen"]), zweiter:GetStatusBarTexture())
        pruefe("6d die Vorschau trägt nicht die Textur"
            .. " des gewählten Balkens",
            eigener.lagen["eigen"]._balkenPfad, ZWEITE)
        pruefe("6d M.Textur beachtet die Kennung nicht",
            M.Textur("gruppe", "zweiter"), ZWEITE)

        -- DIE EIGENE TEXTUR GEHT VOR (0.76.0, Feld "wert") -- auf
        -- ALLEN Lagen, und leer heisst wieder "die des Balkens".
        do
            local kachel
            for _, e in ipairs(S.kern.aussehen.BALKEN_EIGENE or {}) do
                if e.kachelt and not kachel then kachel = e.wert end
            end
            pruefe("6e die eigene Textur ist nicht zu setzen",
                V.Setzen("gruppe", "probeheil", "wert", kachel), true)
            K.Auffrischen(knopf, "groesse")
            S.kern.kampf.Nachholen()
            local n = 0
            for name, lage in pairs(eigener.lagen) do
                n = n + 1
                pruefe("6e die Lage " .. tostring(name)
                    .. " trägt die eigene Textur nicht",
                    lage._balkenPfad, kachel)
                pruefe("6e die Lage " .. tostring(name)
                    .. " kachelt nicht",
                    lage:GetStatusBarTexture()._horizTile, true)
            end
            wahr("6e keine Lage geprüft", n > 0)
            V.Setzen("gruppe", "probeheil", "wert", "")
            K.Auffrischen(knopf, "groesse")
            S.kern.kampf.Nachholen()
            pruefe("6e ohne eigene Textur nicht die des Balkens",
                eigener.lagen["eigen"]._balkenPfad, ZWEITE)
        end
        -- Die Höhe rastet auf das Bildpunktgitter -- ein genauer
        -- Vergleich wäre rot, obwohl nichts falsch ist.
        local hoch = eigener.lagen["eigen"]:GetHeight() or 0
        wahr("6d die Vorschau nimmt nicht die Höhe des gewählten"
            .. " Balkens -> " .. tostring(hoch),
            math.abs(hoch - (zweiter:GetHeight() or 0)) <= 1)
        wahr("6d beide Balken sind gleich hoch -- dann sagt der"
            .. " Vergleich nichts",
            math.abs((zweiter:GetHeight() or 0)
                - (erster:GetHeight() or 0)) > 1)

        -- Schild und Heilabsorption liegen über dem GANZEN Balken --
        -- auch sie müssen mitwandern. Vorher stand hier ein
        -- SetAllPoints auf den alten Balken, und ein Schild, der noch
        -- über dem alten liegt, ist im Spiel nicht zu sehen, weil
        -- beide Balken uebereinanderliegen können.
        pruefe("6d der Schild wandert nicht mit",
            eigener.lagen["schild"]._alle, zweiter)
        pruefe("6d die Heilabsorption wandert nicht mit",
            eigener.lagen["absorb"]._alle, zweiter)

        -- EINE UNBEKANNTE KENNUNG FAELLT AUF DEN ERSTEN ZURUECK, und
        -- zwar ABSICHTLICH: wer seinen Lebensbalken löscht, soll
        -- nicht auch die Heilvorschau verlieren. Ohne diese Zeile
        -- wäre der Rückfall nur im Kommentar von M.Balken behauptet.
        V.Setzen("gruppe", "probeheil", "balken", "gibtesnicht")
        K.Auffrischen(knopf, "groesse")
        S.kern.kampf.Nachholen()
        pruefe("6d eine unbekannte Kennung fällt nicht auf den"
            .. " ersten Balken zurück", eigener.leben, erster)
    end

    -- Aufgeraeumt: die folgenden Abschnitte rechnen mit EINEM Balken
    -- und mit der Vorgabetextur.
    V.Setzen("gruppe", "probeheil", "balken", "")
    V.Entfernen("gruppe", "zweiter")
    K.Auffrischen(knopf, "groesse")
    S.kern.kampf.Nachholen()
    pruefe("6d der zweite Eintrag ist nach dem Aufraeumen noch da",
        #S.module.leben.Eintraege("gruppe"), 1)
end

-------------------------------------------------
-- 7. EIN CLIENT OHNE DEN RECHNER BLEIBT STILL
--
-- Vor 12.0 gibt es weder CreateUnitHealPredictionCalculator noch
-- UnitGetDetailedHealPrediction. Dann darf nichts entstehen und
-- nichts werfen -- ein halb gebauter Satz Balken ohne Füllung wäre
-- ein Knopf mit vier unsichtbaren Rahmen darauf.
-------------------------------------------------
do
    local SN, wN = NeueWelt({ohneRechner = true})
    local MN = SN.module.heilvorschau
    wahr("7 das Modul fehlt in der Welt ohne Rechner", MN ~= nil)
    if MN then
        pruefe("7 der Rechner gilt als vorhanden", MN.Kann(), false)
        local VN = SN.kern.vorlage
        -- INSTRUMENTBELEG: der Lebensbalken IST da. Ohne ihn wäre
        -- "nichts gebaut" auch wahr, weil die Lagen keine Fuellkante
        -- zum Anhaengen hatten -- und die Behauptung, die den
        -- fehlenden Rechner meint, wäre still wertlos geworden.
        wahr("7 der Lebensbalken kam nicht in die Vorlage",
            type(LebensbalkenLegen(SN, "gruppe")) == "table")
        wahr("7 kein Lebensbalken in der Welt ohne Rechner",
            SN.module.leben.Balken(SN.rahmen.gruppe.knoepfe[1]) ~= nil)
        laeuft("7 ein Indikator ohne Rechner wirft", VN.Hinzufuegen,
            "gruppe", {art = "heilvorschau", kennung = "probeheil",
                quelle = "heilvorschau"})
        SN.kern.kampf.Nachholen()
        local kN = SN.rahmen.gruppe.knoepfe[1]
        pruefe("7 ohne Rechner wurde trotzdem gebaut",
            MN.satz[kN], nil)
        local z = MN.Bericht("gruppe")
        wahr("7 der Bericht liefert keine Zeilen", type(z) == "table")
    end
end

-- UND EIN CLIENT, DEM NUR EINES VON BEIDEN FEHLT.
--
-- Kann() fragt nach dem Rechner UND nach der Funktion, die ihn
-- füllt. Ohne diesen Block wäre die zweite Hälfte der Frage
-- ungeprueft: in der Welt oben fehlen beide, und der erste Test
-- allein gibt dort schon false. Genau so ist die erste Gegenprobe
-- stumm durchgelaufen.
--
-- welt.ohneGlobal nimmt einen einzelnen Namen weg -- derselbe
-- Schalter, mit dem die Auswahlliste ihren Rückfall erreichbar
-- macht.
do
    local SN = NeueWelt({ohneGlobal = {
        ["UnitGetDetailedHealPrediction"] = true}})
    local MN = SN.module.heilvorschau
    wahr("7b das Modul fehlt in der halben Welt", MN ~= nil)
    if MN then
        pruefe("7b ein Rechner ohne Füllfunktion gilt als brauchbar",
            MN.Kann(), false)
        local VN = SN.kern.vorlage
        -- Derselbe Instrumentbeleg wie in 7.
        wahr("7b kein Lebensbalken in der halben Welt",
            LebensbalkenLegen(SN, "gruppe") ~= nil
            and SN.module.leben.Balken(SN.rahmen.gruppe.knoepfe[1]) ~= nil)
        laeuft("7b ein Indikator ohne Füllfunktion wirft",
            VN.Hinzufuegen, "gruppe", {art = "heilvorschau",
                kennung = "probeheil", quelle = "heilvorschau"})
        SN.kern.kampf.Nachholen()
        local kN = SN.rahmen.gruppe.knoepfe[1]
        pruefe("7b ohne Füllfunktion wurde trotzdem gebaut",
            MN.satz[kN], nil)
    end
end

-- UND DIE GEGENRICHTUNG: in der vollen Welt gilt der Rechner als da.
-- Ohne sie wären die beiden Blöcke oben auch wahr, wenn Kann()
-- immer false gäbe.
pruefe("7c in der vollen Welt gilt der Rechner als nicht vorhanden",
    M.Kann(), true)

-------------------------------------------------
-- 8. Ein Füllen, das wirft, lässt nichts Halbes stehen
-------------------------------------------------
do
    local SN, wN = NeueWelt({vorschauWirft = true})
    local MN = SN.module.heilvorschau
    if MN then
        local VN = SN.kern.vorlage
        wahr("8 der Lebensbalken kam nicht in die Vorlage",
            type(LebensbalkenLegen(SN, "gruppe")) == "table")
        VN.Hinzufuegen("gruppe", {art = "heilvorschau",
            kennung = "probeheil", quelle = "heilvorschau"})
        local vorher = Stube.welt
        Stube.welt = wN
        laeuft("8 ein werfendes Füllen reisst den Aufbau mit",
            SN.kern.kampf.Nachholen)
        Stube.welt = vorher
        local kN = SN.rahmen.gruppe.knoepfe[1]
        local eN = MN.satz[kN]
        wahr("8 ohne Füllung wurde gar nichts gebaut", eN ~= nil)
        if eN then
            pruefe("8 nach dem Wurf steht ein Balken sichtbar da",
                eN.lagen["eigen"]._alpha, 0)
        end
    end
end

-------------------------------------------------
-- 9. Die Lauscher
-------------------------------------------------
pruefe("9 nicht alle vier Ereignisse sind angemeldet",
    M.angemeldet, 4)

-------------------------------------------------
-- 10. Der Bericht
-------------------------------------------------
do
    local z = M.Bericht("gruppe")
    wahr("10 der Bericht liefert keine Zeilen", type(z) == "table")
    wahr("10 der Bericht ist leer", type(z) == "table" and #z > 0)
end

print("---- heilvorschau_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
