-- Trockenlauf: WIE DIE BEDIENELEMENTE AUSSEHEN (seit 0.35.0)
--
-- Bis 0.34.0 nahm jeder Baustein eine Blizzard-Vorlage und hatte einen
-- Rückfall dahinter. Das Fenster bestand damit aus zwei
-- Formensprachen -- goldgerahmte UIPanelButtons neben den flachen
-- grauen Kästen der neuen Einstellungsoberfläche. Verlangt war, das zu
-- beenden.
--
-- WAS DIESER LAUF BEHAUPTET, und zwar für JEDES Element einzeln:
--
--   a) es nimmt KEINE Blizzard-Vorlage mehr (sonst wäre der Mischmasch
--      zurück, und zwar still -- die Höhenläufe merken es nicht),
--   b) es trägt die flache Fläche aus Oberflaeche/Stil.lua, mit den
--      Farben VON DORT und nicht mit abgeschriebenen Zahlen,
--   c) die Maus färbt wirklich um -- ein Hover, der nichts tut, ist
--      von keinem anderen Lauf zu unterscheiden,
--   d) die Akzentfarbe sitzt an der Stelle, die sie meint.
--
-- GEMESSEN WIRD IN BEIDEN WELTEN. Unter KARG=1 gibt es keine einzige
-- Vorlage -- und seit 0.35.0 ist das für diese Elemente kein
-- Sonderfall mehr, sondern derselbe Weg. Genau das soll der Lauf
-- festhalten: die Zahlen müssen in beiden Welten gleich sein.
--
-- Umgebungsvariablen: SANA, TOC, KARG=1
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end
local function nahe(t, ist, soll, toleranz)
    if type(ist) ~= "number" or math.abs(ist - soll) > (toleranz or 1) then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet etwa " .. tostring(soll))
    end
end

local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.AusToc(WURZEL, TOC)

local function Laden(zusatz)
    local welt = {print = function() end, gruppe = 5, leben = "GEHEIM",
        lebenMax = "GEHEIM", name = "GEHEIM", klasse = "DRUID",
        kraftTyp = 0, kraftToken = "MANA", zeiger = {0, 0},
        keineVorlagen = KARG}
    for k, v in pairs(zusatz or {}) do welt[k] = v end
    local S, u = Stube.Laden(WURZEL, DATEIEN, welt)
    return S, u, welt
end

local S, u = Laden()
local F = S.oberflaeche.fenster
local St = S.oberflaeche.stil
wahr("0 F fehlt", F ~= nil)
wahr("0 St fehlt", St ~= nil)
if fehler > 0 then
    print("bedienteile_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

-- Ein Elternteil, wie eine Seite ihn stellt.
local function Fach(breite)
    local e = F.roh.Ohne("Frame", nil)
    e._sanaBreite = breite or F.INHALT_BREITE
    e._sanaY = -10
    return e
end

-- Ob ein Rahmen aus einer Blizzard-Vorlage gebaut wurde. Die Attrappe
-- merkt sich die Vorlage am Rahmen; ohne Vorlage steht dort nichts.
local function Vorlage(rahmen)
    return (type(rahmen) == "table") and rahmen._vorlage or nil
end

-- ERST DAS INSTRUMENT BELEGEN. "Dieser Knopf hat keine Vorlage" ist
-- nur dann eine Behauptung, wenn ein Knopf MIT Vorlage hier etwas
-- anderes gäbe. Täte die Attrappe das nicht, wäre jede Zeile unten
-- grün -- auch nach einem Rückbau auf UIPanelButtonTemplate.
do
    local mit = F.roh.MitVorlage("Button", nil, "UIPanelButtonTemplate")
    if KARG then
        -- Unter KARG=1 gibt es keine Vorlagen; MitVorlage gibt nil,
        -- und das ist die Probe darauf, dass die karge Welt wirklich
        -- karg ist.
        pruefe("0 KARG=1 liefert trotzdem eine Vorlage", mit, nil)
    else
        wahr("0 die Attrappe kennt UIPanelButtonTemplate nicht",
            type(mit) == "table")
        pruefe("0 DIE ATTRAPPE VERRÄT DIE VORLAGE NICHT -- jede Zeile"
            .. " \"keine Vorlage\" unten wäre stumm",
            Vorlage(mit), "UIPanelButtonTemplate")
    end
end

-- Die Farben der Form eines gekleideten Rahmens.
local function Grund(rahmen)
    local form = St.Form(rahmen)
    return form and form.hintergrund or nil
end
local function Rand(rahmen)
    local form = St.Form(rahmen)
    return form and form.rand or nil
end

local function GleicheFarbe(t, ist, soll)
    if type(ist) ~= "table" or type(soll) ~= "table" then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet eine Farbe")
        return false
    end
    for i = 1, 4 do
        if math.abs((ist[i] or -1) - (soll[i] or -2)) > 0.001 then
            melde(("%s -> %s, erwartet %s (Stelle %d)"):format(
                t, tostring(ist[i]), tostring(soll[i]), i))
            return false
        end
    end
    return true
end

-- Ein Skript auslösen, wie es die Maus täte.
local function Feuern(rahmen, name, ...)
    local fn = rahmen and rahmen._skripte and rahmen._skripte[name]
    if type(fn) ~= "function" then return false end
    fn(rahmen, ...)
    return true
end

-------------------------------------------------
-- 1. DER KNOPF
-------------------------------------------------
do
    local e = Fach()
    local geklickt = 0
    local h = F.Knopf(e, "Entfernen", function() geklickt = geklickt + 1 end)
    wahr("1 F.Knopf gibt keinen Halter", type(h) == "table")
    local k = h and h.knopf
    wahr("1 der Halter trägt keinen Knopf", type(k) == "table")

    if k then
        -- a) KEINE VORLAGE. Das ist die Zeile, die den Rückbau auf
        --    UIPanelButtonTemplate fängt.
        pruefe("1 DER KNOPF NIMMT WIEDER EINE BLIZZARD-VORLAGE",
            Vorlage(k), nil)
        pruefe("1 der Knopf ist kein Button", k._art, "Button")

        -- b) Die flache Fläche, mit den Farben aus der Tafel.
        wahr("1 der Knopf trägt keine Fläche", St.Form(k) ~= nil)
        GleicheFarbe("1 Grundfarbe", Grund(k), St.FARBE.flaeche)
        GleicheFarbe("1 Randfarbe", Rand(k), St.FARBE.rand)
        pruefe("1 der Eckradius ist nicht St.RADIUS",
            St.Form(k).radius, St.RADIUS)
        pruefe("1 die Randdicke ist nicht St.RAND",
            St.Form(k).dicke, St.RAND)

        -- c) DIE MAUS FÄRBT WIRKLICH UM. Gemessen in beide
        --    Richtungen: nur "hover ist anders" wäre auch wahr, wenn
        --    OnLeave fehlte und der Knopf hell bliebe.
        wahr("1 der Knopf hat kein OnEnter", Feuern(k, "OnEnter"))
        GleicheFarbe("1 unter der Maus", Grund(k), St.FARBE.hover)
        wahr("1 der Knopf hat kein OnLeave", Feuern(k, "OnLeave"))
        GleicheFarbe("1 nach der Maus", Grund(k), St.FARBE.flaeche)

        -- d) Beschriftung und Klick tun weiter, was sie taten.
        pruefe("1 die Beschriftung steht nicht am Knopf",
            k.sanaText and k.sanaText._text, "Entfernen")
        wahr("1 der Knopf klickt nicht", Feuern(k, "OnClick"))
        pruefe("1 der Klick ist nicht angekommen", geklickt, 1)
        h.Beschriften("Anders")
        pruefe("1 Beschriften schreibt nicht",
            k.sanaText and k.sanaText._text, "Anders")

        -- e) Der Text bricht NICHT um. Ein Knopf hat eine feste Höhe;
        --    eine zweite Zeile stünde außerhalb.
        local ohneUmbruch = false
        for _, r in ipairs(k.sanaText._rufe or {}) do
            if r.name == "SetWordWrap" and r[1] == false then
                ohneUmbruch = true
            end
        end
        wahr("1 die Knopfschrift darf umbrechen", ohneUmbruch)
    end
end

-------------------------------------------------
-- 1b. DIE DREI KNOPFFARBEN
--
-- Neutral, Akzent und Rot -- mehr gibt es nicht, und jede meint
-- etwas. Gemessen wird, dass sie VERSCHIEDEN sind: drei Namen, die
-- dieselbe Farbe geben, wären drei Namen zu viel.
-------------------------------------------------
do
    local e = Fach()
    local roh = F.roh.KnopfRoh
    wahr("1b F.roh.KnopfRoh fehlt", type(roh) == "function")
    if type(roh) == "function" then
        local neutral = roh(e, "n", nil, 60, 24)
        local akzent = roh(e, "a", nil, 60, 24, "akzent")
        local rot = roh(e, "r", nil, 60, 24, "rot")

        GleicheFarbe("1b neutral", Grund(neutral), St.FARBE.flaeche)
        -- Der Akzent ist die Klassenfarbe (DRUID: 1 / 0,49 / 0,04),
        -- als FLÄCHE schwach gedeckt -- eine volle Klassenfarbe unter
        -- weißem Text ist nicht zu lesen.
        local ar, ag, ab = St.Akzent(1)
        local a = Grund(akzent)
        wahr("1b der Akzentknopf trägt keine Fläche", type(a) == "table")
        if type(a) == "table" then
            nahe("1b Akzent r", a[1], ar, 0.001)
            nahe("1b Akzent g", a[2], ag, 0.001)
            nahe("1b Akzent b", a[3], ab, 0.001)
            wahr("1b DIE AKZENTFLÄCHE IST VOLL GEDECKT -> " .. tostring(a[4]),
                a[4] < 0.5)
        end
        local r = Grund(rot)
        wahr("1b der rote Knopf ist nicht rot",
            type(r) == "table" and r[1] > 0.4 and r[2] < 0.3 and r[3] < 0.3)

        -- GEGENPROBE: die drei sind wirklich verschieden.
        wahr("1b Akzent und neutral sind dieselbe Farbe",
            a and a[1] ~= St.FARBE.flaeche[1])
        wahr("1b rot und neutral sind dieselbe Farbe",
            r and r[1] ~= St.FARBE.flaeche[1])

        -- Umfärben im Betrieb -- das braucht die Laschenleiste.
        local faerben = F.roh.KnopfFaerben
        wahr("1b F.roh.KnopfFaerben fehlt", type(faerben) == "function")
        if type(faerben) == "function" then
            wahr("1b KnopfFaerben schreibt nicht", faerben(neutral, "akzent"))
            local n2 = Grund(neutral)
            nahe("1b nach dem Umfärben", n2 and n2[1], ar, 0.001)
            -- UND DER HOVER ZIEHT MIT. Ohne diese Zeile bliebe die
            -- Maus auf der alten Farbe, und der Knopf spränge beim
            -- Darüberfahren auf Grau zurück.
            Feuern(neutral, "OnEnter")
            local n3 = Grund(neutral)
            nahe("1b Hover nach dem Umfärben", n3 and n3[1], ar, 0.001)
            wahr("1b DER HOVER IST NACH DEM UMFÄRBEN NICHT STÄRKER",
                n3 and n2 and n3[4] > n2[4])
        end
    end
end

-------------------------------------------------
-- 2. DER HAKEN
--
-- Angehakt färbt den KASTEN mit der Akzentfarbe, nicht nur das
-- Häkchen. Gemessen wird beides -- Kasten UND Zeichen -- und in
-- beide Richtungen: "angehakt ist bunt" wäre auch wahr, wenn das
-- Abhaken nichts zuruecknaehme.
-------------------------------------------------
do
    local e = Fach()
    local wert = false
    local h = F.Haken(e, "Balken zeigen",
        function() return wert end,
        function(w) wert = w end)
    wahr("2 F.Haken gibt keinen Halter", type(h) == "table")
    local k = h and h.haken
    wahr("2 der Halter trägt keinen Haken", type(k) == "table")
    pruefe("2 der Haken ist in einen Knopf zurückgefallen", h and h.knopf, nil)

    if k then
        pruefe("2 DER HAKEN NIMMT WIEDER EINE BLIZZARD-VORLAGE",
            Vorlage(k), nil)
        pruefe("2 der Haken ist kein CheckButton", k._art, "CheckButton")
        pruefe("2 der Haken wird wieder skaliert", k._skala, nil)
        -- Das Kästchen ist kleiner als die Zeile -- sonst wüchse
        -- jede Seite um ihre Haken (die alte Vorlage war 30 x 29).
        nahe("2 das Kästchen ist nicht 14 breit", k:GetWidth(), 14, 0.5)
        nahe("2 das Kästchen ist nicht 14 hoch", k:GetHeight(), 14, 0.5)
        nahe("2 die Hakenzeile ist nicht mehr 24 hoch", h._hoehe, 24, 0.5)
        pruefe("2 das Kästchen hat nicht den kleinen Radius",
            St.Form(k) and St.Form(k).radius, St.RADIUS_KLEIN)

        -- Das Häkchen selbst: eine Textur aus Media/Rund. Sie hängt
        -- als haken.sanaZeichen am Kästchen -- derselbe Rückverweis
        -- wie haken.sanaText, denn sonst wäre von außen nicht zu
        -- sagen, ob überhaupt ein Haken darin steht.
        local zeichen = k.sanaZeichen
        wahr("2 KEIN HÄKCHEN IM KÄSTCHEN", zeichen ~= nil)
        if zeichen then
            pruefe("2 das Häkchen zeigt auf die falsche Datei",
                zeichen._textur, St.HAKEN)
        end

        -- LEER: grauer Grund, hellerer Rand (der Kasten muss zu sehen
        -- sein, auch wenn nichts darin steht), kein Häkchen.
        pruefe("2 leer ist der Haken angehakt", k:GetChecked(), false)
        GleicheFarbe("2 leer: Grund", Grund(k), St.FARBE.flaeche)
        GleicheFarbe("2 leer: Rand", Rand(k), St.FARBE.kasten)
        if zeichen then
            pruefe("2 DAS HÄKCHEN STEHT DA, OBWOHL NICHTS GEHAKT IST",
                zeichen:IsShown(), false)
        end

        -- ANGEHAKT: Kasten und Rand in der Akzentfarbe, Häkchen da.
        k:SetChecked(true)
        wahr("2 der Haken hat kein OnClick", Feuern(k, "OnClick"))
        pruefe("2 der Klick schreibt nicht", wert, true)
        GleicheFarbe("2 angehakt: Grund", Grund(k), St.AkzentFarbe(1))
        GleicheFarbe("2 angehakt: Rand", Rand(k), St.AkzentFarbe(1))
        if zeichen then
            pruefe("2 DAS HÄKCHEN FEHLT, OBWOHL GEHAKT IST",
                zeichen:IsShown(), true)
            -- Weiß und nicht die Akzentfarbe: ein Haken in der Farbe
            -- seines Untergrunds ist keiner.
            local f = zeichen._vertex or zeichen._farbe
            wahr("2 das Häkchen ist nicht weiß",
                type(f) == "table" and f[1] == 1 and f[2] == 1 and f[3] == 1)
        end

        -- UND ZURÜCK. Ohne diese Zeilen wäre "angehakt ist bunt" auch
        -- wahr, wenn der Kasten nie wieder grau würde.
        k:SetChecked(false)
        Feuern(k, "OnClick")
        pruefe("2 das Abhaken schreibt nicht", wert, false)
        GleicheFarbe("2 wieder leer: Grund", Grund(k), St.FARBE.flaeche)
        if zeichen then
            pruefe("2 das Häkchen bleibt nach dem Abhaken stehen",
                zeichen:IsShown(), false)
        end

        -- AUFFRISCHEN ZIEHT NACH, auch wenn der Wert von außen kommt.
        wert = true
        h.Auffrischen()
        pruefe("2 Auffrischen setzt den Haken nicht", k:GetChecked(), true)
        GleicheFarbe("2 nach dem Auffrischen: Grund", Grund(k),
            St.AkzentFarbe(1))

        -- Die Beschriftung ist mitklickbar: das Kästchen allein ist
        -- ein Ziel von 14 Einheiten.
        local gedehnt = false
        for _, r in ipairs(k._rufe or {}) do
            if r.name == "SetHitRectInsets" and type(r[2]) == "number"
                and r[2] < 0 then
                gedehnt = true
            end
        end
        wahr("2 DIE BESCHRIFTUNG IST NICHT MITKLICKBAR", gedehnt)
    end
end

-------------------------------------------------
-- 3. DER REGLER
--
-- Der gefüllte Teil in der Akzentfarbe IST die Anzeige -- an ihm
-- sieht man den Wert, ohne die Zahl zu lesen. Gemessen wird darum
-- seine BREITE gegen den Wert, an drei Stellen.
-------------------------------------------------
do
    local e = Fach()
    local wert = 5
    local h = F.Regler(e, "Höhe", 0, 10, 1,
        function() return wert end,
        function(w) wert = w end)
    wahr("3 F.Regler gibt keinen Halter", type(h) == "table")
    local r = h and h.regler
    wahr("3 der Halter trägt keinen Regler", type(r) == "table")
    -- BIS 0.57.0 STAND HIER DAS GEGENTEIL: "der Regler ist in ein
    -- Knopfpaar zurueckgefallen", h.minus musste nil sein. Gemeint
    -- war der karge Rueckfall aus der Zeit vor 0.35.0 --
    -- MinimalSliderWithSteppers, und wo es die Vorlage nicht gab,
    -- zwei Knoepfe STATT eines Reglers.
    --
    -- SEIT 0.58.0 GIBT ES DIE ZWEI KNOEPFE WIEDER, aber als Teil
    -- desselben einen Weges und nicht als Ersatz: Regler UND Stepper,
    -- in jeder Welt. Was die alte Zeile wirklich bewacht hat -- "ein
    -- Weg, kein Zweig nach Client" --, bewachen jetzt diese beiden
    -- zusammen, und der Weltenlauf faehrt sie auch mit KARG=1.
    wahr("3 der Regler hat keine Stepper", type(h and h.minus) == "table"
        and type(h and h.plus) == "table")

    if r then
        pruefe("3 DER REGLER NIMMT WIEDER EINE BLIZZARD-VORLAGE",
            Vorlage(r), nil)
        pruefe("3 der Regler ist kein Slider", r._art, "Slider")
        pruefe("3 die Grenzen kommen nicht an -- unten", r._min, 0)
        pruefe("3 die Grenzen kommen nicht an -- oben", r._max, 10)
        pruefe("3 die Schrittweite kommt nicht an", r._schrittweite, 1)
        -- OHNE SetObeyStepOnDrag feuert jeder Zwischenwert beim
        -- Ziehen -- bei einem Regler, der in SanaDB schreibt, sind
        -- das Dutzende Schreibvorgänge je Zug.
        local gehorcht = false
        for _, ruf in ipairs(r._rufe or {}) do
            if ruf.name == "SetObeyStepOnDrag" and ruf[1] == true then
                gehorcht = true
            end
        end
        wahr("3 DER REGLER GEHORCHT DER SCHRITTWEITE BEIM ZIEHEN NICHT",
            gehorcht)

        -- Die drei Teile.
        wahr("3 keine Spur", type(h.spur) == "table")
        wahr("3 kein gefüllter Teil", type(h.anteil) == "table")
        wahr("3 kein Griff", type(h.griff) == "table")
        if h.spur then
            local f = h.spur._vertex or h.spur._farbe
            wahr("3 die Spur hat nicht die Spurfarbe",
                type(f) == "table"
                and math.abs(f[1] - St.FARBE.spur[1]) < 0.001)
        end
        if h.anteil then
            local f = h.anteil._vertex or h.anteil._farbe
            local ar = select(1, St.Akzent(1))
            wahr("3 DER GEFÜLLTE TEIL TRÄGT NICHT DIE AKZENTFARBE",
                type(f) == "table" and math.abs(f[1] - ar) < 0.001)
        end
        if h.griff then
            -- Rund16.tga ist auf 32 Texeln ein Kreis -- dieselbe
            -- Datei, die auch die runden Ecken macht.
            pruefe("3 der Griff ist nicht die runde Grafik",
                h.griff._textur, S.kern.aussehen.RundDatei(16))
            local reingehaengt = false
            for _, ruf in ipairs(r._rufe or {}) do
                if ruf.name == "SetThumbTexture" then reingehaengt = true end
            end
            wahr("3 DER GRIFF IST NICHT AM REGLER ANGEMELDET --"
                .. " er wäre nicht zu greifen", reingehaengt)
        end

        -- DIE FÜLLUNG FOLGT DEM WERT. Drei Messungen, weil eine
        -- einzelne auch stimmte, wenn die Breite fest wäre.
        local breit = r:GetWidth()
        local function Fuellung() return h.anteil:GetWidth() end
        r:SetValue(0)
        local bei0 = Fuellung()
        r:SetValue(10)
        local bei10 = Fuellung()
        r:SetValue(5)
        local bei5 = Fuellung()
        wahr("3 DIE FÜLLUNG WÄCHST NICHT MIT DEM WERT",
            bei0 < bei5 and bei5 < bei10)
        -- GANZ RECHTS FEHLT EINE HALBE GRIFFBREITE, und das ist
        -- richtig: der Griff steht mit seiner MITTE auf dem Wert, und
        -- am Maximum sitzt sein rechter Rand an der Kante -- seine
        -- Mitte also sechs Einheiten davor. Die Füllung läuft bis zur
        -- Mitte, der Griff deckt den Rest. Die erste Fassung dieser
        -- Zeile erwartete die volle Breite und lag damit falsch.
        local GRIFF = 12
        nahe("3 ganz rechts endet die Füllung nicht an der Griffmitte",
            bei10, breit - GRIFF / 2, 1)
        -- Und in der Mitte genau zur Hälfte: 6 + 0,5 * (breite - 12)
        -- ist breite / 2, für jede Breite.
        nahe("3 in der Mitte füllt der Regler nicht zur Hälfte",
            bei5, breit / 2, 1)
        -- Am Minimum bleibt die halbe Griffbreite stehen -- unter dem
        -- Griff, also unsichtbar. Eine Füllung von 0 wäre falsch: der
        -- Balken endete dann links NEBEN dem Griff.
        nahe("3 am Minimum bleibt nicht die halbe Griffbreite",
            bei0, GRIFF / 2, 1)

        -- UND DER WERT KOMMT AN. SetValue löst OnValueChanged aus --
        -- so wie im Spiel (MinimalSlider.lua:129 verlässt sich
        -- darauf).
        r:SetValue(7)
        pruefe("3 der Regler schreibt nicht", wert, 7)
        pruefe("3 die Zahl neben der Beschriftung stimmt nicht",
            h.anzeige._text, "7")

        -----------------------------------------------
        -- 3b. ZAHLENEINGABE UND STEPPER (0.58.0)
        --
        -- Verlangt: "bei den Slidern auch direkte Zahleneingaben
        -- ermoeglichen und einzelschritt mit + und - pro slider".
        -----------------------------------------------
        -- DAS FELD IST EIN FELD und kein Text mehr: nur so laesst
        -- sich hineinschreiben, und nur so sieht man, dass man darf.
        pruefe("3b die Zahl ist kein Eingabefeld", h.feld._art,
            "EditBox")

        -- EIN SCHRITT IST GENAU EIN schritt. Nicht ein Hundertstel
        -- des Bereichs, nicht zwei Stufen auf einmal.
        h.plus._skripte.OnClick(h.plus)
        pruefe("3b + geht nicht einen Schritt weiter", wert, 8)
        h.minus._skripte.OnClick(h.minus)
        pruefe("3b - geht nicht einen Schritt zurueck", wert, 7)

        -- GETIPPT WIRD GELESEN, bei Enter -- und seit 0.139.0 auch
        -- beim Verlassen des Feldes (Abschnitt 9).
        h.feld:SetText("3")
        h.feld._skripte.OnEnterPressed(h.feld)
        pruefe("3b die getippte Zahl kommt nicht an", wert, 3)

        -- AUSSERHALB DER GRENZEN WIRD GEKLEMMT, nicht verworfen --
        -- die Entscheidung des Nutzers, und dieselbe Regel wie fuer
        -- jeden anderen Wert aus SanaDB.
        h.feld:SetText("500")
        h.feld._skripte.OnEnterPressed(h.feld)
        pruefe("3b eine zu grosse Zahl wird nicht geklemmt", wert, 10)
        h.feld:SetText("-7")
        h.feld._skripte.OnEnterPressed(h.feld)
        pruefe("3b eine zu kleine Zahl wird nicht geklemmt", wert, 0)

        -- UNSINN VERWIRFT. Runden() gibt bei allem, was keine Zahl
        -- ist, das MINIMUM zurueck -- wer sie ungeprueft fuettert,
        -- macht aus einem Vertipper eine 0. Hier steht der Wert
        -- schon auf 0, darum vorher weg davon.
        r:SetValue(6)
        h.feld:SetText("viel")
        h.feld._skripte.OnEnterPressed(h.feld)
        pruefe("3b ein Vertipper aendert den Wert", wert, 6)

        -- DIE OBERE ZEILE UEBERLAPPT NICHT. Die Beschriftung ist der
        -- einzige Teil, der nachgibt -- rechnet sie die zwei Knoepfe
        -- und das Zahlfeld nicht ein, laeuft ihr Text unter den
        -- Minusknopf. GEMESSEN wird an den Raendern und nicht gegen
        -- die Konstante OBEN_FEST: eine abgeschriebene Zahl waere
        -- genau dann falsch, wenn sie es im Code auch ist.
        if h.marke and h.minus then
            local markeRechts = (h.marke._links or 0)
                + (h.marke._breite or 0)
            wahr("3b die Beschriftung laeuft unter den Minusknopf ("
                .. tostring(markeRechts) .. " > "
                .. tostring(h.minus._links) .. ")",
                markeRechts <= (h.minus._links or 0) + 0.5)
        end

        -- AM ANSCHLAG GEHT DER KNOPF AUS, sonst klickt man ins Leere.
        --
        -- ZWEI ZEUGEN, und beide sind noetig: SetEnabled sperrt den
        -- Klick, das Alpha sagt es dem Auge. Wer nur eines tut, hat
        -- entweder einen Knopf, der aussieht wie er koennte und nicht
        -- tut, oder einen, der stumm bleibt, ohne dass man sieht
        -- warum.
        --
        -- GELESEN WIRD DER LETZTE RUF: die Attrappe fuehrt _aktiv nur
        -- fuer Menueeintraege nach (Beschreibung()), ein gewoehnlicher
        -- Knopf schreibt seine Aufrufe nach _rufe.
        local function Gesperrt(k)
            local letzte = nil
            for _, ruf in ipairs(k._rufe or {}) do
                if ruf.name == "SetEnabled" then letzte = ruf[1] end
            end
            return letzte == false
        end
        r:SetValue(10)
        wahr("3b + ist am oberen Anschlag nicht gesperrt",
            Gesperrt(h.plus))
        wahr("3b + ist am oberen Anschlag nicht abgeblendet",
            h.plus._alpha and h.plus._alpha < 0.5)
        wahr("3b - ist am oberen Anschlag mitgesperrt",
            not Gesperrt(h.minus))
        r:SetValue(0)
        wahr("3b - ist am unteren Anschlag nicht gesperrt",
            Gesperrt(h.minus))
        wahr("3b - ist am unteren Anschlag nicht abgeblendet",
            h.minus._alpha and h.minus._alpha < 0.5)
        wahr("3b + ist am unteren Anschlag mitgesperrt",
            not Gesperrt(h.plus))
        -- UND ZURUECK IN DIE MITTE: beide wieder an. Ohne diese Zeile
        -- waere "geht aus" gemessen und "geht wieder an" nicht -- ein
        -- Knopf, der einmal sperrt und nie wieder aufmacht, bliebe
        -- unbemerkt.
        r:SetValue(5)
        wahr("3b + macht in der Mitte nicht wieder auf",
            not Gesperrt(h.plus))
        wahr("3b - macht in der Mitte nicht wieder auf",
            not Gesperrt(h.minus))
        wahr("3b + bleibt in der Mitte abgeblendet",
            h.plus._alpha == 1)

        -- DAS BAUEN DARF NICHT SCHREIBEN. Der Regler bekommt beim
        -- Bauen seinen Anfangswert mit SetValue, und das löst
        -- OnValueChanged aus. Der Riegel gegen die Rückkopplung
        -- (Auffrischer) steht dabei NICHT -- er gilt nur während
        -- eines Auffrischens. Ohne den Vergleich im Rückruf schriebe
        -- also jeder Seitenaufbau jeden Reglerwert einmal zurück, und
        -- auf einem GEERBTEN Rahmen bräche das die Vererbung allein
        -- durch das Öffnen der Seite.
        local geschrieben = 0
        local e2 = Fach()
        local w2 = 3
        local h2 = F.Regler(e2, "Zweit", 0, 10, 1,
            function() return w2 end,
            function(x) w2 = x geschrieben = geschrieben + 1 end)
        pruefe("3 DAS BAUEN DES REGLERS SCHREIBT IN DIE DATENBANK",
            geschrieben, 0)
        -- Und ein Auffrischen auch nicht -- dort hält schon der
        -- Riegel, aber beide Wege gehören gemessen.
        h2.Auffrischen()
        pruefe("3 EIN AUFFRISCHEN SCHREIBT ZURÜCK", geschrieben, 0)
        -- GEGENPROBE: ein echter Wechsel schreibt sehr wohl.
        h2.regler:SetValue(8)
        pruefe("3 ein echter Wechsel schreibt nicht", geschrieben, 1)

        -- Der Griff hellt unter der Maus auf.
        local vorher = h.griff._vertex and h.griff._vertex[1]
        Feuern(r, "OnEnter")
        local unter = h.griff._vertex and h.griff._vertex[1]
        Feuern(r, "OnLeave")
        local nach = h.griff._vertex and h.griff._vertex[1]
        wahr("3 DER GRIFF HELLT UNTER DER MAUS NICHT AUF",
            type(unter) == "number" and type(vorher) == "number"
            and unter > vorher)
        nahe("3 der Griff bleibt nach der Maus hell", nach, vorher, 0.001)
    end
end

-------------------------------------------------
-- 4. DIE AUSWAHLLISTE
--
-- Der KNOPF ist Sanas, das MENUE dahinter bleibt Blizzards. Gemessen
-- wird beides: das Aussehen des Knopfes, und dass der Erzeuger des
-- Menüs wirklich da ist und das Richtige anbietet.
-------------------------------------------------
do
    local e = Fach()
    local wert = "b"
    local eintraege = {
        {wert = "a", text = "Alpha"},
        {wert = "b", text = "Beta"},
        {wert = "c", text = "Gamma"},
    }
    local h = F.Liste(e, "Was", function() return eintraege end,
        function() return wert end, function(w) wert = w end)
    wahr("4 F.Liste gibt keinen Halter", type(h) == "table")
    local l = h and h.liste
    wahr("4 der Halter trägt keine Liste", type(l) == "table")

    if l then
        pruefe("4 DIE AUSWAHLLISTE NIMMT WIEDER EINE BLIZZARD-VORLAGE",
            Vorlage(l), nil)
        pruefe("4 die Auswahlliste ist kein Button", l._art, "Button")
        wahr("4 die Auswahlliste trägt keine Fläche", St.Form(l) ~= nil)
        GleicheFarbe("4 Grundfarbe", Grund(l), St.FARBE.flaeche)
        GleicheFarbe("4 Randfarbe", Rand(l), St.FARBE.rand)

        -- Der Pfeil rechts.
        wahr("4 KEIN PFEIL IM AUSWAHLFELD", l.sanaPfeil ~= nil)
        if l.sanaPfeil then
            pruefe("4 der Pfeil zeigt auf die falsche Datei",
                l.sanaPfeil._textur, St.PFEIL)
            local f = l.sanaPfeil._vertex or l.sanaPfeil._farbe
            wahr("4 der Pfeil hat nicht die Pfeilfarbe",
                type(f) == "table"
                and math.abs(f[1] - St.FARBE.pfeil[1]) < 0.001)
        end

        -- DER RAND LEUCHTET UNTER DER MAUS, nicht die Fläche: ein
        -- Auswahlfeld ist breit, eine ganze helle Fläche zöge mehr
        -- Aufmerksamkeit auf sich als der Knopf daneben.
        local ar = select(1, St.Akzent(1))
        wahr("4 die Auswahlliste hat kein OnEnter", Feuern(l, "OnEnter"))
        local randUnter = Rand(l)
        wahr("4 DER RAND LEUCHTET UNTER DER MAUS NICHT",
            type(randUnter) == "table"
            and math.abs(randUnter[1] - ar) < 0.001)
        GleicheFarbe("4 die Fläche ändert sich unter der Maus",
            Grund(l), St.FARBE.flaeche)
        wahr("4 die Auswahlliste hat kein OnLeave", Feuern(l, "OnLeave"))
        GleicheFarbe("4 nach der Maus", Rand(l), St.FARBE.rand)

        -- Der geschlossene Knopf zeigt den gewählten Eintrag.
        pruefe("4 der Knopf zeigt nicht den gewählten Eintrag",
            l.sanaText and l.sanaText._text, "Beta")

        -- DAS MENUE: der Erzeuger hängt am Knopf, und er bietet die
        -- drei Einträge an.
        wahr("4 KEIN MENUE-ERZEUGER AM AUSWAHLFELD",
            type(l.sanaMenue) == "function")
        local angebot = l:Angebot()
        pruefe("4 das Menü bietet nicht drei Einträge", #angebot, 3)
        -- Und ein Klick darin schreibt.
        wahr("4 ein Eintrag ist nicht zu wählen", l:Klicken("c"))
        pruefe("4 die Wahl schreibt nicht", wert, "c")
        pruefe("4 der Knopf zeigt die neue Wahl nicht",
            l.sanaText and l.sanaText._text, "Gamma")
    end
end

-------------------------------------------------
-- 5. DAS EINGABEFELD
--
-- Der Rand leuchtet, solange die Tastatur hineinschreibt. Bei
-- InputBoxTemplate tat das der goldene Rahmen; einem flachen Feld
-- sieht man den Fokus sonst nicht an.
-------------------------------------------------
do
    local e = Fach()
    local wert = "Hallo"
    local h = F.Feld(e, "Name", function() return wert end,
        function(w) wert = w end)
    wahr("5 F.Feld gibt keinen Halter", type(h) == "table")
    local k = h and h.kasten
    wahr("5 der Halter trägt kein Eingabefeld", type(k) == "table")
    pruefe("5 das Feld ist in einen Knopf zurückgefallen", h and h.knopf, nil)

    if k then
        pruefe("5 DAS EINGABEFELD NIMMT WIEDER EINE BLIZZARD-VORLAGE",
            Vorlage(k), nil)
        pruefe("5 das Eingabefeld ist keine EditBox", k._art, "EditBox")
        wahr("5 das Eingabefeld trägt keine Fläche", St.Form(k) ~= nil)
        GleicheFarbe("5 Grundfarbe", Grund(k), St.FARBE.flaeche)
        pruefe("5 das Feld zeigt den Wert nicht", k._text, "Hallo")

        -- DER FOKUS LEUCHTET.
        local ar = select(1, St.Akzent(1))
        wahr("5 das Feld hat kein OnEditFocusGained",
            Feuern(k, "OnEditFocusGained"))
        local randImFokus = Rand(k)
        wahr("5 DER RAND LEUCHTET IM FOKUS NICHT",
            type(randImFokus) == "table"
            and math.abs(randImFokus[1] - ar) < 0.001)
        wahr("5 das Feld hat kein OnEditFocusLost",
            Feuern(k, "OnEditFocusLost"))
        GleicheFarbe("5 nach dem Fokus", Rand(k), St.FARBE.rand)

        -- Und Enter schreibt weiter.
        k:SetText("Neu")
        wahr("5 das Feld hat kein OnEnterPressed", Feuern(k, "OnEnterPressed"))
        pruefe("5 Enter schreibt nicht", wert, "Neu")
    end
end

-------------------------------------------------
-- 6. DIE LASCHENREIHE
--
-- Ein Knopf je Lasche, und die OFFENE trägt die Akzentfarbe. Das ist
-- das einzige Zeichen dafür, welche gilt -- ein zweites wäre eine
-- zweite Stelle, die dasselbe sagt.
-------------------------------------------------
do
    local e = Fach()
    local wert = "eins"
    local h = F.Laschen(e,
        {{wert = "eins", text = "Eins"}, {wert = "zwei", text = "Zwei"}},
        function() return wert end, function(w) wert = w end)
    wahr("6 F.Laschen gibt keinen Halter", type(h) == "table")

    if h then
        pruefe("6 DIE LASCHEN NEHMEN WIEDER EINE BLIZZARD-VORLAGE",
            h.system, nil)
        wahr("6 die Reihe ist nicht als Laschenreihe erkennbar",
            h.laschenreihe == true)
        pruefe("6 nicht zwei Laschenknöpfe", h.knoepfe and #h.knoepfe, 2)
        -- Eine Lasche ZEIGT, sie ändert keine Einstellung -- auf einer
        -- geerbten Seite muss man weiter blättern können.
        wahr("6 die Laschen sind sperrbar", h._sanaKeineSperre == true)

        if h.knoepfe and #h.knoepfe == 2 then
            local a, b2 = h.knoepfe[1], h.knoepfe[2]
            local ar = select(1, St.Akzent(1))
            -- Die erste ist offen: Akzent. Die zweite nicht: neutral.
            local fa = Grund(a)
            wahr("6 DIE OFFENE LASCHE TRÄGT NICHT DIE AKZENTFARBE",
                type(fa) == "table" and math.abs(fa[1] - ar) < 0.001)
            GleicheFarbe("6 die geschlossene Lasche ist nicht neutral",
                Grund(b2), St.FARBE.flaeche)

            -- UMSCHALTEN: der Klick schreibt, und nach dem Auffrischen
            -- hat sich die Farbe gedreht. Beide Richtungen, sonst wäre
            -- "offen ist bunt" auch wahr, wenn nie etwas zurückginge.
            wahr("6 die zweite Lasche klickt nicht", Feuern(b2, "OnClick"))
            pruefe("6 der Klick schreibt nicht", wert, "zwei")
            h.Auffrischen()
            GleicheFarbe("6 die alte Lasche bleibt bunt",
                Grund(a), St.FARBE.flaeche)
            local fb = Grund(b2)
            wahr("6 die neue Lasche wird nicht bunt",
                type(fb) == "table" and math.abs(fb[1] - ar) < 0.001)
        end
    end
end

-------------------------------------------------
-- 7. DIE SENKRECHTE FLUCHT
--
-- Ein beschriftetes Feld fängt dort an, wo das zweite Fach einer
-- Zweierreihe anfängt. Ohne diese Regel standen auf der Seite
-- "Anordnen" die beiden Knöpfe bei 355 und die Auswahl darunter bei
-- 307 -- der Nutzer hat es gesehen, bevor ein Lauf es gemessen hat.
--
-- GEMESSEN AN DEN ANKERN, nicht an den Zahlen im Quelltext: eine
-- nachgerechnete Formel wäre dieselbe Formel ein zweites Mal und
-- liefe mit ihr zusammen aus dem Ruder.
-------------------------------------------------
do
    local e = Fach()
    local f = F.Spalten(e, 2)
    local _, _, _, fx = f[2]:GetPoint(1)
    wahr("7 das zweite Spaltenfach hat keinen Anker", type(fx) == "number")

    local hl = F.Liste(Fach(), "Marke",
        function() return {{wert = 1, text = "eins"}} end,
        function() return 1 end, function() end)
    local _, _, _, lx = hl.liste:GetPoint(1)
    nahe("7 DIE AUSWAHL FLUCHTET NICHT MIT DER ZWEITEN SPALTE",
        lx, fx, 0.01)

    local hf = F.Feld(Fach(), "Marke", function() return "" end,
        function() end)
    local _, _, _, kx = hf.kasten:GetPoint(1)
    nahe("7 DAS EINGABEFELD FLUCHTET NICHT MIT DER ZWEITEN SPALTE",
        kx, fx, 0.01)

    local hk = F.Kette(Fach(), "Marke", function() return "" end,
        function() end)
    local _, _, _, cx = hk.kasten:GetPoint(1)
    nahe("7 DAS KETTENFELD FLUCHTET NICHT MIT DER ZWEITEN SPALTE",
        cx, fx, 0.01)

    -- GEGENPROBE: ohne Beschriftung fängt das Feld LINKS an und nicht
    -- in der Mitte. Sonst wäre die Flucht oben auch wahr, wenn jedes
    -- Feld stur in der Mitte begänne.
    local ho = F.Liste(Fach(), nil,
        function() return {{wert = 1, text = "eins"}} end,
        function() return 1 end, function() end)
    local _, _, _, ox = ho.liste:GetPoint(1)
    wahr("7 eine Auswahl OHNE Marke fängt auch in der Mitte an",
        type(ox) == "number" and ox < fx / 2)

    -- Und in einem SCHMALEN Fach bleibt der Marke ihr Mindestmaß:
    -- die halbe Breite wäre dort weniger, als eine Beschriftung
    -- braucht.
    local eng = Fach(140)
    local he = F.Liste(eng, "Marke",
        function() return {{wert = 1, text = "eins"}} end,
        function() return 1 end, function() end)
    local _, _, _, ex = he.liste:GetPoint(1)
    nahe("7 im schmalen Fach fällt die Marke unter ihr Mindestmaß",
        ex, 80, 1)
end

-------------------------------------------------
-- 8. SPALTENFÄCHER: UNGLEICH BREIT UND OHNE EIGENEN RAND
--
-- Zwei Änderungen aus 0.35.0, beide an F.Spalten, beide vom Nutzer
-- angestoßen ("der Bereich Klickzauber verschwendet massiv viel
-- Platz").
-------------------------------------------------
do
    -- a) GEWICHTE. {1, 3} gibt zwei Fächer, das zweite dreimal so
    --    breit. Gemessen am VERHÄLTNIS und nicht an Zahlen: die
    --    hingen sonst an der Fensterbreite.
    local e = Fach()
    local g = F.Spalten(e, {1, 3})
    pruefe("8 nicht zwei Fächer", #g, 2)
    if #g == 2 then
        local a, b2 = g[1]:GetWidth(), g[2]:GetWidth()
        wahr("8 DIE GEWICHTE WIRKEN NICHT -- die Fächer sind gleich breit",
            type(a) == "number" and type(b2) == "number"
            and math.abs(b2 / a - 3) < 0.1)
    end
    -- GEGENPROBE: eine ZAHL gibt weiter gleich breite Fächer.
    local gl = F.Spalten(Fach(), 2)
    nahe("8 zwei gleiche Fächer sind nicht gleich breit",
        gl[1]:GetWidth(), gl[2]:GetWidth(), 1)

    -- b) EIN FACH HAT KEINEN EIGENEN SEITENRAND. Bis 0.34.0 zog
    --    Nutzbreite auch dort zweimal EINZUG ab -- bei sechs Spalten
    --    waren das 120 verschenkte Einheiten, und "entfernen" passte
    --    nicht mehr in seine Spalte.
    local sechs = F.Spalten(Fach(), 6)
    local f1 = sechs[1]
    local hl = F.Liste(f1, nil,
        function() return {{wert = 1, text = "x"}} end,
        function() return 1 end, function() end)
    nahe("8 DAS BEDIENELEMENT FUELLT SEIN FACH NICHT AUS",
        hl:GetWidth(), f1:GetWidth(), 1)
    -- Und eine SEITE behält ihren Rand: ohne ihn klebten die
    -- Bausteine am Fensterrahmen.
    local seite = Fach()
    local hs = F.Liste(seite, nil,
        function() return {{wert = 1, text = "x"}} end,
        function() return 1 end, function() end)
    wahr("8 DIE SEITE HAT IHREN RAND VERLOREN",
        hs:GetWidth() < F.INHALT_BREITE - 15)
end

-------------------------------------------------
-- 9. KOMFORT (0.139.0)
--
-- a) Verlassen uebernimmt; Escape verwirft; Enter schreibt EINMAL.
-- b) Ein Klick neben das Feld gibt den Fokus ab (GLOBAL_MOUSE_DOWN),
--    einer hinein nicht.
-- c) + und - laufen bei gehaltener Taste weiter, ein kurzer Klick
--    bleibt ein Schritt, und das Loslassen gibt keinen dazu.
-------------------------------------------------
do
    local e = Fach()
    local wert, geschrieben = "Hallo", 0
    local h = F.Feld(e, "Name", function() return wert end,
        function(w) geschrieben = geschrieben + 1; wert = w end)
    local k = h.kasten
    -- Die Attrappe fuehrt keinen Fokus: hier nachgebaut, wie der Client
    -- ihn fuehrt -- ClearFocus loest OnEditFocusLost aus.
    local imFokus, drueber = false, true
    k.ClearFocus = function(self)
        if imFokus then
            imFokus = false
            Feuern(self, "OnEditFocusLost")
        end
    end
    k.IsMouseOver = function() return drueber end
    local function Hinein() imFokus = true; Feuern(k, "OnEditFocusGained") end
    local function Maus()
        local l = F.fokusLauscher
        if l._ereignisse and l._ereignisse["GLOBAL_MOUSE_DOWN"] then
            l._skripte.OnEvent(l, "GLOBAL_MOUSE_DOWN", "LeftButton")
            return true
        end
        return false
    end

    -- a) Verlassen uebernimmt.
    Hinein(); k:SetText("Neu"); k:ClearFocus()
    pruefe("9a Verlassen übernimmt nicht", wert, "Neu")
    pruefe("9a Verlassen schreibt nicht genau einmal", geschrieben, 1)
    -- Nur hineingeklickt: nichts.
    Hinein(); k:ClearFocus()
    pruefe("9a ein unverändertes Feld schreibt beim Verlassen", geschrieben, 1)
    -- Escape verwirft.
    Hinein(); k:SetText("Quatsch"); Feuern(k, "OnEscapePressed")
    pruefe("9a Escape übernimmt", wert, "Neu")
    pruefe("9a Escape schreibt", geschrieben, 1)
    pruefe("9a nach Escape steht nicht der alte Text", k._text, "Neu")
    -- Enter schreibt einmal, nicht zweimal.
    Hinein(); k:SetText("Drei"); Feuern(k, "OnEnterPressed")
    pruefe("9a Enter", wert, "Drei")
    pruefe("9a Enter schreibt nicht genau einmal", geschrieben, 2)
    -- Eine abgelehnte Eingabe wird nicht zweimal vorgelegt.
    do
        local e2 = Fach()
        local versuche = 0
        local h2 = F.Feld(e2, "Zahl", function() return "1" end,
            function() versuche = versuche + 1 end)   -- nimmt nichts an
        local k2 = h2.kasten
        local f2 = true
        k2.ClearFocus = function(self)
            if f2 then f2 = false; Feuern(self, "OnEditFocusLost") end
        end
        Feuern(k2, "OnEditFocusGained"); k2:SetText("x")
        Feuern(k2, "OnEnterPressed")
        pruefe("9a eine abgelehnte Eingabe wird zweimal vorgelegt", versuche, 1)
        pruefe("9a nach der Ablehnung steht nicht der alte Wert", k2._text, "1")
    end

    -- b) Der Klick daneben.
    pruefe("9b ohne Fokus hört der Lauscher auf die Maus", Maus(), false)
    Hinein(); k:SetText("Vier")
    drueber = true
    wahr("9b mit Fokus hört der Lauscher nicht auf die Maus", Maus())
    pruefe("9b ein Klick INS Feld nimmt den Fokus", imFokus, true)
    pruefe("9b ein Klick ins Feld übernimmt", wert, "Drei")
    drueber = false
    Maus()
    pruefe("9b ein Klick daneben lässt den Fokus", imFokus, false)
    pruefe("9b ein Klick daneben übernimmt nicht", wert, "Vier")
    pruefe("9b nach dem Verlassen hört der Lauscher weiter", Maus(), false)
    -- Nicht feststellbar: nichts tun.
    Hinein(); k:SetText("Fünf")
    k.IsMouseOver = function() error("geht nicht") end
    Maus()
    pruefe("9b unfeststellbar nimmt den Fokus", imFokus, true)
    k.IsMouseOver = function() return false end
    Maus()
end
do
    local e = Fach()
    local wert = 5
    local h = F.Regler(e, "Zahl", 0, 10, 1, function() return wert end,
        function(w) wert = w end)
    local plus, minus = h.plus, h.minus
    -- Die Attrappe schreibt SetEnabled nur mit; IsEnabled hier
    -- daraus nachgebaut, wie der Client es fuehrt.
    for _, k in ipairs({plus, minus}) do
        k.IsEnabled = function(self)
            local letzte = nil
            for _, ruf in ipairs(self._rufe or {}) do
                if ruf.name == "SetEnabled" then letzte = ruf[1] end
            end
            return letzte ~= false
        end
    end
    wahr("9c kein OnMouseDown am Stepper",
        plus._skripte.OnMouseDown ~= nil and minus._skripte.OnMouseDown ~= nil)
    local function Bild(k, s)
        local fn = k._skripte.OnUpdate
        if fn then fn(k, s) return true end
        return false
    end
    -- Kurzer Klick: ein Schritt.
    Feuern(plus, "OnMouseDown", "LeftButton")
    Bild(plus, 0.1)
    pruefe("9c vor dem Verzug läuft es schon", wert, 5)
    Feuern(plus, "OnMouseUp", "LeftButton")
    Feuern(plus, "OnClick")
    pruefe("9c ein kurzer Klick ist nicht ein Schritt", wert, 6)
    pruefe("9c nach dem Loslassen läuft es weiter", Bild(plus, 1), false)
    -- Halten: nach dem Verzug der erste, dann je Takt einer.
    Feuern(plus, "OnMouseDown", "LeftButton")
    Bild(plus, F.DAUER.VERZUG + 0.01)
    pruefe("9c nach dem Verzug kein Schritt", wert, 7)
    Bild(plus, F.DAUER.TAKT / 2)
    pruefe("9c vor dem Takt schon der nächste", wert, 7)
    Bild(plus, F.DAUER.TAKT / 2 + 0.01)
    pruefe("9c nach dem Takt kein Schritt", wert, 8)
    -- Ein Ruckler holt nicht alles nach.
    Bild(plus, 2)
    pruefe("9c ein langes Bild gibt mehr als einen Schritt", wert, 9)
    -- Loslassen: KEIN Schritt dazu.
    Feuern(plus, "OnMouseUp", "LeftButton")
    Feuern(plus, "OnClick")
    pruefe("9c das Loslassen gibt einen Schritt dazu", wert, 9)
    -- Und der naechste kurze Klick zaehlt wieder.
    Feuern(plus, "OnMouseDown", "LeftButton")
    Feuern(plus, "OnMouseUp", "LeftButton")
    Feuern(plus, "OnClick")
    pruefe("9c der Klick nach dem Halten zählt nicht", wert, 10)
    -- Am Anschlag haelt der Lauf an.
    wert = 8; h.Auffrischen()
    Feuern(plus, "OnMouseDown", "LeftButton")
    Bild(plus, F.DAUER.VERZUG + 0.01)
    Bild(plus, F.DAUER.TAKT + 0.01)
    pruefe("9c bis zum Anschlag", wert, 10)
    pruefe("9c am Anschlag läuft es weiter", Bild(plus, 1), false)
    pruefe("9c über den Anschlag hinaus", wert, 10)
    -- OHNE OnClick nach dem Anschlag (ein gesperrter Knopf bekommt
    -- keines): der Merker darf den naechsten Klick nicht schlucken.
    Feuern(plus, "OnMouseUp", "LeftButton")
    Feuern(minus, "OnMouseDown", "LeftButton")
    Feuern(minus, "OnMouseUp", "LeftButton")
    Feuern(minus, "OnClick")
    pruefe("9c minus nach dem Anschlag", wert, 9)
    -- Die rechte Taste laeuft nicht.
    Feuern(minus, "OnMouseDown", "RightButton")
    pruefe("9c die rechte Taste läuft", Bild(minus, 1), false)
    -- Verstecken haelt an.
    Feuern(minus, "OnMouseDown", "LeftButton")
    Feuern(minus, "OnHide")
    pruefe("9c nach dem Verstecken läuft es weiter", Bild(minus, 1), false)
end

print(fehler == 0 and "bedienteile_dry: alles gut"
    or ("bedienteile_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
