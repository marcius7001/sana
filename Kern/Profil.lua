--[==[
Profile: mehrere vollständige Einstellungssätze, je Charakter einer.

SEIT 0.91.0 HAT JEDER CHARAKTER SEIN EIGENES -- siehe den Abschnitt vor
P.Laden. "Standard" ist nur noch das Profil des ersten Charakters.

Ein Profil umfasst ALLES, was in SanaDB steht. Vorgegeben ist
"Standard" -- das sind die Einstellungen von vor den Profilen.

GESPEICHERT IN EINER ZWEITEN SavedVariable (SanaProfile, accountweit):

    inDB        Name des Profils, das GERADE in SanaDB steht
    profile     [Name] = die Einstellungen aller ANDEREN Profile
    charaktere  ["Name - Realm"] = Profilname

DER KNIFF IST inDB. Das aktive Profil liegt nicht in profile, sondern
in SanaDB selbst -- dort, wo der ganze Rest des Addons es ohnehin
sucht. P.Laden läuft VOR Sp.Laden: will dieser Charakter ein anderes
Profil, wandert SanaDB nach profile und das gewuenschte nach SanaDB.
So steht jedes Profil genau EINMAL in der Datei, und beim Ausloggen
muss nichts getauscht werden.

BIS 0.146 KOSTETE DER WECHSEL EIN /reload. Seit 0.147.0 nicht mehr
(verlangt: "ist es moeglich, das Umschalten von Profilen ohne reload zu
ermoeglichen?"): P.Wechseln tauscht SOFORT -- dieselben Schritte wie
beim Anmelden (Tausch, Klickprofil einhaengen, Speicher laden) -- und
ruft danach, wer sich mit P.BeiWechsel eingetragen hat. Der Neuaufbau
selbst steht in Sana.lua: der Kern kennt die Rahmenmodule nicht.
IM KAMPF wird nur gemerkt und nach dem Kampf getauscht (Kern/Kampf):
ein geschuetzter Knopf laesst sich im Kampf nicht umbauen.

WAS LIEGEN BLEIBT: Rahmen und Aurenbehaelter lassen sich nicht
loeschen. Was das neue Profil nicht hat, wird geleert und versteckt
und bleibt bis zum naechsten /reload als Huelle stehen.

Das Muster stammt aus Profile.lua des eigenen Vorgängers (dort wieder
nach DandersFrames). Uebernommen ist der GEDANKE, nicht die Datei: hier
in Sanas Begriffen, mit Sanas Werteschale und Sanas Riegeln.

IMPORT UND EXPORT OHNE FREMDBIBLIOTHEK
=====================================================================
Der Vorgänger nimmt LibSerialize + LibDeflate. Sana trägt keine
Fremdbibliothek, und seit Retail 11.1.5 / Forever 1.60.1 braucht es
auch keine -- der Client kann es selbst:

    C_EncodingUtil.SerializeCBOR(wert [, optionen])
    C_EncodingUtil.CompressString(text [, methode [, stufe]])
    C_EncodingUtil.EncodeBase64(text [, variante])

und zurück DecodeBase64 -> DecompressString -> DeserializeCBOR.

WAS DABEI SCHIEFGEHEN KANN, und warum hier überall W.Ruf steht:

  * CompressString trägt MayReturnNothing -- es kann NICHTS kommen.
    Ein "or" dahinter faenge das nicht, ein Vergleich würde werfen.
  * SerializeCBOR wirft bei einem Tabellenzyklus und ab 100 Ebenen
    Tiefe. SanaDB hat keine Zyklen, aber eine verdorbene Datenbank
    schon -- und die Fehlermeldung mitten im Anmelden wäre das
    Unangenehmste, was ein Addon tun kann.
  * DeserializeCBOR bekommt beim Import FREMDEN Text. Was dabei
    herauskommt, ist erst einmal gar nichts Bestimmtes: eine Zahl, ein
    Text, eine Tabelle ohne die erwarteten Felder. Darum prüft
    Einfuegen jedes Stück, bevor es etwas ablegt.
  * Ein Client ohne C_EncodingUtil (älter als 11.1.5 bzw. 1.60.1)
    bekommt kein halbes Werkzeug, sondern P.Kann() == false und eine
    Oberfläche, die das sagt.

DER IMPORT SCHREIBT NIE IN DAS AKTIVE PROFIL. Er legt immer ein NEUES
an und nennt den Namen zurück. Wer eine fremde Kette einfuegt, kann
damit nichts verlieren -- und wer sie doch nutzen will, wechselt
danach bewusst hinein.
]==]
local _, S = ...
local P = {}
S.kern.profil = P

local W = S.kern.werte

P.STANDARD = "Standard"
local STANDARD = P.STANDARD

-- Die Fassung des Exportformats. Steigt sie, kann Einfuegen eine
-- ältere Kette noch lesen -- oder sie begründet abweisen.
P.FORMAT = 1

-- Ein Name, der in eine Zeile passt und keine Tabelle sprengt.
P.NAME_MAX = 32

-------------------------------------------------
-- Wer bin ich
--
-- UnitName trägt SecretWhenUnitIdentityRestricted: die Marke steht an
-- der FUNKTION, und ein Geheimwert als Tabellenschlüssel WIRFT. Für
-- "player" ist der Name im Spiel lesbar -- aber "im Spiel lesbar" ist
-- keine Zusage, und ein Addon, das beim Anmelden wirft, ist kaputt.
--
-- Ohne lesbaren Namen gibt es keinen Schlüssel, also auch keine
-- Zuordnung: dieser Charakter bleibt beim Profil, das gerade in
-- SanaDB steht. Das ist der richtige Rückfall -- nicht etwa
-- "Standard", denn das wäre ein stiller Wechsel.
-------------------------------------------------
local function Charakter()
    local name = W.Ruf(UnitName, "player")
    if not W.Lesbar(name) or type(name) ~= "string" or name == "" then
        return nil
    end
    local reich = W.Ruf(GetRealmName)
    if not W.Lesbar(reich) or type(reich) ~= "string" then reich = "" end
    return name .. " - " .. reich
end
P.Charakter = Charakter

-------------------------------------------------
-- Die Datenbank
-------------------------------------------------
local function DB()
    if type(_G.SanaProfile) ~= "table" then _G.SanaProfile = {} end
    local db = _G.SanaProfile
    if type(db.profile) ~= "table" then db.profile = {} end
    if type(db.charaktere) ~= "table" then db.charaktere = {} end
    if type(db.inDB) ~= "string" or db.inDB == "" then db.inDB = STANDARD end
    return db
end
P.DB = DB

-------------------------------------------------
-- JEDER CHARAKTER HAT SEIN EIGENES EINSTELLUNGSPROFIL (0.91.0)
--
-- Verlangt: "wir sollten auch noch charakterbezogene
-- Unitframe-Profile einrichten" -- nach demselben Fund wie bei den
-- Klickprofilen (0.90.2): wer nie etwas gewaehlt hatte, stand auf
-- "Standard", und alle, die darauf standen, teilten sich EINE
-- Einstellung. Was der eine Charakter verschob, verschob er fuer alle.
--
-- EINMAL JE CHARAKTER (db.eigen merkt es), dieselben drei Faelle wie in
-- Kern/Klickprofil.lua:
--   * Der erste Charakter des Kontos behaelt "Standard".
--   * Wer sein Profil mit anderen TEILT, bekommt eine eigene KOPIE.
--   * Ein NEUER Charakter bekommt eine Kopie dessen, was gerade
--     dasteht -- HIER ANDERS ALS BEI DEN KLICKPROFILEN, und mit Grund:
--     die Zauber eines Druiden nuetzen einem Priester nichts, aber das
--     Aussehen der Unitframes will man auf dem neuen Charakter
--     wiederfinden, statt bei den Vorgaben anzufangen. Ab da ist es
--     seins.
--
-- DANACH GILT DIE WAHL DES NUTZERS: wer auf der Seite bewusst das
-- Profil eines anderen Charakters waehlt, teilt es mit ihm.
-------------------------------------------------
local function EigenerName(db, ich)
    local kurz = ich:match("^(.-) %- ") or ich
    local function Frei(name)
        return name ~= "" and name ~= STANDARD and name ~= db.inDB
            and db.profile[name] == nil
    end
    for _, name in ipairs({kurz, ich}) do
        if #name > P.NAME_MAX then name = name:sub(1, P.NAME_MAX) end
        if Frei(name) then return name end
    end
    local grund = kurz:sub(1, P.NAME_MAX - 5)
    for n = 2, 99 do
        local name = grund .. " (" .. n .. ")"
        if Frei(name) then return name end
    end
    return nil
end

local function Geteilt(db, ich, profil)
    for charakter, p in pairs(db.charaktere) do
        if charakter ~= ich and p == profil then return true end
    end
    return false
end

-- Gibt den Namen des Profils, das dieser Charakter tragen soll.
local function EigenesSorgen(db, ich)
    if type(db.eigen) ~= "table" then db.eigen = {} end
    local jetzt = db.charaktere[ich]
    local gibtEs = type(jetzt) == "string" and jetzt ~= ""
        and (jetzt == db.inDB or type(db.profile[jetzt]) == "table")

    if db.eigen[ich] and gibtEs then return jetzt end
    -- EIN NAME, DEN ES NICHT GIBT (ein Tippfehler in der Datei): es
    -- bleibt, was dasteht -- P.Laden faengt das wie bisher. Hier eine
    -- Kopie anzulegen hiesse, aus jedem Schreibfehler ein Profil zu
    -- machen.
    -- (Der Name geht unveraendert zurueck: P.Laden hat den Riegel, der
    -- einen unbekannten Namen auf das Vorhandene zurueckfuehrt.)
    if type(jetzt) == "string" and jetzt ~= "" and not gibtEs then return jetzt end
    if gibtEs and not Geteilt(db, ich, jetzt) then
        db.eigen[ich] = true
        return jetzt
    end
    -- Der erste Charakter des Kontos: "Standard" ist seins.
    if not gibtEs and next(db.charaktere) == nil then
        db.eigen[ich] = true
        return STANDARD
    end

    -- EINE KOPIE: von dem Profil, das er bisher teilte, sonst von dem,
    -- was gerade in SanaDB steht.
    local quellName = gibtEs and jetzt or db.inDB
    local quelle
    if quellName == db.inDB then quelle = _G.SanaDB else quelle = db.profile[quellName] end
    local Sp = S.kern.speicher
    local name = EigenerName(db, ich)
    if not name or type(quelle) ~= "table"
        or type(Sp) ~= "table" or type(Sp.Auffuellen) ~= "function" then
        -- Nichts zu kopieren oder der Speicher fehlt: es bleibt, wie es
        -- war, und beim naechsten Anmelden wird es noch einmal versucht.
        return gibtEs and jetzt or nil
    end
    -- UEBER Auffuellen UND NICHT ZUWEISEN -- sonst teilten sich zwei
    -- Profile eine Tabelle (siehe P.Neu).
    local ziel = {}
    Sp.Auffuellen(ziel, quelle)
    db.profile[name] = ziel
    db.eigen[ich] = true
    return name
end

-- VOR Sp.Laden. Siehe Kopf: hier wird getauscht, nicht kopiert.
function P.Laden()
    local db = DB()
    local ich = Charakter()
    -- Ohne Schlüssel kein Wechsel (siehe Charakter()).
    if not ich then return db.inDB end

    local gewuenscht = EigenesSorgen(db, ich)
    if type(gewuenscht) ~= "string" or gewuenscht == "" then
        gewuenscht = STANDARD
    end
    -- Ein geloeschtes Profil: zurück auf das, was dasteht. NICHT auf
    -- Standard -- sonst würde ein Tippfehler in der Datei die
    -- Einstellungen des Spielers wegschieben.
    if gewuenscht ~= db.inDB and type(db.profile[gewuenscht]) ~= "table" then
        gewuenscht = db.inDB
    end

    if gewuenscht ~= db.inDB then
        -- ERST WEGLEGEN, DANN HOLEN. Umgekehrt stuende das alte Profil
        -- nirgends mehr, wenn die zweite Zeile nicht mehr liefe.
        db.profile[db.inDB] = type(_G.SanaDB) == "table" and _G.SanaDB or {}
        _G.SanaDB = db.profile[gewuenscht] or {}
        db.profile[gewuenscht] = nil
        db.inDB = gewuenscht
    end
    db.charaktere[ich] = gewuenscht
    return db.inDB
end

function P.Aktiv()
    return DB().inDB
end

-- "Standard" zuerst, der Rest alphabetisch. Eine Liste, deren
-- Reihenfolge von pairs abhinge, staende bei jedem Anmelden anders.
function P.Namen()
    local db = DB()
    local liste, dabei = {}, {}
    liste[1] = STANDARD
    dabei[STANDARD] = true
    local rest = {}
    if db.inDB ~= STANDARD then
        rest[#rest + 1] = db.inDB
        dabei[db.inDB] = true
    end
    for name in pairs(db.profile) do
        if not dabei[name] then
            rest[#rest + 1] = name
            dabei[name] = true
        end
    end
    table.sort(rest)
    for _, name in ipairs(rest) do liste[#liste + 1] = name end
    return liste
end

-- Welche Charaktere dieses Profil nutzen, alphabetisch.
function P.Nutzer(name)
    local db = DB()
    local liste = {}
    for charakter, profil in pairs(db.charaktere) do
        if profil == name then liste[#liste + 1] = charakter end
    end
    table.sort(liste)
    return liste
end

local function Vorhanden(name)
    if type(name) ~= "string" then return false end
    local db = DB()
    return name == db.inDB or name == STANDARD
        or type(db.profile[name]) == "table"
end
P.Vorhanden = Vorhanden

-- DIE ROHE DATENBANK EINES PROFILS, ZUM LESEN (0.136.0). Das aktive
-- liegt in SanaDB, jedes andere in SanaProfile.profile. Gebraucht von
-- Rahmen/Eigen.lua: ein eigenes Fenster aus einem ANDEREN Profil holen.
-- Wer hier schreibt, schreibt in ein Profil, das gerade nicht geladen
-- ist -- das tut niemand.
function P.Roh(name)
    if type(name) ~= "string" then return nil end
    local db = DB()
    if name == db.inDB then
        return type(_G.SanaDB) == "table" and _G.SanaDB or nil
    end
    local t = db.profile[name]
    return type(t) == "table" and t or nil
end

-- Zweiter Rückgabewert: WARUM nicht. Ein Fenster, das nur "geht
-- nicht" sagt, lässt den Nutzer raten.
function P.NameGueltig(name)
    if type(name) ~= "string" then return false, "kein Name" end
    name = name:match("^%s*(.-)%s*$") or ""
    if name == "" then return false, "leerer Name" end
    if #name > P.NAME_MAX then
        return false, "länger als " .. P.NAME_MAX .. " Zeichen"
    end
    if Vorhanden(name) then return false, "gibt es schon" end
    return true, name
end

-- Wer nach einem Wechsel neu aufbauen muss, traegt sich hier ein.
-- Gerufen mit (neuerName, alterName), jeder Hoerer fuer sich
-- abgefangen: wirft einer, laufen die anderen.
local hoererWechsel = {}
P.hoererWechsel = hoererWechsel
function P.BeiWechsel(fn)
    if type(fn) ~= "function" then return false end
    hoererWechsel[#hoererWechsel + 1] = fn
    return true
end

-- DER TAUSCH SELBST, ohne Fragen: SanaDB weglegen, das gewuenschte
-- holen, und dann genau die Schritte des Anmeldens (Sana.lua,
-- PLAYER_LOGIN): Klickprofil einhaengen, Speicher laden. Die
-- Reihenfolge ist dieselbe und aus demselben Grund.
local function Tauschen(name)
    local db = DB()
    if name == db.inDB then return true, "schon aktiv" end
    if type(db.profile[name]) ~= "table" then
        -- "Standard" gibt es immer, auch wenn nie etwas darin stand.
        if name ~= STANDARD then return false, "gibt es nicht" end
        db.profile[name] = {}
    end
    local alt = db.inDB
    -- ERST WEGLEGEN, DANN HOLEN -- wie in P.Laden.
    db.profile[alt] = type(_G.SanaDB) == "table" and _G.SanaDB or {}
    _G.SanaDB = db.profile[name]
    db.profile[name] = nil
    db.inDB = name

    local Kl = S.kern.klickprofil
    if type(Kl) == "table" and type(Kl.Laden) == "function" then
        W.Gelingt(Kl.Laden)
    end
    local Sp = S.kern.speicher
    if type(Sp) == "table" and type(Sp.Laden) == "function" then
        W.Gelingt(Sp.Laden)
    end
    for i = 1, #hoererWechsel do pcall(hoererWechsel[i], name, alt) end
    return true, "sofort"
end

-- Wechseln -- SOFORT, im Kampf nach dem Kampf. Der zweite
-- Rueckgabewert sagt, welches von beiden; die Oberflaeche sagt es
-- weiter.
function P.Wechseln(name)
    if not Vorhanden(name) then return false, "gibt es nicht" end
    local db = DB()
    local ich = Charakter()
    if not ich then return false, "der eigene Name ist nicht lesbar" end
    db.charaktere[ich] = name
    if name == db.inDB then return true, "schon aktiv" end

    local Kampf = S.kern.kampf
    if type(Kampf) ~= "table" or type(Kampf.Aufschieben) ~= "function" then
        return Tauschen(name)
    end
    -- EIN Schluessel: wer im Kampf zweimal waehlt, bekommt nach dem
    -- Kampf den LETZTEN Wunsch -- gelesen wird er dann, nicht jetzt.
    local sofort = Kampf.Aufschieben("profil:wechsel", function()
        local wunsch = DB().charaktere[ich]
        if Vorhanden(wunsch) then Tauschen(wunsch) end
    end)
    if sofort then return true, "sofort" end
    return true, "nach dem Kampf"
end

-- Neues Profil: leer (dann greifen beim nächsten Laden Sanas
-- Vorgaben) oder als Kopie einer Vorlage. Danach wird NICHT
-- gewechselt -- das ist ein eigener Schritt, und wer kopiert, will
-- nicht immer gleich hinein.
function P.Neu(name, vorlage)
    local ok, sauber = P.NameGueltig(name)
    if not ok then return false, sauber end
    name = sauber

    local db = DB()
    local quelle = nil
    if vorlage ~= nil then
        if not Vorhanden(vorlage) then return false, "Vorlage gibt es nicht" end
        quelle = (vorlage == db.inDB) and _G.SanaDB or db.profile[vorlage]
    end

    local Sp = S.kern.speicher
    if quelle ~= nil and type(Sp) == "table" and type(Sp.Auffuellen) == "function" then
        -- UEBER Auffüllen UND NICHT ZUWEISEN: eine Zuweisung gäbe
        -- zwei Profile, die sich EINE Tabelle teilen -- wer das eine
        -- ändert, ändert das andere mit. Derselbe Fund wie beim
        -- Vervielfaeltigen der Rahmen (0.8.0).
        local ziel = {}
        Sp.Auffuellen(ziel, quelle)
        db.profile[name] = ziel
    else
        db.profile[name] = {}
    end
    return true, name
end

-- Weder Standard noch das aktive Profil. Charaktere, die es nutzen,
-- fallen beim nächsten Laden auf das zurück, was dann dasteht.
function P.Loeschen(name)
    if type(name) ~= "string" then return false, "kein Name" end
    local db = DB()
    if name == STANDARD then return false, "Standard bleibt" end
    if name == db.inDB then return false, "das aktive Profil bleibt" end
    if type(db.profile[name]) ~= "table" then return false, "gibt es nicht" end
    db.profile[name] = nil
    for charakter, profil in pairs(db.charaktere) do
        if profil == name then
            db.charaktere[charakter] = nil
            -- Wer sein Profil verliert, bekommt beim naechsten
            -- Anmelden wieder ein eigenes (0.91.0).
            if type(db.eigen) == "table" then db.eigen[charakter] = nil end
        end
    end
    return true, name
end

-------------------------------------------------
-- Import und Export
-------------------------------------------------
-- Gefragt wird nach JEDER Funktion, die unten gebraucht wird. Ein
-- Client mit SerializeCBOR, aber ohne CompressString würde sonst auf
-- halbem Weg stehenbleiben -- und der Nutzer sähe eine leere Kette
-- statt einer Auskunft.
local NOETIG = {
    "SerializeCBOR", "DeserializeCBOR",
    "CompressString", "DecompressString",
    "EncodeBase64", "DecodeBase64",
}

function P.Kann()
    local E = _G.C_EncodingUtil
    if type(E) ~= "table" then return false end
    for _, name in ipairs(NOETIG) do
        if type(E[name]) ~= "function" then return false end
    end
    return true
end

-- METHODE UND STUFE, nachgeschlagen statt hingeschrieben.
--
-- Dieselbe Haltung wie bei Enum.StatusBarInterpolation in
-- Module/Lebensbalken: ein Client ohne diese Aufzählung bekommt nil,
-- und dann greifen die Vorgaben von C_EncodingUtil -- eine
-- hingeschriebene 0 oder 2 wäre auf so einem Client eine Zahl ohne
-- Bedeutung.
--
-- DIE METHODE AUSDRUECKLICH, auf BEIDEN Seiten: die Doku zu
-- DecompressString nennt keinen Vorgabewert für sie und sagt
-- zugleich, dass es dieselbe sein MUSS wie beim Verdichten
-- (warcraft.wiki.gg, API:C_EncodingUtil.DecompressString). Deflate
-- ist ohnehin die Vorgabe von CompressString -- Ketten aus 0.32.0
-- bleiben damit lesbar.
--
-- DIE STUFE: OptimizeForSize. Gemessen an einem echten Profil von
-- 38 kB ergibt sie 4028 statt 4168 Zeichen -- 3,4 Prozent, kein
-- Sprung. Sie kostet aber nichts, was hier zählt: ein Export
-- passiert einmal auf Knopfdruck, und niemand wartet darauf.
local function Methode()
    local E = _G.Enum
    local t = (type(E) == "table") and E.CompressionMethod or nil
    return (type(t) == "table") and t.Deflate or nil
end

local function Stufe()
    local E = _G.Enum
    local t = (type(E) == "table") and E.CompressionLevel or nil
    return (type(t) == "table") and t.OptimizeForSize or nil
end
P.Methode, P.Stufe = Methode, Stufe

-- Ein Schritt der Kette. Gibt nil, sobald etwas nicht herauskommt --
-- und zwar BEVOR der nächste Schritt damit rechnet. Das gilt für
-- CompressString UND DecompressString: beide tragen
-- MayReturnNothing.
local function Schritt(fn, ...)
    local wert = W.Ruf(fn, ...)
    if not W.Lesbar(wert) then return nil end
    if type(wert) ~= "string" or wert == "" then return nil end
    return wert
end

-- Die Kette eines Profils. name == nil heißt "das aktive".
function P.Exportieren(name)
    if not P.Kann() then return nil, "dieser Client kann es nicht" end
    local db = DB()
    name = name or db.inDB
    if not Vorhanden(name) then return nil, "gibt es nicht" end

    local daten = (name == db.inDB) and _G.SanaDB or db.profile[name]
    if type(daten) ~= "table" then return nil, "keine Daten" end

    local E = _G.C_EncodingUtil
    local paket = {
        format = P.FORMAT,
        addon = S.NAME,
        name = name,
        daten = daten,
    }

    -- ignoreSerializationErrors: eine verdorbene SanaDB soll eine
    -- unvollstaendige Kette geben und keinen Fehler mitten im Fenster.
    local roh = Schritt(E.SerializeCBOR, paket, {ignoreSerializationErrors = true})
    if not roh then return nil, "nicht zu verpacken" end
    local eng = Schritt(E.CompressString, roh, Methode(), Stufe())
    if not eng then return nil, "nicht zu verdichten" end
    local kette = Schritt(E.EncodeBase64, eng)
    if not kette then return nil, "nicht zu kodieren" end
    return kette
end

-- Aus einer Kette ein NEUES Profil. Nie in das aktive hinein (siehe
-- Kopf). Gibt den vergebenen Namen zurück.
function P.Einfuegen(kette)
    if not P.Kann() then return nil, "dieser Client kann es nicht" end
    if type(kette) ~= "string" then return nil, "keine Zeichenkette" end
    -- Leerzeichen und Zeilenumbrueche kommen beim Einfuegen aus der
    -- Zwischenablage fast immer mit.
    kette = kette:gsub("%s+", "")
    if kette == "" then return nil, "leer" end

    local E = _G.C_EncodingUtil
    local eng = Schritt(E.DecodeBase64, kette)
    if not eng then return nil, "keine gültige Kette" end
    local roh = Schritt(E.DecompressString, eng, Methode())
    if not roh then return nil, "nicht zu entpacken" end

    -- HIER KOMMT FREMDES HEREIN. Was DeserializeCBOR gibt, ist erst
    -- einmal gar nichts Bestimmtes.
    local paket = W.Ruf(E.DeserializeCBOR, roh)
    if not W.Lesbar(paket) or type(paket) ~= "table" then
        return nil, "nicht zu lesen"
    end
    if type(paket.daten) ~= "table" then return nil, "keine Einstellungen" end
    local format = paket.format
    if type(format) ~= "number" or format > P.FORMAT then
        return nil, "aus einer neueren Fassung"
    end

    local wunsch = paket.name
    if type(wunsch) ~= "string" or wunsch == "" then wunsch = "Import" end
    wunsch = wunsch:gsub("%s+", " "):match("^%s*(.-)%s*$") or "Import"
    if wunsch == "" then wunsch = "Import" end
    if #wunsch > P.NAME_MAX then wunsch = wunsch:sub(1, P.NAME_MAX) end

    -- Einen freien Namen suchen statt abzuweisen: wer zweimal
    -- dieselbe Kette einfuegt, will zwei Profile und keine
    -- Fehlermeldung.
    local name = wunsch
    local n = 2
    while Vorhanden(name) do
        local anhang = " (" .. n .. ")"
        name = wunsch:sub(1, P.NAME_MAX - #anhang) .. anhang
        n = n + 1
        if n > 99 then return nil, "zu viele gleichnamige Profile" end
    end

    DB().profile[name] = paket.daten
    return name
end

-------------------------------------------------
-- DAS PRESET (0.81.0)
--
-- Verlangt: "mein aktuelles Profil, das auch nicht durch ein Reset
-- oder Löschen der SavedVariables gelöscht [wird], es soll als
-- Initialprofil mitgeliefert werden" -- damit neue Anwender "erstmal
-- das Preset laden, um etwas Brauchbares an der Hand zu haben".
--
-- Es steht in Kern/Preset.lua, einer Addon-Datei (gebaut von
-- Werkzeug-preset.lua aus den SavedVariables des Autors) -- NICHT in
-- der Datenbank. Darum ueberlebt es jeden Reset.
--
-- GELADEN WIRD ES WIE EIN IMPORT: als NEUES Profil, nie ueber das
-- aktive. Wer das Preset ausprobiert, verliert damit nichts, und wer
-- es zerlegt hat, laedt es noch einmal -- als "Preset (2)". Danach
-- wird fuer DIESEN Charakter dorthin gewechselt; wie jeder Wechsel
-- wirkt das beim naechsten /reload.
--
-- DIE KLICKBELEGUNG IST NICHT DABEI: sie gehoert dem Klickprofil des
-- Charakters und bleibt, wie sie ist.
-------------------------------------------------

-- DAS EIGENE PRESET (0.84.0). Verlangt: "einen Schalter als Text-Option,
-- um das Preset neu zu schreiben" -- /sana preset schreiben.
--
-- EIN ADDON KANN SEINE EIGENEN DATEIEN NICHT SCHREIBEN. Kern/Preset.lua
-- aendert sich aus dem Spiel heraus also nie. Der Befehl legt den Stand
-- deshalb KONTOWEIT in die Datenbank (SanaProfile.preset); von da an ist
-- DAS das Preset dieses Kontos, und das mitgelieferte tritt zurueck.
-- Werkzeug-preset.lua nimmt genau diesen Eintrag, wenn es die
-- mitgelieferte Datei neu baut -- erst damit ueberlebt der neue Stand
-- auch geloeschte SavedVariables und kommt zu anderen Anwendern.
--
-- WAS HINEINKOMMT: dasselbe wie im Werkzeug, und aus demselben Grund
-- (siehe dort). Die Liste steht hier ein zweites Mal, weil das Werkzeug
-- ausserhalb des Spiels laeuft; profil_dry haelt beide gleich.
P.PRESET_TEILE = {"vorlagen", "rahmen", "gruppe", "gruppenziel",
                  "gruppenbegleiter", "gruppentanks", "boss", "eigen",
                  "charaktere",
                  "deckkraft", "reichweite"}

local function Tief(t)
    if type(t) ~= "table" then return t end
    local n = {}
    for k, v in pairs(t) do n[k] = Tief(v) end
    return n
end

local function Eigenes()
    local e = DB().preset
    if type(e) == "table" and type(e.daten) == "table" then return e end
    return nil
end

-- Schreibt das aktive Profil als Preset dieses Kontos. Gibt den Stand
-- zurueck, oder nil und den Grund.
function P.PresetSchreiben()
    local db = _G.SanaDB
    if type(db) ~= "table" then return nil, "keine Einstellungen" end
    local daten = {}
    for _, k in ipairs(P.PRESET_TEILE) do daten[k] = Tief(db[k]) end
    for _, r in pairs(type(daten.rahmen) == "table" and daten.rahmen or {}) do
        if type(r) == "table" then
            -- NUR DIE BELEGUNG, NICHT IHRE VERERBUNG (0.168.31). Bis
            -- 0.168.30 flog "erbt.klick" mit hinaus, die Merker
            -- "klickGelegt" und "erbeGelegt" aber blieben -- wer das
            -- Preset lud, hatte Begleiter, Tanks und eigene Fenster
            -- ohne das Erbe der Gruppe (Kern/Speicher.lua,
            -- KlickErbeHeilen). Wer von wem erbt, ist Aufbau und
            -- nennt keinen Zauber.
            r.klick = nil
        end
    end
    if type(daten.reichweite) == "table" then daten.reichweite.zauber = nil end
    local stand = W.Ruf(_G.date, "%Y-%m-%d %H:%M")
    if type(stand) ~= "string" then stand = "?" end
    DB().preset = {name = "Preset", stand = stand, daten = daten}
    return stand
end

-- Nimmt das eigene wieder weg: es gilt wieder das mitgelieferte.
function P.PresetVerwerfen()
    if not Eigenes() then return false end
    DB().preset = nil
    return true
end

-- Was als Preset gilt: {name =, stand =, eigen =} oder nil, wenn weder
-- ein eigenes da ist noch die Datei etwas Brauchbares traegt.
function P.Preset()
    local e = Eigenes()
    if e then
        return {name = "Preset", eigen = true,
            stand = type(e.stand) == "string" and e.stand or nil}
    end
    local pr = S.kern.preset
    if type(pr) ~= "table" or type(pr.Daten) ~= "function" then return nil end
    local name = pr.name
    if type(name) ~= "string" or name == "" then name = "Preset" end
    return {name = name, stand = type(pr.stand) == "string" and pr.stand or nil}
end

-- Legt das Preset als neues Profil an und waehlt es fuer diesen
-- Charakter. Gibt den Namen zurueck, oder nil und den Grund.
function P.PresetLaden()
    local info = P.Preset()
    if not info then return nil, "kein Preset mitgeliefert" end
    local daten
    if info.eigen then
        -- EINE KOPIE: das geladene Profil darf das Preset nicht
        -- veraendern, und zwei geladene teilen sich nichts.
        daten = Tief(Eigenes().daten)
    else
        -- W.Ruf: die Datei ist erzeugt, nicht geschrieben -- ein Fehler
        -- darin soll eine Meldung auf der Seite sein und kein Lua-Fehler.
        daten = W.Ruf(S.kern.preset.Daten)
    end
    if type(daten) ~= "table" then return nil, "das Preset ist nicht zu lesen" end

    local wunsch = info.name
    if #wunsch > P.NAME_MAX then wunsch = wunsch:sub(1, P.NAME_MAX) end
    local name = wunsch
    local n = 2
    while Vorhanden(name) do
        local anhang = " (" .. n .. ")"
        name = wunsch:sub(1, P.NAME_MAX - #anhang) .. anhang
        n = n + 1
        if n > 99 then return nil, "zu viele gleichnamige Profile" end
    end

    DB().profile[name] = daten
    local ok, grund = P.Wechseln(name)
    if not ok then
        -- Angelegt ist es; nur der Wechsel ging nicht (der eigene Name
        -- ist nicht lesbar). Dann steht es zur Wahl in der Liste.
        return name, grund
    end
    return name
end

-------------------------------------------------
-- Bericht: /sana profil
-------------------------------------------------
function P.Bericht()
    local db = DB()
    local z = {}
    z[#z + 1] = "Aktiv: " .. tostring(db.inDB)
    z[#z + 1] = "Dieser Charakter: " .. tostring(Charakter() or "nicht lesbar")
    z[#z + 1] = "Jeder Charakter hat sein eigenes Profil; geteilt wird nur,"
        .. " was auf der Seite bewusst gewählt ist."
    do
        local pr = P.Preset()
        z[#z + 1] = "Preset: " .. (pr and ((pr.eigen and "eigenes" or "mitgeliefert") .. " (\"" .. pr.name
            .. "\", Stand " .. tostring(pr.stand or "?") .. ")")
            or "keines")
    end
    z[#z + 1] = "Import/Export: " .. (P.Kann() and "ja (C_EncodingUtil)"
        or "nein -- dieser Client hat C_EncodingUtil nicht")
    for _, name in ipairs(P.Namen()) do
        local nutzer = P.Nutzer(name)
        z[#z + 1] = "  " .. name
            .. (name == db.inDB and "  [in SanaDB]" or "")
            .. (#nutzer > 0 and ("  <- " .. table.concat(nutzer, ", ")) or "")
    end
    return z
end

return P
