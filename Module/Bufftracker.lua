--[[
Bufftracker: zeigt außerhalb des Kampfes, wem in der Gruppe ein
ausgewählter Dauerbuff fehlt (0.96.0), und gibt ihn auf Klick (0.97.0).

Verlangt: "Jetzt noch ein Bufftracker für die Gruppe, der überwacht,
dass die Long Buffs verteilt wurden." Nachgefragt und entschieden:

  * WELCHE BUFFS: selbst ausgewählt, aus den gelernten Dauerbuffs.
  * ANZEIGE: eine eigene Liste -- je Buff die Namen derer, denen er
    fehlt. Kein Indikator am Unitframe.
  * IM KAMPF: ausgeblendet.

WAS GEHT UND WAS NICHT
---------------------------------------------------------------------
"Zeige etwas dort, wo Aura X FEHLT" ist im Kampf nicht zu bauen: die
Auren sind dann geheim (C_Secrets.ShouldAurasBeSecret), und ein
Behälter des Clients zeigt nur, was DA ist. Außerhalb des Kampfes ist
jede Aura lesbar, samt Name -- gemessen am 12.11.2026 mit
C_UnitAuras.GetAuraDataByIndex. Ein Bufftracker ist ohnehin das
Werkzeug VOR dem Kampf. Darum: prüfen und zeigen nur dort, im Kampf
weg, und nach dem Kampf wird neu geprüft.

NACH DEM NAMEN, NICHT NACH DER KENNUNG
---------------------------------------------------------------------
Jeder Rang eines Buffs hat seine eigene Kennung, aber alle Ränge
heißen gleich. Ausgewählt und verglichen wird darum der NAME -- wer
"Mal der Wildnis" überwacht, dem genügt jeder Rang davon.

Die GRUPPENFASSUNG eines Buffs heißt anders ("Gabe der Wildnis") und
ist für diesen Vergleich ein anderer Buff. Wer beide führen kann,
wählt, was er verteilt. Eine Tabelle "A ersetzt B" steht in keinem
Quellbaum, und abgeschrieben wäre sie beim nächsten Aufbau falsch.

DIE AUSWAHL LIEGT IM PROFIL (SanaDB.bufftracker) und damit je
Charakter: ein Druide verteilt anderes als ein Priester. Woraus man
wählt -- die gelernten Dauerbuffs -- liegt kontoweit, siehe
Module/Auren.lua.

EIN KNOPF JE BUFF (0.97.0)
---------------------------------------------------------------------
Verlangt: "für jeden getrackten Buff soll ein Button mit Icon vorhanden
sein, der automatisch bei Klick die Mitglieder mit fehlendem Buff
versorgt."

Zaubern darf ein Addon nur über einen sicheren Knopf, und EIN Klick
gibt EINEN Zauber -- das setzt der Client, nicht Sana. Der Knopf ist
darum ein SecureActionButtonTemplate mit type = "spell", spell = der
Buffname, unit = der Erste, dem er fehlt. Blizzards Behandler
(SecureTemplates.lua, SECURE_ACTIONS.spell) ruft damit
CastSpellByName(spell, unit). Ist der Buff angekommen, meldet
UNIT_AURA das, die Prüfung läuft neu, und der Knopf zeigt auf den
Nächsten: so oft klicken, wie Leute fehlen.

  * WER ZUERST: wer in Reichweite ist. C_Spell.IsSpellInRange(name,
    einheit) sagt false nur, wenn der Zauber gemessen zu weit weg ist;
    die stehen hinten, alle anderen in der Reihenfolge der Gruppe.
  * DAS SYMBOL: C_Spell.GetSpellTexture zur gelernten Kennung.
  * BEIDE FLANKEN: RegisterForClicks mit Up UND Down. Auf welcher der
    Knopf auslöst, entscheidet SecureActionButton_OnClick nach der
    CVar ActionButtonUseKeyDown -- genau eine von beiden.
  * KANN DER CHARAKTER DEN ZAUBER NICHT, geschieht beim Klick nichts.
    Geprüft wird das nicht: verlässlich nach dem NAMEN zu fragen, ob
    ein Zauber im Buch steht, ist auf diesem Client nicht gemessen.

DER RANG NACH DER STUFE DES ZIELS (0.157.0)
---------------------------------------------------------------------
Gefragt: "benutzt der Bufftracker immer max Rang und können wir dort
ebenfalls die Downgrade-Automatik für niedrigstufige Ziele wie bei den
Druiden-HoTs einbauen".

Ja, bisher immer den höchsten: CastSpellByName mit dem blossen Namen
nimmt ihn. Jetzt fragt der Knopf dieselbe Rangwahl wie die Klickzauber
(Klick/Klickzauber.lua, Z.RangFuerName) nach dem Charakter, auf den er
gerade zeigt, und trägt "Name(Rang N)" als Zauber, wenn der höchste
Rang für diesen zu hoch ist. Derselbe Schalter gilt für beide: "Rang
an die Stufe des Ziels anpassen" auf der Klickseite.

GRENZE: gewählt wird für den EINEN Charakter am Knopf. Eine
Gruppenfassung ("Gabe der Wildnis") trifft alle; wer in der Gruppe
niedriger ist als der Angezielte, bekommt sie dann womöglich nicht --
und bleibt in der Liste stehen, bis der Knopf auf ihn zeigt.

DAS FENSTER IST DAMIT GESCHÜTZT: ein Rahmen, an dem geschützte Kinder
hängen, darf im Kampf weder gezeigt, versteckt, bemessen noch verankert
werden, und SetAttribute ist dort ohnehin gesperrt. Darum fasst
Auffrischen im Kampf NICHTS an. Versteckt wird bei
PLAYER_REGEN_DISABLED -- das Ereignis kommt, bevor die Sperre greift.
]]
local _, S = ...

local W = S.kern.werte
local Sp = S.kern.speicher
local Kampf = S.kern.kampf

local M = {}
S.module.bufftracker = M

local ZEILEN_MAX = 8        -- mehr Buffs überwacht niemand zugleich
local NAMEN_MAX = 6         -- dann "+ n"
local BREITE = 240
local ZEILE = 16            -- die Kopfzeile
local REIHE = 20            -- eine Zeile je Buff, mit Knopf
local SYMBOL = 18
local RAND = 6
-- Die Größe des Fensters (0.97.1): EIN Maß für Schrift und Symbole,
-- über SetScale. So wachsen auch Breite und Abstände mit, und es gibt
-- nichts, das auseinanderlaufen kann.
local GROESSE_MIN, GROESSE_MAX, GROESSE_SCHRITT = 0.5, 2.5, 0.05
M.GROESSE_MIN, M.GROESSE_MAX, M.GROESSE_SCHRITT =
    GROESSE_MIN, GROESSE_MAX, GROESSE_SCHRITT
local FRAGEZEICHEN = "Interface\\Icons\\INV_Misc_QuestionMark"
local TAKT = 0.5            -- so lange sammelt ein Anstoß weitere

local function T(text)
    local L = S.kern.sprache
    if type(L) == "table" and type(L.T) == "function" then return L.T(text) end
    return text
end

-------------------------------------------------
-- Die Einstellung
-------------------------------------------------
local function Einstellung()
    local t = type(Sp) == "table" and type(Sp.Teil) == "function"
        and Sp.Teil("bufftracker") or nil
    if type(t) ~= "table" then return nil end
    if type(t["buffs"]) ~= "table" then t["buffs"] = {} end
    return t
end
M.Einstellung = Einstellung

-------------------------------------------------
-- DIE LISTE GEHÖRT DEM CHARAKTER (0.107.0)
--
-- Gefragt: "sind Bufftrackerlisten charakterbezogen?" -- sie hingen am
-- Profil, und zwei Charaktere mit demselben Profil teilten sich eine
-- Liste. Entschieden: "Bufftracker an den Charakter binden."
--
-- DIE LINIE: was von der KLASSE abhängt, gehört zum Charakter -- welche
-- Buffs überwacht werden und für wen sie gelten. Was Geschmack ist,
-- bleibt im Profil: ob der Tracker an ist, Größe und Lage des
-- Fensters. Dieselbe Linie wie bei den Klickprofilen.
--
-- WO: SanaProfile["bufftracker"][<Name - Realm>] = {buffs, fuer}.
-- SanaProfile gilt für das Konto und wechselt nicht mit dem Profil.
--
-- DER ERSTE BESUCH: hat der Charakter noch keinen Eintrag, bekommt er
-- eine KOPIE dessen, was im Profil steht -- niemand soll nach dem
-- Update mit leerer Liste dastehen. Danach gehen beide getrennte Wege;
-- die Liste im Profil wird nicht mehr gelesen und nicht mehr
-- geschrieben, sie bleibt nur Startwert für weitere Charaktere.
--
-- OHNE LESBAREN NAMEN (UnitName kann geheim sein) fällt Eigen() auf
-- die Profil-Liste zurück: lieber die alte Liste als gar keine.
-------------------------------------------------
local function Kopie(t)
    local k = {}
    for a, b in pairs(type(t) == "table" and t or {}) do
        k[a] = (type(b) == "table") and Kopie(b) or b
    end
    return k
end

local function Eigen()
    local profil = Einstellung()
    local P = S.kern.profil
    local wer = type(P) == "table" and type(P.Charakter) == "function"
        and P.Charakter() or nil
    local db = _G.SanaProfile
    if type(wer) ~= "string" or type(db) ~= "table" then return profil end
    if type(db["bufftracker"]) ~= "table" then db["bufftracker"] = {} end
    local t = db["bufftracker"][wer]
    if type(t) ~= "table" then
        t = {buffs = Kopie(profil and profil["buffs"]),
             fuer = Kopie(profil and profil["fuer"])}
        db["bufftracker"][wer] = t
    end
    if type(t["buffs"]) ~= "table" then t["buffs"] = {} end
    return t
end
M.Eigen = Eigen

function M.An()
    local t = Einstellung()
    return type(t) == "table" and t["an"] ~= false
end

function M.Groesse()
    local t = Einstellung()
    local g = W.Zahl(t and t["groesse"]) or 1
    return math.max(GROESSE_MIN, math.min(GROESSE_MAX, g))
end

-------------------------------------------------
-- FÜR WEN EIN BUFF GILT (0.99.0)
--
-- Verlangt: "kann man den Bufftracker auch mit Bedingungen versehen,
-- Dornen nur auf Nahkämpfer oder/und Tank-Rolle?"
--
-- Die ROLLE liest UnitGroupRolesAssigned je Mitglied. Ob jemand
-- NAHKÄMPFER ist, sagt der Client über ein Gruppenmitglied nicht --
-- nur seine KLASSE (UnitClass). Darum wählt der Nutzer je Buff selbst,
-- für welche Klassen und Rollen er gilt.
--
--   * NICHTS GEWÄHLT heißt: für alle. So bleibt jeder Buff aus 0.96.0,
--     was er war.
--   * EINES GENÜGT: wer eine der gewählten Rollen ODER eine der
--     gewählten Klassen hat, braucht den Buff.
--   * NICHT LESBAR (Rolle oder Klasse geheim): zählt nicht. Eine
--     Bedingung soll Meldungen wegnehmen, nicht falsche erzeugen.
--
-- Gespeichert unter "fuer": [Buffname] = {klassen = {TOKEN = true},
-- rollen = {TANK = true}}. Ein älteres Profil hat den Schlüssel nicht;
-- gelesen wird das als "keine Bedingung", angelegt beim Schreiben.
-------------------------------------------------
M.ROLLEN = {"TANK", "HEALER", "DAMAGER"}
local ARTEN = {klasse = "klassen", rolle = "rollen"}

local function FuerVon(buff)
    local t = Eigen()
    local alle = type(t) == "table" and t["fuer"]
    local f = type(alle) == "table" and alle[buff]
    if type(f) ~= "table" then return nil end
    return f
end

-------------------------------------------------
-- NUR ICH SELBST (0.163.0)
--
-- Gefragt: "beachtet der Bufftracker auch Buffs, die man sich nur
-- selber geben kann, wie zum Beispiel Inneres Feuer beim Priester".
-- Bis hierher nicht: geprüft wurde jedes Mitglied, und in der Gruppe
-- standen alle anderen dauerhaft als "fehlt" da.
--
-- VON HAND GEWÄHLT, je Buff, neben Rollen und Klassen. Der Client hat
-- C_Spell.IsSelfBuff(spellID) ("only applies effects to the player"),
-- aber was es für Inneres Feuer auf diesem Client sagt, ist nicht
-- gemessen -- und eine falsche Antwort nähme einen Gruppenbuff still
-- aus der Liste. Darum entscheidet der Nutzer.
--
-- GEPRÜFT WIRD DANN "player" UND SONST NIEMAND, der Knopf zielt auf
-- "player". Nicht über UnitIsUnit an raid1..n: das kann geheim sein,
-- und "player" gibt es immer. Rollen und Klassen gelten zusätzlich --
-- "nur ich, und nur als Katze" bleibt möglich.
--
-- Gespeichert als fuer[Buff].selbst = true.
-------------------------------------------------
function M.NurSelbst(buff)
    local f = FuerVon(buff)
    return f ~= nil and f.selbst == true
end

local function FuerLeer(f)
    return f.selbst ~= true
        and not next(type(f.klassen) == "table" and f.klassen or {})
        and not next(type(f.rollen) == "table" and f.rollen or {})
end

-- an == nil schaltet um.
function M.SelbstStellen(buff, an)
    local t = Eigen()
    if type(t) ~= "table" or type(buff) ~= "string" or buff == "" then
        return false
    end
    if type(t["fuer"]) ~= "table" then t["fuer"] = {} end
    local f = t["fuer"][buff]
    if type(f) ~= "table" then f = {} t["fuer"][buff] = f end
    if an == nil then an = f.selbst ~= true end
    f.selbst = an and true or nil
    if FuerLeer(f) then t["fuer"][buff] = nil end
    M.Anstossen()
    return true
end

-- Zwei sortierte Listen: die gewählten Klassen und die Rollen.
function M.Fuer(buff)
    local f = FuerVon(buff)
    local klassen, rollen = {}, {}
    if f then
        for k in pairs(type(f.klassen) == "table" and f.klassen or {}) do
            klassen[#klassen + 1] = k
        end
        for r in pairs(type(f.rollen) == "table" and f.rollen or {}) do
            rollen[#rollen + 1] = r
        end
    end
    table.sort(klassen)
    table.sort(rollen)
    return klassen, rollen
end

-- Die Klassen dieses Clients, in Blizzards Reihenfolge, und ihr Name
-- in der Sprache des Clients. Ohne CLASS_SORT_ORDER die neun, die es
-- überall gibt.
local KLASSEN_IMMER = {"WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST",
    "SHAMAN", "MAGE", "WARLOCK", "DRUID"}
-------------------------------------------------
-- DER DRUIDE IST EIN SONDERFALL (0.99.1)
--
-- Gemeldet: "für den Druiden fehlt die Form, es müsste Druide (Katze),
-- Druide (Bär), Druide (Eule), Druide (Heiler)."
--
-- ES ZÄHLT DIE FORM, DIE ER JETZT TRÄGT (0.103.1). Zu lesen an der
-- Kraft (Wut = Bär, Energie = Katze, UnitPowerType) und an der
-- Formaura (ihr Name aus C_Spell.GetSpellName zur Kennung, verglichen
-- mit den Buffs). Ohne Form ist er weder Katze noch Bär noch Eule.
-- "Heiler" ist, wer die Baumgestalt trägt oder -- ohne Form -- die
-- Rolle Heiler hat.
--
-- BIS 0.103.0 MERKTE SICH SANA die zuletzt gesehene Form, und die
-- Rolle Tank oder Heiler ging vor. Gemeldet: "ich wechsele in Katze,
-- Dornen wird als fehlend angezeigt (korrekt); ich wechsele wieder
-- zurück zu normal, die Anzeige bleibt weiterhin sichtbar (nicht
-- korrekt)". Das Merken war meine Annahme, was gewollt ist -- sie war
-- falsch. Jetzt gilt, was zu sehen ist, und nichts wird behalten.
-------------------------------------------------
M.DRUIDENARTEN = {"CAT", "BEAR", "OWL", "HEAL"}
local FORMAURA = {              -- Kennung -> Art; nur für den NAMEN
    [768] = "CAT",              -- Katzengestalt
    [5487] = "BEAR", [9634] = "BEAR",   -- Bärengestalt, Terrorbärengestalt
    [24858] = "OWL",            -- Mondkingestalt
    [33891] = "HEAL",           -- Baum des Lebens
}
local ARTNAME = {CAT = "Katze", BEAR = "Bär", OWL = "Eule", HEAL = "Heiler"}

local formname
local function Formnamen()
    if formname then return formname end
    local sp = C_Spell
    if type(sp) ~= "table" then return {} end
    local t = {}
    for id, art in pairs(FORMAURA) do
        local n = W.Ruf(sp.GetSpellName, id)
        if W.Lesbar(n) and type(n) == "string" and n ~= "" then t[n] = art end
    end
    -- Erst merken, wenn etwas da ist: beim Laden kann der Client die
    -- Namen noch schuldig sein.
    if next(t) then formname = t end
    return t
end

-- Die Form, die der Druide JETZT trägt, oder nil.
local function FormJetzt(einheit, menge)
    local _, kraft = W.Ruf(UnitPowerType, einheit)
    if W.Lesbar(kraft) then
        if kraft == "RAGE" then return "BEAR" end
        if kraft == "ENERGY" then return "CAT" end
    end
    if type(menge) == "table" then
        for name, art in pairs(Formnamen()) do
            if menge[name] then return art end
        end
    end
    return nil
end

-- menge: die Buffnamen der Einheit (Pruefen hat sie ohnehin gelesen).
local function DruidenArt(einheit, menge)
    local jetzt = FormJetzt(einheit, menge)
    if jetzt then return jetzt end
    local rolle = W.Ruf(UnitGroupRolesAssigned, einheit)
    if W.Lesbar(rolle) and rolle == "HEALER" then return "HEAL" end
    return nil
end
M.DruidenArt = DruidenArt

-- Die Klassen zur Auswahl; hinter dem Druiden seine vier Arten.
function M.Klassen()
    local t = CLASS_SORT_ORDER
    if not (type(t) == "table" and #t > 0) then t = KLASSEN_IMMER end
    local liste = {}
    for _, k in ipairs(t) do
        liste[#liste + 1] = k
        if k == "DRUID" then
            for _, art in ipairs(M.DRUIDENARTEN) do
                liste[#liste + 1] = "DRUID:" .. art
            end
        end
    end
    return liste
end
function M.KlassenName(token)
    local klasse, art = string.match(tostring(token), "^(%u+):(%u+)$")
    local t = LOCALIZED_CLASS_NAMES_MALE
    local n = type(t) == "table" and t[klasse or token]
    if not (type(n) == "string" and n ~= "") then n = klasse or token end
    if art then
        local L = S.kern.sprache
        local wort = ARTNAME[art] or art
        if type(L) == "table" and type(L.T) == "function" then wort = L.T(wort) end
        return n .. " (" .. wort .. ")"
    end
    return n
end

-- Braucht diese Einheit den Buff?
local function Braucht(buff, einheit, menge)
    local klassen, rollen = M.Fuer(buff)
    if #klassen == 0 and #rollen == 0 then return true end
    local f = FuerVon(buff)
    if #rollen > 0 then
        local rolle = W.Ruf(UnitGroupRolesAssigned, einheit)
        if W.Lesbar(rolle) and f.rollen[rolle] then return true end
    end
    if #klassen > 0 then
        local _, klasse = W.Ruf(UnitClass, einheit)
        if W.Lesbar(klasse) then
            if f.klassen[klasse] then return true end
            if klasse == "DRUID" then
                local art = DruidenArt(einheit, menge)
                if art and f.klassen["DRUID:" .. art] then return true end
            end
        end
    end
    return false
end
M.Braucht = Braucht

-- art ist "klasse" oder "rolle"; an == nil schaltet um.
function M.FuerStellen(buff, art, wert, an)
    local t = Eigen()
    local feld = ARTEN[art]
    if type(t) ~= "table" or not feld or type(buff) ~= "string" or buff == ""
        or type(wert) ~= "string" or wert == "" then
        return false
    end
    if type(t["fuer"]) ~= "table" then t["fuer"] = {} end
    local f = t["fuer"][buff]
    if type(f) ~= "table" then f = {} t["fuer"][buff] = f end
    if type(f[feld]) ~= "table" then f[feld] = {} end
    if an == nil then an = not f[feld][wert] end
    f[feld][wert] = an and true or nil
    -- Leer geworden: der Eintrag verschwindet, wie ein abgewählter Buff.
    if FuerLeer(f) then t["fuer"][buff] = nil end
    M.Anstossen()
    return true
end

-- Alle Bedingungen eines Buffs weg: er gilt wieder für alle (0.99.2).
function M.FuerLeeren(buff)
    local t = Eigen()
    if type(t) ~= "table" or type(buff) ~= "string" or buff == "" then return false end
    if type(t["fuer"]) == "table" then t["fuer"][buff] = nil end
    M.Anstossen()
    return true
end

-- Die ausgewählten Buffnamen, sortiert.
function M.Gewaehlt()
    local t = Eigen()
    local liste = {}
    if type(t) ~= "table" then return liste end
    for name, an in pairs(t["buffs"]) do
        if an == true and type(name) == "string" then
            liste[#liste + 1] = name
        end
    end
    table.sort(liste)
    return liste
end

-- Die Namen aller gelernten Dauerbuffs, sortiert, jeder einmal.
function M.Bekannt()
    local A = S.module.auren
    local karte = type(A) == "table" and type(A.DauerKarte) == "function"
        and A.DauerKarte() or nil
    local liste, drin = {}, {}
    local sp = C_Spell
    if type(karte) ~= "table" or type(sp) ~= "table"
        or type(sp.GetSpellName) ~= "function" then
        return liste, drin
    end
    for id in pairs(karte) do
        local name = W.Ruf(sp.GetSpellName, id)
        if W.Lesbar(name) and type(name) == "string" and name ~= "" then
            if not drin[name] then liste[#liste + 1] = name end
            -- Je Name die KLEINSTE Kennung: pairs ist ungeordnet, und
            -- das Symbol soll nicht von Lauf zu Lauf ein anderes sein.
            if type(id) == "number" and (not drin[name] or id < drin[name]) then
                drin[name] = id
            elseif not drin[name] then
                drin[name] = id
            end
        end
    end
    table.sort(liste)
    return liste, drin
end

-- Das Symbol zu einem Buffnamen, über eine der gelernten Kennungen.
function M.Symbol(name)
    local _, kennung = M.Bekannt()
    local id = kennung[name]
    local sp = C_Spell
    if id == nil or type(sp) ~= "table" then return nil end
    local bild = W.Ruf(sp.GetSpellTexture, id)
    if not W.Lesbar(bild) then return nil end
    return bild
end

-------------------------------------------------
-- Die Einheiten der Gruppe
--
-- Im Schlachtzug raid1..n (der Spieler ist einer davon), in der
-- Gruppe der Spieler und party1..n-1, allein nur der Spieler.
-------------------------------------------------
local function Einheiten()
    local n = W.Zahl(W.Ruf(GetNumGroupMembers)) or 0
    local liste = {}
    if n > 0 and W.Bool(W.Ruf(IsInRaid), false) then
        for i = 1, n do liste[i] = "raid" .. i end
        return liste
    end
    liste[1] = "player"
    for i = 1, n - 1 do liste[#liste + 1] = "party" .. i end
    return liste
end
M.Einheiten = Einheiten

local function AurenLesbar()
    local cs = C_Secrets
    if type(cs) == "table" and type(cs.ShouldAurasBeSecret) == "function" then
        local geheim = W.Ruf(cs.ShouldAurasBeSecret)
        if not W.Lesbar(geheim) then return false end
        return not geheim
    end
    return Kampf.Frei() and true or false
end

-- Die Namen der hilfreichen Auren EINER Einheit als Menge -- oder nil,
-- wenn auch nur ein Name nicht zu lesen war: dann gibt es über diese
-- Einheit keine Aussage, und "fehlt" zu sagen wäre geraten.
local function Buffnamen(einheit)
    local cu = C_UnitAuras
    if type(cu) ~= "table" or type(cu.GetAuraDataByIndex) ~= "function" then
        return nil
    end
    local menge = {}
    for i = 1, 40 do
        local a = W.Ruf(cu.GetAuraDataByIndex, einheit, i, "HELPFUL")
        if type(a) ~= "table" then break end
        local name = a.name
        if not W.Lesbar(name) or type(name) ~= "string" then return nil end
        menge[name] = true
    end
    return menge
end

-- Zählt diese Einheit? Wer nicht da, nicht verbunden, tot oder außer
-- Sichtweite ist, dem kann man gerade nichts geben -- und seine Auren
-- sind außer Sichtweite auch nicht verlässlich zu lesen.
local function Zaehlt(einheit)
    if not W.Bool(W.Ruf(UnitExists, einheit), false) then return false end
    if not W.Bool(W.Ruf(UnitIsConnected, einheit), true) then return false end
    if W.Bool(W.Ruf(UnitIsDeadOrGhost, einheit), false) then return false end
    local sichtbar = W.Ruf(UnitIsVisible, einheit)
    if W.Lesbar(sichtbar) and sichtbar == false then return false end
    return true
end

-------------------------------------------------
-- M.Pruefen: wem fehlt was?
--
-- Gibt eine Liste {buff = <Name>, fehlt = {<Spielername>, ...},
-- einheiten = {<Einheit>, ...}} für jeden ausgewählten Buff, der
-- jemandem fehlt -- oder nil, wenn gerade nicht geprüft werden kann
-- (Kampf). Beide Listen laufen gleich; wer gemessen außer Reichweite
-- des Zaubers ist, steht hinten. einheiten[1] ist damit der, den der
-- Knopf als Nächsten versorgt.
-------------------------------------------------
local function ZuWeit(buff, einheit)
    local sp = C_Spell
    if type(sp) ~= "table" then return false end
    local drin = W.Ruf(sp.IsSpellInRange, buff, einheit)
    return W.Lesbar(drin) and drin == false
end

function M.Pruefen()
    if not AurenLesbar() then return nil end
    local gewaehlt = M.Gewaehlt()
    local ergebnis = {}
    if #gewaehlt == 0 then return ergebnis end

    -- Je Buff zwei Stapel: erreichbar und zu weit.
    local nah, fern = {}, {}
    local selbst = {}
    for _, buff in ipairs(gewaehlt) do
        nah[buff], fern[buff] = {}, {}
        if M.NurSelbst(buff) then selbst[buff] = true end
    end

    for _, einheit in ipairs(Einheiten()) do
        if Zaehlt(einheit) then
            local menge = Buffnamen(einheit)
            local wer = W.Ruf(UnitName, einheit)
            if menge and W.Lesbar(wer) and type(wer) == "string" then
                for _, buff in ipairs(gewaehlt) do
                    if not selbst[buff] and not menge[buff]
                        and Braucht(buff, einheit, menge) then
                        local stapel = ZuWeit(buff, einheit) and fern[buff] or nah[buff]
                        stapel[#stapel + 1] = {wer, einheit}
                    end
                end
            end
        end
    end

    -- NUR ICH SELBST (0.163.0): "player" und sonst niemand.
    if next(selbst) and Zaehlt("player") then
        local menge = Buffnamen("player")
        local wer = W.Ruf(UnitName, "player")
        if menge and W.Lesbar(wer) and type(wer) == "string" then
            for _, buff in ipairs(gewaehlt) do
                if selbst[buff] and not menge[buff]
                    and Braucht(buff, "player", menge) then
                    nah[buff][1] = {wer, "player"}
                end
            end
        end
    end

    for _, buff in ipairs(gewaehlt) do
        local namen, einheiten = {}, {}
        for _, stapel in ipairs({nah[buff], fern[buff]}) do
            for _, paar in ipairs(stapel) do
                namen[#namen + 1], einheiten[#einheiten + 1] = paar[1], paar[2]
            end
        end
        if #namen > 0 then
            ergebnis[#ergebnis + 1] = {buff = buff, fehlt = namen,
                einheiten = einheiten}
        end
    end
    return ergebnis
end

-- Eine Zeile der Anzeige: "Buff: A, B, C + 2".
local function Zeile(eintrag)
    local namen = eintrag.fehlt
    local teile = {}
    for i = 1, math.min(#namen, NAMEN_MAX) do teile[i] = namen[i] end
    local text = eintrag.buff .. ": " .. table.concat(teile, ", ")
    if #namen > NAMEN_MAX then
        text = text .. " + " .. (#namen - NAMEN_MAX)
    end
    return text
end
M.Zeile = Zeile

-------------------------------------------------
-- Das Fenster
--
-- Gebaut beim ersten Bedarf. Verschoben wird es mit der linken
-- Maustaste; die Lage steht im Profil, gegen die Bildmitte gemerkt.
-------------------------------------------------
local fenster = nil
local zustand = {gezeigt = false, zeilen = 0}
M.zustand = zustand
-- Für den Bericht und die Prüfung: das Fenster, wenn es schon gebaut ist.
function M.Fenster() return fenster end

-- Größe und Lage gehören zusammen: der Versatz eines SetPoint zählt in
-- den Einheiten des Rahmens, der verankert wird -- also in seiner
-- eigenen Skala. Gemerkt ist die Lage in den Einheiten von UIParent;
-- darum geteilt durch die Größe, sonst wanderte das Fenster mit jedem
-- Rastpunkt des Reglers.
local function LageSetzen()
    local t = Einstellung()
    local x = W.Zahl(t and t["x"]) or 0
    local y = W.Zahl(t and t["y"]) or 160
    local g = M.Groesse()
    W.Gelingt(fenster.SetScale, fenster, g)
    fenster:ClearAllPoints()
    fenster:SetPoint("CENTER", UIParent, "CENTER", x / g, y / g)
end

-- Das Fenster ist geschützt; im Kampf wird die Größe vorgemerkt und
-- danach nachgeholt (Kern/Kampf).
function M.GroesseStellen(wert)
    local t = Einstellung()
    local g = W.Zahl(wert)
    if type(t) ~= "table" or not g then return false end
    t["groesse"] = math.max(GROESSE_MIN, math.min(GROESSE_MAX, g))
    if fenster then Kampf.Aufschieben("bufftracker-groesse", LageSetzen) end
    return true
end

local function Bauen()
    if fenster then return fenster end
    local f = CreateFrame("Frame", S.NAME .. "Bufftracker", UIParent)
    f:SetSize(BREITE, ZEILE + 2 * RAND)
    W.Gelingt(f.SetFrameStrata, f, "MEDIUM")
    W.Gelingt(f.SetClampedToScreen, f, true)

    local grund = f:CreateTexture(nil, "BACKGROUND")
    grund:SetAllPoints(f)
    grund:SetColorTexture(0, 0, 0, 0.55)
    f.grund = grund

    local kopf = f:CreateFontString(nil, "OVERLAY")
    W.Gelingt(kopf.SetFontObject, kopf, "GameFontNormalSmall")
    kopf:SetPoint("TOPLEFT", f, "TOPLEFT", RAND, -RAND)
    kopf:SetText(T("Fehlende Buffs"))
    f.kopf = kopf

    f.zeilen, f.knoepfe = {}, {}
    for i = 1, ZEILEN_MAX do
        local oben = -RAND - ZEILE - (i - 1) * REIHE
        -- Der Knopf. Auf einem Client ohne die Vorlage wirft
        -- CreateFrame; dann bleibt es bei der Liste ohne Knopf.
        local k = W.Ruf(CreateFrame, "Button", S.NAME .. "BufftrackerKnopf" .. i,
            f, "SecureActionButtonTemplate")
        if type(k) == "table" then
            k:SetSize(SYMBOL, SYMBOL)
            k:SetPoint("TOPLEFT", f, "TOPLEFT", RAND, oben - (REIHE - SYMBOL) / 2)
            W.Gelingt(k.RegisterForClicks, k, "LeftButtonUp", "LeftButtonDown")
            W.Gelingt(k.SetAttribute, k, "type", "spell")
            local bild = k:CreateTexture(nil, "ARTWORK")
            bild:SetAllPoints(k)
            W.Gelingt(bild.SetTexCoord, bild, 0.07, 0.93, 0.07, 0.93)
            k.symbol = bild
            local licht = k:CreateTexture(nil, "HIGHLIGHT")
            licht:SetAllPoints(k)
            licht:SetColorTexture(1, 1, 1, 0.25)
            k:Hide()
            f.knoepfe[i] = k
        end

        local z = f:CreateFontString(nil, "OVERLAY")
        W.Gelingt(z.SetFontObject, z, "GameFontHighlightSmall")
        z:SetPoint("TOPLEFT", f, "TOPLEFT", RAND + SYMBOL + 4,
            oben - (REIHE - 10) / 2)
        z:SetPoint("RIGHT", f, "RIGHT", -RAND, 0)
        W.Gelingt(z.SetJustifyH, z, "LEFT")
        W.Gelingt(z.SetWordWrap, z, false)
        f.zeilen[i] = z
    end

    -- Verschieben. Das Fenster ist geschützt (siehe Kopf), aber es
    -- steht nur außerhalb des Kampfes -- und dort darf es wandern.
    W.Gelingt(f.SetMovable, f, true)
    W.Gelingt(f.EnableMouse, f, true)
    W.Gelingt(f.RegisterForDrag, f, "LeftButton")
    -- EIN ZUG, DER IN DEN KAMPF HINEINREICHT (0.168.6, Revision Fund
    -- 2.8): das Fenster trägt sichere Knöpfe. Der Zug wird bei
    -- PLAYER_REGEN_DISABLED beendet (unten, vor dem Verstecken); das
    -- Loslassen im Kampf findet den Merker dann gelöscht.
    f:SetScript("OnDragStart", function(self)
        if type(InCombatLockdown) == "function" and InCombatLockdown() then return end
        self.sanaZieht = true
        W.Gelingt(self.StartMoving, self)
    end)
    f:SetScript("OnDragStop", function(self)
        if not self.sanaZieht then return end
        self.sanaZieht = nil
        W.Gelingt(self.StopMovingOrSizing, self)
        local t = Einstellung()
        local mx, my = W.Ruf(self.GetCenter, self)
        local ux, uy = W.Ruf(UIParent.GetCenter, UIParent)
        if type(t) == "table" and type(mx) == "number" and type(my) == "number"
            and type(ux) == "number" and type(uy) == "number" then
            -- GetCenter zählt in der Skala des Fensters; mal Größe
            -- sind es die Einheiten von UIParent.
            local g = M.Groesse()
            t["x"], t["y"] = mx * g - ux, my * g - uy
        end
    end)

    f:Hide()
    fenster = f
    LageSetzen()
    return f
end

-------------------------------------------------
-- Auffrischen: prüfen und zeigen
-------------------------------------------------
-- Was der Knopf wirkt: der blosse Name (dann nimmt der Client den
-- höchsten Rang) oder "Name(Rang N)", wenn der höchste für diesen
-- Charakter zu hoch ist. Die Rangwahl gehört den Klickzaubern; die
-- Datei lädt NACH dieser, darum zur Laufzeit gefragt.
function M.Zauber(buff, einheit)
    local Z = S.klick
    if type(Z) ~= "table" or type(Z.RangFuerName) ~= "function" then
        return buff
    end
    local voll = W.Ruf(Z.RangFuerName, buff, einheit)
    if type(voll) == "string" and voll ~= "" then return voll end
    return buff
end

local function Auffrischen()
    -- IM KAMPF NICHTS ANFASSEN: das Fenster ist geschützt. Versteckt
    -- hat es der Lauscher unten bei PLAYER_REGEN_DISABLED, und nach
    -- dem Kampf stößt PLAYER_REGEN_ENABLED neu an.
    if not Kampf.Frei() then
        zustand.gezeigt, zustand.zeilen = false, 0
        return 0
    end
    local ergebnis = M.An() and M.Pruefen() or nil
    if type(ergebnis) ~= "table" or #ergebnis == 0 then
        -- Aus, nichts ausgewählt oder alle versorgt: weg -- und die
        -- Knöpfe ohne Zauber. Ein Knopf im versteckten Fenster ist
        -- zwar nicht zu treffen, aber er soll auch nichts tragen.
        if fenster then
            for _, k in pairs(fenster.knoepfe) do
                W.Gelingt(k.SetAttribute, k, "spell", nil)
                W.Gelingt(k.SetAttribute, k, "unit", nil)
                k:Hide()
            end
            fenster:Hide()
        end
        zustand.gezeigt, zustand.zeilen = false, 0
        return 0
    end
    local f = Bauen()
    local n = math.min(#ergebnis, ZEILEN_MAX)
    for i = 1, ZEILEN_MAX do
        local z, k = f.zeilen[i], f.knoepfe[i]
        local e = i <= n and ergebnis[i] or nil
        if e then
            z:SetText(Zeile(e))
            z:Show()
        else
            z:SetText("")
            z:Hide()
        end
        if k then
            -- Ohne Eintrag auch ohne Zauber: ein versteckter Knopf
            -- soll nichts mehr tragen, was jemand auslösen könnte.
            local zauber = e and M.Zauber(e.buff, e.einheiten[1]) or nil
            k._sanaZauber = zauber
            W.Gelingt(k.SetAttribute, k, "spell", zauber)
            W.Gelingt(k.SetAttribute, k, "unit", e and e.einheiten[1] or nil)
            if e then
                W.Gelingt(k.symbol.SetTexture, k.symbol,
                    M.Symbol(e.buff) or FRAGEZEICHEN)
                k:Show()
            else
                k:Hide()
            end
        end
    end
    f:SetSize(BREITE, ZEILE + n * REIHE + 2 * RAND)
    f:Show()
    zustand.gezeigt, zustand.zeilen = true, n
    return n
end
M.Auffrischen = Auffrischen

-- Ein Anstoß. Mehrere in kurzer Folge (ein Schlachtzug, der sich
-- durchbufft) geben EINE Prüfung: der Takt wartet TAKT Sekunden und
-- stellt sich dann selbst ab.
local taktgeber = CreateFrame("Frame")
M.taktgeber = taktgeber      -- für die Prüfung: läuft ein Takt?
local wartet, seit = false, 0
local function Takt(_, vergangen)
    seit = seit + (W.Zahl(vergangen) or 0)
    if seit < TAKT then return end
    wartet = false
    taktgeber:SetScript("OnUpdate", nil)
    Auffrischen()
end
local function Anstossen()
    if wartet then return end
    wartet, seit = true, 0
    taktgeber:SetScript("OnUpdate", Takt)
end
M.Anstossen = Anstossen

-------------------------------------------------
-- Bedienen
-------------------------------------------------
function M.Umschalten(an)
    local t = Einstellung()
    if type(t) ~= "table" then return false end
    t["an"] = an and true or false
    Auffrischen()
    return t["an"]
end

function M.Waehlen(name, an)
    local t = Eigen()
    if type(t) ~= "table" or type(name) ~= "string" or name == "" then
        return false
    end
    -- Abwählen LÖSCHT den Schlüssel: ein false bliebe im Profil stehen
    -- und in jeder Liste, die über die Tabelle läuft.
    t["buffs"][name] = an and true or nil
    -- Mit dem Buff geht seine Bedingung: sonst gälte sie stumm weiter,
    -- wenn er später wieder gewählt wird.
    if not an and type(t["fuer"]) == "table" then t["fuer"][name] = nil end
    Auffrischen()
    return true
end

function M.Bericht()
    local z = {}
    z[#z + 1] = "Bufftracker: " .. (M.An() and "an" or "aus")
        .. "   Auren lesbar: " .. (AurenLesbar() and "ja" or "nein (Kampf)")
    local gewaehlt = M.Gewaehlt()
    z[#z + 1] = string.format("Größe: %.2f", M.Groesse())
    do
        local P = S.kern.profil
        local wer = type(P) == "table" and type(P.Charakter) == "function"
            and P.Charakter() or nil
        z[#z + 1] = "Liste von: " .. (wer or "dem Profil (Name nicht lesbar)")
    end
    z[#z + 1] = "Überwacht (" .. #gewaehlt .. "): "
        .. (#gewaehlt > 0 and table.concat(gewaehlt, ", ") or "nichts")
    for _, buff in ipairs(gewaehlt) do
        local klassen, rollen = M.Fuer(buff)
        if M.NurSelbst(buff) then
            z[#z + 1] = "  nur ich selbst: " .. buff
        end
        if #klassen + #rollen > 0 then
            z[#z + 1] = "  nur für " .. buff .. ": "
                .. table.concat(rollen, ", ")
                .. ((#rollen > 0 and #klassen > 0) and ", " or "")
                .. table.concat(klassen, ", ")
        end
    end
    z[#z + 1] = "Gelernte Dauerbuffs: " .. #(M.Bekannt())
        .. "   Einheiten: " .. #Einheiten()
    local ergebnis = M.Pruefen()
    if type(ergebnis) ~= "table" then
        z[#z + 1] = "Im Kampf wird nicht geprüft."
    elseif #ergebnis == 0 then
        z[#z + 1] = "Niemandem fehlt etwas."
    else
        for _, e in ipairs(ergebnis) do
            z[#z + 1] = "  " .. Zeile(e) .. "   (Knopf: "
                .. tostring(e.einheiten[1]) .. ", wirkt "
                .. tostring(M.Zauber(e.buff, e.einheiten[1])) .. ")"
        end
    end
    return z
end

-------------------------------------------------
-- Ereignisse
-------------------------------------------------
local lauscher = CreateFrame("Frame")
-- UNIT_DISPLAYPOWER (0.103.1): ein Druide wechselt mit der Form die
-- Kraft, und daran hängt die Formbedingung. UNIT_AURA kommt dabei
-- meist auch -- aber "meist" soll nicht entscheiden, ob die Anzeige
-- nach dem Formwechsel stimmt.
for _, name in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "UNIT_AURA",
    "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
    "UNIT_DISPLAYPOWER"}) do
    local kann = S.kern.kann
    if type(kann) ~= "table" or type(kann.EreignisGilt) ~= "function"
        or W.Bool(W.Ruf(kann.EreignisGilt, name), false) then
        W.Gelingt(lauscher.RegisterEvent, lauscher, name)
    end
end
lauscher:SetScript("OnEvent", function(_, ereignis, einheit)
    if ereignis == "PLAYER_REGEN_DISABLED" then
        -- SOFORT weg, nicht erst nach dem Takt: im Kampf soll nichts
        -- stehen, was nicht mehr geprüft wird.
        if fenster and fenster.sanaZieht then
            local stop = fenster:GetScript("OnDragStop")
            if type(stop) == "function" then pcall(stop, fenster) end
        end
        if fenster then fenster:Hide() end
        zustand.gezeigt, zustand.zeilen = false, 0
        return
    end
    -- UNIT_AURA FEUERT FUER JEDE EINHEIT IN SICHTWEITE (0.168.9,
    -- Revision Fund 4.10). Bis dahin stieß jedes davon die Prüfung an
    -- -- auch bei ausgeschaltetem Tracker und für Einheiten, die er
    -- nie ansieht. Geprüft werden nur der Spieler und die Gruppe.
    if ereignis == "UNIT_AURA" or ereignis == "UNIT_DISPLAYPOWER" then
        if not M.An() then return end
        if W.Lesbar(einheit) and type(einheit) == "string"
            and einheit ~= "player"
            and einheit:sub(1, 5) ~= "party" and einheit:sub(1, 4) ~= "raid" then
            return
        end
    end
    Anstossen()
end)
