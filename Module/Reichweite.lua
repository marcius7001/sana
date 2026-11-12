--[[
Reichweite: Knöpfe außerhalb der eigenen Reichweite werden abgeblendet.

0.26.0 IST EIN NEUBAU. 0.25.0 hat im Spiel nicht zuverlaessig gemessen,
und die drei Gründe lagen alle in Sanas Code, nicht im Client:

  1. FALSCHE FRAGE NACH DER BEKANNTHEIT. 0.25.0 fragte
     C_SpellBook.IsSpellKnown(id) -- einarmig und ohne Vorrat.
     Blizzards eigener Umweg
     (Blizzard_DeprecatedSpellBook/Deprecated_SpellBook.lua:11-26, in
     beiden Quellbaeumen zeichengleich) löst die beiden alten Namen
     so auf:
         IsPlayerSpell(id)              -> C_SpellBook.IsSpellKnown(id, Player)
         IsSpellKnown(id)               -> IsSpellInSpellBook(id, Player, false)
         IsSpellKnownOrOverridesKnown   -> IsSpellInSpellBook(id, Player, true)
     Die Doku sagt, dass die zwei VERSCHIEDENE Fragen sind:
         IsSpellKnown      "Returns true if a player knows a spell.
                            This function can also return true for
                            spells that aren't in the spellbook, such
                            as temporarily-granted abilities"
         IsSpellInSpellBook "Returns true if a spell should be found in
                            the spellbook. This function can also
                            return true for spells that AREN'T KNOWN,
                            such as override spells granted by an aura
                            linked to class talents"
     (SpellBookDocumentation.lua:738 bzw. :684 für IsSpellKnown.)
     Ein Zauber, den ein Heldentalent ERSETZT, fällt bei der einen
     durch und besteht die andere. Bekannt() unten fragt darum beide
     und verknuepft sie mit ODER.

  2. GEMESSEN WIRD UEBER DEN NAMEN, NICHT DIE KENNUNG. Eine Kennung,
     die ein Talent ersetzt hat, löst nicht mehr auf, und
     IsSpellInRange gibt für sie immer nil; der NAME löst auf den
     Zauber auf, den der Charakter gerade hat.

  3. EIN RIEGEL, DEN ES NICHT GEBEN DURFTE. 0.25.0 verlangte
     zusätzlich C_Spell.SpellHasRange -- ein dritter Riegel, der nur
     faelschlich abweisen kann. Er ist weg.

WOHER DIE KENNUNGEN KOMMEN
---------------------------------------------------------------------
Eine Zauberkennung steht in keinem Quellbaum von Blizzard. Die
Kandidaten je Klasse sind darum aus LibRangeCheck-3.0 gezogen (MIT,
The WoWUIDev Community -- die Bibliothek, mit der WeakAuras und viele
andere seit Jahren Reichweiten messen). Von dort stammen NUR die
Kennungen; Auswahl, Reihenfolge und alles, was damit geschieht, sind
Sanas. Die Bibliothek selbst wird nicht geladen: sie schaetzt
Entfernungen in Stufen, Sana braucht eine einzige Ja/Nein-Frage.

VIER ARTEN UND NICHT EINE
---------------------------------------------------------------------
Das war der größte Fehler von 0.25.0: es gab nur den freundlichen
Zauber. Sana stellt aber sechs Rahmen, darunter Ziel, Zielziel und
Fokus -- und die können feindlich sein. Und ein TOTER
Gruppenkamerad: auf ihm misst kein Heilzauber, wohl aber die
Wiederbelebung. Darum vier:

    freund      der Heilzauber               (unterstuetzbares Ziel)
    tot         die Wiederbelebung           (unterstuetzbar und tot)
    begleiter   für den eigenen Begleiter   (wenn kein Heilzauber)
    feind       der Schadenszauber           (angreifbares Ziel)

KANDIDATENLISTEN STATT CLIENTABFRAGE
---------------------------------------------------------------------
Sanas Grundsatz ist "fragen, nicht aus der Version schließen"
(Kern/Faehigkeiten): je Klasse steht eine LISTE, und es gilt die
erste Kennung, die der Charakter wirklich kennt. Das ist auf Midnight
und auf Forever richtig, ohne eine einzige Clientabfrage -- und wenn
Blizzard einen Zauber austauscht, wird die Liste länger und sonst
nichts.

NUR EIN AUSDRUECKLICHES false BLENDET AB
---------------------------------------------------------------------
Ein grauer Rahmen ohne Not ist schlimmer als eine Reichweitenanzeige,
die einmal zu wohlwollend ist. Wo keine Messung trägt, gibt die
Kaskade darum nil -- "keine Aussage" -- und nicht true: ein nil setzt
keinen Wunsch, ein true würde einen bestehenden Wunsch zuruecknehmen,
den jemand anderes gestellt hat.

WARUM UnitInRange NICHT VORKOMMT
---------------------------------------------------------------------
UnitInRange trägt SecretReturns = true BEDINGUNGSLOS
(UnitDocumentation.lua:1700 forever / :1626 retail) -- in BEIDEN
Quellbaeumen. Lua sieht keine der beiden Rückgaben; ein Zweig, der
darauf baut, trägt nie und wäre toter Code (Regel 13). Dasselbe gilt
für UNIT_IN_RANGE_UPDATE (:4315 / :4195, SecretPayloads = true).

ALPHA GEHOERT KERN/DECKKRAFT
---------------------------------------------------------------------
Dieses Modul ruft NIE SetAlpha; es meldet einen Wunsch an, und der
Wunsch ist der ZAHLWERT (Kern/Deckkraft nimmt das Minimum aller
Zahlwuensche und ueberspringt alles andere). Riefen Reichweite,
Ausblender und Todeszustand unabhängig SetAlpha, überschrieben sie
sich gegenseitig.
]]
local _, S = ...
local M = {}
S.module = S.module or {}
S.module.reichweite = M

local W = S.kern.werte
local Sp = S.kern.speicher
local Dk = S.kern.deckkraft
local K = S.rahmen.knopf
local Kampf = S.kern.kampf

-------------------------------------------------
-- Die vier Arten
--
-- Lückenlose Liste in Anzeigereihenfolge: ipairs bricht am ersten
-- nil ab, und die Oberfläche legt vier Listen in dieser Folge an.
-------------------------------------------------
local ARTEN = {"freund", "tot", "begleiter", "feind"}
M.ARTEN = ARTEN

local ARTNAME = {
    ["freund"]    = "Freundlich",
    ["tot"]       = "Tot",
    ["begleiter"] = "Begleiter",
    ["feind"]     = "Feindlich",
}
M.ARTNAME = ARTNAME

-------------------------------------------------
-- Die Vorgaben
--
-- Kandidaten je Klasse, Kennungen aus LibRangeCheck-3.0 (siehe Kopf).
-- Je Klasse eine LISTE in Sanas Reihenfolge: zuerst der Zauber mit
-- der vollen Weite, den ein Heiler ohnehin hat, dahinter das, was ein
-- niedriger Charakter oder der andere Client stattdessen kennt. Es
-- gilt die erste bekannte.
--
-- EVOKER OHNE 361469 (Lebende Flamme): ein Heldentalent ersetzt sie,
-- und der Kandidat davor reicht.
-------------------------------------------------
local VORGABE = {
    ["freund"] = {
        ["DRUID"]   = {8936, 774, 5185},    -- Nachwachsen / Verjuengung / Heilende Beruehrung
        ["EVOKER"]  = {355913, 360823},     -- Smaragdbluete / Naturalisieren
        ["MAGE"]    = {1459, 475},          -- Arkane Intelligenz / Fluch aufheben
        ["MONK"]    = {116670, 115450},     -- Beleben / Entgiftung
        ["PALADIN"] = {19750, 85673, 635},  -- Lichtblitz / Wort der Herrlichkeit / Heiliges Licht
        ["PRIEST"]  = {2061, 2050, 527},    -- Blitzheilung / Geringes Heilen / Laeutern
        ["SHAMAN"]  = {8004, 331, 188070},  -- Heilende Woge / Welle der Heilung
        ["WARLOCK"] = {20707, 5697},        -- Seelenstein / Unendlicher Atem
    },
    -- DIE WIEDERBELEBUNG, für jede Klasse, die eine hat. Wo nichts
    -- steht oder nichts bekannt ist, gibt es auf einem Toten keine
    -- Aussage, und das ist besser als eine falsche.
    ["tot"] = {
        ["DEATHKNIGHT"] = {61999},          -- Verbuendeten erwecken
        ["DRUID"]       = {50769, 20484},   -- Wiederbeleben / Wiedergeburt
        ["EVOKER"]      = {361227},         -- Rueckkehr
        ["MONK"]        = {115178},         -- Wiederbeleben
        ["PALADIN"]     = {7328},           -- Erloesung
        ["PRIEST"]      = {2006},           -- Auferstehung
        ["SHAMAN"]      = {2008},           -- Geist der Ahnen
        ["WARLOCK"]     = {20707},          -- Seelenstein
    },
    ["begleiter"] = {
        ["HUNTER"]  = {136},                -- Tier heilen
        ["WARLOCK"] = {755},                -- Lebenslinie
    },
    ["feind"] = {
        ["DEATHKNIGHT"] = {47541, 49576},       -- Todesmantel / Todesgriff
        ["DEMONHUNTER"] = {185123, 204021},     -- Wurfklingen / Feuriges Brandmal
        ["DRUID"]       = {8921, 5176},         -- Mondfeuer / Zorn
        ["EVOKER"]      = {362969},             -- Azurschlag
        ["HUNTER"]      = {75, 2764},           -- Automatischer Schuss / Werfen
        ["MAGE"]        = {116, 133, 44425},    -- Frostblitz / Feuerball / Arkanbeschuss
        ["MONK"]        = {117952, 115546},     -- Knisternder Jadeblitz / Provokation
        ["PALADIN"]     = {20473, 20271, 62124},-- Heiliger Schock / Richturteil / Hand der Abrechnung
        ["PRIEST"]      = {589, 585, 8092},     -- Schattenwort: Schmerz / Heilige Pein / Gedankenschlag
        ["ROGUE"]       = {185565, 2764},       -- Vergiftetes Messer / Werfen
        ["SHAMAN"]      = {188196, 403, 8042},  -- Blitzschlag / Erdschock
        ["WARLOCK"]     = {234153, 686, 172},   -- Blutsauger / Schattenblitz / Verderbnis
        ["WARRIOR"]     = {355, 2764},          -- Spott / Werfen
    },
}
M.VORGABE = VORGABE

-------------------------------------------------
-- Der feindliche Rückfall
--
-- Kennt die Klasse keinen ihrer Schadenszauber, misst ein GEGENSTAND
-- (C_Item.IsItemInRange, ItemDocumentation.lua:1550 forever / :1513
-- retail, result bool Nilable = TRUE -- es darf also nichts kommen).
-- Der Gegenstand muss dafür nicht im Gepäck liegen; gefragt wird nur
-- nach seiner Wurfweite. Die Kennungen je Weite ebenfalls aus
-- LibRangeCheck-3.0, je Weite mehrere: kennt der Client eine nicht,
-- antwortet die nächste.
--
-- Die Weite ist die der Klasse: 40 Meter, beim Rufer 25.
-------------------------------------------------
local GEGENSTAND = {
    [40] = {28767, 4945, 33581},
    [25] = {24268, 13289, 31463},
}
local KLASSENWEITE = {["EVOKER"] = 25}
local WEITE = 40

local function Gegenstaende(k)
    return GEGENSTAND[KLASSENWEITE[k] or WEITE]
end
M.Gegenstaende = Gegenstaende

-- CheckInteractDistance(einheit, 4) -- "4 = 28 Meter". Die Zuordnung
-- Index -> Meter steht in KEINER der beiden Dokus
-- (PlayerScriptDocumentation.lua:114 forever / :105 retail nennt nur
-- distIndex als luaIndex); die 28 steht bei warcraft.wiki.gg
-- (Index 4, "Follow") und ist hier eine Angabe im Kommentar, keine
-- Rechnung.
local INTERAKT = 4

-- Wie oft geprüft wird. Fuenfmal je Sekunde -- eine Prüfung bei JEDEM
-- Bild für JEDEN Knopf kostet auf Midnight über tausend
-- Geheimwert-Treffer in fünf Minuten (gemessen: 1197).
local TAKT = 0.2

-- Die letzte Rettung für den Alphawert, wenn der Abschnitt fehlt.
local VORGABE_ALPHA = 0.45

-- Das Raster des Reglers über einen GANZZAHLIGEN Nenner: geteilt
-- ergibt 14/20 bitgleich dasselbe Doppel wie das Literal 0,7, wo
-- floor(0.7/0.05 + 0.5) * 0.05 auf 0.7000000000000001 landet.
local RASTER = 20
M.MIN = 0.1
M.MAX = 1
M.SCHRITT = 1 / RASTER
M.RASTER = RASTER

-- Wie oft der Takt einen fehlenden Zaubernamen nachholt, bevor er
-- aufgibt: 25 Takte sind fünf Sekunden. Ein Name, der dann nicht da
-- ist, kommt nicht mehr -- und eine Suche, die ewig je Takt läuft,
-- wäre der Fehler, gegen den der Takt selbst gebaut ist.
local NACHHOLEN_MAX = 25

local klasse = nil
local gewaehlt = {}        -- art -> {id = , name = }
local gruende = {}         -- art -> Text für den Bericht
local namenFehlen = false
local nachgeholt = 0
local laeuft = false
local seit = 0

-------------------------------------------------
-- Die Einstellung
-------------------------------------------------
local function Teil()
    local t = Sp.Teil("reichweite")
    if type(t) ~= "table" then return nil end
    return t
end

function M.An()
    local t = Teil()
    if type(t) ~= "table" then return false end
    return t["an"] ~= false
end

function M.Alpha()
    local t = Teil()
    local a = t and W.Zahl(t["alpha"])
    if type(a) ~= "number" or a < 0 or a > 1 then return VORGABE_ALPHA end
    return a
end

function M.Einstellung()
    return Teil()
end

function M.Klasse()
    return klasse
end

-------------------------------------------------
-- Die eigene Zauberwahl
--
-- JE KLASSE, und das ist nicht Zierde: auf einem Konto stehen ein
-- Druide und ein Priester, und deren Zauber sind verschieden.
--
-- Der Abschnitt wird ZUR LAUFZEIT angelegt und nicht in
-- Kern/Speicher.VORGABEN: welche Klasse der Charakter hat, weiß nur
-- der Client. Was fehlt, heißt "Vorgabe" -- und das ist kein "aus"
-- im Sinn von Regel 9, sondern der richtige Anfangszustand.
-------------------------------------------------
local function Zauberteil(anlegen)
    local t = Teil()
    if type(t) ~= "table" or type(klasse) ~= "string" then return nil end
    local z = t["zauber"]
    if type(z) ~= "table" then
        if not anlegen then return nil end
        z = {}
        t["zauber"] = z
    end
    local k = z[klasse]
    if type(k) ~= "table" then
        if not anlegen then return nil end
        k = {}
        z[klasse] = k
    end
    return k
end

local function IstArt(art)
    for _, a in ipairs(ARTEN) do if a == art then return true end end
    return false
end
M.IstArt = IstArt

function M.Wahl(art)
    if not IstArt(art) then return nil end
    local k = Zauberteil(false)
    local id = k and W.Zahl(k[art]) or nil
    if type(id) ~= "number" or id <= 0 then return nil end
    return math.floor(id)
end

-------------------------------------------------
-- Bekanntheit: ZWEI Fragen, mit ODER verknuepft
--
-- Die Begründung steht im Kopf dieser Datei. Beide tragen
-- SecretArguments = "AllowedWhenUntainted" und einen Returns-Block
-- mit Nilable = false (SpellBookDocumentation.lua:738 bzw. die
-- IsSpellInSpellBook-Stelle daneben, in beiden Baeumen
-- zeichengleich), also W.Ruf und nicht W.Gelingt.
--
-- Der Vorrat (spellBook SpellBank) ist "Player" und wird AUSGESCHRIEBEN:
-- die Doku nennt Default = "Player", aber ein Default in der Doku ist
-- eine Angabe über den Client, keine Zusage an den Aufrufer. 0 ist
-- der Rückfall, falls Enum fehlt -- genauso liest es die Attrappe.
-------------------------------------------------
local function Bank()
    local e = Enum
    if type(e) == "table" and type(e.SpellBookSpellBank) == "table"
        and type(e.SpellBookSpellBank.Player) == "number" then
        return e.SpellBookSpellBank.Player
    end
    return 0
end
M.Bank = Bank

local function Bekannt(id)
    if type(id) ~= "number" then return false end
    local sb = C_SpellBook
    if type(sb) ~= "table" then return false end
    local bank = Bank()

    -- includeOverrides = true: ein Zauber, den ein Heldentalent
    -- ERSETZT, steht sonst nicht im Buch. Das ist der Fall, an dem
    -- 0.25.0 gescheitert ist.
    if type(sb.IsSpellInSpellBook) == "function" then
        local w = W.Ruf(sb.IsSpellInSpellBook, id, bank, true)
        if W.Lesbar(w) and w then return true end
    end
    -- Und die andere Frage: "kennt der Spieler ihn" fängt die
    -- Faehigkeiten, die gar nicht im Buch stehen.
    if type(sb.IsSpellKnown) == "function" then
        local w = W.Ruf(sb.IsSpellKnown, id, bank)
        if W.Lesbar(w) and w then return true end
    end
    return false
end
M.Bekannt = Bekannt

-------------------------------------------------
-- Der Name zu einer Kennung
--
-- C_Spell.GetSpellName (SpellDocumentation.lua:501 forever / :477
-- retail, zeichengleich) ist MayReturnNothing -- "Returns nil if
-- spell is not found". Direkt nach dem Anmelden ist der Zaubersatz
-- noch nicht geladen, und dann kommt wirklich nichts. Blizzards Weg
-- dafür ist Spell:CreateFromSpellID mit ContinueOnSpellLoad.
--
-- SANA BRAUCHT DEN RUECKRUF NICHT: der Takt dieses Moduls läuft
-- ohnehin, und ein fehlender Name wird dort nachgeholt (bis
-- NACHHOLEN_MAX). Das spart den asynchronen Weg und einen Zeitgeber --
-- C_Timer kommt in Sana nicht vor, und so soll es bleiben.
-------------------------------------------------
local function NameVon(id)
    if type(id) ~= "number" then return nil end
    local sp = C_Spell
    if type(sp) ~= "table" or type(sp.GetSpellName) ~= "function" then
        return nil
    end
    local name = W.Ruf(sp.GetSpellName, id)
    if not W.Lesbar(name) or type(name) ~= "string" or name == "" then
        return nil
    end
    return name
end
M.NameVon = NameVon

-------------------------------------------------
-- Einen Zauber je Art suchen
--
-- Die eigene Wahl hat Vorrang und bekommt KEINEN Rückfall auf die
-- Vorgabe: der Nutzer hat aus seinem eigenen Zauberbuch gewählt, und
-- ein stiller Wechsel auf einen anderen Zauber wäre eine Messung,
-- die nicht die bestellte ist.
-------------------------------------------------
local function ArtSuchen(art)
    gewaehlt[art] = nil

    local eigen = M.Wahl(art)
    local kandidaten
    if eigen then
        kandidaten = {eigen}
    else
        local t = VORGABE[art]
        kandidaten = (type(t) == "table" and type(klasse) == "string")
            and t[klasse] or nil
    end

    if type(kandidaten) ~= "table" or #kandidaten == 0 then
        gruende[art] = "nichts hinterlegt"
        return nil
    end

    for _, id in ipairs(kandidaten) do
        if Bekannt(id) then
            local name = NameVon(id)
            if name then
                gewaehlt[art] = {id = id, name = name}
                gruende[art] = name .. " (" .. id .. ")"
                    .. (eigen and ", selbst gewählt" or "")
                return gewaehlt[art]
            end
            -- Bekannt, aber der Name ist noch nicht geladen. NICHT
            -- weitersuchen: dieser Zauber ist der richtige, es fehlt
            -- nur die Auskunft.
            namenFehlen = true
            gruende[art] = "Kennung " .. id .. ", Name noch nicht geladen"
            return nil
        end
    end

    gruende[art] = eigen and ("Zauber " .. eigen .. " ist nicht bekannt")
        or "kein hinterlegter Zauber bekannt"
    return nil
end

local function ZauberSuchen()
    -- UnitClassBase und nicht UnitClass: der zweite gibt zusätzlich
    -- den uebersetzten Namen. Die Marke steht an der FUNKTION
    -- (SecretWhenUnitIdentityRestricted = true,
    -- UnitDocumentation.lua:930 forever / :919 retail), für "player"
    -- gilt sie heute nicht -- ein Riegel, der nichts kostet, bleibt
    -- stehen, und er ist über welt.identitaetGeheim messbar.
    local marke = W.Ruf(UnitClassBase, "player")
    klasse = (W.Lesbar(marke) and type(marke) == "string") and marke or nil

    namenFehlen = false
    for _, art in ipairs(ARTEN) do
        if klasse then
            ArtSuchen(art)
        else
            gewaehlt[art] = nil
            gruende[art] = "die Klasse ist nicht zu lesen"
        end
    end
    return gewaehlt["freund"] and gewaehlt["freund"].id or nil
end
M.ZauberSuchen = ZauberSuchen

-- Gibt es überhaupt etwas zu messen?
local function Etwas()
    for _, art in ipairs(ARTEN) do
        if gewaehlt[art] then return true end
    end
    return false
end
M.Etwas = Etwas

function M.Namen()
    local t = {}
    for _, art in ipairs(ARTEN) do
        t[art] = gewaehlt[art] and gewaehlt[art].name or nil
    end
    return t
end

function M.Grund(art)
    if art == nil then
        local z = {}
        for _, a in ipairs(ARTEN) do
            z[#z + 1] = ARTNAME[a] .. ": " .. tostring(gruende[a] or "noch nicht gesucht")
        end
        return table.concat(z, " | ")
    end
    return gruende[art]
end

-------------------------------------------------
-- W.Lesbar plus Vorgabe
--
-- Die Vorgabe ist, was gelten soll, wenn der Wert nicht lesbar ist.
-- Welche Abfrage wann geheim ist, hängt vom Client ab -- deshalb wird
-- hier nicht nach Client unterschieden. Gemessen hat es
-- UnitIsUnit erwischt (auf Midnight geheim, 1197 Mal in fünf
-- Minuten) -- und KEINE der Funktionen unten trägt in der Doku eine
-- Geheimhaltungsmarke. Die fehlende Marke ist also kein Freibrief.
-------------------------------------------------
local function Wahr(fn, vorgabe, ...)
    if type(fn) ~= "function" then return vorgabe end
    local w = W.Ruf(fn, ...)
    if not W.Lesbar(w) then return vorgabe end
    if w == nil then return vorgabe end
    return w and true or false
end
M.Wahr = Wahr

-- DREI ZUSTAENDE statt zwei: true, false und "nicht lesbar".
--
-- Wahr() wirft beides in einen Topf -- "nachgewiesen nein" und "nicht
-- zu lesen" bekommen dieselbe Vorgabe. Für die meisten Fragen ist das
-- richtig. Für die BEZIEHUNG (unterstuetzbar? angreifbar?) ist es
-- falsch, und zwar gemessen:
--
--   party1target -> nil        (nie abgeblendet)
--   party1       -> false      (abgeblendet)
--
-- party1target ist ein ZUSAMMENGESETZTER Token, und die sind laut
-- Blizzards Prädikatsdoku immer geheim. Damit fallen beide Tore auf
-- ihre Vorgabe, keiner der zwei Zweige wird genommen, und am Ende
-- steht "keine Aussage" -- der Zielrahmen eines Gruppenmitglieds
-- blendete nie ab.
--
-- DABEI WUERDE DIE MESSUNG TRAGEN: C_Spell.IsSpellInRange hat
-- SecretArguments = "AllowedWhenTainted" (SpellDocumentation.lua:931
-- forever / :879 retail) -- ein geheimer Einheitentoken ist
-- ausdrücklich erlaubt, und der Rückgabewert trägt kein
-- SecretReturns. Nur die Tore davor haben aufgegeben.
local function Dreifach(fn, ...)
    if type(fn) ~= "function" then return nil end
    local w = W.Ruf(fn, ...)
    if not W.Lesbar(w) then return nil end
    if w == nil then return nil end
    return w and true or false
end
M.Dreifach = Dreifach

-- Gleiche Phase? Auf Midnight gibt es UnitPhaseReason (nil heißt
-- "gleiche Phase", UnitDocumentation.lua:2651 forever / :2562 retail,
-- SecretWhenUnitIdentityRestricted = true), auf älteren Clients
-- UnitInPhase. Im Zweifel GLEICHE Phase -- nicht abblenden.
local function InPhase(charakter)
    if type(UnitPhaseReason) == "function" then
        local r = W.Ruf(UnitPhaseReason, charakter)
        if not W.Lesbar(r) then return true end
        return r == nil
    end
    if type(UnitInPhase) == "function" then
        return Wahr(UnitInPhase, true, charakter)
    end
    return true
end
M.InPhase = InPhase

-------------------------------------------------
-- Die drei Messungen
--
-- Alle drei geben true, false ODER nil -- und nil ist KEIN false.
-------------------------------------------------
local function Zaubertest(z, charakter)
    if type(z) ~= "table" then return nil end
    local sp = C_Spell
    if type(sp) ~= "table" or type(sp.IsSpellInRange) ~= "function" then
        return nil
    end

    -- DER NAME ZUERST. Das ist der Kern des Umbaus: eine Kennung, die
    -- ein Heldentalent ersetzt hat, löst nicht mehr auf und gibt
    -- immer nil.
    local drin = W.Ruf(sp.IsSpellInRange, z.name, charakter)
    if not W.Lesbar(drin) then return nil end
    if drin == nil then
        -- Und dann doch die Kennung: kostet einen Aufruf und fängt
        -- den umgekehrten Fall (ein Name, der nicht eindeutig ist).
        drin = W.Ruf(sp.IsSpellInRange, z.id, charakter)
        if not W.Lesbar(drin) then return nil end
    end
    if drin == nil then return nil end
    return drin and true or false
end
M.Zaubertest = Zaubertest

local function Interakt(charakter)
    local w = Wahr(CheckInteractDistance, nil, charakter, INTERAKT)
    if w == nil then return nil end
    return w and true or false
end
M.Interakt = Interakt

local function Gegenstandstest(charakter)
    if type(klasse) ~= "string" then return nil end
    local ids = Gegenstaende(klasse)
    local ci = C_Item
    if type(ci) ~= "table" or type(ci.IsItemInRange) ~= "function" then
        return nil
    end
    -- result ist Nilable = TRUE: es darf wirklich nichts kommen. Dann
    -- antwortet der nächste Gegenstand derselben Weite; ein
    -- unlesbarer Wert dagegen bleibt bei jedem unlesbar.
    for _, id in ipairs(ids) do
        local w = W.Ruf(ci.IsItemInRange, id, charakter)
        if not W.Lesbar(w) then return nil end
        if w ~= nil then return w and true or false end
    end
    return nil
end
M.Gegenstandstest = Gegenstandstest

-------------------------------------------------
-- DIE KASKADE
--
-- Vom Sicheren zum Unsicheren: erst, was ohne Messung feststeht
-- (unsichtbar, man selbst, offline, andere Phase), dann der Zauber
-- der passenden Art, dann der Gegenstand, zuletzt die
-- Interaktionsweite. Kein UnitInRange (siehe Kopf), und am Ende nil
-- statt true.
-------------------------------------------------
function M.InReichweite(charakter)
    if type(charakter) ~= "string" or charakter == "" then return nil end

    -- 1. NACHWEISLICH unsichtbar heißt ausser Reichweite. Im Zweifel
    -- weitermachen und die echten Messungen unten entscheiden lassen.
    local sichtbar = W.Ruf(UnitIsVisible, charakter)
    if W.Lesbar(sichtbar) and sichtbar == false then return false end

    -- 2. Der Spieler selbst ist immer in Reichweite. Ohne diese Zeile
    -- hängt der eigene Knopf an der Frage, ob man sich selbst
    -- beheilen kann -- und bei einem Zauber, der nur auf andere
    -- wirkt, wäre der eigene Rahmen dauernd grau.
    if Wahr(UnitIsUnit, false, "player", charakter) then return true end

    local hilft = Dreifach(UnitCanAssist, "player", charakter)
    if hilft == true then
        -- Offline oder in einer anderen Phase: ausser Reichweite, und
        -- hier IST die Vorgabe "ja" richtig -- nur ein nachgewiesenes
        -- Nein blendet ab.
        if not Wahr(UnitIsConnected, true, charakter) then return false end
        if not InPhase(charakter) then return false end

        if Wahr(UnitIsDead, false, charakter) then
            local z = gewaehlt["tot"]
            if z then return Zaubertest(z, charakter) end
            -- Kein Wiederbelebungszauber hinterlegt: auf einem Toten
            -- misst der Heilzauber nicht, und eine Messung mit ihm
            -- gäbe "ausser Reichweite" für jeden Toten in der
            -- Gruppe. Also keine Aussage.
            return nil
        end

        local z = gewaehlt["freund"]
        if z then return Zaubertest(z, charakter) end

        -- Kein Heilzauber, aber es ist der eigene Begleiter.
        if Wahr(UnitIsUnit, false, charakter, "pet") then
            local p = gewaehlt["begleiter"]
            if p then return Zaubertest(p, charakter) end
        end

    elseif hilft == false then
        if Wahr(UnitCanAttack, false, "player", charakter) then
            if Wahr(UnitIsDead, false, charakter) then
                return Interakt(charakter)
            end
            local z = gewaehlt["feind"]
            if z then return Zaubertest(z, charakter) end
            return Gegenstandstest(charakter)
        end

    else
        -- DIE BEZIEHUNG IST NICHT ZU LESEN -- der Fall des
        -- zusammengesetzten Tokens (party1target, der Zielrahmen eines
        -- Gruppenmitglieds). MESSEN STATT AUFGEBEN: der Zauber darf
        -- einen geheimen Token bekommen, nur die Tore davor konnten
        -- ihn nicht einordnen.
        --
        -- ERST FREUNDLICH, DANN FEINDLICH, und die Reihenfolge ist
        -- nicht beliebig: Sana ist ein Heileraddon, und das Ziel eines
        -- Mitglieds ist haeufiger ein Gegner als ein Freund -- aber ein
        -- HEILZAUBER auf einem Gegner gibt nil (er ist dort nicht zu
        -- wirken), während ein Schadenszauber auf einem Freund
        -- ebenfalls nil gibt. Beide Richtungen sind also selbst die
        -- Probe darauf, welche passt; die Reihenfolge entscheidet nur,
        -- welcher Aufruf gespart wird.
        --
        -- Gibt KEINER eine Antwort, bleibt es bei "keine Aussage" --
        -- im Zweifel nicht abblenden.
        local z = gewaehlt["freund"]
        if z then
            local r = Zaubertest(z, charakter)
            if r ~= nil then return r end
        end
        local g = gewaehlt["feind"]
        if g then
            local r = Zaubertest(g, charakter)
            if r ~= nil then return r end
        end
        return nil
    end

    -- Nichts von allem (ein neutrales Ziel, ein Rahmen ohne
    -- Beziehung). Hier bleibt die Interaktionsweite, aber nur
    -- außerhalb des Kampfes -- CheckInteractDistance ist im Kampf
    -- nicht zu haben.
    if Kampf and type(Kampf.Frei) == "function" and not Kampf.Frei() then
        return nil
    end
    return Interakt(charakter)
end

-------------------------------------------------
-- Einen Knopf stellen
-------------------------------------------------
local function KnopfStellen(knopf)
    if type(knopf) ~= "table" then return end
    local charakter = knopf.zustand and knopf.zustand.charakter

    -- Kein Charakter, Anzeige aus, kein Zauber: in allen drei Fällen
    -- den Wunsch ZURUECKNEHMEN und nicht bloss nichts tun -- sonst
    -- bliebe ein Knopf grau stehen, der einmal ausser Reichweite war.
    if not (charakter and Etwas() and M.An()) then
        if knopf._deckkraft and knopf._deckkraft["reichweite"] ~= nil then
            Dk.Wunsch(knopf, "reichweite", nil)
        end
        return
    end

    local drin = M.InReichweite(charakter)
    if drin == false then
        Dk.Wunsch(knopf, "reichweite", M.Alpha())
    else
        Dk.Wunsch(knopf, "reichweite", nil)
    end
end
M.KnopfStellen = KnopfStellen

local function Alle()
    for knopf in pairs(K.alle or {}) do KnopfStellen(knopf) end
end
M.Alle = Alle

-------------------------------------------------
-- Der Takt
--
-- EIN OnUpdate, DER NICHTS TUT, LAEUFT TROTZDEM SECHZIGMAL JE
-- SEKUNDE. Darum wird das Skript abgenommen und nicht nur
-- übersprungen -- derselbe Weg wie in Rahmen/Gruppenziel.lua.
--
-- Der Takt holt außerdem fehlende Zaubernamen nach. Das ist die
-- Stelle, die den asynchronen Weg über ContinueOnSpellLoad ersetzt.
-------------------------------------------------
local takt = CreateFrame("Frame")
M.taktRahmen = takt

local function Takt(_, verstrichen)
    seit = seit + (verstrichen or 0)
    if seit < TAKT then return end
    seit = 0

    if namenFehlen and nachgeholt < NACHHOLEN_MAX then
        nachgeholt = nachgeholt + 1
        ZauberSuchen()
    end

    -- GIBT ES NOCH ETWAS ZU TUN? Dieselbe Frage wie in TaktStellen,
    -- und sie steht HINTER dem Nachholen, nicht darin: lag sie darin,
    -- lief der Takt nach dem letzten Nachholversuch ewig weiter, weil
    -- die Bedingung nie mehr erreicht wurde. Kein TaktStellen hier --
    -- das Skript läuft gerade, und ein SetScript auf sich selbst
    -- mitten im Lauf ist die Art Reihenfolgeabhängigkeit, die Regel 5
    -- wegnimmt.
    if not (Etwas() or (namenFehlen and nachgeholt < NACHHOLEN_MAX)) then
        takt:SetScript("OnUpdate", nil)
        laeuft = false
        Alle()
        return
    end

    Alle()
end
M.Takt = Takt

local function TaktStellen()
    -- Er läuft auch, wenn noch NICHTS gefunden ist, aber ein Name
    -- fehlt -- sonst holte ihn niemand nach.
    local soll = M.An() and (Etwas() or
        (namenFehlen and nachgeholt < NACHHOLEN_MAX))
    if soll == laeuft then return laeuft end
    laeuft = soll
    if soll then
        seit = 0
        takt:SetScript("OnUpdate", Takt)
    else
        takt:SetScript("OnUpdate", nil)
        -- Beim Abschalten die Wuensche zuruecknehmen, sonst blieben
        -- die Rahmen gedaempft stehen.
        Alle()
    end
    return laeuft
end
M.TaktStellen = TaktStellen

function M.Anwenden()
    nachgeholt = 0
    ZauberSuchen()
    TaktStellen()
    Alle()
    return Etwas()
end

-------------------------------------------------
-- Schreiben GEHT UEBER DAS MODUL (Regel 6)
-------------------------------------------------
function M.Umschalten(an)
    local t = Teil()
    if type(t) ~= "table" then return M.An() end
    if an == nil then an = not M.An() end
    t["an"] = an and true or false
    M.Anwenden()
    return M.An()
end

function M.AlphaStellen(wert)
    local t = Teil()
    local a = W.Zahl(wert)
    if type(t) ~= "table" or type(a) ~= "number" then return M.Alpha() end
    -- Erst rasten, dann klemmen: umgekehrt kann das Runden wieder aus
    -- den Grenzen hinausfuehren.
    a = math.floor(a * RASTER + 0.5) / RASTER
    if a < M.MIN then a = M.MIN end
    if a > M.MAX then a = M.MAX end
    t["alpha"] = a
    Alle()
    return a
end

-- Die eigene Wahl setzen. nil heißt "Vorgabe" und LOESCHT den
-- Schlüssel -- ein gespeichertes 0 wäre ein zweiter Ausdruck für
-- dasselbe und müsste von jedem Leser mitbedacht werden.
function M.WahlSetzen(art, id)
    if not IstArt(art) then return nil end
    local k = Zauberteil(true)
    if type(k) ~= "table" then return nil end
    local n = W.Zahl(id)
    if type(n) == "number" and n > 0 then
        k[art] = math.floor(n)
    else
        k[art] = nil
    end
    M.Anwenden()
    return M.Wahl(art)
end

-------------------------------------------------
-- Das eigene Zauberbuch, für die Bedienliste
--
-- Dieselben drei Funktionen, die Kern/Faehigkeiten ohnehin prüft
-- (C_SpellBook.GetNumSpellBookSkillLines / GetSpellBookSkillLineInfo /
-- GetSpellBookItemInfo). Fremde
-- Spezialisierungen und passive Zauber bleiben weg -- die erste kann
-- der Charakter nicht wirken, die zweite hat keine Reichweite.
--
-- JE NAME EIN EINTRAG. Ein Zauber steht mit mehreren Kennungen im
-- Buch (Raenge), und eine Liste mit vier Zeilen "Blitzheilung" wäre
-- nicht zu bedienen.
-------------------------------------------------
function M.Zauberliste()
    local liste, nachName = {}, {}
    local sb = C_SpellBook
    if type(sb) ~= "table"
        or type(sb.GetNumSpellBookSkillLines) ~= "function"
        or type(sb.GetSpellBookSkillLineInfo) ~= "function"
        or type(sb.GetSpellBookItemInfo) ~= "function" then
        return liste
    end

    local bank = Bank()
    local anzahl = W.Zahl(W.Ruf(sb.GetNumSpellBookSkillLines)) or 0
    for gruppe = 1, anzahl do
        local info = W.Ruf(sb.GetSpellBookSkillLineInfo, gruppe)
        if type(info) == "table" and not info.offSpecID
            and W.Zahl(info.numSpellBookItems) then
            local von = (W.Zahl(info.itemIndexOffset) or 0) + 1
            local bis = von + (W.Zahl(info.numSpellBookItems) or 0) - 1
            for platz = von, bis do
                local e = W.Ruf(sb.GetSpellBookItemInfo, platz, bank)
                if type(e) == "table" and W.Zahl(e.spellID)
                    and not e.isPassive then
                    local id = math.floor(W.Zahl(e.spellID))
                    local name = NameVon(id)
                    if name and not nachName[name] then
                        nachName[name] = true
                        liste[#liste + 1] = {
                            wert = id, text = name, symbol = e.iconID,
                        }
                    end
                end
            end
        end
    end

    table.sort(liste, function(a, b) return a.text < b.text end)
    return liste
end

-------------------------------------------------
-- Am Knopf angemeldet
--
-- Das dritte Argument wird seit 0.25.0 wirklich gerufen
-- (Rahmen/Knopf.lua, beim Charakter nil): ein Knopf ohne Charakter
-- bekommt kein Auffrischen und behielte sonst den Wunsch des vorigen.
-------------------------------------------------
K.ModulAnmelden("reichweite",
    function(knopf) KnopfStellen(knopf) end,
    function(knopf) KnopfStellen(knopf) end,
    function(knopf) Dk.Wunsch(knopf, "reichweite", nil) end)

-------------------------------------------------
-- Ereignisse
--
-- SPELLS_CHANGED feuert in Salven. Entprellt wird trotzdem nicht: eine Suche sind
-- vier mal zwei Abfragen, und der Takt holt ohnehin nach.
-- PLAYER_SPECIALIZATION_CHANGED, weil die Spezialisierung die
-- Zauberliste wechselt.
-------------------------------------------------
local lauscher = CreateFrame("Frame")
M.lauscher = lauscher
lauscher:RegisterEvent("PLAYER_LOGIN")
lauscher:RegisterEvent("PLAYER_ENTERING_WORLD")
lauscher:RegisterEvent("SPELLS_CHANGED")
if S.kern.kann and S.kern.kann.EreignisGilt
    and S.kern.kann.EreignisGilt("PLAYER_SPECIALIZATION_CHANGED") then
    lauscher:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
end
lauscher:SetScript("OnEvent", function() M.Anwenden() end)

-------------------------------------------------
-- Bericht: /sana reichweite
--
-- DIE EINZIGE STELLE, AN DER IM SPIEL ZU SEHEN IST, WARUM NICHTS
-- PASSIERT. 0.25.0 hat genau daran gelitten: der Bericht nannte einen
-- "Grund", aber nicht, WELCHER Name je Art gemessen wird -- und der
-- Name ist der Gegenstand der Messung.
-------------------------------------------------
function M.Bericht()
    local z = {}
    z[#z + 1] = "Anzeige: " .. (M.An() and "an" or "aus")
    z[#z + 1] = string.format("Alpha außerhalb: %.2f", M.Alpha())
    z[#z + 1] = "Klasse: " .. tostring(klasse or "nicht zu lesen")

    for _, art in ipairs(ARTEN) do
        local eigen = M.Wahl(art)
        z[#z + 1] = "  " .. ARTNAME[art] .. ": "
            .. tostring(gruende[art] or "noch nicht gesucht")
            .. (eigen and "" or " |cff999999(Vorgabe)|r")
    end

    z[#z + 1] = "Takt: " .. (laeuft and (TAKT .. " s") or "steht")
    if namenFehlen then
        z[#z + 1] = "Namen nachgeholt: " .. nachgeholt .. " von " .. NACHHOLEN_MAX
    end

    -- WIE VIELE KNOEPFE GERADE ABGEBLENDET SIND. Wer "bei mir ist
    -- alles grau" meldet, soll hier die Zahl sehen -- und wer "es tut
    -- nichts" meldet, die Null.
    local n, grau = 0, 0
    for knopf in pairs(K.alle or {}) do
        n = n + 1
        if knopf._deckkraft and knopf._deckkraft["reichweite"] then
            grau = grau + 1
        end
    end
    z[#z + 1] = string.format("Knöpfe: %d, davon abgeblendet %d", n, grau)

    local zl = M.Zauberliste()
    z[#z + 1] = "Zauberbuch: " .. #zl .. " waehlbare Zauber"
    return z
end

return M
