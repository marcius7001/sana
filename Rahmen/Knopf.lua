--[[
Der Charakterknopf: hält Zustand, zeigt selbst nichts.

Jedes Modul (Lebensbalken, Name, Auren ...) hängt sich mit drei
Funktionen ein -- Anlegen, Auffrischen, Abschalten -- und bekommt den
Knopf gereicht. Der Knopf weiß nichts über die Module.

Das ist der Unterschied zum Einheitenknopf des Vorbilds: dort lag alles in einer
Datei, die an der Lua-Grenze von 200 lokalen Namen stand. Hier ist der
Knopf 150 Zeilen und bleibt es.

Sichtbarkeit übernimmt RegisterUnitWatch. Ein Lua-Show/Hide auf einem
geschützten Knopf wäre im Kampf verboten.
]]
local _, S = ...
local R = {}
S.rahmen.knopf = R

local P = S.kern.pixel
local Kampf = S.kern.kampf
local W = S.kern.werte

local naechsteNummer = 1
local alleKnoepfe = {}
R.alle = alleKnoepfe

-- charakter -> LISTE von Knöpfen. Ohne dieses Verzeichnis müsste jedes
-- Charakterereignis über alle Knöpfe laufen, und UNIT_HEALTH feuert für
-- jede Charakter in Sichtweite -- in einer Stadt sind das Hunderte je
-- Sekunde.
--
-- EINE LISTE UND KEIN EINZELNER KNOPF, und das ist kein Vorrat für
-- später, sondern die Behebung eines gemeldeten Fehlers:
--
--   "wieso registriert der gruppenframe nicht meinen Lebens bzw.
--    Manaverlust"
--
-- In einer Gruppe (und allein) steht der Spieler mit dem Token
-- "player" in der Gruppenliste -- Rahmen/Gruppe.lua baut sie so, weil
-- die party-Token einen selbst nicht mitzählen. Derselbe Token trägt
-- den Spielerrahmen (Rahmen/Charakter.lua). ZWEI KNÖPFE AUF EINEM
-- TOKEN also, und solange hier ein einzelner Knopf stand, hat der
-- zweite den ersten verdrängt: Rahmen/Charakter.lua weist nach
-- Rahmen/Gruppe.lua zu, und damit fand UNIT_HEALTH nur noch den
-- Spielerrahmen. Die eigene Zeile im Gruppenrahmen blieb stehen --
-- genau die Beschwerde.
--
-- Darum gibt es R.ZuEinheit nicht mehr. Ein Aufrufer, der weiter einen
-- einzelnen Knopf erwartete, bekäme eine Tabelle, und "if knopf then"
-- wäre immer wahr -- der Fehler wäre still zurück. Wer den Namen sucht,
-- findet nichts und muss hinsehen.
local nachEinheit = {}
R.nachEinheit = nachEinheit

-- Nie nil: ein Aufrufer, der #liste rechnet oder darüber läuft, soll
-- nicht prüfen müssen. Die zurückgegebene Liste gehört dem
-- Verzeichnis -- wer sie behalten will, kopiert sie.
local LEER = {}

function R.AlleZuEinheit(charakter)
    if not charakter then return LEER end
    local l = nachEinheit[charakter]
    return (type(l) == "table") and l or LEER
end

-- Für jeden Knopf dieses Charakters auffrischen. Die eine Stelle, die
-- alle drei Lauscher (Leben, Ressource, Indikatoren) brauchen.
function R.EinheitAuffrischen(charakter, was)
    local l = R.AlleZuEinheit(charakter)
    for i = 1, #l do
        R.Auffrischen(l[i], was)
    end
    return #l
end

-------------------------------------------------
-- Module anmelden
-------------------------------------------------
local module = {}      -- Reihenfolge ist die Anmeldereihenfolge
R.module = module

function R.ModulAnmelden(name, anlegen, auffrischen, abschalten)
    module[#module + 1] = {
        name = name,
        anlegen = anlegen,
        auffrischen = auffrischen,
        abschalten = abschalten,
    }
end

-------------------------------------------------
-- Anlegen
-------------------------------------------------
-- Ohne rahmen sinnvoll zurückfallen: der Gruppenrahmen ist der
-- Normalfall. Geraten wird hier nichts -- der Rückfall ist nur dafür
-- da, dass ein Aufrufer, der den Rahmen nicht mitgibt, keinen Knopf
-- ohne Rahmen hinterlässt. Die Einstellungen UND die Vorlage hängen
-- daran; knopf.rahmen = nil wäre ein Knopf, der sich aus der
-- Vorgabentabelle bedient, nichts speichert und keine Indikatoren
-- bekommt.
local function RahmenZu(rahmen)
    local Sp = S.kern.speicher
    if type(rahmen) == "string" and rahmen ~= "" then return rahmen end
    return (type(Sp) == "table" and Sp.RAHMEN_VORGABE) or "gruppe"
end
R.RahmenZu = RahmenZu

-------------------------------------------------
-- Die Ebene eines der drei Ebenenrahmen (0.56.0)
--
-- DIE ZAHLEN STEHEN NICHT HIER, sondern in Rahmen/Indikator
-- (I.EbeneBasis). Dort liegt auch die Feinstufung je Listenplatz
-- (I.EbeneFuer) -- zwei Tabellen über dieselbe Ordnung laufen
-- auseinander (Regel 11). Bis 0.55.5 stand 1/5/10 in dieser Datei UND
-- in Oberflaeche/Designer.lua.
--
-- GELESEN WIRD ERST ZUR LAUFZEIT, weil die TOC Rahmen/Knopf.lua VOR
-- Rahmen/Indikator.lua lädt. R.Anlegen läuft lange danach, also ist
-- die Datei dann da. Fehlt sie doch, bleibt der Rahmen auf der Ebene,
-- die ihm WoW vom Elternteil gibt -- ohne Rahmen/Indikator gibt es gar
-- keine Indikatoren, und eine zweite Zahlenreihe hier wäre die zweite
-- Wahrheit.
--
-- W.Zahl um GetFrameLevel, weil die Doku ihm
-- SecretReturnsForAspect = { Enum.SecretAspect.FrameLevel } gibt
-- (SimpleFrameAPIDocumentation.lua:421-433) -- bis 0.55.5 stand hier
-- ein rohes "knopf:GetFrameLevel() + 1". W.Gelingt um SetFrameLevel,
-- weil es IsProtectedFunction trägt (ebenda, Zeile 1279f.).
local function EbeneLegen(rahmen, knopf, schluessel)
    local Ind = S.rahmen and S.rahmen.indikator
    if type(Ind) ~= "table" or type(Ind.EbeneBasis) ~= "function" then
        return nil
    end
    local basis = W.Zahl(W.Ruf(Ind.EbeneBasis, schluessel))
    if not basis then return nil end
    local eigen = W.Zahl(W.Ruf(knopf.GetFrameLevel, knopf)) or 1
    W.Gelingt(rahmen.SetFrameLevel, rahmen, eigen + basis)
end

-- knopf.art ist WEGGEFALLEN (es gab es bis 0.9.3 und hiess "charakter"
-- oder "gruppe"). Bis 0.7.0 war es der Schlüssel der Vorlage und bis
-- 0.9.3 noch der Schlüssel der Vorlage "charakter"; seit die Vorlagen
-- je Rahmen liegen, nennt "charakter" gar keine Vorlage mehr. Zwei
-- Schlüsselräume für dieselbe Sache nebeneinander sind eine
-- Fehlerquelle, und der eine war schon leer.
--
-- Was art zuletzt noch beantwortet hat -- "ist das ein Einzelrahmen?",
-- gefragt von Module/Ressourcenbalken.lua -- ist eine Frage über den
-- RAHMEN und steht jetzt dort, wo die Liste der Rahmen steht:
-- Sp.IstEinzel(knopf.rahmen).
function R.Anlegen(eltern, rahmen)
    local name = S.PRAEFIX .. "Knopf" .. naechsteNummer
    naechsteNummer = naechsteNummer + 1

    -- PINGS (0.168.32): mit Blizzards Vorlage wird der Knopf ein
    -- Ping-Ziel -- wer ihn anpingt, pingt die Einheit. Die Vorlage
    -- setzt das Attribut "ping-receiver" und mischt
    -- PingableType_UnitFrameMixin ein (Blizzard_SharedXML/
    -- PingAttributes.xml:17); dessen GetTargetInfo liest
    -- self:GetAttribute("unit") (PingableType.lua:34-40). So nehmen es
    -- Blizzards eigene Unitframes (CompactUnitFrame.xml:3) und ein
    -- laufendes Addon (oUF, ouf.lua:848). ALS VORLAGE und nicht von
    -- Hand: das Attribut steht dann schon beim Bau, auch im Kampf.
    -- Gefragt wird nach dem Mixin -- es kommt aus derselben
    -- Bibliothek wie die Vorlage.
    --
    -- WIRFT DER BAU MIT DER VORLAGE (ein Client, der das Mixin hat und
    -- die Vorlage nicht), entsteht der Knopf wie bisher: ohne Knopf
    -- gäbe es kein Unitframe, ohne Ping fehlt nur der Ping.
    local knopf = nil
    if type(_G.PingableType_UnitFrameMixin) == "table" then
        knopf = W.Ruf(CreateFrame, "Button", name, eltern,
            S.VORLAGE .. ", PingableUnitFrameTemplate")
    end
    if type(knopf) ~= "table" then
        knopf = CreateFrame("Button", name, eltern, S.VORLAGE)
    end
    -- WELCHER der sechs Rahmen. Daran hängen die Einstellungen
    -- (Kern/Speicher.lua) und die Vorlage (Kern/Vorlage.lua).
    knopf.rahmen = RahmenZu(rahmen)
    knopf.teile = {}                   -- was die Module hineinhängen
    knopf.zustand = {}
    -- Größe ist Geometrie und im Kampf gesperrt. Entsteht der Knopf
    -- während eines Kampfes, bemasst ihn die Anordnung danach.
    Kampf.Aufschieben("knopf:groesse:" .. name, function()
        P.Groesse(knopf, 100, 40)
    end)

    -- ZWEI Ebenen, und das ist keine Feinheit:
    --
    --   fläche  Balken. Lebensbalken, Ressourcen, Schilde -- alles,
    --            was die ganze Breite füllt.
    --   über    Texte und Symbole. Name, Stufe, Symbole.
    --
    -- Ein StatusBar ist ein eigener RAHMEN, kein Zeichenlayer. Er wird
    -- deshalb über allem gezeichnet, was auf der Fläche liegt -- auch
    -- über einem FontString im Layer OVERLAY. Der Name stand anfangs
    -- auf der Fläche und war schlicht unsichtbar, weil der
    -- Lebensbalken danach entstand und ihn zudeckte.
    local flaeche = CreateFrame("Frame", nil, knopf)
    flaeche:SetAllPoints(knopf)
    EbeneLegen(flaeche, knopf, "flaeche")
    knopf.flaeche = flaeche

    -- DIE DRITTE EBENE, seit 0.28.0: ZWISCHEN den Balken und den
    -- Texten. Sie gibt es wegen der Kopfleiste, und der Grund ist
    -- derselbe, der oben schon die zweite erzwungen hat.
    --
    -- Eine Leiste ist ein Hintergrundstreifen, auf dem Name und Stufe
    -- STEHEN sollen. Mit nur zwei Ebenen gibt es dafür keinen Platz:
    --   * auf "flaeche" liegt sie UNTER dem Lebensbalken und ist
    --     unsichtbar -- ein StatusBar deckt alles auf seiner Fläche zu.
    --   * auf "ueber" liegt sie bei DENSELBEN Ebene wie die Texte, und
    --     unter Rahmen gleicher Ebene ist die Zeichenfolge nicht
    --     festgelegt -- der Streifen deckt den Namen zu oder nicht, je
    --     nach Anlegereihenfolge.
    -- Der eigene Vorgänger löst es im Indikatorrahmen mit festen
    -- Ebenen (Leiste 1, Texte 10); hier ist
    -- es dieselbe Ordnung, nur in Sanas Begriffen.
    --
    -- DIE DREI SIND SEIT 0.56.0 NUR NOCH BAENDER, kein Abstand von
    -- fünf mehr: 1, 301 und 601. Jede Ebene hat Raum für dreissig
    -- Listenplätze zu je zehn Ebenen, und WELCHER Indikator innerhalb
    -- seiner Ebene vorn liegt, sagt seine Stelle in der
    -- Indikatorliste -- "oben in der Liste = oben". Bis 0.55.5 hing
    -- alles einer Ebene am SELBEN Rahmen, und damit war ein
    -- Lebensbalken nicht unter einen Text zu bringen. Die Zahlen und
    -- die Rechnung stehen in Rahmen/Indikator (I.EbeneBasis,
    -- I.EbeneFuer, I.Schicht); hier wird nur gelegt.
    local mitte = CreateFrame("Frame", nil, knopf)
    mitte:SetAllPoints(knopf)
    EbeneLegen(mitte, knopf, "mitte")
    knopf.mitte = mitte

    local ueber = CreateFrame("Frame", nil, knopf)
    ueber:SetAllPoints(knopf)
    EbeneLegen(ueber, knopf, "ueber")
    knopf.ueber = ueber

    -- DAS PING-ZEICHEN (0.168.32): Blizzards eigenes Bild, wenn die
    -- Einheit angepingt wird (UnitPingIconFrameTemplate,
    -- Blizzard_PingUI.xml:248; es hört selbst auf UNIT_PING_PIN_ADDED
    -- und _REMOVED, Blizzard_PingUI.lua:470-491). Sana sagt nur, ob
    -- die GUID die dieses Knopfes ist -- wie CompactUnitFrame.lua:
    -- 1990-1992. Eine GUID, die nicht lesbar ist, passt nie.
    if type(_G.UnitPingIconFrameMixin) == "table" then
        local ping = W.Ruf(CreateFrame, "Frame", nil, ueber, "UnitPingIconFrameTemplate")
        if type(ping) == "table" then
            W.Gelingt(ping.SetPoint, ping, "CENTER", ueber, "CENTER", 0, 0)
            W.Gelingt(ping.SetGUIDMatch, ping, function(guid)
                local charakter = knopf.zustand.charakter
                if charakter == nil or not W.Lesbar(guid) then return false end
                local eigene = W.Ruf(_G.UnitGUID, charakter)
                if not W.Lesbar(eigene) or type(eigene) ~= "string" then return false end
                return guid == eigene
            end)
            knopf.ping = ping
        end
    end


    -- JEDES MODUL FUER SICH (0.168.22, zweite Revision, Prüfer 1, 3.9):
    -- warf eines beim Anlegen, bekamen die Module danach den Knopf nie
    -- zu sehen -- und wer anlegte, bekam gar keinen Knopf zurück.
    for _, m in ipairs(module) do
        if m.anlegen then Kampf.Getrennt(m.anlegen, knopf) end
    end

    alleKnoepfe[knopf] = true
    -- 0.86.0: ein neuer Knopf steht gleich auf der Grunddeckkraft --
    -- sonst bliebe er voll, bis die Reichweite ihn zum ersten Mal
    -- anfasst.
    local Dk = S.kern.deckkraft
    if Dk and Dk.Stellen then W.Gelingt(Dk.Stellen, knopf, true) end
    return knopf
end

-------------------------------------------------
-- Charakter zuweisen
--
-- SetAttribute auf einem geschützten Knopf ist im Kampf verboten. Was
-- im Kampf anfällt, wird vorgemerkt und bei PLAYER_REGEN_ENABLED
-- nachgeholt -- derselbe Weg wie beim Ausblenden der Standardrahmen.
-------------------------------------------------
-- WER STEHT DAHINTER? Die GUID, wenn sie lesbar ist -- sonst nil, und
-- nil heißt "unbekannt", nie "derselbe".
local function Wer(charakter)
    if charakter == nil or type(UnitGUID) ~= "function" then return nil end
    local g = W.Ruf(UnitGUID, charakter)
    if not (W.Lesbar(g) and type(g) == "string" and g ~= "") then return nil end
    -- ERST WENN DIE KLASSE DA IST. Farbe und Klassensymbol haben kein
    -- eigenes Ereignis; sie kamen bisher mit dem nächsten
    -- Gruppenereignis. Solange der Client die Klasse nicht nennt, gilt
    -- der Knopf darum als "unbekannt" und wird weiter voll aufgefrischt.
    if type(UnitClass) ~= "function" then return nil end
    local _, klasse = W.Ruf(UnitClass, charakter)
    if not (W.Lesbar(klasse) and type(klasse) == "string" and klasse ~= "") then return nil end
    return g
end

local function Zuweisen(knopf, charakter)
    local vorher = knopf.zustand.charakter
    -- IMMER VOLL AUFFRISCHEN (wieder seit 0.168.18). 0.168.9 übersprang
    -- das bei "gleicher Token, gleiche GUID", um im Schlachtzug Arbeit
    -- zu sparen. Die zweite Revision hat gezeigt, was das kostet: nach
    -- einem Ladebildschirm blieb der alte Stand stehen, und auch ein
    -- bloßes Gruppenereignis ließ Tod und Verbindung stehen, wenn das
    -- zugehörige Einzelereignis fehlte. Blizzards eigene Rahmen
    -- frischen bei beiden voll auf (CompactUnitFrame.lua:77-78,
    -- CompactRaidGroup.lua:47). Die Ersparnis war den Zweifel nicht
    -- wert; geblieben ist die bei "groesse" (Rahmen/Gruppe,
    -- GroesseMelden), die den größeren Teil ausmachte.
    if vorher then
        -- NUR DIESEN Knopf austragen, nicht den Eintrag leeren: auf
        -- demselben Token kann ein zweiter stehen.
        local l = nachEinheit[vorher]
        if type(l) == "table" then
            for i = #l, 1, -1 do
                if l[i] == knopf then table.remove(l, i) end
            end
            if #l == 0 then nachEinheit[vorher] = nil end
        end
    end

    knopf:SetAttribute("unit", charakter)
    knopf.zustand.charakter = charakter

    if charakter then
        local l = nachEinheit[charakter]
        if type(l) ~= "table" then l = {} nachEinheit[charakter] = l end
        -- Nie doppelt: Zuweisen darf mit demselben Token zweimal
        -- laufen (eine Rosteränderung, die nichts ändert).
        local da = false
        for i = 1, #l do if l[i] == knopf then da = true end end
        if not da then l[#l + 1] = knopf end
        RegisterUnitWatch(knopf)
    else
        UnregisterUnitWatch(knopf)
        knopf:Hide()
        -- DAS DRITTE MODULHAKEN, UND ER IST ERST SEIT 0.25.0 WIRKLICH
        -- GERUFEN. R.ModulAnmelden nimmt "abschalten" seit der ersten
        -- Fassung -- und niemand hat es je angestossen. Eine
        -- Schnittstelle, die etwas annimmt und nicht ruft, ist
        -- schlimmer als keine: wer sich darauf verlaesst, baut toten
        -- Code und merkt es nicht.
        --
        -- HIER und nicht beim Zuweisen eines ANDEREN Charakters: dann
        -- frischt R.Auffrischen ohnehin jedes Modul auf, und das stellt
        -- gerade. Ein Knopf OHNE Charakter bekommt dagegen kein
        -- Auffrischen (die erste Zeile dort kehrt bei nil um) -- er
        -- behält also, was der vorige Charakter ihm eingetragen hat.
        -- Für Module/Reichweite heißt das: ein Knopf, der
        -- abgeblendet aus der Gruppe fliegt, bliebe mit einem
        -- Deckkraftwunsch im Register stehen.
        for _, m in ipairs(module) do
            if m.abschalten then Kampf.Getrennt(m.abschalten, knopf) end
        end
    end
    knopf.zustand.wer = Wer(charakter)
    R.Auffrischen(knopf)
    -- WIEDER BESETZT (0.168.18): solange der Knopf leer war, lief
    -- jede Vorlagenänderung an ihm vorbei -- R.Auffrischen kehrt ohne
    -- Charakter um. Das volle Auffrischen oben baut die größenabhängigen
    -- Teile nicht neu (Heilvorschau, Aurenbehälter); darum einmal
    -- "groesse" hinterher.
    if vorher == nil and charakter ~= nil then
        R.Auffrischen(knopf, "groesse")
    end
end

-- DERSELBE TOKEN, EIN ANDERER DAHINTER (0.168.8, Revision Fund 3.3).
-- Geht im Kampf jemand aus der Gruppe, rückt der Nächste auf seinen
-- Token nach: am Knopf ändert sich nichts Geschütztes -- aber Name,
-- Klassenfarbe und Portrait gehören jetzt einem anderen. Bis dahin
-- wurde auch das bis zum Kampfende aufgeschoben: Leben und Mana des
-- Kriegers unter dem Namen des Priesters. Das Auffrischen ist nicht
-- geschützt und läuft darum sofort.
-- STEHT HINTER DEM TOKEN NOCH DERSELBE? (0.168.21) Wenn nicht -- oder
-- wenn es nicht zu sagen ist --, den Knopf voll auffrischen. Fasst
-- nichts Geschütztes an und gilt darum auch im Kampf. EINE Stelle für
-- R.Charakter (unten) und für die Rahmenarten, die ihr ganzes Aufbauen
-- im Kampf aufschieben (Tanks, Begleiter, eigene Fenster): die riefen
-- im Kampf gar nichts, und der Knopf zeigte bis zum Kampfende den
-- Vorgänger -- ein Hexenmeister ruft einen anderen Dämon, der
-- Begleiterknopf nennt den alten (zweite Revision, Prüfer 1, 3.6).
function R.Nachsehen(knopf)
    local jetzt = knopf.zustand.charakter
    if jetzt == nil then return false end
    local wer = Wer(jetzt)
    if wer ~= nil and knopf.zustand.wer == wer then return false end
    knopf.zustand.wer = wer
    R.Auffrischen(knopf)
    return true
end

-- DIE KLASSE KOMMT SPAETER (0.168.24)
--
-- Gemeldet: "ein Gruppenmitglied, Paladin, das beim Einladen außerhalb
-- meiner Reichweite war, wurde mit meiner Klassenfarbe gezeigt, nach
-- /reload hat es gepasst".
--
-- Beim Einladen kennt der Client von jemandem außer Sichtweite erst
-- nur den Token; Name und Klasse liefert der Server nach. Solange
-- UnitClassBase nichts nennt, hat der Lebensbalken keine Klassenfarbe
-- und nimmt seine eingestellte -- und dabei blieb es, bis das nächste
-- Gruppenereignis den Knopf wieder voll auffrischte.
--
-- DAS ZEICHEN DAFUER IST UNIT_NAME_UPDATE. So macht es Blizzards
-- eigener Schlachtzugsrahmen, mit genau dieser Begründung
-- (Blizzard_UnitFrame/Shared/CompactUnitFrame.lua:125-127: "This may
-- signify that we now have the unit's class (the name cache entry has
-- been received)"). R.Nachsehen frischt nur auf, wenn der Knopf die
-- Person noch nicht kannte oder eine andere dahinter steht -- bei
-- einem bekannten Mitglied kostet das Ereignis zwei Client-Aufrufe.
do
    local horcher = CreateFrame("Frame")
    W.Gelingt(horcher.RegisterEvent, horcher, "UNIT_NAME_UPDATE")
    horcher:SetScript("OnEvent", function(_, _, einheit)
        if not W.Lesbar(einheit) or type(einheit) ~= "string" then return end
        local l = nachEinheit[einheit]
        if type(l) ~= "table" then return end
        -- Eine Kopie: das Auffrischen kann die Liste ändern.
        local kopie = {}
        for i = 1, #l do kopie[i] = l[i] end
        for i = 1, #kopie do Kampf.Getrennt(R.Nachsehen, kopie[i]) end
    end)
end

-- "groesse" NUR, WENN SICH DIE GROESSE GEAENDERT HAT -- für die
-- Rahmenarten neben der Gruppe (0.168.22, zweite Revision, Prüfer 1,
-- 3.8). Tanks, Begleiter und eigene Fenster meldeten bei jedem
-- Gruppenereignis "groesse" an jeden Knopf, den teuren Weg, den
-- 0.168.9 für die Gruppe abgestellt hat (Rahmen/Gruppe.lua,
-- GroesseMelden -- dieselbe Regel, dort mit eigenem Merker).
-- sparsam gibt NUR der Weg der Gruppenereignisse mit: jeder andere
-- Aufruf meldet wie bisher, denn auf dieses "groesse" hin bauen
-- Heilvorschau und Auren nach einer Vorlagenänderung neu. Ein wieder
-- besetzter Knopf bekommt sein "groesse" in Zuweisen (0.168.18).
function R.GroesseMelden(knopf, breite, hoehe, sparsam)
    local z = knopf.zustand
    if type(z) == "table" then
        if sparsam and z.gemeldetB == breite and z.gemeldetH == hoehe then return false end
        z.gemeldetB, z.gemeldetH = breite, hoehe
    end
    R.Auffrischen(knopf, "groesse")
    return true
end

function R.Charakter(knopf, charakter)
    local schluessel = "knopf:charakter:" .. tostring(knopf:GetName())
    local jetzt = knopf.zustand.charakter
    if not Kampf.Frei() and jetzt ~= nil then
        -- WER AUF DEM TOKEN STEHT, DEN DER KNOPF IM KAMPF BEHAELT
        -- (0.168.18). Das Attribut "unit" lässt sich im Kampf nicht
        -- ändern -- ein Klick trifft also den, der JETZT auf dem alten
        -- Token steht, gleich welcher Token verlangt ist. Mit
        -- Rollensortierung oder Titeln wird meist ein ANDERER Token
        -- verlangt; bis 0.168.17 blieb dann der Name des Vorgängers
        -- stehen, und der Klick heilte einen anderen.
        R.Nachsehen(knopf)
        if charakter == jetzt then
            -- DERSELBE TOKEN: nach dem Kampf ist nichts zu tun -- und
            -- eine ÄLTERE Vormerkung darf nicht stehenbleiben
            -- (0.168.18, zweite Revision, schwerster Fund). Ging im
            -- Kampf einer und kam im selben Kampf Ersatz auf seinen
            -- Token, war "leeren" noch vorgemerkt: nach dem Kampf war
            -- der besetzte Knopf leer und versteckt.
            Kampf.Verwerfen(schluessel)
            return false
        end
    end
    return Kampf.Aufschieben(schluessel,
        function() Zuweisen(knopf, charakter) end)
end

-------------------------------------------------
-- Auffrischen
-------------------------------------------------
-------------------------------------------------
-- GEOMETRIE BRAUCHT KEINEN CHARAKTER -- seit 0.41.1
--
-- GEMELDET: "wenn ich das Spiel starte wird die Kopfleiste nur zu
-- einem Drittel angezeigt, sobald ich im Designer aber kurz die
-- Rahmengröße aendere springt es wieder auf die ganze Laenge".
--
-- NACHGEMESSEN im Spiel: der Knopf war 269,17 breit, die Kopfleiste
-- 100,00 -- und 100 ist genau die Breite, die der Knopf beim ERSTEN
-- Stellen hatte. Ein Kasten mit Breite 0 ("folge dem Knopf") holt
-- sich bezug:GetWidth() im Augenblick des Stellens; wächst der Knopf
-- danach, muss er neu gestellt werden.
--
-- GENAU DAS FIEL HIER AUS. Die Reihenfolge beim Anmelden ist:
--
--   1. Knopf anlegen (klein), Indikatoren stellen  -> Leiste 100
--   2. Knopf auf seine Größe bringen, R.Auffrischen(knopf,
--      "groesse")                                  -> HIER ABGEMELDET
--   3. Charakter zuweisen, R.Auffrischen(knopf)    -> was == nil,
--      und das macht AUSDRUECKLICH keine Geometrie
--
-- Schritt 2 lief ins Leere, weil der Knopf da noch keinen Charakter
-- hatte. Im Designer wirkt es, weil dort ein Neubau läuft -- darum
-- "springt es auf die ganze Laenge", sobald man die Größe anfasst.
--
-- DIE ZEILE SAGT JETZT, WAS SIE MEINT: ohne Charakter gibt es nichts
-- zu FUELLEN -- aber die Geometrie hängt nicht am Charakter, und ein
-- Knopf, der seine Maße bekommt, muss sie weiterreichen dürfen.
-- Die drei Module, die auf "groesse" hören (Auren, Lebensbalken,
-- Ressourcenbalken), reichen den Charakter nur weiter oder brauchen
-- ihn gar nicht; Module/Indikatoren füllt ausdrücklich nur, wenn
-- einer da ist.
-------------------------------------------------
function R.Auffrischen(knopf, was)
    local charakter = knopf.zustand.charakter
    if not charakter then
        -- NUR DIE INDIKATOREN, und zwar nur ihre Geometrie.
        --
        -- 0.41.1 liess "groesse" für ALLE Module durch, und das war
        -- zu breit: gemeldet kam "der Gruppenzielframe zeigt jetzt
        -- alles grün". Der Grund ist, dass Lebens- und
        -- Ressourcenbalken sich nach dem Charakter FAERBEN -- ohne
        -- einen bekamen sie eine Vorgabefarbe und malten einen leeren
        -- Knopf an, der vorher still blieb.
        --
        -- Die Indikatoren sind der eine Fall, in dem es richtig ist:
        -- Module/Indikatoren trennt Stellen (Geometrie) und Füllen
        -- (Inhalt) ausdrücklich und füllt nur, wenn ein Charakter da
        -- ist. Ein Kasten mit Breite 0 folgt dem Knopf, und das muss
        -- er auch tun, bevor jemand auf dem Knopf steht.
        --
        -- UND DIE AUREN (0.97.2), aus demselben Grund. Gemeldet: "der
        -- Longterm-Buff-Indikator merkt sich nach reload nicht, dass
        -- vertikal eingestellt wurde". Gespeichert WAR es. Aber die
        -- Zeile eines Aurenbehälters bricht an der Breite des Knopfes
        -- (senkrecht: an seiner Höhe), gelesen im Augenblick des
        -- Stellens -- und das war der Knopf von Schritt 1, 100 x 40.
        -- Bei 40 Höhe passt EIN Symbol in die Spalte; jedes weitere
        -- beginnt eine neue, und die Spalte liegt als Reihe da.
        -- Module/Auren baut auf "groesse" nur Geometrie und
        -- Zeilenbreite neu und färbt nichts.
        if was == "groesse" then
            for _, m in ipairs(module) do
                if (m.name == "indikatoren" or m.name == "auren")
                    and m.auffrischen then
                    Kampf.Getrennt(m.auffrischen, knopf, nil, was)
                end
            end
        end
        return
    end
    -- JEDES MODUL FUER SICH (0.168.6, Revision Fund 4.5): warf eines,
    -- blieben alle dahinter für diesen Knopf stehen.
    for _, m in ipairs(module) do
        if m.auffrischen then
            Kampf.Getrennt(m.auffrischen, knopf, charakter, was)
        end
    end
end

function R.AlleAuffrischen(was)
    for knopf in pairs(alleKnoepfe) do
        R.Auffrischen(knopf, was)
    end
end

function R.Groesse(knopf, breite, hoehe)
    Kampf.Aufschieben("knopf:groesse:" .. tostring(knopf:GetName()), function()
        P.Groesse(knopf, breite, hoehe)
        R.Auffrischen(knopf, "groesse")
    end)
end

-------------------------------------------------
-- Die Riegel-Diagnose (0.155.2)
--
-- GEMELDET: "[ADDON_ACTION_FORBIDDEN] AddOn 'Sana' hat versucht die
-- geschützte Funktion 'RunMacroText()' aufzurufen" -- im Kampf, aus
-- SecureUnitButton_OnClick, und "ich konnte nicht mehr heilen". Im
-- Fehlerspeicher stand daneben, 25-mal, "Invalid 'self' frame handle"
-- aus dem OnEnter desselben Knopfes, und am Knopf _sanaRadWrap=false.
--
-- WAS DAS GEMEINSAM HAT: alle drei Stellen prüfen den KNOPF, nicht den
-- Aufrufer. SecureHandlerWrapScript lehnt einen Rahmen ab, für den
-- HasAccessConstraints() oder HasAnyForbiddenAspects() gilt
-- (SecureHandlers.lua:591-610). Solche Aspekte setzt der Client selbst
-- -- der Aurenbehälter etwa UntrustedLayoutScriptExecution, das sich
-- auf Kinder und auf alles daran Verankerte ausbreitet
-- (Blizzard_CustomAuraContainer.lua:317-324,
-- ForbiddenAspectConstantsDocumentation.lua).
--
-- OB DAS DIE URSACHE IST, IST NICHT GEMESSEN. Diese Diagnose misst es:
-- sie fragt jeden Knopf, seine Eltern und seine Ebenen nach genau
-- diesen Marken, und sie hält den Stand fest, wenn der Client Sana
-- eine verbotene Handlung meldet -- samt Kampf, Gestalt und dem
-- Rahmen unter der Maus. Sie ändert nichts.
-------------------------------------------------
local function Wert(v)
    if not W.Lesbar(v) then return "GEHEIM" end
    if v == nil then return "nil" end
    return tostring(v)
end

-- Die Namen zu einer Marke aus einer Enum-Tabelle; je Wert EIN Name.
local function Marken(f, methode, enum)
    local fn = f[methode]
    if type(fn) ~= "function" or type(enum) ~= "table" then return "?" end
    local jeWert = {}
    for name, wert in pairs(enum) do
        if type(wert) == "number" and (jeWert[wert] == nil or name < jeWert[wert]) then
            jeWert[wert] = name
        end
    end
    local werte = {}
    for wert in pairs(jeWert) do werte[#werte + 1] = wert end
    table.sort(werte)
    local treffer = {}
    for _, wert in ipairs(werte) do
        local ok, hat = pcall(fn, f, wert)
        if not ok then
            treffer[#treffer + 1] = jeWert[wert] .. "=FEHLER"
        elseif not W.Lesbar(hat) then
            treffer[#treffer + 1] = jeWert[wert] .. "=GEHEIM"
        elseif hat == true then
            treffer[#treffer + 1] = jeWert[wert]
        end
    end
    return #treffer > 0 and table.concat(treffer, ",") or "-"
end

-- Eine Zeile zu einem Rahmen. Zweiter Wert: auffällig?
function R.RiegelZeile(f)
    if type(f) ~= "table" then return "kein Rahmen", false end
    local name = W.Ruf(f.GetName, f)
    if not (W.Lesbar(name) and type(name) == "string") then
        name = W.Ruf(f.GetDebugName, f)
    end
    if not (W.Lesbar(name) and type(name) == "string") then name = "(namenlos)" end
    local _, ausdruecklich = W.Ruf(f.IsProtected, f)
    local zugriff = W.Ruf(f.HasAccessConstraints, f)
    local verboten = Marken(f, "HasAnyForbiddenAspects",
        type(Enum) == "table" and Enum.ForbiddenAspect or nil)
    local geheim = Marken(f, "HasSecretAspect",
        type(Enum) == "table" and Enum.SecretAspect or nil)
    -- Nur ein klares Ja oder ein Geheimwert zählt; alles andere
    -- (nil, weil es die Methode nicht gibt) ist keine Aussage.
    local auffaellig = (zugriff ~= nil and (not W.Lesbar(zugriff) or zugriff == true))
        or (verboten ~= "-" and verboten ~= "?")
    return name .. "  geschuetzt=" .. Wert(ausdruecklich)
        .. " zugriff=" .. Wert(zugriff)
        .. " verboten=" .. verboten
        .. " geheim=" .. geheim
        .. (f._sanaRadWrap ~= nil and (" radwrap=" .. tostring(f._sanaRadWrap)) or ""),
        auffaellig
end

-- Der Knopf, seine Ebenen und seine Eltern.
local function Kette(knopf)
    local zeilen, auffaellig = {}, false
    local function Dazu(vorsatz, f)
        local zeile, a = R.RiegelZeile(f)
        zeilen[#zeilen + 1] = vorsatz .. zeile
        auffaellig = auffaellig or a
    end
    Dazu("", knopf)
    for _, k in ipairs({"flaeche", "ueber", "mitte"}) do
        if type(knopf[k]) == "table" then Dazu("  ." .. k .. " ", knopf[k]) end
    end
    local eltern = W.Ruf(knopf.GetParent, knopf)
    local tiefe = 0
    while type(eltern) == "table" and eltern ~= UIParent and tiefe < 6 do
        Dazu("  ^ ", eltern)
        eltern = W.Ruf(eltern.GetParent, eltern)
        tiefe = tiefe + 1
    end
    return zeilen, auffaellig
end

local vorfaelle = {}        -- die letzten fünf, neueste zuerst
R.riegelVorfaelle = vorfaelle
local VORFAELLE_MAX = 8      -- acht seit 0.167.1: zwei Wege schreiben mit

local function Lage()
    local einschr = {}
    local ra = C_RestrictedActions
    if type(ra) == "table" and type(Enum) == "table"
        and type(Enum.AddOnRestrictionType) == "table" then
        for name, wert in pairs(Enum.AddOnRestrictionType) do
            if W.Bool(W.Ruf(ra.IsAddOnRestrictionActive, wert), false) then
                einschr[#einschr + 1] = name
            end
        end
        table.sort(einschr)
    end
    return "kampf=" .. Wert(W.Ruf(InCombatLockdown))
        .. " gestalt=" .. Wert(W.Ruf(GetShapeshiftForm))
        .. " aurenGeheim=" .. Wert(type(C_Secrets) == "table"
            and W.Ruf(C_Secrets.ShouldAurasBeSecret) or nil)
        .. " einschraenkung=" .. (#einschr > 0 and table.concat(einschr, ",") or "-")
end

-- Was der Bericht druckt. Nur Auffälliges ausführlich; ist nichts
-- auffällig, EIN Knopf als Muster -- sonst sagte "alles gut" nichts
-- darüber, ob überhaupt gefragt wurde.
function R.RiegelBericht()
    local z = {Lage()}
    local zahl, schlecht, muster = 0, 0, nil
    local namen = {}
    for knopf in pairs(alleKnoepfe) do namen[#namen + 1] = knopf end
    table.sort(namen, function(a, b)
        return tostring(W.Ruf(a.GetName, a)) < tostring(W.Ruf(b.GetName, b))
    end)
    for _, knopf in ipairs(namen) do
        zahl = zahl + 1
        local zeilen, auffaellig = Kette(knopf)
        if auffaellig then
            schlecht = schlecht + 1
            if schlecht <= 4 then
                for _, zeile in ipairs(zeilen) do z[#z + 1] = zeile end
            end
        elseif not muster and W.Bool(W.Ruf(knopf.IsShown, knopf), false) then
            muster = zeilen
        end
    end
    z[#z + 1] = zahl .. " Knoepfe, " .. schlecht .. " auffaellig"
    if schlecht == 0 and muster then
        z[#z + 1] = "Muster:"
        for _, zeile in ipairs(muster) do z[#z + 1] = zeile end
    end
    z[#z + 1] = #vorfaelle .. " festgehaltene Vorfaelle"
    for _, v in ipairs(vorfaelle) do
        for _, zeile in ipairs(v) do z[#z + 1] = zeile end
    end
    return z
end

-- Einen Vorfall ablegen: vorn in die Liste, und kontoweit
-- mitschreiben, damit der Stand ein /reload übersteht und außerhalb
-- des Spiels lesbar ist. Für beide Wege -- die Meldung des Clients
-- (R.RiegelVorfall) und den Puls (R.RiegelPuls, 0.167.1).
function R.RiegelMerken(v)
    table.insert(vorfaelle, 1, v)
    while #vorfaelle > VORFAELLE_MAX do vorfaelle[#vorfaelle] = nil end
    if type(_G.SanaProfile) == "table" then
        local flach = {}
        for _, vv in ipairs(vorfaelle) do
            for _, zeile in ipairs(vv) do flach[#flach + 1] = zeile end
        end
        _G.SanaProfile.riegel = flach
    end
end

-- Ein Vorfall: der Client meldet eine verbotene oder gesperrte
-- Handlung und nennt Sana. Festgehalten wird der Stand JETZT -- nach
-- dem Kampf sieht er anders aus.
function R.RiegelVorfall(ereignis, addon, funktion)
    if not (W.Lesbar(addon) and addon == S.NAME) then return false end
    local v = {"-- " .. (W.Ruf(date, "%H:%M:%S") or "?") .. " " .. tostring(ereignis)
        .. " " .. Wert(funktion) .. "  " .. Lage()}
    local foci = W.Ruf(GetMouseFoci)
    if type(foci) == "table" then
        for i = 1, math.min(#foci, 3) do
            local f = foci[i]
            if type(f) == "table" and alleKnoepfe[f] then
                for _, zeile in ipairs((Kette(f))) do v[#v + 1] = "   maus: " .. zeile end
            else
                v[#v + 1] = "   maus: " .. (R.RiegelZeile(f))
            end
        end
    end
    local schlecht = 0
    for knopf in pairs(alleKnoepfe) do
        local _, a = R.RiegelZeile(knopf)
        if a then schlecht = schlecht + 1 end
    end
    v[#v + 1] = "   auffaellige Knoepfe insgesamt: " .. schlecht
    R.RiegelMerken(v)
    return true
end

-------------------------------------------------
-- DER PULS (0.167.1): lief das _onenter des Knopfes unter der Maus?
--
-- Der Fehler "Invalid 'self' frame handle" kommt aus Blizzards
-- Handler, VOR Sanas Schnipsel; kein Ereignis nennt ihn, und ein
-- angehängtes OnEnter liefe nach dem Wurf nicht mehr. Darum von der
-- Seite: zweimal je Sekunde der Rahmen unter der Maus. Ist es ein
-- Knopf von Sana MIT _onenter, und steht sein Zähler "sanaherz" noch
-- da, wo er stand, als die Maus zuletzt NICHT auf ihm war, dann lief
-- der Schnipsel nicht -- das ist der Vorfall.
--
-- GEPRÜFT WIRD NUR DER WECHSEL auf einen Knopf, einmal. Und je Knopf
-- höchstens ein Vorfall in der Minute: der Fehler kam 45-mal in
-- wenigen Minuten, fünf gleiche Aufzeichnungen sagten nicht mehr als
-- eine.
--
-- Liest nur (GetAttribute, GetMouseFoci, die Marken) und ändert nichts.
-------------------------------------------------
local pulsUnter = nil           -- der Knopf, auf dem die Maus zuletzt war
local pulsStand = {}            -- Knopf -> Zähler, als die Maus ihn verließ
setmetatable(pulsStand, {__mode = "k"})
local pulsGemeldet = {}
setmetatable(pulsGemeldet, {__mode = "k"})
local PULS_SPERRE = 60

local function Anker(f)
    local z = {}
    local n = W.Zahl(W.Ruf(f.GetNumPoints, f)) or 0
    for i = 1, math.min(n, 4) do
        local ok, punkt, an = pcall(f.GetPoint, f, i)
        if ok and type(an) == "table" then
            z[#z + 1] = "   anker " .. Wert(punkt) .. " -> " .. (R.RiegelZeile(an))
        end
    end
    return z
end

function R.RiegelPuls()
    local foci = W.Ruf(GetMouseFoci)
    local k = nil
    if type(foci) == "table" then
        for i = 1, math.min(#foci, 3) do
            if type(foci[i]) == "table" and alleKnoepfe[foci[i]] then k = foci[i] break end
        end
    end
    if k == pulsUnter then return false end
    -- Verlassen: den Stand merken, gegen den das nächste Betreten zählt.
    if pulsUnter then
        pulsStand[pulsUnter] = W.Zahl(W.Ruf(pulsUnter.GetAttribute, pulsUnter, "sanaherz")) or 0
    end
    pulsUnter = k
    if not k then return false end
    -- Ohne _onenter gibt es nichts, das hätte laufen müssen.
    local schnipsel = W.Ruf(k.GetAttribute, k, "_onenter")
    if type(schnipsel) ~= "string" or schnipsel == "" then return false end
    local herz = W.Zahl(W.Ruf(k.GetAttribute, k, "sanaherz")) or 0
    if herz > (pulsStand[k] or 0) then return false end
    local jetzt = W.Zahl(W.Ruf(GetTime)) or 0
    if pulsGemeldet[k] and jetzt - pulsGemeldet[k] < PULS_SPERRE then return false end
    pulsGemeldet[k] = jetzt

    local v = {"-- " .. (W.Ruf(date, "%H:%M:%S") or "?")
        .. " KEIN ZUGRIFF: _onenter lief nicht (herz=" .. herz .. ")  " .. Lage()}
    for _, zeile in ipairs((Kette(k))) do v[#v + 1] = "   " .. zeile end
    v[#v + 1] = "   einheit=" .. Wert(W.Ruf(k.GetAttribute, k, "unit"))
        .. " sichtbar=" .. Wert(W.Ruf(k.IsVisible, k))
        .. " rahmen=" .. Wert(k.rahmen)
    for _, zeile in ipairs(Anker(k)) do v[#v + 1] = zeile end
    local schlecht = 0
    for knopf in pairs(alleKnoepfe) do
        local _, a = R.RiegelZeile(knopf)
        if a then schlecht = schlecht + 1 end
    end
    v[#v + 1] = "   auffaellige Knoepfe insgesamt: " .. schlecht
    R.RiegelMerken(v)
    return true
end

local riegelLauscher = CreateFrame("Frame")
do
    local seit = 0
    W.Gelingt(riegelLauscher.SetScript, riegelLauscher, "OnUpdate", function(_, vergangen)
        seit = seit + (W.Zahl(vergangen) or 0)
        if seit < 0.5 then return end
        seit = 0
        pcall(R.RiegelPuls)
    end)
end
for _, e in ipairs({"ADDON_ACTION_FORBIDDEN", "ADDON_ACTION_BLOCKED"}) do
    W.Gelingt(riegelLauscher.RegisterEvent, riegelLauscher, e)
end
riegelLauscher:SetScript("OnEvent", function(_, ereignis, addon, funktion)
    pcall(R.RiegelVorfall, ereignis, addon, funktion)
end)
