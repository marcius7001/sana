--[[
Trockenlauf 0.22.0: DIE NAHT zwischen den beiden Haelften dieser Runde
-- der globalen Skala (Kern/Skala.lua) und dem Portrait
(Module/Portrait.lua).

Beide Haelften sind je für sich gemessen: skala_dry setzt die Skala
auf die sechs Halter, portrait_dry bringt das Bild an den Knopf. Was
KEINER der beiden messen konnte, ist die Stelle, an der sie sich
beruehren -- denn skala_dry kannte das Portrait nicht und portrait_dry
lief unter Skala 1.

Hier steht, was dort nicht steht:

  1. Die Skala kommt UEBER DIE ELTERNKETTE an der Portraittextur an.
     Das Teil ist eine Texture auf dem Knopf, der Knopf hängt am
     Halter, und nur der Halter bekommt SetScale.
  2. Unter einer Skala ungleich 1 kommt das Bild trotzdem an, und der
     Rückfall steht trotzdem.
  3. DER AUSSCHNITT IST VON DER SKALA UNBERUEHRT. SetTexCoord nimmt
     Bruchteile der Datei, keine Maße -- eine Skala, die hier
     mitmultipliziert, wäre ein verschobenes Klassensymbol.
  4. Das Bildpunktgitter des Teils FOLGT der Skala: ein Symbol von 26
     Einheiten ist unter jeder Skala eine GANZE Zahl von Bildpunkten
     breit.
  5. DER FUND DIESER RUNDE: ein Skalenwechsel liess die Teile am Knopf
     auf dem Gitter der ALTEN Skala stehen. Gemessen: unter Skala 1
     ist das 26er Symbol 26,133 Einheiten breit (49 Bildpunkte); nach
     dem Wechsel auf 0,71 wären das 34,80 Bildpunkte statt 35,00 --
     eine Fuenftelpixelkante an jedem Indikator, bis zufällig etwas
     anderes die Geometrie anfasst. Kern/Skala merkt darum ein
     Auffrischen vor.
  6. Und im Kampf hält die FOLGE: die sechs SetScale zuerst, das
     Auffrischen zuletzt. Lief es vorher, stellte es auf das alte
     Gitter -- und Kern/Kampf holte bis 0.22.0 über pairs nach, also
     in zufaelliger Folge.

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
    if type(ist) ~= "number" or math.abs(ist - soll) > (luft or 1e-9) then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end

local DATEIEN = Stube.AusToc(WURZEL, TOC)

-- Beide Dateien dieser Runde MUESSEN in der TOC stehen, und an ihrem
-- Platz. Dies ist der einzige Lauf, der BEIDE zugleich sieht -- und
-- genau hier fällt auf, wenn eine Zusammenführung eine von beiden
-- verloren oder doppelt eingetragen hat.
do
    local platz = {}
    for i, rel in ipairs(DATEIEN) do
        platz[rel] = (platz[rel] or 0) + 1
        if rel == "Kern/Skala.lua" then platz.skala = i end
        if rel == "Module/Portrait.lua" then platz.portrait = i end
        if rel == "Kern/Kampf.lua" then platz.kampf = i end
        if rel == "Module/Zustand.lua" then platz.zustand = i end
    end
    pruefe("0 Kern/Skala.lua steht nicht genau einmal in " .. TOC,
        platz["Kern/Skala.lua"], 1)
    pruefe("0 Module/Portrait.lua steht nicht genau einmal in " .. TOC,
        platz["Module/Portrait.lua"], 1)
    -- Kern/Skala braucht Kern/Kampf (Aufschiebung), Module/Portrait
    -- braucht die neun Quellen nicht, aber steht bei ihnen.
    wahr("0 Kern/Skala.lua laedt nicht NACH Kern/Kampf.lua",
        platz.skala and platz.kampf and platz.skala > platz.kampf)
    wahr("0 Module/Portrait.lua laedt nicht NACH Module/Zustand.lua",
        platz.portrait and platz.zustand and platz.portrait > platz.zustand)
end

local welt = {
    print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", klasse = "PRIEST", kraftTyp = 0, kraftToken = "MANA",
    zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER",
}

local S, u = Stube.Laden(WURZEL, DATEIEN, welt)

local function Feuern(ereignis, ...)
    local n = 0
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            local ok, err = pcall(f._skripte.OnEvent, f, ereignis, ...)
            if not ok then melde(ereignis .. " wirft: " .. tostring(err)) end
            n = n + 1
        end
    end
    return n
end

Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")

local V  = S.kern.vorlage
local Vs = S.kern.verschieben   -- die Griffe liegen HIER, nicht in Vorlage
local Px = S.kern.pixel
local Sk = S.kern.skala
local Kampf = S.kern.kampf
local I  = S.rahmen.indikator
local K  = S.rahmen.knopf
local G  = S.rahmen.gruppe
local MI = S.module.indikatoren
local P  = S.module.portrait

wahr("0 Kern/Skala.lua nicht geladen", type(Sk) == "table")
wahr("0 Module/Portrait.lua nicht geladen", type(P) == "table")
if type(Sk) ~= "table" or type(P) ~= "table" then
    print("---- naht_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

-- PRIEST aus CLASS_ICON_TCOORDS (Blizzard_SharedXML/SharedConstants
-- .lua:27, in beiden Quellbaeumen zeichengleich). Die REIHENFOLGE ist
-- die von SetTexCoord -- belegt durch
-- Blizzard_Communities/CommunitiesMemberList.lua:1280 in beiden
-- Baeumen: SetTexCoord(unpack(CLASS_ICON_TCOORDS[...])).
local PRIEST = {0.49609375, 0.7421875, 0.25, 0.5}

-- Die beiden Quellen, je ein Indikator von 26 x 26 -- die Maße des
-- Katalogs, damit hier nicht etwas anderes gemessen wird als das,
-- was der Nutzer bekommt.
local MASS = 26
local KENNUNG = {}
for _, name in ipairs({P.EINHEIT, P.KLASSE}) do
    local neu = V.Hinzufuegen("gruppe", {
        kennung = "naht_" .. name, art = "symbol", quelle = name,
        anker = "TOPLEFT", x = 2, y = -2, breite = MASS, hoehe = MASS,
        farbe = {1, 1, 1, 1}, an = true, wert = "",
    })
    wahr("0 " .. name .. ": Indikator nicht angelegt", type(neu) == "table")
    if type(neu) == "table" then KENNUNG[name] = neu.kennung end
end
MI.LauscherStellen()

local knopf = S.rahmen.gruppe.knoepfe[1]
wahr("0 kein Knopf", knopf ~= nil)
if not (knopf and KENNUNG[P.EINHEIT] and KENNUNG[P.KLASSE]) then
    print("---- naht_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

local function TeilVon(name)
    for _, e in ipairs(knopf.teile.indikatoren or {}) do
        if e.eintrag and e.eintrag.kennung == KENNUNG[name] then
            return e.teil, e.eintrag
        end
    end
    return nil
end

-- Wie viele BILDPUNKTE eine Breite von n Einheiten unter der Skala s
-- bedeutet. Faktor() ist 768/vRes, also wie viele Einheiten ein
-- Bildpunkt bei Skala 1 ist (Kern/Pixel, Blizzards eigene Rechnung in
-- PixelUtil.GetNearestPixelSize).
local function Bildpunkte(n, s)
    return n * s / Px.Faktor()
end
local function Ganz(n)
    return math.abs(n - math.floor(n + 0.5)) < 1e-6
end

local Halter = {}
do
    for _, eintrag in ipairs(Vs.griffe or {}) do
        if type(eintrag.ziel) == "table" then Halter[#Halter + 1] = eintrag.ziel end
    end
end
wahr("0 keine Halter angemeldet", #Halter > 0)

-------------------------------------------------
-- 1. Die Skala kommt UEBER DIE ELTERNKETTE an der Portraittextur an
--
-- Nur der HALTER bekommt SetScale (Kern/Skala skaliert jeden Halter
-- einzeln, keinen gemeinsamen Elternrahmen). Das Portraitteil ist
-- eine Texture auf dem Knopf, der Knopf hängt am Halter. Kommt die
-- Skala dort nicht an, rechnet Kern/Pixel mit dem falschen Gitter --
-- und keine andere Messung dieser Runde fällt darüber.
-------------------------------------------------
for _, w in ipairs({2, 0.71, 1}) do
    pruefe("1 Stellen(" .. w .. ") gibt nicht " .. w, Sk.Stellen(w), w)
    for _, name in ipairs({P.EINHEIT, P.KLASSE}) do
        local teil = TeilVon(name)
        wahr("1 " .. name .. ": kein Teil am Knopf", teil ~= nil)
        if teil then
            nah("1 " .. name .. ": die Skalierung kommt bei " .. w
                .. " nicht an der Textur an",
                teil.region:GetEffectiveScale(), w)
            -- UND DIE GEGENRICHTUNG: das Teil trägt KEINE eigene
            -- Skala. Saesse sie dort, multiplizierte sie sich mit der
            -- des Halters.
            pruefe("1 " .. name .. ": das Teil trägt eine eigene Skalierung",
                teil.region:GetScale(), 1)
        end
    end
end

-------------------------------------------------
-- 2. Unter einer Skala kommt das Bild an, und der Rückfall steht
-------------------------------------------------
Sk.Stellen(0.71)
K.AlleAuffrischen("groesse")
do
    local teil = TeilVon(P.EINHEIT)
    teil.region._portrait, teil.region._textur = nil, nil
    wahr("2 UNIT_PORTRAIT_UPDATE erreicht niemanden",
        Feuern("UNIT_PORTRAIT_UPDATE", "player") > 0)
    local teil2 = TeilVon(P.EINHEIT)
    wahr("2 unter einer Skalierung kommt kein Bild an",
        teil2.region._portrait ~= nil)
    if teil2.region._portrait then
        pruefe("2 disableMasking ist unter einer Skalierung nicht wahr",
            teil2.region._portrait[2], true)
    end
end

-------------------------------------------------
-- 3. DER AUSSCHNITT IST VON DER SKALA UNBERUEHRT
--
-- SetTexCoord nimmt BRUCHTEILE der Datei (alle vier Argumente
-- Nilable = false, SimpleTextureBaseAPIDocumentation.lua:580-592,
-- kein Returns-Block). Eine Skala hat dort nichts zu suchen -- wer
-- sie mitmultipliziert, zeigt ein verschobenes Klassensymbol, und
-- zwar je Schirm ein anderes.
-------------------------------------------------
for _, w in ipairs({2, 0.71, 0.5, 1}) do
    Sk.Stellen(w)
    K.AlleAuffrischen("groesse")
    local teil = TeilVon(P.KLASSE)
    teil.region._coord = nil
    Feuern("UNIT_PORTRAIT_UPDATE", "player")
    local c = TeilVon(P.KLASSE).region._coord or {}
    for i = 1, 4 do
        pruefe("3 der Ausschnitt " .. i .. " hängt bei Skalierung " .. w
            .. " an der Skalierung", c[i], PRIEST[i])
    end
end

-------------------------------------------------
-- 4. Das Bildpunktgitter des Teils FOLGT der Skala
--
-- Rahmen/Indikator stellt ein Symbol mit P.Groesse, und P.Groesse
-- rechnet seit 0.22.0 mit der WIRKSAMEN Skala der Region. Gemessen
-- wird in Bildpunkten und nicht in Einheiten: die Einheitenzahl SOLL
-- sich mit der Skala ändern, die Bildpunktzahl soll ganz bleiben.
-------------------------------------------------
for _, w in ipairs({1, 2, 0.71, 0.64, 0.6, 0.5, 1.37}) do
    Sk.Stellen(w)
    K.AlleAuffrischen("groesse")
    for _, name in ipairs({P.EINHEIT, P.KLASSE}) do
        local teil = TeilVon(name)
        local breite = teil.region:GetWidth()
        local bp = Bildpunkte(breite, Sk.Jetzt())
        wahr("4 " .. name .. ": unter Skalierung " .. w .. " liegt die Breite "
            .. tostring(breite) .. " nicht auf einem ganzen Bildpunkt ("
            .. string.format("%.4f", bp) .. ")", Ganz(bp))
        -- UND SIE IST NICHT NULL: eine Breite 0 laege auch auf einem
        -- ganzen Bildpunkt.
        wahr("4 " .. name .. ": Breite 0 unter Skalierung " .. w, breite > 0)
        -- UND SIE IST DAS, WAS Kern/Pixel UNTER DIESER Skala rechnet --
        -- nicht das, was es unter 1 rechnen würde.
        nah("4 " .. name .. ": nicht P.RundeGroesse(" .. MASS .. ", " .. w
            .. ")", breite, Px.RundeGroesse(MASS, w))
    end
end

-- UND DIE GEGENPROBE ZUR MESSUNG SELBST: unter 1 und unter 0,71 ist
-- die Breite WIRKLICH verschieden. Wäre sie gleich, wäre Abschnitt
-- 4 auch wahr, wenn die Skala nie ankaeme.
wahr("4 das Gitter unterscheidet 1 und 0,71 nicht -- diese Messung"
    .. " wäre blind", Px.RundeGroesse(MASS, 1) ~= Px.RundeGroesse(MASS, 0.71))

-------------------------------------------------
-- 5. DER FUND: ein Skalenwechsel stellt die Teile neu
--
-- Ohne das Auffrischen in Kern/Skala bleibt die Breite genau die
-- alte -- gemessen 26,133 Einheiten, was unter 0,71 nicht 35,00
-- sondern 34,80 Bildpunkte sind. Hier wird NUR Sk.Stellen gerufen,
-- KEIN AlleAuffrischen von Hand: dass das Stellen von selbst
-- geschieht, ist die Behauptung.
-------------------------------------------------
do
    Sk.Stellen(1)
    K.AlleAuffrischen("groesse")
    local teilVorher = TeilVon(P.EINHEIT)
    local regionVorher = teilVorher.region
    local vorher = regionVorher:GetWidth()
    nah("5 die Ausgangsbreite ist nicht die von Skalierung 1", vorher,
        Px.RundeGroesse(MASS, 1))

    -- NUR DIES. Kein Auffrischen von Hand.
    Sk.Stellen(0.71)

    local teil = TeilVon(P.EINHEIT)
    local nachher = teil.region:GetWidth()
    wahr("5 der Skalenwechsel liess das Teil auf dem alten Gitter"
        .. " stehen (" .. tostring(nachher) .. ")", nachher ~= vorher)
    nah("5 nach dem Wechsel steht das Teil nicht auf dem neuen Gitter",
        nachher, Px.RundeGroesse(MASS, 0.71))
    wahr("5 die Breite liegt nach dem Wechsel nicht auf einem ganzen"
        .. " Bildpunkt", Ganz(Bildpunkte(nachher, 0.71)))

    -- UND ES WURDE NEU GESTELLT, NICHT NEU GEBAUT. Das ist der ganze
    -- Grund für "groesse" statt "indikatoren": ein Neubau reisst
    -- jedes Teil ab und legt es wieder an (Module/Indikatoren.Neu),
    -- und zwar für JEDEN Knopf bei JEDER Raste des Reglers. Am
    -- Ergebnis ist das nicht zu sehen -- der Neubau füllt sofort
    -- wieder -- also wird an der IDENTITAET gemessen: dasselbe Teil
    -- und dieselbe Region wie vorher.
    --
    -- Ohne diese Zeilen wäre "stellt neu statt neu zu bauen" eine
    -- Behauptung, die keine Gegenprobe trifft; gemessen mit N03.
    wahr("5 der Skalenwechsel hat das Teil neu gebaut statt gestellt",
        teil == teilVorher)
    wahr("5 der Skalenwechsel hat die Region neu gebaut",
        teil.region == regionVorher)

    -- UND Sk.Alle STELLT GENAUSO. Es ist der Weg von
    -- /sana skala neu und der nach einem Zurücksetzen -- ohne das
    -- Auffrischen dort wäre der Befehl, den man gegen genau dieses
    -- Problem ruft, der eine, der es nicht behebt. Gemessen gegen das
    -- alte Gitter: erst von Hand auf das von Skala 1 stellen, dann
    -- Sk.Alle rufen, das den gespeicherten Wert 0,71 neu anwendet.
    do
        local teilA = TeilVon(P.EINHEIT)
        teilA.region:SetWidth(Px.RundeGroesse(MASS, 1))
        pruefe("5 Alle hat nicht alle sechs Rahmen gesehen",
            Sk.Alle(), #Halter)
        nah("5 Alle stellt die Teile nicht auf das Gitter der"
            .. " gespeicherten Skalierung",
            TeilVon(P.EINHEIT).region:GetWidth(),
            Px.RundeGroesse(MASS, 0.71))
    end

    -- UND DAS BILD IST DABEI NICHT VERLORENGEGANGEN.
    wahr("5 der Skalenwechsel hat das Bild verloren",
        teil.region._portrait ~= nil or teil.region._textur ~= nil)
end

-------------------------------------------------
-- 6. Im Kampf hält die FOLGE
--
-- Kern/Kampf holt seit 0.22.0 in der Folge nach, in der vorgemerkt
-- wurde. Vorher lief es über pairs, und pairs ist in Lua ungeordnet:
-- lief das Auffrischen vor den sechs SetScale, stellte es die Teile
-- auf das ALTE Gitter -- und der Lauf wäre trotzdem grün gewesen,
-- weil außerhalb des Kampfes alles sofort und damit in der richtigen
-- Folge läuft.
-------------------------------------------------
do
    Sk.Stellen(1)
    K.AlleAuffrischen("groesse")
    Kampf.Nachholen()

    welt.kampf = true
    -- DREI RASTEN IM KAMPF, nicht eine. Wer den Regler im Kampf
    -- bewegt, merkt jede Raste vor -- und ein Schlüssel, der dabei
    -- dreimal in die Folge geriete, liesse dieselbe Arbeit nach dem
    -- Kampf dreimal laufen. Darum kommt er nur beim ERSTEN Mal
    -- hinein (Kern/Kampf); gemessen mit N07.
    Sk.Stellen(1.2)
    Sk.Stellen(0.9)
    Sk.Stellen(0.64)

    -- Die Skala ist noch nicht da, das Teil also auch noch auf dem
    -- alten Gitter -- im Kampf ist Geometrie gesperrt.
    for _, h in ipairs(Halter) do
        pruefe("6 die Skalierung kam im Kampf doch an "
            .. tostring(h:GetName()), h:GetScale(), 1)
    end
    nah("6 das Teil wurde im Kampf schon gestellt",
        TeilVon(P.EINHEIT).region:GetWidth(), Px.RundeGroesse(MASS, 1))

    -- DIE FOLGE: das Auffrischen steht ZULETZT.
    local folge = Kampf.folge or {}
    pruefe("6 das Auffrischen steht nicht als letztes in der Folge",
        folge[#folge], Sk.SCHLUESSEL_STELLEN)
    wahr("6 die Folge ist leer", #folge > 1)
    -- UND DIE FOLGE IST OHNE DOPPELTE: ein Schlüssel, der zweimal
    -- darin steht, liefe zweimal.
    do
        local gesehen, doppelt = {}, 0
        for i = 1, #folge do
            if gesehen[folge[i]] then doppelt = doppelt + 1 end
            gesehen[folge[i]] = true
        end
        pruefe("6 ein Schlüssel steht doppelt in der Folge", doppelt, 0)
    end

    welt.kampf = false
    Kampf.Nachholen()

    for _, h in ipairs(Halter) do
        nah("6 die Skalierung wurde nach dem Kampf nicht nachgeholt an "
            .. tostring(h:GetName()), h:GetScale(), 0.64)
    end
    for _, name in ipairs({P.EINHEIT, P.KLASSE}) do
        local breite = TeilVon(name).region:GetWidth()
        nah("6 " .. name .. ": nach dem Kampf steht das Teil nicht auf"
            .. " dem neuen Gitter", breite, Px.RundeGroesse(MASS, 0.64))
        wahr("6 " .. name .. ": nach dem Kampf liegt die Breite nicht"
            .. " auf einem ganzen Bildpunkt",
            Ganz(Bildpunkte(breite, 0.64)))
    end
    -- UND DIE FOLGE IST LEER. Ein Nachholen, das die Folge stehen
    -- lässt, liesse sie endlos wachsen -- und beim nächsten Kampf
    -- liefe alte Arbeit mit.
    pruefe("6 die Folge ist nach dem Nachholen nicht leer",
        #(Kampf.folge or {}), 0)
    do
        local n = 0
        for _ in pairs(Kampf.offen) do n = n + 1 end
        pruefe("6 die Karte ist nach dem Nachholen nicht leer", n, 0)
    end
end

-------------------------------------------------
-- 7. Der Katalog trägt BEIDE Haelften
--
-- Zwei Portraiteintraege sind dazugekommen; die Skala hat am Katalog
-- nichts geändert. Gezaehlt wird hier, weil dies der einzige Lauf
-- ist, der beide Haelften zugleich geladen hat -- eine
-- Zusammenführung, die einen Eintrag verliert, fällt sonst nirgends
-- auf.
-------------------------------------------------
do
    local D = S.oberflaeche and S.oberflaeche.designer
    if type(D) == "table" and type(D.KATALOG) == "table" then
        local portraits = 0
        for _, e in ipairs(D.KATALOG) do
            local q = e.vorgabe and e.vorgabe.quelle
            if q == P.EINHEIT or q == P.KLASSE then
                portraits = portraits + 1
            end
        end
        pruefe("7 nicht genau zwei Portraiteintraege im Katalog",
            portraits, 2)
    end
end

Sk.Stellen(1)

if LAUT then
    print("   | Faktor " .. string.format("%.6f", Px.Faktor())
        .. ", Vorschlag " .. string.format("%.2f", Sk.Vorschlag()))
end

if fehler == 0 then
    print("naht_dry: alles gut")
else
    print("---- naht_dry: " .. fehler .. " Fehler")
end
os.exit(fehler > 0 and 1 or 0)
