--[[
Zustand: die billigen Quellen für Indikatoren -- zehn bis 0.75.0,
sechzehn seit 0.88.0 (die sechs neuen stehen am Ende dieser Liste und
unten in einem eigenen Abschnitt).

Alle neun kosten einen einzigen API-Aufruf je Charakter und je
Ereignis, und keine braucht einen eigenen Rahmen, eine eigene
Einstellung oder eine eigene Kampfaufschiebung. Genau darum stehen sie
in EINER Datei und nicht in neun: ein eigenes Modul je Quelle wäre
neunmal derselbe Anmeldeblock, neunmal dieselbe Fuellweiche und
neunmal dieselbe Zeile in der TOC.

  status      tot, Geist, offline -- als Text dazu: Belebung,
              Beschwörung, andere Gruppe, AFK, Trinkt
  rolle       Tank / Heiler / Schaden
  anführer   Anführer der Gruppe
  kampf       im Kampf
  bereit      Bereitschaftspruefung
  marker      Schlachtzugsmarker
  stufe       Stufe (und Einstufung, wenn sie nicht "normal" ist)
  einstufung  Elite, Boss, seltener Gegner
  zielzahl    wie viele Charaktere der Gruppe diesen einen anvisieren
  erholt      der EIGENE Charakter ist erholt (Gasthaus, Stadt) --
              die zehnte, seit 0.75.0
  meinziel    dieses Unitframe zeigt, wen ICH im Ziel habe
  uebernommen der Charakter ist übernommen/bezaubert (0.161.0)
  phase       in einer anderen Phase (nicht heilbar)
  belebung    wird gerade wiederbelebt
  beschwoerung  wird beschworen / angenommen / abgelehnt
  pvp         PvP-markiert (Fraktion oder jeder gegen jeden)
  gruppennummer  die Schlachtzugsgruppe (1 bis 8)
  besitzer       zu wem ein Begleiter gehört (0.150.0)
  namebesitzer   Name des Begleiters mit Besitzer: "Wolf (Nolaf)"
  kontrolle      Kontrollverlust: betäubt, in Furcht, verwandelt,
                 zum Schweigen gebracht ... (0.168.26)

Angemeldet wird wie in Module/Aggro.lua: I.QuelleAnmelden(name, ...).
Wo ein Indikator sitzt, wie groß er ist und welche Art er hat, steht
in der Vorlage -- also beim Nutzer, nicht hier.

DREI GRUPPEN NACH GEHEIMHALTUNG, und die Gruppe entscheidet den Weg

1. NICHT GEHEIM (nur SecretArguments = AllowedWhenUntainted, und das
   betrifft die Argumente, nicht die Rückgabe). Mit diesen darf
   gewöhnlich verglichen werden:

     UnitIsDeadOrGhost   UnitDocumentation.lua:1931
     UnitIsGhost         UnitDocumentation.lua:2008
     UnitIsConnected     UnitDocumentation.lua:1855
     UnitAffectingCombat UnitDocumentation.lua:614
     UnitLevel           UnitDocumentation.lua:2474
     UnitClassification  UnitDocumentation.lua:966

2. KOENNEN GEHEIM SEIN (SecretWhenUnitIdentityRestricted = true):

     UnitGroupRolesAssigned  UnitDocumentation.lua:1318
     UnitIsGroupLeader       UnitDocumentation.lua:2039
     UnitGUID                UnitDocumentation.lua:1241

   Hier wird NICHT verglichen: kein "or", kein "== nil", kein
   Tabellenschlüssel. Erlaubt sind Speichern, Weitergeben, Verketten
   und type(). Zum Zeigen und Verstecken dient SetAlphaFromBoolean
   (SimpleRegionAPIDocumentation.lua:134, SimpleFrameAPIDocumentation
   .lua:1144) -- die Maschine entscheidet, Lua sieht den Wert nie.

3. IMMER GEHEIM (SecretReturns = true):

     GetRaidTargetIndex  RaidMarkersDocumentation.lua:55

   Und TROTZDEM baubar, siehe unten bei "marker".

ALLE BELEGSTELLEN SIND IN BEIDEN QUELLBAEUMEN ZEICHENGLEICH GEPRUEFT.

UNBELEGT: GetReadyCheckStatus steht in KEINER Dokumentationsdatei --
in keinem der beiden Baeume, unter keinem Namen. Blizzard benutzt sie
selbst (Blizzard_UnitFrame/Shared/CompactUnitFrame.lua:1372). Ob die
Rückgabe geheim sein kann, ist damit nicht belegt; behandelt wird sie
wie ein moeglicher Geheimwert -- W.Lesbar davor, und ohne das wird
nichts verglichen.

UNBELEGT AUCH: ob SingleColorValue bei SetAlphaFromBoolean von 0 bis 1
oder von 0 bis 255 läuft. Die Doku nennt "Default = 255", aber
SetAlpha (SimpleFrameAPIDocumentation.lua:1140) trägt denselben Typ
und nimmt 0 bis 1. Darum 1 und 0 -- die beiden Werte, die in BEIDEN
Lesarten "ganz da" und "ganz weg" heissen.
]]
local _, S = ...
local M = {}
S.module.zustand = M

local W = S.kern.werte

-------------------------------------------------
-- Die Namen der Quellen und ihre Ereignisse
--
-- DIE EREIGNISNAMEN SIND IM QUELLBAUM NACHGELESEN, nicht geraten.
-- Blizzards eigener Gruppenrahmen meldet sie an:
--
--   UNIT_CONNECTION, UNIT_FLAGS, UNIT_HEALTH, UNIT_LEVEL
--     CompactUnitFrame_RegisterEvents, CompactUnitFrame.lua:339-363
--   READY_CHECK, READY_CHECK_CONFIRM, READY_CHECK_FINISHED
--     CompactUnitFrame.lua:43-45
--   PLAYER_ROLES_ASSIGNED
--     CompactUnitFrame.lua:39 -- UND NICHT UNIT_FLAGS: eine
--     Rollenzuweisung ist keine Einheitenflagge, und UNIT_FLAGS
--     feuert dafür nicht.
--
-- Die übrigen stehen in beiden Baeumen vielfach:
--   GROUP_ROSTER_UPDATE, PARTY_LEADER_CHANGED, PLAYER_REGEN_ENABLED,
--   PLAYER_REGEN_DISABLED, RAID_TARGET_UPDATE, UNIT_TARGET,
--   UNIT_CLASSIFICATION_CHANGED
--
-- Ob ein Client ein Ereignis wirklich kennt, entscheidet er selbst:
-- Kern/Faehigkeiten.EreignisGilt. Gefragt wird zur Laufzeit, nicht aus
-- der Version geschlossen.
-------------------------------------------------
local EREIGNISSE = {
    -- Die vier hinteren seit 0.74.0, für die leichten Zustände. Alle
    -- tragen unitTarget und stehen in UnitDocumentation.lua (forever):
    -- INCOMING_RESURRECT_CHANGED :3609, INCOMING_SUMMON_CHANGED :3619,
    -- PLAYER_FLAGS_CHANGED :3767 (AFK), UNIT_OTHER_PARTY_CHANGED :4425.
    ["status"]     = {"UNIT_CONNECTION", "UNIT_FLAGS", "UNIT_HEALTH",
                      "INCOMING_RESURRECT_CHANGED",
                      "INCOMING_SUMMON_CHANGED",
                      "UNIT_OTHER_PARTY_CHANGED", "PLAYER_FLAGS_CHANGED",
                      -- Für "Trinkt" (0.74.1). Im Kampf ist die
                      -- Nutzlast geheim (SecretWhenAurasRestricted,
                      -- UnitDocumentation.lua) -- der Lauscher in
                      -- Module/Indikatoren steigt dann vor dem ersten
                      -- Vergleich aus. Blizzards Gruppenrahmen meldet
                      -- es genauso an (CompactUnitFrame.lua:349).
                      "UNIT_AURA"},
    -- MIT DEN FAHRZEUG-EREIGNISSEN (0.168.32): im Fahrzeug gibt
    -- Blizzards Auskunft das Fahrzeugzeichen statt der Rolle
    -- (UnitFrameUtil.lua:243-244), und der Gruppenrahmen frischt bei
    -- beiden auf (CompactUnitFrame.lua). Ohne sie blieb die Rolle
    -- stehen, bis sich die Gruppe änderte.
    ["rolle"]      = {"PLAYER_ROLES_ASSIGNED", "GROUP_ROSTER_UPDATE",
                      "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE"},
    ["totem1"]     = {"PLAYER_TOTEM_UPDATE"},
    ["totem2"]     = {"PLAYER_TOTEM_UPDATE"},
    ["totem3"]     = {"PLAYER_TOTEM_UPDATE"},
    ["totem4"]     = {"PLAYER_TOTEM_UPDATE"},
    ["ehre"]       = {"HONOR_LEVEL_UPDATE"},
    ["anfuehrer"]  = {"PARTY_LEADER_CHANGED", "GROUP_ROSTER_UPDATE"},
    ["assistent"]  = {"PARTY_LEADER_CHANGED", "GROUP_ROSTER_UPDATE"},
    ["haupttank"]  = {"GROUP_ROSTER_UPDATE"},
    ["hauptassistent"] = {"GROUP_ROSTER_UPDATE"},
    ["kampf"]      = {"UNIT_FLAGS", "PLAYER_REGEN_ENABLED",
                      "PLAYER_REGEN_DISABLED"},
    ["bereit"]     = {"READY_CHECK", "READY_CHECK_CONFIRM",
                      "READY_CHECK_FINISHED"},
    ["marker"]     = {"RAID_TARGET_UPDATE"},
    -- Stufe und Einstufung ändern sich einmal je Charakter. Die
    -- Ereignisse gibt es trotzdem, und sie kosten nichts: sie feuern
    -- im Schlachtzug praktisch nie.
    ["stufe"]      = {"UNIT_LEVEL"},
    ["einstufung"] = {"UNIT_CLASSIFICATION_CHANGED"},
    ["zielzahl"]   = {"UNIT_TARGET", "GROUP_ROSTER_UPDATE"},
    -- PLAYER_UPDATE_RESTING trägt KEINE Nutzlast
    -- (UnitDocumentation.lua, PlayerUpdateResting); Blizzards
    -- Spielerrahmen meldet es an (PlayerFrame.lua:61).
    ["erholt"]     = {"PLAYER_UPDATE_RESTING"},
    -- DIE SECHS AUS 0.88.0. Alle Namen stehen in UnitDocumentation.lua
    -- (forever): PLAYER_TARGET_CHANGED :3960, UNIT_PHASE :4465,
    -- UNIT_FACTION :4243, INCOMING_RESURRECT_CHANGED :3609,
    -- INCOMING_SUMMON_CHANGED :3619.
    ["meinziel"]   = {"PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE"},
    -- UEBERNOMMEN (0.161.0): wer bezaubert wird, wechselt die Seite --
    -- UNIT_FACTION :4243 -- und seine Marken, UNIT_FLAGS :4253.
    ["uebernommen"] = {"UNIT_FACTION", "UNIT_FLAGS", "GROUP_ROSTER_UPDATE"},
    ["phase"]      = {"UNIT_PHASE", "UNIT_FLAGS", "UNIT_CONNECTION"},
    ["belebung"]   = {"INCOMING_RESURRECT_CHANGED", "UNIT_HEALTH"},
    ["beschwoerung"] = {"INCOMING_SUMMON_CHANGED"},
    ["pvp"]        = {"UNIT_FACTION", "PLAYER_FLAGS_CHANGED"},
    ["gruppennummer"] = {"GROUP_ROSTER_UPDATE"},
    -- DIE ZWEI BESITZER-QUELLEN (0.150.0). UNIT_PET trägt den Token des
    -- BESITZERS, nicht den des Begleiters -- der Knopf des Begleiters
    -- käme damit nicht zum Zug. GROUP_ROSTER_UPDATE trägt keinen Token
    -- und geht an jeden Knopf; es feuert, wenn ein Begleiter kommt oder
    -- geht (so ordnet auch Rahmen/Gruppenbegleiter neu).
    ["besitzer"]     = {"UNIT_NAME_UPDATE", "GROUP_ROSTER_UPDATE", "UNIT_PET"},
    ["namebesitzer"] = {"UNIT_NAME_UPDATE", "GROUP_ROSTER_UPDATE", "UNIT_PET"},
    -- KONTROLLVERLUST (0.168.26). Beide tragen unitTarget
    -- (LossOfControlDocumentation.lua:87-95 und :118-126); Blizzards
    -- Arena-Rahmen meldet genau diese zwei an
    -- (Blizzard_UnitFrame/Mainline/CompactArenaFrame.lua:414-417).
    ["kontrolle"]    = {"LOSS_OF_CONTROL_UPDATE", "LOSS_OF_CONTROL_ADDED"},
}

-- WELCHE ARTEN TRAGEN DIESE QUELLE. Der Designer bietet nur die
-- Quellen an, die zur gewählten Art passen -- sonst stellt jemand
-- "Flaeche" mit "Stufe" ein und wundert sich, dass still nichts
-- erscheint.
--
-- Wer FAERBT (kasten, rahmen) statt zu beschriften, zeigt mit Alpha:
-- "nicht da" ist dieselbe Farbe mit Alpha 0, nie ein Hide -- SetShown
-- nimmt von einem Addon keinen Geheimwert.
local ARTEN = {
    ["status"]     = {text = true, symbol = true, kasten = true, rahmen = true},
    ["rolle"]      = {text = true, symbol = true},
    ["totem1"]     = {symbol = true},
    ["totem2"]     = {symbol = true},
    ["totem3"]     = {symbol = true},
    ["totem4"]     = {symbol = true},
    ["spricht"]    = {symbol = true, kasten = true, rahmen = true},
    ["ehre"]       = {text = true},
    ["kampfzahl"]  = {text = true},
    ["anfuehrer"]  = {symbol = true, kasten = true, rahmen = true},
    ["assistent"]  = {symbol = true, kasten = true, rahmen = true},
    ["haupttank"]  = {symbol = true, kasten = true, rahmen = true},
    ["hauptassistent"] = {symbol = true, kasten = true, rahmen = true},
    ["kampf"]      = {text = true, symbol = true, kasten = true, rahmen = true},
    ["bereit"]     = {text = true, symbol = true},
    -- NUR SYMBOL: der Markerindex geht als Zellennummer in eine
    -- Streifengrafik. Ein Text daraus wäre eine Zahl von 1 bis 8 und
    -- sagte niemandem etwas, ein Kasten gar nichts.
    ["marker"]     = {symbol = true},
    ["stufe"]      = {text = true},
    ["einstufung"] = {text = true},
    ["zielzahl"]   = {text = true},
    ["erholt"]     = {text = true, symbol = true, kasten = true, rahmen = true},
    -- "meinziel" FAERBT NUR: ein Rand oder eine Fläche um den, den
    -- ich im Ziel habe. Ein Wort oder ein Bild dafür gibt es nicht.
    ["meinziel"]   = {kasten = true, rahmen = true},
    ["uebernommen"] = {text = true, kasten = true, rahmen = true},
    ["phase"]      = {text = true, symbol = true, kasten = true, rahmen = true},
    ["belebung"]   = {text = true, symbol = true, kasten = true, rahmen = true},
    ["beschwoerung"] = {text = true, symbol = true},
    ["pvp"]        = {text = true, symbol = true},
    ["gruppennummer"] = {text = true},
    ["kontrolle"]  = {text = true, symbol = true, kasten = true, rahmen = true},
    -- NUR SYMBOL: gezeichnet wird vom Spiel, und zwar ein Symbol.
    ["privat"]     = {symbol = true},
    ["privat2"]    = {symbol = true},
    ["besitzer"]     = {text = true},
    ["namebesitzer"] = {text = true},
}

-- Feste Beispielwerte für die Vorschau des Designers. Sie müssen in
-- der BREITE ungefähr dem echten Inhalt entsprechen, sonst schätzt
-- man im Designer die Größe falsch ein.
local BEISPIEL = {
    ["status"]     = "Offline",
    ["rolle"]      = "HEALER",
    ["totem1"]     = "Totem", ["totem2"] = "Totem",
    ["totem3"]     = "Totem", ["totem4"] = "Totem",
    ["spricht"]    = "Spricht",
    ["ehre"]       = "12",
    ["kampfzahl"]  = "1234",
    ["anfuehrer"]  = "Anfuehrer",
    ["assistent"]  = "Assistent",
    ["haupttank"]  = "Haupttank",
    ["hauptassistent"] = "Hauptassistent",
    ["kampf"]      = "Kampf",
    ["bereit"]     = "bereit",
    ["marker"]     = "Marker",
    ["stufe"]      = "80 Elite",
    ["einstufung"] = "Elite",
    ["zielzahl"]   = "3",
    ["erholt"]     = "Erholt",
    ["meinziel"]   = "Mein Ziel",
    ["uebernommen"] = "Übernommen",
    ["phase"]      = "Phase",
    ["belebung"]   = "Belebung",
    ["beschwoerung"] = "Beschwörung",
    ["pvp"]        = "PvP",
    ["gruppennummer"] = "8",
    ["besitzer"]     = "Nolaf",
    ["namebesitzer"] = "Wolf (Nolaf)",
    ["kontrolle"]    = "Betäubt",
    ["privat"]       = "Private Aura",
    ["privat2"]      = "Private Aura",
}

-------------------------------------------------
-- Grafiken, die in BEIDEN Quellbaeumen belegt sind
-------------------------------------------------
-- Die Streifengrafik der acht Schlachtzugsmarker, 4 Zeilen x 4
-- Spalten. Pfad und Maße stehen beide im Quellbaum:
--   Blizzard_UnitFrame/Mainline/TargetFrame.lua:688-692 (forever),
--   :647-651 (retail) -- RAID_TARGET_TEXTURE_COLUMNS = 4,
--   RAID_TARGET_TEXTURE_ROWS = 4, SetRaidTargetIconTexture
--   Blizzard_UnitPopupShared/UnitPopupSharedButtonMixins.lua:2528
--   setzt denselben Pfad mit derselben Zellenrechnung.
local MARKER_DATEI = "Interface\\TargetingFrame\\UI-RaidTargetingIcons"
local MARKER_ZEILEN, MARKER_SPALTEN = 4, 4

-- Die drei Atlanten der Bereitschaftspruefung.
-- Blizzard_FrameXML/Mainline/ReadyCheck.lua:7-9, in beiden Baeumen auf
-- denselben Zeilen.
local BEREIT_ATLAS = {
    ["ready"]    = "UI-LFG-ReadyMark-Raid",
    ["notready"] = "UI-LFG-DeclineMark-Raid",
    ["waiting"]  = "UI-LFG-PendingMark-Raid",
}

-- Das Kampfzeichen des Spielerrahmens.
-- Blizzard_UnitFrame/Mainline/PlayerFrame.xml:344 (forever), :329
-- (retail).
local KAMPF_ATLAS = "UI-HUD-UnitFrame-Player-CombatIcon"

-- Die Fuehrungskrone. Eine gewöhnliche Datei, kein Atlas --
-- Blizzard_Communities/CommunitiesMemberList.lua:986 in beiden
-- Baeumen.
local ANFUEHRER_DATEI = "Interface\\GroupFrame\\UI-Group-LeaderIcon"

-------------------------------------------------
-- Kleinkram
-------------------------------------------------
-- Alpha aus einem Wahrheitswert, der GEHEIM sein darf.
--
-- Gesetzt wird auf der REGION (dem Rahmen bei kasten und rahmen, der
-- Textur beim Symbol, dem FontString beim Text): ein Alpha dort gilt
-- für alles darin, also auch für die vier Kanten. Die Deckkraft des
-- KNOPFES gehört Kern/Deckkraft.lua und wird hier nicht angefasst.
--
-- Rückfall, wenn der Client SetAlphaFromBoolean nicht hat: nur dann
-- wird gelesen, und auch nur hinter W.Lesbar. Ist der Wert geheim und
-- die Maschine fehlt, bleibt das Alpha stehen -- die Hausregel aus
-- Kern/Werte.lua.
local function AlphaAus(teil, wahr)
    local region = teil.region
    if type(region.SetAlphaFromBoolean) == "function" then
        if W.Gelingt(region.SetAlphaFromBoolean, region, wahr, 1, 0) then
            return true
        end
    end
    if not W.Lesbar(wahr) then return false end
    return W.Gelingt(region.SetAlpha, region, wahr and 1 or 0)
end
M.AlphaAus = AlphaAus

-- Die Farbe des Eintrags, geklemmt und immer vollständig.
local function Farbe(eintrag)
    local f = eintrag.farbe
    if type(f) ~= "table" then return 1, 1, 1, 1 end
    local r, g, b, a = W.Zahl(f[1]), W.Zahl(f[2]), W.Zahl(f[3]), W.Zahl(f[4])
    if not r or not g or not b then return 1, 1, 1, 1 end
    return r, g, b, a or 1
end

-- Färben über Rahmen/Indikator.lua und nicht selbst an den Kanten:
-- wie die vier Kanten eines "rahmen" zu färben sind, weiß die eine
-- Stelle, die sie gebaut hat.
local function Faerben(teil, r, g, b, a)
    local I = S.rahmen.indikator
    if type(I) ~= "table" or type(I.Faerben) ~= "function" then return false end
    return W.Gelingt(I.Faerben, teil, r, g, b, a)
end

-- Ein Text, komme was wolle. Der Wert geht UNANGESEHEN durch:
-- SetFormattedText nimmt Geheimwerte an, "%s" trifft keine Annahme
-- über die Art des Wertes.
local function Setzen(teil, wert)
    if teil.art ~= "text" then return false end
    -- UEBERSETZT BEIM ZEIGEN (0.83.0): die Statuswoerter ("Offline",
    -- "Tot", "Trinkt" ...) bleiben im Code deutsch -- StatusWort
    -- vergleicht sie --, und hier werden sie sichtbar. Ein geheimer
    -- Wert oder ein Name kommt unveraendert durch (L.T fragt nach).
    local L = S.kern.sprache
    if L and L.T then wert = L.T(wert) end
    return W.Gelingt(teil.region.SetFormattedText, teil.region, "%s", wert)
end
-- Fuer Pruefung/sprache_dry.lua: die eine Stelle, an der ein
-- Zustandswort sichtbar wird.
M.roh = M.roh or {}
M.roh.Setzen = Setzen

-- Ein Symbol auf einen Atlas oder auf einen Pfad stellen. Beides über
-- W.Gelingt: ein unbekannter Atlas wirft nicht, er lässt die Fläche
-- leer -- und für einen Dateipfad gibt es überhaupt keine
-- Existenzpruefung.
local function Atlas(teil, name)
    if teil.art ~= "symbol" then return false end
    return W.Gelingt(teil.region.SetAtlas, teil.region, name)
end
-- NACH AUSSEN, DAMIT DER RIEGEL PRUEFBAR IST: heute wird Atlas aus
-- keinem Zweig gerufen, in dem die Art etwas anderes als "symbol"
-- sein kann -- die Arten-Karte lässt es nicht zu. Ein Riegel, den
-- kein Lauf trifft, ist aber genau der, der beim nächsten Zusatz
-- still nachgibt. Darum gefragt wird er von Hand (Abschnitt 6b).
M.Atlas = Atlas

-- Beim Wechsel der Quelle oder beim Lösen muss das Alpha der Region
-- wieder auf 1 stehen: ein Teil aus dem Vorrat, das hier auf 0 gesetzt
-- wurde, wäre bei der nächsten Verwendung unsichtbar. Das ist ein
-- Fehler, der wie "Indikator fehlt" aussieht und sich nur im Vorrat
-- erklären lässt -- genau der Grund, aus dem Module/Aggro.lua seine
-- Scheitelfarbe zuruecksetzt.
local function Loesen(teil)
    W.Gelingt(teil.region.SetAlpha, teil.region, 1)
end

-------------------------------------------------
-- 1. status -- tot, Geist, offline
--
-- Alle drei Abfragen sind nicht geheim (Belegstellen oben), also darf
-- hier gewöhnlich verglichen werden. W.Lesbar steht trotzdem davor:
-- "nicht geheim" gilt für die dokumentierte Lage, und ein Client, der
-- es anders hält, soll den Rahmen nicht mitreissen.
--
-- Offline schlägt tot: wer nicht verbunden ist, ist auch nicht zu
-- heilen, und das ist die Aussage, die ein Heiler braucht.
-------------------------------------------------
local AUS = "Offline"
local TOT = "Tot"
local GEIST = "Geist"
-- 0.161.0: Jäger im Totstellen. Kein schwerer Zustand -- er lebt.
local TOTGESTELLT = "Totgestellt"
M.TOTGESTELLT = TOTGESTELLT
local UEBERNOMMEN = "Übernommen"
-- DIE VIER LEICHTEN ZUSTAENDE (0.74.0). Verlangt: "ich finde es gut
-- wenn das alles vom Indikator Statustext angezeigt werden kann".
--
-- ALLE VIER SIND AN BLIZZARDS DOKU NACHGELESEN (Forever 1.60.1,
-- UnitDocumentation.lua und IncomingSummonDocumentation.lua), und drei
-- davon zeigt Blizzards eigener Schlachtzugsrahmen in der Mitte des
-- Knopfes (CompactUnitFrame.lua:1462-1488) -- dort stehen die Aufrufe,
-- von denen diese hier abgeschaut sind:
--
--   UnitHasIncomingResurrection   in KEINER Dokudatei, aber von
--                                 Blizzard gerufen (ebd.:1474)
--   C_IncomingSummon.IncomingSummonStatus   nicht geheim, gibt
--                                 Enum.SummonStatus (ebd.:1463-1470)
--   UnitInOtherParty              nicht geheim (ebd.:1485)
--   UnitIsAFK                     SecretInChatMessagingLockdown: in
--                                 Dungeon, Schlachtzug, Mythisch+ und
--                                 PvP-Match GEHEIM. Dann schweigt die
--                                 Anzeige -- W.Bool gibt die Vorgabe.
local BELEBUNG = "Belebung"
local RUF = "Beschwörung"
local RUF_JA = "Angenommen"
local RUF_NEIN = "Abgelehnt"
local ANDERSWO = "Andere Gruppe"
local AFK = "AFK"
-- "BITTE NICHT STOEREN" (0.168.28). Verlangt: "könnte DND nicht in
-- die normale Statusleiste, wo auch AFK steht?" UnitIsDND trägt
-- dieselbe Marke wie UnitIsAFK (UnitDocumentation.lua:1900-1913,
-- SecretInChatMessagingLockdown) und kommt mit demselben Ereignis
-- (PLAYER_FLAGS_CHANGED). Der LETZTE der leichten Zustände: wer nicht
-- gestört werden will, ist da -- alles andere sagt dem Heiler mehr.
local DND = "DND"

-- TRINKEN (0.74.1). Kein Zustand der Einheit, sondern ein BUFF -- es
-- gibt dafür keine Abfrage und kein Filterwort. Erkannt wird er am
-- NAMEN, und das ist die Technik des Vorbilds (Defaults/
-- Indicator_DefaultSpells.lua, I.IsDrinking): jede Getränkestufe hat
-- einen eigenen Zauber, aber fast alle heißen gleich. Den Namen gibt
-- der Client, also stimmt er in jeder Sprache. Neu gebaut, nicht
-- übernommen: Das Vorbild geht alle Buffs durch und vergleicht, Sana fragt
-- gezielt nach dem Namen.
--
-- IM SPIEL GEMESSEN (Forever, 11.11.2026):
--   C_Spell.GetSpellName(430)    -> "Trinken"
--   C_Spell.GetSpellName(167152) -> "Erfrischung"
--   C_UnitAuras.GetAuraDataBySpellName("player", "Trinken", "HELPFUL")
--     gibt ausserhalb des Kampfes die Aura (dort spellId 432 -- eine
--     andere Stufe unter demselben Namen, genau der Grund für den Weg).
--   C_Secrets.GetSpellAuraSecrecy(430) -> 2 = ContextuallySecret
--
-- IM KAMPF SCHWEIGT ES, und zwar ohne Fehler: die Abfrage trägt
-- RequiresNonSecretAura -- "This does not raise a blocked action
-- error - instead, protected APIs will return no values"
-- (SecretPredicatesDocumentation.lua:28-31). Darum steht keine
-- Kampfwache davor; sie wäre ein zweiter Riegel vor demselben Tor.
--
-- 23698 aus dem Vorgänger gehört NICHT dazu: es heißt
-- "Alteracquellwasser" und ist ein einzelnes Getränk. Ein Getränk mit
-- eigenem Buffnamen wird nicht erkannt, bis seine Kennung hier steht.
local TRINKT = "Trinkt"
local TRINK_KENNUNGEN = {430, 167152}
local trinkname = {}

-- Die Namen, soweit der Client sie schon hergibt. GetSpellName ist
-- MayReturnNothing (direkt nach dem Anmelden ist der Zaubersatz nicht
-- geladen): was fehlt, wird beim nächsten Fragen nachgeholt, was da
-- ist, bleibt gemerkt.
local function Trinknamen()
    local C = C_Spell
    local liste = {}
    for _, kennung in ipairs(TRINK_KENNUNGEN) do
        local name = trinkname[kennung]
        if name == nil and type(C) == "table" then
            name = W.Ruf(C.GetSpellName, kennung)
            if W.Lesbar(name) and type(name) == "string" and name ~= "" then
                trinkname[kennung] = name
            else
                name = nil
            end
        end
        if name then liste[#liste + 1] = name end
    end
    return liste
end
M.Trinknamen = Trinknamen

-- W.Lesbar VOR type(): die Abfrage trägt auch
-- SecretWhenUnitAuraRestricted, die Rückgabe darf also geheim sein.
local function Trinkt(charakter)
    local C = C_UnitAuras
    if type(C) ~= "table" then return false end
    local namen = Trinknamen()
    for i = 1, #namen do
        local aura = W.Ruf(C.GetAuraDataBySpellName, charakter, namen[i],
            "HELPFUL")
        if W.Lesbar(aura) and type(aura) == "table" then return true end
    end
    return false
end

-- Der schwere Zustand: nicht zu heilen. "" heißt: alles in Ordnung.
--
-- UEBER W.Bool UND NICHT UEBER W.Lesbar, und das ist eine Entscheidung
-- gegen toten Code: alle drei Abfragen sind belegt NICHT geheim, ein
-- W.Lesbar davor wäre also ein Zweig, den kein Lauf je betritt -- und
-- eine Gegenprobe, die ihn trifft, schlägt nicht an. W.Bool deckt
-- beides ab: es wirft auf einem Geheimwert nicht und gibt dann die
-- Vorgabe. Die Vorgaben sind so gewählt, dass ein Client, der die
-- Funktion nicht hat, "alles in Ordnung" meldet und nicht "tot".
local function Schwer(charakter)
    -- UnitIsConnected trägt Nilable = false; nil kommt also nur von
    -- einem Client ohne die Funktion, und dann gilt "verbunden".
    if not W.Bool(W.Ruf(UnitIsConnected, charakter), true) then return AUS end
    -- Wer sich totstellt, ist nicht tot -- vor den zwei Tot-Fragen.
    if W.Totgestellt(charakter) then return "" end
    if W.Bool(W.Ruf(UnitIsGhost, charakter), false) then return GEIST end
    if W.Bool(W.Ruf(UnitIsDeadOrGhost, charakter), false) then return TOT end
    return ""
end

-- Die Beschwörung. Die Zahlen der Aufzählung werden NACHGESCHLAGEN,
-- nicht hingeschrieben; fehlt sie oder die Funktion, gibt es das Wort
-- nicht. "None" und alles Unbekannte heißt: keine Beschwörung.
local function Rufwort(charakter)
    local C = C_IncomingSummon
    local E = type(Enum) == "table" and Enum.SummonStatus or nil
    if type(C) ~= "table" or type(E) ~= "table" then return "" end
    local stand = W.Zahl(W.Ruf(C.IncomingSummonStatus, charakter))
    if stand == nil then return "" end
    if stand == E.Pending then return RUF end
    if stand == E.Accepted then return RUF_JA end
    if stand == E.Declined then return RUF_NEIN end
    return ""
end

-- Welcher Zustand gilt? Der zweite Wert sagt, ob er SCHWER ist --
-- danach entscheiden Symbol, Fläche und Rahmen, siehe StatusFuellen.
--
-- DIE RANGFOLGE: Offline, Geist, Tot -- und wer tot ist und gerade
-- wiederbelebt wird, zeigt das statt "Tot" (für einen Heiler heißt
-- es: hier nicht noch einmal wirken). Danach Beschwörung, andere
-- Gruppe, Trinkt, AFK, DND. Die leichten kommen nur, wenn kein schwerer
-- gilt.
local function StatusWort(charakter)
    local wort = Schwer(charakter)
    if wort == AUS then return wort, true end
    if wort ~= "" then
        if W.Bool(W.Ruf(UnitHasIncomingResurrection, charakter), false) then
            return BELEBUNG, true
        end
        return wort, true
    end
    -- TOTGESTELLT (0.161.0): der erste der leichten -- wer ihn für
    -- tot hält, heilt ihn nicht.
    if W.Totgestellt(charakter) then return TOTGESTELLT, false end
    wort = Rufwort(charakter)
    if wort ~= "" then return wort, false end
    if W.Bool(W.Ruf(UnitInOtherParty, charakter), false) then
        return ANDERSWO, false
    end
    -- TRINKT VOR AFK, seit 0.168.3. Gemeldet: "beim Statustext kein
    -- Wechsel von AFK zu Trinkt" -- das Trinken hebt den AFK-Status
    -- auf Forever nicht von selbst auf, und AFK stand davor. Für den
    -- Heiler ist "trinkt gerade" die nützlichere Auskunft; endet das
    -- Trinken und gilt AFK noch, steht wieder AFK da.
    if Trinkt(charakter) then return TRINKT, false end
    if W.Bool(W.Ruf(UnitIsAFK, charakter), false) then return AFK, false end
    if W.Bool(W.Ruf(_G.UnitIsDND, charakter), false) then return DND, false end
    return "", false
end
M.StatusWort = StatusWort

-------------------------------------------------
-- DIE DAUER EINES ZUSTANDS (0.120.0): "Tot 1:23", "Offline 12:40",
-- "AFK 0:45" -- am Statustext, einschaltbar mit dem Feld
-- "zustandDauer".
--
-- GEZÄHLT WIRD AB DEM MOMENT, IN DEM SANA DEN ZUSTAND ZUERST SIEHT. Der
-- Client sagt, DASS jemand tot oder offline ist, nicht seit wann. Wer
-- sich einloggt oder /reload macht, während jemand schon tot ist,
-- sieht die Uhr bei null beginnen -- das steht im Hilfetext.
--
-- GEMERKT JE EINHEIT, über die GUID, solange sie lesbar ist: der
-- Token ("raid7") wandert, wenn sich die Gruppe ändert, und die Uhr
-- eines Toten säße dann auf einem Lebenden. Ist die GUID geheim
-- (UnitGUID trägt SecretWhenUnitIdentityRestricted), bleibt der Token.
--
-- "Wird belebt" ist KEIN neuer Zustand: die Uhr des Todes läuft
-- darunter weiter, und wer die Belebung ablehnt, ist nicht erst seit
-- eben tot.
--
-- EIN TAKT VON EINER SEKUNDE, und nur solange ein Text eine Dauer
-- zeigt. Ein Text ist kein geschütztes Bedienelement: SetFormattedText
-- geht auch im Kampf.
-------------------------------------------------
local ZEITWORT = {[AUS] = true, [TOT] = true, [GEIST] = true, [AFK] = true}
local DAUER_LUECKE = 5      -- Sekunden ohne Blick, nach denen eine Uhr verfällt
M.DAUER_LUECKE = DAUER_LUECKE
local seit = {}
local zeitTeile = setmetatable({}, {__mode = "k"})
local takt = nil
M.seit = seit

local function Jetzt()
    return (type(GetTime) == "function") and (W.Zahl(W.Ruf(GetTime)) or 0) or 0
end

local function Wer(charakter)
    if type(UnitGUID) == "function" then
        local g = W.Ruf(UnitGUID, charakter)
        if W.Lesbar(g) and type(g) == "string" and g ~= "" then return g end
    end
    return charakter
end

-- Sekunden als Uhr: 0:07, 12:40, ab einer Stunde 1:02:03.
local function Dauertext(sekunden)
    local s = math.floor(math.max(0, tonumber(sekunden) or 0))
    if s < 3600 then
        return string.format("%d:%02d", math.floor(s / 60), s % 60)
    end
    return string.format("%d:%02d:%02d", math.floor(s / 3600),
        math.floor(s % 3600 / 60), s % 60)
end
M.Dauertext = Dauertext

-- STAND DER TAKT SELBST, HAT NIEMAND WEGGESEHEN (0.168.22, zweite
-- Revision, Prüfer 1, 3.7). Die Uhr verfällt, wenn DAUER_LUECKE lang
-- niemand hinsah -- und hingesehen wird vom Sekundentakt. Steht der
-- während eines Ladebildschirms länger, begann "Tot 3:20" danach bei
-- 0:00, auch für jemanden, der die ganze Zeit im Rahmen stand. Darum:
-- läuft der Takt (es gibt Texte mit Uhr) und liegt sein letzter Schlag
-- länger zurück als die Lücke, gilt jede Uhr, die bei diesem Schlag
-- noch angesehen wurde, als durchgehend angesehen.
-- Dass der Takt beim Ladebildschirm ruht, ist nicht im Client
-- gemessen; der Mechanismus hier ist es (Pruefung/zustand_dry.lua).
local taktAn = false        -- es gibt Texte mit Uhr
local schlag = nil          -- wann der Takt zuletzt schlug
local function Bruecke(jetzt)
    if not schlag then return false end     -- kein Takt: keine Brücke
    if jetzt - schlag <= DAUER_LUECKE then return false end
    for _, s in pairs(seit) do
        if (s.zuletzt or s.ab) >= schlag - 1.5 then s.zuletzt = jetzt end
    end
    schlag = jetzt
    return true
end

-- Wie lange dieser Zustand für diese Einheit schon gilt, in Sekunden --
-- oder nil, wenn er keine Uhr hat. Führt die Merkliste dabei nach.
local function Dauer(wort, charakter)
    local k = Wer(charakter)
    Bruecke(Jetzt())
    if wort == BELEBUNG then
        local s = seit[k]
        if s then s.zuletzt = Jetzt() end      -- angesehen: bleibt
        return s and (Jetzt() - s.ab) or nil
    end
    if not ZEITWORT[wort] then
        seit[k] = nil
        return nil
    end
    -- EINE UHR GILT NUR, SOLANGE JEMAND HINSIEHT (0.168.8, Revision Fund
    -- 3.6). Bis dahin blieb der Anfang stehen, bis ein Knopf denselben
    -- Charakter in einem ANDEREN Zustand sah: Ziel tot, abgewählt,
    -- belebt, zehn Minuten später wieder tot, wieder angewählt --
    -- "Tot 10:00". Der Takt fragt jede Sekunde; war länger als
    -- DAUER_LUECKE niemand da, weiß Sana nicht, was dazwischen war,
    -- und die Uhr beginnt neu.
    local jetzt = Jetzt()
    local s = seit[k]
    if not s or s.wort ~= wort or (jetzt - (s.zuletzt or s.ab)) > DAUER_LUECKE then
        s = {wort = wort, ab = jetzt}
        seit[k] = s
    end
    s.zuletzt = jetzt
    return jetzt - s.ab
end
M.Dauer = Dauer

-- Was niemand mehr ansieht, fliegt aus der Merkliste -- sie wuchs sonst
-- über die Sitzung mit jedem Toten, den ein Zielrahmen je gezeigt hat.
local function SeitFegen()
    local jetzt = Jetzt()
    for k, s in pairs(seit) do
        if (jetzt - (s.zuletzt or s.ab)) > DAUER_LUECKE then seit[k] = nil end
    end
end
M.SeitFegen = SeitFegen

local function MitDauer(teil, wort, sekunden)
    local L = S.kern.sprache
    local sicht = (L and L.T) and L.T(wort) or wort
    return W.Gelingt(teil.region.SetFormattedText, teil.region, "%s %s",
        sicht, Dauertext(sekunden))
end

local Ticken
local function TaktStellen()
    local braucht = next(zeitTeile) ~= nil
    -- Ohne Texte mit Uhr gibt es keinen Schlag, auf den sich eine
    -- Brücke stützen könnte.
    if braucht and not taktAn then schlag = Jetzt() end
    if not braucht then schlag = nil end
    taktAn = braucht
    if braucht and not takt then
        if type(C_Timer) == "table" and type(C_Timer.NewTicker) == "function" then
            takt = W.Ruf(C_Timer.NewTicker, 1, function() Ticken() end)
        end
    elseif not braucht and takt then
        if type(takt) == "table" and type(takt.Cancel) == "function" then
            W.Gelingt(takt.Cancel, takt)
        end
        takt = nil
    end
end

Ticken = function()
    local jetzt = Jetzt()
    Bruecke(jetzt)
    schlag = jetzt
    for teil, d in pairs(zeitTeile) do
        local wort = StatusWort(d.charakter)
        local sekunden = (wort ~= BELEBUNG) and Dauer(wort, d.charakter) or nil
        if sekunden then
            MitDauer(teil, wort, sekunden)
        else
            -- Der Zustand ist vorbei oder hat keine Uhr: das blanke Wort,
            -- und dieser Text braucht den Takt nicht mehr.
            Dauer(wort, d.charakter)
            Setzen(teil, wort)
            if not ZEITWORT[wort] and wort ~= BELEBUNG then zeitTeile[teil] = nil end
        end
    end
    SeitFegen()
    TaktStellen()
end
M.Ticken = Ticken

-- ZURUECK IN DEN VORRAT RAEUMT AUCH DIE UHR (0.168.3). Bis dahin
-- blieb das Teil in zeitTeile stehen: wurde es danach für einen
-- anderen Text verwendet -- den Namen etwa --, schrieb der Takt weiter
-- jede Sekunde "Tot 0:05" hinein. Nur zu sehen, wenn bei laufender Uhr
-- die Indikatoren neu aufgebaut wurden. Gefunden in der Revision.
local function StatusLoesen(teil)
    Loesen(teil)
    if zeitTeile[teil] ~= nil then
        zeitTeile[teil] = nil
        TaktStellen()
    end
end
M.StatusLoesen = StatusLoesen
function M.ZeitTeile()
    local n = 0
    for _ in pairs(zeitTeile) do n = n + 1 end
    return n, takt ~= nil
end

local function StatusFuellen(teil, eintrag, charakter)
    if charakter == nil then
        Loesen(teil)
        local r, g, b, a = Farbe(eintrag)
        Faerben(teil, r, g, b, a)
        if teil.art == "text" then
            zeitTeile[teil] = nil
            TaktStellen()
            -- Im Abbild des Designers: mit Uhr, wenn sie eingeschaltet
            -- ist -- sonst sähe man dort nicht, was der Haken tut.
            if eintrag.zustandDauer == true then
                MitDauer(teil, BEISPIEL.status, 83)
            else
                Setzen(teil, BEISPIEL.status)
            end
        end
        return
    end

    local wort, schwer = StatusWort(charakter)

    if teil.art == "text" then
        Loesen(teil)
        local sekunden = Dauer(wort, charakter)
        if eintrag.zustandDauer == true and sekunden and wort ~= BELEBUNG then
            zeitTeile[teil] = {charakter = charakter}
            MitDauer(teil, wort, sekunden)
        else
            -- Auch "Wird belebt" bleibt im Takt: danach ist er wieder
            -- tot, und die Uhr soll dann sofort weiterlaufen.
            if eintrag.zustandDauer == true and wort == BELEBUNG then
                zeitTeile[teil] = {charakter = charakter}
            else
                zeitTeile[teil] = nil
            end
            Setzen(teil, wort)
        end
        TaktStellen()
        return
    end

    -- Symbol, Fläche und Rahmen zeigen den Zustand als Farbe: grau
    -- für offline, die eingestellte Farbe für tot, unsichtbar, wenn
    -- alles in Ordnung ist.
    --
    -- NUR DIE SCHWEREN ZUSTAENDE (0.74.0). Die leichten sind für den
    -- TEXT dazugekommen; ein Totenkopf oder ein roter Rahmen auf
    -- jemandem, der nur AFK ist oder beschworen wird, wäre eine
    -- andere Anzeige als die, die der Nutzer gelegt hat.
    local r, g, b, a = Farbe(eintrag)
    if wort == AUS then r, g, b = 0.6, 0.6, 0.6 end
    Faerben(teil, r, g, b, a)
    W.Gelingt(teil.region.SetAlpha, teil.region, schwer and 1 or 0)
end

-------------------------------------------------
-- 2. rolle -- Tank, Heiler, Schaden
--
-- DER WEG FUER DAS SYMBOL IST BLIZZARDS EIGENER, und das ist der
-- wichtigste Fund dieser Quelle. Die Rolle selbst darf geheim sein --
-- sie als Tabellenschlüssel zu benutzen, um daraus eine Grafik zu
-- wählen, wirft. Blizzard hat dafür eine Schnittstelle gebaut und
-- sie ausdrücklich für Addons freigegeben:
--
--   Blizzard_UnitFrame/Shared/UnitFrameUtil.lua:471-473 (forever),
--   :440-442 (retail):
--     "Returns possibly-secret roleIconTexture/showRoleIcon for
--      callers that draw the role icon themselves. ...
--      Tainted callers must apply showRoleIcon with
--      SetAlphaFromBoolean; SetShown does not accept secret arguments
--      from tainted execution."
--     UnitFrameUtil.GetUnitRoleIconDisplayInfo = CreateSecureDelegate(...)
--
-- Zurück kommt {roleIconTexture, showRoleIcon, iconWidth}, und beide
-- Felder dürfen geheim sein (GetUnitRoleIconDisplayInfo wickelt sie
-- mit secretwrap, wenn C_Secrets.ShouldUnitIdentityBeSecret gilt --
-- UnitFrameUtil.lua:272-280). Angesehen wird keines davon.
--
-- OHNE EIGENE TEXTURKARTE, und das ist kein Vergessen: ohne sie sind
-- ALLE sechs moeglichen Werte Atlasnamen aus Blizzards eigenen
-- Tabellen (MicroLFGRoleIcons in Blizzard_SharedXMLBase/
-- TextureUtil.lua:185-191, raidRoleAtlases in UnitFrameUtil.lua:215-219,
-- "RaidFrame-Icon-Vehicle" in UnitFrameUtil.lua:244). Damit ist ohne
-- einen Blick auf den Wert sicher, dass SetAtlas der richtige Setzer
-- ist -- bei einer eigenen Karte wäre es ein Pfad ODER ein Atlas, und
-- welcher von beiden, liesse sich an einem Geheimwert nicht fragen.
--
-- ICON_SIZE WIRD NICHT MITGEGEBEN: iconWidth braucht Sana nicht, und
-- die Größe des Indikators steht in der Vorlage. Blizzards eigener
-- Weg (UpdateUnitFrameRoleIcon) setzt die Breite auf 1, wenn kein
-- Symbol gilt -- das wäre Geometrie auf einem Kind des geschützten
-- Knopfes und im Kampf gesperrt.
--
-- ALS TEXT geht es ohne alles: SetFormattedText nimmt den Rollennamen
-- unangesehen an.
-------------------------------------------------
local function RolleInfo(charakter)
    local u = _G.UnitFrameUtil
    local fn = type(u) == "table" and u.GetUnitRoleIconDisplayInfo or nil
    if type(fn) ~= "function" then return nil end
    local info = W.Ruf(fn, charakter, {displayRoleIcon = true,
        displayRaidRoleIcon = true})
    if type(info) ~= "table" then return nil end
    return info
end
M.RolleInfo = RolleInfo

local function RolleFuellen(teil, eintrag, charakter)
    if charakter == nil then
        Loesen(teil)
        if teil.art == "text" then
            Setzen(teil, BEISPIEL.rolle)
        else
            local r, g, b, a = Farbe(eintrag)
            Faerben(teil, r, g, b, a)
        end
        return
    end

    if teil.art == "text" then
        Loesen(teil)
        -- Ohne jede Prüfung: UnitGroupRolesAssigned darf geheim sein,
        -- und "rolle or ''" wäre schon ein Wahrheitstest.
        Setzen(teil, W.Ruf(UnitGroupRolesAssigned, charakter))
        return
    end

    -- DIE FARBE AUCH IM SPIEL, seit 0.168.3: bis dahin färbte nur die
    -- Vorschau. Ein Teil aus dem Vorrat behielt darum die Farbe seines
    -- Vorgängers, und was der Designer zeigte, galt im Spiel nicht.
    local r, g, b, a = Farbe(eintrag)
    Faerben(teil, r, g, b, a)
    local info = RolleInfo(charakter)
    if not info then return end            -- Client ohne die API
    Atlas(teil, info.roleIconTexture)
    AlphaAus(teil, info.showRoleIcon)
end

-------------------------------------------------
-- 3. anführer
--
-- UnitIsGroupLeader darf geheim sein. Der Wahrheitswert geht
-- ungelesen in SetAlphaFromBoolean; die Grafik steht fest, es gibt
-- also nichts zu wählen und damit nichts zu vergleichen.
--
-- Bei kasten und rahmen fällt die Grafik weg und nur das Alpha
-- bleibt -- derselbe Weg, eine Ecke oder ein Ring statt einer Krone.
-------------------------------------------------
local function AnfuehrerFuellen(teil, eintrag, charakter)
    local r, g, b, a = Farbe(eintrag)
    Faerben(teil, r, g, b, a)

    if charakter == nil then
        Loesen(teil)
        if teil.art == "symbol" then
            W.Gelingt(teil.region.SetTexture, teil.region, ANFUEHRER_DATEI)
        end
        return
    end

    if teil.art == "symbol" then
        -- Der Pfad steht im Eintrag, wenn der Nutzer einen gesetzt hat
        -- (I.Stellen hat ihn dann schon gesetzt); sonst Blizzards
        -- Krone. Das ist eine Nutzereinstellung und nie geheim.
        local pfad = eintrag.wert
        if type(pfad) ~= "string" or pfad == "" then
            W.Gelingt(teil.region.SetTexture, teil.region, ANFUEHRER_DATEI)
        end
    end
    AlphaAus(teil, W.Ruf(UnitIsGroupLeader, charakter))
end

-------------------------------------------------
-- 4. kampf
--
-- UnitAffectingCombat ist nicht geheim (UnitDocumentation.lua:614).
-- Gegangen wird trotzdem derselbe Weg wie beim Anführer: ein zweiter
-- Weg für einen Wert, der ohnehin lesbar ist, wäre eine zweite
-- Stelle, an der "nicht im Kampf" anders aussieht.
-------------------------------------------------
local function KampfFuellen(teil, eintrag, charakter)
    local r, g, b, a = Farbe(eintrag)
    Faerben(teil, r, g, b, a)

    if charakter == nil then
        Loesen(teil)
        if teil.art == "text" then
            Setzen(teil, BEISPIEL.kampf)
        else
            Atlas(teil, KAMPF_ATLAS)
        end
        return
    end

    local imKampf = W.Ruf(UnitAffectingCombat, charakter)

    if teil.art == "text" then
        Loesen(teil)
        -- W.Bool und nicht W.Lesbar, aus demselben Grund wie bei
        -- StatusWort: der Wert ist belegt nicht geheim, ein
        -- Lesbar-Zweig wäre toter Code.
        Setzen(teil, W.Bool(imKampf, false) and BEISPIEL.kampf or "")
        return
    end

    if teil.art == "symbol" then
        local pfad = eintrag.wert
        if type(pfad) ~= "string" or pfad == "" then
            Atlas(teil, KAMPF_ATLAS)
        end
    end
    AlphaAus(teil, imKampf)
end

-------------------------------------------------
-- 5. bereit -- die Bereitschaftspruefung
--
-- GetReadyCheckStatus IST NICHT DOKUMENTIERT -- in keinem der beiden
-- Baeume, unter keinem Namen. Belegt ist nur, dass Blizzard sie selbst
-- benutzt: CompactUnitFrame.lua:1372
--   local readyCheckStatus = GetReadyCheckStatus(frame.unit);
-- Ob die Rückgabe geheim sein kann, ist damit NICHT belegt. Behandelt
-- wird sie wie ein moeglicher Geheimwert: W.Lesbar davor, und ist sie
-- unlesbar, wird nichts verglichen und die Anzeige bleibt stehen.
--
-- Die drei Werte, mit denen Blizzard vergleicht ("ready", "notready",
-- "waiting"), stehen in CompactUnitFrame.lua:2113-2122 und in
-- ReadyCheck.lua.
--
-- NICHTS GEWAEHLT heißt nil: zwischen zwei Prüfungen gibt es keinen
-- Zustand, und dann ist nichts zu zeigen.
-------------------------------------------------
local function BereitFuellen(teil, eintrag, charakter)
    local r, g, b, a = Farbe(eintrag)
    Faerben(teil, r, g, b, a)

    if charakter == nil then
        Loesen(teil)
        if teil.art == "text" then
            Setzen(teil, BEISPIEL.bereit)
        else
            Atlas(teil, BEREIT_ATLAS.ready)
            W.Gelingt(teil.region.SetAlpha, teil.region, 1)
        end
        return
    end

    local fn = _G.GetReadyCheckStatus
    if type(fn) ~= "function" then return end
    local stand = W.Ruf(fn, charakter)

    if teil.art == "text" then
        Loesen(teil)
        -- Durchreichen, ohne zu vergleichen: ein Geheimwert geht
        -- genauso durch wie eine Zeichenkette.
        Setzen(teil, stand)
        return
    end

    -- Für das Symbol MUSS gewählt werden, und wählen heißt
    -- vergleichen. Darum erst W.Lesbar: ist der Stand geheim, bleibt
    -- die Anzeige stehen.
    if not W.Lesbar(stand) then return end
    local atlas = (type(stand) == "string") and BEREIT_ATLAS[stand] or nil
    if not atlas then
        W.Gelingt(teil.region.SetAlpha, teil.region, 0)
        return
    end
    Atlas(teil, atlas)
    W.Gelingt(teil.region.SetAlpha, teil.region, 1)
end

-------------------------------------------------
-- 6. marker -- der Schlachtzugsmarker
--
-- GetRaidTargetIndex ist SecretReturns = true
-- (RaidMarkersDocumentation.lua:55) -- IMMER geheim, nicht nur im
-- Kampf. Und trotzdem baubar, weil Blizzard den Index unbesehen
-- weiterreicht:
--
--   Blizzard_UnitFrame/Mainline/TargetFrame.lua:690-692
--     function SetRaidTargetIconTexture(texture, raidTargetIconIndex)
--         texture:SetSpriteSheetCell(raidTargetIconIndex,
--             RAID_TARGET_TEXTURE_ROWS, RAID_TARGET_TEXTURE_COLUMNS)
--     end
--
--   SimpleTextureBaseAPIDocumentation.lua:564-577:
--     SetSpriteSheetCell, SecretArguments = "AllowedWhenTainted",
--     SecretArgumentsAddAspect = { Enum.SecretAspect.TexCoords },
--     Argument "cell": ConditionalSecret = true
--
-- Ein geheimer Index geht also hinein, GENAU WIE BEIM LEBENSBALKEN
-- (StatusBar:SetValue). Nie ansehen, nur durchreichen.
--
-- KEIN RETURNS-BLOCK, also W.Gelingt und nicht W.Ruf: "nichts
-- geliefert" wäre von "geworfen" nicht zu unterscheiden.
--
-- DER EINZIGE VERGLEICH, den es hier gibt, steht hinter W.Lesbar und
-- fragt nur nach nil. Das ist erlaubt und nötig: result ist
-- Nilable = true, und ein Charakter ohne Marker liefert NICHTS. Was
-- nichts liefert, ist nicht geheim -- W.Lesbar(nil) ist wahr --, und
-- dann darf mit nil verglichen werden. Dasselbe Muster wie in
-- Module/Aggro.lua auf dem Maschinenweg.
--
-- WAS NICHT BELEGT IST: ob ein GEHEIMER Index "kein Marker" bedeuten
-- kann. Dann wäre nicht zu sehen, dass der Marker weg ist, und die
-- letzte Zelle blieb stehen. Blizzards eigener Code trifft die Frage
-- nicht (er liest den Index, weil er nicht verfaelscht ist). Nur im
-- Spiel messbar.
-------------------------------------------------
local function MarkerFuellen(teil, eintrag, charakter)
    local region = teil.region
    local pfad = eintrag.wert
    if type(pfad) ~= "string" or pfad == "" then pfad = MARKER_DATEI end
    W.Gelingt(region.SetTexture, region, pfad)

    if charakter == nil then
        -- Vorschau: der Totenkopf, Zelle 8. Eine feste Zahl, kein
        -- Spielwert -- und damit nichts, was einen Anker geheim machen
        -- könnte.
        W.Gelingt(region.SetAlpha, region, 1)
        W.Gelingt(region.SetSpriteSheetCell, region, 8,
            MARKER_ZEILEN, MARKER_SPALTEN)
        return
    end

    local index = W.Ruf(GetRaidTargetIndex, charakter)
    if W.Lesbar(index) and index == nil then
        -- Kein Marker. Über Alpha und nicht über Hide: ein Hide auf
        -- einem Kind des geschützten Knopfes ist im Kampf gesperrt.
        W.Gelingt(region.SetAlpha, region, 0)
        return
    end

    W.Gelingt(region.SetAlpha, region, 1)
    W.Gelingt(region.SetSpriteSheetCell, region, index,
        MARKER_ZEILEN, MARKER_SPALTEN)
end

-------------------------------------------------
-- 7. stufe -- und die Einstufung dazu
--
-- "Stufe und Art" ist der Eintrag, den der Nutzer kennt: eine 82 ist
-- eine Aussage, eine 82 mit "Elite" daneben eine bessere. Beides steht
-- in EINER Quelle und nicht in zwei, weil beides in EINEN Indikator
-- gehört -- zwei Indikatoren nebeneinander müsste der Nutzer von
-- Hand aneinanderschieben.
--
-- "normal" und "trivial" werden weggelassen: sie stehen an jedem
-- zweiten Charakter und sagen nichts.
--
-- Beide Abfragen sind nicht geheim (Belegstellen oben), also darf
-- verglichen und nachgeschlagen werden.
-------------------------------------------------
-- Die Werte von UnitClassification. Belegt durch Blizzards eigene
-- Vergleiche: Blizzard_DamageMeter/DamageMeterEntry.lua:73-77,
-- Blizzard_NamePlates/Blizzard_NamePlateClassificationFrame.lua:120-124,
-- Blizzard_NamePlates/Blizzard_NamePlateUnitFrame.lua:335 ("minus"),
-- Blizzard_UnitFrame/Mainline/TargetFrameUtils.lua:2 ("rareelite").
local EINSTUFUNG_WORT = {
    ["worldboss"] = "Boss",
    ["rareelite"] = "Selten+",
    ["elite"]     = "Elite",
    ["rare"]      = "Selten",
    ["minus"]     = "Schwach",
    ["normal"]    = "",
    ["trivial"]   = "",
}
M.EINSTUFUNG_WORT = EINSTUFUNG_WORT

local function EinstufungWort(charakter)
    local roh = W.Ruf(UnitClassification, charakter)
    -- type() allein, kein W.Lesbar: type ist auch auf einem Geheimwert
    -- erlaubt, und ein Geheimwert ist keine Zeichenkette -- der Zweig
    -- unten wird damit nie mit einem Geheimwert betreten, ohne dass
    -- dafür ein eigener, nie betretener Zweig nötig wäre.
    if type(roh) ~= "string" then return "" end
    local wort = EINSTUFUNG_WORT[roh]
    -- Ein Wert, den diese Liste nicht kennt, zeigt sich selbst: eine
    -- neue Einstufung soll erscheinen, nicht verschwinden.
    if wort == nil then return roh end
    return wort
end
M.EinstufungWort = EinstufungWort

local function StufeFuellen(teil, eintrag, charakter)
    if charakter == nil then
        Loesen(teil)
        Setzen(teil, BEISPIEL.stufe)
        return
    end
    Loesen(teil)
    local stufe = W.Zahl(W.Ruf(UnitLevel, charakter))
    local wort = EinstufungWort(charakter)
    if stufe == nil then
        -- Keine Zahl zu haben heißt hier wirklich "keine": UnitLevel
        -- trägt Nilable = false, nil kommt also nur von einem Client
        -- ohne die Funktion -- oder von einem Geheimwert, den W.Zahl
        -- abgefangen hat.
        if wort ~= "" then Setzen(teil, wort) end
        return
    end
    -- -1 heißt "höher als lesbar" -- so zeigt es Blizzard selbst am
    -- Zielrahmen (ein Totenkopf statt einer Zahl). Hier das Zeichen,
    -- das ohne Grafik auskommt.
    local text = (stufe < 0) and "??" or string.format("%d", stufe)
    if wort ~= "" then text = text .. " " .. wort end
    Setzen(teil, text)
end

-------------------------------------------------
-- 8. einstufung -- allein
-------------------------------------------------
local function EinstufungFuellen(teil, eintrag, charakter)
    Loesen(teil)
    if charakter == nil then
        Setzen(teil, BEISPIEL.einstufung)
        return
    end
    Setzen(teil, EinstufungWort(charakter))
end

-------------------------------------------------
-- 9. zielzahl -- wie viele zielen auf diesen Charakter
--
-- DIE KOSTEN, UND WAS DARAUS FOLGT. Die naheliegende Rechnung ist je
-- Knopf eine Schleife über die Gruppe: "zielt Mitglied m auf MICH?".
-- Das ist O(n) je Knopf und O(n*n) je Ereignis -- im 40er-Schlachtzug
-- 1600 Aufrufe, und UNIT_TARGET feuert in einem Kampf vielfach je
-- Sekunde. Das gehört nicht in den Kampf.
--
-- Darum EINE Zaehlung je Ereignis für ALLE Knöpfe: ein Durchlauf
-- über die Gruppe baut eine Karte "Kennung des Ziels -> Anzahl", und
-- jeder Knopf schlägt darin nach. O(n) je Ereignis, O(1) je Knopf.
-- Die Karte wird von Module/Indikatoren.lua VOR dem Auffrischen für
-- veraltet erklärt (der Haken "vorher") und beim ersten Nachschlagen
-- neu gebaut -- also genau einmal je Ereignis, auch wenn vierzig
-- Knöpfe fragen.
--
-- UND DARUM UEBER UnitGUID UND NICHT UEBER UnitIsUnit. Das ist nicht
-- nur billiger, es ist der einzige Weg, der überhaupt zählen kann:
--
--   UnitIsUnit  UnitDocumentation.lua:2410 --
--               RequiresComparableUnitTokens = true,
--               SecretWhenUnitComparisonRestricted = true
--   SecretPredicatesDocumentation.lua, SecretWhenUnitComparison-
--   Restricted: "Comparisons involving compound unit tokens
--   (eg. 'boss1target') are always secret."
--
-- "party1target" IST so ein zusammengesetzter Token. Die Antwort wäre
-- also immer geheim, und aus geheimen Wahrheitswerten lässt sich
-- nicht summieren: Rechnen mit einem Geheimwert wirft. Eine Zaehlung
-- über UnitIsUnit ist damit NICHT BAUBAR, und das ist kein
-- Geschmacksurteil, sondern die Doku.
--
-- UnitGUID (UnitDocumentation.lua:1241) ist dagegen nur
-- SecretWhenUnitIdentityRestricted -- also lesbar, solange die
-- Identität nicht eingeschraenkt ist. Ist sie es, bleibt die Anzeige
-- STEHEN: die Hausregel aus Kern/Werte.lua, lieber eine Zahl von
-- vorhin als eine, die im Kampf auf null fallt. Gefragt wird vorher
-- C_Secrets.ShouldUnitIdentityBeSecret (ein Prädikat, selbst nie
-- geheim) -- und zusätzlich jeder Wert durch W.Lesbar, denn ein
-- Geheimwert als Tabellenschlüssel wirft.
--
-- SICH SELBST ZAEHLT MIT: wer auf sein Ziel heilt, will sehen, dass er
-- es anvisiert hat.
-------------------------------------------------
local ZAHL_MAX = 40        -- so viele Token gibt es höchstens

local karte = {}           -- GUID -> Anzahl
local karteFrisch = false
local karteGilt = false    -- liess sich überhaupt zählen?

-- Die Token der Gruppe, einschliesslich des Spielers. Dieselbe
-- Aufteilung wie in Rahmen/Gruppe.lua: die party-Token zählen einen
-- selbst nicht mit, die raid-Token schon.
local function Token(i)
    if W.Bool(W.Ruf(IsInRaid), false) then return "raid" .. i end
    if i == 1 then return "player" end
    return "party" .. (i - 1)
end

local function Gruppengroesse()
    local n = W.Zahl(W.Ruf(GetNumGroupMembers))
    if not n or n < 1 then return 1 end       -- allein: nur der Spieler
    if n > ZAHL_MAX then return ZAHL_MAX end
    return n
end

local function IdentitaetGeheim(charakter)
    local c = _G.C_Secrets
    local fn = type(c) == "table" and c.ShouldUnitIdentityBeSecret or nil
    if type(fn) ~= "function" then return false end
    local wert = W.Ruf(fn, charakter)
    if not W.Lesbar(wert) then return true end      -- im Zweifel vorsichtig
    if wert == nil then return false end
    return wert and true or false
end
M.IdentitaetGeheim = IdentitaetGeheim

-- Einmal je Ereignis. Der Merker fallt AUCH bei Misserfolg: sonst
-- versuchte jeder der vierzig Knöpfe es neu.
--
-- ALLES ODER NICHTS, und das ist der Punkt: EIN Token, der nicht zu
-- lesen ist, macht die ganze Zahl falsch -- sie wäre dann zu klein,
-- und eine zu kleine Zahl ist schlimmer als keine. Darum bricht der
-- erste unlesbare Token ab und die Anzeige bleibt stehen.
--
-- "NIEMAND HAT EIN ZIEL" IST DAGEGEN EIN ERGEBNIS, kein Misserfolg:
-- dann ist die Karte leer, karteGilt ist WAHR, und der Zähler zeigt
-- 0. Beides in einen Topf zu werfen wäre der Fehler, bei dem ein
-- Zähler stehenbleibt, obwohl niemand mehr zielt.
local function KarteBauen()
    if karteFrisch then return karteGilt end
    karteFrisch = true
    karteGilt = false
    for k in pairs(karte) do karte[k] = nil end

    if type(UnitGUID) ~= "function" then return false end
    local n = Gruppengroesse()
    for i = 1, n do
        local ziel = Token(i) .. "target"
        local guid = W.Ruf(UnitGUID, ziel)
        -- EIN EINZIGER RIEGEL, UND ZWAR W.Lesbar.
        --
        -- Das Prädikat ShouldUnitIdentityBeSecret steht hier
        -- ABSICHTLICH NICHT davor, obwohl es das naheliegende wäre.
        -- Es wäre ein zweiter Riegel vor demselben Tor: wo das
        -- Prädikat "geheim" sagt, ist auch der Wert geheim, und
        -- W.Lesbar fängt ihn. Umgekehrt kann das Prädikat auf einem
        -- Client FEHLEN, während der Wert geheim ist -- dann trägt
        -- nur W.Lesbar. Zwei Riegel, von denen einer nie zuerst
        -- greift, heissen: der eine ist nicht prüfbar, und was nicht
        -- prüfbar ist, steht hier nicht.
        --
        -- Gebraucht wird er, weil ein Geheimwert als
        -- Tabellenschlüssel WIRFT. type() wäre auf ihm erlaubt, der
        -- Schlüssel ist es nicht.
        if not W.Lesbar(guid) then return false end
        -- nil heißt "dieser Charakter hat kein Ziel" (Nilable = true)
        -- -- ein Ergebnis, kein Misserfolg.
        if type(guid) == "string" then
            karte[guid] = (karte[guid] or 0) + 1
        end
    end
    karteGilt = true
    return true
end
M.KarteBauen = KarteBauen

-- Der Haken, den Module/Indikatoren.lua vor dem Auffrischen ruft.
local function KarteVeralten()
    karteFrisch = false
    return true
end
M.KarteVeralten = KarteVeralten

-- Nur für den Bericht und die Prüfung.
function M.Karte() return karte end

local function ZielzahlFuellen(teil, eintrag, charakter)
    Loesen(teil)
    if charakter == nil then
        Setzen(teil, BEISPIEL.zielzahl)
        return
    end
    -- ZWEI RIEGEL, UND BEIDE WERDEN GEBRAUCHT -- das ist nicht
    -- derselbe Fall zweimal:
    --
    --   KarteBauen falsch   EIN TOKEN DER GRUPPE war nicht zu lesen.
    --                       Die Zahl wäre dann zu klein, und eine zu
    --                       kleine Zahl ist schlimmer als keine.
    --   guid unlesbar       DIESER Charakter ist nicht zu lesen. Dann
    --                       gibt es nichts nachzuschlagen.
    --
    -- Die Geheimhaltung gilt JE CHARAKTER
    -- (ShouldUnitIdentityBeSecret nimmt einen Token), beides kann also
    -- einzeln eintreten.
    if not KarteBauen() then return end     -- unlesbar: stehenlassen
    local guid = W.Ruf(UnitGUID, charakter)
    -- DIESER Charakter ist nicht nachzuschlagen: LEER, nicht
    -- stehenlassen (0.168.8, Revision Fund 3.8). Stehen blieb sonst
    -- die Zahl dessen, der vorher auf diesem Token stand.
    if not W.Lesbar(guid) or type(guid) ~= "string" then
        Setzen(teil, "")
        return
    end
    local n = karte[guid]
    -- 0 statt leer: "niemand zielt auf dich" ist eine Aussage, und ein
    -- leeres Feld sieht wie ein kaputter Indikator aus.
    Setzen(teil, string.format("%d", n or 0))
end

-------------------------------------------------
-- 10. erholt -- Gasthaus oder Stadt (0.75.0)
--
-- Verlangt: "was noch fehlt ist ein Indikator für den Status erholt
-- wenn man in einem Gasthaus oder Stadt ist" -- als eigene Quelle und
-- mit Blizzards animiertem Zzz als Symbol (beides so gewählt).
--
-- IsResting() NIMMT KEINE EINHEIT (PlayerScriptDocumentation.lua,
-- kein Arguments-Block, keine Geheimmarke): das Spiel gibt den
-- Zustand nur für den Spieler selbst her. Auf jedem anderen Knopf
-- bleibt die Quelle darum leer -- ein Gruppenmitglied als "erholt" zu
-- zeigen, weil ICH im Gasthaus stehe, wäre gelogen.
--
-- "Ist das mein eigener Knopf?" fragt UnitIsUnit. Die trägt
-- SecretWhenUnitComparisonRestricted; ist die Antwort geheim, gilt
-- "nein" (W.Bool) und die Anzeige schweigt.
--
-- DAS ZZZ IST BLIZZARDS EIGENES, nachgebaut nach
-- Blizzard_UnitFrame/Mainline/PlayerFrame.xml:395-413: der Atlas
-- UI-HUD-UnitFrame-Player-Rest-Flipbook ist ein Bogen aus 7 Zeilen
-- und 6 Spalten, 42 Bilder, eine FlipBook-Animation spielt sie in
-- 1,5 Sekunden und wiederholt. Ein stehendes Erholt-Symbol gibt es im
-- Forever-Quellbaum nicht.
--
-- EIN EIGENES BILD NEBEN DER REGION, nicht die Region selbst: die
-- Animation verstellt die Texturkanten ihres Ziels, und ein Teil geht
-- nach dem Lösen in den VORRAT. Käme es mit verstellten Kanten und
-- fremdem Atlas zurück, zeigte die nächste Quelle einen Ausschnitt.
-- So bleibt die Region unberührt, und ErholtLoesen räumt, was hier
-- angeschaltet wurde. Die Animation gehört dem Bild selbst und hat
-- kein eigenes Ziel -- so steht es auch bei Blizzard
-- (Blizzard_ProfessionsRecipeCrafterDetails.xml:42-49).
--
-- OHNE ANIMATION DAS STANDBILD (siehe Schlaf): der Atlas allein wäre
-- der ganze Bogen, 42 winzige Bilder nebeneinander.
-------------------------------------------------
local ERHOLT_ATLAS = "UI-HUD-UnitFrame-Player-Rest-Flipbook"
local ERHOLT_ZEILEN, ERHOLT_SPALTEN, ERHOLT_BILDER = 7, 6, 42
local ERHOLT_DAUER = 1.5

local function Erholt(charakter)
    if not W.Bool(W.Ruf(UnitIsUnit, charakter, "player"), false) then
        return false
    end
    return W.Bool(W.Ruf(IsResting), false)
end
M.Erholt = Erholt

-- DAS STANDBILD (0.75.1). Verlangt: "bitte noch Option zur statischen
-- Anzeige verfügbar machen". Dasselbe Bild, EIN Feld des Bogens, über
-- SetSpriteSheetCell(cell, numRows, numColumns)
-- (SimpleTextureBaseAPIDocumentation.lua:565-577) -- derselbe Aufruf,
-- mit dem Sana den Schlachtzugsmarker aus seiner Streifengrafik holt.
--
-- BILD 21 VON 42 IST GEWAEHLT, NICHT BELEGT: die Mitte des Ablaufs.
-- Welches Feld das Zzz am vollsten zeigt, sieht nur das Auge im Spiel;
-- die Zahl steht hier an einer Stelle.
local ERHOLT_STANDBILD = 21

-- Das Bild, und die Animation dazu, WENN der Client sie kann. Das
-- Standbild braucht sie nicht -- ein Client ohne FlipBook zeigt es
-- trotzdem.
local function SchlafBauen(teil)
    local region = teil.region
    local eltern = W.Ruf(region.GetParent, region)
    if type(eltern) ~= "table" then return nil end
    local bild = W.Ruf(eltern.CreateTexture, eltern, nil, "OVERLAY")
    if type(bild) ~= "table" then return nil end
    W.Gelingt(bild.SetAllPoints, bild, region)
    W.Gelingt(bild.SetAtlas, bild, ERHOLT_ATLAS)
    teil.sanaErholtBild = bild

    if type(bild.CreateAnimationGroup) ~= "function" then return bild end
    local g = W.Ruf(bild.CreateAnimationGroup, bild)
    if type(g) ~= "table" then return bild end
    local f = W.Ruf(g.CreateAnimation, g, "FlipBook")
    if type(f) ~= "table" then return bild end
    W.Gelingt(f.SetFlipBookRows, f, ERHOLT_ZEILEN)
    W.Gelingt(f.SetFlipBookColumns, f, ERHOLT_SPALTEN)
    W.Gelingt(f.SetFlipBookFrames, f, ERHOLT_BILDER)
    W.Gelingt(f.SetFlipBookFrameWidth, f, 0)
    W.Gelingt(f.SetFlipBookFrameHeight, f, 0)
    W.Gelingt(f.SetDuration, f, ERHOLT_DAUER)
    W.Gelingt(f.SetSmoothing, f, "NONE")
    W.Gelingt(g.SetLooping, g, "REPEAT")
    teil.sanaErholtAnim = g
    return bild
end

-- An und aus, bewegt oder stehend. GEBAUT WIRD EINMAL JE TEIL und
-- danach nur gezeigt: ein Bild und eine Animationsgruppe lassen sich
-- in WoW nicht löschen. Eine laufende Animation wird NICHT neu
-- gestartet -- sonst spränge das Zzz bei jedem Auffrischen auf sein
-- erstes Bild.
--
-- WER BEWEGT WILL UND KEINE ANIMATION HAT, BEKOMMT DAS STANDBILD: ein
-- stehendes Zzz sagt dasselbe. Geht auch das nicht (kein
-- SetSpriteSheetCell), bleibt das Bild weg -- der Atlas allein wäre
-- der ganze Bogen, 42 winzige Bilder nebeneinander.
local function Schlaf(teil, an, bewegt)
    local bild, g = teil.sanaErholtBild, teil.sanaErholtAnim
    if not an then
        if g then W.Gelingt(g.Stop, g) end
        if bild then W.Gelingt(bild.Hide, bild) end
        return false
    end
    if not bild then
        -- EIN FEHLGESCHLAGENER BAU WIRD GEMERKT. Sonst legte jedes
        -- Auffrischen ein weiteres Bild an, das nie wieder
        -- wegzubekommen ist.
        if teil.sanaErholtKein then return false end
        bild = SchlafBauen(teil)
        if not bild then
            teil.sanaErholtKein = true
            return false
        end
        g = teil.sanaErholtAnim
    end
    if bewegt and g then
        W.Gelingt(bild.Show, bild)
        if not W.Bool(W.Ruf(g.IsPlaying, g), false) then W.Gelingt(g.Play, g) end
        return true
    end
    -- ERST ANHALTEN, DANN DAS FELD SETZEN: die Animation schreibt
    -- dieselben Texturkanten.
    if g then W.Gelingt(g.Stop, g) end
    if not W.Gelingt(bild.SetSpriteSheetCell, bild, ERHOLT_STANDBILD,
        ERHOLT_ZEILEN, ERHOLT_SPALTEN)
    then
        W.Gelingt(bild.Hide, bild)
        return false
    end
    W.Gelingt(bild.Show, bild)
    return true
end

local function ErholtLoesen(teil)
    Schlaf(teil, false)
    Loesen(teil)
end
M.ErholtLoesen = ErholtLoesen

local function ErholtFuellen(teil, eintrag, charakter)
    local r, g, b, a = Farbe(eintrag)
    Faerben(teil, r, g, b, a)

    -- Ohne Charakter ist es die Vorschau des Designers: dort gilt
    -- "erholt", damit zu sehen ist, was man legt.
    local erholt = true
    if charakter ~= nil then erholt = Erholt(charakter) end

    if teil.art == "text" then
        Loesen(teil)
        Setzen(teil, erholt and BEISPIEL.erholt or "")
        return
    end

    if teil.art == "symbol" then
        -- Ein eigener Pfad des Nutzers geht vor (I.Stellen hat ihn
        -- dann schon gesetzt); sonst das Zzz, und die Region selbst
        -- bleibt unsichtbar -- sie trägt dann kein Bild.
        local pfad = eintrag.wert
        if type(pfad) ~= "string" or pfad == "" then
            -- "erholtBewegt" ist die Wahl des Nutzers; fehlt das Feld
            -- (ein Eintrag von Hand), gilt bewegt -- die Vorgabe.
            Schlaf(teil, erholt, eintrag.erholtBewegt ~= false)
            W.Gelingt(teil.region.SetAlpha, teil.region, 0)
            return
        end
        Schlaf(teil, false)
    end
    W.Gelingt(teil.region.SetAlpha, teil.region, erholt and 1 or 0)
end

-------------------------------------------------
-- DIE SECHS AUS 0.88.0
--
-- Verlangt: Zielhervorhebung; Phasen-, Wiederbelebungs- und
-- Beschwörungs-Symbol; Gruppennummer und PvP-Symbol.
--
-- DIE BILDER SIND BLIZZARDS, aus dem Schlachtzugsrahmen
-- (Blizzard_UnitFrame/Shared/CompactUnitFrame.lua:1404-1441,
-- centerStatusSetupData): RaidFrame-Icon-Rez, -SummonPending,
-- -SummonAccepted, -SummonDeclined, -Phasing. Alles Atlasnamen.
-------------------------------------------------
local ZIEL = "target"
local PHASE = "Phase"
local PVP = "PvP"
local REZ_ATLAS = "RaidFrame-Icon-Rez"
local PHASE_ATLAS = "RaidFrame-Icon-Phasing"
local RUF_ATLAS = {
    [RUF] = "RaidFrame-Icon-SummonPending",
    [RUF_JA] = "RaidFrame-Icon-SummonAccepted",
    [RUF_NEIN] = "RaidFrame-Icon-SummonDeclined",
}
-- Die drei PvP-Zeichen des Spielerrahmens
-- (Blizzard_UnitFrame/Mainline/PlayerFrame.lua:393-398).
local PVP_ATLAS = {
    ["Horde"] = "UI-HUD-UnitFrame-Player-PVP-HordeIcon",
    ["Alliance"] = "UI-HUD-UnitFrame-Player-PVP-AllianceIcon",
    ["FFA"] = "UI-HUD-UnitFrame-Player-PVP-FFAIcon",
}
M.PVP_ATLAS = PVP_ATLAS

-- Das Bild eines Symbols: der Atlas -- außer der Nutzer hat eine
-- eigene Datei gewählt (dasselbe wie beim Kampfsymbol).
local function Bild(teil, eintrag, atlas)
    if teil.art ~= "symbol" then return end
    local pfad = eintrag.wert
    if type(pfad) ~= "string" or pfad == "" then Atlas(teil, atlas) end
end

-- Zeigen oder verstecken nach einem LESBAREN Wahrheitswert.
local function Zeigen(teil, an)
    return W.Gelingt(teil.region.SetAlpha, teil.region, an and 1 or 0)
end

-- 11. meinziel -- wen ICH im Ziel habe
--
-- UnitIsUnit trägt SecretWhenUnitComparisonRestricted
-- (UnitDocumentation.lua:2413): die Antwort KANN geheim sein. Darum
-- derselbe Weg wie beim Anführer -- SetAlphaFromBoolean, die Maschine
-- entscheidet, Lua sieht den Wert nie.
local function MeinZielFuellen(teil, eintrag, charakter)
    local r, g, b, a = Farbe(eintrag)
    Faerben(teil, r, g, b, a)
    if charakter == nil then Loesen(teil) return end
    AlphaAus(teil, W.Ruf(UnitIsUnit, charakter, ZIEL))
end

-- 11b. uebernommen -- bezaubert, gedankenkontrolliert (0.161.0)
--
-- Verlangt: "am besten sollten übernommene Spieler mit einer Farbe wie
-- bei den Dispels markiert werden, evtl. LILA", "so gestalten, dass
-- eine eigene Farbwahl möglich ist".
--
-- UnitIsCharmed (UnitDocumentation.lua:1839) trägt
-- SecretWhenUnitPossessionRestricted: die Antwort KANN geheim sein.
-- Darum derselbe Weg wie bei "meinziel": SetAlphaFromBoolean, die
-- Maschine entscheidet, Lua sieht den Wert nie. Die FARBE ist die des
-- Indikators -- im Designer frei wählbar wie bei jedem Kasten.
local function UebernommenFuellen(teil, eintrag, charakter)
    local r, g, b, a = Farbe(eintrag)
    Faerben(teil, r, g, b, a)
    if teil.art == "text" then Setzen(teil, UEBERNOMMEN) end
    if charakter == nil then Loesen(teil) return end
    AlphaAus(teil, W.Ruf(UnitIsCharmed, charakter))
end

-- 12. phase -- in einer anderen Phase
--
-- UnitPhaseReason: reason Nilable = true, nil heißt "gleiche Phase";
-- SecretWhenUnitIdentityRestricted (:2653). Hier MUSS verglichen
-- werden ("ist es nil?"), und das geht nur an einem lesbaren Wert --
-- ist er geheim, schweigt die Anzeige. Nur für Verbundene: so fragt
-- auch Blizzard (PartyMemberFrame.lua:500).
local function InAndererPhase(charakter)
    if not W.Bool(W.Ruf(UnitIsConnected, charakter), true) then return false end
    local grund = W.Ruf(UnitPhaseReason, charakter)
    if not W.Lesbar(grund) then return false end
    return grund ~= nil
end
M.InAndererPhase = InAndererPhase

local function PhaseFuellen(teil, eintrag, charakter)
    local r, g, b, a = Farbe(eintrag)
    Faerben(teil, r, g, b, a)
    Bild(teil, eintrag, PHASE_ATLAS)
    if charakter == nil then
        Loesen(teil)
        if teil.art == "text" then Setzen(teil, PHASE) end
        return
    end
    local an = InAndererPhase(charakter)
    if teil.art == "text" then
        Loesen(teil)
        Setzen(teil, an and PHASE or "")
        return
    end
    Zeigen(teil, an)
end

-- 13. belebung -- wird wiederbelebt
local function BelebungFuellen(teil, eintrag, charakter)
    local r, g, b, a = Farbe(eintrag)
    Faerben(teil, r, g, b, a)
    Bild(teil, eintrag, REZ_ATLAS)
    if charakter == nil then
        Loesen(teil)
        if teil.art == "text" then Setzen(teil, BELEBUNG) end
        return
    end
    local an = W.Bool(W.Ruf(UnitHasIncomingResurrection, charakter), false)
    if teil.art == "text" then
        Loesen(teil)
        Setzen(teil, an and BELEBUNG or "")
        return
    end
    Zeigen(teil, an)
end

-- 14. beschwoerung -- drei Stände, drei Bilder
local function BeschwoerungFuellen(teil, eintrag, charakter)
    local r, g, b, a = Farbe(eintrag)
    Faerben(teil, r, g, b, a)
    if charakter == nil then
        Loesen(teil)
        if teil.art == "text" then
            Setzen(teil, RUF)
        else
            Bild(teil, eintrag, RUF_ATLAS[RUF])
        end
        return
    end
    local wort = Rufwort(charakter)
    if teil.art == "text" then
        Loesen(teil)
        Setzen(teil, wort)
        return
    end
    -- HIER GEWINNT DER STAND, nicht die eigene Datei: drei Stände
    -- brauchen drei Bilder, und eine Datei kann nur eines sein.
    if wort ~= "" then Atlas(teil, RUF_ATLAS[wort]) end
    Zeigen(teil, wort ~= "")
end

-- 15. pvp
--
-- ZWEI WEGE. Blizzard gibt für Addons eine eigene Auskunft heraus
-- (UnitFrameUtil.GetUnitPvPIndicatorDisplayInfo,
-- Blizzard_UnitFrame/Shared/UnitFrameUtil.lua:123-134 und :460) --
-- ihre Felder dürfen geheim sein und werden nur weitergereicht, wie
-- beim Rollensymbol. Es gibt sie aber NUR, wo es Ehrenränge gibt
-- (ebd.:447: "left undefined on Classic"). Fehlt sie, wird selbst
-- gefragt -- und dann nur an lesbaren Werten:
--   UnitIsPVPFreeForAll  :2243   nicht geheim
--   UnitIsPVP            :2227   SecretWhenUnitIdentityRestricted
--   UnitFactionGroup     :1209   erster Rückgabewert, eine Marke
local function PvPSelbst(charakter)
    if W.Bool(W.Ruf(UnitIsPVPFreeForAll, charakter), false) then return "FFA" end
    local an = W.Ruf(UnitIsPVP, charakter)
    if not W.Lesbar(an) or not an then return nil end
    local fraktion = W.Ruf(UnitFactionGroup, charakter)
    if not W.Lesbar(fraktion) or PVP_ATLAS[fraktion] == nil then return nil end
    return fraktion
end
M.PvPSelbst = PvPSelbst

local function PvPFuellen(teil, eintrag, charakter)
    local r, g, b, a = Farbe(eintrag)
    Faerben(teil, r, g, b, a)
    if charakter == nil then
        Loesen(teil)
        if teil.art == "text" then
            Setzen(teil, PVP)
        else
            Atlas(teil, PVP_ATLAS["FFA"])
        end
        return
    end
    if teil.art == "text" then
        Loesen(teil)
        Setzen(teil, PvPSelbst(charakter) and PVP or "")
        return
    end
    local U = UnitFrameUtil
    if type(U) == "table" and type(U.GetUnitPvPIndicatorDisplayInfo) == "function" then
        local info = W.Ruf(U.GetUnitPvPIndicatorDisplayInfo, charakter)
        if type(info) == "table" then
            Atlas(teil, info.pvpIconAtlas)
            if AlphaAus(teil, info.showPvPIcon) then return end
        end
    end
    local marke = PvPSelbst(charakter)
    if marke then Atlas(teil, PVP_ATLAS[marke]) end
    Zeigen(teil, marke ~= nil)
end

-- 16. gruppennummer -- die Schlachtzugsgruppe
--
-- DIE NUMMER KOMMT AUS DEM TOKEN, wo es geht: "raid17" ist der
-- siebzehnte, und das ist eine gewöhnliche Zeichenkette aus
-- Rahmen/Knopf.lua. Für alle anderen (Spieler, Ziel, Fokus) fragt
-- UnitInRaid (:1683, SecretWhenUnitIdentityRestricted) -- ist die
-- Antwort geheim, bleibt das Feld leer: GetRaidRosterInfo nähme sie
-- von einem Addon nicht an.
--
-- GetRaidRosterInfo steht in keiner Dokudatei; Blizzard ruft sie
-- selbst (CompactRaidGroup.lua:59: name, rank, subgroup). Was
-- zurückkommt, geht UNANGESEHEN in den Text.
local function Raidplatz(charakter)
    local n = tonumber(string.match(charakter, "^raid(%d+)$"))
    if n then return n end
    local platz = W.Ruf(UnitInRaid, charakter)
    if not W.Lesbar(platz) or type(platz) ~= "number" then return nil end
    return platz
end
M.Raidplatz = Raidplatz

local function GruppennummerFuellen(teil, eintrag, charakter)
    if teil.art ~= "text" then return end
    Loesen(teil)
    if charakter == nil then Setzen(teil, BEISPIEL.gruppennummer) return end
    local platz = Raidplatz(charakter)
    if not platz then Setzen(teil, "") return end
    local _, _, gruppe = W.Ruf(GetRaidRosterInfo, platz)
    if W.Nichts(gruppe) then Setzen(teil, "") return end
    Setzen(teil, gruppe)
end

-------------------------------------------------
-- 17. besitzer, 18. namebesitzer -- zu wem ein Begleiter gehört
--     (0.150.0)
--
-- Verlangt: "Im Namen des Begleiters hätte ich gern noch eine
-- Möglichkeit, dass gezeigt wird, zu wem der Begleiter gehört."
--
-- DER BESITZER STEHT IM TOKEN: "pet" gehört "player", "partypetN"
-- gehört "partyN", "raidpetN" gehört "raidN" -- dieselbe Zuordnung, mit
-- der Rahmen/Gruppenbegleiter die Token baut, nur rückwärts. Gefragt
-- wird der Client dafür nicht.
--
-- ZWEI QUELLEN, weil es zwei Wünsche sind:
--   besitzer      nur der Name des Besitzers -- frei zu legen, etwa
--                 klein unter den Namen des Begleiters
--   namebesitzer  "Wolf (Nolaf)" in EINEM Text
--
-- NAMEN KÖNNEN GEHEIM SEIN. Darum wird nichts verglichen, was nicht
-- lesbar ist, und zusammengesetzt wird von SetFormattedText -- das
-- nimmt Geheimwerte an (Rahmen/Indikator.lua, Quelle "leben"). Ein ".."
-- hier wäre ein Rechnen mit einem Geheimwert.
--
-- KEIN BEGLEITER, KEIN BESITZER: "besitzer" bleibt auf einem Spieler
-- leer, "namebesitzer" zeigt dort einfach den Namen.
local function BesitzerVon(charakter)
    if type(charakter) ~= "string" then return nil end
    if charakter == "pet" or charakter == "playerpet" then return "player" end
    local n = string.match(charakter, "^partypet(%d+)$")
    if n then return "party" .. n end
    n = string.match(charakter, "^raidpet(%d+)$")
    if n then return "raid" .. n end
    return nil
end
M.BesitzerVon = BesitzerVon

-- Lesbar UND leer? Nur dann darf "kein Name" behauptet werden.
local function Namenlos(name)
    return W.Lesbar(name) and (name == nil or name == "")
end

local function BesitzerFuellen(teil, eintrag, charakter)
    if teil.art ~= "text" then return end
    Loesen(teil)
    if charakter == nil then Setzen(teil, BEISPIEL.besitzer) return end
    local wer = BesitzerVon(charakter)
    if not wer then
        W.Gelingt(teil.region.SetText, teil.region, "")
        return
    end
    -- OHNE Setzen(): das übersetzt, und ein Name ist kein Wort.
    W.Gelingt(teil.region.SetText, teil.region, W.Name(wer))
end

local function NameBesitzerFuellen(teil, eintrag, charakter)
    if teil.art ~= "text" then return end
    Loesen(teil)
    if charakter == nil then Setzen(teil, BEISPIEL.namebesitzer) return end
    local region = teil.region
    local name = W.Name(charakter)
    local wer = BesitzerVon(charakter)
    -- OHNE "wer and W.Name(wer) or nil" (0.168.5): das "or" dahinter
    -- wäre ein Wahrheitstest auf dem Namen, und der darf geheim sein.
    local besitzer = nil
    if wer ~= nil then besitzer = W.Name(wer) end
    if wer == nil or Namenlos(besitzer) or Namenlos(name) then
        -- Kein Begleiter, oder einer der beiden Namen fehlt: der Name
        -- allein -- roh, wie die Quelle "name".
        W.Gelingt(region.SetText, region, name)
        return
    end
    W.Gelingt(region.SetFormattedText, region, "%s (%s)", name, besitzer)
end

-------------------------------------------------
-- Anmelden
-------------------------------------------------
-------------------------------------------------
-- 19. kontrolle -- Kontrollverlust (0.168.26)
--
-- Verlangt: "ja dann das noch mit einbauen bitte" -- nach der Frage,
-- ob die beiden "Übernommen"-Indikatoren das nicht schon abdecken.
-- Sie tun es nicht: UnitIsCharmed sagt "kämpft für den Gegner". Hier
-- geht es um den, der zur Gruppe gehört und gerade nichts tun kann --
-- betäubt, in Furcht, verwandelt, entwaffnet, zum Schweigen gebracht.
--
-- DIE SCHNITTSTELLE IST C_LossOfControl
-- (Blizzard_APIDocumentationGenerated/LossOfControlDocumentation.lua):
--   GetActiveLossOfControlDataCountByUnit(unit)   -> Zahl, OHNE
--       Geheimmarke (:52-65). Daran hängt "zeigen oder nicht".
--   GetActiveLossOfControlDataByUnit(unit, i)     -> LossOfControlData,
--       SecretWhenLossOfControlInfoRestricted (:26-41). Die Felder
--       können also geheim sein -- AUSSER priority und displayType,
--       die tragen NeverSecret (:163-164). Gewählt wird darum nach
--       priority, wie in Blizzards Arena-Rahmen
--       (CompactArenaFrame.lua:475-480), und Symbol und Text gehen
--       UNANGESEHEN in die Senken (SetTexture, SetFormattedText).
--
-- KEINE RESTZEIT. GetActiveLossOfControlDuration liefert ein
-- Dauer-Objekt, und das nimmt nur Blizzards eigener Code
-- (SetCooldownFromDurationObject, siehe Module/Auren.lua).
--
-- NICHT IM CLIENT GEMESSEN: ob die Zählung für Gruppenmitglieder im
-- Kampf etwas liefert. Blizzard selbst nutzt die Schnittstelle nur in
-- der Arena und schreibt dort "I don't think this will work any more"
-- (ebd.:470-471). Liefert sie nichts, bleibt der Indikator leer --
-- er wirft nicht. M.Kontrolle zählt für /sana, was gelesen wurde.
-------------------------------------------------
local KONTROLLE = "Kontrollverlust"
local KONTROLLE_BILD = "Interface\\Icons\\Spell_Frost_Stun"
M.kontrolle = {gefragt = 0, gezaehlt = 0, gelesen = 0, unlesbar = 0}

-- nil: kein Kontrollverlust (oder nicht zu sagen). false: es gibt
-- einen, aber kein Eintrag ist zu lesen. Sonst der mit der höchsten
-- priority.
local function KontrolleLesen(charakter)
    local z = M.kontrolle
    z.gefragt = z.gefragt + 1
    local cl = _G.C_LossOfControl
    if type(cl) ~= "table" then return nil end
    local n = W.Zahl(W.Ruf(cl.GetActiveLossOfControlDataCountByUnit, charakter))
    if not n or n < 1 then return nil end
    z.gezaehlt = z.gezaehlt + 1
    local bester, rang = nil, nil
    for i = 1, math.min(n, 10) do
        local d = W.Ruf(cl.GetActiveLossOfControlDataByUnit, charakter, i)
        if W.Lesbar(d) and type(d) == "table" then
            local p = W.Zahl(d.priority) or 0
            if bester == nil or p > rang then bester, rang = d, p end
        end
    end
    if bester == nil then z.unlesbar = z.unlesbar + 1 return false end
    z.gelesen = z.gelesen + 1
    return bester
end
M.KontrolleLesen = KontrolleLesen

local function KontrolleFuellen(teil, eintrag, charakter)
    local r, g, b, a = Farbe(eintrag)
    Faerben(teil, r, g, b, a)
    if charakter == nil then
        -- Die Vorschau des Designers.
        Loesen(teil)
        if teil.art == "text" then Setzen(teil, BEISPIEL["kontrolle"]) end
        if teil.art == "symbol" then
            W.Gelingt(teil.region.SetTexture, teil.region, KONTROLLE_BILD)
        end
        return
    end
    local d = KontrolleLesen(charakter)
    if teil.art == "text" then
        Loesen(teil)
        if d then
            -- Der Text des Spiels ("Betäubt", "Furcht"), unangesehen.
            W.Gelingt(teil.region.SetFormattedText, teil.region, "%s", d.displayText)
        else
            Setzen(teil, d == false and KONTROLLE or "")
        end
        return
    end
    if teil.art == "symbol" then
        -- Das Symbol des Zaubers; ist nichts zu lesen, das feste Bild.
        local bild = KONTROLLE_BILD
        if d then bild = d.iconTexture end
        if not W.Gelingt(teil.region.SetTexture, teil.region, bild) then
            W.Gelingt(teil.region.SetTexture, teil.region, KONTROLLE_BILD)
        end
    end
    Zeigen(teil, d ~= nil)
end

-------------------------------------------------
-- 21. assistent, haupttank, hauptassistent (0.168.28)
--
-- Verlangt: "dann mach die kleinen Zeichen". Drei Zeichen nach dem
-- Muster des Anführers -- die Grafik steht fest, der Wahrheitswert
-- geht ungelesen in SetAlphaFromBoolean:
--
--   assistent        UnitIsGroupAssistant(unit)
--                    (UnitDocumentation.lua:2023-2037,
--                    SecretWhenUnitIdentityRestricted wie der
--                    Anführer). Der Anführer selbst ist KEIN
--                    Assistent -- beide Zeichen können denselben
--                    Platz haben.
--   haupttank        GetPartyAssignment("MAINTANK", unit)
--   hauptassistent   GetPartyAssignment("MAINASSIST", unit)
--                    in KEINER Dokudatei, aber von Blizzard gerufen
--                    (SecureGroupHeaders.lua:306-308,
--                    UnitPopupSharedButtonMixins.lua:1997). Die
--                    Zuweisung gibt es nur im Schlachtzug.
--
-- Die Bilder sind die des Schlachtzugsfensters
-- (Blizzard_RaidUI.lua:384, :391, :393).
--
-- NICHT IM CLIENT GEMESSEN -- vor allem nicht, ob GetPartyAssignment
-- in Instanzen einen Geheimwert gibt. Gibt es einen, trägt ihn
-- SetAlphaFromBoolean; fehlt die Funktion, bleibt das Zeichen aus.
-------------------------------------------------
local ZEICHEN = {
    ["assistent"] = {datei = "Interface\\GroupFrame\\UI-Group-AssistantIcon",
        frage = function(charakter)
            return W.Ruf(_G.UnitIsGroupAssistant, charakter)
        end},
    ["haupttank"] = {datei = "Interface\\GroupFrame\\UI-Group-MainTankIcon",
        frage = function(charakter)
            return W.Ruf(_G.GetPartyAssignment, "MAINTANK", charakter)
        end},
    ["hauptassistent"] = {datei = "Interface\\GroupFrame\\UI-Group-MainAssistIcon",
        frage = function(charakter)
            return W.Ruf(_G.GetPartyAssignment, "MAINASSIST", charakter)
        end},
}
M.ZEICHEN = ZEICHEN

local function ZeichenFueller(name)
    local z = ZEICHEN[name]
    return function(teil, eintrag, charakter)
        local r, g, b, a = Farbe(eintrag)
        Faerben(teil, r, g, b, a)
        if charakter == nil then
            Loesen(teil)
            if teil.art == "symbol" then
                W.Gelingt(teil.region.SetTexture, teil.region, z.datei)
            end
            return
        end
        if teil.art == "symbol" then
            -- Ein eigener Pfad des Nutzers geht vor (I.Stellen hat ihn
            -- dann schon gesetzt) -- wie beim Anführer.
            local pfad = eintrag.wert
            if type(pfad) ~= "string" or pfad == "" then
                W.Gelingt(teil.region.SetTexture, teil.region, z.datei)
            end
        end
        local wert = z.frage(charakter)
        -- NIL IST KEIN NEIN, das man hineinreichen dürfte: der
        -- Wahrheitswert von SetAlphaFromBoolean ist nicht Nilable.
        -- (GetPartyAssignment gibt ausserhalb des Schlachtzugs nichts.)
        -- type() und nicht "== nil": ein Vergleich mit einem
        -- Geheimwert wirft, type() darf ihn ansehen.
        if type(wert) == "nil" then wert = false end
        AlphaAus(teil, wert)
    end
end

-------------------------------------------------
-- 20. privat, privat2 -- private Auren (0.168.27)
--
-- Verlangt: "dann die privaten Auren jetzt". Private Auren sind die
-- Schwächungszauber, die ein Addon nicht lesen darf (Bossmechaniken).
-- Blizzard zeichnet sie selbst -- das Addon gibt nur den Platz her:
--   C_UnitAuras.AddPrivateAuraAnchor(args) -> anchorID oder nil
--       (UnitAuraDocumentation.lua:40-53; die Felder von args in
--       UnitConstantsDocumentation.lua:6-21 und :32-41)
--   C_UnitAuras.RemovePrivateAuraAnchor(anchorID)   (ebd.:541-549)
-- So macht es Blizzards eigener Gruppenrahmen
-- (CompactUnitFrame.lua, CompactUnitIndividualPrivateAuraAnchorMixin:
-- AddPrivateAuraAnchor): parent ist ein Frame, das Symbol hängt mit
-- iconAnchor daran, auraIndex zählt die privaten Auren der Einheit
-- durch. Darum ZWEI Quellen: "privat" ist die erste, "privat2" die
-- zweite -- ein eigenes Feld im Designer braucht es dafür nicht.
--
-- DER ANKER HAENGT AM TOKEN, NICHT AM KNOPF. Wechselt die Einheit des
-- Knopfes, muss der alte Anker weg und ein neuer her; bleibt sie
-- gleich, wird NICHT neu angelegt (wie Blizzard: SetPrivateAuraAnchorUnit
-- kehrt bei gleicher Einheit um). Auch die Größe gehört zum Anker --
-- ändert sie sich im Designer, wird neu angelegt.
--
-- DIE REGION SELBST TRAEGT KEIN BILD (Alpha 0); sie gibt nur Lage und
-- Größe. Parent des Ankers ist ein eigener Frame über ihr: der
-- Indikator ist eine Textur, verlangt ist ein Frame.
--
-- KEINE EREIGNISSE: das Spiel füllt und leert den Platz selbst.
--
-- NICHT IM CLIENT GEMESSEN. Und nachgelesen, nicht gemessen: der
-- Aurenbehälter, mit dem Sana Buffs und Debuffs zeigt, bekommt die
-- privaten Auren als zweite Quelle ohnehin
-- (Blizzard_ManagedAuraContainer.lua:138-140 und :159-167, auf beiden
-- Clients gleich). Ein Debuff-Indikator OHNE Kennungsliste kann sie
-- also schon zeigen -- dann stünde dieselbe Aura zweimal da.
-------------------------------------------------
local PRIVAT_BILD = "Interface\\Icons\\INV_Misc_QuestionMark"
M.privat = {angelegt = 0, entfernt = 0, abgelehnt = 0}

local function PrivatAb(teil)
    local id = teil.sanaPrivatAnker
    teil.sanaPrivatAnker, teil.sanaPrivatSchluessel = nil, nil
    if id == nil then return end
    local ua = _G.C_UnitAuras
    if type(ua) == "table" then
        W.Gelingt(ua.RemovePrivateAuraAnchor, id)
        M.privat.entfernt = M.privat.entfernt + 1
    end
end

local function PrivatLoesen(teil)
    PrivatAb(teil)
    Loesen(teil)
end

-- Der Frame, an dem der Anker hängt. Ein fehlgeschlagener Bau wird
-- gemerkt -- wie beim Zzz von "erholt".
local function PrivatHalter(teil)
    if teil.sanaPrivatHalter then return teil.sanaPrivatHalter end
    if teil.sanaPrivatKein then return nil end
    local region = teil.region
    local eltern = W.Ruf(region.GetParent, region)
    local h = type(eltern) == "table" and W.Ruf(_G.CreateFrame, "Frame", nil, eltern) or nil
    if type(h) ~= "table" then
        teil.sanaPrivatKein = true
        return nil
    end
    W.Gelingt(h.SetAllPoints, h, region)
    teil.sanaPrivatHalter = h
    return h
end

local function PrivatFueller(nummer)
    return function(teil, eintrag, charakter)
        if teil.art ~= "symbol" then return end
        if charakter == nil then
            -- Die Vorschau des Designers: ein festes Bild, kein Anker.
            PrivatAb(teil)
            Loesen(teil)
            W.Gelingt(teil.region.SetTexture, teil.region, PRIVAT_BILD)
            return
        end
        W.Gelingt(teil.region.SetAlpha, teil.region, 0)
        local breite = W.Zahl(eintrag.breite) or 22
        local hoehe = W.Zahl(eintrag.hoehe) or 22
        if breite < 1 then breite = 22 end
        if hoehe < 1 then hoehe = 22 end
        local schluessel = charakter .. "#" .. nummer .. "#" .. breite .. "#" .. hoehe
        if teil.sanaPrivatAnker ~= nil and teil.sanaPrivatSchluessel == schluessel then
            return
        end
        PrivatAb(teil)
        local ua = _G.C_UnitAuras
        if type(ua) ~= "table" or type(ua.AddPrivateAuraAnchor) ~= "function" then return end
        local halter = PrivatHalter(teil)
        if not halter then return end
        local id = W.Zahl(W.Ruf(ua.AddPrivateAuraAnchor, {
            unitToken = charakter,
            auraIndex = nummer,
            parent = halter,
            showCooldownFrame = true,
            showCooldownEdge = false,
            showCountdownNumbers = false,
            showDispelIcon = false,
            isContainer = false,
            iconInfo = {
                iconAnchor = {point = "CENTER", relativeTo = halter,
                    relativePoint = "CENTER", offsetX = 0, offsetY = 0},
                iconWidth = breite,
                iconHeight = hoehe,
            },
        }))
        if id == nil then
            M.privat.abgelehnt = M.privat.abgelehnt + 1
            return
        end
        teil.sanaPrivatAnker, teil.sanaPrivatSchluessel = id, schluessel
        M.privat.angelegt = M.privat.angelegt + 1
    end
end

-------------------------------------------------
-- 22. totem1..4, spricht, ehre, kampfzahl (0.168.32)
--
-- Verlangt: "dann bitte jetzt die Indikatoren komplettieren". Was
-- Blizzards Unitframes noch zeigen und Sana nicht hatte.
--
-- EINE TABELLE STATT VIELER LOKALER: die Datei steht nahe an Luas
-- Grenze von 200.
-------------------------------------------------
local Rest = {}
M.rest = Rest

-- TOTEMS. GetTotemInfo(slot) -> haveTotem, totemName, startTime,
-- duration, icon, ... (TotemDocumentation.lua:59-80; MayReturnNothing
-- und SecretWhenTotemSlotSecret). Blizzards eigene Leiste liest genau
-- so (TotemFrame.lua:29-31) und hängt am Spielerfenster -- wer das
-- ausblendet, hat sie nicht mehr. Vier Plätze (MAX_TOTEMS), darum
-- vier Quellen wie bei den privaten Auren.
--
-- NUR AM EIGENEN CHARAKTER: Totems gibt es für niemanden sonst zu
-- lesen. Das Bild und der Wahrheitswert gehen ungelesen durch
-- (SetTexture, SetAlphaFromBoolean). OHNE RESTZEIT -- die Zahl wäre im
-- Kampf geheim, und eine Abklinguhr aus einem DurationObject darf nur
-- Blizzards eigener Code stellen.
Rest.TOTEM_BILD = "Interface\\Icons\\Spell_Nature_StoneSkinTotem"
function Rest.TotemFueller(platz)
    return function(teil, eintrag, charakter)
        if teil.art ~= "symbol" then return end
        if charakter == nil then
            Loesen(teil)
            W.Gelingt(teil.region.SetTexture, teil.region, Rest.TOTEM_BILD)
            return
        end
        if not W.Bool(W.Ruf(_G.UnitIsUnit, charakter, "player"), false)
            or type(_G.GetTotemInfo) ~= "function" then
            Zeigen(teil, false)
            return
        end
        -- pcall und nicht W.Ruf: das Bild ist die FUENFTE Rückgabe.
        local ok, hat, _, _, _, bild = pcall(_G.GetTotemInfo, platz)
        if not ok or type(hat) == "nil" then
            Zeigen(teil, false)
            return
        end
        if type(bild) ~= "nil" then
            W.Gelingt(teil.region.SetTexture, teil.region, bild)
        end
        AlphaAus(teil, hat)
    end
end

-- WER SPRICHT. Das Ereignis nennt Mitglied und Kanal, keine Einheit:
--   VOICE_CHAT_CHANNEL_MEMBER_SPEAKING_STATE_CHANGED(memberID,
--       channelID, isSpeaking)   (VoiceChatDocumentation.lua:1047-1055)
--   C_VoiceChat.GetMemberGUID(memberID, channelID)   (ebd.:261-275)
-- Blizzard hängt seine Anzeige ebenfalls über die GUID an das
-- Gruppenfenster (PartyMemberFrame.lua:347-349). Gemerkt wird je GUID;
-- beide Werte tragen SecretInChatMessagingLockdown -- was nicht lesbar
-- ist, wird nicht gemerkt, und die Anzeige bleibt aus.
Rest.SPRICHT_ATLAS = "voicechat-icon-speaker"
Rest.spricht = {}           -- GUID -> true
Rest.sprichtTeile = {}      -- teil -> {eintrag, charakter}
function Rest.SprichtFuellen(teil, eintrag, charakter)
    local r, g, b, a = Farbe(eintrag)
    Faerben(teil, r, g, b, a)
    local eigen = type(eintrag.wert) == "string" and eintrag.wert ~= ""
    if teil.art == "symbol" and (charakter == nil or not eigen) then
        W.Gelingt(teil.region.SetAtlas, teil.region, Rest.SPRICHT_ATLAS)
    end
    if charakter == nil then
        Rest.sprichtTeile[teil] = nil
        Loesen(teil)
        return
    end
    Rest.sprichtTeile[teil] = {eintrag, charakter}
    local wer = W.Ruf(_G.UnitGUID, charakter)
    Zeigen(teil, W.Lesbar(wer) and type(wer) == "string" and Rest.spricht[wer] == true)
end
function Rest.SprichtLoesen(teil)
    Rest.sprichtTeile[teil] = nil
    Loesen(teil)
end
function Rest.SprichtEreignis(mitglied, kanal, an)
    local vc = _G.C_VoiceChat
    -- KEIN "a and b or c": das wäre ein Wahrheitstest auf einer GUID,
    -- die geheim sein darf.
    local wer = nil
    if type(vc) == "table" then wer = W.Ruf(vc.GetMemberGUID, mitglied, kanal) end
    if not W.Lesbar(wer) or type(wer) ~= "string" or wer == "" then return false end
    Rest.spricht[wer] = W.Bool(an, false) or nil
    for teil, d in pairs(Rest.sprichtTeile) do
        Rest.SprichtFuellen(teil, d[1], d[2])
    end
    return true
end

-- DIE EHRENSTUFE. UnitHonorLevel(unit) -> number
-- (UnitDocumentation.lua, SecretWhenUnitIdentityRestricted). Als Text;
-- die Zahl geht ungelesen in SetFormattedText. Ist sie lesbar und 0,
-- steht nichts da.
function Rest.EhreFuellen(teil, eintrag, charakter)
    if teil.art ~= "text" then return end
    if charakter == nil then
        Loesen(teil)
        W.Gelingt(teil.region.SetFormattedText, teil.region, "%s", "12")
        return
    end
    local stufe = W.Ruf(_G.UnitHonorLevel, charakter)
    if type(stufe) == "nil" or (W.Lesbar(stufe) and (type(stufe) ~= "number" or stufe <= 0)) then
        W.Gelingt(teil.region.SetFormattedText, teil.region, "%s", "")
        return
    end
    W.Gelingt(teil.region.SetFormattedText, teil.region, "%d", stufe)
end

-- KAMPFZAHLEN: was die Einheit gerade trifft, kurz eingeblendet --
-- Blizzards Zahlen am Porträt (CombatFeedback.lua:24-95).
--   UNIT_COMBAT(unitTarget, event, flagText, amount, schoolMask)
--       (UnitDocumentation.lua:4153-4165)
-- Farben und Wörter wie dort: Schaden weiss, nichtkörperlich gelb,
-- Heilung grün, Energie blau; "Verfehlt", "Ausgewichen" ... aus
-- Blizzards Tabelle CombatFeedbackText. Die Schriftgröße bleibt die
-- des Indikators (Blizzard vergrössert bei kritischen Treffern).
--
-- AUSGEBLENDET WIRD MIT EINER ANIMATION, nicht mit einer Uhr: stehen,
-- dann verblassen (COMBATFEEDBACK_HOLDTIME 0.7, FADEOUTTIME 0.3).
-- Ohne Animationsgruppe wird nichts gezeigt -- eine Zahl, die stehen
-- bleibt, wäre falsch.
Rest.kampfTeile = {}        -- teil -> charakter
Rest.KAMPF_STEHT, Rest.KAMPF_BLASST = 0.9, 0.3
function Rest.KampfGruppe(teil)
    if teil.sanaKampfAnim ~= nil then return teil.sanaKampfAnim or nil end
    teil.sanaKampfAnim = false
    local region = teil.region
    local g = W.Ruf(region.CreateAnimationGroup, region)
    if type(g) ~= "table" then return nil end
    local al = W.Ruf(g.CreateAnimation, g, "Alpha")
    if type(al) ~= "table" then return nil end
    W.Gelingt(al.SetFromAlpha, al, 1)
    W.Gelingt(al.SetToAlpha, al, 0)
    W.Gelingt(al.SetStartDelay, al, Rest.KAMPF_STEHT)
    W.Gelingt(al.SetDuration, al, Rest.KAMPF_BLASST)
    W.Gelingt(g.SetToFinalAlpha, g, true)
    teil.sanaKampfAnim = g
    return g
end
function Rest.KampfFuellen(teil, eintrag, charakter)
    if teil.art ~= "text" then return end
    if charakter == nil then
        Rest.kampfTeile[teil] = nil
        Loesen(teil)
        W.Gelingt(teil.region.SetFormattedText, teil.region, "%s", "1234")
        return
    end
    Rest.kampfTeile[teil] = charakter
    -- Eine laufende Einblendung bleibt stehen; sonst ist der Text aus.
    local g = teil.sanaKampfAnim
    if not (type(g) == "table" and W.Bool(W.Ruf(g.IsPlaying, g), false)) then
        Zeigen(teil, false)
    end
end
function Rest.KampfLoesen(teil)
    Rest.kampfTeile[teil] = nil
    local g = teil.sanaKampfAnim
    if type(g) == "table" then W.Gelingt(g.Stop, g) end
    Loesen(teil)
end
function Rest.KampfZeigen(teil, art, merkmal, betrag, schule)
    local g = Rest.KampfGruppe(teil)
    if not g then return false end
    local region = teil.region
    local worte = type(_G.CombatFeedbackText) == "table" and _G.CombatFeedbackText or {}
    local r, gr, b = 1, 1, 1
    local wort, zahl = nil, false
    local nichts = W.Lesbar(betrag) and betrag == 0
    if art == "WOUND" then
        if not nichts then
            zahl = true
            local koerperlich = _G.Enum and _G.Enum.Damageclass
                and _G.Enum.Damageclass.MaskPhysical or 1
            if W.Lesbar(schule) and schule ~= koerperlich then r, gr, b = 1, 1, 0 end
        elseif merkmal == "ABSORB" or merkmal == "BLOCK" or merkmal == "RESIST" then
            wort = worte[merkmal] or merkmal
        else
            wort = worte["MISS"] or "MISS"
        end
    elseif art == "HEAL" then
        zahl, r, gr, b = true, 0, 1, 0
    elseif art == "ENERGIZE" then
        zahl, r, gr, b = true, 0.41, 0.8, 0.94
    else
        wort = worte[art] or (type(art) == "string" and art or "")
    end
    if zahl then
        W.Gelingt(region.SetFormattedText, region, "%d", betrag)
    else
        W.Gelingt(region.SetFormattedText, region, "%s", wort)
    end
    W.Gelingt(region.SetTextColor, region, r, gr, b)
    W.Gelingt(g.Stop, g)
    W.Gelingt(region.SetAlpha, region, 1)
    W.Gelingt(g.Play, g)
    return true
end
function Rest.KampfEreignis(einheit, art, merkmal, betrag, schule)
    if type(einheit) ~= "string" then return 0 end
    local n = 0
    for teil, charakter in pairs(Rest.kampfTeile) do
        if charakter == einheit and Rest.KampfZeigen(teil, art, merkmal, betrag, schule) then
            n = n + 1
        end
    end
    return n
end

-- DER HORCHER für die zwei Ereignisse, die ihre Nutzlast brauchen
-- (die Quellen selbst bekommen beim Füllen keine).
Rest.horcher = W.Ruf(_G.CreateFrame, "Frame")
if type(Rest.horcher) == "table" then
    W.Gelingt(Rest.horcher.RegisterEvent, Rest.horcher, "UNIT_COMBAT")
    W.Gelingt(Rest.horcher.RegisterEvent, Rest.horcher,
        "VOICE_CHAT_CHANNEL_MEMBER_SPEAKING_STATE_CHANGED")
    W.Gelingt(Rest.horcher.SetScript, Rest.horcher, "OnEvent", function(_, ereignis, ...)
        if ereignis == "UNIT_COMBAT" then
            Rest.KampfEreignis(...)
        else
            Rest.SprichtEreignis(...)
        end
    end)
end

-- Wer mehr räumt als das Alpha.
Rest.LOESEN = {
    ["erholt"] = ErholtLoesen, ["status"] = StatusLoesen,
    ["privat"] = PrivatLoesen, ["privat2"] = PrivatLoesen,
    ["spricht"] = Rest.SprichtLoesen, ["kampfzahl"] = Rest.KampfLoesen,
}

local FUELLEN = {
    ["status"]     = StatusFuellen,
    ["rolle"]      = RolleFuellen,
    ["anfuehrer"]  = AnfuehrerFuellen,
    ["kampf"]      = KampfFuellen,
    ["bereit"]     = BereitFuellen,
    ["marker"]     = MarkerFuellen,
    ["stufe"]      = StufeFuellen,
    ["einstufung"] = EinstufungFuellen,
    ["zielzahl"]   = ZielzahlFuellen,
    ["erholt"]     = ErholtFuellen,
    ["meinziel"]   = MeinZielFuellen,
    ["uebernommen"] = UebernommenFuellen,
    ["phase"]      = PhaseFuellen,
    ["belebung"]   = BelebungFuellen,
    ["beschwoerung"] = BeschwoerungFuellen,
    ["pvp"]        = PvPFuellen,
    ["gruppennummer"] = GruppennummerFuellen,
    ["besitzer"]     = BesitzerFuellen,
    ["namebesitzer"] = NameBesitzerFuellen,
    ["kontrolle"]    = KontrolleFuellen,
    ["privat"]       = PrivatFueller(1),
    ["privat2"]      = PrivatFueller(2),
    ["assistent"]      = ZeichenFueller("assistent"),
    ["haupttank"]      = ZeichenFueller("haupttank"),
    ["hauptassistent"] = ZeichenFueller("hauptassistent"),
    ["totem1"]    = Rest.TotemFueller(1),
    ["totem2"]    = Rest.TotemFueller(2),
    ["totem3"]    = Rest.TotemFueller(3),
    ["totem4"]    = Rest.TotemFueller(4),
    ["spricht"]   = Rest.SprichtFuellen,
    ["ehre"]      = Rest.EhreFuellen,
    ["kampfzahl"] = Rest.KampfFuellen,
}
M.FUELLEN = FUELLEN

-- Die Reihenfolge, in der die Quellen im Designer erscheinen. Eine
-- eigene Liste und nicht pairs(FUELLEN): pairs ist ungeordnet, und
-- eine Auswahlliste, deren Reihenfolge sich bei jedem Start ändert,
-- ist keine.
local ORDNUNG = {"status", "rolle", "anfuehrer", "kampf", "bereit",
                 "marker", "stufe", "einstufung", "zielzahl", "erholt",
                 "meinziel", "uebernommen", "phase", "belebung",
                 "beschwoerung", "pvp",
                 "gruppennummer", "besitzer", "namebesitzer",
                 "kontrolle", "privat", "privat2",
                 "assistent", "haupttank", "hauptassistent",
                 "totem1", "totem2", "totem3", "totem4",
                 "spricht", "ehre", "kampfzahl"}
M.ORDNUNG = ORDNUNG

-- Welche Ereignisse dieser Client kennt. Fragen, nicht aus der Version
-- schließen -- derselbe Weg wie in Module/Aggro.lua.
local function GueltigeEreignisse(name)
    local liste = {}
    local kann = S.kern.kann
    for _, ereignis in ipairs(EREIGNISSE[name] or {}) do
        local gilt = true
        if type(kann) == "table" and type(kann.EreignisGilt) == "function" then
            gilt = W.Bool(W.Ruf(kann.EreignisGilt, ereignis), false)
        end
        if gilt then liste[#liste + 1] = ereignis end
    end
    return liste
end
M.GueltigeEreignisse = GueltigeEreignisse

local angemeldet = {}
M.angemeldet = angemeldet

-- Fehlt QuelleAnmelden (eine ältere Fassung von
-- Rahmen/Indikator.lua), läuft diese Datei still durch -- wie
-- Module/Aggro.lua. Kein Fehler: dann gibt es die Quellen eben nicht.
local function Anmelden()
    local I = S.rahmen.indikator
    if type(I) ~= "table" or type(I.QuelleAnmelden) ~= "function" then
        return 0
    end
    local n = 0
    for _, name in ipairs(ORDNUNG) do
        if not angemeldet[name] then
            local beschreibung = {
                beispiel = BEISPIEL[name],
                fuellen = FUELLEN[name],
                ereignisse = GueltigeEreignisse(name),
                arten = ARTEN[name],
                -- "erholt" räumt mehr als das Alpha: sein Zzz ist ein
                -- eigenes Bild neben der Region (die Vorratsfalle).
                loesen = Rest.LOESEN[name] or Loesen,
            }
            -- NUR zielzahl führt eine Karte, also trägt nur sie den
            -- Haken. Ein Haken an jeder Quelle wäre neun Aufrufe je
            -- Ereignis für acht, die nichts zu tun haben.
            if name == "zielzahl" then
                beschreibung.vorher = KarteVeralten
                -- ALLE KNOEPFE, nicht nur der des Ereignisses:
                -- UNIT_TARGET trägt den Token dessen, der SEIN Ziel
                -- gewechselt hat -- geändert hat sich aber die Zahl
                -- an dem, der angezielt wird, und der steht in der
                -- Nutzlast nicht.
                beschreibung.alle = true
            end
            -- "meinziel" braucht den Haken NICHT: PLAYER_TARGET_CHANGED
            -- trägt keinen Token, und ein Ereignis ohne Token geht
            -- ohnehin an jeden Knopf (wie PORTRAITS_UPDATED). Eine
            -- Gegenprobe auf den Haken schlug nicht an -- darum steht
            -- er nicht da.
            if W.Gelingt(I.QuelleAnmelden, name, beschreibung) then
                angemeldet[name] = true
                n = n + 1
            end
        end
    end
    return n
end
M.Anmelden = Anmelden

Anmelden()

-- Noch einmal zu PLAYER_LOGIN: dann steht die Ladereihenfolge fest
-- und Kern/Vorlage.lua hat seine Listen. Ein zweiter Aufruf kostet
-- nichts -- angemeldet[name] hält ihn ab.
--
-- KEIN VORGABE-INDIKATOR. Module/Aggro.lua legt einen, und zwar aus
-- einem Grund, der hier NICHT gilt: der Aggroring war die eine
-- Anzeige, ohne die ein Heilerrahmen unbrauchbar ist. Neun neue
-- Indikatoren in jede Vorlage zu legen, hiesse "nach dem Laden
-- ändert sich sichtbar etwas" -- genau die Bedingung, unter der jede
-- Wanderung in diesem Addon steht. Der Katalog im Designer ist der
-- Weg, sie zu bekommen.
local lauscher = CreateFrame("Frame")
lauscher:RegisterEvent("PLAYER_LOGIN")
lauscher:SetScript("OnEvent", function() Anmelden() end)

-------------------------------------------------
-- Bericht: /sana zustand
--
-- Der Zweck ist, die Lage auf DIESEM Client zu messen statt der Doku
-- zu glauben -- wie bei /sana aggro.
-------------------------------------------------
local function Da(wert)
    return type(wert) == "function" and "ja" or "FEHLT"
end

function M.Bericht()
    local z = {}
    local I = S.rahmen.indikator
    local fehlt = {}
    for _, name in ipairs(ORDNUNG) do
        if not angemeldet[name] then fehlt[#fehlt + 1] = name end
    end
    z[#z + 1] = "angemeldet: " .. (#ORDNUNG - #fehlt) .. " von " .. #ORDNUNG
        .. (#fehlt > 0 and (" -- fehlt: " .. table.concat(fehlt, ", ")) or "")

    for _, name in ipairs(ORDNUNG) do
        local e = GueltigeEreignisse(name)
        local arten = {}
        for art in pairs(ARTEN[name] or {}) do arten[#arten + 1] = art end
        table.sort(arten)
        z[#z + 1] = string.format("  %-11s %s | Arten: %s", name,
            (#e > 0 and table.concat(e, ", ") or "keine gültigen Ereignisse"),
            table.concat(arten, "/"))
    end

    z[#z + 1] = "UnitIsConnected: " .. Da(_G.UnitIsConnected)
        .. " | UnitIsGhost: " .. Da(_G.UnitIsGhost)
        .. " | UnitIsDeadOrGhost: " .. Da(_G.UnitIsDeadOrGhost)
    local cs = _G.C_IncomingSummon
    z[#z + 1] = "UnitHasIncomingResurrection: "
        .. Da(_G.UnitHasIncomingResurrection)
        .. " | IncomingSummonStatus: "
        .. Da(type(cs) == "table" and cs.IncomingSummonStatus or nil)
        .. " | UnitInOtherParty: " .. Da(_G.UnitInOtherParty)
        .. " | UnitIsAFK: " .. Da(_G.UnitIsAFK)
    local ca = _G.C_UnitAuras
    z[#z + 1] = "Trinken: GetAuraDataBySpellName "
        .. Da(type(ca) == "table" and ca.GetAuraDataBySpellName or nil)
        .. " | Namen: " .. table.concat(Trinknamen(), ", ")
        .. " (" .. #Trinknamen() .. " von " .. #TRINK_KENNUNGEN .. ")"
    local u = _G.UnitFrameUtil
    z[#z + 1] = "IsResting: " .. Da(_G.IsResting)
        .. " | erholt (player): " .. (Erholt("player") and "ja" or "nein")
    z[#z + 1] = "UnitFrameUtil.GetUnitRoleIconDisplayInfo: "
        .. Da(type(u) == "table" and u.GetUnitRoleIconDisplayInfo or nil)
        .. " | UnitGroupRolesAssigned: " .. Da(_G.UnitGroupRolesAssigned)
    z[#z + 1] = "UnitIsGroupLeader: " .. Da(_G.UnitIsGroupLeader)
        .. " | GetReadyCheckStatus: " .. Da(_G.GetReadyCheckStatus)
        .. " (nicht dokumentiert)"
    z[#z + 1] = "GetRaidTargetIndex: " .. Da(_G.GetRaidTargetIndex)
        .. " | Streifengrafik: " .. MARKER_DATEI
        .. " (" .. MARKER_ZEILEN .. "x" .. MARKER_SPALTEN .. ")"
    z[#z + 1] = "UnitGUID: " .. Da(_G.UnitGUID)
        .. " | Identitaet geheim (player): "
        .. (IdentitaetGeheim("player") and "ja" or "nein")

    KarteVeralten()
    local gilt = KarteBauen()
    local summe = 0
    for _, n in pairs(karte) do summe = summe + n end
    z[#z + 1] = "Zielkarte: " .. (gilt and "lesbar" or "NICHT lesbar")
        .. ", " .. summe .. " Ziele bei Gruppengröße "
        .. Gruppengroesse()

    if type(I) == "table" and type(I.QUELLEN) == "table" then
        z[#z + 1] = "I.QUELLEN: " .. #I.QUELLEN .. " Quellen"
    end
    return z
end
