--[[
Gruppenrahmen: welche Charaktere es gibt und wo ihre Knöpfe stehen.

Kein SecureGroupHeader. Der Kopf kann zwar im Kampf umsortieren, dafür
braucht er eine initialConfigFunction -- also einen sicheren Schnipsel.
Auf der Forever-Beta wurde gemeldet, dass loadstring_untainted fehlt und
Schnipsel deshalb brechen. Statt uns darauf zu verlassen, legen wir die
Knöpfe selbst an und weisen ihnen außerhalb des Kampfes Charaktere zu.
Was im Kampf anfällt, merkt Knopf.lua vor und holt es danach nach.

Der Preis: während eines Kampfes wird nicht umsortiert. Dafür kommen
wir ohne eine einzige Zeile im geschützten Lua aus.

Das gilt seit 0.19.0 auch für die Sortierung nach Rollen: wechselt im
Kampf jemand die Rolle, bleibt die Gruppe stehen, wie sie steht, und
ordnet sich bei PLAYER_REGEN_ENABLED neu. Das ist SANAS ENTWURF und
kein Fehler -- K.Charakter setzt Attribute, und SetAttribute ist auf
einem geschützten Rahmen im Kampf verboten. Pruefung/rollen_dry.lua
hält es als Behauptung fest, damit niemand es später für einen Fehler
nimmt und einen sicheren Schnipsel dagegen baut.
]]
local _, S = ...
local G = {}
S.rahmen.gruppe = G

local K = S.rahmen.knopf
local P = S.kern.pixel
local Sp = S.kern.speicher
local V = S.kern.verschieben
local Kampf = S.kern.kampf
local W = S.kern.werte

local halter, knoepfe = nil, {}
G.knoepfe = knoepfe

-- Die Anordnung steht in SanaDB; die Vorgaben dort sind die einzige
-- Stelle, an der Zahlen wie 100x40 stehen.
local function Einstellung()
    return Sp.Teil("gruppe")
end
G.Einstellung = Einstellung

-- Die Knopfmasse kommen aus der VORLAGE, die Anordnung aus der
-- Einstellung. Die Trennung ist beabsichtigt: wie groß ein Knopf ist,
-- gehört zu seinem Aussehen und wird im Designer gelegt; wie viele
-- nebeneinander stehen, gehört zur Gruppe und nicht zu einem Knopf.
--
-- Nur EINE Quelle je Zahl. Lagen Maße auch in SanaDB["gruppe"],
-- gewänne beim nächsten Umbau still die falsche.
local MASS_RUECKFALL = {breite = 100, hoehe = 40}

local function Masse()
    local Vorl = S.kern.vorlage
    local v = Vorl and Vorl.Holen("gruppe")
    if v and type(v.breite) == "number" and type(v.hoehe) == "number" then
        return v.breite, v.hoehe
    end
    return MASS_RUECKFALL.breite, MASS_RUECKFALL.hoehe
end
G.Masse = Masse

-------------------------------------------------
-- NACH ROLLEN SORTIEREN, SEIT 0.19.0
--
-- Verlangt war: die Gruppe nach Rollen ordnen, mit auswählbarer
-- Reihenfolge (Tank/Heiler/Schaden, Tank/Schaden/Heiler ...), im
-- Schlachtzug UND in der Gruppe -- im Fuenfer steht der Spieler dann
-- nicht mehr zwangsläufig vorn. MAINTANK und MAINASSIST ausdrücklich
-- nicht.
--
-- DIE ROLLE IST FUER GRUPPENMITGLIEDER NICHT GEHEIM, und das ist
-- belegt, nicht angenommen. UnitGroupRolesAssigned trägt
-- SecretWhenUnitIdentityRestricted (UnitDocumentation.lua:1317-1332),
-- und dieses Prädikat ist in SecretPredicatesDocumentation.lua:125-128
-- woertlich beschrieben: "Guarded APIs and events produce secret
-- values when the unit isn't player-controlled OR IN THE PARTY/RAID."
-- Für "raid7" und "party3" kommt also ein echter Wert. W.Lesbar steht
-- trotzdem davor -- siehe unten.
--
-- WARUM NICHT CRFSort_Role. Blizzards eigener Weg steht in
-- Blizzard_CompactRaidFrames/Blizzard_CompactRaidFrameContainer
-- .lua:512-533 (forever; retail :458-479 -- derselbe Text, andere
-- Zeile) und zeichengleich ein zweites Mal in
-- Blizzard_CompactRaidFrames/Classic/Blizzard_CompactRaidFrameManager
-- .lua:520-540 (forever; retail :520). Eine Wertung
-- {MAINTANK=1, MAINASSIST=2, TANK=3, HEALER=4, DAMAGER=5, NONE=6},
-- dann "value1 < value2" als Vergleichsfunktion, Rückfall
-- CRFSort_Alphabetical. Für ein Addon ist das KEIN Vorbild, aus zwei
-- Gründen:
--
--   * roleValues[role1] benutzt die Rolle als TABELLENSCHLUESSEL.
--     Blizzards Code ist untainted und darf das; ein Addon nicht --
--     ein Geheimwert als Schlüssel wirft. In Sana steht darum
--     W.Lesbar davor, und erst DANACH wird nachgeschlagen.
--   * Eine Vergleichsfunktion braucht table.sort, und table.sort IST
--     IN LUA NICHT STABIL. Der Nutzer will innerhalb derselben Rolle
--     die GRUPPENREIHENFOLGE behalten (raid1 vor raid2), nicht
--     alphabetisch -- Blizzard fängt genau das mit
--     CRFSort_Alphabetical ab, weil es ohne einen Zweitschluessel
--     keine verlaessliche Reihenfolge gäbe.
--
-- DARUM EIMER-SORTIERUNG: ein Eimer je Rolle in der gewählten Folge,
-- die Liste EINMAL durchlaufen, jeden Charakter hinten in seinen Eimer
-- hängen, am Ende die Eimer aneinanderhaengen. Das ist O(n), braucht
-- keine Vergleichsfunktion und ist stabil, weil "hinten anhängen" die
-- Ankunftsreihenfolge ist -- und die Ankunftsreihenfolge IST die
-- Gruppenreihenfolge. Es gibt hier keine Sortierung, die man
-- destabilisieren könnte.
--
-- ES GIBT KEINE FREIGEGEBENE SORTIER-SCHNITTSTELLE. Alle
-- CreateSecureDelegate-Stellen im Quellbaum geben nur
-- GetUnitRoleIconDisplayInfo, UpdateUnitFrameRoleIcon und die PvP- und
-- Arena-Geschwister her -- nichts für Sortierung. Wer danach sucht,
-- sucht umsonst; das steht hier, damit der nächste nicht danach
-- sucht.
-------------------------------------------------
-- Die drei Rollen, als ASCII-Zeichenketten genau so, wie
-- UnitGroupRolesAssigned sie liefert (Blizzards eigene Wertung in
-- Blizzard_CompactRaidFrameContainer.lua:512, forever). Das ist zugleich die
-- VORGABEFOLGE: was in einer gespeicherten Folge fehlt, wird in
-- dieser Reihenfolge angehängt.
local ROLLEN = {"TANK", "HEALER", "DAMAGER"}
G.ROLLEN = ROLLEN

-- Platz in der Vorgabefolge. Eine Karte und keine Kette von
-- Vergleichen -- und sie wird NUR mit Werten befragt, die aus SanaDB
-- kommen, nie mit einem Wert aus der Spiel-API. Für den Wert aus der
-- API gibt es die Karte "platz" in NachRollen, und davor steht
-- W.Lesbar.
local IST_ROLLE = {}
for i = 1, #ROLLEN do IST_ROLLE[ROLLEN[i]] = i end

local SCHL_AN = "nachRollen"
local SCHL_FOLGE = "rollenFolge"
G.SCHL_AN = SCHL_AN
G.SCHL_FOLGE = SCHL_FOLGE

-------------------------------------------------
-- Eine gespeicherte Folge HEILEN
--
-- Gebraucht, weil in SanaDB nach einem Absturz, einem /run oder einer
-- älteren Fassung alles stehen kann -- und weil Sp.Auffuellen auf
-- einer LISTE nicht hilft, sondern schadet: auf {"HEALER"} legt es
-- Platz 2 und 3 der Vorgabe und macht {"HEALER","HEALER","DAMAGER"}
-- daraus. TANK fehlt dann, HEALER steht zweimal -- und jeder Tank
-- fiele aus der Sortierung heraus, was im Spiel aussieht wie eine
-- halb sortierte Gruppe.
--
-- Geheilt wird IN DER TABELLE SELBST und nicht in eine Kopie: so gibt
-- es eine Wahrheit, und der nächste Start liest schon die heile
-- Folge. Dasselbe tut Sp.Rahmenteil mit seinem Auffüllen bei jedem
-- Aufruf.
--
-- Was geheilt wird:
--   * fremde Einträge ("MAINTANK", eine Zahl, eine Tabelle) fallen weg
--   * doppelte Einträge: der erste gilt, der zweite fliegt
--   * fehlende Einträge werden in der Vorgabefolge angehängt
--   * Löcher fallen weg, weil über die PLAETZE 1..3 gelaufen wird
--     und nicht mit ipairs -- ipairs bricht am ersten Loch ab
--   * überzählige Schlüssel werden gelöscht: eine heile Folge hat
--     genau drei Plätze. Ein Eintrag jenseits von Platz drei kann in
--     einer heilen Folge nicht vorkommen; eine von Hand verdorbene
--     Folge verliert ihn, und die Vorgabefolge ergänzt, was fehlt.
-------------------------------------------------
local function Heilen(liste)
    local heil, da = {}, {}
    for i = 1, #ROLLEN do
        local r = liste[i]
        if type(r) == "string" and IST_ROLLE[r] and not da[r] then
            da[r] = true
            heil[#heil + 1] = r
        end
    end
    for i = 1, #ROLLEN do
        local r = ROLLEN[i]
        if not da[r] then heil[#heil + 1] = r end
    end

    local geaendert = false
    for i = 1, #ROLLEN do
        if liste[i] ~= heil[i] then geaendert = true end
        liste[i] = heil[i]
    end

    -- Alles ausser den drei Plätzen weg. Erst die Schlüssel
    -- sammeln, dann löschen: in pairs während des Laufs einen
    -- ANDEREN Schlüssel anzulegen ist in Lua nicht erlaubt, und
    -- gesammelt kostet es hier nichts.
    local weg
    for schluessel in pairs(liste) do
        if type(schluessel) ~= "number" or schluessel < 1
            or schluessel > #ROLLEN or schluessel % 1 ~= 0
        then
            weg = weg or {}
            weg[#weg + 1] = schluessel
        end
    end
    if weg then
        for i = 1, #weg do liste[weg[i]] = nil end
        geaendert = true
    end
    return geaendert
end
G.Heilen = Heilen

-- Die geheilte Folge. DER EINZIGE WEG an die Reihenfolge -- die
-- Oberfläche liest sie hier und nicht aus SanaDB, sonst gibt es zwei
-- Wahrheiten darüber, was eine heile Folge ist.
function G.Rollenfolge()
    local e = Einstellung()
    if type(e) ~= "table" then return {ROLLEN[1], ROLLEN[2], ROLLEN[3]} end
    local liste = e[SCHL_FOLGE]
    if type(liste) ~= "table" then
        liste = {}
        e[SCHL_FOLGE] = liste
    end
    Heilen(liste)
    return liste
end

-- Ist die Sortierung an? Eine Nutzereinstellung und nie geheim, der
-- Wahrheitstest ist also unbedenklich.
function G.RollenAn()
    local e = Einstellung()
    return type(e) == "table" and e[SCHL_AN] == true
end

-- Den Haken stellen. BEIM ABSCHALTEN false, NIE nil (Regel 9).
--
-- G.Aufbauen UND NICHT G.Auslegen: die Sortierung ändert die
-- ZUWEISUNG (Knopf i bekommt einen anderen Charakter), nicht die
-- Auslegung (wo Knopf i steht). Ein Auslegen allein setzte nur die
-- Anker neu, und die Reihenfolge blieb die alte.
-- Titelleisten an oder aus (0.112.0). Über G.Aufbauen wie die
-- Rollen: der Schalter ändert die ZUWEISUNG, nicht nur die Lage.
function G.TitelStellen(an)
    local e = Einstellung()
    if type(e) ~= "table" then return false end
    e["titel"] = an and true or false
    G.Aufbauen()
    return true
end

function G.RollenStellen(an)
    local e = Einstellung()
    if type(e) ~= "table" then return false end
    e[SCHL_AN] = an and true or false
    G.Aufbauen()
    return true
end

-- Eine neue Folge setzen. Geprüft und geheilt, damit auch ein
-- Aufrufer von außen (/run, ein zweites Addon) die Folge nicht
-- verderben kann.
function G.FolgeStellen(liste)
    if type(liste) ~= "table" then return false end
    local e = Einstellung()
    if type(e) ~= "table" then return false end
    local neu = {}
    for i = 1, #ROLLEN do neu[i] = liste[i] end
    Heilen(neu)
    e[SCHL_FOLGE] = neu
    G.Aufbauen()
    return true
end

-------------------------------------------------
-- Die Eimer-Sortierung
--
-- ALLES ODER NICHTS BEI EINEM UNLESBAREN WERT. Belegt kommt er bei
-- Gruppenmitgliedern nicht vor (siehe oben), W.Lesbar steht trotzdem
-- davor -- und ist EIN Wert unlesbar, wird GAR NICHT sortiert und die
-- Gruppenreihenfolge bleibt unverändert. Eine halb sortierte Liste
-- ist schlimmer als eine unsortierte: sie sieht aus wie eine
-- Sortierung, die den einen Charakter an die falsche Stelle setzt, und
-- der Nutzer sucht den Fehler bei sich. Dieselbe Hausregel wie beim
-- Zielzaehler in Module/Zustand.lua.
--
-- Zurueckgegeben wird dann die EINGANGSLISTE selbst, unberuehrt: die
-- Eimer werden in eine NEUE Liste geschuettet, die alte wird nie
-- angefasst.
--
-- KEINE ROLLE (NONE) KOMMT IN EINEN VIERTEN EIMER AM ENDE, in
-- Gruppenreihenfolge. Begründung: "keine Rolle" ist keine Rolle, die
-- man in eine Reihenfolge bringt -- sie in den Schaden-Eimer zu
-- werfen wäre eine Behauptung über den Charakter, und sie vorn
-- einzusortieren hiesse, dass ein Mitglied ohne Zuweisung vor dem
-- Tank steht. Hinten ist die einzige Stelle, die nichts behauptet.
-- Blizzard wertet NONE ebenso als letzten (roleValues.NONE = 6,
-- Blizzard_CompactRaidFrameContainer.lua:512, forever). In diesen Eimer fallen
-- auch die Fälle, in denen die API gar nichts liefert: ein Client
-- ohne UnitGroupRolesAssigned, oder ein Aufruf, der wirft -- W.Ruf
-- gibt dann nil, nil ist lesbar, und nil ist keine der drei Rollen.
-- Liefert gar nichts eine Rolle, ist das Ergebnis Zeichen für
-- Zeichen die Eingangsliste; es braucht dafür keinen eigenen Zweig.
-------------------------------------------------
-- OHNE DEN SCHALTER DER GRUPPE (0.144.0): die eigenen Fenster haben
-- ihren eigenen Haken und sortieren in DERSELBEN Reihenfolge der
-- Rollen (G.Rollenfolge, eingestellt auf der Lasche "Gruppe").
local function RollenSortiert(liste)
    local folge = G.Rollenfolge()
    local eimer, platz = {}, {}
    for i = 1, #folge do
        eimer[i] = {}
        platz[folge[i]] = i
    end
    local ohne = {}

    for i = 1, #liste do
        local charakter = liste[i]
        local rolle = W.Ruf(UnitGroupRolesAssigned, charakter)
        if not W.Lesbar(rolle) then return liste end
        -- Erst HIER nachschlagen -- nach W.Lesbar. type() ist auf
        -- einem Geheimwert erlaubt, ein Tabellenzugriff nicht.
        local nr = (type(rolle) == "string") and platz[rolle] or nil
        local korb = nr and eimer[nr] or ohne
        korb[#korb + 1] = charakter
    end

    local neu = {}
    for i = 1, #eimer do
        local korb = eimer[i]
        for j = 1, #korb do neu[#neu + 1] = korb[j] end
    end
    for j = 1, #ohne do neu[#neu + 1] = ohne[j] end
    return neu
end
G.RollenSortiert = RollenSortiert

local function NachRollen(liste)
    if not G.RollenAn() then return liste end
    return RollenSortiert(liste)
end
G.NachRollen = NachRollen

-------------------------------------------------
-- Die Vorschau (0.33.0)
--
-- "wie sieht eine 5er, 10, 15, 20, 25, 30, 35, 40 Gruppe aus" -- und
-- zwar ohne vierzig Leute zusammenzutrommeln.
--
-- SIE HAENGT AN GENAU EINER STELLE, naemlich hier an G.Charaktere().
-- Das ist die eine Stelle, an der die Liste entsteht; alles andere --
-- Anordnung, Module, Reichweite, Auren, Indikatoren -- hängt daran.
-- Eine Vorschau, die eigene Knöpfe baut (so macht es das Vorbild in
-- dort mit previewButton), wäre eine ZWEITE
-- Stelle, die weiß, wie ein Gruppenknopf aussieht -- und damit die
-- Sorte Fehler, gegen die Regel 1 steht.
--
-- AUFGEFUELLT WIRD MIT "player" UND NICHT MIT "raid7".
--
-- Das ist der Kern und der einzige Trick dabei: raid7 gibt es ausser
-- im Schlachtzug NICHT. Ein Knopf darauf trägt RegisterUnitWatch,
-- und der versteckt ihn -- man sähe vierzig unsichtbare Knöpfe.
-- "player" dagegen gibt es immer: jeder Modul liefert echte Werte,
-- der Knopf ist wirklich sichtbar, und was man sieht, ist genau das
-- Bild, das später im Schlachtzug steht. Die echten Mitglieder
-- stehen vorn und bleiben sie selbst; aufgefüllt wird nur der Rest.
--
-- SIE WIRD NICHT GESPEICHERT. Eine Vorschau ist ein Zustand und keine
-- Einstellung -- dasselbe wie beim Verschiebegriff (V.offen). Wer sich
-- neu anmeldet, soll seine Gruppe sehen und nicht vierzig Kopien von
-- sich selbst, die er erst wieder abschalten muss.
-------------------------------------------------
G.VORSCHAU_STUFEN = {5, 10, 15, 20, 25, 30, 35, 40}
local vorschau = 0
-- Wie viele der Charaktere ECHT sind -- alles dahinter ist Auffüllung.
-- Gemerkt in G.Charaktere, der einen Stelle, an der die Liste entsteht;
-- Module/Gruppenprobe belebt genau die Knöpfe dahinter (0.98.0).
local echte = 0
function G.Echte() return echte end

function G.Vorschau()
    return vorschau
end

-- 0 oder nil schaltet aus. Eine Stufe, die nicht in der Liste steht,
-- wird NICHT abgewiesen: die Zahl ist eine Anzahl und kein
-- Aufzaehlungswert -- wer /sana gruppe vorschau 13 tippt, meint 13.
-- Begrenzt wird auf 40, denn mehr Knöpfe hat auch ein Schlachtzug
-- nicht.
function G.VorschauStellen(n)
    local z = W.Zahl(n)
    if type(z) ~= "number" or z < 1 then
        z = 0
    else
        z = math.min(40, math.floor(z))
    end
    if z == vorschau then return vorschau end
    vorschau = z
    G.Aufbauen()
    -- Das Begleiterfenster zeigt seine Vorschau mit (0.111.1). Es lädt
    -- NACH dieser Datei, darum erst hier nachgesehen.
    local Bg = S.rahmen.gruppenbegleiter
    if type(Bg) == "table" and type(Bg.Aufbauen) == "function" then
        Bg.Aufbauen()
    end
    -- Und das Tankfenster (0.118.0).
    local Tk = S.rahmen.gruppentanks
    if type(Tk) == "table" and type(Tk.Aufbauen) == "function" then
        Tk.Aufbauen()
    end
    -- Und die Bossrahmen (0.137.0): fuenf Plaetze zum Einrichten.
    -- Die Bossrahmen haengen NICHT mehr an dieser Vorschau (0.159.0):
    -- sie haben ihre eigene, auf der Lasche "Bosse".
    -- Und die eigenen Fenster (0.130.0).
    local Eg = S.rahmen.eigen
    if type(Eg) == "table" and type(Eg.Aufbauen) == "function" then
        Eg.Aufbauen()
    end
    return vorschau
end

-------------------------------------------------
-- Welche Charaktere
--
-- DIE EINE STELLE, an der die Liste entsteht -- darum wird hier
-- sortiert und nicht in G.Aufbauen. G.Aufbauen weist Charakter i an
-- Knopf i zu, AuslegenJetzt setzt nur Geometrie: die Sortierung
-- ändert also die ZUWEISUNG, nicht die Auslegung.
-------------------------------------------------
-------------------------------------------------
-- TITELLEISTEN UND ECHTE SCHLACHTZUGSGRUPPEN (0.112.0)
--
-- Verlangt: "Titelleisten für die Gruppen in einem Raid, 'Gruppe 1'
-- usw." -- und auf Nachfrage: nach den ECHTEN Schlachtzugsgruppen
-- geordnet, leere übersprungen.
--
-- Bis dahin standen raid1..raidN in der Reihenfolge ihrer Nummern in
-- Blöcken zu "jeBlock"; die Nummer sagt aber nichts über die Gruppe.
-- Mit dem Schalter "titel" wird die Liste nach der Untergruppe
-- geordnet (GetRaidRosterInfo, dritte Rückgabe -- so liest sie auch
-- Blizzards CompactRaidGroup.lua:59), und JEDE GRUPPE IST EIN BLOCK.
-- "jeBlock" gilt dann nicht: ein Block ist so lang wie seine Gruppe,
-- höchstens fünf.
--
-- DIE VORSCHAU bekommt Titel wie ein Schlachtzug: was aufgefüllt
-- wird, steht in Blöcken zu fünf mit den nächsten Nummern. Sonst
-- wäre das Raster eines Schlachtzugs ohne Schlachtzug nicht
-- einzurichten.
--
-- UMGEORDNET WIRD WIE IMMER NUR AUSSERHALB DES KAMPFES: G.Aufbauen
-- weist Einheiten zu, und das läuft über Kern/Kampf. Wer im Kampf die
-- Gruppe wechselt, steht bis zum Kampfende unter dem alten Titel.
--
-- bloecke: {{nr = 3, von = 6, bis = 9}, ...} -- Plätze in knoepfe --
-- oder nil, wenn es keine Titel gibt.
-------------------------------------------------
local GRUPPE_GROESSE = 5
local bloecke = nil
function G.Bloecke() return bloecke end

function G.TitelAn()
    return Einstellung()["titel"] == true
end

-- Die Schlachtzugsgruppe einer Einheit "raidN", 1..8, oder nil.
local function Untergruppe(einheit)
    local n = type(einheit) == "string" and einheit:match("^raid(%d+)$")
    if not n or type(GetRaidRosterInfo) ~= "function" then return nil end
    local _, _, g = W.Ruf(GetRaidRosterInfo, tonumber(n))
    g = W.Zahl(g)
    if g and g >= 1 and g <= 8 then return g end
    return nil
end
G.Untergruppe = Untergruppe

-- Ordnet die echten Einheiten nach ihrer Gruppe (stabil: innerhalb
-- einer Gruppe bleibt die Reihenfolge, die NachRollen gab) und baut
-- die Blöcke. Gibt die Liste zurück; setzt bloecke.
local function NachGruppen(liste, echteZahl, gesamt)
    bloecke = nil
    if not G.TitelAn() then return liste end
    -- Eine Fünfergruppe ohne Vorschau braucht keinen Titel.
    if not IsInRaid() and gesamt <= GRUPPE_GROESSE then return liste end

    local neu, b = {}, {}
    local letzteNr = 0
    local function Block(nr)
        b[#b + 1] = {nr = nr, von = #neu + 1, bis = #neu}
        if nr > letzteNr then letzteNr = nr end
        return b[#b]
    end
    local function Hinein(block, einheit)
        neu[#neu + 1] = einheit
        block.bis = #neu
    end

    if IsInRaid() then
        local eimer = {}
        for i = 1, echteZahl do
            -- Ohne lesbare Gruppe ans Ende (9): lieber sichtbar unter
            -- einem eigenen Titel als gar nicht.
            local g = Untergruppe(liste[i]) or 9
            eimer[g] = eimer[g] or {}
            eimer[g][#eimer[g] + 1] = liste[i]
        end
        for g = 1, 9 do
            local e = eimer[g]
            if e then
                local block
                for i = 1, #e do
                    -- Mehr als fünf in einer Gruppe gibt es im Spiel
                    -- nicht; kommt es doch, wird ein zweiter Block
                    -- daraus statt einer Spalte, die aus dem Raster ragt.
                    if not block or (block.bis - block.von + 1) >= GRUPPE_GROESSE then
                        block = Block(g)
                    end
                    Hinein(block, e[i])
                end
            end
        end
    end
    -- Ohne Schlachtzug (eine Fünfergruppe, oder allein) und für alles,
    -- was die Vorschau auffüllt: Blöcke zu fünf, weitergezählt. Im
    -- Schlachtzug beginnt die Vorschau einen NEUEN Block -- sie soll
    -- keine echte Gruppe auffüllen, deren Titel dann nicht stimmte.
    local block
    for i = (IsInRaid() and echteZahl or 0) + 1, gesamt do
        if not block or (block.bis - block.von + 1) >= GRUPPE_GROESSE then
            block = Block(letzteNr + 1)
        end
        Hinein(block, liste[i])
    end
    bloecke = b
    return neu
end

-- WANN DIE GRUPPE ZU SEHEN IST (0.131.0). Verlangt: "diese Option
-- brauchen alle Gruppenfenster, dass ich waehlen kann, ob solo, Gruppe
-- oder Schlachtzug enabled oder disabled". Drei Haken, Vorgabe an --
-- ein fehlender Eintrag heisst "an", damit eine Datenbank von vorher
-- nichts verliert.
function G.Gilt()
    local e = Einstellung()
    if type(e) ~= "table" then return true end
    if IsInRaid() then return e["imRaid"] ~= false end
    if (GetNumGroupMembers() or 0) > 0 then return e["inGruppe"] ~= false end
    return e["allein"] ~= false
end

function G.Charaktere()
    local liste = {}
    local anzahl = GetNumGroupMembers() or 0

    if not G.Gilt() then
        -- nichts Echtes: nur die Vorschau unten
    elseif IsInRaid() then
        for i = 1, anzahl do liste[#liste + 1] = "raid" .. i end
    elseif anzahl > 0 then
        liste[#liste + 1] = "player"
        for i = 1, anzahl - 1 do liste[#liste + 1] = "party" .. i end
    else
        liste[#liste + 1] = "player"
    end

    -- ERST SORTIEREN, DANN AUFFUELLEN. Umgekehrt landeten die
    -- Platzhalter zwischen den echten Mitgliedern -- die Sortierung
    -- nach Rollen liest UnitGroupRolesAssigned("player") für jeden
    -- von ihnen und wuerfe sie alle in denselben Korb.
    liste = NachRollen(liste)
    echte = #liste
    for i = #liste + 1, vorschau do liste[i] = "player" end
    return NachGruppen(liste, echte, #liste)
end

-------------------------------------------------
-- Halter und Knöpfe
-------------------------------------------------
local function Halter()
    if halter then return halter end
    local e = Einstellung()

    halter = CreateFrame("Frame", S.PRAEFIX .. "Gruppe", UIParent)
    P.Groesse(halter, Masse())
    P.Punkt(halter, "CENTER", UIParent, "CENTER", 0, 0)

    -- Gespeicherte Position, falls es eine gibt.
    V.Stellen(halter, e)

    -- Der Griff muss sein: die Knöpfe füllen den Halter aus und
    -- nehmen die Maus entgegen -- ohne eigene Fläche darüber liesse
    -- sich der Block nie anfassen.
    V.Griff(halter, "Gruppe", Einstellung)

    return halter
end
G.Halter = Halter

-- Wie viele Knöpfe gerade eine Charakter tragen. Überzählige Knöpfe
-- bleiben bestehen (ein geschützter Rahmen lässt sich nicht
-- wegwerfen), dürfen aber die Ausdehnung des Halters nicht mehr
-- bestimmen -- sonst bliebe nach einem 25er-Schlachtzug für immer ein
-- Block für 25 stehen.
local function Belegte()
    local n = 0
    for _, knopf in ipairs(knoepfe) do
        if knopf.zustand.charakter then n = n + 1 end
    end
    return n
end
G.Belegte = Belegte

-- DIE TITEL SELBST: Schriftzüge auf einem eigenen, ungeschützten
-- Rahmen im Halter. Ein Vorrat, der wächst und nie schrumpft.
local TITEL_HOEHE = 14
G.TITEL_HOEHE = TITEL_HOEHE
local titelRahmen, titel = nil, {}
G.titel = titel
local function Titel(i)
    if not titelRahmen then
        titelRahmen = CreateFrame("Frame", nil, Halter())
        titelRahmen:SetAllPoints(Halter())
    end
    if not titel[i] then
        titel[i] = titelRahmen:CreateFontString(nil, "OVERLAY",
            "GameFontNormalSmall")
    end
    return titel[i]
end
local function TitelWort(nr)
    local L = S.kern.sprache
    local wort = "Gruppe"
    if type(L) == "table" and type(L.T) == "function" then wort = L.T(wort) end
    return wort .. " " .. tostring(nr)
end

-- Das Raster MIT Titeln: ein Block je Gruppe.
--   senkrecht:  die Gruppen stehen als Spalten nebeneinander, der
--               Titel über jeder Spalte.
--   waagerecht: die Gruppen stehen als Zeilen untereinander, der
--               Titel über jeder Zeile.
-- "groesse" NUR, WENN SICH DIE GROESSE GEAENDERT HAT (0.168.9,
-- Revision Fund 4.2). Das Auslegen läuft bei jeder Gruppenänderung,
-- und "groesse" geht in Module/Auren den ganzen Weg über Aufbauen und
-- Geometrie -- bei 40 Knöpfen 400 Setzer an den Aurenbehältern je
-- Ereignis, obwohl jeder Knopf so groß war wie vorher. Gemerkt wird
-- am Knopf, was zuletzt gemeldet wurde.
--
-- GESPART WIRD NUR AUF DEM WEG DER GRUPPENEREIGNISSE (sparsam). Jeder
-- andere Aufruf meldet wie bisher: ändert der Designer die Vorlage,
-- bauen Heilvorschau, Fähigkeitenbalken und Auren auf genau dieses
-- "groesse" hin neu, auch wenn die Größe dieselbe ist.
local sparsam = false
local function GroesseMelden(knopf, breite, hoehe)
    local z = knopf.zustand
    if type(z) == "table" then
        if sparsam and z.gemeldetB == breite and z.gemeldetH == hoehe then return false end
        z.gemeldetB, z.gemeldetH = breite, hoehe
    end
    K.Auffrischen(knopf, "groesse")
    return true
end
G.GroesseMelden = GroesseMelden

local function AuslegenMitTiteln(a, h, breite, hoehe)
    local laengste = 1
    for bi, block in ipairs(bloecke) do
        local n = block.bis - block.von + 1
        if n > laengste then laengste = n end
        local bx, by
        if a.senkrecht then
            bx = (bi - 1) * (breite + a.abstandX)
            by = 0
        else
            bx = 0
            by = -(bi - 1) * (hoehe + a.abstandY + TITEL_HOEHE)
        end
        local t = Titel(bi)
        t:ClearAllPoints()
        P.Punkt(t, "TOPLEFT", h, "TOPLEFT", bx, by)
        P.Groesse(t, breite, TITEL_HOEHE)
        t:SetJustifyH(a.senkrecht and "CENTER" or "LEFT")
        t:SetText(TitelWort(block.nr))
        t:Show()
        for i = block.von, block.bis do
            local knopf = knoepfe[i]
            if knopf then
                local k = i - block.von
                local x, y
                if a.senkrecht then
                    x = bx
                    y = -(TITEL_HOEHE + k * (hoehe + a.abstandY))
                else
                    x = k * (breite + a.abstandX)
                    y = by - TITEL_HOEHE
                end
                knopf:ClearAllPoints()
                P.Punkt(knopf, "TOPLEFT", h, "TOPLEFT", x, y)
                P.Groesse(knopf, breite, hoehe)
                GroesseMelden(knopf, breite, hoehe)
            end
        end
    end
    for i = #bloecke + 1, #titel do titel[i]:Hide() end
    local nb = math.max(1, #bloecke)
    if a.senkrecht then
        P.Groesse(h, nb * breite + (nb - 1) * a.abstandX,
            TITEL_HOEHE + laengste * hoehe + (laengste - 1) * a.abstandY)
    else
        P.Groesse(h, laengste * breite + (laengste - 1) * a.abstandX,
            nb * (hoehe + TITEL_HOEHE) + (nb - 1) * a.abstandY)
    end
end

-- DER REITER DER GRUPPE (0.153.0). Verlangt: "der Reiter für die
-- Gruppe bitte" -- damit sich auch sie ohne Bearbeitungsmodus ziehen
-- lässt, wie Tanks, Begleiter und eigene Fenster seit 0.151.0.
--
-- EIN EIGENER SCHLÜSSEL "reiter" und nicht "titel": "titel" heisst an
-- der Gruppe seit 0.112.0 die Titelleisten der Schlachtzugsgruppen
-- ("Gruppe 1" ...), und die stehen IM Raster. Der Reiter sitzt
-- AUSSERHALB über der linken oberen Ecke -- beides zugleich geht.
function G.ReiterAn()
    local e = Einstellung()
    return type(e) == "table" and e["reiter"] == true
end

local function ReiterStellen(h)
    V.Reiter(h, G.ReiterAn() and Belegte() > 0, "Gruppe")
end

function G.ReiterStellen(an)
    local e = Einstellung()
    if type(e) ~= "table" then return false end
    e["reiter"] = an and true or false
    -- Nur der Reiter: an der Zuweisung ändert sich nichts.
    if halter then ReiterStellen(halter) end
    return true
end

local function AuslegenJetzt()
    -- Das Raster der Stufe (0.113.0), nicht mehr die Grundeinstellung;
    -- G.Raster steht weiter unten in der Datei und ist beim Aufruf da.
    local a = G.Raster()
    local h = Halter()
    if bloecke then
        local tb, th = Masse()
        AuslegenMitTiteln(a, h, tb, th)
        ReiterStellen(h)
        return
    end
    for i = 1, #titel do titel[i]:Hide() end
    -- jeBlock: wie viele Knöpfe in einen Block gehen. Bei senkrecht
    -- ist ein Block eine Spalte, sonst eine Zeile.
    local jeBlock = math.max(1, a.jeBlock or 5)
    local belegte = Belegte()
    local breite, hoehe = Masse()

    for i, knopf in ipairs(knoepfe) do
        local innen = (i - 1) % jeBlock      -- Platz innerhalb des Blocks
        local block = math.floor((i - 1) / jeBlock)
        local x, y

        if a.senkrecht then
            x = block * (breite + a.abstandX)
            y = -innen * (hoehe + a.abstandY)
        else
            x = innen * (breite + a.abstandX)
            y = -block * (hoehe + a.abstandY)
        end

        knopf:ClearAllPoints()
        P.Punkt(knopf, "TOPLEFT", h, "TOPLEFT", x, y)
        P.Groesse(knopf, breite, hoehe)
        -- Hier wird die Größe direkt gesetzt, nicht über K.Groesse --
        -- sonst schob jeder Knopf einzeln auf, was die Gruppe schon
        -- aufgeschoben hat. Das Auffrischen muss dann aber von Hand
        -- kommen, sonst zieht kein Modul seine Breite nach.
        GroesseMelden(knopf, breite, hoehe)
    end

    local gezaehlt = math.max(1, belegte)
    local imBlock = math.min(jeBlock, gezaehlt)
    local bloecke = math.ceil(gezaehlt / jeBlock)

    if a.senkrecht then
        P.Groesse(h, bloecke * breite + (bloecke - 1) * a.abstandX,
            imBlock * hoehe + (imBlock - 1) * a.abstandY)
    else
        P.Groesse(h, imBlock * breite + (imBlock - 1) * a.abstandX,
            bloecke * hoehe + (bloecke - 1) * a.abstandY)
    end
    ReiterStellen(h)
end

-- Anordnung ist Geometrie und im Kampf gesperrt -- auf einem
-- geschützten Knopf sind ClearAllPoints, SetPoint und SetSize genauso
-- verboten wie SetAttribute. Ohne das Aufschieben hätte ein im Kampf
-- entstandener Knopf gar keinen Ankerpunkt und bliebe unsichtbar.
local function Auslegen()
    return Kampf.Aufschieben("gruppe:auslegen", AuslegenJetzt)
end
G.Auslegen = Auslegen
G.AuslegenJetzt = AuslegenJetzt

-- Baut die Knöpfe auf die Zahl der Charaktere aus und weist zu.
-------------------------------------------------
-- PROFILE JE GRUPPENGROESSE (0.113.0): die Stufe und ihr Raster
--
-- Die Vorlage je Stufe trägt Kern/Vorlage.lua (dort steht, warum es
-- kein neuer Rahmen ist). Hier: WELCHE Stufe gilt, und das RASTER dazu
-- -- "Unitframes je Block", Richtung und die beiden Abstände.
--
-- DIE STUFE richtet sich nach der Zahl der Plätze, und die VORSCHAU
-- zählt mit: wer die Vorschau auf 25 stellt, sieht und bearbeitet das
-- Profil "bis 25" -- im Designer wie auf der Seite Gruppe. So wird
-- ein Schlachtzugsprofil eingerichtet, ohne im Schlachtzug zu sein.
--
-- OHNE EIGENES PROFIL erbt eine Stufe von der nächstkleineren, die
-- eines hat, zuletzt von der Grundeinstellung (bis 5).
--
-- GEWECHSELT WIRD NUR AUSSERHALB DES KAMPFES (Kern/Kampf): eine andere
-- Vorlage heisst andere Masse an geschützten Knöpfen.
-------------------------------------------------
local STUFEN = {5, 10, 25, 40}
G.STUFEN = STUFEN
local RASTER = {"jeBlock", "senkrecht", "abstandX", "abstandY"}
G.RASTER = RASTER

-- DIE STUFE, DIE GERADE BEARBEITET WIRD (0.113.1). Gewünscht: "die
-- Profile für die Schlachtzüge sollen ganz normal in der Liste
-- auftauchen, wo auch die anderen Frames im Designer ausgewählt
-- werden". Wer dort "Gruppe (bis 25)" wählt, sieht und ändert dieses
-- Profil -- gleich, wie gross die Gruppe oder die Vorschau gerade ist.
-- Die Auswahl setzt es beim Öffnen und nimmt es beim Schliessen weg
-- (Oberflaeche/Fenster.lua); nil heisst: nach der Zahl der Plätze.
local bearbeiten = nil
function G.Bearbeiten() return bearbeiten end

-- Die Stufe zur jetzigen Zahl der Plätze: 5, 10, 25 oder 40.
function G.Stufe()
    if bearbeiten then return bearbeiten end
    local n = math.max(echte or 0, vorschau or 0)
    for _, s in ipairs(STUFEN) do
        if n <= s then return s end
    end
    return STUFEN[#STUFEN]
end

local function StufenTabelle(anlegen)
    local e = Einstellung()
    if type(e) ~= "table" then return nil end
    if type(e["stufen"]) ~= "table" then
        if not anlegen then return nil end
        e["stufen"] = {}
    end
    return e["stufen"]
end

-- Hat die Stufe ein eigenes Profil, UND ist es eingeschaltet? "aus"
-- schaltet es ab, ohne es zu löschen: ein abgewählter Haken soll
-- keine gestaltete Vorlage kosten.
function G.StufeEigen(n)
    local t = StufenTabelle(false)
    local r = t and t[tostring(n)]
    return type(r) == "table" and r["aus"] ~= true
end

-- Die Stufe, deren Profil gerade GILT: die höchste eigene, die nicht
-- über der jetzigen liegt -- oder 5.
function G.WirksameStufe()
    local jetzt = G.Stufe()
    for i = #STUFEN, 2, -1 do
        local s = STUFEN[i]
        if s <= jetzt and G.StufeEigen(s) then return s end
    end
    return STUFEN[1]
end

-- Das Raster, das gerade gilt: die Tabelle der Stufe oder die
-- Grundeinstellung. Wer liest UND schreibt (die Seite Gruppe), nimmt
-- diese Tabelle -- dann trifft ein Regler das Profil, das man sieht.
function G.Raster()
    local e = Einstellung()
    local w = G.WirksameStufe()
    if w > STUFEN[1] then
        local t = StufenTabelle(false)
        local r = t and t[tostring(w)]
        if type(r) == "table" then
            -- Was fehlt, gilt aus der Grundeinstellung.
            for _, k in ipairs(RASTER) do
                if r[k] == nil then r[k] = e[k] end
            end
            return r
        end
    end
    return e
end

local aktiveStufe = STUFEN[1]
function G.AktiveStufe() return aktiveStufe end

-- Zieht die Vorlage nach, wenn eine andere Stufe gilt.
local function StufeAnwendenJetzt()
    local w = G.WirksameStufe()
    local Vorl = S.kern.vorlage
    if type(Vorl) ~= "table" or type(Vorl.StufeStellen) ~= "function" then
        return false
    end
    local geaendert = Vorl.StufeStellen(w > STUFEN[1] and w or nil)
    if w == aktiveStufe and not geaendert then return false end
    aktiveStufe = w
    -- EINE ZEILE IM CHAT, wenn das Profil wechselt: Designer und Seite
    -- Gruppe bearbeiten ab jetzt ein anderes, und das soll niemand
    -- erst am Ergebnis merken.
    -- Nicht, während die Auswahl im Fenster das Profil bestimmt: dort
    -- steht es in der Liste, und jede Wahl schriebe eine Zeile.
    if not bearbeiten then
        print("|cff66ccff" .. S.NAME .. "|r " .. G.StufenWort(w))
    end
    -- Für die Module eine Vorlagenänderung wie jede andere.
    Vorl.Geaendert("gruppe")
    return true
end
local function StufeAnwenden()
    return Kampf.Aufschieben("gruppe:stufe", StufeAnwendenJetzt)
end
G.StufeAnwenden = StufeAnwenden

function G.BearbeitenStellen(n)
    if n ~= nil then
        local gueltig = false
        for _, s in ipairs(STUFEN) do if s == n then gueltig = true end end
        if not gueltig then return false end
    end
    if bearbeiten == n then return false end
    bearbeiten = n
    StufeAnwenden()
    G.Auslegen()
    return true
end

-- Ein eigenes Profil für eine Stufe anlegen: Vorlage UND Raster als
-- Kopie dessen, was dort bisher galt.
function G.StufeAnlegen(n)
    local gueltig = false
    for i = 2, #STUFEN do if STUFEN[i] == n then gueltig = true end end
    if not gueltig then return false end
    local Vorl = S.kern.vorlage
    if type(Vorl) ~= "table" or type(Vorl.StufeAnlegen) ~= "function" then
        return false
    end
    -- Das Raster, das für n bisher galt.
    local quelle = Einstellung()
    for i = #STUFEN, 2, -1 do
        local s = STUFEN[i]
        if s < n and G.StufeEigen(s) then
            quelle = StufenTabelle(false)[tostring(s)]
            break
        end
    end
    local t = StufenTabelle(true)
    if not t then return false end
    if type(t[tostring(n)]) ~= "table" then
        local r = {}
        for _, k in ipairs(RASTER) do r[k] = quelle[k] end
        t[tostring(n)] = r
    end
    Vorl.StufeAnlegen(n)
    StufeAnwenden()
    return true
end

-- Der Haken der Seite "Schlachtzug": an legt das Profil an (oder
-- schaltet ein abgeschaltetes wieder ein), aus schaltet es AB.
function G.StufeSchalten(n, an)
    local t = StufenTabelle(false)
    local r = t and t[tostring(n)]
    if an then
        if type(r) == "table" then
            r["aus"] = nil
            local Vorl = S.kern.vorlage
            if type(Vorl) == "table" and type(Vorl.StufeAnlegen) == "function" then
                Vorl.StufeAnlegen(n)        -- falls die Vorlage fehlt
            end
            StufeAnwenden()
            Auslegen()
            return true
        end
        local ok = G.StufeAnlegen(n)
        Auslegen()
        return ok
    end
    if type(r) == "table" then r["aus"] = true end
    StufeAnwenden()
    Auslegen()
    return true
end

-- "Unitframe-Profil: bis 25 Mitglieder" -- für Chat und Bericht.
function G.StufenWort(n)
    local L = S.kern.sprache
    local function T(t)
        if type(L) == "table" and type(L.T) == "function" then return L.T(t) end
        return t
    end
    return T("Unitframe-Profil:") .. " " .. T("bis") .. " " .. tostring(n)
        .. " " .. T("Mitglieder")
end

function G.Aufbauen()
    local charaktere = G.Charaktere()
    local h = Halter()
    -- Die Stufe VOR dem Auslegen: Auslegen misst an der Vorlage.
    StufeAnwenden()

    for i = 1, #charaktere do
        if not knoepfe[i] then
            knoepfe[i] = K.Anlegen(h, "gruppe")
        end
        -- JEDER KNOPF FUER SICH (0.168.6, Revision Fund 4.5).
        Kampf.Getrennt(K.Charakter, knoepfe[i], charaktere[i])
    end

    -- Überzählige nicht löschen, nur leeren: ein geschützter Knopf
    -- lässt sich nicht wegwerfen, und beim nächsten Beitritt ist er
    -- wieder da.
    -- Auch hier jeder für sich (0.168.22): warf das Leeren eines
    -- Knopfs, blieben die übrigen Überzähligen besetzt.
    for i = #charaktere + 1, #knoepfe do
        Kampf.Getrennt(K.Charakter, knoepfe[i], nil)
    end

    Auslegen()
end

-------------------------------------------------
-- Ereignisse
--
-- PLAYER_ROLES_ASSIGNED ist seit 0.19.0 dabei, und ohne es sortiert
-- sich bei einem Rollenwechsel OHNE Gruppenänderung nichts um: der
-- Tank wird zum Schaden, GROUP_ROSTER_UPDATE feuert nicht, und die
-- Gruppe steht still falsch da. Der Ereignisname ist nachgelesen, nicht
-- geraten: Blizzards eigener Gruppenrahmen meldet ihn in
-- Blizzard_UnitFrame/Shared/CompactUnitFrame.lua:39 an -- in BEIDEN
-- Quellbaeumen in derselben Zeile -- und wertet ihn in :89 aus. UND
-- NICHT UNIT_FLAGS: eine Rollenzuweisung ist keine Einheitenflagge,
-- UNIT_FLAGS feuert dafür nicht (derselbe Fund steht in
-- Module/Zustand.lua, wo "rolle" an demselben Ereignis hängt).
--
-- FEST ANGEMELDET und nicht nur, wenn die Sortierung an ist. Drei
-- Gründe, und der erste ist der tragende:
--
--   * Regel 5: eine Reihenfolgeabhängigkeit behebt man nicht, indem
--     man die Reihenfolge richtigstellt, sondern indem man sie
--     wegnimmt. Ein Lauscher, der mit dem Haken an- und abgemeldet
--     wird, ist eine ZWEITE Stelle, die von der Einstellung wissen
--     muss -- die Oberfläche. Und beim Anmelden steht der Haken
--     schon in SanaDB, während die Oberfläche noch gar nicht
--     geladen ist: wer dann anmeldet, hängt an der Ladereihenfolge.
--   * Es kostet nichts. PLAYER_ROLES_ASSIGNED feuert bei einer
--     Rollenzuweisung, also praktisch nie -- nicht je Sekunde wie
--     UNIT_HEALTH. Steht die Sortierung aus, gibt NachRollen die
--     Liste unverändert zurück, und G.Aufbauen weist jedem Knopf
--     denselben Token noch einmal zu. Das darf es: "Nie doppelt:
--     Zuweisen darf mit demselben Token zweimal laufen" steht als
--     Begründung in Rahmen/Knopf.lua.
--   * Im Kampf schiebt K.Charakter ohnehin auf, je Knopf unter einem
--     eigenen Schlüssel -- es kann sich also nichts stapeln.
--
-- Ob ein Client das Ereignis überhaupt kennt, entscheidet er selbst:
-- Kern/Faehigkeiten.EreignisGilt. Derselbe Weg wie in
-- Rahmen/Gruppenziel.lua; eine Anmeldung, die der Client nicht kennt,
-- bleibt aus, statt dass hier aus der Version geschlossen wird.
-------------------------------------------------
local lauscher = CreateFrame("Frame")
G.lauscher = lauscher

local function Anmelden(name)
    local Kann = S.kern.kann
    if type(Kann) == "table" and type(Kann.EreignisGilt) == "function"
        and not Kann.EreignisGilt(name)
    then
        return false
    end
    lauscher:RegisterEvent(name)
    return true
end
G.Anmelden = Anmelden

Anmelden("PLAYER_ENTERING_WORLD")
Anmelden("GROUP_ROSTER_UPDATE")
Anmelden("PLAYER_ROLES_ASSIGNED")
lauscher:SetScript("OnEvent", function(_, ereignis)
    -- Wirft der Aufbau, darf der Merker nicht stehenbleiben.
    -- NICHT NACH EINEM LADEBILDSCHIRM (0.168.18): dort ist alles neu
    -- zu lesen -- was sich währenddessen geändert hat, kam als
    -- Ereignis nie an.
    sparsam = (ereignis ~= "PLAYER_ENTERING_WORLD")
    local ok, wie = pcall(G.Aufbauen)
    sparsam = false
    if not ok then geterrorhandler()(wie) end
end)

-- Ändert der Designer die Vorlage "gruppe", muss neu ausgelegt werden.
-- Der Hörer ist die Stelle, die das anstößt -- nicht V.Geaendert
-- selbst: der Kern soll die Rahmenmodule nicht kennen.
if S.kern.vorlage and S.kern.vorlage.Horchen then
    S.kern.vorlage.Horchen(function(art)
        -- EINE VORLAGENAENDERUNG SPART NIE (0.168.18): wechselt das
        -- Gruppenprofil DURCH ein Gruppenereignis (5 -> 10 Spieler),
        -- läuft dieser Hörer mitten im sparsamen Aufbau -- und bei
        -- gleicher Knopfgröße behielten die Balken die alte Geometrie.
        if art == "gruppe" then
            local alt = sparsam
            sparsam = false
            local ok, wie = pcall(Auslegen)
            sparsam = alt
            if not ok then geterrorhandler()(wie) end
        end
    end)
end
