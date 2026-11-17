--[[
Trockenlauf 0.27.0, erweitert 0.29.0 und 0.30.0: die Überblendung
(Kern/Deckkraft.lua).

0.29.0 hatte hier eine zweite Abblendart ("Schleier", eine schwarze
Lage über dem Knopf). Sie ist mit 0.30.0 wieder weg -- der Nutzer
wollte das Durchscheinen: "eigentlich reicht es doch die Opazität
entsprechend zu verändern". Abschnitt 11 hält den RUECKBAU fest, und
zwar nicht nur als Abwesenheit: die Schnittstelle ist ganz weg (eine
halbe wäre nach Regel 18 schlimmer als keine), die vierte Ebene
entsteht nicht mehr, und ein alter Schlüssel in der Datenbank des
Nutzers wird geraeumt.

Gemeldet: "das umschalten bzw. ablenden erfolgt sehr hart ohne
Übergang". Die Schnittstelle gab es (D.Dauer), nur hat sie niemand
gesetzt -- und der Weg darunter war eine Falle.

DIE SCHÄRFSTE BEHAUPTUNG DIESES LAUFS steht in Abschnitt 3:
UIFrameFadeIn UND UIFrameFadeOut WERDEN NIE GERUFEN. UIFrameFade ruft
frame:Show() (Blizzard_SharedXMLBase/FrameUtil.lua:361, in beiden
Quellbäumen byteidentisch), und Sanas Knöpfe sind geschützt -- ein
Lua-Show darauf ist im Kampf verboten, und außerhalb übergeht es
RegisterUnitWatch. Die Zeile stand bis 0.26.0 in Kern/Deckkraft und
hat nur deshalb nie zugeschlagen, weil D.Dauer nie gesetzt wurde.

WAS DIE ATTRAPPE NICHT KANN: eine Zeitachse. Play() setzt sofort den
Zielwert -- das ist der Zustand NACH dem Lauf, und mit
SetToFinalAlpha(true) der, auf dem der Rahmen stehenbleibt. "Hart
gesetzt" und "geblendet" enden damit auf demselben Alpha, und der
Unterschied ist am Ergebnis NICHT zu sehen. Gemessen wird er darum an
der Animation selbst: _von, _nach, _dauer, _gespielt.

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
local function nahe(t, ist, soll)
    if type(ist) ~= "number" or math.abs(ist - soll) > 1e-9 then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end

local DATEIEN = Stube.AusToc(WURZEL, TOC)

local function NeueWelt(zusatz)
    local w = {
        print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        name = "Nolaf", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
        verbunden = true, rolle = "HEALER",
        -- Die Reichweite bleibt AUS: dieser Lauf gilt der Deckkraft,
        -- und ein zweiter Wunschgeber machte jede Zahl unklar.
        zauberBekannt = {}, zauberImBuch = {},
    }
    for k, v in pairs(zusatz or {}) do w[k] = v end
    local SN, uN = Stube.Laden(WURZEL, DATEIEN, w)
    for _, ereignis in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
        for _, f in ipairs(w.rahmen or {}) do
            if f._ereignisse and f._ereignisse[ereignis] and f._skripte
                and f._skripte.OnEvent then
                pcall(f._skripte.OnEvent, f, ereignis)
            end
        end
    end
    return SN, w, uN
end

local S, welt, u = NeueWelt()
local D = S.kern.deckkraft
local Sp = S.kern.speicher

wahr("0 Kern/Deckkraft.lua nicht geladen", type(D) == "table")
if type(D) ~= "table" then
    print("---- deckkraft_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

-- EIN FRISCHER PRÜFKNOPF, nicht einer aus der Gruppe: der trägt schon
-- Wünsche von Modulen, und dann wäre nicht zu sagen, welcher Wunsch
-- welche Zahl verursacht hat. Deckkraft braucht nur SetAlpha/GetAlpha.
local function Knopf(w)
    return (w or u).CreateFrame("Button")
end

local function Gruppe(knopf) return knopf._blendGruppe end
local function Anim(knopf)
    local g = Gruppe(knopf)
    return g and g._anims and g._anims[1] or nil
end

-------------------------------------------------
-- 0. Die Vorgabe steht in Kern/Speicher, nicht im Modul
--
-- Regel 11: zwei Vorgaben für dieselbe Zahl machen die Prüfung blind.
-- D.RETTUNG ist KEINE zweite Vorgabe, sondern der Wert für "es gibt
-- gar keinen lesbaren Abschnitt" -- und dass die beiden
-- VERSCHIEDENE Dinge sind, wird unten gemessen.
-------------------------------------------------
do
    local t = Sp.Teil("deckkraft")
    wahr("0 der Abschnitt deckkraft fehlt in Kern/Speicher",
        type(t) == "table")
    if type(t) == "table" then
        pruefe("0 die Vorgabe \"dauer\"", t["dauer"], 0.25)
        -- UND SONST NICHTS. "art" stand hier von 0.29.0 bis 0.30.0;
        -- gemessen wird gegen die FRISCHE Datenbank (Regel 11), weil
        -- Abschnitt 11e weiter unten selbst einen Wert hineinschreibt,
        -- um die Raeumung zu prüfen.
        pruefe("0 die Vorgabe \"art\" steht noch da", t["art"], nil)
    end
    nahe("0 D.GlobaleDauer liest die Vorgabe nicht", D.GlobaleDauer(), 0.25)
    pruefe("0 D.MIN ist nicht 0 -- 0 muss \"hart\" heissen koennen", D.MIN, 0)
    pruefe("0 D.MAX", D.MAX, 1)
    nahe("0 D.SCHRITT", D.SCHRITT, 0.05)

    -- UND DER RETTUNGSWERT GILT NUR OHNE ABSCHNITT. Ohne diese
    -- Gegenrichtung wäre "D.GlobaleDauer gibt 0,25" auch wahr, wenn
    -- der Abschnitt gar nicht gelesen würde.
    local alt = t["dauer"]
    t["dauer"] = 0.6
    nahe("0 die Einstellung wird nicht gelesen", D.GlobaleDauer(), 0.6)
    t["dauer"] = alt
end

-------------------------------------------------
-- 1. Mit Dauer: die Blende wird aufgesetzt
-------------------------------------------------
do
    local k = Knopf()
    pruefe("1 ein frischer Knopf steht nicht auf 1", k._alpha, 1)
    D.Wunsch(k, "reichweite", 0.45)

    pruefe("1 das Ziel wurde nicht gemerkt", k._deckkraftZiel, 0.45)
    local a, g = Anim(k), Gruppe(k)
    wahr("1 es wurde keine Animation angelegt", a ~= nil and g ~= nil)
    if a and g then
        pruefe("1 die Blende fängt nicht beim alten Wert an", a._von, 1)
        pruefe("1 die Blende endet nicht beim Ziel", a._nach, 0.45)
        nahe("1 die Dauer ist nicht die Einstellung", a._dauer, 0.25)
    end

    -- UND SIE FOLGT DER EINSTELLUNG. Gegen 0,25 zu messen war zu
    -- wenig: das ist zugleich die Vorgabe, und eine festgenagelte 0,25
    -- im Code wäre genauso grün (Gegenprobe B04).
    do
        local tt = Sp.Teil("deckkraft")
        local alt = tt["dauer"]
        tt["dauer"] = 0.4
        local k2 = Knopf()
        D.Wunsch(k2, "reichweite", 0.45)
        nahe("1 die Dauer folgt der Einstellung nicht",
            Anim(k2) and Anim(k2)._dauer, 0.4)
        tt["dauer"] = alt
    end

    if a and g then
        pruefe("1 die Blende wurde nicht gespielt", g._gespielt, 1)
        -- OHNE DAS SPRINGT ER ZURÜCK auf den Wert von vorher.
        pruefe("1 SetToFinalAlpha(true) fehlt", g._final, true)
        pruefe("1 die Art der Animation", a._art, "Alpha")
    end
    -- Und am Ende steht der Knopf auf dem Ziel (die Attrappe hat keine
    -- Zeitachse, siehe Kopf).
    pruefe("1 der Knopf steht am Ende nicht auf dem Ziel", k._alpha, 0.45)

    -- ZURÜCK: dieselbe Blende, andersherum, UND VOM AKTUELLEN WERT.
    D.Wunsch(k, "reichweite", nil)
    pruefe("1 zurück: das Ziel wurde nicht gemerkt", k._deckkraftZiel, 1)
    if Anim(k) then
        pruefe("1 zurück: die Blende fängt nicht beim gedaempften Wert an",
            Anim(k)._von, 0.45)
        pruefe("1 zurück: die Blende endet nicht bei 1", Anim(k)._nach, 1)
        pruefe("1 zurück: nicht gespielt", Gruppe(k)._gespielt, 2)
    end
    pruefe("1 zurück: der Knopf steht nicht auf 1", k._alpha, 1)
end

-------------------------------------------------
-- 2. EINE Gruppe je Knopf, nicht je Wechsel
--
-- CreateAnimationGroup hat kein Gegenstueck zum Abraeumen; je Wechsel
-- eine neue hiesse, an einem Knopf Hunderte aufzuhaeufen.
-------------------------------------------------
do
    local k = Knopf()
    local vorher = #(welt.gruppen or {})
    for i = 1, 6 do
        D.Wunsch(k, "probe", (i % 2 == 0) and 0.5 or nil)
    end
    pruefe("2 je Wechsel entsteht eine neue Animationsgruppe",
        #(welt.gruppen or {}) - vorher, 1)

    -- UND ZWEIMAL DASSELBE STELLT NICHT NEU. Der Riegel dafür
    -- (_deckkraftZiel == ziel) war von keiner Behauptung gedeckt
    -- (Gegenprobe B20) -- und ohne ihn setzte der Takt der Reichweite
    -- fuenfmal je Sekunde eine neue Blende auf jeden Knopf.
    D.Wunsch(k, "probe", 0.5)
    local gespielt = Gruppe(k) and Gruppe(k)._gespielt or 0
    local angehalten = Gruppe(k) and Gruppe(k)._angehalten or 0
    D.Wunsch(k, "probe", 0.5)
    D.Wunsch(k, "probe", 0.5)
    pruefe("2 derselbe Wunsch stellt neu", Gruppe(k)._gespielt, gespielt)
    -- UND AM ANHALTEN. Ohne den Riegel läuft Stellen() durch, findet
    -- jetzt == ziel und setzt hart -- GESPIELT wird dann auch nicht,
    -- und am Zähler oben wäre nichts zu sehen (Gegenprobe B20).
    -- ANGEHALTEN wird dabei aber.
    pruefe("2 derselbe Wunsch hält die Blende an",
        Gruppe(k)._angehalten, angehalten)
    -- Und sie wurde wirklich mehrfach gespielt.
    wahr("2 die Gruppe wurde nicht mehrfach gespielt",
        Gruppe(k) and Gruppe(k)._gespielt >= 3)
    -- VOR JEDEM NEUEN LAUF WIRD ANGEHALTEN: zwei Laeufe auf demselben
    -- Rahmen ueberlagern sich.
    wahr("2 vor dem neuen Lauf wird nicht angehalten",
        Gruppe(k) and Gruppe(k)._angehalten >= 3)
end

-------------------------------------------------
-- 3. UIFrameFadeIn / UIFrameFadeOut WERDEN NIE GERUFEN
--
-- Die Begründung steht im Kopf: UIFrameFade ruft frame:Show(), und
-- Sanas Knöpfe sind geschützt. Gemessen an einem Zähler in der
-- Attrappe UND am Quelltext -- der Zähler allein wäre auch bei 0,
-- wenn gar nichts geblendet würde.
-------------------------------------------------
do
    pruefe("3 UIFrameFade wurde gerufen", welt.fadeGerufen or 0, 0)

    local f = io.open(WURZEL .. "/Kern/Deckkraft.lua")
    local text = f and f:read("*a") or ""
    if f then f:close() end
    wahr("3 Kern/Deckkraft ruft UIFrameFadeIn",
        text:find("UIFrameFadeIn(", 1, true) == nil)
    wahr("3 Kern/Deckkraft ruft UIFrameFadeOut",
        text:find("UIFrameFadeOut(", 1, true) == nil)
    -- Und die Attrappe HAT sie -- sonst wäre der Zähler oben auch 0,
    -- wenn es die Funktionen gar nicht gäbe.
    wahr("3 die Attrappe kennt UIFrameFadeIn nicht",
        type(u.UIFrameFadeIn) == "function")

    -- ERST DAS INSTRUMENT BELEGEN, DANN DAMIT MESSEN. "Der Zähler
    -- steht auf 0" ist auch wahr, wenn es den Zähler gar nicht gibt --
    -- genau das hat die Gegenprobe B27 gezeigt. Also einmal selbst
    -- rufen und nachsehen, dass er zählt; erst danach ist die Null
    -- oben eine Messung.
    do
        local vorher = welt.fadeGerufen or 0
        local probe = Knopf()
        laeuft("3 UIFrameFadeIn der Attrappe", u.UIFrameFadeIn,
            probe, 0.2, 1, 0.5)
        pruefe("3 die Attrappe zählt UIFrameFadeIn nicht mit",
            (welt.fadeGerufen or 0) - vorher, 1)
        pruefe("3 UIFrameFadeIn der Attrappe setzt das Alpha nicht",
            probe._alpha, 0.5)
        -- UND SIE RUFT Show() -- das ist der ganze Grund, warum Sana
        -- diesen Weg meidet (FrameUtil.lua:361).
        probe._gezeigt = false
        u.UIFrameFadeOut(probe, 0.2, 1, 0.5)
        pruefe("3 UIFrameFade ruft Show() nicht", probe._gezeigt, true)
        -- Den eigenen Ruf wieder abziehen, damit die Null in
        -- Abschnitt 6a davon nichts merkt.
        welt.fadeGerufen = vorher
    end

    -- UND SIE IST STRENG: eine Animationsart, die es nicht gibt, gibt
    -- NICHTS. Eine Attrappe, die jede Art annaehme, liesse einen
    -- Tippfehler in "Alpha" durchgehen (Gegenprobe B24).
    local probe = Knopf()
    local g = probe:CreateAnimationGroup()
    wahr("3 die Attrappe legt keine Gruppe an", type(g) == "table")
    if type(g) == "table" then
        wahr("3 die Attrappe nimmt \"Alpha\" nicht an",
            g:CreateAnimation("Alpha") ~= nil)
        -- "Translation" STAND HIER BIS 0.66.0 als Beispiel fuer eine
        -- erfundene Art -- seit der Aggroanimation gibt es sie
        -- wirklich. Jetzt ein Name, den Blizzards abschliessende
        -- Liste (UI.xsd:1588-1721) NICHT kennt.
        wahr("3 die Attrappe kennt \"Translation\" nicht",
            g:CreateAnimation("Translation") ~= nil)
        pruefe("3 die Attrappe nimmt eine erfundene Animationsart an",
            g:CreateAnimation("Schimmer"), nil)
        pruefe("3 die Attrappe nimmt \"alpha\" klein an",
            g:CreateAnimation("alpha"), nil)

        -- UND SIE PRUEFT DIE SCHLEIFEN- UND GLAETTUNGSNAMEN (0.66.0).
        --
        -- ANIMLOOPTYPE kennt drei Werte (UI.xsd:1495-1501),
        -- ANIMSMOOTHTYPE fuenf (1503-1511) -- beide abschliessend. Ein
        -- vierter oder sechster Name waere im Spiel ein Fehler, und
        -- eine Attrappe, die ihn klaglos annimmt, laesst ihn durch.
        -- Gemessen, weil die Aggroanimation genau davon lebt:
        -- Blinken und Pulsieren unterscheiden sich in "REPEAT" gegen
        -- "BOUNCE" und "NONE" gegen "IN_OUT".
        wahr("3 die Attrappe nimmt BOUNCE nicht an",
            pcall(g.SetLooping, g, "BOUNCE"))
        wahr("3 die Attrappe nimmt REPEAT nicht an",
            pcall(g.SetLooping, g, "REPEAT"))
        wahr("3 die Attrappe nimmt eine erfundene Schleifenart an",
            not pcall(g.SetLooping, g, "PINGPONG"))

        local a3 = g:CreateAnimation("Alpha")
        if a3 then
            wahr("3 die Attrappe nimmt IN_OUT nicht an",
                pcall(a3.SetSmoothing, a3, "IN_OUT"))
            wahr("3 die Attrappe nimmt OUT_IN nicht an",
                pcall(a3.SetSmoothing, a3, "OUT_IN"))
            wahr("3 die Attrappe nimmt eine erfundene Glaettung an",
                not pcall(a3.SetSmoothing, a3, "WEICH"))
        end
    end
end

-------------------------------------------------
-- 4. Dauer 0 heißt HART -- und zwar ohne Animation
-------------------------------------------------
do
    local k = Knopf()
    D.Dauer(k, 0)
    local vorher = #(welt.gruppen or {})
    D.Wunsch(k, "reichweite", 0.45)
    pruefe("4 hart: der Knopf steht nicht auf dem Ziel", k._alpha, 0.45)
    pruefe("4 hart: es wurde doch eine Animation angelegt",
        #(welt.gruppen or {}) - vorher, 0)
    pruefe("4 hart: es gibt eine Blende", Gruppe(k), nil)

    -- UND DIE GLOBALE EINSTELLUNG AUF 0 wirkt genauso.
    local t = Sp.Teil("deckkraft")
    local alt = t["dauer"]
    t["dauer"] = 0
    local k2 = Knopf()
    D.Wunsch(k2, "reichweite", 0.45)
    pruefe("4 global hart: der Knopf steht nicht auf dem Ziel", k2._alpha, 0.45)
    pruefe("4 global hart: es gibt eine Blende", Gruppe(k2), nil)
    t["dauer"] = alt

    -- D.Dauer(knopf, nil) gibt den Knopf an die globale Einstellung
    -- zurück. Ohne das wäre "je Knopf" eine Einbahnstrasse.
    local k3 = Knopf()
    D.Dauer(k3, 0)
    D.Wunsch(k3, "reichweite", 0.45)
    pruefe("4 Vorbedingung: k3 hat keine Blende", Gruppe(k3), nil)
    D.Dauer(k3, nil)
    D.Wunsch(k3, "reichweite", 0.6)
    wahr("4 D.Dauer(knopf, nil) gibt nicht an die Einstellung zurück",
        Gruppe(k3) ~= nil)
    nahe("4 die globale Dauer greift nicht", Anim(k3) and Anim(k3)._dauer, 0.25)
end

-------------------------------------------------
-- 5. Ein GEHEIMES GetAlpha
--
-- SetFromAlpha und SetToAlpha tragen SecretArgumentsAddAspect =
-- { Enum.SecretAspect.Alpha } (SimpleAnimAlphaAPIDocumentation.lua:38
-- und :49, beide Baeume) -- danach ist GetAlpha auf diesem Rahmen
-- geheim. Hier wird GetAlpha gelesen; ohne den Riegel wäre das
-- "jetzt or 1" ein Wahrheitstest auf einem Geheimwert.
-------------------------------------------------
do
    local k = Knopf()
    D.Wunsch(k, "reichweite", 0.45)
    welt.alphaGeheim = {[k] = true}
    welt.gefragt = {}
    local vorher = welt.geheimfragen or 0
    wahr("5 ein geheimes GetAlpha wirft",
        laeuft("5 Wunsch", D.Wunsch, k, "reichweite", 0.7))
    wahr("5 W.Lesbar wurde nicht gefragt",
        (welt.geheimfragen or 0) > vorher)
    wahr("5 nicht der Alphawert ging durch W.Lesbar",
        (welt.gefragt or {})["GEHEIM"] ~= nil)
    -- DER STARTWERT FAELLT AUF 1 -- nicht auf den Geheimwert, und auch
    -- nicht auf den gemerkten 0,45. Gemessen an einem Ziel, das NICHT 1
    -- ist: wäre es 1, ginge Stellen() in den harten Zweig ("nichts zu
    -- blenden") und die Animation bliebe unberuehrt.
    if Anim(k) then
        pruefe("5 der geheime Wert wurde als Startwert genommen",
            Anim(k)._von, 1)
        pruefe("5 das Ziel stimmt nicht", Anim(k)._nach, 0.7)
    end
    -- UND DER GLEICHSTAND SETZT HART: geheimes Alpha, Ziel 1.
    welt.alphaGeheim = {[k] = true}
    local gespielt5 = Gruppe(k) and Gruppe(k)._gespielt or 0
    wahr("5 der Gleichstand wirft",
        laeuft("5 Wunsch zurück", D.Wunsch, k, "reichweite", nil))
    pruefe("5 der Knopf steht am Gleichstand nicht auf 1", k._alpha, 1)
    -- EINE BLENDE VON 1 AUF 1 WIRD NICHT AUFGESETZT. Am Ergebnis ist
    -- das nicht zu sehen -- beides endet auf 1 --, also am Zähler
    -- (Gegenprobe B17).
    pruefe("5 der Gleichstand setzt eine Blende auf",
        Gruppe(k) and Gruppe(k)._gespielt, gespielt5)
    welt.alphaGeheim = nil
end

-------------------------------------------------
-- 6. Clients, die den Apparat nicht (ganz) haben
--
-- Zu jedem Rückfall gehört ein Schalter, der ihn erreichbar macht.
-------------------------------------------------
do
    -- a) GAR KEIN Animationssystem -> hart, kein Wurf.
    local S2, w2, u2 = NeueWelt({ohneAnimation = true})
    local D2 = S2.kern.deckkraft
    local k = Knopf(u2)
    wahr("6a ohne Animationssystem wirft es",
        laeuft("6a Wunsch", D2.Wunsch, k, "reichweite", 0.45))
    pruefe("6a ohne Animationssystem steht der Knopf nicht auf dem Ziel",
        k._alpha, 0.45)
    pruefe("6a ohne Animationssystem gibt es doch eine Gruppe",
        k._blendGruppe, nil)
    -- HIER TRAEGT DER ZAEHLER, und nur hier: das ist die EINZIGE
    -- Welt, in der der Rückfall überhaupt erreichbar ist. Die
    -- Behauptung in Abschnitt 3 ist auch ohne den Zähler grün
    -- (Gegenprobe B27) -- erst hier wird aus "Sana ruft es nicht" eine
    -- Messung statt einer Lesung.
    pruefe("6a ohne Animationssystem wird UIFrameFade gerufen",
        w2.fadeGerufen or 0, 0)
    wahr("6a die Attrappe dieser Welt kennt UIFrameFadeIn nicht",
        type(u2.UIFrameFadeIn) == "function")

    -- b) CreateAnimationGroup ja, SetToFinalAlpha NEIN. Ohne diesen
    -- Weg wäre nicht zu prüfen, dass Sana nach ALLEN Methoden
    -- fragt -- und ein Knopf würde blenden und dann zurueckspringen.
    local S3, w3, u3 = NeueWelt({ohneFinalAlpha = true})
    local D3 = S3.kern.deckkraft
    local k3 = Knopf(u3)
    wahr("6b ohne SetToFinalAlpha wirft es",
        laeuft("6b Wunsch", D3.Wunsch, k3, "reichweite", 0.45))
    pruefe("6b ohne SetToFinalAlpha wird trotzdem geblendet",
        k3._blendGruppe, nil)
    pruefe("6b ohne SetToFinalAlpha steht der Knopf nicht auf dem Ziel",
        k3._alpha, 0.45)

    -- c) Play WIRFT -> hart, damit der Knopf nicht auf dem Startwert
    -- stehenbleibt.
    local S4, w4, u4 = NeueWelt({animWirft = true})
    local D4 = S4.kern.deckkraft
    local k4 = Knopf(u4)
    wahr("6c ein werfendes Play wirft durch",
        laeuft("6c Wunsch", D4.Wunsch, k4, "reichweite", 0.45))
    pruefe("6c nach einem werfenden Play steht der Knopf nicht auf dem Ziel",
        k4._alpha, 0.45)
end

-------------------------------------------------
-- 7. Das Minimum aller ZAHLwuensche -- unverändert aus 0.1.0
-------------------------------------------------
do
    local k = Knopf()
    D.Wunsch(k, "reichweite", 0.45)
    D.Wunsch(k, "ausblender", 0.7)
    pruefe("7 nicht das Minimum gewonnen", k._deckkraftZiel, 0.45)
    D.Wunsch(k, "reichweite", nil)
    pruefe("7 nach dem Zuruecknehmen gilt der andere Wunsch nicht",
        k._deckkraftZiel, 0.7)
    -- EIN true IST KEIN WUNSCH: Stellen() ueberspringt alles, was
    -- keine Zahl ist.
    D.Wunsch(k, "unsinn", true)
    pruefe("7 ein true gilt als Wunsch", k._deckkraftZiel, 0.7)
    D.Wunsch(k, "ausblender", nil)
    D.Wunsch(k, "unsinn", nil)
    pruefe("7 ohne Wuensche steht der Knopf nicht auf 1", k._deckkraftZiel, 1)

    -- Zurücksetzen ist HART und hält eine laufende Blende an.
    D.Wunsch(k, "reichweite", 0.45)
    local vorher = Gruppe(k) and Gruppe(k)._angehalten or 0
    laeuft("7 Zurücksetzen", D.Zuruecksetzen, k)
    pruefe("7 Zurücksetzen setzt nicht auf 1", k._alpha, 1)
    pruefe("7 Zurücksetzen leert die Wuensche nicht", k._deckkraft, nil)
    pruefe("7 Zurücksetzen merkt sich das Ziel noch", k._deckkraftZiel, nil)
    wahr("7 Zurücksetzen hält die Blende nicht an",
        Gruppe(k) and Gruppe(k)._angehalten > vorher)
end

-------------------------------------------------
-- 8. DauerStellen: rasten, klemmen, verdorbene Datenbank
-------------------------------------------------
do
    nahe("8 der Regler rastet nicht", D.DauerStellen(0.42), 0.4)
    nahe("8 unter MIN wird nicht geklemmt", D.DauerStellen(-5), D.MIN)
    nahe("8 über MAX wird nicht geklemmt", D.DauerStellen(99), D.MAX)
    pruefe("8 eine Zeichenkette stellt die Dauer",
        D.DauerStellen("viel"), D.MAX)
    nahe("8 die 0 lässt sich nicht stellen", D.DauerStellen(0), 0)

    local t = Sp.Teil("deckkraft")
    for _, schlecht in ipairs({5, -1, "viel", "GEHEIM"}) do
        t["dauer"] = schlecht
        nahe("8 eine Dauer \"" .. tostring(schlecht)
            .. "\" aus der Datenbank wird genommen", D.GlobaleDauer(),
            D.RETTUNG)
    end
    t["dauer"] = 0.25
    nahe("8 nach dem Aufraeumen gilt die Einstellung nicht",
        D.GlobaleDauer(), 0.25)
end

-------------------------------------------------
-- 9. Der Bericht
-------------------------------------------------
do
    local K = S.rahmen.knopf
    -- Einen echten Gruppenknopf daempfen, damit die Zahlen etwas
    -- zählen.
    local einer = nil
    for knopf in pairs(K.alle or {}) do einer = einer or knopf end
    wahr("9 kein Knopf vorhanden", einer ~= nil)
    if einer then D.Wunsch(einer, "reichweite", 0.45) end

    local ok, zeilen = pcall(D.Bericht)
    wahr("9 der Bericht wirft", ok)
    if ok then
        local text = table.concat(zeilen, "\n")
        wahr("9 der Bericht nennt den Uebergang nicht",
            text:find("bergang", 1, true) ~= nil)
        wahr("9 der Bericht nennt den Rettungswert nicht",
            text:find("Rettungswert", 1, true) ~= nil)
        wahr("9 der Bericht zählt die Knöpfe nicht",
            text:find("pfe:", 1, true) ~= nil)
        -- WELCHE QUELLE einen Wunsch hat -- das weiß nur diese Stelle,
        -- und "alles ist grau" ist ohne sie nicht aufzuloesen.
        wahr("9 der Bericht nennt die Quelle nicht",
            text:find("reichweite", 1, true) ~= nil)
        local n = tonumber(text:match("gedämpft (%d+)"))
            or tonumber(text:match("gedaempft (%d+)"))
        wahr("9 der Bericht zählt keinen gedaempften Knopf", (n or 0) >= 1)
        if LAUT then for _, z in ipairs(zeilen) do print("   | " .. z) end end
    end

    -- UND DIE GEGENRICHTUNG: ohne Wunsch steht dort "keine".
    if einer then D.Wunsch(einer, "reichweite", nil) end
    local ok2, zeilen2 = pcall(D.Bericht)
    if ok2 then
        wahr("9 der Bericht sagt nicht \"keine\"",
            table.concat(zeilen2, "\n"):find("keine", 1, true) ~= nil)
    end
end

-------------------------------------------------
-- 10. /sana deckkraft
-------------------------------------------------
do
    for _, b in ipairs({"deckkraft", "deckkraft 0.5", "deckkraft 0",
                        "deckkraft unsinn", "deckkraft -3"}) do
        laeuft("10 /sana " .. b, u.SlashCmdList["SANA"], b)
    end
    -- JE BEFEHL SOFORT MESSEN und nicht nach der Schleife: dort galt
    -- schon der letzte ("-3", also 0).
    laeuft("10 /sana deckkraft 0.5", u.SlashCmdList["SANA"], "deckkraft 0.5")
    nahe("10 /sana deckkraft 0.5 hat nicht gestellt", D.GlobaleDauer(), 0.5)
    laeuft("10 /sana deckkraft 0", u.SlashCmdList["SANA"], "deckkraft 0")
    nahe("10 /sana deckkraft 0 hat nicht gestellt", D.GlobaleDauer(), 0)
    -- Eine Zeichenkette ist kein Unterbefehl, sondern der Bericht.
    laeuft("10 /sana deckkraft unsinn", u.SlashCmdList["SANA"], "deckkraft unsinn")
    nahe("10 \"unsinn\" hat die Dauer gestellt", D.GlobaleDauer(), 0)
    D.DauerStellen(0.25)

    -- UND "schleier" IST KEIN UNTERBEFEHL MEHR (0.30.0): wo 0.29.0
    -- die Art umstellte, steht jetzt der Bericht. Ohne diese Zeile
    -- wäre der Rueckbau am Befehl von keiner Behauptung gedeckt.
    laeuft("10 /sana deckkraft schleier", u.SlashCmdList["SANA"],
        "deckkraft schleier")
    nahe("10 \"schleier\" hat die Dauer gestellt", D.GlobaleDauer(), 0.25)
end

-------------------------------------------------
-- 11. DER SCHLEIER IST WIEDER WEG (0.30.0)
--
-- 0.29.0 legte an jedem Knopf eine vierte Ebene an und faerbte sie
-- schwarz, statt den Knopf durchsichtig zu machen -- gebaut gegen
-- einen Farbbefund ("Braun zu gelb beim abblenden"). Der Nutzer wollte
-- das nicht: "eigentlich reicht es doch die Opazität entsprechend zu
-- verändern also ausser Reichweite wird durchscheinend". Der eigene
-- Vorgänger macht genau das, und die
-- Farbmischung ist dort dieselbe -- sie ist der Preis des
-- Durchscheinens, kein Fehler.
--
-- EIN RUECKBAU BRAUCHT EIGENE BEHAUPTUNGEN. "Der Schleier ist weg" als
-- blosse Abwesenheit wäre auch wahr, wenn Rahmen/Knopf ihn weiter
-- anlegte und nur niemand ihn faehrt. Darum vier Richtungen: das Feld,
-- das Verhalten am ECHTEN Knopf, die Schnittstelle, und der alte
-- Schlüssel in der Datenbank.
-------------------------------------------------
do
    -- EINE FRISCHE WELT, und das ist nicht Zierde: Abschnitt 6 lädt
    -- drei weitere Welten, und Stube.Attrappe kennt nur die ZULETZT
    -- geladene. In der ersten Welt griff hier noch animWirft aus
    -- Welt 4, Play warf, und der Knopf wurde hart gesetzt -- die
    -- Behauptung "die Blende lief auf dem Knopf" war rot, ohne dass am
    -- Code etwas falsch war. Derselbe Fund wie in 0.22.0.
    local S11 = NeueWelt()
    local D11 = S11.kern.deckkraft
    local Sp11 = S11.kern.speicher
    local K = S11.rahmen.knopf
    local knopf = nil
    for k in pairs(K.alle or {}) do knopf = knopf or k end
    wahr("11 kein echter Knopf vorhanden", knopf ~= nil)

    if knopf then
        -- a) KEIN FELD UND KEINE EBENE MEHR. Gemessen am echten Knopf,
        -- weil ihn Rahmen/Knopf anlegt -- ein Pruefrahmen hatte auch
        -- in 0.29.0 keinen.
        pruefe("11a der Knopf hat noch einen Schleier", knopf.schleier, nil)
        pruefe("11a der Knopf hat noch eine Schleiertextur",
            knopf.schleierTextur, nil)
        -- UND DIE DREI EBENEN STEHEN NOCH. Ohne diese Zeilen wäre
        -- "kein Schleier" auch wahr, wenn der Rueckbau die halbe
        -- Ebenenordnung mitgenommen hätte.
        wahr("11a die Ebene \"mitte\" fehlt", knopf.mitte ~= nil)
        wahr("11a die Ebene \"ueber\" fehlt", knopf.ueber ~= nil)
        if knopf.mitte and knopf.ueber then
            wahr("11a \"ueber\" liegt nicht ueber \"mitte\"",
                knopf.ueber:GetFrameLevel() > knopf.mitte:GetFrameLevel())
        end

        -- b) EIN WUNSCH FAEHRT DEN KNOPF SELBST -- am echten Knopf,
        -- nicht am Pruefrahmen. Genau hier handelte 0.29.0 anders: der
        -- Knopf blieb auf 1 und die Lage darüber trug den Wert.
        D11.Zuruecksetzen(knopf)
        local vorher = knopf._blendGruppe
            and knopf._blendGruppe._gespielt or 0
        D11.Wunsch(knopf, "reichweite", 0.45)
        nahe("11b der echte Knopf wurde nicht durchsichtig",
            knopf._alpha, 0.45)
        -- AM ZAEHLER und nicht an der Existenz der Gruppe: sie wird
        -- wiederverwendet, "es gibt eine Gruppe" ist nach dem ersten
        -- Fahren immer wahr.
        wahr("11b die Blende lief nicht auf dem Knopf",
            (knopf._blendGruppe and knopf._blendGruppe._gespielt or 0)
                > vorher)
        local a = knopf._blendGruppe and knopf._blendGruppe._anims[1]
        wahr("11b keine Animation am Knopf", a ~= nil)
        if a then nahe("11b die Blende zielt nicht auf 0,45", a._nach, 0.45) end
        D11.Zuruecksetzen(knopf)
        nahe("11b Zurücksetzen lässt den Knopf gedaempft",
            knopf._alpha, 1)
    end

    -- c) DIE SCHNITTSTELLE IST GANZ WEG. Regel 18: eine, die etwas
    -- annimmt und nichts tut, ist schlimmer als keine -- und wer
    -- D.Art() noch findet, baut darauf.
    for _, name in ipairs({"Art", "ArtStellen", "ARTEN", "ART_VORGABE",
                           "Schleier"}) do
        pruefe("11c D." .. name .. " steht noch da", D11[name], nil)
    end

    -- d) UND AM QUELLTEXT. Der Weg oben ist auch grün, wenn
    -- Rahmen/Knopf die Ebene weiter anlegt und bloss niemand sie
    -- faehrt -- dann bezahlte jeder Heiler einen Rahmen und eine
    -- Textur je Knopf für nichts.
    do
        local f = io.open(WURZEL .. "/Rahmen/Knopf.lua")
        local text = f and f:read("*a") or ""
        if f then f:close() end
        wahr("11d Rahmen/Knopf.lua ist nicht lesbar", #text > 0)
        wahr("11d Rahmen/Knopf legt noch einen Schleier an",
            text:find("schleier", 1, true) == nil)
        wahr("11d Rahmen/Knopf setzt noch eine Ebene +15",
            text:find("GetFrameLevel() + 15", 1, true) == nil)
        -- UND ETWAS, DAS BLEIBT -- sonst wäre die Zeile oben auch
        -- wahr, wenn die Datei leer gelesen würde.
        --
        -- Bis 0.55.5 standen hier die festen Zahlen "+ 5" und "+ 10":
        -- die drei Ebenen lagen auf knopf+1, +5 und +10. Seit 0.56.0
        -- holt Rahmen/Knopf die Bandbasen aus I.EbeneBasis -- eine
        -- Stelle statt zweier (sie standen auch in
        -- Oberflaeche/Designer) -- und die Zahlen stehen dort nicht
        -- mehr. Der Riegel fragt darum nach dem, was heute dasteht.
        wahr("11d Rahmen/Knopf holt die Bandbasen nicht aus"
            .. " I.EbeneBasis", text:find("EbeneBasis", 1, true) ~= nil)
    end

    -- e) DER ALTE SCHLUESSEL WIRD GERAEUMT (Kern/Speicher, ENTFALLEN).
    -- Auffüllen zieht nur FEHLENDE Schlüssel nach und räumt keinen
    -- ueberzaehligen -- "art" stuende sonst für immer in der
    -- SavedVariables jedes Nutzers, der 0.29.0 gefahren hat.
    do
        local t = Sp11.Teil("deckkraft")
        wahr("11e kein Abschnitt deckkraft", type(t) == "table")
        if type(t) == "table" then
            t["art"] = "schleier"
            pruefe("11e Vorbedingung: der Schlüssel steht nicht",
                Sp11.Teil("deckkraft")["art"], "schleier")
            Sp11.Laden()
            pruefe("11e Sp.Laden räumt den Schlüssel nicht",
                Sp11.Teil("deckkraft")["art"], nil)
            -- MEHRFACH AUSFUEHRBAR: ein zweiter Lauf findet nichts und
            -- darf nicht werfen.
            laeuft("11e ein zweiter Sp.Laden", Sp11.Laden)
            pruefe("11e der Schlüssel kam zurück",
                Sp11.Teil("deckkraft")["art"], nil)
            -- UND DER ABSCHNITT UEBERLEBT DIE RAEUMUNG. Ohne diese
            -- Zeile wäre "art ist nil" auch wahr, wenn das Laden den
            -- ganzen Abschnitt abgeraeumt hätte.
            nahe("11e die Dauer ist nach dem Laden weg",
                Sp11.Teil("deckkraft")["dauer"], 0.25)
        end
    end
end

-------------------------------------------------
-- 12. DIE GRUNDDECKKRAFT (0.86.0)
--
-- Verlangt: "einen generellen Opacity-Regler für die
-- Unitframegruppen". Ein Wert für alle Unitframes; die Wünsche
-- (Reichweite) werden DARAUFGERECHNET, nicht dagegen geboten.
-------------------------------------------------
do
    local S12, w12, u12 = NeueWelt()
    local D12 = S12.kern.deckkraft
    local K12 = S12.rahmen.knopf
    local alle = {}
    for knopf in pairs(K12.alle or {}) do alle[#alle + 1] = knopf end
    wahr("12 keine Knoepfe -- nichts geprueft", #alle >= 5)

    -- a) Die Vorgabe ist VOLL, und sie steht in Kern/Speicher.
    pruefe("12a die Vorgabe", D12.Grund(), 1)
    pruefe("12a die Vorgabe steht nicht im Speicher",
        u12._G.SanaDB.deckkraft and u12._G.SanaDB.deckkraft.grund, 1)
    for _, knopf in ipairs(alle) do
        pruefe("12a ein Knopf steht ohne Zutun nicht voll", knopf._alpha or 1, 1)
    end

    -- b) Stellen: gespeichert, und JEDER Knopf zieht nach -- hart.
    local einer = alle[1]
    local gespieltVorher = einer._blendGruppe and einer._blendGruppe._gespielt or 0
    pruefe("12b GrundStellen gibt nicht zurueck, was gilt", D12.GrundStellen(0.5), 0.5)
    pruefe("12b nicht gespeichert", u12._G.SanaDB.deckkraft.grund, 0.5)
    for _, knopf in ipairs(alle) do
        nahe("12b ein Knopf zieht nicht nach", knopf._alpha, 0.5)
    end
    pruefe("12b der Regler blendet statt hart zu setzen",
        einer._blendGruppe and einer._blendGruppe._gespielt or 0, gespieltVorher)

    -- c) MALGENOMMEN: ausser Reichweite bleibt unterscheidbar.
    D12.Wunsch(einer, "reichweite", 0.45)
    nahe("12c Grund und Wunsch werden nicht malgenommen", einer._alpha, 0.225)
    pruefe("12c das Ziel nennt nicht mehr den Wunsch", einer._deckkraftZiel, 0.45)
    -- Der Grund aendert sich, WAEHREND ein Wunsch steht.
    D12.GrundStellen(0.8)
    nahe("12c ein gedaempfter Knopf zieht nicht nach", einer._alpha, 0.36)
    D12.Wunsch(einer, "reichweite", nil)
    nahe("12c ohne Wunsch steht der Knopf nicht auf dem Grund", einer._alpha, 0.8)
    -- Zurücksetzen: auf den Grund, nicht auf 1.
    D12.Wunsch(einer, "reichweite", 0.45)
    D12.Zuruecksetzen(einer)
    nahe("12c Zuruecksetzen geht nicht auf den Grund", einer._alpha, 0.8)
    D12.Wunsch(einer, "reichweite", 0.45)
    nahe("12c nach dem Zuruecksetzen wirkt ein Wunsch nicht", einer._alpha, 0.36)
    D12.Wunsch(einer, "reichweite", nil)

    -- d) Rasten, klemmen, Unsinn.
    nahe("12d rastet nicht", D12.GrundStellen(0.53), 0.55)
    nahe("12d nach unten nicht geklemmt", D12.GrundStellen(0), D12.GRUND_MIN)
    wahr("12d die untere Grenze ist null -- ein unsichtbares Unitframe nimmt Klicks an",
        D12.GRUND_MIN > 0)
    nahe("12d nach oben nicht geklemmt", D12.GrundStellen(3), 1)
    D12.GrundStellen(0.6)
    nahe("12d Unsinn aendert den Wert", D12.GrundStellen("viel"), 0.6)
    -- Eine verdorbene Datenbank: voll, kein Fehler.
    u12._G.SanaDB.deckkraft.grund = "kaputt"
    pruefe("12d verdorbener Wert", D12.Grund(), 1)
    u12._G.SanaDB.deckkraft.grund = 0
    pruefe("12d ein gespeichertes 0 macht unsichtbar", D12.Grund(), 1)

    -- e) EIN NEUER KNOPF steht gleich auf dem Grund.
    D12.GrundStellen(0.4)
    local neu
    laeuft("12e Anlegen", function()
        neu = K12.Anlegen(u12.UIParent, "spieler")
    end)
    wahr("12e kein neuer Knopf", type(neu) == "table")
    if type(neu) == "table" then
        nahe("12e ein neuer Knopf steht voll", neu._alpha, 0.4)
    end

    -- f) Der Bericht nennt sie.
    local text = table.concat(D12.Bericht(), "\n")
    wahr("12f der Bericht nennt die Grunddeckkraft nicht",
        text:find("Grunddeckkraft: 0.40", 1, true) ~= nil)

    -- g) DER REGLER auf der Seite "Anordnen", neben der Skala.
    local F12 = S12.oberflaeche.fenster
    local function Sammeln(inhalt, feld, treffer)
        for _, b in ipairs(inhalt._sanaBausteine or {}) do
            if b[feld] then treffer[#treffer + 1] = b end
            for _, fach in ipairs(b._sanaFaecher or {}) do
                Sammeln(fach, feld, treffer)
            end
        end
        return treffer
    end
    pruefe("12g anordnen oeffnet nicht", F12.Oeffnen("anordnen"), true)
    local seite = F12.seiten["anordnen"]
    if seite and seite.inhalt then
        local regler = Sammeln(seite.inhalt, "regler", {})
        local anzeigen = Sammeln(seite.inhalt, "anzeige", {})
        -- NACH DER BESCHRIFTUNG, nicht nach dem Platz (0.135.0): die
        -- Skalierung ist von dieser Seite weggezogen, der
        -- Deckkraftregler ist darum nicht mehr der zweite.
        local dk = nil
        for _, r in ipairs(regler) do
            if r.marke and r.marke:GetText() == "Deckkraft" then dk = r end
        end
        if dk then
            regler[2] = dk
            regler[2].regler:SetValue(0.7)
            nahe("12g der Regler schreibt die Grunddeckkraft nicht", D12.Grund(), 0.7)
            nahe("12g der Regler zieht die Knoepfe nicht nach", einer._alpha, 0.7)
            -- Und die Skala daneben ist noch die Skala.
            local skalaVorher = S12.kern.skala.Jetzt()
            pruefe("12g der Deckkraftregler verstellt die Skalierung",
                S12.kern.skala.Jetzt(), skalaVorher)
        elseif #anzeigen >= 2 then
            D12.GrundStellen(0.5)
            anzeigen[2].plus._skripte.OnClick()
            wahr("12g der Rueckfallregler schreibt die Grunddeckkraft nicht",
                D12.Grund() > 0.5)
        else
            melde("12g kein Deckkraftregler auf der Seite")
        end
    else
        melde("12g die Seite anordnen ist nicht gebaut")
    end
end

print("---- deckkraft_dry: " .. (fehler == 0 and "alles gut"
    or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
