--[[
Bufftracker: zeigt außerhalb des Kampfes, wem in der Gruppe ein
ausgewählter Dauerbuff fehlt (0.96.0).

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

KEIN GESCHÜTZTER RAHMEN: das Fenster ist ein gewöhnlicher Frame und
darf im Kampf gezeigt und versteckt werden.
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
local ZEILE = 16
local RAND = 6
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

function M.An()
    local t = Einstellung()
    return type(t) == "table" and t["an"] ~= false
end

-- Die ausgewählten Buffnamen, sortiert.
function M.Gewaehlt()
    local t = Einstellung()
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
        return liste
    end
    for id in pairs(karte) do
        local name = W.Ruf(sp.GetSpellName, id)
        if W.Lesbar(name) and type(name) == "string" and name ~= ""
            and not drin[name] then
            drin[name] = true
            liste[#liste + 1] = name
        end
    end
    table.sort(liste)
    return liste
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
-- Gibt eine Liste {buff = <Name>, fehlt = {<Spielername>, ...}} für
-- jeden ausgewählten Buff, der jemandem fehlt -- oder nil, wenn gerade
-- nicht geprüft werden kann (Kampf).
-------------------------------------------------
function M.Pruefen()
    if not AurenLesbar() then return nil end
    local gewaehlt = M.Gewaehlt()
    local ergebnis = {}
    if #gewaehlt == 0 then return ergebnis end

    local fehlt = {}
    for _, buff in ipairs(gewaehlt) do fehlt[buff] = {} end

    for _, einheit in ipairs(Einheiten()) do
        if Zaehlt(einheit) then
            local menge = Buffnamen(einheit)
            local wer = W.Ruf(UnitName, einheit)
            if menge and W.Lesbar(wer) and type(wer) == "string" then
                for _, buff in ipairs(gewaehlt) do
                    if not menge[buff] then
                        fehlt[buff][#fehlt[buff] + 1] = wer
                    end
                end
            end
        end
    end

    for _, buff in ipairs(gewaehlt) do
        if #fehlt[buff] > 0 then
            ergebnis[#ergebnis + 1] = {buff = buff, fehlt = fehlt[buff]}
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

local function LageSetzen()
    local t = Einstellung()
    local x = W.Zahl(t and t["x"]) or 0
    local y = W.Zahl(t and t["y"]) or 160
    fenster:ClearAllPoints()
    fenster:SetPoint("CENTER", UIParent, "CENTER", x, y)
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

    f.zeilen = {}
    for i = 1, ZEILEN_MAX do
        local z = f:CreateFontString(nil, "OVERLAY")
        W.Gelingt(z.SetFontObject, z, "GameFontHighlightSmall")
        z:SetPoint("TOPLEFT", f, "TOPLEFT", RAND, -RAND - i * ZEILE)
        z:SetPoint("RIGHT", f, "RIGHT", -RAND, 0)
        W.Gelingt(z.SetJustifyH, z, "LEFT")
        W.Gelingt(z.SetWordWrap, z, false)
        f.zeilen[i] = z
    end

    -- Verschieben. Kein geschützter Rahmen, also ohne Umweg.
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
            t["x"], t["y"] = mx - ux, my - uy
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
local function Auffrischen()
    local ergebnis = M.An() and M.Pruefen() or nil
    if type(ergebnis) ~= "table" or #ergebnis == 0 then
        -- Aus, im Kampf, nichts ausgewählt oder alle versorgt: weg.
        if fenster then fenster:Hide() end
        zustand.gezeigt, zustand.zeilen = false, 0
        return 0
    end
    local f = Bauen()
    local n = math.min(#ergebnis, ZEILEN_MAX)
    for i = 1, ZEILEN_MAX do
        local z = f.zeilen[i]
        if i <= n then
            z:SetText(Zeile(ergebnis[i]))
            z:Show()
        else
            z:SetText("")
            z:Hide()
        end
    end
    f:SetSize(BREITE, (n + 1) * ZEILE + 2 * RAND)
    f:Show()
    zustand.gezeigt, zustand.zeilen = true, n
    return n
end
M.Auffrischen = Auffrischen

-- Ein Anstoß. Mehrere in kurzer Folge (ein Schlachtzug, der sich
-- durchbufft) geben EINE Prüfung: der Takt wartet TAKT Sekunden und
-- stellt sich dann selbst ab.
local taktgeber = CreateFrame("Frame")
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
    local t = Einstellung()
    if type(t) ~= "table" or type(name) ~= "string" or name == "" then
        return false
    end
    -- Abwählen LÖSCHT den Schlüssel: ein false bliebe im Profil stehen
    -- und in jeder Liste, die über die Tabelle läuft.
    t["buffs"][name] = an and true or nil
    Auffrischen()
    return true
end

function M.Bericht()
    local z = {}
    z[#z + 1] = "Bufftracker: " .. (M.An() and "an" or "aus")
        .. "   Auren lesbar: " .. (AurenLesbar() and "ja" or "nein (Kampf)")
    local gewaehlt = M.Gewaehlt()
    z[#z + 1] = "Überwacht (" .. #gewaehlt .. "): "
        .. (#gewaehlt > 0 and table.concat(gewaehlt, ", ") or "nichts")
    z[#z + 1] = "Gelernte Dauerbuffs: " .. #M.Bekannt()
        .. "   Einheiten: " .. #Einheiten()
    local ergebnis = M.Pruefen()
    if type(ergebnis) ~= "table" then
        z[#z + 1] = "Im Kampf wird nicht geprüft."
    elseif #ergebnis == 0 then
        z[#z + 1] = "Niemandem fehlt etwas."
    else
        for _, e in ipairs(ergebnis) do z[#z + 1] = "  " .. Zeile(e) end
    end
    return z
end

-------------------------------------------------
-- Ereignisse
-------------------------------------------------
local lauscher = CreateFrame("Frame")
for _, name in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "UNIT_AURA",
    "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED"}) do
    local kann = S.kern.kann
    if type(kann) ~= "table" or type(kann.EreignisGilt) ~= "function"
        or W.Bool(W.Ruf(kann.EreignisGilt, name), false) then
        W.Gelingt(lauscher.RegisterEvent, lauscher, name)
    end
end
lauscher:SetScript("OnEvent", function(_, ereignis)
    if ereignis == "PLAYER_REGEN_DISABLED" then
        -- SOFORT weg, nicht erst nach dem Takt: im Kampf soll nichts
        -- stehen, was nicht mehr geprüft wird.
        if fenster then fenster:Hide() end
        zustand.gezeigt, zustand.zeilen = false, 0
        return
    end
    Anstossen()
end)
