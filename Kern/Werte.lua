--[[
Werte: die Schale um alles, was die Spiel-API liefert.

Seit 12.0 können Rückgaben im Kampf GEHEIM sein. Ein Vergleich, ein
"not" oder Rechnen damit wirft einen Lua-Fehler. Darum geht in Sana kein
roher API-Wert nach innen -- alles läuft hier durch.

Regel: lieber eine Anzeige, die kurz stehenbleibt, als eine, die im
Kampf auf null fällt. Wo nichts Lesbares kommt, liefern wir nil und das
aufrufende Modul lässt, was es hat.
]]
local _, S = ...
local W = {}
S.kern.werte = W

local issecretvalue = issecretvalue

-- Ist der Wert überhaupt lesbar?
-------------------------------------------------
-- CLIENTTEXT (0.82.0): eine Beschriftung aus Blizzards eigenen Texten.
--
-- Verlangt: "World of Warcraft hat für seine UI übliche Bezeichnungen,
-- Sana weicht hier ab" -- und entschieden: "das, was wir aus dem
-- Client holen können, wird genommen". Die Texte liegen als globale
-- Zeichenketten im Client (READY_CHECK, HUD_EDIT_MODE_MENU ...); wer
-- sie von dort nimmt, schreibt nichts ab und folgt der Sprache des
-- Clients.
--
-- NUR, WAS WIE EIN WORT AUSSIEHT. Gemessen am Forever-Client
-- (11.11.2026): RANGE_INDICATOR ist dort "●" -- ein Zeichen fuer die
-- Aktionsleiste, kein Name --, und CLICK_CASTING gibt es gar nicht.
-- Ein Schluessel, der existiert, ist also noch kein brauchbarer Text.
-- Verlangt werden zwei Buchstaben in Folge; sonst gilt der Ersatz.
--
-- JEDER AUFRUF WIRD GEMERKT (W.clienttexte), damit /sana texte zeigen
-- kann, was aus dem Client kam und was der Ersatz ist -- auf einem
-- anderen Client oder in einer anderen Sprache ist das die einzige
-- Stelle, an der man es sieht.
-------------------------------------------------
--
-- NUR WO SANA DIE SPRACHE DES CLIENTS NICHT SELBST SPRICHT (0.141.0).
-- Auf einem deutschen, englischen, franzoesischen, spanischen oder
-- russischen Client gibt es den ERSATZ zurueck -- den deutschen Text,
-- den Sanas eigene Tabelle beim Zeigen uebersetzt. Drei Gruende:
--   * Der Client sagt nicht immer, was gemeint ist: TARGET ist im
--     franzoesischen Client das Verb "Cibler", FOCUS im russischen die
--     Jaegerressource "Концентрация" (nachgelesen in Blizzards
--     Textlisten, frFR und ruRU).
--   * Wer die Sprache von Hand umstellt, bekaeme sonst diese wenigen
--     Woerter weiter in der Sprache des Clients.
--   * Eine Sprache ohne eigene Tabelle (Italienisch, Koreanisch ...)
--     sieht Sana englisch -- DORT ist das Wort des Clients ein Gewinn.
-- Die Liste muss zu L.CLIENT in Kern/Sprache.lua passen (das laedt
-- nach dieser Datei); Pruefung/sprache_dry.lua haelt beide gleich.
W.EIGENE_SPRACHE = {deDE = true, enUS = true, enGB = true, frFR = true,
    esES = true, esMX = true, ruRU = true}
W.clienttexte = {}
function W.Clienttext(schluessel, ersatz)
    local roh = nil
    if type(schluessel) == "string" then roh = _G[schluessel] end
    local text = ersatz
    local vomClient = false
    local loc = (type(GetLocale) == "function") and GetLocale() or nil
    local selbst = loc == nil or W.EIGENE_SPRACHE[loc] == true
    if not selbst and type(roh) == "string" and W.Lesbar(roh)
        and roh:find("%a%a") then
        text, vomClient = roh, true
    end
    W.clienttexte[#W.clienttexte + 1] = {schluessel = schluessel,
        ersatz = ersatz, text = text, vomClient = vomClient}
    return text
end

-- OHNE "wert == nil" DAVOR, seit 0.168.5. Bis dahin stand das als
-- erste Zeile hier -- ein Vergleich mit einem Wert, von dem diese
-- Funktion erst feststellen soll, ob er verglichen werden darf.
-- issecretvalue(nil) ist false, das Ergebnis also dasselbe.
function W.Lesbar(wert)
    if not issecretvalue then return true end    -- Client ohne Geheimwerte
    local ok, geheim = pcall(issecretvalue, wert)
    if not ok then return false end
    return not geheim
end

-- LESBAR UND NIL (0.168.5): "ist da nichts?" -- die Frage, die bisher
-- an vielen Stellen als nacktes "wert == nil" stand, VOR jeder
-- Lesbarkeitsprüfung. Ein Geheimwert ist nie "nichts".
function W.Nichts(wert)
    return W.Lesbar(wert) and wert == nil
end

-------------------------------------------------
-- W.Name: der Name, wie er ANGEZEIGT wird (0.41.0)
--
-- AUF FOREVER HABEN SPIELER EINEN VOR- UND EINEN NACHNAMEN, und
-- UnitName gibt sie als ZWEI Werte zurück:
--
--     local name, nachname = UnitName(unit)
--
-- Sana nahm bis 0.40.0 nur den ersten -- auf Forever also nur den
-- Vornamen. Belegt an Blizzards eigenem Namensbauer:
-- Blizzard_FrameXMLUtil/Camelot/NameUtil.lua:4-12 setzt genau diese
-- zwei Werte zusammen.
--
-- UND DER ZWEITE WERT IST NICHT UEBERALL DER NACHNAME. Auf Midnight
-- ist es der REALM (Blizzard_FrameXMLUtil/NameUtil.lua, die
-- Mainline-Fassung, nennt die Variable zwar "surname", hängt sie aber
-- über CHARACTERNAME_REALMNAME_SEPARATOR an und lässt sie in
-- GetFullNameWithoutRealm ausdrücklich WEG). Den zweiten Wert blind
-- anzuhaengen gäbe dort "Nolaf-Onyxia" auf jedem Rahmen. Genau davor
-- warnt die Vorgabe des Nutzers: Code anderer Plattformversionen
-- nicht einfach übernehmen.
--
-- DARUM FUEGT SANA NICHT SELBST ZUSAMMEN, sondern fragt
-- NameUtil.GetFullNameWithoutRealm(name, zweiter). Das ist Blizzards
-- eigene Funktion, und sie beantwortet beide Fragen auf einmal:
--
--     Camelot (Forever):  Vorname + Trenner + Nachname
--     Mainline (Retail):  nur der Vorname (der Realm fällt weg)
--     gibt es sie nicht:  Rückfall auf den ersten Wert
--
-- Das ist "fragen, nicht aus der Version schließen" (siehe
-- Kern/Faehigkeiten.lua) in der staerksten Form: gefragt wird nicht,
-- WELCHER Client läuft, sondern Blizzards Namensbauer selbst. Zieht
-- Blizzard die Nachnamen eines Tages nach Retail, bleibt diese Zeile
-- richtig, ohne dass jemand sie anfasst.
--
-- DEN TRENNER KENNT NUR DER CLIENT.
-- Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR
-- steht in KEINEM der beiden Quellbaeume als Wert -- dieselbe Lage wie
-- bei DEBUFF_TYPE_MAGIC_COLOR (Module/Dispelbilder.lua). Ein
-- hingeschriebenes Leerzeichen wäre geraten; im Vorgänger ist es als
-- Leerzeichen BEOBACHTET ("Maartac Forever"), und eine Beobachtung ist
-- keine Zusage.
--
-- DER RUECKFALL IST IMMER DER ERSTE WERT, ROH -- nie nil. Auf einem
-- Geheimwert ist jeder Vergleich ein Fehler, aber SetText nimmt ihn
-- an; eine Anzeige, die im Kampf leer fällt, wäre schlimmer als eine
-- ohne Nachnamen (die Hausregel dieser Datei).
-------------------------------------------------
function W.Name(charakter)
    local name, zweiter = W.Ruf(UnitName, charakter)
    -- Geheim: nichts anfassen, den ersten Wert durchreichen.
    if not W.Lesbar(name) or not W.Lesbar(zweiter) then return name end
    if type(name) ~= "string" or type(zweiter) ~= "string" then return name end
    if zweiter == "" then return name end

    local N = _G.NameUtil
    if type(N) ~= "table"
        or type(N.GetFullNameWithoutRealm) ~= "function" then
        return name
    end
    local voll = W.Ruf(N.GetFullNameWithoutRealm, name, zweiter)
    if not W.Lesbar(voll) or type(voll) ~= "string" or voll == "" then
        return name
    end
    return voll
end

-- Dasselbe Fuegen für ZWEI feste Teile -- für die Beispielwerte des
-- Designers. Ohne Client-Namensbauer bleibt es beim ersten Teil.
function W.NameFuegen(vorne, hinten)
    if type(vorne) ~= "string" or vorne == "" then return vorne end
    if type(hinten) ~= "string" or hinten == "" then return vorne end
    local N = _G.NameUtil
    if type(N) ~= "table"
        or type(N.GetFullNameWithoutRealm) ~= "function" then
        return vorne
    end
    local voll = W.Ruf(N.GetFullNameWithoutRealm, vorne, hinten)
    if type(voll) ~= "string" or voll == "" then return vorne end
    return voll
end

-- Ein klarer Wahrheitswert, komme was wolle.
-- vorgabe gilt für geheim UND für nil -- wer zwischen beiden
-- unterscheiden muss, nimmt Lesbar() davor.
function W.Bool(wert, vorgabe)
    if not W.Lesbar(wert) then return vorgabe and true or false end
    if wert == nil then return vorgabe and true or false end
    return wert and true or false
end

-- TOT ODER GEIST (0.157.1). Verlangt: "bei Tod sollte Gesundheitstext,
-- -balken sowie Ressourcenbalken und -text auf 0 gesetzt werden".
-- Der Client tut das nicht von selbst: ein Geist hat 1 Leben, und die
-- Ressource eines Toten bleibt stehen, wo sie war. Lebensbalken,
-- Ressourcenbalken und die zwei Zahlentexte fragen darum hier -- EINE
-- Stelle, damit alle vier dasselbe meinen.
-- UnitIsDeadOrGhost (UnitDocumentation.lua:1931) kann geheim sein;
-- unlesbar heißt "nein": dann steht der Wert des Clients da.
--
-- TOTSTELLEN IST NICHT TOT (0.161.0). Ob der Client einen Jäger im
-- Totstellen bei UnitIsDeadOrGhost als tot meldet, ist nicht gemessen;
-- W.Totgestellt fragt UnitIsFeignDeath (UnitDocumentation.lua:1962)
-- und geht vor -- ein Totgestellter behält seine Werte.
function W.Totgestellt(charakter)
    if charakter == nil then return false end
    return W.Bool(W.Ruf(_G.UnitIsFeignDeath, charakter), false)
end

function W.Tot(charakter)
    if charakter == nil then return false end
    if W.Totgestellt(charakter) then return false end
    return W.Bool(W.Ruf(_G.UnitIsDeadOrGhost, charakter), false)
end

-- Eine Zahl oder nil. Nie 0 als Ersatz: 0 ist bei Leben eine Aussage.
function W.Zahl(wert)
    if not W.Lesbar(wert) then return nil end
    if type(wert) ~= "number" then return nil end
    return wert
end

-- Gelingt ein Aufruf? NUR das -- der Rückgabewert geht verloren.
--
-- Warum es das neben W.Ruf braucht: W.Ruf wirft "hat geworfen" und
-- "hat nichts zurückgegeben" in denselben Topf. Viele Setter der
-- Spiel-API geben aber gar nichts zurück (LuaCurveObject:SetType und
-- :AddPoint zum Beispiel, laut Blizzards eigener Doku ohne Returns).
-- Wer ihr Gelingen mit W.Ruf prüft, steigt nach dem ERSTEN
-- gelungenen Aufruf aus. Genau das hat in 0.4.0 den Farbverlauf
-- abgeschaltet, obwohl auf dem Client alles vorhanden war.
function W.Gelingt(fn, ...)
    if type(fn) ~= "function" then return false end
    return (pcall(fn, ...)) and true or false
end

-- Ein Aufruf, der werfen darf. Gibt nil zurück statt den Rahmen
-- mitzureissen. Vorsicht: nil heißt "geworfen ODER nichts geliefert".
-- Wer nur wissen will, ob es geklappt hat, nimmt W.Gelingt.
function W.Ruf(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if not ok then return nil end
    return a, b, c, d
end
