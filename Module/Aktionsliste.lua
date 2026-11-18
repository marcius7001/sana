--[[
Aktionsliste: eine mitlaufende Liste der eigenen Zauber (0.154.0).

Verlangt: "ist es möglich ein eigenes Log zu führen also wen habe ich
wann mit was um wieviel geheilt?" -- und dazu: "sollte im spiel lesbar
sein, ist aber eher zu Kontrollzwecken gedacht, kennst du das streaming
addon von details, sowas in der Art", "bitte optional einschaltbar".

WAS DIE LISTE ZEIGT
---------------------------------------------------------------------
Je Zeile: Uhrzeit, Symbol, Zauber (mit Rang), Ziel und Ausgang --
läuft, Erfolg, Fehlschlag oder Abbruch. Das Neueste steht oben.

WOHER ES KOMMT
---------------------------------------------------------------------
Aus den Zauberereignissen der Einheit "player"
(Blizzard_APIDocumentationGenerated/UnitDocumentation.lua):

  UNIT_SPELLCAST_SENT         unitTarget, target, castGUID, spellID
  UNIT_SPELLCAST_SUCCEEDED    unitTarget, castGUID, spellID
  UNIT_SPELLCAST_FAILED       unitTarget, castGUID, spellID
  UNIT_SPELLCAST_FAILED_QUIET unitTarget, castGUID, spellID
  UNIT_SPELLCAST_INTERRUPTED  unitTarget, castGUID, spellID

SENT ist das einzige Ereignis, das das ZIEL nennt; es öffnet die
Zeile. Die anderen schließen sie, gefunden über die castGUID.

KEINE HEILMENGE. Das Kampflog ist für Addons gesperrt (gemessen:
C_CombatLog.IsCombatLogRestricted() = true). Zahlen gäbe nur der
Schadensmesser des Clients, und der zählt je KAMPF, nicht je Zauber.
Was er wirklich liefert, ist noch nicht gemessen -- darum steht hier
keine Zahl.

GEHEIMWERTE
---------------------------------------------------------------------
Alle fünf Ereignisse tragen SecretWhenUnitSpellCastRestricted, das
Ziel dazu ConditionalSecret. Ob das für die eigenen Zauber je greift,
ist nicht gemessen. Darum rechnet die Liste mit keinem Wert, den sie
nicht lesen kann:

  * eine geheime castGUID wird nicht verglichen -- der Ausgang geht
    dann an die jüngste offene Zeile;
  * ein geheimer Name oder ein geheimes Ziel wird nur DURCHGEREICHT
    (SetText nimmt Geheimwerte), nie verkettet oder verglichen.

WAS NICHT IN DIE LISTE KOMMT
---------------------------------------------------------------------
SUCCEEDED ohne vorheriges SENT: das sind ausgelöste Effekte, die
niemand gewirkt hat. FAILED_QUIET ohne SENT ebenso. Ein FAILED ohne
SENT (kein Mana, außer Reichweite -- der Client lehnt ab, bevor er
sendet) gibt eine Zeile ohne Ziel; derselbe Zauber mehrfach
hintereinander zählt in EINER Zeile hoch, sonst füllte eine
gehämmerte Taste die Liste.

DAS FENSTER IST NICHT GESCHÜTZT: es trägt keine sicheren Kinder und
darf im Kampf gezeigt und beschrieben werden. Die Liste selbst lebt
nur im Speicher; gespeichert werden an/aus, Lage, Größe, Zeilenzahl.
]]
local _, S = ...

local W = S.kern.werte
local Sp = S.kern.speicher

local M = {}
S.module.aktionen = M

local ZEILEN_MIN, ZEILEN_MAX, ZEILEN_VORGABE = 3, 15, 8
M.ZEILEN_MIN, M.ZEILEN_MAX = ZEILEN_MIN, ZEILEN_MAX
local MERKEN = 50           -- so viele Einträge hält die Liste
M.MERKEN = MERKEN
local GROESSE_MIN, GROESSE_MAX, GROESSE_SCHRITT = 0.5, 2.5, 0.05
M.GROESSE_MIN, M.GROESSE_MAX, M.GROESSE_SCHRITT =
    GROESSE_MIN, GROESSE_MAX, GROESSE_SCHRITT
local RAND = 6
local KOPF = 16
local REIHE = 16
local SYMBOL = 14
local B_ZEIT, B_NAME, B_ZIEL, B_AUSGANG = 52, 150, 110, 84
local LUECKE = 4
local BREITE = 2 * RAND + B_ZEIT + SYMBOL + B_NAME + B_ZIEL + B_AUSGANG
    + 4 * LUECKE
M.BREITE = BREITE
local FRAGEZEICHEN = "Interface\\Icons\\INV_Misc_QuestionMark"

-- Der Ausgang: Schlüssel, Text, Farbe.
local AUSGANG = {
    laeuft = {"läuft", 0.8, 0.8, 0.8},
    erfolg = {"Erfolg", 0.3, 1, 0.3},
    fehl = {"Fehlschlag", 1, 0.3, 0.3},
    abbruch = {"Abbruch", 1, 0.8, 0.2},
}
M.AUSGANG = AUSGANG
local EREIGNIS = {
    UNIT_SPELLCAST_SUCCEEDED = "erfolg",
    UNIT_SPELLCAST_FAILED = "fehl",
    UNIT_SPELLCAST_FAILED_QUIET = "fehl",
    UNIT_SPELLCAST_INTERRUPTED = "abbruch",
}
local EREIGNISSE = {"UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_SUCCEEDED",
    "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET",
    "UNIT_SPELLCAST_INTERRUPTED"}
M.EREIGNISSE = EREIGNISSE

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
        and Sp.Teil("aktionen") or nil
    if type(t) ~= "table" then return nil end
    return t
end
M.Einstellung = Einstellung

function M.An()
    local t = Einstellung()
    return type(t) == "table" and t["an"] == true
end

function M.Zeilen()
    local t = Einstellung()
    local n = W.Zahl(t and t["zeilen"]) or ZEILEN_VORGABE
    return math.max(ZEILEN_MIN, math.min(ZEILEN_MAX, math.floor(n + 0.5)))
end

function M.Groesse()
    local t = Einstellung()
    local g = W.Zahl(t and t["groesse"]) or 1
    return math.max(GROESSE_MIN, math.min(GROESSE_MAX, g))
end

-------------------------------------------------
-- Die Liste: das Neueste an Stelle 1
-------------------------------------------------
local liste = {}
M.liste = liste

-- Lesbar UND von dieser Art -- nur dann darf verglichen werden.
local function Klar(wert, art)
    return wert ~= nil and W.Lesbar(wert) and type(wert) == art
end

local function Uhrzeit()
    return W.Ruf(date, "%H:%M:%S") or ""
end

-- Name (mit Rang) und Symbol zur Kennung. Eine geheime Kennung wird
-- nur durchgereicht; was der Client daraus macht, steht dann da.
local function Zauber(kennung)
    local sp = C_Spell
    if type(sp) ~= "table" or kennung == nil then return "?", FRAGEZEICHEN end
    local name = W.Ruf(sp.GetSpellName, kennung)
    local bild = W.Ruf(sp.GetSpellTexture, kennung)
    if name == nil then name = "?" end
    if Klar(name, "string") and Klar(kennung, "number") then
        local rang = W.Ruf(sp.GetSpellSubtext, kennung)
        if Klar(rang, "string") and rang ~= "" then
            name = name .. " (" .. rang .. ")"
        end
    end
    if bild == nil then bild = FRAGEZEICHEN end
    return name, bild
end

local function Neu(kennung, ziel, guid, gesendet)
    local name, bild = Zauber(kennung)
    local e = {zeit = Uhrzeit(), kennung = kennung, name = name, bild = bild,
        ziel = ziel, guid = guid, ausgang = "laeuft", gesendet = gesendet,
        mal = 1}
    table.insert(liste, 1, e)
    while #liste > MERKEN do liste[#liste] = nil end
    return e
end

-- SENT: eine neue, offene Zeile.
function M.Gesendet(ziel, guid, kennung)
    return Neu(kennung, ziel, guid, true)
end

-- Die Zeile zu einem Ausgang. Mit lesbarer castGUID genau die; sonst
-- die jüngste, die noch läuft.
local function Finden(guid)
    if Klar(guid, "string") then
        for _, e in ipairs(liste) do
            if Klar(e.guid, "string") and e.guid == guid then return e end
        end
        return nil
    end
    for _, e in ipairs(liste) do
        if e.ausgang == "laeuft" then return e end
    end
    return nil
end

-- Ein Ausgang. Gibt die betroffene Zeile zurück oder nil, wenn das
-- Ereignis nicht in die Liste gehört.
function M.Ausgang(ereignis, guid, kennung)
    local art = EREIGNIS[ereignis]
    if not art then return nil end
    local e = Finden(guid)
    if e then
        -- Der ERSTE Ausgang gilt: nach einem Abbruch kommt mitunter
        -- noch ein FAILED zur selben castGUID.
        if e.ausgang == "laeuft" then e.ausgang = art end
        return e
    end
    if ereignis ~= "UNIT_SPELLCAST_FAILED" then return nil end
    -- Abgelehnt, bevor gesendet wurde. Derselbe Zauber gleich noch
    -- einmal zählt hoch statt eine neue Zeile zu füllen.
    local oben = liste[1]
    if oben and not oben.gesendet and oben.ausgang == "fehl"
        and Klar(kennung, "number") and Klar(oben.kennung, "number")
        and oben.kennung == kennung then
        oben.mal = oben.mal + 1
        oben.zeit = Uhrzeit()
        return oben
    end
    e = Neu(kennung, nil, guid, false)
    e.ausgang = "fehl"
    return e
end

-------------------------------------------------
-- Das Fenster
-------------------------------------------------
local fenster = nil
function M.Fenster() return fenster end

local function LageSetzen()
    if not fenster then return end
    local t = Einstellung()
    local x = W.Zahl(t and t["x"]) or 0
    local y = W.Zahl(t and t["y"]) or 0
    local g = M.Groesse()
    W.Gelingt(fenster.SetScale, fenster, g)
    fenster:ClearAllPoints()
    fenster:SetPoint("CENTER", UIParent, "CENTER", x / g, y / g)
end

local function Schrift(f, breite, links, oben, seite)
    local s = f:CreateFontString(nil, "OVERLAY")
    W.Gelingt(s.SetFontObject, s, "GameFontHighlightSmall")
    s:SetPoint("TOPLEFT", f, "TOPLEFT", links, oben)
    W.Gelingt(s.SetWidth, s, breite)
    W.Gelingt(s.SetJustifyH, s, seite or "LEFT")
    W.Gelingt(s.SetWordWrap, s, false)
    return s
end

local function Bauen()
    if fenster then return fenster end
    local f = CreateFrame("Frame", S.NAME .. "Aktionsliste", UIParent)
    f:SetSize(BREITE, KOPF + 2 * RAND)
    W.Gelingt(f.SetFrameStrata, f, "MEDIUM")
    W.Gelingt(f.SetClampedToScreen, f, true)

    local grund = f:CreateTexture(nil, "BACKGROUND")
    grund:SetAllPoints(f)
    grund:SetColorTexture(0, 0, 0, 0.55)
    f.grund = grund

    local kopf = f:CreateFontString(nil, "OVERLAY")
    W.Gelingt(kopf.SetFontObject, kopf, "GameFontNormalSmall")
    kopf:SetPoint("TOPLEFT", f, "TOPLEFT", RAND, -RAND)
    kopf:SetText(T("Aktionsliste"))
    f.kopf = kopf

    f.reihen = {}
    for i = 1, ZEILEN_MAX do
        local oben = -RAND - KOPF - (i - 1) * REIHE
        local x = RAND
        local r = {}
        r.zeit = Schrift(f, B_ZEIT, x, oben - 2)
        x = x + B_ZEIT + LUECKE
        local bild = f:CreateTexture(nil, "ARTWORK")
        bild:SetSize(SYMBOL, SYMBOL)
        bild:SetPoint("TOPLEFT", f, "TOPLEFT", x, oben - (REIHE - SYMBOL) / 2)
        W.Gelingt(bild.SetTexCoord, bild, 0.07, 0.93, 0.07, 0.93)
        r.bild = bild
        x = x + SYMBOL + LUECKE
        r.name = Schrift(f, B_NAME, x, oben - 2)
        x = x + B_NAME + LUECKE
        r.ziel = Schrift(f, B_ZIEL, x, oben - 2)
        x = x + B_ZIEL + LUECKE
        r.ausgang = Schrift(f, B_AUSGANG, x, oben - 2, "RIGHT")
        f.reihen[i] = r
    end

    W.Gelingt(f.SetMovable, f, true)
    W.Gelingt(f.EnableMouse, f, true)
    W.Gelingt(f.RegisterForDrag, f, "LeftButton")
    f:SetScript("OnDragStart", function(self) W.Gelingt(self.StartMoving, self) end)
    f:SetScript("OnDragStop", function(self)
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

local function ReiheStellen(r, e)
    if not e then
        for _, s in ipairs({r.zeit, r.name, r.ziel, r.ausgang}) do
            s:SetText("")
            s:Hide()
        end
        r.bild:Hide()
        return
    end
    local a = AUSGANG[e.ausgang] or AUSGANG.laeuft
    r.zeit:SetText(e.zeit)
    -- Name, Ziel und Bild können geheim sein: nur durchreichen.
    if not W.Gelingt(r.name.SetText, r.name, e.name) then r.name:SetText("?") end
    if e.ziel == nil or not W.Gelingt(r.ziel.SetText, r.ziel, e.ziel) then
        r.ziel:SetText("")
    end
    if not W.Gelingt(r.bild.SetTexture, r.bild, e.bild) then
        W.Gelingt(r.bild.SetTexture, r.bild, FRAGEZEICHEN)
    end
    local text = T(a[1])
    if e.mal > 1 then text = text .. " x" .. e.mal end
    r.ausgang:SetText(text)
    W.Gelingt(r.ausgang.SetTextColor, r.ausgang, a[2], a[3], a[4])
    r.zeit:Show(); r.name:Show(); r.ziel:Show(); r.ausgang:Show()
    r.bild:Show()
end

-- Zeichnen. Gibt die Zahl der gezeigten Zeilen zurück; -1 heißt aus.
local function Auffrischen()
    if not M.An() then
        if fenster then fenster:Hide() end
        return -1
    end
    local f = Bauen()
    local n = M.Zeilen()
    local gezeigt = 0
    for i = 1, ZEILEN_MAX do
        local e = i <= n and liste[i] or nil
        ReiheStellen(f.reihen[i], e)
        if e then gezeigt = gezeigt + 1 end
    end
    -- Die Höhe folgt der eingestellten Zeilenzahl, nicht dem Inhalt:
    -- ein Fenster, das mit jedem Zauber wächst, steht nie still.
    f:SetSize(BREITE, KOPF + n * REIHE + 2 * RAND)
    f:Show()
    return gezeigt
end
M.Auffrischen = Auffrischen

-------------------------------------------------
-- Ereignisse: nur angemeldet, solange die Liste an ist
-------------------------------------------------
local lauscher = CreateFrame("Frame")
local angemeldet = false
function M.Angemeldet() return angemeldet end

local function Gilt(name)
    local kann = S.kern.kann
    if type(kann) ~= "table" or type(kann.EreignisGilt) ~= "function" then
        return true
    end
    return W.Bool(W.Ruf(kann.EreignisGilt, name), false)
end

local function Lauschen(an)
    if an == angemeldet then return end
    for _, name in ipairs(EREIGNISSE) do
        if an then
            if Gilt(name) then
                -- Nur die eigene Einheit; ohne RegisterUnitEvent
                -- filtert der Behandler unten.
                if not W.Gelingt(lauscher.RegisterUnitEvent, lauscher, name,
                    "player") then
                    W.Gelingt(lauscher.RegisterEvent, lauscher, name)
                end
            end
        else
            W.Gelingt(lauscher.UnregisterEvent, lauscher, name)
        end
    end
    angemeldet = an
end

-- Der Behandler, auch für die Prüfung erreichbar.
function M.Ereignis(ereignis, einheit, a, b, c)
    if Klar(einheit, "string") and einheit ~= "player" then return end
    if ereignis == "UNIT_SPELLCAST_SENT" then
        -- einheit, ziel, castGUID, spellID
        M.Gesendet(a, b, c)
    elseif not M.Ausgang(ereignis, a, b) then
        -- einheit, castGUID, spellID -- und nichts für die Liste
        return
    end
    Auffrischen()
end

lauscher:SetScript("OnEvent", function(_, ereignis, ...)
    if ereignis == "PLAYER_LOGIN" then
        M.Anwenden()
        return
    end
    M.Ereignis(ereignis, ...)
end)
W.Gelingt(lauscher.RegisterEvent, lauscher, "PLAYER_LOGIN")

-- Einstellung und Wirklichkeit zusammenführen: nach dem Anmelden,
-- nach einem Profilwechsel, nach jedem Schalter.
function M.Anwenden()
    local an = M.An()
    Lauschen(an)
    if an then LageSetzen() end
    return Auffrischen()
end

function M.Umschalten(an)
    local t = Einstellung()
    if type(t) ~= "table" then return false end
    t["an"] = an and true or false
    M.Anwenden()
    return t["an"]
end

function M.ZeilenStellen(wert)
    local t = Einstellung()
    local n = W.Zahl(wert)
    if type(t) ~= "table" or not n then return false end
    t["zeilen"] = math.max(ZEILEN_MIN, math.min(ZEILEN_MAX, math.floor(n + 0.5)))
    Auffrischen()
    return true
end

function M.GroesseStellen(wert)
    local t = Einstellung()
    local g = W.Zahl(wert)
    if type(t) ~= "table" or not g then return false end
    t["groesse"] = math.max(GROESSE_MIN, math.min(GROESSE_MAX, g))
    LageSetzen()
    return true
end

function M.Leeren()
    for i = #liste, 1, -1 do liste[i] = nil end
    Auffrischen()
end

-------------------------------------------------
-- Der Bericht: was die Liste gerade hält, als Text
-------------------------------------------------
function M.Bericht()
    local z = {}
    z[#z + 1] = "an: " .. tostring(M.An()) .. "   lauscht: "
        .. tostring(angemeldet) .. "   Zeilen: " .. M.Zeilen()
        .. "   gemerkt: " .. #liste .. "/" .. MERKEN
    for i = 1, math.min(#liste, 10) do
        local e = liste[i]
        local name = Klar(e.name, "string") and e.name or "GEHEIM"
        local ziel = e.ziel == nil and "-"
            or (Klar(e.ziel, "string") and e.ziel or "GEHEIM")
        z[#z + 1] = "  " .. e.zeit .. "  " .. name .. " -> " .. ziel .. "  "
            .. e.ausgang .. (e.mal > 1 and (" x" .. e.mal) or "")
            .. (e.gesendet and "" or "  (ohne SENT)")
    end
    if #liste == 0 then z[#z + 1] = "  noch nichts gewirkt" end
    return z
end
