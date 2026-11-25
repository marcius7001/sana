--[[
Der Hinweis auf eine neuere Version (0.120.0).

Verlangt: "wie bekommen wir noch eine Updateinformation in das Addon,
dass der Spieler bei Start einen Hinweis erhält, dass eine neue Version
auf Curse verfügbar ist".

EIN ADDON KANN NICHT INS NETZ. Was es kann: mit anderen Spielern reden,
die dasselbe Addon haben. Jeder sagt seiner Gilde und seiner Gruppe,
welche Version er hat; wer eine höhere hört, als er selbst trägt, weiß,
dass es eine neuere gibt. Das ist der Weg, den alle großen Addons
gehen -- und er heißt auch: wer allein spielt und in keiner Gilde ist,
erfährt nichts.

DIE SCHNITTSTELLE (Blizzard_APIDocumentationGenerated/
ChatInfoDocumentation.lua, forever):
    C_ChatInfo.RegisterAddonMessagePrefix(prefix)        :469
    C_ChatInfo.SendAddonMessage(prefix, text, chatType)  :516
    Ereignis CHAT_MSG_ADDON (prefix, text, channel, sender ...)  :801
    C_ChatInfo.InChatMessagingLockdown()                 :293
SendAddonMessage nimmt KEINE Geheimwerte (SecretArguments =
"NotAllowed") -- gesendet wird nur die eigene Versionsnummer, und die
ist keiner. Was ankommt, kann in einer Nachrichtensperre geheim sein;
darum wird es erst gelesen, wenn W.Lesbar es erlaubt.

WAS GESENDET WIRD: die Version, drei Zahlen mit Punkten, sonst nichts.
WANN: beim Betreten der Welt an die Gilde, und an die Gruppe, wenn sie
sich ändert -- je Kanal höchstens einmal in der Minute, nie im Kampf
und nie in einer Nachrichtensperre. Und als ANTWORT: hört jemand eine
ÄLTERE Version, sagt er seine (gedrosselt wie alles) -- so erfährt der
andere es sofort und nicht erst beim nächsten Gruppenwechsel.

WAS GEGLAUBT WIRD: nur drei Zahlen, jede höchstens vierstellig. Ein
anderer Client kann schicken, was er will; mehr als "es gibt eine
höhere Nummer" kann er uns damit nicht einreden, und der Hinweis ist
eine Zeile im Chat.

DER HINWEIS: einmal je Sitzung und je Version, und -- das war die
Bitte -- BEIM START: die höchste gehörte Version wird kontoweit
gemerkt (SanaProfile.updateGesehen) und beim nächsten Anmelden
gemeldet, solange sie höher ist als die eigene. Nach dem Update fällt
der Vermerk weg.

ABSCHALTBAR auf der Seite "Einstellungen" (SanaProfile.updateAus).
Abgeschaltet wird der HINWEIS, nicht das Antworten: wer selbst nichts
wissen will, hilft den anderen trotzdem.

IM SPIEL ZU MESSEN und hier nicht: ob Forever Addon-Nachrichten in
Gilde und Gruppe zustellt. /sana update druckt, was gesendet und
gehört wurde.
]]
local _, S = ...

local M = {}
S.module.update = M

local W = S.kern.werte
local Kann = S.kern.kann

-- Höchstens 16 Zeichen (die Grenze des Clients); der Name kommt aus
-- Kern/Kennung und steht nicht als Zeichenkette hier.
local PRAEFIX = (tostring(S.PRAEFIX or "") .. "Ver"):sub(1, 16)
M.PRAEFIX = PRAEFIX
local PAUSE = 60            -- Sekunden zwischen zwei Sendungen je Kanal

M.gesendet, M.gehoert = 0, 0
M.abgelehnt = 0             -- Sendungen, die der Client nicht annahm
M.letztes = nil             -- das Ergebnis des letzten Sendens
-- Die Ergebniswerte: aus dem Enum, wo es da ist, sonst die Zahlen aus
-- ChatConstantsDocumentation.lua:151-163 (forever).
do
    local E = type(Enum) == "table" and Enum.SendAddonMessageResult
    M.ERFOLG = (type(E) == "table" and E.Success) or 0
    M.GEDROSSELT = (type(E) == "table" and E.AddonMessageThrottle) or 3
    M.KANAL_GEDROSSELT = (type(E) == "table" and E.ChannelThrottle) or 8
end
M.letzter = nil             -- letzte gehörte Version, gleich welche
local zuletzt = {}          -- Kanal -> GetTime() der letzten Sendung
local abgesagt = {}         -- Kanal -> GetTime() der letzten Absage
local ABSAGE_PAUSE = 10
M.ABSAGE_PAUSE = ABSAGE_PAUSE
local gemeldet = {}         -- Version -> true, in dieser Sitzung gemeldet

-- "0.119.1" -> 0, 119, 1. Alles andere: nil.
function M.Zahlen(text)
    if type(text) ~= "string" then return nil end
    local a, b, c = text:match("^(%d%d?%d?%d?)%.(%d%d?%d?%d?)%.(%d%d?%d?%d?)$")
    if not a then return nil end
    return tonumber(a), tonumber(b), tonumber(c)
end

-- Ist "neu" eine höhere Version als "alt"? Unlesbares ist nie höher.
function M.Neuer(neu, alt)
    local a1, b1, c1 = M.Zahlen(neu)
    local a2, b2, c2 = M.Zahlen(alt)
    if not a1 or not a2 then return false end
    if a1 ~= a2 then return a1 > a2 end
    if b1 ~= b2 then return b1 > b2 end
    return c1 > c2
end

function M.Eigene()
    return tostring(S.VERSION or "0.0.0")
end

local function Profil()
    local p = _G.SanaProfile
    return (type(p) == "table") and p or nil
end

function M.An()
    local p = Profil()
    return not (p and p["updateAus"] == true)
end

function M.Setzen(an)
    local p = Profil()
    if not p then return false end
    p["updateAus"] = (not an) and true or nil
    return true
end

-- Die höchste Version, von der wir je gehört haben und die höher ist
-- als die eigene; sonst nil.
function M.Bekannt()
    local p = Profil()
    local v = p and p["updateGesehen"] or nil
    if M.Neuer(v, M.Eigene()) then return v end
    return nil
end

local function Uhr()
    return (type(GetTime) == "function") and (W.Zahl(W.Ruf(GetTime)) or 0) or 0
end

local function Gesperrt()
    if type(InCombatLockdown) == "function" and W.Ruf(InCombatLockdown) then
        return true
    end
    local C = C_ChatInfo
    if type(C) == "table" and type(C.InChatMessagingLockdown) == "function" then
        local zu = W.Ruf(C.InChatMessagingLockdown)
        -- Unlesbar heißt hier: lieber nicht.
        if not W.Lesbar(zu) or zu then return true end
    end
    return false
end

-- Die eigene Version auf einen Kanal sagen. true: gesendet.
function M.Senden(kanal)
    local C = C_ChatInfo
    if type(C) ~= "table" or type(C.SendAddonMessage) ~= "function" then
        return false
    end
    if type(kanal) ~= "string" or not M.Zahlen(M.Eigene()) then return false end
    local jetzt = Uhr()
    if zuletzt[kanal] and jetzt - zuletzt[kanal] < PAUSE then return false end
    -- NACH EINER ABSAGE KURZ WARTEN (0.168.22, zweite Revision, Prüfer
    -- 2, G3). Seit 0.168.17 sperrt eine Absage ohne Drossel nichts --
    -- liefert ein Kanal aber dauerhaft eine (etwa "PARTY" in einer
    -- reinen Instanzgruppe), fragte jedes Gruppenereignis von neuem:
    -- im Beleg 40 Rufe bei 40 Ereignissen. Zehn Sekunden reichen, und
    -- wer einer Gilde oder Gruppe beitritt, wartet nicht merklich.
    if abgesagt[kanal] and jetzt - abgesagt[kanal] < ABSAGE_PAUSE then return false end
    if Gesperrt() then return false end
    -- DAS ERGEBNIS LESEN (0.168.17). SendAddonMessage wirft nicht, wenn
    -- es scheitert -- es gibt ein Ergebnis zurück
    -- (SendAddonMessageResult, ChatInfoDocumentation.lua:531, forever;
    -- 0 = Success). Gemessen im Spiel: "GUILD" ohne Gilde liefert 10
    -- (NotInGuild), ohne Fehler. Bis dahin zählte jeder Aufruf, der
    -- nicht warf, als gesendet, und die Minutensperre lief auch nach
    -- einem gescheiterten Versuch.
    -- Ältere Clients geben true/false zurück; beides gilt.
    local ok, ergebnis = pcall(C.SendAddonMessage, PRAEFIX, M.Eigene(), kanal)
    if not ok then
        M.letztes = "geworfen"
        return false
    end
    M.letztes = ergebnis
    local gut = M.ERFOLG
    if ergebnis == true or (ergebnis ~= nil and ergebnis == gut) then
        zuletzt[kanal] = jetzt
        M.gesendet = M.gesendet + 1
        return true
    end
    -- GEDROSSELT ist die eine Absage, nach der man WARTEN muss: der
    -- Client hat zu viel bekommen, ein neuer Versuch gleich darauf
    -- machte es schlimmer. Jede andere Absage (keine Gilde, keine
    -- Gruppe) sperrt nichts -- tritt man einer bei, soll es gehen.
    if ergebnis == M.GEDROSSELT or ergebnis == M.KANAL_GEDROSSELT then
        zuletzt[kanal] = jetzt
    end
    abgesagt[kanal] = jetzt
    M.abgelehnt = M.abgelehnt + 1
    return false
end

-- Die Gruppe, in der wir gerade stehen, als Kanalname -- oder nil.
local function Gruppenkanal()
    if type(IsInRaid) == "function" and W.Ruf(IsInRaid) then return "RAID" end
    if type(GetNumGroupMembers) == "function"
        and (W.Zahl(W.Ruf(GetNumGroupMembers)) or 0) > 0 then
        return "PARTY"
    end
    return nil
end
M.Gruppenkanal = Gruppenkanal

function M.Ansagen()
    local n = 0
    if type(IsInGuild) == "function" and W.Ruf(IsInGuild) then
        if M.Senden("GUILD") then n = n + 1 end
    end
    local g = Gruppenkanal()
    if g and M.Senden(g) then n = n + 1 end
    return n
end

-- Die Zeile im Chat. Einmal je Sitzung und Version.
function M.Melden(version)
    if not M.An() or gemeldet[version] then return false end
    if not M.Neuer(version, M.Eigene()) then return false end
    gemeldet[version] = true
    -- Deutsch zusammengesetzt und DANN übersetzt: Kern/Sprache kennt
    -- den Satz als Muster (Werkzeug-sprache.py, MUSTER).
    local L = S.kern.sprache
    local satz = "Version " .. version .. " ist verfügbar (installiert: "
        .. M.Eigene() .. ") -- zu holen auf CurseForge."
    if L and L.T then satz = L.T(satz) end
    print("|cff66ccff" .. tostring(S.NAME) .. "|r " .. satz)
    return true
end

-- Eine Nachricht ist angekommen.
function M.Gehoert(praefix, text, kanal)
    if not W.Lesbar(praefix) or praefix ~= PRAEFIX then return false end
    if not W.Lesbar(text) or not M.Zahlen(text) then return false end
    M.gehoert = M.gehoert + 1
    M.letzter = text
    if M.Neuer(text, M.Eigene()) then
        local p = Profil()
        if p and not M.Neuer(p["updateGesehen"], text)
            and p["updateGesehen"] ~= text then
            p["updateGesehen"] = text
        end
        M.Melden(text)
    elseif M.Neuer(M.Eigene(), text) then
        -- Der andere ist älter: ihm unsere sagen.
        if W.Lesbar(kanal) and (kanal == "GUILD" or kanal == "PARTY"
            or kanal == "RAID") then
            M.Senden(kanal)
        end
    end
    return true
end

-- Beim Anmelden: aufräumen, erinnern, ansagen.
function M.Start()
    local p = Profil()
    if p and p["updateGesehen"] ~= nil
        and not M.Neuer(p["updateGesehen"], M.Eigene()) then
        -- Wir sind so neu oder neuer: der Vermerk hat sich erledigt.
        p["updateGesehen"] = nil
    end
    local bekannt = M.Bekannt()
    if bekannt then M.Melden(bekannt) end
    M.Ansagen()
end

local lauscher = CreateFrame("Frame")
M.lauscher = lauscher
local function Anmelden(name)
    if type(Kann) == "table" and type(Kann.EreignisGilt) == "function"
        and not Kann.EreignisGilt(name) then
        return false
    end
    lauscher:RegisterEvent(name)
    return true
end
Anmelden("PLAYER_ENTERING_WORLD")
Anmelden("GROUP_ROSTER_UPDATE")
Anmelden("CHAT_MSG_ADDON")
lauscher:SetScript("OnEvent", function(_, ereignis, ...)
    if ereignis == "CHAT_MSG_ADDON" then
        M.Gehoert(...)
    elseif ereignis == "PLAYER_ENTERING_WORLD" then
        local C = C_ChatInfo
        if type(C) == "table" and type(C.RegisterAddonMessagePrefix) == "function" then
            W.Gelingt(C.RegisterAddonMessagePrefix, PRAEFIX)
        end
        M.Start()
    else
        local g = Gruppenkanal()
        if g then M.Senden(g) end
    end
end)

-- Was dieses Modul weiß -- für /sana update.
function M.Bericht()
    local z = {}
    local C = C_ChatInfo
    z[#z + 1] = "installiert: " .. M.Eigene()
        .. "   Hinweis: " .. (M.An() and "an" or "aus")
    z[#z + 1] = "höchste gehörte neuere Version: " .. tostring(M.Bekannt() or "keine")
    z[#z + 1] = "gesendet: " .. M.gesendet .. "   gehört: " .. M.gehoert
        .. "   abgelehnt: " .. M.abgelehnt
        .. (M.letztes ~= nil and ("   letztes Ergebnis: " .. tostring(M.letztes)) or "")
        .. "   zuletzt gehört: " .. tostring(M.letzter or "nichts")
    z[#z + 1] = "Schnittstelle: "
        .. ((type(C) == "table" and type(C.SendAddonMessage) == "function")
            and "C_ChatInfo.SendAddonMessage vorhanden" or "FEHLT")
        .. "   Präfix: " .. PRAEFIX
    return z
end
