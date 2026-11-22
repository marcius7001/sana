--[[
Das Ziel des Mitglieds: ein kleiner Knopf an jedem Gruppenknopf.

Verlangt war: "was noch fehlt ist der Targetframe an der Gruppe, das
haben wir im Vorgänger auch selber gebaut". Also die Technik aus dem EIGENEN
Vorgänger -- in Sanas
Begriffen neu gebaut, nicht abgeschrieben. Im Vorbild gab es das
nicht.

EIN KNOPF JE GRUPPENKNOPF, NICHT EINER NEBEN DER GRUPPE. Er ist KIND
seines Gruppenknopfes, und das Verzeichnis ist

    knöpfe[<gruppenknopf>] = <zielknopf>

Damit hängt jeder Zielknopf an dem Mitglied, dessen Ziel er zeigt --
die Gruppe darf umsortieren, der Anker wandert mit.

DER TOKEN
=========
"raid3target", "party1target" -- also <einheit> .. "target". FUER DEN
SPIELER ABER "target": Rahmen/Gruppe.lua stellt den Spieler mit dem
Token "player" in die Gruppenliste (die party-Token zählen einen
selbst nicht mit), und das Ziel des Spielers heißt "target". So macht
es der Vorgänger (ZielEinheit, :301-304).

(Zur Wortwahl: der Vorgänger begründet den Sonderfall damit, dass es
"playertarget" nicht gibt. In den Quellbaeumen steht an genau einer
Stelle doch eines -- Blizzard_BoostTutorial/Blizzard_TutorialLogic.lua
:890, in beiden Baeumen -- "es gibt es nicht" ist also nicht, was die
Baeume zeigen. "target" ist der überall benutzte Token für dasselbe,
und darum nehmen wir ihn; an der Sache ändert das nichts.)

Gesetzt wird ein schlichtes "unit"-Attribut, über K.Charakter --
damit läuft die Zuweisung durch Kern/Kampf und durch das Verzeichnis
nachEinheit in Rahmen/Knopf.lua.

NICHT über "useparent-unit" plus "unitsuffix", obwohl es das gibt:
SecureButton_GetAttribute holt den Elternwert NUR, wenn der eigene
fehlt (SecureTemplates.lua:127-133), und SecureButton_GetUnit hängt
den Suffix an den gefundenen Wert (:201-212). Beides zugleich gesetzt
lässt also offen, welche Angabe gewinnt -- im Vorgänger hat der Rahmen
daraufhin das Mitglied statt dessen Ziel gezeigt. Ein eigenes "unit"
ist eindeutig.

SICHTBARKEIT NUR UEBER RegisterUnitWatch
========================================
Kein Lua-Show auf diesem Knopf: er ist geschützt (Kind eines
geschützten Knopfes), und im Kampf wäre Show/Hide verboten.
RegisterUnitWatch(frame) trägt den Rahmen beim SecureStateDriverManager
ein (SecureStateDriver.lua:38-44) und stellt die Sichtbarkeit SOFORT
(:105-110 -> SecureStateDriverManager_UpdateUnitWatch, :73-90):
exists = UnitExists(unit) or UnitIsVisible(unit), dann Show() oder
Hide() samt "statehidden". Danach wird es alle 0,2 s nachgesehen
(STATE_DRIVER_UPDATE_THROTTLE, :63 und :117-139). Hat das Mitglied kein
Ziel, fehlt der Rahmen also ersatzlos, und zwar ohne dass wir etwas tun.

UnregisterUnitWatch nimmt den Rahmen nur aus der Liste (:47-49) -- es
versteckt ihn NICHT. Darum beides, und beides macht K.Charakter(knopf,
nil) in Rahmen/Knopf.lua schon.

DIE DECKKRAFT DES BESITZERS GEHT UNS NICHTS AN
==============================================
SetIgnoreParentAlpha(true). Im Vorgänger war es eine Fehlerbehebung: war der
Besitzer ausser Reichweite, verblasste auch das Bild seines Ziels --
obwohl das Ziel danebenstand. In Sana besitzt Kern/Deckkraft.lua die
Deckkraft der Knöpfe (Regel 1), und ein Wunsch dort setzt SetAlpha auf
dem Gruppenknopf; ein Kind erbt das.

SetIgnoreParentAlpha ist NICHT IsProtectedFunction
(SimpleFrameAPIDocumentation.lua:1361-1369, in beiden Baeumen
zeichengleich, SecretArguments = "AllowedWhenUntainted", kein
Returns-Block) -- anders als das direkt daneben stehende
SetIgnoreParentScale (:1371, IsProtectedFunction = true). Es darf also
im Kampf gesetzt werden; es steht trotzdem beim Anlegen, denn dort
gehört es hin. Kein Returns-Block heißt W.Gelingt und nicht W.Ruf.

DER KERN: DIESE EINHEITEN BEKOMMEN KEINE EIGENEN EREIGNISSE
===========================================================
Für "raid3target" feuert kein UNIT_HEALTH, kein UNIT_POWER_UPDATE,
kein UNIT_NAME_UPDATE. Das ist der Befund aus dem Vorgänger, und in Sana
wiegt er schwerer als dort: JEDES Ereignis in Sana geht über
K.AlleZuEinheit(charakter) bzw. K.EinheitAuffrischen (Lebensbalken
:594, Ressourcenbalken :729/:742, Indikatoren :378-383) -- ein Token,
für den nichts feuert, findet also nie etwas.

Darum ein TAKT: alle 0,25 s, nur für SICHTBARE Knöpfe, und nur die
Unterteile, die wirklich veralten (TaktTeile unten). Dazu ein
VOLLSTAENDIGES Auffrischen genau dann, wenn das Mitglied sein Ziel
wechselt (UNIT_TARGET).

Was der Takt NICHT tut, der des Vorgängers aber musste: Positionen
nachholen. Dafür gibt es in Sana Kern/Kampf.lua (Regel 2) -- genau
eine Stelle, die im Kampf Verbotenes vormerkt und nach
PLAYER_REGEN_ENABLED nachholt.

IM KAMPF ENTSTEHT NICHTS UND WIRD NICHTS VERSCHOBEN
===================================================
Anlegen, ausrichten, ein- und ausblenden -- alles davon ist auf einem
geschützten Knopf im Kampf verboten, und der Aurenbehälter, den
Module/Auren.lua an jeden neuen Knopf hängt, darf im Kampf überhaupt
nicht entstehen. Darum läuft NachziehenJetzt ganz durch
Kampf.Aufschieben und nicht in Teilen.

DIE VERALTETE EINHEIT NACH DEM UMSORTIEREN
==========================================
Im Vorgänger verteilte der sichere Gruppen-Header die Einheiten NACH
GROUP_ROSTER_UPDATE, und MitgliederNachziehen las noch den alten Stand
-- gemessen in einer Begleiter-Instanz: der eigene Knopf trug
"party4target" statt "target", zeigte also das Ziel eines anderen.

Sana hat keinen Header, aber dieselbe Lücke, nur an anderer Stelle:
K.Charakter schiebt im Kampf auf, und Kampf.Nachholen läuft mit pairs
-- in welcher Reihenfolge "knopf:charakter:..." und
"gruppenziel:nachziehen" nachgeholt werden, steht nicht fest. Läuft
unseres zuerst, liest es den alten Token.

Behoben wird das auf dem Weg, den Regel 5 nennt: nicht die Reihenfolge
richtigstellen, sondern sie wegnehmen. Zweierlei zugleich --
PLAYER_REGEN_ENABLED stößt Nachziehen NOCH EINMAL an (unser Lauscher
meldet sich nach dem von Kern/Kampf an, läuft also danach), und der
Takt prüft höchstens alle 2 s nach, ob ein Zielknopf den falschen
Token trägt. Beides zusammen ist unabhängig von jeder Reihenfolge.

EINMAL ERZEUGT, NIE ZERSTOERT
=============================
Ein geschützter Knopf lässt sich nicht wegwerfen. Entfaellt der
Bedarf, wird er geleert -- K.Charakter(knopf, nil) nimmt die Wache weg
und versteckt ihn. Beim nächsten Beitritt ist er wieder da.

OHNE DIE ZIELE DER BEGLEITER. "pettarget" wäre derselbe Bau; der
Nutzer hat es nicht gewählt, und ein Rahmen, den niemand verlangt hat,
kostet jeden Knopf.
]]
local _, S = ...
local Z = {}
S.rahmen.gruppenziel = Z

local K = S.rahmen.knopf
local P = S.kern.pixel
local Sp = S.kern.speicher
local Kampf = S.kern.kampf
local W = S.kern.werte
local Kann = S.kern.kann

-- Der Rahmenschluessel. Er steht in Sp.RAHMEN, und daran hängt
-- alles Weitere: die fünf Bereiche, die Vorlage, die Vererbung, die
-- Klickliste, die Rahmenwahl in der Oberfläche.
local RAHMEN = "gruppenziel"
Z.RAHMEN = RAHMEN

-- [gruppenknopf] = zielknopf. Keine Liste: der Besitzer IST der
-- Schlüssel, und damit gibt es je Gruppenknopf höchstens einen.
local knoepfe = {}
Z.knoepfe = knoepfe
-- Mitgezaehlt, weil der Sandkasten kein next() hat und #knöpfe bei
-- einer Karte nichts sagt. Gebraucht wird die Zahl nur, um den Takt
-- gar nicht anzuwerfen, solange es keinen Knopf gibt.
local anzahl = 0

local LEER = {}

-------------------------------------------------
-- Einstellung
--
-- NEBEN den Bereichen, nicht in ihnen: siehe VORGABEN["gruppenziel"]
-- in Kern/Speicher.lua. Eigene Vorgaben hat diese Datei NICHT -- es
-- gibt nur eine Tabelle, und damit auch nur eine Wahrheit (dieselbe
-- Aufteilung wie bei Rahmen/Gruppe.lua).
-------------------------------------------------
local function Einstellung()
    local t = (type(Sp) == "table" and type(Sp.Teil) == "function")
        and Sp.Teil(RAHMEN) or nil
    return (type(t) == "table") and t or LEER
end
Z.Einstellung = Einstellung

function Z.An()
    return Einstellung()["an"] and true or false
end

-------------------------------------------------
-- Der Token
-------------------------------------------------
local function ZielEinheit(einheit)
    if type(einheit) ~= "string" or einheit == "" then return nil end
    -- Der Spieler steht in der Gruppenliste als "player"; sein Ziel
    -- heißt "target".
    if einheit == "player" then return "target" end
    return einheit .. "target"
end
Z.ZielEinheit = ZielEinheit

-------------------------------------------------
-- Maße und Anker
-------------------------------------------------
-- Die Maße kommen aus der VORLAGE "gruppenziel", wie bei der Gruppe:
-- nur eine Quelle je Zahl. Der Rückfall gilt nur, wenn
-- Kern/Vorlage.lua fehlt.
local MASS_RUECKFALL = {breite = 60, hoehe = 20}

local function Masse()
    local Vorl = S.kern.vorlage
    local v = (type(Vorl) == "table" and type(Vorl.Holen) == "function")
        and Vorl.Holen(RAHMEN) or nil
    if type(v) == "table" and type(v.breite) == "number"
        and type(v.hoehe) == "number"
    then
        return v.breite, v.hoehe
    end
    return MASS_RUECKFALL.breite, MASS_RUECKFALL.hoehe
end
Z.Masse = Masse

-- Grundabstand zum Gruppenknopf, waagerecht. Die Anker des Vorgängers
-- (:306-338): rechts und links mit 4 Abstand, oben und unten Kante an
-- Kante. Dass die beiden senkrechten Seiten KEINEN Grundabstand haben,
-- ist so übernommen -- wer Luft will, stellt sie als Versatz.
local ABSTAND = 4

-- {eigenerPunkt, Punkt am Gruppenknopf, x, y}
local SEITEN = {
    ["rechts"] = {"TOPLEFT",     "TOPRIGHT",     ABSTAND,  0},
    ["links"]  = {"TOPRIGHT",    "TOPLEFT",     -ABSTAND,  0},
    ["oben"]   = {"BOTTOMLEFT",  "TOPLEFT",            0,  0},
    ["unten"]  = {"TOPLEFT",     "BOTTOMLEFT",         0,  0},
}
Z.SEITEN = SEITEN

-- Lückenlose Liste für die Auswahl in der Oberfläche; die Karte
-- oben hat keine Reihenfolge.
Z.SEITEN_FOLGE = {"rechts", "links", "oben", "unten"}

local SEITE_VORGABE = "rechts"
Z.SEITE_VORGABE = SEITE_VORGABE

function Z.Seite()
    local s = Einstellung()["seite"]
    if type(s) == "string" and SEITEN[s] then return s end
    return SEITE_VORGABE
end

-------------------------------------------------
-- Anlegen und ausrichten
-------------------------------------------------
local Takt, TaktStellen

local function Anlegen(gruppenknopf)
    local zielknopf = knoepfe[gruppenknopf]
    if zielknopf then return zielknopf end

    zielknopf = K.Anlegen(gruppenknopf, RAHMEN)

    -- Die Deckkraft des Besitzers geht uns nichts an (siehe Kopf).
    -- W.Gelingt und nicht W.Ruf: die Funktion gibt nichts zurück.
    W.Gelingt(zielknopf.SetIgnoreParentAlpha, zielknopf, true)

    knoepfe[gruppenknopf] = zielknopf
    anzahl = anzahl + 1
    return zielknopf
end

-- NUR ausrichten und bemessen. Geometrie, also im Kampf verboten --
-- der Aufrufer sorgt dafür, dass hier kein Kampf läuft.
--
-- Die Größe wird direkt gestellt und das Auffrischen von Hand
-- angestossen, nicht über K.Groesse: sonst schiebt jeder Knopf
-- einzeln auf, was der Aufrufer schon aufgeschoben hat. Dieselbe
-- Stelle und dieselbe Begründung wie in Rahmen/Gruppe.AuslegenJetzt.
local function AusrichtenJetzt(gruppenknopf, zielknopf)
    local e = Einstellung()
    local s = SEITEN[Z.Seite()]
    local vx = W.Zahl(e["versatzX"]) or 0
    local vy = W.Zahl(e["versatzY"]) or 0
    local breite, hoehe = Masse()

    zielknopf:ClearAllPoints()
    P.Punkt(zielknopf, s[1], gruppenknopf, s[2], s[3] + vx, s[4] + vy)
    P.Groesse(zielknopf, breite, hoehe)
    K.Auffrischen(zielknopf, "groesse")
end

-------------------------------------------------
-- Bestand nachziehen
-------------------------------------------------
local function Gruppenknoepfe()
    local G = S.rahmen.gruppe
    if type(G) ~= "table" or type(G.knoepfe) ~= "table" then return LEER end
    return G.knoepfe
end

local function NachziehenJetzt()
    local liste = Gruppenknoepfe()
    local an = Z.An()

    for i = 1, #liste do
        local gruppenknopf = liste[i]
        local zustand = gruppenknopf.zustand
        local charakter = (type(zustand) == "table") and zustand.charakter or nil
        local soll = an and ZielEinheit(charakter) or nil
        local zielknopf = knoepfe[gruppenknopf]

        if soll then
            if not zielknopf then zielknopf = Anlegen(gruppenknopf) end
            AusrichtenJetzt(gruppenknopf, zielknopf)
            -- NUR BEI ABWEICHUNG: SetAttribute ist nicht umsonst, und
            -- jede Zuweisung frischt den ganzen Knopf auf.
            if zielknopf.zustand.charakter ~= soll then
                K.Charakter(zielknopf, soll)
            end
        elseif zielknopf then
            -- Entfaellt der Bedarf: leeren, nicht wegwerfen.
            -- K.Charakter(knopf, nil) nimmt die Wache weg und
            -- versteckt.
            if zielknopf.zustand.charakter ~= nil then
                K.Charakter(zielknopf, nil)
            end
        end
    end

    TaktStellen()
end
Z.NachziehenJetzt = NachziehenJetzt

-- Anlegen, Ausrichten, Ein- und Ausblenden -- alles davon ist im Kampf
-- auf einem geschützten Knopf verboten, und der Aurenbehälter an
-- einem neuen Knopf darf im Kampf gar nicht entstehen. Also GANZ
-- aufschieben, nicht in Teilen.
local function Nachziehen()
    return Kampf.Aufschieben("gruppenziel:nachziehen", NachziehenJetzt)
end
Z.Nachziehen = Nachziehen

-- Der Weg von der Oberfläche herein: an/aus, Seite, Versatz.
function Z.Anwenden()
    return Nachziehen()
end

-------------------------------------------------
-- Z.Stellen: der EINE Weg, auf dem gestellt wird
--
-- Regel 6: ein Modul weiß, wie seine Einstellung wirksam wird --
-- nicht die Oberfläche. Und es gibt einen handfesten Grund, warum
-- die Seite nicht selbst in die Tabelle schreibt: Einstellung()
-- liefert LEER, wenn es den Abschnitt nicht gibt. Ein Schreiben
-- dorthin wäre nicht nur verloren, es ginge in eine Tabelle, die
-- ALLE Aufrufer teilen.
--
-- Geprüft wird die ART jedes Wertes. "an" muss ein Wahrheitswert
-- sein und wird beim Abschalten als false geschrieben, nie als nil
-- (Regel 9) -- F.Haken liefert immer einen, das hält die Regel an
-- einer Stelle.
-------------------------------------------------
local ERLAUBT = {
    ["an"] = "boolean",
    ["seite"] = "string",
    ["versatzX"] = "number",
    ["versatzY"] = "number",
}
Z.ERLAUBT = ERLAUBT

-- Grenzen, weil in SanaDB nach einem Absturz alles stehen kann und
-- weil ein Regler auch von außen gerufen wird. Ein Zielknopf 4000
-- Einheiten neben der Gruppe wäre unauffindbar.
local VERSATZ_MAX = 200
Z.VERSATZ_MAX = VERSATZ_MAX

function Z.Stellen(schluessel, wert)
    if ERLAUBT[schluessel] ~= type(wert) then return false end
    if schluessel == "seite" and not SEITEN[wert] then return false end
    if ERLAUBT[schluessel] == "number"
        and (wert < -VERSATZ_MAX or wert > VERSATZ_MAX)
    then
        return false
    end
    local t = (type(Sp) == "table" and type(Sp.Teil) == "function")
        and Sp.Teil(RAHMEN) or nil
    if type(t) ~= "table" then return false end
    t[schluessel] = wert
    Nachziehen()
    return true
end

-------------------------------------------------
-- Was der Takt auffrischt
--
-- Die Frage ist nicht "was gibt es?", sondern "was veraltet ohne
-- Ereignis?". Für "raid3target" feuert nichts, also veraltet alles,
-- was bei einem Auffrischen WIRKLICH einen Wert aus der API liest:
--
--   "leben"     Lebensbalken (Module/Lebensbalken.lua) und jeder
--               Textindikator mit der Quelle "leben".
--   "ressource" der Ressourcenbalken.
--   "kraft"     Textindikatoren mit der Quelle "kraft".
--
-- NICHT dabei und je mit Grund:
--
--   "name", "klasse"  ändern sich nur, wenn das Ziel ein anderes
--                     wird -- und dann frischt UNIT_TARGET den Knopf
--                     GANZ auf.
--   "auren"           Module/Auren.lua ruft nur SetUnit, und nur bei
--                     Wechsel; der Aurenbehälter führt sich selbst.
--                     (Seit 0.20.0 je Aurenindikator einer -- die
--                     Antwort bleibt dieselbe.)
--   "groesse",        Geometrie und Aussehen. Die ändert sich nicht
--   "aussehen",       von selbst, sondern wenn der Nutzer etwas
--   "indikatoren"     stellt -- und dann kommt es von der Oberfläche.
--
-- QUELLEN, DIE MODULE ANMELDEN, KOMMEN DAZU -- abgeleitet und nicht
-- abgeschrieben. Module/Aggro.lua meldet die Quelle "aggro" mit dem
-- Ereignis UNIT_THREAT_SITUATION_UPDATE an; dieses Ereignis findet
-- einen Zielknopf nie, also veraltet auch ein Aggro-Indikator darauf.
-- Stuende hier eine Liste von Hand, wäre sie die nächste, die beim
-- Hinzufügen einer Quelle vergessen wird. Gefragt wird darum
-- S.rahmen.indikator -- dieselbe Stelle, aus der Module/Indikatoren
-- seine Lauscher baut, und ein Nachbar derselben Schicht (Rahmen/),
-- kein Modul.
--
-- Gemerkt, aber nicht für immer: #I.QUELLEN wächst, wenn ein Modul
-- eine Quelle anmeldet. Dieselbe billige Wache wie QuellenFrisch in
-- Kern/Vorlage.lua -- im Normalfall ein Vergleich und keine Schleife.
-------------------------------------------------
local TAKT_FEST = {"leben", "ressource", "kraft"}
Z.TAKT_FEST = TAKT_FEST

local taktTeile, taktStand = nil, -1

-- NUR QUELLEN, DIE DIE VORLAGE BENUTZT (0.168.9, Revision Fund 4.3).
-- Bis dahin frischte der Takt je Zielknopf JEDE Quelle auf, die
-- überhaupt Ereignisse hat -- 29 Stück, im 40er-Schlachtzug rund
-- 55 000 Modulrufe je Sekunde, von denen fast alle sofort umkehrten.
-- Gefragt wird die Vorlage, die der Rahmen wirklich zeigt (V.Quelle:
-- eine geerbte zählt mit ihrer Quelle). Verworfen wird das Gemerkte,
-- wenn sich eine Vorlage ändert (V.Horchen, unten).
local function Benutzte()
    local Vl = S.kern.vorlage
    local da = {}
    if type(Vl) ~= "table" or type(Vl.Indikatoren) ~= "function" then return nil end
    local art = RAHMEN
    if type(Vl.Quelle) == "function" then
        local q = W.Ruf(Vl.Quelle, RAHMEN)
        if type(q) == "string" and q ~= "" then art = q end
    end
    local liste = W.Ruf(Vl.Indikatoren, art)
    if type(liste) ~= "table" then return nil end
    for _, e in ipairs(liste) do
        if type(e) == "table" and e.an ~= false and type(e.quelle) == "string" then
            da[e.quelle] = true
        end
    end
    return da
end

local function TaktTeile()
    local I = S.rahmen.indikator
    local stand = (type(I) == "table" and type(I.QUELLEN) == "table")
        and #I.QUELLEN or 0
    if taktTeile and stand == taktStand then return taktTeile end

    local liste, da = {}, {}
    for i = 1, #TAKT_FEST do
        liste[#liste + 1] = TAKT_FEST[i]
        da[TAKT_FEST[i]] = true
    end
    -- Ist die Vorlage nicht zu lesen, bleibt es bei allen: lieber zu
    -- viel auffrischen als ein Ziel mit altem Stand.
    local benutzt = Benutzte()
    if type(I) == "table" and type(I.quellen) == "table" then
        for name, b in pairs(I.quellen) do
            if not da[name] and type(name) == "string"
                and type(b) == "table" and type(b.ereignisse) == "table"
                and #b.ereignisse > 0
                and (benutzt == nil or benutzt[name])
            then
                liste[#liste + 1] = name
                da[name] = true
            end
        end
    end

    taktTeile, taktStand = liste, stand
    return liste
end
Z.TaktTeile = TaktTeile
function Z.TaktVergessen() taktTeile, taktStand = nil, -1 end
do
    local Vl = S.kern.vorlage
    if type(Vl) == "table" and type(Vl.Horchen) == "function" then
        Vl.Horchen(function() Z.TaktVergessen() end)
    end
end

-------------------------------------------------
-- Der Takt
-------------------------------------------------
local TAKT_ZEIT = 0.25
local REPARATUR_ZEIT = 2
Z.TAKT_ZEIT = TAKT_ZEIT
Z.REPARATUR_ZEIT = REPARATUR_ZEIT

-- Trägt jeder Zielknopf den Token, der zu seinem Besitzer gehört?
-- Richtiggestellt wird über K.Charakter, also durch Kern/Kampf --
-- im Kampf wird es vorgemerkt und danach nachgeholt.
local function Reparieren()
    local wieviele = 0
    for gruppenknopf, zielknopf in pairs(knoepfe) do
        local zustand = gruppenknopf.zustand
        local charakter = (type(zustand) == "table") and zustand.charakter or nil
        local soll = ZielEinheit(charakter)
        if zielknopf.zustand.charakter ~= soll then
            K.Charakter(zielknopf, soll)
            wieviele = wieviele + 1
        end
    end
    return wieviele
end
Z.Reparieren = Reparieren

local seitTakt, seitReparatur = 0, 0

Takt = function(_, verstrichen)
    if type(verstrichen) ~= "number" then verstrichen = 0 end
    seitTakt = seitTakt + verstrichen
    seitReparatur = seitReparatur + verstrichen

    if seitReparatur >= REPARATUR_ZEIT then
        seitReparatur = 0
        Reparieren()
    end

    if seitTakt < TAKT_ZEIT then return end
    seitTakt = 0

    local teile = TaktTeile()
    for gruppenknopf, zielknopf in pairs(knoepfe) do
        -- NUR SICHTBARE. Gefragt werden BEIDE Knöpfe: ein Mitglied,
        -- das die Gruppe verlassen hat, ist selbst versteckt, und sein
        -- Zielknopf hängt daran -- der wäre dann zwar "shown", aber
        -- nicht zu sehen. IsVisible wäre die kuerzere Frage, läuft
        -- aber im Spiel die ganze Elternkette hinauf, und genau das
        -- stellt die Attrappe nicht nach: dort wäre sie dieselbe
        -- Frage wie IsShown und bewiese nichts.
        if gruppenknopf:IsShown() and zielknopf:IsShown() then
            for i = 1, #teile do
                K.Auffrischen(zielknopf, teile[i])
            end
        end
    end
end
Z.Takt = Takt

local takt = CreateFrame("Frame")
Z.taktRahmen = takt
local laeuft = false

-- EIN OnUpdate, DER NICHTS TUT, LAEUFT TROTZDEM SECHZIGMAL JE SEKUNDE.
-- Darum wird das Skript abgenommen und nicht nur übersprungen --
-- derselbe Weg wie beim Mitführen des Minimapknopfes.
TaktStellen = function()
    local soll = Z.An() and anzahl > 0
    if soll == laeuft then return laeuft end
    laeuft = soll
    if soll then
        seitTakt, seitReparatur = 0, 0
        takt:SetScript("OnUpdate", Takt)
    else
        takt:SetScript("OnUpdate", nil)
    end
    return laeuft
end
Z.TaktStellen = TaktStellen

function Z.TaktLaeuft()
    return laeuft
end

-------------------------------------------------
-- Ereignisse
--
-- Die vier des Vorgängers (:507-510). PLAYER_REGEN_ENABLED meldet sich HIER
-- an und nicht in Kern/Kampf: dort wird nur NACHGEHOLT, was vorgemerkt
-- war -- und nach dem Kampf soll zusätzlich frisch nachgezogen
-- werden, weil waehrenddessen umsortiert worden sein kann. Unser
-- Lauscher entsteht nach dem von Kern/Kampf (diese Datei lädt
-- später) und läuft damit nach dem Nachholen.
-------------------------------------------------
local lauscher = CreateFrame("Frame")
Z.lauscher = lauscher

local function Anmelden(name)
    if type(Kann) == "table" and type(Kann.EreignisGilt) == "function"
        and not Kann.EreignisGilt(name)
    then
        return false
    end
    lauscher:RegisterEvent(name)
    return true
end

Anmelden("PLAYER_ENTERING_WORLD")
Anmelden("GROUP_ROSTER_UPDATE")
Anmelden("UNIT_TARGET")
Anmelden("PLAYER_REGEN_ENABLED")

-- NUR DER EINE KNOPF. UNIT_TARGET feuert für jeden Charakter in
-- Sichtweite; über alle Knöpfe zu laufen wäre in einer Stadt
-- Hunderte Male je Sekunde. Das Verzeichnis nachEinheit in
-- Rahmen/Knopf.lua gibt die Knöpfe dieses Tokens -- darunter auch
-- der Spielerrahmen, wenn der Token "player" ist. Gemeint sind nur
-- die, zu denen wir einen Zielknopf führen.
--
-- GANZ auffrischen (was = nil): der Token bleibt derselbe, aber
-- dahinter steht jetzt ein anderer Charakter -- Name, Klassenfarbe,
-- Leben, alles. Ein- und ausgeblendet wird dabei nichts: hatte das
-- Mitglied kein Ziel und hat jetzt eines, holt RegisterUnitWatch das
-- binnen 0,2 s von selbst.
local function ZielGewechselt(charakter)
    local liste = K.AlleZuEinheit(charakter)
    local wieviele = 0
    for i = 1, #liste do
        local zielknopf = knoepfe[liste[i]]
        if zielknopf then
            K.Auffrischen(zielknopf)
            wieviele = wieviele + 1
        end
    end
    return wieviele
end
Z.ZielGewechselt = ZielGewechselt

lauscher:SetScript("OnEvent", function(_, ereignis, charakter)
    if ereignis == "UNIT_TARGET" then
        -- Der Token kommt aus einer Ereignisnutzlast und darf geheim
        -- sein. Ein Vergleich damit wirft, also erst Lesbar fragen --
        -- dieselbe Vorsicht wie in Rahmen/Charakter.lua.
        if not W.Lesbar(charakter) then return end
        ZielGewechselt(charakter)
        return
    end
    Nachziehen()
end)

-- Ändert der Designer die Vorlage "gruppenziel" -- oder erbt sie
-- woanders her --, müssen die Knöpfe neu bemessen werden. Derselbe
-- Hörer wie in Rahmen/Gruppe.lua, und aus demselben Grund dort und
-- nicht im Kern: der Kern soll die Rahmenmodule nicht kennen.
if S.kern.vorlage and S.kern.vorlage.Horchen then
    S.kern.vorlage.Horchen(function(art)
        if art == RAHMEN then Nachziehen() end
    end)
end

-------------------------------------------------
-- Bericht: /sana gruppenziel
--
-- Was im Spiel zu messen ist und hier nicht: ob RegisterUnitWatch den
-- Knopf wirklich zeigt und versteckt, und ob der Aurenbehälter einem
-- Token folgt, hinter dem ein anderer Charakter steht. Darum nennt der
-- Bericht je Knopf den Token UND die Sichtbarkeit.
-------------------------------------------------
function Z.Bericht()
    local e = Einstellung()
    local breite, hoehe = Masse()
    local z = {}
    z[#z + 1] = "an: " .. tostring(e["an"] and true or false)
        .. "   Seite: " .. Z.Seite()
        .. "   Versatz: " .. tostring(W.Zahl(e["versatzX"]) or 0)
        .. "," .. tostring(W.Zahl(e["versatzY"]) or 0)
    z[#z + 1] = "Masse aus der Vorlage \"" .. RAHMEN .. "\": "
        .. tostring(breite) .. "x" .. tostring(hoehe)
    z[#z + 1] = "Knöpfe: " .. anzahl .. "   Takt: "
        .. (laeuft and (TAKT_ZEIT .. " s") or "steht")
        .. "   frischt: " .. table.concat(TaktTeile(), ", ")

    local liste = Gruppenknoepfe()
    for i = 1, #liste do
        local gruppenknopf = liste[i]
        local zustand = gruppenknopf.zustand
        local charakter = (type(zustand) == "table") and zustand.charakter or nil
        local zielknopf = knoepfe[gruppenknopf]
        if zielknopf then
            z[#z + 1] = "  " .. tostring(charakter) .. " -> "
                .. tostring(zielknopf.zustand.charakter)
                .. (zielknopf:IsShown() and " (sichtbar)" or " (versteckt)")
                .. (zielknopf.zustand.charakter == ZielEinheit(charakter)
                    and "" or " |cffff4040Token passt nicht|r")
        elseif charakter then
            z[#z + 1] = "  " .. tostring(charakter) .. " -> kein Zielknopf"
        end
    end
    if anzahl == 0 then
        z[#z + 1] = "  (noch kein Zielknopf angelegt)"
    end
    return z
end
