--[[
Trockenlauf 0.28.0: die Kopfleiste (dritte Indikatorebene, Kasten in
voller Knopfbreite).

Verlangt war: "die Kopfleiste die wir im Vorgänger gebaut haben fehlt noch
als Indikator". Im eigenen Vorgänger ist das ein eigener Indikatortyp
 mit eigenem SetColor und einem
BreiteNachziehen an OnSizeChanged -- weil die Auslegeschleife des Vorbilds genau
EINEN Ankerpunkt setzt und ein zweiter Anker für die Breite danach weg
wäre.

In Sana ist es ein KASTEN. Dazu brauchte es zwei Dinge, und dieser Lauf
gilt beiden:

  1. BREITE 0 HEISST DAS MASS DES KNOPFES, je Achse. Vorher gab 0 das
     Rueckfallmass 12 -- genau die Falle, die bei "rahmen" schon einmal
     dastand ("aus 0/0 wurde ein 12x12-Kästchen oben links, was nach
     einem kaputten Indikator aussieht und keiner war").

  2. EINE DRITTE EBENE. Eine Leiste ist ein Hintergrundstreifen, auf
     dem Name und Stufe STEHEN sollen:
       * auf "flaeche" liegt sie UNTER dem Lebensbalken -- unsichtbar,
         denn ein StatusBar deckt alles auf seiner Fläche zu;
       * auf "ueber" liegt sie bei DERSELBEN Ebene wie die Texte, und
         unter Rahmen gleicher Ebene ist die Zeichenfolge NICHT
         festgelegt.
     Der Vorgänger löst es mit festen Ebenen (Leiste 1, Texte 10);
     knopf.mitte ist dieselbe Ordnung in Sanas Begriffen.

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
-- P.Groesse RASTET AUF DAS BILDPUNKTGITTER (Kern/Pixel, mit der
-- Skala) -- 140 wird zu 140,2667. Gemessen wird darum mit Toleranz: die
-- Behauptung ist "es nimmt das Maß des Knopfes", nicht "es rundet
-- nicht". Die Rundung selbst misst skala_dry.
local function nahe(t, ist, soll)
    if type(ist) ~= "number" or math.abs(ist - soll) > 1 then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet etwa "
            .. tostring(soll))
    end
end
local function laeuft(t, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then melde(t .. " wirft: " .. tostring(err)) end
    return ok
end

local DATEIEN = Stube.AusToc(WURZEL, TOC)

local welt = {
    print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", klasse = "PRIEST", kraftTyp = 0, kraftToken = "MANA",
    zeiger = {0, 0}, keineVorlagen = KARG, verbunden = true,
    rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
}
local S, u = Stube.Laden(WURZEL, DATEIEN, welt)
local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, ereignis, ...)
        end
    end
end
Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")

local I = S.rahmen.indikator
local V = S.kern.vorlage
local K = S.rahmen.knopf
local D = S.oberflaeche and S.oberflaeche.designer

-------------------------------------------------
-- 1. Die drei Ebenen, und BEIDE Listen sind dieselbe
--
-- Kern/Vorlage lädt VOR Rahmen/Indikator und kann I.EBENEN nicht
-- lesen -- die Werte stehen darum zweimal da. Genau deshalb wird hier
-- gemessen, dass sie gleich sind: eine Abschrift, die auseinanderlaeuft,
-- ist Regel 8, und hier ist sie unvermeidlich.
-------------------------------------------------
pruefe("1 Zahl der Ebenen", #I.EBENEN, 3)
pruefe("1 Ebene 1", I.EBENEN[1], "flaeche")
pruefe("1 Ebene 2", I.EBENEN[2], "mitte")
pruefe("1 Ebene 3", I.EBENEN[3], "ueber")

do
    local feld = nil
    for _, f in ipairs(V.FELDER) do
        if f.name == "ebene" then feld = f end
    end
    wahr("1 das Feld \"ebene\" fehlt in V.FELDER", feld ~= nil)
    if feld then
        pruefe("1 V.FELDER kennt eine andere Zahl von Ebenen",
            #feld.werte, #I.EBENEN)
        for i, e in ipairs(I.EBENEN) do
            pruefe("1 V.FELDER weicht bei Ebene " .. i .. " ab",
                feld.werte[i], e)
        end
    end

    -- UND JEDE HAT EINEN DEUTSCHEN NAMEN. Ohne das stuende im Designer
    -- der rohe Schlüssel "mitte" in der Auswahl.
    if D and D.EBENE_NAME then
        for _, e in ipairs(I.EBENEN) do
            wahr("1 die Ebene \"" .. e .. "\" hat keinen Namen",
                type(D.EBENE_NAME[e]) == "string"
                and D.EBENE_NAME[e] ~= "")
        end
    end
end

-------------------------------------------------
-- 2. I.EbeneZu -- die EINE Stelle, die zuordnet
--
-- Bis 0.27.0 stand dieselbe Zeile zweimal (Module/Indikatoren und
-- Oberflaeche/Designer). Mit drei Werten wäre das die dritte
-- Gelegenheit, sie auseinanderlaufen zu lassen.
-------------------------------------------------
do
    local f, m, ue = {"F"}, {"M"}, {"U"}
    pruefe("2 fläche", I.EbeneZu("flaeche", f, m, ue), f)
    pruefe("2 mitte", I.EbeneZu("mitte", f, m, ue), m)
    pruefe("2 über", I.EbeneZu("ueber", f, m, ue), ue)
    -- OHNE ANGABE "ueber", nicht "mitte": was ohne Ebene gespeichert
    -- ist, lag bisher oben, und eine neue Ebene darf bestehende
    -- Vorlagen nicht umsortieren.
    pruefe("2 ohne Angabe", I.EbeneZu(nil, f, m, ue), ue)
    pruefe("2 ein erfundener Schlüssel", I.EbeneZu("unsinn", f, m, ue), ue)
    -- UND DER RUECKFALL: ein Aufrufer ohne mittleren Rahmen bekommt
    -- "ueber" statt nil -- ein Indikator ohne Eltern wäre ein
    -- Lua-Fehler.
    pruefe("2 ohne mittleren Rahmen", I.EbeneZu("mitte", f, nil, ue), ue)
end

-------------------------------------------------
-- 3. knopf.mitte liegt ZWISCHEN den beiden
-------------------------------------------------
local knopf = nil
for k in pairs(K.alle or {}) do knopf = knopf or k end
wahr("3 kein Knopf vorhanden", knopf ~= nil)
if knopf then
    wahr("3 knopf.mitte fehlt", type(knopf.mitte) == "table")
    if knopf.mitte then
        local fl = knopf.flaeche:GetFrameLevel()
        local mi = knopf.mitte:GetFrameLevel()
        local ue = knopf.ueber:GetFrameLevel()
        wahr("3 die mittlere Ebene liegt nicht über der Fläche -> "
            .. tostring(fl) .. "/" .. tostring(mi), mi > fl)
        wahr("3 die mittlere Ebene liegt nicht unter den Texten -> "
            .. tostring(mi) .. "/" .. tostring(ue), mi < ue)
        -- Und sie deckt den ganzen Knopf, wie die anderen zwei.
        -- SetAllPoints merkt sich _alle (die Attrappe übernimmt dabei
        -- die Maße des Ziels), nicht einen Punkt in _punkte.
        wahr("3 die mittlere Ebene deckt nicht den ganzen Knopf",
            knopf.mitte._alle ~= nil)
    end
end

-------------------------------------------------
-- 4. kasten: 0 HEISST DAS MASS DES BEZUGS, je Achse
-------------------------------------------------
do
    local bezug = u.CreateFrame("Frame")
    bezug:SetSize(140, 46)
    local halter = u.CreateFrame("Frame", nil, bezug)

    local function Kasten(breite, hoehe)
        local teil = I.Anlegen(halter, {art = "kasten"})
        I.Stellen(teil, {art = "kasten", anker = "TOP", x = 0, y = 0,
            breite = breite, hoehe = hoehe, farbe = {0, 0, 0, 0.8}}, bezug)
        return teil
    end

    local a = Kasten(0, 14)
    nahe("4 Breite 0 nimmt nicht die Knopfbreite", a.region._breite, 140)
    nahe("4 Breite 0 verändert die eigene Höhe", a.region._hoehe, 14)

    local b = Kasten(30, 0)
    nahe("4 Höhe 0 nimmt nicht die Knopfhoehe", b.region._hoehe, 46)
    nahe("4 Höhe 0 verändert die eigene Breite", b.region._breite, 30)

    local c = Kasten(0, 0)
    nahe("4 beide 0: nicht die Knopfbreite", c.region._breite, 140)
    nahe("4 beide 0: nicht die Knopfhoehe", c.region._hoehe, 46)

    -- UND GESETZTE MASSE BLEIBEN GESETZT. Ohne die Gegenrichtung wäre
    -- oben auch grün, wenn JEDER Kasten die Knopfmasse naehme.
    local d2 = Kasten(30, 8)
    nahe("4 eine gesetzte Breite wird uebergangen", d2.region._breite, 30)
    nahe("4 eine gesetzte Höhe wird uebergangen", d2.region._hoehe, 8)

    -- DIE BREITE FOLGT DEM KNOPF: derselbe Eintrag an einem anderen
    -- Bezug gibt ein anderes Maß. Das ist die Behauptung, die aus
    -- "0 ist ein Maß" erst "die Leiste folgt dem Knopf" macht.
    local breiter = u.CreateFrame("Frame")
    breiter:SetSize(260, 46)
    local e = I.Anlegen(halter, {art = "kasten"})
    I.Stellen(e, {art = "kasten", anker = "TOP", x = 0, y = 0,
        breite = 0, hoehe = 14, farbe = {0, 0, 0, 1}}, breiter)
    nahe("4 die Breite folgt dem Bezug nicht", e.region._breite, 260)

    -- OHNE AUSDRUECKLICHEN BEZUG GILT DER ELTERNRAHMEN. I.Stellen hat
    -- dafür "bezug = bezug or region:GetParent()", und damit ist 0 auch
    -- in der Designer-Vorschau ein Maß -- dort wird ohne Bezug
    -- gerufen. Die erste Fassung dieser Prüfung hat hier das
    -- Rueckfallmass erwartet und damit das Falsche behauptet.
    local f2 = I.Anlegen(halter, {art = "kasten"})
    wahr("4 ohne Bezug wirft es",
        laeuft("4 Stellen ohne Bezug", I.Stellen, f2,
            {art = "kasten", anker = "TOP", breite = 0, hoehe = 0}, nil))
    nahe("4 ohne Bezug gilt nicht der Elternrahmen",
        f2.region._breite, halter:GetWidth())

    -- UND ERST EIN BEZUG OHNE MASS gibt das Rueckfallmass. Den Fall
    -- gibt es: ein Rahmen, der noch nicht ausgelegt ist, hat Breite 0 --
    -- und ohne diesen Riegel ginge eine 0 als Maß an P.Groesse.
    local leer = u.CreateFrame("Frame")
    leer:SetSize(0, 0)
    local f3 = I.Anlegen(halter, {art = "kasten"})
    wahr("4 ein Bezug ohne Maß wirft",
        laeuft("4 Stellen mit masslosem Bezug", I.Stellen, f3,
            {art = "kasten", anker = "TOP", breite = 0, hoehe = 0}, leer))
    nahe("4 ein Bezug ohne Maß gibt nicht das Rueckfallmass",
        f3.region._breite, I.MASS_RUECKFALL)
    nahe("4 ein Bezug ohne Maß gibt nicht das Rueckfallmass (Höhe)",
        f3.region._hoehe, I.MASS_RUECKFALL)
end

-------------------------------------------------
-- 5. Der Katalogeintrag
-------------------------------------------------
if D and D.KATALOG then
    local eintrag = nil
    for _, e in ipairs(D.KATALOG) do
        if e.name == "Kopfleiste" then eintrag = e end
    end
    wahr("5 der Katalogeintrag \"Kopfleiste\" fehlt", eintrag ~= nil)
    if eintrag then
        local v = eintrag.vorgabe
        pruefe("5 die Kopfleiste ist kein Kasten", v.art, "kasten")
        pruefe("5 die Kopfleiste hat keine volle Breite", v.breite, 0)
        wahr("5 die Kopfleiste hat keine eigene Höhe",
            type(v.hoehe) == "number" and v.hoehe > 0)
        -- DIE EBENE IST DER GANZE PUNKT.
        pruefe("5 die Kopfleiste liegt nicht auf der mittleren Ebene",
            v.ebene, "mitte")
        pruefe("5 die Kopfleiste sitzt nicht oben", v.anker, "TOP")
        wahr("5 die Kopfleiste hat keine Farbe mit Deckkraft",
            type(v.farbe) == "table" and #v.farbe == 4)
        -- JEDES FELD muss V.Pruefen bestehen, sonst weist V.Setzen es
        -- ab. V.Pruefen nimmt FELD und WERT, nicht einen ganzen
        -- Eintrag -- der erste Lauf dieser Prüfung hat das gemeldet.
        local nachName = {}
        for _, f in ipairs(V.FELDER) do nachName[f.name] = f end
        for schluessel, wert in pairs(v) do
            if schluessel ~= "kennung" then
                local feld = nachName[schluessel]
                wahr("5 \"" .. schluessel .. "\" ist kein Feld aus V.FELDER",
                    feld ~= nil)
                if feld then
                    wahr("5 der Wert von \"" .. schluessel
                        .. "\" besteht V.Pruefen nicht",
                        V.Pruefen(feld, wert) ~= false)
                end
            end
        end
    end

    -- UND DIE AGGROLEISTE HAT KEINE FESTGENAGELTE BREITE MEHR. Die 100
    -- war eine Vermutung über die Knopfbreite.
    -- UEBER DIE KENNUNG, nicht ueber den Namen: als 0.82.0 den
    -- Eintrag von "Aggro (Leiste)" in "Bedrohung (Leiste)" umbenannte,
    -- fand die Schleife ihn nicht mehr und pruefte NICHTS -- gruen.
    -- Darum auch die Zeile danach: gefunden muss er sein.
    local gefundenAL = false
    for _, e in ipairs(D.KATALOG) do
        if e.vorgabe and e.vorgabe.kennung == "aggroleiste" then
            gefundenAL = true
            pruefe("5 die Aggroleiste hat wieder eine feste Breite",
                e.vorgabe.breite, 0)
        end
    end
    pruefe("5 der Katalog kennt die Aggroleiste nicht", gefundenAL, true)
end

-------------------------------------------------
-- 6. Am ECHTEN Knopf: die Leiste hängt an knopf.mitte
--
-- Das ist die Behauptung, die aus den Abschnitten 2 und 3 erst eine
-- Wirkung macht: die Zuordnung muss am Knopf ankommen.
-------------------------------------------------
if knopf then
    local RAHMEN = knopf.rahmen or "gruppe"
    local liste = V.Indikatoren(RAHMEN)
    for i = #liste, 1, -1 do V.Entfernen(RAHMEN, liste[i].kennung) end

    local neu = V.Hinzufuegen(RAHMEN, {kennung = "pruefleiste",
        art = "kasten", quelle = "fest", anker = "TOP", x = 0, y = 0,
        breite = 0, hoehe = 14, farbe = {0, 0, 0, 0.8}, ebene = "mitte"})
    wahr("6 die Leiste liess sich nicht anlegen", neu ~= nil)

    if neu then
        laeuft("6 Indikatoren neu bauen", K.Auffrischen, knopf, "indikatoren")
        local teil = nil
        for _, e in ipairs(knopf.teile.indikatoren or {}) do
            if e.eintrag.kennung == neu.kennung then teil = e.teil end
        end
        wahr("6 die Leiste ist am Knopf nicht angelegt", teil ~= nil)
        if teil then
            -- UEBER DEN ZWISCHENRAHMEN (0.56.0). Jeder Indikator
            -- hängt seit dem Ebenenumbau an einem eigenen Rahmen,
            -- dessen Rahmenebene seinen Platz in der Liste trägt --
            -- anders ist ein Balken nicht unter einen Text zu
            -- bringen. Das Elternteil ist damit der Zwischenrahmen,
            -- SEIN Elternteil der Ebenenrahmen.
            pruefe("6 die Leiste hängt nicht an knopf.mitte",
                teil.region:GetParent():GetParent(), knopf.mitte)
            -- UND SIE IST SO BREIT WIE DER KNOPF.
            local kb = knopf:GetWidth()
            pruefe("6 die Leiste ist nicht so breit wie der Knopf",
                teil.region._breite, kb)

            -- DIE BREITE FOLGT EINER GROESSENAENDERUNG. Das ist der
            -- Weg, den der Vorgänger mit OnSizeChanged geht; in Sana gibt
            -- Rahmen/Knopf bei jeder Groessenaenderung
            -- R.AlleAuffrischen("groesse").
            laeuft("6 Knopf anders groß", K.Groesse, knopf, kb + 40, 46)
            local teil2 = nil
            for _, e in ipairs(knopf.teile.indikatoren or {}) do
                if e.eintrag.kennung == neu.kennung then teil2 = e.teil end
            end
            wahr("6 nach der Groessenaenderung ist die Leiste weg",
                teil2 ~= nil)
            if teil2 then
                pruefe("6 die Leiste folgt der neuen Knopfbreite nicht",
                    teil2.region._breite, knopf:GetWidth())
            end
        end

        -- UND DIE GEGENRICHTUNG: derselbe Eintrag auf "ueber" hängt
        -- woanders. Ohne sie wäre Abschnitt 6 auch grün, wenn JEDER
        -- Indikator an knopf.mitte landete.
        V.Setzen(RAHMEN, neu.kennung, "ebene", "ueber")
        laeuft("6 Indikatoren neu bauen", K.Auffrischen, knopf, "indikatoren")
        local oben = nil
        for _, e in ipairs(knopf.teile.indikatoren or {}) do
            if e.eintrag.kennung == neu.kennung then oben = e.teil end
        end
        if oben then
            pruefe("6 ebene = über hängt trotzdem an knopf.mitte",
                oben.region:GetParent():GetParent(), knopf.ueber)
        end
        V.Entfernen(RAHMEN, neu.kennung)
    end
end

-------------------------------------------------
-- 7. In der Designer-Vorschau genauso
-------------------------------------------------
if D and not KARG then
    local F = S.oberflaeche.fenster
    laeuft("7 Designer öffnen", F.Oeffnen, "designer")
    local teile = D.teile
    wahr("7 die Vorschau hat keine Teile", type(teile) == "table")
    -- Die drei Unterrahmen der Vorschau müssen dieselbe Ordnung haben
    -- wie am Knopf. Gelesen wird über einen Indikator: die Rahmen
    -- selbst sind dateilokal, und das soll so bleiben.
    local f, m, ue = nil, nil, nil
    if D.VorschauEbenen then f, m, ue = D.VorschauEbenen() end
    wahr("7 die drei Vorschauebenen sind nicht zu lesen",
        f ~= nil and m ~= nil and ue ~= nil)
    if f and m and ue then
        wahr("7 die mittlere Vorschauebene liegt nicht über der Fläche",
            m:GetFrameLevel() > f:GetFrameLevel())
        wahr("7 die mittlere Vorschauebene liegt nicht unter den Texten",
            m:GetFrameLevel() < ue:GetFrameLevel())

        -- UND EIN EINTRAG MIT ebene = "mitte" LANDET DORT. Die Ordnung
        -- der drei Rahmen sagt nichts darüber, wer darauf gelegt wird
        -- -- genau diese Lücke hat die Gegenprobe L16 gezeigt.
        local ART = D.Vorlagenart()
        local liste = V.Indikatoren(ART)
        for i = #liste, 1, -1 do V.Entfernen(ART, liste[i].kennung) end
        local neu = V.Hinzufuegen(ART, {kennung = "vorschauleiste",
            art = "kasten", quelle = "fest", anker = "TOP", x = 0, y = 0,
            breite = 0, hoehe = 14, farbe = {0, 0, 0, 0.8},
            ebene = "mitte"})
        wahr("7 die Leiste liess sich in der Vorlage nicht anlegen",
            neu ~= nil)
        laeuft("7 Vorschau neu stellen", D.Auffrischen)

        local teil = nil
        for i, g in ipairs(D.griffe or {}) do
            if g.kennung == (neu and neu.kennung) then teil = D.teile[i] end
        end
        wahr("7 die Leiste ist in der Vorschau nicht angelegt", teil ~= nil)
        if teil then
            pruefe("7 die Leiste liegt in der Vorschau nicht auf der mitte",
                teil.region:GetParent():GetParent(), m)
        end

        -- UND DIE GEGENRICHTUNG, sonst wäre es auch grün, wenn JEDER
        -- Eintrag dort landete.
        if neu then
            V.Setzen(ART, neu.kennung, "ebene", "ueber")
            laeuft("7 Vorschau neu stellen", D.Auffrischen)
            local oben = nil
            for i, g in ipairs(D.griffe or {}) do
                if g.kennung == neu.kennung then oben = D.teile[i] end
            end
            if oben then
                pruefe("7 ebene = über liegt in der Vorschau auf der mitte",
                    oben.region:GetParent():GetParent(), ue)
            end
            V.Entfernen(ART, neu.kennung)
            laeuft("7 Vorschau neu stellen", D.Auffrischen)
        end
    end
end

print("---- leiste_dry: " .. (fehler == 0 and "alles gut"
    or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
