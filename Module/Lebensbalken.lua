--[[
Lebensbalken.

Der Kern in einem Satz: StatusBar:SetValue darf einen GEHEIMEN Wert
bekommen. Die Maschine rechnet die Füllung aus, Lua sieht die Zahl nie.
Darum steht hier kein issecretvalue um den Lebenswert: wir wollen ihn
gar nicht lesen, nur durchreichen.

Drei Dinge wurden in 0.4.0 berichtigt oder dazugelernt:

1. Das zweite Argument von SetValue ist Enum.StatusBarInterpolation,
   KEINE Dauer. Vorher stand hier eine 0.2, die als Sekunden gemeint
   war -- 0.2 ist aber kein gültiger Enumwert, der Balken lief also
   hart statt glatt. Richtig ist ExponentialEaseOut.

2. Die Farbe kommt aus der Klasse, nicht aus dem Lebenswert. Das ist
   kein Geschmack, sondern der belegte Weg: UnitHealthPercent trägt
   SecretReturns = true, ist also IMMER geheim, und eine Farbkurve
   darauf gibt ein Farbobjekt zurück, das sich in getaintetem Code
   nicht auspacken lässt (GetRGB auf einem Geheimwert ist ein
   indizierter Zugriff und wirft). Die Klassenfarbe hängt dagegen an
   der Identität, nicht am Zustand, und ist für ein Heileraddon
   ohnehin das Nützlichere.

3. Der Lebensanteil als Farbverlauf steht trotzdem als Schalter da --
   aber ausgeschaltet, mit einem Bericht daneben. Grund: der
   Wertebereich von UnitHealthPercent ist nicht belegt. Blizzards Doku
   sagt nur "percentage value"; dass CurveConstants.ScaleTo100 als
   "[0,1] -> [0,100]" existiert, spricht für 0 bis 1, beweist es aber
   nicht. Statt zu raten: /sana leben sagt, ob der Weg auf DIESEM
   Client trägt, und erst danach wird er Vorgabe.

EINE INDIKATORART SEIT 0.54.0
---------------------------------------------------------------------
Bis 0.53.0 war der Lebensbalken ein FESTER TEIL DES KNOPFES: angelegt
für jeden Knopf, mit SetAllPoints(knopf.flaeche) als ganzer
Geometrie, und acht Einstellungen im Rahmenabschnitt "aussehen".
Gewünscht war, "den Lebensbalken auch als Indikator anzulegen".

Jetzt ist er die zehnte Art, und drei Entscheidungen bestimmen den
Rest dieser Datei:

  * KEINE WERKSVORGABE. Er steht nur im Katalog des Designers. Ein
    Knopf ohne Eintrag hat also KEINEN Lebensbalken -- der Grund
    (Module/Grund.lua) scheint dann voll durch. Das ist die
    unbequeme, aber ehrliche Folge von "nur über den Katalog": nichts
    entsteht ungefragt.
  * ALLE ACHT EINSTELLUNGEN STEHEN IM EINTRAG. Drei davon benutzen
    Felder, die es schon gab und die dasselbe bedeuten (Regel 11):
    "wert" ist der Texturpfad, "farbe" die eigene Balkenfarbe,
    "klassenfarbe" der Haken. Fünf sind neu: verlauf, prozentSkala,
    farbeVerlust, glanz, glanzStaerke.
  * ES KANN MEHRERE GEBEN. knopf.teile.lebensbalken trägt darum
    keinen Rahmen mehr, sondern einen Satz je Kennung -- wie
    Module/Faehigkeitenbalken seit 0.43.0 und Module/Ressourcenbalken
    seit 0.53.0. Verlustfläche und Glanzkante hängen an IHREM
    Balken, nicht am Knopf.

WAS DAS FÜR DIE NACHBARN HEISST:

  * DER MASKENRADIUS HAT EINEN NEUEN BESITZER. Bis 0.53.0 rief diese
    Datei A.Maske MIT dem Radius, alle anderen hingen sich nur an. Ein
    Besitzer, den es nicht immer gibt, ist keiner -- seit 0.54.0 setzt
    ihn Module/Grund.lua, das auf jedem Knopf läuft. Hier wird nur
    noch angehängt.
  * DIE HEILVORSCHAU SUCHT SICH IHREN BALKEN AUS. Sie hängt an der
    Füllkante, und bei mehreren Balken ist "der Lebensbalken" keine
    Angabe mehr. Ihr Eintrag trägt dafür das Feld "balken" mit einer
    Kennung; leer heißt "der erste".
  * DIE BALKENTEXTUR hat weiter EINEN Besitzer -- M.Textur. Nur nimmt
    sie den Pfad jetzt aus einem Eintrag statt aus dem Rahmen.
]]
local _, S = ...
local M = {}
S.module.leben = M

local K = S.rahmen.knopf
local W = S.kern.werte
local Sp = S.kern.speicher
local A = S.kern.aussehen
local P = S.kern.pixel

local I = S.rahmen.indikator

local NAME = "lebensbalken"
local LEER = {}

-- Rückfälle, falls ein Eintrag aus einer beschaedigten Datenbank ein
-- Feld nicht trägt. Die WIRKLICHEN Vorgaben stehen an EINER Stelle,
-- in V.NeuerEintrag -- was hier steht, ist nur der Riegel davor.
local R_TEXTUR = A.BALKEN_VORGABE
local R_EIGEN = {0.2, 0.7, 0.3, 1}
local R_VERLUST = {0.15, 0.15, 0.15, 1}

-------------------------------------------------
-- Die Einträge
--
-- SPAET GEHOLT, nicht beim Laden: Kern/Vorlage.lua steht in der TOC
-- vor diesem Modul, aber auf diese Reihenfolge soll sich hier nichts
-- verlassen (Regel 5).
-------------------------------------------------
local function Vorlage()
    return S.kern and S.kern.vorlage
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
M.Eintraege = Eintraege

-- Der Eintrag zu einer Kennung, oder der ERSTE, wenn die Kennung leer
-- ist oder es sie nicht mehr gibt. Das ist der Weg, den die
-- Heilvorschau nimmt, und der Rückfall ist Absicht: eine gelöschte
-- Kennung soll die Vorschau nicht verschwinden lassen.
local function Eintrag(rahmen, kennung)
    local liste = Eintraege(rahmen)
    if type(kennung) == "string" and kennung ~= "" then
        for i = 1, #liste do
            if liste[i].kennung == kennung then return liste[i] end
        end
    end
    return liste[1]
end
M.Eintrag = Eintrag

local function Satz(knopf)
    local teile = knopf.teile
    local s = teile[NAME]
    if type(s) ~= "table" then s = {} teile[NAME] = s end
    return s
end

local function Kennung(eintrag)
    local k = eintrag and eintrag.kennung
    return (type(k) == "string" and k ~= "") and k or nil
end

-- DER BALKEN ZU EINER KENNUNG, oder der erste. Dasselbe Paar wie
-- Eintrag() eine Ebene tiefer -- die Heilvorschau fragt hier.
function M.Balken(knopf, kennung)
    local satz = knopf and knopf.teile and knopf.teile[NAME]
    if type(satz) ~= "table" then return nil end
    if type(kennung) == "string" and kennung ~= "" and satz[kennung] then
        return satz[kennung]
    end
    -- Ohne Kennung der erste in der REIHENFOLGE DER VORLAGE und nicht
    -- der erste, den pairs hergibt: eine Tabelle hat keine
    -- Reihenfolge, und "der erste" muss zweimal dasselbe heissen.
    for _, e in ipairs(Eintraege(knopf.rahmen)) do
        local k = Kennung(e)
        if k and satz[k] then return satz[k] end
    end
    return nil
end

-- DIE BALKENTEXTUR -- die eine Stelle.
--
-- Dieselbe Zeile stand zweimal in dieser Datei, und mit 0.43.0 kam
-- eine dritte in Module/Faehigkeitenbalken dazu, mit 0.44.0 eine
-- vierte in Module/Heilvorschau. Die Prüfung gerippe_dry 5b zählt
-- die Dateien, in denen der Vorgabepfad vorkommt, und hat beide Male
-- sofort angeschlagen.
--
-- SEIT 0.54.0 AUS DEM EINTRAG. Die Kennung sagt, welcher Balken
-- gemeint ist; ohne sie der erste. Gibt es gar keinen, gilt die
-- Vorgabe aus Kern/Aussehen -- genau wie vorher, wenn der Abschnitt
-- fehlte.
function M.Textur(rahmen, kennung)
    local e = Eintrag(rahmen, kennung)
    local pfad = e and e.wert
    if type(pfad) == "string" and pfad ~= "" then return pfad end
    return R_TEXTUR
end

-------------------------------------------------
-- Glatter Lauf
--
-- Enum.StatusBarInterpolation: Immediate = 0, ExponentialEaseOut = 1.
-- Wir schlagen den Wert nach, statt 1 zu schreiben -- ein Client ohne
-- das Enum bekommt nil, und SetValue ohne zweites Argument ist
-- gültig.
-------------------------------------------------
local GLATT = Enum and Enum.StatusBarInterpolation
    and Enum.StatusBarInterpolation.ExponentialEaseOut or nil
M.GLATT = GLATT

-------------------------------------------------
-- Farbe
-------------------------------------------------
-- DIE KLASSENFARBE HOLT SICH DIESE DATEI, SIE RECHNET SIE NICHT
-- (0.55.0).
--
-- Bis 0.54.1 standen die zehn Zeilen aus Rahmen/Indikator.lua hier
-- ein zweites Mal. Der Kommentar dort sagte, das sei Absicht (Rahmen/
-- lädt vor Module/ und darf nicht von Module/ abhängen) und "wenn
-- es eine dritte Stelle gibt, gehört das nach Kern/Werte.lua".
--
-- Die dritte Stelle kam mit 0.55.0 beinahe (Faehigkeiten- und
-- Ressourcenbalken bekamen dieselben Farbquellen). Statt umzuziehen
-- fällt die zweite weg: die Abhängigkeit geht hier in die ERLAUBTE
-- Richtung -- Module/ darf von Rahmen/ holen, und diese Datei tut es
-- ohnehin an zwanzig Stellen (local I = S.rahmen.indikator).
--
-- M.Klassenfarbe bleibt als Name stehen: der Bericht und der
-- Trockenlauf fragen danach, und ein Name, den man umbenennt, weil
-- sich dahinter etwas ändert, kostet mehr als er bringt.
local function Klassenfarbe(charakter)
    return I.Klassenfarbe(charakter)
end
M.Klassenfarbe = Klassenfarbe

-- Der ungemessene Weg: drei Zahlenkurven, je eine für Rot, Grün,
-- Blau. UnitHealthPercent liefert mit einer Kurve das Ergebnis der
-- Kurvenauswertung -- eine geheime ZAHL, und die darf direkt in
-- SetVertexColor (AllowedWhenTainted, Aspekt VertexColor). So wird
-- nichts ausgepackt und nichts verglichen.
--
-- SetVertexColor auf der Balkentextur, nicht SetStatusBarColor: dass
-- letzteres Geheimwerte annimmt, ist im Feld bestritten, die Textur
-- ist der unbestrittene Weg.
-- JE SKALA gemerkt, nicht EINE Kurvenschar. Seit 0.7.1 steht
-- prozentSkala je Rahmen, und zwei Rahmen dürfen verschieden stehen.
-- Mit einer einzigen Schar gewänne der Rahmen, der zuerst gezeichnet
-- wurde, und die anderen färbten still falsch -- ein Fehler, den man
-- an der Farbe nicht erkennt. false heißt "für diese Skala schon
-- gescheitert", nil heißt "noch nicht versucht".
local kurvenJe = {}
local verlaufGeht = nil
local verlaufGrund = "noch nicht geprüft"

-- Stützpunkte: Anteil -> Rot, Grün, Blau. Der Anteil steht hier im
-- Bereich 0 bis 1; die Skala aus der Einstellung streckt ihn, falls
-- UnitHealthPercent auf diesem Client 0 bis 100 liefert. Welches von
-- beiden gilt, ist NICHT belegt -- Blizzards Doku sagt nur
-- "percentage value". Dass CurveConstants.ScaleTo100 als
-- "[0,1] -> [0,100]" mitgeliefert wird, spricht für 0 bis 1.
--
-- Falsch geraten fällt sofort auf: bei Skala 1 und echtem Bereich
-- 0..100 liegt jeder Wert rechts vom letzten Punkt, der Balken ist
-- also immer grün. Dann in der Einstellung auf 100 stellen.
local STUETZEN = {
    {0.00, 0.90, 0.10, 0.10},
    {0.35, 0.95, 0.75, 0.10},
    {0.70, 0.20, 0.75, 0.25},
    {1.00, 0.20, 0.75, 0.25},
}

-- Die Verlaufsfarbe zu einem ANTEIL (0 bis 1), aus denselben Stützen
-- gerechnet, aus denen die Kurven entstehen. Der echte Balken braucht
-- das nicht -- sein Wert ist geheim, und die Kurve wertet der Client
-- aus. Module/Gruppenprobe hat einen erfundenen, lesbaren Wert und
-- soll trotzdem dieselbe Farbe zeigen (0.98.0).
function M.VerlaufFarbe(anteil)
    local a = W.Zahl(anteil) or 1
    if a < 0 then a = 0 elseif a > 1 then a = 1 end
    for i = 2, #STUETZEN do
        local u, o = STUETZEN[i - 1], STUETZEN[i]
        if a <= o[1] then
            local t = (o[1] > u[1]) and (a - u[1]) / (o[1] - u[1]) or 0
            return u[2] + (o[2] - u[2]) * t, u[3] + (o[3] - u[3]) * t,
                u[4] + (o[4] - u[4]) * t
        end
    end
    local l = STUETZEN[#STUETZEN]
    return l[2], l[3], l[4]
end

local function KurvenBauen(skala)
    local erzeuger = C_CurveUtil and C_CurveUtil.CreateCurve
    if type(erzeuger) ~= "function" then
        verlaufGrund = "C_CurveUtil.CreateCurve fehlt"
        return nil
    end
    if not (Enum and Enum.LuaCurveType and Enum.LuaCurveType.Linear) then
        verlaufGrund = "Enum.LuaCurveType fehlt"
        return nil
    end

    local satz = {}
    for kanal = 1, 3 do
        local kurve = W.Ruf(erzeuger)
        if not kurve then
            verlaufGrund = "CreateCurve liefert nichts"
            return nil
        end
        -- W.Gelingt, nicht W.Ruf: SetType und AddPoint geben laut
        -- Blizzards Doku NICHTS zurück. W.Ruf liefert dann nil, und
        -- das als Fehlschlag zu lesen hat in 0.4.0 den ganzen Weg
        -- abgeschaltet, obwohl er lief.
        if not W.Gelingt(kurve.SetType, kurve, Enum.LuaCurveType.Linear) then
            verlaufGrund = "SetType wirft"
            return nil
        end
        for _, p in ipairs(STUETZEN) do
            if not W.Gelingt(kurve.AddPoint, kurve, p[1] * skala, p[kanal + 1]) then
                verlaufGrund = "AddPoint wirft"
                return nil
            end
        end
        satz[kanal] = kurve
    end
    return satz
end

-- Einmal probieren, Ergebnis merken. Ein pcall je Auffrischung wäre
-- bei UNIT_HEALTH zu teuer -- das Ereignis feuert für jede Charakter in
-- Sichtweite.
local function Skala(e)
    local n = W.Zahl(e and e.prozentSkala)
    if n ~= 1 and n ~= 100 then n = 1 end
    return n
end
M.Skala = Skala

-- Die Kurvenschar für EINE Skala. Gebaut wird höchstens einmal je
-- Skala; ein Fehlschlag wird als false gemerkt, damit nicht bei jedem
-- Auffrischen neu probiert wird.
local function Kurven(skala)
    local satz = kurvenJe[skala]
    if satz == false then return nil end
    if satz ~= nil then return satz end
    satz = KurvenBauen(skala)
    kurvenJe[skala] = satz or false
    return satz
end

local function VerlaufProbe(skala)
    if skala ~= 1 and skala ~= 100 then skala = 1 end
    if verlaufGeht ~= nil then
        -- Der Client kann den Weg; ob die Kurven für DIESE Skala
        -- stehen, ist eine zweite Frage.
        return verlaufGeht and Kurven(skala) ~= nil
    end
    verlaufGeht = false
    if type(UnitHealthPercent) ~= "function" then
        verlaufGrund = "UnitHealthPercent fehlt"
        return false
    end
    local satz = Kurven(skala)
    if not satz then return false end
    -- Probeauswertung auf dem Spieler. Wirft sie, bleibt der Weg aus.
    -- Der Rückgabewert ist ein Geheimwert, also nicht nil -- nur ein
    -- Wurf oder ein leerer Rückgabesatz ergibt hier nil.
    if not W.Gelingt(UnitHealthPercent, "player", false, satz[1]) then
        verlaufGrund = "UnitHealthPercent wirft mit Kurve"
        return false
    end
    verlaufGeht = true
    verlaufGrund = "traegt"
    return true
end
M.VerlaufProbe = VerlaufProbe

-- Nach einer Skalenänderung müssen die Kurven neu gebaut werden.
function M.VerlaufNeu(skala)
    kurvenJe, verlaufGeht, verlaufGrund = {}, nil, "noch nicht geprüft"
    return VerlaufProbe(skala)
end

-------------------------------------------------
-- Anlegen und Geometrie
-------------------------------------------------
local function BalkenAnlegen(knopf, eintrag)
    -- Welche der drei Ebenen, sagt der Eintrag. I.EbeneZu ist die EINE
    -- Stelle, die aus dem Schlüssel einen Rahmen macht. Die Vorgabe
    -- im Katalog ist "flaeche" -- dort lag der Balken bis 0.53.0, und
    -- dort hängt die Maske des Knopfes.
    local eltern = I.EbeneZu(eintrag and eintrag.ebene,
        knopf.flaeche, knopf.mitte, knopf.ueber) or knopf.flaeche

    local balken = CreateFrame("StatusBar", nil, eltern)
    balken:SetStatusBarTexture(R_TEXTUR)
    balken:SetMinMaxValues(0, 1)
    balken:SetValue(1)

    -- Der Verlustanteil: eine dunkle Fläche hinter dem Balken. Nicht
    -- berechnet, nur sichtbar, wo der Balken nicht füllt.
    --
    -- KIND DES BALKENS, nicht des Knopfes: bei mehreren Balken hätte
    -- der Knopf sonst mehrere Verlustflächen übereinander, und keine
    -- wüsste, zu wem sie gehört.
    local verlust = balken:CreateTexture(nil, "BACKGROUND")
    verlust:SetTexture(R_TEXTUR)
    verlust:SetAllPoints(balken)

    balken.verlust = verlust
    balken.knopf = knopf
    return balken
end

-- Lage und Maße aus dem Eintrag.
--
-- GERECHNET WIRD IN I.FlaechenMasse und nicht hier: dieselbe Funktion
-- bemisst das Abbild im Designer. Dort steht auch, warum 0 bei beiden
-- Achsen das Maß des Knopfes heißt und nicht die Vorgabehöhe eines
-- Balkens.
--
-- Verankert am KNOPF und nicht am Elternteil: die Ebene sagt, WORAUF
-- der Balken liegt, nicht WOGEGEN er gemessen wird.
local function Geometrie(balken, eintrag, knopf)
    local breite, hoehe = I.FlaechenMasse(eintrag, knopf)
    local anker = eintrag and eintrag.anker
    if type(anker) ~= "string" then anker = "TOPLEFT" end
    balken:ClearAllPoints()
    P.Punkt(balken, anker, knopf, anker,
        W.Zahl(eintrag and eintrag.x) or 0,
        W.Zahl(eintrag and eintrag.y) or 0)
    P.Groesse(balken, breite, hoehe)
    -- Senkrecht füllt von unten (0.94.0); Module/Heilvorschau liest
    -- die Richtung am Balken ab und hängt sich an dessen Oberkante.
    I.BalkenRichten(balken, eintrag)
    -- Der Akzentrand (0.110.0), siehe Rahmen/Indikator.Akzent.
    I.Akzent(balken, eintrag)
    balken.eintrag = eintrag
    balken:Show()
end

-------------------------------------------------
-- Aussehen
-------------------------------------------------
-- DER FARBVERLAUF, FUER SICH (0.168.8). Die Farbe hängt an der
-- Gesundheit -- also muss sie bei JEDEM UNIT_HEALTH neu, nicht nur
-- beim Vollauffrischen. Bis dahin stand das in AussehenStellen, und
-- das läuft nur bei "neu": der Balken schrumpfte und blieb grün
-- (Revision, Fund 3.2). Rückgabe: ob der Verlauf gefärbt hat.
local function VerlaufFaerben(tex, e, charakter)
    if not (tex and e and e.verlauf and charakter) then return false end
    local skala = Skala(e)
    if not VerlaufProbe(skala) then return false end
    local kurven = Kurven(skala)
    -- Drei geheime Zahlen, direkt in den Setter. Kein Lesen.
    tex:SetVertexColor(
        UnitHealthPercent(charakter, false, kurven[1]),
        UnitHealthPercent(charakter, false, kurven[2]),
        UnitHealthPercent(charakter, false, kurven[3]))
    return true
end
M.VerlaufFaerben = VerlaufFaerben

local function AussehenStellen(balken, eintrag, charakter)
    if not balken then return end
    local verlust = balken.verlust
    local e = eintrag or LEER

    local fv = type(e.farbeVerlust) == "table" and e.farbeVerlust or R_VERLUST
    if verlust then
        verlust:SetVertexColor(fv[1], fv[2], fv[3], fv[4] or 1)
    end

    -- Die Textur steht im Eintrag und wird bei jedem Auffrischen neu
    -- gesetzt -- billiger, als einen zweiten "was"-Wert einzuführen.
    local pfad = (type(e.wert) == "string" and e.wert ~= "")
        and e.wert or R_TEXTUR
    W.Gelingt(balken.SetStatusBarTexture, balken, pfad)
    if verlust then W.Gelingt(verlust.SetTexture, verlust, pfad) end

    local tex = balken:GetStatusBarTexture()
    if not tex then return end

    -- KACHELUNG. Ohne das wird ein kachelbarer Atlas über die ganze
    -- Balkenbreite GESTRECKT statt gekachelt -- das Muster wird breit
    -- und flau, und man sieht nicht, dass es falsch ist.
    --
    -- Belegt, nicht geraten: Blizzard liest dieselbe Stelle und setzt
    -- dasselbe. Blizzard_UIWidgets/Blizzard_UIWidgetTemplateBase.lua,
    -- UpdateBarFill -- in beiden Quellbäumen zeichengleich:
    --     self:SetStatusBarTexture(fillAtlas)
    --     self:GetStatusBarTexture():SetHorizTile(info.tilesHorizontally)
    -- Die Frage selbst stellt Kern/Aussehen.lua; hier wird nur
    -- gesetzt. Immer, auch mit false: SetHorizTile hat laut Doku die
    -- Vorgabe false, und ein Wechsel von einem kachelnden Atlas zu
    -- einer glatten Datei muss den Schalter wieder umlegen.
    -- SEIT 0.76.0 UEBER A.KachelStellen: eine eigene Datei braucht
    -- zum Kacheln auch den Wiederholungsmodus, und das weiss die eine
    -- Stelle in Kern/Aussehen. Die Verlustspur traegt dieselbe Datei
    -- und bekommt dasselbe.
    if A and type(A.KachelStellen) == "function" then
        A.KachelStellen(tex, pfad)
        if verlust then A.KachelStellen(verlust, pfad) end
    end

    if VerlaufFaerben(tex, e, charakter) then return end

    -- KLASSE, DANN GESINNUNG, DANN DIE EIGENE FARBE (0.55.0).
    --
    -- Bis 0.54.1 stand hier nur die Klassenfarbe. Gemeldet war "bei
    -- den Gruppenzielen funktioniert die Klassenfarbe nicht" -- und
    -- das war keiner: ein Gruppenziel ist meistens ein NPC, und ein
    -- NPC hat keine Klasse. UnitClassBase ist außerdem
    -- MayReturnNothing UND SecretWhenUnitIdentityRestricted,
    -- UnitSelectionColor dagegen trägt keine Geheimmarke -- die
    -- Gesinnung ist also die robustere Quelle, gerade für die
    -- zusammengesetzten Token der Gruppenziele.
    --
    -- GEHOLT WIRD DIE WEICHE, NICHT ABGESCHRIEBEN: I.BalkenFarbe ist
    -- dieselbe, die I.Fuellen für Text, Symbol, Kasten und Rahmen
    -- nimmt. Vorher stand hier eine halbe Abschrift davon.
    -- DAS ALPHA BLEIBT DAS DER EINGESTELLTEN FARBE, auch wenn die
    -- Klassen- oder Gesinnungsfarbe gewinnt. Die Weiche gibt
    -- absichtlich nur r, g, b -- die Deckkraft steht im Eintrag und
    -- gehört nicht einer Farbquelle.
    --
    -- Hier stand bis zur Auslieferung eine feste 1. Ein
    -- halbdurchsichtiger Lebensbalken wäre damit deckend geworden,
    -- sobald man den Haken setzt. Module/Faehigkeitenbalken macht es
    -- an derselben Weiche richtig (es behält grund[4]) und begründet
    -- es dort auch -- zwei Module an EINER Weiche dürfen nicht zwei
    -- Antworten auf dieselbe Frage geben.
    local f = type(e.farbe) == "table" and e.farbe or R_EIGEN
    local alpha = f[4] or 1
    do
        local r, g, b = I.BalkenFarbe(e, charakter)
        if r then tex:SetVertexColor(r, g, b, alpha); return end
    end

    tex:SetVertexColor(f[1], f[2], f[3], alpha)
end

-- Runde Ecken: eine Neun-Teile-Maske auf der ganzen Fläche, an die
-- Fülltextur und an die Verlustfläche gehängt.
--
-- 0.4.0 hat das mit vier Kreisquadranten und einer Treppe aus
-- Farbflächen versucht, weil es im Spiel keine Gegenform
-- ("Quadrat minus Kreis") als Textur gibt. Das sah gestuft aus. Die
-- Maske braucht die Gegenform gar nicht: sie schneidet die Textur
-- selbst zu, und zwar kantengeglättet.
--
-- Die Maske liegt auf der GANZEN Fläche, nicht auf der Füllung. Die
-- Fülltextur schrumpft darunter -- damit ist das linke Ende rund und
-- das rechte Ende eines halb gefüllten Balkens gerade. So soll es
-- sein.
-- NUR NOCH ANHAENGEN, NICHT MEHR BESTIMMEN (0.54.0).
--
-- Bis 0.53.0 rief diese Datei A.Maske MIT dem Radius und war damit
-- sein Besitzer. Das ging, solange es den Balken auf jedem Knopf gab.
-- Als Indikator kann er fehlen -- und ein Besitzer, den es nicht
-- immer gibt, ist keiner. Seit 0.54.0 setzt Module/Grund.lua den
-- Radius (es läuft auf jedem Knopf und liest ihn ohnehin); hier wird
-- A.Maske OHNE Radius gerufen, und das heißt "ich hänge mich nur an"
-- (Begründung in Kern/Aussehen.lua bei A.Maske).
local function MaskeStellen(knopf, balken)
    local A = S.kern.aussehen
    if not A or type(A.Maske) ~= "function" then return end
    if not balken then return end
    if balken.maskeDa then return end

    local maske = A.Maske(knopf.flaeche)
    if not maske then return end
    maske:An(balken:GetStatusBarTexture())
    maske:An(balken.verlust)
    balken.maskeDa = maske
end

-------------------------------------------------
-- Die Glanzkante
--
-- Zwei Texturen oben auf dem Lebensbalken:
--
--   glanzLinie     einen Bildpunkt hoch, über die volle Breite, weiß.
--   glanzSchimmer  von der Oberkante bis zur Mitte, oben hell, nach
--                  unten auslaufend.
--
-- BEIDE TRAGEN DIE KNOPFMASKE. Ohne sie stünden sie über die runden
-- Ecken hinaus, und eine weiße Linie, die quer über eine
-- abgeschnittene Ecke läuft, sieht man erst im Spiel.
--
-- Geholt wird die Maske mit A.Maske(knopf.flaeche) OHNE Radius: seit
-- 0.9.2 gibt es EINE Maske je Knopf, und wer sich nur anhängt, darf
-- ihren Radius nicht mitsetzen -- sonst zieht der Anhänger den eben
-- gestellten Wert auf seinen eigenen Rückfall zurück. Die Begründung
-- steht ausführlich in Kern/Aussehen.lua bei A.Maske.
--
-- KEINE KAMPFAUFSCHIEBUNG, anders als beim Schatten: hier entsteht
-- kein Rahmen. Der Schatten braucht einen eigenen Frame (er muss unter
-- dem Knopf liegen), und ein Frame als Kind eines geschützten Knopfes
-- erbt dessen Schutz. Eine Textur ist kein Rahmen.
-------------------------------------------------
local GLANZ_LINIE = 0.7         -- Deckkraft der Linie bei Stärke 100 %
local GLANZ_SCHIMMER = 0.24     -- Deckkraft des Schimmers oben bei 100 %

-- Trägt dieser Client den Verlauf? Einmal gefragt, Ergebnis gemerkt --
-- GlanzStellen läuft bei jedem Auffrischen des Aussehens.
local glanzGeht = nil
local glanzGrund = "noch nicht geprüft"

-- SetGradient, BELEGT und nicht vermutet.
--
-- Blizzard_APIDocumentationGenerated/SimpleTextureBaseAPIDocumentation.lua,
-- Zeile 439 in BEIDEN Quellbäumen (forever 1.60.1 und retail 12.1.5),
-- zeichengleich:
--     Name = "SetGradient", SecretArguments = "AllowedWhenUntainted",
--     orientation (Orientation), minColor / maxColor
--     (colorRGBA, Mixin = ColorMixin)
-- Es gibt dort KEINEN Returns-Block. Der Rückgabewert taugt also nicht
-- als Erfolgszeichen -- darum W.Gelingt und nicht W.Ruf. Genau dieser
-- Fehler hat in 0.4.0 den Farbverlauf abgeschaltet, obwohl er lief.
--
-- AllowedWhenUntainted heißt: GEHEIME Argumente nimmt sie von einem
-- Addon nicht. Hier gehen nur Zahlen aus der Datenbank hinein, nie ein
-- Wert aus der Spiel-API -- die Frage stellt sich also nicht.
--
-- WELCHES ENDE OBEN LIEGT, sagt die Doku nicht. Blizzards eigener Code
-- sagt es: Blizzard_NamePlates.lua, NamePlateBorderTemplateMixin.
-- SetUnderlineColor (forever Zeile 655, retail Zeile 640) setzt Top
-- auf durchsichtig, Bottom auf die volle Farbe und den beiden Seiten
--     SetGradient("VERTICAL", CreateColor(r,g,b,a), CreateColor(r,g,b,0))
-- Die Seiten müssen zu Top und Bottom passen, also ist minColor UNTEN
-- und maxColor OBEN. Darum steht hier unten die 0 und oben der helle
-- Wert -- der Schimmer läuft zur Mitte des Balkens hin aus.
--
-- DIE STAERKE STEHT IM VERLAUF -- und das ist die Behebung eines
-- gemeldeten Fehlers:
--
--   "der regelr für die Glanzkante ist ohne Funktion aktuell schein
--    überall Glanzkante auf maximal eingestellt"
--
-- In 0.11.0 stand sie in der SCHEITELFARBE, und der Verlauf lief
-- immer von 0 auf 1. Die Überlegung war, beides multipliziere sich.
-- DAS IST FALSCH: SetVertexColor und SetGradient schreiben DENSELBEN
-- KANAL, die Scheitelfarben des Vierecks, und der spätere Aufruf
-- gewinnt. SchimmerStellen lief NACH SetVertexColor -- der Schimmer
-- stand damit immer auf 1, also auf Anschlag, und der Regler war
-- wirkungslos.
--
-- Belegt in Blizzards eigenem Code: Blizzard_SharedXML/MarchingAnts.lua
-- setzt in SetColor (Z. 136-143) allen fünf Texturen eine
-- Scheitelfarbe und in SetGradient (Z. 145-170) denen, die einen
-- Verlauf bekommen, einen Verlauf -- und denen, die "den vollen
-- Verlauf nicht bekommen", ERSATZWEISE eine flache Scheitelfarbe
-- (Z. 161-162 und 167-168, Kommentar dort: "TODO: Interpolate the
-- sides that don't get the full gradient"). Entweder-oder, nie
-- beides. In beiden Quellbäumen trägt keine einzige Textur beides.
--
-- Die Sorge von 0.11.0 -- eine Maske könnte den Verlauf schlucken --
-- hat sich damit erledigt: eine Maske wirkt je Bildpunkt auf das
-- Alpha, Scheitelfarben sind ein anderer Weg, und der Nutzer SIEHT
-- den Schimmer ja. Er sieht ihn nur immer voll.
local function SchimmerStellen(tex, staerke)
    if type(tex.SetGradient) ~= "function" then return false, "SetGradient fehlt" end
    if type(CreateColor) ~= "function" then return false, "CreateColor fehlt" end
    local unten = W.Ruf(CreateColor, 1, 1, 1, 0)
    local oben = W.Ruf(CreateColor, 1, 1, 1,
        math.min(1, GLANZ_SCHIMMER * (staerke or 1)))
    if not (unten and oben) then return false, "CreateColor liefert nichts" end
    if not W.Gelingt(tex.SetGradient, tex, "VERTICAL", unten, oben) then
        return false, "SetGradient wirft"
    end
    return true, "trägt"
end
M.SchimmerStellen = SchimmerStellen

local function GlanzStellen(knopf, balken, eintrag)
    if not balken then return end
    local e = eintrag or LEER
    local an = e.glanz and true or false
    -- Solange der Schalter aus ist und noch nichts angelegt wurde,
    -- entsteht nichts. Zwei Texturen je Balken sind bei 40 Knöpfen 80.
    if not an and not balken.glanzLinie then return end

    if not balken.glanzLinie then
        local linie = balken:CreateTexture(nil, "OVERLAY", nil, 1)
        linie:SetTexture(A.WEISS)
        linie:SetPoint("TOPLEFT", balken, "TOPLEFT", 0, 0)
        linie:SetPoint("TOPRIGHT", balken, "TOPRIGHT", 0, 0)
        -- Ein Bildpunkt, nicht eine UI-Einheit: P.Hoehe rundet auf
        -- ganze Bildpunkte und lässt nie null übrig.
        P.Hoehe(linie, 1)

        -- Von der Oberkante bis zur Mitte: BOTTOMRIGHT an den
        -- Ankerpunkt RIGHT des Balkens, also auf halbe Höhe.
        local schimmer = balken:CreateTexture(nil, "OVERLAY", nil, 0)
        schimmer:SetTexture(A.WEISS)
        schimmer:SetPoint("TOPLEFT", balken, "TOPLEFT", 0, 0)
        schimmer:SetPoint("BOTTOMRIGHT", balken, "RIGHT", 0, 0)

        balken.glanzLinie = linie
        balken.glanzSchimmer = schimmer

        -- Die Knopfmaske, nur anhängen. Gibt es keine (dieser Client
        -- kann keine runden Ecken), bleibt die Kante ungeschnitten --
        -- dann sind aber auch die Ecken eckig, und das ist richtig so.
        local maske = (A and type(A.Maske) == "function")
            and A.Maske(knopf.flaeche) or nil
        if maske then
            maske:An(linie)
            maske:An(schimmer)
            balken.glanzMaske = maske
        end
    end

    local linie = balken.glanzLinie
    local schimmer = balken.glanzSchimmer
    local staerke = W.Zahl(e.glanzStaerke) or 100
    staerke = staerke / 100

    -- Die LINIE trägt ihre Stärke in der Scheitelfarbe: sie hat
    -- keinen Verlauf, es gibt also nichts, was sie überschriebe.
    linie:SetVertexColor(1, 1, 1, math.min(1, GLANZ_LINIE * staerke))
    -- DER SCHIMMER trägt seine IM VERLAUF, und er bekommt KEINE
    -- Scheitelfarbe: sie wäre eine Zeile, die aussieht, als bestimme
    -- sie etwas, und die der nächste Aufruf wegwischt. Genau daran
    -- ist der Regler in 0.11.0 gescheitert.
    local geht, grund = SchimmerStellen(schimmer, staerke)
    glanzGeht, glanzGrund = geht, grund

    -- Ein- und Ausschalten über Alpha, nicht über Show/Hide: dieselbe
    -- Begründung wie beim Schatten (Module/Grund.lua). Der Schimmer
    -- bleibt zusätzlich aus, wenn der Verlauf nicht trägt -- ohne
    -- Verlauf wäre er eine deckende weiße Fläche über der halben
    -- Balkenhöhe, und das ist kein Schimmer, sondern ein Fehler.
    linie:SetAlpha(an and 1 or 0)
    schimmer:SetAlpha((an and geht) and 1 or 0)
end

-------------------------------------------------
-- Auffrischen
-------------------------------------------------
-- AUS EINTRAEGEN WERDEN BALKEN. Mehrfach ausführbar: was schon steht,
-- bleibt stehen, was verschwunden ist, wird stillgelegt. Ein Rahmen
-- lässt sich in WoW nicht löschen -- wer ihn wegwirft, hat ihn beim
-- nächsten Mal doppelt.
local function Stilllegen(balken)
    if not balken then return end
    W.Gelingt(balken.Hide, balken)
end

local function Aufbauen(knopf)
    local satz = Satz(knopf)
    local liste = Eintraege(knopf.rahmen)

    local da = {}
    for _, e in ipairs(liste) do
        local k = Kennung(e)
        if k then da[k] = true end
    end
    for kennung, balken in pairs(satz) do
        if not da[kennung] then Stilllegen(balken) end
    end

    for _, e in ipairs(liste) do
        local kennung = Kennung(e)
        if kennung then
            local balken = satz[kennung]
            if not balken then
                balken = BalkenAnlegen(knopf, e)
                satz[kennung] = balken
            end
            Geometrie(balken, e, knopf)
        end
    end
end
M.Aufbauen = Aufbauen

local function Anlegen(knopf)
    Aufbauen(knopf)
end

local function Auffrischen(knopf, charakter, was)
    -- "indikatoren" KOMMT DAZU (0.54.0): seit Lage und Aussehen aus
    -- der Vorlage kommen, ist eine Änderung an den Indikatoren genau
    -- das, was dieses Modul angeht. Ohne diese Zeile stünde ein
    -- frisch angelegter Balken erst nach dem nächsten Größenwechsel
    -- da.
    local neu = (was == nil or was == "aussehen" or was == "groesse"
        or was == "indikatoren")
    if not (neu or was == "leben") then return end

    if neu then Aufbauen(knopf) end

    local satz = knopf.teile[NAME]
    if type(satz) ~= "table" then return end

    if neu then
        for _, e in ipairs(Eintraege(knopf.rahmen)) do
            local kennung = Kennung(e)
            local balken = kennung and satz[kennung]
            if balken then
                AussehenStellen(balken, e, charakter)
                -- MaskeStellen zuerst, GlanzStellen danach. Das ist
                -- Vorsorge, KEINE Abhängigkeit: beide holen A.Maske
                -- OHNE Radius und hängen sich nur an -- den Radius
                -- besitzt seit 0.54.0 Module/Grund.lua. Wer die zwei
                -- Zeilen tauscht, bricht nichts.
                MaskeStellen(knopf, balken)
                GlanzStellen(knopf, balken, e)
            end
        end
    else
        -- NUR DER WERT HAT SICH GEAENDERT -- und mit ihm die Farbe des
        -- Verlaufs. Ohne Verlauf kostet das eine Schleife über die
        -- (meist eine) Leiste und sonst nichts.
        for _, e in ipairs(Eintraege(knopf.rahmen)) do
            if e.verlauf then
                local kennung = Kennung(e)
                local balken = kennung and satz[kennung]
                if balken then
                    VerlaufFaerben(balken:GetStatusBarTexture(), e, charakter)
                end
            end
        end
    end

    -- DER WERT GEHT AN ALLE. Beide Werte dürfen geheim sein: nicht
    -- vergleichen, nicht rechnen, nur weiterreichen -- und darum
    -- EINMAL fragen und an jeden Balken desselben Knopfes geben.
    local max = UnitHealthMax(charakter)
    local wert = UnitHealth(charakter)
    -- Tot oder Geist: leer (0.157.1). Ein Geist hat 1 Leben.
    if W.Tot(charakter) then wert = 0 end
    for _, balken in pairs(satz) do
        balken:SetMinMaxValues(0, max)
        balken:SetValue(wert, GLATT)
    end
end

K.ModulAnmelden("lebensbalken", Anlegen, Auffrischen)

-- Nach einer Änderung an der Vorlage: alles neu stellen.
function M.Anwenden()
    K.AlleAuffrischen("indikatoren")
end

-------------------------------------------------
-- Die Quelle
--
-- Wie beim Faehigkeitenbalken und den zwei Ressourcenarten: genau
-- eine Quelle, die genau diese Art trägt. KEINE "ereignisse" -- dieses
-- Modul hat seinen eigenen Lauscher (ganz unten); "fuellen" tut
-- nichts, weil der echte Balken über Auffrischen gefüllt wird.
--
-- SIE HEISST NICHT "leben": diese Quelle gibt es schon, sie trägt den
-- Lebenswert als TEXT ("70%"). Zwei Quellen desselben Namens wären
-- zwei Wahrheiten über einen Schlüssel.
-------------------------------------------------
-- DIE VORSCHAU DES DESIGNERS, seit 0.64.0.
--
-- Verlangt: "das Template bitte immer mit vollem Lebensbalken und den
-- Einstellungen die dafuer gesetzt wurden wie zum Beispiel
-- Klassenfarbe usw." -- und ausdruecklich am echten Charakter: "es
-- soll ja gerade der aktuelle Charakter gezeigt werden".
--
-- WARUM HIER UND NICHT IN Rahmen/Indikator. Dort stand die Farbe des
-- Vorschaubalkens als FESTE Zahlenreihe {0.2, 0.7, 0.3, 1} -- Zeichen
-- fuer Zeichen das R_EIGEN dieser Datei, also eine Abschrift und damit
-- zwei Wahrheiten ueber eine Vorgabefarbe (Regel 11). Und weil sie
-- fest war, kam KEINE Einstellung an: wer die Klassenfarbe anhakte,
-- sah im Designer weiter Gruen.
--
-- WARUM DIE WEICHE IN I.Fuellen NICHT GEREICHT HAETTE. Sie gibt bei
-- einer angemeldeten Quelle ab und kehrt zurueck, noch vor dem
-- Farbblock -- und angemeldet war hier bisher ein leeres
-- "function() end". Die Farbweiche wurde fuer diese Art also nie
-- erreicht; ein Zweig fuer "lebensbalken" in Faerben() waere toter
-- Code gewesen. Gemessen, nicht vermutet: eine Sonde ueber I.Vorschau
-- zeigte vor diesem Umbau 0.20/0.70/0.30 statt der Klassenfarbe eines
-- Priesters (1/1/1).
--
-- EINDEUTIG, NICHT DOPPELT: Module/Indikatoren.Aufbauen ueberspringt
-- jede Art, fuer die I.NurVorschau wahr ist -- und das ist sie hier.
-- Am echten Knopf laeuft diese Funktion darum nie; gefaerbt wird dort
-- von Faerben() oben, mit derselben I.BalkenFarbe.
local function VorschauFuellen(teil, e, charakter)
    if type(teil) ~= "table" or not teil.fuellung then return end
    if type(e) ~= "table" then return end
    -- DIESELBE REIHENFOLGE WIE AM ECHTEN BALKEN (Faerben oben):
    -- erst die eigene Farbe als Grundwert, dann I.BalkenFarbe
    -- daruber, wenn Klassen- oder Gesinnungsfarbe etwas hergibt.
    local f = type(e.farbe) == "table" and e.farbe or R_EIGEN
    local alpha = f[4] or 1
    local r, g, b = I.BalkenFarbe(e, charakter)
    if not r then r, g, b = f[1], f[2], f[3] end
    teil.fuellung:SetColorTexture(r, g, b, alpha)
end

local function AnmeldenQuelle()
    if type(I) ~= "table" or type(I.QuelleAnmelden) ~= "function" then
        return false
    end
    return I.QuelleAnmelden(NAME, {
        beispiel = "Leben",
        arten = {[NAME] = true},
        fuellen = VorschauFuellen,
    }) and true or false
end
AnmeldenQuelle()

-------------------------------------------------
-- Bericht: das Werkzeug, mit dem der ungemessene Weg gemessen wird
-------------------------------------------------
function M.Bericht(rahmen)
    rahmen = rahmen or (S.kern.speicher and S.kern.speicher.RAHMEN_VORGABE)
    -- SEIT 0.54.0 AUS DEM EINTRAG. Gibt es keinen, steht der Bericht
    -- trotzdem da -- er misst, was dieser CLIENT kann, und das ist
    -- auch ohne Balken eine Auskunft. Was vom Eintrag abhängt, zeigt
    -- dann die Vorgaben, und die erste Zeile sagt, dass keiner da ist.
    local liste = Eintraege(rahmen)
    local e = liste[1] or LEER
    local z = {}
    z[#z + 1] = "Rahmen: " .. tostring(rahmen)
        .. " | Lebensbalken: " .. #liste
        .. (#liste == 0 and " (im Designer unter \"Lebensbalken\" anlegen)"
            or (" (gemessen am ersten: \"" .. tostring(e.kennung) .. "\")"))
    z[#z + 1] = "Interpolation: " .. (GLATT and ("Enum " .. tostring(GLATT))
        or "nicht vorhanden -- Balken laeuft hart")
    -- Die Textur gehört in den Bericht: ein Pfad, den es nicht gibt,
    -- wirft nicht, die Fläche bleibt leer -- und eine leere Fläche
    -- sieht aus wie ein kaputtes Addon. Hier steht, was der Client
    -- dazu sagt. Die ganze Auswahlliste steht in der Oberfläche
    -- (F.TexturBericht); ein Modul fragt die Oberfläche nicht.
    local pfad = M.Textur(rahmen)
    z[#z + 1] = "Balkentextur: " .. tostring(pfad)
    z[#z + 1] = "  trägt auf diesem Client: "
        .. ((A and A.BalkenTraegt and A.BalkenTraegt(pfad)) and "ja" or "nein")
        .. " (ein Tippfehler im Pfad kommt hier durch -- nur die"
        .. " Vorschau zeigt ihn)"
    z[#z + 1] = "  Atlas: " .. ((A and A.Atlas and A.Atlas(pfad))
        and "ja" or "nein, Dateipfad oder unbekannt")
    z[#z + 1] = "  kachelt waagerecht: "
        .. ((A and A.BalkenKachelt and A.BalkenKachelt(pfad)) and "ja" or "nein")

    z[#z + 1] = "Klassenfarbe: " .. (e.klassenfarbe and "an" or "aus")
    local r = Klassenfarbe("player")
    z[#z + 1] = "  Klasse des Spielers lesbar: " .. (r and "ja" or "nein")
    z[#z + 1] = "Farbverlauf (Eintrag): " .. (e.verlauf and "an" or "aus")
    z[#z + 1] = "  Kurvenweg trägt: " .. (VerlaufProbe(Skala(e)) and "ja" or "nein")
    z[#z + 1] = "  Grund: " .. verlaufGrund
    z[#z + 1] = "  Prozentskala: " .. tostring(e.prozentSkala or 1)
        .. " (auf 100 stellen, wenn der Balken immer grün bleibt)"
    z[#z + 1] = "  C_CurveUtil: " .. (type(C_CurveUtil) == "table" and "ja" or "nein")
    z[#z + 1] = "  UnitHealthPercent: "
        .. (type(UnitHealthPercent) == "function" and "ja" or "nein")
    z[#z + 1] = "Glanzkante: " .. (e.glanz and "an" or "aus")
        .. ", Stärke " .. tostring(e.glanzStaerke) .. " %"
    z[#z + 1] = "  CreateColor: "
        .. ((type(CreateColor) == "function") and "ja" or "nein")
        .. " (SetGradient nimmt ColorMixin-Objekte, keine Zahlen)"
    z[#z + 1] = "  Verlauf des Schimmers: "
        .. (glanzGeht == nil and "noch nicht versucht"
            or (glanzGeht and "trägt" or "trägt NICHT -- nur die Linie"))
        .. " (" .. tostring(glanzGrund) .. ")"
    local mitGlanz, mitBalken = 0, 0
    for k in pairs(K.alle) do
        local satz = k.teile and k.teile[NAME]
        if type(satz) == "table" then
            for _, b in pairs(satz) do
                mitBalken = mitBalken + 1
                if b.glanzLinie then mitGlanz = mitGlanz + 1 end
            end
        end
    end
    z[#z + 1] = "  Balken insgesamt: " .. mitBalken
        .. ", davon mit Glanzkante: " .. mitGlanz
    z[#z + 1] = "Runde Ecken: " .. ((S.kern.aussehen
        and S.kern.aussehen.KannRunden and S.kern.aussehen.KannRunden())
        and "ja" or "nein")
    return z
end

-- Eigener Lauscher: die Ereignisse kommen je Charakter, und welcher Knopf
-- dazu gehört, weiß nur der Knopf selbst.
local totMerker = {}     -- je Token: zuletzt tot?
M.totMerker = totMerker
local lauscher = CreateFrame("Frame")
lauscher:RegisterEvent("UNIT_HEALTH")
lauscher:RegisterEvent("UNIT_MAXHEALTH")
lauscher:SetScript("OnEvent", function(_, _, charakter)
    -- Nachschlagen statt über alle Knöpfe laufen: diese Ereignisse
    -- feuern für jede Charakter in Sichtweite. Der Token kommt aus einer
    -- Ereignisnutzlast -- ob er geheim sein kann, ist nicht belegt, und
    -- ein Geheimwert als Tabellenschlüssel wirft.
    if not W.Lesbar(charakter) then return end
    -- JEDER Knopf dieses Charakters, nicht einer: in einer Gruppe
    -- zeigen der Gruppenrahmen und der Spielerrahmen denselben Token
    -- "player". Die Begründung steht ausführlich in Rahmen/Knopf.lua.
    -- NUR, WAS SANA ZEIGT (0.168.9, Revision Fund 4.11): diese
    -- Ereignisse feuern für jede Einheit in Sichtweite -- jede
    -- Namensplakette im Kampf, jeder Fremde in der Stadt. Die
    -- Tot-Frage darunter kostete zwei Client-Aufrufe je Ereignis, auch
    -- wenn kein Knopf die Einheit trägt, und der Merker füllte sich
    -- mit fremden Token.
    local traeger = K.AlleZuEinheit(charakter)
    if type(traeger) ~= "table" or #traeger == 0 then return end
    K.EinheitAuffrischen(charakter, "leben")
    -- STIRBT ODER LEBT WIEDER (0.157.1): dann müssen auch der
    -- Ressourcenbalken und der Ressourcentext neu -- für die kommt beim
    -- Sterben kein eigenes Ereignis, die Ressource ändert sich ja
    -- nicht. Nur beim WECHSEL, nicht bei jedem Lebensereignis.
    local tot = W.Tot(charakter)
    if (totMerker[charakter] or false) ~= tot then
        totMerker[charakter] = tot
        K.EinheitAuffrischen(charakter, "ressource")
        K.EinheitAuffrischen(charakter, "kraft")
    end
end)
