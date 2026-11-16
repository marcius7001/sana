--[[
Abgerundete Ecken, Rand und Hintergrund.

Das Verfahren ist NEUN-TEILE-MASKE, und es ist gemessen, nicht geraten:
genau so läuft es im Vorgänger auf diesem Client (nach demselben Vorbild wie ForeverUnitFrames und DandersUI). Blizzards
Doku sagt nirgends, dass SetTextureSliceMargins auf einer MaskTexture wirkt --
der laufende Client sagt es.

    maske:SetTexture(datei, "CLAMP", "CLAMP")
    maske:SetTextureSliceMargins(r, r, r, r)
    maske:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)

Der Client zeichnet eine Eckzelle so viele UI-Einheiten groß, wie der Rand in
Texeln angibt. Darum eine Datei je Radius (Media/Rund/RundNN.tga, LochNN.tga,
erzeugt von Media/Rund/Grafiken_erzeugen.py). Die Ecken behalten ihre Form bei
jeder Rahmengröße, gedehnt werden nur Kanten und Mitte -- eine einzelne
gestreckte Maske macht aus 300 x 60 ein Oval.

Zwei Masken auf derselben Textur ergeben ihren SCHNITT (Masken
multiplizieren). Daraus entsteht der Ring des Randes: innerhalb der
Aussenform UND außerhalb des Lochs.

Zur Vorgeschichte, damit es niemand nochmal versucht: 0.4.0 hat die Ecken aus
vier Kreisquadranten plus einer Treppe aus Farbflächen gebaut, weil es im
Spiel keine Gegenform ("Quadrat minus Kreis") als Textur gibt. Das sah
gestuft aus. Die Maske braucht die Gegenform gar nicht -- sie schneidet die
Textur selbst zu, kantengeglättet.
]]
local _, S = ...
local A = {}
S.kern.aussehen = A

local P = S.kern.pixel
local W = S.kern.werte

local ORDNER = "Interface\\AddOns\\" .. S.ORDNER .. "\\Media\\Rund\\"
local RADIUS_MAX = 16       -- so viele Dateien gibt es; siehe Grafiken_erzeugen.py

-- Schlagschatten. Beide Zahlen stehen auch in
-- Media/Rund/Grafiken_erzeugen.py und müssen übereinstimmen: die
-- Neun-Teile-Ränder der Schattengrafiken sind daraus gerechnet.
local SCHATTEN = 7          -- so weit überragt der Schatten den Knopf
local VERSATZ = 2           -- und so weit ist er nach unten gerückt

-- Die weiße Fläche. EINE Stelle im Baum nennt diesen Pfad, und
-- Pruefung/gerippe_dry.lua besteht darauf (Abschnitt 5b). Wer eine
-- einfarbige Fläche braucht -- Grund, Ring, Glanzkante --, nimmt
-- A.WEISS und schreibt den Pfad nicht ab.
local WEISS = "Interface\\Buttons\\WHITE8x8"
A.WEISS = WEISS

local HINTERGRUND = {0.08, 0.08, 0.08, 0.9}
local RAND = {0, 0, 0, 1}
local RADIUS = 4
local DICKE = 1

local function Radius(r)
    if type(r) ~= "number" then return RADIUS end
    r = math.floor(r + 0.5)
    if r < 0 then return 0 end
    if r > RADIUS_MAX then return RADIUS_MAX end
    return r
end
A.Radius = Radius

local function Kopie(farbe, vorgabe)
    if type(farbe) ~= "table" then return {vorgabe[1], vorgabe[2], vorgabe[3], vorgabe[4]} end
    return {farbe[1] or vorgabe[1], farbe[2] or vorgabe[2],
            farbe[3] or vorgabe[3], farbe[4] or vorgabe[4]}
end

-------------------------------------------------
-- Kann dieser Client das?
--
-- Gefragt wird nach dem Werkzeug, nicht nach der Version. Fehlt etwas,
-- bleiben die Flächen eckig -- das Addon scheitert daran nie.
-------------------------------------------------
local kann = nil

function A.KannRunden()
    if kann ~= nil then return kann end
    kann = false
    if not (Enum and Enum.UITextureSliceMode
        and Enum.UITextureSliceMode.Stretched) then return false end

    -- Eine Probemaske anlegen und formen. Ein Client ohne
    -- SetTextureSliceMargins auf MaskTexture fällt hier durch, statt
    -- später mitten in einem Knopf zu werfen.
    local probe = W.Ruf(CreateFrame, "Frame")
    if not probe or type(probe.CreateMaskTexture) ~= "function" then return false end
    local maske = W.Ruf(probe.CreateMaskTexture, probe)
    if not maske then return false end
    if type(maske.SetTextureSliceMargins) ~= "function" then return false end
    if not W.Gelingt(maske.SetTexture, maske, ORDNER .. "Rund04.tga", "CLAMP", "CLAMP") then
        return false
    end
    if not W.Gelingt(maske.SetTextureSliceMargins, maske, 4, 4, 4, 4) then return false end
    if not W.Gelingt(maske.SetTextureSliceMode, maske,
        Enum.UITextureSliceMode.Stretched) then return false end

    kann = true
    return true
end

-- Der Pfad einer Rundgrafik. EINE Stelle nennt ihn -- wer ihn
-- abschreibt, hat ihn beim nächsten Umbenennen des Ordners still
-- falsch. Gebraucht wird er außerhalb seit 0.35.0: der Griff des
-- Schiebereglers ist Rund16.tga, auf 32 Texeln ein Kreis.
function A.RundDatei(radius, art)
    return ("%s%s%02d.tga"):format(ORDNER, art or "Rund", Radius(radius))
end

-- Eine Maske auf Form bringen. CLAMP setzt die Randtexel jenseits des
-- Maskenrechtecks fort -- ohne das wäre alles außerhalb unsichtbar.
local function MaskeFormen(maske, art, radius, rand)
    if not W.Gelingt(maske.SetTexture, maske,
        ("%s%s%02d.tga"):format(ORDNER, art, radius), "CLAMP", "CLAMP") then
        return false
    end
    W.Gelingt(maske.SetTextureSliceMargins, maske, rand, rand, rand, rand)
    W.Gelingt(maske.SetTextureSliceMode, maske, Enum.UITextureSliceMode.Stretched)
    return true
end

-------------------------------------------------
-- A.Maske: eine beliebige Textur abrunden
--
-- Gedacht für Balken: die Maske liegt auf dem GANZEN Rahmen, die
-- Fülltextur schrumpft darunter. Damit ist das linke Ende rund und das
-- rechte Ende einer halb gefüllten Leiste gerade -- so soll es sein.
-------------------------------------------------
function A.Maske(eltern, radius)
    if not eltern then return nil end
    if not A.KannRunden() then return nil end
    if type(eltern.CreateMaskTexture) ~= "function" then return nil end

    -- radius == nil heißt: "ich hänge mich nur an, den Radius
    -- bestimmt ein anderer". Ohne diese Frage setzt jeder Anhaenger
    -- den Radius mit -- und wer ihn nicht kennt, setzt den Rückfall.
    -- Genau so hat in 0.9.2 der Ressourcenbalken den eben gestellten
    -- Wert des Lebensbalkens wieder auf 4 gezogen, und der Regler
    -- "Eckradius" wirkte scheinbar nicht mehr.
    --
    -- EINE Maske je Knopf heißt auch EIN Radius.
    local vorhanden = eltern._sanaMaske
    if vorhanden then
        if radius ~= nil then vorhanden:Radius(radius) end
        return vorhanden
    end

    local maske = W.Ruf(eltern.CreateMaskTexture, eltern)
    if not maske then return nil end
    maske:SetAllPoints(eltern)

    local m = {maske = maske, radius = Radius(radius), angehaengt = {}}

    function m:Radius(r)
        self.radius = Radius(r)
        MaskeFormen(self.maske, "Rund", self.radius, self.radius)
        return self
    end

    function m:An(textur)
        if not textur or type(textur.AddMaskTexture) ~= "function" then return self end
        -- Nie doppelt anhängen: der Client zählt Masken je Textur.
        if self.angehaengt[textur] then return self end
        if W.Gelingt(textur.AddMaskTexture, textur, self.maske) then
            self.angehaengt[textur] = true
        end
        return self
    end

    function m:Ab(textur)
        if not textur or not self.angehaengt[textur] then return self end
        W.Gelingt(textur.RemoveMaskTexture, textur, self.maske)
        self.angehaengt[textur] = nil
        return self
    end

    m:Radius(radius)
    eltern._sanaMaske = m
    return m
end

-------------------------------------------------
-- A.Teilmaske: EINE Region abrunden, nicht den ganzen Rahmen
--
-- A.Maske oben deckt den ganzen Elternrahmen ab (SetAllPoints) und
-- hält genau EINE Maske je Rahmen. Ein Indikator ist aber nur ein
-- Stück des Knopfes, und mehrere Stücke desselben Knopfes brauchen
-- verschiedene Formen. Darum hängt diese Maske an der REGION und wird
-- an ihr gemerkt.
--
-- Eine Maske ist ein Kind des Rahmens (CreateMaskTexture gibt es nur
-- dort), ihre PUNKTE zeigen aber auf die Region -- dasselbe Muster wie
-- bei der Dispelflut, nur eine Ebene tiefer.
--
-- ZWEI FORMEN, zwei Wege, und beide mit Grund:
--
--   "weich"  Sanas RundNN-Masken, Radius in Rahmeneinheiten. Eine
--            Neun-Teile-Maske: die Ecken behalten ihre Größe, die
--            Mitte wird gedehnt. Darum ist sie bei jeder Kantenlänge
--            gleich stark abgerundet -- und darum ist sie NICHT rund,
--            sobald die Kante mehr als 2 x RADIUS_MAX (32) beträgt.
--
--   "rund"   Blizzards eigene Kreismaske,
--            Interface\CharacterFrame\TempPortraitAlphaMask. Sie ist
--            EINE Grafik ohne Slice-Margins und wird als Ganzes
--            gedehnt -- also bei jeder Größe ein Kreis. Belegt an
--            Blizzards eigenem Gebrauch: Blizzard_AdventuresPuck.xml,
--            AzeriteEmpoweredItemPowerMixin.xml, GamepadReticle.xml,
--            CommunitiesList.xml (beide Bäume), immer mit
--            hWrapMode/vWrapMode = CLAMPTOBLACKADDITIVE.
--
-- Mit Sanas Masken allein wäre ein 60 Einheiten großes Porträt nicht
-- rund zu bekommen; mit Blizzards allein gäbe es keine Zwischenstufe.
-------------------------------------------------
local KREIS_DATEI = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
A.KREIS_DATEI = KREIS_DATEI

function A.Teilmaske(region, form, radius)
    if not region then return nil end
    if not A.KannRunden() then return nil end
    local eltern = W.Ruf(region.GetParent, region)
    if not eltern or type(eltern.CreateMaskTexture) ~= "function" then
        return nil
    end

    local m = region._sanaTeilmaske
    if not m then
        local maske = W.Ruf(eltern.CreateMaskTexture, eltern)
        if not maske then return nil end
        m = {maske = maske, region = region, form = nil, radius = nil,
             an = false}

        function m:Formen(form2, radius2)
            -- Nichts neu setzen, was schon steht: SetTexture auf einer
            -- Maske ist je Auffrischung ein Dateizugriff, und ein
            -- Porträt frischt bei jedem Ereignis auf.
            if self.form == form2 and self.radius == radius2 then
                return true
            end
            local ok
            if form2 == "rund" then
                ok = W.Gelingt(self.maske.SetTexture, self.maske,
                    KREIS_DATEI, "CLAMPTOBLACKADDITIVE",
                    "CLAMPTOBLACKADDITIVE")
            else
                ok = MaskeFormen(self.maske, "Rund", Radius(radius2),
                    Radius(radius2))
            end
            if not ok then return false end
            self.form, self.radius = form2, radius2
            return true
        end

        function m:An()
            if self.an then return true end
            if type(self.region.AddMaskTexture) ~= "function" then
                return false
            end
            if not W.Gelingt(self.region.AddMaskTexture, self.region,
                self.maske) then
                return false
            end
            self.an = true
            return true
        end

        function m:Ab()
            if not self.an then return true end
            W.Gelingt(self.region.RemoveMaskTexture, self.region,
                self.maske)
            self.an = false
            return true
        end

        -- Die Punkte folgen der Region. Sie werden HIER gesetzt, beim
        -- Anlegen -- im Kampf ist SetPoint auf einem Kind eines
        -- geschützten Knopfes gesperrt, und eine Maske, die erst beim
        -- ersten Gebrauch ihre Punkte bekäme, hätte im Kampf keine.
        m.maske:SetAllPoints(region)
        region._sanaTeilmaske = m
    end

    if not m:Formen(form, radius) then return nil end
    return m
end

-------------------------------------------------
-- A.Rundrahmen: Hintergrundfläche mit Rand
--
-- Zwei Texturen auf einem eigenen Kind von ziel:
--   fläche  weiß, eingefärbt, mit der Rund-Maske   -> runder Grund
--   ring     weiß, eingefärbt, mit Rund UND Loch    -> Rand als Ring
--
-- Auf ziel selbst wird nie Größe oder Punkt gesetzt: ziel kann ein
-- geschützter Rahmen sein, und dort ist Geometrie im Kampf gesperrt.
-------------------------------------------------
function A.Rundrahmen(ziel, optionen)
    if not ziel then return nil end
    if ziel._sanaRundrahmen then return ziel._sanaRundrahmen end
    optionen = optionen or {}

    local rahmen = CreateFrame("Frame", nil, ziel)
    rahmen:SetAllPoints(ziel)
    local ebene = W.Zahl(W.Ruf(ziel.GetFrameLevel, ziel)) or 1
    rahmen:SetFrameLevel(math.max(0, ebene - 1))

    local lage = optionen.ebene or "BACKGROUND"
    local flaeche = rahmen:CreateTexture(nil, lage, nil, 0)
    flaeche:SetAllPoints(rahmen)
    flaeche:SetTexture(WEISS)

    local ring = rahmen:CreateTexture(nil, lage, nil, 1)
    ring:SetAllPoints(rahmen)
    ring:SetTexture(WEISS)

    -- KEIN "x and false or y": in Lua gibt das IMMER y, weil false
    -- die und-Kette nicht uebersteht. Genau so stand es hier, seit es
    -- A.Rundrahmen gibt -- "rand = false" legte also trotzdem einen
    -- Rand an. Aufgefallen ist es erst in 0.35.0, als
    -- Oberflaeche/Stil.lua den ersten randlosen Rundrahmen brauchte:
    -- bis dahin rief niemand mit false, und der Zweig war toter Code.
    local rand = Kopie(optionen.rand, RAND)
    if optionen.rand == false then rand = false end

    local form = {
        rahmen = rahmen,
        flaeche = flaeche,
        ring = ring,
        radius = Radius(optionen.radius),
        dicke = type(optionen.randDicke) == "number" and optionen.randDicke or DICKE,
        hintergrund = Kopie(optionen.hintergrund, HINTERGRUND),
        rand = rand,
    }

    if A.KannRunden() and type(rahmen.CreateMaskTexture) == "function" then
        form.aussen = W.Ruf(rahmen.CreateMaskTexture, rahmen)
        form.innen = W.Ruf(rahmen.CreateMaskTexture, rahmen)
        form.loch = W.Ruf(rahmen.CreateMaskTexture, rahmen)
        if form.aussen then
            form.aussen:SetAllPoints(rahmen)
            W.Gelingt(flaeche.AddMaskTexture, flaeche, form.aussen)
            W.Gelingt(ring.AddMaskTexture, ring, form.aussen)
        end
        if form.loch then
            W.Gelingt(ring.AddMaskTexture, ring, form.loch)
        end
    end

    function form:Formen()
        local r = self.radius
        if self.aussen then MaskeFormen(self.aussen, "Rund", r, r) end
        if self.loch then
            -- Das Loch ist um die Randdicke kleiner. Seine Maske liegt
            -- eine UI-Einheit größer als das Loch selbst, denn
            -- LochNN.tga hat ringsum einen deckenden Texel.
            local innen = Radius(math.floor(r - self.dicke + 0.5))
            MaskeFormen(self.loch, "Loch", innen, innen + 1)
            local d = self.dicke - 1
            self.loch:ClearAllPoints()
            P.Punkt(self.loch, "TOPLEFT", self.rahmen, "TOPLEFT", d, -d)
            P.Punkt(self.loch, "BOTTOMRIGHT", self.rahmen, "BOTTOMRIGHT", -d, d)
        end
        return self
    end

    function form:Hintergrund(r, g, b, a)
        self.hintergrund = {r, g, b, a == nil and 1 or a}
        self.flaeche:SetVertexColor(r, g, b, self.hintergrund[4])
        return self
    end

    function form:Rand(r, g, b, a)
        if r == nil then
            self.rand = false
            self.ring:Hide()
            return self
        end
        self.rand = {r, g, b, a == nil and 1 or a}
        self.ring:SetVertexColor(r, g, b, self.rand[4])
        self.ring:Show()
        return self
    end

    function form:Radius(n)
        self.radius = Radius(n)
        return self:Formen()
    end

    function form:Dicke(n)
        if type(n) == "number" then self.dicke = n end
        return self:Formen()
    end

    function form:Zeigen()
        self.rahmen:Show()
        return self
    end

    function form:Verstecken()
        self.rahmen:Hide()
        return self
    end

    local h = form.hintergrund
    form:Hintergrund(h[1], h[2], h[3], h[4])
    if form.rand then
        local f = form.rand
        form:Rand(f[1], f[2], f[3], f[4])
    else
        form:Rand(nil)
    end
    form:Formen()

    ziel._sanaRundrahmen = form
    return form
end

-------------------------------------------------
-- A.Schatten: weicher Schlagschatten unter einem Rahmen
--
-- Ein eigener Rahmen, der ziel um SCHATTEN überragt und um VERSATZ
-- nach unten gerückt ist, eine Ebene UNTER ziel, mit einer
-- Neun-Teile-Grafik darauf. Dieselbe Technik wie bei den Masken, nur
-- auf einer GEWÖHNLICHEN Textur: der Schatten wird gezeichnet, nicht
-- geschnitten.
--
-- WARUM NEUN TEILE und nicht eine gedehnte Grafik: ein Schatten, der
-- mitgedehnt wird, ist an den langen Kanten breiter als an den kurzen.
-- Bei einem Knopf von 140 x 46 sieht man das sofort. Die Eckzellen
-- behalten ihre Form, gedehnt werden nur Kanten und Mitte -- und die
-- Mitte ist leer.
--
-- WARUM DIE MITTE LEER IST: der Knopf liegt darüber, aber sein
-- Hintergrund ist halb durchsichtig (Vorgabe 0,9). Ein Schatten unter
-- der ganzen Fläche würde ihn abdunkeln, und zwar genau dort, wo der
-- Lebensbalken nicht füllt.
--
-- WARUM ZWEI LAGEN: eine Textur kann nicht mehr als Deckkraft 1. Für
-- Stärken über 100 % liegt dieselbe Grafik ein zweites Mal darüber und
-- nimmt den Überhang. Bis 100 % ist die zweite Lage auf 0 und damit
-- genau wie eine einzige.
--
-- RÜCKGABE nil, wenn A.KannRunden() nicht trägt. Ohne
-- SetTextureSliceMargins wird die Grafik gedehnt statt geschnitten,
-- und das ist ein verwaschener Fleck -- schlechter als kein Schatten.
-- Ein fehlender DATEIPFAD fällt dagegen gar nicht auf: SetTexture
-- wirft nicht, die Fläche bleibt leer. Eine Existenzprüfung für Pfade
-- gibt es nicht; nur das Auge im Spiel sieht das.
-------------------------------------------------
A.SCHATTEN = SCHATTEN
A.VERSATZ = VERSATZ

-- Welche Datei und welcher Neun-Teile-Rand zu einem Radius gehören.
--
-- Radius 0 ist SchattenEckig.tga -- eine Datei SchattenRund00.tga gibt
-- es absichtlich nicht, sie wäre Texel für Texel dieselbe Grafik unter
-- einem zweiten Namen (Media/Rund/Grafiken_erzeugen.py sagt es auch).
function A.SchattenDatei(radius)
    local r = Radius(radius)
    if r <= 0 then return "SchattenEckig.tga", SCHATTEN + VERSATZ end
    return ("SchattenRund%02d.tga"):format(r), SCHATTEN + VERSATZ + r
end

function A.Schatten(ziel, optionen)
    if not ziel then return nil end
    if ziel._sanaSchatten then return ziel._sanaSchatten end
    if not A.KannRunden() then return nil end
    optionen = optionen or {}

    local rahmen = CreateFrame("Frame", nil, ziel)
    -- EINE EBENE UNTER ziel. Ein Kind bekommt vom Spiel die Ebene des
    -- Elternteils plus eins; ohne diese Zeile läge der Schatten also
    -- ÜBER dem Knopf und deckte ihn zu. Gefragt wird mit W.Ruf, weil
    -- ziel ein geschützter Rahmen sein darf.
    local ebene = W.Zahl(W.Ruf(ziel.GetFrameLevel, ziel)) or 1
    rahmen:SetFrameLevel(math.max(0, ebene - 1))
    -- KEINE MAUS. Der Schatten ragt über den Knopf hinaus und liegt
    -- damit über den Nachbarknöpfen; nähme er Mausereignisse an,
    -- fingen sieben Pixel Rand die Klicks des Nachbarn ab. Ein Frame
    -- ist von sich aus mausfrei -- hier steht es trotzdem, damit ein
    -- Trockenlauf es FRAGEN kann.
    rahmen:EnableMouse(false)

    -- Geometrie über P.Punkt: der Versatz ist zwei UI-Einheiten, und
    -- auf einer fremden Auflösung wären das 2,6 Bildpunkte.
    P.Punkt(rahmen, "TOPLEFT", ziel, "TOPLEFT", -SCHATTEN, SCHATTEN - VERSATZ)
    P.Punkt(rahmen, "BOTTOMRIGHT", ziel, "BOTTOMRIGHT",
        SCHATTEN, -(SCHATTEN + VERSATZ))

    local lagen = {}
    for i = 1, 2 do
        local tex = rahmen:CreateTexture(nil, "BACKGROUND", nil, i - 1)
        tex:SetAllPoints(rahmen)
        tex:SetAlpha(0)
        lagen[i] = tex
    end

    local form = {
        rahmen = rahmen,
        lagen = lagen,
        radius = Radius(optionen.radius),
        staerke = type(optionen.staerke) == "number" and optionen.staerke or 100,
        an = optionen.an and true or false,
        datei = nil,
    }

    -- Ein- und Ausschalten läuft über ALPHA, nicht über Show/Hide.
    -- Grund: dieser Rahmen ist ein Kind des Knopfes, und ein Kind
    -- eines geschützten Rahmens erbt den Schutz -- Show/Hide darauf
    -- ist im Kampf gesperrt. SetAlpha ist es nicht; Kern/Deckkraft
    -- setzt im Kampf ohnehin Alpha. Ein Rahmen, der dasteht und
    -- nichts zeigt, kostet nichts.
    function form:Stellen()
        local s = self.an and (self.staerke / 100) or 0
        if s <= 0 then
            for _, tex in ipairs(self.lagen) do tex:SetAlpha(0) end
            return self
        end
        local datei, rand = A.SchattenDatei(self.radius)
        if datei ~= self.datei then
            for _, tex in ipairs(self.lagen) do
                W.Gelingt(tex.SetTexture, tex, ORDNER .. datei)
                W.Gelingt(tex.SetTextureSliceMargins, tex, rand, rand, rand, rand)
                W.Gelingt(tex.SetTextureSliceMode, tex,
                    Enum.UITextureSliceMode.Stretched)
            end
            self.datei = datei
        end
        -- Erste Lage bis 1, die zweite nimmt den Überhang.
        self.lagen[1]:SetAlpha(math.min(1, s))
        self.lagen[2]:SetAlpha(math.max(0, math.min(1, s - 1)))
        return self
    end

    function form:An(wahr)
        self.an = wahr and true or false
        return self:Stellen()
    end

    function form:Radius(n)
        self.radius = Radius(n)
        return self:Stellen()
    end

    function form:Staerke(prozent)
        if type(prozent) == "number" then self.staerke = prozent end
        return self:Stellen()
    end

    form:Stellen()
    ziel._sanaSchatten = form
    return form
end

-------------------------------------------------
-- Balkentexturen: welche trägt DIESER Client?
--
-- Ein Pfad, den es nicht gibt, WIRFT NICHT -- die Fläche bleibt
-- schlicht leer. Eine fest verdrahtete Liste würde also auf dem
-- einen Client Einträge anbieten, die dort nichts zeigen, und der
-- Nutzer suchte den Fehler bei sich. Darum wird gefragt, nicht
-- geschlossen -- wie bei A.KannRunden.
--
-- Zwei Fragen, zwei Belege (beide Quellbäume, zeichengleich):
--
--   1. GIBT ES DEN ATLAS? C_Texture.GetAtlasInfo trägt in
--      Blizzard_APIDocumentationGenerated/TextureUtilsDocumentation.lua
--      MayReturnNothing = true. Kommt nichts zurück, hat dieser
--      Client den Atlas nicht. Das ist die Existenzprüfung für
--      Atlanten -- für einen Dateipfad gibt es keine.
--
--   2. NIMMT DER BALKEN SIE AN? SimpleStatusBar:SetStatusBarTexture
--      gibt laut SimpleStatusBarAPIDocumentation.lua einen
--      Erfolgswert zurück (success, bool, Nilable = false). Er fängt
--      nur den groben Fehlschlag; ein formal gültiger Tippfehler
--      kommt durch. Mehr ist aus Lua nicht zu holen.
--
-- Es gibt KEIN StatusBar:SetStatusBarAtlas (null Treffer in beiden
-- Bäumen, fehlt auch in der Doku). Ein Atlas geht über
-- SetStatusBarTexture(name) -- genau so macht es Blizzard selbst in
-- Blizzard_UIWidgets/Blizzard_UIWidgetTemplateBase.lua, UpdateBarFill.
-------------------------------------------------
local BALKEN_VORGABE = WEISS
A.BALKEN_VORGABE = BALKEN_VORGABE

-------------------------------------------------
-- Sanas eigene Balkentexturen (0.76.0)
--
-- Verlangt: "ich haette gern mehr Texturen fuer die Balken ... kannst
-- du welche erzeugen und vorschlagen", und nach der Vorschau: "ja
-- mach die alle fertig".
--
-- ERZEUGT, NICHT GESAMMELT: Media/Balken/Grafiken_erzeugen.py, zwoelf
-- Dateien 256 x 32, graustufig -- die Farbe kommt aus der Scheitel-
-- farbe des Balkens. "datei" ist der Dateiname (ohne Umlaut), "text"
-- der Name in der Auswahl.
--
-- "kachelt" tragen die drei mit einem Muster in der BREITE. Gestreckt
-- wuerde es mit der Balkenlaenge verzerrt -- siehe A.KachelStellen.
--
-- DIE LISTE STEHT HIER UND NICHT IN Oberflaeche/Fenster: ob eine
-- Textur kachelt, fragt jedes Balkenmodul, und die Module laden vor
-- der Oberflaeche. Die Auswahl dort haengt diese Liste an ihre
-- Kandidaten.
-------------------------------------------------
local BALKEN_ORDNER = (type(S.ORDNER) == "string" and S.ORDNER ~= "")
    and ("Interface\\AddOns\\" .. S.ORDNER .. "\\Media\\Balken\\") or nil
local BALKEN_FORMEN = {
    {datei = "Sanft",    text = "Sanft"},
    {datei = "Matt",     text = "Matt"},
    {datei = "Glas",     text = "Glas"},
    {datei = "Woelbung", text = "Wölbung"},
    {datei = "Kante",    text = "Kante"},
    {datei = "Tal",      text = "Tal"},
    {datei = "Glut",     text = "Glut"},
    {datei = "Stahl",    text = "Stahl"},
    {datei = "Band",     text = "Band"},
    {datei = "Streifen", text = "Streifen", kachelt = true},
    {datei = "Rippen",   text = "Rippen",   kachelt = true},
    {datei = "Korn",     text = "Korn",     kachelt = true},
    -- SECHS GERENDERTE (0.109.0), aus Media/Balken/Grafiken_rendern.py:
    -- Hoehenfelder, von Blender beleuchtet. "Sand" kachelt mit der
    -- ganzen Breite der Datei.
    {datei = "Rohr",     text = "Rohr"},
    {datei = "Rillen",   text = "Rillen"},
    {datei = "Segmente", text = "Segmente", kachelt = true},
    {datei = "Schuppen", text = "Schuppen", kachelt = true},
    {datei = "Diamant",  text = "Diamant",  kachelt = true},
    {datei = "Sand",     text = "Sand",     kachelt = true},
    -- HOLZ (0.124.0), aus Media/Balken/Holz_erzeugen.py: Maserung mit
    -- Astaugen, grau wie alle -- kachelt mit der ganzen Breite.
    {datei = "Holz",     text = "Holz",     kachelt = true},
}
local BALKEN_EIGENE, EIGEN_KACHELT = {}, {}
if BALKEN_ORDNER then
    for _, f in ipairs(BALKEN_FORMEN) do
        local pfad = BALKEN_ORDNER .. f.datei .. ".tga"
        BALKEN_EIGENE[#BALKEN_EIGENE + 1] = {wert = pfad, text = f.text,
            datei = f.datei .. ".tga", kachelt = f.kachelt and true or false}
        if f.kachelt then EIGEN_KACHELT[pfad] = true end
    end
end
A.BALKEN_EIGENE = BALKEN_EIGENE

-------------------------------------------------
-- DIE ZIERRAHMEN (0.109.0)
--
-- Sechs gerenderte Rahmen aus Media/Zier (dort steht der Erzeuger).
-- Jede Datei ist 64 x 64 und wird in NEUN TEILEN gezeichnet: die Ecken
-- bleiben, die Kanten strecken sich. Blizzard nennt das in der Doku
-- "nineslice texture rendering using the specified pixel margins"
-- (SimpleTextureBaseAPIDocumentation.lua, SetTextureSliceMargins --
-- auf Forever 1.60.1 und retail vorhanden).
--
-- GESPEICHERT WIRD DER NAME, NICHT DER PFAD (Feld "zierrahmen"): der
-- Ordner des Addons kann anders heissen, und eine Vorlage soll das
-- ueberleben. "" heisst: kein Zierrahmen, die vier Linien wie bisher.
-------------------------------------------------
local ZIER_ORDNER = (type(S.ORDNER) == "string" and S.ORDNER ~= "")
    and ("Interface\\AddOns\\" .. S.ORDNER .. "\\Media\\Zier\\") or nil
A.ZIER_RAND = 20
A.ZIERRAHMEN = {"Stahl", "Gold", "Bronze", "Eisen", "Silber", "Stein",
    "Goldkette", "Blattkette", "Holzleisten", "Messingprofil", "Bronzefries"}
-- DIE GOLDKETTE (0.120.0) WIRD GEKACHELT, nicht gestreckt: ein
-- gestrecktes Kettenglied wäre keines mehr. Die Datei ist darauf
-- gerechnet -- zwei Windungen je Kantenstück, zwei um jede Ecke
-- (Media/Zier/Kette_erzeugen.py). Der Client kann beides
-- (Texture:SetTextureSliceMode, Enum.UITextureSliceMode.Tiled --
-- SimpleTextureBaseAPIDocumentation.lua:636, forever).
A.ZIER_GEKACHELT = {["Goldkette"] = true, ["Blattkette"] = true,
    ["Bronzefries"] = true}
-- TEXEL JE EINHEIT (0.120.1): die Goldkette ist doppelt so fein
-- gerendert (128 x 128). Der Client kann den Schnittrand nicht
-- skalieren (kein SetTextureSliceScale, forever); Rahmen/Indikator
-- zeichnet sie darum auf einem Unterrahmen mit Skala 1/2.
A.ZIER_FEIN = {["Goldkette"] = 2, ["Blattkette"] = 4, ["Holzleisten"] = 4,
    ["Messingprofil"] = 4, ["Bronzefries"] = 4}
-- DIE BLATTKETTE (0.121.0) ist 128 Einheiten breit statt 64: ihr
-- Kantenstück (88 Einheiten) fasst zwölf Glieder. Nur der Trockenlauf
-- liest das -- gezeichnet wird über den Schnittrand, nicht die Breite.
A.ZIER_EINHEITEN = {["Blattkette"] = 128}
-- Einheiten je Windung -- nur für den Trockenlauf, der die Naht prüft.
A.ZIER_WINDUNG = {["Goldkette"] = 6, ["Blattkette"] = 88, ["Bronzefries"] = 4}
-- UEBERSTAND IN EINHEITEN (0.122.0): die Holzleisten überkreuzen sich
-- an den Ecken und stehen über. Ihre Datei ist so gerechnet, dass die
-- Leiste auf dem Rand des Indikators liegt, wenn der Rahmen ringsum 3
-- Einheiten größer gezeichnet wird (Media/Zier/Rahmen_erzeugen.py).
A.ZIER_UEBERSTAND = {["Holzleisten"] = 3}
local zierMenge = {}
for _, n in ipairs(A.ZIERRAHMEN) do zierMenge[n] = true end
-- DIE FEINEN RAHMEN (0.110.0), fuer den Akzentrand um Leisten und
-- Flaechen: 32 x 32, das Band rund drei Texel stark, Schnittrand 6.
-- Gespeichert wird wieder der Name (Feld "randZier"); "" heisst: die
-- einfarbige Linie.
local FEIN_ORDNER = (type(S.ORDNER) == "string" and S.ORDNER ~= "")
    and ("Interface\\AddOns\\" .. S.ORDNER .. "\\Media\\Fein\\") or nil
A.FEIN_RAND = 6
A.FEINRAHMEN = {"Stahl", "Gold", "Eisen", "Silber"}
local feinMenge = {}
for _, n in ipairs(A.FEINRAHMEN) do feinMenge[n] = true end
function A.FeinPfad(name)
    if not FEIN_ORDNER or type(name) ~= "string" or not feinMenge[name] then
        return nil
    end
    return FEIN_ORDNER .. name .. ".tga"
end

-------------------------------------------------
-- DIE FORMEN DES BUFF-INDIKATORS (0.115.0)
--
-- Fuenf Dateien aus Media/Formen (dort steht der Erzeuger): heller
-- Kern, dunkle Kante, graustufig -- SetVertexColor gibt dem Kern die
-- gewaehlte Farbe. Gespeichert wird der Wert des Feldes "darstellung"
-- (klein geschrieben), die Datei traegt den grossen Anfangsbuchstaben.
-------------------------------------------------
local FORM_ORDNER = (type(S.ORDNER) == "string" and S.ORDNER ~= "")
    and ("Interface\\AddOns\\" .. S.ORDNER .. "\\Media\\Formen\\") or nil
A.AURENFORMEN = {"quadrat", "kreis", "raute", "dreieck", "stern"}
local FORM_DATEI = {quadrat = "Quadrat", kreis = "Kreis", raute = "Raute",
    dreieck = "Dreieck", stern = "Stern"}
function A.FormPfad(name)
    if not FORM_ORDNER or type(name) ~= "string" or not FORM_DATEI[name] then
        return nil
    end
    return FORM_ORDNER .. FORM_DATEI[name] .. ".tga"
end

function A.ZierPfad(name)
    if not ZIER_ORDNER or type(name) ~= "string" or not zierMenge[name] then
        return nil
    end
    return ZIER_ORDNER .. name .. ".tga"
end

-- Der Balken, an dem gemessen wird. Einer für alle Fragen, und er
-- wird nie gezeigt.
local balkenProbe = nil
local function Probebalken()
    if balkenProbe ~= nil then return balkenProbe or nil end
    local b = W.Ruf(CreateFrame, "StatusBar")
    if not b then balkenProbe = false; return nil end
    W.Gelingt(b.Hide, b)
    balkenProbe = b
    return b
end

-- Der Atlas zu einem Namen, oder nil. Einmal je Name gefragt:
-- false heißt "schon gefragt, gibt es hier nicht".
--
-- ZWEI FRAGEN, NICHT EINE. "Gibt es den Atlas?" und "taugt er als
-- Füllung über beliebige Breite?" sind verschiedene Fragen, und wer
-- sie zusammenwirft, bekommt falsche Antworten:
--
--   * Eine Balkenfüllung darf KEINE Scheibengrafik sein (sliceData):
--     feste Ecken und Endkappen über eine beliebige Breite gezogen
--     sehen falsch aus.
--   * Ein Knopfhintergrund dagegen IST oft eine Scheibengrafik, und
--     das ist dort richtig. Oberflaeche/Minimapknopf.lua fragt nach
--     ui-hud-minimap-button -- träge der im Spiel sliceData, wäre der
--     Knopf grundlos auf seinen Rückfall gefallen, obwohl es den
--     Atlas gibt.
--
-- Darum: A.Atlas beantwortet nur die erste Frage, A.Fuellatlas die
-- zweite. Gemerkt wird die rohe Auskunft, nicht das Urteil.
local atlasJe = {}
local function Atlas(name)
    if type(name) ~= "string" or name == "" then return nil end
    local gemerkt = atlasJe[name]
    if gemerkt ~= nil then return gemerkt or nil end
    atlasJe[name] = false
    local T = C_Texture
    if type(T) ~= "table" or type(T.GetAtlasInfo) ~= "function" then return nil end
    local info = W.Ruf(T.GetAtlasInfo, name)
    if type(info) ~= "table" then return nil end
    atlasJe[name] = info
    return info
end
A.Atlas = Atlas

-- Der Atlas, wenn er als Füllung taugt -- sonst nil.
local function Fuellatlas(name)
    local info = Atlas(name)
    if type(info) ~= "table" then return nil end
    if info.sliceData ~= nil then return nil end
    return info
end
A.Fuellatlas = Fuellatlas

-- Kachelt diese Füllung waagerecht?
--
-- Ohne das wird ein kachelbarer Atlas über die ganze Breite
-- GESTRECKT statt gekachelt. Blizzard liest dieselbe Stelle:
-- Blizzard_UIWidgetTemplateBase.lua, UpdateBarFill ruft
-- GetStatusBarTexture():SetHorizTile(fillAtlasInfo.tilesHorizontally).
--
-- Für einen Dateipfad findet Atlas() nichts, und das ist richtig:
-- die Kachelung einer Datei hängt an den Wiederholungsmodi von
-- SetTexture, die über SetStatusBarTexture gar nicht zu setzen sind.
--
-- SEIT 0.76.0 KACHELN AUCH DREI EIGENE DATEIEN (Streifen, Rippen,
-- Korn). Bei ihnen steht es in BALKEN_EIGENE, nicht im Client -- und
-- den Wiederholungsmodus setzt A.KachelStellen selbst.
function A.BalkenKachelt(pfad)
    if EIGEN_KACHELT[pfad] then return true end
    local info = Fuellatlas(pfad)
    return (info and info.tilesHorizontally) and true or false
end

-- Die Kachelung an EINER Textur stellen: der Fuellung eines Balkens
-- oder einer Flaeche, die dieselbe Datei traegt (die Verlustspur).
--
-- IMMER GESETZT, AUCH MIT false: SetHorizTile hat laut Doku die
-- Vorgabe false, und ein Wechsel von einer kachelnden zu einer glatten
-- Textur muss den Schalter wieder umlegen.
--
-- EINE EIGENE DATEI BRAUCHT DAZU DEN WIEDERHOLUNGSMODUS. Ohne
-- "REPEAT" wiederholt der Client nicht das Muster, sondern zieht die
-- Randspalte in die Breite. Der eigene Vorgänger setzt genau das
-- (dort: sein Schildmuster):
--     SetTexture(pfad, "REPEAT", "REPEAT"); SetHorizTile(true)
-- UNBELEGT IST, OB ES AUF DER FUELLTEXTUR EINES StatusBar TRAEGT --
-- der Vorgänger tut es dort auf einer gewoehnlichen Textur, und fuer den
-- StatusBar-Weg streckt er. Darum sagt der Bericht (/sana texturen),
-- welche Texturen kacheln; sehen kann es nur das Auge im Spiel.
-- Fuer das Muster in der Texturauswahl (0.77.0): ist das eine UNSERER
-- kachelnden Dateien, und wie breit sind die? Die Breite steht in
-- Media/Balken/Grafiken_erzeugen.py und hier, sonst nirgends.
A.EIGEN_BREITE = 256
function A.EigenKachelt(pfad)
    return EIGEN_KACHELT[pfad] and true or false
end

function A.KachelStellen(tex, pfad)
    if type(tex) ~= "table" then return false end
    local kacheln = A.BalkenKachelt(pfad)
    if EIGEN_KACHELT[pfad] then
        W.Gelingt(tex.SetTexture, tex, pfad, "REPEAT", "REPEAT")
    end
    W.Gelingt(tex.SetHorizTile, tex, kacheln)
    return kacheln
end

-- DIE EINE STELLE, die einem Balken seine Fuellung gibt (0.76.0):
-- Textur setzen UND die Kachelung stellen. Bis dahin tat das nur der
-- Lebensbalken; Faehigkeiten-, Ressourcen- und Vorschaubalken setzten
-- die Textur allein -- ein kachelnder Atlas waere dort gestreckt
-- worden, und das sieht man nicht, man haelt es fuer die Textur.
-- Gibt die Fuelltextur zurueck, damit der Aufrufer nicht noch einmal
-- fragen muss.
function A.BalkenStellen(balken, pfad)
    if type(balken) ~= "table" or type(pfad) ~= "string" or pfad == "" then
        return nil
    end
    W.Gelingt(balken.SetStatusBarTexture, balken, pfad)
    local tex = W.Ruf(balken.GetStatusBarTexture, balken)
    if type(tex) ~= "table" then return nil end
    A.KachelStellen(tex, pfad)
    return tex
end

-- Trägt dieser Client die Füllung? art ist "atlas" oder "datei";
-- nil heißt "unbekannt, Atlas() entscheidet".
--
-- W.Ruf, nicht W.Gelingt: hier wird der RÜCKGABEWERT gebraucht, und
-- Gelingt verliert ihn absichtlich. Das sonst richtige Bedenken gegen
-- W.Ruf ("nil heißt geworfen ODER nichts geliefert") trifft genau
-- hier nicht: SetStatusBarTexture ist mit Nilable = false
-- dokumentiert, gibt also IMMER etwas zurück. nil heißt damit
-- eindeutig "geworfen oder gar nicht vorhanden" -- und beides
-- bedeutet: nicht anbieten.
-------------------------------------------------
-- GETEILTE MEDIEN ANDERER ADDONS (0.134.0)
--
-- Verlangt: Schriften und Texturen anderer Addons zur Auswahl. Der Weg
-- dorthin ist die Bibliothek "LibSharedMedia-3.0", bei der Addons ihre
-- Medien anmelden.
--
-- SIE WIRD NICHT EINGEBETTET. Sana bringt keinen fremden Code mit, und
-- dabei bleibt es: gefragt wird nur, ob ein ANDERES Addon die
-- Bibliothek geladen hat. Ohne sie gibt es hier nichts -- und Sana
-- laeuft wie vorher.
--
-- BELEGT aus der API-Dokumentation der Bibliothek (wowace.com,
-- "API Documentation"): :List(art) gibt eine sortierte Liste der
-- Namen, :Fetch(art, name, noDefault) den Pfad oder nil. Die Arten
-- heissen "statusbar" und "font". Gemeldet wird eine neue Anmeldung
-- ueber den Rueckruf "LibSharedMedia_Registered" (art, name).
--
-- GEHOLT wird sie ueber das globale LibStub, wie es jedes Addon tut,
-- das sie benutzt -- mit dem zweiten Argument true (still), und in
-- pcall: LibStub ist nicht Sanas Code.
-------------------------------------------------
A.MEDIEN_NAME = "LibSharedMedia-3.0"

function A.Medienbibliothek()
    local stub = _G.LibStub
    if stub == nil then return nil end
    local ok, lib = pcall(stub, A.MEDIEN_NAME, true)
    if not ok or type(lib) ~= "table" then return nil end
    if type(lib.List) ~= "function" or type(lib.Fetch) ~= "function" then
        return nil
    end
    return lib
end

-- Die Medien einer Art als lueckenlose Liste {name =, pfad =}, in der
-- Reihenfolge der Bibliothek (sortiert). Nur Eintraege mit einem PFAD
-- als Zeichenkette: eine Dateinummer koennten die Auswahllisten nicht
-- zeigen und die Datenbank nicht sinnvoll tragen.
function A.Medien(art)
    local liste = {}
    local lib = A.Medienbibliothek()
    if not lib then return liste end
    local ok, namen = pcall(lib.List, lib, art)
    if not ok or type(namen) ~= "table" then return liste end
    for _, name in ipairs(namen) do
        if type(name) == "string" and name ~= "" then
            local gut, pfad = pcall(lib.Fetch, lib, art, name, true)
            if gut and type(pfad) == "string" and pfad ~= "" then
                liste[#liste + 1] = {name = name, pfad = pfad}
            end
        end
    end
    return liste
end

-- Bei jeder NEUEN Anmeldung rufen lassen. Gibt zurueck, ob es gelang.
function A.MedienHorchen(fn)
    local lib = A.Medienbibliothek()
    if not lib or type(lib.RegisterCallback) ~= "function"
        or type(fn) ~= "function" then
        return false
    end
    A.medienHoerer = A.medienHoerer or {}
    return (pcall(lib.RegisterCallback, A.medienHoerer,
        "LibSharedMedia_Registered", function(_, art, name)
            pcall(fn, art, name)
        end))
end

function A.BalkenTraegt(pfad, art)
    if type(pfad) ~= "string" or pfad == "" then return false end
    -- Ein Atlasname, den dieser Client nicht kennt, fällt durch --
    -- SetStatusBarTexture würde ihn als Dateipfad durchwinken und
    -- die Fläche blieb leer.
    -- Fuellatlas, nicht Atlas: eine Scheibengrafik GIBT es, taugt aber
    -- als Füllung nicht -- feste Ecken über beliebige Breite gezogen.
    if art == "atlas" and not Fuellatlas(pfad) then return false end
    local b = Probebalken()
    if not b or type(b.SetStatusBarTexture) ~= "function" then return false end
    return W.Ruf(b.SetStatusBarTexture, b, pfad) and true or false
end
