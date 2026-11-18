--[==[
Klickprofile: die Klickbelegung je Charakter, ohne /reload.

SEIT 0.90.2 HAT JEDER CHARAKTER SEIN EIGENES PROFIL -- siehe den
Abschnitt vor Kl.Laden. Was unten ueber "Standard" als gemeinsamen
Rueckfall steht, gilt nur noch fuer einen Charakter, dessen Name nicht
zu lesen ist.

WARUM ES DIESE DATEI GIBT
=====================================================================
Verlangt war "charakterbasierte Klickzauberprofile". Bis 0.37.0 stand
die Belegung unter

    SanaDB["rahmen"][<rahmen>]["klick"]["liste"]

also mitten im Einstellungsprofil. Zwei Charaktere mit demselben
Aussehen mussten darum ZWEI VOLLSTAENDIGE Profile haben, nur weil der
eine Erneuerung auf die mittlere Maustaste legt und der andere
Nachwachsen. Und ein Wechsel kostete ein /reload.

WAS VORHER GEPRUEFT WURDE: KANN DER CLIENT DAS SCHON SELBST?
=====================================================================
Er kann es fast. C_ClickBindings hat einen Profilbegriff --
GetProfileInfo, SetProfileByInfo, ResetCurrentProfile
(ClickBindingsDocumentation.lua, in BEIDEN Quellbaeumen gleich), und
Blizzards eigene Oberfläche liest ihn neu, sobald die Spezialisierung
wechselt (Blizzard_ClickBindingUI.lua:625). Der Server führt also
schon etwas Aehnliches.

Nur: es gibt dort GENAU EIN Profil -- "das aktuelle". Die API kann es
lesen, setzen und zurücksetzen, aber nicht benennen, nicht auflisten
und keine zweite Belegung daneben halten. Was verlangt war, sind
mehrere BENANNTE Belegungen mit einer Wahl je Charakter; dafür trägt
der Client nichts. Dazu kommt, dass Sana gar nicht über
C_ClickBindings wirkt, sondern über eigene Attribute am eigenen Knopf
(der Grund steht in Klick/Klickzauber.lua).

Also eigener Speicher -- aber die Form ist die des Clients: eine Wahl
je Charakter.

DER ENTWURF: EINE GETEILTE TABELLE, KEINE KOPIE
=====================================================================
Gespeichert wird im schon vorhandenen SanaProfile (accountweit), unter
einem eigenen Schlüssel:

    SanaProfile.klick = {
        profile    = { [Name] = { [rahmen] = <die klick-Tabelle> } },
        charaktere = { ["Name - Realm"] = Name },
        aktiv      = <Name>,   -- reine Auskunft, bei jedem Laden neu
    }

UND DIE TABELLE DES AKTIVEN PROFILS IST DIESELBE wie die in SanaDB:

    SanaProfile.klick.profile[aktiv][rahmen] == SanaDB.rahmen[rahmen].klick

Nicht gleich -- DIESELBE. Darum muss nichts abgeglichen werden: jedes
Sp.Setzen, jedes Z.Hinzufuegen, jedes Z.Uebernehmen schreibt in eine
Tabelle, und die liegt in beiden Sichten. Ein Abgleich wäre die
zweite Wahrheit (Regel 11), und zwar die, die man erst Wochen später
bemerkt.

BEIM SPEICHERN ZERFAELLT DIE TEILUNG, und das ist in Ordnung: WoW
schreibt jede SavedVariable für sich und damit den Inhalt zweimal.
Nach dem Anmelden stehen also zwei INHALTSGLEICHE Tabellen da, und
Kl.Laden legt die Teilung wieder an. Verloren geht dabei nichts, weil
beide Seiten dasselbe tragen.

DIE WANDERUNG -- was heute dasteht, IST "Standard"
=====================================================================
Beim ersten Anmelden nach diesem Umbau gibt es noch kein Klickprofil.
Dann wird die Belegung, die in SanaDB steht, zum Profil "Standard" --
durch UEBERNAHME DER TABELLEN SELBST, nicht durch Kopie. Der Nutzer
merkt vom Umbau nichts, und niemand verliert eine Zeile.

WER GEWINNT, WENN SICH BEIDE PROFILARTEN WIDERSPRECHEN
=====================================================================
Das Klickprofil. Ein Einstellungsprofil trägt in seinen rahmen-
Abschnitten weiter einen "klick"-Teil -- es ist ja dieselbe Datenbank
--, aber beim Anmelden legt Kl.Laden die Tabellen des Klickprofils
darüber. Wer also ein fremdes Einstellungsprofil einfuegt, bekommt
dessen Aussehen und BEHAELT die eigene Belegung. Das ist Absicht: eine
Tastenbelegung ist Muskelgedaechtnis, und sie still gegen eine fremde
zu tauschen wäre das Unfreundlichste, was ein Import tun kann. Die
Seite sagt es in einem Satz, damit niemand sucht.

DER WECHSEL BRAUCHT KEIN /reload, anders als bei den
Einstellungsprofilen. Der Grund ist der Unterschied der beiden
Aufgaben: ein Einstellungsprofil ändert Vorlagen, Indikatoren und
Knopfmasse, also GEBAUTE Dinge. Eine Klickbelegung ist nichts als eine
Handvoll Attribute am fertigen Knopf, und die setzt Z.AlleAnwenden
neu -- im Kampf aufgeschoben, wie jedes Attribut in Sana.

NICHT JE SPEZIALISIERUNG, jedenfalls noch nicht. Verlangt war
"charakterbasiert", und das ist es. Der Weg dahin stuende offen:
C_SpecializationInfo.GetSpecialization und
PLAYER_SPECIALIZATION_CHANGED gibt es, Blizzards eigene Oberfläche
hoert darauf. Es wäre ein zweiter Schlüssel neben dem Charakter --
und eine Frage, die niemand gestellt hat.
]==]
local _, S = ...
local Kl = {}
S.kern.klickprofil = Kl

local W = S.kern.werte

Kl.STANDARD = "Standard"
local STANDARD = Kl.STANDARD

Kl.NAME_MAX = 32

-------------------------------------------------
-- Wer bin ich
--
-- UEBER Kern/Profil.lua UND ZUR AUFRUFZEIT. Der Charakterschluessel
-- muss derselbe sein wie dort -- zwei Zaehlweisen für "wer bin ich"
-- wären zwei Wahrheiten, und sie fielen erst auf einem Realm mit
-- Umlaut auf. Zur Aufrufzeit gefragt, damit diese Datei nicht von der
-- Ladereihenfolge der TOC abhängt (Regel 5).
--
-- Ohne lesbaren Namen gibt es keinen Schlüssel: dann bleibt dieser
-- Charakter bei "Standard" statt still irgendwohin zu fallen.
-------------------------------------------------
local function Charakter()
    local P = S.kern.profil
    if type(P) ~= "table" or type(P.Charakter) ~= "function" then
        return nil
    end
    local ich = P.Charakter()
    return (type(ich) == "string" and ich ~= "") and ich or nil
end
Kl.Charakter = Charakter

-------------------------------------------------
-- Der Speicher
--
-- NEBEN den Einstellungsprofilen in derselben SavedVariable, nicht in
-- einer dritten: SanaProfile steht schon in beiden TOC, und eine
-- dritte Datei hätte denselben Inhalt mit einem weiteren Namen.
-------------------------------------------------
local function DB()
    if type(_G.SanaProfile) ~= "table" then _G.SanaProfile = {} end
    local p = _G.SanaProfile
    if type(p.klick) ~= "table" then p.klick = {} end
    local db = p.klick
    if type(db.profile) ~= "table" then db.profile = {} end
    if type(db.charaktere) ~= "table" then db.charaktere = {} end
    if type(db.aktiv) ~= "string" or db.aktiv == "" then db.aktiv = STANDARD end
    return db
end
Kl.DB = DB

-- Die sechs Rahmennamen. UEBER Sp.RAHMEN und nicht hingeschrieben:
-- ein siebter Rahmen soll hier nichts kosten.
--
-- OHNE DIE EIGENEN FENSTER (0.147.0). Ihre Belegung haengt nicht an den
-- Klickprofilen (Rahmen/Eigen.lua, Kopf) -- beim Anmelden ergibt sich
-- das von selbst, weil Kl.Laden laeuft, BEVOR sie sich anmelden. Seit
-- der Profilwechsel ohne /reload laeuft, stehen sie beim Einhaengen
-- aber schon in Sp.RAHMEN: ein Klickprofil bekaeme dann eine Tabelle
-- fuer "eigen1", und ein Wechsel des Klickprofils legte dem Fenster
-- eine leere Belegung unter.
local function Rahmen()
    local Sp = S.kern.speicher
    local l = (type(Sp) == "table") and Sp.RAHMEN or nil
    if type(l) ~= "table" then return {} end
    local eigen = Sp.EIGEN
    if type(eigen) ~= "table" or next(eigen) == nil then return l end
    local fest = {}
    for _, name in ipairs(l) do
        if not eigen[name] then fest[#fest + 1] = name end
    end
    return fest
end

-- Der Rahmenabschnitt in SanaDB, angelegt wenn nötig.
--
-- AUF _G.SanaDB UND NICHT AUF Sp.db: Kl.Laden läuft VOR Sp.Laden
-- (siehe Sana.lua), und Sp.db ist dann noch nil. Ein Zugriff über
-- Sp.Rahmenteil würde Sp.Laden mitten im Tausch anstossen -- also
-- genau die Reihenfolge brechen, die der Tausch braucht.
local function Abschnitt(rahmen)
    if type(_G.SanaDB) ~= "table" then _G.SanaDB = {} end
    local db = _G.SanaDB
    if type(db["rahmen"]) ~= "table" then db["rahmen"] = {} end
    local alle = db["rahmen"]
    if type(alle[rahmen]) ~= "table" then alle[rahmen] = {} end
    return alle[rahmen]
end

-- Was JETZT in SanaDB steht, je Rahmen -- die Tabellen SELBST.
local function Ernten()
    local p = {}
    for _, rahmen in ipairs(Rahmen()) do
        local r = Abschnitt(rahmen)
        if type(r["klick"]) ~= "table" then r["klick"] = {} end
        p[rahmen] = r["klick"]
    end
    return p
end

-- Die Tabellen eines Profils in SanaDB hineinzeigen lassen.
--
-- HIER ENTSTEHT DIE TEILUNG, und sie ist die ganze Datei. Eine Kopie
-- statt der Zuweisung wäre der naheliegende Griff und der falsche:
-- danach schriebe die Oberfläche in die Kopie, und das Profil
-- behielte den Stand von vorhin.
local function Legen(p)
    if type(p) ~= "table" then return false end
    for _, rahmen in ipairs(Rahmen()) do
        if type(p[rahmen]) ~= "table" then p[rahmen] = {} end
        Abschnitt(rahmen)["klick"] = p[rahmen]
    end
    return true
end

-------------------------------------------------
-- Ein frischer Satz Tabellen, je Rahmen einer
--
-- quelle == nil heißt NICHT LEER. Eine Belegung ohne Zeilen hiesse:
-- ein Klick auf den Rahmen tut nichts -- nicht einmal den Charakter
-- wählen. Darum die zwei Vorgabezeilen, und zwar über
-- Sp.KlickVorgabe: dort stehen sie EINMAL, und ein zweiter Satz hier
-- wäre der nächste, der auseinanderlaeuft (Regel 11).
--
-- MIT QUELLE: je Rahmen eine NEUE Tabelle, je Zeile eine neue, über
-- Sp.Auffuellen. Eine Zuweisung gäbe zwei Profile auf EINER Tabelle
-- -- derselbe Fund wie beim Vervielfaeltigen der Rahmen (0.8.0) und
-- bei P.Neu (0.32.0).
-------------------------------------------------
local function Frisch(quelle)
    local Sp = S.kern.speicher
    if type(Sp) ~= "table" or type(Sp.Auffuellen) ~= "function" then
        return nil
    end
    local neu = {}
    for _, rahmen in ipairs(Rahmen()) do
        local k = {}
        if type(quelle) == "table" and type(quelle[rahmen]) == "table" then
            Sp.Auffuellen(k, quelle[rahmen])
        elseif type(Sp.KlickVorgabe) == "function" then
            -- KlickVorgabe erwartet den RAHMENABSCHNITT und sieht
            -- darin "klick" an. Eine Hülle dafür ist eine Zeile.
            Sp.KlickVorgabe({["klick"] = k})
        end
        neu[rahmen] = k
    end
    return neu
end

-------------------------------------------------
-- "Standard" muss es geben, und hier entsteht er
--
-- DIE WANDERUNG: was in SanaDB steht, IST Standard -- durch
-- UEBERNAHME der Tabellen, nicht durch Kopie. Der Nutzer merkt vom
-- Umbau nichts, und niemand verliert eine Zeile.
--
-- DER RIEGEL DAVOR: übernommen wird nur, wenn Standard auch das
-- aktive ist. Stuende in einer von Hand bearbeiteten Datei ein
-- anderer Name als aktiv, ohne dass es Standard gibt, machte die
-- Uebernahme aus den Tabellen des aktiven Profils ZUGLEICH den
-- Standard -- zwei Profile auf einer Tabelle, also genau der Fehler,
-- den diese Datei sonst überall vermeidet. Dann lieber frische
-- Vorgabezeilen.
-------------------------------------------------
-- KEIN "a and b or c" HIER. Zweimal hat diese Kette in Sana schon
-- still das Falsche gegeben (Kern/Aussehen.lua und Oberfläche/
-- Stil.lua, beide 0.35.0). Ein if ist eine Zeile mehr und keine
-- Frage mehr.
local function StandardSorgen(db)
    if type(db.profile[STANDARD]) == "table" then return end
    if db.aktiv == STANDARD then
        db.profile[STANDARD] = Ernten()
    else
        db.profile[STANDARD] = Frisch(nil) or {}
    end
end

-------------------------------------------------
-- Laden: NACH Kern/Profil.lua, VOR Kern/Speicher.lua
--
-- Nach dem Profil, weil erst dann die richtige SanaDB dasteht; vor
-- dem Speicher, weil der die Vorgaben in die Tabellen zieht, die
-- hier eingehaengt werden -- eine frische Belegung bekommt so ihre
-- zwei Vorgabezeilen auf dem gewöhnlichen Weg und nicht auf einem
-- zweiten.
-------------------------------------------------
-------------------------------------------------
-- JEDER CHARAKTER HAT SEIN EIGENES KLICKPROFIL (0.90.2)
--
-- Gemeldet: "ich habe mir einen neuen Charakter erstellt und
-- Click-casting-Zuweisungen erstellt (ist ein Priester), dieses Profil
-- hat die des anderen Charakters überschrieben -- das
-- Click-casting-Profil muss immer charakterbezogen sein".
--
-- Bis 0.90.1 fiel jeder Charakter ohne eigene Wahl auf "Standard" --
-- und weil die Tabelle des aktiven Profils DIESELBE ist wie die, in
-- die die Seite schreibt, schrieb der Priester in die Belegung des
-- Druiden. "Charakterbasiert" hiess bis dahin nur: je Charakter eine
-- WAHL. Verlangt ist: je Charakter eine BELEGUNG.
--
-- EINMAL JE CHARAKTER (db.eigen merkt es):
--   * Ein NEUER Charakter bekommt ein frisches Profil mit den
--     Vorgabezeilen -- nicht die Zauber einer anderen Klasse.
--     (Der allererste des Kontos behaelt "Standard".)
--   * Einer, der sein Profil mit anderen TEILT (alle, die vor 0.90.2
--     angemeldet waren, stehen auf "Standard"), bekommt eine eigene
--     KOPIE davon. Er verliert nichts, und was er danach aendert,
--     trifft keinen anderen mehr.
--   * Einer, der sein Profil allein hat, behaelt es.
--
-- DANACH GILT DIE WAHL DES NUTZERS. Wer auf der Seite bewusst das
-- Profil eines anderen Charakters waehlt, teilt es mit ihm -- das ist
-- dann seine Entscheidung und wird nicht beim naechsten Anmelden
-- wieder getrennt.
-------------------------------------------------
-- Der Name des eigenen Profils: der Charaktername; ist der vergeben
-- (derselbe Name auf einem zweiten Realm), der ganze Schluessel.
local function EigenerName(db, ich)
    local kurz = ich:match("^(.-) %- ") or ich
    local wahl = {kurz, ich}
    for _, name in ipairs(wahl) do
        if #name > Kl.NAME_MAX then name = name:sub(1, Kl.NAME_MAX) end
        if name ~= "" and name ~= STANDARD and db.profile[name] == nil then
            return name
        end
    end
    local grund = kurz:sub(1, Kl.NAME_MAX - 5)
    for n = 2, 99 do
        local name = grund .. " (" .. n .. ")"
        if db.profile[name] == nil then return name end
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
        and type(db.profile[jetzt]) == "table"

    -- Schon einmal geregelt, und das Profil gibt es noch: die Wahl gilt.
    if db.eigen[ich] and gibtEs then return jetzt end
    -- Allein auf seinem Profil: es IST schon seines.
    if gibtEs and not Geteilt(db, ich, jetzt) then
        db.eigen[ich] = true
        return jetzt
    end

    -- DER ERSTE CHARAKTER DES KONTOS behaelt "Standard": es ist die
    -- Belegung, die schon da ist (die Wanderung aus der Zeit vor den
    -- Klickprofilen), und niemand sonst steht darauf. Ihm ein leeres
    -- Profil hinzustellen, hiesse: nach dem Update sind die
    -- Zuweisungen weg.
    if not gibtEs and next(db.charaktere) == nil then
        db.eigen[ich] = true
        return STANDARD
    end

    local name = EigenerName(db, ich)
    local neu = name and Frisch(gibtEs and db.profile[jetzt] or nil) or nil
    if type(neu) ~= "table" then
        -- Der Speicher ist nicht zu haben: dann bleibt es, wie es war,
        -- und beim naechsten Anmelden wird es noch einmal versucht.
        return gibtEs and jetzt or STANDARD
    end
    db.profile[name] = neu
    db.eigen[ich] = true
    return name
end

function Kl.Laden()
    local db = DB()
    StandardSorgen(db)

    local ich = Charakter()
    local gewuenscht
    if ich then
        gewuenscht = EigenesSorgen(db, ich)
    else
        -- OHNE LESBAREN NAMEN gibt es keinen Schluessel, also auch
        -- kein eigenes Profil: Standard, wie bisher.
        gewuenscht = STANDARD
    end

    Legen(db.profile[gewuenscht])
    db.aktiv = gewuenscht
    if ich then db.charaktere[ich] = gewuenscht end
    return gewuenscht
end

function Kl.Aktiv()
    return DB().aktiv
end

-- "Standard" zuerst, der Rest alphabetisch -- dieselbe Ordnung wie
-- bei den Einstellungsprofilen, damit die Liste nicht bei jedem
-- Anmelden anders steht.
function Kl.Namen()
    local db = DB()
    local liste = {STANDARD}
    local rest = {}
    for name in pairs(db.profile) do
        if name ~= STANDARD then rest[#rest + 1] = name end
    end
    table.sort(rest)
    for _, name in ipairs(rest) do liste[#liste + 1] = name end
    return liste
end

function Kl.Nutzer(name)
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
    if name == STANDARD then return true end
    return type(DB().profile[name]) == "table"
end
Kl.Vorhanden = Vorhanden

-- Zweiter Rückgabewert: WARUM nicht.
function Kl.NameGueltig(name)
    if type(name) ~= "string" then return false, "kein Name" end
    name = name:match("^%s*(.-)%s*$") or ""
    if name == "" then return false, "leerer Name" end
    if #name > Kl.NAME_MAX then
        return false, "länger als " .. Kl.NAME_MAX .. " Zeichen"
    end
    if Vorhanden(name) then return false, "gibt es schon" end
    return true, name
end

-------------------------------------------------
-- Ein neues Klickprofil
--
-- Ohne Vorlage: die Vorgabezeilen. Mit Vorlage: eine Kopie, die mit
-- ihr keine Tabelle teilt. Beides macht Frisch oben.
--
-- DANACH WIRD NICHT GEWECHSELT -- das ist ein eigener Schritt, wie
-- bei den Einstellungsprofilen. Wer kopiert, will nicht immer gleich
-- hinein.
-------------------------------------------------
function Kl.Neu(name, vorlage)
    local ok, sauber = Kl.NameGueltig(name)
    if not ok then return false, sauber end
    name = sauber

    local db = DB()
    StandardSorgen(db)
    local quelle = nil
    if vorlage ~= nil then
        if not Vorhanden(vorlage) then return false, "Vorlage gibt es nicht" end
        quelle = db.profile[vorlage]
        if type(quelle) ~= "table" then return false, "Vorlage ist leer" end
    end

    local neu = Frisch(quelle)
    if type(neu) ~= "table" then
        return false, "der Speicher ist nicht zu haben"
    end
    db.profile[name] = neu
    return true, name
end

-- Weder Standard noch das aktive. Charaktere, die es nutzen, bekommen
-- beim nächsten Laden ein frisches eigenes (Kl.Laden, 0.90.2).
function Kl.Loeschen(name)
    if type(name) ~= "string" then return false, "kein Name" end
    local db = DB()
    if name == STANDARD then return false, "Standard bleibt" end
    if name == db.aktiv then return false, "das aktive Profil bleibt" end
    if type(db.profile[name]) ~= "table" then return false, "gibt es nicht" end
    db.profile[name] = nil
    for charakter, profil in pairs(db.charaktere) do
        if profil == name then db.charaktere[charakter] = nil end
    end
    return true, name
end

-------------------------------------------------
-- Wechseln -- SOFORT, ohne /reload
--
-- Zwei Schritte, und in dieser Reihenfolge: erst die Tabellen
-- umhaengen, dann die Attribute neu setzen. Umgekehrt setzte
-- Z.AlleAnwenden noch die alte Belegung.
--
-- Z.AlleAnwenden zur AUFRUFZEIT geholt (S.klick lädt nach Kern) und
-- über W.Gelingt: ein Fenster, das beim Wechseln wirft, wäre
-- schlimmer als eine Belegung, die erst beim nächsten Anmelden
-- greift. Im Kampf schiebt Kern/Kampf.lua das Setzen auf -- die
-- Oberfläche zeigt dann schon das neue Profil, die Knöpfe tragen
-- es nach dem Kampf. Dasselbe Verhalten wie bei jeder anderen
-- Einstellung in Sana.
-------------------------------------------------
function Kl.Wechseln(name)
    if not Vorhanden(name) then return false, "gibt es nicht" end
    local db = DB()
    StandardSorgen(db)
    local ich = Charakter()
    if ich then db.charaktere[ich] = name end

    if name == db.aktiv then return true, "schon aktiv" end
    if type(db.profile[name]) ~= "table" then return false, "gibt es nicht" end
    if not Legen(db.profile[name]) then return false, "nicht einzuhängen" end
    db.aktiv = name

    local Z = S.klick
    if type(Z) == "table" and type(Z.AlleAnwenden) == "function" then
        W.Gelingt(Z.AlleAnwenden)
    end
    return true, "sofort"
end

-------------------------------------------------
-- Bericht: /sana klickprofil
-------------------------------------------------
function Kl.Bericht()
    local db = DB()
    local z = {}
    z[#z + 1] = "Aktiv: " .. tostring(db.aktiv)
    z[#z + 1] = "Dieser Charakter: " .. tostring(Charakter() or "nicht lesbar")
    z[#z + 1] = "Der Wechsel wirkt SOFORT (im Kampf nach dem Kampf)."
    z[#z + 1] = "Jeder Charakter hat sein eigenes Profil; geteilt wird nur,"
        .. " was auf der Seite bewusst gewählt ist."
    local Z = S.klick
    for _, name in ipairs(Kl.Namen()) do
        local nutzer = Kl.Nutzer(name)
        local p = db.profile[name]
        local zeilen = 0
        if type(p) == "table" then
            for _, rahmen in ipairs(Rahmen()) do
                local k = p[rahmen]
                local l = (type(k) == "table") and k["liste"] or nil
                if type(l) == "table" then zeilen = zeilen + #l end
            end
        end
        z[#z + 1] = "  " .. name
            .. (name == db.aktiv and "  [in SanaDB]" or "")
            .. "  " .. zeilen .. " Zeilen"
            .. (#nutzer > 0 and ("  <- " .. table.concat(nutzer, ", ")) or "")
    end
    -- DIE PROBE AUF DIE TEILUNG, im Bericht und nicht nur im
    -- Trockenlauf: wenn sie je bricht, sieht der Nutzer es hier und
    -- nicht erst daran, dass eine Zeile verschwindet.
    local geteilt = true
    local p = db.profile[db.aktiv]
    if type(p) ~= "table" then
        geteilt = false
    else
        for _, rahmen in ipairs(Rahmen()) do
            if p[rahmen] ~= Abschnitt(rahmen)["klick"] then geteilt = false end
        end
    end
    z[#z + 1] = "Teilung mit SanaDB: " .. (geteilt and "ja" or "NEIN -- Fehler")
    if type(Z) ~= "table" then
        z[#z + 1] = "Klick/Klickzauber.lua ist nicht geladen."
    end
    return z
end

return Kl
