--[[
Klick-Zaubern -- je Rahmen eine eigene Liste, ohne einen einzigen
sicheren Schnipsel.

Bis 0.11.0 war die Belegung GLOBAL und wurde gar nicht gespeichert:
eine modullokale Tabelle "belegung", zwei Vorgabezeilen darin, keine
Oberfläche. Der Nutzer hat es deutlich gesagt: "jetzt die klick-zauber
auch hier muss jeder Frame mit einer eigenen Liste konfigurierbar
sein". Seit 0.12.0 liegt die Liste darum unter

    SanaDB["rahmen"][<rahmen>]["klick"]["liste"]

und jeder Knopf bekommt die Liste SEINES Rahmens (knopf.rahmen).

EINE WANDERUNG BRAUCHT ES NICHT. Die alte Belegung stand nie in SanaDB
-- sie war eine Tabelle im Dateigültigkeitsbereich und beim Ausloggen
weg. Es gibt also keinen alten Schlüssel, der umzuziehen wäre, und wer
hier nach einer Wanderung sucht, sucht umsonst.

WIE EIN ZAUBER GEWIRKT WIRD: ÜBER MAKROTEXT, NICHT type="spell"
================================================================
    type<N>      = "macro"
    macrotext<N> = "/cast [@mouseover,nodead] <Zaubername>\n/stopspelltarget"

Das ist der Weg aus dem eigenen Vorgänger;
im Vorbild
gab es ihn nicht. Zwei Gründe stehen dort im Kommentar:

  * type="spell" ruft CastSpellByName(spell, unit)
    (Blizzard_FrameXML/SecureTemplates.lua:396-405). Trifft der Zauber
    sein Ziel nicht -- zu weit weg, ungültig --, bleibt der Zeiger in
    der Zielauswahl stehen ("blaue leuchtende Hand"). Der Vorgänger nennt
    das wörtlich den Grund, es NICHT zu nehmen.
  * /stopspelltarget bricht genau diese Zielauswahl ab.

Die Einheit ist @mouseover auf BEIDEN Clients. Im Vorgänger hängt das an
isRetail, und isRetail = isForever or ...
-- auf Forever ist es also @mouseover, und dort läuft der Vorgänger.

GESPEICHERT WIRD DIE KENNUNG, GEWIRKT WIRD ÜBER DEN NAMEN
=========================================================
ZU DEN ZEILENNUMMERN HIER: sie sind die des FOREVER-Baums (1.60.1).
SecureTemplates.lua und SecureTemplates.xml tragen die zitierten
Stellen in beiden Bäumen wortgleich (retail 12.1.5: dieselben Zeilen
in der XML, :90 für "alt-"..prefix); die Dokudateien stehen in retail
an anderen Zeilen, aber mit demselben Inhalt
(GetSpellInfo :375, SpellInfo :1109, GetOverrideSpell :165,
GetStringFromModifiers :63). Nachgesehen wurde in beiden.

C_Spell.GetSpellInfo(spellIdentifier) ist MayReturnNothing
(Blizzard_APIDocumentationGenerated/SpellDocumentation.lua:399-414) und
gibt EINE Tabelle SpellInfo mit dem Feld name (:1166-1178), nicht
mehrere Werte. Es ist zugleich die einzige Existenzprüfung, die es für
eine Zauberkennung gibt -- darum W.Ruf davor und "nichts zurück" heißt
"diesen Zauber gibt es hier nicht".

Gespeichert wird die KENNUNG: sie ist eindeutig und prüfbar, ein Name
nicht (zwei Zauber dürfen gleich heißen, und er ist sprachabhängig).
In den Makrotext geht der NAME: in der Doku des Arguments steht
wörtlich "Spell ID, name, name(subtext), or link; Using name will
always check for an override on that spell" -- ein ersetzender Zauber
wird damit mitaufgelöst. C_Spell.GetOverrideSpell(id) (:189-203) gibt
die ersetzende Kennung oder die hineingegebene zurück; das benutzt nur
die ANZEIGE ("-> Ersatzname"), nie der Makrotext.

BLIZZARDS EIGENER KLICK-HANDLER LIEGT VOR UNSEREN ATTRIBUTEN
============================================================
Das ist eine echte Grenze dieses Entwurfs, und sie wird benannt statt
umgangen -- Blizzards Handler ist geschützt.

SecureUnitButtonTemplate setzt
<OnClick function="SecureUnitButton_OnClick"/>
(Blizzard_FrameXML/SecureTemplates.xml:21-25), und Sanas Knopf erbt die
Vorlage (Rahmen/Knopf.xml). SecureUnitButton_OnClick
(SecureTemplates.lua:841-875) fragt ZUERST
C_ClickBindings.GetBindingType(button, modifiers):

  * Spell, Macro oder PetAction -> ExecuteBinding und return. Unsere
    Attribute kommen für diese Taste+Zusatztaste NIE zum Zug.
  * ist unser type "target", "menu" oder "togglemenu" und die Antwort
    None -> der Klick tut gar nichts:
        local expectBinding = type == "target" or type == "menu"
            or type == "togglemenu"
        if expectBinding and bindingType == Enum.ClickBindingType.None
            then return end
  * alles andere geht normal über SecureButton_GetModifiedAttribute.

/sana klick listet darum die Bindungen des Spielers mit auf und sagt
den Satz dazu. Sana ÄNDERT daran nichts.

TASTEN UND VORSÄTZE SIND BELEGT, NICHT GERATEN
==============================================
SecureTemplates.lua:96-117 (SecureButton_GetButtonSuffix):
LeftButton -> "1", RightButton -> "2", MiddleButton -> "3",
Button4..Button31 -> "4".."31".

SecureTemplates.lua:70-93 (SecureButton_GetModifierPrefix) baut den
Vorsatz, indem erst "shift-", dann "ctrl-", dann "alt-" VORANGESTELLT
wird. Die gültige Folge ist damit genau "alt-ctrl-shift-"; jede andere
Reihenfolge trifft nie zu. Der Vorgänger hat dieselbe Folge,
unabhängig davon entstanden -- zwei
Belege.

ERST LÖSCHEN, DANN SETZEN -- UND ZWAR GENAU DAS, WAS DASTAND
============================================================
Eine Zeile, die der Nutzer entfernt, muss ihr Attribut verlieren.
Sonst bleibt sie als Altlast am Knopf stehen und löst weiter aus --
genau die Falle, die auch im Vorgänger kommentiert ist. Darum merkt sich
jeder Knopf in knopf._sanaKlick die Attributnamen, die er zuletzt
bekommen hat, und beim nächsten Anwenden werden genau DIESE geleert.

Nicht stumpf 8 Vorsätze x 5 Tasten x 3 Namen auf jedem der 40 Knöpfe
auf nil setzen: das wären 4800 SetAttribute je Anwenden, und jedes
davon ist im Kampf verboten.

SetAttribute auf einem geschützten Knopf ist im Kampf gesperrt. Alles
läuft darum über Kern/Kampf.Aufschieben.

WAS HIER ABSICHTLICH FEHLT
==========================
Kluge Wiederbelebung, Immer-Zielen, Gegenstandsplätze, Mausrad und
Tastatur als Auslöser, Export/Import, Profile je Spezialisierung. Der
Vorgänger hat das; verlangt war es nicht, und "nicht unnötig
verkomplizieren" gilt. Auch die pcall-Hülle um SetAttribute aus dem
Vorgänger fehlt: die gibt es dort nur, weil die Knöpfe des Vorbilds
_onattributechanged-Schnipsel tragen. Sana hat keine Schnipsel.
]]
local _, S = ...
local Z = {}
S.klick = Z

local K = S.rahmen.knopf
local W = S.kern.werte
local Sp = S.kern.speicher
local Kampf = S.kern.kampf
local Kann = S.kern.kann

-------------------------------------------------
-- Was angeboten wird
--
-- Alle drei Listen tragen {wert =, text =} und sind damit unverändert
-- an F.Liste zu geben. Zwei Tabellen -- eine Reihenfolge und eine
-- Namenskarte -- wären zwei Stände derselben Sache, und die
-- Oberfläche müsste sie wieder zusammenlegen.
-------------------------------------------------

-- Die sieben Arten in Anzeigereihenfolge. Die vier ohne Wert zuerst:
-- das ist, was ein Rahmen können muss, bevor ein Zauber darauf liegt.
local ARTEN = {
    {wert = "ziel",   text = "Charakter wählen"},
    {wert = "menue",  text = "Menü öffnen"},
    {wert = "fokus",  text = "Fokus setzen"},
    {wert = "helfen", text = "Unterstützen"},
    {wert = "zauber", text = "Zauber"},
    {wert = "makro",  text = "Makro"},
    {wert = "text",   text = "Makrotext"},
}
Z.ARTEN = ARTEN

-- Art -> Attributwert für "type<N>". Die vier ohne Wert heißen im
-- Spiel anders als bei uns: SECURE_ACTIONS trägt target, togglemenu,
-- focus und assist (SecureTemplates.lua:506/269/521/526). Unsere
-- Schlüssel sind deutsch, weil sie in SanaDB stehen und dort nichts
-- Englisches steht.
local TYP = {
    ["ziel"]   = "target",
    ["menue"]  = "togglemenu",
    ["fokus"]  = "focus",
    ["helfen"] = "assist",
    ["zauber"] = "macro",
    ["makro"]  = "macro",
    ["text"]   = "macro",
}

-- Welche Arten einen Wert brauchen. Eine Zeile ohne ihren Wert wird
-- übersprungen, nicht halb gesetzt.
local WERTFELD = {
    ["zauber"] = "zauber",
    ["makro"]  = "makro",
    ["text"]   = "text",
}
Z.WERTFELD = WERTFELD

-- Die acht Vorsätze. Die Zeichenketten sind die EINZIGE Folge, die
-- SecureButton_GetModifierPrefix bauen kann (siehe Kopf) -- "ctrl-alt-"
-- gibt es nicht, auch wenn es sich gleich anhört.
--
-- Die Beschriftungen sind kurz: auf der Seite steht die Auswahl in
-- einer von sechs Spalten.
local VORSAETZE = {
    {wert = "",                text = "ohne"},
    {wert = "shift-",          text = "Umsch"},
    {wert = "ctrl-",           text = "Strg"},
    {wert = "alt-",            text = "Alt"},
    {wert = "ctrl-shift-",     text = "Strg+Um"},
    {wert = "alt-shift-",      text = "Alt+Um"},
    {wert = "alt-ctrl-",       text = "Alt+Strg"},
    {wert = "alt-ctrl-shift-", text = "A+S+U"},
}
Z.VORSAETZE = VORSAETZE

-- Die fünf Tasten. Mehr gibt es (bis Button31), aber eine Maus mit 31
-- Tasten ist kein Grund für 31 Zeilen in einer Auswahlliste.
local TASTEN = {
    {wert = 1, text = "Links"},
    {wert = 2, text = "Rechts"},
    {wert = 3, text = "Mitte"},
    {wert = 4, text = "Taste 4"},
    {wert = 5, text = "Taste 5"},
    -- DAS MAUSRAD, seit 0.68.0. Verlangt: "bei den Klickzaubern
    -- moechte ich scrollup und Scrolldown von der Maus noch belegbar
    -- sowie jede beliebige Taste".
    --
    -- ES STEHT HIER IN EINER LISTE MIT DEN MAUSTASTEN, ist aber
    -- etwas ANDERES: eine Zahl ist eine Klicktaste und geht ueber
    -- Blizzards Suffixmechanik, das Rad ist eine BINDUNG. Der
    -- Unterschied steht in Tastenart() und wird genau einmal
    -- entschieden.
    {wert = "SCROLLUP",   text = "Rad hoch"},
    {wert = "SCROLLDOWN", text = "Rad runter"},
}
Z.TASTEN = TASTEN

-- WELCHER ART IST EINE TASTE? Die eine Stelle, die das entscheidet.
--
--   "maus"     -- Zahl 1..31, eine echte Klicktaste. Blizzards
--                 Suffixmechanik macht daraus type1..type31, und ein
--                 Klick loest sie aus. So war es bis 0.67.0 allein.
--   "rad"      -- SCROLLUP/SCROLLDOWN.
--   "tastatur" -- alles andere, also ein Tastenname wie "F" oder
--                 "NUMPAD1".
--
-- RAD UND TASTATUR SIND KEINE KLICKTASTEN. RegisterForClicks nimmt
-- sie nicht -- im ganzen Blizzard-Quellbaum kommt keine einzige
-- Mausradmarke dort vor, und die drei Maustastentabellen des Clients
-- (BindingUtil.lua:28-64, KeyCommand.lua:28-92,
-- SecureTemplates.lua:96-117) kennen nur Button1..Button31. Beide
-- brauchen eine BINDUNG, die auf einen Klick umlenkt.
local function Tastenart(taste)
    if type(taste) == "number" then return "maus" end
    if taste == "SCROLLUP" or taste == "SCROLLDOWN" then return "rad" end
    if type(taste) == "string" and taste ~= "" then return "tastatur" end
    return nil
end
Z.Tastenart = Tastenart

-- Der virtuelle Tastenname, unter dem die Bindung am Knopf landet.
--
-- SecureButton_GetButtonSuffix (SecureTemplates.lua:108-112) macht
-- aus jedem Namen ausser Button1..Button31 ein "-"..name -- das
-- Attribut heisst also type-<name>. Der Name darf kein ":" tragen
-- (RestrictedFrames.lua:553).
--
-- DER VORSATZ GEHOERT IN DEN NAMEN, nicht vor das Attribut. Bei einer
-- echten Maustaste traegt das Attributpraefix den Modifikator
-- (shift-type3), weil Blizzard ihn aus dem Tastenzustand liest. Bei
-- einer Bindung steckt er dagegen in der BINDUNGSZEICHENKETTE, und
-- der Klick kommt ohne ihn an -- ein "shift-type-SCROLLUP" traefe
-- also nie zu. Der eigene Vorgänger ist ueber dieselbe Stelle
-- gestolpert und schiebt den Vorsatz ebenso in den Suffix
-- (dort mit einem FIXME versehen).
local function VirtuellerName(vorsatz, taste)
    local v = (type(vorsatz) == "string") and vorsatz or ""
    -- Die Bindestriche raus: "alt-shift-" wird zu "altshift".
    v = v:gsub("%-", "")
    return v .. tostring(taste)
end
Z.VirtuellerName = VirtuellerName

-- Nachschlagekarten aus den Listen oben, damit es je Frage nur eine
-- Quelle gibt.
local ARTDA, VORSATZDA, TASTEDA = {}, {}, {}
for _, e in ipairs(ARTEN) do ARTDA[e.wert] = e.text end
for _, e in ipairs(VORSAETZE) do VORSATZDA[e.wert] = e.text end
for _, e in ipairs(TASTEN) do TASTEDA[e.wert] = e.text end

function Z.IstArt(art) return ARTDA[art] ~= nil end
function Z.IstVorsatz(v) return VORSATZDA[v] ~= nil end
-- EINE TASTE GILT, WENN SIE IN DER LISTE STEHT -- ODER WENN SIE EIN
-- TASTATURNAME IST (0.68.0). "jede beliebige Taste" war verlangt, und
-- die Namen kommen vom Client; eine Liste aller Tasten hier waere
-- eine zweite Wahrheit, die bei jedem Tastaturlayout veraltet.
function Z.IstTaste(t)
    if TASTEDA[t] ~= nil then return true end
    return Tastenart(t) == "tastatur"
end

function Z.ArtName(art) return ARTDA[art] or tostring(art) end
function Z.VorsatzName(v) return VORSATZDA[v] or tostring(v) end
function Z.TasteName(t) return TASTEDA[t] or tostring(t) end

-- DER VORSATZ AUS DEM TASTENZUSTAND, seit 0.69.0.
--
-- Die Reihenfolge ist Blizzards: alt, ctrl, shift
-- (CreateKeyChordStringUsingMetaKeyState, BindingUtil.lua:116-132).
-- Sie muss stimmen, weil VORSATZDA genau diese acht Zeichenketten
-- kennt -- "shift-alt-" waere kein Vorsatz, den Z.IstVorsatz annimmt.
function Z.VorsatzJetzt()
    local v = ""
    -- UEBER W.Ruf UND NICHT W.Bool(IsAltKeyDown): W.Bool nimmt einen
    -- WERT, und eine Funktion ist immer wahr -- der Vorsatz waere dann
    -- stets "alt-ctrl-shift-". W.Ruf ruft und verträgt eine Funktion,
    -- die es auf diesem Client nicht gibt.
    if W.Ruf(IsAltKeyDown) then v = v .. "alt-" end
    if W.Ruf(IsControlKeyDown) then v = v .. "ctrl-" end
    if W.Ruf(IsShiftKeyDown) then v = v .. "shift-" end
    return v
end

-- DIE GANZE BELEGUNG IN EINEM TEXT, seit 0.69.0: "Umsch + Rad hoch".
--
-- Gebraucht, weil der Erfassungsknopf die zwei Auswahllisten ersetzt.
-- Er muss zeigen, was dasteht, und zwar in denselben Worten, die die
-- Listen benutzt haben -- VORSAETZE.text und TASTEN.text. Eine zweite
-- Namenstabelle waere eine zweite Wahrheit; eine freie Taste, die in
-- keiner Liste steht, nennt sich selbst.
--
-- "nicht belegt" und nicht ein leerer Text: ein leerer Knopf ist im
-- Designer nicht anzufassen, und hier waere er nicht zu verstehen.
-- WELCHE MAUSTASTE IST DAS? Aus dem Namen, den OnClick liefert, in
-- Sanas Tastenwert (0.69.0).
--
-- Das ist die Umkehrung von SecureButton_GetButtonSuffix
-- (SecureTemplates.lua:96-117) und traegt genau dessen drei
-- Sonderfaelle: Links, Rechts und Mitte heissen dort nicht Button1 bis
-- Button3, sondern LeftButton, RightButton, MiddleButton. Alles weitere
-- heisst ButtonN und tragt die Nummer im Namen.
--
-- NICHT UEBER GetConvertedKeyOrButton (BindingUtil.lua:28-66): das gibt
-- "BUTTON1" zurueck, also wieder eine Zeichenkette, und Sanas
-- Maustasten sind Zahlen. Und seine Begleitfunktion
-- IsKeyPressIgnoredForBinding verwirft BUTTON1 und BUTTON2 (ebd.
-- :20-25) -- richtig fuer Blizzards Tastenbindung, falsch hier: Links
-- und Rechts SOLL man belegen koennen, das ist der Kern der Sache.
local MAUSNAMEN = {
    LeftButton = 1, RightButton = 2, MiddleButton = 3,
    Button1 = 1, Button2 = 2, Button3 = 3,
}
function Z.MausNummer(name)
    if type(name) ~= "string" then return nil end
    local n = MAUSNAMEN[name]
    if n then return n end
    local z = name:match("^Button(%d+)$")
    z = z and tonumber(z) or nil
    -- Nur die fuenf, die TASTEN anbietet. Button6 bis Button31 gibt es
    -- am Client, aber eine Maus mit 31 Tasten ist kein Fall, der eine
    -- Zeile Code wert ist -- und TASTEN waere dann eine halbe Liste.
    if z and z >= 1 and z <= 5 then return z end
    return nil
end

function Z.Belegungstext(vorsatz, taste)
    if not Z.IstTaste(taste) then return "nicht belegt" end
    local t = Z.TasteName(taste)
    local v = VORSATZDA[vorsatz]
    -- "ohne" heisst in einem Satz nichts: dann steht nur die Taste da.
    if v == nil or vorsatz == "" then return t end
    return v .. " + " .. t
end

-------------------------------------------------
-- Die Zauberliste (0.13.0)
--
-- Wörtlich verlangt: "bitte eine Zauberliste zur Verfügung stellen
-- aus der dann ausgewählt werden kann" -- und auf die Frage, welche
-- Zauber: "für Gruppe ,Spieler, Pet kuratierte Liste, für Ziel und
-- Ziel des Ziels und Fokus die komplette Liste".
--
-- KURATIERT HEISST NICHT HANDGEPFLEGT. Der eigene Vorgänger
-- trägt dafür eine Tabelle
-- (dort: 783 Zeilen je Klasse und
-- Spezialisierung). Sana übernimmt sie NICHT: der Client beantwortet
-- dieselbe Frage zur Laufzeit (C_Spell.IsSpellHelpful), und eine
-- Tabelle veraltet mit jedem Aufbau, während die Frage immer richtig
-- bleibt. Dieselbe Regel wie bei Kern/Faehigkeiten: fragen, nicht
-- abschreiben.
--
-- WELCHE RAHMEN WELCHE LISTE BEKOMMEN, STEHT IN EINER TABELLE.
-- Nicht aus Sp.IstEinzel abgeleitet: "spieler" ist ein Einzelrahmen
-- und bekommt trotzdem die kurze Liste. Eine Ableitung wäre also
-- falsch und sähe richtig aus.
--
-- BELEGSTELLEN (Forever 1.60.1 und retail 12.1.5, in beiden Bäumen
-- zeichengleich; die Zeilen sind die des FOREVER-Baums, retail hat
-- denselben Inhalt an anderer Stelle):
--
--   Blizzard_APIDocumentationGenerated/SpellBookDocumentation.lua
--     :137-144   GetNumSpellBookSkillLines -> numSpellBookSkillLines
--                (Nilable = false, KEIN MayReturnNothing)
--     :486-500   GetSpellBookSkillLineInfo(skillLineIndex)
--                -- MayReturnNothing
--     :290-305   GetSpellBookItemInfo(slotIndex, spellBank)
--                -- MayReturnNothing
--     :1028-1041 SpellBookSkillLineInfo: name, iconID,
--                itemIndexOffset ("This value + 1 is the first Spell
--                Book Item slotIndex within this skill line"),
--                numSpellBookItems, isGuild, shouldHide, specID,
--                offSpecID ("nil if this skill line is not associated
--                with a non-active specialization")
--     :1012-1026 SpellBookItemInfo: actionID, spellID, itemType,
--                name, subName, iconID, isPassive, isOffSpec,
--                skillLineIndex
--   SpellBookConstantsDocumentation.lua:20-31 Enum.SpellBookItemType
--     (None 0, Spell 1, FutureSpell 2, PetAction 3, Flyout 4)
--   SpellDocumentation.lua:899-913 C_Spell.IsSpellHelpful, wörtlich
--     "Returns true if the spell can be cast on the player or other
--     friendly targets". KEIN MayReturnNothing, Rückgabe isHelpful
--     mit Nilable = false -- also W.Ruf und nicht W.Gelingt: es GIBT
--     einen Rückgabewert, und der ist die Antwort.
--
-- GESPEICHERT WIRD actionID, NICHT spellID. Die Doku sagt zu spellID
-- wörtlich "Will be the overriding spellID if spell is overriden" --
-- das ist die ERSETZENDE Kennung. Sana speichert die Grundkennung und
-- wirkt über den NAMEN (siehe Kopf), und ein Name löst die Ersetzung
-- selbst auf. Stünde spellID in der Datenbank, hielte der Nutzer nach
-- einem Talentwechsel eine Kennung in der Hand, die es dann nicht
-- mehr gibt.
--
-- KEIN ZWISCHENSPEICHER, UND DAS IST ABSICHT. Ein Menü klappt selten
-- auf, hundert Plätze zu lesen kostet nichts -- ein Zwischenspeicher
-- müsste dagegen bei SPELLS_CHANGED und beim Wechsel der
-- Spezialisierung geleert werden, und genau diese Falle hat in 0.11.0
-- schon bei den Farbkurven zugeschlagen (eine Probe war grün, obwohl
-- der Speicher nie geleert wurde). Eine veraltete Liste ist schlimmer
-- als ein paar Schleifendurchläufe.
--
-- BEGLEITERZAUBER SIND NICHT DABEI, und wer danach sucht, sucht
-- umsonst: gelesen wird Enum.SpellBookSpellBank.Player. Der Rahmen
-- "begleiter" zeigt den Begleiter, gewirkt werden darauf aber die
-- EIGENEN Zauber des Spielers -- ein Klick auf den Begleiterrahmen
-- lässt nicht den Begleiter zaubern.
-------------------------------------------------
local ZAUBERLISTE = {
    ["gruppe"]    = "freundlich",
    ["spieler"]   = "freundlich",
    ["begleiter"] = "freundlich",
    ["ziel"]      = "alle",
    ["zielziel"]  = "alle",
    ["fokus"]     = "alle",
    -- Das Ziel eines Mitglieds, seit 0.16.0: die GANZE Liste, aus
    -- demselben Grund wie bei "ziel" und "zielziel". Worauf ein
    -- Gruppenmitglied zielt, ist im Heilbetrieb in der Regel ein
    -- Gegner -- der Tank zielt auf den Boss. Eine kurze Liste wäre
    -- hier also genau die falsche: die Zauber, die man darauf wirken
    -- will, sind die, die NICHT auf Verbündete gehen. Eine Ableitung
    -- aus Sp.IstEinzel wäre auch hier falsch (sie sagt "mehrfach",
    -- nicht "freundlich") -- darum steht es in dieser Tabelle.
    ["gruppenziel"] = "alle",
    -- Begleiter der Gruppe (0.111.0): Verbündete wie die Gruppe.
    ["gruppenbegleiter"] = "freundlich",
    ["gruppentanks"] = "freundlich",
    -- Ein Boss ist ein Gegner: die ganze Liste, wie beim Ziel.
    ["boss"] = "alle",
}
Z.ZAUBERLISTE = ZAUBERLISTE

local function Rahmen(rahmen)
    if not Sp.IstRahmen(rahmen) then return Sp.RAHMEN_VORGABE end
    return rahmen
end

function Z.NurFreundlich(rahmen)
    return ZAUBERLISTE[Rahmen(rahmen)] == "freundlich"
end

-- Wirkt dieser Zauber auf einen Verbündeten? Fehlt die Funktion, ist
-- die Antwort NEIN und nicht "nehmen wir mal an": eine Liste, die
-- ohne Filter alles zeigt, wäre genau das Gegenteil des Verlangten.
--
-- UND WAS WEDER NOCH IST, GEHÖRT DAZU (0.168.1). Gemeldet mit Bild:
-- "wieso wird Magiebannung nicht in der Liste angezeigt?" -- gemessen
-- im Spiel: C_Spell.IsSpellHelpful(527) = false UND
-- C_Spell.IsSpellHarmful(527) = false. Ein Zauber, der auf Freund und
-- Feind geht, ist für den Client keins von beiden, und die Frage
-- "hilfreich?" allein warf ihn hinaus. Die Regel ist darum: heraus
-- fällt nur, was der Client AUSDRÜCKLICH schädlich nennt.
--
-- Unlesbares und ein Client ohne IsSpellHarmful: die alte Antwort.
-- Dann fehlt lieber ein Zauber in der kurzen Liste (er bleibt über
-- "Kennung eintippen" erreichbar), als dass sie alles zeigt.
local function Freundlich(kennung)
    if type(C_Spell) ~= "table"
        or type(C_Spell.IsSpellHelpful) ~= "function"
    then
        return false
    end
    if W.Ruf(C_Spell.IsSpellHelpful, kennung) then return true end
    if type(C_Spell.IsSpellHarmful) ~= "function" then return false end
    local schaedlich = W.Ruf(C_Spell.IsSpellHarmful, kennung)
    return W.Lesbar(schaedlich) and schaedlich == false
end
Z.Freundlich = Freundlich

-- DER UNTERTITEL EINES ZAUBERS -- und auf einem Client mit
-- Zauberraengen ist das der RANG („Rang 4“). Gemeldet: „bei der
-- Zauberliste der Klickzauber fehlen die Raenge“ -- auf Forever stand
-- „Heilung“ sechsmal untereinander, nicht zu unterscheiden.
--
-- NICHT ABGEFRAGT, OB DER CLIENT RAENGE HAT, und das ist der ganze
-- Trick: gefragt wird nach dem Untertitel, und ein Client mit Raengen
-- antwortet mit einem. Der eigene Vorgänger trägt dafür eine Tabelle
-- von Rangmustern je Sprache (dort: MATCH_PATTERN/FORMAT_PATTERN
-- für neun Sprachen) -- genau die Abschrift, die hier nicht
-- gebraucht wird: der Untertitel kommt schon uebersetzt.
--
-- BELEGSTELLEN (Forever 1.60.1 und retail 12.1.5):
--   SpellDocumentation.lua:561-575 (forever) / :537-551 (retail),
--     zeichengleich: C_Spell.GetSpellSubtext(spellIdentifier)
--     -- MayReturnNothing („Returns nil if spell is not found“), also
--     W.Ruf; subtext trägt Nilable = false, kann aber LEER sein:
--     „May be empty if spell's data isn't loaded yet; Listen for
--     SPELL_TEXT_UPDATE event, or use SpellMixin to load
--     asynchronously“. Darum gilt leer hier wie „kein Untertitel“
--     und nicht wie ein Fehler.
--   SpellBookDocumentation.lua:1020 SpellBookItemInfo.subName -- mit
--     derselben Warnung. Die Liste nimmt darum den Buchwert und
--     fragt nur nach, wenn er leer ist.
local function Untertitel(kennung)
    if type(kennung) ~= "number" then return nil end
    if type(C_Spell) ~= "table"
        or type(C_Spell.GetSpellSubtext) ~= "function" then return nil end
    local s = W.Ruf(C_Spell.GetSpellSubtext, kennung)
    if type(s) ~= "string" or s == "" then return nil end
    return s
end
Z.Untertitel = Untertitel

-- NAME UND UNTERTITEL ZU EINEM BEZEICHNER: „Heilung(Rang 4)“.
--
-- DIESE FORM BAUT BLIZZARD SELBST, und zwar FUER EINEN MAKROTEXT --
-- Blizzard_SpellBookItem.lua:628 (forever) / :618 (retail), im Zweig
-- „Macro frame is open, so chat link inserts spell name into macro
-- text“:
--
--   if subName and strlen(subName) > 0 then
--       ChatFrameUtil.InsertLink(spellName.."("..subName..")")
--   else
--       ChatFrameUtil.InsertLink(spellName)
--
-- Dieselbe Regel, dieselbe Form, derselbe Zweck. Dazu nennt die Doku
-- „name(subtext)“ ausdrücklich als eine der Gestalten eines
-- SpellIdentifier (SpellDocumentation.lua, Argument spellIdentifier:
-- „Spell ID, name, name(subtext), or link“).
--
-- EINE FORM FUER ANZEIGE UND MAKRO, nicht zwei. Ein graues
-- „|cff777777(Rang 4)|r“ sieht in der Liste besser aus (so macht es
-- der Vorgänger), wäre aber eine zweite Schreibweise derselben Sache --
-- und die Liste zeigt dann nicht mehr, was wirklich gewirkt wird.
local function VollerName(name, untertitel)
    if type(name) ~= "string" or name == "" then return nil end
    if type(untertitel) ~= "string" or untertitel == "" then return name end
    return name .. "(" .. untertitel .. ")"
end
Z.VollerName = VollerName

-- Die Zauber dieses Rahmens in Anzeigereihenfolge: nach
-- Fähigkeitsgruppe, darin nach Buchreihenfolge. Je Eintrag
-- {kennung, name, symbol, gruppe}.
--
-- name TRAEGT DEN UNTERTITEL MIT, wo es einen gibt (0.49.0) -- auf
-- Forever also den Rang. Das ist derselbe Bezeichner, den der
-- Makrotext bekommt (siehe VollerName); die Liste zeigt damit, was
-- der Klick wirklich wirkt.
function Z.Zauberliste(rahmen)
    local liste = {}
    if not Kann.zauberbuch then return liste end

    local SPELL = Enum and Enum.SpellBookItemType
        and Enum.SpellBookItemType.Spell
    local BANK = Enum and Enum.SpellBookSpellBank
        and Enum.SpellBookSpellBank.Player
    if SPELL == nil or BANK == nil then return liste end

    -- Keine Zahl, kein Zauberbuch. Nicht halb, nicht geraten.
    local gruppen = W.Zahl(W.Ruf(C_SpellBook.GetNumSpellBookSkillLines))
    if not gruppen then return liste end

    local nurFreundlich = Z.NurFreundlich(rahmen)
    local gesehen = {}

    for gi = 1, gruppen do
        -- MayReturnNothing: eine Gruppe, die nichts hergibt, wird
        -- übersprungen -- nicht die ganze Liste verworfen. Die
        -- anderen Gruppen sind davon unberührt.
        local g = W.Ruf(C_SpellBook.GetSpellBookSkillLineInfo, gi)
        -- shouldHide: das Spiel zeigt diese Gruppe selbst nicht.
        -- offSpecID: eine FREMDE Spezialisierung -- deren Zauber kann
        -- der Spieler jetzt nicht wirken.
        if type(g) == "table" and not g.shouldHide and g.offSpecID == nil then
            -- NICHT von 1 bis zu einer geratenen Zahl zählen: die
            -- Plätze einer Gruppe stehen in itemIndexOffset und
            -- numSpellBookItems, und der erste ist der Versatz PLUS
            -- EINS (so steht es in der Doku).
            local versatz = W.Zahl(g.itemIndexOffset) or 0
            local wieviele = W.Zahl(g.numSpellBookItems) or 0
            local gname = type(g.name) == "string" and g.name or ""

            for pi = versatz + 1, versatz + wieviele do
                local e = W.Ruf(C_SpellBook.GetSpellBookItemInfo, pi, BANK)
                -- Auch hier MayReturnNothing: ein Platz, den es nicht
                -- gibt, wird übersprungen.
                if type(e) == "table"
                    and e.itemType == SPELL   -- kein Flyout, kein FutureSpell
                    and not e.isPassive       -- ein passiver ist nicht wirkbar
                    and not e.isOffSpec       -- und ein fremder auch nicht
                then
                    local kennung = W.Zahl(e.actionID)
                    local name = type(e.name) == "string" and e.name or nil
                    -- DER BUCHWERT ZUERST, nachgefragt nur wenn er
                    -- leer ist: beide können leer sein, solange die
                    -- Zauberdaten nicht geladen sind (Doku, siehe
                    -- Untertitel), und zwei Versuche sind besser als
                    -- einer. Ein dritter -- SpellMixin mit
                    -- ContinueOnSpellLoad -- wäre eine zweite
                    -- Aufschiebemechanik neben der Kampfaufschiebung
                    -- und ist es für eine Beschriftung nicht wert.
                    local unter = type(e.subName) == "string"
                        and e.subName ~= "" and e.subName or nil
                    if name and kennung and not unter then
                        unter = Untertitel(kennung)
                    end
                    if name then name = VollerName(name, unter) end
                    if kennung and name and name ~= "" and not gesehen[kennung]
                    then
                        -- Ein Zauber darf in mehreren Gruppen stehen
                        -- (allgemein UND Klasse); er soll aber nur
                        -- einmal in der Auswahl auftauchen.
                        if (not nurFreundlich) or Freundlich(kennung) then
                            gesehen[kennung] = true
                            liste[#liste + 1] = {kennung = kennung,
                                                 name = name,
                                                 symbol = W.Zahl(e.iconID),
                                                 gruppe = gname}
                        end
                    end
                end
            end
        end
    end

    return liste
end

-------------------------------------------------
-- Einstellung je Rahmen
--
-- Wie jedes Modul (Module/Grund.lua und die anderen): aus den EIGENEN
-- Vorgaben auffüllen und sich nichts merken. Liefe der erste Aufruf,
-- bevor SanaDB da ist, hinge die Einstellung für immer an der
-- modullokalen Tabelle und alles Gestellte landete dort, wo es
-- niemand speichert.
--
-- "liste" steht in der Vorgabe LEER. Auffüllen zieht fehlende
-- Schlüssel nach -- stünden die zwei Vorgabezeilen hier, käme eine
-- vom Nutzer gelöschte Zeile bei jedem Anmelden zurück. Die
-- Vorgabezeilen trägt Kern/Speicher.lua EINMAL ein und setzt dann
-- "gefuellt".
-------------------------------------------------
local VORGABE = {
    ["gefuellt"] = false,
    ["liste"] = {},
}
Z.VORGABE = VORGABE

local function Einstellung(rahmen)
    local t = Sp.Rahmenteil(rahmen, "klick")
    if type(t) ~= "table" then return VORGABE end
    Sp.Auffuellen(t, VORGABE)
    return t
end
Z.Einstellung = Einstellung

-- Die Zeilenliste eines Rahmens. Nie nil -- ein Aufrufer, der #liste
-- rechnet, soll nicht prüfen müssen.
function Z.Liste(rahmen)
    local e = Einstellung(rahmen)
    local l = e["liste"]
    if type(l) ~= "table" then
        l = {}
        e["liste"] = l
    end
    return l
end

-------------------------------------------------
-- Eine Zeile deuten
--
-- Rückgabe: eine Tabelle mit allem, was gesetzt werden muss -- oder
-- nil und ein Grund für den Bericht. Halb gesetzt wird nie: ein
-- type<N> ohne macrotext<N> wäre ein Klick, der nichts tut, und das
-- ist schlimmer als ein Klick, der den Charakter wählt.
-------------------------------------------------

local function ZauberName(kennung)
    if type(kennung) ~= "number" then return nil end
    -- Ein Client ohne C_Spell: dann gibt es keine Existenzprüfung, und
    -- ohne sie wird die Zeile übersprungen. Ein Name, den wir nicht
    -- kennen, darf nicht geraten werden.
    if type(C_Spell) ~= "table" then return nil end
    local info = W.Ruf(C_Spell.GetSpellInfo, kennung)
    if type(info) ~= "table" then return nil end
    local name = info.name
    if type(name) ~= "string" or name == "" then return nil end
    return name
end
Z.ZauberName = ZauberName

-- Das Symbol einer Kennung, für eine Zeile, die NICHT aus dem
-- Zauberbuch kommt. Die Liste trägt ihr Symbol selbst
-- (SpellBookItemInfo.iconID); hier geht es um den anderen Fall: eine
-- Kennung, die der Spieler eingetippt hat oder die er gerade nicht im
-- Buch hat. SpellInfo trägt dafür iconID
-- (SpellDocumentation.lua, Struktur SpellInfo).
--
-- GetSpellInfo ist MayReturnNothing -- gibt es die Kennung nicht, gibt
-- es auch kein Symbol, und dann steht die Zeile eben ohne. Ein
-- Rückfallsymbol wäre eine Behauptung über einen Zauber, den es nicht
-- gibt.
local function ZauberSymbol(kennung)
    if type(kennung) ~= "number" then return nil end
    if type(C_Spell) ~= "table"
        or type(C_Spell.GetSpellInfo) ~= "function" then return nil end
    local i = W.Ruf(C_Spell.GetSpellInfo, kennung)
    if type(i) ~= "table" then return nil end
    return W.Zahl(i.iconID)
end
Z.ZauberSymbol = ZauberSymbol

-- Die ersetzende Kennung und ihr Name -- nur für die ANZEIGE.
-- GetOverrideSpell gibt die hineingegebene Kennung zurück, wenn es
-- keine Ersetzung gibt (Doku: "Returns the spellID passed in if there
-- is no override"); dann gibt es hier nichts zu zeigen.
function Z.Ersatz(kennung)
    if type(kennung) ~= "number" then return nil end
    if type(C_Spell) ~= "table" then return nil end
    local neu = W.Zahl(W.Ruf(C_Spell.GetOverrideSpell, kennung))
    if not neu or neu == kennung then return nil end
    return ZauberName(neu), neu
end

-------------------------------------------------
-- DER RANG NACH DER STUFE DES ZIELS (0.152.0)
--
-- Gemeldet: "wir haben gerade gemerkt, dass ein Spieler, der 12 Level
-- unter mir ist, meine Verjüngung mit max. Rang nicht annehmen kann,
-- weil er zu klein ist." Der Client meldet dann
-- SPELL_FAILED_LOWLEVEL ("Stufe des Ziels ist zu niedrig") und wählt
-- NICHT von selbst einen kleineren Rang.
--
-- WAS SANA TUN KANN: eine Zeile mit "Max. Rang" wirkt den blossen
-- Namen, und das Spiel nimmt den höchsten Rang. Statt dessen bekommt
-- der Knopf den höchsten Rang, den die Stufe SEINES Charakters annimmt
-- -- als "Name(Rang N)" im Makrotext, wie bei einem fest gewählten Rang.
--
-- NUR AN KNÖPFEN MIT FESTEM TOKEN (player, pet, partyN, raidN und ihre
-- Begleiter): wer hinter "target" oder "focus" steht, wechselt mitten
-- im Kampf, und im Kampf lässt sich ein Makrotext nicht umstellen. Ein
-- Rang, der vom vorigen Ziel stehen blieb, wäre schlimmer als ein
-- Zauber, der abgewiesen wird -- er heilte still zu wenig. Dort bleibt
-- es beim höchsten Rang.
--
-- WOHER DIE RÄNGE KOMMEN: aus dem Zauberbuch, wie die Auswahlliste --
-- auf einem Client mit Rängen steht jeder Rang dort mit eigener
-- Kennung und demselben Namen. Die Lernstufe gibt
-- C_Spell.GetSpellLevelLearned (SpellDocumentation.lua:416, "Returns
-- the level the spell is learned at").
--
-- DIE GRENZE IST NICHT NACHZULESEN, sie liegt beim Server. Aus Classic
-- bekannt: ein Rang wirkt auf ein Ziel, das höchstens ZEHN Stufen
-- unter seiner Lernstufe liegt. Z.RANG_ABSTAND steht darum als EINE
-- Zahl da, und /sana rang druckt, was daraus je Mitglied folgt -- wenn
-- Forever anders rechnet, ist es eine Zahl zu ändern.
--
-- IST ETWAS NICHT LESBAR (die Stufe des Mitglieds, die Lernstufe eines
-- Rangs), bleibt es beim höchsten Rang: das Verhalten von vorher.
-------------------------------------------------
Z.RANG_ABSTAND = 10

function Z.RangNachStufe()
    local t = type(Sp) == "table" and type(Sp.Teil) == "function"
        and Sp.Teil("klickrad") or nil
    -- Vorgabe AN: nur ein ausdrückliches false schaltet ab.
    return not (type(t) == "table" and t["rangNachStufe"] == false)
end

function Z.RangNachStufeSetzen(an)
    local t = type(Sp) == "table" and type(Sp.Teil) == "function"
        and Sp.Teil("klickrad") or nil
    if type(t) ~= "table" then return false end
    t["rangNachStufe"] = an and true or false
    if type(Z.AlleAnwenden) == "function" then Z.AlleAnwenden() end
    return true
end

-- Hat dieser Token einen FESTEN Charakter dahinter?
local function FesterToken(einheit)
    if type(einheit) ~= "string" then return false end
    return einheit == "player" or einheit == "pet"
        or string.match(einheit, "^party%d+$") ~= nil
        or string.match(einheit, "^raid%d+$") ~= nil
        or string.match(einheit, "^partypet%d+$") ~= nil
        or string.match(einheit, "^raidpet%d+$") ~= nil
end
Z.FesterToken = FesterToken

-- Die Ränge je Zaubername: name -> {{kennung, voll, stufe}, ...},
-- nach Lernstufe aufsteigend. Gemerkt, bis das Zauberbuch sich ändert
-- (Z.RaengeVergessen) -- Setzen läuft je Knopf und je Zeile.
local rangKarte = nil
function Z.RaengeVergessen() rangKarte = nil end

local function RangKarte()
    if rangKarte then return rangKarte end
    local karte = {}
    rangKarte = karte
    if not Kann.zauberbuch or type(C_Spell) ~= "table"
        or type(C_Spell.GetSpellLevelLearned) ~= "function" then
        return karte
    end
    local SPELL = Enum and Enum.SpellBookItemType
        and Enum.SpellBookItemType.Spell
    local BANK = Enum and Enum.SpellBookSpellBank
        and Enum.SpellBookSpellBank.Player
    local gruppen = W.Zahl(W.Ruf(C_SpellBook.GetNumSpellBookSkillLines))
    if SPELL == nil or BANK == nil or not gruppen then return karte end
    local gesehen = {}
    for gi = 1, gruppen do
        local g = W.Ruf(C_SpellBook.GetSpellBookSkillLineInfo, gi)
        if type(g) == "table" and not g.shouldHide and g.offSpecID == nil then
            local versatz = W.Zahl(g.itemIndexOffset) or 0
            local wieviele = W.Zahl(g.numSpellBookItems) or 0
            for pi = versatz + 1, versatz + wieviele do
                local e = W.Ruf(C_SpellBook.GetSpellBookItemInfo, pi, BANK)
                if type(e) == "table" and e.itemType == SPELL
                    and not e.isPassive and not e.isOffSpec then
                    local kennung = W.Zahl(e.actionID)
                    local name = type(e.name) == "string" and e.name or nil
                    if kennung and name and name ~= "" and not gesehen[kennung] then
                        gesehen[kennung] = true
                        local unter = type(e.subName) == "string"
                            and e.subName ~= "" and e.subName or Untertitel(kennung)
                        local stufe = W.Zahl(W.Ruf(C_Spell.GetSpellLevelLearned, kennung))
                        -- Ohne Untertitel kein Rang; ohne Lernstufe
                        -- keine Entscheidung.
                        if unter and stufe then
                            local l = karte[name]
                            if not l then l = {} karte[name] = l end
                            l[#l + 1] = {kennung = kennung, stufe = stufe,
                                voll = VollerName(name, unter)}
                        end
                    end
                end
            end
        end
    end
    for _, l in pairs(karte) do
        table.sort(l, function(a, b)
            if a.stufe ~= b.stufe then return a.stufe < b.stufe end
            return a.kennung < b.kennung
        end)
    end
    return karte
end

-- Die Stufe eines Charakters, oder nil, wenn sie nicht zu lesen ist.
-- UnitLevel gibt -1 für "unbekannt" (Totenkopf).
local function Stufe(einheit)
    local s = W.Ruf(UnitLevel, einheit)
    if not W.Lesbar(s) or type(s) ~= "number" or s < 1 then return nil end
    return s
end

-- Der Rang, den dieser Charakter annimmt -- als "Name(Rang N)" -- oder
-- nil für "der höchste, wie bisher". Zweite Rückgabe: warum.
function Z.RangFuer(kennung, einheit)
    local name = ZauberName(kennung)
    if not name then return nil, "kein Name" end
    return Z.RangFuerName(name, einheit)
end

-- Dasselbe nach dem NAMEN (0.157.0): der Bufftracker kennt seine
-- Buffs nur so -- jeder Rang heißt gleich, und danach wählt er aus.
function Z.RangFuerName(name, einheit)
    if type(name) ~= "string" or name == "" then return nil, "kein Name" end
    if not Z.RangNachStufe() then return nil, "abgeschaltet" end
    if not FesterToken(einheit) then return nil, "kein fester Charakter" end
    local l = RangKarte()[name]
    if type(l) ~= "table" or #l < 2 then return nil, "keine Ränge" end
    local stufe = Stufe(einheit)
    if not stufe then return nil, "Stufe nicht lesbar" end
    local grenze = stufe + Z.RANG_ABSTAND
    local wahl = nil
    for i = 1, #l do
        if l[i].stufe <= grenze then wahl = l[i] end
    end
    -- Der höchste passt: der blosse Name, wie bisher -- dann gilt auch
    -- ein Rang, der erst nach dem nächsten Aufstieg dazukommt.
    if wahl == l[#l] then return nil, "höchster Rang passt" end
    -- Keiner passt: es gibt nichts Besseres als den kleinsten.
    if not wahl then wahl = l[1] end
    return wahl.voll, "Stufe " .. stufe
end

-- Der Makrotext. @mouseover auf beiden Clients (siehe Kopf).
-- "tot" dreht nodead auf dead um -- damit ein Wiederbelebungszauber
-- belegbar ist, ohne dass Sana eine Liste solcher Zauber pflegen muss.
--
-- "stopp" (0.164.0) setzt /stopcasting davor. Verlangt: "bei
-- Klickzauber noch eine Stopcasting-Option als Checkbox, zum Beispiel
-- wenn man schiesst, dass damit abgebrochen wird". JE ZEILE und nicht
-- für alle: /stopcasting bricht auch einen eigenen laufenden Zauber
-- ab -- auf einer langen Heilung, die man zweimal klickt, will das
-- niemand. Ob es das Schiessen mit dem Zauberstab auf diesem Client
-- abbricht, ist NICHT GEMESSEN; /stopcasting selbst steht in Blizzards
-- Befehlsliste (Blizzard_ChatFrameBase/Shared/SlashCommands.lua:390).
--
-- "zielen" (0.168.11) setzt "/target [@mouseover]" davor. Verlangt:
-- "bei Klickzauber noch eine Checkbox, dass man auch gleich damit das
-- Target setzt". JE ZEILE wie "Stopp": auf der einen Heilung will man
-- das Ziel behalten (den Boss), auf einer anderen wechseln. Es ist
-- dasselbe Makro, mit dem "Charakter wählen" auf jeder Taste außer dem
-- bloßen Linksklick schon arbeitet (ZIEL_MAKRO, unten) -- dort ist
-- auch belegt, dass Blizzard es durchlässt. Gewählt wird VOR dem
-- Zauber und unabhängig davon, ob er gelingt: wer außer Reichweite
-- klickt, hat danach trotzdem das Ziel.
local function Zaubertext(name, tot, stopp, zielen)
    return (stopp and "/stopcasting\n" or "")
        .. (zielen and "/target [@mouseover]\n" or "")
        .. "/cast [@mouseover," .. (tot and "dead" or "nodead") .. "] "
        .. name .. "\n/stopspelltarget"
end
Z.Zaubertext = Zaubertext

-------------------------------------------------
-- "CHARAKTER WAEHLEN" UND "MENUE" AUF EINER ANDEREN TASTE (0.90.3)
--
-- Gemeldet mit Bild: "Umsch + Links" auf "Charakter wählen" -- und der
-- Klick tut nichts.
--
-- DER GRUND STAND SCHON IM KOPF DIESER DATEI, nur als Grenze benannt
-- statt behoben: Blizzards eigener Klick-Handler
-- (SecureUnitButton_OnClick, SecureTemplates.lua:841-872) laesst die
-- Arten "target", "menu" und "togglemenu" NUR durch, wenn SEINE
-- Klickbindungen fuer genau diese Taste+Zusatztaste eine Interaktion
-- fuehren -- und von Haus aus sind das Links (Ziel) und Rechts (Menue),
-- beide ohne Zusatztaste:
--
--     local expectBinding = type == "target" or type == "menu"
--         or type == "togglemenu"
--     if expectBinding and bindingType == Enum.ClickBindingType.None
--         then return end
--
-- FUER DAS ZIEL GIBT ES EINEN WEG DARAN VORBEI, und der Nutzer hatte
-- ihn in seiner alten Belegung schon von Hand gebaut: ein Makrotext
-- "/target [@mouseover]". Ein Makro ist keine der drei Arten, also
-- fragt Blizzard dort nicht nach. Auf jeder Taste ausser dem blossen
-- Linksklick wird "Charakter wählen" darum als dieses Makro gesetzt.
--
-- AUF DEM BLOSSEN LINKSKLICK BLEIBT ES "target": nur diese Art legt
-- einen Zauber, der gerade auf sein Ziel wartet, auf den angeklickten
-- Charakter (SECURE_ACTIONS.target, ebd.:506-519) -- das Makro kann
-- das nicht.
--
-- FUER DAS MENUE GIBT ES KEINEN SOLCHEN WEG: es laesst sich aus keinem
-- Makro oeffnen. Auf einer anderen Taste als dem blossen Rechtsklick
-- tut es darum weiter nichts -- die Seite und der Bericht sagen es.
-------------------------------------------------
local ZIEL_MAKRO = "/target [@mouseover]"
Z.ZIEL_MAKRO = ZIEL_MAKRO

-- Laesst Blizzards Handler diese Art auf dieser Taste durch?
local function BlizzLaesst(art, vorsatz, taste)
    if art == "ziel" then return vorsatz == "" and taste == 1 end
    if art == "menue" then return vorsatz == "" and taste == 2 end
    return true
end
Z.BlizzLaesst = BlizzLaesst

-- Was der Nutzer zu einer Zeile wissen muss, oder nil.
function Z.Zeilenwarnung(zeile)
    if type(zeile) ~= "table" then return nil end
    if zeile["art"] == "menue"
        and not BlizzLaesst("menue", zeile["vorsatz"], zeile["taste"]) then
        return "Das Menü öffnet das Spiel nur auf Rechts ohne Zusatztaste."
    end
    return nil
end

local function Deuten(zeile, einheit)
    if type(zeile) ~= "table" then return nil, "keine Zeile" end
    local taste, vorsatz, art = zeile["taste"], zeile["vorsatz"], zeile["art"]
    if not Z.IstTaste(taste) then
        return nil, "Taste " .. tostring(taste) .. " gibt es nicht"
    end
    if not Z.IstVorsatz(vorsatz) then
        return nil, "Zusatztaste \"" .. tostring(vorsatz) .. "\" gibt es nicht"
    end
    if not Z.IstArt(art) then
        return nil, "Art \"" .. tostring(art) .. "\" gibt es nicht"
    end

    local d = {taste = taste, vorsatz = vorsatz, art = art, typ = TYP[art]}

    if art == "zauber" then
        local kennung = zeile["zauber"]
        if type(kennung) ~= "number" then
            return nil, "keine Zauberkennung"
        end
        local name = ZauberName(kennung)
        if not name then
            return nil, "Zauber " .. tostring(kennung) .. " gibt es hier nicht"
        end
        -- UND DER RANG MUSS IN DEN MAKROTEXT, nicht nur in die Liste
        -- (0.49.0). Sonst wählt der Nutzer „Heilung(Rang 2)“ und das
        -- Spiel wirkt den höchsten Rang: „/cast Heilung“ nimmt immer
        -- den höchsten. Eine Liste, die Raenge zeigt und dann einen
        -- anderen wirkt, wäre schlimmer als eine ohne Raenge.
        --
        -- GEFRAGT UND NICHT GESPEICHERT: in der Datenbank steht nur
        -- die actionID -- und die ist auf einem Client mit Raengen je
        -- Rang eine EIGENE Kennung, der Rang also schon darin
        -- enthalten. Den Untertitel dazu mitzuspeichern wäre eine
        -- zweite Stelle, die veraltet (dieselbe Regel wie beim
        -- Zwischenspeicher der Liste).
        --
        -- AUSSER DER NUTZER WILL GENAU DAS (0.90.0). Verlangt: "eine
        -- Option, dass automatisch immer der höchste Rang verwendet
        -- wird -- das soll aber an jeder Zuweisung einstellbar sein".
        -- Dann geht der BLOSSE NAME in den Makrotext: „/cast Heilung“
        -- nimmt immer den höchsten Rang, den der Charakter kann --
        -- auch den, der erst nach dem nächsten Stufenaufstieg dazukommt.
        -- Sana fragt dafür nichts ab und führt keine Rangliste; das
        -- Spiel entscheidet beim Wirken.
        d.hoechsterRang = zeile["hoechsterRang"] and true or false
        if not d.hoechsterRang then
            name = VollerName(name, Untertitel(kennung)) or name
        elseif einheit ~= nil then
            -- NACH DER STUFE DES ZIELS (0.152.0): der Knopf kennt
            -- seinen Charakter. Ohne Einheit (die Seite, der Bericht)
            -- bleibt es beim blossen Namen.
            local voll = Z.RangFuer(kennung, einheit)
            if voll then
                name = voll
                d.rangNachStufe = voll
            end
        end
        d.name = name
        d.tot = zeile["tot"] and true or false
        d.stopp = zeile["stopp"] and true or false
        d.zielen = zeile["zielen"] and true or false
        d.makrotext = Zaubertext(name, d.tot, d.stopp, d.zielen)
    elseif art == "ziel" then
        if not BlizzLaesst(art, vorsatz, taste) then
            d.typ = "macro"
            d.makrotext = ZIEL_MAKRO
            d.ueberMakro = true
        end
    elseif art == "menue" then
        if not BlizzLaesst(art, vorsatz, taste) then d.wirktNicht = true end
    elseif art == "makro" then
        local makro = zeile["makro"]
        if type(makro) ~= "string" or makro == "" then
            return nil, "kein Makroname"
        end
        d.makro = makro
    elseif art == "text" then
        local text = zeile["text"]
        if type(text) ~= "string" or text == "" then
            return nil, "kein Makrotext"
        end
        d.makrotext = text
    end

    return d
end
Z.Deuten = Deuten

-- WAS DIE LISTE ZU EINER ZEILE MIT "MAX. RANG" ZEIGT (0.107.1).
--
-- Gemeldet nach einem neu gelernten Rang: "bei Klickzauber steht noch
-- Rang 4 drin". Gewirkt wurde richtig -- gemessen am Client des
-- Nutzers löst der blosse Name auf Rang 5 auf --, aber die Auswahl
-- zeigte weiter den gespeicherten Rang. Eine Liste, die einen Rang
-- zeigt und einen anderen wirkt, ist genau das, was der Kopf von
-- VollerName ausschliesst. Mit Haken steht darum der blosse Name da,
-- mit dem Zusatz, was das Spiel daraus macht. Ohne Haken: nil, die
-- Liste behält ihren eigenen Text.
function Z.Anzeigename(zeile)
    if type(zeile) ~= "table" or zeile["art"] ~= "zauber" then return nil end
    if not zeile["hoechsterRang"] then return nil end
    local name = ZauberName(zeile["zauber"])
    if not name then return nil end
    -- Ein Zauber ohne Rang hat nichts, was hier richtigzustellen wäre.
    if not Untertitel(zeile["zauber"]) then return nil end
    local L = S.kern.sprache
    local zusatz = "höchster Rang"
    if L and L.T then zusatz = L.T(zusatz) end
    return name .. " (" .. zusatz .. ")"
end

-------------------------------------------------
-- Bindungen fuer Rad und Tastatur, seit 0.68.0
--
-- WARUM UEBERHAUPT: RegisterForClicks nimmt weder das Rad noch eine
-- Taste (siehe Tastenart()). Beide muessen als BINDUNG auf einen Klick
-- des Knopfes umgelenkt werden, und Bindungen setzen darf nur die
-- eingeschraenkte Umgebung -- also ein Schnipsel.
--
-- DER SCHNIPSEL STEHT ALS ATTRIBUT "schnipsel" AM KNOPF und wird im
-- _onenter ausgefuehrt, mit ClearBindings davor und im _onleave und
-- _onhide. Die Bindung gilt also nur, solange die Maus auf dem Knopf
-- steht -- sonst wuerde jedes Radscrollen irgendwo am Schirm heilen.
-- Das ist der Weg des eigenen Vorgängers, und
-- Das Vorbild hatte davon nichts.
--
-- Zwei Stellen weichen BEWUSST vom Vorgänger ab:
--
--   1. Der Vorgänger zerlegt seinen gespeicherten Schluessel mit
--      DecodeKeyboard wieder in Vorsatz
--      und Taste -- mit drei gsub ueber "alt", "ctrl", "shift", die
--      jeden Tastennamen treffen, der diese Buchstaben enthaelt. Sana
--      speichert Vorsatz und Taste von Anfang an GETRENNT, also gibt
--      es hier nichts zu zerlegen und auch nichts zu zerbrechen.
--
--   2. Der Vorgänger entkommt Backslash und Anfuehrungszeichen in zwei
--      eigenen Zweigen (:470-479). %q entkommt alles, was ein
--      Lua-Literal zerbrechen kann, in einem.
--
-- VORBEHALT, den der Vorgänger in einem FIXME festhaelt (:360): ist das Rad
-- in den Spieltasten schon belegt -- unmodifiziert ist es der
-- Kamerazoom --, kann die Bindung wirkungslos bleiben. Darum traegt
-- die Oberflaeche einen Hinweis, statt dass der Nutzer rate.
-------------------------------------------------

-- Der Name der Taste, wie eine Bindung sie nennt.
local function Bindungstaste(taste)
    if taste == "SCROLLUP" then return "MOUSEWHEELUP" end
    if taste == "SCROLLDOWN" then return "MOUSEWHEELDOWN" end
    return tostring(taste)
end
Z.Bindungstaste = Bindungstaste

-- Die Bindungszeichenkette, also "SHIFT-MOUSEWHEELUP".
--
-- Sanas Vorsaetze stehen in genau der Reihenfolge, die Blizzard
-- schreibt: alt, ctrl, shift (CreateKeyChordStringUsingMetaKeyState,
-- BindingUtil.lua:116-132), und tragen den Bindestrich schon am Ende.
-- Grossschreiben genuegt also.
local function Bindung(vorsatz, taste)
    local v = (type(vorsatz) == "string") and vorsatz or ""
    return (v .. Bindungstaste(taste)):upper()
end
Z.Bindung = Bindung

-- Der Schnipsel zu einer Zeilenliste. Leer, wenn keine Zeile Rad oder
-- Tastatur nutzt -- dann ist auch nichts zu binden.
local function Schnipsel(liste)
    local zeilen, gesehen = {}, {}
    for i = 1, #liste do
        local d = Deuten(liste[i])
        -- Echte Maustasten kommen ohne Bindung an und haben hier
        -- nichts zu suchen.
        if d and Tastenart(d.taste) ~= "maus" then
            local name = VirtuellerName(d.vorsatz, d.taste)
            -- Zwei Zeilen auf derselben Taste geben EINE Bindung. Die
            -- Auswahl, welche gilt, trifft Setzen() ueber die
            -- Attribute -- hier waere sie eine zweite Wahrheit.
            if not gesehen[name] then
                gesehen[name] = true
                zeilen[#zeilen + 1] = string.format(
                    "self:SetBindingClick(true, %q, self, %q)",
                    Bindung(d.vorsatz, d.taste), name)
            end
        end
    end
    return table.concat(zeilen, "\n")
end
Z.Schnipsel = Schnipsel

-- Die drei Horcher.
--
-- DAS ClearBindings IM _onenter ist nicht Vorsicht, sondern der
-- Riegel: ein zweites _onenter ohne _onleave dazwischen gibt es
-- wirklich (ein Knopf, der unter der Maus neu aufgebaut wird), und
-- ohne das Loesen sammelte sich jede je gesetzte Bindung an. Der
-- eigene Vorgänger loest an derselben Stelle.
--
-- Beide setzen seit 0.106.0 auch den Rastenzähler des Mausrads zurück
-- (siehe RAD_VOR): eine halb gezählte Folge soll nicht über das
-- Verlassen des Knopfes hinaus gelten.
--
-- DER HERZSCHLAG (0.167.1): die erste Zeile zählt, dass dieser
-- Schnipsel LIEF. Zweimal im Fehlerspeicher: "Invalid 'self' frame
-- handle" aus dem OnEnter eines Knopfes -- der Client gab dem Knopf
-- keinen sicheren Zugriff, der Schnipsel lief gar nicht, und warum,
-- steht in keiner Meldung. Rahmen/Knopf (R.RiegelPuls) sieht am
-- stehengebliebenen Zähler, DASS es geschah, und hält den Stand fest.
local ONENTER = [=[
    self:SetAttribute("sanaherz", (self:GetAttribute("sanaherz") or 0) + 1)
    self:ClearBindings()
    self:SetAttribute("radzahl", 0)
    self:SetAttribute("radunten", nil)
    local s = self:GetAttribute("schnipsel")
    if s and s ~= "" then self:Run(s) end
]=]
local ONLEAVE = [=[
    self:ClearBindings()
    self:SetAttribute("radzahl", 0)
    self:SetAttribute("radunten", nil)
]=]

-------------------------------------------------
-- DAS MAUSRAD LÖST ERST NACH N RASTEN AUS (0.106.0)
--
-- Gemeldet: "wheelup und wheeldown reagieren doch sehr empfindlich; da
-- das Mausrad auch als mittlere Taste dient, kann es sein, dass man
-- dauernd einen sinnlosen Dispel auslöst."
--
-- EINE ZEITSPERRE GEHT NICHT: der Radklick läuft durch die
-- eingeschränkte Umgebung, und die hat keine Uhr -- in
-- RestrictedEnvironment.lua steht kein GetTime. Was geht: Blizzards
-- SecureHandlerWrapScript legt einen Schnipsel VOR den Klick, und gibt
-- der false zurück, findet der Klick nicht statt
-- (SecureHandlers.lua, Wrapped_Click: "if (newbutton == false) then
-- return"). Der Schnipsel ZÄHLT also Rasten.
--
--   * Gezählt wird je Knopf und je Richtung. Erst die radsoll-te Raste
--     in DERSELBEN Richtung geht durch; danach beginnt die Zählung neu.
--   * Zurück auf null: Richtungswechsel, jeder andere Klick auf den
--     Knopf (auch der Mittelklick selbst), Betreten und Verlassen.
--   * WELCHE virtuelle Taste ein Rad ist, sagt ein Attribut
--     "rad-<Name>" = "auf" oder "ab", gesetzt in Setzen(). Der
--     Schnipsel muss dafür keinen Namen zerlegen.
--   * EINE RASTE KANN ALS ZWEI KLICKS ANKOMMEN (gedrückt, losgelassen)
--     oder als einer -- das ist am Client nicht gemessen. Darum zählt
--     der Schnipsel RASTEN, nicht Aufrufe: ein "losgelassen" direkt
--     nach einem "gedrückt" gehört zur selben Raste und bekommt
--     dieselbe Antwort.
--   * radsoll <= 1 heißt: wie bisher, jede Raste löst aus.
-------------------------------------------------
local RAD_VOR = [=[
    local richtung = self:GetAttribute("rad-" .. tostring(button))
    if not richtung then
        self:SetAttribute("radzahl", 0)
        return
    end
    local soll = self:GetAttribute("radsoll") or 1
    if soll <= 1 then return end
    local neu
    if down then
        neu = true
        self:SetAttribute("radunten", true)
    elseif self:GetAttribute("radunten") then
        neu = false
        self:SetAttribute("radunten", nil)
    else
        neu = true
    end
    if neu then
        local zahl = self:GetAttribute("radzahl") or 0
        if self:GetAttribute("radrichtung") ~= richtung then zahl = 0 end
        self:SetAttribute("radrichtung", richtung)
        zahl = zahl + 1
        if zahl >= soll then
            self:SetAttribute("radzahl", 0)
            self:SetAttribute("raderlaubt", true)
        else
            self:SetAttribute("radzahl", zahl)
            self:SetAttribute("raderlaubt", false)
        end
    end
    if not self:GetAttribute("raderlaubt") then return false end
]=]
Z.RAD_VOR = RAD_VOR
Z.RASTEN_MAX = 4

-- Die Einstellung: eine für alle Unitframes und Klickprofile.
function Z.Rasten()
    local t = type(Sp) == "table" and type(Sp.Teil) == "function"
        and Sp.Teil("klickrad") or nil
    local n = type(t) == "table" and tonumber(t["rasten"]) or 1
    n = math.floor(n + 0.5)
    if n < 1 then n = 1 elseif n > Z.RASTEN_MAX then n = Z.RASTEN_MAX end
    return n
end

function Z.RastenSetzen(wert)
    local t = type(Sp) == "table" and type(Sp.Teil) == "function"
        and Sp.Teil("klickrad") or nil
    local n = tonumber(wert)
    if type(t) ~= "table" or not n then return false end
    n = math.floor(n + 0.5)
    if n < 1 then n = 1 elseif n > Z.RASTEN_MAX then n = Z.RASTEN_MAX end
    t["rasten"] = n
    if type(Z.AlleAnwenden) == "function" then Z.AlleAnwenden() end
    return true
end

-- SIE STEHEN BEI JEDEM ANWENDEN NEU DA, und das ist Absicht.
--
-- Ein Merker davor waere drei SetAttribute je Knopf billiger und
-- genau deshalb falsch: keine Behauptung koennte ihn decken, weil er
-- nichts Beobachtbares aendert (die Werte sind Konstanten). Eine
-- Gegenprobe hat ihn stumm gefunden, also ist er weg -- die drei
-- Rufe fallen neben den bis zu 4800 aus dem Kopfkommentar nicht auf.
--
-- SIE STEHEN NICHT IN "gesetzt": loeschen und gleich wieder setzen
-- waere netto nichts, und der Vergleich mit der Vorratsfalle traegt
-- hier nicht -- ein Knopf aus dem Vorrat bringt dieselben drei
-- Konstanten mit.
-- KEIN _onhide (0.70.1).
--
-- Von 0.68.0 bis 0.70.0 stand hier auch
--   knopf:SetAttribute("_onhide", ONLEAVE)
-- mit der Begruendung, eine Bindung bliebe sonst stehen, wenn der
-- Knopf unter der Maus verschwindet. Die Begruendung stimmt, der Preis
-- war zu hoch:
--
-- Rahmen/Gruppe.G.Aufbauen gibt ueberzaehligen Knoepfen
-- K.Charakter(knopf, nil), und das ruft knopf:Hide() -- aus
-- gewoehnlichem Addon-Lua. Mit dem Attribut UND der Vorlage
-- SecureHandlerShowHideTemplate loeste das den Schnipsel aus einem
-- UNSICHEREN Aufrufstapel aus, und dort steht die Sperre "Cannot call
-- restricted closure from insecure code"
-- (RestrictedExecution.lua:469-472). Dauerhaft wird es durch die
-- Forbidden-Propagierung (:393-404), die jeden beruehrten Rahmen
-- markiert -- daher "ein reload behebt den Fehler".
--
-- GEMELDET ALS: "sobald ein Gruppenmitglied aufgenommen wird
-- funktionieren die Klickzauber nicht mehr".
--
-- _onenter und _onleave bleiben: die loest die Engine bei einer
-- Mausbewegung aus, also aus sicherem Kontext. Eine Bindung, die ohne
-- _onhide stehenbleibt, zeigt auf einen Knopf ohne Charakter und
-- trifft ins Leere; das ClearBindings im naechsten _onenter raeumt sie
-- weg.
local function HorcherStellen(knopf)
    knopf:SetAttribute("_onenter", ONENTER)
    knopf:SetAttribute("_onleave", ONLEAVE)
end

-------------------------------------------------
-- Anwenden
-------------------------------------------------
-- WELCHE RÄNGE DIESER KNOPF JETZT BEKÄME, als eine Zeichenkette. Am
-- Knopf gemerkt (knopf._sanaRang): ändert sie sich -- ein anderer
-- Charakter auf dem Knopf, ein Stufenaufstieg --, wird neu gesetzt,
-- sonst nicht. Ohne das setzte jedes Auffrischen jeden Knopf neu.
function Z.RangMarke(knopf)
    if not Z.RangNachStufe() then return "" end
    local einheit = knopf.zustand and knopf.zustand.charakter or nil
    if not FesterToken(einheit) then return "" end
    local teile = {}
    for _, zeile in ipairs(Z.Liste(knopf.rahmen)) do
        if type(zeile) == "table" and zeile["art"] == "zauber"
            and zeile["hoechsterRang"] then
            teile[#teile + 1] = Z.RangFuer(zeile["zauber"], einheit) or "-"
        end
    end
    return table.concat(teile, "\30")
end

-- Jeden Knopf neu setzen, dessen Ränge nicht mehr stimmen.
function Z.RaengePruefen()
    local n = 0
    for knopf in pairs(K.alle or {}) do
        if Z.RangMarke(knopf) ~= (knopf._sanaRang or "") then
            Z.Anwenden(knopf)
            n = n + 1
        end
    end
    return n
end

local function Setzen(knopf)
    -- ERST LÖSCHEN, und zwar genau die Schlüssel, die DIESER Knopf
    -- zuletzt bekommen hat.
    local alt = knopf._sanaKlick
    if type(alt) == "table" then
        for i = 1, #alt do knopf:SetAttribute(alt[i], nil) end
    end
    local gesetzt = {}
    knopf._sanaKlick = gesetzt

    local liste = Z.Liste(knopf.rahmen)
    local belegt = {}
    local einheit = knopf.zustand and knopf.zustand.charakter or nil
    knopf._sanaRang = Z.RangMarke(knopf)
    for i = 1, #liste do
        local d = Deuten(liste[i], einheit)
        if d then
            local schluessel = d.vorsatz .. d.taste
            -- Zwei Zeilen auf derselben Taste+Zusatztaste: die ERSTE
            -- gilt. Die letzte gewinnen zu lassen wäre stillschweigend
            -- -- so steht die zweite im Bericht.
            if not belegt[schluessel] then
                belegt[schluessel] = i
                -- DER ATTRIBUTNAME, und hier trennen sich die zwei
                -- Wege (0.68.0).
                --
                -- Eine echte Maustaste: Vorsatz als PRAEFIX, Taste als
                -- Suffix -- "shift-type3". Blizzard liest den Praefix
                -- aus dem Tastenzustand
                -- (SecureButton_GetModifierPrefix,
                -- SecureTemplates.lua:70-92).
                --
                -- Rad und Tastatur: alles in den SUFFIX --
                -- "type-shiftSCROLLUP". Der Vorsatz steckt schon in der
                -- Bindungszeichenkette, und der Knopfname, mit dem der
                -- Klick ankommt, traegt ihn ebenfalls.
                --
                -- DASS DAS TRIFFT, OBWOHL BLIZZARD BEIM SUCHEN DEN
                -- PRAEFIX AUS DEM TASTENZUSTAND VORANSTELLT (es sucht
                -- also "shift-type-shiftSCROLLUP"), beruht auf dem
                -- Rueckfall der dreiteiligen GetAttribute-Form
                -- (SecureTemplates.lua:126). Der ist nicht
                -- dokumentiert, aber zweifach belegt: der eigene Vorgänger
                -- setzt genau diesen Namen ohne Praefix
                -- und seine
                -- Mausrad-Klickzauber wirken; und Sana selbst setzt
                -- "unit" ohne Praefix und ohne Suffix
                -- (Rahmen/Knopf.lua:248), waehrend
                -- SecureUnitButton_OnClick es mit beiden sucht
                -- (SecureTemplates.lua:144) -- jeder Klickzauber in
                -- Sana haengt daran.
                local name
                if Tastenart(d.taste) == "maus" then
                    name = d.vorsatz .. "type" .. d.taste
                else
                    name = "type-" .. VirtuellerName(d.vorsatz, d.taste)
                end
                knopf:SetAttribute(name, d.typ)
                gesetzt[#gesetzt + 1] = name
                -- Dem Rastenzähler sagen, dass dies ein Rad ist.
                if Tastenart(d.taste) == "rad" then
                    local marke = "rad-" .. VirtuellerName(d.vorsatz, d.taste)
                    knopf:SetAttribute(marke,
                        (d.taste == "SCROLLUP") and "auf" or "ab")
                    gesetzt[#gesetzt + 1] = marke
                end

                -- NIE spell<N>: gewirkt wird über Makrotext.
                --
                -- Und nie macro<N> UND macrotext<N> zugleich:
                -- SECURE_ACTIONS.macro nimmt macro<N>, WENN es da ist,
                -- und sieht macrotext<N> nur sonst an
                -- (SecureTemplates.lua:450-468). Zwei gesetzte Werte
                -- hießen also: der Makrotext ist still folgenlos.
                --
                -- UND DIESELBE WEICHE FUER macro/macrotext: Blizzard
                -- liest sie mit DEMSELBEN Praefix und Suffix wie "type"
                -- (SecureButton_GetModifiedAttribute,
                -- SecureTemplates.lua:119-126). Wer den Typ in den
                -- Suffix legt und den Makrotext in den Praefix, setzt
                -- einen Typ, der nichts findet.
                local function Dazu(feld, wert)
                    local n
                    if Tastenart(d.taste) == "maus" then
                        n = d.vorsatz .. feld .. d.taste
                    else
                        n = feld .. "-" .. VirtuellerName(d.vorsatz, d.taste)
                    end
                    knopf:SetAttribute(n, wert)
                    gesetzt[#gesetzt + 1] = n
                end
                if d.makro ~= nil then
                    Dazu("macro", d.makro)
                elseif d.makrotext ~= nil then
                    Dazu("macrotext", d.makrotext)
                end
            end
        end
    end

    -- UND DIE BINDUNGEN. Nur wenn der Client Schnipsel ausfuehrt: auf
    -- Forever nimmt SecureHandlerExecute sie klaglos an und tut nichts
    -- (Kern/Faehigkeiten.lua, K.schnipsel). Ein Schnipsel, der dort
    -- stehen bleibt, waere eine Einstellung, die nichts tut.
    if Kann.schnipsel then
        HorcherStellen(knopf)
        -- NICHT IN "gesetzt": die Zeile laeuft bei jedem Setzen und
        -- schreibt den Wert ohnehin neu -- auch die leere Zeichenkette,
        -- wenn keine Zeile mehr Rad oder Tastatur nutzt. Ein Loeschen
        -- davor waere netto nichts, und eine Gegenprobe hat es stumm
        -- gefunden.
        knopf:SetAttribute("schnipsel", Schnipsel(liste))
        -- Der Rastenzähler (0.106.0): EINMAL je Knopf vor den Klick
        -- gelegt, das Soll bei jedem Anwenden neu. Der Knopf ist sein
        -- eigener Kopf -- er ist ausdrücklich geschützt, und das
        -- verlangt SecureHandlerWrapScript vom Kopf.
        knopf:SetAttribute("radsoll", Z.Rasten())
        if not knopf._sanaRadWrap and type(SecureHandlerWrapScript) == "function" then
            knopf._sanaRadWrap = pcall(SecureHandlerWrapScript, knopf, "OnClick",
                knopf, RAD_VOR) and true or false
        end
    end
    return gesetzt
end

function Z.Anwenden(knopf)
    if type(knopf) ~= "table" then return false end
    return Kampf.Aufschieben("klick:" .. tostring(knopf:GetName()),
        function() Setzen(knopf) end)
end

function Z.AlleAnwenden()
    return Kampf.Aufschieben("klick:alle", function()
        for knopf in pairs(K.alle) do Setzen(knopf) end
    end)
end

-------------------------------------------------
-- Von einem Rahmen übernehmen
--
-- ÜBER Sp.Auffuellen JE ZEILE IN EINE NEUE TABELLE, nie durch
-- Zuweisung. Eine Zuweisung gäbe zwei Rahmen, die sich eine Tabelle
-- teilen -- und das ist schlimmer als der Fehler, den die Trennung je
-- Rahmen überhaupt behebt: eine Änderung am einen Rahmen erschiene
-- still am anderen, und man sieht es erst Wochen später.
--
-- "gefuellt" wird am Ziel gesetzt: eine übernommene Liste ist eine
-- Aussage des Nutzers, und die Vorgabezeilen dürfen sie beim nächsten
-- Anmelden nicht ergänzen.
-------------------------------------------------
-------------------------------------------------
-- DIE DREI SCHREIBENDEN WEGE VERWEIGERN AUF EINEM GEERBTEN "klick",
-- seit 0.16.0
--
-- Z.Liste(rahmen) liefert die Liste der QUELLE, wenn dieser Rahmen
-- "klick" erbt (Einstellung -> Sp.Rahmenteil). Wer hier
-- weiterschriebe, aenderte die Belegung der Quelle und damit die
-- jedes anderen Erben -- der Nutzer legt eine Zeile am Zielrahmen an
-- und findet sie am Spielerrahmen wieder. Genau der Fehler, den
-- "lebendig" am ehesten erzeugt.
--
-- Die Zeilenfelder selbst gehen über Sp.Setzen (Oberflaeche/Fenster,
-- ZeileSetzen) und sind damit am selben Riegel.
-------------------------------------------------
local function Gesperrt(rahmen)
    if type(Sp) ~= "table" or type(Sp.Quelle) ~= "function" then return nil end
    local quelle = Sp.Quelle(rahmen, "klick")
    if quelle == rahmen then return nil end
    return "die Klickbelegung ist von \"" .. tostring(quelle) .. "\" geerbt"
end
Z.Gesperrt = Gesperrt

function Z.Uebernehmen(vonRahmen, nachRahmen)
    if not Sp.IstRahmen(vonRahmen) or not Sp.IstRahmen(nachRahmen) then
        return false
    end
    if vonRahmen == nachRahmen then return false end
    -- Das ZIEL: dorthin wird geschrieben. Dass die QUELLE des
    -- Uebernehmens selbst erbt, ist dagegen in Ordnung -- gelesen
    -- werden darf immer.
    local gesperrt = Gesperrt(nachRahmen)
    if gesperrt then return false, gesperrt end

    local quelle = Z.Liste(vonRahmen)
    local neu = {}
    for i = 1, #quelle do
        if type(quelle[i]) == "table" then
            local zeile = {}
            Sp.Auffuellen(zeile, quelle[i])
            neu[#neu + 1] = zeile
        end
    end

    local ziel = Einstellung(nachRahmen)
    ziel["liste"] = neu
    ziel["gefuellt"] = true
    Z.AlleAnwenden()
    return true
end

-------------------------------------------------
-- Zeilen hinzufügen und entfernen
--
-- Die Oberfläche könnte das selbst -- es ist eine Tabelle. Es steht
-- hier, weil danach angewendet werden muss, und "wie wird meine
-- Einstellung wirksam" weiß das Modul, nicht die Seite.
-------------------------------------------------
function Z.Hinzufuegen(rahmen, zeile)
    local gesperrt = Gesperrt(rahmen)
    if gesperrt then return nil, gesperrt end
    local liste = Z.Liste(rahmen)
    local neu = {}
    Sp.Auffuellen(neu, type(zeile) == "table" and zeile
        or {["taste"] = 1, ["vorsatz"] = "", ["art"] = "ziel"})
    liste[#liste + 1] = neu
    Einstellung(rahmen)["gefuellt"] = true
    Z.AlleAnwenden()
    return neu
end

function Z.Entfernen(rahmen, nummer)
    local gesperrt = Gesperrt(rahmen)
    if gesperrt then return false, gesperrt end
    local liste = Z.Liste(rahmen)
    if type(nummer) ~= "number" or nummer < 1 or nummer > #liste then
        return false
    end
    table.remove(liste, nummer)
    -- Auch beim Entfernen: sonst holt Kern/Speicher.lua die
    -- Vorgabezeilen zurück, wenn der Nutzer die Liste leerräumt.
    Einstellung(rahmen)["gefuellt"] = true
    Z.AlleAnwenden()
    return true
end

-------------------------------------------------
-- Bericht: /sana klick
--
-- Alles über W.Ruf, und jede Stelle verträgt das Fehlen. Ein Client
-- ohne C_ClickBindings oder ohne C_Spell soll den Bericht trotzdem
-- bekommen -- er ist das Werkzeug, mit dem man nachsieht, was fehlt.
-------------------------------------------------
local ARTEN_BLIZZ = {
    [0] = "None", [1] = "Spell", [2] = "Macro",
    [3] = "Interaction", [4] = "PetAction",
}

local function BlizzZeilen(z)
    if type(C_ClickBindings) ~= "table" then
        z[#z + 1] = "Blizzards Klickbindungen: C_ClickBindings fehlt auf"
            .. " diesem Client"
        return
    end
    local liste = W.Ruf(C_ClickBindings.GetProfileInfo)
    if type(liste) ~= "table" then
        z[#z + 1] = "Blizzards Klickbindungen: nicht zu erfragen"
        return
    end
    z[#z + 1] = "Blizzards eigene Klickbindungen: " .. #liste
    for i = 1, #liste do
        local b = liste[i]
        if type(b) == "table" then
            local art = ARTEN_BLIZZ[b.type] or tostring(b.type)
            -- Der Zusatztasten-Text kommt von GetStringFromModifiers
            -- (InputDocumentation.lua:63-76). SEIN FORMAT IST NICHT
            -- BELEGT -- also nur ausgeben, nie damit vergleichen und
            -- nie daraus schließen. Dasselbe gilt für die Bitbelegung
            -- von b.modifiers: die ist nirgends beschrieben, also wird
            -- hier keine Zahl gebaut und keine verglichen. Wer eine
            -- Überschneidung mit Sanas Zeilen sehen will, liest die
            -- Zeilen hier und die Zeilen oben.
            local zusatz = W.Ruf(GetStringFromModifiers, b.modifiers)
            if type(zusatz) ~= "string" then zusatz = "?" end
            local wohin = tostring(b.actionID)
            if b.type == 1 or b.type == 4 then
                wohin = ZauberName(b.actionID) or ("Kennung " .. wohin)
            end
            z[#z + 1] = "  " .. art .. " auf " .. tostring(b.button)
                .. " mit \"" .. zusatz .. "\" -> " .. wohin
        end
    end
    z[#z + 1] = "  Eine eigene Zauber-, Makro- oder Begleiter-Bindung des"
        .. " Spielers GEWINNT: Sanas Zeile auf derselben"
        .. " Taste+Zusatztaste wirkt dort nicht."
    z[#z + 1] = "  Und ziel/menue brauchen eine Interaction-Bindung --"
        .. " ohne sie tut der Klick gar nichts"
        .. " (SecureTemplates.lua:869-872)."
end

local function ModifizierteZeilen(z)
    if type(GetModifiedClick) ~= "function" then return end
    for _, name in ipairs({"SELFCAST", "MOUSEOVERCAST"}) do
        local wert = W.Ruf(GetModifiedClick, name)
        if type(wert) == "string" and wert ~= "NONE" then
            z[#z + 1] = name .. " liegt auf \"" .. wert .. "\" und greift in"
                .. " Klicks auf Charakterrahmen ein. " .. S.NAME
                .. " ändert das nicht."
        end
    end
end

function Z.Bericht(rahmen)
    local e = Einstellung(rahmen)
    local liste = Z.Liste(rahmen)
    local z = {}

    z[#z + 1] = "Rahmen: " .. tostring(rahmen or Sp.RAHMEN_VORGABE)
    -- WELCHES KLICKPROFIL GILT, seit 0.38.0. Es steht HIER und nur in
    -- zwei Woertern auf der Seite: der Seitenhinweis hat 60 Zeichen,
    -- bevor er umbricht und die Seite über ihre 440 schiebt
    -- (gemessen, siehe Oberflaeche/Fenster.lua). Ohne diese Zeile
    -- suchte der Nutzer die Belegung, die er gerade nicht sieht, im
    -- Rahmen statt im Profil.
    local Kp = S.kern.klickprofil
    if type(Kp) == "table" and type(Kp.Aktiv) == "function" then
        z[#z + 1] = "Klickprofil: " .. tostring(Kp.Aktiv())
            .. "  -- wählen: Fenster > Profile > Klickzauber, oder /"
            .. tostring(S.BEFEHL) .. " klickprofil <Name>"
    end
    -- Woher die Liste kommt, gehört in DIESEN Bericht: sonst steht
    -- bei zwei Rahmen dieselbe Belegung und niemand sieht, warum.
    -- Ganz steht es in /sana vererbung.
    local gesperrt = Gesperrt(rahmen or Sp.RAHMEN_VORGABE)
    if gesperrt then z[#z + 1] = "GEERBT -- " .. gesperrt end
    z[#z + 1] = "Vorgabezeilen schon eingetragen: "
        .. ((e["gefuellt"] == true) and "ja" or "nein")
    z[#z + 1] = "Zeilen: " .. #liste

    local belegt = {}
    for i = 1, #liste do
        local d, grund = Deuten(liste[i])
        local kopf = "  " .. i .. ". " .. Z.VorsatzName(
            type(liste[i]) == "table" and liste[i]["vorsatz"] or "")
            .. " + " .. Z.TasteName(
                type(liste[i]) == "table" and liste[i]["taste"] or "?")
        if not d then
            z[#z + 1] = kopf .. ": |cffff4040übersprungen|r -- " .. tostring(grund)
        else
            local schluessel = d.vorsatz .. d.taste
            if belegt[schluessel] then
                z[#z + 1] = kopf .. ": |cffff4040übersprungen|r -- Taste"
                    .. " schon in Zeile " .. belegt[schluessel] .. " belegt"
            else
                belegt[schluessel] = i
                local was = Z.ArtName(d.art)
                if d.art == "zauber" then
                    was = was .. " " .. d.name
                    local ersatzName = Z.Ersatz(liste[i]["zauber"])
                    if ersatzName then was = was .. " -> " .. ersatzName end
                    if d.tot then was = was .. " (auf Tote)" end
                    if d.hoechsterRang then was = was .. " (höchster Rang)" end
                    if d.stopp then was = was .. " (mit /stopcasting)" end
                    if d.zielen then was = was .. " (wählt das Ziel an)" end
                elseif d.art == "ziel" and d.ueberMakro then
                    was = was .. " (über Makro " .. ZIEL_MAKRO .. ")"
                elseif d.art == "menue" and d.wirktNicht then
                    was = was .. " -- WIRKT NICHT: das Spiel öffnet das Menü"
                        .. " nur auf Rechts ohne Zusatztaste"
                elseif d.art == "makro" then
                    was = was .. " \"" .. d.makro .. "\""
                elseif d.art == "text" then
                    was = was .. " \"" .. d.makrotext .. "\""
                end
                z[#z + 1] = kopf .. ": " .. was
                    .. "  [" .. d.vorsatz .. "type" .. d.taste .. " = "
                    .. d.typ .. "]"
            end
        end
    end

    local mit = 0
    for knopf in pairs(K.alle) do
        if knopf.rahmen == (rahmen or Sp.RAHMEN_VORGABE)
            and type(knopf._sanaKlick) == "table"
        then
            mit = mit + 1
        end
    end
    z[#z + 1] = "Knöpfe dieses Rahmens mit gesetzten Attributen: " .. mit

    -- Die Zauberliste: wie viele und WELCHE der beiden. Ohne die
    -- zweite Angabe wäre "5 Zauber" nicht zu deuten -- eine kurze
    -- Liste mit fünf Einträgen und eine ganze mit fünf sehen gleich
    -- aus und heißen Verschiedenes.
    if not Kann.zauberbuch then
        z[#z + 1] = "Zauberliste: C_SpellBook fehlt auf diesem Client --"
            .. " die Kennung wird getippt"
    else
        z[#z + 1] = "Zauberliste: " .. #Z.Zauberliste(rahmen) .. " Zauber -- "
            .. (Z.NurFreundlich(rahmen)
                and "nur was auf Verbündete wirkt"
                or "das ganze Zauberbuch")
    end
    z[#z + 1] = "Kampf: " .. (Kampf.Frei() and "frei" or "läuft -- Änderungen"
        .. " werden nachgeholt")

    BlizzZeilen(z)
    ModifizierteZeilen(z)
    return z
end

-------------------------------------------------
-- Neue Knöpfe
--
-- DER NEUE KNOPF STEHT HIER NOCH NICHT IN K.alle: Rahmen/Knopf.lua
-- trägt ihn erst NACH allen Anlegen-Rückrufen ein (alleKnoepfe[knopf] =
-- true steht am Ende von R.Anlegen). Ein Z.AlleAnwenden() an dieser
-- Stelle liefe also über alle ANDEREN Knöpfe und liesse genau den
-- neuen leer. Bis 0.11.0 stand hier genau das; es fiel nicht auf, weil
-- die Anordnung danach ohnehin jeden Knopf anfasste und irgendwann ein
-- AlleAnwenden folgte. Ein Fehler, der von einer Nebenwirkung verdeckt
-- wird, ist einer, der beim nächsten Umbau zurückkommt.
--
-- Entsteht der Knopf im KAMPF, wird nicht übersprungen -- dann hätte er
-- bis zum nächsten Neuladen gar keine Belegung. Dann wird unter dem
-- GEMEINSAMEN Schlüssel vorgemerkt: bis der Kampf endet, steht der
-- Knopf in K.alle, und ein Schlachtzugsbeitritt im Kampf legt 40
-- Knöpfe an -- 40 Vormerkungen für dieselbe Arbeit wären 39 zu viel.
-------------------------------------------------
K.ModulAnmelden("klickzauber", function(knopf)
    if Kampf.Frei() then
        Setzen(knopf)
        return true
    end
    return Z.AlleAnwenden()
end, function(knopf, charakter, was)
    -- EIN ANDERER CHARAKTER AUF DEM KNOPF (0.152.0): seine Stufe kann
    -- einen anderen Rang verlangen. Nur beim vollen Auffrischen (was ==
    -- nil kommt mit der Zuweisung), und nur, wenn sich wirklich etwas
    -- ändert -- sonst ist es ein Vergleich zweier Zeichenketten.
    if was ~= nil then return end
    if Z.RangMarke(knopf) ~= (knopf._sanaRang or "") then
        Z.Anwenden(knopf)
    end
end)

-- Ein Aufstieg -- der eigene oder der eines Mitglieds -- und ein neu
-- gelernter Rang ändern, was gilt.
do
    local lauscher = CreateFrame("Frame")
    Z.rangLauscher = lauscher
    for _, name in ipairs({"UNIT_LEVEL", "PLAYER_LEVEL_UP", "SPELLS_CHANGED",
        "GROUP_ROSTER_UPDATE"}) do
        if type(Kann.EreignisGilt) ~= "function" or Kann.EreignisGilt(name) then
            pcall(lauscher.RegisterEvent, lauscher, name)
        end
    end
    lauscher:SetScript("OnEvent", function(_, ereignis)
        if ereignis == "SPELLS_CHANGED" or ereignis == "PLAYER_LEVEL_UP" then
            Z.RaengeVergessen()
        end
        pcall(Z.RaengePruefen)
        -- Auch der Bufftracker wählt den Rang nach der Stufe (0.157.0);
        -- er stellt seine Knöpfe selbst und nur außerhalb des Kampfes.
        local B = S.module.bufftracker
        if type(B) == "table" and type(B.Anstossen) == "function" then
            pcall(B.Anstossen)
        end
        -- Die Ausnahmen von "Nur eigene" hängen am Zauberbuch (0.160.0).
        if ereignis == "SPELLS_CHANGED" then
            local Au = S.module.auren
            if type(Au) == "table" and type(Au.EigeneGeaendert) == "function" then
                pcall(Au.EigeneGeaendert)
            end
        end
    end)
end

-- Bericht: /sana rang -- je Knopf mit festem Charakter, was gilt.
function Z.RangBericht()
    local z = {}
    z[#z + 1] = "Rang nach Stufe: " .. (Z.RangNachStufe() and "an" or "aus")
        .. "   Abstand: " .. Z.RANG_ABSTAND
        .. " (ein Rang wirkt bis " .. Z.RANG_ABSTAND
        .. " Stufen unter seiner Lernstufe -- aus Classic, auf Forever zu messen)"
    local namen = {}
    for name in pairs(RangKarte()) do namen[#namen + 1] = name end
    table.sort(namen)
    local zeilen = {}
    for knopf in pairs(K.alle or {}) do
        local einheit = knopf.zustand and knopf.zustand.charakter or nil
        if FesterToken(einheit) then
            for _, zeile in ipairs(Z.Liste(knopf.rahmen)) do
                if type(zeile) == "table" and zeile["art"] == "zauber"
                    and zeile["hoechsterRang"] then
                    local voll, grund = Z.RangFuer(zeile["zauber"], einheit)
                    zeilen[#zeilen + 1] = "  " .. tostring(knopf.rahmen) .. " "
                        .. tostring(einheit) .. " (Stufe "
                        .. tostring(Stufe(einheit) or "?") .. "): "
                        .. tostring(voll or (tostring(ZauberName(zeile["zauber"]))
                            .. " -- höchster Rang")) .. "  [" .. tostring(grund) .. "]"
                end
            end
        end
    end
    table.sort(zeilen)
    if #zeilen == 0 then
        z[#z + 1] = "  keine Zeile mit \"Max. Rang\" an einem Knopf mit festem Charakter"
    end
    for _, t in ipairs(zeilen) do z[#z + 1] = t end
    z[#z + 1] = "Zauber mit Rängen im Buch: " .. #namen
    for _, name in ipairs(namen) do
        local l = RangKarte()[name]
        if #l > 1 then
            local teile = {}
            for _, r in ipairs(l) do teile[#teile + 1] = tostring(r.stufe) end
            z[#z + 1] = "  " .. name .. ": Lernstufen " .. table.concat(teile, ", ")
        end
    end
    return z
end
