--[[
Trockenlauf für die neue Designer-Seite (Fenster mit Seiten statt
Reitern). Geprüft wird vor allem das, was im Spiel gefehlt hat:

  1. Die Seite steht beim Laden in der Liste, hat aber kein Rahmenobjekt.
  2. Die VORSCHAU enthält nach dem Öffnen nachweislich Teile.
  3. Die Vorschau fasst keine Charakter an (die Welt liefert "GEHEIM").
  4. Die Versatzrechnung beim Ablegen stimmt (BOTTOMRIGHT, 0/0).
  5. Was zur gewählten Art nicht passt, ist versteckt -- und die
     Reihen sind danach dichter gelegt.
  6. Die rechte Spalte passt in die nutzbare Höhe.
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

-- MIT Module/Zustand.lua, auch solange die Datei noch in keiner TOC
-- steht: ohne sie fehlen dem Katalog neun seiner siebzehn Einträge,
-- und genau die sind das Neue. Stube.Ladeliste hängt sie an ihrem
-- Platz ein und lädt sie NICHT doppelt, wenn der TOC-Eintrag von Hand
-- dazugekommen ist.
local NEU = "Module/Zustand.lua"
local DAVOR = "Module/Ressourcenbalken.lua"
local DATEIEN, WOHER = Stube.Ladeliste(WURZEL, "Sana.toc", NEU, DAVOR)

-- KARG=1 stellt einen Client ohne Blizzards Vorlagen nach: dann laufen
-- in Fenster.lua überall die Rückfälle, und die Seite muss trotzdem
-- stehen.
local KARG = os.getenv("KARG") == "1"
local welt = {print = function() end, gruppe = 5, leben = "GEHEIM",
              lebenMax = "GEHEIM", name = "GEHEIM", klasse = "PRIEST",
              kraftTyp = 0, kraftToken = "MANA", zeiger = {0, 0},
              keineVorlagen = KARG,
              -- Die neun Zustandsquellen brauchen eine Welt, in der
              -- etwas zu sehen ist: sonst steht im Katalogtest nicht
              -- fest, ob ein Eintrag nichts zeigt oder nichts kann.
              rolle = "HEALER", anfuehrer = true, bereit = "ready",
              stufe = 80, einstufung = "elite",
              marker = {["raid1"] = 3}}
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

local V = S.kern.vorlage
local I = S.rahmen.indikator
local D = S.oberflaeche.designer
local F = S.oberflaeche.fenster

-------------------------------------------------
-- 1. Träge
-------------------------------------------------
wahr("1 Seite designer nicht angemeldet", F.seiten["designer"] ~= nil)
pruefe("1 Fenster schon gebaut", F.rahmen, nil)
pruefe("1 Vorschau schon gebaut", D.vorschau, nil)
pruefe("1 Seite schon gebaut", F.seiten["designer"].gebaut, false)

local seitenZahl = #F.Seiten()
wahr("1 zu wenige Seiten (" .. seitenZahl .. ")", seitenZahl >= 4)

Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")

-------------------------------------------------
-- 2. Öffnen
-------------------------------------------------
pruefe("2 F.Oeffnen meldet keinen Erfolg", F.Oeffnen("designer"), true)
pruefe("2 falsche Seite offen", F.Jetzt(), "designer")
wahr("2 Vorschau nicht gebaut", D.vorschau ~= nil)
wahr("2 Hauptteil nicht gebaut", D.rechtsFach ~= nil)
pruefe("2 Vorlagenart", D.Vorlagenart(), "spieler")
wahr("2 nichts gewählt", D.Gewaehlt() ~= nil)

-------------------------------------------------
-- 2b. DIE BEIDEN SPALTEN FUELLEN DIE SEITE AUS
--
-- Bis 0.35.0 standen die Breiten als feste Zahlen da: 206 + 10 + 360
-- = 576, gerechnet für die Inhaltsbreite 596. Als das Fenster in
-- 0.34.0 auf 680 wuchs, blieben rechts 84 Einheiten leer, während
-- die Beschriftungen abgeschnitten wurden -- gesehen hat das der
-- Nutzer, kein Lauf.
--
-- GEMESSEN GEGEN F.INHALT_BREITE und nicht gegen eine Zahl: so fällt
-- es beim nächsten Breitenwechsel sofort auf, egal in welche
-- Richtung.
-------------------------------------------------
do
    local EINZUG, LUFT = 10, 10
    local nutzbar = F.INHALT_BREITE + F.FACH_LUFT - 2 * EINZUG  -- 0.129.2: die ganze Fachbreite
    local links = D.linksFach and D.linksFach:GetWidth() or 0
    -- Der HALTER des Rollfachs, nicht sein Inhalt: der Inhalt ist um
    -- den Rollbalken schmaler, und der Balken steht auf der Seite.
    local rechts = D.rechtsHalter and D.rechtsHalter:GetWidth() or 0
    wahr("2b kein Rollfachhalter -- die Breite ist nicht zu messen",
        rechts > 0)
    local zusammen = links + LUFT + rechts
    if math.abs(zusammen - nutzbar) > 2 then
        melde(("2b DIE SPALTEN FUELLEN DIE SEITE NICHT AUS: %.1f + %d"
            .. " + %.1f = %.1f, nutzbar sind %d")
            :format(links, LUFT, rechts, zusammen, nutzbar))
    end
    -- Und die rechte Spalte trägt wirklich ZWEI Bedienelemente
    -- nebeneinander -- das ist der Grund für die ungleiche Teilung.
    wahr("2b die rechte Spalte ist zu schmal für zwei Elemente",
        rechts >= 2 * 170)

    -- 2b2. DER ZUWACHS GEHT GANZ NACH RECHTS (0.57.0)
    --
    -- Gewaehlt hat das der Nutzer ("Alles in die rechte Spalte"): die
    -- Indikatorliste links braucht ihre Breite nicht, die
    -- Eigenschaften rechts schon -- dort stehen die langen
    -- Texturpfade und die halben Reglerpaare.
    --
    -- DER ABSCHNITT 2b DARUEBER MISST DEN AUFBAUSTAND und kann das
    -- nicht fangen: beim Aufbau steht F.InhaltBreite() genau auf
    -- F.INHALT_BREITE, gegen das er rechnet. Er haelt also weiter die
    -- VORGABE fest -- richtig, aber ueber das Ziehen sagt er nichts.
    if F.rahmen and D.rechtsHalter and D.linksFach then
        local breitVorher = F.rahmen:GetWidth()
        local linksVorher = D.linksFach:GetWidth()
        local rechtsVorher = D.rechtsHalter:GetWidth()
        local zuwachs = math.min(200,
            F.MaxInhaltBreite() - F.InhaltBreite())
        wahr("2b2 kein Platz zum Ziehen -- dann sagt dieser Abschnitt"
            .. " nichts", zuwachs > 20)
        if zuwachs > 20 then
            F.rahmen:SetWidth(breitVorher + zuwachs)
            F.BreiteGesetzt()
            D.Auffrischen()
            pruefe("2b2 die linke Spalte ist mitgewachsen",
                D.linksFach:GetWidth(), linksVorher)
            local sollRechts = rechtsVorher + zuwachs
            if math.abs(D.rechtsHalter:GetWidth() - sollRechts) > 2 then
                melde(("2b2 der Zuwachs kommt nicht ganz rechts an:"
                    .. " %.1f statt %.1f")
                    :format(D.rechtsHalter:GetWidth(), sollRechts))
            end

            -- UND DIE BAUSTEINE DARIN, nicht nur die Spalte: eine
            -- breitere Spalte mit gleich schmalen Reglern waere genau
            -- der Zustand, den 0.50.0 davon abgehalten hat, die
            -- Breite ueberhaupt freizugeben.
            local breiteste = 0
            for _, h in ipairs(D.rechtsHalter.inhalt
                and D.rechtsHalter.inhalt._sanaBausteine or {}) do
                local b = h._breite or 0
                if b > breiteste then breiteste = b end
            end
            wahr("2b2 kein Baustein in der rechten Spalte zu messen",
                breiteste > 0)
            wahr("2b2 die Bausteine sind nicht mitgewachsen ("
                .. tostring(breiteste) .. ")",
                breiteste > (rechtsVorher - 26) / 2)

            F.rahmen:SetWidth(breitVorher)
            F.BreiteGesetzt()
            D.Auffrischen()
            pruefe("2b2 die rechte Spalte kommt nicht zurueck",
                D.rechtsHalter:GetWidth(), rechtsVorher)
        end

        -- 2b3. UND AM UNTEREN ANSCHLAG HAENGT NICHTS HERAUS.
        --
        -- Gefunden beim Umbau: RechtsBreite() hat einen Boden von 360
        -- (darunter passt in eine halbe Spalte keine Auswahlliste
        -- mehr), und wenn F.INHALT_MIN diesen Boden unterbietet, steht
        -- die rechte Spalte ueber den Fensterrand hinaus. Bei
        -- INHALT_MIN 560 waren es 36 Einheiten. Die Zahl steht jetzt
        -- auf 596 -- und diese Zeile ist der Grund, warum sie dort
        -- bleibt.
        F.rahmen:SetWidth(F.BREITE - F.INHALT_BREITE + F.INHALT_MIN)
        F.BreiteGesetzt()
        D.Auffrischen()
        local nutzbarMin = F.INHALT_MIN + F.FACH_LUFT - 2 * EINZUG
        local zusammenMin = D.linksFach:GetWidth() + LUFT
            + D.rechtsHalter:GetWidth()
        if zusammenMin > nutzbarMin + 2 then
            melde(("2b3 BEI MINDESTBREITE HAENGT DIE RECHTE SPALTE"
                .. " HERAUS: %.1f + %d + %.1f = %.1f, nutzbar sind %d")
                :format(D.linksFach:GetWidth(), LUFT,
                D.rechtsHalter:GetWidth(), zusammenMin, nutzbarMin))
        end
        F.rahmen:SetWidth(breitVorher)
        F.BreiteGesetzt()
        D.Auffrischen()
    end
end

-------------------------------------------------
-- 3. Die Vorschau enthält Teile -- der Hauptmangel aus 0.5.0
-------------------------------------------------
local teile = D.teile
local gezaehlt = 0
for _ in ipairs(teile) do gezaehlt = gezaehlt + 1 end
pruefe("3 Teile nicht lückenlos", gezaehlt, #teile)
wahr("3 DIE VORSCHAU IST LEER", gezaehlt > 0)
pruefe("3 Teile stimmen nicht mit der Vorlage",
    gezaehlt, #V.Indikatoren("spieler"))

-- SEIT 0.42.0 ZEIGT DIE VORSCHAU DEN ECHTEN CHARAKTER, nicht mehr die
-- Beispielwerte des Designers. Hier stand darum bis dahin: "Vorschau
-- zeigt einen Geheimwert statt eines Beispiels" -- und genau das ist
-- jetzt richtig. Die Welt dieses Laufs ist absichtlich geheim, und ein
-- Geheimwert in einem FontString ist kein Fehler, sondern der Zweck
-- der Sache: der Client stellt ihn dar, Lua liest ihn nicht.
--
-- GELOESCHT WIRD DIE PRUEFUNG TROTZDEM NICHT, sie sagt jetzt etwas
-- Staerkeres: ein charakterabhaengiger Textindikator trägt GENAU den
-- Wert, den die Welt liefert. Vorher stand hier nur, dass er ihn NICHT
-- trägt -- was auch wahr gewesen wäre, wenn die Vorschau gar nichts
-- gefüllt hätte.
local mitText = 0
local mitWelt = 0
for _, t in ipairs(teile) do
    local r = t.region
    wahr("3 Teil ohne Region", r ~= nil)
    if r and r._text ~= nil then
        mitText = mitText + 1
        if r._text == "GEHEIM" then mitWelt = mitWelt + 1 end
        if r._text == "" then
            melde("3 Textindikator in der Vorschau ist leer")
        end
    end
    if r and r._gezeigt == false then
        melde("3 Teil in der Vorschau ist versteckt")
    end
end
wahr("3 kein einziger Textindikator gefüllt", mitText > 0)
wahr("3 kein Textindikator trägt den Wert der Welt"
    .. " -- die Vorschau fuellt nicht aus dem Charakter", mitWelt > 0)

-- Je Teil ein Griff, und der Griff kennt seine Kennung.
local griffZahl = 0
for nr, g in ipairs(D.griffe) do
    if g._gezeigt then
        griffZahl = griffZahl + 1
        wahr("3 Griff " .. nr .. " ohne Kennung", g.kennung ~= nil)
    end
end
pruefe("3 Zahl der Griffe", griffZahl, gezaehlt)

-- Das Balkenabbild und der Umriss sind da.
wahr("3 kein Umriss um die Vorschau", D.umriss ~= nil)

-------------------------------------------------
-- 4. Ziehen und Ablegen
--
-- Die Vorschau liegt bei (1000, 500) und ist 140 x 46 groß. Ein
-- Indikator wird so abgelegt, dass seine rechte untere Ecke genau auf
-- der rechten unteren Ecke der Vorschau liegt -- daraus MUSS
-- BOTTOMRIGHT mit Versatz 0/0 werden.
-------------------------------------------------
local vor = D.vorschau
vor._links, vor._unten = 1000, 500
vor._breite, vor._hoehe = 140, 46

local nr, griff = nil, nil
for i, g in ipairs(D.griffe) do
    if g._skripte and g._skripte.OnDragStart and teile[i] then
        nr, griff = i, g
    end
end

if not griff then
    melde("4 kein Greifrahmen gefunden -- Ziehen ungeprueft")
else
    local region = teile[nr].region
    region._breite, region._hoehe = 40, 12
    region._links, region._unten = 1000, 500

    welt.zeiger = {1000, 500}
    laeuft("4 Zug beginnt", griff._skripte.OnDragStart, griff)
    welt.zeiger = {1100, 500}
    if griff._skripte.OnUpdate then
        laeuft("4 Zug läuft", griff._skripte.OnUpdate, griff, 0.1)
    end
    region._links, region._unten = 1100, 500
    laeuft("4 Zug endet", griff._skripte.OnDragStop, griff)

    local e = V.Finden(D.Vorlagenart(), griff.kennung)
    if not e then
        melde("4 Eintrag nach dem Zug nicht gefunden")
    else
        pruefe("4 Anker", e.anker, "BOTTOMRIGHT")
        pruefe("4 Versatz x", e.x, 0)
        pruefe("4 Versatz y", e.y, 0)
    end
    pruefe("4 Zug wählt den angefassten Indikator",
        D.Gewaehlt(), griff.kennung)

    -------------------------------------------------
    -- 4b. EIN ZUG MIT GEHEIMEN MASSEN FUNKTIONIERT
    --
    -- Gemeldet aus dem Spiel, beim Ziehen auf der Vorlage "Ziel des
    -- Mitglieds":
    --
    --   Designer.lua:1232: attempt to perform arithmetic on local
    --   'breite' (a secret number value, ... tainted by 'Sana')
    --
    -- Die Ursache ist I.Vorschau: es füllt mit einem ECHTEN
    -- Charakter (seit 0.42.0, ausdrücklich so gewollt), UnitName darf
    -- geheim sein, und ein SetText mit einem geheimen Wert macht die
    -- Ankerkette abwärts geheim. Die Region ist danach nicht mehr
    -- auszumessen.
    --
    -- VIER FASSUNGEN LANG WURDE DIE FALSCHE FRAGE BEANTWORTET:
    --   0.55.0  gerechnet                 -> es warf
    --   0.55.1  Rückfall 0 auf GetLeft   -> dx = -mx, der Indikator
    --                                        sprang aus der Vorschau
    --   0.55.2  Zug fängt nicht an       -> Ziehen ging gar nicht
    --   0.55.3  Text für den Zug getauscht -> wirkungslos, WoW
    --           rechnet das Layout erst im nächsten Durchlauf
    --   0.55.4  Mitführen SETZT die Lage und merkt sie sich --
    --           gemessen wird gar nichts mehr
    --
    -- WAS HIER GEPRUEFT WIRD, ist darum nicht mehr "es wirft nicht",
    -- sondern: der Zug läuft, und am Ende steht ein Anker, der zur
    -- Zeigerstelle passt. "Wirft nicht" wäre auch wahr, wenn gar
    -- nichts passierte -- und genau das war 0.55.2.
    --
    -- welt.geheimzahlen stellt den Geheimwert nach (stube.lua,
    -- issecretvalue). Er wirft hier nicht -- das kann Lua 5.1 nicht
    -- --, aber er geht durch type() hindurch und wird von W.Lesbar
    -- erkannt. Genau das unterscheidet ihn vom alten "GEHEIM" als
    -- Zeichenkette, die type() abgefangen hätte.
    -------------------------------------------------
    do
        local GEHEIM_ZAHL = 7.0710678
        local alteGetter = {
            GetLeft = region.GetLeft, GetBottom = region.GetBottom,
            GetWidth = region.GetWidth, GetHeight = region.GetHeight,
        }
        welt.geheimzahlen = {[GEHEIM_ZAHL] = true}
        welt.geheimfragen = 0

        -- ERST EINEN ANDEREN ANKER HINSCHREIBEN. Abschnitt 4 hat
        -- gerade BOTTOMRIGHT gesetzt -- wäre der auch die Erwartung
        -- hier, bliebe die Behauptung grün, wenn der Zug gar nichts
        -- schriebe. Genau das ist beim Schreiben dieses Abschnitts
        -- passiert: eine Gegenprobe, die ZugEnde wieder messen liess,
        -- blieb stumm.
        V.Setzen(D.Vorlagenart(), griff.kennung, "anker", "TOPLEFT")
        V.Setzen(D.Vorlagenart(), griff.kennung, "x", 77)
        V.Setzen(D.Vorlagenart(), griff.kennung, "y", 77)

        -- Die Getter selbst und nicht die Felder dahinter: Mitführen
        -- setzt die Region während des Zuges neu, und die Stube
        -- rechnet _links daraufhin aus. Im Spiel bleibt das Maß
        -- geheim, weil die ganze Ankerkette es ist.
        region.GetLeft = function() return GEHEIM_ZAHL end
        region.GetBottom = function() return GEHEIM_ZAHL end
        region.GetWidth = function() return GEHEIM_ZAHL end
        region.GetHeight = function() return GEHEIM_ZAHL end

        -- Die Vorschau liegt bei (1000, 500) und ist 140 x 46 groß.
        -- Der Zeiger faehrt auf ihre rechte untere Ecke -- daraus MUSS
        -- BOTTOMRIGHT werden, so wie in Abschnitt 4.
        welt.zeiger = {1000, 500}
        laeuft("4b Zug mit geheimen Massen beginnt",
            griff._skripte.OnDragStart, griff)

        wahr("4b der Zug haengt sich nicht ein -- Ziehen geht nicht",
            griff._skripte.OnUpdate ~= nil)
        -- Ohne messbare Lage ist der Abstand null: der Indikator
        -- fängt mit seiner Ecke unter dem Zeiger an. Mit dem
        -- Rückfall aus 0.55.1 stuende hier -1000.
        wahr("4b der Greifabstand ist nicht null -> " .. tostring(griff.dx),
            griff.dx ~= nil and math.abs(griff.dx) < 0.001)

        welt.zeiger = {1140, 500}
        if griff._skripte.OnUpdate then
            laeuft("4b Zug mit geheimen Massen läuft",
                griff._skripte.OnUpdate, griff, 0.1)
        end
        -- DIE GEMERKTE LAGE IST DER GANZE KNIFF. Ohne sie misst
        -- ZugEnde wieder die Region, und die ist nicht zu messen.
        wahr("4b Mitführen merkt die gesetzte Lage nicht",
            griff.ox ~= nil and griff.oy ~= nil)

        laeuft("4b Zug mit geheimen Massen endet",
            griff._skripte.OnDragStop, griff)

        -- INSTRUMENTBELEG: W.Lesbar wurde wirklich gefragt.
        wahr("4b niemand hat W.Lesbar gefragt",
            (welt.geheimfragen or 0) > 0)

        local e1 = V.Finden(D.Vorlagenart(), griff.kennung)
        wahr("4b der Eintrag ist nach dem Zug verschwunden", e1 ~= nil)
        if e1 then
            -- DER ZUG HAT GEZAEHLT. Bis 0.55.3 blieb der Eintrag
            -- stehen, und das sah aus wie ein Indikator, der sich
            -- nicht bewegen lässt -- genau so ist es gemeldet worden.
            pruefe("4b ein Zug mit geheimen Massen schreibt keinen"
                .. " Anker", e1.anker, "BOTTOMRIGHT")
            wahr("4b der Versatz ist nicht in der Naehe der Ecke -> "
                .. tostring(e1.x) .. "/" .. tostring(e1.y),
                math.abs(e1.x or 999) <= 1 and math.abs(e1.y or 999) <= 1)
        end

        welt.geheimzahlen = nil
        for name, fn in pairs(alteGetter) do region[name] = fn end
        region._links, region._unten = 1100, 500
        region._breite, region._hoehe = 40, 12
    end
end

-------------------------------------------------
-- 4d. EINE VORLAGE OHNE INDIKATOREN SIEHT LEER AUS
--
-- Gemeldet: "eigentlich müsste der Rahmen ohne Indikatoren komplett
-- leer sein, er sieht aber so aus, das verwirrt".
--
-- Auf der Vorschauflaeche lag ein FESTES Balkenabbild -- eine grüne
-- Fläche über die halbe Knopfbreite, einmal eingebaut, "damit die
-- Vorschau nicht leer aussieht". Mit 0.54.0 ist das doppelt falsch
-- geworden:
--
--   * Der Lebensbalken IST seitdem ein Indikator und bringt sein
--     eigenes Abbild mit. Das feste zeigte einen Balken, den es in
--     der Vorlage gar nicht gibt -- und wer ihn sieht, sucht ihn in
--     der Liste links vergeblich.
--   * Gefaerbt hat es sich aus aussehen.eigen, einem Schlüssel, den
--     Kern/Speicher mit 0.54.0 geraeumt hat. Es griff also immer der
--     Rückfall, und das war das Grün.
--
-- GEMESSEN WIRD AUF DER FLAECHE und nicht an den Teilen: #D.teile war
-- die ganze Zeit richtig (null), die Fläche trug trotzdem etwas.
-- Eine Behauptung über die Zahl der Teile hätte den Fehler nie
-- gefunden.
-------------------------------------------------
do
    local art = D.Vorlagenart()

    -- DIE EINTRAEGE GANZ SICHERN, nicht nur ihre Kennungen: die
    -- Abschnitte danach messen auf dieser Vorlage weiter, und eine
    -- Vorlage, die um ihre Felder aermer zurueckkommt, macht sie rot
    -- -- und zwar an einer Stelle, die mit dieser Frage nichts zu tun
    -- hat. Genau so ist es beim Schreiben dieses Abschnitts passiert.
    -- UND DIE AUSWAHL. Abschnitt 5 misst den GEWAEHLTEN Indikator;
    -- wer sie hier verliert, macht ihn rot -- wieder an einer Stelle,
    -- die mit dieser Frage nichts zu tun hat.
    local gewaehltVorher = D.Gewaehlt and D.Gewaehlt()
    local gesichert = {}
    for _, e in ipairs(V.Indikatoren(art) or {}) do
        local kopie = {}
        for k, v in pairs(e) do
            if type(v) == "table" then
                local t = {}
                for i, w in pairs(v) do t[i] = w end
                kopie[k] = t
            else
                kopie[k] = v
            end
        end
        gesichert[#gesichert + 1] = kopie
    end
    for _, e in ipairs(gesichert) do V.Entfernen(art, e.kennung) end
    D.VorschauBauen()

    pruefe("4d die Vorlage ist nicht leer", #D.teile, 0)

    local f = type(D.Flaeche) == "function" and D.Flaeche() or nil
    wahr("4d der Designer gibt seine Vorschauflaeche nicht heraus",
        f ~= nil)
    if f then
        -- GEZAEHLT WIRD, WAS ZU SEHEN IST, seit 0.65.1 -- vorher
        -- jede Region, auch eine versteckte.
        --
        -- Der Anlass war die Einfaerbung: sie ist eine DAUERtextur
        -- auf dieser Flaeche, die VorschauBauen zeigt oder versteckt,
        -- je nachdem ob ein Entfernbar-Eintrag mit Haken da ist. Eine
        -- Textur anzulegen und wieder wegzuwerfen geht in WoW nicht,
        -- also muss sie liegenbleiben.
        --
        -- UND DIE BEHAUPTUNG WIRD DADURCH NICHT SCHWAECHER, sondern
        -- genauer: gemeint war von Anfang an ein SICHTBARES Abbild
        -- ("ein Abbild ohne Indikator verwirrt" -- eine versteckte
        -- Textur verwirrt niemanden). Dass die Einfaerbung ohne Haken
        -- wirklich versteckt ist, misst 4e gleich darunter.
        local function Sichtbare()
            local z = 0
            for _, r in ipairs(f._regionen or {}) do
                if r._gezeigt then z = z + 1 end
            end
            return z
        end
        pruefe("4d auf der leeren Vorschauflaeche liegt etwas"
            .. " -- ein Abbild ohne Indikator verwirrt", Sichtbare(), 0)

        -- INSTRUMENTBELEG FUER DIE MESSUNG SELBST. Zaehlt die Stube
        -- Texturen gar nicht mit, wäre die Null oben auch wahr,
        -- wenn die Fläche voll wäre -- und die Behauptung sagte
        -- nichts. Eine selbst angelegte Textur MUSS auftauchen --
        -- und zwar erst, wenn sie GEZEIGT wird: das belegt in einem
        -- Zug, dass die Zaehlung die Sichtbarkeit wirklich liest.
        -- Eine frisch angelegte Textur ist SICHTBAR -- in WoW wie in
        -- der Stube. Darum zaehlt sie sofort, und der Beleg, dass die
        -- Zaehlung die Sichtbarkeit wirklich liest, kommt aus dem
        -- Verstecken.
        local probe = f:CreateTexture(nil, "BACKGROUND")
        pruefe("4d die Stube zählt Texturen nicht mit"
            .. " -- die Null oben sagt dann nichts", Sichtbare(), 1)
        probe:Hide()
        pruefe("4d eine versteckte Textur wird mitgezählt",
            Sichtbare(), 0)
        -- Wieder heraus: WoW kann Texturen nicht löschen, hier
        -- genügt es, sie aus der Liste zu nehmen.
        if probe and f._regionen then table.remove(f._regionen) end
    end

    -- 4e DIE EINFAERBUNG DES KNOPFES IN DER VORSCHAU (0.65.1)
    --
    -- Gemeldet: "Die Einfaerbung sehe ich nicht". Sie war auch nicht
    -- zu sehen, und zwar auch mit gesetztem Haken: am echten Knopf
    -- baut Module/Auren sie ueber AddDispelTypeTexture an Blizzards
    -- Aurenbehaelter -- in der Vorschau gibt es keinen.
    --
    -- SIE IST EINE DAUERTEXTUR auf der Vorschauflaeche, die
    -- VorschauBauen zeigt oder versteckt. Genau darum zaehlt 4d
    -- darueber nur noch SICHTBARE Regionen -- und genau darum muss
    -- hier stehen, dass sie ohne Haken wirklich versteckt ist. Ohne
    -- diese Behauptung waere 4d durch die Umstellung schwaecher
    -- geworden statt genauer.
    if f and type(V.Hinzufuegen) == "function" then
        local DB = S.module and S.module.dispelbilder
        -- "nahe" gibt es in dieser Datei nicht (die Begruendung steht
        -- bei 0.60.0 im Changelog); gerechnet wird hier.
        local function Nahe(titel, ist, soll)
            wahr(titel .. " (" .. tostring(ist) .. ")",
                type(ist) == "number" and math.abs(ist - soll) < 0.01)
        end
        -- UEBER D.Flutflaeche UND NICHT UEBER f._regionen, seit
        -- 0.65.2: die Einfaerbung haengt sich auf die Ebene ihres
        -- Indikators um und liegt dann gar nicht mehr auf der
        -- Vorschauflaeche. Genau darum geht es (siehe 4e2).
        local function Flut()
            if type(D.Flutflaeche) ~= "function" then return nil end
            local r = D.Flutflaeche()
            return (type(r) == "table") and r or nil
        end

        V.Hinzufuegen(art, {art = "auren", kennung = "f4e",
            quelle = "aurenEntfernbar", anker = "TOPLEFT", x = 0, y = 0,
            symbolGroesse = 18, ebene = "ueber", entfernMagic = true,
            flut = false, flutStaerke = 70, flutArt = "verlauf"})
        D.VorschauBauen()
        local ohne = Flut()
        wahr("4e ohne Haken ist die Einfärbung sichtbar",
            ohne == nil or not ohne._gezeigt)

        -- MIT HAKEN: sichtbar, und zwar mit der VERLAUFSdatei.
        V.Setzen(art, "f4e", "flut", true)
        D.VorschauBauen()
        local mit = Flut()
        wahr("4e mit Haken ist keine Einfärbung da", mit ~= nil)

        -- IN DER LISTE VERBORGEN (0.79.1). Gemeldet: "wenn ich die
        -- Auren: Entfernbar abschalte in der Liste, verschwindet der
        -- Verlauf nicht aus dem Template, nur das Icon wird
        -- ausgeblendet." UEBER DAS AUGE DER ZEILE, den Weg des
        -- Nutzers -- und zurueck, sonst waere "verschwindet" auch
        -- wahr, wenn sie danach nie wiederkaeme.
        do
            local function Auge()
                for nr = 1, #(D.zeilen or {}) do
                    local z = D.zeilen[nr]
                    if z and z.kennung == "f4e" and z.auge
                        and z.auge._skripte and z.auge._skripte.OnClick then
                        z.auge._skripte.OnClick(z.auge)
                        return true
                    end
                end
                return false
            end
            D.Auffrischen()
            wahr("4e kein Auge an der Zeile des Eintrags", Auge())
            pruefe("4e der Eintrag ist nicht verborgen",
                D.IstVerborgen("f4e"), true)
            local weg = Flut()
            wahr("4e DIE EINFAERBUNG EINES VERBORGENEN EINTRAGS BLEIBT"
                .. " STEHEN", weg == nil or not weg._gezeigt)
            wahr("4e das Auge geht nicht wieder auf", Auge())
            pruefe("4e der Eintrag ist noch verborgen",
                D.IstVerborgen("f4e"), false)
            local wieder = Flut()
            wahr("4e die Einfärbung kommt nicht wieder",
                wieder ~= nil and wieder._gezeigt and true or false)
            mit = wieder or mit
        end
        if mit and DB then
            wahr("4e die Einfärbung wird nicht gezeigt", mit._gezeigt)
            pruefe("4e die Einfärbung nimmt nicht die Verlaufsdatei",
                mit._textur, DB.FlutDatei("verlauf"))
            -- DIE STAERKE IST DIE OPAZITAET -- im Alpha der Farbe,
            -- wie am echten Knopf (D.FlutFarben).
            local c = mit._vertex or {}
            Nahe("4e die Stärke kommt nicht als Alpha an", c[4], 0.70)
            -- UND DIE FARBE IST DIE DER GEZEIGTEN ART, nicht weiß:
            -- sonst saesse ein blauer Ring auf grauem Grund.
            local P4 = S.module and S.module.dispelprobe
            local a4 = P4 and P4.VorschauArt
                and P4.VorschauArt(V.Indikatoren(art)[1]) or nil
            if type(a4) == "string" and type(DB.FarbeVon) == "function" then
                local r4, g4, b4 = DB.FarbeVon(a4)
                wahr("4e die Einfärbung trägt nicht die Artfarbe",
                    type(r4) == "number"
                    and math.abs((c[1] or -9) - r4) < 0.01
                    and math.abs((c[2] or -9) - g4) < 0.01
                    and math.abs((c[3] or -9) - b4) < 0.01)
            end

            -- DIE SPIELART WIRKT. Ohne diese zwei Zeilen waere alles
            -- oben auch gruen, wenn die Auswahl nichts taete.
            V.Setzen(art, "f4e", "flutArt", "flach")
            D.VorschauBauen()
            local flach = Flut()
            pruefe("4e die flache Spielart kommt in der Vorschau nicht an",
                flach and flach._textur, DB.FlutDatei("flach"))
            wahr("4e Verlauf und Fläche sind dieselbe Datei",
                DB.FlutDatei("flach") ~= DB.FlutDatei("verlauf"))

            -- UND DIE STAERKE WIRKT. Eine feste 0.7 waere oben
            -- unbemerkt geblieben.
            V.Setzen(art, "f4e", "flutStaerke", 30)
            D.VorschauBauen()
            local schwach = Flut()
            Nahe("4e die Stärke lässt sich nicht ändern",
                schwach and schwach._vertex and schwach._vertex[4], 0.30)
        end
        -- 4e2 UND SIE LIEGT UEBER DEM HINTERGRUND (0.65.2)
        --
        -- Gemeldet: "wenn ich Flaeche auswaehle passiert auch
        -- nichts". Sie WAR da und war sichtbar -- 4e oben war gruen
        -- und hat den Fehler trotzdem durchgelassen. Sie lag nur
        -- unter allem: als Textur am flaeche-Rahmen (Ebene 1),
        -- waehrend jeder Indikator in einem EIGENEN Rahmen mit
        -- hoeherer Ebene haengt. Der Hintergrund-Indikator deckte sie
        -- zu.
        --
        -- "IST DA" UND "IST SICHTBAR" REICHEN ALSO NICHT. Was zaehlt,
        -- ist die Ebene -- und die wird hier gegen einen echten
        -- Hintergrund-Indikator gemessen, nicht gegen eine Zahl.
        if DB then
            V.Hinzufuegen(art, {art = "kasten", kennung = "h4e",
                quelle = "fest", anker = "TOPLEFT", x = 0, y = 0,
                breite = 0, hoehe = 0, ebene = "flaeche"})
            V.Setzen(art, "f4e", "flut", true)
            D.VorschauBauen()

            local fl = Flut()
            wahr("4e2 keine Einfärbung mit Hintergrund", fl ~= nil)
            if fl then
                local eltern = fl:GetParent()
                wahr("4e2 die Einfärbung hat kein Elternteil",
                    type(eltern) == "table")
                -- DER HINTERGRUND: sein Abbild ist eines der Teile.
                local hg = nil
                for _, t in ipairs(D.teile or {}) do
                    if t.kennung == "h4e" then hg = t break end
                end
                wahr("4e2 kein Abbild für den Hintergrund", hg ~= nil)
                if hg and type(eltern) == "table" then
                    -- "W" gibt es in dieser Datei nicht; die Ebenen
                    -- werden roh gelesen (die Attrappen liefern Zahlen).
                    local eF = eltern.GetFrameLevel
                        and eltern:GetFrameLevel() or nil
                    local hEltern = hg.region and hg.region:GetParent()
                    local eH = hEltern and hEltern.GetFrameLevel
                        and hEltern:GetFrameLevel() or nil
                    wahr("4e2 die Ebenen sind nicht zu lesen",
                        type(eF) == "number" and type(eH) == "number")
                    if type(eF) == "number" and type(eH) == "number" then
                        wahr("4e2 DIE EINFAERBUNG LIEGT UNTER DEM"
                            .. " HINTERGRUND (" .. eF .. " gegen "
                            .. eH .. ")", eF > eH)
                    end
                end
            end
            -- UND SIE LIEGT NICHT MEHR AUF DER VORSCHAUFLAECHE.
            --
            -- Eine Textur haengt an GENAU EINEM Rahmen; wer sie
            -- umhaengt, nimmt sie dem alten weg. Ohne diese Zeile
            -- waere 4d daneben falsch -- es zaehlte eine Textur, die
            -- dort gar nicht mehr liegt. Eine Gegenprobe auf die
            -- Attrappe lief STUMM, bis das hier stand.
            local nochDa = false
            for _, r in ipairs(f._regionen or {}) do
                if r == fl then nochDa = true break end
            end
            wahr("4e2 die Einfärbung liegt nach dem Umhängen noch"
                .. " auf der Vorschaufläche", not nochDa)

            V.Entfernen(art, "h4e")
        end

        -- 4e3 DIE REICHWEITE WIRKT AUCH IN DER VORSCHAU (0.65.2)
        --
        -- Am echten Knopf gehen die Texturkanten als texCoords in die
        -- Karte, in der Vorschau direkt an die Textur -- aber die
        -- ZAHL muss aus derselben Rechnung kommen (D.OberkanteFuer),
        -- sonst zeigt die Vorschau einen anderen Ausschnitt als das
        -- Spiel.
        if DB and type(DB.OberkanteFuer) == "function" then
            V.Setzen(art, "f4e", "flut", true)
            V.Setzen(art, "f4e", "flutArt", "verlauf")
            V.Setzen(art, "f4e", "flutHoehe", 0)
            D.VorschauBauen()
            local f0 = Flut()
            local t0 = f0 and f0._coord or nil
            wahr("4e3 die Vorschau setzt keine Texturkanten",
                type(t0) == "table")

            V.Setzen(art, "f4e", "flutHoehe", 60)
            D.VorschauBauen()
            local f6 = Flut()
            local t6 = f6 and f6._coord or nil
            if type(t0) == "table" and type(t6) == "table" then
                Nahe("4e3 die Reichweite kommt in der Vorschau nicht an",
                    t6[3], DB.OberkanteFuer(60))
                wahr("4e3 die Oberkante wandert nicht",
                    (t6[3] or 0) > (t0[3] or 0))
                -- UND DIE UNTERKANTE BLEIBT, wie in der Karte.
                Nahe("4e3 die Unterkante wandert mit", t6[4], 1)
            end

            -- BEI DER FLACHEN SPIELART WIRD ZURUECKGESETZT. Ein
            -- stehengebliebener Ausschnitt vom vorigen Mal waere an
            -- einer Datei, die ueberall gleich ist, nicht zu sehen --
            -- aber er bliebe liegen und faende sich beim naechsten
            -- Verlauf wieder.
            V.Setzen(art, "f4e", "flutArt", "flach")
            D.VorschauBauen()
            local ff = Flut()
            local tf = ff and ff._coord or nil
            if type(tf) == "table" then
                Nahe("4e3 die flache Spielart behält den Ausschnitt",
                    tf[3], 0)
            end
            V.Setzen(art, "f4e", "flutArt", "verlauf")
            V.Setzen(art, "f4e", "flutHoehe", 0)
        end

        V.Entfernen(art, "f4e")
        D.VorschauBauen()
    end

    -- UND DIE GEGENRICHTUNG: mit einem Indikator ist wieder etwas da.
    -- Ohne sie wäre die Zeile darüber auch grün, wenn die Vorschau
    -- überhaupt nichts mehr baute.
    V.Hinzufuegen(art, {art = "lebensbalken", kennung = "l4d",
        quelle = "lebensbalken", anker = "TOPLEFT", x = 0, y = 0,
        breite = 0, hoehe = 0, ebene = "flaeche"})
    D.VorschauBauen()
    pruefe("4d ein Lebensbalken gibt kein Abbild", #D.teile, 1)
    V.Entfernen(art, "l4d")

    -- Und zurück, in der urspruenglichen Reihenfolge.
    for _, e in ipairs(gesichert) do V.Hinzufuegen(art, e) end
    D.VorschauBauen()
    pruefe("4d die Vorlage kam nicht vollständig zurück",
        #D.teile, #gesichert)
    if gewaehltVorher and type(D.Waehlen) == "function" then
        D.Waehlen(gewaehltVorher)
    end
    pruefe("4d die Auswahl kam nicht zurück",
        D.Gewaehlt and D.Gewaehlt(), gewaehltVorher)
end

-------------------------------------------------
-- 5. Was nicht passt, ist weg -- und die Höhe stimmt
-------------------------------------------------
-- WAS DIE RECHTE SPALTE DARF -- und das ist seit 0.24.0 keine Zahl
-- mehr, sondern eine Messung.
--
-- Bis 0.23.0 stand hier NUTZBAR = 372, abgeschrieben aus 0.17.0. Als
-- die Lupenreihe in 0.23.0 dazukam, nahm sie 54 Einheiten weg; die
-- 372 blieben, jeder Lauf blieb grün -- und im Spiel lief die letzte
-- Zeile aus dem Fenster. Das war der Fehlerbericht, aus dem diese
-- Runde entstanden ist.
--
-- D.NutzHoehe() kommt aus zwei Messungen: der Kopfzeile der Seite
-- samt ihrer Beschreibung (F.NutzHoehe) und dem Stapelmerker nach
-- KopfBauen. Wer eine Reihe hinzufuegt, sieht es hier sofort.
--
-- UND DIE SPALTE DARF SEITDEM DARUEBER HINAUS: sie liegt in einem
-- F.Rollfach. Gemessen wird darum nicht mehr "passt", sondern "wird
-- gemeldet, und wenn es zu hoch ist, rollt es auch" -- die Grenze
-- statt der Zugehoerigkeit.
local function Nutzbar() return D.NutzHoehe() end

-- Trägt dieser Katalogeintrag das Sperrzeichen? Über D.KatalogEintraege
-- und nicht über das gebaute Menü: im kargen Fall gibt es keines.
local function KatalogAus(name)
    for _, e in ipairs(D.KatalogEintraege()) do
        if e.wert == name then return e.aus == true end
    end
    return nil
end

local function KatalogAngeboten(name)
    for _, e in ipairs(D.KatalogEintraege()) do
        if e.wert == name then return true end
    end
    return false
end

-- Prueft die BREITE der rechten Spalte (0.47.1). Jedes sichtbare
-- Bedienelement muss innerhalb des SICHTFENSTERS des Rollfachs enden
-- -- nicht innerhalb der Spaltenbreite. Das Fenster ist um den
-- Rollbalken schmaler; wer mit der Spaltenbreite rechnet, schiebt den
-- zweiten Regler jeder Reihe unter den Balken und die Zahl dahinter
-- aus dem Fenster. Genau das war gemeldet: „das Interface ist rechts
-- abgeschnitten“.
--
-- GEMESSEN, NICHT GERECHNET -- und darum war dieser Fehler bis 0.47.1
-- unsichtbar: im ganzen Gerüst stand keine einzige Behauptung über
-- eine BREITE, nur über Höhen. Der Platz kommt hier aus
-- rechtsFach._sanaBreite (was das Fach selbst gemessen hat), der Ort
-- aus GetPoint des Elements, die Breite aus GetWidth. Keine Zahl aus
-- Oberflaeche/Designer.lua steht in dieser Prüfung; hätte eine hier
-- gestanden, wäre sie mit dem Fehler mitgewandert.
local function BreitePruefen(wie)
    local fach = D.rechtsFach
    if type(fach) ~= "table" then return end
    local platz = tonumber(fach._sanaBreite)
    if not platz or platz <= 0 then
        melde(wie .. ": die rechte Spalte hat keine gemessene Breite")
        return
    end

    -- UND NIEMAND HAT SIE UEBERSCHRIEBEN. Das ist der zweite Riegel:
    -- die gemeldete Breite muss die sein, die das Fach selbst misst.
    -- Der Designer setzte sie bis 0.47.1 nach dem Anlegen auf die
    -- SPALTENbreite zurück -- die Prüfung oben verglich danach
    -- gegen 444 statt gegen die 424, die das Fenster wirklich hat,
    -- und blieb grün, während das Bild rechts abgeschnitten war.
    local gemessen = tonumber(fach.GetWidth and fach:GetWidth())
    if gemessen and math.abs(gemessen - platz) > 0.5 then
        melde(wie .. ": die gemeldete Inhaltsbreite " .. tostring(platz)
            .. " ist nicht die gemessene " .. tostring(gemessen)
            .. " -- sie wurde von aussen ueberschrieben")
    end
    local weitester, gesehen = -1, 0
    for _, r in ipairs(D.reihen) do
        for _, seite in ipairs({"links", "rechts"}) do
            local w = r[seite]
            if w and w.IsShown and w:IsShown() then
                gesehen = gesehen + 1
                local _, _, _, x = w:GetPoint(1)
                x = tonumber(x) or 0
                local b = tonumber(w.GetWidth and w:GetWidth()) or 0
                -- UND NICHT BUENDIG AN DER KANTE (0.49.1): ein
                -- Baustein, der genau auf der Schnittkante endet,
                -- klebt am Rollbalken -- F.Regler setzt seine Zahl
                -- rechtsbündig an den rechten Rand, und die stand
                -- damit auf der Kante. Gemessen wird, DASS ein Spalt
                -- da ist, nicht wie breit er ist: eine Zahl hier
                -- wäre dieselbe Abschrift, die schon einmal mit dem
                -- Fehler mitgewandert ist.
                if weitester < x + b then weitester = x + b end
                if x + b > platz + 0.5 then
                    melde(wie .. ": Reihe \"" .. tostring(r.name)
                        .. "\" (" .. seite .. ") reicht bis "
                        .. tostring(x + b) .. ", das Fenster ist nur "
                        .. tostring(platz) .. " breit")
                end
            end
        end
    end
    -- Ohne diese Zeile sagte der Spalt nichts, wenn gar kein Baustein
    -- sichtbar wäre.
    if gesehen > 0 and weitester >= platz - 0.5 then
        melde(wie .. ": der breiteste Baustein endet bei "
            .. tostring(weitester) .. " und damit auf der Schnittkante"
            .. " des Rollfachs (" .. tostring(platz) .. ")")
    end
end

-- Prueft die rechte Spalte: ihre Höhe wird an das Rollfach gemeldet,
-- und ueberschreitet sie die nutzbare Höhe, trägt das Fach wirklich
-- einen Rollbalken. Gibt die gemessene Höhe zurück. Die Breite wird
-- bei derselben Gelegenheit mitgemessen -- jeder Messpunkt im
-- Trockenlauf prüft damit beide Richtungen.
local function SpaltePruefen(wie, h)
    BreitePruefen(wie)
    local nutz = Nutzbar()
    local halter = D.rechtsHalter
    wahr(wie .. ": kein Rollfach um die rechte Spalte",
        type(halter) == "table" and type(halter.Nachmessen) == "function")
    if type(halter) ~= "table" or not halter.inhalt then return h end

    -- a) GEMELDET. Ohne das bliebe der Inhalt 1 hoch und alles unter
    -- der ersten Zeile wäre unerreichbar.
    local gemeldet = -(halter.inhalt._sanaY or 0)
    if math.abs(gemeldet - h) > 1e-6 then
        melde(wie .. ": die Spalte meldet ihre Höhe nicht ans Rollfach"
            .. " -> " .. tostring(gemeldet) .. ", erwartet " .. tostring(h))
    end

    -- b) UND ES IST WIRKLICH EIN ROLLFACH, wo der Client das
    -- Rollsystem hat.
    --
    -- DASS DER BALKEN AN DER GRENZE ERSCHEINT, steht NICHT hier,
    -- sondern in Pruefung/rollfach_dry.lua -- dort wird ein Fach mit
    -- GESETZTER Höhe Baustein für Baustein gefüllt und die Raste
    -- gemessen, an der er kommt. Hier wäre es nicht zu messen: der
    -- Halter dieser Spalte hängt an ZWEI gegenueberliegenden Ankern,
    -- und die Attrappe trägt dann die Vorgabehoehe (40) statt der
    -- Spaltenhoehe. Eine Behauptung auf diese 40 wäre eine
    -- Behauptung über die Attrappe und nicht über Sana.
    -- NICHT über K.rollfach: das beantwortet nur, ob der Client die
    -- FUNKTIONEN hat (ScrollUtil, CreateScrollBoxLinearView). Ob er
    -- auch die beiden VORLAGEN trägt, sieht erst der Versuch -- und
    -- KARG=1 nimmt genau die weg, während die Funktionen stehen
    -- bleiben. Mit K.rollfach allein war diese Behauptung im kargen
    -- Lauf falsch; das hat der erste Lauf gemeldet.
    if not KARG then
        wahr(wie .. ": die rechte Spalte rollt nicht, obwohl der Client"
            .. " Rollsystem und Vorlagen hat", halter.rollt == true)
    else
        -- UND DIE GEGENRICHTUNG: ohne Vorlagen fällt es zurück, und
        -- der Inhalt ist trotzdem da. Ohne diese Zeile wäre der karge
        -- Weg hier gar nicht gemessen.
        wahr(wie .. ": der karge Rückfall hat keinen Inhalt",
            halter.inhalt ~= nil)
    end
    return h, nutz
end
local REIHE_LUFT = 6

-- JE BELEGTER ZEILE EINMAL, seit 0.108.1: eine Reihe kann ihr Element
-- in den freien Platz der Reihe davor setzen ("anVorige") und kostet
-- dann keine Höhe. Gezählt wird darum nach der LAGE (dem y aus
-- GetPoint) und nicht nach der Reihe -- die Regel selbst steht hier
-- nicht noch einmal.
local function Hoehe()
    -- 0.157.2: über der ersten Reihe liegt D.OBEN_LUFT.
    local summe, gesehen = D.OBEN_LUFT, {}
    for _, r in ipairs(D.reihen) do
        for _, seite in ipairs({"links", "rechts"}) do
            local w = r[seite]
            if w and w:IsShown() then
                local _, _, _, _, y = w:GetPoint(1)
                y = tostring(y)
                if not gesehen[y] then
                    gesehen[y] = true
                    -- Über einer Abschnittsüberschrift liegt Luft
                    -- (0.129.0), außer ganz oben.
                    if r.kopf and summe > D.OBEN_LUFT then
                        summe = summe + D.KOPF_LUFT
                    end
                    summe = summe + r.hoehe + REIHE_LUFT
                end
            end
        end
    end
    return summe
end

-- Wo ein Element steht: x und y aus GetPoint.
local function Lage(w)
    if not (w and w:IsShown()) then return nil end
    local _, _, _, x, y = w:GetPoint(1)
    return tonumber(x) or 0, tonumber(y) or 0
end

-- Zu jedem Bedienelement den Namen, damit die Prüfung sagen kann,
-- WELCHES falsch steht. Die Reihenfolge ist die von RechtsBauen.
-- NACH REIHENNAMEN UND NICHT NACH NUMMER, seit 0.20.0. Bis 0.19.0
-- stand hier [11] = {"Farbe", "Klassenfarbe"} -- und als die fuenfte
-- Art eine Reihe EINFUEGTE, prueften alle Zeilen dahinter etwas
-- anderes als das Gemeinte. Oberflaeche/Designer.lua gibt darum jeder
-- Reihe einen Namen und D.ReiheMit() heraus.
local NAMEN = {
    ["hinweis"] = {"Hinweis", nil},
    -- Der feste Text sitzt seit 0.9.4 rechts neben der Überschrift,
    -- und die Schriftwahl teilt ihre Reihe mit dem Größenregler.
    -- Grund: F.Regler ist 46 hoch, und eine eigene Reihe dafür hätte
    -- den Fall "Text" über die 372 gebracht.
    --
    -- SEIT 0.77.0 STEHT DORT "INDIKATOR AN" -- der Haken, den jede
    -- Art hat, an dem Platz, den jede Art hat. Der feste Text hat
    -- eine eigene Reihe ("text") und teilt sie mit der Ausrichtung.
    ["inhalt"] = {"Überschrift Was wird gezeigt", "Indikator an"},
    ["text"] = {"Text", "Ausrichtung"},
    ["art"] = {"Art", "Inhalt"},
    -- Die Laschen der fuenften Art. Sie stehen direkt unter
    -- "Art | Inhalt" und sind für die vier alten Arten WEG.
    ["laschen"] = {"Laschen", nil},
    ["schrift"] = {"Schrift", "Schriftgröße"},
    ["textur"] = {"Texturpfad", nil},
    ["wo"] = {"Überschrift Wo", nil},
    ["punkt"] = {"Punkt", "Ebene"},
    ["versatz"] = {"Versatz waagerecht", "Versatz senkrecht"},
    ["masse"] = {"Breite", "Höhe"},
    -- EIN REGLER STATT ZWEI, für die Art "symbol" (0.48.0). Die
    -- Reihe schließt "masse" aus und umgekehrt -- beide messen
    -- dasselbe Feldpaar, und dass genau EINE von ihnen steht, ist
    -- die Behauptung in Abschnitt 5 und 17.
    ["groesse"] = {"Größe", nil},
    ["aussehen"] = {"Überschrift Aussehen", nil},
    -- Senkrecht (0.94.0): ein Feld, zwei Beschriftungen je nach Art.
    ["senkrecht"] = {"Senkrecht stapeln", "Senkrecht füllen"},
    ["farbe"] = {"Farbe", "Klassenfarbe"},
    -- Die Reaktionsfarbe (0.46.0) sitzt allein in ihrer Reihe, unter
    -- Farbe und Klassenfarbe.
    ["reaktion"] = {"Reaktionsfarbe (NPC)", nil},
    -- Und der Satz darunter, seit 0.55.0: WARUM man die
    -- Reaktionsfarbe setzt (ein Gruppenziel ist meistens ein NPC und
    -- hat keine Klasse) und WAS man dann sieht. Er gilt für genau
    -- dieselben Arten wie die zwei Haken darüber -- ein Satz, der
    -- ohne sein Bedienelement stehenbleibt, erklärt nichts.
    -- Der Satz, der beim Portrait sagt, wofuer Farbe und
    -- Texturpfad dort gelten (0.49.1): für das Rueckfallbild.
    ["pFarbhinweis"] = {"Hinweis Rückfallbild", nil},
    -- Die vier Reihen des Portraits (0.47.0). Sie hängen an der
    -- QUELLE, nicht an der Art.
    ["pKopf"] = {"Überschrift Portrait", nil},
    ["pForm"] = {"Form", "Rundung"},
    ["pZoom"] = {"Zoom", nil},
    ["pGrau"] = {"Grau wenn tot", "Grau wenn offline"},
    -- Nur links belegt: der Haken gilt allein fuer Text (0.72.0).
    ["einkuerzen"] = {"Einkürzen"},
    -- Die zwoelf Reihen der fuenften Art.
    ["aurenMasse"] = {"Symbolgröße", "Abstand"},
    -- 0.166.0: Füllrichtung und Umbruch.
    ["aurenFluss"] = {"Füllrichtung", "Umbruch nach (0 = Rand)"},
    -- 0.168.0: eigene Schriftfarbe je Klasse.
    ["klassenFarben"] = {"Schriftfarbe je Klasse", "Farbe dieser Klasse"},
    ["klassenFarbenWeg"] = {"Eigene Farbe dieser Klasse entfernen"},
    -- 0.115.0: Fläche, Verlauf oder Form statt des Zaubersymbols.
    ["aurenBild"] = {"Darstellung", "Farbe der Darstellung"},
    -- 0.116.0: je Zauber eine eigene Darstellung.
    -- 0.167.0: der Ablauf -- Überschrift, 1 wählen, 2 gestalten, Stand.
    ["aurenUnterKopf"] = {"Aussehen je Zauber"},
    ["aurenUnterZiel"] = {"1  Zauber wählen", "Nur Zauber meiner Klasse"},
    ["aurenBildFuer"] = {"2  Aussehen für: Übrige Buffs", "Diesen Zauber entfernen"},
    ["aurenUnterStand"] = {"Noch kein Zauber eingerichtet."},
    -- 0.120.0: die Dauer am Statustext. Fünf Hinweiszeilen sind dafür
    -- weg (reaktion, leben, heil, aurenBild, aurenKennungen): was sie
    -- sagten, steht im Info-Symbol des Feldes daneben.
    ["zustandDauer"] = {"Dauer zeigen", nil},
    -- 0.116.1: Suche und Klassenfilter, je Lasche einmal.
    ["aurenUnterSuche"] = {"Buff suchen", "Übrige Buffs zeigen"},
    ["aurenNamenSuche"] = {"Buff suchen (Filter)", "Nur Zauber meiner Klasse (Filter)"},
    ["aurenFilterKopf"] = {"Überschrift Filter", nil},
    ["aurenGrenzen"] = {"Nur eigene", "Höchstzahl"},
    ["aurenDauer"] = {"Nur Dauerbuffs", nil},
    ["aurenKennungen"] = {"Kennungen", nil},
    -- Der Satz, der sagt, wofuer das Kennungsfeld gut ist (0.51.0):
    -- Dauerbuffs sortieren hinten, dafür ein eigener Indikator.
    -- Die Blockliste (0.102.0): ausblenden und wieder zeigen.
    ["aurenBlocken"] = {"Buff ausblenden", nil},
    ["aurenFreigeben"] = {"Buff wieder zeigen", nil},
    -- Ausnahmen von "nur eigene" (0.103.0).
    ["aurenFremdDazu"] = {"Buff auch von anderen", nil},
    ["aurenFremdWeg"] = {"Buff nur von mir", nil},
    ["aurenAusKennungen"] = {"Kennungen aus", nil},
    ["aurenEntfern1"] = {"Magie", "Fluch"},
    ["aurenEntfern2"] = {"Krankheit", "Gift"},
    ["aurenEntfern3"] = {"Blutung", "Raserei"},
    -- Die Flut (0.40.0): Haken und Staerkeregler in einer Reihe.
    -- 0.66.0: die Aggroanimation am Eintrag -- Art, Tempo, Gleichtakt.
    ["aggroEffekt"] = {"Animation", "Tempo (%)"},
    ["aggroGleichtakt"] = {"Im Gleichtakt"},
    ["warnSchwelle"] = {"Warnt unter (%)"},
    ["ampelGruen"] = {"Grün ab (% Mana)"},
    ["ampelGelb"] = {"Gelb ab (% Mana)"},
    -- 0.75.1: das Zzz der Quelle "erholt", bewegt oder stehend.
    ["erholtBewegt"] = {"Zzz animiert"},
    -- 0.67.0: die Bedrohungsstufe je Eintrag statt je Rahmen.
    ["aggroStufe"] = {"Färbt ab Stufe", "Statusfarbe"},
    ["aggroStufeHinweis"] = {"Hinweis Aggrostufe"},
    ["aurenFlut"] = {"Unitframe einfärben", "Stärke"},
    ["aurenBlinken"] = {"Symbol blinkt"},
    ["aurenBlinkMasse"] = {"Blinkdauer", "Blinktiefe"},
    -- 0.65.0: die Spielart der Einfaerbung (Verlauf oder Flaeche) und
    -- der Durchschalter fuer die Art, die die Vorschau zeigt.
    ["aurenFlutArt"] = {"Einfärbung", "Reichweite"},
    -- Die Beschriftung des Durchschalters ist eine FUNKTION und nennt
    -- die gezeigte Art ("Zeigt: Magic"). Darum steht hier der feste
    -- Anfang und nicht der ganze Text -- sonst muesste diese Zeile bei
    -- jedem Artwechsel mitwandern.
    ["aurenVorschauArt"] = {"Zeigt:"},
    -- Die zwei Reihen der Dispelprobe (0.39.0). Der Knopf trägt eine
    -- Beschriftung, die sich mit dem Zustand ändert -- geprüft wird
    -- der RUHEZUSTAND, denn die Probe läuft beim Aufbau nicht.
    ["aurenDispelProbe"] = {"Probe auf dem Rahmen", nil},
    ["aurenDispelFarbhinweis"] = {"Hinweis Artfarbe", nil},
    ["aurenZeitKopf"] = {"Überschrift Zeit", nil},
    ["aurenZeit"] = {"Laufzeit", "Stapelzahl"},
    ["aurenWischer"] = {"Cooldownwischer", "Laufzeit-Balken"},
    -- Die vier Reihen der sechsten Art (0.43.0). "Wirken" ist das
    -- Feld "farbe" -- derselbe Wähler wie oben in "farbe", nur
    -- anders beschriftet, weil er beim Balken etwas anderes bedeutet.
    -- Die vier Reihen der Flaeche (0.63.0). "Farbe des Randes" und
    -- "Staerke des Schattens" heissen so und nicht "Randfarbe" und
    -- "Staerke": Sichtbar() legt eine FLACHE Karte nach Beschriftung,
    -- zwei Reihen mit demselben Text verdeckten einander.
    ["flaecheKopf"]     = {"Überschrift Fläche", nil},
    ["flaecheArt"]      = {"Rand", "Art des Randes"},
    ["flaecheRadius"]   = {"Eckradius", nil},
    ["flaecheRand"]     = {"Dicke des Randes", "Farbe des Randes"},
    ["flaecheSchatten"] = {"Schatten", "Stärke des Schattens"},
    ["balkenKopf"] = {"Überschrift Balken", nil},
    ["balkenFarben1"] = {"Wirken", "Kanalisieren"},
    ["balkenFarben2"] = {"Nicht unterbrechbar", "Schriftfarbe"},
    ["balkenHaken"] = {"Laufzeit zeigen", "Unterbrechbarkeit zeigen"},
    -- Die sechs Reihen der siebten Art (0.44.0). "Eigene Heilung" ist
    -- das Feld "farbe" -- derselbe Wähler wie oben in "farbe", nur
    -- anders beschriftet.
    ["heilKopf"] = {"Überschrift Heilvorschau", nil},
    ["heilFarben1"] = {"Eigene Heilung", "Fremde Heilung"},
    ["heilFarben2"] = {"Schild", "Heilabsorption"},
    ["heilHaken1"] = {"Eigene getrennt färben", "Schild zeigen"},
    ["heilHaken2"] = {"Heilabsorption zeigen", "Klassenfarbe (nur Heilung)"},
    ["heilDeckkraft"] = {"Deckkraft (alle vier)", nil},
    -- Die drei Reihen der achten und neunten Art (0.53.0). Zwei
    -- gelten BEIDEN Ressourcenarten (Überschrift und Hinweis), die
    -- dritte nur den Punkten -- und genau darin unterscheiden sich
    -- die zwei Arten in der rechten Spalte.
    ["ressKopf"] = {"Überschrift Ressourcen", nil},
    ["ressHinweis"] = {"Hinweis Ressourcen", nil},
    -- Die eigene Farbe des Balkens (0.108.0).
    ["ressFarbe"] = {"Eigene Balkenfarbe", "Balkenfarbe"},
    -- Der Zierrahmen (0.109.0).
    ["zier"] = {"Zierrahmen", "Rahmendicke"},
    -- Der Akzentrand (0.110.0).
    ["akzent"] = {"Akzentrand", "Art des Akzentrands"},
    ["akzentLinie"] = {"Dicke des Akzentrands", "Farbe des Akzentrands"},
    ["punkteAbstand"] = {"Abstand der Punkte", nil},
    -- Rund und eigene Farbe der Punkte (0.92.0).
    ["punkteForm"] = {"Runde Punkte", nil},
    ["punkteFarbe"] = {"Eigene Punktfarbe", "Punktfarbe"},
    ["punktMasse"] = {"Breite eines Punktes", "Höhe eines Punktes"},
    ["punkteHinweis"] = {"Hinweis Punkte", nil},
    -- Die sechs Reihen der zehnten Art (0.54.0). Der Lebensbalken war
    -- bis 0.53.0 ein fester Teil des Knopfes; seine acht
    -- Einstellungen standen auf der Seite "Aussehen".
    --
    -- SEIT 0.55.0 HAT "lebenHaken" KEINEN LINKEN PLATZ MEHR. Dort
    -- stand ein ZWEITER Klassenfarbhaken auf demselben Feld
    -- "klassenfarbe"; seit die geteilte Reihe "farbe" auch für die
    -- vier Balkenarten gilt, wäre er eine Doppelung (Regel 11), und
    -- der Designer hat ihn entfernt. Damit entfällt auch die
    -- Hilfsbeschriftung "Klassenfarbe (Lebensbalken)", die es nur
    -- gab, weil Sichtbar() eine FLACHE Karte nach Beschriftung legt
    -- und zwei Reihen mit demselben sichtbaren Text "Klassenfarbe"
    -- einander überschrieben hätten. Es gibt nur noch EINEN Haken,
    -- also nur noch EINEN Namen -- und die Kollisionsprobe unter
    -- dieser Tabelle hält das fest.
    ["lebenKopf"] = {"Überschrift Lebensbalken", nil},
    ["lebenFarben"] = {"Eigene Farbe", "Verlust"},
    ["lebenHaken"] = {nil, "Farbverlauf"},
    ["lebenSkala"] = {"Bereich von UnitHealthPercent", nil},
    ["lebenGlanz"] = {"Glanzkante", "Stärke der Glanzkante"},
    -- Und die eine neue Reihe der siebten Art (0.54.0): auf WELCHEM
    -- Lebensbalken die Heilvorschau sitzt. Sie ist erst nötig,
    -- seit es mehr als einen geben kann.
    ["heilBalken"] = {"Auf welchem Balken", nil},
}
pruefe("5 Zahl der Reihen", #D.reihen, 96)  -- 96 seit 0.168.25: "aurenBlinkMasse"; 95 seit 0.168.23: "aurenBlinken"; 94 seit 0.168.3: "aurenRandfarbe" weg (wirkte nie); 95 seit 0.168.0: Schriftfarbe je Klasse (zwei Reihen); 93 seit 0.167.0: Ablauf "Aussehen je Zauber" (drei Reihen dazu, "aurenUnterDazu" weg); 91 seit 0.166.0: "aurenFluss"; 90 seit 0.143.1: zwei Grenzen der Manaampel;  -- 88 seit 0.124.1: "flaecheArt"; 87 seit 0.123.0: "warnSchwelle"; 86 seit 0.120.0: fünf Hinweiszeilen weg, "zustandDauer" dazu  -- 80 seit 0.103.0: Ausnahmen von "nur eigene"

-- UND KEINE ZWEI REIHEN TRAGEN DIESELBE BESCHRIFTUNG (0.55.0).
--
-- Sichtbar() legt eine FLACHE Karte nach Beschriftung. Steht ein
-- Name zweimal in NAMEN, gewinnt die spätere Reihe, und jede
-- Behauptung über die frühere ist still falsch -- genau die Falle,
-- die bis 0.54.1 die Hilfsbeschriftung "Klassenfarbe
-- (Lebensbalken)" nötig machte. Jetzt gibt es den Haken nur noch
-- einmal; diese Probe ist der Riegel, der einen zweiten sofort
-- auffallen lässt, statt ihn stumm zu verdecken.
do
    local woher = {}
    for name, paar in pairs(NAMEN) do
        for platz = 1, 2 do
            local text = paar[platz]
            if text then
                if woher[text] then
                    melde("5 die Beschriftung \"" .. text
                        .. "\" steht zweimal in NAMEN: \""
                        .. woher[text] .. "\" und \"" .. name .. "\"")
                end
                woher[text] = name
            end
        end
    end
end

-- UND JEDE REIHE HAT IHREN NAMEN: ohne diese Zeile wäre eine
-- umbenannte Reihe in NAMEN einfach nicht mehr gefunden, und jede
-- Behauptung darüber bliebe still richtig (nil == nil).
do
    local fehlt = 0
    for _, r in ipairs(D.reihen) do
        if NAMEN[r.name] == nil then
            melde("5 Reihe \"" .. tostring(r.name) .. "\" steht nicht in NAMEN")
            fehlt = fehlt + 1
        end
        if D.ReiheMit(r.name) ~= r then
            melde("5 D.ReiheMit findet \"" .. tostring(r.name) .. "\" nicht")
        end
    end
    pruefe("5 Reihen ohne Namen", fehlt, 0)
end

-- UND DIE REIHE "lebenHaken" HAT KEINEN LINKEN PLATZ MEHR (0.55.0)
--
-- Dort stand bis 0.54.1 ein ZWEITER Klassenfarbhaken, auf demselben
-- Feld "klassenfarbe" wie der in der geteilten Reihe "farbe". Seit
-- die Reihe "farbe" auch den vier Balkenarten gilt, wäre er eine
-- Doppelung: zwei Haken auf einem Feld sind zwei Stände derselben
-- Sache (Regel 11) -- wer den einen setzt, sieht den anderen nicht
-- mitgehen, bis die Seite neu umlegt.
--
-- GEMESSEN AM BEDIENELEMENT UND NICHT AN DER BESCHRIFTUNG: Sichtbar()
-- legt seine Karte nach NAMEN, und ein Haken, der dort keinen Namen
-- mehr hat, ist für jede Behauptung über die Karte UNSICHTBAR -- ein
-- zurueckgekehrter zweiter Haken fiele also keiner Zeile in
-- Abschnitt 5 auf. Diese drei Zeilen sind die einzige Stelle, die
-- ihn bemerkt.
do
    local r = D.ReiheMit("lebenHaken")
    wahr("5 die Reihe lebenHaken fehlt", r ~= nil)
    pruefe("5 DER ZWEITE KLASSENFARBHAKEN STEHT WIEDER IN lebenHaken",
        r and r.links, nil)
    -- UND DER FARBVERLAUF STEHT NOCH DA, und zwar RECHTS. Ohne diese
    -- Zeile wäre die Zeile darüber auch grün, wenn die ganze
    -- Reihe leer wäre -- und dann hätte der Lebensbalken keinen
    -- Verlaufshaken mehr.
    wahr("5 der Farbverlauf steht nicht rechts in lebenHaken",
        r and r.rechts ~= nil)
    -- GEGENPROBE AM NACHBARN: die Reihe "farbe" trägt den Haken
    -- RECHTS. Ohne sie wäre "links ist leer" auch grün, wenn es
    -- den Haken gar nicht mehr gäbe.
    local f = D.ReiheMit("farbe")
    wahr("5 die Reihe farbe fehlt", f ~= nil)
    wahr("5 die Reihe farbe trägt den Klassenfarbhaken nicht",
        f and f.rechts ~= nil)
end

-- KEIN LOCH LINKS, UND DIE FARBEN STEHEN BEIEINANDER (0.108.1).
-- Aufgerufen nach D.Waehlen, je Art einmal.
local function LagePruefen(art)
    -- 1. Kein Element steht allein rechts.
    for _, r in ipairs(D.reihen) do
        local lx = Lage(r.links)
        local rx, ry = Lage(r.rechts)
        if rx and not lx and rx ~= 0 then
            -- ausser es sitzt neben einem anderen (anVorige der
            -- Nachbarreihe steht dann links daneben) -- das gibt es
            -- für rechte Elemente nicht, also ist es ein Loch.
            melde("5 " .. art .. ": \"" .. tostring(r.name)
                .. "\" steht allein rechts (x " .. tostring(rx) .. ")")
        end
    end
    -- 2. Klassen- und Reaktionsfarbe teilen eine Zeile, wenn die Farbe
    --    davor fehlt; sonst steht die Reaktionsfarbe links darunter.
    local f, re = D.ReiheMit("farbe"), D.ReiheMit("reaktion")
    local fx, fy = Lage(f.links)
    local kx, ky = Lage(f.rechts)
    local ax, ay = Lage(re.links)
    if ax then
        if kx and not fx then
            pruefe("5 " .. art .. ": die Klassenfarbe steht nicht links", kx, 0)
            wahr("5 " .. art .. ": die Reaktionsfarbe steht nicht rechts daneben",
                ax > 0 and ay == ky)
        else
            wahr("5 " .. art .. ": die Reaktionsfarbe steht nicht links darunter",
                ax == 0 and fy and ay < fy)
        end
    end
end

local function Sichtbar()
    local karte = {}
    for _, r in ipairs(D.reihen) do
        local n = NAMEN[r.name] or {}
        if n[1] then karte[n[1]] = (r.links and r.links:IsShown()) and true or false end
        if n[2] then karte[n[2]] = (r.rechts and r.rechts:IsShown()) and true or false end
    end
    return karte
end

-- UND DIE QUELLE MIT, seit 0.49.1. Zwei Reihen hängen nicht mehr
-- allein an der Art: der Klassenfarbhaken und die Reaktionsfarbe
-- gelten nur, wo der Eintrag sie überhaupt annimmt -- also nicht bei
-- einer Quelle mit eigenem Modul (I.NimmtEinheitenfarbe). Ohne diese
-- Zeile misst der Abschnitt mit der Quelle, die der Eintrag zufällig
-- gerade trägt; sie war "aurenEntfernbar", während der Kommentar
-- weiter unten "die Quelle bleibt fest" behauptete. Genau so eine
-- stillschweigende Abhängigkeit soll hier nicht stehen.
local function Pruefe(art, soll)
    local kennung = D.Gewaehlt()
    pruefe("5 " .. art .. ": Quelle nicht gesetzt",
        V.Setzen("spieler", kennung, "quelle", "fest"), true)
    pruefe("5 " .. art .. ": Art nicht gesetzt",
        V.Setzen("spieler", kennung, "art", art), true)
    D.Auffrischen()
    D.Waehlen(kennung)
    LagePruefen(art)
    local ist = Sichtbar()
    for name, wert in pairs(soll) do
        pruefe("5 " .. art .. ": " .. name, ist[name], wert)
    end
    local h = Hoehe()
    SpaltePruefen("5 " .. art, h)
    print(string.format("   %-8s rechte Spalte %3d von %d Charaktere",
        art, h, Nutzbar()))
    return ist
end

-- 5z DER ZZZ-HAKEN GILT NUR BEI "erholt" ALS SYMBOL (0.75.1)
--
-- Zwei Bedingungen, also drei Fälle am selben Eintrag: die Quelle
-- ohne die Art, die Art ohne die Quelle, beides. Eine Gegenprobe,
-- die die Bedingung auf "immer" oder "nie" stellte, lief ohne diesen
-- Abschnitt STUMM.
do
    local kennung = D.Gewaehlt()
    local function Stand(art, quelle)
        pruefe("5z Art nicht auf " .. art .. " zu setzen",
            V.Setzen("spieler", kennung, "art", art), true)
        pruefe("5z Quelle nicht auf " .. quelle .. " zu setzen",
            V.Setzen("spieler", kennung, "quelle", quelle), true)
        D.Auffrischen()
        D.Waehlen(kennung)
        return Sichtbar()["Zzz animiert"]
    end
    pruefe("5z der Zzz-Haken steht bei einem Kampfsymbol",
        Stand("symbol", "kampf"), false)
    pruefe("5z der Zzz-Haken steht bei Erholt als Text",
        Stand("text", "erholt"), false)
    pruefe("5z DER ZZZ-HAKEN FEHLT BEI ERHOLT ALS SYMBOL",
        Stand("symbol", "erholt"), true)
end

-- 5f DER RAND DER FLAECHE STEHT BEISAMMEN (0.124.1)
--
-- Gemeldet: "die Einstellungen für die Kopfleiste sind etwas unlogisch,
-- der Akzentrahmen scheint vererbt und die Schatteneinstellung ist zu
-- weit weg vom Akzentrahmen".
do
    local kennung = D.Gewaehlt()
    local function Stand(zier)
        V.Setzen("spieler", kennung, "quelle", "fest")
        pruefe("5f Art nicht auf kasten zu setzen",
            V.Setzen("spieler", kennung, "art", "kasten"), true)
        pruefe("5f randZier nicht zu setzen",
            V.Setzen("spieler", kennung, "randZier", zier), true)
        D.Auffrischen()
        D.Waehlen(kennung)
        return Sichtbar()
    end
    local linie = Stand("")
    pruefe("5f Rand", linie["Rand"], true)
    pruefe("5f Art des Randes", linie["Art des Randes"], true)
    pruefe("5f DER AKZENTRAHMEN STEHT NOCH UNTER AUSSEHEN", linie["Art des Akzentrands"], false)
    pruefe("5f Linie: Randdicke", linie["Dicke des Randes"], true)
    pruefe("5f Linie: Farbe des Randes", linie["Farbe des Randes"], true)
    pruefe("5f Schatten", linie["Schatten"], true)
    pruefe("5f Stärke des Schattens", linie["Stärke des Schattens"], true)
    pruefe("5f Eckradius", linie["Eckradius"], true)
    local band = Stand("Eisen")
    pruefe("5f Band: Art des Randes", band["Art des Randes"], true)
    pruefe("5f Band: die Randdicke steht noch da", band["Dicke des Randes"], false)
    pruefe("5f Band: die Farbe des Randes steht noch da", band["Farbe des Randes"], false)
    pruefe("5f Band: Schatten", band["Schatten"], true)
    -- Die Reihenfolge: Art, Linie, Schatten, Radius -- und der Schatten
    -- folgt beim Band DIREKT auf die Art des Randes.
    local platz, yv = {}, {}
    for i, r in ipairs(D.reihen) do platz[r.name] = i end
    wahr("5f Reihenfolge der Flächenreihen",
        platz["flaecheKopf"] < platz["flaecheArt"]
        and platz["flaecheArt"] < platz["flaecheRand"]
        and platz["flaecheRand"] < platz["flaecheSchatten"]
        and platz["flaecheSchatten"] < platz["flaecheRadius"])
    local zwischen = 0
    for i = platz["flaecheArt"] + 1, platz["flaecheSchatten"] - 1 do
        local r = D.reihen[i]
        if (r.links and r.links:IsShown()) or (r.rechts and r.rechts:IsShown()) then
            zwischen = zwischen + 1
        end
    end
    pruefe("5f sichtbare Reihen zwischen Art des Randes und Schatten", zwischen, 0)
    -- An einer Leiste bleibt der Akzentrahmen, wo er war.
    V.Setzen("spieler", kennung, "randZier", "")
    V.Setzen("spieler", kennung, "art", "lebensbalken")
    D.Auffrischen()
    D.Waehlen(kennung)
    local leiste = Sichtbar()
    pruefe("5f Leiste: Akzentrahmen", leiste["Art des Akzentrands"], true)
    pruefe("5f Leiste: Art des Randes", leiste["Art des Randes"], false)
    -- Mit einem Band keine Linie darunter.
    local f = assert(io.open(WURZEL .. "/Rahmen/Indikator.lua", "rb"))
    local d = f:read("*a"); f:close()
    wahr("5f die Linie wird unter einem Band weiter gezeichnet",
        d:find("if eintrag.randAn == true and not band then", 1, true) ~= nil)
end

-- 5a DIE AGGROANIMATION GILT NUR BEI DER QUELLE "aggro" (0.66.0)
--
-- Eine Animation an einem Namenstext waere eine Einstellung, die
-- nichts tut. Gemessen wird an DEMSELBEN Eintrag, nur mit
-- gewechselter Quelle -- eine Gegenprobe, die die Bedingung
-- wegnahm, lief sonst STUMM.
do
    local kennung = D.Gewaehlt()
    pruefe("5a Art nicht auf kasten zu setzen",
        V.Setzen("spieler", kennung, "art", "kasten"), true)

    pruefe("5a Quelle nicht auf fest zu setzen",
        V.Setzen("spieler", kennung, "quelle", "fest"), true)
    D.Auffrischen()
    D.Waehlen(kennung)
    local ohne = Sichtbar()
    pruefe("5a die Animation steht auch ohne Aggroquelle da",
        ohne["Animation"], false)
    pruefe("5a das Tempo steht auch ohne Aggroquelle da",
        ohne["Tempo (%)"], false)
    pruefe("5a der Gleichtakt steht auch ohne Aggroquelle da",
        ohne["Im Gleichtakt"], false)
    pruefe("5a die Stufe steht auch ohne Aggroquelle da",
        ohne["Färbt ab Stufe"], false)
    pruefe("5a die Statusfarbe steht auch ohne Aggroquelle da",
        ohne["Statusfarbe"], false)

    pruefe("5a Quelle nicht auf aggro zu setzen",
        V.Setzen("spieler", kennung, "quelle", "aggro"), true)
    D.Auffrischen()
    D.Waehlen(kennung)
    local mit = Sichtbar()
    pruefe("5a DIE ANIMATION FEHLT BEI DER AGGROQUELLE",
        mit["Animation"], true)
    pruefe("5a DAS TEMPO FEHLT BEI DER AGGROQUELLE",
        mit["Tempo (%)"], true)
    pruefe("5a DER GLEICHTAKT FEHLT BEI DER AGGROQUELLE",
        mit["Im Gleichtakt"], true)
    pruefe("5a DIE STUFE FEHLT BEI DER AGGROQUELLE",
        mit["Färbt ab Stufe"], true)
    pruefe("5a DIE STATUSFARBE FEHLT BEI DER AGGROQUELLE",
        mit["Statusfarbe"], true)

    -- Und zurueck, damit die Abschnitte darunter einen Eintrag
    -- vorfinden, wie sie ihn erwarten.
    V.Setzen("spieler", kennung, "quelle", "fest")
    D.Auffrischen()
    D.Waehlen(kennung)
end

Pruefe("text", {["Hinweis"] = false, ["Art"] = true, ["Inhalt"] = true,
    ["Text"] = true, ["Schrift"] = true, ["Schriftgröße"] = true,
    ["Texturpfad"] = false,
    -- DIE LASCHEN SIND BEI DEN VIER ALTEN ARTEN WEG, und darum bleiben
    -- ihre gemessenen Höhen auf den Punkt gleich.
    ["Laschen"] = false, ["Symbolgröße"] = false, ["Laufzeit"] = false,
    ["Magie"] = false,
    -- Die zwei Reihen der Dispelprobe (0.39.0) gehören zur fuenften
    -- Art wie die Entfernarten selbst.
    ["Probe auf dem Rahmen"] = false, ["Hinweis Artfarbe"] = false,
    ["Unitframe einfärben"] = false, ["Stärke"] = false,
    ["Punkt"] = true, ["Ebene"] = true, ["Versatz waagerecht"] = true,
    ["Farbe"] = true, ["Klassenfarbe"] = true, ["Ausrichtung"] = true,
    ["Reaktionsfarbe (NPC)"] = true,
    -- Ein Textindikator ist kein Portrait: die vier Reihen aus
    -- 0.47.0 sind weg. Ohne diese Zeilen wäre jede Behauptung
    -- darüber auch wahr, wenn sie IMMER staenden.
    ["Überschrift Portrait"] = false, ["Form"] = false,
    ["Rundung"] = false, ["Zoom"] = false,
    ["Grau wenn tot"] = false, ["Grau wenn offline"] = false,
    -- Ein Text hat ZWEI Achsen: Breite und Höhe, kein Größenregler.
    ["Breite"] = true, ["Höhe"] = true, ["Größe"] = false,
    ["Indikator an"] = true})

-- Die Schriftgröße gilt nur für Text: ein Symbol, eine Fläche und ein
-- Rahmen tragen keine Schrift, und ein Regler, der nichts tut, ist
-- schlimmer als keiner.
Pruefe("symbol", {["Text"] = false, ["Schrift"] = false,
    ["Schriftgröße"] = false, ["Laschen"] = false,
    ["Symbolgröße"] = false, ["Laufzeit"] = false,
    ["Texturpfad"] = true, ["Ausrichtung"] = false,
    ["Klassenfarbe"] = true, ["Reaktionsfarbe (NPC)"] = true,
    -- EIN SYMBOL IST NOCH KEIN PORTRAIT. Pruefe() setzt die Quelle
    -- auf "fest" -- und dann gilt keine der vier Portraitreihen. Das ist der Fall, der still
    -- schiefgehen könnte: wer nach der ART fragte statt nach der
    -- QUELLE, zeigte sie jedem Symbol.
    ["Überschrift Portrait"] = false, ["Form"] = false,
    ["Rundung"] = false, ["Zoom"] = false,
    ["Grau wenn tot"] = false, ["Grau wenn offline"] = false,
    -- UND HIER STEHT EIN REGLER STATT ZWEIEN (0.48.0). Ein Symbol ist
    -- quadratisch; Breite und Höhe sind weg, "Größe" ist da. Beide
    -- Richtungen stehen hier, weil ein Prädikat, das nur die eine
    -- Seite trifft, drei Regler auf dasselbe Feldpaar zeigte.
    ["Breite"] = false, ["Höhe"] = false, ["Größe"] = true,
    ["Indikator an"] = true})

-- UND JETZT DAS PORTRAIT SELBST (0.49.1), die Gegenrichtung zu den
-- zwei Zeilen darüber.
--
-- GEMELDET MIT BILDSCHIRMFOTO: beim Portrait standen „Klassenfarbe“
-- und „Reaktionsfarbe (NPC)“ in den Eigenschaften -- zwei Haken, die
-- dort nachweislich nichts tun: I.Fuellen reicht einen Eintrag mit
-- angemeldeter Quelle sofort an sein Modul weiter und steigt vor dem
-- Farbblock aus.
--
-- DREI BEHAUPTUNGEN IN EINEM BLOCK, und alle drei werden gebraucht:
-- dass die Portraitreihen DA sind (sonst sagte der Rest nichts über
-- ein Portrait), dass die beiden Haken WEG sind, und dass „Farbe“
-- BLEIBT -- sie färbt beim Portrait das Rueckfallbild
-- (Module/Portrait.RueckfallSetzen liest eintrag.farbe).
do
    local P = S.module and S.module.portrait
    local quelle = type(P) == "table" and P.EINHEIT or nil
    wahr("5 die Portraitquelle ist nicht zu holen"
        .. " -- dann sagt dieser Block nichts", type(quelle) == "string")
    if type(quelle) == "string" then
        local kennung = D.Gewaehlt()
        pruefe("5 portrait: Art nicht gesetzt",
            V.Setzen("spieler", kennung, "art", "symbol"), true)
        pruefe("5 portrait: Quelle nicht gesetzt",
            V.Setzen("spieler", kennung, "quelle", quelle), true)
        D.Auffrischen()
        D.Waehlen(kennung)
        local ist = Sichtbar()
        pruefe("5 portrait: die Portraitreihen fehlen",
            ist["Überschrift Portrait"], true)
        pruefe("5 portrait: die Form fehlt", ist["Form"], true)
        pruefe("5 portrait: der Klassenfarbhaken steht noch da",
            ist["Klassenfarbe"], false)
        pruefe("5 portrait: die Reaktionsfarbe steht noch da",
            ist["Reaktionsfarbe (NPC)"], false)
        pruefe("5 portrait: die Farbe ist mit weggefallen",
            ist["Farbe"], true)
        pruefe("5 portrait: der Satz zum Rueckfallbild fehlt",
            ist["Hinweis Rückfallbild"], true)
        -- UND ZURUECK: mit einer Quelle ohne eigenes Modul sind beide
        -- wieder da. Ohne diese zwei Zeilen wäre „immer weglassen“
        -- genauso grün.
        V.Setzen("spieler", kennung, "quelle", "fest")
        D.Auffrischen()
        D.Waehlen(kennung)
        local zurueck = Sichtbar()
        pruefe("5 fest: der Klassenfarbhaken kommt nicht zurück",
            zurueck["Klassenfarbe"], true)
        pruefe("5 fest: die Reaktionsfarbe kommt nicht zurück",
            zurueck["Reaktionsfarbe (NPC)"], true)
        -- UND DER SATZ IST WEG: er gilt dem Rueckfallbild eines
        -- Portraits und sonst nichts.
        pruefe("5 fest: der Satz zum Rueckfallbild steht noch da",
            zurueck["Hinweis Rückfallbild"], false)
    end
end

Pruefe("kasten", {["Text"] = false, ["Schrift"] = false,
    ["Schriftgröße"] = false, ["Laschen"] = false,
    ["Symbolgröße"] = false, ["Laufzeit"] = false,
    ["Texturpfad"] = false, ["Ausrichtung"] = false,
    ["Punkt"] = true, ["Farbe"] = true,
    -- Eine Fläche ist kein Quadrat: sie behält beide Achsen.
    ["Breite"] = true, ["Höhe"] = true, ["Größe"] = false,
    ["Reaktionsfarbe (NPC)"] = true})

Pruefe("rahmen", {["Text"] = false, ["Texturpfad"] = false,
    ["Schriftgröße"] = false, ["Laschen"] = false,
    ["Symbolgröße"] = false, ["Laufzeit"] = false,
    ["Ausrichtung"] = false, ["Indikator an"] = true,
    ["Breite"] = true, ["Höhe"] = true, ["Größe"] = false,
    ["Reaktionsfarbe (NPC)"] = true})

-- 5y. I.NimmtBalkenfarbe IST DIE EINE LISTE (0.55.0)
--
-- Die zwei Haken über dieser Zeile gelten zwei Sorten von Arten: den
-- vier ALTEN (I.Fuellen färbt sie selbst) und den vier BALKENarten
-- (sie stehen in NUR_VORSCHAU und holen die Felder in ihrem Modul
-- über I.BalkenFarbe). Der Designer fragt dafür zwei Praedikate, und
-- BEIDE kommen aus Rahmen/Indikator.
--
-- BEIM UMBAU LIEF DAS SCHON EINMAL AUSEINANDER: der Designer hatte
-- sich ein eigenes NimmtBalkenfarbe mit einer Handliste der
-- Artnamen gebaut, weil I.NimmtEinheitenfarbe für die Balkenarten
-- false sagte. Zwei Wahrheiten über dieselbe Frage (Regel 11), und
-- die zweite bleibt beim nächsten Modul stehen. Darum wird hier
-- gemessen, dass es genau EINE Liste gibt und dass die zweite Frage
-- für dieselben vier Arten mit ihr übereinstimmt.
--
-- UEBER I.ARTEN und nicht über eine Handliste: eine elfte Art wäre
-- von einer Handliste nicht erfasst, und sie fiele niemandem auf.
do
    wahr("5y I.NimmtBalkenfarbe fehlt",
        type(I.NimmtBalkenfarbe) == "function")
    wahr("5y I.NimmtEinheitenfarbe fehlt",
        type(I.NimmtEinheitenfarbe) == "function")
    wahr("5y I.BalkenFarbe fehlt", type(I.BalkenFarbe) == "function")

    -- DIE VIER. Sie stehen hier als Soll, weil eine Behauptung
    -- "I.NimmtBalkenfarbe sagt, was es sagt" nichts messen würde.
    -- Wer eine fünfte Balkenart baut, ändert diese Zeile UND die
    -- Liste in Rahmen/Indikator -- und merkt dabei, dass es zwei
    -- Stellen sind, von denen eine die Prüfung ist.
    local BALKENARTEN = {["lebensbalken"] = true, ["faehigkeiten"] = true,
        ["ressourcen"] = true, ["punkte"] = true}

    for _, art in ipairs(I.ARTEN) do
        pruefe("5y I.NimmtBalkenfarbe(" .. art .. ")",
            I.NimmtBalkenfarbe(art), BALKENARTEN[art] == true)
    end
    -- Eine Art, die es nicht gibt, und gar keine Art: beides false
    -- und kein Wurf. Der Designer fragt mit eintrag.art, und ein
    -- Eintrag aus einem fremden Profil kann dort alles tragen.
    pruefe("5y eine unbekannte Art nimmt die Balkenfarbe",
        I.NimmtBalkenfarbe("gibtsnicht"), false)
    laeuft("5y I.NimmtBalkenfarbe ohne Art", I.NimmtBalkenfarbe)
    pruefe("5y nil nimmt die Balkenfarbe", I.NimmtBalkenfarbe(nil), false)

    -- UND DIE ZWEITE FRAGE STIMMT FUER DIESELBEN VIER UEBEREIN, und
    -- zwar bei JEDER Quelle: die Balkenarten gehen in
    -- I.NimmtEinheitenfarbe VOR der Quellenprüfung heraus. Ein
    -- Balken mit einer Quelle, die ein eigenes Modul hat, verlöre
    -- sonst den Haken, obwohl sein Modul die Felder liest.
    for art in pairs(BALKENARTEN) do
        for _, quelle in ipairs(I.QUELLEN) do
            pruefe("5y I.NimmtEinheitenfarbe(" .. art .. ", "
                .. quelle .. ")", I.NimmtEinheitenfarbe(art, quelle), true)
        end
        pruefe("5y I.NimmtEinheitenfarbe(" .. art .. ", nil)",
            I.NimmtEinheitenfarbe(art, nil), true)
    end

    -- GEGENRICHTUNG: die beiden anderen Arten aus NUR_VORSCHAU
    -- sagen false -- sonst wäre "die zwei stimmen überein" auch
    -- wahr, wenn I.NimmtEinheitenfarbe schlicht immer true gäbe.
    for _, art in ipairs({"auren", "heilvorschau"}) do
        pruefe("5y " .. art .. " nimmt die Balkenfarbe",
            I.NimmtBalkenfarbe(art), false)
        pruefe("5y " .. art .. " nimmt die Einheitenfarbe",
            I.NimmtEinheitenfarbe(art, "fest"), false)
        wahr("5y " .. art .. " steht nicht in I.NurVorschau",
            I.NurVorschau(art))
    end

    -- UND DIE VIER BALKENARTEN STEHEN SELBST IN NUR_VORSCHAU --
    -- genau darum brauchte es die zweite Frage. Ohne diese Zeile
    -- wäre der ganze Block auch grün, wenn die Balkenarten dort
    -- herausgenommen würden; dann baute Rahmen/Indikator sie am
    -- echten Knopf ein zweites Mal.
    for art in pairs(BALKENARTEN) do
        wahr("5y " .. art .. " steht nicht mehr in I.NurVorschau"
            .. " -- dann baut sie der Knopf doppelt", I.NurVorschau(art))
    end
end

-- DIE SECHSTE ART (0.43.0). Sie trägt Text (zwei FontStrings im
-- Balken), aber keine Ausrichtung -- Name links, Laufzeit rechts, das
-- ist die Form des Balkens und keine Einstellung.
--
-- UND SEIT 0.55.0 TRAEGT SIE KLASSEN- UND REAKTIONSFARBE. Bis 0.54.1
-- stand hier das Gegenteil, und die Begründung war: ein Balken, der
-- sich nach der Klasse färbt, könnte nicht zugleich Wirken von
-- Kanalisieren unterscheiden. Der Einwand gilt weiter -- die
-- Umsetzung beantwortet ihn aber: Module/Faehigkeitenbalken.Einfaerben
-- legt die Einheitenfarbe NUR auf die Grundfarbe "Wirken";
-- farbeKanal und farbeFest bleiben, was der Nutzer eingestellt hat.
-- Die drei Farben sind eine Zustandsanzeige, und sie bleiben
-- unterscheidbar: ein kanalisierter Zauber trägt weiter sein
-- Kanalfarbe, ein nicht unterbrechbarer seine eigene. Gemessen wird
-- das in Pruefung/faehigkeiten_dry.lua, Abschnitt "Einheitenfarbe";
-- hier steht nur, dass die zwei Haken dafür zu HABEN sind.
--
-- UND SIE TRAEGT KEINE AURENREIHE. Das ist der Teil, der ohne diese
-- Behauptung still schiefgehen könnte: beide Arten gehen durch
-- I.NurVorschau, und ein Prädikat, das "nicht die vier alten" statt
-- "genau meine" fragt, zeigte dem Balken die siebzehn Aurenfelder.
Pruefe("faehigkeiten", {
    ["Art"] = true, ["Inhalt"] = true,
    ["Text"] = false, ["Texturpfad"] = true,
    ["Schrift"] = true, ["Schriftgröße"] = true,
    ["Punkt"] = true, ["Ebene"] = true, ["Versatz waagerecht"] = true,
    -- Der Balken braucht ZWEI Achsen, und zwar mit verschiedener
    -- Bedeutung (Breite 0 heißt "so breit wie der Knopf", Höhe 0
    -- "die Vorgabehoehe eines Balkens"). Ein Groessenregler wäre
    -- dort falsch, nicht nur knapper.
    ["Breite"] = true, ["Höhe"] = true, ["Größe"] = false,
    ["Indikator an"] = true, ["Ausrichtung"] = false,
    -- Das Feld "farbe" steht beim Balken unter "Wirken", nicht unter
    -- "Farbe": zwei Wähler auf demselben Feld wären zwei Stände
    -- derselben Sache.
    -- "Farbe" BLEIBT WEG, die zwei Haken sind DA (0.55.0). Das ist
    -- die Grenze, und sie steht Zeile neben Zeile: der Wähler
    -- "farbe" heißt beim Balken "Wirken" (zwei Wähler auf einem Feld
    -- wären zwei Stände derselben Sache), die zwei HAKEN dagegen
    -- liegen auf eigenen Feldern und werden von I.BalkenFarbe
    -- gelesen. Wer "die Reihe farbe gilt dem Balken" als ganzes
    -- umlegte, hätte beides an -- diese drei Werte fangen das.
    ["Farbe"] = false, ["Klassenfarbe"] = true,
    ["Reaktionsfarbe (NPC)"] = true,
    -- Und der Satz unter den Haken gilt ihm mit: er erklärt sie.
    -- Seit 0.77.0 MIT Überschrift: Haken und Textur hingen ohne da.
    ["Überschrift Aussehen"] = true,
    ["Überschrift Balken"] = true,
    ["Wirken"] = true, ["Kanalisieren"] = true,
    ["Nicht unterbrechbar"] = true, ["Schriftfarbe"] = true,
    ["Laufzeit zeigen"] = true, ["Unterbrechbarkeit zeigen"] = true,
    -- Nichts von der fuenften Art.
    ["Laschen"] = false, ["Symbolgröße"] = false, ["Laufzeit"] = false,
    ["Magie"] = false,
    ["Unitframe einfärben"] = false, ["Stärke"] = false,
    ["Probe auf dem Rahmen"] = false, ["Hinweis Artfarbe"] = false})

-- DIE SIEBTE ART (0.44.0). Sie hat KEINE Lage und KEINE Maße: die
-- Balken hängen an der Fuellkante des Lebensbalkens, und Regler für
-- anker, x, y, breite oder höhe schrieben in Felder, die
-- Module/Heilvorschau nicht liest.
--
-- DAS IST DER TEIL, DER STILL SCHIEFGEHEN KOENNTE: "Wo" und "Masse"
-- gelten für die vier alten Arten UND für den Faehigkeitenbalken,
-- und wer sie dort erweitert, nimmt die neue Art leicht mit.
Pruefe("heilvorschau", {
    ["Art"] = true, ["Inhalt"] = true, ["Indikator an"] = true,
    -- Keine Lage, keine Maße, keine Schrift, keine Ausrichtung.
    ["Überschrift Wo"] = false, ["Punkt"] = false, ["Ebene"] = false,
    ["Versatz waagerecht"] = false, ["Versatz senkrecht"] = false,
    ["Breite"] = false, ["Höhe"] = false, ["Größe"] = false,
    ["Schrift"] = false, ["Schriftgröße"] = false,
    ["Ausrichtung"] = false, ["Text"] = false, ["Texturpfad"] = true,
    -- Das Feld "farbe" steht hier unter "Eigene Heilung".
    ["Farbe"] = false, ["Klassenfarbe"] = false,
    -- Die Heilvorschau hat ihren EIGENEN Klassenfarbhaken, und die
    -- Reaktionsfarbe gilt für sie nicht: ein Aufsatz auf dem
    -- Lebensbalken eines Gruppenmitglieds wäre immer blau.
    --
    -- DAS IST DIE EINE AUSNAHME VON 0.55.0: die vier BALKENarten
    -- haben die zwei Haken bekommen, die siebte Art nicht. Sie steht
    -- nicht in I.NimmtBalkenfarbe -- und ohne diese zwei Zeilen wäre
    -- "die Haken gelten allen Arten aus NUR_VORSCHAU" genauso grün.
    ["Reaktionsfarbe (NPC)"] = false,
    ["Überschrift Aussehen"] = true,
    ["Überschrift Heilvorschau"] = true,
    -- SEIT 0.54.0 WAEHLT SIE IHREN BALKEN (0.54.0). Solange der
    -- Lebensbalken fester Teil des Knopfes war, gab es nichts zu
    -- wählen; jetzt ist er ein Indikator, und es kann mehrere geben.
    ["Auf welchem Balken"] = true,
    ["Eigene Heilung"] = true, ["Fremde Heilung"] = true,
    ["Schild"] = true, ["Heilabsorption"] = true,
    ["Eigene getrennt färben"] = true, ["Schild zeigen"] = true,
    ["Heilabsorption zeigen"] = true,
    ["Klassenfarbe (nur Heilung)"] = true,
    ["Deckkraft (alle vier)"] = true,
    -- Nichts von der fuenften und nichts von der sechsten Art.
    ["Laschen"] = false, ["Symbolgröße"] = false, ["Laufzeit"] = false,
    ["Überschrift Balken"] = false, ["Wirken"] = false,
    ["Laufzeit zeigen"] = false})

-- DIE ACHTE UND DIE NEUNTE ART (0.53.0). Der Ressourcenbalken und die
-- Klassenressourcenleiste sind Indikatoren geworden; bis 0.52.1 waren
-- sie ein Abschnitt des Rahmens mit fester Lage.
--
-- WAS SIE TRAGEN, IST IHRE LAGE -- und nichts weiter: Punkt, Ebene,
-- Versatz, Breite und Höhe, dazu "Indikator an". Keine Farbe (im
-- Spiel färbt der Ressourcentyp, ein Wähler daneben taete nichts),
-- keine Schrift, keine Ausrichtung.
--
-- BEIDE RICHTUNGEN STEHEN HIER, Reihe für Reihe: eine Behauptung,
-- die nur die neuen Reihen zählt, wäre auch wahr, wenn die alten
-- siebzehn Aurenfelder mit dastuenden. Beide Arten gehen durch
-- I.NurVorschau, und genau dort ist schon einmal "nicht die vier
-- alten" statt "genau meine" gefragt worden.
local RESS_SOLL = {
    ["Hinweis"] = false,
    ["Überschrift Was wird gezeigt"] = true, ["Text"] = false,
    ["Art"] = true, ["Inhalt"] = true,
    ["Laschen"] = false,
    ["Schrift"] = false, ["Schriftgröße"] = false,
    ["Texturpfad"] = true,  -- seit 0.76.0: alle Balkenarten
    -- Die Lage teilen sie mit den alten Arten und dem
    -- Faehigkeitenbalken -- genau dafür sind sie Indikatoren
    -- geworden.
    ["Überschrift Wo"] = true,
    ["Punkt"] = true, ["Ebene"] = true,
    ["Versatz waagerecht"] = true, ["Versatz senkrecht"] = true,
    -- ZWEI ACHSEN, kein Groessenregler: I.BalkenMasse rechnet für
    -- sie dasselbe wie für den Faehigkeitenbalken (Breite 0 heißt
    -- "so breit wie der Knopf").
    ["Breite"] = true, ["Höhe"] = true, ["Größe"] = false,
    -- KEINE "Farbe", ABER SEIT 0.55.0 DIE ZWEI HAKEN.
    --
    -- Der Wähler "farbe" bleibt weg: im Spiel färbt der
    -- Ressourcentyp, und ein zweiter Wähler daneben taete nichts.
    -- Die Haken dagegen tun etwas -- Module/Ressourcenbalken fragt
    -- I.BalkenFarbe je Balken und für die Punkteleiste, und was sie
    -- hergeben, ersetzt die Kraftartfarbe. Gemessen wird das in
    -- Pruefung/ressourcen_dry.lua; hier steht, dass sie zu HABEN
    -- sind.
    --
    -- Die Überschrift "Aussehen" steht seit 0.77.0 auch hier: sie
    -- ist eine eigene Reihe und gilt jeder Art, die darunter etwas
    -- hat -- der Wähler "Farbe" bleibt den vier alten Arten.
    ["Überschrift Aussehen"] = true,
    ["Farbe"] = false, ["Klassenfarbe"] = true,
    ["Reaktionsfarbe (NPC)"] = true,
    -- Ein Balken ist kein Portrait.
    ["Hinweis Rückfallbild"] = false,
    ["Überschrift Portrait"] = false, ["Form"] = false,
    ["Rundung"] = false, ["Zoom"] = false,
    ["Grau wenn tot"] = false, ["Grau wenn offline"] = false,
    ["Ausrichtung"] = false, ["Indikator an"] = true,
    -- Nichts von der fuenften Art.
    ["Symbolgröße"] = false, ["Abstand"] = false,
    ["Überschrift Filter"] = false,
    ["Nur eigene"] = false, ["Höchstzahl"] = false,
    ["Kennungen"] = false,
    ["Kennungen aus"] = false,
    ["Magie"] = false, ["Fluch"] = false,
    ["Krankheit"] = false, ["Gift"] = false,
    ["Blutung"] = false, ["Raserei"] = false,
    ["Unitframe einfärben"] = false, ["Stärke"] = false,
    ["Probe auf dem Rahmen"] = false,
    ["Hinweis Artfarbe"] = false,
    ["Überschrift Zeit"] = false,
    ["Laufzeit"] = false, ["Stapelzahl"] = false,
    ["Cooldownwischer"] = false,
    -- Nichts von der sechsten Art.
    ["Überschrift Balken"] = false,
    ["Wirken"] = false, ["Kanalisieren"] = false,
    ["Nicht unterbrechbar"] = false, ["Schriftfarbe"] = false,
    ["Laufzeit zeigen"] = false,
    ["Unterbrechbarkeit zeigen"] = false,
    -- Nichts von der siebten Art.
    ["Überschrift Heilvorschau"] = false,
    ["Eigene Heilung"] = false, ["Fremde Heilung"] = false,
    ["Schild"] = false, ["Heilabsorption"] = false,
    ["Eigene getrennt färben"] = false, ["Schild zeigen"] = false,
    ["Heilabsorption zeigen"] = false,
    ["Klassenfarbe (nur Heilung)"] = false,
    ["Deckkraft (alle vier)"] = false,
    -- UND DIE REIHE, DIE 0.54.0 DER SIEBTEN ART DAZUGEGEBEN HAT: der
    -- Balkenwaehler gehört ihr allein.
    ["Auf welchem Balken"] = false,
    -- Nichts von der zehnten Art (0.54.0). Diese Zeilen sind
    -- der Grund, warum RESS_SOLL Reihe für Reihe beide Richtungen
    -- führt: beide Ressourcenarten und der Lebensbalken gehen durch
    -- I.NurVorschau, und ein Prädikat, das "nicht die vier alten"
    -- statt "genau meine" fragt, zeigte dem Ressourcenbalken die
    -- Farbwaehler des Lebensbalkens.
    ["Überschrift Lebensbalken"] = false,
    ["Eigene Farbe"] = false, ["Verlust"] = false,
    -- "Klassenfarbe (Lebensbalken)" STEHT HIER NICHT MEHR: die
    -- Beschriftung gibt es seit 0.55.0 nicht, weil der zweite Haken
    -- weg ist (siehe NAMEN). Eine Behauptung über einen Namen, den
    -- Sichtbar() gar nicht mehr kennt, wäre nicht "false" sondern
    -- nil -- sie würde nicht bewachen, sondern anschlagen. Was den
    -- Haken bewacht, ist jetzt die Kollisionsprobe an NAMEN plus die
    -- Zeile ["Klassenfarbe"] oben: sie gilt dem Lebensbalken, und
    -- zwar genau einmal.
    ["Farbverlauf"] = false,
    ["Bereich von UnitHealthPercent"] = false,
    ["Glanzkante"] = false, ["Stärke der Glanzkante"] = false,
    -- Und das Eigene: Überschrift und Hinweis gelten beiden Arten.
    ["Überschrift Ressourcen"] = true,
    ["Hinweis Ressourcen"] = true,
}

-- Eine Kopie mit den Abweichungen: von Hand zwei vollständige
-- Tabellen zu schreiben hiesse, dieselben fuenfzig Zeilen zweimal zu
-- pflegen -- und die eine würde beim nächsten Umbau vergessen
-- (Regel 8). Der UNTERSCHIED steht darum einzeln da, und er ist
-- genau einer: der Abstand der Punkte.
local function Abgewandelt(grund, anders)
    local t = {}
    for name, wert in pairs(grund) do t[name] = wert end
    for name, wert in pairs(anders) do t[name] = wert end
    return t
end

-- DER BALKEN: kein Abstand. Er ist ein Stück und hat nichts zu
-- verteilen.
Pruefe("ressourcen", Abgewandelt(RESS_SOLL,
    {["Abstand der Punkte"] = false}))

-- DIE PUNKTE: derselbe Satz, und dazu der Abstandsregler. Dasselbe
-- Feld, das die Auren benutzen (Regel 11) -- die Reihe ist eine
-- andere, weil sie an einer anderen Art hängt.
Pruefe("punkte", Abgewandelt(RESS_SOLL,
    {["Abstand der Punkte"] = true}))

-- DIE ZEHNTE ART (0.54.0). Der Lebensbalken war bis 0.53.0 kein
-- Indikator, sondern ein fester Teil des Knopfes: er lag auf der
-- ganzen Fläche, und seine acht Einstellungen standen in zwei
-- Laschen der Seite "Aussehen".
--
-- WAS ER TRAEGT, ist die Lage der zwei Ressourcenarten -- Punkt,
-- Ebene, Versatz, Breite und Höhe, dazu "Indikator an" -- und
-- darüber hinaus genau zwei Dinge: den TEXTURPFAD (dasselbe Feld
-- "wert" und dieselbe Reihe wie beim Symbol, Regel 11) und seine
-- sechs eigenen Reihen.
--
-- WAS ER NICHT TRAEGT, ist alles, was die vier alten Arten färbt:
-- "Farbe", "Klassenfarbe" und die Reaktionsfarbe gelten nur
-- IstAlteArt, und der Balken hat seine eigenen zwei Farbwaehler --
-- zwei Wähler auf demselben Feld "farbe" wären zwei Stände
-- derselben Sache.
--
-- UEBER Abgewandelt(RESS_SOLL, ...) UND NICHT ALS DRITTE TABELLE VON
-- HAND: die siebzig Zeilen der Gegenrichtung sind Zeile für Zeile
-- dieselben, und die abgeschriebene würde beim nächsten Umbau
-- vergessen (Regel 8). Der UNTERSCHIED steht darum einzeln da.

-- Die acht Beschriftungen der sechs eigenen Reihen, an EINER Stelle:
-- die Probe braucht sie auf true, die Gegenrichtung weiter unten auf
-- false. Zweimal hingeschrieben wäre die eine Liste, die beim
-- nächsten Umbau stehenbleibt.
-- SEIT 0.55.0 SIND ES ACHT: der zweite Klassenfarbhaken ist weg,
-- und damit seine Hilfsbeschriftung (siehe NAMEN bei "lebenHaken").
local LEBEN_REIHEN = {"Überschrift Lebensbalken",
    "Eigene Farbe", "Verlust", "Farbverlauf",
    "Bereich von UnitHealthPercent",
    "Glanzkante", "Stärke der Glanzkante"}

local function LebenSoll(wert)
    local t = {}
    for _, name in ipairs(LEBEN_REIHEN) do t[name] = wert end
    return t
end

do
    local anders = LebenSoll(true)
    -- Das EINE Bedienelement, das der Balken den Ressourcenarten
    -- voraus hat: der Texturpfad. Bei ihnen färbt der
    -- Ressourcentyp, und eine Textur wäre dort nicht zu wählen.
    anders["Texturpfad"] = true
    -- Und die zwei Ressourcenreihen gelten ihm nicht. Das ist die
    -- Grenze zur achten und neunten Art, und sie steht hier, weil
    -- alle drei durch I.NurVorschau gehen und sich die ganze Lage
    -- teilen -- ohne diese zwei Zeilen wäre "die Überschrift gilt
    -- allen Balken" genauso grün.
    anders["Überschrift Ressourcen"] = false
    anders["Hinweis Ressourcen"] = false
    -- Der Abstand gehört den Punkten; er steht nicht in RESS_SOLL,
    -- weil er dort der Unterschied zwischen den zwei Arten ist.
    anders["Abstand der Punkte"] = false
    Pruefe("lebensbalken", Abgewandelt(RESS_SOLL, anders))
end

-- UND DIE GEGENRICHTUNG DER ZEHNTEN ART: die sechs eigenen Reihen
-- stehen bei KEINER anderen Art, und der Balkenwaehler der
-- Heilvorschau nur bei ihr. Ohne diese Schleife wären die neun
-- Zeilen oben auch wahr, wenn die Reihen IMMER staenden.
--
-- UEBER I.ARTEN UND NICHT UEBER EINE HANDLISTE: eine elfte Art wäre
-- von einer Handliste nicht erfasst, und sie fiele niemandem auf --
-- genau der Weg, auf dem eine Reihe schon einmal still an eine
-- fremde Art gegangen ist. Das SOLL wird aus der Art gerechnet,
-- damit die Schleife die GRENZE misst und nicht die Zugehoerigkeit:
-- bei "lebensbalken" müssen dieselben neun Reihen stehen, bei
-- "heilvorschau" muss der Wähler stehen.
for _, art in ipairs(I.ARTEN) do
    local soll = LebenSoll(art == "lebensbalken")
    soll["Auf welchem Balken"] = (art == "heilvorschau")
    Pruefe(art, soll)
end

-- UND DIE GEGENRICHTUNG: die drei Reihen der zwei Ressourcenarten
-- sind bei den anderen Arten weg. Ohne sie wären die Behauptungen
-- oben auch wahr, wenn die Reihen IMMER staenden.
for _, art in ipairs({"text", "symbol", "auren", "faehigkeiten",
        "heilvorschau", "lebensbalken"}) do
    Pruefe(art, {["Überschrift Ressourcen"] = false,
        ["Hinweis Ressourcen"] = false,
        ["Abstand der Punkte"] = false})
end

-- UND DER ABSTANDSREGLER GEHOERT NUR DEN PUNKTEN, während
-- Überschrift und Hinweis beim Balken stehenbleiben. Die drei
-- Zeilen messen die GRENZE zwischen den zwei neuen Arten; ohne sie
-- wäre "die Punktereihe gilt beiden" genauso grün wie "sie gilt
-- keinem".
Pruefe("ressourcen", {["Abstand der Punkte"] = false,
    ["Überschrift Ressourcen"] = true,
    ["Hinweis Ressourcen"] = true})

-- UND DIE GEGENRICHTUNG: die sechs Reihen der Heilvorschau sind bei
-- den anderen Arten weg. Ohne sie wären die Behauptungen oben auch
-- wahr, wenn die Reihen IMMER staenden.
for _, art in ipairs({"text", "kasten", "faehigkeiten"}) do
    Pruefe(art, {["Überschrift Heilvorschau"] = false,
        ["Eigene Heilung"] = false, ["Fremde Heilung"] = false,
        ["Schild"] = false, ["Heilabsorption"] = false,
        ["Eigene getrennt färben"] = false, ["Schild zeigen"] = false,
        ["Heilabsorption zeigen"] = false,
        ["Klassenfarbe (nur Heilung)"] = false,
        ["Deckkraft (alle vier)"] = false})
end

-- UND DASS DIE SIEBTE ART DIE LAGE DER ANDEREN NICHT MITNIMMT: beim
-- Faehigkeitenbalken müssen Breite und Höhe stehen.
Pruefe("faehigkeiten", {["Breite"] = true, ["Höhe"] = true,
    ["Größe"] = false, ["Punkt"] = true})

-- UND DIE GEGENRICHTUNG: die vier Balkenreihen sind bei den anderen
-- Arten weg. Ohne sie wären die Behauptungen oben auch wahr, wenn
-- die Reihen IMMER staenden.
for _, art in ipairs({"text", "symbol", "auren"}) do
    Pruefe(art, {["Überschrift Balken"] = false, ["Wirken"] = false,
        ["Kanalisieren"] = false, ["Nicht unterbrechbar"] = false,
        ["Schriftfarbe"] = false, ["Laufzeit zeigen"] = false,
        ["Unterbrechbarkeit zeigen"] = false})
end

-- Ohne Auswahl: nur der Hinweis.
V.Setzen("spieler", D.Gewaehlt(), "art", "text")
D.Waehlen(nil)
pruefe("5 Auswahl nicht aufgehoben", D.Gewaehlt(), nil)
local ohne = Sichtbar()
pruefe("5 ohne Auswahl kein Hinweis", ohne["Hinweis"], true)
pruefe("5 ohne Auswahl steht die Art noch da", ohne["Art"], false)
pruefe("5 ohne Auswahl steht die Farbe noch da", ohne["Farbe"], false)
SpaltePruefen("5 ohne Auswahl", Hoehe())

-------------------------------------------------
-- 6. Die Reihen liegen dicht, ohne Löcher
-------------------------------------------------
local erster = V.Indikatoren("spieler")[1]
D.Waehlen(erster.kennung)
local y, luecken = -D.OBEN_LUFT, 0
for _, r in ipairs(D.reihen) do
    local l = r.links and r.links:IsShown()
    local re = r.rechts and r.rechts:IsShown()
    if l or re then
        if r.kopf and y < -D.OBEN_LUFT then y = y - D.KOPF_LUFT end
        local ziel = l and r.links or r.rechts
        local punkt = ziel._punkte and ziel._punkte[#ziel._punkte]
        if not punkt then
            luecken = luecken + 1
        else
            -- Mit Toleranz: P.Punkt rastet auf das Bildpunktgitter.
            if type(punkt[5]) ~= "number" or math.abs(punkt[5] - y) > 1 then
                melde("6 Reihe sitzt bei " .. tostring(punkt[5])
                    .. ", erwartet " .. y)
            end
        end
        y = y - r.hoehe - REIHE_LUFT
    end
end
pruefe("6 Reihen ohne Punkt", luecken, 0)

-------------------------------------------------
-- 7. Neu, Entfernen, Verschieben, Vorlagenwechsel
-------------------------------------------------
local vorher = #V.Indikatoren("spieler")
local neu = V.Hinzufuegen("spieler", {art = "symbol",
    wert = "Interface\\Icons\\INV_Misc_QuestionMark"})
wahr("7 Hinzufügen misslungen", neu ~= nil)
laeuft("7 Auffrischen nach Hinzufügen", D.Auffrischen)
pruefe("7 Vorschau folgt der Vorlage nicht", #D.teile, vorher + 1)

laeuft("7 Wählen des neuen", D.Waehlen, neu.kennung)
pruefe("7 neuer nicht gewählt", D.Gewaehlt(), neu.kennung)
local nachSymbol = Sichtbar()
pruefe("7 Texturpfad fehlt am Symbol", nachSymbol["Texturpfad"], true)

V.Entfernen("spieler", neu.kennung)
laeuft("7 Auffrischen nach Entfernen", D.Auffrischen)
pruefe("7 Vorschau nach Entfernen", #D.teile, vorher)
pruefe("7 Auswahl hängt an einem toten Eintrag",
    D.Gewaehlt() ~= neu.kennung, true)

-------------------------------------------------
-- 7b. DIE KNOPFREIHE DER LINKEN SPALTE (0.59.0)
--
-- Gemeldet: "Hoch und Runter bitte durch Ebene+ und Ebene - ersetzen"
-- und "den Button aus Kata... so gestalten das man das komplette Wort
-- lesen kann".
--
-- BIS 0.58.0 WAR DAVON NICHTS GEPRUEFT. Die Katalogliste wurde ueber
-- ihre Angebotsfunktion gefunden, nie ueber ihren Text, und die drei
-- Knoepfe kamen in keiner Behauptung vor -- man haette sie vertauschen
-- oder umbenennen koennen, ohne dass ein Lauf es merkte.
-------------------------------------------------
do
    -- F.Knopf gibt einen HALTER zurueck; der Knopf steckt darin und
    -- traegt den Text (halter.knopf.sanaText).
    local knoepfe = {}
    for _, h in ipairs(D.linksFach._sanaBausteine or {}) do
        local k = h.knopf
        local t = k and k.sanaText and k.sanaText._text
        if type(t) == "string" and t ~= "" then knoepfe[t] = h end
    end

    wahr("7b der Knopf \"Ebene +\" fehlt", knoepfe["Ebene +"] ~= nil)
    wahr("7b der Knopf \"Ebene -\" fehlt", knoepfe["Ebene -"] ~= nil)
    wahr("7b der Knopf \"Entfernen\" fehlt", knoepfe["Entfernen"] ~= nil)
    -- UND DIE ALTEN NAMEN SIND WEG: zwei Knoepfe fuer dieselbe Sache
    -- waeren zwei Wege.
    wahr("7b \"Hoch\" steht noch da", knoepfe["Hoch"] == nil)
    wahr("7b \"Runter\" steht noch da", knoepfe["Runter"] == nil)

    -- ENTFERNEN STEHT GANZ UNTEN, die Ebenenknoepfe darueber. So
    -- gewaehlt vom Nutzer -- und der Knopf, der etwas wegwirft, steht
    -- damit nicht mehr neben zweien, die man oft hintereinander
    -- drueckt.
    if knoepfe["Entfernen"] and knoepfe["Ebene +"] then
        wahr("7b Entfernen steht nicht unter den Ebenenknoepfen",
            (knoepfe["Entfernen"]._unten or 0)
                < (knoepfe["Ebene +"]._unten or 0))
    end
    -- UND DIE BEIDEN EBENENKNOEPFE STEHEN NEBENEINANDER, nicht
    -- uebereinander: sonst haette die Spalte eine Reihe mehr und die
    -- Liste darueber eine Reihe weniger.
    if knoepfe["Ebene +"] and knoepfe["Ebene -"] then
        pruefe("7b die Ebenenknoepfe stehen nicht in derselben Reihe",
            knoepfe["Ebene +"]._unten, knoepfe["Ebene -"]._unten)
        wahr("7b Ebene - steht nicht rechts von Ebene +",
            (knoepfe["Ebene -"]._links or 0)
                > (knoepfe["Ebene +"]._links or 0))
    end

    -- DIE RICHTUNG. Das ist die Behauptung, die wirklich zaehlt: seit
    -- 0.56.0 IST die Listenreihenfolge die Schichtung, und oben liegt
    -- vorn. "Ebene +" muss den Eintrag also nach OBEN schieben, in der
    -- Liste nach vorn. Wer die beiden Rueckrufe vertauscht, bekommt
    -- zwei Knoepfe, die das Gegenteil ihrer Beschriftung tun -- und
    -- das sieht man einem Klick nicht an.
    local ART = "spieler"
    local a1 = V.Hinzufuegen(ART, {art = "text", quelle = "name"})
    local a2 = V.Hinzufuegen(ART, {art = "text", quelle = "leben"})
    if a1 and a2 and knoepfe["Ebene +"] and knoepfe["Ebene -"] then
        local function Platz(kennung)
            local _, i = V.Finden(ART, kennung)
            return i
        end
        D.Waehlen(a2.kennung)
        D.Auffrischen()
        local vorPlus = Platz(a2.kennung)
        knoepfe["Ebene +"].knopf._skripte.OnClick(knoepfe["Ebene +"].knopf)
        wahr("7b \"Ebene +\" schiebt nicht nach OBEN (" ..
            tostring(vorPlus) .. " -> " .. tostring(Platz(a2.kennung))
            .. ")", Platz(a2.kennung) < vorPlus)

        local vorMinus = Platz(a2.kennung)
        knoepfe["Ebene -"].knopf._skripte.OnClick(knoepfe["Ebene -"].knopf)
        wahr("7b \"Ebene -\" schiebt nicht nach UNTEN (" ..
            tostring(vorMinus) .. " -> " .. tostring(Platz(a2.kennung))
            .. ")", Platz(a2.kennung) > vorMinus)
    end
    if a1 then V.Entfernen(ART, a1.kennung) end
    if a2 then V.Entfernen(ART, a2.kennung) end
    D.Auffrischen()

    -- DIE REIHEN FLUCHTEN, links und rechts (0.59.1).
    --
    -- GEMELDET MIT BILD: "das bitte so anordnen das das vertikal in
    -- der flucht rechts und links". Zwei Ursachen, beide unsichtbar
    -- fuer jede damalige Behauptung -- die Liste bekam LINKS_INHALT
    -- (die Breite INNERHALB eines Rollfachs, 20 zu wenig), und
    -- F.Knopf deckelt auf BLIZZ_KNOPF, womit "Entfernen" sechs
    -- schmaler war als seine Spalte.
    --
    -- GEMESSEN WIRD DER SICHTBARE TEIL, nicht der Halter: genau darin
    -- lag der Fehler. Der Halter von "Entfernen" war 206 breit und
    -- richtig gesetzt, der Knopf DARIN nur 200 -- wer den Halter
    -- misst, sieht eine Flucht, die auf dem Schirm keine ist.
    --
    -- JE REIHE UND NICHT JE TEIL, und das ist der Kern der Sache. Die
    -- erste Fassung dieser Behauptung verlangte von jedem Teil, dass
    -- er "links ODER rechts" steht -- und liess damit genau den
    -- gemeldeten Fall durch: "Entfernen" stand ja links buendig und
    -- endete nur zu frueh. Drei Gegenproben blieben stumm, bis die
    -- Frage richtig gestellt war: eine REIHE beginnt links und endet
    -- rechts, ob sie nun einen Teil traegt oder zwei.
    do
        local reihen = {}
        for _, h in ipairs(D.linksFach._sanaBausteine or {}) do
            local sicht = h.knopf or h.liste
            if sicht and (h._breite or 0) > 0 then
                local y = math.floor((h._unten or 0) + 0.5)
                reihen[y] = reihen[y] or {}
                local r = reihen[y]
                r[#r + 1] = {
                    name = (h.knopf and h.knopf.sanaText
                        and h.knopf.sanaText._text) or "Liste",
                    links = h._links or 0,
                    rechts = (h._links or 0) + (sicht._breite or 0),
                }
            end
        end

        local lMin, rMax, anzahl = nil, nil, 0
        for _, r in pairs(reihen) do
            anzahl = anzahl + 1
            for _, t in ipairs(r) do
                if not lMin or t.links < lMin then lMin = t.links end
                if not rMax or t.rechts > rMax then rMax = t.rechts end
            end
        end
        wahr("7b weniger als drei Reihen in der linken Spalte",
            anzahl >= 3)

        for _, r in pairs(reihen) do
            local l, rr, namen = nil, nil, {}
            for _, t in ipairs(r) do
                if not l or t.links < l then l = t.links end
                if not rr or t.rechts > rr then rr = t.rechts end
                namen[#namen + 1] = t.name
            end
            local wer = table.concat(namen, "+")
            wahr("7b die Reihe \"" .. wer .. "\" beginnt nicht am"
                .. " linken Rand (" .. tostring(l) .. " statt "
                .. tostring(lMin) .. ")", math.abs(l - lMin) < 1)
            wahr("7b die Reihe \"" .. wer .. "\" endet nicht am"
                .. " rechten Rand (" .. tostring(rr) .. " statt "
                .. tostring(rMax) .. ")", math.abs(rr - rMax) < 1)
        end

        -- UND INNERHALB EINER REIHE KLAFFT KEINE LUECKE: zwei Teile,
        -- die links und rechts stehen, koennten in der Mitte
        -- auseinanderfallen, und beide Zeilen oben waeren trotzdem
        -- gruen.
        for _, r in pairs(reihen) do
            if #r == 2 then
                local a, b2 = r[1], r[2]
                if a.links > b2.links then a, b2 = b2, a end
                local luft = b2.links - a.rechts
                wahr("7b zwischen \"" .. a.name .. "\" und \""
                    .. b2.name .. "\" klafft eine Luecke ("
                    .. tostring(luft) .. ")",
                    luft >= 0 and luft <= 8)
            end
        end
    end

    -- DIE KATALOGLISTE HAT KEINE BESCHRIFTUNG MEHR und bekommt darum
    -- die VOLLE Spaltenbreite. Vorher teilte MarkenVersatz sie
    -- haelftig mit dem Wort "Anlegen", und von 180 blieben 90 -- zu
    -- wenig fuer "aus Katalog", gemeldet als "aus Kata...".
    local kat = nil
    for _, h in ipairs(D.linksFach._sanaBausteine or {}) do
        if h.liste and type(h.liste.Angebot) == "function" then kat = h end
    end
    wahr("7b die Katalogliste ist nicht gefunden", kat ~= nil)
    if kat then
        wahr("7b die Katalogliste traegt wieder eine Beschriftung --"
            .. " dann bleibt ihr nur die halbe Breite",
            kat.marke == nil)
        -- GEMESSEN AM TEIL, nicht gegen eine Zahl: die Liste selbst
        -- muss fast so breit sein wie ihr Halter. Mit Beschriftung
        -- waere sie es nur halb.
        local halterB = kat._breite or 0
        local listeB = (kat.liste and kat.liste._breite) or 0
        wahr("7b die Katalogliste nimmt nicht die volle Breite ("
            .. tostring(listeB) .. " von " .. tostring(halterB) .. ")",
            halterB > 0 and listeB >= halterB - 2)
    end
end

-------------------------------------------------
-- 7c. DER REGLER ZEIGT, WAS IM TEMPLATE GILT (0.62.0)
--
-- Gemeldet: "einige Slider korrelieren nicht mit den Einstellungen im
-- Template" -- der Gesundheitstext stand im Spiel in Groesse 10 da,
-- und der Regler zeigte 0. Verlangt wurde darauf: "ich moechte links
-- immer die Werte sehen die im Template zur Anwendung kommen".
--
-- DER REGLER ZEIGTE NICHT FALSCH: 0 heisst bei vier Feldern "nimm die
-- Vorgabe". Die 0 war die Wahrheit ueber die DATENBANK und sagte
-- nichts ueber den Schirm.
-------------------------------------------------
do
    local ART = "spieler"
    local e = V.Hinzufuegen(ART, {art = "text", quelle = "leben",
        schriftGroesse = 0, breite = 0, hoehe = 0})
    wahr("7c der Probeeintrag ist nicht entstanden", e ~= nil)
    if e then
        D.Waehlen(e.kennung)
        D.Auffrischen()

        -- DAS TEIL STEHT IN DER VORSCHAU und ist zu messen.
        local teil = D.GewaehltesTeil()
        wahr("7c das gewaehlte Teil ist nicht zu finden",
            type(teil) == "table" and type(teil.region) == "table")

        -- DIE HOEHE WIRD VORHER VERSTELLT, und das ist kein
        -- Beiwerk: in der Attrappe meldete GetHeight zufaellig
        -- DIESELBE 12 wie die Schriftgroesse, und die Gegenprobe
        -- "miss die Schriftgroesse an GetHeight" blieb darum stumm.
        -- Zwei Wege, die zufaellig dasselbe liefern, sind nicht zu
        -- unterscheiden -- also werden sie auseinandergezogen.
        teil.region:SetHeight(41)

        -- GEMESSEN WIRD AN DER REGION SELBST und nicht ueber
        -- D.Wirksam: sonst pruefte der Lauf denselben Code, den er
        -- messen will. Die Gegenprobe "miss die Schriftgroesse an
        -- GetHeight statt an GetFont" blieb genau deshalb stumm --
        -- beide Seiten des Vergleichs waren mutiert.
        local _, echteGroesse = teil.region:GetFont()
        wahr("7c die Schriftgroesse ist an der Region nicht zu lesen ("
            .. tostring(echteGroesse) .. ")",
            type(echteGroesse) == "number" and echteGroesse > 0)
        local gemessen = math.floor((echteGroesse or 0) + 0.5)
        pruefe("7c D.Wirksam misst nicht dieselbe Schriftgroesse",
            D.Wirksam("schriftGroesse"), gemessen)

        -- DER REGLER ZEIGT SIE. Gesucht wird ueber die Beschriftung,
        -- nicht ueber eine Reihenfolge -- die aendert sich mit jedem
        -- neuen Feld.
        local reg = nil
        for _, h in ipairs(D.rechtsHalter.inhalt
            and D.rechtsHalter.inhalt._sanaBausteine or {}) do
            local t = h.marke and h.marke._text
            -- GENAU "Größe", UND NUR EIN GEZEIGTER. Zweimal
            -- danebengegriffen: "Stärke der Glanzkante" und
            -- "Symbolgröße" enthalten das Wort, und es gibt einen
            -- ZWEITEN Regler "Größe" -- den fuer das Quadrat eines
            -- Symbols (GroessenRegler). Der ist bei einem Text
            -- ausgeblendet, steht aber in derselben Liste.
            if type(t) == "string" and h.regler and h._gezeigt
                and (t == "Größe" or t:find("^Größe |cff")) then
                reg = h
            end
        end
        wahr("7c der Groessenregler ist nicht gefunden", reg ~= nil)
        if reg and gemessen then
            pruefe("7c der Regler zeigt nicht den wirksamen Wert",
                reg.regler._wert, gemessen)
            pruefe("7c das Zahlfeld zeigt nicht den wirksamen Wert",
                reg.feld._text, tostring(gemessen))

            -- UND DIE DATENBANK BLEIBT BEI 0. Der Regler bekommt
            -- beim Auffrischen SetValue(gemessen), und das loest
            -- OnValueChanged aus. Greift dort nichts, macht allein
            -- das OEFFNEN der Seite aus jeder Vorgabe einen festen
            -- Wert -- und auf einem geerbten Rahmen braeche das die
            -- Vererbung.
            --
            -- ZWEI RIEGEL LIEGEN VOR DIESEM TOR, und beide gab es
            -- schon: der Auffrischer-Riegel haelt jeden Rueckruf
            -- waehrend eines Auffrischens an, und der Wertvergleich
            -- im Rueckruf faengt, was trotzdem durchkaeme. Einzeln
            -- ausgehebelt bleibt diese Zeile darum gruen -- sie wird
            -- erst rot, wenn BEIDE fallen. Das ist kein Mangel,
            -- sondern der Grund, sie trotzdem hinzuschreiben: wer
            -- einen der beiden entfernt, soll nicht auch noch die
            -- Frage verlieren.
            local jetzt = V.Finden(ART, e.kennung)
            pruefe("7c DAS ANZEIGEN HAT DIE VORGABE FESTGESCHRIEBEN",
                jetzt and jetzt.schriftGroesse, 0)

            -- NOCH EINMAL AUFFRISCHEN, denn der Fall tritt bei jedem
            -- Seitenaufbau auf, nicht nur beim ersten.
            D.Auffrischen()
            jetzt = V.Finden(ART, e.kennung)
            pruefe("7c das zweite Auffrischen schreibt die Vorgabe fest",
                jetzt and jetzt.schriftGroesse, 0)

            -- DIE BESCHRIFTUNG SAGT, DASS ES DIE VORGABE IST. Ohne das
            -- waere nicht zu sehen, ob 10 fest eingestellt ist oder
            -- nur gerade gilt -- und der Weg zurueck (eine 0 tippen)
            -- nicht zu erraten.
            wahr("7c die Beschriftung sagt nicht, dass es die Vorgabe"
                .. " ist (" .. tostring(reg.marke._text) .. ")",
                type(reg.marke._text) == "string"
                and reg.marke._text:find("Vorgabe", 1, true) ~= nil)

            -- UND BEI EINEM FESTEN WERT STEHT DER DA, ohne Zusatz.
            V.Setzen(ART, e.kennung, "schriftGroesse", 14)
            D.Auffrischen()
            pruefe("7c ein fester Wert kommt nicht an",
                reg.regler._wert, 14)
            wahr("7c ein fester Wert gilt als Vorgabe",
                type(reg.marke._text) == "string"
                and reg.marke._text:find("Vorgabe", 1, true) == nil)

            -- UND ZURUECK AUF VORGABE: eine 0 holt die Messung wieder.
            V.Setzen(ART, e.kennung, "schriftGroesse", 0)
            D.Auffrischen()
            pruefe("7c die Vorgabe kommt nicht zurueck",
                reg.regler._wert, gemessen)

            -- BREITE UND HOEHE kommen aus GetWidth/GetHeight derselben
            -- Region. Die Attrappe gibt jedem Rahmen 100 als
            -- Vorgabebreite mit -- im Spiel meldet ein FontString ohne
            -- gesetzte Breite die TEXTbreite. Sie ist hier also nicht
            -- nachzustellen; was sich pruefen laesst, ist der Weg:
            -- dass Wirksam() genau das liefert, was die Region sagt,
            -- und nicht eine eigene Rechnung.
            local r = teil.region
            r:SetWidth(137)
            pruefe("7c Wirksam(breite) misst nicht die Region",
                D.Wirksam("breite"), 137)
            r:SetHeight(41)
            pruefe("7c Wirksam(hoehe) misst nicht die Region",
                D.Wirksam("hoehe"), 41)

            -- UND EIN UNBRAUCHBARES MASS FAELLT DURCH, statt als Wert
            -- in den Regler zu wandern: ein Teil, das noch nicht
            -- gelegt ist, meldet 0 oder nichts.
            r:SetWidth(0)
            pruefe("7c eine Breite von 0 gilt als wirksamer Wert",
                D.Wirksam("breite"), nil)

            -- OHNE GEWAEHLTEN INDIKATOR gibt es nichts zu messen --
            -- und der Regler darf trotzdem nicht werfen.
            local vorher = D.Gewaehlt()
            D.Waehlen(nil)
            pruefe("7c ohne Auswahl wird trotzdem gemessen",
                D.Wirksam("schriftGroesse"), nil)
            laeuft("7c Auffrischen ohne Auswahl wirft", D.Auffrischen)
            D.Waehlen(vorher)
            D.Auffrischen()
        end
        V.Entfernen(ART, e.kennung)
        D.Auffrischen()
    end
end

-- Vorlagenwechsel über die Liste der Kopfzeile: hier von Hand, weil
-- der Trockenlauf keine Maus hat.
laeuft("7 Bericht", D.Bericht)
for _, zeile in ipairs(D.Bericht()) do print("   | " .. zeile) end

-- Der Hörer auf V.Geaendert hält die Seite frisch, wenn jemand
-- anderes die Vorlage ändert.
local vg = V.Holen("spieler")
vg.breite = 200
laeuft("7 Geändert von außen", V.Geaendert, "spieler")
pruefe("7 Vorschau nicht nachbemessen", D.vorschau._breite, 200)

-------------------------------------------------
-- 7b. Die Bedienelemente wirklich bedienen
--
-- Nicht nur nachsehen, dass sie da sind: der Trockenlauf greift in die
-- Skripte, die im Spiel die Maus und die Tastatur auslösen.
-------------------------------------------------
local ersterE = V.Indikatoren("spieler")[1]
D.Waehlen(ersterE.kennung)
V.Setzen("spieler", ersterE.kennung, "art", "text")
V.Setzen("spieler", ersterE.kennung, "quelle", "name")
D.Auffrischen()

-- Listenzeile anklicken.
local zeile = D.zeilen[1]
wahr("7b keine Listenzeile", zeile ~= nil and zeile.kennung ~= nil)
if zeile and zeile._skripte and zeile._skripte.OnClick then
    D.Waehlen(nil)
    laeuft("7b Zeile anklicken", zeile._skripte.OnClick, zeile)
    pruefe("7b Klick wählt nicht", D.Gewaehlt(), zeile.kennung)
end

-- Der Klassenfarbschalter hängt an einem EIGENEN Feld. Beim
-- Zusammenführen geändert: über die Quelle "klasse" könnte ein
-- Textindikator nicht gleichzeitig den Namen zeigen und klassenfarben
-- sein, und genau das will ein Heiler.
local farbreihe = D.ReiheMit("farbe")
local haken = farbreihe and farbreihe.rechts and farbreihe.rechts.haken
if KARG then
    print("   | karg: Haken, Felder und Listen laufen im Rueckfall")
elseif not haken then
    melde("7b kein Klassenhaken")
else
    local vorher = V.Finden("spieler", ersterE.kennung).quelle
    haken:SetChecked(true)
    laeuft("7b Klassenfarbe an", haken._skripte.OnClick, haken)
    pruefe("7b Klassenfarbe nicht gesetzt",
        V.Finden("spieler", ersterE.kennung).klassenfarbe, true)
    pruefe("7b Quelle angetastet", V.Finden("spieler", ersterE.kennung).quelle, vorher)
    haken:SetChecked(false)
    laeuft("7b Klassenfarbe aus", haken._skripte.OnClick, haken)
    pruefe("7b Klassenfarbe nicht gelöscht",
        V.Finden("spieler", ersterE.kennung).klassenfarbe, false)
end

-- DER SCHRIFTGROESSENREGLER schreibt die Größe -- und sie kommt am
-- Indikator in der Vorschau an. Nur dastehen genügt nicht: ein Regler,
-- dessen Rückruf ins Leere geht, sieht genauso aus.
do
    V.Setzen("spieler", ersterE.kennung, "art", "text")
    D.Auffrischen()
    D.Waehlen(ersterE.kennung)
    local reiheS = D.ReiheMit("schrift")
    local halterG = reiheS and reiheS.rechts
    local regler = halterG and halterG.regler
    if KARG then
        print("   | karg: der Groessenregler ist ein Knopfpaar")
    elseif not regler then
        melde("7b kein Schriftgroessenregler")
    else
        laeuft("7b Größe schieben", regler.SetValue, regler, 22)
        pruefe("7b Größe nicht in der Vorlage",
            V.Finden("spieler", ersterE.kennung).schriftGroesse, 22)
        D.Auffrischen()
        local gemessen = nil
        for _, t in ipairs(D.teile) do
            if t.kennung == ersterE.kennung and t.region then
                gemessen = (select(2, t.region:GetFont()))
            end
        end
        pruefe("7b Größe kommt nicht am Indikator an", gemessen, 22)

        -- Gegenprobe: zurück auf 0 heißt "Größe des Schriftobjekts" --
        -- und das ist in der Attrappe 12. Bliebe hier 22 stehen, wäre
        -- die Zeile oben auch ohne jedes Zurücksetzen grün.
        laeuft("7b Größe zurück auf 0", regler.SetValue, regler, 0)
        pruefe("7b die 0 kommt nicht in der Vorlage an",
            V.Finden("spieler", ersterE.kennung).schriftGroesse, 0)
        D.Auffrischen()
        for _, t in ipairs(D.teile) do
            if t.kennung == ersterE.kennung and t.region then
                pruefe("7b bei 0 bleibt die eigene Größe stehen",
                    (select(2, t.region:GetFont())), 12)
            end
        end
    end
end

-- Das Textfeld schreibt den festen Text.
-- Reihe 2 rechts, nicht mehr Reihe 4 links: der feste Text sitzt seit
-- 0.9.4 neben der Überschrift (Platz für den Größenregler).
local textreihe = D.ReiheMit("text")
local kasten = textreihe and textreihe.links and textreihe.links.kasten
if KARG then
    kasten = nil
elseif not kasten then
    melde("7b kein Textfeld")
else
    V.Setzen("spieler", ersterE.kennung, "quelle", "fest")
    D.Auffrischen()
    kasten.GetText = function() return "Bollwerk" end
    laeuft("7b Text eingeben", kasten._skripte.OnEnterPressed, kasten)
    pruefe("7b fester Text nicht übernommen",
        V.Finden("spieler", ersterE.kennung).wert, "Bollwerk")
end

-- Die Texturauswahl schreibt den Pfad UND zeigt ihn in der Vorschau.
local PFAD = "Interface\\Icons\\Spell_Holy_Renew"
V.Setzen("spieler", ersterE.kennung, "art", "symbol")
D.Auffrischen()
D.Waehlen(ersterE.kennung)
local texreihe = D.ReiheMit("textur")
local texhalter = texreihe and texreihe.links
if KARG then
    texhalter = nil
elseif not (texhalter and texhalter.kasten) then
    melde("7b keine Texturauswahl")
else
    texhalter.kasten.GetText = function() return PFAD end
    laeuft("7b Texturpfad eingeben", texhalter.kasten._skripte.OnEnterPressed,
        texhalter.kasten)
    pruefe("7b Texturpfad nicht übernommen",
        V.Finden("spieler", ersterE.kennung).wert, PFAD)
    pruefe("7b Texturvorschau zeigt nicht den Pfad",
        texhalter.vorschau._textur, PFAD)
    -- Und am Indikator selbst.
    local gefunden = false
    for _, t in ipairs(D.teile) do
        if t.kennung == ersterE.kennung then
            gefunden = true
            pruefe("7b Symbolindikator ohne Textur", t.region._textur, PFAD)
        end
    end
    wahr("7b Symbolindikator nicht in der Vorschau", gefunden)
end
V.Setzen("spieler", ersterE.kennung, "art", "text")
D.Auffrischen()

-------------------------------------------------
-- 8. Vorlagenwechsel über die Liste der Kopfzeile
--
-- Der Weg führt über den Rückruf, den WowStyle1DropdownTemplate
-- bekommt -- derselbe, den im Spiel ein Klick auslöst.
-------------------------------------------------
wahr("8 Gruppenvorlage ohne Indikatoren", #V.Indikatoren("gruppe") > 0)

local inhalt = F.seiten["designer"].inhalt
-- [2], seit 0.104.0: davor steht die Überschrift "Unitframe".
local kopfReihe = inhalt._sanaBausteine and inhalt._sanaBausteine[2]
local kopfFach = kopfReihe and kopfReihe._sanaFaecher and kopfReihe._sanaFaecher[1]
local vorlagenliste = kopfFach and kopfFach._sanaBausteine
    and kopfFach._sanaBausteine[1]
local wahl = vorlagenliste and vorlagenliste.liste
-- Die Stube führt SetupMenu jetzt richtig und bietet Klicken(wert).
if KARG then
    print("   | karg: die Vorlagenliste ist ein Knopf, der weiterschaltet")
elseif not (wahl and type(wahl.Klicken) == "function") then
    melde("8 Vorlagenliste nicht gefunden -- Wechsel ungeprueft")
else
    laeuft("8 auf Gruppenvorlage schalten", wahl.Klicken, wahl, "gruppe")
    pruefe("8 Vorlagenart nicht gewechselt", D.Vorlagenart(), "gruppe")
    laeuft("8 zurück auf die Spielervorlage", wahl.Klicken, wahl, "spieler")
    pruefe("8 Vorlagenart nicht zurück", D.Vorlagenart(), "spieler")

    -- DER GEMELDETE MANGEL: "ich kann im Designer nur Charakterrahmen
    -- und Gruppe auswählen, kein Ziel, ZielDesZiels und Pet". Also
    -- müssen in dieser Liste ALLE SECHS Rahmen stehen, und jeder muss
    -- sich wirklich stellen lassen.
    local angeboten = {}
    for _, e in ipairs(wahl:Angebot()) do
        if type(e.wert) == "string" then angeboten[e.wert] = e.text end
    end
    for _, rahmen in ipairs(S.kern.speicher.RAHMEN) do
        wahr("8 die Vorlagenliste bietet " .. rahmen .. " nicht an",
            angeboten[rahmen] ~= nil)
        -- Und mit einem lesbaren Namen, nicht mit dem Schlüssel: die
        -- Namen kommen aus F.RAHMEN_NAME, damit im Designer dasselbe
        -- steht wie auf den Rahmenseiten.
        pruefe("8 " .. rahmen .. " steht mit seinem Schlüssel in der Liste",
            angeboten[rahmen], F.RAHMEN_NAME[rahmen])
        laeuft("8 auf " .. rahmen .. " schalten", wahl.Klicken, wahl, rahmen)
        pruefe("8 nicht auf " .. rahmen .. " gewechselt",
            D.Vorlagenart(), rahmen)
        -- Und die Vorschau muss danach wirklich DIESE Vorlage zeigen.
        pruefe("8 " .. rahmen .. ": Vorschau folgt der Vorlage nicht",
            #D.teile, #V.Indikatoren(rahmen))
    end
    laeuft("8 zurück auf die Spielervorlage", wahl.Klicken, wahl, "spieler")
    pruefe("8 Vorlagenart nicht zurück", D.Vorlagenart(), "spieler")

    -- Die alte Art darf die Liste NICHT mehr anbieten -- sie benennt
    -- keine Vorlage mehr.
    pruefe("8 die Liste bietet noch charakter an", angeboten["charakter"], nil)
end

-- Es kann sein, dass die Vorlage leer ist -- Abschnitt 7 legt an und
-- entfernt. Dann einen Indikator anlegen, statt in einen nil-Zugriff zu
-- laufen: diese Prüfung gilt der Quellenliste, nicht dem Bestand.
-- D.Vorlagenart() statt der eingangs gemerkten Art: Abschnitt 8 hat
-- gerade zwischen den Vorlagen hin und her geschaltet.
local ART2 = D.Vorlagenart()
local ersteListe = V.Indikatoren(ART2)
if #ersteListe == 0 then
    V.Hinzufuegen(ART2, {kennung = "probe", art = "text", quelle = "fest"})
    ersteListe = V.Indikatoren(ART2)
end
local ersteKennung = ersteListe[1] and ersteListe[1].kennung
if not ersteKennung then melde("10 keine Indikatoren zum Prüfen") end
D.Waehlen(ersteKennung)
local quellreihe = D.reihen[3]
local quellwahl = quellreihe and quellreihe.rechts and quellreihe.rechts.liste
if KARG then
    print("   | karg: die Quellenliste ist ein Knopf, der weiterschaltet")
elseif not (quellwahl and type(quellwahl.Klicken) == "function") then
    melde("10 Quellenliste nicht gefunden")
else
    -- DIE LISTE IST SEIT 0.18.0 NACH DER ART GEFILTERT, und darum
    -- steht hier zuerst die Art: "aggro" trägt nur rahmen und kasten
    -- (Module/Aggro.lua, arten), für einen Textindikator wird sie also
    -- gar nicht angeboten -- eine Kombination, die still nichts tut,
    -- soll nicht wählbar sein.
    local function Angeboten()
        local karte = {}
        for _, e in ipairs(quellwahl:Angebot()) do
            if type(e.wert) == "string" then karte[e.wert] = true end
        end
        return karte
    end

    pruefe("10 die Art des Prüflings ist nicht text",
        V.Setzen(ART2, ersteKennung, "art", "text"), true)
    D.Waehlen(ersteKennung)
    local beiText = Angeboten()
    pruefe("10 aggro wird bei art=text angeboten", beiText["aggro"], nil)
    pruefe("10 stufe wird bei art=text NICHT angeboten", beiText["stufe"], true)
    pruefe("10 marker wird bei art=text angeboten", beiText["marker"], nil)
    pruefe("10 fest wird bei art=text NICHT angeboten", beiText["fest"], true)

    pruefe("10 Art auf rahmen", V.Setzen(ART2, ersteKennung, "art", "rahmen"),
        true)
    D.Waehlen(ersteKennung)
    local beiRahmen = Angeboten()
    pruefe("10 aggro wird bei art=rahmen NICHT angeboten",
        beiRahmen["aggro"], true)
    pruefe("10 stufe wird bei art=rahmen angeboten", beiRahmen["stufe"], nil)

    -- "aggro" wird von Module/Aggro.lua angemeldet und von
    -- V.QuellenNachziehen in V.FELDER nachgetragen. Steht sie dort
    -- nicht, weist V.Setzen sie ab -- genau das prüft diese Zeile.
    laeuft("10 Quelle aggro wählen", quellwahl.Klicken, quellwahl, "aggro")
    pruefe("10 neue Quelle nicht gespeichert",
        V.Finden(ART2, ersteKennung).quelle, "aggro")

    -- EINE GESPEICHERTE QUELLE, DIE NICHT PASST, BLEIBT WAEHLBAR.
    -- Sonst zeigte F.Liste einen Wert an, den sie nicht anbietet, und
    -- der Nutzer käme von ihm nicht mehr weg.
    pruefe("10 Art zurück auf text", V.Setzen(ART2, ersteKennung, "art", "text"),
        true)
    D.Waehlen(ersteKennung)
    pruefe("10 die gespeicherte Quelle fehlt in der Liste",
        Angeboten()["aggro"], true)
end

-------------------------------------------------
-- 11. Die LINKE Spalte: die Liste rollt
--
-- Bis 0.23.0 stand hier eine Hoehenmessung (D.LinksHoehe) gegen die
-- feste Zahl 372. Beides ist mit 0.24.0 hinfaellig:
--
--   * Die Spalte STAPELT nicht mehr, sie SPANNT sich. Die Knopfreihen
--     stehen am unteren Rand, das Listenfach füllt, was darüber
--     bleibt. Was eine gespannte Spalte hoch ist, rechnet die Attrappe
--     nicht aus -- Stube.Attrappe trägt bei zwei gegenueberliegenden
--     Ankern die Vorgabehoehe. Im Spiel ist es die Spaltenhoehe, hier
--     ist es 40, und eine Behauptung darauf wäre eine Behauptung
--     über die Attrappe.
--   * Die 372 war ABGESCHRIEBEN. In 0.23.0 nahm die Lupenreihe 54
--     Einheiten weg, die Zahl blieb stehen, der Lauf blieb grün --
--     und im Spiel lief die letzte Zeile aus dem Fenster. Genau der
--     Fehlerbericht des Nutzers.
--
-- Gemessen wird darum, was in der Stube wirklich zu messen ist und
-- worauf es ankommt: dass die Liste ROLLT statt zu deckeln, dass sie
-- ihre Höhe meldet, und dass die nutzbare Höhe aus ZWEI Messungen
-- kommt statt aus einer Zahl.
-------------------------------------------------
do
    local nutz = D.NutzHoehe()
    print(string.format("   links    nutzbare Höhe der Spalten %3d",
        nutz))
    wahr("11 D.NutzHoehe gibt keine brauchbare Zahl (" .. tostring(nutz)
        .. ")", type(nutz) == "number" and nutz > 140 and nutz < 440)
    -- 140 statt 200, seit 0.104.0: die Überschrift "Unitframe" und die
    -- Titelzeile der Indikator-Tafel kosten zusammen rund 60 Einheiten.
    -- Vom Nutzer am Entwurf abgenommen; die Spalten rollen. Die Stube
    -- misst das KLEINSTE Fenster (440 nutzbar).

    -- UND SIE HAENGT WIRKLICH AN DEN KOPFREIHEN: die Designer-Seite
    -- hat zwei davon (Vorlage/Masse und die Lupe), zusammen weit über
    -- 100 Einheiten. Wäre die Zahl wieder abgeschrieben, stuende hier
    -- die volle Seitenhoehe.
    local seite = F.NutzHoehe and F.NutzHoehe() or 440
    -- UND D.LinksHoehe MISST DIE SPALTE, NICHT DIE LISTE. Seit die
    -- Liste rollt, darf ihr Inhalt höher sein als die Spalte -- wer
    -- den Inhalt misst, misst die Zahl der Indikatoren. Gemessen an
    -- der Unabhaengigkeit: dreissig Indikatoren dürfen die Höhe der
    -- SPALTE nicht veraendern.
    do
        local ARTH = D.Vorlagenart()
        local h1 = D.LinksHoehe()
        for i = 1, 30 do
            V.Hinzufuegen(ARTH, {kennung = "h" .. i, art = "text",
                quelle = "fest"})
        end
        D.Auffrischen()
        local h2 = D.LinksHoehe()
        for i = 1, 30 do V.Entfernen(ARTH, "h" .. i) end
        D.Auffrischen()
        pruefe("11 die Höhe der linken Spalte hängt an der Zahl der"
            .. " Indikatoren", h2, h1)
    end

    wahr("11 D.NutzHoehe zieht die Kopfreihen nicht ab ("
        .. tostring(nutz) .. " von " .. tostring(seite) .. ")",
        nutz < seite - 100)
end

-------------------------------------------------
-- 11b. KEIN DECKEL MEHR
--
-- Bis 0.23.0 zeigte die Liste höchstens elf Zeilen und schrieb in die
-- letzte "... 2 weitere" -- der Rest war gar nicht zu erreichen. Das
-- war die offene Schuld "Seitenblaetterung" aus 0.5.0, in 0.21.0 von
-- sieben auf elf entschaerft. Seit 0.24.0 liegt die Liste in einem
-- F.Rollfach, und der Deckel ist weg.
--
-- GEMESSEN WIRD AN DER ALTEN GRENZE: zwoelf Indikatoren müssen
-- ZWOELF Zeilen geben. Mit dem alten Deckel wären es elf, und die
-- zwoelfte träge keinen Eintrag.
-------------------------------------------------
do
    local function Zeilen()
        local n = 0
        for _, z in ipairs(D.zeilen) do if z._gezeigt then n = n + 1 end end
        return n
    end

    local ARTJ = D.Vorlagenart()
    local vorher = {}
    for _, e in ipairs(V.Indikatoren(ARTJ)) do vorher[#vorher + 1] = e.kennung end
    for _, k in ipairs(vorher) do V.Entfernen(ARTJ, k) end
    D.Auffrischen()
    pruefe("11b leere Vorlage zeigt Zeilen", Zeilen(), 0)

    for i = 1, 12 do
        V.Hinzufuegen(ARTJ, {kennung = "z" .. i, art = "text",
            quelle = "fest"})
    end
    D.Auffrischen()
    pruefe("11b zwoelf Indikatoren geben nicht zwoelf Zeilen", Zeilen(), 12)

    -- UND DIE ZWOELFTE TRAEGT EINEN EINTRAG, keinen Hinweis.
    do
        local letzte = nil
        for _, z in ipairs(D.zeilen) do if z._gezeigt then letzte = z end end
        pruefe("11b die letzte Zeile trägt keinen Eintrag",
            letzte and letzte.kennung, "z12")
    end

    -- UND DIE LISTE MELDET IHRE HÖHE AN DAS ROLLFACH. Ohne das rollt
    -- sie nie, weil ihr Inhalt 1 hoch bliebe -- und genau das wäre
    -- nicht zu sehen: die Zeilen stünden trotzdem alle da, nur
    -- unerreichbar.
    do
        local halter = D.listeHalter
        wahr("11b kein Rollfach um die Liste", type(halter) == "table"
            and type(halter.Nachmessen) == "function")
        if type(halter) == "table" and halter.inhalt then
            local hoch = -(halter.inhalt._sanaY or 0)
            pruefe("11b die Liste meldet nicht zwoelf Zeilen Höhe",
                hoch, 12 * 20)
        end
    end

    -- UND NOCH EINMAL MEHR: dreissig geben dreissig.
    for i = 13, 30 do
        V.Hinzufuegen(ARTJ, {kennung = "z" .. i, art = "text",
            quelle = "fest"})
    end
    D.Auffrischen()
    pruefe("11b dreissig Indikatoren geben nicht dreissig Zeilen",
        Zeilen(), 30)

    for i = 1, 30 do V.Entfernen(ARTJ, "z" .. i) end
    for _, k in ipairs(vorher) do
        V.Hinzufuegen(ARTJ, {kennung = k, art = "text", quelle = "fest"})
    end
    D.Auffrischen()
end

-------------------------------------------------
-- 11c. DIE ARTSYMBOLE und die ausgegrauten Katalogeintraege
--
-- Zwei Wuensche aus dem Fehlerbericht des Nutzers, und beide sind nur
-- hier zu messen.
-------------------------------------------------
do
    local ARTJ = D.Vorlagenart()

    -- a) JEDE ART HAT IHRE DATEI, und sie liegt wirklich im Repo.
    --
    -- Für einen Dateipfad gibt es KEINE Existenzpruefung im Spiel
    -- (C_Texture.GetAtlasInfo gilt nur für Atlanten): SetTexture auf
    -- einen Pfad, den es nicht gibt, wirft nicht, die Fläche bleibt
    -- leer. Der einzige Schutz ist dieser Lauf -- dieselbe Lehre wie
    -- bei den Balkentexturen in 0.9.0 und den Dispelbildern in 0.20.0.
    for _, art in ipairs(I.ARTEN) do
        local name = WURZEL .. "/Media/Arten/" .. art .. "32.tga"
        local f = io.open(name, "rb")
        wahr("11c die Datei fuer die Art \"" .. art .. "\" fehlt ("
            .. art .. "32.tga)", f ~= nil)
        if f then
            -- Ein gültiger TGA-Kopf: Typ 2 (unkomprimiert, echtfarbig)
            -- an Stelle 3, und 32 Bit an Stelle 17.
            local kopf = f:read(18)
            f:close()
            if type(kopf) == "string" and #kopf >= 18 then
                pruefe("11c " .. art .. "32.tga ist kein unkomprimiertes TGA",
                    kopf:byte(3), 2)
                pruefe("11c " .. art .. "32.tga ist nicht 32 Bit",
                    kopf:byte(17), 32)
            else
                melde("11c " .. art .. "32.tga hat keinen Kopf")
            end
        end
    end

    -- b) UND DIE ZEILE ZEIGT ES. Gemessen an der Region, nicht an der
    -- Absicht: eine Zeile mit abgeschaltetem Indikator ist grau, eine
    -- mit angeschaltetem nicht -- und das Symbol folgt mit.
    do
        local vorher = {}
        for _, e in ipairs(V.Indikatoren(ARTJ)) do
            vorher[#vorher + 1] = e.kennung
        end
        for _, k in ipairs(vorher) do V.Entfernen(ARTJ, k) end
        V.Hinzufuegen(ARTJ, {kennung = "an1", art = "symbol",
            quelle = "fest", an = true})
        V.Hinzufuegen(ARTJ, {kennung = "aus1", art = "text",
            quelle = "fest", an = false})
        D.Auffrischen()

        local zAn, zAus = nil, nil
        for _, z in ipairs(D.zeilen) do
            if z._gezeigt and z.kennung == "an1" then zAn = z end
            if z._gezeigt and z.kennung == "aus1" then zAus = z end
        end
        wahr("11c die beiden Zeilen stehen nicht da",
            zAn ~= nil and zAus ~= nil)

        if zAn and zAus then
            -- EINE Zeile, nicht zwei: der zweite Text ist weg.
            pruefe("11c die Zeile hat noch einen zweiten Text",
                zAn.untenText, nil)
            wahr("11c die Zeile hat keinen Text", zAn.text ~= nil)

            -- Und der Text ist NUR der NAME -- kein "(aus)" mehr
            -- dahinter, die Farbe sagt es.
            --
            -- SEIT 0.61.0 DER ANZEIGENAME, nicht mehr die rohe
            -- Kennung: "aus1" hat keinen Katalogeintrag, bekommt also
            -- seine Kennung mit grossem Anfang. Die Kennung selbst
            -- bleibt unveraendert -- dass sie es tut, haelt die Zeile
            -- darunter fest, und das ist die wichtigere von beiden:
            -- an ihr haengen SanaDB, Vererbung und Heilvorschau.
            pruefe("11c der Text ist nicht der Anzeigename",
                zAus.text._text, "Aus1")
            pruefe("11c der Anzeigename hat die Kennung veraendert",
                zAus.kennung, "aus1")
            -- UND FUER EINEN KATALOGEINTRAG der Katalogname: das ist
            -- der ganze Zweck -- man waehlt "Dauerbuffs" und
            -- findet danach genau das wieder.
            pruefe("11c ein Katalogeintrag zeigt nicht seinen Namen",
                D.Anzeigename({kennung = "aurendauerbuffs"}),
                "Dauerbuffs")
            pruefe("11c der Umlautname kommt nicht an",
                D.Anzeigename({kennung = "faehigkeiten"}),
                "Zauberleiste")

            -- UND KEIN ANGEZEIGTER NAME SCHREIBT EINEN UMLAUT MEHR
            -- ALS ZWEI BUCHSTABEN AUS (0.61.0).
            --
            -- Gemeldet: "bitte mit Umlauten". Der Baum ist in den
            -- KOMMENTAREN gemischt, und das ist in Ordnung -- aber
            -- was auf dem Schirm steht, ist kein Kommentar. Genau
            -- dieser Unterschied ist 0.31.0 schon einmal teuer
            -- geworden ("Profil waehlen" stand so in der
            -- Oberflaeche).
            --
            -- GEPRUEFT WIRD GEGEN EINE LISTE BEKANNTER WOERTER und
            -- nicht gegen das Muster "ae" an sich: "Maelstrom" und
            -- "Duell" sind richtig geschrieben, ein Riegel auf die
            -- blosse Buchstabenfolge waere also falsch und
            -- obendrein nicht abzustellen.
            local ASCII_UMLAUT = {"Faehig", "Flaeche", "Groesse",
                "Hoehe", "Portraet", "Zaehler", "waehl", "Rueck",
                "ueber", "Staerke", "Maße"}
            local function Roh(text, wo)
                if type(text) ~= "string" then return end
                for _, w in ipairs(ASCII_UMLAUT) do
                    if text:find(w, 1, true) and w ~= "Maße" then
                        melde("11c " .. wo .. " schreibt einen Umlaut"
                            .. " aus: \"" .. text .. "\" (" .. w .. ")")
                    end
                end
            end
            for art, name in pairs(D.ART_NAME or {}) do
                Roh(name, "der Artname \"" .. tostring(art) .. "\"")
            end
            for _, e in ipairs(D.KATALOG or {}) do
                Roh(e.name, "der Katalogname")
            end

            -- DAS SYMBOL DER ART steht da, und es ist das der RICHTIGEN
            -- Art. Ohne den zweiten Teil wäre die Behauptung auch
            -- wahr, wenn alle fünf dasselbe Bild traegen.
            wahr("11c kein Symbol an der Zeile", zAn.symbol._gezeigt == true)
            wahr("11c das Symbol ist nicht das der Art symbol",
                type(zAn.symbol._textur) == "string"
                and zAn.symbol._textur:find("symbol32%.tga") ~= nil)
            wahr("11c das Symbol ist nicht das der Art text",
                type(zAus.symbol._textur) == "string"
                and zAus.symbol._textur:find("text32%.tga") ~= nil)

            -- GRAU HEISST GRAU, und zwar heller gegen dunkler --
            -- gemessen am Unterschied und nicht an einer festen Zahl.
            local rAn = zAn.text._textFarbe and zAn.text._textFarbe[1]
            local rAus = zAus.text._textFarbe and zAus.text._textFarbe[1]
            wahr("11c die abgeschaltete Zeile ist nicht blasser",
                type(rAn) == "number" and type(rAus) == "number"
                and rAus < rAn)
            local aAn = zAn.symbol._vertex and zAn.symbol._vertex[4]
            local aAus = zAus.symbol._vertex and zAus.symbol._vertex[4]
            wahr("11c das Symbol der abgeschalteten Zeile ist nicht blasser",
                type(aAn) == "number" and type(aAus) == "number"
                and aAus < aAn)
        end

        for _, k in ipairs({"an1", "aus1"}) do V.Entfernen(ARTJ, k) end
        for _, k in ipairs(vorher) do
            V.Hinzufuegen(ARTJ, {kennung = k, art = "text", quelle = "fest"})
        end
        D.Auffrischen()
    end

    -- c) WAS SCHON ANGELEGT IST, IST IM KATALOG GESPERRT.
    --
    -- Gemessen an BEIDEN Richtungen: derselbe Eintrag vorher offen,
    -- nachher gesperrt. Nur "ist gesperrt" wäre auch wahr, wenn ALLE
    -- gesperrt wären.
    do
        local mit = nil
        for _, e in ipairs(D.KATALOG) do
            if e.vorgabe and e.vorgabe.kennung and KatalogAngeboten(e.name) then
                mit = e
                break
            end
        end
        wahr("11c kein Katalogeintrag mit Kennung gefunden", mit ~= nil)
        if mit then
            V.Entfernen(ARTJ, mit.vorgabe.kennung)
            D.Auffrischen()
            pruefe("11c " .. mit.name .. " ist gesperrt, obwohl nicht angelegt",
                D.SchonAngelegt(mit.vorgabe.kennung), false)
            pruefe("11c der Eintrag trägt aus, obwohl nicht angelegt",
                KatalogAus(mit.name), false)

            D.AusKatalog(mit.name)
            D.Auffrischen()
            pruefe("11c " .. mit.name .. " gilt nach dem Anlegen nicht als"
                .. " angelegt", D.SchonAngelegt(mit.vorgabe.kennung), true)
            pruefe("11c der Eintrag ist nach dem Anlegen nicht gesperrt",
                KatalogAus(mit.name), true)

            -- UND EIN ZWEITER KLICK LEGT NICHTS MEHR AN.
            if not KARG then
                local kat = nil
                for _, h in ipairs(D.linksFach._sanaBausteine or {}) do
                    if h.liste and type(h.liste.Klicken) == "function" then
                        kat = h.liste
                    end
                end
                if kat then
                    local vorZahl = #V.Indikatoren(ARTJ)
                    kat:Klicken(mit.name)
                    pruefe("11c der gesperrte Eintrag hat doch angelegt",
                        #V.Indikatoren(ARTJ), vorZahl)
                end
            end

            V.Entfernen(ARTJ, mit.vorgabe.kennung)
            D.Auffrischen()
        end
    end
end

-------------------------------------------------
-- 12. Der Katalog
--
-- Vier Behauptungen, und die dritte ist die wichtigste:
--
--   a) Jeder Eintrag legt wirklich einen Eintrag an.
--   b) Der angelegte Eintrag besteht V.Pruefen in JEDEM Feld.
--   c) Der Katalog legt KEINE ZWEITE WAHRHEIT an: jeder Schlüssel
--      eines Katalogeintrags ist ein Feldname aus V.FELDER (oder die
--      Kennung), und die Werte sind genau die, die danach im Eintrag
--      stehen -- der Katalog ist ein Satz Vorgaben, kein neuer Typ.
--   d) Zweimal derselbe Eintrag gibt zwei Einträge mit verschiedener
--      Kennung.
-------------------------------------------------
local nachName = {}
for _, feld in ipairs(V.FELDER) do nachName[feld.name] = feld end

pruefe("12 der Katalog ist leer", #D.KATALOG > 0, true)
-- 28 seit 0.53.0: "Ressourcenbalken" und "Klassenressourcen" sind
-- dazugekommen. 29 seit 0.54.0: dazu "Lebensbalken" -- die zehnte
-- Art hat KEINE Werksvorgabe und steht nur im Katalog, wie die
-- beiden Ressourcenarten und der Faehigkeitenbalken. Die Schleife
-- weiter unten prüft sie generisch mit -- jedes Feld gegen
-- V.Pruefen, jeder Schlüssel gegen V.FELDER und jede Vorgabe gegen
-- den angelegten Eintrag; darum steht hier keine zweite, eigene
-- Behauptung über die drei.
-- 33 seit 0.75.0: das Erholt-Symbol. 34 seit 0.87.0 (Porträt 3D),
-- 43 seit 0.88.0 (sechs Zustandsquellen in sieben Einträgen, zwei
-- defensive Aurengruppen).
pruefe("12 Zahl der Katalogeinträge", #D.KATALOG, 67)  -- 67 seit 0.168.32: Totem 1-4, Sprachchat, Ehrenstufe, Kampfzahlen; 60 seit 0.168.28: Assistent, Haupttank, Hauptassistent; 57 seit 0.168.27: Private Aura 1 und 2; 55 seit 0.168.26: Kontrollverlust (Symbol, Rand); 53 seit 0.162.0: Bedrohung (Prozent); 52 seit 0.161.0: Übernommen (Rand, Fläche); 50 seit 0.150.0: Besitzer des Begleiters, Name mit Besitzer; 48 seit 0.145.0: Boss-Debuffs; 47 seit 0.143.0: Manaampel;  -- 46 seit 0.123.0: Gesundheitswarnung

-- UND DER EINE EINTRAG, AUF DEN ES ANKOMMT (0.51.0): „Auren:
-- Dauerbuffs“ ist nur dann einer, wenn er nurEigene = false
-- trägt. Ausdauer kommt vom Priester nebenan; mit der Vorgabe
-- true (Filter HELPFUL|PLAYER) zeigte der Indikator nie einen
-- fremden Buff -- und das ist genau der Fehler, den der Eintrag
-- dem Nutzer abnehmen soll. Eine Behauptung auf den NAMEN allein
-- wäre auch wahr, wenn der Eintrag nichts weiter taete als ein
-- zweiter gewoehnlicher Buff-Indikator zu sein.
do
    local dauer = nil
    for _, e in ipairs(D.KATALOG) do
        if e.vorgabe and e.vorgabe.kennung == "aurendauerbuffs" then
            dauer = e
        end
    end
    wahr("12 der Katalogeintrag \"Auren: Dauerbuffs\" fehlt",
        dauer ~= nil)
    if dauer then
        local v = dauer.vorgabe
        pruefe("12 Dauerbuffs: falsche Art", v.art, "auren")
        pruefe("12 Dauerbuffs: falsche Quelle", v.quelle, "aurenBuffs")
        pruefe("12 Dauerbuffs zeigen nur eigene Auren",
            v.nurEigene, false)
        pruefe("12 Dauerbuffs zeigen eine Restzeit, die es nicht gibt",
            v.laufzeit, false)
        -- UND DIE GEGENRICHTUNG: der gewöhnliche Buff-Indikator
        -- bleibt bei der Vorgabe. Ohne diese Zeile wäre
        -- „nurEigene überall false“ genauso grün.
        local normal = nil
        for _, e in ipairs(D.KATALOG) do
            if e.vorgabe and e.vorgabe.kennung == "aurenbuffs" then
                normal = e
            end
        end
        wahr("12 der Katalogeintrag \"Auren: Buffs\" fehlt",
            normal ~= nil)
        if normal then
            pruefe("12 der gewöhnliche Buff-Indikator setzt nurEigene",
                normal.vorgabe.nurEigene, nil)
        end
    end
end

-- Eine EIGENE, leere Vorlage für den Katalogtest: die Spielervorlage
-- trägt schon Indikatoren, und dann wäre "der Eintrag ist angelegt"
-- von "der Eintrag war schon da" nicht zu unterscheiden.
local KAT = "fokus"
do
    local liste = V.Indikatoren(KAT)
    for i = #liste, 1, -1 do V.Entfernen(KAT, liste[i].kennung) end
    pruefe("12 Vorlage " .. KAT .. " nicht leer", #V.Indikatoren(KAT), 0)
end

-- Auf die leere Vorlage schalten, damit AusKatalog dort anlegt. Die
-- Vorlagenliste aus Abschnitt 8 ist noch da -- derselbe Weg wie im
-- Spiel, nicht ein Griff in einen inneren Wert (D.Vorlagenart ist nur
-- lesbar).
-- NICHT im kargen Fall: dort ist die Liste ein Knopf, der
-- weiterschaltet, und Klicken(wert) trifft keinen Eintrag -- jede
-- Attrappe trägt die Methode, auch die, die kein Menü hat.
if not KARG and wahl then
    laeuft("12 auf " .. KAT .. " schalten", wahl.Klicken, wahl, KAT)
    pruefe("12 nicht auf " .. KAT .. " gewechselt", D.Vorlagenart(), KAT)
end

if D.Vorlagenart() ~= KAT then
    print("   | karg: ohne Auswahlliste bleibt der Katalogtest auf "
        .. tostring(D.Vorlagenart()))
end
local KAT2 = D.Vorlagenart()
do
    local liste = V.Indikatoren(KAT2)
    for i = #liste, 1, -1 do V.Entfernen(KAT2, liste[i].kennung) end
end

for _, e in ipairs(D.KATALOG) do
    -- c) Keine zweite Wahrheit: jeder Schlüssel ist ein Feldname.
    for schluessel in pairs(e.vorgabe) do
        if schluessel ~= "kennung" then
            wahr("12 " .. e.name .. ": \"" .. tostring(schluessel)
                .. "\" ist kein Feld aus V.FELDER",
                nachName[schluessel] ~= nil)
        end
    end

    local vorher = #V.Indikatoren(KAT2)
    local neu = D.AusKatalog(e.name)
    -- a) Angelegt.
    wahr("12 " .. e.name .. ": nichts angelegt", type(neu) == "table")
    if type(neu) == "table" then
        pruefe("12 " .. e.name .. ": Liste nicht gewachsen",
            #V.Indikatoren(KAT2), vorher + 1)
        -- Der Katalog WAEHLT das Angelegte: wer etwas anlegt, will es
        -- gleich bearbeiten.
        pruefe("12 " .. e.name .. ": nicht gewählt",
            D.Gewaehlt(), neu.kennung)

        -- b) Jedes Feld besteht V.Pruefen.
        for _, feld in ipairs(V.FELDER) do
            wahr("12 " .. e.name .. ": Feld " .. feld.name
                .. " besteht V.Pruefen nicht",
                V.Pruefen(feld, neu[feld.name]))
        end

        -- c) Und die Vorgaben stehen wirklich drin.
        --
        -- NACH DER FELDART UND NICHT NACH DEM NAMEN (0.63.0). Bis
        -- dahin stand hier `schluessel ~= "farbe"`, und das ging gut,
        -- solange ein Katalogeintrag genau EIN Farbfeld tragen konnte.
        -- V.Hinzufuegen kopiert aber jedes Feld der Art "farbe" -- der
        -- Eintrag bekommt also eine eigene Tabelle, und ein Vergleich
        -- auf Gleichheit schlaegt fehl. Mit dem Hintergrund kam
        -- "randFarbe" dazu und hat es aufgedeckt.
        --
        -- Ueber die ART gefragt deckt der Riegel jedes kuenftige
        -- Farbfeld mit ab, statt beim naechsten einen zweiten Namen zu
        -- brauchen.
        for schluessel, wert in pairs(e.vorgabe) do
            local beschreibung = nachName[schluessel]
            local istFarbe = beschreibung and beschreibung.art == "farbe"
            if schluessel ~= "kennung" and not istFarbe then
                pruefe("12 " .. e.name .. ": " .. schluessel
                    .. " nicht übernommen", neu[schluessel], wert)
            end
        end
        -- UND DIE FARBEN KANALWEISE, alle, die der Eintrag traegt.
        for schluessel, wert in pairs(e.vorgabe) do
            local beschreibung = nachName[schluessel]
            if beschreibung and beschreibung.art == "farbe"
                and type(wert) == "table" then
                wahr("12 " .. e.name .. ": " .. schluessel
                    .. " ist keine Tabelle im Eintrag",
                    type(neu[schluessel]) == "table")
                if type(neu[schluessel]) == "table" then
                    for i = 1, 3 do
                        pruefe("12 " .. e.name .. ": " .. schluessel
                            .. " Kanal " .. i,
                            neu[schluessel][i], wert[i])
                    end
                    -- UND ES IST EINE KOPIE, keine geteilte Tabelle:
                    -- sonst faerbte ein Zug am Farbwaehler jeden
                    -- weiteren Eintrag aus demselben Katalogeintrag
                    -- gleich mit.
                    wahr("12 " .. e.name .. ": " .. schluessel
                        .. " teilt die Tabelle mit dem Katalog",
                        neu[schluessel] ~= wert)
                end
            end
        end
    end
end

-- d) Zweimal derselbe Eintrag: zwei Einträge, zwei Kennungen.
do
    local erster = D.AusKatalog("Namenstext")
    local zweiter = D.AusKatalog("Namenstext")
    wahr("12 zweimal Namenstext gibt nur einen Eintrag",
        type(erster) == "table" and type(zweiter) == "table")
    if type(erster) == "table" and type(zweiter) == "table" then
        wahr("12 zweimal Namenstext gibt dieselbe Kennung",
            erster.kennung ~= zweiter.kennung)
    end
end

-- Ein Name, den es nicht gibt, legt nichts an.
do
    local vorher = #V.Indikatoren(KAT2)
    pruefe("12 ein erfundener Katalogname legt an",
        D.AusKatalog("gibtsnicht"), nil)
    pruefe("12 nach dem erfundenen Namen ist die Liste gewachsen",
        #V.Indikatoren(KAT2), vorher)
end

-- UND DIE LISTE IM DESIGNER bietet genau die tauglichen Einträge an.
if not KARG then
    local kat = nil
    for _, h in ipairs(D.linksFach._sanaBausteine or {}) do
        if h.liste and type(h.liste.Angebot) == "function" then kat = h.liste end
    end
    if not kat then
        melde("12 die Katalogliste ist nicht gefunden")
    else
        local angeboten = {}
        for _, e in ipairs(kat:Angebot()) do angeboten[e.wert] = true end
        for _, e in ipairs(D.KATALOG) do
            wahr("12 der Katalog bietet \"" .. e.name .. "\" nicht an",
                angeboten[e.name] == true)
        end

        -- 12b. ALPHABETISCH SORTIERT (0.60.0)
        --
        -- Auf Wunsch des Nutzers. Geprueft wird die ANZEIGE, nicht die
        -- Tabelle KATALOG -- die bleibt thematisch gruppiert, weil sich
        -- der Quelltext so besser liest.
        do
            local liste = kat:Angebot()
            -- KEIN EINTRAG GEHT VERLOREN. table.sort mit einer
            -- fehlerhaften Vergleichsfunktion wirft in Lua nicht
            -- immer -- es kann auch still eine kaputte Reihenfolge
            -- liefern. Die Zahl ist der billigste Riegel dagegen.
            local taugen = 0
            for _, e in ipairs(D.KATALOG) do
                if angeboten[e.name] then taugen = taugen + 1 end
            end
            pruefe("12b die Sortierung verliert Eintraege",
                #liste, taugen)

            -- JE GRUPPE SORTIERT, seit 0.168.29: der Katalog steht in
            -- Untermenüs, und das Alphabet gilt innerhalb einer Gruppe.
            -- Je Gruppe die Einträge in der Reihenfolge des Aufbaus.
            local function Gruppiert(aufbau)
                local namen, fach = {}, {}
                for _, e in ipairs(aufbau) do
                    if e.art == "gruppe" then
                        namen[#namen + 1] = e.text
                        fach[e.text] = {rollhoehe = e.rollhoehe}
                    elseif e.art == "eintrag" then
                        local g = e.gruppe or "?"
                        fach[g] = fach[g] or {}
                        fach[g][#fach[g] + 1] = e
                    end
                end
                return namen, fach
            end
            local namen, fach = Gruppiert(kat:Aufbau())
            for _, g in ipairs(namen) do
                local voriger = nil
                for _, e in ipairs(fach[g]) do
                    local jetzt = D.Sortierschluessel(e.wert)
                    if voriger and jetzt < voriger then
                        melde("12b die Gruppe " .. g .. " ist nicht sortiert: \""
                            .. tostring(e.wert) .. "\" steht hinter \""
                            .. tostring(voriger) .. "\"")
                    end
                    voriger = jetzt
                end
            end

            -- 12c. UNTERMENUES (0.168.29). Gemeldet mit Bild: der
            -- Katalog war höher als ein FHD-Bildschirm.
            pruefe("12c ein Eintrag steht ausserhalb jeder Gruppe",
                fach["?"], nil)
            wahr("12c der Katalog hat keine Untermenüs", #namen >= 2)
            local stelle = 0
            for _, g in ipairs(namen) do
                -- Die Reihenfolge ist die von D.KATALOG_GRUPPEN.
                local gefunden = nil
                for i, soll in ipairs(D.KATALOG_GRUPPEN) do
                    if soll == g then gefunden = i end
                end
                wahr("12c unbekannte Gruppe im Menü: " .. tostring(g), gefunden ~= nil)
                if gefunden then
                    wahr("12c die Gruppe " .. g .. " steht nicht in der Reihenfolge",
                        gefunden > stelle)
                    stelle = gefunden
                end
                wahr("12c die Gruppe " .. g .. " ist leer", #fach[g] > 0)
                pruefe("12c die Gruppe " .. g .. " rollt nicht",
                    fach[g].rollhoehe, F.ROLLHOEHE)
                -- DER GRUND DER GANZEN SACHE: keine Gruppe ist höher
                -- als die Rollgrenze. 20 je Zeile ist Blizzards Mass.
                wahr("12c die Gruppe " .. g .. " hat " .. #fach[g]
                    .. " Einträge -- mehr, als ohne Rollen passen",
                    #fach[g] * 20 <= F.ROLLHOEHE)
            end
            -- JEDER KATALOGEINTRAG NENNT EINE BEKANNTE GRUPPE.
            local bekannt = {}
            for _, g in ipairs(D.KATALOG_GRUPPEN) do bekannt[g] = true end
            for _, e in ipairs(D.KATALOG) do
                wahr("12c " .. tostring(e.name) .. " hat keine bekannte Gruppe ("
                    .. tostring(e.gruppe) .. ")", bekannt[e.gruppe] == true)
            end
            -- UND EINER OHNE GRUPPE VERSCHWINDET NICHT.
            do
                D.KATALOG[#D.KATALOG + 1] = {name = "Ohne Gruppe",
                    vorgabe = {kennung = "probeohne", art = "text", quelle = "name"}}
                local n2, f2 = Gruppiert(kat:Aufbau())
                D.KATALOG[#D.KATALOG] = nil
                local da = false
                for _, e in ipairs(f2["Weitere"] or {}) do
                    if e.wert == "Ohne Gruppe" then da = true end
                end
                wahr("12c ein Eintrag ohne Gruppe ist aus dem Menü verschwunden", da)
            end

            -- UND SIE IST WIRKLICH UMGEORDNET: stuende die Liste noch
            -- in der Reihenfolge der Tabelle, waere die Schleife oben
            -- genau dann gruen, wenn die Tabelle zufaellig sortiert
            -- ist -- und eine Behauptung, die auf einen Zufall baut,
            -- faellt beim naechsten neuen Eintrag um.
            local wieTabelle = true
            local i = 0
            for _, e in ipairs(D.KATALOG) do
                if angeboten[e.name] then
                    i = i + 1
                    if liste[i] and liste[i].wert ~= e.name then
                        wieTabelle = false
                    end
                end
            end
            wahr("12b die Liste steht noch in der Tabellenreihenfolge"
                .. " -- dann sagt der Sortierriegel nichts",
                not wieTabelle)

            -- DER SCHLUESSEL BEHANDELT UMLAUTE nach DIN 5007-1: der
            -- Umlaut zaehlt wie sein Grundbuchstabe. Ohne das sortiert
            -- Lua bytweise, und ein "ue" mit Umlaut liegt hinter JEDEM
            -- ASCII-Buchstaben -- "Anfuehrersymbol" landete damit
            -- hinter "Zielzaehler".
            pruefe("12b der Sortierschluessel laesst das a-Umlaut stehen",
                D.Sortierschluessel("Zielzähler"), "zielzahler")
            pruefe("12b der Sortierschluessel laesst das u-Umlaut stehen",
                D.Sortierschluessel("Anführer"), "anfuhrer")
            pruefe("12b der Sortierschluessel kennt das scharfe s nicht",
                D.Sortierschluessel("Straße"), "strasse")
            -- UND DIE FOLGE DARAUS, am lebenden Vergleich: mit
            -- Umlaut sortiert sich das Wort VOR "Zielzaehler", ohne
            -- Schluessel dahinter.
            wahr("12b ein Umlautwort sortiert sich hinter z",
                D.Sortierschluessel("Über")
                    < D.Sortierschluessel("Zielzähler"))

            -- UND JETZT AN ECHTEN DATEN, und das ist der Punkt:
            -- KEINER der heutigen Katalognamen unterscheidet sich
            -- erst am Umlaut, die Sortierung sieht mit und ohne
            -- Schluessel also gleich aus. Eine Gegenprobe, die den
            -- Schluessel herausnahm, blieb darum STUMM -- die
            -- Behauptung war nur so stark wie ihre Daten.
            --
            -- Also stellt der Lauf sich die Daten her: ein Eintrag,
            -- der sich NUR am Umlaut einordnet. Bytweise landete er
            -- hinter allem, nach DIN zwischen "Stufe" und
            -- "Zielzaehler".
            do
                local probe = {name = "Überschrift", gruppe = "Texte",
                    vorgabe = {kennung = "probeumlaut", art = "text",
                               quelle = "name"}}
                D.KATALOG[#D.KATALOG + 1] = probe
                -- NUR DIE GRUPPE, in der er steht (0.168.29).
                local _, f3 = Gruppiert(kat:Aufbau())
                local mit = f3["Texte"] or {}
                D.KATALOG[#D.KATALOG] = nil

                local platz = nil
                for i, e in ipairs(mit) do
                    if e.wert == probe.name then platz = i end
                end
                wahr("12b der Probeeintrag kommt nicht in der Liste an",
                    platz ~= nil)
                if platz then
                    wahr("12b der Umlauteintrag steht ganz hinten --"
                        .. " dann sortiert die Liste bytweise",
                        platz < #mit)
                    local davor = mit[platz - 1]
                    local danach = mit[platz + 1]
                    wahr("12b der Umlauteintrag steht an der falschen"
                        .. " Stelle (" .. tostring(davor and davor.wert)
                        .. " | " .. probe.name .. " | "
                        .. tostring(danach and danach.wert) .. ")",
                        (not davor or D.Sortierschluessel(davor.wert)
                            < D.Sortierschluessel(probe.name))
                        and (not danach or D.Sortierschluessel(probe.name)
                            < D.Sortierschluessel(danach.wert)))
                end
            end
        end
        -- Und ein Klick darauf legt an -- derselbe Weg wie im Spiel,
        -- nicht über D.AusKatalog.
        --
        -- VORHER WEGRAEUMEN, was dieser Eintrag schon angelegt hat:
        -- seit 0.24.0 ist ein Katalogeintrag GESPERRT, sobald seine
        -- Kennung in der Vorlage steht, und die Schleife darüber hat
        -- jeden Eintrag einmal angelegt. Ohne das Wegraeumen maesse
        -- dieser Klick die Sperre und nicht das Anlegen -- und genau
        -- das hat der erste Lauf nach der Änderung gemeldet.
        for _, e in ipairs(D.KATALOG) do
            if e.name == "Kampfsymbol" and e.vorgabe and e.vorgabe.kennung then
                V.Entfernen(D.Vorlagenart(), e.vorgabe.kennung)
            end
        end
        D.Auffrischen()
        local vorher = #V.Indikatoren(D.Vorlagenart())
        laeuft("12 Katalogeintrag anklicken", kat.Klicken, kat, "Kampfsymbol")
        pruefe("12 der Klick hat nichts angelegt",
            #V.Indikatoren(D.Vorlagenart()), vorher + 1)
    end
end

-------------------------------------------------
-- 13. Schieberegler statt Zahlenfelder
--
-- x, y, breite und höhe sind F.Regler, und zwar mit Schrittweite 1.
-- Drei Behauptungen:
--
--   a) Es ist wirklich ein Regler (im kargen Fall der Rückfall mit
--      minus/plus), kein Eingabefeld.
--   b) Die STUFENZAHL, die bei Init ankommt, ist (max - min) / 1 --
--      also die Zahl der Stufen und nicht die Schrittweite. Mit 1200
--      bei -600 bis 600 ist die Schrittweite belegt 1.
--   c) Der Regler schreibt GENAU den Wert, der auch vorher im Feld
--      stand -- auch einen ungeraden. Eine gröbere Schrittweite würde
--      ihn rasten, und der mit der Maus gezogene Platz wäre weg.
-------------------------------------------------
do
    local liste = V.Indikatoren(D.Vorlagenart())
    local kennung = liste[1] and liste[1].kennung
    if not kennung then
        melde("13 kein Indikator zum Prüfen")
    else
        V.Setzen(D.Vorlagenart(), kennung, "art", "text")
        D.Waehlen(kennung)

        local FELDER = {
            {reihe = "versatz", seite = "links", feld = "x", stufen = 1200},
            {reihe = "versatz", seite = "rechts", feld = "y", stufen = 1200},
            {reihe = "masse", seite = "links", feld = "breite", stufen = 600},
            {reihe = "masse", seite = "rechts", feld = "hoehe", stufen = 600},
        }
        for _, f in ipairs(FELDER) do
            local reiheF = D.ReiheMit(f.reihe)
                local halter = reiheF and reiheF[f.seite]
            if not halter then
                melde("13 " .. f.feld .. ": Baustein fehlt")
            else
                -- a) Ein Regler, kein Feld. F.Feld setzt halter.kasten
                -- (das Eingabefeld); F.Regler setzt halter.regler oder
                -- im Rückfall halter.minus/halter.plus.
                pruefe("13 " .. f.feld .. " ist ein Eingabefeld",
                    halter.kasten, nil)
                wahr("13 " .. f.feld .. " ist kein Regler",
                    halter.regler ~= nil
                        or (halter.minus ~= nil and halter.plus ~= nil))

                if halter.regler then
                    -- b) DIE SCHRITTWEITE, und zwar am Regler selbst.
                    -- Bis 0.35.0 stand hier die Stufenzahl, die
                    -- MinimalSliderWithSteppersMixin:Init bekam;
                    -- seit der Regler ohne Vorlage gebaut wird, ist
                    -- die Schrittweite das, was gesetzt wird --
                    -- dieselbe Aussage, eine Rechnung weniger.
                    local spanne = halter.regler._max - halter.regler._min
                    pruefe("13 " .. f.feld .. ": Schrittweite am Regler",
                        halter.regler._schrittweite, spanne / f.stufen)
                    -- c) Derselbe Wert, auch ungerade.
                    local soll = (f.feld == "x" or f.feld == "y") and 37 or 41
                    laeuft("13 " .. f.feld .. " über den Regler stellen",
                        halter.regler.SetValue, halter.regler, soll)
                    pruefe("13 " .. f.feld .. ": der Regler schreibt nicht"
                        .. " denselben Wert",
                        V.Finden(D.Vorlagenart(), kennung)[f.feld], soll)
                    -- Und ein Auffrischen darf ihn nicht verändern --
                    -- das ist der Fall, in dem eine gröbere
                    -- Schrittweite den gezogenen Platz verlöre.
                    D.Auffrischen()
                    D.Waehlen(kennung)
                    pruefe("13 " .. f.feld .. ": Auffrischen hat gerastet",
                        V.Finden(D.Vorlagenart(), kennung)[f.feld], soll)
                end
            end
        end
    end
end

-- UND DIE GRENZEN DER KNOPFMASSE KOMMEN AUS Kern/Vorlage.lua.
-- Gemessen am VERHALTEN und nicht an einem Rückgabewert: eine
-- Funktion, die V.MASSE_GRENZEN zurückgibt, wäre mit sich selbst
-- einig, auch wenn die Vorschau vier eigene Zahlen benutzt.
do
    local art = D.Vorlagenart()
    local alt = V.MASSE_GRENZEN.breite
    V.MASSE_GRENZEN.breite = {40, 120}
    -- Roh in die Vorlage, nicht über V.MassSetzen: das würde die
    -- neue Grenze ja gerade abweisen. Gemessen wird, ob die VORSCHAU
    -- auf die neue Grenze klemmt.
    local v = V.Holen(art)
    v.breite = 300
    D.Auffrischen()
    pruefe("13 die Vorschau klemmt nicht auf V.MASSE_GRENZEN",
        D.vorschau:GetWidth(), 120)
    V.MASSE_GRENZEN.breite = alt
    v.breite = 100
    D.Auffrischen()
end

-- UND DAS ZIEHEN GEHT WEITER, und die Regler gehen mit: nach einem Zug
-- steht im Regler derselbe Wert wie in der Vorlage. Abschnitt 4 prüft
-- die Rechnung des Zugs; hier geht es nur darum, dass der Regler
-- nachzieht.
do
    local art = D.Vorlagenart()
    local liste = V.Indikatoren(art)
    local kennung = liste[1] and liste[1].kennung
    if kennung then
        V.Setzen(art, kennung, "anker", "TOPLEFT")
        V.Setzen(art, kennung, "x", 13)
        V.Setzen(art, kennung, "y", -7)
        D.Auffrischen()
        D.Waehlen(kennung)
        -- UEBER DEN NAMEN, nicht ueber die Nummer (0.77.0): bis dahin
        -- stand hier D.reihen[8], und als die Reihen umsortiert
        -- wurden, pruefte das den Breitenregler. Und OHNE "wenn es
        -- ihn gibt": eine fehlende Reihe waere sonst gruen.
        local versatz = D.ReiheMit("versatz")
        pruefe("13 keine Reihe versatz", versatz ~= nil, true)
        local halter = versatz and versatz.links
        pruefe("13 die Reihe versatz hat keinen X-Regler",
            halter ~= nil and halter.regler ~= nil, true)
        if halter and halter.regler then
            pruefe("13 der Regler folgt dem Wert nicht",
                halter.regler._wert, 13)
        end
        local rechts = versatz and versatz.rechts
        pruefe("13 die Reihe versatz hat keinen Y-Regler",
            rechts ~= nil and rechts.regler ~= nil, true)
        if rechts and rechts.regler then
            pruefe("13 der Y-Regler folgt dem Wert nicht",
                rechts.regler._wert, -7)
        end
        -- Der Griff auf der Vorschau ist noch da und noch verbunden.
        local griff = nil
        for _, g in ipairs(D.griffe) do
            if g.kennung == kennung then griff = g end
        end
        wahr("13 nach den Reglern gibt es keinen Greifrahmen mehr",
            griff ~= nil)
        if griff then
            wahr("13 der Greifrahmen hat kein Zugskript mehr",
                type(griff:GetScript("OnDragStart")) == "function"
                    and type(griff:GetScript("OnDragStop")) == "function")
        end
    end
end

-------------------------------------------------
-- 13b. WAS KEINEN TEXT TRAEGT, BEKOMMT KEINEN GESETZT
--
-- I.Fuellen steigt für jede Art ausser "text" aus. Das war bis
-- 0.19.0 von keiner Behauptung gedeckt -- eine Gegenprobe, die diese
-- Zeile entfernte, lief grün durch. Im Spiel ist sie ein Lua-Fehler:
-- eine Texture hat kein SetText, ein Frame auch nicht. In der Stube
-- fällt jeder unbekannte Verbname an den Mitschreiber und gibt eine
-- Funktion zurück -- genau der Fall "eine Attrappe, die mehr kann als
-- das Spiel". Gemessen wird darum am _text der Region: SetText und
-- SetFormattedText sind in der Stube eigene Methoden und setzen ihn
-- (sie stehen NICHT in _rufe).
--
-- Mit der fuenften Art ist die Zeile wichtiger geworden: ein
-- Aurenindikator ist eine Hülle mit Kästchen und hat gar keine
-- Textregion.
-------------------------------------------------
do
    local ARTEN = {"symbol", "kasten", "rahmen", "auren"}
    local liste = V.Indikatoren(D.Vorlagenart())
    local kennung = liste[1] and liste[1].kennung
    if not kennung then
        melde("13b kein Indikator zum Prüfen")
    else
        for _, art in ipairs(ARTEN) do
            local vorgabe = (art == "auren") and "aurenBuffs" or "fest"
            laeuft("13b Quelle stellen", V.Setzen, D.Vorlagenart(), kennung,
                "quelle", vorgabe)
            if not V.Setzen(D.Vorlagenart(), kennung, "art", art) then
                melde("13b Art " .. art .. " nicht zu stellen")
            else
                D.Auffrischen()
                for _, t in ipairs(D.teile) do
                    if t.kennung == kennung and t.region then
                        pruefe("13b " .. art .. ": es wurde Text gesetzt",
                            t.region._text, nil)
                    end
                end
            end
        end
        -- GEGENPROBE: ein TEXT bekommt sehr wohl einen. Ohne sie wäre
        -- die Schleife oben auch grün, wenn I.Fuellen gar nichts mehr
        -- setzt.
        laeuft("13b zurück auf Text", V.Setzen, D.Vorlagenart(), kennung,
            "art", "text")
        laeuft("13b Quelle name", V.Setzen, D.Vorlagenart(), kennung,
            "quelle", "name")
        D.Auffrischen()
        local gesetzt = false
        for _, t in ipairs(D.teile) do
            if t.kennung == kennung and t.region then
                if type(t.region._text) == "string" and t.region._text ~= "" then
                    gesetzt = true
                end
            end
        end
        wahr("13b ein Textindikator bekommt keinen Text", gesetzt)
    end
end

-------------------------------------------------
-- 14. DIE FUENFTE ART: Auren im Designer
--
-- Fünf Behauptungen, und jede hat ihren Grund:
--
--   a) Die drei Katalogeintraege legen Aurenindikatoren an, und die
--      drei Aurenquellen stehen für art == "auren" zur Wahl -- und
--      KEINE der alten.
--   b) Jede Lasche schaltet die Fächer um. Ohne diese Zeile wäre
--      "die Laschen sind da" auch wahr, wenn sie nichts taeten -- der
--      alte TabSystem-Fund in diesem Projekt.
--   c) Jede Lasche und jede der drei Quellen passt in die 372
--      Einheiten der rechten Spalte. GEMESSEN, nicht gerechnet.
--   d) Das Ziehen auf der Vorschau schreibt x/y DES RICHTIGEN
--      Eintrags -- die Vorschau zeigt ein Raster aus Kästchen, keinen
--      echten Behälter.
--   e) Im kargen Fall (KARG=1) sind die Laschen ein Knopf, der
--      durchschaltet -- und er schaltet wirklich.
-------------------------------------------------
do
    local ART = D.Vorlagenart()
    -- Aufraeumen: die drei Vorgabe-Indikatoren liegen schon in der
    -- Vorlage (Module/Auren.lua legt sie einmal). Gearbeitet wird mit
    -- einem frischen aus dem Katalog.
    local neuB = D.AusKatalog("Buffs")
    wahr("14 Katalogeintrag \"Auren: Buffs\" legt nichts an",
        type(neuB) == "table")
    local neuD = D.AusKatalog("Debuffs")
    local neuE = D.AusKatalog("Bannbare Debuffs")
    wahr("14 Katalogeintrag Debuffs legt nichts an", type(neuD) == "table")
    wahr("14 Katalogeintrag Entfernbar legt nichts an", type(neuE) == "table")

    if type(neuB) == "table" then
        pruefe("14 der Katalogeintrag legt keine Aurenart an", neuB.art,
            "auren")
        pruefe("14 der Katalogeintrag legt die falsche Quelle an",
            neuB.quelle, "aurenBuffs")

        -- a) DIE QUELLENLISTE für art == "auren" nennt GENAU die drei.
        D.Waehlen(neuB.kennung)
        local angeboten = {}
        for _, e in ipairs(D.QuellenListe()()) do angeboten[e.wert] = true end
        for _, q in ipairs({"aurenBuffs", "aurenDebuffs",
                            "aurenEntfernbar"}) do
            pruefe("14 die Quelle " .. q .. " wird nicht angeboten",
                angeboten[q], true)
        end
        for _, q in ipairs({"fest", "name", "leben", "aggro"}) do
            pruefe("14 die alte Quelle " .. q .. " wird doch angeboten",
                angeboten[q], nil)
        end

        -- b) + c) JEDE LASCHE SCHALTET UM UND PASST.
        local laschen = D.ReiheMit("laschen")
        wahr("14 keine Laschenreihe", laschen ~= nil and laschen.links ~= nil)
        local halter = laschen and laschen.links
        wahr("14 die Laschenreihe gilt nicht für einen Aurenindikator",
            halter and halter:IsShown())

        -- SEIT 0.35.0 GIBT ES NUR NOCH EINEN WEG, und in BEIDEN
        -- Welten denselben: eine Reihe aus Knöpfen, einer je Lasche.
        -- Vorher stand hier eine Verzweigung nach KARG -- Blizzards
        -- TabSystemTemplate gegen einen Durchschaltknopf. Dass sie
        -- weg ist, IST der Fortschritt.
        pruefe("14 DIE LASCHEN NEHMEN WIEDER EINE BLIZZARD-VORLAGE",
            halter and halter.system, nil)
        wahr("14 die Laschenreihe ist nicht als solche erkennbar",
            halter and halter.laschenreihe == true)
        pruefe("14 nicht drei Laschen",
            halter and halter.knoepfe and #halter.knoepfe, 3)

        -- UND SIE IST VON F.SperrenAlle UEBERGANGEN: eine Lasche zeigt,
        -- sie ändert keine Einstellung -- auf einer GEERBTEN Vorlage
        -- muss man weiter blaettern können.
        wahr("14 die Laschen sind sperrbar",
            halter and halter._sanaKeineSperre == true)

        -- Welche Reihen zu welcher Lasche gehören. Eine Reihe, die
        -- auf ZWEI Laschen sichtbar wäre, hätte die Umschaltung
        -- nicht verstanden.
        local JE_LASCHE = {
            ["anzeige"] = {"wo", "punkt", "versatz", "aurenMasse",
                "aurenFluss", "aurenUnterKopf", "aurenUnterZiel",
                "aurenUnterSuche", "aurenBildFuer", "aurenBild",
                "aurenUnterStand"},
            ["filter"] = {"aurenFilterKopf", "aurenGrenzen"},
            ["zeit"] = {"aurenZeitKopf", "aurenZeit", "aurenWischer"},
        }

        local function Stellen(wert)
            -- DER WEG, DEN EIN KLICK NIMMT: der Knopf dieser Lasche.
            for _, k in ipairs((halter and halter.knoepfe) or {}) do
                if k.sanaWert == wert and k._skripte
                    and k._skripte.OnClick then
                    k._skripte.OnClick(k)
                    return true
                end
            end
            return false
        end

        for wert, reihen in pairs(JE_LASCHE) do
            wahr("14 die Lasche " .. wert .. " ist nicht zu stellen",
                Stellen(wert))
            -- Ihre eigenen Reihen sind da ...
            for _, name in ipairs(reihen) do
                local r = D.ReiheMit(name)
                wahr("14 " .. wert .. ": die Reihe " .. name .. " fehlt",
                    r and ((r.links and r.links:IsShown())
                           or (r.rechts and r.rechts:IsShown())))
            end
            -- ... und die der anderen Laschen nicht. DAS ist die
            -- Behauptung "die Laschen schalten um": ohne sie wäre
            -- alles gleichzeitig sichtbar und die Spalte zu hoch.
            for anderes, fremde in pairs(JE_LASCHE) do
                if anderes ~= wert then
                    for _, name in ipairs(fremde) do
                        local r = D.ReiheMit(name)
                        local sichtbar = r and
                            (((r.links and r.links:IsShown()) and true or false)
                             or ((r.rechts and r.rechts:IsShown()) and true or false))
                        pruefe("14 " .. wert .. ": die fremde Reihe "
                            .. name .. " steht noch da", sichtbar, false)
                    end
                end
            end
            -- UEBER DEN LASCHEN STEHT AUF JEDER DASSELBE (0.77.0):
            -- "Indikator an" neben der Ueberschrift. Bis 0.76.2 gab
            -- es den Haken nur auf "Anzeige".
            do
                local kopf = D.ReiheMit("inhalt")
                pruefe("14 " .. wert .. ": Indikator an fehlt über den Laschen",
                    (kopf and kopf.rechts and kopf.rechts:IsShown())
                        and true or false, true)
                -- Die Ueberschrift "Aussehen" steht NUR auf "Anzeige"
                -- (0.129.0): dort folgen Stapelrichtung, Symbolgroesse
                -- und Darstellung. Auf "Filter" und "Zeit" kaeme
                -- darunter nichts, was dazugehoert.
                local aus = D.ReiheMit("aussehen")
                pruefe("14 " .. wert .. ": Überschrift Aussehen",
                    (aus and aus.links and aus.links:IsShown())
                        and true or false, wert == "anzeige")
            end

            -- UND DIE LASCHE SIEHT GEWAEHLT AUS. Ohne diese Zeile
            -- wäre die Umschaltung auch dann grün, wenn der
            -- Auffrischer die Auswahl jedes Mal auf die erste Lasche
            -- zuruecksetzt -- der Nutzer sähe "Anzeige" und bekäme
            -- den Inhalt von "Zeit".
            if not KARG and halter and halter.system then
                D.Auffrischen()
                local gewaehlt = nil
                for nummer, e in pairs(halter.laschen or {}) do
                    if halter.system._gewaehlt == nummer then gewaehlt = e.wert end
                end
                pruefe("14 die gewählte Lasche sieht nicht gewählt aus",
                    gewaehlt, wert)
            end

            local h = Hoehe()
            SpaltePruefen("14 Lasche " .. wert, h)
            print(string.format("   auren/%-8s rechte Spalte %3d von %d",
                wert, h, Nutzbar()))
        end

        -- c2) UND JE QUELLE: der Filter trägt für "Entfernbar" sechs
        -- Haken, für die anderen zwei Felder -- die höchste der drei
        -- muss passen.
        for _, q in ipairs({"aurenBuffs", "aurenDebuffs",
                            "aurenEntfernbar"}) do
            laeuft("14 Quelle stellen", V.Setzen, ART, neuB.kennung,
                "quelle", q)
            D.Auffrischen()
            D.Waehlen(neuB.kennung)
            wahr("14 " .. q .. ": Lasche filter nicht zu stellen",
                Stellen("filter"))
            local h = Hoehe()
            SpaltePruefen("14 " .. q, h)
            print(string.format("   auren/%-16s Filter %3d von %d",
                q, h, Nutzbar()))
            -- Und die Kennungsliste steht NUR dort, wo sie erlaubt ist.
            local ein = D.ReiheMit("aurenKennungen")
            local aus = D.ReiheMit("aurenAusKennungen")
            pruefe("14 " .. q .. ": includeSpellIDs-Feld falsch sichtbar",
                (ein and ein.links and ein.links:IsShown()) and true or false,
                q == "aurenBuffs")
            pruefe("14 " .. q .. ": excludeSpellIDs-Feld falsch sichtbar",
                (aus and aus.links and aus.links:IsShown()) and true or false,
                q == "aurenDebuffs")
            -- DER SATZ ZU DEN DAUERBUFFS (0.51.0) steht bei dem Feld,
            -- das er erklärt -- also genau dort, wo includeSpellIDs
            -- steht, und sonst nirgends. Gemessen an DERSELBEN Frage
            -- wie das Feld, aber als eigene Zeile: zwei Gilt-Angaben
            -- sind zwei Fragen, und eine vergessene liesse den Satz
            -- unter den Schwaechungen stehen, wo es gar kein
            -- Kennungsfeld gibt.
            -- Die Hinweiszeile dazu ist seit 0.120.0 weg; der Satz
            -- steht im Info-Symbol von "Nur Dauerbuffs".
            pruefe("14 die Hinweiszeile der Dauerbuffs steht wieder da",
                D.ReiheMit("aurenKennungenHinweis"), nil)
            local e1 = D.ReiheMit("aurenEntfern1")
            pruefe("14 " .. q .. ": die Entfernarten falsch sichtbar",
                (e1 and e1.links and e1.links:IsShown()) and true or false,
                q == "aurenEntfernbar")
            -- DIE PROBE UND DER FARBHINWEIS (0.39.0), an derselben
            -- Frage: beide gehören zu den Entfernarten und zu keiner
            -- anderen Quelle. Ohne diese zwei Zeilen stuende ein
            -- Probeknopf auch unter den Buffs -- und er taete dort
            -- nichts, weil es keinen Dispelplatz gibt.
            local pr = D.ReiheMit("aurenDispelProbe")
            pruefe("14 " .. q .. ": der Probeknopf falsch sichtbar",
                (pr and pr.links and pr.links:IsShown()) and true or false,
                q == "aurenEntfernbar")
            local fh = D.ReiheMit("aurenDispelFarbhinweis")
            pruefe("14 " .. q .. ": der Farbhinweis falsch sichtbar",
                (fh and fh.links and fh.links:IsShown()) and true or false,
                q == "aurenEntfernbar")
            -- DIE FLUT (0.40.0), beide Teile: Haken UND Regler
            -- gehören zu den Entfernarten. Der Regler EINZELN
            -- gefragt, nicht über den Haken mit -- rechtsGilt ist
            -- eine eigene Frage, und eine vergessene liesse den
            -- Regler unter den Buffs stehen.
            local fl = D.ReiheMit("aurenFlut")
            pruefe("14 " .. q .. ": der Flut-Haken falsch sichtbar",
                (fl and fl.links and fl.links:IsShown()) and true or false,
                q == "aurenEntfernbar")
            pruefe("14 " .. q .. ": der Flut-Regler falsch sichtbar",
                (fl and fl.rechts and fl.rechts:IsShown()) and true or false,
                q == "aurenEntfernbar")
            -- DER ABSTAND GILT NUR FUER EINE GRUPPE: ein Platz trägt
            -- genau eine Aura, zwischen nichts und nichts ist kein
            -- Abstand. Die Symbolgroesse dagegen gilt für alle drei.
            wahr("14 " .. q .. ": Lasche anzeige nicht zu stellen",
                Stellen("anzeige"))
            local m = D.ReiheMit("aurenMasse")
            pruefe("14 " .. q .. ": der Abstand falsch sichtbar",
                (m and m.rechts and m.rechts:IsShown()) and true or false,
                q ~= "aurenEntfernbar")
            pruefe("14 " .. q .. ": die Symbolgröße fehlt",
                (m and m.links and m.links:IsShown()) and true or false, true)
        end
        laeuft("14 Quelle zurück", V.Setzen, ART, neuB.kennung, "quelle",
            "aurenBuffs")
        D.Auffrischen()
        D.Waehlen(neuB.kennung)

        -- c3) EIN FELD, DAS GAR NICHT DASTEHT, zeigt die VORGABE aus
        -- V.NeuerEintrag -- dasselbe, was Module/Auren.lua daraus
        -- rechnet. Stuende hier eine eigene Zahl, zeigte der Haken
        -- "Magie an", während das Modul "aus" rechnet: zwei
        -- Wahrheiten, und beide Seiten hätten eine Vorgabe.
        do
            laeuft("14 Quelle Entfernbar", V.Setzen, ART, neuB.kennung,
                "quelle", "aurenEntfernbar")
            D.Auffrischen()
            D.Waehlen(neuB.kennung)
            wahr("14 Lasche filter nicht zu stellen", Stellen("filter"))
            local e = V.Finden(ART, neuB.kennung)
            local r = D.ReiheMit("aurenEntfern1")
            local halt = r and r.links
            local function Zeigt()
                if halt and halt.haken then
                    return halt.haken._gehakt and true or false
                end
                local k = halt and halt.knopf
                local text = k and k._text
                if type(text) ~= "string" and k and k.sanaText then
                    text = k.sanaText._text
                end
                if type(text) ~= "string" then return nil end
                return text:find("[x]", 1, true) ~= nil
            end
            if e and halt then
                e.entfernMagic = nil
                D.Auffrischen()
                pruefe("14 ein fehlendes Feld zeigt nicht die Vorgabe",
                    Zeigt(), true)
                -- GEGENPROBE: auf false zeigt er aus. Ohne sie wäre
                -- die Zeile oben auch wahr, wenn der Haken immer "an"
                -- zeigte.
                e.entfernMagic = false
                D.Auffrischen()
                pruefe("14 ein abgeschaltetes Feld zeigt nicht aus",
                    Zeigt(), false)
                e.entfernMagic = true
                D.Auffrischen()
            end
            laeuft("14 Quelle zurück", V.Setzen, ART, neuB.kennung, "quelle",
                "aurenBuffs")
            D.Auffrischen()
            D.Waehlen(neuB.kennung)
        end

        -- d) DAS ZIEHEN schreibt x/y DES RICHTIGEN Eintrags. Die
        -- Vorschau zeigt ein Raster aus Kästchen -- die Frage, ob ein
        -- echter AuraContainer in einem ungeschützten Vorschaurahmen
        -- taugt, stellt sich damit gar nicht.
        wahr("14 die Lasche anzeige nicht zu stellen", Stellen("anzeige"))
        local vor2 = D.vorschau
        vor2._links, vor2._unten = 1000, 500
        vor2._breite, vor2._hoehe = 140, 46
        local gr = nil
        for _, g in ipairs(D.griffe) do
            if g.kennung == neuB.kennung and g:IsShown() then gr = g end
        end
        wahr("14 kein Greifrahmen am Aurenindikator", gr ~= nil)
        if gr and gr.teil and gr.teil.region then
            -- Das Abbild MUSS ein Raster sein, kein echter Behälter.
            pruefe("14 das Vorschauteil hat die falsche Art", gr.teil.art,
                "auren")
            wahr("14 das Vorschauteil hat keine Kästchen",
                type(gr.teil.kaestchen) == "table"
                and #gr.teil.kaestchen >= 1)

            local region = gr.teil.region
            region._breite, region._hoehe = 56, 18
            region._links, region._unten = 1000, 500
            welt.zeiger = {1000, 500}
            laeuft("14 Zug beginnt", gr._skripte.OnDragStart, gr)
            welt.zeiger = {1084, 500}
            region._links, region._unten = 1084, 528
            laeuft("14 Zug endet", gr._skripte.OnDragStop, gr)
            local e = V.Finden(ART, neuB.kennung)
            wahr("14 der Eintrag ist nach dem Zug weg", e ~= nil)
            if e then
                pruefe("14 der Zug hat den Anker nicht geschrieben",
                    e.anker, "TOPRIGHT")
                pruefe("14 der Zug hat x nicht geschrieben", e.x, 0)
                pruefe("14 der Zug hat y nicht geschrieben", e.y, 0)
            end
            -- UND NICHT DEN FALSCHEN EINTRAG: der zweite Aurenindikator
            -- liegt noch, wo er lag. Ohne diese Zeile wäre die Probe
            -- auch grün, wenn das Ziehen alle drei beschreibt.
            local eD = V.Finden(ART, neuD and neuD.kennung)
            if eD then
                pruefe("14 der Zug hat den Nachbarn mitgezogen", eD.anker,
                    "TOPLEFT")
            end
        end

        -- DAS ABBILD IST SO BREIT WIE DIE ANZEIGE IM SPIEL. Ein PLATZ
        -- trägt genau EINE Aura (der Behälter kennt dort keine
        -- Auslegung), eine GRUPPE mehrere mit Abstand dazwischen.
        -- Gemessen an der Breite der Hülle und an der Zahl der
        -- SICHTBAREN Kästchen -- der Vorrat am Teil bleibt bestehen,
        -- ein stehengebliebenes Kästchen sahe aus wie ein Symbol zu
        -- viel.
        do
            local function Abbild(kennung)
                for _, t in ipairs(D.teile) do
                    if t.kennung == kennung and t.kaestchen then return t end
                end
                return nil
            end
            -- Kern/Pixel rastet jedes Maß auf das Bildpunktgitter
            -- (eine Einheit ist 0,9333 Bildpunkte). Eine Einheit
            -- Toleranz, wie bei den Reihen oben.
            local function nahB(t2, ist, soll)
                if type(ist) ~= "number" or math.abs(ist - soll) > 1 then
                    melde(t2 .. " -> " .. tostring(ist) .. ", erwartet etwa "
                        .. soll)
                end
            end
            local function Sichtbare(t)
                local n = 0
                for _, k in ipairs(t.kaestchen) do
                    if k:IsShown() then n = n + 1 end
                end
                return n
            end
            laeuft("14 Größe auf 18", V.Setzen, ART, neuB.kennung,
                "symbolGroesse", 18)
            laeuft("14 Abstand auf 2", V.Setzen, ART, neuB.kennung,
                "abstand", 2)
            D.Auffrischen()
            local tB = Abbild(neuB.kennung)
            wahr("14 kein Abbild am Buffeintrag", tB ~= nil)
            if tB then
                pruefe("14 die Buffgruppe zeigt nicht drei Kästchen",
                    Sichtbare(tB), 3)
                nahB("14 die Buffgruppe ist nicht 3*18 + 2*2 breit",
                    tB.region._breite, 58)
            end
            -- (0.94.0) SENKRECHT: dieselben drei Kästchen als Spalte.
            if tB then
                laeuft("14 Buffgruppe senkrecht", V.Setzen, ART, neuB.kennung,
                    "senkrecht", true)
                D.Auffrischen()
                local tS = Abbild(neuB.kennung)
                if tS then
                    nahB("14 die senkrechte Buffgruppe ist nicht ein Symbol breit",
                        tS.region._breite, 18)
                    nahB("14 die senkrechte Buffgruppe ist nicht 3*18 + 2*2 hoch",
                        tS.region._hoehe, 58)
                    pruefe("14 senkrecht zeigt nicht drei Kästchen",
                        Sichtbare(tS), 3)
                end
                laeuft("14 Buffgruppe wieder waagerecht", V.Setzen, ART,
                    neuB.kennung, "senkrecht", false)
                D.Auffrischen()
                local tW = Abbild(neuB.kennung)
                if tW then
                    nahB("14 zurück ist die Buffgruppe nicht wieder breit",
                        tW.region._breite, 58)
                end
            end
            local tE = neuE and Abbild(neuE.kennung)
            wahr("14 kein Abbild am Entfernbareintrag", tE ~= nil)
            if tE then
                pruefe("14 der Platz zeigt nicht genau EIN Kästchen",
                    Sichtbare(tE), 1)
                nahB("14 der Platz ist nicht so breit wie sein Symbol",
                    tE.region._breite, 22)
            end
        end

        -- Die Größe wirkt auf das Abbild: ein Kästchen ist so groß
        -- wie ein Symbol.
        local function nahK(t2, ist, soll)
            if type(ist) ~= "number" or math.abs(ist - soll) > 1 then
                melde(t2 .. " -> " .. tostring(ist) .. ", erwartet etwa " .. soll)
            end
        end
        laeuft("14 Symbolgröße stellen", V.Setzen, ART, neuB.kennung,
            "symbolGroesse", 24)
        D.Auffrischen()
        for _, t in ipairs(D.teile) do
            if t.kennung == neuB.kennung and t.kaestchen then
                nahK("14 die Symbolgröße kommt nicht am Kästchen an",
                    t.kaestchen[1] and t.kaestchen[1]._breite, 24)
            end
        end
    end

    -- Aufraeumen, damit die Unterbefehle unten auf einem gewöhnlichen
    -- Stand laufen.
    for _, e in ipairs({neuB, neuD, neuE}) do
        if type(e) == "table" then V.Entfernen(ART, e.kennung) end
    end
    D.Auffrischen()
end

-------------------------------------------------
-- 14b IST IN 0.35.0 WEGGEFALLEN
--
-- Er prueffte den Rückfall von F.Laschen für einen Client, dem
-- SetTabSelectedCallback fehlt -- also eine Methode von
-- TabSystemTemplate. Die Vorlage wird nicht mehr benutzt: die
-- Laschen sind seit 0.35.0 Knöpfe nebeneinander, in jeder Welt
-- dieselben. Damit hat der Abschnitt keinen Gegenstand mehr, und ein
-- Abschnitt ohne Gegenstand bleibt grün, was auch geschieht
-- (Regel 13).
--
-- Was er WIRKLICH gemessen hat -- "die Laschen schalten die Fächer
-- um" --, misst Abschnitt 14 weiter, und zwar in beiden Welten
-- gleich.
-------------------------------------------------

-------------------------------------------------
-- 15. DIE SCHWEBENDE VORSCHAU, seit 0.21.0
--
-- Der gemeldete Mangel: "das Frame-Template muss größer sein damit
-- sauber postionieren kann". Behoben nicht durch mehr Platz im linken
-- Fach -- dort band die BREITE und nicht die Höhe --, sondern dadurch,
-- dass die Vorschau das Fach verlaesst und den Knopf in
-- ORIGINALGROESSE zeigt.
--
--   a) Der Anker hängt am SEITENINHALT und nicht in linksFach. Daran
--      hängt alles unter h): Sichtbarkeit ist hierarchisch.
--   b) Nicht skaliert: 154 x 58 bleibt 154 x 58, und es wird KEIN
--      SetScale gerufen.
--   c) Schicht, Toplevel und Ebene liegen über dem Fenster, und zwar
--      aus F.STRATA und F.GRIFF_UEBER statt aus abgeschriebenen Zahlen.
--   d) Band und Kasten nehmen die Maus. Ein Frame tut das von sich aus
--      NICHT -- ohne EnableMouse ginge ein Klick durch in die Welt.
--   e) Ziehen eines Indikators schreibt weiter x/y, und zwar
--      unabhängig davon, WO die Vorschau liegt.
--   f) Ein Zug am Band landet in SanaDB -- JE VORLAGE eigen.
--   g) Der Riegel hält das Greifband im Bild, auch wenn der Kasten
--      nicht mehr auf den Bildschirm passt.
--   h) Fenster zu und Seitenwechsel nehmen die Vorschau mit.
--   i) Ohne gespeicherte Position steht sie rechts neben dem Fenster.
-------------------------------------------------
do
    local Sp = S.kern.speicher
    -- Die Bandhoehe aus Oberflaeche/Designer.lua. Sie steht hier als
    -- Zahl, und das ist Absicht: ändert sie sich dort, muss diese
    -- Prüfung mitgeaendert werden -- eine Prüfung, die ihren
    -- Erwartungswert aus dem Geprueften liest, prüft nichts.
    local ANKER_BAND15 = 16
    local inhalt15 = F.seiten["designer"].inhalt
    local anker = D.anker
    local band = D.ankerBand
    local kasten = D.vorschauFach

    -- Der Weg des Nutzers auf eine Vorlage, in BEIDEN Fällen: mit
    -- Blizzard-Vorlage klickt man einen Eintrag, ohne sie schaltet ein
    -- Knopf weiter (Fenster.AuswahlBauen, letzter Rückfall).
    -- NICHT type(wahl.Klicken) == "function" fragen: Klicken führt die
    -- Attrappe für JEDEN Rahmen, auch für den Knopf, der kein Menü
    -- hat -- es traefe dann keinen Eintrag und tut still nichts. Gefragt
    -- wird nach dem ERZEUGER, den nur SetupMenu setzt.
    local function VorlageWaehlen(ziel)
        if type(wahl) == "table" and type((wahl._erzeuger or wahl.sanaMenue)) == "function" then
            wahl:Klicken(ziel)
        elseif type(wahl) == "table" and type(wahl._skripte) == "table"
            and type(wahl._skripte.OnClick) == "function" then
            for _ = 1, #Sp.RAHMEN + 2 do
                if D.Vorlagenart() == ziel then break end
                wahl._skripte.OnClick(wahl, "LeftButton")
            end
        end
        return D.Vorlagenart() == ziel
    end

    -- Das rechte Fach der Kopfzeile, in dem die beiden Massregler
    -- stehen (KopfBauen: F.Spalten(inhalt, 2), darin F.Spalten(oben[2], 2)).
    local kopfReihe15 = inhalt15._sanaBausteine and inhalt15._sanaBausteine[2]
    local f2kopf = kopfReihe15 and kopfReihe15._sanaFaecher
        and kopfReihe15._sanaFaecher[2] or nil
    wahr("15 das rechte Fach der Kopfzeile fehlt", type(f2kopf) == "table")

    wahr("15 kein Anker gebaut", type(anker) == "table")
    wahr("15 kein Greifband gebaut", type(band) == "table")
    wahr("15 kein Vorschaukasten gebaut", type(kasten) == "table")

    if type(anker) == "table" and type(band) == "table"
        and type(kasten) == "table" then

    -- a) WO ER HAENGT
    pruefe("15a Anker hängt nicht am Seiteninhalt", anker._eltern, inhalt15)
    pruefe("15a Kasten hängt nicht am Anker", kasten._eltern, anker)
    pruefe("15a Band hängt nicht am Anker", band._eltern, anker)
    pruefe("15a Vorschau hängt nicht im Kasten", D.vorschau._eltern, kasten)
    -- UND DER KASTEN HAENGT UNTER DEM BAND, nicht darüber: gemessen am
    -- VERSATZ des Ankers und nicht an der absoluten Lage -- die
    -- Attrappe rechnet Anker nicht an Kinder weiter (siehe 15k).
    do
        local pt = kasten._punkte[1]
        wahr("15a der Kasten hat keinen Punkt", type(pt) == "table")
        if type(pt) == "table" then
            pruefe("15a der Kasten hängt nicht oben links am Anker",
                pt[1], "TOPLEFT")
            pruefe("15a der Kasten hängt nicht am Anker", pt[2], anker)
            pruefe("15a der Kasten liegt nicht um die Bandhoehe tiefer",
                pt[5], -ANKER_BAND15)
        end
    end
    -- UND NICHT MEHR IN linksFach: stuende sie da, wäre der ganze
    -- Umbau nicht geschehen und die Höhe der linken Spalte gelogen.
    wahr("15a Anker hängt doch noch in linksFach",
        anker._eltern ~= D.linksFach)
    -- Verankert ist er an UIParent, nicht am Fenster -- sonst wanderte
    -- die Vorschau mit, wenn man das Fenster verschiebt.
    do
        local letzter = anker._punkte[#anker._punkte]
        wahr("15a Anker hat keinen Punkt", type(letzter) == "table")
        if type(letzter) == "table" then
            pruefe("15a Anker nicht an UIParent verankert",
                letzter[2], u.UIParent)
            pruefe("15a Anker nicht mit TOPLEFT verankert", letzter[1],
                "TOPLEFT")
        end
    end

    -- b) ORIGINALGROESSE
    VorlageWaehlen("spieler")
    pruefe("15b nicht auf der Spielervorlage", D.Vorlagenart(), "spieler")
    pruefe("15b Breite 154 nicht gesetzt",
        V.MassSetzen("spieler", "breite", 154), true)
    pruefe("15b Höhe 58 nicht gesetzt",
        V.MassSetzen("spieler", "hoehe", 58), true)
    D.Auffrischen()
    -- Auf den Bildpunkt gerundet (P.Groesse), darum eine Einheit Luft
    -- -- aber NICHT der Faktor 1,30, mit dem 0.20.1 daraus 118 x 45
    -- gemacht hätte.
    local vb = D.vorschau:GetWidth()
    local vh = D.vorschau:GetHeight()
    wahr("15b DIE VORSCHAU IST SKALIERT: Breite " .. tostring(vb)
        .. " statt 154", type(vb) == "number" and math.abs(vb - 154) < 1)
    wahr("15b DIE VORSCHAU IST SKALIERT: Höhe " .. tostring(vh)
        .. " statt 58", type(vh) == "number" and math.abs(vh - 58) < 1)
    -- UEBER GetScale UND NICHT UEBER _rufe: SetScale führt die
    -- Attrappe ECHT (sie merkt _skala) und schreibt es darum NICHT in
    -- _rufe -- eine Zaehlung dort wäre immer 0 gewesen und hätte
    -- nichts geprüft. Eine Gegenprobe (ein eingefuegtes SetScale 0.5)
    -- hat genau das gefunden.
    pruefe("15b die Vorschau ist skaliert", D.vorschau:GetScale(), 1)
    -- Der Kasten wächst mit: Knopf plus zweimal 6 Luft, der Anker um
    -- das Greifband (16) dazu.
    do
        local ab = anker:GetWidth()
        local ah = anker:GetHeight()
        wahr("15b Anker nicht so breit wie der Knopf (" .. tostring(ab) .. ")",
            type(ab) == "number" and math.abs(ab - (154 + 12)) < 1)
        wahr("15b Anker nicht so hoch wie Knopf + Band (" .. tostring(ah) .. ")",
            type(ah) == "number" and math.abs(ah - (58 + 12 + 16)) < 1)
        -- Und der Kasten ist der Anker OHNE das Band: liegt er darüber,
        -- deckt er die Beschriftung zu.
        local kb, kh = kasten:GetWidth(), kasten:GetHeight()
        wahr("15b Kasten nicht so breit wie der Anker (" .. tostring(kb) .. ")",
            type(kb) == "number" and math.abs(kb - ab) < 1)
        wahr("15b Kasten nicht Anker minus Band (" .. tostring(kh) .. ")",
            type(kh) == "number" and math.abs(kh - (ah - 16)) < 1)
    end

    -- Das Band sagt, WELCHE Vorlage da liegt und wie groß sie ist.
    -- Ohne das weiß der Nutzer bei sieben Vorlagen nicht, was er
    -- gerade vor sich hat -- und bei einem Fehlerbericht steht es da.
    do
        local t = D.ankerText and D.ankerText._text or nil
        wahr("15b das Greifband hat keinen Text", type(t) == "string")
        if type(t) == "string" then
            wahr("15b das Band nennt die Vorlage nicht (" .. t .. ")",
                t:find(F.RAHMEN_NAME["spieler"], 1, true) ~= nil)
            wahr("15b das Band nennt die Maße nicht (" .. t .. ")",
                t:find("154 x 58", 1, true) ~= nil)
        end
    end

    -- c) UEBER DEM FENSTER
    pruefe("15c Anker nicht in der Schicht des Fensters",
        anker:GetFrameStrata(), F.STRATA)
    pruefe("15c Anker ist nicht toplevel", anker:IsToplevel(), true)
    pruefe("15c Anker ist nicht beweglich", anker:IsMovable(), true)
    do
        local fe = F.rahmen:GetFrameLevel()
        local ae = anker:GetFrameLevel()
        wahr("15c Anker liegt nicht über dem Verschiebegriff des"
            .. " Fensters (" .. tostring(ae) .. " gegen "
            .. tostring(fe + F.GRIFF_UEBER) .. ")",
            type(ae) == "number" and ae > fe + F.GRIFF_UEBER)
        -- UND DER WERT KOMMT WIRKLICH VON DORT: ohne diese Zeile wäre
        -- die Behauptung auch wahr, wenn im Designer eine feste Zahl
        -- stuende, die gerade größer ist.
        wahr("15c F.GRIFF_UEBER gibt es nicht", type(F.GRIFF_UEBER) == "number")
        wahr("15c F.STRATA gibt es nicht", type(F.STRATA) == "string")
        -- UND DIE GELIEHENE ZAHL MUSS ETWAS WERT SEIN. F.GRIFF_UEBER
        -- ist die Ebene, mit der der Verschiebegriff des Fensters über
        -- die 500 des NineSlice kommt (Blizzard_SharedXML/Mainline/
        -- SharedUIPanelTemplates.xml:381, frameLevel 500 UND
        -- setAllPoints; der Fehlerbericht aus 0.9.0 hiess "das Fenster
        -- ist nicht verschiebbar"). Ohne diese Zeilen wäre die
        -- Behauptung oben auch wahr, wenn F.GRIFF_UEBER 0 wäre -- der
        -- Anker laege dann RELATIV richtig und im Spiel trotzdem unter
        -- dem Titelband. Eine Gegenprobe (F.GRIFF_UEBER = 0) hat genau
        -- das gefunden.
        wahr("15c F.GRIFF_UEBER kommt nicht über die 500 des NineSlice",
            F.GRIFF_UEBER > 500)
        local griff = F.rahmen.sanaGriff
        wahr("15c das Fenster hat keinen Verschiebegriff",
            type(griff) == "table")
        if type(griff) == "table" then
            wahr("15c der Griff des Fensters liegt nicht über dem"
                .. " NineSlice", griff:GetFrameLevel() > fe + 500)
        end
    end

    -- d) DIE MAUS
    pruefe("15d das Greifband nimmt die Maus nicht", band:IsMouseEnabled(),
        true)
    pruefe("15d der Kasten nimmt die Maus nicht -- ein Klick ginge in"
        .. " die Welt", kasten:IsMouseEnabled(), true)
    wahr("15d das Greifband nimmt keinen Zug an",
        type(band._ziehen) == "table" and band._ziehen[1] == "LeftButton")

    -- e) ZIEHEN AUF DER SCHWEBENDEN VORSCHAU
    --
    -- Die Vorschau liegt jetzt irgendwo auf dem Bildschirm und nicht
    -- mehr bei (1000, 500) im Fenster. Dieselbe Rechnung wie in
    -- Abschnitt 4, nur an einer anderen Stelle: ein Indikator, dessen
    -- rechte untere Ecke auf der rechten unteren Ecke der Vorschau
    -- liegt, MUSS BOTTOMRIGHT mit 0/0 ergeben.
    do
        local vor = D.vorschau
        vor._links, vor._unten = 200, 80
        vor._breite, vor._hoehe = 154, 58

        local nr15, g15 = nil, nil
        for i, g in ipairs(D.griffe) do
            if g._gezeigt and g._skripte and g._skripte.OnDragStart
                and D.teile[i] then
                nr15, g15 = i, g
            end
        end
        if not g15 then
            melde("15e kein Greifrahmen -- Ziehen auf der schwebenden"
                .. " Vorschau ungeprueft")
        else
            local region = D.teile[nr15].region
            region._breite, region._hoehe = 30, 10
            region._links, region._unten = 200, 80
            welt.zeiger = {200, 80}
            laeuft("15e Zug beginnt", g15._skripte.OnDragStart, g15)
            -- Rechte untere Ecke auf die rechte untere Ecke der
            -- Vorschau: 200 + 154 - 30 = 324.
            region._links, region._unten = 324, 80
            local kennung15 = g15.kennung
            laeuft("15e Zug endet", g15._skripte.OnDragStop, g15)
            local e15 = V.Finden("spieler", kennung15)
            if not e15 then
                melde("15e Eintrag nach dem Zug nicht gefunden")
            else
                pruefe("15e Anker nach dem Zug", e15.anker, "BOTTOMRIGHT")
                pruefe("15e Versatz x nach dem Zug", e15.x, 0)
                pruefe("15e Versatz y nach dem Zug", e15.y, 0)
            end
        end
    end

    -- f) DER ZUG AM BAND LANDET IN SanaDB -- JE VORLAGE EIGEN
    --
    -- StartMoving bewegt in der Attrappe nichts (es kann dort nichts
    -- bewegen -- es gibt keine Bildschleife). Also wird die Lage wie
    -- beim Indikator von Hand gestellt und dann OnDragStop gerufen,
    -- genau wie es im Spiel nach dem Loslassen läuft.
    local schirmB, schirmH = u.GetScreenWidth(), u.GetScreenHeight()
    local function BandZiehen(links, unten)
        anker._links, anker._unten = links, unten
        band._skripte.OnDragStart(band)
        band._skripte.OnDragStop(band)
    end
    do
        local ah = anker:GetHeight()
        BandZiehen(300, 400)
        local x, y = D.Anker()
        pruefe("15f Anker nach dem Zug nicht bei x = 300", x, 300)
        -- y zählt von der OBERKANTE des Bildes nach unten:
        -- (unten + höhe) - schirmH.
        pruefe("15f Anker nach dem Zug nicht bei der gemessenen Oberkante",
            y, 400 + ah - schirmH)

        local t = Sp.Teil("designer")
        wahr("15f SanaDB hat keinen Abschnitt designer", type(t) == "table")
        local pos = type(t) == "table" and type(t["spieler"]) == "table"
            and t["spieler"]["position"] or nil
        wahr("15f DIE POSITION STEHT NICHT IN SanaDB", type(pos) == "table")
        if type(pos) == "table" then
            pruefe("15f gespeicherter Punkt", pos[1], "TOPLEFT")
            pruefe("15f gespeicherter Bezugspunkt", pos[2], "TOPLEFT")
            pruefe("15f gespeichertes x", pos[3], x)
            pruefe("15f gespeichertes y", pos[4], y)
        end
        -- UND SIE STEHT NICHT IN DER VORLAGE. Dort gehört sie nicht
        -- hin: V.Holen löst die Vererbung auf, und V.FELDER
        -- beschreibt Indikatorfelder.
        local v = V.Holen("spieler")
        pruefe("15f die Position steht DOCH in der Vorlage",
            v and v["position"], nil)

        -- JE VORLAGE EINE EIGENE. Auf den Zielrahmen schalten, dort
        -- woanders hinziehen, zurück -- und beide müssen ihre Lage
        -- behalten.
        if VorlageWaehlen("gruppenziel") then
            local x2, y2 = D.Anker()
            wahr("15f die Gruppenzielvorlage übernimmt die Lage der"
                .. " Spielervorlage", x2 ~= 300)
            BandZiehen(700, 200)
            local x3 = D.Anker()
            pruefe("15f Anker der zweiten Vorlage nicht gelegt", x3, 700)
            local t2 = Sp.Teil("designer")
            local p2 = type(t2["gruppenziel"]) == "table"
                and t2["gruppenziel"]["position"] or nil
            wahr("15f zweite Vorlage ohne eigene Position",
                type(p2) == "table")
            if type(p2) == "table" then
                pruefe("15f zweite Vorlage: x", p2[3], 700)
            end
            -- UND DIE ERSTE IST UNANGETASTET -- das ist die
            -- Behauptung, die "einmal global" von "je Vorlage"
            -- unterscheidet.
            local p1 = t2["spieler"] and t2["spieler"]["position"] or nil
            pruefe("15f die erste Vorlage hat die Lage der zweiten",
                p1 and p1[3], 300)
            wahr("15f zurück auf die Spielervorlage", VorlageWaehlen("spieler"))
            local x4 = D.Anker()
            pruefe("15f die gespeicherte Lage wird nicht hergestellt", x4, 300)
        else
            melde("15f Vorlagenwechsel nicht moeglich -- je Vorlage"
                .. " ungeprueft")
        end
    end

    -- g) DER RIEGEL
    --
    -- Erst der gewöhnliche Fall: weit aus dem Bild gezogen, und die
    -- gespeicherte Lage muss drin liegen.
    do
        local ab = anker:GetWidth()
        local ah = anker:GetHeight()
        -- ZUERST NACH LINKS UND OBEN, und das ist keine Doppelung der
        -- Zeilen darunter: der Riegel hat VIER Kanten, und eine
        -- Gegenprobe, die nur die untere Grenze von x verstellt, lief
        -- grün durch -- rechts und unten waren gedeckt, links nicht.
        -- Ein Anker bei x = -3000 ist unerreichbar, und genau das soll
        -- der Riegel verhindern.
        BandZiehen(-3000, 400)
        do
            local xl, yl = D.Anker()
            pruefe("15g links nicht an die Kante geklemmt", xl, 0)
            -- Und die Gegenrichtung: y darf dabei NICHT mitgeklemmt
            -- werden, sonst wäre "links hält" auch wahr, wenn der
            -- Riegel alles auf 0 zieht.
            wahr("15g der Riegel zieht auch y auf 0 (" .. tostring(yl)
                .. ")", yl ~= 0)
        end

        BandZiehen(schirmB + 500, -schirmH)
        local x, y = D.Anker()
        wahr("15g der Riegel hält rechts nicht (" .. tostring(x) .. ")",
            x <= schirmB - ab + 0.001)
        wahr("15g der Riegel hält unten nicht (" .. tostring(y) .. ")",
            y >= ANKER_BAND15 - schirmH - 0.001)
        pruefe("15g rechts nicht an die Kante geklemmt", x, schirmB - ab)
        -- Und nach oben: y darf nie positiv werden, sonst stuende das
        -- Band über dem Bildrand.
        BandZiehen(0, schirmH * 4)
        local _, y2 = D.Anker()
        wahr("15g der Riegel hält oben nicht (" .. tostring(y2) .. ")",
            y2 <= 0)
        pruefe("15g oben nicht an die Kante geklemmt", y2, 0)
        -- Solange der Kasten passt, klemmt auch das Spiel.
        pruefe("15g SetClampedToScreen steht nicht",
            anker:IsClampedToScreen(), true)
        local _, _, passt = D.Anker()
        pruefe("15g der Kasten passt doch nicht", passt, true)

        -- UND DER FALL, DEN SetClampedToScreen NICHT KANN: ein Kasten,
        -- der größer ist als der Bildschirm. Mit V.MASSE_GRENZEN
        -- (300 x 120) ist der Kasten höchstens 312 x 148 und passt auf
        -- jeden Bildschirm -- erreichbar ist der Fall also nur über
        -- ein kleineres Bild, und genau darum wird es hier gestellt:
        -- der Riegel muss auch dort tragen, wo das Spiel nicht klemmen
        -- kann.
        -- ERST AUF EIN x UNGLEICH NULL ZIEHEN. Ohne das wäre die
        -- Behauptung "x ist auf 0 geklemmt" auch wahr, wenn der Riegel
        -- nach dem Groessenwechsel GAR NICHT mehr läuft -- der Anker
        -- stand nach der Zeile darüber schon auf 0. Eine Gegenprobe
        -- (das zweite AnkerLegen in VorschauBauen entfernt) hat genau
        -- das gefunden.
        BandZiehen(300, 400)
        pruefe("15g Vorbereitung: Anker nicht bei 300", (D.Anker()), 300)

        local merkB, merkH = u.UIParent._breite, u.UIParent._hoehe
        u.UIParent._breite, u.UIParent._hoehe = 120, 90
        -- UEBER DIE REGLER DER KOPFZEILE UND NICHT UEBER D.Auffrischen:
        -- genau das ist der Weg, auf dem der Riegel nach einem
        -- Groessenwechsel noch einmal laufen MUSS. MassSetzen ruft
        -- VorschauBauen und NICHT Auffrischen -- und nur Auffrischen
        -- ruft AnkerStellen, das ohnehin klemmt. Mit D.Auffrischen
        -- gemessen bewiese dieser Abschnitt also nichts über den
        -- zweiten Riegel; eine Gegenprobe hat genau das gefunden.
        local masseReihe = (f2kopf and f2kopf._sanaBausteine)
            and f2kopf._sanaBausteine[1] or nil
        local masseFaecher = masseReihe and masseReihe._sanaFaecher or {}
        local function MassRegler(nr)
            local fach = masseFaecher[nr]
            local h = fach and fach._sanaBausteine and fach._sanaBausteine[1]
            return h
        end
        local function MassStellen(nr, wert, name)
            local h = MassRegler(nr)
            if h and h.regler then
                h.regler:SetValue(wert)
            elseif h and h.plus then
                -- Karger Rückfall: ein Knopfpaar. Dann über
                -- V.MassSetzen und VorschauBauen von Hand -- derselbe
                -- Weg, den MassSetzen nimmt.
                V.MassSetzen("spieler", name, wert)
                D.VorschauBauen()
            else
                melde("15g Massregler " .. nr .. " nicht gefunden")
            end
        end
        MassStellen(1, 300, "breite")
        MassStellen(2, 120, "hoehe")
        pruefe("15g Breite 300 nicht angekommen",
            V.Holen("spieler").breite, 300)
        pruefe("15g Höhe 120 nicht angekommen",
            V.Holen("spieler").hoehe, 120)
        local xg, yg, passtg = D.Anker()
        pruefe("15g der zu große Kasten gilt als passend", passtg, false)
        pruefe("15g ein zu großer Kasten bleibt geklemmt",
            anker:IsClampedToScreen(), false)
        -- Das Band bleibt im Bild: x auf 0 (breiter als das Bild) und
        -- y zwischen Bandhoehe minus Bildhoehe und 0.
        pruefe("15g x nicht auf 0 geklemmt", xg, 0)
        wahr("15g das Greifband liegt außerhalb (" .. tostring(yg) .. ")",
            yg <= 0 and yg >= ANKER_BAND15 - 90)
        -- Und es ist wirklich zu groß -- ohne das wäre die
        -- Behauptung auch wahr, wenn der Kasten passte.
        wahr("15g der Kasten ist gar nicht zu groß",
            anker:GetWidth() > 120)

        u.UIParent._breite, u.UIParent._hoehe = merkB, merkH
        MassStellen(1, 154, "breite")
        MassStellen(2, 58, "hoehe")
        D.Auffrischen()
        local _, _, passt2 = D.Anker()
        pruefe("15g nach dem Zurücksetzen noch zu groß", passt2, true)
    end

    -- k) DIE HÖHE DER LINKEN SPALTE HAENGT NICHT AM ORT DER VORSCHAU
    --
    -- D.LinksHoehe misst von der Oberkante des Faches bis zur
    -- Unterkante des tiefsten Stuecks DARIN. Steht die schwebende
    -- Vorschau noch in dieser Aufzählung, misst die Prüfung eine
    -- Spalte, deren Höhe davon abhängt, wohin der Nutzer die
    -- Vorschau gezogen hat -- und Abschnitt 11 schlägt dann je nach
    -- gespeicherter Position an oder nicht. Darum: zweimal gemessen,
    -- und zwischen den Messungen die Vorschau in die untere linke Ecke
    -- gezogen.
    --
    -- DER KASTEN WIRD VON HAND TIEFER GELEGT und nicht über einen Zug
    -- am Band: die Attrappe rechnet Anker nicht an Kinder weiter (sie
    -- rechnet beim SetPoint EINMAL, sie führt keine Auslegung). Ein
    -- Zug am Anker ändert die Unterkante des Kastens in der Attrappe
    -- also gar nicht -- eine Messung darüber bewiese nichts. Eine
    -- Gegenprobe (Messen(vorschauFach) wieder in D.LinksHoehe) hat
    -- genau das gefunden und schlägt erst so an.
    do
        local h1 = D.LinksHoehe()
        local merk = kasten._unten
        kasten._unten = D.linksFach:GetBottom() - 500
        local h2 = D.LinksHoehe()
        kasten._unten = merk
        pruefe("15k die Höhe der linken Spalte hängt am Ort der"
            .. " schwebenden Vorschau", h2, h1)
        -- KEINE MINDESTHOEHE MEHR: die Spalte spannt sich seit
        -- 0.24.0, und was eine gespannte Spalte hoch ist, rechnet die
        -- Attrappe nicht aus (siehe Abschnitt 11). Die Behauptung
        -- dieses Abschnitts ist eine andere und bleibt: der Ort der
        -- schwebenden Vorschau darf die Messung NICHT beruehren.
        wahr("15k D.LinksHoehe gibt keine Zahl", type(h1) == "number")
    end

    -- h) FENSTER ZU UND SEITENWECHSEL
    --
    -- IsVisible und NICHT IsShown: der Anker wird nirgends versteckt,
    -- er HAENGT an einem Rahmen, der versteckt wird. Genau das ist die
    -- Behauptung -- eine Attrappe, die IsVisible als IsShown
    -- beantwortet, bewiese hier nichts (siehe Stube.Attrappe).
    pruefe("15h Vorschau vor dem Schließen nicht sichtbar",
        anker:IsVisible(), true)
    F.Verstecken()
    pruefe("15h DIE VORSCHAU BLEIBT UEBER DEM SPIEL STEHEN",
        anker:IsVisible(), false)
    wahr("15h der Anker wurde selbst versteckt -- dann prueft IsVisible"
        .. " nichts über die Elternkette", anker:IsShown())
    pruefe("15h Fenster nicht wieder offen", F.Oeffnen("designer"), true)
    pruefe("15h Vorschau nach dem Wiederoeffnen nicht sichtbar",
        anker:IsVisible(), true)

    -- Seitenwechsel: dieselbe Kette, eine Stufe tiefer.
    local andere = nil
    for _, sch in ipairs(F.Seiten()) do
        if sch ~= "designer" then andere = sch end
    end
    if not andere then
        melde("15h keine zweite Seite -- Seitenwechsel ungeprueft")
    else
        pruefe("15h zweite Seite nicht geoeffnet", F.Oeffnen(andere), true)
        pruefe("15h DIE VORSCHAU STEHT AUF DER ANDEREN SEITE NOCH DA",
            anker:IsVisible(), false)
        pruefe("15h zurück auf den Designer", F.Oeffnen("designer"), true)
        pruefe("15h Vorschau nach dem Zurueckwechseln nicht sichtbar",
            anker:IsVisible(), true)
    end

    -- j) IM KAMPF
    --
    -- VorschauBauen baut nichts Geschuetztes -- kein Knopf aus
    -- Rahmen/Knopf.lua, kein AuraContainer, keine Charakter -- und der
    -- ganze Baum hängt unter dem ungeschützten Fenster. Also muss im
    -- Kampf DASSELBE geschehen wie außerhalb, ohne eine einzige
    -- Vormerkung in Kern/Kampf.
    do
        local K = S.kern.kampf
        local offenVorher = 0
        for _ in pairs(K.offen) do offenVorher = offenVorher + 1 end

        -- AUSSERHALB DES KAMPFES MESSEN, DANN IM KAMPF VERGLEICHEN.
        --
        -- Hier stand bis 0.44.0 ein Vergleich gegen
        -- #V.Indikatoren(...) -- "so viele Teile wie Einträge". Das
        -- galt, solange jede Art ein Teil baut. Die Heilvorschau baut
        -- keines (ihre Lage ist nicht frei, sie hat keinen Griff),
        -- und damit war die Zahl um eins daneben -- in den KARGEN
        -- Welten, wo ein frueherer Abschnitt einen solchen Eintrag
        -- stehen lässt.
        --
        -- Die Absicht war nie die Zahl, sondern der VERGLEICH: im
        -- Kampf muss dasselbe geschehen wie außerhalb. So steht es
        -- jetzt da, und es bleibt richtig, wenn eine achte Art
        -- dazukommt.
        laeuft("15j Auffrischen außerhalb des Kampfes", D.Auffrischen)
        local teileVorher = #D.teile
        wahr("15j außerhalb des Kampfes wird gar nichts gebaut"
            .. " -- dann sagt der Vergleich danach nichts",
            teileVorher > 0)

        welt.kampf = true
        laeuft("15j Auffrischen im Kampf", D.Auffrischen)
        pruefe("15j Vorschau im Kampf nicht gebaut", #D.teile,
            teileVorher)
        local vb2 = D.vorschau:GetWidth()
        wahr("15j Vorschau im Kampf nicht in Originalgroesse ("
            .. tostring(vb2) .. ")",
            type(vb2) == "number" and math.abs(vb2 - 154) < 1)
        local offenNachher = 0
        for _ in pairs(K.offen) do offenNachher = offenNachher + 1 end
        pruefe("15j die Vorschau merkt im Kampf etwas vor", offenNachher,
            offenVorher)
        -- UND DER KAMPF WAR WIRKLICH AN: ohne diese Zeile wäre die
        -- Behauptung auch wahr, wenn welt.kampf nie angekommen ist.
        pruefe("15j der Kampf war gar nicht an", K.Frei(), false)
        welt.kampf = false
        pruefe("15j der Kampf bleibt an", K.Frei(), true)
        D.Auffrischen()
    end

    -- i) OHNE GESPEICHERTE POSITION: rechts neben dem Fenster
    --
    -- DAS FENSTER WIRD DAFUER SCHMAL GEMACHT (0.57.0). Seit die
    -- Vorgabebreite 880 ist, passt der Vorschaukasten auf einem
    -- 1365er Schirm auf KEINER Seite mehr daneben -- AnkerVorgabe
    -- weicht dann nach links aus und AnkerKlemmen schiebt ihn an den
    -- Bildrand. Das ist gewolltes Verhalten (der Nutzer hat "880
    -- trotzdem, Vorschau weicht" gewaehlt), aber es beantwortet die
    -- Frage dieses Abschnitts nicht mehr.
    --
    -- WEGDEFINIEREN WAERE DER FEHLER: "steht rechts daneben, WENN es
    -- passt" ist weiter die Regel, und ob sie traegt, kann nur in
    -- einer Welt gemessen werden, in der es passt. Also wird die Welt
    -- hergestellt und danach zurueckgestellt -- gemessen wird das
    -- Verhalten, nicht die Vorgabe.
    do
        local t = Sp.Teil("designer")
        if type(t["spieler"]) == "table" then t["spieler"]["position"] = nil end

        local breitVorher = F.rahmen:GetWidth()
        F.rahmen:SetWidth(F.BREITE - F.INHALT_BREITE + F.INHALT_MIN)
        F.BreiteGesetzt()
        D.Auffrischen()
        local x, y = D.Anker()
        local rechts = F.rahmen:GetRight()
        local oben = F.rahmen:GetTop()
        pruefe("15i Vorgabe steht nicht rechts neben dem Fenster", x,
            rechts + 8)
        pruefe("15i Vorgabe steht nicht auf Höhe des Fensterkopfes", y,
            oben - schirmH)
        -- Und sie wird NICHT gespeichert: gespeichert wird nur, was
        -- der Nutzer gezogen hat. Sonst stuende nach dem ersten
        -- Öffnen eine Position in SanaDB, die niemand gewählt hat --
        -- und eine später geaenderte Vorgabe käme nie mehr an.
        local pos = type(t["spieler"]) == "table"
            and t["spieler"]["position"] or nil
        pruefe("15i die Vorgabe wird gespeichert", pos, nil)

        -- UND DIE GEGENRICHTUNG, die es bis 0.56.0 gar nicht zu
        -- messen gab: wird das Fenster so breit, dass der Kasten
        -- NICHT mehr danebenpasst, weicht die Vorgabe aus -- sie darf
        -- nicht einfach unter dem Fenster liegenbleiben.
        F.rahmen:SetWidth(F.BREITE - F.INHALT_BREITE
            + F.MaxInhaltBreite())
        F.BreiteGesetzt()
        D.Auffrischen()
        local xBreit = D.Anker()
        local rechtsBreit = F.rahmen:GetRight()
        wahr("15i die Vorgabe bleibt bei breitem Fenster rechts"
            .. " kleben, wo kein Platz ist",
            type(xBreit) == "number" and xBreit < rechtsBreit)

        F.rahmen:SetWidth(breitVorher)
        F.BreiteGesetzt()
        D.Auffrischen()
    end

    end
end

-------------------------------------------------
-- 9. Die Unterbefehle
-------------------------------------------------
-- D.Oeffnen gibt es nicht mehr -- Seiten macht das Fenster, nicht die
-- Seite selbst. Dieser Lauf hielt früher den KAPUTTEN Zustand fest
-- ("/sana designer wirft"); jetzt muss er laufen.
pruefe("9 D.Oeffnen gibt es doch noch", D.Oeffnen, nil)
laeuft("9 /sana designer", u.SlashCmdList["SANA"], "designer")
pruefe("9 Designer-Seite nicht offen", F.Jetzt(), "designer")
for _, b in ipairs({"", "hilfe", "designer bericht", "vorlagen",
                    "indikatoren", "aggro", "seiten", "rund", "leben",
                    "charaktere", "kann"}) do
    laeuft("9 /sana " .. b, u.SlashCmdList["SANA"], b)
end

-------------------------------------------------
-- 10. DIE VORSCHAU ZEIGT DEN ECHTEN CHARAKTER
--
-- GEMELDET: "das Template vom Designer aktualisiert nicht den Namen
-- des aktuellen Charakters." Die Vorschau fuellte bis dahin immer mit
-- charakter == nil, und I.Fuellen setzt dann die Beispielwerte des
-- Designers ("Nolaf Sturmklinge", "248500", "80 Elite").
--
-- DIE EINHEIT KOMMT AUS DER VORLAGENART: spieler -> player, ziel ->
-- target und so fort, nach Rahmen/Charakter.RAHMEN -- und wo es die
-- Einheit gerade nicht gibt, nach "player". Eine zweite Liste dafür
-- gibt es nicht; I.VorschauCharakter liest die eine.
--
-- Die Welt dieses Laufs ist absichtlich geheim (welt.name ==
-- "GEHEIM"), darum wird sie hier für die Dauer des Abschnitts
-- lesbar gemacht und danach zurückgestellt.
do
    local vorherName = welt.name
    local vorherZweit = welt.nameZweit
    welt.name = "Pruefname"
    welt.nameZweit = nil

    local function Namensteil()
        for _, t in ipairs(D.teile) do
            if t.quelle == "name" and t.region and t.region._text ~= nil then
                return t.region._text
            end
        end
        return nil
    end

    -- INSTRUMENTBELEG: es gibt überhaupt einen Namensindikator in der
    -- Spielervorlage. Ohne ihn behauptet alles Weitere ins Leere.
    -- Die frueheren Abschnitte haben an der Vorlage gearbeitet; der
    -- Namensindikator muss darum hergestellt und nicht vorausgesetzt
    -- werden. Die Art kommt vom Designer selbst, nicht aus einer
    -- zweiten Annahme hier.
    local art10 = D.Vorlagenart()
    local eintrag10 = V.Hinzufuegen(art10,
        {art = "text", kennung = "probename", quelle = "name",
         breite = 0, hoehe = 0, anker = "TOPLEFT", x = 0, y = 0})
    wahr("10 der Probeindikator kam nicht in die Vorlage",
        type(eintrag10) == "table")

    D.VorschauBauen()
    wahr("10 kein Namensindikator in der Vorschau"
        .. " -- dann weiss dieser Abschnitt nichts",
        Namensteil() ~= nil)

    pruefe("10 DIE VORSCHAU ZEIGT DEN BEISPIELNAMEN STATT DES ECHTEN"
        .. " -- genau das Gemeldete", Namensteil(), "Pruefname")

    -- UND SIE ZIEHT NACH: ein zweiter Name, ein zweiter Bau.
    welt.name = "Zweitname"
    D.VorschauBauen()
    pruefe("10 die Vorschau zieht einen neuen Namen nicht nach",
        Namensteil(), "Zweitname")

    -- UND DIE ZUORDNUNG SELBST. Ohne diesen Block wäre sie stumm:
    -- kein Lauf macht die Zielvorlage auf, und "immer player" wäre
    -- in allem oben genauso grün.
    local vorherDa = welt.vorhanden
    welt.vorhanden = nil        -- alles vorhanden
    pruefe("10 spieler zeigt nicht den Spieler",
        I.VorschauCharakter("spieler"), "player")
    pruefe("10 ziel zeigt nicht das Ziel",
        I.VorschauCharakter("ziel"), "target")
    pruefe("10 begleiter zeigt nicht den Begleiter",
        I.VorschauCharakter("begleiter"), "pet")
    -- Gruppe und Gruppenziel haben keinen festen Token.
    pruefe("10 gruppe zeigt nicht den Spieler",
        I.VorschauCharakter("gruppe"), "player")
    pruefe("10 gruppenziel zeigt nicht den Spieler",
        I.VorschauCharakter("gruppenziel"), "player")
    pruefe("10 eine unbekannte Art zeigt nicht den Spieler",
        I.VorschauCharakter("gibtesnicht"), "player")
    pruefe("10 ohne Art zeigt nicht den Spieler",
        I.VorschauCharakter(nil), "player")

    -- UND WENN ES DIE EINHEIT NICHT GIBT: zurück auf den Spieler.
    welt.vorhanden = {["player"] = true}
    pruefe("10 ohne Ziel zeigt die Zielvorlage nicht den Spieler",
        I.VorschauCharakter("ziel"), "player")
    pruefe("10 ohne Begleiter zeigt die Vorlage nicht den Spieler",
        I.VorschauCharakter("begleiter"), "player")
    welt.vorhanden = vorherDa

    welt.name = vorherName
    welt.nameZweit = vorherZweit
    if type(eintrag10) == "table" and type(eintrag10.kennung) == "string" then
        V.Entfernen(art10, eintrag10.kennung)
    end
    D.VorschauBauen()
end

-------------------------------------------------
-- 16. DER GROESSENREGLER (0.48.0)
--
-- Ein Symbol ist quadratisch, und die Oberfläche zeigt dafür EINEN
-- Regler statt zweien. Dass genau einer von beiden steht, misst
-- Abschnitt 5 in beiden Richtungen. Hier geht es um das, was der
-- Regler TUT, und das ist der Teil, der still schiefgehen könnte:
-- ein Regler, der nur "breite" schreibt, sieht aus wie ein
-- Groessenregler und verzerrt das Bild weiter.
--
--   a) Er SCHREIBT BEIDE Felder, auf denselben Wert.
--   b) Er ZEIGT die Breite -- auch wenn die Höhe davon abweicht
--      (ein Eintrag, der von "Text" auf "Symbol" umgestellt wurde).
--      Genau so macht es SetDBValue des Vorbilds mit sizeTable[1].
--   c) Seine Grenzen sind die von "breite" aus Kern/Vorlage.lua,
--      nicht abgeschriebene Zahlen.
-------------------------------------------------
do
    local art = D.Vorlagenart()
    local liste = V.Indikatoren(art)
    local kennung = liste[1] and liste[1].kennung
    if not kennung then
        melde("16 kein Indikator zum Prüfen")
    else
        V.Setzen(art, kennung, "art", "symbol")
        V.Setzen(art, kennung, "breite", 26)
        V.Setzen(art, kennung, "hoehe", 20)
        D.Auffrischen()
        D.Waehlen(kennung)

        local reihe = D.ReiheMit("groesse")
        local halter = reihe and reihe.links
        if not halter then
            melde("16 die Reihe \"groesse\" hat keinen Baustein")
        else
            wahr("16 der Groessenregler steht nicht",
                halter:IsShown() == true)
            -- Ein Regler, kein Eingabefeld -- dieselbe Unterscheidung
            -- wie in Abschnitt 13.
            pruefe("16 der Groessenregler ist ein Eingabefeld",
                halter.kasten, nil)
            wahr("16 der Groessenregler ist kein Regler",
                halter.regler ~= nil
                    or (halter.minus ~= nil and halter.plus ~= nil))

            if halter.regler then
                -- b) Er zeigt die BREITE, obwohl die Höhe 20 ist.
                pruefe("16 der Regler zeigt nicht die Breite",
                    halter.regler:GetValue(), 26)

                -- c) Die Grenzen kommen aus V.FELDER. Gemessen am
                -- Regler und gegen das Feld -- keine Zahl steht hier
                -- zweimal.
                local feld = nil
                for _, f in ipairs(V.FELDER) do
                    if f.name == "breite" then feld = f end
                end
                if type(feld) ~= "table" then
                    melde("16 das Feld \"breite\" steht nicht in V.FELDER")
                else
                    pruefe("16 die untere Grenze des Reglers",
                        halter.regler._min, feld.min)
                    pruefe("16 die obere Grenze des Reglers",
                        halter.regler._max, feld.max)
                end

                -- a) UND DER KERN: schieben setzt BEIDE Felder.
                laeuft("16 den Groessenregler stellen",
                    halter.regler.SetValue, halter.regler, 33)
                local e = V.Finden(art, kennung)
                pruefe("16 der Regler schreibt die Breite nicht",
                    e.breite, 33)
                pruefe("16 der Regler zieht die Höhe nicht nach",
                    e.hoehe, 33)

                -- Und ein Auffrischen lässt beides stehen.
                D.Auffrischen()
                D.Waehlen(kennung)
                local e2 = V.Finden(art, kennung)
                pruefe("16 Auffrischen hat die Breite verändert",
                    e2.breite, 33)
                pruefe("16 Auffrischen hat die Höhe verändert",
                    e2.hoehe, 33)
            end
        end

        -- Aufgeraeumt: die folgenden Abschnitte erwarten den Eintrag
        -- so, wie sie ihn selbst setzen, aber die Maße nicht auf 33.
        V.Setzen(art, kennung, "breite", 26)
        V.Setzen(art, kennung, "hoehe", 26)
        D.Auffrischen()
    end
end

-------------------------------------------------
-- 9. VERBORGENE INDIKATOREN (0.70.0)
--
-- Verlangt war, Indikatoren in der Liste ausblenden zu koennen,
-- "damit man nicht mit zuviel geladenen Ebenen hantieren muss".
--
-- DIE SCHAERFSTE BEHAUPTUNG steht in 9c: SanaDB bleibt UNBERUEHRT.
-- Das ist die Entscheidung, um die es ging -- eine Ansichtshilfe und
-- keine Einstellung. Waere sie falsch umgesetzt, schaltete ein
-- Ausblenden den Indikator auch im Spiel ab, und der Nutzer suchte
-- den Fehler dort.
--
-- DIE ZWEITSCHAERFSTE steht in 9b: die Schichtung der ANDEREN
-- verschiebt sich nicht. Die Rahmenebene haengt am Listenplatz
-- (I.EbeneFuer); wer beim Ueberspringen den Zaehler mitlaufen liesse,
-- zeigte beim Ausblenden eines Nachbarn eine andere Reihenfolge als
-- das Spiel.
-------------------------------------------------
do
    D.Auffrischen()
    local vorher = #D.teile
    wahr("9 die Vorschau ist leer -- dann sagt dieser Abschnitt nichts",
        vorher >= 2)

    -- Die Kennung des ERSTEN Eintrags aus der Liste der Zeilen.
    local z1 = D.zeilen and D.zeilen[1]
    local k1 = z1 and z1.kennung
    wahr("9 keine erste Listenzeile mit Kennung", type(k1) == "string")

    if type(k1) == "string" and vorher >= 2 then
        -- INSTRUMENTBELEG: vorher ist nichts verborgen.
        pruefe("9 vor dem Klick ist schon etwas verborgen",
            D.VerborgenZahl(), 0)
        -- UND DER STAND DES EINTRAGS IN DER VORLAGE, zum Vergleich
        -- danach. "an" steht mit Vorgabe auf true (Kern/Vorlage.lua:191)
        -- -- gegen nil zu pruefen hiesse, eine Vorgabe fuer einen
        -- Beweis zu halten. Gemessen wird die UNVERAENDERTHEIT.
        local anVorher
        do
            local e = V.Finden(D.Vorlagenart(), k1)
            anVorher = (type(e) == "table") and e.an or nil
        end
        pruefe("9 der erste Eintrag gilt schon als verborgen",
            D.IstVerborgen(k1), false)

        -- 9a. DER SCHALTER LEGT UM -- ueber den Klick und nicht ueber
        -- eine Funktion: der Weg des Nutzers ist der Klick.
        local auge = z1.auge
        wahr("9a die Zeile hat keinen Augenschalter", auge ~= nil)

        -- DIE FARBE DES SCHALTERS, als Funktion: sie ist das einzige,
        -- was dem Nutzer sagt, welche Zeile verborgen ist.
        local St9 = S.oberflaeche.stil
        local function AugeFarbe()
            local form = St9 and St9.Form and St9.Form(auge)
            local h = form and form.hintergrund
            return h and string.format("%.3f,%.3f,%.3f", h[1], h[2], h[3])
                or nil
        end
        local farbeVoll = AugeFarbe()
        wahr("9a der Schalter hat keine Farbe", farbeVoll ~= nil)

        if auge and auge._skripte and auge._skripte.OnClick then
            auge._skripte.OnClick(auge)
            pruefe("9a der Klick verbirgt den Eintrag nicht",
                D.IstVerborgen(k1), true)

            -- UND DIE ZEILE ZEIGT ES SOFORT. Ohne das Auffrischen im
            -- Schalter schlueg der Punkt erst um, wenn irgendetwas
            -- anderes die Liste fuellt -- im Spiel also scheinbar gar
            -- nicht. GEMESSEN VOR D.Auffrischen(), sonst prueft diese
            -- Zeile das Auffrischen und nicht den Schalter.
            local farbeLeer = AugeFarbe()
            wahr("9a DER SCHALTER AENDERT SEINE FARBE NICHT --"
                .. " die Liste frischt nicht auf", farbeLeer ~= farbeVoll)
            -- UND DIE ZWEI FARBEN SIND NICHT DIE DES ABGESCHALTETEN:
            -- "aus" faerbt den Namen grau, "verborgen" den Punkt --
            -- waeren sie gleich, waeren die zwei Zustaende nicht zu
            -- unterscheiden.
            wahr("9a verborgen und sichtbar sehen gleich aus",
                farbeLeer ~= nil and farbeVoll ~= nil
                and farbeLeer ~= farbeVoll)
            pruefe("9a nicht genau einer ist verborgen",
                D.VerborgenZahl(), 1)

            -- 9b. ER FAELLT AUS DER VORSCHAU -- und nur er.
            pruefe("9b die Vorschau hat nicht genau ein Teil weniger",
                #D.teile, vorher - 1)
            -- KEIN GRIFF OHNE TEIL: ein Griff, der auf nichts zeigt,
            -- waere mit der Maus zu fassen und bewegte nichts.
            for i = 1, #D.teile do
                wahr("9b Teil " .. i .. " fehlt nach dem Ausblenden",
                    D.teile[i] ~= nil)
            end

            -- UND DIE ZEILE BLEIBT: ausblenden ist nicht entfernen.
            D.Auffrischen()
            local nochDa = false
            for nr = 1, #(D.zeilen or {}) do
                local z = D.zeilen[nr]
                if z and z.kennung == k1 and z:IsShown() then
                    nochDa = true
                end
            end
            wahr("9b der ausgeblendete Eintrag ist aus der Liste"
                .. " verschwunden", nochDa)

            -- UND ER BLEIBT WAEHLBAR: man soll ihn weiter einstellen
            -- koennen, gerade weil man ihn nicht sieht.
            D.Waehlen(k1)
            pruefe("9b ein verborgener Eintrag laesst sich nicht"
                .. " waehlen", D.Gewaehlt(), k1)

            -- 9c. SanaDB IST UNBERUEHRT. Die Entscheidung des
            -- Nutzers war "nur die Vorschau ausblenden".
            do
                local e = V.Finden(D.Vorlagenart(), k1)
                wahr("9c der Eintrag steht nicht in der Vorlage --"
                    .. " dann sagt 9c nichts", type(e) == "table")
                if type(e) == "table" then
                    -- "an" steht auf dem Wert, den es VORHER hatte --
                    -- das Ausblenden hat ihn nicht angefasst.
                    pruefe("9c DAS AUSBLENDEN HAT \"an\" GESCHRIEBEN --"
                        .. " es ist keine Ansichtshilfe mehr",
                        e.an, anVorher)
                    -- UND ES HAT AUCH KEIN EIGENES FELD ANGELEGT: ein
                    -- "verborgen" in der Vorlage waere gespeichert und
                    -- ueberlebte das /reload -- genau das, was es
                    -- nicht sein soll.
                    pruefe("9c das Ausblenden steht in der Vorlage",
                        e.verborgen, nil)
                end
            end

            -- 9d. UND ZURUECK.
            auge._skripte.OnClick(auge)
            pruefe("9d der zweite Klick zeigt den Eintrag nicht wieder",
                D.IstVerborgen(k1), false)
            pruefe("9d nach dem Zurueck ist noch etwas verborgen",
                D.VerborgenZahl(), 0)
            pruefe("9d die Vorschau ist nicht wieder vollstaendig",
                #D.teile, vorher)
            pruefe("9d der Schalter kommt nicht auf seine Farbe zurueck",
                AugeFarbe(), farbeVoll)

            -- 9e. JE VORLAGENART GETRENNT.
            --
            -- Kennungen sind nur INNERHALB einer Vorlage eindeutig
            -- (Kern/Vorlage.lua vergibt "feld1", "feld2", ... je
            -- Liste). Ein gemeinsamer Satz verbaerge beim Wechsel
            -- einen fremden Eintrag, der zufaellig gleich heisst.
            do
                local art1 = D.Vorlagenart()
                auge._skripte.OnClick(auge)
                pruefe("9e der Eintrag ist nach dem Klick nicht verborgen",
                    D.IstVerborgen(k1), true)

                -- Eine ANDERE Vorlagenart waehlen.
                local andere = nil
                for _, a in ipairs(V.ARTEN) do
                    if a ~= art1 then andere = a break end
                end
                wahr("9e keine zweite Vorlagenart", andere ~= nil)
                -- UEBER DIE AUSWAHL DER KOPFZEILE und nicht ueber
                -- einen Setzer: das ist der Weg des Nutzers.
                local wahl = D.vorlagenwahl and D.vorlagenwahl.liste
                wahr("9e keine Vorlagenauswahl zu finden", wahl ~= nil)
                if andere and wahl and type(wahl.Klicken) == "function" then
                    wahr("9e Wechsel auf " .. tostring(andere)
                        .. " misslingt", (wahl:Klicken(andere)))
                    pruefe("9e die Vorlagenart hat nicht gewechselt",
                        D.Vorlagenart(), andere)
                    pruefe("9e DER SATZ GILT AUCH IN DER ANDEREN"
                        .. " VORLAGE -- Kennungen kollidieren",
                        D.VerborgenZahl(), 0)
                    -- UND ZURUECK: der Satz der ersten Vorlage steht
                    -- noch. Ohne das waere "getrennt" auch durch
                    -- "beim Wechsel alles vergessen" erfuellt.
                    wahr("9e Wechsel zurueck misslingt",
                        (wahl:Klicken(art1)))
                    pruefe("9e der Satz der ersten Vorlage ist weg",
                        D.IstVerborgen(k1), true)
                end
                -- Aufraeumen. UEBER DEN SATZ und nicht ueber den
                -- Knopf: nach dem Hin und Her kann die erste Zeile
                -- eine andere Kennung tragen, und ein Klick auf den
                -- falschen Knopf verbaerge etwas Neues.
                if D.IstVerborgen(k1) then
                    for nr = 1, #(D.zeilen or {}) do
                        local z = D.zeilen[nr]
                        if z and z.kennung == k1 and z.auge then
                            z.auge._skripte.OnClick(z.auge)
                        end
                    end
                end
                pruefe("9e am Ende ist noch etwas verborgen",
                    D.VerborgenZahl(), 0)
            end
        end
    end
end

-------------------------------------------------
-- 17. DER ECKRADIUS DES KNOPFES (0.78.0)
--
-- Verlangt: "Der Navigationspunkt Aussehen enthält nur noch ein
-- Objekt, wo passt das am besten hin?" -- hierher, neben die Lupe und
-- unter Breite und Höhe. Die Seite "Aussehen" gibt es nicht mehr.
--
-- WAS MIT DEM REGLER UMGEZOGEN IST, sind seine Fragen:
--   a) er schreibt bis in SanaDB, in rahmen[<r>].aussehen.radius --
--      kein Feld ist gewandert (bis 0.77.0: modulseiten_dry 5);
--   b) zwei Rahmen kommen sich nicht ins Gehege -- die
--      Vorlagenauswahl ist hier die Rahmenauswahl (modulseiten_dry
--      5b);
--   c) er erbt über "aussehen" und NICHT über "vorlage": gesperrt
--      genau dann, zeigt die Werte der Quelle, sagt es in der
--      Beschriftung, und der Riegel im Datenmodell hält
--      (vererbung_dry 5);
--   d) die echten Knöpfe werden aufgefrischt.
-------------------------------------------------
do
    local Sp = S.kern.speicher
    local halter = D.radiusHalter
    wahr("17 kein Regler Eckradius im Designer",
        type(halter) == "table" and type(halter.regler) == "table")
    pruefe("17 die Seite aussehen ist wieder da", F.seiten["aussehen"], nil)

    local wahl = D.vorlagenwahl and D.vorlagenwahl.liste
    local function VorlageStellen(art)
        if not wahl then return false end
        if type(wahl.Klicken) == "function"
            and (wahl._erzeuger or wahl.sanaMenue) then
            wahl:Klicken(art)
        elseif wahl._skripte and wahl._skripte.OnClick then
            for _ = 1, 12 do
                if D.Vorlagenart() == art then break end
                wahl._skripte.OnClick(wahl)
            end
        end
        return D.Vorlagenart() == art
    end
    local function Aus(r) return Sp.Rahmenteil(r, "aussehen") end
    local function Text() return halter.marke and halter.marke._text end

    if type(halter) == "table" and halter.regler and wahl then
        local r = halter.regler
        local A_RAHMEN, B_RAHMEN = "spieler", "ziel"
        local PROBE_A, PROBE_B = 9, 13
        for _, x in ipairs({A_RAHMEN, B_RAHMEN}) do
            Sp.Erben(x, "aussehen", nil)
            Sp.Erben(x, "vorlage", nil)
        end
        local aVorher, bVorher = Aus(A_RAHMEN).radius, Aus(B_RAHMEN).radius
        wahr("17 die Probewerte sind nicht unterscheidbar -- dann"
            .. " beweist der Abschnitt nichts",
            PROBE_A ~= PROBE_B and PROBE_A ~= bVorher and PROBE_B ~= aVorher)

        -- d) gezählt wird, was bei den Knöpfen ankommt.
        local K = S.rahmen.knopf
        local echt, rufe = K.AlleAuffrischen, 0
        K.AlleAuffrischen = function(was, ...)
            if was == "aussehen" then rufe = rufe + 1 end
            return echt(was, ...)
        end

        -- a) und b)
        wahr("17 Vorlage A nicht zu stellen", VorlageStellen(A_RAHMEN))
        pruefe("17 der Regler zeigt nicht den Wert von A", r._wert, aVorher)
        r:SetValue(PROBE_A)
        pruefe("17 A: radius nicht geschrieben", Aus(A_RAHMEN).radius, PROBE_A)
        pruefe("17 A: Schreiben hat Rahmen B mitgezogen",
            Aus(B_RAHMEN).radius, bVorher)
        pruefe("17 die Knöpfe werden nicht aufgefrischt", rufe, 1)

        wahr("17 Vorlage B nicht zu stellen", VorlageStellen(B_RAHMEN))
        pruefe("17 B: der Regler zeigt nicht den Wert von B",
            r._wert, bVorher)
        r:SetValue(PROBE_B)
        pruefe("17 B: radius nicht geschrieben", Aus(B_RAHMEN).radius, PROBE_B)
        pruefe("17 B: Schreiben hat Rahmen A mitgezogen",
            Aus(A_RAHMEN).radius, PROBE_A)
        pruefe("17 eigen: die Beschriftung", Text(), "Eckradius")
        pruefe("17 eigen: gesperrt", halter._gesperrt, false)

        -- c) B erbt "aussehen" von A.
        pruefe("17 Sp.Erben nimmt aussehen nicht an",
            Sp.Erben(B_RAHMEN, "aussehen", A_RAHMEN), true)
        D.Auffrischen()
        pruefe("17 DER GEERBTE REGLER IST NICHT GESPERRT",
            halter._gesperrt, true)
        pruefe("17 der gesperrte Regler zeigt nicht den Wert der Quelle",
            r._wert, PROBE_A)
        wahr("17 DIE BESCHRIFTUNG SAGT NICHT, DASS GEERBT WIRD: "
            .. tostring(Text()),
            type(Text()) == "string" and Text():find("geerbt") ~= nil)
        -- Er frischt weiter auf: die Quelle ändert sich.
        Sp.Setzen(A_RAHMEN, "aussehen", "radius", 6)
        D.Auffrischen()
        pruefe("17 DER GESPERRTE REGLER FRISCHT NICHT MEHR AUF", r._wert, 6)
        -- DER RIEGEL IM DATENMODELL: an der Sperre vorbei schreiben.
        local vorher = Sp.Abdruck(A_RAHMEN, "aussehen")
        local rufeVorher = rufe
        laeuft("17 der Rückruf des gesperrten Reglers wirft",
            r.SetValue, r, 5)
        pruefe("17 DER ABSCHNITT DER QUELLE HAT SICH GEAENDERT, OBWOHL"
            .. " DER REGLER GESPERRT WAR",
            Sp.Abdruck(A_RAHMEN, "aussehen"), vorher)
        pruefe("17 ein abgewiesenes Schreiben frischt die Knöpfe auf",
            rufe, rufeVorher)
        pruefe("17 der abgewiesene Regler zeigt nicht wieder, was gilt",
            r._wert, 6)
        -- DIE ANDEREN BAUSTEINE SIND NICHT MITGESPERRT: geerbt ist
        -- "aussehen", nicht die Vorlage.
        local breite = nil
        for _, b in ipairs((D.radiusHalter:GetParent():GetParent()
            :GetParent()._sanaBausteine) or {}) do
            for _, fach in ipairs(b._sanaFaecher or {}) do
                for _, c in ipairs(fach._sanaBausteine or {}) do
                    for _, f2 in ipairs(c._sanaFaecher or {}) do
                        for _, e in ipairs(f2._sanaBausteine or {}) do
                            if e.regler and e ~= halter and e ~= D.lupeHalter then
                                breite = breite or e
                            end
                        end
                    end
                end
            end
        end
        wahr("17 kein Maßregler gefunden -- dann sagen die Zeilen"
            .. " darunter nichts", breite ~= nil)
        if breite then
            pruefe("17 aussehen geerbt sperrt auch die Maße",
                breite._gesperrt or false, false)
        end

        -- UND UMGEKEHRT: die VORLAGE geerbt, "aussehen" eigen -- der
        -- Eckradius bleibt bedienbar, die Maße nicht.
        Sp.Erben(B_RAHMEN, "aussehen", nil)
        pruefe("17 Sp.Erben nimmt vorlage nicht an",
            Sp.Erben(B_RAHMEN, "vorlage", A_RAHMEN), true)
        D.Auffrischen()
        pruefe("17 die geerbte VORLAGE sperrt den Eckradius",
            halter._gesperrt, false)
        if breite then
            pruefe("17 Gegenprobe: die Maße sind auf der geerbten"
                .. " Vorlage nicht gesperrt", breite._gesperrt, true)
        end
        r:SetValue(PROBE_B)
        pruefe("17 auf der geerbten Vorlage schreibt der Eckradius nicht",
            Aus(B_RAHMEN).radius, PROBE_B)
        pruefe("17 ... oder er schreibt in die Quelle",
            Aus(A_RAHMEN).radius, 6)

        -- Aufräumen.
        K.AlleAuffrischen = echt
        Sp.Erben(B_RAHMEN, "vorlage", nil)
        Sp.Setzen(A_RAHMEN, "aussehen", "radius", aVorher)
        Sp.Setzen(B_RAHMEN, "aussehen", "radius", bVorher)
        VorlageStellen(A_RAHMEN)
        D.Auffrischen()
    end
end

-------------------------------------------------
-- 18. FREIRAUM UM DEN KNOPF (0.79.0)
--
-- Verlangt: "Ich möchte einige Auren ausserhalb des Rahmens
-- platzieren, dazu wäre es schön, wenn im Template-Fenster Platz
-- geschaffen wird."
--
--   a) die Rechnung: wie weit ragt eine Region hinaus, je Anker;
--   b) der Kasten wächst um das, was hinausragt -- je Seite, auf 8
--      gerundet --, und der Knopf rückt im Kasten entsprechend ein;
--   c) wer nichts nach draußen legt, hat den Kasten von vorher;
--   d) der Knopf bleibt auf dem Schirm stehen: wächst links oder oben
--      Freiraum, weicht der Anker zurück;
--   e) eine Region ohne lesbare Größe zählt als Punkt und wirft
--      nicht.
-------------------------------------------------
do
    local RAND, BAND = 6, 16
    -- "weit" fuer Versaetze, die P.Punkt auf ganze Bildpunkte rundet
    -- (5,87 statt 6): die Stufe des Freiraums ist 8, ein Viertel
    -- Spielraum verwechselt also nichts.
    local function nah18(t, ist, soll, weit)
        if type(ist) ~= "number" or math.abs(ist - soll) > (weit or 0.01) then
            melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
        end
    end
    wahr("18 D.Hinausragen fehlt", type(D.Hinausragen) == "function")
    pruefe("18 das Raster", D.FREI_STUFE, 8)

    -- a) Die Rechnung, ohne Fenster. Knopf 100 x 40, Region 30 x 10.
    local function Ragt(anker, x, y, rb, rh)
        local f = {links = 0, rechts = 0, oben = 0, unten = 0}
        D.Hinausragen(f, {GetWidth = function() return rb end,
                          GetHeight = function() return rh end},
            {anker = anker, x = x, y = y}, 100, 40)
        return f
    end
    local FAELLE = {
        -- anker, x, y, {links, rechts, oben, unten}
        {"TOPLEFT", 0, 0, {0, 0, 0, 0}},
        {"TOPLEFT", 0, 14, {0, 0, 14, 0}},
        {"TOPLEFT", -9, 0, {9, 0, 0, 0}},
        {"TOPLEFT", 80, 0, {0, 10, 0, 0}},
        {"TOPLEFT", 0, -34, {0, 0, 0, 4}},
        {"BOTTOMRIGHT", 0, -12, {0, 0, 0, 12}},
        {"BOTTOMRIGHT", 5, 0, {0, 5, 0, 0}},
        {"BOTTOMRIGHT", -75, 0, {5, 0, 0, 0}},
        {"CENTER", 0, 0, {0, 0, 0, 0}},
        {"CENTER", 0, 20, {0, 0, 5, 0}},
        {"CENTER", -40, 0, {5, 0, 0, 0}},
        {"TOP", 0, 3, {0, 0, 3, 0}},
        {"RIGHT", 7, 0, {0, 7, 0, 0}},
    }
    for _, fall in ipairs(FAELLE) do
        local f = Ragt(fall[1], fall[2], fall[3], 30, 10)
        local name = string.format("18a %s %d/%d", fall[1], fall[2], fall[3])
        nah18(name .. " links", f.links, fall[4][1])
        nah18(name .. " rechts", f.rechts, fall[4][2])
        nah18(name .. " oben", f.oben, fall[4][3])
        nah18(name .. " unten", f.unten, fall[4][4])
    end
    -- DAS GROESSTE GEWINNT, und eine Region im Knopf nimmt nichts
    -- zurück.
    do
        local f = {links = 0, rechts = 0, oben = 0, unten = 0}
        local r = {GetWidth = function() return 30 end,
                   GetHeight = function() return 10 end}
        D.Hinausragen(f, r, {anker = "TOPLEFT", x = 0, y = 14}, 100, 40)
        D.Hinausragen(f, r, {anker = "TOPLEFT", x = 0, y = 5}, 100, 40)
        D.Hinausragen(f, r, {anker = "CENTER", x = 0, y = 0}, 100, 40)
        nah18("18a das Größte gewinnt nicht", f.oben, 14)
    end
    -- e) Größe geheim oder gar nicht da: ein Punkt, kein Fehler.
    do
        local GEHEIM = 3.14159
        welt.geheimzahlen = {[GEHEIM] = true}
        local f = {links = 0, rechts = 0, oben = 0, unten = 0}
        laeuft("18e geheime Größe wirft", D.Hinausragen, f,
            {GetWidth = function() return GEHEIM end,
             GetHeight = function() return GEHEIM end},
            {anker = "TOPLEFT", x = -4, y = 6}, 100, 40)
        nah18("18e Punkt links", f.links, 4)
        nah18("18e Punkt oben", f.oben, 6)
        nah18("18e Punkt rechts", f.rechts, 0)
        welt.geheimzahlen = nil
        laeuft("18e Region ohne Methoden wirft", D.Hinausragen, f, {},
            {anker = "TOPLEFT", x = 0, y = 0}, 100, 40)
        laeuft("18e Eintrag ohne Anker wirft", D.Hinausragen, f, {}, {}, 100, 40)
    end

    -- b) bis d) am Fenster, auf der Vorlage "gruppenziel": deren
    -- Vorgabe legt nichts nach draußen.
    local wahl = D.vorlagenwahl and D.vorlagenwahl.liste
    local function VorlageStellen(art)
        if not wahl then return false end
        if type(wahl.Klicken) == "function"
            and (wahl._erzeuger or wahl.sanaMenue) then
            wahl:Klicken(art)
        elseif wahl._skripte and wahl._skripte.OnClick then
            for _ = 1, 12 do
                if D.Vorlagenart() == art then break end
                wahl._skripte.OnClick(wahl)
            end
        end
        return D.Vorlagenart() == art
    end
    local ART = "gruppenziel"
    S.kern.speicher.Erben(ART, "vorlage", nil)
    wahr("18 Vorlage nicht zu stellen", VorlageStellen(ART))
    local v = V.Holen(ART)
    local B, H = v.breite, v.hoehe
    local fach, anker, knopf = D.vorschauFach, D.anker, D.vorschau
    wahr("18 kein Kasten", type(fach) == "table" and type(anker) == "table")
    local erster = V.Indikatoren(ART)[1]
    wahr("18 kein Indikator zum Verschieben", type(erster) == "table")

    if type(fach) == "table" and type(anker) == "table" and erster then
        local k = erster.kennung
        local alt = {anker = erster.anker, x = erster.x, y = erster.y}
        local function Punkt(rahmen)
            local p = rahmen._punkte and rahmen._punkte[#rahmen._punkte]
            return p or {}
        end
        local function Legen(a, x, y)
            V.Setzen(ART, k, "anker", a)
            V.Setzen(ART, k, "x", x)
            V.Setzen(ART, k, "y", y)
            D.Auffrischen()
        end

        -- c) Nichts draußen: der Kasten von vorher.
        Legen("TOPLEFT", 0, 0)
        local f0 = D.freiraum
        pruefe("18c Vorgabe ragt hinaus -- dann misst dieser Abschnitt"
            .. " nichts", f0.links + f0.rechts + f0.oben + f0.unten, 0)
        nah18("18c Kastenbreite ohne Freiraum", fach._breite, B + 2 * RAND)
        nah18("18c Kastenhöhe ohne Freiraum", fach._hoehe, H + 2 * RAND)
        nah18("18c Ankerhöhe ohne Freiraum", anker._hoehe, H + 2 * RAND + BAND)
        local ax0, ay0 = D.Anker()
        -- Eine GEMERKTE Lage, wie nach einem Zug am Greifband: die
        -- muss mitwandern, sonst steht der Kasten nach dem nächsten
        -- Öffnen da, wo er vor dem Wachsen stand.
        local lager = S.kern.speicher.Teil("designer")
        lager[ART] = lager[ART] or {}
        local lageVorher = lager[ART]["position"]
        lager[ART]["position"] = {"TOPLEFT", "TOPLEFT", ax0, ay0}

        -- b) Oben 20 hinaus: gerundet 24, NUR oben.
        Legen("TOPLEFT", 0, 20)
        nah18("18d die gemerkte Lage wandert nicht mit",
            lager[ART]["position"][4], ay0 + 24)
        local f1 = D.freiraum
        pruefe("18b oben nicht auf 8 gerundet", f1.oben, 24)
        pruefe("18b links ist mitgewachsen", f1.links, 0)
        pruefe("18b rechts ist mitgewachsen", f1.rechts, 0)
        pruefe("18b unten ist mitgewachsen", f1.unten, 0)
        nah18("18b Kastenhöhe wächst nicht um den Freiraum",
            fach._hoehe, H + 24 + 2 * RAND)
        nah18("18b Kastenbreite ist mitgewachsen", fach._breite, B + 2 * RAND)
        nah18("18b der Anker wächst nicht mit", anker._hoehe,
            H + 24 + 2 * RAND + BAND)
        -- d) Der Knopf bleibt stehen: der Anker ist um 24 nach OBEN
        --    gewichen (y zählt von der Oberkante nach unten negativ).
        local ax1, ay1 = D.Anker()
        nah18("18d der Anker weicht nach oben nicht zurück", ay1, ay0 + 24)
        nah18("18d der Anker ist zur Seite gewandert", ax1, ax0)

        -- Links 13 hinaus: gerundet 16; der Knopf rückt im Kasten ein
        -- und der Anker weicht nach links.
        Legen("TOPLEFT", -13, 20)
        local f2 = D.freiraum
        pruefe("18b links nicht auf 8 gerundet", f2.links, 16)
        nah18("18b Kastenbreite wächst nicht um den Freiraum",
            fach._breite, B + 16 + 2 * RAND)
        local p = Punkt(knopf)
        pruefe("18b der Knopf hängt nicht unten links im Kasten",
            p[1], "BOTTOMLEFT")
        nah18("18b der Knopf rückt nicht um den linken Freiraum ein",
            p[4], RAND + 16, 0.25)
        nah18("18b der Knopf rückt unten ein, wo nichts hinausragt",
            p[5], RAND, 0.25)
        local ax2, ay2 = D.Anker()
        nah18("18d der Anker weicht nach links nicht zurück", ax2, ax1 - 16)
        nah18("18d der Anker ist dabei in der Höhe gewandert", ay2, ay1)

        -- Unten und rechts: der Knopf rückt unten ein, der Anker
        -- bleibt (er ist die linke OBERE Ecke).
        Legen("BOTTOMRIGHT", 3, -10)
        local f3 = D.freiraum
        pruefe("18b unten nicht auf 8 gerundet", f3.unten, 16)
        pruefe("18b rechts nicht auf 8 gerundet", f3.rechts, 8)
        pruefe("18b links bleibt stehen, obwohl nichts mehr hinausragt",
            f3.links, 0)
        nah18("18b der Knopf rückt nicht um den unteren Freiraum ein",
            Punkt(knopf)[5], RAND + 16, 0.25)
        local ax3, ay3 = D.Anker()
        -- Zurück von (links 16, oben 24) auf (0, 0): der Anker kommt
        -- genau dorthin, wo er ohne Freiraum stand.
        nah18("18d der Anker kommt seitlich nicht zurück", ax3, ax0)
        nah18("18d der Anker kommt in der Höhe nicht zurück", ay3, ay0)

        -- UNTER EINER EINHEIT ZAEHLT NICHT (Rundung auf Bildpunkte).
        Legen("TOPLEFT", 0, 0.4)
        pruefe("18b ein Bruchteil macht acht Einheiten Freiraum",
            D.freiraum.oben, 0)

        -- DER WECHSEL DER VORLAGE VERSCHIEBT NICHTS: jede hat ihre
        -- eigene Lage, und der Unterschied im Freiraum zweier
        -- Vorlagen ist keine Bewegung.
        Legen("TOPLEFT", -13, 20)
        local axV, ayV = D.Anker()
        wahr("18d Wechsel weg", VorlageStellen("spieler"))
        wahr("18d Wechsel zurück", VorlageStellen(ART))
        local axN, ayN = D.Anker()
        nah18("18d der Vorlagenwechsel verschiebt den Anker seitlich",
            axN, axV)
        nah18("18d der Vorlagenwechsel verschiebt den Anker in der Höhe",
            ayN, ayV)

        -- Aufräumen.
        lager[ART]["position"] = lageVorher
        V.Setzen(ART, k, "anker", alt.anker)
        V.Setzen(ART, k, "x", alt.x)
        V.Setzen(ART, k, "y", alt.y)
        D.Auffrischen()
        VorlageStellen("spieler")
    end
end

print("---- designer_dry" .. (KARG and " (karg)" or "") .. ": " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
