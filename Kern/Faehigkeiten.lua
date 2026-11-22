--[[
Faehigkeiten: was kann DIESER Client?

Grundsatz: fragen, nicht aus der Version schließen. Forever (16001) und
Midnight (120005) unterscheiden sich in Einzelheiten, aber welche das
sind, ändert sich mit jedem Aufbau -- eine Abfrage zur Laufzeit bleibt
richtig, eine Versionsabfrage veraltet.
]]
local _, S = ...
local K = {}
S.kern.kann = K

-- Gibt es ein Ereignis auf diesem Client?
local function EreignisGilt(name)
    if C_EventUtils and C_EventUtils.IsEventValid then
        local ok, gilt = pcall(C_EventUtils.IsEventValid, name)
        return ok and gilt and true or false
    end
    -- Ohne Prüfwerkzeug: Anmeldung versuchen und nachsehen.
    local f = CreateFrame("Frame")
    local ok = pcall(f.RegisterEvent, f, name)
    local gilt = ok and f:IsEventRegistered(name) and true or false
    f:UnregisterAllEvents()
    return gilt
end
K.EreignisGilt = EreignisGilt

K.fokus = EreignisGilt("PLAYER_FOCUS_CHANGED")

-- Fuegt dieser Client einen NACHNAMEN an? Auf Forever haben Spieler
-- einen Vor- und einen Nachnamen, auf Midnight nicht.
--
-- GEFRAGT WIRD BLIZZARDS EIGENER NAMENSBAUER, nicht die Version und
-- nicht die TOC -- der Grundsatz dieser Datei. Zwei Probeteile hinein,
-- und am Ergebnis ist zu sehen, welche Fassung läuft:
--
--     Camelot/NameUtil.lua:26-32   fuegt beide Teile zusammen
--     NameUtil.lua (Mainline)      gibt nur den ersten zurück
--
-- Die Probeteile sind erfunden und harmlos: die Funktion rechnet nur
-- mit Zeichenketten und fragt keine Einheit.
--
-- WOFUER DAS GEBRAUCHT WIRD: nicht für die Anzeige (die fragt in
-- W.Name denselben Namensbauer unmittelbar), sondern für die
-- BEISPIELWERTE des Designers -- die müssen in der Breite dem echten
-- Inhalt entsprechen, sonst schätzt man dort die Größe falsch ein.
local function NachnamenProbe()
    local N = _G.NameUtil
    if type(N) ~= "table"
        or type(N.GetFullNameWithoutRealm) ~= "function" then
        return false
    end
    local ok, raus = pcall(N.GetFullNameWithoutRealm, "Aa", "Bb")
    if not ok or type(raus) ~= "string" then return false end
    return raus ~= "Aa" and raus:find("Bb", 1, true) ~= nil
end
K.nachnamen = NachnamenProbe()
-- Gibt dieser Client die PHYSISCHE Schirmgröße her? In beiden
-- Quellbäumen ja (Blizzard_APIDocumentationGenerated/
-- ScreenDocumentation.lua:19, zwei Rückgaben, beide Nilable = false),
-- und Blizzards eigenes PixelUtil baut darauf. Gefragt wird trotzdem:
-- Kern/Pixel.lua und Kern/Skala.lua rechnen beide damit, und ein
-- roher Aufruf einer Funktion, die es nicht gibt, bricht das Addon in
-- der vierten geladenen Datei ab.
K.schirmmass = type(GetPhysicalScreenSize) == "function"
-- Trägt dieser Client Blizzards Rollsystem? Gefragt wird nach den
-- ZWEI Globalen, die Oberflaeche/Fenster.lua (F.Rollfach) braucht, und
-- zwar zur LAUFZEIT -- nicht aus der Version geschlossen. Der ganze
-- Rollunterbau ist FrameXML-Lua und steht in KEINER API-Doku
-- ("ScrollBox" hat in Blizzard_APIDocumentationGenerated null Treffer,
-- ausser einem unverwandten CatalogShopRebuildScrollBox); belegt sind
-- die beiden nur durch Blizzards eigenen Code, in beiden Quellbaeumen
-- an denselben Zeilen:
--   ScrollUtil.InitScrollBoxWithScrollBar -- ScrollUtil.lua:144
--   CreateScrollBoxLinearView             -- ScrollBoxLinearView.lua:302
--
-- Die VORLAGEN (WowScrollBox, MinimalScrollBar) stehen hier
-- ausdrücklich NICHT: ob eine Vorlage auf diesem Client liegt, sieht
-- nur der Versuch, sie zu erben, und den macht F.Rollfach beim Bauen
-- ohnehin. Zweimal fragen hiesse hier Rahmen anlegen, die niemand
-- braucht -- und zwei Antworten auf dieselbe Frage, von denen eine
-- veraltet.
K.rollfach = type(ScrollUtil) == "table"
    and type(ScrollUtil.InitScrollBoxWithScrollBar) == "function"
    and type(CreateScrollBoxLinearView) == "function"
K.runen = type(GetRuneCooldown) == "function"
K.geheimwerte = type(issecretvalue) == "function"
K.klickbindungen = type(C_ClickBindings) == "table"
    and type(C_ClickBindings.GetProfileInfo) == "function"

-------------------------------------------------
-- WIRKEN SICHERE SCHNIPSEL AUF DIESEM CLIENT? (0.68.0)
--
-- Gebraucht fuer Mausrad und Tastatur als Klickzauber: beide sind
-- KEINE Klicktasten. RegisterForClicks nimmt sie nicht -- im ganzen
-- Blizzard-Quellbaum kommt keine einzige Mausradmarke dort vor. Es
-- braucht eine BINDUNG, die auf einen Klick umlenkt, und die darf im
-- Kampf nur aus einem sicheren Schnipsel heraus gesetzt werden
-- (Blizzard_RestrictedAddOnEnvironment/RestrictedFrames.lua:545-562,
-- HANDLE:SetBindingClick).
--
-- WARUM DAS GEMESSEN WIRD UND NICHT AUS DER VERSION GESCHLOSSEN:
-- ein Client kann Schnipsel klaglos ANNEHMEN und nichts tun. Ein
-- Addon, das sich darauf verlaesst, hat dann eine Funktion, die
-- aussieht wie eingestellt und nie ausloest.
--
-- KEIN BELEG IST loadstring_untainted (berichtigt 0.168.10): die
-- Globale fehlt auf JEDEM Client -- Blizzard bindet sie lokal
-- (RestrictedExecution.lua:22) und entfernt sie danach aus der
-- Addon-Umgebung (EnvironmentCleanup.lua). Ihr Fehlen sagt nichts
-- darüber, ob Schnipsel laufen; darum die Messung.
--
-- DER EIGENE VORGÄNGER MISST GENAU DAS, an einer Stelle
-- (F.SnippetsMoeglich), und schaltet Rad und
-- Tastatur ab, wenn es nicht geht --
-- mit der Meldung, dass sie auf diesem Client nicht unterstuetzt
-- werden. Sana macht es ebenso: die TECHNIK ist von dort geholt,
-- nicht die Datei.
--
-- GEMESSEN WIRD AM ERGEBNIS, nicht am Vorhandensein der Funktion:
-- ein Schnipsel setzt ein Attribut, und danach wird nachgesehen, ob
-- es wirklich dasteht. "SecureHandlerExecute gibt es" waere auf
-- Forever wahr und trotzdem falsch.
--
-- EINMAL UND GEMERKT: der Versuch legt einen Rahmen an, und das soll
-- nicht bei jeder Frage geschehen.
local function SchnipselProbe()
    -- DIESE ZWEI ZEILEN AENDERN DAS ERGEBNIS NICHT -- das pcall unten
    -- faengt beide Faelle und gibt dasselbe false. Sie sparen einen
    -- Rahmen und sagen, was gebraucht wird; eine Gegenprobe hat sie
    -- darum erwartungsgemaess stumm gefunden. Wer sie entfernt,
    -- aendert nur, wie teuer die Antwort "nein" ist.
    if type(CreateFrame) ~= "function" then return false end
    if type(SecureHandlerExecute) ~= "function" then return false end
    local ok, raus = pcall(function()
        local f = CreateFrame("Frame", nil, nil, "SecureHandlerBaseTemplate")
        if type(f) ~= "table" then return false end
        f:SetAttribute("sanaProbe", nil)
        SecureHandlerExecute(f, [=[ self:SetAttribute("sanaProbe", 1) ]=])
        return f:GetAttribute("sanaProbe") == 1
    end)
    return (ok and raus) and true or false
end
K.schnipsel = SchnipselProbe()
-- Gibt dieser Client sein Zauberbuch über C_SpellBook her? Gefragt
-- wird nach allen DREI Funktionen, die Klick/Klickzauber.lua braucht
-- -- eine Teilmenge wäre eine halbe Liste, und eine halbe Liste ist
-- schlimmer als keine: der Nutzer sucht den fehlenden Zauber, statt
-- die Kennung zu tippen.
K.zauberbuch = type(C_SpellBook) == "table"
    and type(C_SpellBook.GetNumSpellBookSkillLines) == "function"
    and type(C_SpellBook.GetSpellBookSkillLineInfo) == "function"
    and type(C_SpellBook.GetSpellBookItemInfo) == "function"
K.spezialisierung = (C_SpecializationInfo
    and type(C_SpecializationInfo.GetSpecialization) == "function")
    or type(GetSpecialization) == "function"

-- Für die Fehlersuche: /sana kann
function K.Bericht()
    local zeilen = {}
    for name, wert in pairs(K) do
        if type(wert) == "boolean" then
            zeilen[#zeilen + 1] = name .. ": " .. tostring(wert)
        end
    end
    table.sort(zeilen)
    return zeilen
end
