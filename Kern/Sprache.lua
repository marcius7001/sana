--[[
Sprache: Deutsch oder Englisch.

Verlangt (0.83.0): "jetzt noch eine englische Sprachvariante, die
Sprache soll automatisch über den Client oder manuell über den
Profilbereich umgestellt werden".

DER QUELLTEXT BLEIBT DEUTSCH. Jede Beschriftung steht im Code, wie sie
im Deutschen erscheint, und DIESER Text ist zugleich der Schluessel
der Uebersetzung (Sprache/Englisch.lua: ["Deutsch"] = "English"). Das
ist der uebliche Weg der WoW-Addons (AceLocale haelt es genauso), und
er hat hier einen Grund mehr: es gibt keine zweite Liste von Namen,
die mit dem Code auseinanderlaufen kann.

UEBERSETZT WIRD BEIM ZEIGEN, NICHT BEIM SCHREIBEN. Viele Namen stehen
in Tabellen, die beim Laden der Datei entstehen (der Katalog, die
Namen der Arten und Quellen, F.Seite) -- und beim Laden weiss das Addon
noch nicht, welche Sprache gilt: die gespeicherte Wahl kommt erst mit
ADDON_LOADED. Darum uebersetzen die Stellen, an denen Text SICHTBAR
wird (der eine Schrifterzeuger in Oberflaeche/Fenster.lua, die
Knopfbeschriftung, die Menueeintraege, die Tooltips), und nicht die,
an denen er steht.

WAS NICHT IN DER TABELLE STEHT, BLEIBT, WIE ES IST. Das ist kein
Notbehelf, sondern die Regel fuer alles, was kein Text von Sana ist:
ein Profilname, ein Zaubername, eine Zahl. Was dagegen von Sana ist
und fehlt, ist ein Mangel -- L.fehlt sammelt es, wenn L.merken an ist
(/sana sprache fehlt, und die Pruefung Pruefung/sprache_dry.lua).

DIE WAHL GILT FUERS KONTO, nicht fuers Profil (SanaProfile.sprache):
wer ein Profil wechselt oder das Preset laedt, wechselt nicht die
Sprache. Sie wird beim Anmelden FESTGELEGT; ein Wechsel danach geht
ueber L.Wechseln (0.140.0, weiter unten) und wirkt sofort.
]]
local _, S = ...
local W = S.kern.werte

local L = {}
S.kern.sprache = L

L.AUTO, L.DE, L.EN = "auto", "de", "en"
-- FRANZOESISCH, SPANISCH, RUSSISCH (0.141.0). Verlangt: "welche
-- Sprachen sollten noch mit rein" -- die drei grossen europaeischen
-- neben Deutsch und Englisch. Jede hat ihre eigene Tabelle
-- (Sprache/*.lua, erzeugt); was dort fehlt, erscheint ENGLISCH und
-- nicht deutsch (L.T) -- wer franzoesisch spielt, liest eher Englisch.
L.FR, L.ES, L.RU = "fr", "es", "ru"
L.WAHLEN = {L.AUTO, L.DE, L.EN, L.FR, L.ES, L.RU}
-- Die Sprachen in der Reihenfolge der Auswahl, und wie jede SICH
-- SELBST nennt -- so steht sie in der Liste, in jeder Sprache gleich.
L.SPRACHEN = {L.DE, L.EN, L.FR, L.ES, L.RU}
L.EIGENNAME = {[L.DE] = "Deutsch", [L.EN] = "English",
    [L.FR] = "Français", [L.ES] = "Español", [L.RU] = "Русский"}
-- Welche Sprache zu welchem Client gehoert. Spanien und Lateinamerika
-- teilen EINE Tabelle. Alles, was hier nicht steht, ist englisch.
L.CLIENT = {deDE = L.DE, frFR = L.FR, esES = L.ES, esMX = L.ES,
    ruRU = L.RU}
local GUELTIG = {}
for _, s in ipairs(L.SPRACHEN) do GUELTIG[s] = true end

local tabellen = {}     -- [sprache] = {[deutsch] = uebersetzt}
local fertig = {}       -- [uebersetzt] = true: schon uebersetzter Text
L.fehlt = {}            -- [deutsch] = true, nur wenn L.merken
L.merken = false
local aktiv = nil       -- festgelegt beim Anmelden

-- Eine Uebersetzungstabelle anmelden. Mehrere Aufrufe je Sprache
-- fuegen zusammen (eine Datei darf sich teilen).
function L.Lade(sprache, tabelle)
    if type(sprache) ~= "string" or type(tabelle) ~= "table" then return end
    local t = tabellen[sprache]
    if not t then t = {} tabellen[sprache] = t end
    for k, v in pairs(tabelle) do
        if type(k) == "string" and type(v) == "string" then
            t[k] = v
            fertig[v] = true
        end
    end
end

-- Muster fuer ZUSAMMENGESETZTE Texte anmelden: {Lua-Muster, Ersatz},
-- der Ersatz eine gsub-Zeichenkette oder eine Funktion der
-- Fundstuecke. Gefragt werden sie nur, wenn der ganze Text in der
-- Tabelle fehlt, und in der Reihenfolge, in der sie dastehen.
local muster = {}       -- [sprache] = {{muster, ersatz}, ...}
function L.Muster(sprache, liste)
    if type(sprache) ~= "string" or type(liste) ~= "table" then return end
    local m = muster[sprache]
    if not m then m = {} muster[sprache] = m end
    for _, e in ipairs(liste) do
        if type(e) == "table" and type(e[1]) == "string"
            and (type(e[2]) == "string" or type(e[2]) == "function") then
            m[#m + 1] = e
        end
    end
end

-- Was der Client spricht (L.CLIENT), "en" fuer alles Unbekannte. Ein
-- Client, der GetLocale nicht hat, gilt als deutsch -- der Quelltext
-- ist es.
function L.Client()
    local loc = W.Ruf(_G.GetLocale)
    if loc == nil then return L.DE end
    if W.Lesbar(loc) and type(loc) == "string" and L.CLIENT[loc] then
        return L.CLIENT[loc]
    end
    return L.EN
end

-- Die gespeicherte Wahl: "auto", "de" oder "en".
function L.Wahl()
    local p = _G.SanaProfile
    local w = type(p) == "table" and p["sprache"] or nil
    if GUELTIG[w] then return w end
    return L.AUTO
end

function L.Setzen(wahl)
    if wahl ~= L.AUTO and not GUELTIG[wahl] then return false end
    if type(_G.SanaProfile) ~= "table" then return false end
    _G.SanaProfile["sprache"] = (wahl ~= L.AUTO) and wahl or nil
    return true
end

-- Was die Wahl ergibt -- das, was nach dem naechsten /reload gilt.
function L.Gewollt()
    local w = L.Wahl()
    if w == L.AUTO then return L.Client() end
    return w
end

-- Beim Anmelden, sobald die SavedVariables da sind.
function L.Festlegen()
    aktiv = L.Gewollt()
    return aktiv
end

-- Die Sprache, in der jetzt gezeigt wird. Vor dem Anmelden: was der
-- Client spricht.
function L.Jetzt()
    return aktiv or L.Client()
end

-------------------------------------------------
-- WECHSELN OHNE /reload (0.140.0)
--
-- Verlangt: "bekommt den Sprachwechsel auch ohne reload hin".
--
-- Bis 0.139.1 galt die Sprache bis zum naechsten /reload, mit dem
-- Grund oben im Kopf: ein halb gebautes Fenster stuende in zwei
-- Sprachen da. Das loest sich anders: uebersetzt wird beim ZEIGEN, und
-- wer zeigt, merkt sich den deutschen Text -- beim Wechsel wird er neu
-- gezeigt. Jede Stelle, die Text sichtbar macht, meldet dafuer einen
-- Hoerer an (L.BeiWechsel); wer nur auf Anfrage zeigt (Tooltips,
-- Menues, Chat), braucht keinen.
-------------------------------------------------
local hoerer = {}
function L.BeiWechsel(fn)
    if type(fn) ~= "function" then return false end
    hoerer[#hoerer + 1] = fn
    return true
end

-- Speichert die Wahl und legt sie SOFORT fest. Rueckgabe: angenommen,
-- und ob sich die Sprache dadurch geaendert hat (von "auto" auf die
-- Sprache, die der Client ohnehin spricht, aendert nichts).
function L.Wechseln(wahl)
    if not L.Setzen(wahl) then return false, false end
    local vorher = L.Jetzt()
    L.Festlegen()
    local jetzt = L.Jetzt()
    if jetzt == vorher then return true, false end
    for _, fn in ipairs(hoerer) do pcall(fn, jetzt) end
    return true, true
end

-- DER KERN: ein Text, wie er im Deutschen steht -> wie er gezeigt wird.
function L.T(text)
    -- Ein geheimer Text ist kein Schluessel: als Index wuerfe er -- und
    -- schon der Vergleich mit "" ist einer (0.168.5: die Lesbarkeit
    -- steht darum VOR ihm, nicht drei Zeilen dahinter).
    if type(text) ~= "string" or not W.Lesbar(text) or text == "" then return text end
    local jetzt = aktiv or L.Client()
    if jetzt == L.DE then return text end
    local t = tabellen[jetzt]
    local hit = t and t[text]
    if hit then return hit end
    -- Zusammengesetzt? Ueber pcall: ein Muster, das an einem
    -- unerwarteten Text stolpert, soll den Text deutsch lassen und
    -- nicht das Fenster abbrechen.
    for _, m in ipairs(muster[jetzt] or {}) do
        if text:find(m[1]) then
            local ok, neu = pcall(string.gsub, text, m[1], m[2])
            if ok and type(neu) == "string" then
                fertig[neu] = true
                return neu
            end
        end
    end
    -- Ein Text, der schon uebersetzt IST (er laeuft an manchen Stellen
    -- zweimal durch: der Knopf und seine eigene Schrift), fehlt nicht.
    if L.merken and not fertig[text] then L.fehlt[text] = true end
    -- FEHLT ES IN DIESER SPRACHE, DANN ENGLISCH (0.141.0) -- gemerkt
    -- ist der Mangel oben schon. Deutsch bliebe sonst stehen, und das
    -- liest ausserhalb des deutschen Clients kaum jemand.
    if jetzt ~= L.EN then
        local en = tabellen[L.EN]
        local ersatz = en and en[text]
        if ersatz then return ersatz end
        for _, m in ipairs(muster[L.EN] or {}) do
            if text:find(m[1]) then
                local ok, neu = pcall(string.gsub, text, m[1], m[2])
                if ok and type(neu) == "string" then
                    fertig[neu] = true
                    return neu
                end
            end
        end
    end
    return text
end

-- Fuer zusammengesetzte Texte: das MUSTER ist der Schluessel.
--   L.F("Preset geladen als Profil \"%s\".", name)
function L.F(muster, ...)
    return string.format(L.T(muster), ...)
end

function L.Bericht()
    local z = {}
    z[#z + 1] = "Sprache jetzt: " .. tostring(L.Jetzt())
        .. " | Wahl: " .. tostring(L.Wahl())
        .. " | Client: " .. tostring(W.Ruf(_G.GetLocale) or "?")
    z[#z + 1] = "Hörer für den Wechsel: " .. #hoerer
    for _, s in ipairs(L.SPRACHEN) do
        if s ~= L.DE then
            local n = 0
            for _ in pairs(tabellen[s] or {}) do n = n + 1 end
            z[#z + 1] = tostring(L.EIGENNAME[s]) .. " (" .. s .. "): " .. n
                .. " Texte, " .. #(muster[s] or {}) .. " Muster"
        end
    end
    return z
end
