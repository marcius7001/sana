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
nur im Speicher; gespeichert werden an/aus, Lage, Größe, Breite und
Zeilenzahl.

DAS FENSTER (0.155.0)
---------------------------------------------------------------------
Verlangt: "das Fenster bitte wertiger gestalten und variabel in der
Größe mit Spalten und Kopfzeile."

  * AUFBAU: Titelleiste mit Akzentstrich, darunter die Kopfzeile mit
    den vier Spaltennamen, dann die Zeilen im Wechselton, ringsum ein
    Bildpunkt Rand. Die Farben kommen aus Oberflaeche/Stil und folgen
    dem Farbthema -- dieselben wie im Einstellungsfenster.
  * GRÖSSE: der Griff rechts unten zieht Breite und Höhe. Die HÖHE
    rastet auf ganze Zeilen und IST die Zeilenzahl; der Regler auf der
    Lasche stellt dasselbe. Die BREITE geht an die Spalten "Zauber"
    und "Ziel"; Zeit und Ausgang sind fest, weil ihr Inhalt es ist.
  * KEINE FREMDE GRAFIK: Flächen und Striche, keine Texturdatei.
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
local RAND = 6              -- Abstand des Inhalts vom Fensterrand
local TITEL = 20            -- die Titelleiste
local KOPF = 16             -- die Zeile mit den Spaltennamen
local REIHE = 16
local FUSS = 5              -- Luft unter der letzten Zeile
local SYMBOL = 14
local B_ZEIT, B_AUSGANG = 52, 84    -- fest: ihr Inhalt ist es auch
local LUECKE = 4
-- Was die festen Spalten samt Rand und Lücken brauchen; der Rest der
-- Breite gehört "Zauber" und "Ziel".
local FEST = 2 * RAND + B_ZEIT + SYMBOL + B_AUSGANG + 4 * LUECKE
local ANTEIL_NAME = 0.58    -- vom Rest; der Zaubername ist der längere
local BREITE_MIN, BREITE_MAX, BREITE_VORGABE = 300, 720, 430
M.BREITE_MIN, M.BREITE_MAX, M.BREITE_VORGABE =
    BREITE_MIN, BREITE_MAX, BREITE_VORGABE
local SPALTEN = {"Zeit", "Zauber", "Ziel", "Ausgang"}
M.SPALTEN = SPALTEN

local function Hoehe(zeilen) return TITEL + KOPF + zeilen * REIHE + FUSS end
M.Hoehe = Hoehe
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

function M.Breite()
    local t = Einstellung()
    local b = W.Zahl(t and t["breite"]) or BREITE_VORGABE
    return math.max(BREITE_MIN, math.min(BREITE_MAX, math.floor(b + 0.5)))
end

-- Die Zeilenzahl zu einer Fensterhöhe -- beim Ziehen und danach.
function M.ZeilenAus(hoehe)
    local n = math.floor(((W.Zahl(hoehe) or 0) - TITEL - KOPF - FUSS) / REIHE + 0.5)
    return math.max(ZEILEN_MIN, math.min(ZEILEN_MAX, n))
end

-- Die Breiten von "Zauber" und "Ziel" zu einer Fensterbreite.
function M.Spalten(breite)
    local rest = math.max(0, (W.Zahl(breite) or BREITE_VORGABE) - FEST)
    local name = math.floor(rest * ANTEIL_NAME + 0.5)
    return name, rest - name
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
    return W.Lesbar(wert) and wert ~= nil and type(wert) == art
end

local function Uhrzeit()
    return W.Ruf(date, "%H:%M:%S") or ""
end

-- Name (mit Rang) und Symbol zur Kennung. Eine geheime Kennung wird
-- nur durchgereicht; was der Client daraus macht, steht dann da.
local function Zauber(kennung)
    local sp = C_Spell
    if type(sp) ~= "table" or W.Nichts(kennung) then return "?", FRAGEZEICHEN end
    local name = W.Ruf(sp.GetSpellName, kennung)
    local bild = W.Ruf(sp.GetSpellTexture, kennung)
    if W.Nichts(name) then name = "?" end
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

local function Stil() return S.oberflaeche and S.oberflaeche.stil end

local function Schrift(f, breite, seite, objekt)
    local s = f:CreateFontString(nil, "OVERLAY")
    W.Gelingt(s.SetFontObject, s, objekt or "GameFontHighlightSmall")
    W.Gelingt(s.SetWidth, s, breite)
    W.Gelingt(s.SetJustifyH, s, seite or "LEFT")
    W.Gelingt(s.SetWordWrap, s, false)
    return s
end

local function Flaeche(f, ebene, unter)
    local t = f:CreateTexture(nil, ebene, nil, unter)
    t:SetColorTexture(0, 0, 0, 0)
    return t
end

-- Die Farben, aus dem Farbthema. Ohne Stilmodul (das gibt es nur,
-- wenn Oberflaeche/ nicht geladen ist) ein neutrales Dunkel.
local function Faerben()
    local f = fenster
    if not f then return end
    local St = Stil()
    local F = type(St) == "table" and St.FARBE or {}
    local rand = F.rand or {0.2, 0.22, 0.27, 1}
    local tafel = F.tafel or {0.09, 0.11, 0.17, 0.85}
    local leise = F.textLeise or {0.63, 0.65, 0.71, 1}
    local gr, gg, gb = 0.06, 0.07, 0.09
    if type(St) == "table" and type(St.GrundFarbe) == "function" then
        local r, g, b = W.Ruf(St.GrundFarbe, 0.07)
        if r and g and b then gr, gg, gb = r, g, b end
    end
    local ar, ag, ab = 0.7, 0.7, 0.7
    if type(St) == "table" and type(St.Akzent) == "function" then
        local r, g, b = W.Ruf(St.Akzent, 1)
        if r and g and b then ar, ag, ab = r, g, b end
    end
    f.grund:SetColorTexture(gr, gg, gb, 0.92)
    f.titelgrund:SetColorTexture(tafel[1], tafel[2], tafel[3], 0.95)
    f.akzent:SetColorTexture(ar, ag, ab, 0.9)
    f.kopfgrund:SetColorTexture(1, 1, 1, 0.04)
    f.kopfstrich:SetColorTexture(rand[1], rand[2], rand[3], 1)
    for _, kante in ipairs(f.kanten) do
        kante:SetColorTexture(rand[1], rand[2], rand[3], 1)
    end
    for _, s in ipairs(f.spalten) do
        W.Gelingt(s.SetTextColor, s, leise[1], leise[2], leise[3])
    end
    for i, r in ipairs(f.reihen) do
        r.band:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.035 or 0)
        W.Gelingt(r.zeit.SetTextColor, r.zeit, leise[1], leise[2], leise[3])
    end
    f.sanaGriffFarbe = function(hell)
        for _, st in ipairs(f.griff.striche) do
            if hell then st:SetColorTexture(ar, ag, ab, 1)
            else st:SetColorTexture(leise[1], leise[2], leise[3], 0.7) end
        end
    end
    f.sanaGriffFarbe(false)
end

-- Die zwei beweglichen Spalten an eine Breite legen. Alles andere
-- hängt an den Fensterkanten und wandert von selbst mit.
local function Auslegen(breite)
    local f = fenster
    if not f then return end
    local bName, bZiel = M.Spalten(breite)
    local xName = RAND + B_ZEIT + LUECKE + SYMBOL + LUECKE
    local xZiel = xName + bName + LUECKE
    local function Legen(name, ziel, oben)
        W.Gelingt(name.SetWidth, name, bName)
        ziel:ClearAllPoints()
        ziel:SetPoint("TOPLEFT", f, "TOPLEFT", xZiel, oben)
        W.Gelingt(ziel.SetWidth, ziel, bZiel)
    end
    Legen(f.spalten[2], f.spalten[3], -TITEL - 3)
    for i, r in ipairs(f.reihen) do
        Legen(r.name, r.ziel, -TITEL - KOPF - (i - 1) * REIHE - 2)
    end
    f.sanaSpalten = {bName, bZiel}
end
M.Auslegen = Auslegen

local Auffrischen   -- unten

local function Bauen()
    if fenster then return fenster end
    local f = CreateFrame("Frame", S.NAME .. "Aktionsliste", UIParent)
    fenster = f
    f:SetSize(M.Breite(), Hoehe(M.Zeilen()))
    W.Gelingt(f.SetFrameStrata, f, "MEDIUM")
    W.Gelingt(f.SetClampedToScreen, f, true)

    f.grund = Flaeche(f, "BACKGROUND", 0)
    f.grund:SetAllPoints(f)

    -- Ein Bildpunkt Rand ringsum: vier Striche an den Kanten.
    f.kanten = {}
    for _, k in ipairs({{"TOPLEFT", "TOPRIGHT", true}, {"BOTTOMLEFT", "BOTTOMRIGHT", true},
        {"TOPLEFT", "BOTTOMLEFT", false}, {"TOPRIGHT", "BOTTOMRIGHT", false}}) do
        local t = Flaeche(f, "BORDER", 0)
        t:SetPoint(k[1], f, k[1], 0, 0)
        t:SetPoint(k[2], f, k[2], 0, 0)
        if k[3] then t:SetHeight(1) else t:SetWidth(1) end
        f.kanten[#f.kanten + 1] = t
    end

    -- Die Titelleiste, mit dem Akzentstrich darunter.
    f.titelgrund = Flaeche(f, "BACKGROUND", 1)
    f.titelgrund:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    f.titelgrund:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    f.titelgrund:SetHeight(TITEL - 2)
    f.akzent = Flaeche(f, "ARTWORK", 0)
    f.akzent:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -TITEL + 1)
    f.akzent:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -TITEL + 1)
    f.akzent:SetHeight(1)
    local kopf = Schrift(f, 200, "LEFT", "GameFontNormalSmall")
    kopf:SetPoint("TOPLEFT", f, "TOPLEFT", RAND, -5)
    kopf:SetText(T("Aktionsliste"))
    f.kopf = kopf

    -- Die Kopfzeile: vier Spaltennamen, leiser als der Inhalt.
    f.kopfgrund = Flaeche(f, "BACKGROUND", 1)
    f.kopfgrund:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -TITEL)
    f.kopfgrund:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -TITEL)
    f.kopfgrund:SetHeight(KOPF)
    f.kopfstrich = Flaeche(f, "ARTWORK", 0)
    f.kopfstrich:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -TITEL - KOPF + 1)
    f.kopfstrich:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -TITEL - KOPF + 1)
    f.kopfstrich:SetHeight(1)
    local xName = RAND + B_ZEIT + LUECKE + SYMBOL + LUECKE
    f.spalten = {}
    f.spalten[1] = Schrift(f, B_ZEIT + LUECKE + SYMBOL)
    f.spalten[1]:SetPoint("TOPLEFT", f, "TOPLEFT", RAND, -TITEL - 3)
    f.spalten[2] = Schrift(f, 10)
    f.spalten[2]:SetPoint("TOPLEFT", f, "TOPLEFT", xName, -TITEL - 3)
    f.spalten[3] = Schrift(f, 10)
    f.spalten[4] = Schrift(f, B_AUSGANG, "RIGHT")
    f.spalten[4]:SetPoint("TOPRIGHT", f, "TOPRIGHT", -RAND, -TITEL - 3)
    for i, s in ipairs(f.spalten) do s:SetText(T(SPALTEN[i])) end

    f.reihen = {}
    for i = 1, ZEILEN_MAX do
        local oben = -TITEL - KOPF - (i - 1) * REIHE
        local r = {}
        r.band = Flaeche(f, "BACKGROUND", 1)
        r.band:SetPoint("TOPLEFT", f, "TOPLEFT", 1, oben)
        r.band:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, oben)
        r.band:SetHeight(REIHE)
        r.zeit = Schrift(f, B_ZEIT)
        r.zeit:SetPoint("TOPLEFT", f, "TOPLEFT", RAND, oben - 2)
        local bild = f:CreateTexture(nil, "ARTWORK")
        bild:SetSize(SYMBOL, SYMBOL)
        bild:SetPoint("TOPLEFT", f, "TOPLEFT", RAND + B_ZEIT + LUECKE,
            oben - (REIHE - SYMBOL) / 2)
        W.Gelingt(bild.SetTexCoord, bild, 0.07, 0.93, 0.07, 0.93)
        r.bild = bild
        r.name = Schrift(f, 10)
        r.name:SetPoint("TOPLEFT", f, "TOPLEFT", xName, oben - 2)
        r.ziel = Schrift(f, 10)
        r.ausgang = Schrift(f, B_AUSGANG, "RIGHT")
        r.ausgang:SetPoint("TOPRIGHT", f, "TOPRIGHT", -RAND, oben - 2)
        f.reihen[i] = r
    end

    -- Verschieben: am ganzen Fenster.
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

    -- Größe ziehen: ein Griff rechts unten, drei Striche. SetResizable,
    -- SetResizeBounds und StartSizing stehen in
    -- SimpleFrameAPIDocumentation.lua (:1435, :1445, :1557); das
    -- Fenster ist ungeschützt, also auch im Kampf.
    W.Gelingt(f.SetResizable, f, true)
    W.Gelingt(f.SetResizeBounds, f, BREITE_MIN, Hoehe(ZEILEN_MIN),
        BREITE_MAX, Hoehe(ZEILEN_MAX))
    local griff = CreateFrame("Frame", nil, f)
    griff:SetSize(14, 14)
    griff:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    W.Gelingt(griff.EnableMouse, griff, true)
    griff.striche = {}
    for i = 1, 3 do
        local st = griff:CreateTexture(nil, "OVERLAY")
        st:SetSize(2 + 3 * i, 1)
        st:SetPoint("BOTTOMRIGHT", griff, "BOTTOMRIGHT", -3, 3 * (4 - i))
        griff.striche[i] = st
    end
    f.griff = griff
    griff:SetScript("OnEnter", function() if f.sanaGriffFarbe then f.sanaGriffFarbe(true) end end)
    griff:SetScript("OnLeave", function() if f.sanaGriffFarbe then f.sanaGriffFarbe(false) end end)
    W.Gelingt(griff.RegisterForDrag, griff, "LeftButton")
    griff:SetScript("OnDragStart", function()
        f.sanaZiehtGroesse = true
        W.Gelingt(f.StartSizing, f, "BOTTOMRIGHT")
    end)
    griff:SetScript("OnDragStop", function()
        W.Gelingt(f.StopMovingOrSizing, f)
        f.sanaZiehtGroesse = false
        M.GroesseGezogen(W.Ruf(f.GetWidth, f), W.Ruf(f.GetHeight, f))
    end)
    -- Beim Ziehen laufen Spalten und Zeilen mit; gespeichert wird
    -- erst beim Loslassen.
    f:SetScript("OnSizeChanged", function(self, breite, hoehe)
        if not self.sanaZiehtGroesse then return end
        Auslegen(breite)
        M.Zeichnen(M.ZeilenAus(hoehe))
    end)

    local St = Stil()
    if type(St) == "table" and type(St.BeiWechsel) == "function" then
        St.BeiWechsel(Faerben)
    end
    Faerben()
    Auslegen(M.Breite())
    f:Hide()
    LageSetzen()
    return f
end

-- Nach dem Loslassen des Griffs: Breite merken, Höhe auf ganze Zeilen
-- rasten. Das Fenster bleibt an seiner linken oberen Ecke stehen --
-- dort hat StartSizing("BOTTOMRIGHT") es festgehalten --, gemerkt
-- wird die Lage aber gegen die Bildmitte; darum neu gelesen.
function M.GroesseGezogen(breite, hoehe)
    local t = Einstellung()
    if type(t) ~= "table" then return false end
    local b = W.Zahl(breite)
    if b then
        t["breite"] = math.max(BREITE_MIN, math.min(BREITE_MAX, math.floor(b + 0.5)))
    end
    if W.Zahl(hoehe) then t["zeilen"] = M.ZeilenAus(hoehe) end
    Auffrischen()
    if fenster then
        local mx, my = W.Ruf(fenster.GetCenter, fenster)
        local ux, uy = W.Ruf(UIParent.GetCenter, UIParent)
        if type(mx) == "number" and type(my) == "number"
            and type(ux) == "number" and type(uy) == "number" then
            local g = M.Groesse()
            t["x"], t["y"] = mx * g - ux, my * g - uy
        end
    end
    return true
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
    if W.Nichts(e.ziel) or not W.Gelingt(r.ziel.SetText, r.ziel, e.ziel) then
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

-- n Zeilen füllen, ohne das Fenster zu bemessen (so läuft es beim
-- Ziehen mit). Gibt die Zahl der gefüllten Zeilen zurück.
function M.Zeichnen(n)
    local f = fenster
    if not f then return 0 end
    local gezeigt = 0
    for i = 1, ZEILEN_MAX do
        local e = i <= n and liste[i] or nil
        ReiheStellen(f.reihen[i], e)
        if i <= n then f.reihen[i].band:Show() else f.reihen[i].band:Hide() end
        if e then gezeigt = gezeigt + 1 end
    end
    return gezeigt
end

-- Zeichnen und bemessen. Gibt die Zahl der gefüllten Zeilen zurück;
-- -1 heißt aus.
Auffrischen = function()
    if not M.An() then
        if fenster then fenster:Hide() end
        return -1
    end
    local f = Bauen()
    local n = M.Zeilen()
    local gezeigt = M.Zeichnen(n)
    -- Die Höhe folgt der eingestellten Zeilenzahl, nicht dem Inhalt:
    -- ein Fenster, das mit jedem Zauber wächst, steht nie still.
    local breite = M.Breite()
    f:SetSize(breite, Hoehe(n))
    Auslegen(breite)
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
-- Ob die Ereignisse angemeldet sind (für Bericht und Läufe).
function M.Lauscht() return angemeldet and true or false end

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
        local ziel = W.Nichts(e.ziel) and "-"
            or (Klar(e.ziel, "string") and e.ziel or "GEHEIM")
        z[#z + 1] = "  " .. e.zeit .. "  " .. name .. " -> " .. ziel .. "  "
            .. e.ausgang .. (e.mal > 1 and (" x" .. e.mal) or "")
            .. (e.gesendet and "" or "  (ohne SENT)")
    end
    if #liste == 0 then z[#z + 1] = "  noch nichts gewirkt" end
    return z
end
