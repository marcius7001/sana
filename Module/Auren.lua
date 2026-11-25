--[[
Auren.

Dies ist das erste Modul, das NICHTS selbst liest. Seit Patch 12.1 werfen
die Auren-Abfragen im Kampf einen Lua-Fehler, statt nur geheime Werte zu
liefern: C_UnitAura und C_TooltipInfo tragen das Prädikat
RequiresUnitAuraAccess mit FailureMode "Error". GetUnitAuras liefert
einen geheimen Vektor -- nicht zählbar, nicht durchlaufbar. "Geheim"
heißt Kampf, Begegnung, Mythisch+, PvP-Match.

Es gibt also keinen Weg, Auren selbst zu lesen und selbst anzuzeigen.
Blizzards Ersatz ist der AuraContainer: er sucht, filtert und frischt
selbst auf, und wir liefern nur die Regionen, in die er zeichnet. Das
ist der Grund, warum hier kein UNIT_AURA-Lauscher steht -- der Behälter
meldet sich selbst dafür an, je Charakter und nur solange er sichtbar ist
und Gruppen oder Plätze hat.

================================================================
WAS SICH IN 0.20.0 GEAENDERT HAT, UND WARUM
================================================================
Bis 0.19.0 gab es EINEN Behälter je Knopf, darin drei Teile (Gruppe
"eigene", Gruppe "schwaechung", Platz "entfernbar"), und die
Einstellungen standen in SanaDB["rahmen"][<rahmen>]["auren"] -- eine
Position für alle drei.

Verlangt war: "die Auren gehören doch eigentlich auch in den
Indikatorkatalog, ich möchte Buffs, debuffs ebenfalls mit der Maus
positionieren, dispell konfiguration gehört auch dorthin".

DREI FREI POSITIONIERBARE ANZEIGEN HEISSEN DREI BEHAELTER JE KNOPF.
Alle Gruppen EINES Behälters teilen seine Position -- er bemisst sich
selbst nach seinem Inhalt, und SetSize darauf wirft. Es gibt also keinen
Weg, zwei Gruppen desselben Behälters an zwei Stellen zu legen. Darum je
Aurenindikator ein eigener Behälter mit GENAU EINEM Teil darin:

    Quelle "aurenBuffs"       Gruppe "buffs"       HELPFUL(|PLAYER)
    Quelle "aurenDebuffs"     Gruppe "debuffs"     HARMFUL
    Quelle "aurenEntfernbar"  Platz  "entfernbar"  HARMFUL|RAID_PLAYER_DISPELLABLE

Die Einstellungen stehen damit da, wo der Nutzer sie legt: in der
Vorlage, als gewöhnliche Indikatoreinträge (Kern/Vorlage.lua, Art
"auren"). Der Abschnitt "auren" in SanaDB ist weggefallen -- es gab
nichts mehr, was darin stünde, und ein Abschnitt, den niemand liest,
ist die zweite Wahrheit aus Regel 11.

EIN BEHAELTER LAESST SICH NICHT LOESCHEN, und ein Teil lässt sich nicht
entfernen -- der Behälter kennt nur "abschalten". Darum sind die
Behälter nach KENNUNG gemerkt: verschwindet ein Indikator, wird sein
Behälter abgeschaltet und vergessen; kommt einer mit derselben Kennung
aber anderer Sorte, entsteht ein neuer. Der alte bleibt als leerer,
abgeschalteter Rahmen liegen (mehr geht nicht) und wird im Bericht
gezählt.

================================================================
WARUM "SCHWAECHUNGSZAUBER NACH ZAUBERKENNUNG" NICHT GEHT
================================================================
Hier nicht nochmal versuchen. Der Behälter kennt
candidateFilters.includeSpellIDs / excludeSpellIDs, aber er lässt sie
JE AURA zu oder nicht. AuraContainerUtil.CanApplyIdentityCandidateFilters
entscheidet in dieser Reihenfolge:

  GetSpellAuraSecrecy(id) == NeverSecret        -> erlaubt, überall
  isHelpful und Gruppenmitglied/spielergefuehrt -> erlaubt
  isHarmful und UnitCanAssist(player, charakter)  -> VERWEIGERT
  isHelpful und nicht UnitCanAssist(...)        -> verweigert
  sonst                                         -> erlaubt

Blizzards Begründung steht im Code: es soll nicht möglich sein, auf
einem Verbündeten nach einer bestimmten Kennung zu filtern, weil das
"extrem genaue Anzeigen wie 'Move now!'" erlauben würde.

Und die Falle: in DoesAuraPassCandidateFilters steht im sonst-Zweig
"elseif candidateFilters.includeSpellIDs ~= nil then return false"
(Blizzard_AuraContainerUtil.lua:106). Eine Gruppe mit includeSpellIDs
zeigt bei Schwächungszaubern auf Gruppenmitgliedern also GAR NICHTS --
nicht "ungefiltert alles". Die Prüfung hat keine Kampf-Wache, sie gilt
immer.

excludeSpellIDs ist der andere Fall, und das ist NACHGELESEN und nicht
geraten: ohne includeSpellIDs fällt der sonst-Zweig durch, die Aura
kommt also durch. Wirksam ist der Ausschluss nur für NeverSecret-Zauber
-- und genau dafür ist er gedacht, Blizzards Kommentar nennt
"Exhaustion/Sated" (Blizzard_AuraContainerUtil.lua:63-68).

DARAUS DIE REGEL, DIE DIESE DATEI EINHAELT:
  includeSpellIDs  NUR auf "aurenBuffs" (Feld "kennungen")
  excludeSpellIDs  NUR auf "aurenDebuffs" (Feld "ausKennungen")
Entschieden wird nach der QUELLE und nicht danach, ob das Feld belegt
ist: eine von Hand bearbeitete Datenbank darf keine leere Gruppe
erzeugen.

Der Ersatz für "welche Schwächung" ist nicht beschränkt:
includeDispelTypes ("Magic", "Curse", "Disease", "Poison", "Bleed",
"Enrage", "None") und, mit der Verarbeitungsrichtlinie ProcessAura,
candidateFilters.processedAuraType == Dispel. BEIDES ZUSAMMEN, und das
ist nachgelesen: in DoesAuraPassCandidateFilters sind das zwei
unabhängige UND-Bedingungen (processedAuraType bei :112,
includeDispelTypes bei :122). Bis 0.19.0 standen die Entfernarten nur
als Rückfall da, "weil eine zweite Karte daneben eine zweite Wahrheit
wäre" -- das war falsch gelesen: die Richtlinie sagt "ich kann es
wegnehmen", die Arten sagen "welche davon ich sehen will".
================================================================
]]
--
-- EIN WORT ZUR BENENNUNG. In dieser Datei heißt die lokale Variable
-- "rahmen" der AURENBEHAELTER (ein Rahmenobjekt) -- so stand es schon
-- vor 0.7.1. Der Rahmenschlüssel von Sana ("spieler", "gruppe", ...)
-- heißt darum überall knopf.rahmen oder, als Wert einer Funktion,
-- ebenfalls "rahmen" -- dort aber immer eine ZEICHENKETTE und immer
-- der erste Wert. Wer hier etwas ändert, sieht am Typ, welches
-- gemeint ist.
local _, S = ...
local K = S.rahmen.knopf
local I = S.rahmen.indikator
local P = S.kern.pixel
local Kampf = S.kern.kampf
local W = S.kern.werte

local M = {}
S.module.auren = M

-- Kern/Vorlage.lua lädt vor dieser Datei; gefragt wird trotzdem bei
-- Bedarf und nicht beim Laden -- dann läuft dieses Modul auch in einem
-- Trockenlauf, der nur einen Teil der Dateiliste lädt.
local function Vorlage()
    return S.kern.vorlage
end

-------------------------------------------------
-- Die drei Sorten
--
-- Je Quelle genau EIN Teil im Behälter. Die Schlüssel stehen hier fest
-- und werden nie neu gebaut: der Behälter kennt kein "entfernen".
-------------------------------------------------
local SORTE = {
    ["aurenBuffs"] = {
        gruppe = "buffs",
        name = "Buffs",
    },
    ["aurenDebuffs"] = {
        gruppe = "debuffs",
        name = "Debuffs",
    },
    ["aurenEntfernbar"] = {
        platz = "entfernbar",
        name = "Entfernbar",
    },
    -- DIE ZWEI DEFENSIVEN (0.88.0). Verlangt: "Defensiv-Cooldowns als
    -- eigene Aurengruppe -- große Schadensreduktionen getrennt von
    -- normalen Buffs". Der Client kennt dafür ZWEI Filterwörter
    -- (Blizzard_FrameXMLUtil/AuraUtil.lua:281 und :285), und ein
    -- Filtertext kann sie nicht mit "oder" verbinden -- also zwei
    -- Quellen:
    --   BIG_DEFENSIVE       "auras that are big defensives" -- die
    --                       eigenen großen Schadensreduktionen
    --   EXTERNAL_DEFENSIVE  "auras that are external defensives" --
    --                       was ein anderer auf einen wirkt
    -- WELCHE Zauber darunter fallen, entscheidet der Client, nicht
    -- Sana -- es gibt hier keine Liste und keinen Kennungsfilter.
    ["aurenDefensiv"] = {
        gruppe = "defensiv",
        name = "Defensiv",
    },
    ["aurenExtern"] = {
        gruppe = "extern",
        name = "Extern",
    },
    -- BOSS-DEBUFFS (0.145.0). Verlangt: Raid-Debuffs. EINE LISTE NACH
    -- KENNUNG GEHT NICHT -- siehe Kopfkommentar: auf einem Verbuendeten
    -- weist der Behaelter includeSpellIDs fuer Schwaechungszauber ab.
    -- Was geht, ist das Kennzeichen des Clients: candidateFilters
    -- .isBossAura (Blizzard_CustomAuraContainer.lua:132, geprueft in
    -- Blizzard_AuraContainerUtil.lua:133) -- dasselbe Feld, nach dem
    -- Blizzards eigene Schlachtzugsrahmen einen Boss-Debuff gross
    -- zeigen (AuraUtil.lua:355). WELCHE Zauber darunter fallen,
    -- entscheidet der Client; es gibt hier keine Liste zu pflegen.
    --
    -- NICHT isBossOrRoleAura: mit "false" verglichen wiese es jede
    -- gewoehnliche Aura ab, wenn die Rollenfelder nil sind
    -- ("(false or nil) ~= false", AuraUtil.lua:606) -- und genau so
    -- wird es unten am Debuff-Indikator gebraucht.
    ["aurenBoss"] = {
        gruppe = "boss",
        name = "Boss",
    },
}
M.SORTE = SORTE

-- Lückenlose Liste in Anzeigereihenfolge. Der Designer liest sie, damit
-- dort nicht ein zweites Mal steht, welche Quellen es gibt.
local QUELLEN = {"aurenBuffs", "aurenDebuffs", "aurenEntfernbar",
                 "aurenDefensiv", "aurenExtern", "aurenBoss"}
M.QUELLEN = QUELLEN

-- Die Schlüssel, unter denen die API Entfernarten kennt, plus "None"
-- für Auren ohne Art. "None" steht nur in der FARBKARTE und nie in
-- includeDispelTypes: eine Aura ohne Entfernart ist nichts, was ein
-- Heiler wegnehmen kann.
local DISPELSCHLUESSEL = {"Magic", "Curse", "Disease", "Poison", "Bleed",
    "Enrage", "None"}

-------------------------------------------------
-- Einträge lesen
--
-- Die Vorgaben stehen in Kern/Vorlage.NeuerEintrag -- hier nur
-- Rückfälle für den Fall, dass ein Eintrag aus einer älteren Datenbank
-- ein Feld nicht hat. Eine zweite Vorgabentabelle wäre Regel 11.
-------------------------------------------------
local function Zahl(wert, ersatz, min, max)
    local n = W.Zahl(wert)
    if not n then return ersatz end
    if min and n < min then return min end
    if max and n > max then return max end
    return n
end

local function Wahr(wert, ersatz)
    if wert == true then return true end
    if wert == false then return false end
    return ersatz
end

-- DIE VORGABE EINES FELDES, AUS V.NeuerEintrag -- und nicht hier als
-- Zahl abgeschrieben.
--
-- Der Grund ist gemessen: ein Eintrag, dem ein Feld FEHLT (eine von
-- Hand bearbeitete Datenbank, oder einer, der vor 0.20.0 angelegt und
-- jetzt auf "auren" umgestellt wurde), muss hier dasselbe ergeben wie
-- im Designer -- und der liest ebenfalls V.NeuerEintrag. Stuende hier
-- eine eigene Zahl, zeigte der Haken "Magie an", während diese Datei
-- "aus" rechnet. Das ist Regel 11 in ihrer unangenehmsten Form: die
-- Prüfung bleibt grün, weil beide Seiten eine Vorgabe haben.
--
-- ersatz greift nur, wenn Kern/Vorlage.lua gar nicht da ist -- dann
-- gibt es auch keine Indikatoren, und dieser Zweig ist nie erreicht.
local function Vorgabe(name, ersatz)
    local V = Vorlage()
    if type(V) ~= "table" or type(V.NeuerEintrag) ~= "function" then
        return ersatz
    end
    local e = W.Ruf(V.NeuerEintrag, "vorgabe")
    if type(e) ~= "table" or e[name] == nil then return ersatz end
    return e[name]
end

-- Die Aurenindikatoren einer Vorlage, in ihrer Reihenfolge. Nur
-- Einträge, deren Quelle eine der drei ist -- ein Eintrag der Art
-- "auren" mit Quelle "fest" ist ein halb umgestellter, und der
-- bekommt keinen Behälter.
local function Eintraege(rahmen)
    local V = Vorlage()
    if not V or type(V.Indikatoren) ~= "function" then return {} end
    local liste = W.Ruf(V.Indikatoren, rahmen)
    if type(liste) ~= "table" then return {} end
    local raus = {}
    for i = 1, #liste do
        local e = liste[i]
        if type(e) == "table" and e.art == "auren"
            and type(e.quelle) == "string" and SORTE[e.quelle]
            and type(e.kennung) == "string" and e.kennung ~= "" then
            raus[#raus + 1] = e
        end
    end
    return raus
end
M.Eintraege = Eintraege

local function Finden(rahmen, kennung)
    for _, e in ipairs(Eintraege(rahmen)) do
        if e.kennung == kennung then return e end
    end
    return nil
end

-------------------------------------------------
-- Zauberkennungen aus einem Textfeld
--
-- Getippt wird "774, 8936 139". Gelesen wird jede Zahlenfolge; alles
-- andere wird übergangen, denn eine Kennung gehört im Spiel geprüft
-- und nicht hier abgewiesen. Die Karte ist Kennung -> true, so wie der
-- Behälter sie erwartet.
--
-- LEER HEISST "NICHT FILTERN", und darum wird sie nur gesetzt, wenn
-- etwas darin steht: eine LEERE includeSpellIDs-Karte wiese alles ab.
-------------------------------------------------
local function Kennungen(text)
    if type(text) ~= "string" or text == "" then return nil, 0 end
    local karte, zahl = {}, 0
    for stueck in text:gmatch("%d+") do
        local n = tonumber(stueck)
        if n and n > 0 then
            if not karte[n] then zahl = zahl + 1 end
            karte[n] = true
        end
    end
    if zahl == 0 then return nil, 0 end
    return karte, zahl
end
M.Kennungen = Kennungen

-- Welche Entfernarten dieser Eintrag zeigen darf, als Karte für
-- includeDispelTypes. IMMER eine Tabelle, auch eine leere: "keine Art
-- angehakt" heißt "zeige nichts", und genau das tut eine leere Karte
-- (DoesAuraPassCandidateFilters fragt "not includeDispelTypes[name]").
-- Das ist der Unterschied zu den Zauberkennungen, wo leer "nicht
-- filtern" heißt -- dort ist die leere Karte ein Versehen, hier eine
-- Aussage.
local function Entfernarten(eintrag)
    local V = Vorlage()
    local liste = (V and type(V.ENTFERNARTEN) == "table") and V.ENTFERNARTEN or nil
    local karte, zahl = {}, 0
    if not liste then return karte, 0 end
    for _, paar in ipairs(liste) do
        if Wahr(eintrag[paar.feld], Vorgabe(paar.feld, false)) then
            karte[paar.art] = true
            zahl = zahl + 1
        end
    end
    return karte, zahl
end
M.Entfernarten = Entfernarten

-------------------------------------------------
-- Kann dieser Client Aurenbehälter?
--
-- Gefragt, nicht aus der Version geschlossen. Der Versuch kostet einen
-- Rahmen, der bestehen bleibt -- ein Rahmen lässt sich nicht
-- wegwerfen. Darum genau einmal.
-------------------------------------------------
local kann = nil
local probe = nil

local NOETIG = {
    "AddAuraGroup", "AddAuraSlot", "SetUnit",
    "SetAuraGroupEnabled", "SetAuraSlotEnabled",
    "SetAuraProcessingPolicy", "UpdateAllAuras",
}

local function Probieren()
    if type(AuraUtil) ~= "table" or type(AuraUtil.AuraFilters) ~= "table" then
        return false
    end
    if type(AuraContainerSortMethod) ~= "table" then return false end
    -- Die Aufzählungen für das Aussehen. Fehlt eine, würde
    -- initializeFrame mitten in Blizzards Code werfen -- lieber vorher
    -- nein sagen.
    if type(Enum) ~= "table"
        or type(Enum.CustomAuraButtonDispelTypeTextureStyle) ~= "table"
        or type(Enum.DurationTextBindingProperty) ~= "table" then
        return false
    end

    local ok, rahmen = pcall(CreateFrame, "AuraContainer", nil, UIParent,
        "CustomAuraContainerTemplate")
    if not ok or type(rahmen) ~= "table" then return false end

    for _, name in ipairs(NOETIG) do
        if type(rahmen[name]) ~= "function" then return false end
    end

    rahmen:Hide()
    probe = rahmen
    return true
end

function M.Kann()
    if kann == nil then
        -- Einen Behälter im Kampf anzulegen ist ein Lua-Fehler, auch
        -- den der Probe. Also noch nicht antworten; wer fragt, fragt
        -- nach dem Kampf wieder.
        if not Kampf.Frei() then return false end
        kann = Probieren() and true or false
    end
    return kann
end

-------------------------------------------------
-- Die Farbkurve für den Restzeittext
--
-- Eigene Logik auf der Restzeit ist nicht baubar: wir sehen die Zahl
-- nie. Die Kurve rechnet die Maschine, wir legen nur die Punkte.
-------------------------------------------------
local kurve = nil

local function Zeitkurve()
    if kurve ~= nil then return kurve end
    if type(C_CurveUtil) ~= "table"
        or type(C_CurveUtil.CreateColorCurve) ~= "function"
        or type(Enum) ~= "table" or type(Enum.LuaCurveType) ~= "table"
        or type(CreateColor) ~= "function" then
        kurve = false
        return false
    end

    -- JEDER SCHRITT DURCH W.Gelingt, UND DAS ERGEBNIS GEPRUEFT.
    -- CreateColorCurve ist MayReturnNothing: dass die Funktion DA ist,
    -- heißt nicht, dass sie etwas hergibt. Ohne den Riegel wirft das
    -- erste k:SetType auf einem nil -- und weil Zeitkurve() aus dem
    -- Aufbau eines Behälters gerufen wird, nimmt der Wurf den ganzen
    -- Behälter mit, nicht nur die Farbe der Restzeit.
    --
    -- SetType und AddPoint haben in der Doku keinen Returns-Block
    -- (LuaCurveObjectBaseAPIDocumentation.lua:38-50,
    -- LuaColorCurveObjectAPIDocumentation.lua:9-21), also W.Gelingt und
    -- nicht W.Ruf -- derselbe Fund, aus dem Module/Lebensbalken.lua
    -- seine Farbkurve so aufbaut.
    local k = W.Ruf(C_CurveUtil.CreateColorCurve)
    if type(k) ~= "table" and type(k) ~= "userdata" then
        kurve = false
        return false
    end
    if not W.Gelingt(k.SetType, k, Enum.LuaCurveType.Linear) then
        kurve = false
        return false
    end
    local punkte = {
        {0.0, CreateColor(1, 0.2, 0.2)},
        {3.0, CreateColor(1, 0.2, 0.2)},
        {6.0, CreateColor(1, 0.9, 0.3)},
        {12.0, CreateColor(1, 1, 1)},
    }
    for i = 1, #punkte do
        if not W.Gelingt(k.AddPoint, k, punkte[i][1], punkte[i][2]) then
            kurve = false
            return false
        end
    end
    kurve = k
    return k
end
-- Nach außen, damit der Riegel oben prüfbar ist: ohne das ist
-- "Zeitkurve gibt bei einer leeren Farbkurve false" nur am Behälter
-- zu sehen, und dort auch dann, wenn sie gar nicht gerufen wird.
M.Zeitkurve = Zeitkurve

-------------------------------------------------
-- Die Grafiken und Farben der Entfernarten
--
-- Module/Dispelbilder.lua ist eine EIGENE Datei und steht nicht in der
-- TOC dieses Stands -- sie kommt aus einer parallelen Arbeit. Gefragt
-- wird darum, ob sie da ist; ist sie es nicht, bleibt es bei Blizzards
-- eingebautem Rand (Stil "Border"). So läuft dieser Stand allein und
-- mit ihr.
-------------------------------------------------
local function Dispelmodul()
    local d = S.module and S.module.dispelbilder
    return (type(d) == "table") and d or nil
end

local function Dispelkarte(groesse)
    local d = Dispelmodul()
    if not d or type(d.Karte) ~= "function" then return nil end
    local k = W.Ruf(d.Karte, groesse)
    return (type(k) == "table") and k or nil
end

local function Dispelfarben()
    local d = Dispelmodul()
    if not d or type(d.Farben) ~= "function" then return nil end
    local f = W.Ruf(d.Farben)
    return (type(f) == "table") and f or nil
end

-- Die EIGENE Tonung aus dem Feld "farbe", als customDispelColorMap.
--
-- Je Entfernart dieselbe Farbe -- verschiedene Farben je Art liefert
-- das Dispelbilder-Modul, und zwei Quellen für dieselbe Karte wären
-- die zweite Wahrheit. Weiß ist der neutrale Wert: Blizzard setzt für
-- die Stile Border und CustomAsset selbst SetVertexColor(1,1,1,1).
--
-- customDispelColorMap verlangt ColorMixin-Objekte -- GetRGBA() wird
-- darauf gerufen (Blizzard_CustomAuraButton.lua:547). Ohne CreateColor
-- also gar keine Karte.
local function EigeneFarben(eintrag)
    if type(CreateColor) ~= "function" then return nil end
    local f = eintrag.farbe
    if type(f) ~= "table" then return nil end
    local r = Zahl(f[1], 1, 0, 1)
    local g = Zahl(f[2], 1, 0, 1)
    local b = Zahl(f[3], 1, 0, 1)
    local a = Zahl(f[4], 1, 0, 1)
    local karte = {}
    for _, schluessel in ipairs(DISPELSCHLUESSEL) do
        karte[schluessel] = CreateColor(r, g, b, a)
    end
    return karte
end

-------------------------------------------------
-- Das initializeFrame je Indikator
--
-- Hier und nur hier bestimmen wir das Aussehen. Blizzard legt den Knopf
-- an, ruft dies auf und schränkt ihn ERST DANACH ein -- was hier nicht
-- geschieht, geschieht nie.
--
-- Keine Skripte, keine Hooks, keine Ereignisanmeldungen auf diesen
-- Knöpfen: UntrustedScriptExecution, ScriptedInput, QueryFocus und
-- Verwandte sind verbotene Aspekte. IsShown() liefert hier Geheimwerte
-- -- wir können nicht ablesen, ob ein Knopf etwas zeigt.
--
-- EINE AUSSTATTUNG JE RAHMEN UND KENNUNG. initializeFrame bekommt von
-- Blizzard nur den Aurenknopf, nicht unseren -- über ihn ist weder
-- Rahmen noch Indikator zu erfragen. Darum eine Schale je Paar,
-- gemerkt in "ausstatter": die Funktion, die wir
-- AddAuraGroup/AddAuraSlot reichen, WEISS dann, für wen sie ausstattet.
--
-- UND SIE LIEST DIE EINSTELLUNG BEI JEDEM AUFRUF NEU. Blizzard ruft sie
-- auch später, wenn ein Knopf dazukommt. Was sich geändert hat, gilt
-- also für NEUE Aurenknöpfe; die schon gebauten behalten ihre Teile.
-- Mehr ist nicht zu haben -- an die gebauten Knöpfe kommen wir nicht
-- heran, und ClearDurationText & Co. sind Methoden AUF ihnen.
-------------------------------------------------
-------------------------------------------------
-- DAS SYMBOL BLINKT (0.168.23)
--
-- Verlangt: "bei den bannbaren Debuffs noch eine Blinkoption einbauen
-- fürs Icon".
--
-- BLIZZARD SPIELT DIE ANIMATION, nicht Sana. Am Aurenknopf gibt es
-- keine Skripte (verbotene Aspekte, siehe unten), und ob er etwas
-- zeigt, ist nicht zu lesen -- Sana könnte eine Animation weder
-- starten noch anhalten. Dafür hat der Knopf eine eigene Schnittstelle:
--     ak:AddAuraShownAnimation(animationGroup)
--         Blizzard_AuraContainer/Blizzard_CustomAuraButton.lua:327
-- ApplyVisibility (ebd.:694-705) spielt die Gruppe, sobald eine Aura
-- auf den Knopf kommt, und hält sie an, wenn sie geht.
--
-- WAS BLIZZARD VERLANGT (Blizzard_AuraContainerUtil.lua:367-392,
-- InitializeInboundAnimationGroup): die Gruppe, jede Animation und
-- jedes Ziel müssen UNTER dem Aurenknopf hängen. Nach der Übergabe
-- lassen sich keine Animationen mehr hinzufügen und kein Ziel mehr
-- ändern -- also erst fertig bauen, dann übergeben.
--
-- EIN WEICHES BLINKEN, UND EINSTELLBAR (0.168.25: "das einstellbar
-- machen"). Zwei Felder am Eintrag:
--   blinkDauer   ein Blinken hin und zurück, in ZEHNTELSEKUNDEN
--                (2 bis 30; Vorgabe 9 = 0,9 s)
--   blinkTiefe   wie weit das Symbol dabei verblasst, in PROZENT
--                (10 bis 100; Vorgabe 85 = bis auf 15 % Deckkraft;
--                100 = es verschwindet ganz)
-- Die Vorgabe sind die Werte aus 0.168.23 (1 -> 0,15, je 0,45 s).
-- Beide sind Baufelder: die Animation ist nach der Übergabe an den
-- Knopf nicht mehr zu ändern, also wird der Knopf neu gebaut.
-------------------------------------------------
local BLINK_DAUER_VORGABE, BLINK_TIEFE_VORGABE = 9, 85
M.BLINK_DAUER_VORGABE, M.BLINK_TIEFE_VORGABE = BLINK_DAUER_VORGABE, BLINK_TIEFE_VORGABE
-- Aus den beiden Feldern: bis zu welchem Alpha, und wie lange EINE
-- Richtung dauert.
local function BlinkMasse(eintrag)
    local dauer = Zahl(eintrag.blinkDauer, Vorgabe("blinkDauer", BLINK_DAUER_VORGABE), 2, 30)
    local tiefe = Zahl(eintrag.blinkTiefe, Vorgabe("blinkTiefe", BLINK_TIEFE_VORGABE), 10, 100)
    return (100 - tiefe) / 100, dauer / 20
end
M.BlinkMasse = BlinkMasse
local function BlinkGruppe(ak, region, bis, dauer)
    if type(ak.AddAuraShownAnimation) ~= "function" then return false end
    if type(region) ~= "table" or type(region.CreateAnimationGroup) ~= "function" then
        return false
    end
    local g = W.Ruf(region.CreateAnimationGroup, region)
    if type(g) ~= "table" then return false end
    local a = W.Ruf(g.CreateAnimation, g, "Alpha")
    if type(a) ~= "table" then return false end
    W.Gelingt(a.SetFromAlpha, a, 1)
    W.Gelingt(a.SetToAlpha, a, bis)
    W.Gelingt(a.SetDuration, a, dauer)
    W.Gelingt(a.SetSmoothing, a, "IN_OUT")
    W.Gelingt(g.SetLooping, g, "BOUNCE")
    return W.Gelingt(ak.AddAuraShownAnimation, ak, g)
end

local function AusstattenJe(rahmen, kennung, ak, knopf, unter)
    -- MITZAEHLEN, BEVOR IRGENDETWAS SCHIEFGEHEN KANN (0.72.2).
    --
    -- Das ist die Frage, die der Bericht bisher nicht beantworten
    -- konnte und ohne die jede weitere Diagnose raet: HAT BLIZZARD
    -- UEBERHAUPT JE EINEN AURENKNOPF GEBAUT? Steht hier eine 0, liegt
    -- es nicht an der Textur, sondern am Filter, am Behaelter oder an
    -- der Einheit -- und jede Arbeit an der Bildkarte waere vergeblich.
    --
    -- Der Zaehler steht VOR dem ersten Ausstieg: ein Knopf, der wegen
    -- eines fehlenden Eintrags gleich wieder verlassen wird, ist
    -- trotzdem einer, den Blizzard gebaut hat. Zwei Zahlen also --
    -- gerufen und fertig ausgestattet; klaffen sie auseinander, liegt
    -- es an Sana.
    M.gerufen = (M.gerufen or 0) + 1
    M.letzteKennung = tostring(kennung)
    local eintrag = Finden(rahmen, kennung)
    if type(eintrag) ~= "table" then
        M.ohneEintrag = (M.ohneEintrag or 0) + 1
        return
    end
    -- EIN EIGENER ZAUBER (0.116.0): Darstellung und Farbe von ihm,
    -- alles andere vom Indikator. Gibt es die Nummer nicht mehr (die
    -- Liste wurde gekürzt, der Behälter steht noch), bleibt der Knopf
    -- leer -- seine Gruppe hat dann ohnehin keinen Filter mehr.
    if unter then
        eintrag = I.AurenUnterEintrag(eintrag, unter)
        if not eintrag then return end
    end
    local groesse = Zahl(eintrag.symbolGroesse,
        Vorgabe("symbolGroesse", 18), 8, 64)

    ak:SetSize(groesse, groesse)

    local symbol = ak:CreateTexture(nil, "ARTWORK")
    symbol:SetAllPoints(ak)
    ak:SetIcon(symbol)

    -- FLAECHE, VERLAUF ODER FORM STATT DES ZAUBERSYMBOLS (0.115.0),
    -- nur am Buff-Indikator. Eine ZWEITE Textur, die Sana gehoert:
    -- Blizzard fuellt "symbol" weiter (ApplyIcon setzt nur das Bild,
    -- Blizzard_CustomAuraButton.lua:634-640), wir blenden es aus und
    -- malen daneben. Sichtbar wird die eigene Textur mit dem Knopf --
    -- den zeigt und versteckt Blizzard, mehr braucht es nicht.
    --
    -- UEBER ALPHA 0 UND NICHT OHNE SetIcon: derselbe Weg wie am Platz
    -- "Entfernbar" weiter unten, und dort ist er im Spiel gemessen.
    if I.AurenDarstellung(eintrag) ~= "symbol" then
        local bild = ak:CreateTexture(nil, "ARTWORK")
        bild:SetAllPoints(ak)
        if I.AurenBild(bild, eintrag) then
            W.Gelingt(symbol.SetAlpha, symbol, 0)
            M.eigenesBild = (M.eigenesBild or 0) + 1
        else
            W.Gelingt(bild.Hide, bild)
        end
    end

    -- Der Wischer ist der EINZIGE Weg zur Restdauer:
    -- SetCooldownFromDurationObject kann nur Blizzards Code aufrufen,
    -- und SetDurationCooldown tut genau das für uns.
    --
    -- UEBER pcall, seit 0.40.0. CooldownFrameTemplate ist eine
    -- BLIZZARD-VORLAGE, und ein Client, der sie nicht trägt, lässt
    -- CreateFrame werfen. Hier zu werfen ist besonders unangenehm:
    -- Blizzard ruft diese Funktion über securecallfunction
    -- (Blizzard_AuraContainerFrameProviders.lua:78-79) und SCHLUCKT
    -- den Fehler -- der Aurenknopf bliebe dann ganz ohne Symbol, ohne
    -- Rand und ohne Flut, und niemand sähe, warum.
    --
    -- GEFUNDEN HAT ES DIE ATTRAPPE, nachdem sie in 0.40.0 anfing,
    -- initializeFrame wirklich zu rufen: in der kargen Welt (ein
    -- Client ohne Vorlagen) brach die Ausstattung genau hier ab.
    -- Vorher lief diese Funktion in keinem Trockenlauf.
    local wischer = nil
    if Wahr(eintrag.wischer, Vorgabe("wischer", true)) then
        local ok, w = pcall(CreateFrame, "Cooldown", nil, ak,
            "CooldownFrameTemplate")
        if ok and type(w) == "table" then
            wischer = w
            W.Gelingt(wischer.SetHideCountdownNumbers, wischer, true)
            W.Gelingt(ak.SetDurationCooldown, ak, wischer)
        end
    end

    -- DER RESTZEIT-BALKEN (0.115.0), nur am Buff-Indikator: ein
    -- schmaler Balken am unteren Rand, der mit der Restzeit schrumpft.
    -- Wie beim Wischer fuellt ihn BLIZZARD: SetDurationBar haengt den
    -- Geheimaspekt BarValue an und ruft SetTimerDuration
    -- (Blizzard_CustomAuraButton.lua:224-233 und :614-622). Die
    -- Richtung "RemainingTime" laesst ihn leerlaufen statt volllaufen
    -- (SimpleStatusBarConstantsDocumentation.lua:44-52).
    --
    -- KIND DES AURENKNOPFES: ValidateInboundScriptObject verlangt einen
    -- Nachkommen. Und ueber pcall -- wirft hier etwas, bricht Blizzard
    -- die Ausstattung still ab (siehe den Wischer darueber).
    local rest = nil
    if eintrag.quelle == "aurenBuffs"
        and Wahr(eintrag.restBalken, Vorgabe("restBalken", false))
        and type(ak.SetDurationBar) == "function" then
        local ok, leiste = pcall(CreateFrame, "StatusBar", nil, ak)
        if ok and type(leiste) == "table" then
            local r, g, b, a = I.AurenFarbe(eintrag)
            leiste:SetPoint("BOTTOMLEFT", ak, "BOTTOMLEFT", 0, 0)
            leiste:SetPoint("BOTTOMRIGHT", ak, "BOTTOMRIGHT", 0, 0)
            leiste:SetHeight(I.RestBalkenHoehe(groesse))
            W.Gelingt(leiste.SetStatusBarTexture, leiste,
                S.kern.aussehen.BALKEN_VORGABE)
            W.Gelingt(leiste.SetStatusBarColor, leiste, r, g, b, a)
            local grund = leiste:CreateTexture(nil, "BACKGROUND")
            grund:SetAllPoints(leiste)
            grund:SetColorTexture(0, 0, 0, 0.55)
            if wischer then
                W.Gelingt(leiste.SetFrameLevel, leiste,
                    wischer:GetFrameLevel() + 1)
            end
            local wahl = {}
            local R = Enum and Enum.StatusBarTimerDirection
            if type(R) == "table" and R.RemainingTime ~= nil then
                wahl.direction = R.RemainingTime
            end
            if W.Gelingt(ak.SetDurationBar, ak, leiste, wahl) then
                rest = leiste
                M.restGebunden = (M.restGebunden or 0) + 1
            else
                -- Nicht angenommen: lieber kein Balken als ein voller,
                -- der nie schrumpft.
                W.Gelingt(leiste.Hide, leiste)
            end
        end
    end

    -- Eigene Ebene über dem Wischer: ein Cooldown ist ein Rahmen und
    -- deckt sonst die Texte zu -- derselbe Grund, aus dem der Name in
    -- Rahmen/Knopf.lua nicht auf der Balkenfläche liegt.
    local ueber = CreateFrame("Frame", nil, ak)
    ueber:SetAllPoints(ak)
    local unten = ak
    if wischer then unten = wischer end
    if rest then unten = rest end
    ueber:SetFrameLevel(unten:GetFrameLevel() + 1)

    if Wahr(eintrag.laufzeit, Vorgabe("laufzeit", true)) then
        local zeit = ueber:CreateFontString(nil, "OVERLAY")
        zeit:SetFontObject("GameFontHighlightSmall")
        zeit:SetPoint("CENTER", ueber, "CENTER", 0, 0)
        local zeitwerte = {}
        local k = Zeitkurve()
        if k then
            zeitwerte.textColor = {
                curve = k,
                property = Enum.DurationTextBindingProperty.RemainingDuration,
            }
        end
        ak:SetDurationText(zeit, zeitwerte)
    end

    if Wahr(eintrag.stapel, Vorgabe("stapel", true)) then
        local zahl = ueber:CreateFontString(nil, "OVERLAY")
        zahl:SetFontObject("GameFontHighlightSmall")
        zahl:SetPoint("BOTTOMRIGHT", ueber, "BOTTOMRIGHT", 1, 0)
        ak:SetApplicationCount(zahl)
    end

    -- Der Rand trägt die Farbe der Entfernungsart. Die Scheitelfarbe
    -- dieser Textur ist ein geheimer Aspekt (Blizzard_CustomAuraButton
    -- .lua:118-121) -- gesetzt wird sie also von Blizzard, und wir
    -- reichen nur die Karten hinein.
    -- DIE TEXTUR HAENGT IN EINEM EIGENEN TRAEGER (0.72.2), und das
    -- ist die Technik aus dem eigenen Vorgänger,
    --der sie seinerseits von
    -- DandersFrames hat (Features/Dispel.lua, dessen "badge"):
    --
    --     "Zeichen auf OVERLAY in einem eigenen Traeger, der bei
    --      Alpha 0 startet und erst nach angenommener Bindung auf 1
    --      geht."
    --
    -- Bis 0.72.1 hing die Textur DIREKT am Aurenknopf
    -- (ak:CreateTexture), und gemeldet war: "die Dispel Texturen
    -- funktionieren nicht, weder Symbol noch overlay, nichts
    -- erscheint im echten Kampf -- das Thema haben wir im Vorgänger
    -- auch geloest".
    --
    -- DER TRAEGER IST KIND DES AURENKNOPFES, die Textur also sein
    -- Nachkomme -- AuraContainerUtil.ValidateInboundScriptObject
    -- verlangt genau das (RegionUtil.IsDescendantOf, siehe die Flut
    -- weiter unten). Die PUNKTE zeigen weiter auf den Knopf selbst:
    -- eine Textur zeichnet dort, wo ihre Punkte hinzeigen, nicht dort,
    -- wo ihr Elternteil liegt. Der Rand bleibt also, wo er war.
    --
    -- UND ALPHA 0 BIS DIE BINDUNG STEHT: nimmt AddDispelTypeTexture
    -- die Textur nicht an, bleibt der Traeger unsichtbar statt eine
    -- ungefaerbte Flaeche stehenzulassen. Im Vorbild gab es
    -- nichts davon.
    local randTraeger = CreateFrame("Frame", nil, ak)
    randTraeger:SetAllPoints(ak)
    randTraeger:SetAlpha(0)

    local rand = randTraeger:CreateTexture(nil, "OVERLAY")
    rand:SetPoint("TOPLEFT", ak, "TOPLEFT", -1, 1)
    rand:SetPoint("BOTTOMRIGHT", ak, "BOTTOMRIGHT", 1, -1)

    local E = Enum.CustomAuraButtonDispelTypeTextureStyle
    local optionen = {
        style = E.Border,
        showWhenHarmful = true,
        showWhenHelpful = false,
    }
    -- DEN STIL NUR NEHMEN, WENN ES IHN GIBT (0.72.1). Bis dahin stand
    -- hier E.CustomAsset ohne Frage -- fehlt das Feld auf einem
    -- Client, ist style dann nil, und der ganze Ruf faellt aus. Der
    -- eigene Vorgänger prueft an derselben Stelle und faellt zurueck:
    -- "Faellt CustomAsset aus, bleibt Blizzards eigenes Zeichen. Das
    -- ist gemessen sichtbar und damit der brauchbare Rueckfall."
    -- (im Vorbild gab es
    -- davon nichts.)
    --
    -- DER RUECKFALL IST ABER "Border" UND NICHT "Icon", und das ist
    -- der Unterschied zwischen der Technik und der Datei. Der Vorgänger
    -- zeichnet an dieser Stelle ein ZEICHEN, und fuer ein Zeichen ist
    -- Icon der naechste Verwandte. Sanas Textur hier ist ein RAND --
    -- sie haengt einen Bildpunkt ausserhalb des Aurenknopfes (siehe
    -- SetPoint darueber). Ein Zeichen statt eines Randes waere ein
    -- anderes Bild, nicht derselbe Indikator in bescheidener Form.
    -- Die Pruefung hat genau das gemeldet, als hier erst Icon stand.
    -- ZWEI WEGE, UND DER ZWEITE IST DER, DER ZEICHNET (0.73.0).
    --
    -- Gemeldet war ueber mehrere Fassungen "weder Symbol noch overlay,
    -- nichts erscheint im echten Kampf", und den Ausschlag gab der
    -- Satz "der Testmodus funktioniert ja":
    --
    --   * Module/Dispelprobe setzt seine Texturen SELBST
    --     (SetTexture mit vollem Pfad) -- und sie sind zu sehen.
    --   * Der echte Weg reicht Blizzard eine customDispelAssetMap --
    --     und da ist nichts zu sehen.
    --
    -- Beide zeigen dieselben Dateien. Also sind Grafiken und Pfade in
    -- Ordnung (nachgemessen: Interface\AddOns\Sana\Media\Dispel\
    -- Magic32 findet Magic32.tga, Formate gleich dem Vorgänger), und es
    -- liegt an der KARTE.
    --
    -- DER VORGÄNGER HAELT GENAU DAFUER EINEN ZWEITEN WEG VOR
    -- (dort: "rhombus"): eigene Textur
    -- setzen, style = PreserveAsset, und BLIZZARD FAERBT SIE nach
    -- Entfernart ein. Damit faellt die Karte weg -- und mit ihr das,
    -- was nicht zeichnet. Im Vorbild gab es davon nichts.
    --
    -- WARUM EINE NEUTRALE FLAECHE UND KEIN ARTSYMBOL: die Entfernart
    -- ist ein Geheimwert, Sana kann sie nicht lesen und also auch
    -- nicht die passende Form waehlen. Der Vorgänger loest es gleich --
    -- eine Form, sechs Farben. Fuer einen RAND ist das ohnehin das
    -- Richtige: er soll die Artfarbe tragen, nicht eine Gestalt.
    --
    -- UMSCHALTBAR NUR ZUR LAUFZEIT, und das ist woertlich vom Vorgänger
    -- uebernommen (ebd.:764-767): "ein gespeicherter Schalter auf
    -- einen stummen Weg wuerde die Anzeige ueber jedes Neuladen
    -- hinweg abwuergen; so setzt ein Neuladen ihn garantiert
    -- zurueck."
    local D = Dispelmodul()
    local flaeche = (M.dispelStil == "eingefaerbt") and D
        and type(D.FlutDatei) == "function" and D.FlutDatei("flach") or nil

    -- NUR DER PLATZ "ENTFERNBAR" ZEIGT DAS ARTZEICHEN (0.76.1).
    --
    -- Gemeldet mit Bild: "das Icon ist auf der falschen Seite ... ich
    -- hatte erwartet, dass es genauso wie im Template aussieht". Im
    -- Designer steht das Artzeichen beim Platz "Entfernbar" (rechts),
    -- die Debuffs sind schlichte Symbole (links). Im Spiel lag der
    -- Tropfen fuer Gift LINKS -- auf dem Debuff, ueber dessen Symbol.
    --
    -- Seit 0.20.0 bekam JEDER Aurenknopf die Bildkarte, auch die der
    -- Gruppen "Buffs" und "Debuffs". Aufgefallen ist es erst mit
    -- 0.73.1, weil vorher gar nichts erschien. Ein Zeichen, das das
    -- Symbol eines Debuffs zudeckt, nimmt ihm genau die Auskunft, fuer
    -- die er dasteht -- welcher es ist.
    --
    -- DIE GRUPPEN BEHALTEN DEN RAND: Blizzards eigener Rahmen in der
    -- Farbe der Entfernart (Stil Border, der Wert von oben). Das ist
    -- das, was der Kommentar hier seit jeher verspricht.
    if eintrag.quelle ~= "aurenEntfernbar" then
        optionen.style = E.Border
    elseif flaeche and E.PreserveAsset ~= nil then
        W.Gelingt(rand.SetTexture, rand, flaeche)
        optionen.style = E.PreserveAsset
        -- Kein Aurensymbol in diese Textur -- sie IST das Zeichen.
        optionen.showIcon = false
    else
        local bilder = (E.CustomAsset ~= nil) and Dispelkarte(groesse) or nil
        if bilder then
            optionen.style = E.CustomAsset
            optionen.customDispelAssetMap = bilder
        end
    end
    -- WO DAS ARTZEICHEN STEHT, STEHT KEIN ZAUBERSYMBOL (0.76.2).
    --
    -- Gemeldet mit Bild: "muss nur mal sehen was da hinter dem icon
    -- ist, lt. Template sollte da nichts sein". Hinter dem Tropfen
    -- stand das Symbol des Zaubers -- das Zeichen ist eine Form auf
    -- durchsichtigem Grund, es deckt nichts zu. Der Designer zeigt am
    -- Platz nur das Zeichen, und so soll es auch im Spiel sein.
    --
    -- UEBER ALPHA 0 UND NICHT OHNE SetIcon: der eigene Vorgänger hat
    -- gemessen, dass das Artzeichen nur an Knoepfen erscheint, an
    -- denen auch SetIcon gerufen wurde, und gibt dem Knopf darum ein
    -- durchsichtiges Symbol (in
    -- Vorbild gab es davon nichts). Das Alpha gehoert Sana:
    -- SetIcon haengt keinen Geheimaspekt an die Textur
    -- (Blizzard_CustomAuraButton.lua:243-250), und ApplyIcon setzt nur
    -- das Bild (:634-640).
    --
    -- NUR BEI DIESEN ZWEI STILEN -- beide gibt es seit 0.76.1 allein
    -- am Platz "Entfernbar". Faellt der Platz auf Blizzards Rand
    -- zurueck (kein Dispelbilder-Modul), bleibt das Symbol: ein Rand
    -- um nichts waere eine leere Anzeige.
    if (E.CustomAsset ~= nil and optionen.style == E.CustomAsset)
        or (E.PreserveAsset ~= nil and optionen.style == E.PreserveAsset)
    then
        W.Gelingt(symbol.SetAlpha, symbol, 0)
    end

    -- Die Farben des Dispelbilder-Moduls gehen vor: es bringt eine je
    -- Art mit, das Feld "farbe" nur eine für alle.
    optionen.customDispelColorMap = Dispelfarben() or EigeneFarben(eintrag)

    -- ABGESICHERT, UND DAS IST DER ZWEITE TEIL DER KORREKTUR AUS
    -- 0.72.1. Gemeldet war "weder Symbol noch overlay, nichts
    -- erscheint im echten Kampf" -- und dieses NICHTS ist genau, was
    -- ein roher Ruf hier anrichtet: AddDispelTypeTexture laeuft
    -- mitten in initializeFrame, also in BLIZZARDS Code. Wirft er,
    -- bricht der Knopf unfertig ab -- kein Symbol, kein Rand, keine
    -- Flut, und der Nutzer sieht eine leere Anzeige statt eines
    -- Fehlers an der schuldigen Stelle.
    --
    -- Der Vorgänger sichert jeden dieser Rufe mit pcall (ebd.:915, 987,
    -- 2169) und merkt sich das Ergebnis fuer seine Diagnose. Sana tut
    -- beides: W.Gelingt und ein Merker fuer /sana dispel.
    --
    -- ERST RAEUMEN: ClearDispelTypeTextures nimmt zurueck, was ein
    -- frueherer Aufbau an DIESEM Knopf gelassen hat. Blizzard gibt
    -- Knoepfe aus einem Vorrat wieder aus; ohne das Raeumen sammeln
    -- sich die Anmeldungen.
    W.Gelingt(ak.ClearDispelTypeTextures, ak)
    local randOk = W.Gelingt(ak.AddDispelTypeTexture, ak, rand, optionen)
    M.letzterRand = randOk and "angenommen" or "abgewiesen"
    -- Erst jetzt sichtbar -- siehe den Traeger oben.
    if randOk then randTraeger:SetAlpha(1) else randTraeger:Hide() end

    -- DAS SYMBOL BLINKT (0.168.23; BlinkGruppe oben). Nur am Platz
    -- "Entfernbar". ERST RAEUMEN, wie beim Rand: Blizzard gibt Knöpfe
    -- aus einem Vorrat wieder aus.
    -- Was blinkt, ist das, was zu sehen ist: der TRAEGER des
    -- Artzeichens (ein Rahmen von Sana -- das Alpha der Textur darin
    -- stellt Blizzard) und, wo der Platz auf Blizzards Rand
    -- zurückfällt, auch das Zaubersymbol. Die Flut hängt an einem
    -- eigenen Träger und blinkt nicht mit.
    if eintrag.quelle == "aurenEntfernbar" then
        W.Gelingt(ak.ClearAuraShownAnimations, ak)
        if Wahr(eintrag.blinken, Vorgabe("blinken", false)) then
            local n = 0
            local bis, dauer = BlinkMasse(eintrag)
            if randOk and BlinkGruppe(ak, randTraeger, bis, dauer) then n = n + 1 end
            local zeichen = (E.CustomAsset ~= nil and optionen.style == E.CustomAsset)
                or (E.PreserveAsset ~= nil and optionen.style == E.PreserveAsset)
            if not zeichen and BlinkGruppe(ak, symbol, bis, dauer) then n = n + 1 end
            M.blinkt = (M.blinkt or 0) + n
            M.letztesBlinken = (n > 0) and "angenommen" or "abgewiesen"
        end
    end

    -------------------------------------------------
    -- DIE FLUT: der Charakterknopf färbt sich ein (0.40.0)
    --
    -- Verlangt war "für dispell noch eine Einfaerbung des Rahmens, am
    -- besten ein Gradient". Nur auf "Entfernbar": die Flut trägt die
    -- ARTFARBE, und eine Art hat nur dieser Platz.
    --
    -- KIND DES AURENKNOPFES, VERANKERT AM CHARAKTERKNOPF. Das ist der
    -- ganze Kniff, und er ist gemessen:
    -- AuraContainerUtil.ValidateInboundScriptObject verlangt
    -- RegionUtil.IsDescendantOf(object, owner)
    -- (Blizzard_AuraContainerUtil.lua:329) -- die Fläche MUSS also
    -- unter dem Aurenknopf hängen, sonst wirft AddDispelTypeTexture.
    -- Geprüft wird aber nur das ELTERNTEIL, nicht die Verankerung,
    -- und die Geheimaspekte sind Alpha, VertexColor, TexCoords und
    -- Shown (Blizzard_CustomAuraButton.lua:117-120) -- Punkte und
    -- Maße bleiben Sanas. Eine Textur zeichnet dort, wo ihre Punkte
    -- hinzeigen, nicht dort, wo ihr Elternteil liegt.
    --
    -- WARUM NICHT SELBST FAERBEN: weil Blizzard es tut, und zwar bei
    -- jeder Auffrischung -- mit der Farbe der Art und mit Show/Hide je
    -- nachdem, ob eine entfernbare Aura da ist
    -- (ApplyDispelTypeTexture, ebd.:550-560). Sana müsste sonst die
    -- Entfernart LESEN, und die ist im Kampf ein Geheimwert. So liest
    -- Sana nichts und reicht nur die Karten hinein.
    --
    -- "BACKGROUND" und nicht "OVERLAY": innerhalb des Aurenknopfes
    -- liegt die Flut damit UNTER dem Symbol und unter dem Rand. Über
    -- dem Charakterknopf liegt sie trotzdem -- der Behälter ist ein
    -- Kind von knopf.ueber und hat die höhere Ebene. Das ist
    -- hinnehmbar, weil die Rampe oben auslaeuft: der Name steht im
    -- Klaren, die Farbe sammelt sich unten.
    --
    -- OHNE KNOPF KEINE FLUT. initializeFrame bekommt von Blizzard nur
    -- den Aurenknopf; den Charakterknopf reicht Ausstatter herein. Ein
    -- Rückfall auf "irgendeinen Anker" wäre eine Fläche, die
    -- irgendwo liegt -- lieber keine.
    -------------------------------------------------
    if not Wahr(eintrag.flut, Vorgabe("flut", false)) then return end
    if eintrag.quelle ~= "aurenEntfernbar" then return end
    local flaeche = (type(knopf) == "table") and knopf.flaeche or nil
    if type(flaeche) ~= "table" then return end

    local D = Dispelmodul()
    if not D or type(D.FlutKarte) ~= "function" then return end
    -- DIE SPIELART (0.65.0): "verlauf" oder "flach". Sie entscheidet
    -- nur, WELCHE DATEI in die Karte geht -- der Weg bleibt derselbe,
    -- und damit auch der Grund dafuer (die Entfernart muss nicht
    -- gelesen werden). Begruendung ganz in Module/Dispelbilder.
    local spielart = eintrag.flutArt
    if spielart ~= "flach" then spielart = "verlauf" end
    local flutKarte = D.FlutKarte(spielart, eintrag.flutHoehe)
    if type(flutKarte) ~= "table" then return end

    -- AUCH DIE FLUT IN EINEM TRAEGER (0.72.2), aus demselben Grund
    -- wie der Rand oben. Kind des AURENKNOPFES, nicht der Flaeche:
    -- ValidateInboundScriptObject prueft das Elternteil, und die
    -- Punkte zeigen trotzdem auf den Charakterknopf.
    local flutTraeger = CreateFrame("Frame", nil, ak)
    flutTraeger:SetAllPoints(ak)
    flutTraeger:SetAlpha(0)
    -- UNTER DEN AURENKNOPF (0.76.1). Seit 0.72.2 liegt die Flut in
    -- einem eigenen Traeger -- und ein Rahmen liegt UEBER allen
    -- Regionen seines Elternteils. Damit lag sie auch ueber dem
    -- Aurensymbol und, als spaeter angelegter Geschwisterrahmen, ueber
    -- dem Artzeichen: ein gruener Tropfen unter einer gruenen Flut ist
    -- nicht zu sehen. Gemeldet als "das Icon ist auf der falschen
    -- Seite" -- rechts fehlte es, links (am Debuff) stand es.
    --
    -- Eine Ebene UNTER dem Aurenknopf liegt sie wieder da, wo der
    -- Kommentar oben sie haben will: unter Symbol, Rand und Laufzeit.
    -- GetFrameLevel kann geheim sein (Aspekt) -- dann bleibt die Ebene,
    -- wie sie ist.
    local akEbene = W.Zahl(W.Ruf(ak.GetFrameLevel, ak))
    if akEbene and akEbene > 0 then
        W.Gelingt(flutTraeger.SetFrameLevel, flutTraeger, akEbene - 1)
    end

    local flut = flutTraeger:CreateTexture(nil, "BACKGROUND")
    flut:SetPoint("TOPLEFT", flaeche, "TOPLEFT", 0, 0)
    flut:SetPoint("BOTTOMRIGHT", flaeche, "BOTTOMRIGHT", 0, 0)

    local staerke = Zahl(eintrag.flutStaerke, Vorgabe("flutStaerke", 70),
        0, 100)
    local flutOptionen = {
        style = Enum.CustomAuraButtonDispelTypeTextureStyle.CustomAsset,
        customDispelAssetMap = flutKarte,
        showWhenHarmful = true,
        showWhenHelpful = false,
    }
    -- Die Stärke steckt im ALPHA der Farbe -- an der Fläche ist es
    -- ein Geheimaspekt. Begründung in Module/Dispelbilder.FlutFarben.
    if type(D.FlutFarben) == "function" then
        flutOptionen.customDispelColorMap = D.FlutFarben(staerke)
    end

    local flutOk = W.Gelingt(ak.AddDispelTypeTexture, ak, flut, flutOptionen)
    M.letzteFlut = flutOk and "angenommen" or "abgewiesen"
    if flutOk then flutTraeger:SetAlpha(1) else flutTraeger:Hide() end
end

local ausstatter = {}

-- JE KNOPF UND KENNUNG, seit 0.40.0 -- vorher je Rahmen und Kennung.
--
-- Der Grund ist die Flut: sie wird am CHARAKTERKNOPF verankert, und
-- den kennt initializeFrame nicht (Blizzard reicht nur den
-- Aurenknopf). Also muss die Schale ihn tragen.
--
-- GEMERKT AM KNOPF SELBST und nicht in einer Tabelle mit dem Knopf im
-- Schlüssel: so fällt die Schale mit dem Knopf weg. Eine modullokale
-- Tabelle, die Knöpfe als Schlüssel hält, wäre ein Leck -- und
-- tostring(knopf) als Schlüssel wäre eine Kennung, die nie wieder
-- jemand aufraeumt.
--
-- OHNE KNOPF geht es weiter wie vorher: dann gibt es keine Flut (siehe
-- AusstattenJe), aber alles andere wird ausgestattet. Ein Trockenlauf
-- oder ein Aufrufer von außen soll daran nicht scheitern.
local function Ausstatter(rahmen, kennung, knopf, unter)
    local r = (type(rahmen) == "string" and rahmen ~= "") and rahmen or "gruppe"
    local schluessel = r .. "/" .. tostring(kennung)
    -- Ein eigener Zauber (0.116.0) bekommt seine eigene Schale: sie
    -- weiß die Nummer, und AusstattenJe legt seinen Eintrag darüber.
    if unter then schluessel = schluessel .. "#" .. tostring(unter) end
    if type(knopf) == "table" then
        local eigen = knopf._sanaAusstatter
        if type(eigen) ~= "table" then
            eigen = {}
            knopf._sanaAusstatter = eigen
        end
        local fn = eigen[schluessel]
        if not fn then
            fn = function(ak) return AusstattenJe(r, kennung, ak, knopf, unter) end
            eigen[schluessel] = fn
        end
        return fn
    end
    local fn = ausstatter[schluessel]
    if not fn then
        fn = function(ak) return AusstattenJe(r, kennung, ak, nil, unter) end
        ausstatter[schluessel] = fn
    end
    return fn
end
M.Ausstatter = Ausstatter

-------------------------------------------------
-- WAS EINEN NEUBAU ERZWINGT, UND WARUM ES MEHR IST ALS DIE QUELLE
--
-- AUS DEM SPIEL GEMELDET: "das Kästchen setzt sich, aber die Auren
-- ändern sich nicht". Genau so war es gebaut -- und es stand als
-- offene Schuld im Changelog, was es nicht besser macht.
--
-- Der Grund: Laufzeittext, Stapelzahl, Wischer und die Symbolgroesse
-- werden in AusstattenJe gesetzt, und das läuft NUR, wenn Blizzard
-- einen Aurenknopf BAUT (initializeFrame). An einen schon gebauten
-- kommt niemand heran -- ClearDurationText und seine Geschwister sind
-- Methoden AUF ihm, und der Behälter gibt sie nicht heraus.
--
-- Der einzige Weg ist also: den Behälter stilllegen und einen neuen
-- anlegen, dann baut Blizzard seine Knöpfe neu. Das kostet einen
-- Rahmen, den WoW nicht mehr löschen kann (der Bericht zählt die
-- verwaisten) -- vertretbar, weil der Nutzer das selten stellt und die
-- Anzeige sonst schlicht luegt.
--
-- NUR DIESE VIER. Alles andere -- Lage, Filter, Entfernarten,
-- Hoechstzahl -- lässt sich am stehenden Behälter nachziehen
-- (SetAuraGroupLayout und Geschwister), und dafür einen Rahmen zu
-- verbrennen wäre Verschwendung. Die Liste steht HIER und nicht
-- verteilt: wer ein Feld zu AusstattenJe hinzufuegt, muss es hier
-- nennen, sonst wirkt es wieder nur für neu gebaute Knöpfe.
--
-- symbolGroesse steht AUSDRUECKLICH NICHT hier, obwohl AusstattenJe
-- sie setzt: sie geht AUCH in die Auslegung (elementWidth/Height), und
-- die zieht am stehenden Behälter nach. Das ist gemessen -- die
-- Behauptung dazu stand schon, und sie hat diesen Eintrag beim ersten
-- Versuch sofort gemeldet.
-- SEIT 0.40.0 SECHS. "flut" und "flutStaerke" werden in AusstattenJe
-- gesetzt und gehen als Optionen an AddDispelTypeTexture -- und für
-- die gibt es keinen Setzer am stehenden Behälter (es gibt nur
-- AddDispelTypeTexture, RemoveDispelTypeTexture und
-- ClearDispelTypeTextures, alle drei Methoden AUF dem Aurenknopf).
-- Ohne die zwei Namen hier wirkte der Haken erst beim nächsten
-- Neubau -- genau der Fehler, der den Kommentar darüber überhaupt
-- veranlasst hat ("das Kästchen setzt sich, aber die Auren ändern
-- sich nicht").
--
-- UND SEIT 0.95.1 DOCH DIE SYMBOLGRÖSSE. Gemeldet: "bei Resize zeigt
-- erst ein Reload die gewählte Größe, andere Indikatoren zeigen das
-- sofort". Der Absatz oben stimmte nur für die Attrappe: die Auslegung
-- des Clients nimmt elementWidth/Height als RASTERMASS und setzt am
-- Knopf nur den PUNKT (Blizzard_CustomAuraContainer.lua,
-- CustomAuraContainerFlowLayoutMixin:ApplyElementLayout -- ClearAllPoints
-- und SetPoint, kein SetSize). Die Größe des Knopfes selbst setzt
-- AusstattenJe, einmal beim Bau. Ein stehender Behälter rückte seine
-- Symbole also auf das neue Raster und ließ sie so groß, wie sie waren.
-- Darum wie bei den anderen Feldern aus AusstattenJe: neu bauen.
local BAUFELDER = {"quelle", "laufzeit", "stapel", "wischer",
                   "flut", "flutStaerke", "flutArt", "flutHoehe",
                   "symbolGroesse", "darstellung", "restBalken",
                   -- Die Blinkanimation entsteht beim Bau (0.168.23).
                   "blinken", "blinkDauer", "blinkTiefe"}

-- TRÄGT DER BEHÄLTER BLIZZARDS VERARBEITUNGSRICHTLINIE? (0.95.2)
--
-- Gemeldet: "im Kampf werden die Long Buffs ausgeblendet". Mit der
-- Richtlinie ProcessAura ordnet der Client jede Aura ein
-- (AuraUtil.ProcessAura), und was er als "None" einordnet, zeigt eine
-- Gruppe nicht (Blizzard_AuraContainerGroups.lua:550). Für Buffs
-- entscheidet AuraUtil.ShouldDisplayBuff -- die Regel von Blizzards
-- Schlachtzugsrahmen, und die fragt IM KAMPF nach der Sichtbarkeit
-- "RaidInCombat" (AuraUtil.lua:407). Ein Klassenbuff wie Mal der
-- Wildnis hat sie nicht: außerhalb des Kampfes da, im Kampf weg.
--
-- Für den allgemeinen Buff-Indikator ist das gewollt -- im Kampf
-- sollen die HoTs stehen, nicht zwanzig Dauerbuffs. Ein Indikator mit
-- EIGENER LISTE (gelernte Dauerbuffs oder getippte Kennungen) hat aber
-- schon gesagt, was er zeigen will; ihn filtert die Liste, und eine
-- zweite Regel darüber nimmt ihm im Kampf genau das weg, wofür er da
-- ist. Er bekommt die Richtlinie darum nicht.
--
-- Das war auch der wahre Grund hinter der Meldung zu 0.51.0 ("im Kampf
-- werden die Buffs ausgeblendet") -- damals der Sortierung
-- zugeschrieben.
--
-- Debuffs, Defensiv, Extern und die bannbaren behalten sie: die
-- bannbaren filtern mit ihr (processedAuraType), und bei den Debuffs
-- hält sie Lärm wie Sättigung fern.
local function BrauchtRichtlinie(eintrag)
    if type(eintrag) ~= "table" or eintrag.quelle ~= "aurenBuffs" then
        return true
    end
    if eintrag.dauerbuffs == true then return false end
    if Kennungen(eintrag.kennungen) then return false end
    -- Nur die eigenen Zauber (0.116.0): auch das ist eine eigene Liste.
    if eintrag.restBuffs == false and #I.AurenUnter(eintrag) > 0 then
        return false
    end
    -- Mit Ausnahmen von "nur eigene" (0.103.0) ebenfalls nicht: die
    -- Richtlinie gilt für den ganzen Behälter und nähme der zweiten
    -- Gruppe im Kampf genau die Buffs, um die es geht.
    if eintrag.nurEigene ~= false and type(eintrag.auchFremde) == "string"
        and eintrag.auchFremde:find("[^;%s]") then
        return false
    end
    return true
end
M.BrauchtRichtlinie = BrauchtRichtlinie

local function Abdruck(eintrag)
    if type(eintrag) ~= "table" then return "" end
    local teile = {}
    -- EIN PLATZ (bannbare Debuffs) trägt seine Größe selbst und zieht
    -- sie am stehenden Rahmen nach (platz:SetSize in Nachziehen) -- für
    -- ihn ist die Symbolgröße kein Baufeld.
    local sorte = SORTE and SORTE[eintrag.quelle]
    local istPlatz = type(sorte) == "table" and sorte.platz ~= nil
    for i = 1, #BAUFELDER do
        local name = BAUFELDER[i]
        local wert = eintrag[name]
        if wert == nil then wert = Vorgabe(name) end
        if name == "symbolGroesse" and istPlatz then wert = "" end
        teile[i] = tostring(wert)
    end
    -- Ob der Behälter die Verarbeitungsrichtlinie trägt, steht beim
    -- Bau fest -- wechselt es, muss er neu entstehen.
    teile[#teile + 1] = tostring(BrauchtRichtlinie(eintrag))
    -- DIE FARBE IST NUR DANN EIN BAUFELD, WENN SIE GEMALT WIRD
    -- (0.115.0): bei eigener Darstellung oder Restzeit-Balken. Sonst
    -- baute jeder Griff an den Farbwaehler die Behaelter neu, ohne dass
    -- sich am Bild etwas aendert. ALS ZAHLEN und nicht als tostring
    -- der Tabelle -- das waere ihre Adresse.
    if I.AurenDarstellung(eintrag) ~= "symbol"
        or (eintrag.quelle == "aurenBuffs" and eintrag.restBalken == true) then
        local r, g, b, a = I.AurenFarbe(eintrag)
        teile[#teile + 1] = string.format("%.3f/%.3f/%.3f/%.3f", r, g, b, a)
    end
    -- DIE EIGENEN ZAUBER (0.116.0) sind ganz baugebunden: jede Gruppe
    -- entsteht beim Bau, und ihr Aussehen steht in initializeFrame.
    if eintrag.quelle == "aurenBuffs" then
        teile[#teile + 1] = I.AurenUnterText(I.AurenUnter(eintrag))
    end
    -- DIE FARBENBLIND-PALETTE (0.126.0): die Farben der Entfernarten
    -- gehen beim Bau in die Optionen des Behaelters.
    local DB = Dispelmodul()
    if type(DB) == "table" and type(DB.Farbenblind) == "function" then
        teile[#teile + 1] = tostring(DB.Farbenblind())
    end
    return table.concat(teile, "\30")
end
M.Abdruck = Abdruck
M.BAUFELDER = BAUFELDER

-------------------------------------------------
-- Behälter je Knopf und Kennung
-------------------------------------------------
-- knopf -> { [kennung] = {rahmen=, knopf=, kennung=, quelle=, gruppe=,
--                         platz=, richtlinie=, nachgezogen=} }
local behaelter = {}
M.behaelter = behaelter

-- Wie viele Behälter verwaist sind: ein Indikator ist verschwunden oder
-- hat seine Quelle gewechselt, und der Rahmen lässt sich nicht löschen.
-- Gezählt, damit der Bericht es sagen kann.
local verwaist = 0

local function Auslegung(eintrag, vorn)
    local groesse = Zahl(eintrag.symbolGroesse,
        Vorgabe("symbolGroesse", 18), 8, 64)
    local abstand = Zahl(eintrag.abstand, Vorgabe("abstand", 2), 0, 20)
    return {
        elementWidth = groesse,
        elementHeight = groesse,
        elementSpacing = abstand,
        lineSpacing = abstand,
        groupLineSpacing = abstand,
        -- EIN Teil je Behälter: es gibt nichts, wovor oder worunter
        -- diese Gruppe liegen müsste.
        forceNewLine = false,
        -- Die Gruppen der eigenen Zauber (0.116.0) stehen VOR der
        -- Hauptgruppe: kleinerer layoutIndex zuerst, untereinander in
        -- der Reihenfolge ihrer Anmeldung
        -- (Blizzard_CustomAuraContainer.lua:716-730). KEIN groupSpacing:
        -- jedes Symbol rückt den Zeiger schon um elementSpacing weiter,
        -- ein Gruppenabstand käme OBENDRAUF (AnchorUtil.lua:688-703).
        -- Und leere Gruppen zählen nicht: "Empty groups do not
        -- contribute spacing" (ebd.:615) -- fehlt ein Buff, rücken die
        -- anderen auf.
        layoutIndex = vorn and 0 or 1,
    }
end

-- Die Filterzeichenkette je Quelle. Nachziehbar über
-- SetAuraGroupFilterString -- darum steht sie an EINER Stelle und wird
-- beim Anlegen und beim Anwenden aus derselben Funktion geholt.
local function Filtertext(eintrag)
    local f = AuraUtil.AuraFilters
    if eintrag.quelle == "aurenBuffs" then
        if Wahr(eintrag.nurEigene, Vorgabe("nurEigene", true)) then
            return f.Helpful .. "|" .. f.Player
        end
        return f.Helpful
    elseif eintrag.quelle == "aurenDebuffs" then
        return f.Harmful
    elseif eintrag.quelle == "aurenDefensiv" then
        -- MIT DER ART DAVOR, aus demselben Grund wie unten bei
        -- "entfernbar": das Wort ist ein ZUSATZ, keine Art.
        return f.Helpful .. "|" .. (f.BigDefensive or "BIG_DEFENSIVE")
    elseif eintrag.quelle == "aurenExtern" then
        return f.Helpful .. "|" .. (f.ExternalDefensive or "EXTERNAL_DEFENSIVE")
    elseif eintrag.quelle == "aurenBoss" then
        -- Die Art allein; "Boss" ist kein Filterwort, sondern ein Feld
        -- der Filterkarte.
        return f.Harmful
    end
    -- IMMER MIT DER ART DAVOR (0.73.1), und das war der Fehler hinter
    -- "weder Symbol noch overlay, nichts erscheint im echten Kampf".
    -- Bis 0.73.0 stand hier das nackte RAID_PLAYER_DISPELLABLE. Das Wort
    -- ist aber KEINE Art, sondern ein ZUSATZ zu HELPFUL oder HARMFUL:
    -- "With HELPFUL, auras someone in the player's raid can purge or
    -- steal. With HARMFUL, auras someone in the player's raid can
    -- dispel." (warcraft.wiki.gg, C_UnitAuras.GetUnitAuraInstanceIDs --
    -- die Funktion, mit der der Behaelter sucht,
    -- Blizzard_AuraContainerSources.lua:38.) Ohne Art findet der Platz
    -- keinen Schwaechungszauber; die Knoepfe werden gebaut, die
    -- Anmeldung geht durch, und es liegt nie eine Aura darauf.
    --
    -- Niemand, dessen Anzeige laeuft, schreibt das Wort allein:
    -- Blizzard setzt Harmful + Raid (PartyMemberFrame.lua:143,
    -- Blizzard_PrivateAurasUI.lua:484), der eigene Vorgänger HARMFUL + RAID
    -- (dort: im Vorbild gab es davon
    -- nichts), BetterBlizzFrames haengt es an HARMFUL
    -- (forever/modules/auras.lua:1371-1375), BetterNamePlates an
    -- HELPFUL (AuraDisplay.lua:19).
    return f.Harmful .. "|" .. f.RaidPlayerDispellable
end

-- Die Filterkarte je Quelle. Hier und nur hier steht, welches
-- Kennungsfeld wohin geht -- siehe die Regel im Kopfkommentar.

-------------------------------------------------
-- DAUERBUFFS LERNEN (0.95.0)
--
-- Gemeldet: "wir haben Buffs und Dauerbuffs -- lege ich Mal der
-- Wildnis auf mich, sehe ich es in beiden Indikatoren", und nach
-- 0.94.5, das Kennungen von Hand verlangte: "erscheint immer noch".
-- Zu Recht: jeder Rang hat seine eigene Kennung, und niemand pflegt
-- solche Listen.
--
-- WAS NICHT GEHT. Der Client hat einen Filter, der Kampfbuffs von
-- Dauerbuffs trennen soll (RAID_IN_COMBAT, AuraUtil.lua:283). Auf
-- Forever liefert er nichts -- gemessen am 12.11.2026 mit dem Befehl
-- aus dem Changelog. Und die Restlaufzeit einer Aura darf ein Addon im
-- Kampf nicht lesen.
--
-- WAS GEHT. AUSSERHALB des Kampfes ist eine Aura lesbar
-- (C_Secrets.ShouldAurasBeSecret), samt Kennung und Gesamtdauer. Also
-- wird dort GELERNT: jede hilfreiche Aura mit einer Gesamtdauer ab
-- DAUER_AB Sekunden kommt in eine Liste von Kennungen. Die Liste ist
-- gewöhnliche Daten und gilt auch im Kampf -- der Behälter filtert mit
-- ihr über includeSpellIDs / excludeSpellIDs, wie mit einer von Hand
-- getippten.
--
-- AB FÜNF MINUTEN, UND OHNE DIE EWIGEN. Ein HoT läuft Sekunden, ein
-- Klassenbuff eine halbe Stunde -- dazwischen liegt nichts, was ein
-- Heiler verwechselt. Auren OHNE Laufzeit (Gestalten, Paladin-Auren,
-- Reittiere) bleiben draußen: die will niemand als "Buff, der noch
-- drauf ist" am Unitframe sehen.
--
-- KONTOWEIT in SanaProfile.dauerbuffs: was ein Dauerbuff ist, hängt
-- nicht am Profil und nicht am Charakter.
-------------------------------------------------
local DAUER_AB = 300
M.DAUER_AB = DAUER_AB

local function DauerKarte()
    local db = _G.SanaProfile
    if type(db) ~= "table" then return nil end
    if type(db["dauerbuffs"]) ~= "table" then db["dauerbuffs"] = {} end
    return db["dauerbuffs"]
end
M.DauerKarte = DauerKarte

-------------------------------------------------
-- ALLE GESEHENEN BUFFS, und die Blockliste (0.102.0)
--
-- Verlangt: "wir brauchen in den Dauerbuff- und Buff-Indikatoren eine
-- Blockliste; die Liste soll automatisch gelernt werden, und dann kann
-- ausgewählt werden, was man dort nicht sehen möchte."
--
-- GELERNT wird jeder Buff, den Sana außerhalb des Kampfes an einem
-- angezeigten Charakter liest -- nicht nur die langen. Gemerkt ist die
-- KENNUNG (SanaProfile["buffs"], für das Konto), der Name kommt bei
-- Bedarf aus C_Spell.GetSpellName.
--
-- GEBLOCKT wird je Indikator nach NAMEN (Feld "ausNamen"). Der Filter
-- des Behälters kennt nur Kennungen; darum: jede gelernte Kennung,
-- deren Name auf der Liste steht. Lernt Sana später einen weiteren
-- Rang desselben Namens, kommt er von selbst dazu (siehe Lernen).
-------------------------------------------------
local function BuffKarte()
    local db = _G.SanaProfile
    if type(db) ~= "table" then return nil end
    if type(db["buffs"]) ~= "table" then db["buffs"] = {} end
    return db["buffs"]
end
M.BuffKarte = BuffKarte

local function Buffname(id)
    local sp = C_Spell
    if type(sp) ~= "table" then return nil end
    local n = W.Ruf(sp.GetSpellName, id)
    if W.Lesbar(n) and type(n) == "string" and n ~= "" then return n end
    return nil
end

-- "A;B" -> {A = true, B = true}, und nil, wenn nichts darin steht.
local function Namensmenge(text)
    if type(text) ~= "string" or text == "" then return nil end
    local menge, zahl = {}, 0
    for stueck in text:gmatch("[^;]+") do
        local n = stueck:match("^%s*(.-)%s*$")
        if n ~= "" and not menge[n] then menge[n] = true zahl = zahl + 1 end
    end
    if zahl == 0 then return nil end
    return menge
end
M.Namensmenge = Namensmenge

-- Die Kennungen zu einer Blockliste: aus allem Gelernten, kurz wie lang.
local function GeblockteKennungen(eintrag)
    local menge = Namensmenge(eintrag.ausNamen)
    if not menge then return nil end
    local aus, zahl = {}, 0
    for _, karte in ipairs({BuffKarte() or {}, _G.SanaProfile
        and _G.SanaProfile["dauerbuffs"] or {}}) do
        for id in pairs(karte) do
            if not aus[id] and menge[Buffname(id) or ""] then
                aus[id] = true
                zahl = zahl + 1
            end
        end
    end
    if zahl == 0 then return nil end
    return aus
end
M.GeblockteKennungen = GeblockteKennungen

-------------------------------------------------
-- AUCH VON ANDEREN (0.103.0)
--
-- Gemeldet: "Dauerbuffs wie Mal der Wildnis können ja auch von einem
-- anderen Mitglied kommen; wenn ich jetzt den Filter 'nur eigene'
-- aktiviere, sehe ich diesen nicht -- da hätte ich gern noch eine
-- Möglichkeit."
--
-- "Nur eigene" ist der FILTERTEXT der Aurengruppe (HELPFUL|PLAYER) und
-- gilt für alles, was sie zeigt. Eine Ausnahme je Zauber kennt der
-- Text nicht. Aber ein Behälter trägt MEHRERE Gruppen
-- (Blizzard_CustomAuraContainer.lua, AddAuraGroup; die Reihenfolge ist
-- die der Anmeldung), und jede hat ihren eigenen Text:
--
--   Gruppe "buffs"       HELPFUL|PLAYER   alles Eigene, OHNE die Ausnahmen
--   Gruppe "buffsFremd"  HELPFUL          NUR die Ausnahmen, von jedem
--
-- Ein Ausnahme-Buff läuft also immer durch die zweite Gruppe, gleich
-- wer ihn gewirkt hat -- so steht er nie doppelt da.
--
-- Zurück: die Kennungen zu den Namen in "auchFremde", oder nil, wenn
-- der Indikator keine Ausnahmen hat (nicht "nur eigene", oder leer).
-------------------------------------------------
local GRUPPE_FREMD = "buffsFremd"

-------------------------------------------------
-- DIE EIGENEN ZAUBER (0.116.0): je Zauber eine eigene Gruppe im
-- Behälter des Buff-Indikators.
--
-- WARUM EINE GRUPPE JE ZAUBER. initializeFrame stattet einen Knopf aus,
-- BEVOR eine Aura darin steht, und welche es dann ist, bleibt im Kampf
-- geheim -- die Farbe muss also feststehen, bevor der Buff da ist. Ein
-- Behälter trägt aber mehrere Gruppen, jede mit eigenem Filter und
-- eigenem initializeFrame, und legt sie in EINER Flussauslegung aus:
-- geordnet nach layoutIndex, bei Gleichstand nach der Anmeldung
-- (Blizzard_CustomAuraContainer.lua:675-730). Fehlt ein Buff, ist
-- seine Gruppe leer und die nächsten rücken auf.
--
-- NAMEN, NICHT KENNUNGEN, wie bei der Blockliste: ein Buff hat je Rang
-- eine eigene Kennung. Die Kennungen kommen aus den gelernten Karten
-- und werden am stehenden Behälter nachgezogen.
-------------------------------------------------
local GRUPPE_UNTER = "buffsUnter"

local function NamenKennungen(menge)
    local ein = {}
    for _, karte in ipairs({BuffKarte() or {}, _G.SanaProfile
        and _G.SanaProfile["dauerbuffs"] or {}}) do
        for id in pairs(karte) do
            if menge[Buffname(id) or ""] then ein[id] = true end
        end
    end
    return ein
end

-- Die Kennungen EINES eigenen Zaubers. Immer eine Tabelle: eine leere
-- Einschlussliste heißt "zeige nichts", und das ist richtig, solange
-- der Zauber noch nicht gelernt ist.
local function UnterKennungen(eintrag, nummer)
    local u = I.AurenUnter(eintrag)[nummer]
    if not u then return {} end
    return NamenKennungen({[u.name] = true})
end
M.UnterKennungen = UnterKennungen

-- Die Kennungen ALLER eigenen Zauber -- die nimmt die Hauptgruppe
-- heraus, sonst stünde jeder doppelt da. nil: es gibt keine.
local function UnterAlle(eintrag)
    local liste = I.AurenUnter(eintrag)
    if #liste == 0 then return nil end
    local menge = {}
    for _, u in ipairs(liste) do menge[u.name] = true end
    return NamenKennungen(menge)
end

-- Zeigt der Indikator NUR seine eigenen Zauber?
local function NurUnter(eintrag)
    return type(eintrag) == "table" and eintrag.restBuffs == false
        and #I.AurenUnter(eintrag) > 0
end
M.NurUnter = NurUnter

local function FremdKennungen(eintrag)
    if type(eintrag) ~= "table" or eintrag.quelle ~= "aurenBuffs" then return nil end
    if eintrag.nurEigene == false then return nil end
    -- Nur die eigenen Zauber (0.116.0): dann auch keine Ausnahmen.
    if NurUnter(eintrag) then return nil end
    local menge = Namensmenge(eintrag.auchFremde)
    if not menge then return nil end
    -- NUR, WAS DIESER CHARAKTER SELBST WIRKEN KANN (0.160.0).
    --
    -- Gemeldet: auf dem Priester stand "Mal der Wildnis" trotz "Nur
    -- eigene" -- die Ausnahme stammte vom Druiden und steht im
    -- Template, also im Profil, das beide benutzen. Entschieden:
    --   "Nur eigene"            was der Charakter selbst gewirkt hat;
    --   "auch von anderen"      die Erweiterung: Dauerbuffs, die ICH
    --                           ZAUBERN KANN, müssen nicht von mir sein;
    --   "Nur eigene" aus        alles, von jedem.
    -- Eine Ausnahme für einen Buff, den dieser Charakter nicht im
    -- Zauberbuch hat, RUHT also: sie bleibt gespeichert (der Druide
    -- braucht sie) und wirkt hier nicht.
    --
    -- Ist das Buch nicht zu lesen (EigeneNamen = nil), wird NICHT
    -- gefiltert -- wie überall, wo nach den eigenen Namen gefragt wird.
    local eigene = M.EigeneNamen()
    if eigene then
        local bleibt, zahl = {}, 0
        for name in pairs(menge) do
            if eigene[name] then bleibt[name] = true zahl = zahl + 1 end
        end
        if zahl == 0 then return nil end
        menge = bleibt
    end
    local ein = {}
    for _, karte in ipairs({BuffKarte() or {}, _G.SanaProfile
        and _G.SanaProfile["dauerbuffs"] or {}}) do
        for id in pairs(karte) do
            if menge[Buffname(id) or ""] then ein[id] = true end
        end
    end
    return ein
end
M.FremdKennungen = FremdKennungen

-- Welche Ausnahmen dieses Indikators RUHEN, weil der Charakter den
-- Buff nicht wirken kann. Für Bericht und Oberfläche.
function M.FremdRuhend(eintrag)
    local ruhend = {}
    if type(eintrag) ~= "table" then return ruhend end
    local menge = Namensmenge(eintrag.auchFremde)
    local eigene = M.EigeneNamen()
    if not menge or not eigene then return ruhend end
    for name in pairs(menge) do
        if not eigene[name] then ruhend[#ruhend + 1] = name end
    end
    table.sort(ruhend)
    return ruhend
end

-- Hat sich geändert, was der Charakter wirken kann? Dann müssen die
-- Ausnahmen neu gerechnet werden. Gerufen bei SPELLS_CHANGED; baut nur
-- neu, wenn sich die Namen wirklich geändert haben -- das Ereignis
-- kommt beim Anmelden mehrfach.
local eigeneMerker = nil
function M.EigeneGeaendert()
    local eigene = M.EigeneNamen()
    local namen = {}
    for name in pairs(eigene or {}) do namen[#namen + 1] = name end
    table.sort(namen)
    local jetzt = eigene and table.concat(namen, "\n") or "?"
    if jetzt == eigeneMerker then return false end
    eigeneMerker = jetzt
    M.Anwenden()
    return true
end

-- Die gelernten Buffnamen, sortiert. nurDauer: nur die langen.
-------------------------------------------------
-- DIE NAMEN DER EIGENEN ZAUBER (0.116.1)
--
-- Gemeldet: "die Liste der filterbaren Buffs ist sehr lang, wir
-- sollten noch die Möglichkeit schaffen, auf die eigene Klasse zu
-- beschränken". Gelernt wird JEDER Buff, den Sana an irgendwem sieht --
-- nach einem Schlachtzug sind das die Buffs aller Klassen.
--
-- "Eigene Klasse" heißt hier: der Name steht im ZAUBERBUCH dieses
-- Charakters. Das Buch liest Klick/Klickzauber schon (dort belegt:
-- GetNumSpellBookSkillLines, GetSpellBookSkillLineInfo,
-- GetSpellBookItemInfo); von dort kommen die Kennungen, der blanke Name
-- dazu aus C_Spell.GetSpellName -- die Liste dort hängt den Rang an.
-- VERGLICHEN WERDEN NAMEN: ein Buff hat je Rang eine eigene Kennung,
-- und nicht jede Aura trägt die Kennung ihres Zaubers.
--
-- nil heißt "nicht zu sagen" (kein Zauberbuch, noch nichts geladen) --
-- dann wird NICHT gefiltert. Eine leere Liste, die niemand erklären
-- kann, wäre schlimmer als eine lange.
-------------------------------------------------
function M.EigeneNamen()
    local Z = S.klick
    if type(Z) ~= "table" or type(Z.Zauberliste) ~= "function" then return nil end
    -- "ziel" und nicht "gruppe": für die Gruppe gibt Klickzauber nur
    -- Zauber heraus, die auf Verbündete wirken, und ein reiner
    -- Selbstbuff fiele dabei durch. Für das Ziel gibt es alle.
    local liste = W.Ruf(Z.Zauberliste, "ziel")
    if type(liste) ~= "table" or #liste == 0 then return nil end
    local menge, zahl = {}, 0
    for _, z in ipairs(liste) do
        local n = Buffname(z.kennung)
        if n and not menge[n] then menge[n] = true zahl = zahl + 1 end
    end
    if zahl == 0 then return nil end
    return menge
end

function M.BuffNamen(nurDauer, nurEigene)
    local eigene = nurEigene and M.EigeneNamen() or nil
    local liste, drin = {}, {}
    local karten = {_G.SanaProfile and _G.SanaProfile["dauerbuffs"] or {}}
    if not nurDauer then karten[2] = BuffKarte() or {} end
    for _, karte in ipairs(karten) do
        for id in pairs(karte) do
            local n = Buffname(id)
            if n and not drin[n] and (not eigene or eigene[n]) then
                drin[n] = true
                liste[#liste + 1] = n
            end
        end
    end
    table.sort(liste)
    return liste
end

-- Steht dieser Name auf IRGENDEINER Blockliste? Dann muss ein neu
-- gelernter Rang die Filter neu bauen lassen.
local function IrgendwoGeblockt(name)
    local V = S.kern.vorlage
    if type(V) ~= "table" or type(V.Indikatoren) ~= "function"
        or type(V.ARTEN) ~= "table" then
        return false
    end
    for _, rahmen in ipairs(V.ARTEN) do
        for _, e in ipairs(W.Ruf(V.Indikatoren, rahmen) or {}) do
            if type(e) == "table" and e.art == "auren" then
                local menge = Namensmenge(e.ausNamen)
                if menge and menge[name] then return true end
                menge = Namensmenge(e.auchFremde)
                if menge and menge[name] then return true end
            end
        end
    end
    return false
end

local function AurenLesbar()
    local cs = C_Secrets
    if type(cs) == "table" and type(cs.ShouldAurasBeSecret) == "function" then
        local geheim = W.Ruf(cs.ShouldAurasBeSecret)
        if not W.Lesbar(geheim) then return false end
        return not geheim
    end
    return Kampf.Frei() and true or false
end

-- Die hilfreichen Auren EINER Einheit durchgehen. Gibt zurück, wie
-- viele Kennungen NEU gelernt wurden.
local function Lernen(einheit)
    if type(einheit) ~= "string" then return 0 end
    local cu = C_UnitAuras
    if type(cu) ~= "table" or type(cu.GetAuraDataByIndex) ~= "function" then
        return 0
    end
    if not AurenLesbar() then return 0 end
    local karte = DauerKarte()
    if not karte then return 0 end
    local alle = BuffKarte()
    local neu = 0
    for i = 1, 40 do
        local a = W.Ruf(cu.GetAuraDataByIndex, einheit, i, "HELPFUL")
        if type(a) ~= "table" then break end
        local id, dauer = a.spellId, a.duration
        if W.Lesbar(id) and W.Lesbar(dauer)
            and type(id) == "number" and type(dauer) == "number"
            and dauer >= DAUER_AB and not karte[id] then
            karte[id] = true
            neu = neu + 1
        end
        -- JEDER Buff für die Blockliste (0.102.0). Ein neuer zählt nur
        -- dann als "neu" (und baut die Filter um), wenn sein Name schon
        -- geblockt ist -- sonst ändert er an keinem Filter etwas.
        if alle and W.Lesbar(id) and type(id) == "number" and not alle[id] then
            alle[id] = true
            local name = Buffname(id)
            if name and IrgendwoGeblockt(name) then neu = neu + 1 end
        end
    end
    return neu
end
M.Lernen = Lernen

-- Zeigt dieser Rahmen irgendwo "nur Dauerbuffs"? Nur dann geht die
-- gelernte Liste in die Filter -- wer keinen solchen Indikator hat,
-- bekommt genau das Verhalten von vorher.
local function HatDauerIndikator(rahmen, ausser)
    local V = Vorlage()
    if type(V) ~= "table" or type(V.Indikatoren) ~= "function"
        or type(rahmen) ~= "string" then
        return false
    end
    for _, e in ipairs(V.Indikatoren(rahmen)) do
        if type(e) == "table" and e.art == "auren"
            and e.quelle == "aurenBuffs" and e.an ~= false
            and e.dauerbuffs == true
            and (not ausser or e.kennung ~= ausser.kennung) then
            return true
        end
    end
    return false
end

--
-- WAS EIN NACHBAR ZEIGT, LÄSST DER ALLGEMEINE WEG (0.94.5, 0.95.0).
-- Ein Buff-Indikator OHNE eigene Kennungen zeigt alle Buffs -- also
-- auch den, für den daneben ein eigener Indikator liegt. Darum schließt
-- er aus:
--
--   * die Kennungen aller ANDEREN eingeschalteten Buff-Indikatoren
--     desselben Rahmens, und
--   * die gelernten Dauerbuffs, wenn einer dieser Nachbarn "nur
--     Dauerbuffs" zeigt.
--
-- excludeSpellIDs ist auf hilfreichen Auren eines Gruppenmitglieds
-- erlaubt (Blizzard_AuraContainerUtil.lua:69-72: "Filtering helpful
-- spells on the active player / any group members ... is always
-- allowed").
local function NachbarKennungen(eintrag, rahmen)
    local V = Vorlage()
    if type(V) ~= "table" or type(V.Indikatoren) ~= "function"
        or type(rahmen) ~= "string" then
        return nil
    end
    local aus, zahl = {}, 0
    local function Dazu(ids)
        if type(ids) ~= "table" then return end
        for id in pairs(ids) do
            if not aus[id] then zahl = zahl + 1 end
            aus[id] = true
        end
    end
    for _, e in ipairs(V.Indikatoren(rahmen)) do
        if e ~= eintrag and type(e) == "table" and e.art == "auren"
            and e.quelle == "aurenBuffs" and e.an ~= false
            and e.kennung ~= eintrag.kennung then
            Dazu((Kennungen(e.kennungen)))
        end
    end
    if HatDauerIndikator(rahmen, eintrag) then Dazu(DauerKarte()) end
    if zahl == 0 then return nil end
    return aus, zahl
end
M.NachbarKennungen = NachbarKennungen

-- Liegt auf diesem Rahmen ein eingeschalteter Boss-Indikator? Dann
-- laesst der Debuff-Indikator die Boss-Debuffs aus -- sonst stuende
-- jeder doppelt, einmal gross und einmal in der Reihe.
local function HatBossIndikator(rahmen)
    local V = Vorlage()
    if type(V) ~= "table" or type(V.Indikatoren) ~= "function"
        or type(rahmen) ~= "string" then
        return false
    end
    for _, e in ipairs(V.Indikatoren(rahmen)) do
        if type(e) == "table" and e.art == "auren"
            and e.quelle == "aurenBoss" and e.an ~= false then
            return true
        end
    end
    return false
end
M.HatBossIndikator = HatBossIndikator

local function Filterkarte(eintrag, mitRichtlinie, rahmen)
    local karte = {}
    if eintrag.quelle == "aurenBuffs" then
        local ids = Kennungen(eintrag.kennungen)
        if eintrag.dauerbuffs == true then
            -- NUR DAUERBUFFS: die gelernten und, was von Hand dazu
            -- getippt ist. IMMER eine Tabelle, auch eine leere -- eine
            -- leere Einschlussliste heißt "zeige nichts", und genau das
            -- soll ein Dauerbuff-Indikator tun, solange nichts gelernt
            -- ist. Ohne Liste zeigte er ALLE Buffs: der gemeldete Fehler.
            local ein = {}
            for id in pairs(DauerKarte() or {}) do ein[id] = true end
            for id in pairs(ids or {}) do ein[id] = true end
            -- Die Blockliste nimmt aus der Einschlussliste heraus.
            for id in pairs(GeblockteKennungen(eintrag) or {}) do ein[id] = nil end
            karte.includeSpellIDs = ein
        elseif ids then
            local ein = {}
            for id in pairs(ids) do ein[id] = true end
            for id in pairs(GeblockteKennungen(eintrag) or {}) do ein[id] = nil end
            karte.includeSpellIDs = ein
        else
            -- Nachbarn UND Blockliste in einer Ausschlussliste.
            local aus = NachbarKennungen(eintrag, rahmen)
            local block = GeblockteKennungen(eintrag)
            if block then
                local beide = {}
                for id in pairs(aus or {}) do beide[id] = true end
                for id in pairs(block) do beide[id] = true end
                aus = beide
            end
            if aus then karte.excludeSpellIDs = aus end
        end
        -- Die Ausnahmen von "nur eigene" zeigt die ZWEITE Gruppe; hier
        -- kommen sie heraus, sonst stünde ein selbst gewirkter doppelt.
        local fremd = FremdKennungen(eintrag)
        if fremd and next(fremd) then
            if karte.includeSpellIDs then
                for id in pairs(fremd) do karte.includeSpellIDs[id] = nil end
            else
                local aus = {}
                for id in pairs(karte.excludeSpellIDs or {}) do aus[id] = true end
                for id in pairs(fremd) do aus[id] = true end
                karte.excludeSpellIDs = aus
            end
        end
        -- DIE EIGENEN ZAUBER (0.116.0) zeigt je eine eigene Gruppe;
        -- aus der Hauptgruppe kommen sie heraus. Und soll der
        -- Indikator NUR sie zeigen, bekommt die Hauptgruppe eine leere
        -- Einschlussliste -- "nichts zulassen".
        local unter = UnterAlle(eintrag)
        if unter then
            if eintrag.restBuffs == false then
                karte.includeSpellIDs = {}
                karte.excludeSpellIDs = nil
            elseif karte.includeSpellIDs then
                for id in pairs(unter) do karte.includeSpellIDs[id] = nil end
            else
                local aus = {}
                for id in pairs(karte.excludeSpellIDs or {}) do aus[id] = true end
                for id in pairs(unter) do aus[id] = true end
                karte.excludeSpellIDs = aus
            end
        end
    elseif eintrag.quelle == "aurenDebuffs" then
        local ids = Kennungen(eintrag.ausKennungen)
        if ids then karte.excludeSpellIDs = ids end
        if HatBossIndikator(rahmen) then karte.isBossAura = false end
    elseif eintrag.quelle == "aurenBoss" then
        karte.isBossAura = true
    elseif eintrag.quelle == "aurenDefensiv" or eintrag.quelle == "aurenExtern" then
        -- NICHTS: das Filterwort ist der ganze Filter. Ohne diesen
        -- Zweig fiele die Quelle in den der Entfernbaren und bekäme
        -- deren Arten -- eine Schadensreduktion hat keine Entfernart
        -- und erschiene nie.
    else
        -- Entfernbar. Die Richtlinie sagt "ich kann es wegnehmen", die
        -- Arten sagen "welche davon ich sehen will" -- zwei unabhängige
        -- UND-Bedingungen, siehe Kopfkommentar.
        if mitRichtlinie then
            karte.processedAuraType = AuraUtil.AuraUpdateChangedType.Dispel
        end
        karte.includeDispelTypes = (Entfernarten(eintrag))
    end
    return karte
end

-- Einen Behälter für genau diesen Eintrag anlegen.
local function BehaelterAnlegen(knopf, eintrag)
    local Ausstatten = Ausstatter(knopf.rahmen, eintrag.kennung, knopf)
    local eltern = (eintrag.ebene == "flaeche") and knopf.flaeche or knopf.ueber
    if type(eltern) ~= "table" then eltern = knopf.ueber end

    local ok, rahmen = pcall(CreateFrame, "AuraContainer", nil, eltern,
        "CustomAuraContainerTemplate")
    if not ok or type(rahmen) ~= "table" then return nil end

    local b = {
        rahmen = rahmen, knopf = knopf, kennung = eintrag.kennung,
        quelle = eintrag.quelle, eltern = eltern,
        -- Der Abdruck der baugebundenen Felder: ändert sich einer,
        -- muss der Behälter NEU entstehen (siehe BAUFELDER).
        abdruck = Abdruck(eintrag),
    }

    -- Die Verarbeitungsrichtlinie liefert je Aura Blizzards eigene
    -- Einordnung (None, Debuff, Buff, Dispel). Nur damit lässt sich
    -- processedAuraType filtern.
    --
    -- NICHT FÜR EINEN BUFF-INDIKATOR MIT EIGENER LISTE (0.95.2), siehe
    -- BrauchtRichtlinie.
    local hatRichtlinie = false
    if BrauchtRichtlinie(eintrag)
        and type(CustomAuraContainerAuraProcessingPolicy) == "table" then
        hatRichtlinie = pcall(rahmen.SetAuraProcessingPolicy, rahmen,
            CustomAuraContainerAuraProcessingPolicy.ProcessAura,
            { displayOnlyDispellableDebuffs = false })
    end
    b.richtlinie = hatRichtlinie and true or false

    local sorte = SORTE[eintrag.quelle]
    if sorte.platz then
        -- Ein Platz, weil ein Platz selbst verankerbar ist und damit
        -- eine FESTE Stelle bekommt -- eine Gruppe wäre Teil der
        -- gemeinsamen Flussauslegung und bemasste sich mit.
        local okPlatz, platz = pcall(rahmen.AddAuraSlot, rahmen, sorte.platz,
            Filtertext(eintrag),
            {
                initializeFrame = Ausstatten,
                candidateFilters = Filterkarte(eintrag, b.richtlinie, knopf.rahmen),
                sortMethod = AuraContainerSortMethod.UnitFrameDebuff,
            })
        if not okPlatz or type(platz) ~= "table" then return nil end
        b.platzname = sorte.platz
        b.platz = platz
    else
        local okGruppe = pcall(rahmen.AddAuraGroup, rahmen, sorte.gruppe,
            Filtertext(eintrag),
            {
                initializeFrame = Ausstatten,
                candidateFilters = Filterkarte(eintrag, b.richtlinie, knopf.rahmen),
                sortMethod = (eintrag.quelle == "aurenDebuffs"
                        or eintrag.quelle == "aurenBoss")
                    and AuraContainerSortMethod.UnitFrameDebuff
                    or AuraContainerSortMethod.Expiration,
                layout = Auslegung(eintrag),
            })
        if not okGruppe then return nil end
        b.gruppe = sorte.gruppe

        -- DIE ZWEITE GRUPPE für die Ausnahmen von "nur eigene"
        -- (0.103.0), an jedem Buff-Behälter und von Anfang an: eine
        -- Gruppe lässt sich später nicht nachmelden, ohne den Behälter
        -- neu zu bauen. Ohne Ausnahmen ist ihre Einschlussliste LEER --
        -- und das heißt "nichts zeigen".
        if eintrag.quelle == "aurenBuffs" then
            local okFremd = pcall(rahmen.AddAuraGroup, rahmen, GRUPPE_FREMD,
                AuraUtil.AuraFilters.Helpful,
                {
                    initializeFrame = Ausstatten,
                    candidateFilters = {includeSpellIDs = FremdKennungen(eintrag) or {}},
                    sortMethod = AuraContainerSortMethod.Expiration,
                    layout = Auslegung(eintrag),
                })
            if okFremd then b.gruppeFremd = GRUPPE_FREMD end

            -- JE EIGENEM ZAUBER EINE GRUPPE (0.116.0), in Listenfolge.
            -- EIN Knopf je Zauber: der Farbfleck sagt "der Buff ist
            -- da", und zwei gleiche nebeneinander sagten nichts mehr.
            b.unter = {}
            for nummer = 1, #I.AurenUnter(eintrag) do
                local name = GRUPPE_UNTER .. nummer
                local okUnter = pcall(rahmen.AddAuraGroup, rahmen, name,
                    Filtertext(eintrag),
                    {
                        initializeFrame = Ausstatter(knopf.rahmen,
                            eintrag.kennung, knopf, nummer),
                        candidateFilters = {includeSpellIDs =
                            UnterKennungen(eintrag, nummer)},
                        sortMethod = AuraContainerSortMethod.Expiration,
                        maxFrameCount = 1,
                        layout = Auslegung(eintrag, true),
                    })
                if okUnter then b.unter[#b.unter + 1] = {name = name, nummer = nummer} end
            end
        end
    end

    return b
end

-------------------------------------------------
-- Geometrie und Filter nachziehen
--
-- WAS DARAN UNBELEGT IST, und es steht auch im Bericht: der Behälter
-- trägt nach dem ersten AddAuraGroup
-- Enum.ForbiddenAspect.UntrustedLayoutScriptExecution
-- (Blizzard_CustomAuraContainer.lua:324), und der Platzrahmen ist sein
-- Kind. Laut Doku sperrt der Aspekt AUSLEGUNGSSKRIPTE (OnSizeChanged),
-- nicht SetPoint (ForbiddenAspectConstantsDocumentation.lua:16);
-- gemessen ist das nur in der Attrappe. Darum jeder Aufruf durch
-- W.Gelingt und das Ergebnis je Teil gemerkt: schlägt einer fehl, sagt
-- /sana auren welcher, statt dass die Seite stumm nichts tut.
--
-- KEIN EIGENER RAHMEN AM BEHAELTER, und darum auch nicht
-- DisableUntrustedLayoutScriptsTemplate: jeder Behälter ist ein KIND
-- von knopf.ueber (oder knopf.flaeche) und wird DARAN verankert, nicht
-- am Behälter eines anderen Indikators. Es gibt hier also keinen
-- Rahmen, der sich in den Aspekt einkaufen müsste.
-------------------------------------------------
local function Geometrie(b)
    local rahmen = b.rahmen
    local knopf = b.knopf
    if type(rahmen) ~= "table" or type(knopf) ~= "table" then return end
    local eintrag = Finden(knopf.rahmen, b.kennung)
    if type(eintrag) ~= "table" then return end

    local stand = {}
    b.nachgezogen = stand

    local anker = eintrag.anker
    if type(anker) ~= "string" then anker = "TOPLEFT" end
    local x = Zahl(eintrag.x, 0, -600, 600)
    local y = Zahl(eintrag.y, 0, -600, 600)
    local bezug = b.eltern or knopf.ueber

    if b.platz then
        -- Der Platz trägt die Geometrie, nicht der Behälter: er ist das
        -- Stück, das eine Aura zeigt, und ein Platz darf bemasst werden.
        -- Der Behälter selbst bleibt dort, wo er entstanden ist.
        local g = Zahl(eintrag.symbolGroesse,
            Vorgabe("symbolGroesse", 18), 8, 64)
        local platz = b.platz
        stand.platzMass = W.Gelingt(function()
            platz:SetSize(g, g)
            platz:ClearAllPoints()
            P.Punkt(platz, anker, bezug, anker, x, y)
        end)
    else
        -- a) Der Behälter: ein Punkt, nie SetSize -- er bemisst sich
        -- selbst. ClearAllPoints zuerst, sonst hängt er an zwei Punkten.
        --
        -- FUELLRICHTUNG (0.166.0): Rahmen/Indikator, I.AurenFluss. Der
        -- Client kann es selbst -- SetFlowLayoutGrowthDirection und
        -- SetFlowLayoutAnchorPoint
        -- (Blizzard_AuraContainerFlowLayout.lua:19 und :33); der
        -- Ankerpunkt MUSS mit: die Symbole hängen mit ihm am Behälter
        -- (AnchorUtil.lua, ApplyElementLayout), und nach links
        -- gefüllt lägen sie von TOPLEFT aus ausserhalb. Gesetzt wird
        -- IMMER beides -- eine abgewählte Richtung muss zurück.
        local g0 = Zahl(eintrag.symbolGroesse,
            Vorgabe("symbolGroesse", 18), 8, 64)
        local sx, sy, ecke, je, anders = I.AurenFluss(eintrag)
        local richtung = type(AnchorUtil) == "table" and AnchorUtil.FlowDirection
        local kann = type(richtung) == "table"
            and type(rahmen.SetFlowLayoutGrowthDirection) == "function"
            and type(rahmen.SetFlowLayoutAnchorPoint) == "function"
        if not kann then sx, sy, ecke, anders = 1, -1, "TOPLEFT", false end
        if kann then
            stand.richtung = W.Gelingt(rahmen.SetFlowLayoutGrowthDirection, rahmen,
                sx == -1 and richtung.Left or richtung.Right,
                sy == 1 and richtung.Up or richtung.Down)
            W.Gelingt(rahmen.SetFlowLayoutAnchorPoint, rahmen, ecke)
        end
        stand.versatz = W.Gelingt(function()
            rahmen:ClearAllPoints()
            if anders then
                local dx, dy = I.AurenFlussVersatz(anker, sx, sy, g0)
                P.Punkt(rahmen, ecke, bezug, anker, x + dx, y + dy)
            else
                P.Punkt(rahmen, anker, bezug, anker, x, y)
            end
        end)

        -- SENKRECHT (0.94.0): die Achse der Auslegung. Der Client legt
        -- die Gruppe selbst als Spalte aus
        -- (Blizzard_AuraContainerFlowLayout.lua:7, SetFlowLayoutAxis
        -- mit AnchorUtil.FlowLayoutAxis). Gesetzt werden BEIDE Werte --
        -- ein abgeschalteter Haken muss die Reihe zurückholen.
        local hoch = eintrag.senkrecht == true
        local achsen = type(AnchorUtil) == "table" and AnchorUtil.FlowLayoutAxis
        if type(achsen) == "table"
            and type(rahmen.SetFlowLayoutAxis) == "function" then
            local achse = hoch and achsen.Vertical or achsen.Horizontal
            if achse ~= nil then
                stand.achse = W.Gelingt(rahmen.SetFlowLayoutAxis, rahmen, achse)
            end
        end

        -- b) Zeilenbreite, damit die Symbole innerhalb des Knopfes
        -- umbrechen. Senkrecht ist die "Zeile" eine Spalte und bricht
        -- an der HÖHE des Knopfes.
        -- UMBRUCH NACH n SYMBOLEN (0.166.0) statt am Rand: n Symbole
        -- und n-1 Abstände, und ein halber Punkt Luft -- der Client
        -- bricht um, sobald die Reihe GRÖSSER wäre (AnchorUtil.lua,
        -- "nextLinePrimarySize > maximumLineSize").
        local breite = hoch and knopf:GetHeight() or knopf:GetWidth()
        if je > 0 then
            local abstand0 = Zahl(eintrag.abstand, Vorgabe("abstand", 2), 0, 20)
            breite = je * g0 + (je - 1) * abstand0 + 0.5
        end
        if type(breite) == "number" and breite >= 1
            and type(rahmen.SetFlowLayoutMaximumLineSize) == "function" then
            stand.zeilenbreite = W.Gelingt(rahmen.SetFlowLayoutMaximumLineSize,
                rahmen, breite)
        end

        stand.lage = W.Gelingt(rahmen.SetAuraGroupLayout, rahmen, b.gruppe,
            Auslegung(eintrag))
        if type(rahmen.SetAuraGroupFilterString) == "function" then
            stand.filtertext = W.Gelingt(rahmen.SetAuraGroupFilterString,
                rahmen, b.gruppe, Filtertext(eintrag))
        end
        local max = Zahl(eintrag.maxZahl, Vorgabe("maxZahl", 0), 0, 40)
        if type(rahmen.SetAuraGroupMaxFrameCount) == "function" then
            -- 0 heißt "unbegrenzt". Blizzard nimmt dafür nil -- eine 0
            -- wäre "zeige keinen einzigen".
            stand.hoechstzahl = W.Gelingt(rahmen.SetAuraGroupMaxFrameCount,
                rahmen, b.gruppe, (max > 0) and max or nil)
        end
        -- Die zweite Gruppe sieht aus wie die erste.
        if b.gruppeFremd then
            W.Gelingt(rahmen.SetAuraGroupLayout, rahmen, b.gruppeFremd,
                Auslegung(eintrag))
            if type(rahmen.SetAuraGroupMaxFrameCount) == "function" then
                W.Gelingt(rahmen.SetAuraGroupMaxFrameCount, rahmen,
                    b.gruppeFremd, (max > 0) and max or nil)
            end
        end
        for _, u in ipairs(b.unter or {}) do
            W.Gelingt(rahmen.SetAuraGroupLayout, rahmen, u.name,
                Auslegung(eintrag, true))
            if type(rahmen.SetAuraGroupFilterString) == "function" then
                W.Gelingt(rahmen.SetAuraGroupFilterString, rahmen, u.name,
                    Filtertext(eintrag))
            end
        end
    end

    -- c) Die Filterkarte. Je Teil der passende Setzer; sie laufen durch
    -- DIESELBEN Prüfer wie die Optionen von AddAuraGroup/AddAuraSlot
    -- (GetInboundAuraGroupLayoutOptions, GetInboundCandidateFilters),
    -- darum taugt Filterkarte() für beide Wege.
    local karte = Filterkarte(eintrag, b.richtlinie, knopf.rahmen)
    if b.platz then
        stand.filter = W.Gelingt(rahmen.SetAuraSlotCandidateFilters,
            rahmen, b.platzname, karte)
    else
        stand.filter = W.Gelingt(rahmen.SetAuraGroupCandidateFilters,
            rahmen, b.gruppe, karte)
        if b.gruppeFremd then
            local fremd = FremdKennungen(eintrag)
            W.Gelingt(rahmen.SetAuraGroupCandidateFilters, rahmen,
                b.gruppeFremd, {includeSpellIDs = fremd or {}})
            -- An nur, wenn es Ausnahmen gibt UND der Behälter an ist.
            b.fremdAn = (fremd ~= nil and next(fremd) ~= nil) or false
            pcall(rahmen.SetAuraGroupEnabled, rahmen, b.gruppeFremd,
                (b.an ~= false) and b.fremdAn)
        end
        -- Die Kennungen der eigenen Zauber WACHSEN: ein Rang, der
        -- gestern noch nicht gelernt war, gehört heute dazu.
        for _, u in ipairs(b.unter or {}) do
            W.Gelingt(rahmen.SetAuraGroupCandidateFilters, rahmen, u.name,
                {includeSpellIDs = UnterKennungen(eintrag, u.nummer)})
        end
    end
end

local function Schalten(b, an)
    local rahmen = b.rahmen
    local eintrag = Finden(b.knopf and b.knopf.rahmen, b.kennung)
    local will = (type(eintrag) == "table") and (eintrag.an ~= false) or false
    local wert = (an and will) and true or false
    b.an = wert
    if b.gruppe then
        pcall(rahmen.SetAuraGroupEnabled, rahmen, b.gruppe, wert)
        if b.gruppeFremd then
            pcall(rahmen.SetAuraGroupEnabled, rahmen, b.gruppeFremd,
                wert and (b.fremdAn == true))
        end
        for _, u in ipairs(b.unter or {}) do
            pcall(rahmen.SetAuraGroupEnabled, rahmen, u.name, wert)
        end
    elseif b.platzname then
        pcall(rahmen.SetAuraSlotEnabled, rahmen, b.platzname, wert)
    end
end

-- Einen Behälter stilllegen. Löschen kann WoW nicht; mehr als
-- abschalten ist nicht zu haben. KEIN Hide: der Behälter ist ein Kind
-- von knopf.ueber und erbt damit den Schutz des Knopfes -- Hide wäre im
-- Kampf gesperrt. Abgeschaltet hat er keine Aurenknöpfe und bemisst
-- sich auf nichts.
local function Stilllegen(b)
    Schalten(b, false)
    verwaist = verwaist + 1
end

-------------------------------------------------
-- Aufbauen: je Aurenindikator ein Behälter
--
-- Mehrfach ausführbar. Ein Behälter, der schon zur Kennung UND zur
-- Quelle passt, bleibt; ein Indikator, der verschwunden ist, wird
-- stillgelegt; eine Kennung, deren Quelle gewechselt hat, bekommt einen
-- neuen Behälter -- ein Teil lässt sich nicht umwidmen.
-------------------------------------------------
local function Aufbauen(knopf)
    if not M.Kann() then return 0 end

    local satz = behaelter[knopf]
    if not satz then
        satz = {}
        behaelter[knopf] = satz
        knopf.teile.auren = satz
    end

    local liste = Eintraege(knopf.rahmen)
    local gewuenscht = {}
    for _, e in ipairs(liste) do gewuenscht[e.kennung] = Abdruck(e) end

    -- Erst aufräumen: was nicht mehr gewünscht ist oder die Quelle
    -- gewechselt hat, geht weg. VOR dem Anlegen, damit eine Kennung mit
    -- neuer Quelle nicht am alten Behälter hängenbleibt.
    for kennung, b in pairs(satz) do
        if gewuenscht[kennung] ~= b.abdruck then
            Stilllegen(b)
            satz[kennung] = nil
        end
    end

    local zahl = 0
    for _, e in ipairs(liste) do
        local b = satz[e.kennung]
        if not b then
            b = BehaelterAnlegen(knopf, e)
            if b then satz[e.kennung] = b end
        end
        if b then
            zahl = zahl + 1
            Geometrie(b)
            -- Ein Knopf der Gruppenprobe zeigt erfundene Auren; seine
            -- Behälter bleiben aus, sonst lägen die echten Auren des
            -- Spielers darunter (siehe M.ScheinSchalten).
            Schalten(b, not knopf.schein)
            -- Die Einheit nachziehen: ein Behälter, der nach dem
            -- Kampf entsteht, hat sie noch nicht gesehen.
            local charakter = knopf.zustand and knopf.zustand.charakter
            if type(charakter) == "string" and b.charakter ~= charakter then
                if pcall(b.rahmen.SetUnit, b.rahmen, charakter) then
                    b.charakter = charakter
                end
            end
        end
    end
    return zahl
end
M.Aufbauen = Aufbauen

-------------------------------------------------
-- Ein- und Ausschalten aus der Einstellung
--
-- Verboten ist nur das ANLEGEN eines Behälters im Kampf. Ein- und
-- Ausschalten läuft in Blizzards eigenem Code und braucht kein
-- Aufschieben; das Anlegen in Aufbauen() tut es, darum geht M.Anwenden
-- über dieselbe Aufschiebung wie M.Anlegen.
-------------------------------------------------
local function Schluessel(knopf)
    return "auren:anlegen:" .. tostring(knopf:GetName())
end

function M.Anwenden(knopf)
    if knopf then
        Kampf.Aufschieben(Schluessel(knopf), function() Aufbauen(knopf) end)
        return
    end
    for k in pairs(K.alle or {}) do
        Kampf.Aufschieben(Schluessel(k), function() Aufbauen(k) end)
    end
    -- Knöpfe, die es in K.alle nicht (mehr) gibt, aber einen Behälter
    -- haben: auch die sollen nachziehen.
    for k in pairs(behaelter) do
        if not (K.alle and K.alle[k]) then
            Kampf.Aufschieben(Schluessel(k), function() Aufbauen(k) end)
        end
    end
end

-------------------------------------------------
-- Modulhaken
-------------------------------------------------
local function Anlegen(knopf)
    -- Rahmen/Knopf.lua ruft dies sofort auf, auch im Kampf -- der Knopf
    -- selbst darf im Kampf entstehen, ein Aurenbehälter nicht. Also
    -- durch Kern/Kampf, die eine Stelle, die aufschiebt.
    Kampf.Aufschieben(Schluessel(knopf), function()
        Aufbauen(knopf)
    end)
end

local function Auffrischen(knopf, charakter, was)
    -- Zuerst das Sieb: UNIT_HEALTH frischt alle Module auf, und zwar
    -- für jede Charakter in Sichtweite. Was uns nicht angeht, kostet
    -- hier nichts.
    if was ~= nil and was ~= "auren" and was ~= "groesse"
        and was ~= "indikatoren" then
        return
    end

    local satz = behaelter[knopf]
    if not satz or not next(satz) then
        -- Der Behälter konnte beim Anlegen nicht entstehen -- im Kampf
        -- ist das ein Lua-Fehler. Jetzt nachziehen.
        if not M.Kann() then return end
        Anlegen(knopf)
        satz = behaelter[knopf]
        if not satz then return end
    end

    if was == "groesse" or was == "indikatoren" then
        -- Der Knopf ist jetzt anders groß oder die Vorlage hat sich
        -- geändert: Geometrie, Zeilenbreite und gegebenenfalls neue
        -- Behälter. Alles das steckt in Aufbauen.
        Anlegen(knopf)
        return
    end

    -- Ein eigener Einheitenname, von uns gesetzt, nicht von der API --
    -- vergleichen ist hier erlaubt. SetUnit verlangt eine Zeichenkette
    -- und frischt selbst auf, darum nur bei Wechsel.
    --
    -- DERSELBE TOKEN, EIN ANDERER DAHINTER (0.137.2). Gemeldet: "wenn
    -- ich das Ziel wechsele bleibt die Debuffanzeige bestehen obwohl
    -- das neue Target den Debuff gar nicht hat", im Kampf. Der Token
    -- "target" bleibt beim Zielwechsel derselbe, SetUnit tut dann
    -- nichts (Blizzard_AuraContainer.lua:40-47: nur bei anderem Token),
    -- und UNIT_AURA feuert fuer den Wechsel nicht -- der Behaelter
    -- zeigte weiter die Auren des alten Ziels, bis am neuen eine Aura
    -- kam oder ging. Dafuer ist UpdateAllAuras da (:50-54: "Exposed to
    -- allow external events to trigger refreshes where needed (e.g.
    -- target changes)"). Es steht seit je in NOETIG; gerufen hat es
    -- niemand.
    --
    -- NUR OHNE "was": so ruft, wer sagt "hinter dem Token steht jemand
    -- anderes" (Ziel, Ziel des Ziels, Fokus, Ziel des Mitglieds, Boss)
    -- -- und K.Charakter beim Zuweisen. "auren" bleibt, was es war.
    if type(charakter) ~= "string" then return end
    for _, b in pairs(satz) do
        if b.charakter ~= charakter then
            if pcall(b.rahmen.SetUnit, b.rahmen, charakter) then
                b.charakter = charakter
            end
        elseif was == nil then
            pcall(b.rahmen.UpdateAllAuras, b.rahmen)
        end
    end
end

K.ModulAnmelden("auren", Anlegen, Auffrischen)

-- Die Behälter EINES Knopfes für die Gruppenprobe aus- und wieder
-- einschalten (0.98.0). Ein aufgefüllter Knopf steht auf "player" und
-- zeigte sonst dessen echte Auren unter den erfundenen. Durch
-- Kern/Kampf: schalten ist am geschützten Knopf im Kampf gesperrt.
function M.ScheinSchalten(knopf, schein)
    local satz = behaelter[knopf]
    if type(satz) ~= "table" then return false end
    Kampf.Aufschieben(Schluessel(knopf) .. ":schein", function()
        for _, b in pairs(satz) do Schalten(b, not schein) end
    end)
    return true
end

-------------------------------------------------
-- Die drei Quellen anmelden
--
-- Damit stehen sie in I.QUELLEN, in V.FELDER (Kern/Vorlage.lua zieht
-- sie nach) und im Katalog des Designers. "arten" nennt genau EINE
-- Art: so bietet der Designer sie nur für "auren" an, und umgekehrt
-- für "auren" nur sie -- ein Textindikator mit Quelle "aurenBuffs"
-- zeigte still nichts.
--
-- "fuellen" tut NICHTS, und das ist richtig: den Inhalt eines
-- Aurenindikators füllt der Behälter selbst, und in der Vorschau des
-- Designers ist er ein Raster aus Kästchen (Rahmen/Indikator.lua).
-- I.QuelleAnmelden verlangt die Funktion trotzdem -- eine Quelle ohne
-- sie wäre eine, die nie zum Zug kommt.
--
-- KEINE "ereignisse": der Behälter meldet sich für UNIT_AURA selbst an.
-------------------------------------------------
-------------------------------------------------
-- DIE DESIGNER-VORSCHAU ZEIGT DAS DISPELBILD (0.65.0)
--
-- Gemeldet: "hier moechte ich einen Testmodus der anzeigt wie Magie,
-- Krankheit, Fluch usw. auf dem Template aussehen wenn ein Debuff
-- anliegt."
--
-- BIS 0.64.0 STAND UEBER DIESER ANMELDUNG, "fuellen" tue nichts und
-- das sei richtig. Es war es auch -- solange die Vorschau ein Raster
-- grauer Kaestchen sein durfte. Fuer "Entfernbar" ist sie das jetzt
-- nicht mehr: dort haengt eine ARTFARBE und ein BILD daran, und beide
-- soll man einstellen koennen, ohne auf einen Schlachtzug zu warten.
--
-- DAS IST DIESELBE LUECKE WIE BEI DEN BALKEN IN 0.64.0, und derselbe
-- Grund: I.Fuellen gibt bei einer angemeldeten Quelle ab und kehrt
-- zurueck, noch vor allem anderen. Ein leeres "fuellen" schaltet die
-- Vorschau dieser Art damit still ab. Wer hier etwas sucht, suche
-- zuerst, ob die Quelle angemeldet ist -- nicht, ob Faerben die Art
-- kennt.
--
-- NUR "aurenEntfernbar". Buffs und Debuffs haben keine Art und keine
-- Artfarbe; ihr Raster grauer Kaestchen bleibt, wie es war.
--
-- EINDEUTIG UND NICHT DOPPELT: "auren" steht in I.NurVorschau, also
-- ueberspringt Module/Indikatoren.Aufbauen diese Art am echten Knopf
-- (Zeile 120-122 dort). Diese Funktion laeuft ausschliesslich in der
-- Designer-Vorschau; am echten Knopf faerbt Blizzard ueber
-- AddDispelTypeTexture.
-- Das Dispelbild EINER Art in das erste Kästchen eines Vorschauteils.
-- Herausgezogen (0.98.0), weil Module/Gruppenprobe dasselbe Bild mit
-- einer Art legt, die sie selbst bestimmt -- und es nicht eine zweite
-- Stelle geben soll, die weiß, wie ein Dispelbild aussieht.
local function DispelbildLegen(teil, eintrag, art)
    if type(teil) ~= "table" or type(eintrag) ~= "table" then return false end
    local vorrat = teil.kaestchen
    if type(vorrat) ~= "table" or not vorrat[1] then return false end
    local D = Dispelmodul()
    if not D or type(D.Datei) ~= "function" then return false end
    if type(art) ~= "string" or art == "" then art = "Magic" end

    local groesse = Zahl(eintrag.symbolGroesse,
        Vorgabe("symbolGroesse", 18), 8, 64)
    local pfad = D.Datei(art, groesse)
    if type(pfad) ~= "string" then return false end

    local k = vorrat[1]
    -- SetTexture ueberschreibt das SetColorTexture aus AurenStellen --
    -- eine Textur hat entweder eine Farbflaeche oder eine Datei, nicht
    -- beides. Darum muss die Scheitelfarbe danach gesetzt werden.
    W.Gelingt(k.SetTexture, k, pfad)
    if type(D.FarbeVon) == "function" then
        local r, g, b = D.FarbeVon(art)
        if r then W.Gelingt(k.SetVertexColor, k, r, g, b, 1) end
    end
    return true
end
M.DispelbildLegen = DispelbildLegen

local function VorschauFuellen(teil, eintrag, charakter)
    if type(teil) ~= "table" then return end
    if type(eintrag) ~= "table" then return end
    if eintrag.quelle ~= "aurenEntfernbar" then return end

    -- WELCHE ART: das sagt Module/Dispelprobe, nicht diese Datei. Der
    -- Zustand gehoert dorthin, wo "die Entfernarten sehen" zu Hause
    -- ist; hier zu entscheiden hiesse, ihn zweimal zu fuehren.
    local P = S.module and S.module.dispelprobe
    local art = nil
    if P and type(P.VorschauArt) == "function" then
        art = W.Ruf(P.VorschauArt, eintrag)
    end
    DispelbildLegen(teil, eintrag, art)
end

local function AnmeldenQuellen()
    if type(I) ~= "table" or type(I.QuelleAnmelden) ~= "function" then
        return 0
    end
    local zahl = 0
    for _, name in ipairs(QUELLEN) do
        if I.QuelleAnmelden(name, {
            beispiel = SORTE[name].name,
            arten = {["auren"] = true},
            fuellen = VorschauFuellen,
        }) then
            zahl = zahl + 1
        end
    end
    return zahl
end
AnmeldenQuellen()

-------------------------------------------------
-- Die Vorgabe-Indikatoren, GENAU EINMAL
--
-- Kern/Vorlage.lua löst dasselbe Problem mit dem Merker "eingerichtet"
-- je Vorlage: wer alles gelöscht hat, soll es beim nächsten Laden nicht
-- zurückbekommen. Hier derselbe Gedanke mit einem eigenen Merker, denn
-- eine Datenbank aus 0.19.0 hat ihre Vorlagen längst eingerichtet --
-- und dort wären die drei Auren-Indikatoren nie entstanden.
--
-- DER MERKER LIEGT IN DER VORLAGE und nicht in einem Abschnitt je
-- Rahmen: er ist eine Aussage über die Indikatorenliste, und die liegt
-- unter SanaDB["vorlagen"][<art>]. Ein Abschnitt "auren" gibt es seit
-- 0.20.0 nicht mehr -- siehe Kern/Speicher.lua.
--
-- NICHT IN "gruppenziel": der kleine Zielknopf ist 60 x 20 groß, drei
-- Aurenanzeigen darauf wären keine Anzeige, sondern eine Verdeckung.
-- Wer sie dort will, legt sie aus dem Katalog.
--
-- NICHT IN EINE GEERBTE VORLAGE: V.Hinzufuegen verweigert dort, und
-- V.Holen gibt die Tabelle der QUELLE zurück -- der Merker läge dann
-- am falschen Ort. Die Quelle bekommt ihre drei selbst.
--
-- DIE VORGABEN SIND DIE LAGE AUS 0.19.0, so genau wie es geht: ein
-- Behälter bei TOPLEFT 2,-14, darin die eigenen Stärkungen in Zeile 1
-- und die Schwächungen in Zeile 2 (forceNewLine, also 18 + 2 tiefer),
-- und der Platz in der Mitte mit 22. Nach dem Laden sieht es damit aus
-- wie vorher, obwohl keine Daten gewandert sind.
-------------------------------------------------
local VORGABEN = {
    {kennung = "aurenbuffs", quelle = "aurenBuffs",
     anker = "TOPLEFT", x = 2, y = -14, symbolGroesse = 18, abstand = 2},
    {kennung = "aurendebuffs", quelle = "aurenDebuffs",
     anker = "TOPLEFT", x = 2, y = -34, symbolGroesse = 18, abstand = 2},
    {kennung = "aurenentfernbar", quelle = "aurenEntfernbar",
     anker = "CENTER", x = 0, y = 0, symbolGroesse = 22},
}
M.VORGABEN = VORGABEN

local function VorgabeLegen()
    local V = Vorlage()
    if type(V) ~= "table" or type(V.Hinzufuegen) ~= "function" then
        return 0
    end
    if type(V.ARTEN) ~= "table" then return 0 end
    local gelegt = 0
    for _, art in ipairs(V.ARTEN) do
        if art ~= "gruppenziel"
            and not (type(V.Geerbt) == "function" and V.Geerbt(art)) then
            local v = W.Ruf(V.Holen, art)
            if type(v) == "table" and v["aurenGelegt"] ~= true then
                -- Der Merker fällt, BEVOR hinzugefügt wird: schlägt das
                -- Anlegen fehl, soll es nicht bei jedem Laden erneut
                -- versucht werden.
                v["aurenGelegt"] = true
                for _, vorgabe in ipairs(VORGABEN) do
                    if not (type(V.Finden) == "function"
                            and V.Finden(art, vorgabe.kennung)) then
                        local e = {art = "auren", ebene = "ueber", an = true}
                        for name, wert in pairs(vorgabe) do e[name] = wert end
                        if W.Gelingt(V.Hinzufuegen, art, e) then
                            gelegt = gelegt + 1
                        end
                    end
                end
            end
        end
    end
    return gelegt
end
M.VorgabeLegen = VorgabeLegen

-------------------------------------------------
-- Hörer auf Vorlagenänderungen
--
-- Module/Indikatoren.lua hat einen eigenen und baut dort die vier alten
-- Arten neu. Die fünfte gehört hierher: nur dieses Modul weiß, dass
-- ein Behälter nicht zu löschen ist und darum nicht einfach neu gebaut
-- werden darf.
-------------------------------------------------
-- GEERBTE VORLAGEN ZIEHEN MIT. V.Geaendert meldet die Art, in der
-- geschrieben wurde -- und das ist immer die QUELLE (V.Setzen
-- verweigert auf einem Erben). Ein Knopf, dessen Rahmen die Vorlage von
-- dieser Art erbt, zeigt also dieselbe Liste und muss mit. Gefragt wird
-- V.Quelle, dieselbe Auflistung, durch die V.Holen geht -- eine zweite
-- Rechnung hier liefe auseinander.
local function Vorlagenwechsel(art)
    local V = Vorlage()
    for knopf in pairs(K.alle or {}) do
        local meine = knopf.rahmen
        if type(V) == "table" and type(V.Quelle) == "function" then
            meine = V.Quelle(knopf.rahmen)
        end
        if art == nil or knopf.rahmen == art or meine == art then
            Kampf.Aufschieben(Schluessel(knopf), function() Aufbauen(knopf) end)
        end
    end
end

local horcht = false

local function HorchenAnmelden()
    if horcht then return true end
    local V = Vorlage()
    if type(V) ~= "table" or type(V.Horchen) ~= "function" then return false end
    if not W.Gelingt(V.Horchen, Vorlagenwechsel) then return false end
    horcht = true
    return true
end
HorchenAnmelden()

-- Erst zu PLAYER_LOGIN: vorher gibt es SanaDB nicht, und
-- Kern/Vorlage.lua richtet seine Listen ebenfalls erst dort.
--
-- UND DAS LERNEN DER DAUERBUFFS (0.95.0): UNIT_AURA für jede Einheit,
-- die an einem Sana-Knopf steht, dazu der Spieler beim Anmelden und
-- nach jedem Kampf. Höchstens einmal je Sekunde und Einheit -- gelesen
-- wird nur außerhalb des Kampfes, und dort drängt nichts. Lernt ein
-- Lauf etwas Neues, ziehen alle Behälter ihre Filter nach.
--
-- WAS DIE DROSSEL VERSCHLUCKT, WIRD NACHGELESEN (0.168.24). Gemeldet:
-- "wenn ich einen fremden Ausdauerbuff überschreibe, wird er nicht
-- angezeigt -- der alte müsste vorher beendet werden?" Beim
-- Überschreiben kommen zwei UNIT_AURA kurz nacheinander (der alte geht,
-- der neue kommt). Das erste las, das zweite fiel in die Sekunde und
-- wurde VERWORFEN -- ein Buff, dessen Kennung Sana noch nicht kannte,
-- blieb ungelernt und damit unsichtbar, bis das nächste UNIT_AURA
-- dieser Einheit kam. Ohne den alten Buff kam nur EIN Ereignis, und es
-- ging. Jetzt merkt sich die Drossel die Einheit und liest nach, sobald
-- die Sekunde um ist -- ein OnUpdate nur für diese Zeit, kein C_Timer.
local zuletzt = {}
local nachlesen = {}
local lauscher = CreateFrame("Frame")
local LernenUndNachziehen
local function Nachlesen()
    local jetzt = W.Zahl(W.Ruf(GetTime)) or 0
    local faellig = nil
    for einheit in pairs(nachlesen) do
        if not zuletzt[einheit] or jetzt - zuletzt[einheit] >= 1 then
            faellig = faellig or {}
            faellig[#faellig + 1] = einheit
        end
    end
    for _, einheit in ipairs(faellig or {}) do
        nachlesen[einheit] = nil
        LernenUndNachziehen(einheit)
    end
    if next(nachlesen) == nil then lauscher:SetScript("OnUpdate", nil) end
end
M.Nachlesen = Nachlesen
LernenUndNachziehen = function(einheit)
    if not W.Lesbar(einheit) or type(einheit) ~= "string" then return 0 end
    local jetzt = W.Zahl(W.Ruf(GetTime)) or 0
    if zuletzt[einheit] and jetzt - zuletzt[einheit] < 1 then
        if not nachlesen[einheit] then
            nachlesen[einheit] = true
            lauscher:SetScript("OnUpdate", Nachlesen)
        end
        return 0
    end
    zuletzt[einheit] = jetzt
    nachlesen[einheit] = nil
    local neu = Lernen(einheit)
    if neu > 0 then M.Anwenden() end
    return neu
end
M.LernenUndNachziehen = LernenUndNachziehen

lauscher:RegisterEvent("PLAYER_LOGIN")
for _, name in ipairs({"UNIT_AURA", "PLAYER_REGEN_ENABLED",
    "PLAYER_ENTERING_WORLD"}) do
    local kann = S.kern.kann
    if type(kann) ~= "table" or type(kann.EreignisGilt) ~= "function"
        or W.Bool(W.Ruf(kann.EreignisGilt, name), false) then
        W.Gelingt(lauscher.RegisterEvent, lauscher, name)
    end
end
lauscher:SetScript("OnEvent", function(_, ereignis, einheit)
    if ereignis == "PLAYER_LOGIN" then
        HorchenAnmelden()
        VorgabeLegen()
        return
    end
    if ereignis == "UNIT_AURA" then
        if not W.Lesbar(einheit) or type(einheit) ~= "string" then return end
        if einheit ~= "player"
            and #(K.AlleZuEinheit and K.AlleZuEinheit(einheit) or {}) == 0 then
            return
        end
        LernenUndNachziehen(einheit)
        return
    end
    LernenUndNachziehen("player")
end)

-------------------------------------------------
-- Bericht für die Fehlersuche
--
-- Senkrechte Striche werden verdoppelt: ein einzelnes "|R" beendet im
-- Chat eine Farbe, aus "HARMFUL|RAID" wird sonst "HARMFULAID".
-------------------------------------------------
local function Sicher(text)
    return (tostring(text):gsub("|", "||"))
end

function M.Bericht(rahmen)
    local zeilen = {}
    local function zeile(s) zeilen[#zeilen + 1] = s end

    local r = rahmen
    if type(r) ~= "string" or r == "" then
        local Sp = S.kern.speicher
        r = (type(Sp) == "table" and Sp.RAHMEN_VORGABE) or "gruppe"
    end

    -- DIE FASSUNG ZUERST. Ohne sie ist einem Bericht nicht
    -- anzusehen, ob er von der eben ausgelieferten Fassung stammt --
    -- und genau daran ist in dieser Runde eine Messung verlorenge-
    -- gangen.
    zeile(tostring(S.NAME) .. " " .. tostring(S.VERSION or "?")
        .. "   Rahmen: " .. tostring(r))
    zeile("Behälter möglich: " .. tostring(M.Kann()))

    local geheim = nil
    if type(C_Secrets) == "table" then
        geheim = W.Ruf(C_Secrets.ShouldAurasBeSecret)
    end
    zeile("Auren gerade geheim: " .. tostring(geheim))

    zeile("Dispelbilder-Modul: " .. (Dispelmodul() and "da" or "fehlt"))

    -- WAS BEIM LETZTEN KNOPFBAU ANKAM (0.72.1). Ohne diese zwei
    -- Zeilen steht man vor einer leeren Anzeige und muss raten -- und
    -- genau so kam der Fehlerbericht: "weder Symbol noch overlay,
    -- nichts erscheint im echten Kampf".
    --
    -- "abgewiesen" heisst: der Ruf hat geworfen, und dann ist der
    -- Aurenknopf unfertig. "angenommen" heisst NUR, dass der Ruf
    -- durchging -- ob Blizzard danach wirklich zeichnet, haengt an
    -- der FORM der Bildkarte, und eine falsche Form wird angenommen
    -- und zeichnet nichts (Module/Dispelbilder.D.Karte). Darum steht
    -- die Form eine Zeile darunter.
    -- ZUERST DIE FRAGE, DIE ALLES ANDERE ENTSCHEIDET: hat Blizzard je
    -- einen Aurenknopf gebaut? Eine 0 heisst, dass keine einzige
    -- entfernbare Aura je bis hierher kam -- dann ist an der Textur
    -- nichts zu holen.
    zeile("Aurenknoepfe gebaut: " .. tostring(M.gerufen or 0)
        .. (((M.gerufen or 0) == 0)
            and "  <- KEINER. Dann liegt es nicht an der Textur,"
                .. " sondern am Filter, am Behaelter oder an der Einheit."
            or ("  (zuletzt: " .. tostring(M.letzteKennung or "?") .. ")")))
    if (M.ohneEintrag or 0) > 0 then
        zeile("  davon ohne Eintrag abgebrochen: " .. M.ohneEintrag
            .. " -- der Knopf kam an, Sana fand seine Einstellung nicht")
    end
    zeile("Dispelstil: " .. tostring(M.dispelStil or "bilder")
        .. ((M.dispelStil == "eingefaerbt")
            and "  (eigene Flaeche, Blizzard faerbt -- wie der Vorgänger)"
            or "  (Bildkarte; /" .. tostring(S.BEFEHL)
                .. " dispel stil schaltet um)"))
    zeile("letzter Rand: " .. tostring(M.letzterRand or "noch keiner"))
    zeile("letzte Flut: " .. tostring(M.letzteFlut or "keine gebaut"))
    local D = Dispelmodul()
    if D and type(D.Karte) == "function" then
        local k = D.Karte(18)
        local arten, fremd = 0, nil
        for art, e in pairs(type(k) == "table" and k or {}) do
            arten = arten + 1
            for feld in pairs(type(e) == "table" and e or {}) do
                if feld ~= "asset" then fremd = tostring(feld) end
            end
            if art then end
        end
        zeile("Bildkarte: " .. arten .. " Arten, Form "
            .. (fremd and ("FALSCH -- fremdes Feld " .. fremd
                .. " (sie wird angenommen und zeichnet nichts)")
                or "nur asset, wie belegt"))

        -- DER PFAD IM KLARTEXT (0.72.5), und zwar der ERSTE, den die
        -- Karte wirklich traegt.
        --
        -- Zwei Fragen auf einmal: traegt er noch eine Dateiendung
        -- (dann wird die Karte angenommen und zeichnet nichts,
        -- Begruendung in Module/Dispelbilder.KartenPfad) -- und
        -- LAEUFT UEBERHAUPT DIE FASSUNG, DIE ICH GERADE AUSGELIEFERT
        -- HABE? Zweimal stand derselbe Bericht da, und es war nicht
        -- zu unterscheiden, ob die Korrektur nicht wirkt oder nur
        -- nicht geladen ist. Ein Bericht, der das offenlaesst, kostet
        -- eine ganze Runde.
        local beispiel = type(k) == "table" and k["Magic"]
        beispiel = type(beispiel) == "table" and beispiel.asset or nil
        if type(beispiel) == "string" then
            zeile("  Pfad: " .. beispiel
                .. (beispiel:match("%.tga$")
                    and "  <- MIT ENDUNG, das zeichnet nicht"
                    or "  (ohne Endung, richtig)"))
        end
    end

    -- Die Indikatoren der Vorlage: DAS ist jetzt die Einstellung.
    local liste = Eintraege(r)
    zeile("Aurenindikatoren in der Vorlage: " .. #liste)
    for _, e in ipairs(liste) do
        local sorte = SORTE[e.quelle]
        local text = string.format("  %s (%s) %s %s,%s Groesse %s%s",
            tostring(e.kennung), tostring(sorte and sorte.name or e.quelle),
            tostring(e.anker), tostring(e.x), tostring(e.y),
            tostring(e.symbolGroesse), (e.an == false) and " [aus]" or "")
        zeile(text)
        if e.quelle == "aurenBuffs" then
            local _, zahl = Kennungen(e.kennungen)
            zeile("    Filter " .. Sicher(Filtertext(e))
                .. ", Kennungen: " .. zahl)
        elseif e.quelle == "aurenDebuffs" then
            local _, zahl = Kennungen(e.ausKennungen)
            zeile("    Filter " .. Sicher(Filtertext(e))
                .. ", ausgeblendete Kennungen: " .. zahl)
        elseif e.quelle == "aurenBoss" then
            zeile("    Filter " .. Sicher(Filtertext(e)) .. ", isBossAura = true")
        elseif e.quelle == "aurenDefensiv" or e.quelle == "aurenExtern" then
            zeile("    Filter " .. Sicher(Filtertext(e)))
        else
            local karte, zahl = Entfernarten(e)
            local arten = {}
            for _, schluessel in ipairs(DISPELSCHLUESSEL) do
                if karte[schluessel] then arten[#arten + 1] = schluessel end
            end
            zeile("    Entfernarten (" .. zahl .. "): "
                .. (zahl > 0 and table.concat(arten, ", ")
                    or "keine -- der Platz zeigt nichts"))
        end
    end

    if not M.Kann() then
        zeile("ohne Aurenbehälter zeigt dieses Modul nichts an")
        return zeilen
    end

    local knoepfe, gezaehlt = 0, 0
    for _, satz in pairs(behaelter) do
        knoepfe = knoepfe + 1
        for _ in pairs(satz) do gezaehlt = gezaehlt + 1 end
    end
    zeile("Knöpfe mit Behältern: " .. knoepfe
        .. ", Behälter: " .. gezaehlt .. ", verwaist: " .. verwaist)

    -- Ein Knopf steht für alle: sie werden gleich gebaut. Was
    -- Geometrie() beim letzten Aufbauen nachziehen KONNTE, ist die
    -- Zeile, um die es hier geht -- der Behälter trägt nach der ersten
    -- Gruppe einen Aspekt, der laut Doku nur Auslegungsskripte sperrt.
    -- Steht hier ein "nein", sperrt er mehr.
    for _, satz in pairs(behaelter) do
        for kennung, b in pairs(satz) do
            zeile("Behälter " .. tostring(kennung) .. ": "
                .. (b.gruppe and ("Gruppe " .. b.gruppe)
                    or ("Platz " .. tostring(b.platzname)))
                .. ", Richtlinie " .. tostring(b.richtlinie)
                .. ", an " .. tostring(b.an))
            local stand = b.nachgezogen
            if type(stand) ~= "table" then
                zeile("  nachgezogen: noch kein Aufbauen gelaufen")
            else
                local gut, schlecht = {}, {}
                for _, name in ipairs({"versatz", "achse", "zeilenbreite", "lage",
                    "filtertext", "hoechstzahl", "platzMass", "filter"}) do
                    if stand[name] == true then gut[#gut + 1] = name
                    elseif stand[name] == false then schlecht[#schlecht + 1] = name end
                end
                zeile("  nachgezogen: "
                    .. (#gut > 0 and table.concat(gut, ", ") or "nichts"))
                if #schlecht > 0 then
                    zeile("  |cffff4040fehlgeschlagen:|r "
                        .. table.concat(schlecht, ", "))
                end
            end
        end
        break
    end

    zeile("Schwächungszauber nach Kennung auf Verbündeten: nicht baubar")
    return zeilen
end
