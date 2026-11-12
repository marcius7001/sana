--[==[
Dispelprobe: die Entfernarten sehen, ohne auf einen Schlachtzug zu
warten.

WARUM ES DIESE DATEI GIBT
=====================================================================
Gemeldet war: "Die Dispels sind unklar zu konfigurieren, ich würde das
gern mit einer Testfunktion sehen". Einstellbar sind sie im Designer am
Indikator "Auren: Entfernbar" -- sechs Haken (Magic, Curse, Disease,
Poison, Bleed, Enrage) und eine Randfarbe. Zu SEHEN ist davon nichts,
bis ein Gruppenmitglied wirklich einen entfernbaren Debuff hat. Man
stellt also blind ein und erfährt das Ergebnis im Kampf.

WAS VORHER GEPRUEFT WURDE: KANN DER CLIENT DAS SCHON SELBST?
=====================================================================
Fast. Der Client hat eine eingebaute AURENATTRAPPE:

    C_UnitAuras.SwitchAuraDataProvider()   -- ohne Argumente
    C_UnitAuras.ResetAuraDataProvider()

(UnitAuraDocumentation.lua:551 und :588, beide oeffentlich und ohne
Argumente). Der Client feuert daraufhin AURA_DATA_PROVIDER_SWITCH mit
useRealDataProvider = false; AuraUtil hängt dann
GetEditModeAuraDataProvider() ein (AuraUtil.lua:654-663), und jeder
Aurenbehälter mit SetEditModePreviewEnabled(true) liest neu
(Blizzard_ManagedAuraContainer.lua:124-125). Genau so zeigt Blizzards
Bearbeitungsmodus seine Probeauren. Die Attrappe selbst
(Blizzard_FrameXMLUtil/EditModeAuraDataProvider.lua, in BEIDEN
Quellbaeumen zeichengleich -- md5 5732e646...) trägt fertige Auren,
eine je Entfernart.

NUR: FUER SANAS DISPEL-PLATZ REICHT SIE NICHT. Nachgerechnet an
BuildAuraSlotsFromFilter (ebd.:66-80). Sana filtert den Platz
"entfernbar" mit HARMFUL|RAID_PLAYER_DISPELLABLE (Module/Auren.lua,
Filtertext). Die Attrappe liest daraus:

    wantsHarmful = find(filter, "HARMFUL")  -> TRUE
    wantsHelpful = find(filter, "HELPFUL")  -> false
    wantsRaid    = find(filter, "RAID")     -> TRUE

und verlangt wantsRaid == aura.isRaid. Von den fuenf Dispel-Probeauren
traegt nur EINE isRaid = true (Bleed): ein Treffer von sechs Arten,
und "Enrage" fehlt in der Attrappe ganz.

(Bis 0.73.0 stand der Filter ohne HARMFUL da, und die Attrappe gab
gar nichts -- wantsHarmful war false. Das war kein Mangel der
Attrappe, sondern der Fehler im Filter; siehe Changelog 0.73.1.)

Also eine eigene Probe -- aber eine, die NICHTS ERFINDET: sie legt
Sanas eigene Dispelgrafiken in Sanas eigenen Farben genau dorthin, wo
der Platz "entfernbar" sitzt, und in genau der Größe, die dort
eingestellt ist. Was man sieht, ist damit das, was im Kampf erscheint
-- nur ohne Kampf.

WAS DIE PROBE NICHT IST
=====================================================================
Sie ist KEINE Aura. Sie geht nicht durch den Behälter, hat keine
Laufzeit, keinen Stapel, kein Mauszeiger-Fenster, und sie prüft nicht,
ob der Spieler die Art wirklich entfernen kann. Sie beantwortet eine
Frage: WIE SIEHT ES AUS, wenn diese Arten erscheinen. Das ist die
Frage, die gestellt war; alles andere vorzutaeuschen wäre eine
Attrappe, die man für den Ernstfall hält.

Darum zeigt sie auch ARTEN, die gar nicht angehakt sind, in halber
Deckkraft mit -- sonst wäre "nicht angehakt" nicht vom "gibt es
nicht" zu unterscheiden, und gerade das war unklar.

WO SIE HAENGT
=====================================================================
An knopf.ueber, demselben Elternteil, an dem der Platz hängt
(Module/Auren.lua: eltern = knopf.ueber, Normalfall). Eigene Texturen
auf einem eigenen Rahmen -- nichts davon ist geschützt, und darum
braucht die Probe kein Kampf.Aufschieben: sie setzt keine Attribute
und bemasst keinen geschützten Rahmen. Der Knopf selbst wird nicht
angefasst.

SIE WIRD NICHT GESPEICHERT. Ein Probebetrieb, der ein /reload
ueberlebt, ist ein Addon, das kaputt aussieht und niemand weiß warum
-- dieselbe Entscheidung wie bei der Gruppenvorschau und dem
Verschiebegriff.
]==]
local _, S = ...
local Pr = {}
S.module.dispelprobe = Pr

local K = S.rahmen.knopf
local P = S.kern.pixel
local W = S.kern.werte

-- Abstand zwischen zwei Probebildern, in UI-Einheiten.
local FUGE = 2

-- Deckkraft einer Art, die NICHT angehakt ist. Nicht null: "aus" soll
-- sichtbar aus sein und nicht fehlen.
local AUS_ALPHA = 0.25

-- Läuft die Probe? Modullokal und nicht in SanaDB (siehe Kopf).
local laeuft = false

-- Ein Haken mit Vorgabe: steht nichts da, gilt die Vorgabe. Dieselbe
-- Rechnung wie Module/Auren.Wahr -- hier nötig, weil ein Feld auch
-- FALSE tragen kann und dann NICHT die Vorgabe greifen darf.
local function Wahr(wert, vorgabe)
    if wert == nil then return vorgabe == true end
    return wert == true
end

function Pr.Laeuft() return laeuft end

-------------------------------------------------
-- Die Module, bei Bedarf geholt
--
-- ZUR AUFRUFZEIT und nicht beim Laden: diese Datei soll nicht von der
-- Ladereihenfolge der TOC abhängen (Regel 5), und ein Trockenlauf
-- lädt oft nur einen Teil der Liste.
-------------------------------------------------
local function Bilder()
    local d = S.module and S.module.dispelbilder
    return (type(d) == "table") and d or nil
end

local function Auren()
    local a = S.module and S.module.auren
    return (type(a) == "table") and a or nil
end

local function Vorlage()
    local v = S.kern and S.kern.vorlage
    return (type(v) == "table") and v or nil
end

-------------------------------------------------
-- Welcher Eintrag die Dispels trägt
--
-- UEBER M.Eintraege und nicht über die Vorlage: dort steht schon die
-- Liste, die auch der Behälter liest, und sie ist je Rahmen gefiltert.
-- Gibt es mehrere Einträge der Quelle "aurenEntfernbar", gilt der
-- ERSTE -- derselbe, den der Behälter zuerst baut.
-------------------------------------------------
local function Eintrag(rahmen)
    local M = Auren()
    if not M or type(M.Eintraege) ~= "function" then return nil end
    local liste = M.Eintraege(rahmen)
    if type(liste) ~= "table" then return nil end
    for _, e in ipairs(liste) do
        if e.quelle == "aurenEntfernbar" then return e end
    end
    return nil
end
Pr.Eintrag = Eintrag

-------------------------------------------------
-- Die Arten in Anzeigereihenfolge, mit "ist sie an?"
--
-- UEBER V.ENTFERNARTEN: dort steht, welche es gibt und wie das Feld
-- heißt. Module/Auren.lua und der Designer lesen dieselbe Liste.
--
-- DIE VORGABE JE FELD kommt aus der Vorlage und nicht aus einem
-- hingeschriebenen true: Enrage fängt mit false an (Besänftigen ist
-- kein Entfernen, Kern/Vorlage.lua:336), und ein true hier zeigte es
-- angehakt, obwohl es aus ist.
--
-- UEBER V.NeuerEintrag("vorgabe") -- denselben Weg, den der Designer
-- geht (Oberflaeche/Designer.lua, Vorgabe()). Es gibt kein V.Vorgabe;
-- der Vorgabeeintrag IST die Vorgabentabelle. Einmal geholt und
-- gemerkt: er ist für jede Kennung derselbe.
-------------------------------------------------
-------------------------------------------------
-- Ein Feld eines Eintrags lesen -- OHNE DIE LUA-FALLE
--
-- Geschrieben stand hier
--
--     local wert = (type(eintrag) == "table") and eintrag[feld] or nil
--
-- und das ist FALSCH, sobald das Feld FALSE trägt: "true and false"
-- ist false, "false or nil" ist nil -- aus einem ausdruecklichen
-- "diese Art ist AUS" wurde "steht nicht da", und darauf griff die
-- Vorgabe, die AN heißt. Die Probe zeigte abgehakte Arten als
-- angehakt; der Trockenlauf hat es beim ersten Durchgang gefangen.
--
-- DAS IST DIESELBE FALLE ZUM DRITTEN MAL in diesem Projekt
-- (Kern/Aussehen.lua und Oberflaeche/Stil.lua, beide 0.35.0). Darum
-- steht sie jetzt an EINER Stelle, hinter einem Namen, und nicht
-- dreimal als Kette im Code.
-------------------------------------------------
local function Feld(eintrag, name)
    if type(eintrag) ~= "table" then return nil end
    return eintrag[name]
end

local feldVorgabe = nil
local function VorgabeFeld(name)
    local V = Vorlage()
    if not V or type(V.NeuerEintrag) ~= "function" then return nil end
    if type(feldVorgabe) ~= "table" then
        feldVorgabe = W.Ruf(V.NeuerEintrag, "vorgabe")
    end
    if type(feldVorgabe) ~= "table" then return nil end
    return feldVorgabe[name]
end

local function Arten(eintrag)
    local V = Vorlage()
    local raus = {}
    local quelle = (V and type(V.ENTFERNARTEN) == "table")
        and V.ENTFERNARTEN or nil
    if not quelle then return raus end
    for _, paar in ipairs(quelle) do
        local wert = Feld(eintrag, paar.feld)
        if wert == nil then wert = VorgabeFeld(paar.feld) end
        raus[#raus + 1] = {art = paar.art, feld = paar.feld,
                           an = (wert == true)}
    end
    return raus
end
Pr.Arten = Arten

-------------------------------------------------
-- Die Probebilder EINES Knopfes
--
-- Angelegt wird erst, wenn die Probe läuft -- ein Knopf, den niemand
-- probt, kostet keine Textur. Danach bleiben sie liegen und werden nur
-- versteckt: eine Textur lässt sich in WoW nicht wegwerfen, ein
-- Neubau je Umschalten haeufte sie an. Dasselbe Verfahren wie bei den
-- Laschenfaechern.
-------------------------------------------------
local function Fach(knopf)
    local f = knopf._sanaDispelprobe
    if type(f) ~= "table" then
        f = {}
        knopf._sanaDispelprobe = f
    end
    return f
end

local function Verstecken(knopf)
    local f = knopf._sanaDispelprobe
    if type(f) ~= "table" then return 0 end
    local n = 0
    for _, tex in ipairs(f) do
        if W.Gelingt(tex.Hide, tex) then n = n + 1 end
    end
    -- DIE FLUT LIEGT UNTER EINEM NAMEN und nicht in der Reihe: die
    -- Reihe ist "ein Bild je Art", und ein siebter Eintrag darin
    -- hätte jede Zaehlung darüber verschoben. Sie muss darum HIER
    -- eigens versteckt werden -- ipairs sieht sie nicht.
    if type(f.flut) == "table" and W.Gelingt(f.flut.Hide, f.flut) then
        n = n + 1
    end
    return n
end

-- Die Richtung, in die die Bilder sich reihen: vom Anker weg nach
-- INNEN. Ein Platz am rechten Rand, dessen Reihe nach rechts liefe,
-- wäre nach dem zweiten Bild aus dem Knopf heraus.
local function Schritt(anker)
    if type(anker) ~= "string" then return 1 end
    if anker:find("RIGHT", 1, true) then return -1 end
    return 1
end

local function Stellen(knopf)
    if type(knopf) ~= "table" then return 0 end
    local D = Bilder()
    if not D or type(D.Datei) ~= "function" then return 0 end

    local eltern = knopf.ueber
    if type(eltern) ~= "table" then eltern = knopf.flaeche end
    if type(eltern) ~= "table" then return 0 end

    local eintrag = Eintrag(knopf.rahmen)
    local arten = Arten(eintrag)
    if #arten == 0 then return 0 end

    -- Lage und Maße genau wie der Platz sie bekommt
    -- (Module/Auren.lua, Geometrie): Anker, x, y, symbolGroesse.
    local anker = Feld(eintrag, "anker")
    if type(anker) ~= "string" then anker = "TOPLEFT" end
    local x = W.Zahl(Feld(eintrag, "x")) or 0
    local y = W.Zahl(Feld(eintrag, "y")) or 0
    local g = W.Zahl(Feld(eintrag, "symbolGroesse")) or 18
    if g < 8 then g = 8 elseif g > 64 then g = 64 end

    local fach = Fach(knopf)

    -------------------------------------------------
    -- DIE FLUT IN DER PROBE (0.40.0)
    --
    -- Sie gehört dazu, sonst zeigte die Probe alles AUSSER der
    -- Einfaerbung -- und die ist das Auffaelligste daran.
    --
    -- EINE FARBE, UND ZWAR DIE ERSTE ANGEHAKTE. Im Ernstfall färbt
    -- die Art DER AURA, die gerade liegt; in der Probe liegt keine.
    -- Die erste angehakte zu nehmen ist die einzige Wahl, die nicht
    -- geraten ist -- und der Bericht sagt es, damit niemand glaubt,
    -- die Farbe stehe fest.
    --
    -- HIER SETZT SANA DAS ALPHA SELBST, anders als im Ernstfall: die
    -- Probeflaeche ist nie an AddDispelTypeTexture gegangen, ihr Alpha
    -- ist also kein Geheimaspekt. Die Rechnung ist dieselbe wie dort
    -- (Rampe aus der Datei x Stärke), nur kommt die Stärke als
    -- Scheitelalpha statt aus der Farbkarte.
    -------------------------------------------------
    do
        local an = Wahr(Feld(eintrag, "flut"), VorgabeFeld("flut"))
        local flaeche = knopf.flaeche
        local pfad = (type(D.FlutDatei) == "function") and D.FlutDatei() or nil
        if an and type(flaeche) == "table" and pfad then
            local tex = fach.flut
            if type(tex) ~= "table" then
                tex = W.Ruf(eltern.CreateTexture, eltern, nil, "BACKGROUND")
                if type(tex) == "table" then fach.flut = tex end
            end
            if type(tex) == "table"
                and W.Gelingt(tex.SetTexture, tex, pfad) then
                local erste = nil
                for _, a in ipairs(arten) do
                    if a.an and not erste then erste = a.art end
                end
                local r, g, b = 1, 1, 1
                if erste and type(D.FarbeVon) == "function" then
                    r, g, b = D.FarbeVon(erste)
                end
                local st = W.Zahl(Feld(eintrag, "flutStaerke"))
                    or W.Zahl(VorgabeFeld("flutStaerke")) or 70
                if st < 0 then st = 0 elseif st > 100 then st = 100 end
                W.Gelingt(tex.SetVertexColor, tex, r, g, b, st / 100)
                W.Gelingt(tex.ClearAllPoints, tex)
                P.Punkt(tex, "TOPLEFT", flaeche, "TOPLEFT", 0, 0)
                P.Punkt(tex, "BOTTOMRIGHT", flaeche, "BOTTOMRIGHT", 0, 0)
                W.Gelingt(tex.Show, tex)
            end
        elseif type(fach.flut) == "table" then
            -- Der Haken ist AUS: die Fläche von vorhin muss weg.
            -- Ohne diese Zeile blieb sie stehen, und der Haken taete
            -- scheinbar nichts.
            W.Gelingt(fach.flut.Hide, fach.flut)
        end
    end

    local schritt = Schritt(anker)
    local n = 0
    for i, a in ipairs(arten) do
        local tex = fach[i]
        if type(tex) ~= "table" then
            tex = W.Ruf(eltern.CreateTexture, eltern, nil, "OVERLAY")
            if type(tex) ~= "table" then break end
            fach[i] = tex
        end
        local pfad = D.Datei(a.art, g)
        if pfad and W.Gelingt(tex.SetTexture, tex, pfad) then
            local r, gr, b = 1, 1, 1
            if type(D.FarbeVon) == "function" then
                r, gr, b = D.FarbeVon(a.art)
            end
            W.Gelingt(tex.SetVertexColor, tex, r, gr, b,
                a.an and 1 or AUS_ALPHA)
            P.Groesse(tex, g, g)
            W.Gelingt(tex.ClearAllPoints, tex)
            P.Punkt(tex, anker, eltern, anker,
                x + schritt * (i - 1) * (g + FUGE), y)
            W.Gelingt(tex.Show, tex)
            n = n + 1
        end
    end
    return n
end

-------------------------------------------------
-- An und aus
--
-- UEBER K.alle und nicht über das Auffrischen der Module: R.Auffrischen
-- kehrt bei einem Knopf OHNE Charakter in der ersten Zeile um
-- (Rahmen/Knopf.lua:256-257). Gerade die will man beim Proben aber
-- sehen -- ein leerer Platz in der Gruppenvorschau ist ein Knopf ohne
-- Charakter.
-------------------------------------------------
local function AlleStellen()
    local n = 0
    for knopf in pairs(K.alle) do
        if laeuft then
            n = n + Stellen(knopf)
        else
            n = n + Verstecken(knopf)
        end
    end
    return n
end

-------------------------------------------------
-- DIE ART, DIE DIE DESIGNER-VORSCHAU ZEIGT (0.65.0)
--
-- Gemeldet: "hier moechte ich einen Testmodus der anzeigt wie Magie,
-- Krankheit, Fluch usw. auf dem Template aussehen wenn ein Debuff
-- anliegt."
--
-- AUF DEM TEMPLATE -- das ist der Unterschied zu allem, was diese
-- Datei bisher konnte. Pr.Schalten legt die Probe auf die ECHTEN
-- Gruppenknoepfe; im Designer sah man davon nichts, denn die Vorschau
-- zeigte fuer "Auren: Entfernbar" ein graues Kaestchen
-- (Rahmen/Indikator.AurenStellen, AUREN_GRAU). Man stellte also
-- weiter blind ein -- derselbe Mangel, der 0.39.0 ueberhaupt
-- ausgeloest hat, nur eine Ebene weiter innen.
--
-- WARUM DER ZUSTAND HIER LIEGT UND NICHT IM DESIGNER: er gehoert zu
-- "die Entfernarten sehen", und das ist diese Datei. Der Designer
-- ruft nur. Laege er drueben, haette die Probe zwei Wahrheiten
-- darueber, was gerade gezeigt wird.
--
-- ER WIRD NICHT GESPEICHERT, wie die Probe selbst: ein Probebetrieb,
-- der ein /reload ueberlebt, ist ein Fehler, den niemand sucht.
local vorschauArt = nil

-- Die gezeigte Art, immer eine gueltige. Ohne Wahl die erste
-- ANGEHAKTE -- wer drei Arten abgehakt hat, will nicht die vierte
-- sehen. Ist keine angehakt, die erste ueberhaupt: ein leeres Bild
-- waere nicht von "kaputt" zu unterscheiden.
function Pr.VorschauArt(eintrag)
    local liste = Arten(eintrag)
    local erste, ersteAn = nil, nil
    for _, e in ipairs(liste) do
        if not erste then erste = e.art end
        if e.an and not ersteAn then ersteAn = e.art end
        if vorschauArt and e.art == vorschauArt then return vorschauArt end
    end
    return ersteAn or erste
end

-- Weiterschalten, im Kreis. Nimmt den Eintrag, weil die Liste der
-- Arten aus der Vorlage kommt und nicht aus einer zweiten Liste hier.
function Pr.VorschauWeiter(eintrag)
    local liste = Arten(eintrag)
    if #liste == 0 then return nil end
    local jetzt = Pr.VorschauArt(eintrag)
    local platz = 1
    for i, e in ipairs(liste) do
        if e.art == jetzt then platz = i break end
    end
    vorschauArt = liste[(platz % #liste) + 1].art
    return vorschauArt
end

-- Fuer den Trockenlauf und fuer "zurueck auf Anfang".
function Pr.VorschauSetzen(art)
    vorschauArt = art
    return vorschauArt
end

function Pr.Schalten(an)
    local wert = (an == true)
    if wert == laeuft then return laeuft, 0 end
    laeuft = wert
    local n = AlleStellen()
    return laeuft, n
end

function Pr.Umschalten()
    return Pr.Schalten(not laeuft)
end

-- Nach einer Änderung im Designer: nur stellen, wenn die Probe
-- läuft. Sonst taete der Aufruf nichts und baute nur Texturen an
-- Knöpfen, die niemand probt.
function Pr.Nachziehen()
    if not laeuft then return 0 end
    return AlleStellen()
end

-------------------------------------------------
-- Der Modulhaken
--
-- NUR AUFFRISCHEN UND ABSCHALTEN, kein Anlegen: angelegt wird in
-- Stellen, und zwar erst wenn geprobt wird.
-------------------------------------------------
K.ModulAnmelden("dispelprobe", nil,
    function(knopf)
        if laeuft then Stellen(knopf) end
    end,
    function(knopf)
        -- Ein Knopf, der seinen Charakter verliert, behält sonst die
        -- Probebilder -- derselbe Fund wie bei Module/Reichweite
        -- (0.25.0): ein Haken, der nicht geraeumt wird, hängt am
        -- nächsten Charakter wieder dran.
        Verstecken(knopf)
    end)

-------------------------------------------------
-- Bericht: /sana dispel
--
-- HIER STEHT DAS ZUSAMMENSPIEL DER FARBEN, und zwar vollständig --
-- auf der Seite ist dafür kein Platz (ein Hinweis bricht jenseits von
-- 60 Zeichen um und schiebt die Seite über ihre Höhe, gemessen in
-- 0.38.0).
-------------------------------------------------
function Pr.Bericht(rahmen)
    local D = Bilder()
    local z = {}
    local r = (type(rahmen) == "string" and rahmen ~= "") and rahmen
        or ((S.kern.speicher and S.kern.speicher.RAHMEN_VORGABE) or "gruppe")
    z[#z + 1] = "Rahmen: " .. r
    z[#z + 1] = "Probe läuft: " .. (laeuft and "ja" or "nein")
        .. "  -- umschalten: /" .. tostring(S.BEFEHL) .. " dispel probe"

    local eintrag = Eintrag(r)
    if not eintrag then
        z[#z + 1] = "|cffff4040Dieser Rahmen hat keinen Indikator der Quelle"
            .. " \"aurenEntfernbar\".|r"
        z[#z + 1] = "Anlegen: Fenster > Designer, Indikator hinzufügen,"
            .. " Quelle \"Auren: Entfernbar\"."
        return z
    end

    local g = W.Zahl(eintrag.symbolGroesse) or 18
    z[#z + 1] = ("Platz: Anker %s, x %s, y %s, Symbolgröße %s"):format(
        tostring(eintrag.anker or "TOPLEFT"), tostring(eintrag.x or 0),
        tostring(eintrag.y or 0), tostring(g))
    if D and type(D.Aufloesung) == "function" then
        z[#z + 1] = "Grafik: " .. tostring(D.Aufloesung(g)) .. "er Datei"
    end

    z[#z + 1] = "Arten:"
    for _, a in ipairs(Arten(eintrag)) do
        local farbe = ""
        if D and type(D.FarbeVon) == "function" then
            local rr, gg, bb = D.FarbeVon(a.art)
            farbe = ("  Farbe %.2f %.2f %.2f"):format(rr, gg, bb)
        end
        z[#z + 1] = "  " .. a.art .. (a.an and "  AN " or "  aus") .. farbe
    end

    -- DAS ZUSAMMENSPIEL, in der Reihenfolge, in der der Behälter
    -- entscheidet (Blizzard_CustomAuraButton.lua:489-498 und :536-545).
    z[#z + 1] = "Welche Farbe gilt:"
    z[#z + 1] = "  1. Je Art die Farbe oben (Blizzards Dispelfarbe,"
        .. " Enrage immer Sanas eigene) -- die gewinnt."
    z[#z + 1] = "  2. \"Randfarbe\" im Designer toent nur, wo es keine"
        .. " Artfarbe gibt."
    z[#z + 1] = "  3. Die Grafik selbst ist GRAUSTUFIG; die Farbe wird"
        .. " aufmultipliziert."
    z[#z + 1] = "Die Haken sagen, WELCHE Arten der Platz überhaupt"
        .. " zeigt (includeDispelTypes) -- nicht, wie sie aussehen."

    -- Was die Probe NICHT ist, gehört in den Bericht: sonst hält man
    -- sie für eine Messung des Ernstfalls.
    -- DIE FLUT, mit ihrem Vorbehalt.
    local flutAn = Wahr(Feld(eintrag, "flut"), VorgabeFeld("flut"))
    local st = W.Zahl(Feld(eintrag, "flutStaerke"))
        or W.Zahl(VorgabeFeld("flutStaerke")) or 70
    z[#z + 1] = "Rahmen einfärben: " .. (flutAn and ("ja, Stärke " .. st)
        or "nein")
    if flutAn then
        z[#z + 1] = "  Im Ernstfall färbt die Art DER Aura, die liegt."
            .. " Die Probe zeigt die erste angehakte Art."
        z[#z + 1] = "  Der Verlauf steckt in Media/Dispel/Flut.tga"
            .. " (unten stark, oben frei); die Stärke ist sein Alpha."
    end

    z[#z + 1] = "Die Probe ist keine Aura: keine Laufzeit, kein Stapel,"
        .. " keine Prüfung, ob du die Art wirklich entfernen kannst."
    z[#z + 1] = "Nicht angehakte Arten stehen in der Probe blass mit"
        .. " -- damit \"aus\" von \"gibt es nicht\" zu unterscheiden ist."

    return z
end

return Pr
