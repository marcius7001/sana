--[[
Modulseiten: die Bedienelemente für Aggro und Reichweite.

WARUM DIESE DATEI ES ÜBERHAUPT GIBT. Module/Aggro.lua und die anderen
Module lesen ihre Einstellungen aus SanaDB -- und bis 0.6.0 hatte
keine einzige davon ein Bedienelement. Wer die Aggrofarbe ändern
wollte, musste

    /run SanaDB["aggro"]["farbe"] = {1, 0, 0, 1}

tippen und neu laden (so lagen die Abschnitte damals; seit 0.7.1
liegen sie je Rahmen, siehe unten). Das ist kein
Einstellungsfenster, das ist eine Datenbank mit Anleitung. Hier
stehen die fehlenden Seiten.

Eigene Datei und nicht in Oberflaeche/Fenster.lua: dort stehen die
Seiten, die zum Grundgerüst gehören (Gruppe, Aussehen, Anordnen). Eine
Seite, die ein MODUL bedient, gehört dorthin, wo auch das Modul fehlen
darf -- und das Fenster muss ohne sie aufgehen.

ZWEI SEITEN, UND DREIMAL IST EINE AUF DEMSELBEN WEG GEGANGEN. Es
waren vier: "ressourcen", "auren", "aurenarten" und "aggro"; dazu kam
später "reichweite". Die beiden Aurenseiten fielen 0.20.0 und die
Ressourcenseite 0.53.0 -- jedes Mal, weil aus einer
Moduleinstellung INDIKATOREN wurden, die im Designer liegen, wo der
Nutzer sie mit der Maus legt. Die Begründungen stehen noch einmal an
den Stellen, an denen die Seiten standen.

TRÄGE. Beim Laden entsteht nur diese Tabelle und zwei F.Seite-Einträge.
Kein Rahmenobjekt. Den Inhalt baut das Fenster beim ersten Öffnen genau
dieser Seite.

DIE BERICHTE -- SEIT 0.89.1 NICHT MEHR IM FENSTER. Was die nächsten
zwei Absätze und der Abschnitt HÖHE beschreiben, ist Geschichte: der
Berichtsblock stand zuletzt nur noch auf der Seite "reichweite" und ist
dort weggenommen ("ich glaub das kann raus"). Die Berichte gibt es
weiter, über den Chatbefehl (/sana reichweite).

Jedes Modul hat ein Bericht() -- die einzige
Möglichkeit, auf DIESEM Client zu messen, was Blizzard gerade geheim
hält. Bis 0.6.0 war das nur über /sana aggro und Geschwister zu
haben, also im Chat, wo es nach drei Kampfmeldungen weg ist. Auf den
Seiten dieser Datei steht es im Fenster, direkt neben den
Einstellungen, auf die es sich bezieht, mit einem Knopf "Neu messen".
Ein Modul OHNE Seite behält seinen Chatbefehl -- /sana ressourcen
ist seit 0.53.0 wieder genau das.

Ein Bericht ist eine LISTE, keine Zusicherung: er kommt aus dem Spiel
und kann beliebig lang sein. Darum ein Block mit FESTER Zeilenzahl
(BERICHT_ZEILEN); ist mehr da, sagt die letzte Zeile, wie viel fehlt
und über welchen Befehl es ganz zu haben ist. Ein Bericht, der die Seite
sprengt, wäre schlimmer als ein gekürzter.

SENKRECHTE STRICHE. Module/Auren.lua verdoppelt in seinem Bericht jeden
"|" zu "||", weil ein einzelnes "|R" in "HARMFUL|RAID" sonst als
Farbende gelesen würde. Dieser Bericht steht seit 0.20.0 nicht mehr in
diesem Fenster -- der Hinweis bleibt, weil er für jeden Bericht gilt.
Diese Verdopplung wird hier NICHT zurückgenommen. Der Grund: ein FontString geht durch denselben
Auswerter für Steuerfolgen wie der Chat -- |c, |r, |T, |n und "||" für
einen einzelnen Strich sind nicht eine Eigenheit des Chatfensters,
sondern der Textausgabe. Die Entscheidung ist außerdem die mit dem
harmlosen Fehlschlag: täusche ich mich, steht in einer Berichtszeile ein
Strich zu viel. Nehme ich die Verdopplung zurück und täusche mich,
verschluckt der Auswerter Text -- aus "HARMFUL|RAID" wird "HARMFULAID".
Im Spiel nachgeprüft ist es nicht; nachprüfbar ist es nur dort.

DIE RAHMENAUSWAHL, SEIT 0.7.1. Die Bereiche "aussehen" und "aggro"
liegen je Rahmen (Kern/Speicher.lua).
Jede dieser Seiten stellt darum IMMER genau einen der sechs Rahmen, und
oben steht, welcher. Die Wahl ist Zustand der OBERFLAECHE, keine
Einstellung: sie steht in einer dateilokalen Variablen und nicht in der
Datenbank. Was der Nutzer beim letzten Mal angesehen hat, ist nichts,
was gespeichert gehört -- und ein gespeicherter Oberflaechenzustand ist
ein Schlüssel, den eine Wanderung später mitschleppen muss.

Die Wahl gilt für ALLE Seiten zusammen, die einen Bereich je Rahmen
stellen. Wer auf "Aggro" den
Fokusrahmen stellt und dann auf "Aussehen" geht, will dort denselben
Rahmen stellen -- zwei Seiten mit zwei verschiedenen Rahmen
nebeneinander wäre die Art Falle, die man erst merkt, wenn man es
falsch eingestellt hat. Beim Wechsel wird die OFFENE Seite mit F.Alles
neu gestellt; die anderen holen beim Öffnen ohnehin frisch (F.Waehlen
ruft F.Alles).

HÖHE. Eine Rahmenauswahl kostet ZEILE + STUFE, also 32 Einheiten. Die
engste Seite lag bei 410 von 440 und wäre damit auf 442 gekommen.
Darum ist der Berichtsblock von 8 auf 7 Zeilen gekürzt: 13 Einheiten
weniger, und die achte Zeile sagte ohnehin nur, dass es im Chat mehr
gibt. Gequetscht wird nichts. (Die engste Seite war "ressourcen"; sie
ist seit 0.53.0 weg, die sieben Zeilen bleiben -- Begründung bei
BERICHT_ZEILEN.)

KEINE GEHEIMWERTE. Die Seiten stellen eigene Einstellungen -- Zahlen und
Wahrheitswerte aus SanaDB, nie etwas aus dem Spiel. Die Berichte kommen
aus Modulen, die selbst mit Geheimwerten umgehen; hier gehen nur
Zeichenketten durch SetText. An keinen Rahmen dieser Datei fliesst ein
Spielwert, also kann auch keine Ankerkette geheim werden.
]]
local _, S = ...

S.oberflaeche = S.oberflaeche or {}
local M = {}
S.oberflaeche.modulseiten = M

local F = S.oberflaeche.fenster
local P = S.kern.pixel
local W = S.kern.werte
local L = S.kern.sprache

-- Die Schlüssel in der Reihenfolge, in der sie in der Seitenleiste
-- stehen. Lückenlose Liste: ipairs bricht am ersten nil ab.
-- "ressourcen" stand hier bis 0.33.0, war dann bis 0.52.1 eine Lasche
-- von "Aussehen" und ist seit 0.53.0 ganz weg: Balken und
-- Punkteleiste sind Indikatoren, und die stellt man im Designer.
-- SEIT 0.119.0 LEER: "reichweite" und "bufftracker" sind Laschen der
-- Seite "Allgemein" und stehen darum unten in LASCHEN.
local SCHLUESSEL = {}
M.SCHLUESSEL = SCHLUESSEL

-- UND DIE LASCHEN, die diese Datei anmeldet.
--
-- SEIT 0.53.0 LEER, und die Liste bleibt trotzdem stehen. Zwei
-- Gründe: M.Auffrischen und M.Bericht laufen über beide Listen, und
-- eine Lasche, die in keiner steht, frischt nie auf -- und zwar
-- stumm. Wer hier je wieder eine anmeldet, soll sie eintragen und
-- nicht erst die Mechanik zurückbauen müssen.
local LASCHEN = {
    {seite = "allgemein", schluessel = "reichweite"},
    {seite = "allgemein", schluessel = "bufftracker"},
}
M.LASCHEN = LASCHEN

-------------------------------------------------
-- Zugriff auf die Einstellungen
--
-- Zwei Wege, und der erste ist der bessere: hat das Modul ein
-- Einstellung(), füllt es Fehlendes aus seinen EIGENEN Vorgaben auf und
-- es gibt nur eine Quelle je Zahl. Seit 0.7.0 haben alle drei Module
-- eines; der zweite Weg über den Abschnitt aus SanaDB bleibt für ein
-- Modul, das später einmal keines mitbringt.
-------------------------------------------------
local function Teil(name)
    local Sp = S.kern.speicher
    if type(Sp) ~= "table" or type(Sp.Teil) ~= "function" then return nil end
    local t = W.Ruf(Sp.Teil, name)
    return type(t) == "table" and t or nil
end

-- Der Abschnitt EINES Rahmens. Erst das Modul fragen -- es füllt
-- Fehlendes aus seinen EIGENEN Vorgaben auf, und dann gibt es nur eine
-- Quelle je Zahl. Der zweite Weg über Kern/Speicher bleibt für ein
-- Modul, das später einmal kein Einstellung(rahmen) mitbringt.
local function Abschnitt(modul, name)
    local rahmen = M.Rahmen()
    if type(modul) == "table" and type(modul.Einstellung) == "function" then
        local t = W.Ruf(modul.Einstellung, rahmen)
        if type(t) == "table" then return t end
    end
    local Sp = S.kern.speicher
    if type(Sp) == "table" and type(Sp.Rahmenteil) == "function" then
        local t = W.Ruf(Sp.Rahmenteil, rahmen, name)
        if type(t) == "table" then return t end
    end
    return nil
end

-------------------------------------------------
-- SCHREIBEN, SEIT 0.16.0: UEBER Sp.Setzen
--
-- Abschnitt() liefert die Tabelle der QUELLE, wenn der gewählte
-- Rahmen diesen Bereich erbt (Kern/Speicher.lua, Sp.Rahmenteil). Ein
-- rohes t[schlüssel] = wert würde sie damit ändern -- und mit ihr
-- jeden anderen Erben derselben Quelle. Die Sperre an den Bausteinen
-- ist eine Zusage, Sp.Setzen ist der Riegel.
--
-- pfad ist ein Schlüssel oder eine Liste; die Entfernungsarten
-- liegen unter {"entfernArten", <art>}.
--
-- Weist Sp.Setzen ab, wird die Seite neu gestellt: der Baustein
-- zeigte sonst, was angeklickt wurde, und nicht, was gilt.
-------------------------------------------------
local function Schreiben(inhalt, bereich, pfad, wert)
    local Sp = S.kern.speicher
    if type(Sp) ~= "table" or type(Sp.Setzen) ~= "function" then return false end
    local ok = W.Ruf(Sp.Setzen, M.Rahmen(), bereich, pfad, wert)
    if ok then return true end
    if type(F) == "table" and type(F.Alles) == "function" then
        F.Alles(inhalt)
    end
    return false
end

-- Der Zusatz an der ersten Überschrift einer Seite, und die Frage,
-- mit der sie ihre Bausteine sperrt. Beides liegt in
-- Oberflaeche/Fenster.lua -- hier nur die Durchreiche, damit diese
-- Datei ohne jenes Fenster nicht wirft.
local function Erbzusatz(bereich)
    if type(F) ~= "table" or type(F.Erbzusatz) ~= "function" then return "" end
    local z = W.Ruf(F.Erbzusatz, M.Rahmen(), bereich)
    return type(z) == "string" and z or ""
end

local function Sperren(inhalt, bereich)
    if type(F) ~= "table" or type(F.SperrenAlle) ~= "function" then return 0 end
    if type(F.Erbgesperrt) ~= "function" then return 0 end
    return F.SperrenAlle(inhalt, F.Erbgesperrt(bereich)) or 0
end

-- Der Hinweis, wenn ein Modul auf diesem Client nicht geladen ist. Die
-- Seite geht trotzdem auf: wer sie anklickt, soll lesen, warum sie leer
-- ist, statt einen Lua-Fehler zu bekommen.
local function Fehlt(inhalt, was)
    F.Hinweis(inhalt, "|cffff4040" .. was .. " ist auf diesem Client nicht"
        .. " geladen.|r Die Seite bleibt leer -- es gibt nichts zu"
        .. " stellen. |cff66ccff/" .. S.BEFEHL .. " kann|r sagt, was"
        .. " dieser Client kann.")
end

local function KeinAbschnitt(inhalt, name)
    F.Hinweis(inhalt, "|cffff4040Der Abschnitt \"" .. name .. "\" fehlt in"
        .. " der gespeicherten Datenbank.|r Die Vorgaben dafür gehören nach"
        .. " Kern/Speicher.lua, nicht hierher -- eine Oberfläche, die"
        .. " Abschnitte nachbaut, legt eine zweite Quelle an.")
end

-------------------------------------------------
-- Die Rahmenauswahl
--
-- WELCHER Rahmen gerade gestellt wird. Zustand der Oberfläche, nicht
-- Einstellung -- darum hier und nicht in SanaDB.
-------------------------------------------------
-------------------------------------------------
-- Welcher Rahmen gerade gestellt wird
--
-- Steht seit 0.8.0 in Oberflaeche/Fenster.lua: die Seite "Aussehen"
-- dort stellt denselben Abschnitt je Rahmen, und alle fünf Seiten
-- teilen sich EINE Wahl -- wer auf "Aussehen" den Fokusrahmen gewählt
-- hat, will auf "Auren" nicht wieder umschalten. Hier bleiben nur die
-- zwei Durchreichen, damit der Rest dieser Datei nichts davon wissen
-- muss.
-------------------------------------------------
function M.Rahmen()
    if type(F.Rahmen) == "function" then return F.Rahmen() end
    -- Ohne Fenster.lua gibt es keine Seite, auf der etwas zu wählen
    -- wäre; der Bericht ruft M.Rahmen aber trotzdem.
    local Sp = S.kern.speicher
    return (type(Sp) == "table" and Sp.RAHMEN_VORGABE) or "gruppe"
end

local function Rahmenauswahl(inhalt)
    if type(F.Rahmenauswahl) ~= "function" then return nil end
    return F.Rahmenauswahl(inhalt)
end

-------------------------------------------------
-- DIE LASCHE "Ressourcen" IST WEG (0.53.0)
--
-- Sie war von 0.34.0 bis 0.52.1 eine Lasche der Seite "Aussehen" und
-- trug fünf Regler: Balken an, Höhe, Punkteleiste an, Höhe und
-- Abstand der Punkte. Gewünscht war, den Ressourcenbalken "als
-- Indikator anzulegen und aus der Kategorie Aussehen herauszulösen".
--
-- Alle fünf stehen jetzt im Designer -- Lage und Maße als die
-- Regler, die jeder Indikator hat, der Abstand als die Reihe der
-- neunten Art. "An" und "aus" ist der Eintrag selbst: wer keinen
-- Balken will, legt keinen an.
--
-- WAS BLEIBT, ist der Messbericht: /sana ressourcen. Er misst die
-- Geheimhaltung der Ressourcentypen auf DIESEM Client und gehört
-- damit zu keiner Einstellung -- er stand vor 0.7.1 schon im Chat
-- und steht jetzt wieder nur dort.
-------------------------------------------------

-------------------------------------------------
-- DIE SEITEN "auren" UND "aurenarten" SIND IN 0.20.0 WEGGEFALLEN
--
-- Nicht gekürzt, nicht verschoben -- weg. Der Grund ist, dass sie
-- nichts mehr zu stellen hatten: die Aureneinstellungen sind seit
-- 0.20.0 INDIKATOREN und stehen in der Vorlage. Verlangt war genau das
-- ("die Auren gehören doch eigentlich auch in den Indikatorkatalog,
-- ich möchte Buffs, debuffs ebenfalls mit der Maus positionieren,
-- dispell konfiguration gehört auch dorthin"), und zwei Stellen für
-- dieselbe Frage wären Regel 11.
--
-- WAS DABEI VERLORENGEHT, und es wird hier benannt statt verschwiegen:
-- der Berichtsblock stand auf "aurenarten". Er ist weiter zu haben,
-- aber nur im Chat -- |cff66ccff/sana auren|r. Im Designer ist kein
-- Platz dafür: die rechte Spalte hat 372 Einheiten und braucht sie,
-- die linke 354 von 372.
--
-- Zwei Seiten weniger heißt auch: SCHLUESSEL hat zwei Einträge
-- weniger, und M.Auffrischen und M.Bericht laufen über diese Liste.
-------------------------------------------------

-------------------------------------------------
-- DIE SEITE "aggro" GIBT ES SEIT 0.80.0 NICHT MEHR.
--
-- Sie trug zuletzt EINEN Wert, die Farbe des Aggrorahmens (Stufe und
-- Statusfarbe waren schon 0.66.0 an den Indikator gezogen). Verlangt:
-- "der Navigationspunkt Aggroanzeige kann auch aufgelöst werden und
-- in den Indikator integriert werden". Die Farbe ist jetzt das Feld
-- "Farbe" des Aggroindikators im Designer -- das stand dort schon und
-- wirkte nicht.
--
-- DER BERICHTSBLOCK der Seite bleibt ueber /sana aggro im Chat;
-- /sana aggro seite oeffnet den Designer.
-------------------------------------------------

-------------------------------------------------
-- Seite "reichweite" (0.25.0)
--
-- DIE EINZIGE GLOBALE SEITE IN DIESER DATEI, und darum ohne
-- Rahmenauswahl. Die Heilreichweite ist eine Eigenschaft des
-- SPIELERS, nicht eines Rahmens -- wie die Skala eine Eigenschaft des
-- Schirms ist. Was je Rahmen liegt, ist, wie ein Knopf AUSSIEHT; ob
-- man den Priester in der zweiten Gruppe erreicht, ist keine Frage des
-- Rahmens, in dem er steht. Die Entscheidung ist die des Nutzers
-- ("alle sechs Rahmen, aber eine globale Einstellung") und sie deckt
-- sich mit der Begründung im Kopf von Module/Reichweite.lua.
--
-- Eine Rahmenauswahl hier wäre darum nicht bloss ueberfluessig,
-- sondern eine zweite Wahrheit über dieselbe Frage -- genau der
-- Fehlerbericht, aus dem 0.8.0 die Trennung je Rahmen entstanden ist,
-- nur in die andere Richtung.
--
-- NICHT AUF "ANORDNEN", obwohl die Seite dort global ist: GEMESSEN
-- stand "anordnen" bei 392 von 440 nutzbaren Einheiten (der
-- Trockenlauf gibt die Höhen aus), und dieser Block kostet mit
-- Berichtsteil über 300. Es gibt keine Luft, und eine eigene Seite
-- ist ohnehin die ehrlichere Antwort: die Reichweite hat einen
-- Bericht, der erklären muss, WARUM gerade nicht abgeblendet wird.
--
-- DIE SEITE RECHNET NICHTS UND SCHREIBT NICHTS SELBST. Der Haken ruft
-- R.Umschalten, der Regler R.AlphaStellen -- das Modul weiß, dass ein
-- Haken den Takt an- oder abschaltet und dass ein abgeschalteter Takt
-- die Wuensche in Kern/Deckkraft zuruecknehmen muss. Eine Seite, die
-- t["an"] selbst setzte, liesse sechs Rahmen gedaempft stehen.
-------------------------------------------------
-- Seit 0.119.0 eine Lasche der Seite "Allgemein" (Oberflaeche/Fenster).
F.Lasche("allgemein", "reichweite", "Reichweite",
    function(inhalt)
    local R = S.module.reichweite
    if type(R) ~= "table" then
        Fehlt(inhalt, "Module/Reichweite.lua")
        return
    end

    local function e()
        -- Der globale Abschnitt, nicht Abschnitt() -- das fragt nach
        -- dem gestellten RAHMEN, und den gibt es hier nicht.
        if type(R.Einstellung) == "function" then
            local t = W.Ruf(R.Einstellung)
            if type(t) == "table" then return t end
        end
        return Teil("reichweite")
    end
    if not e() then
        KeinAbschnitt(inhalt, "reichweite")
        return
    end

    -- KEIN Erbzusatz an der Überschrift: global, also nichts zu
    -- erben. Und darum auch kein Sperren(inhalt, ...) am Ende.
    F.Ueberschrift(inhalt, "Außerhalb der Reichweite")

    local hinweis

    F.Haken(inhalt, "Unitframes außerhalb der Reichweite abblenden",
        function() return R.An() end,
        function(wert)
            W.Ruf(R.Umschalten, wert and true or false)
            -- F.Alles und nicht nur der Hinweis: der Haken schaltet
            -- den Takt, und der Bericht darunter zählt die
            -- abgeblendeten Knöpfe. Beides ist jetzt anders.
            F.Alles(inhalt)
        end)

    -- Der Regler stellt die Deckkraft, NICHT die Reichweite: die
    -- Reichweite kommt aus dem Spiel und ist nichts, was ein Addon
    -- stellen könnte. "1,00" heißt "nicht abblenden" -- das steht im
    -- Hinweis, weil ein Regler am Anschlag sonst wie ein Fehler
    -- aussieht.
    F.Regler(inhalt, "Deckkraft außerhalb", R.MIN, R.MAX, R.SCHRITT,
        function() return R.Alpha() end,
        function(wert)
            W.Ruf(R.AlphaStellen, wert)
            -- Nicht F.Alles: das holte bei jedem Rastpunkt auch den
            -- Berichtsblock, und der fragt das Spiel. Derselbe Grund
            -- wie beim Stufenregler der Aggroseite.
            if hinweis then W.Gelingt(hinweis.Auffrischen) end
        end)

    hinweis = F.Hinweis(inhalt, function()
        local a = R.Alpha()
        if a >= 1 then return "Auf 1,00 wird nichts abgeblendet." end
        return string.format("Außerhalb steht ein Unitframe auf %.2f"
            .. " statt 1,00.", a)
    end)

    -------------------------------------------------
    -- Die vier Zauber (0.26.0)
    --
    -- WARUM DER NUTZER SIE WAEHLEN MUSS UND NICHT NUR DARF: nicht
    -- jeder Zauber reicht gleich weit, und welcher zählt, weiß nur
    -- der Spieler. Die Vorgabe ist ein Zauber je Klasse -- sie trifft
    -- den Normalfall und nicht jeden Spielstil.
    --
    -- VIER, weil Sana sechs Rahmen stellt: Ziel, Zielziel und Fokus
    -- können feindlich sein, und auf einem TOTEN misst kein
    -- Heilzauber -- wohl aber die Wiederbelebung.
    --
    -- Gefuellt aus dem EIGENEN Zauberbuch (R.Zauberliste), nicht aus
    -- einer gepflegten Liste: eine Zauberkennung gehört im Spiel
    -- geprüft, nicht geraten.
    -------------------------------------------------
    F.Trenner(inhalt)
    F.Ueberschrift(inhalt, function()
        local k = R.Klasse()
        return "Gemessen wird mit" .. (k and (" (" .. k .. ")") or "")
    end)

    local function Eintraege()
        local liste = {{wert = 0, text = "Vorgabe"}}
        for _, z in ipairs(R.Zauberliste() or {}) do
            liste[#liste + 1] = z
        end
        return liste
    end

    -- ZWEI SPALTEN, zwei Reihen: eine Reihe kostet ZEILE + Abstand,
    -- und vier einzelne Reihen hätten die Seite gesprengt (gemessen
    -- gibt der Trockenlauf die Höhen aus).
    for i = 1, #R.ARTEN, 2 do
        local reihe = F.Spalten(inhalt, 2)
        for spalte = 1, 2 do
            local art = R.ARTEN[i + spalte - 1]
            if art then
                F.Liste(reihe[spalte], R.ARTNAME[art], Eintraege,
                    function()
                        -- 0 ist "Vorgabe". Die NULL steht nur in der
                        -- Liste, nie in der Datenbank -- dort heißt
                        -- "Vorgabe" ein fehlender Schlüssel.
                        return R.Wahl(art) or 0
                    end,
                    function(wert)
                        W.Ruf(R.WahlSetzen, art, wert)
                        F.Alles(inhalt)
                    end)
            end
        end
    end

    -------------------------------------------------
    F.Trenner(inhalt)
    -- KEIN BERICHTSBLOCK MEHR (0.89.1). Gemeldet mit Bild: "ich glaub
    -- das kann raus". Er war eine Diagnose mitten in den Einstellungen
    -- -- sieben abgeschnittene Zeilen, deutsch auch im englischen
    -- Fenster. Der ganze Bericht steht unter /sana reichweite.
end)

-------------------------------------------------
-- Schnittstelle
-------------------------------------------------

-- Eine Seite neu stellen; ohne Argument alle. Über F.Alles, nicht über
-- einen eigenen Weg: jeder Baustein trägt sein halter.Auffrischen(),
-- und F.Alles geht sie durch -- auch durch Spaltenfächer hindurch und
-- auch durch den Berichtsblock, der sich in eltern._sanaBausteine
-- angemeldet hat.
--
-- Eine Seite, die noch nie offen war, hat kein Rahmenobjekt. Dann gibt
-- es nichts zu stellen, und das ist kein Fehler -- ihr Inhalt liest
-- beim ersten Aufbau ohnehin frisch.
function M.Auffrischen(schluessel)
    if type(F) ~= "table" or type(F.Alles) ~= "function" then return 0 end

    local function Eine(k)
        local seiten = F.seiten
        local seite = type(seiten) == "table" and seiten[k] or nil
        if seite then
            if not seite.gebaut or not seite.inhalt then return 0 end
            return F.Alles(seite.inhalt)
        end
        -- Keine Seite dieses Namens -- dann ist es eine Lasche. Ihr
        -- Inhaltsrahmen liegt im Rollfach der Lasche, nicht in der
        -- Seite: wer die Seite auffrischte, traefe alle Laschen, und
        -- deren Berichtsblöcke fragen C_Secrets.
        if type(F.LascheInhalt) ~= "function" then return 0 end
        for _, l in ipairs(LASCHEN) do
            if l.schluessel == k then
                local inhalt = F.LascheInhalt(l.seite, k)
                return inhalt and F.Alles(inhalt) or 0
            end
        end
        return 0
    end

    if type(schluessel) == "string" then return Eine(schluessel) end

    local anzahl = 0
    for _, k in ipairs(SCHLUESSEL) do
        anzahl = anzahl + Eine(k)
    end
    for _, l in ipairs(LASCHEN) do
        anzahl = anzahl + Eine(l.schluessel)
    end
    return anzahl
end

-- Was fehlt, damit diese Seiten vollständig sind. Absichtlich nicht
-- "alles in Ordnung": der Bericht ist die Liste der Lücken, die noch
-- woanders zu schließen sind -- in den Modulen, in Kern/Speicher.lua
-- und in der TOC. Keine davon wird von dieser Datei angefasst.
function M.Bericht()
    local z = {}
    local function zeile(s) z[#z + 1] = s end

    local seiten = type(F) == "table" and F.seiten or nil
    if type(seiten) ~= "table" then
        zeile("Oberflaeche/Fenster.lua ist nicht geladen -- keine Seite")
        return z
    end

    for _, k in ipairs(SCHLUESSEL) do
        local seite = seiten[k]
        zeile("Seite \"" .. k .. "\": "
            .. (seite and "angemeldet" or "FEHLT")
            .. (seite and seite.gebaut and ", gebaut" or ", noch nicht gebaut"))
    end
    -- Und die Laschen. Gebaut sind sie erst, wenn ihre Seite einmal
    -- offen war -- darum wird nach dem Inhaltsrahmen gefragt und nicht
    -- nach der Anmeldung allein.
    for _, l in ipairs(LASCHEN) do
        local angemeldet = false
        if type(F.Laschenliste) == "function" then
            for _, e in ipairs(F.Laschenliste(l.seite)) do
                if e.schluessel == l.schluessel then angemeldet = true end
            end
        end
        local inhalt = (type(F.LascheInhalt) == "function")
            and F.LascheInhalt(l.seite, l.schluessel) or nil
        zeile("Lasche \"" .. l.schluessel .. "\" an Seite \"" .. l.seite
            .. "\": " .. (angemeldet and "angemeldet" or "FEHLT")
            .. (inhalt and ", gebaut" or ", noch nicht gebaut"))
    end

    local function Modul(name, pfad)
        local m = S.module[name]
        if type(m) ~= "table" then
            return pfad .. ": nicht geladen -- Seite zeigt nur einen Hinweis"
        end
        return pfad .. ": geladen | Einstellung() "
            .. (type(m.Einstellung) == "function" and "ja" or "FEHLT")
            .. " | Anwenden() "
            .. (type(m.Anwenden) == "function" and "ja" or "FEHLT")
            .. " | Bericht() "
            .. (type(m.Bericht) == "function" and "ja" or "FEHLT")
    end
    -- Das Ressourcenmodul steht weiter hier, obwohl es keine Seite
    -- und keine Lasche mehr hat: es bringt den Bericht mit, den
    -- /sana ressourcen zeigt, und ob der da ist, ist genau die Frage,
    -- die diese drei Zeilen stellen.
    zeile(Modul("ressourcen", "Module/Ressourcenbalken.lua"))
    zeile(Modul("aggro", "Module/Aggro.lua"))
    zeile(Modul("reichweite", "Module/Reichweite.lua"))

    local rahmen = M.Rahmen()
    local wieviele = (type(F.RahmenListe) == "function")
        and #F.RahmenListe() or 0
    zeile("gestellter Rahmen: " .. tostring(rahmen) .. " von "
        .. tostring(wieviele) .. " -- die Wahl steht in Fenster.lua,"
        .. " gilt für alle Rahmenseiten und wird nicht gespeichert")

    local Sp = S.kern.speicher
    local function JeRahmen(name)
        if type(Sp) ~= "table" or type(Sp.Rahmenteil) ~= "function" then
            return nil
        end
        local t = W.Ruf(Sp.Rahmenteil, rahmen, name)
        return type(t) == "table" and t or nil
    end

    -- "ressourcen" steht hier seit 0.53.0 NICHT mehr: den Abschnitt
    -- gibt es nicht, und eine Zeile, die ihn vermisst, wäre eine
    -- Fehlermeldung über etwas, das absichtlich fehlt.
    for _, name in ipairs({"aggro"}) do
        -- Der Name der Datenbank wird hier nicht ausgeschrieben:
        -- Pruefung/gerippe_dry.lua besteht darauf, dass der Addon-Name
        -- in keiner Zeichenkette außerhalb von Kern/Kennung.lua steht.
        -- Zu Recht -- ein Umbenennen soll nicht durch ein halbes
        -- Dutzend Zeichenketten jagen müssen.
        zeile("Abschnitt \"" .. name .. "\" je Rahmen: "
            .. (JeRahmen(name) and "vorhanden" or "FEHLT -- Vorgaben gehören"
                .. " nach Kern/Speicher.lua"))
        -- Und der ALTE, globale Abschnitt muss weg sein. Steht er noch
        -- da, hat die Wanderung in Kern/Speicher.lua nicht gelaufen --
        -- und dann liest irgendwo noch jemand die zweite Wahrheit.
        if Teil(name) ~= nil then
            zeile("  |cffff4040alter globaler Abschnitt \"" .. name
                .. "\" ist noch da|r -- die Wanderung fehlt")
        end
    end

    -- WOHIN DIE AUREN GEGANGEN SIND. Diese Zeile steht hier, damit
    -- /sana modulseiten die Frage beantwortet, statt sie offen zu
    -- lassen -- bis 0.19.0 standen hier vier Zeilen über eine Seite,
    -- die es nicht mehr gibt.
    local A2 = S.module.auren
    zeile("Auren: seit 0.20.0 Indikatoren im Designer"
        .. (type(A2) == "table" and type(A2.Eintraege) == "function"
            and "" or " |cffff4040-- Module/Auren.lua ist zu alt|r"))

    zeile("F.Zeilen: " .. (
        (type(F) == "table" and type(F.Zeilen) == "function")
        and "vorhanden -- der Berichtsblock kommt aus Fenster.lua"
        or "|cffff4040fehlt|r -- ohne ihn baut keine Berichtsseite"))

    local K = S.rahmen.knopf
    zeile("K.AlleAuffrischen: " .. (
        (type(K) == "table" and type(K.AlleAuffrischen) == "function")
        and "ja" or "FEHLT -- Aggroaenderungen wirken erst beim naechsten"
            .. " Ereignis"))

    return z
end

-------------------------------------------------
-- Seite "bufftracker" (0.96.0)
--
-- GLOBAL wie die Reichweite und darum ohne Rahmenauswahl: der
-- Bufftracker ist ein eigenes Fenster und gehört zu keinem Unitframe.
--
-- ZWEI LISTEN STATT EINER REIHE VON HAKEN. Woraus man wählt, sind die
-- GELERNTEN Dauerbuffs, und die werden mit der Zeit mehr -- eine Seite
-- baut ihre Bausteine aber einmal. Eine Liste fragt ihre Einträge bei
-- jedem Öffnen (F.Liste, eintraegeFn), also: eine zum Hinzufügen, eine
-- zum Entfernen, und darunter als Zeilen, was gerade überwacht wird.
--
-- DIE SEITE SCHREIBT NICHTS SELBST: sie ruft B.Umschalten und
-- B.Waehlen, und das Modul frischt sein Fenster auf.
-------------------------------------------------
-- Seit 0.119.0 eine Lasche der Seite "Allgemein" (Oberflaeche/Fenster).
F.Lasche("allgemein", "bufftracker", "Bufftracker",
    function(inhalt)
    local B = S.module.bufftracker
    if type(B) ~= "table" then
        Fehlt(inhalt, "Module/Bufftracker.lua")
        return
    end

    F.Ueberschrift(inhalt, "Fehlende Buffs")

    F.Haken(inhalt, "Bufftracker anzeigen",
        function() return B.An() end,
        function(wert)
            W.Ruf(B.Umschalten, wert and true or false)
            F.Alles(inhalt)
        end)

    F.Regler(inhalt, "Größe von Schrift und Symbolen",
        B.GROESSE_MIN, B.GROESSE_MAX, B.GROESSE_SCHRITT,
        function() return B.Groesse() end,
        function(wert) W.Ruf(B.GroesseStellen, wert) end)

    -- "" steht für "nichts gewählt" und nur in der Liste, nie im
    -- Profil: B.Waehlen weist einen leeren Namen ab.
    local KEINER = ""
    local function Gewaehlt()
        local menge = {}
        for _, name in ipairs(B.Gewaehlt()) do menge[name] = true end
        return menge
    end

    -- Beide Listen NEBENEINANDER (0.99.0): darunter braucht die
    -- Bedingung ihren Platz, und die Seite hat nur 440 Einheiten.
    local wahl = F.Spalten(inhalt, 2)
    F.Liste(wahl[1], "Buff überwachen",
        function()
            local liste = {{wert = KEINER, text = "Auswählen"}}
            local drin = Gewaehlt()
            for _, name in ipairs(B.Bekannt()) do
                if not drin[name] then
                    liste[#liste + 1] = {wert = name, text = name}
                end
            end
            return liste
        end,
        function() return KEINER end,
        function(wert)
            if wert == KEINER then return end
            W.Ruf(B.Waehlen, wert, true)
            F.Alles(inhalt)
        end)

    F.Liste(wahl[2], "Buff nicht mehr überwachen",
        function()
            local liste = {{wert = KEINER, text = "Auswählen"}}
            for _, name in ipairs(B.Gewaehlt()) do
                liste[#liste + 1] = {wert = name, text = name}
            end
            return liste
        end,
        function() return KEINER end,
        function(wert)
            if wert == KEINER then return end
            W.Ruf(B.Waehlen, wert, false)
            F.Alles(inhalt)
        end)

    -- FÜR WEN (0.99.0). Links der Buff, um den es geht -- das merkt
    -- sich die SEITE, nicht das Profil: es ist eine Auswahl zum
    -- Bearbeiten, keine Einstellung. Rechts schaltet ein Eintrag eine
    -- Rolle oder Klasse an oder aus; was an ist, trägt ein Häkchen.
    F.Ueberschrift(inhalt, "Nur für bestimmte Rollen oder Klassen")
    local fuerBuff = KEINER
    local function Bearbeitet()
        if fuerBuff ~= KEINER and Gewaehlt()[fuerBuff] then return fuerBuff end
        return KEINER
    end
    local ROLLENNAME = {TANK = "Tank", HEALER = "Heiler", DAMAGER = "Schaden"}
    local MARKE = "|cff40ff40+|r "
    local GESETZT = "gesetzt"
    -- "Nur ich selbst" (0.163.0): für Buffs, die nur auf den eigenen
    -- Charakter gehen (Inneres Feuer). Steht in derselben Liste wie
    -- Rollen und Klassen, als erster Eintrag nach "Alle".
    local SELBST, SELBST_TEXT = "selbst", "Nur ich selbst"
    -- Für wen ein Buff gilt, in Worten: "Tank, Krieger" oder "".
    local function Wortlaut(buff)
        local klassen, rollen = B.Fuer(buff)
        local teile = {}
        if B.NurSelbst(buff) then teile[#teile + 1] = L.T(SELBST_TEXT) end
        for _, r in ipairs(rollen) do teile[#teile + 1] = L.T(ROLLENNAME[r] or r) end
        for _, k in ipairs(klassen) do teile[#teile + 1] = B.KlassenName(k) end
        return table.concat(teile, ", ")
    end
    local bedingung = F.Spalten(inhalt, 2)
    F.Liste(bedingung[1], "Buff",
        function()
            local liste = {{wert = KEINER, text = "Auswählen"}}
            for _, name in ipairs(B.Gewaehlt()) do
                liste[#liste + 1] = {wert = name, text = name}
            end
            return liste
        end,
        function() return Bearbeitet() end,
        function(wert)
            fuerBuff = wert
            F.Alles(inhalt)
        end)
    F.Liste(bedingung[2], "Rolle oder Klasse an/aus",
        function()
            local buff = Bearbeitet()
            if buff == KEINER then return {{wert = KEINER, text = "Auswählen"}} end
            local klassen, rollen = B.Fuer(buff)
            -- DER ERSTE EINTRAG HEISST "ALLE" (0.99.2), nicht
            -- "Auswählen": ohne Auswahl gilt der Buff für alle, und
            -- genau das soll dort stehen. Ihn zu wählen, räumt die
            -- Bedingung. Ist eine gesetzt, zeigt die Liste sie als
            -- gesperrten Eintrag -- nur zum Lesen.
            local selbst = B.NurSelbst(buff)
            local frei = #klassen + #rollen == 0 and not selbst
            local liste = {{wert = KEINER, text = (frei and MARKE or "") .. L.T("Alle")}}
            if not frei then
                liste[#liste + 1] = {wert = GESETZT, text = Wortlaut(buff), aus = true}
            end
            liste[#liste + 1] = {wert = SELBST,
                text = (selbst and MARKE or "") .. L.T(SELBST_TEXT)}
            local an = {}
            for _, r in ipairs(rollen) do an["rolle:" .. r] = true end
            for _, k in ipairs(klassen) do an["klasse:" .. k] = true end
            for _, r in ipairs(B.ROLLEN) do
                local w = "rolle:" .. r
                liste[#liste + 1] = {wert = w,
                    text = (an[w] and MARKE or "") .. L.T(ROLLENNAME[r] or r)}
            end
            for _, k in ipairs(B.Klassen()) do
                local w = "klasse:" .. k
                liste[#liste + 1] = {wert = w,
                    text = (an[w] and MARKE or "") .. B.KlassenName(k)}
            end
            return liste
        end,
        function()
            local buff = Bearbeitet()
            if buff == KEINER then return KEINER end
            local klassen, rollen = B.Fuer(buff)
            return (#klassen + #rollen > 0 or B.NurSelbst(buff)) and GESETZT or KEINER
        end,
        function(wert)
            local buff = Bearbeitet()
            if buff == KEINER or wert == GESETZT then return end
            if wert == KEINER then
                W.Ruf(B.FuerLeeren, buff)
            elseif wert == SELBST then
                W.Ruf(B.SelbstStellen, buff)
            else
                local art, was = string.match(wert, "^(%a+):(.+)$")
                W.Ruf(B.FuerStellen, buff, art, was)
            end
            F.Alles(inhalt)
        end)

    -- "(dieser Charakter)", seit 0.107.0: die Liste und ihre
    -- Bedingungen gehören dem Charakter, nicht dem Profil -- und das
    -- soll dort stehen, wo man sie liest.
    F.Ueberschrift(inhalt, "Überwacht (dieser Charakter)")
    F.Zeilen(inhalt, 6, function()
        local liste = B.Gewaehlt()
        if #liste == 0 then return {"--"} end
        local zeilen = {}
        for _, name in ipairs(liste) do
            local wort = Wortlaut(name)
            zeilen[#zeilen + 1] = name .. ": " .. (wort ~= "" and wort or L.T("alle"))
        end
        return zeilen
    end, "bufftracker")

    F.Hinweis(inhalt, "Dauerbuffs werden außerhalb des Kampfes von selbst"
        .. " gelernt und stehen erst danach in der Liste."
        .. " Das Fenster lässt sich mit der Maus verschieben."
        .. " Ein Klick auf das Symbol gibt den Buff dem Nächsten, dem er fehlt."
        .. " Ohne gewählte Rolle oder Klasse gilt ein Buff für alle.")
end)

-------------------------------------------------
-- Die Lasche "Aktionsliste" (0.154.0)
--
-- Vier Bausteine für Module/Aktionsliste.lua. Die Lasche schreibt
-- nichts selbst; sie ruft das Modul.
-------------------------------------------------
F.Lasche("allgemein", "aktionen", "Aktionsliste",
    function(inhalt)
    local A = S.module.aktionen
    if type(A) ~= "table" then
        Fehlt(inhalt, "Module/Aktionsliste.lua")
        return
    end

    F.Ueberschrift(inhalt, "Eigene Zauber mitlesen")

    F.Haken(inhalt, "Aktionsliste anzeigen",
        function() return A.An() end,
        function(wert)
            W.Ruf(A.Umschalten, wert and true or false)
            F.Alles(inhalt)
        end)

    F.Regler(inhalt, "Zeilen der Aktionsliste",
        A.ZEILEN_MIN, A.ZEILEN_MAX, 1,
        function() return A.Zeilen() end,
        function(wert) W.Ruf(A.ZeilenStellen, wert) end)

    F.Regler(inhalt, "Größe der Aktionsliste",
        A.GROESSE_MIN, A.GROESSE_MAX, A.GROESSE_SCHRITT,
        function() return A.Groesse() end,
        function(wert) W.Ruf(A.GroesseStellen, wert) end)

    F.Knopf(inhalt, "Aktionsliste leeren",
        function() W.Ruf(A.Leeren) end)

    F.Hinweis(inhalt, "Die Liste zeigt jeden eigenen Zauber mit Uhrzeit,"
        .. " Ziel und Ausgang: läuft, Erfolg, Fehlschlag oder Abbruch."
        .. " Das Neueste steht oben. Heilmengen zeigt sie nicht:"
        .. " das Kampflog ist auf diesem Client für Addons gesperrt."
        .. " Das Fenster lässt sich mit der Maus verschieben und am Griff"
        .. " rechts unten in Breite und Höhe ziehen.")
end)

-------------------------------------------------
-- Die Seite "Gruppenbegleiter" (0.111.0)
--
-- Verlangt: "ein eigenes Begleiterfenster ... einschaltbar für 5er und
-- Raid". EINE EIGENE SEITE und kein Abschnitt auf "Gruppe": die ist mit
-- dem Ziel des Mitglieds bis an ihre Höhe gefüllt, und sieben
-- Bausteine mehr ragten unten heraus (voll_dry misst es).
--
-- DIE SEITE SCHREIBT NICHTS SELBST: sie ruft Bg.Stellen, und
-- Rahmen/Gruppenbegleiter baut sein Fenster neu.
-------------------------------------------------
-- Seit 0.119.0 eine Lasche der Seite "Allgemein" (Oberflaeche/Fenster).
F.Lasche("allgemein", "gruppenbegleiter", "Begleiter",
    function(inhalt)
    local Bg = S.rahmen and S.rahmen.gruppenbegleiter
    if not (type(Bg) == "table" and type(Bg.Stellen) == "function") then
        Fehlt(inhalt, "Rahmen/Gruppenbegleiter.lua")
        return
    end

    F.Ueberschrift(inhalt, "Begleiter der Gruppe")

    local b1 = F.Spalten(inhalt, 3)
    F.Haken(b1[3], "Titel der Begleiter als Reiter",
        function() return Bg.Einstellung()["titel"] == true end,
        function(wert) Bg.Stellen("titel", wert and true or false) end)
    F.Haken(b1[1], "Begleiter in eigenem Fenster zeigen",
        function() return Bg.An() end,
        function(wert) Bg.Stellen("an", wert and true or false) end)
    F.Haken(b1[2], "Begleiter senkrecht anordnen",
        function() return Bg.Einstellung()["senkrecht"] and true or false end,
        function(wert) Bg.Stellen("senkrecht", wert and true or false) end)

    local b2 = F.Spalten(inhalt, 3)
    F.Haken(b2[3], "Begleiter allein",
        function() return Bg.Einstellung()["allein"] == true end,
        function(wert) Bg.Stellen("allein", wert and true or false) end)
    F.Haken(b2[1], "Begleiter in der 5er-Gruppe",
        function() return Bg.Einstellung()["inGruppe"] ~= false end,
        function(wert) Bg.Stellen("inGruppe", wert and true or false) end)
    F.Haken(b2[2], "Begleiter im Schlachtzug",
        function() return Bg.Einstellung()["imRaid"] ~= false end,
        function(wert) Bg.Stellen("imRaid", wert and true or false) end)

    local b3 = F.Spalten(inhalt, 3)
    F.Regler(b3[1], "Begleiter je Reihe", 1, 40, 1,
        function() return Bg.Einstellung()["jeBlock"] or 5 end,
        function(w) Bg.Stellen("jeBlock", w) end)
    F.Regler(b3[2], "Abstand der Begleiter", 0, 60, 1,
        function() return Bg.Einstellung()["abstandX"] or 3 end,
        function(w) Bg.Stellen("abstandX", w) Bg.Stellen("abstandY", w) end)

    F.Hinweis(inhalt, "Das Fenster lässt sich wie die Gruppe verschieben."
        .. " Aussehen, Maße, Indikatoren und Klickbelegung stehen unter"
        .. " dem Unitframe \""
        .. (F.RAHMEN_NAME["gruppenbegleiter"] or "gruppenbegleiter")
        .. "\"; die Klickbelegung erbt zunächst von der Gruppe. Wer im"
        .. " Kampf einen Begleiter ruft, rückt danach auf.")
end)

-------------------------------------------------
-- Die Seite "Tanks" (0.118.0)
--
-- Verlangt: "für Tanks wäre ein eigenes Fenster gut, in dem alle
-- Spieler mit der Tankrolle nochmal extra geführt werden (optional
-- aktivierbar)". Aufbau wie die Seite der Gruppenbegleiter; die Seite
-- schreibt nichts selbst, sie ruft Tk.Stellen.
-------------------------------------------------
-- Seit 0.119.0 eine Lasche der Seite "Allgemein" (Oberflaeche/Fenster).
F.Lasche("allgemein", "gruppentanks", "Tanks",
    function(inhalt)
    local Tk = S.rahmen and S.rahmen.gruppentanks
    if not (type(Tk) == "table" and type(Tk.Stellen) == "function") then
        Fehlt(inhalt, "Rahmen/Gruppentanks.lua")
        return
    end

    F.Ueberschrift(inhalt, "Tanks der Gruppe")

    local b1 = F.Spalten(inhalt, 3)
    F.Haken(b1[3], "Titel der Tanks als Reiter",
        function() return Tk.Einstellung()["titel"] == true end,
        function(wert) Tk.Stellen("titel", wert and true or false) end)
    F.Haken(b1[1], "Tanks in eigenem Fenster zeigen",
        function() return Tk.An() end,
        function(wert) Tk.Stellen("an", wert and true or false) end)
    F.Haken(b1[2], "Tanks senkrecht anordnen",
        function() return Tk.Einstellung()["senkrecht"] ~= false end,
        function(wert) Tk.Stellen("senkrecht", wert and true or false) end)

    local b2 = F.Spalten(inhalt, 3)
    F.Haken(b2[3], "Tanks allein",
        function() return Tk.Einstellung()["allein"] == true end,
        function(wert) Tk.Stellen("allein", wert and true or false) end)
    F.Haken(b2[1], "Tanks im Schlachtzug",
        function() return Tk.Einstellung()["imRaid"] ~= false end,
        function(wert) Tk.Stellen("imRaid", wert and true or false) end)
    F.Haken(b2[2], "Tank in der 5er-Gruppe",
        function() return Tk.Einstellung()["inGruppe"] == true end,
        function(wert) Tk.Stellen("inGruppe", wert and true or false) end)

    local b3 = F.Spalten(inhalt, 3)
    F.Regler(b3[1], "Tanks je Reihe", 1, 40, 1,
        function() return Tk.Einstellung()["jeBlock"] or 5 end,
        function(w) Tk.Stellen("jeBlock", w) end)
    F.Regler(b3[2], "Abstand der Tanks", 0, 60, 1,
        function() return Tk.Einstellung()["abstandX"] or 3 end,
        function(w) Tk.Stellen("abstandX", w) Tk.Stellen("abstandY", w) end)

    F.Hinweis(inhalt, "Als Tank gilt, wer die Rolle Tank hat oder im"
        .. " Schlachtzug als Haupttank eingeteilt ist. Das Fenster lässt"
        .. " sich wie die Gruppe verschieben. Aussehen, Indikatoren und"
        .. " Klickbelegung erbt es zunächst von der Gruppe; lösen lässt"
        .. " sich das auf der Seite \"Vererbung\". Ein Rollenwechsel im"
        .. " Kampf gilt nach dem Kampf.")
end)

-------------------------------------------------
-- EIGENE FENSTER (0.130.0), Lasche der Seite "Allgemein"
--
-- Verlangt: "ich moechte gern selber Fenster erzeugen koennen". Die
-- Lasche schreibt nichts selbst, sie ruft Rahmen/Eigen.lua.
--
-- EINE LASCHE FUER ALLE FENSTER, mit einer Auswahl oben: beliebig viele
-- Fenster lassen sich nicht als beliebig viele Laschen fuehren.
--
-- WAS HIER NICHT STEHT: Groesse, Indikatoren und Aussehen. Die gehoeren
-- dem Template des Fensters, und das steht im Designer unter seinem
-- Namen -- wie bei jedem anderen Unitframe.
-------------------------------------------------
M.EIGEN_WER = {alle = "Alle Mitglieder", tanks = "Nur Tanks",
    heiler = "Nur Heiler", schaden = "Nur Schadensklassen"}
M.EIGEN_WIE = {gruppe = "Kopie der Gruppe", leer = "Nur der Name"}

F.Lasche("allgemein", "eigen", "Eigene Fenster",
    function(inhalt)
    local Eg = S.rahmen and S.rahmen.eigen
    if not (type(Eg) == "table" and type(Eg.Neu) == "function") then
        Fehlt(inhalt, "Rahmen/Eigen.lua")
        return
    end
    local kopf = "|cff66ccff" .. S.NAME .. "|r "
    -- Welches Fenster die Lasche gerade stellt, und was im Feld fuer
    -- ein neues steht. Beides gehoert der Lasche, nicht der Datenbank.
    local wahl, neuName, neuWie = nil, "", "gruppe"
    M.eigen = {
        Wahl = function() return wahl end,
        Waehlen = function(k) wahl = k F.Alles(inhalt) end,
    }
    local function Jetzt()
        local e = wahl and Eg.Finden(wahl) or nil
        if not e then
            e = Eg.Liste()[1]
            wahl = e and e["kennung"] or nil
        end
        return e
    end
    local function Keines() return Jetzt() == nil end
    local function Lesen(schluessel, ersatz)
        local e = Jetzt()
        local w = e and e[schluessel]
        if w == nil then return ersatz end
        return w
    end
    local function Stellen(schluessel, wert)
        if not wahl then return end
        local ok, grund = Eg.Stellen(wahl, schluessel, wert)
        if not ok and type(grund) == "string" then print(kopf .. grund) end
        F.Alles(inhalt)
    end

    F.Ueberschrift(inhalt, "Neues Fenster")
    local n = F.Spalten(inhalt, 3)
    F.Feld(n[1], "Name für ein neues Fenster",
        function() return neuName end,
        function(wert) neuName = type(wert) == "string" and wert or "" end)
    F.Liste(n[2], "Anfangen mit",
        function()
            return {{wert = "gruppe", text = M.EIGEN_WIE.gruppe},
                    {wert = "leer", text = M.EIGEN_WIE.leer}}
        end,
        function() return neuWie end,
        function(wert) if M.EIGEN_WIE[wert] then neuWie = wert end end)
    F.Knopf(n[3], "Fenster anlegen", function()
        local k, grund = Eg.Neu(neuName, neuWie)
        if not k then
            print(kopf .. tostring(grund))
            return
        end
        wahl, neuName = k, ""
        F.Alles(inhalt)
    end)

    -- DIE BIBLIOTHEK (0.136.0): eigene Fenster aus den anderen Profilen
    -- dieses Kontos, zum Holen als Kopie.
    local holWahl = nil
    local function Vorrat() return Eg.Bibliothek() end
    local function HolJetzt()
        local liste = Vorrat()
        for _, b in ipairs(liste) do
            if b.wert == holWahl then return b end
        end
        holWahl = liste[1] and liste[1].wert or nil
        return liste[1]
    end
    local h = F.Spalten(inhalt, 3)
    local holListe = F.Liste(h[1], "Aus einem anderen Profil",
        function()
            local liste = {}
            for _, b in ipairs(Vorrat()) do
                liste[#liste + 1] = {wert = b.wert,
                    text = b.name .. " (" .. b.profil .. ")"}
            end
            return liste
        end,
        function() local b = HolJetzt() return b and b.wert or nil end,
        function(wert) holWahl = wert F.Alles(inhalt) end)
    local holKnopf = F.Knopf(h[3], "Fenster holen", function()
        local b = HolJetzt()
        if not b then return end
        local k, grund = Eg.Holen(b.profil, b.kennung)
        if not k then
            print(kopf .. tostring(grund))
            return
        end
        wahl = k
        F.Alles(inhalt)
    end)
    local function NichtsZuHolen() return HolJetzt() == nil end
    F.Sperren(holListe, NichtsZuHolen)
    F.Sperren(holKnopf, NichtsZuHolen)

    F.Ueberschrift(inhalt, "Vorhandene Fenster")
    local a = F.Spalten(inhalt, 3)
    F.Liste(a[1], "Fenster",
        function()
            local liste = {}
            for _, e in ipairs(Eg.Liste()) do
                liste[#liste + 1] = {wert = e["kennung"],
                    text = tostring(e["name"])}
            end
            return liste
        end,
        function() local e = Jetzt() return e and e["kennung"] or nil end,
        function(wert) wahl = wert F.Alles(inhalt) end)
    local nameFeld = F.Feld(a[2], "Name des Fensters",
        function() return Lesen("name", "") end,
        function(wert) Stellen("name", wert) end)
    local weg = F.Knopf(a[3], "Fenster löschen", function()
        if not wahl then return end
        local ok, grund = Eg.Loeschen(wahl)
        if not ok then print(kopf .. tostring(grund)) end
        wahl = nil
        F.Alles(inhalt)
    end)

    local b = F.Spalten(inhalt, 3)
    local reiter = F.Haken(b[3], "Titel als Reiter",
        function() return Lesen("titel", false) == true end,
        function(wert) Stellen("titel", wert and true or false) end)
    local an = F.Haken(b[1], "Fenster zeigen",
        function() return Lesen("an", false) == true end,
        function(wert) Stellen("an", wert and true or false) end)
    local wer = F.Liste(b[2], "Wer darin steht",
        function()
            local liste = {}
            for _, w in ipairs(Eg.WER) do
                liste[#liste + 1] = {wert = w, text = M.EIGEN_WER[w]}
            end
            return liste
        end,
        function() return Lesen("wer", "alle") end,
        function(wert) Stellen("wer", wert) end)
    -- Darunter, in der mittleren Spalte (0.145.0). Leer heisst alle.
    local gruppen = F.Feld(b[2], "Schlachtzugsgruppen (leer = alle)",
        function() return Lesen("gruppen", "") end,
        function(wert) Stellen("gruppen", wert); F.Alles(inhalt) end)

    local c = F.Spalten(inhalt, 3)
    local raid = F.Haken(c[1], "Fenster im Schlachtzug",
        function() return Lesen("imRaid", true) ~= false end,
        function(wert) Stellen("imRaid", wert and true or false) end)
    local gruppe = F.Haken(c[2], "Fenster in der 5er-Gruppe",
        function() return Lesen("inGruppe", true) ~= false end,
        function(wert) Stellen("inGruppe", wert and true or false) end)
    local allein = F.Haken(c[3], "Fenster auch allein",
        function() return Lesen("allein", true) ~= false end,
        function(wert) Stellen("allein", wert and true or false) end)

    local d = F.Spalten(inhalt, 3)
    local senk = F.Haken(d[3], "Mitglieder senkrecht anordnen",
        function() return Lesen("senkrecht", true) ~= false end,
        function(wert) Stellen("senkrecht", wert and true or false) end)
    -- Darunter, in derselben Spalte (0.144.0).
    local rollen = F.Haken(d[3], "Nach Rollen sortieren",
        function() return Lesen("rollen", false) == true end,
        function(wert) Stellen("rollen", wert and true or false) end)
    local je = F.Regler(d[1], "Mitglieder je Reihe", 1, 40, 1,
        function() return Lesen("jeBlock", 5) end,
        function(w) Stellen("jeBlock", w) end)
    local ab = F.Regler(d[2], "Abstand der Mitglieder", 0, 60, 1,
        function() return Lesen("abstandX", 3) end,
        function(w)
            if not wahl then return end
            Eg.Stellen(wahl, "abstandX", w)
            Eg.Stellen(wahl, "abstandY", w)
        end)
    -- OHNE FENSTER NICHTS ZU STELLEN: sichtbar, aber gesperrt.
    for _, halter in ipairs({nameFeld, weg, an, wer, raid, gruppe, allein,
        senk, je, ab, reiter, rollen, gruppen}) do
        F.Sperren(halter, Keines)
    end

    F.Hinweis(inhalt, "Größe, Indikatoren und Aussehen eines Fensters"
        .. " stehen im Designer: dort erscheint es unter seinem Namen in"
        .. " der Liste \"Template\". Verschieben lässt es sich im"
        .. " Bearbeitungsmodus. Die Klickbelegung ist die der Gruppe."
        .. " Allein zeigt ein Fenster nur dich selbst -- die Vorschau der"
        .. " Gruppe füllt es zum Einrichten.")
end)

-------------------------------------------------
-- Die Seite "Schlachtzug" (0.112.0)
--
-- Verlangt: "Titelleisten für die Gruppen in einem Raid". EINE EIGENE
-- SEITE: "Gruppe" ist voll (voll_dry misst es), und hierher gehört
-- alles, was nur den Schlachtzug angeht.
-------------------------------------------------
-- Seit 0.119.0 eine Lasche der Seite "Allgemein" (Oberflaeche/Fenster).
F.Lasche("allgemein", "schlachtzug", "Schlachtzug",
    function(inhalt)
    local G = S.rahmen and S.rahmen.gruppe
    if not (type(G) == "table" and type(G.TitelStellen) == "function") then
        Fehlt(inhalt, "Rahmen/Gruppe.lua")
        return
    end

    F.Ueberschrift(inhalt, "Gruppen des Schlachtzugs")

    F.Haken(inhalt, "Titelleisten \"Gruppe 1\", \"Gruppe 2\" ... zeigen",
        function() return G.TitelAn() end,
        function(wert) G.TitelStellen(wert and true or false) end)

    F.Hinweis(inhalt, "Mit Titelleisten stehen die Mitglieder nach ihrer"
        .. " Schlachtzugsgruppe: jede Gruppe ist ein Block mit ihrem Titel"
        .. " darüber, leere Gruppen fallen weg. \"Unitframes je Block\""
        .. " gilt dann nicht. \"Senkrecht anordnen\" auf der Lasche Gruppe"
        .. " stellt die Gruppen als Spalten nebeneinander, sonst als Zeilen"
        .. " untereinander. Umgeordnet wird nur außerhalb des Kampfes."
        .. " Die Gruppenvorschau zeigt die Titel ab sechs Plätzen.")

    -- EIGENE UNITFRAMES JE GRUPPENGROESSE (0.113.0).
    if type(G.StufeSchalten) ~= "function" then return end
    F.Trenner(inhalt)
    F.Ueberschrift(inhalt, "Eigene Unitframes je Gruppengröße")
    local st = F.Spalten(inhalt, 3)
    for i, n in ipairs({10, 25, 40}) do
        F.Haken(st[i], "Eigenes Profil bis " .. n,
            function() return G.StufeEigen(n) end,
            function(wert) G.StufeSchalten(n, wert and true or false) end)
    end
    F.Hinweis(inhalt, "Ein Profil trägt das Aussehen der Unitframes"
        .. " (Maße, Indikatoren) und ihr Raster (je Block, Richtung,"
        .. " Abstände). Es beginnt als Kopie dessen, was für diese Größe"
        .. " bisher galt. Zum Bearbeiten im Designer in der Liste"
        .. " \"Template\" den Eintrag \"Gruppe (bis 25)\" wählen; die"
        .. " Lasche Gruppe stellt dann das Raster dieses Profils."
        .. " Ohne eigenes Profil gilt das der nächstkleineren"
        .. " Größe. Ein abgewählter Haken schaltet das Profil ab, löscht"
        .. " es aber nicht. Gewechselt wird nur außerhalb des Kampfes.")
end)

-------------------------------------------------
-- EINSTELLUNGEN (0.117.1)
--
-- Verlangt: "einen Navigationspunkt Einstellungen unten bei Profile
-- zusaetzlich anlegen und die Hilfefunktion abschaltbar machen und
-- evtl. noch ein paar Themes". Hier steht, was dem FENSTER gilt und
-- nicht einem Unitframe -- kontoweit, wie die Sprache.
--
-- Der Schluessel ist "optionen": "einstellungen" heisst schon eine
-- Lasche der Seite "Profile". Die Zeile steht unten in der Leiste
-- (F.UNTEN), ueber "Profile".
-------------------------------------------------
F.Seite("optionen", "Einstellungen",
    "Was dem Fenster selbst gilt: Sprache, Hilfe und Farben.",
    function(inhalt)
    local St = S.oberflaeche.stil

    -------------------------------------------------
    -- DIE SPRACHE (0.83.0). Verlangt: "die Sprache soll automatisch
    -- über den Client oder manuell über den Profilbereich umgestellt
    -- werden".
    --
    -- DIE UEBERSCHRIFT STEHT IN BEIDEN SPRACHEN DA und wird nicht
    -- uebersetzt: wer das Fenster in der falschen Sprache vor sich
    -- hat, muss diese Zeile finden koennen. Ebenso "Deutsch" und
    -- "English" -- jede Sprache heisst in der Liste, wie sie sich
    -- selbst nennt.
    --
    -- DIE WAHL GILT FUERS KONTO (SanaProfile.sprache), nicht fuers
    -- Profil. Sie stand bis 0.153 auf der Seite "Profile"; gemeldet:
    -- "die Sprachauswahl gehört ja eher in die Einstellungen als zu
    -- Profile". GANZ OBEN auf dieser Seite: wer das Fenster in der
    -- falschen Sprache vor sich hat, findet sie als Erstes. Sie wirkt
    -- SOFORT (0.140.0, L.Wechseln).
    -------------------------------------------------
    do
        local Lg = S.kern.sprache
        if type(Lg) == "table" and type(Lg.Wahl) == "function" then
            F.Ueberschrift(inhalt, "Sprache / Language")
            local sp = F.Spalten(inhalt, 2)
            F.Liste(sp[1], "Sprache",
                function()
                    -- Jede Sprache, wie sie SICH nennt (L.EIGENNAME).
                    local liste = {{wert = Lg.AUTO,
                        text = "Automatisch (Client)"}}
                    for _, s in ipairs(Lg.SPRACHEN or {Lg.DE, Lg.EN}) do
                        liste[#liste + 1] = {wert = s,
                            text = (Lg.EIGENNAME and Lg.EIGENNAME[s]) or s}
                    end
                    return liste
                end,
                function() return Lg.Wahl() end,
                function(wert)
                    -- SOFORT (0.140.0): L.Wechseln legt fest und ruft
                    -- die Hoerer, darunter F.SpracheGewechselt.
                    if type(Lg.Wechseln) == "function" then
                        Lg.Wechseln(wert)
                    else
                        Lg.Setzen(wert)
                    end
                    F.Alles(inhalt)
                end)
            F.Hinweis(sp[2],
                "Folgt dem Client: Deutsch, Französisch, Spanisch oder"
                .. " Russisch im jeweiligen Client, sonst Englisch.")
            F.Trenner(inhalt)
        end
    end

    F.Ueberschrift(inhalt, "Hilfe")
    F.Haken(inhalt, "Info-Symbole zeigen",
        function() return F.HilfeAn() end,
        function(wert) F.HilfeSetzen(wert and true or false) end)

    -- Der Hinweis auf eine neuere Version (0.120.0, Module/Update).
    local Up = S.module and S.module.update
    if type(Up) == "table" and type(Up.Setzen) == "function" then
        F.Ueberschrift(inhalt, "Neue Version")
        F.Haken(inhalt, "Auf neuere Version hinweisen",
            function() return Up.An() end,
            function(wert) Up.Setzen(wert and true or false) end)
        F.Hinweis(inhalt, function()
            local v = Up.Bekannt()
            -- Deutsch zusammengesetzt; übersetzt wird beim Zeigen, als
            -- Muster (Werkzeug-sprache.py).
            if v then
                return "|cffffd100Version " .. v .. " ist verfügbar"
                    .. " (installiert: " .. Up.Eigene() .. ").|r"
            end
            return "Installiert: " .. Up.Eigene() .. ". Von einer neueren"
                .. " Version ist bisher nichts bekannt."
        end)
    end

    -- Das Fenster "Was ist neu" (0.138.0, Oberflaeche/Willkommen).
    local Ng = S.kern.neuigkeiten
    local Wk = S.oberflaeche and S.oberflaeche.willkommen
    if type(Ng) == "table" and type(Wk) == "table" then
        local n = F.Spalten(inhalt, 2)
        F.Haken(n[1], "Nach einem Update zeigen, was neu ist",
            function() return Ng.An() end,
            function(wert) Ng.Setzen(wert and true or false) end)
        F.Knopf(n[2], "Was ist neu", function() Wk.NeuZeigen() end)
    end

    F.Ueberschrift(inhalt, "Aussehen")
    local b = F.Spalten(inhalt, 2)
    F.Liste(b[1], "Farbthema",
        function()
            local liste = {}
            for i, t in ipairs(St.THEMEN) do
                liste[i] = {wert = t.name, text = t.titel}
            end
            return liste
        end,
        function() return St.ThemaName() end,
        function(wert)
            -- SOFORT (0.117.2): wählen, anwenden, alles umfärben.
            St.ThemaWechseln(wert)
            F.Alles(inhalt)
        end)
    -- 0.126.0: die Farben der Debuff-Arten fuer Farbfehlsichtige.
    F.Haken(b[2], "Farbenblind-Palette",
        function()
            local D = S.module and S.module.dispelbilder
            return type(D) == "table" and D.Farbenblind() or false
        end,
        function(an)
            local D = S.module and S.module.dispelbilder
            if type(D) == "table" then D.FarbenblindSetzen(an) end
        end)
    F.Hinweis(inhalt, "Ein Farbthema ändert die Farben dieses Fensters,"
        .. " nicht die der Unitframes.")
end)

-------------------------------------------------
-- ERSTE SCHRITTE (0.120.0)
--
-- Die Info-Symbole sagen, was EIN Bedienelement tut. Was sie nicht
-- leisten: Abläufe -- "wie bekomme ich farbige HoT-Marken" geht über
-- drei Laschen. Dafür diese Seite: 21 typische Aufgaben in sechs
-- Laschen, jede als Überschrift und ein Absatz.
--
-- NUR TEXT, keine Bedienelemente: nichts hier schreibt etwas. Die
-- Namen in Anführungszeichen sind die Beschriftungen, wie sie im
-- Fenster stehen -- Pruefung/start_dry.lua hält nach, dass es jede
-- davon noch gibt.
--
-- Unten in der Leiste (F.UNTEN), über "Einstellungen".
-------------------------------------------------
F.UNTEN["start"] = true
F.Seite("start", "Erste Schritte",
    "Typische Aufgaben, Schritt für Schritt.",
    function(inhalt)
    F.Laschenseite(inhalt, "start")
end)

-- EINE AUFGABE IST EINE TABELLENZEILE (0.133.0): links der Titel, in
-- der Mitte der Text, rechts der Knopf "Dorthin" (0.126.0), der die
-- Seite öffnet, von der der Text spricht. Aus der Recherche zu
-- Einführungen: der Nutzer soll die Sache TUN können, nicht nur davon
-- lesen. Jede zweite Zeile ist hinterlegt -- gezählt wird je Lasche.
local function Aufgabe(inhalt, titel, ziel, text)
    local n = (inhalt._sanaAufgaben or 0) + 1
    inhalt._sanaAufgaben = n
    return F.Tabellenzeile(inhalt, titel, text, "Dorthin",
        function() F.Oeffnen(ziel) end, n % 2 == 1)
end
M.Aufgabe = Aufgabe

F.Lasche("start", "einstieg", "Einstieg", function(inhalt)
    Aufgabe(inhalt, "Unitframes an ihren Platz ziehen", "anordnen",
        "Seite „Bearbeitungsmodus“ öffnen und „Verschieben an“ drücken. Die blauen Flächen mit der Maus ziehen, danach „Verschieben aus“. Schneller: Rechtsklick auf den Knopf an der Minimap. Das geht nur außerhalb des Kampfes.")
    Aufgabe(inhalt, "Ohne Gruppe einrichten", "anordnen",
        "Auf der Seite „Bearbeitungsmodus“ bei „Gruppe zur Probe“ eine Größe wählen: es erscheinen so viele Platzhalter. „Probegruppe beleben“ lässt Gesundheit, Buffs und Debuffs laufen, damit die Indikatoren etwas zeigen.")
    Aufgabe(inhalt, "Größe ändern", "skalierung",
        "Seite „Unitframes“, Lasche „Skalierung“: der oberste Regler vergrößert alle Unitframes gemeinsam, die übrigen je eines. Breite und Höhe eines einzelnen Unitframes stehen im Designer in der linken Spalte.")
    Aufgabe(inhalt, "Blizzards Unitframes ausblenden", "rahmen",
        "Auf der Seite „Unitframes“ steht neben jedem Unitframe von Sana der Haken „Blizzards Unitframe aus“.")
    Aufgabe(inhalt, "Was tut diese Einstellung?", "optionen",
        "Hinter fast jeder Beschriftung steht ein kleines i. Mit der Maus darauf erscheint eine kurze Erklärung. Abschalten lassen sich die Symbole auf der Seite „Einstellungen“.")
end)

F.Lasche("start", "designer", "Designer", function(inhalt)
    Aufgabe(inhalt, "Einen Indikator hinzufügen", "designer",
        "Im Designer oben das Template wählen, etwa „Gruppe“. Dann links „Anlegen: aus Katalog“ öffnen und einen Eintrag wählen. Er erscheint in der Vorschau und lässt sich dort mit der Maus an seinen Platz ziehen; rechts stehen seine Einstellungen.")
    Aufgabe(inhalt, "Einen Indikator ausblenden oder entfernen", "designer",
        "„Indikator an“ abhaken blendet ihn aus und behält seine Einstellungen. „Entfernen“ in der linken Spalte löscht ihn aus dem Template.")
    Aufgabe(inhalt, "Ein Unitframe sieht aus wie ein anderes", "vererbung",
        "Auf der Seite „Vererbung“ das Unitframe wählen und bei „Template“ das Vorbild einstellen. Es übernimmt dann Maße und Indikatoren und folgt jeder Änderung. „eigen“ löst die Verbindung wieder.")
end)

F.Lasche("start", "buffs", "Buffs und Debuffs", function(inhalt)
    Aufgabe(inhalt, "Eigene HoTs als farbige Formen", "designer",
        "Im Designer den Indikator „Buffs“ oder „Dauerbuffs“ wählen, Lasche „Anzeige“. Bei „1  Zauber wählen“ den Zauber unter „Neu einrichten“ nehmen, dann bei 2 Darstellung und Farbe einstellen. Für jeden weiteren Zauber wiederholen. Ohne den Haken „Übrige Buffs zeigen“ erscheinen nur diese.")
    Aufgabe(inhalt, "Einen störenden Buff ausblenden", "designer",
        "Am Indikator „Buffs“ auf der Lasche „Filter“ unter „Buff ausblenden“ den Buff wählen. Die Liste zeigt, was Sana schon gesehen hat; „Buff suchen“ kürzt sie.")
    Aufgabe(inhalt, "Sehen, wem ein Dauerbuff fehlt", "bufftracker",
        "Seite „Allgemein“, Lasche „Bufftracker“: unter „Buff überwachen“ die Buffs wählen. Außerhalb des Kampfes zeigt ein kleines Fenster, wem einer fehlt.")
    Aufgabe(inhalt, "Bannbares deutlich zeigen", "designer",
        "Der Indikator „Bannbare Debuffs“ zeigt, was du entfernen kannst. Mit „Unitframe einfärben“ färbt sich zusätzlich das ganze Unitframe in der Farbe der Art.")
    Aufgabe(inhalt, "Sehen, wie lange jemand tot oder offline ist", "designer",
        "Im Designer den Indikator „Statustext“ wählen und „Dauer zeigen“ anhaken. Gezählt wird ab dem Moment, in dem Sana den Zustand zuerst sieht.")
end)

F.Lasche("start", "klick", "Klickzauber", function(inhalt)
    Aufgabe(inhalt, "Einen Zauber auf einen Klick legen", "klick",
        "Auf der Seite „Klickzauber“ das Unitframe wählen und „Zeile hinzufügen“ drücken. In der Zeile die Taste, die Art und den Zauber wählen. Mit „Max. Rang“ wirkt immer der höchste Rang.")
    Aufgabe(inhalt, "Dieselbe Belegung auf mehreren Unitframes", "vererbung",
        "Auf der Seite „Vererbung“ das Unitframe wählen und bei „Klickzauber“ einstellen, von welchem es die Belegung übernimmt. Tanks und Begleiter tun das von Anfang an mit der Gruppe.")
    Aufgabe(inhalt, "Wiederbeleben per Klick", "klick",
        "Eine eigene Zeile mit dem Wiederbelebungszauber anlegen und „Tote“ anhaken: sie wirkt dann auf tote Einheiten, und dieselbe Taste kann für Lebende einen Heilzauber tragen.")
end)

F.Lasche("start", "raid", "Schlachtzug", function(inhalt)
    Aufgabe(inhalt, "Den Schlachtzug nach Gruppen ordnen", "schlachtzug",
        "Seite „Allgemein“, Lasche „Schlachtzug“: der Haken „Titelleisten“ setzt über jede Gruppe ihren Titel und ordnet die Mitglieder nach ihrer echten Gruppe.")
    Aufgabe(inhalt, "Kleinere Unitframes im großen Schlachtzug", "schlachtzug",
        "Auf derselben Lasche „Eigenes Profil bis 25“ oder „bis 40“ anhaken. Danach im Designer bei „Template“ den Eintrag „Gruppe (bis 25)“ wählen und Maße und Indikatoren für diese Größe einrichten.")
    Aufgabe(inhalt, "Tanks und Begleiter in eigenen Fenstern", "gruppentanks",
        "Seite „Allgemein“, Laschen „Tanks“ und „Begleiter“: jeweils der erste Haken schaltet das Fenster ein. Verschoben werden sie wie die Gruppe.")
    Aufgabe(inhalt, "Ein eigenes Fenster, etwa zum Entfluchen", "eigen",
        "Seite „Allgemein“, Lasche „Eigene Fenster“: einen Namen eintragen und „Fenster anlegen“ drücken. „Wer darin steht“ wählt alle, Tanks, Heiler oder Schadensklassen; das Fenster hat ein eigenes Template im Designer und dieselbe Klickbelegung wie die Gruppe.")
    Aufgabe(inhalt, "Bosse in eigenen Unitframes", "boss",
        "Seite „Unitframes“, Lasche „Bosse“: „Bosse zeigen“ anhaken. Bis zu fünf Bosse stehen an festen Plätzen; ihr Template „Bosse“ erbt anfangs alles vom Ziel.")
end)

F.Lasche("start", "profile", "Profile", function(inhalt)
    Aufgabe(inhalt, "Einstellungen sichern oder weitergeben", "profile",
        "Seite „Profile“: „Exportieren“ erzeugt einen Text, den du sichern oder jemandem schicken kannst; „Importieren“ liest ihn wieder ein.")
    Aufgabe(inhalt, "Ein zweiter Charakter, andere Einstellungen", "profile",
        "Auf der Seite „Profile“ mit „Neu“ oder „Kopie des aktiven“ ein Profil anlegen und unter „Aktiv“ wählen. Die Klickbelegung hat ihre eigene Lasche und ihr eigenes Profil je Charakter.")
    Aufgabe(inhalt, "Ein eigenes Fenster auf einem anderen Charakter", "eigen",
        "Eigene Fenster gehören zum Profil. Auf der Lasche „Eigene Fenster“ zeigt „Aus einem anderen Profil“ die Fenster deiner anderen Charaktere; „Fenster holen“ legt eine unabhängige Kopie in dieses Profil.")
end)
