--[[
Speicher: SanaDB, mit Vorgaben aufgefüllt.

Gespeichert wird nur, was der Nutzer eingestellt hat. Alles, was sich
aus dem Spiel ergibt, wird beim Laden neu ermittelt -- eine Datenbank,
die Zustand mitschleppt, veraltet still.

JE RAHMEN, SEIT 0.7.1
=====================
Die Vorlagen waren schon getrennt (Kern/Vorlage.lua, V.ARTEN), die
Moduleinstellungen nicht: "ressourcen", "aussehen" und "aggro"
standen je genau EINMAL unter SanaDB und galten für alles. Wer den
Eckradius am Spielerrahmen änderte, änderte ihn damit auch am
Gruppenrahmen. Genau das war nicht gewollt. ("ressourcen" gibt es
seit 0.53.0 nicht mehr -- der Balken ist ein Indikator geworden --,
die Begründung gilt den anderen unverändert.)

Diese vier Bereiche liegen jetzt unter

    SanaDB["rahmen"][<rahmen>][<bereich>]

mit <rahmen> aus Sp.RAHMEN. WARUM NACH RAHMEN GRUPPIERT und nicht nach
Bereich (SanaDB["ressourcen"][<rahmen>]):

  * Die Wanderung bleibt eindeutig. "rahmen" ist ein Schlüssel, den es
    vorher nicht gab -- "alt oder neu?" ist damit die Frage, ob
    SanaDB["aussehen"] noch da ist, und nicht die Frage, welche FORM
    SanaDB["aussehen"] gerade hat. Eine Wanderung, die die Gestalt
    desselben Schlüssels abtasten muss, ist eine, die man zweimal
    laufen lässt und dabei Daten verliert.
  * Ein vergessener Aufrufer fällt auf. Die vier alten Schlüssel sind
    nach dem Laden nicht mehr da; Pruefung/kern_dry.lua besteht
    darauf. Lägen sie weiter oben und trügen nur eine andere Form,
    liesse sich das nicht prüfen.
  * In der gespeicherten Datei steht beieinander, was zusammengehört:
    alles zum Spielerrahmen an einer Stelle.

Nicht getrennt sind "gruppe" (die Anordnung der Gruppenknöpfe),
"gruppenziel" (ob und wo der Zielknopf eines Mitglieds hängt),
"fenster", "schriften" und "charaktere" -- die sind nicht rahmenbezogen
oder schon je Rahmen aufgeteilt. Dass "gruppenziel" ZWEIMAL vorkommt --
einmal hier als Sache, einmal unter SanaDB["rahmen"] als Rahmen -- ist
dasselbe Nebeneinander wie bei "gruppe" und kein Versehen: das eine
sagt, OB es die Knöpfe gibt, das andere, wie EINER aussieht.

FUeNFTER BEREICH "klick", SEIT 0.12.0
=====================================
Dazugekommen ist "klick", die Klickbelegung. Sie war bis 0.11.0 global
UND wurde gar nicht gespeichert; eine Wanderung braucht es darum
nicht. Die Begründung steht unten an JE_RAHMEN["klick"].

JE RAHMEN AUCH DIE VORLAGEN, SEIT 0.9.4
=======================================
"vorlagen" hatte bis 0.9.3 genau zwei Einträge: "charakter" für alle
fünf Einzelrahmen gemeinsam und "gruppe". Wer im Designer die
Indikatoren des Zielrahmens anders legen wollte als die des
Spielerrahmens, konnte das nicht -- es gab nur die eine Wahl
"Charakterrahmen". Jetzt steht unter SanaDB["vorlagen"] je Rahmen aus
Sp.RAHMEN eine Vorlage, also sechs. Die Wanderung dazu steht weiter
unten (VorlagenWandern).
]]
local _, S = ...
local Sp = {}
S.kern.speicher = Sp

-- Kern/Werte.lua lädt vor dieser Datei (siehe die TOC). Gebraucht
-- wird es nur von Sp.Abdruck -- und dort nur, um einen Geheimwert
-- nicht anzufassen.
local W = S.kern.werte

-------------------------------------------------
-- Die SIEBEN Rahmen (seit 0.16.0; bis dahin sechs)
--
-- Der siebte ist "gruppenziel" -- das Ziel eines Gruppenmitglieds,
-- ein kleiner Knopf an jedem Gruppenknopf (Rahmen/Gruppenziel.lua).
-- Er steht in DIESER Liste und bekommt damit alles, was die sechs
-- haben: die vier Bereiche, eine Vorlage (V.ARTEN leitet sich aus
-- dieser Liste ab), die Rahmenwahl auf jeder Seite, die Vererbung
-- (als Quelle UND als Ziel) und eine eigene Klickzauberliste. Genau
-- das war verlangt -- "ein eigener, siebter Rahmen mit allen
-- Einstellungen".
--
-- Die Liste steht HIER und nicht in Rahmen/Charakter.lua: Kern/Speicher
-- lädt vor den Rahmenmodulen und muss beim Laden alle sieben auffüllen
-- können. Rahmen/Charakter.lua behält seine eigene Tabelle -- dort
-- stehen Charaktertoken, Blizzardnamen und Anfangsposition, also das,
-- was die Datenbank nichts angeht. Dass beide Listen dieselben
-- Schlüssel nennen, hält Pruefung/rahmen_dry.lua fest.
--
-- Lückenlose Liste: ipairs bricht am ersten nil ab.
-------------------------------------------------
local RAHMEN = {"spieler", "ziel", "zielziel", "fokus", "begleiter",
                "gruppe", "gruppenziel", "gruppenbegleiter", "gruppentanks",
                "boss"}
Sp.RAHMEN = RAHMEN

-- Welcher Rahmen gemeint ist, wenn keiner genannt wurde. Der
-- Gruppenrahmen, weil er der ist, den ein Heiler ansieht.
local RAHMEN_VORGABE = "gruppe"
Sp.RAHMEN_VORGABE = RAHMEN_VORGABE

-- Sp.RahmenZuArt gibt es nicht mehr (bis 0.9.3): es bildete die
-- Vorlagenart "charakter" auf den Spielerrahmen ab. Seit die Vorlagen
-- je Rahmen liegen, SIND Vorlagenart und Rahmen derselbe Schlüssel --
-- die Abbildung wäre die Identität und damit ein Name, der nichts mehr
-- tut. Wer einen Rahmen braucht, prüft ihn mit Sp.IstRahmen.

-- Gibt es diesen Rahmen?
function Sp.IstRahmen(rahmen)
    if type(rahmen) ~= "string" then return false end
    for i = 1, #RAHMEN do
        if RAHMEN[i] == rahmen then return true end
    end
    return false
end

-- Ist das einer der fünf EINZELRAHMEN -- also einer, den es GENAU
-- EINMAL gibt?
--
-- SEIT 0.16.0 SIND ZWEI RAHMEN KEINE EINZELRAHMEN, nicht einer:
-- "gruppe" und "gruppenziel". Entscheidend ist nicht der Name,
-- sondern die ANZAHL -- einen Zielknopf gibt es je Gruppenknopf,
-- also bis zu vierzig. Daran hängt heute zweierlei, und beides
-- will für "gruppenziel" dasselbe wie für "gruppe":
--
--   * Module/Ressourcenbalken.lua legt die Punkteleiste
--     (Kombopunkte, Runen ...) NUR auf Einzelrahmen an. Sie zeigt
--     die Ressource DES SPIELERS; vierzig Leisten, von denen keine
--     etwas anderes zeigt, wären teuer und sinnlos -- genau die
--     Begründung, die dort steht.
--   * Kern/Vorlage.lua gibt einer frisch angelegten Vorlage eines
--     Einzelrahmens Name UND Leben, einer der anderen nur den Namen.
--     Ein Zielknopf ist klein (60 x 20); zwei Textzeilen darin
--     liegen übereinander.
--
-- Die Frage steht hier und nicht bei den Aufrufern: sie kennt die
-- Sonderfälle, und die sind eine Eigenschaft der Liste oben,
-- keine eines Knopfes. Bis 0.9.3 hing daran das Feld knopf.art
-- ("charakter" oder "gruppe") -- ein zweiter Schlüsselraum neben
-- knopf.rahmen, und seit die Vorlagen je Rahmen liegen einer, der
-- keine Vorlage mehr benennt. Darum ist er weg und die Frage hier.
-- Die Rahmen, die es VIELFACH gibt. Eine Karte und keine Kette von
-- Vergleichen: ein achter Rahmen trägt sich hier mit einer Zeile
-- ein, und die Frage bleibt eine.
local MEHRFACH = {["gruppe"] = true, ["gruppenziel"] = true,
    ["gruppenbegleiter"] = true, ["gruppentanks"] = true,
    -- Die Bossrahmen (0.137.0): fuenf Knoepfe, ein Template.
    ["boss"] = true}
Sp.MEHRFACH = MEHRFACH

-------------------------------------------------
-- EIGENE FENSTER SIND RAHMEN, DIE ZUR LAUFZEIT DAZUKOMMEN (0.130.0)
--
-- Verlangt: "ich moechte gern selber Fenster erzeugen koennen" --
-- beliebig viele, jedes mit eigenem Template. Ein eigenes Fenster IST
-- ein Rahmen wie "gruppentanks": eigener Schluessel, eigene Vorlage,
-- eigene Bereiche. Nur steht sein Name nicht in der Liste oben, sondern
-- in der Datenbank (SanaDB["eigen"]), und er meldet sich hier an,
-- sobald die geladen ist (Rahmen/Eigen.lua).
--
-- IMMER MEHRFACH: ein eigenes Fenster zeigt Gruppenmitglieder.
--
-- ANGEHAENGT UND NIE EINGEFUEGT: die neun festen Rahmen behalten ihre
-- Plaetze, und wer mit ipairs ueber RAHMEN laeuft, sieht die eigenen
-- danach.
-------------------------------------------------
local EIGEN = {}
Sp.EIGEN = EIGEN
local RahmenAuffuellenSpaeter   -- steht weiter unten

function Sp.RahmenAnmelden(rahmen)
    if type(rahmen) ~= "string" or rahmen == "" then return false end
    if Sp.IstRahmen(rahmen) then return false end
    RAHMEN[#RAHMEN + 1] = rahmen
    MEHRFACH[rahmen] = true
    EIGEN[rahmen] = true
    if type(Sp.db) == "table" and RahmenAuffuellenSpaeter then
        RahmenAuffuellenSpaeter(Sp.db)
    end
    return true
end

-- Nur was sich angemeldet hat, laesst sich abmelden -- die festen
-- Rahmen nicht.
function Sp.RahmenAbmelden(rahmen)
    if EIGEN[rahmen] ~= true then return false end
    for i = #RAHMEN, 1, -1 do
        if RAHMEN[i] == rahmen then table.remove(RAHMEN, i) end
    end
    MEHRFACH[rahmen] = nil
    EIGEN[rahmen] = nil
    return true
end

function Sp.IstEinzel(rahmen)
    if not Sp.IstRahmen(rahmen) then return false end
    return MEHRFACH[rahmen] ~= true
end

-------------------------------------------------
-- Die Vorgaben der vier Bereiche, die JE RAHMEN gelten (seit 0.20.0
-- ohne "auren" -- siehe Sp.BEREICHE)
-------------------------------------------------
local JE_RAHMEN = {
    ["aussehen"] = {
        -- EIN EINZIGER SCHLUESSEL IST HIER NOCH, und das ist kein
        -- Versehen: der Eckradius ist die FORM des Knopfes. Er
        -- bestimmt die eine Maske, die alle Fülltexturen eines
        -- Knopfes an den Ecken beschneidet -- Lebensbalken,
        -- Ressourcenbalken, Auren. Eine Zahl, die für alle gilt, kann
        -- nicht in einem Eintrag stehen, von dem es mehrere gibt.
        -- Besitzer ist Module/Grund.lua, dort steht die Begründung.
        ["radius"] = 4,
        -- ACHT SCHLUESSEL SIND HIER 0.54.0 WEGGEFALLEN: glanz,
        -- glanzStaerke, klassenfarbe, verlauf, prozentSkala, verlust,
        -- textur und eigen. Sie gehörten alle dem LEBENSBALKEN, und
        -- der ist seit 0.54.0 ein Indikator -- seine Einstellungen
        -- stehen im Eintrag (Kern/Vorlage.lua).
        --
        -- SECHS WEITERE SIND JETZT GEFOLGT: hintergrund, rand,
        -- randAn, randDicke, schatten und schattenStaerke. Derselbe
        -- Weg und dieselbe Begründung -- der Knopfgrund ist ein
        -- Indikator der Art "kasten" geworden (Katalogeintrag
        -- "Hintergrund" im Designer), und Rand und Schatten sind
        -- Einstellungen dieses Eintrags. Es kann jetzt mehrere
        -- Hintergründe je Knopf geben; eine Farbe, die für alle gilt,
        -- hätte den zweiten sinnlos gemacht.
        --
        -- Damit ist der Abschnitt bis auf die Form des Knopfes leer,
        -- und das ist das Ziel: was man sieht, ist ein Indikator.
        --
        -- Alle vierzehn werden geräumt (ENTFALLEN_JE_SCHLUESSEL
        -- weiter unten), nicht liegengelassen.
    },
    ["aggro"] = {
        -- "abStufe" UND "statusFarbe" STEHEN HIER SEIT 0.168.2 NICHT
        -- MEHR. Beide gehören seit 0.67.0 dem INDIKATOR
        -- (aggroAbStufe, aggroStatusFarbe); der Abschnitt wurde nicht
        -- mehr gefragt, die Vorgaben legten die zwei Schlüssel aber
        -- bei jedem Laden wieder an. Was gespeichert ist, bleibt
        -- liegen -- es liest niemand.
        -- "farbe" STEHT HIER SEIT 0.80.0 NICHT MEHR: die Aggrofarbe
        -- ist die Farbe des INDIKATORS. Was hier gespeichert war,
        -- traegt AggroFarbeWandern einmalig hinueber. In den Vorgaben
        -- wuerde Auffuellen den Schluessel bei jedem Laden wieder
        -- anlegen -- und die Wanderung liefe jedes Mal.
        -- "gelegt" steht hier ABSICHTLICH nicht: das ist Zustand, keine
        -- Einstellung. In den Vorgaben würde Auffüllen den Merker bei
        -- jedem Laden anlegen, und ein gelöschter Aggro-Indikator käme
        -- nie wieder.
    },
    -------------------------------------------------
    -- Die Klickbelegung, seit 0.12.0
    --
    -- Bis 0.11.0 war sie GLOBAL und wurde gar nicht gespeichert: eine
    -- modullokale Tabelle in Klick/Klickzauber.lua, zwei Vorgabezeilen
    -- darin, keine Oberfläche. ES BRAUCHT DARUM KEINE WANDERUNG -- es
    -- gibt keinen alten Schlüssel in SanaDB, der umzuziehen wäre. Wer
    -- hier nach einer sucht, sucht umsonst; das steht hier, damit der
    -- nächste nicht danach sucht.
    --
    -- "liste" IST EINE LISTE, UND Auffüllen ZIEHT FEHLENDE SCHLÜSSEL
    -- NACH. Stünden die zwei Vorgabezeilen hier, käme eine vom Nutzer
    -- gelöschte Zeile beim nächsten Anmelden zurück -- derselbe Fehler
    -- wie bei einem gelöschten Vorgabe-Indikator. Darum steht "liste"
    -- hier LEER, und KlickVorgabe() weiter unten trägt die
    -- Vorgabezeilen EINMAL ein.
    --
    -- "gefuellt" ist der Merker dafür. Er steht ausdrücklich mit
    -- false da und nicht gar nicht: Auffüllen zieht nur fehlende
    -- Schlüssel nach, einen auf false nicht.
    ["klick"] = {
        ["gefuellt"] = false,
        ["liste"] = {},
    },
}
-- DREI BEREICHE SEIT 0.53.0. Es waren fünf; zwei sind weggefallen,
-- und beide Male aus demselben Grund.
--
-- "ressourcen" ist seit 0.53.0 WEG, weil der Ressourcenbalken und die
-- Punkteleiste INDIKATOREN geworden sind -- sie stehen jetzt in der
-- Vorlage, wo der Nutzer sie mit der Maus legt. Derselbe Weg, den
-- "auren" 0.20.0 gegangen ist, und derselbe Grund: ein Bereich, den
-- niemand mehr liest, ist die zweite Wahrheit aus Regel 11.
--
-- Anders als bei "auren" wird der alte Abschnitt hier GERÄUMT (siehe
-- ENTFALLEN_JE_RAHMEN weiter unten). Der Grund ist Kern/Profil.lua:
-- ein Profil aus 0.52 brächte ihn sonst immer wieder mit, und dann
-- stuende er auch in einer frisch angelegten Datenbank.
--
-- "auren" fiel 0.20.0, und das ist eine Entscheidung mit Grund:
--
-- Die Aureneinstellungen sind seit 0.20.0 INDIKATOREN -- sie stehen in
-- der Vorlage (SanaDB["vorlagen"][<art>]["indikatoren"]), weil der
-- Nutzer sie dort mit der Maus legt. Es gibt also nichts mehr, was in
-- SanaDB["rahmen"][<rahmen>]["auren"] stuende. Ein Bereich, den
-- niemand liest, ist genau die zweite Wahrheit aus Regel 11: beim
-- nächsten Fehlerbericht "meine Aureneinstellung wirkt nicht" wäre
-- die erste Frage, welche der beiden Stellen gilt.
--
-- Vererbt werden die Auren weiter -- aber über "vorlage", und das ist
-- richtiger als vorher: dort stehen sie. "auren" in Sp.ERBBAR wäre
-- eine Auswahl auf der Vererbungsseite, die nichts tut.
--
-- Eine Datenbank aus 0.19.0 behält ihren alten Abschnitt; er wird
-- nicht mehr aufgefüllt, nicht mehr gelesen und nicht gelöscht --
-- eine Wanderung war ausdrücklich nicht verlangt, und ein Löschen
-- wäre der einzige unumkehrbare Schritt von allen.
Sp.BEREICHE = {"aussehen", "aggro", "klick"}

-------------------------------------------------
-- VERERBUNG, SEIT 0.16.0
--
-- Verlangt war: "Zielframe gleiches Design wie Player, die
-- Klickzauber aber nicht vererben". Also je Bereich einzeln, nicht
-- der ganze Rahmen.
--
-- LEBENDIG, NICHT ABGESCHRIEBEN. Ein Erbe hat in dem geerbten
-- Bereich KEINE eigenen Werte -- er liest die Tabelle der Quelle.
-- Ein Abschreiben wäre der leichtere Weg und der falsche: wer den
-- Eckradius am Spielerrahmen ändert, will ihn am Zielrahmen
-- mitgeaendert haben, nicht eine Kopie von vorhin.
--
-- Die Einstellung steht NEBEN den Bereichen:
--
--     SanaDB["rahmen"][<rahmen>]["erbt"][<was>] = <quellrahmen>
--
-- "erbt" IST KEIN BEREICH. Sp.BEREICHE bleibt bei drei, und
-- RahmenAuffuellen läuft darum weiter unten über Sp.BEREICHE und
-- nicht über pairs(JE_RAHMEN) -- sonst traefe eine spätere sechste
-- Bereichsangabe in JE_RAHMEN versehentlich "erbt" und machte ihn zu
-- einem Bereich mit Vorgabentabelle. Sp.BereicheStimmen() hält
-- fest, dass sich beide Listen deckeln und "erbt" in keiner steht.
--
-- VORGABE: ALLES nil -- jeder Rahmen eigen. Es gibt hier KEINE
-- Vorgabentabelle, und ein nil im Tabellenkonstruktor legt keinen
-- Schlüssel an. DAS IST HIER RICHTIG, und es ist nicht der Fall von
-- Regel 9 ("Vorgaben, die aus heissen, müssen dastehen"): dort ging
-- es um einen HAKEN MIT ZWEI ZUSTAENDEN, bei dem "steht gar nicht
-- da" von Auffüllen zu "an" gemacht wird. Hier ist "nicht geerbt"
-- GENAU der fehlende Schlüssel -- es gibt keinen zweiten Zustand,
-- den man schreiben könnte, denn "eigen" heißt "es gibt keine
-- Quelle". Darum löscht Sp.Erben(rahmen, was, nil) den Schlüssel
-- und schreibt nicht false.
--
-- KEINE WANDERUNG. "erbt" ist ein Schlüssel, den es vorher nicht
-- gab, und ohne ihn war jeder Rahmen eigen -- also ist die alte
-- Datenbank schon die richtige. Wer hier nach einer Wanderung sucht,
-- sucht umsonst; das steht hier, damit der nächste nicht sucht.
-------------------------------------------------
local ERBT = "erbt"
Sp.ERBT = ERBT

-- Die FUENF vererbbaren Dinge: die vier Bereiche und die Vorlage.
-- Die Vorlage (Knopfmasse und Indikatorenliste) liegt nicht unter
-- SanaDB["rahmen"], sondern unter SanaDB["vorlagen"] -- sie ist
-- darum kein Bereich, aber sie ist vererbbar, und Kern/Vorlage.lua
-- fragt dafür dieselbe Sp.Quelle.
-- "aggro" STEHT SEIT 0.80.0 NICHT MEHR HIER. Der Abschnitt traegt
-- keine Einstellung mehr, die man sehen koennte: die Farbe ist zum
-- Indikator gewandert (Stufe und Statusfarbe schon 0.66.0), und die
-- erben ueber "vorlage". Eine Auswahl "Aggro" auf der
-- Vererbungsseite waere eine, die nichts tut. Der Abschnitt selbst
-- bleibt ein Bereich (Sp.BEREICHE): Module/Aggro merkt sich dort,
-- dass der Vorgabe-Indikator gelegt ist.
local ERBBAR = {"aussehen", "klick", "vorlage"}
Sp.ERBBAR = ERBBAR

local ERBBAR_DA = {}
for _, was in ipairs(ERBBAR) do ERBBAR_DA[was] = true end

function Sp.IstErbbar(was)
    if type(was) ~= "string" then return false end
    return ERBBAR_DA[was] == true
end

-- Wie weit eine Kette höchstens laufen darf. Es gibt sechs Rahmen,
-- eine ECHTE Kette kann also nicht länger als fünf Schritte sein --
-- die 8 ist Luft für einen siebten Rahmen und zugleich die Bremse
-- für eine Datenbank, in der nach einem Absturz etwas anderes steht.
local KETTE_MAX = 10
Sp.KETTE_MAX = KETTE_MAX

-- Die Erbtabelle EINES Rahmens. anlegen = false für jedes Lesen:
-- Sp.Rahmenteil läuft bei jedem Auffrischen, und ein Leser, der
-- Tabellen anlegt, blaeht die gespeicherte Datei mit leeren
-- Abschnitten auf.
local function ErbTabelle(rahmen, anlegen)
    if not Sp.db then Sp.Laden() end
    if type(Sp.db) ~= "table" then return nil end
    local alle = Sp.db["rahmen"]
    if type(alle) ~= "table" then
        if not anlegen then return nil end
        alle = {}
        Sp.db["rahmen"] = alle
    end
    local r = alle[rahmen]
    if type(r) ~= "table" then
        if not anlegen then return nil end
        r = {}
        alle[rahmen] = r
    end
    local e = r[ERBT]
    if type(e) ~= "table" then
        if not anlegen then return nil end
        e = {}
        r[ERBT] = e
    end
    return e
end

-- Der UNMITTELBAR eingestellte Quellrahmen, oder nil. REINE AUSKUNFT
-- UEBER DIE EINSTELLUNG: hier wird nicht geprüft, ob es den Rahmen
-- gibt und ob die Kette trägt. Genau das braucht der Bericht --
-- "Quelle fokus, die es nicht gibt" ist etwas anderes als "eigen",
-- und wer beides hier schon zusammenwirft, kann es nicht mehr
-- nennen. Geprüft wird in Sp.Quelle.
function Sp.ErbtVon(rahmen, was)
    if not ERBBAR_DA[was] then return nil end
    if type(rahmen) ~= "string" or rahmen == "" then rahmen = RAHMEN_VORGABE end
    local e = ErbTabelle(rahmen, false)
    local quelle = e and e[was] or nil
    if type(quelle) ~= "string" or quelle == "" then return nil end
    return quelle
end

-- Der Rahmen, dessen Tabelle am Ende WIRKLICH gilt -- das Ende der
-- Kette. Ohne Vererbung der Rahmen selbst.
--
-- Zweiter Rückgabewert: der Grund, wenn die Auflistung ABGEBROCHEN
-- hat. STILL zurueckzufallen wäre falsch -- /sana vererbung muss es
-- nennen können, sonst sucht der Nutzer die Einstellung, die
-- scheinbar nicht wirkt.
--
-- GEGEN KREISE UND GEGEN ZU LANGE KETTEN. Sp.Erben verweigert einen
-- Kreis schon beim Einstellen, aber in SanaDB kann nach einem
-- Absturz oder nach einem /run alles stehen -- und diese Funktion
-- läuft bei JEDEM Auffrischen. Ein Kreis wäre eine endlose
-- Auflistung und damit ein Absturz beim Anmelden.
--
--   * unbekannte Quelle -> dieser Rahmen gilt (sie zählt wie "eigen")
--   * Kreis oder zu lang -> der EIGENE Abschnitt des gefragten Rahmens
--
-- DER NORMALFALL KOSTET KEINE TABELLE: steht nichts eingestellt,
-- kehrt die Funktion zurück, bevor die Merkliste entsteht.
function Sp.Quelle(rahmen, was)
    if type(rahmen) ~= "string" or rahmen == "" then rahmen = RAHMEN_VORGABE end
    if not ERBBAR_DA[was] then return rahmen, nil end

    local erste = Sp.ErbtVon(rahmen, was)
    if erste == nil then return rahmen, nil end
    if not Sp.IstRahmen(erste) then
        return rahmen, "unbekannte Quelle \"" .. tostring(erste) .. "\""
    end
    if erste == rahmen then
        return rahmen, "Selbstbezug auf \"" .. rahmen .. "\""
    end

    local gesehen = {[rahmen] = true, [erste] = true}
    local hier = erste
    for _ = 1, KETTE_MAX do
        local naechst = Sp.ErbtVon(hier, was)
        if naechst == nil then return hier, nil end
        if not Sp.IstRahmen(naechst) then
            return hier, "unbekannte Quelle \"" .. tostring(naechst) .. "\""
        end
        if gesehen[naechst] then
            return rahmen, "Kreis ueber \"" .. naechst .. "\""
        end
        gesehen[naechst] = true
        hier = naechst
    end
    return rahmen, "Kette länger als " .. KETTE_MAX
end

-- Erbt dieser Rahmen diesen Bereich WIRKSAM? Nicht dasselbe wie
-- Sp.ErbtVon ~= nil: eine unbekannte Quelle ist eingestellt, wirkt
-- aber nicht.
function Sp.Erbt(rahmen, was)
    if type(rahmen) ~= "string" or rahmen == "" then rahmen = RAHMEN_VORGABE end
    return Sp.Quelle(rahmen, was) ~= rahmen
end

-- Darf das eingestellt werden? Trennt die Prüfung vom Schreiben,
-- damit die Oberfläche eine Quelle, die nicht geht, GAR NICHT
-- ANBIETEN kann. Besser nicht anbieten als anbieten und dann
-- verweigern -- verweigern muss Sp.Erben trotzdem, denn eine
-- Datenbank wird auch von Hand bearbeitet.
function Sp.KannErben(rahmen, was, quelle)
    if not Sp.IstRahmen(rahmen) then
        return false, "kein Rahmen: " .. tostring(rahmen)
    end
    if not ERBBAR_DA[was] then
        return false, "nicht vererbbar: " .. tostring(was)
    end
    -- nil heißt "eigen", und das geht immer.
    if quelle == nil then return true end
    if not Sp.IstRahmen(quelle) then
        return false, "kein Rahmen: " .. tostring(quelle)
    end
    if quelle == rahmen then
        return false, "ein Rahmen kann nicht von sich selbst erben"
    end

    -- Von der QUELLE aus die Kette hinauflaufen. Landet sie wieder
    -- bei rahmen, ergaebe die neue Einstellung einen Kreis.
    local gesehen = {[rahmen] = true, [quelle] = true}
    local hier = quelle
    for _ = 1, KETTE_MAX do
        local naechst = Sp.ErbtVon(hier, was)
        if naechst == nil or not Sp.IstRahmen(naechst) then break end
        if naechst == rahmen then
            return false, "das ergaebe einen Kreis ueber \"" .. hier .. "\""
        end
        -- Ein Kreis, der uns nicht einschliesst: er ist ein Schaden,
        -- aber nicht DIESER. Sp.Quelle fällt dort zurück und der
        -- Bericht nennt ihn.
        if gesehen[naechst] then break end
        gesehen[naechst] = true
        hier = naechst
    end
    return true
end

-- Die Quelle setzen. quelle == nil heißt "eigen" -- dann fällt der
-- Schlüssel weg (siehe die Begründung oben: "eigen" IST der
-- fehlende Schlüssel).
function Sp.Erben(rahmen, was, quelle)
    local darf, grund = Sp.KannErben(rahmen, was, quelle)
    if not darf then return false, grund end
    local e = ErbTabelle(rahmen, true)
    if type(e) ~= "table" then return false, "kein Abschnitt" end
    e[was] = quelle
    return true
end

-------------------------------------------------
-- DAS GEERBTE ALS EIGENES UEBERNEHMEN (0.142.0)
--
-- Verlangt: "wenn ich Eigenschaften vererbe und die Vererbung auflöse,
-- möchte ich die Möglichkeit haben, die vererbten Werte als eigen
-- festzulegen -- damit kann ich schnell eine Basiskonfiguration
-- einrichten und später einzelne Unitframes bearbeiten, ohne alles
-- einstellen zu müssen."
--
-- Sp.Erben(rahmen, was, nil) loest nur: der Rahmen steht danach
-- wieder auf seinen ALTEN eigenen Werten (oder auf den Vorgaben).
-- Dies hier schreibt vorher ab, was er gerade erbt -- vom ENDE der
-- Kette (Sp.Quelle), also das, was er wirklich zeigt -- und loest
-- dann. Danach sind beide unabhaengig.
--
-- IN DIE BESTEHENDE TABELLE HINEIN, nicht als neue Tabelle: die
-- Klickbelegung eines Rahmens ist dieselbe Tabelle, die im Klickprofil
-- haengt (Kern/Klickprofil.lua: "durch Uebernahme der Tabellen
-- selbst") -- eine neue Tabelle hinge nur noch hier.
--
-- DIE EIGENEN WERTE VON VORHER SIND DANACH WEG. Darum ist das ein
-- eigener Schritt und nicht das Verhalten von "eigen" in der Auswahl.
-------------------------------------------------
local function TiefKopie(t)
    if type(t) ~= "table" then return t end
    local neu = {}
    for k, v in pairs(t) do neu[k] = TiefKopie(v) end
    return neu
end

function Sp.Uebernehmen(rahmen, was)
    if not Sp.IstRahmen(rahmen) then
        return false, "kein Rahmen: " .. tostring(rahmen)
    end
    if not Sp.IstErbbar(was) then
        return false, "nicht vererbbar: " .. tostring(was)
    end
    if Sp.ErbtVon(rahmen, was) == nil then
        return false, "erbt nichts"
    end
    local quelle, grund = Sp.Quelle(rahmen, was)
    if grund then return false, grund end
    if quelle == rahmen then return false, "erbt nichts" end
    if not Sp.db then Sp.Laden() end
    local db = Sp.db
    if type(db) ~= "table" then return false, "keine Datenbank" end

    local von, nach
    if was == "vorlage" then
        -- Die Vorlage liegt unter db["vorlagen"]; Kern/Vorlage legt
        -- sie erst an, wenn jemand fragt.
        local Vo = S.kern.vorlage
        if type(Vo) == "table" and type(Vo.Holen) == "function" then
            pcall(Vo.Holen, quelle)
        end
        if type(db["vorlagen"]) ~= "table" then db["vorlagen"] = {} end
        von = db["vorlagen"][quelle]
        if type(db["vorlagen"][rahmen]) ~= "table" then
            db["vorlagen"][rahmen] = {}
        end
        nach = db["vorlagen"][rahmen]
    else
        if type(db["rahmen"]) ~= "table" then db["rahmen"] = {} end
        local q = db["rahmen"][quelle]
        von = type(q) == "table" and q[was] or nil
        if type(db["rahmen"][rahmen]) ~= "table" then db["rahmen"][rahmen] = {} end
        local r = db["rahmen"][rahmen]
        if type(r[was]) ~= "table" then r[was] = {} end
        nach = r[was]
    end
    if type(von) ~= "table" then
        return false, "die Quelle \"" .. quelle .. "\" hat dort nichts"
    end
    if von == nach then return false, "Quelle und Ziel sind dieselbe Tabelle" end

    for k in pairs(nach) do nach[k] = nil end
    for k, v in pairs(von) do nach[k] = TiefKopie(v) end

    local ok, warum = Sp.Erben(rahmen, was, nil)
    if not ok then return false, warum end
    return true, quelle
end

-------------------------------------------------
-- Sp.Setzen: der Riegel im DATENMODELL
--
-- Eine gesperrte Oberfläche ist eine ZUSAGE, keine Garantie. Die
-- Bausteine in Oberflaeche/Fenster.lua schalten auf einem geerbten
-- Bereich die Maus ab -- aber ein Baustein, den jemand später
-- hinzufuegt und zu sperren vergisst, schriebe dann in die Tabelle
-- der QUELLE. Und damit nicht nur beim Erben: bei JEDEM anderen
-- Erben derselben Quelle gleich mit. Das ist der Fehler, den
-- "lebendig" am ehesten erzeugt.
--
-- Darum schreiben die Seiten nicht mehr in die Tabelle, sondern
-- hierher -- und hier wird verweigert. Pruefung/vererbung_dry.lua
-- faehrt genau das: es ruft den Rückruf eines GESPERRTEN Reglers
-- unmittelbar auf (die Attrappe lässt das zu, im Spiel genügt ein
-- Tastendruck) und hält fest, dass der Abdruck der Quelle sich
-- nicht ändert.
--
-- schlüssel ist ein Schlüssel oder ein PFAD (eine lückenlose
-- Liste aus Zeichenketten und Zahlen) -- die Klickzeile liegt unter
-- {"liste", <nummer>, <feld>}. Zwischenstufen werden NICHT angelegt:
-- was es nicht gibt, wird nicht beschrieben.
--
-- nil als Wert ist erlaubt und löscht den Schlüssel. Regel 9
-- ("beim Abschalten false, nie nil") gilt weiter beim Aufrufer und
-- wird hier NICHT geprüft: die Klickzeile will ihre Zauberkennung
-- wirklich löschen, wenn der Nutzer Unsinn eintippt.
-------------------------------------------------
function Sp.Setzen(rahmen, bereich, schluessel, wert)
    if type(rahmen) ~= "string" or rahmen == "" then rahmen = RAHMEN_VORGABE end
    -- GEFRAGT WIRD Sp.Quelle UND NICHT Sp.ErbtVon: eine Einstellung,
    -- die nicht trägt (unbekannte Quelle, Kreis), fällt auf den
    -- EIGENEN Abschnitt zurück -- und dann ist dieser Rahmen eigen,
    -- also darf er geschrieben werden. Die Oberfläche sperrt aus
    -- demselben Grund nicht (Sp.Erbt) und nennt den Abbruch in der
    -- Überschrift.
    local quelle = Sp.Quelle(rahmen, bereich)
    if quelle ~= rahmen then
        return false, "\"" .. tostring(bereich) .. "\" ist von \""
            .. tostring(quelle) .. "\" geerbt"
    end

    local t = Sp.Rahmenteil(rahmen, bereich)
    if type(t) ~= "table" then
        return false, "kein Abschnitt \"" .. tostring(bereich) .. "\""
    end

    local pfad = schluessel
    if type(pfad) ~= "table" then pfad = {schluessel} end
    if #pfad == 0 then return false, "leerer Pfad" end

    local ziel = t
    for i = 1, #pfad - 1 do
        local k = pfad[i]
        if type(k) ~= "string" and type(k) ~= "number" then
            return false, "Pfadteil " .. i .. " ist kein Schlüssel"
        end
        local naechst = ziel[k]
        if type(naechst) ~= "table" then
            return false, "Pfadteil " .. i .. " (" .. tostring(k)
                .. ") gibt es nicht"
        end
        ziel = naechst
    end
    local letzt = pfad[#pfad]
    if type(letzt) ~= "string" and type(letzt) ~= "number" then
        return false, "letzter Pfadteil ist kein Schlüssel"
    end
    ziel[letzt] = wert
    return true
end

-------------------------------------------------
-- Sp.Abdruck: ein Fingerabdruck eines Abschnitts
--
-- Nur für Prüfungen und den Bericht. Er beantwortet die einzige
-- Frage, die eine Zusage von einer Garantie trennt: hat sich an
-- diesem Abschnitt etwas geändert, während niemand etwas ändern
-- durfte?
--
-- Die Schlüssel werden SORTIERT: pairs läuft in beliebiger
-- Reihenfolge, und ein Abdruck, der bei jedem Aufruf anders
-- aussieht, vergleicht nichts.
--
-- Von einem Wert geht nur seine ART in den Abdruck, wenn er nicht
-- lesbar ist. Ein Abdruck ist ein PRUEFWERKZEUG -- es wäre die
-- schlechteste aller Stellen, um an einem Geheimwert zu werfen, und
-- zwar genau im Kampf.
-------------------------------------------------
local function AbdruckVon(t, tiefe)
    local paare = {}
    for k, v in pairs(t) do
        paare[#paare + 1] = {tostring(k), v}
    end
    table.sort(paare, function(a, b) return a[1] < b[1] end)
    local teile = {}
    for _, paar in ipairs(paare) do
        local name, wert = paar[1], paar[2]
        if W and type(W.Lesbar) == "function" and not W.Lesbar(wert) then
            teile[#teile + 1] = name .. "=geheim"
        elseif type(wert) == "table" then
            if tiefe >= 6 then
                teile[#teile + 1] = name .. "={...}"
            else
                teile[#teile + 1] = name .. "={" .. AbdruckVon(wert, tiefe + 1) .. "}"
            end
        else
            teile[#teile + 1] = name .. "=" .. tostring(wert)
        end
    end
    return table.concat(teile, ",")
end

function Sp.Abdruck(rahmen, bereich)
    local t = Sp.Rahmenteil(rahmen, bereich)
    if type(t) ~= "table" then return "" end
    return AbdruckVon(t, 1)
end

-- Deckeln sich Sp.BEREICHE und die Vorgaben -- und steht "erbt" in
-- keinem von beiden? Die Frage gehört hierher und nicht in die
-- Prüfung: RahmenAuffuellen läuft über Sp.BEREICHE, und eine
-- Bereichsangabe in JE_RAHMEN, die dort fehlt, würde nie
-- aufgefüllt.
function Sp.BereicheStimmen()
    if JE_RAHMEN[ERBT] ~= nil then return false, ERBT .. " steht in den Vorgaben" end
    local da = {}
    for _, name in ipairs(Sp.BEREICHE) do
        if name == ERBT then return false, ERBT .. " steht in Sp.BEREICHE" end
        if type(JE_RAHMEN[name]) ~= "table" then
            return false, "keine Vorgabe fuer \"" .. name .. "\""
        end
        da[name] = true
    end
    for name in pairs(JE_RAHMEN) do
        if not da[name] then
            return false, "\"" .. name .. "\" fehlt in Sp.BEREICHE"
        end
    end
    return true
end

-------------------------------------------------
-- Die Vorgaben, die NICHT je Rahmen gelten
-------------------------------------------------
local VORGABEN = {
    ["gruppe"] = {
        -- ["position"] steht absichtlich nicht hier: ein nil im
        -- Tabellenkonstruktor legt keinen Schlüssel an, Auffüllen
        -- könnte ihn also ohnehin nicht nachziehen. Fehlt er, bleibt
        -- der Rahmen in der Bildmitte.
        -- breite und höhe stehen hier NICHT: die Knopfmasse trägt
        -- die Vorlage "gruppe" (Kern/Vorlage.lua), damit es je Zahl nur
        -- eine Quelle gibt. Hier bleibt die Anordnung.
        -- jeBlock: wie viele Knöpfe in einen Block gehen. Bei
        -- senkrecht ist ein Block eine Spalte -- 5 heißt also: eine
        -- Spalte je Gruppe, und ein Schlachtzug bekommt eine Spalte je
        -- Gruppe nebeneinander.
        -- Titelleisten je Schlachtzugsgruppe (0.112.0); mit ihnen wird
        -- nach den echten Gruppen geordnet (Rahmen/Gruppe.NachGruppen).
        ["titel"] = false,
        -- Der Reiter über dem Fenster (0.153.0), an dem es sich ziehen
        -- lässt. Etwas anderes als "titel" -- siehe Rahmen/Gruppe.
        ["reiter"] = false,
        -- WANN DIE GRUPPE ZU SEHEN IST (0.131.0): allein, in der
        -- 5er-Gruppe, im Schlachtzug. Alle drei an -- so war es immer.
        ["allein"] = true,
        ["inGruppe"] = true,
        ["imRaid"] = true,
        ["jeBlock"] = 5,
        ["abstandX"] = 3,
        ["abstandY"] = 3,
        ["senkrecht"] = true,
        -------------------------------------------------
        -- Nach Rollen sortieren, seit 0.19.0
        --
        -- "nachRollen" STEHT AUSDRUECKLICH MIT false DA und nicht
        -- gar nicht. Auffüllen zieht nur FEHLENDE Schlüssel nach,
        -- einen auf false nicht -- und die Oberfläche schreibt beim
        -- Abschalten false (Regel 9). Fehlte die Zeile, käme eine
        -- abgeschaltete Sortierung bei jedem Anmelden zurück.
        -- Dieselbe Begründung wie bei ["minimap"]["an"], bei
        -- ["gruppenziel"]["an"] und bei ["Enrage"].
        --
        -- AUS ALS VORGABE: wer die Gruppe in Spielreihenfolge
        -- gewohnt ist, soll sie nach einem Aufbau nicht umgestellt
        -- vorfinden. Und im Fuenfer steht der Spieler damit nicht
        -- mehr zwangsläufig vorn -- das ist gewollt, aber es ist
        -- eine Entscheidung und keine Vorgabe.
        --
        -- "rollenFolge" IST EINE LISTE, UND Auffüllen ZIEHT
        -- FEHLENDE SCHLUESSEL NACH. Bei ["klick"]["liste"] war
        -- genau das der Grund, die Vorgabezeilen NICHT hierher zu
        -- schreiben: eine vom Nutzer gelöschte Zeile käme beim
        -- nächsten Anmelden zurück. HIER IST ES ANDERS, und der
        -- Unterschied ist die FESTE LAENGE: eine heile Folge trägt
        -- immer genau die drei Rollen, nur in anderer Reihenfolge --
        -- es gibt nichts zu löschen, was zurueckkommen könnte.
        --
        -- Auffüllen allein GENUEGT aber nicht: auf eine gespeicherte
        -- {"HEALER"} legt es Platz 2 und 3 der Vorgabe und macht
        -- {"HEALER", "HEALER", "DAMAGER"} daraus -- TANK fehlt, HEALER
        -- steht zweimal, und ein Tank fiele aus der Sortierung. Darum
        -- HEILT Rahmen/Gruppe.lua die Folge bei jedem Lesen
        -- (G.Rollenfolge). Auffüllen sorgt hier nur dafür, dass der
        -- Schlüssel überhaupt da ist.
        --
        -- Die drei Zeichenketten sind die, die UnitGroupRolesAssigned
        -- liefert: Blizzards eigene Wertung in
        -- Blizzard_CompactRaidFrames/Blizzard_CompactRaidFrameContainer
        -- .lua:512 nennt MAINTANK, MAINASSIST, TANK, HEALER, DAMAGER,
        -- NONE. MAINTANK und MAINASSIST steht hier NICHT -- der Nutzer
        -- hat sie ausdrücklich nicht gewollt --, und NONE ist keine
        -- Rolle, die man in eine Reihenfolge bringt: sie kommt immer
        -- zuletzt (Rahmen/Gruppe.lua).
        -------------------------------------------------
        ["nachRollen"] = false,
        ["rollenFolge"] = {"TANK", "HEALER", "DAMAGER"},
    },
    -------------------------------------------------
    -- Das Ziel des Mitglieds, seit 0.16.0
    --
    -- HIER UND NICHT UNTER SanaDB["rahmen"]["gruppenziel"], und das
    -- ist dieselbe Trennung wie bei "gruppe": unter "rahmen" liegt,
    -- wie EIN Knopf AUSSIEHT (Aussehen, Ressourcen, Auren, Aggro,
    -- Klick) -- hier liegt, was die SACHE selbst angeht. Ob es die
    -- Zielknoepfe überhaupt gibt und an welcher Seite sie hängen,
    -- ist keine Eigenschaft eines Knopfes, genau wie "wie viele
    -- stehen nebeneinander" keine ist.
    --
    -- "an" STEHT AUSDRUECKLICH MIT false DA und nicht gar nicht.
    -- Auffüllen zieht nur FEHLENDE Schlüssel nach, einen auf false
    -- nicht -- und die Oberfläche schreibt beim Abschalten false.
    -- Fehlte die Zeile, käme ein abgeschalteter Zielrahmen bei
    -- jedem Anmelden zurück. Dieselbe Begründung wie bei
    -- ["minimap"]["an"] und bei ["Enrage"].
    --
    -- AUS ALS VORGABE, weil jeder Zielknopf ein weiterer geschützter
    -- Rahmen mit Lebensbalken, Ressourcenbalken und Aurenbehälter
    -- ist: in einem 25er-Schlachtzug wären das 25 dazu. Wer sie
    -- will, schaltet sie an.
    --
    -- seite: "rechts", "links", "oben", "unten" -- deutsche
    -- Schlüssel, die Anker stehen in Rahmen/Gruppenziel.lua.
    -- Die Begleiter der Gruppe im eigenen Fenster (0.111.0,
    -- Rahmen/Gruppenbegleiter.lua). Aus, bis es jemand einschaltet;
    -- die beiden Gruppenarten sind dann beide an.
    ["gruppenbegleiter"] = {
        ["an"] = false,
        ["titel"] = false,
        ["allein"] = false,
        ["inGruppe"] = true,
        ["imRaid"] = true,
        ["jeBlock"] = 5,
        ["abstandX"] = 3,
        ["abstandY"] = 3,
        ["senkrecht"] = false,
    },
    -- Die Tanks der Gruppe im eigenen Fenster (0.118.0,
    -- Rahmen/Gruppentanks.lua). Aus, bis es jemand einschaltet; dann
    -- im Schlachtzug an und in der 5er-Gruppe (ein Tank) aus.
    -- Untereinander: so stehen Tanks ueblicherweise neben dem Raid.
    -- Die eigenen Fenster (0.130.0, Rahmen/Eigen.lua): eine Liste und
    -- ein Zaehler fuer die Kennungen. Der Zaehler faellt nie zurueck --
    -- eine geloeschte Kennung wird nicht wiederverwendet, sonst erbte
    -- ein neues Fenster die Reste des alten.
    ["eigen"] = {
        ["zaehler"] = 0,
        ["liste"] = {},
    },
    -- Die Bossrahmen (0.137.0, Rahmen/Boss.lua). Aus, bis es jemand
    -- einschaltet; Blizzards eigene gehen dann weg.
    ["boss"] = {
        ["an"] = false,
        ["blizzAus"] = true,
        ["abstand"] = 6,
        ["senkrecht"] = true,
    },
    ["gruppentanks"] = {
        ["an"] = false,
        ["titel"] = false,
        ["allein"] = false,
        ["inGruppe"] = false,
        ["imRaid"] = true,
        ["jeBlock"] = 5,
        ["abstandX"] = 3,
        ["abstandY"] = 3,
        ["senkrecht"] = true,
    },
    ["gruppenziel"] = {
        ["an"] = false,
        ["seite"] = "rechts",
        ["versatzX"] = 0,
        ["versatzY"] = 0,
    },
    ["fenster"] = {
        -- ["position"] steht absichtlich nicht hier, aus demselben
        -- Grund wie bei "gruppe".
    },
    -------------------------------------------------
    -- Die globale Skala aller Sana-Rahmen, seit 0.22.0
    --
    -- HIER UND NICHT UNTER SanaDB["rahmen"][<rahmen>], und das ist
    -- dieselbe Trennung wie bei "gruppe" und "gruppenziel": unter
    -- "rahmen" liegt, wie EIN Knopf aussieht. Wie viele Bildpunkte
    -- eine Rahmeneinheit auf DIESEM Schirm ist, ist keine Eigenschaft
    -- eines Knopfes -- es ist eine Eigenschaft des Schirms, und
    -- darum gilt EIN Wert für alle sieben Rahmen. Die ganze
    -- Begründung steht in Kern/Skala.lua.
    --
    -- DIE 1 STEHT AUSDRUECKLICH DA. Das ist nicht Zierde: Auffüllen
    -- zieht nur FEHLENDE Schlüssel nach, und ohne diese Zeile gäbe
    -- es den Abschnitt beim ersten Start gar nicht -- Kern/Skala
    -- faende nichts und fiele auf seine eigene Rettungs-1 zurück,
    -- also auf eine zweite Vorgabe neben dieser (Regel 11).
    --
    -- UND 1 UND NICHT DER GERECHNETE VORSCHLAG: ein Nutzer, der seine
    -- sechs Rahmen gelegt hat, soll sie nach dem Aufbau auf 0.22.0
    -- GENAU DORT UND GENAU SO GROSS vorfinden. Eine Vorgabe ungleich
    -- 1 wäre eine stille Änderung an jeder gespeicherten Position
    -- (SetPoint rechnet den Versatz in den Einheiten des verankerten
    -- Rahmens), und sie braeuchte eine Wanderung. Der Knopf
    -- "Empfohlen" auf der Seite "Anordnen" ist EIN Klick.
    -------------------------------------------------
    ["skala"] = {
        ["wert"] = 1,
        -- DIE EIGENE SKALA JE UNITFRAME (0.125.0): Name des Griffs ->
        -- Faktor, der mit "wert" malgenommen wird. Leer heißt: alle 1.
        ["je"] = {},
    },
    -------------------------------------------------
    -- Die Reichweitenanzeige, seit 0.25.0
    --
    -- GLOBAL und nicht je Rahmen: die Heilreichweite ist eine
    -- Eigenschaft des SPIELERS und seines Zaubers, nicht eines
    -- Rahmens -- genau wie die Skala eine des Schirms ist. Was je
    -- Rahmen liegt, ist, wie ein Knopf aussieht.
    --
    -- "an" STEHT AUSDRUECKLICH DA (Regel 9): Auffüllen zieht nur
    -- FEHLENDE Schlüssel nach, einen auf false nicht. Ohne diese
    -- Zeile käme die Anzeige bei jedem Anmelden zurück, auch wenn
    -- der Nutzer sie abgeschaltet hat.
    --
    -- 0,45 ist der Wert des eigenen Vorgängers. Gemessen ist daran
    -- nichts -- dass er dort gut aussah, ist der einzige Beleg, und
    -- der Regler geht von 0,1 bis 1.
    -- Die Ueberblendung (0.27.0). GLOBAL, weil Kern/Deckkraft global
    -- ist: dieselbe Dauer gilt für jede Quelle, die je einen Wunsch
    -- anmeldet -- heute die Reichweite, morgen ein Ausblender. 0 heißt
    -- hart schalten.
    ["deckkraft"] = {
        ["dauer"] = 0.25,
        -- 0.86.0: die Grunddeckkraft aller Unitframes (Kern/Deckkraft).
        ["grund"] = 1,
    },
    -- DER BUFFTRACKER (0.96.0, Module/Bufftracker.lua): an oder aus,
    -- die überwachten Buffnamen und die Lage des Fensters gegen die
    -- Bildmitte. "buffs" ist leer als Vorgabe -- was überwacht wird,
    -- wählt der Nutzer aus den gelernten Dauerbuffs.
    ["bufftracker"] = {
        ["an"] = true,
        ["buffs"] = {},
        ["x"] = 0,
        ["y"] = 160,
        -- 0.97.1: Größe des Fensters, Schrift und Symbole zusammen.
        ["groesse"] = 1,
        -- 0.99.0: je Buff, für welche Klassen und Rollen er gilt.
        ["fuer"] = {},
    },
    -- Die Aktionsliste (0.154.0): eine mitlaufende Liste der eigenen
    -- Zauber. AUS als Vorgabe -- ein Werkzeug zur Kontrolle, das nur
    -- sieht, wer es einschaltet. Lage gegen die Bildmitte.
    ["aktionen"] = {
        ["an"] = false,
        ["x"] = 320,
        ["y"] = -120,
        ["groesse"] = 1,
        ["zeilen"] = 8,
        -- 0.155.0: die Breite des Fensters, am Griff gezogen.
        ["breite"] = 430,
    },
    ["reichweite"] = {
        ["an"] = true,
        ["alpha"] = 0.45,
        -- Die eigene Zauberwahl, JE KLASSE und je Art (0.26.0):
        --   ["zauber"]["PRIEST"]["freund"] = 2061
        -- Leer als Vorgabe, und die Klassentabellen entstehen zur
        -- Laufzeit -- welche Klasse der Charakter hat, weiß nur der
        -- Client. Was fehlt, heißt "nimm die hinterlegte Vorgabe";
        -- das ist kein "aus" im Sinn von Regel 9, sondern der
        -- richtige Anfangszustand.
        ["zauber"] = {},
    },
    -------------------------------------------------
    -- Die schwebende Vorschau des Designers, seit 0.21.0
    --
    -- Je Vorlagenart EINE Position: sieben Vorlagen, sieben
    -- Positionen. Wer die Gruppenvorlage legt (100 x 40), will die
    -- Vorschau woanders haben als beim schmalen Zielrahmen (60 x 20).
    --
    -- HIER UND NICHT UNTER SanaDB["vorlagen"][<art>], und das ist
    -- nicht Geschmack: Kern/Vorlage.V.Holen löst die VERERBUNG auf
    -- (art = Quelle(art)) und die schreibenden Wege verweigern dort
    -- (V.Gesperrt). Lag die Position in der Vorlage, teilten Erbe und
    -- Quelle EINEN Platz, und wer eine geerbte Vorlage ansieht --
    -- ansehen soll man sie können -- könnte die Vorschau nicht mehr
    -- aus dem Weg ziehen. Dazu kommt: V.FELDER beschreibt
    -- INDIKATORfelder, und eine Ankerposition ist keines davon.
    --
    -- HIER UND NICHT UNTER SanaDB["rahmen"][<rahmen>], dieselbe
    -- Trennung wie bei "gruppe" und "gruppenziel": unter "rahmen"
    -- liegt, wie EIN Knopf aussieht -- wo ein Fenster der Oberfläche
    -- steht, ist keine Eigenschaft eines Knopfes.
    --
    -- DIE SIEBEN UNTERTABELLEN STEHEN HIER NICHT. Sie entstehen bei
    -- Bedarf (Oberflaeche/Designer.AnkerSpeicher, genau wie V.Holen es
    -- mit db["vorlagen"][art] macht) -- und die POSITION selbst steht
    -- aus demselben Grund nicht da wie bei "gruppe" und "fenster": ein
    -- nil im Tabellenkonstruktor legt keinen Schlüssel an, Auffüllen
    -- könnte ihn also ohnehin nicht nachziehen. Fehlt sie, nimmt der
    -- Designer seine Vorgabe (rechts neben dem Fenster).
    -------------------------------------------------
    ["designer"] = {},
    -- 0.106.0: nach wie vielen Rasten das Mausrad einen Klickzauber
    -- auslöst (1 = sofort). Eine Einstellung für alle Unitframes.
    ["klickrad"] = {["rasten"] = 1},
    -- 0.168.14: welche Unitframes im Bearbeitungsmodus des Spiels
    -- KEINEN Auswahlrahmen zeigen, nach dem Namen ihres Griffs
    -- (Oberflaeche/Bearbeitungsmodus.lua). Leer heißt: alle zu sehen.
    ["bearbeitungsmodus"] = {["aus"] = {}},
    ["minimap"] = {
        -- Der Knopf an der Minimap. winkel in Grad, gegen den
        -- Uhrzeiger gezählt, 0 ist rechts. "an" steht hier
        -- ausdrücklich da: Auffüllen zieht nur FEHLENDE Schlüssel
        -- nach, und beim Abschalten schreibt das Modul false. Ohne
        -- diese Zeile käme ein abgeschalteter Knopf bei jedem
        -- Anmelden zurück.
        ["an"] = true,
        ["winkel"] = 200,
    },
    -- Eigene Schriftpfade für Oberflaeche/Schriftwahl.lua. Leer, und
    -- das bleibt so: hier trägt nur ein, wer einen eigenen Pfad
    -- einträgt. Der Abschnitt steht trotzdem in den Vorgaben, damit
    -- Sp.Teil("schriften") nie nil ist und die Schriftwahl nicht in
    -- SanaDB greifen muss.
    ["schriften"] = {},
    ["charaktere"] = {
        -- ["position"] steht je Rahmen absichtlich nicht hier.
        -- "mass" steht hier NICHT MEHR (bis 0.9.3): das war ein Faktor
        -- auf die Maße der EINEN Vorlage "charakter" -- "eine Vorlage,
        -- fünf Zuschnitte". Seit jeder Rahmen seine eigene Vorlage hat,
        -- trägt die Vorlage das Maß selbst, und ein Faktor daneben wäre
        -- eine zweite Quelle für dieselbe Zahl: der Designer zeigte 140
        -- und der Rahmen wäre 109 breit. Die Wanderung rechnet den
        -- Faktor einmal in die Maße der Vorlage ein und räumt ihn weg.
        ["spieler"]   = {["an"] = true, ["blizzAus"] = true},
        ["ziel"]      = {["an"] = true, ["blizzAus"] = true},
        ["zielziel"]  = {["an"] = true, ["blizzAus"] = true},
        ["fokus"]     = {["an"] = true, ["blizzAus"] = true},
        ["begleiter"] = {["an"] = true, ["blizzAus"] = true},
    },
}

-- Fehlendes aus den Vorgaben nachziehen, Vorhandenes nicht anfassen.
--
-- Auffüllen SCHREIBT NIE in die Vorgabe und legt für jede Tabelle darin
-- eine eigene neue Tabelle im Ziel an. Darum darf dieselbe
-- Vorgabentabelle für alle sechs Rahmen benutzt werden, ohne dass sich
-- zwei Rahmen hinterher eine Tabelle teilen -- und genau das ist der
-- Fehler, den dieser Umbau behebt.
local function Auffuellen(ziel, vorgabe)
    for schluessel, wert in pairs(vorgabe) do
        if type(wert) == "table" then
            if type(ziel[schluessel]) ~= "table" then ziel[schluessel] = {} end
            Auffuellen(ziel[schluessel], wert)
        elseif ziel[schluessel] == nil then
            ziel[schluessel] = wert
        end
    end
end
Sp.Auffuellen = Auffuellen

-------------------------------------------------
-- Die Vorgabezeilen der Klickbelegung -- EINMAL je Rahmen
--
-- EIN MERKER, NICHT EIN AUFFÜLLEN, drückt "nur beim ersten Mal" aus.
-- Auffüllen zieht fehlende Schlüssel nach; in einer LISTE heißt das:
-- eine gelöschte Zeile kommt beim nächsten Anmelden zurück. Genau
-- derselbe Grund, aus dem der Aggro-Indikator seinen Merker
-- "gelegt" hat und nicht in den Vorgaben steht.
--
-- Die Zeilen sind die von 0.11.0 und die des Vorgängers: Linksklick
-- wählt den Charakter, Rechtsklick öffnet das Menü. Das ist, was ein
-- Rahmen können muss, bevor ein Heilzauber darauf liegt.
--
-- JE RAHMEN EINE NEUE TABELLE JE ZEILE -- nicht eine gemeinsame
-- Vorlagentabelle in alle sechs schreiben. Sechs Rahmen, die sich
-- eine Zeile teilen, wären schlimmer als der Fehler, den die Trennung
-- je Rahmen überhaupt behebt.
-------------------------------------------------
local KLICK_VORGABEZEILEN = {
    {["taste"] = 1, ["vorsatz"] = "", ["art"] = "ziel"},
    {["taste"] = 2, ["vorsatz"] = "", ["art"] = "menue"},
}
Sp.KLICK_VORGABEZEILEN = KLICK_VORGABEZEILEN

local function KlickVorgabe(r)
    local k = r["klick"]
    if type(k) ~= "table" then return false end
    if k["gefuellt"] == true then return false end
    if type(k["liste"]) ~= "table" then k["liste"] = {} end
    local liste = k["liste"]
    -- Nur in eine LEERE Liste. Steht schon etwas darin (eine
    -- Datenbank, die der Nutzer schon bearbeitet hat, deren Merker
    -- aber fehlt), wird nichts angehängt -- sonst stünde die
    -- Vorgabezeile zweimal da.
    if #liste == 0 then
        for i = 1, #KLICK_VORGABEZEILEN do
            local neu = {}
            Auffuellen(neu, KLICK_VORGABEZEILEN[i])
            liste[i] = neu
        end
    end
    k["gefuellt"] = true
    return true
end
Sp.KlickVorgabe = KlickVorgabe

-------------------------------------------------
-- DAS KLICK-ERBE, DAS DAS PRESET VERLOREN HAT (0.168.31)
--
-- Gemeldet: "das Vererben der Klickzauber von Gruppe auf Begleiter
-- scheint nicht zu funktionieren". Gemessen am Client: die Knöpfe von
-- "gruppenbegleiter" trugen auf Links "target", die der Gruppe das
-- Makro. Und gelesen in den gespeicherten Einstellungen: bei
-- "gruppenbegleiter" stand der Merker "klickGelegt", aber KEINE
-- Vererbung.
--
-- DER GRUND WAR DAS PRESET. Beim Schreiben eines Presets flog mit der
-- Klickbelegung (zu Recht: sie nennt Zauber einer Klasse) auch die
-- Klick-VERERBUNG hinaus -- die Merker "klickGelegt" und
-- "erbeGelegt" aber blieben. Wer das Preset lud, bekam also Fenster,
-- die sich für fertig eingerichtet hielten und doch nichts erbten:
-- Begleiter, Tanks und eigene Fenster mit zwei Vorgabezeilen statt
-- der Belegung der Gruppe. Seit 0.168.31 bleibt die Vererbung im
-- Preset; dies hier repariert die Datenbanken, die es schon geladen
-- haben.
--
-- EINMAL (Merker "klickErbeGeheilt"), und NUR, wo nichts dagegen
-- spricht: das Fenster ist eines, dem Sana die Vererbung von sich aus
-- legt (Rahmen/Gruppenbegleiter.lua, Gruppentanks.lua, Eigen.lua),
-- es gilt als eingerichtet, es erbt den Klick gerade nicht, UND seine
-- eigene Liste ist noch genau die zwei Vorgabezeilen. Wer das Erbe
-- gelöst und sich eine eigene Belegung gebaut hat, behält sie.
-------------------------------------------------
local function KlickUnberuehrt(k)
    if type(k) ~= "table" or type(k["liste"]) ~= "table" then return false end
    local liste = k["liste"]
    if #liste ~= #KLICK_VORGABEZEILEN then return false end
    for i = 1, #KLICK_VORGABEZEILEN do
        local soll, ist = KLICK_VORGABEZEILEN[i], liste[i]
        if type(ist) ~= "table" then return false end
        for _, feld in ipairs({"taste", "vorsatz", "art"}) do
            if tostring(ist[feld]) ~= tostring(soll[feld]) then return false end
        end
    end
    return true
end

local function KlickErbeHeilen(db)
    if type(db) ~= "table" or db["klickErbeGeheilt"] == true then return 0 end
    db["klickErbeGeheilt"] = true
    local alle = db["rahmen"]
    if type(alle) ~= "table" or type(alle["gruppe"]) ~= "table" then return 0 end
    local function Gelegt(abschnitt, merker)
        return type(db[abschnitt]) == "table" and db[abschnitt][merker] == true
    end
    local geheilt = 0
    for name, r in pairs(alle) do
        local gemeint = type(name) == "string" and type(r) == "table" and (
            (name == "gruppenbegleiter" and Gelegt("gruppenbegleiter", "klickGelegt"))
            or (name == "gruppentanks" and Gelegt("gruppentanks", "erbeGelegt"))
            or string.match(name, "^eigen%d+$") ~= nil)
        if gemeint and KlickUnberuehrt(r["klick"]) then
            if type(r[ERBT]) ~= "table" then r[ERBT] = {} end
            if r[ERBT]["klick"] == nil then
                r[ERBT]["klick"] = "gruppe"
                geheilt = geheilt + 1
            end
        end
    end
    return geheilt
end
Sp.KlickErbeHeilen = KlickErbeHeilen

-- Die vier Bereiche je Rahmen auffüllen.
--
-- UEBER Sp.BEREICHE UND NICHT UEBER pairs(JE_RAHMEN), seit 0.16.0:
-- "erbt" liegt im SELBEN Rahmenabschnitt wie die Bereiche, ist aber
-- keiner. Solange die Schleife über die Vorgaben lief, hing daran
-- nur, dass niemand eine Vorgabe für "erbt" hineinschreibt --
-- und genau das wäre der naheliegende nächste Griff, wenn jemand
-- eine SECHSTE Bereichsangabe einfuehrt. Jetzt ist Sp.BEREICHE die
-- eine Wahrheit darüber, was ein Bereich ist; Sp.BereicheStimmen()
-- hält fest, dass sie und JE_RAHMEN sich deckeln, und
-- Pruefung/kern_dry.lua fragt danach.
local function RahmenAuffuellen(db)
    if type(db["rahmen"]) ~= "table" then db["rahmen"] = {} end
    local alle = db["rahmen"]
    for _, rahmen in ipairs(RAHMEN) do
        if type(alle[rahmen]) ~= "table" then alle[rahmen] = {} end
        local r = alle[rahmen]
        for _, name in ipairs(Sp.BEREICHE) do
            local vorgabe = JE_RAHMEN[name]
            -- Der Riegel steht hier und nicht nur in der Liste: ein
            -- "erbt" in Sp.BEREICHE bekäme sonst eine leere Tabelle
            -- und wäre damit ein Bereich.
            if name ~= ERBT and type(vorgabe) == "table" then
                if type(r[name]) ~= "table" then r[name] = {} end
                Auffuellen(r[name], vorgabe)
            end
        end
        -- NACH dem Auffüllen: davor gibt es den Abschnitt "klick"
        -- noch nicht.
        KlickVorgabe(r)
    end
end
Sp.RahmenAuffuellen = RahmenAuffuellen
RahmenAuffuellenSpaeter = RahmenAuffuellen

-- Umbenennungen, die schon gespeicherte Einstellungen betreffen.
--
-- "Einheit" heißt in Sana jetzt "Charakter" -- das ist die Sprache des
-- Projekts, nicht eine Laune. Nur: in der Datenbank stehen die alten
-- Schlüssel, und ohne diese Wanderung wären die Einstellungen beim
-- ersten Start nach dem Umbau still weg. Eine Umbenennung, die Daten
-- verliert, ist keine Umbenennung, sondern ein Datenverlust mit
-- freundlichem Namen.
--
-- {alterSchlüssel, neuerSchlüssel} -- unter SanaDB
local WANDERUNG = {
    {"einheiten", "charaktere"},
}

-- Dasselbe eine Ebene tiefer: die Vorlagenart.
local WANDERUNG_VORLAGEN = {
    {"einheit", "charakter"},
}

-- Die fünf Einzelrahmen, die bis 0.9.3 EINE Vorlage geteilt haben.
-- Eigene Liste und nicht RAHMEN ohne "gruppe": hier stehen die Ziele
-- EINER Wanderung, und die ändern sich nicht mehr, wenn später ein
-- siebter Rahmen dazukommt. Eine Wanderung, deren Zielliste mitwächst,
-- kopiert eines Tages in einen Rahmen, den es zur Zeit der alten
-- Datenbank gar nicht gab.
local WANDERUNG_VORLAGE_EINZEL =
    {"spieler", "ziel", "zielziel", "fokus", "begleiter"}

-- Die Vorlage "charakter" in alle fünf Einzelrahmen.
--
-- Kopiert wird über Auffüllen, NIE per Zuweisung: Auffüllen legt für
-- jede Tabelle in der Quelle eine eigene neue Tabelle im Ziel an. Ein
-- rohes v[rahmen] = alt gäbe fünf Vorlagen, die sich eine
-- Indikatorenliste teilen -- und das merkt man erst, wenn eine
-- Änderung am Zielrahmen auch am Spielerrahmen erscheint.
--
-- Auffüllen füllt nur FEHLENDES: steht in einer der fünf Vorlagen
-- schon etwas, bleibt es. So überschreibt die Wanderung keine schon
-- neue Datenbank.
--
-- DER FAKTOR "mass" wird dabei eingerechnet, und zwar nur in die Maße,
-- die wirklich aus der alten gemeinsamen Vorlage kommen (die also
-- vorher fehlten). Ohne das wären Ziel des Ziels, Fokus und Begleiter
-- nach dem Laden plötzlich so groß wie der Spielerrahmen.
local function VorlagenWandern(db)
    local v = db["vorlagen"]
    if type(v) ~= "table" then return end
    local alt = v["charakter"]
    if type(alt) ~= "table" then return end
    local f = db["charaktere"]

    for _, rahmen in ipairs(WANDERUNG_VORLAGE_EINZEL) do
        local ziel = v[rahmen]
        if type(ziel) ~= "table" then
            ziel = {}
            v[rahmen] = ziel
        end
        -- VOR dem Auffüllen fragen: danach stehen die Maße der alten
        -- Vorlage darin und "kam das von hier?" ist nicht mehr zu
        -- beantworten.
        local breiteFehlte = ziel["breite"] == nil
        local hoeheFehlte = ziel["hoehe"] == nil
        Auffuellen(ziel, alt)

        local e = (type(f) == "table") and f[rahmen] or nil
        local faktor = (type(e) == "table") and e["mass"] or nil
        -- Grenzen, weil in SanaDB nach einem Absturz alles stehen kann.
        -- 1 ist kein Rechnen wert.
        if type(faktor) == "number" and faktor > 0 and faktor <= 4
            and faktor ~= 1
        then
            if breiteFehlte and type(ziel["breite"]) == "number" then
                ziel["breite"] = math.floor(ziel["breite"] * faktor + 0.5)
            end
            if hoeheFehlte and type(ziel["hoehe"]) == "number" then
                ziel["hoehe"] = math.floor(ziel["hoehe"] * faktor + 0.5)
            end
        end
        if type(e) == "table" then e["mass"] = nil end
    end

    -- Erst danach weg, wie bei RahmenWandern: wirft Auffüllen, bleibt
    -- die alte Vorlage stehen und der nächste Start versucht es wieder.
    -- Und solange sie weg ist, tut ein zweiter Lauf gar nichts mehr --
    -- das ist die Idempotenz.
    v["charakter"] = nil
end
Sp.VorlagenWandern = VorlagenWandern

-- Die Bereiche, die bis 0.7.0 global galten. Jeder wird in ALLE
-- sechs Rahmen kopiert: der Nutzer hat eingestellt, und nach dem Laden
-- soll sich sichtbar nichts ändern.
--
-- Kopiert wird über Auffüllen, und das ist kein Zufall: Auffüllen
-- legt für jede Tabelle in der Quelle eine EIGENE neue Tabelle im Ziel
-- an. Ein rohes db["rahmen"][r][name] = alt gäbe sechs Rahmen, die sich
-- eine Tabelle teilen -- der Fehler, der hier behoben wird, nur
-- schlimmer.
--
-- Und Auffüllen füllt nur FEHLENDES: steht im neuen Abschnitt schon
-- etwas, bleibt es. So überschreibt die Wanderung keine schon neue
-- Datenbank.
-- "auren" steht hier seit 0.20.0 NICHT mehr, "ressourcen" seit
-- 0.53.0: beide Bereiche gibt es nicht mehr (siehe Sp.BEREICHE), und
-- eine Wanderung, die einen Abschnitt anlegt, den niemand liest, wäre
-- Arbeit für nichts.
local WANDERUNG_JE_RAHMEN = {"aussehen", "aggro"}

-- SCHLUESSEL, DIE ES NICHT MEHR GIBT: {Abschnitt, Schlüssel}.
--
-- Auffüllen zieht nur FEHLENDE Schlüssel nach, einen ueberzaehligen
-- räumt es nicht -- ein zurueckgebauter Schlüssel stuende also für
-- immer in der SavedVariables des Nutzers und wäre beim nächsten
-- Blick in die Datei eine Luege über den Stand des Addons. Jeder
-- Rueckbau trägt sich hier ein; die Schleife in Wandern ist mehrfach
-- ausfuehrbar, weil ein zweiter Lauf nichts mehr findet.
--
--   deckkraft.art (0.29.0 bis 0.30.0): die Wahl zwischen Schleier und
--   Deckkraft. Der Schleier ist wieder weg, Deckkraft ist der einzige
--   Weg -- Begründung in Kern/Deckkraft.lua.
local ENTFALLEN = {
    {"deckkraft", "art"},
}

-- GANZE ABSCHNITTE JE RAHMEN, DIE ES NICHT MEHR GIBT (0.53.0).
--
-- ENTFALLEN oben trifft nur die oberste Ebene (db[abschnitt][schlüssel]);
-- ein Abschnitt, der UNTER db["rahmen"][<rahmen>] liegt, wird davon
-- nicht erfasst. Das fiel beim Rueckbau von "ressourcen" auf, und die
-- Lücke zu lassen hiesse, den Kommentar oben ("Jeder Rueckbau trägt
-- sich hier ein") zur Luege zu machen.
--
-- WARUM GERÄUMT UND NICHT LIEGENGELASSEN wie "auren" 0.20.0:
-- Kern/Profil.lua kopiert SanaDB in voller Tiefe, kennt also keine
-- Abschnittsliste. Ein Profil aus 0.52 braechte den Abschnitt beim
-- Einspielen wieder mit -- in eine Datenbank, die ihn nie hatte. Was
-- dann daestuende, wäre nicht einmal mehr ein Rest, sondern eine
-- Neuanlage.
--
--   ressourcen (bis 0.52.1): Balken und Punkteleiste sind
--   Indikatoren geworden; was dort stand (anzeigen, höhe, punkte,
--   punkteHoehe, punkteAbstand), liest niemand mehr.
local ENTFALLEN_JE_RAHMEN = {"ressourcen"}

-- EINZELNE SCHLUESSEL IN EINEM ABSCHNITT JE RAHMEN (0.54.0).
--
-- Der dritte Räumweg, und er stand hier noch nicht: ENTFALLEN trifft
-- nur die oberste Ebene, ENTFALLEN_JE_RAHMEN nur GANZE Abschnitte je
-- Rahmen. Einzelne Schlüssel in rahmen[<r>]["aussehen"] fielen durch
-- beide -- inzwischen sind es vierzehn.
--
-- Dieselbe Begründung wie oben: Kern/Profil.lua kopiert SanaDB in
-- voller Tiefe und kennt keine Abschnittsliste -- ein altes Profil
-- brächte sie sonst wieder mit.
--
--   aussehen.textur/klassenfarbe/verlauf/prozentSkala/verlust/
--   eigen/glanz/glanzStaerke (bis 0.53.0): der Lebensbalken ist ein
--   Indikator geworden, seine Einstellungen stehen im Eintrag.
--
--   aussehen.hintergrund/rand/randAn/randDicke/schatten/
--   schattenStaerke: der Knopfgrund ist ein Indikator der Art
--   "kasten" geworden; Rand und Schatten sind Einstellungen seines
--   Eintrags. Derselbe Weg wie beim Lebensbalken, also auch
--   derselbe Räumweg -- die Liste wächst, kein zweiter Mechanismus.
local ENTFALLEN_JE_SCHLUESSEL = {
    {"aussehen", "textur"},
    {"aussehen", "klassenfarbe"},
    {"aussehen", "verlauf"},
    {"aussehen", "prozentSkala"},
    {"aussehen", "verlust"},
    {"aussehen", "eigen"},
    {"aussehen", "glanz"},
    {"aussehen", "glanzStaerke"},
    {"aussehen", "hintergrund"},
    {"aussehen", "rand"},
    {"aussehen", "randAn"},
    {"aussehen", "randDicke"},
    {"aussehen", "schatten"},
    {"aussehen", "schattenStaerke"},
}

local function RahmenWandern(db)
    for _, name in ipairs(WANDERUNG_JE_RAHMEN) do
        local alt = db[name]
        if type(alt) == "table" then
            if type(db["rahmen"]) ~= "table" then db["rahmen"] = {} end
            local alle = db["rahmen"]
            for _, rahmen in ipairs(RAHMEN) do
                if type(alle[rahmen]) ~= "table" then alle[rahmen] = {} end
                local r = alle[rahmen]
                if type(r[name]) ~= "table" then r[name] = {} end
                Auffuellen(r[name], alt)
            end
            -- Erst danach weg: wirft Auffüllen, bleibt der alte
            -- Abschnitt stehen und der nächste Start versucht es
            -- wieder. Ein halb gewanderter Abschnitt, dessen Quelle
            -- schon gelöscht ist, wäre nicht zu retten.
            db[name] = nil
        end
    end
end
Sp.RahmenWandern = RahmenWandern

-------------------------------------------------
-- DIE AGGROFARBE WANDERT ZUM INDIKATOR (0.80.0)
--
-- Verlangt: "der Navigationspunkt Aggroanzeige kann auch aufgelöst
-- werden und in den Indikator integriert werden". Bis 0.79.1 lag die
-- Farbe je Rahmen in rahmen[<r>].aggro.farbe; jetzt ist sie das Feld
-- "farbe" jedes Indikators mit der Quelle "aggro".
--
-- EINMALIG, und woran das haengt: am Schluessel selbst. Wer ihn noch
-- hat, ist nicht gewandert; danach ist er weg, und niemand legt ihn
-- wieder an (er steht in keiner Vorgabe mehr).
--
-- ZWEI DURCHGAENGE, und die Reihenfolge ist der Punkt: erst fuer
-- JEDEN Rahmen die Farbe bestimmen, die er HEUTE ZEIGT -- wer "aggro"
-- von einem anderen erbte, zeigt dessen Farbe --, dann schreiben und
-- raeumen. In einem Durchgang haette ein Erbe, dessen Quelle schon
-- geraeumt ist, nichts mehr vorgefunden.
--
-- GESCHRIEBEN WIRD IN DIE EIGENE LISTE DES RAHMENS. Erbt er seine
-- VORLAGE, liest ohnehin niemand diese Liste -- er zeigt dann die
-- Indikatoren der Quelle, mit deren Farbe.
--
-- DIE VERERBUNG VON "aggro" WIRD MIT GERAEUMT: sie stuende sonst als
-- Eintrag da, den keine Oberflaeche mehr zeigt und keiner mehr loest.
-------------------------------------------------
local AGGRO_QUELLE = "aggro"

local function AggroFarbeWandern(db)
    local alle = db["rahmen"]
    if type(alle) ~= "table" then return 0 end

    local function Eigene(rahmen)
        local r = alle[rahmen]
        local t = type(r) == "table" and r["aggro"] or nil
        local f = type(t) == "table" and t["farbe"] or nil
        return type(f) == "table" and f or nil
    end
    local function Quelle(rahmen)
        local gesehen = {[rahmen] = true}
        local hier = rahmen
        for _ = 1, KETTE_MAX do
            local r = alle[hier]
            local e = type(r) == "table" and r[ERBT] or nil
            local von = type(e) == "table" and e["aggro"] or nil
            if type(von) ~= "string" or gesehen[von]
                or type(alle[von]) ~= "table" then
                return hier
            end
            gesehen[von] = true
            hier = von
        end
        -- Kette zu lang: wie Sp.Quelle, der Rahmen selbst.
        return rahmen
    end

    -- 1. Was jeder Rahmen heute zeigt.
    local zeigt, irgendwer = {}, false
    for rahmen in pairs(alle) do
        if type(rahmen) == "string" then
            if Eigene(rahmen) then irgendwer = true end
            zeigt[rahmen] = Eigene(Quelle(rahmen))
        end
    end
    if not irgendwer then return 0 end

    -- 2. In die Indikatoren, dann raeumen.
    local geschrieben = 0
    local v = db["vorlagen"]
    for rahmen, r in pairs(alle) do
        local farbe = zeigt[rahmen]
        local vorlage = type(v) == "table" and v[rahmen] or nil
        local liste = type(vorlage) == "table" and vorlage["indikatoren"] or nil
        if farbe and type(liste) == "table" then
            for _, eintrag in pairs(liste) do
                if type(eintrag) == "table"
                    and eintrag["quelle"] == AGGRO_QUELLE then
                    -- EINE EIGENE TABELLE je Eintrag: geteilt, aenderte
                    -- ein Farbwaehler alle zugleich.
                    eintrag["farbe"] = {farbe[1], farbe[2], farbe[3], farbe[4]}
                    geschrieben = geschrieben + 1
                end
            end
        end
    end
    for _, r in pairs(alle) do
        if type(r) == "table" then
            if type(r["aggro"]) == "table" then r["aggro"]["farbe"] = nil end
            if type(r[ERBT]) == "table" then r[ERBT]["aggro"] = nil end
        end
    end
    return geschrieben
end
Sp.AggroFarbeWandern = AggroFarbeWandern

local function Wandern(db)
    for _, paar in ipairs(WANDERUNG) do
        local alt, neu = paar[1], paar[2]
        if db[alt] ~= nil and db[neu] == nil then
            db[neu] = db[alt]
            db[alt] = nil
        end
    end
    local v = db["vorlagen"]
    if type(v) == "table" then
        for _, paar in ipairs(WANDERUNG_VORLAGEN) do
            local alt, neu = paar[1], paar[2]
            if v[alt] ~= nil and v[neu] == nil then
                v[neu] = v[alt]
                v[alt] = nil
            end
        end
    end
    for _, paar in ipairs(ENTFALLEN) do
        local abschnitt, schluessel = paar[1], paar[2]
        local t = db[abschnitt]
        if type(t) == "table" then t[schluessel] = nil end
    end
    -- Die ganzen Abschnitte je Rahmen. Beide Lagen räumen: der alte
    -- globale Schlüssel (vor 0.7.1) und der je Rahmen (ab 0.7.1).
    -- Mehrfach ausführbar -- ein zweiter Lauf findet nichts mehr.
    for _, name in ipairs(ENTFALLEN_JE_RAHMEN) do
        db[name] = nil
        local alle = db["rahmen"]
        if type(alle) == "table" then
            for _, r in pairs(alle) do
                if type(r) == "table" then r[name] = nil end
            end
        end
    end
    -- NACH der Umbenennung "einheit" -> "charakter": eine Datenbank aus
    -- 0.6 wandert damit in EINEM Lauf bis zu den sechs Vorlagen durch.
    -- Umgekehrt stünde "einheit" noch da und die zweite Wanderung
    -- fände nichts.
    VorlagenWandern(db)
    RahmenWandern(db)
    -- NACH RahmenWandern: ein ganz alter Stand hat "aggro" noch
    -- global und bekommt es dort erst je Rahmen.
    AggroFarbeWandern(db)

    -- ZULETZT, NACH RahmenWandern: dessen Auffüllen holt aus einem
    -- alten globalen db["aussehen"] die entfallenen Schlüssel wieder
    -- hervor. Stuende dieses Räumen davor, brächte eine Datenbank aus
    -- 0.6 sie in EINEM Lauf zurück.
    for _, paar in ipairs(ENTFALLEN_JE_SCHLUESSEL) do
        local abschnitt, schluessel = paar[1], paar[2]
        local oben = db[abschnitt]
        if type(oben) == "table" then oben[schluessel] = nil end
        local alle = db["rahmen"]
        if type(alle) == "table" then
            for _, r in pairs(alle) do
                if type(r) == "table" and type(r[abschnitt]) == "table" then
                    r[abschnitt][schluessel] = nil
                end
            end
        end
    end
    return db
end
Sp.Wandern = Wandern

-- Wer nach dem Laden etwas aus der Datenbank einrichten muss, traegt
-- sich hier ein (0.130.0: die eigenen Fenster melden ihre Rahmen an).
-- BEI JEDEM Laden gerufen, nicht nur beim ersten: Sp.Laden kann laufen,
-- bevor Kern/Profil das Profil eingehaengt hat, und laeuft dann noch
-- einmal -- mit einer anderen Datenbank.
local nachLaden = {}
function Sp.NachLaden(fn)
    if type(fn) == "function" then nachLaden[#nachLaden + 1] = fn end
end

function Sp.Laden()
    if type(_G.SanaDB) ~= "table" then _G.SanaDB = {} end
    -- VOR dem Auffüllen: sonst legt Auffüllen die neuen Abschnitte mit
    -- Vorgaben an, und die Wanderung fände sie schon besetzt vor.
    Wandern(_G.SanaDB)
    Auffuellen(_G.SanaDB, VORGABEN)
    RahmenAuffuellen(_G.SanaDB)
    -- NACH dem Auffüllen: erst dann stehen die Klicklisten da, an
    -- denen KlickErbeHeilen "unberührt" erkennt.
    KlickErbeHeilen(_G.SanaDB)
    Sp.db = _G.SanaDB
    for i = 1, #nachLaden do pcall(nachLaden[i], Sp.db) end
    return Sp.db
end

-- Kurzer Weg zu einem Abschnitt, auch bevor geladen wurde. Die vier
-- Bereiche, die je Rahmen gelten, liegen hier NICHT -- für die gibt es
-- Sp.Rahmenteil. Sp.Teil("aussehen") liefert also nil, und das ist
-- Absicht: ein Aufrufer, der den Umbau nicht mitgemacht hat, soll
-- nichts finden statt eine zweite Wahrheit.
function Sp.Teil(name)
    if not Sp.db then Sp.Laden() end
    return Sp.db[name]
end

-------------------------------------------------
-- Sp.Rahmenteil: ein Bereich EINES Rahmens
--
-- Legt an, was fehlt -- auch einen Rahmen, den es in Sp.RAHMEN noch
-- nicht gibt. So kostet ein siebter Rahmen später keine Wanderung.
--
-- Es wird KEINE Tabelle gebaut: zurück kommt die Tabelle aus SanaDB
-- selbst. Module/Ressourcenbalken.lua ruft dies in Auffrischen, das
-- mehrmals je Sekunde läuft.
-------------------------------------------------
function Sp.Rahmenteil(rahmen, name)
    if type(name) ~= "string" or type(JE_RAHMEN[name]) ~= "table" then
        return nil
    end
    if type(rahmen) ~= "string" or rahmen == "" then rahmen = RAHMEN_VORGABE end
    if not Sp.db then Sp.Laden() end
    if type(Sp.db) ~= "table" then return nil end

    -- HIER WIRKT DIE VERERBUNG, und nur hier. Sp.Rahmenteil ist der
    -- einzige Weg an einen Abschnitt -- jedes Modul und jede Seite
    -- liest schon darüber, also erben sie damit alle auf einmal, und
    -- zwar LEBENDIG: zurück kommt die Tabelle der Quelle selbst,
    -- keine Kopie.
    rahmen = Sp.Quelle(rahmen, name)

    local alle = Sp.db["rahmen"]
    if type(alle) ~= "table" then
        alle = {}
        Sp.db["rahmen"] = alle
    end
    local r = alle[rahmen]
    if type(r) ~= "table" then
        r = {}
        alle[rahmen] = r
    end
    local t = r[name]
    if type(t) ~= "table" then
        t = {}
        r[name] = t
    end
    -- Jedes Mal auffüllen, nicht nur beim Anlegen: ein Schlüssel, der
    -- in einer neuen Fassung dazukommt, soll auch in einem Rahmen
    -- nachkommen, der schon in der Datenbank steht. Auffüllen baut
    -- keine Tabelle, es läuft nur über die Vorgabe.
    Auffuellen(t, JE_RAHMEN[name])
    return t
end

-------------------------------------------------
-- Bericht: /sana vererbung
--
-- Je Rahmen, was geerbt ist und WOHER -- und ausdrücklich, wenn eine
-- Kette ABGEBROCHEN wurde. Das ist der Grund, aus dem Sp.Quelle einen
-- zweiten Rückgabewert hat: ein stiller Rückfall auf den eigenen
-- Abschnitt sieht im Spiel genau so aus wie eine Einstellung, die
-- nicht wirkt, und der Nutzer sucht dann an der falschen Stelle.
--
-- Hier und nicht in einem Modul: "erbt" gehört zur Datenbank, und
-- die gehört dieser Datei. Die Rahmenseiten nennen es nur in ihrer
-- Überschrift (das kostet keine Höhe), ganz steht es hier.
-------------------------------------------------
function Sp.Bericht()
    local z = {}
    local wieviele = 0
    for _, rahmen in ipairs(RAHMEN) do
        local teile = {}
        for _, was in ipairs(ERBBAR) do
            local von = Sp.ErbtVon(rahmen, was)
            if von ~= nil then
                wieviele = wieviele + 1
                local quelle, grund = Sp.Quelle(rahmen, was)
                local text = was .. " <- " .. tostring(von)
                if grund then
                    -- ABGEBROCHEN. Dann gilt der eigene Abschnitt
                    -- (oder der letzte, der trägt), und das muss
                    -- dastehen.
                    text = text .. " |cffff4040ABBRUCH: " .. grund
                        .. " -- es gilt " .. tostring(quelle) .. "|r"
                elseif quelle ~= von then
                    text = text .. " (Kette endet bei " .. tostring(quelle) .. ")"
                end
                teile[#teile + 1] = text
            end
        end
        if #teile == 0 then
            z[#z + 1] = rahmen .. ": alles eigen"
        else
            z[#z + 1] = rahmen .. ": " .. table.concat(teile, " | ")
        end
    end

    z[#z + 1] = "eingestellt: " .. wieviele .. " von "
        .. (#RAHMEN * #ERBBAR) .. " moeglichen"
    z[#z + 1] = "vererbbar: " .. table.concat(ERBBAR, ", ")
    z[#z + 1] = "\"" .. ERBT .. "\" steht NEBEN den " .. #Sp.BEREICHE
        .. " Bereichen und ist keiner"
    local stimmt, warum = Sp.BereicheStimmen()
    z[#z + 1] = "Bereiche und Vorgaben deckeln sich: "
        .. (stimmt and "ja" or ("|cffff4040nein -- " .. tostring(warum) .. "|r"))
    -- Lebendig heißt: DIESELBE Tabelle, nicht dieselben Werte. Das
    -- ist am Bericht nachzusehen, und es ist die Behauptung, an der
    -- die ganze Vererbung hängt.
    local gleich = 0
    for _, rahmen in ipairs(RAHMEN) do
        for _, bereich in ipairs(Sp.BEREICHE) do
            local quelle = Sp.Quelle(rahmen, bereich)
            if quelle ~= rahmen
                and Sp.Rahmenteil(rahmen, bereich)
                    == Sp.Rahmenteil(quelle, bereich)
            then
                gleich = gleich + 1
            end
        end
    end
    z[#z + 1] = "lebendig (Erbe und Quelle teilen DIESELBE Tabelle): "
        .. gleich .. " Bereiche"
    return z
end
