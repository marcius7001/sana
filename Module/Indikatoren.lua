--[[
Indikatoren: der Anschluss der Vorlage an den Knopf.

Rahmen/Indikator.lua kann einen einzelnen Indikator bauen, stellen,
füllen und lösen. Kern/Vorlage.lua weiß, WELCHE Indikatoren eine Art
von Knopf tragen soll. Diese Datei bringt beides zusammen und sonst
nichts.

Drei Dinge entscheidet sie:

1. WANN AUFGEBAUT WIRD. Alles, was hier an einem Knopf geschieht --
   Rahmen verstecken, Punkte setzen, Größen setzen --, ist auf einem
   geschützten Knopf im Kampf gesperrt. Gesperrt heißt nicht "wirft",
   sondern "geschieht nicht": ein pcall sieht davon nichts. Darum geht
   jeder Aufbau durch S.kern.kampf.Aufschieben, und zwar als EIN Block
   je Knopf -- nicht Punkt für Punkt.

2. WAS NEU GEFUELLT WIRD. "was" sagt, was sich geändert hat. Bei
   "leben" werden nur die Indikatoren mit Quelle "leben" angefasst. Ein
   Knopf mit acht Indikatoren, von denen einer am Leben hängt, soll bei
   UNIT_HEALTH nicht achtmal etwas setzen.

3. WELCHE LAUSCHER UEBERHAUPT ANGEMELDET WERDEN. UNIT_HEALTH feuert für
   jede Charakter in Sichtweite -- in einer Stadt Hunderte je Sekunde. Ein
   Lauscher, hinter dem kein einziger Indikator steht, ist reine
   Rechenzeit. Darum wird je Quelle gezählt und beim Vorlagenwechsel neu
   entschieden.

Der Hörer auf Vorlagenänderungen sitzt ebenfalls hier, nicht in der
Vorlage: V.Geaendert meldet nur, DASS sich etwas geändert hat. Was
daraus folgt -- Knöpfe neu aufbauen, Lauscher neu stellen --, ist Sache
dieses Moduls.
]]
local _, S = ...
local M = {}
S.module.indikatoren = M

local K = S.rahmen.knopf
local I = S.rahmen.indikator
local W = S.kern.werte
local Kampf = S.kern.kampf

-- Die Vorlage wird erst bei Bedarf geholt, nicht beim Laden: dann ist
-- diese Datei von der Ladereihenfolge unabhängig und läuft auch, wenn
-- Kern/Vorlage.lua fehlt.
local function Vorlage()
    return S.kern.vorlage
end

-- Welche Vorlage gilt für diesen Knopf? Seit 0.9.4 ist das sein
-- RAHMEN -- die Vorlagen liegen je Rahmen. Der Rückfall nennt darum
-- knopf.rahmen und nicht mehr knopf.art: das Feld gibt es nicht mehr.
local function ArtVon(knopf)
    local V = Vorlage()
    if V and type(V.ArtVon) == "function" then
        local art = W.Ruf(V.ArtVon, knopf)
        if type(art) == "string" then return art end
    end
    return knopf.rahmen or "gruppe"
end

local function Arten()
    local V = Vorlage()
    if V and type(V.ARTEN) == "table" and #V.ARTEN > 0 then return V.ARTEN end
    return {"spieler", "ziel", "zielziel", "fokus", "begleiter", "gruppe",
            "gruppenziel", "gruppenbegleiter", "gruppentanks", "boss"}
end

-- Liefert die Liste der Einträge einer Vorlage, oder nil. Die Vorlage
-- sagt zu, immer eine lückenlose Tabelle zu liefern -- geprüft wird es
-- trotzdem, denn die Datei kann fehlen.
local function Eintraege(art)
    local V = Vorlage()
    if not V or type(V.Indikatoren) ~= "function" then return nil end
    local liste = W.Ruf(V.Indikatoren, art)
    if type(liste) ~= "table" then return nil end
    return liste
end

-------------------------------------------------
-- Aufbauen und abbauen
--
-- knopf.teile.indikatoren ist eine Liste von {teil, eintrag}. Eine
-- Liste und keine Karte nach Kennung: durchlaufen wird sie bei jedem
-- Auffrischen, nachgeschlagen so gut wie nie.
-------------------------------------------------
local function Abbauen(knopf)
    local satz = knopf.teile.indikatoren
    if not satz then return end
    for i = 1, #satz do
        local stueck = satz[i]
        if stueck and stueck.teil then I.Loesen(stueck.teil) end
    end
    wipe(satz)
end

local function Aufbauen(knopf)
    local satz = knopf.teile.indikatoren
    if not satz then
        satz = {}
        knopf.teile.indikatoren = satz
    end
    Abbauen(knopf)

    local liste = Eintraege(ArtVon(knopf))
    if not liste then return end
    local charakter = knopf.zustand.charakter

    -- Nicht ipairs: die Vorlage sagt lückenlos zu, aber SanaDB kann
    -- nach einem Absturz ein Loch enthalten, und ipairs bricht am ersten
    -- nil ab -- alles danach wäre still verschwunden.
    for i = 1, #liste do
        local eintrag = liste[i]
        -- EINE ART GEHOERT NICHT HIERHER: "auren". Am echten Knopf ist
        -- ein Aurenindikator ein AuraContainer, und den baut
        -- Module/Auren.lua -- diese Datei baute sonst daneben das
        -- Abbild aus der Designer-Vorschau, und der Knopf zeigte beides.
        -- Gefragt wird Rahmen/Indikator.lua und nicht eine Liste hier:
        -- zwei Listen liefen auseinander.
        if type(eintrag) == "table" and eintrag.an ~= false
            and not (type(I.NurVorschau) == "function"
                     and I.NurVorschau(eintrag.art)) then
            -- "an" ist eine Nutzereinstellung und nie geheim. Ein
            -- Wahrheitstest darauf ist also erlaubt -- anders als auf
            -- einem Spielwert, wo nur SetAlphaFromBoolean und
            -- Verwandte helfen.
            -- ZWEI SCHRITTE SEIT 0.56.0: die Ebene sagt, welches BAND
            -- (I.EbeneZu, die eine Stelle für Schlüssel -> Rahmen),
            -- der Listenplatz sagt, welche Stufe darin (I.EbeneFuer).
            -- Der Zwischenrahmen ist das, woran der Indikator dann
            -- wirklich hängt -- ohne ihn liegt alles einer Ebene auf
            -- derselben Rahmenebene, und dort ist die Zeichenfolge
            -- nicht festgelegt.
            --
            -- i UND #liste, nicht ein eigener Zähler: die Begründung
            -- steht bei I.EbeneFuer und ist eine Entscheidung des
            -- Nutzers -- der Designer zeigt ALLE Einträge, und ein
            -- Haken "aus" darf die Schichtung der anderen nicht
            -- verschieben.
            local band = I.EbeneZu(eintrag.ebene,
                knopf.flaeche, knopf.mitte, knopf.ueber)
            local eltern = I.Schicht(band, knopf,
                I.EbeneFuer(eintrag.ebene, i, #liste))
            local teil = I.Anlegen(eltern, eintrag)
            if teil then
                I.Stellen(teil, eintrag, knopf)
                -- Nur mit Charakter füllen. Ohne eine setzt I.Fuellen die
                -- festen Beispielwerte des Designers, und die haben auf
                -- einem echten Knopf nichts zu suchen. Ein Knopf ohne
                -- Charakter ist durch RegisterUnitWatch ohnehin versteckt.
                if charakter then
                    I.Fuellen(teil, eintrag, charakter, knopf.rahmen)
                end
                satz[#satz + 1] = {teil = teil, eintrag = eintrag}
            end
        end
    end
end

-------------------------------------------------
-- Die Schichtung der Arten, die ein MODUL baut (0.56.0)
--
-- Fünf der zehn Arten entstehen am echten Knopf nicht in
-- Rahmen/Indikator, sondern in einem eigenen Modul -- das ist genau,
-- was I.NurVorschau beantwortet. Aufbauen() überspringt sie oben; ihre
-- Rahmenebene muss hier trotzdem gesetzt werden, denn der ANLASS der
-- ganzen Runde war eine von ihnen:
--
--   "muss die Möglichkeit bestehen den Lebensbalken zum Beispiel
--    immer auf die unterste Schicht zu bringen"
--
-- WARUM NICHT IM MODUL SELBST. Die Module holen ihren Elternrahmen
-- über I.EbeneZu. Das ist die eine Stelle, die aus dem Schlüssel einen
-- Rahmen macht -- sie bekommt den SCHLUESSEL und nicht den Eintrag und
-- kann den Listenplatz also nicht kennen. Hier ist er bekannt, weil
-- hier die Liste durchlaufen wird.
--
-- WO EIN MODUL SEINEN TEIL ABLEGT: knopf.teile[<art>][<kennung>].
-- Dieselbe Form bei allen (Module/Lebensbalken.Satz,
-- Module/Ressourcenbalken.Satz, Module/Faehigkeitenbalken.Aufbauen).
-- Gefragt wird nach SetFrameLevel und nicht nach der Art: was dort
-- liegt, muss ein Rahmen sein, damit es eine Ebene tragen kann.
-- Module/Auren legt dort eine HUELLE ab (b.rahmen ist der Behälter)
-- und wird darum nicht getroffen -- Absicht, siehe unten.
--
-- IDEMPOTENT UND BILLIG: gesetzt wird nur, was nicht schon stimmt.
--
-- GERUFEN WIRD SIE AN GENAU EINER STELLE -- dem zweiten Modulhaken
-- weiter unten, der am ENDE der Modulliste steht. Sie stand bis zur
-- Gegenprobe auch am Ende von Aufbauen(); die Mutation "Schichtung
-- der Modularten weg" blieb damit STUMM, weil der Haken jeden
-- gemessenen Weg schon abdeckte. Ein zweiter Riegel vor demselben Tor
-- ist kein Schutz, sondern toter Code (Regel 13) -- und es war der
-- schwächere der beiden: in Aufbauen() gibt es die Rahmen der Module,
-- die hinter dieser Datei stehen, noch nicht.
-------------------------------------------------
local function ModulRahmen(knopf, art, kennung)
    if type(kennung) ~= "string" or kennung == "" then return nil end
    local satz = knopf.teile and knopf.teile[art]
    if type(satz) ~= "table" then return nil end
    local teil = satz[kennung]
    if type(teil) ~= "table" then return nil end
    if type(teil.SetFrameLevel) ~= "function" then return nil end
    return teil
end

-- DIE HEILVORSCHAU ZIEHT MIT, und sie muss es, weil sie ihre Ebene
-- nur EINMAL setzt: Module/Heilvorschau.Anlegen schreibt
-- b:SetFrameLevel(leben:GetFrameLevel() + 1) beim Bauen und nie
-- wieder. Wer danach den Lebensbalken im Designer verschiebt, hätte
-- vier Vorschaubalken auf der alten Ebene zurückgelassen -- je nach
-- Richtung unter dem Balken begraben oder über den Texten.
--
-- Die +1 ist hier ABGESCHRIEBEN, und das ist eine Schuld und keine
-- Lösung: sauber wäre, dass jenes Modul seine Ebene in Stellen()
-- setzt statt in Anlegen(). Steht so im Changelog.
local function HeilvorschauMitziehen(knopf, ebene)
    local eigener = knopf.teile and knopf.teile.heilvorschau
    if type(eigener) ~= "table" or type(eigener.lagen) ~= "table" then
        return 0
    end
    local n = 0
    for _, b in pairs(eigener.lagen) do
        if type(b) == "table" and type(b.SetFrameLevel) == "function" then
            if W.Gelingt(b.SetFrameLevel, b, ebene + 1) then n = n + 1 end
        end
    end
    return n
end

local function Schichten(knopf)
    local liste = Eintraege(ArtVon(knopf))
    if not liste then return 0 end
    local anzahl = #liste
    -- W.Zahl, weil GetFrameLevel laut Doku einen Geheimwert liefern
    -- kann (SecretReturnsForAspect = { Enum.SecretAspect.FrameLevel },
    -- SimpleFrameAPIDocumentation.lua:421-433) und ein Geheimwert vom
    -- Typ "number" ist.
    local eigen = W.Zahl(W.Ruf(knopf.GetFrameLevel, knopf)) or 1
    local gesetzt = 0

    for i = 1, anzahl do
        local eintrag = liste[i]
        if type(eintrag) == "table"
            and type(I.NurVorschau) == "function"
            and I.NurVorschau(eintrag.art)
        then
            local rahmen = ModulRahmen(knopf, eintrag.art, eintrag.kennung)
            if rahmen then
                local soll = eigen
                    + I.EbeneFuer(eintrag.ebene, i, anzahl)
                local ist = W.Zahl(W.Ruf(rahmen.GetFrameLevel, rahmen))
                if ist ~= soll then
                    -- W.Gelingt: SetFrameLevel trägt
                    -- IsProtectedFunction. Im Kampf auf einem Kind
                    -- eines geschützten Knopfes gesperrt -- darum
                    -- läuft diese Funktion nur aus einem
                    -- Kern/Kampf.Aufschieben-Block heraus.
                    if W.Gelingt(rahmen.SetFrameLevel, rahmen, soll) then
                        gesetzt = gesetzt + 1
                        if eintrag.art == "lebensbalken" then
                            HeilvorschauMitziehen(knopf, soll)
                        end
                    end
                end
            end
        end
    end
    return gesetzt
end

local function Schluessel(knopf)
    return "indikatoren:" .. tostring(knopf:GetName())
end

-- Der einzige Weg zum Neuaufbau. Abbauen versteckt Rahmen, Aufbauen
-- setzt Punkte -- im Kampf beides gesperrt.
local function Neu(knopf)
    return Kampf.Aufschieben(Schluessel(knopf), function()
        Aufbauen(knopf)
    end)
end
M.Neu = Neu

-------------------------------------------------
-- Stellen und füllen
-------------------------------------------------
local function Stellen(knopf)
    local satz = knopf.teile.indikatoren
    if not satz then return end
    local charakter = knopf.zustand.charakter
    for i = 1, #satz do
        local stueck = satz[i]
        if stueck and stueck.teil then
            I.Stellen(stueck.teil, stueck.eintrag, knopf)
            if charakter then
                I.Fuellen(stueck.teil, stueck.eintrag, charakter, knopf.rahmen)
            end
        end
    end
end

-- quelle = nil heißt "alle". Sonst nur die Indikatoren, deren Quelle
-- genau diese ist.
local function Fuellen(knopf, charakter, quelle)
    local satz = knopf.teile.indikatoren
    if not satz then return end
    if not charakter then return end
    for i = 1, #satz do
        local stueck = satz[i]
        if stueck and stueck.teil then
            local e = stueck.eintrag
            if quelle == nil or (type(e) == "table" and e.quelle == quelle) then
                I.Fuellen(stueck.teil, e, charakter, knopf.rahmen)
            end
        end
    end
end

-------------------------------------------------
-- Die beiden Haken für den Knopf
-------------------------------------------------
local function Anlegen(knopf)
    Neu(knopf)
end

local function Auffrischen(knopf, charakter, was)
    local satz = knopf.teile.indikatoren

    -- Im Kampf angelegter Knopf: der Aufbau steht noch in Kern/Kampf
    -- und wird danach nachgeholt. Hier nichts erzwingen.
    if not satz then
        Neu(knopf)
        return
    end

    if was == "indikatoren" then
        -- Die Vorlage hat sich geändert: ganz neu.
        Neu(knopf)
        return
    end

    if was == "groesse" then
        -- Der Knopf ist jetzt anders groß, die Anker sitzen also
        -- woanders. Geometrie, darum über Kern/Kampf.
        Kampf.Aufschieben(Schluessel(knopf) .. ":stellen", function()
            Stellen(knopf)
        end)
        return
    end

    if was == nil then
        -- Vollbild: alles neu füllen. Keine Geometrie -- die sitzt, und
        -- eine neue Charakter ändert sie nicht.
        --
        -- UND KEINE SCHICHTUNG: die macht der zweite Haken weiter
        -- unten, der am ENDE der Modulliste steht. Hier wäre sie ein
        -- zweiter Riegel vor demselben Tor (Regel 13) -- und der
        -- falsche, weil die Rahmen der Module, die hinter dieser Datei
        -- stehen, zu diesem Zeitpunkt noch nicht gestellt sind.
        Fuellen(knopf, charakter, nil)
        return
    end

    if was == "name" or was == "leben" or was == "kraft" then
        Fuellen(knopf, charakter, was)
        return
    end

    -- Eine von einem Modul angemeldete Quelle (etwa "aggro"). Die
    -- stehen nicht in EREIGNIS, sondern im Register von
    -- Rahmen/Indikator -- also dort fragen, nicht hier eine zweite
    -- Liste pflegen.
    if type(was) == "string" and I.quellen and I.quellen[was] then
        Fuellen(knopf, charakter, was)
        return
    end

    -- Jedes andere "was" (aussehen, auren, ...) betrifft uns nicht.
end

K.ModulAnmelden("indikatoren", Anlegen, Auffrischen)

-------------------------------------------------
-- DER ZWEITE MODULHAKEN: die Schichtung ganz zuletzt (0.56.0)
--
-- ANGEMELDET BEIM ANMELDEN UND NICHT BEIM LADEN, und das ist der ganze
-- Zweck. R.ModulAnmelden hängt hinten an, die Reihenfolge der Haken ist
-- also die Ladereihenfolge der TOC -- und diese Datei steht dort an
-- dritter Stelle. Module/Ressourcenbalken und
-- Module/Faehigkeitenbalken kommen DANACH und legen ihre Rahmen erst
-- an, nachdem Aufbauen() schon geschichtet hat; ein neu angelegter
-- Ressourcenbalken bliebe sonst bis zum nächsten /reload auf der Basis
-- seines Bandes liegen. Bei PLAYER_LOGIN sind alle Dateien geladen,
-- also ist dieser Haken der LETZTE und läuft nach jedem Modul, das
-- einen Rahmen angelegt haben könnte.
--
-- Das ist Regel 5 in ihrer teuren Form: eine Reihenfolgeabhängigkeit
-- behebt man nicht, indem man die TOC umsortiert -- das nächste Modul
-- stünde wieder falsch --, sondern indem der Haken sich selbst hinten
-- anstellt.
--
-- NUR auffrischen, kein anlegen und kein abschalten (Regel 18: wer
-- einen Haken annimmt und nicht ruft, baut toten Code). Beim ANLEGEN
-- wäre er nutzlos: dort hat kein Modul hinter dieser Datei seine
-- Rahmen schon gestellt, und gleich nach dem Zuweisen des Charakters
-- läuft R.Auffrischen(knopf) über alle Haken. Beim ABSCHALTEN gibt es
-- nichts zu schichten -- ein Knopf ohne Charakter ist versteckt.
--
-- Die drei "was"-Werte sind genau die, bei denen ein Modul seine
-- Rahmen neu anlegt oder stellt (Module/Lebensbalken.Anwenden und
-- Module/Ressourcenbalken.Anwenden rufen beide
-- K.AlleAuffrischen("indikatoren")). Bei "leben" oder "kraft" wird
-- nichts geschichtet: UNIT_HEALTH feuert für jede Einheit in
-- Sichtweite.
-------------------------------------------------
local schichtHaken = false

local function SchichtHakenAnmelden()
    if schichtHaken then return false end
    K.ModulAnmelden("indikatoren:schichten", nil, function(knopf, _, was)
        if was ~= nil and was ~= "groesse" and was ~= "indikatoren" then
            return
        end
        -- Eigener Schlüssel: der Aufbau-Block steht unter
        -- Schlüssel(knopf) und darf von einer Schichtung nicht
        -- verdrängt werden -- Kern/Kampf hält je Schlüssel EINEN
        -- Vormerker.
        Kampf.Aufschieben(Schluessel(knopf) .. ":schichten", function()
            Schichten(knopf)
        end)
    end)
    schichtHaken = true
    return true
end

-------------------------------------------------
-- Lauscher
--
-- Angemeldet wird nur, was gebraucht wird, und gefragt wird vorher, ob
-- der Client das Ereignis überhaupt kennt -- auf Forever fehlen
-- Ereignisse, die Midnight hat.
-------------------------------------------------
local lauscher = CreateFrame("Frame")
local angemeldet = {}

local EREIGNIS = {
    ["name"] = "UNIT_NAME_UPDATE",
    ["leben"] = "UNIT_HEALTH",
    ["kraft"] = "UNIT_POWER_UPDATE",
}

-- Rückrichtung, damit OnEvent aus dem Ereignis die Quellen bekommt.
--
-- EINE LISTE JE EREIGNIS UND NICHT EINE QUELLE, seit es die neun
-- Quellen aus Module/Zustand.lua gibt. Der Grund ist gemessen und
-- nicht vorsorglich: UNIT_FLAGS tragen "status" UND "kampf",
-- GROUP_ROSTER_UPDATE tragen "rolle", "anfuehrer" UND "zielzahl".
-- Solange hier EIN Name stand, gewann der, der zuletzt eingetragen
-- wurde -- und pairs ist ungeordnet, also hing es vom Zufall ab,
-- welche der beiden Anzeigen stehenblieb.
local QUELLEN_VON = {}

local function Rueckrichtung(ereignis, quelle)
    local l = QUELLEN_VON[ereignis]
    if type(l) ~= "table" then l = {} QUELLEN_VON[ereignis] = l end
    for i = 1, #l do if l[i] == quelle then return l end end
    l[#l + 1] = quelle
    return l
end

for quelle, ereignis in pairs(EREIGNIS) do Rueckrichtung(ereignis, quelle) end
M.QUELLEN_VON = QUELLEN_VON

-- Welche Quellen stehen in den Vorlagen -- über ALLE Arten, denn ein
-- Lauscher gilt für das ganze Addon.
local function QuellenZaehlen()
    local benutzt = {}
    local arten = Arten()
    for i = 1, #arten do
        local liste = Eintraege(arten[i])
        if liste then
            for j = 1, #liste do
                local e = liste[j]
                if type(e) == "table" and e.an ~= false
                    and type(e.quelle) == "string"
                then
                    benutzt[e.quelle] = (benutzt[e.quelle] or 0) + 1
                end
            end
        end
    end
    return benutzt
end
M.QuellenZaehlen = QuellenZaehlen

-- Alle Paare Quelle -> Ereignis: die fest verdrahteten und die, die
-- Module angemeldet haben. Eine angemeldete Quelle darf mehrere
-- Ereignisse mitbringen.
local function AllePaare()
    local paare = {}
    for quelle, ereignis in pairs(EREIGNIS) do
        paare[#paare + 1] = {quelle, ereignis}
    end
    if I.quellen then
        for quelle, b in pairs(I.quellen) do
            if type(b) == "table" and type(b.ereignisse) == "table" then
                for _, ereignis in ipairs(b.ereignisse) do
                    paare[#paare + 1] = {quelle, ereignis}
                    Rueckrichtung(ereignis, quelle)
                end
            end
        end
    end
    return paare
end
M.AllePaare = AllePaare

-- JE EREIGNIS GEFRAGT, NICHT JE PAAR, und das ist dieselbe Behebung
-- wie bei QUELLEN_VON: zwei Quellen dürfen dasselbe Ereignis brauchen.
-- Solange hier Paar für Paar entschieden wurde, hat ein Paar, dessen
-- Quelle gerade unbenutzt ist, das Ereignis wieder abgemeldet -- und
-- damit der anderen Quelle den Lauscher unter den Füssen weggezogen.
-- Welche der beiden zuletzt kam, entschied pairs, also der Zufall.
local function LauscherStellen()
    local benutzt = QuellenZaehlen()
    local kann = S.kern.kann

    local noetig = {}
    for _, paar in ipairs(AllePaare()) do
        local quelle, ereignis = paar[1], paar[2]
        if (benutzt[quelle] or 0) > 0 then noetig[ereignis] = true end
        if noetig[ereignis] == nil then noetig[ereignis] = false end
    end

    for ereignis, gebraucht in pairs(noetig) do
        if gebraucht and not angemeldet[ereignis] then
            local gilt = true
            if kann and type(kann.EreignisGilt) == "function" then
                gilt = kann.EreignisGilt(ereignis) and true or false
            end
            if gilt then
                lauscher:RegisterEvent(ereignis)
                angemeldet[ereignis] = true
            end
        elseif not gebraucht and angemeldet[ereignis] then
            lauscher:UnregisterEvent(ereignis)
            angemeldet[ereignis] = nil
        end
    end
    return benutzt
end
M.LauscherStellen = LauscherStellen

-------------------------------------------------
-- Hörer auf die Vorlage
-------------------------------------------------
local horcht = false

local function Vorlagenwechsel(art)
    LauscherStellen()
    -- Gezielt: nur die Knöpfe der betroffenen Art. K.AlleAuffrischen
    -- wäre einfacher, würde aber bei einer Änderung an der
    -- Einzelrahmenvorlage auch jeden Gruppenknopf neu aufbauen.
    for knopf in pairs(K.alle) do
        if ArtVon(knopf) == art then Neu(knopf) end
    end
end

local function HorchenAnmelden()
    if horcht then return true end
    local V = Vorlage()
    if not V or type(V.Horchen) ~= "function" then return false end
    if not W.Gelingt(V.Horchen, Vorlagenwechsel) then return false end
    horcht = true
    return true
end

-- Beim Laden versuchen (dann steht die Ladereihenfolge der TOC) und bei
-- PLAYER_LOGIN noch einmal (dann ist SanaDB da).
HorchenAnmelden()

lauscher:RegisterEvent("PLAYER_LOGIN")
local function Getrennt(fn, ...)
    local Kampf = S.kern.kampf
    if type(Kampf) == "table" and type(Kampf.Getrennt) == "function" then
        return Kampf.Getrennt(fn, ...)
    end
    return (pcall(fn, ...))
end
lauscher:SetScript("OnEvent", function(_, ereignis, charakter)
    if ereignis == "PLAYER_LOGIN" then
        HorchenAnmelden()
        -- HIER und nicht beim Laden: die Begründung steht bei
        -- SchichtHakenAnmelden. Vor PLAYER_LOGIN gibt es keinen Knopf,
        -- es geht also kein Auffrischen verloren.
        SchichtHakenAnmelden()
        LauscherStellen()
        return
    end

    -- Der Charaktertoken kommt aus einer Ereignisnutzlast. Ob er geheim
    -- sein kann, ist nicht belegt -- und ein Geheimwert als
    -- Tabellenschlüssel wirft, auch im Verzeichnis.
    if not W.Lesbar(charakter) then return end

    local quellen = QUELLEN_VON[ereignis]
    if type(quellen) ~= "table" then return end

    -- EIN EREIGNIS OHNE CHARAKTERTOKEN betrifft jeden Knopf, und das
    -- ist der Normalfall bei sieben der neun neuen Quellen:
    -- GROUP_ROSTER_UPDATE, PARTY_LEADER_CHANGED, READY_CHECK,
    -- READY_CHECK_CONFIRM, READY_CHECK_FINISHED, RAID_TARGET_UPDATE
    -- und PLAYER_REGEN_* tragen gar keine Nutzlast. Bis hierher endete
    -- so ein Ereignis in K.AlleZuEinheit(nil) -- einer leeren Liste --,
    -- und es geschah schlicht nichts.
    --
    -- UND EINE QUELLE DARF ES AUCH MIT TOKEN VERLANGEN: "alle" sagt
    -- das. UNIT_TARGET trägt den Token dessen, der SEIN Ziel gewechselt
    -- hat; geändert hat sich aber die Zahl an dem, der angezielt wird.
    local kennToken = type(charakter) == "string" and charakter ~= ""

    for i = 1, #quellen do
        -- EINMAL JE EREIGNIS, nicht je Knopf: eine Quelle, die über
        -- die ganze Gruppe rechnet, soll das nicht vierzigmal tun.
        if type(I.QuelleVorher) == "function" then
            local vorher = I.QuelleVorher(quellen[i])
            if vorher then W.Gelingt(vorher) end
        end
    end

    -- JEDER Knopf dieses Charakters: in einer Gruppe zeigen der
    -- Gruppenrahmen und der Spielerrahmen denselben Token "player"
    -- (Begründung in Rahmen/Knopf.lua).
    --
    -- Nur die eigenen Indikatoren, nicht K.Auffrischen: diese
    -- Ereignisse feuern für jede Charakter in Sichtweite, und
    -- Lebensbalken und Namenstext haben ihre eigenen Lauscher. Jedes
    -- Modul noch einmal durchzulaufen wäre doppelte Arbeit. Darum hier
    -- die Liste selbst und nicht K.EinheitAuffrischen.
    --
    -- JE QUELLE ENTSCHIEDEN, SEIT 0.168.2, und nicht je Ereignis. Bis
    -- dahin reichte EINE Quelle mit "alle", und jede andere Quelle
    -- desselben Ereignisses ging mit an jeden Knopf: seit der
    -- Prozentanzeige (0.162.0) füllte jedes Bedrohungsereignis den
    -- Aggrorahmen an allen vierzig Knöpfen statt an einem -- auch bei
    -- dem, der die Prozentanzeige gar nicht benutzt. Gefunden in der
    -- Revision, nicht im Spiel.
    local liste = nil
    for j = 1, #quellen do
        local quelle = quellen[j]
        local jeden = not kennToken
        if not jeden and type(I.QuelleAlle) == "function" then
            jeden = I.QuelleAlle(quelle, ereignis)
        end
        if jeden then
            -- JEDER KNOPF FUER SICH (0.168.6, Revision Fund 4.5): warf
            -- das Füllen an einem, blieben alle dahinter stehen.
            for knopf in pairs(K.alle) do
                Getrennt(Auffrischen, knopf, knopf.zustand.charakter, quelle)
            end
        else
            liste = liste or K.AlleZuEinheit(charakter)
            for i = 1, #liste do
                local knopf = liste[i]
                Getrennt(Auffrischen, knopf, knopf.zustand.charakter, quelle)
            end
        end
    end
end)

-------------------------------------------------
-- Bericht: /sana indikatoren
-------------------------------------------------
function M.Bericht()
    local z = {}
    local V = Vorlage()
    if not V then
        z[#z + 1] = "Vorlagensystem: nicht geladen"
        return z
    end
    z[#z + 1] = "Vorlagensystem: geladen"

    local arten = Arten()
    for i = 1, #arten do
        local art = arten[i]
        local liste = Eintraege(art)
        if not liste then
            z[#z + 1] = art .. ": keine Vorlage"
        else
            local an, aus = 0, 0
            local quellen = {}
            for j = 1, #liste do
                local e = liste[j]
                if type(e) == "table" then
                    if e.an == false then
                        aus = aus + 1
                    else
                        an = an + 1
                        local q = type(e.quelle) == "string" and e.quelle or "?"
                        quellen[q] = (quellen[q] or 0) + 1
                    end
                end
            end
            local teile = {}
            for q, n in pairs(quellen) do teile[#teile + 1] = q .. " x" .. n end
            table.sort(teile)
            z[#z + 1] = art .. ": " .. an .. " an, " .. aus .. " aus"
            z[#z + 1] = "  Quellen: "
                .. (#teile > 0 and table.concat(teile, ", ") or "keine")
        end
    end

    -- DIE SCHICHTUNG, damit im Spiel nachzulesen ist, was die Liste
    -- bedeutet. Gerechnet wird nichts -- die Zahlen kommen aus
    -- Rahmen/Indikator, damit hier keine zweite Reihe steht.
    local bander = {}
    for _, e in ipairs(I.EBENEN) do
        bander[#bander + 1] = e .. " " .. tostring(I.EbeneBasis(e))
    end
    z[#z + 1] = "Ebenen: " .. table.concat(bander, ", ")
        .. " (Stufe " .. tostring(I.STUFE)
        .. ", " .. tostring(I.PLAETZE) .. " Plätze je Ebene)"
    z[#z + 1] = "  Oben in der Liste liegt vorn."

    local liste = {}
    for ereignis in pairs(angemeldet) do liste[#liste + 1] = ereignis end
    table.sort(liste)
    z[#z + 1] = "Lauscher: " .. (#liste > 0 and table.concat(liste, ", ") or "keine")
    z[#z + 1] = "Hörer auf Vorlagenaenderung: "
        .. (horcht and "angemeldet" or "nicht angemeldet")

    local mit, offen = 0, 0
    for knopf in pairs(K.alle) do
        local satz = knopf.teile.indikatoren
        if satz and #satz > 0 then mit = mit + 1 end
        if Kampf.offen[Schluessel(knopf)] then offen = offen + 1 end
    end
    z[#z + 1] = "Knöpfe mit Indikatoren: " .. mit
    z[#z + 1] = "Aufbau noch vorgemerkt (Kampf): " .. offen
    return z
end
