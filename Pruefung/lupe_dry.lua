--[[
Trockenlauf 0.23.0: DIE LUPE DER DESIGNER-VORSCHAU.

Die zweite Hälfte dessen, was 0.21.0 begonnen hat. Dort flog die
automatische VERKLEINERUNG heraus (die Vorschau musste in ein Fach
passen und war darum zu klein zum Legen -- der Mangel, den der Nutzer
gemeldet hat), hier kommt die willentliche VERGROESSERUNG dazu.

Was gemessen wird:

  1. Die Zahlen des Reglers, und dass beide Enden ERREICHBAR sind.
  2. Die Vorgabe ist 1, und sie steht NICHT in der Datenbank -- sonst
     hoerte die Vorschau auf, dem Fenster zu folgen, bevor der Nutzer
     sie einmal selbst hingezogen hat.
  3. JE VORLAGENART: die Lupe der einen Vorlage ruehrt die andere nicht
     an. Und sie ueberlebt den Wechsel hin und zurück.
  4. Die Lupe kommt am Anker an UND -- über die Elternkette -- an den
     Teilen der Vorschau.
  5. DAS BILDPUNKTGITTER FOLGT. Der Fund aus 0.22.0 an einer neuen
     Stelle: ein Skalenwechsel lässt die Teile sonst auf dem Gitter
     der ALTEN Skala stehen.
  6. DIE LINKE OBERE ECKE BLEIBT STEHEN. ankerX/ankerY stehen in den
     Einheiten des Ankers; unter der Lupe bedeutet dieselbe Zahl eine
     andere Stelle auf dem Schirm. Gemessen am Produkt Versatz x Lupe,
     in ankerX/ankerY UND in der gespeicherten Position.
  7. DER RIEGEL RECHNET IN ANKER-EINHEITEN. Mit Schirm() statt
     SchirmEigen() wäre ein 200er Knopf bei Lupe 4 "passt" -- und
     ragte über den halben Bildschirm.
  8. DIE VORGABE AUCH. AnkerVorgabe liest die Geometrie des FENSTERS,
     das keine Lupe trägt -- sie rechnet in UIParent-Einheiten und
     teilt am Ende.
  9. DAS ZIEHEN BLEIBT RICHTIG. Derselbe Punkt auf dem SCHIRM landet
     unter Lupe 1 und unter Lupe 4 an derselben Stelle IM KNOPF -- das
     ist die ganze Zusage der Lupe. Mauslage teilt dafür durch
     GetEffectiveScale, und daran war keine Zeile zu ändern.
 10. Der Regler schreibt wirklich, und der Bericht nennt die Lupe.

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
local function nah(t, ist, soll, luft)
    if type(ist) ~= "number" or math.abs(ist - soll) > (luft or 1e-6) then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function laeuft(t, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then melde(t .. " wirft: " .. tostring(err)) end
    return ok
end

local DATEIEN = Stube.AusToc(WURZEL, TOC)

local welt = {print = function() end, gruppe = 5, leben = 70,
    lebenMax = 100, name = "Nolaf", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER"}

local S, u = Stube.Laden(WURZEL, DATEIEN, welt)

local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            local ok, err = pcall(f._skripte.OnEvent, f, ereignis, ...)
            if not ok then melde(ereignis .. " wirft: " .. tostring(err)) end
        end
    end
end

Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")

local V  = S.kern.vorlage
local Px = S.kern.pixel
local Sp = S.kern.speicher
local I  = S.rahmen.indikator
local D  = S.oberflaeche.designer
local F  = S.oberflaeche.fenster

wahr("0 Designer nicht geladen", type(D) == "table")
wahr("0 LupeSetzen nicht nach außen gegeben",
    type(D) == "table" and type(D.LupeSetzen) == "function")
if not (type(D) == "table" and type(D.LupeSetzen) == "function") then
    print("---- lupe_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

pruefe("0 F.Oeffnen meldet keinen Erfolg", F.Oeffnen("designer"), true)
wahr("0 Vorschau nicht gebaut", D.vorschau ~= nil)

local ART = D.Vorlagenart()
wahr("0 keine Vorlagenart", type(ART) == "string" and ART ~= "")

-------------------------------------------------
-- 1. Die Zahlen des Reglers, beide Enden erreichbar
--
-- NUR HINAUF: unter 1 wäre die Pixelgenauigkeit weg, um die es beim
-- Legen geht. Darum ist MIN genau 1 und nicht 0,5 -- und das steht
-- hier als Behauptung, nicht nur als Kommentar im Code.
-------------------------------------------------
pruefe("1 LUPE_MIN ist nicht 1", D.LUPE_MIN, 1)
pruefe("1 LUPE_MAX ist nicht 4", D.LUPE_MAX, 4)
pruefe("1 LUPE_SCHRITT ist nicht 0,25", D.LUPE_SCHRITT, 0.25)

-- Der Schritt muss den Bereich GANZ teilen, sonst ist das obere Ende
-- mit dem Schieber nicht zu treffen.
do
    local stufen = (D.LUPE_MAX - D.LUPE_MIN) / D.LUPE_SCHRITT
    nah("1 der Schritt teilt den Bereich nicht ganz",
        stufen - math.floor(stufen + 0.5), 0)
    pruefe("1 nicht dreizehn Rasten", math.floor(stufen + 0.5) + 1, 13)
end

pruefe("1 Setzen auf MIN gibt nicht MIN", D.LupeSetzen(D.LUPE_MIN), D.LUPE_MIN)
pruefe("1 Setzen auf MAX gibt nicht MAX", D.LupeSetzen(D.LUPE_MAX), D.LUPE_MAX)
pruefe("1 unter MIN klemmt nicht", D.LupeSetzen(0.1), D.LUPE_MIN)
pruefe("1 über MAX klemmt nicht", D.LupeSetzen(99), D.LUPE_MAX)
pruefe("1 Unsinn klemmt nicht auf MIN", D.LupeSetzen("viel"), D.LUPE_MIN)
pruefe("1 nil klemmt nicht auf MIN", D.LupeSetzen(nil), D.LUPE_MIN)

-------------------------------------------------
-- 2. Die Vorgabe ist 1 und steht NICHT in der Datenbank
--
-- Gemessen auf einem Abschnitt, aus dem der Schlüssel entfernt
-- wurde: "steht nicht da" und "steht auf 1" müssen dasselbe
-- bedeuten. Und das ist hier ANDERS als bei einem Haken (Regel 9) --
-- darum steht es als eigene Behauptung da.
-------------------------------------------------
do
    local alle = Sp.Teil("designer")
    wahr("2 SanaDB[\"designer\"] fehlt", type(alle) == "table")
    local t = alle and alle[ART]
    wahr("2 der Abschnitt der Vorlage fehlt", type(t) == "table")
    if type(t) == "table" then
        t["lupe"] = nil
        pruefe("2 ohne Schlüssel ist die Lupe nicht 1", D.LupeLesen(), 1)
        -- UND DER UMKEHRSCHLUSS: ein unleserlicher Wert fällt auch
        -- auf 1 und nicht auf irgendetwas.
        t["lupe"] = "zwei"
        pruefe("2 ein unleserlicher Wert fällt nicht auf 1",
            D.LupeLesen(), 1)
        -- Ein gespeicherter Wert außerhalb der Grenzen wird geklemmt
        -- und nicht durchgelassen -- eine Datenbank aus einer
        -- späteren Fassung mit weiteren Grenzen soll nichts brechen.
        t["lupe"] = 99
        pruefe("2 ein zu großer gespeicherter Wert wird nicht geklemmt",
            D.LupeLesen(), D.LUPE_MAX)
        t["lupe"] = nil
    end
end

-- UND: solange nichts gespeichert ist, legt das LESEN keinen Schlüssel
-- an. Sonst hoerte die Vorschau auf, dem Fenster zu folgen.
do
    local alle = Sp.Teil("designer")
    local t = alle and alle[ART]
    D.LupeLesen()
    wahr("2 das Lesen hat den Schlüssel angelegt",
        type(t) ~= "table" or t["lupe"] == nil)
end

-------------------------------------------------
-- 3. Je Vorlagenart
-------------------------------------------------
do
    local arten = V.ARTEN
    wahr("3 keine zweite Vorlagenart", type(arten) == "table" and #arten >= 2)
    if type(arten) == "table" and #arten >= 2 then
        local a, b = arten[1], arten[2]
        local alle = Sp.Teil("designer")

        -- Auf a stellen, dann auf b wechseln: b muss 1 sein.
        F.Oeffnen("designer")
        D.LupeSetzen(1)
        local function ArtWaehlen(art)
            -- Über die Oberfläche und nicht über einen inneren
            -- Wert: gemessen werden soll der Weg, den der Nutzer
            -- nimmt. F.Alles frischt die Kopfreihe mit, also auch den
            -- Regler.
            local liste = F.roh and nil
            return art
        end

        -- Der Abschnitt je Art, von Hand gestellt -- der Wechsel der
        -- Vorlagenart selbst ist Sache von designer_dry.
        if type(alle) == "table" then
            alle[a] = alle[a] or {}
            alle[b] = alle[b] or {}
            alle[a]["lupe"] = 3
            alle[b]["lupe"] = nil
            pruefe("3 die Lupe von " .. tostring(a) .. " ist nicht 3",
                D.LupeLesen(a), 3)
            pruefe("3 die Lupe von " .. tostring(b) .. " ist nicht 1",
                D.LupeLesen(b), 1)
            -- UND DIE GEGENRICHTUNG: b stellen ruehrt a nicht an.
            alle[b]["lupe"] = 2
            pruefe("3 " .. tostring(b) .. " hat " .. tostring(a)
                .. " mitgezogen", D.LupeLesen(a), 3)
            alle[a]["lupe"] = nil
            alle[b]["lupe"] = nil
        end
    end
end

-------------------------------------------------
-- 4. Die Lupe kommt am Anker und an den Teilen an
--
-- Nur der ANKER bekommt SetScale; die Vorschau und ihre Teile hängen
-- darin und erben über die Elternkette. Gemessen wird an BEIDEN
-- Enden, und die Gegenrichtung mit: das Teil trägt keine eigene
-- Skala, sonst multiplizierten sich zwei.
-------------------------------------------------
F.Oeffnen("designer")
local KENNUNG
do
    local neu = V.Hinzufuegen(ART, {kennung = "lupeprobe", art = "symbol",
        quelle = "name", anker = "TOPLEFT", x = 2, y = -2,
        breite = 26, hoehe = 26, farbe = {1, 1, 1, 1}, an = true, wert = ""})
    wahr("4 Indikator nicht angelegt", type(neu) == "table")
    KENNUNG = type(neu) == "table" and neu.kennung or nil
    D.Auffrischen()
end

-- UEBER DIE GRIFFE und nicht über die Folge in D.teile: der Griff
-- trägt die Kennung (Designer.VorschauBauen setzt g.kennung), und
-- "das erste Teil" wäre in der Vorschau der Abbildbalken oder ein
-- anderer Indikator -- gemessen würde dann die falsche Breite. Genau
-- das ist beim ersten Lauf passiert: 100 statt 26.
local function TeilMit(kennung)
    for _, g in ipairs(D.griffe or {}) do
        if type(g) == "table" and g.kennung == kennung
            and type(g.teil) == "table" and g.teil.region then
            return g.teil
        end
    end
    return nil
end

local MASS = 26
for _, w in ipairs({1, 2, 4, 2.25, 1}) do
    pruefe("4 Setzen auf " .. w .. " gibt nicht " .. w, D.LupeSetzen(w), w)
    nah("4 die Lupe kommt bei " .. w .. " nicht am Anker an",
        D.anker and D.anker:GetScale(), w)
    local teil = TeilMit(KENNUNG)
    wahr("4 kein Teil in der Vorschau", teil ~= nil)
    if teil then
        nah("4 die Lupe kommt bei " .. w .. " nicht am Teil an",
            teil.region:GetEffectiveScale(), w)
        pruefe("4 das Teil trägt bei " .. w .. " eine eigene Skalierung",
            teil.region:GetScale(), 1)
    end
    -- UND DIE VORSCHAU SELBST trägt keine eigene: seit 0.21.0 steht
    -- der Knopf in Originalgroesse, die Lupe sitzt EINE Ebene darüber.
    pruefe("4 die Vorschau trägt bei " .. w .. " eine eigene Skalierung",
        D.vorschau and D.vorschau:GetScale(), 1)
end

-------------------------------------------------
-- 5. Das Bildpunktgitter folgt der Lupe
--
-- Der Fund aus 0.22.0 an einer neuen Stelle. Gemessen in BILDPUNKTEN
-- und nicht in Einheiten: die Einheitenzahl soll sich mit der Lupe
-- ändern, die Bildpunktzahl soll ganz bleiben.
-------------------------------------------------
do
    local function Bildpunkte(n, s) return n * s / Px.Faktor() end
    local function Ganz(n)
        return math.abs(n - math.floor(n + 0.5)) < 1e-6
    end

    -- Die Messung ist nur scharf, wenn das Gitter 1 und 2,25 wirklich
    -- unterscheidet -- sonst wäre Abschnitt 5 auch wahr, wenn die
    -- Lupe nie ankaeme.
    wahr("5 das Gitter unterscheidet 1 und 2,25 nicht -- diese Messung"
        .. " wäre blind",
        Px.RundeGroesse(MASS, 1) ~= Px.RundeGroesse(MASS, 2.25))

    for _, w in ipairs({1, 2, 2.25, 3.75, 4}) do
        D.LupeSetzen(w)
        local teil = TeilMit(KENNUNG)
        if teil then
            local breite = teil.region:GetWidth()
            wahr("5 unter Lupe " .. w .. " liegt die Breite "
                .. tostring(breite) .. " nicht auf einem ganzen Bildpunkt",
                Ganz(Bildpunkte(breite, w)))
            wahr("5 Breite 0 unter Lupe " .. w, breite > 0)
            nah("5 nicht P.RundeGroesse(" .. MASS .. ", " .. w .. ")",
                breite, Px.RundeGroesse(MASS, w))
        end
    end
    D.LupeSetzen(1)
end

-------------------------------------------------
-- 6. Die linke obere Ecke bleibt stehen
--
-- Das Produkt Versatz x Lupe ist der Ort auf dem Schirm. Gemessen an
-- ankerX/ankerY UND an der gespeicherten Position -- die muss den
-- nächsten Anmeldevorgang überleben, und nur sie wird gelesen.
-------------------------------------------------
-- GELOEST (0.114.0): die Abschnitte 6 bis 8 messen die Lage, die der
-- Nutzer gezogen hat. Verankert am Fenster wird sie gar nicht gelesen
-- -- das misst Abschnitt 9.
D.Dock.Stellen(false)
do
    local alle = Sp.Teil("designer")
    local t = alle and alle[ART]
    wahr("6 kein Abschnitt", type(t) == "table")
    if type(t) == "table" then
        D.LupeSetzen(1)
        -- Eine Position hinlegen, als wäre sie gezogen worden.
        t["position"] = {"TOPLEFT", "TOPLEFT", 120, -80}
        D.Auffrischen()

        local x1, y1 = D.Anker()
        wahr("6 der Anker steht nicht", x1 ~= nil and y1 ~= nil)
        local ortX, ortY = x1 * 1, y1 * 1

        D.LupeSetzen(2)
        local x2, y2 = D.Anker()
        nah("6 die linke obere Ecke wandert in x", x2 * 2, ortX)
        nah("6 die linke obere Ecke wandert in y", y2 * 2, ortY)
        wahr("6 das Vorzeichen von y ist gekippt", y2 <= 0)

        -- UND IN DER DATENBANK, nicht nur im lebenden Rahmen.
        local pos = t["position"]
        wahr("6 die gespeicherte Position ist weg", type(pos) == "table")
        if type(pos) == "table" then
            nah("6 die gespeicherte Position ist nicht umgerechnet (x)",
                pos[3] * 2, ortX)
            nah("6 die gespeicherte Position ist nicht umgerechnet (y)",
                pos[4] * 2, ortY)
        end

        -- UND ZURUECK: 1 -> 2 -> 1 muss wieder dastehen, wo es war.
        D.LupeSetzen(1)
        local x3, y3 = D.Anker()
        nah("6 der Weg hin und zurück verschiebt x", x3, x1)
        nah("6 der Weg hin und zurück verschiebt y", y3, y1)

        t["position"] = nil
    end
end

-- UND: ohne gespeicherte Position legt das Stellen der Lupe KEINE an.
do
    local alle = Sp.Teil("designer")
    local t = alle and alle[ART]
    if type(t) == "table" then
        t["position"] = nil
        D.LupeSetzen(3)
        wahr("6 das Stellen der Lupe hat eine Position angelegt --"
            .. " die Vorschau folgt dem Fenster dann nicht mehr",
            t["position"] == nil)
        D.LupeSetzen(1)
    end
end

-------------------------------------------------
-- 7. Der Riegel rechnet in ANKER-Einheiten
--
-- MIT EINEM SCHMALEN SCHIRM, und das ist der Kern dieser Messung: auf
-- 2560 x 1440 passt ein 300er Knopf auch bei Lupe 4 noch bequem (312
-- von 640 Anker-Einheiten), und "ankerPasst" ist dann in BEIDEN
-- Rechnungen wahr. Mein erster Versuch hat genau daran vorbeigemessen
-- -- die Gegenproben L09 und L10 schlugen nicht an, und das Loch war
-- in der Prüfung, nicht in der Mutation. Also wird der Schirm hier
-- schmal gemacht; GetScreenWidth liest in der Attrappe die Maße von
-- UIParent (stube.lua:1377).
--
-- GEMESSEN WIRD DIE GRENZE SELBST, nicht "liegt irgendwie im Bild":
-- ein Anker, der weit nach rechts unten gedraengt wird, muss GENAU
-- auf schirm/lupe - kasten landen. Mit Schirm() statt SchirmEigen()
-- landet er auf schirm - kasten, und das sind bei Lupe 4 auf 800
-- Punkten Breite 488 statt 0.
-------------------------------------------------
do
    local alle = Sp.Teil("designer")
    local t = alle and alle[ART]
    local uip = u.UIParent
    wahr("7 kein UIParent", type(uip) == "table")

    if type(t) == "table" and type(uip) == "table" then
        local altB, altH = uip._breite, uip._hoehe
        uip._breite, uip._hoehe = 800, 600

        V.MassSetzen(ART, "breite", 300)
        V.MassSetzen(ART, "hoehe", 120)
        local kastenB = 300 + 2 * 6
        local kastenH = 120 + 2 * 6 + 16   -- VORSCHAU_RAND, ANKER_BAND

        for _, w in ipairs({1, 2, 4}) do
            D.LupeSetzen(w)
            -- Weit nach rechts unten draengen: der Riegel muss ihn
            -- auf seine Grenze ziehen.
            t["position"] = {"TOPLEFT", "TOPLEFT", 99999, -99999}
            D.Auffrischen()

            local x, y, passt = D.Anker()
            local sB, sH = 800 / w, 600 / w
            nah("7 bei Lupe " .. w .. " liegt die rechte Grenze falsch",
                x, math.max(0, sB - kastenB), 1e-6)
            nah("7 bei Lupe " .. w .. " liegt die untere Grenze falsch",
                y, math.min(0, 16 - sH), 1e-6)

            -- UND ankerPasst: bei Lupe 4 ist der Kasten 312 von 200
            -- Anker-Einheiten breit, passt also NICHT mehr.
            local sollPasst = (kastenB <= sB) and (kastenH <= sH)
            pruefe("7 ankerPasst bei Lupe " .. w, passt, sollPasst)
        end

        -- Die Messung ist nur scharf, wenn sich die beiden Enden des
        -- Bereichs wirklich unterscheiden -- sonst wäre Abschnitt 7
        -- auch wahr, wenn SchirmEigen gar nicht teilt.
        wahr("7 der Kasten passt bei Lupe 4 noch -- diese Messung waere"
            .. " blind", kastenB > 800 / 4)

        t["position"] = nil
        uip._breite, uip._hoehe = altB, altH
        D.LupeSetzen(1)
        V.MassSetzen(ART, "breite", 100)
        V.MassSetzen(ART, "hoehe", 40)
        D.Auffrischen()
    end
end

-------------------------------------------------
-- 7b. Nach dem Zug am Band stimmt die gemerkte Lage
--
-- AnkerLage liest GetLeft und GetTop des Ankers -- dessen EIGENE
-- Einheiten -- und rechnet y gegen die Schirmhoehe. Mischt es die
-- Einheiten, ist die gemerkte Lage unter der Lupe um
-- schirmH - schirmH/lupe daneben, und die Vorschau springt nach jedem
-- Zug. Das war die Gegenprobe L11, und sie schlug zuerst nicht an:
-- "liegt im Bild" ist auch nach einem Sprung wahr.
-------------------------------------------------
do
    local alle = Sp.Teil("designer")
    local t = alle and alle[ART]
    local band = D.ankerBand
    local anker = D.anker
    wahr("7b kein Greifband", type(band) == "table"
        and type(band._skripte) == "table")

    if type(t) == "table" and type(band) == "table" and anker
        and band._skripte and band._skripte.OnDragStop then
        local schirmH = (u.UIParent and u.UIParent:GetHeight()) or 768
        for _, w in ipairs({1, 2}) do
            D.LupeSetzen(w)
            D.Auffrischen()

            -- Die Attrappe rechnet SetPoint nicht; GetLeft/GetTop
            -- kommen aus _links/_unten/_hoehe. Also von Hand legen,
            -- wie designer_dry es beim Ziehen eines Indikators tut --
            -- und zwar auf Werte, die der Riegel NICHT anfasst, sonst
            -- maesse man den Riegel und nicht die Umrechnung.
            -- OBEN = 300 und nicht 700: y wird als oben - schirmH/lupe
            -- gerechnet und muss <= 0 bleiben, sonst klemmt der Riegel
            -- es auf 0 und man maesse den Riegel. Bei Schirmhoehe 768
            -- ist 700 - 768/2 = +316 und damit geklemmt -- genau das
            -- hat der erste Lauf gemeldet.
            local OBEN = 300
            local hoehe = anker:GetHeight() or 0
            anker._links = 100
            anker._hoehe = hoehe
            anker._unten = OBEN - hoehe

            laeuft("7b Zug endet", band._skripte.OnDragStop, band)

            local pos = t["position"]
            wahr("7b nach dem Zug ist keine Position gemerkt",
                type(pos) == "table" and #pos >= 4)
            if type(pos) == "table" and #pos >= 4 then
                nah("7b bei Lupe " .. w .. " ist x nicht gemerkt",
                    pos[3], 100, 1e-6)
                nah("7b bei Lupe " .. w .. " ist y gegen die falsche"
                    .. " Schirmhoehe gerechnet",
                    pos[4], 300 - schirmH / w, 1e-6)
                -- Und die Messung ist nur scharf, solange der Riegel
                -- nicht eingreift.
                wahr("7b der Riegel hat y bei Lupe " .. w .. " geklemmt"
                    .. " -- die Messung waere blind",
                    300 - schirmH / w <= 0
                    and 300 - schirmH / w >= math.min(0, 16 - schirmH / w))
            end
            t["position"] = nil
        end
        D.LupeSetzen(1)
        D.Auffrischen()
    end
end

-------------------------------------------------
-- 8. Die Vorgabe teilt am Ende
--
-- AnkerVorgabe liest GetRight und GetTop des FENSTERS -- das trägt
-- keine Lupe. Ohne das Teilen am Ende lag die Vorgabe bei Lupe 4
-- viermal so weit rechts; der Riegel schob sie dann an die Kante, und
-- die Vorschau startete unter hoher Lupe immer in der Ecke.
--
-- GEMESSEN AM PRODUKT und nicht an "liegt im Bild": x * lupe ist der
-- Ort auf dem Schirm, und der soll bei JEDER Lupe derselbe sein --
-- rechts neben dem Fenster. Ohne das Teilen ist x selbst gleich, das
-- Produkt also verschieden. Das war die Gegenprobe L12, und "liegt im
-- Bild" hat sie nicht erwischt: der Riegel hat die Vorgabe gerettet
-- und damit das Loch zugedeckt.
--
-- KEINE KONSTANTE ABGESCHRIEBEN: LUFT und die Fenstergeometrie bleiben
-- aus dem Spiel: verglichen werden nur die Produkte untereinander.
-------------------------------------------------
do
    local alle = Sp.Teil("designer")
    local t = alle and alle[ART]
    if type(t) == "table" then
        t["position"] = nil
        -- SCHMALES FENSTER FUER DIESE MESSUNG (0.57.0). Die Frage
        -- lautet "verschiebt die Lupe die Vorgabe?", und sie ist nur
        -- dort zu stellen, wo die Vorgabe ueberhaupt frei liegt. Mit
        -- der Vorgabebreite 880 passt der Kasten auf keiner Seite
        -- daneben, AnkerKlemmen schiebt ihn an den Bildrand -- und
        -- geklemmt liegt er bei JEDER Lupe gleich, aus dem falschen
        -- Grund. Die Behauptung waere gruen und blind zugleich.
        local breitVorher = F.rahmen and F.rahmen:GetWidth()
        if F.rahmen then
            F.rahmen:SetWidth(F.BREITE - F.INHALT_BREITE + F.INHALT_MIN)
            F.BreiteGesetzt()
        end
        local orte = {}
        for _, w in ipairs({1, 2}) do
            D.LupeSetzen(w)
            D.Auffrischen()
            local x, y = D.Anker()
            wahr("8 die Vorgabe gibt bei Lupe " .. w .. " kein x",
                type(x) == "number")
            orte[w] = {x = x, y = y}
        end
        if orte[1] and orte[2] and orte[1].x and orte[2].x then
            nah("8 die Vorgabe sitzt bei Lupe 2 nicht an derselben"
                .. " Stelle des Schirms (x)",
                orte[2].x * 2, orte[1].x * 1, 1e-6)
            nah("8 die Vorgabe sitzt bei Lupe 2 nicht an derselben"
                .. " Stelle des Schirms (y)",
                orte[2].y * 2, orte[1].y * 1, 1e-6)
            -- Und sie ist nicht null: 0/0 wäre auch "dieselbe Stelle".
            wahr("8 die Vorgabe liegt bei 0 -- die Messung waere blind",
                math.abs(orte[1].x) > 1e-6)
            -- UND DAS FENSTER WAR WIRKLICH SCHMAL: ohne diese Zeile
            -- traegt der Abschnitt nichts mehr, sobald jemand die
            -- Verschmaelerung oben wegnimmt.
            wahr("8 das Fenster wurde fuer die Messung nicht schmal"
                .. " gemacht -- dann misst sie den geklemmten Fall",
                F.rahmen and F.rahmen:GetWidth()
                    < F.BREITE - F.INHALT_BREITE + F.MaxInhaltBreite())
        end
        D.LupeSetzen(1)
        if F.rahmen and breitVorher then
            F.rahmen:SetWidth(breitVorher)
            F.BreiteGesetzt()
            D.Auffrischen()
        end
    end
end

-------------------------------------------------
-- 9. Das Ziehen bleibt richtig
--
-- DIE GANZE ZUSAGE DER LUPE: derselbe Punkt auf dem SCHIRM landet an
-- derselben Stelle IM KNOPF. Mauslage teilt dafür durch
-- GetEffectiveScale -- gemessen wird hier, dass das Teilen wirklich
-- geschieht, und zwar an der Lage, die das Ziehen errechnet.
--
-- Die Attrappe rechnet SetPoint ohne Skala (_links/_unten sind
-- Rahmeneinheiten), darum wird der Ort auf dem Schirm als Produkt
-- gerechnet und nicht gemessen -- so wie in naht_dry, und aus
-- demselben Grund.
-------------------------------------------------
do
    local griff = nil
    for _, g in ipairs(D.griffe or {}) do
        if g and g._skripte and g._skripte.OnDragStart then griff = g break end
    end
    wahr("9 kein Griff in der Vorschau", griff ~= nil)

    if griff and D.vorschau then
        local function LageNach(lupe, zeigerX, zeigerY)
            D.LupeSetzen(lupe)
            D.Auffrischen()
            -- Die Vorschau in den Rahmeneinheiten ihrer Kette: bei
            -- Lupe 4 ist ein Schirmpunkt ein Viertel so weit.
            D.vorschau._links, D.vorschau._unten = 0, 0
            D.vorschau._breite, D.vorschau._hoehe = 100, 40
            welt.zeiger = {zeigerX, zeigerY}
            local ok = pcall(griff._skripte.OnDragStart, griff)
            if not ok then return nil end
            local x, y = nil, nil
            if griff._skripte.OnUpdate then
                pcall(griff._skripte.OnUpdate, griff, 0.1)
            end
            pcall(griff._skripte.OnDragStop, griff)
            local e = V.Finden(ART, griff.kennung)
            if type(e) == "table" then x, y = e.x, e.y end
            return x, y
        end

        -- Derselbe SCHIRMPUNKT, zwei Lupen. Mauslage teilt durch die
        -- wirksame Skala, der Punkt liegt also bei Lupe 4 ein Viertel
        -- so weit in der Vorschau -- und damit an derselben Stelle IM
        -- BILD, das der Nutzer sieht.
        local x1 = LageNach(1, 40, 20)
        local x4 = LageNach(4, 160, 80)
        if x1 and x4 then
            nah("9 derselbe Punkt im Bild landet unter Lupe 4 woanders"
                .. " im Knopf", x4, x1, 1.5)
        else
            melde("9 das Ziehen hat keine Lage geliefert")
        end
        D.LupeSetzen(1)
    end
end

-------------------------------------------------
-- 10. Der Regler schreibt, und der Bericht nennt die Lupe
-------------------------------------------------
do
    -- DIE SEITE MUSS DIE LUPE WIRKLICH ANBIETEN, und gemessen wird das
    -- an der Höhe der Seite: eine Reihe mit einem Regler kostet
    -- 46 + 8 Einheiten, und ohne den Block stand die Designer-Seite bei
    -- 64 von 440 (0.22.0, der Trockenlauf gibt die Höhen aus). Das
    -- trifft die Seite und nicht eine erfundene Struktur der Attrappe
    -- -- mein erster Versuch suchte nach Feldern (_rueckrufe, _min),
    -- die es gar nicht gibt, und bestand damit immer.
    -- Über F.seiten wie Pruefung/voll_dry.lua es tut -- der
    -- Seiteninhalt des Designers ist kein Export von D.
    local seite = F.seiten and F.seiten["designer"] or nil
    local inh = (type(seite) == "table") and seite.inhalt or nil
    local hoehe = (type(inh) == "table") and inh._sanaY or nil
    wahr("10 die Seite misst keine Höhe", type(hoehe) == "number")
    if type(hoehe) == "number" then
        local h = math.abs(hoehe)
        wahr("10 die Designer-Seite ist nur " .. tostring(h)
            .. " hoch -- ohne den Reglerblock waeren es 64", h >= 100)
        wahr("10 die Designer-Seite ist mit " .. tostring(h)
            .. " über die nutzbare Höhe gewachsen", h <= 440)
    end

    -- UND DER REGLER SELBST MUSS SCHREIBEN, nicht nur LupeSetzen.
    -- Gezogen wird am Regler, wie Pruefung/designer_dry.lua es mit den
    -- Versatzreglern tut -- sonst ist der Schreibweg der SEITE
    -- ungedeckt, und eine Gegenprobe, die ihn leert, läuft grün
    -- durch (L20). Genau dieser Fund steht seit 0.20.1 im Skill.
    D.LupeSetzen(1)
    local halter = D.lupeHalter
    wahr("10 der Lupenhalter ist nicht nach außen gegeben",
        type(halter) == "table")
    if type(halter) == "table" then
        pruefe("10 die Lupe ist ein Eingabefeld", halter.kasten, nil)
        wahr("10 die Lupe ist kein Regler", halter.regler ~= nil
            or (halter.minus ~= nil and halter.plus ~= nil))
        if halter.regler then
            -- DIE SCHRITTWEITE am Regler: 0,25 zwischen 1 und 4, also
            -- 12 Stufen. Bis 0.35.0 stand hier die Stufenzahl, die
            -- Blizzards Init bekam; der Regler ohne Vorlage bekommt
            -- die Schrittweite direkt.
            pruefe("10 Schrittweite am Regler",
                halter.regler._schrittweite, 0.25)
            pruefe("10 untere Grenze am Regler", halter.regler._min, 1)
            pruefe("10 obere Grenze am Regler", halter.regler._max, 4)
            laeuft("10 die Lupe über den Regler stellen",
                halter.regler.SetValue, halter.regler, 2.5)
            pruefe("10 der Regler schreibt die Lupe nicht",
                D.LupeLesen(), 2.5)
        else
            -- Karger Client: der Rückfall ist ein Knopfpaar. Dann
            -- wird über LupeSetzen gemessen und das GESAGT.
            D.LupeSetzen(2.5)
            pruefe("10 das Stellen landet nicht in der Datenbank",
                D.LupeLesen(), 2.5)
        end
    end

    -- UND ES LANDET IN DER DATENBANK, nicht nur im lebenden Rahmen:
    -- nur die ueberlebt den nächsten Anmeldevorgang.
    do
        local alle = Sp.Teil("designer")
        local t2 = alle and alle[ART]
        nah("10 der Wert steht nicht in SanaDB[\"designer\"]",
            (type(t2) == "table") and t2["lupe"] or nil, 2.5)
    end

    local z = D.Bericht()
    local text = table.concat(z or {}, "\n")
    wahr("10 der Bericht nennt die Lupe nicht", text:find("Lupe") ~= nil)
    wahr("10 der Bericht nennt den WERT der Lupe nicht",
        text:find("Lupe 2%.50") ~= nil)
    D.LupeSetzen(1)
end

-- Aufraeumen: der Probeindikator gehört nicht in die Vorlage.
-------------------------------------------------
-- 9. Am Fenster verankert, und lösbar (0.114.0)
-------------------------------------------------
do
    local alle = Sp.Teil("designer")
    local t = alle and alle[ART]
    D.LupeSetzen(1)
    local _, schirmH = u.UIParent:GetWidth(), u.UIParent:GetHeight()
    -- Eine gezogene Lage liegt in der Datenbank ...
    t["position"] = {"TOPLEFT", "TOPLEFT", 120, -80}
    -- ... aber verankert zählt sie nicht.
    pruefe("9 lässt sich nicht verankern", D.Dock.Stellen(true), true)
    D.Auffrischen()
    local x, y = D.Anker()
    local rechts, oben = F.rahmen:GetRight(), F.rahmen:GetTop()
    nah("9 VERANKERT STEHT DIE VORSCHAU NICHT RECHTS AM FENSTER", x, rechts + 8)
    nah("9 verankert steht sie nicht auf Höhe des Fensterkopfes", y, oben - schirmH)
    pruefe("9 verankert wurde die gespeicherte Lage überschrieben",
        t["position"][3], 120)

    -- Das Fenster wird schmaler: die Vorschau folgt.
    local breitVorher = F.rahmen:GetWidth()
    pruefe("9 ohne Bewegung zieht Folgen nach", D.Dock.Folgen(), false)
    F.rahmen:SetWidth(breitVorher - 100)
    pruefe("9 DIE VORSCHAU FOLGT DEM FENSTER NICHT", D.Dock.Folgen(), true)
    local x2 = D.Anker()
    nah("9 nach dem Folgen steht sie nicht wieder rechts am Fenster",
        x2, F.rahmen:GetRight() + 8)
    pruefe("9 ein zweites Folgen zieht noch einmal", D.Dock.Folgen(), false)
    pruefe("9 beim Folgen wurde gespeichert", t["position"][3], 120)
    F.rahmen:SetWidth(breitVorher)
    D.Dock.Folgen()

    -- DIE LUPE VERSCHIEBT DIE VERANKERTE VORSCHAU NICHT (0.114.1,
    -- gemeldet mit Video). Der Ort auf dem Schirm ist Versatz mal
    -- Lupe, und der muss bei jeder Lupe rechts am Fenster liegen.
    for _, lupe in ipairs({1.75, 2, 2.25, 2.5, 4, 1}) do
        D.LupeSetzen(lupe)
        local lx, ly = D.Anker()
        -- Rechts am Fenster -- oder, wenn sie dort nicht mehr auf den
        -- Schirm passt, am Bildrand (AnkerKlemmen). Beides gerechnet
        -- aus dem, was JETZT gilt; ein stehengebliebener Versatz
        -- träfe keines von beiden.
        local kasten = D.AnkerBand():GetParent():GetWidth()
        local soll = math.min(F.rahmen:GetRight() + 8,
            math.max(0, u.UIParent:GetWidth() - kasten * lupe))
        nah("9 Lupe " .. lupe .. ": DIE VORSCHAU WANDERT VOM FENSTER WEG (x)",
            lx * lupe, soll)
        -- UND AM RAHMEN SELBST, nicht nur an der gemerkten Zahl: der
        -- Fehler von 0.114.0 war genau, dass die Zahl mitgerechnet
        -- wurde und der PUNKT stehenblieb.
        local _, _, _, px = D.AnkerBand():GetParent():GetPoint(1)
        nah("9 Lupe " .. lupe .. ": DER PUNKT DES RAHMENS IST NICHT NEU GELEGT",
            (px or -1) * lupe, soll)
        nah("9 Lupe " .. lupe .. ": die Vorschau wandert in der Höhe",
            ly * lupe, F.rahmen:GetTop() - schirmH)
        pruefe("9 Lupe " .. lupe .. ": verankert wurde gespeichert",
            t["position"][3] ~= nil and D.Dock.an, true)
    end

    -- Ein Zug am Band löst.
    local band = D.AnkerBand and D.AnkerBand() or nil
    wahr("9 INSTRUMENT: kein Band zu bekommen", type(band) == "table")
    if type(band) == "table" then
        band._skripte.OnDragStart(band)
        pruefe("9 DER ZUG LÖST NICHT", D.Dock.an, false)
        band._skripte.OnDragStop(band)
        wahr("9 gelöst sagt das Band nicht, wie man zurückkommt",
            tostring(D.BandText and D.BandText() or ""):find("andocken", 1, true) ~= nil)
        -- Gelöst gilt die gespeicherte Lage.
        t["position"] = {"TOPLEFT", "TOPLEFT", 140, -90}
        D.Auffrischen()
        local x3, y3 = D.Anker()
        nah("9 gelöst gilt nicht die gespeicherte Lage (x)", x3, 140)
        nah("9 gelöst gilt nicht die gespeicherte Lage (y)", y3, -90)
        pruefe("9 gelöst zieht Folgen trotzdem nach", D.Dock.Folgen(), false)
        -- Rechtsklick verankert wieder.
        band._skripte.OnMouseUp(band, "LeftButton")
        pruefe("9 ein Linksklick verankert", D.Dock.an, false)
        band._skripte.OnMouseUp(band, "RightButton")
        pruefe("9 DER RECHTSKLICK VERANKERT NICHT", D.Dock.an, true)
        local x4 = D.Anker()
        nah("9 wieder verankert steht sie nicht rechts am Fenster",
            x4, F.rahmen:GetRight() + 8)
        pruefe("9 beim Verankern ging die gezogene Lage verloren",
            t["position"][3], 140)
        wahr("9 verankert steht der Hinweis noch im Band",
            tostring(D.BandText and D.BandText() or ""):find("andocken", 1, true) == nil)
    end
    -- Der Zustand steht NICHT in der Datenbank.
    for k in pairs(alle) do
        wahr("9 der Zustand wird gespeichert (" .. tostring(k) .. ")",
            k ~= "dock" and k ~= "verankert")
    end
    t["position"] = nil
end

if KENNUNG then V.Entfernen(ART, KENNUNG) end
D.LupeSetzen(1)

if LAUT then
    print("   | Lupe " .. string.format("%.2f", D.LupeLesen())
        .. ", Anker " .. tostring(D.Anker()))
end

if fehler == 0 then
    print("lupe_dry: alles gut")
else
    print("---- lupe_dry: " .. fehler .. " Fehler")
end
os.exit(fehler > 0 and 1 or 0)
