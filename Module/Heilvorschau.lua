--[[
Heilvorschau.

Was auf das Ziel zufliegt, bevor es ankommt: eingehende Heilung,
abgefangener Schaden (Schilde), und Heilung, die am Ziel verpufft
(Heilabsorption). Für einen Heiler ist das die Antwort auf "muss ich
hier noch einmal draufhalten oder reicht es".

================================================================
ES WIRD NIRGENDS GERECHNET
================================================================
Alle drei Werte sind in 12.x GEHEIM, und zwar unbedingt:
UnitGetIncomingHeals, UnitGetTotalAbsorbs und UnitGetTotalHealAbsorbs
tragen alle SecretReturns = true (UnitDocumentation.lua:1269, :1286,
:1302 im Forever-Baum; der Retail-Baum ist zeichengleich). Es gibt
keine bedingte Marke wie bei der Hoechstgesundheit -- "SecretWhen..."
für Lebenswerte existiert überhaupt nicht.

Gerechnet wird darum nichts. Der Wert geht als Argument in die
C-Seite, und die zeichnet: SetMinMaxValues(0, hoechstes) und
SetValue(wert) auf einem StatusBar. Beide tragen
SecretArguments = "AllowedWhenTainted" mit
SecretArgumentsAddAspect = { Enum.SecretAspect.BarValue }
(SimpleStatusBarAPIDocumentation.lua:229-237 und :355-363) -- ein
geheimer Wert ist dort ausdrücklich erlaubt.

================================================================
DER RECHNER IST DER EINZIGE WEG
================================================================
    local rechner = CreateUnitHealPredictionCalculator()
    UnitGetDetailedHealPrediction(einheit, "player", rechner)
    local hoechstes = rechner:GetMaximumHealth()
    local alles, vomHeiler, vonAnderen, über = rechner:GetIncomingHeals()

BLIZZARD BENUTZT DIESEN RECHNER IN DER EIGENEN OBERFLAECHE NIRGENDS.
Ein grep über beide Quellbaeume nach CreateUnitHealPredictionCalculator
und UnitGetDetailedHealPrediction findet außerhalb der erzeugten Doku
keinen einzigen Treffer: CompactUnitFrame_UpdateHealPrediction und
UnitFrameHealPredictionBars_Update rechnen unverändert in Lua
(CompactUnitFrame.lua:1186-1192). Das dürfen sie, weil ihr Code
untainted ist -- SecretReturns greift gegen Addon-Code. Für ein Addon
ist der Rechner also nicht eine von zwei Moeglichkeiten, sondern die
einzige. (Gegenprobe aus laufendem Fremdcode: BetterBlizzFrames,
forever/modules/overshields.lua:76-129, geht denselben Weg.)

NICHT ZU VERWECHSELN mit dem Schalter "usePredicted" in
UnitHealth/UnitHealthPercent. Der wählt zwischen dem letzten
Serverstand und dem aus dem Kampflog vorausgesagten Lebenswert; mit
eingehender Heilung hat er nichts zu tun, und die Doku gibt ihm nicht
einmal einen eigenen Satz.

DER ZWEITE RUECKGABEWERT IST DIE TRENNUNG. GetIncomingHeals liefert
amount, amountFromHealer, amountFromOthers und clamped -- die eigene
Heilung also fertig getrennt, ohne dass irgendwo eine Differenz
gebildet wird. Der eigene Vorgänger lässt das liegen: er uebergibt
"player" als Heiler und liest dann doch nur den Gesamtwert.

================================================================
DIE KLAMMER MACHT DIE GEOMETRIE, NICHT DIE BREITE
================================================================
Die Balken sind so breit wie der ganze Lebensbalken; dass die Vorschau
trotzdem nicht über den Knopfrand hinauslaeuft, hängt allein am
Klammermodus:

    SetIncomingHealClampMode(MissingHealth)   -- auf die fehlende
                                              -- Gesundheit begrenzen
    SetIncomingHealOverflowPercent(1.0)

Fällt die Klammer weg, läuft die Vorschau aus dem Rahmen -- und zwar
ohne dass irgendeine Lua-Zeile das merken könnte.

================================================================
WAS ES NICHT GIBT
================================================================
DEN UEBERLAUF-GLANZ. Ob ein Schild über die volle Gesundheit
hinausgeht, wäre zu haben: GetDamageAbsorbs gibt als zweiten Wert
einen geheimen Wahrheitswert "clamped", und SetAlphaFromBoolean macht
daraus Sichtbarkeit, ohne ihn zu lesen. Die MENGE des Ueberlaufs ist
dagegen nicht zu bestimmen, und ohne eine eigene Glanzgrafik wäre der
Hinweis nur ein heller Streifen ohne Aussage. Steht auf der Liste.

KEINE LAGE. Die Balken hängen an der Fuellkante des Lebensbalkens;
anker, x, y, breite und höhe liest dieses Modul nicht, und der
Designer zeigt sie für diese Art nicht an. Eine Vorschau, die man
daneben legen könnte, zeigte nichts.
]]
local _, S = ...
local M = {}
S.module.heilvorschau = M

local K = S.rahmen.knopf
local I = S.rahmen.indikator
local W = S.kern.werte
local Kampf = S.kern.kampf

local NAME = "heilvorschau"
M.NAME = NAME

-- Die vier Lagen in Zeichenreihenfolge. Die Reihenfolge ist zugleich
-- die Stapelung: was später kommt, liegt darüber.
--
--   eigen     die eigene eingehende Heilung, an der Fuellkante
--   fremd     die der anderen Heiler, an der Kante von "eigen"
--   schild    abgefangener Schaden, über dem ganzen Balken
--   absorb    Heilung, die verpufft, von rechts her
local LAGEN = {"eigen", "fremd", "schild", "absorb"}
M.LAGEN = LAGEN

local VORGABE = {
    eigen = {0.2, 0.8, 0.3, 0.5},
    fremd = {0.6, 0.8, 1, 0.4},
    schild = {1, 1, 1, 0.4},
    absorb = {1, 0.1, 0.1, 1},
}

-- Welches Feld der Vorlage welche Lage färbt. "farbe" ist die eigene
-- Heilung -- der Normalfall nimmt das Feld, das es schon gibt.
local FARBFELD = {
    eigen = "farbe",
    fremd = "farbeFremd",
    schild = "farbeSchild",
    absorb = "farbeHeilabsorb",
}

-- WELCHE LAGEN DIE KLASSENFARBE ANNEHMEN.
--
-- Nur die beiden Heilungen. Eine Vorschau in der Farbe des Ziels
-- sieht aus wie eine Verlaengerung des Lebensbalkens, und genau das
-- ist sie. Schild und Heilabsorption behalten ihre eigene Farbe: die
-- rote Heilabsorption ist das einzige der vier, das "Achtung" sagen
-- soll, und eine klassenfarbene Warnung ist keine.
local KLASSENFARBIG = {eigen = true, fremd = true}

local function Farbe(eintrag, lage, charakter)
    local f = eintrag and eintrag[FARBFELD[lage]]
    local r, g, b, a
    if type(f) == "table" and type(f[1]) == "number"
        and type(f[2]) == "number" and type(f[3]) == "number" then
        r, g, b = f[1], f[2], f[3]
        a = type(f[4]) == "number" and f[4] or 1
    else
        local v = VORGABE[lage]
        r, g, b, a = v[1], v[2], v[3], v[4]
    end

    -- DIE KLASSENFARBE ERSETZT DEN FARBTON, NICHT DAS ALPHA. Wer die
    -- Vorschau auf halbe Deckung gestellt hat, will sie auch in
    -- Klassenfarbe halb durchsichtig -- sonst legt sich ein
    -- deckender Balken über das Leben, sobald man den Haken setzt.
    if KLASSENFARBIG[lage] and eintrag and eintrag.klassenfarbe
        and charakter then
        local kr, kg, kb = I.Klassenfarbe(charakter)
        if kr then r, g, b = kr, kg, kb end
    end

    -- UND DIE DECKKRAFT MULTIPLIZIERT. Sie gilt für alle vier Lagen
    -- und lässt ihre Verhaeltnisse zueinander stehen.
    local d = W.Zahl(eintrag and eintrag.deckkraft)
    if type(d) == "number" then
        if d < 0 then d = 0 elseif d > 100 then d = 100 end
        a = a * (d / 100)
    end

    return {r, g, b, a}
end

-------------------------------------------------
-- Kann dieser Client es?
--
-- Gefragt wird nach BEIDEN Teilen: dem Rechner und der Funktion, die
-- ihn füllt. Vor 12.0 gibt es keines von beiden, und ein Client, der
-- nur eines hätte, wäre ein Fall, den niemand nachgestellt hat --
-- dann lieber still bleiben als halb bauen.
-------------------------------------------------
local function Kann()
    return type(CreateUnitHealPredictionCalculator) == "function"
        and type(UnitGetDetailedHealPrediction) == "function"
end
M.Kann = Kann

-------------------------------------------------
-- Die Einträge, die uns angehen
-------------------------------------------------
local LEER = {}

local function Vorlage()
    return S.kern.vorlage
end

local function Eintraege(rahmen)
    local V = Vorlage()
    if type(V) ~= "table" or type(V.Indikatoren) ~= "function" then
        return LEER
    end
    local liste = W.Ruf(V.Indikatoren, rahmen)
    if type(liste) ~= "table" then return LEER end
    local meine = {}
    for i = 1, #liste do
        local e = liste[i]
        if type(e) == "table" and e.art == NAME and e.an ~= false then
            meine[#meine + 1] = e
        end
    end
    return meine
end

-------------------------------------------------
-- Anlegen
-------------------------------------------------
local satz = {}             -- knopf -> {rechner =, lagen = {name -> bar}}
M.satz = satz

-- WELCHER LEBENSBALKEN (0.54.0).
--
-- Bis 0.53.0 gab es genau einen je Knopf, und "der Lebensbalken" war
-- eine Angabe. Seit er ein Indikator ist, können es mehrere sein --
-- der Eintrag trägt darum die KENNUNG dessen, an dem die Vorschau
-- hängen soll.
--
-- Leer heißt "der erste, den es gibt", und eine Kennung, die es
-- nicht mehr gibt, fällt auf denselben Weg zurück. Das ist Absicht:
-- wer einen Balken löscht, soll nicht zusätzlich die Vorschau
-- verlieren. Die Wahl trifft M.Balken in Module/Lebensbalken -- eine
-- zweite Suche hier wäre eine zweite Wahrheit darüber, was "der
-- erste" heißt.
local function Lebensbalken(knopf, eintrag)
    local L = S.module and S.module.leben
    if type(L) ~= "table" or type(L.Balken) ~= "function" then return nil end
    return W.Ruf(L.Balken, knopf, eintrag and eintrag.balken)
end

-- Die Textur eines StatusBar ist seine GEFUELLTE Fläche. Ein Balken,
-- der an ihr hängt, fängt genau dort an, wo der andere aufhoert --
-- so hängt die Vorschau am Leben und die fremde Heilung an der
-- eigenen, ohne dass irgendwo eine Breite gerechnet wird.
--
-- HOCH (0.94.0): füllt der Lebensbalken von unten, ist seine Kante
-- die OBERKANTE der Füllung, und die Vorschau wächst von dort nach
-- oben.
local function AnKante(balken, bezug, eltern, hoch)
    balken:ClearAllPoints()
    local tex = bezug and bezug:GetStatusBarTexture()
    if hoch then
        if tex then
            balken:SetPoint("BOTTOMLEFT", tex, "TOPLEFT", 0, 0)
            balken:SetPoint("BOTTOMRIGHT", tex, "TOPRIGHT", 0, 0)
        else
            balken:SetPoint("BOTTOMLEFT", eltern, "BOTTOMLEFT", 0, 0)
            balken:SetPoint("BOTTOMRIGHT", eltern, "BOTTOMRIGHT", 0, 0)
        end
    elseif tex then
        balken:SetPoint("TOPLEFT", tex, "TOPRIGHT", 0, 0)
        balken:SetPoint("BOTTOMLEFT", tex, "BOTTOMRIGHT", 0, 0)
    else
        balken:SetPoint("TOPLEFT", eltern, "TOPLEFT", 0, 0)
        balken:SetPoint("BOTTOMLEFT", eltern, "BOTTOMLEFT", 0, 0)
    end
end

local function Anlegen(knopf, eintrag)
    if not Kann() then return nil end
    local leben = Lebensbalken(knopf, eintrag)
    if not leben then return nil end

    local eigener = satz[knopf]
    if eigener then return eigener end

    local rechner = W.Ruf(CreateUnitHealPredictionCalculator)
    if not rechner then return nil end

    eigener = {rechner = rechner, lagen = {}}

    for _, lage in ipairs(LAGEN) do
        -- Kind von knopf.flaeche wie der Lebensbalken selbst, und in
        -- derselben Ebene: die Vorschau gehört zum Balken, nicht
        -- über die Texte.
        local b = CreateFrame("StatusBar", nil, knopf.flaeche)
        b:SetMinMaxValues(0, 1)
        b:SetValue(0)
        b:SetFrameLevel(leben:GetFrameLevel() + 1)
        eigener.lagen[lage] = b
    end

    -- Von rechts her: die Heilabsorption sitzt am rechten Ende des
    -- Lebens, nicht am linken.
    eigener.lagen["absorb"]:SetReverseFill(true)

    satz[knopf] = eigener
    knopf.teile.heilvorschau = eigener
    return eigener
end

-------------------------------------------------
-- Geometrie und Farben
-------------------------------------------------
-- DIE TEXTUR KOMMT AUS DER EINEN STELLE: Module/Leben.Textur bringt
-- den Vorgabepfad aus Kern/Aussehen mit der Einstellung des Rahmens
-- zusammen. Eine eigene Abschrift hier wäre die vierte gewesen --
-- Pruefung/gerippe_dry 5b zählt die Dateien und hat sofort
-- angeschlagen.
local function Textur(rahmen, kennung)
    local L = S.module and S.module.leben
    if type(L) == "table" and type(L.Textur) == "function" then
        -- MIT DER KENNUNG (0.54.0): die Vorschau liegt auf EINEM
        -- Balken und soll dessen Textur tragen, nicht die eines
        -- anderen.
        local pfad = W.Ruf(L.Textur, rahmen, kennung)
        if type(pfad) == "string" and pfad ~= "" then return pfad end
    end
    local A = S.kern.aussehen
    if type(A) == "table" and type(A.BALKEN_VORGABE) == "string" then
        return A.BALKEN_VORGABE
    end
    return nil
end
M.Textur = Textur

local function Stellen(knopf, eintrag)
    local eigener = satz[knopf]
    if not eigener then return end
    local leben = Lebensbalken(knopf, eintrag)
    if not leben then return end

    -- DIE EIGENE TEXTUR GEHT VOR (0.76.0, Feld "wert"). Leer heisst
    -- wie bisher: die des Balkens, auf dem die Vorschau liegt.
    local pfad = eintrag and eintrag.wert
    if type(pfad) ~= "string" or pfad == "" then
        pfad = Textur(knopf.rahmen, eintrag and eintrag.balken)
    end
    -- GEMERKT, WORAUF SIE LIEGT. Wechselt der gewählte Balken,
    -- müssen die Anker neu gesetzt werden -- und ob er gewechselt
    -- hat, ist nur hier zu sehen.
    eigener.leben = leben

    local breite = leben:GetWidth()
    local hoehe = leben:GetHeight()
    -- DIE RICHTUNG WIRD AM BALKEN ABGELESEN, nicht an einem eigenen
    -- Feld: die Vorschau gehört zu ihrem Lebensbalken, und ein zweiter
    -- Haken könnte nur falsch stehen.
    local richtung = W.Ruf(leben.GetOrientation, leben)
    local hoch = richtung == "VERTICAL"

    for _, lage in ipairs(LAGEN) do
        local b = eigener.lagen[lage]
        if pfad then S.kern.aussehen.BalkenStellen(b, pfad) end
        W.Gelingt(b.SetOrientation, b, hoch and "VERTICAL" or "HORIZONTAL")

        if lage == "eigen" then
            AnKante(b, leben, knopf.flaeche, hoch)
            W.Gelingt(b.SetWidth, b, breite)
            W.Gelingt(b.SetHeight, b, hoehe)
        elseif lage == "fremd" then
            -- An der Kante der EIGENEN Heilung, nicht an der des
            -- Lebens: sonst laegen beide übereinander und die
            -- hintere wäre nie zu sehen. So macht es auch Blizzards
            -- CompactUnitFrame (myHealPrediction, dann
            -- otherHealPrediction daran).
            AnKante(b, eigener.lagen["eigen"], knopf.flaeche, hoch)
            W.Gelingt(b.SetWidth, b, breite)
            W.Gelingt(b.SetHeight, b, hoehe)
        else
            -- Schild und Heilabsorption liegen über dem GANZEN
            -- Lebensbalken, nicht an seiner Kante: ein Schild gehört
            -- zum vorhandenen Leben, nicht hinter es.
            b:ClearAllPoints()
            b:SetAllPoints(leben)
        end
    end

    eigener.eintrag = eintrag
end

-- DIE FARBEN GETRENNT VON DER GEOMETRIE.
--
-- Sie hängen seit 0.45.0 am CHARAKTER (Klassenfarbe), und der
-- wechselt oefter als die Größe eines Knopfes. Stuenden sie in
-- Stellen, bliebe die Vorschau beim Charakterwechsel in der Farbe des
-- Vorgaengers -- genau die Sorte Fehler, die man erst im Schlachtzug
-- sieht.
local function Faerben(knopf, charakter)
    local eigener = satz[knopf]
    if not eigener then return end
    local eintrag = eigener.eintrag
    local wer = nil
    if W.Lesbar(charakter) and type(charakter) == "string" then
        wer = charakter
    end
    for _, lage in ipairs(LAGEN) do
        local b = eigener.lagen[lage]
        local tex = b and b:GetStatusBarTexture()
        if tex then
            local f = Farbe(eintrag, lage, wer)
            W.Gelingt(tex.SetVertexColor, tex, f[1], f[2], f[3], f[4])
        end
    end
end

-------------------------------------------------
-- Füllen
--
-- HIER WIRD NICHTS GELESEN UND NICHTS VERGLICHEN. Jeder Wert geht
-- vom Rechner geradewegs in SetValue.
-------------------------------------------------
local function Leeren(eigener)
    for _, lage in ipairs(LAGEN) do
        local b = eigener.lagen[lage]
        if b then
            W.Gelingt(b.SetValue, b, 0)
            W.Gelingt(b.SetAlpha, b, 0)
        end
    end
end

local function Fuellen(knopf, charakter)
    local eigener = satz[knopf]
    if not eigener then return end
    if not W.Lesbar(charakter) or type(charakter) ~= "string" then
        -- Ohne Charakter zurück auf die eingestellte Farbe: ein Teil,
        -- das die Klassenfarbe des vorigen Mieters behielte, sähe
        -- beim nächsten Charakter falsch aus.
        Faerben(knopf, nil)
        Leeren(eigener)
        return
    end

    -- ERST FAERBEN: die Klassenfarbe hängt am Charakter, und der
    -- kann sich seit dem letzten Mal geändert haben.
    Faerben(knopf, charakter)

    local rechner = eigener.rechner
    local eintrag = eigener.eintrag

    -- DIE KLAMMER VOR JEDEM FUELLEN. Die Setter tragen
    -- SecretArguments = "NotAllowed" -- es geht also nur ein
    -- gewoehnlicher Zahlwert hinein, und das sind Enum-Werte.
    -- Gesetzt wird bei jedem Durchlauf und nicht einmal beim Anlegen:
    -- der Rechner wird von UnitGetDetailedHealPrediction neu gefüllt,
    -- und was dabei mit den Moden geschieht, sagt keine Doku.
    local M_Enum = _G.Enum
    local klammer = 0
    if type(M_Enum) == "table"
        and type(M_Enum.UnitIncomingHealClampMode) == "table"
        and type(M_Enum.UnitIncomingHealClampMode.MissingHealth) == "number"
    then
        klammer = M_Enum.UnitIncomingHealClampMode.MissingHealth
    end
    W.Gelingt(rechner.SetIncomingHealClampMode, rechner, klammer)
    W.Gelingt(rechner.SetIncomingHealOverflowPercent, rechner, 1.0)

    if not W.Gelingt(UnitGetDetailedHealPrediction, charakter, "player",
        rechner) then
        Leeren(eigener)
        return
    end

    local hoechstes = W.Ruf(rechner.GetMaximumHealth, rechner)
    if W.Nichts(hoechstes) then Leeren(eigener) return end

    local alles, vomHeiler, vonAnderen = W.Ruf(rechner.GetIncomingHeals,
        rechner)
    local schild = W.Ruf(rechner.GetDamageAbsorbs, rechner)
    local absorb = W.Ruf(rechner.GetHealAbsorbs, rechner)

    local trennen = not eintrag or eintrag.eigenTrennen ~= false
    local schildAn = not eintrag or eintrag.schild ~= false
    local absorbAn = not eintrag or eintrag.heilabsorb ~= false

    local function Setzen(lage, wert, an)
        local b = eigener.lagen[lage]
        if not b then return end
        if not an then
            W.Gelingt(b.SetValue, b, 0)
            W.Gelingt(b.SetAlpha, b, 0)
            return
        end
        W.Gelingt(b.SetMinMaxValues, b, 0, hoechstes)
        W.Gelingt(b.SetValue, b, wert)
        W.Gelingt(b.SetAlpha, b, 1)
    end

    if trennen then
        Setzen("eigen", vomHeiler, true)
        Setzen("fremd", vonAnderen, true)
    else
        -- EIN Balken mit der ganzen Heilung. Der zweite bekommt 0 und
        -- Alpha 0 -- nicht Hide: er hängt an einem geschützten
        -- Knopf, und dort geschieht Hide im Kampf einfach nicht.
        Setzen("eigen", alles, true)
        Setzen("fremd", nil, false)
    end
    Setzen("schild", schild, schildAn)
    Setzen("absorb", absorb, absorbAn)
end

-------------------------------------------------
-- Aufbauen
-------------------------------------------------
local function Aufbauen(knopf)
    local liste = Eintraege(knopf.rahmen)
    if #liste == 0 then
        local eigener = satz[knopf]
        if eigener then Leeren(eigener) end
        return 0
    end
    if not Anlegen(knopf, liste[1]) then return 0 end
    -- Nur der ERSTE Eintrag gilt. Zwei Heilvorschauen auf einem Knopf
    -- wären zwei Lagen derselben Sache an derselben Stelle -- ein
    -- zweiter Satz Balken, der den ersten verdeckt. Der Designer
    -- lässt einen zweiten zu; gelesen wird einer.
    Stellen(knopf, liste[1])
    local charakter = knopf.zustand and knopf.zustand.charakter
    Faerben(knopf, charakter)
    Fuellen(knopf, charakter)
    return 1
end
M.Aufbauen = Aufbauen

-------------------------------------------------
-- Modulhaken
-------------------------------------------------
local function Schluessel(knopf)
    return "heilvorschau:" .. tostring(knopf:GetName())
end

local function Haken(knopf)
    Kampf.Aufschieben(Schluessel(knopf), function()
        Aufbauen(knopf)
    end)
end

local function Auffrischen(knopf, charakter, was)
    if was == "groesse" or was == "indikatoren" or was == NAME then
        Haken(knopf)
        return
    end
    -- Ein neuer Charakter oder ein Lebenswechsel: nur füllen. Die
    -- Geometrie hängt am Lebensbalken und ändert sich dabei nicht.
    if was ~= nil and was ~= "leben" then return end
    if not satz[knopf] then
        if #Eintraege(knopf.rahmen) == 0 then return end
        Haken(knopf)
        return
    end
    Fuellen(knopf, charakter)
end

K.ModulAnmelden(NAME, Haken, Auffrischen)

-------------------------------------------------
-- Die Quelle anmelden
-------------------------------------------------
local function AnmeldenQuelle()
    if type(I) ~= "table" or type(I.QuelleAnmelden) ~= "function" then
        return false
    end
    return I.QuelleAnmelden(NAME, {
        beispiel = "Heilung",
        arten = {[NAME] = true},
        fuellen = function() end,
    }) and true or false
end
AnmeldenQuelle()

-------------------------------------------------
-- Lauscher
--
-- Drei Ereignisse, und alle drei tragen den Charakter in der Nutzlast.
-- Nachgeschlagen statt über alle Knöpfe gelaufen: sie feuern für
-- jede Einheit in Sichtweite.
-------------------------------------------------
local EREIGNISSE = {
    "UNIT_HEAL_PREDICTION",
    "UNIT_ABSORB_AMOUNT_CHANGED",
    "UNIT_HEAL_ABSORB_AMOUNT_CHANGED",
    -- Die Hoechstgesundheit ist die Skala jedes dieser Balken.
    -- Ändert sie sich, stimmt jede Füllung nicht mehr.
    "UNIT_MAXHEALTH",
}

local lauscher = CreateFrame("Frame")
local angemeldet = 0
for _, e in ipairs(EREIGNISSE) do
    local gilt = true
    local Kn = S.kern.kann
    if type(Kn) == "table" and type(Kn.EreignisGilt) == "function" then
        gilt = Kn.EreignisGilt(e) and true or false
    end
    if gilt and W.Gelingt(lauscher.RegisterEvent, lauscher, e) then
        angemeldet = angemeldet + 1
    end
end
M.angemeldet = angemeldet

lauscher:SetScript("OnEvent", function(_, _, charakter)
    -- Ein Geheimwert als Tabellenschlüssel wirft, und ob der Token
    -- aus einer Nutzlast geheim sein kann, ist nirgends belegt.
    if not W.Lesbar(charakter) then return end
    if type(charakter) ~= "string" then return end
    for knopf in pairs(satz) do
        local eigen = knopf.zustand and knopf.zustand.charakter
        if W.Lesbar(eigen) and eigen == charakter then
            Fuellen(knopf, charakter)
        end
    end
end)

-------------------------------------------------
-- Bericht
-------------------------------------------------
function M.Bericht(rahmen)
    local zeilen = {}
    local function zeile(t) zeilen[#zeilen + 1] = t end

    local r = rahmen
    if type(r) ~= "string" or r == "" then
        local Sp = S.kern.speicher
        r = (type(Sp) == "table" and Sp.RAHMEN_VORGABE) or "gruppe"
    end

    zeile("Rechner vorhanden: " .. (Kann() and "ja" or "nein")
        .. " -- nein heisst, dieser Client ist aelter als 12.0")
    zeile("Angemeldete Ereignisse: " .. angemeldet .. " von "
        .. #EREIGNISSE)

    zeile("Rahmen: " .. tostring(r))
    local liste = Eintraege(r)
    zeile("Heilvorschauen in der Vorlage: " .. #liste
        .. (#liste > 1 and "  [nur die erste gilt]" or ""))
    for _, e in ipairs(liste) do
        zeile(string.format("  %s  eigen/fremd %s, Schild %s, Absorb %s",
            tostring(e.kennung),
            tostring(e.eigenTrennen ~= false),
            tostring(e.schild ~= false),
            tostring(e.heilabsorb ~= false)))
        zeile(string.format("    Klassenfarbe (nur Heilung) %s,"
            .. " Deckkraft %s",
            tostring(e.klassenfarbe and true or false),
            tostring(W.Zahl(e.deckkraft) or 100)))
    end

    local knoepfe = 0
    for _ in pairs(satz) do knoepfe = knoepfe + 1 end
    zeile("Gebaut an " .. knoepfe .. " Knöpfen, je " .. #LAGEN
        .. " Lagen")
    zeile("Der Ueberlauf-Glanz fehlt noch (das Ob wäre über den"
        .. " clamped-Wert zu haben, die Menge nicht).")
    return zeilen
end
